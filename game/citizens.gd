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
const CHILDREN := 5
## Phase at which the planted ankle passes under the hips, see folk_gait.py.
const CENTRE := .246
const RUN_CENTRE := .129
const Motion=preload("res://game/residents/motion.gd")
const CloseUp=preload("res://game/residents/portrait_detail.gd")
const Garments=preload("res://game/residents/garment_detail.gd")
var motion:=Motion.new()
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

func wants_umbrella(kind:int,dye:int,forecast:float=-1.)->bool:
	var intensity:=rain if forecast<.0 else forecast
	if intensity<.065 or kind>=variants-CHILDREN:return false
	var preference:=fposmod((kind*16+dye)*.433+.237,1.)
	return preference<.783 and intensity>.065+.799*preference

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
	var shared:={"skin":null,"profiles":CloseUp.profiles(),"fabric":ImageTexture.create_from_image(palette),
		"skins":preload("res://tex/folk_skin.png"),"cloths":preload("res://tex/folk_cloth.png"),
		"span":Vector2(1./(bones*3.),1./rows),"walk_rows":float(walk),"stand_rows":float(stand),"sit_rows":float(sit),"people":float(variants),"dyes":1./dyes}
	if not motion.setup(skin,variants,seasons,walk,stand,sit,heights,shared):
		push_warning("Run tools/motion.py after rebuilding pedestrians.bin. Using ordinary gait.")
	shared.skin=ImageTexture.create_from_image(skin)
	if not motion.enabled:shared.postures=shared.skin
	for shader in [preload("res://game/sh/walker.gdshader"),preload("res://game/sh/walker_hair.gdshader")]:
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		for key in shared:mat.set_shader_parameter(key,shared[key])
		mats.append(mat)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://game/sh/foot_shadow.gdshader")
	for key in ["skin","postures","resident_state","span","walk_rows","stand_rows","sit_rows","posture_rows","people"]:
		shade.set_shader_parameter(key,shared[key])
	var reach:=AABB(Vector3(-.75,-.141,-.95),Vector3(1.5,2.3,1.9))
	var portraits:=CloseUp.new()
	portraits.open(file,variants*seasons)
	var garments:=Garments.new()
	garments.open(variants)
	if garments.stencils:mats[0].set_shader_parameter("shirt_ink",garments.stencils)
	for i in variants*seasons:
		var meshes:Array[ArrayMesh]=[]
		for lod in 3:
			var figure:=read(file,mats,portraits if portraits.applies(i,lod) else null,
				garments if garments.applies(i,lod) else null)
			figure.custom_aabb=reach
			meshes.append(figure)
		for lod in 3:
			add_set(meshes[lod],false,CAPACITY)
		add_set(meshes[1],true,CAPACITY)
		add_set(meshes[2],true,CAPACITY)
		if meshes[0]:
			# Each foot follows its own ankle and toe joints in the shader.
			var patch:=shoe_patch(i)
			for lod in 2:
				var mm:=sets[i*5+lod]
				var copy:ArrayMesh=mm.mesh.duplicate() if lod==1 else mm.mesh
				copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,patch)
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
	if motion.enabled:
		var props:=Motion.Props.new().build()
		for prop in props:
			motion.props[prop]=sets.size()
			add_set(props[prop],false,CAPACITY*2 if prop in ["wheels","rim","pedal","canopy","canopy_low","skate_wheels"] else CAPACITY)
			root.get_child(-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	counts.resize(sets.size())
	for i in sets.size():
		holders.append({})
		owners.append([])
		waiting.append([])

func shoe_patch(person:int)->Array:
	# Two quads, one material. Bake the centre and length of each sole from
	# the stair contacts once when loading the meshes, never during a frame.
	var points:=PackedVector3Array()
	var corners:=PackedVector2Array()
	var fit:=PackedVector2Array()
	var scale:=heights[person%variants]/1.748
	var table:=person*9
	for leg in 2:
		var side:=1. if leg==0 else -1.
		var centre:=Vector3(.095*side,.0,.059)*scale
		var half_length:=.133*scale
		if table+8<motion.ankles.size():
			var shape:=motion.ankles[table+8]
			centre=motion.ankles[table+leg*4+2]+Vector3(.0,-shape.x,shape.y)
			half_length=shape.z
		for uv:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			points.append(centre)
			corners.append(uv)
			fit.append(Vector2(half_length,scale))
	var patch:=[]
	patch.resize(Mesh.ARRAY_MAX)
	patch[Mesh.ARRAY_VERTEX]=points
	patch[Mesh.ARRAY_TEX_UV]=corners
	patch[Mesh.ARRAY_TEX_UV2]=fit
	patch[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3,4,5,6,4,6,7])
	return patch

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

