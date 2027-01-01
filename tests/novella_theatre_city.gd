extends SceneTree
## Godot --path . --single-threaded-scene --audio-driver Dummy --disable-vsync --windowed --resolution 1920x1080 --script res://tests/novella_theatre_city.gd -- summer
const Screen=preload("res://game/stories/theatre/screen.gd")
const OUT:="res://build/novellas/theatre/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var stage:Stage
var room:Screen
var name_:="summer"
var errors:=0

func _initialize()->void:call_deferred("run")

func frame(id:String,weight:float,power:float)->void:
	var lens:=stage.walker.cam
	lens.global_transform=room.seat(weight)
	lens.fov=42.
	stage.flora.follow(lens.global_position)
	for i in 12:
		room.tick(1./60.,power)
		await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.save_jpg(OUT+name_+"_"+id+".jpg",.96)
	print("Shot ",id," ",lens.global_position," lights ",power)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size():name_=args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	stage=Stage.new()
	stage.tour.append("test_theatre")
	root.add_child(stage)
	await stage.assembled
	stage.hud.root.hide()
	stage.hud.black.hide()
	stage.walker.set_process(false)
	stage.walker.suspended=true
	stage.sky.set_hour(18.14,true)
	stage.walker.put(389.21,-151.65,Screen.ANGLE,.031)
	stage.flora.follow(stage.walker.cam.global_position)
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if args.size()>1:img=Image.load_from_file("res://build/novellas/"+args[1]+".jpg")
	var source:=ImageTexture.create_from_image(img)
	stage.sky.set_hour(20.55,true)
	var time:=Time.get_ticks_usec()
	room=Screen.new()
	stage.add_child(room)
	room.setup(stage)
	print("Setup ",(Time.get_ticks_usec()-time)/1000.," ms")
	room.project(source)
	await frame("off",.0,.0)
	await frame("lamp",.0,.34)
	await frame("wide",.0,1.)
	for j in 5:await frame("move%d"%j,(j+1)*.177,1.)
	await frame("near",1.,1.)
	var window:=SubViewport.new()
	window.size=Vector2i(1920,1080)
	window.disable_3d=true
	root.add_child(window)
	var photo:=TextureRect.new()
	photo.texture=source
	photo.size=Vector2(window.size)
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	window.add_child(photo)
	var text:=Label.new()
	text.text="АВГУСТ   •   1996"
	text.add_theme_font_size_override("font_size",82)
	text.add_theme_constant_override("outline_size",7)
	text.position=Vector2(146,116)
	window.add_child(text)
	room.project(window.get_texture())
	await frame("title",1.,1.)
	stage.sky.set_hour(20.32,true)
	await frame("warm",.0,1.)
	stage.sky.set_hour(21.14,true)
	await frame("late",.0,1.)
	var lens:=stage.walker.cam
	lens.global_transform=room.seat(1.)
	var a:=lens.unproject_position(room.to_global(Screen.TARGET+Vector3.UP*Screen.HEIGHT*.5))
	var b:=lens.unproject_position(room.to_global(Screen.TARGET-Vector3.UP*Screen.HEIGHT*.5))
	var height:=a.distance_to(b)/root.get_visible_rect().size.y
	print("Film occupies ",height*100.,"% of frame")
	if absf(height-.8)>.002:errors+=1
	room.project(null)
	room.free()
	window.free()
	for i in 4:await process_frame
	quit(1 if errors else 0)
