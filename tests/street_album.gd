extends "res://tests/residents.gd"
## Find people actually going about their day in the running simulation.
## Only the observer moves. Hold the simulation during the temporal AA warm-up.
const SPOTS:=[Vector2(38,-235),Vector2(292,299),Vector2(68,-303),Vector2(374,-149),
	Vector2(84,821),Vector2(16,54),Vector2(601,112),Vector2(-749,243),Vector2(687,460),
	Vector2(363,239),Vector2(330,275),Vector2(797,17),Vector2(-608,95)]
var seen:={}
var tried:=0

func pair(a):
	return p.social.other(a)

func midpoint(a)->Vector3:
	var h:float=a.eyes_high*.607-.38*a.sit
	var center:Vector2=a.xz
	var b=pair(a)
	if b and not b.off and a.xz.distance_squared_to(b.xz)<29.:center=center.lerp(b.xz,.5)
	if a.role=="angler":center+=a.facing*.68
	if a.role=="stroller":center+=a.facing*.37
	if a.umbrella>.0:h+=.15
	if a.role=="leash" and p.pets.dogs.has(a.get_instance_id()):
		var pet=p.pets.dogs[a.get_instance_id()]
		center=center.lerp(pet.pos,.43)
		h-=.13
	return Vector3(center.x,a.y+h,center.y)

func ready_for(a,topic:String)->bool:
	if a.off or a.young:return false
	var d2:float=a.xz.distance_squared_to(Town.v2(w.position))
	if d2>77.*77. or absf(a.y-w.position.y)>9.:return false
	if topic in ["hands","parent"]:
		if not a.moving or a.joint_hold<.995 or a.pace<.47:return false
		var mate=pair(a)
		return mate!=null and not mate.off and mate.young==(topic=="parent")
	if topic=="brolly":return a.umbrella>.97 and a.pace>.65
	if topic=="ice":return a.role=="angler" and a.uid in p.anglers.trips and p.anglers.trips[a.uid].frosty
	if topic=="bench":return a.seat and a.sit>.97
	if a.role!=topic:return false
	if a.role=="run" and a.run<.69:return false
	if a.role=="leash" and not p.pets.dogs.has(a.get_instance_id()):return false
	if a.role=="couple" and (absf(a.lane-pair(a).lane)<.5 or a.lead):return false
	if a.role=="bike" and a.speed*a.pace<1.6:return false
	if a.role in ["read","photo","selfie"] and d2>35.*35.:return false
	if topic=="photo" and a.job!="photo":return false
	if topic=="talk" and p.social.moments.subject(a)!="chat":return false
	if a.moving and a.pace<.47:return false
	return true

func linked()->void:
	var missing:=["hands","parent"]
	sky(17.64)
	p.level=2
	# The same gallery may run after long drives and other tests. Search
	# the actual travelling families, including those past the park gates.
	var places:=[Vector2(292.,299.)]
	var registered:={}
	for cell in p.grid.values():
		for person in cell:
			if person.uid in registered or not person.mate:continue
			registered[person.uid]=true
			var b=person.mate
			if not (person.young or b.young) or person.kind==23 or b.kind==23:continue
			var v:Vector2=person.xz+person.facing.orthogonal()*6.41
			if p.passable(v,p.height(v)):places.append(v)
	places.append_array(SPOTS)
	for loc:Vector2 in places:
		snap(loc)
		for i in 17:
			step(10,.064)
			for a in p.locals:
				if not a.mate or a.off or a.joint_hold<=.0:continue
				var b=a.mate
				test(not b.off and a.joint_target==b.joint_target and a.joint_hold==b.joint_hold,"same hand target")
				test(a.xz.distance_to(b.xz)<=1.171,"no stretched arms")
				if a.joint_hold<.995:continue
				var tag:="parent" if a.young or b.young else "hands"
				if tag not in missing:continue
				var adult=b if a.young else a
				if not ready_for(adult,tag):continue
				if not await frame(adult,tag):continue
				test(adult.joint_hold>.9,"uninterrupted hold")
				missing.erase(tag)
				if missing.is_empty():
					var partner=pair(adult)
					if approach(adult,2.4,.51):
						key(KEY_V)
						step(10,.037)
						test(adult.joint_hold==.0 and partner.joint_hold==.0,"release during greeting")
					return
				break
			if not "parent" in missing and not loc in SPOTS:break
	test(missing.is_empty(),"hand holding "+str(missing))

