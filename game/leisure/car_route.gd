extends RefCounted
## A car trip ends on a real road. The final walking estimate is kept separate
## from the vehicle polyline, even for an arbitrary pin in a park or courtyard.
const Network = preload("res://game/leisure/car_route_net.gd")
const Contacts = preload("res://game/leisure/car_contacts.gd")
const ARRIVE := 7.
const VISIT := 14. # Same radius as Tips.visit for a nearby pin already passed.
const EPS := .01 # Projected points use float32 at kilometre-scale coordinates.
const UPDATE := .13

var state := ""  # "", road, park, unavailable
var reason := ""
var distance := .0
var walk := .0
var turn := .0 # signed radians in the X/Z plane, right positive
var before := .0
var path := PackedVector2Array()
var park_at := Vector2.INF

var _net := Network.new()
var _check := Contacts.new() # independent of the suspension and collision cache in Drive
var _title := ""
var _target := Vector2.INF
var _wait := .0
var _retry_at := Vector2.INF
var _line := PackedVector2Array()
var _edges := PackedInt32Array()
var _left := PackedFloat32Array()
var _index := 0
var _last_checked := Vector2.INF
var _last_walk := .0


func setup(_w:Walker) -> void:
	clear()
	_net.load_map()


func clear() -> void:
	_net.restore_roads()
	_check.origin = Vector2.INF
	_title = ""
	_target = Vector2.INF
	_wait = .0
	_reset()


func _reset() -> void:
	state = ""
	reason = ""
	distance = .0
	walk = .0
	turn = .0
	before = .0
	park_at = Vector2.INF
	path.clear()
	_line.clear()
	_left.clear()
	_edges.clear()
	_index = 0
	_last_checked = Vector2.INF
	_retry_at = Vector2.INF


func _unavailable(at:Vector2,message:String) -> void:
	_reset()
	state = "unavailable"
	reason = message
	_retry_at = at


func tick(dt:float,w:Walker,car,title:String,target:Vector2) -> void:
	if not car.active or not target.is_finite() or title.is_empty():
		if not state.is_empty():clear()
		return
	var at := Vector2(w.position.x,w.position.z)
	var changed := _title!=title or _target!=target
	if changed:
		clear()
		_target = target
		_title = title
	else:
		_wait-=dt
		if _wait>0.:return
		if state=="unavailable":
			var threshold := .25 if at.distance_to(_target)<=VISIT+EPS else 25.
			if at.distance_squared_to(_retry_at)<threshold:return
	_wait = UPDATE
	if not Contacts.LIMITS.has_point(target) or not Contacts.LIMITS.has_point(at):
		_unavailable(at,"За пределами города")
		return
	if _net.points.is_empty():
		_unavailable(at,"Нет данных о дорогах")
		return
	if state=="park" and (at.distance_to(park_at)<ARRIVE+6. or at.distance_to(_target)<=VISIT+EPS):
		_park(at)
		return
	var dir := Contacts.forward(car.heading)
	if state!="road" or not _track(w,at,dir):
		_plan(w,at,dir)
	if state!="road":return
	# Static props added after the offline bake can still close a lane.
	# Check the next few car lengths only, never the town's moving traffic.
	if w.town and w.world and _last_checked.distance_squared_to(at)>36.:
		_last_checked = at
		if _obstacle(w):_plan(w,at,dir)


func _park(at:Vector2) -> void:
	state = "park"
	distance = .0
	before = .0
	turn = .0
	path.clear()
	walk = maxf(.0,_last_walk+at.distance_to(_target)-park_at.distance_to(_target))


func _can_stop(w:Walker,p:Vector2,d:Vector2) -> bool:
	if not w.town or not w.world:return true
	var h := w.world.ground(p.x,p.y)
	return _check.fixed(w,p,d,h,true) and _check.terrain(w,p,d,h,true)


