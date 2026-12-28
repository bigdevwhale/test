extends MultiMeshInstance3D
## Each visible lantern has a luminous centre, regardless of which 16 lights
## currently illuminate the nearest buildings, clothing and glossy surfaces.
## One extra draw supplies a soft pool on distant roads and pavements.
const LENS=preload("res://game/sh/park_light.gdshader")
const SPILL=preload("res://game/sh/lamp_spill.gdshader")
const CELL:=64.
const REFILL:=23.
const LOCAL:=94.
const REMOTE:=229.
const GOLD:=Color(1.,.786,.541)
var _city
var _source:=PackedVector3Array()
var _tone:=PackedColorArray()
var _power:=PackedFloat32Array()
var _height:=PackedFloat32Array()
var _priority:=PackedFloat32Array()
var _cells:={}
var _spill:=MultiMeshInstance3D.new()
var _ground:=ShaderMaterial.new()
var _around:=PackedInt32Array()
var _last:=Vector3.INF
var _eye:=Vector3.INF
var _rank:Array[Vector2]=[]
var _slots:=PackedInt32Array()
var _gain:=PackedFloat32Array()
var _lit:=-1.
var _radius:=LOCAL
var shadows:=preload("res://game/nature/local_shadows.gd").new()

func detail(q:int)->void:
	shadows.quality=q
	_eye=Vector3.INF

func install(sources:Dictionary)->void:
	_city=get_parent()
	shadows.fixtures_layer(_city)
	_source=_city.lamp_pos
	# Town.lamps appends the uniform lamp rows after individual lights.
	# Their positions already include all local placement adjustments.
	var rows:Array=_city.d.get("lamps",[])
	var first:=_source.size()-rows.size()
	var bulbs:=_source.size()
	for row in rows:
		if not row[3]:bulbs+=1
	var lens:=ShaderMaterial.new()
	lens.shader=LENS
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	quad.material=lens
	multimesh=_group(quad,bulbs)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ignore_occlusion_culling=true
	extra_cull_margin=2.
	_ground.shader=SPILL
	var bounds:=BoxMesh.new()
	bounds.size=Vector3.ONE*2.
	bounds.material=_ground
	_spill.multimesh=_group(bounds,0)
	_spill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spill.ignore_occlusion_culling=true
	add_child(_spill)
	var next:=0
	for i in _source.size():
		var p:=_source[i]
		var strength:float=_city.lamp_weights.get(p,1.)
		var tone:Color=sources.get(p,GOLD)
		var watts:=clampf(strength,.0,1.56)
		var height:=6.7
		var point:=p
		var spot:=1.
		var brightness:=1.
		var reach:=349.
		if i>=first:
			var row:Array=rows[i-first]
			if row[3]:
				point.y+=.263
			else:
				height=3.3
				spot=.0
				reach=269.
				brightness=.691
				var offset:=Basis(Vector3.UP,row[2]).x*.38
				point.y-=.04
				_lens(next,point-offset,tone,spot,brightness,reach)
				next+=1
				point+=offset
		else:
			height=clampf(p.y-_city.world.ground(p.x,p.z),1.2,12.)
			if sources.has(p):
				# Compact park LEDs and forked lanterns have their own tone.
				reach=174. if tone==Color("ffe5bf") else 282.
				spot=.78
				point.y+=.035
				brightness=.833
			elif height>5.7:
				# Taller curved columns on Mira, Tukaya and near the clock.
				point.y+=.183
				brightness=.911
			else:
				# Architectural lights include porch and plaque illuminants
				# without a visible bulb. Do not invent a bright floating dot.
				spot=.0
				reach=163.
				brightness=.364*smoothstep(.35,.894,watts)
		_lens(next,point,tone,spot,brightness*sqrt(watts),reach)
		next+=1
		_tone.append(tone)
		_power.append(watts)
		_height.append(height)
		_priority.append(1.+.47*(1.-smoothstep(.143,.94,watts)))
		var key:=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
		_cells.get_or_add(key,[]).append(i)
	hide()

static func _group(mesh:Mesh,count:int)->MultiMesh:
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_colors=true
	group.use_custom_data=true
	group.mesh=mesh
	group.instance_count=count
	return group

func _lens(id:int,p:Vector3,tone:Color,down:float,strength:float,reach:float)->void:
	multimesh.set_instance_transform(id,Transform3D(Basis.IDENTITY,p))
	multimesh.set_instance_color(id,tone.srgb_to_linear())
	multimesh.set_instance_custom_data(id,Color(down,strength,reach,1.))

