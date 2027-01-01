extends RefCounted
## Pick the actual painted vehicle under the player's gaze. A parking space
## and a moving car are exclusive sources for the same driveable body.
const Cars = preload("res://game/vehicles.gd")
const Shape = preload("res://game/leisure/car_contacts.gd")
const Specs = preload("res://game/leisure/vehicle_specs.gd")
const NONE := -2
const TRAFFIC := -1
var source := NONE
var finish := Specs.paint(0)
var group := 0
var damage:Dictionary = {}
var trip_by_stall := {}
var previous
var transfer := false
var requested
var countdown := .0
var last_choice := 37
var palette := {}

func release_request() -> void:
	requested=null
	countdown=.0

func hail(actor) -> void:
	requested=actor
	countdown=13.

func driver_choice(w:Walker,actor) -> Dictionary:
	var street=w.town.streets
	var pose:Transform3D=street.aligned(actor.position,actor.ahead)
	var colour:Color=actor.finish
	colour.a=floorf(colour.a)
	return {"kind":"bus" if actor.group==2 else "traffic","index":TRAFFIC,"group":actor.group,
		"paint":colour,"at":pose,"driver":actor}

func stall_choice(street,index:int) -> Dictionary:
	return {"kind":"stall","index":index,"group":street.stall_model[index],
		"paint":street.stall_paint[index],"at":street.stalls[index]}

func personal(car) -> Dictionary:
	var at:Transform3D=car.body.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	return {"kind":"own","index":source,"group":group,"paint":finish,"at":at}

func _rank(w:Walker,p:Vector2,sight:Vector2,choice:Dictionary) -> float:
	var at:Transform3D=choice.at
	if absf(at.origin.y-w.position.y)>1.78:return INF
	var size:=Cars.measure(choice.group)
	var heading:=Town.v2(at.basis.z).normalized()
	var left:=heading.orthogonal()
	var centre:=Town.v2(at.origin)
	var delta:=p-centre
	var front:=clampf(heading.dot(delta),-size.x,size.x)
	var side:=clampf(left.dot(delta),-size.y,size.y)
	var surface:=centre+heading*front+left*side
	var gap:=p.distance_to(surface)
	var bus:bool=choice.group==2
	if gap>3.32 and not bus:
		# Give approaching cars time to stop. A distant driver only
		# responds to a deliberate look at their windscreen.
		if choice.kind!="traffic" or gap>14.5 or choice.driver.v<.46:return INF
		if heading.dot(delta)<.0 or absf(heading.cross(delta))>5.6:return INF
		if sight.dot(-delta.normalized())<.986 or absf(sight.cross(delta))>1.17:return INF
		if absf(w.pitch)>.38:return INF
	if bus and gap>3.85:return INF
	# Looking at either end of a long vehicle should select that vehicle
	# as readily as looking at its driver's door.
	var lead:=clampf(-delta.dot(sight),.12,6.)
	var ray:=p+sight*lead-centre
	var face:=centre+heading*clampf(ray.dot(heading),-size.x,size.x)+left*clampf(ray.dot(left),-size.y,size.y)
	var aim:=maxf(sight.dot(p.direction_to(face)),sight.dot(p.direction_to(centre)))
	if aim<.53 and gap>1.16 and choice.kind!="own":return INF
	if aim<.12 and gap>.4 and choice.kind=="traffic":return INF
	if choice.kind=="traffic" and choice.driver.v>1. and aim<.67:return INF
	# Don't reach into another building, or through the nearer car. Leave
	# a walking radius at the destination so its own wall is not tested.
	if gap>1.05:
		var step:=p.direction_to(surface)
		var dist:=.37
		while dist<gap-.44:
			var point:=p+step*dist
			if w.town.push(point,w.position.y).distance_squared_to(point)>.0036:return INF
			dist+=.36
	choice.distance=gap
	return gap+(1.-aim)*2.29+(.18 if choice.kind=="traffic" else -.18 if choice.kind=="own" else .0)

