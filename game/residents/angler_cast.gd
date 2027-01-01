extends RefCounted
## One local clock per person. The same events drive both arms, the graphite
## blank, the float, the movement of the catch and disturbances on the water.
const U:=Vector3.UP
const STAGES:=["ready","cast","drift","bite","pull","caught","release"]
var rng:=RandomNumberGenerator.new()
var stage:="ready"
var clock:=.0
var age:=.0
var duration:=PackedFloat32Array()
var period:=.0
var index:=0
var frosty:=false
var first:=true
var species:=0
var size:=1.
var bag:=Vector3.ZERO
var bank:=Vector3.ZERO
var hole:=Vector3.ZERO
var mark:=Vector3.ZERO
var side:=Vector3.ZERO
var water:=Vector3.ZERO
var ripple:=Vector3.ZERO
var disturbance:=.0
var spread:=.0
var launch:=.0
var lift:=.0
var toss:=.0
var bend:=.0
var pull:=.0
var reel:=.0
var tilt:=.0
var bob:=.0
var seed:=.0

func _init(a,target:Vector3,box:Vector3)->void:
	rng.seed=a.uid*15217+8431
	seed=rng.randf()*TAU
	bag=box
	mark=target
	bank=Vector3(a.xz.x,target.y,a.xz.y)
	var fwd:=bank.direction_to(mark)
	hole=bank+fwd*2.52
	side=U.cross(fwd)
	new_cycle()
	clock=rng.randf()*period
	age=clock
	reel=seed

func new_cycle()->void:
	# Bites do not arrive at fixed intervals, even on successive casts.
	species=rng.randi_range(0,2)
	size=rng.randf_range(.62,.974)
	duration=PackedFloat32Array([rng.randf_range(3.2,8.5),1.96,
		rng.randf_range(8.7,21.6),rng.randf_range(1.36,2.1),
		rng.randf_range(3.86,5.86),rng.randf_range(2.07,3.54),2.52])
	period=.0
	for d in duration:period+=d

func disturb(at:Vector3,t:float,energy:float)->void:
	ripple=at
	spread=clampf(t/1.53,.0,1.)
	disturbance=(1.-smoothstep(.0,1.,spread))*energy

