extends "res://tests/car_hands_studio.gd"
## --headless --script res://tests/drive_models.gd
## Optional GPU shots: --script res://tests/drive_models.gd -- series_name [body_id ...]
## Exercises only the player and the shared road models, without loading a city.
const COLOURS:=["254966","4f7564","c49b67","a68e7f","a74836","52736f","bd5934","e2d4b8","5975a1"]
var gpu:=false
var photo:=false
var series:=""

func shot(tag:String,eye:=Vector3.ZERO,aim:=Vector3.ZERO,angle:=59.) -> void:
	if not photo:return
	if not eye.is_zero_approx():
		w.cam.fov=angle
		w.cam.global_position=drive.body.to_global(eye)
		w.cam.look_at(drive.body.to_global(aim))
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var filename:=series+"_%02d_%s.jpg"%[drive.body.group,tag]
	verify(root.get_texture().get_image().save_jpg(filename,.96)==OK,"Save "+filename)

func verify_wheels(model:ArrayMesh,dims:Vector4) -> void:
	var a:=model.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var joints:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var minimum:=Vector4.INF
	var left:=Vector4.INF
	var right:=-Vector4.INF
	for i in points.size():
		var p:=points[i]
		var j:=joints[i]
		if absf(j.y-dims.w)>.001 or absf(absf(j.x)-dims.z)>.001:continue
		if Vector2(p.y-dims.w,p.z-j.x).length()<dims.w-.0001:continue
		var k:=(0 if j.x>.0 else 2)+(0 if p.x>.0 else 1)
		minimum[k]=minf(minimum[k],p.y)
		left[k]=minf(left[k],absf(p.x))
		right[k]=maxf(right[k],absf(p.x))
	for i in 4:
		verify(absf(minimum[i])<.001,"Tyre off the road")
		verify(absf((left[i]+right[i])*.5-dims.y+.119)<.002,"Wrong steering pivot")

func verify_paint(car,shade:Color,number:int) -> void:
	var paint:Color=car.paint
	var rgb:=Vector3(paint.r,paint.g,paint.b)
	verify(floori(paint.a)==number and rgb.is_equal_approx(Vector3(shade.r,shade.g,shade.b)),"Paint or plate lost")
	verify(car.panel.finish.is_equal_approx(paint),"Door paint mismatch")
	if gpu:
		verify(car.exterior.multimesh.get_instance_custom_data(0).is_equal_approx(paint),"Body paint upload")
		verify(car.panel.skin.multimesh.get_instance_custom_data(0).is_equal_approx(paint),"Door paint upload")

