extends RefCounted
## Footprint and clearance tests in city metres. The car is represented by
## the centre between its axles, a forward unit vector and two half extents.
const LENGTH := 2.218
const WIDTH := .916
const AXLE := 1.323
const TRACK := .774
const LIMITS := Rect2(-3069.9,-1819.9,8339.8,6939.8)
const CACHE := 14.
const SKIN := .014
const Vehicles = preload("res://game/vehicles.gd")
var half_length := LENGTH
var half_width := WIDTH
var axle := AXLE
var track := TRACK
var origin := Vector2.INF
var edges := PackedVector4Array()
var rails := []
var lamps := PackedVector2Array()
var trunks := PackedVector3Array()
var vehicles := []
var people := PackedVector3Array()
var bystanders:Dictionary={} # Active residents who just gave up the wheel.
var crossings:Array=[]
var enclosed := false
var elevation := .0
var hubs := Vector4.INF # Ground levels at left front, right front, left rear, right rear.
var pitch := .0
var camber := .0
var crowded := false
# Detail for the most recent *failed* query. No allocations on clear roads.
var hit_kind := ""
var hit_a := Vector2.ZERO
var hit_b := Vector2.ZERO
var hit_car
var hit_stall := -1
var hit_size := Vector2.ZERO
var hit_group := 0
var hit_paint := Color.WHITE
var reactions := {}
var parking_revision := -1

func configure(size:Vector4) -> void:
	half_length = size.x+.05
	half_width = size.y+.029
	axle = size.z
	track = size.y-.113
	origin = Vector2.INF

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

static func intersects_segment(a:Vector2,b:Vector2,d:Vector2,own_l:=LENGTH,own_w:=WIDTH) -> bool:
	# Separating axes of the two box sides and the segment's normal.
	var m := (a+b)*.5
	var e := (b-a)*.5
	var x := absf(e.dot(d))
	var y := absf(e.cross(d))
	if absf(m.dot(d))>own_l+x or absf(m.cross(d))>own_w+y:return false
	return absf(m.cross(e))<=own_l*y+own_w*x

static func overlap(v:Vector2,d:Vector2,other:Vector2,length:float,width:float,margin:=.0,own_l:=LENGTH,own_w:=WIDTH) -> bool:
	var a := absf(d.dot(other))
	var b := absf(d.cross(other))
	return absf(v.dot(d))<own_l+margin+length*a+width*b and absf(v.cross(d))<own_w+margin+length*b+width*a \
		and absf(v.dot(other))<length+margin+own_l*a+own_w*b and absf(v.cross(other))<width+margin+own_l*b+own_w*a

func refresh(w:Walker,p:Vector2) -> void:
	# Reuse a small group of nearby edges across all substeps and camera
	# rays. Parked cars are polygons in Town.solid, like houses and kiosks.
	var street = w.town.streets
	if origin.distance_squared_to(p)<10.24 and (parking_revision<0 or parking_revision==street.parking_revision):return
	parking_revision = street.parking_revision if "parking_revision" in street else -1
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
				if mid.distance_squared_to(Town.v2(tr.origin))>6.5:continue
				var half := Vector2(.88,2.13)
				if index<street.stall_model.size():half = street.stall_footprint(street.stall_model[index])
				var x := Town.v2(tr.basis.x)*half.x
				var z := Town.v2(tr.basis.z)*half.y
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
	var extent := d.abs()*half_length+right(d).abs()*half_width
	if not LIMITS.has_point(p-extent) or not LIMITS.has_point(p+extent):return false
	if placing:
		var cell := Vector2i((p/20.).floor())
		for poly:PackedVector2Array in w.town.solid.get(cell,[]):
			if Geometry2D.is_point_in_polygon(p,poly):return false
	for edge in edges:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		if intersects_segment(a-p,b-p,d,half_length,half_width):
			hit_stall = parked_index(w,a,b)
			if hit_stall<0:return barrier("wall",a,b)
			var street = w.town.streets
			var pose:Transform3D = street.stalls[hit_stall]
			hit_group = street.stall_model[hit_stall] if hit_stall<street.stall_model.size() else 0
			var radius:Vector2 = street.stall_footprint(hit_group)
			hit_size = Vector2(radius.y,radius.x)
			hit_paint = street.stall_paint[hit_stall] if hit_stall<street.stall_paint.size() else Color.WHITE
			return barrier("parked",Town.v2(pose.origin),Town.v2(pose.basis.z).normalized())
	for pole in lamps:
		if solid_distance(pole-p,d,half_length,half_width)<.119*.119:return barrier("lamp",pole,pole)
	for line in rails:
		if y+.85<line[2] or y>line[3]:continue
		if intersects_segment(line[0]-p,line[1]-p,d,half_length,half_width):return barrier("fence",line[0],line[1])
	for t in trunks:
		var radius := t.z+.042
		var tree := Vector2(t.x,t.y)
		if solid_distance(tree-p,d,half_length,half_width)<radius*radius:return barrier("tree",tree,tree)
	if w.town.festive and w.town.festive.active:
		for disc:Vector3 in w.town.festive.discs:
			var radius := disc.z+.041
			var post := Vector2(disc.x,disc.y)
			if solid_distance(post-p,d,half_length,half_width)<radius*radius:return barrier("fence",post,post)
	return true

