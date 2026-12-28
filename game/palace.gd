extends RefCounted
## Palace of Marriage on the esplanade between the oil monument and Lower Lake.
const WALL := Color("e1dcd0")
const TRIM := Color("f6f3eb")
const BASE := Color("afa9a0")
const GLASS := Color("38515d")
const SLATE := Color("454c56")

static func build(t: Town, w: World) -> void:
	var p := t.gy(478, 109)
	var facing := (Vector3(444, 0, 136) - Vector3(p.x, 0, p.z)).normalized()
	var root := Transform3D(Basis(Vector3.UP.cross(facing), Vector3.UP, facing), p)
	t.wallmat("window_glass", "white_plaster_02", 4.0, 0.252, 0.0, 0.16, 0.42, 0.015)
	var marble := t.plain(TRIM)
	var rail_spindles := []
	var columns := []
	var urns := []
	t.box("stone", root.translated_local(Vector3.DOWN * 0.9), Vector3(25.2, 1.94, 25.2), BASE)
	t.add_deck(root, 25.2, 25.2, p.y + 1.04)
	var footprint := PackedVector2Array()
	for xz in [Vector3(-11.5, 0, -11.5), Vector3(11.5, 0, -11.5), Vector3(11.5, 0, 11.5), Vector3(-11.5, 0, 11.5)]:
		footprint.append(Town.v2(root * xz))
	t.block(footprint)
	# Two floors with a rusticated base and projecting cornices.
	t.box("plaster", root.translated_local(Vector3.UP * 1.02), Vector3(23, 9.84, 23), WALL)
	for y in [1.08, 5.19, 5.46, 10.36, 10.68, 10.89]:
		var size := 23.88 if y > 10.5 else 23.48
		t.box("paint", root.translated_local(Vector3.UP * y), Vector3(size, 0.20, size), TRIM, true)
	var angle := -root.basis.get_euler().y
	t.hip([p.x, p.z, 22.8, 22.8, angle], p.y + 11.05, SLATE)
	for i in 4:
		var side := root * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
		var front := side.translated_local(Vector3.BACK * 11.5)
		for j in range(-3, 4):
			var x := j * 3.13
			opening(t, front.translated_local(Vector3(x, 6.12, 0.0)), 1.74, 3.08, false)
			if i == 0 and j == 0:
				opening(t, front.translated_local(Vector3(0, 1.04, 0.0)), 2.45, 3.72, true)
			else:
				opening(t, front.translated_local(Vector3(x, 1.82, 0.0)), 1.57, 2.75, false)
		for sign_: float in [-1, 1]:
			for x in [7.82, 10.94]:
				t.box("paint", front.translated_local(Vector3(sign_ * x, 1.11, 0.09)), Vector3(0.56, 9.42, 0.23), TRIM)
			for j in 9:
				t.box("stone", front.translated_local(Vector3(sign_ * 10.93, 1.32 + j * 0.428, 0.16)), Vector3(1.0, 0.405, 0.24), WALL)
		balustrade(t, front.translated_local(Vector3(0, 11.08, 0.04)), 22.95, rail_spindles, urns)
		if i != 0:
			balustrade(t, front.translated_local(Vector3(0, 1.04, 0.9)), 24.62, rail_spindles, urns)
			continue
		# Broad stairs down to the interlocking rings, with a portico above the landing.
		t.box("stone", front.translated_local(Vector3(0, -0.5, 2.35)), Vector3(14.7, 1.54, 4.64), BASE)
		t.add_deck(front.translated_local(Vector3(0, 0, 2.35)), 14.7, 4.64, p.y + 1.04)
		for j in 6:
			var step_ := front.translated_local(Vector3(0, -0.17, 4.87 + j * 0.39))
			var height := 1.06 - j * 0.15
			t.box("stone", step_, Vector3(13.8, height, 0.395), Color("c4bcb0"))
			t.add_deck(step_, 13.8, 0.395, p.y + height - 0.17)
		for sign_: float in [-1, 1]:
			balustrade(t, front.translated_local(Vector3(sign_ * 9.81, 1.04, 0.9)), 4.94, rail_spindles, urns)
			var flank := front * t.at_(sign_ * 7.12, 1.04, 2.8, Vector3(0, PI * 0.5, 0))
			balustrade(t, flank, 3.6, rail_spindles, urns)
			for j in 6:
				var edge := front.translated_local(Vector3(sign_ * 7.12, -0.1, 4.86 + j * 0.39))
				t.box("stone", edge, Vector3(0.52, 1.77 - j * 0.15, 0.395), TRIM)
			for x in [2.28, 4.12, 6.17]:
				var base := front.translated_local(Vector3(x * sign_, 1.04, 3.47))
				columns.append(base)
				t.box("stone", base, Vector3(1.0, 0.62, 1), TRIM)
				t.box("paint", base.translated_local(Vector3.UP * 9.01), Vector3(1.05, 0.29, 1.05), TRIM, true)
		t.box("plaster", front.translated_local(Vector3(0, 9.99, 2.1)), Vector3(13.82, 1.18, 4.3), WALL, true)
		for y in [10.26, 11.05, 11.24]:
			t.box("paint", front.translated_local(Vector3(0, y, 2.1)), Vector3(14.16, 0.17, 4.62), TRIM, true)
		for j in 31:
			t.box("paint", front.translated_local(Vector3((j - 15) * 0.44, 10.88, 4.27)), Vector3(0.18, 0.22, 0.17), TRIM, true)
		balustrade(t, front.translated_local(Vector3(0, 11.41, 4.17)), 13.4, rail_spindles, urns)
		var sign_text := TextMesh.new()
		sign_text.text = "ДВОРЕЦ БРАКОСОЧЕТАНИЙ"
		sign_text.font = load("res://tex/Literata.ttf")
		sign_text.font_size = 82
		sign_text.pixel_size = 0.0065
		sign_text.depth = 0.045
		t.put(sign_text, front.translated_local(Vector3(0, 10.65, 4.29)), Landmarks.metal_mat(Color("85642d"), 0.59, 0.42))
	# Reuse lathed mouldings all round the parapet.
	t.many(lathe([[0, 0.102], [0.09, 0.102], [0.12, 0.068], [0.29, 0.103], [0.38, 0.097], [0.54, 0.053], [0.62, 0.053], [0.64, 0.091], [0.73, 0.091]], 9, marble), rail_spindles, [], 245)
	t.many(lathe([[0, 0.16], [0.10, 0.16], [0.18, 0.095], [0.32, 0.25], [0.51, 0.29], [0.64, 0.20], [0.69, 0.25], [0.77, 0.12], [0.9, 0.0]], 14, marble), urns, [], 310)
	t.many(lathe([[0.61, 0.52], [0.74, 0.52], [0.83, 0.41], [0.92, 0.44], [1.01, 0.39], [8.14, 0.31], [8.19, 0.37], [8.35, 0.34], [8.9, 0.53], [9.07, 0.55]], 28, marble), columns, [], 800)
	rings(t, w, root)
	fountain(t)

