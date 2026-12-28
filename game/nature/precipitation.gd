extends Node3D
## World-locked precipitation. The two bands overlap, so the visible veil of
## rain does not stop at the edge of a small box around the player.
var materials:Array[ShaderMaterial]=[]
var batches:Array[MultiMesh]=[]
var travel:=Vector2.ZERO
var quality:=1
var film:=MeshInstance3D.new()
var crowns:=MultiMeshInstance3D.new()
var splash:=ShaderMaterial.new()

func build(world:World)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=3419
	for i in 2:
		var drops:=MultiMesh.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		drops.mesh=quad
		drops.transform_format=MultiMesh.TRANSFORM_3D
		drops.use_custom_data=true
		drops.instance_count=11746 if i==0 else 13225
		drops.custom_aabb=AABB(Vector3(-33,-23,-33),Vector3(66,46,66))
		for j in drops.instance_count:
			drops.set_instance_transform(j,Transform3D.IDENTITY)
			drops.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		var m:=ShaderMaterial.new()
		m.shader=preload("res://game/sh/precipitation.gdshader")
		world.feed(m)
		m.set_shader_parameter("span",27. if i==0 else 61.)
		m.set_shader_parameter("far_band",float(i))
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=drops
		batch.material_override=m
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		materials.append(m)
		batches.append(drops)
	# One instance per square of the large rain layer. In high detail a
	# second, denser layer of smaller events runs on a different clock.
	var grid:=MultiMesh.new()
	grid.mesh=QuadMesh.new()
	grid.transform_format=MultiMesh.TRANSFORM_3D
	grid.instance_count=41*41+47*47
	grid.custom_aabb=AABB(Vector3(-12,-19,-12),Vector3(24,38,24))
	for i in grid.instance_count:grid.set_instance_transform(i,Transform3D.IDENTITY)
	crowns.multimesh=grid
	splash.shader=preload("res://game/sh/splash.gdshader")
	world.feed(splash)
	splash.render_priority=-42
	crowns.material_override=splash
	crowns.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowns)
	var screen:=QuadMesh.new()
	screen.size=Vector2(2,2)
	film.mesh=screen
	film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	film.extra_cull_margin=170.
	film.ignore_occlusion_culling=true
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/wet.gdshader")
	mat.render_priority=-75
	world.feed(mat)
	film.material_override=mat
	world.add_child(film)
	film.hide()
	visible=false

func detail(level:int)->void:
	quality=level
	if not crowns.multimesh:return
	crowns.multimesh.visible_instance_count=41*41 if level==0 else 41*41+47*47
	for drops in batches:
		drops.visible_instance_count=int(drops.instance_count*[.483,.762,1.][quality])

func follow(p:Vector3,climate,sky:Sky3D,dt:float,town:Town)->void:
	position=p
	film.position=p
	film.visible=quality>0 and climate.ground.x>.184 and climate.ground.y<.183
	visible=maxf(climate.air.y,climate.air.z)>.011
	if not visible:return
	var w:float=climate.ground.w
	travel+=Vector2(3.166,1.23)*w*dt
	var distance_:=8.
	if sky.night>.061:
		for light in town.lights:
			if light.visible:distance_=minf(distance_,light.global_position.distance_to(p))
	var lamp:=sky.night*(1.-smoothstep(1.5,8.,distance_))
	crowns.visible=climate.air.y>.021 and climate.ground.y<.183
	splash.set_shader_parameter("near_lamp",lamp)
	for m in materials:
		m.set_shader_parameter("drift",travel)
		m.set_shader_parameter("sheltering",1. if town.wheel.embarked>=0 else .0)
		m.set_shader_parameter("sunlight",sky.sun.transform.basis.z)
		m.set_shader_parameter("near_lamp",lamp)
