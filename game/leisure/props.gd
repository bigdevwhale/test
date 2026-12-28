extends RefCounted
## Compact local-space mesh builder. Each moving part uses one surface,
## with roughness, metal response and a second texture scale per vertex.
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
var p:=PackedVector3Array()
var n:=PackedVector3Array()
var c:=PackedColorArray()
var tex:=PackedVector2Array()
var ix:=PackedInt32Array()
var mat:ShaderMaterial

func _init(material:ShaderMaterial=null)->void:
	mat=material
	if not mat:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://game/sh/outing.gdshader")

func append(a:Vector3,b:Vector3,col:Color,finish:Vector2)->void:
	p.append(a)
	n.append(b)
	c.append(col)
	tex.append(finish)

func face(i:int,j:int,k:int,l:int)->void:
	ix.append(i);ix.append(k);ix.append(j)
	ix.append(k);ix.append(i);ix.append(l)

func node(parent:Node3D,title:="part")->MeshInstance3D:
	var mesh:=ArrayMesh.new()
	if not p.is_empty():
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=p
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_TEX_UV]=tex
		a[Mesh.ARRAY_INDEX]=ix
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var model:=MeshInstance3D.new()
	model.name=title
	model.mesh=mesh
	model.material_override=mat
	parent.add_child(model)
	p.clear();n.clear();c.clear();tex.clear();ix.clear()
	return model

static func axes(direction:Vector3)->Basis:
	var axis:=direction.normalized()
	var x:=(U if absf(axis.y)<.96 else B).cross(axis).normalized()
	return Basis(x,axis, x.cross(axis))

func tube(a:Vector3,b:Vector3,r:float,col:Color,m:=.0,rough:=.61,sides:=10,end:=-1.,caps:=true)->void:
	var v:=b-a
	var h:=v.length()
	if h<.00003:return
	var finish:=Vector2(rough,m)
	var axis:=v/h
	var frame:=axes(axis)
	var r2:=r if end<.0 else end
	var start:=p.size()
	for j in sides:
		var az:=TAU*j/sides
		var d:=frame.x*cos(az)+frame.z*sin(az)
		var normal:=(d+axis*((r-r2)/h)).normalized()
		append(a+d*r,normal,col,finish)
		append(b+d*r2,normal,col,finish)
		var q:=start+j*2
		var t:=start+((j+1)%sides)*2
		face(q,q+1,t+1,t)
	if caps:
		for cap in 2:
			var base:=p.size()
			for j in sides:
				append(p[start+j*2+cap],axis*(cap*2.-1.),col,finish)
				if j<2:continue
				ix.append(base)
				ix.append(base+j-cap)
				ix.append(base+j-1+cap)

func band(at:Vector3,axis:Vector3,r:float,length:float,col:Color,m:=.0,rough:=.64,sides:=14)->void:
	tube(at-axis*length*.5,at+axis*length*.5,r,col,m,rough,sides)

func ellipsoid(at:Vector3,r:Vector3,col:Color,m:=.0,rough:=.69,orientation:=Basis.IDENTITY,sides:=14,rows:=8)->void:
	var start:=p.size()
	var finish:=Vector2(rough,m)
	for j in rows+1:
		var el:=PI*(float(j)/rows-.5)
		for a in sides:
			var az:=TAU*a/sides
			var q:=Vector3(cos(el)*cos(az),sin(el),cos(el)*sin(az))
			append(at+orientation*(q*r),orientation*(q/r).normalized(),col,finish)
			if j==0:continue
			var k:=start+j*sides+a
			var l:=start+j*sides+(a+1)%sides
			face(k-sides,k,l,l-sides)

