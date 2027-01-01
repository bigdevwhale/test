extends SceneTree
## Godot --path . --single-threaded-scene --audio-driver Dummy --disable-vsync --windowed --resolution 1920x1080 --script res://tests/options_city.gd -- live
const OUT:="res://build/novellas/options/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var stage:Stage
var label:="live"
var checks:=0
var errors:=0

func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	errors+=1
	push_error(what)

func frame(id:String,wait:=.0)->void:
	if wait>.0:await create_timer(wait).timeout
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_jpg(OUT+label+"_"+id+".jpg",.96)==OK,"Save "+id)
	print("Shot ",id," ",stage.sky.climate.description()," ",stage.sky.hour)

func key(code:Key)->void:
	for down in [true,false]:
		var input:=InputEventKey.new()
		input.keycode=code
		input.physical_keycode=code
		input.pressed=down
		root.push_input(input,true)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size():label=args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	stage=Stage.new()
	stage.tour.append("test_options")
	root.add_child(stage)
	await stage.assembled
	stage.hud.black.hide()
	stage.command("pause")
	stage.command("menu")
	var settings=stage.hud.panel
	expect(stage.hud.kind=="menu" and not root.disable_3d,"Live preview lost the city")
	await frame("world",.44)
	var afternoon:float=settings.live_hour.dusk-settings.live_hour.dawn
	for test in [[2,6,16.75,"autumn"],[3,8,11.67,"winter"],[0,1,6.12,"spring"]]:
		settings.controls.season[test[0]].pressed.emit()
		settings.controls.weather[test[1]].pressed.emit()
		settings.live_hour.value=test[2]
		await frame(test[3],2.65)
		expect(stage.sky.climate.months.max_axis_index()==test[0],"Wrong season")
		expect(stage.sky.climate.sky_code==test[1],"Wrong sky")
		expect(absf(stage.sky.hour-test[2])<.009,"Clock did not move")
		expect(settings.status.text==stage.sky.climate.description(),"Stale sky caption")
		if test[0]==3:expect(settings.live_hour.dusk-settings.live_hour.dawn<afternoon*.6,"Day length")
	settings.set_choice("tab",1)
	settings.sliders.fov.value=82.
	await frame("sound")
	expect(is_equal_approx(stage.walker.cam.fov,82.),"Live field of view")
	settings.sliders.fov.value=68.
	settings.set_choice("tab",2)
	for i in settings.controls.topic.size():
		settings.set_choice("topic",i)
		await frame("guide%d"%i)
	settings.controls.links.back.pressed.emit()
	expect(stage.hud.kind=="pause","Failed to return to pause")
	stage.command("menu")
	settings=stage.hud.panel
	settings.controls.links.go.pressed.emit()
	expect(stage.hud.kind=="" and stage.walker.active,"Could not continue walk")
	key(KEY_P)
	expect(stage.hud.kind=="menu","P from the walk")
	key(KEY_ESCAPE)
	expect(stage.hud.kind=="","Esc from the walk menu")
	stage.hud.home(true)
	stage.command("menu")
	key(KEY_P)
	expect(stage.hud.kind=="title","P back to title")
	stage.command("go")
	print("In-game options ",checks," checks, ",errors," problems")
	quit(1 if errors else 0)
