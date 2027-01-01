extends RefCounted
## A traveller has one identity, whether waiting on a pavement, climbing the
## real bus steps or looking out of its window. The town owns the timetable.
const Person=preload("res://game/residents/person.gd")
const Figures=preload("res://game/citizens.gd")
# Local +Z points along the service route. Door centres, tread tops and
# handrail positions follow the 5299 body in tools/city_bus.py.
const FRONT:=4.8915
const REAR:=-4.1045
const FLOOR_Y:=.959
const APPROACH:=-1.674
const UP:=Vector3.UP
const POINTS:=[-2.717,-.589,1.628]
const HANDLES:=[-3.117,-.979,1.231]
const LIMIT:=137.*137.
const BOARD_SPEED:=1.52
const ON_FOOT:=["approach","leave","return"]
const STAIR:=["up","down"]

class Ride:
	var actor
	var stage:="ride"
	var at:=Vector3.ZERO
	var facing:=PI
	var trail:=PackedVector3Array()
	var index:=0
	var elapsed:=.0
	var bus_center:=Vector3.ZERO
	var edge:=Vector3.ZERO
	var bus_heading:=.0
	var step_phase:=.0
	var stair:=.0
	var feet:=[Vector3.ZERO,Vector3.ZERO]
	var pitch:=Vector2.ZERO
	var shoe:=.133
	var standing:=0
	var pause:=.0
	var waiting:=.0
	var shelter:=false
	var near:=false
	var destination:=Vector2.ZERO
	var connection:=PackedVector3Array()
	var covered:=false
	var retreat:=false
	var rerouted:=false

var stops:={}
var riders:Array[Ride]=[]
var claimed:={}
var served:=-1.
var boarded:=0
var alighted:=0
var frame:=Transform3D.IDENTITY
var drawn:={}
var distant:Array[Person]=[]
var doors_open:=false

func build(p)->void:
	var street=p.player.town.streets
	var bus=street.line
	if not bus:return
	for distance in bus.trip.stops:
		var pos:Vector2=bus.trip.point(distance)
		var heading:Vector2=bus.trip.heading(distance)
		# A timetable includes the two remote terminals. Never invent a
		# platform there, or serve a stop across the road in reverse.
		for row:Array in street.network.stops:
			var platform:=Vector2(row[0],row[1])
			if platform.distance_squared_to(pos)>60.:continue
			if heading.dot(Vector2(row[2],row[3]))<.98:continue
			var local:=platform-pos
			if local.dot(heading.orthogonal())> -4.:continue
			stops[float(distance)]=platform
			break
	if stops.is_empty():return
	# One traveller already standing at the rear on the first run. Subsequent
	# occupants come from the actual queues and retain their appearance.
	var rng:=RandomNumberGenerator.new()
	rng.seed=417235
	var initial=p.neighbour(bus.position,bus.ahead,"wait",p.adult(rng),7,.197)
	p.corners[Vector2i((initial.xz/p.CELL).floor())].erase(initial)
	initial.state=1
	initial.off=false
	initial.shelter=true
	var rider:=claim(initial,p.models)
	rider.at=Vector3(.0,FLOOR_Y,POINTS[0])
	rider.facing=PI

func claim(a,models)->Ride:
	var r:=Ride.new()
	r.actor=a
	r.shoe=clampf(.096+(a.eyes_high-.998)*.072,.116,.151)
	if not models.motion.ankles.is_empty():
		r.shoe=.0
		for layer in models.seasons:
			var idx:int=(a.kind+layer*models.variants)*9+8
			r.shoe=maxf(r.shoe,models.motion.ankles[idx].z*a.size)
	r.shelter=a.shelter
	a.shelter=true
	a.job="walk"
	riders.append(r)
	claimed[a.uid]=r
	return r

func owns(a)->bool:
	return claimed.has(a.uid)

func reset()->void:
	# A map move or a crowd density change must not send riders back to
	# their old stop. Only attention and frame-local drawing links expire.
	drawn.clear()
	for r in riders:r.actor.clear_attention()

func floor_at(p,local:Vector2)->Vector3:
	var m:=frame*Vector3(local.x,.0,local.y)
	m.y=p.height(Town.v2(m))
	return m

