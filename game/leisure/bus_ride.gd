extends RefCounted
## Sit in an unused front-row window seat on the scheduled no. 5.
## The bus stays under the traffic controller, including all its riders.
const Transit = preload("res://game/residents/transit.gd")
const Shape = preload("res://game/leisure/car_contacts.gd")
var line
var request := false
var view := 0
var look := Vector2.ZERO
var boarding := .0
var origin := Vector3.ZERO
var direction := .0
var camera := Transform3D.IDENTITY
var heading := .0
var _speed := .0
var _accel := .0
var _yaw := .0
var _road := Shape.new()

func at_stop() -> bool:
	return line and line.online and line.doors>.61 and line.v<.07

func begin(outing,actor) -> bool:
	var w:Walker=outing.w
	line=actor
	if not at_stop():
		outing.gauge.message("Автобус № 5 принимает пассажиров на остановках.",2.75,"car")
		line=null
		return false
	var at:Transform3D=w.town.streets.aligned(line.position,line.ahead)
	var local:=at.affine_inverse()*w.position
	if local.x>-.98 or Vector2(local.x+1.5,local.z-Transit.FRONT).length()>4.2:
		outing.gauge.message("Подойдите к передней двери автобуса.",2.5,"car")
		line=null
		return false
	line.wait=maxf(line.wait,2.32)
	view=0
	look=Vector2.ZERO
	request=false
	boarding=.0
	origin=w.position
	direction=w.yaw
	camera=w.cam.global_transform
	heading=atan2(-line.ahead.x,-line.ahead.y)
	_speed=.0
	_accel=.0
	_yaw=.0
	w.zoom=.0
	w.vel=Vector2.ZERO
	w.auto=Vector2.ZERO
	outing.mode="bus"
	outing.host.people.social.hush()
	outing.gauge.shortcuts([["C","Выйти на остановке"],["Tab","Сменить вид"],["Мышь","Осмотреться"],["Backspace","Вернуться"]])
	return true

func look_by(delta:Vector2) -> void:
	look.x=wrapf(look.x-delta.x,-PI,PI)
	look.y=clampf(look.y-delta.y,-.89,.78)

func follow(w:Walker,dt:float) -> void:
	if not line or not line.online:return
	var frame:Transform3D=w.town.streets.aligned(line.position,line.ahead)
	var yaw:=atan2(-line.ahead.x,-line.ahead.y)
	if dt>.0:
		boarding=minf(1.,boarding+dt/1.26)
		var gain:=1.-exp(-dt*5.49)
		_accel=lerpf(_accel,clampf((line.v-_speed)/dt,-5.,3.),gain)
		_yaw=lerpf(_yaw,clampf(angle_difference(heading,yaw)/dt,-.58,.58),gain)
		_speed=line.v
	heading=yaw
	var seat:=Vector3(-.919,2.124,3.588)
	var target:=frame*seat
	var rotation:=frame.basis*Basis(Vector3.UP,PI)
	var up:=-.066+look.y-.0048*_accel
	var gaze:=-1.047+look.x
	if view==1:
		# Above and behind the bus. Compress the boom under an overhang.
		var aim:=frame*Vector3(.0,1.52,1.48)
		var boom:=Basis.from_euler(Vector3(clampf(-.178+look.y,-1.2,-.08),yaw+look.x+.09,.0))
		var end:=aim+boom.z*15.4
		var room:=_road.camera_clearance(w,aim,end)
		target=aim.lerp(end,maxf(.08,room))
		target.y=maxf(target.y+(1.-room)*5.5,w.world.ground(target.x,target.z)+.68)
		rotation=Basis.looking_at(aim-target,Vector3.UP)
	else:
		if view==2:
			target=frame*Vector3(.0,2.246,-5.012)
			gaze=look.x
		rotation=rotation*Basis.from_euler(Vector3(up,gaze,.053*_yaw))
		target+=frame.basis*Vector3(.032*_yaw,.003*sin(line.s*2.7),-.007*_accel)
	var next:=Transform3D(rotation,target)
	if boarding<1.:
		var step:=Transform3D(frame.basis*Basis(Vector3.UP,-PI*.57),frame*Vector3(-1.111,2.067,Transit.FRONT))
		next=camera.interpolate_with(step,smoothstep(.0,.48,boarding)).interpolate_with(next,smoothstep(.46,1.,boarding))
	w.position=frame*Vector3(seat.x,Transit.FLOOR_Y,seat.z)
	w.eye=w.position.y
	w.vel=line.ahead*line.v
	w.cam.global_transform=next
	w.cam.fov=w.fov
	w.cam.near=.038
	w.yaw=atan2(next.basis.z.x,next.basis.z.z)
	w.pitch=asin(clampf(-next.basis.z.y,-1.,1.))

func safe_exit(outing) -> Vector3:
	var w:Walker=outing.w
	var at:Transform3D=w.town.streets.aligned(line.position,line.ahead)
	_road.nearby(w,line.position,at.origin.y)
	for gate:float in [Transit.REAR,Transit.FRONT]:
		for z:float in [.0,.73,-.84,1.36,-1.41]:
			for x:float in [-2.26,-2.91,-3.47,-1.93]:
				var p:=Town.v2(at*Vector3(x,.0,z+gate))
				var y:=Shape.ground(w,p,at.origin.y)
				if absf(y-at.origin.y)>.864 or w.town.water_at(p.x,p.y)>y+.016:continue
				if w.town.push(p,y).distance_squared_to(p)>.0001 or w.flora_push(p).distance_squared_to(p)>.0001:continue
				if outing.drive.occupied(p,.46):continue
				var ok:=true
				for person:Vector3 in _road.people:
					if Vector2(person.x,person.y).distance_squared_to(p)<.77:ok=false;break
				for other in _road.vehicles:
					if other!=line and Shape.solid_distance(other.position-p,other.ahead,other.half,.948)<.936:ok=false;break
				if ok:return Vector3(p.x,y,p.y)
	return Vector3.INF

func leave(outing,back:=false) -> void:
	var w:Walker=outing.w
	if not back and not at_stop():
		request=not request
		outing.gauge.message("Выйдем на следующей остановке" if request else "Остаёмся в автобусе",2.5)
		return
	var where:=origin if back else safe_exit(outing)
	if not where.is_finite():
		request=true
		outing.gauge.message("Подождём, пока освободится выход",1.3)
		return
	var angle:=direction if back else heading-1.21
	line=null
	w.put(where.x,where.z,angle,-.057)
	w.position.y=where.y
	w.eye=where.y
	outing.host.people.reset()
	outing.host.flora.follow(w.position)

func step(outing,dt:float) -> void:
	if not line or not line.online:
		leave(outing,true)
		return
	if request and at_stop():
		leave(outing)
		if not line:return
	var pan:=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if pan.length()>.19:look_by(pan*dt*2.43)
	follow(outing.w,dt)

func reset(w:Walker) -> void:
	line=null
	request=false
	w.cam.near=.06
	w.cam.fov=w.fov
	w.vel=Vector2.ZERO
