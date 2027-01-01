extends "res://tests/drive.gd"
## --headless --script res://tests/drive_escape.gd
## An isolated road with the actual reverse indicators, driver handoffs,
## measured vehicle bodies and low-speed propulsion on a grade.
const Models=preload("res://game/vehicles.gd")
const FAR_POINT:=Vector2(4561.,3988.)
var attempts:=0
var successful:=0
var affected:={}
var shortest:=INF
var minimum_body:=INF
var minimum_buffer:=INF
var closest:=INF
var escaped:=0
var guarded:=0
var min_start:=INF

func arrange(group:=0,p:=Vector2.ZERO,angle:=.0)->void:
	drive=Drive.new()
	drive.dimensions(group)
	drive.active=true
	drive.heading=angle
	drive.road.elevation=.0
	w.position=Vector3(p.x,.0,p.y)
	w.vel=Vector2.ZERO
	w.auto=Vector2.ZERO
	crowd={"level":2,"visible_people":[]}
	w.outing={"host":{"people":crowd}}
	town.streets=Traffic.new()
	town.streets.host=town
	town.streets.world=ground
	town.solid.clear()
	town.lines.clear()
	town.pools.clear()
	ground.ledge=-INF
	ground.asphalt=true
	ground.gravel=false
	ground.incline=Vector2.ZERO
	ground.snowpack.marks.active=false
	flora.trunks.clear()

func pedal_for(seconds:float,action:Vector2,hz:float,snow:=.0)->float:
	var initial:=Town.v2(w.position)
	var desired:=Access.forward(drive.heading)*signf(-action.y)
	for _i in roundi(seconds*hz):drive.advance(w,1./hz,action,false,snow)
	return (Town.v2(w.position)-initial).dot(desired)

func reverse_indication()->void:
	# Use the actual car, automatic control path, instrument gear and tail lights.
	for light:float in [.0,1.]:
		for hz:float in [30.,60.,144.]:
			reset()
			enter()
			drive.speed=-.38
			drive.gear=-1
			w.auto=Vector2.DOWN
			var start:=w.position
			var stable:=true
			var low:=INF
			for i in roundi(hz*1.1):
				var z:=w.position.z
				drive.input(w,1./hz,.0,light)
				low=minf(low,-drive.speed)
				if w.position.z<=z or drive.gear!=-1 or not drive.body.rear.visible:stable=false
			verify(stable and low>=.379 and w.position.z>start.z+1.6,
				"Held S interrupted an existing reverse at %s Hz, light %s"%[hz,light])
			w.auto=Vector2.UP
			for i in roundi(hz*1.21):drive.input(w,1./hz,.0,light)
			verify(drive.speed>.5 and drive.gear>=1 and not drive.body.rear.visible,"Forward after reversing")
			reset()
			enter()
			drive.speed=.75
			drive.gear=1
			w.auto=Vector2.DOWN
			for i in roundi(hz*.31):drive.input(w,1./hz,.0,light)
			verify(drive.speed>=.0 and drive.gear>=0 and not drive.body.rear.visible,"A brake tap selected reverse")
			for i in roundi(hz*.65):drive.input(w,1./hz,.0,light)
			verify(drive.speed<-.5 and drive.gear==-1 and drive.body.rear.visible,"Held brake did not select reverse")
	reset()
	print("Forward/reverse control, day and night, 30, 60 and 144 Hz")

