extends RefCounted
## Skate plaza routes are in metres in the local frame of game/skate.gd.
## The atlas pin is on the spectator steps, west of the actual concrete.
## Each rider owns the route. No references back to their Person are kept.
const PARK:=Vector2(-588.44,101.995)
const LONG:=[
	Vector2(-.403,3.973),Vector2(1.34,4.52),Vector2(3.43,3.52),
	Vector2(4.01,1.71),Vector2(4.19,.41),Vector2(4.79,-.56),
	Vector2(5.76,-1.57),Vector2(6.56,-2.86),Vector2(6.88,-5.24),
	Vector2(6.44,-7.11),Vector2(4.45,-8.04),Vector2(1.94,-7.73),
	Vector2(-.37,-6.14),Vector2(-1.34,-3.68),Vector2(-1.47,-1.18),
	Vector2(-.963,1.637)]
const SHORT:=[
	Vector2(-12.786,4.41),Vector2(-10.68,5.04),Vector2(-8.52,4.65),
	Vector2(-7.659,3.29),Vector2(-8.41,1.837),Vector2(-10.62,1.76),
	Vector2(-12.49,2.184),Vector2(-13.145,3.24)]
const SITES:=[
	[PARK,-1.42,11,8,.029], [PARK,-1.42,17,5,.134],
	[Vector2(-565.,81.),.81,3,14,.126],
	[Vector2(126.5,848.5),-.199,22,10,.193]]
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const TRUCK:=.213
const TRACK:=.083

static func invite(p)->void:
	var motion=p.models.motion
	for i in SITES.size():
		var site:Array=SITES[i]
		var kind:int=site[2]
		if not motion.can_skate(kind):continue
		var point:Vector2=site[0]
		if i<2:point+=(LONG[0] if i==0 else SHORT[0]).rotated(-site[1])
		var actor=p.neighbour(point,Vector2.RIGHT,"skate",kind,site[3],site[4])
		actor.skate=Route.new(i)

