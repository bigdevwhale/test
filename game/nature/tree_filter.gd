extends RefCounted
## Tree shadow casters must include the trees behind us. For the colour
## pass send only crowns intersecting the expanded viewing frustum.
## Filtering whole runs first keeps allocations independent of tree count.
var compiled:=[]
var facing:=Vector3.ZERO
var eye:=Vector3(1e8,1e8,1e8)
var last_fov:=0.
var last_width:=0.
var full:=0
var live:=0
var disabled:=OS.has_environment("LN_ALL_TREES")
var radii:=PackedFloat32Array()
var heights:=PackedFloat32Array()

func load_sets(flora:Node,batches:Array)->void:
	compiled=batches
	eye=Vector3(1e8,1e8,1e8)
	if not radii.is_empty():return
	for pair:Array in flora.meshes:
		var b:AABB=pair[0].get_aabb().merge(pair[1].get_aabb())
		var span:=b.position.abs().max(b.end.abs())
		radii.append(Vector2(span.x,span.z).length()*1.14+.79)
		heights.append(span.y+1.16)

func view(flora:Node,position:Vector3)->void:
	if compiled.is_empty():return
	var viewport:Viewport=flora.get_viewport()
	var cam:=viewport.get_camera_3d()
	var basis:=cam.global_transform.basis if cam else Basis()
	var fov:=cam.fov if cam else 179.
	var screen:=viewport.get_visible_rect().size
	var aspect:=screen.x/maxf(1.,screen.y)
	# Nine degrees of angular slack, with a matching buffer for parallax.
	if eye.distance_squared_to(position)<29. and facing.dot(basis.z)>.9878 and fov<=last_fov+.28 and absf(last_width-aspect)<.006:
		return
	facing=basis.z
	eye=position
	last_width=aspect
	last_fov=fov
	full=0
	live=0
	var clip:bool=not disabled and cam!=null and flora.crown_shade.ready
	var planes:Array[Plane]=[]
	if clip:
		var inside:=position-facing*8.
		for plane:Plane in cam.get_frustum():
			planes.append(-plane if plane.is_point_over(inside) else plane)
	for s in compiled.size():
		var extent:=radii[s]
		var height:=heights[s]
		for lod in 2:
			var data:PackedFloat32Array=compiled[s][lod]
			var target:MultiMeshInstance3D=flora.mm[s][lod]
			if not clip or data.size()<32:
				flora._stream_trees(target,data)
				continue
			var start:=-1
			var result:=PackedFloat32Array()
			for i in range(0,data.size(),16):
				var scale:=data[i+5]
				var half:=.5*height*scale
				var p:=Vector3(data[i+3],data[i+7]+half-.35,data[i+11])
				var radius:=extent*scale
				var pad:=6.+.168*(p.distance_to(eye)+maxf(half,radius))
				var hidden:=false
				for plane:Plane in planes:
					if plane.distance_to(p)>radius+absf(plane.normal.y)*half+pad:
						hidden=true
						break
				if hidden:
					if start<0:continue
					result.append_array(data.slice(start,i))
					start=-1
				elif start<0:start=i
			if start==0:result=data
			elif start>0:result.append_array(data.slice(start))
			full+=data.size()/16
			live+=result.size()/16
			flora._stream_trees(target,result)
