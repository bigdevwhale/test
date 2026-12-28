extends RefCounted
## Slender shoots are shared. Visibility and LOD are determined per chunk
## of a crown, not by the distance to the foot of a tree.
const FILE:="res://data/sprigs.bin"
var bins:=[]
var nodes:Array[MultiMeshInstance3D]=[]
var materials:Array[ShaderMaterial]=[]
var last:=Vector3(1e6,1e6,1e6)
var next:=0
var snow:=false
var frosted:=false
var close:=4.75
var detail:=1.84

func geometry(f:FileAccess,pine:bool,fine:bool,noise:Texture2D) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var n:=f.get_32()
	var total:=f.get_32()
	a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
	a[Mesh.ARRAY_INDEX]=f.get_buffer(total*4).to_int32_array()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/needles.gdshader")
	mat.set_shader_parameter("pine",pine)
	mat.set_shader_parameter("fine",fine)
	mat.set_shader_parameter("tex",preload("res://tex/leaf_pine.png") if pine else preload("res://tex/leaf_spruce.png"))
	mat.set_shader_parameter("noise_tex",noise)
	materials.append(mat)
	mesh.surface_set_material(0,mat)
	return mesh

func load_data(flora:Node) -> void:
	if DisplayServer.get_name()=="headless" or OS.has_environment("LN_SIMPLE_TREES") or not FileAccess.file_exists(FILE):return
	var f:=FileAccess.open(FILE,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="BUD2":return
	for kind in [1,2]:
		var noise:Texture2D=flora.world.tex.noise_tex
		var kit:=[geometry(f,kind==1,false,noise),geometry(f,kind==1,false,noise),geometry(f,kind==1,true,noise)]
		for form in 4:
			var groups:=[]
			for block in f.get_32():
				var n:=f.get_32()
				var bounds:=f.get_buffer(24).to_vector3_array()
				var aabb:=AABB(bounds[0],bounds[1])
				var data:=f.get_buffer(64*n).to_float32_array()
				var bundle:=[aabb,aabb.get_center()]
				for mesh:ArrayMesh in kit:
					var spray:=MultiMesh.new()
					spray.transform_format=MultiMesh.TRANSFORM_3D
					spray.use_custom_data=true
					spray.mesh=mesh
					spray.instance_count=n
					spray.buffer=data
					spray.custom_aabb=aabb
					bundle.append(spray)
				groups.append(bundle)
			bins.append(groups)
	assert(f.get_position()==f.get_length())
	warm(flora)
	update_ranges(flora)

## The first spruce within reach used to stop the walk while the driver built
## its pipelines. Keep one bough of each kind under the ground from the start.
func warm(flora:Node) -> void:
	for groups in [bins[0],bins[4]]:
		for batch:MultiMesh in groups[0].slice(2):
			var inst:=MultiMeshInstance3D.new()
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.multimesh=batch
			inst.position=Vector3(0,-900,0)
			flora.add_child(inst)

func update_ranges(flora:Node) -> void:
	if bins.is_empty():return
	close=2.84 if flora.r0<30. else 3.53 if flora.r0<38. else 7.4
	detail=1.18 if flora.r0<30. else 1.38 if flora.r0<38. else 1.72
	for mat in materials:
		mat.set_shader_parameter("radius",close)
		mat.set_shader_parameter("inner",detail)
	for i in [1,2]:
		flora.leaf_mats[i][0].set_shader_parameter("needles",close)
	last=Vector3(1e6,1e6,1e6)

func spawn(flora:Node,at:Transform3D,batch:MultiMesh,hue:float,lowest:float) -> void:
	if nodes.size()<=next:
		var inst:=MultiMeshInstance3D.new()
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(inst)
		flora.add_child(inst)
	var n:=nodes[next]
	if n.multimesh!=batch:n.multimesh=batch
	n.transform=at
	n.set_instance_shader_parameter("tree_hue",hue)
	n.set_instance_shader_parameter("lowest",lowest)
	n.visible=true
	next+=1

func follow(flora:Node,cam:Vector3) -> void:
	if bins.is_empty() or (snow==frosted and cam.distance_squared_to(last)<.091):return
	frosted=snow
	last=cam
	next=0
	var p:=Vector2(cam.x,cam.z)
	var cell:=Vector2i((p/25.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var location:=cell+Vector2i(i,j)
			if not flora.cells.has(location):continue
			var groups:Dictionary=flora.cells[location]
			for slot in range(4,12):
				if not groups.has(slot):continue
				var list:PackedFloat32Array=groups[slot]
				for k in range(0,list.size(),16):
					var root:=Vector3(list[k+3],list[k+7],list[k+11])
					if Vector2(root.x,root.z).distance_squared_to(p)>17.*17.:continue
					var t:=Transform3D(Vector3(list[k],0,list[k+8]),Vector3(0,list[k+5],0),Vector3(list[k+2],0,list[k+10]),root)
					var eye:=t.affine_inverse()*cam
					var lowest:=root.y+2.5 if list[k+15]>1.5 else -10000.
					var scales:=t.basis.get_scale().abs()
					var outer:=(close+.32)**2
					var finer:=(detail+.32)**2
					for bundle in bins[slot-4]:
						var box:AABB=bundle[0]
						var delta:Vector3=(eye-eye.clamp(box.position,box.end))*scales
						var d:=delta.length_squared()
						if d>outer:continue
						spawn(flora,t,bundle[3 if frosted else 2],list[k+12],lowest)
						if d<finer:spawn(flora,t,bundle[4],list[k+12],lowest)
	for i in range(next,nodes.size()):nodes[i].hide()
