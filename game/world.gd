class_name World extends Node3D
## The land: heights, ground, ponds. Also answers "how high is the ground here" for everything else.
const X0 := -1100.0
const Z0 := -1250.0
var d: Dictionary
var city: Dictionary
var plot_plan: Dictionary
var revise_plots:=true
var outer_h: PackedFloat32Array
var outer1: Image
var outer2: Image
const WEST := -3100.
const NORTH := -1850.
const OUTER_NX := 2101
const OUTER_NZ := 1751
var h: PackedFloat32Array
var nx: int
var nz: int
var tex := {}
var water_material := ShaderMaterial.new()
var contacts:=preload("res://game/nature/contacts.gd").new()
var snowpack:=preload("res://game/nature/snowpack.gd").new()
var roofs:Image
var outer_roofs:Image
var s1: Image
var s2: Image

func read() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); nx = int(d.nx); nz = int(d.nz)
	city = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	plot_plan=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_boundaries.json"))
	if revise_plots and not preload("res://game/streets/plot_plan.gd").apply(d,city,plot_plan.get("revisions",[])):
		push_error("Street tables changed. Run tools/plot_boundaries.py with a fresh survey.")
	outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	assert(outer_h.size()==OUTER_NX*OUTER_NZ)
	tex.outer_height=ImageTexture.create_from_image(Image.create_from_data(OUTER_NX,OUTER_NZ,false,Image.FORMAT_RF,outer_h.to_byte_array()))
	snowpack.textures(tex)
	tex.root_contact=contacts.texture
	read_channels("silicate")
	read_channels("aggregate")
	read_channels("rose")
	read_channels("linden")
	read_channels("park_surface")
	read_channels("shore_surface")
	read_channels("park_family")
	read_channels("skylight",false)
	read_channels("city_light",false)
	roofs=read_channels("exposure",false)
	roofs.convert(Image.FORMAT_R8)
	tex.exposure_map=tex.exposure
	tex.erase("exposure")
	outer_roofs=read_channels("city_exposure",false)
	outer_roofs.convert(Image.FORMAT_R8)
	outer1=read_channels("city_splat1")
	outer2=read_channels("city_splat2")
	var raw := FileAccess.get_file_as_bytes("res://data/height.bin")
	h = raw.to_float32_array()
	tex.height_tex = ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_RF, h.to_byte_array()))
	s1 = Image.new(); s1.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/splat1.bin")); s2 = Image.new(); s2.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/splat2.bin"))
	for k in [["splat1", s1], ["splat2", s2]]: var m: Image = k[1].duplicate(); m.generate_mipmaps(); tex[k[0]] = ImageTexture.create_from_image(m)
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.014; n.fractal_octaves = 5; n.seed = 4
	var ni := n.get_seamless_image(512, 512); ni.convert(Image.FORMAT_L8); ni.generate_mipmaps(); tex.noise_tex = ImageTexture.create_from_image(ni)
	var nn := ni.duplicate() as Image; nn.clear_mipmaps(); nn.convert(Image.FORMAT_RGBA8); nn.bump_map_to_normal_map(7.0); nn.generate_mipmaps(); tex.noise_n = ImageTexture.create_from_image(nn)

func read_channels(key: String,mip:=true) -> Image:
	var im:=Image.new()
	var result:=im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/"+key+".bin"))
	assert(result==OK)
	if mip:im.generate_mipmaps()
	tex[key]=ImageTexture.create_from_image(im)
	im.clear_mipmaps()
	return im

func feed(m: ShaderMaterial) -> void:
	for k in tex: if k != "noise_n": m.set_shader_parameter(k, tex[k])

