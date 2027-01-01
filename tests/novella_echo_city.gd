extends SceneTree
## Godot --path . --single-threaded-scene --audio-driver Dummy --disable-vsync --windowed --resolution 1536x864 --script res://tests/novella_echo_city.gd
const Echo=preload("res://game/stories/echo/instrument.gd")
const Player=preload("res://tests/novella_echo.gd")
const Safe=preload("res://game/destination.gd")
const OUT:="res://build/novellas/echo/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var failed:=false
var stage:Stage
var label:="field"
var count:=0
func _initialize()->void:call_deferred("run")

func walk(route:Array)->void:
	var walker:=stage.walker
	var a:Vector2=route[0]
	walker.suspended=false
	walker.active=false
	walker.put(a.x,a.y,.0)
	var steps:=0
	for k in range(1,route.size()):
		var end:Vector2=route[k]
		var side:=.0
		for i in 560:
			var p:=Town.v2(walker.position)
			if p.distance_to(end)<.33:break
			walker.auto=p.direction_to(end).rotated(side+walker.yaw)
			walker._process(.05)
			steps+=1
			if i%20==0:side=[.0,.7,-.7,1.4,-1.4][(i/20)%5] if p.distance_to(Town.v2(walker.position))<.03 else .0
			if i==559:
				failed=true
				push_error("Blocked between %s and %s at %s"%[route[k-1],end,p])
				walker.put(end.x,end.y,.0)
	walker.auto=Vector2.ZERO
	walker.suspended=true
	print("Walk from ",a," to ",route[-1]," in ",steps*.05," s")

func frame(id:String)->void:
	if DisplayServer.get_name()=="headless":return
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.save_jpg(OUT+label+"_"+id+".jpg",.955)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size():label=args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	stage=Stage.new()
	stage.tour.append("test_echo")
	root.add_child(stage)
	await stage.assembled
	stage.hud.root.hide()
	stage.hud.black.hide()
	stage.walker.set_process(false)
	var stops:=Echo.sites()
	walk([stops[0].at,Vector2(-614.598,-231.137),Vector2(-613.884,-226.645),Vector2(-609.037,-208.006),Vector2(-608.395,-203.759),Vector2(-608.48,-200.791),Vector2(-609.409,-196.512),Vector2(-612.942,-185.158),Vector2(-598.915,-146.709),Vector2(-591.57,-125.57),Vector2(-572.84,-130.44),Vector2(-562.9,-134.92),Vector2(-556.77,-140.91),Vector2(-550.74,-148.13),Vector2(-551.43,-139.42),Vector2(-550.48,-126.52),Vector2(-542.31,-122.32),stops[1].at])
	walk([stops[1].at,Vector2(-533.158,-111.543),Vector2(-531.168,-106.564),Vector2(-529.059,-90.718),Vector2(-523.671,-72.438),Vector2(-522.09,-68.39),Vector2(-517.197,-63.472),Vector2(-516.11,-61.36),Vector2(-507.62,-59.86),Vector2(-491.7,-63.31),Vector2(-463.41,-76.55),Vector2(-448.79,-82.46),Vector2(-437.5,-86.34),Vector2(-427.28,-87.29),Vector2(-420.06,-92.68),stops[2].at])
	var player:=Player.new()
	for i in 3:
		var q:Dictionary=stops[i]
		var point:Vector2=q.at
		var shift:=Safe.clear_point(stage.walker,point).distance_to(point)
		print("Place ",q.name," shifts ",shift)
		if shift>.002:failed=true
		stage.sky.set_hour([18.52,18.66,19.12][i],true)
		stage.walker.put(point.x,point.y,q.yaw,q.pitch)
		stage.flora.follow(stage.walker.cam.global_position)
		var parent:=Control.new()
		root.add_child(parent)
		parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for trial in 2:
			var unit:=Echo.new()
			parent.add_child(unit)
			unit.solved.connect(func()->void:count+=1)
			unit.setup(stage,i)
			if trial==0:
				Player.wait_for(unit,.77)
				await frame("%s_search"%i)
				if i==1:
					Player.pan(unit,unit.source)
					Player.tap(unit,KEY_E)
					Player.wait_for(unit,.31)
					await frame("1_filter")
					Player.tap(unit,KEY_Q)
				player.pose(unit,i)
				await frame("%s_take"%i)
				if i==2:
					Player.button(unit,false)
					Player.wait_for(unit,1.52)
					Player.tap(unit)
					Player.wait_for(unit,.345)
					Player.tap(unit)
					Player.wait_for(unit,.26)
					await frame("2_answer")
			else:
				if not player.exercise(unit,i):failed=true
			unit.finish()
			unit.free()
		parent.free()
		if count!=i+1:failed=true
	for i in 7:await process_frame
	print("Field recordings ",count," finished. Failures ",failed)
	quit(1 if failed else 0)
