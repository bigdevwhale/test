extends RefCounted
## Uncut tufts along fences and posts, in 20 m squares, drawn with the shared
## verge shader. The points come from Street.tufts() in tools/private_street.py.
const U := Vector3.UP

static func plant(b, points: Array, seed_: int, tall := 1.) -> void:
	var t: Node3D=b.t
	# Instances are not part of the static cache and are planted on every start.
	if points.is_empty():return
	if not t.mats.has("tall_grass"):
		var blade := ShaderMaterial.new()
		blade.shader = load("res://game/sh/verge.gdshader")
		t.mats.tall_grass = blade
	var mesh: ArrayMesh = t.shape(_tuft.bind(t))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var squares := {}
	for i in range(0,points.size(),2):
		var p: Vector3 = t.gy(points[i],points[i+1])
		squares.get_or_add(Vector2i(floori(p.x/20.),floori(p.z/20.)),[]).append(p)
	for square: Vector2i in squares:
		var spots: Array = squares[square]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = spots.size()
		for i in spots.size():
			var size := rng.randf_range(.7,1.35)*lerpf(1.,tall,.45)
			many.set_instance_transform(i,Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.8,1.25)*tall/lerpf(1.,tall,.45),size)),spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.visibility_range_end = 74.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)

static func _tuft(t: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60319
	for i in 26:
		var f := Transform3D(Basis(U,i*2.399963),Vector3.ZERO)
		var h := rng.randf_range(.24,.52)
		var root := f*Vector3(0,-.05,rng.randf_range(.01,.3))
		var lean := f.basis.z*rng.randf_range(.04,.22)
		var side := f.basis.x*rng.randf_range(.004,.009)
		var tint := Color("5f7d35").lerp(Color("8fa04f"),rng.randf())
		var middle := root+lean*.35+U*h*.62
		var tip := root+lean+U*h
		t.quad("tall_grass",root-side,root+side,middle+side*.8,middle-side*.8,tint,Rect2(0,0,1,1))
		t.quad("tall_grass",middle-side*.8,middle+side*.8,tip+side*.15,tip-side*.15,tint,Rect2(0,0,1,1))
