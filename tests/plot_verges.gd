extends SceneTree
## Validate the actual lamp and power line anchors and transplant roots
## using both terrain grids, without loading the complete city.
const Plan=preload("res://game/streets/plot_plan.gd")

class Span:
	extends "res://game/streets/upper_lanes.gd"
	var insulators:Array[Vector3]=[]
	var ends:Array[Vector3]=[]
	var posts:Array[Vector3]=[]
	func rod(a:Vector3,b:Vector3,radius:float,_col:Color,_mat:="enamel",_n:=9,_top:=-1.,_caps:=true)->void:
		if radius==.035:insulators.append(b-Vector3.UP*.02)
		if radius==.011:ends.append_array([a,b])
	func obstacle(p:Vector3,_r:float,_n:=16)->void:posts.append(p)

var errors:=0
func check(ok:bool,msg:String)->void:
	if ok:return
	push_error(msg)
	errors+=1

func _initialize()->void:
	var t:=Town.new()
	t.world=World.new()
	t.world.nx=1301
	t.world.nz=1101
	t.world.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	t.world.outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var c:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	var moves:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_lamps.json"))
	var tables:=[d.lamps,c.lamps]
	var prior:=tables.duplicate(true)
	check(not moves.is_empty(),"Missing light pole plan")
	check(not Plan.lamps(d,c,moves+[moves[0]]) and tables==prior,"Duplicate lamp applied")
	var bad:Array=moves.duplicate(true)
	bad[-1][2]+=1.
	check(not Plan.lamps(d,c,bad) and tables==prior,"Partial light pole move")
	var rev:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_boundaries.json")).revisions
	check(not Plan.apply(d,c,rev+[[[0,"missing"],"gates",[]]]),"Stale plan accepted")
	var no_wires:={"lamps":d.lamps}
	check(not Plan.apply(no_wires,c,[]) and tables==prior,"Stale pole moved lamps")
	check(Plan.apply(d,c,rev),"Original coordinates not found")
	var amended:=prior.duplicate(true)
	for row:Array in moves:
		var lamp:Array=amended[int(row[0])][int(row[1])]
		lamp[0]=row[4]
		lamp[1]=row[5]
	check(tables==amended,"Unexpected lamp positions, headings or styles")
	check(not Plan.lamps(d,c,moves),"Duplicate lamp move accepted")
	print("Lamp positions ",moves.size())
	check(not Plan.pole(d),"Repeated post accepted")
	var span:=Span.new(t)
	for line:Array in d.rows.northeast.lower.wires:
		for i in line.size():
			var v:Array=line[i]
			if Vector2(v[0],v[1])==Plan.SHOULDER:span.power_line(line.slice(i-1,i+2))
	check(span.posts.size()==3,"Missing pole or neighbour")
	if span.posts.size()==3:
		var pole:=span.posts[1]
		check(Vector2(pole.x,pole.z)==Plan.SHOULDER,"Collision did not move")
		var n:=0
		var highest:=.0
		for i in range(4,8):
			for p in span.ends:
				if p.distance_to(span.insulators[i])<.001:
					highest=maxf(highest,p.distance_to(span.insulators[i]))
					n+=1
		check(n==8,"Floating overhead cable")
		print("Shoulder ",pole,"  wire ends ",n," largest gap ",highest*1000.," mm")
	var trees:=PackedFloat32Array()
	for file in ["trees","city_trees","avenue_trees"]:
		trees.append_array(FileAccess.get_file_as_bytes("res://data/"+file+".bin").to_float32_array())
	var before:=trees.duplicate()
	var begin:=Time.get_ticks_usec()
	check(Plan.plant(trees,t.world.ground),"Missing original tree")
	print("Moved four trees in ",(Time.get_ticks_usec()-begin)*.001," ms")
	check(not Plan.plant(trees,t.world.ground),"Repeated trees accepted")
	var found:=0
	for i in range(0,trees.size(),6):
		var a:=Vector3(before[i],before[i+2],before[i+3])
		var b:=Vector2(trees[i],trees[i+2])
		if not Plan.VERGES.has(a):continue
		found+=1
		check(Plan.VERGES[a]==b,"Unexpected destination")
		var depth:=t.world.ground(b.x,b.y)-trees[i+1]
		check(absf(depth-(t.world.ground(a.x,a.y)-before[i+1]))<.00001,"Planting depth changed")
		print(a," to ",b," depth ",depth)
		for j in 3:trees[i+j]=before[i+j]
	check(found==4 and trees==before,"Unrelated tree changed")
	var first:Vector3=Plan.VERGES.keys()[0]
	var wrong:=PackedFloat32Array([first.x,0.,first.y,first.z+1.,1.,.0])
	check(not Plan.plant(wrong,t.world.ground),"Wrong species accepted")
	var beds:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_shrubs.json"))
	check(not beds.is_empty(),"Shrub table missing")
	check(not Flora.transplant(trees,t.world.ground,beds+[[0,0.,0.,15,0.,0.]]) and trees==before,"Partial planting")
	check(Flora.transplant(trees,t.world.ground,beds),"Mismatched courtyard roots")
	check(not Flora.transplant(trees,t.world.ground,beds),"Repeated plant change")
	for row:Array in beds:
		var j:=int(row[0])*6
		var bud:=Vector2(trees[j],trees[j+2])
		var old:=Vector2(before[j],before[j+2])
		var depth:=t.world.ground(old.x,old.y)-before[j+1]
		check(absf(depth-(t.world.ground(bud.x,bud.y)-trees[j+1]))<.00002,"Shrub root above ground")
		check(bud==Vector2(row[4],row[5]) and bud!=old,"Shrub still in gate")
		for offset in 3:trees[j+offset]=before[j+offset]
	check(trees==before,"Other vegetation changed")
	print("Moved ",beds.size()," shrubs without changing species, scale or orientation")
	t.world.free()
	t.free()
	print("Verge check, failures ",errors)
	quit(1 if errors else 0)
