extends "res://tests/street_album.gd"
## Capture a reproducible sequence from the live game. Use Godot Movie Maker
## with --fixed-fps 30. CUT lines delimit usable frames after camera warm-up.
## All actions are normal input events, including conversations and driving.
const FPS:=30
const FRAME:=1./FPS
var start_frame:=0
var scene:=""
var track:=Vector3.ZERO
var clip_names:=PackedStringArray()

func begin(tag:String)->void:
	start_frame=Engine.get_process_frames()
	scene=tag

func end()->void:
	print("CUT ",scene," ",start_frame," ",Engine.get_process_frames()," drawn ",Engine.get_frames_drawn())
	clip_names.append(scene)
	scene=""

func next()->void:
	await g.get_tree().process_frame

func wait_frames(n:int)->void:
	for i in n:await next()

func point_at(q:Vector3,speed:=.21)->void:
	track=track.lerp(q,speed)
	look(track)

func arrive()->void:
	sky(18.3)
	snap(Vector2(291.96,299.04),-.761,-.041)
	w.cam.fov=w.fov
	var start:=Town.v2(w.position)
	var close:={}
	var closest:=INF
	hud.root.show()
	await wait_frames(11)
	begin("avenue")
	for i in 245:
		w.auto=Vector2(.0,-.82 if i<167 else .0)
		w._process(FRAME)
		await next()
		for a in p.visible_people:
			if a.off:continue
			var distance:=Town.v2(w.position).distance_to(a.xz)
			if distance<15. and w.cam.is_position_in_frustum(p.social.head(a)):
				close[a.uid]=a.role
			closest=minf(closest,distance)
	end()
	var walked:=Town.v2(w.position).distance_to(start)
	print("Welcome walk ",walked," meters, ",close.values()," gap ",closest)
	test(walked>7. and closest>.49 and close.size()>=4,"welcoming walk and passing families")
	w.auto=Vector2.ZERO

