extends SceneTree
## --headless --script res://tests/crosswalks.gd
## Run the real zebra, vehicle and pavement geometry, including shelter
## collision shapes. One tiny mesh per vehicle slot replaces the town.
const Crowd=preload("res://game/people.gd")
const Figures=preload("res://game/citizens.gd")
const Traffic=preload("res://game/leisure/traffic.gd")
const Stops=preload("res://game/transit.gd")
const Crosswalks=preload("res://game/residents/crosswalks.gd")
var stage:=Node3D.new()
var town:=Town.new()
var world:=World.new()
var w:=Walker.new()
var flora:=Flora.new()
var p:=Crowd.new()
var line:=Traffic.new()
var bus:=Traffic.Driver.new()
var routes:=p.crosswalks
var checks:=0
var failures:=0
var max_step:=.0
var sampled:=0

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<10:push_error(what)
	failures+=1

func terrain()->void:
	root.add_child(stage)
	for node in [town,world,w,flora,p.pets.root,p.social.overlay,p.social.speech,p.social.pet_sound,p.buskers.music.voice,
			p.buskers.shell,p.feeding.birds.rig.root]:
		stage.add_child(node)
	w.set_process(false)
	w.set_physics_process(false)
	world.d=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	world.city=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	world.nx=world.d.nx
	world.nz=world.d.nz
	world.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	world.outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	town.d=world.d
	town.world=world
	town.streets=line
	town.restoring=true
	w.world=world
	w.flora=flora
	w.town=town
	w.outing={"drive":preload("res://game/leisure/drive.gd").new(),"mode":""}
	line.host=town
	line.world=world
	line.network=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	line.lights=ShaderMaterial.new()
	for body in 5:line.radii[body]=.478 if body==2 else .32
	for i in Traffic.Vehicles.SLOT_COUNT:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=BoxMesh.new()
		batch.instance_count=150
		line.batches.append(batch)
	for row:Dictionary in line.network.routes:
		var trip:=Traffic.Trip.new()
		trip.curve.bake_interval=.967
		for point in row.path:trip.curve.add_point(Vector2(point[0],point[1]))
		trip.length=trip.curve.get_baked_length()
		trip.stops=row.stops
		trip.station=trip.curve.get_closest_offset(Vector2(68,3890))
		trip.signals=row.lights
		for i in (1 if trip.stops else int(row.count)):
			var car:=bus if trip.stops else Traffic.Driver.new()
			car.group=2 if trip.stops else 0
			car.half=5.943 if trip.stops else 2.17
			car.index=line.fleet.size()
			car.trip=trip
			car.cruise=8.144+sin(i*4.719)*1.62
			car.target=car.cruise
			car.v=car.cruise*.707
			car.s=(i+.181)*trip.length/int(row.count)
			car.position=trip.point(car.s)
			car.ahead=trip.heading(car.s)
			line.fleet.append(car)
	line.line=bus
	for light in line.network.lights:
		var front:=Vector3(light[2],0,light[3])
		var base:Vector3=Vector3(light[0],0,light[1])+front*8.46+Vector3.UP.cross(front)*(light[4]*.5+.973)
		if light.size()>6:base=Vector3(light[6],0,light[7])
		var shapes:=Stops.new(town)
		shapes.obstacle(base,.123,7)
	for row in line.network.parked:
		var center:=Vector2(row[0],row[1])
		var z:=Vector2(row[2],row[3]).normalized()*2.15
		var x:=z.orthogonal()*(.88/2.15)
		town.block(PackedVector2Array([center-x-z,center+x-z,center+x+z,center-x+z]))
	# Only collision shapes from the stop constructor. Do not mount street
	# furniture meshes or text, which would require the entire tile set.
	var shapes:=Stops.new(town)
	for row in line.network.stops:
		var front:=Vector3(row[3],0,-row[2])
		var f:=Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),town.gy(row[0],row[1]))
		shapes.obstacle(f*Vector3(3.13,.0,2.944),.067,6)
		if not row[5]:continue
		f.origin.y+=.087
		town.add_deck(f,5.94,2.971,f.origin.y)
		for s:int in [-1,1]:shapes.rect(f.translated_local(Vector3(2.596*s,0,-.165)),.081,1.623)
		shapes.rect(f.translated_local(Vector3(0,0,-.97)),5.21,.087)
		shapes.rect(f.translated_local(Vector3(-.25,0,-.494)),2.921,.386)
	for file in ["trees","city_trees","avenue_trees"]:
		var trees:=FileAccess.get_file_as_bytes("res://data/%s.bin"%file).to_float32_array()
		for i in range(0,trees.size(),6):
			var kind:=int(trees[i+3])
			if kind in [7,9]:continue
			var x:=trees[i]
			var z:=trees[i+2]
			if x< -1280. or x>1430. or z< -340. or z>2300.:continue
			var key:=Vector2i(floori(x/4.),floori(z/4.))
			var girth:float=Flora.TALL[kind]*.0115*trees[i+4]
			flora.trunks.get_or_add(key,[]).append(Vector3(x,z,.12+girth))

