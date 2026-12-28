extends "res://game/streets/park_ridge_houses.gd"
## Private houses, fences, garages and the yellow gas main of Shkolnaya.
## Outlines and measurements come from tools/shkolnaya.py. In every frame
## local Z faces the carriageway and local X runs to the viewer's right.
const GAS := Color("c9a030")
const IRON_POST := Color("33302e")
const PLINTH := Color("8b867c")
const FLAT_FABRIC := {"stone":true}

func frame_of(r: Array, y: float) -> Transform3D:
	return Transform3D(Basis(U,-float(r[4])),Vector3(r[0],y,r[1]))

func replace_house(b: Dictionary) -> bool:
	if not b.has("shk"):return false
	dice.seed=int(b.id)*31+1104
	home(frame_of(b.rect,float(b.y)),float(b.rect[2]),float(b.rect[3]),b.shk)
	return true

func finish() -> void:
	var set_: Dictionary=t.d.shkolnaya
	dice.seed=1104
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.shk)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for p: Array in set_.pipes:gas(p)
	pavilion(set_.well)
	figure(set_.figure)

# ---------------------------------------------------------------- houses

func body(f: Transform3D, w: float, d: float, h: float, spec: Dictionary) -> void:
	rect(f,w+.08,d+.08)
	if t.restoring:return
	var wall := Color(spec.wall)
	part(f,Vector3(0,-1.9,0),w+.1,2.31,d+.1,PLINTH,"stone")
	if spec.has("halves"):
		var other: Array=spec.halves
		var cut := w*float(spec.share)
		part(f,Vector3((cut-w)*.5,.41,0),cut,h-.41,d,wall,spec.fabric)
		part(f,Vector3(cut*.5,.41,0),w-cut,h-.41,d+.02,Color(other[0]),other[1])
	elif spec.has("low"):
		part(f,Vector3(0,.41,0),w,2.3,d,Color(spec.low),spec.fabric)
		part(f,Vector3(0,2.71,0),w,h-2.71,d,wall,spec.fabric)
	else:
		part(f,Vector3(0,.41,0),w,h-.41,d,wall,spec.fabric)
	if spec.has("quoins"):
		var tone := Color(spec.quoins)
		for i: int in [-1,1]:
			for k in int(h/.52):
				var e := .5 if k%2 else .33
				part(f,Vector3((w*.5-e*.5+.035)*i,.47+k*.52,d*.5-e*.5+.035),e,.4,e,tone,"brickw")
	if spec.has("band"):
		part(f,Vector3(0,h-.36,d*.5+.02),w+.03,.38,.06,Color(spec.band),"siding_wall")

# Each slope follows a profile from the eaves to the ridge, given as
# [distance from the ridge / half depth, height]. Ends are closed walls.
func pitched(f: Transform3D, w: float, d: float, h: float, profile: Array, spec: Dictionary,
		tint: Color, over := .46, ends := 3) -> void:
	if t.restoring:return
	var verge := Color(spec.get("verge","dddbd2"))
	var gable := Color(spec.get("gable",spec.wall))
	var fabric: String="planks" if spec.has("planks") else ("brickw" if spec.fabric=="brickw" and gable.is_equal_approx(Color(spec.wall)) else "siding_wall")
	var x := w*.5+over
	for side: int in [-1,1]:
		for i in profile.size()-1:
			var lo: Vector2=profile[i]
			var hi: Vector2=profile[i+1]
			var z0 := lo.x*d*.5
			var y0 := h+lo.y+.12
			if i==0:
				var fall := (hi.y-lo.y)/((lo.x-hi.x)*d*.5)
				z0+=over
				y0-=fall*over
			var z1 := hi.x*d*.5
			var y1 := h+hi.y+.12
			var a := f*Vector3(-side*x,y0,side*z0)
			var b := f*Vector3(side*x,y0,side*z0)
			var c := f*Vector3(side*x,y1,side*z1)
			var e := f*Vector3(-side*x,y1,side*z1)
			var run := Vector2(z0-z1,y1-y0).length()
			t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,run))
			var low := U*.13
			t.quad("paint",b-low,a-low,e-low,c-low,verge.darkened(.12),Rect2(0,0,x*2.,run))
			if i==0:
				t.quad("paint",a-low,b-low,b,a,verge,Rect2(0,0,x*2.,.13))
				rod(a+f.basis.z*.06*side,b+f.basis.z*.06*side,.055,verge,"enamel",6)
			t.quad("paint",b-low,c-low,c,b,verge,Rect2(0,0,run,.13))
			t.quad("paint",e-low,a-low,a,e,verge,Rect2(0,0,run,.13))
			var gx := w*.5
			for s: int in [-1,1]:
				if not (ends&(1 if s<0 else 2)):continue
				var p := f*Vector3(s*gx,h+lo.y-.01,side*lo.x*d*.5)
				var q := f*Vector3(s*gx,h+lo.y-.01,0)
				var m := f*Vector3(s*gx,h+hi.y,0)
				var n := f*Vector3(s*gx,h+hi.y,side*hi.x*d*.5)
				if side*s>0:t.quad(fabric,p,q,m,n,gable,Rect2(0,h+lo.y,lo.x*d*.5,hi.y-lo.y))
				else:t.quad(fabric,q,p,n,m,gable,Rect2(0,h+lo.y,lo.x*d*.5,hi.y-lo.y))
	var top: Vector2=profile[profile.size()-1]
	rod(f*Vector3(-x-.02,h+top.y+.13,0),f*Vector3(x+.02,h+top.y+.13,0),.075,tint.darkened(.12),"enamel",7)

