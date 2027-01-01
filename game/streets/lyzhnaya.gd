extends "res://game/streets/kamyshlinskaya.gd"
## Lyzhnaya: houses, shop 2A, fences, garage rows and line posts from
## tools/lyzhnaya_homes.py. Common house and fence parts come from the rows of
## private houses, only shapes seen nowhere else are drawn here.
const BLACK := Color("2a2a2b")
const BAND := Color("cf2b24")
var trim_ := ""
var lanes_: RefCounted

func lanes() -> RefCounted:
	if not lanes_:lanes_=preload("res://game/streets/market_lane.gd").new(t,range_end)
	return lanes_

func replace_house(b: Dictionary) -> bool:
	if b.has("kam") and b.kam.has("shop"):
		lanes().shop(b)
		return true
	if b.has("kam") and (b.kam.has("shed") or b.kam.has("balcony") or b.kam.has("middle")):
		lanes().home(frame_of(b.rect,float(b.y)),float(b.rect[2]),float(b.rect[3]),b.kam)
		return true
	return super(b)

func finish() -> void:
	super()
	var set_: Dictionary=t.d.lyzhnaya
	dice.seed=1060
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for a: Dictionary in set_.awnings:awning(a)
	for r: Array in set_.rows:garage_row(r)
	workshop(set_.workshop)
	for p: Array in set_.poles:line_post(p)
	overhead(set_.wires)
	var signs := []
	for r: Array in set_.signs:
		obstacle(t.gy(r[0],r[1]),.06,6)
		signs.append(Transform3D(Basis(U,-float(r[2])),t.gy(r[0],r[1])))
	t.many(t.shape(preload("res://game/streets.gd").crossing.bind(t,Transform3D.IDENTITY)),signs,[],237.)
	Grass.plant(self,set_.tufts,1060)
	Grass.plant(self,t.d.alley_grass,1110)
	# Suvorova: the mesh fence round no. 8 and the uncut lawns.
	dice.seed=1185
	for f: Dictionary in t.d.suvorova.fences:fence(f)
	for g: Dictionary in t.d.suvorova.gates:gate(g)
	Grass.plant(self,t.d.suvorova.tufts,1185)
	for item: Dictionary in t.d.suvorova.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in t.d.suvorova.garages:lockup(g)
	for p: Array in t.d.suvorova.poles:line_post(p)
	overhead(t.d.suvorova.wires)
	kiosk(t.d.suvorova.kiosk)
	no_entry(t.d.suvorova.no_entry)
	var path_ := []
	for p: Array in set_.path:path_.append(Vector2(p[0],p[1]))
	trodden(path_,1.7)
	# Stadionnaya from tools/stadionnaya.py.
	dice.seed=1091
	var row_: Dictionary=t.d.stadionnaya
	for item: Dictionary in row_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in row_.garages:lockup(g)
	for f: Dictionary in row_.fences:fence(f)
	for g: Dictionary in row_.gates:gate(g)
	overhead(row_.wires)
	for p: Array in row_.poles:line_post(p)
	Grass.plant(self,row_.tufts,1091)
	# Bazarny lane, Inkubatornaya and Chistopolskaya from tools/market_lanes.py.
	lanes().finish()
	Grass.plant(self,row_.high,1092,1.85)


