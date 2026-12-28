extends RefCounted
## A rear axle bicycle model. Wheel angle, cornering grip, throttle and the
## automatic box have separate response times. Input and camera run at the
## display rate, with shorter swept contacts inside each movement step.
const Access = preload("res://game/leisure/car_access.gd")
const Body = preload("res://game/leisure/car_body.gd")
const Impact = preload("res://game/leisure/car_impact.gd")
const WHEELBASE := Access.AXLE*2.
const RADIUS := .309
const UPSHIFT := [.0,6.6,12.4,18.7,24.3,INF]
const REVS := [.0,628.,371.,248.,179.,139.]
const CHASE := 0
const DRIVER := 1
const OVERLOOK := 2

var road := Access.new()
var body:Body
var active := false
var parked := false
var parked_at := Vector2.INF
var parked_y := .0
var parking_age := .0
var out_of_view := .0
var view_mode := CHASE
var heading := .0
var speed := .0
var steering := .0
var throttle := .0
var braking := false
var yielding := false
var gear := 0
var rpm := .0
var travelled := .0
var blocked := false
var texture := "asphalt"
var impact := .0
var contact := Impact.new()
var feedback
var hit:Dictionary:
	get:return contact.event
var scrape:float:
	get:return contact.scrape
var spin := .0
var wheel_angle := .0
var pitch := .0
var camber := .0
var lean := .0
var dive := .0
var rev_delay := .0
var shift_time := .0
var yaw_rate := .0
var ride_time := .0
var vibration := .0
var sample_at := Vector2.INF
var track_at := Vector2.INF
var track_dir := Vector2.ZERO
var film_yaw := .0
var film_pitch := .0
var look := .0
var gaze_pitch := .0
var gaze_hold := .0
var arm := 1.
var wet := .0
var snow_cover := .0
var foot_near := .06
var last_light := .0

func make(parent:Node3D,w:Walker) -> void:
	if body:return
	body = Body.new()
	parent.add_child(body)
	body.setup(w)
	road.index_roads(w)

func begin(w:Walker,parent:Node3D) -> bool:
	if active:return true
	make(parent,w)
	road.origin = Vector2.INF
	var resume := parked and parked_at.distance_squared_to(Town.v2(w.position))<=100. and absf(parked_y-w.position.y)<2.45
	if resume:
		road.facing = Access.forward(heading)
		if not road.fixed(w,parked_at,road.facing,parked_y,true):return false
		if not road.terrain(w,parked_at,road.facing,parked_y,true):return false
		road.start = Vector3(parked_at.x,road.elevation,parked_at.y)
	elif not road.find_road(w):
		# A failed search must not make an existing vehicle disappear.
		return false
	clear_park()
	active = true
	heading = atan2(-road.facing.x,-road.facing.y)
	speed = .0
	steering = .0
	throttle = .0
	braking = false
	yielding = false
	gear = 0
	rpm = 836.
	if not resume:
		travelled = .0
		spin = .0
	blocked = false
	impact = .0
	contact.reset()
	if feedback:feedback.reset(not resume)
	wheel_angle = .0
	pitch = road.pitch
	camber = road.camber
	lean = .0
	dive = .0
	rev_delay = .0
	shift_time = .0
	yaw_rate = .0
	ride_time = .0
	vibration = .0
	wet = .0
	snow_cover = .0
	sample_at = Town.v2(road.start)
	track_at = Vector2.INF
	w.position = road.start
	w.vel = Vector2.ZERO
	w.zoom = .0
	w.eye = w.position.y
	foot_near = w.cam.near
	texture = w.town.surface(w.position.x,w.position.z,w.position.y)
	body.show()
	reset_camera(w)
	return true

func stop(w:Walker) -> bool:
	if not active:return true
	if absf(speed)>1.05 or absf(contact.lateral)>.42 or absf(contact.yaw)>.18:return false
	var exit := road.safe_exit(w,Access.forward(heading))
	if not exit.is_finite():return false
	var pos := w.position
	var level := Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,road.pitch)*Basis(Vector3.BACK,road.camber)
	w.position = exit
	force_exit(w)
	parked_at = Town.v2(pos)
	parked_y = pos.y
	parking_age = .0
	out_of_view = .0
	parked = true
	body.park(Transform3D(level,pos+Vector3.UP*.0028),spin,last_light)
	return true

