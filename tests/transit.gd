extends SceneTree
## --headless --script res://tests/transit.gd
## Run the real line, drivers, boarding controller, pavement and shelter
## collision shapes. One tiny mesh per vehicle slot replaces the town.
const Crowd=preload("res://game/people.gd")
const Figures=preload("res://game/citizens.gd")
const Traffic=preload("res://game/leisure/traffic.gd")
const Stops=preload("res://game/transit.gd")
const Transit=preload("res://game/residents/transit.gd")
var stage:=Node3D.new()
var town:=Town.new()
var world:=World.new()
var w:=Walker.new()
var flora:=Flora.new()
var p:=Crowd.new()
var line:=Traffic.new()
var bus:=Traffic.Driver.new()
var passengers:=p.transit
var checks:=0
var failures:=0
var traces:={}
var poses:={}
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
	line.radii[2]=.478
	for i in Traffic.Vehicles.SLOT_COUNT:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=BoxMesh.new()
		batch.instance_count=2
		line.batches.append(batch)
	for row:Dictionary in line.network.routes:
		if row.stops.is_empty():continue
		var trip:=Traffic.Trip.new()
		trip.curve.bake_interval=.967
		for point in row.path:trip.curve.add_point(Vector2(point[0],point[1]))
		trip.length=trip.curve.get_baked_length()
		trip.stops=row.stops
		trip.station=trip.curve.get_closest_offset(Vector2(68,3890))
		bus.group=2
		bus.half=5.943
		bus.trip=trip
		bus.cruise=8.4
		line.line=bus
		line.fleet.append(bus)
		break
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
			if x< -670. or x>693. or z<312. or z>1194.:continue
			var key:=Vector2i(floori(x/4.),floori(z/4.))
			var girth:float=Flora.TALL[kind]*.0115*trees[i+4]
			flora.trunks.get_or_add(key,[]).append(Vector3(x,z,.12+girth))

func community()->void:
	p.player=w
	p.models=Figures.new()
	stage.add_child(p.models.root)
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	verify(file.get_buffer(4).get_string_from_ascii()=="PED4","Invalid passenger models")
	var bones:=file.get_32()
	var walk:=file.get_32()
	var stand:=file.get_32()
	var sit:=file.get_32()
	var m:=p.models
	m.variants=file.get_32()
	m.seasons=file.get_32()
	m.strides=file.get_buffer(m.variants*4).to_float32_array()
	m.heights=file.get_buffer(m.variants*4).to_float32_array()
	# Read the same contact data as Transit.claim before creating riders.
	# The STP1 block can be followed by the fitted walking atlas.
	var rows:=m.variants*m.seasons*(walk+stand+sit+4)
	var skin:=Image.create_from_data(bones*3,rows,false,Image.FORMAT_RGBAF,file.get_buffer(bones*3*rows*16))
	var shared:={"skin":null}
	verify(m.motion.setup(skin,m.variants,m.seasons,walk,stand,sit,m.heights,shared),"Invalid passenger motion atlas")
	var routes:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/footways.json"))
	for row in routes:
		var path:=Crowd.Walk.new()
		path.double=row.side
		for point in row.p:path.curve.add_point(Vector2(point[0],point[1]))
		p.walks.append(path)
	p.scenes.build(p)
	passengers.build(p)
	verify(passengers.stops.size()==10,"Wrong number of stops on the scheduled line")

func place(distance:float,offset:float)->Vector2:
	bus.s=distance-offset
	bus.online=true
	bus.position=bus.trip.point(bus.s)
	bus.ahead=bus.trip.heading(bus.s)
	bus.v=4.8
	bus.target=bus.cruise
	bus.gap=12.
	bus.wait=.0
	bus.last_stop=-1.
	bus.doors=.0
	line.accumulator=.2
	line.decided=0
	var platform:Vector2=passengers.stops[distance]
	var eye:=platform+bus.ahead*9.144
	w.position=Vector3(eye.x,p.height(eye),eye.y)
	w.cam.position=Vector3.UP*1.63
	p.road_origin=eye
	p.cell=Vector2i((eye/p.CELL).floor())
	p.idlers.clear()
	p.fresh=true
	for group in p.corners.values():
		for a in group:
			if a.activity=="wait" and a.anchor.distance_squared_to(platform)<289.:p.idlers.append(a)
	traces.clear()
	return eye