func lakeside()->void:
	# Use the actual controller input and suspension to follow a lane around
	# two bends. No position or rotation is imposed once behind the wheel.
	sky(20.37,1,6)
	print("Lake lights ",g.sky.night," elevation ",g.sky.elevation," water ",g.sky.climate.air.y)
	var pts:Array=w.town.streets.network.routes[0].path
	var road:=Curve2D.new()
	road.bake_interval=.36
	for i in range(10,26):road.add_point(Vector2(pts[i][0],pts[i][1]))
	# The first bend follows a steep, paved bank. The same descent turns
	# into a cross slope as the car heads left. Probe both directions with
	# a separate contact cache, keeping the driver's live suspension intact.
	var probe:=preload("res://game/leisure/car_contacts.gd").new()
	var grade_ok:=true
	var steepest:=.0
	for k in range(318,375):
		var s:=float(k)*.5
		var point:=road.sample_baked(s)
		var axis:=road.sample_baked(s-1.6).direction_to(road.sample_baked(s+1.6))
		var y:float=w.world.ground(point.x,point.y)
		for d:Vector2 in [axis,-axis]:
			if not probe.terrain(w,point,d,y):
				print("Lake grade blocked at ",point," heading ",d)
				grade_ok=false
			steepest=maxf(steepest,Vector2(tan(probe.pitch),tan(probe.camber)).length())
	print("Lake grade ",steepest," checked 114 wheel poses")
	test(grade_ok,"continuous paved bank in both directions")
	var start:=road.sample_baked(108.)
	var heading:=start.direction_to(road.sample_baked(109.))
	var stop:float=road.get_closest_offset(Vector2(449.,67.))
	var normal:=Vector2(-heading.y,heading.x)
	var map_location:=start+normal*1.78
	snap(map_location,atan2(-heading.x,-heading.y),-.04)
	hud.root.show()
	await wait_frames(10)
	# Let a passing car clear this lane before choosing its starting point.
	var entry:=preload("res://game/leisure/car_access.gd").new()
	for attempt in 30:
		if entry.road_clear(w,start,heading):break
		await wait_frames(9)
	key(KEY_C)
	var car=g.outing.drive
	test(car.active,"road near the lake")
	if not car.active:return
	test(heading.dot(Vector2(-sin(car.heading),-cos(car.heading)))>.95,"start in forward lane")
	var origin:float=car.heading
	var error:=.0
	var along:=.0
	var max_angle:=.0
	var max_wheel:=.0
	var stopped:=false
	var stalled:=0
	var start_yaw:float=car.heading
	# The view selected on a previous trip is retained on re-entry.
	for step in 2:
		if car.view_mode==car.DRIVER:break
		key(KEY_TAB)
	test(car.view_mode==car.DRIVER,"first turn from the driver's seat")
	await wait_frames(17)
	var travelled_curve:=false
	var chase:=false
	begin("turns")
	for i in 1790:
		var forward:=Vector2(-sin(car.heading),-cos(car.heading))
		var axle:=Town.v2(w.position)-forward*1.323
		along=road.get_closest_offset(axle)
		var peek:=clampf(4.79+absf(car.speed)*.315,4.79,9.)
		var target:=road.sample_baked(along+peek)
		var bearing:=(road.sample_baked(along+peek+1.)-road.sample_baked(along+peek-1.)).normalized()
		var lateral:=Vector2(-bearing.y,bearing.x)
		target+=lateral*.18
		var bend:=absf(forward.angle_to((road.sample_baked(along+20.)-road.sample_baked(along+14.)).normalized()))
		var near_turn:=absf(forward.angle_to(bearing))
		var goal:=lerpf(9.47,5.28,smoothstep(.04,.44,maxf(bend,near_turn)))
		if stop-along<11.:goal=minf(goal,sqrt(maxf(.0,7.*(stop-along))))
		var desired:=atan2(5.292*sin(forward.angle_to(target-axle)),maxf(.61,target.distance_to(axle)))
		var cap:=minf(.558,atan(2.646*7.7/maxf(1.,car.speed*car.speed)))
		var accel:=clampf((goal-car.speed)*.65+.083,.0,.894)
		if car.speed>goal+.62 or along>=stop:accel=-.64
		w.auto=Vector2(clampf(desired/cap,-1.,1.),-accel)
		g.outing.movement(FRAME)
		await next()
		var gap:=axle.distance_to(road.get_closest_point(axle))
		error=maxf(error,gap)
		max_angle=maxf(max_angle,absf(wrapf(car.heading-origin,-PI,PI)))
		max_wheel=maxf(max_wheel,absf(car.wheel_angle))
		if max_angle>1.22:travelled_curve=true
		if not chase and travelled_curve and absf(car.wheel_angle)<.04 and i>202:
			end()
			key(KEY_TAB)
			key(KEY_TAB)
			chase=true
			begin("bend")
		if i%78==0:print("Lake bend ",i," at ",Town.v2(w.position)," s ",along," of ",stop," v ",car.speed," off ",gap," wheel ",car.wheel_angle)
		if along>=stop-.76 and absf(car.speed)<.07:
			stopped=true
			break
		if car.blocked and stalled==0:
			var dir:=Vector2(-sin(car.heading),-cos(car.heading))
			var front:=Town.v2(w.position)+dir*.081
			probe.nearby(w,front,w.position.y)
			print("Lake brake ",i," at ",w.position," s ",along,
				" fixed clear ",probe.fixed(w,front,dir,w.position.y),
				" terrain clear ",probe.terrain(w,front,dir,w.position.y),
				" traffic clear ",probe.dynamic(front,dir)," yielding ",car.yielding)
		# Allow a real pedestrian to clear the crossing before timing out.
		stalled=stalled+1 if car.blocked else 0
		if gap>5.47 or stalled>690:break
	end()
	w.auto=Vector2.ZERO
	print("Lakeside ",car.travelled," m, ",rad_to_deg(max_angle)," degrees from ",start_yaw,", wheel ",max_wheel," deviation ",error," stopped ",stopped)
	test(chase and car.view_mode==car.CHASE,"outside view through the second turn")
	test(car.travelled>148. and max_angle>2.68 and error<4.2 and stopped,"brake after two turns")
	if not stopped:return
	key(KEY_C)
	test(car.parked and not car.active,"park by the lake")
	if car.parked:
		look(Vector3(car.parked_at.x,car.parked_y+.94,car.parked_at.y))
		await wait_frames(6)
		begin("park")
		await wait_frames(72)
		end()

func chat()->void:
	sky(16.7)
	hud.root.show()
	var actor=find_neighbour()
	test(actor!=null,"meet a resident")
	if not actor:return
	if not approach(actor,1.76,.214):approach(actor)
	w.cam.fov=52.
	track=p.social.head(actor)-Vector3.UP*.243
	look(track)
	await wait_frames(14)
	begin("conversation")
	for i in 269:
		if i==17:key(KEY_V)
		if i==76:
			key(KEY_X)
			print("Resident ",actor.uid," ",actor.voice," ",p.social.sounded," ",p.social.tips.active)
		point_at(p.social.head(actor)-Vector3.UP*.243,.098)
		await next()
	end()
	test(p.social.interactions>=2 and not p.social.tips.active.is_empty(),"received answer")
	w.cam.fov=w.fov
	p.social.tips.follow("")
	hud.root.hide()

