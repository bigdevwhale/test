extends SceneTree
## Deterministic witness tests using the game's voice inventory and real
## pedestrian attention and gesture state. No map import required.
const Events=preload("res://game/residents/street_reactions.gd")
const Passers=preload("res://game/residents/passers.gd")
const Person=preload("res://game/residents/person.gd")
var checked:=0
var failed:=0
var priority:=.0
var speaking_now:=.0
var question
var next_speaker
var quiet:=.0
var followup:=""
var delay:=.0
var blocked:=false
var lines:Dictionary
var same_phrase:={}
var spoken:=[]
var actor:Person

func head(a:Person)->Vector3:
	return Vector3(a.xz.x,a.eyes_high,a.xz.y)

func clear_path(_from:Vector3,_to:Vector3)->bool:return not blocked

func say(a:Person,key:String)->float:
	actor=a
	spoken.append(key)
	return float(lines[a.voice][key][1])

func expect(ok:bool,what:String)->void:
	checked+=1
	if not ok:
		failed+=1
		if failed<8:push_error(what)

func person(x:float,number:int)->Person:
	var a:=Person.new()
	a.role="walk"
	a.voice="lena"
	a.uid=number
	a.xz=Vector2(x,-2.)
	a.eyes_high=1.5
	a.beat=fposmod(number*.24,1.)
	a.facing=Vector2.LEFT
	a.look=-PI*.5
	a.anim={"mode":"walk","time":.0}
	return a

func driver(hit:Dictionary)->Dictionary:
	return {"hit":hit,"yielding":false,"speed":.0,"braking":false,"blocked":false}

func run(hz:float,hit:Dictionary,expected:String,wall:=false)->void:
	var e:=Events.new()
	var drive:=driver(hit)
	var a:=person(3.1,1)
	var b:=person(6.7,2)
	var young:=person(1.7,3)
	young.young=true
	var distant:=person(19.2,4)
	var p:={"local_seconds":.0,"road_user":true,"bicycle":false,"bell":false,"road_origin":Vector2.ZERO,"road_speed":.26,"road_direction":Vector2.UP,
		"player":{"outing":{"drive":drive},"position":Vector3.ZERO},"visible_people":[distant,b,young,a],"crosswalks":{"residents":{}}}
	spoken.clear()
	actor=null
	blocked=wall
	var noise:=0
	var dt:=1./hz
	var hold:=.0
	var clock:=.0
	for frame in int(hz*2.7):
		p.local_seconds+=dt
		for who in p.visible_people:who.consider(dt)
		e.tick(self,p,dt)
		if e.noise:noise+=1
		if spoken.size()==1 and clock==.0:clock=p.local_seconds
		hold=maxf(hold,a.observation)
		if a.observation>.0:
			expect(a.look_at==Town.v2(hit.point),"Looking away from the crash")
			expect(a.greet_left==.0,"Unexpected smile or wave")
		if frame==0:expect(a.observation==.0 and spoken.is_empty(),"No reaction time")
		expect(distant.heard<=.0,"Sound through whole district")
	expect(noise==int(hit.closing>3.47),"More than one startle pulse")
	if expected!="":
		expect(spoken==[expected] and actor==a,"Closest eligible speaker "+expected)
		expect(hold>1. and clock>.46 and clock<.91,"Unnatural timing")
	else:expect(spoken.is_empty(),"Unexpected commentary")
	if wall or hit.closing<1.:expect(hold==.0,"Reaction to hidden or silent source")
	drive.hit={}
	drive.yielding=true
	blocked=false
	priority=.0
	spoken.clear()
	e.reset()
	a.role="cross"
	p.crosswalks.residents[a.uid]={"stage":"cross","reverse":false,"alarm":.0,"elapsed":.66}
	for i in 12:
		e.tick(self,p,dt)
		a.consider(dt)
		drive.yielding=false
	expect(spoken==["yield"] and actor==a and a.held_for==.0,"Courtesy never blocks the road")
	var pose:=a.pose(dt,Vector3(4.,2.,8.),Vector2.INF,.0,true)
	expect(pose.mode=="nod" and a.orient_to==p.road_origin and a.tilt<.0,"Driver-directed nod")
	p.road_user=false
	e.tick(self,p,dt)
	expect(not e.noise and e.waiting.is_empty(),"Stale event after exiting")

func consecutive(hz:float,first:Dictionary,second:Dictionary,expected:String,replaced:=false)->void:
	var e:=Events.new()
	var drive:=driver(first)
	var a:=person(3.1,1)
	var p:={"local_seconds":.0,"road_user":true,"bicycle":false,"bell":false,"road_origin":Vector2.ZERO,
		"player":{"outing":{"drive":drive}},"visible_people":[a]}
	spoken.clear()
	actor=null
	var dt:=1./hz
	for frame in int(hz*1.6):
		# A second obstacle before the first witness has had time to speak.
		if frame==ceili(.19*hz):drive.hit=second
		p.local_seconds+=dt
		a.consider(dt)
		e.tick(self,p,dt)
	var source:=second if replaced else first
	expect(e.serial==second.serial and e.location==source.point,"Pending collision changed unexpectedly")
	expect(a.look_at==Town.v2(source.point),"Witness looks at the wrong obstacle")
	expect(spoken==[expected] and actor==a,"Wrong reaction after two contacts, expected "+expected)

