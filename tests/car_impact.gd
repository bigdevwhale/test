extends "res://tests/drive.gd"
## --headless --path . --script res://tests/car_impact.gd
## Real road/contact queries and inertial response in a small flat street.
## No town build, renderer, clock, sound or simulated traffic updates needed.

class Effects:
	var ticks := 0
	var resets := 0
	func tick(_car,_dt:float) -> void:ticks+=1
	func reset(_clean:=true) -> void:resets+=1

var effects := Effects.new()
var dt := 1./60.

func place(mps:=18.,yaw:=.0) -> void:
	drive = Drive.new()
	drive.active = true
	drive.heading = yaw
	drive.speed = mps
	drive.road.elevation = .0
	drive.feedback = effects
	w.position = Vector3.ZERO
	w.vel = Vector2.ZERO
	w.outing = {"host":{"people":crowd}}
	ground.ledge = -INF
	town.solid.clear()
	town.lines.clear()
	town.pools.clear()
	town.streets.fleet.clear()
	town.streets.stalls.clear()
	town.streets.stall_grid.clear()
	town.streets.clearances.clear()
	town.streets.shocks.clear()
	town.streets.damage.clear()
	flora.trunks.clear()
	crowd.visible_people.clear()
	crowd.erase("pets")

func first(seconds:=1.68,action:=Vector2.ZERO,snow_amount:=.0) -> Dictionary:
	for i in ceili(seconds/dt):
		var before := effects.ticks
		drive.advance(w,dt,action,false,snow_amount)
		verify(effects.ticks==before+1,"Feedback tick frequency")
		if not drive.hit.is_empty():return drive.hit
	return {}

func solid(kind:String,offset:=.0) -> void:
	match kind:
		"tree":flora.trunks[Vector2i(floori(offset/4.),-3)] = [Vector3(offset,-12.,.235)]
		"lamp":town.rail(Vector2(offset-.08,-12.),Vector2(offset+.08,-12.))
		"wall":block(.0,-12.5,26.,.5)
		"fence":town.rail(Vector2(-26.,-12.),Vector2(26.,-12.))
		"terrain":ground.ledge = -12.
		"water":
			var pool := PackedVector2Array([Vector2(-7.,-12.),Vector2(8.,-12.),Vector2(8.,-28.),Vector2(-7.,-28.)])
			town.pools.append([Rect2(-7.,-28.,15.,16.),pool,.82,.0,.0])
		"parked":
			var tr := Transform3D(Basis(Vector3.UP,.27),Vector3(-.72,.0,-14.13))
			town.streets.stalls.append(tr)
			town.streets.stall_grid[Vector2i(-1,-1)] = [0]
			var points := PackedVector2Array()
			for xz in [Vector2(-.88,-2.13),Vector2(.88,-2.13),Vector2(.88,2.13),Vector2(-.88,2.13)]:
				points.append(Town.v2(tr*Vector3(xz.x,.0,xz.y)))
			town.block(points)

func hard_stop(kind:String,mps:float) -> Vector3:
	place(mps)
	solid(kind)
	var report := first()
	verify(report.get("kind","")==kind,"Material "+kind+" "+str(report))
	if report.is_empty():return Vector3.ZERO
	verify(report.point.is_finite() and report.normal.is_normalized(),"Contact geometry "+kind)
	verify(report.closing>mps*.91 or kind=="parked","Lost entry speed "+kind)
	verify(report.strength>.82,"Soft crash "+kind)
	var rebound := -drive.speed
	var at := w.position.z
	if kind in ["wall","fence","lamp","tree"]:
		verify(rebound>.46 and rebound<2.34,"Rebound "+kind+" "+str(rebound))
		verify(absf(report.spin)<.018,"Spurious centre spin "+kind)
	for i in ceili(1.63/dt):
		drive.advance(w,dt,Vector2.UP,false,.0)
		verify(drive.road.fixed(w,Town.v2(w.position),Access.forward(drive.heading),w.position.y),"Static overlap "+kind)
		if kind!="parked":verify(w.position.z> -11.09,"Tunnelling "+kind)
	if kind!="parked":
		verify(drive.blocked and absf(drive.speed)<.005,"Throttled into "+kind)
		verify(drive.hit.serial<=2,"Repeated impact "+kind+" count "+str(drive.hit.serial))
	print("Impact ",kind," closing %.2f m/s, rebound %.2f m/s, z %.3f, count %d"%[report.closing,rebound,at,drive.hit.serial])
	return Vector3(at,rebound,report.strength)

