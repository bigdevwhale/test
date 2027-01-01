extends "res://game/streets/private_row.gd"
## Wholesale base, stone yard and hangars of Agadullina. Volumes, openings and
## signs are listed in tools/agadullina.py. Sides: 0 front, 1 right, 2 rear, 3 left.
const GLASS := Color("33424c")
var precast := false
# The private quarters have a lighter builder of their own.
var plots: Object

func replace_house(b: Dictionary) -> bool:
	if not b.has("agd"):return super(b)
	if not t.mats.has("ch_tile"):
		# The facing tiles of game/streets/chaikovskogo_homes.gd.
		var tile := ShaderMaterial.new()
		tile.shader = load("res://game/sh/cladding.gdshader")
		tile.set_shader_parameter("pitch",Vector2(.76,.73))
		tile.set_shader_parameter("joint_tone",.24)
		tile.set_shader_parameter("seam",.026)
		t.mats.ch_tile = tile
	materials(int(b.id)*31+1122)
	for v: Dictionary in b.agd:
		if v.has("own"):continue  # drawn by the module of its street
		if v.has("plots"):yards().house(v)
		else:volume(v)
	return true

func yards() -> Object:
	if plots==null:plots=preload("res://game/streets/private_plots.gd").new(t,170)
	return plots

func finish() -> void:
	super()
	var set_: Dictionary=t.d.rows.agadullina.works
	materials(1122)
	for r: Array in set_.booths:gatehouse(r)
	arch(set_.arch)
	shelter(set_.shelter)
	power_line(set_.poles)
	# The far half of the street belongs to the outer map.
	for h: Dictionary in t.world.city.houses:
		if h.has("agd"):
			t.nearby(h.rect[0],h.rect[1])
			replace_house(h)
	t.nearby()
	materials(1123)
	fuel(set_.fuel)
	for s: Dictionary in set_.get("plots",[]):
		for q: Dictionary in s.get("stations",[]):fuel(q)
		for q: Array in s.get("mounts",[]):mounted(q)
		if s.has("dust"):dust(s.dust)
	for q: Array in set_.masts:mast(q)
	for q: Array in set_.timber:
		var p: Vector3=t.gy(q[0],q[1])
		obstacle(p,.15,8)
		if t.restoring:continue
		rod(p-U*.6,p+U*8.2,.13,Color("6f6254"),"planks",8,.09)
		rod(p+Vector3(.62,.0,.5),p+U*4.6,.07,Color("6f6254"),"planks",6)
		part(Transform3D(Basis.IDENTITY,p),Vector3(0,7.6,0),1.3,.1,.1,Color("6f6254"),"planks")
	if not t.restoring:
		for q: Array in set_.edges:kerb(q[0],Color(q[1]))
	# Dobrolyubova: twin concrete poles at the new shop, the lattice mast behind number 8.
	for q: Array in set_.get("posts",[]):
		var p: Vector3=t.gy(q[0],q[1])
		obstacle(p,.17,8)
		if t.restoring:continue
		var tall: float = q[2] if q.size()>2 else 8.2
		rod(p-U*.6,p+U*tall,.15,Color("b9b5a9"),"stone",8,.1)
		part(Transform3D(Basis.IDENTITY,p),Vector3(0,tall-.35,0),1.2,.08,.08,ZINC,"enamel")
	if set_.has("tower"):lattice(set_.tower)
	for q: Array in set_.get("tiles",[]):red_tiles(q[0],q[1])
	uncut(set_.get("grass",[]))
	for i in set_.get("barns",[]).size():barn(set_.barns[i],i)
	saplings(set_.get("pines",[]))
	if t.d.rows.has("korchagina"):corner_post(t.d.rows.korchagina.pole)
	yards().plots(set_.get("plots",[]),true)
	plots.display()

func base_of(v: Dictionary) -> float:
	return v.socle[0]

# Glazed lean-to at the side of a private house with a door towards the lane.
func porch(f: Transform3D, w: float, d: float, v: Array, base: float) -> void:
	veranda(f,w,d,v)
	if t.restoring:return
	var g := pos(f,int(v[0])*w*.5,0,v[3],int(v[0])*PI*.5)
	# The end of the porch nearest to the lane carries the door.
	var e := pos(g,-float(v[2])*.5*int(v[0]),0,float(v[1])*.5,-PI*.5*int(v[0]))
	var tint := Color(v[5]).darkened(.35)
	part(e,Vector3(0,base-.06,.0),1.06,1.98,.07,FRAME)
	part(e,Vector3(0,base-.04,.04),.9,1.9,.05,tint)
	part(e,Vector3(.3,base+.9,.08),.05,.16,.05,ZINC,"enamel")
	flight(pos(e,0,0,.02),1.5,.9,2,.17,Color("9b978e"),false)

# Outbuilding of a yard, placed after the overhead picture: a shed of boards,
# blocks or sheets under its own roof, or a greenhouse.
func barn(q: Array, number: int) -> void:
	if q[6]=="glass":
		tunnel(q.slice(0,5))
		return
	var f := frame_of(q,0.)
	f.origin.y=ground(f.origin)+.05
	var w: float=q[2]
	var d: float=q[3]
	rect(f,w,d)
	if t.restoring:return
	var kind := (number*7+3)%5
	var h := 2.05+.1*((number*3)%4)+(.12 if w*d>45. else 0.)
	var wall: Color=[Color("7d6a55"),Color("a9a497"),Color("8b8f8e"),Color("94604a"),Color("6b6258")][kind]
	var skin: String=["planks","brickw","steel_wall","brickw","planks"][kind]
	part(f,Vector3(0,-1.3,0),w+.06,1.45,d+.06,AGED,"stone")
	part(f,Vector3(0,.15,0),w,h-.15,d,wall,skin)
	var top := Color(q[5])
	if w*d>34. and minf(w,d)>3.6:
		var along := w>=d
		pitched(f if along else pos(f,0,0,0,PI*.5),maxf(w,d),minf(w,d),h,[Vector2(1,0),Vector2(0,minf(w,d)*.17)],{"wall":wall.to_html(false),"gable":wall.to_html(false),"fabric":skin,"verge":"7a766e"},top,.25)
	else:
		part(pos(f,0,h+.1,0).rotated_local(R,.055*(1 if number%2 else -1)),Vector3.ZERO,w+.35,.1,d+.45,top,"steel_wall")
	for s: int in [-1,1]:
		var g := pos(f,0,0,s*d*.5,0. if s>0 else PI)
		part(g,Vector3(w*(.18 if s>0 else -.2),.08,.0),.92,1.85,.07,wall.darkened(.3),"planks")
		if w>3.4:
			part(g,Vector3(-w*.24*s,1.12,.0),.78,.62,.07,FRAME)
			part(g,Vector3(-w*.24*s,1.17,.03),.66,.52,.05,GLASS,"enamel")

