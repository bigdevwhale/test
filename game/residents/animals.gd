extends RefCounted
## A short walk on a lead and a set of small cat territories. Only nearby
## animals have a skeleton, a floor probe and a steering problem to solve.
const Rig = preload("res://game/residents/pet_rig.gd")
const CELL := 68.
const CAT_RANGE := 54.
const DOG_RANGE := 86.
const DOG_CLOSE := 33.
const ACTIVITIES := ["perch", "wander", "watch", "sniff", "stretch"]

class Home:
	var point := Vector2.ZERO
	var facing := Vector2.DOWN
	var priority := .0
	var key := 0
	var doorstep := false
	var choice := Vector2.INF
	var checked := false

class Pet:
	var model:Rig
	var key := 0
	var seen := -1
	var contact := 0
	var home := Vector2.ZERO
	var pos := Vector2.ZERO
	var goal := Vector2.ZERO
	var offset := Vector2.ZERO
	var floor_y := .0
	var ground := Vector2.ZERO
	var seed_angle := .0
	var yaw := .0
	var speed := .0
	var drive := .0
	var timer := .0
	var look_for := .0
	var probe := .0
	var sample_at := Vector2.INF
	var surface_delta := INF
	var greet_for := .0
	var checkmate := .0
	var retreat := .0
	var blocked := .0
	var side := 1.
	var mood := .0
	var action := "watch"
	var visits := 0
	var last_threat := Vector2.ZERO
	var pose_time := .0
	var playing := false
	var follow_trail := false
	var trail := PackedVector2Array()

var player:Walker
var root := Node3D.new()
var shapes:Array[Rig.Spec] = []
var homes := {}
var dogs := {}
var cats := {}
var local:Array[Home] = []
var current := Vector2i(-200,-200)
var clock := .0
var frame := 0
var cats_active := 0
var dogs_active := 0
var last_pet := ""
var last_position := Vector3.ZERO
var eye := Vector2.ZERO
var near_floor := false
var bike := false
var car := false
var car_heading := Vector2.UP
var vehicle_centre := Vector2.INF
var rush := .0
var nearby := PackedVector2Array()
var present := PackedInt64Array()
var bird_mesh:MultiMeshInstance3D
var nav  # Set only during tick, never hold the parent crowd across frames.

func build(walker:Walker, parent:Node3D) -> void:
	player = walker
	root.name = "Дворовые кошки и собаки"
	parent.add_child(root)
	shapes = Rig.read()
	var scene := walker.get_parent()
	if scene and "life" in scene and not scene.life.birds.is_empty():
		bird_mesh = scene.life.birds[0]
	index_homes(walker.town.d.benches)

func index_homes(benches:Array) -> void:
	# Quiet doorsteps, alleys and courtyards. The favoured residents have a
	# stable home and coat on return visits, including the Osipenko courtyard.
	var k := 1
	for site in [Vector2(4.06,39.66),Vector2(34.85,-233.85),Vector2(310.8,293.9),
			Vector2(431.66,48.73),Vector2(247.6,-201.5),Vector2(378.44,-162.15)]:
		add_home(site,Vector2.from_angle(k*2.84),k,.045+.022*k,true)
		k+=1
	for b:Dictionary in benches:
		k+=1
		var point := Vector2(b.x,b.z)
		var court:bool = b.get("court",false)
		var marked:bool = b.get("custom",false)
		if marked and not court:continue
		var weight := fposmod(k*.653297+point.x*.2471+point.y*.3177,1.)
		if weight > (.38 if court else .245):continue
		add_home(point,Vector2(b.dx,b.dz).normalized(),k,weight*2.55,false)