func follow_pedestrian(tag:String,sites:Array,length:int,angle:float,radius:float)->void:
	var locations:=sites.duplicate()
	if tag in ["parent","hands"]:
		var added:={}
		for actors:Array in p.grid.values():
			for walker in actors:
				if not walker.mate or walker.uid in added or walker.young:continue
				if walker.mate.young!=(tag=="parent"):continue
				if not walker.mate.young and mini(walker.uid,walker.mate.uid)%4==0:continue
				added[walker.uid]=true
				locations.append(walker.xz+walker.facing.orthogonal()*6.41)
				if added.size()>=26:break
			if added.size()>=26:break
	for place:Vector2 in locations:
		snap(place)
		# Do not prime a conversation in the off-camera seek. Let nearby
		# walkers begin talking once the tracking shot has begun.
		if tag in ["parent","hands"]:p.social.quiet=99.
		step(51,.063)
		for j in 17:
			step(5,.078)
			var people:=[]
			for actor in p.locals:
				if not ready_for(actor,tag):continue
				people.append(actor)
			people.sort_custom(func(c,d)->bool:return place.distance_squared_to(c.xz)<place.distance_squared_to(d.xz))
			for a in people:
				var pos:=midpoint(a)
				var forward:Vector2=a.facing
				var advance:Vector2=forward*a.pace*a.speed
				var where:=Vector2.INF
				for sign_value:float in [1.,-1.]:
					var anchor:=Town.v2(pos)+forward.rotated(angle*sign_value)*radius
					var y:float=p.height(anchor)
					if absf(y-a.y)>.57 or not p.passable(anchor,y):continue
					var eye:=Vector3(anchor.x,y+1.66,anchor.y)
					if not p.social.clear_path(eye,pos) or not p.social.clear_path(eye,p.social.head(a)):continue
					var clear:=true
					for i in 7:
						var to:=anchor+advance*(float(i)*length*FRAME*.815/6.)
						if not p.passable(to,p.height(to)) or absf(p.height(to)-y)>.6:
							clear=false
							break
					if not clear:continue
					where=anchor
					break
				if not where.is_finite():continue
				stand(where,pos)
				w.cam.fov=52.
				track=pos
				print("Follow ",tag," ",a.uid," ",a.xz," ",where," ",a.kind," velocity ",advance)
				var h:=w.cam.global_position.y
				var beside:=0
				var pair:=tag in ["parent","hands"]
				for frame_no in length+10+(166 if pair else 0):
					if frame_no==10:
						begin(tag)
						if pair:p.social.quiet=.26
					if frame_no>=length+10 and not p.social.speaker and not p.social.next_speaker:break
					if a.joint_hold>.92:beside+=1
					var loc:=where+advance*(float(mini(frame_no,length+9))*FRAME*.815)
					var floor_y:float=p.height(loc)
					w.position=Vector3(loc.x,floor_y,loc.y)
					h=lerpf(h,floor_y+1.66,.08)
					w.cam.global_position=Vector3(loc.x,h,loc.y)
					point_at(midpoint(a),.215)
					await next()
				print("Followed ",a.uid," to ",a.xz," linked for ",beside," frames")
				end()
				w.cam.fov=w.fov
				return
	print("No unobstructed view for ",tag)

func play_pet(tag:String)->void:
	for site:Vector2 in SITES:
		snap(site)
		step(5)
		var pets:Dictionary=p.pets.cats if tag=="cat" else p.pets.dogs
		for pet in pets.values().duplicate():
			var aim:Vector3=pet.model.body.global_position+Vector3.UP*pet.model.scale*.76
			for i in 8:
				var q:Vector2=pet.pos+Vector2.from_angle(i*.785398)*(3.48 if tag=="dog" else 2.4)
				if not p.passable(q,p.height(pet.pos)):continue
				if tag=="dog":
					# Leave an unobstructed view along the next few steps of the lead.
					var from:=Vector3(q.x,p.height(q)+1.66,q.y)
					var ahead:=Vector3(sin(pet.yaw),.0,cos(pet.yaw))
					var clear:=true
					for at:int in range(-1,7):
						if w.trunk_between(from,aim+ahead*float(at),.46):
							clear=false
							break
					if not clear:continue
				stand(q,aim)
				if p.pets.target(w.cam.global_position,-w.cam.global_basis.z)!=tag:continue
				w.cam.fov=44. if tag=="dog" else 33.
				hud.root.show()
				track=aim
				for j in (187 if tag=="dog" else 106):
					if j==10:begin(tag)
					if j==23:key(KEY_V)
					point_at(pet.model.body.global_position+Vector3.UP*pet.model.scale*.85,.15)
					await next()
				end()
				w.cam.fov=w.fov
				hud.root.hide()
				test(p.pets.last_pet==tag,"call "+tag)
				return
	test(false,"locate "+tag)

