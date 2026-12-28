extends "res://tests/lighting.gd"
## Estimate the largest batches for camera and shadow rendering separately.
## The frustum part is conservative. Real totals include extra render passes.
var counters:={}
var labels:={}
var batches:=[]

func get_cost(m:Mesh)->int:
	if counters.has(m):return counters[m]
	var total:=0
	if m is ArrayMesh:
		for i in m.get_surface_count():
			total+=maxi(m.surface_get_array_index_len(i),m.surface_get_array_len(i))/3
	else:
		for i in m.get_surface_count():
			var a=m.surface_get_arrays(i)
			total+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()/3
	counters[m]=total
	return total

func note(root:Node,unit:String)->void:
	for child in root.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			var geometry:GeometryInstance3D=child
			if not geometry.is_visible_in_tree():continue
			var many:bool=child is MultiMeshInstance3D
			if many and not child.multimesh:continue
			var mesh:Mesh=child.multimesh.mesh if many else child.mesh
			if not mesh:continue
			var n:=1
			if many:
				n=child.multimesh.visible_instance_count
				if n<0:n=child.multimesh.instance_count
			if n<=0:continue
			var local:AABB=child.custom_aabb
			if local==AABB():local=child.get_aabb()
			var bounds:AABB=child.global_transform*local
			var dist:=bounds.get_center().distance_to(camera.global_position)
			var limit:=geometry.visibility_range_end
			if (limit>0. and dist>limit+geometry.visibility_range_end_margin) or dist<geometry.visibility_range_begin:continue
			var albedo:Material=geometry.material_override
			if not albedo and mesh.get_surface_count():albedo=mesh.surface_get_material(0)
			var name:=unit
			if labels.has(albedo):name+="/"+str(labels[albedo])
			elif albedo is ShaderMaterial and albedo.shader:name+="/"+albedo.shader.resource_path.get_file().get_basename()
			elif many:name+="/instances"
			var shadow:=geometry.cast_shadow
			var seen:=shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			for plane:Plane in camera.get_frustum():
				if plane.is_point_over(bounds.get_support(-plane.normal)):
					seen=false
					break
			var delta:=camera.global_position-camera.global_position.clamp(bounds.position,bounds.end)
			if not seen and delta.length_squared()>400.*400.:continue
			batches.append([name,int(dist),int(limit),int(delta.length()),int(bounds.size.length()),n*get_cost(mesh),int(seen),shadow,mesh.get_surface_count(),n])
		elif child.get_child_count():note(child,unit)

func run(game:Node)->int:
	game.hud.black.hide()
	game.hud.root.hide()
	game.hud.close()
	game.walker.set_process(false)
	camera=game.walker.cam
	vp=game.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	for k in game.town.mats:labels[game.town.mats[k]]=k
	var payload:={}
	var tests:=VIEWS.duplicate()
	tests.append(["fir",286.7,289.1,81.,13.])
	for view in tests:
		var winter:bool=view[0]=="fir"
		game.sky.climate.configure(3 if winter else 1,1 if winter else 2,true)
		game.sky.set_hour(14.4 if winter else 15.496,true)
		game.walker.put(view[1],view[2],deg_to_rad(view[3]),deg_to_rad(view[4]))
		game.flora.follow(camera.global_position)
		game.town.light_near(camera.global_position,game.sky.night)
		for j in 17:await RenderingServer.frame_post_draw
		game.set_process(false)
		await snapshot(view[0],14)
		batches=[]
		note(game.town,"city")
		note(game.world,"land")
		note(game.flora,"flora")
		payload[view[0]]=batches
		game.set_process(true)
	var f:=FileAccess.open("res://build/audit_"+OS.get_environment("LN_AUDIT")+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(payload))
	f.close()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),false)
	return 0
