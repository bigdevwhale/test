extends "res://game/streets/stadionny.gd"
## Kamyshlinsky and 2-y Stadionny lanes and Zemlyanichnaya from
## tools/west_lanes.py. All the parts come from the earlier private streets,
## only the blind brick wall on the corner of Kamyshlinsky lane is new.

func finish() -> void:
	super()
	var set_: Dictionary=t.d.west_lanes
	dirt_mats()
	if not t.restoring:
		for q: Array in set_.roads:roadway(q[0],q[1],q[2])
	dice.seed=1043
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for w: Dictionary in set_.walls:blind(w)
	for p: Array in set_.poles:line_post(p)
	for line: Array in set_.wires:overhead(line)
	Grass.plant(self,set_.tufts,1043)
	# Low grass that has grown into the edges of the unpaved lanes.
	Grass.plant(self,set_.edge,1044,.62)
	# Ibraya Murzina lies east of the centre, its shapes are kept apart.
	load("res://game/streets/murzina_yards.gd").new(t,range_end).far(set_.murzina)
	# Stepnaya and Stepnoy lane, south of the map of the centre.
	load("res://game/streets/stepnaya_yards.gd").new(t,range_end).far(set_.steppe)

# Long shed without openings, panorama av_s1043n0: white brick, a belt of red
# brick over the footing, a thin pale lean-to roof that shows only its edge.
func blind(item: Dictionary) -> void:
	var r: Array=item.rect
	var f := frame_of(r,0.)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=item.h
	var low := minf(ground(f*Vector3(-w*.5,0,d*.5)),ground(f*Vector3(w*.5,0,d*.5)))
	f.origin.y=(ground(f*Vector3(-w*.5,0,d*.5))+ground(f*Vector3(w*.5,0,d*.5)))*.5
	rect(f,w,d)
	if t.restoring:return
	var deep := f.origin.y-low+.6
	part(f,Vector3(0,-deep,0),w+.12,deep+.32,d+.12,AGED,"stone")
	part(f,Vector3(0,.32,0),w+.03,.36,d+.03,Color("9a5f4a"),"brickw")
	part(f,Vector3(0,.68,0),w,h-.68,d,Color(item.c),"brickw")
	part(pos(f,0,h+.04,0).rotated_local(R,.05),Vector3.ZERO,w+.3,.05,d+.55,Color(item.top),"steel_wall")
	# Ends of the rafters under the sheets.
	for i in 14:part(f,Vector3(w*((i+.5)/14.-.5),h-.07,d*.5+.08),.07,.09,.22,Color("4a4038"),"planks")

# Unpaved lanes and yards in the grey-beige tone of the pictures, see
# tools/west_lanes.py: ruts, cracks, spots and a ragged edge.
func dirt_mats() -> void:
	if t.mats.has("lane_dirt"):return
	var m := ShaderMaterial.new()
	m.shader=preload("res://game/sh/lane_dirt.gdshader")
	m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
	m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
	m.set_shader_parameter("tar",preload("res://tex/asphalt_02_d.jpg"))
	m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
	t.mats.lane_dirt=m

