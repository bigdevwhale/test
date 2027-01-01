extends "res://game/streets/agadullina.gd"
## Verkhnyaya, Rabochaya and Nagornaya: houses, yards and fences drawn with few
## faces. Data come from tools/upper_lanes.py, the houses ("lite" records) from
## the city plan. In every frame local Z faces the lane.
const STEEL_GREY := Color("a3aeb0")
const TIMBER := Color("5d5147")

func finish() -> void:
	var all: Dictionary = t.d.rows.get("northeast",{})
	var low: Dictionary = all.get("lower",{})
	if not low.is_empty():
		materials(1193)
		coat()
		common(low)
		hangar(low.hangar)
		substation(low.substation)
		for q: Array in low.legs:legs(q)
		for line: Array in low.rails:low_rail(line)
		sunlit(low.sunny)
		undergrowth(low.shoots)
		for q: Array in low.drives:strip(q)
		for q: Array in low.plates:plate(q)
		kiosk(low.kiosk)
		corner_garage(low.blocks)
		turquoise(low.turquoise)
		drive_arch(low.arch)
		for q: Array in low.pipes:gas_frame(q)
		for q: Array in low.props:propped(q)
		for q: Array in low.rubble:footing(q)
		rear_wall(low.rear)
		rose_shop(low.rose)
		plenty(low.plenty)
		heap(low.heap)
		ruin(low.ruin)
		bare_walls(low.box)
		brick_yard(low.brick)
		rank(low.weeds)
		for q: Array in low.get("logs",[]):log_shed(q)
		cabinet(low.cabinet)
		twin(low.twin)
		stop_frame(low.shelter)
		for q: Array in low.strut:propped(q)
		for q: Array in low.kerb:curb(q)
		for q: Array in low.yield_:give_way(q)
		for q: Array in low.disks:disks(q)
		grille(low.grille)
		for q: Array in low.bands:band(q)
		for q: Array in low.gas:gas_line(q)
		for q: Array in low.lockups:front_garage(q)
		for q: Array in low.pavilion:gazebo(q)
		for q: Array in low.gateway:gateway(q)
		for q: Array in low.stakes:stake(q)
		for q: Array in low.edging:low_rail(q)
	var s: Dictionary = all.get("upper",{})
	if s.is_empty():return
	materials(1021)
	common(s)
	crossarms(s.high)
	for i in s.posts.size():timber(s.posts[i],i)
	pillars(s.pillars)
	boarded(s.annex)
	pylon(s.pylon)
	well(s.well)
	transformer(s.transformer)
	braced(s.braced)
	for q: Array in s.cages:cage(q)
	red_yard(s.yard)
	for line: Array in s.blocks:footing(line)
	rig(s.rig)
	unfinished(s.shell)
	blue_gate(s.blue)
	undergrowth(s.shoots)
	sunlit(s.strips[0][0])

func common(s: Dictionary) -> void:
	for v: Dictionary in s.homes:
		var f := frame_of(v.rect,0.)
		v.y = ground(f*Vector3(0,0,float(v.rect[3])*.5+1.5))+.05
		house(v)
	for q: Array in s.fences:row(q)
	for g: Dictionary in s.gates:leaves(g)
	for g: Dictionary in s.garages:
		lockup(g)
		if g.has("rhomb"):rhombs(g)
	for i in s.barns.size():barn(s.barns[i],i)
	for line: Array in s.wires:power_line(line)
	uncut(s.grass)
	uncut(s.get("crown",[]),true)
	for q: Array in s.strips:strip(q)

# ------------------------------------------------------------------- faces

func face(mat: String, f: Transform3D, x: float, y: float, z: float, w: float, h: float, col: Color) -> void:
	if t.restoring:return
	var a := f*Vector3(x-w*.5,y,z)
	var b := f*Vector3(x+w*.5,y,z)
	var up := f.basis.y*h
	t.quad(mat,a,b,b+up,a+up,col,Rect2(0,0,w,h))

# Upright sides of a box and, if asked, its top.
func hull(f: Transform3D, p: Vector3, w: float, h: float, d: float, col: Color, mat: String, top := true) -> void:
	if t.restoring:return
	var g := f.translated_local(p)
	for i in 4:
		var e := g.rotated_local(U,i*PI*.5)
		face(mat,e,0,0,(w if i%2 else d)*.5,d if i%2 else w,h,col)
	if top:
		var x := w*.5
		var z := d*.5
		t.quad(mat,g*Vector3(-x,h,z),g*Vector3(x,h,z),g*Vector3(x,h,-z),g*Vector3(-x,h,-z),col,Rect2(0,0,w,d))

func light(f: Transform3D, w: float, h: float, trim: Color) -> void:
	face("paint",f,0,-.11,.022,w+.24,h+.22,trim)
	t.blocks.room(f.translated_local(B*.045),w,h)

# ------------------------------------------------------------------ houses

func house(v: Dictionary) -> void:
	var r: Array = v.rect
	var f := frame_of(r,float(v.y))
	var w: float = r[2]
	var d: float = r[3]
	var h: float = v.eaves
	var rise: float = v.rise
	dice.seed = int(absf(f.origin.x*7.)+absf(f.origin.z*13.))
	if v.has("slab"):
		slab(f,w,d)
		return
	rect(f,w,d)
	var wall := Color(v.wall)
	var top := Color(v.top)
	var trim := Color(v.trim)
	var verge := Color(v.verge)
	var base: float = v.socle[0]
	hull(f,Vector3(0,-2.1,0),w+.1,2.1+base,d+.1,Color(v.socle[1]),"stone")
	hull(f,Vector3(0,base,0),w,h-base,d,wall,v.fabric,false)
	var spec := {"wall":v.wall,"gable":v.get("gable",v.wall),"fabric":v.fabric,"verge":v.verge}
	match "none" if v.has("service") else String(v.roof):
		"none":pass
		"hip":hipped(f,w,d,h,rise,top,verge,float(v.get("over",.5)))
		"gableend":pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,rise)],spec,top,.42)
		"mansard":pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(.6,rise*.66),Vector2(0,rise)],spec,top,.42)
		_:pitched(f,w,d,h,[Vector2(1,0),Vector2(0,rise)],spec,top,.42)
	if v.has("vivid"):coat()
	if v.has("vivid") and not t.restoring:fresh_roof(f,w,d,h,rise,v.roof,top)
	if v.has("service"):
		service(f,w,d,h,rise,Color(v.top))
		return
	for q: Array in v.win:light(pos(side_of(f,w,d,q[0]),q[1],q[2],0),q[3],q[4],trim)
	if v.has("slant") and not t.restoring:
		var e0 := side_of(f,w,d,0)
		for s: int in [-1,1]:
			for k in 2:
				var x := s*w*.27
				var grow := .16 if k==0 else 0.
				var y := h+.3-grow*.6
				var z := .05+.02*k
				var a := e0*Vector3(x+s*(.75+grow),y,z)
				var b := e0*Vector3(x-s*(.75+grow),y,z)
				var c := e0*Vector3(x-s*(.75+grow),y+1.05+grow*2.,z)
				var g := e0*Vector3(x+s*(.75+grow),y+.12+grow,z)
				if s>0:t.quad("paint" if k==0 else "enamel",b,a,g,c,trim if k==0 else GLASS,Rect2(0,0,1.5,1.))
				else:t.quad("paint" if k==0 else "enamel",a,b,c,g,trim if k==0 else GLASS,Rect2(0,0,1.5,1.))
	if v.has("corners"):
		for i: int in [-1,1]:
			for k: int in [-1,1]:hull(f,Vector3(i*(w*.5-.09),base,k*(d*.5-.09)),.24,h-base,.24,trim,"planks",false)
	if v.has("gablet") and not t.restoring:gablet(pos(side_of(f,w,d,1),2.6,h+.15,0),top)
	if v.has("cross") and not t.restoring:gablet(pos(side_of(f,w,d,0),0,h+.15,0),top)
	if v.has("garage"):
		face("paint",pos(f,0,0,d*.5),0,.1,.03,3.,2.35,Color("46474a"))
		return
	if v.has("flue"):
		var q: Array = v.flue
		hull(f,Vector3(q[0],h+rise*.45,q[1]),.6,rise*.55+.85,.5,Color(q[2]),"brickw")
		hull(f,Vector3(q[0],h+rise+.85,q[1]),.74,.08,.64,Color(q[2]).darkened(.35),"enamel")
	if v.has("plain"):
		face("paint",pos(side_of(f,w,d,v.door[0]),v.door[1],0,0),0,base,.03,1.,2.05,Color(v.door[2]))
		return
	# Side door with a step and a small roof on two posts.
	var e := pos(side_of(f,w,d,v.door[0]),v.door[1],0,0)
	face("paint",e,0,base-.05,.03,1.16,2.2,FRAME)
	face("paint",e,0,base-.03,.05,.98,2.08,Color(v.door[2]))
	hull(e,Vector3(0,-1.1,.62),1.7,1.05+base,1.2,AGED,"stone")
	t.add_deck(pos(e,0,0,.62),1.7,1.2,f.origin.y+base-.05)
	if t.restoring:return
	var y := base+2.35
	for s: int in [0,1]:
		var low := U*.07*s
		var a := e*Vector3(-1.,y,1.35)-low
		var b := e*Vector3(1.,y,1.35)-low
		var c := e*Vector3(1.,y+.42,.02)-low
		var g := e*Vector3(-1.,y+.42,.02)-low
		if s==0:t.quad("steel_wall",a,b,c,g,top.lerp(Color("7d8488"),.5),Rect2(0,0,2.,1.4))
		else:t.quad("paint",b,a,g,c,verge.darkened(.15),Rect2(0,0,2.,1.4))
	for s: int in [-1,1]:hull(e,Vector3(s*.9,base-.05,1.22),.07,y-base,.07,verge,"enamel",false)

# Outbuilding of boards, blocks or sheets under a lean roof, or a greenhouse.
func barn(q: Array, number: int) -> void:
	if q[6]=="glass":
		tunnel(q.slice(0,5))
		return
	var f := frame_of(q,0.)
	f.origin.y = ground(f.origin)+.05
	var w: float = q[2]
	var d: float = q[3]
	rect(f,w,d)
	if t.restoring:return
	var kind := (number*7+3)%5
	var h := 1.95+.1*((number*3)%5)+(.15 if w*d>45. else 0.)
	var wall: Color = [Color("7d6a55"),Color("a39e91"),Color("878b8a"),Color("8f604b"),Color("6b6258")][kind]
	var skin: String = ["planks","brickw","steel_wall","brickw","planks"][kind]
	hull(f,Vector3(0,-1.2,0),w,1.2+h,d,wall,skin,false)
	if minf(w,d)>5.:
		var along := w>=d
		pitched(f if along else pos(f,0,0,0,PI*.5),maxf(w,d),minf(w,d),h,[Vector2(1,0),Vector2(0,minf(w,d)*.16)],{"wall":wall.to_html(false),"gable":wall.to_html(false),"fabric":skin,"verge":"7a766e"},Color(q[5]),.25)
	else:
		part(pos(f,0,h+.06,0).rotated_local(R,.05*(1 if number%2 else -1)),Vector3.ZERO,w+.35,.09,d+.4,Color(q[5]),"steel_wall")
	for s: int in [-1,1]:
		var g := pos(f,0,0,s*d*.5,0. if s>0 else PI)
		face("planks",g,w*(.18 if s>0 else -.2),.05,.03,.95,1.8,wall.darkened(.32))
		if w>3.4:
			face("paint",g,-w*.24*s,1.08,.025,.8,.64,FRAME)
			face("enamel",g,-w*.24*s,1.14,.04,.66,.52,GLASS)

