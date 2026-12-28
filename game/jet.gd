extends RefCounted
## An individual jet of water with a ballistic arc and widening fine spray.
static func add(t: Town, origin: Vector3, end: Vector3, height: float, color: Color, pulse := false, width := .18, n := 600, form := 0) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/sh/jet.gdshader")
	m.set_shader_parameter("travel", end-origin)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("color",color)
	m.set_shader_parameter("dynamic",pulse)
	m.set_shader_parameter("phase", origin.z+origin.x)
	m.set_shader_parameter("spread",width)
	if form>0:m.set_shader_parameter("form",form)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(origin.x*453+origin.z*131)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3.ZERO,Vector3.ZERO).expand(end-origin).grow(height+.75)
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),float(i)/n,rng.randf(),rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.position=origin
	mi.multimesh=mm
	mi.material_override=m
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end=205
	t.add_child(mi)