func community()->void:
	p.player=w
	p.models=Figures.new()
	stage.add_child(p.models.root)
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	file.seek(20)
	p.models.variants=file.get_32()
	p.models.seasons=file.get_32()
	p.models.strides=file.get_buffer(p.models.variants*4).to_float32_array()
	p.models.heights=file.get_buffer(p.models.variants*4).to_float32_array()
	var trails:Array=preload("res://game/residents/walkways.gd").rows()
	for row in trails:
		var path:=Crowd.Walk.new()
		path.double=row.side
		for point in row.p:path.curve.add_point(Vector2(point[0],point[1]))
		p.walks.append(path)
	p.scenes.build(p)
	p.level=2
	routes.build(p)

func inspect()->void:
	var accepted:=[]
	var count:=0
	var most:=.0
	for s in routes.spots:
		var before:=Time.get_ticks_usec()
		var result:=routes.inspect(p,s)
		var step:=(Time.get_ticks_usec()-before)/1000.
		most=maxf(step,most)
		if not result:
			print("Skipped ",s.id," cost %.2f"%step," edge ",snappedf(s.edge-s.width*.5,.01)," gates ",s.gates.size())
			continue
		var ready:=0
		for r in s.agents:
			if r.a.state<0:continue
			ready+=1
			verify(routes.site(r.a.uid)==s.id,"Missing resident index")
			for side in [-1,1]:
				var path:Curve2D=r.paths[side]
				verify(path.get_baked_length()>5.3,"Short approach")
				for k in path.point_count:
					var q:=path.get_point_position(k)
					verify(p.passable(q,p.height(q)) and not Crosswalks.Paths.road(p,q),"Side path leaves pavement")
					verify(p.scenes.surfaces.paved(q),"Unpaved curb %d at %s"%[s.id,q])
				for k in ceili(path.get_baked_length()/.046):
					var q:=path.sample_baked(.046*k)
					verify(p.scenes.surfaces.paved(q),"Curve crossed unpaved cell %d at %s"%[s.id,q])
		print(s.id," people ",ready," lights ",s.phase_id," gates ",s.gates.size()," cost %.2f"%step)
		count+=ready
		accepted.append(s.id)
	verify(count>=56 and accepted.size()>=41,"Too few usable crossings")
	print("Approved ",accepted.size()," crossings ",count," neighbours. Max single site %.3f ms"%most)
	print(accepted)
	for key in [3,24,28,29,41,43,47,66,70,73,75]:
		verify(key in accepted,"Important junction disabled %s"%key)

var min_gap:=INF
var clips:=0
var waits:=0
var transitions:=0
var braking_frames:=0
var braking_urban:=0
var braking_crossing:=0
var late:=0
var complete:=0
var roster:Array[Traffic.Driver]=[]
var worst:=.0

func isolate(s:Crosswalks.Spot)->void:
	routes.reset()
	roster=line.fleet.duplicate()
	for car in roster:car.online=false
	line.fleet.clear()
	line.decided=0
	line.accumulator=.2
	line.cycle=19. if s.phase_id<=0 else 41.
	p.visible_people.clear()
	p.nearby_idlers.clear()
	p.road_origin=s.center+s.axis*7.9+s.across*(s.edge+4.28)
	w.position=Vector3(p.road_origin.x,p.height(p.road_origin),p.road_origin.y)
	var a:=0
	for r in s.agents:
		if r.a.state<0:continue
		r.completed=0
		r.a.priority=.161
		r.a.off=false
		r.along=.36+1.714*a
		r.a.xz=r.path().sample_baked(r.along)
		r.a.y=p.height(r.a.xz)
		r.begin("approach")
		a+=1
	s.cooldown=.0