func ground(x: float, z: float) -> float:
	if x<X0 or z<Z0 or x>1500 or z>950:
		var col:=clampf((x-WEST)*.25,0.,OUTER_NX-1.001)
		var row:=clampf((z-NORTH)*.25,0.,OUTER_NZ-1.001)
		var offset:=int(row)*OUTER_NX+int(col)
		col-=int(col)
		row-=int(row)
		return lerpf(lerpf(outer_h[offset],outer_h[offset+1],col),lerpf(outer_h[offset+OUTER_NX],outer_h[offset+OUTER_NX+1],col),row)
	var a := clampf((x - X0) / 2.0, 0, nx - 1.001); var b := clampf((z - Z0) / 2.0, 0, nz - 1.001); var i := int(a); var j := int(b); a -= i; b -= j; var o := j * nx + i
	return lerpf(lerpf(h[o], h[o + 1], a), lerpf(h[o + nx], h[o + nx + 1], a), b)

func roof_cover(p:Vector3)->float:
	var h:=p.y-ground(p.x,p.z)
	var clearance:=.0
	if p.x>=X0 and p.x<1500. and p.z>=Z0 and p.z<950.:
		clearance=roofs.get_pixel(int((p.x-X0)*2.),int((p.z-Z0)*2.)).r*42.5
	elif p.x>=WEST and p.x<5300. and p.z>=NORTH and p.z<5150.:
		clearance=outer_roofs.get_pixel(int((p.x-WEST)*.5),int((p.z-NORTH)*.5)).r*42.5
	return smoothstep(.074,.41,clearance-maxf(.56,h))

func on(x: float, z: float) -> Color:
	if x<X0 or z<Z0 or x>=1500 or z>=950:
		var col:=clampi(int((x-WEST)*.5),0,4199)
		var row:=clampi(int((z-NORTH)*.5),0,3499)
		var mask:=outer1.get_pixel(col,row)
		mask.a=outer2.get_pixel(col,row).r
		return mask
	var i := clampi(int(x - X0), 0, 2599); var j := clampi(int(z - Z0), 0, 2199); var a := s1.get_pixel(i, j); a.a = s2.get_pixel(i, j).r; return a

func plate(n: int, size: float) -> ArrayMesh:
	## A flat square with a skirt that hangs down and hides seams between levels of detail.
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var no := PackedVector3Array(); var w := n + 3
	for j in w:
		for i in w: v.append(Vector3(clampi(i - 1, 0, n) * size / n, 0, clampi(j - 1, 0, n) * size / n)); u.append(Vector2(1 if i == 0 or j == 0 or i == w - 1 or j == w - 1 else 0, 0)); no.append(Vector3.UP)
	for j in w - 1:
		for i in w - 1: var o := j * w + i; ix.append_array([o, o + 1, o + w, o + 1, o + w + 1, o + w])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = no; a[Mesh.ARRAY_TEX_UV2] = u; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func land() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://game/sh/terrain.gdshader"); feed(m)
	var terrain_scans:={"grass":"leafy_grass","wood":"forest_ground_04","road":"asphalt_02",
		"stone":"herringbone_pavement_02","dirt":"park_dirt","sand":"coast_sand_01","gravel":"gravel_floor_02"}
	for k:String in terrain_scans:
		var file:String=terrain_scans[k]
		for layer:String in ["d","n","r","h"]:
			var key:=("t" if layer=="d" else layer)+"_"+k
			m.set_shader_parameter(key,load("res://tex/%s_%s.jpg"%[file,layer]))
	snowpack.dense=plate(400,100.)
	var detail:=plate(200,100.)
	var near:=plate(50,100.)
	var far:=plate(12,100.)
	for j in 22:
		for i in 26:
			var lo := 1e9; var hi := -1e9
			for b in range(j * 50, j * 50 + 51, 5):
				for a in range(i * 50, i * 50 + 51, 5): var q := h[b * nx + a]; lo = minf(lo, q); hi = maxf(hi, q)
			for l in 3:
				var mi := MeshInstance3D.new(); mi.mesh = [detail, near, far][l]; mi.material_override = m; mi.position = Vector3(X0 + i * 100.0, 0, Z0 + j * 100.0); mi.custom_aabb = AABB(Vector3(0, lo - 6, 0), Vector3(100, hi - lo + 9, 100))
				if l == 0:
					mi.visibility_range_end=103.
					snowpack.register(mi,false)
				elif l == 1:
					mi.visibility_range_begin = 103.
					mi.visibility_range_end = 330.
				else: mi.visibility_range_begin = 330.
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	outer_land(m)
	var f := FileAccess.get_file_as_bytes("res://data/far.bin").to_float32_array(); var v := PackedVector3Array(); var no := PackedVector3Array(); var ix := PackedInt32Array()
	for j in 261:
		for i in 261:
			v.append(Vector3(-13000 + i * 100.0, f[j * 261 + i], -13000 + j * 100.0)); var l := f[j * 261 + maxi(i - 1, 0)] - f[j * 261 + mini(i + 1, 260)]; var t := f[maxi(j - 1, 0) * 261 + i] - f[mini(j + 1, 260) * 261 + i]; no.append(Vector3(l, 200, t).normalized())
			if i < 260 and j < 260: var o := j * 261 + i; ix.append_array([o, o + 1, o + 261, o + 1, o + 262, o + 261])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = no; a[Mesh.ARRAY_INDEX] = ix; var fm := ArrayMesh.new(); fm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var ff := ShaderMaterial.new(); ff.shader = load("res://game/sh/far.gdshader"); feed(ff); var mf := MeshInstance3D.new(); mf.mesh = fm; mf.material_override = ff; mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mf)

