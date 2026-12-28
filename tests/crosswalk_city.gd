extends "res://tests/residents.gd"
## Verify the shared city simulation. The same pedestrian interacts with the
## player and the live fleet including bus service, lamps and queued traffic.
const Contacts=preload("res://game/leisure/car_contacts.gd")
const SAMPLES:=[66,70,71,73,28,29,24,41,44,60,75,1,3,7,9,16,25,26,32,35,43,47,55,64,72,74,76]
const DT:=.085
var actions:=0
var brakes:=0
var phase_errors:=0
var foot_gap:=INF
var gap:=INF
var samples:=0
var last_frame:={}
var shots:={}
var observed:={}
var road
var street
var busy:={}
var answered:=false
var waiting_car:=false
var yielded:=false

func advance(speed:=.0,brake:=false)->void:
	var pos:=Town.v2(w.position)
	if g.outing.drive.active:
		g.outing.drive.advance(w,DT,Vector2(.0,-speed),brake,.0)
		pos=Town.v2(w.position)
		g.outing.drive.update_pose(w,DT,g.sky.night)
		if visible:
			var drive=g.outing.drive
			g.outing.gauge.show_speed(drive.speed,drive.travelled,drive.gear)
		g.outing.update(DT)
	p.tick(DT,w.cam.global_position,g.sky.night)
	street.service(g.sky.hour,pos)
	if g.outing.drive.active:g.outing.drive.guard_traffic(w,DT)
	road.guard(p,DT)
	brakes+=road.braking
	street.move(DT,pos)
	p.transit.follow(p)

func distances(s,r)->void:
	var a=r.a
	samples+=1
	for b in p.nearby_idlers+p.locals:
		if b.off or b==a or absf(a.y-b.y)>1.24:continue
		var distance:float=b.xz.distance_to(a.xz)
		if distance<foot_gap:
			foot_gap=distance
			if distance<.56:print("Sidewalk conflict ",s.id," ",r.stage," ",r.a.uid," ",b.uid," ",b.role," gap ",distance)
	for car in street.fleet:
		if not car.online or car.position.distance_squared_to(a.xz)>13.*13.:continue
		var rel:Vector2=a.xz-car.position
		var dist:=sqrt(Contacts.solid_distance(rel,car.ahead,car.half,1.273 if car.group==2 else .924))
		if dist<gap and dist<.34:print("Clearance ",s.id," ",r.stage," group ",car.group," gap ",dist)
		gap=minf(gap,dist)
	if not road.crossing(a.uid):return
	var was:bool=last_frame.get(a.uid,false)
	if not was and s.phase_id>=0:
		var t:=fposmod(street.cycle+22.*s.phase_id,44.)
		if t<20.5 or t>42.5:
			phase_errors+=1
			print("Crossed on wrong phase ",t," ",s.id)
	last_frame[a.uid]=true
	busy[s.id]=true

func setup_at(s)->bool:
	var location:Vector2=s.center+s.axis*4.+s.across*(s.edge+1.11)
	for side:float in [1.,-1.]:
		for angle:float in [4.1,-4.3,6.37,-6.49]:
			var q:Vector2=s.center+s.axis*angle+s.across*(s.edge+.7)*side
			if not p.passable(q,p.height(q)):continue
			location=q
			break
	snap(location)
	w.cam.fov=52.
	stand(location,Vector3(s.center.x,p.height(s.center)+.91,s.center.y))
	street.service(g.sky.hour,location,true)
	step(2)
	return s.state>0

func crossing(s,watch:bool)->void:
	var before:=0
	for r in s.agents:before+=r.completed
	var board:=false
	var drivers:=0
	var peak:=0
	var closest:=INF
	var waited:=.0
	for n in (1090 if not visible else 740):
		advance()
		drivers+=road.braking
		var moving:=0
		for r in s.agents:
			var a=r.a
			if a.off:continue
			distances(s,r)
			if not road.crossing(a.uid):
				last_frame[a.uid]=false
				continue
			moving+=1
			var d:float=a.xz.distance_to(s.center)
			closest=minf(closest,d)
			var camdist:float=a.xz.distance_to(Town.v2(w.position))
			if not answered and camdist<4.64 and camdist>1.82 and p.social.locked<=.0:
				look(p.social.head(a))
				if p.social.focus(p,w.cam.global_position,-w.cam.global_basis.z)==a:
					key(KEY_V)
					test(p.social.speaker==a and a.held_for<=.0,"answer while continuing to the opposite kerb")
					answered=true
				look(Vector3(s.center.x,p.height(s.center)+.91,s.center.y))
			if watch and not board and d<1.78:
				var target:=Vector3(a.xz.x,a.y+1.,a.xz.y)
				look(target)
				var result:Dictionary=p.social.moments.find(p,w.cam)
				if result.get("id","")=="cross":observed[s.id]=true
				if visible:
					w.cam.fov=39.
					hud.root.hide()
					g.set_process(false)
					await show("crossing_"+str(s.id))
					g.set_process(true)
					w.cam.fov=52.
				board=true
				shots[s.id]=true
		peak=maxi(peak,moving)
		waited+=DT
		if visible and board and moving==0:break
		if not visible and n>=739 and moving==0:
			var done:=0
			for r in s.agents:done+=r.completed
			if done>before:break
	var after:=0
	for r in s.agents:after+=r.completed
	actions+=after-before
	if s.id in [29,41,43,47] or after==before:
		for r in s.agents:
			print("Corner ",s.id," ",r.stage," elapsed ",r.elapsed," off ",r.a.off," state ",r.a.state," at ",r.a.xz," along ",r.along," blocked ",r.blocked," side ",r.side," priority ",r.a.priority," cycle ",street.cycle," clear ",road.Traffic.clear(s))
	print("Zebra ",s.id," phase ",s.phase_id," peak ",peak," completions ",after-before," brakes ",drivers," nearest ",snappedf(closest,.01)," elapsed ",snappedf(waited,.1))
	w.cam.fov=w.fov

