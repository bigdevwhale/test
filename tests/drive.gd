extends SceneTree
## --headless --script res://tests/drive.gd
## Append -- --roads to run against real road masks and address data too.
const Drive = preload("res://game/leisure/drive.gd")
const Traffic = preload("res://game/leisure/traffic.gd")
const Access = preload("res://game/leisure/car_access.gd")

class Ground extends World:
	var incline := Vector2.ZERO
	var asphalt := true
	var gravel := false
	var ledge := -INF
	func on(_x:float,_z:float) -> Color:
		if gravel:return Color.BLUE
		return Color.RED if asphalt else Color.BLACK
	func ground(x:float,z:float) -> float:
		return Vector2(x,z).dot(incline)+(1.18 if z<ledge else .0)

var failures := 0
var checks := 0
var stage := Node3D.new()
var w := Walker.new()
var town := Town.new()
var ground := Ground.new()
var flora := Flora.new()
var drive := Drive.new()
var crowd := {"level":2,"visible_people":[]}

func _initialize() -> void:
	call_deferred("run")

func verify(ok:bool,description:String) -> void:
	checks+=1
	if ok:return
	if failures<20:push_error(description)
	failures+=1

func reset() -> void:
	drive.force_exit(w)
	drive.clear_park()
	w.auto = Vector2.ZERO
	w.position = Vector3(1.,.0,.0)
	w.yaw = .0
	w.pitch = .0
	ground.incline = Vector2.ZERO
	ground.asphalt = true
	ground.gravel = false
	ground.ledge = -INF
	ground.snowpack.marks.active = false
	town.solid.clear()
	town.lines.clear()
	town.pools.clear()
	flora.trunks.clear()
	town.streets.fleet.clear()
	crowd.visible_people.clear()
	drive.view_mode = 0

func enter() -> void:
	var ok := drive.begin(w,stage)
	verify(ok and drive.active,"Could not enter an empty road")
	verify(absf(w.position.x-1.74)<.01 and absf(w.position.z)<.001 and absf(drive.heading)<.001,"Did not choose the nearest right-hand lane")

func run_for(seconds:float,action:Vector2,snow:=.0,brake:=false,frequency:=60.) -> void:
	var dt := 1./frequency
	for i in roundi(seconds*frequency):
		drive.advance(w,dt,action,brake,snow)
		drive.update_pose(w,dt,.0)

