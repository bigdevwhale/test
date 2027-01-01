extends SceneTree
## Standalone route checks. No city, rendering, network or moving agents.
const Route = preload("res://game/leisure/car_route.gd")
const Atlas = preload("res://game/atlas.gd")
const Tips = preload("res://game/residents/tips.gd")
const START := Vector2(45.98,-1.28)
const DRIVER := {"active":true,"heading":-PI*.5}
class Flat extends World:
	func ground(_x:float,_z:float) -> float:return .0

var failures := 0
var w := Walker.new()
var nav := Route.new()
var driver := DRIVER.duplicate()


func check(ok:bool,what:String) -> void:
	if not ok:
		push_error(what)
		failures+=1


func go(at:Vector2,title:String,pin:Vector2,face:=Vector2.RIGHT) -> void:
	w.position = Vector3(at.x,0.,at.y)
	driver.heading = -atan2(face.x,-face.y)
	nav.tick(.2,w,driver,title,pin)


func _initialize() -> void:
	var started := Time.get_ticks_usec()
	nav.setup(w)
	print("Open graph %.2f ms, %d nodes, %d streets"%[(Time.get_ticks_usec()-started)/1000.,nav._net.points.size(),nav._net.streets.size()])
	var spots:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var tips := Tips.new()
	tips.setup({"d":spots},{})
	var pins:Dictionary = {}
	for row:Array in Atlas.PLACES:pins[row[0]]=Vector2(row[1],row[2])
	pins.merge(tips.points,true)
	var slowest := .0
	var total := .0
	for title:String in pins:
		var pin:Vector2 = pins[title]
		started = Time.get_ticks_usec()
		go(START,title,pin)
		var ms := (Time.get_ticks_usec()-started)/1000.
		slowest = maxf(slowest,ms)
		total+=ms
		if ms>4. or nav.state!="road" or title in ["Маяк","Колесо обозрения","Станок-качалка","Беседка на аллее","Мечеть Ихлас","Свято-Троицкий храм","Станция Письмянка","Торговые ряды","Центральный рынок"]:
			print("%s %s %.1f m + %.1f m at %s, turn %.1f deg in %.1f m, %.2f ms"%[title,nav.state,nav.distance,nav.walk,nav.park_at,rad_to_deg(nav.turn),nav.before,ms])
		check(nav.state in ["road","park"],"%s inaccessible: %s"%[title,nav.reason])
		if nav.state!="road":continue
		check(nav.walk+0.01>=nav.park_at.distance_to(pin),"%s walk underestimates straight line"%title)
		check(nav.before>=.0 and nav.before<=nav.distance+.001,"%s inconsistent manoeuvre distance"%title)
		check(nav.path.size()>=2 and nav.path[-1].distance_to(nav.park_at)<.01,"%s path leaves road"%title)
	print("Route batch %d pins, avg %.3f ms, max %.2f ms"%[pins.size(),total/pins.size(),slowest])
	if "--coverage" in OS.get_cmdline_user_args():
		coverage()
		one_way_coverage()
	connections(pins)
	outskirts()
	junction()
	near_parking()
	barrier()
	for key:String in ["Маяк","Станция Письмянка","Торговые ряды","Свято-Троицкий храм","Мечеть Ихлас"]:follow(key,pins[key])
	nav.clear()
	check(nav.state.is_empty() and nav.path.is_empty(),"Explicit stop clears guidance")
	print("Driving checks completed with %d failure(s)"%failures)
	w.cam.free()
	w.free()
	quit(1 if failures else 0)


