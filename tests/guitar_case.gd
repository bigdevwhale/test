extends SceneTree
## --headless --path . --script res://tests/guitar_case.gd
const Case=preload("res://game/residents/guitar_case.gd")
const Instrument=preload("res://game/residents/guitar_mesh.gd")
const Places=preload("res://game/residents/busker_sites.gd")
var land:=World.new()
var checks:=0
var failures:=0
var models:={}
var nearest:=INF
var lowest:=INF
var highest:=.0
var smallest:=INF
var count:=0


func _initialize()->void:
	call_deferred("run")


func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<6:push_error(what)
	failures+=1


func height(q:Vector2)->float:
	return land.ground(q.x,q.y)


func surfaces(m:Mesh)->void:
	var arrays:=m.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var norm:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var ix:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var folds:=0
	for i in range(0,ix.size(),3):
		var a:=ix[i]
		var b:=ix[i+1]
		var c:=ix[i+2]
		var area:=(pos[b]-pos[a]).cross(pos[c]-pos[a])
		var average:=norm[a]+norm[b]+norm[c]
		if area.length_squared()<1.e-16:continue
		if area.dot(average)>.00000001:
			if folds<5:print("Reversed ",a," ",pos[a]," normal ",average.normalized())
			folds+=1
	print(pos.size()," vertices, ",ix.size()/3," triangles, ",folds," reversed")
	check(folds==0,"Case wall folded inside out")
	check(ix.size()/3<19000,"Excessive geometry")
	var bounds:=m.get_aabb()
	check(bounds.size.x>1.057 and bounds.size.x<1.12,"Overall length")
	check(bounds.size.z>.86 and bounds.size.z<.96,"Two halves")
	check(bounds.end.y>.125 and bounds.end.y<.153,"Open lid")
	check(bounds.position.y>-.002,"Below floor")


func fit()->void:
	# Project the measurements of guitar.gd into the open tray.
	var shape:=Case.points()
	var samples:=[Vector2(.42,.027),Vector2(.641,.0405)]
	for v in Instrument.rim(18):
		samples.append(Vector2(v.x,v.y))
	for q:Vector2 in samples:
		var margin:=INF
		for i in shape.size():
			var edge:=Geometry2D.get_closest_point_to_segment(q,shape[i],shape[(i+1)%shape.size()])
			margin=minf(margin,edge.distance_to(q))
		check(Geometry2D.is_point_in_polygon(q,shape) and margin>.021,"Lining too tight at "+str(q))
		smallest=minf(smallest,margin-.021)


func placement(kit:Case,actor:Dictionary,points:PackedVector3Array)->void:
	kit.build(self,actor)
	var f:=Vector2(sin(actor.home),cos(actor.home))
	check(kit.location.distance_to(Case.centre(actor.xz,f))<.0005,"Placed on wrong side")
	check(kit.get_child_count()==1,"Repeated build added another case")
	var low:=INF
	for v in points:
		var q:=kit.transform*v
		var point:=Vector2(q.x,q.z)
		nearest=minf(nearest,point.distance_to(actor.xz))
		if v.y>.012:continue
		low=minf(low,q.y-height(point))
	lowest=minf(lowest,low)
	highest=maxf(highest,low)
	check(low>-.003 and low<.012,"Bad ground contact %.4f m at %s"%[low,actor.xz])
	check(actor.xz==kit.push(actor.xz),"Musician touches case")
	for i in 48:
		var dir:=Vector2.from_angle(i*TAU/48.)
		var away:=kit.location+dir*1.35
		check(kit.push(away)==away,"Blocked outside the case")
		var near:=kit.push(kit.location+dir*.42)
		check(kit.push(near).distance_to(near)<.0006,"Push was unstable")
		check(near.distance_to(kit.location)>.61,"Walking into the case")
		var listener:Vector2=actor.xz+f.rotated(-.96+1.92*i/47.)*2.5
		check(listener==kit.push(listener),"Listener obstructed")
	count+=1


func run()->void:
	land.nx=1301
	land.nz=1101
	land.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	land.outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	file.seek(20)
	var n:=file.get_32()
	file.seek(28+n*4)
	models.heights=file.get_buffer(n*4).to_float32_array()
	var kit:=Case.new()
	var next:=Case.new()
	var actor:={"kind":1,"size":1.,"home":.0,"xz":Vector2.ZERO}
	var start:=Time.get_ticks_usec()
	kit.build(self,actor)
	print("First case ",(Time.get_ticks_usec()-start)*.001," ms")
	next.build(self,actor)
	check(next.case_mesh.mesh==kit.case_mesh.mesh,"Duplicate meshes")
	fit()
	surfaces(kit.case_mesh.mesh)
	var v:PackedVector3Array=kit.case_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for row in Places.SITES:
		actor.xz=row[1]
		actor.home=atan2(row[2].x,row[2].y)
		for who in [1,3,8,17]:
			actor.kind=who
			for scale_ in [.969,1.035]:
				actor.size=scale_
				placement(kit,actor,v)
	check(nearest>.46,"Not enough space to play")
	print("Feet to case %.3f m, contact %.1f..%.1f mm, fitting %.1f mm"%[nearest,lowest*1000.,highest*1000.,smallest*1000.])
	print("Guitar case ",checks," checks, ",count," placements, ",failures," failures")
	land.free()
	kit.free()
	next.free()
	quit(1 if failures>0 else 0)
