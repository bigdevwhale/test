extends RefCounted
## Assemble a whole find into a single static indexed surface, including enamel
## and stamped lettering. Dimensions in metres. The observer sees the +Z side.
const Typeface=preload("res://game/ui/skin.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const AXES:=[X,Y,Z]
const PAPER:=Color("efd9a5")
const INK:=Color("272625")
const GILT:=Color("e1ac58")
const BRASS:=Color("b37537")
const TIN:=Color("c5c6b7")
const SILVER:=Color("e8e4d7")
const RUBBER:=Color("202220")
const LEATHER:=Color("6b3320")
const THREAD:=Color("dfbe82")
const TEAL:=Color("15504b")
const CARMINE:=Color("9e352b")
enum {MATTE,METAL,HIDE,STOCK,GLASS,GLOW,WOOD,ENAMEL,CLOTH,PHOTO}
var frame:=Transform3D.IDENTITY
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colours:=PackedColorArray()
var indices:=PackedInt32Array()
var photo_start:=-1

func surface()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colours
	if photo_start>=0:
		var uv:=PackedVector2Array()
		uv.resize(vertices.size())
		uv[photo_start]=Vector2(0.,1.)
		uv[photo_start+1]=Vector2(0.,0.)
		uv[photo_start+2]=Vector2(1.,0.)
		uv[photo_start+3]=Vector2(1.,1.)
		a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

func photo(p:Vector3,w:float)->void:
	photo_start=vertices.size()
	for corner:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
		point(p+Vector3(corner.x*w*.5,corner.y*w/3.,0.),Z,PAPER,PHOTO)
	quad(photo_start,photo_start+1,photo_start+2,photo_start+3)

func point(p:Vector3,n:Vector3,tint:Color,finish:int)->void:
	vertices.append(frame*p)
	normals.append(frame.basis*n)
	colours.append(Color(tint,finish/10.))

func quad(a:int,b:int,c:int,d:int)->void:
	indices.append_array(PackedInt32Array([a,b,c,a,c,d]))

func block(p:Vector3,size:Vector3,c:Color,r:=.0,finish:=MATTE,basis:=Basis.IDENTITY)->void:
	var h:=size*.5
	var steps:=2 if r<=.00001 else 4
	var edge:=minf(r,minf(h.x,minf(h.y,h.z))*.94)
	var core:=h-Vector3.ONE*edge
	for axis in 3:
		var nx:int=(axis+1)%3
		var ny:int=(axis+2)%3
		for side:float in [-1.,1.]:
			var normal:Vector3=AXES[axis]*side
			var base:=vertices.size()
			for j in steps:
				for i in steps:
					var v:=normal*h[axis]
					v[nx]=(-1. if i<steps/2 else 1.)*(h[nx] if i in [0,steps-1] else core[nx])*side
					v[ny]=(-1. if j<steps/2 else 1.)*(h[ny] if j in [0,steps-1] else core[ny])
					var n:=normal
					if edge>.0:
						var origin:=v.clamp(-core,core)
						n=(v-origin).normalized()
						v=origin+n*edge
					point(p+basis*v,basis*n,c,finish)
					if i*j>0:
						var k:=base+j*steps+i
						quad(k-steps-1,k-1,k,k-steps)

func drum(p:Vector3,r:float,h:float,c:Color,finish:=METAL,axis:=Z,sides:=18)->void:
	var a:=axis.normalized()
	var u:Vector3=Y.cross(a).normalized() if absf(a.y)<.98 else X
	var v:=a.cross(u)
	var end:=a*h*.5
	var start:=vertices.size()
	point(p-end,-a,c,finish)
	point(p+end,a,c,finish)
	for i in sides:
		var t:=TAU*i/sides
		var n:=u*cos(t)+v*sin(t)
		var q:=p+n*r
		point(q-end,n,c,finish)
		point(q+end,n,c,finish)
		point(q-end,-a,c,finish)
		point(q+end,a,c,finish)
		var x:=start+2+4*i
		var y:=start+2+4*((i+1)%sides)
		quad(x,x+1,y+1,y)
		indices.append_array(PackedInt32Array([start,x+2,y+2,start+1,y+3,x+3]))

func rod(a:Vector3,b:Vector3,r:float,c:Color,finish:=METAL,sides:=8)->void:
	drum((a+b)*.5,r,a.distance_to(b),c,finish,(b-a).normalized(),sides)

func seam(a:Vector3,b:Vector3,colour:=THREAD)->void:
	var n:=maxi(1,roundi(a.distance_to(b)/.012))
	for i in n:
		rod(a.lerp(b,(i+.11)/n),a.lerp(b,(i+.78)/n),.00084,colour,MATTE,4)

func type(words:String,p:Vector3,w:float,h:float,ink:Color,angle:=.0)->void:
	var obj:=TextMesh.new()
	obj.font=Typeface.font(785)
	obj.font_size=32
	obj.curve_step=1.6
	obj.pixel_size=.001
	obj.depth=.0
	obj.text=words
	var source:=obj.get_mesh_arrays()
	var box:=obj.get_aabb()
	var scale:=minf(w/maxf(box.size.x,.001),h/maxf(box.size.y,.001))
	var basis:=Basis(Z,angle).scaled(Vector3.ONE*scale)
	var first:=vertices.size()
	for v:Vector3 in source[Mesh.ARRAY_VERTEX]:
		point(p+basis*(v-box.get_center()),Z,ink,STOCK)
	for i:int in source[Mesh.ARRAY_INDEX]:
		indices.append(first+i)

func emblem(p:Vector3,w:float,angle:=.0)->void:
	# A turquoise strip of perforated film, the August sun over red hills.
	var old:=frame
	frame*=Transform3D(Basis(Z,angle),p)
	block(O,Vector3(w,w*.343,.002),GILT,.0009,METAL)
	block(Z*.0014,Vector3(.976*w,w*.315,.001),TEAL,.0,ENAMEL)
	for s:float in [-1.,1.]:
		for i in 14:
			block(Vector3((i-6.5)*w*.067,s*w*.124,.0021),Vector3(w*.034,w*.026,.00048),PAPER)
	drum(Vector3(-.368*w,.0,.00233),w*.085,.00065,Color("f7ad39"),ENAMEL,Z,16)
	block(Vector3(-.368*w,-.042*w,.00286),Vector3(.164*w,.031*w,.0005),CARMINE,.0,ENAMEL)
	type("АВГУСТ · 96",Vector3(.094*w,0.,.00254),w*.686,w*.136,PAPER)
	frame=old
