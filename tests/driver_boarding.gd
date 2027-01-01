extends "res://tests/motorists.gd"
## --headless --script res://tests/driver_boarding.gd
## Optional studio frames: --script res://tests/driver_boarding.gd -- series 0 0 1 .1,.32,.44,.62
const Entry=preload("res://game/leisure/car_entry.gd")
var walk:=Entry.new()
var model:={}
var joint_error:=.0
var centre_error:=.0
var grip_changes:=0
var pull_angle:=.0
var door_step:=.0
var rail_gap:=.0
var rail_crush:=.0
const OUTPUT:="res://build/transport/boarding/"

class SilentDoor:
	var door_wait:=.0
	func engine_off()->void:pass
	func engine_on(_note:float)->void:pass
	func play(_event:String,_gain:float,_pitch:=1.)->void:pass

func inspect(p:float,leaving:bool,room:float,inside:=false)->void:
	var amount:float=smoothstep(.08,.42,p)*(1.-smoothstep(.64,.94,p))
	drive.body.pose(drive.body.global_transform,drive,inside,.0)
	drive.body.door(room*amount,p)
	walk.active=true
	walk.outward=leaving
	walk.progress=p
	walk.room=room
	model.active=not leaving
	model.parked=leaving
	model.seated=p>=.62 if room>=.67 else not leaving
	riders.tick(.016,w.cam,town.streets,model)
	var standing:=room>=.67 and p<.62
	var visible:bool=not inside and (standing or model.seated)
	verify(riders.count==int(visible),"Expected one driver or no driver")
	if visible:
		verify(riders.actual[0]==0 and riders.used.size()==1,"Wrong resident")
		var item:=riders.used[0]
		verify(item.model.visible and item.mesh.visible_instance_count==1,"Driver not visible")
		var state:=riders.state.get_pixel(0,riders.poses.base+1)
		verify((state.b< -4.5)==standing,"Wrong pose source")
		verify((item.mesh.mesh.get_surface_count()==2)==standing,"Seat belt outside")
		verify(drive.body.cabin.driver.visible==(p>=.62),"Duplicate steering hands")

func choose(g:int,kind:int,company:bool)->void:
	car=Streets.Driver.new()
	car.group=g
	car.online=false
	for i in 77:
		car.index=i
		if Drivers.driver_kind(car)==kind and Drivers.has_passenger(car)==company:break
	model.garage={"previous":car}
	walk.active=true
	walk.outward=false
	model.active=true
	model.parked=false

func exchange(p:float,handoff:bool,delay:=.0,dt:=.016)->void:
	walk.handoff=handoff
	walk.progress=p
	walk.pause=delay
	model.seated=not handoff and p>=.62
	drive.body.pose(drive.body.global_transform,drive,false,.0)
	var amount:=smoothstep(.08,.42,p)*(1.-smoothstep(.64,.94,p))
	drive.body.door(walk.room*amount,.0 if handoff else p)
	riders.tick(dt,w.cam,town.streets,model)

func wrist_point(frames:PackedFloat32Array,bone:int)->Vector3:
	# Solve the common bind-space hinge of hand and forearm over the
	# moving frames. This avoids copying any joint measurements into the
	# test and catches a change of proportions in the resident model.
	var atlas:=riders.boarding
	var sum:=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
	var target:=Vector3.ZERO
	for i in range(1,44,3):
		var at:=i*atlas.WIDTH*4+bone*12
		var hand:=atlas.rotation(frames,at)
		var fore:=atlas.rotation(frames,at-12)
		var a:=Basis(hand.x-fore.x,hand.y-fore.y,hand.z-fore.z)
		var b:=atlas.offset(frames,at-12)-atlas.offset(frames,at)
		var square:=a.transposed()*a
		sum.x+=square.x
		sum.y+=square.y
		sum.z+=square.z
		target+=a.transposed()*b
	return sum.inverse()*target

