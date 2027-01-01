extends RefCounted
## State shared by an everyday walker, their companion and a visitor at a stop.
## The clock, stride and voice belong to the person even after a change of leader.
const Face=preload("res://game/residents/facial_performance.gd")
const MEN:=[0,1,2,3,4,11,12,13,14,15,16]
const OLDER:=[4,9,10,14,21]
const ACTIVE:=[0,1,3,5,11,12,15,16,17,19,22]
const ATHLETES:=[11,17,11,17,0,1,17,3]
const ADULTS:=[0,1,2,3,4,5,6,7,8,9,10,12,13,14,15,16,18,19,20,21,22]
const PARENTS:=[0,2,3,5,7,8,12,13,16,19,20,22]
const EQUIPPED:=["leash","stroller","cup","bag","phone","call","photo","selfie","read","angler"]
const DEVICES:=["phone","call","photo","selfie"]
var xz:=Vector2.ZERO
var facing:=Vector2.RIGHT
var look:=.0
var kind:=0
var dye:=0
var size:=1.
var priority:=0.
var off:=false
var seat:=false
var y:=.0
var uid:=0
var role:="walk"
var voice:=""
var young:=false
var pace:=.0
var phase:=.0
var run:=.0
var distance:=.0
var energy:=.0
var first:=true
var age:=.0
var cycle:=.0
var beat:=.0
var job:="walk"
var partner_side:=0
var sit:=.0
var break_time:=.0
var break_in:=.0
var held_for:=.0
var break_count:=0
var wave_time:=.0
var greet_left:=.0
var greet_mode:=""
var greet_count:=0
var seen_at:=-1000.
var recognised_at:=-1000.
var recommendation:=""
var near_since:=.0
var response:=.0
var aware:=.0
var heard:=.0
var startled:=.0
var yielding:=.0
var signal_dir:=.0
var observation:=.0
var attention:=.0
var look_at:=Vector2.ZERO
var look_pitch:=.0
var gesture:=.0
var body_yaw:=.0
var gaze:=.0
var tilt:=.0
var speaking:=.0
var mouth:=Vector2(-1.,.0)
var inflections:=Vector4.ZERO
var facial:Face
var speak_for:=.0
var orient_to:=Vector2.ZERO
var eyes_high:=1.6
var moving:=false
var last_move:=.0
var anim:={}
# The slow contour moves the hands through a thought. A few faster peaks
# lift the brow and chin. Neither clock replaces the sampled lips.
var accent:=.0
var reach:=.0
var reach_speed:=.0
var peak:=.0
var peak_age:=1.
var eyes:=Vector2.ZERO
var cant:=.0
var warmth:=.0
var engaged:=.0
var engagement_time:=.0
var freedom:=.0
var steady_walk:=.0
var adjust_clothes:=.0
var umbrella:=.0
var umbrella_raise:=.0
var umbrella_side:=-1.

func identify(index:int,how:String,models,seed_value:float)->void:
	uid=index
	role=how
	job=role
	young=kind>=models.variants-models.CHILDREN
	energy=fposmod(seed_value+.7391*index+.037*kind,1.)
	age=energy*27.5
	cycle=18.41+energy*14.
	beat=fposmod(energy*19.+index*.473,1.)
	break_in=3.1+beat*(11. if role=="leash" else cycle)
	eyes_high=models.heights[kind]*size*.921
	first=true
	umbrella_side=1. if beat<.39 else -1.
	anim={"mode":"walk","amount":.0,"run":.0,"sit":.0,"time":.0,"gaze":.0,"pitch":.0,
		"speaking":.0,"greet":.0,"distance":.0,"seed":energy}

func needs_hand()->bool:
	return job in EQUIPPED or role in ["stroller","leash","bag","cup","bike","painter","vendor","customer","keeper","guitarist","feed"]

func say_for(duration:float,key:="",words:="")->void:
	if not facial:facial=Face.new()
	facial.begin(age,duration,key,words,false)
	speak_for=duration
	peak_age=1.
	peak=.0

func listen_for(duration:float,key:String,words:String)->void:
	if not facial:facial=Face.new()
	facial.begin(age,duration,key,words,true)

