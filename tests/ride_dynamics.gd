extends SceneTree
## --headless --script res://tests/ride_dynamics.gd
## Deterministic bicycle controls, two tyre contacts and first-person view.
const Ride=preload("res://game/leisure/ride.gd")
const Bike=preload("res://game/leisure/bicycle.gd")

class Surface extends World:
	var tilt:=.0
	var grass:=false
	var ledge:=-INF
	func ground(_x:float,z:float)->float:
		return -z*tilt+(.27 if z<ledge else .0)
	func on(_x:float,_z:float)->Color:
		return Color.BLACK if grass else Color.RED

class Crowd:
	var occupied:=true
	func constrain(p:Vector2,q:Vector2,_floor:float,bike:bool)->Vector2:
		return p if bike and occupied and q.y< -6. and q.y<p.y else q

var stage:=Node3D.new()
var w:=Walker.new()
var ground:=Surface.new()
var town:=Town.new()
var flora:=Flora.new()
var ride:=Ride.new()
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<10:push_error(what)
	failures+=1

func start(velocity:=.0,grade:=.0,grass:=false,at:=Vector2.ZERO)->void:
	ride.stop(w)
	w.outing=null
	town.lines.clear()
	town.pools.clear()
	ground.ledge=-INF
	ground.tilt=grade
	ground.grass=grass
	w.put(at.x,at.y,.0,-.24)
	verify(ride.begin(w,stage),"mount on a clear path")
	ride.speed=velocity
	ride.phase=1.
	ride.update_pose(w,.0,.0)

func tick(count:int,hz:int,action:Vector2,snow:=.0,sprint:=false,brake:=false)->void:
	var dt:=1./hz
	for j in count:
		ride.advance(w,dt,action,sprint,brake,snow)
		ride.update_pose(w,dt,.0)

func timing()->void:
	var reference:=Vector2.ZERO
	var reference_yaw:=.0
	var stops:=Vector3.ZERO
	for hz in [20,24,30,60,75,90,120,144]:
		start()
		for action in [Vector2.UP,Vector2(1.,-1.),Vector2.UP,Vector2(-1.,-1.),Vector2.UP,Vector2.DOWN]:
			tick(hz,hz,action,.0,true)
		var finish:=Town.v2(w.position)
		if hz==20:
			reference=finish
			reference_yaw=ride.heading
		verify(absf(angle_difference(ride.heading,reference_yaw))<.003,"slalom heading at %d Hz"%hz)
		verify(finish.distance_to(reference)<.035,"slalom trajectory at %d Hz"%hz)
		var distances:=Vector3.ZERO
		for i in 3:
			start(8.)
			ride.wet=1. if i==1 else .0
			tick(3*hz,hz,Vector2.ZERO,1. if i==2 else .0,false,true)
			verify(ride.speed==.0 and absf(ride.lean)<.001,"braking to a steady stop")
			distances[i]=ride.travelled
		if hz==20:stops=distances
		verify(stops.distance_to(distances)<.026,"stopping distance at %d Hz"%hz)
		verify(distances.x>4. and distances.y>distances.x+.5 and distances.z>distances.y+1.,"dry, wet, snow braking order")
		print("%d Hz slalom offset %.3f m, brake from 8 m/s dry/wet/snow %s m"%[hz,finish.distance_to(reference),distances])

func tracks()->void:
	var max_slip:=.0
	var max_gap:=.0
	var max_angle:=.0
	var min_room:=INF
	var dry:=.0
	for snow:float in [.0,1.]:
		start(8.)
		tick(60,60,Vector2.RIGHT,snow)
		verify(ride.heading<.0 and ride.lean<.0 and w.yaw<ride.heading,"rider and gaze lead into turn")
		if snow==.0:dry=absf(ride.heading)
		else:verify(absf(ride.heading)<.75*dry,"snow widens a turn")
		print("Turn after 1 s from 8 m/s, snow ",int(snow)," yaw %.2f deg"%rad_to_deg(ride.heading))
		var yaw:=ride.heading
		tick(60,60,Vector2.ZERO,snow)
		verify(absf(angle_difference(ride.heading,yaw))<.075,"steering release")
	for v:float in [1.5,3.,5.,8.,10.]:
		for side:float in [-1.,1.]:
			start(v)
			var difference:=angle_difference(ride.front_spin,ride.spin)
			for i in 168:
				var yaw:=ride.heading
				var rear:=Town.v2(w.position)-Ride.along(yaw)*Ride.SIDE
				tick(1,120,Vector2(side if i<98 else -side,.0))
				var after:=Town.v2(w.position)-Ride.along(ride.heading)*Ride.SIDE
				max_slip=maxf(max_slip,120.*absf((after-rear).cross(Ride.along(lerp_angle(yaw,ride.heading,.5)))))
				var rig:=ride.bicycle
				for wheel:MeshInstance3D in [rig.front,rig.rear]:
					var axle_y:=wheel.global_basis.x.y
					var bottom:=wheel.global_position.y-Bike.RIM*sqrt(1.-axle_y*axle_y)-Bike.TYRE
					max_gap=maxf(max_gap,absf(bottom))
				var across:=Basis(Vector3.UP,ride.heading).x
				for arm:MeshInstance3D in rig.arms:
					var offset:=arm.global_position-w.cam.global_position
					min_room=minf(min_room,absf(offset.dot(across)))
				var axle:=rig.front.global_basis.x
				var wheel_yaw:=atan2(-axle.z,axle.x)
				max_angle=maxf(max_angle,absf(angle_difference(wheel_yaw,ride.heading+ride.steering)))
				verify(absf(ride.lean)<.39 and absf(w.cam.global_basis.get_euler().z)<.09,"bounded frame and head roll")
			verify(angle_difference(difference,angle_difference(ride.front_spin,ride.spin))>.01,"front wheel follows longer arc")
	print("Minimum lateral room to shoulder %.1f mm"%(min_room*1000.))
	verify(min_room>.11,"outside sleeve stays clear of downward view")
	verify(max_slip<.001,"rear tyre side slip")
	verify(max_gap<.001,"tilted tyre contact")
	verify(max_angle<.003,"front axle follows the commanded turn")
	print("Rear slip %.3f mm/s, tyre gap %.3f mm, fork deviation %.3f deg"%[max_slip*1000.,max_gap*1000.,rad_to_deg(max_angle)])

