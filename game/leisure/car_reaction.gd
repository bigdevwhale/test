extends RefCounted
## Physical motion not represented by the one-way lane graph. A driver
## steers back onto the lane as the wheels roll. A parked car stays where
## tyre friction brings it to rest, with the same parking id and paint.
const Shape = preload("res://game/leisure/car_contacts.gd")
var road := Shape.new()
var actor
var stall := -1
var bus := false
var length := 2.13
var width := .88
var position := Vector2.ZERO
var direction := Vector2.UP
var controller:WeakRef
var walker:Walker
var age := .0
var pause := .0
var release := .0
var gain := .0
var velocity := Vector2.ZERO
var turn_rate := .0
var grip := 1.
var blocked_against := Vector2.ZERO
var compression := Vector3.ZERO
var whiplash := Vector3.ZERO
var previous := Vector3.ZERO
var travel := Vector3.ZERO
var spring := Vector3.ZERO
var current := Transform3D.IDENTITY
var anchor := Transform3D.IDENTITY
var original := Transform3D.IDENTITY
var fresh := false
var elapsed := .0
var stopped := false
var applied_at := .0

func awaiting_motion() -> bool:
	# A velocity is only predictive until the next road update. A body
	# which has not integrated since the previous contact is still solid.
	var drive = controller.get_ref()
	return not fresh and elapsed==.0 and drive and drive.ride_time>applied_at

func receive(incoming:Vector2,spin:float)->void:
	var wheel:Vector2 = actor.ahead*actor.v if actor else Vector2.ZERO
	velocity = incoming-wheel
	turn_rate = spin
	blocked_against = Vector2.ZERO
	stopped = false

func strike(w:Walker,drive,other,hit:Dictionary,base:Transform3D)->void:
	if not walker:
		position = Town.v2(base.origin)
		direction = Town.v2(base.basis.z).normalized()
		current = base
		original = base
		anchor = base
	walker = w
	controller = weakref(drive)
	applied_at = drive.ride_time
	actor = other
	stall = hit.stall
	bus = other and other.group==2
	if other:
		length = other.half
		width = Shape.body_width(other)
	elif stall>=0 and stall<w.town.streets.stall_model.size():
		var extent:Vector2 = w.town.streets.stall_footprint(w.town.streets.stall_model[stall])
		width = extent.x
		length = extent.y
	age = .0
	grip = clampf(hit.get("grip",1.),.3,1.)
	previous = spring
	var change:Vector2 = hit.get("other_delta",-hit.delta*.52)
	receive(hit.other_velocity+change,hit.get("other_turn",.0))
	var force := change.normalized() if change.length_squared()>.005 else -Vector2(hit.normal)
	var left := direction.orthogonal()
	var bearing := Vector2(force.dot(left),force.dot(direction))
	var arm := Town.v2(hit.point)-position
	var corner := Vector2(clampf(arm.dot(left)/width,-1.,1.),clampf(arm.dot(direction)/length,-1.,1.))
	gain = clampf(.44*change.length()/6.1+.56*hit.strength,.0,1.)
	pause = .18+.83*gain if other else .0
	release = .91+.73*gain
	# Compression and passenger motion are secondary to the horizontal
	# impulse. They settle without returning the wheels to the old pose.
	var weight := .52 if bus else 1.
	compression = Vector3(corner.y*(.018 if bus else .036),-.018,-corner.x*.051)*weight*gain
	whiplash = Vector3(-bearing.x*.052,-.014,-bearing.y*.061)*weight*gain
	fresh = false

func step(dt:float)->void:
	age+=dt
	elapsed+=dt
	fresh = false

func seat()->Vector3:
	return whiplash*(1.434*sin(16.7*age)*exp(-4.37*age))

func edge(a:Vector2,b:Vector2,p:Vector2,d:Vector2)->bool:
	var m := (a+b)*.5-p
	var e := (b-a)*.5
	var l := absf(e.dot(d))
	var w := absf(e.cross(d))
	if absf(m.dot(d))>length+l or absf(m.cross(d))>width+w:return false
	return absf(m.cross(e))<=length*w+width*l

func touches(v:Vector2,d:Vector2,heading:Vector2,half:float,w:float)->bool:
	var a := absf(heading.dot(d))
	var b := absf(heading.cross(d))
	return absf(v.dot(d))<length+a*half+b*w+.018 and absf(v.cross(d))<width+b*half+a*w+.018 \
		and absf(v.dot(heading))<half+a*length+b*width+.018 and absf(v.cross(heading))<w+b*length+a*width+.018

