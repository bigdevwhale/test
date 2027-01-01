class_name Flora extends Node3D
## Nearby trees share a branching skeleton at two mesh resolutions.
## The same models become separate distant silhouettes in an off-screen atlas.
const CELL := 25.0
const KINDS := 11        # birch pine spruce linden maple rowan apple lilac willow hazel alder
# Columnar street trees reuse the tall broadleaf skeleton and both atlas
# seasons. The integer part indexes the species, the fraction selects its form.
const POPLAR := 10.5
const POPLAR_WIDTH := .591
const VARS := 4
const TALL := [15.0, 19.0, 17.0, 14.0, 13.0, 7.0, 4.5, 3.0, 9.2, 2.64, 10.96]
var frames:=PackedVector2Array()
var silhouette:ShaderMaterial
var visible_trees:=preload("res://game/nature/tree_filter.gd").new()
var fine:=preload("res://game/nature/fine_leaves.gd").new()
var conifers:=preload("res://game/nature/needles.gd").new()
var crown_shade:=preload("res://game/nature/crown_shade.gd").new()
var world: World
var r0 := 34.0
var r1 := 114.0
var meshes := []          # [kind * VARS + v][lod]
var mm := []              # the same, MultiMeshInstance3D
var cells := {}           # Vector2i -> {slot: PackedFloat32Array}
var trunks := {}          # Vector2i(4 m) -> [Vector3(x, z, radius)]
var at := Vector2(1e9, 1e9)
var leaf_mats := []
var bark_mats := []
var ground_mats: Array[ShaderMaterial] = []
var bake_view: SubViewport
var density := 1.0
const GRID := 8
var patches := []
var grassland:=preload("res://game/nature/meadow.gd").new()
var winter_cover:=false
var trailing_frost:=false

func shader(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://game/sh/%s.gdshader" % name); world.feed(m); return m

func materials() -> void:
	var leaf := ["leaf_birch","leaf_pine","leaf_spruce","tilia","tilia","tilia","leaf_broad","plants","salix","tilia","tilia"]
	var tint := [Color(.845,.914,.793),Color(.735,.833,.785),Color(.665,.797,.808),Color(.892,.969,.883),
			Color(.836,.926,.826),Color(.823,.89,.772),Color(.785,.87,.748),Color(.961,.951,.958),Color(.81,.928,.904),
			Color(.886,.978,.837),Color(.816,.93,.896)]
	for k in KINDS:
		var row := []; var rowb := []
		for lod in 3:
			var m := shader("leaf"); m.set_shader_parameter("tex", load("res://tex/%s.png" % leaf[k])); m.set_shader_parameter("tint", tint[k]); m.set_shader_parameter("thin", .221 if k in [1,2] else .48)
			m.set_shader_parameter("conifer",k in [1,2])
			m.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
			m.set_shader_parameter("species",k)
			# Shoots per card at each level. The wider cards of the middle tier
			# repeat more often to keep leaves at the same size.
			m.set_shader_parameter("sprays",[[1.,3.,1.],[1.,1.,1.],[1.,2.,1.]][2 if k==9 else 0 if k in [0,3,4,5,6,10] else 1][lod])
			m.set_shader_parameter("trailing",k in [0,8,10])
			if k==8:m.set_shader_parameter("wind",1.3)
			var b:=shader("bark")
			var scan:String=["tree_bark_03","knotted_pine_bark","pine_bark","bark_brown_02",
				"trident_maple_bark","tree_bark_03","bark_brown_02","trident_maple_bark",
				"bark_willow_02","tree_bark_03","bark_willow_02"][k]
			var names:={"tex":"d","nrm":"n","bark_depth":"h","bark_ao":"a","bark_rough":"r"}
			for param in names:
				b.set_shader_parameter(param,load("res://tex/%s_%s.jpg"%[scan,names[param]]))
			b.set_shader_parameter("bark_light",[.736,1.63,1.23,1.47,1.83,.617,1.38,1.62,.75,.713,.773][k])
			b.set_shader_parameter("species",k)
			b.set_shader_parameter("white_bark",preload("res://tex/bark_birch.jpg"))
			for q in [m, b]:
				q.set_shader_parameter("preview",1 if lod==2 else 0)
				if lod == 0: q.set_shader_parameter("far_fade", Vector2(r0 - 7, r0))
				if lod == 1: q.set_shader_parameter("near_fade", Vector2(r0 - 7, r0)); q.set_shader_parameter("far_fade", Vector2(r1 - 22, r1))
				if lod == 2: q.set_shader_parameter("wind", 0.0)
			if lod == 2: m.set_shader_parameter("flat_look", true)
			row.append(m); rowb.append(b)
		leaf_mats.append(row); bark_mats.append(rowb)

# ------------------------------------------------------------------ a tree
class Buf:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func add(m: ArrayMesh, mat: Material) -> void:
		if v.is_empty(): return
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
		var t := PackedFloat32Array(); t.resize(v.size() * 4)
		for k in v.size():
			var q := n[k].cross(Vector3.UP); q = Vector3.RIGHT if q.length() < 0.01 else q.normalized(); t[k * 4] = q.x; t[k * 4 + 1] = q.y; t[k * 4 + 2] = q.z; t[k * 4 + 3] = 1.0
		a[Mesh.ARRAY_TANGENT] = t; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, mat)