func corner_hit(turn:float) -> void:
	place(19.2)
	solid("lamp",turn*.731)
	var report := first()
	if report.is_empty():
		verify(false,"Missed narrow post")
		return
	verify(turn*report.at.x>.64 and turn*report.spin<-.31,"No torque on front corner "+str(report))
	for i in 12:drive.advance(w,dt,Vector2.ZERO,false,.0)
	verify(turn*drive.heading<-.034,"Wrong angular response "+str(drive.heading))
	print("Corner ",turn," spin %.2f rad/s, heading %.2f"%[report.spin,drive.heading])

func scrape_wall(turn:float,reverse:bool) -> void:
	var direction := -1. if reverse else 1.
	var initial := -6.2 if reverse else 18.4
	place(initial,-turn*.147*direction)
	block(turn*1.894,.0,.125,89.)
	var report := first()
	if report.is_empty():
		verify(false,"Missed glancing wall")
		return
	var start := w.position.z
	var rub := drive.scrape
	for i in ceili(.85/dt):
		drive.advance(w,dt,Vector2.ZERO,false,.0)
		var d := Access.forward(drive.heading)
		var edge := absf(w.position.x)+Access.LENGTH*absf(d.x)+Access.WIDTH*absf(d.y)
		verify(edge<=1.7695,"Slid through wall "+str(edge))
		rub = maxf(rub,drive.scrape)
	var travel := (start-w.position.z)*direction
	verify(travel>absf(initial)*.54 and report.slide>report.closing*4.,"Sticky wall "+str(travel))
	verify(report.strength<.31 and rub>.22,"Expected a light sliding noise")
	verify(drive.hit.serial<4,"Repeated scrape event")
	print("Scrape ",turn," reverse ",reverse," travel %.2f m, scrape %.2f events %d"%[travel,rub,drive.hit.serial])

func oblique_walls() -> void:
	# Submillimetre rounding along diagonal walls used to turn light
	# grazes into full stops. Sweep the centre and the far edge of town.
	var total := 0
	var stuck := 0
	var missed := 0
	var worst := .0
	for anchor:Vector2 in [Vector2(11.,-12.),Vector2(4423.,4089.)]:
		for i in 47:
			var normal := Vector2.from_angle(i*.1708)
			var side := normal.orthogonal()
			for j in 3:
				var speed := 7.+(i*71+j*451)%229*.1
				var d := normal.rotated([.01,.67,1.432][j])
				var lead := 1.3+fmod(i*.356,5.)
				var length := Access.LENGTH*absf(normal.dot(d))+Access.WIDTH*absf(normal.cross(d))
				var start := anchor-normal*length-d*lead
				place(speed,atan2(-d.x,-d.y))
				w.position = Vector3(start.x,.0,start.y)
				town.rail(anchor-side*120.,anchor+side*120.)
				var frame:float = 1./[10,20,30,60,120][i%5]
				var touch := Vector2.INF
				for k in ceili((lead/speed+1.32)/frame):
					drive.advance(w,frame,Vector2.ZERO,false,float(i%2))
					var pos := Town.v2(w.position)
					var f := Access.forward(drive.heading)
					worst = maxf(worst,(pos-anchor).dot(normal)+Access.LENGTH*absf(f.dot(normal))+Access.WIDTH*absf(f.cross(normal)))
					if not touch.is_finite() and not drive.hit.is_empty():touch=pos
				if not touch.is_finite():missed+=1
				elif j==2 and touch.distance_to(Town.v2(w.position))<speed*.46:stuck+=1
				total+=1
	verify(missed==0 and worst<.001,"Crossed diagonal wall "+str(worst))
	verify(stuck==0,"Stopped on tangent contact "+str(stuck))
	print("Oblique walls ",total," missed ",missed," stuck ",stuck," excess %.3f mm"%(worst*1000.))

