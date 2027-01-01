extends SceneTree
## Survey the street face and top of each candidate from fixed camera poses.
## Godot --path . --single-threaded-scene --script res://tests/fence_visual.gd -- city prefix=study [only=wide,sufi]
## The -- geometry checks run headless on a few live street profiles without a city build.
const DIR:="res://build/novellas/fence_visual/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var w:Walker
var prefix:="study"
var args:=OS.get_cmdline_user_args()
var shots:=0
var failed:=0
var checks:=0
func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	push_error(what)

func test_gate(town:Town,builder,width:float)->void:
	var gate:={"x":2751.63,"z":1335.63,"a":.115,"w":width,"h":1.4,"c":"5b3a30","post":"4a332c","kind":"sheet"}
	var center:=Vector2(gate.x,gate.z)
	var end:=Vector2.from_angle(gate.a)*width*.5
	var single:=width<1.6
	town.lines.clear()
	town.parts.clear()
	builder.leaves(gate)
	expect(not town.lines.is_empty(),"Missing gate collision")
	for cell:Array in town.lines.values():
		expect(cell.size()==1 and cell[0][0].distance_to(center-end)<.002 and cell[0][1].distance_to(center+end)<.002,"Gate collision split or misplaced")
	var count:=0
	for key:String in town.parts:
		if not key.begins_with("yard_fence|"):continue
		var part:Town.Batch=town.parts[key]
		for i in range(0,part.v.size(),4):
			# Pair of leaves uses a shader cut at 5 cm, single wicket uses its actual hem.
			var fraction:=0. if single else .15/(.1+float(gate.h))
			var left:=part.v[i].lerp(part.v[i+3],fraction)
			var right:=part.v[i+1].lerp(part.v[i+2],fraction)
			for j in 17:
				var foot:=left.lerp(right,j/16.)
				var height:float=foot.y-builder.frontage_y(foot)
				expect(height>-.01 and height<.15,"Leaf no longer follows grade")
			count+=1
	expect(count==(1 if single else 2),"Pedestrian and vehicle gate leaves")

func test_row(town:Town,builder)->void:
	var row:={"rect":[2592.1,1094.,50.,6.5,2.394],"h":2.7,"wall":"a39d90","fabric":"brickw","door":"5f5a50","top":"6e6a62","kind":"flat","bays":10}
	town.parts.clear()
	town.solid.clear()
	town.lines.clear()
	builder.lock_box(row)
	var count:=0
	var top:=-INF
	var low:=INF
	for key:String in town.parts:
		if not key.begins_with("yard_fence|"):continue
		var part:Town.Batch=town.parts[key]
		for i in range(0,part.v.size(),4):
			var a:=part.v[i]
			var b:=part.v[i+1]
			top=maxf(top,a.y)
			low=minf(low,a.y)
			expect(absf(a.y-b.y)<.001 and absf(a.distance_to(b)-3.1)<.002,"Garage door warped")
			var closest:=INF
			for j in 25:
				var foot:=a.lerp(b,j/24.)
				closest=minf(closest,foot.y-builder.frontage_y(foot))
			expect(closest>-.015 and closest<.079,"Jamb below grade or floating")
			count+=1
	expect(count==row.bays and top-low>1.,"Row must step with the grade")
	var samples:={}
	var f:Transform3D=builder.frame_of(row.rect,0.)
	var peak:=.0
	for z:float in [.36,.49,.61]:
		var prev:=.0
		for i in range(-500,501):
			var p:=Town.v2(f*Vector3(i*.05,0,3.25+z))
			var h:=town.lift(p.x,p.y)
			peak=maxf(peak,h)
			expect(absf(h-prev)<.055,"Abrupt step across driveway")
			if h>.001:samples[p]=h
			prev=h
	expect(peak>.1,"No raised concrete driveway")
	var footprint:=town.solid.hash()
	town.parts.clear()
	town.floor_cells.clear()
	town.solid.clear()
	town.restoring=true
	builder.lock_box(row)
	expect(town.parts.is_empty() and footprint==town.solid.hash(),"Restoring should only rebuild collision surfaces")
	for p:Vector2 in samples:
		expect(absf(town.lift(p.x,p.y)-samples[p])<.001,"Driveway height changed after restore")

