extends "res://game/streets/agadullina.gd"
## Bondarenko: details of the houses seen from the street in May 2025. Plans,
## fences and planting come from tools/bondarenko.py.
const RED_TRIM := Color("8e3f2c")
const BROWN_WOOD := Color("4a322c")
const SILL_CREAM := Color("e3ddcf")
var brown := false

func finish() -> void:
	super()
	var set_: Dictionary=t.d.rows.bondarenko
	for q: Array in set_.get("tiles",[]):tiles(q)
	for line: Array in t.d.rows.get("northeast",{}).get("wires",[]):power_line(line)
	uncut(t.d.rows.get("northeast",{}).get("grass",[]))
	materials(1127)
	firs(set_.get("firs",[]))
	thickets(set_.get("thickets",[])+t.d.rows.get("northeast",{}).get("thickets",[]))
	for q: Array in t.d.rows.get("northeast",{}).get("ruts",[]):rut(q[0],q[1])
	upper().finish()

# Verkhnyaya, Rabochaya and Nagornaya have a lighter builder of their own.
var lanes_: Object

func upper() -> Object:
	if lanes_==null:lanes_=preload("res://game/streets/upper_lanes.gd").new(t,230)
	return lanes_

func volume(v: Dictionary) -> void:
	if v.has("lite"):upper().house(v)
	else:super(v)

# Strip of crushed stone in a wheel track, laid over the ground map.
func rut(points: Array, width: float) -> void:
	if not t.mats.has("lane_gravel"):
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/lane_gravel.gdshader")
		m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
		t.mats.lane_gravel=m
	if t.restoring:return
	var before: Array[Vector3]=[]
	for i in points.size():
		var p := Vector2(points[i][0],points[i][1])
		var a: Array=points[maxi(i-1,0)]
		var b: Array=points[mini(i+1,points.size()-1)]
		var side := Vector2(b[0]-a[0],b[1]-a[1]).normalized().orthogonal()
		var half := width*.5*(1.+.09*sin(i*.9)+.07*sin(i*2.3))
		var row: Array[Vector3]=[]
		for k: Array in [[-1.,-.03],[-.6,.03],[.6,.03],[1.,-.03]]:
			var q: Vector2 = p+side*float(k[0])*half
			row.append(t.gy(q.x,q.y)+U*k[1])
		if i>0:
			for k in 3:
				t.quad("lane_gravel",before[k+1],before[k],row[k],row[k+1],Color.WHITE,Rect2(0,0,1,1))
				var batch_: Town.Batch=t.parts["lane_gravel|%d|%d"%[floori(before[k+1].x/Town.TILE),floori(before[k+1].z/Town.TILE)]]
				var n := batch_.c.size()
				var l := 0. if k==0 else 1.
				var r := 0. if k==2 else 1.
				for e: Array in [[4,r],[3,l],[2,l],[1,r]]:batch_.c[n-e[0]]=Color(e[1],0,0)
		before=row

