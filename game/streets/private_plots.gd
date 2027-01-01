extends "res://game/streets/shkolnaya.gd"
## Private houses with their yards, drawn with few faces. Data come from
## tools/private_homes.py. Ribs of the sheets, pickets and gates live in
## yard_fence.gdshader, small parts sit in near batches of their own, repeated
## parts (casings, poles, greenhouses) are instances.
const NEAR_CELL := 80.
const NEAR := 91
const CASING := 84.
const STYLE := {"sheet":0,"slab":0,"picket":1,"gate":2,"bars":3,"wrought":4,"ornate":5,"mesh":6,"panel":7}
const DARK_GLASS := Color("2a3338")
var casings := {}
var hoops := []
var poles := [[],[]]
var tally := {}

func start() -> void:
	if not t.mats.has("yard_fence"):
		var m := ShaderMaterial.new()
		m.shader=load("res://game/sh/yard_fence.gdshader")
		t.mats.yard_fence=m
	if not t.mats.has("home_brick"):
		# The city brick with single bricks burnt darker and lighter.
		var m: ShaderMaterial=t.mats.brickw.duplicate()
		m.set_shader_parameter("brick_mix",.42)
		t.mats.home_brick=m

# Red brick of the yards is weathered: a quarter less colour than on the list.
func cover(fabric: String) -> String:
	return "home_brick" if fabric=="brickw" else fabric

func brick_(c: Color) -> Color:
	if c.s<.42 or c.h>.12 and c.h<.9:return c
	return Color.from_hsv(fposmod(c.h-.008,1.),c.s*.77,c.v*.96)

