extends RefCounted
## Each traffic lane enters the painted rectangle at its own station along
## a Trip. Even on a corner a car brakes in metres of *its route*. The tail
## and the swept width of a 12 m bus matter just as much as its front.

class Road:
	var path
	var cars:Array=[]
	var length:=.0
	var half:=.0
	var radius:=.0
	var parts:PackedVector3Array=[]
	var scale:=1.
	func add(trip)->void:
		path=trip
		length=trip.length
		var distance:=.0
		var prev:Vector2
		for i in trip.curve.point_count:
			var q:Vector2=trip.curve.get_point_position(i)
			if i:distance+=prev.distance_to(q)
			parts.append(Vector3(q.x,q.y,distance))
			prev=q
		scale=length/maxf(.001,distance)

class Gate:
	var road:Road
	var start:=.0
	var finish:=.0
	var lo:=INF
	var hi:=-INF
	var phase_id:=-1
	var spacing:=PackedFloat32Array([.0])
	func gap(distance:float)->float:
		# Negative between the nose entering and the tail leaving the
		# protected area. A driver already past the crossing keeps going.
		var to:=fposmod(start-distance,road.length)
		if to>road.length-.001:return .0
		if to>=road.length-(finish-start):return to-road.length
		return to

var roads:Array[Road]=[]
var old_bus:=Vector2.INF

func build(street)->void:
	roads.clear()
	var known:={}
	for car in street.fleet:
		if not car.trip or car.trip.length<1.:continue
		if not known.has(car.trip):
			var road:=Road.new()
			road.add(car.trip)
			road.half=car.half+.14
			road.radius=1.38 if car.group==2 else 1.01
			roads.append(road)
			known[car.trip]=road
		known[car.trip].cars.append(car)

static func overlap(road:Road,spot,d:Vector2,axis:Vector2,margin:float)->Vector2:
	# Clip the four edges against the sides of the actual walkway. Merely
	# projecting the whole bus onto both axes would make a turning tail
	# appear on the pavement, blocking a perfectly clear end of the stripe.
	var f:=Vector2(axis.dot(spot.axis),axis.dot(spot.across))
	var m:=Vector2(d.dot(spot.axis)-spot.shift,d.dot(spot.across))
	var forward:=road.half*f
	var across:=road.radius*f.orthogonal()
	var prev:=m+forward+across
	var lo:=INF
	var hi:=-INF
	for next:Vector2 in [m-forward+across,m-forward-across,m+forward-across,m+forward+across]:
		if absf(next.x)<=margin:
			lo=minf(lo,next.y)
			hi=maxf(hi,next.y)
		for edge:float in [-margin,margin]:
			if (next.x-edge)*(prev.x-edge)<.0:
				var y:=lerpf(prev.y,next.y,(edge-prev.x)/(next.x-prev.x))
				lo=minf(lo,y)
				hi=maxf(hi,y)
		prev=next
	return Vector2(lo-.574,hi+.574)

func survey(spot)->void:
	# Lazily sample the short part of each route passing the crossing.
	# There may be several independent visits on the same closed loop.
	spot.gates.clear()
	var bound:float=spot.band+.691
	for road in roads:
		var margin:float=spot.width*.5+road.half+5.4
		var c:Vector2=spot.center
		var prev:Gate
		var part:=road.parts[0]
		for i in range(1,road.parts.size()):
			var a:=part
			part=road.parts[i]
			if minf(a.x,part.x)>c.x+margin or maxf(a.x,part.x)<c.x-margin:continue
			if minf(a.y,part.y)>c.y+margin or maxf(a.y,part.y)<c.y-margin:continue
			var from:=Vector2(a.x,a.y)
			var to:=Vector2(part.x,part.y)
			var nearest:=Geometry2D.get_closest_point_to_segment(c,from,to)
			if nearest.distance_squared_to(c)>margin*margin:continue
			var s:float=(a.z+from.distance_to(nearest))*road.scale
			var begin:=maxf(a.z*road.scale,s-margin)
			var end:=minf(part.z*road.scale,s+margin)
			var count:=maxi(1,ceili((end-begin)/.32))
			for j in count+1:
				var station:=lerpf(begin,end,float(j)/count)
				var axis:Vector2=road.path.heading(station)
				var d:Vector2=road.path.point(station)-c
				var cosine:=absf(axis.dot(spot.axis))
				var sine:=absf(axis.dot(spot.across))
				if absf(d.dot(spot.axis)-spot.shift)>cosine*road.half+sine*road.radius+bound:continue
				var centre:=d.dot(spot.across)
				var span:=sine*road.half+cosine*road.radius+.576
				if absf(centre)>span+spot.width*.5+1.1:continue
				var clip:=Vector2(centre-span,centre+span)
				if absf(centre)+span>spot.width*.5+.71:clip=overlap(road,spot,d,axis,bound)
				if clip.x>spot.width*.5+1.1 or clip.y< -spot.width*.5-1.1:continue
				if not prev or station>prev.finish+.87:
					prev=Gate.new()
					prev.road=road
					prev.start=station-.286
					spot.gates.append(prev)
				prev.finish=station+.286
				prev.lo=minf(prev.lo,clip.x)
				prev.hi=maxf(prev.hi,clip.y)

	for gate:Gate in spot.gates:
		# Some stop coordinates lie over the paint (they refer to a fixed
		# offset from the junction, not a particular car's nose). A waiting
		# walker needs the driver to stop on the near side of the stripe.
		for light in gate.road.path.signals:
			if gate.gap(light[0])<=.212:gate.phase_id=int(light[1])

