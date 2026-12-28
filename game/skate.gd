extends "res://game/commercial.gd"
## Concrete skate plaza, steps and the sheltered promenade by the channel.
const YELLOW:=Color("e9b22a")
const PALE:=Color("ccc3b2")
const COPING:=Color("afa791")
const OAK:=Color("aa6941")
const GRAPHITE:=Color("434647")
const GRAVEL:=Color("958b7e")
var f:=Transform3D(Basis(U,-1.42),Vector3(-588.44,3.81,101.995))
var base:Transform3D
var cols:int
var rows:int
var step:float
var heights:PackedVector3Array

func build() -> void:
	materials(1730)
	base=f.inverse()
	var file:=FileAccess.open("res://data/streetpark.bin",FileAccess.READ)
	cols=file.get_32()
	rows=file.get_32()
	step=file.get_float()
	var count:=file.get_32()
	heights=file.get_buffer(cols*rows*12).to_vector3_array()
	var normals:=file.get_buffer(cols*rows*12).to_vector3_array()
	var faces:=file.get_buffer(count*4).to_int32_array()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/skate.gdshader")
	material.set_shader_parameter("cement",preload("res://tex/concrete_wall_006_d.jpg"))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=heights
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mi:=t.put(mesh,f,material)
	mi.visibility_range_end=313.
	rail(Vector2(-4.561,3.502),Vector2(-1.892,3.367),.557,true)
	rail(Vector2(-5.788,-.562),Vector2(-2.885,-2.019),.348,false)
	rail(Vector2(-6.776,-5.789),Vector2(-3.331,-5.792),.463,false)
	rail(Vector2(7.094,1.841),Vector2(9.978,1.812),.418,false)
	# Curved lip of the deep end and the low return on the opposite corner.
	for pair in [[Vector2(8.953,-8.747),Vector2(12.459,-3.213)],
		[Vector2(12.459,-3.213),Vector2(16.175,-1.096)],
		[Vector2(-17.928,-7.561),Vector2(-17.825,-1.405)],
		[Vector2(-13.54,8.205),Vector2(13.54,8.205)]]:
		var trace:=PackedVector3Array()
		for i in 48:
			var p:Vector2=pair[0].lerp(pair[1],i/47.)
			trace.append(f*Vector3(p.x,height_at(p.x,p.y)+.018,p.y))
		pipe(trace,.029,YELLOW,"enamel",7)
	bleachers()
	promenade()

func height_at(x:float,z:float) -> float:
	var u:=(x-heights[0].x)/step
	var v:=(z-heights[0].z)/step
	var i:=floori(u)
	var j:=floori(v)
	if i<0 or j<0 or i>=cols-1 or j>=rows-1:return -.25
	var index:=j*cols+i
	var left:=heights[index].y
	var right:=heights[index+cols+1].y
	u-=i
	v-=j
	# Interpolate on the same pair of triangles as the visible concrete.
	if u>v:return (1.-u)*left+(u-v)*heights[index+1].y+v*right
	return (1.-v)*left+(v-u)*heights[index+cols].y+u*right

func surface(x:float,z:float) -> float:
	var q:=base*Vector3(x,0,z)
	var h:=height_at(q.x,q.z)
	# Only the raised bowl carries a wheel. A padding cell outside it
	# must leave a descending promenade at the actual terrain height.
	return f.origin.y+h if h>.0 else -INF

func rail(a:Vector2,b:Vector2,rise:float,ledge:bool) -> void:
	var p:=f*Vector3(a.x,height_at(a.x,a.y),a.y)
	var q:=f*Vector3(b.x,height_at(b.x,b.y),b.y)
	var h:=maxf(p.y,q.y)+rise
	var m:=pos(f,(a.x+b.x)*.5,h-f.origin.y,(a.y+b.y)*.5,-(b-a).angle())
	var w:=a.distance_to(b)
	if ledge:
		part(m,Vector3(0,-.806,0),w,.779,.438,PALE,"stone")
		part(m,Vector3(0,-.073,0),w+.042,.082,.448,YELLOW,"enamel")
		rect(m,w,.448)
	else:
		for i in 3:
			var t_:float=(i-1)*w*.447
			var foot:=m*Vector3(t_,0,0)
			rod(foot-U*.956,foot,.031,YELLOW,"enamel",9)
			part(m,Vector3(t_,-.043,0),.071,.079,.049,YELLOW,"enamel")
		part(m,Vector3(0,-.017,0),w,.059,.069,YELLOW,"enamel")
		t.rail(Town.v2(p),Town.v2(q))

