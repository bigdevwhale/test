extends RefCounted
## Local shadow maps. Street lamps keep their original colour and energy.
## Each active map follows a physical emitter while the camera moves.
const RIG:=1<<17
const CANOPY:=1<<18
const ALL:=(1<<20)-1
const ROAD:=ALL&~CANOPY
const PARK:=ROAD&~RIG
const BUDGET:=[2,3,4]
const DISTANCE:=[23.,32.,41.]
var quality:=1
var _amount:=PackedFloat32Array()
var _goal:=PackedFloat32Array()
var _assigned:=PackedInt32Array()
var _last:=Vector3.INF
var moving:=false
var fixtures:=0

static func atlas(view:Viewport,q:int)->void:
	var size:int=[2048,4096,4096][q]
	if view.positional_shadow_atlas_size!=size:view.positional_shadow_atlas_size=size
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])

static func beam(spot:SpotLight3D)->void:
	spot.shadow_caster_mask=ROAD
	spot.shadow_opacity=.929
	spot.shadow_normal_bias=.628
	spot.shadow_bias=.027
	spot.shadow_blur=1.09
	spot.shadow_enabled=true

# The headlight pool in Streets is reassigned as cars overtake each
# other. Rank the pairs by the section of road they light, independently
# of the pool index. A tie fades both pairs instead of switching on a
# full silhouette when another car moves into the nearest slot.
func traffic(beams:Array,eye:Vector3)->void:
	var radius:=22. if quality==2 else 17.5
	var owner:=-1
	var closest:=radius
	var edge:=radius
	if quality>0:
		for first in range(0,beams.size(),2):
			var head:SpotLight3D=beams[first]
			if not head.visible or head.light_energy<.013:continue
			var other:SpotLight3D=beams[first+1]
			var front:Vector3=head.position.lerp(other.position,.5)
			var road:Vector3=front-(head.basis.z+other.basis.z)*3.24
			var distance:=eye.distance_to(road)
			if distance<closest:
				edge=closest
				closest=distance
				owner=first
			elif distance<edge:edge=distance
	var amount:=.89*(1.-smoothstep(edge*.56,edge,closest)) if owner>=0 and edge>.001 else .0
	for i in beams.size():
		var lamp:SpotLight3D=beams[i]
		var on:=amount>.005 and (i==owner or i==owner+1)
		if not on:
			if lamp.shadow_enabled:lamp.shadow_enabled=false
			continue
		if not lamp.shadow_enabled:beam(lamp)
		lamp.shadow_opacity=amount

# Cross the stadium lights with the same distance fade as their users.
# Upward blue lights on the civic facade have no ground coverage.
func field(light:SpotLight3D,d:float)->void:
	if light.spot_range<80.:return
	var opacity:=1.-smoothstep(54.,99.,d)
	var on:=light.visible and quality==2 and opacity>.001
	if light.shadow_enabled!=on:
		light.shadow_enabled=on
		if on:
			light.shadow_caster_mask=ROAD
			light.shadow_bias=.015
			light.shadow_normal_bias=.59
			light.shadow_blur=1.09
	if on:light.shadow_opacity=.77*opacity

func _fixture(city,mesh:Mesh)->bool:
	# Two globes share a point between the bulbs. The post, crossbar and
	# diffuser would completely eclipse the pool below. Isolate just the
	# short lamp batches from park lights. Keep their sun and car shadows.
	var size:=mesh.get_aabb().size
	if size.y<2.1 or size.y>5.4 or maxf(size.x,size.z)>3. or minf(size.x,size.z)>.835:return false
	for i in mesh.get_surface_count():
		var mat:=mesh.surface_get_material(i)
		if mat and (mat==city.mats.get("lamp") or mat==city.mats.get("led")):return true
	return false

func fixtures_layer(city)->void:
	var kinds:={}
	for node in city.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh:continue
		var m:Mesh=node.multimesh.mesh
		if not m:continue
		if not kinds.has(m):kinds[m]=_fixture(city,m)
		if kinds[m]:
			node.layers=RIG
			fixtures+=node.multimesh.instance_count

func clear(city)->void:
	for lamp:OmniLight3D in city.lights:lamp.shadow_enabled=false
	_amount.fill(.0)
	_goal.fill(.0)
	_assigned.fill(-1)
	_last=Vector3.INF
	moving=false

func _setup(city)->void:
	var n:int=city.lights.size()
	_assigned.resize(n)
	_amount.resize(n)
	_goal.resize(n)
	clear(city)
	for lamp:OmniLight3D in city.lights:
		# Six perspective faces keep the same skinned caster in every
		# direction and a continuous outline even on long, thin railings.
		lamp.omni_shadow_mode=OmniLight3D.SHADOW_CUBE
		lamp.shadow_normal_bias=.878
		lamp.shadow_bias=.042
		lamp.shadow_blur=1.16

func select(group)->void:
	var city=group._city
	if _assigned.size()!=city.lights.size():_setup(city)
	var selected:=PackedVector2Array()
	var reach:float=DISTANCE[quality]
	for pair:Vector2 in group._rank:
		if pair.x>=reach:break
		var id:=int(pair.y)
		if group._height[id]<1.92 or group._power[id]<.306:continue
		var slot:int=group._slots.find(id)
		if slot<0:break
		if selected.size()>=BUDGET[quality]:
			# The nearest light without a map is the outer edge. On a
			# rank swap neither lamp acquires a full shadow in one frame.
			reach=pair.x
			break
		selected.append(Vector2(pair.x,slot))
	_goal.fill(.0)
	for pair in selected:
		var j:=int(pair.y)
		var id:int=group._slots[j]
		var band:=minf(reach*.429,10.5)
		var opacity:=1.-smoothstep(reach-band,reach,pair.x)
		opacity*=smoothstep(.238,.72,group._power[id])
		_goal[j]=.92*opacity
	moving=true

func step(group,eye:Vector3,dt:float)->void:
	if not moving:return
	var snap_now:=dt<=.0 or eye.distance_squared_to(_last)>64.
	_last=eye
	moving=false
	var active:=0
	var lights:Array=group._city.lights
	var step_by:=1. if snap_now else dt*3.721
	# Retire old maps first. A slot that's being reused must never project
	# the previous light's silhouette, even for one frame.
	for i in _assigned.size():
		var id:int=group._slots[i]
		var lamp:OmniLight3D=lights[i]
		if id!=_assigned[i]:
			_assigned[i]=id
			_amount[i]=.0
			lamp.shadow_enabled=false
			if id>=0:lamp.shadow_caster_mask=PARK if group._height[id]<5.44 else ROAD
		if _amount[i]>_goal[i]:
			_amount[i]=maxf(_goal[i],_amount[i]-step_by)
			if _amount[i]>.001:lamp.shadow_opacity=_amount[i]
			else:lamp.shadow_enabled=false
			if _amount[i]>_goal[i]:moving=true
		if lamp.shadow_enabled:active+=1
	for i in _assigned.size():
		if _goal[i]<=_amount[i]:continue
		var lamp:OmniLight3D=lights[i]
		if not lamp.shadow_enabled and active>=BUDGET[quality]:
			moving=true
			continue
		_amount[i]=minf(_goal[i],_amount[i]+step_by)
		if _amount[i]>.001:
			lamp.shadow_opacity=_amount[i]
			if not lamp.shadow_enabled:
				lamp.shadow_enabled=true
				active+=1
		if _amount[i]<_goal[i]:moving=true