func spawn(gate,offset:float,number:int,speed:=8.33,separate:=false)->void:
	var car:Traffic.Driver=gate.road.cars[number%gate.road.cars.size()]
	if car.online:return
	car.s=fposmod(gate.start-offset,car.trip.length)
	car.position=car.trip.point(car.s)
	if separate and line.occupied(car.position):return
	car.online=true
	car.ahead=car.trip.heading(car.s)
	car.target=car.cruise
	car.v=speed
	if separate:
		for light in car.trip.signals:
			if fposmod(line.cycle+light[1]*22.,44.)<17.5:continue
			var distance:=fposmod(light[0]-car.s,car.trip.length)
			car.v=minf(car.v,sqrt(7.46*distance))
	car.wait=.0
	car.last_stop=-1.
	car.doors=.0
	car.gap=49.
	# Initialise a scheduled bus just as it appears after a time jump.
	if separate:Traffic.Spacing.enter(car)
	line.fleet.append(car)

func rejoin()->void:
	for car in roster:car.online=true
	line.fleet.assign(roster)
	routes.reset()

func check_step(s:Crosswalks.Spot,r:Crosswalks.Traveller,old:Vector2,state:String,dt:float)->void:
	var a=r.a
	if a.state<0 or a.priority>1.:return
	var delta:=old.distance_to(a.xz)
	max_step=maxf(max_step,delta)
	verify(delta<2.867*dt+.00024,"Position jump at %s: %.3f in %.3f s"%[s.id,delta,dt])
	verify(not a.off and not a.moving,"Unexpected disappearance or duplicate movement")
	if a.off:return
	if state!=r.stage:
		transitions+=1
		if r.stage=="cross":
			verify(Crosswalks.Traffic.green(s,line.cycle,.0),"Crossed against own phase")
			verify(routes.crossing(a.uid),"Missing crosswalk occupancy")
		if r.stage=="yield":verify(check_before,"Vehicle too near at time of claiming crossing %d"%s.id)
		if r.stage=="look":waits+=1
	if r.stage=="cross":
		worst=maxf(worst,r.elapsed)
		sampled+=1
		verify(absf((a.xz-s.center).dot(s.axis))<1.294,"Stepped off zebra")
		verify(p.passable(a.xz,a.y),"Walked through a post")
		if s.phase_id>=0 and not Crosswalks.Traffic.green(s,line.cycle,.0):late+=1
	if r.stage!="cross":verify(p.scenes.surfaces.paved(a.xz),"Step in grass %d at %s"%[s.id,a.xz])
	for b in s.agents:
		if b!=r and not b.a.off:
			verify(a.xz.distance_to(b.a.xz)>.68,"Two travellers overlapped")
	for car in line.fleet:
		var rel:Vector2=a.xz-car.position
		if rel.length_squared()>156.:continue
		var longitudinal:=maxf(.0,absf(rel.dot(car.ahead))-car.half)
		var lateral:=maxf(.0,absf(rel.cross(car.ahead))-(1.273 if car.group==2 else .924))
		var gap:=Vector2(longitudinal,lateral).length()
		min_gap=minf(min_gap,gap)
		verify(gap>.424,"Traffic contact at %s in %s, gap %.3f"%[s.id,r.stage,gap])
		if gap<=.424:clips+=1

var check_before:=false

func step(s:Crosswalks.Spot,dt:float)->void:
	var before:=[]
	check_before=Crosswalks.Traffic.clear(s)
	for r in s.agents:before.append([r.a.xz,r.stage])
	p.visible_people.clear()
	p.nearby_idlers.clear()
	p.local_seconds+=dt
	routes.tick(p,dt,p.road_origin,1.,.0)
	routes.guard(p,dt)
	if routes.braking:braking_frames+=1
	var old:=[]
	for car in line.fleet:old.append([car.s,car.v,line.clearances.get(car,INF),car.gap])
	line.move(dt,p.road_origin,true)
	for j in line.fleet.size():
		var car:=line.fleet[j]
		verify(old[j][1]-car.v<=5.361*dt,"Braking stronger than fleet permits")
		if car.v>1.:
			var ds:=fposmod(car.s-old[j][0],car.trip.length)
			if ds+.003<dt*car.v:
				if float(old[j][2])<=ds+.003:braking_crossing+=1
				if braking_urban<10:print("Short step site ",s.id," driver ",car.index," speed ",car.v," clipped by ",car.v*dt-ds," local ",car.position-s.center," heading ",car.ahead," gap ",car.gap," prior ",old[j][3]," crossing ",old[j][2])
				braking_urban+=1
	for i in s.agents.size():
		check_step(s,s.agents[i],before[i][0],before[i][1],dt)

