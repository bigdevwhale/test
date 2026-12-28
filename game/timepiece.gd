extends "res://game/civic.gd"
## Vremya, the open clockwork over the traffic island on Naberezhnaya.
## The wheels are part of the monument. The pendulum is stationary.
const STEEL:=Color("d9e1df")
const IRON:=Color("403b39")
const BLACKSTONE:=Color("1f2022")
const TRIM:=Color("eae8d9")

# Flat toothed ring or a part of it: gilt faces, dark cut edges, bolts on the band.
func band(f:Transform3D,radius:float,width:float,teeth:int,from:float,to:float,col:Color,bolts:=0) -> void:
	var n:=f.basis.z*.045
	var step:=TAU/teeth
	var first:=roundi(from/step)
	var last:=roundi(to/step)
	var foot:=radius-.105
	var inner:=radius-width
	var at:=func(r:float,a:float) -> Vector3:return f*Vector3(sin(a)*r,cos(a)*r,0)
	for i in range(first,last):
		var a:=i*step
		var b:=a+step
		var faces:=[[inner,foot,a,b]]
		if teeth>0:faces.append([foot,radius,a+step*.24,b-step*.24])
		for q:Array in faces:
			var u:Vector3=at.call(q[0],q[2])
			var v:Vector3=at.call(q[0],q[3])
			var w:Vector3=at.call(q[1],q[3])
			var x:Vector3=at.call(q[1],q[2])
			var uv:=Rect2(0,0,.3,.3)
			t.quad("enamel",v+n,u+n,x+n,w+n,col,uv)
			t.quad("enamel",u-n,v-n,w-n,x-n,col.darkened(.08),uv)
			t.quad("enamel",x+n,x-n,w-n,w+n,EDGE_,uv)
			t.quad("enamel",v+n,v-n,u-n,u+n,EDGE_,uv)
			if q[0]==foot or i==first:t.quad("enamel",u+n,u-n,x-n,x+n,EDGE_,uv)
			if q[0]==foot or i==last-1:t.quad("enamel",v-n,v+n,w+n,w-n,EDGE_,uv)
	for i in bolts:
		var p:Vector3=at.call(radius-width*.55,lerpf(from,to,(i+.5)/bolts))
		rod(p-n*1.7,p+n*1.7,.034,EDGE_,"enamel",8)

func disc(f:Transform3D,radius:float,teeth:int,col:Color) -> void:
	band(f,radius,radius*.98,teeth,0.,TAU,col)
	rod(f*Vector3(0,0,-.11),f*Vector3(0,0,.11),radius*.24,EDGE_,"enamel",12)
	rod(f*Vector3(0,0,-.13),f*Vector3(0,0,.13),radius*.12,GILT,"enamel",10)

const GILT:=Color("a5741d")
const GILT_PALE:=Color("b98a2c")
const BRONZE:=Color("33281a")
const EDGE_:=Color("33240f")

