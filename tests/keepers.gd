extends SceneTree
## --headless --path . --script res://tests/keepers.gd [-- --full]
## Full also loads actual slope, road and footway data, without spawning a town.
const Keepers = preload("res://game/residents/keepers.gd")
const Pose = preload("res://game/residents/keepers_pose.gd")
const Kit = preload("res://game/residents/keepers_kit.gd")
const Figures = preload("res://game/citizens.gd")
var keepers := Keepers.new()
var models := Figures.new()
var stage := Node3D.new()
var failures := 0
var max_grip := .0
var max_tip := .0
var min_clear := INF
var nearest_arm := ""
var min_head := INF
var worst := ""
var miss := ""
var full := "--full" in OS.get_cmdline_user_args() or "full" in OS.get_cmdline_user_args()
var samples := 0
var residents:Array[Actor] = []
var scenes := Scene.new()
var painters := preload("res://game/residents/painters.gd").new()
var walks:Array = []
var relief:World
var player := {"world":Pavement.new(),"position":Vector3(8000,75,8000)}


class Actor:
	extends "res://game/residents/person.gd"
	var anchor := Vector2.ZERO
	var entrance := Vector2.ZERO
	var home := .0
	var activity := "keeper"
	var target_place := Vector2.ZERO


class Scene:
	extends "res://game/residents/places.gd"
	var closed := false
	func room(p,q:Vector2,a,allow_road:=false) -> bool:
		return not closed and super.room(p,q,a,allow_road)


class Pavement:
	var city := {}
	var core := Image.new()
	var outer := Image.new()
	func _init() -> void:
		core.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/splat1.bin"))
		outer.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/city_splat1.bin"))
	func on(x:float,z:float) -> Color:
		if x< -1100. or x>=1500. or z< -1250. or z>=950.:
			return outer.get_pixel(int((x+3100.)*.5),int((z+1850.)*.5))
		return core.get_pixel(int(x+1100.),int(z+1250.))


func _initialize() -> void:
	call_deferred("test")


func check(ok:bool,what:String) -> void:
	if ok:return
	if failures<8:push_error(what)
	failures+=1


func load_terrain() -> void:
	relief = World.new()
	stage.add_child(relief)
	relief.nx = 1301
	relief.nz = 1101
	relief.h = FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	relief.outer_h = FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	player.world.city = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	var raw:Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/footways.json"))
	for row:Dictionary in raw:
		var curve := Curve2D.new()
		for q:Array in row.p:curve.add_point(Vector2(q[0],q[1]))
		walks.append({"curve":curve,"double":row.side})
	scenes.streets(self)


func height(q:Vector2) -> float:
	if relief:return relief.ground(q.x,q.y)
	return .023*q.x-.017*q.y
func passable(q:Vector2,y:float) -> bool:return absf(height(q)-y)<.12


func neighbour(q:Vector2,face:Vector2,role:String,kind:int,dye:int,weight:float) -> Actor:
	var a := Actor.new()
	a.anchor = q
	a.xz = q
	a.kind = kind
	a.dye = dye
	a.priority = weight
	a.size = .97+.013*(residents.size()%5)
	a.facing = face
	a.identify(900+residents.size(),role,models,.394)
	residents.append(a)
	return a


func working_arm(slot:int) -> Vector3:
	var m = models.motion
	var source:Vector3 = m.joints[m.bind+slot]
	var at := Vector3.ZERO
	for index in 3:
		var r:Color = m.states.get_pixel(3+slot*3+index,m.row)
		at[index] = Vector3(r.r,r.g,r.b).dot(source)+r.a
	return at/m.stature