# Rust and blue spruces: the trees of the park with another needle colour.
# x, z, size, tone, 1 when the lower boughs are gone.
func firs(rows: Array) -> void:
	var owner_: Node=t.get_parent()
	if rows.is_empty() or owner_==null or not "flora" in owner_:return
	var flora: Flora=owner_.flora
	if flora.meshes.size()<=2*Flora.VARS:return
	var groups := {}
	for q: Array in rows:
		var p: Vector3=t.gy(q[0],q[1])
		var key := "%s%d"%[q[3],absi(hash(Vector2i(roundi(p.x*20.),roundi(p.z*20.))))%Flora.VARS]
		groups.get_or_add(key,[]).append([p-U*.1,q[2],q[4]])
		obstacle(p,.12+.1*float(q[2]),6)
	for key: String in groups:
		var rust := key.begins_with("rust")
		var tint := Color(1.06,.99,.79) if rust else Color(.5,.68,.86)
		for lod in 2:
			var mesh: ArrayMesh=flora.meshes[2*Flora.VARS+int(key.right(1))][lod].duplicate()
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as ShaderMaterial
				if m==null:continue
				m=m.duplicate()
				if m.shader.resource_path.ends_with("leaf.gdshader"):m.set_shader_parameter("tint",tint)
				if lod==1:m.set_shader_parameter("far_fade",Vector2(230,250))
				mesh.surface_set_material(i,m)
			var many := MultiMesh.new()
			many.transform_format=MultiMesh.TRANSFORM_3D
			many.use_custom_data=true
			many.mesh=mesh
			many.instance_count=groups[key].size()
			for i in many.instance_count:
				var q: Array=groups[key][i]
				var s: float=q[1]
				var hue := dice.randf()
				many.set_instance_transform(i,Transform3D(Basis(U,dice.randf()*TAU).scaled(Vector3(s*1.05,s,s*1.05)),q[0]))
				many.set_instance_custom_data(i,Color(hue,2*Flora.VARS,1.,2. if int(q[2]) else 0.))
			var node := MultiMeshInstance3D.new()
			node.multimesh=many
			node.visibility_range_end=40. if lod==0 else 252.
			t.add_child(node)

# Leafy growth from the ground up: x, z, reach, height.
func thickets(rows: Array) -> void:
	if rows.is_empty() or t.hedge==null:return
	var mesh: ArrayMesh=t.hedge.sprays[0].duplicate()
	var m: ShaderMaterial=mesh.surface_get_material(0).duplicate()
	m.set_shader_parameter("tint",Color(.98,1.02,.15))
	mesh.surface_set_material(0,m)
	var shoots := []
	for q: Array in rows:
		var p: Vector3=t.gy(q[0],q[1])
		var r: float=q[2]
		var h: float=q[3]
		obstacle(p,minf(r*.45,.8),8)
		var tiers := maxi(2,roundi(h/.8))
		for i in tiers:
			var k := float(i)/tiers
			var reach := r*sqrt(maxf(.05,1.-pow(k,2.4)))*(.8+.2*minf(1.,k*4.))
			var n := maxi(2,roundi(reach*4.2))
			for j in n+int(reach>1.3)*3:
				var inner := j>=n
				var a := (j+dice.randf_range(-.35,.35))*TAU/(3 if inner else n)+i*1.1
				var at := p+Vector3(cos(a),0,sin(a))*(reach*(.4 if inner else dice.randf_range(.75,1.12)))
				at.y=(t.gy(at.x,at.z).y if i==0 else p.y+k*h+dice.randf_range(-.25,.25))-.08
				var s := dice.randf_range(.95,1.35)*(.55 if h<.6 else 1.)
				shoots.append(Transform3D(Basis(U,dice.randf()*TAU).scaled(Vector3(s,s,s)),at))
	t.many(mesh,shoots,[],190.)

