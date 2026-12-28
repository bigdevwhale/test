extends RefCounted
## Compare the cost of the same view at a fixed solar angle. Result lines
## report medians after the pipeline and the shadow splits are warm.
const VIEWS:=[
	["grove",79.82,-319.26,176.,-5.7],
	["town",18.23,66.08,6.89,6.],
	["lake",355.11,-170.21,-256.36,-.94]]
var camera:Camera3D
var vp:Viewport
var count:=16

func snapshot(key:String,n:int) -> void:
	for i in 9:await RenderingServer.frame_post_draw
	var frames:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var last:=Time.get_ticks_usec()
	var rid:=vp.get_viewport_rid()
	for i in n:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		frames.append(.001*(now-last))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		last=now
	frames.sort()
	gpu.sort()
	cpu.sort()
	var half:=n/2
	print("%s %5.2f ms  gpu %5.2f cpu %5.2f  p90 %5.2f  %d calls %4.1fM tris" % [key,frames[half],gpu[half],cpu[half],frames[n*9/10],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)*1e-6])

func run(game:Node)->int:
	game.hud.black.hide()
	game.hud.root.hide()
	game.hud.close()
	game.walker.set_process(false)
	game.sky.climate.configure(1,2,true)
	game.sky.set_hour(15.496,true)
	camera=game.walker.cam
	vp=game.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	print("Lens ",vp.size," quality ",game.opt.quality, " MSAA ",vp.msaa_3d)
	var full:=OS.has_environment("LN_BENCH_FULL")
	var tests:=VIEWS.duplicate()
	if full:tests.append(["fir",286.7,289.1,81.,13.])
	for view in tests:
		if view[0]=="fir":
			game.sky.climate.configure(3,1,true)
			game.sky.set_hour(14.4,true)
		game.walker.put(view[1],view[2],deg_to_rad(view[3]),deg_to_rad(view[4]))
		game.flora.follow(camera.global_position)
		game.town.light_near(camera.global_position,game.sky.night)
		for j in 17:await RenderingServer.frame_post_draw
		game.set_process(false)
		var label:String=view[0]+"/"
		await snapshot(label+"current",count)
		if not full:
			game.set_process(true)
			continue
		if view[0]=="fir":
			var branches:=[]
			for branch in game.flora.conifers.nodes:
				if branch.visible:
					branches.append(branch)
					branch.hide()
			await snapshot(label+"noSprays",count)
			for branch in branches:branch.show()
		var base_fog:bool=game.sky.env.volumetric_fog_enabled
		game.sky.env.volumetric_fog_enabled=false
		await snapshot(label+"noFog",count)
		game.sky.env.volumetric_fog_enabled=base_fog
		game.world.hide()
		await snapshot(label+"noLand",count)
		game.world.show()
		var things:=[]
		for group in game.town.get_children():
			if group is GeometryInstance3D and group.visible and group.visibility_range_end>0. and group.visibility_range_end<190.:
				things.append(group)
				group.hide()
		await snapshot(label+"noFixtures",count)
		for group in things:group.show()
		var prior_taa:=vp.use_taa
		vp.use_taa=false
		var orig:=vp.msaa_3d
		vp.msaa_3d=Viewport.MSAA_2X
		await snapshot(label+"2xaa",count)
		vp.msaa_3d=Viewport.MSAA_DISABLED
		await snapshot(label+"noaa",count)
		vp.msaa_3d=orig
		vp.use_taa=prior_taa
		game.sky.env.ssil_enabled=false
		await snapshot(label+"withoutIL",count)
		game.sky.env.ssao_enabled=false
		await snapshot(label+"withoutAO",count)
		game.sky.env.ssil_enabled=true
		game.sky.env.ssao_enabled=true
		game.sky.sun.shadow_enabled=false
		await snapshot(label+"withoutShadows",count)
		game.sky.sun.shadow_enabled=true
		for i in 2:
			var hidden:=[]
			if i==0:
				for trees in game.flora.crown_shade.nearby:
					if trees.visible:
						hidden.append(trees)
						trees.hide()
			else:game.flora.crown_shade.proxy.hide()
			await snapshot(label+"noTreeShadow"+str(i),count)
			if i==0:
				for trees in hidden:trees.show()
			else:game.flora.crown_shade.proxy.show()
		var horizon:=[]
		for group in game.flora.get_children():
			if group is MultiMeshInstance3D and group.visibility_range_end>3000.:
				group.hide()
				horizon.append(group)
		await snapshot(label+"noFar",count)
		for group in horizon:group.show()
		for i in 2:
			var live:=[]
			for trees in game.flora.mm:
				if trees[i].visible:
					live.append(trees[i])
					trees[i].hide()
			await snapshot(label+"noTrees"+str(i),count)
			for trees in live:trees.show()
		game.flora.hide()
		await snapshot(label+"withoutFlora",count)
		game.flora.show()
		var groups:=game.get_tree().get_nodes_in_group("carpet")
		var used:=[]
		for group in groups:
			if group.visible:
				used.append(group)
				group.visible=false
		await snapshot(label+"withoutLawn",count)
		for group in used:group.visible=true
		game.town.hide()
		await snapshot(label+"withoutTown",count)
		game.town.show()
		var near:float=game.flora.r0
		var mid:float=game.flora.r1
		game.flora.ranges(35.,132.)
		game.flora.follow(camera.global_position)
		await snapshot(label+"trees35",count)
		game.flora.ranges(near,mid)
		game.flora.follow(camera.global_position)
		await snapshot(label+"repeat",count)
		game.set_process(true)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),false)
	return 0
