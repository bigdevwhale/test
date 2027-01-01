extends SceneTree
## --headless --path . --script res://tests/motion_gait.gd
## Add -- full to exercise every seasonal shoe in both gaits.
## Read the same two weighted skin matrices as the renderer, measure the
## bottom vertices of the real shoe against a slope, then stop and turn.
const Figures=preload("res://game/citizens.gd")
const Poses=preload("res://tests/motion.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var figures:=Figures.new()
var failures:=0
var contact:=.0
var below:=.0
var drift:=.0
var joints:=.0
var largest:=.0
var grounded:=0
var total:=0
var flight:=.0

class FloorShape:
	var snow:=.0
	var grade:=.0
	var edge:=.0
	func height(q:Vector2)->float:
		return snow+q.y*grade+(edge if q.y>=1.12 else .0)

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,message:String)->void:
	if ok:return
	if failures<6:push_error(message)
	failures+=1

func shoe(person:int)->Array[Vector4]:
	var arrays:=figures.sets[person*5].mesh.surface_get_arrays(0)
	var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var bind:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM0]
	var weights:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM1]
	var sole:Array[Vector4]=[]
	for i in v.size():
		if v[i].x<.0 or v[i].y>=.039:continue
		var toe:=.0
		for j in 4:
			if bind[4*i+j]==12:toe+=weights[4*i+j]/255.
		sole.append(Vector4(v[i].x,v[i].y,v[i].z,toe))
	check(sole.size()>9,"No sole")
	return sole

func pose(slot:int)->Transform3D:
	var m:=figures.motion
	if m.feet.active.using_clip:
		var bone:=slot+(3 if slot<10 else 7)
		var at:=m.carried(bone,Vector3.ZERO)
		return m.m*Transform3D(Basis(m.carried(bone,X)-at,m.carried(bone,Y)-at,m.carried(bone,Z)-at),at)
	var d:=Poses.posed(m,slot,Vector3.ZERO)
	var basis:=Basis(Poses.posed(m,slot,X)-d,Poses.posed(m,slot,Y)-d,Poses.posed(m,slot,Z)-d)
	return m.m*Transform3D(basis,d)

func measure(points:Array[Vector4],ground:FloorShape,side:int)->float:
	var base:=pose(8+side*4)
	var tip:=pose(9+side*4)
	var low:=INF
	for p in points:
		var at:=Vector3(p.x if side==0 else -p.x,p.y,p.z)
		var v:Vector3=(base*at).lerp(tip*at,p.w)
		low=minf(low,v.y-ground.height(Vector2(v.x,v.z)))
	return low

func standing()->void:
	# A toe touching the floor can hide a floating heel. Check the two
	# regions independently on every seasonal mesh, including children.
	var highest:=.0
	for person in figures.variants*figures.seasons:
		var kind:=person%figures.variants
		var season:=person/figures.variants
		figures.cool=1. if season>0 else .0
		figures.winter=1. if season>1 else .0
		var points:=shoe(person)
		var rear:=INF
		var tip:=-INF
		for p in points:
			rear=minf(rear,p.z)
			tip=maxf(tip,p.z)
		figures.reset()
		figures.motion.clock=4.3
		figures.draw(Vector3(.0,.006,.0),.0,Figures.rest_phase(.0),kind,6,1.,.0,.0,0,false,30000+person,{"mode":"idle","dt":1./30.})
		for side in 2:
			var ankle:=pose(8+side*4)
			var toe:=pose(9+side*4)
			var heel:=INF
			var ball:=INF
			for p in points:
				var local:=Vector3(p.x if side==0 else -p.x,p.y,p.z)
				var h:=(ankle*local).lerp(toe*local,p.w).y
				var along:=inverse_lerp(rear,tip,p.z)
				if along<.25:heel=minf(heel,h)
				elif along>.5:ball=minf(ball,h)
			highest=maxf(highest,maxf(heel,ball))
			check(minf(heel,ball)>-.002 and maxf(heel,ball)<.015,"Unbalanced resting shoe %d / %d"%[person,side])
		figures.show()
	print("Greatest standing clearance across heels and forefeet %.2f mm"%(highest*1000.))

