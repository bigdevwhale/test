extends RefCounted
## Approaches measured from the exported roads, trees and footprints.
## Revalidate all four wheel heights, bumper clearance and occupation in
## the loaded city before selecting a take. The simulation owns every
## frame after the initial position. The oncoming driver is a live one.
const Shape = preload("res://game/leisure/car_contacts.gd")
const Drive = preload("res://game/leisure/drive.gd")
const APPROACHES := {
	"lamp":[
		Vector4(347.6550,327.0839,.7548321,-.6559180),
		Vector4(178.3080,324.0469,.4382032,.8988759),
		Vector4(119.5679,267.8769,.4382032,.8988759),
		Vector4(243.7579,384.0568,.4382032,.8988759),
		Vector4(305.2650,229.1940,.7548321,-.6559180)],
	"tree":[
		Vector4(153.0966,288.7453,-.8389757,.5441689),
		Vector4(311.2581,447.6311,-.5441689,-.8389757),
		Vector4(143.5993,396.9107,.5668681,-.8238086),
		Vector4(546.5984,211.8813,.2084599,-.9780309),
		Vector4(-101.8162,264.4052,.8238086,.5668681)],
	"wall":[
		Vector4(102.4678,318.0823,.6867439,-.7268995),
		Vector4(40.5632,321.6710,.6913609,-.7225096),
		Vector4(-288.2263,451.1912,.6997851,-.7143535),
		Vector4(476.1858,875.0672,-.7349481,-.6781233),
		Vector4(522.3195,699.1308,-.7302896,-.6831377)],
	"slide":[
		Vector4(110.1071,329.6024,-.8581182,-.5134522),
		Vector4(-12.4248,816.2346,-.5873631,-.8093236),
		Vector4(-129.8639,247.0983,.5874715,.8092449),
		Vector4(-39.7951,442.6527,-.8431978,-.5376035),
		Vector4(437.6343,777.7943,.5885012,.8084964)],
	"parked":[
		Vector4(109.7709,256.9277,.6855848,-.7279928),
		Vector4(411.8968,314.8952,-.6021514,.7983819),
		Vector4(385.3746,351.8471,-.5554431,.8315546),
		Vector4(221.7710,684.0133,.7338700,.6792900),
		Vector4(132.9875,602.0358,.7589495,.6511495)]
}
const SPEED := {"lamp":14.1,"tree":15.4,"parked":11.9,"wall":16.8,"slide":13.6,"car":15.7,
	"side":18.8,"rear":22.7}

static func probe(w:Walker,label:String,p:Vector2,d:Vector2,other:=-1,predicted:=Vector2.INF) -> Dictionary:
	var road := Shape.new()
	var y := w.world.ground(p.x,p.y)
	road.nearby(w,p,y,true)
	var start := Vector3.ZERO
	var kind := "wall" if label=="slide" else "car" if label in ["side","rear"] else label
	if predicted.is_finite():
		# Compare the empty approach to the expected future footprint.
		# Never change the actual driver's lane, speed or timetable.
		for i in road.vehicles.size():
			var actor = road.vehicles[i]
			if actor.index!=other:continue
			road.vehicles[i] = {"index":actor.index,"group":actor.group,"half":actor.half,
				"position":predicted,"ahead":actor.ahead,"v":actor.v}
			break
	for i in 106:
		var q := p+d*(.15*i)
		var clear := road.fixed(w,q,d,y,i==0) and road.dynamic(q,d)
		if not clear:
			if i<98 or i>102 or road.crowded or road.hit_kind!=kind:return {}
			if other>=0 and (not road.hit_car or road.hit_car.index!=other):return {}
			return {"position":start,"heading":atan2(-d.x,-d.y),"speed":SPEED[label],
				"kind":kind,"label":label,"other":other}
		if not road.terrain(w,q,d,y,i==0):return {}
		y = road.elevation
		if not i:start=Vector3(p.x,y,p.y)
	return {}

static func find(w:Walker,label:String,variant:=0,live:=true) -> Dictionary:
	if label in ["car","side","rear"]:
		var fleet := w.town.streets.fleet
		for i in fleet.size():
			var actor = fleet[posmod(i+variant,fleet.size())]
			if actor.group==2 or not actor.online or actor.v<3.8:continue
			var clear := 16. if label=="rear" else 8.
			if actor.trip and actor.ahead.dot(actor.trip.heading(actor.s+clear))<.998:continue
			if label!="car" and actor.gap<clear:continue
			if label=="side":
				# At 18.8 m/s with neutral controls the first 15 m take
				# about .83 s. Include acceleration up to cruising speed.
				var lead:float = (actor.v+clampf(actor.target-actor.v,-2.16,1.08))*.83 if live else .0
				var predicted:Vector2 = actor.position+actor.ahead*lead
				for side in [1.,-1.]:
					var d:Vector2 = actor.ahead.orthogonal()*side
					var p:Vector2 = predicted+actor.ahead*.826-d*(15.+.924+Shape.LENGTH+.048)
					var side_shot := probe(w,label,p,d,actor.index,predicted)
					if not side_shot.is_empty():return side_shot
				continue
			var heading:Vector2 = actor.ahead if label=="rear" else -actor.ahead
			var start:Vector2 = actor.position-heading*(15.+actor.half+Shape.LENGTH+.048)
			var encounter := probe(w,label,start,heading,actor.index)
			if not encounter.is_empty():return encounter
		return {}
	var shots:Array = APPROACHES.get(label,[])
	for i in shots.size():
		var line:Vector4 = shots[posmod(i+variant,shots.size())]
		var chosen := probe(w,label,Vector2(line.x,line.y),Vector2(line.z,line.w).normalized())
		if not chosen.is_empty():return chosen
	return {}