func _continuous(w:Walker,a:Vector2,b:Vector2,ya:float,yb:float,ref_y:float)->bool:
	# Split into even sections so a step at the centre cannot hide between
	# the wheels. Test the final interval against the measured wheel height.
	var run:=a.distance_to(b)
	var count:=2*maxi(1,ceili(run/.42))
	var rise:=run*.65/count
	var prev:=ya
	for i in range(1,count):
		var y:=ground(w,a.lerp(b,float(i)/count),ref_y)
		if absf(y-prev)>rise:return false
		prev=y
	return absf(yb-prev)<=rise

func continuous_grade(w:Walker,p:Vector2,f:Vector2,r:Vector2,ref_y:float,fl:float,fr:float,rl:float,rr:float) -> bool:
	# A sloping junction can put the rear axle on a bank while the nose
	# has already reached the flat. Tyre grip depends on the surface, but
	# a paint or paving boundary is never a step in the height field.
	var grade:=Vector2((fl+fr-rl-rr)/(4.*axle),(fr+rr-fl-rl)/(4.*track))
	if grade.length_squared()>.46*.46:return false
	var a:=p+f-r
	var b:=p+f+r
	var c:=p-f-r
	var e:=p-f+r
	return _continuous(w,a,b,fl,fr,ref_y) and _continuous(w,c,e,rl,rr,ref_y) \
		and _continuous(w,a,c,fl,rl,ref_y) and _continuous(w,b,e,fr,rr,ref_y) \
		and _continuous(w,a,e,fl,rr,ref_y) and _continuous(w,b,c,fr,rl,ref_y)

func terrain(w:Walker,p:Vector2,d:Vector2,ref_y:float,placing:=false) -> bool:
	# Read both wheels on each axle. A submerged verge, a kerb, an overhead
	# deck and a steep cross slope must not be confused with ordinary hills.
	var f := d*axle
	var r := right(d)*track
	var fl := ground(w,p+f-r,ref_y)
	var fr := ground(w,p+f+r,ref_y)
	var rl := ground(w,p-f-r,ref_y)
	var rr := ground(w,p-f+r,ref_y)
	var h := (fl+fr+rl+rr)*.25
	if not placing and absf(h-ref_y)>.199:return false
	var twist:=absf(fl+rr-fr-rl)
	# One wheel needs a quarter of the diagonal difference in suspension travel.
	var centre:=ground(w,p,ref_y)-h
	if twist>.56 or centre>.22 or centre<-.29:return false
	if twist>.292 or absf(centre)>.196 or absf(fr-fl)>.426 or absf(rr-rl)>.426 or absf(fl-rl)>.78 or absf(fr-rr)>.78:
		if not continuous_grade(w,p,f,r,ref_y,fl,fr,rl,rr):return false
	var end := d*(half_length-.138)
	for q:Vector2 in [p,p+end,p-end,p+end-r,p+end+r,p-end-r,p-end+r]:
		var water := w.town.water_at(q.x,q.y)
		if water> -900. and water>ground(w,q,ref_y)+.022:return barrier("water",q,q)
	elevation = h
	hubs = Vector4(fl,fr,rl,rr)
	pitch = atan2(fl+fr-rl-rr,4.*axle)
	camber = atan2(fr+rr-fl-rl,4.*track)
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
	vehicles.clear()
	var street = w.town.streets
	reactions = street.shocks if "shocks" in street else {}
	for car in street.fleet:
		if not car.online:continue
		var pos:Vector2 = reactions[car].position if reactions.has(car) else car.position
		if p.distance_squared_to(pos)<40.*40.:vehicles.append(car)
	pedestrians(w,p,y,placing)