func check_car(id:int) -> void:
	var model:ArrayMesh=town.streets.models[id]
	var car=drive.body
	var original_vertices:=model.surface_get_array_len(0)
	var original_triangles:=model.surface_get_array_index_len(0)
	var shade:=Color(COLOURS[Vehicles.BODY.find(id)]).srgb_to_linear()
	var number:=posmod(id*19+12,64)
	shade.a=float(number)+.57
	drive.dimensions(id)
	var stamp:=Time.get_ticks_usec()
	car.select_model(id,shade)
	var cost:=(Time.get_ticks_usec()-stamp)*.001
	print("Body ",id,", selected in %.2f ms"%cost,", pivot ",car.hinge,", handle ",car.door_handle())
	verify(car.group==id and car.plate==number,"Wrong model or number")
	verify(car.panel.ready_to_open,"Missing door for body %d"%id)
	if not car.panel.ready_to_open:return
	verify(car.panel.reverse!=null and car.panel.blinkers!=null,"Missing optical surfaces")
	verify((car.panel.spokes.mesh!=null)==(id!=0),"Wrong steering wheel")
	verify((car.panel.console_panel.mesh!=null)==(id!=0),"Wrong console")
	verify(car.shell.get_surface_count()==car.complete.get_surface_count()-2,"Double glazing in detailed cockpit")
	var dims:=Vehicles.measure(id)
	verify_wheels(car.complete,dims)
	verify(is_equal_approx(car.tyres.track,dims.y-.119) and is_equal_approx(car.tyres.radius,dims.w),"Wheel track or radius")
	verify(car.tyres.axle==dims.z and car.headlights[0].position.z< -dims.x,"Headlamps or axles")
	verify(car.headlights[0].position.x<.0 and car.headlights[1].position.x>.0 and car.tail.position.z>dims.x,"Lighting geometry")
	var handle:Vector3=car.door_handle()
	var rail:Vector3=car.rail
	var arm:float=handle.distance_to(car.hinge)
	verify(absf(handle.x+dims.y)<.045 and handle.z>.0 and handle.y>.60 and handle.y<.985,"Handle placement")
	var delta:=Vector3.UP*Vehicles.seat_lift(id)
	verify(car.eye().distance_to(car.cabin.seat+delta)<.00001,"Driver eye height")
	verify(car.cabin.driver.position.distance_to(car.cabin.wheel.position)<.00001,"Hands lost the steering column")
	drive.view_mode=drive.CHASE
	drive.reset_camera(w)
	car.door(.0,.0)
	await shot("park",Vector3(-3.59,1.52,2.547),Vector3(-.26,.873,-.111))
	for i in 61:
		var progress:=float(i)/60.
		var amount:=smoothstep(.08,.42,progress)*(1.-smoothstep(.64,.94,progress))
		drive.update_pose(w,1./60.,.0)
		car.door(amount,progress)
		verify(absf(car.door_handle().distance_to(car.hinge)-arm)<.00001,"Hinge stretch")
		verify(car.cabin.driver.visible==(progress>=.62),"Hands outside entry window")
		if progress>=.62 and progress<.792:
			var hand:Vector3=car.cabin.driver.transform*car.cabin.driver.arms[0].model.position
			verify(hand.distance_to(car.rail)<.016,"Left hand missed the inner door pull")
		verify(absf(car.rail.distance_to(car.door_handle())-rail.distance_to(handle))<.00001,"Latch detached")
		if i==30:
			verify(car.door_handle().x< -dims.y-.667,"Door opened inward")
			await shot("open",Vector3(-3.59,1.52,2.547),Vector3(-.26,.873,-.111))
			await shot("sill",Vector3(-1.833,1.213,.678),Vector3(-.768,.729,-.103),71.)
		if i==43:await shot("pull",Vector3(-2.282,1.341,.769),Vector3(-.731,.736,-.211),57.)
	verify(car.door_handle().distance_to(handle)<.00001,"Door did not latch")
	verify(model.surface_get_array_len(0)==original_vertices and model.surface_get_array_index_len(0)==original_triangles,"Modified shared mesh")
	verify_paint(car,shade,number)
	drive.cycle_camera(w)
	verify(car.inside and car.cabin.visible and car.panel.skin.multimesh.mesh==car.panel.shell,"Cockpit visibility")
	await shot("view")
	car.cabin.update_cabin(true,24.3,.0,4726.,true,3,45251.)
	var engine:Vector4=car.cabin.material.get_shader_parameter("engine")
	verify(engine.is_equal_approx(Vector4(87.48,4726.,.0,1.)),"Instrument readout")
	verify(is_equal_approx(car.cabin.trip,45.251),"Trip odometer")
	await shot("running")
	drive.look_by(w,Vector2(-1.166,.239),true)
	drive.update_pose(w,.016,.0)
	car.door(.728,.746)
	await shot("seat")
	verify(car.panel.swinging[0].visible and car.panel.fixed[0].visible,"Closed over the open door")
	car.door(.0,1.)
	drive.cycle_camera(w)
	drive.cycle_camera(w)
	drive.gear=-1
	drive.update_pose(w,.016,1.)
	verify(car.rear.visible and car.rear.mesh==car.panel.reverse and car.tail.visible,"Reversing light")
	await shot("lamps",Vector3(-1.629,.947,4.91),Vector3(-.16,.765,1.01),43.)
	drive.gear=0
	car.park(car.global_transform,.28,.7)
	verify(car.indicators.mesh==car.panel.blinkers,"Parking indicator")
	verify(not car.cabin.driver.visible and not car.inside and car.indicators.visible,"Parking lights or driver after exit")
	verify_paint(car,shade,number)
	car.exit_view(true)
	car.door(.63,.76)
	verify(car.cabin.visible and car.cabin.driver.lap.visible,"Low-resolution cockpit on exit")
	verify(car.exterior.multimesh.mesh==car.shell and car.panel.skin.multimesh.mesh==car.panel.shell,"Shell on exit")
	engine=car.cabin.material.get_shader_parameter("engine")
	verify(engine.is_zero_approx(),"Engine still running on exit")
	car.exit_view(false)
	car.door(.0,.0)
	verify(not car.cabin.visible and not car.cabin.driver.visible and not car.cabin.driver.lap.visible,"Driver remains after exit")
	verify(car.exterior.multimesh.mesh==car.complete and car.panel.skin.multimesh.mesh==car.panel.outside,"Shell after exit")

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	gpu=DisplayServer.get_name()!="headless"
	if not gpu:print("Headless renderer: checking CPU paint and plate data, skipping GPU MultiMesh readback.")
	photo=gpu and not args.is_empty() and args[0].is_valid_filename()
	if photo:
		series="res://build/transport/display/"
		DirAccess.make_dir_recursive_absolute(series)
		series+=args[0]
	studio()
	sun.rotation_degrees=Vector3(-37.,-51.,.0)
	root.msaa_3d=Viewport.MSAA_4X if photo else Viewport.MSAA_DISABLED
	for group:int in Vehicles.BODY:
		if group!=0:Vehicles.contact(town.streets.models[group],group,ground)
	reset()
	enter()
	var all:=Vehicles.BODY.duplicate()
	all.append(0)
	for id:int in all:
		if args.size()>1 and not args.has(str(id)):continue
		await check_car(id)
	stage.free()
	print("Player models ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
