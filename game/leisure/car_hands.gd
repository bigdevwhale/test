extends Node3D
## First person driver. All angles here are clockwise, in steering wheel
## radians. The wheel hub and column inclination come from the loaded cabin.
const Reader=preload("res://game/moving_mesh.gd")
const HAND=preload("res://game/sh/car_hands.gdshader")
const FILE:="res://data/car_hands.bin"
const RADIUS:=.172
const LOCK:=4.36
const REST:=.079
const START:=.225
const STROKE:=.625
const COMPLETE:=START+2.*STROKE
const MAX_RATE:=4.32

class Arm:
	var model:=MeshInstance3D.new()
	var material:=ShaderMaterial.new()
	var side:=1.
	var anchor:=Vector3.ZERO
	var wrist:=Vector3.ZERO
	var elbow:=Vector3.ZERO
	var angle:=.0
	var open:=.0

var arms:Array[Arm]=[]
var lap:MeshInstance3D
var wrist:=Vector3.ZERO
var lower:=.0
var upper:=.0
var phase:=.0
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
	var effort:=clampf(absf(throttle),.0,1.) if not braking else .0
	var goal:=Vector2(effort,float(braking))
	pedals=pedals.lerp(goal,1.-exp(-dt*21.)) if dt>.0 else goal
	# Brake and accelerator share one foot. The heel starts a small
	# sideways roll before the toe reaches the second pedal.
	var lift:=4.*pedals.y*(1.-pedals.y)
	cloth.set_shader_parameter("support",Vector4(pedals.x,pedals.y,lift,clock))

static func travel(angle:float) -> float:
	# A quick turn at parking speed can spin the rim by 250 degrees in
	# 0.4 seconds. It slides under the palms after the initial firm pull.
	# Near centre the slope is one, so small corrections are fully locked.
	var a:=absf(angle)
	if a<=START:return angle
	var t:=clampf((a-START)/(LOCK-START),.0,1.)
	var ratio:=(LOCK-START)/(2.*STROKE)
	return signf(angle)*(START+(a-START)/(1.+(ratio-1.)*t))

static func stroke(side:float,advance:float) -> Vector2:
	# The descending hand feeds the wheel first, then the rising hand.
	# Quintic interpolation gives continuous position, speed and acceleration
	# when reversing across either end of a handover.
	var start:=START if side*advance>=.0 else START+STROKE
	var t:=clampf((absf(advance)-start)/STROKE,.0,1.)
	var f:=t*t*t*(10.+t*(-15.+6.*t))
	var offset:=advance-signf(advance)*2.*STROKE*f
	var bias:=.026*(1.-smoothstep(.41,.78,absf(offset)))
	return Vector2(offset-side*REST-bias,16.*t*t*(1.-t)*(1.-t))

func turn(angle:float,dt:float) -> void:
	if not loaded:return
	angle=clampf(angle,-LOCK,LOCK)
	var goal:=travel(angle)
	phase=move_toward(phase,goal,MAX_RATE*dt) if dt>.0 else goal
	clock=fposmod(clock+maxf(.0,dt),TAU*10.)
	for arm in arms:
		var reach:=stroke(arm.side,phase)
		arm.angle=reach.x
		arm.open=reach.y
		var grip:=Basis(Vector3.BACK,-arm.angle)*Basis.from_scale(Vector3(arm.side,1.,1.))
		arm.model.transform=Transform3D(grip,grip.x*RADIUS)
		arm.wrist=arm.model.transform*wrist
		# Solve the shoulder/elbow/wrist triangle in the column's frame.
		# The pole lies below the elbow and slightly towards the door.
		var path:=arm.wrist-arm.anchor
		var span:=maxf(.0001,path.length())
		var towards:=path/span
		var along:=(upper*upper-lower*lower+span*span)/(2.*span)
		var away:=sqrt(maxf(.0,upper*upper-along*along))
		var hint:=Vector3(arm.side*.41,-1.,-.12)
		var pole:=(hint-towards*hint.dot(towards)).normalized()
		arm.elbow=arm.anchor+towards*along+pole*away
		var inv:=grip.transposed()
		# Rest frames transported down the forearm avoid twisting the cuffs
		# as the wrist passes the top of a stroke.
		var axis:=inv*(arm.elbow-arm.wrist).normalized()
		var upper_axis:=inv*(arm.anchor-arm.elbow).normalized()
		var forearm:=Basis(Quaternion(Vector3.BACK,axis))
		var bicep:=Basis(Quaternion(axis,upper_axis))*forearm
		arm.material.set_shader_parameter("forearm",forearm)
		arm.material.set_shader_parameter("bicep",bicep)
		arm.material.set_shader_parameter("grip",Vector4(arm.side,arm.angle-angle,arm.open,
			.5+.5*sin(clock*2.7+arm.side*1.6)))



