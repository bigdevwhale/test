extends RefCounted
## A small, independently skinned overgarment. It shares the figure's bone
## atlas and instance data, but has its own mesh, shader and reflective trim.
const Figures = preload("res://game/citizens.gd")
const PATH := "res://data/keeper_vests.bin"
var offsets := {}
var meshes := {}
var material:ShaderMaterial
var gloves:ShaderMaterial


func open(models) -> void:
	meshes.clear()
	offsets.clear()
	var file := FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="KPV2":return
	for i in file.get_32():
		var slot := file.get_32()
		offsets[slot] = file.get_32()
	var source:ShaderMaterial = models.sets[0].mesh.surface_get_material(0)
	gloves = ShaderMaterial.new()
	gloves.shader = preload("res://game/sh/keeper_gloves.gdshader")
	gloves.set_shader_parameter("resident_state",source.get_shader_parameter("resident_state"))
	material = ShaderMaterial.new()
	material.shader = preload("res://game/sh/keeper_vest.gdshader")
	for key in ["skin","postures","resident_state","profiles","fabric","skins","cloths","span","walk_rows","stand_rows","sit_rows","posture_rows","people","dyes"]:
		material.set_shader_parameter(key,source.get_shader_parameter(key))


func get_mesh(slot:int) -> Mesh:
	if not offsets.has(slot):return null
	if meshes.has(slot):return meshes[slot]
	var file := FileAccess.open(PATH,FileAccess.READ)
	file.seek(offsets[slot])
	var mats:Array[ShaderMaterial] = [material,gloves]
	var mesh := Figures.read(file,mats)
	mesh.custom_aabb = AABB(Vector3(-.67,.42,-.57),Vector3(1.34,1.59,1.55))
	meshes[slot] = mesh
	return mesh


func wear(node:MultiMeshInstance3D,models,who:int,kind:int) -> void:
	# models.show() assigns the actual LOD and state slot, including changes
	# made by the display settings, seasonal outfit or zoom lens.
	node.visible = false
	for season in models.seasons:
		for lod in 3:
			var slot:int = (kind+season*models.variants)*5+lod
			var record = models.holders[slot].get(who)
			if not record or record[1]!=models.tick:continue
			var shape := get_mesh(slot)
			if not shape:return
			if not node.multimesh:
				var multi := MultiMesh.new()
				multi.transform_format = MultiMesh.TRANSFORM_3D
				multi.use_custom_data = true
				multi.instance_count = 1
				node.multimesh = multi
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mm:MultiMesh = models.sets[slot]
			if node.multimesh.mesh!=shape:node.multimesh.mesh = shape
			var form:Transform3D = node.get_parent().transform.affine_inverse()*mm.get_instance_transform(record[0])
			node.multimesh.set_instance_transform(0,form)
			node.multimesh.set_instance_custom_data(0,mm.get_instance_custom_data(record[0]))
			node.visible = true
			return