func yard()->void:
	sky(16.35)
	var site:=Vector2(12.,56.)
	snap(site)
	step(5)
	for a in p.nearby_idlers:
		if not a.ball or not a.ball.ready or a.young or site.distance_squared_to(a.xz)>29.*29.:continue
		var centre:Vector2=a.xz.lerp(a.other.xz,.5)
		var side:Vector2=a.xz.direction_to(a.other.xz).orthogonal()
		track=Vector3(centre.x,a.y+.8,centre.y)
		stand(centre+side*4.85,track)
		w.cam.fov=56.
		await wait_frames(12)
		begin("yard")
		for i in 157:
			point_at(Vector3(centre.x,a.y+.8,centre.y).lerp(a.ball.position,.17),.11)
			await next()
		end()
		w.cam.fov=w.fov
		return
	test(false,"yard game")

func catch()->void:
	sky(16.43)
	snap(Vector2(389.21,-151.66))
	step(5)
	for a in p.visible_people.duplicate():
		if a.role!="angler" or a.uid not in p.anglers.active:continue
		var trip=p.anglers.trips[a.uid]
		for i in 590:
			if trip.stage=="pull" and trip.pull>.18:break
			step(1,.08)
		var center:=midpoint(a)+Vector3.UP*.16
		var where:=Vector2.INF
		for angle:float in [1.29,-1.29,1.52,-1.52,.98,-.98,1.85,-1.85,2.17,-2.17]:
			var q:Vector2=Town.v2(center)+a.physical_face().rotated(angle)*3.62
			var h:float=p.height(q)
			if absf(h-a.y)>.8 or not p.passable(q,h):continue
			var eye:=Vector3(q.x,h+1.66,q.y)
			if not p.social.clear_path(eye,center) or not p.social.clear_path(eye,p.social.head(a)):continue
			where=q
			break
		if not where.is_finite():continue
		stand(where,center)
		w.cam.fov=53.
		await wait_frames(10)
		begin("shore")
		await wait_frames(213)
		end()
		w.cam.fov=w.fov
		return
	test(false,"shore angler")

func jump()->void:
	sky(15.85)
	snap(Vector2(-608.,95.))
	for rider in p.idlers:
		if not rider.skate or rider.off or rider.skate.site!=0:continue
		var course=rider.skate
		for i in 490:
			if course.next_hop<.23 and course.state==course.CRUISE and course.may_jump(p,rider):break
			step(1,.053)
		var q:=Vector2(-585.6,104.53)
		track=midpoint(rider)
		stand(q,track)
		w.cam.fov=51.
		for i in 144:
			if i==9:begin("skate")
			point_at(midpoint(rider)+Vector3(rider.facing.x,.0,rider.facing.y)*.265,.23)
			await next()
		end()
		print("Board jumps ",course.hops," ",rider.xz)
		w.cam.fov=w.fov
		return
	test(false,"skate plaza")

func bus_stop()->void:
	var street=w.town.streets
	var bus=street.line
	if not bus:return
	p.level=2
	for s:float in p.transit.stops:
		if s!=bus.trip.stops[2] and s!=bus.trip.stops[3]:continue
		var point:Vector2=p.transit.stops[s]
		var along:Vector2=bus.trip.heading(s)
		var observer:=point+along*8.01-along.orthogonal()*.72
		var time:float=(float(street.DEPARTURES[3])+street.LEG_MINUTES*(s-13.)/bus.trip.station)/60.
		sky(time)
		snap(observer)
		street.service(g.sky.hour,observer,true)
		if not bus.online or bus.s>=s:continue
		var before:int=p.transit.boarded
		for i in 261:
			p.tick(.05,w.cam.global_position,.0)
			street.move(.05,Town.v2(w.position))
			p.transit.follow(p)
			if not p.transit.doors_open:continue
			for r in p.transit.riders:
				if r.stage!="approach":continue
				var head:Vector3=p.social.head(r.actor)
				var door:Vector3=p.transit.frame*Vector3(-1.3,1.53,p.transit.FRONT)
				var q:=Town.v2(door)-along.orthogonal()*4.23+along*2.39
				if not p.passable(q,p.height(q)):q=observer
				track=head-Vector3.UP*.47
				stand(q,track)
				w.cam.fov=52.
				for j in 252:
					if j==9:begin("bus")
					point_at((p.social.head(r.actor)-Vector3.UP*.51).lerp(door,.59),.105)
					await next()
				end()
				w.cam.fov=w.fov
				print("Passengers ",s," ",p.transit.boarded-before," new riders")
				test(p.transit.boarded>before,"complete boarding")
				return
	print("Bus already full or no passengers waiting")