# Forecourt tiles laid over the ground: two ends, half the width, colour.
func tiles(q: Array) -> void:
	if not t.mats.has("forecourt"):
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/forecourt.gdshader")
		m.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/concrete_wall_006_n.jpg"))
		m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
		m.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
		t.mats.forecourt=m
	if t.restoring:return
	var a := Vector2(q[0][0],q[0][1])
	var b := Vector2(q[1][0],q[1][1])
	var u := (b-a).normalized()
	for s: int in [-1,1]:
		# Kerb stones hold both sides.
		var edge := u.orthogonal()*s*(float(q[2])+.09)
		var from: Vector3=t.gy(a.x+edge.x,a.y+edge.y)
		var to: Vector3=t.gy(b.x+edge.x,b.y+edge.y)
		var stones := maxi(1,ceili(from.distance_to(to)))
		var out: Vector3=Vector3(edge.x,0,edge.y).normalized()*.08
		for j in stones:
			# One shade per stone, the forecourt material sinks them under the snow.
			var p: Vector3=from.lerp(to,float(j)/stones)
			var e: Vector3=from.lerp(to,(j+1.)/stones)
			p.y=ground(p)+.09
			e.y=ground(e)+.09
			var tone := Color("aaa69e") if j%2 else Color("b8b3a9")
			for w: int in [-1,1]:
				var lo: Vector3=p+out*w
				var hi: Vector3=e+out*w
				if (hi-lo).cross(U).dot(out*w)<0.:
					lo=e+out*w
					hi=p+out*w
				t.quad("forecourt",lo-U*.34,hi-U*.34,hi,lo,tone,Rect2(.1,.05,0,0))
			if (e-p).cross(out).y>0.:t.quad("forecourt",p-out,e-out,e+out,p+out,tone,Rect2(.1,.05,0,0))
			else:t.quad("forecourt",p+out,e+out,e-out,p-out,tone,Rect2(.1,.05,0,0))
	var v := Vector2(-u.y,u.x)
	var n := ceili(a.distance_to(b)/.8)
	var m := ceili(float(q[2])*2./.8)
	var du := a.distance_to(b)/n
	var dv := float(q[2])*2./m
	var at := func(i: int,j: int) -> Vector3:
		var p := a+u*(i*du)+v*(j*dv-float(q[2]))
		return t.gy(p.x,p.y)+U*.045
	for i in n:
		for j in m:
			t.quad("forecourt",at.call(i,j),at.call(i,j+1),at.call(i+1,j+1),at.call(i+1,j),Color(q[3]),Rect2(j*dv,i*du,dv,du))

# Brown caps on the brick posts of number 2 only, over the pale ones of the row.
func pillar(p: Vector3, axis: Basis, h: float, col: Color, stout: bool) -> void:
	super(p,axis,h,col,stout)
	if not stout or not col.is_equal_approx(Color("8f5a47")):return
	var f := Transform3D(axis,p+U*(h+.17))
	for i in 4:
		var q := pos(f,0,0,0,i*PI*.5)
		var peak := f*Vector3(0,.25,0)
		t.quad("enamel",q*Vector3(-.3,0,.3),q*Vector3(.3,0,.3),peak,peak,Color("5a3f36"),Rect2(0,0,.5,.3))

