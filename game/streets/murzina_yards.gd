extends "res://game/streets/west_lanes.gd"
## Private part of Ibraya Murzina from tools/murzina_yards.py. Houses, garages
## and fences use the shared parts, here are the sheds, the rubble wall, the
## brick hut, the lattice mast and the plates of the panoramas.
const Steel := Color("8a8f92")

func far(set_: Dictionary) -> void:
	dice.seed=1147
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for s: Dictionary in set_.sheds:shed(s)
	for s: Dictionary in set_.terrace:
		if s.has("top"):shed(s)
		else:terrace(s)
	dirt_mats()
	if not t.restoring:roadway(.8,.1,set_.yard)
	Grass.plant(self,set_.herbs,1148,2.3)
	for q: Array in set_.rough:rough(q)
	hut(set_.hut)
	mast(set_.mast)
	for q: Array in set_.plates:plate(q)
	banner(set_.banner)
	for p: Array in set_.poles:line_post(p)
	for line: Array in set_.wires:overhead(line)
	Grass.plant(self,set_.tufts,1147)

# Long low building under a pitched roof with its ridge along the front.
func shed(item: Dictionary) -> void:
	var r: Array=item.rect
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=item.h
	f.origin.y=(ground(f*Vector3(-w*.4,0,d*.5))+ground(f*Vector3(w*.4,0,d*.5)))*.5+.05
	if item.has("end"):f.origin.y=ground(f*Vector3(w*.5,0,0))+.05
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.8,0),w+.06,2.,d+.06,AGED,"stone")
	part(f,Vector3(0,.2,0),w,h-.2,d,Color(item.wall),item.fabric)
	pitched(f,w,d,h,[Vector2(1,0),Vector2(0,item.rise)],{"wall":item.wall,"gable":item.wall,"fabric":item.fabric,"verge":item.verge},Color(item.top),.35)
	for q: Array in item.doors:
		var g := pos(f,q[0],0,d*.5) if not item.has("end") else pos(f,w*.5,0,q[0],PI*.5)
		part(g,Vector3(0,0,-.02),float(q[1])+.2,float(q[2])+.12,.1,IRON_POST,"enamel")
		part(g,Vector3(0,.03,.05),q[1],q[2],.05,Color(q[3]),"steel_wall")
		part(g,Vector3(0,.03,.08),.025,q[2],.02,Color(q[3]).darkened(.3),"enamel")

# Piece of the white wall of nos. 21-23 with its gates and a low coping.
func terrace(item: Dictionary) -> void:
	var r: Array=item.rect
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=item.h
	f.origin.y=(ground(f*Vector3(-w*.4,0,d*.5))+ground(f*Vector3(w*.4,0,d*.5)))*.5+.05
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.6,0),w,1.75,d,Color("a5a199"),"stone")
	part(f,Vector3(0,.15,0),w,h-.15,d,Color(item.wall),item.fabric)
	part(f,Vector3(0,h,0),w+.02,.07,d+.16,Color(item.cap),"stone")
	for q: Array in item.doors:
		var g := pos(f,q[0],0,d*.5)
		part(g,Vector3(0,0,-.02),float(q[1])+.16,float(q[2])+.1,.08,Color(q[3]).darkened(.35),"enamel")
		for s: int in [-1,1]:
			var leaf := pos(g,s*float(q[1])*.25,.04,.05)
			part(leaf,Vector3.ZERO,float(q[1])*.5-.02,float(q[2])-.04,.05,Color(q[3]),"paint")
			for y: float in [.3,1.1,1.9]:part(leaf,Vector3(0,y,.035),float(q[1])*.5-.1,.05,.02,Color(q[3]).darkened(.12),"enamel")

# Wall of rubble between two points: x, z, x, z, height.
func rough(q: Array) -> void:
	var a := t.gy(q[0],q[1])
	var b := t.gy(q[2],q[3])
	var f := frame_of([(a.x+b.x)*.5,(a.z+b.z)*.5,1.,1.,atan2(b.z-a.z,b.x-a.x)],minf(a.y,b.y))
	var w := Vector2(b.x-a.x,b.z-a.z).length()
	rect(f,w,.45)
	if t.restoring:return
	clad(f,Vector3(0,-.4,0),w,float(q[4])+.4,.45)

