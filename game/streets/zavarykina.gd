extends "res://game/streets/gorky_street_gardens.gd"
## Zavarykina from Kutuzova over the dam to Stadionnaya: enclosure of no. 6,
## railings, the promenade square, gas pipe and the buildings at the far end.
## Stations and offsets agree with tools/zavarykina.py. Read off panoramas of
## May 2025; heights are good to about 0.2 m, hidden walls are assumed.

const LINE := [Vector2(-493.9,715.),Vector2(-528.6,682.1),Vector2(-557.5,654.7),Vector2(-584.4,628.8),
	Vector2(-677.2,539.1),Vector2(-754.4,461.),Vector2(-788.4,431.7),Vector2(-872.5,350.2),Vector2(-895.2,322.6),
	Vector2(-917.2,292.2),Vector2(-944.8,255.2),Vector2(-949.2,240.9),Vector2(-950.8,228.4)]
const Streets = preload("res://game/streets.gd")
const CAFE := 304627628
const SHEDS := [304627645,304627646]
const BRICK_HOUSE := 31149031
const GREY_HOUSE := 427812490
const TAN_BRICK := Color("c2a47f")
const ROOF_BLUE := Color("2f5596")
const WINE := Color("5d2b2a")

var axis := LINE


func origin(s: float,d: float) -> Transform3D:
	var rest := s
	for i in axis.size()-1:
		var a: Vector2 = axis[i]
		var b: Vector2 = axis[i+1]
		var l := a.distance_to(b)
		if rest<=l or i==axis.size()-2:
			var u := (b-a)/l
			var p := a+u*rest+Vector2(-u.y,u.x)*d
			var x := Vector3(u.x,0.,u.y)
			return Transform3D(Basis(x,U,x.cross(U)),t.gy(p.x,p.y))
		rest-=l
	return Transform3D.IDENTITY


func owns(b: Dictionary) -> bool:
	var id := int(b.id)
	if id==CAFE:cafe(b)
	elif id in SHEDS:shed(b)
	elif id==BRICK_HOUSE:brick_house(b)
	elif id==GREY_HOUSE:grey_house(b)
	else:return false
	return true


func street() -> void:
	enclosure()
	forecourt()
	# Both kerbs near Gorkogo.
	rail_line(196.4,-6.72,214.,-6.72,"white")
	rail_line(214.,-6.72,236.4,-6.72,"white")
	rail_line(197.4,1.15,218.,1.15,"white")
	rail_line(218.,1.15,239.4,1.15,"white")
	square()
	dam()
	if not civic_panels.is_empty():
		t.many(t.shape(panel_cast),civic_panels,[],94.,true)
	display()


func enclosure() -> void:
	# Red panel fence of no. 6: open gate, closed gate and the wicket.
	rail_line(264.4,3.,305.4,3.,"rose")
	rail_line(311.6,3.,331.6,3.05,"rose")
	rail_line(337.6,3.05,372.,3.1,"rose")
	rail_line(372.,3.1,392.6,3.2,"rose")
	leaf(origin(305.7,3.).rotated_local(U,1.75),2.3)
	leaf(origin(311.3,3.).rotated_local(U,1.32),2.2)
	# The leaves of a closed gate share one level.
	var sill := maxf(origin(334.5,3.05).origin.y,origin(337.2,3.05).origin.y)-.06
	leaf(origin(331.8,3.05),2.75,sill)
	leaf(origin(337.4,3.05).rotated_local(U,PI),2.75,sill)
	t.rail(Town.v2(origin(331.6,3.05).origin),Town.v2(origin(337.6,3.05).origin))
	# Two leaves and a wicket at the corner of the square.
	sill=maxf(origin(395.3,3.2).origin.y,origin(397.6,3.2).origin.y)-.06
	leaf(origin(392.9,3.2),2.4,sill)
	leaf(origin(397.8,3.2).rotated_local(U,PI),2.4,sill)
	leaf(origin(398.2,3.2),1.15,sill)
	for s: float in [398.,399.6]:
		var p := origin(s,3.2)
		part(p,-U*.75,.46,2.86,.46,Color("d4c3a2"),"brickw")
		part(p,U*2.11,.57,.1,.57,COPING,"stone")
	t.rail(Town.v2(origin(392.6,3.2).origin),Town.v2(origin(399.6,3.2).origin))
	# Dark slatted fence along the square and the walk by the pond.
	slats(399.6,3.4,400.6,25.,1.85)
	# Wall of the service yard at the open gate.
	var plate := origin(306.2,5.6)
	part(plate,U*.1,.1,1.55,3.6,Color("a9adae"),"metal")