func oncoming(group:int,sign_:float) -> void:
	place(15.)
	var car := other(Vector2(.0,-15.6),Vector2.DOWN*sign_,8.5)
	car.index = 48
	car.group = group
	if group==2:car.half=5.943
	var report := first()
	var body := "car" if group!=2 else "bus"
	if report.is_empty():
		verify(false,"Missed traffic "+body)
		return
	verify(report.kind==body and report.other==48,"Incorrect hit "+body)
	verify(not report.door,"Mistook a bumper collision for a side impact")
	verify(is_equal_approx(report.other_velocity.y,sign_*8.5),"Lost other car speed")
	verify(car.wait==.0 and car.brake_hold>.0,"Driver did not react correctly")
	var own_delta:Vector2 = report.delta
	var ai_delta:Vector2 = report.other_delta
	var before:Vector2 = report.other_velocity
	var after := before+ai_delta
	verify((own_delta*report.mass+ai_delta*report.other_mass).length()<.02,"Unequal bumper impulses")
	verify(report.loss>1000. and absf(report.spin)<.005 and absf(report.other_spin)<.005,"Uncentred impact")
	if sign_>.0:
		verify(report.closing>21. and car.v<8.,"Failed to slow oncoming traffic")
		if group==2:
			verify(drive.speed< -2. and after.y>.0,"Bus should win a head-on impact")
		else:
			verify(after.y<.0 and drive.speed>.0 and drive.speed< -after.y,"Lighter oncoming car did not roll backwards")
	else:
		verify(report.closing<7. and drive.speed>7. and car.v>8.5 and drive.speed<car.v,"Failed to push leader")
	drive.guard_traffic(w,dt)
	verify(town.streets.clearances.has(car),"AI brake was not propagated")
	print("Traffic ",body," closing %.2f m/s player %.2f other %.2f"%[report.closing,drive.speed,car.v])

func safety_stop() -> void:
	for actor in ["walker","pet"]:
		place(20.)
		if actor=="walker":
			crowd.visible_people.append({"xz":Vector2(.0,-8.),"y":.0})
		else:
			crowd.pets = {"cats":{1:{"pos":Vector2(.0,-8.),"floor_y":.0,"model":{"cat":true}}},"dogs":{}}
		var report := first(2.,Vector2.UP)
		verify(report.is_empty() and drive.impact==.0 and drive.scrape==.0,"Impact on "+actor)
		verify(drive.blocked and w.position.z> -5.46,"Unsafe stop for "+actor)

func recoil_guard() -> void:
	# A person crossing behind a car as it recoils still has priority.
	# The same applies to a cat well below the driver's sight line.
	for person in [true,false]:
		place(23.)
		solid("wall")
		var report := first()
		if report.is_empty():
			verify(false,"Missing strike before recoil")
			continue
		var point := Town.v2(w.position)+Vector2.DOWN*3.64
		if person:
			crowd.visible_people.append({"xz":point,"y":.0})
		else:
			crowd.pets = {"cats":{1:{"pos":point,"floor_y":.0,"model":{"cat":true}}},"dogs":{}}
		var margin := .457 if person else .343
		var room := INF
		for i in 50:
			drive.advance(w,.04,Vector2.ZERO,false,1.)
			var delta := point-Town.v2(w.position)
			room = minf(room,sqrt(Access.solid_distance(delta,Access.forward(drive.heading),Access.LENGTH,Access.WIDTH))-margin)
		verify(room>.19 and room<.61,"Unsafe recoil near "+("walker" if person else "pet")+" "+str(room))
		verify(drive.hit.serial==report.serial and absf(drive.speed)<.01,"Unwanted second hit near a person or animal")
	# On a protected crossing the player yields before the traffic island.
	place(19.)
	solid("lamp")
	crowd.crosswalks = {"protected":[{"axis":Vector2.UP,"across":Vector2.RIGHT,
		"center":Vector2(.0,-8.),"width":5.5}]}
	var report := first(2.4,Vector2.UP)
	verify(report.is_empty() and drive.yielding and drive.speed<.013 and w.position.z> -3.49,"Crossing was not protected")
	crowd.erase("crosswalks")

