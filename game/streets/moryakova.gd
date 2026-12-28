extends "res://game/streets/zavarykina.gd"
## Moryakova from Shashina to Leningradskaya: school no. 4, clipped limes,
## railings and the street side of nos. 11 and 13A. Stations and offsets agree
## with tools/moryakova.py. Read off panoramas of May 2025. The rear walls of
## the school and the plan of its forecourt are assumed.

const COURSE := [Vector2(-122.1,319.8),Vector2(-94.4,345.9),Vector2(-30.5,406.7),Vector2(8.1,443.4),
	Vector2(31.3,465.5),Vector2(58.8,491.7),Vector2(90.2,521.6),Vector2(119.4,549.4),Vector2(144.8,573.5),
	Vector2(207.7,633.3),Vector2(273.2,695.7),Vector2(299.5,720.7)]
const SCHOOL := 254907291
const OFFICE := 28944097
const BEIGE := Color("dbbc78")
const TERRACOTTA := Color("e2691f")
const SIGNAL_RED := Color("c83320")
const PALE_TILE := Color("d3d0c0")
const ROOF_BROWN := Color("5e3833")
const EMBLEM := Color("e4d7b4")
const BLACK := Color("26282b")
# Hard-pruned limes with whitewashed trunks: station, offset, height.
const LIMES := [[15.,-3.6,1.],[21.,-3.4,1.08],[27.4,-3.6,1.],[34.,-3.5,.92],[40.6,-3.6,.95],[46.6,-3.5,1.05],[52.8,-3.7,1.1],[59.4,-3.6,1.12],
	[65.8,-3.5,.95],[72.2,-3.6,.9],[79.,-3.5,1.],[85.6,-3.6,1.02],[92.2,-3.5,.95],[98.6,-3.6,.92],
	[108.8,-3.2,.85],[113.4,-3.5,1.08],[119.8,-3.6,1.1],[125.4,-3.5,1.05],[130.6,-3.3,1.],[141.,-3.8,1.08],[146.4,-4.,1.2],
	[156.6,-4.2,1.05],[162.6,-4.3,1.],[168.8,-4.2,1.08],[175.,-4.3,1.],
	[346.4,-2.6,1.],[351.7,-2.3,1.1],[359.6,-2.4,1.14],[368.3,-2.4,1.05],[374.,-2.3,.95],[380.6,-2.4,1.],[387.4,-2.3,1.05],[394.4,-2.4,1.],
	[526.,-4.1,1.],[532.2,-4.2,1.12],[539.4,-4.1,.95],[546.6,-4.2,1.],[552.4,-4.1,1.12],[558.,-4.3,1.]]

var arcs := []
var figures := []
var spheres := []


func start() -> void:
	axis=COURSE


func owns(b: Dictionary) -> bool:
	match int(b.id):
		SCHOOL:school(b)
		OFFICE:office(b)
		_:return false
	return true


func street() -> void:
	limes()
	railings()
	number_eleven()
	school_front()
	shops_front()
	verge()
	# Mast with a sign over the school crossing, as on the other end.
	for q: Array in [[460.6,-3.2,0.],[465.6,7.4,PI]]:
		Streets.crossing(t,origin(q[0],q[1]).rotated_local(U,PI*.5+float(q[2])))
	t.many(t.shape(arc_cast),arcs,[],150.,true)
	t.many(t.shape(figure_cast),figures,[],150.,true)
	t.many(t.shape(globe_cast),spheres,[],150.,true)
	if not civic_panels.is_empty():
		t.many(t.shape(panel_cast),civic_panels,[],94.,true)
	display()