func leaf(f: Transform3D,w: float,sill := INF) -> void:
	# Gate leaf hung on its left edge, stamped on both faces.
	var at := pos(f,w*.5,0.,0.)
	at.origin.y=f.origin.y if sill==INF else sill
	var red := OXIDE
	part(at,Vector3(0.,.52,0.),w-.06,1.22,.045,red,"stone")
	for y: float in [.14,.5,1.76]:part(at,Vector3(0.,y,0.),w,.055,.06,red.darkened(.12),"steel")
	for s: float in [-1.,1.]:part(at,Vector3(s*(w*.5-.03),.1,0.),.06,1.75,.06,red.darkened(.12),"steel")
	var n := maxi(3,roundi(w/.16))
	for i in n:part(at,Vector3(((i+.5)/n-.5)*w,.16,0.),.018,.38,.018,red.darkened(.2),"steel")
	civic_panels.append(pos(at,0.,1.12,-.035,PI).scaled_local(Vector3((w-.2)/2.36,1.,1.)))
	civic_panels.append(pos(at,0.,1.12,.035).scaled_local(Vector3((w-.2)/2.36,1.,1.)))


func slats(s0: float,d0: float,s1: float,d1: float,h_: float) -> void:
	var a := origin(s0,d0).origin
	var b := origin(s1,d1).origin
	var f := toward(a,b)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	var n := maxi(1,roundi(w/2.5))
	for i in n:
		var p := ground(f,((i+.5)/n-.5)*w)
		var g := Transform3D(f.basis,p)
		part(g,U*.12,w/n-.09,h_-.12,.05,Color(WINE.r,WINE.g,WINE.b,.54),"av_skin")
		part(g,Vector3(-w/n*.5,-.4,0.),.08,h_+.5,.08,WINE.darkened(.2),"steel")
		part(g,Vector3(0.,-.5,0.),w/n+.02,.62,.18,Color("8d8880"),"stone")


func forecourt() -> void:
	# In front of the main entrance of no. 2.
	rail_line(75.6,2.1,87.6,2.1,"iron")
	var green := Color("2f5a41")
	for s: float in [80.5,85.2]:
		var f := origin(s,1.7)
		obstacle(f.origin,.06,6)
		rod(f*Vector3(0.,-.2,0.),f*Vector3(0.,2.5,0.),.035,green,"steel",7)
		for k: float in [-1.,1.]:
			var arc := PackedVector3Array()
			for i in 9:
				var a := PI*i/8.
				arc.append(f*Vector3(k*(.29-.29*cos(a)),2.4+.42*sin(a)*(1. if i<5 else .85)-.12*i/8.,0.))
			pipe(arc,.018,green,"steel",6)
			ball(f*Vector3(k*.58,2.22,0.),Vector3(.09,.11,.09),Color("dcdcd4"),"enamel",8)
	# White lean-to porch with a gabled roof.
	var door_ := origin(85.4,15.45).rotated_local(U,PI)
	var pale := Color("dedcd4")
	part(door_,Vector3(0.,-.5,1.15),3.6,3.15,2.5,pale,"av_skin")
	rect(pos(door_,0.,0.,1.15),3.6,2.5)
	var face := pos(door_,0.,0.,2.4)
	doors(pos(face,-.35,.12,.05),1.25,2.15,2,FRAME)
	window(pos(face,1.15,.95,.04),.75,1.3,1)
	for k: float in [-1.,1.]:window(pos(door_,k*1.8,.95,1.15,k*PI*.5),1.7,1.3,3)
	gable(pos(door_,0.,2.62,0.),4.1,2.75,.85,Color("a7a39b"),pale)
	flight(face,2.4,.7,1,.14,Color("a39c8e"),false)
	for q: Array in [[76.6,9.],[79.2,10.4],[89.,6.4],[90.4,4.4]]:
		var pot := origin(q[0],q[1])
		obstacle(pot.origin,.42,8)
		part(pot,-U*.05,.95,.42,.95,Color("6f7f5c"),"stone")
		beds.border(pos(pot,0.,.3,0.),.0,.0,.8,.8,.1,.2)
	# Drivers see the crossing here, no paint is left on the asphalt.
	for q: Array in [[88.6,2.2],[86.2,-8.],[414.2,1.95],[411.4,-8.2]]:
		Streets.crossing(t,origin(q[0],q[1]).rotated_local(U,PI*.5))
	for q: Array in [[414.2,1.95],[411.4,-8.2]]:
		var f := origin(q[0],q[1]).rotated_local(U,PI*.5)
		for turn: float in [0.,PI]:
			var g := pos(f,0.,3.1,.034,turn)
			part(g,Vector3(0.,0.,.02),.72,.72,.02,Color("2b5ea8"),"paint")
			var top := g*Vector3(0.,.62,.036)
			t.quad("paint",g*Vector3(-.3,.14,.036),g*Vector3(.3,.14,.036),top,top,WHITE,Rect2(0,0,1,1))
			part(g,Vector3(0.,.18,.032),.36,.07,.01,Color("17191c"),"paint")


