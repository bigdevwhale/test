extends "res://game/streets/kuibysheva_alley_gate.gd"
## Corner of Kuybysheva and Lenina seen from the crossing: the carriage arch
## that joins numbers 22 and 14, the corner turret and the end wall of no. 22.
## Read off one street panorama of May 2025 (190.65, 338.38), so heights are
## good to about half a metre. The rear of the arch is assumed.

const RENDER := Color("e6d9b4")
const RENDER_TRIM := Color("eee7d2")
const EAVES := Color("33405c")

func surroundings(b: Dictionary) -> void:
	super(b)
	if b.ks!="k22":return
	carriage_arch()
	turret()
	corner_lawn()

func at_wall(x: float,z: float,y: float,nx: float,nz: float) -> Transform3D:
	var out := Vector3(nx,0,nz).normalized()
	return Transform3D(Basis(U.cross(out),U,out),Vector3(x,y,z))

func carriage_arch() -> void:
	# From the corner of no. 22 to the north-eastern wall of no. 14.
	var f := at_wall(153.265,354.589,.3,.7176,.6965)
	var w := 9.
	var d := 2.4
	var top := 11.05
	var r := 2.35
	var spring := 3.95
	for s: float in [-1.,1.]:
		var pier := PackedVector2Array()
		for p: Vector2 in [Vector2(r,0),Vector2(w*.5,0),Vector2(w*.5,-d),Vector2(r,-d)]:
			pier.append(Town.v2(f*Vector3(s*p.x,0,p.y)))
		t.block(pier)
	var back := pos(f,0,0,-d,PI)
	for g: Transform3D in [f,back]:
		plane(g,-w*.5,-r,-1.,top,RENDER)
		plane(g,r,w*.5,-1.,top,RENDER)
		for i in 20:
			var a := PI*i/20.
			var b := PI*(i+1)/20.
			var p := Vector2(cos(a)*r,spring+sin(a)*r)
			var q := Vector2(cos(b)*r,spring+sin(b)*r)
			t.quad("plaster",g*Vector3(q.x,q.y,0),g*Vector3(p.x,p.y,0),g*Vector3(p.x,top,0),g*Vector3(q.x,top,0),RENDER,Rect2(q.x,-top,p.x-q.x,top-p.y))
			# Moulded archivolt.
			var m := pos(g,cos((a+b)*.5)*(r+.2),spring+sin((a+b)*.5)*(r+.2),0).rotated_local(B,(a+b)*.5+PI*.5)
			part(m,Vector3(0,-.16,.03),.44,.32,.14,RENDER_TRIM)
			part(m,Vector3(0,-.27,.06),.47,.1,.16,RENDER_TRIM)
		for s: float in [-1.,1.]:
			part(g,Vector3(s*(r+.2),-.5,.03),.36,spring+.5,.1,RENDER_TRIM)
			part(g,Vector3(s*(r+.2),spring-.2,.05),.52,.2,.18,RENDER_TRIM)
			part(g,Vector3(s*(r+(w*.5-r)*.5),-.6,.02),w*.5-r,1.2,.07,Color("8f8069"),"stone")
		part(g,Vector3(0,spring+r-.02,.05),.4,.62,.22,RENDER_TRIM)
		part(g,Vector3(0,6.95,.06),w,.22,.2,RENDER_TRIM)
		part(g,Vector3(0,7.17,.09),w,.09,.28,RENDER_TRIM)
		for i in 3:
			sill_shadow(pos(g,(i-1)*2.72,7.85,.01),1.42,1.9)
		for i in 4:
			part(g,Vector3((i-1.5)*2.72,7.26,.03),.36,top-7.7,.12,RENDER_TRIM)
		part(g,Vector3(0,top-.44,.05),w,.16,.16,RENDER_TRIM)
		part(g,Vector3(0,top-.2,.15),w,.2,.36,RENDER_TRIM)
	# Vault and jambs.
	for s: float in [-1.,1.]:
		var j := pos(f,s*r,0,-d*.5,-s*PI*.5)
		plane(j,-d*.5,d*.5,-1.,spring,RENDER.darkened(.05))
	for i in 20:
		var a := PI*i/20.
		var b := PI*(i+1)/20.
		var p := Vector3(cos(a)*r,spring+sin(a)*r,0)
		var q := Vector3(cos(b)*r,spring+sin(b)*r,0)
		var z := Vector3(0,0,-d)
		t.quad("plaster",f*(p+z),f*p,f*q,f*(q+z),RENDER.darkened(.08),Rect2(0,0,d,.37))
	for s: float in [-1.,1.]:
		var e := pos(f,0,top,-d*.5,0. if s>0. else PI)
		t.quad("metal",e*Vector3(-w*.5-.3,-.02,d*.5+.36),e*Vector3(w*.5+.3,-.02,d*.5+.36),e*Vector3(w*.5+.3,.78,0),e*Vector3(-w*.5-.3,.78,0),Color("5b719c"),Rect2(0,0,w+.6,1.75))

