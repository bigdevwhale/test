extends "res://game/streets/tolstogo_street.gd"
## Corner of Dostoevskogo and Sadrieva: brick piers with brown sheets, the
## gate, bay of no. 22, glasshouse behind the fence (av_s1144n2, n4). Green
## fence of the white house on the bend of Kazanskaya (ks_s1041a).

const DO_PIER := Color("cda873")
const DO_SHEET := Color("54362f")


func finish() -> void:
	var corner := Vector2(-376.1,2196.9)
	var u := Vector2(-.59,-.807)
	var v := Vector2(-.82,.573)
	_do_fence(corner,corner+u*12.6)
	_do_gate(corner+u*12.6,corner+u*16.6)
	_do_fence(corner+u*16.6,corner+u*28.4)
	_do_fence(corner+v*2.,corner+v*34.)
	_sheets([corner,corner+v*2.],1.72,Color("5e2320"))
	_do_kerb_11()
	_do_lawn_11()
	_do_street_things()
	_do_bay()
	_do_orange()
	_do_glasshouse(Vector2(-398.4,2186.6))
	_sheets([Vector2(836.5,1988.),Vector2(847.,1989.4),Vector2(862.6,1988.2),Vector2(865.,1977.),Vector2(867.4,1963.)],1.75,Color("1d5a52"))
	super.finish()


func _do_fence(a: Vector2,b: Vector2) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/2.6))
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		var g := t.gy(p.x,p.y)
		var f := Transform3D(Basis(U,-(b-a).angle()),g)
		part(f,Vector3(0,-.3,0),.38,2.2,.38,DO_PIER,"brickw")
		part(f,Vector3(0,1.9,0),.48,.07,.48,Color("6a4c42"),"metal")
		if i==n:break
		var q := a.lerp(b,(i+1.)/n)
		var h := t.gy(q.x,q.y)
		var x := g.direction_to(h)
		var z := x.cross(U).normalized()
		part(Transform3D(Basis(x,z.cross(x),z),(g+h)*.5),Vector3(0,-.3,0),g.distance_to(h)-.3,.5,.26,DO_PIER.darkened(.12),"brickw")
	_sheets([a,b],1.72,DO_SHEET)


## Kerb round the lawn of no. 11, from Dostoevskogo into the new street.
func _do_kerb_11() -> void:
	var at := Vector2(-17.,1934.06)
	var a := Vector2(-.718,.697)
	var b := Vector2(-.472,-.881)
	var p := at+Vector2(-.697,-.718)*2.98
	var q := at+Vector2(-.881,.472)*2.98
	var top: Vector2 = Geometry2D.line_intersects_line(p,a,q,b)
	var line: Array[Vector2] = []
	for i in 10:line.append(top+a*(24.-i*2.))
	for i in 9:
		var k := i/8.
		line.append((top+a*5.).lerp(top,k).lerp(top.lerp(top+b*5.,k),k))
	for i in range(1,23):line.append(top+b*(5.+i*2.))
	_tl_kerb_line(line,0.)


func _do_arch(s: float) -> float:
	return 1.62+.22*sin(PI*s)


func _do_gate(a: Vector2,b: Vector2) -> void:
	var g := t.gy(a.x,a.y)
	var h := t.gy(b.x,b.y)
	var red := Color("5e2320")
	var w := g.distance_to(h)/12.
	for k in 12:
		var s0 := .03+.94*k/12.
		var s1 := .03+.94*(k+1.)/12.-(.012 if k==5 else 0.)
		var p := g.lerp(h,s0)
		var q := g.lerp(h,s1)
		t.quad("enamel",p+U*.08,q+U*.08,q+U*_do_arch(s1),p+U*_do_arch(s0),red,Rect2(k*w,0,w,1.7))
		t.quad("enamel",q+U*.08,p+U*.08,p+U*_do_arch(s0),q+U*_do_arch(s1),red.darkened(.2),Rect2(k*w,0,w,1.7))
		rod(p+U*.08,p+U*_do_arch(s0),.022,red.darkened(.3),"enamel",5)
	t.rail(a,b,minf(g.y,h.y)-.2,maxf(g.y,h.y)+1.8)
	# Tiled drive from the kerb to the gate.
	var out := Vector2(.807,-.59)
	for i in 8:
		var m := a.lerp(b,.5)+out*(i+.5)
		if t.world.on(m.x,m.y).r>.5:break
		for k in 4:
			var p := a.lerp(b,k/4.)+out*i
			var q := a.lerp(b,(k+1.)/4.)+out*i
			var r := q+out
			var s := p+out
			t.quad("stone",t.gy(p.x,p.y)+U*.1,t.gy(s.x,s.y)+U*.1,t.gy(r.x,r.y)+U*.1,t.gy(q.x,q.y)+U*.1,Color("b5a898").darkened(.04*((i+k)%3)),Rect2(k,i,1.,1.))


