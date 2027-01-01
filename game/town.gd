class_name Town extends Node3D
## Buildings (Stalinist neoclassical center, silica/red-brick 5-storeys, realistic Tatarstan private houses & garages),
## profnastil & plank fences, 211-step staircase, White Rotunda "ЛЕНИНОГОРСК", concrete-rimmed mosaics & blue bridge,
## spring, benches, lamps, and iconic Leninogorsk landmarks (via Landmarks).
var world: World
var apartments
var blocks
var skate
var yashlek
var wheel
var fair
var lookout := Vector3.ZERO
var streets := preload("res://game/streets.gd").new()
var d: Dictionary
var mats := {}
var parts := {}                    # "mat|tile" -> Batch
var solid := {}                    # Vector2i(20 m) -> [PackedVector2Array], closed polygons
var lines := {}                    # Vector2i(20 m) -> [[a, b]]
var pools := []
var festive:RefCounted
var floor_cells := {}              # 20 m cells with nearby discs and boards
var decks := []                    # [Transform3D_inv, half_w, half_d, top_y] for walkable piers & bridges
var lamp_pos: PackedVector3Array = []
var lamp_weights := {}
var lamp_tones := {}
const LampMist=preload("res://game/nature/lamp_mist.gd")
var lamp_halos:LampMist
var hedge: ArrayMesh
var yards:Dictionary={}
var yard_layout:Dictionary={}
const Skyline=preload("res://game/nature/city_lod.gd")
const Buffer = preload("res://game/town_buffer.gd")
var buffer:Buffer
var restoring:=false
var capture_tiles:=false
var drafts:=PackedVector2Array()  # cameras of a draft start, see LN_AREA
var draft_reach:=0.
var bake_ok:=false
var requested:=false
var lettering:Dictionary={}
var loading: Callable
var next_frame := 0
var profile_started := 0
var last_slice := 0
var longest_slice := 0

# Long lists are split only at complete elements. Shape captures, material
# changes and tile boundaries cannot leak into the next rendered frame.
func stage(percent: float, title := "") -> void:
	var now:=Time.get_ticks_msec()
	if now < next_frame and title.is_empty():return
	if last_slice>0:longest_slice=maxi(longest_slice,now-last_slice)
	last_slice=now
	if not title.is_empty() and OS.has_environment("LN_TIMES"):
		print("%5d ms  %5.1f%%  %s  max %d ms"%[now-profile_started,percent,title,longest_slice])
		longest_slice=0
	if not loading.is_valid():return
	loading.call(percent,title)
	next_frame=now+76
	await get_tree().process_frame


func request_tiles(bake:bool) -> void:
	capture_tiles=bake
	if bake or OS.has_environment("LN_SKIP_CACHE"):return
	if not ResourceLoader.exists(Buffer.PATH):return
	requested=ResourceLoader.load_threaded_request(Buffer.PATH)==OK

# LN_AREA=metres: only what stands near the cameras is built from the scripts.
# The rest of the town comes from the last cache, even from an outdated one.
func draft(tour:Array) -> void:
	draft_reach=float(OS.get_environment("LN_AREA"))
	if draft_reach<=0. or capture_tiles:return
	for s:String in tour:
		var a:=s.split(",")
		if a.size()>4 and a[2]=="survey":drafts.append(Vector2(float(a[3]),float(a[4])))
		elif a.size()>3 and a[2].is_valid_float() and a[3].is_valid_float():drafts.append(Vector2(float(a[2]),float(a[3])))

func beside(p:Vector2,extra:=0.) -> bool:
	for q in drafts:
		if q.distance_squared_to(p)<(draft_reach+extra)*(draft_reach+extra):return true
	return false

# Builders skip their meshes while restoring is set. Tiles are 200 m wide, so
# houses are built somewhat farther out than their tiles are shown.
func nearby(x:=INF,z:=INF) -> void:
	if drafts.is_empty():return
	restoring=x!=INF and not beside(Vector2(x,z),230.)

func patch() -> void:
	var old:Array[MeshInstance3D]=[]
	for i in buffer.keys.size():old.append(mount_tile(buffer.keys[i],buffer.tiles[i]))
	Skyline.mount(self,old,buffer.horizon)
	for i in old.size():
		if not shown_new(buffer.keys[i]):continue
		old[i].visible=false
		if not old[i].visibility_parent.is_empty():(old[i].get_node(old[i].visibility_parent) as Node3D).visible=false
	var fresh:=0
	for key:String in parts.keys():
		if not shown_new(key):parts.erase(key)
		else:fresh+=1
	print("DRAFT: %d tiles built within %d m of %d cameras, the rest is the old cache"%[fresh,int(draft_reach),drafts.size()])

func shown_new(key:String) -> bool:
	var a:=key.split("|")
	var cell:=TILE if a.size()==3 else 80. if a[3]=="91" else TILE if a[3]=="420" else 100.
	return beside(Vector2(float(a[1])+.5,float(a[2])+.5)*cell)

func get_tiles() -> void:
	if capture_tiles:
		buffer=Buffer.new()
		return
	if not requested:return
	while ResourceLoader.load_threaded_get_status(Buffer.PATH)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	buffer=ResourceLoader.load_threaded_get(Buffer.PATH) as Buffer
	restoring=buffer!=null and buffer.current()
	if restoring or buffer==null:drafts.clear()
	if not drafts.is_empty():return
	if not restoring:
		print("Статическая модель устарела, собираем сцену по исходным данным")
		buffer=null
	else: print("Loaded %d static meshes"%buffer.tiles.size())

func small_lamp(p: Vector3, energy := .25) -> void:
	lamp_pos.append(p)
	lamp_weights[p] = energy

var lights: Array[OmniLight3D] = []
var floodlights: Array[SpotLight3D] = []
var rng := RandomNumberGenerator.new()
const TILE := 200.0

class Batch:
	var extent:=PackedVector2Array()
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var t := PackedFloat32Array(); var i := PackedInt32Array()

func wallmat(name: String, tex: String, size: float, mean: float, keep := 0.0, rough := 0.9, metal := 0.0, bump := 1.0, turn := false) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://game/sh/wall.gdshader"); m.set_shader_parameter("tex", load("res://tex/%s_d.jpg" % tex)); m.set_shader_parameter("nrm", load("res://tex/%s_n.jpg" % tex))
	world.feed(m)
	m.set_shader_parameter("height_map",load("res://tex/%s_h.jpg"%tex))
	m.set_shader_parameter("roughness_map",load("res://tex/%s_r.jpg"%tex))
	m.set_shader_parameter("masonry",name in ["plaster","brick","brickw","stone"])
	m.set_shader_parameter("sheet",name in ["slate","metal"])
	m.set_shader_parameter("finish_type",{"brick":1,"brickw":1,"stone":2,"plaster":3,"paint":4,"enamel":5,"steel":6,"wood":7,"post":7,"larch":7,"planks":7,"metal":8,"slate":8}.get(name,0))
	m.set_shader_parameter("rough_mid",{"white_plaster_02":.91,"concrete_wall_006":.77,"brick_wall_10":.79,"corrugated_iron":.70,"box_profile_metal_sheet":.45}.get(tex,.87))
	for k in {"size": size, "mean": mean, "keep": keep, "rough": rough, "metal": metal, "bump": bump, "turn": turn}.keys(): m.set_shader_parameter(k, {"size": size, "mean": mean, "keep": keep, "rough": rough, "metal": metal, "bump": bump, "turn": turn}[k])
	mats[name] = m

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color, uv: Rect2) -> void:
	if restoring:return
	## Corners go counter-clockwise when seen from outside: a -> b is along U, a -> e is up.
	var key := "%s|%d|%d" % [mat, floori(a.x / TILE), floori(a.z / TILE)]; var q: Batch = parts.get(key); if q == null: q = Batch.new(); parts[key] = q
	var n := (b - a).cross(e - a); if n.length_squared() < 1e-9: n = (b - a).cross(c - a)
	n = n.normalized(); var t := (b - a).normalized(); var o := q.v.size()
	q.v.append_array([a, b, c, e]); q.n.append_array([n, n, n, n]); q.c.append_array([col, col, col, col]); q.u.append_array([Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position])
	# Actual face extents let the fragment shader round a millimetre-scale
	# bevel. Curved objects use their own smooth vertex normals.
	if mat in ["wood","post","planks","larch","stone","paint","enamel","steel","metal","slate","plaster",
		"pw_rail","pw_deck","pw_bench","pw_granite","pw_stone","pw_iron","ya_cap","ya_metal"]:
		var size:=uv.size if uv.position==Vector2.ZERO else Vector2.ZERO
		if q.extent.size()<o:q.extent.resize(o)
		q.extent.append_array([size,size,size,size])
	for k in 4: q.t.append_array([t.x, t.y, t.z, 1.0])
	q.i.append_array([o, o + 2, o + 1, o, o + 3, o + 2])

func box(mat: String, x: Transform3D, s: Vector3, col: Color, bottom := false) -> void:
	if restoring:return
	## A box standing on the origin of x.
	var h := s / 2; var p := func(a: float, b: float, c: float) -> Vector3: return x * Vector3(a * h.x, b * s.y, c * h.z)
	quad(mat, p.call(-1, 0, 1), p.call(1, 0, 1), p.call(1, 1, 1), p.call(-1, 1, 1), col, Rect2(0, 0, s.x, s.y)); quad(mat, p.call(1, 0, -1), p.call(-1, 0, -1), p.call(-1, 1, -1), p.call(1, 1, -1), col, Rect2(0, 0, s.x, s.y))
	quad(mat, p.call(1, 0, 1), p.call(1, 0, -1), p.call(1, 1, -1), p.call(1, 1, 1), col, Rect2(0, 0, s.z, s.y)); quad(mat, p.call(-1, 0, -1), p.call(-1, 0, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), col, Rect2(0, 0, s.z, s.y))
	quad(mat, p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), col, Rect2(0, 0, s.x, s.z))
	if bottom: quad(mat, p.call(-1, 0, -1), p.call(1, 0, -1), p.call(1, 0, 1), p.call(-1, 0, 1), col, Rect2(0, 0, s.x, s.z))