func laid(a: Vector3,b: Vector3,c: Vector3,e: Vector3,tones: Array,mat := "lane_dirt") -> void:
	t.quad(mat,a,b,c,e,Color.WHITE,Rect2(0,0,1,1))
	var q: Town.Batch=t.parts[mat+"|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n := q.c.size()-4
	for k in 4:
		q.c[n+k]=tones[k][0]
		q.u[n+k]=tones[k][1]

# Rows across the lane: x, z, unit normal, half width left and right, fade.
func roadway(kind: float,lift: float,rows: Array) -> void:
	var before := []
	var tone := []
	var run := 0.
	var last := Vector2.ZERO
	for q: Array in rows:
		var row := []
		var now := []
		var here := Vector2(q[0],q[1])
		if before.size():run+=here.distance_to(last)
		last=here
		for k: Array in [[-1.,1.1,1.],[-1.,0.,.4],[-.62,0.,0.],[0.,0.,0.],[.62,0.,0.],[1.,0.,.4],[1.,1.1,1.]]:
			var w: float=k[0]*float(q[4] if k[0]<0. else q[5])+signf(k[0])*k[1]
			row.append(t.gy(q[0]+q[2]*w,q[1]+q[3]*w)+U*(lift-.035*k[1]))
			now.append([Color(k[2],kind,q[6]),Vector2(w,run)])
		if before.size():
			for k in 6:
				if (before[k+1]-before[k]).cross(row[k]-before[k]).y>0.:laid(before[k],before[k+1],row[k+1],row[k],[tone[k],tone[k+1],now[k+1],now[k]])
				else:laid(row[k],row[k+1],before[k+1],before[k],[now[k],now[k+1],tone[k+1],tone[k]])
		before=row
		tone=now

# Details of single houses from the panoramas.
var light_ := 1.

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	light_=float(spec.get("light",1.))
	super(f,w,d,spec)
	light_=1.
	if spec.has("porch"):porch(f,w,d,spec)

# Smaller panes in the same place, spec.light is their share.
func window_at(f: Transform3D, w: float, h: float) -> void:
	super(pos(f,0,h*(1.-light_)*.5,0),w*light_,h*light_)

func framed(f: Transform3D, w: float, h: float, col: Color, bars := 1) -> void:
	window_at(f,w,h)
	if t.restoring:return
	for y: float in [-.04,h-.03]:part(f,Vector3(0,y,.13),w+.14,.08,.07,col,"paint")
	for i in bars+2:part(f,Vector3(w*(float(i)/(bars+1)-.5),-.02,.13),.07,h+.03,.07,col,"paint")

# No. 13 of Ibraya Murzina: a hipped canopy on piers of the same brick, an
# orange glazed door between two dark leaves, two attic windows and a small one
# under the ridge. [shift, length, depth, roof colour]
func porch(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var v: Array=spec.porch
	var h: float=spec.eaves
	var g := pos(f,v[0],0,d*.5)
	var long_: float=v[1]
	var deep: float=v[2]
	var brown := Color("7b4430")
	for s: int in [-1,1]:framed(pos(f,s*w*.165-.1,h+.35,d*.5+.02),1.25,1.6,brown)
	framed(pos(f,0,h+float(spec.rise)*.66,d*.5+.02),.62,.7,brown,0)
	framed(pos(f,w*.31,1.05,d*.5+.02),1.9,1.5,brown,1)
	var tint := Color(v[3])
	for s: int in [-1,1]:
		var p := g*Vector3(s*(long_*.5-.45),0,deep-.35)
		obstacle(p,.24,4)
	if t.restoring:return
	part(g,Vector3(0,-1.2,deep*.5),long_,1.5,deep,AGED,"stone")
	for x: float in [-long_*.5+.45,long_*.5-.45]:
		part(g,Vector3(x,.3,deep-.35),.44,h-.5,.44,Color(spec.wall),spec.fabric)
	for x: float in [-1.75,1.55]:part(g,Vector3(x,.32,.03),1.05,2.35,.08,Color("4a2a20"),"paint")
	part(g,Vector3(-.1,.32,.04),1.5,2.3,.09,Color("b8642a"),"paint")
	for s: int in [-1,1]:pane(pos(g,-.1+s*.34,1.05,.1),.5,1.4)
	# Low roof with hipped ends and a dark board under its edge.
	var x := long_*.5+.35
	var y := h-.25
	var out := deep+.4
	var top := y+.85
	var a := g*Vector3(-x,y,out)
	var b := g*Vector3(x,y,out)
	var c := g*Vector3(x-1.5,top,0)
	var e := g*Vector3(-x+1.5,top,0)
	t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,out))
	t.quad("steel_wall",b,g*Vector3(x,y,0),c,c,tint,Rect2(0,0,out,1.6))
	t.quad("steel_wall",g*Vector3(-x,y,0),a,e,e,tint,Rect2(0,0,out,1.6))
	part(g,Vector3(0,y-.16,out*.5),x*2.-.04,.16,out,brown.darkened(.35),"planks")