func door_fingers(hands:Hands,centre:Vector3)->void:
	# At the closed grip the shader solves a straight, 36 mm cylinder.
	# Check the actual inner surfaces of the fingers in the door's frame.
	var left:=hands.arms[0]
	var control:Vector4=left.material.get_shader_parameter("grip")
	var contact:Vector4=left.material.get_shader_parameter("contact")
	verify(control.z<.00001 and contact.is_equal_approx(Vector4(.0,1.,.0,.0)),"Open fingers at full rail grip")
	var arrays:=left.model.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var weights:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var axis:=drive.body.panel.basis.z
	var frame:=hands.transform*left.model.transform
	var pads:=[1.,1.,1.,1.,1.]
	for i in points.size():
		if weights[i].x>.5:continue
		var p:=points[i]
		var thumb:=maxf(.0,-weights[i].y)
		var finger:=maxf(.0,weights[i].y)
		if thumb<.65 and (finger<.35 or p.z>-.004):continue
		var index:=4 if thumb>=.65 else roundi((.030-p.y)/.021)
		if index<0 or (thumb<.65 and index>3):continue
		var q:=Vector2(p.x,p.z).rotated(finger*.021*control.w)
		p.y-=thumb*(.0092+.0004*control.w)
		q.x+=thumb*.002
		var width:=q.length()
		var swell:=-.002*(1.-smoothstep(.030,.059,width))
		q*=maxf(.018-.00072,width+swell)/maxf(.0001,width)
		var point:=frame*Vector3(q.x,p.y,q.y)-centre
		var on_bar:=axis*clampf(point.dot(axis),-.077,.077)
		var gap:=point.distance_to(on_bar)-.018
		pads[index]=minf(pads[index],gap)
		rail_crush=maxf(rail_crush,-gap)
	for distance:float in pads:
		rail_gap=maxf(rail_gap,distance)
	verify(rail_crush<.00076 and rail_gap<.001,"Hand missed the door pull")

func door_motion(room:float,leaving:bool)->void:
	var hands:Hands=drive.body.cabin.driver
	var left:=hands.arms[0]
	var before:=Vector3.ZERO
	for i in 77:
		var p:=1.-i*.005 if leaving else .62+i*.005
		hands.turn(.0,.0)
		drive.body.door(room*(1.-smoothstep(.64,.94,p)),p)
		var where:Vector3=hands.transform*left.model.position
		if p<=.795:
			var centre:=drive.body.rail+Vector3.UP*.012
			verify(where.distance_to(centre)<.00001,"Fingers released the rail early")
		if p>=.98:
			verify(absf(left.model.position.length()-Hands.RADIUS)<.00001,"Missed rim on door release")
		verify(absf(left.wrist.distance_to(left.elbow)-hands.lower)<.0001,"Forearm changed length opening door")
		verify(absf(left.shoulder.distance_to(left.elbow)-hands.upper)<.0001,"Sleeve stretched opening door")
		var normal:=left.model.basis.z
		pull_angle=maxf(pull_angle,rad_to_deg(normal.angle_to(left.elbow-left.wrist)))
		if i:door_step=maxf(door_step,left.wrist.distance_to(before))
		before=left.wrist

func hand_transition(season:int)->void:
	var atlas:=riders.boarding
	var hands:Hands=drive.body.cabin.driver
	var length:=atlas.samples*atlas.WIDTH*16
	for slot in atlas.rooms:
		var room:=lerpf(atlas.SPACE,1.,float(slot)/(atlas.rooms-1))
		var start:=(season*atlas.rooms+slot)*length
		var frame:=atlas.source.slice(start,start+length).to_float32_array()
		var joints:=[wrist_point(frame,8),wrist_point(frame,16)]
		for leaving in [false,true]:
			# Approach the change of rig from both sides of the door.
			inspect(.627 if leaving else .614,leaving,room)
			inspect(.62,leaving,room)
			var rail:=drive.body.rail+Vector3.UP*.012
			var grasp:Vector3=hands.transform*hands.arms[0].model.position
			verify(grasp.distance_to(rail)<.00001,"Left hand did not meet the rail")
			for i in 2:
				var skin:=hands.arms[i]
				var k:=roundi(atlas.TO_SEAT*(atlas.samples-1))*atlas.WIDTH*4+(8+i*8)*12
				var at:=Transform3D(atlas.rotation(frame,k),atlas.offset(frame,k))
				var palm:=atlas.palms[season*atlas.variants]*Vector3(skin.side,1.,1.)
				var wrist:Vector3=at*joints[i]
				var a:=wrist.distance_to(hands.transform*skin.wrist)
				var b:float=(at*palm).distance_to(hands.transform*skin.model.position)
				joint_error=maxf(joint_error,a)
				centre_error=maxf(centre_error,b)
				verify(a<.002,"%.1f mm jump at the driver's wrist"%[a*1000.])
				verify(b<.001,"%.1f mm jump at the grip"%[b*1000.])
				grip_changes+=1
			if season==0:
				door_fingers(hands,rail)
				door_motion(room,leaving)

