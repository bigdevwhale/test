extends "res://game/streets/zavarykina.gd"
## F. Engelsa, Goncharova and Mendeleeva: what stands along the two streets apart from the
## houses with models of their own. Stations and offsets agree with
## tools/north_side.py, read off panoramas of May 2025. The far sides of the
## long shed and of the blue-roofed house are assumed.

const ENGELSA := [Vector2(-184.84,183.3),Vector2(-155.32,212.35),Vector2(-130.74,236.54),Vector2(-118.03,249.05),Vector2(-85.64,280.94)]
const GONCHAROVA := [Vector2(-341.9,188.8),Vector2(-282.89,245.04),Vector2(-254.93,272.08),Vector2(-232.38,293.02),Vector2(-159.48,359.44)]
const MENDELEEVA := [Vector2(-1117.55,757.67),Vector2(-1084.32,730.08),Vector2(-968.29,612.16),Vector2(-955.95,599.6),
	Vector2(-945.08,589.06),Vector2(-788.4,431.73)]
# Concrete poles of the overhead line: station, offset. It changes sides at 230.
const POLES := [[14.,-16.],[50.5,-16.4],[88.6,-16.4],[134.,-15.6],[180.,-15.4],[230.4,-10.8],[268.,4.2],[291.5,5.6],[327.,5.6],
	[353.5,6.9],[377.,8.],[403.,8.9],[428.,9.6]]
const BLUE_ROOF := 80719924
const GAS_PIPE := Color("c9b266")
const RUST := Color("6e3f33")
const BIN_GREEN := Color("35463b")


var forest_side: RefCounted


func owns(b: Dictionary) -> bool:
	if b.has("row") and b.row.has("leso"):
		if not forest_side:forest_side=preload("res://game/streets/lesoparkovaya.gd").new(t,range_end)
		return forest_side.owns(b)
	if int(b.id)!=BLUE_ROOF:return false
	blue_roof(b)
	return true


func street() -> void:
	axis=ENGELSA
	waste()
	gas_portal()
	kiosk()
	# Rust-red railing of the yard behind no. 5.
	fence(33.4,-15.4,41.8,-15.,1.9,Color("7d3a34"))
	# Lilac and maple scrub by no. 3 and on the island between the drives.
	shrubs([[53.2,-5.8,2.1],[55.6,-7.6,2.7],[58.,-6.2,2.4],[60.4,-7.8,2.9],[62.8,-6.4,2.5],[65.2,-7.6,2.8],[67.6,-6.2,2.3],[69.8,-7.2,2.],
		[83.6,-6.,2.1],[85.2,-7.4,2.8],[86.8,-6.2,3.],[88.6,-7.,2.7],[90.,-6.2,2.1],[123.4,-6.,2.3],[126.,-6.8,2.5]])
	# Reddish tiles and low posts at the shop on the corner of Shashina.
	var bricks := preload("res://game/streets/gate_paving.gd").new(t,range_end)
	bricks.prepare(origin)
	bricks.field(114.7,118.2,9.7,34.8,Color.BLACK,116.)
	for s: float in [95.,102.5,110.]:
		var p := origin(s,6.4).origin
		obstacle(p,.08,6)
		for k in 4:rod(p+U*(-.2+k*.28),p+U*(.08+k*.28),.055,Color("2a2b2d") if k%2 else Color("d9d9d2"),"enamel",8)
	if forest_side:forest_side.finish()
	preload("res://game/streets/yanitskogo.gd").new(t,range_end).street()
	axis=GONCHAROVA
	long_shed()
	rail_line(208.6,5.4,231.,5.9,"white")
	for q: Array in [[86.4,-8.,0.]]:
		var p := origin(q[0],q[1]).origin
		rod(p-U*.2,p+U*.05,.42,Color("4b4a48"),"steel",14)
	axis=MENDELEEVA
	overhead()
	shelter()
	thicket()
	for q: Array in [[119.6,2.2,PI],[115.4,-6.4,0.],[247.2,3.2,PI],[242.8,-5.6,0.]]:
		Streets.crossing(t,origin(q[0],q[1]).rotated_local(U,PI*.5+float(q[2])))