# Straight-topped fence on falling ground: the leaves reach down to the soil,
# their upper edge is one level.
func fence(item: Dictionary) -> void:
	if item.kind!="level":
		super(item)
		return
	var points: Array=item.p
	var col := Color(item.c)
	var post := Color(item.post)
	var top := -INF
	for p: Array in points:top=maxf(top,t.gy(p[0],p[1]).y)
	top+=float(item.h)
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/float(item.gap)))
		var turn := Basis(U,-(b-a).angle())
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,float(j+1)/n)
			var m := frontage((p.x+q.x)*.5,(p.y+q.y)*.5)
			var low := minf(m.y,minf(frontage(p.x,p.y).y,frontage(q.x,q.y).y))
			var f := Transform3D(turn,Vector3(m.x,low,m.z))
			var w := p.distance_to(q)-.08
			var tall := top-low
			part(f,Vector3(0,-.5,0),w+.08,.75,.2,Color("77736b"),"stone")
			part(f,Vector3(0,.24,0),w,tall-.24,.045,col,"steel_wall")
			for y: float in [.26,tall-.06]:part(f,Vector3(0,y,0),w,.06,.07,post,"enamel")
			for k: Vector2 in ([p,q] if j==0 else [q]):
				var o := frontage(k.x,k.y)
				part(Transform3D(turn,o),Vector3(0,-.4,0),.09,top-o.y+.44,.09,post,"enamel")

# Tower of Stepnoy 13: brick from the ground, windows in dark frames on the
# upper floor only and a low pointed roof.
func turret(f: Transform3D, spec: Dictionary) -> void:
	if not spec.has("dark_tower"):
		super(f,spec)
		return
	var v: Array=spec.turret
	var g := pos(f,v[0],0,v[1])
	var r: float=v[2]
	var h: float=v[3]
	var dark := Color("241f1e")
	obstacle(g.origin,r*.94,10)
	var side := 2.*r*tan(PI/8.)
	if t.restoring:return
	for i in 8:
		var q := pos(g,0,0,0,i*PI*.25)
		part(q,Vector3(0,.41,r-.16),side+.05,h-.41,.32,Color(spec.wall),spec.fabric)
		part(q,Vector3(0,-1.8,r-.14),side+.1,2.21,.4,AGED,"stone")
		var e := (r+.42)*tan(PI/8.)
		var peak := g*Vector3(0,h+float(v[4]),0)
		var a := q*Vector3(-e,h-.1,r+.42)
		var b := q*Vector3(e,h-.1,r+.42)
		t.quad("steel_wall",a,b,peak,peak,Color(spec.top),Rect2(0,0,e*2.,r))
		t.quad("paint",a-U*.2,b-U*.2,b,a,Color("d8d2c6"),Rect2(0,0,e*2.,.2))
		t.quad("paint",b-U*.02,a-U*.02,g*Vector3(0,h-.1,0),g*Vector3(0,h-.1,0),dark,Rect2(0,0,e*2.,r))
		rod(b,peak,.05,Color(spec.top).darkened(.2),"enamel",6)
		if i in [0,1,7]:
			var w := .95
			window_at(pos(q,0,h-1.95,r),w,1.35)
			for y: float in [-.05,1.33]:part(q,Vector3(0,h-1.95+y,r+.13),w+.18,.09,.08,dark,"paint")
			for x: float in [-.5,0.,.5]:part(q,Vector3(x*(w+.08),h-1.98,r+.13),.09,1.42,.08,dark,"paint")
