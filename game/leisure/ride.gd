extends RefCounted
## Integrate rear tyre motion along the arc. Check both wheels and the
## rider against obstacles before advancing the frame or either crank.
const Bike=preload("res://game/leisure/bicycle.gd")
const UP:=Vector3.UP
const WB:=1.185
const SIDE:=.5925
const RAD:=Bike.RIM+Bike.TYRE
const MAX_SPEED:=11.6
const STEP_HZ:=120.
const MAX_YAW:=1.68
var bicycle:Bike
var heading:=0.
var steering:=0.
var speed:=.0
var lean:=.0
var spin:=.0
var pedals:=.0
var pedaling:=false
var look:=0.
var follow_mouse:=false
var height:=.0
var ground_angle:=.0
var phase:=.0
var blocked:=false
var start:=Transform3D.IDENTITY
var reverse_time:=.0
var wheels:=Vector2.ZERO
var texture:="stone"
var vibration:=.0
var path_climb:=.0
var shift:=.0
var travelled:=.0
var front_spin:=.0
var free_time:=.0
var anticipation:=.0
var sprint:=.0
var push:=.0
var acceleration:=.0
var posture:=.0
var brake_pressure:=.0
var wet:=.0
var residual:=Vector2.ZERO

func make(parent:Node3D)->void:
	if bicycle:return
	bicycle=Bike.new()
	bicycle.name="Touring bicycle"
	parent.add_child(bicycle)
	bicycle.build()
	if "fx" in parent and parent.fx:parent.fx.rang.connect(bicycle.strike)
	bicycle.hide()

static func along(yaw:float)->Vector2:
	return Vector2(-sin(yaw),-cos(yaw))

static func ground(w:Walker,p:Vector2,ref_y:float)->float:
	return w.world.ground(p.x,p.y)+w.town.lift(p.x,p.y,ref_y)

static func clear(w:Walker,p:Vector2,level:float)->bool:
	if w.outing and w.outing.drive.parked and w.outing.drive.occupied(p,.36):return false
	if p.x< -3069.5 or p.x>5269.5 or p.y< -1819.5 or p.y>5119.5:return false
	return w.town.push(w.flora_push(p),level).distance_squared_to(p)<.000022

func check(w:Walker,p:Vector2,dir:Vector2,here:float,first:=false)->bool:
	var edge:=dir*SIDE
	var nose:=p+edge
	var tail:=p-edge
	if not clear(w,nose,here) or not clear(w,tail,here) or not clear(w,p,here):return false
	var f:=ground(w,nose,here)
	var b:=ground(w,tail,here)
	if absf(f-b)>.55 or maxf(absf(f-here),absf(b-here))>.373:return false
	if not first and (absf(f-wheels.x)>.204 or absf(b-wheels.y)>.204):return false
	if w.town.water_at(nose.x,nose.y)>f+.018 or w.town.water_at(tail.x,tail.y)>b+.018:return false
	if w.town.water_at(p.x,p.y)>here+.018:return false
	wheels=Vector2(f,b)
	return true

func begin(w:Walker,parent:Node3D)->bool:
	var p:=Town.v2(w.position)
	var found:=false
	for a:float in [.0,.26,-.26,.59,-.59,.98,-.98,1.43,-1.43,1.78,-1.78]:
		if check(w,p,along(w.yaw+a),w.position.y,true):
			heading=w.yaw+a
			found=true
			break
	if not found:return false
	make(parent)
	look=wrapf(w.yaw-heading,-PI,PI)
	w.pitch=clampf(w.pitch,-.39,-.201)
	w.vel=Vector2.ZERO
	w.zoom=0.
	speed=0.
	steering=0.
	ground_angle=atan2(wheels.x-wheels.y,WB)
	lean=0.
	reverse_time=0.
	pedaling=false
	pedals=1.03
	vibration=.0
	free_time=.0
	anticipation=.0
	sprint=.0
	push=.0
	acceleration=.0
	posture=.0
	brake_pressure=.0
	wet=.0
	residual=Vector2.ZERO
	follow_mouse=false
	start=w.cam.global_transform
	phase=.0
	height=(wheels.x+wheels.y)*.5
	texture=w.town.surface(p.x,p.y,w.position.y)
	shift=.0
	path_climb=.0
	blocked=false
	travelled=0.
	bicycle.show()
	update_pose(w,.0,0.)
	return true