func debris(kit:Kit,pose:Pose) -> void:
	var field := kit.ground
	var elapsed := pose.elapsed
	var cycle := pose.cycle
	pose.elapsed = .0
	pose.cycle = 0
	pose.motion({},.0)
	field.move(pose)
	var begin := field.settle_piece(0,pose.progress,.0,.0).origin
	pose.elapsed = pose.duration*.61
	pose.motion({},.0)
	field.move(pose)
	var end := field.settle_piece(0,pose.progress,.0,.0).origin
	check(begin.distance_to(end)>.1,"A stroke did not move loose debris")
	check(end.distance_to(field.heaps[0])<.001,"Debris did not reach the heap")
	var pending := field.settle_piece(4,pose.progress,.0,.0).origin
	check(pending.distance_to(field.origins[4])<.001,"The last row moved too early")
	pose.elapsed = pose.duration*Pose.PASSES+.07
	pose.motion({},.0)
	field.move(pose)
	check(field.settle_piece(4,pose.progress,.0,.0).origin.distance_to(field.heaps[4])<.001,"Last row missed the heap")
	pose.elapsed = elapsed
	pose.cycle = cycle
	pose.motion({},.0)
	field.move(pose)


func trial(a:Actor,pose:Pose,layer:int) -> void:
	keepers.cover = 1. if layer==2 else .0
	models.winter = keepers.cover
	models.cool = .0 if layer==0 else 1.
	pose.season(keepers.cover)
	pose.interruption = .0
	pose.attention = .0
	var span := pose.duration*Pose.PASSES+pose.pause
	var frames := 164 if full else 124
	for i in frames:
		pose.elapsed = span*i/124.
		pose.attention = smoothstep(97.,119.,float(i))
		var style := {"gaze":.38,"pitch":.09}
		a.body_yaw = .12*pose.attention
		if i>=124:
			# Pause and turn in the middle of lifting each load. This is
			# where the low hand reaches furthest across the body.
			var j := i-124
			var side := 1. if j%2==0 else -1.
			pose.elapsed = pose.duration*(floorf(j*.125)+(.714 if layer==2 else .837))
			pose.attention = .33333333*floorf((j%8)*.5)
			style.gaze = .908*side
			a.body_yaw = .12*side
		pose.clock = pose.elapsed
		models.reset()
		keepers.draw(self,a,style,4.,.016)
		var location := Vector3(a.xz.x,a.y+.006,a.xz.y)
		models.draw(location,a.look+a.body_yaw,.0,a.kind,a.dye,a.size,.0,.0,i%3,false,a.get_instance_id(),style)
		check(style.has("contact_l") and style.has("contact_r"),"No two-handed grip")
		if not style.has("contact_l") or not style.has("contact_r"):return
		var point := pose.socket(style,a.body_yaw)
		max_grip = maxf(max_grip,maxf(style.contact_l.distance_to(style.trade_l),style.contact_r.distance_to(style.trade_r)))
		if point.distance_to(pose.head)>max_tip:
			miss="kind %d layer %d phase %.3f point %s right %s"%[a.kind,layer,pose.elapsed/pose.duration,point,pose.lower]
			max_tip = point.distance_to(pose.head)
		check(point.is_finite() and pose.upper_slide>pose.lower_slide+.167,"Hands crossed the tool")
		for arm:int in [0,3]:
			var elbow := working_arm(arm+1)
			var wrist := working_arm(arm+2)
			for segment in 5:
				var p := elbow.lerp(wrist,segment*.25)
				var radial := Vector2(p.x*.794,p.z-.026).length()
				if radial<min_clear:
					min_clear = radial
					nearest_arm = "kind %d layer %d frame %d arm %d sample %d"%[a.kind,layer,i,arm,segment]
		var m = models.motion
		var pivot:Vector3 = Vector3.UP*style.keeper_torso.z/pose.height
		var face:Vector3 = m.carried(4,m.joints[m.bind+7])/pose.height+Vector3(.0,.069,.056)
		var rot := Basis(Vector3.UP,float(style.twist))*Basis(Vector3.RIGHT,float(style.lean))
		var centre := Basis(Vector3.UP,a.body_yaw)*(pivot+rot*(face-pivot))
		var tip := pose.head+pose.shaft*Pose.HANDLE
		var space := Geometry3D.get_closest_point_to_segment(centre,pose.upper,tip).distance_to(centre)
		if space<min_head:
			min_head=space
			worst="kind %d layer %d phase %.3f point %s face %s"%[a.kind,layer,pose.elapsed/pose.duration,tip,centre]
		samples+=1
		if i<3 or i in [51,113] or i==frames-1:
			models.show()
			keepers.finish()
			var kit:Kit = keepers.active[a.uid]
			check(kit.vest.visible and kit.vest.multimesh.mesh!=null,"Missing safety vest")
			check(kit.winter==(layer==2) and kit.edge.visible,"Incorrect seasonal tool")
			var pole := kit.pole.transform
			var body := Basis(Vector3.UP,a.body_yaw)
			for key in ["contact_l","contact_r"]:
				var hand:Vector3 = body*style[key]/pose.height
				var distance := (hand-pole.origin).slide(pole.basis.y).length()
				check(distance<.001,"Shaft misses a palm")
			check(kit.ground.pieces.instance_count>=50,"No visible material to collect")
			check(absf(kit.position.y-a.y-.006)<.001,"The tool and worker stand on different surfaces")
			if i==0:debris(kit,pose)
			if i==frames-1:
				kit.offer({},.0,4.)
				kit.attach(pose,keepers.vests)
				check(not kit.vest.visible and not kit.edge.visible,"Gloves still drawn without an arm solution")
	pose.attention = .0


