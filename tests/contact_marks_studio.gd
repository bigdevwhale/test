extends "res://tests/car_hands_studio.gd"
## --script res://tests/contact_marks_studio.gd -- series_name [street]
## A controllable patch of road, the full saloon and its real cockpit.
const Marks=preload("res://game/leisure/contact_marks.gd")
const Climate=preload("res://game/nature/climate.gd")
var marks:=Marks.new()
var weather:=Climate.new()
var prop:=Node3D.new()
var home:=Vector3.ZERO
var street:=false
var spent:=.0
var dark:=false

func block_at(p:Vector3,size:Vector3,colour:String,round_part:=false)->void:
	var model:=MeshInstance3D.new()
	var shape:PrimitiveMesh
	if round_part:
		var cylinder:=CylinderMesh.new()
		cylinder.radial_segments=17
		cylinder.height=size.y
		cylinder.top_radius=size.x
		cylinder.bottom_radius=size.z
		shape=cylinder
	else:
		var block_mesh:=BoxMesh.new()
		block_mesh.size=size
		shape=block_mesh
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=Color(colour)
	shape.material=skin
	model.mesh=shape
	prop.add_child(model)
	model.position=p

func obstacle(kind:String,at:Vector2)->void:
	for child in prop.get_children():child.free()
	prop.transform=Transform3D.IDENTITY
	prop.position=home+Vector3(at.x*Access.WIDTH,.0,-at.y*Access.LENGTH)
	if absf(at.x)>absf(at.y):prop.rotation.y=-PI*.5*at.x
	elif at.y<.0:prop.rotation.y=PI
	match kind:
		"tree":
			block_at(Vector3(.0,2.4,-.23),Vector3(.158,4.8,.259),"675141",true)
			block_at(Vector3(.0,.48,-.23),Vector3(.238,.96,.29),"8a847b",true)
		"lamp":
			block_at(Vector3(.0,3.8,-.143),Vector3(.047,7.6,.128),"687382",true)
			block_at(Vector3(.0,.424,-.143),Vector3(.147,.848,.172),"3f434b",true)
			for y in [.08,.66,.824]:
				block_at(Vector3(.0,y,-.143),Vector3(.169,.047,.175),"222a2e",true)
		"wall":
			block_at(Vector3(.0,1.56,-.257),Vector3(10.,3.12,.369),"756e68")
			for i in 7:
				block_at(Vector3(1.397*(i-3),1.53,-.093),Vector3(1.357,3.06,.178),"a69c8d")
			block_at(Vector3(.0,.119,-.09),Vector3(10.,.228,.24),"82796a")
		"car":
			var group:=MultiMeshInstance3D.new()
			group.multimesh=MultiMesh.new()
			group.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			group.multimesh.use_custom_data=true
			group.multimesh.mesh=town.streets.models[0]
			group.multimesh.instance_count=1
			group.multimesh.set_instance_transform(0,Transform3D(Basis(Vector3.UP,PI),Vector3(.36,.0,-2.208)))
			var tone:=Color("914332").srgb_to_linear()
			tone.a=4.069
			group.multimesh.set_instance_custom_data(0,tone)
			prop.add_child(group)

func strike(kind:String,at:Vector2,speed:float,slide:=.0)->void:
	w.position=home
	drive.heading=.0
	drive.view_mode=Drive.CHASE
	drive.reset_camera(w)
	marks.reset()
	var solver:=drive.contact
	solver.reset()
	obstacle(kind,at)
	solver.kind=kind
	solver.normal=Vector2(.0,signf(at.y)) if absf(at.y)>absf(at.x) else Vector2(-signf(at.x),.0)
	solver.lever=Vector2(at.x*Access.WIDTH,-at.y*Access.LENGTH)
	var v:Vector2=solver.normal.orthogonal()*slide-solver.normal*speed
	solver.apply(Town.v2(w.position),Vector2.UP,w.position.y,v,.0,1.)
	marks.step(drive,1./60.)
	spent=.0

func advance_to(seconds:float)->void:
	while spent+.000001<seconds:
		var delta:=minf(seconds-spent,1./60.)
		drive.contact.decay(delta,1.)
		marks.step(drive,delta)
		spent+=delta