func stop_voice()->void:
	mouth=Vector2(-1.,.0)
	inflections=Vector4.ZERO
	speak_for=.0
	if facial and not facial.listening:facial.end(age)

func react(mode:String,duration:float,aim:Vector2,hold:=.0)->void:
	orient_to=aim
	greet_mode=mode
	greet_left=duration
	attention=duration
	held_for=maxf(held_for,hold)
	wave_time=.0

func clear_attention()->void:
	# Leave the encounter behind when the player travels away or the crowd
	# setting is changed, but keep the resident's memory of a greeting.
	wave_time=.0
	held_for=.0
	greet_left=.0
	greet_mode=""
	near_since=.0
	response=.0
	aware=.0
	heard=.0
	startled=.0
	yielding=.0
	observation=.0
	attention=.0
	gesture=.0
	body_yaw=.0
	gaze=.0
	tilt=.0
	speaking=.0
	accent=.0
	reach=.0
	reach_speed=.0
	peak=.0
	peak_age=1.
	eyes=Vector2.ZERO
	cant=.0
	warmth=.0
	engaged=.0
	engagement_time=.0
	freedom=.0
	steady_walk=.0
	adjust_clothes=.0
	stop_voice()
	facial=null
	anim.erase("fixation")
	anim.erase("brows")
	anim.erase("cheeks")
	anim.erase("acknowledge")
	umbrella=.0
	umbrella_raise=.0
	first=true

func consider(dt:float)->void:
	age+=dt
	wave_time+=dt
	held_for=maxf(.0,held_for-dt)
	greet_left=maxf(.0,greet_left-dt)
	speak_for=maxf(.0,speak_for-dt)
	attention=maxf(.0,attention-dt)
	heard=maxf(.0,heard-dt)
	startled=maxf(.0,startled-dt)
	aware=maxf(.0,aware-dt)
	yielding=maxf(.0,yielding-dt)
	observation=maxf(.0,observation-dt)
	response=maxf(.0,response-dt)

func physical_face()->Vector2:
	return Vector2(sin(look+body_yaw),cos(look+body_yaw))

func inflection(dt:float,selected:String)->float:
	var voiced:=speak_for>.0
	var mime:=greet_left<=.0 and heard<=.0 and selected in ["talk","call"]
	var phrase:=fposmod(age*(.96+.19*beat)+energy,4.27)
	var talking:=voiced or (mime and phrase<2.96)
	var volume:=.0
	if talking:
		volume=mouth.x if mouth.x>=.0 else .58+.25*sin(age*17.1)+.16*sin(age*26.4+beat*TAU)
	# Keep conversation pauses in the gesture. A broad vowel after a
	# quiet stretch carries more weight than another one in quick succession.
	peak_age+=dt
	var attack:=volume-.58*accent
	if peak_age>.456+.345*beat and attack>.355:
		peak=.44+.56*smoothstep(.355,.93,attack)
		peak_age=.0
	accent=lerpf(accent,volume,1.-exp(-dt*(9.6 if volume>accent else 4.65)))
	speaking=lerpf(speaking,maxf(.19,volume) if talking else .0,1.-exp(-dt*22.))
	var speaking_to_us:=greet_left>.0 and greet_mode=="talk"
	# Bringing a cup down or raising the free hand takes a little time,
	# even when a short greeting starts on a stressed syllable.
	engagement_time=move_toward(engagement_time,1. if voiced or speaking_to_us else .0,dt*2.14)
	engaged=smoothstep(.0,1.,engagement_time)
	return peak*smoothstep(.0,.109,peak_age)*(1.-smoothstep(.105,.452,peak_age))

func glance(selected:String)->Vector2:
	# Return to the listener before finishing the sentence. Walking pairs
	# occasionally check the way ahead even while the other one is speaking.
	if selected not in ["talk","listen"] and not (greet_left>.0 and greet_mode=="talk"):return Vector2.ZERO
	var period:=lerpf(4.54,2.38,pace)+beat*1.16
	var segment:=(age+2.17*energy)/period
	var time:=fposmod(segment,1.)*period
	var direction:=sin(floorf(segment)*4.41+energy*14.)
	var duration:=.37+.36*absf(direction)
	var weight:=smoothstep(.0,.08,time)*(1.-smoothstep(duration-.122,duration,time))
	if greet_left>.0:weight*=smoothstep(.39,.89,wave_time)*smoothstep(.29,.77,greet_left)
	var down:=Vector2(.24*direction,-.137+.082*direction)
	var ahead:=smoothstep(.27,.68,pace)*smoothstep(.21,.56,absf(gaze))
	return down.lerp(Vector2(-.65*gaze,-.042),ahead)*weight

