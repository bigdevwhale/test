extends SceneTree
## --headless --script res://tests/vehicle_variants.gd
## Exercise both banks, with no city build and no dependency on player data.
const V=preload("res://game/vehicles.gd")
var checks:=0
var failed:=0
var groups:={}
var slots:={}

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	push_error(what)

func wheels(mesh:ArrayMesh,group:int,tag:String)->void:
	var arrays:=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var pivots:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var spec:=V.measure(group)
	var tyres:=[0,0,0,0]
	var heights:=[INF,INF,INF,INF]
	var right_size:=true
	for i in pivots.size():
		var pair:=pivots[i]
		# Separate wheel bearings from wiper joints, stationary brake
		# calipers and fixed bodywork.
		if absf(pair.x)<.7 or absf(pair.x)>3.7 or pair.y<.25:continue
		if absf(absf(pair.x)-spec.z)>.0001 or absf(pair.y-spec.w)>.0001:right_size=false
		var corner:=(2 if pair.x<0. else 0)+(1 if xyz[i].x<0. else 0)
		tyres[corner]+=1
		heights[corner]=minf(heights[corner],xyz[i].y)
	check(right_size,"Wrong axle spacing or radius "+tag)
	for k in 4:
		check(tyres[k]>4,"Missing rotating wheel %d in "%k+tag)
		check(absf(heights[k])<.034,"Wheel floats or is buried in "+tag)

func passenger(models:Dictionary,radii:Dictionary,id:int)->void:
	var spec:=V.measure(id)
	check(V.family(id) in V.ORIGINAL,"Unknown passenger cabin")
	check(absf(radii[id]-spec.w)<.00001,"Wrong bearing height")
	check(spec.x>spec.z+spec.w and spec.y>.74,"Invalid tyre clearances")
	var silhouette:=hash(models[id].surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	check(not groups.has(silhouette),"Two passenger models share the same body mesh")
	groups[silhouette]=id
	var previous:=2147483647
	for offset:int in [0,10,20,5]:
		var tag:="%d+%d"%[id,offset]
		var mesh:ArrayMesh=models[id+offset]
		check(mesh.get_surface_count()==(1 if offset==5 else 3),"Submeshes "+tag)
		var total:=0
		for surface in mesh.get_surface_count():
			total+=mesh.surface_get_array_index_len(surface)
			check(mesh.surface_get_material(surface)==models[id].surface_get_material(surface),"Surface lost its material "+tag)
		check(total<previous and total>0,"Level of detail index count "+tag)
		previous=total
		var bounds:=mesh.get_aabb()
		check(absf(bounds.size.z-2.*spec.x)<.275,"Vehicle length "+tag)
		check(absf(bounds.end.y-V.roof(id))<.32,"Vehicle height "+tag)
		wheels(mesh,id,tag)
	var glass:PackedVector3Array=models[id].surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
	var right:=false
	var left:=false
	for point in glass:
		if absf(point.z)>.48 or point.y<1.+V.seat_lift(id):continue
		if point.x>.5:right=true
		if point.x<-.5:left=true
	check(right and left,"Missing side windows %d"%id)
	for bank in V.SLOTS:
		for offset:int in bank:
			var slot:=id+offset
			# Full and middle detail can use the same shadow outline.
			check(slot<V.SLOT_COUNT and slots.get(slot,id)==id,"Conflicting model slot %d"%slot)
			slots[slot]=id
			if offset in V.OUTLINES:
				check(models[slot].get_surface_count()==1,"Complex shadow mesh")

func _initialize()->void:
	var models:={}
	var radii:={}
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://game/sh/car.gdshader")
	var glass:=V.assemble(models,radii,paint)
	V.between(models)
	check(models[2].surface_get_material(2)==glass and V.family(2)==2,"Bus bank")
	for bank in V.SLOTS:
		for offset:int in bank:slots[2+offset]=2
	for id:int in V.BODY:passenger(models,radii,id)
	check(slots.size()==V.SLOT_COUNT,"Unaccounted model slots")
	print("Fleet ",groups.size()," passenger bodies, ",slots.size()," batch slots, ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
