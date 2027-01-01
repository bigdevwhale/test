extends SceneTree
## Exercise the same speech samples, timing and attention as two live actors.
const Person=preload("res://game/residents/person.gd")
const Speech=preload("res://game/residents/voice_motion.gd")
var clock:=Speech.new()
var checks:=0
var problems:=0
var database:Dictionary
var camera:=Vector3(.34,1.63,1.3)

func check(ok:bool,message:String)->void:
	checks+=1
	if ok:return
	if problems<8:push_error(message)
	problems+=1

func actor(role:String,offset:float)->Person:
	var a:=Person.new()
	a.identify(13,role,{"variants":28,"CHILDREN":5,"heights":[1.77]},offset)
	a.age=1.
	a.pose(.1,camera,Vector2.INF,.0,true)
	return a

func spoken(voice:String,key:String,rate:int)->Vector4:
	clock.start(voice,key)
	var line:Array=database[voice][key]
	var duration:=float(line[1])
	var a:=actor("idle",.42)
	a.react("talk",duration+.15,Vector2.ZERO)
	a.say_for(duration,key,line[0])
	var high:=Vector4.ZERO
	var low:=1.
	var points:=Vector2.ZERO
	var motion:=.0
	var dt:=1./rate
	for i in ceili((duration+1.5)*rate):
		var t:=float(i)*dt
		a.consider(dt)
		a.mouth=clock.at(t)
		a.inflections=clock.inflection(t)
		var action:=a.pose(dt,camera,Vector2.INF,.0,true)
		var brows:Color=action.brows
		var skin:Color=action.cheeks
		var eyes:Color=action.fixation
		var warm:=float(action.smile)
		check(eyes.b>=1. and eyes.b<=2. and eyes.a>=.0 and eyes.a<=.038,"Eye range")
		check(warm>=.0 and warm<=1. and brows.r<=1. and brows.a<.90,"Expressions in range")
		check(is_equal_approx(skin.a,a.inflections.w) and is_equal_approx(skin.b,a.inflections.z),"Lip pressure and air track")
		check(action.mouth==a.mouth and action.acknowledge==.0,"Speaker reacted as a listener")
		if t>.3 and t<duration:
			high=high.max(Vector4(warm,brows.g,brows.b,skin.r))
			low=minf(low,warm)
		if i>0:motion+=points.distance_to(Vector2(eyes.r,eyes.g))
		points=Vector2(eyes.r,eyes.g)
	check(motion>.008 and action_at_rest(a),"No fixation changes or stale expression")
	a.pose(dt,camera,Vector2.INF,.0,false)
	check(not a.anim.has("fixation") and not a.anim.has("brows") and not a.anim.has("cheeks"),"Near state at distance")
	a.clear_attention()
	check(not a.facial and a.inflections==Vector4.ZERO,"Travel reset")
	if key=="ch_vase2":check(high.x-low>.4 and high.w>.62,"Punchline is flat")
	if key=="yield":check(high.x>.52 and high.z<.1,"Should thank the driver")
	if key=="driver":check(high.z>.76 and high.x<.18,"Inappropriate smile")
	if key=="wait":check(high.y>.61,"Question arch missing")
	return high

func action_at_rest(a:Person)->bool:
	return a.anim.smile<.06 and absf(a.anim.brows.r)<.03 and a.anim.cheeks.r<.025 and a.anim.brows.b<.015