static func place(g,shot:Dictionary,view:=Drive.CHASE) -> bool:
	# Re-enter a stationary sedan at the reviewed pose, using the game's
	# normal entry path. No steering, impact or camera frames are scripted.
	if shot.is_empty():return false
	var w:Walker = g.walker
	var car:Drive = g.outing.drive
	var start:Vector3 = shot.position
	w.put(start.x,start.z,shot.heading)
	w.active = false
	w.suspended = false
	w.set_process(false)
	g.people.reset()
	car.make(g.outing,w)
	car.parked = true
	car.parked_at = Town.v2(start)
	car.parked_y = start.y
	car.heading = shot.heading
	car.view_mode = view
	car.travelled = .0
	car.spin = .0
	g.outing.choose("car")
	if not car.active:
		car.clear_park()
		return false
	if car.feedback:car.feedback.reset(true)
	car.speed = shot.speed
	car.gear = 3 if car.speed>=12.4 else 2
	car.rpm = car.speed*Drive.REVS[car.gear]
	car.reset_camera(w)
	w.flora.follow(w.cam.global_position)
	g.town.light_near(w.cam.global_position,g.sky.night)
	return true

static func check(g) -> int:
	# Synchronous probe. Restore the observer, tyre state and AI velocities
	# before returning to a live suite. No repositioning the moving fleet.
	var w:Walker = g.walker
	var anchor := w.position
	var eyes := w.eye
	var vel := w.vel
	var marks:bool = w.world.snowpack.marks.active
	w.world.snowpack.marks.active = false
	var drivers := {}
	var street = w.town.streets
	var parked_before:Array = street.stalls.duplicate()
	var moved_before:Dictionary = street.returned_stalls.duplicate()
	var damage:Dictionary = street.damage
	street.damage = {}
	var shocks:Dictionary = street.shocks
	street.shocks = {}
	for actor in w.town.streets.fleet:
		drivers[actor] = [actor.v,actor.gap,actor.acceleration,actor.brake_hold]
	var problems := 0
	for label:String in ["lamp","tree","parked","wall","slide","car","side","rear"]:
		street.shocks.clear()
		street.damage.clear()
		var shot := find(w,label,0,false)
		if shot.is_empty():
			push_error("No clear approach to "+label)
			problems += 1
			continue
		var car := Drive.new()
		car.active = true
		car.speed = shot.speed
		car.heading = shot.heading
		w.position = shot.position
		car.road.elevation = w.position.y
		var ok := true
		var touch := -1
		var hit := {}
		var shift := .0
		var tilt := .0
		for i in 70:
			car.advance(w,1./30.,Vector2.ZERO,false,.0)
			var d := Shape.forward(car.heading)
			if not car.road.fixed(w,Town.v2(w.position),d,w.position.y):
				ok = false
				break
			if car.hit.is_empty():continue
			if touch<0:
				touch = i
				hit = car.hit
				ok = hit.kind==shot.kind and hit.other==shot.other and hit.point.is_finite()
				if label=="slide":ok = ok and hit.slide>hit.closing*3. and car.speed>8.
				elif label in ["car","side","rear","parked"]:
					var balance:Vector2 = hit.delta*hit.mass+hit.other_delta*hit.other_mass
					var outgoing:Vector2 = hit.other_velocity+hit.other_delta
					ok = ok and hit.strength>.64 and hit.loss>1500. and balance.length()<.05
					ok = ok and hit.other_delta.dot(d)>1. and car.speed<shot.speed-3.
					if label=="car":
						ok = ok and hit.other_velocity.dot(d)<-3.7 and outgoing.dot(d)>car.speed
					if label=="rear":
						ok = ok and outgoing.dot(d)>car.speed and car.speed>hit.other_velocity.dot(d)
					if label=="side":
						ok = ok and hit.door and absf(hit.other_spin)>.35
				else:ok = ok and hit.strength>.64 and car.speed<-.31
				if label=="lamp":ok = ok and absf(hit.spin)>.4
			for body in street.shocks.values():
				body.step(1./30.)
				var base:Transform3D = street.stalls[body.stall] if body.stall>=0 else street.aligned(body.actor.position,body.actor.ahead)
				if body.stall>=0:body.pose(base)
				shift=maxf(shift,Vector2(body.travel.x,body.travel.y).length())
				tilt=maxf(tilt,body.spring.length())
				if Shape.overlap(body.position-Town.v2(w.position),d,body.direction,body.length,body.width):
					ok=false
			if i>=touch+12:break
		if label in ["car","side","rear","parked"]:ok = ok and tilt>.007
		if label in ["car","side","parked"]:ok = ok and shift>.25
		if label=="parked" and hit.get("stall",-1)>=0:
			var id:int=hit.stall
			ok = ok and street.stalls[id].origin.distance_to(parked_before[id].origin)>.25
			street.relocate(id,parked_before[id])
			street.returned_stalls = moved_before.duplicate()
		print("City contact ",label," from ",shot.position," yaw ",shot.heading," at frame ",touch,
			" speed ",car.speed," closing ",hit.get("closing",.0)," spin ",hit.get("spin",.0),
			" shift ",shift," tilt ",tilt," ok ",ok and touch>=0)
		if not ok or touch<0:
			push_error("Impact failed for "+label+" "+str(hit))
			problems+=1
		for actor in drivers:
			actor.v = drivers[actor][0]
			actor.gap = drivers[actor][1]
			actor.acceleration = drivers[actor][2]
			actor.brake_hold = drivers[actor][3]
	w.position = anchor
	street.shocks = shocks
	street.damage = damage
	w.eye = eyes
	w.vel = vel
	w.world.snowpack.marks.active = marks
	print("City contact failures ",problems)
	return problems
