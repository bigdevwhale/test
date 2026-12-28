extends RefCounted
## tools/moving_mesh.py writes little-endian arrays and clockwise triangles.
static func read(f:FileAccess,material:Material) -> ArrayMesh:
	var n:=f.get_32()
	var count:=f.get_32()
	assert(n>0 and count%3==0)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
	a[Mesh.ARRAY_INDEX]=f.get_buffer(count*4).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,material)
	return mesh
