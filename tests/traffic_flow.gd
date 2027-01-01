extends SceneTree
## --headless --script res://tests/traffic_flow.gd
## Real route geometry and the actual fleet update, without loading the city.
const Traffic=preload("res://game/leisure/traffic.gd")
const Fleet=preload("res://tests/traffic.gd")
class Floor extends World:
	func ground(_x:float,_z:float)->float:return .0

var world:=Floor.new()
var town:=Town.new()
var line:=Traffic.new()
var routes:Array[Traffic.Trip]=[]
var failures:=0
var checks:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<8:push_error(what)
	failures+=1

func network()->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	var max_yaw:=.0
	var max_slip:=.0
	var worst_anchor:=.0
	var samples:=0
	for row in data.routes:
		var raw:=Curve2D.new()
		raw.bake_interval=.967
		for point in row.path:raw.add_point(Vector2(point[0],point[1]))
		var trip:=Traffic.Trip.new()
		trip.load_lane(row)
		routes.append(trip)
		check(trip.signals.size()==row.lights.size() and trip.stops.size()==row.stops.size(),"Missing stops or signals")
		for i in trip.signals.size():
			var station:float=row.lights[i][0]
			var s:float=trip.signals[i][0]
			var direction:=raw.sample_baked(station-1.6).direction_to(raw.sample_baked(station+1.6))
			check(trip.point(s).distance_to(raw.sample_baked(station))<.08 and direction.dot(trip.heading(s))>.99,"Wrong lane at a light")
			check(trip.signals[i][1]==row.lights[i][1],"Changed signal phase")
		for i in trip.stops.size():
			var err:=trip.point(trip.stops[i]).distance_to(raw.sample_baked(row.stops[i]))
			worst_anchor=maxf(worst_anchor,err)
			check(err<.21 and (i==0 or trip.stops[i]>trip.stops[i-1]),"Wrong station on the bus route")
		# Include the seam of the closed route. The body must move along
		# its own forward axis even at a join between overlapping arcs.
		var old:=trip.heading(.0)
		var prev:=trip.point(.0)
		for i in range(1,ceili(trip.length*10.)+1):
			var s:=minf(i*.1,trip.length)
			var pos:=trip.point(s)
			var next:=trip.heading(s)
			var dir:=pos-prev
			var turn:=absf(rad_to_deg(old.angle_to(next)))
			max_yaw=maxf(max_yaw,turn)
			check(next.is_normalized() and turn<5.2,"Sudden vehicle rotation")
			if dir.length_squared()>.001:
				var slip:=absf(rad_to_deg(dir.angle_to(old+next)))
				max_slip=maxf(max_slip,slip)
				check(slip<12.5,"Vehicle moved sideways or backwards")
			old=next
			prev=pos
			samples+=1
	print("%d routes, %d 10 cm steps, peak heading change %.2f deg, peak deviation %.2f deg, worst stop displacement %.3f m"%[routes.size(),samples,max_yaw,max_slip,worst_anchor])

func place(trip:Traffic.Trip,station:float,speed:float,cruise:float)->Traffic.Driver:
	var car:=Traffic.Driver.new()
	car.trip=trip
	car.s=station
	car.position=trip.point(station)
	car.ahead=trip.heading(station)
	car.v=speed
	car.cruise=cruise
	car.target=cruise
	car.index=line.fleet.size()
	line.fleet.append(car)
	return car

func reset()->void:
	line.fleet.clear()
	line.decided=0
	line.accumulator=.2
	line.cycle=19.