# ------------------------------------------------------------------ fences

func row(q: Array) -> void:
	var kind: String = q[0]
	var h: float = q[1]
	var col := Color(q[2])
	var post := Color(q[3])
	var line: Array = q[4]
	for i in range(0,line.size()-3,2):
		var a := Vector2(line[i],line[i+1])
		var b := Vector2(line[i+2],line[i+3])
		t.rail(a,b)
		if t.restoring:continue
		var p := frontage(a.x,a.y)
		var end := frontage(b.x,b.y)
		var axis := Basis(U,-(b-a).angle())
		if i==0:hull(Transform3D(axis,p),Vector3(0,-.4,0),.08,h+.5,.08,post,"enamel")
		hull(Transform3D(axis,end),Vector3(0,-.4,0),.08,h+.5,.08,post,"enamel")
		var points := panel_line_(p,end,.055 if kind=="picket" else .13)
		var sheet := col if kind in ["picket","wire"] else col.lerp(col.lightened(.1),dice.randf())
		for j in range(1,points.size()):
			slat_span(points[j-1],points[j],kind,col,sheet,h,i)

func slat_span(p: Vector3, e: Vector3, kind: String, col: Color, sheet: Color, h: float, i: int) -> void:
	var long_ := p.distance_to(e)
	var axis := p.direction_to(e)
	var f := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(p+e)*.5)
	if kind=="picket":
		for y: float in [.28,h-.3]:
			face("planks",f,0,y,.012,long_,.07,col.darkened(.15))
			face("planks",f.rotated_local(U,PI),0,y,.035,long_,.07,col.darkened(.15))
		var n := maxi(3,roundi(long_/.17))
		for j in n:
			var tone := col.lerp(col.lightened(.16),dice.randf())
			var x := long_*((j+.5)/n-.5)
			var up := h-.05+.035*sin(j*4.3+i)
			face("planks",f,x,.04,.03,.095,up,tone)
			face("planks",f.rotated_local(U,PI),-x,.04,-.02,.095,up,tone)
	elif kind=="wire":
		for y: float in [.12,.42,.72,h]:part(f,Vector3(0,y,0),long_,.018,.018,col,"enamel")
		for j in maxi(2,roundi(long_/.42)):part(f,Vector3(long_*((j+.5)/maxf(2.,roundf(long_/.42))-.5),.12,0),.012,h-.12,.012,col,"enamel")
	else:
		hull(f,Vector3(0,.07,0),long_,h-.07,.045,sheet,"steel_wall")
		for y: float in [.34,h-.24]:face("enamel",f.rotated_local(U,PI),0,y,.045,long_,.05,col.darkened(.22))
		hull(f,Vector3(0,-.35,0),long_,.435,.12,Color("77736b"),"stone")

func leaves(g: Dictionary) -> void:
	var w: float = g.w
	var h: float = g.h
	var f := Transform3D(Basis(U,-float(g.a)),Vector3(g.x,0,g.z))
	var l := f*Vector3(-w*.5,0,0)
	var r := f*Vector3(w*.5,0,0)
	t.rail(Town.v2(l),Town.v2(r))
	if t.restoring:return
	var seats := gate_seat(l,r)
	gate_sill(f,seats,w)
	var col := Color(g.c)
	for p: Vector3 in [seats[0],seats[2]]:
		hull(Transform3D(f.basis,p),Vector3(0,-.4,0),.13,h+.55,.13,Color(g.post),"enamel")
	for s: int in [-1,1]:
		var half := (w-.14)*.5
		var leaf := gate_plane(f,seats,s,w).translated_local(Vector3(s*half*.5,.06,0))
		var lw := half-.014
		hull(leaf,Vector3.ZERO,lw,h-.1,.045,col,"steel_wall")
		for side: float in [0.,PI]:
			var e := leaf.rotated_local(U,side)
			for y: float in [.02,h-.18]:face("enamel",e,0,y,.03,lw,.06,col.darkened(.2))
		face("enamel",leaf,-s*(lw*.5-.09),.9,.04,.05,.2,ZINC)

# ------------------------------------------------------------ the crossings

# Weathered wooden post, every second one with a strut.
func timber(q: Array, number: int) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,.58),p)
	obstacle(p,.15,8)
	if t.restoring:return
	var grey := Color("8f8474")
	rod(p-U*.6,p+U*8.4,.12,grey,"planks",8,.085)
	for y: float in [7.5,8.05]:part(f,Vector3(0,y,0),1.5,.09,.09,Color("6d6355"),"planks")
	for x: float in [-.62,-.24,.24,.62]:rod(f*Vector3(x,8.12,0),f*Vector3(x,8.32,0),.04,Color("dcded9"),"enamel",6)
	if number%2==1:
		var foot := f*Vector3(2.3,0,.3)
		foot.y = ground(foot)
		rod(foot-U*.4,p+U*6.1,.09,grey.darkened(.1),"planks",7,.07)

# Slim posts of the lanes, wooden and concrete ones in turn.
func power_line(points: Array) -> void:
	var tops: Array[Transform3D] = []
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		var a: Array = points[maxi(i-1,0)]
		var b: Array = points[mini(i+1,points.size()-1)]
		var along := Vector3(b[0]-a[0],0,b[1]-a[1]).normalized()
		var f := Transform3D(Basis(along.cross(U).normalized(),U,-along),p)
		obstacle(p,.15,8)
		tops.append(f)
		if t.restoring:continue
		if i%3==1:rod(p-U*.6,p+U*8.9,.135,Color("aaa598"),"stone",8,.085)
		else:rod(p-U*.6,p+U*8.9,.12,Color("8a7e6e").darkened(.1*(i%2)),"planks",8,.08)
		part(f,Vector3(0,8.45,.1),1.7,.08,.08,Color("6d665c"),"enamel")
		for x: float in [-.78,-.27,.27,.78]:rod(f*Vector3(x,8.53,.1),f*Vector3(x,8.7,.1),.035,Color("d8dad6"),"enamel",6)
	if t.restoring:return
	for i in tops.size()-1:
		for x: float in [-.78,-.27,.27,.78]:
			var a := tops[i]*Vector3(x,8.68,.1)
			var b := tops[i+1]*Vector3(x,8.68,.1)
			var last := a
			for k in range(1,6):
				var q := a.lerp(b,k/5.)-U*(4.*.62*(k/5.)*(1.-k/5.))
				rod(last,q,.011,Color("2b2c2e"),"enamel",3,-1.,false)
				last = q

# White brick pillars under low caps.
func pillars(rows: Array) -> void:
	for q: Array in rows:
		var p: Vector3 = t.gy(q[0],q[1])
		obstacle(p,.24,4)
		if t.restoring:continue
		var f := Transform3D(Basis(U,-.5823),p)
		hull(f,Vector3(0,-.4,0),.4,1.86,.4,Color("e3e2dc"),"brickw",false)
		part(f,Vector3(0,1.46,0),.5,.08,.5,Color("cfcec7"),"stone")

# Boarded lean-to against the wall of a log house: centre, turn, place, size.
func boarded(q: Array) -> void:
	var f := pos(Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1])),q[3],0,q[4])
	f.origin.y = ground(f.origin)+.05
	var w: float = q[5]
	var d: float = q[6]
	var h: float = q[7]
	rect(f,w,d)
	if t.restoring:return
	var grey := Color("7d7466")
	hull(f,Vector3(0,-.8,0),w,h+.8,d,grey,"planks",false)
	var a := w*.5+.25
	var b := d*.5+.25
	for s: int in [0,1]:
		var y := U*(-.06*s)
		var k := [f*Vector3(-a,h-.1,b)+y,f*Vector3(a,h+.55,b)+y,f*Vector3(a,h+.55,-b)+y,f*Vector3(-a,h-.1,-b)+y]
		if s==0:t.quad("steel_wall",k[0],k[1],k[2],k[3],Color("8b8578"),Rect2(0,0,3.,3.5))
		else:t.quad("planks",k[1],k[0],k[3],k[2],grey.darkened(.3),Rect2(0,0,3.,3.5))
	for z: float in [-d*.5,d*.5]:
		var g := pos(f,0,0,z,0. if z>0 else PI)
		face("planks",g,0,h-.05,.0,w,.34,grey.darkened(.08))
	var e := pos(f,0,0,d*.5)
	face("planks",e,-.55,0,.03,.95,1.85,Color("5d5548"))
	face("enamel",e,.72,0,.05,.8,1.35,Color("dcdcd6"))

# ---------------------------------------------------------------- surfaces