func find(w:Walker,car) -> Dictionary:
	var street=w.town.streets
	var p:=Town.v2(w.position)
	var sight:=Shape.forward(w.yaw)
	var best:={}
	var priority:=INF
	if car.parked and p.distance_squared_to(car.parked_at)<42.:
		var mine:=personal(car)
		var cost:=_rank(w,p,sight,mine)
		if cost<priority:
			best=mine
			priority=cost
	var cell:=Vector2i((p/street.GRID).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			for i:int in street.stall_grid.get(cell+Vector2i(x,z),[]):
				if not street.has_stall(i):continue
				if p.distance_squared_to(Town.v2(street.stalls[i].origin))>36.:continue
				var choice:=stall_choice(street,i)
				var cost:=_rank(w,p,sight,choice)
				if cost<priority:
					best=choice
					priority=cost
	for actor in street.fleet:
		if not actor.online:continue
		if p.distance_squared_to(actor.position)>(104. if actor.group==2 else 324.):continue
		var choice:=driver_choice(w,actor)
		var cost:=_rank(w,p,sight,choice)
		if cost<priority:
			best=choice
			priority=cost
	return best

func pending(w:Walker) -> Dictionary:
	var choice:=driver_choice(w,requested)
	choice.request=true
	choice.distance=Town.v2(w.position).distance_to(requested.position)
	return choice

static func sliding(street,key) -> bool:
	# Route speed can be zero while a struck vehicle is still moving
	# sideways. Boarding it now would cut off the skid at the doorway.
	if not "shocks" in street:return false
	var body=street.shocks.get(key)
	return body!=null and (body.velocity.length_squared()>.64 or absf(body.turn_rate)>.42)

func request_step(w:Walker,dt:float) -> Dictionary:
	if not requested:return {}
	countdown-=dt
	var distance:=Town.v2(w.position).distance_to(requested.position)
	if not requested.online or countdown<=.0 or distance>29.:
		release_request()
		return {}
	# Aim for the kerb beside the player if there is braking distance
	# to spare. Never move a stopped vehicle towards a pedestrian.
	var v:float=requested.v
	var lead:float=requested.ahead.dot(Town.v2(w.position)-requested.position)
	var room:=maxf(v*v/9.72,lead-.16) if v>.15 else .0
	w.town.streets.yield_to(requested,room)
	if v>.15 or sliding(w.town.streets,requested):return {}
	var car:=driver_choice(w,requested)
	var close:=_rank(w,Town.v2(w.position),Shape.forward(w.yaw),car)
	if is_finite(close) and car.distance<2.77:return car
	return {}

func put(street,at:Transform3D,travelled:float) -> void:
	if source==NONE:return
	var index:int=street.put_stall(source,at,group,finish)
	if index<0:
		push_error("Cannot return vehicle to parking grid")
		return
	if not damage.is_empty() and "damage" in street:street.damage[index]=damage
	damage={}
	trip_by_stall[index]=travelled
	previous=null
	source=NONE

func detach(w:Walker,road,choice:Dictionary) -> bool:
	# Strip the old occupancy before testing the four wheel contacts.
	# If validation fails restore that exact slot, paint and orientation.
	var street=w.town.streets
	var pose:Transform3D=choice.at
	var physical:bool=choice.kind=="stall"
	var key=choice.index if physical else choice.driver
	if sliding(street,key):return false
	var record:Dictionary={}
	if "damage" in street:record=street.damage.get(key,{})
	if physical:
		if not street.take_stall(choice.index):return false
	elif not choice.driver.online or choice.driver.v>.8:return false
	var centre:=Town.v2(pose.origin)
	road.origin=Vector2.INF
	road.facing=Town.v2(pose.basis.z).normalized()
	road.nearby(w,centre,pose.origin.y)
	if not physical:road.vehicles.erase(choice.driver)
	# A surveyed parking bay can be a few cm inside a kerb, or the paint
	# may meet a neighbour's safety envelope. Adjust only in the same bay.
	for delta:Vector2 in [Vector2.ZERO,Vector2(.09,0),Vector2(-.09,0),Vector2(0,.14),Vector2(0,-.14),
			Vector2(.19,0),Vector2(-.19,0),Vector2(0,.34),Vector2(0,-.34),Vector2(.34,0),Vector2(-.34,0)]:
		var point:Vector2=centre+road.facing*delta.y+Shape.right(road.facing)*delta.x
		if not road.fixed(w,point,road.facing,pose.origin.y,true):continue
		if not road.terrain(w,point,road.facing,pose.origin.y,true):continue
		if not road.dynamic(point,road.facing):continue
		if not physical and not street.take_driver(choice.driver):return false
		damage=record
		road.start=Vector3(point.x,road.elevation,point.y)
		return true
	if physical and street.put_stall(choice.index,pose,choice.group,choice.paint)>=0:
		if not record.is_empty():street.damage[choice.index]=record
	return false