func hipped(f: Transform3D, w: float, d: float, h: float, rise: float, tint: Color, verge: Color, over := .5) -> void:
	if t.restoring:return
	var x := w*.5+over
	var z := d*.5+over
	var y0 := h+.08
	var y1 := h+rise+.08
	var rx := maxf(x-z,.18)
	var rz := maxf(z-x,0.)
	var sl := Vector2(z,rise).length()
	for s: int in [-1,1]:
		t.quad("steel_wall",f*Vector3(-s*x,y0,s*z),f*Vector3(s*x,y0,s*z),f*Vector3(s*rx,y1,s*rz),f*Vector3(-s*rx,y1,s*rz),tint,Rect2(0,0,x*2.,sl))
		t.quad("steel_wall",f*Vector3(s*x,y0,s*z),f*Vector3(s*x,y0,-s*z),f*Vector3(s*rx,y1,-s*rz),f*Vector3(s*rx,y1,s*rz),tint,Rect2(0,0,z*2.,sl))
		for e: int in [-1,1]:
			rod(f*Vector3(s*x,y0,e*z),f*Vector3(s*rx,y1,e*rz),.05,tint.darkened(.1),"enamel",6)
	part(f,Vector3(0,h-.05,0),x*2.,.13,z*2.,verge)
	rod(f*Vector3(-rx,y1,0),f*Vector3(rx,y1,0),.065,tint.darkened(.1),"enamel",6)

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var h: float=spec.eaves
	var rise: float=spec.rise
	var tint := Color(spec.top)
	var verge := Color(spec.get("verge","dddbd2"))
	body(f,w,d,h,spec)
	var tall := h>4.
	var levels := 2 if h>5.2 else 1
	var gables: Array[Transform3D]=[]
	match String(spec.roof):
		"hip":
			hipped(f,w,d,h,rise,tint,verge)
		"d":
			var g := pos(f,0,0,0,-PI*.5)
			pitched(g,d,w,h,[Vector2(1,0),Vector2(0,rise)],spec,tint)
			gables=[pos(f,0,0,d*.5),pos(f,0,0,-d*.5,PI)]
		"gambrel":
			var g := pos(f,0,0,0,-PI*.5)
			pitched(g,d,w,h,[Vector2(1,0),Vector2(.68,rise*.62),Vector2(0,rise)],spec,tint)
			gables=[pos(f,0,0,-d*.5,PI)]
		"tier":
			# A lower skirt of lighter sheets carries a steep dark attic.
			pitched(f,w,d,h,[Vector2(1,0),Vector2(.62,rise*.34)],spec,Color(spec.skirt),.5)
			pitched(f,w*.86,d*.62,h+rise*.34,[Vector2(1,0),Vector2(0,rise*.66)],spec,tint,.3)
			gables=[pos(f,w*.5,0,0,PI*.5),pos(f,-w*.5,0,0,-PI*.5)]
		_:
			if spec.has("halves"):
				var second := spec.duplicate()
				second.wall=spec.halves[0]
				second.gable=spec.halves[0]
				var cut := w*float(spec.share)
				pitched(pos(f,(cut-w)*.5,0,0),cut,d,h,[Vector2(1,0),Vector2(0,rise)],spec,Color(spec.halves[2]),.4,1)
				pitched(pos(f,cut*.5,0,0),w-cut,d,h+.04,[Vector2(1,0),Vector2(0,rise)],second,tint,.4,2)
			else:
				pitched(f,w,d,h,[Vector2(1,0),Vector2(0,rise)],spec,tint)
			gables=[pos(f,w*.5,0,0,PI*.5),pos(f,-w*.5,0,0,-PI*.5)]
	var wide := 1.62 if spec.has("wide") else 1.42
	var high := 1.42
	var floor_y := func(k: int) -> float:return 1.24+k*2.78
	# Front, rear and side windows. The front count comes from the pictures.
	var n := int(spec.front)
	# Projecting parts of the front cover the wall behind them.
	var covered: Array[Vector2]=[]
	if spec.has("cross"):covered.append(Vector2(spec.cross[0],float(spec.cross[1])*.5))
	if spec.has("tower"):covered.append(Vector2(spec.tower[0],float(spec.tower[1])*.5))
	if spec.has("bay"):covered.append(Vector2(w*.13,float(spec.bay)))
	for i in n:
		var x := w*((i+.5)/n-.5)*.93
		var hidden := false
		for c in covered:
			if absf(x-c.x)<c.y+wide*.5+.12:
				# Slide a half-covered window clear of the bay, drop the rest.
				var clear := c.x+signf(x-c.x)*(c.y+wide*.5+.3)
				if absf(clear-x)<1.1 and absf(clear)<w*.5-wide*.5-.25:x=clear
				else:hidden=true
		if hidden:continue
		for k in levels:window_at(pos(f,x,floor_y.call(k),d*.5),wide,high)
	if tall and levels==1:
		for i in n:window_at(pos(f,w*((i+.5)/n-.5)*.9,1.24 if i%2 else 1.24,d*.5),wide,high)
	for side: int in [-1,1]:
		var count := int(spec.get("left" if side<0 else "right",maxi(1,floori(d/4.6))))
		var wall_ := pos(f,side*w*.5,0,0,side*PI*.5)
		for k in levels:
			for i in count:
				window_at(pos(wall_,d*((i+.5)/count-.5)*.9,floor_y.call(k),0),wide*.92,high*.95)
	var rear := int(spec.get("back",maxi(2,floori(w/3.9))))
	for k in levels:
		for i in rear:window_at(pos(f,w*((i+.5)/rear-.5)*.92,floor_y.call(k),-d*.5,PI),wide*.9,high*.95)
	if spec.has("plain"):gables.clear()
	# Attic lights sit in the gables.
	for g in gables:
		var ah := minf(1.24,rise*.36)
		window_at(pos(g,0,h+rise*.2,0),.86 if rise<4. else 1.15,ah)
	if spec.has("strip"):
		for i in int(spec.strip):
			window_at(pos(f,(i-(int(spec.strip)-1)*.5)*1.42,h+rise*.24,d*.5),1.3,1.32)
	if spec.has("tall"):
		window_at(pos(f,w*.5,h+.42,0,PI*.5),1.28,1.5)
	if spec.has("strips"):
		for k in 3:window_at(pos(f,-w*.5+1.05,1.1+k*2.15,d*.5),.68,1.62)
	if spec.has("cross"):
		var c: Array=spec.cross
		var bay := pos(f,c[0],0,d*.5-.6)
		var small := spec.duplicate()
		small.erase("halves")
		if not t.restoring:
			part(bay,Vector3(0,.41,0),c[1],h-.41,2.2,Color(spec.wall),spec.fabric)
			part(bay,Vector3(0,-1.6,0),c[1]+.08,2.01,2.28,PLINTH,"stone")
		var deep := d*.5+1.
		pitched(pos(f,c[0],0,d*.5+.5-deep*.5,-PI*.5),deep,c[1],h,[Vector2(1,0),Vector2(0,c[2])],small,Color(spec.get("crosstop",spec.top)),.34,2)
		var face := pos(f,c[0],0,d*.5+.5)
		if spec.has("cafe"):shopfront(face)
		else:
			for k in levels:window_at(pos(face,float(spec.get("aside",0.)),floor_y.call(k),0),1.7,1.5)
		window_at(pos(face,0,h+c[2]*.16,0),.9,minf(1.2,c[2]*.42))
	if spec.has("vents"):
		# Row of small cellar windows in a blank end wall: side, count.
		var end := pos(f,float(spec.vents[0])*w*.5,0,0,float(spec.vents[0])*PI*.5)
		for i in int(spec.vents[1]):window_at(pos(end,d*((i+.5)/float(spec.vents[1])-.5)*.8,1.5,0),.62,.5)
	if spec.has("patch") and not t.restoring:
		# One owner renewed the middle of the long shared roof.
		var q: Array=spec.patch
		var fall := rise/(d*.5)
		for side: int in [1]:
			var z := d*.5+.48
			var low := h-.48*fall+.17
			var a := f*Vector3(q[0]-q[1]*.5,low,z)
			var b := f*Vector3(q[0]+q[1]*.5,low,z)
			t.quad("steel_wall",a,b,f*Vector3(q[0]+q[1]*.5,h+rise+.17,0),f*Vector3(q[0]-q[1]*.5,h+rise+.17,0),Color(q[2]),Rect2(0,0,q[1],Vector2(z,rise).length()))
		var dormer := pos(f,q[0]+.7,h+rise*.42,d*.5*.45)
		part(dormer,Vector3(0,-.35,0),1.5,1.55,1.9,Color(spec.wall),"planks")
		part(dormer,Vector3(0,1.2,.05),1.8,.1,2.2,IRON,"enamel")
		window_at(pos(dormer,0,.02,.96),.98,.98)
	if spec.has("tower"):
		# Tall front gable with a round-headed window and a low porch wing.
		var q: Array=spec.tower
		var g := pos(f,q[0],0,(q[2]-d)*.5+.9)
		var up := spec.duplicate()
		up.gable=spec.wall
		up.erase("tower")
		body(g,q[1],q[2],q[3],up)
		pitched(pos(g,0,0,0,-PI*.5),q[2],q[1],q[3],[Vector2(1,0),Vector2(0,1.9)],up,tint,.42)
		var front_ := pos(g,0,0,float(q[2])*.5)
		window_at(pos(front_,0,3.45,0),1.36,1.5)
		if not t.restoring:
			for i in 9:
				var a := PI*(i+.5)/9.
				part(pos(front_,0,4.95,.03)*Transform3D(Basis(B,a-PI*.5),Vector3.ZERO),Vector3(0,.72,0),.3,.2,.12,Color(spec.trim),"stone")
		window_at(pos(front_,-.1,.72,0),2.6,2.05)
		if not t.restoring:part(front_,Vector3(0,2.98,.75),4.9,.18,1.9,tint,"steel_wall")
	if spec.has("bay"):
		var r: float=spec.bay
		var g := pos(f,w*.13,0,d*.5-.35)
		obstacle(g.origin,r*.95,10)
		if not t.restoring:
			for i in 5:
				var a := (i-2)*PI*.25
				var q := pos(g,sin(a)*r*.92,0,cos(a)*r*.92,a)
				part(q,Vector3(0,.41,-.12),r*.79,h-.41,.3,Color(spec.wall),"brickw")
				part(q,Vector3(0,-1.6,-.12),r*.81,2.01,.36,PLINTH,"stone")
				var peak := pos(g,0,h+1.95,-.2).origin
				var wide_ := r*.52
				t.quad("steel_wall",q*Vector3(-wide_,h-.08,.45),q*Vector3(wide_,h-.08,.45),peak,peak,tint,Rect2(0,0,wide_*2.,r+.8))
				for s: int in [-1,1]:part(q,Vector3(s*r*.38,.41,.04),.16,h-.5,.12,Color(spec.trim),"brickw")
		for i in [1,2,3]:
			var a: float=(i-2)*PI*.25
			window_at(pos(g,sin(a)*r*.92,.96,cos(a)*r*.92+.02,a),1.3,1.85)
	if spec.has("porch"):
		if not t.restoring:
			var g := pos(f,-w*.18 if spec.roof=="d" else w*.2,0,d*.5+1.05)
			for s: int in [-1,1]:part(g,Vector3(s*1.35,.0,.85),.24,2.75,.24,Color(spec.wall),spec.fabric)
			part(g,Vector3(0,-1.2,0),3.2,1.56,2.1,PLINTH,"stone")
			var porch := spec.duplicate()
			porch.fabric="siding_wall"
			pitched(pos(g,0,0,0,-PI*.5),2.3,3.1,2.72,[Vector2(1,0),Vector2(0,.95)],porch,tint,.25)
		rect(pos(f,-w*.18 if spec.roof=="d" else w*.2,0,d*.5+1.05),3.2,2.1)
	stack(f,w,d,h+rise,spec)
	# The way in is from the garden side, as at most of these houses.
	entrance(pos(f,-w*.5,0,-d*.24,-PI*.5) if spec.roof!="d" else pos(f,w*.5,0,-d*.2,PI*.5),tint)
	drain(f,w,d,h,1 if int(f.origin.x)%2 else -1)

