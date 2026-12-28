extends RefCounted
## Footprint and clearance tests in city metres. The car is represented by
## the centre between its axles, a forward unit vector and two half extents.
const LENGTH := 2.218
const WIDTH := .916
const AXLE := 1.323
const TRACK := .774
const LIMITS := Rect2(-3069.9,-1819.9,8339.8,6939.8)
const CACHE := 14.
var origin := Vector2.INF
var edges := PackedVector4Array()
var rails := []
var lamps := PackedVector2Array()
var trunks := PackedVector3Array()
var vehicles := []
var people := PackedVector3Array()
var crossings:Array=[]
var enclosed := false
var elevation := .0
var pitch := .0
var camber := .0
var crowded := false
# Detail for the most recent *failed* query. No allocations on clear roads.
var hit_kind := ""
var hit_a := Vector2.ZERO
var hit_b := Vector2.ZERO
var hit_car
var hit_stall := -1
var displaced := []

static func forward(yaw:float) -> Vector2:
	return Vector2(-sin(yaw),-cos(yaw))

static func right(d:Vector2) -> Vector2:
	return Vector2(-d.y,d.x)

static func ground(w:Walker,p:Vector2,ref_y:float) -> float:
	return w.world.ground(p.x,p.y)+w.town.lift(p.x,p.y,ref_y)

static func solid_distance(v:Vector2,d:Vector2,length:float,width:float) -> float:
	var a := maxf(.0,absf(v.dot(d))-length)
	var b := maxf(.0,absf(v.cross(d))-width)
	return a*a+b*b

static func intersects_segment(a:Vector2,b:Vector2,d:Vector2) -> bool:
	# Separating axes of the two box sides and the segment's normal.
	var m := (a+b)*.5
	var e := (b-a)*.5
	var x := absf(e.dot(d))
	var y := absf(e.cross(d))
	if absf(m.dot(d))>LENGTH+x or absf(m.cross(d))>WIDTH+y:return false
	return absf(m.cross(e))<=LENGTH*y+WIDTH*x

static func overlap(v:Vector2,d:Vector2,other:Vector2,length:float,width:float,margin:=.0) -> bool:
	var a := absf(d.dot(other))
	var b := absf(d.cross(other))
	return absf(v.dot(d))<LENGTH+margin+length*a+width*b and absf(v.cross(d))<WIDTH+margin+length*b+width*a \
		and absf(v.dot(other))<length+margin+LENGTH*a+WIDTH*b and absf(v.cross(other))<width+margin+LENGTH*b+WIDTH*a

