extends "res://game/streets/lyzhnaya.gd"
## Stadionny lane from tools/stadionny.py. House, garage and fence parts are
## shared with the earlier private streets, no. 1A and its fence are drawn here.
const Shore := preload("res://game/lower_shore.gd")
const PALE_BRICK := Color("a9a49e")
const BUFF_STONES: Array[String] = ["d9c69c","bfa679","cdb98f","b39a6e","e0d0aa"]
const GREY_BLOCKS: Array[String] = ["cbc1ac","b5a98f","d6cdb9","a89c84","c3b9a4"]
const PALE_BLUE := Color("9fb4c4")

var masonry_ := ""

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	if spec.has("store"):store(f,w,d,spec)
	else:super(f,w,d,spec)

# Garage under a pitched roof: bare walls, no cornice and no chimney.
func store(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	rect(f,w,d)
	if t.restoring:return
	var h: float=spec.eaves
	part(f,Vector3(0,-1.7,0),w+.08,1.9,d+.08,AGED,"stone")
	if spec.fabric=="rubble":clad(f,Vector3(0,.2,0),w,h-.2,d)
	else:part(f,Vector3(0,.2,0),w,h-.2,d,Color(spec.wall),spec.fabric)
	var tint := Color(spec.top)
	if spec.roof=="hip":
		hipped(f,w,d,h,spec.rise,tint,tint.darkened(.2))
		return
	var profile: Array=[Vector2(1,0),Vector2(0,spec.rise)]
	if spec.roof=="gambrel":profile.insert(1,Vector2(.68,float(spec.rise)*.62))
	pitched(pos(f,0,0,0,-PI*.5),d,w,h,profile,spec,tint)
	if not spec.has("plain"):window_at(pos(f,0,h+float(spec.rise)*.28,d*.5),.8,.7)

# Box faced with flat pieces of the local buff stone, drawn by tools/palestone.py.
func clad(f: Transform3D, p: Vector3, w: float, h: float, d: float) -> void:
	var g := f.translated_local(p)
	var u := fposmod(g.origin.x*.73+g.origin.z*1.31,9.)
	# Pieces of 30-40 cm: half the size of the stones on the shore.
	const FINE := 2.1
	for i in 4:
		var q := pos(g,0,0,0,i*PI*.5)
		var x := (d if i%2 else w)*.5
		var z := (w if i%2 else d)*.5
		var n := q.basis.z
		Shore.masonry(t,"buffstone",q*Vector3(-x,0,z),q*Vector3(x,0,z),q*Vector3(x,h,z),q*Vector3(-x,h,z),
			[Vector2(u,1.),Vector2(u+x*2.*FINE,1.),Vector2(u+x*2.*FINE,1.+h*FINE),Vector2(u,1.+h*FINE)],n,n)
		u+=x*2.*FINE
	part(g,Vector3(0,h,0),w+.05,.05,d+.05,Color("8d7f66"),"stone")

# Cut stones in running bond, every one of its own tone.
func ashlar(f: Transform3D, p: Vector3, w: float, h: float, d: float, tones: Array[String], course := .2, long := .4) -> void:
	var rows := maxi(1,roundi(h/course))
	var cols := maxi(1,roundi(w/long))
	var step := h/rows
	part(f,p+Vector3(0,.01,0),w-.03,h-.02,d-.04,Color(tones[1]).darkened(.35),"stone")
	for k in rows:
		var half := .5*(k%2) if cols>1 else 0.
		for i in cols+(k%2 if cols>1 else 0):
			var u0 := clampf((i-half)/cols,0,1)
			var u1 := clampf((i+1-half)/cols,0,1)
			part(f,p+Vector3(w*((u0+u1)*.5-.5),k*step+.005,0),w*(u1-u0)-.014,step-.012,d+dice.randf()*.02,Color(tones[dice.randi()%tones.size()]).darkened(dice.randf()*.1),"stone")

func fence(item: Dictionary) -> void:
	masonry_=item.kind
	super(item)
	masonry_=""

func pillar(p: Vector3, axis: Basis, h: float, col: Color, stout: bool) -> void:
	var f := Transform3D(axis,p)
	if masonry_=="rubble" or col.is_equal_approx(Color("b9ab8f")):
		# Tall pillars of no. 4A with a dark cap.
		clad(f,Vector3(0,-.6,0),.46,h+1.,.46)
		part(f,Vector3(0,h+.4,0),.54,.07,.54,Color("5d5347"),"stone")
	elif masonry_=="blocks" or col.is_equal_approx(Color("b7ab97")):
		ashlar(f,Vector3(0,-.4,0),.42,h+.56,.42,GREY_BLOCKS,.2,.42)
	elif col.is_equal_approx(Color("cdb98f")) or col.is_equal_approx(Color("b9a47c")):
		# Nos. 8A and 10B.
		ashlar(f,Vector3(0,-.4,0),.46,h+.55,.46,BUFF_STONES,.2,.3)
		part(f,Vector3(0,h+.15,0),.52,.06,.52,Color("8a7a5c"),"stone")
	else:
		super(p,axis,h,col,stout)

# Wrought leaves of nos. 4A and 1A: the top falls from the posts in a wave.
func gate(g: Dictionary) -> void:
	if g.kind!="wave":
		super(g)
		return
	var w: float=g.w
	var h: float=g.h
	var f := Transform3D(Basis(U,-float(g.a)),Vector3(g.x,0,g.z))
	var l := f*Vector3(-w*.5,0,0)
	var r := f*Vector3(w*.5,0,0)
	t.rail(Town.v2(l),Town.v2(r))
	if t.restoring:return
	l.y=frontage_y(l)
	r.y=frontage_y(r)
	var hinge_axis := f.basis
	f.origin=(l+r)*.5+U*.05
	f.basis.x.y=(r.y-l.y)/w
	var col := Color(g.c)
	var post := Color(g.post)
	for p in [l,r]:pillar(p,hinge_axis,h+.1,post,post.v>.55)
	var span := w-.5
	var single := w<1.6
	# Height over the width: 0 at the posts, 1 in the middle.
	var top := func(x: float) -> float:
		var u := 1.-absf(x)/(span*.5)
		if single:return h-.35+.22*sin(PI*(x/span+.5))
		return h-.62*smoothstep(0.,.62,u)+.13*smoothstep(.7,1.,u)
	var n := maxi(6,roundi(span/.115))
	for i in n:
		var x := span*((i+.5)/n-.5)
		part(f,Vector3(x,.02,0),.022,float(top.call(x))-.02,.022,col.lightened(.05*(i%2)),"enamel")
	if post.v>.55:
		# Dense dark tracery of no. 4A: hardly anything shows through.
		part(f,Vector3(0,.06,-.012),span,.64,.012,col.darkened(.15),"enamel")
		if not single:
			for s: int in [-1,1]:
				for i in 6:
					var x := s*span*(.5-.18*(i+.5)/6.)
					part(f,Vector3(x,.7,-.012),span*.031,float(top.call(x))-.72,.012,col.darkened(.15),"enamel")
	for y: float in [.06,.72]:rod(f*Vector3(-span*.5,y,0),f*Vector3(span*.5,y,0),.024,col,"enamel",6)
	for i in 14:
		var a := span*(i/14.-.5)
		var b := span*((i+1)/14.-.5)
		rod(f*Vector3(a,top.call(a),0),f*Vector3(b,top.call(b),0),.03,col,"enamel",6)
		rod(f*Vector3(a,float(top.call(a))-.16,0),f*Vector3(b,float(top.call(b))-.16,0),.016,col,"enamel",5)
	# Scrolls below the rail and in the outer thirds.
	var k := maxi(2,roundi(span/.44))
	for i in k:
		var x := span*((i+.5)/k-.5)
		ring(f*Vector3(x,.39,.02),f.basis.z,.19,.016,col.lightened(.08),"enamel",12,5)
		ring(f*Vector3(x,.39,.02),f.basis.z,.09,.014,col.lightened(.08),"enamel",10,5)
		if absf(x)>span*.28:
			for y: float in [1.02,1.4]:ring(f*Vector3(x,y,.02),f.basis.z,.16,.015,col.lightened(.08),"enamel",12,5)
	if not single:part(f,Vector3(0,.02,0),.05,float(top.call(0.)),.05,col,"enamel")

# Panicles over the crown of a lilac bush: x, z, size, tone.
func lilac(q: Array, shoots: Array, colours: Array) -> void:
	var s: float=q[2]
	var tone := Color(q[3])
	var c: Vector3=t.gy(q[0],q[1])+U*1.22*s
	for i in int(1500*s):
		var y := dice.randf_range(-.5,1.)
		var a := dice.randf()*TAU
		var n := Vector3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y))
		# They stand up from the ends of the branches.
		var up := (n+U*.7).normalized()
		var side := up.cross(R if absf(up.x)<.8 else B).normalized()
		var size := dice.randf_range(.07,.125)
		shoots.append(Transform3D(Basis(side,up,side.cross(up)).scaled_local(Vector3(size*.62,size,size*.62)),c+n*Vector3(1.12,1.04,1.12)*s*dice.randf_range(.62,.92)))
		colours.append(tone.darkened(dice.randf()*.28))

