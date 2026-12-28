extends "res://game/streets/shkolnaya.gd"
## Rows of private houses described by tools/private_street.py: Sovetskaya and
## the streets that follow. House and fence parts are shared with Shkolnaya.
const STONE_CAP := Color("a9aaa5")

## Cottages of Druzhby Narodov have a script of their own.
var druzhby

func replace_house(b: Dictionary) -> bool:
	if b.has("druzhby"):
		if not druzhby:druzhby=load("res://game/streets/druzhby.gd").new(t,230)
		return druzhby.replace_house(b)
	if not b.has("row"):return false
	dice.seed=int(b.id)*31+1086
	home(frame_of(b.rect,float(b.y)),float(b.rect[2]),float(b.rect[3]),b.row)
	return true

func finish() -> void:
	for key: String in t.d.get("rows",{}):
		var set_: Dictionary=t.d.rows[key]
		dice.seed=1086
		for item: Dictionary in set_.extra:
			var r: Array=item.rect
			home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.row)
		for g: Dictionary in set_.garages:lockup(g)
		for f: Dictionary in set_.fences:fence(f)
		for g: Dictionary in set_.gates:gate(g)
		for p: Array in set_.pipes:gas(p)
		for a: Dictionary in set_.awnings:awning(a)
		for r: Array in set_.tunnels:tunnel(r)
		for r: Array in set_.get("arches",[]):arch_garage(r)
		if set_.has("booth"):booth(set_.booth)
		if set_.has("thujas") and druzhby:druzhby.finish_set(set_)

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	super(f,w,d,spec)
	if spec.roof=="jerkin":jerkin(f,w,d,float(spec.eaves),float(spec.rise),spec)
	if spec.has("turret"):turret(f,spec)
	if spec.has("glass"):glasshouse(f,d,spec.glass)
	if not t.restoring:
		for v: Array in spec.get("flues",[]):
			# Capped chimneys above the slope at their place.
			var peak: float=float(spec.eaves)+float(spec.rise)
			var col := Color(spec.stack)
			var g := pos(f,v[0],0,v[1])
			part(g,Vector3(0,peak-2.6,0),v[2],2.6+float(v[3])-.55,float(v[2])*.62,col,"steel_wall")
			part(g,Vector3(0,peak+float(v[3])-.5,0),float(v[2])+.14,.09,float(v[2])*.62+.14,col.darkened(.35),"enamel")
			part(g,Vector3(0,peak+float(v[3])-.22,0),float(v[2])+.2,.06,float(v[2])*.62+.2,IRON,"enamel")
			for s: int in [-1,1]:part(g,Vector3(s*float(v[2])*.42,peak+float(v[3])-.42,0),.04,.22,.3,IRON,"enamel")
	if spec.has("veranda"):veranda(f,w,d,spec.veranda)
	if t.restoring:return
	if spec.has("door"):
		# Glazed white door inside the porch, seven steps up from the garden.
		var g := pos(f,spec.door[0],0,d*.5+.06)
		part(g,Vector3(0,.36,.04),1.9,2.6,.1,Color(spec.wall),spec.fabric)
		part(g,Vector3(0,.4,.1),1.12,2.16,.08,Color(spec.door[1]),"paint")
		part(g,Vector3(0,.96,.15),.72,1.36,.02,Color("6d7c80"),"enamel")
	if spec.has("shutter"):
		var s: Array=spec.shutter
		var g := pos(f,s[0],0,d*.5+.05)
		part(g,Vector3(0,.02,.0),float(s[1])+.3,float(s[2])+.18,.1,IRON_POST,"enamel")
		part(g,Vector3(0,.04,.06),s[1],s[2],.06,Color(s[3]),"steel_wall")

