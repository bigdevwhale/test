extends RefCounted
## End-to-end controls, routes, camera, contact and transition checks.
var game
var w:Walker
var raw
var prefix:="leisure"
var errors:=0
var checks:=0
var ui:Hud
var visible:=false

func ok(condition:bool,action:String)->void:
	checks+=1
	if not condition:
		errors+=1
		printerr("ACTIVITY FAILURE ",action," pos ",w.position," mode ",raw.mode)

func seen(tag:String,n:=15)->void:
	if not visible:return
	w.active=ui.kind==""
	if ui.sheet:ui.sheet.modulate.a=1.
	w.flora.follow(w.cam.global_position)
	game.town.light_near(w.cam.global_position,game.sky.night)
	for i in n:await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic:=w.get_viewport().get_texture().get_image()
	var result:=pic.save_jpg("res://build/%s_%s.jpg"%[prefix,tag],.948)
	print("Activity ",tag," ",pic.get_size()," ",result)
	w.active=false

func key(k:Key)->void:
	var input:=InputEventKey.new()
	input.physical_keycode=k
	input.pressed=true
	w.active=ui.kind==""
	game._unhandled_key_input(input)
	w.active=false

func snap(x:float,z:float,yaw:float,pitch:=.0)->void:
	w.put(x,z,deg_to_rad(yaw),deg_to_rad(pitch))
	w.suspended=false
	w.set_process(false)
	game.people.reset()
	ui.say("")
	ui.place.modulate.a=.0

func tick(n:int,dt:=.0333333)->void:
	w.active=false
	for i in n:
		w._process(dt)
		raw.gauge.advance(dt)

func light(hour:float,season:=1,weather:=2)->void:
	game.opt.season=season
	game.opt.weather=weather
	game.sky.climate.configure(season,weather,true)
	game.sky.set_hour(hour,true)
	game.figures.weather(game.sky.climate)

func grass(start:Vector2)->bool:
	for d in range(0,20,2):
		for j in 17:
			var p:=start+Vector2.RIGHT.rotated(j*2.39)*d
			snap(p.x,p.y,-72.)
			if w.town.surface(p.x,p.y)!="grass":continue
			raw.choose("rest")
			if raw.mode=="rest":
				print("Blanket ",p," yaw ",w.yaw)
				return true
	return false

func pedal()->void:
	light(16.34,1,1)
	snap(291.96,299.04,-43.60)
	key(KEY_Q)
	ok(ui.kind=="activities","open choices")
	await seen("activities",21)
	key(KEY_Q)
	ok(ui.kind=="","close choices")
	key(KEY_B)
	ok(raw.mode=="bike","mount")
	if raw.mode!="bike":return
	w.auto=Vector2(0,-1.)
	tick(74)
	w.auto=Vector2.ZERO
	print("Pedal speed ",raw.ride.speed," rolled ",raw.ride.travelled)
	ok(raw.ride.travelled>1.3,"roll")
	await seen("bike",24)
	var p:=w.position
	var v:float=raw.ride.speed
	raw.ride.advance(w,.05,Vector2.ZERO,false,true,.0)
	ok(raw.ride.speed<v or raw.ride.blocked,"brake")
	for i in 32:raw.ride.advance(w,.05,Vector2.ZERO,false,true,.0)
	ok(absf(raw.ride.speed)<.001 and p.distance_to(w.position)<3.05,"stopping distance")
	w.pitch=-.61
	raw.ride.steering=-.24
	raw.ride.update_pose(w,.04,.0)
	await seen("bars")
	var yaw:float=raw.ride.heading
	raw.ride.look_by(w,Vector2(.62,-.25),true)
	tick(3)
	ok(absf(yaw-raw.ride.heading)<.01,"free look")
	key(KEY_B)
	ok(raw.mode=="" and not raw.ride.bicycle.visible,"dismount")
	# Start in the narrow crossing between two central beds, face the next
	# border. The front wheel must stop before the stone, even with a long frame.
	snap(296.2,303.,-42.97)
	key(KEY_B)
	ok(raw.mode=="bike","mount between flower beds")
	if raw.mode=="bike":
		for i in 38:raw.ride.advance(w,.071,Vector2(0,-1),true,false,.0)
		ok(raw.ride.blocked and raw.ride.travelled<2.86,"flower bed border")
		var limited:=w.position
		for i in 15:raw.ride.advance(w,.071,Vector2(0,1),true,false,.0)
		ok(limited.distance_to(w.position)>.35,"reverse after contact")
		key(KEY_B)
	snap(311.96,-203.36,-23.7,-12.1)
	w.active=true
	raw.update(.016)
	w.active=false
	var rental:=w.town.get_node_or_null("RentalBicycle") as Node3D
	ok(raw.rental and rental and rental.is_visible_in_tree(),"kiosk recognises cyclist")
	await seen("rent")
	key(KEY_E)
	ok(raw.mode=="bike" and rental and not rental.visible,"rent without double bicycle")
	if raw.mode=="bike":
		key(KEY_V)
		ok(raw.fx.bell_gap>.0,"bicycle bell")
		w.auto=Vector2(0,-1.)
		tick(47)
		print("Ride from kiosk ",w.position," rolled ",raw.ride.travelled)
		ok(raw.ride.travelled>.51,"space at kiosk")
		key(KEY_H)
		ok(raw.hidden,"hide instruments")
		await seen("renting",18)
		key(KEY_ESCAPE)
		ok(raw.mode=="" and rental and rental.visible,"return rental on foot")
	# Enter from the south and ride over the west bridge at the small pond.
	light(15.27)
	snap(250.41,-122.29,38.82,-6.)
	raw.choose("bike")
	w.auto=Vector2(0.,-1.)
	tick(141)
	ok(w.position.z< -133.4 and raw.mode=="bike","west crossing")
	print("Across bridge ",w.position)
	w.auto=Vector2.ZERO
	raw.cancel()
	# Ride at the water's edge with no pier underneath. The front wheel must
	# stop before the lake. Both brakes and the back-up walk remain available.
	snap(205.13,-139.48,175.)
	raw.choose("bike")
	if raw.mode=="bike":
		w.auto=Vector2(0.,-1.)
		tick(182)
		ok(w.position.z< -126. and absf(raw.ride.speed)<.02,"bank and water")
		w.auto=Vector2(0.,1.)
		p=w.position
		tick(51)
		ok(p.distance_to(w.position)>.48,"back up")
	snap(296.,303.,-43.)
	ok(raw.mode=="" and w.vel==Vector2.ZERO,"reset on travel")