func clear_of_people(p,a,q:Vector2,from:Vector2)->bool:
	var old:float=p.road_origin.distance_squared_to(from)
	var dist:float=p.road_origin.distance_squared_to(q)
	if dist<.577 and dist<=old+.0001:return false
	if p.player.outing:
		var car=p.player.outing.drive
		if car.active or car.parked:
			var center:Vector2=p.road_origin if car.active else car.parked_at
			if center.distance_squared_to(q)<21. and car.obstructs(from,q,center,.377):return false
	for other:Person in p.visible_people:
		if other==a or other.off:continue
		var d:=q.distance_squared_to(other.xz)
		if d<.43 and d<=from.distance_squared_to(other.xz)+.0001:return false
		if d<6.84 and other.role in ["stroller","bike"]:
			var end:=other.xz+other.facing*(1.01 if other.role=="stroller" else .71)
			var start:=other.xz-other.facing*(.71 if other.role=="bike" else .0)
			var closest:=Geometry2D.get_closest_point_to_segment(q,start,end)
			var dist2:=q.distance_squared_to(closest)
			if dist2<.43 and dist2<=from.distance_squared_to(closest)+.0001:return false
	# Natural eye-level collisions have a shorter radius than a zoomed
	# view of the platform. Keep its queue in the preflight beyond 21 m.
	for other:Person in distant:
		if other==a or other.off:continue
		var d:=q.distance_squared_to(other.xz)
		if d<.43 and d<=from.distance_squared_to(other.xz)+.0001:return false
	return true

func open_route(p,a,trail:PackedVector3Array)->bool:
	# Inspect the actual pavement height, glass ends of the pavilion, its
	# bench, the post at the kerb, tree trunks and other people.
	for i in range(1,trail.size()):
		var start:=Town.v2(trail[i-1])
		var end:=Town.v2(trail[i])
		var n:=ceili(start.distance_to(end)/.154)
		var prev:=start
		var h:=trail[i-1].y
		for j in range(1,n+1):
			var q:=start.lerp(end,j/float(n))
			if not p.passable(q,h) or not clear_of_people(p,a,q,prev):return false
			h=p.height(q)
			prev=q
	return true

func entrance(p,a)->PackedVector3Array:
	var start:=Vector3(a.xz.x,a.y,a.xz.y)
	var gate:=floor_at(p,Vector2(APPROACH,FRONT))
	var local:=frame.affine_inverse()*start
	if local.x> -3.58 or absf(local.z)>3.36:return PackedVector3Array()
	var tread:=frame*Vector3(-1.146,.375,FRONT)
	if absf(tread.y-gate.y)>.502:return PackedVector3Array()
	var best:=PackedVector3Array()
	var limit:=8.33
	for side:float in [.0,.49,-.49,1.09,-1.09]:
		var depart:=floor_at(p,Vector2(local.x+.996,clampf(local.z+side,-1.941,1.949)))
		var line_up:=floor_at(p,Vector2(-2.436,FRONT-.057))
		var path:=PackedVector3Array([start,depart,line_up,gate])
		var d:=start.distance_to(depart)+depart.distance_to(line_up)+line_up.distance_to(gate)
		if d<limit and open_route(p,a,path):
			best=path
			limit=d
			continue
		# A tree shades the approach at RNU. Pass by its pavement side,
		# or around the other side when a neighbour is standing there.
		for bend:Vector2 in [Vector2(-4.306,4.223),Vector2(-2.307,2.035)]:
			var around:=floor_at(p,bend)
			var alternative:=PackedVector3Array([start,depart,around,line_up,gate])
			var length:=start.distance_to(depart)+depart.distance_to(around)+around.distance_to(line_up)+line_up.distance_to(gate)
			if length>=limit or not open_route(p,a,alternative):continue
			best=alternative
			limit=length
	return best

func gate_free(p,a,gate:Vector2)->bool:
	if not p.passable(gate,p.height(gate)) or not clear_of_people(p,a,gate,gate):return false
	if p.player.outing:
		var car=p.player.outing.drive
		if car.active or car.parked:
			var center:Vector2=p.road_origin if car.active else car.parked_at
			var far:=center+center.direction_to(gate)*5.
			if car.obstructs(far,gate,center,.432):return false
	return true

