extends "res://game/streets/private_row.gd"
## Lesoparkovaya: private houses, fences and forecourts from tools/lesoparkovaya.py.
## Every rect is [x, z, width, depth, angle], local Z faces the carriageway,
## local X runs to the viewer's right. Panoramas of April 2026.
const Grass := preload("res://game/streets/tall_grass.gd")
const TRIM := Color("e9e1d2")
const BLACK := Color("1f1f21")
var clip := 0.
var hollow := false
var leaves := []
var wooden := true


func owns(b: Dictionary) -> bool:
	if not (b.has("row") and b.row.has("leso")):return false
	return replace_house(b)


func finish() -> void:
	var set_: Dictionary=t.d.lesoparkovaya
	dice.seed=246030859
	leaves.clear()
	stuff()
	Grass.plant(self,set_.tufts,246030)
	for f: Dictionary in set_.fences:
		if f.kind=="creeper":creeper(f)
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.row)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for r: Array in set_.tunnels:tunnel(r)
	var w: Dictionary=set_.works
	deck(w.deck)
	cellar(w.cellar)
	stairway(w.stair)
	buttress(w.buttress)
	modern(w.modern)
	hood(w.hood)
	carport(w.carport)
	annex(w.annex)
	lean(w.lean)
	shed(w.shed)
	porch(w.porch)
	pavilion(w.pavilion)
	tiles(w.tiles)
	pits(w.pits)
	for run: Array in w.poles:wires(run)
	for b: Array in w.braces:
		var foot: Vector3=t.gy(b[0],b[1])
		obstacle(foot,.14,6)
		rod(foot-U*.4,t.gy(b[2],b[3])+U*7.4,.12,Color("7a705f"),"planks",7,.09)
	if not t.restoring:
		var path := PackedVector3Array()
		for q: Array in w.gas:path.append(t.gy(q[0],q[1])+U*float(q[2]))
		path[2].y=path[1].y
		pipe(path,.055,Color("6b3a30"),"enamel",8)
	for i: int in [0,3]:obstacle(t.gy(w.gas[i][0],w.gas[i][1]),.08,6)
	posyolok(set_.posyolok)
	if not leaves.is_empty():t.many(t.hedge,leaves,[],120.)

func stuff() -> void:
	# Thin split stone on the retaining wall of no. 14 and its green canopy.
	var m := ShaderMaterial.new()
	m.shader=load("res://game/sh/boulder_wall.gdshader")
	m.set_shader_parameter("diffuse",load("res://tex/concrete_wall_006_d.jpg"))
	m.set_shader_parameter("bump",load("res://tex/concrete_wall_006_n.jpg"))
	m.set_shader_parameter("pieces",Vector2(3.6,11.5))
	m.set_shader_parameter("relief",.012)
	t.world.feed(m)
	t.mats.leso_ledge=m
	var sheet := ShaderMaterial.new()
	sheet.shader=load("res://game/sh/canopy_green.gdshader")
	t.mats.leso_canopy=sheet

# ---------------------------------------------------------------- houses

func home(f: Transform3D,w: float,d: float,spec: Dictionary) -> void:
	if spec.roof=="swoop":
		swoop(f,w,d)
		return
	if spec.has("lop"):
		lopsided(f,w,d,spec)
		return
	clip=float(spec.get("clip",0.))
	hollow=spec.has("pagoda")
	super(f,w,d,spec)
	clip=0.
	hollow=false
	if t.restoring:return
	var h: float=spec.eaves
	if spec.has("door_"):shutter(pos(f,spec.door_[0],.1,d*.5),spec.door_[1],2.35,Color(spec.door_[2]))
	if spec.has("cond"):
		var g := pos(f,3.3,h+.5,d*.5+.16)
		part(g,Vector3.ZERO,.85,.6,.3,Color("d9d9d4"),"enamel")
		rod(g*Vector3(-.1,.3,.15),g*Vector3(-.1,.3,.17),.23,Color("4b4d4f"),"enamel",12)
	if spec.has("skylights"):
		# The gable looks at the road, the lights sit in both slopes.
		var fall := float(spec.rise)/(w*.5)
		for s: int in [-1,1]:
			for i in int(spec.skylights):
				var x := s*w*.26
				var g := pos(f,x,h+float(spec.rise)-absf(x)*fall+.13,(i-.5)*3.6)
				g.basis=g.basis*Basis(B,-s*atan(fall))
				part(g,Vector3.ZERO,1.15,.07,.8,Color("2b2f33"),"enamel")
				part(g,U*.05,.95,.04,.6,Color("8ea2ad"),"enamel")


func shutter(f: Transform3D,w: float,h: float,c: Color) -> void:
	part(f,Vector3(0,-.02,.02),w+.24,h+.12,.08,c.darkened(.35),"enamel")
	part(f,Vector3(0,0,.05),w,h,.06,c,"paint")
	var n := roundi(h/.48)
	for i in range(1,n):part(f,Vector3(0,h*i/n,.085),w,.025,.012,c.darkened(.4),"enamel")


# Gable roofs whose ends may be clipped by a small hip.
func pitched(f: Transform3D,w: float,d: float,h: float,profile: Array,spec: Dictionary,
		tint: Color,over := .46,ends := 3) -> void:
	if clip<=0. or profile.size()!=2:
		super(f,w,d,h,profile,spec,tint,over,ends)
		return
	if t.restoring:return
	var rise: float=profile[1].y
	var verge := Color(spec.get("verge","dddbd2"))
	var gable := Color(spec.get("gable",spec.wall))
	var fabric: String="planks" if spec.has("planks") else String(spec.fabric)
	var x := w*.5+over
	var z := d*.5+over
	var fall := rise/(d*.5)
	var y0 := h-over*fall+.12
	var y1 := h+rise+.12
	var ym := y1-rise*clip
	var zm := d*.5*clip
	var xt := x-zm*.8
	var low := U*.13
	for s: int in [-1,1]:
		var a := f*Vector3(-s*x,y0,s*z)
		var b := f*Vector3(s*x,y0,s*z)
		var c := f*Vector3(s*x,ym,s*zm)
		var e := f*Vector3(-s*x,ym,s*zm)
		var m := f*Vector3(s*xt,y1,0)
		var n := f*Vector3(-s*xt,y1,0)
		var run := Vector2(z-zm,ym-y0).length()
		t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,run))
		t.quad("steel_wall",e,c,m,n,tint,Rect2(0,run,x*2.,Vector2(zm,y1-ym).length()))
		t.quad("paint",b-low,a-low,e-low,c-low,verge.darkened(.15),Rect2(0,0,x*2.,run))
		t.quad("paint",c-low,e-low,n-low,m-low,verge.darkened(.15),Rect2(0,0,x*2.,2.))
		for q: Array in [[a,b],[b,c],[e,a]]:
			t.quad("paint",q[0]-low,q[1]-low,q[1],q[0],verge,Rect2(0,0,q[0].distance_to(q[1]),.13))
		rod(a,b,.05,verge,"enamel",6)
		var p := f*Vector3(s*x,ym,s*zm)
		var q := f*Vector3(s*x,ym,-s*zm)
		t.quad("steel_wall",p,q,m,m,tint,Rect2(0,0,zm*2.,Vector2(x-xt,y1-ym).length()))
		t.quad("paint",p-low,q-low,q,p,verge,Rect2(0,0,zm*2.,.13))
		rod(p,m,.05,tint.darkened(.1),"enamel",6)
		rod(q,m,.05,tint.darkened(.1),"enamel",6)
		var gx := s*w*.5
		var wall := ym-.12
		t.quad(fabric,f*Vector3(gx,h-.01,s*d*.5),f*Vector3(gx,h-.01,-s*d*.5),f*Vector3(gx,wall,-s*zm),f*Vector3(gx,wall,s*zm),gable,Rect2(0,h,d,wall-h))
	rod(f*Vector3(-xt,y1+.02,0),f*Vector3(xt,y1+.02,0),.07,tint.darkened(.12),"enamel",7)