func basics() -> void:
	reset()
	ground.asphalt = false
	var old := w.position
	verify(not drive.begin(w,stage) and w.position==old and not drive.active,"Boarded on grass")
	ground.asphalt = true
	enter()
	verify(drive.body.visible and not drive.body.inside,"Invisible car")
	var at := w.position
	run_for(2.,Vector2.ZERO)
	verify(at==w.position and drive.travelled==.0,"Car creeps while idle")
	w.auto = Vector2.UP
	for i in 145:drive.input(w,1./60.,.0,.0)
	verify(w.position.z< -9. and drive.speed>8. and drive.gear>=2 and drive.rpm>2100.,"Forward acceleration")
	verify(not drive.stop(w) and drive.active,"Could leave at speed")
	drive.cycle_camera(w)
	verify(drive.body.cabin.loaded and absf(drive.body.cabin.trip-drive.travelled*.001)<.00001,"Instrument panel or trip counter")
	verify(drive.view_mode==1 and drive.body.inside and w.cam.global_position.distance_to(drive.body.global_transform*drive.body.eye())<.05,"Driver view")
	drive.look_by(w,Vector2(.44,.16),false)
	drive.update_pose(w,.016,1.)
	verify(w.yaw< -.33 and drive.body.headlights[0].visible,"Manual look or lamps")
	drive.cycle_camera(w)
	verify(drive.view_mode==2 and w.cam.global_position.y>3.1,"Raised camera")
	drive.cycle_camera(w)
	verify(drive.view_mode==0 and not drive.body.inside and w.cam.global_position.y>2.,"Follow camera")
	run_for(2.1,Vector2.ZERO,.0,true)
	var z := w.position.z
	verify(absf(drive.speed)<.001 and drive.braking,"Foot brake")
	run_for(.211,Vector2.DOWN)
	verify(absf(w.position.z-z)<.001,"No reverse lockout")
	run_for(1.38,Vector2.DOWN)
	verify(drive.speed< -2. and drive.gear==-1 and w.position.z>z+.94 and drive.body.rear.visible,"Reverse and lamps")
	run_for(1.1,Vector2.ZERO,.0,true)
	var p := w.position
	verify(drive.stop(w) and not drive.active and drive.parked and drive.body.visible,"Safe exit")
	verify(w.position.distance_to(p)>1.4 and w.cam.global_position.distance_to(w.position+Vector3.UP*1.66)<.001 and absf(w.cam.near-.06)<.001,"Camera at exit")
	reset()
	enter()
	run_for(1.45,Vector2.UP)
	run_for(.9,Vector2(1.,-1.))
	verify(drive.heading<-.52 and w.position.x>3.2 and drive.steering>.9,"Right steering and yaw")
	reset()
	enter()
	run_for(1.45,Vector2.UP)
	run_for(.9,Vector2(-1.,-1.))
	verify(drive.heading>.52 and w.position.x<.39,"Left steering and yaw")
	var distance := drive.travelled
	reset()
	enter()
	run_for(1.45,Vector2.UP,.0,false,20.)
	run_for(.9,Vector2(-1.,-1.),.0,false,20.)
	verify(absf(drive.travelled-distance)<.091,"Variable frame acceleration")
	reset()
	ground.incline = Vector2(.051,-.085)
	enter()
	verify(drive.pitch>.077 and drive.camber>.04,"Independent wheel heights")
	run_for(1.453,Vector2.UP)
	verify(absf(w.position.y-ground.ground(w.position.x,w.position.z))<.002,"Floor contact on a gradient")
	reset()
	enter()
	run_for(20.,Vector2.UP,.0,false,30.)
	print("Highway %.1f km/h, %s gear, %.0f rpm, %.1f m"%[3.6*drive.speed,drive.gear,drive.rpm,drive.travelled])
	verify(drive.speed>26. and drive.speed<30. and drive.gear==5,"Cruising speed and top gear")

func snow() -> void:
	var stops := []
	for snow_depth:float in [.0,1.]:
		reset()
		enter()
		var field := ground.snowpack.marks
		field.active = snow_depth>.0
		field.centre = Vector2(1.,-6.)
		field.dirty = false
		drive.speed = 11.
		drive.gear = 2
		run_for(3.21,Vector2.ZERO,snow_depth,true,20.)
		verify(absf(drive.speed)<.001,"Winter stopping distance")
		stops.append(drive.travelled)
		if snow_depth>.0:
			verify(field.dirty and field.surface.get_pixel(862,911).r>.01,"No tyre tracks in snow")
	print("Braking at 40 km/h, dry %.2f m, packed snow %.2f m"%stops)
	verify(stops[1]>stops[0]*1.43,"Ice did not affect grip")
	reset()
	enter()
	w.outing = {"host":{"sound":{"moisture":1.}}}
	drive.speed = 11.
	drive.gear = 2
	drive.input(w,.02,.0,.0)
	verify(drive.wet>.95 and drive.body.spray.visible,"Rain did not reach tyres")
	run_for(2.6,Vector2.ZERO,.0,true)
	verify(drive.travelled>stops[0] and drive.travelled<stops[1],"Wet grip")
	w.outing = null

func block(x:float,z:float,a:float,b:float) -> void:
	town.block(PackedVector2Array([Vector2(x-a,z-b),Vector2(x+a,z-b),Vector2(x+a,z+b),Vector2(x-a,z+b)]))

func other(at:Vector2,facing:Vector2,v:float) -> Traffic.Driver:
	var car := Traffic.Driver.new()
	car.position = at
	car.ahead = facing.normalized()
	car.v = v
	town.streets.fleet.append(car)
	return car

