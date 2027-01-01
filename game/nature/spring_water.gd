extends RefCounted
## Active springs are rebuilt independently of the cached stonework. The
## nozzle, trajectory, recirculation bowl and spray share one impact point.
const G:=9.81
const PUSHKA:=Vector3(.0,1.128,1.21)
const PROKHLADNY:=Vector3(.0,.883,.664)
const RADIUS:=3.27
const POOL=preload("res://game/sh/park_west_pool.gdshader")
const THREAD=preload("res://game/sh/park_west_jet.gdshader")
const DROPS=preload("res://game/sh/spring_drops.gdshader")

static func install(t:Town,walk:Transform3D,pond:Vector3,level:float)->void:
	var drop:=PUSHKA.y-level
	var reach:=.79*sqrt(2.*drop/G)
	var impact:=Vector2(-pond.x,PUSHKA.z+reach-pond.z)
	var basin:=walk.translated_local(pond+Vector3.UP*level)
	var discharge:=Vector3(reach,drop,.021)
	t.mats.pw_pool=_pool(t,basin,_dish(impact),impact,discharge,false)
	_stream(t,walk.translated_local(PUSHKA),discharge)

static func trough(t:Town,tr:Transform3D)->void:
	var pool:=PlaneMesh.new()
	pool.size=Vector2(1.259,.663)
	pool.subdivide_width=63
	pool.subdivide_depth=35
	var centre:=Vector3(.0,.312,.819)
	var discharge:=Vector3(centre.z-PROKHLADNY.z,PROKHLADNY.y-centre.y,.019)
	_pool(t,tr.translated_local(centre),pool,Vector2.ZERO,discharge,true)
	_stream(t,tr.translated_local(PROKHLADNY),discharge)

static func _pool(t:Town,frame:Transform3D,mesh:Mesh,hit:Vector2,flow:Vector3,small:bool)->ShaderMaterial:
	var water:=ShaderMaterial.new()
	water.shader=POOL
	t.world.feed(water)
	water.set_shader_parameter("ripples",t.world.tex.noise_n)
	water.set_shader_parameter("impact",hit)
	water.set_shader_parameter("discharge",flow)
	water.set_shader_parameter("small_bowl",small)
	water.set_shader_parameter("reflections",not small)
	var liquid:=t.put(mesh,frame,water)
	liquid.extra_cull_margin=.085
	liquid.visibility_range_end=108. if small else 121.
	liquid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return water

static func _stream(t:Town,spout:Transform3D,flow:Vector3)->void:
	var jet:=ShaderMaterial.new()
	jet.shader=THREAD
	jet.render_priority=1
	jet.set_shader_parameter("discharge",flow)
	var tube:=CylinderMesh.new()
	tube.height=1.
	tube.radial_segments=16
	tube.rings=84 if flow.y>.8 else 58
	tube.cap_top=false
	tube.cap_bottom=false
	var current:=t.put(tube,spout,jet)
	current.custom_aabb=AABB(Vector3(-.06,-flow.y-.075,-.04),Vector3(.12,flow.y+.13,flow.x+.135))
	current.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	current.visibility_range_end=85.

	# The drops are tiny 3D ellipsoids. One draw call covers those breaking
	# away in flight as well as those thrown up by the impact.
	var bead:=SphereMesh.new()
	bead.radius=.5
	bead.height=1.
	bead.radial_segments=7
	bead.rings=3
	var cloud:=MultiMesh.new()
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.use_custom_data=true
	cloud.mesh=bead
	cloud.instance_count=118 if flow.y>.8 else 73
	var rng:=RandomNumberGenerator.new()
	rng.seed=74322
	for i in cloud.instance_count:
		cloud.set_instance_transform(i,Transform3D.IDENTITY)
		cloud.set_instance_custom_data(i,Color(rng.randf(),float(i)/cloud.instance_count,rng.randf(),rng.randf()))
	cloud.custom_aabb=current.custom_aabb.grow(.381)
	var spray:=MultiMeshInstance3D.new()
	var drops:=ShaderMaterial.new()
	drops.shader=DROPS
	drops.render_priority=2
	drops.set_shader_parameter("discharge",flow)
	spray.transform=spout
	spray.multimesh=cloud
	spray.material_override=drops
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.visibility_range_end=27.
	t.add_child(spray)

static func _dish(hit:Vector2)->ArrayMesh:
	# Concentrate geometry on the centimetre-scale cavity and its cusp.
	# Every ray from the off-centre discharge ends on the circular kerb.
	const RAYS:=80
	const RINGS:=54
	var positions:=PackedVector3Array([Vector3(hit.x,.0,hit.y)])
	var indices:=PackedInt32Array()
	for i in range(1,RINGS+1):
		var ratio:=(exp(4.53*i/RINGS)-1.)/(exp(4.53)-1.)
		for j in RAYS:
			var dir:=Vector2.from_angle(TAU*j/RAYS)
			var b:=hit.dot(dir)
			var edge:=sqrt(b*b+RADIUS*RADIUS-hit.length_squared())-b
			var point:=hit+dir*(ratio*edge)
			var index:=positions.size()
			positions.append(Vector3(point.x,.0,point.y))
			var next:=index+1 if j<RAYS-1 else index-(RAYS-1)
			if i==1:
				indices.append_array(PackedInt32Array([0,index,next]))
			else:
				indices.append_array(PackedInt32Array([index-RAYS,index,next,next,next-RAYS,index-RAYS]))
	var normals:=PackedVector3Array()
	normals.resize(positions.size())
	normals.fill(Vector3.UP)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
