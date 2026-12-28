extends "res://game/commercial.gd"
## Bicycle stand inside the timber fence. See docs/barkhat.md for the
## entrance and frontage references. Trikes are props, the third frame
## is the same rideable mesh the player uses, without a rider attached.

const Parts=preload("res://game/leisure/props.gd")
const Tour=preload("res://game/leisure/bicycle.gd")
const TURQUOISE:=Color("206b7d")
const PANEL:=Color("28667a")
const RUST:=Color("b04c37")
const FIR:=Color("805237")
const TIMBER:=Color("a66d49")
const SHADE:=Color("544335")
const RUBBER:=Color("262828")
const MESH:=Color("454844")
const SPOKE:=Color("a8a298")
const IRON:=Color("33302d")
const LEAFY:=Color("558655")
const GREY:=Color("afbbb8")
const MARIGOLD:=Color("e5c27c")
const SEAT:=Color("352e27")
const YARD:=Vector2(312.,-208.)
const TOURING:=Vector2(313.24,-204.87)

func build() -> void:
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://game/sh/avenues_tropical.gdshader")
	t.mats.tropical=cloth
	var f:=Transform3D(Basis(U,-.36),t.gy(YARD.x,YARD.y))
	rect(f,6.51,3.21)
	var trike:=make_trike()
	var rack: Array=[]
	for q in [[-2.736,2.358,1.235],[-.875,2.576,1.162]]:
		var loc:=pos(f,q[0],.0,q[1],q[2])
		loc.origin.y=t.world.ground(loc.origin.x,loc.origin.z)+.004
		rack.append(loc)
		rect(loc,.778,1.643)
	t.many(trike,rack,[],78.)
	touring_bike()
	signboard(pos(f,.306,.025,1.923))
	t.small_lamp(f*Vector3(1.183,2.245,1.871),.231)
	if t.restoring:return
	booth(f)

func touring_bike() -> void:
	var bike:=Tour.new()
	bike.name="RentalBicycle"
	bike.build(false)
	var p:=t.gy(TOURING.x,TOURING.y)
	var front:=t.world.ground(p.x-.592,p.z)
	var back:=t.world.ground(p.x+.593,p.z)
	p.y=.5*(front+back)+.003
	bike.transform=Transform3D(Basis(U,PI*.5)*Basis(R,atan2(front-back,1.185)),p)
	# Kickstand and both pedals leave with the bicycle.
	var detail:=Parts.new()
	detail.tube(Vector3(-.052,.273,.241),Vector3(-.234,.024,.357),.008,IRON,.61,.41)
	detail.box(Vector3(-.234,.018,.357),Vector3(.052,.031,.072),RUBBER,.05,.721)
	detail.node(bike,"Kickstand")
	for root: Node in [bike,bike.stem,bike.wheel_crank]:
		for child in root.get_children():
			if child is MeshInstance3D:
				child.visibility_range_end=78.
				child.visibility_range_end_margin=7.
	t.add_child(bike)

