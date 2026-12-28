extends RefCounted
## Low-speed bicycle model with a no-slip turn radius. Both wheels follow
## the ground. Short swept contacts prevent clipping through rails on turns.
const Bike=preload("res://game/leisure/bicycle.gd")
const UP:=Vector3.UP
const WB:=1.185
const SIDE:=.5925
const RAD:=.359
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

func make(parent:Node3D)->void:
	if bicycle:return
	bicycle=Bike.new()
	bicycle.name="Touring bicycle"
	parent.add_child(bicycle)
	bicycle.build()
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
	speed=.0

func look_by(w:Walker,d:Vector2,independent:bool)->void:
	if not independent and not follow_mouse and absf(look)>.3:look=0.
	follow_mouse=not independent
	look=clampf(look-d.x,-1.934,1.934)
	w.pitch=clampf(w.pitch-d.y,-1.328,1.257)

func input(w:Walker,dt:float,snow:float,night:float)->void:
	var v:=w.auto
	var fast:=false
	var brake:=false
	var independent:=false
	if w.active:
		var j:=Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if j.length()>.19:v+=j
		v.x+=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		v.y+=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		brake=Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
		fast=Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_STICK)
		independent=Input.is_physical_key_pressed(KEY_ALT)
		var gaze:=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if gaze.length()>.18:look_by(w,gaze*dt*1.98,true)
	if independent:follow_mouse=false
	elif not follow_mouse:look*=exp(-dt*5.63)
	advance(w,dt,v,fast,brake,clampf(snow,0.,1.))
	update_pose(w,dt,night)

func advance(w:Walker,dt:float,v:Vector2,fast:bool,brake:bool,snow:float)->void:
	var p:=Town.v2(w.position)
	var old:=p
	var at:=w.position.y
	var down:=clampf(v.y,.0,1.)
	var effort:=clampf(-v.y,.0,1.)
	var resistance:=1. if texture in ["stone","asphalt"] else .85 if texture=="dirt" else .68
	resistance*=1.-.292*snow
	reverse_time=reverse_time+dt if down>.21 and not brake and speed<.08 else 0.
	pedaling=effort>.03 and not brake
	if brake:
		speed=move_toward(speed,.0,dt*(6.63-2.37*snow))
	elif down>.0:
		speed=move_toward(speed,-1.23*down if reverse_time>.39 else .0,dt*(4.4-1.3*snow))
	elif pedaling:
		var watts:=(8.62 if fast else 5.29)*resistance*effort
		var goal:=clampf(watts-6.73*sin(ground_angle),minf(watts,1.87),10.25)
		var a:=(3.38 if fast else 2.466)*resistance-.97*maxf(0.,sin(ground_angle))
		speed=move_toward(speed,goal,dt*(a if speed<goal else 1.16))
	elif speed>.001:
		# Coasting. Light rolling resistance, air drag and a signed hill force.
		var a:=(.47+.0202*speed*speed)/resistance+8.8*sin(ground_angle)
		speed=clampf(speed-dt*a,.0,10.43)
	else:speed=move_toward(speed,.0,dt*1.81)
	var turn:=-clampf(v.x,-1.,1.)
	if absf(turn)>.06:
		follow_mouse=false
		look*=exp(-dt*6.23)
	var limit:=lerpf(.621,.164,smoothstep(1.48,7.88,absf(speed)))
	var desire:=turn*limit
	if follow_mouse:desire=clampf(look*2./maxf(1.,absf(speed)*.56),-limit,limit)
	steering=lerpf(steering,desire,1.-exp(-dt*9.67))
	var omega:=clampf(speed*tan(steering)/WB,-1.57,1.57)
	var dx:=speed*dt
	var steps:=maxi(1,ceili(absf(dx)/.11))
	var ds:=dx/steps
	var dy:=omega*dt/steps
	blocked=false
	for i in steps:
		if absf(ds)<.000002:break
		var a:=heading+dy
		var dir:=along(a)
		var q:=p+along(heading+dy*.5)*ds
		var here:=ground(w,q,at)
		# A pet at the edge of the lane can deflect a wheel by a few
		# centimetres. Verify the adjusted contact patch as well.
		if w.outing:
			var shifted:Vector2=w.outing.host.people.constrain(p,q,here,true)
			if shifted!=q:
				q=shifted
				here=ground(w,q,at)
		if q==p or absf(here-at)>.204 or not check(w,q,dir,here):
			blocked=true
			speed=.0
			break
		heading=a
		if follow_mouse:look-=dy
		p=q
		at=here
		if pedaling:pedals=wrapf(pedals-ds/(RAD*(2.61 if fast else 2.106)),-PI,PI)
		spin=wrapf(spin-ds/RAD,-PI,PI)
		travelled+=absf(ds)
		path_climb+=absf(ds)
	if path_climb>.49:
		path_climb=.0
		texture=w.town.surface(p.x,p.y,at)
	heading=wrapf(heading,-PI,PI)
	w.yaw=heading+look
	w.vel=(p-old)/maxf(dt,.00001)
	w.position=Vector3(p.x,at,p.y)
	var smooth:=1.-exp(-dt*12.23)
	lean=lerpf(lean,clampf(atan2(omega*speed,9.81)*.53,-.281,.281),smooth*.78)
	ground_angle=lerpf(ground_angle,atan2(wheels.x-wheels.y,WB),smooth)
	height=lerpf(height,(wheels.x+wheels.y)*.5,smooth)
	vibration=lerpf(vibration,(1.-resistance)*.0145,smooth)
	shift=lerpf(shift,clampf((speed-4.25)/5.,0.,1.),1.-exp(-dt*2.7))
	w.eye=height

func update_pose(w:Walker,dt:float,night:float)->void:
	phase=minf(1.,phase+dt*1.97)
	var basis:=Basis(UP,heading)*Basis(Vector3.RIGHT,ground_angle)*Basis(Vector3.BACK,lean)
	var floor_point:=Vector3(w.position.x,(wheels.x+wheels.y)*.5,w.position.z)
	bicycle.transform=Transform3D(basis,floor_point)
	bicycle.pose(steering,spin,pedals,night>.413)
	var moving:=smoothstep(.0,1.4,absf(speed))
	var shake:=(sin(travelled*8.46)*.51+sin(travelled*4.77)*.42+sin(travelled*12.54)*.27)*vibration
	var sway:=(.006+vibration)*sin(pedals)*moving
	var origin:=Vector3(w.position.x,height,w.position.z)+basis*Vector3(sway,1.493+moving*shake,.126)
	origin.y+=.003*sin(w.breath*1.74)
	var facing:=Basis.from_euler(Vector3(clampf(w.pitch+.76*ground_angle,-1.435,1.38),w.yaw,lean*.34))
	var dest:=Transform3D(facing,origin)
	w.cam.global_transform=start.interpolate_with(dest,smoothstep(0.,1.,phase)) if phase<1. else dest
	w.cam.fov=lerpf(w.cam.fov,w.fov+shift*2.53,1.-exp(-dt*7.))