func bleachers() -> void:
	var edge:=pos(f,-1.2,0,16.803,PI)
	for level in 4:
		var y:=.273+level*.383
		var m:=pos(edge,0,0,-.928*level)
		part(m,-U*1.226,26.341,y+1.226,.94,PALE,"stone")
		part(m,U*(y-.039),26.366,.05,.956,FRAME,"stone")
		t.add_deck(m,26.36,.949,m.origin.y+y)
		for j in 6:
			var bench:=pos(m,(j-2.5)*4.33,y,.129)
			if j in [1,4]:
				part(bench,Vector3(0,-.194,.539),1.786,.196,.411,COPING,"stone")
				t.add_deck(pos(bench,0,0,.549),1.786,.413,bench.origin.y)
				continue
			for i in 6:
				part(bench,Vector3(0,.026,(i-2.5)*.084),3.466,.051,.075,OAK,"wood")
			for s: int in [-1,1]:
				part(bench,Vector3(s*1.392,.004,0),.078,.041,.508,GRAPHITE)
			if level==3:
				# Sit on a raised timber pad, looking towards the skate bowl.
				var p:=bench.origin
				t.d.benches.append({name="Скейт-парк",x=p.x,z=p.z,dx=bench.basis.z.x,dz=bench.basis.z.z,custom=true,view=0})
	for j in 4:
		var post:=pos(edge,(j-1.5)*8.47,0,.705)
		projector(post,6.42)

func projector(m:Transform3D,h:float) -> void:
	rod(m.origin-U*.311,m.origin+U*h,.072,GRAPHITE)
	rod(m.origin-U*.256,m.origin+U*.724,.127,GRAPHITE,"enamel",12,.086)
	obstacle(m.origin,.103)
	for j in 3:
		var head:=pos(m,0,h-.111-.517*j,0,(j-1)*.924)
		rod(head.origin,head*Vector3(0,0,.222),.026,ALU)
		var beam:=head.basis.z*.635-U*.823
		var p:=head*Vector3(0,0,.217)
		rod(p-.091*beam,p+.15*beam,.121,GRAPHITE,"enamel",12)
		rod(p+.152*beam,p+.165*beam,.103,LIGHT_STONE,"lamp",12)
	t.small_lamp(m.origin+U*(h-1.),.85)

const LIGHT_STONE:=Color("eee7dc")

func promenade() -> void:
	preload("res://game/streets/yashlek_square.gd").new(t,243).build()
	bridge(Vector2(-562.52,143.5),Vector2(-547.37,159.1),1.951,2.489)
	bridge(Vector2(-500.9,59.56),Vector2(-484.98,75.47),1.313,2.786)

func bridge(a:Vector2,b:Vector2,y:float,w:float) -> void:
	var mid:=(a+b)*.5
	var d:=a.distance_to(b)
	var bridge_frame:=Transform3D(Basis(U,atan2(b.x-a.x,b.y-a.y)),Vector3(mid.x,y,mid.y))
	var n:=ceili(d/.188)
	for j in n:
		var z:=d*((j+.5)/n-.5)
		part(bridge_frame,Vector3(0,-.112,z),w,.112,d/n-.009,OAK,"planks")
	t.add_deck(bridge_frame,w,d,y)
	for s:int in [-1,1]:
		var m:=pos(bridge_frame,s*(w*.5-.087),0,0)
		var p:=m.origin-m.basis.z*(d*.5)
		var q:=m.origin+m.basis.z*(d*.5)
		t.rail(Town.v2(p),Town.v2(q))
		part(m,Vector3(0,-.43,0),.155,.321,d,GRAPHITE,"steel")
		var count:=ceili(d/1.704)
		for j in count+1:
			var v:=p.lerp(q,float(j)/count)
			rod(v-U*.179,v+U*1.078,.033,GRAPHITE)
			if j%3==1:rod(v-U*1.986,v-U*.37,.092,GRAPHITE)
		for j in 6:
			part(m,Vector3(0,.114+j*.178,0),.042,.045,d,GRAPHITE,"enamel")
		part(m,U*1.062,.093,.083,d,WOOD,"wood")
		rod(p+U*1.027,q+U*1.027,.017,CHALK,"lamp")
	t.small_lamp(bridge_frame.origin+U*.856,.176)