func moving_traffic() -> void:
	# Exercise actual staggered street updates, not just the snapshot used
	# for a single impact. No vehicle models or renderer needed.
	var line := town.streets
	line.host = town
	line.world = ground
	line.lights = ShaderMaterial.new()
	line.radii = {0:.32,2:.478}
	for i in Traffic.Vehicles.SLOT_COUNT:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = BoxMesh.new()
		batch.instance_count = 1
		line.batches.append(batch)
	for direction in [Vector2.UP,Vector2.DOWN]:
		for bus in [true,false]:
			place(19.)
			line.decided = 0
			line.accumulator = .11
			var car := other(Vector2(.0,-19.77),direction,7.37)
			car.half = 5.943 if bus else 2.17
			car.group = 2 if bus else 0
			car.trip = Traffic.Trip.new()
			car.trip.curve.add_point(car.position-direction*50.)
			car.trip.curve.add_point(car.position+direction*70.)
			car.trip.length = car.trip.curve.get_baked_length()
			car.s = 50.
			var gap := INF
			var after := -1.
			var entry_speed := .0
			var initial_lead := .0
			var pushed := .0
			var rear:bool = direction==Vector2.UP
			var on_brake := INF
			var resume := .0
			var displaced := .0
			var dip := .0
			var seat := .0
			var radius := 1.273 if bus else .924
			var frames := 0
			for i in 216:
				# After a head-on impact give the driver room to restart.
				# Until we reverse a stopped sedan is still in their way.
				var reverse := not rear and frames>=48 and frames<129
				drive.advance(w,.033,Vector2.DOWN if reverse else Vector2.ZERO,false,.0)
				drive.guard_traffic(w,.033)
				line.move(.033,Town.v2(w.position),true)
				var room := absf(car.position.y-w.position.z)-car.half-Access.LENGTH
				gap = minf(gap,room)
				if not drive.hit.is_empty():
					if after<.0:
						after = car.s
						entry_speed = car.v
						initial_lead = drive.hit.other_velocity.length()
					pushed = maxf(pushed,after-car.s)
					if line.shocks.has(car):
						var pulse = line.shocks[car]
						verify(pulse.fresh,"Street did not use displaced transform")
						var body := line.aligned(car.position,car.ahead)
						var pos := Town.v2(body.origin)
						displaced = maxf(displaced,pos.distance_to(car.position))
						dip = maxf(dip,absf(body.basis.z.y))
						seat = maxf(seat,line.seat_kick(car).length())
						verify(not Access.overlap(pos-Town.v2(w.position),Access.forward(drive.heading),pulse.direction,
							car.half,radius),"Visible body intersects player")
					frames += 1
					if frames<54:on_brake = minf(on_brake,car.v)
					elif frames>66:resume = maxf(resume,car.v)
			verify(gap>.001,"Intersection after dynamic contact "+str(gap))
			verify(after>.0 and drive.hit.serial<3,"Unexpected live traffic response")
			verify(car.wait==.0 and car.doors==.0,"Normal brake opened bus doors")
			verify(drive.contact.braking.is_empty(),"Reaction never ended")
			verify(line.shocks.is_empty() and line.seat_kick(car)==Vector3.ZERO,"Residual suspension movement")
			verify(displaced<.003,"Lateral motion after an axial strike "+str(displaced))
			verify(dip>(.004 if bus else .015) and seat>.016,"No tilt or passive head reaction")
			if rear:
				verify(entry_speed>initial_lead+.25 and on_brake<entry_speed-1.5,"Driver did not brake after being pushed")
				verify(car.s>after+9. and resume>3.,"Driver failed to roll and resume")
			else:
				verify(on_brake<.02 and drive.speed<-.13,"Oncoming driver did not brake")
				verify(resume>1. and car.s>after+.8,"Driver did not restart after we reversed")
				if not bus:verify(pushed>.8,"Oncoming driver lost backwards travel")
			print("Traffic update ",car.group," rear ",rear," clearance %.3f m, player %.2f AI %.2f to %.2f"%[gap,drive.speed,on_brake,resume])
			print("  Shift %.3f m pitch %.2f deg passenger %.1f mm"%[displaced,rad_to_deg(dip),seat*1000.])