static func tube(b: Buf, pts: Array, rad: Array, sides: int, col: Array, uvh: float, sway: Array) -> void:
	var base := b.v.size(); var run := 0.0
	for k in pts.size():
		var d: Vector3 = (pts[min(k + 1, pts.size() - 1)] - pts[max(k - 1, 0)]).normalized(); var x := d.cross(Vector3(0.31, 0.1, 0.95)).normalized(); var y := x.cross(d)
		if k: run += pts[k].distance_to(pts[k - 1])
		for s in sides + 1:
			var a := TAU * s / sides; var nn := x * cos(a) + y * sin(a); b.v.append(pts[k] + nn * rad[k]); b.n.append(nn); b.u.append(Vector2(float(s) / sides, run / uvh)); var cc: Color = col[k]; cc.a = sway[k]; b.c.append(cc)
	for k in pts.size() - 1:
		for s in sides:
			var q := base + k * (sides + 1) + s; b.i.append_array([q, q + sides + 1, q + 1, q + 1, q + sides + 1, q + sides + 2])

func card(b: Buf, at_: Vector3, up: Vector3, side: Vector3, size: float, cell: int, grid: Vector2, hang: bool, mid: Vector3, rad: Vector3, rng: RandomNumberGenerator, h: float, bend := 0.0) -> void:
	## A leafy twig: stands on `at_` and grows along `up` (or hangs from it).
	var o := Vector2(cell % int(grid.x), cell / int(grid.x)); var base := b.v.size(); var g := rng.randf(); var f := -1.0 if rng.randf() < 0.5 else 1.0
	var face := up.cross(side).normalized()
	for r in 3 if bend != 0.0 else 2:
		var t := r / (2.0 if bend != 0.0 else 1.0)
		for s in 2:
			var p := at_ + up * size * t + side * size * (s - 0.5) * f + face * bend * size * t * t
			b.v.append(p); var q := (p - mid) / rad; var nn := (q + Vector3(0, 0.25, 0)).normalized(); b.n.append(nn)
			b.u.append((o + Vector2(0.01 + 0.98 * s, (0.01 + 0.98 * t) if hang else (0.99 - 0.98 * t))) / grid)
			var ao := clampf(0.34 + 0.62 * q.length() + 0.12 * q.y, 0.38, 1.0); b.c.append(Color(ao, g, clampf(p.y / h, 0, 1) ** 1.6, 0.35 + 0.65 * t))
		if r: var z := base + (r - 1) * 2; b.i.append_array([z, z + 1, z + 2, z + 1, z + 3, z + 2])