func clear_park() -> void:
	if not parked:return
	parked = false
	parked_at = Vector2.INF
	parking_age = .0
	out_of_view = .0
	body.hide()

func park_tick(w:Walker,dt:float,night:float) -> void:
	if not parked:return
	parking_age += dt
	last_light = night
	body.hazards(fposmod(parking_age,.843)<.428,night)
	# Keep the car on the road while the owner looks back at it. Remove
	# it only once the entire body has been out of view for a while.
	if parked_at.distance_squared_to(Town.v2(w.position))<38.*38.:
		out_of_view = .0
		return
	var centre := Vector3(parked_at.x,parked_y+.764,parked_at.y)
	var visible := true
	for plane in w.cam.get_frustum():
		if plane.distance_to(centre)>2.64:
			visible = false
			break
	out_of_view = .0 if visible else out_of_view+dt
	if out_of_view>2.31:clear_park()

func occupied(p:Vector2,radius:float) -> bool:
	if not parked:return false
	return Access.solid_distance(p-parked_at,Access.forward(heading),Access.LENGTH,Access.WIDTH)<radius*radius

func constrain(from:Vector2,to:Vector2,radius:float) -> Vector2:
	# Round corners by the walker's radius. Project the proposed stride
	# onto the nearest fender, preserving the component along the vehicle.
	if not parked or from.distance_squared_to(parked_at)>20.25:return to
	if not obstructs(from,to,parked_at,radius):return to
	var d := Access.forward(heading)
	var side := Access.right(d)
	var delta := to-parked_at
	var nearest := parked_at+d*clampf(d.dot(delta),-Access.LENGTH,Access.LENGTH)
	nearest += side*clampf(side.dot(delta),-Access.WIDTH,Access.WIDTH)
	var normal := to-nearest
	if normal.length_squared()<.000001:return from
	var q := nearest+normal.normalized()*(radius+.001)
	return q if q.distance_to(from)<=from.distance_to(to)+.002 else from

func force_exit(w:Walker) -> void:
	if not active:return
	active = false
	body.hide()
	speed = .0
	gear = 0
	rpm = .0
	throttle = .0
	braking = false
	yielding = false
	impact = .0
	blocked = false
	contact.reset()
	if feedback:feedback.reset(false)
	w.vel = Vector2.ZERO
	w.auto = Vector2.ZERO
	w.zoom = .0
	w.eye = w.position.y
	w.cam.near = foot_near
	w.cam.fov = w.fov
	w.yaw = heading
	w.pitch = -.074
	w.cam.global_transform = Transform3D(Basis.from_euler(Vector3(w.pitch,w.yaw,0.)),w.position+Vector3.UP*1.66)

func guard_traffic(w:Walker,dt:float) -> void:
	if active:contact.guard(w.town.streets,dt)
	if active or parked:road.traffic(w,Access.forward(heading),dt,parked_at if parked else Town.v2(w.position))

func obstructs(from:Vector2,to:Vector2,origin:Vector2,radius:float) -> bool:
	# A pedestrian sees the parked car's corners as well as its centre.
	# Let someone inside the margin step out, including alongside a door.
	if not active and not parked:return false
	var d := Access.forward(heading)
	var q := Access.solid_distance(to-origin,d,Access.LENGTH,Access.WIDTH)
	if q>=radius*radius:return false
	var previous := Access.solid_distance(from-origin,d,Access.LENGTH,Access.WIDTH)
	return q<previous or (q<=.00001 and to.distance_squared_to(origin)<from.distance_squared_to(origin))

func reset_camera(w:Walker) -> void:
	look = .0
	gaze_pitch = .0
	gaze_hold = .0
	film_yaw = heading
	film_pitch = pitch
	arm = 1.
	update_pose(w,.0,last_light)

func cycle_camera(w:Walker) -> void:
	if not active:return
	view_mode = (view_mode+1)%3
	reset_camera(w)

func look_by(_w:Walker,d:Vector2,free:bool) -> void:
	look = wrapf(look-d.x,-PI,PI)
	if view_mode==DRIVER:
		look = clampf(look,-2.142,2.142)
		gaze_pitch = clampf(gaze_pitch-d.y,-.92,.963)
	else:gaze_pitch = clampf(gaze_pitch-d.y,-.871,.51)
	gaze_hold = 2.64 if free else 1.421