# Two tent roofs with hollow slopes side by side on the pale blue house.
func hipped(f: Transform3D,w: float,d: float,h: float,rise: float,tint: Color,verge: Color,over := .5) -> void:
	if not hollow:
		super(f,w,d,h,rise,tint,verge,over)
		return
	if t.restoring:return
	part(f,Vector3(0,h-.08,0),w+1.3,.16,d+1.3,verge)
	var steps := [Vector2(1.,0.),Vector2(.68,.17),Vector2(.46,.38),Vector2(.31,.72),Vector2(.24,1.)]
	for k: int in [-1,1]:
		var g := pos(f,k*w*.25,h+.08,0.)
		var x := w*.25+.32
		var z := d*.5+.65
		for i in 4:
			var q := g.rotated_local(U,i*PI*.5)
			var a := x if i%2==0 else z
			var c := z if i%2==0 else x
			for j in steps.size()-1:
				var lo: Vector2=steps[j]
				var hi: Vector2=steps[j+1]
				t.quad("steel_wall",q*Vector3(-a*lo.x,rise*lo.y,c*lo.x),q*Vector3(a*lo.x,rise*lo.y,c*lo.x),q*Vector3(a*hi.x,rise*hi.y,c*hi.x),q*Vector3(-a*hi.x,rise*hi.y,c*hi.x),tint,Rect2(0,j*1.6,a*2.*lo.x,1.6))
				rod(q*Vector3(a*lo.x,rise*lo.y,c*lo.x),q*Vector3(a*hi.x,rise*hi.y,c*hi.x),.045,tint.darkened(.15),"enamel",5)
		part(g,Vector3(0,rise-.02,0),x*.54,.12,z*.54,tint.darkened(.2),"steel_wall")


# Number 16: a sail of a roof on dark posts, rising towards the glazed hall.
func swoop(f: Transform3D,w: float,d: float) -> void:
	var beige := Color("cda777")
	var umber := Color("5a4840")
	var post := Color("40322e")
	rect(f,w+.08,d+.08)
	for q: Array in [[-w*.5+.3,2.],[.4,2.],[2.2,2.],[4.,1.4]]:obstacle(f*Vector3(q[0],0,d*.5+q[1]),.17,8)
	var front := pos(f,0,0,d*.5)
	for q: Array in [[1.2,1.1,2.1],[1.2,3.7,1.9],[3.4,1.1,2.1],[3.4,3.7,1.9]]:window_at(pos(front,q[0],q[1],.03),1.05,q[2])
	window_at(pos(front,6.4,1.2,0),2.2,1.35)
	window_at(pos(front,5.8,3.5,0),1.2,.85)
	for x: float in [-6.,-2.,2.,6.]:window_at(pos(f,x,1.3,-d*.5,PI),1.5,1.4)
	for s: int in [-1,1]:
		for z: float in [-4.,0.,4.]:window_at(pos(f,s*w*.5,1.3,z,s*PI*.5),1.4,1.35)
	if t.restoring:return
	part(f,Vector3(0,-1.8,0),w+.1,1.9,d+.1,PLINTH,"stone")
	part(f,Vector3(-4.2,0,0),w-8.4,3.8,d,beige,"plaster")
	part(f,Vector3(2.2,0,0),4.2,6.1,d+.06,umber,"plaster")
	part(f,Vector3(6.4,0,0),w-12.8,3.8,d,beige,"plaster")
	for s: int in [-1,1]:
		# Walls up to the sloping roofs.
		var z := s*d*.5
		var a := f*Vector3(-w*.5,3.8,z)
		var b := f*Vector3(.1,3.8,z)
		var c := f*Vector3(.1,5.7,z)
		var p := f*Vector3(4.3,3.8,z)
		var q := f*Vector3(w*.5,3.8,z)
		var m := f*Vector3(4.3,5.55,z)
		if s>0:
			t.quad("plaster",a,b,c,a,beige,Rect2(0,0,8.4,1.9))
			t.quad("plaster",p,q,m,m,beige,Rect2(0,0,4.2,1.8))
		else:
			t.quad("plaster",b,a,a,c,beige,Rect2(0,0,8.4,1.9))
			t.quad("plaster",q,p,m,m,beige,Rect2(0,0,4.2,1.8))
	for x: float in [.25,2.3,4.15]:part(front,Vector3(x,.0,.1),.34,6.1,.2,Color("b99a72"),"brickw")
	shutter(pos(front,-4.7,.05,.02),5.,2.4,Color("33292a"))
	var top := Color("3b302d")
	var line := [Vector2(-w*.5-.9,3.75),Vector2(-w*.5+1.8,4.5),Vector2(-3.4,5.3),Vector2(.2,5.95),Vector2(4.4,6.5)]
	sail(f,line,-d*.5-.6,d*.5+3.1,top)
	sail(f,[Vector2(3.9,5.95),Vector2(w*.5+.8,3.72)],-d*.5-.6,d*.5+.9,top)
	for q: Array in [[-w*.5+.3,2.,4.],[.4,2.,5.85],[2.2,2.,6.1],[4.,1.4,6.3]]:
		var g := pos(front,q[0],0,q[1])
		part(g,Vector3(0,-.6,0),.26,q[2]+.62,.26,post,"paint")
	part(f,Vector3(3.2,5.,-2.),.9,2.6,.6,top,"brickw")


func sail(f: Transform3D,line: Array,z0: float,z1: float,tint: Color) -> void:
	var deep := z1-z0
	for i in line.size()-1:
		var a: Vector2=line[i]
		var b: Vector2=line[i+1]
		var run := a.distance_to(b)
		var p := func(q: Vector2,z: float,y: float) -> Vector3:return f*Vector3(q.x,q.y+y,z)
		t.quad("steel_wall",p.call(b,z1,.3),p.call(b,z0,.3),p.call(a,z0,.3),p.call(a,z1,.3),tint,Rect2(0,0,deep,run))
		t.quad("paint",p.call(a,z1,0.),p.call(a,z0,0.),p.call(b,z0,0.),p.call(b,z1,0.),Color("d3c4a8"),Rect2(0,0,deep,run))
		t.quad("paint",p.call(a,z1,0.),p.call(b,z1,0.),p.call(b,z1,.3),p.call(a,z1,.3),TRIM,Rect2(0,0,run,.3))
		t.quad("paint",p.call(b,z0,0.),p.call(a,z0,0.),p.call(a,z0,.3),p.call(b,z0,.3),TRIM,Rect2(0,0,run,.3))
		if i==0:t.quad("paint",p.call(a,z0,0.),p.call(a,z1,0.),p.call(a,z1,.3),p.call(a,z0,.3),TRIM,Rect2(0,0,deep,.3))
		if i==line.size()-2:t.quad("paint",p.call(b,z1,0.),p.call(b,z0,0.),p.call(b,z0,.3),p.call(b,z1,.3),TRIM,Rect2(0,0,deep,.3))