func circuit()->void:
	var all:=routes.spots.duplicate()
	var visited:=0
	for s in all:
		if s.state!=1:continue
		routes.spots.assign([s])
		isolate(s)
		# A fast car very near the crossing must be allowed to continue.
		# Another one farther upstream has enough room to stop progressively.
		for gate in s.gates:
			spawn(gate,19.7,0,9.724,true)
			spawn(gate,49.5,1,7.213,true)
		var eligible:=0
		for r in s.agents:
			if r.a.state>0:eligible+=1
		for j in 690:
			var dt:=.08333 if s.id%2 else .096
			step(s,dt)
			var done:=0
			for r in s.agents:
				if r.completed:done+=1
			if done==eligible and j*dt>18.:break
		for r in s.agents:
			if r.a.state>0:
				if r.completed>0:complete+=1
				verify(r.completed>0,"Never crossed %s at %s after %.1f s"%[s.id,r.stage,r.elapsed])
		visited+=1
		rejoin()
	routes.spots.assign(all)
	verify(visited>=41 and sampled>=3500 and is_finite(min_gap),"No traffic coverage")
	print("Traffic ",visited," sites, ",complete," crossings, ",sampled," zebra poses, ",waits," waits, ",transitions," transitions. Min bodywork clearance %.4f m"%min_gap)
	print("Braking ",braking_frames," frames, ",clips," contacts, ",braking_urban," clipped motion frames (",braking_crossing," due to zebra). Max occupancy %.2f s, "%worst,late," frames outside phase")

func only(s:Crosswalks.Spot)->Crosswalks.Traveller:
	isolate(s)
	var lead:Crosswalks.Traveller
	for r in s.agents:
		if r.a.state<0:continue
		if not lead:lead=r
		else:
			r.a.priority=2.
			r.a.off=true
	lead.along=.0
	lead.a.xz=s.curb(lead.side,lead.lane)
	lead.a.y=p.height(lead.a.xz)
	lead.begin("look",.0)
	return lead

func brake_limits()->void:
	var all:=routes.spots.duplicate()
	var queued:=0
	var seen:=0
	for i in [3,24,28,29,43,47,66,70,75]:
		var s:Crosswalks.Spot=all[i]
		routes.spots.assign([s])
		for gate in s.gates:
			# Test either side of the safe stopping distance on every
			# approach, including both visits on the long bus route.
			var r:=only(s)
			for speed:float in [.0,.73,3.54,8.7,10.97]:
				var margin:=Crosswalks.Traffic.distance_to_stop(speed)
				for delta:float in [-.037,.018]:
					var car:Traffic.Driver=gate.road.cars[0]
					car.online=false
					line.fleet.clear()
					spawn(gate,margin+delta,0,speed)
					if delta<.0:verify(not Crosswalks.Traffic.clear(s),"Accepted an unsafe gap on route %s"%i)
					elif Crosswalks.Traffic.clear(s):seen+=1
			rejoin()
			if gate.road.cars.size()<3 or i not in [3,24,70]:continue
			r=only(s)
			r.side=-1 if gate.lo+gate.hi>=.0 else 1
			r.a.xz=s.curb(r.side,r.lane)
			r.a.y=p.height(r.a.xz)
			r.crossing_speed=1.149
			spawn(gate,15.43,0,8.1)
			spawn(gate,28.28,1,7.63)
			spawn(gate,43.04,2,7.71)
			var stop_times:=[-1,-1,-1]
			var begin:float=gate.gap(line.fleet[0].s)
			for j in 322:
				step(s,.064)
				for k in 3:
					var v:=line.fleet[k].v
					if stop_times[k]<0 and v<1.6:stop_times[k]=j
					if k:
						var lead:=line.fleet[k-1]
						var next:=line.fleet[k]
						var gap:=fposmod(lead.s-next.s,lead.trip.length)-lead.half-next.half
						verify(gap>.28,"Bumper contact in waiting queue")
			verify(stop_times[0]>=0 and stop_times[1]>stop_times[0] and stop_times[2]>stop_times[1],"Drivers did not brake in order %s at %s"%[stop_times,s.id])
			verify(gate.gap(line.fleet[0].s)>begin and line.fleet[0].v>1.,"Car remained stopped on a cleared crossing")
			verify(r.completed>0,"Traveller never left the queue")
			rejoin()
			queued+=1
	routes.spots.assign(all)
	verify(braking_crossing==0,"Crossing clearance unexpectedly truncated a frame")
	verify(braking_urban==0,"Hard stop before completing the frame")
	print("Stopped and restarted ",queued," three-car queues, ",seen," boundary cases allowing safe entry")
	verify(queued>=3 and seen>=60,"Incomplete fleet braking coverage")