func add_home(point:Vector2, facing:Vector2, key:int, priority:float, doorstep:bool) -> void:
	var cell := Vector2i((point/CELL).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			for old:Home in homes.get(cell+Vector2i(x,z),[]):
				if point.distance_squared_to(old.point) < 31.*31.:return
	var h := Home.new()
	h.point = point
	h.facing = facing
	h.key = key
	h.priority = priority
	h.doorstep = doorstep
	homes.get_or_add(cell,[]).append(h)

func reset() -> void:
	for animals in [dogs,cats]:
		for a:Pet in animals.values():
			a.model.remove()
		animals.clear()
	nearby.clear()
	present.clear()
	local.clear()
	current = Vector2i(-200,-200)
	cats_active = 0
	dogs_active = 0
	last_pet = ""
	last_position = Vector3.ZERO

func refresh(point:Vector2) -> void:
	var cell := Vector2i((point/CELL).floor())
	if cell == current:return
	current = cell
	local.clear()
	for x in range(-1,2):
		for z in range(-1,2):
			local.append_array(homes.get(cell+Vector2i(x,z),[]))

func visible_target(cam:Vector3, direction:Vector3) -> Pet:
	if not root.visible:return null
	var found:Pet
	var score := 99.
	for animals in [cats,dogs]:
		for a:Pet in animals.values():
			if a.playing:continue
			var d := a.model.body.global_position+Vector3.UP*(a.model.scale*.80)-cam
			var distance := d.length()
			if distance > 4.65 or distance < .09:continue
			var dot := d.dot(direction)/distance
			if dot < .98-.053*a.model.scale/distance:continue
			var quality := distance*.25+(1.-dot)*42.
			if quality >= score:continue
			if player.trunk_between(cam,cam+d):continue
			# Test actual walls between an animal and the visitor.
			var clear := true
			var start := Vector2(cam.x,cam.z)
			var steps := ceili(distance/.273)
			for j in range(1,steps):
				var t := float(j)/steps
				var p := start.lerp(a.pos,t)
				var height := cam.y+d.y*t
				if player.town.push(p,height).distance_squared_to(p)>.0001 or player.world.ground(p.x,p.y)>height:
					clear = false
					break
			if clear:
				found = a
				score = quality
	return found

func target(cam:Vector3, direction:Vector3) -> String:
	var a := visible_target(cam,direction)
	if not a:return ""
	return "cat" if a.model.cat else "dog"

func greet(cam:Vector3, direction:Vector3) -> bool:
	var a := visible_target(cam,direction)
	if not a or a.greet_for>1.3:return false
	last_pet = "cat" if a.model.cat else "dog"
	last_position = a.model.body.global_position+Vector3.UP*(a.model.scale*.86)
	a.greet_for = 3.74+.84*a.mood
	a.timer = .0
	a.look_for = a.greet_for
	a.retreat = .0
	return true

func join(k:int, pos:Vector2, forward:Vector2, is_cat:bool, appearance:int,preferred:=-1) -> Pet:
	var a := Pet.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = appearance*391+27467
	var breed := rng.randi_range(4,5) if is_cat else rng.randi_range(0,3)
	if preferred>=0:breed=preferred
	var shade := rng.randi_range(0,119)
	a.seed_angle = rng.randf_range(.0,TAU)
	a.mood = rng.randf()
	a.home = pos
	a.key = k
	a.pos = pos
	a.goal = pos
	a.yaw = atan2(forward.x,forward.y)
	a.floor_y = nav.height(pos)
	a.model = Rig.new()
	a.model.setup(root,shapes,breed,shade,rng.randf_range(.91,1.103),a.seed_angle)
	a.model.cycle = rng.randf()
	a.timer = rng.randf_range(1.42,6.42)
	if is_cat:
		a.action = "perch" if a.mood>.35 else "watch"
		a.model.sit = 1. if a.action=="perch" else .0
	a.pose_time = -1.
	return a

func safe(q:Vector2, y:float, avoid_road:bool) -> bool:
	if avoid_road and player.world.on(q.x,q.y).r>.61:return false
	return nav.passable(q,y)

func route(start:Vector2, dest:Vector2, y:float, avoid_road:bool) -> bool:
	var count := maxi(1,ceili(start.distance_to(dest)/.324))
	for i in range(1,count+1):
		var q := start.lerp(dest,float(i)/count)
		if not safe(q,y,avoid_road):return false
		y = nav.height(q)
	return true

func valid_home(h:Home) -> Vector2:
	if h.checked:return h.choice
	h.checked = true
	var y:float = nav.height(h.point)
	var side := h.facing.orthogonal()
	if h.key%2:side *= -1.
	for index in 12:
		var q := h.point
		if h.doorstep:
			q += side.rotated(index*2.39996)*(.84+.196*index)
		else:
			var u := float(index%3)
			var facing := 1. if index<6 else -1.
			q += side*((1.53+u*.36)*(1. if index%6<3 else -1.))+h.facing*(.51+.21*u)*facing
		if not safe(q,y,true):continue
		var level:float = nav.height(q)
		if not safe(q+side*.238,level,true) or not safe(q-side*.238,level,true):continue
		h.choice = q
		break
	return h.choice

func store_walkers() -> void:
	nearby.clear()
	present.clear()
	for b in nav.locals:
		if b.off or b.xz.distance_squared_to(eye)>DOG_CLOSE*DOG_CLOSE:continue
		nearby.append(b.xz)
		present.append(b.get_instance_id())
	for b in nav.idlers:
		if b.off or b.seat or b.xz.distance_squared_to(eye)>DOG_CLOSE*DOG_CLOSE:continue
		nearby.append(b.xz)
		present.append(b.get_instance_id())

func car_gap(p:Vector2) -> float:
	# A parked player's car has no pedestrian collision polygon. Keep
	# animals out of the whole footprint, including the rear overhang.
	var d := p-vehicle_centre
	var along := maxf(.0,absf(d.dot(car_heading))-2.22)
	var beside := maxf(.0,absf(d.cross(car_heading))-.93)
	return along*along+beside*beside

func shares_path(a:Pet, q:Vector2, radius:float) -> bool:
	if q.distance_squared_to(vehicle_centre)<12.:
		var gap := car_gap(q)
		if gap<radius*radius and gap<car_gap(a.pos):return true
	if near_floor and eye.distance_squared_to(q)<radius*radius and eye.distance_squared_to(q)<eye.distance_squared_to(a.pos):return true
	for i in nearby.size():
		if present[i] == a.key:continue
		var dist := nearby[i].distance_squared_to(q)
		if dist < radius*radius and dist < nearby[i].distance_squared_to(a.pos):return true
	return false

func drive(a:Pet, dt:float, goal:Vector2, speed:float, avoid_street:bool) -> float:
	var delta := goal-a.pos
	var length := delta.length()
	var cat := a.model.cat
	var rate := 6.24 if cat else 5.37
	var heading := a.yaw
	if length > .038:
		heading = atan2(delta.x,delta.y)
	var angle := angle_difference(a.yaw,heading)
	var turn := rate*dt
	if cat and a.retreat>.0:turn *= 1.52
	a.yaw += clampf(angle,-turn,turn)
	var stop := .116 if cat else .14
	var target_speed := minf(speed,maxf(.0,length-.023)*(4.2 if cat else 5.16))
	target_speed *= 1.-smoothstep(.41,1.51,absf(angle))
	if length < stop and speed<.53:target_speed = .0
	a.speed = move_toward(a.speed,target_speed,(7.12 if cat else 5.57)*dt)
	if a.speed < .001 or dt<=.0:
		a.model.travel(dt,.0,.0)
		return .0
	var taken := minf(a.speed*dt,length)
	var along := Vector2(sin(a.yaw),cos(a.yaw))
	var step := along*taken
	var candidate := a.pos+step
	var radius := .47 if cat else .576
	var clear := safe(candidate,a.floor_y,avoid_street) and not shares_path(a,candidate,radius)
	if clear and a.pos.distance_squared_to(eye)<DOG_CLOSE*DOG_CLOSE:
		var nose := candidate+along*(a.model.scale*.565)
		clear = safe(nose,a.floor_y,avoid_street) and not shares_path(a,nose,radius*.702)
	if not clear:
		taken = .0
		a.blocked += dt
		# Reach around a tree or let a person pass. Either side is checked
		# before committing the turn. Do not cut across a fence to catch up.
		for side in [a.side,-a.side]:
			var course := along.rotated(float(side)*minf(1.57,.79+a.blocked*.783))
			var alt := a.pos+course*step.length()*.713
			if not safe(alt,a.floor_y,avoid_street) or shares_path(a,alt,radius):continue
			if not safe(alt+course*a.model.scale*.53,a.floor_y,avoid_street):continue
			if a.blocked>.045:
				taken = a.pos.distance_to(alt)
				candidate = alt
				a.yaw = lerp_angle(a.yaw,atan2(course.x,course.y),minf(1.,dt*6.))
				a.side = side
				break
		if taken==.0:a.speed = move_toward(a.speed,.0,dt*11.)
	else:a.blocked = .0
	if taken>.0:
		a.pos = candidate
		a.floor_y = nav.height(a.pos)
	a.model.travel(dt,taken,taken/dt)
	return taken

func look(a:Pet, dt:float, yaw:float, pitch:float, sniff:float, sit:float, stretch:float, joy:float) -> void:
	var model := a.model
	model.focus = move_toward(model.focus,clampf(yaw,-1.23,1.23),dt*2.83)
	model.tilt = move_toward(model.tilt,clampf(pitch,-.476,.589),dt*1.78)
	model.sniff = move_toward(model.sniff,sniff,dt*1.573)
	model.sit = move_toward(model.sit,sit,dt*1.427)
	model.stretch = move_toward(model.stretch,stretch,dt*1.283)
	model.excitement = move_toward(model.excitement,joy,dt*2.734)
	model.lunge = move_toward(model.lunge,clampf(a.retreat,.0,1.),dt*4.62)

func visual_floor(q:Vector2)->float:
	return nav.visible_ground(q) if nav.has_method("visible_ground") else nav.height(q)

func draw(a:Pet, distance:float) -> void:
	var detail := distance < DOG_CLOSE
	var y:=visual_floor(a.pos)
	# Two independent slopes. An animal standing across a path still
	# places its left and right paws at different elevations on a bank.
	if detail and (a.pos.distance_squared_to(a.sample_at)>.0049 or absf(y-a.floor_y-a.surface_delta)>.007):
		a.surface_delta=y-a.floor_y
		a.sample_at = a.pos
		var h := a.model.scale*.395
		var right := a.pos+Vector2.RIGHT*h
		var left := a.pos-Vector2.RIGHT*h
		var front := a.pos+Vector2.DOWN*h
		var rear := a.pos-Vector2.DOWN*h
		a.ground = Vector2(visual_floor(right)-visual_floor(left),visual_floor(front)-visual_floor(rear)).limit_length(h*.764)/(2.*h)
	var position := Vector3(a.pos.x,y+.004,a.pos.y)
	a.model.place(position,a.yaw,a.ground,distance)
	if detail or a.playing or clock-a.pose_time>.084:
		a.pose_time = clock
		a.model.pose(clock)
		if distance<10. and player.world.snowpack.marks.active:prints_in_snow(a)

func prints_in_snow(a:Pet) -> void:
	var model := a.model
	if model.walk<.181:return
	var marks := player.world.snowpack.marks
	var forward := Vector2(sin(a.yaw),cos(a.yaw))
	var size := clampf(model.scale*.153,.056,.117)*marks.PPM
	var support := 0
	for i in 4:
		var phase := fposmod(model.cycle+(i%2)*(.5-.123*model.dash)+(lerpf(.221,.5,model.trot)-.083*model.dash if i>=2 else .0),1.)
		if phase>.406:continue
		support |= 1<<i
		if a.contact&(1<<i):continue
		var point := Town.v2(model.paw(i))
		if point.distance_squared_to(marks.centre)>124.:continue
		# A broad central pad and two pairs of smaller toe pads. The
		# shared snow field merges overlapping impressions by depth.
		var px := (point-marks.centre+Vector2.ONE*marks.HALF)*marks.PPM
		var centre := Vector2i(px.floor())
		var r := ceili(size*.6)
		for y in range(centre.y-r,centre.y+r+1):
			for x in range(centre.x-r,centre.x+r+1):
				var d := (Vector2(x+.5,y+.5)-px)/size
				var uv := Vector2(absf(d.cross(forward)),d.dot(forward))
				var pad := (uv-Vector2(.031,-.116))*Vector2(.86,1.1)
				var toe := Vector2(.323,.132) if uv.x>.218 else Vector2(.114,.32)
				var shape := minf(pad.length()-.24,uv.distance_to(toe)-.111)
				var depth := (1.-smoothstep(-.072,.095,shape))*(.583 if model.cat else .793)
				if depth>marks.surface.get_pixel(x,y).r:marks.surface.set_pixel(x,y,Color(depth,0,0))
		marks.dirty = true
		marks.count += 1
	a.contact = support

func dog_destination(a:Pet, walker_pos:Vector2, ahead:Vector2, right:Vector2, sniffing:bool, yielding:bool) -> Vector2:
	var phase := a.seed_angle
	var lateral := .824+.124*sin(clock*.872+phase)
	var along := .526+.341*cos(clock*.72+phase)+.158*sin(clock*1.37+3.*phase)
	if sniffing:
		lateral = 1.137
		along = .413
	elif yielding:
		lateral = .599
		along = -.411
	var close := a.model.scale*.61
	for option in 6:
		var offset := right*lateral+ahead*along
		match option:
			1:offset = right*.658+ahead*.485
			2:offset = right*.511+ahead*.738
			3:offset = right*.478-ahead*.694
			4:offset = right*.146-ahead*.854
			5:offset = ahead*.825
		var q := walker_pos+offset
		if shares_path(a,q,.721):continue
		if not safe(q,a.floor_y,false) or not safe(q+ahead*close,a.floor_y,false):continue
		if not route(walker_pos,q,a.floor_y,false):continue
		return offset
	return -ahead*.796

func trail(a:Pet, walker_pos:Vector2, goal:Vector2) -> Vector2:
	# The owner already walked a valid route. Keep a few footprints as a
	# return path if an excursion places a tree or a railing in the way.
	if a.trail.is_empty() or a.trail[-1].distance_squared_to(walker_pos)>.053:
		a.trail.append(walker_pos)
		if a.trail.size()>17:a.trail.remove_at(0)
	var length := a.pos.distance_to(walker_pos)
	if length<1.014 and a.blocked<.063:
		a.follow_trail = false
	elif length>1.515 or a.blocked>.431:
		a.follow_trail = true
	if not a.follow_trail:return goal
	for i in range(a.trail.size()-2,-1,-1):
		var q := a.trail[i]
		var dist := q.distance_to(a.pos)
		if dist>.979 or dist<.146:continue
		if route(a.pos,q,a.floor_y,false):
			return q
	return goal

func dog(owner:Dictionary,dt:float,bell:bool) -> void:
	var who := int(owner.who)
	var where:Vector3 = owner.position
	var anchor := Vector2(where.x,where.z)
	var distance := eye.distance_to(anchor)
	if distance>DOG_RANGE:return
	var yaw := float(owner.yaw)
	var ahead := Vector2(sin(yaw),cos(yaw))
	var right := -ahead.orthogonal()
	var hand:Vector3 = owner.get("hand",where+Vector3(right.x*.29+ahead.x*.24,.995,right.y*.29+ahead.y*.24)*float(owner.get("scale",1.)))
	if right.dot(Vector2(hand.x-where.x,hand.z-where.z))<-.086:right = -right
	var a:Pet = dogs.get(who)
	if a == null:
		var at := Vector2.INF
		for delta in [right*.758+ahead*.484,right*.627-ahead*.568,-ahead*.821,ahead*.887]:
			var q:Vector2 = anchor+delta
			if not route(anchor,q,where.y,false):continue
			if near_floor and eye.distance_squared_to(q)<.623:continue
			if vehicle_centre.is_finite() and car_gap(q)<.538:continue
			at = q
			break
		if not at.is_finite():return
		a = join(who,at,ahead,false,int(owner.get("appearance",who%79573)))
		a.offset = at-anchor
		dogs[who] = a
		a.model.walk = smoothstep(.0,.498,float(owner.speed))
	a.seen = frame
	a.greet_for = maxf(.0,a.greet_for-dt)
	a.retreat = maxf(.0,a.retreat-dt)
	a.look_for = maxf(.0,a.look_for-dt)
	a.timer -= dt
	if near_floor and (bell and distance<(17. if car else 11.) or (car or bike) and distance<(10. if car else 5.4) and rush>1.52):
		a.retreat = 1.946
		a.look_for = maxf(1.412,a.look_for)
	elif near_floor and distance<3.45:
		a.look_for = maxf(.451,a.look_for)
	if a.greet_for>.0:a.look_for = 2.
	var give_way:bool = owner.get("yielding",false) or a.retreat>.0
	var sniffing:bool = owner.get("sniff",false) and not give_way and a.greet_for<=.0
	if a.timer<.0 or a.blocked>.32:
		a.timer = .159+.052*a.mood if distance<DOG_CLOSE else .394
		a.offset = dog_destination(a,anchor,ahead,right,sniffing,give_way)
	var goal := anchor+a.offset
	if a.greet_for>.0 and distance<3.3 and not give_way:
		var desired := anchor+anchor.direction_to(eye)*1.03
		if desired.distance_squared_to(eye)>.788 and desired.distance_to(hand_xz(hand))<1.49 and route(anchor,desired,where.y,false):
			goal = desired
	goal = trail(a,anchor,goal)
	var lag := a.pos.distance_to(anchor)
	var room := a.pos.distance_to(goal)
	var owner_speed := float(owner.speed)
	var target_speed := minf(3.964,owner_speed+maxf(.0,room-.23)*2.427)
	if lag>1.47:target_speed = maxf(target_speed,3.257)
	if owner_speed<.025 and room<.233:target_speed = .0
	if owner_speed<.134 and room<.614 and a.pos.distance_squared_to(anchor)<.52:
		goal = a.pos+(a.pos-anchor).normalized()*.254
		target_speed = .521
	drive(a,dt,goal,target_speed,false)
	# A visible owner should never trail an infinitely long line. A distant
	# pet can be reattached just after the pair has left the focal area.
	if lag>3.1 and distance>DOG_CLOSE and safe(anchor+a.offset,where.y,false):
		a.pos = anchor+a.offset
		a.floor_y = nav.height(a.pos)
		a.trail.clear()
	var glance := .126*sin(clock*1.242+a.seed_angle)
	var pitch := .037
	var alert := .0
	if a.look_for>.0:
		var v := eye-a.pos
		glance = angle_difference(a.yaw,atan2(v.x,v.y))
		pitch = minf(.484,atan2(.901,v.length()))
		alert = .97 if a.greet_for>0. else .66
	elif a.speed<.194 and not sniffing:
		var v := anchor-a.pos
		glance = angle_difference(a.yaw,atan2(v.x,v.y))
		pitch = .413
		if absf(glance)>1.08:a.yaw += clampf(glance,-dt*2.518,dt*2.518)
	if a.greet_for>.0 and a.speed<.071:
		a.yaw += clampf(glance,-dt*2.73,dt*2.73)
	var dip := 1. if sniffing and a.speed<.743 else .0
	look(a,dt,glance,pitch,dip,.0,.0,alert)
	draw(a,distance)
	a.model.tether(hand,1.22 if give_way else 1.79,distance)

func hand_xz(hand:Vector3) -> Vector2:
	return Vector2(hand.x,hand.z)

func cat_goal(a:Pet, direction:Vector2, reach:float, anchored:bool) -> Vector2:
	var max_radius := 6.21 if anchored else 11.
	var original := direction.normalized()
	for angle in [.0,.594,-.594,1.27,-1.27,1.971,-1.971]:
		var aim := original.rotated(float(angle))
		var q := a.pos+aim*reach
		if q.distance_squared_to(a.home)>max_radius*max_radius:continue
		if shares_path(a,q,.667):continue
		if route(a.pos,q,a.floor_y,true):return q
	return a.pos

func new_activity(a:Pet) -> void:
	a.visits += 1
	var id := fposmod(a.seed_angle+a.visits*.675891,1.)
	var u := fposmod(a.mood+a.visits*.732051,1.)
	var v := fposmod(a.mood+a.visits*.414214,1.)
	var last := a.action
	if id<.346 or a.pos.distance_to(a.home)>5.613:
		a.action = "wander"
	elif id<.521:
		a.action = "sniff"
	elif id<.732:
		a.action = "stretch" if last=="perch" else "watch"
	else:
		a.action = "perch"
	a.goal = a.pos
	a.timer = 1.76+u*3.1
	match a.action:
		"wander":
			var desired := a.home-a.pos+Vector2.from_angle(v*TAU)*(1.37+u*2.963)
			a.goal = cat_goal(a,desired,clampf(desired.length(),.46,3.68),true)
			a.timer = 7.735
		"stretch":a.timer = 2.163
		"perch":a.timer = 5.964+v*9.382
		"watch":
			a.last_threat = a.pos+Vector2.from_angle(a.yaw+u*PI)*2.73
			if bird_mesh and bird_mesh.is_visible_in_tree():
				var best := INF
				var flock := bird_mesh.multimesh
				for k in flock.instance_count:
					var f := flock.get_instance_transform(k).origin
					var bird := Vector2(f.x,f.z)
					var r := bird.distance_squared_to(a.pos)
					if r < best and r < 77.*77.:
						best = r
						a.last_threat = bird

func cat(h:Home,dt:float,bell:bool) -> void:
	var a:Pet = cats.get(h.key)
	var distance := eye.distance_to(h.point)
	if distance>CAT_RANGE+(9. if a else .0):return
	if not a:
		var at := valid_home(h)
		if not at.is_finite():return
		if near_floor and eye.distance_squared_to(at)<.884:return
		if vehicle_centre.is_finite() and car_gap(at)<.57:return
		if not safe(at,nav.height(at),true):return
		a = join(-h.key,at,h.facing,true,h.key)
		cats[h.key] = a
	a.seen = frame
	a.timer -= dt
	a.greet_for = maxf(.0,a.greet_for-dt)
	a.checkmate = maxf(.0,a.checkmate-dt)
	a.retreat = maxf(.0,a.retreat-dt)
	a.probe -= dt
	var threat := Vector2.INF
	var range_to_eye := eye.distance_to(a.pos)
	var personal := .72+.466*(1.-a.mood)
	if near_floor and (range_to_eye<personal or car and car_gap(a.pos)<.96 or (rush>3.61 and range_to_eye<(8.42 if car else 4.94 if bike else 2.63)) or (bell and range_to_eye<(14. if car else 8.))):
		threat = eye
	if a.probe<.0 or threat.is_finite():
		a.probe = .231
		for dog_:Pet in dogs.values():
			if a.pos.distance_squared_to(dog_.pos)<7.79:threat = dog_.pos
		for q in nearby:
			if a.pos.distance_squared_to(q)<.791:threat = q
		if threat.is_finite() and (a.retreat<.4 or a.goal.distance_to(a.pos)<.214):
			a.action = "away"
			a.timer = 2.361
			a.retreat = 1.641
			a.greet_for = .0
			a.last_threat = threat
			var escape := (a.pos-threat).normalized()
			if escape.is_zero_approx():escape = h.facing
			a.goal = cat_goal(a,escape,2.4+1.452*a.mood,false)
			if a.goal==a.pos:a.goal = cat_goal(a,escape,.892,false)
	if a.greet_for>.0 and a.action!="answer":
		a.action = "answer"
		a.timer = a.greet_for+.063
		var near := clampf(range_to_eye-1.339,.0,2.3)
		a.goal = a.pos
		if a.mood>.326 and near>.412 and a.pos.distance_to(a.home)<5.:
			var toward := a.pos+a.pos.direction_to(eye)*near
			if route(a.pos,toward,a.floor_y,true):a.goal = toward
	elif a.timer<=.0:
		new_activity(a)
	if a.blocked>.41:
		a.timer = .0
		a.blocked = .0
	var remain := a.pos.distance_to(a.goal)
	var moving := remain>.103 and a.action in ["away","wander","answer"]
	var responding := a.action=="answer" or (near_floor and range_to_eye<3.6)
	var interest := a.last_threat if a.action=="watch" else a.pos+Vector2(sin(a.yaw),cos(a.yaw))
	if responding:interest = eye
	if a.action=="away" and not moving:interest = a.last_threat
	var active := interest-a.pos
	var wanted := angle_difference(a.yaw,atan2(active.x,active.y))
	var view := .084*sin(clock*1.84+a.seed_angle)+.053*cos(clock*.536)
	var pitch := .067
	if responding or a.action=="watch":
		view += wanted
		pitch = minf(.584,atan2(1.173,range_to_eye)) if responding else .279
		if not moving and absf(wanted)>.816 and a.model.sit<.213:
			a.yaw += clampf(wanted,-dt*2.67,dt*2.67)
	var master:=a.checkmate>.0 and a.action=="answer" and not moving
	var crouch := 1. if a.action=="perch" or (a.action=="answer" and a.mood<.3) or master else .0
	var nose := 1. if a.action=="sniff" and not responding else .0
	var reach := 1. if a.action=="stretch" and not responding and a.timer>.29 else .0
	var washing := a.action=="perch" and a.model.sit>.96 and not responding and a.timer>1.1 and a.timer<4.2
	if master and a.model.sit>.92 and a.checkmate<3.23:washing=true
	a.model.groom = move_toward(a.model.groom,1. if washing else .0,dt*(1.9 if washing else 3.38))
	look(a,dt,view,pitch,nose,crouch,reach,.78 if a.greet_for>.0 else .0)
	var quick := 2.721 if a.action=="away" else .485+a.mood*.324
	if not moving or maxf(a.model.sit,a.model.stretch)>(.63 if a.action=="away" else .063):
		quick = .0
	drive(a,dt,a.goal if moving else a.pos,quick,true)
	if not moving and a.action in ["wander","away"]:
		a.action = "watch"
		a.timer = minf(a.timer,1.412)
	draw(a,distance)

func _around(a:Pet,start:Vector2,q:Vector2,elevation:float,bike_:bool,other_side:bool)->Vector2:
	if absf(elevation-a.floor_y)>1.12 or q.distance_squared_to(a.pos)>16.:return q
	var move:=q-start
	var amount:=move.length()
	if amount<.00001:return q
	var forward:=move/amount
	var heading:=Vector2(sin(a.yaw),cos(a.yaw))*a.model.scale
	# A short capsule covers the head and the haunches. Animals need
	# appreciably less clearance side-on than when approaching nose-first.
	var back:=a.pos-heading*.423
	var nose:=a.pos+heading*.593
	var nearest:=Geometry2D.get_closest_point_to_segment(start,back,nose)
	var delta:=nearest-start
	var range_:=delta.length()
	# A turning dog can swing its head between two steps. Keep a second
	# round clearance at the shoulders, independent of head orientation.
	var body:=minf(start.distance_to(a.pos),(.446 if a.model.cat else .671)+(.224 if bike_ else .0))
	var toward:=q.distance_squared_to(a.pos)<body*body
	if not toward and (range_<.00001 or delta.dot(forward)<=.0):return q
	var radius:=(.429 if a.model.cat else .606)+(.267 if bike_ else .0)
	var reach:=2.17 if bike_ else .362
	if range_>radius+reach+amount:return q
	var lateral:=forward.orthogonal()
	var side:=delta.dot(lateral)
	if absf(side)<.046:side=(a.pos-start).dot(lateral)
	if not toward and absf(side)>radius+.073:return q
	var swerve:=1. if side<.0 else -1.
	if other_side:swerve=-swerve
	var tangent:=lateral*swerve
	var adjust:=1.-smoothstep(radius,radius+reach,range_-amount)
	var span:=1.-smoothstep(.0,radius+.073,absf(side))
	var steer:=adjust*span*(.64 if bike_ else .45)
	var proposal:=start+forward.slerp(tangent,steer)*amount
	var at:=Geometry2D.get_closest_point_to_segment(proposal,back,nose)
	var limit:=minf(radius,range_)
	var shoulder:=proposal.distance_squared_to(a.pos)<body*body
	if not shoulder and proposal.distance_squared_to(at)>=limit*limit:return proposal
	# Keep sliding along the edge even for a head-on encounter. When a
	# pet steps up to the visitor, allow any stride that increases the gap.
	# Near the end of the body a shoulder tangent can point across the
	# muzzle. Keep the best free tangent that still advances the stride.
	var shoulder_path:=a.pos.direction_to(start).orthogonal()
	var edge:=delta.normalized().orthogonal()
	var best:=start
	var score:=-INF
	for slide:Vector2 in [shoulder_path,-shoulder_path,edge,-edge,tangent]:
		var progress:=slide.dot(forward)
		if progress<-.00001 or slide.is_zero_approx():continue
		var candidate:=progress+.164*slide.dot(tangent)
		if score>=candidate:continue
		proposal=start+slide*(amount*lerpf(.53,.967,progress))
		at=Geometry2D.get_closest_point_to_segment(proposal,back,nose)
		if proposal.distance_to(at)+.0001<limit or proposal.distance_to(a.pos)+.0001<body:continue
		best=proposal
		score=candidate
	return best

func _room(people,start:Vector2,q:Vector2,elevation:float,bike_:bool)->bool:
	if not people.passable(q,elevation):return false
	if not people.painters.active.is_empty() and people.painters.push(q)!=q:return false
	if people.player.outing and "drive" in people.player.outing:
		var drive_=people.player.outing.drive
		if drive_.parked and drive_.constrain(start,q,.34)!=q:return false
	for b in people.visible_people:
		if b.off or absf(b.y-elevation)>1.23:continue
		var distance:=q.distance_squared_to(b.xz)
		if distance>4.8 or distance>=start.distance_squared_to(b.xz):continue
		var radius:float=people.shape_distance(b,q-b.xz)+(.33 if bike_ else .094)
		if distance<radius*radius:return false
	return true

func constrain(people,start:Vector2,finish:Vector2,elevation:float,bike_:=false)->Vector2:
	if start==finish or (dogs.is_empty() and cats.is_empty()):return finish
	for other_side in [false,true]:
		var q:=finish
		for a:Pet in dogs.values():q=_around(a,start,q,elevation,bike_,other_side)
		for a:Pet in cats.values():q=_around(a,start,q,elevation,bike_,other_side)
		if q==finish:return q
		if q!=start and _room(people,start,q,elevation,bike_):return q
	return start

func expire(animals:Dictionary) -> void:
	for key in animals.keys():
		var a:Pet = animals[key]
		if a.seen==frame:continue
		a.model.remove()
		animals.erase(key)

func tick(dt:float,cam:Vector3,night:float,people,owners:Array,bell:bool) -> void:
	if people.level==0 or shapes.is_empty():
		if root.visible:
			root.hide()
			reset()
		return
	root.show()
	nav = people
	clock += dt
	frame += 1
	car = player.outing!=null and player.outing.mode=="car"
	eye = Town.v2(player.position if car else cam)
	near_floor = car or absf(cam.y-nav.height(eye))<3.12
	bike = player.outing!=null and player.outing.mode=="bike"
	rush = absf(player.outing.ride.speed) if bike else player.vel.length()
	var parked:bool = not car and player.outing!=null and "drive" in player.outing and player.outing.drive.parked
	vehicle_centre = eye if car else player.outing.drive.parked_at if parked else Vector2.INF
	if car or parked:
		var yaw:float = player.outing.drive.heading
		car_heading = Vector2(-sin(yaw),-cos(yaw))
		if car:rush = absf(player.outing.drive.speed)
	store_walkers()
	refresh(eye)
	var quota := 12 if people.level==2 else 8
	if "fetch" in people and people.fetch.active:people.fetch.play(self,people,dt)
	for owner:Dictionary in owners:
		if dogs.size()>=quota and not dogs.has(owner.who):continue
		dog(owner,dt,bell)
	expire(dogs)
	dogs_active = dogs.size()
	# Changes in the weather only repopulate territories beyond the visitor.
	var density := (1. if people.level==2 else .734)*(1.-.361*night)
	density *= (1.-.571*people.models.winter)*(1.-.914*smoothstep(.04,.77,people.models.rain))
	quota = 7 if people.level==2 else 5
	for h in local:
		if not cats.has(h.key):
			if cats.size()>=quota or h.priority>density:continue
		elif h.priority>density and h.point.distance_squared_to(eye)>37.*37.:continue
		cat(h,dt,bell)
	expire(cats)
	cats_active = cats.size()
	nav = null