func pedestrians(w:Walker,p:Vector2,y:float,placing:=false) -> void:
	people.clear()
	crossings=[]
	for driver in bystanders:
		var feet:Vector3=bystanders[driver].model.global_position
		if absf(feet.y-y)<1.36 and p.distance_squared_to(Town.v2(feet))<22.*22.:
			people.append(Vector3(feet.x,feet.z,.432))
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

static func body_width(car) -> float:
	if car.group==2:return 1.273
	return (car.width if "width" in car else Vehicles.measure(car.group).y)+.016

func separating(v:Vector2,d:Vector2,old:Vector2,was:Vector2,axis:Vector2,length:float,width:float) -> bool:
	# Two vehicles can already be closer than the prediction margin. The
	# next pose must retain a real separating axis without losing clearance
	# along it. This also lets parallel cars drive out of a very tight bay.
	if not old.is_finite() or was==Vector2.ZERO:return false
	for i in 4:
		var n := axis if i==0 else right(axis) if i==1 else was if i==2 else right(was)
		var other := length*absf(axis.dot(n))+width*absf(axis.cross(n))
		var gap := absf(old.dot(n))-other-half_length*absf(was.dot(n))-half_width*absf(was.cross(n))
		# A translated world-space centre can lose up to one float ULP
		# across a pair of poses. Only relax the body buffers for a true
		# slide with unchanged heading and a perpendicular separating axis.
		var step_error := .000004
		if absf(was.dot(n))<.000001 and absf(d.dot(n))<.000001 and origin.is_finite():
			step_error=clampf(origin.length()*.00000012,.000004,.00075)
		var lower := -maxf(.00001,step_error)
		if gap<lower:continue
		var next := absf(v.dot(n))-other-half_length*absf(d.dot(n))-half_width*absf(d.cross(n))
		if next>=gap-step_error and next>=lower and old.dot(n)*v.dot(n)>.0:return true
	return false

func dynamic(p:Vector2,d:Vector2,placing:=false,from:=Vector2.INF,was:=Vector2.ZERO) -> bool:
	for person in people:
		var pos := Vector2(person.x,person.y)
		var radius := person.z+(.534 if placing else .0)
		var delta := pos-p
		if solid_distance(delta,d,half_length,half_width)>=radius*radius:continue
		# A walker can step into our safety margin while we stand still.
		# Always allow the driver to back away from that walker.
		if from.is_finite() and delta.length_squared()>(pos-from).length_squared() \
				and solid_distance(delta,d,half_length,half_width)>=solid_distance(pos-from,was,half_length,half_width):continue
		crowded = true
		return false
	for car in vehicles:
		# Once a car has left its lane its visible body replaces the guide
		# point. Never test both that point and the displaced vehicle.
		var body = reactions.get(car) if not reactions.is_empty() else null
		var axis:Vector2 = body.direction if body else car.ahead
		var centre:Vector2 = body.position if body else car.position
		var width := body_width(car)
		var rel:Vector2 = centre-p
		if overlap(rel,d,axis,car.half,width,.61 if placing else SKIN,half_length,half_width):
			if not placing and separating(rel,d,centre-from,was,axis,car.half,width):continue
			hit_car = car
			hit_size = Vector2(car.half,width)
			hit_group = car.group
			hit_paint = car.finish if "finish" in car else Color.WHITE
			return barrier("bus" if car.group==2 else "car",centre,axis)
		if placing and car.v>0.:
			var gap := approach(rel,d,axis,car.half,width,half_length,half_width)
			if gap<car.v*car.v/8.35+car.v*.452+.5:return false
	return true