func people_at_doors()->void:
	for hz:float in [30.,60.,144.]:
		for sign_:float in [-1.,1.]:
			for side:float in [-1.,1.]:
				var forward:=Vector2(.0,sign_)
				for kind in ["walker","former","sweep","ahead"]:
					arrange(38 if hz==30. else 0)
					var r:=.432 if kind=="former" else .457
					var lateral:=drive.road.half_width+r+.079
					var point:=forward*.85+Vector2.RIGHT*side*lateral
					if kind=="ahead":point=forward*(drive.road.half_length+r+.12)
					var ex:Node3D
					if kind=="former":
						ex=Node3D.new()
						stage.add_child(ex)
						ex.global_position=Vector3(point.x,.0,point.y)
						drive.road.bystanders[-1]={"model":ex}
					else:crowd.visible_people.append({"xz":point,"y":.0})
					var action:=forward
					if kind=="sweep":action.x=-side*sign_
					var minimum:=INF
					var fast:=.0
					var stopped:=false
					for i in roundi(1.7*hz):
						drive.advance(w,1./hz,action,false,.0)
						stopped=stopped or drive.blocked
						var delta:=point-Town.v2(w.position)
						var d:=Access.forward(drive.heading)
						var gap:=sqrt(Access.solid_distance(delta,d,drive.road.half_length,drive.road.half_width))-r
						minimum=minf(minimum,gap)
						if delta.dot(d)*(-sign_)>.0:fast=maxf(fast,absf(drive.speed))
					var dist:=Town.v2(w.position).dot(forward)
					if ex:ex.free()
					closest=minf(closest,minimum)
					verify(minimum>=-.00002 and drive.hit.is_empty(),"Person touched by body or collision impulse "+kind)
					if kind=="ahead":
						verify(is_zero_approx(dist) and drive.blocked,"Moved towards a person directly ahead")
						guarded+=1
					elif kind!="sweep":
						verify(dist>.75 and minimum>.078 and fast<1.6,"Failed to ease past "+kind+" at a door")
						escaped+=1
					else:
						# A rejected substep can occur before the last frame.
						verify(minimum<.078 and stopped and absf(drive.speed)<.08,
							"Car failed to stop while turning toward the pedestrian")
						guarded+=1

func standstill_contacts()->void:
	for hz:float in [30.,60.,144.]:
		for sign_:float in [-1.,1.]:
			var pedal:=Vector2(.0,sign_)
			for spacing:float in [.0,.003,.012,.014,.047,.049]:
				for turn:float in [.0,.73]:
					var at:=Vector2.ZERO if turn==.0 or spacing==.0 else FAR_POINT
					arrange(0,at,turn)
					var d:=Access.forward(turn)
					var car:=other(at+d*sign_*(drive.road.half_length+2.17+spacing),d,.0)
					# Starting from rest can take many ticks to clear the
					# prediction buffer around two separate bumpers.
					var body:=drive.spec.size
					verify(not Access.overlap(car.position-at,d,d,car.half,car.width,.0,body.x,body.y),
						"Invalid test placement")
					drive.road.nearby(w,at,.0)
					verify(not drive.road.dynamic(at,d,true),"Unsafe placement")
					var moved:=pedal_for(1.5,pedal,hz)
					verify(moved>1.3 and not drive.blocked and drive.hit.is_empty(),
						"Stuck driving away at %.1f mm, %s Hz"%[spacing*1000.,hz])
					escaped+=1
					arrange(0,at,turn)
					car=other(at-d*sign_*(drive.road.half_length+2.17+spacing),d,.0)
					drive.road.nearby(w,at,.0)
					verify(not drive.road.dynamic(at,d,true),"Placement used an escape exception")
					pedal_for(1.2,pedal,hz)
					var gap:=absf((car.position-Town.v2(w.position)).dot(d))-car.half-drive.road.half_length
					verify(gap>-.0002 and absf(drive.speed)<.04,"Pushed through the other bumper")
					guarded+=1