class Route:
	const CRUISE:=0
	const PUSH:=1
	const BRAKE:=2
	const HALT:=3
	const START:=4
	const JUMP:=5
	var site:=0
	var course:Curve2D
	var length:=.0
	var path:=.0
	var size:=1.
	var speed:=.0
	var cruise:=2.8
	var frame:=.0
	var state:=CRUISE
	var progress:=.0
	var rest:=.0
	var next_rest:=.0
	var next_hop:=.0
	var next_push:=.0
	var board:=Basis.IDENTITY
	var steer:=.0
	var bank:=.0
	var hops:=0
	var pushes:=0
	var stops:=0
	var blocked:=false
	var settled:=.0
	var wheel_error:=.0

	func _init(index:int)->void:
		site=index

	func at(d:float)->Vector2:
		return course.sample_baked(fposmod(d,length))

	func tangent(d:float)->Vector2:
		return at(d-.147).direction_to(at(d+.147))

	func bend(d:float)->float:
		var before:=at(d-.61).direction_to(at(d))
		var after:=at(d).direction_to(at(d+.61))
		return -before.angle_to(after)/.61

	func curve(points:Array,center:Vector2,angle:float)->void:
		course=Curve2D.new()
		course.bake_interval=.093
		for i in points.size()+1:
			var j:=i%points.size()
			var here:Vector2=points[j]
			var from:Vector2=points[j-1]
			var to:Vector2=points[(j+1)%points.size()]
			var dir:=from.direction_to(to).rotated(-angle)
			course.add_point(center+here.rotated(-angle),-dir*here.distance_to(from)*.338,dir*here.distance_to(to)*.338)
		length=course.get_baked_length()

	func paved(p,a,q:Vector2,h:float)->bool:
		if p.scenes.covers(p.scenes.roads,q) or p.scenes.covers(p.scenes.paths,q):return false
		if not p.passable(q,h):return false
		if site<2:
			var y:float=p.player.town.skate.surface(q.x,q.y)
			if not is_finite(y) or absf(y-h)>.19:return false
		elif p.player.town.surface(q.x,q.y,h) not in ["stone","asphalt"]:return false
		return not p.scenes.reserved(q,a)

	func clear(p,a)->bool:
		# Check the actual ground, railings, trees, water and the sweep of
		# the pushing foot before reserving any part of a circuit.
		var samples:=ceili(length/.315)
		var prev:float=p.height(at(-length/samples))
		for i in samples:
			var dist:=i*length/samples
			var q:=at(dist)
			var side:=tangent(dist).orthogonal()*.419
			var h:float=p.height(q)
			if absf(h-prev)>(.126 if site<2 else .035):return false
			if not paved(p,a,q,h):return false
			for r:Vector2 in [q+side,q-side]:
				var edge:float=p.height(r)
				if absf(h-edge)>(.19 if site<2 else .047) or not paved(p,a,r,edge):return false
			prev=h
		return true

	func square(p,a)->bool:
		var origin:Vector2=SITES[site][0]
		var turn:float=SITES[site][1]
		for i in 12:
			var move:=Vector2.from_angle(2.39996*i)*sqrt(float(i))*3.574
			if site==2:move+=Vector2(2.,5.46)
			var center:=origin+move.rotated(-turn)
			if not paved(p,a,center,p.height(center)):continue
			var points:=[]
			for k in 12:
				var u:=k*TAU/12.
				points.append(Vector2(5.74*cos(u),2.87*sin(u)+.28*sin(2.*u)))
			curve(points,center,turn+i*.693)
			if clear(p,a):return true
		return false

	func check(p,a)->bool:
		if not p.models.motion.can_skate(a.kind):return false
		if site<2:
			curve(LONG if site==0 else SHORT,PARK,-1.42)
			if not clear(p,a):return false
		elif not square(p,a):return false
		var n:=ceili(length/.736)
		for j in n:
			var spot:=at(j*length/n)
			p.scenes.fields.get_or_add(p.scenes._cell(spot),[]).append([spot,a])
		size=p.models.motion.sizes[a.kind]*a.size
		cruise=(2.51 if site==1 else 3.147)+.317*a.energy
		speed=cruise*.776
		path=length*a.beat
		next_rest=13.7+a.energy*12.7
		next_hop=1.6+a.beat*4.38
		place(p,a)
		a.anchor=a.xz
		a.entrance=a.xz
		a.home=a.look
		a.job="skate"
		return true

	func place(p,a)->void:
		a.xz=at(path)
		a.facing=tangent(path)
		a.look=atan2(a.facing.x,a.facing.y)
		var side:Vector2=a.facing.orthogonal()*(TRACK*size)
		var along:Vector2=a.facing*(TRUCK*size)
		var front:Vector2=a.xz+along
		var rear:Vector2=a.xz-along
		var fl:float=p.height(front+side)
		var fr:float=p.height(front-side)
		var bl:float=p.height(rear+side)
		var br:float=p.height(rear-side)
		var pitch:=atan((fl+fr-bl-br)/(4.*TRUCK*size))
		var banked:=atan((fl+bl-fr-br)/(4.*TRACK*size))
		board=Basis(R,-pitch)*Basis(B,banked)
		# figures.draw adds the same 6 mm sole allowance as for a walker.
		# The axle instead touches the mean plane through four tyre patches.
		a.y=(fl+fr+bl+br)*.25-.006
		wheel_error=absf(fl+br-fr-bl)*.25
		var curvature:=bend(path)
		steer=atan(curvature*TRUCK*size)
		bank=clampf(atan(speed*speed*curvature/9.81)+banked*.69,-.26,.26)
		a.pace=.0
		a.run=.0
		a.body_yaw=.0
		a.job="skate"

	static func closing(q:Vector2,last:Vector2,next:Vector2,radius:float)->bool:
		var closest:=Geometry2D.get_closest_point_to_segment(q,last,next)
		var d:=q.distance_squared_to(closest)
		return d<radius*radius and d+.000001<q.distance_squared_to(last)

	func clear_ahead(p,a,reach:float,emergency:=false)->bool:
		var gap:=1.52 if p.road_user else (.813 if emergency else .91)
		var last:Vector2=a.xz
		var n:=maxi(1,ceili(reach/.433))
		for i in n:
			var q:=at(path+(i+1)*reach/n)
			if closing(p.road_origin,last,q,gap):return false
			for b in p.visible_people:
				if b==a or b.off or absf(b.y-a.y)>1.11:continue
				if b.xz.distance_squared_to(q)<3.21 and closing(b.xz,last,q,.957):return false
			last=q
		return true

	func may_jump(p,a)->bool:
		if speed<2.11 or not clear_ahead(p,a,speed*1.53+1.1):return false
		for i in 8:
			var d:=path+speed*i/6.5
			if absf(bend(d))>.293:return false
			if absf(p.height(at(d))-.006-a.y)>.059:return false
		return true

	func begin(next:int)->void:
		state=next
		progress=.0

	func advance(a,dt:float,target:float,jump:bool)->void:
		var yielding:=blocked and state!=JUMP
		if yielding:speed=move_toward(speed,.0,dt*4.57)
		elif state==PUSH and progress>=12. and progress<22.:
			speed=move_toward(speed,target,dt*4.039)
		elif state not in [HALT,START]:
			speed=move_toward(speed,.0,dt*(1.747 if speed>target else .19))
		next_push=maxf(.0,next_push-dt)
		next_rest-=dt
		next_hop-=dt
		var step:=dt*speed
		a.distance+=step
		path=fposmod(path+step,length)
		settled=move_toward(settled,1. if state==HALT or (state==BRAKE and speed<.379) else .0,dt*4.06)
		match state:
			CRUISE:
				progress=fposmod(progress+dt*10.36,18.)
				frame=progress
				if yielding or next_rest<=.0:
					begin(BRAKE)
					stops+=1
					rest=1.7+.83*sin(1.37*stops+site)
				elif jump and next_hop<=.0:
					begin(JUMP)
					hops+=1
					next_hop=6.9+2.43*sin(hops+.79*site)
				elif speed<target*.843 and next_push<=.0:
					begin(PUSH)
					pushes+=1
			PUSH:
				if progress<12.:progress=minf(12.,progress+dt*42.)
				elif progress<22. and not yielding:
					progress=minf(22.,progress+step/(.0585*size))
				else:progress+=dt*(64. if yielding else 39.)
				frame=19.+minf(progress,36.)
				if progress>=36.:
					begin(CRUISE)
					next_push=.385
			BRAKE:
				progress=minf(20.,progress+dt*33.)
				frame=56.+progress
				if progress>=20. and speed<.02:
					speed=.0
					begin(HALT)
			HALT:
				frame=76.
				rest-=dt
				if rest<=.0 and not blocked:
					next_rest=14.+6.39*(1.+cos(stops*.983))
					begin(START)
			START:
				progress=minf(12.,progress+dt*33.)
				frame=77.+progress
				if progress>=12.:
					state=PUSH
					progress=12.
					pushes+=1
			JUMP:
				progress=minf(40.,progress+dt*40./sqrt(size))
				frame=90.+progress
				if progress>=40.:begin(CRUISE)

	func update(p,a,dt:float)->void:
		if not course or dt<=.0:return
		var sight:=maxf(1.09,speed*speed/8.2+1.05)
		var stop:bool=a.held_for>.0 or a.greet_left>.0 or not clear_ahead(p,a,sight)
		if state==BRAKE:stop=true
		blocked=stop
		# A player can step into the landing after take-off. Keep the vertical
		# arc and its timing, but don't move a wheel through a new obstacle.
		if stop and speed>.0 and not clear_ahead(p,a,speed*minf(.233,dt)+.049,true):
			speed=.0
		if stop and p.road_origin.distance_squared_to(a.xz)<14.:
			a.observation=.44
			a.look_at=p.road_origin
			a.look_pitch=.0
		var bend_ahead:=maxf(absf(bend(path+.64)),absf(bend(path+speed*.66)))
		var target:=minf(cruise,sqrt(3.55/maxf(.22,bend_ahead)))
		var jump:bool=not stop and state==CRUISE and next_hop<=.0 and may_jump(p,a)
		var left:=minf(.233,dt)
		while left>.00001:
			var slice:=minf(.022,left)
			advance(a,slice,target,jump)
			left-=slice
		place(p,a)

	func pose(a,style:Dictionary)->void:
		if not course:return
		# Keep both feet planted while a rider at rest acknowledges a
		# greeting or shows a direction. The upper body can turn separately.
		style.signal=a.greet_mode if a.greet_left>.0 and a.greet_mode in ["nod","wave","point"] else ""
		style.signal_weight=smoothstep(.0,.32,a.wave_time)*smoothstep(.0,.311,a.greet_left)
		style.signal_time=a.wave_time
		style.settled=settled
		style.shoulders=settled*clampf(a.gaze*.344,-.323,.323)
		style.point_yaw=clampf(float(style.get("point_yaw",.0))+a.body_yaw-style.shoulders,-1.34,1.34)
		style.mode="skate"
		style.frame=frame
		style.board=board
		style.bank=bank
		style.steer=steer
		style.distance=a.distance
		style.run=.0
		style.sit=.0
		style.gaze=clampf(a.gaze+a.body_yaw-style.shoulders+.114+steer*1.47,-1.04,1.04)
		style.pitch=a.tilt-(.017 if speed>.21 else .0)
		if state==JUMP:style.pitch-=.158*sin(progress*PI/40.)
		a.body_yaw=.0

