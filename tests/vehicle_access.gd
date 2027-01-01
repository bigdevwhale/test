extends SceneTree
## --headless --single-threaded-scene --script res://tests/vehicle_access.gd -- --city
## Use the real lots, walls, trees, roads, heights, traffic and schedule.
## Each parking spot must be selectable and can be exited, even if a
## straight start is impossible and a three-point turn is required.
const Film=preload("res://tests/vehicle_film.gd")
const Vehicles=preload("res://game/vehicles.gd")

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:assembled.emit()

var failures:=0
var checks:=0

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<12:push_error(what)
	failures+=1

func _initialize()->void:call_deferred("run")

func run()->void:
	if "--city" not in OS.get_cmdline_user_args():
		print("Supply -- --city to load the city and exercise every parking space")
		quit()
		return
	var g:=Stage.new()
	g.tour=PackedStringArray(["vehicle_access"])
	root.add_child(g)
	await g.assembled
	g.set_process(false)
	g.walker.set_process(false)
	g.pause(false)
	g.staging=false
	g.walker.active=true
	if "--quick" not in OS.get_cmdline_user_args():lots(g.walker,g.outing.drive)
	transfer(g.walker,g.outing)
	passenger(g.walker,g.outing)
	inventory(g.walker,g.outing.drive)
	print("Vehicle access ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func lots(w:Walker,car)->void:
	var street=w.town.streets
	var count:=0
	var selected:=0
	var escape:=0
	var narrow:=0
	var by_model:={}
	var old_eye:Vector3=street.parked_eye
	street.parked_eye=Vector3.INF
	var by_group:=range(street.stalls.size())
	by_group.sort_custom(func(i,j):return street.stall_model[i]<street.stall_model[j])
	for i:int in by_group:
		var pick:Dictionary=car.garage.stall_choice(street,i)
		var d:=Town.v2(pick.at.basis.z).normalized()
		var p:=Town.v2(pick.at.origin)
		var y:float=pick.at.origin.y
		var axis:=d.orthogonal()
		var can_reach:=false
		for delta:Vector2 in [Vector2(1.5,0),Vector2(-1.5,0),Vector2(0,-2.83),Vector2(0,2.83)]:
			var q:=p+axis*delta.x+d*delta.y
			if w.town.push(q,y).distance_squared_to(q)>.001:continue
			w.position=Vector3(q.x,y,q.y)
			w.yaw=atan2(q.x-p.x,q.y-p.y)
			w.cam.global_position=w.position+Vector3.UP*1.66
			var choice:Dictionary=car.garage.find(w,car)
			if choice.get("index",-99)==i:
				can_reach=true
				selected+=1
				break
		expect(can_reach,"No way to select stall %s"%i)
		car.dimensions(pick.group)
		if car.body.group!=pick.group:car.body.select_model(pick.group,pick.paint)
		if not car.garage.detach(w,car.road,pick):
			expect(false,"Cannot enter %s at %s"%[i,p])
			continue
		expect(not street.has_stall(i),"Duplicate after taking stall %s"%i)
		expect(p.distance_to(Town.v2(car.road.start))<.001,"Entry moved stall %s"%i)
		car.body.global_transform=pick.at*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		if car.entry.clearance(w,car)<.67:narrow+=1
		var free:=false
		for sign_dir:float in [1.,-1.]:
			var usable:=true
			for j in range(1,13):
				var q:=Town.v2(car.road.start)+d*sign_dir*.126*j
				if not car.road.fixed(w,q,d,y) or not car.road.terrain(w,q,d,y,true) or not car.road.dynamic(q,d):
					usable=false
					break
			if usable:
				free=true
				break
		if free:escape+=1
		expect(free or escape_path(w,car,p,d,y),"Cannot leave stall %s"%i)
		by_model[pick.group]=int(by_model.get(pick.group,0))+1
		count+=1
		expect(street.put_stall(i,pick.at,pick.group,pick.paint)==i,"Restore stall %s"%i)
		# Restoring the original mapping is not a new hazard in the street.
		street.returned_stalls.erase(i)
		expect(street.stall_paint[i]==pick.paint and street.stall_model[i]==pick.group,"Car changed at %s"%i)
	street.parked_eye=old_eye
	car.dimensions(0)
	for id:int in Vehicles.BODY:expect(by_model.get(id,0)>0,"Missing body %s"%id)
	expect(selected==street.stalls.size() and selected==count,"Some cars inaccessible")
	print("Stalls ",by_model,", found ",selected,", can take ",count,", straight exits ",escape,", tight doors ",narrow)

func escape_path(w:Walker,car,p:Vector2,d:Vector2,y:float)->bool:
	for side:float in [-1.,1.]:
		for sense:float in [1.,-1.]:
			var q:=p
			var dir:=d
			for turn in 12:
				var sign_dir:=sense if turn%2==0 else -sense
				for j in 35:
					var f:=dir.rotated(side*.012)
					var to:Vector2=q+dir.rotated(side*.006)*.053*sign_dir+(f-dir)*car.road.axle
					if not car.road.fixed(w,to,f,y) or not car.road.terrain(w,to,f,y,true) or not car.road.dynamic(to,f):break
					dir=f
					q=to
					if q.distance_to(p)>1.51:return true
	return false

func face(w:Walker,actor)->void:
	var ray:Vector2=Town.v2(w.position)-actor.position
	w.yaw=atan2(ray.x,ray.y)
	w.cam.rotation=Vector3(w.pitch,w.yaw,.0)

func transfer(w:Walker,out)->void:
	var street=w.town.streets
	var car=out.drive
	var source=car.garage
	var dt:=1./30.
	for tick in 14:street.move(dt,Vector2.ZERO)
	var pick:=Film.approaching(w,car)
	expect(not pick.is_empty(),"Moving traffic")
	if pick.is_empty():return
	var driver=pick.driver
	var count:int=street.stalls.size()
	var paint:Color=driver.finish
	paint.a=floorf(paint.a)
	w.put(pick.at.x,pick.at.y,.0,-.091)
	face(w,driver)
	expect(source.find(w,car).get("driver")==driver,"Look at the approaching car")
	w.yaw+=PI
	expect(source.find(w,car).get("driver")!=driver,"Driver behind the player")
	face(w,driver)
	out.choose("car")
	expect(source.requested==driver and not car.active and driver.online,"Call the moving car")
	out.choose("car")
	expect(not source.requested and not car.active and driver.online,"Cancel without taking another car")
	out.choose("car")
	for tick in 171:
		face(w,driver)
		out.update(dt)
		if car.active:break
		street.move(dt,pick.at)
	print("Driver ",driver.index," stopped at ",driver.position," speed ",driver.v," door clearance ",car.entry.room)
	expect(car.active and not driver.online and driver.v==.0,"Driver did not pull up")
	if not car.active:return
	expect(car.garage.finish==paint and car.body.group==driver.group,"Driver colour and number")
	expect(car.entry.handoff and car.garage.previous==driver,"Two drivers")
	var turns:=0
	var opened:=false
	for tick in 151:
		out.movement(dt)
		if not opened and car.body.door_amount>.56:
			turns+=1
			opened=true
		if car.body.door_amount<.06:opened=false
		if not car.entry.active:break
	expect(turns==2 and car.seated,"Door opens for both drivers")
	expect(out.leave_car(),"No safe exit")
	for tick in 65:out.movement(dt)
	expect(car.parked and not car.seated,"Left on foot")
	var at:Vector2=car.parked_at
	out.choose("car")
	expect(car.active and not car.entry.handoff,"Former driver reappeared")
	for tick in 61:out.movement(dt)
	out.reset()
	expect(street.stalls.size()==count+1 and street.has_stall(count),"Missing parked car")
	if not street.has_stall(count):return
	expect(street.stall_model[count]==driver.group and street.stall_paint[count]==paint,"Duplicate or changed vehicle")
	expect(Town.v2(street.stalls[count].origin).distance_to(at)<.03,"Changed location")
	expect(street.take_stall(count),"Cannot take parked car from traffic again")

func passenger(w:Walker,out)->void:
	var street=w.town.streets
	var bus=street.line
	if not bus:
		expect(false,"No local bus")
		return
	var s:float=bus.trip.stops[2]
	var point:Vector2=bus.trip.point(s)
	var at:Transform3D=street.aligned(point,bus.trip.heading(s))
	var walk:=at*Vector3(-3.71,.0,4.52)
	var hour:float=(float(street.DEPARTURES[3])+street.LEG_MINUTES*(s-58.)/bus.trip.station)/60.
	w.put(walk.x,walk.z,atan2(-at.basis.x.x,-at.basis.x.z),-.064)
	street.service(hour,point,true)
	print("Distance to scheduled stop ",s-bus.s)
	for i in 790:
		street.move(.05,Town.v2(walk))
		if bus.doors>.7:break
	print("Bus before C ",bus.online," at ",bus.position," doors ",bus.doors," v ",bus.v," walk ",walk," delta ",s-bus.s," option ",out.drive.garage.find(w,out.drive).get("kind","nothing"))
	out.choose("car")
	expect(out.mode=="bus" and out.bus.line==bus,"Board the scheduled bus")
	if out.mode!="bus":return
	var moving:=false
	for i in 1690:
		out.movement(.1)
		if out.mode!="bus":break
		street.move(.1,bus.position,true)
		out.bus.follow(w,.0)
		if not moving and bus.v>1.:
			out.key(KEY_C)
			expect(out.bus.request,"Request the next stop")
			out.key(KEY_C)
			expect(not out.bus.request,"Cancel the stop")
			out.key(KEY_E)
			moving=true
	print("Bus travelled ",bus.s-s," m, wait ",bus.wait," exit ",Town.v2(w.position))
	expect(moving and out.mode=="" and bus.doors>.61,"Exit when stopped")
	expect(Town.v2(w.position).distance_to(bus.position)<8. and Town.v2(w.position).distance_to(point)>20.,"Alight at the next stop")
	expect(w.town.push(Town.v2(w.position),w.position.y).distance_to(Town.v2(w.position))<.02,"Exit clear of walls")
	expect(is_equal_approx(w.cam.near,.06),"Walking camera restored")

# Park the remaining drivers in a snapshot of their actual lanes. Keep
# the road clear of false positives by withdrawing each body exactly once.
func inventory(w:Walker,car)->void:
	var street=w.town.streets
	var fleet:={}
	var taken:=0
	var total:=0
	for driver in street.fleet:
		if not driver.online or driver.group==2:continue
		total+=1
		var choice:Dictionary=car.garage.driver_choice(w,driver)
		driver.v=.0
		car.dimensions(driver.group)
		var acquired:bool=car.garage.detach(w,car.road,choice)
		if not acquired:
			print("Passenger car ",driver.index," near ",driver.position," blocked by ",car.road.hit_kind)
			continue
		taken+=1
		fleet[driver.group]=true
		expect(not driver.online and not street.take_driver(driver),"Driver acquired twice")
	print("Stopped vehicles on active lanes ",taken," / ",total)
	for id:int in Vehicles.BODY:expect(fleet.has(id),"Missing traffic model %s"%id)
	expect(taken==total,"Vehicle inaccessible on active lane")