func shopfront(f: Transform3D) -> void:
	# The cafe in no. 28: a dark signboard above a red double door. The words
	# cannot be made out in the picture, so the board stays plain.
	for s: int in [-1,1]:window_at(pos(f,s*2.25,1.15,0),1.15,1.5)
	if not t.restoring:
		part(f,Vector3(0,.36,.05),1.72,2.36,.1,FRAME)
		for s: int in [-1,1]:part(f,Vector3(s*.41,.38,.1),.78,2.2,.06,Color("6d3029"),"paint")
		part(f,Vector3(0,3.02,.12),3.3,.86,.12,Color("2d2b2c"),"enamel")
		part(f,Vector3(0,2.92,.55),2.6,.09,1.1,Color("6d3029"),"steel_wall")
	part(f,Vector3(0,-1.6,.8),2.8,1.95,1.6,AGED,"stone")
	t.add_deck(pos(f,0,0,.8),2.8,1.6,f.origin.y+.35)

func figure(p: Array) -> void:
	# Welded man of machine parts by the cafe car park.
	var f := Transform3D(Basis(U,.35),t.gy(p[0],p[1]))
	obstacle(f.origin,.42,8)
	if t.restoring:return
	var tone := Color("8b8f91")
	part(f,Vector3(0,-.2,0),1.,.27,.7,AGED,"stone")
	for s: int in [-1,1]:
		rod(f*Vector3(s*.15,.07,0),f*Vector3(s*.17,.55,.04),.06,tone,"steel",8)
		ball(f*Vector3(s*.17,.57,.04),Vector3.ONE*.085,ZINC,"steel",8)
		rod(f*Vector3(s*.17,.57,.04),f*Vector3(s*.12,1.02,0),.075,tone,"steel",8)
		part(f,Vector3(s*.16,.07,.07),.13,.09,.3,ZINC,"steel")
		ball(f*Vector3(s*.31,1.53,0),Vector3.ONE*.1,ZINC,"steel",8)
		rod(f*Vector3(s*.31,1.53,0),f*Vector3(s*.45,1.2,.07),.05,tone,"steel",8)
		rod(f*Vector3(s*.45,1.2,.07),f*Vector3(s*.4,.95,.31),.045,tone,"steel",8)
	part(f,Vector3(0,1.,0),.34,.17,.22,ZINC,"steel")
	part(f,Vector3(0,1.17,0),.5,.43,.27,tone,"steel")
	ring(f*Vector3(0,1.4,.145),f.basis.z,.12,.022,ZINC,"steel",14,6)
	rod(f*Vector3(0,1.6,0),f*Vector3(0,1.7,0),.055,ZINC,"steel",8)
	part(f,Vector3(0,1.69,0),.25,.27,.24,tone,"steel")
	for s: int in [-1,1]:ball(f*Vector3(s*.06,1.85,.125),Vector3.ONE*.028,IRON,"enamel",6)

