extends "res://game/streets/sovetskaya_special.gd"
## Photo survey from the lower pond through the old centre to the outer
## residential districts. The second pass of town.gd also calls this for
## selected outer-map buildings, using the same materials and colliders.

# Limes clipped to one or two leafy clubs, on the panoramas of the central part.
# The western ones are of a deeper green.
const Shelter := preload("res://game/streets/bus_shelter.gd")
const WEST := ["l57","l44","l48","l56","l81","l85","l93"]
const CLUBS := ["l57","l20","l22","m2","l24","l43","l35","l35m","l35b","l39","l44","l48","l56","l81","l85","l93"]
var limes := []
var cones := []
var deep := []
var crown := limes
var verges := []
var old := []


func finish() -> void:
	super.finish()
	_verge_grass()
	_warm_limes()
	if limes.is_empty() and cones.is_empty() and deep.is_empty():return
	# The shoots of the shared bush, in the lighter green of the clipped limes.
	var fresh: ArrayMesh = t.hedge.sprays[0].duplicate()
	var paint: ShaderMaterial = fresh.surface_get_material(0).duplicate()
	paint.set_shader_parameter("tint",Color(1.,1.1,.5))
	fresh.surface_set_material(0,paint)
	t.many(fresh,limes,[],190.)
	if not deep.is_empty():
		var dark: ArrayMesh = t.hedge.sprays[0].duplicate()
		var shade: ShaderMaterial = paint.duplicate()
		shade.set_shader_parameter("tint",Color(.74,.86,.4))
		dark.surface_set_material(0,shade)
		t.many(dark,deep,[],190.)
	if cones.is_empty():return
	t.many(fresh,cones,[],190.)


func pollards(b: Dictionary) -> void:
	for q: Array in b.get("ks_cones",[]):_cone(t.gy(q[0],q[1]),q[2])
	for q: Array in b.get("ks_balls",[]):_round(t.gy(q[0],q[1]))
	var tufts: Array = b.get("ks_grass",[])
	for i in range(0,tufts.size(),2):verges.append(t.gy(tufts[i],tufts[i+1]))
	for q: Array in b.get("ks_old",[]):old.append(Vector2(q[0],q[1]))
	crown = deep if str(b.ks) in WEST else limes
	if not str(b.ks) in CLUBS:
		super(b)
		return
	for q: Array in b.get("ks_limes",[]):_club(t.gy(q[0],q[1]))


func _verge_grass() -> void:
	# Uncut grass between the road and the pavement, in 20 m squares.
	if verges.is_empty():return
	var blade := ShaderMaterial.new()
	blade.shader = load("res://game/sh/verge.gdshader")
	t.mats.ks_verge = blade
	var mesh: ArrayMesh = t.shape(_tuft)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1957
	var squares := {}
	for p: Vector3 in verges:squares.get_or_add(Vector2i(floori(p.x/20.),floori(p.z/20.)),[]).append(p)
	for square: Vector2i in squares:
		var spots: Array = squares[square]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = spots.size()
		for i in spots.size():
			var size := rng.randf_range(.72,1.18)
			many.set_instance_transform(i,Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.8,1.1),size)),spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.visibility_range_end = 74.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(node)


func _tuft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60319
	for i in 30:
		var f := Transform3D(Basis(U,i*2.399963),Vector3.ZERO)
		var h := rng.randf_range(.2,.42)
		var root := f*Vector3(0,-.05,rng.randf_range(.01,.3))
		var lean := f.basis.z*rng.randf_range(.04,.2)
		var side := f.basis.x*rng.randf_range(.004,.008)
		var tint := Color("5f7d35").lerp(Color("8fa04f"),rng.randf())
		var middle := root+lean*.35+U*h*.62
		var tip := root+lean+U*h
		t.quad("ks_verge",root-side,root+side,middle+side*.8,middle-side*.8,tint,Rect2(0,0,1,1))
		t.quad("ks_verge",middle-side*.8,middle+side*.8,tip+side*.15,tip-side*.15,tint,Rect2(0,0,1,1))


func _stop() -> void:
	# Arched shelter of the common pattern, blue sheet on the western end.
	var front := Vector3(-.0357,0,-.99936)
	var f := Transform3D(Basis(U.cross(front),U,front),t.gy(-593.,1138.91))
	Shelter.arched(self,f,3.6,1.6)
	part(f,Vector3(1.8,.3,0),.03,1.62,1.5,Color("2766b8"),"enamel")
	rect(pos(f,1.8,0,0),.06,1.5)


# Light comes through the leaves of the old limes of Leningradskaya: the whole row
# keeps one yellow-green tone, the shade under the crowns stays warm.
func _warm_limes() -> void:
	var owner_: Node = t.get_parent()
	if old.is_empty() or owner_==null or not "flora" in owner_:return
	var flora: Flora = owner_.flora
	var found := 0
	for p: Vector2 in old:
		var home := Vector2i(floori(p.x/Flora.CELL),floori(p.y/Flora.CELL))
		if not flora.cells.has(home):continue
		for slot: int in flora.cells[home]:
			var rows: PackedFloat32Array = flora.cells[home][slot]
			for i in range(0,rows.size(),16):
				if absf(rows[i+3]-p.x)>.3 or absf(rows[i+11]-p.y)>.3:continue
				rows[i+12] = 1.+.2*fposmod(p.x*.37+p.y*.73,1.)
				found += 1
			flora.cells[home][slot] = rows
	if found<old.size():push_warning("Limes of Leningradskaya: %d of %d"%[found,old.size()])