func test_stairway(town:Town)->void:
	# Lesoparkovaya has two handrails and a gate at the landing.
	var builder:=preload("res://game/streets/lesoparkovaya.gd").new(town)
	var r:=[-931.76,-152.59,3.4,7.2,-1.5132,28.15]
	var f:=builder.on_ground(r,3.8)
	var rails:=0
	for restored in [false,true]:
		town.restoring=restored
		town.parts.clear()
		town.lines.clear()
		town.solid.clear()
		town.floor_cells.clear()
		town.decks.clear()
		builder.stairway(r)
		expect(town.parts.is_empty()==restored,"Stairs mesh on restore")
		expect(town.lines.get(Vector2i(-47,-8),[]).size()==3,"Missing handrail or duplicate gate")
		if not restored:rails=town.lines.hash()
		else:expect(rails==town.lines.hash(),"Changed stair rails on restore")
		for i in 17:
			var x:=-1.38+2.76*i/16.
			for j in 59:
				var q:=Town.v2(f*Vector3(x,0,3.6-j*.1))
				expect(q.distance_to(town.push(q,27.))<.001,"Blocked stairs below landing")
			var gate:=Town.v2(f*Vector3(x,0,-3.35))
			var push:=town.push(gate,28.15)-gate
			expect(push.dot(Town.v2(f.basis.z))>.28,"Can enter the black gate through the landing")
		for side:int in [-1,1]:
			for j in 68:
				var rail:=Town.v2(f*Vector3(side*1.77,0,3.5-j*.1))
				var push:=town.push(rail,28.)-rail
				expect(push.dot(-side*Town.v2(f.basis.x))>.26,"Can cross a stair handrail")

func geometry()->void:
	var source:=DIR+"stage/lab/game/" if args.has("candidate") else "res://game/"
	var town:Town=load(source+"town.gd").new()
	var world:=World.new()
	town.world=world
	world.nx=1301
	world.nz=1101
	world.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	world.outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	var builder=load(source+"streets/private_plots.gd").new(town)
	for width:float in [1.15,1.35,3.4]:test_gate(town,builder,width)
	var x:=400.
	var z:=2364.
	var y:=world.ground(x,z)
	var f:=Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	town.add_deck(f,4.2,3.,y+.46)
	town.add_deck(f,6.,8.,y+4.,true)
	var seat:PackedVector3Array=builder.gate_seat(f*Vector3(-1.6,0,0),f*Vector3(1.6,0,0))
	for p:Vector3 in seat:expect(absf(p.y-y-.46)<.002,"Missed paving or snapped to overhead path")
	expect(absf(builder.bay_level(f,2.95)-y-.497)<.002,"Paved sill")
	town.floor_cells.clear()
	town.parts.clear()
	town.lines.clear()
	builder.run(["rail",1.3,"a9adad","7d8184",1,[397.9,2366.36,396.65,2371.77,395.4,2377.17]])
	var points:=0
	for part:Town.Batch in town.parts.values():points+=part.v.size()
	expect(points>200 and not town.lines.is_empty(),"Missing rail span between the posts")
	test_row(town,builder)
	test_stairway(town)
	town.free()
	world.free()
	print("Fence geometry ",checks," checks, ",failed," failed")
	quit(1 if failed>0 else 0)