func can_fit(pos:Vector2,d:Vector2,base:Vector2,axis:Vector2)->bool:
	var border := d.abs()*length+d.orthogonal().abs()*width
	if not Shape.LIMITS.has_point(pos+border) or not Shape.LIMITS.has_point(pos-border):return false
	var drive = controller.get_ref()
	if drive and (drive.active or drive.parked):
		var centre:Vector2 = drive.parked_at if drive.parked else Town.v2(walker.position)
		var delta := pos-centre
		if Shape.overlap(delta,Shape.forward(drive.heading),d,length,width,.003 if actor else .0,drive.road.half_length,drive.road.half_width):return false
	for person in road.people:
		if Shape.solid_distance(Vector2(person.x,person.y)-pos,d,length,width)<person.z*person.z:return false
	# If the driver steps out during the reaction, protect the parked
	# sedan and the person who has stepped onto the road alongside it.
	if not drive or not drive.active:
		if Shape.solid_distance(Town.v2(walker.position)-pos,d,length,width)<.25:return false
	var line = walker.town.streets
	for car in line.fleet:
		if car==actor or not car.online:continue
		var q:Vector2 = car.position
		var heading:Vector2 = car.ahead
		if line.shocks.has(car):
			q = line.shocks[car].position
			heading = line.shocks[car].direction
		if q.distance_squared_to(pos)>196.:continue
		if touches(q-pos,d,heading,car.half,Shape.body_width(car)):return false
	# A second impact can occur while an adjacent parked car is still
	# moving. Its original parking footprint alone no longer covers it.
	for key in line.shocks:
		if key is int and key!=stall:
			var body = line.shocks[key]
			if touches(body.position-pos,d,body.direction,body.length,body.width):return false
	for wall in road.edges:
		var a := Vector2(wall.x,wall.y)
		var b := Vector2(wall.z,wall.w)
		if edge(a,b,pos,d):return false
	for rail in road.rails:
		if anchor.origin.y+.85>=rail[2] and anchor.origin.y<=rail[3] and edge(rail[0],rail[1],pos,d):return false
	for pole in road.lamps:
		if Shape.solid_distance(pole-pos,d,length,width)<.119*.119:return false
	for t in road.trunks:
		if Shape.solid_distance(Vector2(t.x,t.y)-pos,d,length,width)<(t.z+.04)*(t.z+.04):return false
	# Use actual tread height on both sides of the move. A change from
	# asphalt to paving or gravel is not a kerb, including at the pond.
	var level := anchor.origin.y
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var r:float = x*width*.84
			var l:float = z*length*.605
			var was := base+axis*l+axis.orthogonal()*r
			var now := pos+d*l+d.orthogonal()*r
			var y := Shape.ground(walker,now,level)
			if absf(Shape.ground(walker,was,level)-y)>.115:return false
			if walker.town.water_at(now.x,now.y)>y+.022:return false
	return true

func protect(street)->void:
	# Other drivers should react to the displaced corners now, even if
	# their next scheduled decision is several frames away.
	for car in street.fleet:
		if car==actor or not car.online:continue
		var delta:Vector2 = car.position-position
		if delta.length_squared()>1225.:continue
		if delta.dot(car.ahead)>.0:continue
		var free := Shape.approach(delta,direction,car.ahead,car.half,Shape.body_width(car),length,width)
		if is_finite(free):street.yield_to(car,free)

func refresh()->void:
	var street = walker.town.streets
	if road.origin.distance_squared_to(position)<10.24 and road.parking_revision==street.parking_revision:return
	road.refresh(walker,position)
	if stall>=0:
		for i in range(road.edges.size()-1,-1,-1):
			var wall:=road.edges[i]
			if road.parked_index(walker,Vector2(wall.x,wall.y),Vector2(wall.z,wall.w))==stall:
				road.edges.remove_at(i)

func move_body(delta:Vector2,angle:float)->bool:
	var goal := position+delta
	var axis := direction.rotated(-angle)
	if can_fit(goal,axis,position,direction):
		position = goal
		direction = axis
		blocked_against = Vector2.ZERO
		return true
	# Stop at the last free pose. The previous safe position, rather than
	# the lane centre, may be the only available space in a tight row.
	var lo := .0
	var hi := 1.
	for i in 7:
		var part := .5*(lo+hi)
		if can_fit(position+delta*part,direction.rotated(-angle*part),position,direction):lo=part
		else:hi=part
	position += delta*lo
	direction = direction.rotated(-angle*lo)
	blocked_against = delta.normalized()
	if actor:
		actor.v = .0
		actor.acceleration = .0
		actor.brake_hold = .22
	velocity = Vector2.ZERO
	turn_rate = .0
	return false

