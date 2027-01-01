extends RefCounted
## Parked and moving vehicles. The motorway geometry and junction approach
## data come from one shared offline bake, in project metres.
const Vehicles = preload("res://game/vehicles.gd")
const Parking = preload("res://game/leisure/traffic_parking.gd")
# Keep photo indices in city.json separate from additional paint colours.
const PHOTO_START:=23
const PHOTO_PAINT:=["2c5fa6"]
const FINISHES := ["e7e5df","a5a9ae","465665","612933","363638","e6e5e3","c3bfbd","23364a","303b37","b5c3cc","75352c","918978","b4b8b9","eff2ee","363b44","131717","d2d5d9","d9d4c3","3e546b","2a272b","c7cccc","ece9df","565959",
	"124d55","3c6b81","27476d","386453","5a6559","66794e","83603d",
	"8e303b","a43d31","c5572d","ca8a3c","dcc597","abbac7","8c919d",
	"65546c","473348","4e3734","5b7275","8d998f","243039","282337"]
const WHITE := Color("dedbd0")
const BLUE := Color("15427b")
# Published departures from Lyzhnaia. The station return leg is estimated.
# A single duty covers the whole run, with a layover at each end.
const DEPARTURES:=[360,440,520,600,760,840,920,1000,1080]
const LEG_MINUTES:=30.
const RETURN_AT:=40.
var line:Driver
var last_duty:=-10
var last_service_hour:=-8.
class Trip:
	var curve := Curve2D.new()
	var length := 0.
	var signals := []
	var stops := []
	var station := 0.

	func load_lane(row:Dictionary)->void:
		var raw:=Curve2D.new()
		raw.bake_interval=.967
		for p in row.path:raw.add_point(Vector2(p[0],p[1]))
		curve.clear_points()
		signals.clear()
		stops.clear()
		station=.0
		curve.bake_interval=.967
		preload("res://game/leisure/traffic_lane.gd").build(curve,raw,not row.stops.is_empty())
		length=curve.get_baked_length()
		# Distances in transport.json refer to the untrimmed polyline.
		# Keep signals, bus stops and terminal timing at their actual sites.
		for light in row.lights:
			signals.append([curve.get_closest_offset(raw.sample_baked(light[0])),light[1]])
		for s in row.stops:
			stops.append(curve.get_closest_offset(raw.sample_baked(s)) if s>0. else .0)
		if not stops.is_empty():station=curve.get_closest_offset(Vector2(68,3890))

	func point(s:float) -> Vector2:
		return curve.sample_baked(fposmod(s,length))
	func heading(s:float) -> Vector2:
		return point(s-1.07).direction_to(point(s+1.07))

class Driver:
	const BRAKE:=3.2
	const MAX_BRAKE:=5.36
	var trip:Trip
	var group:int
	var online:=true
	var index:int
	var finish:Color
	var position:=Vector2.ZERO
	var ahead:=Vector2.RIGHT
	var half:=2.17
	var width:=.887
	var draw_slot:=-1
	var shadow_slot:=-1
	var s:=0.
	var v:=0.
	var cruise:=8.
	var target:=9.
	var gap:=100.
	var steer:=.0
	var spin:=.0
	var last_stop:=-1.
	var wait:=0.
	var doors:=.0
	var level:=4
	var following:=false
	var acceleration:=.0
	var brake_hold:=.0

	# Speed that leaves room for both the reaction delay and a complete
	# stop. A delay of one frame also bounds the next discrete step.
	static func approach(distance:float,delay:float,decel:=BRAKE)->float:
		var reserve:=decel*delay
		return sqrt(reserve*reserve+2.*decel*maxf(.0,distance))-reserve

	func follow(dt:float,room:float)->float:
		# Decisions are staggered at about 10 Hz. Ease into the requested
		# speed at render rate instead of toggling brake/coast every time
		# the leader or the next stop line is sampled.
		if dt<=.0:return .0
		var waiting:=wait>.0 or doors>.001
		var desired:=.0 if waiting else target
		# A fixed stop can be tracked continuously. For a moving
		# leader its last sensed gap already includes relative speed.
		if not following and room<23.:
			desired=minf(desired,approach(room-.152,.25))
		var demand:=clampf(4.62*(desired-v),-MAX_BRAKE,1.93 if group==2 else 2.71)
		acceleration=move_toward(acceleration,demand,dt*(9.53 if group==2 else 13.2))
		var next:=v+dt*acceleration
		# Even when a nearby obstacle has only just come into view, retain
		# enough room *after this step* to stop without snapping a bumper
		# back to the line. An occupied door always holds the service brake.
		var floor_speed:=maxf(.0,v-MAX_BRAKE*dt)
		var cap:=.0 if waiting else approach(room-.035,dt,4.14)
		next=maxf(floor_speed,minf(next,cap))
		if next<.0018 and (room<.2 or waiting):next=floor_speed
		acceleration=(next-v)/dt
		v=next
		if v<.001:acceleration=.0
		if acceleration<-.54 or waiting or (v<.43 and room<1.6):brake_hold=.214
		elif acceleration>.32:brake_hold=.0
		else:brake_hold=maxf(.0,brake_hold-dt)
		return minf(room,v*dt)