func entrance(f: Transform3D, tint: Color) -> void:
	if not t.restoring:
		part(f,Vector3(0,.41,.05),1.06,2.1,.08,FRAME)
		part(f,Vector3(0,.41,.09),.94,2.02,.06,Color("5c4338"),"paint")
		part(pos(f,0,2.72,.6).rotated_local(R,.13),Vector3.ZERO,1.7,.07,1.25,tint,"steel_wall")
	part(f,Vector3(0,-1.2,.55),1.5,1.58,1.1,AGED,"stone")
	t.add_deck(pos(f,0,0,.55),1.5,1.1,f.origin.y+.38)

func stack(f: Transform3D, w: float, d: float, top: float, spec: Dictionary) -> void:
	if t.restoring:return
	var col := Color(spec.get("stack","9b8f80"))
	var long_ := 2.3 if spec.has("long") else .58
	var x := w*(-.14 if spec.roof!="d" else .1)
	var z := -.5 if spec.roof!="hip" else -d*.2
	if spec.has("wide"):
		x=w*.4
		z=0.
		long_=.95
	part(f,Vector3(x,top-1.4,z),long_,2.05,.56,col,"brickw")
	part(f,Vector3(x,top+.64,z),long_+.12,.07,.68,col.darkened(.3),"stone")
	part(f,Vector3(x,top+.86,z),long_+.2,.05,.76,IRON,"enamel")
	for s: int in [-1,1]:part(f,Vector3(x+s*(long_*.5-.06),top+.7,z),.04,.17,.5,IRON,"enamel")