# Steep roof with small hips cut off the tops of both gables.
func jerkin(f: Transform3D, w: float, d: float, h: float, rise: float, spec: Dictionary) -> void:
	if t.restoring:return
	var tint := Color(spec.top)
	var verge := Color(spec.verge)
	var x := w*.5+.45
	var z := d*.5+.5
	var y0 := h-.38
	var cut := .62
	var ym := h+rise*cut+.12
	var yt := h+rise+.12
	var zm := d*.5*(1.-cut)+.08
	var xt := x-1.9
	for s: int in [-1,1]:
		var a := f*Vector3(-s*x,y0,s*z)
		var b := f*Vector3(s*x,y0,s*z)
		var c := f*Vector3(s*x,ym,s*zm)
		var e := f*Vector3(-s*x,ym,s*zm)
		var m := f*Vector3(s*xt,yt,0)
		var n := f*Vector3(-s*xt,yt,0)
		t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,Vector2(z-zm,ym-y0).length()))
		t.quad("steel_wall",e,c,m,n,tint,Rect2(0,0,x*2.,Vector2(zm,yt-ym).length()))
		t.quad("paint",b-U*.12,a-U*.12,e-U*.12,c-U*.12,verge.darkened(.2),Rect2(0,0,x*2.,4.))
		t.quad("paint",a-U*.13,b-U*.13,b,a,verge,Rect2(0,0,x*2.,.13))
		rod(b,c,.07,verge,"enamel",6)
		rod(a,e,.07,verge,"enamel",6)
		# Clipped gable end.
		var p := f*Vector3(s*x,ym,zm*s)
		var q := f*Vector3(s*x,ym,-zm*s)
		t.quad("steel_wall",p,q,f*Vector3(s*xt,yt,0),f*Vector3(s*xt,yt,0),tint,Rect2(0,0,zm*2.,2.6))
		rod(p,q,.07,verge,"enamel",6)
		var gx := s*w*.5
		var zc := d*.5*(1.-cut)
		t.quad("brickw",f*Vector3(gx,h-.01,s*d*.5),f*Vector3(gx,h-.01,-s*d*.5),f*Vector3(gx,h+rise*cut,-s*zc),f*Vector3(gx,h+rise*cut,s*zc),Color(spec.gable),Rect2(0,h,d,rise*cut))
		for k: int in [-1,1]:window_at(pos(f,gx,h+.75,k*1.5,s*PI*.5),.95,1.25)
		# Snow guards halfway up the slope.
		for i in 13:
			var u := lerpf(-x+.6,x-.6,i/12.)
			var r := f*Vector3(u,lerpf(y0,ym,.3)+.09,s*lerpf(z,zm,.3))
			t.box("enamel",Transform3D(f.basis,r),Vector3(.34,.12,.05),verge.darkened(.15),true)
	rod(f*Vector3(-xt,yt,0),f*Vector3(xt,yt,0),.085,verge,"enamel",7)

# Eight-sided wing under a tall tent roof.
func turret(f: Transform3D, spec: Dictionary) -> void:
	var v: Array=spec.turret
	var g := pos(f,v[0],0,v[1])
	var r: float=v[2]
	var h: float=v[3]
	obstacle(g.origin,r*.94,10)
	var side := 2.*r*tan(PI/8.)
	for i in 8:
		var q := pos(g,0,0,0,(i+.5)*PI*.25)
		if not t.restoring:
			part(q,Vector3(0,.41,r-.16),side+.05,h-.41,.32,Color(spec.wall),spec.fabric)
			part(q,Vector3(0,-1.8,r-.14),side+.1,2.21,.4,PLINTH,"stone")
			var e := (r+.55)*tan(PI/8.)
			var peak := g*Vector3(0,h+float(v[4]),0)
			var a := q*Vector3(-e,h-.12,r+.55)
			var b := q*Vector3(e,h-.12,r+.55)
			t.quad("steel_wall",a,b,peak,peak,Color(spec.top),Rect2(0,0,e*2.,Vector2(r,v[4]).length()))
			t.quad("paint",a-U*.13,b-U*.13,b,a,Color(spec.verge),Rect2(0,0,e*2.,.13))
			t.quad("paint",b-U*.02,a-U*.02,g*Vector3(0,h-.1,0),g*Vector3(0,h-.1,0),Color(spec.verge).darkened(.2),Rect2(0,0,e*2.,r))
			rod(b,peak,.06,Color(spec.verge),"enamel",6)
		if i in [0,1,6,7]:window_at(pos(q,0,1.25,r),1.35,1.35)
	if not t.restoring:rod(g*Vector3(0,h+float(v[4])-.1,0),g*Vector3(0,h+float(v[4])+.7,0),.06,Color(spec.verge),"enamel",7)