func square() -> void:
	var bricks := preload("res://game/streets/gate_paving.gd").new(t,range_end)
	bricks.prepare(origin)
	bricks.field(400.3,417.3,1.55,13.2,Color.BLACK,408.)
	bricks.field(402.6,412.4,13.2,16.4,Color.BLACK,408.)
	# Low posts at the kerb, memorial stone and a dark rail by the slope.
	for s: float in [401.6,404.4,407.2,410.,412.8,415.6]:
		var p := origin(s,1.75).origin
		obstacle(p,.09,6)
		rod(p-U*.25,p+U*.78,.055,Color("55524c"),"steel",8)
	var f := origin(417.4,13.4).rotated_local(U,-2.2)
	obstacle(f.origin,.75,8)
	part(f,-U*.5,1.9,.68,1.,Color("b6b3aa"),"stone")
	var pale := Color("e2e0d9")
	var back := pos(f,0.,.18,0.)
	# Rough stone, wider above and cut at an angle.
	var low := .62
	var c := [Vector3(-low,0.,.2),Vector3(low,0.,.2),Vector3(.82,1.42,.12),Vector3(-.7,1.72,.12)]
	var r := [Vector3(low,0.,-.2),Vector3(-low,0.,-.2),Vector3(-.7,1.72,-.1),Vector3(.82,1.42,-.1)]
	var u := Rect2(0,0,1.4,1.6)
	t.quad("stone",back*c[0],back*c[1],back*c[2],back*c[3],pale,u)
	t.quad("stone",back*r[0],back*r[1],back*r[2],back*r[3],pale,u)
	t.quad("stone",back*c[1],back*r[0],back*r[3],back*c[2],pale.darkened(.08),u)
	t.quad("stone",back*r[1],back*c[0],back*c[3],back*r[2],pale.darkened(.08),u)
	t.quad("stone",back*c[3],back*c[2],back*r[3],back*r[2],pale,u)
	part(back,Vector3(.03,.5,.185),.72,.46,.03,Color("34312f"),"enamel")
	rail_line(403.,24.6,406.2,22.2,"iron")
	rail_line(410.2,19.2,414.,16.4,"iron")
	rail_line(414.,16.4,416.4,14.6,"iron")


func dam() -> void:
	# Gas main on low supports along the foot of the verge.
	var run := PackedVector3Array()
	for i in 25:
		var s := 419.+i*6.
		var p := origin(s,12.6+.9*minf(1.,i/3.)).origin
		run.append(p+U*.42)
		if i%2==1:
			rod(p-U*.4,p+U*.3,.07,Color("8c8a83"),"steel",6)
			part(Transform3D(origin(s,0.).basis,p),U*.24,.3,.05,.4,Color("8c8a83"),"steel")
	run.insert(0,run[0]-U*.9)
	run.append(run[run.size()-1]-U*.9)
	pipe(run,.16,Color("d9bd5a"),"enamel",9)
	# Willow shoots and brush at both waterlines.
	var rows := []
	for i in 52:
		rows.append([dice.randf_range(422.,560.),dice.randf_range(15.2,19.5),dice.randf_range(1.,2.1)])
	for i in 64:
		rows.append([dice.randf_range(428.,556.),-dice.randf_range(15.5,20.5),dice.randf_range(1.,2.4)])
	for i in 12:
		rows.append([dice.randf_range(404.,420.),dice.randf_range(17.5,24.),dice.randf_range(.8,1.5)])
	for i in 14:
		rows.append([dice.randf_range(562.,646.),dice.randf_range(5.6,11.),dice.randf_range(.9,1.8)])
	for i in 9:
		rows.append([dice.randf_range(631.,646.),-dice.randf_range(10.4,13.6),dice.randf_range(.8,1.6)])
	shrubs(rows)


