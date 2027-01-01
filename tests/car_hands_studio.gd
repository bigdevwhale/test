extends "res://tests/drive.gd"
## Isolated first-person steering study. No city build or saved game.
## --script res://tests/car_hands_studio.gd -- series_name [frames|seasons|door]
const Hands=preload("res://game/leisure/car_hands.gd")
const Vehicles=preload("res://game/vehicles.gd")
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var hands:Hands
var prefix:="res://build/folk/"
var base:=Transform3D.IDENTITY
var number:=0

func ground_patch(at:Vector3,size:Vector3,colour:String) -> void:
	var model:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=size
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=Color(colour)
	shape.material=skin
	model.mesh=shape
	stage.add_child(model)
	model.position=at

func studio() -> void:
	root.add_child(stage)
	w.town=town
	w.world=ground
	w.flora=flora
	town.world=ground
	town.streets=Traffic.new()
	ground.city={"streets":[{"p":[[.0,600.],[.0,-1600.]],"w":7.5}]}
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)
	var level:=Image.create(8,8,false,Image.FORMAT_RF)
	level.fill(Color.BLACK)
	ground.tex.height_tex=ImageTexture.create_from_image(level)
	var paint:=ShaderMaterial.new()
	paint.shader=load("res://game/sh/car.gdshader")
	var fleet=town.streets
	var gloss:=Vehicles.assemble(fleet.models,fleet.radii,paint)
	ground.feed(gloss)
	ground.feed(paint)
	Vehicles.contact(fleet.models[0],0,ground)
	sun.rotation_degrees=Vector3(-38.,-23.,.0)
	sun.shadow_enabled=true
	sun.light_energy=1.77
	sun.light_color=Color("fff3dc")
	sun.light_angular_distance=.48
	sun.directional_shadow_max_distance=42.
	stage.add_child(sun)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b1c6ce")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dbe4f3")
	env.ambient_light_energy=.455
	var world:=WorldEnvironment.new()
	world.environment=env
	stage.add_child(world)
	ground_patch(Vector3(0.,-.13,.0),Vector3(250.,.21,263.),"737d49")
	ground_patch(Vector3(0.,-.054,.0),Vector3(8.9,.108,253.),"787d82")
	for i in 33:
		ground_patch(Vector3(.0,.003,6.8*(i-16)),Vector3(.126,.004,3.376),"dddacb")
	for side:float in [-1.,1.]:
		ground_patch(Vector3(side*4.4,.01,.0),Vector3(.232,.211,253.),"928e86")
		ground_patch(Vector3(side*4.043,.003,.0),Vector3(.113,.004,253.),"e6e5d7")
		for i in 13:
			ground_patch(Vector3(side*5.68,3.6,17.4*(i-6)),Vector3(.132,7.2,.132),"525b64")