static func panicle(t: Node3D) -> void:
	for i in 2:
		var s := R.rotated(U,PI*i/2.+.4)*.5
		t.quad("panicle",-s,s,s+U,U-s,Color.WHITE,Rect2(0,0,1,1))

# Low dark shrubs in rows on the entrance lawn, panorama av_s1092n0: small
# leaves all over a loose dome that is broken at the top.
static func clump(t: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1092
	for i in 104:
		var a := i*2.399963
		var y := pow(rng.randf(),.8)
		var out := Vector3(cos(a),0,sin(a))
		# Full from the ground up, the middle stands a little higher.
		var r := sqrt(rng.randf())*.23*(1.-.5*y*y)
		var root := out*r+U*(y*(.42-.5*r)+.01)
		var away := (out*rng.randf_range(.1,.75)+U*rng.randf_range(.35,1.)).normalized()
		var side := away.cross(U).normalized().rotated(away,rng.randf_range(-1.3,1.3))*rng.randf_range(.014,.024)
		var long_ := rng.randf_range(.07,.125)
		var middle := root+away*long_*.45
		var tint := Color("22381f").lerp(Color("56743a"),rng.randf()*(.2+.8*y))
		t.quad("tall_grass",root-side*.4,root+side*.4,middle+side,middle-side,tint,Rect2(0,0,1,1))
		t.quad("tall_grass",middle-side,middle+side,root+away*long_+side*.12,root+away*long_-side*.12,tint,Rect2(0,0,1,1))

func beds(points: Array) -> void:
	var at := []
	for q: Array in points:at.append(Transform3D(Basis(U,dice.randf()*TAU).scaled(Vector3.ONE*float(q[2])*dice.randf_range(.85,1.15)),t.gy(q[0],q[1])))
	t.many(t.shape(clump.bind(t)),at,[],110.,false)

# Gate house of no. 1A: x, z, angle of the front wall, offset along it and forward.
func gatehouse(r: Array) -> void:
	var f := pos(frame_of([r[0],r[1],1.,1.,r[2]],0.),r[3],0,r[4])
	f.origin.y=ground(f*Vector3(0,0,.8))+.04
	rect(f,1.8,.5)
	if t.restoring:return
	var brick := Color("a57f68")
	for s: int in [-1,1]:part(f,Vector3(s*.7,-.8,0),.42,3.4,.55,brick,"brickw")
	# Round head of the opening: the brick above follows the arch.
	for i in 10:
		var x := (i-4.5)*.1
		var y := 1.72+sqrt(maxf(0.,.25-x*x))
		part(f,Vector3(x,y,0),.102,2.6-y,.55,brick,"brickw")
	part(f,Vector3(0,2.6,0),1.82,.34,.55,brick,"brickw")
	for i in 9:
		var a := PI*(i+.5)/9.
		var q := pos(f,cos(a)*.56,1.72+sin(a)*.56,.27)
		q.basis=q.basis*Basis(B,a-PI*.5)
		part(q,Vector3(0,-.06,0),.19,.13,.05,brick.darkened(.18),"brickw")
	# Low sheet roof over the wicket.
	part(pos(f,0,2.98,.1).rotated_local(R,.09),Vector3.ZERO,2.5,.09,1.7,Color("8b8f93"),"steel_wall")
	part(f,Vector3(0,2.86,.9),2.5,.16,.05,Color("d9d7d0"),"enamel")
	var iron := Color("2b2f38")
	for i in 8:
		var x := (i-3.5)*.12
		part(f,Vector3(x,.04,0),.02,1.66+sqrt(maxf(0.,.235-x*x)),.02,iron,"enamel")
	for y: float in [.1,.8,1.72]:part(f,Vector3(0,y,0),.94,.035,.03,iron,"enamel")
	for y: float in [.45,1.25]:
		for s: int in [-1,1]:ring(f*Vector3(s*.22,y,.02),f.basis.z,.17,.014,iron.lightened(.1),"enamel",12,5)
	part(f,Vector3(-.7,1.3,.3),.2,.28,.1,iron,"enamel")

func finish() -> void:
	Shore.stones(t,"buffstone",Color(1.3,1.1,.78),.5,-1000.)
	super()
	var set_: Dictionary=t.d.stadionny
	dice.seed=1092
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		var f := frame_of(r,t.world.ground(r[0],r[1])+.12)
		if item.has("lift"):basement(f,r[2],r[3],item.lift,item.kam)
		home(f.translated(U*float(item.get("lift",0.))),r[2],r[3],item.kam)
		if item.has("lift"):ornament(f.translated(U*float(item.lift)),r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for r: Array in set_.doors:roller(r)
	for p: Array in set_.poles:line_post(p)
	for r: Array in set_.signs:road_sign(r)
	overhead(set_.wires)
	arbour(set_.shelter)
	gas(set_.gas)
	gatehouse(set_.wicket)
	beds(set_.beds)
	var shoots := []
	var colours := []
	for q: Array in set_.lilacs:lilac(q,shoots,colours)
	if not t.mats.has("panicle"):
		t.mats.panicle=ShaderMaterial.new()
		t.mats.panicle.shader=preload("res://game/sh/panicle.gdshader")
	t.many(t.shape(panicle.bind(t)),shoots,colours,150.,false)
	Grass.plant(self,set_.tufts,1092)

# Sectional door on a wall that is already there: [x, z, angle, width, height, colour].
func roller(r: Array) -> void:
	if t.restoring:return
	var f := frame_of([r[0],r[1],1.,1.,r[2]],0.)
	f.origin.y=ground(f*Vector3(0,0,.6))+.03
	var w: float=r[3]
	var h: float=r[4]
	var col := Color(r[5])
	part(f,Vector3(0,-.1,.04),w+.3,h+.26,.3,col.darkened(.3),"enamel")
	part(f,Vector3(0,.0,.2),w,h,.06,col,"paint")
	for k in 4:part(f,Vector3(0,h*(k+1)/5.,.24),w,.025,.02,col.darkened(.3),"enamel")

# Open shelter of blue pipes: posts, a bench and two round hoops at the end.
func arbour(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)+.02
	var w: float=r[2]
	var d: float=r[3]
	var blue := Color("4f86a6")
	for x: float in [-.5,0.,.5]:
		for z: float in [-.5,.5]:
			var p := f*Vector3(x*w,0,z*d)
			obstacle(p,.05,6)
			if not t.restoring:rod(p-U*.3,p+U*2.1,.03,blue,"enamel",7)
	var seat := f*Vector3(-w*.25,0,-d*.5+.28)
	t.d.benches.append({"name":"","x":seat.x,"z":seat.z,"dx":f.basis.z.x,"dz":f.basis.z.z,"view":0,"custom":true})
	if t.restoring:return
	for z: float in [-.5,.5]:
		for y: float in [.45,2.08]:rod(f*Vector3(-w*.5,y,z*d),f*Vector3(w*.5,y,z*d),.024,blue,"enamel",6)
	for i in 9:part(f,Vector3(lerpf(-w*.5,0.,i/8.),.45,-d*.5),.018,1.62,.018,blue,"enamel")
	part(f,Vector3(0,.42,-d*.5+.28),w-.2,.05,.34,Color("6d8c9c"),"planks")
	part(f,Vector3(-w*.25,2.1,0),w*.5+.12,.05,d+.16,blue.darkened(.12),"steel_wall")
	for z: float in [-.5,.5]:
		for i in 10:
			var a := PI*i/10.
			var b := PI*(i+1)/10.
			var c := f*Vector3(w*.25,2.08,z*d)
			rod(c+f.basis.x*cos(a)*w*.25+U*sin(a)*w*.2,c+f.basis.x*cos(b)*w*.25+U*sin(b)*w*.2,.03,blue,"enamel",6)
	for i in 8:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		var p := Vector2(w*.25+cos(a)*w*.25,2.1+sin(a)*w*.2)
		var q := Vector2(w*.25+cos(b)*w*.25,2.1+sin(b)*w*.2)
		var e := d*.5+.05
		t.quad("steel_wall",f*Vector3(p.x,p.y,e),f*Vector3(p.x,p.y,-e),f*Vector3(q.x,q.y,-e),f*Vector3(q.x,q.y,e),blue,Rect2(0,0,.5,d))
		t.quad("steel_wall",f*Vector3(q.x,q.y-.02,e),f*Vector3(q.x,q.y-.02,-e),f*Vector3(p.x,p.y-.02,-e),f*Vector3(p.x,p.y-.02,e),blue.darkened(.2),Rect2(0,0,.5,d))

# Brick basement storey under a house and the steps to its raised door.
func basement(f: Transform3D, w: float, d: float, lift: float, spec: Dictionary) -> void:
	if t.restoring:return
	var brick := Color(spec.wall)
	part(f,Vector3(0,-1.6,0),w+.12,lift+2.02,d+.12,brick.darkened(.06),"brickw")
	var c: Array=spec.cross
	part(f,Vector3(c[0],-1.6,d*.5-.4),float(c[1])+.1,lift+2.02,1.9,brick.darkened(.06),"brickw")
	part(f,Vector3(c[0],lift+.36,d*.5+.02),float(c[1])+.26,.1,1.2,PALE_BLUE.darkened(.25),"enamel")
	var e := pos(f,-w*.5,0,-d*.24,-PI*.5)
	part(e,Vector3(0,-1.4,.6),1.7,lift+1.7,1.2,AGED,"stone")
	for k in 6:part(e,Vector3(-1.05-.3*k,-1.4,.6),.3,1.4+lift*(1.-(k+1)/7.),1.2,AGED,"stone")

# Flat oval of darker brick set flush into the wall with a thin rim.
func oval(f: Transform3D, rx: float, ry: float, col: Color) -> void:
	var c := f.origin
	for i in 16:
		var a := TAU*i/16.
		var b := TAU*(i+1)/16.
		var p := f*Vector3(cos(a)*rx,sin(a)*ry,0)
		var q := f*Vector3(cos(b)*rx,sin(b)*ry,0)
		t.quad("brickw",c,p,q,q,col,Rect2(0,0,rx,ry))
		rod(p,q,.022,PALE_BRICK.lightened(.12),"stone",4)

# Grey brick patterns of the gable towards the drive, panorama p0.
func ornament(f: Transform3D, d: float, spec: Dictionary) -> void:
	if t.restoring:return
	var c: Array=spec.cross
	var h: float=spec.eaves
	var face := pos(f,c[0],0,d*.5+.5)
	var half: float=float(c[1])*.5
	var win: float=spec.aside
	# Toothed strips at the corners and between the fields of the wall.
	for x: float in [-half+.24,-2.72,.22,1.62,half-.24]:
		for k in 13:part(face,Vector3(x,.46+k*.2,.012),.34 if k%2 else .24,.1,.05,PALE_BRICK,"brickw")
	# Belt with small corbels at the foot of the gable.
	part(face,Vector3(0,h-.1,.05),half*2.+.1,.1,.14,PALE_BRICK,"brickw")
	for i in 30:part(face,Vector3(lerpf(-half+.16,half-.16,i/29.),h-.24,.04),.11,.14,.1,PALE_BRICK,"brickw")
	# Brick arch over the window, the field under it is laid in grey.
	for i in 13:
		var a := PI*(i+.5)/13.
		var q := pos(face,win+cos(a)*1.02,2.76+sin(a)*.5,.03)
		q.basis=q.basis*Basis(B,a-PI*.5)
		part(q,Vector3(0,-.07,0),.24,.15,.06,PALE_BRICK.darkened(.06),"brickw")
	for i in 9:
		var x := (i-4)*.2
		part(face,Vector3(win+x,2.76,.01),.2,.42*sqrt(maxf(0.,1.-x*x*.98))+.02,.04,PALE_BRICK.lightened(.03) if i%2 else Color(spec.wall).darkened(.08),"brickw")
	part(face,Vector3(win,.8,.02),1.8,.22,.05,PALE_BRICK,"brickw")
	# Ovals: the broad one right of the window, narrow ones beside the strips.
	oval(pos(face,2.86,1.86,.03),.68,.98,PALE_BRICK.darkened(.08))
	for x: float in [-3.46,.92]:
		oval(pos(face,x,1.5,.03),.25,.52,PALE_BRICK.darkened(.08))
		oval(pos(face,x,2.52,.03),.2,.2,PALE_BRICK.darkened(.08))
	# Attic: strips beside the window, short bands towards the slopes, a small rosette.
	for s: int in [-1,1]:
		for k in 10:part(face,Vector3(s*.82,h+.5+k*.2,.012),.3 if k%2 else .2,.1,.05,PALE_BRICK,"brickw")
		for k in 7:
			var y := h+.42+k*.2
			var reach := half*(1.-(y-h)/float(c[2]))-.45
			if reach>1.9:part(face,Vector3(s*(1.75+minf(reach,2.9))*.5,y,.012),minf(reach,2.9)-1.75,.1,.05,PALE_BRICK,"brickw")
	part(face,Vector3(0,h+.42,.012),1.3,.3,.05,PALE_BRICK,"brickw")
	oval(pos(face,0,h+float(c[2])*.76,.03),.34,.34,PALE_BRICK.darkened(.08))

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	if kind=="blocks":
		# Wall of light concrete blocks, its two upper courses overhang the panel.
		part(f,Vector3(0,-.7,0),w+.12,.95,.34,post.darkened(.1),"stone")
		ashlar(f,Vector3(0,.25,0),w+.1,h-.65,.16,GREY_BLOCKS,.2,.41)
		ashlar(f,Vector3(0,h-.4,0),w+.1,.4,.34,GREY_BLOCKS,.2,.41)
		return
	if kind=="ashlar":
		part(f,Vector3(0,-.7,0),w+.12,.8,.34,post.darkened(.2),"stone")
		ashlar(f,Vector3(0,.1,0),w+.14,h-.1,.3,BUFF_STONES,.2,.36)
		part(f,Vector3(0,h,0),w+.14,.05,.36,Color("8a7a5c"),"stone")
		return
	if kind=="scoop":
		# Stone frame that curves down on both sides of the weathered pickets.
		part(f,Vector3(0,-.7,0),w+.12,.8,.34,post.darkened(.2),"stone")
		ashlar(f,Vector3(0,.1,0),w+.1,.32,.3,BUFF_STONES,.16,.36)
		for s: int in [-1,1]:
			for k in 4:ashlar(f,Vector3(s*(w*.5-.12-.24*k),.42,0),.25,maxf(.1,(h-.42)*(1.-sqrt(k/4.))),.3,BUFF_STONES,.18,.25)
		for i in roundi((w-.7)/.17):
			var x := (w-.7)*((i+.5)/roundi((w-.7)/.17)-.5)
			part(f,Vector3(x,.42,-.02),.12,h-.45,.026,col.lerp(col.lightened(.14),dice.randf()),"planks")
		return
	if kind=="rubble":
		# Facing of flat stones, a strip of dark scrolls along the top.
		clad(f,Vector3(0,-.6,0),w+.14,h+.2,.26)
		for y: float in [h-.33,h-.06]:rod(f*Vector3(-w*.5,y,0),f*Vector3(w*.5,y,0),.018,col,"enamel",5)
		for i in maxi(2,roundi(w/.3)):
			ring(f*Vector3(w*((i+.5)/maxi(2,roundi(w/.3))-.5),h-.19,0),f.basis.z,.12,.012,col,"enamel",10,4)
		return
	if kind!="scallop":
		super(f,w,h,kind,col,post)
		return
	# Wrought panel between brick posts, its pale top rail sags in the middle.
	part(f,Vector3(0,-.6,0),w+.12,1.04,.26,post,"brickw")
	part(f,Vector3(0,.44,0),w+.1,.05,.32,PALE_BLUE,"enamel")
	var n := maxi(6,roundi(w/.16))
	for i in n:
		var u := (i+.5)/n
		part(f,Vector3(w*(u-.5),.5,0),.022,h-.72+1.3*(u-.5)*(u-.5),.022,col,"enamel")
	for i in 6:
		var u := i/6.
		var v := (i+1)/6.
		rod(f*Vector3(w*(u-.5),h-.2+1.3*(u-.5)*(u-.5),0),f*Vector3(w*(v-.5),h-.2+1.3*(v-.5)*(v-.5),0),.04,PALE_BLUE,"enamel",6)
	rod(f*Vector3(-w*.5,.62,0),f*Vector3(w*.5,.62,0),.022,col,"enamel",5)
	for k in 3:ring(f*Vector3(w*(k-1)*.3,.82,0),f.basis.z,.15,.014,PALE_BLUE,"enamel",14,5)
