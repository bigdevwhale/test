extends SceneTree
## Godot --path . --single-threaded-scene --audio-driver Dummy --disable-vsync --windowed --resolution 1600x900 --script res://tests/wardrobe_city.gd -- summer
## Fixed streets, camera, sky, IDs, colours and walking phases for both versions.
const DIR:="res://build/novellas/humans/"
const ANGLE:=-.761
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var cam:Camera3D
var figure
var base:Transform3D
var label:="street"
var failures:=0
var seq:=0

func _initialize()->void:run.call_deferred()

func actor(x:float,z:float,kind:int,dye:int,phase:float,yaw:=.0,pace:=1.,mode:="walk",time:=1.52,head:=.0,adjust:=.0,dt:=.0)->void:
	var pos:=base*Vector3(x,.0,-z)
	pos.y=g.world.ground(pos.x,pos.z)+g.town.lift(pos.x,pos.z)
	var action:={"mode":mode,"freedom":1.,"amount":.86,"time":time,"clock":time+3.1,"gaze":head,"pitch":.031,"smile":.26,"speed":1.32*pace,"run":.0}
	if adjust>.0:action.adjust=adjust
	if dt>.0:action.dt=dt
	if mode=="talk":
		action.emphasis=.47
		action.accent=.29
		action.speaking=.61
		action.mouth=Vector2(.244,.52)
		action.brows=Color(.32,.23,.0,.134)
	var lod:int=figure.level_at(cam.global_position.distance_squared_to(pos))
	figure.draw(pos,ANGLE+yaw,phase,kind,dye,1.,pace,.0,lod,false,21000+kind*16+dye,action)

func scene(pitch:float,zoom:=68.,season:=0,hour:=15.16)->void:
	var w:=g.walker
	w.put(base.origin.x,base.origin.z,ANGLE,pitch)
	cam.fov=zoom
	g.sky.climate.configure([1,2,3][season],[2,3,1][season],true)
	g.sky.set_hour(hour,true)
	figure.weather(g.sky.climate)
	figure.reset()
	figure.motion.clock=4.62

func photo(name_:String)->void:
	figure.show()
	await settle(name_)

func settle(name_:String)->void:
	for frame in 26:await process_frame
	await RenderingServer.frame_post_draw
	var filename:=DIR+label+"_%02d_"%seq+name_+".jpg"
	var image:=root.get_texture().get_image()
	if image.save_jpg(filename,.983)!=OK:failures+=1
	print(name_," ",seq," ",cam.fov," FOV actors ",figure.motion.active)
	seq+=1

func group()->void:
	actor(-.68,2.77,1,6,.16,.048)
	actor(.19,3.06,5,14,.74,-.08,1.,"walk",2.4,-.23)
	actor(.92,3.47,12,2,.61,PI-.05)
	actor(-.26,4.92,16,5,.34,.25,1.,"talk",.7,.58)
	actor(.58,5.04,8,7,.068,-.12,1.,"listen",.32,-.51)
	actor(-.91,7.36,20,13,.83,PI-.13)
	actor(-.15,10.03,4,8,.35,.15)
	actor(.67,10.20,7,3,.65,.1)

func walking(t:float,x:float,z:float,kind:int,dye:int,speed:float,phase:float,adjust:=.0,look:=.0)->void:
	var distance:=absf(speed)*t
	var gait:=fposmod(phase+distance/figure.stride(kind),1.)
	actor(x,z-t*speed,kind,dye,gait,.0 if speed>.0 else PI,1.,"walk",1.3+t,look,adjust,1./30.)

func movie()->void:
	var folder:=DIR+label+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	scene(-.173,59.)
	for i in range(-18,145):
		var t:=i/30.
		var adjust:=smoothstep(.72,1.43,t)*(1.-smoothstep(3.43,4.03,t))
		var turn:=smoothstep(1.37,2.,t)*(1.-smoothstep(2.69,3.54,t))
		figure.reset()
		figure.motion.clock=4.4+t
		walking(t,-.69,7.23,1,6,1.29,.21,.0,.31*turn)
		walking(t,.112,7.14,5,14,1.20,.69,adjust,-.41*turn)
		walking(t,.926,1.76,12,2,-1.09,.24)
		walking(t,-.21,10.36,11,2,1.35,.17)
		walking(t,.517,11.23,8,7,1.15,.59)
		figure.show()
		await process_frame
		await RenderingServer.frame_post_draw
		if i<0:continue
		var image:=root.get_texture().get_image()
		if image.save_jpg(folder+"%04d.jpg"%i,.975)!=OK:failures+=1
	print("Wardrobe movie 145 frames")

func side_view(z:float,across:=3.46,rise:=1.52,aim:=.929,advance:=.0)->void:
	var target:=base*Vector3(.0,.0,-z)
	target.y=g.world.ground(target.x,target.z)+g.town.lift(target.x,target.z)
	var offset:=base.basis*Vector3(across,rise,advance)
	cam.look_at_from_position(target+offset,target+Vector3.UP*aim,Vector3.UP)