func turret() -> void:
	# Corner of no. 14 towards the crossing, standing .12 m proud of its walls.
	var e := Vector3(.7203,0,.6937)
	var n := Vector3(.6937,0,-.7203)
	var c := Vector3(161.66,.62,368.92)-(e+n)*1.83
	var w := 3.9
	var top := 13.55
	var f := Transform3D(Basis(U.cross(n),U,n),c)
	for j in 4:
		var g := pos(f,0,0,0,j*PI*.5).translated_local(B*w*.5)
		var street := j==0 or absf(g.basis.z.dot(e)-1.)<.1
		var low := -.9 if street else 9.
		plane(g,-w*.5,w*.5,low,top,RENDER)
		if street:
			part(g,Vector3(0,-.9,.02),w+.06,1.5,.08,Color("8b7c70"),"stone")
			part(g,Vector3(0,3.6,.04),w+.12,.74,.12,Color("3a3334"),"metal")
			for x: float in [-.62,.62]:sill_shadow(pos(g,x,5.25,.01),.62,1.35)
			part(g,Vector3(0,7.5,.05),1.9,.13,.16,Color("8a7b6c"))
			sill_shadow(pos(g,0,8.05,.01),1.35,1.75)
			if j==0:t.block(PackedVector2Array([Town.v2(g*Vector3(-w*.5,0,0)),Town.v2(g*Vector3(w*.5,0,0)),Town.v2(g*Vector3(w*.5,0,-w)),Town.v2(g*Vector3(-w*.5,0,-w))]))
		var eye := g*Vector3(0,11.55,0)
		rod(eye-n*0.,eye+g.basis.z*.05,.36,Color("4a4e52"),"glazing",20)
		ring(eye+g.basis.z*.05,g.basis.z,.4,.06,RENDER_TRIM,"stone",20,6)
	# Coved cornice in five widening courses.
	for i in 5:
		var k := i/4.
		part(f,Vector3(0,top+i*.2,0),w+.1+1.45*k*k,.205,w+.1+1.45*k*k,RENDER_TRIM)
	part(f,Vector3(0,top+1.,0),5.6,.13,5.6,EAVES,"metal")
	# Open belfry with an arch in each face.
	var y := top+1.13
	for j in 4:
		var g := pos(f,0,y,0,j*PI*.5).translated_local(B*1.12)
		for s: float in [-1.,1.]:part(g,Vector3(s*.93,0,0),.42,2.2,.3,RENDER)
		for i in 8:
			var a := PI*(i+.5)/8.
			var x := cos(a)*.72
			var yy := .95+sin(a)*.72
			part(g,Vector3(x,yy,0),.3,2.2-yy,.29,RENDER)
	part(f,Vector3(0,y+.02,0),1.75,1.9,1.75,Color("2f3236"),"stone")
	part(f,Vector3(0,y+2.2,0),2.62,.2,2.62,RENDER_TRIM)
	part(f,Vector3(0,y+2.4,0),3.05,.26,3.05,RENDER_TRIM)
	part(f,Vector3(0,y+2.66,0),3.15,.08,3.15,EAVES,"metal")
	rod(f*Vector3(0,y+2.7,0),f*Vector3(0,y+3.15,0),.2,RENDER_TRIM,"stone",10,.1)
	rod(f*Vector3(0,y+3.1,0),f*Vector3(0,y+3.95,0),.05,EAVES,"steel",6)

