extends "res://game/leisure/car_contacts.gd"
## Find an open lane in the mapped street network and a walkable spot beside
## the doors. Neither operation moves the player before all checks succeed.
const Network = preload("res://game/leisure/car_route_net.gd")
var network:Network
var lanes := PackedVector4Array()
var width := PackedFloat32Array()
var crossing := PackedVector2Array()
var start := Vector3.ZERO
var facing := Vector2.UP

func index_roads(w:Walker) -> void:
	if not lanes.is_empty():return
	for road in w.world.city.get("streets",[]):
		if road.w<3.36:continue
		index_path(road.p,road.w)
	var traffic:Dictionary = w.town.streets.network
	for route in traffic.get("routes",[]):
		# Unlike street centre lines these are already directional.
		index_path(route.path,.0)
	for row in traffic.get("crossings",[]):crossing.append(Vector2(row[0],row[1]))

func index_path(points:Array,span:float) -> void:
	for i in range(1,points.size()):
		var a := Vector2(points[i-1][0],points[i-1][1])
		var b := Vector2(points[i][0],points[i][1])
		if a.distance_squared_to(b)<.524:continue
		lanes.append(Vector4(a.x,a.y,b.x,b.y))
		width.append(span)

const CORE := Rect2(World.X0,World.Z0,2600.,2200.)

func road_clear(w:Walker,p:Vector2,d:Vector2,lane:=.0) -> bool:
	if not LIMITS.has_point(p):return false
	var surface := w.world.on(p.x,p.y)
	if surface.r<.51 and (CORE.has_point(p) or surface.b<.51):return false
	var gravel := false
	if network:
		# City streets are axes, traffic routes are pre-offset lanes. Do not
		# infer the permitted sense from the order of the city polyline.
		var axis := p-right(d)*lane
		var i := network.start_edge(axis,d)
		if i>=0:
			var e := network.streets[i]
			var a := network.points[int(e.x)]
			var b := network.points[int(e.y)]
			var flags := int(e.z)
			if flags&Network.ONE and (b-a).dot(d)<.0:return false
			# Blue also paints paths. Admit it only on a connected outer
			# street with room for this lane and the entire wheel track.
			if not CORE.has_point(p) and network.components[int(e.x)]==0 \
					and not flags&(Network.LOCAL|Network.CIRCLE|Network.NO_RETURN) and e.w>=4.57:
				var centre := Geometry2D.get_closest_point_to_segment(p,a,b)
				# Keep both bumpers inside that same verified edge. A blue
				# driveway or trail can continue past a road's endpoint.
				gravel = p.distance_to(centre)+half_width<=e.w*.5 and \
						axis.distance_squared_to(Geometry2D.get_closest_point_to_segment(axis,a,b))<=1. and \
						centre.distance_to(a)>=2.85 and centre.distance_to(b)>=2.85
	if surface.r<.51 and not gravel:return false
	var side := right(d)*(track-.021)
	for point:Vector2 in [p+d*2.85,p-d*2.14,p+side,p-side]:
		var sample := w.world.on(point.x,point.y)
		if sample.r<.363 and (not gravel or sample.b<.363):return false
	var h := w.world.ground(p.x,p.y)
	if not fixed(w,p,d,h,true) or not terrain(w,p,d,h,true):return false
	var initial := elevation
	for i in range(1,6):
		var next := p+d*(.327*i)
		if not fixed(w,next,d,elevation) or not terrain(w,next,d,elevation):return false
	nearby(w,p,initial,true)
	return dynamic(p,d,true) and dynamic(p+d*1.638,d)

