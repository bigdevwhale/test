extends RefCounted
## Indexed mesh for the removable decorations. UV stores lamp power and
## metallic coating on solid parts, corner coordinates on the glow quads.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
var p:=PackedVector3Array()
var n:=PackedVector3Array()
var rgb:=PackedColorArray()
var uv:=PackedVector2Array()
var idx:=PackedInt32Array()

func point(at:Vector3,normal:Vector3,c:Color,u:Vector2)->void:
	p.append(at)
	n.append(normal)
	rgb.append(c)
	uv.append(u)

func tri(a:Vector3,b:Vector3,d:Vector3,c:Color,light:=.0,metal:=.0)->void:
	var i:=p.size()
	var normal:=(d-a).cross(b-a).normalized()
	var tex:=Vector2(light,metal)
	point(a,normal,c,tex)
	point(b,normal,c,tex)
	point(d,normal,c,tex)
	idx.append(i)
	idx.append(i+1)
	idx.append(i+2)

func join(a:int,b:int,d:int,e:int)->void:
	idx.append(a)
	idx.append(b)
	idx.append(d)
	idx.append(a)
	idx.append(d)
	idx.append(e)

func quad(a:Vector3,b:Vector3,d:Vector3,e:Vector3,c:Color,light:=.0,metal:=.0)->void:
	var i:=p.size()
	var normal:=(e-a).cross(b-a).normalized()
	var tex:=Vector2(light,metal)
	point(a,normal,c,tex)
	point(b,normal,c,tex)
	point(d,normal,c,tex)
	point(e,normal,c,tex)
	join(i,i+1,i+2,i+3)

func box(o:Vector3,d:Vector3,c:Color,light:=.0,metal:=.0,ax:=Basis.IDENTITY)->void:
	var x:=ax.x*d.x*.5
	var y:=ax.y*d.y*.5
	var z:=ax.z*d.z*.5
	quad(o-x-y+z,o-x+y+z,o+x+y+z,o+x-y+z,c,light,metal)
	quad(o+x-y-z,o+x+y-z,o-x+y-z,o-x-y-z,c,light,metal)
	quad(o+x-y+z,o+x+y+z,o+x+y-z,o+x-y-z,c,light,metal)
	quad(o-x-y-z,o-x+y-z,o-x+y+z,o-x-y+z,c,light,metal)
	quad(o-x+y+z,o-x+y-z,o+x+y-z,o+x+y+z,c,light,metal)
	quad(o-x-y-z,o-x-y+z,o+x-y+z,o+x-y-z,c,light,metal)

func shaft(a:Vector3,b:Vector3,r:float,s:float,c:Color,light:=.0,count:=6,metal:=.0,caps:=false)->void:
	var y:=(b-a).normalized()
	var x:=(R if absf(y.x)<.721 else B).cross(y).normalized()
	var z:=x.cross(y)
	var extra:=y*((r-s)/maxf(.001,b.distance_to(a)))
	var tex:=Vector2(light,metal)
	var base:=p.size()
	for j in count:
		var theta:=j*TAU/count
		var axis:=x*sin(theta)+z*cos(theta)
		var normal:=(axis+extra).normalized()
		point(a+axis*r,normal,c,tex)
		point(b+axis*s,normal,c,tex)
		var k:=base+2*j
		var m:=base+2*((j+1)%count)
		join(k,k+1,m+1,m)
	if caps:
		for j in count:
			var k:=base+2*j
			var m:=base+2*((j+1)%count)
			tri(a,p[k],p[m],c,light,metal)
			tri(b,p[m+1],p[k+1],c,light,metal)

func rod(a:Vector3,b:Vector3,r:float,c:Color,light:=.0,count:=5,metal:=.0)->void:
	shaft(a,b,r,r,c,light,count,metal)

func bead(o:Vector3,r:float,c:Color,light:=.0,segments:=8,metal:=.0)->void:
	var tex:=Vector2(light,metal)
	var rows:=maxi(3,segments/2)
	var base:=p.size()
	for i in rows+1:
		var el:=PI*(float(i)/rows-.5)
		for j in segments:
			var az:=j*TAU/segments
			var normal:=Vector3(cos(el)*sin(az),sin(el),cos(el)*cos(az))
			point(o+normal*r,normal,c,tex)
			if i:
				var k:=base+i*segments+j
				var m:=base+i*segments+(j+1)%segments
				join(k-segments,k,m,m-segments)

func glow(o:Vector3,c:Color,r:float,power:=1.,core:=.115)->void:
	var i:=p.size()
	# Tangents and normals can be normalised and packed by RenderingServer.
	# Glow quads store their metric parameters in UV2 instead.
	c.a=core
	for corner:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
		p.append(o)
		rgb.append(c)
		uv.append(corner)
		sizes.append(Vector2(r,power))
	join(i,i+1,i+2,i+3)

var sizes:=PackedVector2Array()

func mesh(material:Material)->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=p
	data[Mesh.ARRAY_COLOR]=rgb
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=idx
	if sizes.is_empty():
		data[Mesh.ARRAY_NORMAL]=n
	else:
		data[Mesh.ARRAY_TEX_UV2]=sizes
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	result.surface_set_material(0,material)
	return result

func place(parent:Node3D,pose:Transform3D,material:Material,end:float,casts:=true)->void:
	if p.is_empty():return
	var node:=MeshInstance3D.new()
	node.mesh=mesh(material)
	node.transform=pose
	node.visibility_range_end=end
	if not sizes.is_empty():node.extra_cull_margin=1.
	if not casts:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

static func copies(parent:Node3D,pose:Transform3D,model:Mesh,poses:Array[Transform3D],data:PackedColorArray,end:float,casts:=true)->void:
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_custom_data=true
	instances.mesh=model
	instances.instance_count=poses.size()
	for i in poses.size():
		instances.set_instance_transform(i,poses[i])
		instances.set_instance_custom_data(i,data[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=instances
	node.transform=pose
	node.visibility_range_end=end
	if not casts:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
