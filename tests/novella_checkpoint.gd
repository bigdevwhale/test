extends SceneTree
## Godot --path . --single-threaded-scene --headless --script res://tests/novella_checkpoint.gd
## Interrupt each instrument after the final input, before its closing shot.
## A memory-only save sink also checks the actual write time and the restored sky.
const Roll=preload("res://tests/novellas.gd")
class Stage:
	extends "res://game/main.gd"
	signal assembled
	var writes:=0
	var memory:={}
	func run_tour()->void:assembled.emit()
	func store()->void:
		writes+=1
		var clock:={"hour":sky.hour}
		sky.climate.store(clock)
		cinema.saved_sky(clock)
		memory=JSON.parse_string(JSON.stringify({"film":cinema.journal.checkpoint(),"sky":clock}))

var g:Stage
var d
var j
var checks:=0
var failed:=0
var label:=""

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failed+=1
		push_error(label+" "+what)
	return ok

func key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func answer(id:String,i:int)->void:
	var u=d.view
	var sim=Roll.Players[id].new()
	var before:int=g.writes
	match id:
		"plate":
			sim.aim(u,i)
			sim.dial(u,sim.STEPS[i])
			sim.click(u)
			if i==2:
				sim.frames(u,100)
				check(g.writes==before,"Final photograph still covered")
				sim.click(u)
				sim.motion(u,Vector2(0,227))
		"echo":
			sim.pan(u,u.source)
			if i==1:sim.filter(u)
			sim.button(u,true)
			sim.wait_for(u,u.TIME[i]+.06)
			sim.button(u,false)
			if i==2:
				sim.wait_for(u,1.96)
				sim.tap(u)
				sim.wait_for(u,.29)
				sim.tap(u)
				sim.wait_for(u,.88)
				check(g.writes==before,"Two taps still need an answer")
				sim.tap(u)
		"beacon":
			if not check(sim.prepare(u,i),"Reach the signal phase"):return
			for mark:int in sim.ANSWERS[i]:
				check(g.writes==before,"Incomplete signal")
				key(KEY_LEFT if mark==0 else KEY_RIGHT)
		"ticket":
			sim.pose(u,i)
			if i==0:
				sim.press(u,KEY_DOWN)
				sim.press(u,KEY_DOWN)
				key(KEY_E)
			elif i==2:
				key(KEY_E)
				check(g.writes==before,"One stamp left")
				key(KEY_E)
			else:
				sim.key(u,KEY_SPACE,true)
				sim.move(u,Vector2(-900,-330))
				for line in 5:
					if u.complete:break
					sim.move(u,Vector2(870 if line%2==0 else -870,0))
					sim.move(u,Vector2(0,57))
				sim.key(u,KEY_SPACE,false)

func check_camera(before:Dictionary)->void:
	check(d.lens.is_empty(),"Camera returned")
	check(g.walker.cam.global_transform.is_equal_approx(before.matrix),"Original position and angle")
	check(is_equal_approx(g.walker.cam.fov,before.fov),"Original field of view")
	check(is_equal_approx(g.sky.hour,before.hour) and g.sky.climate.season==3 and g.sky.climate.weather==8,"Original weather")

func far_side()->void:
	label="Ticket from the platform side"
	j.restore({})
	d.refresh()
	var w:=g.walker
	var focus:Vector3=d.finds.focus("ticket")
	var station:Vector2=d.location("ticket").at
	var at:=Vector2.INF
	for angle in 24:
		var point:=Roll.Safe.clear_point(w,Town.v2(focus)+Vector2.DOWN.rotated(angle*TAU/24.)*1.6)
		if not point.is_finite() or point.distance_to(station)<=3.26:continue
		w.put(point.x,point.y,.0,-.8)
		if d.within_reach()=="ticket":
			at=point
			break
	if not check(at.is_finite(),"Safe pickup beyond normal station radius"):return
	print("Suitcase at ",at," station distance ",at.distance_to(station))
	if not check(d.within_reach()=="ticket","Within pickup reach"):return
	key(KEY_E)
	check(g.hud.kind=="evidence" and j.at("ticket")==1,"Read on pickup")
	key(KEY_ESCAPE)
	key(KEY_E)
	check(g.hud.kind=="evidence","Reopen the hidden item's letter")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	key(KEY_E)
	if not check(g.hud.kind=="puzzle","Reopen instrument without moving"):return
	answer("ticket",0)
	key(KEY_ESCAPE)
	key(KEY_E)
	check(g.hud.kind=="evidence" and j.at("ticket")==3,"Return to the next letter")
	key(KEY_ENTER)
	check(g.hud.kind=="" and d.within_reach()=="","Release the old pickup at station two")
	g.command("go")

