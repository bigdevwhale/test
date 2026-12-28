extends RefCounted
## Only the intermediate band uses a lower-cost shadow. The real crown
## still draws at every distance where the player can see its branches.
var proxy:MultiMeshInstance3D
var shade:=ShaderMaterial.new()
var ready:=false
var nearby:Array[MultiMeshInstance3D]=[]

## The shadow map cannot resolve single twigs. Cast from the lighter level,
## whose cards repeat finer sprays, instead of redrawing the full crown.
func caster(tree:ArrayMesh) -> ArrayMesh:
	var light:=ArrayMesh.new()
	for s in tree.get_surface_count():
		light.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tree.surface_get_arrays(s))
		var mat:ShaderMaterial=tree.surface_get_material(s).duplicate()
		if mat.shader==preload("res://game/sh/leaf.gdshader"):mat.set_shader_parameter("shadow_model",true)
		mat.set_shader_parameter("near_fade",Vector2(-2.,-1.))
		mat.set_shader_parameter("far_fade",Vector2(1e6,2e6))
		light.surface_set_material(s,mat)
	return light

func attach(trees:Node) -> void:
	proxy=MultiMeshInstance3D.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var points:=PackedVector3Array()
	var order:=PackedInt32Array()
	var normals:=PackedVector3Array()
	for z in 2:
		var j:=4*z
		points.append_array(PackedVector3Array([Vector3(-.5,0,z),Vector3(.5,0,z),Vector3(-.5,1,z),Vector3(.5,1,z)]))
		for p in 4:normals.append(Vector3.BACK)
		order.append_array(PackedInt32Array([j,j+1,j+2,j+1,j+3,j+2]))
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_INDEX]=order
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	shade.shader=preload("res://game/sh/crown_shade.gdshader")
	shade.set_shader_parameter("frames",trees.frames)
	shade.set_shader_parameter("summer_tree",trees.sprites[0])
	shade.set_shader_parameter("bare_tree",trees.sprites[1])
	shape.surface_set_material(0,shade)
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=shape
	proxy.multimesh=m
	# These billboards are aligned to the sun. Local lights use the
	# volumetric crowns in the near batch below.
	proxy.layers=preload("res://game/nature/local_shadows.gd").CANOPY
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	trees.add_child(proxy)
	for pair in trees.mm:
		for tier in pair:tier.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var twig:=MultiMeshInstance3D.new()
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_custom_data=true
		mesh.mesh=caster(pair[1].multimesh.mesh)
		twig.multimesh=mesh
		twig.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		trees.add_child(twig)
		nearby.append(twig)
	ready=true
	trees.at=Vector2(1e9,1e9)

func stream(trees:Node,sets:Array) -> void:
	if not ready:return
	var positions:=PackedFloat32Array()
	# Draw fine needles and twigs in the first few metres of shadows.
	# Two-metre hysteresis prevents a tree switching abruptly at the edge.
	var radius:=minf(trees.r0-6.,16.8)
	var max_d:=(radius+4.)**2
	var min_d:=maxf(.0,radius-7.)**2
	var mid_d:=maxf(.0,trees.r0-13.5)**2
	for s in sets.size():
		var pair:Array=sets[s]
		var close:=PackedFloat32Array()
		# The entire intermediate batch already belongs to the proxy.
		# Only scan the smaller near batch, avoiding the shared annulus.
		var data:PackedFloat32Array=pair[0]
		for i in range(0,data.size(),16):
			var d2:=Vector2(data[i+3],data[i+11]).distance_squared_to(trees.at)
			if d2<max_d:close.append_array(data.slice(i,i+16))
			if d2>min_d and d2<=mid_d:positions.append_array(data.slice(i,i+16))
		positions.append_array(pair[1])
		trees._stream_trees(nearby[s],close)
	shade.set_shader_parameter("transition",Vector2(radius-6.,radius-2.))
	shade.set_shader_parameter("extend",Vector2(trees.r1-18.,trees.r1+4.))
	trees._stream_trees(proxy,positions)
	if not positions.is_empty():
		var bounds:=proxy.multimesh.custom_aabb
		bounds.position-=Vector3(10,2,10)
		bounds.size+=Vector3(20,36,20)
		proxy.multimesh.custom_aabb=bounds