func check_grip(driver:int,clothing:int)->void:
	var atlas:=riders.boarding
	var channel:=0 if walk.room<.8 else atlas.rooms-1
	var length:=atlas.samples*atlas.WIDTH*16
	var start:=(clothing*atlas.rooms+channel)*length
	var frame:=atlas.source.slice(start,start+length).to_float32_array()
	atlas.fit(frame,atlas.selected,clothing,cast.heights[driver]/cast.heights[0])
	var palm:=atlas.palms[atlas.selected]*Vector3(-1.,1.,1.)
	for sample:int in [9,13,17,43,51,62,69,75,79]:
		var p:=sample*.01
		var amount:=smoothstep(.08,.42,p)*(1.-smoothstep(.64,.94,p))
		drive.body.door(walk.room*amount,.0)
		var aim:=drive.body.door_handle() if sample<20 else drive.body.rail
		var i:=sample*atlas.WIDTH*4+8*12
		var hand:=atlas.rotation(frame,i)*palm+atlas.offset(frame,i)
		verify(hand.distance_to(aim)<.038,"Hand missed the moving handle on %d by %.3f m at %.2f"%[car.group,hand.distance_to(aim),p])
	drive.body.door(.0,.0)

func handover()->void:
	var lens:=w.cam.global_transform
	for index in Vehicles.BODY.size():
		var g:int=Vehicles.BODY[index]
		drive.body.select_model(g,Color.WHITE)
		weather(index%3)
		walk.room=1. if index%2 else .67
		var driver:int=Drivers.CARS[index]
		var company:=index%3!=1
		choose(g,driver,company)
		var count:=int(company)
		var other:int=Drivers.FRIENDS[((car.index+1)*5+g)%Drivers.FRIENDS.size()]
		var dye:=Drivers.driver_dye(car)
		var outfit:=driver*16+dye
		var layer:=riders.wardrobe(outfit)
		var item:=driver+layer*cast.variants
		var seat:=drive.body.global_transform*Vector3(.378,Vehicles.seat_lift(g),-.023)
		for j in 71:
			var p:=1.-j/70.
			exchange(p,true)
			verify(riders.count==1+count and riders.actual[0]==driver,"Former driver changed identity")
			verify(riders.boarding.selected==item,"Former driver's clothes")
			verify(not drive.body.cabin.driver.visible,"Player's hands on former driver")
			verify(riders.arrival and riders.arrival.model.visible,"Player missing while waiting by the car")
			if company:verify(riders.actual[1]==other,"Changed companion while getting out")
		check_grip(driver,layer)
		for j in 33:
			exchange(.0,true,(j+1)/60.,1./60.)
			verify(riders.count==count and riders.departures.has(car),"Former driver did not walk away")
		var actor=riders.departures[car]
		verify(actor.outfit==outfit+512*layer,"Changed outfit on pavement")
		verify(actor.start.distance_to(riders.arrival.model.global_position)<.01,"Player missed the door after waiting")
		verify(actor.model.global_position.distance_to(actor.start)>.71,"Previous driver still blocks the door")
		for j in 62:
			var p:=j/61.
			exchange(p,false)
			verify(riders.count==1+count and riders.actual[0]==0 and not riders.arrival,"Driver did not take over")
			if company:verify(riders.actual[1]==other,"Passenger disappeared when taking over")
		verify(actor.model.global_position.distance_to(actor.finish)<.01,"Previous driver did not stop beside the car")
		exchange(1.,false)
		drive.body.pose(drive.body.global_transform,drive,true,.0)
		walk.active=false
		riders.tick(.016,w.cam,town.streets,model)
		verify(riders.count==count,"Incorrect first-person passenger count")
		drive.body.pose(drive.body.global_transform,drive,false,.0)
		model.active=false
		model.parked=true
		riders.tick(.016,w.cam,town.streets,model)
		verify(riders.count==count,"Passenger disappeared after parking")
		if company:
			verify(riders.actual[0]==other and riders.used[0].bounds.position.distance_to(seat)<.001,"Passenger seat moved after parking")
		model.garage.previous=null
		w.cam.global_position+=Vector3.RIGHT*100.
		riders.tick(5.,w.cam,town.streets,model)
		verify(riders.count==0 and riders.departures.is_empty(),"No cleanup after leaving the area")
		w.cam.global_transform=lens
	model.erase("garage")