func examine(ground:FloorShape,person:int,run:float,speed:float)->void:
	var m:=figures.motion
	var kind:=person%figures.variants
	var season:=person/figures.variants
	figures.cool=1. if season>0 else .0
	figures.winter=1. if season==2 else .0
	var points:=shoe(person)
	var scale:=.961+.073*fposmod(kind*.293,1.)
	var stride:=figures.stride(kind,run)*scale
	var style:={"mode":"walk","run":run,"ground":ground,"speed":speed,"dt":stride/(speed*96.)}
	var anchor:=Vector3.ZERO
	for j in 96:
		var phase:=j/96.
		var z:=phase*stride
		var root_at:=Vector3(.0,ground.height(Vector2(.0,z))+.006,z)
		figures.reset()
		figures.draw(root_at,.0,phase,kind,3,scale,1.,ground.grade,0,false,person*10+int(run*2.),style)
		if m.feet.active==null:
			check(false,"Missing planted legs")
			return
		var height_a:=measure(points,ground,0)
		var height_b:=measure(points,ground,1)
		below=minf(below,minf(height_a,height_b))
		if run==1. and j in [42,90]:flight=maxf(flight,minf(height_a,height_b))
		if j<=int(lerpf(.583,.334,run)*96.):
			contact=maxf(contact,absf(height_a-.004))
			grounded+=1
		for side in (0 if m.feet.active.using_clip else 2):
			var start:=person*9+side*4
			var slot:=6+side*4
			for k in 4:
				var local:=m.ankles[start+k]
				var x:=Poses.posed(m,slot+k,local)
				var y:=m.carried(0,local) if k==0 else Poses.posed(m,slot+k-1,local)
				joints=maxf(joints,x.distance_to(y))
		# Mid-stance has a fixed footprint, including on an incline. At
		# push-off the metatarsal rises while the toe still bears the load.
		# Test height on the actual sole above and drift in the ground plane.
		if j>=11 and j<=int(lerpf(.554,.331,run)*96.):
			var centre:=m.ankles[person*9+2]+Vector3(.0,-m.feet.shape.x,m.ankles[person*9+3].z-m.ankles[person*9+2].z+.004)
			var at:=pose(8)*centre
			if j==11:anchor=at
			else:drift=maxf(drift,Vector2(at.x-anchor.x,at.z-anchor.z).length())
		total+=1
		figures.show()

func stop_and_turn(ground:FloorShape,kind:int,speed:float,phase:float)->void:
	var frames:=214
	var m:=figures.motion
	var dt:=1./60.
	figures.winter=1.
	figures.cool=1.
	var style:={"mode":"walk","dt":dt,"ground":ground}
	var where:=Vector2.ZERO
	var prior:=[Vector3.ZERO,Vector3.ZERO]
	var rest_step:=.0
	var tip:=.0
	var id:=1100+int(phase*100.)+kind*128
	for j in frames:
		var t:=j*dt
		var pace:=1.-smoothstep(.421,.779,t)+smoothstep(2.84,3.187,t)
		var yaw:=PI*smoothstep(1.121,2.526,t)
		style.speed=speed*pace
		style.run=smoothstep(1.37,2.38,style.speed)
		var step:float=dt*style.speed
		if pace<=.0001:phase=Figures.rest_phase(phase)
		phase=fposmod(phase+step/figures.stride(kind,style.run),1.)
		where+=Vector2(sin(yaw),cos(yaw))*step
		var at:=Vector3(where.x,ground.height(where)+.006,where.y)
		figures.reset()
		figures.draw(at,yaw,phase,kind,4,1.,pace,ground.grade,0,false,id,style)
		var smaller:=INF
		for side in 2:
			var now:=pose(8+side*4)*m.ankles[(kind+2*figures.variants)*9+side*4+2]
			var jump:=now.distance_to(prior[side])
			if j>0 and jump>largest:
				largest=jump
				if jump>.18:print("large motion ",kind," frame ",j," side ",side," from ",prior[side]," to ",now)
			prior[side]=now
			smaller=minf(smaller,jump)
		if t>1.3 and t<2.5:
			rest_step=maxf(rest_step,smaller)
		tip=maxf(tip,absf(m.lift_y))
		figures.show()
	check(rest_step<.002,"Both planted feet turned at once: %.1f mm"%(rest_step*1000.))
	print("Stop ",kind," planted slip %.1f mm, height compensation %.1f mm"%[rest_step*1000.,tip*1000.])