func build() -> void:
	# One pair of legs looks at the crossing, a plate on either side of it
	# (panorama of 25.05.2025, picture of 16.08.2011).
	var f:=Transform3D(Basis(U,-1.362),t.gy(1203.4,-176.9))
	var o:=f.origin
	obstacle(o,1.163,12)
	plant(f)
	# Three paired ribs and a hexagonal cage around the drive wheels.
	for j in 3:
		var f1:=f.rotated_local(U,j*TAU/3.)
		for s in [-1,1]:
			var p:=f1*Vector3(s*.2,0,.64)
			var low:=p+U*5.744
			var shoulder:=f1*Vector3(s*.2,6.248,1.589)
			var upper:=shoulder+U*1.963
			var join:=p+U*8.766
			rod(p-U*.1,low,.082,STEEL,"enamel",12)
			pipe([low,shoulder,upper,join],.075,STEEL,"enamel",10)
			rod(join,p+U*(10.92-j*.38-(s+1)*.17),.078,CHALK,"enamel",12)
		for p in [Vector3(0,5.714,.64),Vector3(0,6.247,1.588),
					Vector3(0,8.207,1.588),Vector3(0,8.769,.64)]:
			part(f1,p-U*.027,.62,.054,.27,STEEL,"enamel")
		var q:=f1*Vector3(0,7.383,1.594)
		rod(o+U*7.367,q,.036,EDGE_,"enamel",8)
		rod(f1*Vector3(0,5.77,.64),q,.02,EDGE_,"enamel",6)
		rod(q,f1*Vector3(0,8.714,.64),.02,EDGE_,"enamel",6)
	for x:float in [-.12,.12]:rod(f*Vector3(x,4.,-.1),f*Vector3(x,8.75,-.1),.028,EDGE_,"enamel",8)
	var pend:=f*Vector3(0,3.8,-.1)
	rod(pend-f.basis.z*.05,pend+f.basis.z*.05,.37,GILT,"enamel",32)
	rod(pend-f.basis.z*.07,pend+f.basis.z*.07,.06,EDGE_,"enamel",10)
	# The great ring on the left, the pale arc inside it and a second ring
	# across the cage nearly fill the frame.
	var c:=f.translated_local(U*7.3)
	var great:=c.translated_local(Vector3(-.3,0,.1)).rotated_local(U,-.12)
	band(great,1.24,.4,36,0.,TAU,BRONZE,14)
	for i in 3:
		var s:=great.rotated_local(B,.5+i*TAU/3.)
		part(s,Vector3(0,.1,0),.08,.86,.05,EDGE_,"enamel")
	band(great.translated_local(B*.16),.86,.3,30,PI*.9,PI*2.1,GILT_PALE,6)
	var cross:=c.translated_local(Vector3(.12,.05,-.1)).rotated_local(U,1.15)
	band(cross,1.14,.42,32,-1.9,1.9,GILT,8)
	disc(great.translated_local(Vector3(.12,.18,.27)),.34,18,GILT)
	disc(great.translated_local(Vector3(-.08,-.42,.24)),.26,14,GILT_PALE)
	disc(cross.translated_local(Vector3(.05,.1,.22)),.36,20,Color("8d5f22"))
	disc(cross.translated_local(Vector3(-.3,-.62,.12)),.3,16,GILT)
	# Smaller wheels between the rings close the view through the cage: picture of 2011.
	disc(great.translated_local(Vector3(.42,.52,.12)),.3,16,BRONZE)
	disc(great.translated_local(Vector3(-.36,.3,-.2)),.42,22,GILT)
	disc(cross.translated_local(Vector3(.42,-.34,-.16)),.38,20,BRONZE)
	disc(c.translated_local(Vector3(.1,-.95,.05)).rotated_local(U,.5),.36,18,GILT_PALE)
	# Hair spring with its gilt collar on the right.
	var coil:=c.translated_local(Vector3(1.02,-.2,.12)).rotated_local(U,.35)
	var line:=[]
	for j in 91:
		var a:=j*TAU/18.
		var r:=.1+.41*j/90.
		line.append(coil*Vector3(cos(a)*r,sin(a)*r,0))
	pipe(line,.014,EDGE_,"enamel",5)
	rod(coil*Vector3(0,0,-.5),coil*Vector3(0,0,.12),.09,GILT,"enamel",12)
	band(coil.translated_local(B*-.16),.46,.3,22,-1.2,1.5,GILT_PALE)
	# Two black plates. The picture shows no further one.
	for k:int in [0,2]:
		var face:=f.rotated_local(U,PI/3.+k*TAU/3.).translated_local(Vector3(0,.88,.56))
		part(face,-B*.04,1.,1.,.08,BLACKSTONE,"stone")
		part(face,B*.02,.95,.95,.05,BLACKSTONE,"enamel")
		# Only the founding year is unambiguous in the old view of the plaque.
		letters("1955",face.translated_local(Vector3(0,.72,.056)),.42,.11,TRIM,.012)
		for j in 5:
			var width:=.6+sin(j*3.836)*.14
			part(face,Vector3(0,.58-j*.095,.048),width,.026,.008,TRIM.darkened(.25),"enamel")
		var spot:=face*Vector3(0,.523,1.381)
		t.small_lamp(spot,.618)

func plant(_f:Transform3D) -> void:
	# Mown grass inside a low whitewashed kerb and grey kerbs of the lawns
	# around the square, see tools/vremya_square.py. The round bed under the
	# clockwork follows the picture of 16.08.2011: cannas inside a ring of
	# marigolds. The panoramas of May 2025 precede the planting.
	var v:Dictionary=t.d.vremya
	var c:=Vector2(v.centre[0],v.centre[1])
	var circle:=[]
	for j in 41:
		var q:=c+Vector2.from_angle(j*TAU/40.)*float(v.island)
		circle.append([q.x,q.y])
	kerb(circle,Color(v.white),.16)
	for line:Array in v.kerbs:kerb(line,Color(v.grey),.13)
	for line:Array in v.rails:railing(line)
	for q:Array in v.lamps:street_lamp(q)