func frame(a,topic:String)->bool:
	var b=pair(a)
	var span:=0.
	if b:span=a.xz.distance_to(b.xz)
	var center:=midpoint(a)
	var radius:=maxf(2.62,minf(5.5,2.77+.53*span))
	if a.role in ["leash","angler","stroller","bike"]:radius=3.62
	if a.role=="read":radius=2.23
	var forward:Vector2=a.physical_face()
	var angles:=[.68,-.68,1.15,-1.15,.21,-.21,1.57,-1.57]
	if a.role in ["angler","bike","run","talk","leash","play","skate"]:angles=[1.29,-1.29,1.52,-1.52,.98,-.98,1.85,-1.85,2.17,-2.17,.54,-.54]
	for theta:float in angles:
		var q:Vector2=Town.v2(center)+forward.rotated(theta)*radius
		var floor_y:float=p.height(q)
		if absf(floor_y-a.y)>.94 or not p.passable(q,floor_y):continue
		var camera:=Vector3(q.x,floor_y+1.66,q.y)
		if not p.social.clear_path(camera,p.social.head(a)) or not p.social.clear_path(camera,center):continue
		if b and not p.social.clear_path(camera,p.social.head(b)):continue
		var blocked:=false
		for other in p.locals+p.nearby_idlers:
			if other.off or other==a or other==b or other.xz.distance_squared_to(q)>36.:continue
			if Geometry2D.get_closest_point_to_segment(other.xz,q,Town.v2(center)).distance_to(other.xz)<.72:
				blocked=true
				break
		if blocked:continue
		stand(q,center)
		step(2,.019)
		if a.off:continue
		center=midpoint(a)
		look(center)
		seen[topic]=a.kind
		var expected:Dictionary={"couple":"couple","parent":"family","bike":"bike","stroller":"family","skate":"skate","read":"book","angler":"angler","brolly":"rain","ice":"angler","run":"run","wait":"wait","talk":"chat","exercise":"exercise","photo":"camera"}
		if expected.has(topic):
			var frame:Dictionary=p.social.moments.find(p,w.cam)
			test(frame.get("id","")==expected[topic],"photo subject "+topic+" found "+str(frame.get("id","missing")))
		print("Street portrait ",topic," ",a.uid," model ",a.kind," at ",a.xz," ",a.job," density ",p.level)
		await show(topic,10)
		return true
	return false

func find(needed:Array,sites:Array)->void:
	for loc:Vector2 in sites:
		if needed.is_empty():return
		snap(loc)
		step(86,.055)
		if loc==Vector2(-608,95) or loc==Vector2(84,821):
			for a in p.idlers:
				if a.skate:print("Skating site ",a.skate.site," approved ",a.state," active ",not a.off," at ",a.xz)
		var home:Vector3=w.position
		var eye:Transform3D=w.cam.global_transform
		for what:String in needed.duplicate():
			var candidates:=[]
			for a in p.locals+p.nearby_idlers:
				if ready_for(a,what):candidates.append(a)
			candidates.sort_custom(func(c,d)->bool:return loc.distance_squared_to(c.xz)<loc.distance_squared_to(d.xz))
			for actor in candidates:
				tried+=1
				var success:=await frame(actor,what)
				w.position=home
				w.cam.global_transform=eye
				w.eye=w.position.y
				p.tick(.01,w.cam.global_position,g.sky.night)
				if success:
					needed.erase(what)
					break

