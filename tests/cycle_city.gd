extends SceneTree
## Capture the real player's view in town. Run with the shared city wrapper,
## --fixed-fps 30 --script res://tests/cycle_city.gd -- <label> [movie].
const DIR:="res://build/novellas/cycle/"
const INTERVAL:=1./30.
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var w:Walker
var out
var ride
var label:="road"
var checks:=0
var failures:=0
var frames:=0

func _initialize()->void:run.call_deferred()

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	push_error(what)

func light(hour:float,weather:=1,season:=1)->void:
	g.sky.climate.configure(season,weather,true)
	g.sky.set_hour(hour,true)

func tick(n:int,action:Vector2)->void:
	w.auto=action
	for j in n:
		out.movement(INTERVAL)
		out.update(INTERVAL)
	w.auto=Vector2.ZERO

func update_detail()->void:
	g.flora.follow(w.cam.global_position)
	g.town.lamp_halos.step(w.cam.global_position,g.sky.night)
	g.town.light_near(w.cam.global_position,g.sky.night)
	g.town.streets.detail(g.town,w.cam.global_position,1.)

func snap(tag:String)->void:
	if DisplayServer.get_name()=="headless":return
	update_detail()
	for i in 12:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(DIR+label+"_"+tag+".jpg",.982)==OK,"Save "+tag)
	print(tag,"   ",w.position,"   v ",snappedf(ride.speed,.01),"   angle ",snappedf(ride.steering,.01))

func stand(at:Vector2,yaw:float,pitch:float)->void:
	w.put(at.x,at.y,yaw,pitch)
	w.active=true
	g.people.reset()
	g.hud.say("")
	g.hud.place.modulate.a=.0

func town()->void:
	light(15.85,2)
	stand(Vector2(291.96,299.04),-.761,-.095)
	out.choose("bike")
	verify(out.mode=="bike","mount on the promenade")
	if out.mode!="bike":return
	tick(69,Vector2.UP)
	verify(ride.travelled>1.3 and out.gauge.counter.visible,"regular riding")
	await snap("day")
	w.pitch=-.62
	tick(3,Vector2.ZERO)
	await snap("handle")
	out.key(KEY_V)
	tick(2,Vector2.ZERO)
	verify(out.fx.bell_gap>.0,"bell")
	await snap("bell")
	w.pitch=-1.24
	tick(3,Vector2.UP)
	await snap("pedals")
	w.pitch=-.52
	tick(6,Vector2(.58,-1.))
	verify(ride.steering<-.03,"turn")
	await snap("turn")
	var previous:float=ride.speed
	tick(6,Vector2.DOWN)
	verify(ride.brake_pressure>.59 and ride.speed<previous,"brake lever input")
	await snap("brake")
	tick(44,Vector2.ZERO)
	out.key(KEY_H)
	w.pitch=-.405
	light(15.0,4)
	tick(1,Vector2.ZERO)
	await snap("rain")
	light(12.0,2,3)
	tick(1,Vector2.ZERO)
	await snap("winter")
	light(22.8)
	w.pitch=-.277
	tick(1,Vector2.ZERO)
	verify(ride.bicycle.lamp.visible,"headlamp")
	await snap("dark")
	out.reset()
	light(14.32,2)
	stand(Vector2(312.97,-202.73),-.127,-.445)
	var rental:=w.town.get_node_or_null("RentalBicycle") as Node3D
	verify(rental and rental.visible,"bicycle outside rental booth")
	await snap("parked")
	stand(Vector2(312.795,-203.56),-.329,-.65)
	await snap("rack")
	stand(Vector2(311.96,-203.36),-.413,-.247)
	out.update(INTERVAL)
	verify(out.rental and out.use_action() and out.mode=="bike","take the rental")
	if out.mode=="bike":
		verify(rental and not rental.visible,"no duplicate")
		tick(40,Vector2.UP)
		verify(ride.travelled>.51,"exit kiosk")
		await snap("rent")
		out.reset()
		verify(rental and rental.visible,"return rental")

func waterfront()->void:
	# Ride the lakeside bend including sprint, changing grip, bell and stop.
	light(17.32,2)
	var route:=Curve2D.new()
	for pt:Vector2 in [Vector2(491.05,23.84),Vector2(568.9,-63.25),Vector2(581.02,-72.62),Vector2(596.74,-78.51),Vector2(613.71,-79.67),Vector2(646.05,-80.96)]:
		route.add_point(pt)
	var start:=route.sample_baked(99.)
	var dir:=start.direction_to(route.sample_baked(100.))
	stand(start+Vector2(-dir.y,dir.x)*2.2,atan2(-dir.x,-dir.y),-.212)
	out.choose("bike")
	verify(out.mode=="bike","mount at the lake")
	if out.mode!="bike":return
	out.key(KEY_H)
	tick(35,Vector2.UP)
	update_detail()
	for j in 17:await process_frame
	var peak:=.0
	var halted:=false
	for i in 225:
		var here:=Town.v2(w.position)
		var offset:=route.get_closest_offset(here)
		var goal:=route.sample_baked(offset+6.)
		var d:=route.sample_baked(offset+4.).direction_to(route.sample_baked(offset+8.))
		goal+=Vector2(-d.y,d.x)*2.2
		var aim:=angle_difference(ride.heading,atan2(here.x-goal.x,here.y-goal.y))
		var steering:=-clampf(aim*3.,-1.,1.)
		var glance:=smoothstep(24.,71.,i)*(1.-smoothstep(90.,143.,i))
		w.pitch=-.222-.377*glance-.193*smoothstep(148.,195.,i)
		if i==65:out.key(KEY_V)
		ride.advance(w,INTERVAL,Vector2(steering,-1. if i<161 else .0),true,i>=180,.0)
		ride.update_pose(w,INTERVAL,g.sky.night)
		out.update(INTERVAL)
		peak=maxf(peak,ride.speed)
		halted=halted or ride.blocked
		if i%6==0:update_detail()
		await process_frame
		await RenderingServer.frame_post_draw
		var filename:=DIR+label+"/%04d.jpg"%i
		verify(root.get_texture().get_image().save_jpg(filename,.968)==OK,"frame")
		frames+=1
	verify(ride.travelled>35. and peak>7. and not halted and ride.speed<.12,"lake sprint and complete stop")
	print("Lakeside ",ride.travelled," m, ",peak*3.6," km/h. Finished at ",ride.speed)
	out.reset()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	label=args[0]
	DirAccess.make_dir_recursive_absolute(DIR+label)
	g=Stage.new()
	g.tour.append("test_cycle")
	root.add_child(g)
	await g.assembled
	w=g.walker
	out=g.outing
	ride=out.ride
	g.set_process(false)
	w.set_process(false)
	g.hud.close()
	g.hud.black.hide()
	g.hud.root.show()
	g.pause(false)
	g.staging=false
	await town()
	if args.has("movie") and DisplayServer.get_name()!="headless":await waterfront()
	print("Cycle city ",checks," checks, ",frames," frames, ",failures," failures.")
	quit(1 if failures>0 else 0)
