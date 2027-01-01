extends SceneTree
## Inspect the real spring builders in isolation, using their normal sky
## and materials. --fixed-fps 30 --script res://tests/spring_water.gd --
## prefix=trial [movie] [quick] or 'verify' for headless geometry checks.
const DIR:="res://build/novellas/water/"
const Pushka=preload("res://game/pushka.gd")
const Cool=preload("res://game/cool_spring.gd")
const VIEWS:=[
	["gate",Vector3(4.47,1.77,3.8),Vector3(-.2,.87,.54),56.],
	["iron",Vector3(.969,1.6,.862),Vector3(.0,1.16,.52),51.],
	["tap",Vector3(.125,1.79,2.351),Vector3(.0,.71,1.314),62.],
	["jet",Vector3(.571,.29,1.881),Vector3(.0,-.116,1.6),52.],
	["column",Vector3(.963,.682,1.754),Vector3(.0,.544,1.455),72.],
	["touch",Vector3(.183,.366,1.732),Vector3(.0,-.128,1.61),52.],
	["shower",Vector3(.037,1.014,2.798),Vector3(.0,.384,1.473),62.],
	["hand",Vector3(.176,1.329,1.847),Vector3(.0,1.104,1.162),57.],
]

var town:Town
var world:World
var sky:Sky3D
var cam:Camera3D
var prefix:="proof"
var args:=OS.get_cmdline_user_args()
var stage:Node3D
var checks:=0
var problems:=0
var frame_index:=0
var source:Transform3D
var trough:Transform3D

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,description:String)->void:
	checks+=1
	if not ok:
		push_error(description)
		problems+=1

func materials()->void:
	var tex:=world.tex
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.014; n.fractal_octaves = 5; n.seed = 4
	var ni := n.get_seamless_image(512, 512); ni.convert(Image.FORMAT_L8); ni.generate_mipmaps(); tex.noise_tex = ImageTexture.create_from_image(ni)
	var nn := ni.duplicate() as Image; nn.clear_mipmaps(); nn.convert(Image.FORMAT_RGBA8); nn.bump_map_to_normal_map(7.0); nn.generate_mipmaps(); tex.noise_n = ImageTexture.create_from_image(nn)
	town.wallmat("planks", "brown_planks_09", 1.7, 0.264, 0.0, 0.85, 0.0, 1.0, true)
	town.wallmat("paint", "white_plaster_02", 1.5, 0.252, 0.0, 0.7, 0.0, 0.4)
	town.wallmat("stone", "concrete_wall_006", 2.2, 0.085, 0.0, 0.95)
	town.wallmat("enamel", "white_plaster_02", 1.4, 0.252, 0.0, 0.38, 0.17, 0.14)
	town.wallmat("steel", "concrete_wall_006", 1.2, 0.085, 0.0, 0.26, 0.74, 0.055)

func view(frame:Transform3D,eye:Vector3,target:Vector3,fov:float)->void:
	cam.fov=fov
	cam.global_transform=Transform3D(Basis.IDENTITY,frame*eye).looking_at(frame*target)

func shot(label:String,wait:=11)->void:
	for i in wait:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	verify(image.save_jpg(DIR+prefix+"_"+label+".jpg",.985)==OK,"Save "+label)
	print("Shot ",label)

func point(i:int)->void:
	view(source,VIEWS[i][1],VIEWS[i][2],VIEWS[i][3])

func clip(frame:Transform3D,first:Array,last:Array,count:int)->void:
	view(frame,first[0],first[1],first[2])
	for i in 12:await process_frame
	for i in count:
		var ratio:=smoothstep(.0,1.,float(i)/float(count-1))
		view(frame,first[0].lerp(last[0],ratio),first[1].lerp(last[1],ratio),lerpf(first[2],last[2],ratio))
		await process_frame
		await RenderingServer.frame_post_draw
		var path:=DIR+prefix+"/%04d.jpg"%frame_index
		verify(root.get_texture().get_image().save_jpg(path,.972)==OK,"Movie frame")
		frame_index+=1