func input(w:Walker,dt:float,snow:float,night:float) -> void:
	if not active:return
	var v := w.auto
	if w.outing and "host" in w.outing and w.outing.host and "sound" in w.outing.host:
		wet = clampf(w.outing.host.sound.moisture,.0,1.)
	var brake := false
	var independent := false
	if w.active:
		v.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		v.x -= float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		v.y += float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		v.y -= float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		brake = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
		independent = Input.is_physical_key_pressed(KEY_ALT)
		var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if absf(stick.x)>.134:v.x+=signf(stick.x)*pow((absf(stick.x)-.134)/.866,1.37)
		if absf(stick.y)>.173:v.y+=stick.y
		v.y += maxf(.0,Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT))-maxf(.0,Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT))
		var gaze := Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if gaze.length()>.184:look_by(w,gaze*dt*2.236,true)
	if not independent:gaze_hold=maxf(.0,gaze_hold-dt)
	if not independent and gaze_hold<=.0 and absf(speed)>.46:
		var gain := exp(-dt*3.79)
		look *= gain
		gaze_pitch *= gain
	advance(w,dt,v,brake,clampf(snow,.0,1.))
	update_pose(w,dt,night)

func transmission(dt:float) -> void:
	shift_time = maxf(.0,shift_time-dt)
	var old := gear
	if speed<-.028 or rev_delay>.316:gear=-1
	elif absf(speed)<.068 and throttle<.08:gear=0
	elif speed>=.0:
		if gear<1:gear=1
		if gear<5 and speed>UPSHIFT[gear]:gear+=1
		elif gear>1 and speed<UPSHIFT[gear-1]-.1*gear-1.11:gear-=1
	if old>0 and gear>old:shift_time=.247
	var target := 823.+sin(ride_time*5.31)*8.
	if gear!=0:
		var ratio:float = REVS[gear] if gear>0 else 529.
		target = maxf(target+throttle*(967. if absf(speed)<2.57 else 327.),absf(speed)*ratio+434.*throttle)
	rpm = lerpf(rpm,minf(target,5636.),1.-exp(-dt*11.3))

func power(dt:float,v:Vector2,brake:bool,grip:float) -> void:
	var gas := clampf(-v.y,-1.,1.)
	var opposing := gas*speed<-.005
	braking = brake or opposing
	if gas<-.08 and speed<=.018 and not brake:
		rev_delay+=dt
	else:rev_delay=.0
	var reverse := gas<-.08 and (speed<-.028 or rev_delay>.316)
	var effort := absf(gas) if gas>.0 or reverse else .0
	if braking:effort=.0
	throttle = lerpf(throttle,effort,1.-exp(-dt*(6.36 if effort>throttle else 14.7)))
	if braking:
		speed = move_toward(speed,.0,dt*(9.536 if brake else 7.77)*grip)
	elif effort>.0:
		var direction := -1. if reverse else 1.
		var top := 6.86 if reverse else 29.63
		top *= lerpf(.56,1.,grip)
		if texture=="grass":top=minf(top,9.23)
		elif texture=="dirt":top=minf(top,14.74)
		var drive := (3.15 if reverse else 4.77)*grip*throttle
		drive *= 1.-smoothstep(.0,.143,shift_time)*.664
		drive /= 1.+.0017*speed*speed
		var force := direction*drive-8.72*sin(pitch)
		var drag := .181+.00162*speed*speed+(1.-grip)*.592
		var amount := maxf(.0,direction*speed+dt*(direction*force-drag))
		speed = direction*maxf(.0,minf(amount,maxf(top,absf(speed)-dt*2.662)))
	else:
		var resistance := .579+.00271*speed*speed+1.452*(1.-grip)
		var downhill := -8.266*sin(pitch)*smoothstep(.031,.731,absf(speed))
		var coast := maxf(.0,absf(speed)+dt*(signf(speed)*downhill-resistance))
		speed = signf(speed)*minf(coast,30.18 if speed>.0 else 7.15)
	transmission(dt)