func booth(f: Transform3D) -> void:
	part(f,-U*.874,6.592,1.031,3.197,FIR,"wood")
	part(f,Vector3(0.,-.718,1.602),6.601,.887,.082,TURQUOISE,"wood")
	for i in 42:
		var color:=FIR.lightened(.067+.061*sin(17.39*i))
		part(f,Vector3((i-20.5)*.156,.156,.0),.151,.045,3.228,color,"post")
	# Low horizontal siding and diagonal braces are visible under the fabric.
	for q in [[-.0,-1.543,PI,6.516],[3.231,.0,PI*.5,3.104],[-3.231,.0,-PI*.5,3.104],
				[-1.28,1.539,.0,3.824],[2.566,1.539,.0,1.316]]:
		var side:=pos(f,q[0],0.,q[1],q[2])
		for i in 6:
			part(side,Vector3(.0,.196+.128*i,0.),q[3],.125,.089,PANEL.darkened(.032*cos(i*4.34)),"wood")
		var n:=maxi(1,roundi(q[3]/1.29))
		for j in n+1:
			var x: float=q[3]*(j/float(n)-.5)
			part(side,Vector3(x,.159,.014),.113,2.391,.12,TURQUOISE,"post")
			if j==n:continue
			var w: float=q[3]/n
			var brace:=pos(side,x+.5*w,.557,.091).rotated_local(B,atan2(.616,w)*(-1 if j%2==0 else 1))
			part(brace,-U*.034,Vector2(w,.616).length(),.067,.049,TURQUOISE,"wood")
		if q[1]<1.4:
			part(side,Vector3(.0,.94,-.071),q[3],1.456,.029,Color("c9b895"),"wood")
		else:
			var a:=side*Vector3(-q[3]*.5,.922,.118)
			var b:=side*Vector3(q[3]*.5,.922,.118)
			t.quad("tropical",a,b,b+U*1.443,a+U*1.443,Color.WHITE,Rect2(0,0,1,1))
			for j in n+1:
				for y in [.957,2.329]:
					var hook:=side*Vector3(q[3]*.975*(j/float(n)-.5),y,.128)
					ring(hook,side.basis.z,.017,.004,ALU,"steel",8,5)
					rod(hook,hook+side.basis.z*.009,.011,IRON,"steel",6)
	part(f,Vector3(.0,2.347,1.578),6.612,.149,.138,PANEL,"wood")
	part(f,Vector3(.0,2.347,-1.574),6.618,.149,.138,TURQUOISE,"wood")
	var roof:=pos(f,.0,2.679,.0).rotated_local(R,-.04)
	part(roof,U*.027,7.127,.086,4.114,SLATE,"metal")
	part(roof,-U*.047,7.033,.079,4.019,TIMBER,"wood")
	for i in 11:
		part(roof,Vector3((i-5)*.68,-.182,.0),.085,.14,4.085,FIR,"post")
	# Short string under the eave with a shallow sag between hangers.
	var last:=f*Vector3(-3.26,2.442,1.717)
	for i in 15:
		var v:=f*Vector3((i-7)*.464,2.442-.081*absf(sin(i*PI/4.)),1.717)
		if i:rod(last,v,.008,IRON,"enamel",5)
		if i%2==0:
			rod(v,v-U*.082,.025,IRON,"enamel",7)
			var profile:=PackedVector2Array([Vector2(.006,-.066),Vector2(.034,-.042),Vector2(.044,-.012),
				Vector2(.043,.021),Vector2(.028,.046),Vector2(.016,.052)])
			lathe(Transform3D(Basis.IDENTITY,v-U*.119),profile,CHALK,"lamp",9)
		last=v
	# Two chairs visible in the open doorway. Rear serving table and curtain.
	var room:=pos(f,1.276,.205,.0)
	for q in [[.0,.713,-.164],[.552,-.492,-.57]]:
		var chair:=pos(room,q[0],0.,q[1],q[2])
		for s:int in [-1,1]:
			for v:int in [-1,1]:
				part(chair,Vector3(.192*s,.0,.183*v),.024,.46 if v>0 else .914,.023,IRON,"enamel")
		for i in 3:
			part(chair,Vector3(0.,.445,(i-1)*.142),.394,.033,.138,TIMBER,"wood")
		for y in [.622,.771]:
			part(chair,Vector3(0.,y,-.18),.391,.139,.038,TIMBER,"wood")
	var table:=pos(f,-.17,.206,-.843)
	part(table,U*.702,1.87,.067,.823,FRAME,"wood")
	part(table,Vector3(.0,.396,.424),1.843,.35,.032,Color("afbc99"),"paint")
	for i in [-1,1]:
		for s in [-1,1]:
			part(table,Vector3(i*.829,.0,s*.31),.058,.721,.052,IRON,"enamel")
	part(f,Vector3(-1.689,.199,-.995),.567,1.884,.573,SHADE,"wood")

func signboard(f: Transform3D) -> void:
	f=f.rotated_local(R,-.163)
	part(f,Vector3(.29,-.117,.0),.038,1.03,.047,FIR,"post")
	part(f,Vector3(-.256,-.117,.0),.038,1.03,.047,FIR,"post")
	# The older hire notice leans sideways on the left door jamb.
	var face:=pos(f,0.,.583,.0).rotated_local(B,PI*.5)
	part(face,-U*.396,1.109,.792,.053,CHALK,"paint")
	part(face,Vector3(.018,-.302,.031),.993,.169,.012,RUST,"paint")
	letters("ГЛАВНЫЙ",pos(face,.0,.285,.044),.763,.128,RUST,.005)
	letters("ВЕЛОПРОКАТ",pos(face,.0,.129,.044),.821,.098,IRON,.005)
	letters("НАШЕГО ГОРОДА",pos(face,.0,.011,.044),.89,.084,IRON,.005)
	letters("ГОРОДСКОЙ ПЛЯЖ",pos(face,.0,-.214,.049),.781,.061,CHALK,.005)
	obstacle(f.origin,.136,7)

