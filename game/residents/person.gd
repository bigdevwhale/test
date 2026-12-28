extends RefCounted
## State shared by an everyday walker, their companion and a visitor at a stop.
## The clock, stride and voice belong to the person even after a change of leader.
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
var speak_for:=.0
var orient_to:=Vector2.ZERO
var eyes_high:=1.6
var moving:=false
var last_move:=.0
var anim:={}
var blink_delay:=.0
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

func say_for(duration:float)->void:
	speak_for=duration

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
	mouth=Vector2(-1.,.0)
	speak_for=.0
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
	if startled>.0:
		pitch-=.117*exp(-5.4*absf(startled-.48))*sin(startled*4.62)
	var weight:=1.-exp(-dt*(9.31 if startled>.0 else 5.2))
	var pivot:=.12 if pace>.24 or run>.1 or needs_hand() else (.23 if seat else 1.16)
	var facing_aim:=clampf(angle*(.76 if greet_mode=="point" and greet_left>0. else .58),-pivot,pivot)
	body_yaw=lerpf(body_yaw,facing_aim,weight) if role!="angler" else .0
	gaze=lerpf(gaze,clampf(angle-body_yaw,-.91,.91),1.-exp(-dt*8.6))
	tilt=lerpf(tilt,pitch,weight)
	var talking:=speak_for>.0 or (heard<=.0 and selected in ["talk","call"] and fposmod(age+energy,3.8)<2.79)
	var syllable:=.64+.23*sin(age*23.1)+.13*sin(age*39.4+.2)
	speaking=lerpf(speaking,syllable if talking else .0,1.-exp(-dt*22.))
	if selected=="walk" and run>.43:selected="run"
	var next:=selected!=String(anim.mode)
	# Delay a new action until the previous gesture has relaxed.
	if next and gesture>.05 and not first and not selected in ["stroller","leash","bag"]:
		var release_speed:=2.23+.46*beat if anim.mode in DEVICES else 5.34
		gesture=move_toward(gesture,.0,dt*release_speed)
	else:
		if next:
			anim.mode=selected
			anim.time=.0 if not first else age
		var strength:=1.
		if greet_left>.0 and not needs_hand():strength=smoothstep(.0,.32,greet_left)
		var pick_up:=1.94+.41*beat if selected in DEVICES else 4.2
		gesture=1. if first else move_toward(gesture,strength,dt*pick_up)
	anim.time+=dt
	anim.amount=smoothstep(.0,1.,gesture) if anim.mode in DEVICES else gesture
	anim.gaze=gaze
	anim.point_yaw=clampf(angle-body_yaw,-1.34,1.34)
	anim.smile=maxf(nod*.72,.46 if greet_left>.0 and greet_mode!="point" else .0)
	anim.pitch=tilt
	anim.greet=nod
	anim.speaking=speaking
	anim.mouth=mouth
	anim.run=run
	anim.sit=sit
	anim.distance=distance
	anim.umbrella=umbrella
	anim.umbrella_side=umbrella_side
	anim.umbrella_raise=umbrella_raise
	if role=="bike":anim.mode="bike"
	first=false
	return anim
