extends RefCounted
## Planar contact at the bumper, not at the centre of the sedan. The road
## model owns propulsion and steering. This solver owns only the extra
## sideways motion and yaw introduced by a collision.
const Shape = preload("res://game/leisure/car_contacts.gd")
const Pair = preload("res://game/leisure/car_pair.gd")
const Specs = preload("res://game/leisure/vehicle_specs.gd")
var pair := Pair.new()
var paired := false
var vehicle_skid := false
var paint := Color.WHITE
var partner
var other_velocity := Vector2.ZERO
var other_turn := .0
var reacted := false
var half_length := Shape.LENGTH
var half_width := Shape.WIDTH
var inertia := (half_length*half_length+half_width*half_width)/3.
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
	partner = null
	paired = false
	vehicle_skid = false
	stall = -1
	kind = ""
	closing = .0
	severity = .0
	slide = .0

func decay(dt:float,grip:float) -> void:
	# Front tyres resume steering while lateral tyre force dissipates the
	# skid. Holding the brake cannot instantly erase a sideways impulse.
	if vehicle_skid:
		lateral = move_toward(lateral*exp(-dt*.68),.0,dt*grip*8.46)
		yaw = move_toward(yaw*exp(-dt*(1.06+grip*.78)),.0,dt*grip*1.12)
		if lateral==.0 and yaw==.0:vehicle_skid = false
	else:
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

func configure(length:float,width:float,group:=0) -> void:
	pair.mass = Specs.mass_for(group)
	pair.own = Vector2(length,width)
	half_length = length
	half_width = width
	inertia = (length*length+width*width)/3.

func extent(d:Vector2,axis:Vector2) -> float:
	return half_length*absf(d.dot(axis))+half_width*absf(d.cross(axis))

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
		lever = -signf(nose)*half_length*d-signf(side)*half_width*right
	else:
		lever = -normal*extent(d,normal)+tangent*clampf(t,-half,half)

func record(road:Shape) -> void:
	kind = road.hit_kind
	a = road.hit_a
	b = road.hit_b
	stall = road.hit_stall if kind=="parked" else -1
	obstacle = road.hit_car if kind in ["car","bus"] else null
	road.hit_car = null
	paired = obstacle!=null or stall>=0
	partner = null
	if paired:
		pair.other = road.hit_size
		pair.other_mass = Specs.mass_for(road.hit_group)
		paint = road.hit_paint
		partner = road.reactions.get(obstacle if obstacle else stall)

func identify(p:Vector2,d:Vector2,velocity:Vector2) -> void:
	var right := Shape.right(d)
	var offset := a-p
	normal = Vector2.ZERO
	if paired:
		pair.locate(d,offset,b)
		normal = pair.normal
		lever = pair.arm
	elif kind in ["terrain","water"]:
		normal = d if velocity.dot(d)<.0 else -d
		lever = -normal*half_length
	elif a!=b:
		var along := (b-a)*.5
		face(d,offset+along,along,Vector2.ZERO)
	else:
		lever = d*clampf(offset.dot(d),-half_length,half_length)+right*clampf(offset.dot(right),-half_width,half_width)
		normal = (lever-offset).normalized()
	if normal.length_squared()<.9:
		normal = -velocity.normalized() if velocity.length_squared()>.0001 else -d
		lever = -normal*extent(d,normal)

func hard_surface(v:Vector2,grip:float) -> Vector2:
	var restitution := .082
	var friction := .26
	match kind:
		"lamp":
			restitution = .097
			friction = .204
		"tree":
			restitution = .068
			friction = .441
		"fence":
			restitution = .062
			friction = .34
		"terrain","water":
			restitution = .0
			friction = 1.
		"car","bus","parked":
			restitution = .054
			friction = .188
	var rebound := minf(2.23,restitution*closing)*smoothstep(1.56,6.43,closing)
	var radius := lever.orthogonal().dot(normal)
	var impulse := closing/(1.+radius*radius/inertia)
	var kick := clampf(.558*impulse*radius/inertia,-1.62,1.62)*smoothstep(.39,3.8,closing)
	yaw = clampf(yaw+kick,-1.87,1.87)
	var tangent := normal.orthogonal()
	var along := v.dot(tangent)
	var resistance := friction*lerpf(.65,1.,grip)*impulse
	var shear := move_toward(along,.0,minf(resistance,absf(along)*.632))
	return normal*maxf(rebound,normal.dot(v))+tangent*shear

