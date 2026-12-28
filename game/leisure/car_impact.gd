extends RefCounted
## Planar contact at the bumper, not at the centre of the sedan. The road
## model owns propulsion and steering. This solver owns only the extra
## sideways motion and yaw introduced by a collision.
const Shape = preload("res://game/leisure/car_contacts.gd")
const L := Shape.LENGTH
const W := Shape.WIDTH
const INERTIA := (L*L+W*W)/3.
var lateral := .0
var yaw := .0
var scrape := .0
var serial := 0
var event := {}
var normal := Vector2.ZERO
var lever := Vector2.ZERO
var severity := .0
var closing := .0
var slide := .0
var cooldown := .0
var recent := ""
var braking := {}
var obstacle
var stall := -1
var kind := ""
var a := Vector2.ZERO
var b := Vector2.ZERO

func reset() -> void:
	lateral = .0
	yaw = .0
	scrape = .0
	event = {}
	cooldown = .0
	recent = ""
	braking.clear()
	obstacle = null

func decay(dt:float,grip:float) -> void:
	# Front tyres resume steering while lateral tyre force dissipates the
	# skid. Holding the brake cannot instantly erase a sideways impulse.
	lateral = move_toward(lateral*exp(-dt*(1.9+grip*2.7)),.0,dt*grip*5.2)
	yaw = move_toward(yaw*exp(-dt*(2.3+grip*2.8)),.0,dt*grip*.22)
	cooldown = maxf(.0,cooldown-dt)
	scrape = move_toward(scrape,.0,dt*4.6)

func guard(street,dt:float) -> void:
	# Fold this driver's reaction into the normal signal and crossing
	# checks. Do not write Driver.wait, which opens bus doors.
	if braking.is_empty():return
	for car in braking.keys():
		var left:float = braking[car].x-dt
		if left<=.0 or not car.online:
			braking.erase(car)
			continue
		var gap:float = braking[car].y
		braking[car] = Vector2(left,gap)
		if street.has_method("yield_to"):street.yield_to(car,gap)
		else:car.gap = minf(car.gap,gap)

static func extent(d:Vector2,axis:Vector2) -> float:
	return L*absf(d.dot(axis))+W*absf(d.cross(axis))

func face(d:Vector2,offset:Vector2,along:Vector2,across:Vector2) -> void:
	# Minimum separating axis for car vs segment or car vs car. The
	# overlap of projected contact faces gives the lever arm. A centred
	# flat strike has zero torque, a scrape on a corner turns the car.
	var depth := INF
	for axis:Vector2 in [along.orthogonal().normalized(),d,Shape.right(d),along.normalized()]:
		if axis.length_squared()<.9:continue
		var side := offset.dot(axis)
		var overlap := extent(d,axis)+absf(along.dot(axis))+absf(across.dot(axis))-absf(side)
		if overlap<depth-.00015:
			depth = overlap
			normal = -axis if side>.0 else axis
	var tangent := normal.orthogonal()
	var half := extent(d,tangent)
	var other := absf(along.dot(tangent))+absf(across.dot(tangent))
	var mid := offset.dot(tangent)
	var t := .5*(maxf(-half,mid-other)+minf(half,mid+other))
	var right := Shape.right(d)
	var nose := d.dot(normal)
	var side := right.dot(normal)
	if absf(nose)>.012 and absf(side)>.012:
		lever = -signf(nose)*L*d-signf(side)*W*right
	else:
		lever = -normal*extent(d,normal)+tangent*clampf(t,-half,half)

func record(road:Shape) -> void:
	kind = road.hit_kind
	a = road.hit_a
	b = road.hit_b
	stall = road.hit_stall if kind=="parked" else -1
	obstacle = road.hit_car if kind in ["car","bus"] else null
	road.hit_car = null

func identify(p:Vector2,d:Vector2,velocity:Vector2) -> void:
	var right := Shape.right(d)
	var offset := a-p
	normal = Vector2.ZERO
	if obstacle:
		var axis := b
		face(d,offset,axis*obstacle.half,Shape.right(axis)*(1.273 if kind=="bus" else .924))
	elif kind in ["terrain","water"]:
		normal = d if velocity.dot(d)<.0 else -d
		lever = -normal*L
	elif a!=b:
		var along := (b-a)*.5
		face(d,offset+along,along,Vector2.ZERO)
	else:
		lever = d*clampf(offset.dot(d),-L,L)+right*clampf(offset.dot(right),-W,W)
		normal = (lever-offset).normalized()
	if normal.length_squared()<.9:
		normal = -velocity.normalized() if velocity.length_squared()>.0001 else -d
		lever = -normal*extent(d,normal)