# White service cabin with a blue stripe beside no. 1 on Suvorova.
func kiosk(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)+.1
	var w: float=r[2]
	var d: float=r[3]
	rect(f,w,d)
	if t.restoring:return
	var skin := Color("dcdfdf")
	part(f,Vector3(0,-1.2,0),w+.1,1.34,d+.1,AGED,"stone")
	part(f,Vector3(0,.14,0),w,2.7,d,skin,"siding_wall")
	part(f,Vector3(0,1.32,0),w+.03,.36,d+.03,Color("3f86bd"),"siding_wall")
	part(f,Vector3(0,2.84,0),w+.24,.14,d+.24,Color("8b9092"),"steel_wall")
	var side := pos(f,-w*.5,0,0,-PI*.5)
	part(side,Vector3(0,.5,.03),d-.5,2.1,.06,Color("7f8b90"),"enamel")
	for i in 7:part(side,Vector3((d-.5)*(i/6.-.5),.5,.08),.04,2.1,.04,Color("e8e8e4"),"enamel")
	for y: float in [.5,1.2,1.9,2.58]:part(side,Vector3(0,y,.08),d-.5,.04,.04,Color("e8e8e4"),"enamel")
	part(f,Vector3(w*.28,.15,d*.5+.03),.95,2.1,.06,Color("565c60"),"enamel")