func integrate(base:Transform3D,dt:float)->void:
	var p := Town.v2(base.origin)
	var axis := Town.v2(base.basis.z).normalized()
	var start := Town.v2(anchor.origin)
	var previous_axis := Town.v2(anchor.basis.z).normalized()
	var drift := p-start if actor else Vector2.ZERO
	var distance := drift.length()
	var bend := axis.angle_to(previous_axis) if actor else .0
	var sweep := distance+dt*(velocity.length()+absf(turn_rate)*length)+absf(bend)*length
	if sweep<.000001:return
	# Refresh around this car. The player might already be on foot or
	# more than a street away by the time the skid comes to rest.
	var drive = controller.get_ref()
	if drive:road.bystanders = drive.road.bystanders
	road.pedestrians(walker,position,base.origin.y)
	road.bystanders = {}
	refresh()
	var steps := maxi(1,maxi(ceili(dt*90.),ceili(sweep/.123)))
	var tick := dt/steps
	var advance := distance/steps
	for i in steps:
		var delta := drift/steps
		var angle := bend/steps
		if velocity!=Vector2.ZERO or turn_rate!=.0:
			# Braked tyres scrub along the road. Roll and yaw decay at
			# different rates on dry pavement and on packed snow.
			var dv := velocity.move_toward(Vector2.ZERO,(6.4*grip+.69*velocity.length())*tick)
			var dw := move_toward(turn_rate,.0,(grip*1.85+1.6*absf(turn_rate))*tick)
			delta += (velocity+dv)*(.5*tick)
			angle += (turn_rate+dw)*(.5*tick)
			velocity = dv
			turn_rate = dw
		elif actor and advance>.0:
			# Use distance travelled, never a timer, for rejoining a lane.
			# A stopped car cannot slide sideways back through the player.
			var offset := position-(start+drift*(float(i)/steps))
			var yaw := direction.angle_to(previous_axis)+bend*(float(i)/steps)
			var wanted := clampf(-offset.dot(axis.orthogonal())*.71,-.43,.43)
			angle += clampf(wanted-yaw,-advance*.54,advance*.54)
			delta -= offset.limit_length(advance*.38)
		if not move_body(delta,angle):break

func pose(base:Transform3D)->Transform3D:
	if fresh and base==anchor:return current
	if not is_instance_valid(walker):return base
	if elapsed>.0:
		integrate(base,elapsed)
		elapsed = .0
	var p := Town.v2(base.origin)
	var axis := Town.v2(base.basis.z).normalized()
	var rest := base
	if stall>=0:
		# Commit only the wheel pose, not the suspension oscillation.
		var street = walker.town.streets
		if street.has_stall(stall) and (position!=p or direction.distance_squared_to(axis)>.00000001):
			rest = street.aligned(position,direction)
			street.relocate(stall,rest)
			road.parking_revision = street.parking_revision
		p = Town.v2(original.origin)
		axis = Town.v2(original.basis.z).normalized()
	elif position.distance_squared_to(p)>.00000001 or direction.distance_squared_to(axis)>.00000001:
		var y := walker.world.ground(position.x,position.y)-walker.world.ground(p.x,p.y)
		rest = Transform3D(Basis(Vector3.UP,direction.angle_to(axis))*base.basis,
			Vector3(position.x,base.origin.y+y,position.y))
	anchor = base if actor else rest
	travel = Vector3(position.x-p.x,position.y-p.y,direction.angle_to(axis))
	var time := age*(.82 if bus else 1.)
	var pulse := exp(-4.63*time)*sin(time*17.84)*1.43
	spring = compression*pulse+previous*exp(-time*17.)
	if age>=release:spring = Vector3.ZERO
	current = rest
	current.basis*=Basis(Vector3.RIGHT,spring.x)*Basis(Vector3.BACK,spring.z)
	current.origin.y+=spring.y
	fresh = true
	stopped = velocity==Vector2.ZERO and turn_rate==.0 and (stall>=0 or travel.length_squared()<.000001)
	return current