func on_ground(r: Array,z: float) -> Transform3D:
	var f := frame_of(r,0.)
	f.origin.y=ground(f*Vector3(0,0,z))+.03
	return f


# Number 8: twin garage with a balustraded terrace on its roof.
func deck(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+.3)
	rect(f,w,d)
	if t.restoring:return
	var wall := Color("cdb390")
	part(f,Vector3(0,-1.,0),w+.08,1.2,d+.08,PLINTH,"stone")
	part(f,Vector3(0,.2,0),w,3.3,d,wall,"plaster")
	part(f,Vector3(0,3.4,0),w+.5,.22,d+.5,TRIM,"plaster")
	var front := pos(f,0,0,d*.5)
	shutter(pos(front,1.7,.03,0),3.9,2.45,Color("33282a"))
	shutter(pos(front,-3.2,.03,0),3.,2.45,Color("33282a"))
	for x: float in [-w*.5+.35,-.95,w*.5-.35]:part(front,Vector3(x,.1,.05),.5,3.25,.12,TRIM,"plaster")
	for x: float in [-w*.5+.3,-2.1,2.1,w*.5-.3]:part(front,Vector3(x,3.6,-.1),.5,1.05,.5,TRIM,"plaster")
	railing(front*Vector3(-w*.5+.3,3.62,-.1),front*Vector3(w*.5-.3,3.62,-.1),.95)
	for s: int in [-1,1]:railing(f*Vector3(s*(w*.5-.1),3.62,d*.5-.1),f*Vector3(s*(w*.5-.1),3.62,-d*.5),.95)


func railing(a: Vector3,b: Vector3,h: float,c := BLACK) -> void:
	for y: float in [.1,h]:rod(a+U*y,b+U*y,.022,c,"enamel",5)
	var n := maxi(2,roundi(a.distance_to(b)/.16))
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		rod(p+U*.1,p+U*h,.01,c,"enamel",4)


# Number 14: garages dug into the terrace, stone facing, green sheet on top.
func cellar(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+.3)
	var h: float=float(r[5])-f.origin.y
	rect(f,w,d)
	if t.restoring:return
	var facing := Color("c49a72")
	part(f,Vector3(0,-1.,0),w,h+1.,d,facing,"leso_ledge")
	part(f,Vector3(0,h-.02,0),w+.24,.12,d+.24,Color("276a4d"),"steel_wall")
	var front := pos(f,0,0,d*.5)
	shutter(pos(front,1.6,.03,0),3.5,2.2,Color("1f4a34"))
	shutter(pos(front,-2.7,.03,0),2.5,2.2,Color("1f4a34"))
	for s: int in [-1,1]:part(f,Vector3(s*(w*.5-.05),h+.08,.2),.05,1.15,d-.4,Color("2f8a66"),"steel_wall")
	part(front,Vector3(0,h+.08,-.1),w,.35,.05,Color("2f8a66"),"steel_wall")