func hedge() -> ArrayMesh:
	# Coarse internal leafy shoots. The hedge class supplies woody stools,
	# individual leaves outside the core and its patch of exposed earth.
	var shrubs:=preload("res://game/nature/hedgerow.gd").new()
	var coarse:=[]
	var mat := shader("leaf")
	mat.set_shader_parameter("tex",preload("res://tex/tilia.png"))
	mat.set_shader_parameter("tint",Color(.681,.813,.654))
	mat.set_shader_parameter("thin",.317)
	mat.set_shader_parameter("wind",.31)
	mat.set_shader_parameter("species",3)
	mat.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
	for h:Dictionary in shrubs.HABITS:
		var m := ArrayMesh.new()
		var b := Buf.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 2279 if coarse.is_empty() else h.seed+11
		var half:float=h.rise[1]
		var wide:float=h.hub[1]+.415
		for i in int(h.cards):
			var az := i*2.39996
			var d := Vector3(cos(az),0,sin(az))
			var y := rng.randf_range(h.rise[0],half)
			var origin:Vector3 = Vector3.UP*(h.mid+y)+d*(rng.randf_range(h.hub[0],h.hub[1])-.14*absf(y))
			var axis:Vector3 = (d+Vector3.UP*(.495+y*1.7-h.arch*2.1)).normalized()
			card(b,origin,axis,d.cross(Vector3.UP).rotated(axis,rng.randf()*3.14),rng.randf_range(h.card[0],h.card[1]),i%3,Vector2(2,2),false,
				Vector3.UP*(h.mid*1.196),Vector3(wide,h.mid*1.271,wide),rng,3.,.217 if i%3==0 else .0)
		for i in b.c.size():b.c[i].r=clampf(b.c[i].r*h.shade,0.,1.)
		b.add(m,mat)
		coarse.append(m)
	shrubs.configure(world,coarse,func():return Buf.new())
	return shrubs

# tools/canopy.py writes one stem and one twig surface per species, form
# and detail level. A shrub can omit the stem.
func read_trees() -> void:
	var file:=FileAccess.open("res://data/canopy.bin",FileAccess.READ)
	var signature:=file.get_buffer(4).get_string_from_ascii() if file else ""
	var count:=file.get_32()
	var forms:=file.get_32()
	assert(signature=="TRE2" and count==KINDS and forms==VARS,"Run tools/canopy.py")
	for k in KINDS:
		for v in VARS:
			var pair: Array[ArrayMesh]=[]
			for lod in 2:
				var mesh:=ArrayMesh.new()
				for s in 2:
					var n:=file.get_32()
					var total:=file.get_32()
					if n==0:continue
					var a:=[]
					a.resize(Mesh.ARRAY_MAX)
					a[Mesh.ARRAY_VERTEX]=file.get_buffer(n*12).to_vector3_array()
					a[Mesh.ARRAY_NORMAL]=file.get_buffer(n*12).to_vector3_array()
					a[Mesh.ARRAY_TEX_UV]=file.get_buffer(n*8).to_vector2_array()
					a[Mesh.ARRAY_COLOR]=file.get_buffer(n*16).to_color_array()
					if s==0:a[Mesh.ARRAY_TANGENT]=file.get_buffer(n*16).to_float32_array()
					a[Mesh.ARRAY_INDEX]=file.get_buffer(total*4).to_int32_array()
					mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
					mesh.surface_set_material(mesh.get_surface_count()-1,
							(leaf_mats if s else bark_mats)[k][lod])
				pair.append(mesh)
			meshes.append(pair)
		frames.append(Vector2(file.get_float(),file.get_float()))
	assert(file.get_position()==file.get_length())

const TILE := Vector2(10.,15.)
const BASE := .038
func bake() -> void:
	bake_view=SubViewport.new()
	bake_view.size=Vector2i(KINDS*256,VARS*384)
	bake_view.transparent_bg=true
	bake_view.own_world_3d=true
	bake_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(bake_view)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=TILE.y*VARS
	cam.position=Vector3(0,0,100)
	cam.far=300
	bake_view.add_child(cam)
	cam.make_current()
	var env:=Environment.new()
	env.background_mode=Environment.BG_CLEAR_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=1.
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	cam.environment=env
	for k in KINDS:
		for v in VARS:
			var mi:=MeshInstance3D.new()
			mi.mesh=meshes[k*VARS+v][0]
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i,(leaf_mats if i==mi.mesh.get_surface_count()-1 else bark_mats)[k][2])
			var scale2:=TILE/frames[k]
			mi.scale=Vector3(scale2.x,scale2.y,scale2.x)
			mi.position=Vector3((k+.5-KINDS*.5)*TILE.x,(VARS*.5-v-1.+BASE)*TILE.y,0)
			bake_view.add_child(mi)