# ---------------------------------------------------------------- frontage

func ground(p: Vector3) -> float:
	return t.world.ground(p.x,p.z)

func lockup(g: Dictionary) -> void:
	var r: Array=g.rect
	var w: float=r[2]
	var d: float=r[3]
	var h: float=g.h
	var f := frame_of(r,0.)
	f.origin.y=ground(f*Vector3(0,0,d*.5+.4))+.03
	rect(f,w,d)
	if t.restoring:return
	var wall := Color(g.wall)
	var top := Color(g.top)
	var door := Color(g.door)
	part(f,Vector3(0,-1.7,0),w+.08,1.86,d+.08,AGED,"stone")
	part(f,Vector3(0,.16,0),w,h-.16,d,wall,g.fabric)
	var bays := int(g.bays)
	if w>7.5 and g.kind!="barrel":bays=2
	for i in bays:
		var c := pos(f,w*((i+.5)/bays-.5),0,d*.5)
		var dw := minf(2.95,w/bays-.75)
		if g.kind=="pediment" and w>6.:c=pos(f,w*.17,0,d*.5)
		part(c,Vector3(0,.0,-.02),dw+.24,2.28,.12,IRON_POST,"enamel")
		part(c,Vector3(0,.03,.05),dw,2.16,.05,door,"steel_wall" if g.fabric!="planks" else "planks")
		for s: int in [0,1]:part(c,Vector3((s-.5)*.05,.03,.08),.025,2.16,.02,door.darkened(.25),"enamel")
		part(c,Vector3(.24,1.05,.11),.05,.16,.05,ZINC,"enamel")
	match String(g.kind):
		"flat":
			part(f,Vector3(0,h,.0),w+.3,.17,d+.42,top,"steel_wall")
		"shed":
			part(pos(f,0,h+.12,0).rotated_local(R,.07),Vector3.ZERO,w+.4,.13,d+.7,top,"steel_wall")
		"pediment":
			var cap := {"wall":g.wall,"gable":g.wall if g.fabric!="brickw" or wall.s>.2 else "e3e1d9","fabric":"plaster","verge":"e3e1d9"}
			pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,w*.36)],cap,top,.3)
			if w>6.:window_at(pos(f,0,h+w*.08,d*.5),.8,.95)
		"barrel":
			var steps := 9
			for i in steps:
				var a := PI*i/steps
				var b := PI*(i+1)/steps
				var p0 := Vector2(-cos(a)*(w*.5+.12),h+sin(a)*1.75)
				var p1 := Vector2(-cos(b)*(w*.5+.12),h+sin(b)*1.75)
				t.quad("steel_wall",f*Vector3(p1.x,p1.y,d*.5+.25),f*Vector3(p1.x,p1.y,-d*.5-.1),f*Vector3(p0.x,p0.y,-d*.5-.1),f*Vector3(p0.x,p0.y,d*.5+.25),top,Rect2(0,0,d,p0.distance_to(p1)))
				t.quad("steel_wall",f*Vector3(p0.x,h,d*.5+.12),f*Vector3(p1.x,h,d*.5+.12),f*Vector3(p1.x,p1.y,d*.5+.12),f*Vector3(p0.x,p0.y,d*.5+.12),top.darkened(.1),Rect2(0,0,p1.x-p0.x,1.7))

