extends SceneTree
## Run with --single-threaded-scene. No regular save or player profile is loaded.
const BASE := "res://build/novellas/beacon/"
const UNIT:=preload("res://game/stories/beacon/instrument.gd")
const TEST:=preload("res://tests/novella_beacon.gd")
var POINTS:Array=[]
var test:=TEST.new()
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:assembled.emit()

var g:Stage
var failed:=false

func _initialize()->void:
	call_deferred("run")

func verify(valid:bool,what:String)->void:
	if valid:return
	failed=true
	push_error(what)

func walk()->void:
	var path:Array=JSON.parse_string(FileAccess.get_file_as_string("res://tests/walks.json"))["Shkolnaya gate to tower"]
	var a:=path.find([1174.06,-524.17])
	var prev:=POINTS[0] as Vector2
	var steps:=0
	var largest:=.0
	for to in path.slice(maxi(0,a),path.size()-1)+[[1302.6,-631.2],[1299.58,-624.91]]:
		var v:=Vector2(to[0],to[1])
		var count:=maxi(1,ceili(v.distance_to(prev)/.18))
		for k in range(1,count+1):
			var p:=prev.lerp(v,float(k)/count)
			var q:Vector2=g.town.push(g.walker.flora_push(p),g.world.ground(p.x,p.y))
			if p.distance_to(q)>.018 and p.distance_to(q)>largest:print("Gap ",p," -> ",q)
			largest=maxf(largest,p.distance_to(q))
			steps+=1
		prev=v
	for p:Vector2 in POINTS:
		var q:Vector2=g.town.push(g.walker.flora_push(p),g.world.ground(p.x,p.y))
		verify(q.distance_to(p)<.005,"Unreachable "+str(p))
	print("Trail ",a," samples ",steps," largest projection ",largest)
	verify(a>=0 and largest<.02,"Trail discontinuity")

func snap(tag:String,n:=7)->void:
	for j in n:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(BASE+tag+".jpg",.95)
	print("Shot ",tag)

func survey(index:int)->void:
	var site:Dictionary=UNIT.sites()[index]
	g.walker.put(site.at.x,site.at.y,site.yaw,site.pitch)
	var cam:Camera3D=g.walker.cam
	var saved:=cam.global_transform
	var fov:=cam.fov
	var hud:=CanvasLayer.new()
	hud.layer=80
	g.add_child(hud)
	var unit:=UNIT.new()
	hud.add_child(unit)
	var count:=[0]
	unit.solved.connect(func():count[0]+=1)
	unit.setup(g,index)
	test.wait_for(unit,2.14)
	g.flora.follow(cam.global_position)
	g.town.lamp_halos.step(cam.global_position,g.sky.night)
	print("Site ",index," eye ",unit.eye," look ",unit.look," goal ",unit.goal," lamps ",unit.lights.lights.size())
	var capture:=DisplayServer.get_name()!="headless"
	var tag:="station"+str(index)
	if capture:await snap(tag+"-find")
	verify(test.align(unit,index),"Aiming "+tag)
	test.call_out(unit)
	test.wait_for(unit,.94)
	if capture:await snap(tag+"-reply")
	test.wait_for(unit,5.)
	var word:Array=test.ANSWERS[index]
	test.type_mark(unit,word[0])
	test.mouse(unit,true)
	test.wait_for(unit,.54)
	if capture:await snap(tag+"-lamp")
	test.mouse(unit,false)
	test.wait_for(unit,.25)
	for k in range(2,word.size()):test.type_mark(unit,word[k])
	if index==2:
		test.wait_for(unit,5.55)
		if capture:await snap("gather1")
		test.wait_for(unit,1.36)
		if capture:await snap("gather2")
		test.wait_for(unit,3.54)
		if capture:await snap("gather3")
		test.wait_for(unit,2.11)
		if capture:await snap("gather4")
		test.wait_for(unit,.89)
		g.sky.set_hour(20.76,true)
		if capture:await snap("gather5")
	test.wait_for(unit,8.)
	verify(count[0]==1,"Failed stage "+tag)
	unit.finish()
	verify(cam.global_transform.is_equal_approx(saved) and cam.fov==fov,"Camera "+tag)
	hud.queue_free()
	await process_frame

func run()->void:
	g=Stage.new()
	g.tour=PackedStringArray(["test_beacon"])
	root.add_child(g)
	await g.assembled
	g.set_process(false)
	g.hud.root.hide()
	g.hud.black.hide()
	g.hud.close()
	g.walker.suspended=true
	g.walker.active=false
	g.walker.set_process(false)
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(20.42,true)
	g.town.festive.update(g.sky.climate.months.w,g.sky.night)
	for site in UNIT.sites():POINTS.append(site.at)
	walk()
	for i in 3:await survey(i)
	print("Survey ", "FAILED" if failed else "OK")
	quit(1 if failed else 0)
