extends "res://tests/car_impact.gd"
## --headless --script res://tests/impact_recovery.gd
## Run both the road solver and the real traffic tick. Check that the
## visible car, the solid footprint and the car we board stay together.
const Feedback = preload("res://game/leisure/car_feedback.gd")
const Models = Traffic.Vehicles
var line:Traffic

func prepare_street() -> void:
	line = Traffic.new()
	town.streets = line
	line.host = town
	line.world = ground
	line.lights = ShaderMaterial.new()
	line.parked.resize(Models.SLOT_COUNT)
	var box := BoxMesh.new()
	for i in Models.SLOT_COUNT:
		line.models[i] = box
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = box
		batch.instance_count = 2
		line.batches.append(batch)
	for group:int in Models.BODY+[2]:line.radii[group] = Models.measure(group).w

func tick(step:float,action:=Vector2.ZERO,brake:=false) -> void:
	drive.advance(w,step,action,brake,.0)
	drive.guard_traffic(w,step)
	line.move(step,Town.v2(w.position))

func traffic(shot:String,hz:int) -> void:
	place(21.4 if shot=="rear" else 18.5)
	line.parked_eye = Vector3.INF
	line.lane_space.clear()
	line.decided = 0
	line.accumulator = .13
	var actor:Traffic.Driver
	match shot:
		"front":actor=other(Vector2(.27,-21.5),Vector2.DOWN,7.44)
		"centre":actor=other(Vector2(.0,-19.77),Vector2.DOWN,7.37)
		"rear":actor=other(Vector2(-.221,-11.78),Vector2.UP,5.23)
		"offset":actor=other(Vector2(-2.41,-13.6),Vector2.RIGHT,6.51)
		_:actor=other(Vector2(-3.29,-13.6),Vector2.RIGHT,6.51)
	actor.index = 3
	actor.group = 1
	actor.cruise = actor.v
	actor.trip = Traffic.Trip.new()
	actor.trip.curve.add_point(actor.position-actor.ahead*120.)
	actor.trip.curve.add_point(actor.position+actor.ahead*300.)
	actor.trip.length = actor.trip.curve.get_baked_length()
	actor.s = 120.
	var escaped := false
	var resumed := .0
	var description := "%s %d Hz"%[shot,hz]
	var first_hit := .0
	var last := actor.position
	for i in 9*hz:
		var back := i>=2.25*hz and i<4.2*hz and shot!="rear"
		tick(1./hz,Vector2.DOWN if back else Vector2.ZERO)
		if drive.hit.is_empty():
			last = actor.position
			continue
		if first_hit==.0:first_hit = drive.hit.closing
		var pulse = line.shocks.get(actor)
		var p:Vector2 = pulse.position if pulse else actor.position
		var d:Vector2 = pulse.direction if pulse else actor.ahead
		var delta := p-Town.v2(w.position)
		verify(not Access.overlap(delta,Access.forward(drive.heading),d,actor.half,Access.body_width(actor)),"Overlap "+description)
		verify(p.distance_to(last)<22./hz,"Discontinuous motion "+description)
		last = p
		if back and drive.speed< -1.2:escaped = true
		if i>=hz*5:resumed = maxf(resumed,actor.v)
	verify(first_hit>9. and line.damage.has(actor) and not drive.garage.damage.is_empty(),"Missing contact "+description)
	verify(shot=="rear" or escaped,"Could not reverse away "+description)
	verify(resumed>1. and line.shocks.is_empty(),"No lane recovery "+description)
	print(description," contact %.2f resumed %.2f"%[first_hit,resumed])
	if shot=="offset" and hz==120:actor_handoff(actor)

func actor_handoff(actor:Traffic.Driver) -> void:
	if not line.damage.has(actor):return
	var owned:Dictionary=line.damage[actor]
	# The right and left beams belong to this particular driver. Restoring
	# an undamaged pair should not multiply the attenuation each frame.
	var saved:Vector4=owned.lamps
	owned.lamps=Vector4(1.,.0,.0,.0)
	for i in 2:
		var lamp:=SpotLight3D.new()
		stage.add_child(lamp)
		line.beams.append(lamp)
	line.after_dark=1.
	line.beam_targets.append([4.,actor])
	for i in 2:
		line.point_beams()
		verify(line.beams[1].light_energy<1. and line.beams[0].light_energy>5.,"Impact dimmed the wrong headlight")
	owned.lamps=saved
	actor.v=.0
	var selection:=drive.garage.driver_choice(w,actor)
	var source:=Drive.new()
	source.dimensions(actor.group)
	verify(source.garage.detach(w,source.road,selection),"Could not board the other driver's car")
	verify(not line.damage.has(actor) and source.garage.damage==owned,"Damage lost on driver transfer")
	source.garage.source=source.garage.TRAFFIC
	source.garage.finish=selection.paint
	source.garage.group=actor.group
	source.garage.put(line,selection.at,113.)
	verify(line.has_stall(0) and line.damage.get(0)==owned and source.garage.damage.is_empty(),"Moving to parked damage transfer")