const CROWN_DATA:="res://data/crowns.bin"
var sprites:Array[Texture2D]=[]

func atlas_key()->String:
	var key:="crowns/3"
	for f in ["data/canopy.bin","game/flora.gd","game/sh/leaf.gdshader","game/sh/bark.gdshader",
			"game/sh/broadleaf.gdshaderinc","tex/tilia.png","tex/salix.png","tex/leaf_pine.png","tex/leaf_spruce.png","tex/leaf_birch.png",
			"tex/leaf_broad.png","tex/plants.png","tex/twigs.png"]:
		key+=FileAccess.get_md5("res://"+f)
	return key.md5_text()

func load_atlas()->bool:
	if not FileAccess.file_exists(CROWN_DATA):return false
	var f:=FileAccess.open(CROWN_DATA,FileAccess.READ)
	if not f or f.get_32()!=0x33495246:return false
	var match_key:=f.get_pascal_string()
	if OS.has_feature("editor") and match_key!=atlas_key():return false
	var packed_sprites:Array[Texture2D]=[]
	for j in 3:
		var w:=f.get_16()
		var h:=f.get_16()
		var mode:=f.get_16() as Image.Format
		var amount:=f.get_32()
		var size_bytes:=f.get_32()
		var divisor:=2 if j==2 else 1
		if w!=KINDS*256/divisor or h!=VARS*384/divisor or amount>32*1024*1024:return false
		if mode not in [Image.FORMAT_RGBA8,Image.FORMAT_DXT5]:return false
		if size_bytes>f.get_length()-f.get_position():return false
		if mode==Image.FORMAT_DXT5 and not OS.has_feature("s3tc"):return false
		var data:=f.get_buffer(size_bytes).decompress(amount,FileAccess.COMPRESSION_ZSTD)
		if data.size()!=amount:return false
		var image:=Image.create_from_data(w,h,true,mode,data)
		if image==null or image.is_empty():return false
		packed_sprites.append(ImageTexture.create_from_image(image))
	sprites=packed_sprites
	print("Loaded seasonal tree atlases and crown normals")
	return true

func render_atlas()->Array[Image]:
	var images:Array[Image]=[]
	for j in 3:
		if j>0:
			for rows in [leaf_mats,bark_mats]:
				for lods in rows:lods[2].set_shader_parameter("preview",j+1)
			if j==2:
				# The third pass records the actual direction of each visible
				# branch. Keep woody surfaces opaque in the same projection.
				var woody:=shader("leaf")
				woody.set_shader_parameter("preview",4)
				woody.set_shader_parameter("flat_look",true)
				woody.set_shader_parameter("wind",.0)
				for child in bake_view.get_children():
					if child is MeshInstance3D and child.mesh.get_surface_count()==2:
						child.set_surface_override_material(0,woody)
			bake_view.render_target_update_mode=SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
		var im:=bake_view.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		if j==2:im.shrink_x2()
		im.generate_mipmaps()
		images.append(im)
		if OS.has_environment("LN_DUMP"):
			im.save_png("res://build/impostors%s.png"%["","_winter","_normals"][j])
	bake_view.queue_free()
	return images