func shoot(id:String,v:Dictionary,overhead:bool)->void:
	var x:float=v.camera[0]
	var z:float=v.camera[1]
	var at:=Vector3(float(v.aim[0]),0.,float(v.aim[1]))
	at.y=g.world.ground(at.x,at.z)
	expect(absf(at.y-v.height)<.005,id+" ground estimate mismatch")
	at.y+=float(v.rise)
	var pos:=Vector3(x,g.world.ground(x,z)+float(v.elevation),z)
	if overhead:
		pos.y=at.y+10.2
		pos.x+=(x-at.x)*.46
		pos.z+=(z-at.z)*.46
		id+="_up"
	var aim:=Transform3D(Basis.IDENTITY,pos).looking_at(at)
	w.put(x,z,aim.basis.get_euler().y,aim.basis.get_euler().x)
	w.cam.fov=57 if not overhead else 54
	w.cam.global_transform=aim
	for i in (12 if not shots else (5 if overhead else 8)):await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_jpg(DIR+prefix+"_"+id+".jpg",.982)==OK,id+" capture")
	shots+=1
	print(id,"   eye ",pos,"   target ",at,"   ground ",snappedf(at.y-float(v.rise),.001))

func decks()->void:
	var file:="active_fixtures.json" if args.has("active") else "fixtures.json"
	var fixtures:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+file))
	var lifts:=[]
	var count:=0
	var n:=0
	for key in ["garages","gates"]:
		for item:Dictionary in fixtures[key]:
			var r:Dictionary=item.g
			var shape:Array=r.rect if key=="garages" else [r.x,r.z,r.w,.0,r.a]
			var center:=Vector2(shape[0],shape[1])
			var axis:=Vector2.from_angle(shape[4])
			var normal:=-axis.orthogonal()
			var peak:=.0
			var on_edge:=.0
			var samples:Array=[-.42,-.22,-.06,.0,.06,.22,.42,.9,1.5] if key=="gates" else [.0,.06,.3,.9,1.5]
			for i in 11:
				for z:float in samples:
					var v:=center+axis*(float(shape[2])*(i*.1-.5))+normal*(float(shape[3])*.5+z)
					var floor_y:=g.world.ground(v.x,v.y)
					var rise:=g.town.lift(v.x,v.y,floor_y)
					peak=maxf(peak,rise)
					if absf(z)<.08:on_edge=maxf(on_edge,rise)
					n+=1
					if rise>.01:count+=1
			if peak>.01:lifts.append({"area":item.area,"shape":shape,"peak":peak,"edge":on_edge,"kind":key})
	print("Paved driveways ",lifts.size()," raised ",count,"/",n)
	var report:=FileAccess.open(DIR+prefix+"_lifts.json",FileAccess.WRITE)
	report.store_string(JSON.stringify(lifts,"  "))

func run()->void:
	if args.has("geometry"):
		geometry()
		return
	if not args.has("city") or DisplayServer.get_name()=="headless":
		print("Fence views require city and a graphical renderer")
		quit()
		return
	var cases:=PackedStringArray()
	var manifest:=""
	var hour:=15.72
	for option:String in args:
		if option.begins_with("prefix="):prefix=option.trim_prefix("prefix=").validate_filename()
		elif option.begins_with("only="):cases=option.trim_prefix("only=").split(",")
		elif option.begins_with("manifest="):manifest=option.trim_prefix("manifest=").validate_filename()
		elif option.begins_with("hour="):hour=option.trim_prefix("hour=").to_float()
	DirAccess.make_dir_recursive_absolute(DIR)
	var path:="res://tests/fence_views.json" if manifest.is_empty() else DIR+manifest+".json"
	var views=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not views is Dictionary:
		push_error("Missing or malformed view manifest")
		quit(1)
		return
	g=Stage.new()
	g.tour.append("test_fence_visual")
	root.add_child(g)
	await g.assembled
	w=g.walker
	g.hud.root.hide()
	g.hud.black.hide()
	g.pause(true)
	g.quality(1)
	w.suspended=true
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(hour,true)
	await process_frame
	if args.has("decks"):decks()
	for label:String in views:
		if not cases.is_empty() and not label in cases:continue
		if not args.has("above"):await shoot(label,views[label],false)
		if not args.has("street"):await shoot(label,views[label],true)
	expect(shots>0,"No views selected")
	print("Fence views ",shots,", failed ",failed)
	g.queue_free()
	for k in 6:await process_frame
	quit(1 if failed>0 else 0)