func park(group:int,start:Vector2) -> int:
	var pose := line.aligned(start,Vector2.UP)
	var colour := Color(.16,.29,.48,18.)
	return line.put_stall(-1,pose,group,colour)

func pushed_parking(group:int,hz:int,board:=false) -> void:
	prepare_street()
	place(21.5)
	# A forward push crosses the 42 m parking grid and the 20 m solid
	# grid. Keep a second query at the *old* bumper for the whole test.
	var start := Vector2(4541.9,4200.25)
	w.position = Vector3(start.x,.0,start.y+13.)
	var id := park(group,start)
	var old := line.stalls[id]
	var shape := Traffic.Parking.polygon(old,group)
	var probe := Access.new()
	var at := start+Vector2.DOWN*3.84
	verify(not probe.fixed(w,at,Vector2.UP,.0) and probe.hit_stall==id,"Original bay missing")
	for i in 4*hz:
		tick(1./hz,Vector2.ZERO,i>hz)
		var pos := Town.v2(line.stalls[id].origin)
		var size := line.stall_footprint(group)
		verify(not Access.overlap(pos-Town.v2(w.position),Access.forward(drive.heading),
			Town.v2(line.stalls[id].basis.z).normalized(),size.y,size.x),"Body crossed parked vehicle")
	var shifted := Town.v2(line.stalls[id].origin)
	var key := Vector2i((shifted/line.GRID).floor())
	verify(shifted.distance_to(start)>1. and key!=Vector2i((start/line.GRID).floor()),"Parking movement")
	verify(line.stall_grid.size()==1 and line.stall_grid.get(key,[])==[id],"Wrong bay lookup")
	verify(probe.fixed(w,at,Vector2.UP,.0),"Ghost at old bumper")
	for cell in town.solid:
		verify(not town.solid[cell].has(shape),"Old solid retained")
	verify(not probe.fixed(w,shifted,Vector2.UP,.0) and probe.hit_stall==id,"New pose is not solid")
	verify(line.shocks.is_empty() and line.damage.has(id),"Lost damage after settling")
	verify(line.stall_paint[id]==Color(.16,.29,.48,18.),"Damaged original paint or plate")
	print("Parked ",group," at ",hz," Hz, shift %.2f m"%shifted.distance_to(start))
	if board and line.damage.has(id):takeover(id,shifted)

func takeover(id:int,at:Vector2) -> void:
	var record:Dictionary = line.damage[id]
	var base := line.stall_paint[id]
	var code := Traffic.Damage.draw(base,record)
	verify(code.r<.0 and base.a==code.a,"Plate changed")
	verify(absf(fposmod(-code.r,1.)*2.-base.r)<.0002,"Lost original red component")
	verify(code.g==base.g and code.b==base.b,"Lost original paint")
	var private_code := Traffic.Damage.draw(base,record,true)
	verify(absf(-1.-private_code.g-base.g)<.00001 and private_code.r==code.r,"Damage applied twice to player mesh")
	# Enter a different vehicle after impact. Verify an actual mesh
	# restoration with no replayed sound, impulse or glass fragments.
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/sh/car.gdshader")
	Models.assemble(line.models,line.radii,paint)
	drive = Drive.new()
	w.position = Vector3(at.x-1.6,.0,at.y)
	drive.make(stage,w)
	var feedback := Feedback.new()
	stage.add_child(feedback)
	feedback.setup(w,drive.body)
	drive.feedback = feedback
	for pass_id in 2:
		var picked := drive.garage.stall_choice(line,id)
		if not drive.begin(w,stage,picked):
			verify(false,"Cannot enter displaced vehicle")
			return
		verify(not line.has_stall(id) and not line.damage.has(id),"Duplicate parking slot")
		verify(drive.garage.damage==record and drive.garage.finish==base,"Wrong vehicle restored")
		verify(feedback.marks._fixed.bent and feedback.shocks==0 and feedback.marks._active==0,"Dent transfer")
		verify(drive.hit.is_empty() and drive.speed==.0,"Impulse replayed")
		drive.force_exit(w)
		verify(line.has_stall(id) and line.damage.get(id)==record and drive.garage.damage.is_empty(),"Lost returned damage")

func run() -> void:
	assemble_road()
	w.active = false
	prepare_street()
	for hz in [30,60,120]:
		for shot in ["front","centre","side","rear","offset"]:traffic(shot,hz)
	for group:int in Models.BODY:pushed_parking(group,60)
	pushed_parking(1,30)
	pushed_parking(1,120,true)
	for i in 14:await physics_frame
	stage.free()
	print("Recovery checks ",checks,", failed ",failures)
	quit(1 if failures>0 else 0)