func recover(ground:FloorShape)->void:
	# A stationary resident should return to the inexpensive idle clip
	# once the last corrective step has arrived on a flat stretch of path.
	var m:=figures.motion
	var inactive:=0
	var change:=.0
	var dt:=1./60.
	figures.cool=.0
	figures.winter=.0
	for i in 12:
		var kind:int=[1,3,7,10,17,25][i%6]
		var phase:=fposmod(.044+i*.277,1.)
		var speed:=1.29 if i<6 else 3.21
		var style:={"mode":"walk","ground":ground,"dt":dt}
		var z:=.0
		var before:=[Vector3.ZERO,Vector3.ZERO]
		var solved:=false
		for j in 198:
			var t:=dt*j
			var pace:=1.-smoothstep(.243,.538,t)
			var yaw:=(2.83 if i%2 else .24)*smoothstep(.791,1.21,t)
			style.run=smoothstep(1.37,2.38,speed*pace)
			z+=speed*pace*dt
			if pace<=.0001:phase=Figures.rest_phase(phase)
			phase=fposmod(phase+speed*pace*dt/figures.stride(kind,style.run),1.)
			figures.reset()
			figures.motion.clock=t+1.3
			figures.draw(Vector3(.0,ground.snow+.006,z),yaw,phase,kind,3,1.,pace,.0,0,false,6000+i,style)
			for side in 2:
				var at:=pose(8+4*side)*m.ankles[kind*9+4*side+2]
				if solved and m.feet.active.using_clip:change=maxf(change,at.distance_to(before[side]))
				before[side]=at
			solved=not m.feet.active.using_clip
			figures.show()
		if not solved:inactive+=1
	print("Idle clips restored ",inactive,"/12, maximum change %.2f mm"%(change*1000.))
	check(inactive==12 and change<.012,"Flat-footed idle kept using IK or jumped on release")

func pivot(ground:FloorShape,kind:int,direction:float,rate:int)->void:
	# Follow both the heel and tip through the same 1.38 s turnaround
	# as the route controller. An ankle alone can hide a rotating sole.
	var m:=figures.motion
	figures.cool=1.
	figures.winter=1.
	var person:=kind+2*figures.variants
	var points:=shoe(person)
	var dt:=1./rate
	var action:={"mode":"walk","ground":ground,"dt":dt,"freedom":1.}
	var before:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	var reach:=[.0,.0]
	var tallest:=[.0,.0]
	var moves:=0
	var swing:=-1
	var slip:=.0
	var contact_error:=.0
	var chest:=.0
	var eyes:=.0
	var first:=PI
	var start:=direction*2.35
	var id:=14000+rate*100+kind
	for frame in ceili(2.24*rate):
		var t:=frame*dt
		var turn:=PI*smoothstep(.22,1.60,t)
		var yaw:=wrapf(start+direction*turn,-PI,PI)
		var at:=Vector3(.0,ground.snow+.006,.0)
		action.clock=t+4.41
		figures.reset()
		m.clock=action.clock
		figures.draw(at,yaw,Figures.rest_phase(.0),kind,6,1.,.0,ground.grade*cos(yaw),0,false,id,action)
		var motion:=m.states.get_pixel(49,m.row)
		var torso:=m.states.get_pixel(21,m.row)
		var gaze:=m.states.get_pixel(1,m.row)
		chest=maxf(chest,direction*torso.g)
		eyes=maxf(eyes,direction*gaze.r)
		var low:=INF
		var least:=INF
		for side in 2:
			var elevation:=measure(points,ground,side)
			low=minf(low,elevation)
			tallest[side]=maxf(tallest[side],elevation)
			if elevation>.036:
				reach[side]=maxf(reach[side],motion.r*(-1. if side==0 else 1.))
				if swing!=side:
					if moves==0:
						first=turn
						check(side==(0 if direction>.0 else 1),"Turn opened on the wrong side")
					moves+=1
					swing=side
			var delta:=.0
			for toe in 2:
				var j:=2*side+toe
				var local:=m.ankles[person*9+4*side+2+toe]+Z*(.068 if toe else -.061)
				var world:=pose(8+4*side+toe)*local
				var pt:=Vector2(world.x,world.z)
				delta=maxf(delta,pt.distance_to(before[j]))
				before[j]=pt
			least=minf(least,delta)
		if t>.25 and t<1.6:
			slip=maxf(slip,least)
			contact_error=maxf(contact_error,absf(low-.004))
		figures.show()
	print("Pivot %d at %d Hz, %d steps, first %.1f deg, rise %.1f/%.1f mm, slip %.2f mm, floor %.2f mm"%[kind,rate,moves,rad_to_deg(first),tallest[0]*1000.,tallest[1]*1000.,slip*1000.,contact_error*1000.])
	check(slip<.002 and contact_error<.006,"Pivot lost the supporting shoe")
	check(moves>=4 and moves<=7 and first<.48,"Pivot hesitated or shuffled")
	check(minf(tallest[0],tallest[1])>.053 and maxf(tallest[0],tallest[1])<.114,"Missing or oversized turn step")
	check(minf(reach[0],reach[1])>.024 and chest>.128 and eyes>.26,"No transfer of weight or gaze")