func stop(w:Walker)->void:
	if bicycle:bicycle.hide()
	w.vel=Vector2.ZERO
	w.auto=Vector2.ZERO
	w.zoom=.0
	w.eye=w.cam.global_position.y-1.66
	w.cam.fov=w.fov
	speed=.0
	pedaling=false

func look_by(w:Walker,d:Vector2,independent:bool)->void:
	# A small motion while returning from a sideways glance should never
	# aim the front wheel at the side of the road.
	if independent:
		free_time=.42
		follow_mouse=false
	elif free_time<=.0 and (follow_mouse or absf(look)<.17):
		follow_mouse=true
	look=clampf(look-d.x,-1.934,1.934)
	w.pitch=clampf(w.pitch-d.y,-1.328,1.257)

static func axis(x:float)->float:
	var amount:=maxf(.0,(absf(x)-.15)/.85)
	return signf(x)*amount*(.69+.31*amount)

func input(w:Walker,dt:float,snow:float,night:float)->void:
	var v:=w.auto
	var fast:=false
	var brake:=false
	if w.outing and "host" in w.outing and w.outing.host and "sound" in w.outing.host:
		wet=clampf(w.outing.host.sound.moisture,.0,1.)
	if w.active:
		v.x+=axis(Input.get_joy_axis(0,JOY_AXIS_LEFT_X))
		v.y+=axis(Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		v.y+=maxf(.0,axis(Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)))-maxf(.0,axis(Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)))
		v.x+=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		v.y+=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		brake=Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
		fast=Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_STICK)
		if Input.is_physical_key_pressed(KEY_ALT):
			follow_mouse=false
			free_time=maxf(free_time,dt)
		var gaze:=Vector2(axis(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X)),axis(Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y)))
		if not gaze.is_zero_approx():look_by(w,gaze*dt*2.35,true)
	advance(w,dt,v,fast,brake,clampf(snow,.0,1.))
	update_pose(w,dt,night)

func propel(dt:float,effort:float,down:float,fast:bool,brake:bool,grip:float,rolling:float)->void:
	# S first slows the bike to a full stop. Only then can the rider
	# shuffle it backwards. Space always stops, even on a downhill.
	reverse_time=reverse_time+dt if down>.21 and not brake and speed<=.0 else .0
	var stopping:=brake or (down>.0 and speed>.0) or (effort>.0 and speed<.0)
	var working:=effort>.03 and not stopping
	var a:=1.-exp(-dt*12.7)
	sprint=lerpf(sprint,1. if working and fast else .0,1.-exp(-dt*5.7))
	push=lerpf(push,effort if working else .0,a)
	brake_pressure=lerpf(brake_pressure,1. if stopping else .0,1.-exp(-dt*24.))
	pedaling=false
	if stopping:
		var strength:=7.16 if brake else 4.77*maxf(.28,maxf(down,effort))
		var grade:=7.6*sin(ground_angle)*signf(speed)
		var slowing:=maxf(1.34,strength*grip*(.48+.52*brake_pressure)+grade)
		speed=move_toward(speed,.0,dt*slowing)
	elif down>.0:
		speed=move_toward(speed,-1.23*down if reverse_time>.39 else .0,dt*3.58*grip)
	elif speed<.0:
		speed=move_toward(speed,.0,dt*1.94)
	elif working or speed>.0:
		# A freewheel transmits only forward torque. An easy cadence at
		# speed cannot slow a descent or cut momentum after a sprint.
		var cruise:=(5.57+3.46*sprint)*effort*rolling
		var drag:=.401/rolling+.0134*speed*speed
		var grade:=9.21*sin(ground_angle)
		var resistance:=drag+grade
		var force:=.0
		if working:
			var target:=.401/rolling+.0134*cruise*cruise+1.79*(cruise-speed)
			var stroke:=1.-.078*cos(pedals*2.)*smoothstep(.17,1.5,speed)
			force=clampf(target,.0,.401/rolling+(3.22+sprint)*push*rolling*stroke)
			# Select the climbing gear near walking speed. Reserve enough
			# torque to start from rest on a steep or soft surface.
			if grade>.0:
				force+=grade*(1.-smoothstep(.0,minf(2.1,cruise),speed))*smoothstep(.0,.12,push)
			pedaling=force>.028
		speed=clampf(speed+dt*(force-resistance),.0,MAX_SPEED)