func walls_of(b: Dictionary) -> Array:
	# Frames of the outer walls, +Z outwards, in the order of the outline.
	var line := []
	if b.poly.is_empty():
		var r: Array = b.rect
		var x := Vector2(cos(r[4]),sin(r[4]))
		var z := Vector2(-x.y,x.x)
		for q: Array in [[-1.,-1.],[1.,-1.],[1.,1.],[-1.,1.]]:
			line.append(Vector2(r[0],r[1])+x*r[2]*.5*q[0]+z*r[3]*.5*q[1])
	else:
		for q in b.poly:line.append(Vector2(q[0],q[1]))
	t.block(PackedVector2Array(line))
	var area := 0.
	for i in line.size():area+=line[i].cross(line[(i+1)%line.size()])
	if area>0.:line.reverse()
	var out := []
	for i in line.size():
		var a: Vector2 = line[i]
		var c: Vector2 = line[(i+1)%line.size()]
		var x := Vector3(c.x-a.x,0.,c.y-a.y).normalized()
		out.append([Transform3D(Basis(x,U,x.cross(U)),Vector3((a.x+c.x)*.5,b.y,(a.y+c.y)*.5)),a.distance_to(c)])
	return out


func cafe(b: Dictionary) -> void:
	dice.seed=int(b.id)
	var h_ := 3.45
	var facing := origin(600.,0.).basis.z*-1.
	for row: Array in walls_of(b):
		var f: Transform3D = row[0]
		var w: float = row[1]
		plane(pos(f,0.,-2.2,0.),w,2.75,Color("6d5a48"),"stone")
		plane(pos(f,0.,.55,0.),w,h_-.55,TAN_BRICK,"brickw")
		part(f,Vector3(0.,.5,.03),w+.06,.1,.1,Color("8f7a62"),"stone")
		part(f,Vector3(0.,h_-.24,.06),w+.1,.22,.16,ROOF_BLUE.darkened(.1),"metal")
		var road := f.basis.z.dot(-facing)>.8
		if road and w>8.:
			entrance_wall(f,w,h_)
		elif road and w>5.:
			# Low wing with its own white door.
			var d_ := pos(f,-w*.22,0.,.02)
			doors(pos(d_,0.,.35,.05),1.05,2.15,1,Color("e9e9e6"))
			flight(d_,1.7,.6,2,.17,Color("8a8378"),false)
			gable(pos(d_,0.,2.75,0.),2.3,1.1,.95,ROOF_BLUE,Color("c9b79a"))
			var side := pos(f,w*.26,1.05,.04)
			window(side,1.2,1.55,2)
			arch(pos(side,0.,1.58,.05),.68,.42,.1,Color("7a5f48"),"brickw")
		else:
			var n := maxi(1,roundi(w/3.9))
			for i in n:
				if w<2.8:break
				window(pos(f,((i+.5)/n-.5)*w,1.05,.04),1.35,1.5,2)
	# Tall ridge across the plot, lower hip over the front wing.
	var c := origin(600.6,-36.)
	var r: Array = [c.origin.x,c.origin.z,28.6,19.4,float(b.rect[4])]
	roof(r,float(b.y)+h_-.1,3.9)
	var g := origin(599.,-20.4)
	roof([g.origin.x,g.origin.z,5.8,7.4,float(b.rect[4])],float(b.y)+h_-.45,1.5)
	var flue := origin(604.5,-31.)
	flue.origin.y=float(b.y)+h_+1.6
	part(flue,Vector3.ZERO,1.05,4.1,.85,ROOF_BLUE.darkened(.15),"metal")
	part(flue,U*4.1,1.2,.14,1.,ROOF_BLUE.darkened(.35),"metal")
	# Letters on a frame over the eaves of the south-east side.
	var sign_at := origin(592.4,-31.5).rotated_local(U,-PI*.5)
	sign_at.origin.y=float(b.y)+h_+1.7
	for x: float in [-6.8,-3.6,1.4,3.6,6.]:
		rod(sign_at*Vector3(x,-1.8,-.1),sign_at*Vector3(x,1.3,-.1),.03,IRON,"steel",5)
	# Front faces only: from the entrance and the drive the panorama shows no words above the roof.
	letters("КАФЕ",pos(sign_at,-5.2,.6,0.),3.6,1.4,Color("a03428"),0.)
	letters("Арцах",pos(sign_at,3.6,.8,0.),5.2,1.75,Color("22262d"),0.)
	terrace()


