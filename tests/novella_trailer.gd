extends SceneTree
## Capture the real instruments, including the sounds from the player's actions.
## Run from the repository root with LN_RENDER_QUALITY=2.
## Godot --path . --single-threaded-scene --fixed-fps 30 --write-movie build/novellas/trailer/august.avi --resolution 1600x900 --windowed --disable-vsync --audio-driver Dummy --script res://tests/novella_trailer.gd -- take=august
## For a clear view of the camera case, replace august with shore above
## and append --shore. Each take writes frame markers alongside its AVI.
## python -B build/novellas/trailer/editor.py august
## python -B build/novellas/trailer/verify.py
const DIR:="res://build/novellas/trailer/"
const Programme=preload("res://game/stories/program.gd")
const Safe=preload("res://game/destination.gd")

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var director
var markers:Dictionary={}
var take:="august"
var errors:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->bool:
	if not ok:
		errors+=1
		push_error(what)
	return ok

func slate(label:String)->void:
	markers[label]=Engine.get_frames_drawn()
	print("Take ",label," frame ",markers[label]," kind ",g.hud.kind)
	var record:=FileAccess.open(DIR+take+".json",FileAccess.WRITE)
	record.store_string(JSON.stringify(markers,"  "))

func frames(n:int)->void:
	for i in n:await process_frame