func thicket() -> void:
	# Willow belt between the footpath and the pond: closed up to the crossing,
	# then lower clumps with the water showing between them.
	dice.seed=138102204
	var rows := []
	for k in 5:
		var s := -2.+k*.5
		while s<113.:
			rows.append([s,-25.-k*2.1+dice.randf_range(-.9,.9),dice.randf_range(4.1,4.6)*(1. if k else .72)])
			s+=dice.randf_range(1.25,1.95)
	for i in 120:
		var s := dice.randf_range(113.,224.)
		var clump := sin(s*.21)+sin(s*.083+1.3)
		if clump<-.5:continue
		rows.append([s,-dice.randf_range(24.,38.),dice.randf_range(1.,2.2)])
	for i in 40:
		rows.append([dice.randf_range(0.,224.),-dice.randf_range(41.,45.5),dice.randf_range(1.3,2.4)])
	var list := []
	for row: Array in rows:
		var size: float = row[2]
		list.append(origin(row[0],row[1]).rotated_local(U,dice.randf()*TAU).scaled_local(Vector3(size*1.25,size*dice.randf_range(.98,1.1),size*1.1)))
	if not t.hedge or not t.hedge.has_method("plant"):return
	# One habit only, the long yellow-green wands, in a lighter tone of its own.
	var spray: ArrayMesh = t.hedge.sprays[4].duplicate()
	var tone: ShaderMaterial = spray.surface_get_material(0).duplicate()
	tone.set_shader_parameter("tint",Color(1.16,1.2,.5))
	tone.set_shader_parameter("species",8)
	spray.surface_set_material(0,tone)
	t.many(spray,list,[],190.)
	t.many(t.hedge.twigs[4],list,[],26.,false)


func overhead() -> void:
	var pale := Color("b3b0a6")
	var last := []
	for row: Array in POLES:
		var f := origin(row[0],row[1])
		obstacle(f.origin,.14,6)
		rod(f.origin-U*.4,f.origin+U*8.6,.13,pale,"stone",7,.085)
		if row[0]==230.4 or row[0]==327.:
			# Strut of the corner pole.
			var foot := origin(row[0]-1.9,row[1]).origin
			obstacle(foot,.14,6)
			rod(foot-U*.4,f.origin+U*7.6,.12,pale,"stone",7,.08)
		part(f,Vector3(0.,7.9,0.),.08,.08,1.7,Color("5a5d5c"),"steel")
		var ends := []
		for q: Array in [[-.78,8.12],[.78,8.12],[0.,8.74]]:
			var p := f*Vector3(0.,q[1],q[0])
			ball(p,Vector3(.045,.07,.045),Color("d8dad4"),"enamel",6)
			ends.append(p)
		for i in last.size():
			var line := PackedVector3Array()
			var sag: float = last[i].distance_to(ends[i])*.018
			for j in 9:
				var k := j/8.
				line.append(last[i].lerp(ends[i],k)-U*sag*4.*k*(1.-k))
			pipe(line,.009,Color("33363a"),"steel",3)
		last=ends


func shelter() -> void:
	# Bus stop on the pond side: blue end wall, tan mesh and a barrel roof.
	var f := origin(84.,-12.9)
	var grey := Color("74797b")
	var blue := Color("2b57b8")
	part(f,Vector3(0.,-.3,.3),7.,.36,2.6,Color("9b978e"),"stone")
	for x: float in [-3.1,-1.03,1.03,3.1]:
		part(f,Vector3(x,0.,-.7),.08,2.35,.08,grey,"steel")
		if absf(x)>3.:part(f,Vector3(x,0.,.8),.08,2.35,.08,grey,"steel")
	var tan_ := Color("b7a37c")
	for i in 3:part(f,Vector3((i-1)*2.06,.35,-.7),1.96,1.85,.03,tan_,"metal")
	part(f,Vector3(-3.1,.15,.05),.04,2.1,1.4,blue,"metal")
	part(f,Vector3(3.1,.15,.05),.04,2.1,1.4,tan_,"metal")
	var teal := Color("3f8fa3")
	for z: float in [-.86,.96]:part(f,Vector3(0.,2.33,z),6.7,.1,.07,teal,"steel")
	var prev := Vector2(-.95,2.4)
	for i in range(1,9):
		var a := PI-PI*i/8.
		var next := Vector2(.05+1.*cos(a),2.4+.62*sin(a))
		for side: float in [0.,1.]:
			var u := Rect2(0,0,6.8,.4)
			var c := Color("56514a")
			if side<.5:t.quad("enamel",f*Vector3(-3.4,next.y,next.x),f*Vector3(-3.4,prev.y,prev.x),f*Vector3(3.4,prev.y,prev.x),f*Vector3(3.4,next.y,next.x),c,u)
			else:t.quad("enamel",f*Vector3(-3.4,prev.y,prev.x),f*Vector3(-3.4,next.y,next.x),f*Vector3(3.4,next.y,next.x),f*Vector3(3.4,prev.y,prev.x),c,u)
		prev=next
	part(f,Vector3(0.,.43,-.42),5.6,.06,.4,Color("b2623a"),"wood")
	for x: float in [-2.4,0.,2.4]:part(f,Vector3(x,0.,-.42),.06,.43,.34,grey,"steel")
	var bin_ := pos(f,-3.7,0.,1.2)
	obstacle(bin_.origin,.24,8)
	part(bin_,U*.02,.4,.62,.4,Color("c98579"),"paint")
	t.rail(Town.v2(f*Vector3(-3.1,0.,-.7)),Town.v2(f*Vector3(3.1,0.,-.7)))
	for k: float in [-3.1,3.1]:t.rail(Town.v2(f*Vector3(k,0.,-.7)),Town.v2(f*Vector3(k,0.,.75)))