func pillar(p: Vector3, axis: Basis, h: float, col: Color, stout: bool) -> void:
	var f := Transform3D(axis,p)
	if stout:
		part(f,Vector3(0,-.6,0),.4,h+.72,.4,col,"brickw")
		part(f,Vector3(0,h+.12,0),.5,.07,.5,Color("a8a297"),"stone")
	else:
		part(f,Vector3(0,-.4,0),.07,h+.46,.07,col,"enamel")

func fence(item: Dictionary) -> void:
	var points: Array=item.p
	var kind: String=item.kind
	var h: float=item.h
	var col := Color(item.c)
	var post := Color(item.post)
	# Masonry posts are the reddish and cream ones, steel posts are dark.
	var stout := post.v>.55 and kind!="mesh"
	if kind=="kerb":h-=.2
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/float(item.gap)))
		var p: Vector3=t.gy(a.x,a.y)
		var along := Basis(U,-(b-a).angle())
		if i==0:pillar(p,along,h,post,stout)
		for j in n:
			var c := a.lerp(b,float(j+1)/n)
			var q: Vector3=t.gy(c.x,c.y)
			var axis := p.direction_to(q)
			var f := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(p+q)*.5)
			panel(f,p.distance_to(q)-(.4 if stout else .06),h,kind,col,post)
			pillar(q,along,h,post,stout)
			p=q

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	match kind:
		"sheet":
			var tone := col.lerp(col.lightened(.1),dice.randf())
			part(f,Vector3(0,-.4,0),w+.1,.5,.18,Color("77736b"),"stone")
			part(f,Vector3(0,.12,0),w,h-.12,.045,tone,"steel_wall")
			for y: float in [.34,h-.2]:part(f,Vector3(0,y,-.045),w+.04,.05,.04,col.darkened(.2),"enamel")
			part(f,Vector3(0,h-.01,0),w,.035,.075,col.darkened(.12),"enamel")
		"mesh":
			for y: float in [.1,h-.05]:part(f,Vector3(0,y,.03),w+.02,.055,.05,post,"enamel")
			part(f,Vector3(0,.16,0),w-.1,h-.24,.03,col,"steel_wall")
		"panel":
			part(f,Vector3(0,-.4,0),w+.1,.5,.2,Color("8b867c"),"stone")
			part(f,Vector3(0,.13,0),w,h-.2,.06,col,"paint")
			part(f,Vector3(0,h-.05,0),w,.05,.09,post,"enamel")
		"kerb":
			# Dry terrace wall of the local flat rubble.
			for k in 4:
				var tone := col.lerp(Color("8d7a63") if k%2 else Color("cbb596"),dice.randf()*.7)
				part(f,Vector3(.05*sin(k*2.7),-.45+k*.25,.02*(k%2)),w+.12,.245,.42,tone,"stone")
		"brick","stone":
			var mat := "brickw" if kind=="brick" else "stone"
			part(f,Vector3(0,-.7,0),w+.12,.95,.34,post.darkened(.1),"stone")
			part(f,Vector3(0,.25,0),w+.1,h-.25,.24,col,mat)
			part(f,Vector3(0,h,0),w+.1,.075,.36,Color("6c5148") if kind=="brick" else post,"stone")
		"bars":
			part(f,Vector3(0,-.5,0),w+.1,.72,.24,post,"brickw")
			for y: float in [.32,h-.12]:part(f,Vector3(0,y,0),w+.04,.04,.03,col,"enamel")
			var n := maxi(3,roundi(w/.17))
			for i in n:part(f,Vector3(w*((i+.5)/n-.5),.24,0),.019,h-.24,.019,col,"enamel")
		"picket":
			for y: float in [.28,h-.28]:part(f,Vector3(0,y,-.03),w+.04,.065,.045,col.darkened(.12),"planks")
			var n := maxi(3,roundi(w/.15))
			for i in n:
				var tone := col.lerp(col.lightened(.14),dice.randf())
				part(f,Vector3(w*((i+.5)/n-.5),.05,.01),.088,h-.05+.03*sin(i*4.3),.026,tone,"planks")

