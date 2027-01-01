extends RefCounted
## A passer-by can spot an acquaintance coming the other way, or turn to
## watch a nearby event. These glances never stop a walk or occupy a hand
## that is already holding something. A player greeting always wins.
const Person=preload("res://game/residents/person.gd")
const EXCHANGES:=["actor","reply","yes","near","family","home","together","shortcut","scenic","remember","story","turn","later","pond","walkthere","slush","mind"]
const ELIGIBLE:=["walk","commute","camera","run","phone","call","cup","bag","leash","couple","family","stroller"]
var first:Person
var second:Person
var elapsed:=.0
var lag:=.0
var cooldown:=.0
var next:=.0
var watch_at:=.0
var remembered:Dictionary={}
var noticed:Dictionary={}
var greetings:=0
var replies:=0
var glances:=0
var last_topic:=""
var exchanges:=0

func reset()->void:
	first=null
	second=null
	remembered.clear()
	noticed.clear()
	cooldown=.0
	next=.0
	watch_at=.0
	elapsed=.0

static func attentive(a:Person,responding:=false)->bool:
	return not a.off and a.greet_left<=.0 and a.aware<=.0 and a.heard<=.0 and (responding or a.speak_for<=.0) and a.yielding<=.0 and a.held_for<=.0

static func watch(a:Person,target:Vector2,y:float,length:float)->void:
	a.observation=length
	a.look_at=target
	a.look_pitch=y-(a.y+a.eyes_high-.47*a.sit)

func speaking(p)->void:
	# Continue an audible question or answer across the pair's silent
	# animation beats, including the moment the listener starts answering.
	var social=p.social
	var a:Person=social.speaker
	if not a or social.priority>.0 or a.greet_left>.0 or a.speak_for<=.0:return
	if social.sounded not in EXCHANGES and not social.sounded.begins_with("duet_"):return
	if a.role not in ["talk","family","couple","play"]:return
	var b:Person=social.other(a)
	if not b or b.off or a.xz.distance_squared_to(b.xz)>6.5:return
	if a.job not in ["talk","listen","walk"] or b.job not in ["talk","listen","walk"]:return
	# They may have just noticed a passer-by before speaking. Let the
	# conversation reclaim attention unless there's a real interruption.
	if a.heard>.0 or b.heard>.0 or b.greet_left>.0:return
	a.aware=.0
	b.aware=.0
	if not attentive(b):return
	a.job="talk"
	b.job="listen"
	watch(a,b.xz,social.head(b).y,.23)
	watch(b,a.xz,social.head(a).y,.34)

func eligible(p,a:Person)->bool:
	if a.young or not attentive(a) or a.observation>.0 or a.umbrella>.0:return false
	if a.moving:
		if a.role not in ELIGIBLE or a.pace<.58 or a.job not in ["walk","cup","bag","leash","stroller"]:return false
	else:
		if a.role not in ["wait","rest","cup","camera"] or a.pace>.16 or a.job not in ["idle","sit","cup","wait"]:return false
	if a.xz.distance_squared_to(p.road_origin)>18.*18.:return false
	return float(remembered.get(a.uid,.0))<=p.local_seconds

static func recorded(lines:Dictionary,caller:Person,listener:Person)->bool:
	return caller.voice!=listener.voice and lines.get(caller.voice,{}).has("friend") and lines.get(listener.voice,{}).has("fine")

func can_greet(p,caller:Person,listener:Person)->bool:
	var s=p.social
	if not recorded(s.lines,caller,listener):return false
	if caller.xz.distance_squared_to(p.road_origin)>44. or listener.xz.distance_squared_to(p.road_origin)>59.:return false
	if float(s.same_phrase.get(caller.voice+"friend",-1.))>p.local_seconds:return false
	if float(s.same_phrase.get(listener.voice+"fine",-1.))>p.local_seconds:return false
	return s.clear_path(p.player.cam.global_position,s.head(caller))

func welcome(p)->void:
	var s=p.social
	if p.road_user or s.priority>.0 or s.quiet>1.62 or s.speaking_now>.0 or s.next_speaker or s.question:return
	if first.response>.0 or second.response>.0:return
	# Keep the more relaxed initiator when possible. A neighbour who
	# only has a recorded question can be the one to greet first.
	if not can_greet(p,first,second):
		if not can_greet(p,second,first):return
		var caller:=second
		second=first
		first=caller
	var length:float=s.say(first,"friend")
	if length<=.0:return
	exchanges+=1
	s.next_speaker=second
	s.followup="fine"
	s.delay=length+.19+.12*second.beat