# A drape of worn asphalt or sand over the lane: points, width, kind.
func strip(q: Array) -> void:
	if q[2]=="metal":
		gravel(q)
		return
	if not t.mats.has("lane_worn"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/sh/lane_worn.gdshader")
		m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
		t.mats.lane_worn = m
	if t.restoring:return
	var points: Array = q[0]
	var width: float = q[1]
	var sandy := 1. if q[2] in ["sand","ruts","yard"] else (0. if q[2]=="tar" else .08)
	var old := 0. if q[2]=="tar" else (.5 if q[2]=="ruts" else (.25 if q[2]=="yard" else 1.))
	var before: Array[Vector3] = []
	var across: Array[float] = [-1.,-.72,-.25,.25,.72,1.]
	for i in points.size():
		var a: Array = points[maxi(i-1,0)]
		var b: Array = points[mini(i+1,points.size()-1)]
		var side := Vector2(b[0]-a[0],b[1]-a[1]).normalized().orthogonal()
		var half := width*.5*(1.+.05*sin(i*.7)+.04*sin(i*1.9))
		var row_: Array[Vector3] = []
		for k: float in across:
			var p: Vector2 = Vector2(points[i][0],points[i][1])+side*k*half
			row_.append(t.gy(p.x,p.y)+U*(.035 if absf(k)<.9 else -.02))
		# Ends of the strip fade into the ground map.
		var fade := minf(1.,minf(i,points.size()-1-i)/3.)
		var last := minf(1.,minf(i-1,points.size()-i)/3.)
		if i>0:
			for k in across.size()-1:
				t.quad("lane_worn",before[k+1],before[k],row_[k],row_[k+1],Color.WHITE,Rect2(0,0,1,1))
				var batch_: Town.Batch = t.parts["lane_worn|%d|%d"%[floori(before[k+1].x/Town.TILE),floori(before[k+1].z/Town.TILE)]]
				var n := batch_.c.size()
				var l := 0. if k==0 else 1.
				var r := 0. if k==across.size()-2 else 1.
				var bl := across[k]*.5+.5
				var br := across[k+1]*.5+.5
				batch_.c[n-4] = Color(r*last,sandy,br,old)
				batch_.c[n-3] = Color(l*last,sandy,bl,old)
				batch_.c[n-2] = Color(l*fade,sandy,bl,old)
				batch_.c[n-1] = Color(r*fade,sandy,br,old)
		before = row_

# Crushed stone of the earth lanes: points, width, kind, steps over which both
# ends run out.
func gravel(q: Array) -> void:
	if not t.mats.has("lane_crushed"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/sh/lane_crushed.gdshader")
		m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
		t.mats.lane_crushed = m
	if t.restoring:return
	var points: Array = q[0]
	var width: float = q[1]
	var ends: Array = q[3] if q.size()>3 else [6.,6.]
	var before: Array[Vector3] = []
	var across: Array[float] = [-1.,-.72,-.25,.25,.72,1.]
	var last := 0.
	for i in points.size():
		var a: Array = points[maxi(i-1,0)]
		var b: Array = points[mini(i+1,points.size()-1)]
		var side := Vector2(b[0]-a[0],b[1]-a[1]).normalized().orthogonal()
		var row_: Array[Vector3] = []
		for k: float in across:
			var p := Vector2(points[i][0],points[i][1])+side*k*width*.5
			row_.append(t.gy(p.x,p.y)+U*(.035 if absf(k)<.9 else .012))
		var fade := minf(1.,minf(i/float(ends[0]),(points.size()-1-i)/float(ends[1])))
		if i>0:
			for k in across.size()-1:
				t.quad("lane_crushed",before[k+1],before[k],row_[k],row_[k+1],Color("cfa97d"),Rect2(0,0,1,1))
				var batch_: Town.Batch = t.parts["lane_crushed|%d|%d"%[floori(before[k+1].x/Town.TILE),floori(before[k+1].z/Town.TILE)]]
				var n := batch_.u.size()
				var l := 0. if k==0 else 1.
				var r := 0. if k==across.size()-2 else 1.
				var xl := across[k]*width*.5
				var xr := across[k+1]*width*.5
				batch_.u[n-4] = Vector2(r*last,xr)
				batch_.u[n-3] = Vector2(l*last,xl)
				batch_.u[n-2] = Vector2(l*fade,xl)
				batch_.u[n-1] = Vector2(r*fade,xr)
		before = row_
		last = fade

# Log shed with a rusty door under grey sheet (ks_s1035a): x, z, width, depth, turn.
func log_shed(q: Array) -> void:
	var f := frame_of([q[0],q[1],q[2],q[3],q[4]],0.)
	var w: float = q[2]
	var d: float = q[3]
	var foot := 1e9
	for s: float in [-.5,.5]:foot = minf(foot,ground(f*Vector3(w*s,0,d*.5+.3)))
	f.origin.y = foot+.06
	rect(f,w,d)
	if t.restoring:return
	dice.seed = 1035
	var wood := Color("c9ae84")
	hull(f,Vector3(0,-1.2,0),w-.2,1.45,d-.2,Color("8b857a"),"stone")
	hull(f,Vector3(0,.2,0),w-.24,2.2,d-.24,Color("6a5236"),"planks",false)
	pitched(f,w,d,2.35,[Vector2(1,0),Vector2(0,2.1)],{"wall":"8d7552","gable":"8d7552","fabric":"planks","verge":"9aa5a2"},Color("a6b2ae"),.45)
	var door := w*.29
	for i in 10:
		var y := .13+i*.232
		var tone := wood.lerp(Color("e0cda6"),dice.randf()) if i<6 else wood.darkened(.22+.1*dice.randf())
		for s: int in [-1,1]:
			var left := -w*.5+door if s>0 else -w*.5
			rod(f*Vector3(left,y,s*(d*.5-.06)),f*Vector3(w*.5+.18,y,s*(d*.5-.06)),.112,tone,"planks",7)
			if i<8:rod(f*Vector3(s*(w*.5-.06),y+.1,-d*.5-.18),f*Vector3(s*(w*.5-.06),y+.1,d*.5+.18),.112,tone.darkened(.08),"planks",7)
		if i<8:rod(f*Vector3(-w*.5+door,y+.1,d*.5-.5),f*Vector3(-w*.5+door,y+.1,d*.5+.18),.112,Color("b98032"),"planks",7)
	face("planks",f,-w*.5+door*.5,.12,d*.5-.0,door,2.23,Color("8a4422"))
	face("planks",f,-w*.5+door*.5,.12,d*.5+.02,door,.75,Color("8d7f6d"))

# Rank weeds beside the trail (atmos_s1150_1): loose stems of dry and green
# grass, x, z, reach, height.
func rank(rows: Array) -> void:
	if rows.is_empty():return
	if not t.mats.has("ks_verge"):
		var blade := ShaderMaterial.new()
		blade.shader = load("res://game/sh/verge.gdshader")
		t.mats.ks_verge = blade
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = t.shape(stems)
	var spots: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1150
	for q: Array in rows:
		for i in 8:
			var a := i*2.399963+rng.randf()
			var d := float(q[2])*sqrt((i+.4)/8.)
			var p: Vector3 = t.gy(float(q[0])+cos(a)*d,float(q[1])+sin(a)*d)
			var s := rng.randf_range(.85,1.15)
			spots.append(Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3(s,float(q[3])*rng.randf_range(.75,1.1),s)),p))
	many.instance_count = spots.size()
	for i in spots.size():many.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.name = "rank_weeds"
	node.multimesh = many
	node.visibility_range_end = 74.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(node)

func stems() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11501
	for i in 34:
		var f := Transform3D(Basis(U,i*2.399963),Vector3.ZERO)
		var h := rng.randf_range(.5,1.15)
		var root := f*Vector3(0,-.05,rng.randf_range(.02,.42))
		var lean := f.basis.z*rng.randf_range(.03,.24)
		var side := f.basis.x*rng.randf_range(.004,.008)
		var dry := i%9==0
		var tint := Color("868a56").lerp(Color("a3a070"),rng.randf()) if dry else Color("5f8436").lerp(Color("97ad58"),rng.randf())
		var middle := root+lean*.35+U*h*.6
		var tip := root+lean+U*h
		t.quad("ks_verge",root-side,root+side,middle+side*.8,middle-side*.8,tint,Rect2(0,0,1,1))
		t.quad("ks_verge",middle-side*.8,middle+side*.8,tip+side*.2,tip-side*.2,tint,Rect2(0,0,1,1))
		if dry:
			# Loose head of the stem.
			for k in 3:
				var o := f.basis.rotated(U,k*2.1).x*.03
				t.quad("ks_verge",tip-U*.13,tip-U*.06+o,tip+U*.05,tip-U*.06-o*.4,tint.lightened(.12),Rect2(0,0,1,1))
			continue
		# Two narrow leaves on the green ones.
		for k: int in [-1,1]:
			var at := root+lean*.2+U*h*(.42+.1*k)
			var out := f.basis.x*k*rng.randf_range(.14,.26)+f.basis.z*rng.randf_range(-.06,.08)
			t.quad("ks_verge",at-U*.02,at+U*.02,at+out*.6+U*.09,at+out+U*.03,tint.darkened(.06),Rect2(0,0,1,1))

