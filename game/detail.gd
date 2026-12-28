extends RefCounted
## Indexed, smooth tubes and surfaces of revolution in the same static tiles as
## the buildings. A rail with 30 bends costs a single part of an existing draw.
var t: Town
var range_end: int

func _init(town: Town, distance := 180) -> void:
	t = town
	range_end = distance

func batch(mat: String, p: Vector3) -> Town.Batch:
	var key := "%s|%d|%d|%d" % [mat, floori(p.x / 100), floori(p.z / 100), range_end]
	var b: Town.Batch = t.parts.get(key)
	if b == null:
		b = Town.Batch.new()
		t.parts[key] = b
	return b

# Form rings in a plane normal to the axis. The first and last vertex coincide
# at the texture seam. Connect successive rings with clockwise triangles.
static func circle(b: Town.Batch, p: Vector3, basis: Basis, r: float, slope: Vector2, uv_y: float, col: Color, n: int, link: bool) -> void:
	var start := b.v.size()
	for i in n + 1:
		var theta := TAU * float(i) / n
		var d := basis.x * cos(theta) - basis.z * sin(theta)
		var tangent := -basis.x * sin(theta) - basis.z * cos(theta)
		b.v.append(p + r * d)
		b.n.append((d * slope.y - basis.y * slope.x).normalized())
		b.u.append(Vector2(r * theta, uv_y))
		b.c.append(col)
		b.t.append_array([tangent.x, tangent.y, tangent.z, 1.0])
		if link and i < n:
			var j := start + i
			var k := j - n - 1
			b.i.append_array([k, j + 1, k + 1, k, j, j + 1])

static func frame(axis: Vector3) -> Basis:
	var x := (Vector3.BACK if absf(axis.z) < 0.9 else Vector3.RIGHT).cross(axis).normalized()
	return Basis(x, axis, x.cross(axis))

func rod(a: Vector3, b: Vector3, radius: float, col: Color, mat := "enamel", n := 9, top := -1.0, caps := true) -> void:
	if t.restoring:return
	var axis := a.direction_to(b)
	if axis.is_zero_approx(): return
	var f := frame(axis)
	var q := batch(mat, a)
	if top < 0: top = radius
	var v := Vector2(top - radius, a.distance_to(b))
	circle(q, a, f, radius, v, 0, col, n, false)
	circle(q, b, f, top, v, v.y, col, n, true)
	if caps:
		for side in 2:
			var o := q.v.size()
			circle(q, b if side else a, f, top if side else radius, Vector2(-1 if side else 1, 0), 0, col, n, false)
			# The rim uses a cylindrical unwrap. Give each flat end its own
			# planar mapping so sand, pavers and metal do not form radial streaks.
			var center := b if side else a
			for i in range(o,o+n+1):
				var point := q.v[i]-center
				q.u[i]=Vector2(point.dot(f.x),point.dot(f.z))
				q.t[i*4]=f.x.x
				q.t[i*4+1]=f.x.y
				q.t[i*4+2]=f.x.z
			for i in range(1, n - 1):
				if side: q.i.append_array([o, o + i + 1, o + i])
				else: q.i.append_array([o, o + i, o + i + 1])

func pipe(points: PackedVector3Array, radius: float, col: Color, mat := "enamel", sides := 8) -> void:
	if t.restoring or points.size() < 2: return
	var q := batch(mat, points[0])
	var f := frame(points[0].direction_to(points[1]))
	var length_ := 0.0
	for i in points.size():
		var axis := points[maxi(i - 1, 0)].direction_to(points[mini(i + 1, points.size() - 1)])
		var z := f.x.cross(axis).normalized()
		f = frame(axis) if z.is_zero_approx() else Basis(axis.cross(z), axis, z)
		if i: length_ += points[i - 1].distance_to(points[i])
		circle(q, points[i], f, radius, Vector2(0, 1), length_, col, sides, i > 0)

func ring(center: Vector3, axis: Vector3, radius: float, wire: float, col: Color, mat := "enamel", n := 24, sides := 8) -> void:
	if t.restoring:return
	var f := frame(axis.normalized())
	var path := PackedVector3Array()
	for i in n + 1:
		var a := i * TAU / n
		path.append(center + radius * (f.x * cos(a) + f.z * sin(a)))
	pipe(path, wire, col, mat, sides)

func lathe(tr: Transform3D, profile: PackedVector2Array, col: Color, mat := "enamel", n := 28) -> void:
	if t.restoring:return
	var q := batch(mat, tr.origin)
	var length_ := 0.0
	for i in profile.size():
		var a := profile[maxi(i - 1, 0)]
		var b := profile[mini(i + 1, profile.size() - 1)]
		var v := profile[i]
		if i: length_ += a.distance_to(v)
		circle(q, tr * (Vector3.UP * v.y), tr.basis, v.x, b - a, length_, col, n, i > 0)