func obstacles() -> void:
	for kind in ["wall","fence","tree","water","kerb","traffic","pedestrian","bicycle","pram","animal"]:
		reset()
		w.outing = {"host":{"people":crowd}}
		match kind:
			"wall":block(1.7,-13.5,3.8,.5)
			"fence":town.rail(Vector2(-4.,-13.),Vector2(6.,-13.))
			"tree":flora.trunks[Vector2i(0,-4)] = [Vector3(2.63,-13.,.238)]
			"water":
				var pool := PackedVector2Array([Vector2(-7.,-13.),Vector2(8.,-13.),Vector2(8.,-28.),Vector2(-7.,-28.)])
				town.pools.append([Rect2(-7.,-28.,15.,15.),pool,.82,.0,.0])
			"kerb":ground.ledge = -13.
			"traffic":other(Vector2(1.731,-13.),Vector2(.6,.81),.0)
			"pedestrian":crowd.visible_people.append({"xz":Vector2(2.,-13.),"y":.0})
			"bicycle":crowd.visible_people.append({"xz":Vector2(3.41,-13.),"y":.0,"role":"bike","look":PI*.5})
			"pram":crowd.visible_people.append({"xz":Vector2(.0,-13.),"y":.0,"role":"stroller","look":PI*.5})
			"animal":crowd.pets = {"cats":{1:{"pos":Vector2(1.4,-13.),"floor_y":.0,"model":{"cat":true}}},"dogs":{}}
		enter()
		drive.speed = 24.
		var impact := .0
		for i in 34:
			drive.advance(w,.05,Vector2.UP,false,.0)
			impact = maxf(impact,drive.impact)
		verify(w.position.z> -12. and w.position.z< -7. and absf(drive.speed)<.002,"Passed through "+kind+" at "+str(w.position))
		verify(drive.blocked,"Missed blocked flag for "+kind)
		if kind not in ["pedestrian","bicycle","pram","animal"]:verify(impact>.74,"No impact on "+kind)
		var z := w.position.z
		run_for(1.802,Vector2.DOWN)
		verify(w.position.z>z+1.,"Cannot back away from "+kind)
		crowd.erase("pets")
	w.outing = null
	reset()
	town.rail(Vector2(-2.,-10.),Vector2(7.,-10.),2.591,6.)
	enter()
	run_for(3.,Vector2.UP)
	verify(w.position.z< -11.,"Blocked by an overhead bridge")
	reset()
	block(1.74,.0,1.76,3.53)
	verify(drive.begin(w,stage) and (absf(w.position.z)>5.74 or absf(w.position.x-1.74)>2.678),"Boarded inside parked vehicle")
	verify(not drive.road.fixed(w,Vector2(5269.,5.),Vector2.RIGHT,.0),"Crossed world limits")

func safety() -> void:
	reset()
	enter()
	var p := Town.v2(w.position)
	verify(drive.obstructs(p+Vector2(.6,2.77),p+Vector2(.6,2.55),p,.498),"Walker ignored rear bumper")
	verify(not drive.obstructs(p+Vector2(1.02,1.44),p+Vector2(1.18,1.44),p,.498),"Could not step away from door")
	var behind := other(p+Vector2(0.,13.),Vector2.UP,10.)
	var crossed := other(p+Vector2(-12.,.0),Vector2.RIGHT,8.)
	var ahead := other(p+Vector2(.0,-8.),Vector2.UP,9.)
	var next := other(p+Vector2(-3.76,13.),Vector2.UP,9.)
	drive.guard_traffic(w,.05)
	verify(behind.gap>7. and behind.gap<8.61 and crossed.gap<9.,"Cars approaching rear and flank")
	verify(ahead.gap==100. and next.gap==100.,"Held unrelated traffic")
	town.streets.fleet.clear()
	other(p+Vector2(-2.346,8.),Vector2.UP,7.)
	verify(drive.stop(w) and w.position.x>p.x,"Exited into approaching car")
	reset()
	enter()
	block(3.115,.0,.156,5.)
	block(.411,.0,.156,5.)
	block(1.72,-2.633,3.,.145)
	block(1.72,2.633,3.,.145)
	verify(not drive.stop(w) and drive.active,"Exited through a wall")
	drive.force_exit(w)
	verify(not drive.active and absf(w.cam.fov-w.fov)<.001,"Activity reset left a camera behind")

