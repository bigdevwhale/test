extends RefCounted
## Speech is contextual to the pedestrian. The driver doesn't narrate a
## collision. The nearest witness with a sight line may call out once.
const Person=preload("res://game/residents/person.gd")
const ROAD_LINES:=["bang","driver","brush","yield"]
var serial:=-1
var noise:=false
var location:=Vector3.ZERO
var force:=.0
var grazing:=false
var waiting:Array[Person]=[]
var elapsed:=-1.
var comment:=.0
var pause:=.0
var yielded:=.0
var previous_speed:=.0
var offered_spot:=-1
var thanks:=.0
var glances:=0
var remarks:=0
var courtesies:=0

func reset()->void:
	noise=false
	waiting.clear()
	elapsed=-1.
	comment=.0
	pause=.0
	clear_stop()
	thanks=.0

func clear_stop()->void:
	previous_speed=.0
	offered_spot=-1
	yielded=.0

static func available(s,p,a:Person,key:String)->bool:
	return not a.young and not a.off and a.response<=.0 and a.greet_left<=.0 and a.speak_for<=.0 and s.lines.get(a.voice,{}).has(key) and p.local_seconds>=float(s.same_phrase.get(a.voice+key,-1.))

static func free_to_speak(s)->bool:
	return s.priority<=.0 and s.speaking_now<=.0 and not s.question and not s.next_speaker

func collision(s,p,hit:Dictionary)->void:
	serial=int(hit.serial)
	var slide:float=hit.slide
	var scrape:bool=slide>2.9 and (hit.closing<2.1 or absf(hit.at.x)>.92 and slide>1.75*hit.closing)
	var energy:=maxf(hit.closing,slide*.34 if scrape else .0)
	if energy<1.46:return
	noise=energy>3.47
	if elapsed>=.0 and energy<force+1.23:return
	# Keep the pending witness's words and gaze tied to the same impact.
	grazing=scrape
	location=hit.point
	force=energy
	waiting.clear()
	var radius:=lerpf(5.4,17.4,smoothstep(1.47,11.,energy))
	for a:Person in p.visible_people:
		if a.off or a.greet_left>.0 or a.xz.distance_squared_to(Town.v2(location))>radius*radius:continue
		if absf(s.head(a).y-location.y)>3.72:continue
		if a.role=="transit" and a.sit>.3:continue
		if s.clear_path(location+Vector3.UP*.28,s.head(a)):
			waiting.append(a)
	elapsed=.0 if not waiting.is_empty() else -1.
	comment=.55+minf(.257,energy*.024)

func watch(s,p,dt:float)->void:
	if elapsed<.0:return
	var at:=Town.v2(location)
	elapsed+=dt
	var radius:=lerpf(6.6,10.74,smoothstep(1.5,8.,force))
	var best:=radius*radius
	var candidate:Person
	var key:=""
	for a in waiting:
		if a.off or a.greet_left>.0:continue
		var distance:=a.xz.distance_squared_to(at)
		var latency:=.127+.214*a.beat+.008*sqrt(distance)
		if elapsed>=latency and elapsed-dt<latency:
			glances+=1
			a.look_at=at
			a.look_pitch=location.y+.35-s.head(a).y
			a.observation=1.09+a.energy*.682+minf(.93,force*.058)
			a.heard=a.observation
			a.startled=.68 if force>3.8 else .36
			if distance<25. and not a.seat:a.yielding=maxf(a.yielding,1.34)
		if elapsed<comment or pause>.0 or not free_to_speak(s) or distance>best:continue
		if a.xz.distance_squared_to(p.road_origin)>115. or a.facing.dot(a.xz.direction_to(at))<-.52:continue
		var request:="brush" if grazing else "driver" if distance<32. and force>3.5 else "bang"
		if not available(s,p,a,request):continue
		candidate=a
		best=distance
		key=request
	if elapsed<comment:return
	if candidate and s.say(candidate,key)>.0:
		remarks+=1
		pause=7.6
	waiting.clear()
	elapsed=-1.

static func crossing_ahead(p,id:int)->float:
	# Intersect the actual lane, not the road of a neighbouring crossing.
	var stripe=p.crosswalks.spots[id]
	var along:float=p.road_direction.dot(stripe.axis)
	if absf(along)<.8:return INF
	var delta:Vector2=stripe.center-p.road_origin
	var reach:=delta.dot(stripe.axis)/along
	if reach<4.08 or reach>9.75:return INF
	var offset:=absf((delta-p.road_direction*reach).dot(stripe.across))
	return reach if offset<stripe.width*.5 else INF

func approach(p,dt:float,drive)->void:
	# The limiter may pulse only briefly. Also recognise a driver who
	# already braked for a person looking both ways at the kerb.
	if p.bell or drive.speed<-.02 or (drive.blocked and not drive.yielding):
		clear_stop()
		return
	var before:=previous_speed
	previous_speed=drive.speed
	yielded=maxf(.0,yielded-dt)
	if drive.yielding:
		offered_spot=-1
		yielded=2.7
		return
	if offered_spot>=0 and previous_speed>before+.55*dt:yielded=.0
	if not drive.braking or before<1.6 or previous_speed>4.2 or before-previous_speed<1.35*dt:return
	var nearest:=INF
	for a:Person in p.visible_people:
		if a.off or a.role!="cross":continue
		var r=p.crosswalks.residents.get(a.uid)
		if not r or r.stage not in ["look","yield","cross"] or r.reverse or r.alarm>.0:continue
		var reach:=crossing_ahead(p,r.id)
		if reach>=nearest:continue
		nearest=reach
		offered_spot=r.id
		yielded=2.7

func courtesy(s,p,dt:float,drive)->void:
	approach(p,dt,drive)
	if yielded<=.0 or thanks>.0 or p.road_speed>1.25 or not free_to_speak(s):return
	if offered_spot>=0 and (p.road_speed>.57 or crossing_ahead(p,offered_spot)==INF):return
	var best:=81.
	var first:Person
	for a:Person in p.visible_people:
		if a.role!="cross" or not available(s,p,a,"yield"):continue
		var r=p.crosswalks.residents.get(a.uid)
		if not r or r.stage!="cross" or r.reverse or r.alarm>.0 or r.elapsed<.43 or r.elapsed>3.34:continue
		if offered_spot>=0 and r.id!=offered_spot:continue
		var delta:Vector2=a.xz-p.road_origin
		var d:=delta.length_squared()
		if d>best or p.road_direction.dot(delta)<1.9 or a.facing.dot(delta.normalized())>.48:continue
		if not s.clear_path(p.player.position+Vector3.UP*1.12,s.head(a)):continue
		first=a
		best=d
	if first and s.say(first,"yield")>.0:
		first.react("thanks",1.58,p.road_origin)
		courtesies+=1
		thanks=11.4

func tick(s,p,dt:float)->void:
	noise=false
	pause=maxf(.0,pause-dt)
	thanks=maxf(.0,thanks-dt)
	if not p.road_user or p.bicycle:
		clear_stop()
		waiting.clear()
		elapsed=-1.
		return
	var drive=p.player.outing.drive
	var hit:Dictionary=drive.hit
	if not hit.is_empty() and int(hit.serial)!=serial:
		clear_stop()
		collision(s,p,hit)
	watch(s,p,dt)
	if elapsed<.0 and pause<=.0:courtesy(s,p,dt,drive)