func limes() -> void:
	var leaves := []
	for row: Array in LIMES:
		var p := origin(row[0],row[1]).origin
		var k: float = row[2]
		obstacle(p,.19,7)
		var bark := Color("6a5a49")
		rod(p-U*.25,p+U*1.25*k,.19*k,Color("dedbd0"),"post",9,.16*k)
		rod(p+U*1.25*k,p+U*2.6*k,.16*k,bark,"post",8,.14*k)
		var forks := 2 if dice.randf()<.62 else 1
		var turn := dice.randf()*TAU
		for i in forks:
			var out_ := Basis(U,turn+PI*i+dice.randf_range(-.3,.3)).x*(.62 if forks==2 else .12)*k
			var elbow := p+U*3.25*k+out_*.8
			var tip := p+U*(4.75+dice.randf_range(-.25,.3))*k+out_
			rod(p+U*2.5*k,elbow,.12*k,bark,"post",7,.1*k)
			rod(elbow,tip,.1*k,bark,"post",7,.06*k)
			for j in 4:
				var size := (1.15+.12*j)*k*(1. if forks==2 else 1.12)
				var at := elbow.lerp(tip,.15+.26*j)+Vector3(dice.randf_range(-.16,.16),-.32,dice.randf_range(-.16,.16))
				leaves.append(Transform3D(Basis(U,dice.randf()*TAU),at).scaled_local(Vector3(size,size*.8,size)))
		# Young shoots low on the trunk.
		for j in 3:
			var size := dice.randf_range(.72,.98)*k
			var at := p+Vector3(dice.randf_range(-.12,.12),(1.2+.52*j)*k,dice.randf_range(-.12,.12))
			leaves.append(Transform3D(Basis(U,dice.randf()*TAU),at).scaled_local(Vector3(size,size*.8,size)))
	t.many(t.hedge,leaves,[],180.)


func railings() -> void:
	for q: Array in [
			# Low rail between the bed of the school and the walk.
			[109.8,-5.2,131.8,-5.3,"xbar"],[138.2,-5.4,147.2,-5.5,"xbar"],
			# Shops of Lenina 18: rail behind the parked cars, then the lawn.
			[196.8,-9.05,206.6,-9.05,"xbar"],[226.6,-6.2,237.6,-6.1,"xbar"],
			[345.4,-3.5,366.4,-3.5,"xbar"],[368.4,-3.5,397.6,-3.5,"xbar"],
			[524.,-5.5,563.8,-5.6,"xbar"],
			[107.4,9.75,123.4,9.75,"xbar"],[133.6,8.6,148.6,8.2,"xbar"],[434.,9.4,456.,9.4,"xbar"]]:
		rail_line(q[0],q[1],q[2],q[3],q[4])
	# Bollards before the glazed entrance.
	for s: float in [209.6,212.6,215.6,218.6,221.6,224.6]:
		var p := origin(s,-8.9).origin
		obstacle(p,.08,6)
		rod(p-U*.25,p+U*.86,.05,BLACK,"steel",8)
	# Contract service banner on the last panels before Leningradskaya.
	var f := origin(561.2,-5.5)
	part(f,U*.12,4.9,.98,.03,WHITE,"enamel")
	part(f,Vector3(0.,.12,.004),4.9,.2,.032,Color("c43a35"),"enamel")
	part(f,Vector3(0.,.32,.004),4.9,.1,.032,Color("3560a8"),"enamel")
	letters("ЗАПИШИСЬ НА СЛУЖБУ",pos(f,0.,.92,.024),4.3,.2,Color("c43a35"),.01)