func pic(cell: int, mid: Vector3, right: Vector3, size: Vector2, lit := true) -> void:
	## A window or a door picture; mid is the middle of its lower edge.
	var r := right * size.x / 2; var up := Vector3.UP * size.y; var u := Rect2((cell % 5 + 0.008) / 5.0, (int(cell / 5) + 0.008) / 4.0, 0.984 / 5, 0.984 / 4)
	quad("facade", mid - r, mid + r, mid + r + up, mid - r + up, Color(rng.randf(), 1.0 if lit else 0.0, 0), u)

func mount_tile(key:String,mesh:ArrayMesh) -> MeshInstance3D:
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.material_override=mats[key.get_slice("|",0)]
	if key.count("|")==3:
		mi.visibility_range_end=float(key.get_slice("|",3))
		mi.visibility_range_end_margin=minf(12.,mi.visibility_range_end*.1)
	add_child(mi)
	return mi

func flush() -> void:
	if not drafts.is_empty():
		restoring=false
		patch()
		buffer=null
	if restoring:
		assert(parts.is_empty(),"A cached builder wrote to the static mesh buffer")
		var near_meshes:Array[MeshInstance3D]=[]
		for i in buffer.keys.size():
			near_meshes.append(mount_tile(buffer.keys[i],buffer.tiles[i]))
			if i%121==0:await stage(86.+6.*i/buffer.keys.size())
		Skyline.mount(self,near_meshes,buffer.horizon)
		buffer=null
		lettering.clear()
		restoring=false
		return
	var count:=0
	var horizon:=Skyline.new()
	var total:=float(parts.size())
	var vertices:=0
	for key:String in parts:
		count+=1
		if count%23==0:await stage(86.+6.*count/total)
		var b:Batch=parts[key]
		# Retire the staging arrays as each static tile reaches the renderer.
		parts[key]=null
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=b.v
		a[Mesh.ARRAY_NORMAL]=b.n
		a[Mesh.ARRAY_TEX_UV]=b.u
		if not b.extent.is_empty():
			b.extent.resize(b.u.size())
			a[Mesh.ARRAY_TEX_UV2]=b.extent
		a[Mesh.ARRAY_COLOR]=b.c
		a[Mesh.ARRAY_TANGENT]=b.t
		a[Mesh.ARRAY_INDEX]=b.i
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mount_tile(key,m)
		if capture_tiles:
			horizon.collect(buffer.keys.size(),key,a)
			buffer.keys.append(key)
			buffer.tiles.append(m)
			vertices+=b.v.size()
	parts.clear()
	if capture_tiles:
		buffer.horizon=horizon.pack()
		buffer.signs=lettering
		print("Caching %d vertices in %d surfaces and %d signs"%[vertices,buffer.keys.size(),lettering.size()])
		bake_ok=buffer.write_out()==OK
		buffer=null
	lettering={}

func block(p: PackedVector2Array) -> void:
	var lo := p[0]; var hi := p[0]; for q in p: lo = lo.min(q); hi = hi.max(q)
	for i in range(floori(lo.x / 20 - 0.05), floori(hi.x / 20 + 0.05) + 1):
		for j in range(floori(lo.y / 20 - 0.05), floori(hi.y / 20 + 0.05) + 1): solid.get_or_add(Vector2i(i, j), []).append(p)

func rail(a: Vector2, b: Vector2, bottom := -INF, top := INF) -> void:
	var edge := [a,b,bottom,top]
	for i in range(floori(minf(a.x, b.x) / 20 - 0.05), floori(maxf(a.x, b.x) / 20 + 0.05) + 1):
		for j in range(floori(minf(a.y, b.y) / 20 - 0.05), floori(maxf(a.y, b.y) / 20 + 0.05) + 1): lines.get_or_add(Vector2i(i, j), []).append(edge)

func add_disc(center: Vector3, radius: float) -> void:
	var half := Vector2(radius,radius)
	_index_floor(v2(center),half,Vector4(center.x, center.y, center.z, radius))

func add_deck(x: Transform3D, w_: float, d_: float, top_y: float, overhead := false) -> void:
	var deck := [x.affine_inverse(), w_ * 0.5, d_ * 0.5, top_y, overhead]
	decks.append(deck)
	var extent := (v2(x.basis.x).abs()*w_+v2(x.basis.z).abs()*d_)*.5
	_index_floor(v2(x.origin),extent,deck)

func add_paved_polygon(poly: PackedVector2Array,y: float) -> void:
	var r := Rect2(poly[0],Vector2.ZERO)
	for point in poly: r = r.expand(point)
	_index_floor(r.get_center(),r.size*.5,{"poly":poly,"y":y})

func _index_floor(center: Vector2, half: Vector2, item: Variant) -> void:
	var lo := Vector2i(((center-half)/20.).floor())
	var hi := Vector2i(((center+half)/20.).floor())
	for i in range(lo.x,hi.x+1):
		for j in range(lo.y,hi.y+1):
			floor_cells.get_or_add(Vector2i(i,j),[]).append(item)

func push(p: Vector2, level := INF) -> Vector2:
	if festive and festive.active:
		p=festive.push(p)
	var c := Vector2i(floori(p.x / 20), floori(p.y / 20))
	for q: PackedVector2Array in solid.get(c, []):
		var best := 1e9; var cp := p; var n := q.size()
		for k in n: var e := Geometry2D.get_closest_point_to_segment(p, q[k], q[(k + 1) % n]); if e.distance_to(p) < best: best = e.distance_to(p); cp = e
		if Geometry2D.is_point_in_polygon(p, q): p = cp + (cp - p).normalized() * 0.36
		elif best < 0.36: p = cp + (p - cp).normalized() * 0.36
	for l in lines.get(c, []):
		if level<l[2] or level>l[3]:continue
		var e := Geometry2D.get_closest_point_to_segment(p, l[0], l[1]); var r := e.distance_to(p); if r < 0.34: p = e + ((p - e).normalized() if r > 0.0001 else (l[1] - l[0]).orthogonal().normalized()) * 0.34
	return p

func water_at(x: float, z: float) -> float:
	var pos:=Vector2(x,z)
	for w in pools:
		if w[0].has_point(pos) and Geometry2D.is_point_in_polygon(pos, w[1]):
			return w[2]+(x-w[3])*w[4]
	return -999.0

func lift(x: float, z: float, level := INF) -> float:
	var g := world.ground(x, z); var best := 0.0
	if skate!=null and absf(x+588.44)<16. and absf(z-101.995)<24.:
		best=maxf(best,skate.surface(x,z)-g)
	if yashlek!=null and absf(x+524.5)<35. and absf(z-34.)<35.:
		best=maxf(best,yashlek.surface(x,z)-g)
	var key := Vector2i(floori(x/20.),floori(z/20.))
	for dk in floor_cells.get(key, []):
		# Concrete garage aprons taper to grade at all three open edges.
		if dk is Callable:
			best=maxf(best,dk.call(x,z))
			continue
		if dk is Dictionary:
			if Geometry2D.is_point_in_polygon(Vector2(x,z),dk.poly): best = maxf(best,dk.y-g)
			continue
		if dk is Vector4:
			var disc: Vector4=dk
			if Vector2(x, z).distance_squared_to(Vector2(disc.x, disc.z)) < disc.w * disc.w:
				best = maxf(best, disc.y - g)
			continue
		# A map click chooses the upper walk. Crossing underneath on foot stays at grade.
		if dk[4] and level < dk[3]-.48:continue
		var lp: Vector3 = dk[0] * Vector3(x, dk[3], z)
		if absf(lp.x) <= dk[1] and absf(lp.z) <= dk[2]:
			best = maxf(best, float(dk[3]) - g)
	return best

func surface(x: float, z: float, level:=INF) -> String:
	if yashlek!=null and absf(x+524.5)<35. and absf(z-34.)<35. and yashlek.asphalt(x,z):return "asphalt"
	if lift(x, z, level) > 0.08: return "stone"
	var c := world.on(x, z); return "asphalt" if c.r > 0.5 else "stone" if c.g > 0.5 else "dirt" if c.b > 0.4 else "grass"

# ------------------------------------------------------------------ 1. Private Houses & Modern Cottages (Osipenko & suburbs)
const SIDING := ["d8d6ce", "cfd8dc", "dce0d2", "e2d6c2", "c8d2d8", "dfd3be", "d4dad2"]
const BRICK_C := ["d4b684", "c99b72", "b86b52", "e4e2dc", "ccb08a", "a85d48", "dcdad2"]
const PLASTER := ["eae0cb", "ebd9b0", "e2cca4", "ece6da", "dfd0b4", "d5ddd2", "e6cbb0", "dae0e4"]
const STALIN_C := ["e0c188", "e3bc94", "ece3cc", "cbd6c4", "dba995", "e5d29e", "dfd5be"]
const ROOF := ["7b7e82", "9ea4a8", "6c4438", "2b58bd", "8c8b86", "94362d", "4e6260", "b8bec0", "4a4038"]

# Roofs along the lake, ordered from the school to the mosque.
const WATERFRONT := {
	525149570:"168e86",525149573:"b34232",525149567:"1d838b",
	525149569:"a83636",525149568:"27988e",525149588:"992f30",
	525149589:"934130",525149590:"598053",525149587:"ac3f32",
	525149591:"92524b",525149592:"9e3c37",528051210:"5d5454",528051211:"676259"}

const CLADDING := {"brick":"brickw","silicate":"brickw","render":"plaster","wood":"planks","siding":"siding_wall","panel":"concrete_panel","metal":"steel_wall"}

func surveyed_front(poly:PackedVector2Array,observation:Dictionary,fallback:int)->int:
	if not observation.has("front"):return fallback
	var end:=Vector2(observation.front[0],observation.front[1])
	var score:=INF
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		if a.distance_squared_to(b)<6.25:continue
		var point:=Geometry2D.get_closest_point_to_segment(end,a,b)
		var dist:=end.distance_to(point)+.14*point.distance_to(a.lerp(b,.5))
		if dist<score:
			score=dist
			fallback=i
	return fallback