func silhouettes()->void:
	# Two people waiting and a passer-by, shoulder breadth and wrist edges.
	scene(-.228,54.,0,16.3)
	actor(-.803,2.553,13,4,.48,.51,.0,"talk",.92,.293)
	actor(-.065,2.603,18,14,.62,-.594,.0,"listen",.32,-.35)
	actor(.897,3.126,12,2,.81,PI-.12)
	await photo("waiting")
	scene(-.209,52.,0,16.3)
	actor(-.678,2.771,1,6,.12,PI+.06)
	actor(.161,2.617,7,3,.674,PI-.11)
	actor(.978,2.842,2,7,.852,PI-.18)
	await photo("rear")
	scene(-.154,49.,0,16.3)
	actor(-.51,2.448,7,9,.27,.25,.0,"wave",.47,.1)
	actor(.471,2.528,13,4,.52,-.544,.0,"listen",.85,-.423)
	await photo("cuffs")
	var initial:=cam.transform
	for day in 3:
		scene(-.18,42.,day,15.41)
		side_view(5.43)
		actor(.08,4.264,1,6,.08)
		actor(.14,5.497,18,9,.383)
		actor(-.02,6.712,4,0,.689)
		await photo(["crossing","coats","jackets"][day])
		cam.transform=initial
	scene(-.18,41.,0,17.46)
	side_view(5.26,-3.381,1.31,.941,.36)
	actor(.0,4.21,6,9,.73,.081,.0,"listen",.81,-.19)
	actor(.064,5.372,8,7,.17,PI+.28,.0,"talk",1.24,.381)
	actor(.257,6.717,15,4,.4,PI+.06)
	await photo("profile")
	cam.transform=initial

func side_movie()->void:
	# Dolly on the flowerbed side. The three people walk on their own
	# clocks while the lens follows the centre of the group.
	var initial:=cam.transform
	var folder:=DIR+label+"_walk/"
	DirAccess.make_dir_recursive_absolute(folder)
	scene(-.189,39.,0,16.27)
	for i in range(-18,154):
		var t:=i/30.
		figure.reset()
		figure.motion.clock=4.4+t
		side_view(10.378-1.24*t,3.61,1.283,.947,.71-.214*t)
		walking(t,.19,9.102,13,4,1.23,.138)
		walking(t,-.163,10.342,18,14,1.199,.46)
		walking(t,.037,11.709,8,7,1.213,.181)
		figure.show()
		await process_frame
		await RenderingServer.frame_post_draw
		if i<0:continue
		var image:=root.get_texture().get_image()
		if image.save_jpg(folder+"%04d.jpg"%i,.975)!=OK:failures+=1
	cam.transform=initial
	print("Wardrobe side track 154 frames")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	label=args[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_wardrobe")
	root.add_child(g)
	await g.assembled
	g.hud.root.hide()
	g.hud.black.hide()
	g.staging=true
	g.pause(true)
	g.walker.set_process(false)
	g.people.reset()
	figure=g.figures
	cam=g.walker.cam
	base=Transform3D(Basis(Vector3.UP,ANGLE),Vector3(291.96,.0,299.04))
	base.origin-=base.basis.x*1.41
	scene(-.237)
	actor(.0,2.48,1,6,.16,.24)
	await photo("alone")
	scene(-.219)
	group()
	await photo("group")
	scene(-.24)
	actor(-.35,1.73,5,14,.33,.41,.0,"talk",.47,-.29)
	actor(.49,1.95,6,1,.28,-.35,.0,"listen",1.14,-.4)
	await photo("conversation")
	scene(-.211,47.)
	actor(.0,1.51,1,6,.22,.21,.0,"talk",.67,-.23)
	await photo("portrait")
	scene(-.216,53.)
	actor(-.75,2.41,2,7,.18,.18)
	actor(.19,2.61,18,14,.59,-.41)
	actor(.92,2.82,3,4,.93,2.71)
	await photo("three")
	scene(-.211,57.,1)
	group()
	await photo("autumn")
	scene(-.211,57.,2)
	group()
	await photo("winter")
	scene(-.197,46.,0,18.3)
	actor(-.56,2.72,10,5,.26,.42)
	actor(.38,2.78,22,6,.81,-.19)
	await photo("evening")
	scene(-.19)
	for k in 21:g.people.tick(.05,cam.global_position,g.sky.night)
	await settle("street")
	scene(-.213,52.)
	actor(-.428,2.073,5,14,.22,.33,1.,"walk",1.23,.16,1.)
	actor(.374,2.217,11,4,.78,-.2,1.,"walk",1.93,-.29)
	actor(.949,4.31,20,13,.4,PI-.18)
	await photo("strap")
	scene(-.201,52.)
	actor(-.503,2.132,0,12,.128,.302)
	actor(.319,2.328,8,12,.51,-.161)
	actor(.671,4.41,12,2,.61,PI+.05)
	await photo("local")
	if args.has("cuts"):await silhouettes()
	if args.has("movie"):await movie()
	if args.has("track"):await side_movie()
	print("Wardrobe ",seq," photos, ",failures," failures")
	quit(1 if failures>0 else 0)
