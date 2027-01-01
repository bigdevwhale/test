extends SceneTree
## Small independent stage for posture and hand placement reviews. Use
## --script res://tests/motion_studio.gd -- review 5 0 "run,wave,read,stroller"
## Optional last arguments are camera azimuth in degrees, gait phase and detail.
const Figures=preload("res://game/citizens.gd")
const Poses=preload("res://tests/motion.gd")
const Match=preload("res://tests/motion_ball.gd")
var figures:=Figures.new()
var stage:=Node3D.new()
var lens:=Camera3D.new()
var lighting:=WorldEnvironment.new()
var out:="res://build/motion/"

func _initialize()->void:
	call_deferred("test")

func setup()->void:
	root.add_child(stage)
	stage.add_child(lens)
	lens.near=.023
	lens.fov=27.
	root.msaa_3d=Viewport.MSAA_4X
	root.use_taa=false
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("929993")
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_white=6.
	env.tonemap_exposure=1.021
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d8e6f4")
	env.ambient_light_energy=.664
	env.ssao_enabled=true
	env.ssao_radius=.47
	env.ssao_intensity=1.55
	env.ssao_light_affect=.26
	lighting.environment=env
	stage.add_child(lighting)
	var sun:=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.look_at_from_position(Vector3(.666,1.,1.),Vector3.ZERO)
	sun.light_color=Color("fff0d9")
	sun.light_energy=2.7
	sun.light_angular_distance=.85
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=151.
	sun.directional_shadow_split_1=.047
	sun.directional_shadow_split_2=.133
	sun.directional_shadow_split_3=.394
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.93
	sun.shadow_bias=.027
	var rim:=DirectionalLight3D.new()
	stage.add_child(rim)
	rim.look_at_from_position(Vector3(-.25,.25,-.6),Vector3.ZERO)
	rim.light_color=Color("cbe4fa")
	rim.light_energy=1.6
	var ground:=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(45.,45.)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color("65615d")
	stage.add_child(ground)
	figures.build(stage)
	print("Motion active ",figures.motion.enabled,", residents ",figures.variants,", bodies ",figures.sets.size())