func step(dt:float,eye:Vector2)->void:
	p.visible_people.clear()
	p.nearby_idlers.clear()
	p.stay(dt,eye,1.,.0)
	passengers.tick(p,dt,w.cam.global_position)
	for r in passengers.riders:
		var a=r.actor
		poses[r.stage]=true
		var q:=Vector3(a.xz.x,a.y,a.xz.y)
		if r.stage in Transit.ON_FOOT:
			verify(p.passable(a.xz,a.y),"Passenger in obstruction")
			verify(p.visible_people.has(a),"Missing passenger collision")
		else:
			verify(not p.nearby_idlers.has(a),"Double rendered passenger")
		if r.stage in Transit.STAIR:
			verify(bus.v<.07 and bus.doors>.88,"Boarding through closed doors")
			verify(absf(r.at.z-(Transit.FRONT if r.stage=="up" else Transit.REAR))<.035,"Passenger clipped a jamb")
			sampled+=1
		if traces.has(a.uid):
			var before:Vector3=traces[a.uid]
			var stride:=before.distance_to(q)
			max_step=maxf(max_step,stride)
			verify(stride<dt*maxf(2.8,bus.v+1.6)+.02,"Passenger jumped %.3f m at %s"%[stride,r.stage])
		traces[a.uid]=q
	line.move(dt,eye)
	passengers.follow(p)

func circuit()->void:
	for stop:float in passengers.stops:
		var before:=passengers.boarded
		var prior=passengers.riders.front().actor if not passengers.riders.is_empty() else null
		var exits:=passengers.alighted
		var eye:=place(stop,14.)
		var d:=.05
		var used:=false
		for i in 443:
			step(d,eye)
			if not used and bus.doors>.99:
				used=true
				if "--trace" in OS.get_cmdline_user_args():
					print("Stop ",stop," available ",p.idlers.map(func(a):return [a.kind,a.state,a.off,a.xz,passengers.entrance(p,a).size()]))
			if "--trace" in OS.get_cmdline_user_args() and used and i%47==0:
				print(" ",i," ",passengers.riders.map(func(r):return [r.stage,r.index,r.at,r.actor.xz]))
		print("Stop ",stop," joined ",passengers.boarded-before,", left ",passengers.alighted-exits,", bus moved %.2f m"%(bus.s-stop))
		verify(used and bus.s>stop+10.,"Bus missed stop or failed to pull away")
		for r in passengers.riders:verify(r.stage=="ride","Passenger stranded after service")
		if prior and passengers.alighted>exits:
			var key:=Vector2i((prior.xz/p.CELL).floor())
			verify(p.corners[key].count(prior)==1,"Passenger disappeared or duplicated after transfer")
			verify(not p.scenes.covers(p.scenes.roads,prior.xz),"Alighted passenger left in the road")
	verify(passengers.boarded==10 and passengers.alighted==10,"Too few accessible stops")
	verify(sampled>190,"Too few stair steps observed")
	for key in ["approach","up","ride","down","leave","aisle_out","aisle_in"]:
		verify(poses.has(key),"Missing phase "+key)

func block_doors()->void:
	# Player in the front path, a solid obstruction at the rear. Check the
	# door-centred routes directly before choosing anyone from the queue.
	var stop:=3392.16
	var eye:=place(stop,.0)
	bus.v=.0
	bus.wait=8.327
	bus.doors=.4
	bus.last_stop=stop
	p.visible_people.clear()
	p.nearby_idlers.clear()
	p.stay(.05,eye,1.,.0)
	var before:=passengers.riders.size()
	passengers.tick(p,.05,w.cam.global_position)
	verify(passengers.riders.size()==before and not passengers.doors_open,"Responded to a half-open door")
	var frame:=passengers.frame
	var front:=Town.v2(frame*Vector3(Transit.APPROACH,.0,Transit.FRONT))
	var rear:=Town.v2(frame*Vector3(Transit.APPROACH,.0,Transit.REAR))
	p.road_origin=front
	for a in p.nearby_idlers:
		verify(passengers.entrance(p,a).is_empty(),"Boarded through the player")
	var mark:=PackedVector2Array([rear-Vector2(.6,.6),rear+Vector2(-.6,.6),rear+Vector2(.6,.6),rear+Vector2(.6,-.6)])
	town.block(mark)
	bus.doors=1.
	passengers.tick(p,.05,w.cam.global_position)
	verify(passengers.riders.size()==before,"New boarder with both paths blocked")
	for r in passengers.riders:verify(r.stage=="ride","Stepped out into a blocked exit")
	for group in town.solid.values():group.erase(mark)
	p.road_origin=eye
	bus.wait=0.
	bus.doors=.0
	passengers.tick(p,.05,w.cam.global_position)