func exit_path(p,a,platform:Vector2)->PackedVector3Array:
	var gate:=floor_at(p,Vector2(APPROACH,REAR))
	if not gate_free(p,a,Town.v2(gate)):return PackedVector3Array()
	if absf((frame*Vector3(-1.146,.375,REAR)).y-gate.y)>.502:return PackedVector3Array()
	var base:=frame.affine_inverse()*Vector3(platform.x,gate.y,platform.y)
	for dx:float in [.0,-.856,.75,-1.78,-2.61]:
		for z:float in [-4.842,-5.911,-7.186,-8.71,-3.987]:
			var dest:=floor_at(p,Vector2(base.x+dx,z))
			var q:=Town.v2(dest)
			if not p.scenes.room(p,q,a):continue
			var off:=floor_at(p,Vector2(-3.937,-4.18))
			var path:=PackedVector3Array([gate,off,dest])
			if open_route(p,a,path):return path
	return PackedVector3Array()

func serve(p,bus,platform:Vector2)->void:
	var queue:Array=[]
	for a in p.nearby_idlers:
		if not a.off and a.xz.distance_squared_to(platform)<127. and not p.visible_people.has(a):distant.append(a)
		if a.activity!="wait" or owns(a) or a.off or a.held_for>.0 or a.greet_left>.0:continue
		if a.xz.distance_squared_to(platform)>10.56:continue
		if p.models.heights[a.kind]*a.size>1.894:continue
		queue.append(a)
	var front:=Town.v2(frame*Vector3(APPROACH,.0,FRONT))
	queue.sort_custom(func(a,b):return a.xz.distance_squared_to(front)<b.xz.distance_squared_to(front))
	# Alighting and boarding take different doors. If the kerb is obstructed
	# the passenger stays aboard and tries at the next accessible stop.
	var count:=0
	var departing:Ride
	for r in riders:
		if r.stage=="ride" and not departing and r.standing==0:
			var path:=exit_path(p,r.actor,platform)
			if not path.is_empty():
				r.trail=path
				r.index=0
				r.destination=platform
				r.bus_center=frame.origin
				r.bus_heading=atan2(frame.basis.z.x,frame.basis.z.z)
				r.stage="aisle_out"
				departing=r
				r.shelter=false
				continue
		if r.stage not in ON_FOOT and r.stage!="down":
			r.standing=count
			count+=1
	if count+int(departing!=null)>=POINTS.size():return
	for a in queue:
		var path:=entrance(p,a)
		if path.is_empty():continue
		if departing:
			var here:=frame.affine_inverse()*path[1]
			var verge:=floor_at(p,Vector2(here.x,-2.163))
			departing.connection=PackedVector3Array([verge,path[1],path[0]])
			departing.covered=a.shelter
		var r:=claim(a,p.models)
		r.stage="approach"
		r.destination=platform
		r.trail=path
		r.index=1
		r.standing=count
		r.pause=.14+.26*a.beat
		r.bus_center=frame.origin
		r.bus_heading=atan2(frame.basis.z.x,frame.basis.z.z)
		p.visible_people.erase(a)
		p.nearby_idlers.erase(a)
		break

func vacate(p,a)->void:
	# A visitor may have shifted slightly during the initial room check.
	# In that case the source index and the current anchor straddle a cell.
	var old:=Vector2i((a.anchor/p.CELL).floor())
	if p.corners.has(old) and p.corners[old].has(a):
		p.corners[old].erase(a)
	else:
		for i in range(-1,2):
			for j in range(-1,2):
				var key:=old+Vector2i(i,j)
				if p.corners.has(key):p.corners[key].erase(a)
	var old_block:Vector2i=p.scenes._cell(a.anchor)
	if p.scenes.blockers.has(old_block):p.scenes.blockers[old_block].erase(a)
	p.idlers.erase(a)