func coach()->void:
	var old=w.outing
	var line:=Streets.Driver.new()
	line.group=2
	line.index=11
	line.level=0
	line.position=Vector2.ZERO
	line.ahead=Vector2(.6,.8)
	town.streets.world=ground
	town.streets.fleet.append(line)
	var frame:Transform3D=town.streets.aligned(line.position,line.ahead)
	var trip:={"line":line,"view":0,"boarding":1.}
	w.outing={"mode":"bus","bus":trip}
	for view in [0,1,2]:
		trip.view=view
		for amount in [.8,1.]:
			trip.boarding=amount
			riders.tick(.016,w.cam,town.streets,model)
			var show:bool=view!=0 and amount>=1.
			verify(riders.bus_riders==Drivers.PASSENGERS.size()+int(show),"Bus passengers or player's seat changed")
			verify(riders.actual.has(0)==show,"Bus rider in wrong camera")
			if show:
				var seat:=frame*Vector3(-.919,.915,3.588)
				verify(riders.layers[7].bounds.position.distance_to(seat)<.001,"Player at wrong bus window")
	w.outing.mode=""
	riders.tick(.016,w.cam,town.streets,model)
	verify(not riders.actual.has(0),"Player remained aboard the bus after leaving")
	w.outing=old
	town.streets.fleet.erase(line)

func bus_study()->void:
	drive.body.hide()
	model.active=false
	var line:=Streets.Driver.new()
	line.group=2
	line.index=11
	line.level=0
	line.position=Vector2.ZERO
	line.ahead=Vector2.DOWN
	town.streets.world=ground
	town.streets.fleet.append(line)
	placement=town.streets.aligned(line.position,line.ahead)
	var trip:={"line":line,"view":2,"boarding":1.}
	w.outing={"mode":"bus","bus":trip}
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=town.streets.models[2]
	mesh.instance_count=1
	mesh.set_instance_transform(0,placement)
	mesh.set_instance_custom_data(0,Color(.42,.268,.122,6.+224./512.))
	traffic_model.multimesh=mesh
	stage.add_child(traffic_model)
	riders.tick(.016,w.cam,town.streets,model)
	await snap("window",Vector3(-3.326,2.1,4.059),Vector3(-.919,1.874,3.588),31.)
	await snap("aisle",Vector3(.007,2.065,4.432),Vector3(-.919,1.908,3.588),53.)
	await snap("salon",Vector3(.0,2.246,-5.012),Vector3(.0,2.014,2.403),63.)
	trip.view=0
	riders.tick(.016,w.cam,town.streets,model)
	await snap("eyes",Vector3(-.919,2.124,3.588),Vector3(-.747,2.052,4.588),65.)

