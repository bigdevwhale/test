extends RefCounted
## Four detail levels for each passenger car, and a separate route bus. Slots
## 0-4 hold the full models, 5-9 the distant ones, 10-14 and 20-24 the levels
## between them, 15-19 and 25-29 the outlines that cast their shadows. In 30-34
## are full models again, a few steps away their shadow comes from an outline.
## A second bank repeats the layout at +35. The bus stays in the first
## bank. New passenger cars always use their own dimensions and wheel pivots.
const MeshReader=preload("res://game/moving_mesh.gd")
const ORIGINAL := [0,1,3,4]
const EXTRA := [35,36,37,38,39]
const BODY := ORIGINAL+EXTRA
const CLOSE := 8.
const NEAR := 14.
const PLAIN := 32.
const LOD := 75.
const SLOTS := [[0],[30,15],[10,15],[20,25],[5]]
const OUTLINES := [15,25]
const SLOT_COUNT := 70

# Half length, half width, half wheelbase and tyre radius in metres.
const SIZE := [
	Vector4(2.168,.887,1.323,.309),Vector4(2.177,.884,1.298,.313),
	Vector4(5.932,1.241,2.913,.478),Vector4(2.156,.907,1.338,.341),
	Vector4(2.046,.874,1.278,.302),Vector4(2.116,.835,1.256,.301),
	Vector4(2.296,.908,1.383,.348),Vector4(2.152,.905,1.321,.323),
	Vector4(2.242,.901,1.376,.334),Vector4(2.195,.925,1.366,.352)]
const ROOF := [1.464,1.536,3.067,1.633,1.458,1.447,1.687,1.376,1.833,1.648]
const SEAT_LIFT := [.0,.024,.0,.052,-.015,.0,.072,-.061,.119,.064]
const FAMILY := [0,1,2,3,4,0,3,4,1,3]

static func _body_index(group:int) -> int:
	# Skip the first bank's thirty detail, shadow and duplicate slots.
	return group-30 if group>=35 else group

static func measure(group:int) -> Vector4:
	return SIZE[_body_index(group)]

static func family(group:int) -> int:
	return FAMILY[_body_index(group)]

static func roof(group:int) -> float:
	return ROOF[_body_index(group)]

static func seat_lift(group:int) -> float:
	return SEAT_LIFT[_body_index(group)]

static func fleet(t:Town,models:Dictionary,radii:Dictionary) -> void:
	t.mats.autoglass=assemble(models,radii,t.mats.auto)
	between(models)
	for i in BODY+[2]:
		contact(models[i],i,t.world)
		contact(models[10+i],i,t.world)
		contact(models[20+i],i,t.world)
		models[30+i]=models[i]

static func level(d:float,reach:float,last:=4) -> int:
	## 0 and 1 full, 4 distant. A car on the limit keeps its last model. A zoomed lens
	## moves the limits out by its factor, the last one no further than by a quarter.
	if d<CLOSE*reach+(.3 if last==0 else -.3):return 0
	if d<NEAR*reach+(.5 if last<2 else -.5):return 1
	if d<PLAIN*reach+(.5 if last<3 else -.5):return 2
	return 3 if d<LOD*minf(reach,1.25)+(1. if last<4 else -1.) else 4

static func between(models:Dictionary,path:="res://data/car_levels.bin") -> void:
	read_levels(models,path,[0,1,2,3,4])
	read_levels(models,"res://data/car_variant_levels.bin",EXTRA)

static func read_levels(models:Dictionary,path:String,groups:Array) -> void:
	var src:=FileAccess.open(path,FileAccess.READ)
	var signature:=src.get_buffer(4).get_string_from_ascii() if src else ""
	assert(signature=="CRL2","Build "+path+" with the matching car generator")
	for i:int in groups:
		var full:ArrayMesh=models[i]
		var body:ShaderMaterial=full.surface_get_material(0)
		for first in [10,20]:
			var model:=MeshReader.read(src,body)
			layer(model,src,full.surface_get_material(1))
			layer(model,src,full.surface_get_material(2))
			if i==2:boards(model)
			models[first+i]=model
			models[first+5+i]=MeshReader.read(src,body)
	assert(src.get_position()==src.get_length())

static func layer(mesh:ArrayMesh,src:FileAccess,material:ShaderMaterial) -> void:
	var part:=MeshReader.read(src,material)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part.surface_get_arrays(0))
	mesh.surface_set_material(mesh.get_surface_count()-1,material)