func transfer(p,r:Ride)->bool:
	# Walk from the pavement to a free place at the stop. This keeps the
	# queues viable across later services without respawning any passengers.
	var path:=r.connection
	r.connection=PackedVector3Array()
	if path.is_empty():return false
	var dest:=Town.v2(path[-1])
	if not p.scenes.room(p,dest,r.actor):return false
	var start:=Vector3(r.actor.xz.x,r.actor.y,r.actor.xz.y)
	var chosen:=PackedVector3Array([start,path[-1]])
	if not open_route(p,r.actor,chosen):
		chosen=PackedVector3Array([start,path[0],path[-1]])
		if not open_route(p,r.actor,chosen):
			chosen=PackedVector3Array([start,path[1],path[-1]])
			if not open_route(p,r.actor,chosen):return false
	r.trail=chosen
	r.index=1
	r.pause=.34+r.actor.beat*.53
	r.shelter=r.covered
	return true

func change_stop(p,r:Ride)->void:
	var a=r.actor
	if r.stage=="return":vacate(p,a)
	a.anchor=a.xz
	a.entrance=a.xz
	a.home=a.look
	a.shelter=r.shelter and a.xz.distance_squared_to(r.destination)<6.31
	a.activity="wait"
	a.job="watch"
	a.pace=.0
	a.target_place=r.destination
	var here:=Vector2i((a.xz/p.CELL).floor())
	p.corners.get_or_add(here,[]).append(a)
	var diff:Vector2i=(here-p.cell).abs()
	if maxi(diff.x,diff.y)<=1 and not p.idlers.has(a):p.idlers.append(a)
	p.scenes.prepare(p,a)
	if r.stage=="leave":alighted+=1

func turn_back(r:Ride)->void:
	var path:=PackedVector3Array()
	path.append(Vector3(r.actor.xz.x,r.actor.y,r.actor.xz.y))
	for j in range(mini(r.index-1,r.trail.size()-1),-1,-1):path.append(r.trail[j])
	r.trail=path
	r.index=1
	r.stage="return"
	r.waiting=.0
	r.pause=.0

func guide(p,a,step:float,pace:float)->void:
	a.pace=pace
	a.run=.0
	a.distance+=step
	a.phase=fposmod(a.phase+step/(p.models.stride(a.kind)*a.size),1.)

func skirt(p,r:Ride,here:Vector2,goal:Vector2)->bool:
	# A player or another walker can step into an already inspected path.
	# Let the passenger go around instead of leaving them in the road.
	var dir:=here.direction_to(goal)
	var start:=Vector3(here.x,p.height(here),here.y)
	for sign_:float in [1.,-1.]:
		var q:=here+dir*.86+dir.orthogonal()*sign_*1.114
		var via:=Vector3(q.x,p.height(q),q.y)
		var local:=frame.affine_inverse()*via
		if absf(local.z)<6.31 and absf(local.x)<1.674:continue
		if not open_route(p,r.actor,PackedVector3Array([start,via,r.trail[r.index]])):continue
		r.trail.insert(r.index,via)
		r.waiting=.0
		return true
	return false

func clear_landing(p,r:Ride,q:Vector2)->bool:
	var along:=Vector2(sin(r.bus_heading),cos(r.bus_heading))
	if (q-Town.v2(r.bus_center)).dot(along.orthogonal())> -3.76:return false
	return p.scenes.room(p,q,r.actor)

func kerb_route(p,r:Ride,here:Vector2)->bool:
	# A car can park on the original waypoint after the preflight. Walk
	# around either end of it into an open patch on the platform side of
	# the road. Use the heading at arrival even after the bus leaves.
	var along:=Vector2(sin(r.bus_heading),cos(r.bus_heading))
	var toward:=-along.orthogonal()
	var start:=Vector3(here.x,p.height(here),here.y)
	for past:float in [1.32,-1.32,2.983,-2.983,4.14,-4.14]:
		var turn:=here+along*past
		var via:=Vector3(turn.x,p.height(turn),turn.y)
		for reach:float in [1.782,3.319,4.754]:
			var q:=turn+toward*reach
			if not clear_landing(p,r,q):continue
			var path:=PackedVector3Array([start,via,Vector3(q.x,p.height(q),q.y)])
			if not open_route(p,r.actor,path):continue
			r.trail=path
			r.index=1
			r.waiting=.0
			r.connection=PackedVector3Array()
			r.shelter=false
			r.rerouted=true
			return true
	return false

