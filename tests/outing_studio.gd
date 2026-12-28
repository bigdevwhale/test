extends SceneTree
# Fast fixture for inspecting the rider in bright side light, including the
# underside, tyre contact, steering limits and the moving pedal linkage.
var scene:=Node3D.new()
var camera:=Camera3D.new()
var label:="cycle1"
var rig

func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("prefix="):label=arg.trim_prefix("prefix=")
	go.call_deferred()

func go()->void:
	root.add_child(scene)
	root.msaa_3d=Viewport.MSAA_4X
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-39.,-147.,4.)
	sun.light_energy=2.24
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=7.
	sun.shadow_normal_bias=.34
	sun.shadow_bias=.015
	scene.add_child(sun)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.921
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.92
	env.ssao_enabled=true
	root.world_3d.environment=env
	var model:=MeshInstance3D.new()
	var base:=PlaneMesh.new()
	base.size=Vector2(45,45)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("929083")
	mat.roughness=.914
	base.material=mat
	model.mesh=base
	scene.add_child(model)
	scene.add_child(camera)
	camera.near=.042
	camera.fov=66
	camera.make_current()
	rig=preload("res://game/leisure/bicycle.gd").new()
	scene.add_child(rig)
	rig.build()
	print("Bicycle ",rig.triangles," triangles")
	for i in 121:
		var cycle:=i*TAU/120.
		rig.pose(cos(cycle)*.51,cycle*2.7,cycle,false)
		for j in 2:
			var pedal:Vector3=rig.wheel_crank.transform*Vector3((2.*j-1.)*.14,(2.*j-1.)*.17,.0)
			var shoe:Vector3=rig.shoes[j].position
			if (shoe-pedal-Vector3(.0,.069,.032)).length()>.007:quit(1);return
			var knee:Vector3=rig.legs[j][0].transform*Vector3.UP
			if knee.distance_to(rig.legs[j][1].position)>.001:quit(1);return
			if shoe.y<.102:quit(1);return
	for spec in [["side",Vector3(3.12,.96,.04),.0,.0],["three",Vector3(1.76,1.58,-1.86),.275,.8],
			["saddle",Vector3(0,1.493,.126),0.,1.02],["handle",Vector3(0,1.493,.126),.0,2.127],
			["turn",Vector3(0,1.493,.126),.39,2.71],["gaze",Vector3(.014,1.493,.126),-.33,4.24]]:
		rig.pose(spec[2],spec[3]*2.7,spec[3],false)
		camera.position=spec[1]
		if spec[0] in ["three","side"]:
			camera.fov=36.
			camera.look_at(Vector3(0,.64,0))
		else:
			camera.fov=68.
			camera.rotation=Vector3(-.171 if spec[0]=="saddle" else -1.13 if spec[0]=="gaze" else -.66,.0,.0)
		for j in 5:await process_frame
		await RenderingServer.frame_post_draw
		var code:=root.get_texture().get_image().save_jpg("res://build/%s_%s.jpg"%[label,spec[0]],.965)
		print(spec[0]," ",code)
	scene.queue_free()
	await process_frame
	quit(0)
