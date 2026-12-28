extends "res://game/streets/sadrieva_birches.gd"
## Krupskoy between Lermontova and Leningradskaya. Offsets follow the
## panoramas of May 2025, positive to the right of a person facing the wall.
## The camera stood closer to the east side and farther from the west one than
## the outlines on the map say, so they were scaled to a storey of 2.95 m.

const ROW := ["kr1a","kr2","kr4","kr5","kr12"]


func finish() -> void:
	# Low lattice between the lawn and the path, a taller railing behind it.
	# Distances from two panoramas of May 2025, the height is estimated.
	_railing([Vector2(-155.2,1399.),Vector2(-154.4,1426.)],.92,true)
	_railing([Vector2(-154.2,1430.),Vector2(-153.4,1452.),Vector2(-146.2,1465.),Vector2(-136.4,1478.)],.92,true)
	_railing([Vector2(-146.6,1399.),Vector2(-146.,1427.5)],1.5,false)
	_railing([Vector2(-145.9,1431.),Vector2(-145.,1454.),Vector2(-133.,1471.)],1.5,false)
	super.finish()


func _railing(line: Array,high: float,crossed: bool) -> void:
	var spots := []
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var n := maxi(1,roundi(a.distance_to(b)/2.))
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,float(j+1)/n)
			if t.world.on(p.x,p.y).r>.5 or t.world.on(q.x,q.y).r>.5:continue
			var u := t.gy(p.x,p.y)
			var v := t.gy(q.x,q.y)
			var way := v-u
			spots.append(Transform3D(Basis(way*.5,U*high,way.cross(U).normalized()),(u+v)*.5))
			t.rail(p,q)
	t.many(t.shape(_railing_span.bind(crossed)),spots,[],150.,false)


func _railing_span(crossed: bool) -> void:
	# One span two units long and one unit high, scaled in place.
	var iron := Color("23272b")
	rod(Vector3(-1,-.1,0),Vector3(-1,1.04,0),.026,iron,"enamel",6)
	for y: float in [.16,.94]:rod(Vector3(-1,y,0),Vector3(1,y,0),.016,iron,"enamel",5)
	if crossed:
		rod(Vector3(-1,.16,0),Vector3(1,.94,0),.012,iron,"enamel",5)
		rod(Vector3(-1,.94,0),Vector3(1,.16,0),.012,iron,"enamel",5)
	else:
		for i in 13:rod(Vector3(-.86+i*.143,.16,0),Vector3(-.86+i*.143,.98,0),.007,iron,"enamel",4)


func krupskoy(b: Dictionary) -> bool:
	var key: String = b.cg
	if not key in ROW:return false
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1955
	var f := street_frame(b)
	var p := footprint(b,f)
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	if key=="kr1a":
		_orange_house(b,f,p,w,d)
		return true
	home(b,f,p)
	var e := pos(f,0,0,d*.5)
	match key:
		"kr2":_red_awning(e,w)
		"kr4":
			_tiled_shop(e)
			_green_shop(f,w,d)
		"kr5":_stepped_roof(b,f,w,d)
		"kr12":_yellow_wall(e,w)
	return true