func effort()->void:
	verify(Ride.axis(.11)==.0 and Ride.axis(-.11)==.0,"stick dead zone")
	verify(Ride.axis(.5)>.1 and Ride.axis(.5)<.44 and Ride.axis(-1.)== -1.,"stick response")
	start()
	tick(60,60,Vector2.UP)
	verify(ride.speed>2.6 and ride.speed<3.3,"responsive start")
	tick(120,60,Vector2.UP)
	verify(ride.speed>5.1 and ride.speed<5.8,"cruising cadence")
	tick(180,60,Vector2.UP,.0,true)
	verify(ride.speed>8.6 and w.cam.fov>w.fov+3. and ride.posture>.05,"sprint posture and field of view")
	ride.stop(w)
	verify(w.cam.fov==w.fov and not ride.bicycle.visible,"dismount restores field of view")
	start(8.,-.15)
	tick(120,60,Vector2.UP)
	var pedalled:=ride.speed
	start(8.,-.15)
	tick(120,60,Vector2.ZERO)
	verify(ride.speed>8. and pedalled>=ride.speed-.001,"pedalling cannot slow a descent")
	print("Downhill 15%%, start 8 m/s, pedal %.3f m/s, coast %.3f m/s"%[pedalled,ride.speed])
	start(.0,.15,true)
	tick(120,60,Vector2.ZERO,1.)
	verify(w.position==Vector3.ZERO,"parked uphill")
	tick(120,60,Vector2(.0,-.2),1.)
	verify(ride.speed>.09 and not ride.blocked,"gentle input on snow uphill")
	start(5.)
	ride.look_by(w,Vector2(.68,.0),true)
	tick(6,60,Vector2.RIGHT)
	verify(absf(ride.look+.68)<.001 and ride.heading<.0,"free look while steering")
	tick(90,60,Vector2.ZERO)
	verify(absf(ride.look)<.002,"gaze smoothly returns")
	start(5.)
	ride.look_by(w,Vector2(-.37,.0),false)
	tick(42,60,Vector2.UP)
	verify(absf(ride.heading-.37)<.05 and absf(w.yaw-.37)<.005,"mouse steers toward view")
	start()
	tick(60,60,Vector2.DOWN)
	ride.look_by(w,Vector2(.42,.0),false)
	tick(120,60,Vector2.DOWN)
	verify(absf(ride.heading+.42)<.035 and absf(ride.look)<.035,"stable mouse steering in reverse")

func obstacles()->void:
	for kind in ["rail","water","kerb","person","distant"]:
		var here:=Vector2(4256.,4321.) if kind=="distant" else Vector2.ZERO
		start(9.,.0,false,here)
		var crowd:=Crowd.new()
		match kind:
			"rail","distant":town.rail(here+Vector2(-3.,-6.),here+Vector2(3.,-6.))
			"kerb":ground.ledge=-6.
			"water":
				var pool:=PackedVector2Array([Vector2(-3.,-6.),Vector2(3.,-6.),Vector2(3.,-12.),Vector2(-3.,-12.)])
				town.pools.append([Rect2(-3.,-12.,6.,6.),pool,.1,.0,.0])
			"person":w.outing={"host":{"people":crowd},"drive":{"parked":false}}
		for i in 40:
			tick(1,20,Vector2.UP)
			if ride.blocked:break
		verify(ride.blocked and ride.travelled>4. and ride.travelled<=6.01,"swept stop at "+kind)
		var stopped:=w.position
		var spin:=ride.spin
		for i in 40:
			tick(1,30,Vector2.UP)
			verify(ride.blocked and ride.speed==.0 and w.position==stopped and spin==ride.spin,"stable contact at "+kind)
		if kind=="person":
			crowd.occupied=false
			tick(20,20,Vector2.UP)
			verify(not ride.blocked and w.position.z<stopped.z-.8,"released when person leaves")
		else:
			tick(6,20,Vector2.DOWN)
			verify(w.position==stopped,"reverse delay at "+kind)
			tick(16,20,Vector2.DOWN)
			verify(w.position.z>stopped.z+.44 and ride.speed<.0,"reverse out of "+kind)

func run()->void:
	root.add_child(stage)
	w.town=town
	w.world=ground
	w.flora=flora
	town.world=ground
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)
	timing()
	tracks()
	effort()
	obstacles()
	print("Bicycle ",checks," checks, ",failures," failures")
	stage.free()
	quit(1 if failures else 0)