func house(b: Dictionary) -> void:
	var profile:Dictionary=b.get("survey",{})
	var r: Array = b.rect; var a: float = r[4]; var w: float = r[2]; var dp: float = r[3]; var y: float = b.y
	var two: bool = b.kind in ["cottage", "old"] or int(b.lv) >= 2
	var osip: bool = b.osip != ""
	var use_hip: bool = bool(b.get("hip", false)) or two
	var x := Transform3D(Basis(Vector3(cos(a), 0, sin(a)), Vector3.UP, Vector3(-sin(a), 0, cos(a))), Vector3(r[0], y, r[1]))
	# Realistic Tatarstan small-town materials: brick, plaster, or clean modern siding (not Suzdal folk huts!)
	var style_roll := rng.randf()
	var mat := "brickw" if style_roll < 0.48 else ("plaster" if style_roll < 0.80 else "planks")
	var pal := BRICK_C if mat == "brickw" else (PLASTER if mat == "plaster" else SIDING)
	var col := Color(pal[rng.randi() % pal.size()])
	var rc := dull(b.roof if b.roof != "" else ROOF[rng.randi() % ROOF.size()], 0.12 if b.roof != "" else 0.22)
	if WATERFRONT.has(int(b.id)):
		mat="brickw"
		rc=Color(WATERFRONT[int(b.id)])
		col=Color("bd6950") if int(b.id) % 4 else Color("e5d1b3")
		use_hip=false
	if not profile.is_empty() and not WATERFRONT.has(int(b.id)):
		mat=CLADDING.get(profile.get("fabric",""),mat)
		col=Color(profile.get("wall",col.to_html(false)))
		if profile.has("roof"):rc=Color(profile.roof)
		if profile.get("match")=="point":two=int(b.lv)>=2
		if profile.has("shape"):use_hip=profile.shape=="hip"
	var wh := 5.65 if two else 3.05; var base := 0.58
	var hx := w / 2; var hz := dp / 2
	block(PackedVector2Array([v2(x * Vector3(-hx, 0, -hz)), v2(x * Vector3(hx, 0, -hz)), v2(x * Vector3(hx, 0, hz)), v2(x * Vector3(-hx, 0, hz))]))
	box("stone", x.translated_local(Vector3(0, -1.2, 0)), Vector3(w + 0.16, 1.2 + base, dp + 0.16), Color(profile.get("socle","75736e")))
	box(mat, x.translated_local(Vector3(0, base, 0)), Vector3(w, wh, dp), col)
	var white := Color(profile.get("trim","eae9e1")); var top := base + wh
	# Clean corner pilasters & cornice trim
	var corner_col := Color(0.68, 0.33, 0.24) if (mat == "brickw" and col.r > 0.80 and rng.randf() < 0.55) else white
	for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		box("brickw" if corner_col.r < 0.8 else "paint", x.translated_local(Vector3(q[0] * (hx - 0.08), base, q[1] * (hz - 0.08))), Vector3(0.32, wh, 0.32), corner_col)
	box("paint", x.translated_local(Vector3(0, top - 0.20, 0)), Vector3(w + 0.18, 0.22, dp + 0.18), white)
	if two:
		box("paint", x.translated_local(Vector3(0, base + 2.75, 0)), Vector3(w + 0.10, 0.14, dp + 0.10), white)

	var rise := minf(dp * (0.27 if use_hip else 0.34), 3.2); var o := 0.52; var rm := "metal" if (b.roof != "" or rng.randf() < 0.72) else "slate"
	if WATERFRONT.has(int(b.id)):
		rise=minf(5.41,.379*dp)
		rm="metal"
	var drop := rise * o / hz; var sl := Vector2(hz + o, rise + drop).length()
	var P := func(i: float, j: float, k: float) -> Vector3: return x * Vector3(i, j, k)
	if profile.get("shape")=="flat":
		rise=.0
		box("stone",x.translated_local(Vector3(0,top-.026,0)),Vector3(w+.24,.122,dp+.24),rc,true)
	elif use_hip:
		var rx := maxf(hx - hz, 0.35)
		for s in [1.0, -1.0]:
			quad(rm, P.call(-s * (hx + o), top - drop, s * (hz + o)), P.call(s * (hx + o), top - drop, s * (hz + o)), P.call(s * rx, top + rise, 0), P.call(-s * rx, top + rise, 0), rc, Rect2(0, 0, w, sl))
			quad(rm, P.call(s * (hx + o), top - drop, s * (hz + o)), P.call(s * (hx + o), top - drop, -s * (hz + o)), P.call(s * rx, top + rise, 0), P.call(s * rx, top + rise, 0), rc, Rect2(0, 0, dp, sl))
		quad("paint", P.call(-hx - o, top - drop, -hz - o), P.call(hx + o, top - drop, -hz - o), P.call(hx + o, top - drop, hz + o), P.call(-hx - o, top - drop, hz + o), white, Rect2(0, 0, w, dp))
	else:
		for s in [1.0, -1.0]:
			quad(rm, P.call(-s * (hx + o), top - drop, s * (hz + o)), P.call(s * (hx + o), top - drop, s * (hz + o)), P.call(s * (hx + o), top + rise, 0), P.call(-s * (hx + o), top + rise, 0), rc, Rect2(0, 0, w + 1.1, sl))
			quad("paint", P.call(-s * (hx + o), top + rise - 0.1, 0), P.call(s * (hx + o), top + rise - 0.1, 0), P.call(s * (hx + o), top - drop - 0.1, s * (hz + o)), P.call(-s * (hx + o), top - drop - 0.1, s * (hz + o)), Color(0.62, 0.60, 0.56), Rect2(0, 0, w, sl))
			quad("paint", P.call(-s * (hx + o), top - drop - 0.15, s * (hz + o)), P.call(s * (hx + o), top - drop - 0.15, s * (hz + o)), P.call(s * (hx + o), top - drop, s * (hz + o)), P.call(-s * (hx + o), top - drop, s * (hz + o)), white, Rect2(0, 0, w, 0.15))
			var g: float = s * hx; quad("planks", P.call(g, top, s * hz), P.call(g, top, -s * hz), P.call(g, top + rise, 0), P.call(g, top + rise, 0), col.lerp(Color.WHITE, 0.14), Rect2(0, 0, dp, rise))
			for e in [1.0, -1.0]:
				var f: float = s * (hx + o); var p0: Vector3 = P.call(f, top - drop - 0.18, e * (hz + o)); var p1: Vector3 = P.call(f, top + rise - 0.18, 0)
				if s * e > 0: quad("paint", p0, p1, p1 + Vector3.UP * 0.20, p0 + Vector3.UP * 0.20, white, Rect2(0, 0, sl, 0.20))
				else: quad("paint", p1, p0, p0 + Vector3.UP * 0.20, p1 + Vector3.UP * 0.20, white, Rect2(0, 0, sl, 0.20))
			pic(14, P.call(g + s * 0.05, top + rise * 0.22, 0), x.basis * Vector3(0, 0, -s), Vector2(0.85, 0.95) * minf(rise / 2.4, 1.0))
	if rng.randf() < 0.82:
		box("brick", x.translated_local(Vector3(hx * 0.28, top + rise * 0.55, hz * 0.18)), Vector3(0.58, rise * 0.45 + 0.85, 0.58), Color(0.56, 0.32, 0.24))

	# Clean modern white rectangular windows (cells 10, 11, 14) with 3D white sills & frames (no fairy-tale Suzdal lace!)
	var win_cell: int = [10, 11, 14][rng.randi() % 3]
	if not osip and not two and mat == "planks" and rng.randf() < 0.12:
		win_cell = 3  # occasional modest white-trimmed wooden cottage off main streets
	var front_side:=2
	var entrance:=Vector3.ZERO
	if profile.has("front"):
		var point:=Vector3(profile.front[0],y,profile.front[1])
		entrance=x.affine_inverse()*point
		var diff_x:=absf(entrance.x)-hx
		var diff_z:=absf(entrance.z)-hz
		front_side=(2 if entrance.x>0 else 3) if diff_x>diff_z else (0 if entrance.z>0 else 1)
	for side in 4:
		var len_ := w if side < 2 else dp; var s := 1.0 if side % 2 == 0 else -1.0
		var n := maxi(1, int((len_ - 1.1) / 2.75))
		var right := x.basis * (Vector3(s, 0, 0) if side < 2 else Vector3(0, 0, -s))
		var out_v := right.cross(Vector3.UP).normalized() * -1.0
		out_v = x.basis * (Vector3(0, 0, s) if side < 2 else Vector3(s, 0, 0))
		var face: Vector3 = P.call(0, 0, s * (hz + 0.045)) if side < 2 else P.call(s * (hx + 0.045), 0, 0)
		var along:float=s*(entrance.x if side<2 else -entrance.z)
		var doorway:=clampi(floori((along/len_+.5)*n),0,n-1) if profile.has("front") else 0
		for k in n:
			var at := face + right * ((k + 0.5) * len_ / n - len_ / 2)
			if side==front_side and k==doorway:
				pic(9, at + Vector3.UP * base, right, Vector2(1.05, 2.15), false)
				var form:=Transform3D(Basis(right,Vector3.UP,out_v),at)
				var porch:=form.translated_local(Vector3(0,0,.646))
				box("stone",porch.translated_local(Vector3.DOWN*.94),Vector3(1.71,.94+base-.021,1.303),Color("8e8a82"))
				add_deck(porch,1.71,1.303,y+base-.021)
				for step_ in 2:
					var height_:=base-.202-.174*step_
					var step_form:=form.translated_local(Vector3(0,0,1.443+.307*step_))
					box("stone",step_form.translated_local(Vector3.DOWN*.82),Vector3(1.633,.82+height_,.318),Color("928d86"))
					add_deck(step_form,1.633,.318,y+height_)
				box("metal",form.translated_local(Vector3(0,base+2.331,.779)).rotated_local(Vector3.RIGHT,.095),Vector3(1.762,.074,1.674),rc,true)
				for j in [-1,1]:
					box("paint",form.translated_local(Vector3(.571*j,base-.009,0)),Vector3(.095,2.214,.157),white,true)
					box("enamel",form.translated_local(Vector3(.787*j,base+2.229,.738)),Vector3(.059,.081,1.523),white,true)
				box("paint",form.translated_local(Vector3(0,base+2.121,.012)),Vector3(1.211,.107,.166),white,true)
				continue
			for fl in (2 if two else 1):
				var wy := base + (0.82 if not two else 0.78 + fl * 2.75)
				var w_sz := Vector2(1.42, 1.48) if win_cell != 10 else Vector2(1.62, 1.46)
				var window_basis:=Basis(right,Vector3.UP,out_v)
				var origin:=at+Vector3.UP*wy
				# The window texture used to be hidden behind its own solid trim.
				# Keep the plane behind the glazing and instance the real frame.
				var border:=right*(w_sz.x*.5+.063)
				var foot:=origin-out_v*.021-Vector3.UP*.066
				var head:=foot+Vector3.UP*(w_sz.y+.138)
				quad("paint",foot-border,foot+border,head+border,head-border,white,Rect2(0,0,w_sz.x,w_sz.y))
				blocks.room(Transform3D(window_basis,origin),w_sz.x,w_sz.y)

