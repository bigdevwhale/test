extends "res://game/streets/private_row.gd"
## Kamyshlinskaya: private houses, fences and drives from tools/kamyshlinskaya.py.
## Own shapes: gambrel roof of no. 35, clipped gables of Stadionny 10B, lean-to
## roofs over the stone wall of no. 2 and the yellow gas cabinet at Yasnaya.
const Grass := preload("res://game/streets/tall_grass.gd")
const BLUE_SHEET := Color("28313f")
const BROWN_SHEET := Color("4a3a36")
const ROAD_ANGLE := .988
const GAS_YELLOW := Color("c9972f")
var shape := ""

func replace_house(b: Dictionary) -> bool:
	if not b.has("kam"):return false
	dice.seed=int(b.id)*31+1042
	home(frame_of(b.rect,float(b.y)),float(b.rect[2]),float(b.rect[3]),b.kam)
	return true

func finish() -> void:
	var set_: Dictionary=t.d.kamyshlinskaya
	dice.seed=1042
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for l: Array in set_.leans:lean(l)
	gas_cabinet(set_.cabinet)
	for p: Array in set_.poles:line_post(p)
	overhead(set_.wires)
	for line: Array in set_.spans:overhead(line)
	Grass.plant(self,set_.tufts,1042)
	bus_shelter(set_.stop)
	road_sign(set_.sign)
	logs(set_.logs)

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	shape=spec.roof
	var plan := spec
	if shape=="clip" or shape=="mansard":
		plan=spec.duplicate()
		plan.roof="d" if shape=="clip" else "s"
	super(f,w,d,plan)
	shape=""
	if t.restoring:return
	var h: float=spec.eaves
	if spec.has("corner"):
		for i: int in [-1,1]:
			for j: int in [-1,1]:part(f,Vector3((w*.5-.14)*i,.42,(d*.5-.14)*j),.36,h-.46,.36,Color(spec.corner),"paint")
	if spec.has("arch"):
		# Round-headed attic window over a three-part one, sills well above ground.
		var g := pos(f,0,0,d*.5)
		var dark := Color("4b3428")
		window_at(pos(g,0,2.1,.03),1.75,1.75)
		for x: int in [-1,1]:part(g,Vector3(x*.34,2.1,.16),.07,1.75,.05,dark,"paint")
		part(g,Vector3(0,h+.3,.02),1.9,1.75,.1,dark,"paint")
		window_at(pos(g,0,h+.42,.09),1.6,1.45)
		for x: int in [-1,1]:part(g,Vector3(x*.3,h+.42,.21),.07,1.45,.05,dark,"paint")
		half_round(pos(g,0,h+2.05,.1),.95,dark)
		# Arched doorway in the long side.
		var e := pos(f,w*.5,0,d*.06,PI*.5)
		part(e,Vector3(0,.1,.02),1.3,2.1,.1,Color("3a2a22"),"paint")
		half_round(pos(e,0,2.2,.07),.65,Color("3a2a22"))
		part(pos(f,w*.5,0,-d*.1,PI*.5),Vector3(0,.0,.02),3.8,1.1,.1,Color("a08c74"),"stone")
	if spec.has("skirt"):
		var x := w*.5+.42
		var a := f*Vector3(-x,h-.14,d*.5+.78)
		var b := f*Vector3(x,h-.14,d*.5+.78)
		t.quad("steel_wall",a,b,f*Vector3(x,h+.44,d*.5),f*Vector3(-x,h+.44,d*.5),Color(spec.verge),Rect2(0,0,x*2.,.95))
		part(f,Vector3(0,h-.22,d*.5+.4),x*2.,.09,.8,Color(spec.verge),"paint")
	if spec.has("twin"):
		# Two tall boxed chimneys clad in dark sheet, seen from the corner.
		for q: Vector3 in [Vector3(w*.2,h+1.2,-d*.24),Vector3(-w*.3,h+.7,-d*.36)]:
			part(f,q,1.25,2.7,.8,BROWN_SHEET,"steel_wall")
			part(f,q+U*2.7,1.45,.08,1.,IRON,"enamel")