func easel()->void:
	sky(16.24)
	var card:Dictionary=p.painters.info_at(0)
	snap(p.painters.SITES[0][1]+Vector2(7.,.0))
	step(5)
	var a=null
	for who in p.idlers:
		if who.uid==card.uid:a=who
	test(a!=null and not a.off,"painting in the park")
	if not a or a.off:return
	var origin:=Vector3(a.xz.x,a.y,a.xz.y)
	var basis:=Basis(Vector3.UP,a.home)
	var target:=origin+basis*Vector3(-.14,1.31,.51)
	var eye:=origin+basis*Vector3(-1.178,1.564,-1.281)
	stand(Town.v2(eye),target)
	w.cam.global_position=eye
	look(target)
	w.cam.fov=43.
	await wait_frames(11)
	begin("canvas")
	await wait_frames(94)
	end()
	test(approach(a,2.52,1.097) or approach(a,2.13,-1.411),"approach easel")
	w.cam.fov=53.
	look(p.social.head(a)-Vector3.UP*.268)
	hud.root.show()
	await wait_frames(9)
	begin("painter")
	key(KEY_V)
	test(p.social.speaker==a and g.sketches.has(card.title),"collect painting from artist")
	await wait_frames(maxi(143,ceili(p.social.speaking_now*FPS)+16))
	key(KEY_J)
	await wait_frames(72)
	end()
	key(KEY_J)
	w.cam.fov=w.fov
	hud.root.hide()

func trading()->void:
	sky(14.5)
	var stall=p.market.stalls[0]
	var q:Vector2=stall.spot(-4.415,.64)
	var focus:Vector2=stall.spot(.0,.54)
	snap(q)
	stand(q,Vector3(focus.x,p.height(focus)+1.204,focus.y))
	w.cam.fov=37.
	hud.root.show()
	var spoken:={}
	var first:int=stall.completed
	var held:=.0
	for i in 369:
		if i%100==0:print("Stall ",stall.state," open ",stall.open," time ",stall.time," player ",p.road_origin," people tick ",p.local_seconds," HUD ",hud.kind)
		if i==6:begin("market")
		if p.social.speaker and p.market.site(p.social.speaker.uid)==stall.id:
			spoken[p.social.sounded]=true
		if stall.time>.759:held=stall.time
		await next()
		if held>0. and stall.completed>first:break
	end()
	test(held>.759,"goods change hands")
	print("Stall ",stall.kind," dialogue ",spoken)
	test(spoken.has("sellfruit") and spoken.has("buyfruit"),"seller and customer")
	w.cam.fov=w.fov
	hud.root.hide()

func caretaker(winter:bool)->void:
	var team=p.keepers
	var n:=0 if winter else 3
	if winter:sky(11.57,3,1)
	else:sky(9.73)
	var origin:Vector2=team.SITES[n][1]
	snap(origin+Vector2(7.,-4.))
	step(4)
	for worker in p.nearby_idlers:
		if worker.uid!=team.catalog[n].uid:continue
		var forward:Vector2=worker.facing
		var f:Vector2=worker.xz+forward*.42
		var q:Vector2=worker.xz+forward*2.88+forward.orthogonal()*1.94
		stand(q,Vector3(f.x,worker.y+.92,f.y))
		w.cam.fov=47.
		await wait_frames(12)
		begin("shovel" if winter else "sweep")
		await wait_frames(93)
		end()
		w.cam.fov=w.fov
		return
	test(false,"active worker in the park")

func zebra()->void:
	sky(10.27)
	var street=w.town.streets
	var walkers=p.crosswalks
	for id in [71,28,66]:
		var place=walkers.spots[id]
		var q:Vector2=place.center+place.axis*4.12-place.across*(place.edge+.78)
		snap(q)
		track=Vector3(place.center.x,p.height(place.center)+.98,place.center.y)
		stand(q,track)
		street.service(g.sky.hour,q,true)
		w.cam.fov=41.
		for i in 740:
			p.tick(.073,w.cam.global_position,.0)
			walkers.guard(p,.073)
			street.move(.073,q)
			p.transit.follow(p)
			for r in place.agents:
				if r.a.off or r.stage!="cross":continue
				var head:Vector3=p.social.head(r.a)
				if r.a.xz.distance_to(place.center)>place.edge-.73:continue
				track=track.lerp(head-Vector3.UP*.61,.62)
				look(track)
				print("Crossing ",place.id," ",r.a.uid," remaining ",r.along)
				var before:int=r.completed
				for j in 173:
					if j==10:begin("crossing")
					point_at(p.social.head(r.a)-Vector3.UP*.61,.098)
					await next()
					if j>98 and r.completed>before:break
				end()
				w.cam.fov=w.fov
				return
	test(false,"zebra crossing")