func entrance_wall(f: Transform3D,w: float,h_: float) -> void:
	var x := -w*.22
	var at := pos(f,x,0.,0.)
	# Gabled bay over the steps with a blue half-round awning.
	plane(pos(at,0.,.0,.4),4.2,h_+.2,TAN_BRICK.lightened(.06),"brickw")
	for k: float in [-1.,1.]:
		plane(pos(at,k*2.1,0.,.2,k*PI*.5),.4,h_+.2,TAN_BRICK,"brickw")
	gable(pos(at,0.,h_+.1,-4.4),5.,5.2,2.2,ROOF_BLUE,TAN_BRICK.lightened(.06))
	doors(pos(at,0.,.62,.45),1.7,2.25,2,Color("5b3b28"))
	flight(pos(at,0.,0.,.4),3.6,1.4,4,.155,Color("8a8378"),false)
	for i in 6:
		var a := PI*.5*i/6.
		var c := PI*.5*(i+1)/6.
		var y0 := 2.95+.75*cos(a)
		var y1 := 2.95+.75*cos(c)
		var z0 := .45+1.05*sin(a)
		var z1 := .45+1.05*sin(c)
		t.quad("paint",at*Vector3(-1.4,y1,z1),at*Vector3(1.4,y1,z1),at*Vector3(1.4,y0,z0),at*Vector3(-1.4,y0,z0),Color("274a86"),Rect2(0,0,2.8,.3))
	letters("Арцах",pos(at,0.,4.05,.47),2.2,.5,Color("2d2320"),.03)
	for dx: float in [-4.6,4.3,7.4]:
		if absf(x+dx)>w*.5-1.:continue
		var win := pos(f,x+dx,1.05,.04)
		window(win,1.2,1.55,2)
		arch(pos(win,0.,1.58,.05),.68,.42,.1,Color("7a5f48"),"brickw")


func terrace() -> void:
	# Brick parapet of the steps and pale marquees over the summer tables.
	var line := [Vector2(598.2,-9.7),Vector2(608.8,-9.7),Vector2(609.2,-14.6)]
	for i in 2:
		var a := origin(line[i].x,line[i].y).origin
		var b := origin(line[i+1].x,line[i+1].y).origin
		var f := toward(a,b)
		var w := Town.v2(a).distance_to(Town.v2(b))
		t.rail(Town.v2(a),Town.v2(b))
		part(f,-U*.8,w,1.75,.3,TAN_BRICK.darkened(.1),"brickw")
		part(f,U*.95,w+.1,.08,.42,Color("8c8074"),"stone")
		var n := maxi(1,roundi(w/3.4))
		for j in n+1:
			var p := Transform3D(f.basis,ground(f,(float(j)/n-.5)*w))
			part(p,-U*.5,.5,1.95,.5,Color("9b8671"),"stone")
			part(p,U*1.45,.62,.12,.62,Color("7f7468"),"stone")
	for d: float in [-24.4,-29.8,-35.2]:
		var f := origin(586.6,d)
		var white := Color("e6e6e2")
		for q: Array in [[-1.,-1.],[1.,-1.],[1.,1.],[-1.,1.]]:
			var foot := f*Vector3(q[0]*2.4,0.,q[1]*2.5)
			rod(foot-U*.4,foot+U*2.35,.04,white,"steel",6)
		for k in 4:
			var g := f.rotated_local(U,PI*.5*k)
			var top := g*Vector3(0.,3.65,0.)
			t.quad("paint",g*Vector3(-2.6,2.3,2.6),g*Vector3(2.6,2.3,2.6),top,top,white,Rect2(0,0,5.2,2.9))
			part(g,Vector3(0.,2.08,2.6),5.2,.26,.03,white.darkened(.05),"paint")
	var a := origin(583.6,-21.6).origin
	var b := origin(583.8,-38.4).origin
	var f := toward(a,b)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	for i in 7:
		var p := Transform3D(f.basis,ground(f,((i+.5)/7.-.5)*w))
		part(p,-U*.4,w/7.+.02,2.,.12,Color("8a7258"),"planks")


