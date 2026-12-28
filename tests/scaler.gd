extends "res://tests/lighting.gd"
## Recreate each temporal pipeline at the intended window size. Keep the
## light, the clock and the camera the same for the three scales.
const ROUTE:=[
	["grove",79.82,-319.26,176.,-5.7,1,2,15.496],
	["town",18.23,66.08,6.89,6.,1,2,15.496],
	["lake",355.11,-170.21,-256.36,-.94,1,2,15.496],
	["pier",389.21,-151.4,154.,-4.1,1,1,17.04],
	["fir",286.7,289.1,81.,13.,3,1,14.4],
	["wet",296.2,303.,-42.9718,-7.12,1,5,16.9]]
func benchmark(label:String) -> void:
	for i in 12:await RenderingServer.frame_post_draw
	await snapshot(label,count)
	if OS.has_environment("LN_BENCH_PHOTO"):
		var frame:=vp.get_texture().get_image()
		frame.save_jpg("res://build/"+OS.get_environment("LN_BENCH_PHOTO")+"_"+label.replace("/","_")+".jpg",.971)

func run(game:Node)->int:
	game.hud.black.hide()
	game.hud.root.hide()
	game.hud.close()
	game.walker.set_process(false)
	camera=game.walker.cam
	vp=game.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	print("Lens ",vp.size," quality ",game.opt.quality)
	var trials=[["native",1.],["taa85",.8533],["fsr82",.82],["taa73",.7333]]
	if OS.has_environment("LN_BENCH_TAA"):trials=[["native",1.],["taa88",.883],["taa76",.76]]
	if OS.has_environment("LN_NATIVE_ONLY"):trials.resize(1)
	if OS.has_environment("LN_DETAIL"):trials.append(["fsr100",1.])
	for trial in trials:
		if trial[0]!="native":
			var use_taa:bool=trial[0].begins_with("taa")
			vp.use_taa=use_taa
			vp.msaa_3d=Viewport.MSAA_DISABLED
			vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if use_taa else Viewport.SCALING_3D_MODE_FSR2
			vp.scaling_3d_scale=trial[1]
			vp.fsr_sharpness=.404
		print("Scale ",vp.scaling_3d_scale," algorithm ",vp.scaling_3d_mode," temporal ",vp.use_taa)
		for view in ROUTE:
			game.sky.climate.configure(view[5],view[6],true)
			game.sky.set_hour(view[7],true)
			game.figures.weather(game.sky.climate)
			game.walker.put(view[1],view[2],deg_to_rad(view[3]),deg_to_rad(view[4]))
			game.flora.follow(camera.global_position)
			game.town.light_near(camera.global_position,game.sky.night)
			game.people.reset()
			for i in 5:await RenderingServer.frame_post_draw
			await benchmark(trial[0]+"/"+view[0])
			if game.get_tree().current_scene==null:return 75
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),false)
	return 0