static func approach(v:Vector2,d:Vector2,axis:Vector2,length:float,width:float,own_l:=LENGTH,own_w:=WIDTH) -> float:
	# Clip the other vehicle's path against the four separating axes of
	# the two boxes. This also covers a bus crossing our side at a junction.
	var a := absf(d.dot(axis))
	var b := absf(d.cross(axis))
	var side := width+.203+own_l*b+own_w*a
	if absf(v.cross(axis))>=side:return INF
	var reach := length+.278+own_l*a+own_w*b
	var lead := -v.dot(axis)
	if lead< -reach:return INF
	var t0 := maxf(.0,lead-reach)
	var t1 := lead+reach
	for i in 2:
		var f := d if not i else right(d)
		var radius := own_l+.278+length*a+width*b if not i else own_w+.203+length*b+width*a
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

func protect_drivers(street) -> void:
	for driver in bystanders:
		var p:=Town.v2(bystanders[driver].model.global_position)
		for other in street.fleet:
			if not other.online:continue
			var delta:Vector2=p-other.position
			if delta.length_squared()>35.*35. or absf(delta.cross(other.ahead))>other.width+.58:continue
			var lead:float=delta.dot(other.ahead)
			if lead>.0:street.yield_to(other,maxf(.0,lead-other.half-.783))

func traffic(w:Walker,d:Vector2,dt:float,p:Vector2) -> void:
	var street = w.town.streets
	var moving:Dictionary = street.shocks if "shocks" in street else {}
	for car in street.fleet:
		if not car.online:continue
		# A car in a skid is no longer driving along the lane tangent.
		# Its actual swept pose is checked by CarReaction.move_body.
		if moving.has(car) and not moving[car].stopped:continue
		var v:Vector2 = car.position-p
		if v.length_squared()>35.*35.:continue
		var width := body_width(car)
		var gap := approach(v,d,car.ahead,car.half,width,half_length,half_width)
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
					if overlap(centre-p,d,axis,car.half,width,.185,half_length,half_width):
						gap = minf(gap,maxf(.0,step-.892))
						break
		# Close turns sweep the tail of a long vehicle out of its lane.
		# Verify the actual next pose on the baked curve before it advances.
		if gap<.0001 and v.dot(car.ahead)>.0 and not overlap(v,d,car.ahead,car.half,width,SKIN-.002,half_length,half_width):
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
				if overlap(next-p,d,facing,car.half,width,SKIN+.013,half_length,half_width):
					# The first millimetres after a rear strike cannot
					# clear the whole prediction buffer in a single frame.
					if v.dot(car.ahead)>.0 and next.distance_squared_to(p)>v.length_squared() \
						and not overlap(next-p,d,facing,car.half,width,SKIN-.002,half_length,half_width):continue
					gap = minf(gap,ds*j/count)
					break
		if is_finite(gap):
			if street.has_method("yield_to"):street.yield_to(car,gap)
			else:car.gap=minf(car.gap,gap)

func camera_clearance(w:Walker,anchor:Vector3,end:Vector3,padding:=.313) -> float:
	var start := Town.v2(anchor)
	var to := Town.v2(end)
	var path := to-start
	var length := path.length()
	if length<.001:return .0
	refresh(w,start)
	var result := length
	for edge in edges:
		var point = Geometry2D.segment_intersects_segment(start,to,Vector2(edge.x,edge.y),Vector2(edge.z,edge.w))
		if point!=null:result=minf(result,start.distance_to(point)-padding)
	for line in rails:
		var point = Geometry2D.segment_intersects_segment(start,to,line[0],line[1])
		if point==null:continue
		var dist := start.distance_to(point)
		var height := lerpf(anchor.y,end.y,dist/length)
		if height>line[2]-.16 and height<line[3]+.16:result=minf(result,dist-minf(.27,padding))
	for tree in trunks:
		var v := Vector2(tree.x,tree.y)-start
		var h := v.dot(path)/length
		if h<.0 or h>result+.55:continue
		var r := tree.z+minf(.233,padding)
		var delta := r*r-(v.length_squared()-h*h)
		if delta>.0:result=minf(result,h-sqrt(delta))
	return clampf(result/length,.0,1.)
