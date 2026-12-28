extends SceneTree
# Inspect small details without building the entire city.
var figures:=preload("res://game/citizens.gd").new()
var lens:=Camera3D.new()
var stage:=Node3D.new()

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	root.add_child(stage)
	stage.add_child(lens)
	lens.near=.023
	lens.fov=27.
	root.msaa_3d=Viewport.MSAA_4X
	root.use_taa=false
	var we:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("858e93")
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_white=6.
	env.tonemap_exposure=1.021
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d8e6f4")
	env.ambient_light_energy=.675
	env.ssao_enabled=true
	env.ssao_radius=.47
	env.ssao_intensity=1.74
	env.ssao_light_affect=.26
	we.environment=env
	stage.add_child(we)
	var light:=DirectionalLight3D.new()
	stage.add_child(light)
	light.look_at_from_position(Vector3(.666,1.,1.),Vector3.ZERO)
	light.light_color=Color("fff0d9")
	light.light_energy=2.7
	light.light_angular_distance=2.
	light.shadow_enabled=true
	light.directional_shadow_max_distance=16.
	light.shadow_normal_bias=.886
	var rim:=DirectionalLight3D.new()
	stage.add_child(rim)
	rim.look_at_from_position(Vector3(-.25,.25,-.6),Vector3.ZERO)
	rim.light_color=Color("cbe4fa")
	rim.light_energy=1.8
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(38.,38.)
	floor_node.material_override=StandardMaterial3D.new()
	floor_node.material_override.albedo_color=Color("65615d")
	stage.add_child(floor_node)
	var args:=OS.get_cmdline_user_args()
	if args.size()>2:
		figures.root.free()
		await cars(args)
		quit()
		return
	# Render the empty stage first: frame buffers and shadow maps are not people.
	for i in 12:await process_frame
	var kinds:=[RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED,RenderingServer.RENDERING_INFO_BUFFER_MEM_USED]
	var before:=kinds.map(func(k):return RenderingServer.get_rendering_info(k))
	var start:=Time.get_ticks_msec()
	figures.build(stage)
	var spent:=Time.get_ticks_msec()-start
	for i in 6:await process_frame
	print("Studio people: ",spent," ms, textures %.1f MB, buffers %.1f MB"%range(2).map(func(i):return (RenderingServer.get_rendering_info(kinds[i])-before[i])/1048576.))
	var prefix:=args[0]
	for spec in args[1].split(";"):
		var values:=spec.split(",")
		var ident:=int(values[1])
		var pos:=float(values[2])
		var mode:=int(values[3])
		var dye:=int(values[4]) if values.size()>4 else int([11,2,12,1,13,9,6,0][ident%8])
		var phase:=float(values[5]) if values.size()>5 else .141
		var distance:=float([.808,1.938,4.27,10.48][mode])
		lens.position=Vector3(0.,[1.625,1.357,.909,1.175][mode],distance)
		figures.cool=1. if values.size()>6 and int(values[6])!=0 else .0
		figures.winter=1. if values.size()>6 and int(values[6])==2 else .0
		figures.rain=float(values[7]) if values.size()>7 else .0
		figures.reset()
		var level:=int(values[8]) if values.size()>8 else 0
		for j in (8 if mode==3 else 1):
			var i:=j%figures.variants if mode==3 else ident
			var point:=Vector3((j-3.5)*.993 if mode==3 else .0,.0,.0)
			var style:=dye if mode!=3 else int([11,2,12,1,13,9,6,0][j])
			figures.draw(point,deg_to_rad(pos),fposmod(phase+j*.126,1.),i,style,1.,1. if phase>=0. else .0,.0,level)
		figures.show()
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.save_jpg("res://build/%s_%s.jpg"%[prefix,values[0]],.966)
	print("Studio ",prefix," complete")
	quit()

func cars(args:PackedStringArray) -> void:
	var models:={}
	var radii:={}
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://game/sh/car.gdshader")
	preload("res://game/vehicles.gd").assemble(models,radii,paint,args[2])
	var node:=MultiMeshInstance3D.new()
	stage.add_child(node)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=1
	node.multimesh=mm
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	RenderingServer.global_shader_parameter_set("night",0.)
	for shot in args[1].split(";"):
		var a:=shot.split(",")
		var v:=int(a[1])
		var target:=Vector3(float(a[2]),float(a[3]),float(a[4]))
		var ray:=Vector3(float(a[5]),float(a[6]),float(a[7]))
		mm.mesh=models[v]
		lens.fov=float(a[8])
		lens.look_at_from_position(ray,target)
		var enamel:=Color(a[9]).srgb_to_linear()
		var drive:=float(a[10])
		enamel.a=(drive*64.+32.)/512. if drive>0. else .0
		if a.size()>13:enamel.a+=640.*float(a[13])
		mm.set_instance_custom_data(0,enamel)
		var rain:=float(a[11]) if a.size()>11 else .0
		var frost:=float(a[12]) if a.size()>12 else .0
		RenderingServer.global_shader_parameter_set("weather_state",Vector4(.39+rain*.53,rain,.0,.0))
		RenderingServer.global_shader_parameter_set("surface_state",Vector4(rain,frost,.0,.24))
		for j in 4:await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.save_jpg("res://build/%s_%s.jpg"%[args[0],a[0]],.958)
	print("Fleet ",args[0]," complete")
