extends Node3D
## Only the player's car needs a door that opens. tools/driver_doors.py
## cuts the original road mesh at the seams, preserving all four wheels.
## The paint, glass and interior share the materials of the closed car.
const FILE := "res://data/driver_doors.bin"
const Vehicles = preload("res://game/vehicles.gd")
const FIELDS := [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,
		Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR]
var hinge := Vector3.ZERO
var handle := Vector3.ZERO
var rail := Vector3.ZERO
var angle := 1.016
var ready_to_open := false
var skin:MultiMeshInstance3D
var finish:=Color(-1.,-1.,-1.,-1.)
var outside:ArrayMesh
var shell:ArrayMesh
var fixed:Array[MeshInstance3D]=[]
var swinging:Array[MeshInstance3D]=[]
var armrest:MeshInstance3D
var reverse:ArrayMesh
var blinkers:ArrayMesh
var original:ArrayMesh
var wheel:ArrayMesh
var rim:ArrayMesh
var spokes:MeshInstance3D
var console_panel:MeshInstance3D
var dashboard:ArrayMesh
var pickup:ArrayMesh
var skips:Array[PackedInt32Array]=[]
var patches:Array[Array]=[]
var corrected:Array[PackedInt32Array]=[]
var positions:Array[PackedVector3Array]=[]