func apply(p:Vector2,d:Vector2,height:float,velocity:Vector2,omega:float,grip:float) -> Vector2:
	var tangent := normal.orthogonal()
	var other := Vector2.ZERO
	var driver := -1
	if obstacle:
		other = obstacle.ahead*obstacle.v
		driver = obstacle.index
	var contact := velocity+lever.orthogonal()*omega-other
	closing = maxf(.0,-contact.dot(normal))
	slide = absf(contact.dot(tangent))
	var scale := 1.
	var spring := .082
	var friction := .26
	match kind:
		"car":
			spring = .147
			friction = .17
		"bus":
			spring = .123
			scale = 1.14
		"parked":
			spring = .117
			friction = .195
		"lamp":
			scale = .86
			spring = .097
			friction = .204
		"tree":
			scale = .91
			spring = .068
			friction = .441
		"fence":
			scale = .85
			spring = .062
			friction = .34
		"terrain","water":
			spring = .0
			friction = 1.
	severity = smoothstep(.19,10.8,closing*scale)
	var rub := smoothstep(.6,9.3,slide)*(1.-.7*severity)
	scrape = maxf(scrape,rub)
	# The contact patch is inelastic at parking speeds. Against another
	# driver include their measured forward velocity, but leave all
	# vehicles on the lane graph used by intersections and pedestrians.
	var rebound := minf(2.23,spring*closing)*smoothstep(1.56,6.43,closing)
	var forward := normal.dot(other)
	if obstacle:
		var brake := minf(.96,closing*(.036 if kind=="bus" else .073)) if closing>.22 else .0
		obstacle.v *= 1.-brake
		if forward>.0:
			rebound += minf(3.21,forward*(.47 if kind=="bus" else .297))*severity
		elif forward<.0:
			# A slower car that was hit from behind will still be rolling.
			# Match its remaining forward speed before letting a gap open.
			rebound += forward*(1.-brake)
		if closing>1.36:
			var limit:float = obstacle.v*obstacle.v/13. if forward<-.4 else .0
			obstacle.gap = minf(obstacle.gap,limit)
			braking[obstacle] = Vector2(.25+.78*severity,limit)
	obstacle = null
	var side := lever.orthogonal().dot(normal)
	var impulse := closing/(1.+side*side/INERTIA)
	var kick := clampf(.558*impulse*side/INERTIA,-1.62,1.62)*smoothstep(.39,3.8,closing)
	var turn := yaw
	yaw = clampf(yaw+kick,-1.87,1.87)
	var along := velocity.dot(tangent)
	var resistance := friction*lerpf(.65,1.,grip)*impulse
	var shear := move_toward(along,.0,minf(resistance,absf(along)*.632))
	var output := normal*maxf(rebound,normal.dot(velocity))+tangent*shear
	# Coalesce contact solver retries and sustained rubbing. A second,
	# harder hit can still interrupt the current impulse.
	var changed:bool = recent!=kind or driver!=event.get("other",-1) or stall!=event.get("stall",-1)
	if (closing>.63 or slide>1.68) and (cooldown<=.0 or changed or severity>float(event.get("strength",.0))+.237):
		serial += 1
		var q := p+lever
		# Moving vehicles supply their forward axis. A parked vehicle
		# supplies the segment that was actually hit (long edge or bumper).
		var door:=absf(d.dot(normal))<.5 and absf(lever.dot(d))<L*.76
		if kind=="car" or kind=="bus":door=door or absf(b.dot(normal))<.5
		elif kind=="parked":door=door or a.distance_squared_to(b)>2.85*2.85
		event = {"serial":serial,"kind":kind,"door":door,"point":Vector3(q.x,height+.576,q.y),"normal":normal,
			"at":Vector2(clampf(lever.dot(Shape.right(d))/W,-1.,1.),clampf(lever.dot(d)/L,-1.,1.)),
			"closing":closing,"slide":slide,"strength":severity,"delta":output-velocity,
			"spin":yaw-turn,"other":driver,"stall":stall,"velocity":velocity,"other_velocity":other}
		recent = kind
		cooldown = .31+.36*severity
	elif recent==kind and closing<.63 and slide>1.68:
		cooldown = maxf(.16,cooldown)
	return output
