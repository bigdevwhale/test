extends RefCounted
## Set LN_REEL=handling and run --fixed-fps 30 -- shots=film_city.
## Replay the turn and the bicycle sprint through the normal input path.
## The city, pedestrians, instruments and all four tyre contacts stay live.

func hold(code:Key,down:bool)->void:
	var button:=InputEventKey.new()
	button.physical_keycode=code
	button.pressed=down
	Input.parse_input_event(button)
	Input.flush_buffered_events()

func rear_view(down:bool)->void:
	var button:=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_RIGHT
	button.pressed=down
	button.button_mask=MOUSE_BUTTON_MASK_RIGHT if down else 0
	Input.parse_input_event(button)
	Input.flush_buffered_events()

func turn(f,at:Vector2,dir:Vector2,side:float,hour:float,tag:String)->void:
	var outing=f.g.outing
	outing.reset()
	f.sky(hour)
	f.snap(at,atan2(-dir.x,-dir.y),-.05)
	f.hud.root.show()
	await f.wait_frames(13)
	f.key(KEY_C)
	var car=outing.drive
	f.test(car.active,"road available at "+tag)
	if not car.active:return
	for i in 2:
		if car.view_mode==car.CHASE:break
		f.key(KEY_TAB)
	var initial:float=car.heading
	var peak:=.0
	var clean:=true
	var back:=false
	var fast:=.0
	var steering:=KEY_A if side<.0 else KEY_D
	f.begin(tag)
	for i in 237:
		if i==99:hold(steering,true)
		if i==105:hold(KEY_SPACE,true)
		if i==122:hold(KEY_SPACE,false)
		if i==148:hold(steering,false)
		if i==177:rear_view(true)
		if i==218:rear_view(false)
		f.w.auto=Vector2(.0,-1. if i<99 else -.48 if i>=122 and i<166 else 1. if i>=166 and car.speed>.0 else .0)
		outing.movement(f.FRAME)
		clean=clean and not car.blocked and car.hit.is_empty()
		peak=maxf(peak,absf(car.slip))
		fast=maxf(fast,car.speed)
		if i==199:back=car.camera.rear and not car.body.inside
		await f.next()
	f.end()
	f.w.auto=Vector2.ZERO
	var angle:=-side*rad_to_deg(angle_difference(initial,car.heading))
	print("Bend ",tag," at %.1f km/h, heading %.2f degrees, rear slip %.2f m/s, clear "%[fast*3.6,angle,peak],clean)
	f.test(clean and car.travelled>38. and peak>3. and angle>75. and angle<98.,"clean handbrake turn")
	f.test(back and not car.camera.rear and car.view_mode==car.CHASE,"momentary rear view")
	f.test(is_zero_approx(car.speed) and absf(car.slip)<.01,"straightened and stationary")
	f.key(KEY_C)
	f.test(not car.active,"safe to leave after slide")
	outing.reset()

func cycle(f)->void:
	# Ride the lakeside bend at the eastern end of the embankment.
	var outing=f.g.outing
	f.sky(17.6)
	var centre:=Curve2D.new()
	for pt:Vector2 in [Vector2(491.05,23.84),Vector2(568.9,-63.25),Vector2(581.02,-72.62),Vector2(596.74,-78.51),Vector2(613.71,-79.67),Vector2(646.05,-80.96)]:
		centre.add_point(pt)
	var start:=centre.sample_baked(99.)
	var dir:=start.direction_to(centre.sample_baked(100.))
	f.snap(start+Vector2(-dir.y,dir.x)*2.2,atan2(-dir.x,-dir.y),-.204)
	f.hud.root.show()
	await f.wait_frames(14)
	f.key(KEY_B)
	f.test(outing.mode=="bike","mount on the bank")
	if outing.mode!="bike":return
	var ride=outing.ride
	var stopped:=false
	var peak:=.0
	f.begin("cycle")
	hold(KEY_SHIFT,true)
	for i in 249:
		var here:=Town.v2(f.w.position)
		var offset:=centre.get_closest_offset(here)
		var goal:=centre.sample_baked(offset+6.)
		var d:=centre.sample_baked(offset+4.).direction_to(centre.sample_baked(offset+8.))
		goal+=Vector2(-d.y,d.x)*2.2
		var aim:=angle_difference(ride.heading,atan2(here.x-goal.x,here.y-goal.y))
		f.w.auto=Vector2(-clampf(aim*3.,-1.,1.),-1. if i<199 else .0)
		if i==95:f.key(KEY_V)
		if i==199:hold(KEY_SHIFT,false)
		if i==211:hold(KEY_SPACE,true)
		outing.movement(f.FRAME)
		peak=maxf(peak,ride.speed)
		stopped=stopped or ride.blocked
		await f.next()
	hold(KEY_SPACE,false)
	f.end()
	f.w.auto=Vector2.ZERO
	print("Lakeside sprint %.2f m, peak %.1f km/h, final %.2f km/h"%[ride.travelled,peak*3.6,ride.speed*3.6])
	f.test(peak>7. and ride.travelled>35. and not stopped,"embankment bend on bicycle")
	f.key(KEY_B)

func run(f)->void:
	await turn(f,Vector2(6.83,445.27),Vector2(.72439,.68939),1.,15.2,"right")
	await turn(f,Vector2(-188.97,-20.58),Vector2(-.73291,-.68033),-1.,18.7,"left")
	await cycle(f)
