extends SceneTree
## --script res://tests/garden_flight_city.gd -- city prefix=study
## Optional --fixed-fps 30 --write-movie build/novellas/wings/flight.avi, then -- city film
## Normal walker views and a few very close lenses for inspecting movement.
const OUT:="res://build/novellas/wings/"
const Flight=preload("res://game/nature/garden_flight.gd")
const Trail=preload("res://game/nature/wing_trail.gd")
const CENTRE:=Vector2(394.1,198.1)
const ALONG:=Vector2(.682,-.731)
const SIDE:=Vector2(.731,.682)
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var g:Stage
var w:Walker
var f:Flight
var args:=OS.get_cmdline_user_args()
var prefix:="study"
var failures:=0
var checks:=0
var shots:=0
var markers:Dictionary={}

func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
	return ok

func frames(n:int)->void:
	for i in n:await process_frame

func snap(id:String,n:=7)->void:
	await frames(n)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_jpg(OUT+prefix+"_"+id+".jpg",.982)==OK,id+" capture")
	shots+=1
	print(id," ",w.cam.global_position," t ",snappedf(f.clock,.01)," flight ",f.butterflies.visible_instance_count," water ",f.skimmers.visible_instance_count," air ",f.air.visible_instance_count," glow ",snappedf(f.sparks,.01),"  calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func place(p:Vector2,yaw:float,pitch:float,h:=1.646,fov:=64.)->Vector3:
	w.put(p.x,p.y,yaw,pitch)
	w.cam.fov=fov
	var at:=w.position+Vector3.UP*h
	w.cam.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.0)),at)
	return at

func aim(eye:Vector3,target:Vector3,fov:float)->void:
	w.cam.fov=fov
	w.cam.global_transform=Transform3D(Basis.IDENTITY,eye).looking_at(target)

func nearest(kind:int,at:Vector3)->Trail:
	var chosen:Trail
	var best:=INF
	for a in f.airborne:
		if a.habitat!=kind or not a.chosen:continue
		var gap:=a.home.distance_to(at)
		if gap<best:
			best=gap
			chosen=a
		print("Route ",kind," ",a.colour," ",a.home," span ",snappedf(a.span,.001)," t ",snappedf(a.period,.001)," start ",snappedf(a.start,.002)," stops ",a.stops)
	return chosen

func gather(kind:int,at:Vector3,label:String)->void:
	var choice:=nearest(kind,at)
	if not expect(choice!=null,label+" habitat"):return
	var best:=INF
	var clock:=.0
	for i in 235:
		var t:=i*.05
		choice.advance(t,.0,f.wind,at)
		var dist:=at.distance_to(choice.transform.origin)
		var score:=absf(dist-1.42)+.74*absf(choice.transform.origin.y-at.y+.577)+(.84 if choice.resting else .0)+absf(sin(choice.wings.r*TAU))*.068
		if score<best:
			best=score
			clock=t
	g.life.set_process(false)
	f.clock=clock
	f.update(.0)
	var p:=choice.transform.origin
	print("Focus ",label," at ",p," from ",at," time ",clock," distance ",p.distance_to(at)," wings ",choice.wings," vis ",choice.visible)
	aim(at,p,26.)
	await snap(label+"_near",10)
	var mesh:=f.skimmers if kind==Trail.WATER else f.butterflies
	for i in mesh.visible_instance_count:
		var tr:=mesh.get_instance_transform(i)
		print("Slot ",i," ",tr.origin," pixel ",w.cam.unproject_position(tr.origin)," scale ",tr.basis.get_scale()," data ",mesh.get_instance_custom_data(i))
	var macro_:Vector3=p+p.direction_to(at)*.749+Vector3.UP*.466
	aim(macro_,p,19.)
	await snap(label+"_macro",11)
	if kind==Trail.BED:
		for i in 4:
			f.clock=clock+.68+i*.521
			f.update(.0)
			p=choice.transform.origin
			aim(at,p,26.)
			await snap(label+"_check"+str(i),8)
			print("Point ",p," pixel ",w.cam.unproject_position(p)," wings ",choice.wings)
	g.life.set_process(true)

func survey()->void:
	g.sky.climate.configure(1,1,true)
	g.sky.set_hour(16.14,true)
	place(Vector2(291.96,299.04),-.761,-.14)
	await snap("avenue",22)
	expect(f.butterflies.visible_instance_count>0,"Starting view")
	print("Habitat ",f.beds.size()," beds, ",f.sampled," crowns, ",f.shore.size()," banks")
	var bed:=place(CENTRE-ALONG*132.-SIDE*2.12,-1.62,-.475)
	await snap("bed",16)
	await gather(Trail.BED,bed,"bed")
	for d:float in [36.,60.,84.,108.,132.,156.,180.]:
		var at:=place(CENTRE-ALONG*d-SIDE*2.1,-1.4,-.314)
		await frames(4)
		expect(f.butterflies.visible_instance_count>0,"Boulevard bed "+str(d))
		print("Plot ",d," ",at)
		nearest(Trail.BED,at)
	place(CENTRE-ALONG*132.-SIDE*2.12,-1.62,-.475)
	g.sky.climate.configure(1,4,true)
	await snap("rain")
	expect(not f.enabled,"No butterflies in rain")
	g.sky.climate.configure(3,2,true)
	g.sky.set_hour(13.71,true)
	await snap("winter")
	expect(not f.enabled,"No butterflies in winter")
	g.sky.climate.configure(1,1,true)
	g.sky.set_hour(18.9,true)
	var shore:=place(Vector2(382.4,-71.14),-.54,-.281)
	await snap("bank",16)
	await gather(Trail.WATER,shore,"bank")
	shore=place(Vector2(387.47,-155.24),-2.73,-.263)
	await snap("shore",15)
	await gather(Trail.WATER,shore,"shore")
	var grove:=place(Vector2(-615.13,-241.72),.87,-.136)
	await snap("grove",16)
	nearest(Trail.GRASS,grove)
	grove=place(Vector2(-571.52,-288.43),1.31,-.137)
	await snap("pines",15)
	nearest(Trail.GRASS,grove)
	grove=place(Vector2(-573.69,-283.14),.91,-.071)
	await snap("edge",15)
	if nearest(Trail.GRASS,grove):await gather(Trail.GRASS,grove,"birch")
	grove=place(Vector2(-573.69,-283.14),.91,-.071)
	g.sky.set_hour(23.1,true)
	await snap("dark",20)
	for i in 4:
		w.cam.global_transform=Transform3D(Basis.from_euler(Vector3(-.072,1.58+.83*i,.0)),grove)
		await snap("dark"+str(i),17)

