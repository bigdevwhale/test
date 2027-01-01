extends SceneTree
## Godot --path . --single-threaded-scene --script res://tests/driving_hud.gd -- --city
## to exercise the real schedule, cockpit, parked cars, pedals and turn guidance.
const BASE:="res://build/novellas/driving/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var w:Walker
var out
var ui
var checks:=0
var failed:=0
var capture:=false

func _initialize()->void:
	call_deferred("run")

func verify(v:bool,msg:String)->void:
	checks+=1
	if v:return
	failed+=1
	push_error(msg)

func snap(tag:String)->void:
	if not capture:return
	g.flora.follow(w.cam.global_position)
	g.town.lamp_halos.step(w.cam.global_position,g.sky.night)
	g.town.light_near(w.cam.global_position,g.sky.night)
	g.town.streets.detail(g.town,w.cam.global_position,1.)
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(BASE+tag+".jpg",.96)==OK,"Save "+tag)

func step(n:int)->void:
	for i in n:
		out.movement(.03333)
		out.update(.03333)

func start(p:Vector2,yaw:float)->void:
	w.put(p.x,p.y,yaw,-.095)
	w.active=true
	g.people.reset()
	g.hud.say("")
	g.hud.place.modulate.a=.0

func walk()->void:
	start(Vector2(291.96,299.04),-.761)
	out.travel_hint()
	step(127)
	verify(ui.group!=null,"Missing Q I M")
	await snap("walk")
	out.choose("bike")
	verify(out.mode=="bike" and ui.counter.visible,"Mount bicycle")
	if out.mode!="bike":return
	w.auto=Vector2.UP
	step(69)
	w.auto=Vector2.ZERO
	print("Pedal ",ui.counter.kmh," km/h   ",out.ride.travelled," m")
	verify(out.ride.travelled>.4 and ui.counter.gear==-2,"Rolling bicycle")
	await snap("bike")
	step(110)
	verify(not ui.group,"Bike shortcuts expired")
	out.reset()
	verify(not ui.counter.visible and not ui.group,"Cleared bicycle")

func road()->void:
	start(Vector2(292.,299.),-.46)
	out.choose("car")
	verify(out.mode=="car","Start car")
	if out.mode!="car":return
	var drive=out.drive
	var tips=g.people.social.tips
	var place:String="Маяк"
	for k:String in tips.points:
		tips.waypoint(k,tips.points[k])
		out.navigate(.23)
		if out.route.state=="road" and absf(out.route.turn)<2. and out.route.before>68. and absf(out.route.turn)>.3:
			place=k
			break
	tips.waypoint(place,tips.points[place])
	step(7)
	for i in 185:
		if not drive.entry.active:break
		step(1)
	step(18)
	print("Road ",w.position," ",out.route.state," ",out.guide.direction.text)
	verify(out.guide.visible and out.guide.destination.text==place,"Real route")
	await snap("start")
	w.auto=Vector2.UP
	step(87)
	w.auto=Vector2.ZERO
	print("Car ",ui.counter.kmh," km/h   ",drive.travelled," m    ",ui.counter.gear)
	verify(ui.counter.gear==drive.gear and absf(ui.counter.kmh-absf(drive.speed)*3.6)<.56,"Speed and gear")
	await snap("road")
	out.key(KEY_TAB)
	step(12)
	verify(ui.compact and drive.view_mode==1,"Cockpit")
	await snap("cockpit")
	step(82)
	verify(not ui.group and not ui.chip,"Driving shortcuts cleared")
	await snap("clear")
	out.key(KEY_H)
	step(2)
	verify(not ui.visible,"Hide HUD")
	out.key(KEY_H)
	step(2)
	verify(ui.visible and ui.counter.visible,"Restore HUD")
	tips.waypoint("Вне карты",Vector2(20000,20000))
	out.navigate(.33)
	verify(out.route.state=="unavailable" and not out.guide.direction.text.is_empty(),"Unreachable")
	await snap("unavailable")
	tips.waypoint("Рядом",Town.v2(w.position))
	out.navigate(.21)
	verify(out.route.state=="park" and out.guide.visible,"On foot")
	await snap("park")
	out.reset()
	verify(not ui.counter.visible and not out.guide.visible,"Cleared car")

func parked()->void:
	var street=w.town.streets
	var garage=out.drive.garage
	for i in street.stalls.size():
		if street.stall_model[i]!=37:continue
		var candidate:Dictionary=garage.stall_choice(street,i)
		var heading:=Town.v2(candidate.at.basis.z).normalized()
		var p:=Town.v2(candidate.at.origin)
		var q:=p+heading.orthogonal()*2.9+heading*2.7
		if w.town.push(q,candidate.at.origin.y).distance_squared_to(q)>.001:continue
		start(q,atan2(q.x-p.x,q.y-p.y))
		w.put(q.x,q.y,w.yaw,-.19)
		step(19)
		if out.vehicle_card.visible and out.vehicle_card.plate_box.visible:
			print("Choice ",out.vehicle_card.caption.text)
			await snap("pick")
			return
	verify(false,"Parked selection")

func bus()->void:
	var street=w.town.streets
	var coach=street.line
	var s:float=coach.trip.stops[2]
	var p:Vector2=coach.trip.point(s)
	var at:Transform3D=street.aligned(p,coach.trip.heading(s))
	var q:=at*Vector3(-3.71,.0,4.52)
	start(Town.v2(q),atan2(-at.basis.x.x,-at.basis.x.z))
	street.service((float(street.DEPARTURES[3])+street.LEG_MINUTES*(s-58.)/coach.trip.station)/60.,p,true)
	for i in 790:
		street.move(.05,Town.v2(q))
		if coach.doors>.7:break
	out.choose("car")
	verify(out.mode=="bus","Board no. 5")
	if out.mode!="bus":return
	step(55)
	verify(ui.passenger.visible and ui.passenger.opened,"Doors open")
	print("Line 5  ",ui.passenger.names)
	await snap("doors")
	for i in 330:
		out.movement(.07)
		street.move(.07,coach.position,true)
		out.bus.follow(w,.0)
		out.update(.07)
		if coach.v>3.1:break
	verify(not ui.passenger.opened and ui.passenger.stop!=s,"Distance to next platform")
	await snap("bus")
	out.key(KEY_C)
	step(18)
	verify(ui.passenger.requested,"Requested stop")
	await snap("leave")
	out.key(KEY_C)
	step(2)
	verify(not ui.passenger.requested,"Cancelled departure")
	out.reset()
	verify(not ui.passenger.visible and not ui.group,"Cleared bus")

func run()->void:
	if "--city" not in OS.get_cmdline_user_args():
		print("Supply -- --city for the driving HUD test.")
		quit()
		return
	capture=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE))
	g=Stage.new()
	g.tour=PackedStringArray(["test_driving"])
	root.add_child(g)
	await g.assembled
	w=g.walker
	out=g.outing
	ui=out.gauge
	g.set_process(false)
	w.set_process(false)
	g.hud.close()
	g.hud.black.hide()
	g.hud.root.show()
	g.pause(false)
	g.staging=false
	g.sky.climate.configure(1,1,true)
	g.sky.set_hour(17.12,true)
	await walk()
	await road()
	await parked()
	await bus()
	print("Driving HUD ",checks," checks, ",failed," errors")
	quit(1 if failed>0 else 0)
