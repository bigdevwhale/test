extends Node3D
## A small persistent heap and a moving layer. Individual leaves curl and
## tumble. Snow stays cleared after the first pass, even during a conversation.
const Parts = preload("res://game/leisure/props.gd")
const Pose = preload("res://game/residents/keepers_pose.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const LEAF := ["b67a38","916035","cda045","cf6534","c3964a","868344","ac592b"]
const FROST := ["cdd8dd","e2ebef","d6e0e6","c1cdd4","dbe8eb"]
const LOOSE := 65
const TOTAL := 94
var pieces := MultiMesh.new()
var soil:ShaderMaterial
var origins := PackedVector3Array()
var heaps := PackedVector3Array()
var shapes := PackedVector3Array()
var angle := PackedFloat32Array()
var snow := false


func leaf(p:Parts) -> void:
	# Two folded halves and a narrow midrib, all in metres.
	var widths := [.0,.014,.021,.017,.007,.0]
	for i in 6:
		for j in 3:
			var side := float(j-1)
			var y := absf(side)*.006+.0045*sin(1.34*i)
			var x:float = widths[i]*side+.002*sin(1.35*i)
			var normal := Vector3(-side*.256,1.,-.14*cos(1.34*i)).normalized()
			p.append(Vector3(x,y,(i-2.5)*.019),normal,Color.WHITE.darkened(.084*((i+j)%3)),Vector2(.89,.0))
			var k := p.p.size()-1
			if i and j:p.face(k-4,k-3,k,k-1)
	p.tube(-B*.064,B*.019,.0013,Color("d9ae79"),.0,.84,4,.0005)


func build(winter:bool,kind:int) -> void:
	snow = winter
	name = "Снег" if snow else "Листва"
	var p := Parts.new()
	if snow:p.ellipsoid(Vector3.ZERO,Vector3.ONE,Color.WHITE,.0,.91,Basis.IDENTITY,9,6)
	else:leaf(p)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p.p
	a[Mesh.ARRAY_NORMAL] = p.n
	a[Mesh.ARRAY_COLOR] = p.c
	a[Mesh.ARRAY_INDEX] = p.ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .88
	mat.metallic_specular = .164
	mesh.surface_set_material(0,mat)
	pieces.mesh = mesh
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.use_colors = true
	pieces.instance_count = TOTAL
	var node := MultiMeshInstance3D.new()
	node.multimesh = pieces
	node.name = "Снежки" if snow else "Листья"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9452+131*kind
	var palette:Array = FROST if snow else LEAF
	for i in TOTAL:
		var col := Color(palette[rng.randi_range(0,palette.size()-1)])
		pieces.set_instance_color(i,col)
		var pass_id := i%Pose.PASSES
		var seed_value := rng.randf_range(.04,.87)
		var along := rng.randf_range(-.098,.097)
		var loose := Vector3(.37-.752*seed_value,.009,.701+.054*pass_id+along)
		var offset := rng.randf_range(-.13,.13)
		var final := Vector3(-.563+offset,.01+rng.randf()*.048,.755+.067*pass_id+along)
		var size := Vector3.ONE*rng.randf_range(.62,1.228)
		if snow:
			loose = Vector3(-.287+.143*pass_id+along,.036,.531+.522*seed_value)
			final = Vector3(-.363+.143*pass_id+along,.036+rng.randf()*.083,1.265+offset)
			size = Vector3(.061,.031,.072)*rng.randf_range(.46,1.14)
		origins.append(loose)
		heaps.append(final)
		shapes.append(size)
		angle.append(rng.randf_range(.0,TAU))
	if not snow:return
	var field := PlaneMesh.new()
	field.size = Vector2(1.27,1.27)
	field.subdivide_width = 43
	field.subdivide_depth = 43
	soil = ShaderMaterial.new()
	soil.shader = preload("res://game/sh/keeper_snow.gdshader")
	var patch := MeshInstance3D.new()
	patch.name = "Расчищенная дорожка"
	patch.mesh = field
	patch.material_override = soil
	patch.position = B*.945
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)


func move(pose:Pose) -> void:
	transform = Transform3D(pose.surface,U*pose.floor_offset)
	var rest := (pose.elapsed-pose.duration*Pose.PASSES)/pose.pause
	var settled := 1. if pose.cycle>0 else .0
	if soil:
		soil.set_shader_parameter("stroke",pose.progress)
		soil.set_shader_parameter("settled",settled)
	for i in TOTAL:
		pieces.set_instance_transform(i,settle_piece(i,pose.progress,rest,settled))


func settle_piece(i:int,progress:float,rest:float,settled:float) -> Transform3D:
	var begin := origins[i]
	var finish := heaps[i]
	var seed_value := angle[i]
	var id := i%Pose.PASSES
	var catch := (begin.z-.531)/.522 if snow else (.37-begin.x)/.752
	var u := clampf((progress-id-catch)/(1.-catch),.0,1.) if i<LOOSE else 1.
	var q := begin.lerp(finish,u)
	var size := shapes[i]
	var flip := sin(u*PI)
	q.y+=flip*((.031 if snow else .014)+.013*sin(seed_value))
	if i<LOOSE:
		# Some of the pile remains throughout. Fresh leaves blow in from
		# the far edge while the brush is up. Cleared snow never respawns.
		var wind := smoothstep(.29+.018*seed_value,.971,rest)
		if snow:
			var fresh := (1.-.821*settled)*(1.-u)
			size*=lerpf(.28+.72*fresh,1.,u)
			q.y*=lerpf(.551,1.,maxf(u,fresh))
			if wind>.0 and u>.99:size*=1.-.998*wind
		elif wind>.0:
			if wind<.27:
				size*=1.-.998*smoothstep(.0,.27,wind)
			else:
				var fly := smoothstep(.27,1.,wind)
				q = begin+Vector3(.391,.067,.071*sin(seed_value))*(1.-fly)
				q.y+=.054*sin(PI*fly)
				size*=maxf(.002,smoothstep(.27,.58,wind))
				flip+=sin(fly*PI)
	var frame := Basis(U,seed_value+flip*1.41)*Basis(R,.066+flip*.69)
	return Transform3D(frame.scaled_local(size),q)