func pitched(f: Transform3D, w: float, d: float, h: float, profile: Array, spec: Dictionary,
		tint: Color, over := .46, ends := 3) -> void:
	var rise: float=profile[-1].y
	if shape=="mansard" and rise>4.:
		super(f,w,d,h,[Vector2(1,0),Vector2(.66,rise*.62),Vector2(0,rise)],spec,tint,over,ends)
	elif shape=="clip" and rise>4.:
		if t.restoring:return
		clipped(f,w,d,h,rise,spec,tint)
		# The second gable of the same form looks at 8A.
		# It is narrower, stays under the main ridge and ends at the wall.
		var len_ := d*.5+.1
		var mid := pos(f,w*.1,0,-len_*.5-.04,PI*.5)
		clipped(mid,len_,3.7,h+.75,2.6,spec,tint,.45,false)
		var face := pos(f,w*.1,0,-d*.5-.15,PI)
		part(face,Vector3(0,h-.5,-.06),3.7,1.3,.12,Color(spec.gable),"plaster")
		for x: int in [-1,1]:part(pos(f,w*.1+x*1.79,0,-d*.25-.6),Vector3(0,h-.3,0),.12,1.2,d*.5-1.1,Color(spec.gable),"plaster")
		var dark := Color("4b3428")
		part(face,Vector3(0,h+.62,.02),1.34,1.36,.08,dark,"paint")
		window_at(pos(face,0,h+.72,.06),1.12,1.12)
		part(face,Vector3(0,h+.72,.17),.07,1.12,.05,dark,"paint")
		half_round(pos(face,0,h+1.97,.07),.67,dark)
	else:
		super(f,w,d,h,profile,spec,tint,over,ends)

# Steep lower slopes, a flatter top and a small hip over each gable.
func clipped(f: Transform3D, w: float, d: float, h: float, rise: float, spec: Dictionary, tint: Color, over := .7, braces := true) -> void:
	var x := w*.5+over
	var mid := Vector2(d*.28,h+rise*.56)
	var low := Vector2(d*.5+.85,h-.42)
	var cut := x-minf(1.7,w*.3)
	var top := h+rise+.12
	var verge := tint.darkened(.18)
	var wall := Color(spec.gable)
	for s: int in [-1,1]:
		var a := f*Vector3(-s*x,low.y,s*low.x)
		var b := f*Vector3(s*x,low.y,s*low.x)
		var c := f*Vector3(s*x,mid.y+.12,s*mid.x)
		var e := f*Vector3(-s*x,mid.y+.12,s*mid.x)
		var run := low.distance_to(mid)
		var under := U*.12
		t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,run))
		t.quad("planks",b-under,a-under,e-under,c-under,verge,Rect2(0,0,x*2.,run))
		t.quad("paint",a-under,b-under,b,a,verge,Rect2(0,0,x*2.,.12))
		t.quad("paint",b-under,c-under,c,b,verge,Rect2(0,0,run,.12))
		t.quad("paint",e-under,a-under,a,e,verge,Rect2(0,0,run,.12))
		t.quad("steel_wall",e,c,f*Vector3(s*cut,top,0),f*Vector3(-s*cut,top,0),tint,Rect2(0,0,x*2.,mid.x))
		# Hip above the gable, with a dark soffit.
		var p := f*Vector3(s*x,mid.y+.12,mid.x)
		var q := f*Vector3(s*x,mid.y+.12,-mid.x)
		var peak := f*Vector3(s*cut,top,0)
		if s>0:t.quad("steel_wall",p,q,peak,peak,tint,Rect2(0,0,mid.x*2.,2.))
		else:t.quad("steel_wall",q,p,peak,peak,tint,Rect2(0,0,mid.x*2.,2.))
		part(f,Vector3(s*(w*.5+over*.5),mid.y+.0,0),over,.1,mid.x*2.,verge,"planks")
		var g := pos(f,s*w*.5,0,0,s*PI*.5)
		t.quad("plaster",g*Vector3(-d*.5,h-.02,0),g*Vector3(d*.5,h-.02,0),g*Vector3(mid.x,mid.y+.05,0),g*Vector3(-mid.x,mid.y+.05,0),wall,Rect2(0,h,d,mid.y-h))
		if not braces:continue
		for k in maxi(3,roundi(w/2.2)):
			var u := w*((k+.5)/maxi(3,roundi(w/2.2))-.5)
			rod(f*Vector3(u,h-1.05,s*(d*.5+.02)),f*Vector3(u,h-.3,s*(d*.5+.68)),.06,verge,"paint",4)
	rod(f*Vector3(-cut,top,0),f*Vector3(cut,top,0),.08,verge,"enamel",6)

