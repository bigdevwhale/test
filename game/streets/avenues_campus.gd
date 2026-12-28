extends "res://game/streets/avenues_base.gd"
## Yard between the LNT dormitories on Lenina 2 / 2A and the dam. Positions
## come from the satellite view and two photographs of 8 May 2022 from the
## opposite slope. Heights and the hidden sides are estimates.

const CONCRETE := Color("a9a59b")
const PIPEWORK := Color("b9bdbf")
const RAIL := Color("33383a")

func layout() -> void:
	substation()
	depot()
	station()
	bank()
	heating()
	cover()
	for p in [[478.2,13.2,8.3],[461.6,1.4,8.1]]:pole(p[0],p[1],p[2])
	guard([Vector2(461.2,1.9),Vector2(457.9,3.3),Vector2(452.6,2.2),Vector2(449.2,1.9)])
	guard([Vector2(449.3,12.3),Vector2(454.9,15.1),Vector2(459.6,19.3),Vector2(462.9,22.6)])

func ground(x: float,z: float,a := 0.) -> Transform3D:
	return Transform3D(Basis(U,a),t.gy(x,z))

func seat(x: float,z: float,w: float,d: float,a: float) -> Transform3D:
	# Level floor on the highest corner, with a plinth down to the slope.
	var f := ground(x,z,a)
	for sx: float in [-.5,.5]:
		for sz: float in [-.5,.5]:
			var p := f*Vector3(sx*w,0.,sz*d)
			f.origin.y=maxf(f.origin.y,t.world.ground(p.x,p.z))
	return f

func substation() -> void:
	# Low turquoise rendered cabin. The long face looks over the walk.
	var f := seat(444.2,-4.3,5.7,4.3,2.479)
	var paint := Color("83c6c4")
	var w := 5.7
	var d := 4.3
	rect(f,w,d)
	part(f,-U*.7,w+.06,.86,d+.06,Color("6f7774"),"stone")
	part(f,U*.12,w,2.72,d,paint,"plaster")
	part(f,U*2.8,w+.34,.15,d+.34,Color("b3ad9d"),"stone")
	part(f,U*2.95,w+.38,.035,d+.38,Color("6d6a65"),"stone")
	for x: float in [-1.4,1.25]:
		var q := pos(f,x,.16,-d*.5-.015,PI)
		part(q,Vector3.ZERO,1.36,2.12,.05,Color("5f9a9a"),"enamel")
		part(q,Vector3(0.,.03,.03),.03,2.05,.02,SLATE,"enamel")
		for j in 5:part(q,Vector3(-.33,1.45+j*.07,.028),.42,.032,.03,ASH,"enamel")
	# The painted scene facing the walk is too small in the photographs to
	# be read, so the wall is left plain.

func depot() -> void:
	# Brick transformer station with a blue sheet roof between the houses.
	var f := seat(381.3,64.2,7.4,6.1,-.831)
	var w := 7.4
	var d := 6.1
	rect(f,w,d)
	part(f,-U*.9,w+.09,1.05,d+.09,Color("7d7a74"),"stone")
	part(f,U*.12,w,3.15,d,Color("a8705a"),"brick")
	var roof := Color("3f76bb")
	roof.a=.8
	var y := 3.27
	var hx := w*.5+.45
	var hz := d*.5+.45
	for s: float in [-1.,1.]:
		t.quad("av_skin",f*Vector3(-s*hx,y,s*hz),f*Vector3(s*hx,y,s*hz),f*Vector3(s*1.05,y+1.12,0.),f*Vector3(-s*1.05,y+1.12,0.),roof,Rect2(0,0,w,3.2))
		t.quad("av_skin",f*Vector3(s*hx,y,s*hz),f*Vector3(s*hx,y,-s*hz),f*Vector3(s*1.05,y+1.12,0.),f*Vector3(s*1.05,y+1.12,0.),roof,Rect2(0,0,d,3.1))
	part(f,U*(y-.09),hx*2.,.09,hz*2.,Color("d9d8d2"),"enamel")
	for x: float in [-2.1,.2,2.4]:
		var q := pos(f,x,.15,-d*.5-.02,PI)
		part(q,Vector3.ZERO,1.42,2.25,.055,Color("8a9698"),"enamel")
		part(q,Vector3(0.,.03,.032),.028,2.16,.02,SLATE,"enamel")

func station() -> void:
	# The playful waiting shelter by the walk, with bench, clock and sign.
	var f := ground(451.4,-1.7,2.479)
	var ochre := Color("c08a35")
	for s: float in [-1.,1.]:
		for z: float in [-.42,.36]:
			var p := f*Vector3(s*1.02,0.,z)
			p.y=t.world.ground(p.x,p.z)
			rod(p-U*.2,Vector3(p.x,f.origin.y+2.34,p.z),.047,ochre,"enamel",8)
			obstacle(p,.07,8)
	part(f,Vector3(0.,2.32,-.03),2.42,.07,1.16,ochre,"enamel")
	part(f,Vector3(-1.02,.35,-.03),.045,1.4,.74,Color("b57b3a"),"wood")
	for j in 3:part(f,Vector3(0.,.43,-.31+j*.13),1.94,.045,.11,HONEY,"wood")
	part(f,Vector3(0.,.18,-.18),1.98,.05,.05,ochre,"enamel")
	part(f,Vector3(0.,2.39,.46),2.05,.4,.04,Color("e6e4dc"),"enamel")
	letters("ВОКЗАЛ",pos(f,-.05,2.59,.486),1.6,.27,Color("4a4f58"),.016)
	var c := f*Vector3(.62,3.02,.43)
	rod(c-f.basis.z*.05,c+f.basis.z*.05,.23,Color("4a5a78"),"enamel",22)
	rod(c+f.basis.z*.05,c+f.basis.z*.058,.2,CHALK,"enamel",22)
	rod(c+f.basis.z*.062,c+f.basis.z*.062+U*.14,.009,SLATE,"enamel",5)
	rod(c+f.basis.z*.062,c+f.basis.z*.062+f.basis.x*.1,.009,SLATE,"enamel",5)