func picture(g:int,progress:float,loc:String)->void:
	var p:=progress
	if loc=="handoff":
		if not model.has("garage"):choose(g,7,true)
		exchange(p,true,.52 if p==.0 else .0,.52 if p==.0 else .016)
	elif loc=="together":
		if not model.has("garage"):
			choose(g,7,true)
			exchange(.0,true,.55,.55)
		exchange(p,false,.0,.147)
	else:inspect(progress,false,walk.room)
	var aim:=Vector3(-.84+.49*p,.92+.08*p,.12-.23*p)
	var lens:=Vector3(-3.87-.46*p,1.64+.51*p,1.41+1.97*p)
	var fov:=47.+7.*p
	if loc=="side":
		lens=Vector3(-4.,1.16,.192)
		aim=Vector3(-.86,.97,-.01)
		fov=39.
	elif loc=="high":
		lens=Vector3(-2.87,2.52,1.15)
		aim=Vector3(-.99,.84,-.09)
		fov=43.
	elif loc=="front":
		lens=Vector3(-2.26,1.53,-3.65)
		aim=Vector3(-.96,1.08,-.09)
		fov=36.
	await snap("%02d_%03d_%s"%[g,roundi(p*1000),loc],lens,aim,fov)

func first_person_takeover()->void:
	# Use the actual controller clock and camera, including both halves
	# of the transfer and the pause at the latch.
	drive.body.select_model(0,Color.WHITE)
	drive.view_mode=drive.DRIVER
	choose(0,7,true)
	drive.garage.previous=car
	drive.garage.transfer=true
	var effects:=SilentDoor.new()
	drive.entry.start(w,drive,effects)
	verify(drive.entry.handoff,"No handover in a free lane")
	var nearest:=INF
	var frames:=0
	var door_frames:=0
	for i in 300:
		riders.tick(1./60.,w.cam,town.streets,drive)
		if not drive.entry.active:break
		if drive.entry.handoff:
			frames+=1
			verify(riders.arrival and not drive.body.inside,"Handoff hidden by cockpit mode")
			if drive.entry.pause>.0:
				door_frames+=1
				var a:Vector3=riders.arrival.model.global_position
				var b:Vector3=riders.departures[car].model.global_position
				nearest=minf(nearest,a.distance_to(b))
				verify(riders.count==1,"Passenger must wait in their seat")
			else:verify(riders.actual[0]==7 and riders.count==2,"Former driver or passenger missing during exit")
		elif drive.body.inside:
			verify(riders.count==1 and riders.actual[0]!=0,"Only the passenger should remain in first person")
		else:verify(riders.actual[0]==0 and riders.count==2,"Driver entering from the road")
		drive.entry.step(w,drive,effects,1./60.)
	verify(frames>100 and door_frames>20 and not drive.entry.active,"Controller transfer incomplete")
	verify(nearest>.52,"Incoming and outgoing drivers collided")
	verify(not riders.arrival and riders.departures.has(car),"Missing former driver after leaving the seat")
	print("Handoff ",frames," frames, ",door_frames," at the door, nearest ",nearest," m")
	drive.garage.previous=null
	drive.garage.transfer=false
	model.erase("garage")

func tight_exit()->void:
	# A wall leaves fifty centimetres beside the driver. Look through
	# the driver's eyes and find a clear exit on the passenger side.
	reset()
	enter()
	var car:=w.position
	var fx:=SilentDoor.new()
	block(car.x-1.6,car.z,.2,3.)
	drive.entry.start(w,drive,fx)
	verify(drive.entry.room<.67 and drive.entry.room>.1 and drive.body.inside,"Tight parking should use the cockpit")
	for i in 56:
		drive.entry.step(w,drive,fx,1./60.)
		if not drive.entry.active:break
		verify(drive.body.inside and drive.body.door_amount<=drive.entry.room,"Tight door crossed the wall")
	verify(not drive.entry.active and not drive.body.inside,"Chase view not restored")
	var camera:=w.cam.global_transform
	verify(drive.stop(w) and w.position.x>car.x+1.,"No exit beside the passenger door")
	drive.entry.start(w,drive,fx,true,camera)
	for i in 56:
		drive.entry.step(w,drive,fx,1./60.)
		if not drive.entry.active:break
		verify(drive.body.inside and w.cam.global_position.x>car.x-1.,"Camera crossed wall on exit")
	verify(not drive.body.inside and not drive.entry.active and drive.parked,"Failed to return to walking")