func red_tiles(outer: Array, inner: Array) -> void:
	# Patches of red slabs in the square, draped over the ground map.
	if t.restoring:return
	if not t.mats.has("alley_paving"):preload("res://game/streets/alley_paving.gd").new(t,1).surface_()
	var c := Vector2.ZERO
	for q: Array in outer:c += Vector2(q[0],q[1])/outer.size()
	for i in outer.size()-1:
		for k in 3:
			var corners_ := []
			for e: Vector2 in [Vector2(i,k),Vector2(i+1,k),Vector2(i+1,k+1),Vector2(i,k+1)]:
				var o: Array = outer[int(e.x)]
				var n: Array = inner[int(e.x)]
				corners_.append(Vector2(o[0],o[1]).lerp(Vector2(n[0],n[1]),e.y/3.))
			var b := batch("alley_paving",Vector3(corners_[0].x,0,corners_[0].y))
			var first: int = b.v.size()
			for p: Vector2 in corners_:
				b.v.append(Vector3(p.x,t.world.ground(p.x,p.y)+.034,p.y))
				b.n.append(U)
				b.t.append_array([1.,0.,0.,-1.])
				b.u.append(p-c)
				b.c.append(Color(0.,1.,0.,1.))
			for tri: Array in [[0,1,2],[0,2,3]]:
				var p: Vector3 = b.v[first+tri[0]]
				var turn := (b.v[first+tri[1]]-p).cross(b.v[first+tri[2]]-p).y
				if absf(turn)<1e-6:continue
				# Faces look up whichever way the outline runs.
				b.i.append_array([first+tri[0],first+tri[1],first+tri[2]] if turn<0. else [first+tri[0],first+tri[2],first+tri[1]])

func saplings(rows: Array) -> void:
	# Loose young pines a metre and a half high.
	if rows.is_empty():return
	var twig := StandardMaterial3D.new()
	twig.albedo_texture = load("res://tex/leaf_pine.png")
	twig.albedo_color = Color(1.5,1.52,1.3)
	twig.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	twig.alpha_scissor_threshold = .36
	twig.cull_mode = BaseMaterial3D.CULL_DISABLED
	twig.roughness = .8
	twig.metallic_specular = .2
	twig.backlight_enabled = true
	twig.backlight = Color(.2,.24,.1)
	t.mats.ag_pine = twig
	var xs := []
	for i in rows.size():
		var q: Array = rows[i]
		var size: float = q[2]
		xs.append(Transform3D(Basis(U,i*2.3).scaled(Vector3(size,size*(.9+.07*(i%4)),size)),t.gy(q[0],q[1])))
	t.many(t.shape(sapling),xs,[],120.)

func sapling() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	rod(Vector3(0,-.1,0),Vector3(.03,1.05,.02),.017,Color("8d6f52"),"planks",6,.006)
	# Few long shoots in open whorls: the path shows between them.
	for ring_: Array in [[.16,3,.5,.35],[.44,4,.54,.5],[.72,3,.44,.7]]:
		for j: int in ring_[1]:
			var turn: float = j*TAU/ring_[1]+ring_[0]*5.+rng.randf_range(-.45,.45)
			var out := Basis(U,turn).z
			var up: Vector3 = (out*cos(ring_[3])+U*sin(ring_[3])).normalized()
			spray(Vector3(.02,ring_[0]+rng.randf_range(-.08,.08),.01),up,out.cross(U),ring_[2]*rng.randf_range(.8,1.2),rng.randi()%4,1)
	spray(Vector3(.03,.86,.02),U,Basis(U,.7).x,.44,1,2)

func spray(root: Vector3, up: Vector3, side: Vector3, long: float, kind: int, sheets := 2) -> void:
	# One twig of the needle sheet or two crossed ones, the stalk at the root.
	var patch := Rect2(.5*(kind%2),.5*(kind>>1),.5,.495)
	for s: Vector3 in [side,up.cross(side)].slice(0,sheets):
		var a := s.normalized()*long*.42
		t.quad("ag_pine",root-a,root+a,root+a+up*long,root-a+up*long,Color.WHITE,patch)

func uncut(tufts: Array, anywhere := false) -> void:
	# Tall grass of the verges, the tuft and shader of Sovetskaya.
	if tufts.is_empty():return
	var blade := ShaderMaterial.new()
	blade.shader = load("res://game/sh/verge.gdshader")
	t.mats.ks_verge = blade
	var mesh: ArrayMesh = t.shape(tuft)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1957
	var squares := {}
	for i in range(0,tufts.size(),2):
		var p: Vector3 = t.gy(tufts[i],tufts[i+1])
		var lawn := true
		for near: Vector2 in ([] if anywhere else [Vector2(.7,0),Vector2(-.7,0),Vector2(0,.7),Vector2(0,-.7)]):
			var ground: Color = t.world.on(p.x+near.x,p.z+near.y)
			if ground.r>.12 or ground.g>.12 or ground.b>.35:lawn = false
		if not lawn:continue
		squares.get_or_add(Vector2i(floori(p.x/20.),floori(p.z/20.)),[]).append(p)
	for square: Vector2i in squares:
		var spots: Array = squares[square]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = spots.size()
		for i in spots.size():
			var size := rng.randf_range(.8,1.3)
			many.set_instance_transform(i,Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.8,1.15),size)),spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.visibility_range_end = 74.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)

func tuft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60319
	for i in 26:
		var f := Transform3D(Basis(U,i*2.399963),Vector3.ZERO)
		var h := rng.randf_range(.22,.46)
		var root := f*Vector3(0,-.05,rng.randf_range(.01,.36))
		var lean := f.basis.z*rng.randf_range(.04,.2)
		var side := f.basis.x*rng.randf_range(.004,.009)
		var tint := Color("5f7d35").lerp(Color("94a254"),rng.randf())
		var middle := root+lean*.35+U*h*.62
		var tip := root+lean+U*h
		t.quad("ks_verge",root-side,root+side,middle+side*.8,middle-side*.8,tint,Rect2(0,0,1,1))
		t.quad("ks_verge",middle-side*.8,middle+side*.8,tip+side*.15,tip-side*.15,tint,Rect2(0,0,1,1))

# Car wash at the corner of Korchagina: a thick blue roll along the eaves with
# the word on the street side and towards the lane. Panorama of 25 May 2025.
func wash(f: Transform3D, w: float, d: float, h: float) -> void:
	const BLUE := Color("2466c4")
	var x := w*.5+.12
	var z := d*.5+.12
	var y := h+.2
	if not t.restoring:
		for s: int in [-1,1]:
			rod(f*Vector3(-x,y,s*z),f*Vector3(x,y,s*z),.36,BLUE,"paint",12)
			rod(f*Vector3(s*x,y,-z),f*Vector3(s*x,y,z),.36,BLUE,"paint",12)
			for q: int in [-1,1]:t.box("paint",Transform3D(f.basis,f*Vector3(s*x,y-.3,q*z)),Vector3(.5,.6,.5),BLUE)
		# Pipe rail beside the wall that faces the lane.
		var g := side_of(f,w,d,1)
		for k in 4:rod(g*Vector3(-1.4+k*1.1,-.4,1.1),g*Vector3(-1.4+k*1.1,1.05,1.1),.028,IRON_POST,"enamel",6)
		for q: float in [.55,1.05]:rod(g*Vector3(-1.4,q,1.1),g*Vector3(1.9,q,1.1),.028,IRON_POST,"enamel",6)
		# Green refuse container by the corner.
		var c := pos(g,d*.5+1.3,0,.2)
		c.origin.y=ground(c.origin)
		part(c,Vector3(0,.12,0),1.25,1.1,1.05,Color("2f5a3c"),"enamel")
		part(c,Vector3(0,1.22,0),1.32,.09,1.12,Color("274a32"),"enamel")
	for q: Array in [[0,2.6,6.],[1,.6,5.4]]:
		letters("АВТОМОЙКА",pos(side_of(f,w,d,q[0]),q[1],y,.47),q[2],.46,Color("f1f3f4"),.03)