func slopes()->void:
	for group:int in Models.BODY:
		for surface in ["asphalt","grass","dirt"]:
			for sign_:float in [-1.,1.]:
				var rise:=.39 if surface=="asphalt" else .26 if surface=="dirt" else .23
				var at:=Vector2(151.3,217.2)
				arrange(group,at)
				ground.asphalt=surface=="asphalt"
				ground.gravel=surface=="dirt"
				ground.incline=Vector2(.0,rise*sign_)
				w.position.y=ground.ground(at.x,at.y)
				drive.texture=surface
				verify(drive.road.terrain(w,at,Vector2.UP,w.position.y,true),"Grade in test must already be traversable")
				drive.pitch=drive.road.pitch
				var stay:=w.position
				pedal_for(.4,Vector2.ZERO,60.,.0)
				verify(w.position.distance_to(stay)<.0002,"Idle car crept on a slope")
				var m:=pedal_for(2.2,Vector2(.0,sign_),60.,.0)
				min_start=minf(min_start,m)
				verify(m>.45 and not drive.blocked,
					"Idle under full throttle on a traversable grade "+surface+" body "+str(group))
				escaped+=1
				drive.settle()
				drive.pitch=drive.road.pitch
				var winter:=pedal_for(2.2,Vector2(.0,sign_),60.,1.)
				verify(winter>.35 and not drive.blocked,
					"No winter hill start on "+surface+" body "+str(group))
				escaped+=1

func initialize_contact(group:int,other_group:int,p:Vector2,angle:float)->Traffic.Driver:
	arrange(group,p,angle)
	var npc:=other(p,Access.forward(angle),.0)
	var sz:=Models.measure(other_group)
	npc.group=other_group
	npc.width=sz.y
	npc.half=5.943 if other_group==2 else sz.x
	drive.road.nearby(w,p,.0)
	return npc

func probe_side(car:Traffic.Driver)->float:
	return 1.273 if car.group==2 else car.width+.016

func contact_geometry()->void:
	var u:=Vector2.UP
	var sample:=0
	for body:int in Models.BODY:
		for group:int in Models.BODY+[2]:
			var p:=Vector2.ZERO
			var npc:=initialize_contact(body,group,p,.0)
			var road:=drive.road
			var width:=probe_side(npc)
			for side:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var extent:=road.half_width+width if side.x!=.0 else road.half_length+npc.half
				var pair:=" player %d other %d side %s"%[body,group,side]
				npc.position=side*(extent-.003)
				verify(not road.dynamic(p-side*.001,u,false,p,u),"Deep overlap accepted"+pair)
				npc.position=side*(extent+.016)
				verify(road.dynamic(p,u),"Excessive hidden width"+pair)
				for gap:float in [.0,.003,.009,.012]:
					npc.position=side*(extent+gap)
					var description:=pair+" clearance %.0f mm"%(gap*1000.)
					# Only an existing contact can be unwound. A new
					# placement or a turn into the other car stays blocked.
					verify(not road.dynamic(p,u,true),"Accepted close spawn"+description)
					verify(not road.dynamic(p,u),"Missed protective margin"+description)
					verify(road.dynamic(p-side*.001,u,false,p,u),"Blocked separation"+description)
					verify(not road.dynamic(p+side*.001,u,false,p,u),"Permitted closing"+description)
					verify(road.dynamic(p+side.orthogonal()*.001,u,false,p,u),"Blocked tangent slide"+description)
					verify(not road.dynamic(p,u.rotated(.004),false,p,u),"Corner entered nearby body"+description)
					sample+=1
	print("Separating geometry ",sample," body pairs and offsets, failed ",failures)

func leave_parallel(group:int,other_group:int,angle:float,p:Vector2,
		hz:float,sign_:float,side:float,gap:float)->void:
	var car:=initialize_contact(group,other_group,p,angle)
	var d:=Access.forward(angle)
	var n:=Access.right(d)*side
	var width:=probe_side(car)
	var offset:=width+drive.road.half_width
	car.position=p+n*(offset+gap)
	# Measure the real initial gap after rounding world coordinates.
	var actual:float=(car.position-p).dot(n)-offset
	verify(absf(actual-gap)<.00075,"Test placement exceeded one world-coordinate ULP")
	var initial:=p
	var minimum:=INF
	var buffer:=INF
	var moved:=.0
	for _i in roundi(hz*1.52):
		drive.advance(w,1./hz,Vector2(.0,sign_),false,.0)
		var q:=Town.v2(w.position)
		var rel:=car.position-q
		moved=(q-initial).dot(-d*sign_)
		var physical:=absf(rel.dot(n))-car.width-drive.spec.size.y
		minimum=minf(minimum,physical)
		buffer=minf(buffer,absf(rel.dot(n))-offset)
		if moved>1.3:break
	var key:="axis" if is_zero_approx(angle) else "far" if p.length()>3000. else "diagonal"
	attempts+=1
	minimum_body=minf(minimum_body,minimum)
	minimum_buffer=minf(minimum_buffer,buffer)
	shortest=minf(shortest,moved)
	if moved>1.:successful+=1
	else:
		affected[key]=int(affected.get(key,0))+1
		if attempts-successful<9:
			print("Wedged ",key," player ",group," npc ",other_group," angle ",angle,
				" hz ",hz," dir ",sign_," side ",side," gap ",actual," closest ",buffer," distance ",moved)

