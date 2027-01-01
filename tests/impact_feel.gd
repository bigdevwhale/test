extends "res://tests/impact_feel_studio.gd"
## --script res://tests/impact_feel.gd   (isolated road, no save or city)
## Headless checks the CPU buffers. Vulkan additionally reads back the
## resulting player mesh and compares it against its cockpit counterpart.
const Crush=preload("res://game/leisure/car_crush.gd")
var gpu:=false
var previous:WeakRef
var prior_mesh:WeakRef
var prior_patch:WeakRef
var peak:=0
var transfers:=0

func raw(mesh:ArrayMesh)->PackedByteArray:
	return RenderingServer.mesh_get_surface(mesh.get_rid(),0).vertex_data

func current(part:Crush)->void:
	if gpu:
		verify(raw(part.outside)==part.dirty,"Exterior upload did not reach GPU")
		verify(raw(part.inside)==part.dirty,"Cockpit damage differs from exterior")

func resting()->void:
	var frame:=Transform3D.IDENTITY
	verify(feedback.passenger().is_zero_approx(),"Seat not at rest")
	verify(feedback.body(frame)==frame and feedback.camera(frame,true)==frame,"Camera not at rest")
	verify(feedback.ring_id=="" and feedback.grinding==.0,"Pending sound after reset")

func dynamic()->void:
	var ref:=Transform3D.IDENTITY
	var kick:=.0
	for rate:int in [120,60,30,24]:
		feedback.reset()
		var dt:=1./rate
		contact_event(Vector2(.0,1.),13.)
		feedback.tick(drive,dt)
		verify(feedback.ring_id=="bodywork","Heavy impact had no delayed bodywork")
		var onset_channel:=feedback.channel
		var onset_count:=feedback.shocks
		var high:=.0
		var return_stroke:=false
		for i in rate:
			feedback.tick(drive,dt)
			var view:=feedback.camera(ref,true)
			high=maxf(high,view.origin.length())
			if i<4:verify(view.origin.z<.02,"Wrong initial direction")
			return_stroke=return_stroke or feedback.pitch>.002
		verify(return_stroke,"Suspension did not rebound")
		verify(feedback.shocks==onset_count and feedback.channel==(onset_channel+1)%feedback.sources.size(),"Duplicated impact voice")
		verify(feedback.ring_id=="","Delayed sound stuck")
		if kick>.0:verify(absf(kick-high)<.01,"Display rate changed impact response")
		else:kick=high
		for i in rate:feedback.tick(drive,dt)
		resting()
	# Same speed, very different momentum transfer. The tap should
	# not move the camera like a truck or crush an untouched bumper.
	feedback.reset()
	contact_event(Vector2(.0,1.),13.)
	drive.hit.impulse=Vector2.DOWN*724.
	drive.hit.loss=140.
	feedback.tick(drive,1./60.)
	var low:=feedback.energy
	verify(feedback.ring_id!="bodywork" and not feedback.marks._fixed.bent,"Light tap dented the car")
	feedback.reset()
	contact_event(Vector2(.0,1.),13.)
	feedback.tick(drive,1./60.)
	verify(feedback.energy>low*1.85,"Camera insensitive to exchanged momentum")
	var before:=feedback.camera(ref,true)
	contact_event(Vector2(.0,-1.),13.)
	feedback.tick(drive,.0001)
	verify(before.origin.distance_to(feedback.camera(ref,true).origin)<.0006,"Second hit snapped the camera")
	for n in 14:
		contact_event(Vector2.RIGHT if n%2 else Vector2.LEFT,18.)
		feedback.tick(drive,.04)
		verify(feedback.passenger().length()<.09 and feedback.camera(ref,true).origin.length()<.1,"Too much repeat kick")
	feedback.reset()
	resting()
	# A grazing swipe drags paint without imposing a large normal impulse.
	contact_event(Vector2(-1.,.07),.97,12.)
	feedback.tick(drive,1./60.)
	verify(feedback.marks._moving.visible and not feedback.marks._door.bent,"Swipe should scuff the door")
	verify(feedback.grinding>.0 and feedback.rub.stream==feedback.effects.barrier,"Missing metal rub")
	verify(feedback.ring_id=="" and feedback.energy<.1,"Grazing contact sounded like a crash")
	drive.contact.scrape=.0
	for i in 100:feedback.tick(drive,1./60.)
	verify(not feedback.rub.playing,"Metal loop left playing")
	resting()

