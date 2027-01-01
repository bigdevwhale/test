extends "res://tests/drive.gd"
## --headless --script res://tests/drive_dynamics.gd
## Replay timed controls on the same road, independent of render frequency.
const KMH := 3.6

func start_at(kmh:float,wet:=.0) -> void:
	reset()
	enter()
	drive.speed = kmh/KMH
	drive.gear = 3 if kmh>=45. else 2 if kmh>23. else 1
	drive.wet = wet

func axis(which:JoyAxis,value:float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pedals() -> void:
	var results := []
	for level:float in [.1,.45,1.]:
		start_at(60.)
		w.active = true
		axis(JOY_AXIS_LEFT_Y,-.44)
		axis(JOY_AXIS_TRIGGER_LEFT,.027+.973*level)
		for i in 72:drive.input(w,1./60.,.0,.0)
		results.append(drive.speed*KMH)
		verify(absf(drive.pressure-level)<.001 and drive.braking,"Trigger pressure or incidental stick input")
		axis(JOY_AXIS_LEFT_Y,.0)
		axis(JOY_AXIS_TRIGGER_LEFT,.0)
	print("LT at 10%, 45%, 100% after 1.2 s from 60 km/h ",results)
	verify(results[2]>16. and results[0]<57. and results[1]-results[2]>10. and results[0]-results[1]>7.,"Brake modulation")
	start_at(.0)
	axis(JOY_AXIS_LEFT_Y,.58)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	for i in 201:drive.input(w,1./60.,.0,.0)
	verify(drive.speed*KMH>49. and drive.gear>=3,"RT kick-off and shifts")
	axis(JOY_AXIS_TRIGGER_RIGHT,.0)
	axis(JOY_AXIS_LEFT_Y,.0)
	w.active = false
	start_at(2.)
	run_for(.25,Vector2.DOWN)
	verify(drive.braking and is_zero_approx(drive.speed) and drive.gear==0,"Brake lamps during the pause before reverse")
	run_for(.63,Vector2.DOWN)
	verify(not drive.braking and drive.gear==-1 and drive.speed<-.6,"Held pedal should back up")
	run_for(.5,Vector2.ZERO,.0,true)
	verify(drive.braking and is_zero_approx(drive.speed),"Handbrake must hold in reverse")
	var distance := []
	for surface:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN]:
		start_at(60.,surface.x)
		run_for(4.,Vector2.ZERO,surface.y,true)
		verify(is_zero_approx(drive.speed),"Emergency stopping")
		distance.append(drive.travelled)
	print("Dry / wet / snow stopping distances ",distance)
	verify(distance[0]>13. and distance[0]<16. and distance[1]>distance[0]*1.12 and distance[2]>distance[1]*1.46,"Road grip during braking")

func turn(hz:float,side:float,locked:bool) -> Vector4:
	start_at(60.)
	var at := Town.v2(w.position)
	var peak := .0
	var last := .0
	var wheel_lock := false
	var rollover := .0
	# Split at control edges. A command lasts exactly the same number
	# of seconds even when it changes between two 144 Hz frames.
	for phase:Vector4 in [Vector4(15,0,0,0),Vector4(8,side,0,0),Vector4(22,side,0,1),Vector4(25,side,-.62,0),
			Vector4(39,0,-.62,0),Vector4(64,0,1,1)]:
		var remain := phase.x/30.
		while remain>.000001:
			var dt := minf(1./hz,remain)
			remain-=dt
			var front := drive.spin
			var rear := drive.rear_spin
			var hold := phase.w>0. and (locked or phase.z>0.)
			drive.advance(w,dt,Vector2(phase.y,phase.z),hold,.0)
			drive.update_pose(w,dt,.0)
			peak=maxf(peak,absf(drive.slip))
			rollover=maxf(rollover,absf(drive.lean))
			if phase.y==.0 and phase.z<.0:last=absf(drive.slip)
			if hold and drive.handbrake>.98 and phase.y!=.0 and is_equal_approx(drive.rear_spin,rear) and absf(drive.spin-front)>.01:
				wheel_lock=true
			verify(not drive.blocked and drive.hit.is_empty(),"Contact on a clear road")
			verify(w.cam.global_transform.is_finite() and w.cam.fov<=w.fov+9.,"Camera bounds")
	verify(is_zero_approx(drive.speed) and last<.08 and absf(drive.yaw_rate)<.00001,"Residual slide after recovery")
	verify(rollover>.018 and rollover<.062,"Suspension transfer")
	verify(wheel_lock==locked,"Rear lock and rolling front pair")
	var delta := Town.v2(w.position)-at
	return Vector4(delta.x*side,delta.y,-side*rad_to_deg(drive.heading),peak)