func stairway(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := frame_of(r,0.)
	# Follow the downhill edge of the first tread. The landing stays at the
	# fixed gate height even where the approach slopes across the stairs.
	var base := INF
	for k in range(-4,5):
		base=minf(base,ground(f*Vector3(w*k/8.,0,d*.5)))
	f.origin.y=base
	var h: float=float(r[5])-f.origin.y
	var n := ceili(h/.18)
	var step_ := (d-1.6)/n
	for i in n:
		var g := pos(f,0,0,d*.5-step_*(i+.5))
		part(g,Vector3(0,-.8,0),w,.8+h*(i+1)/n,step_+.01,Color("8a4436"),"stone")
		t.add_deck(g,w,step_+.02,f.origin.y+h*(i+1)/n)
	var top := pos(f,0,0,-d*.5+.8)
	part(top,Vector3(0,-.8,0),w,.8+h,1.62,Color("8a4436"),"stone")
	t.add_deck(top,w,1.64,f.origin.y+h)
	for s: int in [-1,1]:
		var a := f*Vector3(s*(w*.5+.12),0,d*.5)
		var b := f*Vector3(s*(w*.5+.12),0,-d*.5)
		t.rail(Town.v2(a),Town.v2(b))
	# The closed black gate spans the two parapets on the upper landing.
	var gate_ := pos(f,0,h,-d*.5+.2)
	var half_gate := w*.5+.12
	t.rail(Town.v2(gate_*Vector3(-half_gate,0,0)),Town.v2(gate_*Vector3(half_gate,0,0)))
	if t.restoring:return
	for i in n:
		# Side walls grow with the stair.
		var z := d*.5-step_*(i+.5)
		for s: int in [-1,1]:part(f,Vector3(s*(w*.5+.12),-.8,z),.24,.98+h*(i+1)/n,step_+.01,Color("c49a72"),"leso_ledge")
	var lo := f*Vector3(-w*.5+.1,.2,d*.5-.2)
	var hi := f*Vector3(-w*.5+.1,h,-d*.5+1.5)
	for y: float in [.5,.95]:rod(lo+U*y,hi+U*y,.025,ZINC,"steel",6)
	for i in 5:
		var p := lo.lerp(hi,i/4.)
		rod(p-U*.1,p+U*.95,.022,ZINC,"steel",6)
	# Black gate under a green canopy.
	part(gate_,Vector3(0,0,0),w,2.1,.06,BLACK,"steel_wall")
	for s: int in [-1,1]:part(gate_,Vector3(s*w*.5,-.4,0),.1,2.9,.1,BLACK,"enamel")
	var last := Vector2.ZERO
	for i in 9:
		var u := i/8.
		var p := Vector2((u-.5)*(w+1.9),2.5+.62*sin(u*PI))
		rod(gate_*Vector3(p.x,p.y-.03,1.7),gate_*Vector3(p.x,p.y+.22,-1.),.022,BLACK,"enamel",5)
		if i>0:t.quad("leso_canopy",gate_*Vector3(last.x,last.y,1.75),gate_*Vector3(p.x,p.y,1.75),gate_*Vector3(p.x,p.y+.25,-1.05),gate_*Vector3(last.x,last.y+.25,-1.05),Color.WHITE,Rect2(0,i*.6,2.8,.6))
		last=p
	for z: float in [1.6,-.9]:
		for s: int in [-1,1]:rod(gate_*Vector3(s*w*.5,-.4 if z<0. else 0.,z if z<0. else .1),gate_*Vector3(s*w*.5,3.,z),.035,BLACK,"enamel",6)


func buttress(r: Array) -> void:
	var f := frame_of(r,float(r[5]))
	var d: float=r[3]
	t.rail(Town.v2(f*Vector3(0,0,d*.5)),Town.v2(f*Vector3(0,0,-d*.5)))
	if t.restoring:return
	part(f,Vector3(0,-4.2,0),.5,4.3,d,Color("d5d3cb"),"plaster")
	for i in 7:part(f,Vector3(-.3,-4.2,(i/6.-.5)*(d-.6)),.5,4.,.45,Color("c3c0b6"),"plaster")
	part(f,Vector3(0,.1,0),.62,.08,d+.1,Color("276a4d"),"steel_wall")
	railing(f*Vector3(0,.15,d*.5),f*Vector3(0,.15,-d*.5),1.,Color("276a4d"))


# New brick house with flat brown roofs, its number is not known.
func modern(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+1.)
	var brick := Color("bd8f5a")
	var brown := Color("4a3630")
	rect(f,w,d)
	var low := pos(f,-1.8,0,d*.5+1.9)
	rect(low,6.6,3.8)
	for x: float in [-3.4,0.,3.4]:
		window_at(pos(f,x,3.95,d*.5),1.5,1.6)
		window_at(pos(f,x,1.1,-d*.5,PI),1.4,1.4)
		window_at(pos(f,x,3.95,-d*.5,PI),1.4,1.4)
	for s: int in [-1,1]:
		for z: float in [-3.4,0.,3.4]:
			for y: float in [1.1,3.95]:window_at(pos(f,s*w*.5,y,z,s*PI*.5),1.2,1.45)
	if t.restoring:return
	part(f,Vector3(0,-1.8,0),w+.08,2.,d+.08,PLINTH,"stone")
	part(f,Vector3(0,.2,0),w,6.,d,brick,"brickw")
	part(f,Vector3(0,3.1,0),w+.06,.5,d+.06,brown,"planks")
	part(f,Vector3(0,6.2,0),w+2.2,.34,d+2.2,brown,"planks")
	part(f,Vector3(0,6.54,0),w+1.6,.2,d+1.6,brown.darkened(.25),"steel_wall")
	part(low,Vector3(0,-1.,0),6.6,4.,3.8,brick,"brickw")
	part(low,Vector3(1.4,3.,.3),11.,.3,5.4,brown,"planks")
	shutter(pos(low,-.6,.03,1.9),3.4,2.35,Color("43322d"))
	# Porch on square brick piers beside the garage.
	for x: float in [4.,6.4]:part(low,Vector3(x,-.4,1.9),.45,3.4,.45,brick,"brickw")
	part(pos(f,3.2,.1,d*.5),Vector3.ZERO,1.1,2.25,.1,brown,"paint")


func hood(r: Array) -> void:
	# Tiled hip over the gate in the brick wall.
	var w: float=r[2]
	var f := on_ground(r,0.)
	t.rail(Town.v2(f*Vector3(-w*.5,0,0)),Town.v2(f*Vector3(w*.5,0,0)))
	if t.restoring:return
	for s: int in [-1,1]:part(f,Vector3(s*(w*.5-.25),-.5,0),.55,3.3,.55,Color("bd8f5a"),"brickw")
	part(f,Vector3(0,.05,0),w-1.,2.3,.08,Color("3f2f2b"),"steel_wall")
	hipped(f,w,1.6,2.8,.85,Color("4a3630"),Color("5b463e"),.7)


# Number 15A: a thick white slab over the garage door and a dark entry niche.
func carport(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+.4)
	var brick := Color("bd8757")
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.7,0),w+.08,1.86,d+.08,AGED,"stone")
	part(pos(f,0,0,-.5),Vector3(0,.16,0),w,2.7,d-1.,brick,"brickw")
	var front := pos(f,0,0,d*.5)
	for x: float in [-w*.5+.3,-1.15,w*.5-.3]:part(front,Vector3(x,-.4,-.3),.6,3.26,.6,brick,"brickw")
	part(front,Vector3(-w*.25-.36,.05,-.92),1.3,2.45,.1,Color("1f1917"),"paint")
	part(front,Vector3(-w*.25-.36,.05,-.84),.9,2.1,.06,Color("2f2320"),"steel_wall")
	shutter(pos(front,.87,.05,-.96),2.95,2.4,Color("33251f"))
	var slab := pos(f,0,2.95,.35)
	slab.basis=slab.basis*Basis(R,.05)
	part(slab,Vector3.ZERO,w+1.1,.36,d+1.3,Color("e9e1d2"),"paint")
	part(slab,Vector3(0,.36,0),w+1.2,.07,d+1.4,Color("46342f"),"steel_wall")


# Low white-edged wing between no. 17 and its long outbuilding.
func annex(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+.4)
	rect(f,w,d)
	window_at(pos(f,-1.8,1.7,d*.5),1.3,.6)
	if t.restoring:return
	part(f,Vector3(0,-1.6,0),w+.08,1.75,d+.08,AGED,"stone")
	part(f,Vector3(0,.15,0),w,2.75,d,Color("954230"),"brickw")
	part(f,Vector3(0,2.9,0),w+.5,.24,d+.7,TRIM,"paint")
	part(f,Vector3(0,3.14,0),w+.6,.06,d+.8,Color("4c4a48"),"steel_wall")


