extends RefCounted
## Planar motion at the rear contact patch, in metres and seconds.
## Positive wheel angle, slip and r turn right. Godot measures heading
## about +Y in the opposite direction, so yaw_rate is the negative of r.
const Specs = preload("res://game/leisure/vehicle_specs.gd")
const UPSHIFT := [.0,6.6,12.4,18.7,24.3,INF]
const REVS := [.0,628.,371.,248.,179.,139.]
const LOCK := .558

var spec := Specs.new()
var speed := .0
var steering := .0
var wheel_angle := .0
var yaw_rate := .0
var slip := .0
var skid := .0
var handbrake := .0
var throttle := .0
var braking := false
var pressure := .0
var gear := 0
var rpm := .0
var rev_delay := .0
var shift_time := .0
var ride_time := .0
var texture := "asphalt"
var pitch := .0
var lean := .0
var dive := .0
var heave := .0
var _roll_rate := .0
var _pitch_rate := .0
var _bounce_rate := .0
var _load := .0

func settle() -> void:
	speed = .0
	steering = .0
	wheel_angle = .0
	yaw_rate = .0
	slip = .0
	skid = .0
	handbrake = .0
	throttle = .0
	braking = false
	pressure = .0
	gear = 0
	rpm = .0
	rev_delay = .0
	shift_time = .0
	ride_time = .0
	lean = .0
	dive = .0
	heave = .0
	_roll_rate = .0
	_pitch_rate = .0
	_bounce_rate = .0
	_load = .0

func transmission(dt:float) -> void:
	shift_time = maxf(.0,shift_time-dt)
	var old := gear
	if speed<-.028 or rev_delay>.316:gear=-1
	elif absf(speed)<.068 and throttle<.08:gear=0
	elif speed>=.0:
		if gear<1:gear=1
		if gear<5 and speed>UPSHIFT[gear]:gear+=1
		elif gear>1 and speed<UPSHIFT[gear-1]-.1*gear-1.11:gear-=1
	if old>0 and gear>old:shift_time=.196
	var target := 823.+sin(ride_time*5.31)*8.
	if gear!=0:
		var ratio:float = REVS[gear]*(29.63/spec.top if gear==5 else 1.) if gear>0 else 529.
		target = maxf(target+throttle*(967. if absf(speed)<2.57 else 327.),absf(speed)*ratio+434.*throttle)
	rpm = lerpf(rpm,minf(target,5636.),1.-exp(-dt*14.5))

func power(dt:float,v:Vector2,brake:bool,grip:float) -> void:
	var gas := clampf(-v.y,-1.,1.)
	# S / LT first slow the car to a stop. A single tap must not
	# engage reverse. Unlike the handbrake, pedal travel matters here.
	var opposing := gas*speed<-.00001
	pressure = absf(gas) if opposing else .0
	if gas<-.08 and speed<=.018 and not brake:
		rev_delay+=dt
	else:rev_delay=.0
	var reverse := gas<-.08 and (speed<-.028 or rev_delay>.316)
	# Keep the brake lights on throughout the stop before reversing.
	braking = brake or opposing or (gas<-.08 and not reverse)
	var effort := absf(gas) if gas>.0 or reverse else .0
	if braking:effort=.0
	throttle = lerpf(throttle,effort,1.-exp(-dt*(10.3 if effort>throttle else 18.)))
	# Space locks the rear wheels. On a straight line keep full emergency
	# braking. In a turn the front pair remains free to guide the car.
	handbrake = move_toward(handbrake,float(brake),dt*(10.4 if brake else 6.6))
	if braking:
		var turn := smoothstep(.06,.68,maxf(absf(steering),absf(v.x)))*smoothstep(3.,9.,speed)
		var decel := lerpf(.76+.0026*speed*speed,8.94,pressure)
		if brake:decel=maxf(decel,9.54-4.15*turn)
		speed = move_toward(speed,.0,dt*decel*grip*spec.traction)
	elif effort>.0:
		var direction := -1. if reverse else 1.
		var top := 6.86 if reverse else spec.top
		top *= lerpf(.56,1.,grip)
		if texture=="grass":top=minf(top,9.23+2.6*spec.offroad)
		elif texture=="dirt":top=minf(top,14.74+4.8*spec.offroad)
		var drive := (3.29 if reverse else 5.46*spec.thrust)*grip*throttle
		drive *= 1.-smoothstep(.0,.133,shift_time)*.575
		drive /= 1.+.00168*speed*speed
		var grade := 8.72*sin(pitch)
		var drag := .181+.00162*speed*speed+(1.-grip)*.592
		# A short first/reverse ratio lets us pull away on a traversable
		# slope. Fade the extra wheel torque before reaching walking speed.
		if direction*grade>.18 and absf(speed)<2.35:
			var low := (direction*grade+drag+1.78*grip)*throttle
			drive += maxf(.0,low-drive)*(1.-smoothstep(.71,2.35,absf(speed)))
		var force := direction*drive-grade
		var amount := maxf(.0,direction*speed+dt*(direction*force-drag))
		speed = direction*maxf(.0,minf(amount,maxf(top,absf(speed)-dt*2.662)))
	else:
		var resistance := .579+.00271*speed*speed+1.452*(1.-grip)
		var downhill := -8.266*sin(pitch)*smoothstep(.031,.731,absf(speed))
		var coast := maxf(.0,absf(speed)+dt*(signf(speed)*downhill-resistance))
		speed = signf(speed)*minf(coast,spec.top+.55 if speed>.0 else 7.15)
	transmission(dt)