func horn_and_car()->void:
	var all:=routes.spots.duplicate()
	var s:Crosswalks.Spot=all[70]
	routes.spots.assign([s])
	var r:=only(s)
	var drive=w.outing.drive
	var eye:=p.road_origin
	p.road_user=true
	drive.active=true
	drive.heading=atan2(-s.axis.x,-s.axis.y)
	for sign_:float in [-1.,1.]:
		p.road_direction=s.axis*sign_
		p.road_origin=s.center-p.road_direction*16.
		p.road_speed=12.4
		for j in 23:
			step(s,.075)
			verify(r.stage=="look","Stepped in front of approaching player")
	p.road_origin=s.center-s.axis*7.2
	p.road_speed=.0
	p.bell=true
	step(s,.08)
	p.bell=false
	verify(r.alarm>.8 and r.a.observation>.0,"No glance after horn at curb")
	for j in 10:step(s,.08)
	verify(r.stage=="look","Did not wait after horn")
	p.road_user=false
	p.road_origin=eye
	drive.active=false
	drive.parked=true
	drive.parked_at=s.center
	for j in 51:step(s,.081)
	verify(r.stage=="look" and routes.braking==0,"Parked vehicle should not start a queue")
	drive.parked=false
	for j in 24:
		step(s,.08)
		if r.stage=="cross":break
	verify(r.stage=="cross","Did not leave when safe")
	p.road_user=true
	p.road_origin=s.center-s.axis*7.86
	drive.active=true
	p.bell=true
	step(s,.08)
	p.bell=false
	verify(r.hurry>1.,"Did not respond to horn mid-crossing")
	p.road_user=false
	p.road_origin=eye
	drive.active=false
	r.a.held_for=24.
	for j in 260:
		step(s,.079)
		if r.completed:break
	verify(r.completed==1,"Speech stranded a walker on the zebra")
	rejoin()
	# The player might stop sideways across the far lane *after* entry.
	# Return to the original pavement without skipping any intermediate pose.
	r=only(s)
	var side:=r.side
	for j in 21:step(s,.08)
	drive.parked=true
	drive.parked_at=s.center-s.across*r.side*.55
	var closest:=INF
	for j in 204:
		step(s,.08)
		var rel:Vector2=r.a.xz-drive.parked_at
		var body:=Vector2(maxf(.0,absf(rel.dot(s.axis))-2.218),maxf(.0,absf(rel.cross(s.axis))-.916))
		closest=minf(closest,body.length())
		if r.stage not in ["yield","cross"]:break
	print("Blocked exit ",r.stage," smallest distance to the player's parked car %.3f m"%closest)
	verify(closest>.56 and r.stage=="depart" and r.side==side and not routes.protected,"Trapped when player blocked the exit")
	drive.parked=false
	rejoin()
	routes.spots.assign(all)

func duty_hour(at:float)->float:
	var trip:=bus.trip
	if at<trip.station:return 6.+.5*at/trip.station
	return (360.+Traffic.RETURN_AT+Traffic.LEG_MINUTES*(at-trip.station)/(trip.length-trip.station))/60.

