extends RefCounted
## Forecast the slowing needed before a stop line or a tight turn. The
## physical limit, priorities and the red light are still set by Streets.
const Traffic=preload("res://game/streets.gd")
const STEP:=3.2
const LATERAL:=2.56
const BRAKE:=3.2
const DELAY:=.214

static func approach(distance:float)->float:
	# Leave room for the interval between consecutive driver decisions.
	var reserve:=BRAKE*DELAY
	return maxf(.129,sqrt(2.*BRAKE*maxf(.0,distance)+reserve*reserve)-reserve)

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
	for i in 6:
		var at:=i*STEP
		if 2.*BRAKE*maxf(.0,at-2.)>=target*target:break
		var forward:=car.trip.heading(car.s+at+STEP)
		var chord:=direction.distance_squared_to(forward)
		if chord>.0096:
			var radius:=STEP/sqrt(chord)
			var allowance:=2.*BRAKE*maxf(.0,at-2.)
			target=minf(target,sqrt(LATERAL*radius+allowance))
			if i<3 and radius<13.:on_curve=true
		direction=forward
	# At an occupied junction another vehicle can reach the intersection
	# while accelerating from a crawl. Forecast 1.35 s of its movement,
	# including up to 2.71 m/s² of acceleration, and keep the rear clear.
	if car.gap<21.:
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
			if to< -other.half or to>other.v*1.35+.5*2.71*1.35*1.35 or own<to-.6:continue
			target=minf(target,approach(lead-car.half-other.half-(3.67 if other.group==2 else 1.82)))
	if on_curve:
		# Two vehicles rounding a bend can appear to be on different
		# streets. Measure their separation along the shared curve. The
		# added allowance tapers away as the two tangents become parallel.
		for other:Traffic.Driver in fleet:
			if car==other or not other.online or car.trip!=other.trip:continue
			var to:=fposmod(other.s-car.s,car.trip.length)
			if to>23.:continue
			var angle:=clampf(1.-car.ahead.dot(other.ahead),.0,1.)
			var room:=car.half+other.half+1.55+3.1*angle
			target=minf(target,approach(to-room))
	car.target=target

# A timetable jump creates a bus at a new position, possibly just before
# a stop. Give it a starting velocity that can physically fit the approach.
static func enter(car:Traffic.Driver)->void:
	if car.group!=2 or not car.online:return
	for stop in car.trip.stops:
		if stop==car.last_stop:continue
		var distance:=fposmod(float(stop)-car.s,car.trip.length)
		if distance<24.:car.v=minf(car.v,approach(distance))