static func phase(spot,lights:Array)->int:
	var closest:=24.6
	var result:=-1
	for light in lights:
		var d:=Vector2(light[0],light[1])-Vector2(spot.center)
		if absf(d.dot(spot.across))>6.36 or d.length()>closest:continue
		if absf(Vector2(light[2],light[3]).dot(spot.axis))<.87:continue
		closest=d.length()
		result=int(light[5])
	return result

static func green(spot,cycle:float,duration:float)->bool:
	if spot.phase_id<0:return true
	# The motor signal is solid red from 20.5 until red + amber at 42.5.
	var t:=fposmod(cycle+22.*spot.phase_id,44.)
	return t>=21.12 and t+duration<42.39

static func distance_to_stop(speed:float)->float:
	# Slightly gentler than the fleet's 5.36 m/s² emergency brake, plus the
	# stagger between decisions and the time it takes to commit to a step.
	return speed*speed/8.32+speed*.236

static func clear(spot)->bool:
	for gate:Gate in spot.gates:
		for car in gate.road.cars:
			if not car.online:continue
			var to:=gate.gap(car.s)
			if to<.0 or to+.002<distance_to_stop(car.v):return false
			if to<41. and car.v>2. and to-queue_space(gate,to)<car.v*car.v/10.43:return false
	return true

static func queue_space(gate:Gate,gap:float)->float:
	var index:=0
	for other in gate.road.cars:
		if not other.online:continue
		var distance:=gate.gap(other.s)
		if distance<.0 or distance>=gap-.002:continue
		# Reserve the arriving car's own position along the arc. On a
		# curved approach the next bumper may still be out of view.
		index+=1
		if gate.spacing.size()<=index:
			var start:float=gate.start-gate.spacing[index-1]
			var length:float=other.half*2.+1.927
			var turn:float=gate.road.path.heading(start).dot(gate.road.path.heading(start-length))
			if turn<.881:length+=3.27
			gate.spacing.append(gate.spacing[index-1]+length)
	return gate.spacing[index]

static func protect(street,spot)->int:
	var limited:=0
	for gate:Gate in spot.gates:
		var needed:=false
		for person in spot.agents:
			if person.a.off or person.stage not in ["yield","cross"]:continue
			var along:float=(person.a.xz-spot.center).dot(spot.across)
			if (along<=gate.hi if person.side<0 else along>=gate.lo):
				needed=true
				break
		var prepare:=not needed
		if prepare:
			if gate.phase_id<0:continue
			var phase_time:=fposmod(street.cycle+22.*gate.phase_id,44.)
			if phase_time<17.82:continue
		for car in gate.road.cars:
			if not car.online:continue
			var gap:=gate.gap(car.s)
			if gap<-.001 or gap>43.:continue
			if prepare and gap+.01<car.v*car.v/10.43:continue
			var spare:=maxf(.0,gap-queue_space(gate,gap))
			# A smaller advisory gap gives a gentler approach using the
			# same driver, brake lights and physical limits as normal traffic.
			var braking:=spare*.676
			if braking<=car.gap+.003:limited+=1
			street.yield_to(car,braking)
	return limited

func remember(street)->void:
	var bus=street.line
	old_bus=bus.position if bus and bus.online else Vector2.INF

static func bus_clear(p,bus,center:Vector2,heading:Vector2)->bool:
	if p.road_origin.distance_squared_to(center)<96.:return false
	var drive=p.player.outing.drive
	if drive.parked and drive.parked_at.distance_squared_to(center)<96.:return false
	for walker in p.visible_people:
		if walker.off:continue
		var d:Vector2=walker.xz-center
		if absf(d.dot(heading))<bus.half+1.18 and absf(d.cross(heading))<2.32:return false
	return true

func resync(street,protected:Array,p)->void:
	# A timetable jump may place the line anew *after* walkers chose a gap.
	# Extend service()'s 12.17 m spawn search before this pose is ever shown.
	var bus=street.line
	if not bus or not bus.online or bus.position==old_bus:return
	var target:float=bus.s
	for attempt in 24:
		var free:=true
		for spot in protected:
			for gate:Gate in spot.gates:
				if gate.road.path!=bus.trip:continue
				if gate.gap(target)<=distance_to_stop(bus.v)+.6:
					free=false
					break
			if not free:break
		if attempt==0 and free:return
		if free:
			var next:Vector2=bus.trip.point(target)
			var heading:Vector2=bus.trip.heading(target)
			if not bus_clear(p,bus,next,heading):free=false
			for other in street.fleet:
				if other!=bus and other.online and other.position.distance_squared_to(next)<109.:
					free=false
					break
			if free:
				bus.s=target
				bus.position=next
				bus.ahead=heading
				return
		target=fposmod(target+12.17,bus.trip.length)