func bank() -> void:
	# Two courses of concrete blocks hold the lawn beside the front walk.
	var a := Vector2(469.2,26.9)
	var b := Vector2(460.8,36.2)
	var n := 6
	var step := a.distance_to(b)/n
	for i in n:
		var p := a.lerp(b,(i+.5)/n)
		var f := ground(p.x,p.y,-a.direction_to(b).angle())
		var up := .44 if i<4 else .62
		part(f,-U*.6,step-.014,.6+up,.38,CONCRETE.darkened(.04*(i%3)),"stone")
		part(f,U*up,step-.01,.07,.46,CONCRETE.lightened(.12),"stone")
	t.rail(a,b)

func pole(x: float,z: float,h: float) -> void:
	# Square precast post, two brackets and a small junction box.
	var f := ground(x,z,.72)
	obstacle(f.origin,.17,8)
	part(f,-U*.4,.235,h*.5+.4,.215,CONCRETE,"stone")
	part(f,U*h*.5,.205,h*.5,.19,CONCRETE,"stone")
	for y: float in [h-.35,h-.95]:
		part(f,Vector3(0.,y,0.),1.02,.06,.07,ZINC,"steel")
		for s: float in [-1.,1.]:rod(f*Vector3(s*.45,y+.06,0.),f*Vector3(s*.45,y+.19,0.),.032,CHALK,"enamel",7)
	part(f,Vector3(0.,3.1,.15),.31,.42,.16,ZINC,"enamel")

func guard(points: Array) -> void:
	# A single low dark tube on posts around the parking bays.
	for i in points.size()-1:
		var a: Vector2=points[i]
		var b: Vector2=points[i+1]
		var n := maxi(1,roundi(a.distance_to(b)/2.4))
		var prev := Vector3.ZERO
		for j in n+1:
			var p2 := a.lerp(b,float(j)/n)
			var p := t.gy(p2.x,p2.y)
			rod(p-U*.2,p+U*.66,.029,RAIL,"enamel",7)
			if j:
				rod(prev+U*.66,p+U*.66,.029,RAIL,"enamel",7)
				rod(prev+U*.34,p+U*.34,.016,RAIL,"enamel",6)
			prev=p
		t.rail(a,b)

func heating() -> void:
	# Insulated main at first-floor height from house 2A to the workshop.
	var route := [Vector2(420.4,53.2),Vector2(410.6,44.6),Vector2(391.6,65.2),Vector2(388.4,62.3),Vector2(368.6,44.8),Vector2(362.6,51.6)]
	var line := PackedVector3Array()
	var level := t.world.ground(route[1].x,route[1].y)+4.35
	for p: Vector2 in route:
		level=maxf(level,t.world.ground(p.x,p.y)+3.9)
	for p: Vector2 in route:line.append(Vector3(p.x,level,p.y))
	for s: float in [-.19,.19]:
		for i in line.size()-1:
			var side := line[i].direction_to(line[i+1]).cross(U)*s
			rod(line[i]+side,line[i+1]+side,.125,PIPEWORK,"steel",10)
			if i:ball(line[i]+side,Vector3.ONE*.132,PIPEWORK,"steel",10)
	for i in line.size()-1:
		var n := maxi(1,roundi(line[i].distance_to(line[i+1])/7.4))
		for j in n:
			if i==0 and j==0:continue
			var p := line[i].lerp(line[i+1],float(j)/n)
			var g := t.gy(p.x,p.z)
			rod(g-U*.3,p-U*.14,.062,Color("6d716f"),"enamel",8)
			var across := line[i].direction_to(line[i+1]).cross(U)*.36
			rod(p-U*.15-across,p-U*.15+across,.045,Color("6d716f"),"enamel",6)
			obstacle(g,.09,8)

func cover() -> void:
	# Weathered slabs over the buried main, partly sunk into the lawn.
	var route := [Vector2(331.2,161.2),Vector2(347.,146.7),Vector2(366.,129.),Vector2(384.,112.4),Vector2(400.4,96.6)]
	var rng := RandomNumberGenerator.new()
	rng.seed=1760
	for i in route.size()-1:
		var a: Vector2=route[i]
		var b: Vector2=route[i+1]
		var n := roundi(a.distance_to(b)/1.49)
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var f := ground(p.x,p.y,-a.direction_to(b).angle())
			var dir := (b-a).normalized()*.7
			var rise := t.world.ground(p.x+dir.x,p.y+dir.y)-t.world.ground(p.x-dir.x,p.y-dir.y)
			f=f.rotated_local(B,atan2(rise,1.4)+rng.randf_range(-.006,.006))
			part(f,-U*.2,1.475,.245+rng.randf_range(-.006,.01),1.06,Color("bdb8ad").darkened(rng.randf_range(0.,.14)),"stone")
