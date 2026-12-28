extends RefCounted
## Suspension and tyre response of the struck vehicle. The trip and its
## station numbers stay on the original lane. The offset is measured in
## metres, contributes to contact tests and returns continuously to zero.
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
var push := Vector2.ZERO
var deflect := .0
var compression := Vector3.ZERO
var whiplash := Vector3.ZERO
var initial := Vector3.ZERO
var previous := Vector3.ZERO
var travel := Vector3.ZERO
var spring := Vector3.ZERO
var current := Transform3D.IDENTITY
var anchor := Transform3D.IDENTITY
var fresh := false

func strike(w:Walker,drive,other,hit:Dictionary,base:Transform3D)->void:
	walker = w
	controller = weakref(drive)
	actor = other
	stall = hit.stall
	bus = other and other.group==2
	if other:
		length = other.half
		width = 1.273 if bus else .924
	age = .0
	var forward := Town.v2(base.basis.z).normalized()
	var left := forward.orthogonal()
	if not fresh:
		position = Town.v2(base.origin)
		direction = forward
		current = base
	initial = travel
	previous = spring
	var force:Vector2 = -hit.normal
	var glancing:Vector2 = -hit.delta.slide(force)
	force = (force+glancing.limit_length(1.)*.156).normalized()
	var bearing := Vector2(force.dot(left),force.dot(forward))
	var arm := Town.v2(hit.point)-position
	var corner := Vector2(clampf(arm.dot(left)/width,-1.,1.),clampf(arm.dot(forward)/length,-1.,1.))
	var torque := clampf(arm.orthogonal().dot(force)/1.13,-1.,1.)
	gain = clampf(.44*hit.closing/11.+.56*hit.strength,.0,1.)
	pause = .26+1.09*gain if other else .0
	release = .92+1.29*gain if other else .82+.51*gain
	var weight := .53 if bus else .72 if stall>=0 else 1.
	push = (forward*(bearing.y*(.268 if stall>=0 else .498))+left*(bearing.x*.265))*gain*weight
	deflect = (.077*torque+.011*bearing.y)*gain*weight
	if bus:deflect*=.43
	# Front or rear suspension compresses on the struck end. Side impacts
	# load the near wheels. Heads initially lag behind the moving shell.
	compression = Vector3(corner.y*(.013 if bus else .034),-.018,-corner.x*.049)*weight*gain
	whiplash = Vector3(-bearing.x*.052,-.014,-bearing.y*.061)*weight*gain
	fresh = false

func step(dt:float)->void:
	age+=dt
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
	return absf(v.dot(d))<length+a*half+b*w and absf(v.cross(d))<width+b*half+a*w \
		and absf(v.dot(heading))<half+a*length+b*width and absf(v.cross(heading))<w+b*length+a*width

func can_fit(pos:Vector2,d:Vector2,base:Vector2,axis:Vector2)->bool:
	var drive = controller.get_ref()
	if drive and (drive.active or drive.parked):
		var centre:Vector2 = drive.parked_at if drive.parked else Town.v2(walker.position)
		var delta := pos-centre
		if Shape.overlap(delta,Shape.forward(drive.heading),d,length,width,.022 if actor else .0):return false
		for person in drive.road.people:
			if Shape.solid_distance(Vector2(person.x,person.y)-pos,d,length,width)<person.z*person.z:return false
	# If the driver steps out during the reaction, protect the parked
	# sedan and the person who has stepped onto the road alongside it.
	if not drive or not drive.active:
		if Shape.solid_distance(Town.v2(walker.position)-pos,d,length,width)<.25:return false
	var line = walker.town.streets
	for car in line.fleet:
		if car==actor or not car.online:continue
		var q:Vector2 = car.position
		if q.distance_squared_to(pos)>196.:continue
		var heading:Vector2 = car.ahead
		if line.shocks.has(car):
			q = line.shocks[car].position
			heading = line.shocks[car].direction
		if touches(q-pos,d,heading,car.half,1.273 if car.group==2 else .924):return false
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
	# Keep the four contact patches on their existing surface even at
	# the edge of a road. A parked car may already be on a gravel strip.
	var world := walker.world
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var r:float = x*width*.84
			var l:float = z*length*.605
			var was := base+axis*l+axis.orthogonal()*r
			var now := pos+d*l+d.orthogonal()*r
			if absf(world.ground(was.x,was.y)-world.ground(now.x,now.y))>.115:return false
			if walker.town.water_at(now.x,now.y)>world.ground(now.x,now.y)+.022:return false
			if world.s1 and world.s2 and world.on(was.x,was.y).r>.55 and world.on(now.x,now.y).r<.29:return false
	return true

func pose(base:Transform3D)->Transform3D:
	if fresh and base==anchor:return current
	anchor = base
	fresh = true
	var p := Town.v2(base.origin)
	var axis := Town.v2(base.basis.z).normalized()
	var returning := 1.-smoothstep(.247+.46*gain,release,age)
	if not is_instance_valid(walker) or returning<=.0:
		position=p
		direction=axis
		current=base
		return current
	if road.origin.distance_squared_to(p)>=10.24:
		road.refresh(walker,p)
		if stall>=0:
			for i in range(road.edges.size()-1,-1,-1):
				var wall:=road.edges[i]
				if road.parked_index(walker,Vector2(wall.x,wall.y),Vector2(wall.z,wall.w))==stall:
					road.edges.remove_at(i)
	var speed := .82 if bus else 1.
	var time := age*speed
	var thrust := 1.-exp(-time*12.)*(cos(16.*time)+.75*sin(16.*time))
	var pulse := returning*exp(-4.63*time)*sin(time*17.84)*1.43
	var goal := Vector3(push.x,push.y,deflect)*(returning*thrust)+initial*exp(-time*15.)
	var factor := 1.
	var shift := Vector2(goal.x,goal.y)
	# Tight parking spaces have a variable few centimetres of free travel.
	# Clip smoothly at this edge without halving the entire displacement
	# every time the unconstrained trajectory reaches the next car.
	if not can_fit(p+shift,axis.rotated(-goal.z),p,axis):
		var upper := 1.
		factor = .0
		for i in 6:
			var portion := .5*(factor+upper)
			if can_fit(p+shift*portion,axis.rotated(-goal.z*portion),p,axis):factor=portion
			else:upper=portion
	travel = goal*factor
	position = p+Vector2(travel.x,travel.y)
	direction = axis.rotated(-travel.z)
	spring = compression*pulse+previous*exp(-time*17.)
	var body := Basis(Vector3.UP,travel.z)*base.basis
	body*=Basis(Vector3.RIGHT,spring.x)*Basis(Vector3.BACK,spring.z)
	var y := walker.world.ground(position.x,position.y)-walker.world.ground(p.x,p.y)
	current = Transform3D(body,Vector3(position.x,base.origin.y+clampf(y,-.065,.065)+spring.y,position.y))
	return current
