extends RefCounted
## Pedestrians with three detail levels. tools/folk.py writes the data.
## Close figures cast the shadow of the middle level, others of the last one.
const CAPACITY := 86
const NEAR := 0
const MIDDLE := 1
const FAR := 2
## Squared distances at which a person changes to the next level.
const MIDDLE_FROM := 81.
const FAR_FROM := 841.
## The last people of the list are children. They never walk alone.
const CHILDREN := 3
## Phase at which the planted ankle passes under the hips, see folk_gait.py.
const CENTRE := .246
var strides:=PackedFloat32Array()
var heights:=PackedFloat32Array()
var variants:=0
var seasons:=1
var sets:Array[MultiMesh]=[]
var counts:=PackedInt32Array()
## Who holds which instance. Motion vectors compare an instance with the same
## number in the last frame, so a person keeps the number while visible.
var holders:Array[Dictionary]=[]
var owners:Array[Array]=[]
var waiting:Array[Array]=[]
var tick:=0
var root:=Node3D.new()
var cool:=.0
var winter:=.0
var rain:=.0
var shelters:=0
var last_climate:=Vector3(-1.,0.,0.)

func weather(climate) -> bool:
	rain=climate.air.y
	winter=maxf(climate.months.w,climate.air.z*.938)
	cool=maxf(1.-climate.months.y,maxf(.85*rain,winter))
	var state:=Vector3(cool,winter,rain)
	if last_climate.distance_squared_to(state)<.000036:return false
	last_climate=state
	return true

static func level_at(distance_squared:float) -> int:
	return NEAR if distance_squared<MIDDLE_FROM else MIDDLE if distance_squared<FAR_FROM else FAR

func build(parent:Node) -> void:
	root.name="Прохожие"
	parent.add_child(root)
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	var signature:=file.get_buffer(4).get_string_from_ascii() if file else ""
	assert(signature=="PED4","Run tools/folk.py")
	var bones:=file.get_32()
	var walk:=file.get_32()
	var stand:=file.get_32()
	var sit:=file.get_32()
	variants=file.get_32()
	seasons=file.get_32()
	strides=file.get_buffer(variants*4).to_float32_array()
	heights=file.get_buffer(variants*4).to_float32_array()
	var rows:=variants*seasons*(walk+stand+sit+4)
	var skin:=Image.create_from_data(bones*3,rows,false,Image.FORMAT_RGBAF,file.get_buffer(bones*3*rows*16))
	var width:=file.get_32()
	var dyes:=file.get_32()
	var palette:=Image.create_from_data(width,dyes,false,Image.FORMAT_RGBA8,file.get_buffer(width*dyes*4))
	var mats:Array[ShaderMaterial]=[]
	var shared:={"skin":ImageTexture.create_from_image(skin),"fabric":ImageTexture.create_from_image(palette),
		"skins":preload("res://tex/folk_skin.png"),"cloths":preload("res://tex/folk_cloth.png"),
		"span":Vector2(1./(bones*3.),1./rows),"walk_rows":float(walk),"stand_rows":float(stand),"sit_rows":float(sit),"people":float(variants),"dyes":1./dyes}
	for shader in [preload("res://game/sh/walker.gdshader"),preload("res://game/sh/walker_hair.gdshader")]:
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		for key in shared:mat.set_shader_parameter(key,shared[key])
		mats.append(mat)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://game/sh/foot_shadow.gdshader")
	var patch:=PlaneMesh.new()
	patch.size=Vector2(1.,1.24)
	var reach:=AABB(Vector3(-.75,-.141,-.95),Vector3(1.5,2.3,1.9))
	for i in variants*seasons:
		var meshes:Array[ArrayMesh]=[]
		for lod in 3:
			var figure:=read(file,mats)
			figure.custom_aabb=reach
			meshes.append(figure)
		for lod in 3:
			add_set(meshes[lod],false,CAPACITY)
		add_set(meshes[1],true,CAPACITY)
		add_set(meshes[2],true,CAPACITY)
		if meshes[0]:
			# The soft contact patch belongs to the visible figure only.
			for lod in 2:
				var mm:=sets[i*5+lod]
				var copy:ArrayMesh=mm.mesh.duplicate() if lod==1 else mm.mesh
				copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,patch.surface_get_arrays(0))
				copy.surface_set_material(copy.get_surface_count()-1,shade)
				copy.custom_aabb=reach
				mm.mesh=copy
	shelters=sets.size()
	for lod in 2:
		var figure:=read(file,mats)
		figure.custom_aabb=AABB(Vector3(-1.1,.5,-.9),Vector3(2.2,2.2,2.1))
		add_set(figure,false,CAPACITY*2)
		root.get_child(root.get_child_count()-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	assert(file.get_position()==file.get_length())
	counts.resize(sets.size())
	for i in sets.size():
		holders.append({})
		owners.append([])
		waiting.append([])

func add_set(mesh:Mesh,shadow:bool,capacity:int) -> void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=capacity
	mm.visible_instance_count=0
	sets.append(mm)
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

static func read(f:FileAccess,mats:Array[ShaderMaterial]) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	var flags:=(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	for surface in f.get_32():
		var n:=f.get_32()
		var count:=f.get_32()
		assert(n>0 and count%3==0)
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(n*8).to_vector2_array()
		a[Mesh.ARRAY_CUSTOM0]=f.get_buffer(n*4)
		a[Mesh.ARRAY_CUSTOM1]=f.get_buffer(n*4)
		a[Mesh.ARRAY_CUSTOM2]=f.get_buffer(n*4)
		a[Mesh.ARRAY_INDEX]=f.get_buffer(count*4).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
		mesh.surface_set_material(surface,mats[surface])
	return mesh

func stride(kind:int) -> float:
	return strides[kind]

func reset() -> void:
	tick+=1
	counts.fill(0)
	for list in waiting:list.clear()

func draw(p:Vector3,yaw:float,phase:float,kind:int,dye:int,k:float,pace:float,slope:float,level:int,seated:=false,who:=-1) -> void:
	var id:=kind*16+dye
	var bias:=fposmod(id*.8873+.157,1.)
	var layer:=2 if winter>.16+bias*.65 else 1 if cool>.115+bias*.728 else 0
	layer=mini(layer,seasons-1)
	var j:=(kind+variants*layer)*5
	var m:=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(k,k,k)),p)
	var data:=Color(phase,id+256*layer+(2048 if seated else 0),pace,slope)
	# Different people reach for an umbrella at different rain intensities.
	var chance:=fposmod(id*.433+.237,1.)
	var threshold:=.08+.612*chance if chance<.772 else .711+.793*(chance-.772)
	if not seated and rain>threshold and counts[shelters+mini(level,1)]<CAPACITY*2:
		var opening:=smoothstep(.0,.094,rain-threshold)
		data.g+=1024.+.991*opening
		add(shelters+mini(level,1),m,data,who)
	add(j+level,m,data,who)
	add(j+(3 if level==NEAR else 4),m,data,who)

