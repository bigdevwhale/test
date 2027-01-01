extends "res://game/civic.gd"
## Rescue boat at the swimming lane. Alpha is a tag for the surface finish.
## One local mesh keeps the mooring, the motor and the grab lines together.
const MAT:="rescue_craft"
const TUBE:=Color("526056ff")
const PATCH:=Color("364340ff")
const RUBBER:=Color("242e31ff")
const TAPE:=Color("df562884")
const WHITE:=Color("e7ddbc84")
const ROPE:=Color("d4ba8431")
const CLOTH:=Color("d99a595a")
const IRON:=Color("647072cc")
const CHROME:=Color("adbabacc")
const COAT:=Color("25292f84")

func place(f:Transform3D)->void:
	var v:=ShaderMaterial.new()
	v.shader=preload("res://game/sh/rescue_craft.gdshader")
	v.set_shader_parameter("rubber",t.world.tex.aggregate)
	v.set_shader_parameter("ripple",t.world.tex.noise_tex)
	v.set_shader_parameter("seat_wood",preload("res://tex/rough_wood_d.jpg"))
	t.mats[MAT]=v
	var craft:=t.put(t.shape(hull),f,v)
	craft.extra_cull_margin=.19
	craft.visibility_range_end=272.

func hull()->void:
	var f:=Transform3D.IDENTITY
	for side:float in [-1.,1.]:
		collar(side)
	# Keel and the watertight floor stand clear of the surface.
	part(f,Vector3(.0,-.214,.0),1.297,.213,3.151,PATCH,MAT)
	for j in 9:
		part(f,Vector3(.0,-.004,1.372-.332*j),1.273,.043,.326,Color("696b60ff"),MAT)
	for j in 18:
		part(f,Vector3((j-8.5)*.064,.037,.03),.023,.009,2.947,RUBBER,MAT)
	# The tube rises at the bow. Close the narrowing underside under it,
	# including the side triangles that are visible across the water.
	var outer:=Vector3(.644,.035,-1.47)
	for i in range(1,11):
		var a:=i*.1
		var point:=Vector3(.644-.41*a*a,.035+.121*a,-1.47-.526*a)
		var rear:=Vector3(-outer.x,outer.y,outer.z)
		var nose:=Vector3(-point.x,point.y,point.z)
		var uv:=Rect2(.0,.0526*i,outer.x*2.,.0526)
		t.quad(MAT,rear,outer,point,nose,PATCH,uv)
		for s:float in [-1.,1.]:
			var p:=Vector3(s*outer.x,outer.y,outer.z)
			var q:=Vector3(s*point.x,point.y,point.z)
			var keel:=Vector3(.0,-.093+a*.12,point.z)
			var tail:=Vector3(.0,-.105+a*.12,outer.z)
			if s>.0:t.quad(MAT,tail,keel,q,p,TUBE,uv)
			else:t.quad(MAT,tail,p,q,keel,TUBE,uv)
		outer=point
	for z in [.774,-.542]:
		for s:float in [-1.,1.]:
			part(f,Vector3(.562*s,.114,z),.14,.074,.376,PATCH,MAT)
			part(f,Vector3(.566*s,.186,z),.07,.062,.357,IRON,MAT)
		part(f,Vector3(.0,.181,z),1.21,.056,.317,CLOTH,MAT)
		for s:float in [-1.,1.]:
			rod(Vector3(-.591,.207,z+s*.158),Vector3(.591,.207,z+s*.158),.016,CLOTH,MAT,9)
			part(f,Vector3(.0,.117,z+s*.123),1.11,.064,.03,RUBBER,MAT)
	# A tethered life ring on the forward thwart.
	var centre:=Vector3(-.137,.321,-.562)
	ring(centre,U,.271,.086,TAPE,MAT,48,13)
	for j in 4:
		var loop:=PackedVector3Array()
		for k in 6:
			var a:=j*PI*.5+.32+k*.072
			loop.append(centre+Vector3(cos(a),0,sin(a))*.271)
		pipe(loop,.091,WHITE,MAT,13)
	ring(centre,U,.366,.009,ROPE,MAT,44,7)
	for z in [-.941,-.196]:
		rod(Vector3(-.172,.338,z),Vector3(-.143,.338,z),.019,TAPE,MAT,8)
	# Grab handle and tow eye at the prow.
	rod(Vector3(0,.35,-2.163),Vector3(0,.35,-2.231),.092,PATCH,MAT,15)
	ring(Vector3(0,.349,-2.265),R,.054,.009,CHROME,MAT,18,8)
	part(f,Vector3(.0,-.083,1.49),1.19,.419,.072,CLOTH,MAT)
	part(f,Vector3(.0,.323,1.49),1.19,.028,.081,COAT,MAT)
	outboard()

