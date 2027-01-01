extends RefCounted
## Each outing has a time of day, a destination, an habitual pace and breaks.
## Trails are ranked geographically, so reordering footways.json is harmless.
const Person=preload("res://game/residents/person.gd")
const ENTRANCE=preload("res://game/destination.gd").DEFAULT
const SIGHTS:=[
	[Vector2(423,-303),"rotunda"],[Vector2(262,-209),"park"],[Vector2(3,-206),"wheel"],
	[Vector2(362,235),"oil"],[Vector2(589,84),"lake"],[Vector2(615,410),"flame"],
	[Vector2(87,812),"square"],[Vector2(-75,696),"fountain"],[Vector2(1045,-38),"love"],
	[Vector2(-524,35),"stadium"],[Vector2(687,476),"alley"],[Vector2(424,-70),"pond"]]
const PARK_DUTIES:=["run","family","leash","couple","stroller","cup","run","camera","walk","family","leash","call","phone","walk","couple","cup"]
const CENTRAL_DUTIES:=["couple","bag","run","family","phone","leash","cup","camera","stroller","walk","couple","call","walk","bag","cup","phone"]
const STREET_DUTIES:=["bag","couple","call","phone","walk","leash","bag","commute","family","walk","commute","cup","stroller","walk","bag","call","couple","walk","family","run","walk","phone"]
const UNITS:=["walk","bag","walk","phone","call","walk","cup","commute","walk","camera"]

static func district(path)->String:
	var p:Vector2=path.at(path.length*.5)
	if path.street:return "centre" if p.distance_to(Vector2(267,466))<510. else "street"
	if p.y<78. and p.x<424. and p.x> -750.:return "park"
	if p.x>335. and p.y<171.:return "lake"
	if p.distance_to(Vector2(684,512))<310. or p.distance_to(Vector2(180,530))<427.:return "centre"
	return "garden"

static func choose(path,i:int,n:int)->String:
	# Spread activities along a promenade, including paths populated by only
	# a handful of people. Avoid strollers and overtaking on a narrow bank.
	var code:int=path.index*7+i
	if not path.double:
		return UNITS[code%UNITS.size()] if path.street else ["walk","camera","cup","walk","phone","walk","bag"][(code+i)%7]
	if path.length>117. and n>=3 and (not path.street or (path.length>265. and path.index%3==0)):
		var cyclist:=maxi(1,floori(n*.48))
		# Keep space for a dog walker on the path from the Ferris wheel to
		# the upper park. Riders start at the far end of this promenade.
		if not path.street and n>=6 and path.at(path.length*.5).distance_to(Vector2(41,-268))<49.:cyclist=n-1
		if i==cyclist:return "bike"
	var list:Array=STREET_DUTIES if path.street else (CENTRAL_DUTIES if path.scene=="centre" else PARK_DUTIES)
	if not path.street:
		var middle:Vector2=path.at(path.length*.5)
		if middle.distance_to(Vector2(41,-268))<49.:
			list=PARK_DUTIES
			code=i
		elif middle.distance_to(Vector2(310,290))<45.:
			list=CENTRAL_DUTIES
			code=i+(0 if middle.x<310. else 5)
	var role:String=list[code%list.size()]
	if path.length<34. and role in ["run","stroller","leash"]:role="camera" if not path.street else "bag"
	if role=="stroller" and (n<2 or path.length<60.):role="family"
	return role

static func boulevard(path)->int:
	if path.street or not path.double or path.length<170.:return 0
	var d:float=path.curve.get_closest_point(ENTRANCE).distance_to(ENTRANCE)
	if d<4.:return 1
	if d<15.:return 2
	return 0

static func arrival(a,side:int)->void:
	# Stage only the beginning of each outing, once at world creation. People
	# keep their own progress when we leave and return to the boulevard.
	var offset:float=a.path.curve.get_closest_offset(ENTRANCE)
	if side==1:
		match a.role:
			"run":
				a.s=offset-12.47
				a.going=1.
			"family":
				a.s=offset+8.81
				a.going=-1.
			"leash":
				a.s=offset+21.4
				a.going=-1.
			"bike":a.s=offset+37.8
	else:
		match a.role:
			"stroller":a.s=offset+14.76
			"bike":a.s=offset+52.35
			"couple":a.s=offset+29.85
	a.lane=a.going*.397

static func ensemble(p,kind_list:Array,rng:RandomNumberGenerator,last:=-1)->int:
	var index:=rng.randi_range(0,kind_list.size()-1)
	for i in kind_list.size():
		var kind:int=kind_list[(index+i)%kind_list.size()]
		if kind!=last and kind<p.models.variants-p.models.CHILDREN:return kind
	return p.adult(rng)