# Glazed lean-to along the front: shift, length, depth.
func glasshouse(f: Transform3D, d: float, v: Array) -> void:
	var g := pos(f,v[0],0,d*.5)
	var w: float=v[1]
	var deep: float=v[2]
	rect(pos(g,0,0,deep*.5),w,deep)
	if t.restoring:return
	var glass_ := Color("b9c6c4")
	part(pos(g,0,0,deep*.5),Vector3(0,-1.6,0),w,2.1,deep,PLINTH,"stone")
	t.quad("enamel",g*Vector3(-w*.5,1.75,deep),g*Vector3(w*.5,1.75,deep),g*Vector3(w*.5,3.,0),g*Vector3(-w*.5,3.,0),glass_,Rect2(0,0,w,deep))
	part(g,Vector3(0,.5,deep-.03),w,1.25,.04,glass_.darkened(.12),"enamel")
	for s: int in [-1,1]:part(pos(g,s*w*.5,0,deep*.5),Vector3(0,.5,0),.04,1.3,deep,glass_.darkened(.15),"enamel")
	for i in 7:
		var x := w*(i/6.-.5)
		rod(g*Vector3(x,1.78,deep+.02),g*Vector3(x,3.03,0),.035,Color("e6e6e0"),"enamel",5)
		rod(g*Vector3(x,.5,deep+.02),g*Vector3(x,1.78,deep+.02),.035,Color("e6e6e0"),"enamel",5)