func clock_changes()->void:
	# Ask the actual timetable for the first pose near every stop and red
	# signal, on both legs. Include a second seek to the identical time.
	var original:=line.fleet.duplicate()
	line.fleet.assign([bus])
	var far:=Vector2(3144.,-981.)
	var checked:=0
	var clips_at_jump:=0
	var opens:=0
	var restarts:=0
	var targets:=[]
	for stop in bus.trip.stops:targets.append([stop,-1])
	targets.append_array(bus.trip.signals)
	for dt:float in [.033333,.1]:
		for target in targets:
			var red:bool=target[1]>=0
			var goal:float=target[0]
			var start:=fposmod(goal-.86,bus.trip.length)
			var hour:=duty_hour(start)
			line.cycle=fposmod(23.-22.*float(target[1]),44.) if red else .0
			line.service(hour,far,true)
			line.service(hour,far,true)
			verify(bus.online and absf(bus.s-start)<.003,"Missed timetable placement")
			var opened:=false
			var frozen:=false
			for i in ceili(3.2/dt):
				var station:=bus.s
				var v:=bus.v
				line.service(hour,far)
				line.move(dt,far,true)
				var ds:=fposmod(bus.s-station,bus.trip.length)
				if bus.v>.16 and ds+.003<dt*bus.v:clips_at_jump+=1
				if i:verify(v-bus.v<=5.361*dt,"Braking stronger than service allows")
				verify(fposmod(bus.s-start,bus.trip.length)<=.865,"Overran target after time jump")
				if not red and bus.doors>.73:
					if not opened:opens+=1
					opened=true
					verify(bus.v<.031,"Bus moves while doors are open")
					if not frozen:
						var wait:=bus.wait
						var doors:=bus.doors
						var s:=bus.s
						for j in 9:line.service(hour,far)
						verify(bus.s==s and bus.wait==wait and bus.doors==doors,"Frozen timetable advanced doors")
						frozen=true
			verify(bus.v<.03 and (red or opened),"Vehicle failed to stop for timetable event")
			if red:
				line.cycle=fposmod(2.-22.*float(target[1]),44.)
				for i in ceili(1.7/dt):line.move(dt,far,true)
				if bus.v>1.:restarts+=1
			checked+=1
	line.fleet.assign(original)
	verify(opens==2*bus.trip.stops.size() and restarts==2*bus.trip.signals.size(),"Bus did not resume")
	verify(clips_at_jump==0,"Bus jumped to an impossible initial speed")
	print("Clock jumps ",checked," doors ",opens," green restarts ",restarts," clipped steps ",clips_at_jump)

func timetable()->void:
	var all:=routes.spots.duplicate()
	var s:Crosswalks.Spot=all[24]
	routes.spots.assign([s])
	var r:=only(s)
	for j in 24:step(s,.09)
	verify(r.stage=="cross","Missing walker at bus crossing")
	var shifted:=0
	for gate in s.gates:
		if gate.road.path!=bus.trip:continue
		bus.online=false
		line.fleet.clear()
		routes.traffic.remember(line)
		line.fleet.append(bus)
		var expected:float=.5*(gate.start+gate.finish)
		var hour:=duty_hour(expected)
		line.service(hour,p.road_origin,true)
		verify(bus.online and absf(bus.s-expected)<.003,"Missing timetable arrival")
		routes.guard(p,.1)
		verify(absf(bus.s-expected)>12. and Crosswalks.Traffic.clear(s),"Bus synchronised onto an occupied zebra")
		# A forced move has found a safe point. Put a temporary stop just
		# beyond it to exercise the first pose after the final adjustment.
		var stops:=bus.trip.stops
		var goal:=bus.s+.43
		bus.trip.stops=[goal]
		line.move(.1,p.road_origin,true)
		verify(bus.v<1.38 and bus.s<=goal,"Repositioned bus still at cruise speed")
		bus.trip.stops=stops
		# An ordinary moving bus should never be repositioned by the rule.
		routes.traffic.remember(line)
		var after:=bus.s
		routes.guard(p,.1)
		verify(bus.s==after,"Unexpected bus jump outside timetable change")
		var here:Vector2=r.a.xz
		var before:=r.elapsed
		p.preview_schedule=true
		for i in 12:
			p.nearby_idlers.clear()
			p.visible_people.clear()
			routes.tick(p,.0,p.road_origin,.0,1.)
		p.preview_schedule=false
		verify(r.a.xz==here and r.elapsed==before and not r.a.off and r.stage=="cross","Paused zebra moved")
		shifted+=1
	verify(shifted>0,"No active bus lane in the schedule test")
	print("Paused zebra ",s.id," protected lane arrivals ",shifted)
	var old:=p.road_origin
	p.road_origin=Vector2(3144.,-981.)
	p.preview_schedule=true
	p.check_behind=true
	for i in 145:
		p.nearby_idlers.clear()
		p.visible_people.clear()
		routes.tick(p,.085,p.road_origin,.0,1.)
		routes.guard(p,.085)
		if r.completed:break
		verify(not r.a.off and r.stage=="cross","Mid-crossing schedule pop")
	verify(r.completed==1 and not routes.protected,"Remote timer left traffic stopped")
	p.preview_schedule=false
	p.check_behind=false
	p.road_origin=old
	rejoin()
	routes.spots.assign(all)

