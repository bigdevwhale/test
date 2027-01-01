extends SceneTree
## Static mesh and public API smoke test without the city.
const Finds=preload("res://game/stories/artifacts/finds.gd")

func ground(_x:float,_z:float)->float:return 3.
func lift(_x:float,_z:float)->float:return .0

func _initialize()->void:call_deferred("run")
func run()->void:
	var finds:=Finds.new()
	root.add_child(finds)
	var before:=Time.get_ticks_msec()
	finds.setup({"world":self,"town":self})
	print("Build four props ",Time.get_ticks_msec()-before," ms")
	var bad:=0
	for id:String in finds.objects:
		var obj:MeshInstance3D=finds.objects[id]
		var mesh:=obj.mesh
		var point:=finds.focus(id)
		var bounds:=obj.get_aabb()
		var arrays:=mesh.surface_get_arrays(0)
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		print(id," ",bounds," ",pos.size()," points ",indices.size()/3," tris")
		if not point.is_finite() or not bounds.has_point(obj.to_local(point)):bad+=1
		if mesh.get_surface_count()!=1 or pos.size()==0 or indices.size()>100000:bad+=1
		for x in pos:
			if not x.is_finite():bad+=1
		for n in normals:
			if not n.is_finite() or not is_equal_approx(n.length(),1.):bad+=1
		for k in range(0,indices.size(),3):
			var a:=indices[k]
			var b:=indices[k+1]
			var c:=indices[k+2]
			var v:=(pos[b]-pos[a]).cross(pos[c]-pos[a])
			if v.dot(normals[a]+normals[b]+normals[c])>.00000001:bad+=1
		finds.taken(id,true)
		if obj.visible or not finds.focus(id).is_equal_approx(point):bad+=1
		finds.taken(id,false)
		if not obj.visible:bad+=1
	finds.free()
	print("Mesh and hide/restore checks. Failures ",bad)
	quit(1 if bad>0 else 0)