func expose(title:String,angle:float,fov:=68.,aim:=Vector3.ZERO,dt:=.0) -> void:
	w.cam.global_transform=base
	w.cam.fov=fov
	if aim!=Vector3.ZERO:w.cam.look_at(drive.body.to_global(aim))
	drive.wheel_angle=.558*angle/Hands.LOCK
	var previous:=hands.phase
	var elapsed:=hands.clock
	var rate:=hands.rate
	var effort:=hands.effort
	drive.body.pose(drive.body.global_transform,drive,true,.0)
	# Capture reproducible steering samples independent of GPU render time.
	hands.phase=previous
	hands.clock=elapsed
	hands.rate=rate
	hands.effort=effort
	hands.turn(angle,dt)
	for n in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var dest:=prefix+"_%02d_%s.jpg"%[number,title]
	var saved:=image.save_jpg(dest,.984)
	verify(saved==OK,"Could not save "+dest)
	print(title," angle %.2f phase %.2f"%[angle,hands.phase])
	number+=1

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_valid_filename():
		push_error("Expected a label")
		quit(1)
		return
	if args.size()>1 and args[1]=="door":prefix="res://build/transport/hands_motion/"
	DirAccess.make_dir_recursive_absolute(prefix)
	prefix+=args[0]
	studio()
	reset()
	enter()
	drive.cycle_camera(w)
	var cabin=drive.body.cabin
	hands=cabin.driver
	drive.gear=3
	drive.speed=17.
	drive.rpm=3750.
	drive.travelled=16432.
	base=w.cam.global_transform
	var column:Vector3=cabin.wheel.position
	if args.size()>1 and args[1]=="door":
		hands.timepiece(14.55)
		RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,1.,.0,.0))
		for p:float in [.62,.67,.735,.78,.812,.84,.86,.88,.90,.925,.947,.965,.98,1.]:
			w.cam.global_transform=base
			drive.wheel_angle=.0
			drive.body.pose(drive.body.global_transform,drive,true,.0)
			hands.turn(.0,.0)
			drive.body.door(1.-smoothstep(.64,.94,p),p)
			w.cam.fov=65.
			w.cam.look_at(drive.body.to_global(column.lerp(drive.body.rail,.69-.41*smoothstep(.78,.93,p))))
			for n in 3:await process_frame
			await RenderingServer.frame_post_draw
			var image:=root.get_texture().get_image()
			var dest:=prefix+"_%03d_door.jpg"%roundi(1000.*p)
			verify(image.save_jpg(dest,.984)==OK,"Save "+dest)
			number+=1
	elif args.size()>1 and args[1]=="seasons":
		hands.timepiece(14.55)
		RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,1.,.0,.0))
		await expose("road",.0)
		await expose("wheel",.0,61.,column)
		await expose("watch",.0,24.,column+Vector3(-.194,.01,.02))
		await expose("right",.0,24.,column+Vector3(.175,.021,.0))
		await expose("catch",.919,62.,column)
		await expose("cross",-1.02,77.,column+Vector3(.0,-.153,.103))
		drive.throttle=.781
		drive.braking=false
		hands.support(.781,false,.0)
		await expose("gas",.0,76.,Vector3(-.378,.731,-.281))
		drive.throttle=.0
		drive.braking=true
		hands.support(.0,true,.0)
		await expose("brake",.0,76.,Vector3(-.378,.731,-.281))
		var ahead:=base
		for yaw:float in [-2.112,.0,1.739]:
			var pose:=Basis.from_euler(Vector3(-1.046,yaw,.0))
			base=Transform3D(drive.body.global_basis*pose,ahead.origin)
			await expose("lap",yaw*.54,90.)
		base=ahead
		RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,.0,1.,.0))
		await expose("autumn",.0,61.,column)
		await expose("coat",-1.02,77.,column+Vector3(.0,-.153,.103))
		RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,.0,.0,1.))
		await expose("snow",.0,61.,column)
		await expose("glove",.0,24.,column+Vector3(.175,.021,.0))
		await expose("winter",-.71,77.,column+Vector3(.0,-.153,.103))
		env.background_color=Color("252932")
		env.ambient_light_energy=.079
		sun.light_energy=.051
		RenderingServer.global_shader_parameter_set("night",1.)
		await expose("dusk",.17,64.,column)
		RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,1.,.0,.0))
		await expose("night",.0)
		await expose("nightturn",-.92,62.,column)
	elif args.size()>1 and args[1]=="frames":
		for i in 49:
			await expose("steer",Hands.LOCK*sin(i*TAU/48.),67.,column,.037)
	else:
		await expose("neutral",.0)
		await expose("wheel",.0,61.,column)
		await expose("driver",.0,44.,column+Vector3(.104,.033,.0))
		await expose("right",.0,24.,column+Vector3(.175,.021,.0))
		await expose("left",.0,24.,column+Vector3(-.175,.021,.0))
		await expose("fine",-.19)
		await expose("feed",.61,62.,column)
		await expose("catch",1.01,62.,column)
		await expose("turn",1.55)
		await expose("return",2.4,62.,column)
		await expose("lock",4.36)
		await expose("tight",-4.36,62.,column)
		await expose("reverse",-1.02)
		await expose("sleeve",-1.02,77.,column+Vector3(.0,-.153,.103))
		await expose("narrow",.0,60.)
		await expose("wide",.0,90.)
		env.background_color=Color("252932")
		env.ambient_light_energy=.079
		sun.light_energy=.051
		RenderingServer.global_shader_parameter_set("night",1.)
		await expose("night",.0)
		await expose("night_turn",-.92,62.,column)
		var lamp:=OmniLight3D.new()
		lamp.omni_range=10.
		lamp.position=drive.body.global_position+Vector3(-3.2,3.8,-1.2)
		lamp.light_color=Color("fdd188")
		lamp.light_energy=4.2
		stage.add_child(lamp)
		await expose("lamp",-.93)
		RenderingServer.global_shader_parameter_set("night",.0)
		lamp.hide()
		env.background_color=Color("b1c6ce")
		env.ambient_light_energy=.455
		sun.light_energy=1.77
		for side:float in [.0,-1.,1.]:
			await expose("knees",side*1.03,76.,Vector3(-.378+.126*side,.731,-.281))
		var ahead:=base
		for yaw:float in [-2.112,-1.167,.0,1.167,2.112]:
			var pose:=Basis.from_euler(Vector3(-1.046,yaw,.0))
			base=Transform3D(drive.body.global_basis*pose,ahead.origin)
			await expose("lap",yaw*.54,90.)
		base=ahead
		drive.body.park(drive.body.global_transform,.0,.0)
		verify(not hands.is_visible_in_tree(),"Driver remained after leaving")
	print("Hand studio ",number," shots")
	stage.free()
	quit(1 if failures>0 else 0)