func mark(id:String)->void:
	markers[id]=Engine.get_frames_drawn()
	print("Flight ",id," ",markers[id])

func pass_by(id:String,spot:Vector2,focus:Vector3,kind:int,index:int,n:int,fov:Vector2,track:float)->void:
	var seat:=place(spot,-1.21,-.37)
	await frames(19)
	var contact:=nearest(kind,focus)
	if not expect(contact!=null,id+" focus"):return
	# Arrive a moment before takeoff. Only the shot clock and the camera
	# are chosen here. Placement, takeoff, wingbeat and wind are live.
	if index==contact.excursion:index=(index+1)%contact.stops.size()
	var takeoff:=fposmod(index-contact.start,contact.stops.size())*contact.period
	f.clock=takeoff-.823+contact.period*contact.stops.size()
	await frames(14)
	var horizon:=contact.home+Vector3.UP*(.53 if kind!=Trail.WATER else .0)
	var direction:=(horizon-seat).normalized()
	var rail:=direction.cross(Vector3.UP).normalized()
	var before:=contact.transform.origin
	var gaze:=before
	var near:=INF
	var far:=.0
	var seen:=0
	mark(id+"_in")
	for i in n:
		var step:=i/float(n-1)
		var u:=smoothstep(.0,1.,step)
		var eye:=seat+rail*(.239*(u-.5))+direction*(.046*sin(PI*step))
		var p:=contact.transform.origin
		var distance:=p.distance_to(eye)
		near=minf(near,distance)
		far=maxf(far,distance)
		# Follow the centre of a turn without mimicking the individual wing beats.
		gaze=gaze.lerp(p+(p-before)*.92,.397)
		before=p
		aim(eye,horizon.lerp(gaze,track),lerpf(fov.x,fov.y,u))
		if w.cam.is_position_in_frustum(p):seen+=1
		await process_frame
	mark(id+"_out")
	print("On screen ",id," ",seen,"/",n," range ",snappedf(near,.01),"–",snappedf(far,.01))
	expect(seen>=n*.79,id+" framing")

func grove(id:String,spot:Vector2,night:bool,yaw:float,n:int)->void:
	g.sky.set_hour(22.71 if night else 19.27,true)
	var eye:=place(spot,yaw,-.052,1.683,56.)
	await frames(32)
	mark(id+"_in")
	for i in n:
		var step:=i/float(n-1)
		var u:=smoothstep(.0,1.,step)
		var turn:=Basis.from_euler(Vector3(-.052+.051*u,yaw+.271*u,.0))
		w.cam.global_transform=Transform3D(turn,eye-turn.z*step*.562)
		await process_frame
	mark(id+"_out")

func film()->void:
	g.sky.climate.configure(1,1,true)
	g.sky.set_hour(16.28,true)
	await pass_by("day",CENTRE-ALONG*133.-SIDE*2.91,Vector3(303.2659,-5.723,294.657),Trail.BED,1,112,Vector2(57.,32.),.52)
	await pass_by("wings",CENTRE-ALONG*132.-SIDE*2.09,Vector3(303.2659,-5.723,294.657),Trail.BED,1,124,Vector2(24.,20.),.988)
	g.sky.set_hour(17.42,true)
	await pass_by("amber",CENTRE-ALONG*135.-SIDE*2.11,Vector3(302.06,-5.56,297.08),Trail.BED,4,126,Vector2(21.,18.),.974)
	g.sky.set_hour(18.86,true)
	await pass_by("pond",Vector2(383.49,-71.367),Vector3(385.72,-16.49,-72.44),Trail.WATER,0,124,Vector2(26.,16.),.972)
	await grove("wood",Vector2(-573.69,-283.14),false,.8,111)
	await grove("dusk",Vector2(-573.69,-283.14),true,.8,116)
	var out:=FileAccess.open(OUT+prefix+".json",FileAccess.WRITE)
	out.store_string(JSON.stringify(markers,"  "))

func run()->void:
	if not args.has("city") or DisplayServer.get_name()=="headless":
		print("Pass city on a graphical test stage to capture flying insects.")
		quit()
		return
	for token in args:
		if token.begins_with("prefix="):prefix=token.trim_prefix("prefix=").validate_filename()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	g=Stage.new()
	g.tour.append("test_garden_visits")
	root.add_child(g)
	await g.assembled
	w=g.walker
	f=g.life.garden
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),true)
	g.hud.root.hide()
	g.hud.black.hide()
	g.pause(true)
	g.opt.quality=2
	g.quality(2)
	Engine.max_fps=0
	if args.has("film"):await film()
	else:await survey()
	print("Garden city ",shots," photos, ",checks," checks, ",failures," errors")
	g.queue_free()
	for k in 6:await process_frame
	quit(1 if failures>0 else 0)