func cockpit_exit()->void:
	# Parking resets body.inside before a first-person camera moves out.
	# Check the actual departure path, including the first parked frame.
	drive.body.select_model(0,Color.WHITE)
	drive.view_mode=drive.DRIVER
	drive.update_pose(w,.016,.0)
	var cockpit:=w.cam.global_transform
	verify(drive.body.inside,"Did not enter first person")
	if not drive.stop(w):
		verify(false,"Could not leave the car")
		return
	var effects:=SilentDoor.new()
	drive.entry.start(w,drive,effects,true,cockpit)
	var cabin_frames:=0
	var outside_frames:=0
	for i in 150:
		riders.tick(.016,w.cam,town.streets,drive)
		if not drive.entry.active:break
		if w.cam.global_position.distance_to(drive.body.global_transform*drive.body.eye())<.39:
			cabin_frames+=1
			verify(riders.count==0,"Driver's face inside the camera")
		elif drive.entry.progress>.18 and drive.entry.progress<.51:
			outside_frames+=1
			verify(riders.count==1,"Missing driver stepping onto the road")
		drive.entry.step(w,drive,effects,1./60.)
	verify(cabin_frames>15 and outside_frames>15,"Both views of the exit must be exercised")
	verify(not drive.entry.active and riders.used.is_empty(),"Driver remained after leaving")
	print("First-person exit ",cabin_frames," cockpit and ",outside_frames," exterior samples")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	filming=DisplayServer.get_name()!="headless"
	studio()
	reset()
	enter()
	cast.build(stage)
	riders.build(stage,cast)
	model={"body":drive.body,"entry":walk,"active":true,"parked":false,"seated":true,"feedback":null,"wheel_angle":0.,"look":0.}
	placement=drive.body.global_transform
	if filming:
		if args.size()<5 or not args[0].is_valid_filename():
			push_error("Expected series, model, season, door opening and comma-separated phases")
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(OUTPUT)
		prefix=OUTPUT+args[0]
		var g:=int(args[1])
		weather(int(args[2]))
		var tone:=Color("8b2637").srgb_to_linear()
		tone.a=3.
		if g==2:await bus_study()
		else:
			drive.body.select_model(g,tone)
			walk.room=float(args[3])
			for p in args[4].split(","):await picture(g,float(p),args[5] if args.size()>5 else "normal")
	else:
		for group:int in Vehicles.BODY:
			drive.body.select_model(group,Color.WHITE)
			for season in 3:
				weather(season)
				for room:float in [.58,.67,.84,1.]:
					for backwards in [false,true]:
						for k in 65:
							var p:=k/64.
							inspect(1.-p if backwards else p,backwards,room)
				hand_transition(season)
				inspect(.5,false,1.,true)
				inspect(.85,true,1.,true)
				walk.active=false
				model.active=false
				riders.tick(.016,w.cam,town.streets,model)
				verify(riders.count==0 and riders.used.is_empty(),"Driver left behind")
		print("Rail, five fingers, gap %.3f mm, compression %.3f mm"%[rail_gap*1000.,rail_crush*1000.])
		print("Wheel and rail %d swaps, wrist %.3f mm, contact %.3f mm"%[grip_changes,1000.*joint_error,1000.*centre_error])
		print("Door transfer peak grip angle %.1f degrees and %.1f mm between samples"%[pull_angle,door_step*1000.])
		verify(pull_angle<80. and door_step<.024,"Wrist folded or jumped between the door and wheel")
		handover()
		weather(0)
		coach()
		first_person_takeover()
		cockpit_exit()
		tight_exit()
	print("Boarding ",number," shots ",checks," checks ",failures," failures")
	traffic_model.free()
	stage.free()
	quit(1 if failures>0 else 0)
