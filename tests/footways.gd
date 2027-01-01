extends RefCounted

static func export_floor(t:Town) -> void:
	# Hand-built paths, plinths and platforms are drawn above the land
	# texture. Save their horizontal triangles for tools/pedestrian_ground.py.
	var materials:={}
	for name:String in preload("res://game/residents/snow_contact_layers.gd").PAVED:
		if t.mats.has(name):materials[t.mats[name]]=name
	var file:=FileAccess.open("res://build/walk_floor.bin",FileAccess.WRITE)
	var total:=0
	for mi in t.get_children():
		if not mi is MeshInstance3D or not mi.visible or not materials.has(mi.material_override):continue
		var mesh:Mesh=mi.mesh
		for surface in mesh.get_surface_count():
			var array:=mesh.surface_get_arrays(surface)
			if array.size()<Mesh.ARRAY_MAX:continue
			var points:PackedVector3Array=array[Mesh.ARRAY_VERTEX]
			var indices:PackedInt32Array=array[Mesh.ARRAY_INDEX]
			var triangles:=PackedVector3Array()
			for i in range(0,indices.size(),3):
				var a:Vector3=mi.transform*points[indices[i]]
				var b:Vector3=mi.transform*points[indices[i+1]]
				var c:Vector3=mi.transform*points[indices[i+2]]
				var normal:Vector3=(b-a).cross(c-a)
				if absf(normal.y)<.00001 or absf(normal.y)<normal.length()*.9:continue
				triangles.append(a)
				triangles.append(b)
				triangles.append(c)
				total+=1
			file.store_buffer(triangles.to_byte_array())
	file.close()
	print("Paved surfaces ",total," triangles")

