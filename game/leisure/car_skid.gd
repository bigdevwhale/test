extends MeshInstance3D
## A short pair of tyre ribbons, written only on paved surfaces. The first
## sample of each new slide is detached from the previous manoeuvre.
const Contact = preload("res://game/leisure/car_contacts.gd")
const SEGMENTS := 320
const SPAN := .19
const LIFE := 14.
var _paint := ShaderMaterial.new()
var _buffer := ArrayMesh.new()
var _corners := PackedVector3Array()
var _stamp := PackedVector3Array()
var _attributes := PackedVector2Array()
var _origin := Vector2.INF
var _strength := .0
var _elapsed := .0
var _latest := .0
var _cursor := 0

func _ready() -> void:
	name = "Следы торможения"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()
	set_process(false)
	_corners.resize(4)
	_stamp.resize(8)
	_attributes.resize(8)
	_paint.shader = preload("res://game/sh/car_skid.gdshader")
	_paint.set_shader_parameter("lifetime",LIFE)

func _allocate() -> void:
	# Two strips per slot. Geometry and UVs are separate uncompressed
	# streams. A new slot uploads eight positions and eight pairs only.
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedInt32Array()
	vertices.resize(SEGMENTS*8)
	uvs.resize(vertices.size())
	ids.resize(SEGMENTS*12)
	for i in SEGMENTS:
		for wheel in 2:
			var j := i*12+wheel*6
			var base := i*8+wheel*2
			for corner in [0,1,4,4,1,5]:
				ids[j]=base+corner
				j+=1
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_INDEX] = ids
	_buffer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	_buffer.surface_set_material(0,_paint)
	mesh = _buffer

func _process(dt:float) -> void:
	_elapsed += dt
	_paint.set_shader_parameter("clock",_elapsed)
	if _elapsed-_latest>=LIFE:
		hide()
		set_process(false)
		end()

func end() -> void:
	_origin = Vector2.INF
	_strength = .0

func stamp(w:Walker,car) -> void:
	var road = car.road
	var grade:float = road.camber
	var power:float = car.skid*(1.-car.wet*.87)*(1.-smoothstep(.0,.11,car.snow_cover))
	if power<.065 or car.texture not in ["asphalt","stone"] or not road.hubs.is_finite() or absf(car.speed)<.95:
		end()
		return
	var dir := Contact.forward(car.heading)
	var right := Contact.right(dir)
	var axle:Vector2 = Town.v2(w.position)-dir*car.spec.size.z
	var separation := _origin.distance_squared_to(axle)
	if separation<SPAN*SPAN:return
	# Don't bridge gaps after a relocation or a sudden collision.
	var join := separation<4. and absf(road.hubs.z-_corners[0].y)<.65
	var width := Vector3(right.x,tan(grade),right.y)*(.105+.018*power)
	for side in 2:
		var wheel:Vector2 = axle+right*(car.spec.size.y-.119)*(1. if side else -1.)
		var center := Vector3(wheel.x,road.hubs[2+side]+.021,wheel.y)
		for edge in 2:
			var id := 2*side+edge
			var sign_x := 1. if edge else -1.
			_stamp[id] = _corners[id]
			_attributes[id] = Vector2(sign_x*_strength,_elapsed)
			_corners[id] = center+sign_x*width
			_stamp[id+4] = _corners[id]
			_attributes[id+4] = Vector2(sign_x*power,_elapsed)
	_origin = axle
	_strength = power
	if not join:return
	if not mesh:_allocate()
	if not visible:
		global_transform = Transform3D.IDENTITY
		custom_aabb = AABB(w.position-Vector3.ONE*8.,Vector3.ONE*16.)
		show()
		set_process(true)
	elif not custom_aabb.has_point(w.position):
		custom_aabb=custom_aabb.expand(w.position).grow(4.)
	_buffer.surface_update_vertex_region(0,_cursor*8*12,_stamp.to_byte_array())
	_buffer.surface_update_attribute_region(0,_cursor*8*8,_attributes.to_byte_array())
	_latest = _elapsed
	_cursor = (_cursor+1)%SEGMENTS