# Trodden earth under the trees. The strip is wider than the path, its ragged
# rim and the turf inside come from worn_path.gdshader.
func trodden(points: Array,width: float) -> void:
	if not t.mats.has("lz_trodden"):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/sh/worn_path.gdshader")
		m.set_shader_parameter("mineral",load("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",load("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",load("res://tex/asphalt_02_h.jpg"))
		m.set_shader_parameter("snow",load("res://tex/snow_02_d.jpg"))
		t.mats.lz_trodden = m
	var line: Array[Vector2] = []
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var n := maxi(1,ceili(a.distance_to(b)))
		for j in n:line.append(a.lerp(b,float(j)/n))
	line.append(points[-1])
	var rows := []
	for i in line.size():
		var way := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var side := way.orthogonal()
		var half := width*.5*(1.+.07*sin(i*.9)+.05*sin(i*2.3))
		var row: Array[Vector3] = []
		for k: Array in [[-1.,.006],[-.45,.024],[.45,.024],[1.,.006]]:
			var p: Vector2 = line[i]+side*k[0]*half
			row.append(t.gy(p.x,p.y)+U*k[1])
		rows.append(row)
	for i in rows.size()-1:
		if t.world.on(line[i].x,line[i].y).r>.55:continue
		for k in 3:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i+1][k]
			var c: Vector3 = rows[i+1][k+1]
			var e: Vector3 = rows[i][k+1]
			# V is the place across the strip, -1 and 1 on its edges.
			var near: float = [-1.,-.45,.45][k]
			var far: float = [-.45,.45,1.][k]
			if (b-a).cross(e-a).y>0.:t.quad("lz_trodden",a,b,c,e,Color.WHITE,Rect2(0,far,1,near-far))
			else:t.quad("lz_trodden",e,c,b,a,Color.WHITE,Rect2(0,near,1,far-near))

func no_entry(r: Array) -> void:
	var o := t.gy(r[0],r[1])
	obstacle(o,.06,6)
	if t.restoring:return
	var f := frame_of([o.x,o.z,1.,1.,r[2]],o.y)
	rod(o-U*.3,o+U*2.95,.035,Color("8b9092"),"enamel",7)
	var face := pos(f,0,2.6,.05)
	half_round(face,.32,Color("b92523"))
	half_round(face*Transform3D(Basis(B,PI),Vector3.ZERO),.32,Color("b92523"))
	part(face,Vector3(0,-.055,.03),.46,.11,.02,Color("ecebe6"),"enamel")

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	if spec.has("boiler"):
		boiler(f,w,d,spec)
		return
	trim_=String(spec.get("surround",""))
	super(f,w,d,spec)
	if spec.has("modern"):modern(f,w,d,spec)
	if spec.has("blind"):blind_side(f,w,d,spec)
	if spec.has("attic"):attic(f,d,spec)
	if spec.has("panorama"):ribbon(f,w,d,spec)
	if spec.has("shop"):shop(f,w,d,spec)
	trim_=""

func window_at(f: Transform3D, w: float, h: float) -> void:
	super(f,w,h)
	if trim_=="" or t.restoring:return
	# Toothed surround of darker brick.
	var col := Color(trim_)
	part(f,Vector3(0,h+.06,.02),w+.66,.2,.07,col,"brickw")
	part(f,Vector3(0,-.27,.02),w+.66,.18,.07,col,"brickw")
	for s: int in [-1,1]:
		for i in 5:
			part(f,Vector3(s*(w*.5+.17-.03*(i%2)),h*i/5.,.02),.2 if i%2 else .27,h/5.-.02,.06,col,"brickw")

func black_window(f: Transform3D, w: float, h: float, parts: int) -> void:
	window_at(f,w,h)
	if t.restoring:return
	part(f,Vector3(0,h-.04,.13),w+.16,.1,.09,BLACK,"enamel")
	part(f,Vector3(0,-.05,.13),w+.16,.1,.09,BLACK,"enamel")
	for i in parts+1:part(f,Vector3(w*(float(i)/parts-.5),-.02,.13),.08,h+.04,.09,BLACK,"enamel")

# White and dark brown front of no. 12 with a glazed corner on the right.
func modern(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,0,d*.5)
	var h: float=spec.eaves
	var brown := Color("4b3630")
	black_window(pos(g,-w*.3,3.3,.03),1.5,1.35,2)
	black_window(pos(g,w*.14,3.05,.1),1.9,1.45,2)
	black_window(pos(g,w*.14,4.85,.1),1.9,.62,1)
	black_window(pos(g,-w*.3,.95,.03),1.5,1.35,2)
	if t.restoring:return
	part(g,Vector3(-w*.06,.3,.06),1.2,h+.55,.16,brown,"planks")
	part(g,Vector3(w*.14,.3,.05),2.5,h+.3,.1,Color(spec.wall),"plaster")
	# Corner bay with two tiers of panes.
	var c := pos(g,w*.5-1.75,0,.35)
	part(c,Vector3(0,.2,0),3.5,h+.05,.9,brown,"planks")
	for level: float in [.7,3.15]:
		for i in 3:
			var q := pos(c,(i-1)*1.06,level,.46)
			part(q,Vector3(0,0,0),1.,2.1,.06,BLACK,"enamel")
			pane(pos(q,0,.08,.045),.84,1.94)
		var side := pos(c,1.76,level,-.05,PI*.5)
		part(side,Vector3.ZERO,.74,2.1,.05,BLACK,"enamel")
		pane(pos(side,0,.08,.04),.6,1.94)
	# Round-headed dormer above the brown strip.
	var a := pos(f,w*.23,h+1.,d*.5-.9).scaled_local(Vector3.ONE*1.3)
	part(a,Vector3(0,-.4,-.5),1.9,.9,2.4,brown,"steel_wall")
	for i in 8:
		var u0 := PI*i/8.
		var u1 := PI*(i+1)/8.
		var p0 := Vector3(cos(u0)*.98,.5+sin(u0)*.98,0)
		var p1 := Vector3(cos(u1)*.98,.5+sin(u1)*.98,0)
		var back := Vector3(0,0,-1.8)
		var fwd := Vector3(0,0,.78)
		t.quad("steel_wall",a*(p0+fwd),a*(p0+back),a*(p1+back),a*(p1+fwd),brown.lightened(.05),Rect2(0,0,2.5,.4))
	half_round(pos(a,0,.5,.7),.9,Color("3a4650"))

# Long wall of no. 10: one arched door in a red-brown frame, a small dormer.
func blind_side(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,w*.07,0,d*.5)
	var col := Color("7c3f33")
	if t.restoring:return
	part(g,Vector3(0,.35,.02),1.5,2.1,.09,col,"paint")
	half_round(pos(g,0,2.45,.07),.75,col)
	part(g,Vector3(0,.4,.08),1.05,1.95,.07,Color("5b3029"),"paint")
	pane(pos(g,0,1.25,.12),.72,.95)
	var h: float=spec.eaves
	var tint := Color(spec.top)
	var e := pos(f,-w*.17,h+.95,d*.5*.66).scaled_local(Vector3(1.75,1.55,1.5))
	for s: int in [-1,1]:
		var a := e*Vector3(s*1.05,-.1,.75)
		var b := e*Vector3(s*1.05,-.1,-.4)
		var c := e*Vector3(0,1.35,-1.9)
		var top := e*Vector3(0,1.35,.85)
		if s>0:t.quad("steel_wall",a,b,c,top,tint.lightened(.05),Rect2(0,0,1.8,1.7))
		else:t.quad("steel_wall",b,a,top,c,tint.lightened(.05),Rect2(0,0,1.8,1.7))
		rod(a,top,.05,Color("e2e2dc"),"enamel",5)
	t.quad("planks",e*Vector3(-.95,-.1,.62),e*Vector3(.95,-.1,.62),e*Vector3(0,1.25,.62),e*Vector3(0,1.25,.62),Color("8b8f8d"),Rect2(0,0,1.9,1.35))
	part(e,Vector3(0,.12,.66),.5,.62,.05,Color("3d4a50"),"enamel")

# Two attic windows and a small one at the top of the gable of no. 11.
func attic(f: Transform3D, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,float(spec.eaves),d*.5)
	for s: int in [-1,1]:window_at(pos(g,s*1.15,.55,.02),1.,1.35)
	window_at(pos(g,0,3.3,.02),.95,.75)

# Upper ribbon of tall panes on the left, low windows under it.
func ribbon(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,0,d*.5)
	black_window(pos(g,-w*.22,2.95,.05),5.4,2.1,7)
	black_window(pos(g,w*.12,3.95,.03),.8,.55,1)
	black_window(pos(g,w*.36,3.25,.03),1.35,1.4,2)
	black_window(pos(g,-w*.3,.8,.03),1.3,1.,2)
	black_window(pos(g,w*.06,.8,.03),.9,1.,1)
	black_window(pos(g,w*.34,.8,.03),1.5,1.,2)
	if t.restoring:return
	rod(g*Vector3(w*.03,.1,.12),g*Vector3(w*.03,5.2,.12),.055,Color("5c3a34"),"enamel",7)
	part(f,Vector3(w*.2,float(spec.eaves)+.6,0),.62,3.1,.62,Color("5c3a34"),"steel_wall")
	part(f,Vector3(w*.2,float(spec.eaves)+3.7,0),.78,.08,.78,BLACK,"enamel")

# Shop 2A: red band round the top, green porch, windows in pairs and a white
# and red board. Its words cannot be made out, so it stays plain.
func shop(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,0,d*.5)
	var h: float=spec.eaves
	for i in 3:
		var c := pos(g,w*(.0+.125*i),1.25,.03)
		window_at(pos(c,-.62,0,0),1.12,1.6)
		window_at(pos(c,.62,0,0),1.12,1.6)
	var door := pos(g,-w*.19,0,0)
	rect(pos(g,w*.42,0,.7),w*.15,1.5)
	if t.restoring:return
	for i in 4:
		var side := pos(f,0,0,0,i*PI*.5)
		var half := (d if i%2==0 else w)*.5
		part(side,Vector3(0,h-.75,half+.31),(w if i%2==0 else d)+1.3,1.3,.68,BAND,"paint")
	part(pos(g,w*.42,0,.7),Vector3(0,.1,0),w*.15,h-.7,1.5,Color(spec.wall).lightened(.04),"siding_wall")
	var green := Color("3fae3c")
	for s: int in [-1,1]:part(door,Vector3(s*1.75,.0,.55),.42,h-.75,1.2,green,"paint")
	part(door,Vector3(0,h-1.35,.55),3.9,.62,1.2,green,"paint")
	part(door,Vector3(0,.1,.02),3.1,2.65,.08,green.darkened(.3),"paint")
	part(door,Vector3(0,.12,.08),1.7,2.3,.06,BLACK,"enamel")
	for s: int in [-1,1]:pane(pos(door,s*.41,.22,.13),.74,2.05)
	part(door,Vector3(-.5,h-1.36,1.19),2.5,.56,.08,Color("eceae6"),"enamel")
	part(door,Vector3(1.28,h-1.36,1.19),1.,.56,.08,BAND.lightened(.1),"enamel")
	for k in 2:part(door,Vector3(0,-.6-.0*k,1.3+.32*k),4.4,.72-.17*k,.9,AGED,"stone")

func lockup(g: Dictionary) -> void:
	if String(g.kind)!="hip":
		super(g)
		return
	var plain := g.duplicate()
	plain.kind="none"
	plain.fabric=g.fabric
	var r: Array=g.rect
	super(plain)
	var f := frame_of(r,0.)
	f.origin.y=lockup_level(g,f,bay_layout(g,f))
	hipped(f,r[2],r[3],g.h,1.25,Color(g.top),Color("e4e2da"),.45)
	if t.restoring:return
	for s: int in [-1,0,1]:
		if s==0 and int(g.bays)<2:continue
		for i in 8:part(f,Vector3(s*(float(r[2])*.5-.2),.2+i*.3,float(r[3])*.5+.02),.36 if i%2 else .26,.28,.06,Color("a4472f"),"brickw")

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	if kind=="wire":
		# See-through netting: light rails and thin uprights.
		for y: float in [.08,h-.06]:part(f,Vector3(0,y,0),w+.02,.03,.03,col,"enamel")
		var n := maxi(3,roundi(w/.24))
		for i in n:part(f,Vector3(w*((i+.5)/n-.5),.09,0),.012,h-.16,.012,col,"enamel")
		return
	if kind!="block":
		super(f,w,h,kind,col,post)
		return
	# Light sheets between dark rubble piers on a rubble footing.
	part(f,Vector3(0,-.5,0),w+.1,.98,.32,post,"stone")
	part(f,Vector3(0,.6,0),w-.42,h-.72,.045,col,"steel_wall")
	for y: float in [.52,h-.1]:part(f,Vector3(0,y,.0),w-.36,.045,.06,BLACK,"enamel")
	for s: int in [-1,1]:
		part(f,Vector3(s*w*.5,-.5,0),.44,h+.6,.44,post,"stone")
		part(f,Vector3(s*w*.5,h+.1,0),.54,.08,.54,post.darkened(.2),"stone")

# Bent green sheet over the way into the garage of no. 10, on thin posts.
func awning(a: Dictionary) -> void:
	var r: Array=a.rect
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=a.h
	var tint := Color(a.c)
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			var p := f*Vector3(x*(w*.5-.1),0,z*(d*.5-.1))
			p.y=ground(p)
			obstacle(p,.07,6)
			if not t.restoring:rod(p-U*.3,f*Vector3(x*(w*.5-.1),h,z*(d*.5-.1)),.045,IRON_POST,"enamel",7)
	if t.restoring:return
	for i in 8:
		var u0 := i/8.
		var u1 := (i+1)/8.
		var p := Vector2((u0-.5)*(w+.3),h+sin(u0*PI)*.75)
		var q := Vector2((u1-.5)*(w+.3),h+sin(u1*PI)*.75)
		t.quad("steel_wall",f*Vector3(p.x,p.y,d*.5),f*Vector3(q.x,q.y,d*.5),f*Vector3(q.x,q.y,-d*.5),f*Vector3(p.x,p.y,-d*.5),tint,Rect2(0,0,.8,d))
		t.quad("steel_wall",f*Vector3(q.x,q.y-.03,d*.5),f*Vector3(p.x,p.y-.03,d*.5),f*Vector3(p.x,p.y-.03,-d*.5),f*Vector3(q.x,q.y-.03,-d*.5),tint.darkened(.25),Rect2(0,0,.8,d))

# Part of a garage cooperative: [x, z, width, depth, angle, doors, height].
func garage_row(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	var n := int(r[5])
	rect(f,w,d)
	var one := w/n
	for i in n:
		var c := pos(f,(i+.5)*one-w*.5,0,0)
		var face := pos(c,0,0,d*.5)
		face.origin.y=bay_level(face,2.54)
		c.origin.y=face.origin.y
		bay_apron(face,2.54)
		if t.restoring:continue
		part(c,Vector3(0,-2.4,0),one,2.5,d+.06,AGED,"stone")
		var h: float=r[6]+dice.randf_range(-.12,.22)
		var wall: Color=[Color("aaa397"),Color("b4ab9b"),Color("a8745a"),Color("9f9a90")][mini(3,floori(dice.randf()*4.))]
		part(c,Vector3(0,.05,0),one,h,d,wall,"brickw" if wall.s>.12 else "stone")
		part(c,Vector3(0,h+.04,0),one+.02,.16,d+.36,Color("57534f").lerp(Color("7d8a8c"),float(dice.randf()<.35)),"slate")
		var door: Color=[Color("8d9291"),Color("5f6d72"),Color("7a4a3a"),Color("4e6257"),Color("a3a19a"),Color("6d5d52")][mini(5,floori(dice.randf()*6.))]
		part(face,Vector3(0,.03,.0),2.72,2.16,.09,IRON_POST,"enamel")
		part(face,Vector3(0,.06,.04),2.54,2.05,.06,door,"steel_wall")
		part(face,Vector3(0,.06,.08),.03,2.05,.02,door.darkened(.35),"enamel")
		part(face,Vector3(.22,1.05,.09),.05,.16,.05,ZINC,"enamel")

# Two-storey workshop at the bend: brick below, unfinished pale boards above,
# rust-red sheet canopy on posts and a painted board. The picture on the board
# is not copied, only its place and main colours are.
func workshop(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	f.origin.y=ground(f*Vector3(0,0,d*.5+1.))+.03
	rect(f,w,d)
	for i in 4:
		var x := w*(i/3.-.5)*.96
		window_at(pos(f,w*((i+.5)/4.-.5)*.94,3.75,d*.5+.075),1.25,1.25)
		obstacle(f*Vector3(x,0,d*.5+2.6),.07,6)
	for s: int in [-1,1]:
		for i in 2:window_at(pos(f,s*(w*.5+.075),3.75,d*(i-.5)*.5,s*PI*.5),1.2,1.25)
	if t.restoring:return
	part(f,Vector3(0,-2.2,0),w+.08,2.4,d+.08,AGED,"stone")
	part(f,Vector3(0,.2,0),w,2.9,d,Color("a89377"),"brickw")
	part(f,Vector3(0,3.1,0),w+.12,2.65,d+.12,Color("d6d4c9"),"plaster")
	hipped(f,w,d,5.75,1.35,Color("6b4a41"),Color("ddd9c4"),.7)
	for i in 3:
		var c := pos(f,w*(i-1)/3.1,0,d*.5)
		part(c,Vector3(0,.05,.03),2.9,2.4,.08,Color("2f4a86") if i!=1 else Color("4b4742"),"steel_wall")
	var z0 := d*.5
	var z1 := z0+2.8
	var a := f*Vector3(-w*.5-.5,2.72,z1)
	var b := f*Vector3(w*.5+.5,2.72,z1)
	t.quad("steel_wall",a,b,f*Vector3(w*.5+.5,3.25,z0),f*Vector3(-w*.5-.5,3.25,z0),Color("6e4b3f"),Rect2(0,0,w+1.,2.9))
	t.quad("steel_wall",b-U*.05,a-U*.05,f*Vector3(-w*.5-.5,3.2,z0),f*Vector3(w*.5+.5,3.2,z0),Color("3c302b"),Rect2(0,0,w+1.,2.9))
	for i in 4:
		var x := w*(i/3.-.5)*.96
		var p := f*Vector3(x,0,d*.5+2.6)
		p.y=ground(p)
		rod(p-U*.3,f*Vector3(x,2.72,d*.5+2.6),.045,IRON_POST,"enamel",7)
	var board := pos(f,w*.12,.25,d*.5+2.66)
	part(board,Vector3.ZERO,4.6,2.2,.04,Color("4a4640"),"paint")
	part(board,Vector3(0,1.35,.03),3.9,.62,.02,Color("d99a2e"),"paint")
	part(board,Vector3(.1,.3,.03),3.3,.62,.02,Color("a9563c"),"paint")
	for x: float in [-3.6,2.9]:
		var q := pos(f,x,6.6,-.6)
		rod(q*Vector3(0,-.9,0),q*Vector3(0,2.6,0),.16,ZINC,"steel",9)
		rod(q*Vector3(0,2.6,0),q*Vector3(0,2.85,0),.21,ZINC.darkened(.3),"steel",9)

# The boiler house behind the garages is gone: the panorama (-1204,-210) of May
# 2025 looks across its place to the wood. The older overhead picture still has
# it. The pale stack stands on its base among low remains, their size is an
# estimate. Two thin red and white pipes belong to the small boiler further on.
func boiler(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var o := t.gy(-1146.,-301.)
	obstacle(o,2.,12)
	var sheds := [[-1127.,-286.,5.,5.,.6,5.2,"d5d0c4"],[-1123.,-268.,12.,7.,.6,3.,"b9b3a7"],[-1113.,-238.,17.,9.,.55,3.6,"cfcabd"],[-1096.,-252.,21.,13.,.55,4.4,"b5ada0"]]
	for q: Array in sheds:rect(frame_of(q,0.),q[2],q[3])
	if t.restoring:return
	for q: Array in sheds:
		var g := frame_of(q,0.)
		g.origin.y=ground(g.origin)
		part(g,Vector3(0,-1.5,0),q[2],float(q[5])+1.5,q[3],Color(q[6]),"brickw")
		if float(q[2])<6.:part(g,Vector3(0,q[5],0),float(q[2])+.3,.2,float(q[3])+.3,Color("6d6a64"),"slate")
		else:pitched(g,q[2],q[3],q[5],[Vector2(1,0),Vector2(0,float(q[3])*.2)],{"wall":q[6],"gable":q[6],"fabric":"brickw","verge":"6d6a64"},Color("4a3634"),.3)
	# White segments with grey joints, a base with a dark hatch, a grey collar.
	part(Transform3D(Basis(U,.5),o),Vector3(0,-1.,0),4.,6.2,4.,Color("cbc6b8"),"brickw")
	part(Transform3D(Basis(U,.5),o),Vector3(0,2.,2.),1.1,2.4,.1,Color("24282a"),"enamel")
	for k in 15:
		var y0 := 5.+k*3.2
		var r0 := lerpf(1.5,1.08,k/15.)
		var r1 := lerpf(1.5,1.08,(k+1)/15.)
		rod(o+U*y0,o+U*(y0+3.2),r0,Color("e6e4db").darkened(.05*(k%3)),"enamel",16,r1)
		rod(o+U*(y0+3.05),o+U*(y0+3.3),r1+.05,Color("8d8f8c"),"steel",16)
	rod(o+U*51.2,o+U*52.,1.5,Color("8d8f8c"),"steel",16)
	rod(o+U*52.,o+U*55.,1.05,Color("a9aaa5"),"steel",16)
	for s: float in [-.45,.45]:
		var p := t.gy(-1108.+s,-243.)
		for k in 9:rod(p+U*(k*2.),p+U*((k+1)*2.),.22,Color("b0402f") if k%2 else Color("d9cfc6"),"enamel",9)