func ownership()->void:
	chassis(0)
	impact(Vector2(-1.,.07),12.8,8.5)
	var marks:=feedback.marks
	var door:=marks._moving
	verify(door.visible and door.mesh and marks._door.bent,"Missing door scrape")
	var old:=door.mesh
	var old_pos:=door.global_transform
	drive.body.door(.8)
	verify(door.global_transform!=old_pos and door.get_parent()==drive.body.panel,"Paint left on the closed side")
	drive.body.door(.0)
	drive.cycle_camera(w)
	current(marks._door)
	verify(drive.stop(w) and drive.parked,"Stop failed")
	verify(door.visible and door.mesh==old and marks._door.bent,"Parking erased damage")
	resting()
	verify(drive.begin(w,stage) and drive.active,"Re-entry failed")
	verify(door.mesh==old and marks._door.bent,"Re-entry lost the dent")
	drive.force_exit(w)
	w.position=Vector3(1.,.0,.0)
	enter()
	verify(door.mesh==null and not marks._door.bent,"New vehicle of same type inherited damage")
	current(marks._door)

func transfer(group:int)->void:
	chassis(group)
	contact_event(Vector2(-1.,.04),13.,7.)
	var hit:=drive.hit.duplicate()
	hit.erase("point")
	hit.erase("velocity")
	hit.erase("other_velocity")
	hit.erase("other_delta")
	hit.erase("other_mass")
	hit.erase("spin")
	drive.contact.reset()
	var count:=feedback.shocks
	var channel:=feedback.channel
	var marks:=feedback.marks
	feedback.restore_mark(hit)
	verify(marks._moving.visible and marks._door.bent,"Second vehicle lost its paint")
	verify(marks._patches.size()==1 and marks._active==0,"Transfer emitted debris")
	verify(feedback.shocks==count and feedback.channel==channel and feedback.serial<0,"Transfer replayed an impact")
	verify(not feedback.cabin.playing and not feedback.rub.playing,"Transfer played sound")
	for source in feedback.sources:verify(not source.playing,"Transfer played spatial sound")
	var buffer:=marks._door.dirty
	resting()
	feedback.reset()
	hit.erase("other_paint")
	feedback.restore_mark(hit)
	verify(buffer==marks._door.dirty,"Restored dent moved between entries")
	current(marks._door)
	feedback.reset()

func vehicle(group:int)->void:
	var before:=raw(town.streets.models[group])
	chassis(group)
	if previous:verify(previous.get_ref()==null,"Retained previous car CPU buffers")
	if prior_mesh:verify(prior_mesh.get_ref()==null,"Retained previous car mesh")
	if prior_patch:verify(prior_patch.get_ref()==null,"Retained previous paint")
	var marks:=feedback.marks
	var fixed:=marks._fixed
	var door:=marks._door
	previous=weakref(fixed)
	prior_mesh=weakref(fixed.outside)
	verify(fixed.outside!=town.streets.models[group] and marks._lamps.size()==2,"Private body and lights")
	current(fixed)
	impact(Vector2(-.45,1.),.96)
	verify(not fixed.bent and marks._patches.is_empty(),"Tap caused lasting damage")
	impact(Vector2(-.45,1.),18.)
	verify(fixed.bent and marks._scratches.visible,"Missing front dent")
	current(fixed)
	var deepest:=.0
	var moved:=0
	for i in fixed.vertices.size():
		var change:=fixed.vertices[i]-fixed.rest[i]
		if change.length_squared()<.0000001:continue
		moved+=1
		deepest=maxf(deepest,change.length())
		verify(fixed.rest[i].z>1. and fixed.normals[i].is_normalized(),"Front hit reached the cabin")
	peak=maxi(moved,peak)
	verify(moved>120 and deepest>.075 and deepest<.26,"Unexpected damage %.3f"%deepest)
	var once:=fixed.dirty
	impact(Vector2(-.45,1.),18.)
	verify(once==fixed.dirty,"Same strike pushed the bumper through the engine")
	impact(Vector2(-1.,.07),12.8,8.5)
	verify(door.bent and marks._moving.visible,"Driver door was not dented")
	var col:PackedColorArray=marks._moving.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var dye:=col[0]
	var other:Color=drive.hit.other_paint
	verify(absf(dye.r-other.r)<.01 and dye.a<1. and dye.a>.5,"Incorrect donor paint or plate alpha")
	transfers+=1
	impact(Vector2(-.343,-1.),16.8)
	for lamp in marks._lamps:
		verify(lamp.bent,"Detached emissive lamp")
		current(lamp)
	verify(raw(town.streets.models[group])==before,"Modified fleet mesh")
	verify(marks._patches.size()<=marks.PATCHES,"Unbounded damage")
	current(door)
	current(fixed)
	prior_patch=weakref(marks._scratches.mesh)
	feedback.reset()
	verify(fixed.dirty==fixed.clean and door.dirty==door.clean,"Could not restore private buffers")
	current(fixed)
	current(door)
	resting()

func run()->void:
	gpu=DisplayServer.get_name()!="headless"
	prepare()
	dynamic()
	ownership()
	for group in Vehicles.BODY:
		transfer(group)
		vehicle(group)
	await release_stage()
	print("Impact response: ",checks," checks, ",failures," failures, ",transfers,
		" paint transfers; largest dent ",peak," vertices, GPU readback ",gpu)
	quit(1 if failures>0 else 0)
