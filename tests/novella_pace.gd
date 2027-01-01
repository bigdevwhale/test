extends SceneTree
## Cost of the seven spectators on the jetty and of the lit window, with a GPU.
## Godot --path . --single-threaded-scene --disable-vsync --resolution 1920x1080 --script res://tests/novella_pace.gd
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var g:Stage

func _initialize()->void:run.call_deferred()

func sample(frames:int)->Array:
	for i in 40:await RenderingServer.frame_post_draw
	var ms:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var last:=Time.get_ticks_usec()
	var v:=root.get_viewport_rid()
	for i in frames:
		g.walker.yaw+=.0016*sin(i*.05)
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		ms.append((now-last)*.001)
		last=now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	ms.sort()
	gpu.sort()
	return [ms[ms.size()/2],ms[int(ms.size()*.95)],gpu[gpu.size()/2]]

func run()->void:
	g=Stage.new()
	g.tour.append("test_window")
	root.add_child(g)
	await g.assembled
	g.hud.root.show()
	g.hud.black.hide()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var d=g.cinema
	for id:String in d.journal.Program.IDS:
		d.journal.resume(id)
		for part in range(1,9):
			if part in d.journal.TASKS:d.journal.solved(id)
			else:d.journal.read_page(id,0)
	d.journal.splice(1)
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(21.1,true)
	g.walker.put(d.LAND.x,d.LAND.y,d.Jetty.ANGLE,-.04)
	g.command("go")
	for i in 60:await process_frame
	for taken:bool in [] if OS.get_cmdline_user_args().has("--window") else [false,true,false,true,false,true]:
		if d.dock:d.dock.seats_taken=taken
		print("Pier spectators ",taken," dock ",d.dock!=null," median/p95/gpu ms ",await sample(200))
	d.journal.watched=true
	d.journal.knocked=true
	d.follow("sill",true)
	for i in 10:await process_frame
	for shown:bool in [false,true,false,true]:
		d.house.scale=Vector3.ONE*(1. if shown else .001)
		print("Window shown ",shown," median/p95/gpu ms ",await sample(200))
	quit()