func outskirts() -> void:
	# Streets on both sides of the eastern ridge. Reject a distant pedestrian
	# fallback, wrong same-name street, or a connection that works outbound only.
	var marks:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/streets.json"))
	for title:String in ["Луговая улица","Сиреневая улица","улица Подгорье","улица Энергетиков"]:
		var p:Array = marks[title]
		var pin := Vector2(p[0],p[1])
		go(START,title,pin)
		check(nav.state=="road" and nav.walk<8. and nav.park_at.distance_to(pin)<6.,title+" needs its own roadside stop")
		if nav.state!="road":continue
		var waypoint := Vector2(3489.26,154.71) if pin.y<0. else Vector2(4219.99,1931.96)
		var nearest := INF
		for i in range(1,nav.path.size()):
			var q := Geometry2D.get_closest_point_to_segment(waypoint,nav.path[i-1],nav.path[i])
			nearest = minf(nearest,q.distance_to(waypoint))
		check(nearest<1.,title+" must use its surveyed approach")
		if pin.y<0.:
			var support := Vector2(3633.014,-16.233)
			var spacing := INF
			for i in range(1,nav.path.size()):
				var q := Geometry2D.get_closest_point_to_segment(support,nav.path[i-1],nav.path[i])
				spacing=minf(spacing,q.distance_to(support))
			check(spacing>1.5 and spacing<1.8,"Pass between the gas arch support and the asphalt edge")
		var back := nav.path[-1].direction_to(nav.path[-2])
		var stop := nav.park_at
		print("%s %.1f m by road, %.1f m on foot (stop %s)"%[title,nav.distance,nav.walk,stop])
		go(stop,"Обратно",START,back)
		check(nav.state=="road" and nav.walk<8.,title+" must have a return trip")
		follow(title,pin)
	# Support pole and its splayed brace on the south edge of Kolkhoznaya.
	go(Vector2(3055.,357.),"Колхозная",Vector2(3354.5,235.5))
	var pole := Vector2(3075.4,370.9)
	var gap := INF
	for i in range(1,nav.path.size()):
		gap=minf(gap,pole.distance_to(Geometry2D.get_closest_point_to_segment(pole,nav.path[i-1],nav.path[i])))
	check(nav.state=="road" and gap>1.8 and gap<3.,"Keep the approach inside the paved mouth and away from the pole")


func junction() -> void:
	var target := Vector2(-13.,145.)
	var title := "Метка"
	var west := Vector2(-1,1).normalized()
	go(Vector2(44,141),title,target,west)
	check(nav.state=="road" and nav.turn>1.3 and nav.turn<1.9 and nav.before>35. and nav.before<50.,"Approach a right turn")
	var old := nav.distance
	var missed := Vector2(-11,202)
	go(missed,title,target,west)
	check(nav.state=="road" and nav.distance>old-10. and nav.path[0].distance_to(missed)<2. and absf(nav.turn)>3.,"Missed turn reroutes from current street")
	go(missed,title,target,-west)
	check(nav.turn< -1.3 and nav.turn> -1.9,"Return to the junction for a left turn")
	go(target,title,target)
	check(nav.state=="park" and nav.before==0. and nav.turn==0. and nav.distance==0. and nav.path.is_empty(),"Arrival clears driving arrow")
	go(START,title,Vector2(124,1))
	check(nav.state=="road" and nav.distance>75. and nav.distance<82. and nav.turn==0.,"Moving the same marker changes route")
	go(START,title,Vector2(124,1),Vector2.LEFT)
	check(absf(nav.turn)>3. and nav.before==0.,"Opposite direction requests a U-turn")
	go(Vector2(282.,705.),title,Vector2(270.,694.),Vector2.ONE.normalized())
	check(nav.state=="road" and nav.distance>90. and (nav.path[1]-nav.path[0]).dot(Vector2.ONE)>0.,"One-way street cannot be reversed")
	go(Vector2(1114.,93.),title,Vector2(1071.,101.),Vector2(-1.,.4).normalized())
	check(nav.state=="road" and nav.before<14. and nav.turn>.55,"A shallow circular exit is a right fork")
	go(Vector2(3498.,148.),title,Vector2(435.,572.))
	check(nav.state=="road","The Kolkhoznaya intersection now reaches the centre")
	# The southern service road still has no continuous link to town.
	go(Vector2(135.28,3999.90),title,Vector2(435.,572.))
	check(nav.state=="unavailable" and not nav.reason.is_empty(),"Isolated road cannot be joined to centre")
	go(START,title,Vector2(712.,37.))
	check(nav.state=="unavailable" and nav.path.is_empty(),"No driving endpoint inside an open lake")
	go(Vector2(712.,37.),title,Vector2(435.,572.))
	check(nav.state=="unavailable","No vehicle route starts in a lake")
	go(START,title,Vector2(-4800.,-2200.))
	check(nav.state=="unavailable" and nav.walk==0. and nav.turn==0.,"Pin beyond town")
	go(START,title,Vector2.INF)
	check(nav.state.is_empty() and nav.path.is_empty(),"Clearing an invalid pin")
	driver.active = false
	go(START,title,target)
	check(nav.state.is_empty(),"Walking hides the car guide")
	driver.active = true