func side_and_parking() -> void:
	var line := town.streets
	for scenario in ["left","right","wall","person","parked"]:
		place(19.2)
		var key
		var parked:bool = scenario=="parked"
		var anchor := Transform3D.IDENTITY
		if parked:
			solid("parked")
			key = 0
			anchor = line.stalls[key]
			line.parked = line.batches.duplicate()
			line.stall_level = PackedInt32Array([1])
			line.stall_model = PackedInt32Array([0])
			line.stall_paint = PackedColorArray([Color(.46,.22,.33,33.)])
			line.close_up = PackedInt32Array([0])
			line.parked_eye = Vector3(.0,1.67,-4.)
			line.parked_reach = 1.
		else:
			key = other(Vector2(.914 if scenario=="left" else -.914,-14.),Vector2.RIGHT,.0)
			anchor = line.aligned(key.position,key.ahead)
			if scenario=="wall":block(.0,-15.149,4.,.135)
			if scenario=="person":crowd.visible_people.append({"xz":Vector2(.0,-15.511),"y":.0})
		var hit := first()
		if not parked and not hit.is_empty():verify(hit.door,"Expected broadside contact "+scenario)
		if hit.is_empty() or not line.shocks.has(key):
			verify(false,"Missed "+scenario)
			continue
		var pulse = line.shocks[key]
		var shift := .0
		var angle := .0
		var roll := .0
		var max_step := .0
		var speed_error := .0
		var last := anchor.origin
		var last_heading := anchor.basis.z
		for i in 145:
			drive.advance(w,dt,Vector2.ZERO,false,.0)
			var available:float = pulse.velocity.length()*dt
			pulse.step(dt)
			if parked:
				line.detail(town,line.parked_eye,line.parked_reach)
				verify(pulse.fresh,"No parked body or shadow pose")
			var at:Transform3D = line.park_pose(0) if parked else line.aligned(key.position,key.ahead)
			var pos := Town.v2(at.origin)
			var progress := Town.v2(last).distance_to(pos)
			max_step = maxf(max_step,progress)
			speed_error = maxf(speed_error,progress-available)
			if i==144:
				verify(at.origin.distance_to(last)<.0001 and at.basis.z.distance_to(last_heading)<.0001,"No stable rest pose "+scenario)
				verify(pulse.velocity==Vector2.ZERO and pulse.turn_rate==.0 and pulse.spring==Vector3.ZERO,"Residual impulse "+scenario)
			last = at.origin
			last_heading = at.basis.z
			shift = maxf(shift,pos.distance_to(Town.v2(anchor.origin)))
			angle = maxf(angle,absf(pulse.travel.z))
			roll = maxf(roll,absf(at.basis.x.y))
			verify(not Access.overlap(pos-Town.v2(w.position),Access.forward(drive.heading),pulse.direction,
				pulse.length,pulse.width),"Overlap in "+scenario)
			if scenario=="wall":
				verify(pos.y-pulse.length*absf(pulse.direction.y)-pulse.width*absf(pulse.direction.x)>-15.0141,"Crossed fence")
			if scenario=="person":
				verify(Access.solid_distance(Vector2(.0,-15.511)-pos,pulse.direction,pulse.length,pulse.width)>.456*.456,"Moved onto person")
		verify(speed_error<.00001 and max_step<.18,"Displacement exceeds the physical step "+str(speed_error))
		if parked:
			verify(hit.get("stall",-1)==0 and shift>.8,"No reaction in stall")
			verify(line.stalls[0].origin.distance_to(last)<.001 and anchor.origin.distance_to(last)>.8,"Vehicle sprung back to parking slot")
			line.stall_level.clear()
			line.stall_model.clear()
			line.close_up.clear()
			line.parked.clear()
		elif scenario in ["wall","person"]:
			verify(shift>.015 and shift<.23,"Unsafe shift near "+scenario)
		else:
			verify(shift>1. and angle>.17 and roll>.026,"No lateral shift, turn or lean")
			verify((pulse.travel.z<.0)==(scenario=="left"),"Off-centre strike turned body the wrong way")
		print("Secondary ",scenario," shift %.3f m yaw %.2f deg roll %.2f deg max step %.3f m"%[shift,rad_to_deg(angle),rad_to_deg(roll),max_step])