func walk(p,bus,r:Ride,dt:float)->void:
	var a=r.actor
	a.job="walk"
	a.umbrella=move_toward(a.umbrella,.0,dt*1.52)
	if r.stage=="approach" and (not doors_open or r.bus_center.distance_squared_to(frame.origin)>.16):
		turn_back(r)
	var q:Vector2=a.xz
	var goal:=Town.v2(r.trail[r.index])
	var delta:=goal-q
	var facing:float=atan2(delta.x,delta.y) if delta.length_squared()>.00001 else a.look
	a.look=rotate_toward(a.look,facing,dt*5.61)
	a.facing=Vector2(sin(a.look),cos(a.look))
	var speed:=BOARD_SPEED if r.stage=="approach" else 1.275
	speed*=1.-smoothstep(.46,1.614,absf(angle_difference(a.look,facing)))
	if r.pause>.0:
		r.pause-=dt
		speed=.0
	var next:=q.move_toward(goal,speed*dt)
	if not p.passable(next,a.y) or not clear_of_people(p,a,next,q):
		next=q
		r.waiting+=dt
	else:r.waiting=.0
	var moved:=q.distance_to(next)
	a.xz=next
	a.y=move_toward(a.y,p.height(next),dt*1.12)
	guide(p,a,moved,move_toward(a.pace,clampf(moved/maxf(.001,dt*1.244),.0,1.),dt*6.4))
	if r.stage=="approach" and (r.waiting>.52 or bus.wait<2.03):
		turn_back(r)
		return
	if r.stage!="approach" and r.waiting>.23:
		if r.stage=="leave" and clear_landing(p,r,q):
			change_stop(p,r)
			r.stage="done"
		elif not skirt(p,r,q,goal) and not kerb_route(p,r,q):r.waiting=.0
		return
	if next.distance_squared_to(goal)>.00001:return
	r.index+=1
	if r.index<r.trail.size():return
	if r.stage=="approach":
		r.stage="up"
		r.elapsed=.0
		r.at=frame.affine_inverse()*r.trail[-1]
		r.edge=r.at
		r.facing=angle_difference(r.bus_heading,a.look)
		r.index=0
		r.step_phase=a.phase
		return
	if r.stage=="leave" or r.rerouted:
		if transfer(p,r):return
		change_stop(p,r)
	else:
		a.shelter=r.shelter
		a.pace=.0
		a.job="wait"
	r.stage="done"

func pose_world(r:Ride)->void:
	var a=r.actor
	var location:=frame*r.at
	a.xz=Town.v2(location)
	a.y=location.y
	var facing:=frame.basis*Vector3(sin(r.facing),.0,cos(r.facing))
	a.look=atan2(facing.x,facing.z)
	a.facing=Vector2(sin(a.look),cos(a.look))

func footfall(r:Ride,i:int,up:bool)->Vector3:
	# Leave room for the toe uphill and the heel downhill. The yellow strip
	# stands 7 mm proud of each tread. The first and last pairs of footprints
	# share a level, staggered as in the adjoining walk.
	var z:=FRONT if up else REAR
	var p:=Vector3(-.479,FLOOR_Y,z)
	if i<=0:
		if up:p=r.edge
		p.x+=(.109 if i==0 else -.089)*(1. if up else -.84)
	elif i>=4:
		if not up:p=r.edge
		p.x+=(.097 if i==4 else -.092)*(1. if up else -.886)
	else:
		var j:=i-1 if up else 3-i
		var shift:=r.shoe-(.032 if j==2 else .068)
		p=Vector3(-1.146+.192*j-shift,.382+.214*j,z)
	return p

