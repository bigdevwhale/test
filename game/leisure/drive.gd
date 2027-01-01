extends "res://game/leisure/car_dynamics.gd"
## Keep surface contacts, collision impulses and the camera tied to the
## same pose. The player supplies one command for all substeps of a frame.
const Access = preload("res://game/leisure/car_access.gd")
const Body = preload("res://game/leisure/car_body.gd")
const Impact = preload("res://game/leisure/car_impact.gd")
const Damage = preload("res://game/leisure/vehicle_damage.gd")
const Rubber = preload("res://game/leisure/car_skid.gd")
const RADIUS := .309
const CHASE := 0
const DRIVER := 1
const OVERLOOK := 2

var road := Access.new()
var garage := preload("res://game/leisure/vehicle_source.gd").new()
var seated := true
var animate_door := false
var entry := preload("res://game/leisure/car_entry.gd").new()
var body:Body
var rubber:Rubber
var active := false
var parked := false
var parked_at := Vector2.INF
var parked_y := .0
var parking_age := .0
var out_of_view := .0
var view_mode := CHASE
var heading := .0
var yielding := false
var travelled := .0
var blocked := false
var impact := .0
var contact := Impact.new()
var feedback
var hit:Dictionary:
	get:return contact.event
var scrape:float:
	get:return contact.scrape
var spin := .0
var rear_spin := .0
var camber := .0
var vibration := .0
var sample_at := Vector2.INF
var track_at := Vector2.INF
var track_dir := Vector2.ZERO
var residual := Vector2.ZERO
var camera := preload("res://game/leisure/car_camera.gd").new()
var look := .0
var gaze_pitch := .0
var gaze_hold := .0
var wet := .0
var snow_cover := .0
var foot_near := .06
var last_light := .0

func make(parent:Node3D,w:Walker) -> void:
	if body:return
	body = Body.new()
	parent.add_child(body)
	body.setup(w)
	rubber = Rubber.new()
	parent.add_child(rubber)
	road.index_roads(w)

func dimensions(group:int) -> void:
	spec.set_group(group)
	road.configure(spec.size)
	contact.configure(road.half_length,road.half_width,group)

func begin(w:Walker,parent:Node3D,choice:Dictionary={}) -> bool:
	if active:return true
	make(parent,w)
	var resume:bool = parked and (choice.get("kind","")=="own" or (choice.is_empty() \
		and parked_at.distance_squared_to(Town.v2(w.position))<=100. and absf(parked_y-w.position.y)<2.45))
	var selected:bool = choice.get("kind","") in ["stall","traffic"]
	var group:int = garage.group if resume else choice.get("group",0)
	if not group in Specs.CARS:return false
	# Return the previous car before checking an alternative. Its new
	# footprint must participate in the next free-lane search.
	if not resume and parked and garage.source!=garage.NONE:clear_park()
	dimensions(group)
	var valid := false
	if resume:
		road.facing = Access.forward(heading)
		if road.fixed(w,parked_at,road.facing,parked_y,true) and road.terrain(w,parked_at,road.facing,parked_y,true):
			road.start = Vector3(parked_at.x,road.elevation,parked_at.y)
			valid = true
	elif selected:
		valid = garage.detach(w,road,choice)
	else:valid = road.find_road(w)
	if not valid:
		dimensions(garage.group)
		return false
	clear_park(resume)
	if not resume:
		animate_door = selected or choice.get("kind","")=="hire"
		garage.previous = choice.driver if choice.get("kind","")=="traffic" else null
		garage.group = group
		garage.finish = choice.get("paint",Specs.paint(group))
		garage.source = choice.index if selected else garage.NONE
		if not selected:garage.damage = {}
	garage.transfer = not resume and choice.get("kind","")=="traffic"
	garage.release_request()
	body.select_model(group,garage.finish)
	var street = w.town.streets
	if not garage.damage.is_empty() and "damage_table" in street:
		street.damage_table.upload(street.models,garage.damage,garage.source==garage.NONE)
	body.set_damage(garage.damage)
	seated = true
	active = true
	heading = atan2(-road.facing.x,-road.facing.y)
	residual = Vector2.ZERO
	settle()
	yielding = false
	rpm = 836.
	if not resume:
		travelled = garage.trip_by_stall.get(garage.source,.0)
		spin = .0
		rear_spin = .0
	blocked = false
	impact = .0
	contact.reset()
	if feedback:
		feedback.reset(not resume)
		if not resume and not garage.damage.is_empty() and feedback.has_method("restore_mark"):
			var panels:Array = garage.damage.marks.values()
			for i in panels.size():feedback.restore_mark(panels[i],i==panels.size()-1)
	pitch = road.pitch
	camber = road.camber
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
	body.door(.0,1.)
	return true