# Concrete lighting post on the lawn in front of the wash, with a steel strut.
func corner_post(p: Array) -> void:
	var foot := Vector3(p[0],ground(Vector3(p[0],0,p[1])),p[1])
	obstacle(foot,.16,8)
	if t.restoring:return
	rod(foot-U*.4,foot+U*8.6,.13,Color("bdb8ab"),"stone",8)
	rod(foot+Vector3(1.5,-.3,.6),foot+U*4.6,.07,IRON_POST,"enamel",6)
	rod(foot+U*8.5,foot+Vector3(-.9,8.9,.0),.035,ZINC,"enamel",6)
	t.box("enamel",Transform3D(Basis(),foot+Vector3(-1.1,8.84,0)),Vector3(.5,.12,.2),Color("d9dbd8"))

# Frame on a wall: x to the viewer's right, z outwards.
func side_of(f: Transform3D, w: float, d: float, side: int) -> Transform3D:
	match side:
		1:return pos(f,w*.5,0,0,PI*.5)
		2:return pos(f,0,0,-d*.5,PI)
		3:return pos(f,-w*.5,0,0,-PI*.5)
	return pos(f,0,0,d*.5)

func volume(v: Dictionary) -> void:
	var r: Array=v.rect
	var f := frame_of(r,float(v.y))
	var w: float=r[2]
	var d: float=r[3]
	var h: float=v.eaves
	rect(f,w,d)
	var wall := Color(v.wall)
	var top := Color(v.top)
	var verge := Color(v.get("verge","d6d5ce"))
	if not t.restoring:
		var base: Array=v.socle
		part(f,Vector3(0,-2.2,0),w+.12,2.2+float(base[0]),d+.12,Color(base[1]),"stone")
		part(f,Vector3(0,base[0],0),w,h-float(base[0]),d,wall,v.fabric)
		roofing(f,w,d,h,v,top,verge,wall)
		for q: Array in v.get("ovals",[]):oval(pos(side_of(f,w,d,q[0]),q[1],q[2],.025),q[3],q[4],Color(q[5]))
	for q: Array in v.get("panels",[]):
		part(pos(side_of(f,w,d,q[0]),q[1],q[2],float(q[5])*.5-.02),Vector3.ZERO,q[3],q[4],float(q[5])+.04,Color(q[6]),q[7] if q.size()>7 else "paint")
	for q: Array in v.get("belt",[]):
		part(f,Vector3(0,q[0],0),w+.05,q[1],d+.05,Color(q[2]),v.fabric)
	for q: Array in v.open:opening(pos(side_of(f,w,d,q[0]),q[1],q[2],_proud(v,q)),q)
	for q: Array in v.get("dormers",[]):
		if q.size()>2:
			if t.restoring:continue
			# Blind dark triangles sit half way up the slope.
			if str(q[2])=="dark":blind(pos(side_of(f,w,d,q[0]),q[1],h+float(v.rise)*.42,-d*.21),float(q[3]),float(q[4]),top)
			else:gablet(pos(side_of(f,w,d,q[0]),q[1],h+.2,.0),top)
			continue
		var g := pos(side_of(f,w,d,q[0]),q[1],h+1.05,-.6)
		part(g,Vector3(0,-.12,0),1.72,1.86,1.1,top.darkened(.12),"steel_wall")
		window_at(pos(g,0,.08,.55),1.3,1.42)
	for q: Array in v.get("steps",[]):
		flight(pos(side_of(f,w,d,q[0]),q[1],0,.02),q[2],q[3],maxi(1,roundi(float(q[4])/.16)),float(q[4])/maxi(1,roundi(float(q[4])/.16)),Color("9b978e"),float(q[4])>.5)
	# Letters are nodes of their own and also come back with the cached town.
	for q: Array in v.get("letters",[]):
		letters(q[5],pos(side_of(f,w,d,q[0]),q[1],float(q[2])+float(q[4])*.5,float(q[7])),q[3],q[4],Color(q[6]),.04)
	if v.has("wash"):wash(f,w,d,h)
	if v.has("porch"):porch(f,w,d,v.porch,float(base_of(v)))
	if t.restoring:return
	for q: Array in v.get("lean",[]):lean_to(pos(side_of(f,w,d,q[0]),q[1],q[2],0),q[3],q[4],Color(q[5]))
	for q: Array in v.get("vaults",[]):vault_canopy(pos(side_of(f,w,d,q[0]),q[1],q[2],0),q[3],q[4],Color(q[5]),Color(q[6]))
	for q: Array in v.get("boards",[]):board(pos(side_of(f,w,d,q[0]),q[1],q[2],.09),q[3],q[4],Color(q[5]),String(q[6]))

# An opening in a strip that stands proud of the wall moves out with it.
func _proud(v: Dictionary, q: Array) -> float:
	for p: Array in v.get("panels",[]):
		if int(p[0])==int(q[0]) and absf(float(q[1])-float(p[1]))<float(p[3])*.5+.1 and float(q[2])>=float(p[2])-.4 and float(q[2])<float(p[2])+float(p[4]):return float(p[5])
	return 0.