# Pale substation with three pairs of doors, the insulators stand in an open
# frame on the roof (av_s1075p2): x, z, turn.
func cabinet(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	rect(f,4.6,2.4)
	if t.restoring:return
	var pale := Color("c4c8c4")
	part(f,Vector3(0,-.6,0),4.7,.9,2.5,AGED,"stone")
	hull(f,Vector3(0,.3,0),4.5,2.3,2.3,pale,"enamel")
	part(f,Vector3(0,2.6,0),4.7,.1,2.5,pale.darkened(.3),"enamel")
	for i: int in [0,2]:
		var g := pos(f,0,0,0,i*PI*.5)
		for k in 6:face("steel_wall",g,(k-2.5)*.73,.42,1.165,.68,2.05,pale.lightened(.1))
	var ink := Color("3a3836")
	for x: float in [-2.1,-.7,.7,2.1]:
		for z: float in [-1.,1.]:rod(f*Vector3(x,2.65,z),f*Vector3(x,3.75,z),.035,ink,"enamel",5)
	for z: float in [-1.,1.]:rod(f*Vector3(-2.1,3.75,z),f*Vector3(2.1,3.75,z),.035,ink,"enamel",5)
	for x: float in [-1.4,-.5,.5,1.4]:
		rod(f*Vector3(x,2.65,.2),f*Vector3(x,3.35,.2),.07,Color("5a4038"),"enamel",6)
		rod(f*Vector3(x,3.35,.2),f*Vector3(x*.4-1.6,8.,3.6),.012,Color("2c2c2c"),"enamel",3)

# Two concrete posts tied by crossbars at the corner of Kolkhoznaya with a
# short dark one between them (ks_res10470): x, z, turn.
func twin(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var feet: Array[Vector3] = []
	for x: float in [-.6,.6]:
		var p := f*Vector3(x,0,0)
		p.y = ground(p)
		obstacle(p,.16,8)
		feet.append(p)
	if t.restoring:return
	var grey := Color("a9a59a")
	var top := f.origin.y+8.8
	for p: Vector3 in feet:rod(p-U*.5,Vector3(p.x,top,p.z),.14,grey,"stone",8,.1)
	for y: float in [6.9,7.6]:rod(f*Vector3(-.75,y,0),f*Vector3(.75,y,0),.05,ZINC.darkened(.3),"enamel",6)
	part(f,Vector3(0,8.45,0),1.9,.1,.1,ZINC,"enamel")
	for x: float in [-.85,0.,.85]:rod(f*Vector3(x,8.5,0),f*Vector3(x,8.72,0),.04,Color("dcded9"),"enamel",6)
	rod(f*Vector3(.1,-.4,.25),f*Vector3(.1,5.6,.25),.09,Color("4a443c"),"stone",7,.07)

# Kerb along the points of a line.
func curb(points: Array) -> void:
	if t.restoring:return
	var last := Vector3.ZERO
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		if i>0:
			var way := p-last
			var n := maxi(1,ceili(way.length()/1.))
			for k in n:
				var a := last+way*(float(k)/n)
				var b := last+way*(float(k+1)/n)
				a.y = ground(a);b.y = ground(b)
				var mid := (a+b)*.5
				part(Transform3D(Basis(U,-atan2(b.z-a.z,b.x-a.x)),mid),Vector3(0,-.2,0),a.distance_to(b)+.01,.34,.15,Color("a8a49a").darkened(.05*float(k%3)),"stone")
		last = p

# Blue bus stop frame with a box beside the crossing, and the pedestrian sign
# (atmos_jx1_1050): x, z, turn.
func stop_frame(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	f.origin.y = ground(f.origin)
	rect(f,1.6,1.1)
	if t.restoring:return
	var blue := Color("3f6fae")
	for x: float in [-.75,.75]:
		for z: float in [-.5,.5]:rod(f*Vector3(x,-.3,z),f*Vector3(x,2.3,z),.035,blue,"enamel",6)
	for y: float in [.9,2.28]:
		for z: float in [-.5,.5]:rod(f*Vector3(-.75,y,z),f*Vector3(.75,y,z),.03,blue,"enamel",5)
		for x: float in [-.75,.75]:rod(f*Vector3(x,y,-.5),f*Vector3(x,y,.5),.03,blue,"enamel",5)
	part(f,Vector3(0,.95,0),1.3,.85,.8,Color("c3c7c4"),"enamel")
	part(f,Vector3(0,2.3,0),1.7,.05,1.2,blue.darkened(.15),"enamel")
	plate([q[0]+1.9,q[1]+1.2,q[2],"walk"])

# Triangular give-way sign: x, z, turn.
func give_way(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	obstacle(p,.06,6)
	if t.restoring:return
	var f := Transform3D(Basis(U,-float(q[2])),p)
	rod(p-U*.3,p+U*2.9,.035,ZINC,"enamel",7)
	for k in 2:
		var w := .45 if k==0 else .29
		var y := 2.52 if k==0 else 2.55
		var z := .05+.01*k
		var a := f*Vector3(0,y-w*.95,z)
		var b := f*Vector3(w,y+w*.62,z)
		var c := f*Vector3(-w,y+w*.62,z)
		t.quad("paint",a,b,c,c,Color("c22a26") if k==0 else Color("f0f0ec"),Rect2(0,0,.5,.5))

# Fence welded of plough disks, turquoise posts and rails (atmos_s1180).
func disks(points: Array) -> void:
	var tone := Color("36a79a")
	var steel := Color("5a5750")
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		if i>0:
			var o: Vector3 = t.gy(points[i-1][0],points[i-1][1])
			t.rail(Town.v2(o),Town.v2(p))
			if not t.restoring:
				var way := (p-o)
				for y: float in [.16,1.28]:rod(o+U*y,p+U*y,.03,tone,"enamel",5)
				var u := Vector3(way.x,0,way.z).normalized()
				for k in 6:
					for row_ in 3:
						var c := o+way*((k+.5)/6.)+U*(.36+.36*row_)
						# A ring of eight flat pieces round an open hub.
						for j in 8:
							var a0 := TAU*j/8.
							var a1 := TAU*(j+1)/8.
							var d0 := u*cos(a0)+U*sin(a0)
							var d1 := u*cos(a1)+U*sin(a1)
							for s: int in [-1,1]:
								var e := u.cross(U)*(.012*s)
								var w := c+e
								if s>0:t.quad("enamel",w+d0*.06,w+d0*.17,w+d1*.17,w+d1*.06,steel,Rect2(0,0,.2,.2))
								else:t.quad("enamel",w+d1*.06,w+d1*.17,w+d0*.17,w+d0*.06,steel,Rect2(0,0,.2,.2))
		if not t.restoring:rod(p-U*.4,p+U*1.32,.05,tone,"enamel",6)

# White upper half of a two-coloured sheet fence (ks_res10471): both ends.
func band(q: Array) -> void:
	if t.restoring:return
	var a: Vector3 = t.gy(q[0],q[1])
	var b: Vector3 = t.gy(q[2],q[3])
	var axis := a.direction_to(b)
	hull(Transform3D(Basis(axis,U,axis.cross(U).normalized()),(a+b)*.5),Vector3(0,.95,0),a.distance_to(b)-.1,.8,.075,Color("e9e9e4"),"steel_wall")

# Black wrought gate: both ends.
func grille(q: Array) -> void:
	var a: Vector3 = t.gy(q[0],q[1])
	var b: Vector3 = t.gy(q[2],q[3])
	t.rail(Town.v2(a),Town.v2(b))
	if t.restoring:return
	var ink := Color("1e1e20")
	for p: Vector3 in [a,b]:rod(p-U*.4,p+U*1.95,.05,ink,"enamel",6)
	for y: float in [.15,1.05,1.75]:rod(a+U*y,b+U*y,.02,ink,"enamel",4)
	for i in 24:
		var p := a.lerp(b,(i+.5)/24.)
		rod(p+U*.15,p+U*(1.75+.2*sin(PI*(i+.5)/24.)),.01,ink,"enamel",4)

# Raised gas pipe along the street: points, height, colour.
func gas_line(q: Array) -> void:
	var points: Array = q[0]
	var col := Color(q[2])
	var last := Vector3.ZERO
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		obstacle(p,.07,6)
		if t.restoring:continue
		var top := p+U*float(q[1])
		rod(p-U*.4,top,.045,Color("4a443c"),"enamel",6)
		if i>0:rod(last,top,.055,col,"enamel",6)
		last = top

# Low shoots that close the foot of the thickets along Nagornaya.
func undergrowth(rows: Array, tint := Color(1.35,1.24,.3), fine := 1.) -> void:
	if rows.is_empty() or t.hedge==null:return
	var mesh: ArrayMesh = t.hedge.sprays[0].duplicate()
	var m: ShaderMaterial = mesh.surface_get_material(0).duplicate()
	m.set_shader_parameter("tint",tint)
	mesh.surface_set_material(0,m)
	var shoots := []
	for q: Array in rows:
		var p: Vector3 = t.gy(q[0],q[1])
		var tiers := maxi(2,roundi(float(q[3])/.8))
		for i in tiers:
			var k := float(i)/tiers
			var reach := float(q[2])*sqrt(maxf(.08,1.-pow(k,2.4)))
			var n := maxi(3,roundi(reach*4.))
			for j in n:
				var a := (j+dice.randf_range(-.35,.35))*TAU/n+i*1.1
				var at := p+Vector3(cos(a),0,sin(a))*(reach*dice.randf_range(.6,1.1))
				at.y = (t.gy(at.x,at.z).y if i==0 else p.y+k*float(q[3])+dice.randf_range(-.25,.25))-.08
				var s := dice.randf_range(1.05,1.5)*fine
				shoots.append(Transform3D(Basis(U,dice.randf()*TAU).scaled(Vector3(s,s/fine,s)),at))
	t.many(mesh,shoots,[],150.)

# Young maples and willows beside Nagornaya: the sun stands behind their leaves,
# the crowns are lighter and yellower than the same trees elsewhere.
func sunlit(points: Array) -> void:
	var owner_: Node = t.get_parent()
	if owner_==null or not "flora" in owner_:return
	var flora: Flora = owner_.flora
	var done := {}
	for i in range(0,points.size(),4):
		var p := Vector2(points[i][0],points[i][1])
		var home := Vector2i(floori(p.x/Flora.CELL),floori(p.y/Flora.CELL))
		# The third number warms the crowns of the grove at the crossing.
		var more: float = points[i][2] if points[i].size()>2 else 0.
		var reach := ceili(17./Flora.CELL)
		for x in range(-reach,reach+1):
			for z in range(-reach,reach+1):
				var c := home+Vector2i(x,z)
				if done.has(c) or not flora.cells.has(c):continue
				done[c] = true
				for slot: int in flora.cells[c]:
					if not slot/Flora.VARS in [4,8,9]:continue
					var rows: PackedFloat32Array = flora.cells[c][slot]
					for k in range(0,rows.size(),16):
						rows[k+12] = 1.7+more+.7*fposmod(rows[k+3]*.37+rows[k+11]*.73,1.)
					flora.cells[c][slot] = rows

# Rusty posts with three crossarms, wires along Vysokovoltnaya.
func crossarms(rows: Array) -> void:
	var tops: Array[Transform3D] = []
	for q: Array in rows:
		var p: Vector3 = t.gy(q[0],q[1])
		var f := Transform3D(Basis(U,-atan2(.8352,-.5499)),p)
		obstacle(p,.17,8)
		tops.append(f)
		if t.restoring:continue
		rod(p-U*.6,p+U*11.6,.13,Color("4d423b"),"enamel",8,.09)
		for y: float in [8.7,9.9,11.1]:
			part(f,Vector3(0,y,0),2.5,.1,.1,Color("4d423b"),"enamel")
			for x: float in [-1.15,1.15]:rod(f*Vector3(x,y+.1,0),f*Vector3(x,y+.32,0),.05,Color("d6d8d3"),"enamel",6)
	if t.restoring:return
	for i in tops.size()-1:
		for y: float in [9.02,10.22,11.42]:
			for x: float in [-1.15,1.15]:
				var a := tops[i]*Vector3(x,y,0)
				var b := tops[i+1]*Vector3(x,y,0)
				var last := a
				for k in range(1,7):
					var q := a.lerp(b,k/6.)-U*(4.*.8*(k/6.)*(1.-k/6.))
					rod(last,q,.013,Color("2b2c2e"),"enamel",3,-1.,false)
					last = q

# Two riveted legs leaning together over the lawn.
func pylon(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])-PI*.5),t.gy(q[0],q[1]))
	var dark := Color("3a302b")
	var at := func(s: int, y: float) -> Vector3:return f*Vector3(s*lerpf(2.05,.35,y/13.4),y,0)
	for s: int in [-1,1]:
		var foot: Vector3 = at.call(s,0.)
		foot.y = ground(foot)
		obstacle(foot,.25,8)
		if t.restoring:continue
		for z: float in [-.17,.17]:rod(at.call(s,-.6)+f.basis.z*z,at.call(s,13.4)+f.basis.z*z,.075,dark,"enamel",5)
		for i in 9:rod(at.call(s,1.4*i)+f.basis.z*(.17 if i%2 else -.17),at.call(s,1.4*(i+1))+f.basis.z*(-.17 if i%2 else .17),.03,dark,"enamel",4)
	if t.restoring:return
	for y: float in [3.1,3.4,6.6,6.9,9.6,12.9]:rod(at.call(-1,y),at.call(1,y),.07,dark,"enamel",5)
	part(f,Vector3(0,13.2,0),4.6,.14,.14,dark,"enamel")
	for x: float in [-2.1,0.,2.1]:rod(f*Vector3(x,12.5,0),f*Vector3(x,13.2,0),.07,Color("7b4a38"),"enamel",7)

# Concrete ring of a hydrant or well behind blue rails.
func well(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	obstacle(f.origin,1.05,12)
	rail_box(f,3.4,2.8,1.15,Color("2f5f9e"),[.55,1.1])
	if t.restoring:return
	rod(f.origin-U*.4,f.origin+U*.72,1.02,Color("aea596"),"stone",18)
	rod(f.origin+U*.72,f.origin+U*.8,.62,Color("8c867b"),"stone",14)

func rail_box(f: Transform3D, w: float, d: float, h: float, col: Color, levels: Array) -> void:
	var c := [f*Vector3(-w*.5,0,d*.5),f*Vector3(w*.5,0,d*.5),f*Vector3(w*.5,0,-d*.5),f*Vector3(-w*.5,0,-d*.5)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i+1)%4]
		t.rail(Town.v2(a),Town.v2(b))
		if t.restoring:continue
		rod(a-U*.3,a+U*h,.035,col,"enamel",6)
		for y: float in levels:rod(a+U*y,b+U*y,.024,col,"enamel",5)
		var n := maxi(2,roundi(a.distance_to(b)/.34))
		for j in range(1,n):
			var p := a.lerp(b,float(j)/n)
			rod(p+U*float(levels[0]),p+U*float(levels[-1]),.012,col,"enamel",4)

# Yellow cage of a gas cabinet at the foot of either lane.
func cage(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	rail_box(f,q[3],q[4],1.75,Color("d9ad27"),[.2,1.7])
	if t.restoring:return
	part(f,Vector3(.3,0,0),1.1,1.35,.6,Color("d3c489"),"enamel")
	rod(f*Vector3(-.9,-.2,0),f*Vector3(-.9,1.5,0),.05,GAS,"enamel",7)
	rod(f*Vector3(-.9,1.1,0),f*Vector3(.3,1.1,0),.05,GAS,"enamel",7)

func transformer(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	rect(f,2.5,2.3)
	if t.restoring:return
	part(f,Vector3(0,-.5,0),2.7,.75,2.5,AGED,"stone")
	hull(f,Vector3(0,.25,0),2.4,1.9,2.2,STEEL_GREY,"enamel")
	for i in 4:
		var g := pos(f,0,0,0,i*PI*.5)
		var z := 1.12 if i%2==0 else 1.22
		for s: int in [-1,1]:face("enamel",g,s*.55,.34,z,1.02,1.72,STEEL_GREY.lightened(.07))
	part(f,Vector3(0,2.15,0),2.6,.08,2.4,STEEL_GREY.darkened(.1),"enamel")
	for s: int in [-1,1]:
		part(f,Vector3(s*.62,2.23,0),.55,1.05,.6,STEEL_GREY,"enamel")
		for k in 3:rod(f*Vector3(s*.62+(k-1)*.18,3.28,0),f*Vector3(s*.62+(k-1)*.18,3.6,0),.045,Color("5a4038"),"enamel",6)

func braced(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,-float(q[2])),p)
	obstacle(p,.18,8)
	var foot: Vector3 = f*Vector3(0,0,-2.7)
	foot.y = ground(foot)
	obstacle(foot,.18,8)
	if t.restoring:return
	rod(p-U*.6,p+U*9.6,.16,Color("aaa79e"),"stone",8,.1)
	rod(foot-U*.5,p+U*7.4,.14,Color("aaa79e"),"stone",8,.1)
	part(f,Vector3(0,9.3,0),1.9,.09,.09,ZINC,"enamel")
	part(f,Vector3(.45,6.8,0),1.1,.12,.5,Color("3c3a38"),"enamel")
	for x: float in [.1,.45,.8]:rod(f*Vector3(x,6.5,0),f*Vector3(x,7.3,0),.05,Color("4a2f28"),"enamel",6)

func rhombs(g: Dictionary) -> void:
	if t.restoring:return
	var r: Array = g.rect
	var f := frame_of(r,0.)
	f.origin.y = lockup_level(g,f,bay_layout(g,f))
	for side: int in [0,1]:
		var e := side_of(f,r[2],r[3],side)
		for y: float in [.75,1.85]:
			for x: float in ([-3.3,3.3] if side==0 else [-2.8,-.9,.9,2.8]):
				var c := e*Vector3(x,y,.02)
				var a := e.basis.x*.42
				t.quad("paint",c-U*.22,c+a,c+U*.22,c-a,Color("d8d2c4"),Rect2(0,0,.5,.5))

# --------------------------------------------------------------- Nagornaya

# Dark red sheets between paired white posts on the crest of the bank.
func red_yard(points: Array) -> void:
	var red := Color("6d2430")
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/5.2))
		for j in n:
			var p: Vector3 = t.gy(lerpf(a.x,b.x,float(j)/n),lerpf(a.y,b.y,float(j)/n))
			var q: Vector3 = t.gy(lerpf(a.x,b.x,float(j+1)/n),lerpf(a.y,b.y,float(j+1)/n))
			var axis := p.direction_to(q)
			var f := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(p+q)*.5)
			var long_ := p.distance_to(q)
			hull(f,Vector3(0,.16,0),long_-.44,2.05,.05,red,"steel_wall")
			for y: float in [.1,2.2]:part(f,Vector3(0,y,0),long_-.3,.06,.08,red.darkened(.25),"enamel")
			for s: int in [-1,1]:part(Transform3D(f.basis,f*Vector3(s*(long_*.5-.13),0,0)),Vector3(0,-.5,0),.08,2.85,.08,Color("cfcdc4"),"enamel")