func far_trees(progress:=Callable()) -> void:
	if sprites.is_empty():
		var images:=await render_atlas()
		for im in images:sprites.append(ImageTexture.create_from_image(im))
	var tex:=sprites[0]
	var winter:=sprites[1]
	# One instance group for each 200 m tile. The atlas slot is in INSTANCE_CUSTOM.
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.5,0,0),Vector3(.5,0,0),Vector3(-.5,1,0),Vector3(.5,1,0)])
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK])
	a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,1,3,2])
	var quad:=ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	silhouette=shader("impostor")
	silhouette.set_shader_parameter("frames",frames)
	silhouette.set_shader_parameter("tex",tex)
	silhouette.set_shader_parameter("winter_tex",winter)
	silhouette.set_shader_parameter("crown_tex",sprites[2])
	silhouette.set_shader_parameter("tiles", Vector2(KINDS,VARS))
	silhouette.set_shader_parameter("foot",BASE)
	silhouette.set_shader_parameter("near_fade",Vector2(r1-22,r1))
	quad.surface_set_material(0,silhouette)
	crown_shade.attach(self)
	var blocks := {}
	for c: Vector2i in cells:
		for slot: int in cells[c]:
			var key:=Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
			if not blocks.has(key): blocks[key] = PackedFloat32Array()
			var src: PackedFloat32Array = cells[c][slot]; blocks[key].append_array(src)
	var layer:=0
	var check_time:=Time.get_ticks_msec()+87
	for key: Vector2i in blocks:
		layer+=1
		if progress.is_valid() and layer%8==0 and Time.get_ticks_msec()>=check_time:
			progress.call(96.+2.92*layer/blocks.size(),"")
			await get_tree().process_frame
			check_time=Time.get_ticks_msec()+87
		var d: PackedFloat32Array = blocks[key]; var n := d.size() / 16; var lo := Vector3(1e9, 1e9, 1e9); var hi := -lo
		for i in n:
			var o := i * 16; var p := Vector3(d[o + 3], d[o + 7], d[o + 11]); lo = lo.min(p); hi = hi.max(p)
		var x := MultiMesh.new(); x.transform_format = MultiMesh.TRANSFORM_3D; x.use_custom_data = true; x.mesh = quad; x.instance_count = n; x.buffer = d; x.custom_aabb = AABB(lo - Vector3(11, 2, 11), hi - lo + Vector3(22, 33, 22))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = x; mi.visibility_range_end=3200.; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

# ------------------------------------------------------------------ placing
# Lilac and hazel have no trunk collision. Keep their foliage out of the
# doorway as well. Validate the entire sparse table before moving any roots.
static func transplant(f:PackedFloat32Array,ground:Callable,beds:Array)->bool:
	var seen:={}
	for row:Array in beds:
		if row.size()!=6:return false
		var i:=int(row[0])*6
		if i<0 or i+5>=f.size() or seen.has(i):return false
		if f[i+3]!=row[3] or (f[i+3]!=7. and f[i+3]!=9.):return false
		var old:=Vector2(f[i],f[i+2])
		var target:=Vector2(row[4],row[5])
		if old.distance_squared_to(Vector2(row[1],row[2]))>.000001:return false
		if not target.is_finite() or target.distance_squared_to(old)>225.:return false
		seen[i]=target
	for i:int in seen:
		var pos:Vector2=seen[i]
		f[i+1]+=float(ground.call(pos.x,pos.y))-float(ground.call(f[i],f[i+2]))
		f[i]=pos.x
		f[i+2]=pos.y
	return true