func dress(p,a,role:String,rng:RandomNumberGenerator,last:int)->void:
	var clothes:Array=Person.ADULTS
	match role:
		"bike":clothes=[0,1,3,5,11,15,17,19,22]
		"run":clothes=Person.ATHLETES
		"stroller","family":clothes=Person.PARENTS
		"commute","camera":clothes=Person.ACTIVE
		"child":
			a.kind=p.child(rng)
		_:pass
	if role!="child":a.kind=ensemble(p,clothes,rng,last)
	a.dye=rng.randi_range(0,15)
	a.size=rng.randf_range(.966,1.046)
	a.phase=rng.randf()
	p.label(a,role,rng.randf())
	if not a.moving:return
	var casual:float=1.09+a.energy*.32
	if a.kind in Person.OLDER:casual*=.83
	match role:
		"commute":casual*=1.17
		"phone","cup","leash":casual*=.95
		"couple","family","stroller":casual=.94+a.energy*.234
		"bike":casual=3.46+a.energy*.93
		"run":a.jog=p.models.stride(a.kind,1.)*a.size*(1.34+.236*a.energy)
	a.cruising=casual
	a.speed=a.jog if a.jog>.0 else casual
	a.pace=1.
	a.run=1. if a.jog>.0 else .0

# Street activity follows both daylight and the civil clock. At 17:30 in
# January the lamps are already on, but commuters and dog walkers are still
# outside. Keep dawn, dusk and the late-night floor continuous across midnight.
static func street_density(level:int,hour:float,night:float,winter:float)->float:
	if level<=0:return .0
	var morning:=smoothstep(5.1,7.53,hour)
	var evening:=1.-smoothstep(18.86-winter*.32,23.57-winter*.56,hour)
	var shift:=.22+.718*morning*evening
	var daylight:=1.-.78*night
	return (1. if level==2 else .695)*maxf(daylight,shift)

static func attendance(a,hour:float,rain:float,winter:float)->float:
	var morning:=1.-smoothstep(.0,3.8,absf(hour-8.))
	var evening:=1.-smoothstep(.0,3.8,absf(hour-18.))
	var noon:=1.-smoothstep(.0,5.2,absf(hour-13.))
	var day:=smoothstep(5.2,8.6,hour)*(1.-smoothstep(19.2,22.4,hour))
	match a.role:
		"bike":return (.69+.31*day)*(1.-rain*.79)*(1.-smoothstep(.15,.83,winter))
		"run","exercise":return (.42+.61*maxf(evening,morning))*(.23+.77*day)*(1.-rain*.83)*(1.-winter*.36)
		"skate":return day*(1.-smoothstep(.01,.22,rain))*(1.-smoothstep(.1,.38,winter))
		"ball":return day*(1.-rain*.84)*(1.-winter*.84)
		"keeper":return smoothstep(5.1,6.65,hour)*(1.-smoothstep(15.,18.75,hour))*(1.-.96*rain)
		"painter":return day*(1.-smoothstep(.06,.27,rain))*(1.-smoothstep(.14,.43,winter))
		"angler":return (.56+.34*maxf(evening,morning)+.18*day)*(1.-rain*.32)
		"family","child","stroller","play":return day*(.72+.38*maxf(noon,evening))*(1.-rain*.83)*(1.-.36*winter)
		"leash":return (.73+.42*maxf(evening,morning))*(1.-rain*.49)
		"couple":return (.64+.47*evening)*(1.-rain*.56)
		"camera","photo","selfie":return (.45+.56*day)*(1.-rain*.91)
		"bag","commute":return .59+.56*maxf(morning,evening)
		"wait":return .2+smoothstep(5.1,6.1,hour)*(1.-smoothstep(19.25,20.2,hour))
	return 1.

static func sight(pos:Vector2)->Vector2:
	var best:=INF
	var focus:=Vector2.INF
	for v:Array in SIGHTS:
		var d:=pos.distance_squared_to(v[0])
		if d<best:
			best=d
			focus=v[0]
	return focus

static func pause_job(a)->String:
	match a.role:
		"run":return "watch" if a.break_count%2 else "stretch"
		"family","couple":return "talk"
		"camera":return "selfie" if a.break_count%3==0 else "photo"
		"commute":return "watch"
		"walk":return ["watch","idle","phone","idle"][a.break_count%4]
	return a.role