# Concrete foundation blocks laid end to end at the foot of the bank.
func footing(points: Array) -> void:
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/2.4))
		for j in n:
			var c := a.lerp(b,(j+.5)/n)
			var f := Transform3D(Basis(U,-(b-a).angle()+dice.randf_range(-.02,.02)),t.gy(c.x,c.y))
			var tone := Color("a29a8a").lerp(Color("8b8475"),dice.randf())
			part(f,Vector3(0,-.25,dice.randf_range(-.03,.03)),a.distance_to(b)/n-.05,.86+dice.randf()*.06,.5,tone,"stone")

# White pipe raised on two legs: a memorial of the oil field behind the fence.
func rig(q: Array) -> void:
	var low: Vector3 = t.gy(q[0],q[1])
	var high: Vector3 = t.gy(q[2],q[3])
	obstacle(low,.8,8)
	if t.restoring:return
	var pale := Color("e4e0d2")
	var a := low+U*1.2
	var b := high+U*float(q[4])
	var out := Vector3(b.x-a.x,0,b.z-a.z).normalized().cross(U)
	rod(a,b,.42,pale,"enamel",12)
	rod(a.lerp(b,.86),a.lerp(b,.9),.56,pale.darkened(.12),"enamel",12)
	part(Transform3D(Basis(U,atan2(b.x-a.x,b.z-a.z)),low),Vector3(0,-.6,0),2.2,2.1,2.2,Color("b9b3a4"),"stone")
	var knee := a.lerp(b,.68)
	for s: int in [-1,1]:
		var foot := knee+out*s*2.6
		foot.y = ground(foot)
		rod(foot-U*.3,knee+out*s*.3,.14,pale,"enamel",8)
		rod(foot.lerp(knee,.5)+(b-a).normalized()*.1,a.lerp(b,.4),.07,pale,"enamel",6)
	rod(knee-out*.9,knee+out*.9,.16,pale.darkened(.08),"enamel",8)

# Long shell of pale blocks under grey sheets, its gable closed with blue ones.
func unfinished(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float = r[2]
	var d: float = r[3]
	f.origin.y = ground(f*Vector3(0,0,d*.5+.6))+.05
	rect(f,w,d)
	if t.restoring:return
	var block := Color("c3beb2")
	hull(f,Vector3(0,-2.,0),w,5.05,d,block,"brickw",false)
	pitched(pos(f,0,0,0,-PI*.5),d,w,3.05,[Vector2(1,0),Vector2(0,2.1)],{"wall":"2f4f9c","gable":"2f4f9c","fabric":"steel_wall","verge":"5c564f"},Color("93a2a6"),.7)
	var e := side_of(f,w,d,0)
	face("steel_wall",e,0,2.35,.05,w+.2,.75,Color("2f4f9c"))
	face("paint",e,-.9,0,.02,3.4,2.35,Color("2a2624"))
	for side: int in [1,3]:
		var g := side_of(f,w,d,side)
		for i in 9:face("planks",g,(i-4)*1.75,.0,.06,1.6,1.15,Color("7a6a57").lerp(Color("5f5549"),dice.randf()))

func blue_gate(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var w: float = q[3]
	t.rail(Town.v2(f*Vector3(-w*.5,0,0)),Town.v2(f*Vector3(w*.5,0,0)))
	if t.restoring:return
	for s: int in [-1,0,1]:hull(f,Vector3(s*w*.5,-.4,0),.13,2.75,.13,Color("4c342d"),"enamel")
	for s: int in [-1,1]:
		hull(f,Vector3(s*w*.25,.12,0),w*.5-.18,1.6,.05,Color("2743ae"),"steel_wall")
		hull(f,Vector3(s*w*.25,1.72,0),w*.5-.18,.42,.05,Color("d9d3b8"),"steel_wall")
		hull(f,Vector3(s*w*.25,.12,0),.16,2.,.07,Color("d9d3b8"),"enamel")

# --------------------------------------------- Frunze and Stroitelnaya

# White hangar of sheets beside number 38.
func hangar(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float = r[2]
	var d: float = r[3]
	var h: float = r[5]
	f.origin.y = ground(f.origin)+.05
	rect(f,w,d)
	if t.restoring:return
	var pale := Color("dfe1de")
	hull(f,Vector3(0,-1.6,0),w,1.6+h,d,pale,"steel_wall",false)
	pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,r[6])],{"wall":"dfe1de","gable":"dfe1de","fabric":"steel_wall","verge":"c5c8c6"},Color("e6e8e5"),.3)
	var e := side_of(f,w,d,0)
	face("steel_wall",e,-2.5,0,.04,3.6,3.1,Color("b9bdbc"))
	face("enamel",e,2.6,0,.04,1.,2.1,Color("8d9294"))