func _plan(w:Walker,at:Vector2,dir:Vector2) -> void:
	_reset()
	var start := _net.closest(at,dir)
	if start.y<0:
		_unavailable(at,"Нет дороги рядом")
		return
	var limit := VISIT if (_target-at).dot(dir)<.0 else ARRIVE
	if at.distance_to(_target)<=limit+EPS:
		var local := _net.local_stop(start,at,_target)
		if local.is_finite() and _can_stop(w,at,dir):
			park_at = local
			_last_walk = local.distance_to(_target)
			_park(at)
			return
	var component := _net.components[int(_net.streets[int(start.y)].x)]
	var options := _net.destinations(_target,component)
	var best := INF
	var choice := Vector4.ZERO
	var ids := PackedInt64Array()
	var tries := 0
	for candidate:Vector4 in options:
		if candidate.x>best or tries>=12:break
		var e := _net.streets[int(candidate.y)]
		var a := _net.points[int(e.x)]
		var b := _net.points[int(e.y)]
		var direction := a.direction_to(b)
		var pin := Vector2(candidate.z,candidate.w)
		var q := pin
		if not _can_stop(w,q,direction):
			for shift:float in [4.6,-4.6,9.2,-9.2]:
				var r := pin+direction*shift
				if (r-a).dot(r-b)>.0:continue
				if _can_stop(w,r,direction):
					q = r
					break
			if q==pin:continue
			candidate.z = q.x
			candidate.w = q.y
		var route := _net.search(start,candidate)
		tries+=1
		if route.is_empty():continue
		var metres := _net.on_foot(q,_target,not ids.is_empty())
		if metres>Network.WALK_LIMIT or metres>=best:continue
		best = metres
		choice = candidate
		ids = route
	if ids.is_empty():
		_unavailable(at,"Нет дороги рядом" if options.is_empty() else "Нет сквозного пути")
		return
	walk = best
	_last_walk = best
	park_at = Vector2(choice.z,choice.w)
	_line.append(Vector2(start.z,start.w))
	for n in range(1,ids.size()):
		var end := park_at if n==ids.size()-1 else _net.points[ids[n]]
		if end.distance_squared_to(_line[-1])<.0001:continue
		var edge:int
		if n==1:edge = int(start.y)
		elif n==ids.size()-1:edge = int(choice.y)
		else:edge = _net.arc(ids[n-1],ids[n])
		_edges.append(edge)
		_line.append(end)
	if _edges.is_empty():
		_park(at)
		return
	_left.resize(_line.size())
	_left[-1] = .0
	for n in range(_edges.size()-1,-1,-1):
		_left[n] = _line[n].distance_to(_line[n+1])+_left[n+1]
	state = "road"
	_announce(w,at,dir,_line[0])


func _track(w:Walker,at:Vector2,dir:Vector2) -> bool:
	# Follow the next short stretch of this route, not a second parallel street
	# or a later part of the same loop which happens to pass nearby.
	var best := INF
	var hit := -1
	var projection := Vector2.ZERO
	for n in range(_index,_edges.size()):
		if n!=_index and distance-_left[n]>23.:break
		var a := _line[n]
		var b := _line[n+1]
		if n==0:
			# The first leg starts at a temporary projection inside a road.
			# A car backing up must still be measured along that same road.
			var e := _net.streets[_edges[0]]
			var u := _net.points[int(e.x)]
			var v := _net.points[int(e.y)]
			a = u if (b-a).dot(v-u)>.0 else v
		var q := Geometry2D.get_closest_point_to_segment(at,a,b)
		var offset := at.distance_to(q)
		if offset>_net.streets[_edges[n]].w*.5+2.35:continue
		var score := offset+(1.-a.direction_to(b).dot(dir))*1.6
		if score>=best:continue
		best = score
		hit = n
		projection = q
	if hit<0:return false
	_index = hit
	_announce(w,at,dir,projection)
	return true


func _announce(w:Walker,at:Vector2,dir:Vector2,projection:Vector2) -> void:
	distance = projection.distance_to(_line[_index+1])+_left[_index+1]
	# A destination slightly behind the driver on a one-way can be steps
	# away on foot even when the remaining legal drive makes a full loop.
	var passed := (park_at-projection).dot(dir)<.0
	var limit := VISIT if passed and at.distance_to(_target)<=VISIT+EPS else ARRIVE
	if at.distance_to(park_at)<=limit+2.5:
		var here := Vector4(0,_edges[_index],projection.x,projection.y)
		var end := Vector4(0,_edges[-1],park_at.x,park_at.y)
		if (distance<=ARRIVE+EPS or _net.short_approach(end,here,limit+EPS)) and _can_stop(w,at,dir):
			_park(at)
			return
	before = distance
	turn = .0
	path = _line.slice(_index)
	path[0] = projection
	var current := _line[_index].direction_to(_line[_index+1])
	var delta := dir.angle_to(current)
	if absf(delta)>.91 and projection.distance_to(_line[_index+1])>2.:
		turn = signf(delta)*PI if absf(delta)>2.12 else delta
		before = .0
		return
	for n in range(_index+1,_edges.size()):
		var on_circle := int(_net.streets[_edges[n-1]].z)&Network.CIRCLE
		var next_circle := int(_net.streets[_edges[n]].z)&Network.CIRCLE
		if on_circle and next_circle:continue
		var incoming := _line[n-1].direction_to(_line[n])
		var outgoing := _line[n].direction_to(_line[n+1])
		var angle := incoming.angle_to(outgoing)
		if on_circle:angle = _net.exit_angle(_edges[n-1],outgoing)
		elif absf(angle)<.45:continue
		turn = angle
		before = maxf(.0,distance-_left[n])
		return


func _obstacle(w:Walker) -> bool:
	var start := path[0]
	var offset := 6.
	var total := .0
	for n in range(_index,_edges.size()):
		var end := _line[n+1]
		var span := start.distance_to(end)
		var d := start.direction_to(end)
		var id := _edges[n]
		var lane := Contacts.right(d)*minf(2.4,_net.streets[id].w*.25)
		while offset<=span and total+offset<36.:
			var p := start+d*offset
			if not _can_stop(w,p,d) and not _can_stop(w,p+lane,d) and not _can_stop(w,p-lane,d):
				_net.close_road(id,p)
				return true
			offset+=3.8
		total+=span
		if total>=36.:break
		offset-=span
		start = end
	return false