# Tall gable in the plane of the front, wider roof behind it.
func tall_dormer(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var h: float=spec.eaves
	var g := pos(f,-.5,0,d*.5+.06)
	var up := {"wall":spec.wall,"gable":spec.wall,"fabric":"brickw","verge":"5f666a"}
	if not t.restoring:
		part(g,Vector3(0,h-.6,-2.),4.1,2.75,4.1,Color(spec.wall),"brickw")
		pitched(pos(g,0,0,-2.6,-PI*.5),5.3,4.1,h+2.1,[Vector2(1,0),Vector2(0,1.75)],up,Color(spec.top),.42)
	window_at(pos(g,.1,h+.35,.06),2.1,1.45)
	window_at(pos(g,.1,1.35,-.02),1.35,1.45)
	window_at(pos(f,5.1,1.45,d*.5),1.4,1.5)

# Boxed attic light with claret sheets on the slope towards the crossing.
func claret_dormer(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var h: float=spec.eaves
	var rise: float=spec.rise
	for s: int in [-1,1]:
		var g := pos(f,s*w*.28,h+rise*.3,1.5,s*PI*.5)
		if not t.restoring:
			part(g,Vector3(0,-.5,0),3.2,2.25,3.,Color("8c2a2e"),"steel_wall")
			part(g,Vector3(0,1.75,.2),3.8,.12,3.7,Color(spec.top),"steel_wall")
			part(g,Vector3(0,-.1,1.49),2.9,1.75,.08,Color("dcd8cc"),"plaster")
		window_at(pos(g,0,.1,1.56),1.9,1.2)

# Red courses, red window frames and a large attic window in the south gable.
func red_courses(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var red := Color("a34f3a")
	var h: float=spec.eaves
	var g := pos(f,-w*.5,0,0,-PI*.5)
	if not t.restoring:
		for y: float in [2.45,h-.05]:part(g,Vector3(0,y,.0),d+.06,.16,.08,red,"brickw")
		part(g,Vector3(0,h+.62,.02),1.5,2.12,.1,red,"brickw")
		part(g,Vector3(1.35,.78,.02),1.3,1.05,.1,red,"brickw")
	window_at(pos(g,0,h+.82,.08),1.08,1.7)
	window_at(pos(g,1.35,.95,.08),.95,.72)

# Two windows and a skylight cut by the slope over an open workshop door.
func workshop(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,0,d*.5)
	for x: float in [-3.9,-.8]:window_at(pos(g,x,5.5,0),1.25,1.6)
	window_at(pos(g,-.6,1.7,0),1.15,1.8)
	window_at(pos(g,-6.2,1.7,0),1.3,1.6)
	# Lower wing, its roof goes on from the left slope.
	var wing := pos(f,-w*.5-3.05,0,-.3)
	body(wing,6.1,d-.6,3.4,{"wall":spec.wall,"fabric":"brickw"})
	if t.restoring:return
	var e := w*.5-.2
	var top_ := Color(spec.top)
	var z0 := -d*.5-.4
	var z1 := d*.5+.3
	t.quad("steel_wall",f*Vector3(-e-6.7,3.35,z1),f*Vector3(-e,5.3,z1),f*Vector3(-e,5.3,z0),f*Vector3(-e-6.7,3.35,z0),top_,Rect2(0,0,7.,d))
	t.quad("brickw",f*Vector3(-w*.5-6.1,3.38,d*.5-.6),f*Vector3(-w*.5,3.38,d*.5-.6),f*Vector3(-w*.5,5.2,d*.5-.6),f*Vector3(-w*.5-6.1,3.42,d*.5-.6),Color(spec.wall),Rect2(0,0,6.1,1.8))
	rod(f*Vector3(-e-6.7,3.35,z1),f*Vector3(-e,5.3,z1),.08,Color(spec.verge),"enamel",6)
	part(g,Vector3(4.6,-.3,0),3.7,3.35,.09,Color("e4e4de"))
	part(g,Vector3(4.6,-.3,.03),3.3,3.15,.08,Color("1d1c1c"),"paint")
	var c := g*Vector3(4.3,5.2,.07)
	var glass_ := g*Vector3(4.3,7.1,.07)
	t.quad("paint",g*Vector3(4.1,5.05,.05),g*Vector3(7.3,5.05,.05),g*Vector3(4.1,7.45,.05),g*Vector3(4.1,7.45,.05),Color("e4e4de"),Rect2(0,0,3.,2.))
	t.quad("enamel",c,g*Vector3(6.8,5.2,.07),glass_,glass_,GLASS,Rect2(0,0,1.,1.))
	part(g,Vector3(5.2,5.2,.07),.07,1.25,.04,Color("e4e4de"))

func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	brown=String(spec.get("bon",""))=="n2"
	super(f,w,d,spec)
	if spec.has("strips"):strips(f,w,d,spec)
	match String(spec.get("bon","")):
		"n2":orange_house(f,w,d,spec)
		"n8":timbers(f,w,d,spec)
		"n9":stone_house(f,w,d,spec)
		"corner":brick_corner(f,w,d,spec)
		"n567":workshop(f,w,d,spec)
		"may9":tall_dormer(f,w,d,spec)
		"navy2":claret_dormer(f,w,d,spec)
		"navy6":red_courses(f,w,d,spec)
	brown=false

func window_at(f: Transform3D, w: float, h: float) -> void:
	if not brown:
		super(f,w,h)
		return
	part(f,Vector3(0,-.1,.012),w+.24,h+.2,.058,BROWN_WOOD)
	t.blocks.room(f.translated_local(B*.052),w,h)
	part(f,Vector3(0,-.1,.09),w+.24,.05,.2,BROWN_WOOD,"enamel")

# No pale gutter runs across the gable of number 2.
func drain(f: Transform3D, w: float, d: float, h: float, side: int) -> void:
	if not brown:super(f,w,d,h,side)

# Brown surround and a pale plate below the sill.
func brown_window(f: Transform3D, w: float, h: float, plate := true) -> void:
	window_at(f,w,h)
	if plate:part(f,Vector3(0,-.95,.0),w+.1,.78,.07,SILL_CREAM,"plaster")

func orange_house(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var face := pos(f,0,0,d*.5)
	var wall := Color(spec.wall)
	var h: float=spec.eaves
	var rise: float=spec.rise
	if not t.restoring:
		# The right two thirds stand forward and climb under the eaves.
		part(face,Vector3(2.05,.41,.1),w-4.1,h-.5,.55,wall,"brickw")
		part(face,Vector3(-1.,h-.1,.1),4.2,rise*(1.-3.2/(w*.5)),.55,wall,"brickw")
		for s: int in [-1,1]:
			for k in 3:
				var x := w*.5-.35-k*.42
				rod(face*Vector3(s*x,h-.1+k*.3,.12),face*Vector3(s*(x-.12),h+.3+k*.3,.62),.05,BROWN_WOOD,"enamel",5)
	for s: int in [-1,1]:
		for i in 3:part(pos(f,s*w*.5,0,0,s*PI*.5),Vector3(d*((i+.5)/3.-.5)*.9,3.05,0),1.5,.8,.07,SILL_CREAM,"plaster")
	brown_window(pos(face,-w*.5+2.1,4.05,0),1.15,1.5,false)
	for y: float in [4.05,6.95]:brown_window(pos(face,-.7,y,.38),1.,1.42)
	for x: float in [2.1,4.5]:brown_window(pos(face,x,4.05,.38),1.,1.42)
	# Long porch: glazed corner on the left, open steps on the right.
	lean_to(pos(face,0,3.05,.3),w+.5,2.7,Color(spec.top))
	if not t.restoring:
		part(face,Vector3(-w*.5+2.6,-1.2,1.5),5.1,2.45,2.4,wall,"brickw")
		part(face,Vector3(2.4,-1.2,1.5),7.8,1.65,2.4,Color("8b7768"),"stone")
	for i in 3:brown_window(pos(face,-w*.5+.95+i*1.65,1.4,2.7),1.4,1.42,false)
	brown_window(pos(face,-w*.5+.05,1.4,1.5,-PI*.5),1.7,1.42,false)
	brown_window(pos(face,-.4,1.35,.4),1.9,1.5,false)
	brown_window(pos(face,2.6,1.35,.4),1.6,1.5,false)
	if not t.restoring:
		part(face,Vector3(.95,.45,.42),1.05,2.15,.08,BROWN_WOOD)
		for x: float in [-1.3,1.4,4.2,6.2]:part(face,Vector3(x,.4,2.55),.17,2.75,.17,BROWN_WOOD,"planks")
		for y: float in [.62,1.32]:part(face,Vector3(2.8,y,2.58),2.7,.06,.06,BROWN_WOOD,"planks")
		for i in 14:part(face,Vector3(1.55+i*.2,.62,2.58),.04,.72,.04,BROWN_WOOD,"planks")
		for i in 4:part(face,Vector3(5.2,-.9,2.8+i*.3),2.,1.2-i*.2,.3,Color("9b8f84"),"stone")
	t.add_deck(pos(face,2.4,0,1.5),7.8,2.4,face.origin.y+.45)
	for i in 4:t.add_deck(pos(face,5.2,0,2.8+i*.3),2.,.3,face.origin.y+.3-i*.2)

# Pale vertical strips behind each window column.
func strips(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	if t.restoring:return
	var tone := Color(spec.strips)
	var h: float=spec.eaves
	var n := int(spec.front)
	for i in n:part(f,Vector3(w*((i+.5)/n-.5)*.93,.45,d*.5-.05),2.,h-.6,.14,tone,"plaster")
	for side: int in [-1,1]:
		var c := int(spec.left if side<0 else spec.right)
		var g := pos(f,side*w*.5,0,0,side*PI*.5)
		for i in c:part(g,Vector3(d*((i+.5)/c-.5)*.9,.45,-.05),2.,h-.6,.14,tone,"plaster")

func timbers(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	if t.restoring:return
	var g := pos(f,w*.5,0,0,PI*.5)
	var h: float=spec.eaves
	var rise: float=spec.rise
	part(g,Vector3(0,h-.12,.0),d,.24,.1,RED_TRIM)
	part(g,Vector3(0,3.05,.0),d,.2,.1,RED_TRIM)
	for i in 5:
		var x := d*(i*.25-.5)*.97
		part(g,Vector3(x,.45,.0),.2,h-.5,.1,RED_TRIM)
		if absf(x)<d*.4:part(g,Vector3(x,h,.0),.17,rise*(1.-absf(x)/(d*.5))-.12,.1,RED_TRIM)

func red_arch(f: Transform3D, w: float, h: float) -> void:
	if not t.restoring:
		for s: int in [-1,1]:part(f,Vector3(s*(w*.5+.14),-.08,.02),.2,h+.1,.12,RED_TRIM,"brickw")
		for i in 7:
			var a := PI*(i+.5)/7.
			part(pos(f,cos(a)*(w*.5+.14),h+sin(a)*(w*.5+.14)-.12,.02),Vector3.ZERO,.26,.25,.12,RED_TRIM,"brickw")
	window_at(f,w,h)
	fan(pos(f,0,h+.02,.02),w*.5,FRAME)

func stone_house(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var h: float=spec.eaves
	var wall := Color(spec.wall)
	var tint := Color(spec.top)
	var face := pos(f,0,0,d*.5)
	var east := pos(f,w*.5,0,0,PI*.5)
	if not t.restoring:
		for g: Transform3D in [face,east]:
			var run := w if g==face else d
			for y: float in [.95,1.75,2.55,3.35]:part(g,Vector3(0,y,.0),run+.06,.13,.06,Color("a79c89"),"stone")
			part(g,Vector3(0,h-.42,.02),run+.1,.34,.16,Color("ddd8ca"),"stone")
	for i in 3:
		red_arch(pos(face,2.1+i*1.45,4.05,0),1.02,1.15)
		red_arch(pos(east,-1.45+i*1.45,4.05,0),1.02,1.15)
	window_at(pos(face,3.5,1.15,0),1.7,1.4)
	for x: float in [-3.6,3.6]:window_at(pos(east,x,1.15,0),1.3,1.4)
	# Round stair bay with tall lights.
	var bay := pos(f,-2.7,0,d*.5-.25)
	const RAD := 2.05
	obstacle(bay.origin,RAD,12)
	if not t.restoring:
		for i in 9:
			var a := (i-4)*PI/9.
			part(pos(bay,sin(a)*(RAD-.15),0,cos(a)*(RAD-.15),a),Vector3(0,-1.4,0),.76,h+1.4,.3,wall,"stone")
			var q := pos(bay,sin(a)*(RAD+.32),h-.02,cos(a)*(RAD+.32),a)
			var peak := bay*Vector3(0,h+1.7,-.5)
			t.quad("steel_wall",q*Vector3(-.46,0,0),q*Vector3(.46,0,0),peak,peak,tint,Rect2(0,0,.9,2.6))
			part(q,Vector3(0,-.12,-.1),.93,.14,.3,Color("dfe3dc"))
	for i in 3:
		var a := (i-1)*PI/3.
		var g := pos(bay,sin(a)*(RAD+.02),0,cos(a)*(RAD+.02),a)
		red_arch(pos(g,0,3.7,0),.84,1.6)
		red_arch(pos(g,0,1.05,0),.84,1.35)
	# Lower wing with a steep gable towards the shore road.
	var wing := pos(f,-w*.5-3.4,0,d*.5-5.5)
	var low := {"wall":spec.wall,"gable":spec.wall,"fabric":"stone","verge":spec.verge}
	body(wing,7.2,10.6,3.3,low)
	pitched(pos(wing,0,0,0,-PI*.5),10.6,7.2,3.3,[Vector2(1,0),Vector2(0,4.1)],low,tint,.42)
	var front_ := pos(wing,0,0,5.3)
	red_arch(pos(front_,0,3.75,.0),1.05,1.2)
	for x: float in [-1.8,1.8]:window_at(pos(front_,x,1.15,0),1.35,1.4)
	for z: float in [-2.8,2.2]:window_at(pos(wing,-3.6,1.15,z,-PI*.5),1.2,1.35)

func brick_corner(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var h: float=spec.eaves
	var white := Color("e6e4dd")
	var west_ := pos(f,-w*.5,0,0,-PI*.5)
	var gable_ := pos(f,spec.cross[0],0,d*.5+.5)
	var face := pos(f,0,0,d*.5)
	if not t.restoring:
		# White upper storey of the west end, with a half-round attic light.
		part(west_,Vector3(0,3.2,-.03),d-1.6,h-3.1,.12,white,"plaster")
		part(west_,Vector3(0,h-.05,-.03),4.2,1.95,.14,white,"plaster")
		part(west_,Vector3(0,3.,.0),d+.06,.2,.16,white,"plaster")
		part(face,Vector3(0,3.,.0),w+.06,.2,.12,white,"plaster")
		part(gable_,Vector3(0,3.,.0),float(spec.cross[1])+.06,.2,.12,white,"plaster")
		part(face,Vector3(-w*.5+.5,.41,.03),.7,h-.45,.14,white,"plaster")
		for x: float in [-2.7,2.7]:part(gable_,Vector3(x,3.2,-.02),.42,h-3.2,.12,white,"plaster")
		part(face,Vector3(-.4,3.5,.0),1.9,h-3.6,.09,white,"plaster")
		part(gable_,Vector3(0,h-.02,-.03),3.4,1.75,.17,Color(spec.wall),"brickw")
	for x: float in [-3.6,-1.2,1.2,3.6]:window_at(pos(west_,x,3.65,.05),1.05,1.7)
	fan(pos(west_,0,h+.05,.08),1.75,FRAME)
	window_at(pos(face,-3.5,3.75,0),1.45,1.7)
	fan(pos(gable_,0,h+.05,.12),1.75,FRAME)
	for x: float in [-1.15,1.15]:window_at(pos(gable_,x,3.35,.05),1.25,2.25)
	for x: float in [-5.2,-2.6]:window_at(pos(face,x,1.2,0),1.35,1.4)

func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	match kind:
		"level":
			# Ribbed sheets laid level between thin dark posts, open below.
			var n := maxi(4,roundi((h-.12)/.15))
			var step := (h-.12)/n
			part(f,Vector3(0,-.35,0),w+.05,.4,.2,Color("8d8a83"),"stone")
			for i in n:part(f,Vector3(0,.12+step*i,.014*(i%2)),w+.02,step-.012,.035,col if i%2 else col.darkened(.16 if col.v<.9 else .06),"enamel")
			for y: float in [.09,h-.02]:part(f,Vector3(0,y,0),w+.05,.04,.06,post,"enamel")
		"inset":
			part(f,Vector3(0,-.6,0),w+.12,1.02,.3,post,"brickw")
			part(f,Vector3(0,.42,0),w+.12,.06,.36,post.darkened(.25),"stone")
			part(f,Vector3(0,.56,0),w-.12,h-.62,.045,col,"steel_wall")
			for y: float in [.55,h-.1]:part(f,Vector3(0,y,0),w+.05,.05,.07,col.darkened(.2),"enamel")
		"crest":
			part(f,Vector3(0,-.6,0),w+.12,h+.6,.25,col,"brickw")
			part(f,Vector3(0,h,0),w+.12,.07,.36,col.darkened(.3),"stone")
			var n := 9
			for i in n:
				var u := (i+.5)/n*2.-1.
				part(f,Vector3(w*u*.5,h+.07,0),w/n+.01,.22+.3*(1.-u*u),.04,Color("4d302c"),"steel_wall")
		_:super(f,w,h,kind,col,post)
