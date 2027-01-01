extends "res://tests/car_impact.gd"
## Isolated mechanical review. The route and ground are simple, the vehicle
## meshes, drivers, passenger rigs and collision solvers are the game's.
## Run with a renderer, without loading the full city:
##   --resolution 1152x648 --script res://tests/car_impact_studio.gd -- film
## Omit "-- film" for contact sheets. The full sequence is silent, 477
## frames at 30 fps. The two slow-motion shots use smaller simulation steps.
const OUTPUT := "res://build/car_impact/"

class Silent extends "res://game/leisure/car_feedback.gd":
	func slide(_car,_dt:float)->void:
		pass

var figures:=preload("res://game/citizens.gd").new()
var seats:=preload("res://game/residents/motorists.gd").new()
var recoil:=Silent.new()
var line:=Traffic.new()
var lens:=Camera3D.new()
var label:=Label.new()
var names:={"front":"Встречный удар","side":"Удар в бок","near":"Пассажиры   /   Замедлено вдвое",
	"rear":"Удар сзади","parked":"На стоянке","bumper":"Контакт   /   Замедлено втрое"}

func box(at:Vector3,size:Vector3,tone:String)->void:
	var part:=MeshInstance3D.new()
	var body:=BoxMesh.new()
	body.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tone)
	mat.roughness=.91
	if size.x>100.:
		mat.albedo_color=Color("bebebd")
		mat.albedo_texture=preload("res://tex/asphalt_02_d.jpg")
		mat.normal_enabled=true
		mat.normal_texture=preload("res://tex/asphalt_02_n.jpg")
		mat.normal_scale=.46
		mat.uv1_scale=Vector3(49.,44.,1.)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	body.material=mat
	part.mesh=body
	stage.add_child(part)
	part.position=at

func light()->void:
	root.msaa_3d=Viewport.MSAA_4X
	root.use_taa=false
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("7196b8")
	sky.sky_horizon_color=Color("dfded5")
	sky.ground_horizon_color=Color("aaa89f")
	sky.ground_bottom_color=Color("595858")
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_white=6.
	env.tonemap_exposure=1.085
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cde1f1")
	env.ambient_light_energy=.79
	env.ssao_enabled=true
	env.ssao_radius=.46
	env.ssao_intensity=1.57
	env.ssao_light_affect=.315
	var lighting:=WorldEnvironment.new()
	lighting.environment=env
	stage.add_child(lighting)
	var sun:=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.look_at_from_position(Vector3(.76,1.,.51),Vector3.ZERO)
	sun.light_color=Color("ffefd9")
	sun.light_energy=2.77
	sun.light_angular_distance=.81
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=60.
	sun.directional_shadow_split_1=.119
	sun.directional_shadow_split_2=.262
	sun.directional_shadow_split_3=.49
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.85
	sun.shadow_bias=.021
	var rim:=DirectionalLight3D.new()
	stage.add_child(rim)
	rim.look_at_from_position(Vector3(-.25,.25,-.6),Vector3.ZERO)
	rim.light_color=Color("c9e2f5")
	rim.light_energy=1.16
	box(Vector3(.0,-.17,-14.),Vector3(351.,.325,331.),"5e5e5e")
	for s in [-1.,1.]:
		for i in range(-19,18):
			var z:float=-14.+i*4.74
			if absf(z+14.)>3.64:
				box(Vector3(1.93*s,-.003,z),Vector3(.108,.007,2.38),"d9d8cd")
			if abs(i)>1:
				box(Vector3(i*4.74,-.003,-13.6+1.93*s),Vector3(2.38,.007,.108),"d9d8cd")
		for i in range(-35,36):
			if absf(i*2.7)<9.3:continue
			box(Vector3(s*8.46,.047,-14.+i*2.7),Vector3(.213,.147,2.693),"b7b2a7")
			box(Vector3(i*2.7,.047,-14.+s*8.71),Vector3(2.69,.147,.213),"b7b2a7")
	stage.add_child(lens)
	lens.current=true
	lens.near=.04
	label.position=Vector2(34.,25.)
	label.add_theme_font_size_override("font_size",25)
	label.add_theme_color_override("font_color",Color("fafaf5"))
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.015,.021,.029,.76)
	style.set_content_margin_all(12.)
	style.content_margin_top=6.
	style.content_margin_bottom=6.
	style.set_corner_radius_all(3)
	label.add_theme_stylebox_override("normal",style)
	stage.add_child(label)

func models()->void:
	line.host=town
	line.world=ground
	line.lights=ShaderMaterial.new()
	town.mats.auto=ShaderMaterial.new()
	town.mats.auto.shader=preload("res://game/sh/car.gdshader")
	var flat:=Image.create(2,2,false,Image.FORMAT_RF)
	flat.fill(Color.BLACK)
	var tex:=ImageTexture.create_from_image(flat)
	ground.tex.height_tex=tex
	ground.tex.outer_height=tex
	Traffic.Vehicles.fleet(town,line.models,line.radii)
	town.mats.autoglass.set_shader_parameter("reflections",false)
	for slot in Traffic.Vehicles.SLOT_COUNT:
		line.batches.append(line.batch(town,slot,true,1))
		line.parked.append(null)
	figures.build(stage)
	seats.build(stage,figures)
	drive.make(stage,w)
	stage.add_child(recoil)
	recoil.add_child(recoil.marks)
	recoil.add_child(recoil.cabin)
	recoil.add_child(recoil.rub)
	recoil.car_node=drive.body
	recoil.marks.setup(w,drive.body)
	drive.feedback=recoil