func refresh(w:Walker,p:Vector2) -> void:
	# Reuse a small group of nearby edges across all substeps and camera
	# rays. Parked cars are polygons in Town.solid, like houses and kiosks.
	if origin.distance_squared_to(p)<10.24:return
	origin = p
	enclosed = false
	edges.clear()
	rails.clear()
	lamps.clear()
	trunks.clear()
	var known := {}
	var lo := Vector2i(((p-Vector2.ONE*CACHE)/20.).floor())
	var hi := Vector2i(((p+Vector2.ONE*CACHE)/20.).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var cell := Vector2i(x,z)
			for poly:PackedVector2Array in w.town.solid.get(cell,[]):
				if known.has(poly):continue
				known[poly] = true
				var close := false
				for i in poly.size():
					var a := poly[i-1]
					var b := poly[i]
					if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))>CACHE*CACHE:continue
					close = true
					edges.append(Vector4(a.x,a.y,b.x,b.y))
				if not close and Geometry2D.is_point_in_polygon(p,poly):enclosed = true
			for line in w.town.lines.get(cell,[]):
				if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1]))>CACHE*CACHE:continue
				if rails.has(line):continue
				rails.append(line)
				# Town.lamps uses a 16 cm east-west footprint centred on the
				# actual post. The luminaire may overhang the road by 1.65 m.
				var segment:Vector2 = line[1]-line[0]
				if absf(segment.y)<.0002 and absf(absf(segment.x)-.16)<.001 and line[2]==-INF and line[3]==INF:
					lamps.append((line[0]+line[1])*.5)
	if not w.flora:return
	lo = Vector2i(((p-Vector2.ONE*CACHE)/4.).floor())
	hi = Vector2i(((p+Vector2.ONE*CACHE)/4.).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for t:Vector3 in w.flora.trunks.get(Vector2i(x,z),[]):
				if Vector2(t.x,t.y).distance_squared_to(p)<CACHE*CACHE:trunks.append(t)

func parked_index(w:Walker,a:Vector2,b:Vector2) -> int:
	# Stalls are also in the static wall list. Match an actual side against
	# the nearby stall transform, not just against a typical car length.
	var street = w.town.streets
	var mid := (a+b)*.5
	var cell := Vector2i((mid/street.GRID).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			for index:int in street.stall_grid.get(cell+Vector2i(i,j),[]):
				var tr:Transform3D = street.stalls[index]
				if mid.distance_squared_to(Town.v2(tr.origin))>5.1:continue
				var x := Town.v2(tr.basis.x)*.88
				var z := Town.v2(tr.basis.z)*2.13
				var q := mid-Town.v2(tr.origin)
				var h := (a-b)*.5
				if minf((q-x).length_squared(),(q+x).length_squared())<.00001 and minf((h-z).length_squared(),(h+z).length_squared())<.00001:return index
				if minf((q-z).length_squared(),(q+z).length_squared())<.00001 and minf((h-x).length_squared(),(h+x).length_squared())<.00001:return index
	return -1

func barrier(kind:String,a:Vector2,b:Vector2) -> bool:
	hit_kind = kind
	hit_a = a
	hit_b = b
	return false

func fixed(w:Walker,p:Vector2,d:Vector2,y:float,placing:=false) -> bool:
	refresh(w,p)
	hit_kind = "terrain"
	if enclosed:return false
	var extent := d.abs()*LENGTH+right(d).abs()*WIDTH
	if not LIMITS.has_point(p-extent) or not LIMITS.has_point(p+extent):return false
	if placing:
		var cell := Vector2i((p/20.).floor())
		for poly:PackedVector2Array in w.town.solid.get(cell,[]):
			if Geometry2D.is_point_in_polygon(p,poly):return false
	for edge in edges:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		if intersects_segment(a-p,b-p,d):
			hit_stall = parked_index(w,a,b)
			return barrier("parked" if hit_stall>=0 else "wall",a,b)
	for body in displaced:
		if body.stall<0:continue
		if overlap(body.position-p,d,body.direction,body.length,body.width):
			hit_stall = body.stall
			var edge:Vector2 = body.direction*body.length
			var side:Vector2 = right(body.direction)*body.width
			var near:Vector2 = p-body.position
			if absf(near.dot(body.direction))>body.length and absf(near.dot(body.direction))>absf(near.dot(right(body.direction))):
				var centre:Vector2 = body.position+edge*signf(near.dot(body.direction))
				return barrier("parked",centre-side,centre+side)
			var middle:Vector2 = body.position+side*signf(near.dot(right(body.direction)))
			return barrier("parked",middle-edge,middle+edge)
	for pole in lamps:
		if solid_distance(pole-p,d,LENGTH,WIDTH)<.119*.119:return barrier("lamp",pole,pole)
	for line in rails:
		if y+.85<line[2] or y>line[3]:continue
		if intersects_segment(line[0]-p,line[1]-p,d):return barrier("fence",line[0],line[1])
	for t in trunks:
		var radius := t.z+.042
		var tree := Vector2(t.x,t.y)
		if solid_distance(tree-p,d,LENGTH,WIDTH)<radius*radius:return barrier("tree",tree,tree)
	if w.town.festive and w.town.festive.active:
		for disc:Vector3 in w.town.festive.discs:
			var radius := disc.z+.041
			var post := Vector2(disc.x,disc.y)
			if solid_distance(post-p,d,LENGTH,WIDTH)<radius*radius:return barrier("fence",post,post)
	return true

func paved_grade(w:Walker,p:Vector2,f:Vector2,r:Vector2,ref_y:float,fl:float,fr:float,rl:float,rr:float) -> bool:
	# The road down to the ponds crosses a hillside at a bend. Its slope
	# moves from the wheelbase to the track as the car steers. Limit the
	# gradient of that plane independently of the car's heading.
	var grade := Vector2((fl+fr-rl-rr)/(4.*AXLE),(fr+rr-fl-rl)/(4.*TRACK))
	if grade.length_squared()>.46*.46:return false
	for q:Vector2 in [p,p+f-r,p+f+r,p-f-r,p-f+r]:
		if w.world.on(q.x,q.y).r<.36:return false
	# A raised deck, wall or kerb is not a continuous ramp. Check each
	# axle and both wheel tracks at their midpoints before accepting it.
	return absf(ground(w,p+f,ref_y)-(fl+fr)*.5)<.088 \
		and absf(ground(w,p-f,ref_y)-(rl+rr)*.5)<.088 \
		and absf(ground(w,p-r,ref_y)-(fl+rl)*.5)<.124 \
		and absf(ground(w,p+r,ref_y)-(fr+rr)*.5)<.124

func terrain(w:Walker,p:Vector2,d:Vector2,ref_y:float,placing:=false) -> bool:
	# Read both wheels on each axle. A submerged verge, a kerb, an overhead
	# deck and a steep cross slope must not be confused with ordinary hills.
	var f := d*AXLE
	var r := right(d)*TRACK
	var fl := ground(w,p+f-r,ref_y)
	var fr := ground(w,p+f+r,ref_y)
	var rl := ground(w,p-f-r,ref_y)
	var rr := ground(w,p-f+r,ref_y)
	var h := (fl+fr+rl+rr)*.25
	if not placing and absf(h-ref_y)>.199:return false
	if absf(fr-fl)>.426 or absf(rr-rl)>.426 or absf(fl-rl)>.78 or absf(fr-rr)>.78:
		if not paved_grade(w,p,f,r,ref_y,fl,fr,rl,rr):return false
	if absf(fl+rr-fr-rl)>.292 or absf(ground(w,p,ref_y)-h)>.196:return false
	for q:Vector2 in [p,p+d*2.08,p-d*2.08,p+d*2.08-r,p+d*2.08+r,p-d*2.08-r,p-d*2.08+r]:
		var water := w.town.water_at(q.x,q.y)
		if water> -900. and water>ground(w,q,ref_y)+.022:return barrier("water",q,q)
	elevation = h
	pitch = atan2(fl+fr-rl-rr,4.*AXLE)
	camber = atan2(fr+rr-fl-rl,4.*TRACK)
	return true

func person_shape(actor,radius:float) -> void:
	people.append(Vector3(actor.xz.x,actor.xz.y,radius))
	if not "role" in actor or actor.role not in ["bike","stroller"]:return
	var dir := Vector2(sin(actor.look),cos(actor.look))
	var size:float = actor.size if "size" in actor else 1.
	var front:Vector2 = actor.xz+dir*(.64 if actor.role=="bike" else .891)*size
	people.append(Vector3(front.x,front.y,.447))
	if actor.role=="bike":
		var rear:Vector2 = actor.xz-dir*(.537*size)
		people.append(Vector3(rear.x,rear.y,.373))

func reserve(w:Walker,actor,p:Vector2,y:float) -> void:
	if actor.xz.distance_squared_to(p)>121.:return
	if "state" in actor and actor.state<0:return
	if absf(ground(w,actor.xz,y)-y)<1.36:person_shape(actor,.537)

func destination(w:Walker,population,p:Vector2,y:float) -> void:
	# The nearest open road can be several blocks away. Inspect its actual
	# path index and adjacent pavement cells, including residents currently
	# hidden by distance or attendance. A schedule change can reveal them.
	if not "grid" in population or not "corners" in population:
		for actor in population.locals:reserve(w,actor,p,y)
		return
	var cell:=Vector2i((p/population.CELL).floor())
	for actor in population.grid.get(cell,[]):reserve(w,actor,p,y)
	for i in range(-1,2):
		for j in range(-1,2):
			for actor in population.corners.get(cell+Vector2i(i,j),[]):reserve(w,actor,p,y)
	if "transit" in population:
		for rider in population.transit.riders:
			if rider.stage in ["leave","return","approach","down","up"]:reserve(w,rider.actor,p,y)

func nearby(w:Walker,p:Vector2,y:float,placing:=false) -> void:
	people.clear()
	vehicles.clear()
	displaced.clear()
	crossings=[]
	for car in w.town.streets.fleet:
		if car.online and p.distance_squared_to(car.position)<40.*40.:vehicles.append(car)
	if w.town.streets.has_method("seat_kick") and not w.town.streets.shocks.is_empty():
		for body in w.town.streets.shocks.values():
			if body.actor and not vehicles.has(body.actor):continue
			if body.stall>=w.town.streets.stalls.size() or not body.fresh:continue
			if body.position.distance_squared_to(p)<400.:displaced.append(body)
	if not w.outing or not "host" in w.outing:return
	var host = w.outing.host
	if not host or not "people" in host or not host.people:return
	var population = host.people
	if population.level==0:return
	if not placing and "crosswalks" in population:crossings=population.crosswalks.protected
	if placing and "locals" in population:destination(w,population,p,y)
	for actor in population.visible_people:
		if absf(actor.y-y)<1.36 and p.distance_squared_to(actor.xz)<22.*22.:person_shape(actor,.457)
	if "painters" in population:
		for uid in population.painters.active:
			for leg:Vector2 in population.painters.easels[uid]:
				if p.distance_squared_to(leg)<18.*18.:people.append(Vector3(leg.x,leg.y,.464))
	if not "pets" in population:return
	for group in [population.pets.cats,population.pets.dogs]:
		for pet in group.values():
			if absf(pet.floor_y-y)<1.24 and p.distance_squared_to(pet.pos)<18.*18.:
				people.append(Vector3(pet.pos.x,pet.pos.y,.343 if pet.model.cat else .528))
				if not pet.model.cat:
					# A shepherd's muzzle projects farther than its shoulders.
					var f := Vector2(sin(pet.yaw),cos(pet.yaw))
					var nose:Vector2 = pet.pos+f*(.878*pet.model.scale)
					people.append(Vector3(nose.x,nose.y,.262))

func dynamic(p:Vector2,d:Vector2,placing:=false,from:=Vector2.INF,was:=Vector2.ZERO) -> bool:
	for person in people:
		var pos := Vector2(person.x,person.y)
		var radius := person.z+(.534 if placing else .0)
		var delta := pos-p
		if solid_distance(delta,d,LENGTH,WIDTH)>=radius*radius:continue
		# A walker can step into our safety margin while we stand still.
		# Always allow the driver to back away from that walker.
		if from.is_finite() and delta.length_squared()>(pos-from).length_squared() \
				and solid_distance(delta,d,LENGTH,WIDTH)>=solid_distance(pos-from,was,LENGTH,WIDTH):continue
		crowded = true
		return false
	for car in vehicles:
		var width := 1.273 if car.group==2 else .924
		var rel:Vector2 = car.position-p
		if overlap(rel,d,car.ahead,car.half,width,.61 if placing else .048):
			hit_car = car
			return barrier("bus" if car.group==2 else "car",car.position,car.ahead)
		if placing and car.v>0.:
			var gap := approach(rel,d,car.ahead,car.half,width)
			if gap<car.v*car.v/8.35+car.v*.452+.5:return false
	for body in displaced:
		if body.stall>=0:continue
		if overlap(body.position-p,d,body.direction,body.length,body.width,.61 if placing else .035):
			hit_car = body.actor
			return barrier("bus" if body.bus else "car",body.position,body.direction)
	return true

static func approach(v:Vector2,d:Vector2,axis:Vector2,length:float,width:float) -> float:
	# Clip the other vehicle's path against the four separating axes of
	# the two boxes. This also covers a bus crossing our side at a junction.
	var a := absf(d.dot(axis))
	var b := absf(d.cross(axis))
	var side := width+.203+LENGTH*b+WIDTH*a
	if absf(v.cross(axis))>=side:return INF
	var reach := length+.278+LENGTH*a+WIDTH*b
	var lead := -v.dot(axis)
	if lead< -reach:return INF
	var t0 := maxf(.0,lead-reach)
	var t1 := lead+reach
	for i in 2:
		var f := d if not i else right(d)
		var radius := LENGTH+.278+length*a+width*b if not i else WIDTH+.203+length*b+width*a
		var dist := v.dot(f)
		var rate := axis.dot(f)
		if absf(rate)<.00001:
			if absf(dist)>=radius:return INF
		else:
			var centre := -dist/rate
			var edge := radius/absf(rate)
			t0 = maxf(t0,centre-edge)
			t1 = minf(t1,centre+edge)
			if t0>t1:return INF
	return t0

func traffic(w:Walker,d:Vector2,dt:float,p:Vector2) -> void:
	var street = w.town.streets
	for car in street.fleet:
		if not car.online:continue
		var v:Vector2 = car.position-p
		if v.length_squared()>35.*35.:continue
		var width := 1.273 if car.group==2 else .924
		var gap := approach(v,d,car.ahead,car.half,width)
		# Look beyond a driver's current tangent on a bend. Brake for the
		# first occupied arc even before the nose lines up with our car.
		if car.trip and car.v>2.42 and gap>2.8:
			var horizon:float = car.v*car.v/9.81+1.93
			if v.length()<horizon+car.half+2.67:
				var count := ceili(horizon/1.82)
				for k in range(1,count+1):
					var step := horizon*k/count
					var centre:Vector2 = car.trip.point(car.s+step)
					var axis:Vector2 = car.trip.heading(car.s+step)
					if overlap(centre-p,d,axis,car.half,width,.185):
						gap = minf(gap,maxf(.0,step-.892))
						break
		# Close turns sweep the tail of a long vehicle out of its lane.
		# Verify the actual next pose on the baked curve before it advances.
		if gap<.0001 and v.dot(car.ahead)>.0 and not overlap(v,d,car.ahead,car.half,width,.046):
			# A car leaving a junction may already be inside the comfort
			# margin. Let it clear the crossing instead of trapping both cars.
			gap = INF
		if car.trip and v.length_squared()<121. and gap>.01:
			var ds:float = (car.v+dt*2.71)*dt
			var count := maxi(1,ceili(ds/.243))
			for j in count:
				var s:float = car.s+ds*(j+1)/count
				var next:Vector2 = car.trip.point(s)
				var facing:Vector2 = car.trip.heading(s)
				if overlap(next-p,d,facing,car.half,width,.061):
					# After a rear strike the stopped lead car can be 48 mm
					# away. A first, millimetre-long step away from us cannot
					# clear the whole prediction buffer in a single frame.
					if v.dot(car.ahead)>.0 and next.distance_squared_to(p)>v.length_squared() \
						and not overlap(next-p,d,facing,car.half,width,.046):continue
					gap = minf(gap,ds*j/count)
					break
		if is_finite(gap):
			if street.has_method("yield_to"):street.yield_to(car,gap)
			else:car.gap=minf(car.gap,gap)

func camera_clearance(w:Walker,anchor:Vector3,end:Vector3) -> float:
	var start := Town.v2(anchor)
	var to := Town.v2(end)
	var path := to-start
	var length := path.length()
	if length<.001:return .0
	refresh(w,start)
	var result := length
	for edge in edges:
		var point = Geometry2D.segment_intersects_segment(start,to,Vector2(edge.x,edge.y),Vector2(edge.z,edge.w))
		if point!=null:result=minf(result,start.distance_to(point)-.313)
	for line in rails:
		var point = Geometry2D.segment_intersects_segment(start,to,line[0],line[1])
		if point==null:continue
		var dist := start.distance_to(point)
		var height := lerpf(anchor.y,end.y,dist/length)
		if height>line[2]-.16 and height<line[3]+.16:result=minf(result,dist-.27)
	for tree in trunks:
		var v := Vector2(tree.x,tree.y)-start
		var h := v.dot(path)/length
		if h<.0 or h>result+.55:continue
		var r := tree.z+.233
		var delta := r*r-(v.length_squared()-h*h)
		if delta>.0:result=minf(result,h-sqrt(delta))
	return clampf(result/length,.0,1.)