func opening(f: Transform3D, q: Array) -> void:
	var w: float=q[3]
	var h: float=q[4]
	var kind: String=q[5]
	var tint := Color(q[6]) if q.size()>6 and q[6] is String else Color("5b6470")
	match kind:
		"window":
			window_at(f,w,h)
			return
		"arch":
			window_at(f,w,h)
			fan(pos(f,0,h+.02,.01),w*.5,FRAME)
			return
	if t.restoring:return
	match kind:
		"archdoor":
			part(f,Vector3.ZERO,w+.2,h,.08,FRAME)
			part(f,Vector3(0,.04,.05),w,h-.04,.05,tint)
			part(f,Vector3(0,1.25,.09),w-.5,h-1.45,.02,GLASS,"enamel")
			fan(pos(f,0,h,.01),w*.5,FRAME)
		"glazing":window(f,w,h,int(q[6]),h*.72,SLATE,1.)
		"panes":window(f,w,h,int(q[6]),h*.72,FRAME,0.)
		"loggia":
			# Brick parapet below, pale slab edges, glazing between the piers.
			window(f,w,h,int(q[6]),h*.68,FRAME,0.)
			part(f,Vector3(0,-1.02,.02),w+.1,.9,.1,Color("a84f38"),"brickw")
			part(f,Vector3(0,-1.22,.05),w+.24,.2,.22,Color("c9c3b6"),"stone")
		"glassdoor":doors(f,w,h,2,tint)
		"doors":
			# Folded blue shutters beside the entrance.
			var n := maxi(2,roundi(w/1.05))
			for i in n:
				part(f,Vector3(w*((i+.5)/n-.5),0,.0),w/n-.03,h,.1+.02*(i%2),tint,"steel_wall")
		"door":
			part(f,Vector3(0,-.02,0),w+.16,h+.1,.07,FRAME)
			part(f,Vector3(0,0,.045),w,h,.05,tint)
			part(f,Vector3(w*.36,1.,.08),.05,.18,.05,ZINC,"enamel")
		"gate":
			part(f,Vector3.ZERO,w+.22,h+.11,.1,IRON_POST,"enamel")
			part(f,Vector3(0,.03,.06),w,h,.05,tint,"steel_wall")
			for x: float in [-.012,.012]:part(f,Vector3(x,.03,.09),.02,h,.02,tint.darkened(.35),"enamel")
			for s: int in [-1,1]:
				for y: float in [.35,h-.4]:part(f,Vector3(s*(w*.5-.05),y,.1),.16,.07,.05,IRON_POST,"enamel")
		"slider":
			# Hangar door hung on a rail, with a wicket in the leaf.
			part(f,Vector3.ZERO,w,h,.12,tint,"steel_wall")
			part(f,Vector3(0,0,.03),.07,h,.12,IRON_POST,"enamel")
			for s: int in [-1,1]:part(f,Vector3(s*w*.5,0,.03),.08,h,.12,IRON_POST,"enamel")
			rod(f*Vector3(-w*1.05,h+.12,.16),f*Vector3(w*.75,h+.12,.16),.07,IRON_POST,"enamel",7)
		"plate":
			part(f,Vector3.ZERO,w,h,.09,tint,"steel_wall")

# Half-round light above a window.
func fan(f: Transform3D, r: float, frame_: Color) -> void:
	if t.restoring:return
	const N := 10
	for i in N:
		var a := PI*i/N
		var b := PI*(i+1)/N
		var p := Vector2(cos(a),sin(a))
		var q := Vector2(cos(b),sin(b))
		var c := f*Vector3(0,0,.06)
		t.quad("enamel",c,f*Vector3(p.x*r,p.y*r,.06),f*Vector3(q.x*r,q.y*r,.06),c,GLASS,Rect2(0,0,.2,.2))
		var o := r+.09
		t.quad("paint",f*Vector3(p.x*r,p.y*r,.1),f*Vector3(p.x*o,p.y*o,.1),f*Vector3(q.x*o,q.y*o,.1),f*Vector3(q.x*r,q.y*r,.1),frame_,Rect2(0,0,.3,.1))
		t.quad("paint",f*Vector3(p.x*o,p.y*o,.1),f*Vector3(p.x*o,p.y*o,0),f*Vector3(q.x*o,q.y*o,0),f*Vector3(q.x*o,q.y*o,.1),frame_,Rect2(0,0,.3,.1))
	part(f,Vector3(0,.0,.08),.05,r,.03,frame_)

func roofing(f: Transform3D, w: float, d: float, h: float, v: Dictionary, top: Color, verge: Color, wall: Color) -> void:
	var spec := {"wall":v.wall,"gable":v.wall,"fabric":v.fabric,"verge":verge.to_html(false)}
	match String(v.roof):
		"flat":
			var cap := Color(v.get("coping","a9a9a4"))
			part(f,Vector3(0,h-.02,0),w-.3,.06,d-.3,top,"stone")
			for s: int in [-1,1]:
				part(f,Vector3(0,h-.05,s*(d*.5-.1)),w+.1,.42,.3,cap if v.has("coping") else wall.darkened(.06),"steel_wall" if v.has("coping") else v.fabric)
				part(f,Vector3(s*(w*.5-.1),h-.05,0),.3,.42,d+.1,cap if v.has("coping") else wall.darkened(.06),"steel_wall" if v.has("coping") else v.fabric)
				part(f,Vector3(0,h+.36,s*(d*.5-.1)),w+.2,.05,.42,cap,"enamel")
				part(f,Vector3(s*(w*.5-.1),h+.36,0),.42,.05,d+.2,cap,"enamel")
		"patch":
			# Lock-ups are roofed bay by bay with whatever their owners had.
			var n: int=v.bays
			var tones := ["8d8f8c","6f5a4e","5c6672","777168","a1a5a3","4f5a6b","84604c","696d6a"]
			var twice := v.has("double")
			var deep := d*.5 if twice else d
			for i in n:
				for s: int in ([-1,1] if twice else [1]):
					var g := pos(f,w*((i+.5)/n-.5),h+.06+dice.randf()*.07,s*deep*.5 if twice else 0.)
					g=g.rotated_local(R,.035*s)
					part(g,Vector3.ZERO,w/n+.02,.09,deep+.24,Color(tones[dice.randi()%tones.size()]),["steel_wall","stone","steel_wall"][dice.randi()%3])
		"shed":
			part(pos(f,0,h+.16,0).rotated_local(R,.06),Vector3.ZERO,w+.4,.14,d+.6,top,"steel_wall")
		"gable":pitched(f,w,d,h,[Vector2(1,0),Vector2(0,v.rise)],spec,top,.45)
		"gableend":pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(0,v.rise)],spec,top,.45)
		"gambrel":pitched(pos(f,0,0,0,-PI*.5),d,w,h,[Vector2(1,0),Vector2(.68,float(v.rise)*.62),Vector2(0,v.rise)],spec,top,.45)
		"hip":hipped(f,w,d,h,v.rise,top,verge,.5)
		"mansard":
			var x := w*.5+.35
			var z := d*.5+.35
			var i: float=v.inset
			var y0 := h-.02
			var y1 := h+float(v.rise)
			part(f,Vector3(0,h-.22,0),x*2.-.1,.22,z*2.-.1,verge)
			for s: int in [-1,1]:
				t.quad("steel_wall",f*Vector3(-s*x,y0,s*z),f*Vector3(s*x,y0,s*z),f*Vector3(s*(x-i),y1,s*(z-i)),f*Vector3(-s*(x-i),y1,s*(z-i)),top,Rect2(0,0,x*2.,v.rise))
				t.quad("steel_wall",f*Vector3(s*x,y0,s*z),f*Vector3(s*x,y0,-s*z),f*Vector3(s*(x-i),y1,-s*(z-i)),f*Vector3(s*(x-i),y1,s*(z-i)),top,Rect2(0,0,z*2.,v.rise))
			hipped(pos(f,0,y1-.12,0),(x-i)*2.,(z-i)*2.,0.,.9,top,top,.12)
		"vault","vaultx":
			var g := f if v.roof=="vault" else pos(f,0,0,0,PI*.5)
			var a := w if v.roof=="vault" else d
			var b := d if v.roof=="vault" else w
			barrel(g,a,b,h,v.rise,top)

