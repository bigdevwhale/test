extends RefCounted
## Prospect Lenina. The flowerbeds, walking paths and monument share one axis.
const FORWARD := Vector2(0.682, -0.731)
const SIDE := Vector2(0.731, 0.682)
const BRONZE := Color("553629")
const GRANITE := Color("433738")
const CURB := Color("c2baab")

static func frieze(t: Town, p: Vector3) -> void:
	var main := load("res://tex/relief.png") as Texture2D
	var stories := load("res://tex/relief_stories.png") as Texture2D
	for i in 4:
		var texture := main if i == 0 else stories
		var m := ShaderMaterial.new()
		m.shader = load("res://game/sh/bronze.gdshader")
		m.set_shader_parameter("relief", texture)
		m.set_shader_parameter("texel", Vector2.ONE / texture.get_size())
		if i > 0:
			m.set_shader_parameter("panel_uv", Vector2((i - 1) / 3.0, 1.0 / 3.0))
		t.mats["bronze%d" % i] = m

	# The outward-facing panels curve continuously around the 18 m diameter ring.
	var up := Vector3.UP
	var low := p + up * 2.26
	var high := p + up * 4.93
	var arc := TAU / 8.0
	var first := atan2(-FORWARD.y, -FORWARD.x) - arc * 0.5
	const SLICES := 16
	for panel in 8:
		var a := first + panel * arc
		var dir := Vector3(cos(a), 0, sin(a))
		var frame := Transform3D(Basis(up.cross(dir), up, dir), p + dir * 8.18)
		t.box("stone", frame.translated_local(Vector3(0, 0.30, 0)), Vector3(1.15, 2.04, 1.35), GRANITE)
		t.box("stone", frame.translated_local(Vector3(0, 0.32, 0)), Vector3(1.36, 0.18, 1.54), GRANITE.lightened(0.12))
		t.box("paint", frame.translated_local(Vector3(0, 2.25, 0.82)), Vector3(0.07, 2.7, 0.06), BRONZE)
		t.block(PackedVector2Array([Town.v2(frame * Vector3(-0.61, 0, -0.7)), Town.v2(frame * Vector3(0.61, 0, -0.7)),
			Town.v2(frame * Vector3(0.61, 0, 0.7)), Town.v2(frame * Vector3(-0.61, 0, 0.7))]))
		for j in SLICES:
			var a0 := a + arc * j / SLICES
			var a1 := a + arc * (j + 1) / SLICES
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var uv := Rect2(1.0 - (j + 1.0) / SLICES, 0, 1.0 / SLICES, 1)
			t.quad("bronze%d" % (panel % 4), low + d1 * 9, low + d0 * 9, high + d0 * 9, high + d1 * 9, Color.WHITE, uv)
			t.quad("paint", low + d0 * 7.45, low + d1 * 7.45, high + d1 * 7.45, high + d0 * 7.45, BRONZE, Rect2(0, 0, 0.38, 2.67))
			var normal := (d0 + d1).normalized()
			var tr := Transform3D(Basis(up.cross(normal), up, normal), p + normal * 8.25)
			for y in [2.18, 4.93]:
				t.box("paint", tr.translated_local(Vector3(0, y, 0)), Vector3(0.452, 0.085, 1.72), BRONZE, true)
			if j == 4 or j == 12:
				t.box("paint", tr.translated_local(Vector3(0, 4.85, 0.94)), Vector3(0.34, 0.14, 0.34), Color("302929"), true)

static func blossoms() -> ArrayMesh:
	# Bending crossed planes with normals that follow the crown of the plant.
	var b := Flora.Buf.new()
	for i in 3:
		var right := Vector3.RIGHT.rotated(Vector3.UP, PI * i / 3)
		var lean := right.cross(Vector3.UP) * (0.13 if i % 2 else -0.12)
		for j in 3:
			var h := j / 2.0
			var base := b.v.size()
			for k in 2:
				var side := right * (k - 0.5)
				b.v.append(side + Vector3.UP * h + lean * h * h)
				b.n.append((side + Vector3.UP * (0.26 + 0.61 * h)).normalized())
				b.u.append(Vector2(k, 1.0 - h))
				b.c.append(Color.WHITE)
			if j > 0:
				b.i.append_array([base - 2, base - 1, base, base - 1, base + 1, base])
	var m := ShaderMaterial.new()
	m.shader = load("res://game/sh/parterre.gdshader")
	m.set_shader_parameter("flowers", load("res://tex/parterre.png"))
	var mesh := ArrayMesh.new()
	b.add(mesh, m)
	return mesh

