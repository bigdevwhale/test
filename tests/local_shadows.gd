extends "res://tests/lamp_mist.gd"
## Registered emitter positions from Town. Traverse the park and the avenue
## faster than a car; watch ownership, shadow continuity and day transitions.
var last_masks:={}
var changes_shadow:=0
var max_diff:=.0
var witness:=""
var peaks:=0

func observe(eye:Vector3,dt:float,light:=1.)->void:
	lamps.step(eye,light,dt)
	var weights:={}
	var n:=0
	for k in city.lights.size():
		var lamp:OmniLight3D=city.lights[k]
		if not lamp.shadow_enabled:continue
		n+=1
		var strength:=lamp.shadow_opacity
		var id:=lamps._slots[k]
		verify(lamp.visible and id>=0 and light>.0,"retired shadow at "+str(eye))
		verify(lamp.position==city.lamp_pos[id],"shadow left at previous post")
		verify(not weights.has(id) and strength>.0 and strength<=.9201,"opacity and ownership")
		if lamps._height[id]<5.44:
			verify(not (lamp.shadow_caster_mask&lamps.shadows.RIG),"park arm blocks both bulbs")
		verify((lamp.shadow_caster_mask&1) and not (lamp.shadow_caster_mask&lamps.shadows.CANOPY),"tree and resident filters")
		weights[id]=strength
	verify(n<=lamps.shadows.BUDGET[lamps.shadows.quality],"too many shadow maps")
	peaks=maxi(n,peaks)
	if dt>.0 and light==1.:
		var union:=last_masks.duplicate()
		union.merge(weights,true)
		for id:int in union:
			if not weights.has(id):changes_shadow+=1
			var diff:=absf(float(weights.get(id,.0))-float(last_masks.get(id,.0)))
			if diff>max_diff:
				max_diff=diff
				witness="id "+str(id)+" at "+str(eye)+" dt "+str(dt)
	last_masks=weights

func moving_lights()->void:
	var headlights:Array[SpotLight3D]=[]
	for i in 12:
		var head:=SpotLight3D.new()
		stage.add_child(head)
		head.light_energy=3.41
		head.visible=i<4
		headlights.append(head)
	lamps.detail(1)
	var prev:=[.0,.0]
	for k in 241:
		var t:=float(k)/240.
		var eye:=Vector3(.0,1.56,0.)
		# The slots exchange at the middle of the approach.
		var ids:=[0,1] if k<118 else [1,0]
		for slot in 2:
			var id:int=ids[slot]
			var z:=lerpf(-24.,26.,t) if id==0 else lerpf(26.,-24.,t)
			for side in 2:
				var head:=headlights[2*slot+side]
				head.position=Vector3((-2. if id else 2.)+.54*(side*2-1),.68,z)
				head.rotation.y=.0 if id else PI
		lamps.shadows.traffic(headlights,eye)
		var count:=0
		for i in headlights.size():
			var head:=headlights[i]
			if head.shadow_enabled:
				count+=1
				verify(head.visible and head.shadow_opacity<=.891 and not (head.shadow_caster_mask&lamps.shadows.CANOPY),"oncoming beam filters")
		verify(count==0 or count==2,"an entire pair, never spare lights")
		for slot in 2:
			var id:int=ids[slot]
			var light:=headlights[slot*2]
			var amount:=light.shadow_opacity if light.shadow_enabled else .0
			verify(absf(amount-prev[id])<.19,"no pop when headlight pairs change slots")
			prev[id]=amount
	lamps.detail(0)
	lamps.shadows.traffic(headlights,headlights[1].position)
	for h in headlights:verify(not h.shadow_enabled,"no extra traffic passes on low quality")
	var cone:=headlights[0]
	cone.spot_range=137.
	lamps.detail(2)
	lamps.shadows.field(cone,36.)
	verify(cone.shadow_enabled,"stadium light")
	lamps.shadows.field(cone,121.)
	verify(not cone.shadow_enabled,"distant stadium")
	preload("res://game/nature/local_shadows.gd").beam(cone)
	verify(cone.shadow_enabled and bool(cone.shadow_caster_mask&lamps.shadows.RIG),"rider lamp can project lamp poles")

func run()->void:
	fixtures(false)
	verify(lamps.shadows.fixtures==pairs,"all batched double lanterns have an isolated rig")
	for level in [0,1,2]:
		lamps.detail(level)
		peaks=0
		for hz:float in [24.,30.,60.,120.]:
			var dt:=1./hz
			for x:float in [1.71,31.]:
				var eye:=Vector3(x,1.3,69.)
				observe(eye,.0)
				for i in roundi(hz*12.):
					eye.z-=32.*dt
					eye.x=x+1.3*sin(i*dt*1.1)
					observe(eye,dt)
				for i in ceili(hz*.65):observe(eye,dt)
				verify(not lamps.shadows.moving,"shadow ramp continues after stopping")
		verify(peaks==lamps.shadows.BUDGET[level],"unreachable quality budget")
		observe(Vector3(29.,1.4,-121.),.0)
		var prev:=last_masks.duplicate()
		verify(prev.size()>0,"local shadow in busy square")
		for j in 121:observe(Vector3(29.,1.4,-121.),1./60.,1.-j/120.)
		verify(last_masks.is_empty(),"shadows out in daylight")
		observe(Vector3(29.,1.4,-121.),.0)
		verify(last_masks==prev,"sunset restores same shadows")
		observe(Vector3(5000.,10.,-3000.),.0)
		verify(last_masks.is_empty(),"teleport beyond lamps")
		last_masks.clear()
	verify(changes_shadow>70,"rank swaps not exercised")
	verify(max_diff<.17,"jump in shadow weight "+str(max_diff)+" "+witness)
	moving_lights()
	print("Street shadow checks ",checks,", failed ",failures,", retirements ",changes_shadow,", maximum step ",max_diff," ",witness)
	stage.free()
	quit(mini(1,failures))