func junctions()->void:
	var all:=routes.spots.duplicate()
	for index in [41,43,47]:
		var s:Crosswalks.Spot=all[index]
		routes.spots.assign([s])
		var longest:=.0
		var hidden:=0
		var total:=0
		for side:int in [-1,1]:
			for cycle:float in [.0,7.,14.,21.,28.,35.,42.]:
				var r:=only(s)
				r.side=side
				r.along=r.path().get_baked_length()*.79
				r.a.xz=r.path().sample_baked(r.along)
				r.a.y=p.height(r.a.xz)
				r.a.off=true
				r.invited=false
				r.begin("approach")
				p.road_origin=s.center+s.axis*4.1-s.across*(s.edge+.7)
				line.cycle=cycle
				var elapsed:=.0
				for j in 742:
					step(s,.085)
					elapsed+=.085
					if r.a.off:
						hidden+=1
						break
					if r.completed:break
				total+=r.completed
				longest=maxf(longest,elapsed)
				if not r.completed:print("Missed ",index," stage ",r.stage," at ",r.a.xz," side ",r.side," since ",r.elapsed," blocked ",r.blocked," off ",r.a.off)
				rejoin()
		print("Junction ",index," step-off ",s.edge," offset ",s.shift," completed ",total," longest %.2f s, "%longest,hidden," hidden")
		verify(total==14,"Junction did not clear during a full signal window")
	routes.spots.assign(all)

func winter()->void:
	var all:=routes.spots.duplicate()
	var s:Crosswalks.Spot=all[3]
	routes.spots.assign([s])
	var marks:=p.player.world.snowpack.marks
	var durations:=[]
	for dt:float in [.016667,.03333,.06125,.1]:
		var r:=only(s)
		p.models.winter=.93
		p.models.rain=.168
		p.road_origin=s.center+s.axis*4.
		marks.active=true
		marks.centre=s.center
		marks.count=0
		var timer:=.0
		while timer<16. and not r.completed:
			step(s,dt)
			timer+=dt
		verify(r.completed==1 and marks.count>=10,"Missing winter steps at %.5f"%dt)
		durations.append(timer)
		marks.active=false
		p.models.winter=.0
		p.models.rain=.0
		rejoin()
	print("Cold crossing 60–10 Hz ",durations," seconds")
	verify(durations.max()-durations.min()<.38,"Movement differs at low frame rates")
	routes.spots.assign(all)

func bend_limits()->void:
	# Two vehicles on the same route can face almost at right angles.
	# Stage a queue with the lead car just beyond the bend and verify
	# both the arc distance and the actual distance traversed each frame.
	var lead:=line.fleet[62]
	var tail:=line.fleet[63]
	var trip:=tail.trip
	var apex:=trip.curve.get_closest_offset(Vector2(434.792,576.352))
	var signal_:Array=trip.signals[1]
	verify(lead.trip==trip and absf(apex-signal_[0]-10.2)<.3,"Changed traffic fixture")
	var old:=line.fleet.duplicate()
	var fastest:=.0
	var min_separation:=INF
	var clips_at_bend:=0
	var clips_at_light:=0
	var restored:=0
	for dt:float in [.016667,.03333,.06125,.08333,.096,.1]:
		for bend:bool in [false,true]:
			line.fleet.clear()
			line.decided=0
			line.accumulator=.2
			line.cycle=fposmod((2. if bend else 22.4)-22.*float(signal_[1]),44.)
			var goal:float=apex+8.76 if bend else signal_[0]
			for car in [lead,tail]:
				if car==lead and not bend:continue
				car.online=true
				car.s=goal-(.0 if car==lead else 22.6)
				car.v=.0 if car==lead else 9.45
				car.gap=48.
				car.position=trip.point(car.s)
				car.ahead=trip.heading(car.s)
				car.target=car.cruise
				line.fleet.append(car)
			var moved:=false
			var stopped:=false
			for i in ceili(11.6/dt):
				var t:=dt*i
				if t<6.4 and bend:line.yield_to(lead,.0)
				if t>=6.4 and not moved:
					moved=true
					line.cycle=fposmod(2.-22.*float(signal_[1]),44.)
				var old_s:=tail.s
				var old_speed:=tail.v
				line.move(dt,Vector2(435.,576.),true)
				verify(old_speed-tail.v<=5.361*dt,"Physical deceleration exceeded")
				var ds:=tail.s-old_s
				if tail.v>1. and ds+.003<dt*tail.v:
					if bend:clips_at_bend+=1
					else:clips_at_light+=1
				if bend:
					min_separation=minf(min_separation,lead.s-tail.s)
					if absf(tail.s-apex)<1.9:fastest=maxf(fastest,tail.v)
				elif not moved:verify(tail.s<=goal+.002,"Stopped beyond red light")
				if not moved and tail.v<.231 and tail.s>goal-(9.7 if bend else .43):stopped=true
			verify(stopped,"Did not settle in time before green at %.3f s"%dt)
			if tail.s>goal+1.:restored+=1
	line.fleet.assign(old)
	line.decided=0
	line.accumulator=.2
	print("Queue and stop line 60–10 Hz ",clips_at_bend," / ",clips_at_light," clipped frames, closest %.3f m, peak on turn %.3f m/s, restarted "%[min_separation,fastest],restored)
	verify(clips_at_bend==0 and clips_at_light==0,"Vehicle skipped distance during braking")
	verify(min_separation>=5.35 and fastest<5.51 and restored==12,"Unstable curve speed, spacing or restart")