func roof(r: Array,top: float,rise: float,c := ROOF_BLUE) -> void:
	var f := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],top,r[1]))
	var hx: float = float(r[2])*.5+.45
	var hz: float = float(r[3])*.5+.45
	var rx := maxf(hx-hz*.9,.3)
	var l := Vector2(hz,rise).length()
	for s: float in [-1.,1.]:
		t.quad("metal",f*Vector3(-s*hx,0.,s*hz),f*Vector3(s*hx,0.,s*hz),f*Vector3(s*rx,rise,0.),f*Vector3(-s*rx,rise,0.),c,Rect2(0,0,hx*2.,l))
		var tip := f*Vector3(s*rx,rise,0.)
		t.quad("metal",f*Vector3(s*hx,0.,s*hz),f*Vector3(s*hx,0.,-s*hz),tip,tip,c,Rect2(0,0,hz*2.,l))
	# Dark underside of the eaves.
	t.quad("paint",f*Vector3(-hx,0.,-hz),f*Vector3(hx,0.,-hz),f*Vector3(hx,0.,hz),f*Vector3(-hx,0.,hz),Color("6b6a66"),Rect2(0,0,hx*2.,hz*2.))


func saddle(f: Transform3D,w: float,d: float,rise: float,c: Color,wall: Color) -> void:
	# Pitched roof along Z with closed ends and overhanging sheets.
	for s: float in [-1.,1.]:
		var g := f.rotated_local(U,PI if s<0. else 0.)
		var tip := g*Vector3(0.,rise,d*.5)
		t.quad("brickw" if rise>4. else "plaster",g*Vector3(-w*.5,0.,d*.5),g*Vector3(w*.5,0.,d*.5),tip,tip,wall,Rect2(0,0,w,rise))
		var lift := .06
		var a := g*Vector3(w*.5+.35,lift-.35*rise/(w*.5),d*.5+.45)
		var b := g*Vector3(w*.5+.35,lift-.35*rise/(w*.5),-d*.5-.45)
		var e := g*Vector3(0.,rise+lift,d*.5+.45)
		var h_ := g*Vector3(0.,rise+lift,-d*.5-.45)
		t.quad("metal",a,b,h_,e,c,Rect2(0,0,d+.9,Vector2(w*.5+.35,rise).length()))
		t.quad("paint",b,a,e,h_,Color("8a8780"),Rect2(0,0,d+.9,w*.5))
		for k: float in [-1.,1.]:
			var verge := pos(g,w*.25,rise*.5,k*(d*.5+.44))
			verge.basis=verge.basis*Basis(B,-atan2(rise,w*.5))
			part(verge,Vector3(0.,-.1,0.),Vector2(w*.5,rise).length()+.3,.17,.05,c.lightened(.25),"enamel")


func shed(b: Dictionary) -> void:
	# Small blue-roofed annexes on both sides of the summer terrace.
	for row: Array in walls_of(b):
		plane(pos(row[0],0.,-2.2,0.),row[1],4.6,TAN_BRICK.darkened(.06),"brickw")
	# The one by the spruces lies under the white cloth of the marquee.
	roof(b.rect,float(b.y)+2.4,.9,Color("e9e9e5") if int(b.id)==SHEDS[0] else ROOF_BLUE)