func motor(s)->bool:
	var heading:Vector2=s.axis
	var approach=s.center-heading*12.7+s.across*minf(2.07,s.width*.22)
	snap(approach,atan2(-heading.x,-heading.y))
	step(5)
	key(KEY_C)
	var car=g.outing.drive
	if not car.active:return false
	var lead:float=Contacts.forward(car.heading).dot(s.center-Town.v2(w.position))
	var bias:float=absf(Contacts.forward(car.heading).cross(s.center-Town.v2(w.position)))
	if lead<7.6 or lead>20.3 or bias>s.width*.44:
		g.outing.reset()
		return false
	var gap_to_car:=INF
	var closest_speed:=INF
	var braking:=0
	var min_speed:=INF
	var peak_speed:=.0
	var traversed:=false
	var paused:=false
	var speed:=.0
	for i in 828:
		var d:float=Contacts.forward(car.heading).dot(s.center-Town.v2(w.position))
		if d< -3.2 and traversed:break
		if d<2.8 and not traversed:break
		var near:=false
		for r in s.agents:
			if r.a.off or r.stage!="cross":continue
			var front:=Contacts.forward(car.heading)
			var rel:Vector2=r.a.xz-Town.v2(w.position)
			var separation:=sqrt(Contacts.solid_distance(rel,front,Contacts.LENGTH,Contacts.WIDTH))
			if separation<gap_to_car:
				gap_to_car=separation
				closest_speed=car.speed
			near=true
			var incoming:=absf(front.cross(rel))
			if incoming<4.2 and front.dot(rel)>1. and not traversed:
				traversed=true
				key(KEY_TAB)
				speed=.6
			if incoming<1.68 and traversed and not paused and d<12.:
				paused=true
				key(KEY_V)
				if visible:
					g.set_process(false)
					await show("crossing_driver")
					g.set_process(true)
		advance(speed if traversed else .0,not traversed)
		peak_speed=maxf(peak_speed,car.speed)
		if car.yielding and absf(car.speed)<.01 and near:yielded=true
		if traversed and near and car.braking and peak_speed>.51:
			braking+=1
			min_speed=minf(min_speed,absf(car.speed))
		if traversed and not near and d<-.012:break
	if traversed:
		test(gap_to_car>.34,"safe in a city car at "+str(s.id))
		print("Driver ",s.id," nearest pedestrian ",gap_to_car," travel ",car.travelled," horn ",paused," braking ",braking," slowest ",min_speed," closest speed ",closest_speed," peak ",peak_speed," yielded ",yielded)
	g.outing.reset()
	return traversed and paused

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	g.staging=true
	hud.root.hide()
	p.level=2
	screen_prefix="res://build/visit_"
	sky(10.27)
	road=p.crosswalks
	street=w.town.streets
	var sites:=[]
	for s in road.spots:
		if s.state<0:continue
		if setup_at(s):sites.append(s.id)
	print("Crossing inventory ",sites.size()," of ",road.spots.size()," ",sites)
	for id in SAMPLES:
		if not id in sites:continue
		var s=road.spots[id]
		setup_at(s)
		await crossing(s,shots.size()<6)
		if visible and shots.size()>=6:break
	test(busy.size()>=(4 if visible else 8),"walk on busy streets")
	test(phase_errors==0,"pedestrians respect lights")
	test(foot_gap>=.54 and gap>.34,"people and traffic have room")
	test(observed.size()>0,"crossing in camera")
	if not visible:test(answered,"greet on a crossing")
	hud.root.show()
	for id in SAMPLES:
		if not id in sites:continue
		var s=road.spots[id]
		if await motor(s):
			waiting_car=true
			if visible or yielded:break
	test(waiting_car,"a driver meets a crossing pedestrian")
	if not visible:test(yielded,"coast to the stop line and allow a full crossing")
	print("CROSSWALKS ",sites.size()," sites, ",busy.size()," busy, ",actions," walks, ",brakes," brake frames, ",samples," samples, gap ",gap," kerb ",foot_gap," greeted ",answered," car ",waiting_car," photo ",observed.size(),", ",checks," checks, ",problems," problems ",pictures," frames")
	g.staging=false
	return int(problems>0)
