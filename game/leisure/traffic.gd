extends "res://game/streets.gd"
## The player's footprint changes faster than the staggered decisions made
## by AI drivers. Keep this frame's tighter limit separate from their route.
var clearances:Dictionary={}
var lane_space:Dictionary={}
const Damage=preload("res://game/leisure/vehicle_damage.gd")
const Reaction=preload("res://game/leisure/car_reaction.gd")
const Spacing=preload("res://game/leisure/traffic_spacing.gd")
var shocks:Dictionary={}
var damage:Dictionary={}
var damage_table:=preload("res://game/leisure/vehicle_damage_table.gd").new()
var parking_revision := 0
var reorder := false
var driver_frame := false

func relocate(i:int,at:Transform3D)->void:
	Parking.relocate(self,i,at)
	parking_revision += 1

func put_stall(index:int,at:Transform3D,group:int,paint:Color)->int:
	var result := super.put_stall(index,at,group,paint)
	if result>=0:parking_revision+=1
	return result

func take_stall(index:int)->bool:
	if not super.take_stall(index):return false
	shocks.erase(index)
	damage.erase(index)
	parking_revision+=1
	return true

func take_driver(car:Driver)->bool:
	if not super.take_driver(car):return false
	clearances.erase(car)
	lane_space.erase(car)
	shocks.erase(car)
	damage.erase(car)
	return true

func strike(w:Walker,controller,actor,hit:Dictionary)->void:
	var index:int=hit.stall
	if actor and not actor.online:return
	if not actor and (index<0 or index>=stalls.size() or (index<stall_level.size() and stall_level[index]<0)):return
	var key=actor if actor else index
	if hit.has("other_at"):
		var group:int=actor.group if actor else (stall_model[index] if index<stall_model.size() else 0)
		var incoming:=Damage.opposite(hit,controller.garage.finish)
		var state:Dictionary=damage.get(key,{})
		if Damage.accumulate(state,incoming,group):
			damage[key]=state
			damage_table.upload(models,state,false)
	# A glancing scrape can leave paint without shifting a parked car.
	if hit.closing<.66:return
	var at:Transform3D
	if actor:
		at=Transform3D(Basis(Vector3.UP,atan2(actor.ahead.x,actor.ahead.y)),Vector3(actor.position.x,hit.point.y-.576,actor.position.y))
	else:at=stalls[index]
	var pulse:Reaction=shocks.get(key)
	if not pulse:
		pulse=Reaction.new()
		shocks[key]=pulse
	pulse.strike(w,controller,actor,hit,at)

func settle_lane(pulse:Reaction)->void:
	var car:Driver=pulse.actor
	# Project a backwards roll onto the same segment of the current
	# trip. The lane follower then sees the new bumper position, including
	# when the player is still in front of this car, blocking its restart.
	if not car.trip or car.trip.length<=.0 or car.wait>.0:return
	var distance := (pulse.position-car.position).dot(car.ahead)
	if distance>-.00032:return
	var next_s := fposmod(car.s+distance,car.trip.length)
	var next := car.trip.point(next_s)
	if next.distance_to(pulse.position)>=car.position.distance_to(pulse.position):return
	car.s = next_s
	car.position = next
	car.ahead = car.trip.heading(next_s)
	car.spin = fposmod(car.spin+distance/(TAU*radii[car.group]),1.)
	pulse.anchor = super.aligned(car.position,car.ahead)
	pulse.travel = Vector3(pulse.position.x-next.x,pulse.position.y-next.y,pulse.direction.angle_to(car.ahead))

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
	if reorder:
		reorder = false
		repack(t)
	if shocks.is_empty() and damage.is_empty():return
	var close:=false
	for key in shocks:
		if key is int and has_stall(key):
			if stall_level[key]==4:
				stall_tile[key].set_instance_transform(stall_slot[key],park_pose(key))
			else:close=true
	if not close:
		for key in damage:
			if key is int and has_stall(key) and stall_level[key]<4:
				close=true
				break
	if not close:return
	# Match the shared lot's packing order even on a frame without a LOD
	# change. The cast-shadow outline must follow the body identically.
	var counts:=PackedInt32Array()
	counts.resize(Vehicles.SLOT_COUNT)
	for i in close_up:
		for offset in Vehicles.SLOTS[stall_level[i]]:
			var slot:int=stall_model[i]+offset
			if shocks.has(i):parked[slot].set_instance_transform(counts[slot],park_pose(i))
			if damage.has(i) and offset not in Vehicles.OUTLINES:
				parked[slot].set_instance_custom_data(counts[slot],Damage.draw(stall_paint[i],damage[i]))
			counts[slot]+=1