func stop(w:Walker) -> bool:
	if not active:return true
	if absf(speed)>1.05 or absf(slip)>.38 or absf(contact.lateral)>.42 or absf(contact.yaw)>.18:return false
	var exit := road.safe_exit(w,Access.forward(heading))
	if not exit.is_finite():return false
	var pos := w.position
	var level := Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,road.pitch)*Basis(Vector3.BACK,road.camber)
	w.position = exit
	force_exit(w,true)
	parked_at = Town.v2(pos)
	parked_y = pos.y
	parking_age = .0
	out_of_view = .0
	parked = true
	body.park(Transform3D(level,pos+Vector3.UP*.0028),spin,last_light)
	return true

func clear_park(keep:=false) -> void:
	if not parked:return
	if not keep and garage.source!=garage.NONE:
		var pose := body.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		pose.origin.y = parked_y
		garage.put(body.walker.town.streets,pose,travelled)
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
	return Access.solid_distance(p-parked_at,Access.forward(heading),road.half_length,road.half_width)<radius*radius

func constrain(from:Vector2,to:Vector2,radius:float) -> Vector2:
	# Round corners by the walker's radius. Project the proposed stride
	# onto the nearest fender, preserving the component along the vehicle.
	if not parked or from.distance_squared_to(parked_at)>20.25:return to
	if not obstructs(from,to,parked_at,radius):return to
	var d := Access.forward(heading)
	var side := Access.right(d)
	var delta := to-parked_at
	var nearest := parked_at+d*clampf(d.dot(delta),-road.half_length,road.half_length)
	nearest += side*clampf(side.dot(delta),-road.half_width,road.half_width)
	var normal := to-nearest
	if normal.length_squared()<.000001:return from
	var q := nearest+normal.normalized()*(radius+.001)
	return q if q.distance_to(from)<=from.distance_to(to)+.002 else from

func force_exit(w:Walker,keep:=false) -> void:
	if not active:return
	if entry.active:entry.cancel(w,self)
	if not keep and garage.source!=garage.NONE:
		var level := Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,road.pitch)*Basis(Vector3.BACK,road.camber)
		garage.put(w.town.streets,Transform3D(level*Basis(Vector3.UP,PI),w.position),travelled)
	elif not keep:garage.damage = {}
	body.door(.0,.0)
	seated = false
	active = false
	body.hide()
	if rubber:rubber.end()
	residual = Vector2.ZERO
	settle()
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
	if active:
		var street = w.town.streets
		contact.guard(street,dt)
		if "driver_frame" in street:street.driver_frame = true
	if not (active or parked):return
	var p:=parked_at if parked else Town.v2(w.position)
	var d:=Access.forward(heading)
	road.traffic(w,d,dt,p)
	if entry.active and entry.room>.0:
		# Reserve the door sweep before the driver moves. A passing car
		# can be clear of the body yet hit an open door one second later.
		var reach:=1.26*entry.room
		road.traffic(w,d,dt,p-Access.right(d)*reach)

func obstructs(from:Vector2,to:Vector2,origin:Vector2,radius:float) -> bool:
	# A pedestrian sees the parked car's corners as well as its centre.
	# Let someone inside the margin step out, including alongside a door.
	if not active and not parked:return false
	var d := Access.forward(heading)
	var q := Access.solid_distance(to-origin,d,road.half_length,road.half_width)
	if q>=radius*radius:return false
	var previous := Access.solid_distance(from-origin,d,road.half_length,road.half_width)
	return q<previous or (q<=.00001 and to.distance_squared_to(origin)<from.distance_squared_to(origin))