var host:Node3D
var fleet:Array[Driver]=[]
var batches:Array[MultiMesh]=[]
var models:Dictionary={}
var radii:Dictionary={}
var accumulator:=.2
var decided:=0
var world: World
var network: Dictionary
var lights: ShaderMaterial
var cycle := 5.0
var after_dark:=.0
var beams:Array[SpotLight3D]=[]
var beam_targets:=[]
# Parked cars. The distant models stay in tiles, a car close to the viewer
# leaves its tile for one of the shared detailed batches.
var stalls:Array[Transform3D]=[]
var stall_paint:PackedColorArray=[]
var stall_model:PackedInt32Array=[]
var stall_level:PackedInt32Array=[]
var stall_tile:Array[MultiMesh]=[]
var stall_slot:PackedInt32Array=[]
var stall_grid:={}
# Only cars parked by a player can be new obstacles in a traffic lane.
var returned_stalls:Dictionary={}
var close_up:=PackedInt32Array()
var parked:Array[MultiMesh]=[]
var parked_eye:=Vector3.INF
var parked_reach:=.0
const GRID:=42.

func build(t: Town) -> void:
	world = t.world
	host=t
	var m := ShaderMaterial.new()
	m.shader = load("res://game/sh/car.gdshader")
	t.mats.auto = m
	Vehicles.fleet(t,models,radii)
	for i in 12:
		var light:=SpotLight3D.new()
		light.light_color=Color("ffefda")
		light.light_volumetric_fog_energy=.11
		light.spot_range=19.3
		light.spot_angle=24.6
		light.spot_attenuation=1.38
		light.spot_angle_attenuation=1.27
		light.visible=false
		t.add_child(light)
		beams.append(light)
	network=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	lights=preload("res://game/transit.gd").new(t,217).build(network)
	road(t)
	park(t)
	spawn_fleet(t)
	move(0.,Vector2(296,303))