static func export_static(t:Town,flora:Flora,with_light:bool) -> int:
	export_floor(t)
	if with_light:preload("res://tests/contact_mesh.gd").write(t)
	var wood:=PackedVector3Array()
	for cell in flora.trunks.values():
		for trunk:Vector3 in cell:wood.append(trunk)
	var logbook:=FileAccess.open("res://build/walk_trees.bin",FileAccess.WRITE)
	logbook.store_buffer(wood.to_byte_array())
	logbook.close()
	print("Actual tree positions ",wood.size())
	# Use the actual walker's obstacles, including user-placed pavilions and
	# parked cars. The same item appears in several adjacent hash cells.
	var solids:={}
	var rails:={}
	var lamps:=[]
	var seats:=[]
	for groups:Array in t.solid.values():
		for loop:PackedVector2Array in groups:
			if not solids.has(loop):
				var data:=[]
				for p in loop:data.append([p.x,p.y])
				solids[loop]=data
	for lines:Array in t.lines.values():
		for pair:Array in lines:
			if is_finite(pair[2]) and pair[2]>t.world.ground(pair[0].x,pair[0].y)+.81:continue
			rails[Vector4(pair[0].x,pair[0].y,pair[1].x,pair[1].y)]=[pair[0].x,pair[0].y,pair[1].x,pair[1].y]
	# Entering raised islands in mid-stride looks wrong. Reserve their
	# footprints even where the player can choose to take the stairs.
	for d in t.decks:
		var m:Transform3D=d[0].affine_inverse()
		var cx:=m.origin.x
		var cz:=m.origin.z
		# Pedestrians pass under a real bridge. The lowest boards of its ramp
		# are within reach of a step (see People.height), so go around those.
		if d[4] and d[3]>t.world.ground(cx,cz)+.76:continue
		if d[3]<t.world.ground(cx,cz)+.037 and maxf(d[1],d[2])<1.6:continue
		var p:=PackedVector2Array()
		var xy:=[]
		for axis in [Vector3.RIGHT-Vector3.BACK,Vector3.RIGHT+Vector3.BACK,Vector3.LEFT+Vector3.BACK,Vector3.LEFT-Vector3.BACK]:
			var q:Vector3=m*(axis*Vector3(d[1],0.,d[2]))
			p.append(Vector2(q.x,q.z))
			xy.append([q.x,q.z])
		solids[p]=xy
	for group in t.floor_cells.values():
		for shape in group:
			var poly:=PackedVector2Array()
			if shape is Vector4:
				for i in 16:poly.append(Vector2(shape.x,shape.z)+Vector2.from_angle(i*TAU/16)*shape.w)
			elif shape is Dictionary:poly=shape.poly
			else:continue
			if solids.has(poly):continue
			var xy:=[]
			for p in poly:xy.append([p.x,p.y])
			solids[poly]=xy
	for p in t.lamp_pos:lamps.append([p.x,p.z])
	for row in t.d.lamps:lamps.append([row[0],row[1]])
	for spot in t.d.benches+t.d.spots:
		if not spot.get("photo_only",false):seats.append([spot.x,spot.z])
	var data:={"solid":solids.values(),"rails":rails.values(),"lamps":lamps,"benches":seats}
	if t.festive:
		# The pedestrian routes also need to work when the trees and arches
		# are present. This does not reserve anything for the player in July.
		var seasonal:=[]
		for d in t.festive._all:seasonal.append([d.x,d.y,d.z])
		data.seasonal=seasonal
	var file:=FileAccess.open("res://build/clearance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("Static obstacles ",solids.size()," solids ",rails.size()," rails ",lamps.size()," lights")
	return 0

static func verify(walker:Walker,people) -> int:
	var bad:=0
	var water:=0
	var grades:=0
	var samples:=0
	var maximum:=.0
	var length:=.0
	var report:=[]
	var lane_count:=0
	for k in people.walks.size():
		var walk=people.walks[k]
		length+=walk.length
		var n:=ceili(walk.length/.245)
		for s in ([.0,.397,-.397] if walk.double else [.0]):
			var last:=Vector3.ZERO
			lane_count+=1
			for i in n+1:
				var p:Vector2=walk.point(walk.length*i/n,s)
				var h:float=people.height(p)
				var hit:=walker.town.push(walker.flora_push(p),h).distance_to(p)
				var wet:=walker.town.water_at(p.x,p.y)>h-.03
				var slope:=absf(h-last.y)/maxf(p.distance_to(Vector2(last.x,last.z)),.07) if i else .0
				maximum=maxf(maximum,slope)
				last=Vector3(p.x,h,p.y)
				samples+=1
				if hit>.004:bad+=1
				if wet:water+=1
				if slope>.39:grades+=1
				if hit>.004 or wet or slope>.39:
					report.append([k,s,p.x,p.y,hit,wet,slope])
	var file:=FileAccess.open("res://build/people_clearance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	file.close()
	print("People ",people.count," paths ",people.walks.size()," lanes ",lane_count," metres ",int(length)," samples ",samples," push ",bad," water ",water," steep ",grades," max grade %.3f"%maximum)
	return 1 if bad+water+grades else 0

static func simulate(walker:Walker,people) -> int:
	var bad:=0
	var wet:=0
	var pairs:={}
	var results:=[]
	var through:={}
	var tests:=0
	var sum_people:=0
	var start:=Time.get_ticks_msec()
	var stops:=[Vector2(298,305),Vector2(75,801),Vector2(22,52),Vector2(168,-17),Vector2(584,66),Vector2(689,117),Vector2(370,-137),Vector2(-733,229),Vector2(753,554),Vector2(1056,-22),Vector2(887,811),Vector2(471,983)]
	people.level=2
	for stop in stops:
		var y:float=people.height(stop)
		var observer:=Vector3(stop.x,y+1.66,stop.y)
		people.reset()
		people.tick(.0,observer,.0)
		sum_people+=people.instances
		for i in 1211:
			people.tick(.098,observer,.0)
			if i%4!=3:continue
			var prev:=[]
			for a in people.locals:
				if a.off or a.xz.distance_squared_to(stop)>119.*119.:continue
				tests+=1
				var p:Vector2=a.xz
				var h:float=people.height(p)
				if walker.town.push(walker.flora_push(p),h).distance_to(p)>.004:bad+=1
				if walker.town.water_at(p.x,p.y)>h-.03:wet+=1
				if p.distance_to(stop)<.49:through[a]=1
				for b in prev:
					if p.distance_squared_to(b.xz)>.58*.58:continue
					var k:=[a,b]
					pairs[k]=pairs.get(k,0)+1
					if pairs[k]==1:
						results.append([p.x,p.y,i,people.walks.find(a.path),people.walks.find(b.path),a.s,b.s,a.lane,b.lane,a.pace,b.pace])
				prev.append(a)
	var file:=FileAccess.open("res://build/flow_issues.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results))
	file.close()
	print("Crowd ",stops.size()," sites ",sum_people," pedestrians ",tests," tests ",bad," collisions ",wet," water ",pairs.size()," pairs ",(0 if pairs.is_empty() else pairs.values().max())," frames ",through.size()," player ",Time.get_ticks_msec()-start," ms")
	return 1 if bad+wet+through.size()+pairs.size() else 0