func reset_camera(w:Walker) -> void:
	look = .0
	gaze_pitch = .0
	gaze_hold = .0
	camera.reset()
	update_pose(w,.0,last_light)

func cycle_camera(w:Walker) -> void:
	if not active:return
	view_mode = (view_mode+1)%3
	reset_camera(w)

func look_by(_w:Walker,d:Vector2,free:bool) -> void:
	if camera.rear:return
	look = wrapf(look-d.x,-PI,PI)
	if view_mode==DRIVER:
		look = clampf(look,-2.142,2.142)
		gaze_pitch = clampf(gaze_pitch-d.y,-.92,.963)
	else:gaze_pitch = clampf(gaze_pitch-d.y,-.871,.51)
	gaze_hold = 1.32 if free else 1.06

func input(w:Walker,dt:float,snow:float,night:float) -> void:
	if not active:return
	var v := w.auto
	if w.outing and "host" in w.outing and w.outing.host and "sound" in w.outing.host:
		wet = clampf(w.outing.host.sound.moisture,.0,1.)
	var brake := false
	var independent := false
	camera.rear = w.active and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_joy_button_pressed(0,JOY_BUTTON_RIGHT_STICK))
	if w.active:
		v.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		v.x -= float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		v.y += float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		v.y -= float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		brake = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
		independent = Input.is_physical_key_pressed(KEY_ALT)
		var stick := Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
		if absf(stick.x)>.134:v.x+=signf(stick.x)*pow((absf(stick.x)-.134)/.866,1.37)
		# Triggers take precedence over accidental vertical thumb drift.
		var left := clampf((Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)-.027)/.973,.0,1.)
		var right := clampf((Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)-.027)/.973,.0,1.)
		if left>.0 or right>.0:
			v.y+=left if left>.0 else -right
		elif absf(stick.y)>.173:v.y+=signf(stick.y)*(absf(stick.y)-.173)/.827
		var gaze := Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if gaze.length()>.184:look_by(w,gaze.normalized()*minf(1.,(gaze.length()-.184)/.816)*dt*2.51,true)
	if camera.rear:independent=true
	if not independent:gaze_hold=maxf(.0,gaze_hold-dt)
	if not independent and gaze_hold<=.0 and absf(speed)>.46:
		var gain := exp(-dt*lerpf(3.82,5.7,smoothstep(3.,21.,absf(speed))))
		look *= gain
		gaze_pitch *= gain
	advance(w,dt,v,brake,clampf(snow,.0,1.))
	update_pose(w,dt,night)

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
		if reach<road.half_length+1.12 or reach>93.:continue
		var offset:=absf((rel-dir*reach).dot(stripe.across))
		if offset>stripe.width*.5+.42:continue
		var room:=reach-road.half_length-2.37/absf(along)
		limit=minf(limit,sqrt(maxf(.0,room*9.24*grip)))
		if absf(speed)>limit:yielding=true
	for actor in road.people:
		var delta := Vector2(actor.x,actor.y)-p
		var lead := delta.dot(dir)
		var side := absf(delta.cross(dir))-road.half_width-actor.z
		if lead<=.0 or side>.118:continue
		var distance := lead-road.half_length-actor.z-.276
		# A person next to a door calls for a crawl. Keep checking the
		# actual swept body on every substep, including when steering.
		var crawl := lerpf(.68,1.52,smoothstep(.0,.118,side)) if side>=.0 else .0
		if side<.02 and lead<road.half_length+actor.z:
			# The front corner swings towards the steering input. At the
			# rear, the overhang sweeps to the opposite side.
			var sweep := steering*signf(delta.dot(d)+road.axle)*signf(speed)*d.cross(delta)
			if sweep>.04:crawl = .0
		limit = minf(limit,maxf(crawl,sqrt(maxf(.0,distance*14.14*grip))))
	return limit

func clear_path(w:Walker,p:Vector2,prev:Vector2,q:Vector2,next:Vector2,level:float) -> bool:
	return road.fixed(w,q,next,level) and road.dynamic(q,next,false,p,prev) and road.terrain(w,q,next,level)