# [x, z, width, depth, angle, height at the wall, height at the house]
func lean(l: Array) -> void:
	if t.restoring:return
	var f := frame_of(l,0.)
	var w: float=l[2]
	var d: float=l[3]
	f.origin.y=ground(f*Vector3(0,0,d*.5))
	var y0: float=l[5]
	var y1: float=l[6]
	var a := f*Vector3(-w*.5,y0,d*.5+.4)
	var b := f*Vector3(w*.5,y0,d*.5+.4)
	var c := f*Vector3(w*.5,y1,-d*.5)
	var e := f*Vector3(-w*.5,y1,-d*.5)
	var run := Vector2(d+.4,y1-y0).length()
	t.quad("steel_wall",a,b,c,e,Color("5f5654"),Rect2(0,0,w,run))
	var low := U*.1
	var n := maxi(4,roundi(w/2.2))
	for i in n:
		# Brown tile sheets alternate with blue-grey ones on the underside.
		var u0 := float(i)/n
		var u1 := float(i+1)/n
		t.quad("steel_wall",b.lerp(a,u0)-low,b.lerp(a,u1)-low,c.lerp(e,u1)-low,c.lerp(e,u0)-low,BLUE_SHEET if i%2 else BROWN_SHEET,Rect2(0,0,w/n,run))
	t.quad("paint",a-low*2.,b-low*2.,b,a,BROWN_SHEET,Rect2(0,0,w,.2))
	for s: int in [-1,1]:
		var p := f*Vector3(s*w*.5,y0,d*.5+.4)
		var q := f*Vector3(s*w*.5,y1,-d*.5)
		if s>0:t.quad("paint",p-low*2.,q-low*2.,q,p,BROWN_SHEET,Rect2(0,0,run,.2))
		else:t.quad("paint",q-low*2.,p-low*2.,p,q,BROWN_SHEET,Rect2(0,0,run,.2))