func number_eleven() -> void:
	# Gable with a bay on the upper floor and the covered balcony.
	var level := 4.9
	for b: Dictionary in t.d.houses:
		if int(b.id)==28943883:level=float(b.y)
	var f := origin(28.4,-12.62)
	f.origin.y=level
	var wall := Color("e3c98f")
	var high := 7.79
	var roof_ := Color("754a44")
	gable(pos(f,0.,high-.12,-4.2),7.4,4.62,2.95,roof_,wall)
	var eye := pos(f,0.,high+1.3,.44)
	rod(eye.origin,eye.origin+eye.basis.z*.05,.44,Color("9b9284"),"enamel",18)
	ring(eye.origin+eye.basis.z*.05,eye.basis.z,.46,.05,wall.darkened(.12),"paint",20,5)
	bay(pos(f,0.,4.25,0.),wall)
	var g := origin(44.8,-12.62)
	g.origin.y=level
	part(g,Vector3(0.,4.02,.5),3.,.16,1.05,Color("c9bea4"),"stone")
	part(g,Vector3(0.,4.18,.98),3.,.94,.07,Color("dcd3ba"))
	for k: float in [-1.,1.]:part(g,Vector3(k*1.47,4.18,.5),.07,3.,1.03,Color("6b4238"),"planks")
	part(g,Vector3(0.,7.1,.52),3.2,.09,1.15,roof_,"metal")
	window(pos(g,0.,5.16,.94),2.78,1.8,4)
	# Red sheets between the house and the garden of the school.
	var red := Color("a01f26")
	for i in 5:
		var p := origin(56.1+i*2.4,-11.2)
		part(p,-U*.3,2.41,2.05,.05,Color(red.r,red.g,red.b,.54),"av_skin")
		part(p,Vector3(-1.2,-.3,-.06),.07,2.1,.07,red.darkened(.3),"steel")
	t.rail(Town.v2(origin(54.8,-11.2).origin),Town.v2(origin(66.9,-11.2).origin))
	for s: float in [67.1,101.2]:
		var p := origin(s,-11.2)
		obstacle(p.origin,.3,4)
		part(p,-U*.4,.42,2.35,.42,Color("a34e38"),"brickw")
		part(p,U*1.95,.54,.1,.54,COPING,"stone")
	rail_line(67.4,-11.2,100.9,-11.2,"court")


func bay(f: Transform3D,wall: Color) -> void:
	# Three-sided oriel with a small hipped cover.
	part(f,Vector3(0.,-.35,.4),2.1,.35,.8,wall.darkened(.08))
	var c := [Vector3(-1.75,0.,0.),Vector3(-1.05,0.,.95),Vector3(1.05,0.,.95),Vector3(1.75,0.,0.)]
	for i in 3:
		var a: Vector3 = f*c[i]
		var b: Vector3 = f*c[i+1]
		var x := a.direction_to(b)
		var e := Transform3D(Basis(x,U,x.cross(U)),a.lerp(b,.5))
		var w := a.distance_to(b)
		plane(e,w,2.95,wall)
		window(pos(e,0.,.92,.03),1.45 if i==1 else .72,1.55,2 if i==1 else 1)
		var top := f*Vector3(0.,3.5,.1)
		t.quad("metal",a+U*2.93,b+U*2.93,top,top,Color("d8cdb0"),Rect2(0,0,w,1.))
	part(f,Vector3(0.,2.86,.42),2.7,.12,1.24,wall.lightened(.1))


func face(f: Transform3D,w: float,high: float,floors_: int) -> void:
	# Plain side and rear walls of the school.
	plane(pos(f,0.,-1.6,0.),w,2.35,Color("b9ae9c"),"stone")
	plane(pos(f,0.,.75,0.),w,3.35,TERRACOTTA)
	plane(pos(f,0.,4.1,0.),w,high-4.1,BEIGE)
	part(f,Vector3(0.,high-.2,.12),w+.3,.2,.3,ROOF_BROWN,"metal")
	if w<4.:return
	var n := maxi(1,roundi(w/3.1))
	for i in n:
		for k in floors_:
			window(pos(f,((i+.5)/n-.5)*w,1.65+k*3.42,.03),1.75,1.8,3)