# ------------------------------------------------------------------ 2. Stalinist Empire Architecture (2-4 storeys, Lenin & Shashina Avenues)
func stalin(b: Dictionary) -> void:
	var r: Array = b.rect; var y: float = b.y; var p := PackedVector2Array(); var ps: Array = b.poly
	if ps.is_empty():
		var c := cos(r[4]); var s := sin(r[4])
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			var u: float = q[0] * r[2] / 2; var v: float = q[1] * r[3] / 2
			p.append(Vector2(r[0] + u * c - v * s, r[1] + u * s + v * c))
	else:
		for q in ps: p.append(Vector2(q[0], q[1]))
	block(p); if Geometry2D.is_polygon_clockwise(p): p.reverse()
	var lv := maxi(2, int(b.lv))
	var fh := 3.45
	var base := 0.85
	var H := base + lv * fh + 0.55
	var col := Color(STALIN_C[rng.randi() % STALIN_C.size()])
	match int(b.id):
		28965737:col=Color("dfd0ac")
		28965738:col=Color("f1e7db")
		28943873:col=Color("d9bb6c")
		28943651:col=Color("dcbf7c")
		28966405:col=Color("cbc2ab")
		28937830:col=Color("d3cabe")
		88734664:col=Color("d6cfbf")
	var profile:Dictionary=b.get("survey",{})
	if profile.has("wall"):col=Color(profile.wall)
	var material:String=CLADDING.get(profile.get("fabric",""),"plaster")
	var trim:=Color(profile.get("trim","f0eee3"))
	var plinth_c:=Color(profile.get("socle","666159"))
	var n := p.size(); var longest := 0
	for k in n:
		if p[k].distance_to(p[(k + 1) % n]) > p[longest].distance_to(p[(longest + 1) % n]) + 0.5: longest = k

	for k in n:
		var a := p[(k + 1) % n]; var e := p[k]; var L := a.distance_to(e)
		if L < 0.4: continue
		var A := Vector3(a.x, y, a.y); var E := Vector3(e.x, y, e.y)
		var right := (E - A).normalized(); var out := right.cross(Vector3.UP); var U := Vector3.UP
		var wall_bs := Basis(right, U, out)
		# Dark rusticated stone plinth + warm pastel classical facade + ground-floor belt course + stepped roof entablature
		quad("stone", A - U * 3.38 + out * 0.08, E - U * 3.38 + out * 0.08, E + U * base + out * 0.08, A + U * base + out * 0.08, plinth_c, Rect2(0, 0, L, base + 3.38))
		# Slightly deeper warm tone on ground floor below the first-floor classical belt cornice
		quad(material, A + U * base, E + U * base, E + U * (base + fh), A + U * (base + fh), col * 0.93, Rect2(0, 0, L, fh))
		quad(material, A + U * (base + fh), E + U * (base + fh), E + U * H, A + U * H, col, Rect2(0, 0, L, H - base - fh))
		# Inter-storey classical white belt cornice above ground floor
		box("paint", Transform3D(wall_bs, (A + E) * 0.5 + U * (base + fh - 0.10) + out * 0.06), Vector3(L + 0.12, 0.18, 0.14), trim, true)
		# Crown frieze & projecting classical cornice at roofline
		box("paint", Transform3D(wall_bs, (A + E) * 0.5 + U * (H - 0.48) + out * 0.07), Vector3(L + 0.16, 0.24, 0.16), trim, true)
		box("paint", Transform3D(wall_bs, (A + E) * 0.5 + U * (H - 0.24) + out * 0.15), Vector3(L + 0.36, 0.26, 0.32), trim, true)
		# Corner & rhythmic vertical white classical pilasters rising from belt course to frieze
		for sgn: float in [-1.0, 1.0]:
			var cp: Vector3 = (A if sgn < 0 else E) + right * (-sgn * 0.22) + out * 0.05
			box("paint", Transform3D(wall_bs, cp + U * base), Vector3(0.44, H - base - 0.45, 0.12), trim)

		blocks.plumbing(Transform3D(wall_bs,A),L,H,true)
		var step := 3.25; var m := int((L - 1.0) / step); var front := (k == longest or L > 22.0)
		for i in m:
			var u_pos := (i + 0.5) * L / m
			var at := A + right * u_pos + out * 0.045
			# Pilaster between every 2 window bays on longer facades
			if L > 11.0 and i > 0 and i % 2 == 0:
				var pil_p := A + right * (i * L / m) + out * 0.055
				box("paint", Transform3D(wall_bs, pil_p + U * (base + fh)), Vector3(0.38, H - base - fh - 0.45, 0.12), trim)
				box("paint", Transform3D(wall_bs, pil_p + U * (H - 0.65) + out * 0.03), Vector3(0.52, 0.18, 0.18), trim, true)
			var retail: bool = blocks.shop(b,at,out)
			var entry: bool = front and (i % 5 == 2) and not retail
			var has_bal: bool = L > 14.0 and lv >= 3 and (i % 4 in [1, 3]) and not entry
			for f in lv:
				var wy := base + f * fh + 0.78
				var q := at + U * wy
				if retail and not f:continue
				if entry and f == 0:
					blocks.stairwell(Transform3D(wall_bs,at+out*.019),true)
					box("stone", Transform3D(wall_bs, at + out * 0.75 - U * 0.8), Vector3(2.8, 0.95, 1.5), plinth_c)
					# Classical entrance portal columns & entablature hood
					for ps_s in [-1.15, 1.15]:
						box("paint", Transform3D(wall_bs, at + right * ps_s + out * 0.22 + U * 0.12), Vector3(0.32, 3.05, 0.36), trim)
					box("paint", Transform3D(wall_bs, at + out * 0.32 + U * 3.12), Vector3(2.95, 0.28, 0.65), trim, true)
					continue
				if has_bal and f >= 1 and f < lv - 1:
					blocks.terrace(Transform3D(wall_bs,q-U*.62),true)
					continue
				var w_sz := Vector2(1.68,1.98)
				blocks.room(Transform3D(wall_bs,q),w_sz.x,w_sz.y,true)
				# Classical white window architrave surround & upper hood-mould (сандрик)
				var hw_s := right * (w_sz.x * 0.5 + 0.11)
				var top_h := 0.16 if (f == 1 or f == lv - 1) else 0.08
				quad("paint", q - hw_s - U * 0.09 - out * 0.01, q + hw_s - U * 0.09 - out * 0.01, q + hw_s + U * (w_sz.y + top_h) - out * 0.01, q - hw_s + U * (w_sz.y + top_h) - out * 0.01, trim, Rect2(0, 0, w_sz.x, w_sz.y))

	# Cobalt-blue, teal, or terracotta-red 4-slope hipped metal roofs (matching Google Maps lenina_ave_z19.jpg!)
	var rcol_s: String = b.roof if b.roof != "" else "2b5ec8"
	var rc := dull(rcol_s, 0.10)
	if ps.is_empty():
		hip(r, y + H, rc,profile.get("shape")=="gable")
	else:
		poly_hip(p, y + H, rc, r)