func steer(dt:float,turn:float,grip:float) -> void:
	var control := clampf(turn,-1.,1.)
	var rate := 4.256 if absf(control)<absf(steering) or control*steering<.0 else 2.791
	steering = move_toward(steering,control,dt*rate)
	# Limit tyre force, not yaw angle. At walking pace the driver can
	# still turn to full lock. On snow the car runs wider under braking.
	var traction := 8.67*grip*(.63 if braking else 1.)
	var angle := atan(WHEELBASE*traction/maxf(1.,speed*speed))
	var want := steering*minf(.558,angle)
	wheel_angle = lerpf(wheel_angle,want,1.-exp(-dt*15.3))
	var desired := -speed*tan(wheel_angle)/WHEELBASE
	var limit := traction/maxf(1.,absf(speed))
	yaw_rate = lerpf(yaw_rate,clampf(desired,-limit,limit),1.-exp(-dt*(6.12+9.62*grip)))
	if absf(speed)<.071:yaw_rate=.0

func safe_speed(p:Vector2,d:Vector2,grip:float) -> float:
	var limit := INF
	var dir := d*signf(speed)
	# A pedestrian on the far half of the same crossing may walk into
	# our lane before we arrive. Brake to the edge of the road markings.
	# Test the projected trajectory so traffic on another street is free.
	for stripe in road.crossings:
		var along:float=dir.dot(stripe.axis)
		if absf(along)<.53:continue
		var rel:Vector2=stripe.center-p
		var reach:float=rel.dot(stripe.axis)/along
		if reach<Access.LENGTH+1.12 or reach>93.:continue
		var offset:=absf((rel-dir*reach).dot(stripe.across))
		if offset>stripe.width*.5+.42:continue
		var room:=reach-Access.LENGTH-2.37/absf(along)
		limit=minf(limit,sqrt(maxf(.0,room*9.24*grip)))
		if absf(speed)>limit:yielding=true
	for actor in road.people:
		var delta := Vector2(actor.x,actor.y)-p
		var lead := delta.dot(dir)
		if lead<=.0 or absf(delta.cross(dir))>Access.WIDTH+actor.z+.118:continue
		var distance := lead-Access.LENGTH-actor.z-.276
		limit = minf(limit,sqrt(maxf(.0,distance*14.14*grip)))
	return limit

func clear_path(w:Walker,p:Vector2,prev:Vector2,q:Vector2,next:Vector2,level:float) -> bool:
	return road.fixed(w,q,next,level) and road.dynamic(q,next,false,p,prev) and road.terrain(w,q,next,level)

func account(distance:float,ds:float) -> void:
	travelled += distance
	spin = fposmod(spin+ds/(RADIUS*TAU),1.)

func emergency_stop() -> void:
	blocked = true
	braking = true
	speed = .0
	yaw_rate = .0
	contact.yaw = .0
	contact.lateral = .0

func collide(w:Walker,p:Vector2,level:float,prev:Vector2,q:Vector2,da:float,tick:float,grip:float) -> Vector2:
	if road.crowded:
		emergency_stop()
		road.elevation = level
		return p
	# Save the nearest rejected pose as well as the last safe one. This
	# matters on thin posts and at the seam between two adjacent walls.
	var velocity := (q-p)/tick
	contact.record(road)
	var lo := .0
	var hi := 1.
	var y := level
	var pitch_at := road.pitch
	var roll_at := road.camber
	for _i in 6:
		var part := (lo+hi)*.5
		if clear_path(w,p,prev,p.lerp(q,part),Access.forward(heading+da*part),level):
			lo = part
			y = road.elevation
			pitch_at = road.pitch
			roll_at = road.camber
		else:
			hi = part
			contact.record(road)
	var at := p.lerp(q,lo)
	account(absf(speed)*tick*lo,speed*tick*lo)
	heading = wrapf(heading+da*lo,-PI,PI)
	var d := Access.forward(heading)
	road.elevation = y
	road.pitch = pitch_at
	road.camber = roll_at
	if road.crowded:
		emergency_stop()
		return at
	contact.identify(at,d,velocity)
	var other = contact.obstacle
	var serial := contact.serial
	var out := contact.apply(at,d,y,velocity,da/tick,grip)
	if serial!=contact.serial and (other or contact.stall>=0) and w.town.streets.has_method("strike"):
		w.town.streets.strike(w,self,other,contact.event)
	impact = maxf(impact,contact.severity)
	if contact.kind in ["water","terrain"]:
		emergency_stop()
		return at
	yaw_rate *= 1.-smoothstep(.15,4.,contact.closing)
	speed = clampf(out.dot(d),-7.15,30.18)
	contact.lateral = out.dot(Access.right(d))
	# Carry the unused part of the step along the surface. Both the
	# deflection and the rotation must pass the same safety checks.
	var remain := (1.-lo)*tick
	var angle := (yaw_rate+contact.yaw)*remain
	var n := contact.normal
	var turn := contact.lever.orthogonal()*angle
	var step := out*remain
	# A mathematically tangent correction can round back into a diagonal
	# wall, particularly several kilometres from the world origin. Give
	# the sliding bumper 1.5 mm of room, subject to all clearance checks.
	var margin := .0015 if contact.slide>.46 else .0
	step += n*maxf(.0,margin-(step+turn).dot(n))
	if out.length_squared()<.005 and absf(angle)<.00001:
		speed = .0
		contact.lateral = .0
		blocked = true
		return at
	for trial in 2:
		var facing := Access.forward(heading+angle)
		var point := at+step
		if clear_path(w,at,d,point,facing,y):
			heading = wrapf(heading+angle,-PI,PI)
			account(step.length(),step.dot(d))
			blocked = contact.closing>contact.slide*1.22 and out.length_squared()<.1
			return point
		if road.crowded:break
		# A second obstacle can catch the far corner. Try translation
		# alone before giving up, never force the body through the corner.
		angle = .0
		step = out*remain
		step += n*maxf(.0,margin-step.dot(n))
		contact.yaw = .0
	emergency_stop()
	return at