func press(k:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func key(k:Key)->void:
	press(k,true)
	press(k,false)

func motion(pixels:Vector2)->void:
	var event:=InputEventMouseMotion.new()
	event.relative=pixels
	root.push_input(event,true)

func mouse(down:bool,which:=MOUSE_BUTTON_LEFT)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=which
	event.pressed=down
	root.push_input(event,true)

func study(down:bool)->void:
	# Walk zoom is read from the pressed state in Walker._process.
	var button:=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_RIGHT
	button.pressed=down
	Input.parse_input_event(button)
	Input.flush_buffered_events()

func street()->void:
	if g.hud.kind!="":g.command("go")
	g.walker.auto=Vector2.ZERO
	g.hud.root.show()

func cue(id:String,station:int)->bool:
	# New takes can begin at a saved checkpoint. Only the test journal is used.
	street()
	var page:={step=2+station*2,a=0}
	var save:={}
	save[id]=page
	director.journal.restore(save)
	director.refresh()
	director.follow(id,true)
	return check(g.hud.kind=="puzzle" and director.journal.site(id)==station,"Checkpoint "+id)

func opening()->bool:
	g.hud.home(true)
	await frames(48)
	slate("home")
	await frames(58)
	key(KEY_DOWN)
	await frames(45)
	slate("reels")
	key(KEY_I)
	if not check(g.hud.kind=="stories","Story box"):return false
	await frames(56)
	key(KEY_RIGHT)
	await frames(49)
	key(KEY_LEFT)
	await frames(48)
	if not check(director.view.keys[director.view.index]=="plate","Roll selector"):return false
	slate("visit")
	key(KEY_ENTER)
	await process_frame
	return check(g.hud.kind=="" and director.within_reach()=="plate","Arrival")

func approach(id:String,length:float,duration:int)->bool:
	# Start a few real steps up the path. Auto is Walker's normal local
	# movement input, so it still uses terrain, collisions, bob and footsteps.
	var w:=g.walker
	var a:Dictionary=director.finds.arrival(id)
	var point:Vector2=a.at
	var target:Vector3=director.finds.focus(id)
	var back:Vector2=(point-Town.v2(target)).normalized()
	var start:=Safe.resolve(w,point+back*length)
	if not check(start.is_finite(),"Safe approach "+id):return false
	var yaw:float=a.yaw
	var pitch:float=a.pitch
	var side:=.24 if id=="plate" else -.18
	w.put(start.x,start.y,yaw+side,.037)
	await frames(23)
	slate(id+"_walk")
	for n in duration:
		var t:=float(n)/(duration-1)
		var d:=point-Town.v2(w.position)
		w.yaw=yaw+side*(1.-smoothstep(.0,.79,t))-.014*sin(PI*t)
		w.pitch=lerpf(.037,pitch,smoothstep(.058,.956,t))
		w.auto=d.limit_length(1.).rotated(w.yaw)*.88
		await process_frame
	w.auto=Vector2.ZERO
	if id=="plate":
		await frames(5)
		study(true)
		await frames(35)
		print("View lens ",w.cam.fov)
		study(false)
	else:await frames(25)
	print("Stopped ",id," at ",w.position," distance ",point.distance_to(Town.v2(w.position)))
	return check(director.within_reach()==id,"Reachable prop "+id)

func camera()->bool:
	if not await approach("plate",3.41,86):return false
	slate("letter")
	key(KEY_E)
	if not check(g.hud.kind=="evidence","Found letter"):return false
	await frames(111)
	slate("finder")
	key(KEY_ENTER)
	if not check(g.hud.kind=="puzzle","Photo finder"):return false
	var p=director.view
	await frames(19)
	key(KEY_SPACE)
	await frames(11)
	var from:=Vector2(p.yaw,p.pitch)
	var target:=Vector2(p.site.bearing,p.site.tilt)
	for i in 77:
		var t:=smoothstep(.0,76.,i)
		var position:=from.lerp(target,t)+Vector2(.009,-.017)*sin(t*PI)
		motion((Vector2(p.yaw,p.pitch)-position)/(.00082*p.camera.fov/45.))
		if i==45:key(KEY_SPACE)
		await process_frame
	await frames(12)
	if not check(p.match_view,"Finder not registered"):return false
	slate("shutter")
	mouse(true)
	mouse(false)
	await frames(64)
	slate("photo_cut")
	return check(p.exposed>.0 and not p.complete,"Photo exposure")

func recorder(site:int)->bool:
	if not cue("echo",site):return false
	var mic=director.view
	await frames(9)
	slate("river" if site==0 else "tuning")
	await frames(12)
	var from:Vector2=mic.direction
	var to:Vector2=mic.source
	for i in 54:
		var t:=smoothstep(.0,53.,i)
		var angle:=from.lerp(to,t)+Vector2(-.02,.054)*sin(t*PI)
		motion((mic.direction-angle)/mic.sensitivity)
		await process_frame
	await frames(6)
	if site==1:
		for i in 4:
			mouse(true,MOUSE_BUTTON_WHEEL_UP)
			mouse(false,MOUSE_BUTTON_WHEEL_UP)
			await frames(8 if i<3 else 13)
	slate("river_take" if site==0 else "tuning_take")
	mouse(true)
	await frames(41 if site==0 else 38)
	print("Monitor ",site," capture ",mic.capture," skips ",mic.tape.monitor.get_skips())
	slate("river_cut" if site==0 else "tuning_cut")
	return check(mic.capture>.6,"Tape not running")

func railway()->bool:
	street()
	director.journal.restore({})
	director.refresh()
	g.sky.set_hour(19.18,true)
	director.follow("ticket",true)
	if not await approach("ticket",2.63,73):return false
	if not cue("ticket",0):return false
	slate("lock")
	await frames(22)
	for k:Key in [KEY_UP,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_RIGHT,KEY_DOWN]:
		key(k)
		await frames(12)
	await frames(19)
	if not check(director.view.cursor==2 and not director.view.complete,"Lock movement"):return false
	if not cue("ticket",1):return false
	var pencil=director.view
	slate("rubbing")
	await frames(12)
	for i in 18:
		var target:=Vector2(184.,66.).lerp(Vector2(545,71),smoothstep(.0,17.,i))
		motion(target-pencil.brush)
		await process_frame
	mouse(true)
	for i in 78:
		var t:=i/77.
		var target:=Vector2(603.+116.*sin(t*PI*7.-.51)+42.*t,51.+69.*t+7.*sin(t*PI*11.))
		motion(target-pencil.brush)
		await process_frame
	mouse(false)
	await frames(9)
	slate("receipt_cut")
	return check(pencil.lead.stained>0 and not pencil.complete,"Pencil")

func signal_lamp()->bool:
	if not cue("beacon",2):return false
	var lamp=director.view
	await frames(31)
	slate("signal")
	await frames(19)
	var from:Vector2=lamp.look
	for i in 51:
		var aim:=from.lerp(lamp.goal,smoothstep(.0,50.,i))
		motion((lamp.look-aim)/lamp.SENSITIVITY)
		await process_frame
	await frames(13)
	if not check(lamp.phase==lamp.Phase.CALL,"Signal aim"):return false
	slate("call")
	key(KEY_E)
	for i in 194:
		if lamp.phase==lamp.Phase.SEND:break
		await process_frame
	if not check(lamp.phase==lamp.Phase.SEND,"No signal"):return false
	slate("reply")
	await frames(8)
	for i in 2:
		mouse(true)
		await frames(17)
		mouse(false)
		await frames(11)
	return check(lamp.accepted==2 and lamp.errors==0,"Transmission")

func projection()->bool:
	street()
	var save:={}
	for id:String in Programme.IDS:save[id]={step=9,a=0,b=1}
	director.journal.restore(save)
	director.refresh()
	slate("cinema")
	director.watch()
	if not check(g.hud.kind=="screening","Reel"):return false
	await frames(195)
	slate("end")
	var room=director.view
	print("Film clock ",room.time," / ",room.film.video.stream_position)
	return check(room.played and room.time<6.87 and not room.present,"Opening titles only")

func run()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("take="):take=arg.trim_prefix("take=")
	g=Stage.new()
	g.tour.append("test_august_trailer")
	root.add_child(g)
	await g.assembled
	g.hud.root.show()
	g.hud.black.hide()
	director=g.cinema
	# Capture ambience and the instruments alone. Only the film's own
	# approved score enters later, with its downbeat on the moving film strip.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),true)
	g.sound.wait=100000.
	g.sound.music.stop()
	g.setting("world",1.,false)
	await process_frame
	if OS.get_cmdline_user_args().has("--shore"):
		g.setting("people",0.,false)
		director.follow("plate",true)
		await frames(41)
		await camera()
	elif await opening() and await camera() and await recorder(0) and await recorder(1) and await railway() and await signal_lamp():
		await projection()
	street()
	await frames(3)
	# Let the MovieWriter flush one more audio block with all players gone.
	director=null
	g.queue_free()
	await frames(5)
	print("Preview ",errors," problems")
	quit(1 if errors else 0)
