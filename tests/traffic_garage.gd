extends SceneTree
## --headless --script res://tests/traffic_garage.gd
## Exercise the real parking data, driver allocation and level transitions
## using placeholder geometry, without loading the rest of the city.
const Traffic=preload("res://game/leisure/traffic.gd")
const Vehicles=Traffic.Vehicles
const Parking=Traffic.Parking
const Fleet=preload("res://tests/traffic.gd")
const Contacts=preload("res://game/leisure/car_contacts.gd")
class Floor extends World:
	func ground(_x:float,_z:float)->float:return .0

var world:=Floor.new()
var town:=Town.new()
var line:=Traffic.new()
var checks:=0
var failed:=0
var models:={}
var test_index:=-1

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failed<8:push_error(what)
	failed+=1

func start()->void:
	town.world=world
	town.streets=line
	town.d=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	line.network=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	line.host=town
	line.world=world
	line.lights=ShaderMaterial.new()
	var shape:=BoxMesh.new()
	for i in Vehicles.SLOT_COUNT:line.models[i]=shape
	for group:int in Vehicles.BODY+[2]:line.radii[group]=Vehicles.measure(group).w
	for i in 2:
		var lamp:=SpotLight3D.new()
		town.add_child(lamp)
		line.beams.append(lamp)
	line.park(town)
	line.spawn_fleet(town)
	line.move(.0,Vector2(4900,5100))

func grid_count(at:Transform3D,group:int)->int:
	var count:=0
	var poly:=Parking.polygon(at,group)
	for list:Array in town.solid.values():count+=list.count(poly)
	return count

func valid_grid(index:int,expected:bool)->void:
	var at:=line.stalls[index]
	var cell:=Vector2i((Town.v2(at.origin)/line.GRID).floor())
	var inside:int=line.stall_grid.get(cell,[]).count(index)
	check(line.has_stall(index)==expected and inside==int(expected),"Wrong stall-grid membership")
	check((grid_count(at,line.stall_model[index])>0)==expected,"Wrong solid membership")

func inventory()->void:
	var w:=Walker.new()
	w.add_child(w.cam)
	w.town=town
	var road:=Contacts.new()
	var groups:={}
	var paints:={}
	var photo:=false
	for i in line.stalls.size():
		var group:=line.stall_model[i]
		var colour:=line.stall_paint[i]
		var at:=line.stalls[i]
		var cell:=Vector2i((Town.v2(at.origin)/line.GRID).floor())
		check(line.stall_grid[cell].count(i)==1,"Stall not registered once")
		check(line.has_stall(i) and group in Vehicles.BODY,"Invalid parked model")
		check(colour.a==floorf(colour.a) and colour.a<64.,"Invalid parked plate")
		var polygon:=Parking.polygon(at,group)
		for edge in polygon.size():
			check(road.parked_index(w,polygon[edge],polygon[edge-1])==i,"Body cannot be identified at its real location")
		groups[group]=groups.get(group,0)+1
		colour.a=1.
		paints[colour]=true
		if colour.is_equal_approx(Color("2c5fa6").srgb_to_linear()):photo=true
		if group>=35 and line.stall_tile[i].instance_count>1:test_index=i
	w.free()
	var moving:={}
	for car in line.fleet:
		var group:=car.group
		var size:=Vehicles.measure(group)
		check(is_equal_approx(car.width,size.y) and absf(car.half-size.x)<.02,"Wrong driver extents")
		moving[group]=moving.get(group,0)+1
		for lod in Vehicles.SLOTS:
			for offset:int in lod:check(line.batches[group+offset]!=null,"Missing moving LOD")
		if group!=2:models[group]=car
	for group:int in Vehicles.BODY:
		check(groups.get(group,0)>100 and moving.get(group,0)>10,"A model is missing from a car park or route")
		for lod in Vehicles.SLOTS:
			for offset:int in lod:
				check(line.batches[group+offset].instance_count==moving[group],"Wrong slot budget")
	check(photo and paints.size()>35 and test_index>=0,"Photo or extended colours missing")
	print("Stalls ",line.stalls.size(),", paints ",paints.size(),", by body ",groups,", drivers ",moving)

func transfers()->void:
	var i:=test_index
	var at:=line.stalls[i]
	var group:=line.stall_model[i]
	var paint:=line.stall_paint[i]
	var original:=line.stalls.size()
	var neighbour:=line.stall_tile.find(line.stall_tile[i])
	check(neighbour!=i,"Test car should share a tile")
	check(not line.has_stall(-1) and not line.take_stall(original),"Accepted an invalid stall")
	check(line.put_stall(i,at,group,paint)<0,"Overwrote occupied stall")
	line.detail(town,at.origin+Vector3.RIGHT*10.,1.)
	check(i in line.close_up and line.stall_level[i]==1,"Detailed car and shadow not loaded")
	var body:=line.parked[group+30]
	var outline:=line.parked[group+15]
	var shown:=body.visible_instance_count
	var shadows:=outline.visible_instance_count
	valid_grid(i,true)
	check(line.take_stall(i) and not line.take_stall(i),"Took a stall twice")
	check(i not in line.close_up and line.stalls[i]==at and line.stall_paint[i]==paint,"Lost car identity")
	check(body.visible_instance_count==shown-1 and outline.visible_instance_count==shadows-1,"Left a visible body or shadow")
	check(line.has_stall(neighbour),"Removed an adjacent car")
	valid_grid(i,false)
	var next:=line.aligned(Vector2(-5000.,-5000.),Vector2.RIGHT)
	check(line.put_stall(i,next,group,paint)==i,"Could not return a shared stall")
	check(grid_count(at,group)==0 and grid_count(next,group)==4,"Cross-cell collider did not move")
	valid_grid(i,true)
	var tile:=line.stall_tile[i]
	# The shared close-up batch is allocated on first use of LOD zero.
	line.detail(town,next.origin,1.)
	var nodes:=town.get_child_count()
	for j in 35:
		var old:=line.stalls[i]
		line.detail(town,old.origin+Vector3.RIGHT*(110. if j%2 else 4.),1.)
		check(line.stall_level[i]==(4 if j%2 else 0),"Wrong LOD on repeated visits")
		check(line.take_stall(i) and tile.visible_instance_count==0,"Distant model not hidden")
		valid_grid(i,false)
		var fresh:=old.translated(Vector3(61.,.0,-52.))
		line.detail(town,fresh.origin,1.)
		check(line.put_stall(i,fresh,group,paint)==i and i in line.close_up,"Stale LOD with stationary eye")
		check(line.stall_tile[i]==tile and line.stalls.size()==original and town.get_child_count()==nodes,"Leaked parking nodes")
		valid_grid(i,true)
	check(line.take_stall(i) and line.put_stall(i,at,group,paint)==i,"Return to source")
	check(line.stall_paint[i]==paint and line.stall_model[i]==group,"Changed plate or body")