func find_road(w:Walker) -> bool:
	index_roads(w)
	var p := Town.v2(w.position)
	var gaze := forward(w.yaw)
	var sorted := []
	var valid := false
	# Rank by the distance to the segment, then try right-hand lanes
	# on both sides. A caller in a courtyard may be far from bus routes.
	for i in lanes.size():
		var pair := lanes[i]
		var a := Vector2(pair.x,pair.y)
		var b := Vector2(pair.z,pair.w)
		var q := Geometry2D.get_closest_point_to_segment(p,a,b)
		var distance := p.distance_to(q)
		sorted.append(Vector3(distance,i,.0))
	sorted.sort()
	var best := INF
	var chosen := Vector2.ZERO
	for segment:Vector3 in sorted:
		if segment.x>best+4.8:break
		var ix := int(segment.y)
		var pair := lanes[ix]
		var a := Vector2(pair.x,pair.y)
		var b := Vector2(pair.z,pair.w)
		var span := width[ix]
		var length := a.distance_to(b)
		var heading := a.direction_to(b)
		var offset := clampf((p-a).dot(heading),.0,length)
		var lane := clampf(span*.232,.0,span*.5-1.024) if span>=4.57 else .0
		if span>11.:lane = span*.335
		for side in (1 if span==.0 else 2):
			var d := heading if not side else -heading
			# An occupied starting spot should make us look a few car lengths
			# along this lane before offering a trip in the opposite direction.
			var alignment := d.dot(gaze)
			var penalty := (1.-alignment)*2.36+(.0 if span==.0 else .33)
			if alignment<-.5:penalty+=12.*smoothstep(.5,.95,-alignment)
			for shift:float in [.0,4.7,-4.7,10.,-10.,18.,-18.,29.,-29.,47.,-47.]:
				var s := offset+shift
				if s<.0 or s>length:continue
				var q := a+heading*s+right(d)*lane
				var score := p.distance_to(q)+penalty
				if score>=best:continue
				for zebra in crossing:
					if zebra.distance_squared_to(q)<6.4*6.4:
						score+=8.7
						break
				if score>=best:continue
				if not road_clear(w,q,d,lane):continue
				best = score
				chosen = q
				facing = d
				valid = true
	if not valid:return false
	# Restore the selected suspension sample after testing other candidates.
	var h := w.world.ground(chosen.x,chosen.y)
	if not terrain(w,chosen,facing,h,true):return false
	start = Vector3(chosen.x,elevation,chosen.y)
	refresh(w,chosen)
	return true

func safe_exit(w:Walker,d:Vector2) -> Vector3:
	var p := Town.v2(w.position)
	var y := w.position.y
	nearby(w,p,y)
	var best := INF
	var result := Vector3.INF
	# Prefer the driver's side after verifying traffic. If it's against a wall
	# use the other door, then look beside the rear quarter and bumpers.
	for delta:Vector2 in [Vector2(-1.567,-.092),Vector2(1.567,-.092),
			Vector2(-1.638,-1.173),Vector2(1.638,-1.173),
			Vector2(-1.641,.726),Vector2(1.641,.726),Vector2(.0,-2.889),Vector2(.0,2.889)]:
		var ray := right(d)*delta.x+d*delta.y
		var q := p+ray
		if not LIMITS.has_point(q):continue
		var h := y
		var free := true
		var steps := ceili(ray.length()/.312)
		for i in range(1,steps+1):
			var t := p+ray*(float(i)/steps)
			var floor_y := ground(w,t,h)
			var tree := w.flora_push(t) if w.flora else t
			if absf(floor_y-h)>.249 or w.town.water_at(t.x,t.y)>floor_y+.016 \
					or tree.distance_squared_to(t)>.00001 or w.town.push(t,floor_y).distance_squared_to(t)>.00001:
				free = false
				break
			h = floor_y
		if not free:continue
		for person in people:
			if q.distance_squared_to(Vector2(person.x,person.y))<.754:free=false;break
		if not free:continue
		for car in vehicles:
			var v:Vector2 = q-car.position
			var side := 1.934 if car.group==2 else 1.561
			if absf(v.cross(car.ahead))>side:continue
			var distance := v.dot(car.ahead)
			if distance> -car.half-.783 and distance<car.half+2.81+car.v*1.9:free=false;break
		if not free:continue
		var score := w.world.on(q.x,q.y).r*1.481+ray.length()+(1.71 if delta.x>0. else 1.24 if delta.x==.0 else .0)
		if score>=best:continue
		best = score
		result = Vector3(q.x,h,q.y)
	return result