# ------------------------------------------------------------------ 3. 1970s Silica-Brick & Panel Multi-Storey Blocks (Series 1-447 & 1-464)
func flat(b: Dictionary) -> void:
	var r: Array = b.rect; var y: float = b.y; var p := PackedVector2Array(); var ps: Array = b.poly; var hall: bool = b.kind == "hall"
	if ps.is_empty():
		var c := cos(r[4]); var s := sin(r[4])
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			var u: float = q[0] * r[2] / 2; var v: float = q[1] * r[3] / 2
			p.append(Vector2(r[0] + u * c - v * s, r[1] + u * s + v * c))
	else:
		for q in ps: p.append(Vector2(q[0], q[1]))
	block(p); if Geometry2D.is_polygon_clockwise(p): p.reverse()

	var is_flat: bool = b.kind == "flat"
	var fh := 2.95 if is_flat else 3.35
	var parapet := 0.95 if is_flat else 0.55
	var H: float = (b.lv * fh + 0.65 + parapet) if not hall else (8.2 + rng.randf() * 2.8)
	# Leninogorsk 5-storeys (docs/photos/1.jpg & Osipenko 1..9): crisp grey-white silica brick with red-brick top parapet & corner accents!
	var silica: bool = is_flat and rng.randf() < 0.82
	var mat := "brickw" if (silica or (is_flat and rng.randf() < 0.5)) else "plaster"
	var col := Color(0.87, 0.87, 0.85) if silica else (Color(0.78, 0.52, 0.40) if mat == "brickw" else Color(PLASTER[rng.randi() % PLASTER.size()]))
	var red_brick := Color(0.68, 0.31, 0.22)
	if b.id==28994762:
		mat="brickw"
		silica=true
		col=Color("d9c6a9")
		red_brick=Color("984c39")
	if b.id==28999858:
		mat="plaster"
		silica=false
		col=Color("eac881")
	var profile:Dictionary=b.get("survey",{})
	if profile.has("wall"):col=Color(profile.wall)
	if profile.has("trim"):red_brick=Color(profile.trim)
	mat=CLADDING.get(profile.get("fabric",""),mat)
	var use_red_trim:bool=silica and not hall and (not profile.has("fabric") or profile.get("fabric")=="silicate" and profile.has("trim"))

	var n := p.size(); var longest := 0
	for k in n:
		if p[k].distance_to(p[(k + 1) % n]) > p[longest].distance_to(p[(longest + 1) % n]) + 0.5: longest = k

	longest=surveyed_front(p,profile,longest)
	var is_tower: bool = is_flat and float(r[2]) < 23.0 and float(r[3]) < 22.0   # Osipenko 1,3,5,7,9 single-entrance 1-447C-40 square towers!
	for k in n:
		var a := p[(k + 1) % n]; var e := p[k]; var L := a.distance_to(e)
		if L < 0.3: continue
		var A := Vector3(a.x, y, a.y); var E := Vector3(e.x, y, e.y)
		var right := (E - A).normalized(); var out := right.cross(Vector3.UP); var U := Vector3.UP
		var wall_bs := Basis(right, U, out)
		quad("stone", A - U * 3.07 + out * 0.06, E - U * 3.07 + out * 0.06, E + U * 0.65 + out * 0.06, A + U * 0.65 + out * 0.06, Color(profile.get("socle","75736e")), Rect2(0, 0, L, 3.72))
		var body_top := (H - parapet) if use_red_trim else H
		quad(mat, A + U * 0.65, E + U * 0.65, E + U * body_top, A + U * body_top, col, Rect2(0, 0, L, body_top - 0.65))
		if use_red_trim:
			# Signature Tatarstan red-brick upper parapet band & corner pilasters (exact match to docs/photos/1.jpg!)
			quad("brickw", A + U * body_top + out * 0.02, E + U * body_top + out * 0.02, E + U * H + out * 0.02, A + U * H + out * 0.02, red_brick, Rect2(0, 0, L, parapet))
			var cw := minf(1.05, L * 0.12)
			quad("brickw", A + U * 0.65 + out * 0.02, A + right * cw + U * 0.65 + out * 0.02, A + right * cw + U * body_top + out * 0.02, A + U * body_top + out * 0.02, red_brick, Rect2(0, 0, cw, body_top - 0.65))
			quad("brickw", E - right * cw + U * 0.65 + out * 0.02, E + U * 0.65 + out * 0.02, E + U * body_top + out * 0.02, E - right * cw + U * body_top + out * 0.02, red_brick, Rect2(0, 0, cw, body_top - 0.65))
		box("paint", Transform3D(wall_bs, (A + E) * 0.5 + U * (H - 0.16) + out * 0.08), Vector3(L + 0.16, 0.18, 0.16), Color(0.86, 0.85, 0.82), true)

		if hall:
			var m_h := maxi(1, int(L / 5.0))
			for i in m_h: pic(10, A + right * ((i + 0.5) * L / m_h) + U * (H - 3.6) + out * 0.05, right, Vector2(3.4, 2.0))
			if k == longest: pic(17, A + right * L * 0.5 + U * 0.1 + out * 0.08, right, Vector2(3.6, 3.2), false)
			continue

		var step := 3.15 if is_flat else 2.85
		var m := maxi(1, int((L - 0.9) / step))
		var front:bool=k==longest
		blocks.plumbing(Transform3D(wall_bs,A),L,H,false)
		for i in m:
			var at := A + right * ((i + 0.5) * L / m) + out * 0.045
			var retail: bool=blocks.shop(b,at,out)
			var entry: bool = not retail and front and ((is_tower and i == m / 2) or (not is_tower and i % 6 == 3))
			var bal: bool = is_flat and not entry and ((is_tower and L > 14.0 and i in [1, m - 2]) or (L > 18.0 and i % 5 in [1, 3]))
			var w_cell: int = [10, 11, 14][rng.randi() % 3]
			for f in int(b.lv):
				var q := at + U * (0.65 + f * fh + 0.85)
				if retail and not f:continue
				if entry and f==0:
					blocks.stairwell(Transform3D(wall_bs,at+out*.024),false)
					continue
				if entry:
					blocks.room(Transform3D(wall_bs,q-U*.92),1.51,1.653)
					continue
				if bal and f>0:
					blocks.terrace(Transform3D(wall_bs,q-U*.79),false)
					continue
				var pw := 1.916 if w_cell==14 else 1.65
				blocks.room(Transform3D(wall_bs,q),pw,1.52 if is_flat else 1.88,not is_flat)

	var rcol: String = b.roof if b.roof != "" else (["93382f", "2b58bd", "646a6e"][rng.randi() % 3] if ps.is_empty() and not hall and rng.randf() < 0.35 else "")
	if profile.get("shape")=="flat":rcol=""
	if rcol != "":
		var rc := dull(rcol, 0.10 if b.osip != "" or b.roof != "" else 0.22)
		if ps.is_empty(): hip(r, y + H, rc,profile.get("shape")=="gable")
		else: poly_hip(p, y + H, rc, r)
		return
	var ix := Geometry2D.triangulate_polygon(p)
	for i in range(0, ix.size(), 3):
		var t := [p[ix[i]], p[ix[i + 1]], p[ix[i + 2]]]; if Geometry2D.is_polygon_clockwise(PackedVector2Array(t)): t.reverse()
		var v := []; for q in t: v.append(Vector3(q.x, y + H, q.y))
		quad("stone", v[2], v[1], v[0], v[0], Color(0.36, 0.36, 0.37), Rect2(0, 0, 4, 4))
	if not hall:
		# Only place chimneys over masonry. The bounding-box axis of an L- or
		# U-shaped building can be suspended over a street or a courtyard.
		var count:=maxi(1,int(r[2]/13.0))
		var roof_plane:=Transform3D(Basis(Vector3.UP,-r[4]),Vector3(r[0],y+H,r[1]))
		for i in count:
			var along:float=r[2]*((i+.5)/count-.5)
			for offset:float in [0.,.26,-.26,.387,-.387]:
				var flue:=roof_plane.translated_local(Vector3(along,-.092,r[3]*offset))
				var inside:=true
				for corner in [Vector3(-.669,0,-.526),Vector3(-.669,0,.526),Vector3(.669,0,.526),Vector3(.669,0,-.526)]:
					if not Geometry2D.is_point_in_polygon(v2(flue*corner),p):
						inside=false
						break
				if not inside:continue
				box("brickw",flue,Vector3(1.1,1.35,.85),red_brick if use_red_trim else Color("ad8d7e"))
				box("stone",flue.translated_local(Vector3.UP*1.35),Vector3(1.257,.137,.993),Color("b8ad99"))
				break

func hip(r: Array, top: float, col: Color,gable:=false) -> void:
	## A sheet metal roof with four slopes and brick vents.
	var x := Transform3D(Basis(Vector3(cos(r[4]), 0, sin(r[4])), Vector3.UP, Vector3(-sin(r[4]), 0, cos(r[4]))), Vector3(r[0], top, r[1]))
	var hx: float = r[2] / 2 + 0.55; var hz: float = r[3] / 2 + 0.55
	var rise := minf(hz * 0.42, 3.5); var rx := hx if gable else maxf(hx - hz * 0.88, 0.65)
	var sl := Vector2(hz, rise).length(); var white := Color(0.88, 0.87, 0.84)
	for s in [1.0, -1.0]:
		quad("metal", x * Vector3(-s * hx, 0, s * hz), x * Vector3(s * hx, 0, s * hz), x * Vector3(s * rx, rise, 0), x * Vector3(-s * rx, rise, 0), col, Rect2(0, 0, hx * 2, sl))
		quad("metal", x * Vector3(s * hx, 0, s * hz), x * Vector3(s * hx, 0, -s * hz), x * Vector3(s * rx, rise, 0), x * Vector3(s * rx, rise, 0), col, Rect2(0, 0, hz * 2, sl))
	quad("paint", x * Vector3(-hx, 0, -hz), x * Vector3(hx, 0, -hz), x * Vector3(hx, 0, hz), x * Vector3(-hx, 0, hz), white, Rect2(0, 0, hx * 2, hz * 2))
	var n := maxi(1, int(r[2] / 14.0))
	for i in n:
		box("brick", x.translated_local(Vector3((i + 0.5) * 2 * rx / n - rx, rise * 0.5, hz * 0.2 * (1 if i % 2 else -1))), Vector3(0.7, rise * 0.5 + 0.8, 0.55), Color(0.62, 0.58, 0.56))

func poly_hip(p: PackedVector2Array, top: float, col: Color, r: Array) -> void:
	## Hipped coloured sheet-metal roof for L-shaped and polygonal corner Stalinist buildings.
	var outer := Geometry2D.offset_polygon(p, 0.45)
	var op: PackedVector2Array = outer[0] if not outer.is_empty() else p
	if Geometry2D.is_polygon_clockwise(op): op.reverse()
	var inset_d := clampf(minf(r[2], r[3]) * 0.24, 1.8, 4.4)
	var inner_arr := Geometry2D.offset_polygon(op, -inset_d)
	if inner_arr.is_empty():
		hip(r, top, col); return
	var rise := inset_d * 0.58
	# Flat bottom overhang cap + upper roof plateau + sloped perimeter skirts
	var ix_bot := Geometry2D.triangulate_polygon(op)
	for i in range(0, ix_bot.size(), 3):
		var a0 := op[ix_bot[i]]; var a1 := op[ix_bot[i + 1]]; var a2 := op[ix_bot[i + 2]]
		quad("paint", Vector3(a0.x, top, a0.y), Vector3(a1.x, top, a1.y), Vector3(a2.x, top, a2.y), Vector3(a2.x, top, a2.y), Color(0.88, 0.87, 0.84), Rect2(0, 0, 4, 4))
	var inner: PackedVector2Array = inner_arr[0]
	if Geometry2D.is_polygon_clockwise(inner): inner.reverse()
	for sub: PackedVector2Array in inner_arr:
		var sp := sub; if Geometry2D.is_polygon_clockwise(sp): sp.reverse()
		var ix_top := Geometry2D.triangulate_polygon(sp)
		for i in range(0, ix_top.size(), 3):
			var b0 := sp[ix_top[i]]; var b1 := sp[ix_top[i + 1]]; var b2 := sp[ix_top[i + 2]]
			quad("metal", Vector3(b2.x, top + rise, b2.y), Vector3(b1.x, top + rise, b1.y), Vector3(b0.x, top + rise, b0.y), Vector3(b0.x, top + rise, b0.y), col, Rect2(0, 0, 5, 5))
	var n_o := op.size(); var n_i := inner.size()
	var closest_i := func(pt: Vector2) -> Vector2:
		var best := inner[0]; var bd := 1e9
		for k in n_i:
			var cp := Geometry2D.get_closest_point_to_segment(pt, inner[k], inner[(k + 1) % n_i])
			var dd := cp.distance_to(pt)
			if dd < bd: bd = dd; best = cp
		return best
	for k in n_o:
		var a := op[(k + 1) % n_o]; var e := op[k]
		var ia: Vector2 = closest_i.call(a); var ie: Vector2 = closest_i.call(e)
		quad("metal", Vector3(a.x, top, a.y), Vector3(e.x, top, e.y), Vector3(ie.x, top + rise, ie.y), Vector3(ia.x, top + rise, ia.y), col, Rect2(0, 0, a.distance_to(e), Vector2(inset_d, rise).length()))