func curve(points:Array,r:float,col:Color,m:=.0,rough:=.65,sides:=7)->void:
	var start:=p.size()
	var finish:=Vector2(rough,m)
	var x:Vector3=axes(points[1]-points[0]).x
	for j in points.size():
		var v:Vector3=points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]
		var axis:=v.normalized()
		x=(x-axis*x.dot(axis)).normalized()
		var z:=x.cross(axis)
		for i in sides:
			var az:=TAU*i/sides
			var norm:=x*cos(az)+z*sin(az)
			append(points[j]+norm*r,norm,col,finish)
			if j==0:continue
			var k:=start+j*sides+i
			var l:=start+j*sides+(i+1)%sides
			face(k-sides,k,l,l-sides)

func loop(at:Vector3,axis:Vector3,radius:float,r:float,col:Color,m:=.0,rough:=.65,steps:=48,sides:=7,wide:=1.)->void:
	var f:=axes(axis)
	var start:=p.size()
	var finish:=Vector2(rough,m)
	for j in steps:
		var az:=TAU*j/steps
		var v:=f.x*cos(az)+f.z*sin(az)
		for i in sides:
			var el:=TAU*i/sides
			var pos:=at+v*(radius+r*cos(el))+axis*(r*wide*sin(el))
			var norm:=(v*cos(el)+axis*sin(el)/wide).normalized()
			append(pos,norm,col,finish)
			var k:=start+j*sides+i
			var h:=start+((j+1)%steps)*sides+i
			var d:=(i+1)%sides-i
			face(k,k+d,h+d,h)

func box(at:Vector3,ext:Vector3,col:Color,m:=.0,rough:=.62,orientation:=Basis.IDENTITY)->void:
	var finish:=Vector2(rough,m)
	for i in 3:
		for side:int in [-1,1]:
			var normal:=orientation[i]*float(side)
			var center:=at+normal*(ext[i]*.5)
			var u:=orientation[(i+1)%3]*(ext[(i+1)%3]*.5)
			var v:=orientation[(i+2)%3]*(ext[(i+2)%3]*.5*side)
			var base:=p.size()
			for off:Vector3 in [-u-v,u-v,u+v,-u+v]:append(center+off,normal,col,finish)
			face(base,base+1,base+2,base+3)

func bolt(at:Vector3,axis:Vector3,r:float)->void:
	band(at,axis,r,r*.44,Color("858f92"),.79,.325,10)
	band(at+axis*r*.231,axis,r*.589,r*.068,Color("182023"),.35,.67,6)

func sleeve(a:Vector3,b:Vector3,profile:Array,col:Color,m:=.0,rough:=.75,sides:=26,flat:=1.)->void:
	# Bunched fabric around a limb. Each crease shares its normals with
	# the adjacent strips, so cuffs and knees read as soft cloth at arm's length.
	var v:=b-a
	var h:=v.length()
	if h<.0002:return
	var orientation:=axes(v)
	var start:=p.size()
	var radial:=PackedVector3Array()
	var rows:=(profile.size()-1)*5
	for j in rows+1:
		var s:=mini(floori(j*.2),profile.size()-2)
		var u:=float(j)*.2-s
		var left:Vector2=profile[s]
		var right:Vector2=profile[s+1]
		var r:=left.cubic_interpolate(right,profile[maxi(0,s-1)],profile[mini(s+2,profile.size()-1)],u)
		var depth:=lerpf(left.x,right.x,u)
		var wrinkle:=smoothstep(.0,.11,float(j)/rows)*smoothstep(.0,.11,float(rows-j)/rows)
		for i in sides:
			var theta:=i*TAU/sides
			var x:=cos(theta)
			var z:=sin(theta)
			var d:=orientation.x*x+orientation.z*(z*flat)
			var fold:=.93*crease(x,z,depth*h,wrinkle)/maxf(.02,r.y)
			var fullness:=clampf(r.y,minf(left.y,right.y)-.0007,maxf(left.y,right.y)+.0012)
			radial.append(a+v*depth+d*fullness*(1.+wrinkle*fold))
	for j in rows+1:
		for i in sides:
			var index:=j*sides+i
			var dir:=radial[mini(rows,j+1)*sides+i]-radial[maxi(0,j-1)*sides+i]
			var other:=j*sides+(i+1)%sides
			var across:=radial[other]-radial[j*sides+(i+sides-1)%sides]
			var norm:=dir.cross(across).normalized()
			var tone:=col.lightened(.018*sin(i*TAU/sides*3.))
			append(radial[index],norm,tone,Vector2(rough,m))
			if j==0:continue
			face(start+index-sides,start+index,start+other,start+other-sides)