# Number 17: the ridge stands left of the middle, the right slope runs lower
# down the wall. A bay with a side light rises under the peak.
func lopsided(f: Transform3D,w: float,d: float,spec: Dictionary) -> void:
	var brick := Color(spec.wall)
	var top := Color(spec.top)
	var h: float=spec.eaves
	var peak: float=h+float(spec.rise)
	var cx: float=spec.lop
	rect(f,w,d)
	var bay := pos(f,cx,0,d*.5+.55)
	rect(bay,3.,1.1)
	for y: float in [1.2,4.3]:
		window_at(pos(bay,.5,y,.55),1.15,1.5)
		window_at(pos(bay,-1.5,y,0,-PI*.5),.75,1.5)
	window_at(pos(f,w*.5-1.9,1.3,d*.5),1.2,1.1)
	for z: float in [-3.4,0.,3.4]:
		for s: int in [-1,1]:window_at(pos(f,s*w*.5,1.25,z,s*PI*.5),1.35,1.35)
	for x: float in [-4.,0.,4.]:window_at(pos(f,x,1.25,-d*.5,PI),1.4,1.4)
	window_at(pos(f,cx,4.3,-d*.5,PI),1.3,1.4)
	if t.restoring:return
	part(f,Vector3(0,-1.8,0),w+.1,2.1,d+.1,PLINTH,"stone")
	part(f,Vector3(0,.3,0),w,h-.3,d,brick,"brickw")
	for s: int in [-1,1]:
		var z := s*d*.5
		var a := f*Vector3(-s*w*.5,h-.02,z)
		var b := f*Vector3(s*w*.5,h-.02,z)
		var c := f*Vector3(cx,peak-.1,z)
		t.quad("brickw",a,b,c,c,brick,Rect2(0,0,w,peak-h))
	# The slab of the bay ends under the slopes of its own width.
	var side := (peak-h)/(w*.5+cx)
	part(bay,Vector3(0,-.6,0),3.,peak-1.5*side+.4,1.1,brick,"brickw")
	t.quad("brickw",bay*Vector3(-1.5,peak-1.5*side-.2,.55),bay*Vector3(1.5,peak-1.5*side-.2,.55),bay*Vector3(0,peak-.1,.55),bay*Vector3(0,peak-.1,.55),brick,Rect2(0,0,3.,1.5*side))
	var over := .5
	var z0 := -d*.5-over
	var z1 := d*.5+1.55
	for s: int in [-1,1]:
		var run := w*.5-s*cx
		var fall := (peak-h)/run
		var e := Vector2(s*(w*.5+over),h-over*fall+.12)
		var m := Vector2(cx,peak+.12)
		var long_ := e.distance_to(m)
		var p := [f*Vector3(e.x,e.y,z1),f*Vector3(e.x,e.y,z0),f*Vector3(m.x,m.y,z0),f*Vector3(m.x,m.y,z1)]
		if s<0:p=[p[1],p[0],p[3],p[2]]
		var low := U*.16
		t.quad("steel_wall",p[0],p[1],p[2],p[3],top,Rect2(0,0,z1-z0,long_))
		t.quad("paint",p[1]-low,p[0]-low,p[3]-low,p[2]-low,TRIM.darkened(.15),Rect2(0,0,z1-z0,long_))
		t.quad("paint",p[0]-low,p[1]-low,p[1],p[0],TRIM,Rect2(0,0,z1-z0,.16))
		for q: Array in [[p[1],p[2]],[p[3],p[0]]]:
			t.quad("paint",q[0]-low,q[1]-low,q[1],q[0],TRIM,Rect2(0,0,long_,.16))
	rod(f*Vector3(cx,peak+.14,z0),f*Vector3(cx,peak+.14,z1),.07,top.darkened(.12),"enamel",7)
	part(pos(f,cx+1.4,peak-1.6,-1.),Vector3.ZERO,.6,2.3,.6,Color("33426f"),"steel_wall")


func lean(r: Array) -> void:
	# Green roller door of no. 18 and the open lean-to over the yard behind it.
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5)
	t.rail(Town.v2(f*Vector3(-w*.5,0,d*.5)),Town.v2(f*Vector3(w*.5,0,d*.5)))
	if t.restoring:return
	var front := pos(f,0,0,d*.5)
	for s: int in [-1,1]:part(front,Vector3(s*(w*.5-.2),-.5,0),.5,2.9,.5,Color("b9ab8c"),"brickw")
	part(front,Vector3(0,2.4,0),w,.3,.4,Color("2e3338"),"enamel")
	shutter(front,w-1.1,2.35,Color("1f5a40"))
	var tint := Color("39403f")
	t.quad("steel_wall",f*Vector3(-w*.5-.3,2.9,d*.5+.5),f*Vector3(w*.5+.3,2.9,d*.5+.5),f*Vector3(w*.5+.3,4.7,-d*.5),f*Vector3(-w*.5-.3,4.7,-d*.5),tint,Rect2(0,0,w,d))
	t.quad("steel_wall",f*Vector3(w*.5+.3,2.86,d*.5+.5),f*Vector3(-w*.5-.3,2.86,d*.5+.5),f*Vector3(-w*.5-.3,4.66,-d*.5),f*Vector3(w*.5+.3,4.66,-d*.5),tint,Rect2(0,0,w,d))
	for s: int in [-1,1]:rod(f*Vector3(s*w*.5,-.3,-d*.5+.3),f*Vector3(s*w*.5,4.6,-d*.5+.3),.05,tint,"steel",6)


func shed(r: Array) -> void:
	# Long red brick outbuilding of no. 17: white fascia, blue sheet falling to the yard.
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,d*.5+.4)
	rect(f,w,d)
	if t.restoring:return
	var brick := Color("964431")
	part(f,Vector3(0,-1.6,0),w+.08,1.75,d+.08,AGED,"stone")
	part(f,Vector3(0,.15,0),w,2.65,d,brick,"brickw")
	for s: int in [-1,1]:
		var a := f*Vector3(s*w*.5,2.8,d*.5)
		var b := f*Vector3(s*w*.5,2.8,-d*.5)
		var c := f*Vector3(s*w*.5,3.2,d*.5)
		if s>0:t.quad("brickw",a,b,b,c,brick,Rect2(0,0,d,.4))
		else:t.quad("brickw",b,a,c,b,brick,Rect2(0,0,d,.4))
	part(f,Vector3(0,2.8,d*.5-.1),w,.42,.2,brick,"brickw")
	var blue := Color("2d48a6")
	t.quad("steel_wall",f*Vector3(w*.5+.3,3.42,d*.5+.45),f*Vector3(w*.5+.3,2.9,-d*.5-.3),f*Vector3(-w*.5-.3,2.9,-d*.5-.3),f*Vector3(-w*.5-.3,3.42,d*.5+.45),blue,Rect2(0,0,d,w))
	part(f,Vector3(0,3.18,d*.5+.42),w+.6,.24,.08,TRIM,"paint")
	t.quad("paint",f*Vector3(-w*.5-.3,3.2,d*.5+.45),f*Vector3(-w*.5-.3,3.2,d*.5),f*Vector3(w*.5+.3,3.2,d*.5),f*Vector3(w*.5+.3,3.2,d*.5+.45),TRIM,Rect2(0,0,w,.5))
	shutter(pos(f,-w*.5,0,0,-PI*.5),2.8,2.3,Color("3a2b28"))
	rod(f*Vector3(5.,3.,-.6),f*Vector3(5.,5.1,-.6),.1,ZINC,"steel",9)
	rod(f*Vector3(5.,5.05,-.6),f*Vector3(5.,5.2,-.6),.17,ZINC,"steel",9)


func porch(r: Array) -> void:
	# White-trimmed porch gable of the grey house.
	var w: float=r[2]
	var d: float=r[3]
	var f := frame_of(r,t.world.ground(r[0],r[1])+.12)
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.,0),w,1.35,d,PLINTH,"stone")
	for x: float in [-.5,-.17,.17,.5]:part(f,Vector3(x*(w-.2),.35,d*.5-.15),.16,2.6,.16,TRIM,"paint")
	pitched(pos(f,0,0,0,-PI*.5),d+1.,w,2.95,[Vector2(1,0),Vector2(0,1.9)],{"wall":"746d64","gable":"746d64","fabric":"planks","planks":1,"verge":"ebe2d2"},Color("6a675f"),.45)
	for s: int in [-1,1]:
		railing(f*Vector3(s*(w*.5-.1),.35,d*.5-.15),f*Vector3(s*(w*.17-.05),.35,d*.5-.15),.9,TRIM)
	part(f,Vector3(0,2.75,d*.5-.15),w,.22,.14,TRIM,"paint")