func pavilion()->void:
	sky(14.65)
	snap(Vector2(620.7,108.28))
	step(3)
	var chess=p.chess
	var tr:Transform3D=chess.tables[0]
	var board=chess.games[0]
	var q:=Town.v2(tr*Vector3(-3.23,.0,.514))
	var point:=tr*Vector3(.0,1.04,.0)
	stand(q,point)
	w.cam.fov=46.
	var before:int=board.ply
	for i in 140:
		if board.phase=="think" and board.elapsed+.98>=board.span:break
		step(1,.052)
	await wait_frames(8)
	begin("pavilion")
	var voices:={}
	for i in 216:
		await next()
		var speaker=p.social.speaker
		if speaker and not voices.has(speaker.uid):
			voices[speaker.uid]=true
			var distance:float=w.cam.global_position.distance_to(p.social.head(speaker))
			print("By the chess table ",speaker.uid," ",speaker.role," ",speaker.voice," ",p.social.sounded," distance ",snappedf(distance,.01))
		if i>=135 and board.ply!=before:break
	print("Chess ",board.phase," ",board.elapsed,"/",board.span," moves ",board.ply-before)
	end()
	test(board.ply!=before,"chess player places a piece")
	if visible:
		w.zoom=1.
		w.cam.fov=38.
		hud.root.show()
		await wait_frames(9)
		begin("notebook")
		await wait_frames(21)
		key(KEY_F2)
		await wait_frames(42)
		test(p.social.moments.progress.has("chess"),"the match in the photo album")
		key(KEY_J)
		await wait_frames(67)
		key(KEY_J)
		end()
		w.zoom=.0
		hud.root.hide()
	w.cam.fov=w.fov

func fetch_ball()->void:
	sky(16.53)
	var field=p.fetch.games[0]
	var start:Vector2=field.owner+field.aim*.48+field.aim.orthogonal()*minf(2.94,field.radius*.44)
	snap(start)
	step(3)
	test(field.running and field.pet,"dog on the lawn")
	if not field.running or not field.pet:return
	w.cam.fov=62.
	var dog=field.pet
	var offset:Vector3=Vector3.UP*(.83*dog.model.scale)
	var owner:Vector3=p.social.head(field.a)-Vector3.UP*.46
	track=(dog.model.body.global_position+offset).lerp(owner,.18)
	look(track)
	await wait_frames(9)
	hud.root.show()
	var offered:=false
	var launched:=false
	var initial:int=field.rounds
	var requested:=false
	begin("fetch")
	for i in 956:
		var subject:Vector3=dog.model.body.global_position+offset
		if field.stage=="visitor" and not offered:
			offered=true
			print("Invited to throw ",i)
			await wait_frames(9)
		if offered and not launched:
			var dir:=Town.v2(w.position).direction_to(field.center)
			point_at(w.cam.global_position+Vector3(dir.x,-.34,dir.y)*3.47,.085)
			if p.fetch.target(p,w.cam.global_position,-w.cam.global_basis.z)=="throw" and track.distance_to(subject)>2.1:
				await wait_frames(19)
				key(KEY_V)
				launched=field.stage=="player_throw"
				print("Threw ",i," ",launched)
		else:
			if field.stage=="flight":subject=subject.lerp(field.position,.324)
			elif field.stage in ["ready","windup","collect"]:subject=subject.lerp(owner,.33)
			point_at(subject,.108)
		if not requested and i>12 and p.fetch.target(p,w.cam.global_position,-w.cam.global_basis.z)=="fetch":
			key(KEY_V)
			requested=p.fetch.last_action=="fetch"
			print("Inviting ",i," ",requested)
		await next()
		if field.rounds!=initial:break
	print("Dog game ",field.rounds-initial," cycles, stage ",field.stage," seconds ",field.time)
	end()
	test(requested and offered and launched and field.rounds>initial,"play fetch with the handler")
	hud.root.hide()
	w.cam.fov=w.fov

