class_name Walker extends Node3D
## First person: walks, jogs, sits on benches. No physics engine: ground heights and simple round or straight obstacles.
signal sat(bench: Dictionary)
signal stood
signal step(what: String, run: bool)
var outing
var world: World
var flora: Flora
var town: Town
var cam := Camera3D.new()
var yaw := 0.0
var pitch := 0.0
var vel := Vector2.ZERO
var sens := 0.0021
var fov := 68.0
var seat: Dictionary = {}
var blend := 0.0
var from := Transform3D()
var walked := 0.0
var eye := 0.0
var suspended := false
var active := false
var auto := Vector2.ZERO
var breath := 0.0
var zoom := 0.0
var on_tower := false
var stairs_entry := Vector2.ZERO

func _ready() -> void:
	cam.fov = fov; cam.near = 0.06; cam.far = 14000.0; add_child(cam); cam.make_current()

func put(x: float, z: float, y_: float, p := 0.0) -> void:
	if outing:
		outing.reset()
		outing.drive.clear_park()
	on_tower = false
	if town.wheel: town.wheel.embarked = -1
	seat = {}
	blend = 0.0
	zoom = 0.0
	vel = Vector2.ZERO
	auto = Vector2.ZERO
	walked = 0.0
	yaw = y_
	pitch = p
	position = Vector3(x, world.ground(x, z) + town.lift(x, z), z)
	eye = position.y
	cam.fov = fov
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), position + Vector3.UP * 1.66)

func _unhandled_input(e: InputEvent) -> void:
	if active and outing and e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_Y and outing.mode in ["","car","bus"]:
			outing.choose("car")
			get_viewport().set_input_as_handled()
			return
		if e.button_index==JOY_BUTTON_BACK and outing.mode in ["car","bus"]:
			outing.key(KEY_TAB)
			get_viewport().set_input_as_handled()
			return
	if active and outing and outing.mode in ["bike","fish","car"] and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if outing.mode=="bike":outing.fx.ring()
		elif outing.mode=="car":outing.fx.horn()
		else:outing.use_action()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := sens * (cam.fov / 68.0)
		if outing and outing.look(e.relative*k):return
		yaw -= e.relative.x * k; pitch = clampf(pitch - e.relative.y * k, -1.45, 1.45)

static func view_pitch(b: Dictionary) -> float:
	match b.name:
		"Монумент нефти": return 0.235
		"Белая ротонда": return 0.11
		"Чёрная ротонда": return .336
		"Лыжные трамплины": return .183
		"Родник Пушка": return -.103
		"Парк Мэхэббэт": return .101
		"Аллея Нефтяников": return 0.025
		_: return -0.03

func sit(b: Dictionary) -> void:
	if outing:outing.reset()
	seat = b; blend = 0.0; vel = Vector2.ZERO; from = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), cam.global_position); var want := atan2(-b.dx, -b.dz); yaw = yaw + wrapf(want - yaw, -PI, PI); pitch = view_pitch(b); sat.emit(b)

func stand() -> void:
	if seat.is_empty(): return
	var step:float=seat.get("stand_offset",.85)
	position=Vector3(seat.x + seat.dx*step, 0, seat.z + seat.dz*step)
	position.y=world.ground(position.x,position.z)+town.lift(position.x,position.z)
	eye=cam.global_position.y-1.66
	seat={}
	stood.emit()

func toggle_tower() -> void:
	if on_tower:
		put(stairs_entry.x,stairs_entry.y,yaw,-.035)
		return
	stairs_entry = Town.v2(position)
	on_tower = true
	position = town.lookout + Vector3(-1.48,0,2.24)
	yaw = 2.517
	pitch = -.226
	vel = Vector2.ZERO
	eye = position.y
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)),position+Vector3.UP*1.66)