func inspect()->void:
	var jets:=0
	var spray:=0
	var pools:=0
	for child:Node in town.get_children():
		if not child is GeometryInstance3D:continue
		var mat:=child.material_override as ShaderMaterial
		if mat==null or mat.shader==null:continue
		var file:=mat.shader.resource_path.get_file()
		if file not in ["spring_drops.gdshader","park_west_jet.gdshader","park_west_pool.gdshader"]:continue
		var flow:Vector3=mat.get_shader_parameter("discharge")
		var small:=flow.y<.8
		var frame:=trough if small else source
		var port:=Vector3(.0,.883,.664) if small else Vector3(.0,1.128,1.21)
		var hit:=port+Vector3(.0,-flow.y,flow.x)
		verify(flow.z>.015 and flow.z<.027,"Stream should emerge from inside the brass sleeve")
		verify(absf(hit.y-(.312 if small else -.136))<.0001,"Fall ends at the surface")
		verify(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"No opaque shadows")
		if file=="park_west_pool.gdshader":
			pools+=1
			var centre:Vector2=mat.get_shader_parameter("impact")
			verify((child.transform*Vector3(centre.x,.0,centre.y)).distance_to(frame*hit)<.001,"Pool centre under discharge")
			verify(child.mesh.get_aabb().size.x>1.2,"Pool rim bounds")
		else:
			verify(child.position.distance_to(frame*port)<.001,"Nozzle under pipe")
			var box:AABB=child.custom_aabb if child is MeshInstance3D else child.multimesh.custom_aabb
			verify(box.has_point(hit-port),"Culling includes flight end")
			if file=="park_west_jet.gdshader":
				jets+=1
				verify(child.mesh.rings>=58,"Enough time steps to resolve the falling water")
				verify(child.mesh.radial_segments>=12,"Closed, curved water column")
			else:
				spray+=1
				verify(child.multimesh.instance_count>=64,"Sparse spray around the impact")
				verify(child.multimesh.use_custom_data,"Independent droplet phase and speed")
	verify(jets==2 and spray==2 and pools==2,"Each spring needs its own pool, jet and spray")

func run()->void:
	stage=Node3D.new()
	town=Town.new()
	world=World.new()
	root.add_child(stage)
	stage.add_child(town)
	stage.add_child(world)
	town.world=world
	var verify_only:=args.has("verify") or DisplayServer.get_name()=="headless"
	var cannon:=Pushka.new(town,192)
	var spring:=Cool.new(town,174)
	source=cannon.walk
	trough=source.translated_local(Vector3(18.,.0,1.32))
	if not verify_only:
		sky=Sky3D.new()
		cam=Camera3D.new()
		materials()
		stage.add_child(cam)
		stage.add_child(sky)
		cam.near=.023
		sky.build(world.tex.noise_tex)
		sky.env.volumetric_fog_enabled=false
		sky.env.ssr_enabled=false
		sky.climate.configure(1,2,true)
		sky.set_hour(14.55,true)
		root.msaa_3d=Viewport.MSAA_2X
		cannon.paving()
		cannon.casting_pipe()
		cannon.bridge()
		town.many(town.shape(cannon._scroll),cannon.scrolls,[],91.)
		town.many(town.shape(cannon._arch),cannon.arches,[],76.)
	else:
		world.tex.noise_n=null
	cannon.basin()
	spring.source(trough)
	if not verify_only:await town.flush()
	await samples(verify_only)

func samples(verify_only:bool)->void:
	for arg in args:
		if arg.begins_with("prefix="):prefix=arg.trim_prefix("prefix=").validate_filename()
	inspect()
	if not verify_only:
		DirAccess.make_dir_recursive_absolute(DIR)
		for index:int in [2,7,3,4,5,1,6,0]:
			point(index)
			await shot(VIEWS[index][0],29 if index==2 else 11)
		view(trough,Vector3(.224,1.17,1.587),Vector3(.0,.628,.763),58.)
		await shot("cool",19)
		if args.has("movie"):
			DirAccess.make_dir_recursive_absolute(DIR+prefix)
			await clip(source,[Vector3(.362,1.74,2.52),Vector3(.0,.677,1.315),62.],
				[Vector3(.224,1.304,1.861),Vector3(.0,1.017,1.242),55.],78)
			await clip(source,[Vector3(.456,.286,1.86),Vector3(.0,-.074,1.594),54.],
				[Vector3(.143,.476,1.834),Vector3(.0,-.091,1.592),51.],60)
			await clip(trough,[Vector3(.39,1.221,1.651),Vector3(.0,.648,.716),52.],
				[Vector3(.142,.895,1.355),Vector3(.0,.612,.681),54.],58)
		if not args.has("quick"):
			sky.climate.configure(1,4,true)
			sky.set_hour(13.45,true)
			point(2)
			await shot("damp",27)
			point(3)
			await shot("rain_close")
			if args.has("movie"):
				await clip(source,[Vector3(-.327,1.68,2.47),Vector3(.0,.584,1.314),62.],
					[Vector3(.13,1.49,2.231),Vector3(.0,.641,1.419),63.],56)
			sky.climate.configure(1,2,true)
			sky.set_hour(19.2,true)
			point(2)
			await shot("dusk",19)
			sky.set_hour(23.4,true)
			await shot("night",22)
			sky.climate.configure(3,2,true)
			sky.set_hour(13.45,true)
			await shot("winter",21)
	print("Springs ",checks," checks, ",problems," problems, ",frame_index," frames")
	stage.queue_free()
	for k in 6:await process_frame
	quit(1 if problems else 0)