# Quonset hangar: segments of ribbed sheet, both ends closed.
func barrel(f: Transform3D, w: float, d: float, h: float, rise: float, top: Color) -> void:
	const N := 14
	for i in N:
		var a := PI*i/N
		var b := PI*(i+1)/N
		var p := Vector2(cos(a)*w*.5,h+sin(a)*rise)
		var q := Vector2(cos(b)*w*.5,h+sin(b)*rise)
		var run := p.distance_to(q)
		var tone := top.lerp(top.darkened(.12),dice.randf())
		t.quad("steel_wall",f*Vector3(p.x,p.y,d*.5+.1),f*Vector3(p.x,p.y,-d*.5-.1),f*Vector3(q.x,q.y,-d*.5-.1),f*Vector3(q.x,q.y,d*.5+.1),tone,Rect2(0,i*run,d,run))
		for s: int in [-1,1]:
			var l := f*Vector3(q.x,h-.02,s*d*.5)
			var r := f*Vector3(p.x,h-.02,s*d*.5)
			var m := f*Vector3(p.x,p.y,s*d*.5)
			var n := f*Vector3(q.x,q.y,s*d*.5)
			var u := Rect2(q.x,0,p.x-q.x,maxf(p.y,q.y)-h)
			if s>0:t.quad("steel_wall",l,r,m,n,top.darkened(.06),u)
			else:t.quad("steel_wall",r,l,n,m,top.darkened(.06),u)

func oval(f: Transform3D, a: float, b: float, col: Color) -> void:
	const N := 20
	for i in range(0,N,2):
		var u := TAU*i/N
		var v := TAU*(i+1)/N
		var o := TAU*(i+2)/N
		t.quad("paint",f.origin,f*Vector3(cos(u)*a,sin(u)*b,0),f*Vector3(cos(v)*a,sin(v)*b,0),f*Vector3(cos(o)*a,sin(o)*b,0),col,Rect2(0,0,1,1))

# Glazed triangle with white frames standing in the slope of the roof.
func gablet(f: Transform3D, top: Color) -> void:
	const X := 1.75
	const Y := 1.9
	const BACK := -3.4
	var a := f*Vector3(-X,0,.15)
	var b := f*Vector3(X,0,.15)
	var c := f*Vector3(0,Y,.15)
	var e := f*Vector3(0,Y,BACK)
	t.quad("enamel",a,b,c,c,GLASS,Rect2(0,0,1,1))
	t.quad("steel_wall",b,f*Vector3(X,0,BACK),e,c,top,Rect2(0,0,3.5,2.6))
	t.quad("steel_wall",f*Vector3(-X,0,BACK),a,c,e,top,Rect2(0,0,3.5,2.6))
	var z := f.basis.z*.03
	for p: Array in [[a,b],[b,c],[c,a],[(a+b)*.5,c],[a.lerp(c,.45),b.lerp(c,.45)]]:rod(p[0]+z,p[1]+z,.075,FRAME,"enamel",6)

# Small dark triangle without glass, a pale vent in the middle.
func blind(f: Transform3D, x: float, y: float, top: Color) -> void:
	var back := -minf(3.4,y*2.3)
	var a := f*Vector3(-x,-.1,.1)
	var b := f*Vector3(x,-.1,.1)
	var c := f*Vector3(0,y,.1)
	var e := f*Vector3(0,y,back)
	var dark := Color("23262a")
	t.quad("enamel",a,b,c,c,dark,Rect2(0,0,1,1))
	t.quad("steel_wall",b,f*Vector3(x,-.1,back),e,c,top,Rect2(0,0,3.4,2.))
	t.quad("steel_wall",f*Vector3(-x,-.1,back),a,c,e,top,Rect2(0,0,3.4,2.))
	for p: Array in [[b,c],[c,a]]:rod(p[0],p[1],.05,dark,"enamel",6)
	part(f,Vector3(0,y*.28,.1),.26,.34,.04,Color("c9cbc8"),"enamel")

# Pole transformer: cabinets on a steel frame between two concrete stubs.
func mounted(q: Array) -> void:
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	for s: int in [-1,1]:obstacle(f*Vector3(s*.42,0,0),.16,8)
	if t.restoring:return
	var grey := Color("a9aca9")
	for s: int in [-1,1]:
		rod(f*Vector3(s*.42,-.6,0),f*Vector3(s*.42,2.,0),.13,Color("aaa79e"),"stone",8)
		rod(f*Vector3(s*.62,1.95,0),f*Vector3(s*.62,5.6,0),.045,grey.darkened(.25),"enamel",6)
		rod(f*Vector3(s*.42,1.,0),f*Vector3(s*1.25,1.98,0),.03,grey.darkened(.25),"enamel",5)
	part(f,Vector3(0,1.95,0),2.7,.08,1.2,grey.darkened(.3),"enamel")
	part(f,Vector3(0,2.03,.05),1.,1.35,.6,grey,"enamel")
	part(f,Vector3(0,2.14,.36),.44,1.1,.03,grey.lightened(.12),"enamel")
	part(f,Vector3(-.1,3.42,0),.95,1.15,.72,grey.darkened(.08),"enamel")
	for s: float in [2.75,3.95]:part(f,Vector3(.12,s,.385),.2,.18,.02,Color("d8b52c"),"enamel")
	part(f,Vector3(0,5.5,0),1.5,.1,.1,grey.darkened(.25),"enamel")
	for k in 3:
		rod(f*Vector3((k-1)*.28-.1,4.57,0),f*Vector3((k-1)*.28-.1,4.88,0),.045,Color("5a4038"),"enamel",6)
		rod(f*Vector3((k-1)*.55,5.6,0),f*Vector3((k-1)*.55,5.85,0),.045,Color("5a4038"),"enamel",6)