func follow(title:String,pin:Vector2) -> void:
	go(START,title,pin)
	var route := nav.path.duplicate()
	var previous := nav.distance
	var travel := .0
	for k in range(1,route.size()):
		var a := route[k-1]
		var b := route[k]
		var span := a.distance_to(b)
		var heading := a.direction_to(b)
		var right := Vector2(-heading.y,heading.x)
		var count := maxi(1,ceili(span/4.))
		for j in range(1,count+1):
			var p := a.lerp(b,float(j)/count)+right*1.35
			go(p,title,pin,heading)
			if nav.state=="park":break
			if nav.state!="road" or nav.distance>previous+4.:
				check(false,"%s lost route at %s, previous %.1f, current %.1f"%[title,p,previous,nav.distance])
				return
			previous = nav.distance
			travel+=span/count
		if nav.state=="park":break
	check(nav.state=="park" and nav.park_at.distance_to(pin)<=nav.walk+10.,"%s follows road all the way to drop-off"%title)
	print("Followed %s for %.1f m"%[title,travel])

func barrier() -> void:
	# Two lightweight collision objects, no city build and no scene tree.
	w.world = Flat.new()
	w.town = Town.new()
	w.town.world = w.world
	var left := Vector2(70,-12)
	var right := Vector2(70,12)
	w.town.rail(left,right)
	var goal := Vector2(124,1)
	go(START,"Объезд",goal)
	check(nav.state=="road" and nav.distance>300. and absf(nav.turn)>3.,"A fixed rail closes both lanes and forces a different road")
	for i in range(1,nav.path.size()):
		check(Geometry2D.segment_intersects_segment(nav.path[i-1],nav.path[i],left,right)==null,"No segment may cut through the closure")
	nav.clear()
	w.town.free()
	w.world.free()
	go(START,"Дорога открыта",goal)
	check(nav.state=="road" and nav.distance<82.,"Temporary closures do not leak into a new trip")


func connections(pins:Dictionary) -> void:
	var landings := {}
	var headings := {}
	for key:String in ["Колесо обозрения","Маяк","Станок-качалка","Беседка на аллее","Мечеть Ихлас","Свято-Троицкий храм","Станция Письмянка","Торговые ряды","Центральный рынок"]:
		go(START,key,pins[key])
		if nav.state=="road":
			var heading := nav.path[-2].direction_to(nav.path[-1])
			landings[key] = nav.park_at+Vector2(-heading.y,heading.x)*1.28
			headings[key] = heading
	check(landings.size()==9,"All nine main stops must be reachable")
	var legs := 0
	for origin:String in landings:
		for destination:String in landings:
			if origin==destination:continue
			nav.clear()
			go(landings[origin],destination,pins[destination],headings[origin])
			check(nav.state in ["road","park"],"%s to %s cannot be driven"%[origin,destination])
			legs+=1
	print("%d trips between artist sites and both markets"%legs)


func coverage() -> void:
	# Optional full gazetteer check: --script res://tests/car_route.gd -- --coverage
	for dataset:String in ["addresses","streets"]:
		var marks:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+dataset+".json"))
		var tails := PackedFloat32Array()
		for title:String in marks:
			var p:Array = marks[title]
			go(START,title,Vector2(p[0],p[1]))
			if nav.state in ["road","park"]:tails.append(nav.walk)
			else:
				check(false,"No road to %s (%s)"%[title,nav.reason])
		tails.sort()
		check(not tails.is_empty(),dataset+" missing")
		if tails.is_empty():continue
		print("%s %d/%d, median %.1f, 95th percentile %.1f, longest %.1f m on foot"%[dataset,tails.size(),marks.size(),tails[tails.size()>>1],tails[int(.95*tails.size())],tails[-1]])


