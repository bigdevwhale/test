extends RefCounted

static func run(town: Town) -> int:
	var road:=town.streets
	var bus=road.line
	if not bus or road.fleet.filter(func(d):return d.group==2).size()!=1:
		push_error("Expected one vehicle on service 5")
		return 1
	var spectator:=Vector2(300,300)
	var slots:=0
	var last:=-1
	for minute in 1440:
		road.service(float(minute)/60.,spectator,true)
		if bus.online and last!=road.last_duty:slots+=1
		if bus.online and (minute<360 or minute>=1150 or minute>=670 and minute<760):
			push_error("Outside published service hours")
			return 1
		last=road.last_duty
	if slots!=18:
		push_error("Expected 9 outbound and 9 estimated inbound bus runs, found %d"%slots)
		return 1
	print("Single bus, 9 scheduled departures and 9 return legs, no service at night")
	# Place the test in the approach to a real stop. Normal game starts do
	# not force a vehicle to appear in front of this or any other stop.
	var x:float=float(bus.trip.stops[1])-48.
	road.service(6.+.5*x/bus.trip.station,spectator,true)
	var observed_open:=false
	var observed_departure:=false
	var starts:=[]
	var moved:=[]
	var waited:={}
	var overlap:={}
	var moving:=0
	var ms:=Time.get_ticks_msec()
	for car in road.fleet:
		starts.append(car.s)
		moved.append(0.)
		if car.group==2:
			print("bus ",car.index," ",car.position," s ",snappedf(car.s,.1))
	for step in 850:
		road.move(.1,Vector2(300,300))
		if bus.doors>.73:
			if bus.v>.03:
				push_error("Bus moving with doors open")
				return 1
			observed_open=true
		if observed_open and bus.v>.38:observed_departure=true
		for car in road.fleet:
			if car.wait>0.:waited[car.index]=true
			if not car.position.is_finite() or not car.ahead.is_normalized():
				push_error("Invalid on-road transform")
				return 1
			moved[car.index]+=fposmod(car.s-float(starts[car.index]),car.trip.length)
			starts[car.index]=car.s
			if step%6!=0:continue
			for b in road.fleet:
				if b.index<=car.index or b.position.distance_squared_to(car.position)>42.:continue
				var d:=b.position-car.position
				var angle:=b.ahead.dot(car.ahead)
				if absf(angle)>.94 and absf(car.ahead.cross(d))<1.755 and absf(car.ahead.dot(d))<car.half+b.half-.14:
					var key:=Vector2i(car.index,b.index)
					if not overlap.has(key):
						overlap[key]=step
						if overlap.size()<=6:print("overlap ",key," at ",car.position," ",b.position," step ",step)
	var blocked:=[]
	for car in road.fleet:
		if moved[car.index]<55:blocked.append([car.index,car.position])
		if car.v>1.:moving+=1
	print(road.fleet.size()," vehicles, ",moving," rolling, ",waited.size()," buses served stops, ",overlap.size()," close pairs in 85 s, ",blocked.size()," blocked, ",Time.get_ticks_msec()-ms," ms")
	for k in mini(6,blocked.size()):print("blocked ",blocked[k])
	var success:=moving>road.fleet.size()*.6 and not waited.is_empty() and blocked.is_empty() and overlap.is_empty() and observed_open and observed_departure
	return 0 if success else 1