func brake_driver() -> void:
	# Leave room for rolling under braking. A rear impact accelerates
	# the leader first, even when its driver reacts by braking.
	if closing<.64:return
	var gap:float = obstacle.v*obstacle.v/10.72+.036 if obstacle.v>.1 else .0
	obstacle.gap = minf(obstacle.gap,gap)
	braking[obstacle] = Vector2(.24+.67*severity,gap)
	if "brake_hold" in obstacle:
		obstacle.brake_hold = .32
		obstacle.acceleration = minf(obstacle.acceleration,.0)

func apply(p:Vector2,d:Vector2,height:float,velocity:Vector2,omega:float,grip:float) -> Vector2:
	var driver := -1
	var other := Vector2.ZERO
	var turn := .0
	if obstacle:
		other = obstacle.ahead*obstacle.v
		driver = obstacle.index
	var fixed_target := false
	if partner:
		fixed_target = partner.awaiting_motion() or partner.blocked_against.dot(-normal)>.77
		if fixed_target:other = Vector2.ZERO
		else:
			other += partner.velocity
			turn = partner.turn_rate
	var old_yaw := yaw
	var output := velocity
	var lost := .0
	var change := Vector2.ZERO
	var angular := .0
	reacted = false
	if paired:
		pair.solve(velocity,omega,other,turn,grip)
		closing = pair.closing
		slide = pair.sliding
		# A stationary vehicle on the brakes holds against a small nudge.
		# If the far side meets a solid obstacle, it cannot absorb a second
		# impulse in that direction until it has room to move.
		var held := closing<.66 and other.length_squared()<.005 and absf(turn)<.035
		if not held and not fixed_target:
			output = velocity+pair.impulse/pair.mass
			yaw = clampf(yaw+pair.spin,-3.85,3.85)
			lost = pair.loss
			change = -pair.impulse/pair.other_mass
			angular = pair.other_spin
			vehicle_skid = true
			reacted = true
	else:
		var relative := velocity+lever.orthogonal()*omega-other
		closing = maxf(.0,-relative.dot(normal))
		slide = absf(relative.dot(normal.orthogonal()))
	if not reacted:
		output = other+hard_surface(velocity-other,grip)
		lost = .5*pair.mass*maxf(.0,(velocity-other).length_squared()-(output-other).length_squared())
	var scale := 1.
	match kind:
		"bus":scale = 1.14
		"lamp":scale = .86
		"tree":scale = .91
		"fence":scale = .85
	severity = smoothstep(.19,10.8,closing*scale)
	scrape = maxf(scrape,smoothstep(.6,9.3,slide)*(1.-.7*severity))
	other_velocity = other+change
	other_turn = clampf(turn+angular,-3.85,3.85)
	if obstacle:
		# The road graph tracks only forward travel. The motion not
		# represented by that scalar goes to the struck body's skid.
		obstacle.v = maxf(.0,other_velocity.dot(obstacle.ahead))
		brake_driver()
	obstacle = null
	# The solver may revisit the same manifold in several substeps.
	# Keep transferring momentum, but trigger the sound and damage once.
	var changed:bool = recent!=kind or driver!=event.get("other",-1) or stall!=event.get("stall",-1)
	if (closing>.63 or slide>1.68) and (cooldown<=.0 or changed or severity>float(event.get("strength",.0))+.237):
		serial += 1
		var q := p+lever
		var door := absf(d.dot(normal))<.5 and absf(lever.dot(d))<half_length*.76
		if paired:door = door or absf(b.dot(normal))<.5
		event = {"serial":serial,"kind":kind,"door":door,"point":Vector3(q.x,height+.576,q.y),"normal":normal,
			"side_contact":absf(d.dot(normal))<absf(d.cross(normal)),
			"at":Vector2(clampf(lever.dot(Shape.right(d))/half_width,-1.,1.),clampf(lever.dot(d)/half_length,-1.,1.)),
			"closing":closing,"slide":slide,"strength":severity,"delta":output-velocity,
			"spin":yaw-old_yaw,"other":driver,"stall":stall,"velocity":velocity,"other_velocity":other,
			"impulse":(output-velocity)*pair.mass,"mass":pair.mass,"loss":lost}
		if paired:
			var other_at := Vector2(clampf(pair.other_arm.dot(Shape.right(b))/pair.other.y,-1.,1.),
				clampf(pair.other_arm.dot(b)/pair.other.x,-1.,1.))
			event.merge({"other_at":other_at,"other_side":absf(b.dot(normal))<absf(b.cross(normal)),
				"other_delta":change,"other_spin":angular,"other_turn":other_turn,
				"other_mass":pair.other_mass,"other_paint":paint,"grip":grip})
		recent = kind
		cooldown = .31+.36*severity
	elif recent==kind and closing<.63 and slide>1.68:
		cooldown = maxf(.16,cooldown)
	return output