func stairs(bus,r:Ride,dt:float)->void:
	var a=r.actor
	var up:=r.stage=="up"
	var every:=.403 if up else .408
	r.elapsed=clampf(r.elapsed+(-dt if r.retreat else dt),.0,every*5.)
	var step:=r.elapsed/every
	var i:=mini(4,floori(step))
	var t:=step-i
	var before:=footfall(r,i-1,up)
	var support:=footfall(r,i,up)
	var goal:=footfall(r,i+1,up)
	# The loaded foot is fixed. Clear the vertical face before swinging
	# forward on ascent, and get the heel past the lip before descending.
	var across:=smoothstep(.431,.989,t) if up else smoothstep(.011,.565,t)
	var lift:=smoothstep(.052,.723,t) if up else smoothstep(.286,.943,t)
	if up and i==4:lift=smoothstep(.011,.565,t)
	var foot:=before.lerp(goal,across)
	var arc:=sin(PI*t)
	foot.y=lerpf(before.y,goal.y,lift)+(.034 if i==4 else .048)*arc
	var old:=r.at
	var next:=before.lerp(support,.5+t) if t<.5 else support.lerp(goal,t-.5)
	var height:=lerpf(before.y,support.y,smoothstep(.011,.689,t)) if up else lerpf(support.y,goal.y,smoothstep(.371,.978,t))
	var blend:=smoothstep(.0,.48,step)*(1.-smoothstep(4.53,5.,step))
	next.y=height-(.023+.01*cos(TAU*t))*blend
	var side:=1. if i%2==0 else -1.
	if r.step_phase>.5:side=-side
	var travel:=1. if up else -1.
	next.z-=travel*side*.021*arc
	foot.z+=travel*side*(.104+.015*arc)
	support.z-=travel*side*.104
	r.at=next
	r.feet[0 if side>0. else 1]=support
	r.feet[1 if side>0. else 0]=foot
	r.pitch=Vector2.ZERO
	r.pitch[1 if side>0. else 0]=(-.115 if up else .125)*arc
	r.stair=blend
	r.facing=rotate_toward(r.facing,travel*PI*.5,dt*6.31)
	a.phase=fposmod(r.step_phase+.5*step,1.)
	a.pace=.294+.282*(1.-blend)
	a.distance+=r.at.distance_to(old)
	a.job="on_bus"
	a.umbrella=.0
	# Hold the door only for an occupied staircase. Never extend the service
	# for a late arrival on the pavement, or set a moving bus's velocity.
	if bus.wait>.0 and bus.v<.07:bus.wait=maxf(bus.wait,1.48)
	if r.retreat and step<.0001:
		back_inside(r)
		return
	if step<4.9999:return
	r.stair=.0
	r.index=0
	r.elapsed=.0
	if up:
		r.stage="aisle_in"
		boarded+=1
	else:
		pose_world(r)
		r.stage="leave"
		r.index=1
		a.job="walk"

func aisle(p,r:Ride,dt:float)->void:
	var a=r.actor
	var old:=r.at
	var next:=Vector3(.0,FLOOR_Y,POINTS[r.standing])
	if r.stage=="back_inside":
		next=Vector3(.0,FLOOR_Y,REAR)
	elif r.stage=="aisle_in":
		# Thread the gap between the partition by the driver and the first
		# seat rail before turning into the unobstructed central aisle.
		var path:=[Vector3(-.492,FLOOR_Y,4.412),Vector3(-.324,FLOOR_Y,4.108),
			Vector3(-.029,FLOOR_Y,3.966),Vector3(.0,FLOOR_Y,3.552),next]
		next=path[r.index]
	elif r.stage=="aisle_out":
		next=Vector3(.0,FLOOR_Y,REAR) if r.index==0 else Vector3(-.479,FLOOR_Y,REAR)
	var v:=next-old
	var away:=r.stage=="aisle_out"
	var direction:=atan2(v.x,v.z) if v.length_squared()>.0001 else PI+.286
	var turning:=absf(angle_difference(r.facing,direction))
	r.facing=rotate_toward(r.facing,direction,dt*5.32)
	var speed:=(1.03 if away else .924)*(1.-smoothstep(.68,1.81,turning))
	r.at=old.move_toward(next,dt*speed)
	var progress:=old.distance_to(r.at)
	guide(p,a,progress,move_toward(a.pace,clampf(progress/maxf(.001,dt*1.311),.0,1.),dt*5.2))
	a.job="on_bus"
	if r.at.distance_squared_to(next)>.00001:return
	if r.stage=="back_inside":r.stage="ride"
	elif r.stage=="aisle_in":
		r.index+=1
		if r.index==5:r.stage="ride"
	elif away:
		r.index+=1
		if r.index==2:
			r.stage="down"
			r.edge=frame.affine_inverse()*r.trail[0]
			r.step_phase=a.phase
			r.elapsed=.0
			r.index=0