func yield_to(car:Driver,metres:float)->void:
	if not car.online:return
	var limit:=maxf(.0,minf(metres,clearances.get(car,INF)))
	if not clearances.has(car):lane_space[car]=car.gap
	clearances[car]=limit
	car.gap=minf(car.gap,limit)

func drive(car:Driver)->void:
	if not car.online:return
	super.drive(car)
	if clearances.has(car):
		lane_space[car]=car.gap
		car.gap=minf(car.gap,clearances[car])
	Spacing.anticipate(car,fleet,cycle)

var arriving:=false

func service(hour:float,eye:Vector2,force:=false)->void:
	var previous:=line.s if line and line.online else -1.
	var speed:=line.v if line else .0
	super.service(hour,eye,force)
	if line and line.online and (previous!=line.s or speed!=line.v):
		# The timetable can place the bus at a different stop after a
		# time jump. A previous lane offset belongs to its former route.
		shocks.erase(line)
		Spacing.enter(line)
		arriving=true

func point_beams() -> void:
	super.point_beams()
	if damage.is_empty():return
	# The fleet model's +X points left. Its shared headlamp pair is
	# packed right first, the opposite order to the player's rig.
	for j in mini(beam_targets.size(),beams.size()>>1):
		var car:Driver=beam_targets[j][1]
		if damage.has(car):
			var lamps:Vector4=damage[car].lamps
			beams[j*2].light_energy*=1.-.86*lamps.y
			beams[j*2+1].light_energy*=1.-.86*lamps.x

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
				var v:float=pulse.actor.v
				yield_to(pulse.actor,v*v/(2.*Driver.MAX_BRAKE)+.036 if v>.1 else .0)
			elif pulse.stall>=0 and has_stall(pulse.stall):
				park_pose(pulse.stall)
			if not pulse.stopped:pulse.protect(self)
	# In the driver's seat the full car is already protected by
	# Drive.guard_traffic. A second pedestrian at the old lane point
	# would stop a sideways-moving car on an otherwise empty lane.
	super.move(dt,eye,above_road or driver_frame)
	driver_frame = false
	# The shared model and its original paint stay immutable. Update only
	# this driver's visible instance after wheel, light and plate packing.
	for key in damage:
		if key is Driver and key.online and key.draw_slot>=0 and key.level<4:
			var slot:int=key.group+Vehicles.SLOTS[key.level][0]
			batches[slot].set_instance_custom_data(key.draw_slot,Damage.draw(key.finish,damage[key]))
	# Only the route gap persists between frames. Keeping a smaller
	# player gap would make a moving leader appear stationary until the
	# next driver decision. super.move has already deducted this step.
	for car:Driver in clearances:
		car.gap+=maxf(.0,lane_space[car]-clearances[car])
	lane_space.clear()
	clearances.clear()
	if not shocks.is_empty():
		for key in shocks.keys():
			var pulse:Reaction=shocks[key]
			if pulse.actor and not pulse.actor.online:
				shocks.erase(key)
				continue
			# The renderer can cull a struck car. Finish integrating it
			# even when there was no request for its transform this frame.
			if pulse.actor:
				if not pulse.fresh:aligned(pulse.actor.position,pulse.actor.ahead)
				settle_lane(pulse)
			if pulse.age>=pulse.release and pulse.stopped:shocks.erase(key)