func off_camera()->void:
	# Observe a queue member, move the camera out of range halfway through
	# boarding, and let the service continue. No transfer back to the source.
	var eye:=place(2548.16,14.)
	var traveller
	var saved:=Vector2.ZERO
	var prior:=Vector2.ZERO
	var moved:=false
	for i in 474:
		p.visible_people.clear()
		p.nearby_idlers.clear()
		p.stay(.05,eye,1.,.0)
		passengers.tick(p,.05,w.cam.global_position)
		for r in passengers.riders:
			if traveller==null and r.stage=="approach":
				traveller=r.actor
				saved=traveller.anchor
				prior=traveller.xz
			if r.actor==traveller:
				if not moved and r.stage=="up":
					eye+=Vector2(490.,-80.)
					w.position=Vector3(eye.x,world.ground(eye.x,eye.y),eye.y)
					p.road_origin=eye
					passengers.reset()
					moved=true
				verify(prior.distance_to(traveller.xz)<.56,"Passenger teleported after map move")
				prior=traveller.xz
				if r.stage=="ride":
					passengers.drawn[traveller.get_instance_id()]=[r,0]
		line.move(.05,eye)
		passengers.follow(p)
		if moved and not passengers.drawn.is_empty():
			var r:Transit.Ride=passengers.claimed[traveller.uid]
			var expected:=line.aligned(bus.position,bus.ahead)*r.at
			verify(Town.v2(expected).distance_to(traveller.xz)<.002,"Rider lagged behind moving bus")
	verify(moved and traveller and passengers.owns(traveller),"Lost passenger on a distant street")
	if traveller:verify(traveller.xz.distance_to(saved)>50.,"Passenger returned to former queue")

func repeat_passes()->void:
	# Return after the next circuit. The bus must not slowly drain the stop,
	# duplicate people in the spatial index or strand anyone on the tarmac.
	var initial:=passengers.boarded
	for n in 4:
		var eye:=place(3392.16 if n%2==0 else 17343.3,14.)
		for i in 417:step(.055,eye)
		var unique:={}
		for residents in p.corners.values():
			for a in residents:
				if a.activity!="wait":continue
				verify(not unique.has(a.uid),"Duplicate passenger in the city")
				unique[a.uid]=true
		for r in passengers.riders:
			verify(r.stage=="ride" and not unique.has(r.actor.uid),"Passenger left a ghost at the stop")
	print("Further boardings on revisited stops ",passengers.boarded-initial)
	verify(passengers.boarded>=initial+3,"Queues drained after one service")

func cross_exit()->void:
	var eye:=place(3392.16,14.)
	var traveller=passengers.riders.front().actor
	var before:=passengers.alighted
	var crossed:=false
	var retreated:=false
	for i in 417:
		step(.05,eye)
		for r in passengers.riders:
			if traveller!=r.actor:continue
			if not crossed and r.stage=="down" and r.elapsed>.624:
				p.road_origin=Town.v2(r.trail[0])
				crossed=true
			if r.retreat:retreated=true
			if crossed:verify(p.road_origin.distance_to(traveller.xz)>.718,"Passenger passed through a visitor at %.3f"%p.road_origin.distance_to(traveller.xz))
	verify(crossed and retreated and passengers.alighted==before,"Blocked exit ignored")
	verify(bus.s-3392.16>15.,"Blocked exit froze the service")
	var slots:={}
	for r in passengers.riders:
		verify(r.stage=="ride" and not slots.has(r.standing),"Overlapping passengers after a blocked exit")
		slots[r.standing]=true
	p.road_origin=eye

func parked_car()->void:
	# Block a waypoint once the passenger has already reached the road.
	# There is room around the car, but not between its doors and the bus.
	var eye:=place(17343.3,14.)
	var traveller=passengers.riders.front().actor
	var before:=passengers.alighted
	var car:=preload("res://game/leisure/drive.gd").new()
	w.outing={"drive":car,"mode":""}
	var around:=false
	var close:=INF
	for i in 409:
		step(.05,eye)
		for r in passengers.riders:
			if traveller!=r.actor or r.stage!="leave":continue
			if not car.parked:
				car.parked=true
				car.parked_at=Town.v2(r.trail[1])
				car.heading=atan2(bus.ahead.x,bus.ahead.y)
			if r.rerouted:around=true
			var d:=car.Access.solid_distance(traveller.xz-car.parked_at,car.Access.forward(car.heading),car.Access.LENGTH,car.Access.WIDTH)
			close=minf(close,sqrt(d))
	verify(car.parked and passengers.alighted>before,"Passenger did not finish the detour")
	verify(close>.369 and around,"Passenger did not walk around the parked car")
	verify(not p.scenes.covers(p.scenes.roads,traveller.xz),"Detour ended in the street")
	print("Parked car clearance %.3f m"%close)
	w.outing=null

