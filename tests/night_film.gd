extends RefCounted
## Record normal walking, progressively dimmer streets and the two beams.
## Camera sight lines and starts are the only framing instructions.
const Frame:=1./30.
const Sites=preload("res://tests/car_impact_sites.gd")

func path(f,season:int)->void:
	var g=f.g
	var w:Walker=f.w
	f.sky(22.46,season)
	var eye:=Vector2(291.96,299.04)
	f.snap(eye)
	var lamp=g.town.lamp_halos
	lamp.step(w.cam.global_position,g.sky.night)
	var from:=Town.v2(lamp._source[int(lamp._rank[0].y)])
	var away:=from.direction_to(eye)
	var q:=from+away*2.85
	var yaw:=atan2(-away.x,-away.y)
	f.snap(q,yaw,-.675)
	w.cam.fov=65.
	f.hud.root.hide()
	g.personal_shadow.preview=true
	await f.wait_frames(17)
	var distance:=.0
	var count:=0
	var winter:=season==3
	f.begin("snow_walk" if winter else "lanterns")
	for i in (121 if winter else 179):
		var turn:=smoothstep(42.,122. if not winter else 154.,float(i))
		w.yaw=lerp_angle(yaw,-.746,turn)
		w.pitch=lerpf(-.693,-.413 if winter else -.149,turn)
		var heading:=lerp_angle(yaw+.37,-.748,smoothstep(.0,49.,float(i)))
		w.auto=Vector2(.0,-.69 if i<98 or not winter else .0).rotated(w.yaw-heading)
		w._process(Frame)
		await f.next()
		distance=maxf(q.distance_to(Town.v2(w.position)),distance)
		if g.personal_shadow.visible:count+=1
	f.end()
	f.test(distance>4. and count>=120,"walk beside a light on the avenue")
	print("Lamp walk season ",season," distance ",distance," silhouettes ",count)
	w.auto=Vector2.ZERO
	g.personal_shadow.preview=false

func square(f)->void:
	f.sky(20.96,2,1)
	var q:=Vector2(21.61,-229.336)
	f.snap(q)
	var w:Walker=f.w
	# Point toward a group at the actual evening candy stall.
	var center:=Vector2.ZERO
	var visitors:=0
	for a in f.p.visible_people:
		if a.off or a.role not in ["vendor","customer"] or a.xz.distance_squared_to(q)>100.:continue
		center+=a.xz
		visitors+=1
	if visitors<2:
		f.test(false,"open candy shop")
		return
	center/=visitors
	var delta:=center-q
	var right:=delta.normalized().orthogonal()
	var target:=Vector3(center.x,f.p.height(center)+.744,center.y)
	f.stand(q,target)
	w.cam.fov=52.
	f.hud.root.hide()
	await f.wait_frames(14)
	f.begin("vestibule")
	for i in 129:
		var r:=float(i)/128.
		f.stand(q+right*(1.9*r)-delta.normalized()*.351*r,target)
		await f.next()
	f.end()

func beams(f)->void:
	var g=f.g
	var w:Walker=f.w
	f.sky(22.17)
	g.outing.reset()
	w.active=true
	w.auto=Vector2.ZERO
	f.hud.root.hide()
	await f.wait_frames(8)
	var car=g.outing.drive
	var shot:=Sites.find(w,"tree")
	if not Sites.place(g,shot,car.DRIVER):
		f.test(false,"night drive location")
		return
	w.active=true
	car.speed=.0
	car.rpm=891.
	car.update_pose(w,Frame,g.sky.night)
	await f.wait_frames(9)
	f.begin("headlights")
	var start:=w.position
	var distance:=.0
	for i in 94:
		w.auto=Vector2(.0,-.49 if distance<2.977 and i<48 else .0)
		g.outing.movement(Frame)
		await f.next()
		distance=start.distance_to(w.position)
	f.end()
	f.test(car.body.headlights[0].shadow_enabled and car.body.headlights[1].shadow_enabled,"headlight maps")
	print("Evening headlights ",distance," m")
	g.outing.reset()

func run(f)->void:
	await path(f,1)
	await square(f)
	await path(f,3)
	await beams(f)
	f.g.personal_shadow.preview=false
	f.w.cam.fov=f.w.fov
