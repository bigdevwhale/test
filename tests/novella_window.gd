extends SceneTree
## The grandfather's window: rhythm, saves, remarks, then the real city.
## --headless --script res://tests/novella_window.gd [-- --rules]
## With a GPU it also saves build/novellas/window_*.jpg
const Ledger=preload("res://game/stories/journal.gd")
const House=preload("res://game/stories/home/window.gd")
const Talk=preload("res://game/residents/film_talk.gd")
const Home=preload("res://game/stories/home/legacy.gd")
const S=preload("res://game/ui/summer.gd")
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var g:Stage
var d
var j
var checks:=0
var failed:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failed+=1
		push_error(what)
	return ok

func complete(book,cut:int)->void:
	for id:String in Ledger.Program.IDS:
		book.resume(id)
		for part in range(1,9):
			if part in Ledger.TASKS:book.solved(id)
			else:book.read_page(id,0)
	book.splice(cut)

func rules()->void:
	for good in [[.0,.2,.8],[1.,1.35,2.2],[.0,.5,1.4],[.0,.1,1.9]]:check(House.rhythm(PackedFloat32Array(good)),"rhythm "+str(good))
	for bad in [[.0,.2],[.0,.5,.9],[.0,.9,1.1],[.0,.3,.6],[.0,.2,3.]]:check(not House.rhythm(PackedFloat32Array(bad)),"false rhythm "+str(bad))
	check(House.rhythm(PackedFloat32Array([.0,.9,1.1]),true),"help after two attempts")
	var b:=Ledger.new()
	check(not b.window_route() and not b.answer(),"window before the film")
	complete(b,1)
	check(not b.epilogue() and not b.window_route(),"window before the show")
	b.watched=true
	check(b.epilogue() and b.window_route() and b.sill,"route after the show")
	b.restore(JSON.parse_string(JSON.stringify(b.checkpoint())))
	check(b.sill and not b.knocked,"route saved")
	check(b.answer() and b.knocked and not b.sill and not b.answer(),"one answer")
	b.heard.append("club")
	var copy=JSON.parse_string(JSON.stringify(b.checkpoint()))
	b.restore(copy)
	check(b.knocked and b.heard==["club"],"answer saved")
	copy.erase("knocked")
	copy.contact=[0,1,2,3]
	copy.developed=true
	b.restore(copy)
	check(b.developed and b.knocked and not b.epilogue(),"print from an older save")
	b.restore({"knocked":true,"sill":true,"heard":[1,"x",{}]})
	check(not b.knocked and not b.sill and b.heard==["x"],"damaged state")
	for text:String in Home.LATE+[Home.LAST,Home.NOTE.replace("\n\n","\n")]:check(S.lines_for(text,612.,22 if text!=Home.NOTE else 18,515,true).size()<=4,"letter clipped: "+text)
	for text:String in Home.LATE+[Home.LAST]+Home.CRUMBS.values():check(S.lines_for(text,460.,18,540,true).size()<=4,"slip clipped: "+text)
	# Every remark must have at least one possible speaker.
	var faces:=preload("res://game/residents/person.gd").new()
	for line:Array in Talk.LINES:
		var speaker:=false
		for kind in 23:
			faces.kind=kind
			faces.voice="anna"
			if Talk.suits(faces,line):speaker=true
		check(speaker,"no speaker for "+line[0])
	var talk:=Talk.new()
	faces.kind=4
	b=Ledger.new()
	check(talk.pick(b,faces).is_empty(),"spoiler before the letter")
	b.opened=true
	var first:=talk.pick(b,faces)
	check(first.size()==4,"first remark")
	talk.told(b,first[0])
	check(talk.pick(b,faces).is_empty() and talk.pick(b,faces)[0]!=first[0],"space between remarks")

func key(k:Key)->void:
	for down:bool in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func shot(name:String,frames:=10)->void:
	for i in frames:await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/novellas/window_"+name+".jpg",.94)

func wait(t:float)->void:
	var steps:=ceili(t/.05)
	for i in steps:
		d.window(.05)
		d.compass.update(.05)
		d.post.update(.05)

func button(k:JoyButton)->void:
	for down:bool in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=k
		e.pressed=down
		root.push_input(e,true)

## The same knock from a gamepad, in rain and then in a snowy evening.
func weather_and_pad()->void:
	for row in [["rain",1,5,20.6],["winter",3,8,18.4],["frost",3,2,13.]]:
		j.developed=false
		j.knocked=false
		d.house.since=-1.
		d.house.hits.clear()
		g.sky.climate.configure(row[1],row[2],true)
		g.sky.set_hour(row[3],true)
		g.figures.weather(g.sky.climate)
		d.follow("sill",true)
		check(d.within_reach()=="sill","window in "+row[0])
		wait(.3)
		for pause in [.25,.75,.0]:
			button(JOY_BUTTON_A)
			if pause>.0:wait(pause)
		check(j.knocked and d.house.busy(),"gamepad knock in "+row[0])
		wait(8.2)
		await shot(row[0],20)
		button(JOY_BUTTON_A)
		check(g.hud.kind=="darkroom","gamepad takes photographs in "+row[0])
		button(JOY_BUTTON_B)
		if g.hud.kind!="":key(KEY_ESCAPE)
		check(g.hud.kind=="","leave darkroom after "+row[0])
	# Nobody sits in the rain, everybody returns afterwards.
	var w=g.walker
	w.put(d.LAND.x,d.LAND.y,d.Jetty.ANGLE,-.04)
	for row in [["pier_rain",1,5],["pier_winter",3,2]]:
		g.sky.climate.configure(row[1],row[2],true)
		g.sky.set_hour(19.5,true)
		g.figures.weather(g.sky.climate)
		d.dock_timer=.0
		d.pier(.05)
		wait(1.5)
		await shot(row[0],24)

