extends "res://tests/car_impact.gd"
const People = preload("res://game/people.gd")

func run() -> void:
	root.add_child(stage)
	w.town = town
	w.world = ground
	w.flora = flora
	town.world = ground
	town.streets = Traffic.new()
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	w.set_process(false)
	var p:=People.new()
	p.player=w
	for node in [p.pets.root,p.social.overlay,p.social.speech,p.social.pet_sound,
		p.feeding.birds.rig.root,p.buskers.music.voice,p.buskers.shell]:stage.add_child(node)
	var local:Array[People.Resident]=[]
	for label:String in ["wall","lamp","slide"]:
		place(19.2,-.164 if label=="slide" else .0)
		if label=="slide":block(1.9,.0,.125,89.)
		else:solid(label,.66 if label=="lamp" else .0)
		w.outing={"drive":drive,"mode":"car","host":{"people":p}}
		p.visible_people.clear()
		var event:=first()
		verify(not event.is_empty(),"No event")
		p._transport(w.cam.global_position)
		var origin:=Town.v2(w.position)
		var person:=People.Resident.new()
		var axis:=Access.forward(drive.heading)
		var side:=Access.right(axis)
		var away:=p.road_direction
		person.xz=origin+away*3.5+side*.27
		person.facing=-away
		p.avoid(person,origin,local,false)
		verify(person.yielding>=.83 and person.aware>.5 and absf(person.target)>.11,"No yield after "+label)
		person.xz=origin+side*1.53
		verify(p.obstructed(person,origin+side*1.12,local,origin,false),"Crossed through door")
		verify(not p.obstructed(person,origin+side*1.91,local,origin,false),"Blocked escape")
		person.xz=origin+away*3.5+side*.27
		p.visible_people.append(person)
		var smallest:=INF
		for i in 83:
			drive.advance(w,.033,Vector2.ZERO,false,.0)
			p._transport(w.cam.global_position)
			var room:=sqrt(Access.solid_distance(person.xz-p.road_origin,Access.forward(drive.heading),Access.LENGTH,Access.WIDTH))-.457
			smallest=minf(smallest,room)
		verify(smallest>.0,"Passer-by touched "+label)
		verify(drive.hit.serial==event.serial,"Pedestrian generated crash")
		print(label," safety margin ",smallest," yielding ",person.yielding," aware ",person.aware)
	p.release()
	w.outing=null
	p=null
	stage.free()
	await process_frame
	print(checks," actual resident reaction checks, failed ",failures)
	quit(1 if failures else 0)
