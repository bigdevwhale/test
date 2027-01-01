extends "res://tests/car_hands_studio.gd"
## Nonvisual coverage for graded suspension, steering and impact sounds.
## A real collision powers the response. No synthetic road collision flags.
const Response=preload("res://game/leisure/car_feedback.gd")
var feedback:=Response.new()

func sample(speed:float,rate:int,view:int,kind:String)->Vector3:
	reset()
	w.outing={"host":{"people":crowd}}
	match kind:
		"wall":block(1.7,-13.5,3.8,.5)
		"tree":flora.trunks[Vector2i(0,-4)]=[Vector3(2.14,-13.,.252)]
		"car":other(Vector2(1.731,-13.),Vector2(.6,.81),.0)
		"person":crowd.visible_people.append({"xz":Vector2(2.,-13.),"y":.0})
	enter()
	drive.view_mode=view
	drive.speed=speed
	var dt:=1./rate
	var high:=Vector3.ZERO
	var before:=feedback.shocks
	var took:=false
	for i in rate*6:
		drive.advance(w,dt,Vector2.ZERO,false,.0)
		var frame:=Transform3D(Basis(Vector3.UP,.723),Vector3(-3.,.5,2.1))
		var chassis:=feedback.body(frame)
		var camera:=feedback.camera(frame,view==Drive.DRIVER)
		var seat:=feedback.passenger()
		verify(chassis.is_finite() and camera.is_finite() and seat.is_finite(),"Invalid body transform")
		verify(absf(camera.basis.determinant()-1.)<.003 and absf(chassis.basis.determinant()-1.)<.003,"Impact changed scale")
		var delta:=Vector3(chassis.origin.distance_to(frame.origin),camera.origin.distance_to(frame.origin),seat.length())
		high=high.max(delta)
		if took or feedback.shocks==before:continue
		took=true
		var point:Vector3=drive.hit.point
		var heard:=0
		for source in feedback.sources:
			if not source.stream or source.global_position.distance_to(point)>.01:continue
			verify(source.bus==&"World" and source.volume_db<.0 and source.pitch_scale>.72,"Invalid local sound %s %.2f %.2f"%[source.bus,source.volume_db,source.pitch_scale])
			heard+=1
		verify(heard>=2,"Missing layered contact sounds")
		verify(feedback.surface==kind,"%s hit %s"%[kind,feedback.surface])
		verify(feedback.cabin.stream!=null and feedback.cabin.volume_db<.0,"Missing interior transient")
	if kind=="person":
		verify(high.length()<.0001 and not took,"Near pedestrian treated as physical impact")
	else:
		verify(feedback.shocks==before+1 and took,"One shock per impact")
		verify(high.x>.0002 and high.y>.0005 and high.z>.0005 and high.y<.17 and high.z<.09,"Camera kick out of range")
		verify(feedback.energy==.0 and feedback.rattle==.0 and feedback.grinding==.0,"Did not settle")
	drive.force_exit(w)
	verify(not feedback.rub.playing and not feedback.cabin.playing and feedback.serial<0,"Residual sound after exit")
	for source in feedback.sources:verify(not source.playing,"One-shot sound after exit")
	return high

func run()->void:
	if AudioServer.get_bus_index("World")<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,"World")
	studio()
	reset()
	enter()
	stage.add_child(feedback)
	feedback.setup(w,drive.body)
	drive.feedback=feedback
	for id in feedback.SAMPLES:
		var stream:AudioStreamOggVorbis=feedback.effects[id]
		verify(stream and stream.get_length()>.1,"Missing sample "+id)
		verify(stream.loop==(id in ["barrier","coarse"]),"Bad loop flag "+id)
	var reference:=Vector3.ZERO
	for rate in [120,60,30,24]:
		var full:=sample(17.,rate,Drive.CHASE,"wall")
		var soft:=sample(6.7,rate,Drive.CHASE,"wall")
		var cabin:=sample(17.,rate,Drive.DRIVER,"wall")
		verify(soft.y<full.y*.8 and soft.z<full.z*.8,"Slow parking nudge too strong")
		verify(cabin.y<full.y*.81 and cabin.z>=full.z*.97,"Wrong inside camera response")
		if reference.length()>.0:verify((full-reference).length()<.017,"Frame-dependent impulse")
		else:reference=full
		sample(15.,rate,Drive.DRIVER,"car")
		sample(13.,rate,Drive.DRIVER,"tree")
		sample(22.,rate,Drive.DRIVER,"person")
		print(rate," Hz, peak body / view / driver (m) ",full," parking ",soft)
	print("Car feedback ",checks," checks, ",failures," failures")
	# The samples run in a single render frame. Allow the audio mixer to
	# finish retiring the last stopped voices before freeing the scene.
	for i in 14:await physics_frame
	stage.free()
	quit(1 if failures>0 else 0)