# Tall pale booth of a substation where Frunze leaves Stroitelnaya.
func substation(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var w: float = q[3]
	var d: float = q[4]
	var h: float = q[5]
	rect(f,w,d)
	if t.restoring:return
	hull(f,Vector3(0,-.8,0),w+.14,1.15,d+.14,Color("8c877d"),"stone")
	hull(f,Vector3(0,.35,0),w,h-.35,d,Color("cfc8b8"),"brickw",false)
	var a := w*.5+.35
	var b := d*.5+.35
	for s: int in [0,1]:
		var y := U*(-.14*s)
		var k := [f*Vector3(-a,h-.05,b)+y,f*Vector3(a,h-.05,b)+y,f*Vector3(a,h+.75,-b)+y,f*Vector3(-a,h+.75,-b)+y]
		if s==0:t.quad("steel_wall",k[0],k[1],k[2],k[3],Color("8e9698"),Rect2(0,0,w,d))
		else:t.quad("paint",k[1],k[0],k[3],k[2],Color("77746c"),Rect2(0,0,w,d))
	var back := pos(f,0,0,-d*.5,PI)
	face("brickw",back,0,h-.05,0,w,.78,Color("cfc8b8"))
	for side: int in [0,2]:
		var e := side_of(f,w,d,side)
		face("steel_wall",e,-w*.2,.3,.03,1.5,2.3,Color("7f8a8c"))
		face("paint",e,w*.18,h-1.7,.03,1.3,.7,Color("5d5a55"))
	var e := side_of(f,w,d,3)
	face("paint",e,.2,h-2.,.03,1.4,.8,Color("5d5a55"))

# Concrete pole on two legs with a crossarm: x, z, direction of the wires.
func legs(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var grey := Color("aba597")
	for s: int in [-1,1]:
		var foot := f*Vector3(0,0,s*1.25)
		foot.y = ground(foot)
		obstacle(foot,.18,8)
		if t.restoring:continue
		rod(foot-U*.5,f*Vector3(0,9.6,s*.12),.16,grey,"stone",8,.11)
	if t.restoring:return
	part(f,Vector3(0,8.7,0),.12,.12,2.2,Color("6d665c"),"enamel")
	part(f,Vector3(0,5.2,0),.1,.1,1.4,grey,"stone")
	for z: float in [-1.,0.,1.]:rod(f*Vector3(0,8.8,z),f*Vector3(0,9.05,z),.05,Color("dcded9"),"enamel",6)

# Stroitelnaya 12B: sheets come down steeply from a flat top, red brick below
# the eaves, a bus shelter in a niche and a board with a poster.
func service(f: Transform3D, w: float, d: float, h: float, rise: float, top: Color) -> void:
	if t.restoring:return
	var out := w*.5+.3
	var low := d*.5+.75
	var high := d*.5-1.1
	for s: int in [-1,1]:
		var g := pos(f,0,0,0,0. if s>0 else PI)
		t.quad("steel_wall",g*Vector3(-out,h-.15,low),g*Vector3(out,h-.15,low),g*Vector3(out-1.6,h+rise,high),g*Vector3(-out+1.6,h+rise,high),top,Rect2(0,0,w,3.4))
		t.quad("paint",g*Vector3(out,h-.17,low),g*Vector3(-out,h-.17,low),g*Vector3(-out,h-.1,d*.5),g*Vector3(out,h-.1,d*.5),Color("6d6a64"),Rect2(0,0,w,.7))
		t.quad("steel_wall",g*Vector3(out,h-.15,low),g*Vector3(out,h-.15,-low),g*Vector3(out-1.6,h+rise,-high),g*Vector3(out-1.6,h+rise,high),top.darkened(.08),Rect2(0,0,d,3.))
		face("brickw",g,0,h-.95,.02,w,.9,Color("a5553c"))
	t.quad("steel_wall",f*Vector3(-out+1.6,h+rise,high),f*Vector3(out-1.6,h+rise,high),f*Vector3(out-1.6,h+rise,-high),f*Vector3(-out+1.6,h+rise,-high),top,Rect2(0,0,w,d))
	var e := pos(f,0,0,d*.5)
	face("paint",e,3.5,.25,.03,8.6,1.75,Color("3b3733"))
	face("paint",e,3.5,1.,.05,8.2,.9,Color("8f8a80"))
	hull(e,Vector3(3.5,.25,.22),7.6,.42,.34,Color("7d6a52"),"planks")
	face("paint",e,-16.5,.45,.04,8.,2.05,Color("e8e9e4"))
	face("paint",e,-19.,.7,.06,2.4,1.5,Color("4fa6b8"))
	for y: float in [1.,1.45,1.9]:face("paint",e,-15.,y,.06,3.6,.2,Color("4a6f9f"))

# Knee-high rail of thin tubes between the verge and the walk.
func low_rail(points: Array) -> void:
	var dark := Color("4a4c4c")
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		if not t.restoring:rod(p-U*.3,p+U*.85,.024,dark,"enamel",5)
		if i==0:continue
		var q: Vector3 = t.gy(points[i-1][0],points[i-1][1])
		t.rail(Town.v2(q),Town.v2(p))
		if t.restoring:continue
		for y: float in [.42,.82]:rod(q+U*y,p+U*y,.016,dark,"enamel",4)

# Road sign on a post: "walk" is the crossing on its yellow board, "main" the
# yellow diamond of the main road.
func plate(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	obstacle(p,.06,6)
	if t.restoring:return
	var f := Transform3D(Basis(U,-float(q[2])),p)
	rod(p-U*.3,p+U*3.1,.035,ZINC,"enamel",7)
	if q[3]=="main":
		var g := f.translated_local(Vector3(0,2.75,.05)).rotated_local(B,PI*.25)
		part(g,Vector3(0,-.33,0),.66,.66,.02,Color("e9e9e4"),"enamel")
		face("paint",g,0,-.24,.014,.48,.48,Color("e8a81c"))
		return
	for back: float in [0.,PI]:
		var g := f.translated_local(Vector3(0,2.55,0)).rotated_local(U,back)
		face("paint",g,0,-.46,.045,.92,.92,Color("d9d321"))
		face("paint",g,0,-.34,.05,.68,.68,Color("1d56b0"))
	for back: float in [0.,PI]:
		var g := f.translated_local(Vector3(0,2.55,0)).rotated_local(U,back)
		var a := g*Vector3(-.28,-.26,.055)
		var b := g*Vector3(.28,-.26,.055)
		var top := g*Vector3(0,.27,.055)
		t.quad("paint",a,b,top,top,Color("f0f0ec"),Rect2(0,0,.5,.5))
		var ink := Color("202225")
		face("paint",g,.0,.06,.06,.07,.08,ink)
		face("paint",g.rotated_local(B,-.12),0.,-.1,.06,.07,.16,ink)
		face("paint",g.rotated_local(B,.4),-.05,-.24,.06,.04,.16,ink)
		face("paint",g.rotated_local(B,-.45),.05,-.24,.06,.04,.16,ink)

# Small brick shop with a blue door and a signboard at the corner of Asfaltnaya.
func kiosk(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[4]],0.)
	var w: float = q[2]
	var d: float = q[3]
	f.origin.y = ground(f*Vector3(0,0,d*.5+.4))+.05
	rect(f,w,d)
	# Lettering lives outside the cached surfaces, it is placed every time.
	letters("ПРОДУКТЫ",pos(f,0,2.57,d*.5+.12),2.9,.36,Color("e9eef2"),.026)
	if t.restoring:return
	hull(f,Vector3(0,-1.4,0),w,4.3,d,Color("a9a59b"),"brickw",false)
	for s: int in [-1,1]:hull(f,Vector3(s*(w*.5-.2),-.2,d*.5-.2),.5,3.1,.5,Color("9c5a42"),"brickw",false)
	part(f,Vector3(0,2.9,0),w+.4,.16,d+.4,Color("8d8f8c"),"steel_wall")
	var e := pos(f,1.2,0,d*.5)
	part(e,Vector3(0,.12,.05),1.15,2.1,.07,Color("2b62b4"),"steel_wall")
	hull(e,Vector3(0,-1.,.7),2.,1.1,1.2,AGED,"stone")
	part(f,Vector3(0,2.26,d*.5+.06),3.4,.62,.06,Color("2a6fb8"),"enamel")

# New powder coat keeps its colour against the light: a dull skin over the slopes.
func fresh_roof(f: Transform3D, w: float, d: float, h: float, rise: float, kind: String, top: Color) -> void:
	if kind!="gableend" and kind!="gable":return
	var g := pos(f,0,0,0,-PI*.5) if kind=="gableend" else f
	var x := (d if kind=="gableend" else w)*.5+.42
	var z := (w if kind=="gableend" else d)*.5
	var fall := rise/z
	for s: int in [-1,1]:
		var a := g*Vector3(-s*x,h+.145-fall*.42,s*(z+.42))
		var b := g*Vector3(s*x,h+.145-fall*.42,s*(z+.42))
		var c := g*Vector3(s*x,h+rise+.145,0)
		var e := g*Vector3(-s*x,h+rise+.145,0)
		t.quad("fresh_roof",a,b,c,e,top,Rect2(0,0,x*2.,Vector2(z+.42,rise).length()))

# Garage of whitewashed blocks on a black footing at the corner of Peschanaya.
func corner_garage(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[4]],0.)
	var w: float = q[2]
	var d: float = q[3]
	f.origin.y = ground(f*Vector3(0,0,d*.5+.5))+.04
	rect(f,w,d)
	if t.restoring:return
	var white := Color("eceae3")
	var black := Color("2b2c2e")
	for k in 2:
		var long_ := w*(.62 if k==0 else .38)
		var g := f.translated_local(Vector3(-w*.19 if k==0 else w*.31,0,0))
		var h := 2.75 if k==0 else 2.2
		hull(g,Vector3(0,-1.6,0),long_,2.05,d+.04,black,"plaster",false)
		hull(g,Vector3(0,.45,0),long_,h-.45,d,white,"plaster",false)
		for side: float in ([0.,PI*.5*(-1. if k==0 else 1.)] as Array[float]):
			var wide := long_ if side==0. else d
			var out := (d if side==0. else long_)*.5+.004
			var n := g.rotated_local(U,side)
			for i in range(0,int((h-.45)/.22)+1):
				face("paint",n,0,.45+i*.22,out,wide,.014,white.darkened(.3))
				for j in int(wide/.44):
					var x := -wide*.5+(j+.5*(i%2))*.44
					if i*.22+.67<h and x>-wide*.5+.05:face("paint",n,x,.45+i*.22,out,.012,.22,white.darkened(.24))
		var fall := .25 if k==0 else .5
		var a := g*Vector3(-long_*.5-.15,h+.02,d*.5+.35)
		var b := g*Vector3(long_*.5+.15,h+.02,d*.5+.35)
		var c := g*Vector3(long_*.5+.15,h+fall,-d*.5-.2)
		var e := g*Vector3(-long_*.5-.15,h+fall,-d*.5-.2)
		t.quad("steel_wall",a,b,c,e,Color("9ba19f"),Rect2(0,0,long_+.3,d+.55))
		t.quad("paint",b,a,e,c,Color("5f5f5c"),Rect2(0,0,long_+.3,d+.55))
		part(g,Vector3(0,h-.1,d*.5+.33),long_+.3,.13,.05,Color("6b6a66"),"planks")

# Flat garage of turquoise sheets with a brown roller door.
func turquoise(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[4]],0.)
	var w: float = q[2]
	var d: float = q[3]
	var entrance := pos(f,.55,0,d*.5)
	entrance.origin.y=bay_level(entrance,2.8)
	f.origin.y=entrance.origin.y
	rect(f,w,d)
	bay_apron(entrance,2.8)
	if t.restoring:return
	hull(f,Vector3(0,-1.4,0),w,4.75,d,Color("17757f"),"steel_wall",false)
	part(f,Vector3(0,3.35,0),w+.12,.12,d+.12,Color("125e66"),"enamel")
	face("paint",f,.55,0.,d*.5+.02,3.05,2.6,Color("125e66"))
	face("steel_wall",f,.55,.02,d*.5+.035,2.8,2.46,Color("5b4038"))
	face("paint",f,-2.2,0.,d*.5+.03,.85,2.05,Color("d9dbd8"))

# Red arched canopy on posts over the drive.
func drive_arch(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[4]],0.)
	var w: float = q[2]
	var d: float = q[3]
	f.origin.y = ground(f.origin)+.03
	for x: float in [-w*.5,w*.5]:
		for z: float in [-d*.5+.1,d*.5-.1]:obstacle(f*Vector3(x,0,z),.06,6)
	t.rail(Town.v2(f*Vector3(-w*.5,0,d*.5-.1)),Town.v2(f*Vector3(w*.5,0,d*.5-.1)))
	if t.restoring:return
	var red := Color("a3182a")
	for x: float in [-w*.5,w*.5]:
		for z: float in [-d*.5+.1,0.,d*.5-.1]:hull(f,Vector3(x,-.3,z),.08,2.65,.08,red.darkened(.35),"enamel")
	var front := f.translated_local(Vector3(0,0,d*.5-.1))
	hull(front,Vector3(0,.08,0),w-.2,1.85,.05,Color("4a2a26"),"steel_wall",false)
	for x: float in [-w*.25,0.,w*.25]:part(front,Vector3(x,.05,.04),.07,1.95,.04,Color("321d1b"),"enamel")
	var n := 10
	for i in n:
		var a0 := PI*(1.-float(i)/n)
		var a1 := PI*(1.-float(i+1)/n)
		var p := Vector3(cos(a0)*w*.5,2.35+sin(a0)*.95,0)
		var e := Vector3(cos(a1)*w*.5,2.35+sin(a1)*.95,0)
		var z := Vector3(0,0,d*.5+.25)
		var long_ := p.distance_to(e)
		t.quad("enamel",f*(p+z),f*(e+z),f*(e-z),f*(p-z),red,Rect2(0,0,long_,d+.5))
		t.quad("enamel",f*(e+z),f*(p+z),f*(p-z),f*(e-z),red.lightened(.12),Rect2(0,0,long_,d+.5))
		for k: float in [-d*.5+.1,0.,d*.5-.1]:rod(f*(p+Vector3(0,-.04,k)),f*(e+Vector3(0,-.04,k)),.025,red.darkened(.4),"enamel",5)
	for z: float in [-d*.5+.1,0.,d*.5-.1]:rod(f*Vector3(-w*.5,2.35,z),f*Vector3(w*.5,2.35,z),.022,red.darkened(.4),"enamel",5)

