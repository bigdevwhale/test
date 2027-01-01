extends RefCounted
## Assemble the temporary furnishings in local coordinates and merge the
## fixed parts by finish. All dynamic parts retain their own pivots.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const BLACK:=Color("171a19")
const RUBBER:=Color("29282a")
const FRAME:=Color("35504e")
const INK:=Color("14272b")
const BRASS:=Color("c3934e")
const COPPER:=Color("804729")
const TIN:=Color("c3beb0")
const ZINC:=Color("696b67")
const OAK:=Color("f7ce96")
const PINE:=Color("fff1cf")
const CEDAR:=Color("d89e74")
const VARNISH:=Color("bd7441")
const ROPE:=Color("c2ab81")
const RED:=Color("a83d2d")
const LIGHT:=Color("ffc87a")
const LENS:=Color("eae8cf")
var frame:=Transform3D.IDENTITY
var finishes:={}
var batches:={}
var tube:={}
var rings:={}
var plank:=BoxMesh.new()
var sphere:=SphereMesh.new()

func _init()->void:
	sphere.radial_segments=12
	sphere.rings=6

func coat(c:Color)->StandardMaterial3D:
	if finishes.has(c):return finishes[c]
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=.76
	if c in [OAK,PINE,CEDAR,VARNISH]:
		m.albedo_texture=preload("res://tex/rough_wood_d.jpg")
		m.uv1_scale=Vector3(.69,.083,1.)
		m.normal_enabled=true
		m.normal_texture=preload("res://tex/rough_wood_n.jpg")
		m.normal_scale=.46
	elif c in [BRASS,COPPER,TIN,ZINC]:
		m.metallic=.59
		m.roughness=.345
	elif c in [LENS,LIGHT]:
		m.emission_enabled=true
		m.emission=c
		m.roughness=.213
	elif c in [FRAME,BLACK,INK]:
		m.roughness=.49
		m.metallic=.128
	finishes[c]=m
	return m

func shape(item:PrimitiveMesh,f:Transform3D,c:Color)->void:
	# Reuse primitive geometry on the GPU. Reading the same mesh back
	# for each length of cable stalls the scene transition.
	if not batches.has(item):batches[item]={}
	if not batches[item].has(c):batches[item][c]=[]
	batches[item][c].append(frame*f)

func box(pos:Vector3,w:float,h:float,d:float,c:Color,axes:=Basis.IDENTITY)->void:
	shape(plank,Transform3D(axes.scaled_local(Vector3(w,h,d)),pos),c)

func ball(pos:Vector3,w:float,h:float,d:float,c:Color)->void:
	shape(sphere,Transform3D(Basis.from_scale(Vector3(w,h,d)),pos),c)

func rod(p:Vector3,q:Vector3,radius:float,c:Color,n:=9)->void:
	if not tube.has(n):
		var cylinder:=CylinderMesh.new()
		cylinder.radial_segments=n
		cylinder.rings=1
		tube[n]=cylinder
	var axes:=Basis(Quaternion(U,p.direction_to(q)))
	var size:=Vector3(radius*2.,p.distance_to(q)*.5,radius*2.)
	shape(tube[n],Transform3D(axes.scaled_local(size),(p+q)*.5),c)

func circle(p:Vector3,axis:Vector3,r:float,gauge:float,c:Color)->void:
	var pair:=Vector2(r,gauge)
	if not rings.has(pair):
		var mesh:=TorusMesh.new()
		mesh.inner_radius=r-gauge
		mesh.outer_radius=r+gauge
		mesh.rings=28
		mesh.ring_segments=6
		rings[pair]=mesh
	shape(rings[pair],Transform3D(Basis(Quaternion(U,axis)),p),c)

func rope(p:Vector3,q:Vector3,sag:float,r:float,c:Color,divisions:=12)->void:
	var prev:=p
	for i in range(1,divisions+1):
		var t:=float(i)/divisions
		var point:=p.lerp(q,t)-U*4.*sag*t*(1.-t)
		rod(prev,point,r,c,6)
		prev=point

func finish(parent:Node3D)->void:
	for mesh:PrimitiveMesh in batches:
		for c:Color in batches[mesh]:
			var places:Array=batches[mesh][c]
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=mesh
			mm.instance_count=places.size()
			for i in places.size():mm.set_instance_transform(i,places[i])
			var obj:=MultiMeshInstance3D.new()
			obj.multimesh=mm
			obj.material_override=coat(c)
			if c in [LIGHT,LENS]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(obj)
	batches.clear()
	frame=Transform3D.IDENTITY