func test()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<4:
		print("Arguments: <filename> <figure> <season> <actions> [angle] [phase] [frame]")
		figures.root.free()
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	if not figures.motion.enabled:
		quit(1)
		return
	var initial:=int(args[1])
	var season:=int(args[2])
	var azimuth:=deg_to_rad(float(args[4])) if args.size()>4 else .61
	var start:=float(args[5]) if args.size()>5 else .28
	var focus:=String(args[6]) if args.size()>6 else "full"
	var items:=args[3].split(",")
	var court:Match.Court
	figures.cool=1. if season>0 else .0
	figures.winter=1. if season==2 else .0
	figures.rain=1. if season==3 else .0
	for i in 6:await process_frame
	for i in items.size():
		var tokens:=items[i].split(":")
		var mode:=tokens[0]
		var phase:=float(tokens[1]) if tokens.size()>1 else start
		var amount:=float(tokens[2]) if tokens.size()>2 else 1.
		var kind:=int(tokens[3]) if tokens.size()>3 else initial
		var look:=float(tokens[4]) if tokens.size()>4 else .0
		var seated:=mode=="read" or mode=="sit" and phase>=1.
		var az:=deg_to_rad(float(tokens[7])) if tokens.size()>7 else azimuth
		var view:=tokens[8] if tokens.size()>8 else focus
		var side:=Basis(Vector3.UP,az).z
		var h:=figures.heights[kind]
		var mid:=h*.54
		if seated:mid=h*.36
		var distance:=h*2.52
		if mode=="bike":distance=h*2.83
		if mode=="skate":
			distance=h*2.636
			mid=.997
		if mode=="rain":
			distance=h*3.06
			mid=h*.67
		if view=="feet":
			mid=.336
			distance=2.04
		elif view=="face":
			mid=h*.915
			distance=.77
		elif view=="hands":
			mid=h*.676 if not seated else .82
			distance=1.86
		elif view=="half":
			mid=h*.749 if not seated else .99
			distance=2.62
		var center:=Vector3(0.,mid,.0)
		if mode=="stroller":center.z=.53
		if view=="hands":center.z=.27
		lens.look_at_from_position(center+side*distance+Vector3.UP*(.0 if view=="face" else .19),center)
		var action:={"mode":mode,"amount":amount,"run":1. if mode=="run" else .0,"time":phase*4.1,"gaze":look,"pitch":.0,
			"speaking":1. if mode=="talk" else .0,"smile":.76 if mode=="wave" else .0}
		var level:=0
		if mode=="rain":
			action.umbrella=amount
			action.umbrella_side=float(tokens[5]) if tokens.size()>5 else -1.
			action.umbrella_raise=float(tokens[6]) if tokens.size()>6 else .0
			action.mode=tokens[9] if tokens.size()>9 else "walk"
			action.amount=1.
			level=int(tokens[10]) if tokens.size()>10 else 0
		if mode=="skate":
			action.frame=phase
			action.bank=float(tokens[5]) if tokens.size()>5 else .0
			action.steer=float(tokens[6]) if tokens.size()>6 else .0
			action.distance=phase*.067
		if mode=="sit":action.sit=phase
		if mode=="angler":action.merge(Poses.fishing(phase))
		if mode=="bike":
			action.speed=4.*amount
			action.steer=float(tokens[5]) if tokens.size()>5 else .0
			action.lean=float(tokens[6]) if tokens.size()>6 else .0
			action.distance=phase*figures.motion.bike_distance(figures.motion.sizes[kind+figures.variants*mini(season,2)])
		if mode=="pair":
			var partner:=int(tokens[5]) if tokens.size()>5 else 5
			var width:=float(tokens[6]) if tokens.size()>6 else .812
			var yaw:=float(tokens[10]) if tokens.size()>10 else .0
			var high:=maxf(h,figures.heights[partner])*(.548 if maxi(kind,partner)>=23 else .543)
			var common:=Vector3(.0,high+.012*sin(6.7*phase),.112+.034*sin(4.5*phase))
			if view=="hands":
				center=common
				distance=.889
			if view=="half":
				center=common+Vector3.UP*.163
				distance=2.833
			lens.look_at_from_position(center+side*distance+Vector3.UP*.131,center)
			action.joint_hold=amount
			action.mode=tokens[9] if tokens.size()>9 else "walk"
			action.amount=1.
			figures.reset()
			for k in 2:
				var p:=Vector3((k-.5)*width,.0,(k-.5)*.064)
				var person:=kind if k==0 else partner
				var angle:=yaw*(1.-2.*k)
				var local:=Basis(Vector3.UP,-angle)
				action.joint_target=local*(common-p)
				action.joint_forward=local*Vector3.BACK
				figures.draw(p,angle,fposmod(phase+.148*k,1.),person,4,1.,1.,.0,level,false,person+1,action)
			figures.show()
		elif mode=="pass":
			if not court or court.elapsed>phase:
				if court:court.disconnect_pair()
				court=Match.Court.new(figures,initial,kind)
				court.step(.0)
			while court.elapsed<phase-.00001:court.step(minf(phase-court.elapsed,1./60.))
			var ball:=court.ball
			center=Vector3(.0,.79,.0)
			distance=12.8
			if view=="adult" or view=="kid":
				var actor:Match.Actor=court.pair[1 if view=="kid" else 0]
				h=figures.heights[actor.kind]
				center=Vector3(actor.xz.x,h*.51,actor.xz.y+actor.facing.y*.32)
				distance=h*2.52
			if view=="boot":
				center=ball.position+Vector3.UP*.186
				distance=1.936
			lens.look_at_from_position(center+side*distance+Vector3.UP*(.27 if view=="boot" else .62),center)
			print("Kick ",i,", t=",phase,", strides ",ball.frames,", ball ",ball.position)
		else:
			if mode=="ball":action.strike=phase
			figures.reset()
			figures.draw(Vector3.ZERO,.0,fposmod(phase,1.),kind,4,1.,1. if action.mode in ["run","walk","stroller","leash","bag","cup"] else .0,.0,level,seated,kind+1,action)
			figures.show()
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		picture.save_jpg(out+"%s_%02d_%s.jpg"%[args[0],i,mode],.972)
	if court:court.disconnect_pair()
	stage.queue_free()
	for i in 4:await process_frame
	print("Rendered ",items.size()," postures.")
	quit()