# ---------------------------------------------------------------- pale ground
# Crushed stone and dust of tools/works_belinskogo.py over the ground map, with
# the surface of the lower lanes. COLOR: cover, share of sand, place, wear.
func dust(q: Dictionary) -> void:
	if not t.mats.has("lane_worn"):
		var m := ShaderMaterial.new()
		m.shader=load("res://game/sh/lane_worn.gdshader")
		m.set_shader_parameter("mineral",load("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",load("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",load("res://tex/asphalt_02_h.jpg"))
		t.mats.lane_worn=m
	if t.restoring:return
	for s: Array in q.strips:
		var points: Array=s[0]
		var offs: Array=s[1]
		# Holes and patches lie a little above the strip under them.
		var lift := float(s[4]) if s.size()>4 else 0.
		var gnaw := .22 if s.size()>4 else 1.
		# Long steps would cut through the crowns of the crossings.
		if absf(points[1][0]-points[0][0])+absf(points[1][1]-points[0][1])>3.75:
			var fine_: Array=[points[0]]
			for i in range(1,points.size()):
				fine_.append([(points[i-1][0]+points[i][0])*.5,(points[i-1][1]+points[i][1])*.5])
				fine_.append(points[i])
			points=fine_
		var last: Array[Vector3]=[]
		for i in points.size():
			var a: Array=points[maxi(i-1,0)]
			var b: Array=points[mini(i+1,points.size()-1)]
			var side := -Vector2(b[0]-a[0],b[1]-a[1]).normalized().orthogonal()
			var now: Array[Vector3]=[]
			for k in offs.size():
				var o := float(offs[k])
				if lift>0.:o*=sqrt(maxf(.12,1.-pow(2.*i/(points.size()-1.)-1.,2.)))
				if k==0 or k==offs.size()-1:o+=(.35*sin(i*.7+k)+.25*sin(i*1.9))*gnaw
				var p := Vector2(points[i][0],points[i][1])+side*o
				now.append(t.gy(p.x,p.y)+U*(-.02 if k==0 or k==offs.size()-1 else .05)+U*lift)
			if i>0:
				for k in offs.size()-1:
					var c: Array[Color]=[]
					for e: Array in [[k+1,i-1],[k,i-1],[k,i],[k+1,i]]:
						var fade := minf(1.,minf(e[1],points.size()-1-e[1])/3.)
						c.append(Color(0. if e[0]==0 or e[0]==offs.size()-1 else fade,s[2][e[0]],float(e[0])/(offs.size()-1),s[3]))
					flat_(last[k+1],last[k],now[k],now[k+1],c)
			last=now
	for s: Array in q.yards:
		var nx: int=s[2]
		var nz: int=String(s[3]).length()/nx
		for j in nz-1:
			for i in nx-1:
				var v: Array[Vector3]=[]
				var c: Array[Color]=[]
				var most := 0.
				for e: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
					var k := float(String(s[3])[e[1]*nx+e[0]])/9.
					most=maxf(most,k)
					v.append(t.gy(float(s[0])+2.5*e[0],float(s[1])+2.5*e[1])+U*(.04 if k>.05 else -.02))
					c.append(Color(k,1.,.1,1.))
				if most>.05:flat_(v[3],v[2],v[1],v[0],[c[3],c[2],c[1],c[0]])

func flat_(a: Vector3, b: Vector3, c: Vector3, e: Vector3, tint: Array[Color]) -> void:
	if (b-a).cross(e-a).y<0.:
		var p := a
		a=b
		b=p
		p=c
		c=e
		e=p
		tint=[tint[1],tint[0],tint[3],tint[2]]
	t.quad("lane_worn",a,b,c,e,Color.WHITE,Rect2(0,0,1,1))
	var batch: Town.Batch=t.parts["lane_worn|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n := batch.c.size()
	for k in 4:batch.c[n-4+k]=tint[k]

func kerb(line: Array, col: Color) -> void:
	for i in line.size()-1:
		var a := Vector2(line[i][0],line[i][1])
		var b := Vector2(line[i+1][0],line[i+1][1])
		var n := maxi(1,ceili(a.distance_to(b)/2.))
		for j in n:
			var p: Vector3=t.gy(lerpf(a.x,b.x,float(j)/n),lerpf(a.y,b.y,float(j)/n))
			var q: Vector3=t.gy(lerpf(a.x,b.x,float(j+1)/n),lerpf(a.y,b.y,float(j+1)/n))
			var u := (q-p).normalized()
			var side := u.cross(U).normalized()
			var f := Transform3D(Basis(u,side.cross(u),side),(p+q)*.5)
			part(f,Vector3(0,-.12,0),p.distance_to(q)+.02,.27,.15,col,"stone")

func mast(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	var h: float=q[2]
	obstacle(p,.14,8)
	if t.restoring:return
	rod(p-U*.5,p+U*h,.09,Color("dfe1df"),"enamel",9,.055)
	if h>11.:return
	for s: int in [-1,1]:
		rod(p+U*(h-.05),p+Vector3(.95*s,h+.18,.3*s),.03,Color("dfe1df"),"enamel",6)
		part(Transform3D(Basis(U,-.3),p+Vector3(1.15*s,h+.13,.36*s)),Vector3.ZERO,.6,.09,.24,Color("c9ccca"),"enamel")

func lattice(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	var h: float=q[2]
	rect(Transform3D(Basis.IDENTITY,p),1.9,1.9)
	if t.restoring:return
	var steel := Color("b9bdbb")
	var at := func(k: int, y: float) -> Vector3:
		var r := lerpf(.95,.3,y/h)
		return p+Vector3(r*(1. if k in [0,3] else -1.),y,r*(1. if k<2 else -1.))
	const N := 12
	for k in 4:
		rod(at.call(k,-.4),at.call(k,h),.055,steel,"enamel",5)
		for i in N:
			var y := h*i/N
			var z := h*(i+1)/N
			rod(at.call(k,z),at.call((k+1)%4,z),.022,steel,"enamel",4)
			if (i+k)%2==0:rod(at.call(k,y),at.call((k+1)%4,z),.022,steel,"enamel",4)
			else:rod(at.call((k+1)%4,y),at.call(k,z),.022,steel,"enamel",4)
	for i in 6:
		var a := i*TAU/6.
		var g := Transform3D(Basis(U,a),p+Vector3(sin(a)*.75,h-1.2-1.5*(i%2),cos(a)*.75))
		part(g,Vector3.ZERO,.28,1.5,.14,Color("dfe1df"),"enamel")

func fuel(q: Dictionary) -> void:
	var f := frame_of(q.rect,0.)
	f.origin.y=ground(f.origin)
	var w: float=q.rect[2]
	var d: float=q.rect[3]
	var h: float=q.h
	var white := Color("eef0ee")
	var green := Color(q.get("tint","2f9a4b"))
	if q.has("board"):price_board(q.board,green)
	# The cached meshes look their material up by name, so it is needed every time.
	if not t.mats.has("soffit"):
		var lit := ShaderMaterial.new()
		lit.shader=preload("res://game/sh/soffit.gdshader")
		t.mats.soffit=lit
	for x: float in [-.3,.3]:t.small_lamp(f*Vector3(w*x,h-.5,0),.8)
	for x: float in [-.32,.32]:
		var c := pos(f,w*x,0,0)
		rect(c,.5,.5)
		rect(pos(c,2.6,0,0),1.1,.7)
		rect(pos(c,-2.6,0,0),1.1,.7)
		if t.restoring:continue
		part(c,Vector3(0,-.3,0),.45,h+.3,.45,white,"enamel")
		part(c,Vector3(0,-.4,0),8.,.55,1.3,Color("b9b8b1"),"stone")
		for s: int in [-1,1]:
			var g := pos(c,2.6*s,.15,0)
			part(g,Vector3.ZERO,.95,1.75,.55,white,"enamel")
			part(g,Vector3(0,1.75,0),1.05,.3,.62,green,"enamel")
			for k: int in [-1,1]:
				part(g,Vector3(0,1.05,.285*k),.62,.45,.02,Color("22282b"),"enamel")
				part(g,Vector3(0,.12,.285*k),.8,.34,.02,green,"enamel")
				rod(g*Vector3(.4,1.3,.33*k),g*Vector3(.46,.3,.42*k),.022,Color("1f2122"),"enamel",5)
	for k in 4 if String(q.word)!="" else 0:
		var s := side_of(f,w,d,k)
		letters(q.word,pos(s,0,h+.62,.16),6.4 if k%2==0 else 5.2,.72,Color("b3262d"),.05)
	if t.restoring:return
	part(f,Vector3(0,h,0),w-.1,.18,d-.1,Color("dfe2df"),"enamel")
	for i in 5:
		for s: float in [-.25,.25]:
			var g := pos(f,w*((i+.5)/5.-.5),h-.012,d*s)
			t.quad("soffit",g*Vector3(-.7,0,-.7),g*Vector3(.7,0,-.7),g*Vector3(.7,0,.7),g*Vector3(-.7,0,.7),Color.WHITE,Rect2(0,0,1.4,1.4))
	part(f,Vector3(0,h+.02,0),w+.16,1.62,d+.16,white,"enamel")
	part(f,Vector3(0,h+.02,0),w+.24,.34,d+.24,green,"enamel")
	part(f,Vector3(0,h+1.44,0),w+.24,.22,d+.24,green,"enamel")

# Price board at the road, its panels are left empty.
func price_board(r: Array, col: Color) -> void:
	var f := frame_of([r[0],r[1],1.,1.,r[2]],0.)
	f.origin.y=ground(f.origin)
	rect(f,1.7,.4)
	if t.restoring:return
	part(f,Vector3(0,-.4,0),1.7,4.9,.32,col,"enamel")
	for i in 4:part(f,Vector3(0,.7+.82*i,0),1.46,.68,.36,Color("e9ecec"),"enamel")

func lean_to(f: Transform3D, w: float, d: float, top: Color) -> void:
	var x := w*.5
	var a := f*Vector3(-x,0,d)
	var b := f*Vector3(x,0,d)
	var c := f*Vector3(x-.5,.95,.02)
	var e := f*Vector3(-x+.5,.95,.02)
	t.quad("steel_wall",a,b,c,e,top,Rect2(0,0,w,d))
	t.quad("paint",b-U*.1,a-U*.1,e-U*.1,c-U*.1,top.lightened(.3),Rect2(0,0,w,d))
	t.quad("paint",a-U*.1,b-U*.1,b,a,top.darkened(.2),Rect2(0,0,w,.1))
	t.quad("steel_wall",b,f*Vector3(x,0,.02),c,c,top,Rect2(0,0,d,.9))
	t.quad("steel_wall",f*Vector3(-x,0,.02),a,e,e,top,Rect2(0,0,d,.9))
	for s: int in [-1,1]:
		rod(f*Vector3(s*(x-.25),-.6,.05),f*Vector3(s*(x-.25),-.08,d-.2),.03,IRON_POST,"enamel",6)

func vault_canopy(f: Transform3D, w: float, d: float, top: Color, face: Color) -> void:
	const N := 8
	for i in N:
		var a := PI*i/N
		var b := PI*(i+1)/N
		var p := Vector2(cos(a)*w*.5,sin(a)*w*.36)
		var q := Vector2(cos(b)*w*.5,sin(b)*w*.36)
		t.quad("enamel",f*Vector3(p.x,p.y,d),f*Vector3(p.x,p.y,0),f*Vector3(q.x,q.y,0),f*Vector3(q.x,q.y,d),top,Rect2(0,0,d,.5))
		t.quad("enamel",f*Vector3(p.x,p.y,0),f*Vector3(p.x,p.y,d),f*Vector3(q.x,q.y,d),f*Vector3(q.x,q.y,0),top.darkened(.2),Rect2(0,0,d,.5))
		var c := f*Vector3(0,0,d)
		t.quad("enamel",c,f*Vector3(p.x,p.y,d),f*Vector3(q.x,q.y,d),c,face,Rect2(0,0,.5,.5))
	part(f,Vector3(0,-.12,d-.05),w+.05,.14,.12,top.darkened(.1),"enamel")
	for s: int in [-1,1]:rod(f*Vector3(s*w*.47,-2.75,d-.12),f*Vector3(s*w*.47,0,d-.12),.045,IRON_POST,"enamel",7)

# The lettering of the banners cannot be read on the pictures: plain bands only.
func board(f: Transform3D, w: float, h: float, col: Color, accent: String) -> void:
	part(f,Vector3(0,-.05,-.04),w+.1,h+.1,.05,ZINC,"enamel")
	part(f,Vector3.ZERO,w,h,.04,col)
	if accent=="":return
	var c := Color(accent)
	if w>6.:
		part(f,Vector3(-w*.44,.06,.03),w*.1,h-.12,.02,c)
		part(f,Vector3(w*.29,.06,.03),w*.4,h-.12,.02,c)
		for y: float in [.3,.62]:part(f,Vector3(-w*.13,h*y,.03),w*.44,h*.16,.02,c)
		for i in 3:part(f,Vector3(w*(.17+.115*i),h*.24,.05),w*.075,h*.5,.02,col)
	else:
		for y: float in [.25,.58]:part(f,Vector3(0,h*y,.03),w*.76,h*.17,.02,c)

func gatehouse(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)+.1
	var w: float=r[2]
	var d: float=r[3]
	var h: float=r[5]
	rect(f,w,d)
	if not t.restoring:
		part(f,Vector3(0,-1.4,0),w+.1,1.5,d+.1,AGED,"stone")
		part(f,Vector3(0,.1,0),w,h-.1,d,Color(r[6]),"siding_wall")
		hipped(f,w,d,h,.85,Color(r[7]),Color("d9d9d3"),.35)
		part(f,Vector3(w*.5+.02,.12,-.5),.07,2.05,.9,Color("6b7074"))
	window_at(pos(f,0,1.1,d*.5),1.5,1.1)
	window_at(pos(f,-w*.5,1.1,0,-PI*.5),1.2,1.1)

func arch(a: Dictionary) -> void:
	var l: Vector3=t.gy(a.b[0],a.b[1])
	var r: Vector3=t.gy(a.a[0],a.a[1])
	for p in [l,r]:obstacle(p,.14,8)
	var h: float=a.h
	var y := maxf(l.y,r.y)+h
	if not t.restoring:
		for p in [l,r]:rod(p-U*.4,Vector3(p.x,y+1.2,p.z),.085,IRON_POST,"enamel",9)
	var flat_ := Vector3(r.x-l.x,0,r.z-l.z)
	var w := flat_.length()
	var axis := flat_/w
	# The words face the road.
	var f := Transform3D(Basis(axis,U,axis.cross(U)),Vector3((l.x+r.x)*.5,y,(l.z+r.z)*.5))
	if f.basis.z.dot(Vector3(.755,0,-.656))<0.:f=pos(f,0,0,0,PI)
	letters(a.small,pos(f,0,1.26,.14),1.7,.24,Color("8c2a20"),.03)
	letters(a.word,pos(f,0,.55,.08),w+.1,.62,Color("a8281f"),.05)
	letters(a.word,pos(f,0,.55,-.08,PI),w+.1,.62,Color("a8281f"),.05)
	if t.restoring:return
	part(f,Vector3.ZERO,w+.5,1.1,.12,Color("5d7a35"),"enamel")
	# Cut-out of fruit above the board.
	for i in 7:
		var x := (i-3)*.44
		ball(f*Vector3(x,1.18+.52*cos(x*.95),0),Vector3(.36,.33,.12),[Color("b3352b"),Color("d2832c"),Color("6d8f34")][i%3],"enamel",12)
	part(f,Vector3(0,1.08,.09),2.5,.36,.06,Color("d9cf9a"),"enamel")

func shelter(q: Dictionary) -> void:
	var f := frame_of(q.rect,0.)
	f.origin.y=ground(f.origin)
	var w: float=q.rect[2]
	var d: float=q.rect[3]
	var h: float=q.h
	var tint := Color(q.c)
	for s: int in [-1,1]:
		for i in 4:
			var p := f*Vector3(w*(i/3.-.5)*.94,0,s*(d*.5-.2))
			p.y=ground(p)
			obstacle(p,.09,6)
			if not t.restoring:rod(p-U*.3,Vector3(p.x,f.origin.y+h,p.z),.07,IRON_POST,"enamel",7)
	if t.restoring:return
	for i in 8:
		var u := i/8.
		var v := (i+1)/8.
		var a := Vector2((u-.5)*(d+.6),h+sin(u*PI)*float(q.get("rise",1.5)))
		var b := Vector2((v-.5)*(d+.6),h+sin(v*PI)*float(q.get("rise",1.5)))
		t.quad("steel_wall",f*Vector3(w*.5,a.y,a.x),f*Vector3(-w*.5,a.y,a.x),f*Vector3(-w*.5,b.y,b.x),f*Vector3(w*.5,b.y,b.x),tint,Rect2(0,0,w,1.3))
		t.quad("steel_wall",f*Vector3(-w*.5,a.y,a.x),f*Vector3(w*.5,a.y,a.x),f*Vector3(w*.5,b.y,b.x),f*Vector3(-w*.5,b.y,b.x),tint.darkened(.25),Rect2(0,0,w,1.3))
		for k in 4:rod(f*Vector3(w*(k/3.-.5)*.94,a.y-.08,a.x),f*Vector3(w*(k/3.-.5)*.94,b.y-.08,b.x),.045,IRON_POST,"enamel",6)
	for k in 4:rod(f*Vector3(w*(k/3.-.5)*.94,h,-d*.5),f*Vector3(w*(k/3.-.5)*.94,h,d*.5),.04,IRON_POST,"enamel",6)

# Concrete poles with a crossarm and four wires sagging between them.
func power_line(points: Array) -> void:
	var tops: Array[Transform3D]=[]
	for i in points.size():
		var p: Vector3=t.gy(points[i][0],points[i][1])
		var a: Array=points[maxi(i-1,0)]
		var b: Array=points[mini(i+1,points.size()-1)]
		var along := Vector3(b[0]-a[0],0,b[1]-a[1]).normalized()
		var f := Transform3D(Basis(along.cross(U).normalized(),U,-along),p)
		obstacle(p,.17,8)
		tops.append(f)
		if t.restoring:continue
		rod(p-U*.6,p+U*9.1,.16,Color("aaa79e"),"stone",8,.095)
		part(f,Vector3(0,8.45,.1),1.9,.09,.09,ZINC,"enamel")
		for x: float in [-.86,-.3,.3,.86]:rod(f*Vector3(x,8.54,.1),f*Vector3(x,8.72,.1),.035,Color("d8dad6"),"enamel",6)
	if t.restoring:return
	for i in tops.size()-1:
		for x: float in [-.86,-.3,.3,.86]:
			var a := tops[i]*Vector3(x,8.7,.1)
			var b := tops[i+1]*Vector3(x,8.7,.1)
			var last := a
			for k in range(1,6):
				var q := a.lerp(b,k/5.)-U*(4.*.62*(k/5.)*(1.-k/5.))
				rod(last,q,.011,Color("2b2c2e"),"enamel",3,-1.,false)
				last=q

func fence(item: Dictionary) -> void:
	precast=item.kind in ["slab","relief"]
	super(item)
	precast=false

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	match kind:
		"slab":
			# Two precast slabs between the posts, stained along the ground.
			var tone := col.lerp(col.darkened(.13),dice.randf())
			part(f,Vector3(0,-.6,0),w+.1,.72,.16,col.darkened(.28),"stone")
			part(f,Vector3(0,.12,0),w+.06,h*.5-.13,.1,tone.darkened(.05),"stone")
			part(f,Vector3(0,h*.5,0),w+.06,h*.5,.1,tone,"stone")
		"relief":
			# Cast slab with rows of flat pyramids between a frame, both faces.
			var tone := col.lerp(col.darkened(.09),dice.randf())
			part(f,Vector3(0,-.6,0),w+.1,.72,.16,col.darkened(.3),"stone")
			part(f,Vector3(0,.12,0),w+.06,h-.12,.08,tone,"plaster")
			part(f,Vector3(0,h-.1,0),w+.06,.1,.17,post,"plaster")
			var high := h-.34
			var cols := maxi(2,roundi(w/.52))
			var rows := maxi(2,roundi(high/.48))
			var a := w/cols
			var b := high/rows
			for face: int in [1,-1]:
				for i in cols:
					for j in rows:
						var x := -w*.5+a*(i+.5)
						var y := .18+b*(j+.5)
						# Splashed earth on the lowest row.
						var hue := tone.lerp(Color("a58e6c"),.34 if j==0 else 0.)
						var top := f*Vector3(face*x,y,face*.15)
						var ring: Array[Vector3]=[]
						for e: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
							ring.append(f*Vector3(face*(x+e.x*a*.48),y+e.y*b*.48,face*.042))
						for k in 4:t.quad("plaster",ring[k],ring[(k+1)%4],top,top,hue,Rect2(0,0,a,b*.5))
		"rails":
			for y: float in [.2,h-.08]:part(f,Vector3(0,y,0),w+.04,.05,.04,col,"enamel")
			var n := maxi(3,roundi(w/.2))
			for i in n:part(f,Vector3(w*((i+.5)/n-.5),.2,0),.022,h-.28,.022,col,"enamel")
		_:super(f,w,h,kind,col,post)

func pillar(p: Vector3, axis: Basis, h: float, col: Color, stout: bool) -> void:
	# Precast posts are slim and carry no cap.
	if precast:part(Transform3D(axis,p),Vector3(0,-.6,0),.2,h+.68,.2,col,"stone")
	else:super(p,axis,h,col,stout)