func _round(p: Vector3) -> void:
	# Lime cut into a single tall ball.
	var f := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p)
	rod(f*Vector3(0,-.25,0),f*Vector3(0,1.25,0),.2,Color("dfded2"),"ks_bark",10,.17)
	rod(f*Vector3(0,1.23,0),f*Vector3(.05,4.6,0),.165,Color("6b5a49"),"ks_bark",10,.06)
	obstacle(p,.2,7)
	for ring_: Array in [[2.2,3,.5,1.25],[2.95,5,.85,1.4],[3.85,5,.85,1.4],[4.65,3,.45,1.25]]:
		for j: int in ring_[1]:
			var out: Vector3 = Basis(U,j*TAU/ring_[1]+ring_[0]).x*ring_[2]
			var size: float = ring_[3]
			deep.append(f.translated_local(out+U*(ring_[0]-.3)).rotated_local(U,j*2.1).scaled_local(Vector3(size,size*1.05,size)))


func _club(p: Vector3) -> void:
	var f := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p).scaled_local(Vector3.ONE*wear.randf_range(.9,1.1))
	var bark := Color("6b5a49")
	var knee := f*Vector3(wear.randf_range(-.1,.1),2.1,.05)
	rod(f*Vector3(0,-.25,0),f*Vector3(0,.16,0),.23,Color("dfded2"),"ks_bark",10,.18)
	rod(f*Vector3(0,.15,0),f*Vector3(.01,1.16,0),.18,Color("dfded2"),"ks_bark",10,.155)
	rod(f*Vector3(.01,1.14,0),knee,.155,bark,"ks_bark",10,.135)
	obstacle(p,.183,7)
	var limbs := []
	if wear.randf()<.3:
		# Forked, with a separate head on every limb.
		for i in 3:
			var side := Basis(U,i*TAU/3.+.3).x
			limbs.append([Vector3(.0,3.7+i*.32,0)+side*(.95-i*.1),1.08])
	else:
		limbs.append([Vector3(wear.randf_range(-.2,.2),4.45,.1),1.32])
		if wear.randf()<.8:limbs.append([Vector3(wear.randf_range(-.2,.2),2.75,wear.randf_range(-.25,.25)),1.12])
	for limb: Array in limbs:
		var head: Vector3 = limb[0]
		var size: float = limb[1]
		if head.y>3.:
			rod(knee-U*.07,f*(head+U*.12),.125 if limbs.size()<3 else .095,bark,"ks_bark",8,.06)
		var g := f.translated_local(head-U*.5*size)
		crown.append(g.rotated_local(U,head.x*9.).scaled_local(Vector3(size,size*1.12,size)))
		for i in 3:
			var out: Vector3 = Basis(U,i*TAU/3.).x*.3*size+U*size*[.46,-.24,.1][i]
			crown.append(g.translated_local(out).rotated_local(U,i*1.9).scaled_local(Vector3(.84,.86,.84)*size))


func _cone(p: Vector3,h: float) -> void:
	# Young lime with a dense conical head down to about a metre.
	var f := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p)
	var bark := Color("5d5145")
	rod(f*Vector3(0,-.25,0),f*Vector3(.03,h*.86,0),.062+h*.009,bark,"ks_bark",7,.02)
	obstacle(p,.14,6)
	var low := .42+h*.02
	var reach := h*.26
	var tiers := 5
	for i in tiers:
		var k := float(i)/tiers
		var r := reach*pow(1.-k,.8)
		var y := lerpf(low,h-.9,k)
		var n: int = [5,5,4,3,1][i]
		var size := lerpf(1.85,1.15,k)*h/6.4
		for j in n:
			var out := Basis(U,j*TAU/n+i*.9+wear.randf_range(-.2,.2)).x*(r*.72 if n>1 else 0.)
			var tall := size*wear.randf_range(1.05,1.3)
			cones.append(f.translated_local(out+U*(y+wear.randf_range(-.12,.12))).rotated_local(U,j*2.1).scaled_local(Vector3(size,tall,size)))


func replace_house(original: Dictionary) -> bool:
	if not original.has("sov"):return false
	var key: String = original.sov
	if not model_sites.has(key):return false
	var b: Dictionary = model_sites[key]
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1959
	if VILLAS.has(key):villa(b)
	elif key.begins_with("d"):friendship(b)
	elif RETURNS.has(key) and model_sites.has(RETURNS[key]):corner(b)
	elif key in RETURNS.values():return true
	elif bespoke(b):pass
	elif trading(b):pass
	elif SLABS.has(key):tenement(b)
	else:return false
	if key=="l85":_stop()
	pollards(b)
	return true