func distant()->void:
	# The simulation includes walkers beyond the close-up interaction area.
	# An admitted but stationary neighbour at 111 m is still a real obstacle.
	var all:=routes.spots.duplicate()
	var s:Crosswalks.Spot=all[66]
	routes.spots.assign([s])
	var r:=only(s)
	r.side=-1
	r.along=4.22
	r.a.xz=r.path().sample_baked(r.along)
	r.a.y=p.height(r.a.xz)
	r.begin("approach")
	var traveller:=Crowd.Resident.new()
	traveller.role="walk"
	traveller.off=false
	traveller.xz=r.path().sample_baked(r.along-1.42)
	p.locals.append(traveller)
	var nearest:=INF
	for i in 76:
		p.road_origin=s.center+Vector2(-108.,-26.)
		step(s,.084)
		nearest=minf(nearest,r.a.xz.distance_to(traveller.xz))
	p.locals.erase(traveller)
	verify(nearest>=.687 and nearest<1.17,"Missed distant neighbour at %.3f m"%nearest)
	print("Distant pavement encounter %.3f m"%nearest)
	rejoin()
	routes.spots.assign(all)

func corners()->void:
	var all:=routes.spots.duplicate()
	for ids in [[64,65,66,73],[41,42,43,44,45,46,47]]:
		routes.reset()
		routes.spots.clear()
		var actors:=[]
		for i in ids:
			var s:Crosswalks.Spot=all[i]
			routes.spots.append(s)
			for r in s.agents:
				if r.a.state<0:continue
				r.a.priority=.1
				r.along=.7
				r.a.xz=r.path().sample_baked(r.along)
				r.a.y=p.height(r.a.xz)
				r.begin("approach")
				r.completed=0
				actors.append(r)
		var center:Vector2=all[ids[0]].center
		var distance:=INF
		var closest:=""
		var gap_count:=0
		for i in 1720:
			# The second half approaches the same intersection from
			# beyond the detailed render radius, in reverse update order.
			if i==860:routes.spots.reverse()
			p.road_origin=center+Vector2(4.,12.) if i<860 else center+Vector2(72.,0.)
			p.visible_people.clear()
			p.nearby_idlers.clear()
			routes.tick(p,.085,p.road_origin,1.,.0)
			line.cycle=fposmod(line.cycle+.085,44.)
			for a in actors:
				if a.a.off:continue
				for b in actors:
					if b.a.off or a.id>=b.id:continue
					var d:float=a.a.xz.distance_to(b.a.xz)
					if d<distance:
						distance=d
						closest="%d <%s> meets %d <%s>"%[a.id,a.stage,b.id,b.stage]
					if d<1.24:gap_count+=1
					verify(d>.679,"Neighbouring zebras share a pavement: "+closest)
		var trips:=0
		for a in actors:trips+=a.completed
		print("Shared pavements ",ids," travelled ",trips," close passes ",gap_count," closest %.3f m "%distance,closest)
		verify(trips>=actors.size(),"Shared pavement stalled")
	routes.spots.assign(all)
	routes.reset()

func run()->void:
	terrain()
	community()
	inspect()
	if failures>0 or OS.get_environment("LN_CROSSWALK_SCAN")=="1":
		p.release()
		stage.queue_free()
		await process_frame
		quit(1 if failures>0 else 0)
		return
	circuit()
	brake_limits()
	horn_and_car()
	timetable()
	junctions()
	winter()
	distant()
	corners()
	bend_limits()
	clock_changes()
	p.release()
	stage.queue_free()
	await process_frame
	print("Crossings ",checks," checks, ",failures," failures. ",sampled," path samples. Largest simulated step %.3f m"%max_step)
	quit(1 if failures>0 else 0)