func brick_house(b: Dictionary) -> void:
	# Red brick with a steep gable towards the street, a lower hipped wing.
	dice.seed=int(b.id)
	var brick := Color("a5553d")
	var teal := Color("9fb9ad")
	var r: Array = b.rect
	var f := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],b.y,r[1]))
	t.block(PackedVector2Array([Town.v2(f*Vector3(-r[2]*.5,0.,-r[3]*.5)),Town.v2(f*Vector3(r[2]*.5,0.,-r[3]*.5)),
		Town.v2(f*Vector3(r[2]*.5,0.,r[3]*.5)),Town.v2(f*Vector3(-r[2]*.5,0.,r[3]*.5))]))
	var tall := pos(f,3.4,0.,0.)
	part(tall,-U*1.5,12.6,7.6,14.2,brick,"brickw")
	part(tall,-U*1.5,12.7,1.75,14.3,Color("77706a"),"stone")
	saddle(pos(tall,0.,6.05,0.),12.9,14.3,5.1,teal,brick)
	var wing := pos(f,-6.3,0.,-1.4)
	part(wing,-U*1.5,7.4,7.1,10.8,brick,"brickw")
	part(wing,-U*1.5,7.5,1.75,10.9,Color("77706a"),"stone")
	var w0 := wing.origin
	roof([w0.x,w0.z,7.4,10.8,float(r[4])],float(b.y)+5.5,2.4,teal)
	var front := pos(tall,0.,0.,7.11)
	# White triangle of cladding beside the attic windows.
	for g: Transform3D in [front,pos(tall,0.,0.,-7.11,PI)]:
		for x: float in [-4.,0.,4.]:
			for y: float in [.85,3.75]:window(pos(g,x,y,.03),1.35,1.55,2)
		for x: float in [-1.4,1.4]:window(pos(g,x,6.75,.18),.95,1.35,1)
	plane(pos(front,-4.7,3.5,.02),2.5,2.5,Color("dedfda"))
	window(pos(front,-4.7,3.75,.06),2.1,1.75,3)
	for k: float in [-1.,1.]:
		var end := pos(tall,k*6.31,0.,0.,k*PI*.5)
		for x: float in [-4.6,0.,4.6]:
			for y: float in [.85,3.75]:
				if k<0. and x!=4.6:continue
				window(pos(end,x,y,.03),1.2,1.5,2)
	for y: float in [.85,3.6]:
		window(pos(wing,0.,y,5.44),1.3,1.4,2)
		window(pos(wing,-3.74,y,1.,-PI*.5),1.3,1.4,2)
	part(tall,Vector3(-3.4,8.4,-1.),.6,3.1,.6,Color("3c8f9a"),"metal")
	# Brick garage and the pale sheet fence with a gate.
	var garage := Transform3D(Basis(U,-1.05),t.gy(-937.,231.))
	part(garage,-U*.6,9.6,3.2,5.2,brick,"brickw")
	rect(garage,9.6,5.2)
	saddle(pos(garage,0.,2.6,0.,PI*.5),5.5,9.7,.95,Color("8f9a94"),brick)
	part(garage,Vector3(4.83,.02,0.),.08,2.2,3.1,Color("c9ccca"),"metal")
	sheet([Vector2(-932.6,236.),Vector2(-927.4,245.4),Vector2(-922.8,255.8)],Color("cdd0ce"),2.)
	sheet([Vector2(-922.8,255.8),Vector2(-899.6,245.),Vector2(-902.4,223.6)],Color("a9aeac"),2.)


func grey_house(b: Dictionary) -> void:
	# One pale storey under a broad grey roof behind a grey sheet fence.
	dice.seed=int(b.id)
	var pale := Color("d9d3c4")
	for row: Array in walls_of(b):
		var f: Transform3D = row[0]
		var w: float = row[1]
		plane(pos(f,0.,-1.8,0.),w,2.3,Color("8b8680"),"stone")
		plane(pos(f,0.,.5,0.),w,2.75,pale)
		var n := maxi(1,roundi(w/3.8))
		for i in n:window(pos(f,((i+.5)/n-.5)*w,1.15,.03),1.3,1.4,2)
	var r: Array = b.rect
	var g := Transform3D(Basis(U,-float(r[4])-PI*.5),Vector3(r[0],float(b.y)+3.2,r[1]))
	saddle(g,float(r[3])+.8,float(r[2])+.1,2.5,Color("8d9a9c"),pale)
	sheet([Vector2(-922.8,255.8),Vector2(-917.6,265.6),Vector2(-908.,283.2),Vector2(-897.,277.6)],Color("9fa3a2"),2.)


func sheet(line: Array,c: Color,h_: float) -> void:
	var skin := c
	skin.a=.54
	for i in line.size()-1:
		var a: Vector3 = t.gy(line[i].x,line[i].y)
		var b: Vector3 = t.gy(line[i+1].x,line[i+1].y)
		var f := toward(a,b)
		var w := Town.v2(a).distance_to(Town.v2(b))
		t.rail(Town.v2(a),Town.v2(b))
		var n := maxi(1,roundi(w/2.5))
		for j in n:
			var p := Transform3D(f.basis,ground(f,((j+.5)/n-.5)*w))
			part(p,-U*.25,w/n+.01,h_+.25,.05,skin,"av_skin")
			part(p,Vector3(-w/n*.5,-.4,-.05),.07,h_+.35,.07,c.darkened(.35),"steel")