func gate(g: Dictionary) -> void:
	var w: float=g.w
	var h: float=g.h
	var kind: String=g.kind
	var f := Transform3D(Basis(U,-float(g.a)),Vector3(g.x,0,g.z))
	var l := f*Vector3(-w*.5,0,0)
	var r := f*Vector3(w*.5,0,0)
	l.y=ground(l)
	r.y=ground(r)
	f.origin.y=maxf(l.y,r.y)
	t.rail(Town.v2(l),Town.v2(r))
	if t.restoring:return
	var col := Color(g.c)
	var post := Color(g.post)
	var stout := post.v>.55
	for p in [l,r]:pillar(p,f.basis,h+.1,post,stout)
	if kind=="portal":
		# Rubble-faced arch over the wrought gate at 8A.
		for s: int in [-1,1]:part(f,Vector3(s*(w*.5+.12),-.5,0),.86,h+.75,.62,post,"stone")
		for i in 11:
			var a := PI*(i+.5)/11.
			var q := pos(f,-cos(a)*(w*.5+.1),h+.1+sin(a)*1.25,0)
			q.basis=q.basis*Basis(B,PI*.5-a)
			part(q,Vector3(0,-.27,0),.66,.54,.58,post.lerp(Color("8a5c46"),.35*(i%2)),"stone")
	var ww := w-(.42 if stout else .1)
	for s: int in [-1,1]:
		var leaf := f.translated_local(Vector3(s*ww*.25,.1,0))
		var lw := ww*.5-.03
		if kind=="wrought" or kind=="bars" or kind=="portal":
			for y: float in [.05,.75,h-.25]:part(leaf,Vector3(0,y,0),lw,.045,.04,col,"enamel")
			if kind!="bars":part(leaf,Vector3(0,.08,0),lw,.66,.02,col,"steel_wall")
			var n := maxi(4,roundi(lw/.16))
			for i in n:
				var x := lw*((i+.5)/n-.5)
				var rise := h-.2+(.3*(1.-absf(x*s-lw*.5)/lw) if kind!="bars" else 0.)
				part(leaf,Vector3(x,.03,0),.02,rise,.02,col,"enamel")
		elif kind=="arch" or kind=="canopy":
			var n := 6
			for i in n:
				var x := lw*((i+.5)/n-.5)
				var u := (x*s+lw*.5)/lw
				part(leaf,Vector3(x,0,0),lw/n+.005,h-.32+.34*sqrt(maxf(0.,1.-u*u)),.04,col,"steel_wall")
			for y: float in [.12,h-.5]:part(leaf,Vector3(0,y,-.04),lw,.05,.04,col.darkened(.2),"enamel")
		else:
			part(leaf,Vector3.ZERO,lw,h-.12,.045,col,"steel_wall")
			for y: float in [.0,h-.17]:part(leaf,Vector3(0,y,.02),lw,.05,.05,col.darkened(.18),"enamel")
		part(leaf,Vector3(-s*(lw*.5-.09),.95,.05),.045,.2,.05,ZINC,"enamel")
	if kind=="canopy":
		for i in 7:
			var a := PI*(i+.5)/7.
			var q := pos(f,-cos(a)*(w*.5+.25),h+.45+sin(a)*.62,0)
			q.basis=q.basis*Basis(B,PI*.5-a)
			part(q,Vector3.ZERO,.98,.05,1.7,Color("2f7f72"),"enamel")
		for s: int in [-1,1]:rod(f*Vector3(s*w*.5,h,0),f*Vector3(s*w*.5,h+.55,0),.03,post)

