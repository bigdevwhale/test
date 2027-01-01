extends SceneTree
## --headless --single-threaded-scene --script res://tests/plot_boundaries.gd -- --city
## -- --survey also exports the unpatched collision inputs to tools/plot_boundaries.py.
const FILE := "res://data/plot_boundaries.json"
const REPORT := "res://build/plot_survey.json"

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:assembled.emit()

var checks := 0
var failures := 0
var joins := {}
var lookup := {}

func expect(ok: bool, msg: String) -> void:
	checks+=1
	if ok:return
	if failures<12:push_error(msg)
	failures+=1

func _initialize() -> void:call_deferred("run")

func segment(a: Vector2, b: Vector2, gate := false) -> void:
	var link:=Vector4(a.x,a.y,b.x,b.y)
	expect(a.is_finite() and b.is_finite() and a.distance_to(b)>=.05,"Bad span "+str(link))
	expect(not joins.has(link) and not joins.has(Vector4(b.x,b.y,a.x,a.y)),"Repeated panel "+str(link))
	joins[link]=gate

func catalogue(data: Dictionary) -> void:
	for r: Array in data.fences:
		var p: Array=r[5]
		expect(p.size()>=4 and p.size()%2==0 and r[1]>.5 and r[1]<3.5,"Bad height or path")
		for i in range(0,p.size()-3,2):
			segment(Vector2(p[i],p[i+1]),Vector2(p[i+2],p[i+3]))
	for row: Dictionary in data.gates:
		var f:=Transform3D(Basis(Vector3.UP,-float(row.a)),Vector3(row.x,0,row.z))
		segment(Town.v2(f*Vector3(-row.w*.5,0,0)),Town.v2(f*Vector3(row.w*.5,0,0)),true)
	expect(joins.size()>10000,"Missing boundary data")

func revision_tests(data:Dictionary) -> void:
	var plan:=preload("res://game/streets/plot_plan.gd")
	var local:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var outer:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	var edits:Array=data.get("revisions",[])
	expect(not edits.is_empty(),"No corrections to the street tables")
	if edits.is_empty():return
	# A stale reference in the very last table must leave the entire input
	# untouched. Replaying a good version must then work exactly once.
	var invalid:=edits.duplicate()
	invalid.append([[1,"absent"],"gates",[]])
	expect(not plan.apply(local,outer,invalid),"Unknown lot was accepted")
	expect(plan.apply(local,outer,edits),"Plan did not match the two source files")
	expect(not plan.apply(local,outer,edits),"Applied the same revisions more than once")