func make_trike() -> ArrayMesh:
	# Two step-through utility tricycles with wire baskets on both ends.
	var parts:=Parts.new()
	var front:=Vector3(.0,.346,-.547)
	var rear:=Vector3(.0,.346,.533)
	var post:=Vector3(0.,.765,.204)
	var head:=Vector3(0.,.713,-.386)
	var crank:=Vector3(0.,.276,.076)
	var rim:=Color("d4cdb9")
	for center: Vector3 in [front,rear-R*.331,rear+R*.331]:
		parts.loop(center,R,.321,.025,RUBBER,.05,.824,44,8)
		parts.loop(center,R,.298,.012,rim,.52,.368,40,5)
		parts.band(center,R,.023,.113,SPOKE,.59,.395,9)
		for j in 28:
			var a:=TAU*j/28.
			parts.tube(center+R*(.042 if j%2 else -.042),center+Vector3(.0,.29*cos(a),.29*sin(a)),.00146,SPOKE,.57,.337,4,-1.,false)
		var shield: Array=[]
		for j in 22:
			var a:float=-1.342+j*.113
			shield.append(center+Vector3(.0,.371*cos(a),.371*sin(a)))
		parts.curve(shield,.021,MESH,.31,.52,8)
		for s:int in [-1,1]:
			parts.tube(center+R*.056*s,shield[3]+R*.026*s,.0046,IRON,.42,.538,5)
			parts.tube(center+R*.056*s,shield[-3]+R*.026*s,.0046,IRON,.42,.538,5)
	parts.band(rear,R,.027,.689,MESH,.29,.492,9)
	var stem:=Vector3(.0,.978,-.344)
	parts.tube(crank,post,.021,GREY,.36,.392)
	parts.tube(post,post+U*.094,.017,ALU,.71,.312)
	parts.tube(head,stem,.014,SPOKE,.66,.29)
	parts.curve([crank,crank-Vector3(.0,.013,.104),Vector3(0,.325,-.239),Vector3(.0,.475,-.364),head],.034,GREY,.37,.352,12)
	parts.curve([post-U*.179,Vector3(0.,.359,-.087),Vector3(.0,.409,-.227),head],.024,GREY,.35,.372,10)
	parts.ellipsoid(post+U*.128,Vector3(.121,.042,.125),SEAT,.036,.68)
	parts.ellipsoid(post+U*.129-B*.09,Vector3(.053,.039,.127),SEAT,.02,.72)
	for s:int in [-1,1]:
		var dx:=R*s
		parts.tube(post,rear+.167*dx,.014,ALU,.33,.417)
		parts.tube(crank,rear+.148*dx,.019,GREY,.33,.397)
		parts.tube(front+dx*.052,head,.016,IRON,.63,.424)
		parts.curve([stem,stem+dx*.154,stem+dx*.251+U*.079,stem+dx*.302+U*.111+B*.066],.0145,SPOKE,.71,.326,9)
		parts.tube(stem+dx*.298+U*.111+B*.061,stem+dx*.311+U*.111+B*.218,.019,SEAT,.05,.719,9)
		parts.tube(stem+dx*.289+U*.113,stem+dx*.27+U*.131+B*.124,.007,ALU,.41,.38,6)
		parts.tube(crank+dx*.067,crank+dx*.067+U*.131*s,.011,IRON,.39,.472,7)
		parts.box(crank+dx*.119+U*.131*s,Vector3(.097,.032,.078),RUBBER,.1,.572)
	parts.loop(crank+R*.063,R,.085,.008,MESH,.58,.41,28,5)
	parts.curve([rear+R*.069+U*.051,crank+R*.069+U*.086],.006,IRON,.41,.51,5)
	parts.curve([rear+R*.069-U*.051,crank+R*.069-U*.086],.006,IRON,.41,.51,5)
	basket(parts,Vector3(.0,.693,-.597),.39,.284,.252)
	basket(parts,Vector3(.0,.546,.548),.517,.381,.224)
	for s:int in [-1,1]:
		parts.tube(rear+R*s*.181,rear+R*s*.226+U*.236,.012,MESH,.32,.443,6)
		parts.tube(front+R*s*.053,front+R*s*.102+U*.348,.009,MESH,.53,.409,6)
	var root:=Node3D.new()
	var node:=parts.node(root,"Utility tricycle")
	var result:=node.mesh as ArrayMesh
	result.surface_set_material(0,node.material_override)
	root.free()
	return result

func basket(k: Parts,p: Vector3,w: float,d: float,h: float) -> void:
	for i in 6:
		var r:=i/5.
		var v:=p+U*(r*h)
		var x:=R*(w*.5-.026*(1.-r))
		var z:=B*(d*.5-.028*(1.-r))
		k.curve([v-x-z,v+x-z,v+x+z,v-x+z,v-x-z],.004 if i in [0,5] else .0016,IRON,.28,.443,5)
	for s:int in [-1,1]:
		for i in 15:
			var x:=i/14.-.5
			k.tube(p+Vector3((w-.052)*x,.0,s*(d*.5-.028)),p+Vector3(w*x,h,s*d*.5),.0014,MESH,.36,.43,4,-1.,false)
		for i in 9:
			var z:=i/8.-.5
			k.tube(p+Vector3((w*.5-.026)*s,.0,(d-.056)*z),p+Vector3(w*.5*s,h,d*z),.0014,MESH,.36,.43,4,-1.,false)
	for i in 8:
		var v:=p+R*(w-.056)*(i/7.-.5)
		k.tube(v-B*(d*.5-.024),v+B*(d*.5-.024),.002,MESH,.3,.49,4,-1.,false)