func embankment()->void:
	# Naberezhnaya between the ponds, both ways along the carriageway and once
	# on the footway beside the spruces of the bend.
	var road:=[Vector2(491.05,23.84),Vector2(568.9,-63.25),Vector2(581.02,-72.62),Vector2(596.74,-78.51),
		Vector2(613.71,-79.67),Vector2(646.05,-80.96),Vector2(691.79,-77.51),Vector2(725.86,-71.8),Vector2(780.19,-73.3),
		Vector2(845.06,-80.55),Vector2(923.7,-96.34),Vector2(996.44,-113.89),Vector2(1088.54,-136.08),Vector2(1139.24,-149.09),Vector2(1179.1,-164.)]
	light(15.5)
	var back:=road.duplicate()
	back.reverse()
	for run:Array in [["east",road,2.2],["west",back,2.2],["footway",road.slice(0,4),6.6]]:
		var path:Array=run[1]
		var line:=[]
		var far:=.0
		for i in path.size():
			var dir:Vector2=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
			line.append(path[i]+Vector2(-dir.y,dir.x)*float(run[2]))
			if i:far+=line[i].distance_to(line[i-1])
		var start:Vector2=line[0].move_toward(line[1],3.)
		var to:Vector2=line[1]-start
		snap(start.x,start.y,rad_to_deg(atan2(-to.x,-to.y)),-12.)
		raw.choose("bike")
		ok(raw.mode=="bike","mount on the embankment "+run[0])
		if raw.mode!="bike":continue
		var leg:=1
		var stops:=0
		var top:=.0
		var clock:=.0
		while leg<line.size() and clock<420. and stops<4:
			var here:=Town.v2(w.position)
			var a:Vector2=line[leg-1]
			var b:Vector2=line[leg]
			var u:=clampf((here-a).dot(b-a)/(b-a).length_squared(),0.,1.)
			if u>.985:
				leg+=1
				continue
			var goal:=a.lerp(b,minf(1.,u+5./a.distance_to(b)))
			var aim:=wrapf(atan2(here.x-goal.x,here.y-goal.y)-raw.ride.heading,-PI,PI)
			raw.ride.advance(w,.05,Vector2(-clampf(aim*3.,-1.,1.),-1.),false,false,.0)
			clock+=.05
			top=maxf(top,raw.ride.speed)
			if raw.ride.blocked:
				stops+=1
				print("Embankment stop ",run[0]," ",w.position)
				for k in 24:raw.ride.advance(w,.05,Vector2(.4,1.),false,false,.0)
		print("Embankment ",run[0]," rolled ",raw.ride.travelled," of ",far," m, stops ",stops,", top speed ",top," m/s, ",clock," s")
		ok(leg==line.size() and stops==0,"embankment ride "+run[0])
		raw.cancel()