# Tall brick garage on the shore road: a wide gable, a blind half-round panel
# of pale stone, a stone band and a dark sectional door. From av_s1080.
func arch_garage(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	f.origin.y=ground(f*Vector3(0,0,d*.5+.5))+.03
	rect(f,w,d)
	if t.restoring:return
	var brick := Color("a14d38")
	var stone_ := Color("cfc6b2")
	var top := Color("3f8a52")
	var h := 4.35
	var rise := 3.45
	part(f,Vector3(0,-1.8,0),w+.1,2.05,d+.1,AGED,"stone")
	part(f,Vector3(0,.2,0),w-.24,h-.2,d-.24,brick,"brickw")
	pitched(pos(f,0,0,0,-PI*.5),d-.24,w-.24,h,[Vector2(1,0),Vector2(0,rise)],
		{"wall":"a14d38","gable":"a14d38","fabric":"brickw","verge":"2f7044"},top,.5)
	var face := pos(f,0,0,d*.5-.12)
	for s: int in [-1,1]:
		# Corner piers and the inner piers beside the door.
		part(face,Vector3(s*(w*.5-.42),.0,.08),.84,h+.1,.3,brick,"brickw")
		part(face,Vector3(s*2.25,.0,.08),.62,3.15,.28,brick,"brickw")
		part(face,Vector3(s*(w*.5-.42),3.12,.1),.92,.34,.34,stone_,"stone")
		part(face,Vector3(s*(w*.5-1.25),.2,.03),.1,2.9,.1,brick.darkened(.12),"brickw")
	part(face,Vector3(0,3.12,.1),5.,.34,.3,stone_,"stone")
	part(face,Vector3(0,3.46,.08),5.3,.42,.24,brick,"brickw")
	part(face,Vector3(0,3.88,.08),w-.3,.3,.18,brick.darkened(.06),"brickw")
	part(face,Vector3(0,.0,.02),3.94,3.1,.1,brick.darkened(.2),"brickw")
	part(face,Vector3(0,.0,.06),3.45,2.72,.1,Color("443832"),"paint")
	for k in 5:part(face,Vector3(0,.5+k*.52,.115),3.45,.03,.02,Color("2f2825"),"enamel")
	# Half-round panel with a brick rim.
	var c := face*Vector3(0,4.52,.06)
	for i in 14:
		var a := PI*i/14.
		var b := PI*(i+1)/14.
		var p := face*Vector3(cos(a)*1.32,4.52+sin(a)*1.32,.06)
		var q := face*Vector3(cos(b)*1.32,4.52+sin(b)*1.32,.06)
		t.quad("stone",c,p,q,q,stone_,Rect2(0,0,1.3,.3))
		var m := (a+b)*.5
		var g := pos(face,cos(m)*1.43,4.52+sin(m)*1.43,.05)
		g.basis=g.basis*Basis(B,m-PI*.5)
		part(g,Vector3(0,-.12,0),.33,.24,.16,brick.lightened(.06),"brickw")
	part(face,Vector3(0,4.4,.05),3.1,.13,.18,brick.lightened(.05),"brickw")

# Glazed lean-to: side -1 left, 1 right, 0 front, depth, length, shift along the wall.
func veranda(f: Transform3D, w: float, d: float, v: Array) -> void:
	var side := int(v[0])
	var deep := float(v[1])
	var long_ := float(v[2])
	var g := pos(f,v[3],0,d*.5) if side==0 else pos(f,side*w*.5,0,v[3],side*PI*.5)
	var c := pos(g,0,0,deep*.5)
	rect(c,long_+.06,deep)
	var tint := Color(v[4])
	if not t.restoring:
		part(c,Vector3(0,-1.7,0),long_+.08,2.1,deep+.06,PLINTH,"stone")
		part(c,Vector3(0,.4,0),long_,1.92,deep,Color(v[5]),"planks")
		var x := long_*.5+.3
		var a := g*Vector3(-x,2.24,deep+.38)
		var b := g*Vector3(x,2.24,deep+.38)
		var e := g*Vector3(x,3.14,.0)
		var h := g*Vector3(-x,3.14,.0)
		var run := Vector2(deep+.38,.9).length()
		t.quad("steel_wall",a,b,e,h,tint,Rect2(0,0,x*2.,run))
		var low := U*.09
		t.quad("paint",b-low,a-low,h-low,e-low,tint.darkened(.35),Rect2(0,0,x*2.,run))
		t.quad("paint",a-low,b-low,b,a,tint.darkened(.12),Rect2(0,0,x*2.,.09))
		for s: int in [-1,1]:
			# Cheeks under the slope.
			var p := g*Vector3(s*long_*.5,2.3,deep)
			var q := g*Vector3(s*long_*.5,2.3,0)
			var m := g*Vector3(s*long_*.5,3.08,0)
			if s<0:t.quad("planks",q,p,p,m,Color(v[5]),Rect2(0,0,deep,.8))
			else:t.quad("planks",p,q,m,p,Color(v[5]),Rect2(0,0,deep,.8))
	var n := maxi(1,floori(long_/2.2))
	for i in n:window_at(pos(g,long_*((i+.5)/n-.5),1.16,deep),1.35,1.02)

func pillar(p: Vector3, axis: Basis, h: float, col: Color, stout: bool) -> void:
	super(p,axis,h,col,stout)
	if stout:
		# Pressed steel cap, a low pyramid.
		var f := Transform3D(axis,p+U*(h+.19))
		for i in 4:
			var q := pos(f,0,0,0,i*PI*.5)
			var peak := f*Vector3(0,.2,0)
			t.quad("enamel",q*Vector3(-.26,0,.26),q*Vector3(.26,0,.26),peak,peak,STONE_CAP,Rect2(0,0,.5,.3))

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	match kind:
		"slats":
			# Sheets laid with the ribs level, on a brick footing.
			part(f,Vector3(0,-.5,0),w+.1,.68,.26,post.darkened(.12),"brickw")
			var n := maxi(4,roundi((h-.2)/.17))
			for i in n:
				var y := .2+(h-.2)*i/n
				part(f,Vector3(0,y,.012*(i%2)),w+.02,(h-.2)/n-.018,.04,col.lerp(col.lightened(.12),.5*(i%2)),"paint")
		"leaf":
			part(f,Vector3(0,-.5,0),w+.4,.98,.3,post,"stone")
			part(f,Vector3(0,.5,0),w+.36,h-.5,.03,col,"paint")
			for y: float in [.52,h-.05]:part(f,Vector3(0,y,.03),w+.36,.05,.05,Color("3a2c2c"),"enamel")
			for i in 5:
				var x := w*((i+.5)/5.-.5)
				part(f,Vector3(x,.55,.03),.025,h-.62,.03,col.darkened(.28),"enamel")
			ring(f*Vector3(0,.5+(h-.5)*.5,.035),f.basis.z,.27,.014,col.darkened(.28),"enamel",18,5)
		"stone_sheet":
			part(f,Vector3(0,-.5,0),w+.1,.75,.34,post,"stone")
			part(f,Vector3(0,.25,0),w,h-.32,.045,col,"steel_wall")
			part(f,Vector3(0,h-.08,0),w,.05,.08,col.darkened(.15),"enamel")
		_:
			super(f,w,h,kind,col,post)

# Bent polycarbonate on four posts.
func awning(a: Dictionary) -> void:
	var r: Array=a.rect
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=a.h
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			var p := f*Vector3(x*(w*.5-.1),0,z*(d*.5-.1))
			obstacle(Vector3(p.x,ground(p),p.z),.07,6)
			if not t.restoring:rod(Vector3(p.x,ground(p)-.3,p.z),f*Vector3(x*(w*.5-.1),h,z*(d*.5-.1)),.04,IRON_POST,"enamel",7)
	if t.restoring:return
	var tint := Color(a.c)
	for i in 8:
		var u0 := float(i)/8.
		var u1 := float(i+1)/8.
		var p := f*Vector3(-w*.5,h+sin(u0*PI)*.62,(u0-.5)*(d+.4))
		var q := f*Vector3(w*.5,h+sin(u0*PI)*.62,(u0-.5)*(d+.4))
		var m := f*Vector3(w*.5,h+sin(u1*PI)*.62,(u1-.5)*(d+.4))
		var n := f*Vector3(-w*.5,h+sin(u1*PI)*.62,(u1-.5)*(d+.4))
		t.quad("enamel",q,p,n,m,tint,Rect2(0,0,w,.8))
		t.quad("enamel",p-U*.02,q-U*.02,m-U*.02,n-U*.02,tint.lightened(.1),Rect2(0,0,w,.8))
	for s: int in [-1,0,1]:rod(f*Vector3(s*w*.48,h,-d*.5),f*Vector3(s*w*.48,h,d*.5),.03,IRON_POST,"enamel",6)

# Garden greenhouse under milky polycarbonate.
func tunnel(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)-.05
	var along: bool=float(r[2])>float(r[3])
	if not along:f=pos(f,0,0,0,PI*.5)
	var w: float=maxf(r[2],r[3])
	var d: float=minf(r[2],r[3])
	rect(f,w,d)
	if t.restoring:return
	var skin := Color("ccd6d0")
	for i in 8:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		var p := Vector2(-cos(a)*d*.5,sin(a)*2.05)
		var q := Vector2(-cos(b)*d*.5,sin(b)*2.05)
		t.quad("enamel",f*Vector3(w*.5,p.y,p.x),f*Vector3(-w*.5,p.y,p.x),f*Vector3(-w*.5,q.y,q.x),f*Vector3(w*.5,q.y,q.x),skin,Rect2(0,0,w,.8))
		for s: int in [-1,1]:
			var c := f*Vector3(s*w*.5,0,0)
			var m := f*Vector3(s*w*.5,p.y,p.x)
			var n := f*Vector3(s*w*.5,q.y,q.x)
			if s>0:t.quad("enamel",m,c,c,n,skin.darkened(.06),Rect2(0,0,1.,1.))
			else:t.quad("enamel",c,m,n,c,skin.darkened(.06),Rect2(0,0,1.,1.))
		for k in 4:rod(f*Vector3(w*(k/3.-.5),p.y,p.x),f*Vector3(w*(k/3.-.5),q.y,q.x),.022,ZINC,"enamel",5)
	for s: int in [-1,1]:part(f,Vector3(s*(w*.5+.02),.05,0),.04,1.75,.8,skin.darkened(.18),"enamel")

# Blue and white service kiosk at the corner of the shore road.
func booth(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)+.12
	var w: float=r[2]
	var d: float=r[3]
	rect(f,w,d)
	if t.restoring:return
	part(f,Vector3(0,-1.2,0),w+.12,1.36,d+.12,AGED,"stone")
	for i in 5:
		part(f,Vector3(0,.16+i*.56,0),w,.56,d,Color("dfe3e4") if i%2 else Color("2456a6"),"siding_wall")
	part(f,Vector3(0,2.96,0),w+.3,.16,d+.3,Color("2456a6"),"steel_wall")
	part(f,Vector3(-w*.22,.2,d*.5+.02),.95,2.05,.07,Color("dfe3e4"),"paint")
	window_at(pos(f,w*.2,1.2,d*.5),1.1,1.)
