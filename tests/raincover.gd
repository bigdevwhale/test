extends SceneTree
## Extract the exact roofs and canopies already used by the static town.
## Used off line by tools/exposure.py, never during the walk.
const Cache=preload("res://game/town_buffer.gd")
func _initialize()->void:
	var cache:Cache=ResourceLoader.load(Cache.PATH)
	if not cache or not cache.current():
		push_error("Build the static architecture cache first")
		quit(1)
		return
	var file:=FileAccess.open("res://build/roofs.tmp",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	var total:=0
	for obj in cache.tiles:
		for i in obj.get_surface_count():
			var elements:=obj.surface_get_arrays(i)
			if elements.is_empty():continue
			var vertices:PackedVector3Array=elements[Mesh.ARRAY_VERTEX]
			var indices:PackedInt32Array=elements[Mesh.ARRAY_INDEX]
			var positions:=vertices.to_byte_array()
			var ids:=indices.to_byte_array()
			file.store_32(positions.size())
			file.store_32(ids.size())
			file.store_buffer(positions)
			file.store_buffer(ids)
			total+=indices.size()/3
	file.close()
	print("Rain cover source ",total," triangles")
	quit(0 if total>0 else 1)
