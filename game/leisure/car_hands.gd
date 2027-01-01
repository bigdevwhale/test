extends Node3D
## First person driver. All angles here are clockwise, in steering wheel
## radians. The wheel hub and column inclination come from the loaded cabin.
const Reader=preload("res://game/moving_mesh.gd")
const HAND=preload("res://game/sh/car_hands.gdshader")
const FILE:="res://data/car_hands.bin"
const RADIUS:=.172
const LOCK:=4.36
const REST:=.144
const START:=.205
const FIRST:=.724
const STROKE:=.842
const COMPLETE:=FIRST+2.*STROKE
const MAX_RATE:=4.06
const MAX_ACCEL:=48.
const ROLL:=-.353

class Arm:
	var model:=MeshInstance3D.new()
	var material:=ShaderMaterial.new()
	var side:=1.
	var anchor:=Vector3.ZERO
	var wrist:=Vector3.ZERO
	var elbow:=Vector3.ZERO
	var angle:=.0
	var open:=.0
	var roll:=.0
	var release:=.0
	var transfer:=.0
	var rail:=.0
	var shoulder:=Vector3.ZERO

var arms:Array[Arm]=[]
var lap:MeshInstance3D
var wrist:=Vector3.ZERO
var lower:=.0
var upper:=.0
var phase:=.0
var rate:=.0
var effort:=.0
var clock:=.0
var loaded:=false
var cloth:=ShaderMaterial.new()
var pedals:=Vector2.ZERO
var minutes:=-1

func setup(centre:Vector3,tilt:Basis,eye:Vector3) -> void:
	if loaded:return
	var f:=FileAccess.open(FILE,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="HND2":
		push_error("Run python tools/car_hands.py")
		return
	name="Руки водителя"
	transform=Transform3D(tilt,centre)
	wrist=Vector3(f.get_float(),f.get_float(),f.get_float())
	lower=f.get_float()
	upper=f.get_float()
	var shape:=Reader.read(f,null)
	# Trousers are authored against the cabin cushion, independently
	# of the wheel's tilt. They share the cabin's interior-only visibility.
	lap=MeshInstance3D.new()
	lap.name="Одежда водителя и ремень"
	lap.transform=transform.affine_inverse()
	cloth.shader=HAND
	lap.mesh=Reader.read(f,cloth)
	lap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lap)
	assert(f.get_position()==f.get_length())
	for side:float in [-1.,1.]:
		var arm:=Arm.new()
		arm.side=side
		arm.anchor=transform.affine_inverse()*(eye+Vector3(side*.188,-.186,.097))
		arm.material.shader=HAND
		arm.material.set_shader_parameter("wrist",wrist)
		arm.material.set_shader_parameter("lengths",Vector2(lower,upper))
		arm.model.name="Левая" if side<.0 else "Правая"
		arm.model.mesh=shape
		arm.model.material_override=arm.material
		arm.model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Include the bent upper arm. Its rest mesh is a straight sleeve.
		arm.model.custom_aabb=AABB(Vector3(-.6,-.6,-.08),Vector3(1.2,1.2,.86))
		add_child(arm.model)
		arms.append(arm)
	loaded=true
	turn(.0,.0)

func timepiece(hour:float) -> void:
	if not loaded:return
	var value:=floori(fposmod(hour,12.)*60.+.00003)
	if minutes==value:return
	minutes=value
	# Both hands advance with the simulation time. Only the left forearm
	# has a dial, so updating the minute costs a single parameter write.
	arms[0].material.set_shader_parameter("dial",Vector2(
		TAU*float(minutes)/720.,TAU*float(minutes%60)/60.))

func support(throttle:float,braking:bool,dt:float) -> void:
	if not loaded:return
	var gas:=clampf(absf(throttle),.0,1.) if not braking else .0
	var goal:=Vector2(gas,float(braking))
	pedals=pedals.lerp(goal,1.-exp(-dt*21.)) if dt>.0 else goal
	# Brake and accelerator share one foot. The heel starts a small
	# sideways roll before the toe reaches the second pedal.
	var lift:=4.*pedals.y*(1.-pedals.y)
	cloth.set_shader_parameter("support",Vector4(pedals.x,pedals.y,lift,clock))