func steer(dt:float,turn:float,grip:float) -> void:
	var control := clampf(turn,-1.,1.)
	var opposite := control*steering<.0
	var rate := 8.6 if opposite else 6.8 if absf(control)<absf(steering) else 4.77
	if slip*control>.0:rate+=2.2*smoothstep(.8,3.8,absf(slip))
	steering = move_toward(steering,control,dt*rate*spec.rack)
	var u := absf(speed)
	var moving := smoothstep(3.2,7.4,speed)
	var wheelbase := 2.*spec.size.z
	grip *= spec.traction
	var traction := grip*9.84*(1.-.234*pressure)
	var angle := atan(wheelbase*traction/maxf(1.,u*u))
	# High-speed lock includes the extra deflection needed to load the
	# front tyres. Parking still uses the mechanical stop of the rack.
	var want := steering*minf(LOCK,angle+.018*moving)
	wheel_angle = lerpf(wheel_angle,want,1.-exp(-dt*(27. if opposite else 22.7)))
	var limit := traction/maxf(1.,u)
	var arc := clampf(speed*tan(wheel_angle)/wheelbase,-limit,limit)
	var r := -yaw_rate
	var slow := lerpf(r,arc,1.-exp(-dt*23.))
	if moving>.0:
		# Two contact patches. For a wheelbase 2a and yaw inertia m*a*a,
		# the front and rear lateral velocities are slip+2a*r and slip.
		# Both forces are divided by mass, hence rear_accel = 2*rear-u*r.
		var lock := handbrake*moving
		var front_angle := wheel_angle-atan2(slip+wheelbase*r,u)
		var rear_angle := -atan2(slip,u)
		var front_max := 5.44*grip*(1.-.21*pressure)
		var rear_max := 5.89*grip*(1.-.24*pressure)*(1.-.89*lock)
		var front := clampf(74.*grip*front_angle,-front_max,front_max)
		var rear := clampf(96.*grip*rear_angle,-rear_max,rear_max)
		var dynamic := r+(front-rear)*dt*2./wheelbase
		# Stability assistance progressively unwinds the yaw moment on
		# releasing the lever. Steering against a slide restores grip sooner.
		var loose := smoothstep(.083,.32,absf(rear_angle))
		var counter := smoothstep(.02,.5,-rear_angle*steering*2.)
		var recovery := loose*(1.-lock)+counter
		# Keep steering authority while the rear pair starts rolling.
		var aim := arc*(1.-(.19+.54*lock)*loose)
		var assist := .93+9.7*recovery+10.*smoothstep(.28,.50,absf(rear_angle))
		dynamic = lerpf(dynamic,aim,1.-exp(-dt*assist))
		var cap := minf(1.76,limit+.24+1.14*lock+.33*loose)
		r = lerpf(slow,clampf(dynamic,-cap,cap),moving)
		slip += (2.*rear-u*r)*dt
		slip *= exp(-dt*(16.*(1.-moving)+counter*2.1+1.23*loose*(1.-lock)*absf(steering)))
		slip = clampf(slip,-.55*u,.55*u)
		# Scrubbing energy off a slide must never power the next one.
		var loss := maxf(.0,-r*(slip+r*wheelbase*.5))+.32*absf(slip)
		speed = maxf(.0,speed-dt*loss*moving)
		_load = lerpf(r*speed,front+rear,moving)
	else:
		r = slow
		slip = move_toward(slip,.0,dt*12.7)
		_load = r*speed
	yaw_rate = -r
	if absf(speed)<.071:
		yaw_rate=.0
		slip=.0
		_load=.0
	var scrub := smoothstep(.064,.30,absf(slip)/maxf(4.,u))
	var signal_level := maxf(scrub,handbrake*.93)*smoothstep(1.72,7.6,u)
	skid = lerpf(skid,signal_level,1.-exp(-dt*(19. if signal_level>skid else 8.2)))

func suspension(dt:float,accel:float,step_y:float) -> void:
	# Two damped modes for weight transfer, one for vertical tyre travel.
	# Steady grades are not bumps and do not leave a permanent body offset.
	var target_roll := clampf(_load*.00461*spec.roll,-.049,.049)
	var target_pitch := clampf(accel*.00369,-.042,.029)
	_roll_rate += dt*(181.*(target_roll-lean)-18.9*_roll_rate)
	_pitch_rate += dt*(224.*(target_pitch-dive)-21.8*_pitch_rate)
	lean += _roll_rate*dt
	dive += _pitch_rate*dt
	heave -= clampf(step_y,-.044,.044)*.76
	_bounce_rate -= dt*(270.*heave+23.*_bounce_rate)
	heave = clampf(heave+_bounce_rate*dt,-.038,.038)
