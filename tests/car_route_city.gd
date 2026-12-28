extends SceneTree
## --headless --path . --script res://tests/car_route_city.gd -- --city
## Real wheel heights and body clearance on the surveyed approaches. The
## standalone tests/car_route.gd exercises routing with no scene loaded.
const Route = preload("res://game/leisure/car_route.gd")
const Contacts = preload("res://game/leisure/car_contacts.gd")
const START := Vector2(45.98,-1.28)
const STREETS := ["Луговая улица","Сиреневая улица","улица Подгорье","улица Энергетиков"]
const RADIUS := 5.1 # above the 2.646 / tan(.558) minimum wheel turning radius
const STEP := .32

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:
		assembled.emit()


var failures := 0
var samples := 0
var length := .0
var nav := Route.new()
var contacts := Contacts.new()
var driver := {"active":true,"heading":-PI*.5}
var w:Walker


func _initialize() -> void:
	call_deferred("run")


func check(ok:bool,msg:String) -> void:
	if ok:return
	if failures<12:push_error(msg)
	failures+=1


# Follow each bend as a circular arc tangent to both adjoining segments.
# Checking straight lines alone would miss a wheel cutting across a verge.
func rounded(line:PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array([line[0]])
	for i in range(1,line.size()-1):
		var q := line[i]
		var incoming := line[i-1].direction_to(q)
		var outgoing := q.direction_to(line[i+1])
		var turn := incoming.angle_to(outgoing)
		if absf(turn)<.006:
			pts.append(q)
			continue
		var reach := RADIUS*tan(absf(turn)*.5)
		var room := .49*minf(q.distance_to(line[i-1]),q.distance_to(line[i+1]))
		check(reach<room,"Turn radius at %s needs %.1f m, available %.1f m"%[q,reach,room])
		if reach>=room:
			pts.append(q)
			continue
		var entry := q-incoming*reach
		var centre := entry+Contacts.right(incoming)*signf(turn)*RADIUS
		var steps := ceili(RADIUS*absf(turn)/STEP)
		for j in steps+1:pts.append(centre+(entry-centre).rotated(turn*j/steps))
	pts.append(line[-1])
	return pts


func drive(label:String,line:PackedVector2Array) -> void:
	var begin := samples
	var metres := length
	# Probe the whole body at the centre and on either side of the steering
	# line. Keep each suspension track's height independent on a slope.
	var heights := PackedFloat32Array()
	var offsets := PackedFloat32Array([0.,-.24,.24,-.48,.48])
	for offset in offsets:
		var q := line[0]+Contacts.right(line[0].direction_to(line[1]))*offset
		heights.append(w.world.ground(q.x,q.y))
	var blocked := 0
	var steep := 0
	var pitch := .0
	var roll := .0
	var prev := line[0]
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		if a.distance_squared_to(b)<.00001:continue
		var d := a.direction_to(b)
		var side := Contacts.right(d)
		var steps := ceili(a.distance_to(b)/STEP)
		for j in range(1,steps+1):
			var centre := a.lerp(b,float(j)/steps)
			length+=prev.distance_to(centre)
			prev=centre
			for k in offsets.size():
				var q := centre+side*offsets[k]
				samples+=1
				if not contacts.terrain(w,q,d,heights[k]):
					if steep<3:print("Terrain ",label," ",q," heading ",d," shift ",offsets[k])
					steep+=1
					heights[k]=w.world.ground(q.x,q.y)
					continue
				heights[k]=contacts.elevation
				pitch=maxf(pitch,absf(contacts.pitch))
				roll=maxf(roll,absf(contacts.camber))
				if not contacts.fixed(w,q,d,heights[k]):
					if blocked<3:print("Body ",label," ",q," heading ",d," shift ",offsets[k])
					blocked+=1
	check(steep==0 and blocked==0,"%s terrain %d, body %d"%[label,steep,blocked])
	print("%s %.1f m, %d poses, peak pitch %.2f°, roll %.2f°"%[label,length-metres,samples-begin,rad_to_deg(pitch),rad_to_deg(roll)])


func review(title:String,target:Vector2,start:=START) -> void:
	w.position=Vector3(start.x,w.world.ground(start.x,start.y),start.y)
	nav.clear()
	nav.tick(.2,w,driver,title,target)
	check(nav.state=="road" and nav.walk<8.,"%s, %s, walk %.1f"%[title,nav.reason,nav.walk])
	if nav.state!="road":return
	var line := nav.path.duplicate()
	if start==START:
		# Include the approach from the last street west of both corrections.
		var first := 0
		while first<line.size() and line[first].x<3100.:first+=1
		line=line.slice(maxi(0,first-1))
	check(line.size()>3,title+" is missing a road approach")
	if line.size()<=3:return
	var pts := rounded(line)
	drive(title,pts)
	pts.reverse()
	drive(title+" обратно",pts)


# Use the actual C entry path, including the shared graph, pedestrian grid,
# traffic, foliage and the first few metres of wheel travel.
func enter(g:Stage,label:String,at:Vector2,sight:Vector2) -> void:
	var car:=g.outing.drive
	w.position=Vector3(at.x,w.world.ground(at.x,at.y),at.y)
	w.yaw=atan2(-sight.x,-sight.y)
	var ready:=car.begin(w,g.outing)
	check(ready,"No safe car start near "+label)
	if not ready:return
	var p:=Town.v2(w.position)
	var heading:=Contacts.forward(car.heading)
	var span:=p.distance_to(at)
	if label=="Ленина":
		check(span<55. and heading.dot(Vector2(-.68,.73))>.99,"Against traffic on Ленина")
	else:
		check(span<14.,"Distant car start %.1f m on %s"%[span,label])
		var edge:=nav._net.start_edge(p,heading)
		check(edge>=0,"Not on road "+label)
		if edge>=0:
			var row:=nav._net.streets[edge]
			check(nav._net.components[int(row.x)]==0,"Disconnected start "+label)
	for i in 42:
		car.advance(w,.05,Vector2.UP,false,.0)
		if car.blocked or car.travelled>=1.1:break
	check(not car.blocked and car.travelled>=1.1,"C start blocked on "+label)
	print("Car start ",label," at ",p," heading ",heading,", %.1f m from pin"%span)
	car.force_exit(w)


func run() -> void:
	if "--city" not in OS.get_cmdline_user_args():
		print("Supply -- --city for the loaded city and wheel test")
		quit()
		return
	var g := Stage.new()
	g.tour=PackedStringArray(["car_route_city"])
	root.add_child(g)
	await g.assembled
	w=g.walker
	w.set_process(false)
	nav.setup(w)
	var marks:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/streets.json"))
	check(g.outing.drive.road.network==g.outing.route._net,"Car starts need the navigation graph")
	enter(g,"Ленина",Vector2(-8.19,566.52),Vector2(.68,-.73))
	for title:String in STREETS:
		var p:Array=marks[title]
		enter(g,title,Vector2(p[0],p[1]),Vector2.RIGHT)
		enter(g,title,Vector2(p[0],p[1]),Vector2.LEFT)
		review(title,Vector2(p[0],p[1]))
	review("Колхозная",Vector2(3354.5,235.5),Vector2(3055.,357.))
	print("Route clearance %.1f m, %d poses, %d failures"%[length,samples,failures])
	quit(1 if failures else 0)