func footfalls()->void:
	# Use the actual model shoe lengths from all three wardrobes. Test
	# contact with the nosing, the riser and the floor under both heels.
	var count:int=p.models.variants*p.models.seasons
	var ankles:PackedVector3Array=p.models.motion.ankles
	var complete:=count>0 and ankles.size()==9*count and p.models.motion.soles.size()==25*count
	verify(complete,"Missing contact data for stairs")
	if not complete:return
	var short:=.999
	var long:=.0
	for k in count:
		var shoe:=ankles[k*9+8].z
		verify(is_finite(shoe) and shoe>.0,"Invalid stair contact for wardrobe %d"%k)
		short=minf(short,shoe*.969)
		long=maxf(long,shoe*1.035)
	var before:=passengers.boarded
	var worst:=.0
	var where:=""
	var heading:=Basis(Vector3.UP,1.847)*Basis(Vector3.RIGHT,-.041)
	passengers.frame=Transform3D(heading,Vector3(219.,14.,922.))
	for up in [false,true]:
		for y:float in [-.123,-.04,.0,.093,.162]:
			for shoe:float in [short,.124,.139,long]:
				var r:=Transit.Ride.new()
				r.actor=Transit.Person.new()
				r.actor.size=1.029
				r.stage="up" if up else "down"
				r.shoe=shoe
				r.facing=PI*.5 if up else -PI*.5
				r.edge=Vector3(Transit.APPROACH,y,Transit.FRONT if up else Transit.REAR)
				r.at=r.edge if up else Vector3(-.479,Transit.FLOOR_Y,Transit.REAR)
				var seconds:=.403 if up else .408
				var previous:=Vector3.ZERO
				for j in range(1,250):
					passengers.stairs(bus,r,seconds/50.)
					passengers.pose_world(r)
					var style:={}
					passengers.grip(r,style)
					var i:=floori(r.elapsed/seconds)
					var stance:=i%2
					var anchor:=passengers.footfall(r,i,up)
					var actual:Vector3=r.feet[stance]
					verify(absf(actual.x-anchor.x)<.001 and absf(actual.y-anchor.y)<.001,"Shoe missed the tread")
					verify(absf(r.pitch[stance])<.001,"Sloping foot on a level tread")
					if j%50>1 and j>1:
						verify(actual.distance_to(previous)<.001,"Supporting foot moved during weight transfer")
					previous=actual
					if r.stair<.999:continue
					var turn:=Basis(Vector3.UP,r.actor.look)
					var hold:Vector3=Vector3(r.actor.xz.x,r.actor.y+.006,r.actor.xz.y)+turn*((style.foot_l if stance==0 else style.foot_r)*r.actor.size)
					verify(hold.distance_to(passengers.frame*actual)<.001,"Foot target moved off the bus")
					var swing:Vector3=r.feet[1-stance]
					var far:=swing.x+r.shoe
					var clearance:=y
					for k in 3:
						if far> -1.251+.192*k:clearance=.382+.214*k
					if far> -.7255:clearance=Transit.FLOOR_Y
					var error:=clearance-swing.y
					if error>worst:
						worst=error
						where="up %s step %.3f floor %.3f shoe %.3f at %.3f %.3f"%[up,r.elapsed/seconds,y,r.shoe,far,swing.y]
	print("Largest sole overlap %.3f mm "%(worst*1000.),where)
	verify(worst<.0005,"Swinging shoe penetrates riser")
	passengers.boarded=before

func run()->void:
	terrain()
	community()
	circuit()
	repeat_passes()
	block_doors()
	off_camera()
	cross_exit()
	parked_car()
	footfalls()
	p.release()
	stage.queue_free()
	await process_frame
	print("Passengers ",checks," checks, ",failures," failures. ",sampled," door samples. Largest simulated step %.3f m"%max_step)
	quit(1 if failures>0 else 0)