func approach(hz:float,lead_speed:float)->void:
	reset()
	var dt:=1./hz
	var trip:=Traffic.Trip.new()
	trip.curve.add_point(Vector2.ZERO)
	trip.curve.add_point(Vector2(700.,.0))
	trip.length=trip.curve.get_baked_length()
	var lead:Traffic.Driver
	if lead_speed>.0:
		lead=place(trip,54.34+(7. if lead_speed<5. else 9.),lead_speed,lead_speed)
	else:trip.signals=[[76.,0]]
	var driver:=place(trip,50.,lead_speed if lead else 10.,10.)
	var flashes:=0
	var braking:=false
	var last_accel:=.0
	var peak_jerk:=.0
	var closest:=INF
	for i in roundi(14.*hz):
		var now:=dt*i
		if now>=9.:line.cycle=3.
		var speed:=driver.v
		var station:=driver.s
		line.move(dt,driver.position+Vector2(0,20),true)
		var acceleration:=(driver.v-speed)/dt
		# Below a walking crawl the final submillimetre snap to zero
		# is checked as a complete stop instead of differentiating it.
		if maxf(speed,driver.v)>.05:peak_jerk=maxf(peak_jerk,absf(acceleration-last_accel)/dt)
		last_accel=acceleration
		var lamps:=floori(fposmod(driver.finish.a,1.)*8.)==2
		if not braking and lamps:flashes+=1
		braking=lamps
		check(absf(driver.s-station-driver.v*dt)<.00001,"Clipped a step")
		if lead:
			closest=minf(closest,lead.s-lead.half-driver.half-driver.s)
			if now>10.:check(absf(lead.v-driver.v)<.05,"Hunting behind a steady leader")
		elif now<9.:
			check(driver.s<=76.00001,"Ran a red light")
			if now>5.6:check(driver.v<.001 and driver.s>75.78 and lamps,"Did not settle on red")
	check(peak_jerk<15.,"Abrupt change in acceleration")
	if lead:check(closest>lead_speed+1.2 and flashes<=1,"Unsafe following or flickering brake lights")
	else:check(flashes==1 and driver.s>91. and not braking,"Red-light braking or green restart")
	print("%3d Hz, lead %.1f m/s, peak jerk %.2f m/s³, brake pulses %d"%[hz,lead_speed,peak_jerk,flashes])

func follow_player(hz:float)->void:
	reset()
	var dt:=1./hz
	var trip:=Traffic.Trip.new()
	trip.curve.add_point(Vector2.ZERO)
	trip.curve.add_point(Vector2(700.,.0))
	trip.length=trip.curve.get_baked_length()
	var w:=Walker.new()
	w.add_child(w.cam)
	w.town=town
	town.streets=line
	var road:=preload("res://game/leisure/car_contacts.gd").new()
	var driver:=place(trip,40.,6.,10.)
	var player:=driver.position+Vector2.RIGHT*(driver.half+road.LENGTH+9.)
	var speed:=6.
	var accel:=.0
	var variation:=.0
	var nearest:=INF
	for i in roundi(17.*hz):
		var now:=i*dt
		if now>=8.:speed=move_toward(speed,.0 if now<12. else 6.,dt*(8. if now<12. else 3.))
		player.x+=speed*dt
		var previous:=driver.v
		road.traffic(w,Vector2.RIGHT,dt,player)
		line.move(dt,player)
		var a:=(driver.v-previous)/dt
		nearest=minf(nearest,player.x-driver.position.x-driver.half-road.LENGTH)
		if now<8.:variation+=absf(a-accel)
		elif now>11.45 and now<12.:check(driver.v<.035,"Did not wait behind the player")
		accel=a
	check(nearest>.26 and nearest<1. and driver.v>4.5,"Player clearance or restart")
	check(variation<9.,"Follower kept braking behind steady player")
	print("%3d Hz player clearance %.3f m, acceleration variation %.2f m/s²"%[hz,nearest,variation])
	w.free()

func left_turn(hz:float)->void:
	reset()
	var dt:=1./hz
	line.cycle=.9
	var turn:=place(routes[2],routes[2].curve.get_closest_offset(Vector2(-188.02,1118.24)),2.23,9.34)
	var straight:=place(routes[4],routes[4].curve.get_closest_offset(Vector2(-163.14,1113.72)),2.23,9.34)
	var nearest:=INF
	var initial:=turn.s
	var slowest:=INF
	for i in roundi(10.*hz):
		line.move(dt,Vector2(-172.,1120.),true)
		var delta:=turn.position-straight.position
		nearest=minf(nearest,delta.length())
		if i<4*hz:slowest=minf(slowest,turn.v)
		check(not Fleet.overlap_at(turn,straight),"Left turn through oncoming traffic")
	check(turn.s>initial+25. and straight.position.x< -198.,"Junction did not clear")
	print("%3d Hz left turn, closest %.3f m, slowest %.2f m/s"%[hz,nearest,slowest])

func _initialize()->void:
	line.host=town
	line.world=world
	line.lights=ShaderMaterial.new()
	line.radii[0]=.32
	for i in Traffic.Vehicles.SLOT_COUNT:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=BoxMesh.new()
		batch.instance_count=2
		line.batches.append(batch)
	network()
	for hz:float in [10.,20.,30.,60.,120.]:
		for velocity:float in [.0,3.,6.]:approach(hz,velocity)
		left_turn(hz)
		follow_player(hz)
	town.free()
	world.free()
	print("Traffic flow ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