func account(distance:float,ds:float) -> void:
	travelled += distance
	var roll := ds/(spec.size.w*TAU)
	spin = fposmod(spin+roll,1.)
	rear_spin = fposmod(rear_spin+roll*(1.-smoothstep(.10,.82,handbrake)),1.)

func emergency_stop() -> void:
	residual = Vector2.ZERO
	blocked = true
	braking = true
	speed = .0
	yaw_rate = .0
	slip = .0
	_load = .0
	contact.yaw = .0
	contact.lateral = .0

func collide(w:Walker,p:Vector2,level:float,prev:Vector2,q:Vector2,da:float,tick:float,grip:float,velocity:Vector2) -> Vector2:
	if road.crowded:
		emergency_stop()
		road.elevation = level
		return p
	# Save the nearest rejected pose as well as the last safe one. This
	# matters on thin posts and at the seam between two adjacent walls.
	contact.record(road)
	var lo := .0
	var hi := 1.
	var y := level
	var pitch_at := road.pitch
	var roll_at := road.camber
	var hubs_at := road.hubs
	for _i in 6:
		var part := (lo+hi)*.5
		if clear_path(w,p,prev,p.lerp(q,part),Access.forward(heading+da*part),level):
			lo = part
			y = road.elevation
			pitch_at = road.pitch
			roll_at = road.camber
			hubs_at = road.hubs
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
	road.hubs = hubs_at
	if road.crowded:
		emergency_stop()
		return at
	contact.identify(at,d,velocity)
	var other = contact.obstacle
	var serial := contact.serial
	var out := contact.apply(at,d,y,velocity,da/tick,grip)
	if serial!=contact.serial and Damage.accumulate(garage.damage,contact.event,spec.group):
		var street = w.town.streets
		if "damage_table" in street:street.damage_table.upload(street.models,garage.damage,garage.source==garage.NONE)
		if body:body.set_damage(garage.damage)
	if contact.paired and w.town.streets.has_method("strike"):
		if serial!=contact.serial:
			w.town.streets.strike(w,self,other,contact.event)
		elif contact.reacted and contact.partner and contact.closing>.001:
			contact.partner.receive(contact.other_velocity,contact.other_turn)
	impact = maxf(impact,contact.severity)
	if contact.kind in ["water","terrain"]:
		emergency_stop()
		return at
	yaw_rate *= 1.-smoothstep(.15,4.,contact.closing)
	speed = clampf(out.dot(d),-7.15,spec.top+.55)
	# The impact solver now owns the full lateral component, including any
	# slip and rotation from the preceding arc. Do not apply it twice.
	slip = .0
	contact.lateral = out.dot(Access.right(d))+yaw_rate*road.axle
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
	# At a crawl a parallel step can round back into the old edge. Only
	# release a straight, non-closing contact. The corrected pose still
	# needs to pass the entire solid, traffic, terrain and water query.
	var release_edge := contact.kind in ["fence","wall","parked","lamp","tree"] \
		and absf(da)<.000001 and contact.slide>.0001 and contact.slide<=.46 and velocity.dot(n)>=-.00001
	if release_edge:margin = clampf(at.length()*.00000024,.000012,.0015)
	step += n*maxf(.0,margin-(step+turn).dot(n))
	if not release_edge and out.length_squared()<.005 and absf(angle)<.00001:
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
	ride_time+=dt
	impact = move_toward(impact,.0,dt*2.788)
	blocked = false
	yielding = false
	road.crowded = false
	road.nearby(w,p,level)
	var grip := 1. if texture=="asphalt" else .926 if texture=="stone" else .763 if texture=="dirt" else .633
	if texture in ["grass","dirt"]:grip = lerpf(grip,.944,spec.offroad)
	snow_cover = snow
	grip *= 1.-snow*.489-wet*.148*(1.-snow)
	var count := maxi(1,ceili(dt*120.-.00001))
	var tick := dt/count
	for i in count:
		var initial := speed
		var point_before := p
		var height_before := level
		var along := Access.forward(heading)
		contact.decay(tick,grip)
		power(tick,v,brake,grip)
		steer(tick,v.x,grip)
		var cap := safe_speed(p,along,grip*spec.traction)
		if absf(speed)>cap:
			braking = true
			var fraction := cap/absf(speed)
			slip *= fraction
			yaw_rate *= fraction
			speed = signf(speed)*cap
			if cap<.012:emergency_stop()
		var steps := maxi(1,ceili((absf(speed)+absf(slip)+absf(contact.lateral)+absf(yaw_rate+contact.yaw)*3.84)*tick/.153))
		var interval := tick/steps
		for j in steps:
			var ds := speed*interval
			var da := (yaw_rate+contact.yaw)*interval
			var across := (slip+contact.lateral)*interval
			if absf(ds)+absf(da)+absf(across)<.000001:break
			var prev := Access.forward(heading)
			var next := Access.forward(heading+da)
			# The rear contact patch follows the arc. Steer around it
			# rather than pivoting the entire car about its centre.
			var mid := Access.forward(heading+da*.5)
			var motion := mid*speed+Access.right(mid)*(slip+contact.lateral-yaw_rate*road.axle)
			var step := motion*interval+residual
			var q := p+step
			if not clear_path(w,p,prev,q,next,level):
				residual = Vector2.ZERO
				p = collide(w,p,level,prev,q,da,interval,grip,motion)
				level = road.elevation
				if blocked:break
				continue
			# Retain sub-millimetre travel lost to float positions kilometres
			# from the origin. A rejected step must not carry into the next.
			residual = step-(q-p)
			p = q
			level = road.elevation
			heading = wrapf(heading+da,-PI,PI)
			if contact.vehicle_skid and absf(contact.yaw)>.0001:
				# The car can rotate under its momentum. Re-express that
				# velocity in the new body axes before the next tyre step.
				var side := slip+contact.lateral-yaw_rate*road.axle
				var next_v := Vector2(speed,side).rotated(contact.yaw*interval)
				speed = next_v.x
				contact.lateral += next_v.y-side
			account(Vector2(ds,across).length(),ds)
		var displacement := p-point_before
		var rise := displacement.dot(along)*tan(pitch)+displacement.dot(Access.right(along))*tan(camber)
		suspension(tick,clampf((speed-initial)/tick,-11.,6.5),level-height_before-rise)
		var follow := 1.-exp(-tick*15.47)
		pitch = lerpf(pitch,road.pitch,follow)
		camber = lerpf(camber,road.camber,follow)
		if blocked:break
	if p.distance_squared_to(sample_at)>.224:
		sample_at = p
		texture = w.town.surface(p.x,p.y,level)
	var spring := 1.-exp(-dt*15.47)
	vibration = lerpf(vibration,(1.-grip)*.0174*smoothstep(.0,4.,absf(speed)),spring)
	w.position = Vector3(p.x,level,p.y)
	w.eye = level
	w.vel = (p-old)/dt
	if w.world.snowpack.marks.active:tracks(w,p,Access.forward(heading))
	else:track_at=Vector2.INF
	if rubber:rubber.stamp(w,self)
	if feedback:feedback.tick(self,dt)

func tracks(w:Walker,p:Vector2,d:Vector2) -> void:
	var marks := w.world.snowpack.marks
	var axle := p-d*road.axle
	if not track_at.is_finite() or axle.distance_squared_to(track_at)>5.:
		track_at = axle
		track_dir = d
		return
	if axle.distance_squared_to(track_at)<.00075:return
	if axle.distance_squared_to(marks.centre)<100.:
		# Paint each strip once along the axle's path. Continuous ribs and
		# alternate diagonal grooves remain visible in compacted snow.
		for side in [-road.track,road.track]:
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
	var wave := sin(travelled*5.31)+.671*sin(travelled*9.472)
	var ground_rot := Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,pitch+dive)
	ground_rot *= Basis(Vector3.BACK,camber+lean)
	var floor_point := w.position+Vector3.UP*(.0028+heave+wave*vibration*.723)
	var at := Transform3D(ground_rot,floor_point)
	if feedback:at = feedback.body(at)
	var inside := camera.frame(w,self,at,ground_rot,wave,dt)
	last_light = night
	body.pose(at,self,inside,maxf(maxf(night,w.town.streets.after_dark),wet*.178))
