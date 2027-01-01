class_name Life extends Node3D
## Swifts, ducks, pumpjacks, flower visitors and particles of the summer air.
var garden:=preload("res://game/nature/garden_flight.gd").new()
var options:Dictionary={}
var outing:Node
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

func build() -> void:
	var game:=get_parent()
	var flora=game.get("flora")
	var prefs=game.get("opt")
	if prefs is Dictionary:options=prefs
	outing=game.get("outing")
	garden.build(self,world,game.get("town"),flora.trunks if flora else {})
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
	garden.update(dt)
	waterbirds.update(dt)
	Landmarks.animate(t)

func follow(p:Vector3,night:float,wood:float,climate)->void:
	waterbirds.eye=Vector2(p.x,p.z)
	waterbirds.frozen=climate.ground.z
	waterbirds.autumn=climate.months.z
	for flock in birds:flock.visible=climate.months.w<.29 and climate.air.y<.51
	var riding:bool=outing!=null and outing.get("mode") in ["car","bus"]
	garden.follow(p,night,wood,climate,int(options.get("quality",1)),riding)
