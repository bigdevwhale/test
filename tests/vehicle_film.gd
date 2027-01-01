extends RefCounted
## Active city exercise. LN_REEL=vehicles,board,busride with shots=film_city
## records the real UI, entry and exit, hands and the scheduled bus.
## Append hail to test a handover from a driver already on the road.
const Specs=preload("res://game/leisure/vehicle_specs.gd")

func menu(f)->void:
	var g=f.g
	var car=g.outing.drive
	f.sky(16.5)
	f.snap(Vector2(292.,299.))
	f.hud.root.show()
	await f.wait_frames(8)
	f.key(KEY_K)
	f.test(f.hud.kind=="garage","open the fleet on foot")
	if f.hud.kind!="garage":return
	var gallery=f.hud.sheet.get_child(-1)
	await f.wait_frames(12)
	f.begin("showroom")
	for id:int in [35,36,38,39,37]:
		gallery.choose(Specs.Vehicles.BODY.find(id))
		if id==39:gallery.colour(7)
		var frames:=45 if id==37 else 33
		for i in frames:
			gallery.studio.angle=.57+1.6*float(i)/frames
			if i==23 and id==37:gallery.colour(4)
			await f.next()
	f.end()
	var paint:Color=gallery.pigment
	gallery.depart()
	f.test(car.active and car.spec.group==37 and car.garage.finish==paint,"chosen car and paint delivered")
	if not car.active:return
	f.begin("coupe")
	for i in 211:
		if i==121:f.key(KEY_TAB)
		f.w.auto=Vector2.UP if i>=53 and i<166 else Vector2.ZERO
		g.outing.movement(f.FRAME)
		await f.next()
	f.end()
	f.w.auto=Vector2.ZERO
	print("Coupe after start ",car.speed*3.6," km/h, ",car.travelled," m, door room ",car.entry.room)
	f.test(car.travelled>24. and not car.entry.active and car.body.inside,"leave in coupe and switch camera")
	f.key(KEY_TAB)
	f.key(KEY_TAB)
	g.outing.reset()

func parking(f,point:Vector2,tag:String,hour:float,cabin:=false)->void:
	var street=f.w.town.streets
	var outing=f.g.outing
	var car=outing.drive
	var index:=-1
	for i in street.stalls.size():
		if Town.v2(street.stalls[i].origin).distance_squared_to(point)<.0225:
			index=i
			break
	f.test(index>=0,"parked car near "+tag)
	if index<0:return
	var pose:Transform3D=street.stalls[index]
	var model:int=street.stall_model[index]
	var finish:Color=street.stall_paint[index]
	var walk:=pose*Vector3(3.21,.0,-1.44)
	var delta:=walk-pose.origin
	f.sky(hour)
	f.snap(Town.v2(walk),atan2(delta.x,delta.z),-.209)
	f.hud.root.show()
	await f.wait_frames(13)
	var choice:Dictionary=car.garage.find(f.w,car)
	print("Boarding ",index," ",model," ",tag," selected ",choice.get("index",-2))
	f.test(choice.get("index",-1)==index,"correct vehicle targeted at "+tag)
	if choice.get("index",-1)!=index:return
	car.view_mode=car.DRIVER if cabin else car.CHASE
	f.begin(tag)
	await f.wait_frames(35)
	f.key(KEY_C)
	f.test(car.active and not street.has_stall(index) and car.entry.active,"open driver door")
	if not car.active:
		f.end()
		return
	f.test(car.body.group==model and car.garage.finish==finish and car.body.plate==floori(finish.a),"identity preserved")
	var swing:=.0
	for i in 161:
		f.w.auto=Vector2.UP if i>=56 and i<106 else Vector2.DOWN if i>=106 and car.speed>.01 else Vector2.ZERO
		outing.movement(f.FRAME)
		swing=maxf(swing,car.body.door_amount)
		await f.next()
	f.w.auto=Vector2.ZERO
	print("Trip ",tag," ",car.travelled," m, speed ",car.speed,", door ",swing,", camera ",car.view_mode)
	f.test(swing>.64 and car.travelled>4. and car.speed<.1,"open, enter, move, stop")
	f.key(KEY_C)
	for i in 53:
		outing.movement(f.FRAME)
		await f.next()
	f.end()
	f.test(car.parked and not car.entry.active,"leave at new location")
	var target:Vector2=car.parked_at
	car.clear_park()
	f.test(street.has_stall(index) and target.distance_to(Town.v2(street.stalls[index].origin))<.03,"same car back in city")
	outing.reset()
	car.view_mode=car.CHASE

