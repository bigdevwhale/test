extends RefCounted
## Local -Z follows the head, +Y the back. Dimensions below are millimetres.
## Each wing is a fan hinged at the thorax. Its second colour component
## measures distance from the hinge to the scalloped outline.
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var coords:=PackedVector2Array()
var parts:=PackedColorArray()
var faces:=PackedInt32Array()

func point(p:Vector3,n:Vector3,uv:Vector2,part:float,across:=0.)->void:
	points.append(p*.001)
	normals.append(n)
	coords.append(uv)
	parts.append(Color(part,across,0.))

func rib(a:Vector3,b:Vector3,start:float,end:float,part:float,sides:=5)->void:
	var offset:=points.size()
	var axis:=a.direction_to(b)
	var radial:=axis.cross(Vector3.UP).normalized()
	if radial.is_zero_approx():radial=Vector3.RIGHT
	var slope:=(start-end)/a.distance_to(b)
	for j in sides:
		var r:=radial.rotated(axis,TAU*j/sides)
		var n:=(r+axis*slope).normalized()
		for p:Vector3 in [a+r*start,b+r*end]:
			point(p,n,Vector2(p.x,p.z),part)
		var i:=offset+2*j
		var k:=offset+2*((j+1)%sides)
		faces.append_array([i,k,i+1,i+1,k,k+1])

func spindle(center:Vector3,rings:Array,part:float,sides:=8)->void:
	for j in range(1,rings.size()):
		var a:Vector2=rings[j-1]
		var b:Vector2=rings[j]
		rib(center+Vector3.BACK*a.x,center+Vector3.BACK*b.x,a.y,b.y,part,sides)

func wing(side:float,hinge:Vector3,edge:Array,hind:bool)->void:
	var start:=points.size()
	var code:=.86 if hind else .62
	hinge.x*=side
	point(hinge,Vector3.UP,Vector2(absf(hinge.x),hinge.z),code)
	for j in edge.size():
		var p:Vector2=edge[j]
		point(Vector3(side*p.x,hinge.y,p.y),Vector3.UP,p,code,1.)
		if j>0:faces.append_array([start,start+j,start+j+1])

func limbs(s:float,skimmer:bool)->void:
	for j in 3:
		var along:=-5.+2.*j
		var root:=Vector3(s*1.3,-1.2,along)
		var knee:=root+Vector3(s*(3.3+j*.45),-.9,1.9*j-1.6)
		var tip:=knee+Vector3(s*1.46,-3.6,j*2.-2.)
		if skimmer:tip.z-=3.9
		rib(root,knee,.38,.27,.32,3)
		rib(knee,tip,.27,.17,.32,3)
		rib(tip,tip+Vector3(s*.82,-.3,1.7*j-2.),.19,.08,.32,3)

func butterfly()->ArrayMesh:
	spindle(Vector3.ZERO,[Vector2(-12.2,0),Vector2(-11.1,1.88),Vector2(-9.7,2.1),
		Vector2(-8.1,1.53),Vector2(-5.3,2.55),Vector2(-1.7,2.32),Vector2(.6,1.77),
		Vector2(4.,2.),Vector2(9.8,1.47),Vector2(13.7,.32),Vector2(14.,0)],.12)
	for s:float in [-1.,1.]:
		spindle(Vector3(1.42*s,.38,-10.07),[Vector2(-1.36,0),Vector2(-.81,.94),
			Vector2(.42,.91),Vector2(1.14,0)],.2,6)
		# Two jointed feelers with the club at the very tip.
		var a:=Vector3(s*.82,.9,-11.)
		var b:=Vector3(s*3.3,3.8,-16.8)
		var c:=Vector3(s*7.9,5.3,-23.)
		rib(a,b,.205,.135,.42,4)
		rib(b,c,.135,.154,.42,4)
		rib(c,c+Vector3(s*1.15,.17,-1.6),.2,.43,.98,5)
		limbs(s,false)
		wing(s,Vector3(1.58,.22,-.62),[
			Vector2(17.,-3.4),Vector2(26.,-2.7),Vector2(32.,1.8),
			Vector2(32.4,6.8),Vector2(31.,9.2),Vector2(31.3,10.6),Vector2(30.,13.4),
			Vector2(28.1,14.4),Vector2(27.5,17.1),Vector2(25.3,19.),Vector2(23.2,19.5),
			Vector2(21.3,22.9),Vector2(18.9,23.7),Vector2(16.2,23.2),Vector2(14.1,25.),
			Vector2(11.9,25.2),Vector2(9.7,23.9),Vector2(6.6,23.2),Vector2(4.5,19.7),
			Vector2(3.1,14.3),Vector2(2.4,6.5)],true)
		wing(s,Vector3(1.43,.88,-4.43),[
			Vector2(5.,-7.9),Vector2(13.,-14.9),Vector2(19.,-19.2),Vector2(26.,-23.3),
			Vector2(33.8,-26.6),Vector2(38.1,-27.6),Vector2(40.9,-27.3),Vector2(42.4,-25.5),
			Vector2(42.7,-23.),Vector2(42.1,-19.8),Vector2(41.8,-17.1),Vector2(40.1,-14.5),
			Vector2(40.3,-12.),Vector2(38.5,-8.7),Vector2(38.,-5.8),Vector2(35.9,-3.3),
			Vector2(35.2,-.4),Vector2(32.4,1.9),Vector2(29.2,4.2),Vector2(25.3,5.8),
			Vector2(19.2,6.),Vector2(13.6,4.7),Vector2(8.7,2.4),Vector2(3.8,-.4)],false)
	return finish(preload("res://game/sh/butterfly.gdshader"))

func dragonfly()->ArrayMesh:
	spindle(Vector3.ZERO,[Vector2(-14.,0),Vector2(-12.,2.1),Vector2(-9.1,1.85),
		Vector2(-7.3,2.93),Vector2(-1.8,3.05),Vector2(1.6,1.62),Vector2(7.5,1.24),
		Vector2(23.,1.21),Vector2(35.,1.64),Vector2(39.,.62),Vector2(40.2,0)],.12)
	for s:float in [-1.,1.]:
		spindle(Vector3(s*1.93,1.,-11.52),[Vector2(-2.39,0),Vector2(-2.,1.73),
			Vector2(-.3,2.25),Vector2(1.51,1.94),Vector2(2.14,0)],.2,8)
		limbs(s,true)
		wing(s,Vector3(1.45,1.6,-5.7),[Vector2(14.2,-10.8),Vector2(29.,-14.),
			Vector2(39.2,-14.6),Vector2(44.,-13.),Vector2(45.2,-11.3),Vector2(44.,-9.2),
			Vector2(39.,-7.4),Vector2(27.,-5.8),Vector2(12.,-4.9),Vector2(6.,-5.)],false)
		wing(s,Vector3(1.52,1.33,-2.),[Vector2(11.,-2.91),Vector2(24.,-.81),
			Vector2(38.4,3.4),Vector2(43.,6.),Vector2(43.6,7.8),Vector2(41.8,9.3),
			Vector2(36.,10.1),Vector2(17.,7.53),Vector2(9.1,6.33),Vector2(5.,4.7)],true)
	return finish(preload("res://game/sh/dragonfly.gdshader"))

func finish(shader:Shader)->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=coords
	a[Mesh.ARRAY_COLOR]=parts
	a[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mesh.surface_set_material(0,mat)
	mesh.custom_aabb=AABB(Vector3(-.052,-.05,-.05),Vector3(.104,.1,.1))
	return mesh