func _red_awning(e: Transform3D,w: float) -> void:
	# Blue skirting along the wall, two shops at the south end.
	var yellow := Color("d9ab4f")
	var red := Color("a92f28")
	plane(e,11.8,20.2,-1.5,3.45,yellow,"plaster",.13)
	part(e,Vector3(16.,3.25,.1),8.4,.42,.16,red,"enamel")
	for x: float in [12.05,17.05,20.05]:part(e,Vector3(x,-.6,.12),.42,3.9,.1,red,"enamel")
	window(pos(e,14.45,.95,.14),2.35,1.75,3,.0,MILK)
	entry(ground_frame(e,18.5,.13),1.35,Color("3a2622"),4,1.25,Color("6c2f2a"),false,0.,true,.9)
	# The long red awning with a sign, its small text is not legible.
	plane(e,20.2,31.6,.62,3.1,Color("ddd3bf"),"plaster",.14)
	for x: float in [24.6,27.4,30.1]:window(pos(e,x,.8,.15),1.9,1.7,2,.0,MILK)
	entry(ground_frame(e,21.7,.14),1.3,Color("2b56a8"),3,1.1,Color("2b56a8"),false,0.,false,1.)
	var n := 9
	for i in n:
		var a := PI*.5*i/n
		var b := PI*.5*(i+1)/n
		var p := e*Vector3(20.4,2.55+.85*cos(a),.06+1.05*sin(a))
		var q := e*Vector3(20.4,2.55+.85*cos(b),.06+1.05*sin(b))
		var run := e.basis.x*11.2
		t.quad("metal",q,q+run,p+run,p,red,Rect2(0,0,11.2,.2))
	for x: float in [20.4,31.6]:
		for i in n:
			var a := PI*.5*i/n
			var b := PI*.5*(i+1)/n
			t.quad("enamel",e*Vector3(x,2.55,.06),e*Vector3(x,2.55+.85*cos(a),.06+1.05*sin(a)),e*Vector3(x,2.55+.85*cos(b),.06+1.05*sin(b)),e*Vector3(x,2.55,.06),red.darkened(.15),Rect2(0,0,1,1))
			t.quad("enamel",e*Vector3(x,2.55,.06),e*Vector3(x,2.55+.85*cos(b),.06+1.05*sin(b)),e*Vector3(x,2.55+.85*cos(a),.06+1.05*sin(a)),e*Vector3(x,2.55,.06),red.darkened(.15),Rect2(0,0,1,1))
	part(e,Vector3(24.2,3.05,.95),4.6,.85,.09,Color("cf5a1e"),"enamel")
	part(e,Vector3(24.2,3.22,1.01),3.7,.4,.03,Color("e8c25a"),"enamel")


func _tiled_shop(e: Transform3D) -> void:
	# Grey tiles up to the first windows and a dark service door.
	plane(e,-12.2,-2.4,-1.6,2.5,Color("b9bab4"),"ch_tile_small",.13)
	part(e,Vector3(-7.3,2.5,.08),9.8,.12,.14,Color("8c8d88"),"enamel")
	for x: float in [-9.4,-4.6]:window(pos(e,x,.75,.14),1.7,1.35,2,.0,MILK)
	entry(ground_frame(e,-7.1,.13),1.2,Color("4a3430"),3,1.1,Color("8c8d88"),false,0.,false,1.)


func _green_shop(f: Transform3D,w: float,d: float) -> void:
	# White sheets with green fields round the north corner, a door on the
	# gable and one column of balconies above it. Panorama of May 2025.
	var white := Color("d9dcd9")
	var green := Color("2f7d50")
	var e := frame_at(f,w,d,0)
	var g := frame_at(f,w,d,3)
	if (g.origin-f.origin).dot(f.basis.x)>0.:g = frame_at(f,w,d,2)
	for q: Array in [[e,-w*.5-.14,-w*.5+15.],[g,-d*.5-.14,d*.5+.14]]:
		var h: Transform3D = q[0]
		var x0: float = q[1]
		var x1: float = q[2]
		plane(h,x0,x1,-1.6,.55,Color("3f4644"),"plaster",.135)
		plane(h,x0,x1,.55,4.3,white,"siding_wall",.13)
		part(h,Vector3((x0+x1)*.5,4.3,.08),x1-x0,.14,.18,white.darkened(.15),"enamel")
		var n := 4 if h==e else 3
		for i in n:
			var x := x0+(i+.5)*(x1-x0)/n
			if h==g and i==1:continue
			part(h,Vector3(x+(1.42 if i%2 else -1.42),1.9,.14),1.1,2.1,.03,green,"enamel")
			window(pos(h,x,2.05,.15),1.7,1.6,2,.0,MILK)
	part(g,Vector3(0,.55,.12),1.2,2.4,.08,Color("50605a"),"enamel")
	var rise := float(HOMES.kr4[3])
	var tones := [Color("8d9399"),Color("55606c"),Color("2c3cb0"),IVORY]
	for j in range(1,5):
		plane(g,-d*.5+1.,-d*.5+4.6,1.4+j*rise,1.4+(j+1)*rise,Color(HOMES.kr4[0]),"brickw",.03)
		balcony(pos(g,-d*.5+2.8,1.4+j*rise+.011,.03),3.5,tones[j-1],"vinyl" if j%2 else "closed",j==4,.966,rise)
	part(g,Vector3(0,3.02,.55),1.9,.1,1.,green,"enamel")
	var foot := ground_frame(g,0,.1)
	var climb := (g*Vector3(0,.55,.1)).y-foot.origin.y
	var steps := maxi(1,ceili(climb/.17))
	for i in steps:
		var run := .95+.3*(steps-1-i)
		part(foot,Vector3(0,climb*i/steps,run*.5),1.9,climb/steps+.01,run,CONCRETE,"stone")


