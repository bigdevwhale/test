class_name Landmarks extends RefCounted
## Iconic landmarks of Leninogorsk: Oil Monument & Alleya Neftyanikov, ZAGS esplanade, Ponds embankment,
## piers, amphitheater & fountains, Park Mekhebbet, Holy Trinity Cathedral, Ikhlas Mosque, Eternal Flame,
## Ballerinas fountain, DK & statues, Black Rotunda, K-75/K-48/K-29 Ski Jumps, 196m TV Tower, and Oil Pumpjacks.

static var pump_beams: Array[Node3D] = []
static var pump_rods: Array[Node3D] = []

static func sph(r: float, h: float, seg := 24, rings := 12) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = h; s.radial_segments = seg; s.rings = rings; return s

static func metal_mat(col: Color, met := 0.8, rough := 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = met; m.roughness = rough; return m

static func add_spray(t: Town, pos: Vector3, h: float, r_top: float, r_base := 0.16) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/sh/fountain.gdshader")
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("width", r_top * 1.86)
	m.set_shader_parameter("nozzle", r_base)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 103.0)
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.mesh = QuadMesh.new()
	drops.instance_count = 6000 if h < 6.0 else 11000
	var extent := 3.0 * r_top + 1.0
	drops.custom_aabb = AABB(Vector3(-extent, -0.5, -extent), Vector3(extent * 2.0, h + 1.0, extent * 2.0))
	for i in drops.instance_count:
		drops.set_instance_transform(i, Transform3D.IDENTITY)
		drops.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = drops
	mi.material_override = m
	mi.position = pos
	mi.visibility_range_end = 450.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)

# ------------------------------------------------------------------ 1. Oil Monument (33 m steel + 18 m bronze ring) & Alleya Neftyanikov
static func oil_monument_and_alley(t: Town, w: World) -> void:
	var cx := 394.1; var cz := 198.1; var p := t.gy(cx, cz)
	# Stepped granite circular base under the steel fountain
	var dark_gr := t.plain(Color(0.32, 0.29, 0.28), "concrete_wall_006", 0.35)
	var mid_gr := t.plain(Color(0.54, 0.50, 0.47), "concrete_wall_006", 0.35)
	t.put(t.cyl(10.2, 10.6, 0.42, 48), Transform3D(Basis(), p + Vector3.UP * 0.16), mid_gr)
	t.put(t.cyl(4.8, 5.3, 0.75, 40), Transform3D(Basis(), p + Vector3.UP * 0.52), dark_gr)
	t.put(t.cyl(2.8, 3.2, 0.85, 32), Transform3D(Basis(), p + Vector3.UP * 1.15), dark_gr)
	t.add_disc(p + Vector3.UP * 0.37, 10.6)
	t.add_disc(p + Vector3.UP * 0.895, 5.3)
	var poly_col := PackedVector2Array()
	for k in 16: var a := TAU * k / 16; poly_col.append(Vector2(cx + cos(a) * 3.1, cz + sin(a) * 3.1))
	t.block(poly_col)

	# 33-metre fluted brushed stainless-steel oil fountain with emerald night uplighting (docs/photos/1.jpg & 2.jpg)
	var steel := ShaderMaterial.new(); steel.shader = Shader.new()
	steel.shader.code = "shader_type spatial; global uniform float night; varying float loc_y; void vertex(){ loc_y = COLOR.b * 33.0; } void fragment(){ float rib = 0.88 + 0.12 * sin(UV.x * 62.83); ALBEDO = vec3(0.79, 0.82, 0.85) * rib; METALLIC = 0.84; ROUGHNESS = 0.24; SPECULAR = 0.7; float g = exp(-max(loc_y - 1.5, 0.0) * 0.14) * smoothstep(0.0, 2.0, loc_y); EMISSION = vec3(0.10, 0.68, 0.10) * g * night * 1.75; }"
	var buf := Flora.Buf.new()
	# 5 asymmetric plumes made of 3 closely-packed vertical fluted steel ribs each (15 ribs total, stepped tops up to 33 m)
	var plumes := [
		[2.32, 33.0, 4.4],
		[3.57, 30.2, 5.3],
		[4.83, 29.5, 5.4],
		[6.09, 29.9, 5.2],
		[1.06, 30.9, 5.5],
	]
	for pl in plumes:
		var base_a: float = pl[0]; var top_h: float = pl[1]; var flare: float = pl[2]
		for sub: int in [-1, 0, 1]:
			var a: float = base_a + sub * 0.045
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var h_rib := top_h - absf(sub) * 0.85
			var pts := []; var rad := []; var col := []; var sw := []
			for i in 17:
				var u := i / 16.0
				var bend := pow(maxf(u - 0.42, 0.0) / 0.58, 2.35)
				var pos: Vector3 = p + dir * (0.98 + flare * bend) + side * (sub * (0.42 + 0.12 * bend)) + Vector3.UP * (1.2 + (h_rib - 1.2) * u)
				pts.append(pos)
				rad.append(0.405 + 0.09 * bend)
				col.append(Color(1.0, 1.0, clampf(u * h_rib / 33.0, 0.0, 1.0)))
				sw.append(0.0)
			Flora.tube(buf, pts, rad, 8, col, 3.0, sw)
			var end := buf.v.size() - 9
			for j in range(1, 7):
				buf.i.append_array([end, end + j, end + j + 1])
	var fm := ArrayMesh.new(); buf.add(fm, steel)
	var fmi := MeshInstance3D.new(); fmi.mesh = fm; t.add_child(fmi)

	const Boulevard = preload("res://game/boulevard.gd")
	Boulevard.frieze(t, p)
	Boulevard.gardens(t, w, Vector2(cx, cz))