func ball(center: Vector3, size: Vector3, col: Color, mat := "enamel", n := 12, basis := Basis.IDENTITY) -> void:
	if t.restoring:return
	var profile := PackedVector2Array()
	var steps := maxi(5, n / 2)
	for i in steps + 1:
		var a := PI * (float(i) / steps - 0.5)
		profile.append(Vector2(size.x * cos(a), size.y * sin(a)))
	var b := basis
	b.z *= size.z / size.x
	lathe(Transform3D(b, center), profile, col, mat, n)

func rect(tr: Transform3D, w: float, d: float) -> void:
	var poly := PackedVector2Array()
	for v in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		poly.append(Town.v2(tr * Vector3(w * v.x * 0.5, 0, d * v.y * 0.5)))
	t.block(poly)

func obstacle(center: Vector3, radius: float, n := 16) -> void:
	var p := PackedVector2Array()
	for i in n: p.append(Town.v2(center) + Vector2.from_angle(i * TAU / n) * radius)
	t.block(p)

# Sample a continuous broken profile instead of assigning a different
# normal and rock colour to each quad. The top ring is a sawn, level face.
func monolith(f:Transform3D,levels:Array,col:Color,depth:float,salt:int,front_z:=INF,face_slope:=.0) -> void:
	if not t.mats.has("rawstone"):
		var granite:=ShaderMaterial.new()
		granite.shader=preload("res://game/sh/rawstone.gdshader")
		granite.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
		granite.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		granite.set_shader_parameter("grain",preload("res://tex/gravel_floor_02_n.jpg"))
		t.mats.rawstone=granite
	if t.restoring:return
	var noise:=FastNoiseLite.new()
	noise.seed=salt
	noise.frequency=1.86
	noise.fractal_octaves=5
	noise.fractal_gain=.425
	var n:=127
	var rows:=79
	var data:=batch("rawstone",f.origin)
	var first:=data.v.size()
	var top_y:float=levels[-1][0]
	var index:=0
	var normal_data:=PackedVector3Array()
	var cap:=f*Vector3(levels[-1][2],top_y,0)
	for v in rows+1:
		var y:=lerpf(levels[0][0],top_y,float(v)/rows)
		while index+2<levels.size() and y>levels[index+1][0]:index+=1
		var m:=inverse_lerp(levels[index][0],levels[index+1][0],y)
		var r:=lerpf(levels[index][1],levels[index+1][1],m)
		var dx:=lerpf(levels[index][2],levels[index+1][2],m)
		for j in n:
			var a:=TAU*j/n
			var x:=cos(a)
			var z:=sin(a)
			# Irregular facets with a bias to flatter sides like dressed sandstone.
			var mul:=1./pow(pow(absf(x),2.749)+pow(absf(z),2.749),1./2.749)
			var q:=Vector3(x*r,y,z*r)
			var layers:=noise.get_noise_3dv(Vector3(x*.681,y*.51,z*.681))
			var rough:=noise.get_noise_3dv(q*3.153)
			var crest:=noise.get_noise_3dv(q*7.051)
			var cut:=.044*maxf(0.,1.-absf(y+.692*x-.263*z-1.324)/.075)
			var relief:float=(.118*layers+.058*rough+.027*crest-cut)*smoothstep(.0,.45,r)
			var rr:float=mul*r*(.942+.047*sin(5.*a+.208*y))+relief
			var up:=y+(.062*layers+.031*rough)*smoothstep(.0,.137,top_y-y)
			var bevel:=front_z-face_slope*up
			var tone:=col.darkened(.076+.046*layers+.059*rough)
			if face_slope>0.:
				# Keep the tiny tablet bed flat, preserve the uncut rough perimeter.
				var edge:=maxf(absf(dx+x*rr+.022)-.296,absf(up-.712)-.174)
				var amount:=smoothstep(.0,.121,edge)
				bevel+=amount*(.127*layers+.097*rough+.048*crest-.083*maxf(0.,edge)-.05)
				tone=col.darkened(.147+.223*rough+.14*crest+.149*layers+.31*(1.-smoothstep(.0,.47,y)))
				tone.a=.73
			var point:=f*Vector3(dx+x*rr,up,minf(z*depth*rr,bevel))
			data.v.append(point)
			data.u.append(Vector2(a*r,y))
			data.c.append(tone)
			normal_data.append(f.basis*Vector3(x,0,z))
			if v>0:
				var p:=first+v*n+j
				var next:=first+v*n+(j+1)%n
				data.i.append_array([p-n,next-n,p,p,next-n,next])
	for v in rows+1:
		for j in n:
			var a:=first+v*n
			var dy:=data.v[mini(a+n,first+rows*n)+j]-data.v[maxi(a-n,first)+j]
			var across:=data.v[a+(j+1)%n]-data.v[a+(j+n-1)%n]
			var normal:=dy.cross(across).normalized().lerp(normal_data[v*n+j],.173).normalized()
			var tangent:=normal.cross(Vector3.UP).normalized()
			data.n.append(normal)
			data.t.append_array([tangent.x,tangent.y,tangent.z,1.])
			if v==rows:
				var here:=data.v[a+j]
				var next:=data.v[a+(j+1)%n]
				t.quad("rawstone",next,here,cap,cap,col,Rect2(0,0,.053,.773))