func service()->void:
	# Start at the published time, shortly before a scheduled stop. Let
	# the real traffic scheduler, queues and door timers do the rest.
	var road=w.town.streets
	var bus=road.line
	var transit=p.transit
	test(bus!=null and transit.stops.size()==10,"served platforms")
	if not bus:return
	p.level=2
	var views:={}
	var frameable:={}
	for stop:float in transit.stops:
		if stop>bus.trip.station or stop<25.:continue
		var point:Vector2=transit.stops[stop]
		var along:Vector2=bus.trip.heading(stop)
		var observer:=point+along*8.01-along.orthogonal()*.72
		var time:float=(float(road.DEPARTURES[3])+road.LEG_MINUTES*(stop-13.)/bus.trip.station)/60.
		sky(time)
		snap(observer)
		road.service(g.sky.hour,observer,true)
		if not bus.online or bus.s>=stop or stop-bus.s>22.:continue
		var before:int=transit.boarded
		var out:int=transit.alighted
		for i in 362:
			var dt:=.05
			p.tick(dt,w.cam.global_position,.0)
			road.move(dt,Town.v2(w.position))
			p.transit.follow(p)
			for passenger in transit.riders:
				var stage:String=passenger.stage
				if stage not in ["up","down"]:continue
				test(bus.doors>.84 and bus.v<.07,"stairs only at rest")
				test(passenger.actor not in p.nearby_idlers,"no duplicate passenger")
				if views.has(stage) or passenger.elapsed<.43:continue
				views[stage]=true
				var previous_pos:=w.position
				var previous_view:=w.cam.global_transform
				var direction:=1. if stage=="up" else -1.
				var a:Vector3=p.social.head(passenger.actor)
				var side:Vector2=-along.orthogonal()
				var eye:=Town.v2(a)+side*3.35+direction*along*1.83
				if not p.passable(eye,p.height(eye)):eye=point+along*direction*6.57
				stand(eye,a-Vector3.UP*.43)
				var frame:Dictionary=p.social.moments.find(p,w.cam)
				print("Open doors ",stage," on bus ",passenger.at," photo ",frame.get("id","")," actor ",passenger.actor.uid)
				if frame.get("id","")=="boarding":frameable[stage]=true
				hud.kind="capture"
				road.move(.0,eye)
				await show("bus_"+stage)
				hud.kind=""
				w.position=previous_pos
				w.cam.global_transform=previous_view
				w.eye=w.position.y
		print("City bus ",stop," boarded ",transit.boarded-before," alighted ",transit.alighted-out," passed by ",bus.s-stop)
		if transit.boarded>before and transit.alighted>out:break
	test(transit.boarded>0 and transit.alighted>0,"passengers at a live stop")
	test(frameable.has("up"),"picture of a passenger getting on the bus")
	test(frameable.has("down"),"picture of a passenger getting off the bus")

func skatepark()->void:
	sky(15.85)
	p.level=2
	snap(Vector2(-608.,95.))
	var skaters:={}
	for a in p.idlers:
		if a.skate and not a.off:skaters[a.skate.site]=a
	test(0 in skaters and 1 in skaters,"two bowl courses")
	if 0 not in skaters:return
	var rider=skaters[0]
	var route=rider.skate
	var before:float=rider.distance
	var highest:=.0
	for i in 290:
		step(1,.055)
		highest=maxf(highest,route.wheel_error)
		if not seen.has("park") and route.state==route.JUMP and route.progress>17.:
			await frame(rider,"park")
	test(rider.distance-before>15. and route.hops>0,"moving skateboard and jump")
	test(highest<.032,"four wheel contact")
	print("Concrete bowl ",rider.distance-before," m, ",route.hops," ollies, max wheel error ",highest)
	# Manual setting changes affect this plaza without a map jump. A live
	# game must not pop a rider out of existence in front of the observer.
	var old_q:=Town.v2(w.position)
	stand(old_q,midpoint(rider))
	sky(15.85,3,8)
	step(14,.08)
	test(not rider.off,"keep the observed rider during a weather transition")
	look(w.cam.global_position-(midpoint(rider)-w.cam.global_position))
	step(16,.08)
	test(rider.off and skaters[1].off,"winter break when out of sight")
	sky(15.85)
	g.setting("hour",15.85,false)
	step(1,.0)
	test(not rider.off,"return to a dry plaza")
	g.setting("hour",2.5,false)
	step(1,.0)
	test(rider.off,"quiet at night")
	g.setting("hour",16.7,false)
	step(1,.0)
	test(not rider.off,"daytime attendance")
	print("Plaza attendance ",not rider.off," at ",g.sky.hour)

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	g.staging=true
	hud.root.hide()
	screen_prefix="res://build/street_"
	var summer:=["run","stroller","couple","family","leash","bike","play","exercise","talk","read","photo","angler","call","bag","cup","wait","skate"]
	var bus_stops:=[]
	for stop:Array in w.town.streets.network.stops:bus_stops.append(Vector2(stop[0],stop[1]))
	for density:int in [1,2]:
		p.level=density
		sky(17.81 if density==1 else 9.18)
		await find(summer,SPOTS+bus_stops)
		if summer.is_empty():break
	test(summer.is_empty(),"activities "+str(summer))
	await linked()
	await skatepark()
	await service()
	var showers:=["brolly"]
	sky(16.72,2,4)
	p.level=2
	await find(showers,SPOTS)
	test(showers.is_empty(),"rain protection")
	var ice:=["ice"]
	sky(11.57,3,1)
	await find(ice,[Vector2(389.,-148.),Vector2(-749.,243.),Vector2(677.,-42.)])
	test(ice.is_empty(),"ice fishing")
	g.staging=false
	print("STREET ALBUM ",seen," from ",tried," angles. ",problems," problems, ",pictures," frames")
	return 0 if problems==0 else 1