static func opening(t: Town, x: Transform3D, width: float, height: float, door: bool) -> void:
	t.box("paint", x, Vector3(width + 0.28, height + 0.1, 0.17), TRIM)
	t.box("window_glass", x.translated_local(Vector3(0, 0.08, 0.09)), Vector3(width, height - 0.08, 0.045), GLASS)
	t.box("stone", x.translated_local(Vector3(0, -0.08, 0.10)), Vector3(width + 0.51, 0.16, 0.39), TRIM, true)
	t.box("paint", x.translated_local(Vector3(0, height + 0.1, 0.1)), Vector3(width + 0.55, 0.18, 0.42), TRIM, true)
	var frame := Color("6c5034") if door else TRIM
	for j in 3:
		t.box("paint", x.translated_local(Vector3((j - 1) * width * 0.5, 0.03, 0.14)), Vector3(0.074, height, 0.08), frame)
	for h in [0.68, 0.97]:
		t.box("paint", x.translated_local(Vector3(0, height * h, 0.14)), Vector3(width, 0.065, 0.08), frame)
	if door:
		for side in [-0.12, 0.12]:
			t.box("paint", x.translated_local(Vector3(side, 0.84, 0.21)), Vector3(0.034, 0.64, 0.056), Color("e4b85e"))

static func balustrade(t: Town, x: Transform3D, length_: float, bars: Array, urns: Array) -> void:
	for y in [0, 0.84]:
		t.box("paint", x.translated_local(Vector3.UP * y), Vector3(length_, 0.14, 0.33), TRIM, true)
	var sections := maxi(1, roundi(length_ / 3.65))
	var span := length_ / sections
	var count := roundi(span / 0.32)
	for i in sections + 1:
		var post := x.translated_local(Vector3(i * span - length_ * 0.5, 0, 0))
		t.box("paint", post, Vector3(0.44, 1.04, 0.44), WALL)
		t.box("paint", post.translated_local(Vector3.UP), Vector3(0.53, 0.14, 0.53), TRIM)
		if i % 2 == 0: urns.append(post.translated_local(Vector3.UP * 1.14))
		if i == sections: continue
		for j in range(1, count):
			bars.append(post.translated_local(Vector3(span * j / count, 0.13, 0)))

