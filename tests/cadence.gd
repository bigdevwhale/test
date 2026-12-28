extends RefCounted
## Repeatable street-level walks. The same number of steps and view directions
## are rendered on all GPUs. Simulation speed and real frame time stay separate.
# Name, east/south origin, destination, initial and final view, pitch, season,
# weather and clock. The meadow and the lake views turn through tree cells.
const LEGS:=[
	["grove",85.32,-308.03,92.22,-300.4,164.,268.,-4.2,1,2,15.496],
	["yard",18.23,66.08,17.46,57.87,-21.,54.,5.6,1,2,15.496],
	["lake",347.51,-170.69,356.6,-169.89,-189.,-288.,-.94,1,2,15.496],
	["pier",375.,-165.17,385.29,-161.17,-83.,-219.,-4.1,1,1,17.04],
	["fir",286.7,289.1,285.91,289.33,26.,139.,17.,3,1,14.4],
	["wet",296.2,303.,303.71,295.07,-85.,-16.,-8.42,1,5,16.9],
	["lenina",281.69,738.59,275.7,733.3,-110.,-30.,3.,1,2,15.496],
	["vahitova",72.86,1247.89,67.,1242.6,0.,80.,3.,1,2,15.496]]
var view_rid:RID
var frames:int=180

func distribution(arr:PackedFloat32Array)->Array:
	var copy:=arr.duplicate()
	copy.sort()
	var n:=copy.size()
	return [copy[n/2],copy[int(.90*n)],copy[int(.99*n)],copy[n-1]]

func place(w:Walker,leg:Array,fraction:float)->void:
	var x:=lerpf(leg[1],leg[3],fraction)
	var z:=lerpf(leg[2],leg[4],fraction)
	var r:=deg_to_rad(lerpf(leg[5],leg[6],smoothstep(0.,1.,fraction)))
	var p:=deg_to_rad(leg[7]+sin(fraction*TAU)*3.728)
	# Follow the walking surface with the eye at player height, including decks.
	w.put(x,z,r,p)

func track(game:Node,leg:Array)->Dictionary:
	game.sky.climate.configure(leg[8],leg[9],true)
	game.sky.set_hour(leg[10],true)
	game.figures.weather(game.sky.climate)
	var w:Walker=game.walker
	place(w,leg,.0)
	game.flora.follow(w.cam.global_position)
	game.town.light_near(w.cam.global_position,game.sky.night)
	game.people.reset()
	for i in 34:await RenderingServer.frame_post_draw
	var ms:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var engine:=PackedFloat32Array()
	var calls:=PackedFloat32Array()
	var tris:=PackedFloat32Array()
	var stutter:=0
	var misses:=0
	var long_frames:=[]
	var start:=Time.get_ticks_usec()
	var prev:=start
	for i in frames:
		place(w,leg,(i+1.)/frames)
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var cost:=.001*(now-prev)
		ms.append(cost)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view_rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view_rid))
		engine.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
		calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		tris.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)*1e-6)
		if cost>25.:misses+=1
		if cost>33.333:
			stutter+=1
			long_frames.append([i,snappedf(cost,.1),snappedf(gpu[i],.1),snappedf(cpu[i],.1),snappedf(engine[i],.1),int(calls[i])])
		prev=now
	var elapsed:=.001*(prev-start)
	var stats:=distribution(ms)
	var rate:=frames*1000./elapsed
	var signal_ms:=distribution(gpu)
	var submit:=distribution(cpu)
	print("Cadence %s %4.1f fps frame %.2f / %.2f / %.2f max %.2f GPU %.2f CPU %.2f process %.2f 25ms %d 33ms %d %.0f draws %.2fM" %
			[leg[0],rate,stats[0],stats[1],stats[2],stats[3],signal_ms[0],submit[0],distribution(engine)[0],misses,stutter,distribution(calls)[0],distribution(tris)[0]])
	return {"where":leg[0],"fps":rate,"frames":frames,"times":stats,"gpu":signal_ms,"cpu":submit,"process":distribution(engine),
			"above25":misses,"above33":stutter,"costs":ms,"gpu_ms":gpu,"cpu_ms":cpu,"process_ms":engine,"spikes":long_frames,"draws":calls,"millions":tris}

func run(game:Node)->int:
	game.hud.black.hide()
	game.hud.root.hide()
	game.hud.close()
	game.walker.set_process(false)
	var vp:Viewport=game.get_viewport()
	Engine.max_fps=0
	view_rid=vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view_rid,true)
	var out:={"resolution":[vp.size.x,vp.size.y],"scale":vp.scaling_3d_scale,"quality":game.opt.quality,"legs":[]}
	if OS.has_environment("LN_BENCH_FRAMES"):frames=clampi(OS.get_environment("LN_BENCH_FRAMES").to_int(),40,720)
	print("Run ",vp.size," quality ",game.opt.quality," scale ",vp.scaling_3d_scale," frames per path ",frames)
	var only:=OS.get_environment("LN_BENCH_ROUTES").split(",",false)
	# Several rounds in one launch: the same samples without loading again.
	var rounds:=clampi(OS.get_environment("LN_BENCH_REPEAT").to_int(),1,6)
	for turn in rounds:
		if rounds>1:print("Round ",turn+1)
		for leg in LEGS:
			if not only.is_empty() and not only.has(leg[0]):continue
			var result:=await track(game,leg)
			result.round=turn+1
			out.legs.append(result)
			if game.get_tree().current_scene==null:return 75
		# On request only: the ride down Lenin Avenue, whole or in quarters.
		for part in ["avenue","avenue1","avenue2","avenue3","avenue4"]:
			if not only.has(part):continue
			var ride:Dictionary=await preload("res://tests/avenue_ride.gd").new().run(game,view_rid,part)
			ride.round=turn+1
			out.legs.append(ride)
			print("Cadence ",part," ",ride.frames," frames")
			if game.get_tree().current_scene==null:return 75
	RenderingServer.viewport_set_measure_render_time(view_rid,false)
	if out.legs.is_empty():return 2
	var name:=OS.get_environment("LN_BENCH_NAME").validate_filename()
	if name.is_empty():name="cadence"
	var output:=FileAccess.open("res://build/"+name+".json",FileAccess.WRITE)
	output.store_string(JSON.stringify(out))
	output.close()
	return 0