func pigeons()->void:
	sky(15.84,1,1)
	var feed=p.feeding
	var site=feed.sites[2]
	var a=site.actor
	var group=feed.birds.groups[site.id]
	var center:=Vector3(site.center.x,p.height(site.center)+.137,site.center.y)
	var face:Vector2=a.facing
	var place:Vector2=a.xz+face.rotated(.934)*2.97
	snap(place)
	var eyes:Vector3=p.social.head(a)
	var watch:=eyes.lerp(center,.334)
	stand(place,watch)
	w.cam.fov=39.
	await wait_frames(8)
	if not group.visible or a.off:
		test(false,"pigeon square open")
		return
	begin("pouch")
	var closer:Vector2=a.xz+face.rotated(.696)*2.57
	for j in 93:
		var u:=smoothstep(56.,92.,float(j))
		stand(place.lerp(closer,u),watch.lerp(eyes-Vector3.UP*.43,u))
		w.cam.fov=lerpf(39.,48.,u)
		await next()
	end()
	hud.root.show()
	var before:int=feed.tosses
	begin("grain")
	var toss_frame:=0
	var extra:=0
	while toss_frame<156+extra:
		if toss_frame==17:
			key(KEY_V)
			if p.social.pending_line=="seeds":extra=ceili(p.social.speaking_now*FPS)
		if toss_frame>=19+extra:
			var u:=smoothstep(19.,48.,float(toss_frame-extra))
			look((eyes-Vector3.UP*.43).lerp(center+Vector3.UP*.233,u))
		await next()
		toss_frame+=1
	end()
	print("Grain after ",extra," frames of conversation")
	test(feed.tosses==before+1 and p.social.last_from==a.uid,"player throws grain")
	hud.root.hide()
	stand(site.center+face*2.71,center)
	w.cam.fov=28.
	await wait_frames(7)
	var eaten:int=group.eaten
	begin("peck")
	await wait_frames(83)
	end()
	test(group.eaten>eaten,"the birds peck")
	stand(site.center+face*3.87,center+Vector3.UP*.78)
	w.cam.fov=w.fov
	key(KEY_B)
	test(g.outing.mode=="bike","mount a bicycle at the square")
	if g.outing.mode!="bike":return
	for i in 37:
		g.outing.movement(FRAME)
		await next()
	var peak:=0
	begin("wings")
	for i in 131:
		if i==17:key(KEY_V)
		w.auto=Vector2(.0,-.441 if i>30 and i<60 else .0)
		w.pitch=lerpf(-.30,-.13,smoothstep(22.,59.,float(i)))-.23*smoothstep(71.,128.,float(i))
		g.outing.movement(FRAME)
		peak=maxi(peak,feed.birds.flying)
		await next()
	end()
	print("Flurry in front of rider ",peak," of ",group.birds.size()," flying, ",group.eaten-eaten," pecks")
	test(peak>=3,"flock clears the bicycle")
	w.auto=Vector2.ZERO
	key(KEY_B)
	test(g.outing.mode=="","back on foot")

func concert()->void:
	sky(17.37)
	var band=p.buskers
	var a=band.groups[0].artist
	var forward:Vector2=a.facing
	var place:Vector2=a.xz+forward*3.49
	snap(place)
	if band.current!=0:
		test(false,"performance is open")
		return
	var m=band.music
	var peak:Vector3=p.social.head(a)
	var front:=Vector3(forward.x,.0,forward.y)
	stand(place,peak-Vector3.UP*.48)
	w.cam.fov=36.
	# Hold the existing background score. Only the original soloist
	# and the everyday street effects are heard on the recording.
	g.sound.wait=1.e6
	g.sound.music.stop()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),false)
	var before:int=band.applause
	m.set_track(0,float(m.pieces[0].end)-8.6)
	await wait_frames(12)
	begin("concert")
	for i in 392:
		if i==127:
			stand(a.xz+forward.rotated(.23)*2.12,peak-Vector3.UP*.443)
			w.cam.fov=33.
		if i==220:
			stand(a.xz+forward.rotated(1.18)*5.43,peak-Vector3.UP*.61+front*1.738)
			w.cam.fov=45.
		await next()
	end()
	print("Concert ",band.title()," listener claps ",band.applause-before," offset ",m.offset)
	test(band.applause>before+3,"audience heard the ending")
	stand(a.xz+forward*2.7,peak-Vector3.UP*.386)
	w.cam.fov=42.
	hud.root.show()
	m.set_track(1,.17)
	await wait_frames(8)
	begin("ovation")
	for i in 145:
		if i==36:key(KEY_V)
		await next()
	test(a.greet_count>0,"support performer")
	end()
	w.cam.fov=w.fov
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),true)