func coat() -> void:
	if t.mats.has("fresh_roof"):return
	t.wallmat("fresh_roof","box_profile_metal_sheet",1.82,.053,.0,.96,.0,.886)
	t.mats.fresh_roof.set_shader_parameter("sheet",true)
	t.mats.fresh_roof.set_shader_parameter("finish_type",8)
	t.mats.fresh_roof.set_shader_parameter("rough_mid",.45)

# --------------------------------------- Asfaltnaya and its two side lanes

# Gas pipe raised over the drives on thin legs: points, height, colour.
func gas_frame(q: Array) -> void:
	var points: Array = q[0]
	var h: float = q[1]
	var col := Color(q[2])
	var last := Vector3.ZERO
	for i in points.size():
		var p: Vector3 = t.gy(points[i][0],points[i][1])
		obstacle(p,.08,6)
		if t.restoring:continue
		rod(p-U*.4,p+U*h,.055,col,"enamel",7)
		if i>0:rod(last,p+U*h,.06,col,"enamel",7)
		last = p+U*h
	if not t.restoring:
		var foot: Vector3 = t.gy(points[0][0],points[0][1])
		part(Transform3D(Basis(),foot),Vector3(.3,.2,0),.5,.75,.35,col.darkened(.15),"enamel")

# Concrete pole with a leaning strut and a short crossarm: x, z, turn.
func propped(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,-float(q[2])),p)
	var foot := f*Vector3(1.15,0,.25)
	foot.y = ground(foot)
	for a: Vector3 in [p,foot]:obstacle(a,.17,8)
	if t.restoring:return
	var grey := Color("b4b0a4")
	rod(p-U*.6,p+U*8.2,.15,grey,"stone",8,.1)
	rod(foot-U*.5,p+U*7.4,.13,grey.darkened(.06),"stone",8,.1)
	part(f,Vector3(0,7.75,0),.09,.09,1.5,ZINC,"enamel")
	for z: float in [-.65,0.,.65]:rod(f*Vector3(0,7.84,z),f*Vector3(0,8.04,z),.04,Color("dcded9"),"enamel",6)

# Blank rear of the lock-ups towards Asfaltnaya: pale silicate brick, a worn
# top with loose slabs (atmos_jx3_1013c, jx1_1013).
func rear_wall(ends: Array) -> void:
	var a := Vector2(ends[0][0],ends[0][1])
	var b := Vector2(ends[1][0],ends[1][1])
	t.rail(a,b)
	if t.restoring:return
	var n := roundi(a.distance_to(b)/3.)
	var long_ := a.distance_to(b)/n
	dice.seed = 1013
	for i in n:
		var c := a.lerp(b,(i+.5)/n)
		var f := Transform3D(Basis(U,-(b-a).angle()),t.gy(c.x,c.y))
		var tall := 4.35+.12*sin(i*.6)+dice.randf_range(-.12,.1)
		var tone := Color("cdbf9c").lerp(Color("bba985"),dice.randf()*.6)
		hull(f,Vector3(0,-.8,0),long_,tall+.8,.4,tone,"brickw")
		if i%3!=1:part(f,Vector3(dice.randf_range(-.3,.3),tall,-.05),long_*dice.randf_range(.5,.95),.14,.62,Color("8e887c"),"stone")

# Pink corner shop: framed blank panels, white glazed porch under a green roof.
func rose_shop(r: Array) -> void:
	if t.restoring:return
	var f := frame_of(r,0.)
	var w: float = r[2]
	var d: float = r[3]
	f.origin.y = ground(f*Vector3(0,0,d*.5+1.5))+.05
	var line := Color("9c5a4e")
	var g := side_of(f,w,d,1)
	for s: int in [-1,1]:
		for y: float in [.75,2.72]:face("paint",g,s*d*.235,y,.012,d*.44,.05,line)
		for x: float in [.02,.455]:face("paint",g,s*d*x,.75,.012,.05,2.,line)
	var e := pos(f,3.4,0,d*.5)
	var white := Color("eef0ee")
	hull(e,Vector3(0,.3,.62),1.75,2.3,1.2,Color("8a989c"),"enamel",false)
	for x: float in [-.85,0.,.85]:part(e,Vector3(x,.3,1.24),.09,2.3,.06,white,"enamel")
	for y: float in [.3,1.15,2.52]:part(e,Vector3(0,y,1.24),1.78,.09,.06,white,"enamel")
	for s: int in [-1,1]:
		part(e,Vector3(s*.88,.3,.62),.05,.85,1.2,white,"enamel")
		part(e,Vector3(s*.88,2.4,.62),.05,.22,1.2,white,"enamel")
		for z: float in [.06,.62,1.2]:part(e,Vector3(s*.88,1.1,z),.06,1.35,.08,white,"enamel")
	part(e.rotated_local(R,.16),Vector3(0,2.72,.62),2.3,.07,1.75,Color("2d6b52"),"steel_wall")
	part(f,Vector3(-1.4,2.2,d*.5+.05),3.4,.55,.05,Color("e6e7e4"),"enamel")

# Dark shop with a white gable and a red name on the arch (atmos_s1069_1).
func plenty(r: Array) -> void:
	var f := frame_of(r,0.)
	var d: float = r[3]
	f.origin.y = ground(f*Vector3(0,0,d*.5+1.5))+.05
	var e := pos(f,.2,0,d*.5)
	letters("Изобилие",pos(e,0,2.74,1.12),2.3,.42,Color("b3202c"),.03)
	if t.restoring:return
	var white := Color("eceeec")
	hull(e,Vector3(0,.1,.5),2.9,2.46,1.,white,"enamel",false)
	face("paint",e,0,.2,1.02,1.7,2.25,Color("5f6c72"))
	for x: float in [-.85,-.3,.3,.85]:part(e,Vector3(x,.2,1.03),.08,2.25,.04,white,"enamel")
	for s: int in [-1,1]:
		face("paint",e,s*1.13,.95,1.02,.42,1.4,Color("6a777c"))
		face("paint",e,s*.58,.2,1.03,.5,.75,white)
	var n := 8
	for i in n:
		var a0 := PI*(1.-float(i)/n)
		var a1 := PI*(1.-float(i+1)/n)
		var p := Vector3(cos(a0)*1.5,2.54+sin(a0)*.76,0)
		var q := Vector3(cos(a1)*1.5,2.54+sin(a1)*.76,0)
		var low0 := Vector3(p.x,2.54,1.06)
		var low1 := Vector3(q.x,2.54,1.06)
		var z := Vector3(0,0,1.06)
		t.quad("enamel",e*low0,e*low1,e*(q+z),e*(p+z),white,Rect2(0,0,.4,.7))
		t.quad("enamel",e*(p+z),e*(q+z),e*q,e*p,white.darkened(.08),Rect2(0,0,.4,1.))
	face("enamel",f,-2.3,.95,d*.5+.02,1.15,.95,white)
	part(f,Vector3(2.6,1.6,d*.5+.25),.75,.55,.35,Color("dfe1de"),"enamel")
	hull(e,Vector3(0,-.7,1.35),2.6,.82,.8,AGED,"stone")