func brake(ground:FloorShape,kind:int,rate:int,phase:float,sudden:bool)->void:
	# A transition can begin late in stance or while both shoes are
	# airborne. Check the footprint through the changing contact window.
	var m:=figures.motion
	figures.cool=.0
	figures.winter=.0
	var points:=shoe(kind)
	var dt:=1./rate
	var action:={"mode":"walk","ground":ground,"dt":dt,"freedom":1.}
	var z:=.0
	var slip:=.0
	var descent:=.0
	var gap:=.0
	var anchors:=[Vector2.INF,Vector2.INF]
	var id:=24000+kind*128+rate+int(sudden)
	for frame in ceili(4.52*rate):
		var t:=frame*dt
		var pace:=smoothstep(.15,.435,t)*(1.-smoothstep(3.43,3.719,t))
		var run:=1. if sudden else smoothstep(.57,1.64,t)*(1.-smoothstep(2.27,3.35,t))
		var speed:=lerpf(1.17,2.95,run)*pace
		action.run=smoothstep(1.37,2.38,speed)
		action.clock=t
		action.speed=speed
		if pace<=.0001:phase=Figures.rest_phase(phase)
		phase=fposmod(phase+dt*speed/figures.stride(kind,action.run),1.)
		z+=speed*dt
		figures.reset()
		m.clock=t
		figures.draw(Vector3(.0,ground.snow+.006,z),.0,phase,kind,6,1.,pace,.0,0,false,id,action)
		var track:=m.feet.active
		descent=maxf(descent,absf(m.lift_y))
		if action.run<.035 and track.run<.035:
			gap=maxf(gap,minf(measure(points,ground,0),measure(points,ground,1)))
		for side in 2:
			var foot:=track.left if side==0 else track.right
			var plant:=not track.using_clip and track.moving>.044 and foot.held
			if plant and anchors[side].is_finite():
				slip=maxf(slip,foot.origin.distance_to(anchors[side]))
			anchors[side]=foot.origin if plant else Vector2.INF
		figures.show()
	print("Brake %d at %d Hz, slip %.2f mm, vertical compensation %.1f mm, clearance while walking %.1f mm"%[kind,rate,slip*1000.,descent*1000.,gap*1000.])
	check(slip<.002 and descent<.041 and gap<.013,"Shoe slipped or hips dropped during walk/run transition")

