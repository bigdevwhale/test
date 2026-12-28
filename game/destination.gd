extends RefCounted
## Resolve a map click before showing the pin. Use the same height field, decks
## and obstacle tests as walking so the preview and actual arrival coincide.
const MIN_POINT := Vector2(-3070.0, -1820.0)
const MAX_POINT := Vector2(5270.0, 5120.0)
const DEFAULT := Vector2(291.96, 299.04)

static func seasonal(t:Town,entry:Dictionary) -> Dictionary:
	if entry.title!="Парк Юбилейный" or not t.festive or not t.festive.active:
		return entry
	var result:=entry.duplicate()
	result.point=Vector2(579.04,1099.4)
	result.yaw=deg_to_rad(157.3)
	result.pitch=deg_to_rad(26.)
	return result

static func dry(t: Town, p: Vector2) -> bool:
	var water := t.water_at(p.x, p.y)
	return water < -900 or t.world.ground(p.x, p.y) + t.lift(p.x, p.y) > water + 0.02

static func clear_point(walker: Walker, pos: Vector2) -> Vector2:
	var t := walker.town
	var p := pos.clamp(MIN_POINT, MAX_POINT)
	for i in 5:
		var pushed := t.push(walker.flora_push(p)).clamp(MIN_POINT, MAX_POINT)
		if pushed.distance_squared_to(p) < 0.00001: break
		p = pushed
	if not dry(t, p): return Vector2.INF
	if t.push(walker.flora_push(p)).distance_to(p) > 0.01: return Vector2.INF
	var cell := Vector2i((p / 20.0).floor())
	for polygon in t.solid.get(cell, []):
		if Geometry2D.is_point_in_polygon(p, polygon): return Vector2.INF
	for segment in t.lines.get(cell, []):
		if segment[3]!=INF:continue # lower-level pillar
		if Geometry2D.get_closest_point_to_segment(p, segment[0], segment[1]).distance_to(p) < 0.32:
			return Vector2.INF
	var terrain := t.world
	var slope := Vector2(terrain.ground(p.x + 0.7, p.y) - terrain.ground(p.x - 0.7, p.y),
		terrain.ground(p.x, p.y + 0.7) - terrain.ground(p.x, p.y - 0.7))
	if slope.length() > 1.18 and t.lift(p.x, p.y) <= 0.02: return Vector2.INF
	# Drivers keep their position even outside the camera's active tiles.
	# Rendering slots can be reassigned to a different car every frame.
	if t.lift(p.x,p.y)>3.6:return p
	for car in t.streets.fleet:
		var delta:Vector2 = p-car.position
		if delta.length_squared()>22.: continue
		var width:=1.52 if car.group==2 else 1.31
		if absf(delta.dot(car.ahead))<car.half+.43 and absf(delta.cross(car.ahead))<width:
			return Vector2.INF
	return p

static func resolve(walker: Walker, requested: Vector2) -> Vector2:
	if not requested.is_finite(): return DEFAULT
	var p := requested.clamp(MIN_POINT, MAX_POINT)
	var t := walker.town
	var direct := clear_point(walker, p)
	if direct.is_finite(): return direct
	var seeds := [p]
	# Compare the nearest dry bank with the walkable piers. Check both sides
	# of the edge as some of the outlines are concave.
	if not dry(t, p):
		for water in t.pools:
			if not water[0].has_point(p) or not Geometry2D.is_point_in_polygon(p, water[1]): continue
			var outline: PackedVector2Array = water[1]
			var edges := []
			for j in outline.size():
				var q := Geometry2D.get_closest_point_to_segment(p, outline[j], outline[(j + 1) % outline.size()])
				edges.append(q)
			edges.sort_custom(func(a: Vector2, b: Vector2) -> bool: return p.distance_squared_to(a) < p.distance_squared_to(b))
			for j in mini(5, edges.size()):
				var q: Vector2 = edges[j]
				seeds.append(q + p.direction_to(q) * 1.2)
		for deck in t.decks:
			var local: Vector3 = deck[0] * Vector3(p.x, deck[3], p.y)
			var dx := maxf(deck[1] - 0.55, 0)
			var dz := maxf(deck[2] - 0.55, 0)
			var edge: Vector3 = deck[0].affine_inverse() * Vector3(clampf(local.x, -dx, dx), 0, clampf(local.z, -dz, dz))
			if t.water_at(edge.x, edge.z) > -900: seeds.append(Town.v2(edge))
	var best := Vector2.INF
	var dist := INF
	for seed: Vector2 in seeds:
		if seed.distance_to(p) > dist + 2.0: continue
		for radius in [0.0, 0.7, 1.5, 2.5, 4.0, 6.0, 10.0, 16.0, 24.0, 38.0]:
			var found := false
			var count := 1 if radius == 0 else 14
			for i in count:
				var pos := clear_point(walker, seed + Vector2.from_angle(i * TAU / count) * float(radius))
				if pos.is_finite():
					found = true
					if pos.distance_to(p) < dist:
						best = pos
						dist = p.distance_to(pos)
			if found: break
	return best