func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	catalogue(data)
	var flags:=OS.get_cmdline_user_args()
	if "--survey" not in flags:revision_tests(data)
	if "--city" in flags or "--survey" in flags:
		var g:=Stage.new()
		g.tour=PackedStringArray(["plot_test"])
		g.world.revise_plots="--survey" not in flags
		root.add_child(g)
		await g.assembled
		g.walker.set_process(false)
		g.set_process(false)
		var t: Town=g.town
		for lines: Array in t.lines.values():
			for q: Array in lines:
				var y:=g.walker.world.ground(q[0].x,q[0].y)
				if q[2]>y+1.6 or q[3]<y-.18:continue
				lookup[Vector4(q[0].x,q[0].y,q[1].x,q[1].y)]=true
		for link: Vector4 in joins:
			expect(lookup.has(link),"Missing collision "+str(link))
		if "--survey" not in flags:check_sites(t)
		if "--survey" in flags and failures==0:export_inputs(g)
	print("Plot boundaries ",data.fences.size()," runs, ",data.gates.size()," gates, ",joins.size()," edges, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func check_sites(t: Town) -> void:
	# Two open corners and a wall junction. Probe the actual pedestrian collider.
	for p in [Vector2(792.25,1660.645),Vector2(785.64,1690.675),Vector2(-1169.45,1210.05),Vector2(-922.75,-332.295),Vector2(-956.36,-299.8)]:
		expect(t.push(p).distance_to(p)>.16,"Still open at "+str(p))
	# Keep the approach on Bondarenko and the lane before the house on Khalikova.
	for p in [Vector2(733.74,-196.11),Vector2(2059.6,1475.12),Vector2(2063.23,1477.16)]:
		expect(t.push(p).distance_to(p)<.005,"Through way obstructed at "+str(p))
	expect(not lookup.has(Vector4(2055.96,1473.08,2059.6,1475.12)),"Old Khalikova panel survived")
	# The bend on Shirokaya passes the wall of the house itself. Check all
	# three sides of the garden and the short stub between the gate and wall.
	for p in [Vector2(2202.521,-192.647),Vector2(2216.435,-202.477),
			Vector2(2226.68,-188.847),Vector2(2214.51,-178.42)]:
		expect(t.push(p).distance_to(p)>.18,"Gap on Shirokaya at "+str(p))
	# Walk onto the landing, then stop at the actual gate under the canopy.
	var at:=Vector2(-934.26651,-152.66875)
	expect(t.push(at).distance_to(at)<.005,"Second gate across Lesoparkovaya stairs")
	# Compare the level of the deck, since the ground rises underneath it.
	var level:=t.world.ground(at.x,at.y)+t.lift(at.x,at.y)
	expect(absf(level-float(t.world.d.lesoparkovaya.works.stair[5]))<.002,"Missing upper landing")
	var along:=Vector2(.99834,.05756)
	for side:float in [-1.4,0.,1.4]:
		var previous:=level
		for i in range(1,66):
			var mid:=at+along.orthogonal()*side+along*(i*.1)
			var rise:=t.world.ground(mid.x,mid.y)+t.lift(mid.x,mid.y)
			expect(absf(previous-rise)<.185,"Abrupt change in stair height at "+str(mid))
			previous=rise
	var gate:=Vector2(-935.15436,-152.78572)
	expect(t.push(gate).distance_to(gate)>.21,"Missing black gate on Lesoparkovaya")
	# In these yards the historic street gate is the only one. A second
	# automatic gate used to fence off the path between the house and road.
	for pair:Array in [
		[Vector2(-981.24,252.72),Vector2(-977.8638,254.6377)],
		[Vector2(-986.75,62.98),Vector2(-984.27196,59.54947)],
		[Vector2(3844.11,1824.98),Vector2(3844.51432,1821.00906)],
		[Vector2(-428.57,2552.82),Vector2(-432.79066,2555.4482)]]:
		var frontage:Vector2=pair[0]
		var inside:Vector2=pair[1]
		expect(t.push(frontage).distance_to(frontage)>.2,"Missing original gate at "+str(frontage))
		for j in range(2,11):
			var passage:=frontage.lerp(inside,j*.1)
			expect(t.push(passage).distance_to(passage)<.005,"Second fence at "+str(passage))
	# The street was running through an old frontage and a power pole.
	for p in [Vector2(3701.4,-49.4),Vector2(2973.99,50.89),Vector2(936.875,-216.055),
			Vector2(2261.98,-628.60),Vector2(2147.56,-121.16),Vector2(3227.60,563.99),
			Vector2(3219.57,555.82)]:
		expect(t.push(p).distance_to(p)<.005,"Road obstructed at "+str(p))
	expect(t.push(Vector2(936.093,-215.6515)).distance_to(Vector2(936.093,-215.6515))>.2,
			"Missing recessed gate along Komsomolskaya")

func export_inputs(g: Stage) -> void:
	var t: Town=g.town
	var roots:={}
	for cell in g.flora.trunks.values():
		for v: Vector3 in cell:roots[v]=[v.x,v.y,v.z]
	var blocks:={}
	var rails:=[]
	var parking:=[]
	for i in t.streets.stalls.size():
		var at: Transform3D=t.streets.stalls[i]
		var car_id: int=t.streets.stall_model[i]
		var poly: PackedVector2Array=t.streets.Parking.polygon(at,car_id)
		var shape:=[]
		for p in poly:shape.append([p.x,p.y])
		parking.append(shape)
	for cell in t.solid.values():
		for loop: PackedVector2Array in cell:
			if blocks.has(loop):continue
			var data:=[]
			for p in loop:data.append([p.x,p.y])
			blocks[loop]=data
	for edge: Vector4 in lookup:
		# The offline generator must not see its own output on a repeated build.
		if not joins.has(edge):rails.append([edge.x,edge.y,edge.z,edge.w])
	var report:=REPORT
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("report="):
			report="res://build/"+arg.trim_prefix("report=").validate_filename()
	var file:=FileAccess.open(report,FileAccess.WRITE)
	expect(file!=null,"Cannot write survey")
	if not file:return
	file.store_string(JSON.stringify({"solid":blocks.values(),"rails":rails,"trees":roots.values(),"parking":parking}))
	file.close()
	print(report," ",blocks.size()," blocks ",rails.size()," rails ",roots.size()," trees ",parking.size()," cars")
