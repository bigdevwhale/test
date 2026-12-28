class_name Life extends Node3D
## Swifts over the roofs, ducks on the ponds, nodding oil pumpjacks on the hills, dust in the light, fireflies at night.
var dust := GPUParticles3D.new()
var fire := GPUParticles3D.new()
var birds: Array[MultiMeshInstance3D] = []
var waterbirds:=preload("res://game/nature/waterbirds.gd").new()
var t := 0.0
var world: World

func wing() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for v in [[Vector3(0, 0, -0.09), 0.0], [Vector3(s * 0.09, 0, 0.03), 0.3], [Vector3(0, 0, 0.1), 0.0], [Vector3(0, 0, -0.07), 0.1], [Vector3(s * 0.24, 0, 0.10), 1.0], [Vector3(s * 0.05, 0, 0.04), 0.3]]: st.set_color(Color(v[1], 0, 0)); st.add_vertex(v[0])
	for v in [Vector3(-0.03, 0, 0.08), Vector3(0.03, 0, 0.08), Vector3(-0.05, 0, 0.2), Vector3(0.03, 0, 0.08), Vector3(-0.03, 0, 0.08), Vector3(0.05, 0, 0.2)]: st.set_color(Color.BLACK); st.add_vertex(v)
	return st.commit()

func particles(p: GPUParticles3D, n: int, size: float, col: Color, box: Vector3, glow: bool) -> void:
	p.amount = n; p.lifetime = 9.0; p.preprocess = 9.0; p.local_coords = false; p.visibility_aabb = AABB(-box - Vector3.ONE * 4, box * 2 + Vector3.ONE * 8); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.gravity = Vector3(0.02, -0.015, 0.01); m.initial_velocity_min = 0.02; m.initial_velocity_max = 0.14; m.spread = 180; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.35; m.turbulence_noise_scale = 3.0; m.scale_min = 0.5; m.scale_max = 1.3
	var g := Gradient.new(); g.offsets = [0.0, 0.2, 0.8, 1.0]; g.colors = [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]; var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; var s := ShaderMaterial.new(); s.shader = Shader.new()
	s.shader.code = "shader_type spatial; render_mode %s cull_disabled, shadows_disabled, depth_draw_never; uniform vec3 col : source_color; void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]) * mat4(vec4(length(MODEL_MATRIX[0].xyz),0,0,0),vec4(0,length(MODEL_MATRIX[1].xyz),0,0),vec4(0,0,1,0),vec4(0,0,0,1)); } void fragment(){ float a = smoothstep(0.5, 0.0, length(UV - 0.5)); ALBEDO = col; %s ALPHA = smoothstep(.47, 1.65, -VERTEX.z) * a * COLOR.a * %s; ROUGHNESS = 1.0; }" % (["blend_add, unshaded,", "ALBEDO = col * 3.0 * a;", "(0.35 + 0.65 * step(0.4, fract(TIME * 0.35 + COLOR.a * 3.0)))"] if glow else ["", "BACKLIGHT = vec3(1.0);", "0.55"])
	s.set_shader_parameter("col", col); q.material = s; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p)

func build() -> void:
	particles(dust, 153, 0.014, Color(1.0, 0.97, 0.9), Vector3(11, 4, 11), false); particles(fire, 46, 0.045, Color(0.75, 1.0, 0.35), Vector3(16, 1.6, 16), true); fire.emitting = false
	var bm := ShaderMaterial.new(); bm.shader = Shader.new(); bm.shader.code = "shader_type spatial; render_mode cull_disabled; void vertex(){ float f = sin(TIME * (13.0 + INSTANCE_CUSTOM.x * 5.0) + INSTANCE_CUSTOM.x * 40.0) * step(0.25, fract(TIME * 0.23 + INSTANCE_CUSTOM.x)); VERTEX.y += COLOR.r * (0.03 + 0.11 * f); } void fragment(){ ALBEDO = vec3(0.045, 0.04, 0.045); ROUGHNESS = 0.9; }"
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = wing(); m.instance_count = 42; m.custom_aabb = AABB(Vector3(-900, -60, -700), Vector3(2200, 220, 1500))
	for i in 42: m.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = bm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); birds.append(mi)
	waterbirds.build(self,world)

func _process(dt: float) -> void:
	t += dt; var m := birds[0].multimesh
	for i in m.instance_count:
		var g := i / 14; var c: Vector3 = [Vector3(385, 28, 195), Vector3(425, 34, -240), Vector3(700, 6, 10)][g]; var w := 0.33 + 0.05 * (i % 5); var a := t * w + i * 0.71; var f := func(a_: float) -> Vector3: return c + Vector3(cos(a_) * (34 + 9 * sin(a_ * 0.37 + i)), 5.0 * sin(a_ * 0.63 + i * 2.0) + (i % 4) * 1.7, sin(a_ * 1.0) * (22 + 8 * cos(a_ * 0.51 + i * 1.3)))
		var p: Vector3 = f.call(a); var d: Vector3 = (f.call(a + 0.03) - p).normalized(); m.set_instance_transform(i, Transform3D(Basis.looking_at(d, Vector3.UP).rotated(d, sin(a * 1.7) * 0.5).scaled_local(Vector3.ONE * 1.25), p))
	waterbirds.update(dt)
	Landmarks.animate(t)

func follow(p:Vector3,night:float,wood:float,climate)->void:
	waterbirds.eye=Vector2(p.x,p.z)
	var fine:bool=climate.air.y<.08 and climate.air.z<.02 and climate.air.w<.31
	waterbirds.frozen=climate.ground.z
	waterbirds.autumn=climate.months.z
	for flock in birds:flock.visible=climate.months.w<.29 and climate.air.y<.51
	dust.position=p+Vector3(0,2,0)
	fire.position=Vector3(p.x,world.ground(p.x,p.z)+1.3,p.z)
	dust.emitting=night<.5 and fine and climate.months.w<.29
	fire.emitting=night>.75 and wood>.2 and fine and climate.months.y>.43
	dust.visible=fine and climate.months.w<.4
	fire.visible=fine and climate.months.y>.34