func near_parking() -> void:
	# Long one-way segment by the central market. Checking only A* distance
	# made a marker a centimetre behind the car demand an 812 m circuit.
	var a := Vector2(530.52069,852.67047)
	var b := Vector2(454.97519,933.70190)
	var centre := a.lerp(b,.5)
	var d := a.direction_to(b)
	var right := Vector2(-d.y,d.x)
	var title := "Рядом"
	for side:float in [.0,1.35,3.8]:
		var place := centre+right*side
		for gap:float in [-14.,-10.,-7.,-4.,-.01,.0,.01,4.,7.]:
			nav.clear()
			var pin := place+d*gap
			go(place,title,pin,d)
			check(nav.state=="park" and nav.path.is_empty() and nav.turn==0. and nav.before==0. and nav.distance==0.,"Nearby marker %.2f m, lane %.2f m"%[gap,side])
			check(absf(nav.walk-absf(gap))<.05,"Near arrival uses the car position")
			go(place,title,pin,d)
			check(nav.state=="park","A nearby arrival stays settled")
		for gap:float in [-16.,-28.]:
			go(place,title,place+d*gap,d)
			check(nav.state=="road" and nav.distance>100. and (nav.path[1]-nav.path[0]).dot(d)>0.,"A farther pin behind still requires a legal loop")
		go(place,title,place-d*16.,d)
		go(place-d*3.,title,place-d*16.,d)
		check(nav.state=="park" and absf(nav.walk-13.)<.05,"Closing in on the initial projection from behind")
		go(place,title,place+d*36.,d)
		go(place-d*4.,title,place+d*36.,d)
		check(nav.state=="road" and absf(nav.distance-40.)<.05,"Backing up updates distance instead of clamping to the starting point")
		go(place,title,place+d*12.,d)
		check(nav.state=="road" and absf(nav.distance-12.)<.05,"A stop up the road still has a forward approach")
		go(place+d*5.,title,place+d*12.,d)
		check(nav.state=="park","Parking engages at the projected seven-metre boundary")
		go(place+d*16.,title,place+d*12.,d)
		check(nav.state=="park" and absf(nav.walk-4.)<.05,"Rolling a few metres past the stop keeps the walk estimate")
		go(place+d*32.,title,place+d*12.,d)
		check(nav.state=="road" and nav.distance>100.,"Leaving the arrival area starts a legal route again")
	# Only the roadside projection of the market is close. The pin itself is
	# across its plaza and the driver still needs a walking estimate.
	go(centre,title,centre-d*.01+right*18.,d)
	check(nav.state=="park" and nav.walk>=17.99 and nav.path.is_empty(),"Close projection of a more distant pin")
	var initial := nav._net.closest(centre,d)
	nav._net.close_road(int(initial.y),centre+d*3.)
	check(not nav._net.local_stop(initial,centre,centre+d*6.).is_finite(),"A nearby marker must still respect a fixed closure")
	nav.clear()
	# The projection may fall on the preceding segment at a surveyed node.
	go(a+d*2.,title,a-d*2.,d)
	check(nav.state=="park","A nearby stop across a node split is still close")
	print("Nearby one-way drop-offs checked at three lateral offsets")

func one_way_coverage() -> void:
	var tested := 0
	for e:Vector4 in nav._net.streets:
		var flags := int(e.z)
		if not flags&Route.Network.ONE or flags&Route.Network.CIRCLE:continue
		var a := nav._net.points[int(e.x)]
		var b := nav._net.points[int(e.y)]
		if a.distance_to(b)<4.:continue
		var place := a.lerp(b,.5)
		var heading := a.direction_to(b)
		nav.clear()
		go(place,"Метка за машиной",place-heading,heading)
		check(nav.state=="park" and absf(nav.walk-1.)<.02 and nav.path.is_empty(),"One metre behind on a one-way at %s"%place)
		tested+=1
	check(tested>300,"Unexpectedly few full-length one-way segments")
	print("Checked one-metre stops on %d one-way segments"%tested)