func guard_cars(p,a,bus)->void:
	var street=p.player.town.streets
	if not street.has_method("yield_to"):return
	for other in street.fleet:
		if other==bus or not other.online:continue
		var delta:Vector2=a.xz-other.position
		if delta.length_squared()>576. or absf(delta.cross(other.ahead))>1.82:continue
		var front:float=delta.dot(other.ahead)
		if front< -other.half:continue
		street.yield_to(other,front-other.half-1.11)

func back_inside(r:Ride)->void:
	r.stage="back_inside"
	r.retreat=false
	r.stair=.0
	r.waiting=.0
	r.connection=PackedVector3Array()
	r.index=0
	var slot:=0
	for other in riders:
		if other.stage in ["leave","return","down"]:continue
		other.standing=slot
		slot+=1

func blocked_step(p,bus,r:Ride,dt:float)->bool:
	# A visitor can enter the exit lane while a passenger is still on the
	# stairs. Let them move aside, or back up to the aisle on the same steps.
	if r.stage!="down" or r.retreat or r.elapsed>1.396:return false
	if gate_free(p,r.actor,Town.v2(r.trail[0])):
		r.waiting=.0
		return false
	r.waiting+=dt
	bus.wait=maxf(bus.wait,1.48)
	if r.waiting>.624:r.retreat=true
	return true

func interrupted(r:Ride)->void:
	# A manual time change may re-phase the entire bus duty. A traveller
	# still on the pavement belongs to the old stop, never to the new bus.
	if r.at.x< -1.242:
		var deck:=r.trail[-1] if r.stage=="up" else r.trail[0]
		r.actor.y=deck.y
		if r.stage=="up":
			r.index=r.trail.size()
			turn_back(r)
		else:
			r.stage="leave"
			r.index=0
		return
	r.stair=.0
	r.index=0
	r.elapsed=.0
	if r.stage=="up":
		r.stage="aisle_in"
		boarded+=1
	else:back_inside(r)

func footstep(p,a,dist:float,before:int)->void:
	var phase:=floori(2.*(a.phase-.081))
	if phase<0 or before==phase or a.pace<.27:return
	if dist<41. and p.social.game:p.social.foot(a,dist)
	var marks=p.player.world.snowpack.marks
	if not marks.active:return
	var part:float=a.phase-.5*phase
	var offset:float=(p.models.stride(a.kind)*(Figures.CENTRE-part)+.054)*a.size
	marks.stamp(a.xz+a.facing*offset,a.facing,1. if phase==0 else -1.,a.size,.913)

func tick(p,dt:float,cam:Vector3)->void:
	drawn.clear()
	var street=p.player.town.streets
	var bus=street.line
	if not bus or stops.is_empty():return
	frame=street.aligned(bus.position,bus.ahead)
	var point:=Town.v2(cam)
	doors_open=bus.online and bus.doors>=.881 and bus.v<.07 and bus.wait>1.17
	if not doors_open:served=-1.
	elif dt>.0 and served!=bus.last_stop and stops.has(bus.last_stop) and bus.wait>7.23:
		if point.distance_squared_to(bus.position)<LIMIT:
			served=bus.last_stop
			serve(p,bus,stops[bus.last_stop])
			distant.clear()
	for r in riders:
		var a=r.actor
		a.consider(dt)
		a.off=false
		var entering:=r.stage=="up"
		if r.stage in STAIR and not doors_open:interrupted(r)
		if r.stage in ON_FOOT:
			var step:=floori(2.*(a.phase-.081))
			walk(p,bus,r,dt)
			var near:float=point.distance_squared_to(a.xz)
			if near<96. and r.stage!="up":footstep(p,a,near,step)
		elif r.stage in STAIR:
			if not blocked_step(p,bus,r,dt):stairs(bus,r,dt)
		elif bus.online:
			if r.stage=="aisle_out" and not doors_open:back_inside(r)
			aisle(p,r,dt)
		if entering and r.stage=="aisle_in":vacate(p,a)
		if r.stage not in ON_FOOT and r.stage!="done":
			pose_world(r)
			r.near=bus.online and point.distance_squared_to(a.xz)<LIMIT
			if r.stage in STAIR and r.at.x< -.897:
				guard_cars(p,a,bus)
				if point.distance_squared_to(a.xz)<441.:p.visible_people.append(a)
			continue
		var d:=point.distance_squared_to(a.xz)
		if r.stage!="done":guard_cars(p,a,bus)
		if d<LIMIT:p.nearby_idlers.append(a)
		if d<441.:p.visible_people.append(a)
	for i in range(riders.size()-1,-1,-1):
		var r:=riders[i]
		if r.stage!="done":continue
		claimed.erase(r.actor.uid)
		riders.remove_at(i)