static func read(f:FileAccess,mats:Array[ShaderMaterial],portraits:CloseUp=null,garments:Garments=null) -> ArrayMesh:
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
		if portraits:portraits.refine(a)
		if surface==0 and garments:garments.append(a)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
		mesh.surface_set_material(surface,mats[surface])
	return mesh

func stride(kind:int,run:=.0) -> float:
	if run>.0 and motion.enabled:return lerpf(strides[kind],motion.stride[kind],clampf(run,.0,1.))
	return strides[kind]

static func rest_phase(phase:float)->float:
	# In the resting pose the left shoe is 35 mm ahead, the right behind.
	# Start the next step from that stance, keeping the same support side.
	return CENTRE-.027 if phase<.5 else CENTRE+.527

func leash_point(position:Vector3,yaw:float,kind:int,k:float)->Vector3:
	return motion.leash_point(position,yaw,kind,k)

func reset() -> void:
	motion.begin()
	tick+=1
	counts.fill(0)
	for list in waiting:list.clear()

func draw(p:Vector3,yaw:float,phase:float,kind:int,dye:int,k:float,pace:float,slope:float,level:int,seated:=false,who:=-1,action:Dictionary={}) -> void:
	var id:=kind*16+dye
	var bias:=fposmod(id*.8873+.157,1.)
	var layer:=2 if winter>.16+bias*.65 else 1 if cool>.115+bias*.728 else 0
	layer=mini(layer,seasons-1)
	var j:=(kind+variants*layer)*5
	var m:=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(k,k,k)),p)
	var mode:String=action.get("mode","")
	var sit:=clampf(float(action.get("sit",1. if seated else .0)),.0,1.)
	if seated and sit<.0001:sit=1.
	if mode=="bike" and motion.enabled and motion.active<Motion.ACTIVE:
		m.basis*=Motion.bike_axes(slope,action)
		slope=.0
	elif mode=="skate" and motion.can_skate(kind) and motion.active<Motion.ACTIVE:
		var track:Basis=action.get("board",Basis.IDENTITY)
		m.basis*=track
		slope=.0
	var sitting:=seated or mode=="sit" or sit>.0
	if sitting and motion.enabled:m.origin+=m.basis.z*.36*(1.-sit)
	var data:=Color(fposmod(phase,1.),id+512*layer+(4096 if seated or sit>=.5 else 0),pace,slope)
	# A supplied amount can keep decreasing after the last drops of rain.
	# At range a resident with no requested pose has opted out, e.g. a
	# companion sharing the same cover. Anonymous legacy draws still opt in.
	var cover:=.0
	if not sitting and kind<variants-CHILDREN and mode not in ["run","stretch"] and not Motion.hand_busy(mode) and action.get("run",.0)<=.0:
		if action.has("umbrella"):cover=clampf(float(action.umbrella),.0,1.)
		elif (level!=FAR or who<0 or not action.is_empty()) and wants_umbrella(kind,dye):cover=1.
	if motion.enabled and motion.active<Motion.ACTIVE:
		if mode=="fetch":m.origin+=m.basis*motion.pickup_offset(kind,action)
		if not action.is_empty() or cover>.0:data=motion.draw(self,data,m,kind,dye,layer,who,action,seated,level==NEAR,cover)
	elif cover>.0:
		# PED4 contains a complete alternate arm and a simple two-level
		# umbrella. Keep that pair available even if MOT3 needs rebuilding.
		data.g+=2048.+.991*cover
		add(shelters+mini(level,1),m,data,who)
	add(j+level,m,data,who)
	add(j+(3 if level==NEAR else 4),m,data,who)

func add(j:int,m:Transform3D,data:Color,who:int) -> void:
	if counts[j]==sets[j].instance_count:return
	counts[j]+=1
	var held=holders[j].get(who) if who!=-1 else null
	if held==null or held[1]==tick:
		waiting[j].append([who,m,data])
		return
	held[1]=tick
	put(j,held[0],m,data)

func put(j:int,index:int,m:Transform3D,data:Color) -> void:
	sets[j].set_instance_transform(index,m)
	sets[j].set_instance_custom_data(index,data)

func show() -> void:
	motion.finish()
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
			if entry[0]!=-1:held[entry[0]]=record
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