func school(b: Dictionary) -> void:
	dice.seed=int(b.id)
	var y := float(b.y)
	var toward_ := origin(459.,0.)
	for row: Array in walls_of(b):
		var f: Transform3D = row[0]
		var w: float = row[1]
		var local := toward_.affine_inverse()*f.origin
		var street_ := f.basis.z.dot(toward_.basis.z)>.9
		if street_ and local.z>-22.:wing_face(f,w)
		elif street_ and local.z>-30. and w>60.:front_face(f,w)
		else:
			var low := local.x< -39. and local.z>-45.
			face(f,w,8.5 if low else 11.6,2 if low else 3)
	var turn := atan2(toward_.basis.x.z,toward_.basis.x.x)
	# Parts of the plan: middle, depth, size, eaves and rise.
	for q: Array in [[459.3,-36.2,79.4,18.9,11.6,3.3],[413.,-31.8,13.2,24.9,8.5,2.2],[421.2,-71.4,14.2,53.4,11.6,2.6],[463.3,-75.2,20.4,39.6,11.6,3.],[451.4,-50.6,16.4,10.6,11.6,1.8]]:
		var c := origin(q[0],q[1]).origin
		if q[3]>q[2]:roof([c.x,c.z,q[3],q[2],turn+PI*.5],y+q[4],q[5],ROOF_BROWN)
		else:roof([c.x,c.z,q[2],q[3],turn],y+q[4],q[5],ROOF_BROWN)
	var side := origin(419.6,-36.).rotated_local(U,-PI*.5)
	side.origin.y=y
	plane(pos(side,0.,8.,0.),18.,3.6,BEIGE)


func front_face(f: Transform3D,w: float) -> void:
	face(f,w,11.6,0)
	var white := PALE_TILE
	var pick := func(x: float,k: int) -> void:window(pos(f,x,1.65+k*3.42,.05),1.8,1.85,3)
	for s: float in [-1.,1.]:
		for x: float in [10.6,13.3,16.,18.7,21.4,33.6,36.2,38.4]:
			for k in 3:pick.call(s*x,k)
		plane(pos(f,s*27.3,.75,.022),9.2,10.6,white)
		for x: float in [24.3,27.3,30.3]:
			plane(pos(f,s*x,.75,.032),1.95,10.6,SIGNAL_RED)
			for k in 3:
				plane(pos(f,s*x,1.5+k*3.42,.036),1.95,2.1,white)
				pick.call(s*x,k)
		plane(pos(f,s*6.,.75,.024),5.4,10.85,white)
		plane(pos(f,s*6.3,4.1,.034),2.,7.4,SIGNAL_RED)
		for k in range(1,3):
			plane(pos(f,s*6.3,1.5+k*3.42,.038),2.,2.1,white)
			pick.call(s*6.3,k)
	# Projecting gable: pale sides, an orange middle and tall glazing.
	gable(pos(f,0.,11.45,-8.6),17.8,8.95,4.7,ROOF_BROWN,white)
	plane(pos(f,0.,.75,.04),6.6,12.2,TERRACOTTA)
	plane(pos(f,0.,11.4,.37),6.6,2.94,TERRACOTTA)
	var tip := f*Vector3(0.,11.45+4.62,.37)
	t.quad("plaster",f*Vector3(-3.3,14.33,.37),f*Vector3(3.3,14.33,.37),tip,tip,TERRACOTTA,Rect2(0,0,6.6,1.7))
	for s: float in [-1.,1.]:plane(pos(f,s*6.3,11.4,.37),2.,.92,SIGNAL_RED)
	window(pos(f,0.,5.,.07),3.7,2.5,4)
	plane(pos(f,0.,7.5,.075),3.7,.95,WHITE)
	window(pos(f,0.,8.45,.07),3.7,2.6,4)
	for x: float in [-1.15,0.,1.15]:
		var win := pos(f,x,12.75,.42)
		window(win,.66,1.25+(.3 if x==0. else 0.),1)
	var badge := pos(f,0.,11.85,.42)
	rod(badge.origin-badge.basis.z*.3,badge.origin+badge.basis.z*.02,.66,Color("5b5d50"),"enamel",22)
	ring(badge.origin+badge.basis.z*.03,badge.basis.z,.62,.05,Color("a69a68"),"enamel",22,5)
	# Stacks behind the ridge and three white dormers.
	var dark := Color("4c2d2b")
	for q: Array in [[-29.,-7.5],[-12.6,-9.],[14.6,-9.],[33.,-7.5]]:
		part(f,Vector3(q[0],12.4,q[1]),2.9,5.6,1.2,dark,"metal")
	for x: float in [-19.5,21.6]:
		var d_ := pos(f,x,12.5,-5.6)
		plane(pos(d_,0.,0.,2.01),2.1,.5,WHITE)
		gable(pos(d_,0.,.5,0.),2.7,2.,1.35,ROOF_BROWN,WHITE)
		window(pos(d_,0.,.55,2.03),.6,.6,1)



