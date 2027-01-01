extends RefCounted
## Stable, shuffled choices for a street or a car park. Independent seeds
## keep the traffic mix unchanged when a new row of parked cars is added.
const Vehicles=preload("res://game/vehicles.gd")
var random:=RandomNumberGenerator.new()
var selection:=[]
var colours:=[]
var previous:=-1
var last_colour:=-1
var count:int

func _init(seed_value:int,paint_count:int)->void:
	random.seed=seed_value
	count=paint_count

func body()->int:
	if selection.is_empty():selection=Vehicles.BODY.duplicate()
	var k:=random.randi_range(0,selection.size()-1)
	# Avoid two adjacent cars with the same silhouette whenever possible.
	if previous>=0:
		for i in selection.size():
			var n:=(i+k)%selection.size()
			if Vehicles.family(selection[n])!=Vehicles.family(previous):
				k=n
				break
	previous=selection.pop_at(k)
	return previous

func paint()->int:
	if colours.is_empty():colours=range(count)
	var k:=random.randi_range(0,colours.size()-1)
	if colours[k]==last_colour:k=(k+1)%colours.size()
	last_colour=colours.pop_at(k)
	return last_colour

# Surveyed corrections in world metres. Keep the same numbered cars in
# their original rows while clearing the final walls, posts and guardrail.
# Positions, rather than lot indices, survive reordering of the source map.
const BAY := {
	Vector2(22.469,1649.442): Vector2(21.216,1647.585),
	Vector2(44.691,1633.195): Vector2(43.364,1631.390),
	Vector2(1150.6,397.4): Vector2(1150.024,397.832),
	Vector2(1217.6,862.8): Vector2(1217.330,862.440),
	Vector2(74.31,3699.47): Vector2(71.966,3698.953),
	Vector2(73.74,3701.58): Vector2(71.709,3701.131),
	Vector2(73.17,3703.69): Vector2(71.452,3703.309),
	Vector2(153.21,3742.03): Vector2(152.581,3741.914),
	Vector2(2276.34,1368.86): Vector2(2275.810,1368.963)
}

static func footprint(group:int)->Vector2:
	# Leave off bumpers and mirrors. The original sedan remains .88 x 2.13.
	var size:=Vehicles.measure(group)
	return Vector2(size.y-.007,size.x-.038)

static func polygon(at:Transform3D,group:int)->PackedVector2Array:
	var ext:=footprint(group)
	var corners:=PackedVector2Array()
	for xz in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(Town.v2(at*Vector3(xz.x*ext.x,.0,xz.y*ext.y)))
	return corners

static func unblock(street,index:int) -> void:
	var at:Transform3D = street.stalls[index]
	var p := Town.v2(at.origin)
	# Town.block duplicates a polygon into every touched 20 m cell, with
	# a 1 m margin. No passenger car can touch a cell outside this ring.
	var poly:=polygon(at,street.stall_model[index])
	var centre:=Vector2i((p/20.).floor())
	var solid:Dictionary=street.host.solid
	for x in range(-1,2):
		for z in range(-1,2):
			var key:=centre+Vector2i(x,z)
			if not solid.has(key):continue
			solid[key].erase(poly)
			if solid[key].is_empty():solid.erase(key)

# Move the existing slot, paint and model together. The near mesh is
# updated by Traffic.detail, the distant one when its level changes.
static func relocate(street,index:int,at:Transform3D) -> void:
	var old:Transform3D = street.stalls[index]
	var was := Vector2i((Town.v2(old.origin)/street.GRID).floor())
	var cell := Vector2i((Town.v2(at.origin)/street.GRID).floor())
	unblock(street,index)
	street.stalls[index] = at
	street.host.block(polygon(at,street.stall_model[index]))
	street.returned_stalls[index] = true
	if was!=cell:
		var list:Array = street.stall_grid[was]
		list.erase(index)
		if list.is_empty():street.stall_grid.erase(was)
		street.stall_grid.get_or_add(cell,[]).append(index)
		street.parked_eye = Vector3.INF
		street.reorder = true

static func take(street,index:int)->bool:
	if not street.has_stall(index):return false
	var at:Transform3D=street.stalls[index]
	var mm:MultiMesh=street.stall_tile[index]
	if mm.instance_count==1:mm.visible_instance_count=0
	else:mm.set_instance_transform(street.stall_slot[index],at.scaled_local(Vector3.ZERO))
	var p:=Town.v2(at.origin)
	var cell:=Vector2i((p/street.GRID).floor())
	var list:Array=street.stall_grid[cell]
	list.erase(index)
	if list.is_empty():street.stall_grid.erase(cell)
	unblock(street,index)
	street.stall_level[index]=-1
	street.returned_stalls.erase(index)
	var slot:int=street.close_up.find(index)
	if slot>=0:
		street.close_up.remove_at(slot)
		street.repack(street.host)
	return true