func _do_bay() -> void:
	# Middle of the north-east gable of no. 22, z towards Sadrieva.
	var wall := t.gy(-383.01,2191.77)
	for h: Dictionary in t.world.city.houses:
		if int(h.id)==531628187:wall.y=float(h.y)
	var f := Transform3D(Basis(U,2.1962),wall)
	var line := [Vector2(-3.1,0),Vector2(-1.8,1.3),Vector2(1.8,1.3),Vector2(3.1,0)]
	var c := Color("d6b47c")
	for i in 3:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var m := (a+b)*.5
		var w := a.distance_to(b)
		var e := f*Transform3D(Basis(U,-(b-a).angle()),Vector3(m.x,0,m.y))
		plane(e,-w*.5,w*.5,-1.6,.45,Color("8a7a68"),"stone",.03)
		opening(e,-w*.5,w*.5,.45,2.95,0,1.,2. if i==1 else .8,1.5,c,"brickw",2 if i==1 else 0)
	var eave: Array[Vector3] = [Vector3(-3.5,2.85,0),Vector3(-2.,2.85,1.65),Vector3(2.,2.85,1.65),Vector3(3.5,2.85,0)]
	var ridge: Array[Vector3] = [Vector3(-2.4,3.75,0),Vector3(-1.6,3.75,.05),Vector3(1.6,3.75,.05),Vector3(2.4,3.75,0)]
	var inner := Vector3(.86,1,.7)
	for i in 3:
		t.quad("metal",f*eave[i],f*eave[i+1],f*ridge[i+1],f*ridge[i],Color("54403c"),Rect2(0,0,3,1))
		t.quad("enamel",f*eave[i+1],f*eave[i],f*(eave[i]*inner),f*(eave[i+1]*inner),Color("5f4a42"),Rect2(0,0,3,1))


func _do_glasshouse(at: Vector2) -> void:
	var f := Transform3D(Basis(U,-.98),t.gy(at.x,at.y))
	var c := Color("dfe4e4")
	var l := Vector3(0,0,3.)
	for i in 8:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		var p := Vector3(1.45*cos(a),2.*sin(a),0)
		var q := Vector3(1.45*cos(b),2.*sin(b),0)
		t.quad("enamel",f*(p+l),f*(p-l),f*(q-l),f*(q+l),c,Rect2(0,0,6,.8))
		t.quad("enamel",f*l,f*(p+l),f*(q+l),f*l,c.darkened(.06),Rect2(0,0,1,1))
		t.quad("enamel",f*-l,f*(q-l),f*(p-l),f*-l,c.darkened(.06),Rect2(0,0,1,1))
	rect(f,2.9,6.)


## Uncut grass before no. 11 and the thicket east of the new street
## (av_s1144n0). Single bushes are placed by eye.
func _do_lawn_11() -> void:
	var eye := Vector2(-18.3,1935.8)
	for i in 1500:
		var turn := deg_to_rad(-62.)+wear.randf_range(-.62,.62)
		var r := lerpf(4.5,21.,sqrt(wear.randf()))
		var p := eye+Vector2(sin(turn),-cos(turn))*r
		var on = t.world.on(p.x,p.y)
		if on.r<.1 and on.g<.1:lush.append(t.gy(p.x,p.y))
	var along := Vector2(-.472,-.881)
	for i in 30:
		var p := Vector2(-17.,1934.06)+along*(15.+i*2.1)+Vector2(.881,-.472)*wear.randf_range(8.2,11.5)
		if t.world.on(p.x,p.y).r<.1:_shrub(t.gy(p.x,p.y),wear.randf_range(1.,1.6))