static func fence_bed(t: Town, frame: Transform3D, x: float, z: float) -> void:
	var land:=PackedVector2Array()
	for corner:Vector2 in [Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)]:
		land.append(Town.v2(frame*Vector3(corner.x,0.,corner.y)))
	t.block(land)

static func gardens(t: Town, w: World, center: Vector2) -> void:
	var forward := FORWARD.normalized()
	var side := SIDE.normalized()
	var axis := Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(-forward.x, 0, -forward.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1975
	var flowers := []
	var colors := []
	var plant := func(p: Vector3, red: bool) -> void:
		var size := rng.randf_range(0.42, 0.58)
		var sy := size * rng.randf_range(0.97, 1.24) if red else size * rng.randf_range(0.72, 0.94)
		var spin := Basis(Vector3.UP, rng.randf() * TAU)
		flowers.append(Transform3D(spin.scaled_local(Vector3(size, sy, size)), p))
		colors.append(Color(0.0 if red else 1.0, rng.randf(), rng.randf()))

	for i in 7:
		var c := center - forward * (36.0 + i * 24.0)
		var front := c + forward * 8.8
		var back := c - forward * 8.8
		var slope := (w.ground(back.x, back.y) - w.ground(front.x, front.y)) / 17.6
		var root := Transform3D(axis.rotated(axis.x, -atan(slope)), t.gy(c.x, c.y))
		fence_bed(t,root,1.75,8.8)
		t.box("stone", root.translated_local(Vector3(0, -0.36, 0)), Vector3(3.50, 0.49, 17.6), CURB)
		t.box("stone", root.translated_local(Vector3(0, 0.13, 0)), Vector3(3.22, 0.045, 17.34), Color("39291f"))
		for j in 58:
			for k in 11:
				var x := (k - 5) * 0.28 + rng.randf_range(-0.077, 0.077)
				var z := (j - 28.5) * 0.293 + rng.randf_range(-0.085, 0.085)
				var red := absf(x) + 0.44 * cos(z * 1.45) < 0.86
				plant.call(root * Vector3(x, 0.123, z), red)

	# Stepped, sandstone-capped borders, interrupted at the cross paths.
	for sign_: float in [-1, 1]:
		for i in 14:
			var d := 30.0 + i * 13.0
			if i in [3, 8, 12]:
				var foot := center - forward * (d + 4) + side * (13.5 * sign_)
				for step_ in 4:
					var v := foot + side * (step_ * 0.43 * sign_)
					var tr := Transform3D(axis, Vector3(v.x, w.ground(foot.x, foot.y) - 0.28, v.y))
					var h := 0.40 + step_ * 0.13
					t.box("stone", tr, Vector3(0.46, h, 3.2), CURB)
					t.add_deck(tr, 0.46, 3.2, tr.origin.y + h)
				continue
			var v := center - forward * (d + 6.5) + side * (13.6 * sign_)
			var tr := Transform3D(axis, t.gy(v.x, v.y))
			t.box("stone", tr.translated_local(Vector3(0, -0.5, 0)), Vector3(0.52, 0.93, 12.98), Color("968377"))
			t.box("stone", tr.translated_local(Vector3(0, 0.43, 0)), Vector3(0.64, 0.08, 12.98), CURB)
			t.add_deck(tr, 0.64, 12.98, tr.origin.y + 0.51)
	for p: Vector2 in [Vector2(432, 162), Vector2(456, 124), Vector2(614, 409)]:
		var tr := Transform3D(Basis(), t.gy(p.x, p.y))
		fence_bed(t,tr,1.7,1.7)
		t.box("stone", tr.translated_local(Vector3(0, -0.35, 0)), Vector3(3.4, 0.48, 3.4), CURB)
		t.box("stone", tr.translated_local(Vector3(0, 0.13, 0)), Vector3(3.14, 0.05, 3.14), Color("39291f"))
		for j in 10:
			for k in 10:
				var s := Vector3((k - 4.5) * 0.3, 0.15, (j - 4.5) * 0.3)
				plant.call(tr * s, s.length() < 1.22)
	t.many(blossoms(), flowers, colors, 255.0)