# Tube frame round the gas valves, with two small warning plates.
func gas_cabinet(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	var w: float=r[2]
	var d: float=r[3]
	rect(f,w,d)
	if t.restoring:return
	for x in 3:
		for z: int in [-1,1]:
			var p := f*Vector3((x-1)*w*.5,0,z*d*.5)
			p.y=ground(p)
			rod(p-U*.3,p+U*1.65,.035,GAS_YELLOW,"enamel",7)
	for y: float in [.35,1.55]:
		for z: int in [-1,1]:rod(f*Vector3(-w*.5,y,z*d*.5),f*Vector3(w*.5,y,z*d*.5),.026,GAS_YELLOW,"enamel",6)
		for x: int in [-1,1]:rod(f*Vector3(x*w*.5,y,-d*.5),f*Vector3(x*w*.5,y,d*.5),.026,GAS_YELLOW,"enamel",6)
	for x: int in [-1,1]:
		var g := pos(f,x*w*.25,0,d*.5+.04)
		part(g,Vector3(0,1.05,0),.62,.42,.02,Color("e2e0d8"),"paint")
		part(g,Vector3(0,1.31,.012),.5,.07,.01,Color("b03a30"),"paint")
	rod(f*Vector3(-w*.3,-.2,0),f*Vector3(-w*.3,.7,0),.05,GAS_YELLOW,"enamel",8)
	rod(f*Vector3(-w*.3,.7,0),f*Vector3(w*.3,.7,0),.05,GAS_YELLOW,"enamel",8)
	rod(f*Vector3(w*.3,.7,0),f*Vector3(w*.3,-.2,0),.05,GAS_YELLOW,"enamel",8)

func half_round(f: Transform3D, r: float, col: Color) -> void:
	var middle := f.origin
	for i in 8:
		var a := f*Vector3(cos(PI*i/8.)*r,sin(PI*i/8.)*r,0)
		var b := f*Vector3(cos(PI*(i+1)/8.)*r,sin(PI*(i+1)/8.)*r,0)
		t.quad("paint",middle,a,b,b,col,Rect2(0,0,r,r))

# Concrete post of the overhead line, as in gorky_street_gardens.gd: a crossarm
# with insulators and, at the corners, a strut. [x, z, height, foot dx, foot dz]
func line_post(p: Array) -> void:
	var o := t.gy(p[0],p[1])
	var h: float=p[2]
	var foot := Vector3(p[3],0,p[4])
	obstacle(o,.15,6)
	if foot.length()>.1:obstacle(t.gy(o.x+foot.x,o.z+foot.z),.12,6)
	if t.restoring:return
	rod(o-U*.4,o+U*(h+.25),.12,Color("a39d92"),"stone",8)
	if foot.length()>.1:
		var q := t.gy(o.x+foot.x,o.z+foot.z)
		if p.size()>5:rod(q-U*.25,o+U*h*.7,.06,Color("4a413a"),"stone",7)
		else:rod(q-U*.25,o+U*h*.82,.115,Color("a29c90"),"stone",8)
	var f := frame_of([o.x,o.z,1.,1.,ROAD_ANGLE],o.y)
	part(f,U*(h-.12),1.2,.07,.07,Color("6c6a66"),"steel")
	for x: float in [-.5,-.17,.17,.5]:rod(f*Vector3(x,h-.05,0),f*Vector3(x,h+.07,0),.03,Color("d8d6cf"),"enamel",6)

# Four wires with a sag from post to post along the verge: [x, z, height].
func overhead(points: Array) -> void:
	if t.restoring:return
	for i in points.size()-1:
		var a := t.gy(points[i][0],points[i][1])+U*float(points[i][2])
		var b := t.gy(points[i+1][0],points[i+1][1])+U*float(points[i+1][2])
		var out := (b-a).cross(U).normalized()
		var sag := .012*a.distance_to(b)
		for side: float in [-.5,-.17,.17,.5]:
			var line := PackedVector3Array()
			for j in 7:
				var k := j/6.
				line.append(a.lerp(b,k)+out*side-U*sag*4.*k*(1.-k))
			pipe(line,.013,Color("2c2d2e"),"steel",3)

# Blue sheet shelter with a grey vaulted top beyond the Yasnaya crossing.
func bus_shelter(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	var w: float=r[2]
	var d: float=r[3]
	var blue := Color("2b559c")
	rect(pos(f,0,0,-d*.5),w,.12)
	for x: int in [-1,1]:rect(pos(f,x*w*.5,0,0),.12,d)
	if t.restoring:return
	part(f,Vector3(0,-.3,.1),w+.3,.36,d+.5,AGED,"stone")
	part(f,Vector3(0,.12,-d*.5),w,1.95,.05,blue,"steel_wall")
	for x: int in [-1,1]:
		part(f,Vector3(x*w*.5,.12,0),.05,1.95,d,blue,"steel_wall")
		rod(f*Vector3(x*w*.5,0,d*.5),f*Vector3(x*w*.5,2.15,d*.5),.035,Color("dfe3e4"),"enamel",7)
	part(f,Vector3(0,.5,-d*.5+.28),w-.4,.07,.36,Color("8a6a4a"),"planks")
	for x: int in [-1,1]:part(f,Vector3(x*w*.3,.06,-d*.5+.28),.06,.45,.3,IRON,"enamel")
	var grey := Color("b9bfc2")
	for i in 8:
		var u0 := i/8.
		var u1 := (i+1)/8.
		var x := w*.5+.15
		var a := f*Vector3(-x,2.1+sin(u0*PI)*.5,(u0-.5)*(d+.4))
		var b := f*Vector3(x,2.1+sin(u0*PI)*.5,(u0-.5)*(d+.4))
		var c := f*Vector3(x,2.1+sin(u1*PI)*.5,(u1-.5)*(d+.4))
		var e := f*Vector3(-x,2.1+sin(u1*PI)*.5,(u1-.5)*(d+.4))
		t.quad("enamel",b,a,e,c,grey,Rect2(0,0,w,.3))
		t.quad("enamel",a-U*.02,b-U*.02,c-U*.02,e-U*.02,grey.darkened(.2),Rect2(0,0,w,.3))
		for s: int in [-1,1]:
			var m := f*Vector3(s*x,2.1,0)
			var p := f*Vector3(s*(x-.01),2.1+sin(u0*PI)*.5,(u0-.5)*(d+.4))
			var q := f*Vector3(s*(x-.01),2.1+sin(u1*PI)*.5,(u1-.5)*(d+.4))
			if s>0:t.quad("enamel",q,p,m,m,grey,Rect2(0,0,1.,.5))
			else:t.quad("enamel",p,q,m,m,grey,Rect2(0,0,1.,.5))

# Two plates seen from behind at the lower bend.
func road_sign(r: Array) -> void:
	var o := t.gy(r[0],r[1])
	obstacle(o,.06,6)
	if t.restoring:return
	var f := frame_of([o.x,o.z,1.,1.,r[2]],o.y)
	rod(o-U*.3,o+U*3.3,.035,ZINC,"enamel",7)
	for y: float in [2.05,2.72]:part(f,Vector3(0,y,.05),.6,.6,.02,Color("c9d3d8"),"enamel")

func logs(r: Array) -> void:
	var f := frame_of([r[0],r[1],1.,1.,r[2]],0.)
	f.origin.y=ground(f.origin)
	rect(f,5.,1.6)
	if t.restoring:return
	for k in 4:
		for i in 6-k:
			var z := (i-(5-k)*.5)*.27
			rod(f*Vector3(-2.4,.12+k*.235,z),f*Vector3(2.4+dice.randf_range(-.2,.2),.12+k*.235,z),.13,Color("7d7466").darkened(dice.randf()*.2),"post",7)