func leaving_car() -> void:
	# Leaving the driver's seat while the other car is still settling
	# creates two separate obstacles. Neither may be pushed through.
	place(14.2)
	var actor := other(Vector2(.0,-14.),Vector2.RIGHT,.0)
	var report := first()
	var line := town.streets
	if report.is_empty() or not line.shocks.has(actor):
		verify(false,"Missed parked clearance case")
		return
	var pulse = line.shocks[actor]
	drive.parked = true
	drive.active = false
	drive.parked_at = Town.v2(w.position)
	w.position.x += 1.65
	var aim := actor.ahead
	var p := actor.position
	verify(not pulse.can_fit(p+Vector2(.0,.184),aim,p,aim),"Settled through parked player's car")
	w.position = Vector3(-2.694,.0,-14.)
	verify(not pulse.can_fit(p+Vector2(-.106,.0),aim,p,aim),"Settled through driver on foot")
	verify(pulse.can_fit(p+Vector2(.0,-.116),aim,p,aim),"Prevented unobstructed return")
	var neighbour := Traffic.Reaction.new()
	neighbour.stall = 0
	neighbour.position = p+Vector2(.0,-1.906)
	neighbour.direction = aim
	line.shocks[0] = neighbour
	verify(not pulse.can_fit(p+Vector2(.0,-.116),aim,p,aim),"Settled through a second displaced vehicle")

func run() -> void:
	root.add_child(stage)
	w.town = town
	w.world = ground
	w.flora = flora
	town.world = ground
	town.streets = Traffic.new()
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)
	for kind in ["wall","tree","lamp","fence","water","terrain","parked"]:hard_stop(kind,22.)
	for sign_:float in [-1.,1.]:
		corner_hit(sign_)
		scrape_wall(sign_,false)
		scrape_wall(sign_,true)
		oncoming(0,sign_)
		oncoming(2,sign_)
	safety_stop()
	recoil_guard()
	moving_traffic()
	side_and_parking()
	leaving_car()
	oblique_walls()
	var baseline := hard_stop("wall",29.7)
	for hz in [10,20,30,120]:
		dt=1./hz
		var hit := hard_stop("wall",29.7)
		verify(absf(hit.x-baseline.x)<.22 and absf(hit.y-baseline.y)<.8,"Frame-dependent impact")
	print("Impact checks ",checks,", failed ",failures)
	stage.free()
	quit(1 if failures else 0)