func meet(p)->void:
	var choices:Array[Person]=[]
	for a in p.visible_people:
		if eligible(p,a):choices.append(a)
	for i in choices.size():
		var a:=choices[i]
		for j in range(i+1,choices.size()):
			var b:=choices[j]
			if not a.moving and not b.moving:continue
			if a.moving and b.moving and a.facing.dot(b.facing)>-.32:continue
			var distance:=a.xz.distance_to(b.xz)
			if distance<2.74 or distance>6.24:continue
			var heading:=a.xz.direction_to(b.xz)
			if a.facing.dot(heading)<(.57 if a.moving else .015) or b.facing.dot(heading)>(-.57 if b.moving else -.015):continue
			if a.moving and b.moving and absf(heading.cross(a.facing))>.66:continue
			if absf(a.y-b.y)>.82:continue
			# Pair IDs are stable. Two strangers do not start greeting one
			# another just because their paths overlap for several frames.
			var chance:=fposmod(mini(a.uid,b.uid)*.23839+maxi(a.uid,b.uid)*.66719,1.)
			if chance>.427:continue
			if not p.social.clear_path(p.social.head(a),p.social.head(b)):continue
			first=a if a.run<b.run or a.run==b.run and a.beat<b.beat else b
			second=b if first==a else a
			elapsed=.0
			cooldown=4.46+3.26*a.energy
			remembered[a.uid]=p.local_seconds+57.
			remembered[b.uid]=p.local_seconds+64.
			greetings+=1
			welcome(p)
			lag=.227+.142*second.beat
			return

func answer(p,dt:float)->void:
	if not first:return
	if p.road_origin.distance_squared_to(first.xz)>481.:
		first=null
		second=null
		return
	var before:=elapsed
	elapsed+=dt
	var distance:=first.xz.distance_to(second.xz)
	var close:=distance<1.17 or distance>7.44
	var mutually_visible:=first.facing.dot(first.xz.direction_to(second.xz))>-.14 and second.facing.dot(second.xz.direction_to(first.xz))>-.14
	var dialogue:bool=p.social.priority<=.0 and p.social.sounded=="friend" and p.social.speaker==first and p.social.next_speaker==second
	if close or not mutually_visible or not attentive(first,dialogue) or not attentive(second) or elapsed>1.61 or first.umbrella>.17 or second.umbrella>.17:
		first=null
		second=null
		return
	watch(first,second.xz,p.social.head(second).y,.136)
	watch(second,first.xz,p.social.head(first).y,.19)
	if elapsed<1.27 and first.job in ["walk","idle","wait","sit"] and first.role not in ["family","couple"]:
		first.job="wave" if first.run<.44 and distance>1.86 else "nod"
	if elapsed>lag:
		if before<=lag:replies+=1
		if second.job in ["walk","idle","wait","sit"] and second.role not in ["family","couple"]:
			second.job="wave" if second.run<.26 and second.beat>.738 and distance>2.05 else "nod"

func interest(p,a:Person,q:Vector3,topic:String)->bool:
	var point:=Vector2(q.x,q.z)
	var delta:=point-a.xz
	var d2:=delta.length_squared()
	if d2<1.37 or d2>63. or delta.normalized().dot(a.facing)<.362:return false
	if not p.social.clear_path(p.social.head(a),q):return false
	watch(a,point,q.y,.587+.72*a.energy)
	noticed[a.uid]=p.local_seconds+5.38+3.28*a.beat
	watch_at=1.13+a.beat*.87
	last_topic=topic
	glances+=1
	return true

func glimpse(p)->void:
	if p.visible_people.is_empty():return
	var performers:Array[Person]=[]
	for bystander:Person in p.visible_people:
		if bystander.role in ["ball","skate","painter","fetch"] and not bystander.off:performers.append(bystander)
	for a:Person in p.visible_people:
		if a==first or a==second or not a.moving or a.job!="walk" or not attentive(a) or a.observation>.0 or a.run>.43:continue
		if float(noticed.get(a.uid,.0))>p.local_seconds:continue
		for i in p.feeding.nearby:
			var group=p.feeding.birds.groups[i]
			if not group.visible or group.birds.is_empty():continue
			var bird=group.birds[(a.uid+floori(group.elapsed*.37))%group.birds.size()]
			if bird.head!=Vector3.ZERO and interest(p,a,bird.head,"birds"):return
		if p.buskers.artist and interest(p,a,p.social.head(p.buskers.artist),"music"):return
		for b in performers:
			if interest(p,a,p.social.head(b)-Vector3.UP*.39,b.role):return
		if a.beat<.31 and not a.young:continue
		for pets in [p.pets.dogs,p.pets.cats]:
			for pet in pets.values():
				if not pet.model or not pet.model.body or not pet.model.body.is_visible_in_tree():continue
				var head:Vector3=pet.model.body.global_position+Vector3.UP*.46*pet.model.scale
				if interest(p,a,head,"pet"):return

func tick(p,dt:float)->void:
	if dt<=.0 or p.level<=0:return
	speaking(p)
	next-=dt
	watch_at-=dt
	cooldown-=dt
	if next<=.0:
		next=.189
		if not first and cooldown<=.0:meet(p)
		if watch_at<=.0:glimpse(p)
	answer(p,dt)
