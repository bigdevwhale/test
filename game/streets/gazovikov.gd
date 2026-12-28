extends "res://game/streets/novo_entrance.gd"
## Gazovikov: brick piers with brown sheets, the wrought fence of no. 4 and
## the gas pipe on tall posts over the lane. Panoramas av_s1134n0 to n12 and
## r106 to r109, posts and lengths are estimated.

const GZ_A := Vector2(-272,2313)
const GZ_U := Vector2(.8066,-.5911)
const GZ_N := Vector2(.5911,.8066)
const GZ_PIPE := Color("c9ae4a")


func _gz(s: float,n: float) -> Vector2:
	return GZ_A+GZ_U*s+GZ_N*n


const GZ_ROAD := [Vector2(-270.5,2312),Vector2(-215,2272),Vector2(-175,2242.5),Vector2(-148,2221),Vector2(-112,2196),Vector2(-99,2186),Vector2(-91,2177)]


func finish() -> void:
	gravel(GZ_ROAD,4.9)
	# No. 5: stone up to the fence, forged gate under an arch (av_s1134n1).
	gravel([_gz(35.,-4.),_gz(43.,-4.2),_gz(52.,-4.2),_gz(62.,-4.)],3.2,0.,.75)
	_gz_gate(_gz(49.,-6.),4.)
	_gz_porch_12()
	_gz_canopy_9()
	var yellow := Color("dcc78e")
	var orange := Color("d6a066")
	var peach := Color("cda06c")
	var brown := Color("54322c")
	# No. 10 with the open drive to its garage, no. 12, no. 7 on the corner.
	_gz_piers([_gz(138.6,5.6),_gz(150.2,5.6)],yellow,brown,1.35)
	_gz_piers([_gz(157.4,5.6),_gz(167.4,5.6)],orange,brown,1.45)
	_gz_piers([_gz(174.6,5.4),_gz(180.,5.4)],orange,brown,1.45)
	_gz_piers([_gz(150.,-31.),_gz(150.,-7.4),_gz(169.,-7.4)],peach,brown,1.7)
	# No. 9: orange piers, wooden gate on the left.
	_gz_piers([_gz(180.,-6.6),_gz(184.,-6.6)],Color("b5583a"),Color("3f3634"),1.6)
	_gz_piers([_gz(188.6,-6.6),_gz(202.,-6.6)],Color("b5583a"),Color("b98a3a"),1.6)
	_sheets([_gz(184.2,-6.6),_gz(188.4,-6.6)],1.7,Color("9a6a3c"))
	_gz_wrought(_gz(40.,5.4),_gz(56.4,5.4))
	_gz_pipe()
	super.finish()


func _gz_piers(points: Array,brick: Color,sheet: Color,high: float) -> void:
	for j in points.size()-1:
		var a: Vector2 = points[j]
		var b: Vector2 = points[j+1]
		var n := maxi(1,roundi(a.distance_to(b)/2.7))
		for i in n+1:
			var p := a.lerp(b,float(i)/n)
			var g := t.gy(p.x,p.y)
			var f := Transform3D(Basis(U,-(b-a).angle()),g)
			part(f,Vector3(0,-.3,0),.38,high+.55,.38,brick,"brickw")
			part(f,Vector3(0,high+.25,0),.48,.07,.48,Color("5a4038"),"metal")
			if i==n:break
			var q := a.lerp(b,(i+1.)/n)
			var h := t.gy(q.x,q.y)
			var x := g.direction_to(h)
			var z := x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),(g+h)*.5),Vector3(0,-.4,0),g.distance_to(h)-.3,.62,.24,Color("a7a195"),"stone")
		_sheets([a,b],high,sheet)


func _gz_wrought(a: Vector2,b: Vector2) -> void:
	var dark := Color("26272a")
	var n := 6
	for i in n:
		var p := a.lerp(b,float(i)/n)
		var q := a.lerp(b,(i+1.)/n)
		var g := t.gy(p.x,p.y)
		var h := t.gy(q.x,q.y)
		var x := g.direction_to(h)
		var z := x.cross(U).normalized()
		part(Transform3D(Basis(x,z.cross(x),z),(g+h)*.5),Vector3(0,-.4,0),g.distance_to(h),.7,.22,Color("a7a195"),"stone")
		part(Transform3D(Basis(U,-(b-a).angle()),g),Vector3(0,0,0),.09,1.75,.09,dark,"enamel")
		for y: float in [.42,1.3]:rod(g+U*y,h+U*y,.016,dark,"enamel",4)
		for k in 12:
			var s := (k+.5)/12.
			var m := g.lerp(h,s)
			rod(m+U*.4,m+U*(1.3+.22*sin(PI*s)),.009,dark,"enamel",4)
	t.rail(a,b,minf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)-.2,maxf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)+1.6)


func _gz_line(points: Array,c: Color,wide: float) -> void:
	for i in points.size()-1:rod(points[i],points[i+1],wide,c,"enamel",7)


