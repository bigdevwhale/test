extends "res://game/commercial.gd"
## Pump track beyond the stage and the paved part of the skate plaza.
const CENTER:=Vector3(-524.5,0.,33.85)
var orient:=Basis(Vector3.UP,.855)
var cols:int
var rows:int
var step:float
var points:PackedVector3Array
var verge:PackedVector2Array
var track_frame:=Transform3D(orient,CENTER)
var inverse:=track_frame.inverse()

func build() -> void:
	var file:=FileAccess.open("res://data/yashlek.bin",FileAccess.READ)
	if not file:
		push_warning("Missing data/yashlek.bin")
		return
	cols=file.get_32()
	rows=file.get_32()
	step=file.get_float()
	var near_count:=file.get_32()
	var mid_count:=file.get_32()
	var far_count:=file.get_32()
	var n:=cols*rows
	points=file.get_buffer(n*12).to_vector3_array()
	var normals:=file.get_buffer(n*12).to_vector3_array()
	verge=file.get_buffer(n*8).to_vector2_array()
	var indices:=file.get_buffer(near_count*4).to_int32_array()
	var mid_indices:=file.get_buffer(mid_count*4).to_int32_array()
	var far_indices:=file.get_buffer(far_count*4).to_int32_array()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=verge
	a[Mesh.ARRAY_INDEX]=indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.052:mid_indices,.176:far_indices})
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/yashlek.gdshader")
	material.set_shader_parameter("road",preload("res://tex/asphalt_02_d.jpg"))
	material.set_shader_parameter("grain",preload("res://tex/asphalt_02_n.jpg"))
	material.set_shader_parameter("aggregate",preload("res://tex/asphalt_02_h.jpg"))
	material.set_shader_parameter("turf",preload("res://tex/leafy_grass_d.jpg"))
	material.set_shader_parameter("blade",preload("res://tex/leafy_grass_n.jpg"))
	material.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
	material.set_shader_parameter("flakes",preload("res://tex/snow_02_n.jpg"))
	var mi:=t.put(m,track_frame,material)
	mi.visibility_range_end=294.

func surface(x:float,z:float) -> float:
	return sample_at(x,z,false)

func asphalt(x:float,z:float) -> bool:
	return sample_at(x,z,true) < .0

func sample_at(x:float,z:float,edge:bool) -> float:
	if points.is_empty():return INF if edge else -INF
	var q:=inverse*Vector3(x,0.,z)-points[0]
	var u:=q.x/step
	var v:=q.z/step
	var i:=floori(u)
	var j:=floori(v)
	if i<0 or j<0 or i>=cols-1 or j>=rows-1:return INF if edge else -INF
	u-=i
	v-=j
	var nw:=j*cols+i
	var se:=nw+cols+1
	var outer:=nw+1 if u>v else nw+cols
	# Match the NW to SE diagonal used by the near mesh. Evaluating
	# each contact independently keeps both tyres on the curved bank.
	if edge:
		return (1.-maxf(u,v))*verge[nw].x+absf(u-v)*verge[outer].x+minf(u,v)*verge[se].x
	return (1.-maxf(u,v))*points[nw].y+absf(u-v)*points[outer].y+minf(u,v)*points[se].y