func parallel_bays()->void:
	for index in Models.BODY.size():
		var own:int=Models.BODY[index]
		var neighbour:int=Models.BODY[(index+3)%Models.BODY.size()]
		for reverse:float in [-1.,1.]:
			for side:float in [-1.,1.]:
				for i in 4:
					var gap:float=[.0,.003,.009,.012][i]
					var hz:float=[30.,60.,144.,60.][i]
					leave_parallel(own,neighbour,.0,Vector2.ZERO,hz,reverse,side,gap)
					leave_parallel(own,neighbour,.73,Vector2(7.5,-11.3),hz,reverse,side,gap)
					leave_parallel(own,neighbour,.73,FAR_POINT,hz,reverse,side,gap)
	# At non-axis headings even a perfectly straight command can lose a
	# fraction of a millimetre when added to a distant float position.
	for i in 12:
		var theta:=i*PI/12.-1.47
		var point:=FAR_POINT if i%2 else Vector2(-2490.,4530.)
		for sign_:float in [-1.,1.]:
			for side:float in [-1.,1.]:
				var own:int=Models.BODY[i%Models.BODY.size()]
				leave_parallel(own,35,theta,point,144.,sign_,side,.0)
				leave_parallel(own,39,theta,point,30.,sign_,side,.006)
	print("Parallel clear ",successful,"/",attempts," blocked ",affected,
		" shortest ",shortest," buffer ",minimum_buffer," physical ",minimum_body)
	verify(attempts==successful and shortest>1.,"Parallel vehicle wedged beside an unobstructed door")
	verify(minimum_body>.04 and minimum_buffer>=-.00076,"Real bodies touched when leaving a parallel bay")

func tight_clearance()->void:
	# Approach a diagonal fence under power, stop on the corner, then
	# drive away. Even the first sub-millimetre must be free.
	var p:=Vector2(-2490.,4530.)
	var axis:=Access.forward(.147)
	for direction:float in [-1.,1.]:
		var tilt:=.018 if direction<.0 else .091
		arrange(0,p,.147+tilt)
		var span:=drive.road.half_width*cos(tilt)+(drive.road.half_length+.306)*sin(tilt)
		var line:=p-Access.right(axis)*direction*span
		town.rail(line-axis*16.,line+axis*16.)
		var pedal:=Vector2(.0,-direction)
		if direction<.0:drive.rev_delay=.4
		drive.gear=int(direction)
		for i in 195:
			drive.advance(w,1./144.,pedal,false,.0)
			if drive.contact.kind=="fence":break
		verify(drive.contact.kind=="fence","Expected a real corner contact with the rail")
		for i in 94:drive.advance(w,1./144.,Vector2.ZERO,true,.0)
		var d:=Access.forward(drive.heading)
		var at:=Town.v2(w.position)
		verify(at.distance_to(p)>.28 and drive.road.fixed(w,at,d,.0),"Crossed the fence or missed the approach")
		verify(pedal_for(1.46,-pedal,144.)>1. and not drive.blocked,"Corner stuck backing off a diagonal rail")
	# A parked vehicle is a fixed polygon. Approach the next float
	# coordinate beside it, with less than 1 mm outside our safety margin.
	arrange(0,FAR_POINT,.73)
	var f:=Access.forward(.73)
	var left:=-Access.right(f)
	var edge:=FAR_POINT+left*(drive.road.half_width+.00015)
	var lot:=town.streets
	lot.models[5]=BoxMesh.new()
	var pose:=lot.aligned(edge+left*lot.stall_footprint(0).x,f)
	var index:=lot.put_stall(-1,pose,0,Color.WHITE)
	verify(index>=0 and drive.road.fixed(w,FAR_POINT,f,.0,true),"Invalid close parking arrangement")
	if index<0:return
	verify(not drive.road.fixed(w,FAR_POINT+left*.002,f,.0) and drive.road.hit_kind=="parked","Missing parked neighbour")
	var moved:=pedal_for(1.46,Vector2.DOWN,60.)
	verify(moved>1. and not drive.blocked and drive.hit.is_empty(),"Stuck leaving a parallel bay beside a parked car")
	verify(lot.stalls[index]==pose and drive.road.fixed(w,Town.v2(w.position),f,.0),"Tangent release shifted or entered the parked car")