func pose(dt:float,cam:Vector3,interest:Vector2,dy:float,close:bool)->Dictionary:
	## Turn with the eyes first. Torso rotation is restricted while moving or seated.
	var angle:=.0
	var nod:=.0
	var selected:=job
	var pitch:=.0
	if greet_left>.0:
		interest=orient_to if greet_mode in ["point","thanks"] else Vector2(cam.x,cam.z)
		dy=-.34 if greet_mode=="thanks" else .0 if greet_mode=="point" else cam.y-(y+eyes_high-.47*sit)
		if not needs_hand() and run<.33:
			selected="nod" if greet_mode=="thanks" else greet_mode
		nod=sin(PI*smoothstep(.04,.62,wave_time)) if greet_mode in ["nod","wave","listen","thanks"] else .0
	elif observation>.0 and heard>0.:
		interest=look_at
		dy=look_pitch
	elif aware>.0 and close:
		interest=Vector2(cam.x,cam.z)
		dy=cam.y-(y+eyes_high-.47*sit)
	elif observation>.0:
		interest=look_at
		dy=look_pitch
	if interest!=Vector2.INF:
		var delta:=interest-xz
		if delta.length_squared()>.015:
			angle=wrapf(atan2(delta.x,delta.y)-look,-PI,PI)
			pitch=clampf(atan2(dy,delta.length()),-.48,.41)
			if absf(angle)>2.35 and greet_left<=.0 and heard<=.0:
				angle=.0
				pitch=.0
			elif absf(angle)>2.78 and absf(gaze+body_yaw)>.37:
				# Keep turning the same way when someone stands behind us.
				angle=signf(gaze+body_yaw)*absf(angle)
	if startled>.0:
		pitch-=.117*exp(-5.4*absf(startled-.48))*sin(startled*4.62)
	if greet_left<=.0 and heard<=.0 and selected in ["talk","listen"]:
		if speak_for>.0:selected="talk"
		elif facial and facial.hearing(age):selected="listen"
	var emphasis:=inflection(dt,selected)
	var aside:=glance(selected) if close else Vector2.ZERO
	var older:=kind in OLDER
	var alertness:=1.26 if young or startled>.0 else (.84 if older else 1.)
	var pivot:=.12 if pace>.24 or run>.1 or needs_hand() else (.23 if seat else 1.16)
	var facing_aim:=clampf(angle*(.76 if greet_mode=="point" and greet_left>0. else .58),-pivot,pivot)
	var turn:=lerpf(body_yaw,facing_aim,1.-exp(-dt*3.86*alertness))
	body_yaw=move_toward(body_yaw,turn,dt*2.39*alertness) if role!="angler" else .0
	var aim:=Vector2(clampf(angle-body_yaw,-.91,.91),pitch)+aside
	# Eyes acquire a new target before the neck, and the neck before the
	# shoulders. Ease off the extra eye rotation as the head catches up.
	eyes=eyes.lerp(aim,1.-exp(-dt*35.))
	var weight:=1.-exp(-dt*7.29*alertness)
	gaze=lerpf(gaze,clampf(aim.x-aside.x*.42,-.96,.96),weight)
	tilt=lerpf(tilt,aim.y-aside.y*.36,weight)
	if selected=="walk" and run>.43:selected="run"
	var next:=selected!=String(anim.mode)
	# Delay a new action until the previous gesture has relaxed.
	if next and gesture>.05 and not first and anim.mode not in ["walk","run","sit"] and selected not in ["stroller","leash","bag"]:
		var release_speed:=2.23+.46*beat if anim.mode in DEVICES else 4.12
		if anim.mode in ["idle","listen","wait"]:release_speed=2.21
		gesture=move_toward(gesture,.0,dt*release_speed)
	else:
		if next:
			anim.mode=selected
			anim.time=.0 if not first or greet_left>.0 else age
			if not first:gesture=.0
		var strength:=1.
		if greet_left>.0 and not needs_hand():strength=smoothstep(.0,.32,greet_left)
		if greet_left>.0 and greet_mode=="wave":strength*=1.-smoothstep(1.05,1.58,wave_time)
		var pick_up:=1.94+.41*beat if selected in DEVICES else (2.91 if selected=="talk" else 4.2)
		if selected in ["idle","listen","wait"]:pick_up=1.77+.28*beat
		gesture=1. if first else move_toward(gesture,strength,dt*pick_up)
	anim.time+=dt
	anim.amount=smoothstep(.0,1.,gesture)
	var listening:=selected=="listen" and speak_for<=.0
	var rapport:=.0
	if greet_left>.0 and greet_mode!="point":rapport=.42+.17*energy
	elif listening:rapport=.17+.13*beat
	elif selected=="talk":rapport=.25+.18*energy
	warmth=lerpf(warmth,maxf(nod*.72,rapport+.17*emphasis),weight)
	var incline:=.0
	if listening or selected=="talk" or engaged>.1:
		incline=(.031+.038*energy)*(1. if beat>.5 else -1.)+.031*sin(age*2.14+beat)
		if job=="call":incline*=.25
	cant=lerpf(cant,incline,1.-exp(-dt*4.67))
	var lead:=eyes-Vector2(gaze,tilt)
	var brow:=.82*emphasis+.68*nod+.44*smoothstep(.0,.28,startled)
	anim.expression=Color(cant,brow,lead.x,lead.y)
	var loose:=selected in ["walk","idle","wait","sit","run","talk","listen","nod","wave","point","call","cup","bag","leash"]
	freedom=move_toward(freedom,1. if loose else .0,dt*(3.74 if loose else 6.71))
	anim.freedom=smoothstep(.0,1.,freedom)
	# Establish a rhythm before hooking a thumb over a pocket or taking
	# the weight of a bag. Release gradually on stopping or greeting.
	var free_walk:=selected=="walk" and pace>.43 and run<.15 and umbrella<.01 and not needs_hand()
	steady_walk=steady_walk+dt if free_walk and close else .0
	var second:=fposmod(age+beat*7.18,10.4+energy*6.4)
	var reach_bag:=steady_walk>1.17 and second<2.74+1.23*beat
	adjust_clothes=move_toward(adjust_clothes,1. if reach_bag else .0,dt*(1.46 if reach_bag else 1.87))
	anim.adjust=smoothstep(.0,1.,adjust_clothes)
	anim.clock=age
	anim.accent=accent
	# A critically damped response lets the forearm carry through short
	# gaps in speech. Integrate analytically so pauses at different frame
	# rates don't give the wrist a sudden change of velocity.
	var lift:=.155+.69*smoothstep(.03,.46,accent)+.155*emphasis
	var rate:=10.7+1.6*beat
	var spring:=reach_speed+(reach-lift)*rate
	var decay:=exp(-dt*rate)
	reach=lift+((reach-lift)+dt*spring)*decay
	reach_speed=(reach_speed-dt*rate*spring)*decay
	anim.reach=reach
	anim.emphasis=emphasis
	anim.engaged=engaged
	anim.maturity=1. if older else (-1. if young else .0)
	anim.gaze=gaze
	anim.point_yaw=clampf(angle-body_yaw,-1.34,1.34)
	anim.smile=warmth
	anim.pitch=tilt
	anim.mouth=mouth
	anim.run=run
	anim.speaking=speaking
	if close:
		if not facial:facial=Face.new()
		var observed:=listening or selected=="talk" or greet_left>.0 or aware>.0
		var range_to:=xz.distance_to(interest) if interest!=Vector2.INF else 1.65
		facial.pose(anim,dt,age,energy,beat,observed,emphasis,
			smoothstep(.0,.35,startled),inflections,range_to)
	elif anim.has("fixation"):
		anim.erase("fixation")
		anim.erase("brows")
		anim.erase("cheeks")
		anim.erase("acknowledge")
	anim.greet=nod
	anim.sit=sit
	anim.distance=distance
	anim.umbrella=umbrella
	anim.umbrella_side=umbrella_side
	anim.umbrella_raise=umbrella_raise
	if role=="bike":anim.mode="bike"
	first=false
	return anim