func turn_wheel(dt:float,turn:float,velocity:float,grip:float)->float:
	if absf(turn)>.02:follow_mouse=false
	if not follow_mouse and free_time<=.0:look*=exp(-dt*6.53)
	free_time=maxf(.0,free_time-dt)
	# Dry streets allow a tighter line. Braking spends part of the grip
	# that would otherwise be available for cornering.
	var v:=maxf(.01,absf(velocity))
	var lateral:=8.33*grip*(1.-.39*brake_pressure)
	var radius:=maxf(v/MAX_YAW,v*v/lateral)
	var limit:=minf(.621,atan(WB/radius))
	var target:=turn*limit
	if follow_mouse:
		# The mouse sets a destination heading. Reverse the feedback
		# sign while backing up so the view error still closes.
		var aim:=look*(-2. if velocity<.0 else 2.)
		target=clampf(aim/maxf(1.,v*.56),-limit,limit)
	var rate:=21.4 if steering*target<=.0 or absf(target)<absf(steering) else 13.9
	var before:=steering
	steering=clampf(lerpf(steering,target,1.-exp(-dt*rate)),-limit,limit)
	return clampf(.5*(before+steering),-limit,limit)

func candidate(w:Walker,at:Vector3,q:Vector2,dir:Vector2)->Vector3:
	var p:=Town.v2(at)
	var here:=ground(w,q,at.y)
	if q!=p and w.outing:
		# A pet may deflect a wheel by a few centimetres. Test the
		# adjusted contact patch too, including the two tyre heights.
		var shifted:Vector2=w.outing.host.people.constrain(p,q,here,true)
		if shifted==p:return Vector3.INF
		if shifted!=q:
			q=shifted
			here=ground(w,q,at.y)
	if absf(here-at.y)>.204 or not check(w,q,dir,here):return Vector3.INF
	return Vector3(q.x,here,q.y)

func arc(ds:float,dy:float)->Vector2:
	# The rear hub traces a circular arc. Move the frame centre half a
	# wheelbase ahead of that hub, keeping the rear track aligned with the tyre.
	var chord:=along(heading+dy*.5)*(ds*(1.-dy*dy/24.))
	return chord+(along(heading+dy)-along(heading))*SIDE

func roll(w:Walker,at:Vector3,ds:float,angle:float,held:bool)->Vector3:
	var p:=Town.v2(at)
	var dy:=ds*tan(angle)/WB
	var step:=arc(ds,dy)
	# Retain sub-millimetre displacements far from the map origin.
	var moved:=step+residual
	var q:=p+moved
	if held and absf(ds)<.001:
		# A tiny first step can round back to p. Probe 1 mm before
		# starting the cranks again, without moving the bike.
		var saved:=wheels
		var probe:=candidate(w,at,p+step.normalized()*.001,along(heading+dy))
		wheels=saved
		if not probe.is_finite():
			blocked=true
			return at
	var next:=candidate(w,at,q,along(heading+dy))
	if next.is_finite():
		residual=moved-(q-p) if Town.v2(next)==q else Vector2.ZERO
	else:
		# Settle at the last valid contact. Stopping at the beginning
		# of a rejected step leaves a visible stutter under held input.
		blocked=true
		residual=Vector2.ZERO
		if absf(ds)<.001:return at
		var lo:=.0
		var hi:=1.
		var start_y:=wheels
		var last_y:=wheels
		next=at
		for i in 8:
			var u:=(lo+hi)*.5
			wheels=start_y
			var trial:=candidate(w,at,p+arc(ds*u,dy*u),along(heading+dy*u))
			if trial.is_finite():
				lo=u
				next=trial
				last_y=wheels
			else:hi=u
		wheels=last_y
		ds*=lo
		dy*=lo
	heading+=dy
	if follow_mouse:look-=dy
	if pedaling:pedals=wrapf(pedals-ds/(RAD*(2.09+.62*sprint)),-PI,PI)
	spin=wrapf(spin-ds/RAD,-PI,PI)
	front_spin=wrapf(front_spin-ds/(RAD*cos(angle)),-PI,PI)
	travelled+=absf(ds)
	path_climb+=absf(ds)
	if path_climb>.49:
		path_climb-=.49
		texture=w.town.surface(next.x,next.z,next.y)
	return next