static func assemble(models:Dictionary,radii:Dictionary,body:ShaderMaterial,path:="res://data/cars.bin")->ShaderMaterial:
	var src:=FileAccess.open(path,FileAccess.READ)
	var signature:=src.get_buffer(4).get_string_from_ascii() if src else ""
	assert(signature=="CAR5","Run tools/road_cars.py")
	var atlas:=Image.new()
	var result:=atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/plates.bin"))
	assert(result==OK,"Run tests/plates.gd")
	atlas.convert(Image.FORMAT_RGBA8)
	atlas.generate_mipmaps()
	body.set_shader_parameter("plates",ImageTexture.create_from_image(atlas))
	var windows:=ShaderMaterial.new()
	windows.shader=preload("res://game/sh/autoglass.gdshader")
	var interior:=ShaderMaterial.new()
	interior.shader=preload("res://game/sh/cabin.gdshader")
	passenger_meshes(src,ORIGINAL,models,radii,body,interior,windows)
	radii[2]=.478
	models[2]=MeshReader.read(src,body)
	layer(models[2],src,interior)
	layer(models[2],src,windows)
	models[7]=MeshReader.read(src,body)
	boards(models[7])
	assert(src.get_position()==src.get_length())
	boards(models[2])
	src=FileAccess.open("res://data/car_variants.bin",FileAccess.READ)
	signature=src.get_buffer(4).get_string_from_ascii() if src else ""
	assert(signature=="VAR1","Run tools/car_variants.py")
	passenger_meshes(src,EXTRA,models,radii,body,interior,windows)
	assert(src.get_position()==src.get_length())
	return windows

static func passenger_meshes(src:FileAccess,groups:Array,models:Dictionary,radii:Dictionary,
		body:ShaderMaterial,interior:ShaderMaterial,windows:ShaderMaterial) -> void:
	var count:=src.get_32()
	assert(count==groups.size())
	for i in count:
		var variant:int=groups[i]
		radii[variant]=src.get_float()
		for lod in 2:
			var model:=MeshReader.read(src,body)
			if not lod:
				layer(model,src,interior)
				layer(model,src,windows)
			models[variant+lod*5]=model

static func contact(mesh:ArrayMesh,i:int,world:World) -> void:
	var shadow:=PlaneMesh.new()
	var spec:=measure(i)
	var size:=Vector2(spec.y,spec.x)
	shadow.size=size*2.+Vector2(1.31,1.37)
	shadow.subdivide_width=5
	shadow.subdivide_depth=9
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sh/car_shadow.gdshader")
	world.feed(m)
	m.set_shader_parameter("half_size",size)
	m.set_shader_parameter("axles",spec.z)
	if i==2:m.set_shader_parameter("centre",.281)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,shadow.surface_get_arrays(0))
	mesh.surface_set_material(mesh.get_surface_count()-1,m)

# Luminous board above the windscreen, repeated on the kerb side.
static func boards(mesh:ArrayMesh) -> void:
	var font:Dictionary={
		"5":[31,16,16,30,1,1,30],"Л":[7,9,9,9,9,9,17],"Ы":[17,17,17,25,21,21,25],
		"Ж":[21,21,21,14,21,21,21],"Н":[17,17,17,31,17,17,17],"А":[14,17,17,31,17,17,17],
		"Я":[15,17,17,15,5,9,17],"В":[30,17,17,30,17,17,30],"О":[14,17,17,17,17,17,14],
		"К":[17,18,20,24,20,18,17],"З":[14,17,1,6,1,17,14],
	}
	var image:=Image.create(51,18,false,Image.FORMAT_RGBA8)
	for r in 2:
		var words:String=["5 ЛЫЖНАЯ","5 ВОКЗАЛ"][r]
		for i in words.length():
			var letter:String=words[i]
			if not font.has(letter):continue
			for y in 7:
				for x in 5:
					if int(font[letter][y]) & (1<<(4-x)):
						image.set_pixel(i*6+x+2,r*9+y+1,Color("3dea90" if not i else "ffeb56"))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/route_board.gdshader")
	mat.set_shader_parameter("words",ImageTexture.create_from_image(image))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array([
		Vector3(-.943,2.476,5.963),Vector3(-.064,2.476,5.963),Vector3(-.064,2.714,5.963),Vector3(-.943,2.714,5.963),
		Vector3(-1.268,1.614,2.611),Vector3(-1.268,1.614,3.768),
		Vector3(-1.268,1.893,3.768),Vector3(-1.268,1.893,2.611)])
	a[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(0,1),Vector2.ONE,Vector2.RIGHT,Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2.RIGHT,Vector2.ZERO])
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.LEFT,Vector3.LEFT,Vector3.LEFT,Vector3.LEFT])
	a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,2,1,0,3,2,4,6,5,4,7,6])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
