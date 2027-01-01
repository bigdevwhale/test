extends RefCounted
## One reversible motion drives the door, exterior actor, driver's hands,
## camera and sound. No player transform is blended through the bodywork.
const DURATION := 1.65
var active := false
var handoff := false
var pause := .0
var outward := false
var progress := 1.
var room := 1.
var _end := Transform3D.IDENTITY
var _eye := Transform3D.IDENTITY
var _fov := 68.
var _outside := 1.

func clearance(w:Walker,car) -> float:
	var at:Transform3D = car.body.global_transform
	var width:float = car.spec.size.y
	var radius:=1.47 if car.spec.group==37 else 1.27
	var sweep:float=radius*sin(car.body.door_angle)
	var fraction := 1.
	car.road.origin = Vector2.INF
	# Trace the swing of the door at the latch and in the middle. An
	# adjacent vehicle, rail or wall shortens the swing in a tight bay.
	for z:float in [-.51,-.14,.28,.59]:
		var inner := at*Vector3(-width,.73,z)
		var outer := at*Vector3(-width-sweep,.73,z)
		fraction = minf(fraction,car.road.camera_clearance(w,inner,outer,.071))
		for person:Vector3 in car.road.people:
			var delta:=Vector2(person.x,person.y)-Town.v2(inner)
			var ray:=Town.v2(outer-inner).normalized()
			if absf(delta.cross(ray))<person.z+.09 and delta.dot(ray)>.0:
				fraction=minf(fraction,(delta.dot(ray)-person.z)/sweep)
		for driver in car.road.vehicles:
			if not driver.online:continue
			for i in 5:
				var p := Town.v2(inner.lerp(outer,(i+1)*.2))
				if car.Access.solid_distance(p-driver.position,driver.ahead,driver.half,1.27 if driver.group==2 else .936)<.18*.18:
					fraction=minf(fraction,i*.2)
					break
	# The handle moves in a circular arc. A linear fraction of the full
	# angle would sweep beyond the distance available in a narrow space.
	return clampf(asin(clampf(fraction,.0,1.)*sweep/radius)/car.body.door_angle,.0,1.)

func start(w:Walker,car,fx,leaving:=false,view:=Transform3D.IDENTITY) -> void:
	active = true
	outward = leaving
	_end = w.cam.global_transform
	_eye = view if leaving else _end
	_fov = w.cam.fov
	room = clearance(w,car)
	handoff = not outward and room>=.67 and car.garage.transfer
	pause = .0
	progress = 1. if outward or handoff else .0
	_outside = 1. if car.view_mode!=car.DRIVER else .0
	car.seated = leaving or room<.67
	if leaving:
		fx.engine_off()
		if room<.67 and _outside>.0:
			var at:Transform3D=car.body.global_transform
			_eye=Transform3D(at.basis*Basis(Vector3.RIGHT,-.175),at*car.body.eye())
	else:
		car.update_pose(w,.0,car.last_light)
		_eye=w.cam.global_transform
	fx.door_wait=-1.
	display(w,car)

func cancel(w:Walker,car) -> void:
	if not active:return
	progress = .0 if outward else 1.
	car.seated = not outward
	active = false
	handoff = false
	pause = .0
	if outward:car.body.exit_view(false)
	car.body.door(.0,progress)
	if outward:
		w.cam.global_transform = _end
		w.cam.near = car.foot_near
		w.cam.fov = w.fov
		w.yaw = atan2(_end.basis.z.x,_end.basis.z.z)
		w.pitch = asin(clampf(-_end.basis.z.y,-1.,1.))
	else:car.update_pose(w,.0,car.last_light)

func step(w:Walker,car,fx,dt:float) -> void:
	if not active:return
	var previous := progress
	var length := DURATION if room>=.67 else .73
	if handoff:
		# The previous driver steps clear of the door before the next
		# driver reaches for the handle. Keep the shot on both actors.
		if progress>.0:progress = move_toward(progress,.0,dt/1.36)
		else:
			pause += dt
			if pause>=.55:handoff=false
	else:progress = move_toward(progress,.0 if outward else 1.,dt/length)
	if outward or handoff:
		if previous>.94 and progress<=.94:fx.play("open",-14.3)
		if previous>.08 and progress<=.08:fx.play("door",-15.8,.966)
	else:
		if previous<.08 and progress>=.08:fx.play("open",-14.3)
		if previous<.92 and progress>=.92:fx.engine_on(car.spec.note)
	car.seated = not handoff and progress>=.62 if room>=.67 else not outward
	if not outward:
		car.update_pose(w,dt,car.last_light)
		_eye = w.cam.global_transform
	display(w,car)
	if (outward and progress<=.0) or (not outward and not handoff and progress>=1.):cancel(w,car)

func display(w:Walker,car) -> void:
	var p := progress
	var amount := smoothstep(.08,.42,p)*(1.-smoothstep(.64,.94,p))
	if outward:car.body.exit_view(room<.67 or (_outside==.0 and p>=.58))
	car.body.door(amount*room,.0 if handoff else p)
	var at:Transform3D = car.body.global_transform
	var eye := _eye
	var fov := _fov
	if room>=.67 and (handoff or _outside>.0 or p<.58):
		# The camera travels around the rear quarter, never through the
		# passenger compartment. Match the regular chase framing at the end.
		var lens:Vector3 = at*Vector3(-3.87-.46*p,1.64+.51*p,1.41+1.97*p)
		var aim:Vector3 = at*Vector3(-.84+.49*p,.92+.08*p,.12-.23*p)
		var anchor:Vector3 = at*Vector3(.0,1.046,.0)
		var available:float=car.road.camera_clearance(w,anchor,lens)
		lens=anchor.lerp(lens,available)
		lens.y+=smoothstep(.0,.68,1.-available)*2.51
		lens.y=maxf(lens.y,w.world.ground(lens.x,lens.z)+.49)
		var shot:=Transform3D(Basis.looking_at(aim-lens,Vector3.UP),lens)
		var blend:=.0 if handoff else smoothstep(.54,1.,p)*_outside
		eye = shot.interpolate_with(_eye,blend)
		fov = lerpf(47.+7.*p,_fov,blend)
	elif _outside==.0 or room<.67:
		# Look across the sill both when getting in and when getting out.
		# Tight spaces use the cabin view to avoid clipping a neighbour.
		var t:=1.-smoothstep(.32 if room<.67 else .58,1.,p)
		if outward:t*=1.-smoothstep(.19,1.08,absf(car.look))
		eye.origin+=at.basis*Vector3(-.114*t,.056*t,.038*t)
		eye.basis=eye.basis*Basis.from_euler(Vector3(-.128*t,.622*t,-.057*t))
	if outward and p<.19 and room>=.67 and (at.affine_inverse()*_end.origin).x<-.966:
		var step_out := 1.-smoothstep(.0,.19,p)
		eye=eye.interpolate_with(_end,step_out)
		fov=lerpf(fov,w.fov,step_out)
	w.cam.near = .034 if car.body.inside else car.foot_near
	w.cam.global_transform = eye
	w.cam.fov = fov
	w.yaw = atan2(eye.basis.z.x,eye.basis.z.z)
	w.pitch = asin(clampf(-eye.basis.z.y,-1.,1.))