func plant(progress:=Callable()) -> void:
	var f := FileAccess.get_file_as_bytes("res://data/trees.bin").to_float32_array()
	f.append_array(FileAccess.get_file_as_bytes("res://data/city_trees.bin").to_float32_array())
	f.append_array(FileAccess.get_file_as_bytes("res://data/avenue_trees.bin").to_float32_array())
	if world.revise_plots and not preload("res://game/streets/plot_plan.gd").plant(f,world.ground):
		push_error("Verge planting changed. Check the original tree positions in the plot plan.")
	if world.revise_plots:
		var beds=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_shrubs.json"))
		if not beds is Array or not transplant(f,world.ground,beds):
			push_error("Courtyard planting has changed. Run tools/plot_shrubs.py.")
	var lime := FileAccess.get_file_as_bytes("res://data/painted_trunks.bin")
	if f.size() != lime.size() * 6:
		push_warning("Положение деревьев изменилось. Обновите разметку через tools/district_mesh.py")
		lime.resize(f.size() / 6)
		lime.fill(0)
	var rng := RandomNumberGenerator.new()
	for i in range(0, f.size(), 6):
		if progress.is_valid() and i%188160==0:
			progress.call(7.5+5.25*i/f.size(),"")
			await get_tree().process_frame
		var x := f[i]; var y := f[i + 1]; var z := f[i + 2]; var k := int(f[i + 3]); var s := f[i + 4]; var a := f[i + 5]; var c := Vector2i(floori(x / CELL), floori(z / CELL)); rng.seed = hash(Vector2i(roundi(x*20.),roundi(z*20.))); var slot := k * VARS + rng.randi() % VARS
		if x > 570 and x < 824 and z > 39 and z < 119:
			y = world.ground(x, z)-.042
		if not cells.has(c): cells[c] = {}
		if not cells[c].has(slot): cells[c][slot] = PackedFloat32Array()
		var w := s * rng.randf_range(0.92, 1.1); var co := cos(a); var si := sin(a)
		var columnar := f[i+3] == POPLAR
		if columnar: w *= POPLAR_WIDTH
		cells[c][slot].append_array(PackedFloat32Array([co * w, 0, si * w, x, 0, s, 0, y, -si * w, 0, co * w, z, rng.randf(), slot, 1.0 if rng.randf() < 0.5 else -1.0, float(lime[i / 6])]))
		if k!=7 and k!=9:
			var t := Vector2i(floori(x / 4), floori(z / 4))
			var girth: float = TALL[k] * .0115 * (w if columnar else s)
			trunks.get_or_add(t, []).append(Vector3(x,z,.12 + girth))
	for slot in KINDS * VARS:
		var pair := []
		for lod in 2:
			var x := MultiMesh.new(); x.transform_format = MultiMesh.TRANSFORM_3D; x.use_custom_data = true; x.mesh = meshes[slot][lod]
			var mi := MultiMeshInstance3D.new(); mi.multimesh = x; add_child(mi); pair.append(mi)
		mm.append(pair)

func _stream_trees(group:MultiMeshInstance3D,data:PackedFloat32Array) -> void:
	if data.is_empty():
		group.visible=false
		return
	var x:=group.multimesh
	var count:=data.size()/16
	var lo:=Vector3(1e9,1e9,1e9)
	var hi:=-lo
	var largest:=.0
	for k in range(0,data.size(),16):
		var origin:=Vector3(data[k+3],data[k+7],data[k+11])
		lo=lo.min(origin)
		hi=hi.max(origin)
		largest=maxf(largest,data[k+5])
	var box:=x.mesh.get_aabb()
	var span:=box.position.abs().max(box.end.abs())
	# A tree rotates around Y. Width is at most 1.1 times its height
	# multiplier. Retain the roots and room for the strongest gust.
	var radius:=(Vector2(span.x,span.z).length()*1.1+.94)*largest
	var margin:=Vector3(radius,largest*(.51+maxf(.52,-box.position.y))+.34,radius)
	var upper:=Vector3(radius,largest*(.68+span.y),radius)
	# Reuse a slightly larger GPU buffer while crossing cell boundaries.
	if x.instance_count<count or x.instance_count>count*4+32:
		x.instance_count=(count+7)&~7
	if x.instance_count>count:data.resize(x.instance_count*16)
	x.buffer=data
	x.visible_instance_count=count
	x.custom_aabb=AABB(lo-margin,hi-lo+upper+margin)
	group.visible=true