# ------------------------------------------------------------------ 4. Osipenko Garages, Yards & Playground
func yard() -> void:
	preload("res://game/osipenko.gd").new(self,261).build()
	preload("res://game/courtyard.gd").new(self).build()

static func dull(c: String, k := 0.22) -> Color: return Color(c).lerp(Color(0.42, 0.41, 0.40), k)
static func v2(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
func gy(x: float, z: float) -> Vector3: return Vector3(x, world.ground(x, z), z)

# ------------------------------------------------------------------ 5. MultiMesh Helpers, Benches & Lamps
func many(mesh: Mesh, xs: Array, cols: Array, dist: float, shadow := true) -> void:
	if xs.is_empty(): return
	if hedge and mesh==hedge and mesh.has_method("plant"):
		mesh.call("plant",self,xs,dist)
		return
	var g := {}
	for i in xs.size(): g.get_or_add(Vector2i(floori(xs[i].origin.x / 100), floori(xs[i].origin.z / 100)), []).append(i)
	for k in g:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = not cols.is_empty(); m.mesh = mesh; m.instance_count = g[k].size()
		for j in g[k].size(): m.set_instance_transform(j, xs[g[k][j]]); if m.use_colors: m.set_instance_color(j, cols[g[k][j]])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.visibility_range_end = dist; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func shape(build_fn: Callable) -> ArrayMesh:
	var old := parts
	var was_cached:=restoring
	restoring=false
	parts = {}
	build_fn.call()
	var m := ArrayMesh.new()
	var all := {}
	for key: String in parts:
		var mat := key.get_slice("|", 0)
		var src: Batch = parts[key]
		if not all.has(mat):
			all[mat] = src
			continue
		var b: Batch = all[mat]
		var offset := b.v.size()
		b.v.append_array(src.v)
		b.n.append_array(src.n)
		b.c.append_array(src.c)
		b.u.append_array(src.u)
		if not src.extent.is_empty():
			if b.extent.size()<offset:b.extent.resize(offset)
			b.extent.append_array(src.extent)
		b.t.append_array(src.t)
		for index in src.i: b.i.append(offset + index)
	for mat: String in all:
		var b: Batch = all[mat]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.v
		a[Mesh.ARRAY_NORMAL] = b.n
		a[Mesh.ARRAY_TEX_UV] = b.u
		if not b.extent.is_empty():
			b.extent.resize(b.u.size())
			a[Mesh.ARRAY_TEX_UV2]=b.extent
		a[Mesh.ARRAY_COLOR] = b.c
		a[Mesh.ARRAY_TANGENT] = b.t
		a[Mesh.ARRAY_INDEX] = b.i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count()-1,mats[mat])
	parts = old
	restoring=was_cached
	return m

func at_(x: float, y: float, z: float, r := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(r), Vector3(x, y, z))

func benches() -> void:
	var wood := Color(0.62, 0.40, 0.24); var iron := Color(0.10, 0.11, 0.11)
	var park := shape(func() -> void:
		for i in 4: box("wood", at_(0, 0.42, -0.2 + i * 0.125), Vector3(1.8, 0.035, 0.105), wood, true)
		for i in 3: box("wood", at_(0, 0.56 + i * 0.135, -0.285 - i * 0.035, Vector3(-0.22, 0, 0)), Vector3(1.8, 0.11, 0.032), wood, true)
		for s in [-0.72, 0.72]:
			box("paint", at_(s, 0, 0.17), Vector3(0.05, 0.42, 0.06), iron); box("paint", at_(s, 0, -0.25, Vector3(-0.1, 0, 0)), Vector3(0.05, 0.95, 0.06), iron); box("paint", at_(s, 0.385, -0.03), Vector3(0.05, 0.04, 0.5), iron, true); box("paint", at_(s, 0.62, 0.0), Vector3(0.05, 0.035, 0.46), iron, true); box("paint", at_(s, 0.42, 0.19), Vector3(0.05, 0.2, 0.04), iron))
	var log_ := shape(func() -> void:
		for i in 2: box("wood", at_(0, 0.42, -0.12 + i * 0.21), Vector3(1.9, 0.06, 0.2), Color(0.55, 0.45, 0.34), true)
		for i in 2: box("wood", at_(0, 0.62 + i * 0.2, -0.29 - i * 0.03, Vector3(-0.14, 0, 0)), Vector3(1.9, 0.15, 0.045), Color(0.55, 0.45, 0.34), true)
		for s in [-0.7, 0.7]: box("wood", at_(s, -0.25, -0.02), Vector3(0.19, 0.67, 0.4), Color(0.42, 0.34, 0.27)); box("wood", at_(s, 0.1, -0.31, Vector3(-0.12, 0, 0)), Vector3(0.12, 0.86, 0.07), Color(0.42, 0.34, 0.27)))
	var a := []; var b := []
	for s in d.spots + d.benches:
		s.y = world.ground(s.x, s.z) + lift(s.x, s.z)
		# These two postcard viewpoints are open lawn. Keep their map and
		# album indices, without instancing furniture or adding a rail.
		if s.name in ["Монумент нефти", "Нижнее озеро"]:
			s.photo_only = true
			continue
		var x := Transform3D(Basis(Vector3.UP, atan2(s.dx, s.dz)), Vector3(s.x, s.y, s.z))
		var park_axis := Vector2(s.x - 394.1, s.z - 198.1)
		var boulevard := absf(park_axis.dot(Vector2(0.731, 0.682))) < 14 and park_axis.length() < 220
		var pave: bool = (s.x > 10 and s.x < 46 and s.z > 40 and s.z < 68) or boulevard or "озеро" in s.name or world.on(s.x + s.dx * 1.6, s.z + s.dz * 1.6).g > 0.3 or "ротонда" in s.name or "Пирс" in s.name
		if not s.get("custom",false): (a if pave else b).append(x)
		var side := Vector2(s.dz, -s.dx); var c := Vector2(s.x - s.dx * 0.1, s.z - s.dz * 0.1); rail(c - side * 0.8, c + side * 0.8)
	many(park, a, [], 280.0); many(log_, b, [], 280.0)

func light_materials() -> void:
	mats.lamp = ShaderMaterial.new(); mats.lamp.shader = Shader.new(); mats.lamp.shader.code = "shader_type spatial; global uniform float night; void fragment(){ ALBEDO = vec3(0.92,0.90,0.84); ROUGHNESS = 0.28; EMISSION = vec3(1.0,0.72,0.38) * night * 5.0; }"

func lamps() -> void:
	var dark := Color(0.11, 0.14, 0.13); var grey := Color(0.62, 0.61, 0.58)
	var park := shape(func() -> void:
		box("paint", at_(0, -0.2, 0), Vector3(0.24, 0.65, 0.24), dark); box("paint", at_(0, 0.4, 0), Vector3(0.085, 2.85, 0.085), dark)
		box("paint", at_(0, 3.05, 0), Vector3(0.86, 0.05, 0.06), dark, true)
		for lx in [-0.38, 0.38]:
			box("paint", at_(lx, 3.08, 0), Vector3(0.22, 0.04, 0.22), dark, true)
			box("lamp", at_(lx, 3.12, 0), Vector3(0.18, 0.28, 0.18), dark)
			box("paint", at_(lx, 3.40, 0), Vector3(0.26, 0.04, 0.26), dark, true))
	var road := shape(func() -> void: box("stone", at_(0, -0.3, 0), Vector3(0.2, 7.3, 0.2), grey); box("paint", at_(-0.75, 6.95, 0, Vector3(0, 0, -0.12)), Vector3(1.6, 0.06, 0.06), grey, true); box("paint", at_(-1.65, 7.0, 0), Vector3(0.62, 0.1, 0.24), Color(0.4, 0.42, 0.42)); box("lamp", at_(-1.65, 6.95, 0), Vector3(0.5, 0.05, 0.18), grey, true))
	var a := []; var b := []
	for l in d.lamps:
		var pt := Vector2(l[0], l[1])
		var rel := pt - Vector2(394.1, 198.1)
		var dist := rel.dot(Vector2(-0.682, 0.731))
		var normal := Vector2(0.731, 0.682)
		var off := rel.dot(normal)
		if not l[3] and dist > 26 and dist < 186 and absf(off - 3.5) < 0.3:
			pt += normal * (11.5 - off)
		var x := Transform3D(Basis(Vector3.UP, l[2]), gy(pt.x, pt.y))
		rail(pt - Vector2(0.08, 0), pt + Vector2(0.08, 0))
		(b if l[3] else a).append(x)
		lamp_pos.append(x * (Vector3(-1.65, 6.7, 0) if l[3] else Vector3(0, 3.3, 0)))
	many(park, a, [], 420.0); many(road, b, [], 600.0)
	lamp_halos=LampMist.new()
	add_child(lamp_halos)
	lamp_halos.install(lamp_tones)
	for i in 16: var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.74, 0.42); o.omni_range = 19.0; o.omni_attenuation = 1.0; o.light_energy = 0; o.light_volumetric_fog_energy = 1.4; o.visible = false; add_child(o); lights.append(o)

func light_near(p: Vector3, night: float) -> void:
	if lamp_halos:lamp_halos.update(p,night)
	for light in floodlights:
		var fade:=1.-smoothstep(215.,326.,light.position.distance_to(p))
		light.visible=night*fade>.015
		light.light_energy=24.*night*fade
	if night < 0.02:
		for o in lights: o.visible = false
		return
	var near := []
	for q in lamp_pos: var e := q.distance_squared_to(p); if e < 7200.0: near.append([e, q])
	near.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for i in lights.size():
		lights[i].visible = i < near.size()
		if i<near.size():
			var source:Vector3=near[i][1]
			var lamp:=lights[i]
			lamp.position=source
			lamp.light_color=lamp_tones.get(source,Color(1.0,.786,.541))
			lamp.light_energy=6.5*lamp_weights.get(source,1.)*night*clampf(2.2-sqrt(near[i][0])/38.,0.,1.)