func bus_trip(f)->void:
	var street=f.w.town.streets
	var bus=street.line
	if not bus:return
	var s:float=bus.trip.stops[2]
	var point:Vector2=bus.trip.point(s)
	var at:Transform3D=street.aligned(point,bus.trip.heading(s))
	var walk:=at*Vector3(-3.71,.0,4.52)
	var time:float=(float(street.DEPARTURES[3])+street.LEG_MINUTES*(s-58.)/bus.trip.station)/60.
	f.sky(time)
	f.snap(Town.v2(walk),atan2(-at.basis.x.x,-at.basis.x.z),-.064)
	f.hud.root.show()
	street.service(f.g.sky.hour,point,true)
	for i in 790:
		f.p.tick(.05,f.w.cam.global_position,.0)
		street.move(.05,Town.v2(walk))
		f.p.transit.follow(f.p)
		if f.p.transit.doors_open:break
	f.test(f.p.transit.doors_open,"bus doors at a scheduled stop")
	if not f.p.transit.doors_open:return
	await f.wait_frames(8)
	f.begin("passenger")
	await f.wait_frames(17)
	f.key(KEY_C)
	f.test(f.g.outing.mode=="bus","sit in the scheduled bus")
	if f.g.outing.mode!="bus":
		f.end()
		return
	for i in 441:
		if i in [164,303,371]:f.key(KEY_TAB)
		f.g.outing.movement(f.FRAME)
		await f.next()
	f.end()
	var ride=f.g.outing.bus
	print("Bus passenger ",Town.v2(walk).distance_to(bus.position)," m, v ",bus.v)
	f.test(ride.line==bus and bus.online and f.w.cam.global_transform.is_finite(),"on the original bus")
	f.key(KEY_BACKSPACE)
	f.test(f.g.outing.mode=="" and Town.v2(f.w.position).distance_to(Town.v2(walk))<.01,"return to boarding stop")

# Find a real car on a straight, visible stretch without moving it or
# changing the traffic lights. Prefer a car with a passenger for filming.
static func approaching(w:Walker,car) -> Dictionary:
	var street=w.town.streets
	var best:={}
	var priority:=INF
	for actor in street.fleet:
		if actor.group==2 or not actor.online or actor.v<4.2 or actor.v>11.8 or actor.gap<21.:continue
		var point:Vector2=actor.trip.point(actor.s+16.)
		var d:Vector2=actor.trip.heading(actor.s+16.)
		if d.dot(actor.ahead)<.994:continue
		var walk:=point-d.orthogonal()*2.68
		var height:=w.world.ground(walk.x,walk.y)
		if w.town.push(walk,height).distance_to(walk)>.01 or w.flora_push(walk).distance_to(walk)>.01:continue
		var pose:Transform3D=street.aligned(point,d)
		var eye:=pose*Vector3(3.91,1.66,-1.47)
		car.road.origin=Vector2.INF
		if car.road.camera_clearance(w,pose.origin+Vector3.UP,eye)<.95:continue
		var clear:=true
		for other in street.fleet:
			if other!=actor and other.online and other.position.distance_squared_to(point)<17.*17.:
				clear=false
				break
		if not clear:continue
		var score:=point.distance_to(Vector2(230.,300.))*.00046
		if ((actor.index+1)*13+actor.group*19)%7>1:score+=1.36
		if actor.group in [38,39,4,1]:score-=.44
		if score>=priority:continue
		priority=score
		best={"driver":actor,"at":walk}
	return best

func hail(f)->void:
	var outing=f.g.outing
	var car=outing.drive
	var street=f.w.town.streets
	f.sky(17.16)
	var choice:=approaching(f.w,car)
	f.test(not choice.is_empty(),"a moving driver in sight")
	if choice.is_empty():return
	var actor=choice.driver
	var delta:Vector2=choice.at-actor.position
	f.snap(choice.at,atan2(delta.x,delta.y),-.071)
	f.hud.root.show()
	car.view_mode=car.CHASE
	await f.wait_frames(6)
	f.begin("hail")
	for i in 12:
		f.look(street.aligned(actor.position,actor.ahead).origin+Vector3.UP*.96)
		await f.next()
	var plate:=floori(actor.finish.a)
	var initial:float=actor.v
	var target:Dictionary=car.garage.find(f.w,car)
	print("Call ",actor.index,", car ",actor.group," at ",actor.position," v=",initial,", target=",target.get("kind","none"))
	f.test(initial>1. and target.get("driver")==actor,"target the actual moving car")
	if target.get("driver")!=actor:
		f.end()
		return
	f.key(KEY_C)
	f.test(car.garage.requested==actor and not car.active,"request stop without taking a moving car")
	var waiting:=0
	while waiting<142 and car.garage.requested:
		waiting+=1
		f.look(street.aligned(actor.position,actor.ahead).origin+Vector3.UP*.96)
		await f.next()
	print("Stopped after ",waiting," frames, v ",actor.v," room ",car.entry.room,", at ",actor.position," walk ",choice.at)
	f.test(car.active and not actor.online and car.body.plate==plate and car.garage.previous==actor,"same stopped car and driver")
	if not car.active:
		f.end()
		return
	var exiting:=.0
	var boarding:=.0
	for i in 219:
		if car.entry.active:
			if car.entry.handoff:exiting=maxf(exiting,car.body.door_amount)
			else:boarding=maxf(boarding,car.body.door_amount)
		f.w.auto=Vector2.UP if i>=113 and i<192 else Vector2.ZERO
		outing.movement(f.FRAME)
		await f.next()
	f.w.auto=Vector2.ZERO
	f.end()
	print("Transfer ",exiting," / ",boarding," travel ",car.travelled)
	f.test(exiting>.59 and boarding>.59 and car.travelled>9.,"driver changes and leaves in the same car")
	outing.reset()