func tick(a,style:Dictionary,dt:float,frozen:bool)->void:
	# Conversation delays the next cast, never a float in flight or a catch.
	var waiting:bool=a.held_for>.0 and stage in ["ready","drift","caught"]
	age+=dt
	if not waiting:clock+=dt
	while clock>=period:
		clock-=period
		new_cycle()
	# Move to the ice hole between casts, not during the retrieval.
	if index==0 or first:frosty=frozen
	first=false
	var t:=clock
	index=0
	while index<6 and t>=duration[index]:
		t-=duration[index]
		index+=1
	stage=STAGES[index]
	var u:=clampf(t/duration[index],.0,1.)
	var rest:=.259+.016*sin(age*1.82+seed)+.008*sin(age*.633)
	var pitch:=rest
	var yaw:=.032*sin(age*.67+seed)
	var cast:=.0
	var flick:=.0
	var hook:=.0
	var care:=.0
	var focus:=-.168 if not frosty else -.34
	var gaze:=.0
	var wet:=hole if frosty else mark
	var drift:=(.026 if frosty else .124)*sin(age*1.21+seed)
	var grazing:=(.009+.004*sin(age*1.6))*sin(age*4.78+seed)
	water=wet+side*drift
	bob=grazing
	tilt=.063*sin(age*3.47+seed)
	launch=.0
	pull=.0
	lift=.0
	toss=.0
	bend=.009
	disturbance=.0
	match stage:
		"ready":
			var check:=sin(u*PI)
			yaw-=.112*check
			pitch+=.161*check
			focus=lerpf(-.212,-.47,check)
			gaze=-.184*check
		"cast":
			# A compact lift above a hole in the ice replaces the long cast.
			cast=smoothstep(.04,.736,t)*(1.-smoothstep(.736,1.078,t))
			flick=smoothstep(.745,1.038,t)*(1.-smoothstep(1.12,1.84,t))
			if frosty:
				cast*=.24
				flick*=.31
			pitch=lerpf(lerpf(rest,.354,flick),1.86,cast)
			yaw=lerpf(yaw,-.11,cast)
			launch=clampf((t-.983)/(.977 if not frosty else .65),.0,1.)
			bend=.009+.092*cast-.094*flick*(1.-smoothstep(1.01,1.245,t))
			focus=lerpf(focus,.21,cast+.25*flick)
			tilt+=.63*sin(PI*launch)-.332*cast
			if frosty and launch>=1.:disturb(water,t-1.633,.56)
		"drift":
			launch=1.
			var twitch:=smoothstep(.44,.49,u)*(1.-smoothstep(.493,.54,u))
			bob-=.044*twitch
			tilt+=.187*twitch
			var jig:=.5+.5*sin(age*2.651)
			if frosty:pitch+=.047*jig*jig
			# A brief glance along the shore between the two tugs.
			gaze=.437*sin(seed)*smoothstep(.55,.65,u)*(1.-smoothstep(.699,.764,u))
			focus+=absf(gaze)*.356
			disturb(water,t+(.327 if frosty else .0),.85)
			if twitch>.0:disturb(water,t-.44*duration[2],.269)
		"bite":
			launch=1.
			var taps:=.56-.44*cos(u*TAU*3.)
			var tug:=(.39*taps+.69*smoothstep(.45,.94,u))*smoothstep(.0,.143,u)
			bob-=.188*tug
			tilt+=.82*tug
			bend+=.143*tug
			pitch-=.048*tug
			disturb(water,fmod(t,.613),.64*tug)
		"pull":
			launch=1.
			var force:=sin(seed+age*7.7)
			pull=smoothstep(.052,.674,u)
			lift=smoothstep(.603,.989,u)
			hook=smoothstep(.0,.396,t)*(1.-.39*smoothstep(.45,.912,t))
			care=smoothstep(.756,.985,u)
			var strain:=(1.-lift)*(.12*force+.88)
			pitch=lerpf(lerpf(rest-.04,1.024,hook)+.086*force*hook,1.295,lift)
			yaw=lerpf(lerpf(yaw,-.19+.078*force,hook),-.055,lift)
			water=water.lerp(hole,pull)+side*(sin(PI*pull)*force*(.015 if frosty else .178))
			bob-=.148*(1.-hook)
			tilt+=.62*(1.-hook)+.22*force*strain
			bend+=strain*(.107+.302*hook)
			reel=fposmod(reel+dt*(13.81+2.69*force)*smoothstep(.25,.78,t)*(1.-smoothstep(.55,.77,u)),TAU)
			focus=lerpf(focus,-.434,pull)
			gaze=.274*care
			disturb(water,fmod(t,.723),strain)
		"caught":
			launch=1.
			care=1.
			pull=1.
			lift=1.
			hook=.61
			pitch=1.295+.017*sin(PI*u)
			yaw=-.055
			focus=-.434
			gaze=.274
		"release":
			pull=1.
			lift=1.
			care=1.-smoothstep(.287,.849,t)
			hook=.61*(1.-smoothstep(.25,1.038,t))
			flick=.79*smoothstep(.294,.922,t)*(1.-smoothstep(1.,1.912,t))
			pitch=lerpf(lerpf(rest,.48,flick),1.295,hook/.61)
			yaw=lerpf(yaw,-.055,hook/.61)
			toss=clampf((t-.308)/.934,.0,1.)
			focus=lerpf(-.434,focus,toss)
			gaze=.274*care
			if toss>=1.:disturb(hole,t-1.242,1.)
	style.mode="angler"
	style.amount=1.
	style.cast=cast
	style.flick=flick
	style.hook=hook
	style.care=care
	style.rod_pitch=pitch
	style.rod_yaw=yaw
	style.reel=reel
	var attention:=1.-smoothstep(.0,.17,maxf(a.greet_left,maxf(a.aware,a.observation)))
	style.pitch=lerpf(float(style.get("pitch",.0)),focus,attention)
	style.gaze=lerpf(float(style.get("gaze",.0)),gaze,attention)
	if stage=="caught":style.smile=maxf(float(style.get("smile",.0)),.54)