func road_z(x: float) -> float:
	var k := [[-168.654,.118],[-150.92,-7.08],[134.42,1.33],[150.5,4.36]]
	for i in 3: if x < k[i + 1][0]: return lerpf(k[i][1], k[i + 1][1], clampf((x - k[i][0]) / (k[i + 1][0] - k[i][0]), 0, 1))
	return 6.28

func stairs() -> void:
	preload("res://game/ascent.gd").new(self,157).build()

# ------------------------------------------------------------------ 7. White Rotunda "ЛЕНИНОГОРСК", Mosaics + Blue Bridge & Pushka Spring
func plain(col: Color, tex := "white_plaster_02", scale_ := 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * scale_; m.roughness = 0.9
	if ResourceLoader.exists("res://tex/%s_l.jpg" % tex): m.albedo_texture = load("res://tex/%s_l.jpg" % tex); m.normal_enabled = true; m.normal_texture = load("res://tex/%s_n.jpg" % tex); m.normal_scale = 0.6
	return m

func put(mesh: Mesh, x: Transform3D, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.transform = x; i.material_override = m; add_child(i); return i
func cyl(r1: float, r2: float, h: float, n := 28) -> CylinderMesh:
	var c := CylinderMesh.new(); c.bottom_radius = r1; c.top_radius = r2; c.height = h; c.radial_segments = n; c.rings = 1; return c
func bx(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = s; return b

func mosaics() -> void:
	## Soviet zoomorphic concrete-and-smalt mosaic sculptures with raw concrete rims + blue steel footbridge (docs/photos/4.jpg!).
	var mos_m := StandardMaterial3D.new(); mos_m.albedo_texture = load("res://tex/mosaic.jpg"); mos_m.uv1_triplanar = true; mos_m.uv1_scale = Vector3.ONE * 0.48; mos_m.roughness = 0.32; mos_m.uv1_triplanar_sharpness = 8.0
	var conc_m := plain(Color(0.62, 0.60, 0.57), "concrete_wall_006", 0.55)
	var shapes := [
		# Sculpture 0: rooster/horse-like zoomorphic openwork figure (left of docs/photos/4.jpg)
		[301.5, -182.2, 0.48, PackedVector2Array([Vector2(-1.8, -0.5), Vector2(-1.85, 2.0), Vector2(-1.4, 2.35), Vector2(-0.15, 2.2), Vector2(0.15, 1.35), Vector2(0.45, 1.35), Vector2(0.42, 2.35), Vector2(0.85, 2.55), Vector2(1.35, 2.35), Vector2(1.42, 1.55), Vector2(1.25, 0.55), Vector2(0.55, 0.25), Vector2(0.1, -0.5), Vector2(-0.35, -0.5), Vector2(-0.4, 0.45), Vector2(-1.1, 0.45), Vector2(-1.25, -0.5)]), [[-0.85, 1.72, 0.46], [-1.1, 0.92, 0.34]]],
		# Sculpture 1: camel/lion-like openwork figure (right of docs/photos/4.jpg)
		[305.2, -177.0, 1.15, PackedVector2Array([Vector2(-1.55, -0.5), Vector2(-1.6, 1.55), Vector2(-0.95, 1.85), Vector2(-0.45, 1.45), Vector2(-0.15, 2.0), Vector2(1.35, 2.05), Vector2(1.6, 1.55), Vector2(1.55, -0.5), Vector2(0.85, -0.5), Vector2(0.75, 0.55), Vector2(0.15, 0.55), Vector2(0.05, -0.5)]), [[-0.95, 1.35, 0.24], [0.65, 1.32, 0.34]]],
		# Sculpture 2: third companion mosaic stele
		[298.2, -175.4, -0.82, PackedVector2Array([Vector2(-0.85, -0.5), Vector2(-0.95, 1.35), Vector2(-0.35, 2.3), Vector2(0.45, 2.45), Vector2(0.95, 2.0), Vector2(0.75, 0.7), Vector2(0.8, -0.5)]), [[0.08, 1.65, 0.28]]],
	]
	for e in shapes:
		var tr_m := Transform3D(Basis(Vector3.UP, e[2]), gy(e[0], e[1]))
		var poly: PackedVector2Array = e[3]; var holes: Array = e[4]
		# 1. Raw weathered grey concrete outer frame
		var g_conc := CSGCombiner3D.new(); g_conc.transform = tr_m; add_child(g_conc)
		var p_conc := CSGPolygon3D.new(); p_conc.depth = 0.44; p_conc.polygon = poly; g_conc.add_child(p_conc)
		for h in holes:
			var c := CSGCylinder3D.new(); c.radius = h[2]; c.height = 1.8; c.sides = 22; c.rotation.x = PI / 2; c.position = Vector3(h[0], h[1], -0.22); c.operation = CSGShape3D.OPERATION_SUBTRACTION; g_conc.add_child(c)
		g_conc.material_override = conc_m
		# 2. Recessed vibrant smalt mosaic inset panels (leaving 11 cm concrete rim all around!)
		var in_arr := Geometry2D.offset_polygon(poly, -0.11)
		if not in_arr.is_empty():
			var g_mos := CSGCombiner3D.new(); g_mos.transform = tr_m.translated_local(Vector3(0, 0, 0.02)); add_child(g_mos)
			for sub: PackedVector2Array in in_arr:
				var p_mos := CSGPolygon3D.new(); p_mos.depth = 0.48; p_mos.polygon = sub; g_mos.add_child(p_mos)
			for h in holes:
				var c2 := CSGCylinder3D.new(); c2.radius = h[2] + 0.09; c2.height = 1.9; c2.sides = 22; c2.rotation.x = PI / 2; c2.position = Vector3(h[0], h[1], -0.24); c2.operation = CSGShape3D.OPERATION_SUBTRACTION; g_mos.add_child(c2)
			g_mos.material_override = mos_m
		rail(v2(tr_m * Vector3(-1.6, 0, -0.22)), v2(tr_m * Vector3(1.5, 0, -0.22)))

	# Blue painted steel lattice pedestrian bridge right behind the mosaics (visible in docs/photos/4.jpg!)
	var br_p := gy(311.0, -178.5) + Vector3.UP * 0.35
	var br_x := Transform3D(Basis(Vector3.UP, 0.52), br_p)
	var blue_ir := Color(0.16, 0.42, 0.78)
	box("wood", br_x, Vector3(2.2, 0.14, 9.6), Color(0.54, 0.44, 0.34), true)
	add_deck(br_x, 2.2, 9.6, br_p.y + 0.14)
	for sgn in [-1.0, 1.0]:
		box("paint", br_x.translated_local(Vector3(sgn * 1.04, 1.02, 0)), Vector3(0.06, 0.06, 9.6), blue_ir, true)
		box("paint", br_x.translated_local(Vector3(sgn * 1.04, 0.06, 0)), Vector3(0.07, 0.08, 9.6), blue_ir, true)
		for pi in 7:
			var z0 := -4.5 + pi * 1.5
			box("paint", br_x.translated_local(Vector3(sgn * 1.04, 0.08, z0)), Vector3(0.05, 0.96, 0.05), blue_ir)
			if pi < 6:
				box("paint", br_x * at_(sgn * 1.04, 0.54, z0 + 0.75, Vector3(0.72 * (1 if pi % 2 == 0 else -1), 0, 0)), Vector3(0.04, 0.04, 1.75), blue_ir, true)

func spring() -> void:
	preload("res://game/pushka.gd").new(self,192).build()

func register_pier_decks() -> void:
	var br_c := gy(1033.0, -68.0) + Vector3.UP * 0.28
	add_deck(Transform3D(Basis(Vector3.UP, 0.26), br_c), 5.2, 18.0, br_c.y + 0.18)

func build(progress:=Callable()) -> void:
	loading=progress
	await get_tiles()
	profile_started=Time.get_ticks_msec()
	await stage(13.,"Улицы и дома")
	d = world.d; rng.seed = 11
	if FileAccess.file_exists("res://data/yards.json"):
		yard_layout=JSON.parse_string(FileAccess.get_file_as_string("res://data/yards.json"))
		yards=yard_layout.get("anchors",{})
	wallmat("planks", "brown_planks_09", 1.7, 0.264, 0.0, 0.85, 0.0, 1.0, true)
	wallmat("wood", "brown_planks_09", 1.2, 0.264, 0.55, 0.85)
	wallmat("post", "brown_planks_09", 1.1, 0.264, 0.4, 0.9, 0.0, 1.0, true)
	wallmat("plaster", "white_plaster_02", 2.4, 0.252, 0.0, 0.92)
	wallmat("paint", "white_plaster_02", 1.5, 0.252, 0.0, 0.7, 0.0, 0.4)
	wallmat("stone", "concrete_wall_006", 2.2, 0.085, 0.0, 0.95)
	wallmat("siding_wall","white_plaster_02",2.4,.252,.0,.78,.0,.36)
	mats.siding_wall.set_shader_parameter("lap",1)
	wallmat("concrete_panel","concrete_wall_006",2.3,.085,.0,.926,.0,.64)
	mats.concrete_panel.set_shader_parameter("lap",2)
	wallmat("steel_wall","box_profile_metal_sheet",1.82,.053,.0,.693,.091,.886)
	mats.steel_wall.set_shader_parameter("sheet",true)
	mats.steel_wall.set_shader_parameter("finish_type",8)
	wallmat("brick", "brick_wall_10", 1.6, 0.045, 0.0, 0.9)
	wallmat("brickw", "brick_wall_10", 1.8, 0.045, 0.0, 0.9)
	wallmat("slate", "corrugated_iron", 1.6, 0.44, 0.0, 0.92, 0.0, 1.2)
	wallmat("metal", "box_profile_metal_sheet", 1.8, 0.053, 0.0, 0.48, 0.38, 1.0)
	for k in {"plaster": 0.38, "paint": 0.32, "stone": 0.58, "brickw": 0.62}.keys():
		mats[k].set_shader_parameter("pattern", {"plaster": 0.38, "paint": 0.32, "stone": 0.58, "brickw": 0.62}[k])
	mats.metal.set_shader_parameter("pattern", 0.55)
	wallmat("enamel", "white_plaster_02", 1.4, 0.252, 0.0, 0.38, 0.17, 0.14)
	mats.enamel.set_shader_parameter("pattern", 0.19)
	wallmat("steel", "concrete_wall_006", 1.2, 0.085, 0.0, 0.26, 0.74, 0.055)
	mats.steel.set_shader_parameter("pattern", 0.12)
	mats.facade = ShaderMaterial.new(); mats.facade.shader = load("res://game/sh/facade.gdshader"); mats.facade.set_shader_parameter("tex", load("res://tex/facade.png"))
	for w in d.water:
		var p := PackedVector2Array(); for q in w.poly: p.append(Vector2(q[0], q[1]))
		var r := Rect2(p[0], Vector2.ZERO); for q in p: r = r.expand(q)
		pools.append([r, p, w.y, w.get("start",.0), w.get("slope",.0)])
	light_materials()
	register_pier_decks()
	apartments = preload("res://game/apartments.gd").new(self)
	apartments.start()
	blocks=preload("res://game/block_details.gd").new(self)
	blocks.start()
	var photo_jubilee:=preload("res://game/streets/jubilee.gd").new(self,384)
	photo_jubilee.start()
	var photo_belinskogo:=preload("res://game/streets/belinskogo.gd").new(self,384)
	photo_belinskogo.start()
	var photo_vahitova:=preload("res://game/streets/vahitova.gd").new(self,384)
	photo_vahitova.start()
	var photo_tukaya:=preload("res://game/streets/tukaya.gd").new(self,384)
	photo_tukaya.start()
	var photo_kutuzova:=preload("res://game/streets/kutuzova.gd").new(self,384)
	photo_kutuzova.start()
	var photo_chaikovskogo:=preload("res://game/streets/chaikovskogo.gd").new(self,384)
	photo_chaikovskogo.start()
	var photo_sovetskaya:=preload("res://game/streets/sovetskaya.gd").new(self,384)
	photo_sovetskaya.start()
	var photo_gorky_street:=preload("res://game/streets/gorky_street.gd").new(self,384)
	photo_gorky_street.start()
	var photo_kuibysheva:=preload("res://game/streets/kuibysheva.gd").new(self,384)
	photo_kuibysheva.start()
	var photo_avenues:=preload("res://game/streets/avenues.gd").new(self,384)
	photo_avenues.start()
	var photo_murzina:=preload("res://game/streets/murzina.gd").new(self,341)
	photo_murzina.start()
	var private_rows:=preload("res://game/streets/bondarenko.gd").new(self,230)
	var ridge:=preload("res://game/streets/park_ridge.gd").new(self,230)
	var shkolnaya:=preload("res://game/streets/shkolnaya.gd").new(self,230)
	var victory:=preload("res://game/streets/victory_avenue.gd").new(self,230)
	var kamyshlinskaya:=preload("res://game/streets/west_lanes.gd").new(self,230)
	var current:=0
	for b in d.houses:
		current+=1
		if current%4==0:await stage(13.+28.*float(current)/d.houses.size())
		nearby(b.rect[0],b.rect[1])
		if int(b.id) in preload("res://game/retail.gd").SITES:continue
		if int(b.id) in preload("res://game/yunost.gd").SITES:continue
		if b.osip!="":
			if int(b.osip)%2==1:apartments.tower(b)
			else:preload("res://game/osipenko.gd").new(self,231).home(b)
		elif int(b.id) in preload("res://game/aquamarine.gd").BLOCKS:
			preload("res://game/aquamarine.gd").new(self,441).build(b)
		elif int(b.id) in [28994772,89137694]:
			preload("res://game/local_civic.gd").new(self,349).build(b)
		elif int(b.id) in preload("res://game/institutions.gd").FACADES:
			preload("res://game/institutions.gd").new(self,420).build(b)
		elif b.id==28964870:
			preload("res://game/college_workshop.gd").new(self,343).build(b)
		elif b.id==88734672:
			load("res://game/ikhlas_yard.gd").workshop(self,b)
		elif b.id==28965012:
			preload("res://game/boiler_house.gd").new(self,346).compound(b)
		elif b.id==28965753:
			preload("res://game/poolhouse.gd").new(self,291).build(b)
		elif b.id==31132527:
			preload("res://game/sanatorium.gd").new(self,376).build(b)
		elif b.id==94550920:
			preload("res://game/sportsbank.gd").new(self,690).lodge(b)
		elif b.id==94550855:
			preload("res://game/sportsbank.gd").new(self,710).school(b)
		elif ridge.replace_house(b):continue
		elif shkolnaya.replace_house(b):continue
		elif victory.replace_house(b):continue
		elif kamyshlinskaya.replace_house(b):continue
		elif photo_avenues.replace_house(b):continue
		elif photo_kuibysheva.replace_house(b):continue
		elif photo_gorky_street.replace_house(b):continue
		elif photo_sovetskaya.replace_house(b):continue
		elif photo_chaikovskogo.replace_house(b):continue
		elif photo_kutuzova.replace_house(b):continue
		elif private_rows.replace_house(b):continue
		elif photo_tukaya.replace_house(b):continue
		elif b.has("mz"):photo_murzina.build(b)
		elif photo_vahitova.replace_house(b):continue
		elif photo_belinskogo.replace_house(b):continue
		elif photo_jubilee.replace_house(b):continue
		elif b.kind in ["house", "cottage", "old"]: house(b)
		elif b.kind == "stalin": stalin(b)
		else: flat(b)
	nearby()
	await stage(41.,"Фасады и дворы")
	shkolnaya.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("kam"):
			nearby(outer.rect[0],outer.rect[1])
			kamyshlinskaya.replace_house(outer)
	nearby()
	kamyshlinskaya.finish()
	photo_avenues.finish()
	photo_kuibysheva.finish()
	photo_gorky_street.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("sov"):
			nearby(outer.rect[0],outer.rect[1])
			photo_sovetskaya.replace_house(outer)
	nearby()
	photo_sovetskaya.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("cg"):
			nearby(outer.rect[0],outer.rect[1])
			photo_chaikovskogo.replace_house(outer)
	nearby()
	photo_chaikovskogo.finish()
	photo_kutuzova.finish()
	private_rows.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("tuk"):
			nearby(outer.rect[0],outer.rect[1])
			photo_tukaya.replace_house(outer)
	nearby()
	photo_tukaya.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("vah"):
			nearby(outer.rect[0],outer.rect[1])
			photo_vahitova.replace_house(outer)
	nearby()
	photo_vahitova.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("mz"):
			nearby(outer.rect[0],outer.rect[1])
			photo_murzina.build(outer)
	nearby()
	photo_murzina.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("bel"):
			nearby(outer.rect[0],outer.rect[1])
			photo_belinskogo.replace_house(outer)
	nearby()
	photo_belinskogo.finish()
	for outer:Dictionary in world.city.houses:
		if outer.has("jub"):
			nearby(outer.rect[0],outer.rect[1])
			photo_jubilee.replace_house(outer)
	nearby()
	photo_jubilee.finish()
	blocks.display()
	blocks=null
	apartments = null
	await stage(43.,"Улица Осипенко")
	yard()
	await stage(45.,"Подъём к Белой ротонде")
	stairs()
	mosaics()
	spring()
	await Landmarks.build(self, world)
	await stage(65.,"Колесо обозрения")
	wheel = preload("res://game/ferris.gd").new(self, 670)
	wheel.build()
	preload("res://game/markers.gd").new(self,250).build()
	await stage(66.,"Парк Горького")
	preload("res://game/gorky.gd").new(self, 2000).build()
	ridge.build()
	await stage(66.8)
	preload("res://game/ropepark.gd").new(self,150).build()
	await stage(67.4)
	if d.park.has("spring"):preload("res://game/cool_spring.gd").new(self,174).build(d.park.spring)
	preload("res://game/woodland.gd").new(self,236).build()
	preload("res://game/streets/barkhat.gd").new(self,305).build()
	preload("res://game/streets/park_west.gd").new(self,255).build()
	preload("res://game/streets/park_hill.gd").new(self,150).build()
	preload("res://game/streets/opushka.gd").new(self,270).build()
	preload("res://game/streets/estrada.gd").new(self,241).build()
	await stage(68.,"Стадионы")
	preload("res://game/sportsbank.gd").new(self,340).build()
	preload("res://game/jubilee.gd").new(self,241).build()
	preload("res://game/geopark.gd").new(self,209).build()
	preload("res://game/gateposts.gd").new(self,667).build()
	await stage(70.,"Ледовые дворцы")
	preload("res://game/south.gd").new(self,441).build()
	await stage(71.)
	preload("res://game/yunost.gd").new(self,475).build()
	await stage(73.,"Аллея Буровиков")
	skate=preload("res://game/skate.gd").new(self,243)
	skate.build()
	yashlek=preload("res://game/streets/yashlek.gd").new(self,236)
	yashlek.build()
	preload("res://game/western.gd").new(self,349).build()
	await stage(74.,"Аттракционы")
	fair = preload("res://game/fair.gd").new(self,252)
	fair.build()
	await stage(76.,"Жилые кварталы")
	await preload("res://game/districts.gd").new(self).build()
	await stage(80.,"Магазины и рынок")
	preload("res://game/shops.gd").new(self,168).build()
	await stage(81.)
	preload("res://game/retail.gd").new(self,356).build()
	await stage(82.)
	preload("res://game/kuibysheva.gd").new(self,259).build()
	await stage(83.,"Станция Письмянка")
	preload("res://game/station.gd").new(self,313).build()
	preload("res://game/covered_bridge.gd").new(self,202).build()
	await stage(85.,"Городской транспорт")
	streets.build(self)
	await stage(85.7,"Дворы и игровые площадки")
	preload("res://game/streets/courts.gd").new(self,150).place(yard_layout)
	await stage(86.,"Панорама города")
	await flush()
	await stage(92.,"Скамьи и фонари")
	benches()
	lamps()
	await stage(93.,"Уличное освещение")
	loading=Callable()
