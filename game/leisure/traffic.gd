extends "res://game/streets.gd"
## The player's footprint changes faster than the staggered decisions made
## by AI drivers. Keep this frame's tighter limit separate from their route.
var clearances:Dictionary={}
const Reaction=preload("res://game/leisure/car_reaction.gd")
const Spacing=preload("res://game/leisure/traffic_spacing.gd")
var shocks:Dictionary={}

func strike(w:Walker,controller,actor,hit:Dictionary)->void:
	if hit.closing<.66:return
	var index:int=hit.stall
	if not actor and (index<0 or index>=stalls.size()):return
	var key=actor if actor else index
	var at:Transform3D
	if actor:
		at=Transform3D(Basis(Vector3.UP,atan2(actor.ahead.x,actor.ahead.y)),Vector3(actor.position.x,hit.point.y-.576,actor.position.y))
	else:at=stalls[index]
	var pulse:Reaction=shocks.get(key)
	if not pulse:
		pulse=Reaction.new()
		shocks[key]=pulse
	pulse.strike(w,controller,actor,hit,at)

func seat_kick(car:Driver)->Vector3:
	return shocks[car].seat() if shocks.has(car) else Vector3.ZERO

func aligned(p:Vector2,d:Vector2)->Transform3D:
	var at:=super.aligned(p,d)
	if not shocks.is_empty():
		for key in shocks:
			if key is Driver and key.position==p and key.ahead==d:return shocks[key].pose(at)
	return at

func park_pose(i:int)->Transform3D:
	return shocks[i].pose(stalls[i]) if shocks.has(i) else stalls[i]

func detail(t:Node,eye:Vector3,reach:float)->void:
	super.detail(t,eye,reach)
	if shocks.is_empty():return
	var close:=false
	for key in shocks:
		if key is int and key<stall_level.size():
			if stall_level[key]==4:
				stall_tile[key].set_instance_transform(stall_slot[key],park_pose(key))
			else:close=true
	if not close:return
	# Match the shared lot's packing order even on a frame without a LOD
	# change. The cast-shadow outline must follow the body identically.
	var counts:=PackedInt32Array()
	counts.resize(Vehicles.SLOT_COUNT)
	for i in close_up:
		for offset in Vehicles.SLOTS[stall_level[i]]:
			var slot:int=stall_model[i]+offset
			if shocks.has(i):parked[slot].set_instance_transform(counts[slot],park_pose(i))
			counts[slot]+=1

func yield_to(car:Driver,metres:float)->void:
	var limit:=maxf(.0,minf(metres,clearances.get(car,INF)))
	clearances[car]=limit
	car.gap=minf(car.gap,limit)

func drive(car:Driver)->void:
	super.drive(car)
	if clearances.has(car):car.gap=minf(car.gap,clearances[car])
	Spacing.anticipate(car,fleet,cycle)

var arriving:=false

func service(hour:float,eye:Vector2,force:=false)->void:
	var previous:=line.s if line and line.online else -1.
	var speed:=line.v if line else .0
	super.service(hour,eye,force)
	if line and line.online and (previous!=line.s or speed!=line.v):
		Spacing.enter(line)
		arriving=true

func move(dt:float,eye:Vector2,above_road:=false)->void:
	# A zebra already in use may have moved a newly scheduled bus another
	# 12.17 m after service(). Sample its final surroundings before showing
	# the first pose. Ordinary driving always obeys the normal brake limit.
	if arriving:
		arriving=false
		if line and line.online:
			drive(line)
			line.v=.0 if line.wait>0. else minf(line.v,line.target)
	if not shocks.is_empty():
		for key in shocks:
			var pulse:Reaction=shocks[key]
			pulse.step(dt)
			if pulse.actor and pulse.actor.online and pulse.age<pulse.pause:
				if pulse.age>.19 or pulse.actor.v<.46:yield_to(pulse.actor,.0)
	super.move(dt,eye,above_road)
	clearances.clear()
	if not shocks.is_empty():
		for key in shocks.keys():
			var pulse:Reaction=shocks[key]
			if pulse.age>=pulse.release or (pulse.actor and not pulse.actor.online):shocks.erase(key)