func conversation(rate:int,cut:bool)->void:
	var dt:=1./rate
	var a:=actor("talk",.87)
	a.listen_for(2.73,"duet_boot3","Ой, точно. А я думаю, откуда музыка!")
	var previous:=a.speaking
	var ack:=.0
	var warm:=.0
	for i in ceili(3.12*rate):
		var t:=i*dt
		if cut and i==rate:a.facial.end(a.age)
		a.consider(dt)
		var action:=a.pose(dt,camera,Vector2(.6,1.4),.0,true)
		if t<.97 or (t<2.6 and not cut):
			# The previous speaker may close their mouth during the handoff.
			check(action.speaking<=previous and (t<.31 or action.speaking<.001),"Silent actor mouthing a partner's lines")
			previous=action.speaking
		if t<1.6:check(action.acknowledge<.001 and action.smile<.4,"Reacted before hearing the line")
		if t>2.:
			warm=maxf(warm,action.smile)
			ack=maxf(ack,action.acknowledge)
	check(ack<.01 and warm<.53 if cut else ack>.89 and warm>.72,"Response timing")
	if not cut:
		a.say_for(1.,"thanks","Спасибо!")
		a.consider(dt)
		check(a.pose(dt,camera,Vector2(.6,1.4),.0,true).acknowledge==.0,"Nodded over a reply")

func blinks(rate:int)->void:
	var a:=actor("idle",.11)
	var dt:=1./rate
	var shut:=false
	var last:=-2.
	var count:=0
	var age:=.0
	for i in rate*22:
		a.consider(dt)
		var pose:=a.pose(dt,camera,Vector2.INF,.0,true)
		var next:bool=pose.fixation.b>1.8
		if next and not shut:
			count+=1
			check(a.age-last>1.15,"Repeated blink")
			last=a.age
		shut=next
		if i==rate*2:age=a.age
		if age==a.age:
			var frozen:=float(pose.fixation.b)
			a.pose(.0,camera,Vector2.INF,.0,true)
			check(a.anim.fixation.b==frozen,"Blink while paused")
	check(count>=3 and count<=10,"Blink count")

func everyday(rate:int)->void:
	var a:=actor("read",.26)
	var runner:=actor("walk",.42)
	var portrait:=actor("selfie",.73)
	var dt:=1./rate
	runner.run=1.
	runner.pace=1.
	var left:=.0
	var right:=.0
	var deepest:=.0
	var shallow:=1.
	for frame in 3*rate:
		a.consider(dt)
		runner.consider(dt)
		portrait.consider(dt)
		var page:=a.pose(dt,camera,Vector2.INF,.0,true)
		var jog:=runner.pose(dt,camera,Vector2.INF,.0,true)
		portrait.pose(dt,camera,Vector2.INF,.0,true)
		left=minf(left,page.fixation.r)
		right=maxf(right,page.fixation.r)
		check(jog.speaking<.01 and runner.mouth==Speech.NONE,"Exertion started speech")
		if frame>rate:
			deepest=maxf(deepest,jog.mouth.x)
			shallow=minf(shallow,jog.mouth.x)
	check(right-left>.158 and a.anim.brows.a>.16,"Reader's eyes do not track the line")
	check(deepest-shallow>.11 and deepest<.22,"No breathing cycle")
	check(portrait.anim.smile>.43 and portrait.anim.cheeks.r>.46,"Selfie without expression")
	runner.say_for(1.,"thanks","Спасибо!")
	runner.mouth=Vector2(.58,-.16)
	check(runner.pose(dt,camera,Vector2.INF,.0,true).mouth==runner.mouth,"Breathing overrides voice")

func _initialize()->void:
	database=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	clock.setup()
	for scenario in [["anna","ch_vase2"],["lena","wait"],["timur","driver"],["lida","yield"],["nina","ch_books2"],["youth","duet_boot3"]]:
		var reference:=spoken(scenario[0],scenario[1],120)
		for rate in [24,30,60]:
			var result:=spoken(scenario[0],scenario[1],rate)
			check(reference.distance_to(result)<.095,scenario[1]+" changes too much at "+str(rate))
	for rate in [24,30,60,120]:
		conversation(rate,false)
		conversation(rate,true)
		blinks(rate)
		everyday(rate)
	print("FACIAL PERFORMANCE ",checks," checks, ",problems," problems")
	quit(1 if problems else 0)