func gas(points: Array) -> void:
	var path := PackedVector3Array()
	for p: Array in points:
		path.append(Vector3(p[0],t.world.ground(p[0],p[1])+float(p[2]),p[1]))
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var plan := Town.v2(a).distance_to(Town.v2(b))
		if not t.restoring:
			# Follow the lie of the land between posts, stay level over lanes.
			var n := maxi(1,ceili(plan/6.))
			var last := a
			for j in n:
				var u := float(j+1)/n
				var q := a.lerp(b,u)
				if plan>12. and float(points[i][2])<3.:
					q.y=lerpf(q.y,t.world.ground(q.x,q.z)+lerpf(points[i][2],points[i+1][2],u),.8 if j<n-1 else 0.)
				rod(last,q,.052,GAS,"enamel",8)
				if j<n-1:ball(q,Vector3.ONE*.058,GAS,"enamel",7)
				last=q
			ball(b,Vector3.ONE*.07,GAS,"enamel",8)
		if plan<1.:continue
		var k := maxi(1,roundi(plan/6.5))
		for j in k+1:
			if j==k and i<path.size()-2 and Town.v2(path[i+1]).distance_to(Town.v2(path[i+2]))>=1.:continue
			var q := a.lerp(b,clampf(float(j)/k,.02,.98))
			var g := ground(q)
			# Tall spans stand on their end posts and leave the drive free.
			if float(points[i][2])>2.7 and j>0 and j<k:continue
			obstacle(Vector3(q.x,g,q.z),.07,6)
			if t.restoring:continue
			var top := q.y
			if plan>12. and float(points[i][2])<3. and j>0 and j<k:
				top=lerpf(q.y,g+lerpf(points[i][2],points[i+1][2],float(j)/k),.8)
			rod(Vector3(q.x,g-.3,q.z),Vector3(q.x,top-.04,q.z),.034,IRON_POST,"enamel",7)

func pavilion(r: Array) -> void:
	# Timber shelter over a spring at no. 50, four yellow posts and a shingle tent.
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	rect(f,1.2,1.2)
	if t.restoring:return
	for x: int in [-1,1]:
		for z: int in [-1,1]:part(f,Vector3(x*1.05,-.4,z*1.05),.13,2.9,.13,Color("c79a35"),"paint")
	var wood := Color("8d7560")
	for i in 4:
		var q := pos(f,0,0,0,i*PI*.5)
		var peak := f*Vector3(0,4.25,0)
		t.quad("planks",q*Vector3(-1.5,2.35,1.5),q*Vector3(1.5,2.35,1.5),peak,peak,wood,Rect2(0,0,3.,2.4))
		t.quad("planks",q*Vector3(1.5,2.33,1.5),q*Vector3(-1.5,2.33,1.5),peak-U*.05,peak-U*.05,wood.darkened(.3),Rect2(0,0,3.,2.4))
		for j in 5:
			var x := (j-2)*.6
			var a := q*Vector3(x-.3,2.37,1.51)
			var b := q*Vector3(x+.3,2.37,1.51)
			var c := q*Vector3(x,1.95,1.53)
			t.quad("planks",c,b,a,a,wood.lightened(.1),Rect2(0,0,.6,.4))
			t.quad("planks",c,a,b,b,wood.lightened(.1),Rect2(0,0,.6,.4))
	part(f,Vector3(0,-.3,0),1.2,1.05,1.2,Color("80624a"),"planks")
	ball(f*Vector3(0,4.5,0),Vector3(.2,.28,.2),ZINC,"steel",10)
	rod(f*Vector3(0,4.7,0),f*Vector3(0,5.35,0),.022,ZINC,"steel",6)
