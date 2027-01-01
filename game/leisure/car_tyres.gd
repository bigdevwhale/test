extends RefCounted
## Unsprung motion for the player's car. The exterior model uses +Z
## forward and +X left. Vector4 corners are FL, FR, RL, RR throughout.
const Contact = preload("res://game/leisure/car_contacts.gd")
const AXLE := Contact.AXLE
const TRACK := .768 # Half track at the hub in tools/road_cars.py
const RADIUS := .309
const FACE := Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD)
var axle := AXLE
var track := TRACK
var radius := RADIUS
var crowd
var road := Transform3D.IDENTITY
var strokes := Vector4.ZERO
var turns := Vector2.ZERO
var phases := Vector4.ZERO
var differential := Vector4.ZERO
var previous := Vector2.INF
var heading := .0
var time := -.1
var parked := false

func configure(size:Vector4) -> void:
	axle=size.z
	track=size.y-.119
	radius=size.w
	previous=Vector2.INF
	time=-.1
	parked=false
	turns=Vector2.ZERO
	phases=Vector4.ZERO
	differential=Vector4.ZERO
	strokes=Vector4.ZERO

func roll(car,point:Vector2) -> void:
	# Ackermann steering. The inside tyre turns further and travels less.
	var tangent := tan(-float(car.wheel_angle))
	var offset := track*tangent/(2.*axle)
	var steer := Vector2(atan2(tangent,1.-offset),atan2(tangent,1.+offset))
	var delta := point-previous
	if delta.length_squared()>16. or car.ride_time<time and not parked:
		differential = Vector4.ZERO
	elif car.ride_time>time and not parked:
		# Project each hub's displacement onto its rolling axis. Only the
		# difference from the axle centre is accumulated. This stays valid
		# as the absolute spin wraps, in reverse and during a sideslip.
		var yaw := angle_difference(heading,car.heading)
		var local := -delta.rotated(heading+.5*yaw)
		var across := local.x+axle*yaw
		var forward := local.y
		var rear := 1.-smoothstep(.10,.82,car.handbrake)
		for i in 2:
			var side := -track*yaw if i==0 else track*yaw
			var angle := .5*(turns[i]+steer[i])
			var path := (forward+side)*cos(angle)+across*sin(angle)
			differential[i] = fposmod(differential[i]+(path-forward)/radius,TAU)
			differential[i+2] = fposmod(differential[i+2]+side*rear/radius,TAU)
	phases = differential+Vector4(car.spin,car.spin,car.rear_spin,car.rear_spin)*TAU
	turns = steer
	previous = point
	heading = car.heading
	time = car.ride_time
	parked = false

func support(car,position:Vector3) -> void:
	# The body is filtered and can pitch, roll, heave and recoil. Build a
	# separate tyre frame from the actual slope at this simulation step.
	var ground = car.road
	var yaw := Basis(Vector3.UP,car.heading)
	var up := yaw*Vector3(-tan(ground.camber),1.,tan(ground.pitch)).normalized()
	var along := yaw*Vector3(.0,sin(ground.pitch),-cos(ground.pitch))
	road = Transform3D(Basis(up.cross(along),up,along),position)
	var heights:Vector4 = ground.hubs
	var twist := .25*(heights.x-heights.y-heights.z+heights.w) if heights.is_finite() else .0
	# A crest under one corner leaves a diagonal residual after fitting
	# the plane. Keep all four wheels supported on a banked transition.
	strokes = Vector4(twist,-twist,-twist,twist)*up.y
	if crowd and crowd.snow_contact.world:
		var field = crowd.snow_contact
		if crowd.level==0:
			# The pedestrian tick normally refreshes the snow cache. It
			# returns early with the crowd switched off.
			field.begin(position,car.snow_cover)
		# Use the same triangle and raised-deck selection as pedestrians.
		# Let the tyres cut into deep snow instead of climbing the windrow.
		for i in 4:
			var p := road*Vector3(track if i%2==0 else -track,.0,axle if i<2 else -axle)
			var floor_y := p.y+strokes[i]/up.y
			var surface:float = field.height(Vector2(p.x,p.z),floor_y)
			strokes[i] += clampf(surface-floor_y,-.035,.035)*up.y

func send(node:MultiMeshInstance3D,at:Transform3D) -> void:
	# Instance uniforms keep the fleet material, including live reflections,
	# shared and leave every traffic and parked MultiMesh unmodified.
	var inverse := (at.basis*FACE).transposed()
	var x := inverse*road.basis.x
	var y := inverse*road.basis.y
	# Subtract in world space first to preserve millimetres near the map edge.
	var p := inverse*(road.origin-at.origin)
	node.set_instance_shader_parameter("tyre_x",Vector4(x.x,x.y,x.z,turns.x))
	node.set_instance_shader_parameter("tyre_y",Vector4(y.x,y.y,y.z,turns.y))
	node.set_instance_shader_parameter("tyre_origin",Vector4(p.x,p.y,p.z,1.))
	node.set_instance_shader_parameter("tyre_stroke",strokes)
	node.set_instance_shader_parameter("tyre_roll",phases)
	node.set_instance_shader_parameter("tyre_track",track)

func update(node:MultiMeshInstance3D,at:Transform3D,car,position:Vector3) -> void:
	roll(car,Vector2(position.x,position.z))
	support(car,position)
	send(node,at)

func park(node:MultiMeshInstance3D,at:Transform3D) -> void:
	if not previous.is_finite():return
	# The walker is already beside the car. Retain the last road sample.
	parked = true
	turns = Vector2.ZERO
	send(node,at)