# Transformer hut of pale brick with a flat slab and one white door.
func hut(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	f.origin.y=ground(f*Vector3(0,0,d*.5))+.08
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.8,0),w+.1,2.,d+.1,AGED,"stone")
	part(f,Vector3(0,.2,0),w,3.1,d,Color("b9ad98"),"brickw")
	part(f,Vector3(0,3.3,0),w+.5,.2,d+.5,Color("8f8e88"),"stone")
	var g := pos(f,-w*.22,0,d*.5)
	part(g,Vector3(0,.1,.0),1.5,2.35,.1,IRON_POST,"enamel")
	part(g,Vector3(0,.12,.05),1.36,2.24,.06,Color("dfe0db"),"paint")

# Four wooden legs braced with planks, two crossarms.
func mast(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	obstacle(o,.8,8)
	if t.restoring:return
	var h: float=q[2]
	var wood := Color("6b5f52")
	var at := func(i: int,y: float) -> Vector3:
		var k := lerpf(.75,.16,y/h)
		return o+Vector3((1. if i in [0,3] else -1.)*k,y,(1. if i<2 else -1.)*k)
	for i in 4:
		rod(at.call(i,0.)-U*.4,at.call(i,h),.075,wood,"post",7)
		for k in 6:
			var y0 := h*k/6.
			var y1 := h*(k+1)/6.
			rod(at.call(i,y0),at.call((i+1)%4,y1),.035,wood.darkened(.1),"post",5)
	for y: float in [h-.3,h-1.3]:
		part(Transform3D(Basis(U,.5),o),U*y,2.6,.12,.12,wood.darkened(.15),"planks")
		for x: float in [-1.15,1.15]:rod(Transform3D(Basis(U,.5),o)*Vector3(x,y+.12,0),Transform3D(Basis(U,.5),o)*Vector3(x,y+.3,0),.045,Color("d8d6cf"),"enamel",6)

# "Main road" and "uneven road" on tubes beside Vysokovoltnaya.
func plate(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	obstacle(o,.06,6)
	if t.restoring:return
	rod(o-U*.3,o+U*2.9,.035,ZINC,"enamel",7)
	var f := Transform3D(Basis(U,-.56),o+U*2.55)
	if q[2]=="main":
		f.basis=f.basis*Basis(B,PI*.25)
		for s: int in [-1,1]:
			part(f,Vector3(0,-.25,s*.045),.5,.5,.012,Color("e9e9e4"),"enamel")
			part(f,Vector3(0,-.17,s*.056),.34,.34,.012,Color("dba616"),"enamel")
	else:
		for s: int in [-1,1]:
			var g := f.translated_local(Vector3(0,-.2,s*.045))
			for k: Array in [[.36,Color("b3261e"),0.],[.24,Color("e9e9e4"),.006]]:
				var r: float=k[0]
				var a := g*Vector3(-r,-.1+(.36-r)*.55,s*k[2])
				var b := g*Vector3(r,-.1+(.36-r)*.55,s*k[2])
				var c := g*Vector3(0,-.1+(.36-r)*.55+r*1.72,s*k[2])
				if s>0:t.quad("enamel",a,b,c,c,k[1],Rect2(0,0,.7,.6))
				else:t.quad("enamel",b,a,c,c,k[1],Rect2(0,0,.7,.6))

# Cloth without words on the front wall of no. 71: house x, z, angle, half depth, shift, sill, width, height.
func banner(q: Array) -> void:
	if t.restoring:return
	var f := frame_of([q[0],q[1],1.,1.,q[2]],t.world.ground(q[0],q[1])+.12)
	part(pos(f,q[4],0,q[3]),Vector3(0,q[5],.06),q[6],q[7],.03,Color("c9c4b8"),"paint")