func voluntary(hz:float,scenario:String)->void:
	var e:=Events.new()
	var drive:=driver({})
	var a:=person(-4.6,2)
	a.role="cross"
	a.facing=Vector2.RIGHT
	var stripe:={"center":Vector2(.0,-6.),"axis":Vector2.UP,"across":Vector2.RIGHT,"width":8.}
	if scenario=="side":stripe.center.x=5.
	if scenario=="parallel":
		stripe.axis=Vector2.RIGHT
		stripe.across=Vector2.UP
	var r:={"id":0,"stage":"look","reverse":false,"alarm":.0,"elapsed":.0}
	var p:={"local_seconds":.0,"road_user":true,"bicycle":false,"bell":false,"road_origin":Vector2(0.,1.76),
		"road_speed":.0,"road_direction":Vector2.UP,"visible_people":[a],"player":{"outing":{"drive":drive},"position":Vector3.ZERO},
		"crosswalks":{"residents":{a.uid:r},"spots":[stripe,stripe]}}
	var dt:=1./hz
	var enter:=3.6 if scenario=="expired" else 1.3
	spoken.clear()
	actor=null
	blocked=scenario=="hidden"
	for frame in int(hz*(enter+1.5)):
		var t:=frame*dt
		p.local_seconds=t
		drive.speed=maxf(.0,3.2-7.5*maxf(.0,t-.33))
		if scenario=="parked":drive.speed=.0
		if scenario=="reverse":drive.speed=-drive.speed
		drive.braking=t>=.33 and scenario!="coast"
		p.road_speed=absf(drive.speed)
		p.road_origin+=Vector2.UP*drive.speed*dt
		p.player.position=Vector3(.0,.0,p.road_origin.y)
		if scenario=="impact" and t>.7:
			drive.hit={"serial":1,"point":Vector3(.0,.61,-2.),"at":Vector2(.94,1.),"closing":.71,"slide":.0}
		if scenario=="other" and t>.8:r.id=1
		if scenario=="horn" and t>.8:p.bell=true
		if scenario=="late" and t<.9:r.stage="approach"
		elif t>=enter:
			r.stage="cross"
			r.elapsed=t-enter
		elif t>enter-.38:r.stage="yield"
		a.xz=Vector2(-4.6+1.53*r.elapsed,-6.)
		a.consider(dt)
		e.tick(self,p,dt)
		if e.courtesies>0:expect(r.elapsed>=.43 and p.road_speed<=.57 and a.held_for==.0,"No thanks before crossing safely")
	if scenario=="stop":expect(spoken==["yield"] and actor==a,"No thanks for a voluntary stop")
	else:expect(spoken.is_empty(),"Unrelated stop thanked: "+scenario)
	blocked=false

func passing(left:String,right:String,initiator:int)->void:
	var walkers:=Passers.new()
	var a:=person(2.2,1)
	var b:=person(-2.2,3)
	a.voice=left
	b.voice=right
	b.facing=Vector2.RIGHT
	for who in [a,b]:
		who.moving=true
		who.pace=1.
	var p:={"local_seconds":1.,"road_user":false,"road_origin":Vector2.ZERO,"visible_people":[a,b],
		"player":{"cam":{"global_position":Vector3(.0,1.63,.0)}},"social":self}
	spoken.clear()
	actor=null
	next_speaker=null
	followup=""
	walkers.meet(p)
	expect(walkers.greetings==1,"Neighbours should recognise each other")
	if initiator<0:expect(spoken.is_empty() and not next_speaker,"Missing reply must stay silent")
	else:
		expect(spoken==["friend"] and actor.uid==initiator and actor==walkers.first,"Wrong initiator")
		expect(followup=="fine" and next_speaker==walkers.second and next_speaker!=actor,"Wrong reply queued")
		expect(is_equal_approx(walkers.lag,.227+.142*walkers.second.beat),"Gestures out of order")

func _initialize()->void:
	lines=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	for rate in [15.,24.,30.,60.,120.]:
		var hit:={"serial":1,"point":Vector3(0.,.61,-2.),"at":Vector2(.94,1.),"closing":8.4,"slide":1.1}
		run(rate,hit,"driver")
		run(rate,hit,"",true)
		priority=6.
		run(rate,hit,"")
		hit.closing=2.2
		run(rate,hit,"bang")
		hit.slide=6.1
		run(rate,hit,"brush")
		hit.closing=.65
		hit.slide=.0
		run(rate,hit,"")
		var direct:={"serial":1,"point":Vector3(0.,.61,-2.),"at":Vector2(.94,1.),"closing":6.,"slide":1.1}
		var scrape:={"serial":2,"point":Vector3(.4,.61,-1.),"at":Vector2(.96,.4),"closing":.7,"slide":3.1}
		consecutive(rate,direct,scrape,"driver")
		scrape.slide=6.1
		scrape.serial=3
		direct.serial=4
		direct.closing=2.2
		consecutive(rate,scrape,direct,"brush")
		direct.closing=6.
		consecutive(rate,scrape,direct,"driver",true)
		for scenario in ["stop","parked","reverse","coast","late","expired","other","hidden","side","parallel","impact","horn"]:
			voluntary(rate,scenario)
	passing("nina","lida",3)
	passing("lida","nina",1)
	passing("lena","timur",1)
	same_phrase["timurfine"]=2.
	passing("lena","timur",3)
	passing("anna","timur",-1)
	passing("nina","nina",-1)
	print("Roadside reactions ",checked," checks, ",failed," failed")
	quit(1 if failed>0 else 0)