func _process(dt: float) -> void:
	if suspended:return
	dt=minf(dt,.05)
	breath+=dt
	if outing and outing.movement(dt):return
	zoom = move_toward(zoom, 1.0 if active and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0, dt * 3.0); cam.fov = lerpf(fov, 30.0, smoothstep(0, 1, zoom))
	if town.wheel.embarked >= 0:
		town.wheel.view(self)
		return
	if not seat.is_empty():
		blend = minf(blend + dt / 1.5, 1.0); var k := smoothstep(0, 1, blend); var y: float = seat.y + 1.17 + sin(breath * 1.3) * 0.006; var to := Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), Vector3(seat.x + seat.dx * 0.08, y, seat.z + seat.dz * 0.08)); cam.global_transform = from.interpolate_with(to, k) if k < 1.0 else to; return
	var i := auto; var run := false
	if active:
		i += Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		run = Input.is_physical_key_pressed(KEY_SHIFT)
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); if j.length() > 0.2: i += j; run = run or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK)
		var l := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if l.length() > 0.15: yaw -= l.x * dt * 2.0; pitch = clampf(pitch - l.y * dt * 1.5, -1.45, 1.45)
	i = i.limit_length(1.0); var want := i.rotated(-yaw) * (5.4 if run else 2.5); vel = vel.lerp(want, 1.0 - exp(-dt * 7.0)); var p := Vector2(position.x, position.z); var q := p + vel * dt
	if on_tower:
		var offset := q-Town.v2(town.lookout)
		q = Town.v2(town.lookout)+offset.normalized()*clampf(offset.length(),1.66,2.99)
	else:
		q = town.push(flora_push(q),position.y)
		if outing and active:
			if outing.drive.parked:
				var outside:Vector2=outing.drive.constrain(p,q,.34)
				if q!=outside:
					q=outside if town.push(flora_push(outside),position.y).distance_squared_to(outside)<.00001 else p
			q=outing.host.people.constrain(p,q,position.y)
	var gone := q.distance_to(p)
	position.x = clampf(q.x, -3070, 5270); position.z = clampf(q.y, -1820, 5120); var g := world.ground(position.x, position.z) + town.lift(position.x, position.z, position.y)
	var deep := town.water_at(position.x, position.z); if deep > -900 and g < deep - 0.35: position.x = p.x; position.z = p.y; vel = Vector2.ZERO; g = world.ground(p.x, p.y) + town.lift(p.x, p.y, position.y)
	if on_tower: g = town.lookout.y
	position.y = g; eye = lerpf(eye, g, 1.0 - exp(-dt * 11.0)); var was := walked; walked += gone; var stride := 1.55 if run else 0.82
	if int(walked / stride) != int(was / stride) and vel.length() > 0.5: step.emit(town.surface(position.x, position.z, position.y), run)
	var bob := clampf(vel.length() / 2.5, 0, 1.4); var ph := walked / stride * PI; cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, cos(ph) * 0.0022 * bob)), Vector3(position.x, eye + 1.66 - absf(sin(ph)) * 0.028 * bob + sin(breath * 1.3) * 0.004, position.z) + Basis(Vector3.UP, yaw).x * cos(ph) * 0.014 * bob)

# Interaction targets and album subjects share an exact sight line. A
# trunk only hides what it covers, without the walker's collision padding.
func trunk_between(eye:Vector3,target:Vector3,margin:=.0)->bool:
	if not flora or flora.trunks.is_empty():return false
	var a:=Vector2(eye.x,eye.z)
	var b:=Vector2(target.x,target.z)
	var d:=b-a
	var length2:=d.length_squared()
	if length2<.0001:return false
	var surround:=Vector2.ONE*(.64+margin)
	var low:=Vector2i(((a.min(b)-surround)*.25).floor())
	var high:=Vector2i(((a.max(b)+surround)*.25).floor())
	for x in range(low.x,high.x+1):
		for z in range(low.y,high.y+1):
			for stem:Vector3 in flora.trunks.get(Vector2i(x,z),[]):
				var radius:=maxf(.018,stem.z-.12)
				var delta:=Vector2(stem.x,stem.y)-a
				var t:=clampf(delta.dot(d)/length2,.0,1.)
				if (delta-d*t).length_squared()>(radius+margin)*(radius+margin):continue
				var y:=lerpf(eye.y,target.y,t)-world.ground(stem.x,stem.y)
				if y>=-.03 and y<=clampf(radius*69.,1.93,8.):return true
	return false

func flora_push(p: Vector2) -> Vector2:
	var c := Vector2i(floori(p.x / 4), floori(p.y / 4))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for t: Vector3 in flora.trunks.get(c + Vector2i(i, j), []):
				var v := p - Vector2(t.x, t.y)
				var r := t.z + 0.28
				if v.length() < r:
					p = Vector2(t.x, t.y) + (Vector2.RIGHT if v.is_zero_approx() else v.normalized()) * r
	return p