func wing_face(f: Transform3D,w: float) -> void:
	face(f,w,8.5,0)
	plane(pos(f,0.,.75,.022),5.2,8.5,PALE_TILE)
	plane(pos(f,0.,.75,.034),2.1,8.2,SIGNAL_RED)
	plane(pos(f,0.,4.05,.04),2.1,.12,PALE_TILE)
	gable(pos(f,0.,8.4,-5.),9.6,5.35,2.6,ROOF_BROWN,BEIGE)
	part(f,Vector3(0.,9.9,.36),2.2,.85,.03,dark_vent())


func dark_vent() -> Color:
	return Color("3d2a27")


func school_front() -> void:
	var s := 411.6
	while s<511.:
		if absf(s+1.25-463.2)>5.2:
			var a := origin(s,_kerb(s)).origin
			var b := origin(s+2.5,_kerb(s+2.5)).origin
			_panel(arcs,a,b,2.5)
		s+=2.5
	# Forged sections with children, books and globes along the forecourt.
	s=404.6
	var i := 0
	while s<510.:
		if absf(s+1.55-459.2)>3.2:
			_panel(figures if i%2==0 else spheres,origin(s,-8.6).origin,origin(s+3.1,-8.6).origin,3.1)
		s+=3.1
		i+=1
	# Steps, canopy on four posts, glazed doors.
	var f := origin(459.3,-26.62)
	var glass := pos(f,0.,.62,.1)
	for x: float in [-4.6,-2.3,0.,2.3,4.6]:
		if absf(x)<3.:doors(pos(glass,x,0.,0.),2.1,2.55,2)
		else:window(pos(glass,x,.2,0.),2.1,2.3,3)
	flight(pos(f,0.,0.,0.),12.4,2.6,4,.155,Color("b0aaa0"),false)
	part(f,Vector3(0.,3.55,1.45),14.8,.72,3.,Color("efeee9"),"enamel")
	for x: float in [-6.8,-3.2,3.2,6.8]:
		var p := pos(f,x,0.,2.6)
		obstacle(p.origin,.2,8)
		rod(p.origin-U*.3,p.origin+U*3.6,.17,Color("e8e6df"),"paint",10)
	for x: float in [-4.3,4.3]:
		part(f,Vector3(x,4.2,2.9),3.1,.52,.08,Color("b59a4a"),"enamel")
		part(f,Vector3(x,4.34,2.95),2.5,.16,.02,Color("5e4b22"),"enamel")
	rod(f*Vector3(0.,4.3,2.9),f*Vector3(0.,5.3,2.9),.03,ZINC_,"steel",6)
	ball(f*Vector3(0.,5.,2.9),Vector3(.42,.42,.3),Color("8fc49b"),"enamel",12)
	for x: float in [11.9,20.4]:
		var p := pos(f,x,7.4,.1)
		rod(p.origin,p*Vector3(0.,1.9,1.),.025,WHITE,"steel",6)
		for j in 3:
			var c: Color = [Color("c8352e"),Color("3357a5"),WHITE][j]
			part(p,Vector3(0.,.55+.36*j,.42+.16*j),.03,.37,.62,c,"paint")
	# Columnar thujas and low golden shrubs behind the fence.
	var green := []
	for q: Array in [[409.6,-14.4,3.6],[414.,-14.6,3.7],[419.4,-14.4,4.],[423.4,-14.2,3.4],[442.2,-13.6,4.],[443.8,-13.8,3.7],
			[467.6,-13.6,3.9],[469.2,-13.8,3.5],[490.6,-13.4,2.7],[500.,-13.6,3.8],[452.4,-13.2,2.5]]:
		var p := origin(q[0],q[1]).origin
		var h_: float = q[2]
		obstacle(p,.35,7)
		for j in 5:
			var size := 1.45*(1.-.13*j)
			green.append(Transform3D(Basis(U,dice.randf()*TAU),p+U*h_*.2*j).scaled_local(Vector3(size,size*1.25,size)))
	t.many(t.hedge,green,[],160.)
	var rows := []
	for x: float in [427.,429.6,435.4,438.,446.,448.4,454.6,472.,474.6,478.,484.,487.,494.,497.]:
		rows.append([x,-10.4+dice.randf_range(-.4,.3),dice.randf_range(.9,1.35)])
	shrubs(rows)