func waste() -> void:
	# Five bins under a rusty frame and the box for recycling, facing the road.
	var f := origin(47.6,8.3).rotated_local(U,PI)
	var tin := Color("a9a69c")
	var yellow := Color("c79b2e")
	t.block(PackedVector2Array([Town.v2(f*Vector3(-6.2,0.,-.8)),Town.v2(f*Vector3(6.3,0.,-.8)),
		Town.v2(f*Vector3(6.3,0.,.7)),Town.v2(f*Vector3(-6.2,0.,.7))]))
	part(f,Vector3(0.,-.4,0.),12.8,.44,2.,Color("8d877c"),"stone")
	var shed_ := pos(f,-1.5,0.,0.)
	for i in 5:
		part(shed_,Vector3((i-1.5)*1.86-.93,.1,-.74),1.84,1.55,.03,tin.darkened(.05*(i%3)),"metal")
	for i in 6:
		var x := (i-2.5)*1.86
		for z: float in [-.74,.62]:part(shed_,Vector3(x,-.1,z),.06,1.95 if z<0. else 2.05,.06,RUST,"steel")
		rod(shed_*Vector3(x,1.84,-.74),shed_*Vector3(x,1.94,.62),.024,RUST,"steel",5)
	for z: float in [-.74,.62]:
		rod(shed_*Vector3(-4.65,1.88 if z<0. else 1.94,z),shed_*Vector3(4.65,1.88 if z<0. else 1.94,z),.026,RUST,"steel",5)
	part(shed_,Vector3(0.,1.66,-.7),9.3,.24,.03,yellow,"metal")
	# End wall towards no. 3: rusty sheet above, blue below.
	part(shed_,Vector3(-4.66,0.,-.06),.035,.72,1.4,Color("34429a"),"metal")
	part(shed_,Vector3(-4.66,.72,-.06),.035,1.24,1.4,Color("a4552c"),"metal")
	for i in 5:
		var g := pos(shed_,(i-2.)*1.8,.04,.02,dice.randf_range(-.1,.1))
		bin(g,BIN_GREEN if i!=2 else Color("5c7b6b"))
	var box := pos(f,4.75,0.,0.)
	for s: float in [-1.,1.]:
		var c := Color("d5841f") if s>0. else Color("3b3f98")
		part(box,Vector3(s*.76,.04,0.),1.52,1.96,1.35,c,"metal")
		for j in 2:
			part(box,Vector3(s*.76+(j-.5)*.62,1.12,.68),.42,.2,.02,Color("23242a"),"paint")
	letters("ВТОРИЧНОЕ СЫРЬЁ",pos(box,0.,1.72,.69),1.9,.13,Color("ece9df"),.008)


func bin(f: Transform3D,c: Color) -> void:
	for x: float in [-.42,.42]:
		for z: float in [-.36,.36]:
			rod(f*Vector3(x-.03,.09,z),f*Vector3(x+.03,.09,z),.09,Color("1c1d1f"),"enamel",8)
	# Tapered steel tub with a rim and ribs.
	var lo := Vector2(.5,.4)
	var hi := Vector2(.64,.5)
	for i in 4:
		var g := f.rotated_local(U,i*PI*.5)
		var a := Vector2(lo.x,lo.y) if i%2==0 else Vector2(lo.y,lo.x)
		var b := Vector2(hi.x,hi.y) if i%2==0 else Vector2(hi.y,hi.x)
		t.quad("metal",g*Vector3(-a.x,.18,a.y),g*Vector3(a.x,.18,a.y),g*Vector3(b.x,1.12,b.y),g*Vector3(-b.x,1.12,b.y),c,Rect2(0,0,1.2,1.))
		part(g,Vector3(0.,1.08,b.y+.01),b.x*2.+.06,.07,.06,c.darkened(.15),"steel")
	part(f,U*.96,1.16,.02,.9,Color("4d4943"),"stone")