func remote_entry() -> void:
	reset()
	var q:=Vector2(1.74,-299.)
	var key:=Vector2i((q/144.).floor())
	var a:={"xz":q,"look":.0,"role":"walk","off":true,"state":1}
	var sample:={"level":2,"CELL":144.,"visible_people":[],"locals":[],"corners":{},"grid":{key:[a]}}
	w.outing={"host":{"people":sample}}
	w.position=Vector3(310.,.0,q.y)
	verify(drive.begin(w,stage),"No safe lane in the next district")
	verify(Town.v2(w.position).distance_to(q)>3.2,"Spawned on a hidden pedestrian")
	drive.force_exit(w)
	sample.grid.clear()
	sample.corners[key+Vector2i.LEFT]=[a]
	verify(not drive.road.road_clear(w,q,Vector2.UP),"Missed a visitor beside a cell boundary")
	a.state=-1
	verify(drive.road.road_clear(w,q,Vector2.UP),"Rejected placement for an invalid visitor")
	a.state=1
	a.role="stroller"
	a.look=PI
	a.xz=q+Vector2.DOWN*3.812
	verify(not drive.road.road_clear(w,q,Vector2.UP),"Missed a stroller outside the draw radius")
	sample.level=0
	verify(drive.road.road_clear(w,q,Vector2.UP),"Disabled crowds still occupied traffic lanes")
	w.outing=null

func lane_directions() -> void:
	reset()
	var access:=Access.new()
	var net:=Access.Network.new()
	access.network=net
	# Two neighbouring one-way carriageways and a crossing street share
	# one spatial bucket. The driver's desired heading must not select one.
	var q:=Vector2(2080.,2080.)
	net.points=PackedVector2Array([q+Vector2(-20,0),q+Vector2(20,0),
		q+Vector2(20,6),q+Vector2(-20,6),q+Vector2(0,-18),q+Vector2(0,18)])
	net.components=PackedInt32Array([0,0,0,0,0,0])
	net.streets=PackedVector4Array([Vector4(0,1,net.ONE,5.8),Vector4(2,3,net.ONE,5.8),Vector4(4,5,0,6.)])
	net._tiles[Vector2i((q/net.TILE).floor())]=[0,1,2]
	for south in [false,true]:
		var d:=Vector2.LEFT if south else Vector2.RIGHT
		var axis:=q+Vector2.DOWN*6. if south else q
		var side:=Access.right(d)*1.35
		verify(access.road_clear(w,axis+side,d,1.35),"Correct one-way side rejected")
		verify(not access.road_clear(w,axis-side,-d,1.35),"Entered a one-way against traffic")
		verify(not access.road_clear(w,axis+side,-d),"Wrong-way pre-offset traffic line")
		verify(access.road_clear(w,axis,Vector2.UP),"Crossing direction was inherited")
	ground.gravel=true
	verify(access.road_clear(w,q,Vector2.RIGHT),"Mapped outer gravel route rejected")
	verify(not access.road_clear(w,q,Vector2.LEFT),"Wrong way on outer gravel route")
	verify(not access.road_clear(w,q+Vector2(7,15),Vector2.RIGHT),"Unmapped gravel path accepted")
	verify(not access.road_clear(w,q+Vector2(19,0),Vector2.RIGHT),"Front past gravel road end accepted")
	verify(not access.road_clear(w,q+Vector2(0,2.1),Vector2.RIGHT),"Nearby painted path mistaken for street")
	verify(not access.road_clear(w,Vector2.ZERO,Vector2.UP),"Blue park footpath accepted")
	for flag:int in [net.LOCAL,net.CIRCLE,net.NO_RETURN]:
		net.streets[0]=Vector4(0,1,flag,5.8)
		verify(not access.road_clear(w,q,Vector2.RIGHT),"Unsafe gravel flag "+str(flag))
	net.streets[0]=Vector4(0,1,0,5.8)
	net.components[0]=1
	verify(not access.road_clear(w,q,Vector2.RIGHT),"Disconnected gravel lane accepted")
	ground.gravel=false