func motor(guided:=false)->void:
	sky(16.7)
	snap(Vector2(292.,299.))
	hud.root.show()
	await wait_frames(14)
	key(KEY_C)
	var car=g.outing.drive
	test(car.active,"enter car")
	if not car.active:return
	for i in 2:
		if car.view_mode==0:break
		key(KEY_TAB)
	if guided:
		var plan=g.outing.route
		for row in p.social.tips.Atlas.PLACES:
			p.social.tips.waypoint(row[0],Vector2(row[1],row[2]))
			g.outing.navigate(.16)
			if plan.state!="road" or plan.before<103. or plan.before>500. or absf(plan.turn)>2.1:continue
			print("Guidance ",row[0]," next turn ",plan.before," of ",plan.distance," walk ",plan.walk)
			break
		test(plan.before>100.,"guidance ahead")
		key(KEY_M)
		await wait_frames(11)
		begin("atlas")
		await wait_frames(69)
		end()
		key(KEY_M)
	for i in 254:
		if i==6:begin("guided" if guided else "drive")
		if i==112:key(KEY_TAB)
		if i==144:key(KEY_V)
		w.auto=Vector2(.0,(-.848 if i>25 and i<169 else .0))
		g.outing.movement(FRAME)
		await next()
		if i%30==0:print("Car at ",i," ",Town.v2(w.position)," gear ",car.gear," speed ",car.speed," trip ",car.travelled)
	end()
	test(car.travelled>8. and car.view_mode==1,"drive and switch views")
	w.auto=Vector2.ZERO

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	g.pause(false)
	g.sound.wait=1.e6
	g.sound.music.stop()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),true)
	visible=DisplayServer.get_name()!="headless"
	g.staging=false
	p.level=2
	var parts:=OS.get_environment("LN_REEL").split(",",false)
	for item in ["intro","chat","family","couple","jog","cat","dog","ball","skate","bus","fish","rain","market","paint","work","winter","zebra","chess","fetch","car","guided","lakeside","pigeons","guitar","impacts","night"]:
		if not parts.is_empty() and item not in parts:continue
		g.people.social.hush()
		hud.root.hide()
		match item:
			"intro":
				if parts.has("intro"):await arrive()
			"chat":await chat()
			"family":
				sky(17.37)
				await follow_pedestrian("parent",SPOTS,132,.72,3.8)
			"couple":
				sky(16.83)
				await follow_pedestrian("hands",[Vector2(105,807),Vector2(292,299),Vector2(311,294)]+SPOTS,102,-.63,3.91)
			"jog":
				sky(8.67)
				await follow_pedestrian("run",SPOTS,94,1.23,4.52)
			"cat":
				sky(17.)
				await play_pet("cat")
			"dog":await play_pet("dog")
			"ball":await yard()
			"skate":await jump()
			"bus":await bus_stop()
			"fish":await catch()
			"rain":
				sky(16.72,2,4)
				await follow_pedestrian("brolly",[Vector2(311,294),Vector2(292,299)]+SPOTS,113,.93,4.4)
			"market":await trading()
			"paint":await easel()
			"work":await caretaker(false)
			"winter":await caretaker(true)
			"zebra":await zebra()
			"chess":await pavilion()
			"fetch":await fetch_ball()
			"car":await motor()
			"night":
				if parts.has("night"):await preload("res://tests/night_film.gd").new().run(self)
			"lakeside":
				if parts.has("lakeside"):await lakeside()
			"pigeons":
				if parts.has("pigeons"):await pigeons()
			"guitar":
				if parts.has("guitar"):await concert()
			"impacts":
				if parts.has("impacts"):await preload("res://tests/impact_film.gd").new().run(self)
			"guided":
				if not parts.is_empty():await motor(true)
	if parts.has("vehicles") or parts.has("board") or parts.has("busride") or parts.has("hail"):
		var cars=preload("res://tests/vehicle_film.gd").new()
		if parts.has("vehicles"):await cars.menu(self)
		if parts.has("board"):
			await cars.parking(self,Vector2(104.71,647.65),"pickup",16.3)
			await cars.parking(self,Vector2(178.829,31.508),"classic",18.1,true)
		if parts.has("hail"):await cars.hail(self)
		if parts.has("busride"):await cars.bus_trip(self)
	if parts.has("handling"):
		await preload("res://tests/drive_film.gd").new().run(self)
	if parts.has("stories"):
		var stories=preload("res://tests/street_stories.gd").new()
		await stories.film(self)
		test(stories.problems==0,"neighbourhood conversations")
	print("Street sounds ",p.social.street.events)
	if visible and parts.is_empty():
		var heard:Dictionary=p.social.street.events
		test(heard.has("roll") and heard.has("pop") and heard.has("land"),"rolling, jump and landing")
		test(heard.has("open") or heard.has("close"),"doors at bus stop")
		test(heard.has("kick1") or heard.has("kick2") or heard.has("kick3") or heard.has("kick4"),"kick in the yard")
	g.set_process(false)
	hud.root.hide()
	g.outing.reset()
	g.pause(true)
	g.sound.engines.hush()
	for player in g.sound.get_children()+g.outing.fx.get_children():
		if player is AudioStreamPlayer or player is AudioStreamPlayer3D:player.stop()
	await wait_frames(8)
	print("STREET FILM ",clip_names," ",checks," checks, ",problems," problems")
	return 0 if problems==0 else 1