func follow(p: Vector3) -> void:
	## Collects the near cells again when the walker has moved.
	var q := Vector2(p.x, p.z)
	cover_ground(q)
	conifers.follow(self,p)
	fine.follow(p)
	if q.distance_to(at) < 6.0:
		visible_trees.view(self,p)
		return
	at = q; var sets := []; for s in KINDS * VARS: sets.append([PackedFloat32Array(), PackedFloat32Array()])
	var m := 9.0 + CELL * 0.71; var n := int(ceil((r1 + m) / CELL)); var c0 := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
	var near_max:=(r0+6.5)**2
	var mid_min:=(r0-13.5)**2
	var mid_max:=(r1+6.5)**2
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var c := c0 + Vector2i(i, j); if not cells.has(c): continue
			var d := ((Vector2(c) + Vector2(0.5, 0.5)) * CELL).distance_to(q); if d > r1 + m: continue
			var cell: Dictionary = cells[c]
			for s: int in cell:
				if d > r0+m and d<r1-m:
					sets[s][1].append_array(cell[s])
				elif d<r0-m-7:
					sets[s][0].append_array(cell[s])
				else:
					# Avoid sending a full 25 m fringe to every shadow cascade.
					var data:PackedFloat32Array=cell[s]
					for k in range(0,data.size(),16):
						var d2:=q.distance_squared_to(Vector2(data[k+3],data[k+11]))
						if d2<near_max:sets[s][0].append_array(data.slice(k,k+16))
						if d2>mid_min and d2<mid_max:sets[s][1].append_array(data.slice(k,k+16))
	crown_shade.stream(self,sets)
	visible_trees.load_sets(self,sets)
	visible_trees.view(self,p)

# ------------------------------------------------------------------ grass and flowers, carried along with the camera by their shaders
func carpet(mesh: Mesh, mat: ShaderMaterial, n: int, span: float, lo: float, hi: float) -> void:
	# Reuse small patches. Each has a real bounding box so the GPU doesn't
	# process millions of blades behind the camera or beyond the fade radius.
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	mat.set_shader_parameter("span", span)
	var size := span / GRID
	var hole := float(mat.get_shader_parameter("hole")) if mat.get_shader_parameter("hole") else 0.
	var count := ceili(float(n) / (GRID * GRID))
	var pool := []
	for i in 4:
		var x := MultiMesh.new()
		x.transform_format = MultiMesh.TRANSFORM_3D
		x.use_custom_data = true
		x.mesh = mesh
		x.instance_count = count
		for j in count:
			var spin := Basis(Vector3.UP, rng.randf() * TAU)
			var pos := Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5) * size
			x.set_instance_transform(j, Transform3D(spin.scaled_local(Vector3.ONE * rng.randf_range(lo, hi)), pos))
			x.set_instance_custom_data(j, Color(rng.randf(), rng.randf(), 0, 0))
		pool.append(x)
	var tiles := []
	for i in GRID * GRID:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = pool[rng.randi() % pool.size()]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("carpet")
		mi.visibility_range_end=span*.484
		mi.visibility_range_end_margin=span*.018
		mi.visibility_range_begin=maxf(0.,hole*.47-size*.75)
		mi.rotation.y = rng.randi_range(0, 3) * PI / 2
		add_child(mi)
		tiles.append(mi)
	ground_mats.append(mat)
	patches.append({"tiles": tiles, "size": size, "cell": Vector2i(99999, 99999)})

func cover_ground(cam: Vector2) -> void:
	if winter_cover!=trailing_frost:
		trailing_frost=winter_cover
		for group in patches:
			for tile:MultiMeshInstance3D in group.tiles:tile.visible=not winter_cover
	if winter_cover:return
	grassland.cover(cam)
	for group in patches:
		var size: float = group.size
		var cell := Vector2i((cam / size).floor())
		if group.cell == cell: continue
		group.cell = cell
		for j in range(-GRID / 2, GRID / 2):
			for i in range(-GRID / 2, GRID / 2):
				var tile := cell + Vector2i(i, j)
				var idx := posmod(tile.x, GRID) + GRID * posmod(tile.y, GRID)
				var mi: MultiMeshInstance3D = group.tiles[idx]
				var pos := (Vector2(tile) + Vector2(0.5, 0.5)) * size
				var x := pos.x - size * 0.5
				var z := pos.y - size * 0.5
				if mi.position.x == pos.x and mi.position.z == pos.y: continue
				mi.position = Vector3(pos.x, 0, pos.y)
				var h := world.ground(pos.x, pos.y)
				var low := h
				var high := h
				for corner in [Vector2(x, z), Vector2(x + size, z), Vector2(x, z + size), Vector2(x + size, z + size)]:
					var v := world.ground(corner.x, corner.y)
					low = minf(low, v)
					high = maxf(high, v)
				mi.custom_aabb = AABB(Vector3(-size * 0.5 - 1, low - 3, -size * 0.5 - 1), Vector3(size + 2, high - low + 7, size + 2))