func city()->void:
	g=Stage.new()
	g.tour.append("test_window")
	root.add_child(g)
	await g.assembled
	g.hud.root.show()
	g.hud.black.hide()
	d=g.cinema
	j=d.journal
	# The test owns the clock of the window. Frames are only for pictures.
	d.set_process(false)
	complete(j,1)
	d.refresh()
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(21.1,true)
	var w=g.walker
	w.put(d.LAND.x,d.LAND.y,d.Jetty.ANGLE,-.04)
	g.command("go")
	d.dock_timer=.0
	d.pier(.05)
	check(d.dock!=null,"dock")
	await shot("pier",24)
	w.put(d.LAND.x+2.2,d.LAND.y-2.,d.Jetty.ANGLE+.4,-.12)
	await shot("guests",24)
	j.watched=true
	d.post.deliver()
	check(d.post.can_follow and d.post.loose=="show","mother sends the player on")
	d.post.point("show")
	check(j.sill and g.people.social.tips.active==Home.SILL_LABEL,"street route to the window")
	g.hud.map(false)
	check(g.hud.kind=="map","map opens with the window route")
	g.command("go")
	# On foot across the garden, from the playground to the glass.
	w.put(186.,161.,.0,.0)
	var gap:=INF
	var side:=.0
	for i in 400:
		var here:=Vector2(w.position.x,w.position.z)
		gap=here.distance_to(House.SPOT)
		if gap<1.:break
		w.yaw=atan2(here.x-House.SPOT.x,here.y-House.SPOT.y)
		w.auto=Vector2(.0,-1.).rotated(side)
		w._process(.05)
		if here.distance_to(Vector2(w.position.x,w.position.z))<.03:side+=.7
		elif i%20==0:side=.0
	w.auto=Vector2.ZERO
	w.vel=Vector2.ZERO
	check(gap<1. and d.within_reach()=="sill","walk to the window, gap "+str(gap))
	w.put(181.,167.,House.ANGLE,.02)
	d.window(.05)
	wait(2.)
	await shot("lamp_far",16)
	d.follow("sill",true)
	var at:=Vector2(w.position.x,w.position.z)
	check(at.distance_to(House.SPOT)<2.1 and d.within_reach()=="sill","standing by the window")
	wait(.3)
	print("Window ground ",w.position.y," sill ",House.SILL_HEIGHT," eye ",w.cam.global_position.y)
	check(d.compass.prompt.begins_with("Постучать"),"prompt")
	g.sky.set_hour(13.,true)
	wait(1.5)
	await shot("day",20)
	g.sky.set_hour(21.1,true)
	await shot("dark",20)
	for pause in [.25,.75,.0]:
		key(KEY_E)
		if pause>.0:wait(pause)
	check(j.knocked and d.house.busy(),"recognised knock")
	wait(3.)
	await shot("shadow",8)
	wait(1.4)
	check(g.people.social.overlay.line.visible or g.people.social.overlay.line_left>.0,"Lida answers")
	await shot("lida",8)
	wait(4.)
	check(d.compass.prompt.begins_with("Взять снимки"),"photographs on the sill")
	var recorded:=ResourceLoader.exists("res://snd/neighbours/lida_window.ogg")
	check((d.house.voice.stream!=null)==recorded,"Lida speaks when recorded")
	print("Lida recorded ",recorded)
	await shot("gift",8)
	key(KEY_E)
	if check(g.hud.kind=="darkroom","take photographs"):
		var desk=d.view
		key(KEY_ESCAPE)
		check(g.hud.kind=="" and d.within_reach()=="sill","back to the street")
		key(KEY_E)
		desk=d.view
		key(KEY_SPACE)
		desk.tick(.52)
		for k in [KEY_1,KEY_2,KEY_2,KEY_4,KEY_3,KEY_4]:key(k)
		check(j.order==j.TOGETHER,"drawing")
		key(KEY_ENTER)
		desk.automatic=true
		for i in 900:
			if j.developed and desk.phase==desk.Phase.PHOTO:break
			desk.tick(.02)
		check(j.developed,"photograph")
		key(KEY_ENTER)
		check(g.hud.kind=="" and d.post.notification==Home.LAST,"last message")
		wait(2.)
		check(d.post.visible,"last message on screen")
		await shot("last",10)
	await weather_and_pad()
	g.queue_free()
	for i in 6:await process_frame

func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build/novellas")
	rules()
	if not OS.get_cmdline_user_args().has("--rules"):await city()
	print("Window ",checks," checks, ",failed," problems")
	quit(1 if failed else 0)