func _nearby(eye:Vector3)->void:
	_last=eye
	_around.clear()
	var local:=(LOCAL+REFILL+1.)*(LOCAL+REFILL+1.)
	var far:=(REMOTE+REFILL+1.)*(REMOTE+REFILL+1.)
	var radius:=REMOTE+REFILL+1.
	var indices:=PackedInt32Array()
	for a in range(floori((eye.x-radius)/CELL),floori((eye.x+radius)/CELL)+1):
		for b in range(floori((eye.z-radius)/CELL),floori((eye.z+radius)/CELL)+1):
			for i:int in _cells.get(Vector2i(a,b),[]):
				var d:=eye.distance_squared_to(_source[i])
				if d<local:_around.append(i)
				if d<far and _power[i]>.328:indices.append(i)
	var group:=_spill.multimesh
	if group.instance_count<indices.size():group.instance_count=(indices.size()+31)&~31
	for j in indices.size():
		var i:=indices[j]
		group.set_instance_transform(j,Transform3D(Basis.IDENTITY,_source[i]))
		group.set_instance_color(j,_tone[i].srgb_to_linear())
		group.set_instance_custom_data(j,Color(_height[i],_power[i],_priority[i],1.))
	group.visible_instance_count=indices.size()
	group.custom_aabb=AABB(eye-Vector3.ONE*(radius+17.),Vector3.ONE*(2.*radius+34.))

func _distribute(eye:Vector3)->void:
	if _last.distance_squared_to(eye)>=REFILL*REFILL:_nearby(eye)
	var count:int=_city.lights.size()
	if count!=_slots.size():
		_slots.resize(count)
		_slots.fill(-1)
		_gain.resize(count)
	_rank.clear()
	for i in _around:
		var range_m:=eye.distance_to(_source[i])*_priority[i]
		if range_m<LOCAL:_rank.append(Vector2(range_m,i))
	_rank.sort()
	# The first unserved source defines the edge of the overlap band.
	# At a rank swap both competing lamps have zero realtime weight.
	_radius=maxf(.01,_rank[count].x) if _rank.size()>count else LOCAL
	_ground.set_shader_parameter("local_reach",_radius)
	var assigned:=mini(count,_rank.size())
	var vacant:=PackedInt32Array()
	for slot in count:
		var old:=_slots[slot]
		var keep:=false
		if old>=0:
			for j in assigned:
				if int(_rank[j].y)==old:
					keep=true
					break
		if not keep:
			_slots[slot]=-1
			vacant.append(slot)
	for j in assigned:
		var index:=int(_rank[j].y)
		var slot:=_slots.find(index)
		if slot<0:
			slot=vacant[-1]
			vacant.resize(vacant.size()-1)
			_slots[slot]=index
			var light:OmniLight3D=_city.lights[slot]
			light.position=_source[index]
			light.light_color=_tone[index]
		_gain[slot]=_power[index]*(1.-smoothstep(_radius*.421,_radius,_rank[j].x))
	_eye=eye
	shadows.select(self)

# Kept for tools calling Town.light_near outside the main frame loop.
func update(_p:Vector3,night:float)->void:
	visible=night>.001
	_spill.hide()
	_eye=Vector3.INF
	_slots.fill(-1)
	shadows.clear(_city)

func step(eye:Vector3,night:float,dt:=.0)->void:
	var gain:=night*smoothstep(.0,.072,night)
	if gain<.00001:
		if _lit!=.0 or visible:
			hide()
			for light in _city.lights:light.hide()
			for beam in _city.floodlights:
				beam.hide()
				beam.shadow_enabled=false
			shadows.clear(_city)
			_lit=.0
			_eye=Vector3.INF
		return
	var shifted:=_eye.distance_squared_to(eye)>.0001 or dt<=.0
	if not shifted and is_equal_approx(gain,_lit):
		shadows.step(self,eye,dt)
		return
	show()
	_spill.show()
	if shifted:_distribute(eye)
	for i in _slots.size():
		var light:OmniLight3D=_city.lights[i]
		var energy:=6.5*gain*_gain[i] if _slots[i]>=0 else .0
		light.light_energy=energy
		light.visible=energy>.0005
	shadows.step(self,eye,dt)
	for beam in _city.floodlights:
		var distance:float=beam.position.distance_to(eye)
		var fade:=1.-smoothstep(215.,326.,distance)
		beam.light_energy=24.*gain*fade
		beam.visible=gain*fade>.0001
		shadows.field(beam,distance)
	_lit=gain
