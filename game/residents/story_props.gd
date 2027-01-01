extends RefCounted
## A small sewn toy and folded pages of an artist's sketchbook. All local
## geometry is in metres. Only the rising ear needs its own draw call.
const OAT:=Color("d4a577")
const PALE:=Color("ffe2b7")
const SALMON:=Color("cc7960")
const THREAD:=Color("563327")
const WOOL:=Color("be3637")
const EDGE:=Color("f7ad56")
const INK:=Color("271b1e")

class Stitch extends SurfaceTool:
	var offset:=0

static func ball(st:Stitch,o:Vector3,r:Vector3,dye:Color,roll:=.0,rows:=9,angle:=.0)->void:
	var frame:=Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,angle)
	var cols:=rows*2
	var base:=st.offset
	st.offset+=(rows+1)*(cols+1)
	# Append a UV sphere with its inverse-transpose normals. The faint
	# uneven pile catches the light on the cheeks and the tips of the ears.
	for j in rows+1:
		var lat:float=(float(j)/rows-.5)*PI
		for i in cols+1:
			var u:float=TAU*float(i)/cols
			var n:=Vector3(sin(u)*cos(lat),sin(lat),cos(u)*cos(lat))
			var nap:=1.+.024*sin(26.*n.x+7.*n.y)*cos(34.*n.z-28.*n.y)
			st.set_color(Color(dye.r*nap,dye.g*nap,dye.b*nap))
			st.set_normal(frame*(n/r).normalized())
			st.add_vertex(o+frame*(n*r))
			if i==cols or j==rows:continue
			var k:=base+j*(cols+1)+i
			for corner in [k,k+cols+1,k+1,k+1,k+cols+1,k+cols+2]:st.add_index(corner)

static func piece(st:SurfaceTool,paper:=false)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.91
	material.metallic_specular=.18
	if paper:
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
	else:
		material.rim_enabled=true
		material.rim=.16
		material.rim_tint=.35
	mesh.mesh=st.commit()
	mesh.material_override=material
	return mesh

static func ear(st:Stitch,start:Vector3,angle:float)->void:
	var offset:=Basis(Vector3.BACK,angle)*Vector3.UP
	ball(st,start+offset*.094,Vector3(.046,.137,.033),OAT,angle,12)
	ball(st,start+offset*.099+Vector3.BACK*.015,Vector3(.036,.117,.021),PALE,angle)
	ball(st,start+offset*.099+Vector3.BACK*.021,Vector3(.028,.109,.018),SALMON,angle)

static func bunny()->Node3D:
	var st:=Stitch.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ball(st,Vector3(0,.162,0),Vector3(.136,.172,.12),OAT,.0,14)
	ball(st,Vector3(0,.156,.06),Vector3(.102,.147,.079),PALE,.0,12)
	var head:=Vector3(.0,.352,.014)
	ball(st,head,Vector3(.16,.141,.129),OAT,.07,17)
	ear(st,head+Vector3(-.06,.092,.0),.32)
	for sign_:float in [-1.,1.]:
		var paw:=Vector3(.105*sign_,.073,.1)
		ball(st,paw,Vector3(.069,.077,.089),OAT,.26*sign_,10)
		ball(st,paw+Vector3(.0,.0,.057),Vector3(.047,.054,.037),PALE,.26*sign_)
		ball(st,paw+Vector3(.0,-.013,.079),Vector3(.027,.023,.017),SALMON,.26*sign_)
		for i in 3:
			ball(st,paw+Vector3(.017*(i-1),.019-.004*absf(i-1),.086),Vector3(.007,.009,.006),SALMON,.0,5)
		ball(st,Vector3(.133*sign_,.183,.025),Vector3(.046,.092,.055),OAT,.46*sign_,10,-.44)
		ball(st,head+Vector3(.029*sign_,.002,.117),Vector3(.052,.042,.034),PALE)
		ball(st,head+Vector3(.087*sign_,.011,.092),Vector3(.03,.017,.012),SALMON,.21*sign_)
		var eye:=head+Vector3(.061*sign_,.063,.104)
		ball(st,eye,Vector3(.017,.018,.012),INK,.0,10)
		ball(st,eye+Vector3(-.004,.006,.011),Vector3.ONE*.005,Color.WHITE,.0,6)
		ball(st,head+Vector3(.01*sign_,-.004,.151),Vector3(.014,.0021,.0024),THREAD,-.39*sign_,6)
		for j in 3:
			ball(st,head+Vector3((.035+.01*j)*sign_,.006+.008*(j%2),.15-.002*j),Vector3.ONE*.0025,THREAD,.0,4)
	ball(st,head+Vector3(0,.018,.153),Vector3(.016,.01,.0075),THREAD,.0,8)
	ball(st,head+Vector3(0,.008,.151),Vector3(.002,.011,.0021),THREAD,.0,6)
	# Ribbed collar with a striped scarf, a loose end and individual tassels.
	for i in 6:
		ball(st,Vector3(0,.246+i*.009,.0),Vector3(.142,.017,.121),EDGE if i in [1,4] else WOOL,.048,12)
	for i in 12:
		ball(st,Vector3(-.077-.002*i,.253-.011*i,.117-.001*i),Vector3(.037,.013,.024),EDGE if i in [2,8,10] else WOOL,-.13,7)
	for i in 6:
		ball(st,Vector3(-.124+i*.009,.111,.109),Vector3(.004,.019+.003*(i%2),.005),WOOL,.14*sin(i),5)
	var root:=piece(st)
	root.name="Stowaway"
	root.position=Vector3(.704,-1.82,.29)
	root.rotation=Vector3(-.11,-PI*.47,.065)
	var loose:=Stitch.new()
	loose.begin(Mesh.PRIMITIVE_TRIANGLES)
	ear(loose,Vector3.ZERO,.0)
	var flap:=piece(loose)
	flap.name="Ear"
	flap.position=head+Vector3(.066,.091,.0)
	flap.rotation.z=-.83
	root.add_child(flap)
	return root

