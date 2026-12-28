extends RefCounted
## Compact input to tools/contact_light.py. One geometry record per mesh,
## plus all its placements. Only the offline command uses this code.
static func write(t: Town) -> void:
	var geometries:={}
	for body in t.get_children():
		var mesh:Mesh
		var placements:=PackedFloat32Array()
		if body is MultiMeshInstance3D:
			if body.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:continue
			var many:MultiMesh=body.multimesh
			if not many or not many.mesh or many.instance_count==0:continue
			if many.use_custom_data:continue
			mesh=many.mesh
			if body.transform==Transform3D.IDENTITY and not many.use_colors:
				placements=many.buffer
			else:
				for i in many.instance_count:
					placements.append_array(matrix(body.transform*many.get_instance_transform(i)))
		elif body is MeshInstance3D:
			if body.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:continue
			mesh=body.mesh
			placements=matrix(body.transform)
		else:continue
		if not mesh or mesh.get_surface_count()==0:continue
		# Distant emissive texts and decals do not cast contact shadows.
		if mesh is TextMesh or mesh is PlaneMesh or mesh is QuadMesh:continue
		if not geometries.has(mesh):geometries[mesh]=PackedFloat32Array()
		geometries[mesh].append_array(placements)
	var file:=FileAccess.open("res://build/contact.tmp",FileAccess.WRITE)
	var total:=0
	var instances:=0
	for mesh:Mesh in geometries:
		var transforms:PackedFloat32Array=geometries[mesh]
		instances+=transforms.size()/12
		var bytes:=transforms.to_byte_array()
		for si in mesh.get_surface_count():
			var elements:=mesh.surface_get_arrays(si)
			if elements.is_empty() or not elements[Mesh.ARRAY_VERTEX] or not elements[Mesh.ARRAY_INDEX]:continue
			var vertices:PackedVector3Array=elements[Mesh.ARRAY_VERTEX]
			var indices:PackedInt32Array=elements[Mesh.ARRAY_INDEX]
			if vertices.is_empty() or indices.size()<3 or indices.size()%3:continue
			var points:=vertices.to_byte_array()
			var ids:=indices.to_byte_array()
			file.store_32(points.size())
			file.store_32(ids.size())
			file.store_32(bytes.size())
			file.store_buffer(points)
			file.store_buffer(ids)
			file.store_buffer(bytes)
			total+=indices.size()/3
	file.close()
	print("Static occluders ",geometries.size()," meshes, ",total," triangles, ",instances," placements")

static func matrix(m:Transform3D)->PackedFloat32Array:
	var x:=m.basis.x
	var y:=m.basis.y
	var z:=m.basis.z
	var o:=m.origin
	return PackedFloat32Array([x.x,y.x,z.x,o.x,x.y,y.y,z.y,o.y,x.z,y.z,z.z,o.z])