# Triangle or trapezium of a gable: the pattern runs level over its whole width.
func cheek(mat: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, y0: float, y1: float, col: Color) -> void:
	if t.restoring:return
	t.quad(mat,a,b,c,e,col,Rect2(0,y0,a.distance_to(b),maxf(y1-y0,.01)))
	var q: Town.Batch=t.parts["%s|%d|%d"%[mat,floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n := q.u.size()
	var u := (b-a).normalized()
	q.u[n-2]=Vector2((c-a).dot(u),y1-(c.y-a.y))
	q.u[n-1]=Vector2((e-a).dot(u),y1-(e.y-a.y))

# LN_TALLY=1 prints the vertices of every kind when the town is rebuilt.
func size() -> int:
	if not OS.has_environment("LN_TALLY") or t.restoring:return 0
	var n := 0
	for key: String in t.parts:
		if t.parts[key]:n+=t.parts[key].v.size()
	return n

func count(title: String, before: int) -> int:
	var now := size()
	if now:tally[title]=int(tally.get(title,0))+now-before
	return now

## The old cross-street divider lay on the carriageway. Apply corrections
## by the two original ends, without changing dictionaries shared by the town.
func edited(r: Array, changes: Dictionary) -> Array:
	var p: Array=r[5]
	var id:=Vector4(p[0],p[1],p[-2],p[-1])
	if not changes.has(id):return r
	var start: Array=changes[id]
	if start.is_empty():return []
	var fixed:=r.duplicate(true)
	fixed[5][0]=start[0]
	fixed[5][1]=start[1]
	return fixed

func plots(sets: Array, complete := false) -> void:
	start()
	var extra: Dictionary={}
	var changes: Dictionary={}
	if complete:
		extra=t.world.plot_plan
		for edit: Array in extra.adjust:
			changes[Vector4(edit[0],edit[1],edit[2],edit[3])]=edit[4]
	dice.seed=6107
	for s: Dictionary in sets:
		var n := size()
		for row: Array in s.fences:
			var r := edited(row,changes) if not changes.is_empty() else row
			if r.is_empty():
				dice.randf()
				continue
			t.nearby(r[5][0],r[5][1])
			run(r)
		t.nearby()
		n=count("fences",n)
		for q: Array in s.get("ruts",[]):ruts(q)
		for q: Array in s.get("masts",[]):mast(q)
		for q: Array in s.get("kiosks",[]):kiosk(q)
		n=count("lanes",n)
		for g: Dictionary in s.gates:
			t.nearby(g.x,g.z)
			leaves(g)
		t.nearby()
		n=count("gates",n)
		for g: Dictionary in s.garages:
			t.nearby(g.rect[0],g.rect[1])
			bold=g.has("bold")
			lock_box(g)
			bold=false
		t.nearby()
		n=count("garages",n)
		for i in s.barns.size():
			t.nearby(s.barns[i][0],s.barns[i][1])
			outhouse(s.barns[i],i)
		t.nearby()
		n=count("sheds",n)
		for p: Array in s.pipes:
			if p[0] is String:line_pipe(p[1],Color(p[0]))
			else:line_pipe(p,GAS)
		n=count("pipes",n)
		wires(s)
		n=count("wires",n)
	if complete:
		# Use the very same panels for the baked meshes and the live collision pass.
		dice.seed=30347
		for r: Array in extra.fences:
			t.nearby(r[5][0],r[5][1])
			run(r)
		for g: Dictionary in extra.gates:
			t.nearby(g.x,g.z)
			leaves(g)
		t.nearby()

# ------------------------------------------------------------------- faces

# A face that is drawn only at walking distance.
func fine(mat: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color, uv: Rect2) -> void:
	if t.restoring:return
	if mat=="plaster":mat="enamel"
	var key := "%s|%d|%d|%d"%[mat,floori(a.x/NEAR_CELL),floori(a.z/NEAR_CELL),NEAR]
	var q: Town.Batch=t.parts.get(key)
	if q==null:
		q=Town.Batch.new()
		t.parts[key]=q
	var n := (b-a).cross(e-a).normalized()
	var s := (b-a).normalized()
	var o := q.v.size()
	q.v.append_array([a,b,c,e])
	q.n.append_array([n,n,n,n])
	q.c.append_array([col,col,col,col])
	q.u.append_array([Vector2(uv.position.x,uv.end.y),uv.end,Vector2(uv.end.x,uv.position.y),uv.position])
	for k in 4:q.t.append_array([s.x,s.y,s.z,1.])
	q.i.append_array([o,o+2,o+1,o,o+3,o+2])

# Thin parts of the private houses: edge boards, the undersides of the eaves and
# small panes. Batches of their own up to 420 m, the horizon goes without them.
func trim_(mat: String,a: Vector3,b: Vector3,c: Vector3,e: Vector3,col: Color,uv: Rect2) -> void:
	if t.restoring:return
	var key := "%s|%d|%d|420"%[mat,floori(a.x/Town.TILE),floori(a.z/Town.TILE)]
	var q: Town.Batch = t.parts.get(key)
	if q==null:
		q = Town.Batch.new()
		t.parts[key] = q
	var n := (b-a).cross(e-a).normalized()
	var s := (b-a).normalized()
	var o := q.v.size()
	q.v.append_array([a,b,c,e])
	q.n.append_array([n,n,n,n])
	q.c.append_array([col,col,col,col])
	q.u.append_array([Vector2(uv.position.x,uv.end.y),uv.end,Vector2(uv.end.x,uv.position.y),uv.position])
	for k in 4:q.t.append_array([s.x,s.y,s.z,1.])
	q.i.append_array([o,o+2,o+1,o,o+3,o+2])

# Upright sides of a box and, if asked, its top.
func shell_(f: Transform3D, p: Vector3, w: float, h: float, d: float, col: Color, mat: String, top := true, near := false) -> void:
	if t.restoring:return
	var put: Callable=fine if near else t.quad
	var x := w*.5
	var z := d*.5
	var c := [f*(p+Vector3(-x,0,z)),f*(p+Vector3(x,0,z)),f*(p+Vector3(x,0,-z)),f*(p+Vector3(-x,0,-z))]
	var up := f.basis.y*h
	for i in 4:
		var a: Vector3=c[i]
		var b: Vector3=c[(i+1)%4]
		put.call(mat,a,b,b+up,a+up,col,Rect2(0,0,d if i%2 else w,h))
	if top:put.call(mat,c[0]+up,c[1]+up,c[2]+up,c[3]+up,col,Rect2(0,0,w,d))

func face(mat: String, f: Transform3D, x: float, y: float, z: float, w: float, h: float, col: Color, near := false) -> void:
	if t.restoring:return
	var a := f*Vector3(x-w*.5,y,z)
	var b := f*Vector3(x+w*.5,y,z)
	var up := f.basis.y*h
	if near:fine(mat,a,b,b+up,a+up,col,Rect2(0,0,w,h))
	elif mat=="enamel" and w*h<.6:trim_(mat,a,b,b+up,a+up,col,Rect2(0,0,w,h))
	else:t.quad(mat,a,b,b+up,a+up,col,Rect2(0,0,w,h))

# One slope with its edge boards and a painted underside.
func slope(a: Vector3, b: Vector3, c: Vector3, e: Vector3, top: Color, verge: Color, ends := true) -> void:
	if t.restoring:return
	var w := a.distance_to(b)
	var long_ := (a+b).distance_to(c+e)*.5
	var low := U*.12
	t.quad("steel_wall",a,b,c,e,top,Rect2(0,0,w,long_))
	trim_("enamel",b-low,a-low,e-low,c-low,verge.darkened(.18),Rect2(0,0,w,long_))
	trim_("enamel",a-low,b-low,b,a,verge,Rect2(0,0,w,.12))
	if ends:
		trim_("enamel",b-low,c-low,c,b,verge,Rect2(0,0,long_,.12))
		trim_("enamel",e-low,a-low,a,e,verge,Rect2(0,0,long_,.12))

# Ridge along x. The profile goes from the eaves to the ridge.
func gable_roof(f: Transform3D, w: float, d: float, h: float, profile: Array, top: Color, verge: Color, wall: Color, skin: String, over := .42) -> void:
	if t.restoring:return
	skin=cover(skin)
	var x := w*.5+over
	for side: int in [-1,1]:
		for i in profile.size()-1:
			var lo: Vector2=profile[i]
			var hi: Vector2=profile[i+1]
			var z0 := lo.x*d*.5
			var y0 := h+lo.y+.12
			if i==0:
				y0-=(hi.y-lo.y)/((lo.x-hi.x)*d*.5)*over
				z0+=over
			var z1 := hi.x*d*.5
			var y1 := h+hi.y+.12
			slope(f*Vector3(-side*x,y0,side*z0),f*Vector3(side*x,y0,side*z0),f*Vector3(side*x,y1,side*z1),f*Vector3(-side*x,y1,side*z1),top,verge)
			for s: int in [-1,1]:
				var gx := s*w*.5
				var p := f*Vector3(gx,h+lo.y-.01,side*lo.x*d*.5)
				var q := f*Vector3(gx,h+lo.y-.01,0)
				var m := f*Vector3(gx,h+hi.y,0)
				var n := f*Vector3(gx,h+hi.y,side*hi.x*d*.5)
				if side*s>0:cheek(skin,p,q,m,n,h+lo.y,h+hi.y,wall)
				else:cheek(skin,q,p,n,m,h+lo.y,h+hi.y,wall)
	var peak: float=profile[-1].y+h+.12
	for s: int in [-1,1]:
		fine("enamel",f*Vector3(-s*x,peak-.05,s*.13),f*Vector3(s*x,peak-.05,s*.13),f*Vector3(s*x,peak+.05,0),f*Vector3(-s*x,peak+.05,0),top.darkened(.14),Rect2(0,0,w,.14))

# Broken roof with its ridge along x, one end sloped back: clip holds that end
# (-1 left, 1 right) and how far the break and the ridge stand back.
func clipped_roof(f: Transform3D, w: float, d: float, h: float, rise: float, clip: Array, top: Color, verge: Color, wall: Color, skin: String) -> void:
	if t.restoring:return
	skin=cover(skin)
	var end := int(clip[0])
	var z := [d*.5+.42,d*.5*.42,0.]
	var y := [h-.12,h+rise*.74+.12,h+rise+.12]
	var back := [0.,float(clip[1]),float(clip[2])]
	for i in 2:
		var a: float=w*.5+(.3 if i==0 else .3)
		for side: int in [-1,1]:
			var p: Array[Vector3]=[]
			for q: Vector2 in [Vector2(-side,0),Vector2(side,0),Vector2(side,1),Vector2(-side,1)]:
				var k := i+int(q.y)
				var x: float=int(q.x)*(a-(back[k] if int(q.x)==end else .28))
				p.append(f*Vector3(x,y[k],side*z[k]))
			slope(p[0],p[1],p[2],p[3],top,verge,false)
		var e0: float=end*(a-back[i])
		var e1: float=end*(a-back[i+1])
		slope(f*Vector3(e0,y[i],end*z[i]),f*Vector3(e0,y[i],-end*z[i]),f*Vector3(e1,y[i+1],-end*z[i+1]),f*Vector3(e1,y[i+1],end*z[i+1]),top,verge,false)
		# Closed wall at the joint with the neighbour.
		var g := -end*w*.5
		cheek(skin,f*Vector3(g,y[i],end*z[i]),f*Vector3(g,y[i],-end*z[i]),f*Vector3(g,y[i+1],-end*z[i+1]),f*Vector3(g,y[i+1],end*z[i+1]),y[i],y[i+1],wall)

func hip_roof(f: Transform3D, w: float, d: float, h: float, rise: float, top: Color, verge: Color, over := .45, ridge := .12) -> void:
	if t.restoring:return
	var x := w*.5+over
	var z := d*.5+over
	var rx := maxf(x-z,ridge)
	var rz := maxf(z-x,0.)
	var y0 := h+.06
	var y1 := h+rise+.06
	for s: int in [-1,1]:
		slope(f*Vector3(-s*x,y0,s*z),f*Vector3(s*x,y0,s*z),f*Vector3(s*rx,y1,s*rz),f*Vector3(-s*rx,y1,s*rz),top,verge,false)
		slope(f*Vector3(s*x,y0,s*z),f*Vector3(s*x,y0,-s*z),f*Vector3(s*rx,y1,-s*rz),f*Vector3(s*rx,y1,s*rz),top,verge,false)

# Roof falling towards +z of its frame, the cheeks closed.
func lean_roof(f: Transform3D, w: float, d: float, h: float, rise: float, top: Color, verge: Color, wall: Color, skin: String, over := .32) -> void:
	if t.restoring:return
	skin=cover(skin)
	var x := w*.5+over*.6
	var fall := rise/d*over
	slope(f*Vector3(-x,h+.1-fall,d*.5+over),f*Vector3(x,h+.1-fall,d*.5+over),f*Vector3(x,h+rise+.1,-d*.5),f*Vector3(-x,h+rise+.1,-d*.5),top,verge)
	var gx := w*.5
	cheek(skin,f*Vector3(gx,h-.01,d*.5),f*Vector3(gx,h-.01,-d*.5),f*Vector3(gx,h+rise,-d*.5),f*Vector3(gx,h,d*.5),h,h+rise,wall)
	cheek(skin,f*Vector3(-gx,h-.01,-d*.5),f*Vector3(-gx,h-.01,d*.5),f*Vector3(-gx,h,d*.5),f*Vector3(-gx,h+rise,-d*.5),h,h+rise,wall)
	t.quad(skin,f*Vector3(gx,h-.01,-d*.5),f*Vector3(-gx,h-.01,-d*.5),f*Vector3(-gx,h+rise,-d*.5),f*Vector3(gx,h+rise,-d*.5),wall,Rect2(0,h,w,rise))

# Painted casing on the wall, then the glass. The frame and the boards round
# it are instances near the viewer.
func light(f: Transform3D, w: float, h: float, col: Color, style := 0) -> void:
	face("enamel",f,0,-.1,.022,w+.22,h+.21,col)
	t.blocks.room(f.translated_local(B*.04),w,h)
	casings.get_or_add(Vector3i(floori(f.origin.x/80.),floori(f.origin.z/80.),style),[]).append([f.scaled_local(Vector3(w/1.3,h/1.5,1.)),col])

# ------------------------------------------------------------------ houses

func house(v: Dictionary) -> void:
	start()
	var n := size()
	var r: Array=v.rect
	var f := frame_of(r,float(v.y))
	var w: float=r[2]
	var d: float=r[3]
	var h: float=v.eaves
	dice.seed=int(absf(f.origin.x*7.)+absf(f.origin.z*13.))
	rect(f,w,d)
	var wall := brick_(Color(v.wall)) if v.fabric=="brickw" else Color(v.wall)
	var skin := cover(v.fabric)
	var top := Color(v.top)
	var verge := Color(v.get("verge","d6d5ce"))
	var trim := Color(v.trim)
	var base: float=v.socle[0]
	# A gable boarded with sheets over walls of another kind.
	var crown := Color(v.get("gable",wall))
	var crest: String="siding_wall" if v.has("gable") else skin
	var stone_ := Color(v.socle[1])
	var main := f
	var mw := w
	var md := d
	if v.has("wing"):
		var q: Array=v.wing
		var share: float=q[1]
		var g: Transform3D
		var ww: float
		var wd: float
		var s := 1 if q[0]=="right" else -1
		# The local z of the wing points away from the main house.
		if q[0]=="back":
			md=d*(1.-share)
			main=pos(f,0,0,(d-md)*.5)
			ww=w*.84
			wd=d*share
			g=pos(f,w*.08*(1 if int(f.origin.x)%2 else -1),0,(wd-d)*.5,PI)
		else:
			mw=w*(1.-share)
			main=pos(f,(mw-w)*.5*s,0,0)
			ww=d*.86
			wd=w*share
			g=pos(f,(w-wd)*.5*s,0,-d*.07,PI*.5*s)
		var eh: float=q[2]
		var ec := brick_(Color(q[3]))
		walls(g,ww,wd,eh,base,ec,q[4],stone_)
		match String(q[5]):
			"flat":lean_roof(g,ww,wd,eh,.22,top.lerp(Color("8a8a86"),.6),verge,ec,q[4],.2)
			"lean":lean_roof(g,ww,wd,eh,clampf(h-eh+.3,.35,wd*.34),top,verge,ec,q[4])
			"hip":hip_roof(g,ww,wd,eh,minf(ww,wd)*.24,top,verge,.4)
			_:gable_roof(pos(g,0,0,0,PI*.5),wd,ww,eh,[Vector2(1,0),Vector2(0,ww*.28)],top,verge,ec,q[4],.36)
		if q[0]!="back":
			if q.size()>6:light(pos(f,(w-wd)*.5*s,q[6],d*.36),1.3,1.15,trim)
			else:for k in (2 if eh>4.4 else 1):light(pos(f,(w-wd)*.5*s,base+.65+k*2.7,d*.36),minf(1.4,wd*.4),1.3,trim)
	walls(main,mw,md,h,base,wall,skin,stone_)
	n=count("walls",n)
	var rise: float=v.rise if v.get("rise")!=null else 0.
	match String(v.roof):
		"hip":
			hip_roof(main,mw,md,h,rise,top,verge,.45,float(v.get("ridge",.12)))
			if v.has("monitor"):
				# Low lantern across the ridge.
				var q: Array=v.monitor
				gable_roof(pos(main,0,0,0,-PI*.5),q[1],q[0],h+rise-.7,[Vector2(1,0),Vector2(0,q[2])],Color(q[3]),Color(q[3]).darkened(.2),Color(q[3]).darkened(.3),"steel_wall",.15)
		"clipped":clipped_roof(main,mw,md,h,rise,v.clip,top,verge,crown,crest)
		"flat":shell_(main,Vector3(0,h-.05,0),mw+.24,.4,md+.24,Color(v.get("coping","a9a9a4")),"steel_wall")
		"gableend":gable_roof(pos(main,0,0,0,-PI*.5),md,mw,h,[Vector2(1,0),Vector2(0,rise)],top,verge,crown,crest)
		"gambrel":gable_roof(pos(main,0,0,0,-PI*.5),md,mw,h,[Vector2(1,0),Vector2(.66,rise*.64),Vector2(0,rise)],top,verge,crown,crest)
		"gable" when v.has("broken"):gable_roof(main,mw,md,h,[Vector2(1,0),Vector2(.66,rise*.64),Vector2(0,rise)],top,verge,crown,crest)
		_:gable_roof(main,mw,md,h,[Vector2(1,0),Vector2(0,rise)],top,verge,crown,crest)
	n=count("roofs",n)
	var carved := 1 if skin=="planks" or trim.s>.25 and skin!="home_brick" else 0
	for q: Array in v.win:light(pos(side_(f,w,d,q[0]),q[1],q[2],0),q[3],q[4],trim,carved)
	n=count("windows",n)
	if v.has("quoin"):
		var tone := Color(v.quoin)
		var mat := "home_brick" if skin=="home_brick" else "enamel"
		for i: int in [-1,1]:
			face(mat,main,i*(mw*.5-.2),base,md*.5+.03,.46,h-base,tone)
			face(mat,pos(main,i*mw*.5,0,0,i*PI*.5),-i*(md*.5-.2),base,.03,.46,h-base,tone)
	if v.has("band"):
		# Dark film stretched round the wall under the eaves.
		for i in 4:face("enamel",side_(f,w,d,i),0,.9,.05,(d if i%2 else w)+.08,h-1.,Color(v.band))
	if v.has("stripes"):
		# Ground floor boarded in two colours by turns.
		var q: Array=v.stripes
		var step_: float=(float(q[0])-.3)/int(q[3])
		for i in 4:
			for k in int(q[3]):face("enamel",side_(f,w,d,i),0,.3+k*step_,.009,(d if i%2 else w)+.03,step_,Color(q[1+k%2]))
	if v.has("courses"):
		# Thin rows of brick of another colour.
		var q: Array=v.courses
		for y: float in q[2]:
			for i in 4:face("enamel",side_(f,w,d,i),0,y,.012,(d if i%2 else w)+.03,q[1],Color(q[0]))
	for q: Array in v.get("panels",[]):
		# Boarded field of the front wall: x, foot, width, height, colour.
		face("planks",f,q[0],q[1],d*.5+.012,q[2],q[3],Color(q[4]))
	for q: Array in v.get("plates",[]):face("enamel",f,q[0],q[1],d*.5+.62,q[2],q[3],Color(q[4]))
	for q: Array in v.get("arches",[]):arched(pos(f,q[0],0,d*.5),q,trim)
	if v.has("dormer"):spike(f,d,h,rise,mw,v.dormer)
	if v.has("shop"):shop(f,w,d,v.shop,trim)
	if v.has("veranda"):veranda(f,d,v.veranda,base)
	for q: Array in v.flues:
		var x: float=q[0]
		var z: float=q[1]
		shell_(f,Vector3(x,h+rise*.3,z),q[2],rise*.7+float(q[3]),float(q[2])*.8,Color(q[4]),"home_brick")
		shell_(f,Vector3(x,h+rise+float(q[3]),z),float(q[2])+.14,.08,float(q[2])*.8+.14,Color(q[4]).darkened(.35),"enamel",true,true)
	for q: Array in v.get("annex",[]):
		var g := pos(f,q[0],0,q[1])
		rect(g,q[2],q[3])
		walls(g,q[2],q[3],q[4],base,Color(q[7]),q[8],stone_)
		hip_roof(g,q[2],q[3],q[4],float(q[2])*.36,Color(q[6]),verge,.4)
		entry(pos(g,0,0,float(q[3])*.5),base,Color("5a3a30"),true)
	for q: Array in v.get("bays",[]):door_(pos(f,0,float(q[4]) if q.size()>4 else 0.,0),q[0],d*.5,q[1],q[2],Color(q[3]),Color("33302e"))
	if v.has("porch"):lodge(f,w,v.porch,base,trim)
	elif int(v.get("stairs",0)):entry(pos(f,w*.5,0,-float(v.door[1]),PI*.5),base,Color(v.door[2]),true)
	# Down pipes at the street front.
	for i: int in [-1,1]:shell_(main,Vector3(i*(mw*.5-.1),.15,md*.5+.09),.09,h-.2,.09,verge,"enamel",false,true)
	count("porches and chimneys",n)

# Opening with a round head: x, sill, width, height, colour of a door or of the frame.
func arched(f: Transform3D, q: Array, trim: Color) -> void:
	if t.restoring:return
	var w: float=q[2]
	var low: float=q[1]
	var r := w*.5
	var y := low+float(q[3])-r
	var tint := Color(q[4])
	var door := tint.v<.6
	for k in 2:
		# Brick surround, then the frame.
		var o := .2 if k==0 else 0.
		var z := .02+.02*k
		var c := trim if k==0 else Color("e4e4df")
		face("enamel",f,0,low-(o*.6 if not door else 0.),z,w+2.*o,y-low+(o*.6 if not door else 0.),c)
		fan(f,y,z,r+o,c)
	fan(f,y,.055,r-.07,DARK_GLASS)
	if door:face("enamel",f,0,low,.055,w-.1,y-low-.05,tint)
	else:
		face("enamel",f,0,low+.07,.055,w-.14,y-low-.07,DARK_GLASS)
		face("enamel",f,0,low,.07,.06,y-low+r-.05,Color("e4e4df"),true)

func fan(f: Transform3D, y: float, z: float, r: float, c: Color) -> void:
	for i in 4:
		var a := PI*i/4.
		var b := PI*(i+1)/4.
		var m := f*Vector3(0,y,z)
		t.quad("enamel",m,f*Vector3(r*cos(a),y+r*sin(a),z),f*Vector3(r*cos(b),y+r*sin(b),z),m,c,Rect2(0,0,1,1))

# Glazed triangle standing on the front slope of a hipped roof.
func spike(f: Transform3D, d: float, h: float, rise: float, w: float, q: Array) -> void:
	if t.restoring:return
	var steep := rise/(minf(w,d)*.5+.45)
	var half: float=float(q[2])*.5
	var tall: float=q[3]
	var y := h+.1+float(q[1])*steep
	var z := d*.5+.45-float(q[1])
	var a := f*Vector3(q[0]-half,y,z)
	var b := f*Vector3(q[0]+half,y,z)
	var c := f*Vector3(q[0],y+tall,z)
	var back := f*Vector3(q[0],y+tall,z-tall/steep)
	var pale := Color("dcdedd")
	t.quad("enamel",a,b,c,c,pale,Rect2(0,0,1,1))
	t.quad("enamel",b,back,back,c,pale.darkened(.12),Rect2(0,0,1,1))
	t.quad("enamel",back,a,c,back,pale.darkened(.12),Rect2(0,0,1,1))
	var o := f.basis.z*.03
	var m := (a+b+c)/3.-U*.04
	a=m+(a-m)*.66+o
	b=m+(b-m)*.66+o
	c=m+(c-m)*.66+o
	t.quad("enamel",a,b,c,c,Color("6f8a90"),Rect2(0,0,1,1))

# Boarded ground floor in stripes that stands before the wall, with a pane of a
# former shop, a bent hood over it, a lean roof beside and a loggia at the corner.
func shop(f: Transform3D, w: float, d: float, v: Dictionary, trim: Color) -> void:
	var deep: float=v.deep
	var wide: float=v.w
	var h: float=v.h
	var g := pos(f,v.x,0,d*.5+deep*.5)
	rect(g,wide,deep)
	if t.restoring:return
	var n := int(v.tones[2])
	var step_ := (h-.35)/n
	shell_(g,Vector3(0,-1.,0),wide,1.35,deep,Color("3a3638"),"steel_wall",false)
	for k in n:shell_(g,Vector3(0,.35+k*step_,0),wide,step_,deep,Color(v.tones[k%2]),"steel_wall",false)
	var z := d*.5+deep
	var p: Array=v.pane
	light(pos(f,p[0],p[1],z),p[2],p[3],Color("e9e6e2"))
	var low := h
	var top := h+.62
	var x0: float=v.hood[1]
	var x1: float=v.hood[2]
	var x2: float=float(v.x)+wide*.5+.1
	var teal := Color(v.hood[0])
	var red := Color(v.lean)
	t.quad("steel_wall",f*Vector3(x1,low,z+.35),f*Vector3(x2,low,z+.35),f*Vector3(x2,top,d*.5),f*Vector3(x1,top,d*.5),red,Rect2(0,0,x2-x1,1.3))
	t.quad("enamel",f*Vector3(x1,low-.12,z+.35),f*Vector3(x2,low-.12,z+.35),f*Vector3(x2,low,z+.35),f*Vector3(x1,low,z+.35),red.darkened(.15),Rect2(0,0,1,1))
	var before := Vector2(z+.45,low-.05)
	for i in range(1,5):
		var a := PI*.5*i/4.
		var next := Vector2(d*.5+(deep+.45)*cos(a),low-.05+.68*sin(a))
		t.quad("enamel",f*Vector3(x0,before.y,before.x),f*Vector3(x1,before.y,before.x),f*Vector3(x1,next.y,next.x),f*Vector3(x0,next.y,next.x),teal.darkened(.06*(i%2)),Rect2(0,0,1,1))
		t.quad("enamel",f*Vector3(x0,next.y,next.x),f*Vector3(x1,next.y,next.x),f*Vector3(x1,before.y,before.x),f*Vector3(x0,before.y,before.x),teal.darkened(.3),Rect2(0,0,1,1))
		for s: float in [x0,x1]:
			var m := f*Vector3(s,low-.05,d*.5)
			t.quad("enamel",m,f*Vector3(s,before.y,before.x),f*Vector3(s,next.y,next.x),m,teal.darkened(.12),Rect2(0,0,1,1))
			t.quad("enamel",f*Vector3(s,before.y,before.x),m,m,f*Vector3(s,next.y,next.x),teal.darkened(.12),Rect2(0,0,1,1))
		before=next
	var q: Array=v.loggia
	var b := pos(f,q[0],0,d*.5-float(q[3])*.5+.4)
	var lw: float=q[2]
	var ld: float=q[3]
	var y: float=q[1]
	var pale := Color(q[5])
	shell_(b,Vector3(0,y-.12,0),lw,.72,ld,pale,"siding_wall")
	shell_(b,Vector3(0,y+.6,0),lw-.1,1.35,ld-.1,Color(q[4]),"enamel",false)
	for i in 5:face("enamel",b,(i/4.-.5)*(lw-.1),y+.6,ld*.5,.07,1.35,pale)
	face("enamel",b,0,y+1.2,ld*.5+.01,lw,.06,pale)
	lean_roof(pos(b,0,0,0),lw+.3,ld+.3,y+1.95,.45,Color("c9cac6"),pale,pale,"siding_wall",.25)
	shell_(b,Vector3(0,y+1.9,0),lw+.25,.5,ld+.25,pale,"siding_wall",false)
	for s: int in [-1,1]:shell_(b,Vector3(s*(lw*.5-.08),-.6,ld*.5-.08),.09,y+.5,.09,pale,"enamel",false)

# Open porch along the front: x, width, depth, colour of the posts, of the roof.
func veranda(f: Transform3D, d: float, q: Array, base: float) -> void:
	var w: float=q[1]
	var deep: float=q[2]
	var g := pos(f,q[0],0,d*.5+deep*.5)
	var pale := Color(q[3])
	t.add_deck(g,w,deep,f.origin.y+base-.02)
	if t.restoring:return
	shell_(g,Vector3(0,-1.2,0),w,1.18+base,deep,Color("a39c90"),"plaster")
	var y := 2.75
	slope(g*Vector3(-w*.5-.3,y,deep*.5+.35),g*Vector3(w*.5+.3,y,deep*.5+.35),g*Vector3(w*.5+.3,y+.75,-deep*.5),g*Vector3(-w*.5-.3,y+.75,-deep*.5),Color(q[4]),pale)
	face("enamel",g,0,y-.24,deep*.5-.02,w,.24,pale)
	var n := maxi(2,roundi(w/1.7))
	for i in n+1:
		var x := (float(i)/n-.5)*(w-.16)
		shell_(g,Vector3(x,base-.02,deep*.5-.1),.15,y-base,.15,pale,"enamel",false)
		if i<n and i!=n/2:
			var l := (w-.16)/n
			shell_(g,Vector3(x+l*.5,base+.82,deep*.5-.1),l,.07,.07,pale,"enamel",true,true)
			for k in range(1,6):shell_(g,Vector3(x+l*k/6.,base,deep*.5-.1),.04,.84,.04,pale,"enamel",false,true)
	var l_ := (w-.16)/n
	var m := pos(g,((n/2+.5)/n-.5)*(w-.16),0,deep*.5)
	shell_(m,Vector3(0,-.9,.2),l_-.2,.9+base*.66,.4,Color("a39c90"),"plaster")
	shell_(m,Vector3(0,-.9,.55),l_-.2,.9+base*.33,.4,Color("a39c90"),"plaster")
	face("enamel",pos(f,m.origin.dot(f.basis.x)-f.origin.dot(f.basis.x),0,d*.5),0,base,.05,1.05,2.1,Color("e4e4df"))

# Steel tube with a ladder and a cage of aerials at the top: x, z, height.
func mast(q: Array) -> void:
	var o: Vector3=t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,.4),o)
	rect(f,1.6,1.6)
	if t.restoring:return
	var h: float=q[2]
	var steel := Color("6b7073")
	var dark := Color("4a4e50")
	shell_(f,Vector3(0,-.6,0),2.2,.85,2.2,Color("9a968c"),"plaster")
	for k in 3:rod(o+U*h*k/3.,o+U*h*(k+1)/3.,.46-.07*k,steel,"enamel",12)
	for x: float in [-.2,.2]:
		var g := f*Vector3(x,0,.62)
		rod(g+U*1.6,g+U*(h-1.2),.025,dark,"enamel",3)
	for k in int((h-3.)/.75):face("enamel",f,0,1.8+k*.75,.62,.4,.05,dark,true)
	for y: float in [h-2.9,h-.4]:
		for k in 8:
			var a := TAU*k/8.
			var b := TAU*(k+1)/8.
			rod(f*Vector3(cos(a)*1.05,y,sin(a)*1.05),f*Vector3(cos(b)*1.05,y,sin(b)*1.05),.045,dark,"enamel",4)
			if k%2==0:rod(f*Vector3(0,y,0),f*Vector3(cos(a)*1.05,y,sin(a)*1.05),.04,dark,"enamel",4)
	for k in 6:
		var g := pos(f,0,h-2.7,0,k*TAU/6.)
		shell_(g,Vector3(0,0,1.1),.3,2.1,.14,Color("c9cbca"),"enamel")
	rod(o+U*h,o+U*(h+1.8),.03,dark,"enamel",4)