const ZINC_ := Color("a9adad")


func _kerb(s: float) -> float:
	# The kerb of the widened road, thirty centimetres in.
	if s<457.:return -4.2-.55*clampf((s-444.)/13.,0.,1.)
	return -5.2


func _panel(into: Array,a: Vector3,b: Vector3,length_: float) -> void:
	var f := toward(a,b)
	f.origin=a.lerp(b,.5)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	into.append(f.scaled_local(Vector3(w/length_,1.,1.)))


func arc_cast() -> void:
	# Low guard at the kerb: posts, top bar and half circles under it.
	var f := Transform3D.IDENTITY
	part(f,Vector3(-1.25,-.3,0.),.052,1.3,.052,BLACK,"steel")
	rod(Vector3(-1.25,.94,0.),Vector3(1.25,.94,0.),.024,BLACK,"steel",6)
	rod(Vector3(-1.25,.14,0.),Vector3(1.25,.14,0.),.02,BLACK,"steel",6)
	for r: Vector2 in [Vector2(1.2,.7),Vector2(.72,.42)]:
		var line := PackedVector3Array()
		for i in 13:
			var a := PI*i/12.
			line.append(Vector3(-cos(a)*r.x,.14+sin(a)*r.y,0.))
		pipe(line,.015,BLACK,"steel",5)
	rod(Vector3(0.,.14,0.),Vector3(0.,.94,0.),.014,BLACK,"steel",5)


func _section() -> void:
	# Post, sagging top bar and thin uprights of the high fence.
	var f := Transform3D.IDENTITY
	part(f,Vector3(-1.55,-.35,0.),.1,2.2,.1,BLACK,"steel")
	part(f,Vector3(-1.55,1.85,0.),.15,.05,.15,BLACK,"steel")
	var line := PackedVector3Array()
	for i in 11:
		var u := i/5.-1.
		line.append(Vector3(u*1.55,1.28+.4*u*u,0.))
	pipe(line,.022,BLACK,"steel",6)
	rod(Vector3(-1.55,.2,0.),Vector3(1.55,.2,0.),.022,BLACK,"steel",6)
	for i in 13:
		var u := (i+1)/7.-1.
		var top := .44 if absf(u)<.78 else 1.28+.4*u*u
		rod(Vector3(u*1.55,.2,0.),Vector3(u*1.55,top,0.),.01,BLACK,"steel",4)
	var low := PackedVector3Array()
	for i in 9:
		var a := PI*i/8.
		low.append(Vector3(-cos(a)*1.2,.2+sin(a)*.24,0.))
	pipe(low,.012,BLACK,"steel",4)


func figure_cast() -> void:
	# Two children beside an open book.
	_section()
	var f := Transform3D.IDENTITY
	for s: float in [-1.,1.]:
		var q := Vector3(s*.92,.5,0.)
		rod(q+Vector3(0.,.84,-.02),q+Vector3(0.,.84,.02),.13,EMBLEM,"enamel",12)
		part(f,q+Vector3(0.,.28,0.),.17,.44,.035,EMBLEM,"enamel")
		for k: float in [-1.,1.]:
			rod(q+Vector3(k*.05,.3,0.),q+Vector3(k*.13,-.02,0.),.035,EMBLEM,"enamel",5)
			rod(q+Vector3(k*.06,.66,0.),q+Vector3(k*.27,.52+.24*float(k==s),0.),.03,EMBLEM,"enamel",5)
		var leaf_ := Transform3D(Basis(B,s*.16),Vector3(s*.25,.72,0.))
		part(leaf_,Vector3(0.,0.,0.),.47,.42,.035,EMBLEM.lightened(.12),"enamel")
	for y: float in [.62,1.2]:rod(Vector3(-1.2,y,-.02),Vector3(1.2,y,-.02),.009,BLACK,"steel",4)