func advance(w:Walker,dt:float,v:Vector2,brake:bool,snow:float) -> void:
	if not active or dt<=.0:return
	var p := Town.v2(w.position)
	var old := p
	var level := w.position.y
	var initial := speed
	ride_time+=dt
	impact = move_toward(impact,.0,dt*2.788)
	blocked = false
	yielding = false
	road.crowded = false
	road.nearby(w,p,level)
	var grip := 1. if texture=="asphalt" else .926 if texture=="stone" else .763 if texture=="dirt" else .633
	snow_cover = snow
	grip *= 1.-snow*.489-wet*.148*(1.-snow)
	var count := maxi(1,ceili(dt*60.))
	var tick := dt/count
	for i in count:
		contact.decay(tick,grip)
		power(tick,v,brake,grip)
		steer(tick,v.x,grip)
		var cap := safe_speed(p,Access.forward(heading),grip)
		if absf(speed)>cap:
			braking = true
			speed = signf(speed)*cap
			if cap<.012:blocked=true
		var steps := maxi(1,ceili((absf(speed)+absf(contact.lateral)+absf(yaw_rate+contact.yaw)*3.84)*tick/.153))
		var interval := tick/steps
		for j in steps:
			var ds := speed*interval
			var da := (yaw_rate+contact.yaw)*interval
			var slip := contact.lateral*interval
			if absf(ds)+absf(da)+absf(slip)<.000001:break
			var prev := Access.forward(heading)
			var next := Access.forward(heading+da)
			# The rear contact patch follows the arc. Steer around it
			# rather than pivoting the entire car about its centre.
			var mid := Access.forward(heading+da*.5)
			var q := p+mid*ds+Access.right(mid)*slip-Access.right(mid)*(yaw_rate*interval*Access.AXLE)
			if not clear_path(w,p,prev,q,next,level):
				p = collide(w,p,level,prev,q,da,interval,grip)
				level = road.elevation
				if blocked:break
				continue
			p = q
			level = road.elevation
			heading = wrapf(heading+da,-PI,PI)
			account(Vector2(ds,slip).length(),ds)
		if blocked:break
	if p.distance_squared_to(sample_at)>.224:
		sample_at = p
		texture = w.town.surface(p.x,p.y,level)
	var spring := 1.-exp(-dt*15.47)
	var accel := clampf((speed-initial)/dt,-10.,6.)
	lean = lerpf(lean,clampf(-yaw_rate*speed*.00189,-.018,.018),spring)
	dive = lerpf(dive,accel*.00176,spring*.73)
	pitch = lerpf(pitch,road.pitch,spring)
	camber = lerpf(camber,road.camber,spring)
	vibration = lerpf(vibration,(1.-grip)*.0174*smoothstep(.0,4.,absf(speed)),spring)
	w.position = Vector3(p.x,level,p.y)
	w.eye = level
	w.vel = (p-old)/dt
	if w.world.snowpack.marks.active:tracks(w,p,Access.forward(heading))
	else:track_at=Vector2.INF
	if feedback:feedback.tick(self,dt)