func timing(ground:FloorShape)->void:
	var seconds:=120
	var start:=Time.get_ticks_usec()
	var action:={"mode":"walk","dt":1./60.,"speed":1.26,"ground":ground}
	for i in seconds:
		figures.reset()
		for kind in 17:
			var d:float=i*.021
			var phase:=fposmod(d/figures.stride(kind),1.)
			figures.draw(Vector3(kind,ground.height(Vector2(kind,d))+.006,d),.0,phase,kind,4,1.,1.,.0,0,false,kind+1,action)
		figures.show()
	print("17 close walkers, grade %.3f, %.3f ms/frame"%[ground.grade,(Time.get_ticks_usec()-start)/(seconds*1000.)])

# Cross a path seam and sidestep either way, including at the angle wrap.
# Keep the route tangent fixed so that collision avoidance is independent.
func sidestep()->void:
	var walkers:=preload("res://game/people.gd")
	for rate:int in [24,30,60,120]:
		var dt:=1./rate
		for heading:float in [.0,.73,3.14,-3.141]:
			for side:float in [-1.,1.]:
				for hold:float in [.0,1.]:
					var a:=walkers.Resident.new()
					a.look=heading
					var axis:=Vector2(sin(heading),cos(heading))
					a.facing=axis
					a.joint_hold=hold
					var velocity:=axis*1.1+Vector2(axis.y,-axis.x)*side
					for i in rate:
						var prev:=a.look
						walkers.face_step(a,velocity*dt,dt)
						check(absf(angle_difference(prev,a.look))<3.87*dt,"Sudden turn on sidestep")
					var amount:=angle_difference(heading,a.look)*side
					check(amount>.23 and amount<.27 if hold>.0 else amount>.64 and amount<.70,"Wrong sidestep yaw")
					check(a.facing==axis,"Visible turn changed the route tangent")
					for i in rate:walkers.face_step(a,Vector2.ZERO,dt)
					check(absf(angle_difference(heading,a.look))<.001,"Facing across path after stopping")

func test()->void:
	sidestep()
	var stage:=Node3D.new()
	root.add_child(stage)
	figures.build(stage)
	var shape:=FloorShape.new()
	if not figures.motion.enabled or not figures.motion.has_walk:
		stage.free()
		push_error("Missing fitted walking atlas")
		quit(1)
		return
	standing()
	var full:=OS.get_cmdline_user_args().has("full")
	var cast:=range(figures.variants*figures.seasons) if full else [0,1,3,9,17,25,31,43,60,65,66,72,81]
	for person:int in cast:
		shape.snow=.156 if person>=56 else .0
		shape.grade=.0 if person<28 else (.16 if person%2==0 else -.183)
		examine(shape,person,.0,1.22)
		if full or person in [0,1,17,25,43,60,72,81]:examine(shape,person,1.,3.12)
	print("Steps ",total,", ",grounded," contacts. Contact error %.2f mm, drift %.2f mm, lowest %.2f mm, joint %.3f mm, airborne %.2f mm"%[contact*1000.,drift*1000.,below*1000.,joints*1000.,flight*1000.])
	check(contact<.006 and below>-.004,"Missed surface")
	check(drift<.003 and joints<.0005,"Foot slid or limb stretched")
	check(flight>.036,"Lost running flight")
	shape.grade=.0
	for phase in [.0,.097,.285,.412]:
		stop_and_turn(shape,3,1.24,phase)
		stop_and_turn(shape,17,2.96,phase)
	shape.grade=.165
	stop_and_turn(shape,10,.88,.734)
	print("Largest ankle travel at 60 fps %.2f mm"%(largest*1000.))
	for rate in [24,30,60,120]:
		shape.grade=.0
		pivot(shape,3,1.,rate)
		shape.grade=.165
		pivot(shape,10,-1.,rate)
	timing(shape)
	shape.grade=.0
	shape.snow=.0
	for rate in [30,60]:
		brake(shape,5,rate,.01,false)
		brake(shape,5,rate,.01,true)
		brake(shape,11,rate,.56,false)
		brake(shape,17,rate,.56,true)
	recover(shape)
	timing(shape)
	stage.free()
	print("Foot failures ",failures)
	quit(1 if failures>0 else 0)