func prepare(s:String)->void:
	label.text=names[s]
	drive.force_exit(w)
	line.fleet.clear()
	line.shocks.clear()
	line.damage.clear()
	line.clearances.clear()
	line.accumulator=.13
	line.decided=0
	line.parked_eye=Vector3.INF
	w.position=Vector3.ZERO
	w.vel=Vector2.ZERO
	town.solid.clear()
	if s=="parked":
		solid("parked")
		line.stall_model.append(1)
		line.stall_level.append(4)
		line.stall_slot.append(0)
		var mm:=line.batch(town,6,false,1)
		line.stall_tile.append(mm)
		mm.set_instance_transform(0,line.stalls[0])
		var tone:=Color("d4c2a8").srgb_to_linear()
		tone.a=4.
		line.stall_paint.append(tone)
		mm.set_instance_custom_data(0,tone)
	else:
		var actor:Traffic.Driver
		match s:
			"front","bumper":actor=other(Vector2(.27,-21.5),Vector2.DOWN,7.44)
			"rear":actor=other(Vector2(-.221,-11.78),Vector2.UP,5.23)
			_:actor=other(Vector2(-3.29,-13.6),Vector2.RIGHT,6.51)
		actor.index=3
		actor.group=1
		actor.cruise=actor.v
		actor.finish=Color("a84632" if s!="rear" else "dfbd62").srgb_to_linear()
		actor.trip=Traffic.Trip.new()
		actor.trip.curve.add_point(actor.position-actor.ahead*50.)
		actor.trip.curve.add_point(actor.position+actor.ahead*70.)
		actor.trip.length=actor.trip.curve.get_baked_length()
		actor.s=50.
	drive.parked=true
	drive.parked_at=Vector2.ZERO
	drive.parked_y=.0
	drive.heading=.0
	drive.spin=.0
	drive.travelled=.0
	verify(drive.begin(w,stage),"No entry "+s)
	recoil.reset(true)
	drive.gear=3
	drive.speed=21.4 if s=="rear" else 14.8 if s=="parked" else 18.5
	drive.rpm=drive.speed*Drive.REVS[drive.gear]
	seats.gaze.clear()
	lens.current=true
	lens.fov=36.
	match s:
		"front":lens.look_at_from_position(Vector3(9.57,2.98,-10.77),Vector3(.0,.746,-14.22))
		"rear":lens.look_at_from_position(Vector3(-9.42,3.02,-8.69),Vector3(.0,.715,-12.36))
		"side":
			lens.fov=32.
			lens.look_at_from_position(Vector3(6.7,3.54,-6.25),Vector3(.0,.732,-12.12))
		"near":
			lens.fov=19.
			lens.look_at_from_position(Vector3(4.62,1.49,-13.05),Vector3(.47,1.055,-13.702))
		"bumper":
			lens.fov=28.
			lens.look_at_from_position(Vector3(4.08,1.012,-13.586),Vector3(.0,.671,-14.376))
		"parked":lens.look_at_from_position(Vector3(8.15,3.57,-7.95),Vector3(-.32,.68,-11.53))

func run()->void:
	root.add_child(stage)
	w.town=town
	w.world=ground
	w.flora=flora
	town.world=ground
	town.streets=line
	ground.city={"streets":[{"p":[[.0,600.],[.0,-1600.]],"w":7.5}]}
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)
	light()
	models()
	var args:=OS.get_cmdline_user_args()
	var video:bool="film" in args
	var prefix:="film" if video else "test"
	verify(DirAccess.make_dir_recursive_absolute(OUTPUT)==OK,"Cannot create "+OUTPUT)
	for i in 5:await process_frame
	var file:=0
	for shot in ["front","bumper","side","near","rear","parked"]:
		prepare(shot)
		var peak:=.0
		var touch:=-1
		var start:=39 if shot=="bumper" else 10 if shot=="near" else 0
		var stop:=107 if shot=="bumper" else 79 if shot=="near" else 85
		for i in stop:
			var step:=1./90. if shot=="bumper" else 1./60. if shot=="near" else 1./30.
			drive.advance(w,step,Vector2.ZERO,false,.0)
			drive.update_pose(w,step,.0)
			drive.guard_traffic(w,step)
			line.move(step,Town.v2(w.position),false)
			seats.tick(step,lens,line,drive)
			if not drive.hit.is_empty() and touch<0:touch=i
			for body in line.shocks.values():
				peak=maxf(peak,Vector2(body.travel.x,body.travel.y).length())
			if (video and i>=start) or (not video and i in [9,15,17,19,21,24,28,33,37,40,58,63,79]):
				await RenderingServer.frame_post_draw
				var path:="%s%04d.jpg"%[prefix,file] if video else "%s_%s_%02d.jpg"%[prefix,shot,i]
				var pic:=root.get_texture().get_image()
				verify(pic.save_jpg(OUTPUT+path,.955)==OK,"Cannot save "+path)
				file+=1
		print("Contact ",shot," frame ",touch," shift ",peak," occupants ",seats.count)
		verify(touch>=0 and peak>.067,"No visible contact")
		verify(seats.count>=(1 if shot=="parked" else 3),"Persons")
	if video:verify(file==477,"Missing frames")
	await process_frame
	stage.queue_free()
	await process_frame
	print("Released, saved ",file," frames")
	quit(1 if failures else 0)