func tracks(w:Walker,p:Vector2,d:Vector2) -> void:
	var marks := w.world.snowpack.marks
	var axle := p-d*Access.AXLE
	if not track_at.is_finite() or axle.distance_squared_to(track_at)>5.:
		track_at = axle
		track_dir = d
		return
	if axle.distance_squared_to(track_at)<.00075:return
	if axle.distance_squared_to(marks.centre)<100.:
		# Paint each strip once along the axle's path. Continuous ribs and
		# alternate diagonal grooves remain visible in compacted snow.
		for side in [-Access.TRACK,Access.TRACK]:
			var a := track_at+Access.right(track_dir)*float(side)
			var b := axle+Access.right(d)*float(side)
			var delta := (b-a)*marks.PPM
			var start := (a-marks.centre+Vector2.ONE*marks.HALF)*marks.PPM
			var width := Access.right(d)
			var n := maxi(1,ceili(delta.length()*1.23))
			for j in n:
				var pos := start+delta*(float(j)/n)
				var row := roundi(travelled*marks.PPM)-n+j
				for i in range(-6,7):
					var pt := pos+width*i
					var depth := .802 if absi(i)<=5 else .426
					if absi(i)==2 or posmod(row+absi(i),6)<2:depth*=.67
					marks.surface.set_pixel(int(pt.x),int(pt.y),Color(depth,0,0))
		marks.dirty = true
	track_at = axle
	track_dir = d

func update_pose(w:Walker,dt:float,night:float) -> void:
	var speed_mix := smoothstep(2.6,25.24,absf(speed))
	var wave := sin(travelled*5.31)+.671*sin(travelled*9.472)
	var shake := .0 if feedback else sin(impact*19.4)*impact
	var ground_rot := Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,pitch+dive)
	ground_rot *= Basis(Vector3.BACK,camber+lean)
	var floor_point := w.position+Vector3.UP*(.0028+wave*vibration*.723)
	var at := Transform3D(ground_rot,floor_point)
	if feedback:at = feedback.body(at)
	var blend := 1. if dt<=.0 else 1.-exp(-dt*9.31)
	film_yaw = lerp_angle(film_yaw,heading,blend)
	film_pitch = lerpf(film_pitch,pitch,blend*.713)
	var inside := view_mode==DRIVER
	var camera := Transform3D.IDENTITY
	var angle := film_yaw+look
	var up := .0
	if not inside:
		var high := view_mode==OVERLOOK
		up = clampf((-.451 if high else -.255)+gaze_pitch+film_pitch*.727,-1.207,-.038)
		var rot := Basis.from_euler(Vector3(up,angle,.0))
		var centre := floor_point+Vector3.UP*(1.316+speed_mix*.11)-ground_rot.z*1.04
		var distance := (9.803 if high else 7.134)+.582*speed_mix
		var point := centre+rot.z*distance
		var room := road.camera_clearance(w,centre,point)
		arm = minf(room,lerpf(arm,room,blend*.57))
		var reach := distance*arm
		# If a wall shortens the boom, lift the lens. Looking over the
		# roof still shows the rear corners when reversing into a bay.
		var compression := 1.-smoothstep(.273,.802,arm)
		point = centre+rot.z*reach
		point.y += compression*(distance*.486+1.084)
		point.y = maxf(point.y,w.world.ground(point.x,point.z)+.49)
		if reach<.021:point+=rot.z*.021
		camera = Transform3D(Basis.looking_at(centre-point,Vector3.UP),point)
		camera.origin += camera.basis.y*.037*shake
	if inside:
		var eye := body.eye()+Vector3(lean*.53,.0031*sin(ride_time*1.31)+wave*vibration*.177,dive*.62)
		eye.y += .011*shake
		up = -.175+gaze_pitch
		angle = heading+look
		camera = Transform3D(ground_rot*Basis.from_euler(Vector3(up,look,-.24*lean)),at*eye)
	if feedback:camera = feedback.camera(camera,inside)
	w.yaw = angle
	w.pitch = up
	w.cam.near = .034 if inside else foot_near
	w.cam.global_transform = camera
	var fov := w.fov+speed_mix*(2.73 if inside else 5.34)
	w.cam.fov = lerpf(w.cam.fov,fov,blend*.82)
	last_light = night
	body.pose(at,self,inside,maxf(maxf(night,w.town.streets.after_dark),wet*.178))