func collar(side:float)->void:
	# Two swept tubes converge at the nose. A rubbing strake and seam tapes
	# follow the curved part at the same radius as the straight side.
	var x:=.791*side
	var path:=PackedVector3Array([Vector3(x,.129,1.679),Vector3(x,.129,.171),Vector3(x,.129,-.982)])
	var strake:=PackedVector3Array([Vector3(x+side*.263,.132,1.679),Vector3(x+side*.263,.135,-.982)])
	for i in range(1,19):
		var a:=PI*.5*i/18.
		var dir:=Vector3(side*cos(a),0,-sin(a))
		var p:=Vector3(x*cos(a),.129+.203*pow(sin(a),2),-.982-.984*sin(a))
		path.append(p)
		strake.append(p+dir*.266)
	pipe(path,.266,TUBE,MAT,26)
	pipe(strake,.029,RUBBER,MAT,9)
	pipe(PackedVector3Array([Vector3(x+side*.282,.139,1.67),Vector3(x+side*.282,.139,-1.03)]),.009,IRON,MAT,7)
	var stern:=Vector3(x,.129,1.679)
	ball(stern,Vector3.ONE*.265,TUBE,MAT,20)
	rod(stern+B*.233,stern+B*.271,.13,PATCH,MAT,24,.083)
	ring(stern+B*.038,B,.26,.013,RUBBER,MAT,34,8)
	var last:=Vector3.ZERO
	for j in 5:
		var z:=1.52-j*.622
		var point:=Vector3(x,.129,z)
		if j in [0,2,4]:
			rod(point-B*.054,point+B*.054,.269,TAPE,MAT,28)
			for s:float in [-1.,1.]:ring(point+B*s*.054,B,.27,.005,RUBBER,MAT,29,6)
		var pin:=point+U*.242+R*side*.088
		var a:=Vector3(.33*side,.944,.0)
		rod(pin-a*.031,pin+a*.012,.086,PATCH,MAT,16,.061)
		rod(pin+a*.012,pin+a*.03,.042,COAT,MAT,13)
		var grip:=pin+a*.049
		ring(grip,B,.032,.009,IRON,MAT,17,7)
		if j>0:
			var rope:=PackedVector3Array()
			for k in 11:
				var u:=float(k)/10.
				var wave:=sin(u*PI)
				rope.append(last.lerp(grip,u)+Vector3(side*.1,-.086,0)*wave)
			pipe(rope,.012,ROPE,MAT,7)
		last=grip
	# An oar secured along the inner wall.
	var xb:=x-.176*side
	rod(Vector3(xb,.369,1.357),Vector3(xb,.369,-.746),.021,CHROME,MAT,12)
	rod(Vector3(xb,.369,1.389),Vector3(xb,.369,1.168),.028,RUBBER,MAT,12)
	var blade:=Transform3D(Basis(R,-PI*.5),Vector3(xb,.369,-.746))
	blade=blade.scaled_local(Vector3(1.,1.,.211))
	lathe(blade,PackedVector2Array([Vector2(.024,0),Vector2(.045,.037),
		Vector2(.079,.096),Vector2(.09,.17),Vector2(.085,.341),Vector2(.064,.395),
		Vector2(.014,.404)]),COAT,MAT,14)
	for z in [.821,-.43]:
		ring(Vector3(xb,.369,z),B,.028,.009,RUBBER,MAT,16,7)
		var lock:=Vector3(xb,.369,z)
		var anchor:=lock+Vector3(.061*side,-.068,.0)
		rod(anchor,lock-R*(.004*side)-U*.022,.022,IRON,MAT,9)
		rod(anchor,anchor-U*.028,.066,PATCH,MAT,13)

func outboard()->void:
	var f:=Transform3D.IDENTITY
	for sign_:float in [-1.,1.]:
		part(f,Vector3(.097*sign_,.178,1.58),.073,.219,.246,IRON,MAT)
		var axis:=Vector3(.095*sign_,.294,1.398)
		rod(axis,axis+B*.216,.022,CHROME,MAT,11)
		rod(axis-U*.068,axis+U*.068,.012,IRON,MAT,9)
	part(f,Vector3(.0,-.32,1.758),.16,.83,.249,COAT,MAT)
	rod(Vector3(.0,.31,1.76),Vector3(.0,.533,1.76),.112,IRON,MAT,15,.169)
	var tr:=f.translated_local(B*1.759).scaled_local(Vector3(.938,1.,1.38))
	lathe(tr,PackedVector2Array([Vector2(.127,.481),Vector2(.229,.51),
		Vector2(.241,.536),Vector2(.249,.634),Vector2(.234,.769),
		Vector2(.193,.817),Vector2(.144,.832),Vector2(.006,.839)]),COAT,MAT,28)
	for trim in [[.551,.246,.017,RUBBER],[.624,.249,.016,TAPE],[.657,.248,.007,WHITE]]:
		var v:=PackedVector3Array()
		for k in 42:
			var a:=k*TAU/41.
			v.append(tr*Vector3(cos(a)*trim[1],trim[0],sin(a)*trim[1]))
		pipe(v,trim[2],trim[3],MAT,8)
	for s:float in [-1.,1.]:
		for j in 5:
			var p:=Vector3(s*.219,.713,1.67+j*.049)
			rod(p-U*.019,p+U*.021-B*.017,.008,RUBBER,MAT,6)
	var arm:=Vector3(.227,.512,1.273)
	rod(Vector3(.144,.442,1.674),arm,.029,IRON,MAT,11)
	rod(arm,arm-B*.233,.034,COAT,MAT,13)
	for j in 9:ring(arm-B*(.06+j*.018),B,.034,.003,RUBBER,MAT,16,6)