func consistency() -> void:
	var regular := turn(60.,1.,false)
	var reference := turn(60.,1.,true)
	print("60 km/h. Unlocked and locked (x, z, degrees, peak slip) ",regular," / ",reference)
	verify(reference.z>regular.z+2. and reference.w>4. and reference.w>regular.w*2.,"A locked rear axle should step out")
	verify(reference.z>85. and reference.z<98.,"Recoverable right-angle turn")
	for hz:float in [20.,30.,60.,90.,120.,144.]:
		for side:float in [-1.,1.]:
			var result:=turn(hz,side,true)
			var error:=Vector2(result.x-reference.x,result.y-reference.y).length()
			print("Turn %.0f Hz side %.0f, %.3f m, %.3f deg, peak %.3f m/s"%[hz,side,error,result.z-reference.z,result.w])
			verify(error<.4 and absf(result.z-reference.z)<.87 and absf(result.w-reference.w)<.18,"Handling changed with draw rate or steering side")

func recover(counter:bool) -> float:
	start_at(60.)
	run_for(.25,Vector2.RIGHT)
	run_for(.51,Vector2.RIGHT,.0,true)
	verify(drive.slip< -3.,"Set up a right slide")
	var t:=.0
	while absf(drive.slip)>.5 and t<1.6:
		drive.advance(w,1./120.,Vector2(-.8 if counter else .0,.0),false,.0)
		t+=1./120.
	return t

func look_back() -> void:
	start_at(25.)
	for mode in 3:
		drive.look_by(w,Vector2(.23,-.035),true)
		var aim := drive.look
		drive.camera.rear = true
		run_for(.5,Vector2.ZERO)
		var ahead := Access.forward(drive.heading)
		var rear := Town.v2(w.cam.global_position-w.position)
		verify(not drive.body.inside and rear.dot(ahead)>3.,"Rear view from camera %d"%mode)
		drive.camera.rear = false
		drive.update_pose(w,1./60.,.0)
		verify(drive.look==aim and drive.view_mode==mode and drive.body.inside==(mode==drive.DRIVER),"Rear view lost mouse orbit or cockpit")
		drive.cycle_camera(w)

func rubber() -> void:
	start_at(60.)
	run_for(.35,Vector2.RIGHT,.0,true)
	var paint = drive.rubber
	verify(paint.visible and paint._cursor>1,"No dry braking marks")
	var last:int=paint._cursor
	run_for(.12,Vector2.RIGHT,1.,true)
	verify(paint._cursor==last and not paint._origin.is_finite(),"Rubber on fresh snow")
	ground.asphalt=false
	drive.texture="grass"
	run_for(.12,Vector2.RIGHT,.0,true)
	verify(paint._cursor==last and not paint._origin.is_finite(),"Rubber on grass")
	paint._process(paint.LIFE+.01)
	verify(not paint.visible and not paint.is_processing(),"Expired skid buffer")

func parking_precision() -> void:
	for hz:float in [30.,60.,144.]:
		start_at(.0)
		drive.heading=.53
		w.position=Vector3(3300.,.0,3300.)
		var at:=Town.v2(w.position)
		for i in int(hz*2.):drive.advance(w,1./hz,Vector2(.0,-.074),false,.0)
		var expected:=Access.forward(drive.heading)*drive.travelled
		verify((Town.v2(w.position)-at).distance_to(expected)<.00019 and drive.travelled>.3,"Creeping far from world origin")

