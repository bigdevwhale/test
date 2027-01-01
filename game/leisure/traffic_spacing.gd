extends RefCounted
## Forecast the slowing needed before a stop line or a tight turn. The
## physical limit, priorities and the red light are still set by Streets.
const Traffic=preload("res://game/streets.gd")
const STEP:=3.2
const LATERAL:=2.56
const BRAKE:=Traffic.Driver.BRAKE
const DELAY:=.214

static func approach(distance:float)->float:
	# Leave room for the interval between consecutive driver decisions.
	return maxf(.129,Traffic.Driver.approach(distance,DELAY))

static func anticipate(car:Traffic.Driver,fleet:Array,cycle:=.0)->void:
	if not car.online or not car.trip:return
	var target:=car.target
	# Never accelerate back towards a stale amber as red approaches.
	for light in car.trip.signals:
		var to:=fposmod(float(light[0])-car.s,car.trip.length)
		if to>22.:continue
		if fposmod(cycle+22.*float(light[1]),44.)>=18.:target=minf(target,approach(to))
	if car.gap<23.:target=minf(target,approach(car.gap))
	# Compare consecutive headings. A single tangent through a right-angle
	# bend can point at the preceding car only on the last few frames.
	var direction:=car.ahead
	var on_curve:=direction.dot(car.trip.heading(car.s-2.85))<.988
	var turning_left:=false
	for i in 6:
		var at:=i*STEP
		if 2.*BRAKE*maxf(.0,at-2.)>=target*target:break
		var forward:=car.trip.heading(car.s+at+STEP)
		var chord:=direction.distance_squared_to(forward)
		# At 11 m/s even a 47 m radius reaches the lateral limit.
		if chord>.0045:
			var radius:=STEP/sqrt(chord)
			# A short apex may fall inside a single wheelbase. Inspect
			# each half on tight turns and at speed, and bound yaw too.
			if (chord>.065 or target>8.5) and i<4:
				var middle:=car.trip.heading(car.s+at+STEP*.5)
				var arc:=maxf(direction.distance_to(middle),middle.distance_to(forward))
				radius=minf(radius,STEP*.5/maxf(.001,arc))
			var allowance:=2.*BRAKE*maxf(.0,at-2.)
			var yaw_limit:=radius*(.68 if car.group==2 else 1.02)
			target=minf(target,sqrt(minf(LATERAL*radius,yaw_limit*yaw_limit)+allowance))
			if i<3 and radius<13.:
				on_curve=true
				if direction.cross(forward)<-.11:turning_left=true
		direction=forward
	# At junctions allow for a crossing vehicle accelerating from a crawl
	# at up to 2.71 m/s², and give the rear of a bus time to clear.
	if car.gap<21. or on_curve:
		for other:Traffic.Driver in fleet:
			if car==other or not other.online or car.trip==other.trip:continue
			var rel:=other.position-car.position
			if rel.length_squared()>829.:continue
			var lead:=rel.dot(car.ahead)
			if lead<.0 or lead>22.:continue
			var yaw:=car.ahead.dot(other.ahead)
			if absf(yaw)>.731:continue
			var perp:=car.ahead.cross(other.ahead)
			var to:=rel.cross(car.ahead)/perp
			var own:=rel.cross(other.ahead)/perp
			var horizon:=1.68 if on_curve else 1.35
			# A car leaving a stop line will reach the shared lane
			# in roughly two seconds, even if it is barely moving now.
			if other.v<1.6 and other.target>other.v+.2:horizon=2.2
			var reach:=other.v*horizon+.5*2.71*horizon*horizon+maxf(.0,other.half-2.17)
			if to< -other.half or to>reach or own<to-.6:continue
			var room:=lead-car.half-other.half-(3.85 if other.group==2 else 2.)
			if car.gap>=21.:
				# The tighter crossing cannot yet be seen along our
				# tangent. Approach cautiously until its priority is known.
				target=minf(target,maxf(1.45,approach(room-1.23)))
			else:target=minf(target,approach(room))
	if on_curve:
		# Two vehicles rounding a bend can appear to be on different
		# streets. Measure their separation along the shared curve. The
		# added allowance tapers away as the two tangents become parallel.
		for other:Traffic.Driver in fleet:
			if car==other or not other.online:continue
			if turning_left and other.v>.36 and car.ahead.dot(other.ahead)<-.45:
				target=minf(target,oncoming(car,other))
			if car.trip!=other.trip:continue
			var to:=fposmod(other.s-car.s,car.trip.length)
			if to>23.:continue
			var angle:=clampf(1.-car.ahead.dot(other.ahead),.0,1.)
			var room:=car.half+other.half+1.55+3.1*angle
			target=minf(target,approach(to-room))
	car.target=target

# A left-turning driver's tangent still points along the original street.
# Locate where the approaching vehicle's lane actually crosses our turn.
# Reserve enough time for its rear to leave, even when both just got green.
static func oncoming(car:Traffic.Driver,other:Traffic.Driver)->float:
	var separation:=other.position-car.position
	if separation.length_squared()>1600. or separation.dot(car.ahead)<.0:return INF
	# Once committed, clear the lane instead of opening a new conflict
	# by stopping broadside to a vehicle still approaching the turn.
	var width:=2.04 if other.group==2 or car.group==2 else 1.76
	if absf(separation.cross(other.ahead))<width+car.half*absf(car.ahead.cross(other.ahead)):return INF
	var exit:=other.ahead.cross(other.trip.heading(other.s+8.))
	if exit<-.18:return INF
	var reach:=width+(2.33 if exit>.21 else .51)
	for step in range(1,10):
		var distance:=1.36*step
		var point:=car.trip.point(car.s+distance)
		var lead:=(point-other.position).dot(other.ahead)
		if lead< -other.half:continue
		var time:=minf(3.48,1.22+(distance+car.half+2.17)/maxf(3.6,car.v))
		var travel:=minf(other.cruise*time,other.v*time+.5*2.71*time*time)
		if lead>travel+other.half:continue
		var position:=other.trip.point(other.s+maxf(.0,lead))
		if position.distance_squared_to(point)>reach*reach:continue
		return Traffic.Driver.approach(distance-car.half-1.1,DELAY)
	return INF

# A timetable jump creates a bus at a new position, possibly just before
# a stop. Give it a starting velocity that can physically fit the approach.
static func enter(car:Traffic.Driver)->void:
	if car.group!=2 or not car.online:return
	for stop in car.trip.stops:
		if stop==car.last_stop:continue
		var distance:=fposmod(float(stop)-car.s,car.trip.length)
		if distance<24.:car.v=minf(car.v,approach(distance))