static func lathe(profile: Array, sides: int, mat: Material) -> ArrayMesh:
	var b := Flora.Buf.new()
	for i in profile.size():
		var pair: Array = profile[i]
		var prev := Vector2(profile[maxi(0, i - 1)][0], profile[maxi(0, i - 1)][1])
		var next := Vector2(profile[mini(profile.size() - 1, i + 1)][0], profile[mini(profile.size() - 1, i + 1)][1])
		var tangent := (next - prev).normalized()
		for j in sides + 1:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			var k := b.v.size()
			b.v.append(d * float(pair[1]) + Vector3.UP * float(pair[0]))
			b.n.append(d * tangent.x - Vector3.UP * tangent.y)
			b.u.append(Vector2(float(j) / sides, pair[0]))
			b.c.append(Color.WHITE)
			if i > 0 and j > 0:
				b.i.append_array([k - sides - 2, k - sides - 1, k, k - sides - 2, k, k - 1])
	var mesh := ArrayMesh.new()
	b.add(mesh, mat)
	return mesh

static func rings(t: Town, w: World, root: Transform3D) -> void:
	var pos := root * Vector3(0, 0, 22.76)
	pos.y = w.ground(pos.x, pos.z)
	var x := Transform3D(root.basis, pos)
	var granite := t.plain(Color("393438"), "concrete_wall_006")
	t.put(t.cyl(1.75, 1.64, 0.34, 36), x.translated_local(Vector3.UP * 0.1), granite)
	t.put(t.cyl(1.25, 1.05, 0.8, 36), x.translated_local(Vector3.UP * 0.62), granite)
	var gold := Landmarks.metal_mat(Color("edba54"), 0.93, 0.195)
	for side: float in [-1, 1]:
		var ring := TorusMesh.new()
		ring.outer_radius = 1.28
		ring.inner_radius = 1.05
		ring.rings = 64
		t.put(ring, x * t.at_(side * 0.72, 2.13, 0, Vector3(PI / 2 - side * 0.46, side * 0.15, 0)), gold)
	t.rail(Town.v2(x * Vector3(-1.35, 0, 0)), Town.v2(x * Vector3(1.35, 0, 0)))
	t.lamp_pos.append(pos + Vector3.UP * 2.9)

static func fountain(t: Town) -> void:
	var p := t.gy(444.0, 136.0)
	var marble := t.plain(Color("d1c5ae"), "concrete_wall_006", 0.37)
	var granite := t.plain(Color("6a6765"), "concrete_wall_006", 0.48)
	var pool := Landmarks.metal_mat(Color("377e81"), 0.24, 0.13)
	pool.normal_enabled = true
	pool.normal_texture = t.world.tex.noise_n
	pool.normal_scale = 0.22
	pool.uv1_scale = Vector3.ONE * 3
	t.put(t.cyl(5.83, 5.83, 0.48, 64), Transform3D(Basis(), p + Vector3.UP * 0.18), granite)
	t.put(t.cyl(5.55, 5.55, 0.10, 64), Transform3D(Basis(), p + Vector3.UP * 0.46), pool)
	t.put(t.cyl(0.86, 0.64, 1.24, 36), Transform3D(Basis(), p + Vector3.UP * 0.61), marble)
	var rim := TorusMesh.new()
	rim.inner_radius = 5.41
	rim.outer_radius = 5.93
	rim.rings = 80
	t.put(rim, Transform3D(Basis(), p + Vector3.UP * 0.48), marble)
	Landmarks.add_spray(t, p + Vector3.UP * 1.22, 4.2, 1.84, 0.25)
	var poly := PackedVector2Array()
	for k in 36: poly.append(Town.v2(p) + Vector2.from_angle(TAU * k / 36) * 5.86)
	t.block(poly)