# ------------------------------------------------------------------ 2. ZAGS Wedding Palace & Fountain Esplanade
static func zags_esplanade(t: Town, w: World) -> void:
	preload("res://game/palace.gd").build(t, w)

# ------------------------------------------------------------------ 3. Cascade of Ponds Embankment, Piers, Amphitheater & Pergolas
static func ponds_embankment(t: Town, w: World) -> void:
	var y_low := float(w.d.water[0].y)
	var y_up := float(w.d.water[1].y)
	preload("res://game/lakeside.gd").new(t,620).tower(y_low)

	await t.stage(52.,"Пирсы и набережная")
	preload("res://game/banks.gd").new(t,514).build()
	await t.stage(54.,"Зона отдыха у воды")
	preload("res://game/promenade.gd").new(t,650).build(y_low,y_up)

# Civic memorials and public gardens
static func civic_memorials(t: Town, _w: World) -> void:
	preload("res://game/memorial.gd").new(t,440).build()
	await t.stage(60.,"Площадь Ленина")
	preload("res://game/swan.gd").new(t,350).build()
	preload("res://game/square.gd").new(t,490).build()
	await t.stage(62.,"Центральная аллея")
	preload("res://game/avenue.gd").new(t,235).build()

# ------------------------------------------------------------------ 8. 196m TV Tower & Animated Tatneft Oil Pumpjacks (качалки)
static func tv_tower_and_pumpjacks(t: Town, w: World) -> void:
	pump_beams.clear(); pump_rods.clear()
	# 196-metre red-and-white TV mast on the SW hill (-3138, 3761)
	var f := FileAccess.get_file_as_bytes("res://data/far.bin").to_float32_array()
	var fi := clampi(int(round((-3138.0 + 13000.0) / 100.0)), 0, 260)
	var fj := clampi(int(round((3761.0 + 13000.0) / 100.0)), 0, 260)
	var tv_y := f[fj * 261 + fi] - 42.0
	var tv_p := Vector3(-3138.0, tv_y, 3761.0)
	var red_m := StandardMaterial3D.new(); red_m.albedo_color = Color(0.84, 0.16, 0.12); red_m.roughness = 0.6
	var wh_m := StandardMaterial3D.new(); wh_m.albedo_color = Color(0.95, 0.95, 0.94); wh_m.roughness = 0.6
	var beacon := ShaderMaterial.new(); beacon.shader = Shader.new()
	beacon.shader.code = "shader_type spatial; render_mode unshaded; global uniform float night; void fragment(){ float blink = 0.55 + 0.45 * sin(TIME * 2.6); ALBEDO = vec3(1.0, 0.12, 0.08) * (0.6 + 3.8 * night * blink); }"
	for seg in 14:
		var u0 := seg / 14.0; var u1 := (seg + 1.0) / 14.0
		var h0 := u0 * 196.0; var h1 := u1 * 196.0
		var r0 := lerpf(9.5, 0.6, pow(u0, 0.65)); var r1 := lerpf(9.5, 0.6, pow(u1, 0.65))
		var cm := t.cyl(r0, r1, h1 - h0, 8)
		t.put(cm, Transform3D(Basis(), tv_p + Vector3.UP * ((h0 + h1) * 0.5)), red_m if seg % 2 == 0 else wh_m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seg in [5, 9, 13]:
			t.put(sph(1.8, 3.6, 8, 6), Transform3D(Basis(), tv_p + Vector3.UP * h1), beacon).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Oil pumpjacks (станки-качалки «Татнефть»): memorial pumpjack near Oil Museum + active pumpjacks on surrounding hills/edges
	var green_tn := metal_mat(Color(0.08, 0.48, 0.28), 0.45, 0.40)
	var yel_tn := metal_mat(Color(0.92, 0.72, 0.12), 0.40, 0.42)
	var blk_tn := metal_mat(Color(0.14, 0.15, 0.16), 0.60, 0.45)
	var spots_pj := [
		[-920.0, -560.0, 1.1, 1.25, false],
		[-830.0, -820.0, 0.7, 1.3, false],
		[980.0, -880.0, -0.5, 1.3, false],
		[1180.0, -940.0, 0.2, 1.3, false],
		[-960.0, 310.0, -0.4, 1.2, false],
	]
	for pj in spots_pj:
		var px: float = pj[0]; var pz: float = pj[1]; var pa: float = pj[2]; var sc: float = pj[3]; var mem: bool = pj[4]
		var py := w.ground(px, pz)
		var root := Node3D.new(); root.transform = Transform3D(Basis(Vector3.UP, pa).scaled(Vector3.ONE * sc), Vector3(px, py + (0.65 if mem else 0.0), pz))
		t.add_child(root)
		if mem:
			t.box("stone", Transform3D(Basis(Vector3.UP, pa), Vector3(px, py - 0.35, pz)), Vector3(3.6, 1.0, 7.6), Color(0.45, 0.43, 0.41))
			t.rail(Vector2(px - 1.5, pz - 3.2), Vector2(px + 1.5, pz + 3.2))
		# Base skid, Samson A-frame post, gearbox & wellhead
		var add_p := func(parent: Node3D, m: Mesh, tr: Transform3D, mat: Material) -> void:
			var mi := MeshInstance3D.new(); mi.mesh = m; mi.transform = tr; mi.material_override = mat; parent.add_child(mi)
		add_p.call(root, t.bx(Vector3(1.5, 0.25, 5.8)), Transform3D(Basis(), Vector3(0, 0.12, 0)), blk_tn)
		add_p.call(root, t.bx(Vector3(1.1, 1.25, 1.4)), Transform3D(Basis(), Vector3(0, 0.75, -1.8)), green_tn)
		for sgn in [-1.0, 1.0]:
			add_p.call(root, t.bx(Vector3(0.16, 3.85, 0.18)), t.at_(sgn * 0.45, 1.95, 0.0, Vector3(0.12, 0, -sgn * 0.11)), green_tn)
			add_p.call(root, t.bx(Vector3(0.14, 3.85, 0.16)), t.at_(sgn * 0.45, 1.95, -0.55, Vector3(-0.14, 0, -sgn * 0.11)), green_tn)
		add_p.call(root, t.cyl(0.16, 0.20, 1.1, 12), Transform3D(Basis(), Vector3(0, 0.55, 2.35)), yel_tn)
		# Pivoting walking beam + horsehead ("голова лошади") + counterweight
		var pivot := Node3D.new(); pivot.position = Vector3(0, 3.75, -0.25); root.add_child(pivot)
		add_p.call(pivot, t.bx(Vector3(0.32, 0.38, 4.9)), Transform3D(Basis(), Vector3(0, 0.15, 0.15)), yel_tn)
		add_p.call(pivot, t.cyl(0.95, 0.95, 0.42, 14), Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(0, 0.15, 2.55)), yel_tn) # curved horsehead
		add_p.call(pivot, t.bx(Vector3(0.85, 0.95, 1.15)), Transform3D(Basis(), Vector3(0, -0.35, -2.15)), red_m) # counterweight
		var rod := Node3D.new(); rod.position = Vector3(0, 1.8, 2.35); root.add_child(rod)
		add_p.call(rod, t.cyl(0.035, 0.035, 2.8, 8), Transform3D(Basis(), Vector3.ZERO), blk_tn)
		if not mem:
			pump_beams.append(pivot); pump_rods.append(rod)

static func animate(time_s: float) -> void:
	for i in pump_beams.size():
		if not is_instance_valid(pump_beams[i]): continue
		var ph := time_s * 1.45 + i * 1.1
		var ang := sin(ph) * 0.26
		pump_beams[i].rotation.x = ang
		pump_rods[i].position.y = 1.85 - sin(ph) * 0.65

static func build(t: Town, w: World) -> void:
	await t.stage(47.,"Монумент нефти")
	oil_monument_and_alley(t,w)
	await t.stage(49.,"Эспланада")
	zags_esplanade(t,w)
	await t.stage(51.,"Каскад прудов")
	await ponds_embankment(t,w)
	await t.stage(56.,"Парк Мэхэббэт")
	preload("res://game/mekhebbet.gd").new(t,337).build()
	preload("res://game/temples.gd").new(t,1750).build()
	preload("res://game/timepiece.gd").new(t,494).build()
	await t.stage(58.,"Аллея Героев")
	await civic_memorials(t,w)
	await t.stage(64.,"Лыжные трамплины")
	preload("res://game/jumps.gd").new(t,900).build()
	tv_tower_and_pumpjacks(t, w)