static func fold(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	var normal:=(c-a).cross(b-a).normalized()
	if normal.y<.0:normal=-normal
	for v in [a,b,c]:
		st.set_color(col)
		st.set_normal(normal)
		st.add_vertex(v)

static func paper_boat(i:int)->MeshInstance3D:
	var st:=Stitch.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint:Color=[Color("c5513a"),Color("29738f"),Color("e99e38"),Color("4e9988"),Color("6d71a6")][i%5]
	var page:=Color("fff1d2")
	var bow:=Vector3(.348,.143+.009*(i%3),.0)
	var stern:=Vector3(-.348,.14,.0)
	var peak:=Vector3(-.027+.009*i,.263,.0)
	var keel_a:=Vector3(-.169,-.027,.0)
	var keel_b:=Vector3(.169,-.027,.0)
	for side:float in [-1.,1.]:
		var a:=Vector3(-.163,-.019,.063*side)
		var b:=Vector3(.163,-.019,.063*side)
		var middle:=Vector3(.0,.078,.131*side)
		var left:=Vector3(-.128,.024,.027*side)
		var right:=Vector3(.14,.024,.027*side)
		var ridge:=Vector3(.021,.017,.089*side)
		# Two folded halves. The return folds run down to the centre
		# crease so the water never shows through the bottom of the boat.
		fold(st,stern,a,middle,page.darkened(.087))
		fold(st,middle,a,b,page)
		fold(st,middle,b,bow,page.darkened(.025))
		fold(st,keel_a,a,b,page.darkened(.18))
		fold(st,keel_a,b,keel_b,page.darkened(.19))
		fold(st,keel_a,stern,a,page.darkened(.15))
		fold(st,keel_b,bow,b,page.darkened(.15))
		fold(st,stern,left,middle,paint.lightened(.42))
		fold(st,left,ridge,middle,page.darkened(.16))
		fold(st,middle,ridge,right,page.darkened(.12))
		fold(st,middle,right,bow,page.darkened(.086))
		fold(st,left,stern,keel_a,page.darkened(.24))
		fold(st,right,bow,keel_b,page.darkened(.21))
		fold(st,left,keel_a,peak,page.darkened(.138))
		fold(st,right,keel_b,peak,page.darkened(.04))
		fold(st,left,ridge,peak,page)
		fold(st,peak,ridge,right,page.darkened(.115))
		# A coloured pencil line on the original drawing appears again
		# under the gunwale and briefly on the central fold.
		var bias:=Vector3.BACK*.0013*side
		for end in [[stern,a],[bow,b]]:
			var t:Vector3=end[0].lerp(end[1],.052)+bias
			var u:Vector3=end[0].lerp(end[1],.124)+bias
			var v:Vector3=middle.lerp(end[1],.072)+bias
			var z:Vector3=middle.lerp(end[1],.174)+bias
			fold(st,t,u,v,paint)
			fold(st,u,v,z,paint)
		fold(st,peak+bias,peak.lerp(left,.25)+bias,peak.lerp(ridge,.26)+bias,paint.lightened(.21))
	var ship:=piece(st,true)
	ship.scale=Vector3.ONE*(.83+.072*posmod((i+1)*3,5))
	return ship