func outer_land(material: Material) -> void:
	var close:=plate(50,200.)
	var distant:=plate(13,200.)
	for j in 35:
		for i in 42:
			if i>=10 and i<23 and j>=3 and j<14:continue
			var low:=INF
			var high:=-INF
			for iz in range(j*50,j*50+51,5):
				var z:=iz*OUTER_NX+i*50
				for ix in range(0,51,5):
					low=minf(low,outer_h[z+ix])
					high=maxf(high,outer_h[z+ix])
			for layer in 2:
				var patch:=MeshInstance3D.new()
				patch.position=Vector3(WEST+200*i,0,NORTH+200*j)
				patch.mesh=close if layer==0 else distant
				patch.material_override=material
				patch.custom_aabb=AABB(Vector3(0,low-13,0),Vector3(200,high-low+22,200))
				if layer==0:
					patch.visibility_range_end=440.
					snowpack.register(patch,true)
				else:
					patch.visibility_range_begin=440.
					patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(patch)

func ponds() -> void:
	var m := water_material; m.shader = load("res://game/sh/water.gdshader"); feed(m); m.set_shader_parameter("noise_n", tex.noise_n)
	for w in d.water:
		var p := PackedVector2Array(); for q in w.poly: p.append(Vector2(q[0], q[1]))
		if p[0].distance_to(p[-1]) < 0.2: p.remove_at(p.size() - 1)
		if not w.get("stream",false):
			var big := Geometry2D.offset_polygon(p, 1.53 if w.has("limit") else 5.0)
			if not big.is_empty(): p = big[0]
		if w.has("limit"):
			var cut: float=w.limit
			var rect := PackedVector2Array([Vector2(cut,-216),Vector2(cut,0),Vector2(103,0),Vector2(103,-216)])
			var clipped := Geometry2D.intersect_polygons(p,rect)
			if not clipped.is_empty(): p=clipped[0]
		var ix := Geometry2D.triangulate_polygon(p)
		if ix.is_empty():
			push_error("Cannot triangulate water at %s" % p[0])
			continue
		var slope: float=w.get("slope",.0)
		var start: float=w.get("start",.0)
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		for q in p:
			v.append(Vector3(q.x, w.y+slope*(q.x-start), q.y))
			no.append(Vector3(-slope,1,0).normalized())
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = no; a[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