func add(j:int,m:Transform3D,data:Color,who:int) -> void:
	if counts[j]==sets[j].instance_count:return
	counts[j]+=1
	var held=holders[j].get(who) if who>=0 else null
	if held==null or held[1]==tick:
		waiting[j].append([who,m,data])
		return
	held[1]=tick
	put(j,held[0],m,data)

func put(j:int,index:int,m:Transform3D,data:Color) -> void:
	sets[j].set_instance_transform(index,m)
	sets[j].set_instance_custom_data(index,data)

func show() -> void:
	for j in counts.size():
		var mm:=sets[j]
		var list:Array=owners[j]
		var count:=counts[j]
		if waiting[j].is_empty() and list.size()==count:continue
		var held:Dictionary=holders[j]
		# Those who left free their numbers, those who came take them.
		var queue:Array=waiting[j]
		for i in list.size():
			if list[i]!=null and list[i][1]!=tick:
				held.erase(list[i][2])
				list[i]=null
		var next:=0
		for entry in queue:
			while next<list.size() and list[next]!=null:next+=1
			if next==list.size():list.append(null)
			var record:=[next,tick,entry[0]]
			list[next]=record
			if entry[0]>=0:held[entry[0]]=record
			put(j,next,entry[1],entry[2])
		# Close the gaps with the last ones.
		while not list.is_empty() and list[-1]==null:list.pop_back()
		var hole:=0
		while list.size()>count:
			while list[hole]!=null:hole+=1
			var last:Array=list.pop_back()
			put(j,hole,mm.get_instance_transform(last[0]),mm.get_instance_custom_data(last[0]))
			last[0]=hole
			list[hole]=last
			while not list.is_empty() and list[-1]==null:list.pop_back()
		if mm.visible_instance_count!=count:mm.visible_instance_count=count