static func travel(angle:float) -> float:
	# Keep both hands locked to the actual spoke on small corrections.
	# During large movements let the rim feed through the fingers after
	# the first pull. Ease into this reduced rate without a step in speed.
	var a:=absf(angle)
	if a<=.46:return angle
	var slope:=(COMPLETE-.82)/(LOCK-.82)
	var part:=clampf((a-.46)/.72,.0,1.)
	var blend:=.72*part*part*part*(1.-.5*part)+maxf(.0,a-1.18)
	return signf(angle)*(a-(1.-slope)*blend)

static func feed(t:float)->float:
	# Blend cubic and quintic easing, rounding off the ends of the stroke.
	return t*t*(2.58+t*(-.32+t*(-2.1+.84*t)))

static func stroke(side:float,advance:float) -> Vector2:
	# Pull down with the outside hand, exchange the load low on the
	# wheel, then push back up with the opposite hand. Only the hand
	# moving against the wheel releases its thumb.
	var a:=absf(advance)
	var drag:=.0
	var release:=.0
	if side*advance<.0:
		var low:=clampf((a-START)/(FIRST-START),.0,1.)
		var high:=clampf((a-FIRST-STROKE)/STROKE,.0,1.)
		drag=1.045*feed(low)+1.456*feed(high)
		release=low if low<1. else high
	else:
		release=clampf((a-FIRST)/STROKE,.0,1.)
		drag=1.694*feed(release)
	var offset:=advance-signf(advance)*drag
	# Roll off the bottom of the pull before the forearm reaches the knee.
	var down:=side*(offset-.026)-REST
	if down>.25:down=.25+(down-.25)/(1.+3.*(down-.25))
	var spread:=4.*release*(1.-release)
	return Vector2(side*down,spread*spread)

func advance(goal:float,dt:float)->void:
	if dt<=.0:
		phase=goal
		rate=.0
		effort=1.
		return
	var diff:=goal-phase
	# Account for the next time step in the braking distance. Preserve
	# velocity through a quick reversal, even if the wheel has already
	# crossed the hand's old target.
	var step:=MAX_ACCEL*dt
	var stopping:=sqrt(2.*MAX_ACCEL*absf(diff)+.25*step*step)-.5*step
	var want:=signf(diff)*minf(MAX_RATE,minf(stopping,absf(diff)/dt))
	rate=move_toward(rate,want,step)
	phase=clampf(phase+rate*dt,-COMPLETE,COMPLETE)
	var moving:=smoothstep(.007,.327,absf(rate))
	effort=lerpf(effort,moving,1.-exp(-dt*(27. if moving>effort else 13.)))

static func palm_roll(arm:Arm)->float:
	# Show the knuckles high on the rim, then unroll the wrist as the
	# palm descends to keep it aligned with the forearm.
	return ROLL+.34*smoothstep(-.126,.434,arm.side*arm.angle)-.016*arm.open

func turn(angle:float,dt:float) -> void:
	if not loaded:return
	angle=clampf(angle,-LOCK,LOCK)
	advance(travel(angle),dt)
	clock=fposmod(clock+maxf(.0,dt),TAU*10.)
	for arm in arms:
		var reach:=stroke(arm.side,phase)
		arm.angle=reach.x
		arm.open=reach.y*effort
		arm.release=arm.open
		arm.transfer=.0
		arm.rail=.0
		arm.roll=palm_roll(arm)
		var rim:=Basis(Vector3.BACK,-arm.angle)*Basis.from_scale(Vector3(arm.side,1.,1.))
		arm.model.transform=Transform3D(rim*Basis(Vector3.UP,arm.roll),rim.x*RADIUS)
		bend(arm,angle,arm.anchor)