func protect_door() -> void:
	start_at(.0)
	var d:=Access.forward(drive.heading)
	var origin:=Town.v2(w.position)-d*13.
	var left:=other(origin-Access.right(d)*2.87,d,6.)
	var right:=other(origin+Access.right(d)*2.87,d,6.)
	drive.guard_traffic(w,.05)
	verify(left.gap>25. and right.gap>25.,"Closed doors block the neighbouring lanes")
	drive.entry.active=true
	drive.entry.room=1.
	drive.guard_traffic(w,.05)
	verify(left.gap<9. and right.gap>25.,"Driver must have space to open the door")
	drive.entry.active=false
	# The old driver remains a pedestrian after the two doors have shut.
	var former:=Node3D.new()
	stage.add_child(former)
	former.global_position=w.position+Vector3.BACK*5.
	drive.road.bystanders[0]={"model":former}
	var rear:=other(origin,d,6.)
	drive.road.protect_drivers(town.streets)
	verify(rear.gap<6. and right.gap>25.,"Traffic failed to yield to departing driver")
	town.streets.fleet.clear()
	run_for(2.6,Vector2.DOWN)
	verify(drive.travelled>.4 and drive.travelled<2.5 and is_zero_approx(drive.speed),"Unsafe reverse past the previous driver")
	drive.road.bystanders.clear()
	former.free()

func fleet() -> void:
	var sprint:={}
	var stopping:={}
	for body:int in Traffic.Vehicles.BODY:
		reset()
		var preset:=drive.Specs.paint(body)
		var taken:=drive.begin(w,stage,{"kind":"hire","group":body,"paint":preset})
		verify(taken and drive.active and drive.spec.group==body and drive.body.group==body,"Wrong delivery")
		if not taken:continue
		var size:=Traffic.Vehicles.measure(body)
		verify(is_equal_approx(drive.road.half_length,size.x+.05) and is_equal_approx(drive.road.half_width,size.y+.029),"Footprint")
		verify(is_equal_approx(drive.road.axle,size.z) and drive.garage.finish==preset,"Wrong wheelbase or colour")
		for i in 840:
			drive.advance(w,1./120.,Vector2.UP,false,.0)
			if drive.speed*KMH>=50.:
				sprint[body]=(i+1)/120.
				break
		verify(sprint.has(body) and not drive.blocked,"Cannot reach 50 km/h on the test road")
		verify(absf(angle_difference(drive.spin*TAU,drive.travelled/size.w))<.0004,"Wheel radius for %d"%body)
		var start:=drive.travelled
		run_for(2.2,Vector2.ZERO,.0,true)
		stopping[body]=drive.travelled-start
		verify(drive.speed==.0 and drive.stop(w),"Brake to a stop and exit")
		verify(drive.parked and drive.occupied(drive.parked_at,.4),"Lost the vehicle on exit")
		var distance:=drive.travelled
		verify(drive.begin(w,stage,drive.garage.personal(drive)),"Re-enter own vehicle")
		verify(drive.spec.group==body and drive.travelled==distance and drive.garage.finish==preset,"Returned to another vehicle")
	print("Standing start to 50 km/h by body ",sprint)
	print("Handbrake from 50 km/h in metres ",stopping)
	if sprint.size()!=Traffic.Vehicles.BODY.size():return
	verify(sprint[37]<sprint[0] and sprint[0]<sprint[35],"Coupe, sedan and classic power")
	verify(stopping[37]<stopping[0] and stopping[0]<stopping[35],"Car grip")

func run() -> void:
	assemble_road()
	pedals()
	consistency()
	var coast := recover(false)
	var counter := recover(true)
	print("Released / countersteered recovery ",coast," / ",counter," seconds")
	verify(counter<coast and coast<1.25,"Countersteering should restore grip sooner")
	look_back()
	rubber()
	parking_precision()
	protect_door()
	fleet()
	print("Driving dynamics checks ",checks,", failed ",failures)
	stage.free()
	quit(1 if failures else 0)