func pavilion(r: Array) -> void:
	var w: float=r[2]
	var d: float=r[3]
	var f := on_ground(r,0.)
	for x: int in [-1,1]:
		for z: int in [-1,1]:obstacle(f*Vector3(x*(w*.5-.2),0,z*(d*.5-.2)),.12,8)
	if t.restoring:return
	part(f,Vector3(0,-.6,0),w,.72,d,AGED,"stone")
	for x: int in [-1,1]:
		for z: int in [-1,1]:part(f,Vector3(x*(w*.5-.2),.1,z*(d*.5-.2)),.18,2.5,.18,TRIM,"paint")
		railing(f*Vector3(x*(w*.5-.2),.12,d*.5-.2),f*Vector3(x*(w*.5-.2),.12,-d*.5+.2),.9,TRIM)
	part(f,Vector3(0,2.55,0),w,.2,d,TRIM,"paint")
	hipped(f,w,d,2.7,2.1,Color("6a675f"),TRIM,.6)
	part(f,Vector3(w*.2,3.6,0),.5,1.7,.5,Color("4a4f53"),"brickw")

# ---------------------------------------------------------------- frontage

func creeper(item: Dictionary) -> void:
	# Foliage is a multimesh, it is planted on every start, also from the cache.
	var points: Array=item.p
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		var n := roundi(a.distance_to(b)/1.05)
		for j in n:
			var q := a.lerp(b,(j+.5)/n)
			var g := Transform3D(Basis(U,-(b-a).angle()+(PI if j%2 else 0.)),t.gy(q.x,q.y))
			leaves.append(g.translated_local(U*.25).scaled_local(Vector3(1.5,1.75+.12*sin(j*2.1),.62)))


func panel(f: Transform3D,w: float,h: float,kind: String,col: Color,post: Color) -> void:
	match kind:
		"based":
			# Coloured sheets on a masonry footing, a dark rail above.
			part(f,Vector3(0,-.6,0),w+.1,1.,.26,post,"brickw")
			part(f,Vector3(0,.4,0),w,h-.4,.045,col,"steel_wall")
			part(f,Vector3(0,h-.03,0),w,.05,.07,col.darkened(.25),"enamel")
		"slabs":
			# Four cast boards between posts, stained, a row of balusters on top.
			for i in 4:
				var tone := col.lerp(Color("5d6146") if i%2 else Color("8f8063"),dice.randf()*.6)
				part(f,Vector3(0,-.35+i*.5,.01*(i%2)),w+.04,.488,.07,tone,"stone")
			part(f,Vector3(0,h-.06,0),w+.04,.07,.09,col,"stone")
			var n := maxi(4,roundi(w/.24))
			for i in n:part(f,Vector3(w*((i+.5)/n-.5),1.64,0),.075,h-1.7,.06,col.lightened(.05),"stone")
		"creeper":
			part(f,Vector3(0,-.6,0),w+.1,1.,.26,post,"brickw")
			part(f,Vector3(0,.4,0),w,h-.4,.05,Color("4a3a30"),"steel_wall")
		"wave":
			for y: float in [.35,h-.55]:part(f,Vector3(0,y,-.03),w+.04,.06,.045,col.darkened(.15),"planks")
			var n := maxi(3,roundi(w/.15))
			for i in n:
				var u := (i+.5)/n
				var tone := col.lerp(col.lightened(.12),dice.randf())
				part(f,Vector3(w*(u-.5),.04,.01),.135,h-.3+.28*sin(u*PI),.026,tone,"planks")
		"stave":
			part(f,Vector3(0,-.5,0),w+.1,.86,.3,post,"stone")
			for y: float in [.55,h-.3]:part(f,Vector3(0,y,-.03),w+.04,.06,.045,col.darkened(.12),"planks")
			var n := maxi(3,roundi(w/.17))
			for i in n:
				var u := (i+.5)/n
				part(f,Vector3(w*(u-.5),.4,.01),.11,h-.4-.22*sin(u*PI),.026,col,"planks")
		"lath":
			for y: float in [.3,h-.3]:part(f,Vector3(0,y,-.03),w+.06,.07,.04,col.darkened(.1),"paint")
			var n := maxi(3,roundi(w/.2))
			for i in n:part(f,Vector3(w*((i+.5)/n-.5),.06,.01),.1,h-.06,.022,col,"paint")
		"arched":
			part(f,Vector3(0,-.4,0),w+.1,.5,.18,Color("77736b"),"stone")
			for i in 8:
				var u := (i+.5)/8.
				part(f,Vector3(w*(u-.5),.1,0),w/8.+.004,h-.45+.35*sin(u*PI),.045,col,"steel_wall")
			for y: float in [.3,h-.6]:part(f,Vector3(0,y,-.045),w+.04,.05,.04,col.darkened(.2),"enamel")
		"scroll":
			part(f,Vector3(0,-.4,0),w+.1,.5,.2,Color("77736b"),"stone")
			part(f,Vector3(0,.12,0),w,h-.12,.04,col,"steel_wall")
			for x: int in [-1,1]:
				for k in 4:ring(f*Vector3(x*(w*.5-.14),.42+k*.36,.04),f.basis.z,.11,.012,post,"enamel",12,4)
			for y: float in [.16,h-.02]:part(f,Vector3(0,y,.03),w,.035,.03,post,"enamel")
		"diamond":
			part(f,Vector3(0,-.4,0),w+.1,.5,.18,Color("77736b"),"stone")
			part(f,Vector3(0,.12,0),w,h-.12,.045,col,"steel_wall")
			var c := Vector3(0,h*.52,.045)
			for k: float in [.28,.5]:
				var p := [c+Vector3(-k*1.35,0,0),c+Vector3(0,k,0),c+Vector3(k*1.35,0,0),c+Vector3(0,-k,0)]
				for i in 4:rod(f*p[i],f*p[(i+1)%4],.013,post,"enamel",4)
			for x: int in [-1,1]:rod(f*(c+Vector3(x*.68,0,0)),f*Vector3(x*w*.48,h*.52,.045),.013,post,"enamel",4)
			for y: float in [.14,h-.03]:part(f,Vector3(0,y,.03),w,.04,.03,post,"enamel")
		"wrought":
			part(f,Vector3(0,-.6,0),w+.1,.85,.26,post,"brickw")
			for y: float in [.34,.95,h-.12]:part(f,Vector3(0,y,0),w+.04,.04,.03,col,"enamel")
			var n := maxi(3,roundi(w/.14))
			for i in n:part(f,Vector3(w*((i+.5)/n-.5),.3,0),.016,h-.28,.016,col,"enamel")
			var m := maxi(2,roundi(w/.3))
			for i in m:ring(f*Vector3(w*((i+.5)/m-.5),.64,.0),f.basis.z,.13,.014,col,"enamel",10,4)
		_:
			super(f,w,h,kind,col,post)


