extends RefCounted
## Tall herbs of uncut corners: burdock, leafy stems, pale plumes, thistles in
## flower and tufts of tall yellowed grass. Rows of kind, x, z, size from tools/orchard_lanes.py, drawn with the
## shared verge shader in 20 m squares like the tufts of tall_grass.gd.
const U := Vector3.UP

static func plant(b, rows: Array, seed_: int) -> void:
	if rows.is_empty():return
	var t: Node3D=b.t
	if not t.mats.has("tall_grass"):
		var blade := ShaderMaterial.new()
		blade.shader=load("res://game/sh/verge.gdshader")
		t.mats.tall_grass=blade
	var meshes := []
	for kind in 5:meshes.append(t.shape(_herb.bind(t,kind)))
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_
	var squares := {}
	for q: Array in rows:squares.get_or_add(Vector3i(floori(float(q[1])/20.),floori(float(q[2])/20.),int(q[0])),[]).append(q)
	for square: Vector3i in squares:
		var spots: Array=squares[square]
		var many := MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=meshes[square.z]
		many.instance_count=spots.size()
		for i in spots.size():
			var size: float=spots[i][3]
			var lean := Basis(Vector3.RIGHT,rng.randf_range(-.12,.12))*Basis(Vector3.BACK,rng.randf_range(-.12,.12))
			many.set_instance_transform(i,Transform3D(lean*Basis(U,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.88,1.14),size)),t.gy(spots[i][1],spots[i][2])))
		var node := MultiMeshInstance3D.new()
		node.multimesh=many
		node.visibility_range_end=74.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)

static func _herb(t: Node3D, kind: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=7100+kind
	match kind:
		0:
			for i in 9:
				var turn := Basis(U,i*2.4)
				var y := rng.randf_range(.12,.42)
				_broad(t,turn*Vector3(0,.02,.03),turn*Vector3(0,y,.16),turn,rng.randf_range(.38,.56),rng.randf_range(.17,.25),rng.randf_range(-.3,.12),Color("4c6f33").lerp(Color("6f8f48"),rng.randf()))
			_stem(t,Vector3.ZERO,Vector3(.05,.95,.03),.014,Color("70803f"))
			for i in 5:_leaf(t,Vector3(.03,.4+i*.12,.02),Basis(U,i*2.1),.2-.02*i,.07,.1,Color("6a8743"))
		1:
			for s in 4:
				var root := Basis(U,s*1.7)*Vector3(0,0,.12+.05*s)
				var h := rng.randf_range(.85,1.4)
				var top := root+Vector3(rng.randf_range(-.13,.13),h,rng.randf_range(-.13,.13))
				var tint := Color("4b7232").lerp(Color("7f9f4c"),rng.randf())
				_stem(t,root,top,.008,tint.darkened(.12))
				var n := 13
				for i in n:
					var k := (i+1.)/n
					_leaf(t,root.lerp(top,k),Basis(U,i*1.9+s),lerpf(.29,.09,k),lerpf(.078,.027,k),lerpf(-.1,.3,k),tint.lightened(.16*k))
		2:
			for s in 5:
				var root := Basis(U,s*1.3)*Vector3(0,0,.07+.05*s)
				var h := rng.randf_range(1.,1.6)
				var top := root+Vector3(rng.randf_range(-.2,.2),h,rng.randf_range(-.2,.2))
				var tint := Color("6f8b4c").lerp(Color("97a868"),rng.randf())
				_stem(t,root,top,.006,tint.darkened(.1))
				for i in 6:_leaf(t,root.lerp(top,.12+i*.09),Basis(U,i*2.2),.17,.025,.05,tint.darkened(.18))
				# Loose head of thin rising twigs.
				for i in 11:
					var k := .55+.045*i
					_leaf(t,root.lerp(top,k),Basis(U,i*2.4),lerpf(.2,.06,(k-.55)/.5),.014,.7,tint.lightened(.05))
		3:
			for s in 3:
				var root := Basis(U,s*2.1)*Vector3(0,0,.1)
				var top := root+Vector3(rng.randf_range(-.12,.12),rng.randf_range(.9,1.25),rng.randf_range(-.12,.12))
				var tint := Color("5f7f4c")
				_stem(t,root,top,.009,tint)
				for i in 8:_leaf(t,root.lerp(top,(i+1.)/9.),Basis(U,i*2.3),.23-.02*i,.05,.12,tint.lightened(.03*i))
				for i in 3:
					var head := top+Basis(U,i*2.1)*Vector3(0,-.05*i,.075*mini(i,1))
					_stem(t,root.lerp(top,.8),head,.005,tint)
					for k in 5:_leaf(t,head,Basis(U,k*1.257),.05,.022,1.1,Color("b0568f").lightened(.12*(k%2)))

		4:
			for i in 30:
				var turn := Basis(U,i*2.399963)
				var h := rng.randf_range(.42,.92)
				var root := turn*Vector3(0,-.05,rng.randf_range(.02,.34))
				var lean := turn.z*rng.randf_range(.05,.3)
				var side := turn.x*rng.randf_range(.006,.011)
				var tint := Color("a3904f").lerp(Color("cfb272"),rng.randf()) if i%4 else Color("7f9447")
				var middle := root+lean*.35+U*h*.62
				var tip := root+lean+U*h
				t.quad("tall_grass",root-side,root+side,middle+side*.8,middle-side*.8,tint.darkened(.12),Rect2(0,0,1,1))
				t.quad("tall_grass",middle-side*.8,middle+side*.8,tip+side*.2,tip-side*.2,tint,Rect2(0,0,1,1))
				# Loose seed head on every third stalk.
				if i%3==0:t.quad("tall_grass",tip-side*2.2-U*.13,tip+side*2.2-U*.13,tip+side*.6+U*.02,tip-side*.6+U*.02,Color("b98f5a").lerp(Color("cdb07a"),rng.randf()),Rect2(0,0,1,1))

static func _stem(t: Node3D, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	for x: Vector3 in [Vector3.RIGHT,Vector3.BACK]:t.quad("tall_grass",a-x*r,a+x*r,b+x*r*.5,b-x*r*.5,col,Rect2(0,0,1,1))

# Pointed leaf, bent once: root, direction, length, half width, rise.
static func _leaf(t: Node3D, p: Vector3, turn: Basis, long_: float, half: float, rise: float, col: Color) -> void:
	var out := turn*Vector3(0,rise,1.).normalized()
	var side := turn.x*half
	var mid := p+out*long_*.45
	t.quad("tall_grass",p,mid+side,p+out*long_-U*long_*.18,mid-side,col,Rect2(0,0,1,1))

# Burdock leaf: folded along its rib, on a stalk.
static func _broad(t: Node3D, root: Vector3, p: Vector3, turn: Basis, long_: float, half: float, rise: float, col: Color) -> void:
	_stem(t,root,p,.008,col.darkened(.1))
	var out := turn*Vector3(0,rise,1.).normalized()
	var tip := p+out*long_-U*long_*.2
	var mid := p+out*long_*.4
	for s: float in [-1.,1.]:
		var edge := turn.x*half*s+U*half*.35
		t.quad("tall_grass",p,p+out*long_*.08+edge*.75,mid+edge,mid,col.lightened(.05 if s>0. else 0.),Rect2(0,0,1,1))
		t.quad("tall_grass",mid,mid+edge,tip,tip,col.darkened(.0 if s>0. else .05),Rect2(0,0,1,1))