func spawn_fleet(t:Town)->void:
	var choices:=Parking.new(73409,FINISHES.size())
	# Reserve positions for longer vehicles before filling the shorter circuits.
	for k in network.routes.size():
		var i:=posmod(k-1,network.routes.size())
		var row:Dictionary=network.routes[i]
		var trip:=Trip.new()
		trip.load_lane(row)
		var bus:=not trip.stops.is_empty()
		var count:=1 if bus else int(row.count)
		for j in count:
			var driver:=Driver.new()
			driver.group=2 if bus else choices.body()
			var shape:=Vehicles.measure(driver.group)
			driver.half=shape.x
			driver.width=shape.y
			driver.trip=trip
			driver.index=fleet.size()
			driver.finish=Color("f1f0eb" if bus else FINISHES[choices.paint()]).srgb_to_linear()
			driver.finish.a=float((driver.index*19+3)%64)
			driver.s=fposmod((j+.17*cos(j*4.5+i*7.))*(trip.length/count)+13.*i+19.,trip.length)
			if bus:
				driver.half=5.943
				driver.s=.0
				line=driver
			for attempt in 14:
				driver.position=trip.point(driver.s)
				if not occupied(driver.position):break
				driver.s=fposmod(driver.s+12.7,trip.length)
			driver.ahead=trip.heading(driver.s)
			driver.cruise=(6.8 if i==1 else (8.4 if bus else 9.6))+sin(j*3.1+i)*1.356
			driver.target=driver.cruise
			driver.v=driver.cruise*.66
			fleet.append(driver)
	batches.resize(Vehicles.SLOT_COUNT)
	for group:int in Vehicles.BODY+[2]:
		var count:=0
		for driver in fleet:
			if driver.group==group:count+=1
		if not count:continue
		for parts in Vehicles.SLOTS:
			for offset:int in parts:
				var key:=group+offset
				if not batches[key]:batches[key]=batch(t,key,true,count)

func occupied(point:Vector2) -> bool:
	for other in fleet:
		if other.online and other.position.distance_squared_to(point)<98.:return true
	return false

