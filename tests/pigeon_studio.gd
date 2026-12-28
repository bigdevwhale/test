extends SceneTree
## --script res://tests/pigeon_studio.gd. Runs without the city.
## In graphical mode, -- prefix gives the frames a distinct file prefix.
const Rig = preload("res://game/residents/pigeon_rig.gd")
var model:=Rig.new()
var scene:=Node3D.new()
var view:=Camera3D.new()
var visible:=false
var prefix:="dove"
var faults:=0
var checks:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,message:String)->void:
	checks+=1
	if ok:return
	faults+=1
	if faults<12:push_error(message)

func shoot(tag:String,focus:Vector3,offset:Vector3)->void:
	view.position=focus+offset
	view.look_at(focus)
	for frame in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var result:=image.save_jpg("res://build/pigeons/"+prefix+"_"+tag+".jpg",.97)
	check(result==OK,"could not save "+tag)
	print(tag)

func show_one(b:Rig.Pose,lod:=0,time:=.0)->void:
	model.begin()
	model.draw(b,1.,time,.0,lod)
	model.finish()

func verify()->void:
	for k in 300:
		var b:=Rig.Pose.new()
		b.xz=Vector2(k*.31,-k*.21)
		b.scale=.91+.18*sin(float(k)*.11)
		b.yaw=float(k)*.179
		b.stride=fposmod(.017*k,1.)
		b.walk=1. if k<100 else .0
		b.turn=sin(k*.041)
		b.tilt=.23*cos(k*.55)
		b.peck=1. if k>=100 and k<200 else .0
		b.wing=1. if k>=200 else .0
		b.height=b.wing*(.051+.278*float(k-200)*.01)
		b.tuck=b.wing*smoothstep(.03,.176,b.height)
		b.flap=float(k)*.371
		b.fan=.65*b.wing
		show_one(b,k%3,float(k)*.131)
		for j in 46:check(model.poses[j].is_finite(),"Invalid skin matrix %d/%d"%[k,j])
		if b.peck>=1.:
			var aimed:=b.xz+Vector2(sin(b.yaw),cos(b.yaw))*Rig.REACH*b.scale
			check(aimed.distance_squared_to(Vector2(b.bill.x,b.bill.z))<.00000001,"Grain offset")
			check(absf(b.bill.y-.0023)<.001,"Bill height")
		if b.walk>=1.:
			check(minf(b.feet[0].y,b.feet[1].y)<.003,"Ground support")
		if b.wing>=1.:
			check(minf(b.tips[0].y,b.tips[1].y)>.0,"Clipped wing at height "+str(b.height))

func run()->void:
	visible=DisplayServer.get_name()!="headless"
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():prefix=args[0].get_file()
	root.add_child(scene)
	scene.add_child(view)
	model.setup(scene)
	check(model.batches.size()==3,"Missing levels")
	verify()
	if visible:
		DirAccess.make_dir_recursive_absolute("res://build/pigeons")
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-42.,-27.,.0)
		light.shadow_enabled=true
		light.light_energy=1.94
		light.light_color=Color("fff1dc")
		light.light_angular_distance=.55
		light.directional_shadow_max_distance=8.
		scene.add_child(light)
		var env:=Environment.new()
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("c0d0d7")
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("dee7f5")
		env.ambient_light_energy=.55
		var environment:=WorldEnvironment.new()
		environment.environment=env
		scene.add_child(environment)
		var ground:=PlaneMesh.new()
		ground.size=Vector2(70.,70.)
		var paint:=StandardMaterial3D.new()
		paint.albedo_color=Color("a7a497")
		ground.material=paint
		var floor_:=MeshInstance3D.new()
		floor_.mesh=ground
		scene.add_child(floor_)
		view.fov=27.
		view.near=.012
		await process_frame
		var b:=Rig.Pose.new()
		b.seed_angle=1.281
		show_one(b)
		var center:=Vector3(0,.122,-.031)
		await shoot("profile",center,Vector3(.653,.088,.025))
		await shoot("side",center,Vector3(-.658,.035,-.163))
		await shoot("back",center,Vector3(.279,.146,-.634))
		await shoot("front",center,Vector3(.16,.103,.565))
		await shoot("eye",b.head+Vector3(0,-.013,.002),Vector3(.165,.037,.081))
		await shoot("feet",Vector3(.016,.039,.001),Vector3(.211,.025,.073))
		await shoot("over",center,Vector3(.322,.529,-.472))
		for k in range(1,5):
			b.colour=k
			show_one(b)
			await shoot("coat"+str(k),center,Vector3(.588,.276,.317))
		b.colour=0
		b.walk=1.
		b.stride=.838
		show_one(b)
		await shoot("walk",center,Vector3(.652,.081,.17))
		for k in 5:
			b.stride=.128*k
			show_one(b)
			await shoot("step"+str(k),center,Vector3(.674,.046,-.06))
		b.walk=.0
		for k in 3:
			b.peck=(k+1)/3.
			show_one(b)
			await shoot("peck"+str(k),Vector3(.0,.104,-.011),Vector3(.614,.114,.135))
		b.peck=.0
		for k in 2:
			show_one(b,k+1)
			await shoot("lod"+str(k+1),center,Vector3(.735,.316,.291))
		b.tuck=1.
		b.fan=.81
		b.height=.527
		b.wing=1.
		for k in 5:
			b.flap=PI*.5*k
			show_one(b)
			var away:=Vector3(.337,.593,.885) if k!=4 else Vector3(.121,1.14,-.452)
			await shoot("flight"+str(k),Vector3(.0,.686,-.013),away)
		b.tuck=.0
		b.fan=1.
		b.height=.087
		b.lift=-.26
		b.flap=.776
		show_one(b)
		await shoot("flare",Vector3(0,.264,.0),Vector3(.531,.313,.895))
		model.begin()
		for j in 7:
			var a:=Rig.Pose.new()
			a.xz=Vector2(cos(j*2.39),sin(j*2.39))*(.37 if j<3 else .694)
			a.yaw=PI*.88-j*2.39
			a.turn=.31*sin(j)
			a.peck=1. if j%3==0 else .0
			a.colour=[0,3,1,2,0,4,0][j]
			a.seed_angle=2.187*j
			model.draw(a,3.,.15*j,.0)
		model.finish()
		await shoot("group",Vector3(.0,.11,.0),Vector3(.66,1.42,2.24))
		await shoot("circle",Vector3(.0,.11,.0),Vector3(-1.36,.71,-1.857))
		await shoot("pavement",Vector3(.0,.11,.0),Vector3(1.48,.29,1.261))
	print("Pigeon pose checks ",checks,", failures ",faults)
	scene.free()
	quit(1 if faults else 0)