func tiles(fields: Array) -> void:
	# Checked red and beige paving in front of numbers 12 and 14.
	if t.restoring:return
	for r: Array in fields:
		var f := frame_of(r,0.)
		var w: float=r[2]
		var d: float=r[3]
		var nx := roundi(w/.24)
		var nz := roundi(d/.24)
		var up := func(i: int,j: int) -> Vector3:
			var p := f*Vector3((float(i)/nx-.5)*w,0,(float(j)/nz-.5)*d)
			p.y=ground(p)+.045
			return p
		for i in nx:
			for j in nz:
				var tone := Color("a27f6c") if (i+j)%2 else Color("b29d86")
				t.quad("stone",up.call(i,j+1),up.call(i+1,j+1),up.call(i+1,j),up.call(i,j),tone.lerp(tone.darkened(.12),dice.randf()),Rect2(i*.24,j*.24,.24,.24))


func pits(points: Array) -> void:
	for q: Array in points:
		var p: Vector3=t.gy(q[0],q[1])
		obstacle(p,.12,6)
		# A sapling in every pit.
		leaves.append(Transform3D(Basis(U,p.x),p+U*1.05).scaled_local(Vector3(.75,.9,.75)))
		if t.restoring:continue
		var f := Transform3D(Basis.IDENTITY,p)
		part(f,Vector3(0,-.1,0),1.,.17,1.,Color("4a3b30"),"stone")
		for i in 4:part(f.rotated_local(U,i*PI*.5),Vector3(0,-.05,.5),1.1,.16,.1,Color("a39c90"),"stone")
		rod(p,p+U*1.7,.022,Color("6b5a49"),"planks",5,.012)


func wires(run: Array) -> void:
	var last := []
	for i in run.size():
		var row: Array=run[i]
		var p: Vector3=t.gy(row[0],row[1])
		var h: float=row[2]
		var next: Vector3=t.gy(run[mini(i+1,run.size()-1)][0],run[mini(i+1,run.size()-1)][1])
		var back: Vector3=t.gy(run[maxi(i-1,0)][0],run[maxi(i-1,0)][1])
		var f := Transform3D(Basis(U,-(Town.v2(next)-Town.v2(back)).angle()),p)
		obstacle(p,.14,6)
		if t.restoring:continue
		var wood := wooden and i%2==0
		rod(p-U*.4,p+U*h,.13,Color("85796a") if wood else Color("a9a69c"),"planks" if wood else "stone",7,.09)
		part(f,Vector3(0,h-.6,0),.07,.07,1.2,Color("5a5d5c"),"steel")
		var ends := []
		for q: Array in [[-.55,h-.45],[.55,h-.45],[0.,h+.08]]:
			var e := f*Vector3(0,q[1],q[0])
			ball(e,Vector3(.04,.06,.04),Color("d8dad4"),"enamel",6)
			ends.append(e)
		for k in last.size():
			var line := PackedVector3Array()
			var sag: float=last[k].distance_to(ends[k])*.018
			for j in 7:
				var u := j/6.
				line.append(last[k].lerp(ends[k],u)-U*sag*4.*u*(1.-u))
			pipe(line,.009,Color("33363a"),"steel",3)
		last=ends


# Sportivny Posyolok: canopies of the houses and small things on the verges.
func posyolok(q: Dictionary) -> void:
	for r: Array in q.frames:well_frame(r)
	for run: Array in q.posts:
		wooden=false
		wires(run)
	wooden=true
	for r: Array in q.rails:
		for i in r.size()-1:
			var a: Vector3=t.gy(r[i][0],r[i][1])
			var b: Vector3=t.gy(r[i+1][0],r[i+1][1])
			t.rail(Town.v2(a),Town.v2(b))
			for u: float in [0.,.5,1.]:rod(a.lerp(b,u)-U*.2,a.lerp(b,u)+U*1.,.035,Color("7a3f33"),"enamel",6)
			rod(a+U,b+U,.03,Color("7a3f33"),"enamel",6)
	greenhouse(q.greenhouse)
	for r: Array in q.plastic:greenhouse(r)
	for r: Array in q.gas_feet:obstacle(t.gy(r[0],r[1]),.08,6)
	hut(q.hut)
	swing(q.swing)
	if t.restoring:return
	for r: Array in q.gas_feet:rod(t.gy(r[0],r[1])-U*.3,t.gy(r[0],r[1])+U*float(r[2]),.07 if float(r[2])>3. else .035,Color("9a6a3a"),"enamel",7)
	for r: Array in q.stakes:rod(t.gy(r[0],r[1])-U*.2,t.gy(r[0],r[1])+U*float(r[2]),.05,Color("8a6e58"),"planks",5,.04)
	for r: Array in q.planks:
		for h: float in [.12]:
			var a: Vector3=t.gy(r[0],r[1])+U*h
			var b: Vector3=t.gy(r[2],r[3])+U*h
			var way := (b-a).normalized()
			var side := way.cross(U).normalized()
			part(Transform3D(Basis(way,side.cross(way),side),(a+b)*.5),Vector3.ZERO,a.distance_to(b),.16,.03,Color("8d7460"),"planks")
	for r: Array in q.gas:
		var path := PackedVector3Array()
		for v: Array in r:path.append(t.gy(v[0],v[1])+U*float(v[2]))
		pipe(path,.05,Color("b8873a"),"enamel",7)
	for r: Array in q.tyres:tyre(r)
	for i in q.kerb.size()-1:
		var a: Vector3=t.gy(q.kerb[i][0],q.kerb[i][1])
		var b: Vector3=t.gy(q.kerb[i+1][0],q.kerb[i+1][1])
		var way := (b-a).normalized()
		var side := way.cross(U).normalized()
		part(Transform3D(Basis(way,side.cross(way),side),(a+b)*.5),Vector3(0,-.12,0),a.distance_to(b),.27,.15,Color("aaa59a"),"stone")
	# Number 17: arched parapet over the bay, a dark canopy at the entrance.
	var r: Array=q.house17
	var f := frame_of(r,t.world.ground(r[0],r[1])+.12)
	var z := float(r[3])*.5
	for k in 25:
		var u := (k-12.)/12.
		part(f,Vector3(-3.+u*3.,6.2,z-.1),.255,.5+1.25*sqrt(maxf(0.,1.-u*u*.94)),.34,Color("c2502c"),"brickw")
	hood_arc(pos(f,2.6,2.7,z),3.4,1.7,Color("5c4336"))
	# Number 16: long red lean-to on posts over a turquoise door.
	r=q.house16
	f=frame_of(r,t.world.ground(r[0],r[1])+.12)
	z=float(r[3])*.5
	part(pos(f,.8,2.75,z+1.4).rotated_local(R,.3),Vector3.ZERO,9.6,.07,3.1,Color("c23a34"),"steel_wall")
	for x: float in [-3.8,.8,5.4]:rod(f*Vector3(x,-.2,z+2.7),f*Vector3(x,2.35,z+2.7),.05,Color("8a8d8c"),"enamel",6)
	part(f,Vector3(1.8,.1,z+.05),1.5,2.1,.08,Color("2f8fa0"),"enamel")
	# Number 8: raspberry barrel canopies over the door and the way to the yard.
	r=q.house8
	f=frame_of(r,t.world.ground(r[0],r[1])+.12)
	z=float(r[3])*.5
	hood_arc(pos(f,0.,2.7,z),3.6,1.9,Color("b5262c"))
	rust_brick(f,float(r[2]),float(r[3]))