func rest()->void:
	light(17.23,1,2)
	var landed:=grass(Vector2(387.,-160.))
	ok(landed,"grass")
	if not landed:return
	var spot:=w.position
	tick(77)
	ok(w.cam.global_position.y-w.world.ground(w.cam.global_position.x,w.cam.global_position.z)<.43,"reclined eye")
	await seen("sky")
	w.pitch=-.088
	tick(12)
	await seen("feet")
	w.pitch=.18
	tick(9)
	key(KEY_R)
	ok(ui.kind=="reader" and w.suspended,"reading on lawn")
	if visible:await seen("reading",24)
	if ui.reader:
		ui.reader.turn(1)
		var cursor:int=ui.library.place
		ui.reader.close()
		ok(raw.mode=="rest" and not w.suspended and cursor>0,"back to grass")
		game.command("reader")
		ok(ui.library.place==cursor,"reading position")
		ui.reader.close()
	key(KEY_E)
	tick(43)
	ok(raw.mode=="" and w.position.distance_to(spot)<.001,"stand up")
	snap(16.14,36.,0.)
	var dry:=w.town.surface(w.position.x,w.position.z)
	if dry!="grass":
		raw.choose("rest")
		ok(raw.mode=="","hard surface")

func angling()->void:
	light(17.03,1,1)
	snap(389.21,-151.66,174.,-6.)
	key(KEY_F)
	ok(raw.mode=="fish","cast")
	if raw.mode!="fish":return
	print("Float ",raw.rod.mark)
	tick(51)
	ok(raw.rod.stage=="drift","landing")
	await seen("cast")
	ok(raw.rod.signal_age<.58,"landing ring")
	tick(60)
	await seen("line")
	for _pass in 72:
		if raw.rod.stage!="drift":break
		tick(6)
	ok(raw.rod.stage=="bite","first bite")
	tick(155)
	ok(raw.rod.stage=="drift","wait with no penalty")
	tick(15)
	raw.rod.wait_for=.4
	tick(12)
	key(KEY_E)
	tick(66)
	ok(raw.rod.stage=="caught","catch")
	await seen("fish",24)
	var model=raw.rod.tackle
	for j in 3:
		raw.rod.fish_kind=j
		model.catch_kind(j)
		raw.rod.fish_length=.267
		raw.rod.transition("caught")
		tick(23)
		ok(model.palm.visible and model.mouth().distance_to(model.palm.global_position)<.18,"catch and palm %d"%j)
		await seen(["carp","perch","tench"][j],14)
	key(KEY_E)
	tick(42)
	ok(raw.rod.stage=="ready","release")
	key(KEY_E)
	ok(raw.rod.stage=="cast","cast again")
	key(KEY_F)
	ok(raw.mode=="" and not raw.rod.tackle.visible,"put away")
	var seat:Dictionary=w.world.d.spots[5]
	print("Bank seat ",seat.name)
	w.sit(seat)
	tick(59)
	key(KEY_F)
	if raw.mode=="fish":
		tick(67)
		await seen("seat")
		key(KEY_ESCAPE)
		ok(w.seat==seat and raw.mode=="","close rod while seated")
	else:ok(false,"cast from bench")
	w.stand()
	snap(296.,303.,-42.)
	key(KEY_F)
	ok(raw.mode=="","no fishing on avenue")
	var n:=0
	for v in [[389.21,-151.66,174.],[242.08,-132.75,94.],[586.55,75.,36.],[391.65,-148.28,159.]]:
		snap(v[0],v[1],v[2])
		if raw.rod.spot(w).is_finite():n+=1
	print("Fishable approaches ",n)
	ok(n>=3,"pond variety")
	light(13.45,3,1)
	snap(389.21,-151.66,174.,-11.)
	key(KEY_F)
	tick(65)
	ok(raw.mode=="fish" and raw.rod.ice,"winter fishing")
	await seen("ice",26)
	game.travel({"point":Vector2(296.2,303.),"yaw":-.75,"pitch":.02,"title":"Прогулка"})
	ok(raw.mode=="" and w.seat.is_empty() and not ui.sheet,"teleport after activities")

func run(context)->int:
	game=context
	w=game.walker
	raw=game.outing
	ui=game.hud
	ui.black.hide()
	w.set_process(false)
	if game.tour.size()>1:prefix=game.tour[1]
	visible=DisplayServer.get_name()!="headless"
	ui.library=preload("res://game/leisure/library.gd").new("user://read_qa/")
	ui.library.open("morning")
	ui.library.jump(0)
	ui.library.dark=false
	await pedal()
	embankment()
	await rest()
	await angling()
	print("Outings ",checks," checks, ",errors," problems")
	return 0 if errors==0 else 1