func expose_contact(title:String,when:float,view:String)->void:
	advance_to(when)
	drive.view_mode=Drive.DRIVER if view=="driver" else Drive.CHASE
	drive.last_light=1. if dark else .0
	w.cam.fov=68.
	drive.reset_camera(w)
	var eye:=Vector3.ZERO
	var aim:=Vector3.ZERO
	match view:
		"front":
			eye=Vector3(1.326,1.167,-3.629)
			aim=Vector3(.26,.567,-2.11)
		"side":
			eye=Vector3(2.093,.912,-1.649)
			aim=Vector3(.858,.536,-.212)
		"near":
			eye=Vector3(2.071,1.053,-1.739)
			aim=Vector3(.21,.663,-2.146)
		"tree":
			eye=Vector3(2.691,1.354,-3.346)
			aim=Vector3(.12,.941,-2.114)
		"back":
			eye=Vector3(-1.28,.738,3.757)
			aim=Vector3(-.25,.515,2.089)
	if eye!=Vector3.ZERO:
		w.cam.global_position=w.position+eye
		w.cam.look_at(w.position+aim)
		w.cam.fov=51. if view=="tree" else 34.
	for i in (8 if street else 3):await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var dest:=prefix+"_%02d_%s_%s.jpg"%[number,title,view]
	verify(image.save_jpg(dest,.984)==OK,"Save "+dest)
	print(number," ",title," ",view," %.3f sec "%when,marks._active," pieces")
	number+=1

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_valid_filename():
		push_error("Expected a label")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(prefix)
	prefix+=args[0]
	street="street" in args
	studio()
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_white=6.
	env.tonemap_exposure=.98
	if street:
		root.msaa_3d=Viewport.MSAA_DISABLED
		root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
		root.scaling_3d_scale=.72
		root.fsr_sharpness=1.
	else:root.msaa_3d=Viewport.MSAA_4X
	reset()
	enter()
	home=w.position
	stage.add_child(prop)
	stage.add_child(marks)
	marks.setup(w,drive.body)
	marks._climate=weather
	strike("wall",Vector2(.28,1.),13.)
	await expose_contact("wall",.086,"near")
	await expose_contact("wall",.194,"driver")
	await expose_contact("wall",.251,"chase")
	await expose_contact("wall",.318,"near")
	prop.hide()
	await expose_contact("wall",1.3,"front")
	prop.show()
	strike("lamp",Vector2(.27,1.),14.3)
	await expose_contact("post",.066,"near")
	await expose_contact("post",.147,"driver")
	await expose_contact("post",.187,"tree")
	await expose_contact("post",.21,"chase")
	strike("car",Vector2(.36,1.),12.7)
	await expose_contact("car",.109,"near")
	await expose_contact("car",.162,"driver")
	strike("tree",Vector2(.14,1.),14.)
	await expose_contact("tree",.173,"near")
	await expose_contact("tree",.454,"tree")
	await expose_contact("tree",.784,"driver")
	weather.months=Vector4(.0,.0,1.,.0)
	strike("tree",Vector2(.14,1.),13.5)
	await expose_contact("autumn",.619,"tree")
	weather.months=Vector4(.0,.0,.0,1.)
	drive.snow_cover=.776
	strike("tree",Vector2(.14,1.),14.)
	await expose_contact("winter",.422,"tree")
	await expose_contact("winter",.554,"driver")
	drive.snow_cover=.0
	weather.months=Vector4(.0,1.,.0,.0)
	strike("wall",Vector2(1.,.15),6.5,12.)
	prop.hide()
	await expose_contact("glide",.136,"side")
	await expose_contact("glide",1.2,"side")
	strike("car",Vector2(-.37,-1.),8.7)
	prop.hide()
	await expose_contact("rub",1.3,"back")
	prop.show()
	env.background_color=Color("222837")
	env.ambient_light_energy=.103
	sun.light_energy=.051
	RenderingServer.global_shader_parameter_set("night",1.)
	dark=true
	strike("lamp",Vector2(.24,1.),14.)
	await expose_contact("night",.097,"near")
	await expose_contact("night",.156,"driver")
	await expose_contact("night",.19,"tree")
	print("Contact studio ",number," shots")
	stage.free()
	quit(1 if failures>0 else 0)