static func put(street,index:int,at:Transform3D,group:int,paint:Color)->int:
	if group not in Vehicles.BODY or not at.is_finite() or not street.host:return -1
	if not street.models.has(group+5):return -1
	if index< -1 or index>=street.stalls.size():return -1
	if index>=0 and (street.has_stall(index) or street.stall_model[index]!=group):return -1
	# Keep the atlas plate number, discard the moving wheel and lamp state.
	paint.a=floorf(paint.a)
	var mm:MultiMesh
	if index<0:
		index=street.stalls.size()
		street.stalls.append(at)
		street.stall_paint.append(paint)
		street.stall_model.append(group)
		street.stall_level.append(4)
		street.stall_tile.append(null)
		street.stall_slot.append(0)
	else:
		street.stalls[index]=at
		street.stall_paint[index]=paint
		street.stall_level[index]=4
		mm=street.stall_tile[index]
	# A shared source tile may be several kilometres away. Split this
	# car off once, then reuse the same single-car batch on every move.
	if not mm or mm.instance_count!=1:
		mm=street.batch(street.host,group+5,false,1)
		street.stall_tile[index]=mm
		street.stall_slot[index]=0
	mm.set_instance_transform(0,at)
	mm.set_instance_custom_data(0,paint)
	mm.visible_instance_count=1
	var cell:=Vector2i((Town.v2(at.origin)/street.GRID).floor())
	street.stall_grid.get_or_add(cell,[]).append(index)
	street.host.block(polygon(at,group))
	street.returned_stalls[index]=true
	if street.parked_eye.is_finite():
		var eye:Vector3=street.parked_eye
		street.parked_eye=Vector3.INF
		street.detail(street.host,eye,street.parked_reach)
	# Drivers may already have made their staggered decisions for the
	# current frame. The new obstacle must hold them straight away.
	for car in street.fleet:
		if car.online and car.position.distance_squared_to(Town.v2(at.origin))<1225.:
			street.drive(car)
	return index

static func blocks_spawn(street,p:Vector2)->bool:
	for i:int in street.returned_stalls:
		if Town.v2(street.stalls[i].origin).distance_squared_to(p)<84.:return true
	return false

static func overlaps(delta:Vector2,heading:Vector2,length:float,width:float,axis:Vector2,parked:Vector2)->bool:
	var ca:=absf(heading.dot(axis))
	var sa:=absf(heading.cross(axis))
	return (absf(heading.dot(delta))<length+parked.y*ca+parked.x*sa
		and absf(heading.cross(delta))<width+parked.y*sa+parked.x*ca
		and absf(axis.dot(delta))<parked.y+length*ca+width*sa
		and absf(axis.cross(delta))<parked.x+length*sa+width*ca)

static func gap(street,car)->float:
	var clear:=INF
	for i:int in street.returned_stalls:
		var at:Transform3D=street.stalls[i]
		var point:=Town.v2(at.origin)
		var rel:Vector2=point-car.position
		if rel.length_squared()>1225.:continue
		var axis:=Town.v2(at.basis.z).normalized()
		var ext:=footprint(street.stall_model[i])
		var length:float=car.half+.14
		var width:float=car.width+.1
		var radius:=ext.length()+Vector2(length,width).length()
		var distance:=rel.length()
		if distance-radius>26.:continue
		# Follow the predicted body along the lane. A car parked around
		# a corner can block a bus tail before it lines up with its nose.
		var step:=maxf(.0,distance-radius)
		while step<minf(26.,clear):
			var s:float=car.s+step
			var delta:Vector2=point-car.trip.point(s)
			if delta.length_squared()<radius*radius:
				var heading:Vector2=car.trip.heading(s)
				if overlaps(delta,heading,length,width,axis,ext):
					if step<.01 and rel.dot(car.ahead)<.0:break
					# Resolve the first contact in lane distance. A coarse
					# sample alone would jump by half a metre at a crawl.
					var before:=maxf(.0,step-.57)
					for probe in 7:
						var mid:float=(before+step)*.5
						var at_s:float=car.s+mid
						if overlaps(point-car.trip.point(at_s),car.trip.heading(at_s),length,width,axis,ext):step=mid
						else:before=mid
					clear=maxf(.0,before-.58)
					break
			step+=.57
	return clear