func removed_drivers()->void:
	for group:int in Models.BODY:
		var npc:=initialize_contact(group,group,Vector2.ZERO,.0)
		var d:=Vector2.UP
		var point:=d*(drive.road.half_length+npc.half)
		var displaced:=Traffic.Reaction.new()
		displaced.actor=npc
		displaced.stall=-1
		displaced.fresh=true
		displaced.direction=d
		displaced.length=npc.half
		displaced.width=probe_side(npc)
		town.streets.shocks[npc]=displaced
		# A struck NPC can be displaced from its guide point on the lane.
		npc.position=point-d*.09
		displaced.position=point+d*.23
		drive.road.nearby(w,Vector2.ZERO,.0)
		verify(drive.road.dynamic(Vector2.ZERO,d),"A hidden route position still blocks the driver")
		npc.position=point+d*.23
		displaced.position=point-d*.09
		verify(not drive.road.dynamic(Vector2.ZERO,d),"Missed the visible displaced body")
		verify(town.streets.take_driver(npc),"Stationary NPC could not give up the car")
		drive.road.nearby(w,Vector2.ZERO,.0)
		verify(not npc.online and not town.streets.shocks.has(npc) and drive.road.dynamic(Vector2.ZERO,d),
			"Departed driver left a ghost car")

func changed_parking()->void:
	# Query the same place without crossing a cell or invalidating the
	# contact cache by hand. Both the removal and return must be visible.
	var box:=BoxMesh.new()
	for group:int in Models.BODY:
		var point:=Vector2(4541.9,3479.8)
		var d:=Access.forward(.73)
		arrange(group,point,.73)
		var lot:=town.streets
		lot.models[group+5]=box
		var pose:=lot.aligned(point,d)
		var query:=point-d*.84
		var id:=lot.put_stall(-1,pose,group,Color.WHITE)
		var road:=drive.road
		verify(id>=0 and not road.fixed(w,query,d,.0) and road.hit_kind=="parked","Missing parked body")
		if id<0:continue
		verify(lot.take_stall(id) and road.fixed(w,query,d,.0),"A removed car still blocks the bay")
		verify(lot.put_stall(id,pose,group,Color.WHITE)==id,"Lost the parking slot")
		verify(not road.fixed(w,query,d,.0) and road.hit_kind=="parked","Empty cache hid the returned car")

func run()->void:
	assemble_road()
	w.active=false
	reverse_indication()
	people_at_doors()
	standstill_contacts()
	contact_geometry()
	parallel_bays()
	tight_clearance()
	removed_drivers()
	changed_parking()
	slopes()
	print("Drive escape checks ",checks,", failed ",failures,", clear ",escaped,", guarded ",guarded,
		", minimum pedestrian reserve ",closest,", smallest dry grade start ",min_start)
	stage.free()
	quit(1 if failures else 0)