func _stepped_roof(b: Dictionary,f: Transform3D,w: float,d: float) -> void:
	# Four sections, every second one stands about half a metre higher.
	var top := 1.65+2.88*5.+.45
	for x: float in [-w*.125,w*.375]:
		for i in 4:
			var span := w*.25 if i<2 else d
			var e := frame_at(pos(f,x,0,0),w*.25,d,i)
			plane(e,-span*.5,span*.5,top-.02,top+.55,Color("aaa59e"),"ch_silicate",.005)
			part(e,Vector3(0,top+.5,.03),span+.1,.13,.18,COPING,"enamel")
		flat_cap(footprint_box(pos(f,x,0,0),w*.25,d),f.origin.y+top+.52,Color(b.roof))
	# Small vents of the cellar in white frames.
	for i in 11:
		var x := -w*.5+w*(i+.5)/11.
		part(f,Vector3(x,.62,d*.5+.04),.62,.5,.05,IVORY,"enamel")
		part(f,Vector3(x,.7,d*.5+.07),.46,.34,.03,SMOKE,"enamel")


func _yellow_wall(e: Transform3D,w: float) -> void:
	# Teal belt over the ground floor, a blue line, rough stone below.
	var teal := Color("a3b8ae")
	plane(e,-w*.5,w*.5,1.3,1.95,teal,"plaster",.03)
	part(e,Vector3(0,1.18,.1),w+.1,.09,.07,Color("2f45a8"),"enamel")
	part(e,Vector3(0,4.0,.02),w+.03,.42,.05,teal,"plaster")


func _orange_house(b: Dictionary,f: Transform3D,p: PackedVector2Array,w: float,d: float) -> void:
	# No. 1A, three storeys: orange steps, ochre and pale fields above.
	var orange := Color("e0673a")
	var ochre := Color("c69c57")
	var pale := Color("cbc2ac")
	var low := .62
	var storey := 3.1
	var top := low+storey*3.+.55
	var street := [-12.6,-8.8,-5.2,-1.6,2.1,5.7,9.2,12.8]
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		watertable(e,span,low,Color("aaa79c"))
		plane(e,-span*.5,span*.5,low,top,ochre)
		# The edge of the orange field climbs in steps.
		var edges := [[-.5,-.21,3.75],[-.21,-.02,3.3],[-.02,.05,4.35],[.05,.24,3.75],[.24,.4,3.05],[.4,.5,3.55]]
		for q: Array in edges:plane(e,q[0]*span,q[1]*span,low,low+q[2],orange,"plaster",.012)
		if i<2:
			for q: Array in [[.05,.29,3.75,6.9],[-.33,-.21,3.75,6.2]]:plane(e,q[0]*span,q[1]*span,low+q[2],low+q[3],pale,"plaster",.01)
		part(e,Vector3(0,low+2.*storey+.35,.02),span+.04,.1,.07,Color("6a4038"),"enamel")
		var row: Array = street if i<2 else [-2.6,2.6]
		for x: float in row:
			for k in 3:
				if i==1 and k==0 and absf(x) in [8.8]:continue
				window(pos(e,x,low+storey*k+.82,.02),1.3,1.55,2,.0,MILK)
		if i==1:
			for x: float in [-8.8,8.8]:
				var g := ground_frame(e,x,.03)
				entry(g,1.35,Color("5a4038"),3,1.2,Color("8e8c84"),false,0.,true,1.)
				t.small_lamp(g*Vector3(0,2.7,.6),.14)
		gutter(e,span,top)
	roof(f,w,d,top,2.3,Color("6d3b38"),true,Color("cbb48c"))
	address(frame_at(f,w,d,0),"kr1a",w*.5-1.3,low+2.35)


func gutter(e: Transform3D,span: float,y: float) -> void:
	part(e,Vector3(0,y-.12,.3),span+.7,.12,.12,Color("8a4a44"),"metal")