func from_car()->void:
	label="Return to letter from car"
	j.restore({"active":"ticket","ticket":{"step":3}})
	d.refresh()
	g.walker.put(292.,299.,-.46,-.095)
	g.outing.choose("car")
	if not check(g.outing.mode=="car","Enter car"):return
	for i in 180:
		if not g.outing.drive.entry.active:break
		g.outing.movement(.033)
	key(KEY_I)
	check(g.hud.kind=="stories" and not g.walker.active,"Pause at the wheel")
	key(KEY_ESCAPE)
	check(g.outing.mode=="car" and g.walker.active,"Close films to resume driving")
	key(KEY_I)
	key(KEY_ENTER)
	check(g.hud.kind=="evidence" and g.outing.mode=="","Travel to saved letter on foot")
	key(KEY_ESCAPE)
	check(g.walker.active and d.within_reach()=="ticket","Resume walking at letter")

func stage(id:String,i:int,mode:String)->void:
	label="%s #%d %s"%[id,i,mode]
	var step:=i*2+2
	j.restore({id:{"step":step,"a":1},"active":id})
	d.refresh()
	d.follow(id,true)
	if not check(g.hud.kind=="puzzle","Open instrument"):return
	var before:Dictionary=d.lens.duplicate(true)
	var writes:int=g.writes
	answer(id,i)
	check(g.hud.kind=="puzzle" and not d.lens.is_empty(),"Keep the closing shot")
	check(g.writes==writes+1 and g.memory.film[id].step==step+1,"One immediate save")
	check(is_equal_approx(g.memory.sky.hour,before.hour) and g.memory.sky.year==before.climate.year,"Save original weather")
	var memory:Dictionary=g.memory.film
	if mode!="normal":
		key(KEY_ESCAPE)
		check_camera(before)
		check(g.hud.kind=="" and g.walker.active,"Released controls")
		if mode=="nearby":
			key(KEY_E)
			check(g.hud.kind=="evidence" and j.at(id)==step+1,"Esc then E goes to letter")
		else:
			j.restore(memory)
			d.refresh()
			key(KEY_I)
			key(KEY_ENTER)
			check(g.hud.kind=="evidence" and j.at(id)==step+1,"Reload then I and Enter go to letter")
	else:
		var u=d.view
		if id=="beacon" and i==2:
			for n in 140:u.tick(.1)
			await process_frame
			check(d.view==u and u.phase==u.Phase.GATHER,"Uninterrupted constellation")
		for n in 205:u.tick(.1)
		await process_frame
		await process_frame
		check(g.hud.kind=="evidence" and j.at(id)==step+1,"Letter after film")
		check(g.writes==writes+1,"No duplicate save")
		check_camera(before)
	g.command("go")
	await process_frame

func run()->void:
	g=Stage.new()
	g.tour.append("test_novella_checkpoint")
	root.add_child(g)
	await g.assembled
	g.set_process(false)
	g.walker.set_process(false)
	g.cinema.set_process(false)
	g.staging=true
	g.pause(false)
	g.hud.root.show()
	g.sky.climate.configure(3,8,true)
	g.sky.set_hour(8.42,true)
	d=g.cinema
	j=d.journal
	from_car()
	far_side()
	for id:String in Roll.Players:
		for i in 3:
			for mode:String in ["nearby","reload","normal"]:await stage(id,i,mode)
		print("Answered ",id," checks ",checks," problems ",failed)
	await create_timer(.41).timeout
	print("Answer checkpoints ",checks," checks, ",failed," problems")
	quit(1 if failed>0 else 0)