func pull(rail:Vector3,door_axes:Basis,progress:float) -> void:
	if not loaded:return
	var arm:=arms[0]
	var sweep:=1.-smoothstep(.795,.98,progress)
	var mirror:=Basis.from_scale(Vector3(-1.,1.,1.))
	# Rotate the palm around the horizontal rail. Interpolate the two
	# proper rotations first, mirroring the left hand only afterwards.
	var home:=Basis(Vector3.BACK,-arm.angle)
	var origin:=-home.x*RADIUS
	var align:=door_axes.z
	var up:=(door_axes.x*.74+Vector3.UP*.67).normalized()
	var grip:=Basis(align.cross(up),align,up)
	var aim:=transform.affine_inverse()*(rail+Vector3.UP*.012)
	arm.transfer=smoothstep(.778,.863,progress)*(1.-smoothstep(.921,.987,progress))
	arm.rail=sweep
	arm.roll=palm_roll(arm)*(1.-sweep)
	# Withdraw the open hand past the vent and let the palm follow
	# the forearm. A direct interpolation folds the wrist back as the
	# grip changes from the horizontal rail to the upright rim.
	var lift:=4.*sweep*(1.-sweep)
	# Start turning the wrist as the fingers loosen. The hand stays
	# centred on the pull until the door has enough momentum to latch.
	var rotate:=1.-smoothstep(.771,.978,progress)
	var free:=home.slerp(basis.transposed()*grip,rotate)
	var guide:=free.z.lerp(Vector3(-.263,-.428,.865),4.*rotate*(1.-rotate)).normalized()
	var axes:=Basis(Quaternion(free.z,guide))*free*mirror*Basis(Vector3.UP,arm.roll)
	var centre:=origin.lerp(aim,sweep)+Vector3(-.042,.059,.084)*lift
	arm.model.transform=Transform3D(axes,centre)
	arm.open=arm.transfer
	arm.release=arm.transfer
	# Lean forward and towards the door instead of lengthening the arm
	# when the grip is furthest away from the backrest.
	var reach:=arm.model.transform*wrist-arm.anchor
	var shift:=maxf(.0,reach.length()-upper-lower+.012)
	bend(arm,.0,arm.anchor+reach.normalized()*shift)

func bend(arm:Arm,angle:float,shoulder:Vector3) -> void:
	arm.shoulder=shoulder
	var grip:=arm.model.basis
	arm.wrist=arm.model.transform*wrist
	# Solve the shoulder/elbow/wrist triangle in the column's frame.
	# The pole lies below the elbow and slightly towards the door.
	var path:=arm.wrist-shoulder
	var span:=maxf(.0001,path.length())
	var towards:=path/span
	var along:=(upper*upper-lower*lower+span*span)/(2.*span)
	var away:=sqrt(maxf(.0,upper*upper-along*along))
	# Open the elbow on the rising stroke, tuck in at the spoke, then
	# clear the knee as the hand descends past it.
	var high:=-arm.side*arm.angle
	var flare:=.313+.23*smoothstep(-.13,.42,-high)+.242*smoothstep(.15,.69,high)
	flare+=.025*arm.open+.087*arm.transfer-.104*arm.rail
	# Relax the elbows with the driver's breathing and brace on the
	# brake. This moves the sleeve while the grip stays on the rim.
	flare+=(.013*sin(clock*1.6+.24*arm.side)+.036*pedals.y)*(1.-arm.rail)
	var hint:=Vector3(arm.side*flare,-1.,-.12+.11*high)
	var pole:=(hint-towards*hint.dot(towards)).normalized()
	arm.elbow=shoulder+towards*along+pole*away
	var inv:=grip.transposed()
	# Rest frames transported down the forearm avoid twisting the cuffs
	# as the wrist passes the top of a stroke.
	var axis:=inv*(arm.elbow-arm.wrist).normalized()
	var upper_axis:=inv*(shoulder-arm.elbow).normalized()
	# A fraction of the turning motion comes from pronation. Do not
	# wind the entire sleeve (and the watch) around the steering axis.
	var twist:=arm.side*arm.angle*.46*(1.-arm.rail)
	var forearm:=Basis(Quaternion(Vector3.BACK,axis))*Basis(Vector3.BACK,twist)
	var bicep:=Basis(Quaternion(axis,upper_axis))*forearm
	arm.material.set_shader_parameter("forearm",forearm)
	arm.material.set_shader_parameter("bicep",bicep)
	var pressure:=(.47+.13*sin(clock*2.7+arm.side*1.6)+.28*effort+.09*pedals.y)*(1.-arm.open)
	arm.material.set_shader_parameter("grip",Vector4(arm.side,arm.angle-angle,arm.open,pressure))
	arm.material.set_shader_parameter("contact",Vector4(arm.release,arm.rail,arm.transfer,arm.roll))