func gas_portal() -> void:
	# Yellow pipe over the road between no. 3 and the shop at Shashina 6A.
	var l := origin(101.6,-4.5)
	var r := origin(101.6,5.)
	for f: Transform3D in [l,r]:
		obstacle(f.origin,.09,6)
		rod(f.origin-U*.3,f.origin+U*4.86,.065,RUST,"steel",8)
	var y := maxf(l.origin.y,r.origin.y)
	var up := y+4.95
	var low := y+2.35
	var at := func(s: float,d: float,h_: float) -> Vector3:
		var q := origin(s,d).origin
		return Vector3(q.x,h_,q.z)
	pipe(PackedVector3Array([at.call(101.6,-15.6,low),at.call(101.6,-4.7,low),at.call(101.6,-4.7,up),at.call(101.6,5.2,up),
		at.call(101.6,5.2,low),at.call(101.6,10.6,low)]),.055,GAS_PIPE,"enamel",8)
	for d: float in [-12.6,-8.6]:
		var p := origin(101.6,d).origin
		obstacle(p,.07,6)
		rod(p-U*.3,Vector3(p.x,low,p.z),.045,RUST,"steel",7)


func kiosk() -> void:
	# Pale sheet-metal annexe beside no. 5.
	var f := origin(30.4,-14.6)
	var pale := Color("c4c8c6")
	part(f,U*-.4,5.8,2.95,3.,pale,"metal")
	part(f,U*2.55,6.1,.12,3.3,Color("8f9492"),"metal")
	rect(f,5.8,3.)


func fence(s0: float,d0: float,s1: float,d1: float,h_: float,c: Color) -> void:
	var a := origin(s0,d0).origin
	var b := origin(s1,d1).origin
	var f := toward(a,b)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	var n := maxi(1,roundi(w/2.4))
	for i in n+1:
		var p := ground(f,(float(i)/n-.5)*w)
		rod(p-U*.3,p+U*(h_+.08),.04,c,"steel",6)
		if i==n:break
		var q := ground(f,(float(i+1)/n-.5)*w)
		for y: float in [.22,h_-.1]:rod(p+U*y,q+U*y,.02,c,"steel",5)
		var m := roundi(w/n/.17)
		for j in range(1,m):
			var e := p.lerp(q,float(j)/m)
			rod(e+U*.12,e+U*h_,.009,c,"steel",4)


func long_shed() -> void:
	# Rendered grey service building with a brown door in a blue frame.
	var f := origin(71.4,-20.2).rotated_local(U,PI)
	var wall := Color("8f938b")
	part(f,-U*.8,7.4,3.95,14.4,wall,"plaster")
	part(f,U*3.15,7.8,.2,14.8,Color("7c7a74"),"stone")
	rect(f,7.4,14.4)
	# The street end looks along -d in the frame of the road, +Z here is -d.
	var face := pos(f,0.,0.,-7.2,PI)
	part(face,Vector3(.5,-.1,.02),2.4,2.65,.06,Color("2f62a3"),"paint")
	part(face,Vector3(.36,-.1,.05),1.86,2.45,.06,Color("40332f"),"metal")
	var side := pos(f,3.7,0.,0.,PI*.5)
	part(side,Vector3(-3.4,-.1,.02),1.3,2.2,.06,Color("5a4a44"),"metal")


func blue_roof(b: Dictionary) -> void:
	var wall := Color("cf8450")
	var top := 5.5
	for row: Array in walls_of(b):
		var f: Transform3D = row[0]
		var w: float = row[1]
		plane(pos(f,0.,-1.5,0.),w,top+1.5,wall,"plaster")
		part(f,Vector3(0.,-1.5,.03),w+.06,2.3,.07,Color("4a3f3e"),"stone")
		part(f,Vector3(0.,top-.34,.06),w+.12,.34,.14,Color("d99b69"),"plaster")
		var n := maxi(2,roundi(w/4.2))
		for i in n:window(pos(f,((i+.5)/n-.5)*w,3.3,.03),1.25,1.35,2)
	var r: Array = b.rect
	var g := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],b.y,r[1]))
	var blue := Color("2f6fc0")
	var x: float = float(r[2])*.5+.4
	var z: float = float(r[3])*.5+.4
	var turn := 1.5
	var high := top+3.
	for i in 4:
		var h_ := g.rotated_local(U,i*PI*.5)
		var a := x if i%2==0 else z
		var c := z if i%2==0 else x
		t.quad("metal",h_*Vector3(-a,top,c),h_*Vector3(a,top,c),h_*Vector3(a-turn,high,c-turn),h_*Vector3(-a+turn,high,c-turn),blue,Rect2(0,0,a*2.,3.35))
		var tip := h_*Vector3(0.,high+.5,0.)
		t.quad("metal",h_*Vector3(-a+turn,high,c-turn),h_*Vector3(a-turn,high,c-turn),tip,tip,blue.lightened(.08),Rect2(0,0,a*2.,c))
	part(g,U*(top-.06),x*2.,.1,z*2.,Color("cfcac0"),"paint")
	for q: Array in [[-3.4,1.6],[-1.2,1.6]]:part(g,Vector3(q[0],high,q[1]),.5,1.15,.5,Color("38507a"),"metal")
