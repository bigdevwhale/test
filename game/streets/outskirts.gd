extends "res://game/streets/agadullina.gd"
## Small things at the edge of the town: road signs, painted crossings, kerbs,
## poles, balconies and gas tubes. The lists come from tools/private_sovhoz.py.


func scene(v: Dictionary) -> void:
	for q: Array in v.rods:
		var a: Vector3=t.gy(q[0],q[1])
		var b: Vector3=t.gy(q[3],q[4])
		if float(q[2])<0.:obstacle(a,float(q[6])+.02,6)
		if not t.restoring:rod(a+U*float(q[2]),b+U*float(q[5]),q[6],Color(q[7]),q[8],8,float(q[6])*.8)
	for q: Array in v.signs:sign_(q)
	if t.restoring:return
	for q: Array in v.marks:mark(q)
	for q: Array in v.solids:
		var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
		part(f,Vector3(q[3],q[4],q[5]),q[6],q[7],q[8],Color(q[9]),q[10])
	for line: Array in v.kerbs:kerb(line,Color("b5b0a4"))


func mark(q: Array) -> void:
	# Worn paint just over the asphalt, in pieces that follow the ground.
	var u := Vector2(q[2],q[3])
	var n := u.orthogonal()*float(q[5])*.5
	var o := Vector2(q[0],q[1])
	var long_: float=q[4]
	var m := maxi(1,ceili(long_/1.2))
	var spot := func(p: Vector2) -> Vector3:return t.gy(p.x,p.y)+U*.088
	for i in m:
		var a := o+u*long_*(float(i)/m-.5)
		var b := o+u*long_*(float(i+1)/m-.5)
		var c := [spot.call(a+n),spot.call(b+n),spot.call(b-n),spot.call(a-n)]
		if (c[1]-c[0]).cross(c[3]-c[0]).y<0.:c.reverse()
		t.quad("paint",c[0],c[1],c[2],c[3],Color(q[6]),Rect2(0,0,1.,.4))


func disc(g: Transform3D,y: float,z: float,r: float,col: Color) -> void:
	var c := g*Vector3(0,y,z)
	for k in 6:
		var a := TAU*k/6.
		var p := []
		for e: float in [0.,.5,1.]:p.append(g*Vector3(cos(a+e*TAU/6.)*r,y+sin(a+e*TAU/6.)*r,z))
		t.quad("enamel",c,p[0],p[1],p[2],col,Rect2(0,0,.3,.3))


func wedge(g: Transform3D,y: float,z: float,r: float,col: Color,down := false) -> void:
	var s := -1. if down else 1.
	var a := g*Vector3(-r*.866,y-r*.5*s,z)
	var b := g*Vector3(r*.866,y-r*.5*s,z)
	var c := g*Vector3(0,y+r*s,z)
	if down:t.quad("enamel",b,a,c,c,col,Rect2(0,0,.3,.3))
	else:t.quad("enamel",a,b,c,c,col,Rect2(0,0,.3,.3))


func sign_(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	var kind: String=q[3]
	obstacle(p,.05,6)
	if t.restoring:return
	var g := Transform3D(Basis(U,PI-deg_to_rad(float(q[2]))),p)
	var grey := Color("9b9ea0")
	var white := Color("eceeec")
	var blue := Color("1f56ad")
	if kind=="board":
		# Blue board of directions on two posts, lines of text as pale bars.
		for s: int in [-1,1]:rod(p+g.basis.x*s*.8-U*.4,p+g.basis.x*s*.8+U*3.6,.04,grey,"enamel",6)
		part(g,Vector3(0,2.3,.05),2.4,1.3,.04,blue,"enamel")
		for k in 3:part(g,Vector3(-.2,2.5+k*.38,.075),1.3,.13,.01,white,"enamel")
		return
	if kind=="km":
		for k in 5:part(g,Vector3(0,k*.4,0),.12,.4,.12,white if k%2 else Color("26282a"),"enamel")
		part(g,Vector3(0,1.3,.07),.36,.8,.03,blue,"enamel")
		part(g,Vector3(0,1.55,.09),.16,.32,.01,white,"enamel")
		return
	rod(p-U*.4,p+U*2.95,.032,grey,"enamel",6)
	match kind:
		"back":part(g,Vector3(0,2.,.04),.6,.9,.02,Color("b9bcbb"),"enamel")
		"main":
			var h := Transform3D(g.basis*Basis(B,PI*.25),g*Vector3(0,2.5,.05))
			part(h,Vector3(0,-.35,0),.7,.7,.02,white,"enamel")
			part(h,Vector3(0,-.24,.015),.48,.48,.01,Color("eab71e"),"enamel")
		"round":
			disc(g,2.55,.04,.35,Color("c8262b"))
			disc(g,2.55,.048,.26,white)
			part(g,Vector3(0,2.2,.03),.7,.7,.01,Color("b9bcbb"),"enamel")
		"warn":
			wedge(g,2.45,.04,.52,Color("c8262b"))
			wedge(g,2.45,.048,.37,white)
			part(g,Vector3(0,2.36,.052),.06,.22,.006,Color("1b1c1d"),"enamel")
		"yield":
			wedge(g,2.62,.04,.52,Color("c8262b"),true)
			wedge(g,2.62,.048,.37,white,true)
			hump_plate(g,1.55,white,blue)
		"hump":hump_plate(g,2.1,white,blue)
		"ped":
			part(g,Vector3(0,2.05,.045),.9,.9,.02,Color("c6de3c"),"enamel")
			part(g,Vector3(0,2.15,.06),.7,.7,.01,blue,"enamel")
			wedge(g,2.44,.07,.32,white)
			part(g,Vector3(-.02,2.35,.076),.06,.2,.006,Color("202325"),"enamel")
			part(g,Vector3(-.02,2.56,.076),.055,.055,.006,Color("202325"),"enamel")
			part(g,Vector3(0,2.05,-.02),.9,.9,.02,Color("b9bcbb"),"enamel")


func hump_plate(g: Transform3D,y: float,white: Color,blue: Color) -> void:
	part(g,Vector3(0,y,.04),.72,.72,.02,white,"enamel")
	part(g,Vector3(0,y+.03,.052),.66,.66,.01,blue,"enamel")
	wedge(g,y+.3,.064,.27,white)
	disc(g,y+.2,.07,.07,Color("202325"))