func grip(r:Ride,style:Dictionary)->void:
	var a=r.actor
	var at:=Vector3.ZERO
	var strength:=.0
	if r.stage=="ride":
		at=Vector3(-.379,2.211,HANDLES[r.standing])
		strength=(1.-smoothstep(.0,.51,r.at.z-POINTS[r.standing]))*(1.-smoothstep(.0,.43,a.pace))
	elif r.stage in STAIR:
		var enter:=r.stage=="up"
		# Vertical section of the yellow entry rail, facing into the bus on
		# the way in, towards the kerb on the way out.
		var t:=r.elapsed/(.403 if enter else .408)
		var y:=clampf(r.at.y+1.146,1.311,1.633)
		var ratio:=(y-1.26)/.413
		at=Vector3(lerpf(-.912,-.921,ratio),y,5.405 if enter else -4.58)
		strength=smoothstep(.331,1.267,t)*(1.-smoothstep(2.635,3.664,t))
	style.mode="on_bus"
	style.amount=1.
	style.umbrella=.0
	style.hold=strength
	style.stair=r.stair if r.stage in STAIR else .0
	var local:=Basis(UP,-a.look)
	if style.stair>.0:
		style.foot_l_pitch=r.pitch.x
		style.foot_r_pitch=r.pitch.y
		style.foot_l=local*(frame.basis*(r.feet[0]-r.at)-UP*.006)/a.size
		style.foot_r=local*(frame.basis*(r.feet[1]-r.at)-UP*.006)/a.size
	if strength>.001:
		var hand:Vector3=local*(frame.basis*(at-r.at)-UP*.006)/a.size
		style.rail=hand
		style.side=1. if hand.x>.0 else -1.
		style.support=local*frame.basis.y
	if r.stage in STAIR:style.pitch=-.315
	elif r.stage=="ride":
		style.gaze=-.416+.237*sin(a.age*.679+a.beat*TAU)
		style.pitch=.064*sin(a.age*.91)

func draw(p,dt:float,cam:Vector3)->void:
	for r in riders:
		if not r.near or r.stage in ON_FOOT:continue
		var a=r.actor
		var d:=Town.v2(cam).distance_squared_to(a.xz)
		var detail:=Figures.level_at(d*p.distance_scale)
		var style:Dictionary=a.pose(dt,cam,Vector2.INF,.0,false)
		grip(r,style)
		var who:int=a.get_instance_id()
		var at:=Vector3(a.xz.x,a.y+.006,a.xz.y)
		p.models.draw(at,a.look,a.phase,a.kind,a.dye,a.size,a.pace,.0,detail,false,who,style)
		drawn[who]=[r,detail]

func follow(p)->void:
	# The service moves after the pedestrian pass. Carry only the passenger's
	# two allocated instances (body and shadow) through that exact transform.
	# This avoids a frame of lag at speed without a second crowd render pass.
	if drawn.is_empty():return
	var street=p.player.town.streets
	var bus=street.line
	if not bus or not bus.online:return
	var next:Transform3D=street.aligned(bus.position,bus.ahead)
	if frame==next:return
	var delta:=next*frame.affine_inverse()
	frame=next
	for who:int in drawn:
		var record:Array=drawn[who]
		var r:Ride=record[0]
		var detail:int=record[1]
		pose_world(r)
		for layer in p.models.seasons:
			var base:int=(r.actor.kind+layer*p.models.variants)*5
			for i in [detail,3 if detail==Figures.NEAR else 4]:
				var j:int=base+i
				if j>=p.models.holders.size():continue
				var assigned=p.models.holders[j].get(who)
				if not assigned or assigned[1]!=p.models.tick:continue
				var mesh:MultiMesh=p.models.sets[j]
				var slot:int=assigned[0]
				mesh.set_instance_transform(slot,delta*mesh.get_instance_transform(slot))