func advance(w:Walker,dt:float,v:Vector2,fast:bool,brake:bool,snow:float)->void:
	if dt<=.0:return
	var at:=w.position
	var down:=clampf(v.y,.0,1.)
	var effort:=clampf(-v.y,.0,1.)
	var turn:=-clampf(v.x,-1.,1.)
	# At top speed even the leading edge sweeps less than 11 cm per
	# step. Keep the same integration for 20, 30, 60 and 120 Hz input.
	var steps:=maxi(1,ceili(dt*STEP_HZ))
	var tick:=dt/steps
	var weather:=1.-.457*snow-.156*wet*(1.-snow)
	var held:=blocked
	blocked=false
	for i in steps:
		var road:=1. if texture in ["stone","asphalt"] else .85 if texture=="dirt" else .68
		var rolling:=road*(1.-.292*snow)
		var grip:=road*weather
		var initial:=speed
		propel(tick,effort,down,fast,brake,grip,rolling)
		var velocity:=.5*(initial+speed)
		var angle:=turn_wheel(tick,turn,velocity,grip)
		var omega:=velocity*tan(angle)/WB
		var ds:=velocity*tick
		if not blocked and absf(ds)>.0000001:
			at=roll(w,at,ds,angle,held)
			held=false
		if blocked:
			pedaling=false
			speed=.0
			omega=.0
			if absf(initial)>1.:acceleration=-minf(7.,absf(initial))
		var response:=1.-exp(-tick*11.7)
		var wanted:=clampf(.61*atan2(omega*speed,9.81),-.37,.37)
		lean=lerpf(lean,wanted,response)
		var lead:=omega*.083*smoothstep(.35,3.8,speed) if not follow_mouse and free_time<=.0 else .0
		anticipation=lerpf(anticipation,lead,response)
		var accel:=clampf((speed-initial)/tick,-7.,4.)
		acceleration=lerpf(acceleration,accel,response)
		var tuck:=.063*sprint*push*smoothstep(.0,1.4,speed)-.005*minf(acceleration,.0)
		posture=lerpf(posture,tuck,response)
		ground_angle=lerpf(ground_angle,atan2(wheels.x-wheels.y,WB),response)
		height=lerpf(height,(wheels.x+wheels.y)*.5,response)
		vibration=lerpf(vibration,(1.-rolling)*.0145,response)
		shift=lerpf(shift,smoothstep(.96,9.73,speed),1.-exp(-tick*3.48))
	heading=wrapf(heading,-PI,PI)
	w.yaw=heading+look+anticipation
	w.vel=(Town.v2(at)-Town.v2(w.position))/dt
	w.position=at
	w.eye=height

func update_pose(w:Walker,dt:float,night:float)->void:
	phase=minf(1.,phase+dt*1.97)
	var pitch:=atan2(wheels.x-wheels.y,WB)
	var basis:=Basis(UP,heading)*Basis(Vector3.RIGHT,pitch)
	var floor_point:=Vector3(w.position.x,(wheels.x+wheels.y)*.5,w.position.z)
	var moving:=smoothstep(.0,1.4,absf(speed))
	var brace:=Vector3(.0,-posture*.71,-posture)
	bicycle.pose(Bike.bar_angle(steering,lean),spin,pedals,night>.413,front_spin,brace,-lean*.34)
	bicycle.transform=bicycle.contact_pose(Transform3D(basis,floor_point),lean)
	bicycle.feedback(dt,brake_pressure,push,travelled)
	# Let the rider absorb part of the bike's lean and the high frequency
	# wheel movement. Keep the road level enough to follow the next turn.
	var shake:=(sin(travelled*8.46)*.51+sin(travelled*4.77)*.42+sin(travelled*12.54)*.27)*vibration
	var sway:=(.007+.009*sprint)*sin(pedals)*push*moving
	var head:=Basis(UP,heading)*Basis(Vector3.RIGHT,ground_angle)*Basis(Vector3.BACK,lean*.53)
	var eye_y:=clampf(height,floor_point.y-.045,floor_point.y+.045)
	var origin:=Vector3(w.position.x,eye_y,w.position.z)+head*(Vector3(sway,1.493+moving*shake,.126)+brace)
	origin.y+=.003*sin(w.breath*1.74)
	var facing:=Basis.from_euler(Vector3(clampf(w.pitch+.76*ground_angle+.0043*acceleration,-1.435,1.38),w.yaw,lean*.21))
	var dest:=Transform3D(facing,origin)
	w.cam.global_transform=start.interpolate_with(dest,smoothstep(0.,1.,phase)) if phase<1. else dest
	w.cam.fov=lerpf(w.cam.fov,w.fov+shift*4.18,1.-exp(-dt*7.))