func _junction_face(f: Transform3D,w: float,base: float,fh: float,trim: Color) -> bool:
	# End wall of no. 22 towards Lenina.
	if Vector2(f.origin.x-162.5,f.origin.z-345.07).length()>1.5:return false
	var tile := Color("77736d")
	plane(f,.9,w*.5,base-.3,base+fh-.62,tile,"cassette",.03)
	part(f,Vector3(w*.25+.45,base+fh-.66,.06),w*.5-.9,.68,.14,Color("2c2a2d"),"metal")
	for x: float in [2.6,5.9]:
		part(f,Vector3(x,1.45,.05),1.66,1.86,.09,Color("dcdad4"),"enamel")
		for i in 9:part(f,Vector3(x,1.5+i*.2,.1),1.56,.02,.012,Color("b5b3ad"),"enamel")
	window(pos(f,-6.9,1.35,.03),1.5,1.9,3,1.35,IVORY)
	part(f,Vector3(-6.75,3.52,.06),2.3,.48,.1,Color("b8312f"),"enamel")
	window(pos(f,-4.4,1.35,.03),1.2,1.9,2,1.35,IVORY)
	# Entrance with an arched red canopy.
	var door := pos(f,-1.6,0,.04)
	flight(door,2.5,1.4,4,.16,CONCRETE,false)
	doors(pos(door,0,.64,.04),1.5,2.35,2,GRAPHITE,.4,2.04)
	var red := Color("b0393c")
	for s: float in [-1.,1.]:
		var x := s*1.17
		var a := door*Vector3(x,.64,.2)
		var b := door*Vector3(x,.64,1.45)
		var c := door*Vector3(x,.16,2.55)
		for p in [a,b,c]:rod(p,p+U*.95,.028,red,"enamel",6)
		for y: float in [.3,.6,.93]:pipe([a+U*y,b+U*y,c+U*y],.02,red,"enamel",6)
		t.rail(Town.v2(a),Town.v2(c))
		rod(door*Vector3(x,3.12,.05),door*Vector3(x,3.12,1.35),.03,red,"enamel",6)
	var arc := _arc(1.4,.55,10)
	for i in arc.size()-1:
		var p := arc[i]
		var q := arc[i+1]
		for up in [true,false]:
			var a := door*Vector3(p.x,3.12+p.y,.02)
			var b := door*Vector3(q.x,3.12+q.y,.02)
			var o := f.basis.z*1.4
			if up:t.quad("metal",a+o,b+o,b,a,red,Rect2(0,0,.3,1.4))
			else:t.quad("metal",a,b,b+o,a+o,red.darkened(.2),Rect2(0,0,.3,1.4))
	# Upper floors: five axes, arched hoods over the second and third.
	for i in 5:
		var x := (i-2)*3.45
		for j: int in [1,2]:
			var y := base+j*fh+.55
			sill_shadow(pos(f,x,y,.014),1.5,1.9)
			if j==2:part(f,Vector3(x,y-1.12,.02),1.6,1.0,.05,Color("d3a869"))
			if j==1 and i in [1,2]:
				for k in 12:
					var a := PI*(k+.5)/12.
					var m := pos(f,x+cos(a)*1.02,y+1.95+sin(a)*.62,.05).rotated_local(B,a+PI*.5)
					part(m,Vector3(0,-.08,0),.3,.17,.14,trim)
				for s: float in [-1.,1.]:part(f,Vector3(x+s*1.02,y-.3,.04),.2,2.25,.12,trim)
			else:part(f,Vector3(x,y+1.95,.05),1.8,.13,.18,trim)
	var ledge := pos(f,-3.45,base+2.*fh+.1,.02)
	part(ledge,Vector3(0,-.12,.45),2.2,.14,.95,trim)
	for i in 12:rod(ledge*Vector3((i-5.5)*.185,.02,.86),ledge*Vector3((i-5.5)*.185,.95,.86),.012,GRAPHITE,"steel",4)
	rod(ledge*Vector3(-1.05,.96,.86),ledge*Vector3(1.05,.96,.86),.022,GRAPHITE,"steel",5)
	for s: float in [-1.,1.]:rod(ledge*Vector3(s*1.05,.96,.86),ledge*Vector3(s*1.05,.96,.0),.022,GRAPHITE,"steel",5)
	return true

func corner_lawn() -> void:
	# Four clipped limes along the walk to Lenina, an advert stand and a bin.
	for q: Vector2 in [Vector2(182.5,355.),Vector2(180.2,357.6),Vector2(176.8,361.2),Vector2(173.2,365.)]:
		var p := t.gy(q.x,q.y)
		obstacle(p,.17,7)
		rod(p-U*.2,p+U*1.5,.15,Color("7a6a58"),"ks_bark",8,.13)
		rod(p+U*1.4,p+U*4.,.12,Color("6c5d4c"),"ks_bark",7,.06)
		for i in 6:
			var size := wear.randf_range(1.35,1.6)*(1. if i<5 else .85)
			var off := Vector3(wear.randf_range(-.18,.18),1.05+i*.55,wear.randf_range(-.18,.18))
			foliage.append(Transform3D(Basis(U,wear.randf()*TAU),p+off).scaled_local(Vector3(size,size*.95,size)))
	var stand := t.gy(176.4,350.2)
	var f := at_wall(stand.x,stand.z,stand.y,.77,-.64)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*.85,-.3,0),.08,4.3,.08,SILVER,"steel")
		obstacle(f*Vector3(s*.85,0,0),.09,6)
	part(f,Vector3(0,1.15,0),1.62,2.6,.07,Color("c9c6bd"),"enamel")
	part(f,Vector3(0,2.45,.04),1.5,1.2,.02,Color("c5766c"),"enamel")
	part(f,Vector3(0,1.75,.04),1.5,.68,.02,Color("d19a4c"),"enamel")
	part(f,Vector3(0,1.22,.04),1.5,.5,.02,Color("6f9fc0"),"enamel")
	var bin := t.gy(182.3,345.)
	litter_bin(at_wall(bin.x,bin.z,bin.y,.68,-.73))
