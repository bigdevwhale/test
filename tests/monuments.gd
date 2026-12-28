extends SceneTree
# Read the cast surfaces in low-angle, overcast and snowy light.
var scene:=Node3D.new()
var camera:=Camera3D.new()
var label:="study"
var rig

func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("prefix="):label=arg.trim_prefix("prefix=")
	go.call_deferred()

func go()->void:
	root.add_child(scene)
	root.msaa_3d=Viewport.MSAA_4X
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-36.,-38.,4.)
	sun.light_energy=2.24
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=12.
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
	var t:=Town.new()
	scene.add_child(t)
	for id in ["metal","lamp","stone","enamel","steel","post","plaster","paint"]:
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=.65
		t.mats[id]=m
	var art:=preload("res://game/streets/park_writer.gd").new(t)
	art.build(Transform3D.IDENTITY)
	await t.flush()
	assert(art.finishes.size()>=14)
	for spec in [["main",Vector3(-2.01,1.654,7.23),2.153,42.],
			["turn",Vector3(3.21,1.634,2.127),2.65,58.],
			["inscription",Vector3(-1.04,1.537,2.6),2.147,48.],
			["shaded",Vector3(-1.916,1.635,4.79),3.29,35.],
			["frost",Vector3(.34,1.45,3.966),2.598,64.]]:
		if spec[0]=="shaded":sun.light_energy=.08
		if spec[0]=="frost":
			sun.light_energy=2.3
			RenderingServer.global_shader_parameter_set("surface_state",Vector4(.0,.833,.67,.0))
		camera.position=spec[1]
		camera.fov=spec[3]
		camera.look_at(Vector3(0.,spec[2],.0))
		for j in 6:await process_frame
		await RenderingServer.frame_post_draw
		var code:=root.get_texture().get_image().save_jpg("res://build/%s_%s.jpg"%[label,spec[0]],.965)
		print(spec[0]," ",code)
	scene.queue_free()
	await process_frame
	quit()