func cross_card() -> ArrayMesh:
	var b := Buf.new()
	for k in 2:
		var s := Vector3(1 - k, 0, k); var z := b.v.size()
		for r in 2:
			for q in 2: b.v.append(s * (q - 0.5) + Vector3.UP * r); b.n.append(Vector3.UP); b.u.append(Vector2(q, 1 - r)); b.c.append(Color.WHITE)
		b.i.append_array([z, z + 1, z + 2, z + 1, z + 3, z + 2])
	var m := ArrayMesh.new(); b.add(m, null); return m

func meadow() -> void:
	for c in get_tree().get_nodes_in_group("carpet"): c.queue_free()
	ground_mats.clear()
	patches.clear()
	grassland.configure(self,world)
	trailing_frost=false
	# Three nested layers: leaf count, span and the radius where each begins.
	for rank in 3:
		var turf:=grassland.bind(shader("grass"))
		turf.set_shader_parameter("tall",[.33,.355,.372][rank])
		if rank:turf.set_shader_parameter("hole",[0.,6.2,14.6][rank])
		carpet(grassland.grasses(Buf.new(),rank),turf,int([16600,26000,29500][rank]*density),[17.6,43.,109.][rank],.79,1.46)
	for k in [1,2,3]:
		var tuft:=grassland.bind(shader("grass"))
		tuft.set_shader_parameter("plant_type",k)
		if k==1:carpet(grassland.herbs(Buf.new()),tuft,int(915.*density),22.,.79,1.38)
		if k==2:carpet(grassland.meadow_flowers(Buf.new()),tuft,int(447.*density),32.,.64,1.22)
		if k==3:carpet(grassland.seedheads(Buf.new()),tuft,int(2460.*density),44.,.62,1.31)
	var f := grassland.bind(shader("plant")); f.set_shader_parameter("tex", load("res://tex/flowers.png")); f.set_shader_parameter("hole",10.15); carpet(cross_card(), f, int(24000 * density), 64.0, 0.85, 1.2)
	var w := grassland.bind(shader("plant")); w.set_shader_parameter("tex", load("res://tex/plants.png")); w.set_shader_parameter("woods", true); w.set_shader_parameter("hole",13.0); carpet(cross_card(), w, int(20000 * density), 84.0, 0.8, 1.3)
	# Around the walker the same plants are solid, see nature/bouquet.gd.
	var solid := preload("res://game/nature/bouquet.gd")
	var bloom := grassland.bind(shader("bloom")); carpet(solid.new().flowers(), bloom, int(4590 * density), 28.0, 0.85, 1.2)
	var wild := grassland.bind(shader("bloom")); wild.set_shader_parameter("woods", true); carpet(solid.new().wild(), wild, int(3700 * density), 36.0, 0.8, 1.3)

func walker(p: Vector3) -> void:
	for m in ground_mats: m.set_shader_parameter("walker", p)

func ranges(near: float, far: float) -> void:
	if near==r0 and far==r1:return
	r0=near
	r1=far
	at=Vector2(1e9,1e9)
	for rows in [leaf_mats,bark_mats]:
		for lods in rows:
			lods[0].set_shader_parameter("far_fade",Vector2(r0-7,r0))
			lods[1].set_shader_parameter("near_fade",Vector2(r0-7,r0))
			lods[1].set_shader_parameter("far_fade",Vector2(r1-22,r1))
	conifers.update_ranges(self)
	if silhouette:silhouette.set_shader_parameter("near_fade", Vector2(r1-22,r1))

func build(progress:=Callable()) -> void:
	materials()
	read_trees()
	conifers.load_data(self)
	if DisplayServer.get_name()!="headless":fine.build(self)
	if DisplayServer.get_name()!="headless" and not load_atlas():bake()
	if progress.is_valid():
		progress.call(7.,"Лесопарк")
		await get_tree().process_frame
	await plant(progress)
	meadow()