func drivers()->void:
	var original:=line.stalls.size()
	line.after_dark=1.
	line.line.v=.0
	check(not line.take_driver(line.line),"Took service bus")
	check(line.put_stall(-1,Transform3D.IDENTITY,2,Color.WHITE)<0,"Spawned a parked bus")
	for group:int in Vehicles.BODY:
		var car:Traffic.Driver=models[group]
		check(not line.take_driver(car),"Took a moving driver")
		car.v=.0
		line.move(.0,car.position+car.ahead.orthogonal()*10.,true)
		check(car.level==1 and car.draw_slot>=0 and car.shadow_slot>=0,"Driver was not visible")
		var at:=line.aligned(car.position,car.ahead)
		var paint:=car.finish
		var plate:=floorf(paint.a)
		line.yield_to(car,.0)
		check(line.take_driver(car) and not line.take_driver(car),"Driver was not withdrawn exactly once")
		check(not car.online and not line.clearances.has(car) and not line.lane_space.has(car),"Driver still active")
		check(car.draw_slot<0 and car.shadow_slot<0,"Driver still rendered")
		for entry in line.beam_targets:check(entry[1]!=car,"Driver still casting headlights")
		var i:=line.put_stall(-1,at,group,paint)
		check(i==original and line.stall_paint[i].a==plate and line.stall_model[i]==group,"Failed driver-to-stall transfer")
		original+=1
		valid_grid(i,true)
		check(line.take_stall(i),"Could not retake a traffic car")
		valid_grid(i,false)


func obstruction(hz:float,group:int,bend:bool,across:bool,curb:bool)->void:
	for other in line.fleet:other.online=false
	var car:Traffic.Driver=line.line if group==2 else models[group]
	var trip:=Traffic.Trip.new()
	var start:=Vector2(4700.,4900.)
	trip.curve.add_point(start)
	if bend:
		for i in 19:
			var angle:=i*PI/36.
			trip.curve.add_point(start+Vector2(53.+8.*sin(angle),8.*(1.-cos(angle))))
		trip.curve.add_point(start+Vector2(61.,300.))
	else:trip.curve.add_point(start+Vector2(350.,.0))
	trip.length=trip.curve.get_baked_length()
	car.trip=trip
	car.s=40.
	car.position=trip.point(car.s)
	car.ahead=trip.heading(car.s)
	car.online=true
	car.v=8.
	car.cruise=9.
	car.target=9.
	car.acceleration=.0
	car.wait=.0
	car.doors=.0
	line.accumulator=.2
	line.decided=0
	line.move(.0,car.position,true)
	var spot:=Traffic.Driver.new()
	spot.group=36
	spot.half=Vehicles.measure(spot.group).x
	spot.position=trip.point(69.)
	spot.ahead=trip.heading(69.)
	if across:spot.ahead=spot.ahead.orthogonal()
	if curb:spot.position+=spot.ahead.orthogonal()*2.44
	var at:=line.aligned(spot.position,spot.ahead)
	var i:=line.put_stall(-1,at,spot.group,Color.WHITE)
	check(i>=0,"Failed to add a parked vehicle to a lane")
	var dt:=1./hz
	var lowest:=INF
	for tick in roundi(hz*10.):
		var prev:=car.s
		line.move(dt,start,true)
		var distance:=car.position.distance_to(spot.position)
		lowest=minf(lowest,distance)
		check(not Fleet.overlap_at(car,spot),"Clipped the parked body")
		check(absf(car.s-prev-car.v*dt)<.00001,"Sudden stop group %d at %.3f speed %.3f (bend %s, across %s, curb %s)"%[group,car.s,car.v,bend,across,curb])
	if curb:check(car.s>100.,"Car at curb blocked the lane")
	else:
		check(car.v<.001 and car.s<69. and lowest<car.half+spot.half+1.6,"Did not wait at the obstruction")
	var previous:=car.s
	check(line.take_stall(i),"Failed to remove lane obstruction")
	for tick in roundi(hz*3.):line.move(dt,start,true)
	check(car.s>previous+6.,"Lane did not reopen")

func _initialize()->void:
	start()
	inventory()
	transfers()
	drivers()
	for hz:float in [10.,30.,60.]:
		for group:int in [0,39,2]:
			obstruction(hz,group,false,false,false)
			obstruction(hz,group,false,true,false)
			obstruction(hz,group,true,false,false)
			obstruction(hz,group,false,false,true)
	town.free()
	world.free()
	print("Traffic garage ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