func globe_cast() -> void:
	# A globe on an open book.
	_section()
	var f := Transform3D.IDENTITY
	ring(Vector3(0.,1.08,0.),B,.36,.028,EMBLEM,"enamel",22,5)
	for q: Array in [[-.12,1.16,.27,.2],[.14,1.02,.2,.24],[-.08,.88,.15,.14],[.16,1.26,.14,.1]]:
		part(f,Vector3(q[0],q[1]-.05,0.),q[2],q[3],.03,EMBLEM,"enamel")
	for s: float in [-1.,1.]:
		var page := Transform3D(Basis(B,s*.2),Vector3(s*.4,.5,0.))
		part(page,Vector3.ZERO,.84,.15,.035,EMBLEM.lightened(.1),"enamel")


func shops_front() -> void:
	# Litter bins by the bollards and the parking of 13A.
	for q: Array in [[214.4,-9.6],[352.6,-7.4],[457.,-7.8]]:
		var p := origin(q[0],q[1])
		obstacle(p.origin,.2,7)
		rod(p.origin-U*.05,p.origin+U*.62,.2,Color("4c5254"),"steel",10)


func verge() -> void:
	# Iris and grass by the bed of the school, garden brush under no. 11.
	var rows := []
	for i in 17:
		var s := 109.8+i*1.3
		rows.append([s,-1.65+dice.randf_range(-.12,.12),dice.randf_range(.34,.5)])
	for s: float in [17.4,18.8,20.4,24.6,31.4,33.4,35.4,38.,40.4,43.,46.2,48.4,50.6,52.8]:
		rows.append([s,-11.4+dice.randf_range(-.35,.35),dice.randf_range(1.7,2.5) if s<36. else dice.randf_range(1.2,1.7)])
	for s: float in [528.4,530.,546.2,548.]:
		rows.append([s,-12.6,dice.randf_range(.9,1.6)])
	shrubs(rows)


func office(b: Dictionary) -> void:
	# No 13A: two storeys in beige and brown render behind a tiled car park.
	dice.seed=int(b.id)
	var tan := Color("cdb491")
	var brown := Color("7d5546")
	var toward_ := origin(116.,0.)
	for row: Array in walls_of(b):
		var f: Transform3D = row[0]
		var w: float = row[1]
		plane(pos(f,0.,-1.4,0.),w,3.1,Color("8d5a48"),"brickw")
		plane(pos(f,0.,1.7,0.),w,5.9,tan)
		part(f,Vector3(0.,7.4,.05),w+.1,.4,.16,brown,"metal")
		var n := maxi(2,roundi(w/3.7))
		var front := f.basis.z.dot(-toward_.basis.z)>.9
		for i in n:
			var x := ((i+.5)/n-.5)*w
			plane(pos(f,x,1.7,.02),2.5,5.6,brown)
			window(pos(f,x,4.75,.05),1.9,1.75,3)
			if not front or i!=n/2:window(pos(f,x,1.25,.05),1.9,1.75,3)
		if front:
			var x := (floorf(n*.5)+.5)/n*w-.5*w
			doors(pos(f,x,.3,.08),1.7,2.3,2,Color("d6d2c8"))
			flight(pos(f,x,0.,.04),2.8,1.3,2,.15,Color("9b9386"),false)
			part(f,Vector3(x,2.95,.8),3.,.12,1.6,brown,"metal")
	var r: Array = b.rect
	var top := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],float(b.y)+7.55,r[1]))
	part(top,Vector3.ZERO,float(r[2])-.1,.12,float(r[3])-.1,Color("6d6c6c"),"stone")
