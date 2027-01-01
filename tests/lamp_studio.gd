extends "res://tests/lamp_mist.gd"
## --script res://tests/lamp_studio.gd -- series_name [street]
## One approach to a boulevard and one to a denser pedestrian square.
var camera:=Camera3D.new()
var moon:=DirectionalLight3D.new()
var sky:=Environment.new()
var blocker:MeshInstance3D
var label:="res://build/folk/"
var serial:=0
var street:=false

func box(p:Vector3,s:Vector3,colour:String)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=s
	shape.material=paint(colour)
	part.mesh=shape
	stage.add_child(part)
	part.position=p
	return part

func set_scene()->void:
	camera.near=.042
	camera.far=3200.
	camera.fov=68.
	stage.add_child(camera)
	camera.make_current()
	var atmosphere:=WorldEnvironment.new()
	atmosphere.environment=sky
	stage.add_child(atmosphere)
	sky.background_mode=Environment.BG_COLOR
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.tonemap_mode=Environment.TONE_MAPPER_AGX
	sky.tonemap_white=6.
	sky.tonemap_exposure=1.148
	sky.glow_enabled=true
	sky.glow_strength=.84
	sky.glow_intensity=.624
	moon.rotation_degrees=Vector3(-32.,23.,.0)
	stage.add_child(moon)
	box(Vector3(15.,-.107,-139.),Vector3(144.,.15,640.),"556745")
	box(Vector3(.0,-.05,-139.),Vector3(8.88,.1,640.),"62656a")
	box(Vector3(31.,-.05,-139.),Vector3(7.5,.1,640.),"898681")
	for side:float in [-1.,1.]:
		box(Vector3(side*4.44,.031,-139.),Vector3(.158,.088,640.),"abab9e")
		box(Vector3(side*5.87,.012,-139.),Vector3(2.681,.019,640.),"787b79")
		box(Vector3(side*4.12,.004,-139.),Vector3(.092,.008,640.),"dedacf")
		for i in 12:
			var z:=54.-i*36.
			box(Vector3(side*16.,3.16,z),Vector3(8.,6.38,29.),"857769")
			box(Vector3(31.+side*14.,2.,z),Vector3(7.,4.,26.),"766f6f")
	for i in 55:
		box(Vector3(.0,.004,72.-i*8.),Vector3(.098,.008,4.),"d6d3ce")
	box(Vector3(32.64,1.98,-18.45),Vector3(.128,3.98,.128),"303634")
	box(Vector3(32.34,4.14,-18.45),Vector3(.76,.089,.147),"586059")
	var diffuser:=box(Vector3(32.16,4.09,-18.45),Vector3(.441,.035,.128),"e7e5df")
	diffuser.material_override=city.mats.lamp
	blocker=box(Vector3(.0,150.,.0),Vector3(.477,2.4,.15),"312f2d")
	blocker.hide()
	if street:
		root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
		root.scaling_3d_scale=.72
		root.fsr_sharpness=1.
	else:root.msaa_3d=Viewport.MSAA_4X
	RenderingServer.global_shader_parameter_set("surface_state",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("weather_state",Vector4.ZERO)

func expose(tag:String,eye:Vector3,pitch:float,night:=1.,before:=false)->Image:
	camera.position=eye
	camera.rotation=Vector3(pitch,.0,.0)
	var noon:=night<.01
	moon.light_color=Color("fff3dc" if noon else "adc7ee")
	moon.light_energy=1.77 if noon else .134
	sky.background_color=Color("90b5d4" if noon else "16243d")
	sky.ambient_light_color=Color("dae7fb" if noon else "6d88ae")
	sky.ambient_light_energy=.463 if noon else .135
	RenderingServer.global_shader_parameter_set("night",night)
	if before:
		city.light_near(eye,night)
		lamps.hide()
	else:lamps.step(eye,night,.0)
	for frame in (10 if street else 4):await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var path:=label+"_%02d_%s.jpg"%[serial,tag]
	verify(image.save_jpg(path,.98)==OK,"Save "+path)
	print(serial," ",tag," at ",eye," range %.3f"%lamps._radius)
	serial+=1
	return image

func lens_value(image:Image,p:Vector3)->float:
	var uv:=camera.unproject_position(p)*Vector2(image.get_size())/root.get_visible_rect().size
	var maximum:=.0
	for i in range(-2,3):
		for j in range(-2,3):
			var x:=clampi(roundi(uv.x)+i,0,image.get_width()-1)
			var y:=clampi(roundi(uv.y)+j,0,image.get_height()-1)
			maximum=maxf(maximum,image.get_pixel(x,y).get_luminance())
	return maximum

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_valid_filename():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(label)
	label+=args[0]
	street="street" in args
	fixtures()
	set_scene()
	var lens:=lamps.multimesh.get_instance_transform(2).origin
	verify(lens.distance_to(Vector3(3.48,6.963,116.))<.002,"Mismatched road bulb "+str(lens))
	var eye:=Vector3(1.59,1.51,26.64)
	var old:=await expose("legacy",eye,-.026,1.,true)
	var after:=await expose("street",eye,-.026)
	var bulb:=Vector3(3.48,6.963,-58.)
	var glow:=lens_value(after,bulb)
	for z in [-9.,-31.,-58.,-101.]:
		var place:=Vector3(1.54,.0,z)
		print("Asphalt ",z," legacy %.3f new %.3f"%[lens_value(old,place),lens_value(after,place)])
	blocker.position=eye.lerp(bulb,.433)
	blocker.show()
	var masked:=await expose("shielded",eye,-.026)
	var hidden:=lens_value(masked,bulb)
	print("Lens at 85 m %.3f, behind obstruction %.3f"%[glow,hidden])
	verify(glow>hidden+.122,"Halo through an opaque screen")
	blocker.hide()
	await expose("close",Vector3(1.55,1.47,11.),.163)
	await expose("parkold",Vector3(31.,1.65,-4.),-.057,1.,true)
	await expose("park",Vector3(31.,1.65,-4.),-.057)
	await expose("drive",Vector3(1.74,2.97,27.),-.241)
	await expose("dash",Vector3(1.22,1.23,21.),-.175)
	for z in [24.9,19.7,14.4,8.7,.0,-7.2,-14.5]:
		await expose("advance",Vector3(1.69,1.34,z),-.049)
	await expose("twilight",eye,-.026,.231)
	await expose("off",eye,-.026,.0)
	await expose("offpark",Vector3(31.,1.65,-4.),-.057,.0)
	await expose("offmove",Vector3(1.69,1.34,-13.),-.049,.0)
	RenderingServer.global_shader_parameter_set("weather_state",Vector4(.9,.6,.0,.37))
	await expose("rain",eye,-.026)
	print("Lamp studio %d shots, %d failed"%[serial,failures])
	stage.free()
	quit(1 if failures>0 else 0)