static var weave:FastNoiseLite

# Height of a drape fold in metres. Folds run around the limb far more often
# than along it. Rounded crests meet in narrow valleys, never the reverse.
static func crease(x:float,z:float,along:float,amount:float)->float:
	if not weave:
		weave=FastNoiseLite.new()
		weave.seed=417
		weave.frequency=1.
		weave.fractal_type=FastNoiseLite.FRACTAL_NONE
	var twist:=along*5.1+.41*z
	var broad:=weave.get_noise_3d(x*.63+twist,along*16.7+x*.83,z*.63)
	var fine:=weave.get_noise_3d(x*1.13-twist*.6,along*43.-x*1.21+7.,z*1.13+3.)
	return amount*(.0081*(sqrt(absf(broad)+.009)-.46)+.0019*(sqrt(absf(fine)+.01)-.46))

func limb(shape:Callable,from:float,to:float,rows:int,length:float,col:Color,rough:=.84,sides:=36)->void:
	# A jointed tube for the cloth bend of the outing shader. Y counts bones,
	# X follows the hinge and +Z faces the inside of the elbow or knee.
	var start:=p.size()
	var rings:=PackedVector3Array()
	for j in rows+3:
		var s:=lerpf(from,to,(j-1.)/rows)
		for i in sides:
			var az:=TAU*i/sides
			var x:=cos(az)
			var z:=sin(az)
			var r:float=shape.call(x,z,s)
			rings.append(Vector3(x*r,s*length,z*r))
	for j in rows+1:
		var s:=lerpf(from,to,float(j)/rows)
		for i in sides:
			var at:=(j+1)*sides
			var dir:=rings[at+sides+i]-rings[at-sides+i]
			var across:=rings[at+(i+1)%sides]-rings[at+(i+sides-1)%sides]
			var pos:=rings[at+i]
			append(Vector3(pos.x,s,pos.z),dir.cross(across).normalized(),col,Vector2(rough,0.))
			if j==0:continue
			var k:=start+j*sides+i
			var l:=start+j*sides+(i+1)%sides
			face(k-sides,k,l,l-sides)

func blob(at:Vector3,frame:Basis,field:Callable,reach:float,col:Color,rough:=.8,sides:=36,rows:=24)->void:
	# Radial skin around a smooth union of a few solids. The field returns
	# metres to the surface and must stay star shaped as seen from the centre.
	var start:=p.size()
	const E:=.0007
	for j in rows+1:
		var el:=PI*(float(j)/rows-.5)
		for i in sides:
			var az:=TAU*i/sides
			var d:=Vector3(cos(el)*cos(az),sin(el),cos(el)*sin(az))
			var t:=reach
			for step in 14:
				var h:float=field.call(d*t)
				t=maxf(.002,t-h*.93)
				if absf(h)<.0004:break
			var q:=d*t
			var here:float=field.call(q)
			var g:=Vector3(field.call(q+R*E)-here,field.call(q+U*E)-here,field.call(q+B*E)-here)
			append(at+frame*q,(frame*g).normalized(),col,Vector2(rough,0.))
			if j==0:continue
			var k:=start+j*sides+i
			var l:=start+j*sides+(i+1)%sides
			face(k-sides,k,l,l-sides)

static func egg(q:Vector3,at:Vector3,r:Vector3)->float:
	# Bounded distance to an ellipsoid.
	var v:=q-at
	var k0:=(v/r).length()
	var k1:=(v/(r*r)).length()
	return k0*(k0-1.)/maxf(k1,.001)

static func melt(a:float,b:float,k:float)->float:
	var h:=maxf(k-absf(a-b),0.)/k
	return minf(a,b)-h*h*k*.25