# Broken slabs and tarred sheets thrown behind the block wall of the waste
# ground (atmos_jx6_1013y): x, z, radius, height.
func heap(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	obstacle(p,float(q[2])*.75,8)
	if t.restoring:return
	dice.seed = 1013
	for i in 40:
		var far := sqrt(dice.randf())
		var a := dice.randf()*TAU
		var c := p+Vector3(cos(a)*far*float(q[2])*1.25,0,sin(a)*far*float(q[2])*.8)
		c.y = ground(c)+float(q[3])*(1.-far*far)*dice.randf_range(.45,1.)-.1
		var f := Transform3D(Basis(U,dice.randf()*TAU)*Basis(R,dice.randf_range(-.4,.4)),c)
		var tone := Color("33353a") if i%3!=1 else Color("8d897e")
		part(f,Vector3.ZERO,dice.randf_range(.4,1.1),dice.randf_range(.07,.2),dice.randf_range(.3,.7),tone.lightened(dice.randf()*.14),"stone")
	for i in 7:
		var c := p+Vector3(dice.randf_range(-.6,.6)*float(q[2]),0,dice.randf_range(-.5,.5)*float(q[2]))
		part(Transform3D(Basis(U,dice.randf()*TAU),c),Vector3(0,-.3,0),1.9,float(q[3])*.7,1.5,Color("6d6960"),"stone")

# House pulled down to the sills on the corner of Oktyabrsky pereulok: one wall
# with openings still stands, the bricks lie in a bank along the front
# (atmos_jx3_1070b): x, z, width, depth, turn.
func ruin(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float = r[2]
	var d: float = r[3]
	rect(f,w,d)
	if t.restoring:return
	dice.seed = 1070
	var clay := Color("a06a50")
	var lime := Color("d6cbbb")
	for side in 4:
		var long_ := w if side in [0,2] else d
		var g := side_of(f,w,d,side)
		var n := roundi(long_/.8)
		for i in n:
			var u := (float(i)+.5)/n
			# The back wall and half of one side keep their height and two openings.
			var stands := side==2 or side==1 and u>.55
			var open := side==2 and (u>.2 and u<.36 or u>.6 and u<.78)
			var tall := dice.randf_range(1.75,2.05) if stands else dice.randf_range(.3,.62)
			if open:tall = .25 if u<.5 else .8
			var c := g*Vector3((float(i)+.5)*long_/n-long_*.5,0,-.2)
			var e := Transform3D(g.basis,Vector3(c.x,ground(c),c.z))
			var tone := clay if i%4!=1 else lime
			part(e,Vector3(0,-.4,0),long_/n+.01,tall+.4,.42,tone.darkened(dice.randf()*.12),"brickw")
			if open:part(e,Vector3(0,1.72,0),long_/n+.01,.24,.42,lime.darkened(.12),"brickw")
	# Bank of broken brick and plaster.
	for i in 130:
		var u := dice.randf_range(-.56,.56)
		var v := dice.randfn(0.,.5)
		var c := f*Vector3(u*w,0,d*.5+1.1+v)
		c.y = ground(c)+maxf(0.,.5-absf(v)*.62)*(1.-absf(u)*.9)*dice.randf()-.05
		part(Transform3D(Basis(U,dice.randf()*TAU)*Basis(R,dice.randf_range(-.4,.4)),c),Vector3.ZERO,dice.randf_range(.18,.5),dice.randf_range(.08,.2),dice.randf_range(.12,.34),lime.lerp(clay.darkened(.08),dice.randf()),"stone")
	for i in 40:
		var c := f*Vector3(dice.randf_range(-.45,.45)*w,0,dice.randf_range(-.45,.45)*d)
		c.y = ground(c)-.04
		part(Transform3D(Basis(U,dice.randf()*TAU)*Basis(R,dice.randf_range(-.3,.3)),c),Vector3.ZERO,dice.randf_range(.3,.8),dice.randf_range(.12,.3),dice.randf_range(.25,.6),lime.lerp(clay,dice.randf()),"stone")

# Brick garage under a sloping parapet and the arched wicket beside it
# (ks_res10810): x and z of the middle of the front, turn, garage width, depth.
func brick_yard(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[2]],0.)
	f.origin.y = ground(f*Vector3(0,0,.6))+.03
	var w: float = q[3]
	var d: float = q[4]
	var g := f.translated_local(Vector3(0,0,-d*.5))
	rect(g,w,d)
	var brick := Color("8a3f2c")
	var arch := f.translated_local(Vector3(w*.5+.98,0,-.2))
	t.rail(Town.v2(arch*Vector3(-.98,0,0)),Town.v2(arch*Vector3(.98,0,0)))
	if t.restoring:return
	hull(g,Vector3(0,-1.,0),w,3.55,d,brick,"brickw",false)
	# Parapet climbs towards the wicket.
	var a := g*Vector3(-w*.5-.1,2.55,d*.5+.12)
	var b := g*Vector3(w*.5+.1,2.98,d*.5+.12)
	var c := g*Vector3(w*.5+.1,2.98,-d*.5-.1)
	var e := g*Vector3(-w*.5-.1,2.55,-d*.5-.1)
	t.quad("steel_wall",a,b,c,e,Color("4a2f2a"),Rect2(0,0,w,d))
	t.quad("brickw",g*Vector3(-w*.5,2.5,d*.5+.01),g*Vector3(w*.5,2.5,d*.5+.01),b-f.basis.z*.11,a-f.basis.z*.11,brick,Rect2(0,0,w,.45))
	t.quad("paint",g*Vector3(-w*.5,2.42,d*.5+.13),g*Vector3(w*.5,2.84,d*.5+.13),b+f.basis.z*.02,a+f.basis.z*.02,Color("35211e"),Rect2(0,0,w,.14))
	face("steel_wall",f,-.35,.02,.03,2.9,2.35,Color("5a322a"))
	face("paint",f,-.35,.02,.045,.04,2.35,Color("3a201c"))
	# Wicket: two piers, a round arch of light bricks, a red door.
	for s: int in [-1,1]:part(arch,Vector3(s*.76,-.4,0),.44,2.95,.42,brick,"brickw")
	part(arch,Vector3(0,2.42,0),1.98,.46,.42,brick,"brickw")
	part(arch,Vector3(0,2.88,0),2.1,.07,.54,Color("5a322a"),"steel_wall")
	face("steel_wall",arch,0,.03,.02,1.08,1.95,Color("8f2a28"))
	for i in 9:
		var t0 := PI*float(i)/9.
		var t1 := PI*float(i+1)/9.
		var o0 := Vector3(cos(t0),sin(t0)*.72,0)
		var o1 := Vector3(cos(t1),sin(t1)*.72,0)
		var m := Vector3(0,1.9,.225)
		t.quad("paint",arch*(m+o0*.55),arch*(m+o0*.8),arch*(m+o1*.8),arch*(m+o1*.55),Color("d3b79a") if i%2 else Color("b9886a"),Rect2(0,0,.25,.2))
		t.quad("steel_wall",arch*(m-B*.2+o0*.55),arch*(m-B*.2+o1*.55),arch*(m-B*.2),arch*(m-B*.2),Color("8f2a28"),Rect2(0,0,.2,.4))

# Garage with its door to the street: x, z of the middle of the front, turn,
# width, depth, height, wall, material, door, roof colour, rise of the gable
# (0 for a flat roof).
func front_garage(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[2]],0.)
	var w: float = q[3]
	var lw := minf(w-.9,3.1)
	f.origin.y=bay_level(f,lw)
	bay_apron(f,lw)
	var d: float = q[4]
	var h: float = q[5]
	var g := f.translated_local(Vector3(0,0,-d*.5))
	rect(g,w,d)
	if t.restoring:return
	var wall := Color(q[6])
	var door := Color(q[8])
	hull(g,Vector3(0,-1.2,0),w,1.2+h,d,wall,q[7],false)
	if q[10]>0.:
		pitched(pos(g,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,q[10])],{"wall":wall.to_html(false),"gable":wall.to_html(false),"fabric":q[7],"verge":"efece2"},Color(q[9]),.3)
		face("paint",f,0,h+q[10]*.28,.03,.62,.86,Color("efece2"))
		face("enamel",f,0,h+q[10]*.28+.09,.045,.42,.66,GLASS)
	else:part(g,Vector3(0,h,0),w+.24,.14,d+.3,Color(q[9]),"steel_wall")
	face("paint",f,0,.0,.02,lw+.2,2.42,door.darkened(.35))
	face("steel_wall",f,0,.03,.035,lw,2.3,door)

# Wooden summer-house on the lawn (atmos_s1069_b1): x, z, turn, side.
func gazebo(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[2]],0.)
	f.origin.y = ground(f.origin)
	var w: float = q[3]
	for i: int in [-1,1]:
		for k: int in [-1,1]:obstacle(f*Vector3(i*w*.42,0,k*w*.42),.08,6)
	if t.restoring:return
	var wood := Color("a98f63")
	part(f,Vector3(0,-.2,0),w*.92,.3,w*.92,Color("6d5d47"),"planks")
	for i: int in [-1,1]:
		for k: int in [-1,1]:part(f,Vector3(i*w*.42,0,k*w*.42),.1,2.2,.1,wood,"planks")
	for i in 4:
		var e := f.rotated_local(U,i*PI*.5)
		if i!=0:
			for y: float in [.5,.95]:part(e,Vector3(0,y,w*.42),w*.84,.08,.04,wood,"planks")
			part(e,Vector3(0,.42,w*.3),w*.7,.05,.3,wood.darkened(.12),"planks")
		var a := e*Vector3(-w*.62,2.1,w*.62)
		var b := e*Vector3(w*.62,2.1,w*.62)
		var c := e*Vector3(0,2.85,0)
		t.quad("planks",a,b,c,c,Color("c2ab7c"),Rect2(0,0,w*1.2,1.))
		t.quad("planks",b,a,c,c,Color("8a744f"),Rect2(0,0,w*1.2,1.))

# Bare concrete floor of a house that was never built (atmos_s1084).
func slab(f: Transform3D, w: float, d: float) -> void:
	var top := -1e9
	for i: int in [-1,1]:
		for k: int in [-1,1]:top = maxf(top,ground(f*Vector3(i*w*.5,0,k*d*.5)))
	f.origin.y = top+.3
	rect(f,w,d)
	if t.restoring:return
	hull(f,Vector3(0,-2.2,0),w,2.2,d,Color("a19a8c"),"stone")
	for k in 3:part(f,Vector3(0,0,(k-1)*d*.33),w*.98,.02,.05,Color("7d776b"),"stone")

# Two leaves with an arched top and a wicket between brick pillars (ks_s1081):
# x and z of the middle, turn.
func gateway(q: Array) -> void:
	var f := frame_of([q[0],q[1],1.,1.,q[2]],0.)
	f.origin.y = ground(f*Vector3(0,0,.5))
	t.rail(Town.v2(f*Vector3(-3.1,0,0)),Town.v2(f*Vector3(3.1,0,0)))
	if t.restoring:return
	var brick := Color("d3bb86")
	var red := Color("7d222a")
	for x: float in [-2.95,-1.5,2.75]:
		hull(f,Vector3(x,-.5,0),.42,2.75,.42,brick,"brickw",false)
		part(f,Vector3(x,2.25,0),.54,.1,.54,Color("6e2a26"),"steel_wall")
	# Wicket and leaves: x of the middle, width, rise of the arch.
	for g: Array in [[-2.22,.98,.2],[-.44,1.62,.34],[1.24,1.62,.34]]:
		var w: float = g[1]
		for i in 6:
			var u0 := -.5+float(i)/6.
			var u1 := u0+1./6.
			# The two leaves make one arch.
			var whole := func(u: float) -> float:
				if w<1.:return 1.-4.*u*u
				var v := (u*.5+(.25 if g[0]<0. else .75))-.5
				return 1.-4.*v*v
			var y0: float = 1.72+float(g[2])*whole.call(u0)
			var y1: float = 1.72+float(g[2])*whole.call(u1)
			var x0: float = g[0]+u0*w
			var x1: float = g[0]+u1*w
			for s: int in [-1,1]:
				var z := .03*s
				var a := f*Vector3(x0,.08,z)
				var b := f*Vector3(x1,.08,z)
				var c := f*Vector3(x1,y1,z)
				var e := f*Vector3(x0,y0,z)
				if s>0:t.quad("steel_wall",a,b,c,e,red,Rect2(0,0,w/6.,1.8))
				else:t.quad("steel_wall",b,a,e,c,red,Rect2(0,0,w/6.,1.8))
			var top := f*Vector3(x0,y0,.045)
			var end := f*Vector3(x1,y1,.045)
			t.quad("enamel",top-U*.07,end-U*.07,end,top,red.darkened(.4),Rect2(0,0,.3,.1))
		for y: float in [.12,.9]:face("enamel",f,g[0],y,.045,w,.07,red.darkened(.4))
		for s: int in [-1,1]:face("enamel",f,g[0]+s*(w*.5-.04),.1,.05,.06,1.66,red.darkened(.4))

# Single concrete post: x, z, height, lean to the right of the street in radians.
func stake(q: Array) -> void:
	var p: Vector3 = t.gy(q[0],q[1])
	obstacle(p,.18,8)
	if t.restoring:return
	var way := Vector3(-.416,0,-.909)
	var top := p+(U*cos(q[3])+way*sin(q[3]))*float(q[2])
	rod(p-U*.5,top,.15,Color("b5b0a4"),"stone",8,.1)

# House begun and left without a roof, seen on the satellite picture only:
# x, z, width, depth, turn.
func bare_walls(r: Array) -> void:
	var f := frame_of(r,0.)
	var w: float = r[2]
	var d: float = r[3]
	rect(f,w,d)
	if t.restoring:return
	var block := Color("c9c0ae")
	for side in 5:
		var long_ := w if side in [0,2,4] else d
		var g := side_of(f,w,d,side%4)
		if side==4:g.origin -= g.basis.z*d*.45
		var n := roundi(long_/1.4)
		for i in n:
			var tall := .95 if i%3==1 else 2.75
			var c := g*Vector3((float(i)+.5)*long_/n-long_*.5,0,-.2)
			part(Transform3D(g.basis,Vector3(c.x,ground(c),c.z)),Vector3(0,-.5,0),long_/n+.01,tall+.5,.4,block,"brickw")