class Reader:
	var data:PackedByteArray
	var cursor:=0

	func number() -> int:
		var n:=data.decode_u32(cursor)
		cursor+=4
		return n

	func scalar() -> float:
		var x:=data.decode_float(cursor)
		cursor+=4
		return x

	func vector() -> Vector3:
		return Vector3(scalar(),scalar(),scalar())

	func take(n:int) -> PackedByteArray:
		cursor+=n
		return data.slice(cursor-n,cursor)

	func arrays() -> Array:
		var n:=number()
		var count:=number()
		if n==0:return []
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=take(n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=take(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=take(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=take(n*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR]=take(n*16).to_color_array()
		a[Mesh.ARRAY_INDEX]=take(count*4).to_int32_array()
		return a

static func layer(target:ArrayMesh,arrays:Array,material:Material) -> void:
	if arrays.is_empty():return
	target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	target.surface_set_material(target.get_surface_count()-1,material)

static func piece(arrays:Array,material:Material) -> ArrayMesh:
	if arrays.is_empty():return null
	var section := ArrayMesh.new()
	layer(section,arrays,material)
	return section

static func subset(arrays:Array,spans:PackedInt32Array,material:Material) -> ArrayMesh:
	var a:=arrays.duplicate()
	var cells:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var kept:=PackedInt32Array()
	for i in range(0,spans.size(),2):
		kept.append_array(cells.slice(spans[i],spans[i+1]))
	a[Mesh.ARRAY_INDEX]=kept
	return piece(a,material)

func setup(cabin,spans:Array[PackedInt32Array]) -> void:
	name="Водительская дверь"
	# Allocate only once a model has been loaded and can own these nodes.
	skin=MultiMeshInstance3D.new()
	armrest=MeshInstance3D.new()
	spokes=MeshInstance3D.new()
	console_panel=MeshInstance3D.new()
	original=cabin.trim.mesh
	wheel=cabin.wheel.mesh
	rim=subset(wheel.surface_get_arrays(0),spans[3],cabin.material)
	spokes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	console_panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabin.wheel.add_child(spokes)
	cabin.add_child(console_panel)
	var base:=original.surface_get_arrays(0)
	dashboard=subset(base,spans[0],cabin.material)
	pickup=subset(base,spans[1],cabin.material)
	armrest.mesh=subset(base,spans[2],cabin.material)
	armrest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(armrest)
	add_child(skin)
	skin.rotation.y=PI
	for i in 3:
		var roof := MeshInstance3D.new()
		var door := MeshInstance3D.new()
		roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		door.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabin.add_child(roof)
		add_child(door)
		fixed.append(roof)
		swinging.append(door)

func select(index:int,source:ArrayMesh,cabin) -> void:
	ready_to_open=false
	reverse=null
	blinkers=null
	hide()
	transform=Transform3D.IDENTITY
	if original:
		cabin.trim.mesh=original
		cabin.wheel.mesh=wheel
		spokes.mesh=null
		console_panel.mesh=null
		cabin.lenses.show()
		cabin.windows.show()
		for item in fixed:item.hide()
	if not FileAccess.file_exists(FILE) or not cabin.loaded:return
	var f:=FileAccess.open(FILE,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="DOR4":return
	var count:=f.get_32()
	var spans:Array[PackedInt32Array]=[]
	for i in 4:spans.append(f.get_buffer(f.get_32()*4).to_int32_array())
	var offset:=0
	for i in count:
		var id:=f.get_32()
		var start:=f.get_32()
		if index==id:offset=start
	if offset==0:return
	f.seek(offset)
	var bytes:=f.get_32()
	var r:=Reader.new()
	r.data=f.get_buffer(f.get_32()).decompress(bytes,FileAccess.COMPRESSION_DEFLATE)
	if r.data.size()!=bytes:return
	hinge=r.vector()
	handle=r.vector()
	rail=r.vector()
	angle=r.scalar()
	skips.clear()
	patches.clear()
	corrected.clear()
	positions.clear()
	outside=ArrayMesh.new()
	shell=ArrayMesh.new()
	for i in 3:
		var vertices:=r.number()
		var indices:=r.number()
		if vertices!=source.surface_get_array_len(i) or indices!=source.surface_get_array_index_len(i):
			push_warning("Vehicle %d has changed. Rebuild with python tools/driver_doors.py"%index)
			return
		var count_changed:=r.number()
		corrected.append(r.take(count_changed*4).to_int32_array())
		positions.append(r.take(count_changed*12).to_vector3_array())
		skips.append(r.take(r.number()*4).to_int32_array())
		patches.append(r.arrays())
		var moving:=r.arrays()
		layer(outside,moving,source.surface_get_material(i))
		if i==0:layer(shell,moving,source.surface_get_material(i))
	var trim:=r.arrays()
	layer(outside,trim,source.surface_get_material(0))
	layer(shell,trim,source.surface_get_material(0))
	if not original:setup(cabin,spans)
	cabin.trim.mesh=pickup if index in [36,37] else dashboard
	cabin.lenses.hide()
	cabin.windows.hide()
	var materials:=[cabin.material,cabin.mirrors,cabin.glass]
	for i in 3:
		fixed[i].position=-cabin.position
		fixed[i].mesh=piece(r.arrays(),materials[i])
		fixed[i].show()
		swinging[i].mesh=piece(r.arrays(),materials[i])
	reverse=piece(r.arrays(),null)
	blinkers=piece(r.arrays(),null)
	spokes.mesh=piece(r.arrays(),cabin.material)
	cabin.wheel.mesh=rim if spokes.mesh else wheel
	console_panel.mesh=piece(r.arrays(),cabin.material)
	console_panel.position=-cabin.position
	assert(r.cursor==bytes)
	var size:=Vehicles.measure(index)
	armrest.position=Vector3((.929 if index==37 else .887)-size.y,cabin.position.y,.0)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=outside
	batch.instance_count=1
	batch.set_instance_transform(0,Transform3D.IDENTITY)
	skin.multimesh=batch
	finish=Color(-1.,-1.,-1.,-1.)
	for part in swinging:part.hide()
	ready_to_open=true
	show()

func opening(arrays:Array,i:int) -> void:
	if i>=3 or not ready_to_open:return
	# Keep all other triangles in their existing order, including the
	# original axle tags, wiper hinges and plate UV coordinates.
	# Small overrides close the arch seams and trim the interior floor
	# at full steering lock. Never mutate the shared road model.
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var changed:=corrected[i]
	var coords:=positions[i]
	for k in changed.size():points[changed[k]]=coords[k]
	arrays[Mesh.ARRAY_VERTEX]=points
	var skip:=skips[i]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var result:=PackedInt32Array()
	var start:=0
	for j in range(0,skip.size(),2):
		result.append_array(indices.slice(start,skip[j]))
		start=skip[j+1]
	result.append_array(indices.slice(start))
	var patch:=patches[i]
	if not patch.is_empty():
		result.append_array(patch[Mesh.ARRAY_INDEX])
		for field:int in FIELDS:arrays[field].append_array(patch[field])
		# Godot adds a tangent stream on upload. Rebuild that stream
		# from normals after appending the new rows at the aperture.
		arrays[Mesh.ARRAY_TANGENT]=null
	arrays[Mesh.ARRAY_INDEX]=result
	patches[i]=[]

func display(inside:bool,paint:Color) -> void:
	if not ready_to_open:return
	var material:=shell if inside else outside
	if skin.multimesh.mesh!=material:
		skin.multimesh.mesh=material
		for part in swinging:part.visible=inside
	if paint!=finish:
		finish=paint
		skin.multimesh.set_instance_custom_data(0,finish)

func swing(amount:float) -> void:
	if not ready_to_open:return
	var turn:=Basis(Vector3.UP,-amount*angle)
	transform=Transform3D(turn,hinge-turn*hinge)
