extends RefCounted
## Compact local road graph baked by tools/car_route.py. Coordinates are east/south
## in world metres. Journey endpoints split existing edges, never join nearby roads.
const TILE := 64.
const ONE := 1
const LOCAL := 2
const CIRCLE := 4
const NO_RETURN := 8
const WALK_LIMIT := 450.
const WEST := Vector2(-3100.,-1850.)
const GRID := Vector2i(4200,3500)

var points := PackedVector2Array()
var components := PackedInt32Array()
var streets := PackedVector4Array() # first, last, flags, width in metres
var _tiles := {}
var _arcs := {}
var _astar := AStar2D.new()
var _mask := PackedByteArray()
var _walk_cache := {}
var _walking_pin := Vector2.INF
var _detours := 0
var _closures := {} # edge -> chainage of a verified fixed obstacle


func load_map() -> bool:
	if not points.is_empty():return true
	var file := FileAccess.open("res://data/car_route.bin",FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="RTE1":return false
	var count := file.get_32()
	var rows := file.get_32()
	var size := file.get_32()
	if count<2 or count>65534 or rows<1 or file.get_length()!=16+count*10+rows*6+size:return false
	file.seek(16+count*10+rows*6)
	_mask = file.get_buffer(size).decompress((GRID.x*GRID.y)>>2,FileAccess.COMPRESSION_DEFLATE)
	if _mask.size()!=(GRID.x*GRID.y)>>2:return false
	file.seek(16)
	_astar.reserve_space(count+2)
	for i in count:
		var p := Vector2(file.get_float(),file.get_float())
		points.append(p)
		components.append(file.get_16())
		# Prefer a through street over cutting across a residential courtyard.
		_astar.add_point(i,p,1.8)
	for i in rows:
		var a := file.get_16()
		var b := file.get_16()
		var flags := file.get_8()
		var span := .1*file.get_8()
		if a>=count or b>=count or a==b:
			reset()
			return false
		streets.append(Vector4(a,b,flags,span))
		_arcs[Vector2i(a,b)] = i
		if not flags&ONE:_arcs[Vector2i(b,a)] = i
		_astar.connect_points(a,b,not flags&ONE)
		if not flags&LOCAL:
			var cost := 1.15 if span<6. else 1.
			_astar.set_point_weight_scale(a,minf(cost,_astar.get_point_weight_scale(a)))
			_astar.set_point_weight_scale(b,minf(cost,_astar.get_point_weight_scale(b)))
		var lo := Vector2i((points[a].min(points[b])/TILE).floor())
		var hi := Vector2i((points[a].max(points[b])/TILE).floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				_tiles.get_or_add(Vector2i(x,y),[]).append(i)
	return true


func reset() -> void:
	points.clear()
	components.clear()
	streets.clear()
	_tiles.clear()
	_arcs.clear()
	_astar.clear()
	_closures.clear()
	_mask.clear()
	_walk_cache.clear()


func restore_roads() -> void:
	for i:int in _closures:
		var e := streets[i]
		_astar.connect_points(int(e.x),int(e.y),not int(e.z)&ONE)
	_closures.clear()


func close_road(i:int,at:Vector2) -> void:
	if _closures.has(i):return
	var e := streets[i]
	_closures[i] = points[int(e.x)].distance_to(at)
	_astar.disconnect_points(int(e.x),int(e.y),not int(e.z)&ONE)


func _near(at:Vector2,radius:float) -> Dictionary:
	var lo := Vector2i(((at-Vector2.ONE*radius)/TILE).floor())
	var hi := Vector2i(((at+Vector2.ONE*radius)/TILE).floor())
	var seen := {}
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			for i:int in _tiles.get(Vector2i(x,y),[]):seen[i] = true
	return seen


# A driver's gaze must never select the opposite carriageway as evidence
# for a legal start. Compare the candidate lane's own street axis with RTE1,
# ignoring the sign of the heading until a road has been identified.
func start_edge(axis:Vector2,d:Vector2) -> int:
	var best := INF
	var match_id := -1
	for i:int in _near(axis,10.):
		var e := streets[i]
		var a := points[int(e.x)]
		var b := points[int(e.y)]
		var alignment := absf(a.direction_to(b).dot(d))
		if alignment<.9:continue
		var distance := axis.distance_to(Geometry2D.get_closest_point_to_segment(axis,a,b))
		if distance>e.w*.5:continue
		var score := distance+4.*(1.-alignment)
		if score>=best:continue
		best=score
		match_id=i
	return match_id


func closest(at:Vector2,gaze:Vector2) -> Vector4:
	var best := Vector4(INF,-1,0,0)
	for i:int in _near(at,11.):
		var e := streets[i]
		var a := points[int(e.x)]
		var b := points[int(e.y)]
		var q := Geometry2D.get_closest_point_to_segment(at,a,b)
		var offset := at.distance_to(q)
		if offset>e.w*.5+3.:continue
		var dot := a.direction_to(b).dot(gaze)
		var score := offset+2.25*(1.-absf(dot))
		if int(e.z)&ONE and dot<-.25:score+=1.75
		if int(e.z)&NO_RETURN:score+=1.4
		if score<best.x:best = Vector4(score,i,q.x,q.y)
	return best


func destinations(at:Vector2,component:int) -> Array[Vector4]:
	# Consider more than one landing. A wall, pond or a one-way can make the
	# geometrically closest road a worse choice than the next one.
	_detours = 0
	if _walking_pin!=at:
		_walking_pin = at
		_walk_cache.clear()
	var result:Array[Vector4] = []
	var nearest := INF
	for radius:float in [72.,184.,WALK_LIMIT]:
		result.clear()
		for i:int in _near(at,radius):
			var e := streets[i]
			var a := points[int(e.x)]
			var b := points[int(e.y)]
			var q := Geometry2D.get_closest_point_to_segment(at,a,b)
			var d := q.distance_to(at)
			if d>radius:continue
			nearest = minf(nearest,d)
			if components[int(e.x)]!=component or (int(e.z)&(CIRCLE|NO_RETURN)):continue
			result.append(Vector4(d,i,q.x,q.y))
		result.sort()
		if result.size()>=4 and result[0].x+24.<radius:break
	# Tiny private spurs can lie closer to a park than any connected road.
	if component!=0:
		while not result.is_empty() and result.back().x>nearest+52.:result.pop_back()
	return result


func _free(i:int,p:Vector2,q:Vector2) -> bool:
	if not _closures.has(i):return true
	var origin := points[int(streets[i].x)]
	var x := p.distance_to(origin)
	var y := q.distance_to(origin)
	var block:float = _closures[i]
	return block<minf(x,y)-2.3 or block>maxf(x,y)+2.3


func search(start:Vector4,end:Vector4) -> PackedInt64Array:
	var i := int(start.y)
	var j := int(end.y)
	var source := Vector2(start.z,start.w)
	var target := Vector2(end.z,end.w)
	var first := streets[i]
	var last := streets[j]
	var a := int(first.x)
	var b := int(first.y)
	var c := int(last.x)
	var d := int(last.y)
	var origin := points.size()
	var goal := origin+1
	_astar.add_point(origin,source)
	_astar.add_point(goal,target)
	if _free(i,source,points[b]):_astar.connect_points(origin,b,false)
	if (not int(first.z)&ONE or source.distance_squared_to(points[a])<.01) and _free(i,source,points[a]):
		_astar.connect_points(origin,a,false)
	if _free(j,target,points[c]):_astar.connect_points(c,goal,false)
	if (not int(last.z)&ONE or target.distance_squared_to(points[d])<.01) and _free(j,target,points[d]):
		_astar.connect_points(d,goal,false)
	if i==j and _free(i,source,target) and (not int(first.z)&ONE or (target-source).dot(points[b]-points[a])>=0.):
		_astar.connect_points(origin,goal,false)
	var path := _astar.get_id_path(origin,goal)
	_astar.remove_point(origin)
	_astar.remove_point(goal)
	return path


func arc(a:int,b:int) -> int:
	return _arcs[Vector2i(a,b)]


func _cell(p:Vector2i) -> int:
	if p.x<0 or p.y<0 or p.x>=GRID.x or p.y>=GRID.y:return 3
	var k := p.y*GRID.x+p.x
	return (_mask[k>>2]>>((k&3)<<1))&3


func _pedestrian_edge(a:Vector2i,b:Vector2i) -> Vector2i:
	# A marker can sit on a building facade, pier or footbridge. Advance to
	# its edge for this estimate, never through an entire block or lake.
	if _cell(a)==0:return a
	var d := Vector2(a).direction_to(Vector2(b))
	var limit := 6 if _cell(a)&2 else 13
	for n in range(1,limit+1):
		var q := a+Vector2i((d*float(n)).round())
		if _cell(q)==0:return q
	return Vector2i(-1,-1)


func on_foot(park:Vector2,pin:Vector2,found:=false) -> float:
	var a := Vector2i(((park-WEST)*.5).floor())
	var b := Vector2i(((pin-WEST)*.5).floor())
	var size := park.distance_to(pin)
	var start := _pedestrian_edge(a,b)
	var finish := _pedestrian_edge(b,a)
	if start.x<0 or finish.x<0:return INF
	var line := Vector2(finish-start)
	var count := ceili(line.length())
	for k in range(1,count):
		var q := start+Vector2i((line*(float(k)/count)).round())
		if _cell(q)==0:continue
		if _walk_cache.has(a):return maxf(size,_walk_cache[a])
		# Compare the nearest distinct approaches, then keep looking for a
		# direct walk without building a fresh grid for each park-side branch.
		if _detours>=(2 if found else 4):return INF
		_detours+=1
		var via := _detour(start,finish,size,2.*(Vector2(start-a).length()+Vector2(finish-b).length()))
		_walk_cache[a] = via
		return via
	return size


func _detour(start:Vector2i,finish:Vector2i,size:float,lead:float) -> float:
	# Probe a bounded area only for a blocked final walk. This grid has no
	# connection to the A* used by the car. A footpath can never admit a car.
	var grid := AStarGrid2D.new()
	var margin := Vector2i.ONE*clampi(ceili(size*.18),15,40)
	var low := start.min(finish)-margin
	var high := start.max(finish)+margin
	grid.region = Rect2i(low,high-low+Vector2i.ONE)
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(low.y,high.y+1):
		if y<0 or y>=GRID.y:continue
		var row := y*(GRID.x>>2)
		for j in range(maxi(0,low.x>>2),mini(GRID.x>>2,(high.x>>2)+1)):
			var bits := _mask[row+j]
			if bits==0:continue
			for i in 4:
				if not (bits>>(i*2))&3:continue
				var x := (j<<2)+i
				if x>=low.x and x<=high.x:grid.set_point_solid(Vector2i(x,y),true)
	var route := grid.get_id_path(start,finish)
	if route.is_empty():return INF
	var dist := lead
	for k in range(1,route.size()):dist+=2.*Vector2(route[k]-route[k-1]).length()
	return maxf(size,dist)


func exit_angle(edge:int,outgoing:Vector2) -> float:
	# A tangential roundabout exit can be nearly straight or even curve left.
	# Show the choice relative to staying on the circle at this same fork.
	var e := streets[edge]
	var pivot := int(e.y)
	for b:int in _astar.get_point_connections(pivot):
		var next:int = _arcs.get(Vector2i(pivot,b),-1)
		if next>=0 and int(streets[next].z)&CIRCLE:
			return points[pivot].direction_to(points[b]).angle_to(outgoing)
	return points[int(e.x)].direction_to(points[pivot]).angle_to(outgoing)


func short_approach(landing:Vector4,start:Vector4,limit:float) -> bool:
	# The vehicle has already passed this drop-off. Check whether it is on
	# the same uninterrupted stretch of road, even across a short node split.
	# This opposite query is for measuring the walk back only. It never
	# supplies points or directions to the driver's itinerary.
	var at := Vector2(start.z,start.w)
	var q := Vector2(landing.z,landing.w)
	if at.distance_to(q)>limit:return false
	if start.y==landing.y:return _free(int(start.y),q,at)
	var ids := search(landing,start)
	if ids.is_empty():return false
	var length := .0
	for k in range(1,ids.size()-1):
		var next := points[ids[k]]
		length+=q.distance_to(next)
		if length>limit:return false
		q = next
	return length+q.distance_to(at)<=limit


func local_stop(start:Vector4,at:Vector2,pin:Vector2) -> Vector2:
	# A car may already be on a short, isolated one-way. Stopping here is
	# possible even when there is no through route back to its starting node.
	var i := int(start.y)
	var e := streets[i]
	if int(e.z)&CIRCLE:return Vector2.INF
	var p := Vector2(start.z,start.w)
	var q := Geometry2D.get_closest_point_to_segment(pin,points[int(e.x)],points[int(e.y)])
	if q.distance_to(pin)>e.w*.5 or not _free(i,p,q):return Vector2.INF
	# The baked centreline already has clearance. Check the last few steps
	# from a lane to an offset pin against the walking mask as well.
	if at.distance_to(p)>.5 or pin.distance_to(q)>.5:
		var count := maxi(1,ceili(at.distance_to(pin)))
		for k in range(count+1):
			var cell := Vector2i(((at.lerp(pin,float(k)/count)-WEST)*.5).floor())
			if _cell(cell)!=0:return Vector2.INF
	return q

