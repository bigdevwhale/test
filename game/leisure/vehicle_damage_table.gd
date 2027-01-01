extends RefCounted
## One row per damaged vehicle, allocated on first impact. Row zero can
## be reused by an unowned rental. Parked and moving bodies keep the
## same row while boarding and changing detail levels.
const Damage = preload("res://game/leisure/vehicle_damage.gd")
const HEADER := 4
const WIDTH := HEADER+Damage.ZONES*2
var buffer:Image
var texture:ImageTexture
var next := 1

func vector(row:int,column:int,value:Vector4) -> void:
	buffer.set_pixel(column,row,Color(value.x,value.y,value.z,value.w))

func upload(models:Dictionary,state:Dictionary,rental:bool) -> void:
	if state.is_empty():return
	if not state.has("row"):
		state.row = 0 if rental else next
		if not rental:next += 1
	var row:int = state.row
	var mesh := models.get(0) as ArrayMesh
	if not mesh or mesh.get_surface_count()<3:return
	var grow := not buffer or row>=buffer.get_height()
	if grow:
		var rows := maxi(16,nearest_po2(row+1))
		var expanded := Image.create(WIDTH,rows,false,Image.FORMAT_RGBAF)
		if buffer:expanded.blit_rect(buffer,Rect2i(Vector2i.ZERO,buffer.get_size()),Vector2i.ZERO)
		buffer = expanded
	vector(row,0,state.glass)
	vector(row,1,state.focus)
	vector(row,2,state.lamps)
	var size := Damage.Vehicles.measure(state.group)
	var marks:Dictionary = state.marks
	vector(row,3,Vector4(size.x,size.y,size.z,marks.size()+size.w))
	var pos := HEADER
	for record:Dictionary in marks.values():
		var panel := Damage.Crush.panel(record)
		var along := Damage.Crush.seam(panel,record.scar_at,size)
		buffer.set_pixel(pos,row,Color(panel,along,record.dent,record.wear))
		var colour:Color = record.get("other_paint",Color(.19,.178,.14))
		colour.a = float(posmod(record.stamp,997))*.073
		if not record.has("other_paint"):colour.a = -1.-colour.a
		buffer.set_pixel(pos+1,row,colour)
		pos += 2
	if not texture:texture = ImageTexture.create_from_image(buffer)
	elif grow:texture.set_image(buffer)
	else:texture.update(buffer)
	# All fleet meshes, including their near LODs and the player's door
	# and bonnet, share the same two paint and window materials.
	for index in [0,2]:
		var mat := mesh.surface_get_material(index) as ShaderMaterial
		if mat and mat.get_shader_parameter("damage_table")!=texture:mat.set_shader_parameter("damage_table",texture)