## Two poles with wires, crossing sign and rubber hump at no. 22 (av_s1144n2).
func _do_street_things() -> void:
	var grey := Color("b3ab9d")
	var tops: Array[Vector3] = []
	for q: Array in [[-373.2,2196.3,8.6,.55],[-374.6,2209.9,8.6,.55]]:
		var p := t.gy(q[0],q[1])
		rod(p-U*.4,p+U*float(q[2]),.15,grey,"stone",8,.1)
		obstacle(p,.18,6)
		var f := Transform3D(Basis(U,q[3]),p)
		for y: float in [q[2]-.35,q[2]-1.]:
			part(f,Vector3(0,y,0),1.5,.08,.08,Color("55585a"),"steel")
			for x: float in [-.65,-.25,.25,.65]:rod(f*Vector3(x,y+.08,0),f*Vector3(x,y+.24,0),.035,Color("d8dad6"),"steel",6)
		tops.append(p+U*(float(q[2])-.1))
	var foot := t.gy(-374.7,2194.2)
	rod(foot-U*.4,tops[0]-U*1.6,.13,grey,"stone",7,.1)
	part(Transform3D(Basis(U,1.),t.gy(-373.2,2196.3)),Vector3(0,1.5,.2),.36,.5,.2,Color("c9ccca"),"enamel")
	var far := t.gy(-404.,2230.)+U*8.3
	for ends: Array in [[tops[0],tops[1]],[tops[1],far]]:
		for k in 3:
			var off := Vector3(.4*(k-1),-.02*k,.4*(k-1))
			var last: Vector3 = ends[0]+off
			for j in range(1,9):
				var p: Vector3 = (ends[0] as Vector3).lerp(ends[1],j/8.)+off-U*.45*sin(PI*j/8.)
				rod(last,p,.012,Color("2f2f2f"),"steel",3)
				last = p
	var end := t.gy(-404.,2230.)
	rod(end-U*.4,end+U*8.5,.15,grey,"stone",8,.1)
	obstacle(end,.18,6)
	preload("res://game/streets/yanitskogo.gd").new(t).crossing_sign([-378.4,2201.4,.96])
	var way := Vector2(-.819,.574)
	var mid := Vector2(-363.07,2194.94)+way*18.
	var side := Vector2(-.574,-.819)
	for i in 12:
		var a := mid+side*(i*.5-3.)
		var g := t.gy(a.x+side.x*.25,a.y+side.y*.25)
		var f := Transform3D(Basis(U,-side.angle()),g)
		part(f,Vector3(0,0,0),.49,.05,.9,Color("3a3a3b"),"stone")
		if i%2==0:part(f,Vector3(0,.05,0),.42,.006,.8,Color("d9d8d0"),"stone")


## Projecting bay with a wide window over a dark recess, orange neighbour (n4).
func _do_orange() -> void:
	for h: Dictionary in t.world.city.houses:
		if int(h.id)!=531628186 or not h.has("rect"):continue
		var q: Array = h.rect
		var f := Transform3D(Basis(U,-float(q[4])),Vector3(q[0],h.y,q[1]))
		var g := pos(f,.4,0.,float(q[3])*.5)
		var c := Color("cb6c3c")
		for s: float in [-1.,1.]:part(g,Vector3(s*1.55,-.4,.5),.5,3.3,1.,c,"brickw")
		plane(pos(g,0,0,.12),-1.3,1.3,-.4,2.9,Color("3b2c28"),"plaster")
		opening(pos(g,0,0,1.),-1.8,1.8,2.9,5.75,0.,3.75,2.6,1.35,c,"brickw",0)
		for s: float in [-1.,1.]:part(g,Vector3(s*1.7,2.9,.49),.2,2.85,.98,c,"brickw")
		part(g,Vector3(0,2.8,.5),3.7,.16,1.05,Color("e2ddd4"),"stone")
		part(g,Vector3(0,5.75,.5),4.,.12,1.3,Color("8a5648"),"metal")