func rust_brick(f: Transform3D,w: float,d: float) -> void:
	# Number 8: rust-red corners, belt, plinth course and window casings on pale brick.
	var red := Color("a24a38")
	for i in 4:
		var long_ := w if i%2==0 else d
		var g := pos(f,0,0,0,i*PI*.5).translated_local(Vector3(0,0,(d if i%2==0 else w)*.5))
		for s: int in [-1,1]:part(g,Vector3(s*(long_*.5-.36),-.2,.02),.78,6.2,.1,red,"brickw")
		part(g,Vector3(0,3.12,.015),long_,.34,.07,red,"brickw")
		part(g,Vector3(0,5.7,.015),long_,.3,.07,red,"brickw")
		part(g,Vector3(0,.2,.015),long_,.5,.07,red,"brickw")
		var n: int=[4,3,3,2][i]
		for k in n:
			var x := long_*((k+.5)/n-.5)*(.93 if i==0 else .9)
			for s: int in [-1,1]:
				for y: float in [1.05,3.85]:part(g,Vector3(x+s*.92,y,.015),.24,1.85,.08,red,"brickw")
	# Red courses along the gable towards the road and the yard.
	for i: int in [1,3]:
		var g := pos(f,0,0,0,i*PI*.5).translated_local(Vector3(0,0,w*.5))
		for s: int in [-1,1]:
			var a := g*Vector3(s*(d*.5-.1),6.05,.05)
			var b := g*Vector3(0,8.55,.05)
			rod(a,b,.13,red,"brickw",4)


func hut(q: Array) -> void:
	# White boarded hut with a green edge along a flat gable.
	var f := frame_of(q,t.gy(q[0],q[1]).y)
	var w: float=q[2]
	var d: float=q[3]
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-.3,0),w,2.5,d,Color("e3e4de"),"siding_wall")
	for s: int in [-1,1]:
		var a := f*Vector3(s*(w*.5+.25),2.15,d*.5+.2)
		var b := f*Vector3(0,2.95,d*.5+.2)
		var back := f.basis.z*-(d+.4)
		if s>0:t.quad("steel_wall",a,a+back,b+back,b,Color("6f6a63"),Rect2(0,0,d,2.5))
		else:t.quad("steel_wall",a+back,a,b,b+back,Color("6f6a63"),Rect2(0,0,d,2.5))
		for z: float in [0.,1.]:rod(a+back*z,b+back*z,.07,Color("2f9a5f"),"enamel",4)
		var m := f*Vector3(0,2.2,s*d*.5)
		var x := f.basis.x*w*.5*s
		t.quad("siding_wall",m-x,m+x,m+U*.75,m+U*.75,Color("e3e4de"),Rect2(0,0,w,.8))
	part(f,Vector3(-.8,.7,d*.5+.02),.9,.8,.05,Color("4b5a60"),"enamel")
	part(f,Vector3(.9,0,d*.5+.02),.85,1.9,.05,Color("8c8f8a"),"enamel")


func swing(q: Array) -> void:
	var a: Vector3=t.gy(q[0],q[1])
	var b: Vector3=t.gy(q[2],q[3])
	t.rail(Town.v2(a),Town.v2(b))
	if t.restoring:return
	var c := Color("6b4433")
	for p: Vector3 in [a,b]:rod(p-U*.3,p+U*.56,.04,c,"enamel",6)
	rod(a+U*.52,b+U*.52,.035,c,"enamel",6)
	var way := (b-a).normalized()
	var side := way.cross(U).normalized()
	# Tyres half buried and leaning on the bar.
	for u: float in [.24,.86]:
		var m := a.lerp(b,u)+side*.34+U*.27
		var up := (U*.8-side*.6).normalized()
		for k in 14:
			var s0 := TAU*k/14.
			var s1 := TAU*(k+1)/14.
			rod(m+(way*cos(s0)+up*sin(s0))*.27,m+(way*cos(s1)+up*sin(s1))*.27,.095,Color("242425"),"enamel",6)


func hood_arc(f: Transform3D,w: float,d: float,col: Color) -> void:
	var last := Vector3.ZERO
	for i in 9:
		var a := PI*i/8.
		var v := Vector3(-cos(a)*w*.5,sin(a)*.62,0)
		if i:
			var mid := (v+last)*.5
			var turn := atan2(v.y-last.y,v.x-last.x)
			part(pos(f,mid.x,mid.y,d*.5).rotated_local(B,turn),Vector3.ZERO,v.distance_to(last)+.03,.04,d,col,"enamel")
		last=v
	for s: int in [-1,1]:rod(f*Vector3(s*w*.5,-2.8,d-.1),f*Vector3(s*w*.5,.05,d-.1),.035,Color("2c2a2b"),"enamel",6)


func well_frame(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.55,6)
	if t.restoring:return
	var c := Color("d8b02c")
	for k in 3:
		var a := p+Basis(U,k*TAU/3.+.4)*Vector3(0,0,.62)
		var b := p+Basis(U,(k+1)*TAU/3.+.4)*Vector3(0,0,.62)
		rod(a-U*.3,a+U*1.15,.045,c,"enamel",7)
		rod(a+U*1.12,b+U*1.12,.045,c,"enamel",7)


func tyre(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])+U*.05
	for k in 12:
		var a := p+Basis(U,k*TAU/12.)*Vector3(0,0,.3)
		var b := p+Basis(U,(k+1)*TAU/12.)*Vector3(0,0,.3)
		rod(a,b,.1,Color(String(q[2])),"enamel",6)


func greenhouse(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,float(q[4])),p)
	var w: float=q[2]
	var d: float=q[3]
	for s: int in [-1,1]:t.rail(Town.v2(f*Vector3(-w*.5,0,s*d*.5)),Town.v2(f*Vector3(w*.5,0,s*d*.5)))
	if t.restoring:return
	var last := []
	for i in 9:
		var a := PI*i/8.
		var v := Vector3(0,sin(a)*2.1,-cos(a)*d*.5)
		var row := [f*(v+R*-w*.5),f*(v+R*w*.5)]
		if i:t.quad("enamel",last[0],row[0],row[1],last[1],Color("5f7362").lerp(Color("8fa3a4"),clampf(sin(a-PI/16.)*1.15,0.,1.)),Rect2(0,0,1,1))
		last=row
	for k in 7:
		for i in 8:
			var a := PI*i/8.
			var b := PI*(i+1)/8.
			var x := w*(k/6.-.5)
			rod(f*Vector3(x,sin(a)*2.12,-cos(a)*d*.505),f*Vector3(x,sin(b)*2.12,-cos(b)*d*.505),.02,Color("868d8d"),"enamel",4)
	for s: int in [-1,1]:part(f,Vector3(s*w*.5,0,0),.04,1.75,d*.8,Color("66796a"),"enamel")