func batch(t: Town, key:int, moving:bool, count:int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh=models[key]
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	# Models 35–39 have the same LOD and outline offsets as 0–4.
	var level:=key%35
	if level-level%5 in Vehicles.OUTLINES:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	elif level>=10:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not moving:node.visibility_range_end=520.
	t.add_child(node)
	return mm

func aligned(p: Vector2, d: Vector2) -> Transform3D:
	var front := p + d * 1.34
	var back := p - d * 1.34
	var a := world.ground(front.x, front.y)
	var b := world.ground(back.x, back.y)
	var dir := Vector3(d.x, (a - b) / 2.68, d.y).normalized()
	var across := Vector2(d.y,-d.x)*.806
	var l:=p-across
	var r:=p+across
	var roll:=(world.ground(r.x,r.y)-world.ground(l.x,l.y))/1.612
	var side:=Vector3(d.y,roll,-d.x)
	side=(side-dir*side.dot(dir)).normalized()
	return Transform3D(Basis(side, dir.cross(side), dir), Vector3(p.x, (a + b) * 0.5, p.y))

func park(t: Town) -> void:
	var positions := []
	var by_photo:={}
	for row in t.d.osipenko.parking:
		if row.size()==6:by_photo[positions.size()]=Vector2i(int(row[4]),int(row[5]))
		positions.append(aligned(Vector2(row[0],row[1]),Vector2(row[2],row[3]).normalized()))
	for row in network.parked:
		positions.append(aligned(Vector2(row[0],row[1]),Vector2(row[2],row[3]).normalized()))
	# Parked along the service lane below 50 let Pobedy, 17.
	var axis:=Vector2.from_angle(2.332)
	for m in [-43.,-36.5,-25.,-18.,-7.5,-1.7,11.8,31.7,39.6,48.57]:
		var p:Vector2=Vector2(916.743,827.181)+axis*m-axis.orthogonal()*(23.8-m*.026)
		positions.append(aligned(p,axis.rotated(-.026+(.0 if m<0. else PI))))
	# Lots by the shop and by no. 2 on Lyzhnaya: x, z, heading, body, finish.
	for row in t.d.lyzhnaya.cars+t.d.market_lanes.cars:
		by_photo[positions.size()]=Vector2i(int(row[4]),int(row[5]))
		positions.append(aligned(Vector2(row[0],row[1]),Vector2(row[2],row[3]).normalized()))
	var lots := {}
	var choices:=Parking.new(51239,FINISHES.size())
	for i in positions.size():
		var tr:Transform3D=positions[i]
		var point:=Town.v2(tr.origin)
		if Parking.BAY.has(point):
			tr=aligned(Parking.BAY[point],Town.v2(tr.basis.z).normalized())
			positions[i]=tr
		var model:int=by_photo[i].x if by_photo.has(i) else choices.body()
		var key := Vector3i(floori(tr.origin.x/GRID),floori(tr.origin.z/GRID),model)
		lots.get_or_add(key,[]).append(i)
		t.block(Parking.polygon(tr,model))
	for key: Vector3i in lots:
		var list:Array=lots[key]
		var mm:=batch(t,key.z+5,false,list.size())
		for j in list.size():
			var index:int=list[j]
			var paint:String
			if by_photo.has(index):
				var tone:int=by_photo[index].y
				paint=FINISHES[tone] if tone<PHOTO_START else PHOTO_PAINT[tone-PHOTO_START]
			else:paint=FINISHES[choices.paint()]
			var col:=Color(paint).srgb_to_linear()
			col.a=float((index*23+19)%64)
			mm.set_instance_transform(j,positions[index])
			mm.set_instance_custom_data(j,col)
			stall_grid.get_or_add(Vector2i(key.x,key.y),[]).append(stalls.size())
			stalls.append(positions[index])
			stall_paint.append(col)
			stall_model.append(key.z)
			stall_level.append(4)
			stall_tile.append(mm)
			stall_slot.append(j)
	parked.resize(Vehicles.SLOT_COUNT)

func stall_footprint(group:int)->Vector2:
	return Parking.footprint(group)

func has_stall(index:int)->bool:
	return index>=0 and index<stalls.size() and index<stall_level.size() and stall_level[index]>=0

func take_stall(index:int)->bool:
	return Parking.take(self,index)

func put_stall(index:int,at:Transform3D,group:int,paint:Color)->int:
	return Parking.put(self,index,at,group,paint)

func take_driver(car:Driver)->bool:
	if not car or not car.online or car.group==2 or absf(car.v)>.8 or not fleet.has(car):return false
	car.online=false
	car.v=.0
	car.target=.0
	car.acceleration=.0
	car.brake_hold=.0
	car.finish.a=floorf(car.finish.a)
	# Body and shadow are packed independently. Hide both immediately,
	# even if the transfer happens after movement for this frame.
	for offset:int in Vehicles.SLOTS[car.level]:
		var slot:=car.shadow_slot if offset in Vehicles.OUTLINES else car.draw_slot
		if slot<0:continue
		var mm:=batches[car.group+offset]
		if slot==mm.visible_instance_count-1:mm.visible_instance_count=slot
		else:mm.set_instance_transform(slot,mm.get_instance_transform(slot).scaled_local(Vector3.ZERO))
	car.draw_slot=-1
	car.shadow_slot=-1
	for i in range(beam_targets.size()-1,-1,-1):
		if beam_targets[i][1]==car:beam_targets.remove_at(i)
	point_beams()
	return true

func detail(t:Node,eye:Vector3,reach:float) -> void:
	## Distances are measured from the lens to each car. A zoomed lens brings
	## the finer models further out by the same factor.
	if eye.distance_squared_to(parked_eye)<.04 and is_equal_approx(reach,parked_reach):return
	parked_eye=eye
	parked_reach=reach
	var span:=(Vehicles.LOD+2.)*minf(reach,1.25)
	var next:=PackedInt32Array()
	var changed:=false
	for x in range(floori((eye.x-span)/GRID),floori((eye.x+span)/GRID)+1):
		for y in range(floori((eye.z-span)/GRID),floori((eye.z+span)/GRID)+1):
			for i:int in stall_grid.get(Vector2i(x,y),[]):
				var now:=Vehicles.level(eye.distance_to(stalls[i].origin),reach,stall_level[i])
				if now<4:next.append(i)
				if now==stall_level[i]:continue
				changed=true
				if stall_level[i]==4:stall_tile[i].set_instance_transform(stall_slot[i],stalls[i].scaled_local(Vector3.ZERO))
				elif now==4:stall_tile[i].set_instance_transform(stall_slot[i],stalls[i])
				stall_level[i]=now
	# Leave nothing detailed behind after a jump on the map.
	for i in close_up:
		if stall_level[i]<4 and eye.distance_to(stalls[i].origin)>span:
			stall_tile[i].set_instance_transform(stall_slot[i],stalls[i])
			stall_level[i]=4
			changed=true
	close_up=next
	if changed:repack(t)

func repack(t:Node)->void:
	var counts:=PackedInt32Array()
	counts.resize(Vehicles.SLOT_COUNT)
	var boxes:Array[AABB]=[]
	boxes.resize(Vehicles.SLOT_COUNT)
	for i in close_up:
		for offset in Vehicles.SLOTS[stall_level[i]]:
			place(t,stall_model[i]+offset,counts,boxes,stalls[i],stall_paint[i])
	for k in parked.size():
		if not parked[k]:continue
		if counts[k]:bound(parked[k],boxes[k])
		parked[k].visible_instance_count=counts[k]

func bound(mm:MultiMesh,box:AABB) -> void:
	# The engine measures a changed batch one frame late. A batch that was empty
	# would be culled in the very frame a car joins it, so give the box at once.
	mm.custom_aabb=box.grow(7.2)

func place(t:Node,key:int,counts:PackedInt32Array,boxes:Array[AABB],at:Transform3D,paint:Color) -> void:
	var mm:=parked[key]
	if mm==null:
		mm=batch(t,key,true,64)
		parked[key]=mm
	elif counts[key]>=mm.instance_count:
		# Growing clears the buffer, start this rebuild again with more room.
		var rows:=[]
		for j in counts[key]:rows.append([mm.get_instance_transform(j),mm.get_instance_custom_data(j)])
		mm.instance_count*=2
		for j in rows.size():
			mm.set_instance_transform(j,rows[j][0])
			mm.set_instance_custom_data(j,rows[j][1])
	mm.set_instance_transform(counts[key],at)
	mm.set_instance_custom_data(counts[key],paint)
	boxes[key]=boxes[key].expand(at.origin) if counts[key] else AABB(at.origin,Vector3.ZERO)
	counts[key]+=1

func service(hour:float,eye:Vector2,force:=false)->void:
	if line==null:return
	var time:=hour*60.
	var leg:=-1
	var progress:=.0
	for i in DEPARTURES.size():
		var elapsed:=time-float(DEPARTURES[i])
		if elapsed>=.0 and elapsed<LEG_MINUTES:
			leg=i*2
			progress=elapsed/LEG_MINUTES
		elif elapsed>=RETURN_AT and elapsed<RETURN_AT+LEG_MINUTES:
			leg=i*2+1
			progress=(elapsed-RETURN_AT)/LEG_MINUTES
	var resync:=force or absf(hour-last_service_hour)>.08
	last_service_hour=hour
	if leg<0:
		# Do not pop a passing bus out of existence at a service boundary.
		if resync or eye.distance_squared_to(line.position)>32400.:
			line.online=false
			last_duty=-1
		return
	var route:=line.trip
	var origin:=.0 if leg%2==0 else route.station
	var end:=route.station if leg%2==0 else route.length
	var target:=lerpf(origin,end,progress)
	var expected:=route.point(target)
	var now_far:=eye.distance_squared_to(line.position)>117649.
	var seek:=absf(target-line.s)>851. and now_far and eye.distance_squared_to(expected)>117649.
	# Travel at city speeds by the player. Reconcile distant vehicles with
	# the accelerated game clock while both ends are outside the visible area.
	if not (resync or seek or leg!=last_duty):return
	if not resync and line.online and not now_far:return
	for attempt in 12:
		var free:=not Parking.blocks_spawn(self,expected)
		for other in fleet:
			if other==line or not other.online:continue
			if expected.distance_squared_to(other.position)<109.:
				free=false
				break
		if free:
			line.s=target
			line.position=expected
			line.ahead=route.heading(target)
			line.online=true
			line.last_stop=-1.
			line.v=0. if progress<.006 else line.cruise*.679
			line.wait=.0
			line.following=false
			line.acceleration=.0
			line.brake_hold=.0
			line.doors=.0
			line.gap=12.
			line.target=line.cruise
			last_duty=leg
			accumulator=.12
			return
		target=fposmod(target+12.17,route.length)
		expected=route.point(target)

func drive(car:Driver) -> void:
	if not car.online:return
	var trip:=car.trip
	var gap:=48.
	var moving:=INF
	var speed:=car.cruise
	var next_dir:=trip.heading(car.s+8.)
	var turn:=car.ahead.dot(next_dir)
	if turn<.888:speed=minf(speed,3.8+3.45*maxf(0.,turn))
	for light in trip.signals:
		var to:=fposmod(float(light[0])-car.s,trip.length)
		if to>trip.length-.001:to=.0
		if to>32.:continue
		var phase:=fposmod(cycle+22.*float(light[1]),44.)
		if phase>=18. and (phase>20.5 or to>car.v*.8):gap=minf(gap,to)
	if car.group==2:
		for stop in trip.stops:
			var to:=fposmod(float(stop)-car.s,trip.length)
			if to>33. or float(stop)==car.last_stop:continue
			gap=minf(gap,to)
			if to<.213 and car.wait<=0.:
				car.wait=9.38
				car.last_stop=stop
	for other in fleet:
		if not other.online or car==other or car.position.distance_squared_to(other.position)>829.:continue
		var rel:=other.position-car.position
		var lead:=rel.dot(car.ahead)
		var offset:=absf(rel.cross(car.ahead))
		var same:=car.ahead.dot(other.ahead)
		# At a merge the cars can start on separate street axes. Look down
		# both bends and yield before the lanes have already converged.
		if lead>0. and same>-.669 and same<.974 and other.v>1.17:
			var own_distance:=minf(13.71,car.v*1.25)
			var other_distance:=minf(13.71,other.v*1.25)
			var relative:=other.trip.point(other.s+other_distance)-trip.point(car.s+own_distance)
			if relative.length_squared()<30.25 and lead>rel.dot(-other.ahead)-.112 and relative.dot(other.ahead)>-1.6:
				gap=minf(gap,maxf(0.,lead-car.half-other.half-.698))
		if lead>.13 and offset<car.width+other.width+.27 and same>-.51:
			var clearance:=lead-car.half-other.half-1.33
			gap=minf(gap,clearance)
			# Match a slower vehicle early. Keep a second of headway at a
			# crawl as well as a standstill gap between the two bumpers.
			if same>.956 and offset<car.width+other.width:
				if other.v>.22:moving=minf(moving,clearance)
				speed=minf(speed,maxf(.0,other.v+.691*(clearance-.1-car.v)))
		elif absf(same)<.731 and lead>0.:
			# Yield to a vehicle already crossing the road. Tied arrival
			# times are broken by the stable order in the fleet.
			var perp:=car.ahead.cross(other.ahead)
			var own:=rel.cross(other.ahead)/perp
			var theirs:=rel.cross(car.ahead)/perp
			if own<0. or theirs< -other.half or theirs>18.:continue
			var first:=theirs<own-.75 or (absf(theirs-own)<=.75 and other.index<car.index)
			if first and (other.v>1.0 or theirs<other.half+1.34):
				gap=minf(gap,own-car.half-2.67)
	if not returned_stalls.is_empty():gap=minf(gap,Parking.gap(self,car))
	car.following=moving<=gap
	car.gap=maxf(0.,gap)
	car.target=minf(speed,sqrt(7.46*car.gap))

func move(dt: float, eye: Vector2, above_road := false) -> void:
	cycle=fposmod(cycle+dt,44.)
	lights.set_shader_parameter("time_in_cycle",cycle)
	accumulator+=dt
	# Every driver looks around ten times a second. Take the fleet in turns,
	# otherwise all of them think in the same frame and it runs late.
	var turn:=mini(fleet.size(),int(accumulator/.097*fleet.size()))
	while decided<turn:
		drive(fleet[decided])
		decided+=1
	if accumulator>=.097:
		accumulator=0.
		decided=0
	beam_targets.clear()
	var counts:=PackedInt32Array()
	counts.resize(Vehicles.SLOT_COUNT)
	var boxes:Array[AABB]=[]
	boxes.resize(Vehicles.SLOT_COUNT)
	var view:=world.get_viewport().get_camera_3d() if world.is_inside_tree() else null
	var planes:Array[Plane]=[]
	var lens:=Vector3(eye.x,world.ground(eye.x,eye.y)+1.6,eye.y)
	var reach:=1.
	if view and view.is_inside_tree():
		planes=view.get_frustum()
		lens=view.global_position
		reach=clampf(.6745/tan(deg_to_rad(view.fov)*.5),1.,2.6)
	detail(host,lens,reach)
	for car in fleet:
		if not car.online:continue
		car.draw_slot=-1
		car.shadow_slot=-1
		var delta:=eye-car.position
		var gap:=car.gap
		if not above_road and delta.length_squared()<455. and absf(delta.cross(car.ahead))<2.113:
			var along:=delta.dot(car.ahead)
			if along>=-car.half:gap=minf(gap,maxf(0.,along-car.half-1.37))
		car.wait=maxf(0.,car.wait-dt)
		if car.group==2:
			car.doors=move_toward(car.doors,1. if car.wait>1.17 and car.v<.07 else .0,dt*1.214)
		var advance:=car.follow(dt,gap)
		car.gap-=advance
		car.s=fposmod(car.s+advance,car.trip.length)
		car.position=car.trip.point(car.s)
		car.ahead=car.trip.heading(car.s)
		car.spin=fposmod(car.spin+advance/(TAU*radii[car.group]),1.)
		if delta.length_squared()>405000.:continue
		# Physics and signals run on every street. A distant vehicle outside
		# the camera has no effect on the road in view or on local headlights.
		if delta.length_squared()>6724. and not planes.is_empty():
			var center:=Vector3(car.position.x,world.ground(car.position.x,car.position.y)+1.4,car.position.y)
			var masked:=false
			for plane in planes:
				if plane.distance_to(center)>19.:
					masked=true
					break
			if masked:continue
		if after_dark>.04 and delta.length_squared()<72.*72.:
			beam_targets.append([delta.length_squared(),car])
		var braking:=car.brake_hold>.0
		var state:=2 if braking else 1
		if car.group==2:
			state=4 if car.s<car.trip.station else 3
			if braking:state+=2
		# Pack wheel rotation, steering angle and the running light state
		# into a single float. Buses also carry the current endpoint.
		var curve:=car.trip.heading(car.s+(5.82 if car.group==2 else 2.7))
		var steer:=clampf(-car.ahead.cross(curve)*(1.313 if car.group==2 else .982),-.46,.46)
		car.steer=move_toward(car.steer,steer,1.21*dt)
		car.finish.a=float((car.index*19+3)%64)+(state*64+roundi(car.steer*63.)+32+car.spin*.998)/512.
		if car.doors>.0:car.finish.a+=64.*roundf(car.doors*10.)
		var at:=aligned(car.position,car.ahead)
		car.level=Vehicles.level(lens.distance_to(at.origin),reach,car.level)
		for offset in Vehicles.SLOTS[car.level]:
			var key:int=car.group+offset
			var mm:=batches[key]
			var slot:int=counts[key]
			if offset in Vehicles.OUTLINES:car.shadow_slot=slot
			else:car.draw_slot=slot
			mm.set_instance_custom_data(slot,car.finish)
			mm.set_instance_transform(slot,at)
			boxes[key]=boxes[key].expand(at.origin) if slot else AABB(at.origin,Vector3.ZERO)
			counts[key]+=1
	point_beams()
	for k in batches.size():
		if not batches[k]:continue
		if counts[k]:bound(batches[k],boxes[k])
		if batches[k].visible_instance_count!=counts[k]:batches[k].visible_instance_count=counts[k]

func point_beams() -> void:
	if beam_targets.size()>beams.size()/2:
		beam_targets.sort_custom(func(a,b):return a[0]<b[0])
	for j in beams.size()/2:
		var shown:=j<beam_targets.size()
		beams[j*2].visible=shown
		beams[j*2+1].visible=shown
		if not shown:continue
		var car:Driver=beam_targets[j][1]
		var f:=aligned(car.position,car.ahead)
		var gain:=after_dark*(1.-smoothstep(42.,72.,sqrt(beam_targets[j][0])))
		var aimed:=f.basis.z-f.basis.y*.148
		for i in 2:
			var side:=i*2-1
			var beam:=beams[j*2+i]
			beam.position=f*Vector3(.548*side,.924 if car.group==2 else .668,car.half+.146)
			beam.basis=Basis.looking_at(aimed+f.basis.x*(.036*side),Vector3.UP)
			beam.light_energy=5.463*gain

func road(t:Town) -> void:
	var signs := []
	for row in network.crossings:
		var p := Vector2(row[0],row[1])
		var d := Vector2(row[2],row[3])
		var n := Vector2(-d.y,d.x)
		for s: float in [-1,1]:
			var pos := p + n*(float(row[4])*.5+.613)*s - d*1.94*s
			var norm := -Vector3(d.x,0,d.y)*s
			var tr := Transform3D(Basis(Vector3.UP.cross(norm),Vector3.UP,norm),t.gy(pos.x,pos.y))
			signs.append(tr)
	t.many(t.shape(crossing.bind(t,Transform3D.IDENTITY)),signs,[],237.)

static func crossing(t: Town, tr: Transform3D) -> void:
	t.box("paint", tr.translated_local(Vector3.DOWN * 0.12), Vector3(0.068, 2.37, 0.068), Color("7a858d"))
	t.box("paint", tr.translated_local(Vector3(0, 2.23, 0.034)), Vector3(0.86, 0.86, 0.042), Color("bccb46"), true)
	for side in [0, 1]:
		var f := tr * t.at_(0, 2.66, 0.034, Vector3(0, PI * side, 0))
		t.box("paint", f.translated_local(Vector3(0, -0.35, 0.026)), Vector3(0.70, 0.70, 0.013), BLUE)
		var top := f * Vector3(0, 0.292, 0.041)
		t.quad("paint", f * Vector3(-0.318, -0.256, 0.041), f * Vector3(0.318, -0.256, 0.041), top, top, Color.WHITE, Rect2(0, 0, 1, 1))
		for q in [[0, 0.081, 0.049, 0.052, 0], [0, -0.058, 0.052, 0.132, 0.24], [0.005, -0.14, 0.032, 0.096, 0.68], [-0.017, -0.14, 0.032, 0.095, -0.56], [0.0, -0.06, 0.026, 0.15, 1.1]]:
			t.box("paint", f * t.at_(q[0], q[1], 0.05, Vector3(0, 0, q[4])), Vector3(q[2], q[3], 0.005), Color("15161c"))
		for j in 6:
			t.box("paint", f.translated_local(Vector3((j - 2.5) * 0.071, -0.226, 0.045)), Vector3(0.044, 0.031, 0.005), Color("15161c"))

static func plate(t: Town, x: Transform3D, words: String, width: float, height: float) -> void:
	t.box("paint", x.translated_local(Vector3(0, -height * 0.5, 0)), Vector3(width, height, 0.036), WHITE, true)
	t.box("paint", x.translated_local(Vector3(0, 0.014 - height * 0.5, 0.022)), Vector3(width - 0.028, height - 0.028, 0.014), BLUE, true)
	var label := TextMesh.new()
	label.text = words
	label.font = load("res://tex/Literata.ttf")
	label.font_size = 56
	label.pixel_size = height / 104.0
	label.depth = 0.004
	var mi := t.put(label, x.translated_local(Vector3.BACK * 0.042), t.plain(Color.WHITE, ""))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 75.0