func assemble_road() -> void:
	root.add_child(stage)
	w.town = town
	w.world = ground
	w.flora = flora
	town.world = ground
	town.streets = Traffic.new()
	ground.city = {"streets":[{"p":[[.0,600.],[.0,-1600.]],"w":7.5}]}
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)

func run() -> void:
	assemble_road()
	var time := Time.get_ticks_usec()
	basics()
	snow()
	obstacles()
	safety()
	crossings()
	wet_reverse()
	parking()
	remote_entry()
	lane_directions()
	if "--roads" in OS.get_cmdline_user_args():roads()
	print("Drive checks ",checks,", failed ",failures,", total %.1f ms"%((Time.get_ticks_usec()-time)*.001))
	stage.free()
	quit(1 if failures else 0)

func read_mask(file:String) -> Image:
	var mask := Image.new()
	var result := mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/"+file+".bin"))
	verify(result==OK,"Unable to read "+file)
	return mask

func packed(points:Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for q in points:result.append(Vector2(q[0],q[1]))
	return result

func roads() -> void:
	# Use the shipped road masks and slopes. Skip terrain rendering, wall
	# meshes, foliage and atlases. Only static footprints are needed here.
	reset()
	var map := World.new()
	stage.add_child(map)
	map.d = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	map.city = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	map.nx = map.d.nx
	map.nz = map.d.nz
	map.h = FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	map.outer_h = FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	map.s1 = read_mask("splat1")
	map.s2 = read_mask("splat2")
	map.outer1 = read_mask("city_splat1")
	map.outer2 = read_mask("city_splat2")
	town.world = map
	w.world = map
	town.streets.network = JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	for water in map.d.water:
		var poly := packed(water.poly)
		var bounds := Rect2(poly[0],Vector2.ZERO)
		for point in poly:bounds=bounds.expand(point)
		town.pools.append([bounds,poly,water.y,water.get("start",.0),water.get("slope",.0)])
	for building in map.d.houses+map.city.houses:
		if building.poly.size()>=3:
			town.block(packed(building.poly))
			continue
		var r:Array = building.rect
		var v := Vector2.from_angle(r[4])
		var pos := Vector2(r[0],r[1])
		var x:Vector2 = v*(r[2]*.5)
		var z:Vector2 = v.orthogonal()*(r[3]*.5)
		town.block(PackedVector2Array([pos-x-z,pos+x-z,pos+x+z,pos-x+z]))
	for row in town.streets.network.parked:
		var p := Vector2(row[0],row[1])
		var f := Vector2(row[2],row[3]).normalized()
		var z := f*2.15
		var x := f.orthogonal()*.88
		town.block(PackedVector2Array([p-x-z,p+x-z,p+x+z,p-x+z]))
	drive.road = Access.new()
	var net := Access.Network.new()
	verify(net.load_map(),"RTE1 is needed to validate one-way and unpaved lane starts")
	drive.road.network = net
	# A nearest-road lookup biased by gaze can pick the wrong side of a
	# divided street. Check both senses at each end and at the midpoint.
	var arrows:=0
	for i in net.streets.size():
		var road:=net.streets[i]
		if not int(road.z)&net.ONE:continue
		arrows+=1
		var a:=net.points[int(road.x)]
		var b:=net.points[int(road.y)]
		var d:=a.direction_to(b)
		for point:Vector2 in [a,(a+b)*.5,b]:
			for sense:Vector2 in [d,-d]:
				var edge:=net.start_edge(point,sense)
				var row:=net.streets[edge] if edge>=0 else Vector4.ZERO
				verify(int(row.z)&net.ONE and d.dot(net.points[int(row.x)].direction_to(net.points[int(row.y)]))>.9,
					"Missed one-way sign at %s on edge %d"%[point,i])
	print("One-way edges ",arrows)
	var worst := .0
	var sum := .0
	var timings := 0
	var total := 0
	var starts:Array = map.d.spots.duplicate()
	for i in map.city.streets.size():
		var street:Dictionary = map.city.streets[i]
		var first:Array = street.p[0]
		for point in street.p:
			if Access.LIMITS.has_point(Vector2(point[0],point[1])):
				first = point
				break
		first = [clampf(first[0],-3068.,5268.),clampf(first[1],-1818.,5118.)]
		starts.append({"x":first[0],"z":first[1],"dx":.721,"dz":-.58,"name":street.n})
	var marks:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/streets.json"))
	for label:String in ["Луговая улица","Сиреневая улица","улица Подгорье","улица Энергетиков"]:
		var mark:Array=marks[label]
		for sense in [-1.,1.]:
			starts.append({"x":mark[0],"z":mark[1],"dx":sense,"dz":.0,"name":label,"outer":true})
	# At this point looking north-east on Lenina used to put the car into oncoming traffic.
	starts.append({"x":-8.19,"z":566.52,"dx":.68,"dz":-.73,"name":"Ленина","one":true})
	for start in starts:
		var at := Vector2(start.x,start.z)
		w.position = Vector3(at.x,map.ground(at.x,at.y),at.y)
		w.yaw = atan2(-start.dx,-start.dz)
		var before := Time.get_ticks_usec()
		var ok := drive.begin(w,stage)
		timings += Time.get_ticks_usec()-before
		verify(ok,"No safe nearby road for "+start.name)
		if not ok:continue
		var p := Town.v2(w.position)
		var distance := p.distance_to(at)
		worst = maxf(distance,worst)
		sum+=distance
		if total<16:print(start.name," at ",p,", distance %.1f m, yaw %.3f"%[distance,drive.heading])
		var surface:=map.on(p.x,p.y)
		var heading:=Access.forward(drive.heading)
		var edge:=net.start_edge(p,heading)
		if edge>=0:
			var row:=net.streets[edge]
			var dir:=net.points[int(row.x)].direction_to(net.points[int(row.y)])
			if int(row.z)&net.ONE:verify(heading.dot(dir)>.9,"Wrong-way start %s at %s"%[start.name,p])
		if start.has("outer"):verify(distance<14.,"Distant start %s %.1f m"%[start.name,distance])
		if start.has("one"):verify(distance<12. and heading.dot(Vector2(-.68,.73))>.99,"Against traffic on Ленина")
		if surface.r<.51:
			verify(not Access.CORE.has_point(p) and surface.b>=.51 and edge>=0,"Off-road start "+start.name)
			if edge>=0:
				var road:=net.streets[edge]
				verify(net.components[int(road.x)]==0 and not int(road.z)&(net.LOCAL|net.CIRCLE|net.NO_RETURN),"Private lane "+start.name)
		verify(town.water_at(p.x,p.y)<w.position.y+.02,"Undrivable road "+start.name)
		for i in 42:
			drive.advance(w,.05,Vector2.UP,false,.0)
			if drive.blocked or drive.travelled>=1.1:break
		verify(not drive.blocked and drive.travelled>=1.1,"Picked a blocked lane at "+start.name)
		drive.force_exit(w)
		total+=1
	print("Road checks ",total,", mean %.1f m, maximum %.1f m, C %.2f ms"%[sum/total,worst,timings*.001/total])

func crossings() -> void:
	reset()
	block(1.7,3.54,4.86,.596)
	enter()
	verify(not drive.body.inside and w.cam.global_position.z<2.94 and w.cam.global_position.y>3.1,"Camera clipped through a wall")
	var pos := Town.v2(w.position)
	# Exercise the continuous separating-axis solution against many
	# directions of approach, including a long crossing bus.
	var bad := 0
	var seen := 0
	for k in 48:
		var axis := Vector2.from_angle(k*TAU/48.)
		var d := Vector2.UP.rotated(k*.1247)
		var length := 5.943 if k%3==0 else 2.217
		var width := 1.273 if k%3==0 else .924
		for j in range(-9,10):
			var origin := -axis*17.+axis.orthogonal()*(j*.579)
			var gap := Access.approach(origin,d,axis,length,width)
			if is_finite(gap):
				if Access.overlap(origin+axis*gap,d,axis,length,width,.044):bad+=1
			else:
				for i in 95:
					if Access.overlap(origin+axis*(i*.31),d,axis,length,width):
						bad+=1
						break
			seen+=1
	print("Traffic approach sweeps ",seen,", missed ",bad)
	verify(bad==0,"Missed a crossing conflict")
	town.solid.clear()
	var bus := other(Vector2.ZERO,Vector2.RIGHT,9.)
	bus.group = 2
	bus.half = 5.943
	bus.trip = Traffic.Trip.new()
	var path := bus.trip.curve
	for i in 80:
		var a := lerpf(-1.37,1.37,i/79.)
		path.add_point(pos+Vector2(21.*sin(a),21.*(1.-cos(a))))
	bus.trip.length = path.get_baked_length()
	bus.s = 4.
	bus.position = bus.trip.point(bus.s)
	bus.ahead = bus.trip.heading(bus.s)
	# Use actual Streets.move, including the staggered driver decisions,
	# with one small placeholder batch per vehicle class.
	var street := town.streets
	street.host = town
	street.world = ground
	street.lights = ShaderMaterial.new()
	street.radii[2] = .478
	for i in Traffic.Vehicles.SLOT_COUNT:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = BoxMesh.new()
		batch.instance_count = 1
		street.batches.append(batch)
	var start := bus.s
	var hit := false
	for i in 90:
		drive.guard_traffic(w,.1)
		street.move(.1,pos)
		if Access.overlap(bus.position-pos,Vector2.UP,bus.ahead,bus.half,1.273):
			hit = true
			break
	print("Bus around bend, travel %.2f m, struck player "%(bus.s-start),hit,", speed %.2f m/s"%bus.v)
	verify(bus.s-start>6. and bus.v<.07 and not hit,"Turning bus failed to stop")
	drive.force_exit(w)

func reverse_start() -> void:
	reset()
	enter()
	w.outing = {"host":{"people":crowd,"sound":{"moisture":1.}}}
	drive.wet = 1.
	drive.speed = -6.31
	drive.gear = -1

func wet_reverse() -> void:
	# First trace a fast backing manoeuvre. Repeat it with a stationary
	# person, pushchair, cyclist, cat or dog in the actual swept path.
	var worst := INF
	var samples := 0
	for turn:float in [-1.,1.]:
		var pedal := Vector2(turn,1.)
		reverse_start()
		for i in 15:drive.advance(w,.05,pedal,false,.0)
		var rear := -Access.forward(drive.heading)
		var hit := Town.v2(w.position)+rear*1.91
		for role:String in ["walk","stroller","bike","dog","cat"]:
			reverse_start()
			var normal := Vector2(turn,.0)
			match role:
				"dog","cat":
					var animal := {"pos":hit,"floor_y":.0,"yaw":turn*1.178,"model":{"cat":role=="cat","scale":.624}}
					crowd.pets = {"cats":{},"dogs":{}}
					crowd.pets[role+"s"][1] = animal
				_:
					var centre := hit-normal*(.834 if role=="stroller" else .64 if role=="bike" else .0)
					crowd.visible_people.append({"xz":centre,"y":.0,"role":role,"look":turn*PI*.5})
			var minimum := INF
			var stopped := false
			w.auto = pedal
			for i in 40:
				var previous := Town.v2(w.position)
				var angle := drive.heading
				drive.input(w,.05,.0,.26)
				if drive.blocked:stopped=true
				for j in 6:
					var u := (j+1.)/6.
					var p := previous.lerp(Town.v2(w.position),u)
					var axis := Access.forward(lerp_angle(angle,drive.heading,u))
					for obstacle in drive.road.people:
						var v := Vector2(obstacle.x,obstacle.y)-p
						var distance := sqrt(Access.solid_distance(v,axis,Access.LENGTH,Access.WIDTH))-obstacle.z
						minimum = minf(minimum,distance)
						samples+=1
			verify(minimum>-.002 and minimum<.86 and stopped,"Unsafe wet reverse by "+role+" at "+str(minimum))
			worst = minf(worst,minimum)
			crowd.erase("pets")
	w.outing = null
	print("Reverse on wet road ",samples," swept clearances, minimum %.3f m beyond safety envelope"%worst)
	drive.force_exit(w)

func parking() -> void:
	reset()
	enter()
	run_for(2.07,Vector2(.42,-1.))
	run_for(1.37,Vector2.ZERO,.0,true)
	drive.cycle_camera(w)
	var at := w.position
	var yaw := drive.heading
	var trip := drive.travelled
	var p := Town.v2(at)
	var d := Access.forward(yaw)
	var side := Access.right(d)
	verify(drive.stop(w) and drive.parked and not drive.active,"Could not park")
	verify(drive.parked_at==p and drive.body.global_position.distance_to(at)<.004,"Car moved on exit")
	verify(drive.body.indicators.visible and not drive.body.cabin.visible and not drive.body.inside,"Did not leave an empty car with hazards")
	drive.park_tick(w,.52,1.)
	verify(not drive.body.indicators.visible and not drive.body.headlights[0].visible,"Hazards stuck or headlights left on")
	drive.park_tick(w,.41,1.)
	verify(drive.body.indicators.visible and drive.body.tail.visible,"No parking light at night")
	verify(drive.occupied(p+d*2.35,.34) and not drive.occupied(p+side*1.52,.34),"Parked vehicle has no footprint")
	var start := p+side*1.31
	var q := drive.constrain(start,p+side*1.16+d*.121,.34)
	verify(not drive.occupied(q,.34) and (q-start).dot(d)>.079,"Cannot slide past parked car")
	verify(drive.obstructs(p-d*2.82,p-d*2.32,p,.47),"Pedestrian walked through parked bumper")
	var car := other(p-d*14.,d,7.)
	drive.guard_traffic(w,.061)
	verify(car.gap>8.3 and car.gap<9.5,"Traffic ignored the parked car")
	town.streets.fleet.clear()
	verify(drive.begin(w,stage) and not drive.parked and drive.active,"Failed to re-enter")
	verify(w.position.distance_to(at)<.002 and absf(angle_difference(yaw,drive.heading))<.001 and drive.travelled==trip,"Lost vehicle location, direction or trip")
	verify(drive.stop(w),"Failed to park again")
	w.position = at+Vector3.BACK*48.
	w.cam.global_position = w.position+Vector3.UP*1.66
	w.cam.look_at(at+Vector3.UP)
	for i in 35:drive.park_tick(w,.1,.0)
	verify(drive.parked,"Vehicle vanished while visible")
	w.cam.look_at(w.cam.global_position+Vector3.BACK)
	for i in 35:drive.park_tick(w,.1,.0)
	verify(not drive.parked and not drive.body.visible,"Did not retire a distant hidden vehicle")
	reset()
	enter()
	verify(drive.stop(w),"Could not park before moving to a new district")
	w.position.z = -17.
	ground.asphalt = false
	verify(not drive.begin(w,stage) and drive.parked,"Lost parked vehicle after unsuccessful request")
	ground.asphalt = true
	verify(drive.begin(w,stage) and absf(w.position.z+17.)<.003 and not drive.parked,"Did not move to a newly requested road")
	verify(drive.stop(w),"Could not park on the new road")
	drive.clear_park()
	verify(not drive.parked and not drive.body.visible,"Teleport left a parked vehicle behind")