func railing(line:Array) -> void:
	# Dark tube fence about waist high, two rails and a ball on each post.
	for k in line.size()-1:
		var a:=Vector2(line[k][0],line[k][1])
		var b:=Vector2(line[k+1][0],line[k+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n:=maxi(1,roundi(a.distance_to(b)/2.1))
		for i in n+(1 if k==line.size()-2 else 0):
			var p:=a.lerp(b,float(i)/n)
			var u:=t.gy(p.x,p.y)
			rod(u-U*.25,u+U*.88,.028,IRON,"enamel",6)
			part(Transform3D(Basis.IDENTITY,u),Vector3(0,.87,0),.075,.05,.075,IRON,"enamel")
			if i==n:continue
			var q:=a.lerp(b,(i+1.)/n)
			var w:=t.gy(q.x,q.y)
			for h:float in [.34,.78]:rod(u+U*h,w+U*h,.019,IRON,"enamel",5)

func street_lamp(q:Array) -> void:
	# Slender grey tube bent over the road at the top, on two of them both ways.
	var o:=t.gy(q[0],q[1])
	obstacle(o,.11,7)
	var tint:=Color("a9aca9")
	if not t.restoring:
		rod(o-U*.3,o+U*1.7,.1,tint,"enamel",9)
		rod(o+U*1.7,o+U*6.4,.07,tint,"enamel",8)
	for k in int(q[3]):
		var f:=Transform3D(Basis(U,PI-deg_to_rad(float(q[2]))+PI*k),o)
		var line:=[]
		for i in 9:
			var a:=i/8.*1.25
			line.append(f*Vector3(0,6.35+2.9*sin(a),2.75*(1.-cos(a))))
		var tip:=Transform3D(f.basis,line[8])
		if not t.restoring:
			pipe(line,.045,tint,"enamel",7)
			part(tip,Vector3(0,-.03,.24),.22,.1,.62,Color("6c7071"),"enamel")
			part(tip,Vector3(0,-.07,.26),.16,.05,.46,tint,"lamp")
		t.lamp_pos.append(tip*Vector3(0,-.3,.26))

func kerb(line:Array,col:Color,high:float) -> void:
	if t.restoring:return
	var rng:=RandomNumberGenerator.new()
	rng.seed=line.size()
	for k in line.size()-1:
		var a:=Vector2(line[k][0],line[k][1])
		var b:=Vector2(line[k+1][0],line[k+1][1])
		var n:=maxi(1,roundi(a.distance_to(b)))
		for i in n:
			var p:=a.lerp(b,float(i)/n)
			var q:=a.lerp(b,(i+1.)/n)
			var u:=t.gy(p.x,p.y)
			var w:=t.gy(q.x,q.y)
			var x:=u.direction_to(w)
			var z:=x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),u.lerp(w,.5)),-U*.2,u.distance_to(w)-.008,.2+high,.16,col.darkened(rng.randf()*.1),"stone")

# Marigolds and red cannas share the material of the verge grass, one batch each.
func flowers(c:Vector2) -> void:
	if not t.restoring:
		for i in 32:
			var a:=i*TAU/32.
			var o:=t.gy(c.x+cos(a)*2.72,c.y+sin(a)*2.72)
			part(Transform3D(Basis(U,-a),o),-U*.15,.14,.27,.55,Color("b9b6ad"),"stone")
	if not t.mats.has("tall_grass"):
		var blade:=ShaderMaterial.new()
		blade.shader=load("res://game/sh/verge.gdshader")
		t.mats.tall_grass=blade
	var rng:=RandomNumberGenerator.new()
	rng.seed=1955
	for kind in 2:
		var many:=MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=t.shape(bloom.bind(t,kind))
		many.instance_count=230 if kind==0 else 46
		for i in many.instance_count:
			var r:=sqrt(rng.randf_range(1.9,6.6)) if kind==0 else sqrt(rng.randf_range(1.45,2.9))
			var a:=rng.randf()*TAU
			var o:=t.gy(c.x+cos(a)*r,c.y+sin(a)*r)
			many.set_instance_transform(i,Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.8,1.2)),o))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=many
		node.visibility_range_end=90.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)

static func bloom(t:Node3D,kind:int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=811+kind
	var high:=.27 if kind==0 else 1.05
	for i in 7:
		var f:=Transform3D(Basis(U,i*2.4),Vector3.ZERO)
		var h:=high*rng.randf_range(.55,.9)
		var side:=f.basis.x*(.035 if kind==0 else .07)
		var root:=-U*.04
		var tip:=f.basis.z*high*rng.randf_range(.25,.5)+U*h
		var mid:=root.lerp(tip,.5)+U*high*.1
		var tint:=Color("4c6a2c").lerp(Color("6d8238"),rng.randf())
		t.quad("tall_grass",root-side*.3,root+side*.3,mid+side,mid-side,tint,Rect2(0,0,1,1))
		t.quad("tall_grass",mid-side,mid+side,tip+side*.2,tip-side*.2,tint,Rect2(0,0,1,1))
	for i in (5 if kind==0 else 3):
		var a:=i*2.4
		var o:=Vector3(cos(a),0,sin(a))*(.1 if kind==0 else .08)+U*high*rng.randf_range(.9,1.15)
		var r:=.05 if kind==0 else .095
		var tint:=(Color("e8820e") if i%2==0 else Color("f0b41c")) if kind==0 else Color("c4201a")
		for k in 2:
			var x:=Vector3(cos(a+k*1.57),.35,sin(a+k*1.57))*r
			var y:=Vector3(-sin(a+k*1.57),.5,cos(a+k*1.57))*r
			t.quad("tall_grass",o-x-y,o+x-y,o+x+y,o-x+y,tint,Rect2(0,.9,1,.1))