# Dark steel pole of a power line on two ladders that lean together: x, z, direction of the line.
func ladder(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var dark := Color("2f2b29")
	var at := func(s: int, e: int, y: float) -> Vector3:return f*Vector3(s*lerpf(1.35,.16,y/12.6),y,e*lerpf(.42,.3,y/12.6))
	for s: int in [-1,1]:
		for e: int in [-1,1]:
			var foot: Vector3 = at.call(s,e,0.)
			obstacle(Vector3(foot.x,ground(foot),foot.z),.12,6)
			if not t.restoring:rod(at.call(s,e,-.5),at.call(s,e,12.6),.085,dark,"enamel",5)
	if t.restoring:return
	for s: int in [-1,1]:
		for i in 9:rod(at.call(s,-1,.9+1.35*i),at.call(s,1,.9+1.35*i),.055,dark,"enamel",4)
	for y: float in [4.6,8.2,11.6]:
		for e: int in [-1,1]:rod(at.call(-1,e,y),at.call(1,e,y),.075,dark,"enamel",4)
	shell_(f,Vector3(0,12.5,0),3.4,.14,.16,dark,"enamel")
	for x: float in [-1.6,0.,1.6]:rod(f*Vector3(x,12.6,0),f*Vector3(x,12.95,0),.07,Color("6a4334"),"enamel",6)

# Grey transformer kiosk with two louvred turrets and insulators: x, z, turn, pole that feeds it.
func kiosk(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	for x: float in [-.8,.8]:
		for z: float in [-.75,.75]:obstacle(f*Vector3(x,0,z),.55,3)
	if t.restoring:return
	var steel := Color("a3adb3")
	shell_(f,Vector3(0,-.6,0),2.7,.85,2.5,Color("8d8a83"),"plaster",false)
	shell_(f,Vector3(0,.25,0),2.5,2.35,2.3,steel,"enamel")
	shell_(f,Vector3(0,2.6,0),2.7,.08,2.5,steel.darkened(.12),"enamel")
	for k in 4:
		var g := pos(f,0,0,0,k*PI*.5)
		for x: float in [-.58,.58]:face("enamel",g,x,.42,(1.16 if k%2==0 else 1.26),1.04,1.9,steel.lightened(.08))
	var pole: Vector3 = t.gy(q[3],q[4])+U*7.2
	for s: int in [-1,1]:
		shell_(f,Vector3(s*.72,2.68,0),.75,1.5,.85,steel,"enamel")
		shell_(f,Vector3(s*.72,4.18,0),.95,.07,1.05,steel.darkened(.15),"enamel")
		for k in 5:
			for e: int in [0,2]:face("enamel",pos(f,s*.72,0,0,e*PI*.5),0,2.95+k*.2,.44,.5,.08,steel.darkened(.45))
		for k in 3:
			var a := f*Vector3(s*.72+(k-1)*.26,4.25,0)
			rod(a,a+U*.34,.05,Color("5a4038"),"enamel",6)
			if s<0:rod(a+U*.34,pole+Vector3((k-1)*.3,0,0),.012,Color("2f2b29"),"enamel",3)

# Drape of trodden earth: points, width, redness. The ends fade into the map.
func ruts(q: Array) -> void:
	if not t.mats.has("yard_lane"):
		var m := ShaderMaterial.new()
		m.shader=load("res://game/sh/yard_lane.gdshader")
		m.set_shader_parameter("mineral",load("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",load("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",load("res://tex/asphalt_02_h.jpg"))
		t.mats.yard_lane=m
		m=m.duplicate()
		m.shader=load("res://game/sh/yard_lane_end.gdshader")
		t.mats.yard_lane_end=m
		# The same drape as two faint bands over a broad lane of the ground map.
		m=m.duplicate()
		m.shader=load("res://game/sh/yard_worn.gdshader")
		t.mats.yard_ruts=m
	if t.restoring:return
	var broad_ := q.size()>3
	var points: Array=q[0]
	var across: Array[float]=[-1.,-.5,0.,.5,1.]
	var before: Array[Vector3]=[]
	for i in points.size():
		var a: Array=points[maxi(i-1,0)]
		var b: Array=points[mini(i+1,points.size()-1)]
		var side := Vector2(b[0]-a[0],b[1]-a[1]).normalized().orthogonal()
		var row_: Array[Vector3]=[]
		for k: float in across:
			var p: Vector2=Vector2(points[i][0],points[i][1])+side*k*float(q[1])*.5
			row_.append(t.gy(p.x,p.y)+U*(lerpf(.01,.06,minf(1.,minf(i,points.size()-1-i)/4.)) if broad_ else lerpf(.1,.04,absf(k))))
		# The edge narrows at the first point, the ruts themselves come up over twelve metres.
		var end := float(mini(i,points.size()-1-i))
		var end0 := float(mini(i-1,points.size()-i))
		var fade := minf(1.,.6+.4*end)
		var last := minf(1.,.6+.4*end0)
		var up := minf(1.,end/(3. if broad_ else 5.))
		var up0 := minf(1.,end0/(3. if broad_ else 5.))
		var mat := "yard_ruts" if broad_ else ("yard_lane" if minf(up,up0)>=1. else "yard_lane_end")
		if i>0:
			for k in across.size()-1:
				t.quad(mat,before[k+1],before[k],row_[k],row_[k+1],Color.WHITE,Rect2(0,0,1,1))
				var c: Town.Batch=t.parts["%s|%d|%d"%[mat,floori(before[k+1].x/Town.TILE),floori(before[k+1].z/Town.TILE)]]
				var n := c.c.size()
				var l := 0. if k==0 else 1.
				var r := 0. if k==across.size()-2 else 1.
				var bl := across[k]*.5+.5
				var br := across[k+1]*.5+.5
				c.c[n-4]=Color(r*last,q[2],br,up0)
				c.c[n-3]=Color(l*last,q[2],bl,up0)
				c.c[n-2]=Color(l*fade,q[2],bl,up)
				c.c[n-1]=Color(r*fade,q[2],br,up)
		before=row_

func side_(f: Transform3D, w: float, d: float, side: int) -> Transform3D:
	match side:
		1:return pos(f,w*.5,0,0,PI*.5)
		2:return pos(f,0,0,-d*.5,PI)
		3:return pos(f,-w*.5,0,0,-PI*.5)
	return pos(f,0,0,d*.5)

func walls(f: Transform3D, w: float, d: float, h: float, base: float, wall: Color, skin: String, stone_: Color) -> void:
	if t.restoring:return
	skin=cover(skin)
	shell_(f,Vector3(0,-1.7,0),w+.1,1.7+base,d+.1,stone_,"plaster",false)
	for i in 4:
		var g := side_(f,w,d,i)
		var long_ := d if i%2 else w
		var a := g*Vector3(-long_*.5,base,0)
		var b := g*Vector3(long_*.5,base,0)
		# Rows of bricks run on into the gable.
		t.quad(skin,a,b,b+U*(h-base),a+U*(h-base),wall,Rect2(0,base,long_,h-base))
		fine("plaster",g*Vector3(-long_*.5-.05,base,.05),g*Vector3(long_*.5+.05,base,.05),b,a,stone_.lightened(.08),Rect2(0,0,long_,.07))

# Door with a step and a small roof on posts.
func entry(f: Transform3D, base: float, tint: Color, roofed: bool) -> void:
	face("enamel",f,0,base-.05,.03,1.16,2.2,FRAME)
	face("enamel",f,0,base-.03,.05,.98,2.08,tint)
	face("enamel",f,0,base+1.1,.06,.56,.7,DARK_GLASS,true)
	face("enamel",f,.38,base+.95,.07,.05,.18,ZINC,true)
	shell_(f,Vector3(0,-1.1,.6),1.7,1.05+base,1.2,AGED,"plaster")
	t.add_deck(pos(f,0,0,.6),1.7,1.2,f.origin.y+base-.05)
	if not roofed:return
	var y := base+2.35
	slope(f*Vector3(-1.,y,1.35),f*Vector3(1.,y,1.35),f*Vector3(1.,y+.42,.02),f*Vector3(-1.,y+.42,.02),Color("7d8488"),Color("d6d5ce"))
	for s: int in [-1,1]:shell_(f,Vector3(s*.9,base-.05,1.24),.07,y-base,.07,Color("d6d5ce"),"enamel",false,true)

# Boarded porch along the side wall with a row of lights.
func lodge(f: Transform3D, w: float, v: Array, base: float, trim: Color) -> void:
	var side := int(v[0])
	var deep := float(v[1])
	var long_ := float(v[2])
	var g := pos(f,side*w*.5,0,v[3],side*PI*.5)
	rect(pos(g,0,0,deep*.5),long_,deep)
	var tint := Color(v[5])
	shell_(g,Vector3(0,-1.6,deep*.5),long_+.06,1.6+base,deep+.06,PLINTH,"plaster",false)
	shell_(g,Vector3(0,base,deep*.5),long_,2.3-base,deep,tint,"planks",false)
	lean_roof(pos(g,0,0,deep*.5),long_,deep,2.3,.62,Color(v[4]),Color("d6d5ce"),tint,"planks",.3)
	var n := maxi(1,roundi(long_/1.7))
	for i in n:light(pos(g,long_*((i+.5)/n-.5),base+.72,deep),minf(1.25,long_/n-.35),1.05,trim)
	# Its door looks at the street.
	entry(pos(g,-long_*.5*side,0,deep*.5,-PI*.5*side),base-.12,tint.darkened(.35),false)

# ---------------------------------------------------------------- frontage

func masonry(post: Color) -> bool:
	return post.v>.55 and (post.h<.16 or post.s<.12)

func code(kind: String, h: float, col: Color) -> Color:
	return Color(col.r,col.g,col.b,(int(STYLE.get(kind,0))*32+clampi(roundi(h*8.),1,31))/255.)

func run(r: Array) -> void:
	var kind: String=r[0]
	var h: float=r[1]
	var col := Color(r[2])
	# A second colour of the post is that of its cap and of the low wall between the posts.
	var tones: PackedStringArray=String(r[3]).split("/")
	var post := Color(tones[0])
	var front := int(r[4])==1
	var line: Array=r[5]
	if kind=="rail":
		fence({"p":pairs(line),"kind":kind,"h":h,"c":r[2],"post":r[3],"gap":2.6})
		return
	# Masonry posts are the reddish and cream ones, steel posts are dark.
	var stout := front and masonry(post) or kind=="block"
	var tone := code(kind,h,col.lerp(col.lightened(.1),dice.randf()))
	var along := 0.
	var next := 0.
	for i in range(0,line.size()-3,2):
		var a := Vector2(line[i],line[i+1])
		var b := Vector2(line[i+2],line[i+3])
		var long_ := a.distance_to(b)
		if long_<.05:continue
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,ceili(long_/(4. if front else 5.5)))
		var p := frontage(a.x,a.y)
		for j in n:
			var end := a.lerp(b,float(j+1)/n)
			var points := panel_line_(p,frontage(end.x,end.y),.137)
			for k in range(1,points.size()):
				var q := points[k]
				var l := Town.v2(p).distance_to(Town.v2(q))
				if kind=="block":
					var side := (q-p).cross(U).normalized()*.13
					t.quad("home_brick",p+side-U*.5,q+side-U*.5,q+side+U*h,p+side+U*h,col,Rect2(along,-h,l,h+.5))
					t.quad("home_brick",q-side-U*.5,p-side-U*.5,p-side+U*h,q-side+U*h,col,Rect2(along,-h,l,h+.5))
					t.quad("plaster",p+side*1.3+U*h,q+side*1.3+U*h,q-side*1.3+U*h,p-side*1.3+U*h,Color("a8a297"),Rect2(0,0,l,.34))
				else:
					t.quad("yard_fence",p-U*.25,q-U*.25,q+U*h,p+U*h,tone,Rect2(along,-h,l,h+.25))
					if tones.size()>1:
						var wide := (q-p).cross(U).normalized()*.11
						var low := Color(tones[1])
						t.quad("home_brick",p+wide-U*.5,q+wide-U*.5,q+wide+U*.36,p+wide+U*.36,low,Rect2(along,-.5,l,.86))
						t.quad("home_brick",q-wide-U*.5,p-wide-U*.5,p-wide+U*.36,q-wide+U*.36,low,Rect2(along,-.5,l,.86))
						t.quad("plaster",p+wide+U*.36,q+wide+U*.36,q-wide+U*.36,p-wide+U*.36,low.lightened(.1),Rect2(0,0,l,.22))
				along+=l
				p=q
		if not front:continue
		var axis := Basis(U,-(b-a).angle())
		var from := along-long_
		while next<=along+.01:
			var c := a.lerp(b,clampf((next-from)/long_,0.,1.))
			var f := Transform3D(axis,frontage(c.x,c.y))
			if stout:
				shell_(f,Vector3(0,-.4,0),.38,h+.55,.38,post if kind!="block" else col.lerp(Color("a5583c"),.35),"home_brick")
				shell_(f,Vector3(0,h+.15,0),.48,.07 if tones.size()<2 else .2,.48,Color("a8a297") if tones.size()<2 else Color(tones[1]),"plaster",true,true)
			else:shell_(f,Vector3(0,-.27,0),.07,h+.33,.07,post.darkened(.1),"enamel",true,true)
			next+=3.2 if stout else 2.5

func pairs(line: Array) -> Array:
	var out := []
	for i in range(0,line.size(),2):out.append([line[i],line[i+1]])
	return out

func leaves(g: Dictionary) -> void:
	var w: float=g.w
	var h: float=g.h
	var f := Transform3D(Basis(U,-float(g.a)),Vector3(g.x,0,g.z))
	var l := f*Vector3(-w*.5,0,0)
	var r := f*Vector3(w*.5,0,0)
	t.rail(Town.v2(l),Town.v2(r))
	if t.restoring:return
	var single := w<=1.65
	var seats := gate_seat(l,r,single)
	gate_sill(f,seats,w)
	var kind := "wrought" if g.kind=="wrought" else "gate"
	var post := Color(g.post)
	var stout := masonry(post)
	var q := .36 if stout else .1
	if single:
		wicket_frame(f,seats,w,h,post)
		var a := seats[0]
		var b := seats[2]
		var tint := code("picket" if g.kind=="picket" else "sheet",h,Color(g.c))
		t.quad("yard_fence",a+U*.068,b+U*.068,b+U*h,a+U*h,tint,Rect2(0,-h,w,h-.068))
	else:
		var panel := code(kind,h,Color(g.c))
		var head := (seats[0]+seats[2])*.5+U*h
		for s: int in [-1,1]:
			var leaf := gate_plane(f,seats,s,w)
			var a := leaf*Vector3((s-1)*w*.25,0,0)
			var b := leaf*Vector3((s+1)*w*.25,0,0)
			var left := a+U*h if s<0 else head
			var right := head if s<0 else b+U*h
			t.quad("yard_fence",a-U*.1,b-U*.1,right,left,panel,Rect2((s-1)*w*.25,-h,w*.5,h+.1))
			if kind=="gate":
				# The folded crown of each leaf catches light from above.
				var z := f.basis.z*.032
				fine("enamel",left+z,right+z,right-z,left-z,post.lightened(.13),Rect2(0,0,w*.5,.064))
	for s: int in [-1,1]:
		var pier := f.translated_local(Vector3(s*(w+q)*.5,0,0))
		pier.origin.y=seats[1+s].y
		var footing := maxf(.5,pier.origin.y-frontage_y(pier.origin)+.26)
		shell_(pier,-U*footing,q,h+.15+footing,q,post,"home_brick" if stout else "enamel")

func lock_box(g: Dictionary) -> void:
	var r: Array=g.rect
	var w: float=r[2]
	var d: float=r[3]
	var h: float=g.h
	var f := frame_of(r,0.)
	f.origin.y=frontage_y(f*Vector3(0,0,d*.5+.4))+.03
	rect(f,w,d)
	var wall := brick_(Color(g.wall))
	var top := Color(g.top)
	var door := Color(g.door)
	var skin := cover(g.fabric)
	var edge := Color(g.get("trim","33302e"))
	var kind: String=g.kind
	var bays := int(g.bays)
	var one := w/maxi(1,bays)
	var dw := minf(3.1,one-.7)
	var openings: Array[Transform3D]=[]
	for i in bays:
		var frame := pos(f,(i+.5)*one-w*.5,0,d*.5)
		frame.origin.y=bay_level(frame,dw)
		openings.append(frame)
		f.origin.y=maxf(f.origin.y,frame.origin.y-.1)
	if kind=="flat" and bays>=3:
		# Each bay is horizontal, with a step in the parapet and the
		# footing at the party wall. The plan stays a single rectangle.
		for i in bays:
			var opening := openings[i]
			var home := opening.translated_local(-B*d*.5)
			var footing := maxf(1.3,home.origin.y-frontage_y(home*Vector3(0,0,-d*.5))+.65)
			shell_(home,-U*footing,one,h+footing,d,wall,skin,false)
			var lip := .12 if i==0 or i==bays-1 else .0
			part(home,Vector3(-lip*.5 if i==0 else lip*.5,h,0),one+lip,.18,d+.36,top,"steel_wall")
			bay_apron(opening,dw,door,edge)
			door_(opening,0,0,dw,minf(2.35,h-.3),door,edge)
		return
	if kind=="port":
		# Closed bay on the left, open drive with a pier on the right.
		var cut := w*.42
		shell_(f,Vector3((cut-w)*.5,-1.,0),cut,h+1.,d,wall,skin)
		shell_(f,Vector3(cut*.5,-1.,-d*.5+.15),w-cut,h+1.,.3,wall.darkened(.1),skin)
		shell_(f,Vector3(w*.5-.2,-1.,0),.4,h+1.,d,wall.lerp(Color("a5583c"),.3),skin)
		var opening := pos(f,(cut-w)*.5,0,d*.5)
		dw=minf(2.7,cut-.4)
		opening.origin.y=bay_level(opening,dw)
		bay_apron(opening,dw,door,edge)
		door_(opening,0,0,dw,2.2,door,edge)
		door_(f,cut*.5-.2,-d*.5+.32,w-cut-1.4,2.2,door,edge)
		shell_(f,Vector3(0,h,.2),w+.5,.3,d+.7,top,"steel_wall")
		if not t.restoring:t.quad("enamel",f*Vector3(-w*.5,h-.01,-d*.5),f*Vector3(w*.5,h-.01,-d*.5),f*Vector3(w*.5,h-.01,d*.5+.5),f*Vector3(-w*.5,h-.01,d*.5+.5),Color("c9cac6"),Rect2(0,0,w,d))
		return
	var foot := maxf(1.35,f.origin.y-frontage_y(f*Vector3(0,0,-d*.5))+.7)
	shell_(f,-U*foot,w,h+foot,d,wall,skin,false)
	if kind=="wicket":
		var opening := pos(f,w*.14,0,d*.5)
		opening.origin.y=bay_level(opening,w*.46)
		bay_apron(opening,w*.46,door,edge)
		door_(opening,0,0,w*.46,h-.5,door,edge)
		door_(f,-w*.34,d*.5,.95,1.95,door,edge)
		light(pos(f,-w*.34,2.1,d*.5),.95,.55,Color("8f8a80"))
	else:
		for opening in openings:
			bay_apron(opening,dw,door,edge)
			door_(opening,0,0,dw,minf(2.35,h-.3),door,edge)
	if kind=="pediment":
		gable_roof(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,w*.36)],top,Color("dfe1df"),Color(g.get("gable",g.wall)),"siding_wall" if g.has("gable") else skin,.3)
	else:
		part(f,Vector3(0,h,0),w+.24,.18,d+.36,edge if g.has("trim") and skin!="home_brick" else top,"steel_wall")
	if g.has("flake") and not t.restoring:
		# Whitewash fallen off under the roof and at the foot.
		for i in 4:
			var e := side_(f,w,d,i)
			var long_ := d if i%2 else w
			for k in floori(long_*9.):
				var x := (dice.randf()-.5)*(long_-.5)
				var l := dice.randf_range(.04,.17)
				var y := h-dice.randf_range(.03,.16)-.35*dice.randf()*dice.randf() if k%4 else dice.randf_range(.05,.4)
				var c := Color("9a8a76").lerp(Color("7c6c5c"),dice.randf())
				t.quad("plaster",e*Vector3(x-l*.6,y-l*.2,.012),e*Vector3(x+l*.4,y-l*.5,.012),e*Vector3(x+l*.7,y+l*.3,.012),e*Vector3(x-l*.3,y+l*.45,.012),c,Rect2(x,y,l,l))
	if g.has("trim") and skin!="home_brick":
		for s: int in [-1,1]:face("enamel",f,s*(w*.5-.2),0,d*.5+.025,.4,h,edge)

# Doors of strong colour, the fence sheet would wash them out.
var bold := false

func door_(f: Transform3D, x: float, z: float, w: float, h: float, col: Color, edge: Color) -> void:
	face("enamel",f,x,0,z+.03,w+.22,h+.11,edge)
	if bold:face("steel_wall",f,x,0,z+.06,w,h,col)
	else:face("yard_fence",f,x,0,z+.06,w,h,Color(col.r,col.g,col.b,4./255.))
	face("enamel",f,x,.03,z+.075,.04,h-.03,col.darkened(.45),true)
	face("enamel",f,x+.16,1.,z+.085,.05,.17,ZINC,true)

# Outbuildings: four walls, one roof, a door and a light.
func outhouse(q: Array, number: int) -> void:
	var w: float=q[2]
	var d: float=q[3]
	var f := frame_of(q,0.)
	f.origin.y=ground(f.origin)+.05
	if q[6]!="canopy":rect(f,w,d)
	if q[6]=="glass":
		var g := f if w>=d else pos(f,0,0,0,PI*.5)
		hoops.append(g.scaled_local(Vector3(maxf(w,d)/6.,1.,minf(w,d)/3.)))
		return
	if q[6]=="box":
		# Tall steel container.
		shell_(f,Vector3(0,-.6,0),w,4.1,d,Color(q[5]),"steel_wall")
		return
	if q[6]=="gallery":
		# Yard wall of crimson sheets, a pale band and a glazed row under a flat roof.
		if t.restoring:return
		shell_(f,Vector3(0,-1.2,0),w,3.,d,Color("742834"),"steel_wall",false)
		shell_(f,Vector3(0,1.8,0),w+.03,.42,d+.03,Color("ddd9cc"),"enamel",false)
		shell_(f,Vector3(0,2.22,0),w-.06,.72,d-.06,DARK_GLASS,"enamel",false)
		var posts_ := roundi(w/1.5)
		for i in posts_+1:face("enamel",f,(float(i)/posts_-.5)*(w-.1),2.22,d*.5,.12,.72,Color("75523c"))
		lean_roof(f,w,d,2.94,.34,Color(q[5]),Color("a7a8a4"),Color("75523c"),"planks",.45)
		return
	if q[6]=="canopy":
		# Tinted sheets on four posts beside the house.
		var glass_ := Color(q[5])
		for x: int in [-1,1]:
			for z: int in [-1,1]:shell_(f,Vector3(x*(w*.5-.1),0,z*(d*.5-.1)),.07,2.6,.07,IRON_POST,"enamel",false)
		slope(f*Vector3(-w*.5,2.5,d*.5),f*Vector3(w*.5,2.5,d*.5),f*Vector3(w*.5,2.95,-d*.5),f*Vector3(-w*.5,2.95,-d*.5),glass_,glass_.darkened(.2))
		return
	if t.restoring:return
	var kind := (number*7+3)%5
	var h := 2.05+.1*((number*3)%4)+(.12 if w*d>45. else 0.)
	var wall: Color=[Color("7d6a55"),Color("a9a497"),Color("8b8f8e"),Color("94604a"),Color("6b6258")][kind]
	var skin: String=["planks","home_brick","steel_wall","home_brick","planks"][kind]
	var top := Color(q[5])
	shell_(f,Vector3(0,-1.,0),w,h+1.,d,wall,skin,false)
	if q[6]=="hut":
		# Behind the houses: four walls and one sloping sheet.
		var x := w*.5+.15
		var z := d*.5+.15
		t.quad("steel_wall",f*Vector3(-x,h-.05,z),f*Vector3(x,h-.05,z),f*Vector3(x,h+.3,-z),f*Vector3(-x,h+.3,-z),top,Rect2(0,0,w,d))
		t.quad(cover(skin),f*Vector3(w*.5,h-.1,-d*.5),f*Vector3(-w*.5,h-.1,-d*.5),f*Vector3(-w*.5,h+.3,-d*.5),f*Vector3(w*.5,h+.3,-d*.5),wall,Rect2(0,0,w,.4))
		return
	if w*d>34. and minf(w,d)>3.6:
		gable_roof(f if w>=d else pos(f,0,0,0,PI*.5),maxf(w,d),minf(w,d),h,[Vector2(1,0),Vector2(0,minf(w,d)*.17)],top,Color("7a766e"),wall,skin,.22)
	else:
		lean_roof(f,w,d,h,.3,top,Color("7a766e"),wall,skin,.2)
	face("planks",f,w*.18,.03,d*.5+.03,.92,1.85,wall.darkened(.35))
	for i in 4:
		var long_ := d if i%2 else w
		var n := 1 if i==0 and w>3.4 else floori(long_/4.6) if i else 0
		for k in n:
			var x := -w*.24 if i==0 else long_*((k+.5)/n-.5)
			face("enamel",side_(f,w,d,i),x,1.07,.025,.8,.66,FRAME)
			face("enamel",side_(f,w,d,i),x,1.14,.04,.66,.52,DARK_GLASS)

# ----------------------------------------------------------- pipes and wires

func line_pipe(points: Array, tint: Color) -> void:
	var path := PackedVector3Array()
	for p: Array in points:path.append(Vector3(p[0],t.world.ground(p[0],p[1])+float(p[2]),p[1]))
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var plan := Town.v2(a).distance_to(Town.v2(b))
		if not t.restoring:
			rod(a,b,.05,tint,"enamel",7,-1.,false)
			ball(b,Vector3.ONE*.07,tint,"enamel",7)
		if plan<1.:continue
		# Tall spans rest on their ends and leave the drive free.
		var n := maxi(1,roundi(plan/6.5)) if float(points[i][2])<2.7 else 1
		for j in n+1:
			var q := a.lerp(b,clampf(float(j)/n,.01,.99))
			var g := ground(q)
			obstacle(Vector3(q.x,g,q.z),.06,6)
			if not t.restoring:rod(Vector3(q.x,g-.3,q.z),Vector3(q.x,q.y-.04,q.z),.034,IRON_POST,"enamel",6,-1.,false)

func wires(s: Dictionary) -> void:
	var tops: Array[Transform3D]=[]
	for q: Array in s.poles:
		var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
		obstacle(f.origin,.17,8)
		tops.append(f)
		poles[int(q[3])].append(f)
	for q: Array in s.get("struts",[]):
		# Leaning prop of a corner pole.
		if not t.restoring:rod(t.gy(q[2],q[3])-U*.4,t.gy(q[0],q[1])+U*5.4,.12,Color("a39c90"),"stone",7)
	for q: Array in s.get("ladders",[]):ladder(q)
	if t.restoring:return
	var line := Color("26272a")
	for q: Array in s.wires:
		for z: float in [-.62,-.24,.24,.62]:
			hang(tops[q[0]]*Vector3(0,7.72,z),tops[q[1]]*Vector3(0,7.72,z),.55+.08*z,line)
	for q: Array in s.drops:
		var end: Vector3=t.gy(q[1],q[2])+U*float(q[3])
		hang(tops[q[0]]*Vector3(0,7.4,0),end,.3,line)

func hang(a: Vector3, b: Vector3, sag: float, col: Color) -> void:
	var last := a
	for k in 5:
		var u := (k+1)/5.
		var q := a.lerp(b,u)-U*(4.*sag*u*(1.-u))
		rod(last,q,.011,col,"enamel",3,-1.,false)
		last=q

# --------------------------------------------------------------- instances

func display() -> void:
	start()
	var frames := [t.shape(casing.bind(0)),t.shape(casing.bind(1))]
	for key: Vector3i in casings:
		var rows: Array=casings[key]
		var many := MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.use_colors=true
		many.mesh=frames[key.z]
		many.instance_count=rows.size()
		for i in rows.size():
			many.set_instance_transform(i,rows[i][0])
			many.set_instance_color(i,rows[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh=many
		node.visibility_range_end=CASING
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)
	t.many(t.shape(hoop),hoops,[],190.,false)
	stand_(t.shape(pole.bind(0)),poles[0])
	stand_(t.shape(pole.bind(1)),poles[1])
	if not tally.is_empty():print("Private plots, vertices: ",tally)

# Poles in cells of 200 m: few of them stand in one of 100 m.
func stand_(mesh: Mesh, rows: Array) -> void:
	var cells := {}
	for x: Transform3D in rows:
		cells.get_or_add(Vector2i(floori(x.origin.x/Town.TILE),floori(x.origin.z/Town.TILE)),[]).append(x)
	for key: Vector2i in cells:
		var many := MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=mesh
		many.instance_count=cells[key].size()
		for i in cells[key].size():many.set_instance_transform(i,cells[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh=many
		node.visibility_range_end=470.
		t.add_child(node)

# Boards round a light of 1.3 by 1.5 m, white: the instance brings the paint.
func casing(kind: int) -> void:
	var f := Transform3D.IDENTITY
	var c := Color.WHITE
	for s: int in [-1,1]:part(f,Vector3(s*.72,-.1,.045),.13,1.72,.05,c)
	part(f,Vector3(0,1.5,.045),1.57,.13,.06,c)
	part(f,Vector3(0,-.12,.05),1.6,.1,.08,c)
	if kind==0:return
	# Carved head and foot boards.
	part(f,Vector3(0,1.63,.045),1.75,.08,.13,c)
	for i in 5:part(f,Vector3((i-2)*.3,1.71,.045),.2,.1+.09*(2-absi(i-2)),.035,c)
	for i in 4:part(f,Vector3((i-1.5)*.36,-.25,.045),.2,.13,.035,c)

func hoop() -> void:
	# Greenhouse 6 by 3 m under milky film.
	var film := Color("ccd6d0")
	for i in 6:
		var a := PI*i/6.
		var b := PI*(i+1)/6.
		var p := Vector2(-cos(a)*1.5,sin(a)*2.05)
		var q := Vector2(-cos(b)*1.5,sin(b)*2.05)
		t.quad("enamel",Vector3(3,p.y,p.x),Vector3(-3,p.y,p.x),Vector3(-3,q.y,q.x),Vector3(3,q.y,q.x),film,Rect2(0,0,6,.8))
		t.quad("enamel",Vector3(3,p.y,p.x),Vector3(3,0,0),Vector3(3,0,0),Vector3(3,q.y,q.x),film.darkened(.06),Rect2(0,0,1,1))
		t.quad("enamel",Vector3(-3,0,0),Vector3(-3,p.y,p.x),Vector3(-3,q.y,q.x),Vector3(-3,0,0),film.darkened(.06),Rect2(0,0,1,1))
		for k in 4:rod(Vector3(6*(k/3.-.5),p.y,p.x),Vector3(6*(k/3.-.5),q.y,q.x),.022,ZINC,"enamel",4,-1.,false)
	for s: int in [-1,1]:part(Transform3D.IDENTITY,Vector3(s*3.02,.05,0),.04,1.75,.8,film.darkened(.18),"enamel")

func pole(kind: int) -> void:
	var f := Transform3D.IDENTITY
	var wood := Color("64574b")
	var grey := Color("b3afa3")
	# One material: every further surface is drawn again in each shadow pass.
	var skin := "planks" if kind==0 else "stone"
	if kind==0:
		# Log on a concrete stub, bound with wire.
		part(f,Vector3(.16,-.8,0),.17,2.7,.2,grey,"planks")
		rod(Vector3(0,.25,0),Vector3(0,8.1,0),.115,wood,"planks",8,.085)
		for y: float in [.7,1.5]:rod(Vector3(.06,y,0),Vector3(.06,y+.09,0),.19,Color("4a4644"),"planks",8)
	else:
		rod(Vector3(0,-.8,0),Vector3(0,8.1,0),.145,grey,"stone",7,.095)
	part(f,Vector3(0,7.5,0),.09,.1,1.5,wood if kind==0 else ZINC,skin)
	for z: float in [-.62,-.24,.24,.62]:rod(Vector3(0,7.6,z),Vector3(0,7.75,z),.035,Color("dfe3e0"),skin,6)
