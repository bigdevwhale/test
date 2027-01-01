extends RefCounted
## Chase, high and cockpit views share one smoothed direction of travel.
## The rear view is momentary. It never overwrites the driver's chosen
## camera, hand position, or mouse orbit.
var rear := false
var _turn := .0
var _follow := .0
var _grade := .0
var _height := .0
var _arm := 1.
var _backing := .0
var _surge := .0
var _glancing := false
var _ready := false

func reset() -> void:
	rear = false
	_ready = false

func follow(w:Walker,car,dt:float) -> void:
	var pace:float = car.speed
	var speed := absf(pace)
	# Track velocity during a drift. When driving in reverse keep the
	# horizon stable instead of swinging through a half turn at zero.
	var velocity:float = car.slip-car.yaw_rate*car.spec.size.z
	var free := smoothstep(2.,11.,pace)
	var deviation := atan2(velocity,maxf(3.,pace))*free
	var aim:float = car.heading-clampf(deviation,-.55,.55)*.66
	var gain := 1.-exp(-dt*(9.6-3.85*free))
	var blend := 1.-exp(-dt*6.37)
	if not _ready or dt<=.0:
		_follow = aim
		_grade = car.pitch
		_height = w.position.y
		_arm = 1.
		_turn = .0
		_surge = .0
		_backing = .0
		_ready = true
	if _glancing!=rear:
		_arm = 1.
		_glancing = rear
	_follow = lerp_angle(_follow,aim,gain)
	_grade = lerpf(_grade,car.pitch,blend)
	# Integrate the grade to avoid lag on a long descent. Filter the
	# residual height over bumps and keep the lens clear on a crest.
	_height += pace*tan(_grade)*dt
	_height = w.position.y+clampf((_height-w.position.y)*exp(-dt*10.2),-.19,.19)
	var turn:float = -car.yaw_rate*smoothstep(.72,5.6,speed)
	_turn = lerpf(_turn,clampf(turn,-.91,.91),blend)
	_surge = lerpf(_surge,clampf(car.dive*39.,-1.,1.),blend)
	_backing = lerpf(_backing,smoothstep(.16,2.38,-pace),blend)

func chase(w:Walker,car,mix_speed:float,dt:float) -> Transform3D:
	var high:bool = car.view_mode==car.OVERLOOK
	var orbit:float = PI if rear else car.look
	var pitch:float = .0 if rear else car.gaze_pitch
	var angle:float = car.heading+PI if rear else _follow+orbit
	var level := -.46 if high else -.244+.052*mix_speed
	var free:float = 1.-smoothstep(.0,.63,absf(orbit)+absf(pitch))
	var look_in := _turn*free*(1.46 if high else 1.52)
	var uphill := _grade*cos(orbit)*.78
	var up := clampf(level+pitch+uphill-_backing*.069,-1.207,-.038)
	var rot := Basis.from_euler(Vector3(up,angle,.0))
	var anchor := Vector3(w.position.x,_height,w.position.z)
	var lead := .69 if high else .87
	var forward := -Basis(Vector3.UP,angle).z
	var lift := preload("res://game/vehicles.gd").roof(car.spec.group)-1.464
	var centre := anchor+Vector3.UP*(1.17+.115*mix_speed+.71*lift)+forward*lead
	var extra := 1.-smoothstep(54.,68.,w.fov)
	var distance := (9.94 if high else 6.63)+.47*mix_speed+.86*extra+.16*_surge+.83*lift
	var point := centre+rot.z*distance
	var room:float = car.road.camera_clearance(w,centre,point)
	# React to a wall immediately, then ease out once it is behind us.
	_arm = minf(room,lerpf(_arm,room,1.-exp(-dt*4.65)))
	var reach := distance*_arm
	var squeeze := 1.-smoothstep(.245,.831,_arm)
	point = centre+rot.z*maxf(.021,reach)
	point.y += squeeze*(distance*.415+.96)
	point.y = maxf(point.y,w.world.ground(point.x,point.z)+.49)
	# Anticipate the exit of a bend independently of boom position. Leave
	# the far side of the road visible without pulling the lens to it.
	var sight := centre+rot.x*look_in*(1.-squeeze)
	return Transform3D(Basis.looking_at(sight-point,Vector3.UP),point)

func cockpit(car,at:Transform3D,ground_rot:Basis,wave:float) -> Transform3D:
	var manual:float = 1.-smoothstep(.0,.47,absf(car.look)+absf(car.gaze_pitch))
	var glance := -.132*_turn*manual
	var eye:Vector3 = car.body.eye()
	eye += Vector3(-car.lean*.48,.0026*sin(car.ride_time*1.31)+wave*car.vibration*.154,car.dive*.78)
	var head := Vector3(-.175+car.gaze_pitch-car.dive*.43,car.look+glance,-.61*car.lean)
	return Transform3D(ground_rot*Basis.from_euler(head),at*eye)

func frame(w:Walker,car,at:Transform3D,ground_rot:Basis,wave:float,dt:float) -> bool:
	follow(w,car,dt)
	var inside:bool = car.view_mode==car.DRIVER and not rear
	if car.entry.active:
		if car.entry.room<.67:inside=true
		elif car.entry.handoff or car.entry.progress<.58:inside=false
	var speed_mix := smoothstep(2.6,26.8,absf(car.speed))
	var view := cockpit(car,at,ground_rot,wave) if inside else chase(w,car,speed_mix,dt)
	if car.feedback:view = car.feedback.camera(view,inside)
	else:view.origin += view.basis.y*(.011 if inside else .037)*sin(car.impact*19.4)*car.impact
	w.yaw = atan2(view.basis.z.x,view.basis.z.z)
	w.pitch = asin(clampf(-view.basis.z.y,-1.,1.))
	w.cam.near = .034 if inside else car.foot_near
	w.cam.global_transform = view
	var fov := w.fov+speed_mix*(3.25 if inside else 7.64)
	fov += _surge*(.42 if inside else .98)*smoothstep(1.,9.,absf(car.speed))
	w.cam.fov = lerpf(w.cam.fov,fov,1. if dt<=.0 else 1.-exp(-dt*6.8))
	return inside