func _gz_pipe() -> void:
	# Low along the south side, high over the mouth of the yards at no. 18.
	var post := Color("4a3630")
	var line: Array[Vector3] = []
	for s: float in [10.,20.,30.,40.,52.,64.,76.,88.,100.]:
		var p := _gz(s,4.7)
		var g := t.gy(p.x,p.y)
		rod(g-U*.3,g+U*2.3,.045,post,"enamel",6)
		line.append(g+U*2.35)
		obstacle(g,.06,5)
	_gz_line(line,GZ_PIPE,.04)
	var a := _gz(103.,4.6)
	var b := _gz(116.,-5.4)
	var e := _gz(131.,4.6)
	var ga := t.gy(a.x,a.y)
	var gb := t.gy(b.x,b.y)
	var ge := t.gy(e.x,e.y)
	for g: Vector3 in [ga,gb,ge]:
		rod(g-U*.3,g+U*5.2,.07,post,"enamel",7)
		obstacle(g,.09,6)
	_gz_line([line[-1],ga+U*2.4,ga+U*5.2,gb+U*5.2,gb+U*2.4],GZ_PIPE.darkened(.25),.05)
	_gz_line([ga+U*3.2,ge+U*3.2],GZ_PIPE,.05)
	rod(ga.lerp(ge,.3)+U*3.2,ga.lerp(ge,.68)+U*3.2,.08,Color("232323"),"enamel",8)
	# Lagged heating pipe along the foot of the fence of no. 6.
	for s: float in [66.,72.,78.,84.]:
		var p := _gz(s,5.6)
		var q := _gz(s+5.,5.6)
		rod(t.gy(p.x,p.y)+U*.45,t.gy(q.x,q.y)+U*.45,.1,Color("2b2a29"),"enamel",8)
		part(Transform3D(Basis(U,.6324),t.gy(p.x,p.y)),Vector3(0,-.3,0),.3,.66,.3,Color("8f8b83"),"stone")


## Tiled lean-to on brick piers over the entrance of no. 12 (r106).
func _gz_porch_12() -> void:
	var c := _gz(164.9,7.4)
	var f := Transform3D(Basis(U,-2.509),t.gy(c.x,c.y))
	var brick := Color("d6a066")
	for x: float in [-2.6,.3,2.7]:
		part(f,Vector3(x,-.5,1.),.44,3.1,.44,brick,"brickw")
		obstacle(f*Vector3(x,0,1.),.25,4)
	part(f,Vector3(0,-.5,-.1),5.8,.75,2.6,Color("a7a195"),"stone")
	part(f,Vector3(-1.15,.25,1.),2.5,.95,.06,Color("54322c"),"metal")
	var g := f*Transform3D(Basis(Vector3.RIGHT,.32),Vector3(0,2.95,0))
	part(g,Vector3(0,-.04,.15),6.3,.09,3.2,Color("5a3a32"),"metal")
	part(f,Vector3(0,2.45,1.),5.9,.16,.2,Color("4a302a"),"enamel")


## Brown sheet canopy over the yard gate of no. 9 (n12).
func _gz_canopy_9() -> void:
	var brown := Color("4c2f2a")
	for s: float in [181.,185.,189.]:
		for n: float in [-7.6,-11.6]:
			var p := _gz(s,n)
			var g := t.gy(p.x,p.y)
			rod(g-U*.3,g+U*(2.7 if n>-9. else 3.4),.05,brown,"enamel",6)
			obstacle(g,.07,5)
	var c := _gz(185.,-9.6)
	var f := Transform3D(Basis(U,.6324),t.gy(c.x,c.y))*Transform3D(Basis(Vector3.RIGHT,.17),Vector3(0,3.08,0))
	part(f,Vector3.ZERO,9.,.08,4.8,Color("5a3730"),"metal")


# Arch, uprights and scrolls of the gate before the brown sheets.
func _gz_gate(p: Vector2,w: float) -> void:
	var iron := Color("26201e")
	var f := Transform3D(Basis(U,-GZ_U.angle()),t.gy(p.x,p.y))
	var top := func(u: float) -> float: return 2.02+.42*cos(u/w*PI)
	for s: float in [-1.,1.]:
		rod(f*Vector3(s*w*.5,-.3,.05),f*Vector3(s*w*.5,2.5,.05),.05,iron,"enamel",6)
		part(f,Vector3(s*w*.5,2.48,.05),.14,.12,.14,iron,"enamel")
	for i in 10:
		var u0 := w*(i/10.-.5)
		var u1 := w*((i+1.)/10.-.5)
		rod(f*Vector3(u0,top.call(u0),.07),f*Vector3(u1,top.call(u1),.07),.022,iron,"enamel",5)
		rod(f*Vector3(u0,.18,.07),f*Vector3(u0,top.call(u0),.07),.013,iron,"enamel",4)
		rod(f*Vector3(u0,1.94,.07),f*Vector3(u1,top.call(u1)-.02,.07),.011,iron,"enamel",4)
	for y: float in [.18,1.92]:rod(f*Vector3(-w*.5,y,.07),f*Vector3(w*.5,y,.07),.016,iron,"enamel",4)
	for s: float in [-1.,1.]:
		for i in 9:
			var a := TAU*i/9.
			var b := TAU*(i+1.)/9.
			rod(f*Vector3(s*.95+.26*cos(a),1.2+.36*sin(a),.08),f*Vector3(s*.95+.26*cos(b),1.2+.36*sin(b),.08),.012,iron,"enamel",4)
