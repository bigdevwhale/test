extends SceneTree
## Standalone screen test. Use --script res://tests/pet_studio.gd.
## --headless evaluates contacts and poses without creating screenshots.
const Rig = preload("res://game/residents/pet_rig.gd")
var stage := Node3D.new()
var camera := Camera3D.new()
var subjects:Array[Rig] = []

func _initialize() -> void:
	call_deferred("run")

func capture(title:String, centre:Vector3, away:Vector3) -> void:
	camera.position = centre+away
	camera.look_at(centre)
	for n in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://build/pets/"+title+".png")
	print(title)

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/pets")
	var show := DisplayServer.get_name()!="headless"
	var shapes := Rig.read()
	assert(shapes.size()==6)
	root.add_child(stage)
	if show:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-38.,-23.,.0)
		light.shadow_enabled = true
		light.light_energy = 1.65
		light.light_color = Color("fff3dc")
		light.light_angular_distance = .48
		light.directional_shadow_max_distance = 12.
		stage.add_child(light)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("b1c6ce")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("dbe4f3")
		env.ambient_light_energy = .455
		var world := WorldEnvironment.new()
		world.environment = env
		stage.add_child(world)
		var ground := PlaneMesh.new()
		ground.size = Vector2(150.,150.)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("88857a")
		ground.material = paint
		var floor_ := MeshInstance3D.new()
		floor_.mesh = ground
		stage.add_child(floor_)
		camera.fov = 24.
	stage.add_child(camera)
	for i in 6:
		var a := Rig.new()
		a.setup(stage, shapes,i, [0,0,1,1,0,3][i],1.,i*.831)
		subjects.append(a)
		a.place(Vector3((i-2.5)*.844,.0,.0),-.325,Vector2.ZERO,3.)
		a.pose(.438)
	if show:
		await capture("showcase",Vector3(.0,.394,.0),Vector3(.0,.779,7.44))
	for i in 6:
		var a := subjects[i]
		var height := a.scale
		for action in (6 if a.cat else 4) if show else 9:
			a.sniff = 1. if action == 1 else .0
			a.walk = 1. if action == 2 else .0
			a.trot = .632 if action == 2 else .0
			a.cycle = .441
			a.groom = 1. if action==5 and a.cat else .0
			a.sit = 1. if action==3 or a.groom>.0 else .0
			a.stretch = 1. if action == 4 else .0
			a.focus = .43 if action == 5 and not a.cat else .0
			a.tilt = .31 if action == 6 else .0
			a.excitement = .91 if action == 7 else .0
			for turn in (1 if show else 128):
				a.place(Vector3.ZERO,.945 if action!=2 else 1.571,Vector2.ZERO,3.)
				a.pose(.885+float(turn)/64.)
				if not a.collar.is_finite():quit(1);return
				if not show:
					a.cycle = fposmod(a.cycle+.007831,1.)
					for row in a.frames:
						if not row.is_finite():quit(1);return
			if show:
				for other in subjects:
					other.body.visible = other==a
				if not a.cat and action == 1:
					a.tether(Vector3(-.69,.955,-.413),1.51,2.1)
				else:a.line.hide()
				var centre := Vector3(.0,.766,.0)*height
				await capture("shape_%d_%d"%[i,action], centre, Vector3(.0,.784,4.641)*height)
				if action==0:
					a.place(Vector3.ZERO,.381,Vector2.ZERO,3.)
					a.pose(.853)
					await capture("head_%d"%i,Vector3(.253,a.spec.eye,.717)*height,Vector3(.0,.219,1.84)*height)
	print("Animal pose test OK")
	quit(0)