func test() -> void:
	root.add_child(stage)
	if full:load_terrain()
	models.build(stage)
	keepers.build(self)
	check(keepers.catalog.size()==Keepers.SITES.size(),"Missing crew")
	var strip := keepers.sites.STRIDE
	check(keepers.sites.bytes.size()==2*strip*strip*Keepers.SITES.size(),"Incomplete terrain patches")
	var test_pose := Pose.new(0,1.748)
	for value:float in [.0,.127,.129,.117,.084,.08]:
		test_pose.season(value)
		check(test_pose.snow==(value in [.129,.117,.084]),"Weather hysteresis lost")

	scenes.closed = true
	check(not keepers.check(self,residents[0]),"A blocked site was accepted")
	scenes.closed = false
	var studied := {}
	for a:Actor in residents:
		check(keepers.check(self,a),"Pavement missing near "+keepers.info(a.uid).title)
		if not keepers.locations.has(a.uid):continue
		if full:print("Site ",keepers.owners[a.uid]," ",a.xz," to ",a.target_place," snow ",keepers.work[a.uid].buried)
		if not full and studied.has(a.kind):continue
		studied[a.kind] = true
		var pose:Pose = keepers.work[a.uid]
		for season in 3:trial(a,pose,season)
		var time := pose.elapsed
		var point := a.target_place
		player.position = Vector3(point.x,a.y,point.y)
		for i in 16:keepers.update(self,a,.046)
		check(pose.attention>.99 and absf(time-pose.elapsed)<.001,"Tool was not withdrawn for a passer-by")
		player.position = Vector3(8000,75,8000)
		for i in 19:keepers.update(self,a,.046)
		time = pose.elapsed
		a.react("nod",1.3,a.anchor+a.facing,.9)
		for i in 15:keepers.update(self,a,.046)
		check(pose.attention>.99 and absf(time-pose.elapsed)<.001,"A greeting must interrupt the stroke")
		a.clear_attention()
		for i in 19:keepers.update(self,a,.046)
		check(pose.attention<.001 and pose.elapsed!=time,"Work did not resume")
		keepers.finish()
		check(keepers.active.is_empty(),"Invisible tools left behind")
	check(min_head>.127,"The end of the handle hits the face")
	check(min_clear>.141,"A forearm passes through the torso")
	check(max_grip<.005 and max_tip<.016,"Working pose exceeds arm reach")
	check(studied.size()==9,"Incomplete selection of body types")
	if max_tip>.001:print("Worst miss ",miss)
	print("Closest handle to face %.1f mm "%(min_head*1000.),worst)
	print("Closest bent forearm %.1f mm "%(min_clear*1000.),nearest_arm)
	print("Keepers ",residents.size()," sites, ",studied.size()," workers, ",samples," poses, max grip %.3f mm, contact %.3f mm, %d failures"%[1000.*max_grip,1000.*max_tip,failures])
	keepers.reset()
	stage.queue_free()
	await process_frame
	quit(1 if failures else 0)