func outing(a,p,dt:float,hostile_weather:bool,close:bool)->void:
	a.consider(dt)
	a.break_time=maxf(.0,a.break_time-dt)
	if a.lead:
		a.break_time=a.lead.break_time
	elif a.role=="bike":a.break_time=.0
	elif a.wait<=.0 and a.turning<=.0 and a.held_for<=.0 and a.pace>.43:
		a.break_in-=dt
		if a.break_in<=.0 and a.yielding<=.0:
			var pause_length:=1.52+fposmod(a.age*.237+a.energy,1.)*2.52
			if a.role=="run":pause_length+=1.36
			if a.role=="camera":pause_length+=2.83
			if a.role=="leash":pause_length+=1.13
			if a.path.double or a.role=="camera":
				a.break_time=pause_length if not hostile_weather else 1.17
			a.break_in=a.cycle*(.46 if a.role=="leash" else (1.58 if a.role in ["run","commute"] else 1.))
			a.break_count+=1
	var rest:bool=a.wait>.08 or a.break_time>.0
	var hard_stop:bool=a.held_for>.0 or rest
	var crowding:bool=a.pace<.74 or a.yielding>.0
	var pace_target:float=a.cruising
	if a.role=="bike":
		var left:float=absf(a.limit-a.s if a.going>.0 else a.base-a.s)
		var heading:Vector2=a.path.heading(a.s+3.8*a.going)*a.going
		var alignment:=clampf(heading.dot(a.facing),.0,1.)
		pace_target=minf(.94+sqrt(left*1.95),a.cruising*lerpf(.43,1.,smoothstep(.51,.95,alignment)))
		if hard_stop or crowding or a.turning>.01:pace_target=.84
	elif a.jog>.0:
		var to_end:float=a.limit-a.s if a.going>.0 else a.s-a.base
		var just_turned:float=a.s-a.base if a.going>.0 else a.limit-a.s
		var slow:bool=hard_stop or crowding or a.turning>.01 or to_end<4.5 or just_turned<1.9
		var sprint:float=.0 if slow else 1.
		pace_target=lerpf(a.cruising,a.jog*(1.-.15*p.models.winter),sprint)
	elif hostile_weather and not a.mate and not a.lead and a.role!="stroller":
		pace_target*=1.085
	if a.lead:
		pace_target=a.lead.speed
	elif a.young and a.mate:
		pace_target=a.mate.cruising
	a.speed=move_toward(a.speed,pace_target,dt*1.65)
	if a.jog>.0:a.run=smoothstep(1.37,2.38,a.speed*a.pace)
	if a.role=="bike":
		a.job="bike"
		return
	if not close:return
	var partner=a.lead if a.lead else a.mate
	var beat:float=fposmod(a.age+11.*a.beat,22.)
	if partner!=null:
		# Share the conversational turn, not the timing of every glance.
		# A listener lingers after the last word while the other walker
		# is already checking the path ahead.
		var pair_time:float=fposmod(p.local_seconds+mini(a.uid,partner.uid)*.564,16.3)
		var speaking_now:bool=(pair_time<3.27 if a.partner_side==0 else pair_time>4. and pair_time<7.8)
		var notice:float=.0 if a.partner_side==0 else .19+.24*a.beat
		var release:float=(8.49 if a.partner_side==0 else 7.96)+.41*a.energy
		if a.young and a.yielding>.0:
			a.job="walk"
		elif rest or (pair_time>=notice and pair_time<release and a.pace>.5 and a.turning<=.0):
			a.job="talk" if speaking_now else "listen"
			var period:float=(3.13 if a.lead else 2.67)+1.08*a.beat
			var forward:bool=a.pace>.3 and fposmod(a.age+1.17*a.beat,period)<1.17+.39*a.energy
			if a.heard<=.0 and not forward:
				a.observation=.22+.13*a.beat
				a.look_at=partner.xz
				a.look_pitch=partner.eyes_high-a.eyes_high
		else:a.job="walk"
		return
	if a.turning>.0 or hard_stop:
		a.job=pause_job(a) if rest or a.role in ["bag","cup","leash","stroller"] else "idle"
		if a.heard<=.0 and a.job in ["photo","selfie"]:
			a.look_at=sight(a.xz)
			a.observation=.25
			a.look_pitch=.0
	elif a.role in ["phone","call"]:
		a.job=a.role if beat<15.2 else "walk"
	elif a.role in ["bag","cup","leash","stroller"]:a.job=a.role
	elif a.role=="commute" and beat>19.:a.job="watch"
	else:a.job="walk"
	if hostile_weather and a.job in ["photo","selfie","phone","stretch"]:a.job="walk"
