extends "res://game/detail.gd"
## Shared masonry, gilding and static metal castings for the central streets.
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const CHALK := Color("f5f1e7")
const MARBLE := Color("e1dbcd")
const GRANITE := Color("937169")
const BASE := Color("5b4b46")
const ZINC := Color("717575")
const DARK := Color("242931")
const METAL := Color("313234")
const GOLD := Color("daaa57")
const BRASS := Color("ad7e3c")
const ORNAMENT := Color("514739")
const WOOD := Color("985e34")
const HONEY := Color("c48c4d")
const ALLEY := -.7536
const FACING := .8172
var meshes := {}

func part(f: Transform3D, p: Vector3, w: float, h: float, d: float, c: Color, mat := "paint") -> void:
	t.box(mat,f.translated_local(p),Vector3(w,h,d),c,true)

func letters(word: String, f: Transform3D, w: float, h: float, col: Color, depth := .035) -> void:
	var m := Landmarks.metal_mat(col,.47,.357)
	preload("res://game/gorky.gd").new(t).letters(word, f, Vector2(w,h), m, depth)

static var finishes:Dictionary={}
static var finish_loaded:=false

static func coating(arrays:Array,title:String)->void:
	if not finish_loaded:
		finish_loaded=true
		var file:=FileAccess.open("res://data/bronze.bin",FileAccess.READ)
		if file and file.get_buffer(4).get_string_from_ascii()=="OXI1":
			for i in file.get_32():
				var n:=file.get_32()
				var count:=file.get_32()
				var id:=file.get_buffer(n).get_string_from_utf8()
				finishes[id]=[file.get_buffer(8*count).to_vector2_array(),file.get_buffer(8*count).to_vector2_array()]
	var size:int=arrays[Mesh.ARRAY_VERTEX].size()
	if not finishes.has(title) or finishes[title][0].size()!=size:
		var fallback:=PackedVector2Array()
		fallback.resize(size)
		fallback.fill(Vector2(1.,.51))
		arrays[Mesh.ARRAY_TEX_UV]=fallback
		fallback.fill(Vector2(1.,.0))
		arrays[Mesh.ARRAY_TEX_UV2]=fallback
		return
	arrays[Mesh.ARRAY_TEX_UV]=finishes[title][0]
	arrays[Mesh.ARRAY_TEX_UV2]=finishes[title][1]

func casting(name: String, f: Transform3D, sz: float, col: Color, metallic := .68, roughness := .32) -> void:
	if not meshes.has(name):
		var file := FileAccess.open("res://data/"+name+".meshbin",FileAccess.READ)
		assert(file,"Missing sculpture data. Run tools/sculpt.py")
		var n := file.get_32()
		var count := file.get_32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(12*n).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(12*n).to_vector3_array()
		arrays[Mesh.ARRAY_INDEX] = file.get_buffer(4*count).to_int32_array()
		coating(arrays,name)
		var object := ArrayMesh.new()
		object.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		meshes[name] = object
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/cast_metal.gdshader")
	mat.set_shader_parameter("body",col)
	mat.set_shader_parameter("metal",metallic)
	mat.set_shader_parameter("micro",roughness)
	mat.set_shader_parameter("flecks",preload("res://tex/concrete_wall_006_d.jpg"))
	var mi := t.put(meshes[name],f.scaled_local(Vector3.ONE*sz),mat)
	mi.visibility_range_end = 210 if name=="swan" else 370

func pedestal(tr: Transform3D,w: float,depth: float,rise: float,n: int,tread: float,col: Color) -> void:
	for i in n:
		var y := (i+1)*rise
		var b := w-i*tread*2
		var d := depth-i*tread*2
		part(tr,U*(y-rise-.075),b,rise+.048,d,col,"stone")
		part(tr,U*(y-.033),b+.035,.033,d+.035,col.lightened(.094),"stone")
		t.add_deck(tr,b,d,tr.origin.y+y)

func twin_lamp() -> void:
	# Two opal globes carried on S-shaped scrolls.
	var f := Transform3D.IDENTITY
	lathe(f,PackedVector2Array([Vector2(.205,0),Vector2(.205,.125),Vector2(.144,.169),
		Vector2(.138,.22),Vector2(.103,.263),Vector2(.085,.872),Vector2(.118,.938),
		Vector2(.118,.978),Vector2(.062,1.067),Vector2(.047,3.54),Vector2(.104,3.583),
		Vector2(.11,3.663),Vector2(.056,3.726),Vector2(.056,3.854),Vector2(.014,4.121)]),DARK,"enamel",12)
	ball(U*3.823,Vector3(.09,.104,.09),METAL)
	for s in [-1,1]:
		var arm := PackedVector3Array()
		for j in 17:
			var a := PI*(-.31+j*.099)
			arm.append(Vector3(s*(.29+.235*cos(a)),3.667+.224*sin(a),0))
		pipe(arm,.021,DARK)
		pipe([Vector3(0,3.477,0),Vector3(s*.253,3.681,0),Vector3(.594*s,3.692,0),
			Vector3(.709*s,3.754,0),Vector3(.709*s,3.85,0)],.034,DARK)
		var upper := Vector3(.709*s,3.871,0)
		rod(upper-U*.117,upper,.05,DARK,"enamel",14,.157)
		ring(upper,U,.149,.02,METAL)
		ball(upper+U*.202,Vector3(.214,.245,.214),CHALK,"lamp",16)

func add_lamp(rows: Array,tr: Transform3D) -> void:
	rows.append(tr)
	obstacle(tr.origin,.114,8)
	t.lamp_pos.append(tr.origin+U*4.02)
