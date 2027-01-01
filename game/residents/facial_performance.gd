extends RefCounted
## A short-lived beat can move a brow or one cheek without changing the
## resident's activity. The listener has a separate time line. All times
## below use the person's simulation clock, including pauses and travel.

enum Tone { TALK, WELCOME, QUESTION, REMEMBER, JOKE, WORRY, WARNING }
const WARM:=["hi","hello","helloagain","morning","evening","cheer","thanks","back","familiar","free","visit","meet","pet","coo","dog","photo","encore","sun","yes","nice","yield","ch_granny","ch_ride"]
const MEMORY:=["ch_train","ch_train2","ch_birch","ch_birch2","ch_books","ch_books2","ch_record","ch_knit","ch_knit2","remember","story","art6","winterfish"]
const TROUBLE:=["slush","mind","cold","rain","pass","pause","hurry","ch_rain","ch_cold","ch_alarm","ch_clock","duet_keys","duet_boot"]
const CAUTION:=["bang","driver","brush","horn","bike"]

var tone:=Tone.TALK
var start:=-100.
var length:=.0
var listening:=false
var question_end:=.0
var emphasis:=.0
var grin:=.0
var squint:=.0
var frown:=.0
var lift:=.0
var cheek:=.0
var crooked:=.0
var blink_start:=-100.
var next_blink:=-100.
var pause:=.0
var fixation:=Vector2.ZERO
var next_fixation:=-1.
var attending:=false
var caught_at:=-100.
var glance:=Vector2.ZERO
var target:=Vector2.ZERO
var effort:=.0

func begin(time:float,duration:float,key:String,words:String,hear:bool)->void:
	start=time
	length=duration
	listening=hear
	pause=.0
	var question:=words.find("?")
	question_end=float(question+1)*duration/maxi(1,words.length()) if question>=0 else -.99
	emphasis=1. if words.contains("!") else .0
	if key in CAUTION:tone=Tone.WARNING
	elif key in TROUBLE:tone=Tone.WORRY
	elif key in WARM:tone=Tone.WELCOME
	elif key in MEMORY:tone=Tone.REMEMBER
	elif (key.begins_with("duet_") and key.ends_with("3")) or (key.begins_with("ch_") and key.ends_with("2")) or key.ends_with("_known") or key in ["duet_boot2","duet_violin2","ch_dog","ch_hot","ch_bag"]:tone=Tone.JOKE
	elif question>=0:tone=Tone.QUESTION
	else:tone=Tone.TALK

func hearing(time:float)->bool:
	return listening and time<start+length+.28

func end(time:float)->void:
	# Cut the phrase, including its planned ending. An interrupted joke
	# must not cue a reaction to the words that were never heard.
	if time<start+length-.075:
		start=-100.
		listening=false

func blink(age:float,seed:float,demand:bool)->float:
	# No metronome in a crowd. Prefer a break between phrases to the
	# middle of a word. Avoid stacking a spontaneous and a reactive blink.
	if next_blink<.0:next_blink=age+.5+seed*3.93
	if (age>=next_blink or demand) and age-blink_start>1.17:
		blink_start=age
		next_blink=age+3.32+seed*1.41+1.23*sin(age*7.61+seed*19.7)
	var t:=(age-blink_start)*(.93+.16*seed)
	return smoothstep(.0,.062,t)*(1.-smoothstep(.085,.199,t))

func look(age:float,seed:float,dt:float,engaged:bool,attentive:bool,reading:float,phone:bool)->void:
	# Discrete fixations: when someone is close, alternate between their
	# eyes and mouth. The head has its own, much slower, change of aim.
	# A glance at the mouth is short. Stay longer on an eye, and
	# acquire a speaker immediately when someone catches our attention.
	var change:=attending!=engaged
	if change and engaged:caught_at=age
	attending=engaged
	if change or age>=next_fixation:
		var index:=floori(age*7.3+seed*31.)
		var choice:=sin(index*14.37+51.8*seed)
		var side:=cos(index*5.947+seed*83.1)
		if engaged:
			var down:=choice>(.40 if attentive else .68)
			target=Vector2(.009*side,-.065+.013*choice) if down and not change else Vector2(.024*signf(side),.010*choice)
			next_fixation=age+(.255+.117*seed if down else .66+.31*choice+.15*side)
		else:
			target=Vector2(.082*side,.041*choice-.008)
			next_fixation=age+.71+.28*choice+.22*seed
	var aim:=target+glance
	if reading>.0:
		# Several short fixations along a printed line, then a quick
		# return to its start. The page held in one hand is narrower.
		var lines:=age*(.69+.14*seed)+seed*4.32
		var line:=floorf(lines)
		var order:=floorf((lines-line)*5.)
		var width:=.048 if phone else .093
		var page:=Vector2((2.-order)*.5*width,.017-.011*fposmod(line,5.))
		aim=aim.lerp(page,reading)
	fixation=fixation.lerp(aim,1.-exp(-dt*38.))

func pose(anim:Dictionary,dt:float,time:float,seed:float,beat:float,observing:bool,stress:float,alarm:float,voice:Vector4,distance:float)->void:
	var elapsed:=time-start
	var rest:=elapsed-length
	var live:=elapsed>=.0 and rest<.69
	var delay:=.17+.115*beat if listening else .0
	var held:=smoothstep(delay,delay+.235,elapsed)*(1.-smoothstep(.06,.64,rest)) if live else .0
	var finish:=held*smoothstep(-minf(.86,length*.53),.025,rest-delay)
	var direction:=-1. if beat<.5 else 1.
	var scale:=.81+.30*seed
	var response:=.0
	var smile:=.0
	var tension:=.0
	var raised:=.0
	var brow:=.0
	var grin_side:=.0
	var aside:=Vector2.ZERO
	if live:
		# An answer to a question and the punchline arrive late in the
		# sentence. Never mirror a grin at the first sound of a voice.
		var offset:=elapsed-question_end-delay
		var asking:=held*smoothstep(-.78,-.14,offset)*(1.-smoothstep(.02,.53,offset))
		brow=.71*asking
		grin_side=.18*asking
		raised=.25*asking+.11*held*emphasis
		if listening:
			var ack:=rest+.27-.17*beat
			response=smoothstep(-.21,.012,ack)*(1.-smoothstep(.015,.255,ack))
			raised+=.32*response
		match tone:
			Tone.WARNING:
				tension=.91*held
				raised+=.64*held*(1.-smoothstep(.26,.65,elapsed))
			Tone.WORRY:
				tension=.54*held
				brow+=.24*held
			Tone.WELCOME:
				smile=.46*held+.13*finish
				raised+=.23*held
				grin_side+=.14*held*(1.-finish)
			Tone.REMEMBER:
				# Look away while remembering, then check the other person's
				# reaction before the end of the thought.
				var memory:=smoothstep(.19,.28,elapsed)*(1.-smoothstep(.49,.57,elapsed/maxf(length,.32)))
				aside=Vector2(direction*(.089+.058*beat),-.037-.045*seed)*memory*held
				smile=.134*held+.337*finish
				grin_side+=.157*finish
				brow+=.22*held+.11*memory
			Tone.JOKE:
				var reveal:=smoothstep(-minf(length*.64,1.35),-.07,rest) if not listening else smoothstep(-.56,.055,rest)
				smile=held*(.12+.78*reveal)
				grin_side+=held*(.19+.45*reveal)
				raised+=held*(.24-.49*reveal)
			Tone.QUESTION:
				smile=.16*finish
				tension=.17*held-.13*asking
	# Silent activities use the same lid, cheek and lip controls. Keep the
	# voice authoritative even when a runner stops to answer the player.
	var job:String=anim.mode
	var activity:float=.0 if live or observing else anim.amount
	var reading:=activity if job in ["phone","read"] else .0
	var concentrate:=activity if job in ["photo","chess","painter","angler"] else .0
	var photo:=activity if job=="selfie" else .0
	var running:=float(anim.run)*activity if job in ["walk","run"] else .0
	effort=lerpf(effort,running,1.-exp(-dt*(3.74 if running>effort else 1.12)))
	if effort>.025 and not live and not observing and anim.mouth.x<.0 and anim.speaking<.01:
		var exhale:=smoothstep(-.74,.85,sin(time*(3.12+beat*.55)+seed*TAU))
		anim.mouth=Vector2(effort*(.039+.131*exhale),-.19*effort*exhale)
	tension=maxf(tension,maxf(alarm*.82,.157*reading+.245*concentrate+.19*running))
	smile+=photo*.65
	grin_side+=photo*.39
	raised+=photo*.23-.13*reading
	var engaged:=observing or held>.02
	glance=glance.lerp(aside,1.-exp(-dt*36.))
	var prior:=pause
	pause=pause+dt if voice.y<.085 and voice.z<.20 else .0
	var breath:=live and not listening and elapsed>.33 and rest<-.21 and prior<.15 and pause>=.15
	var closure:=blink(time,seed,breath or (response>.78 and seed<.45) or (alarm>.65 and alarm<.97))
	look(time,seed,dt,engaged,listening and held>.1,reading,job=="phone")
	# The brows acknowledge new eye contact before the cheek responds.
	# Stagger the small asymmetry so both sides do not move in lockstep.
	if engaged and (not live or (not listening and tone!=Tone.WARNING)):
		var hold:=time-caught_at
		var onset:=smoothstep(.018,.138,hold)*(1.-smoothstep(.174,.43,hold))
		raised+=onset*(.12+.19*seed)
		grin_side+=.068*onset
		if not live:
			smile+=.129*smoothstep(.15,.43,hold)*(1.-smoothstep(.61,1.31,hold))*(1.-alarm)
	# The eyes catch up before the soft tissues. A bright syllable can
	# lift the outside of a brow without raising both sides of the mouth.
	var ease:=1.-exp(-dt*8.6)
	var quick:=1.-exp(-dt*13.4)
	grin=lerpf(grin,smile*scale,ease)
	frown=lerpf(frown,tension,ease)
	lift=lerpf(lift,scale*(raised+.38*voice.x+.19*voice.y+.12*stress),quick)
	var lead:=1.-exp(-dt*(12.7 if absf(crooked)<grin_side else 6.62))
	crooked=lerpf(crooked,direction*(grin_side+.11*grin+.102*stress),lead)
	var base:=.94 if tone==Tone.TALK else (.92-.53*held)
	var warmth:=clampf(float(anim.smile)*base+grin,0.,1.)*(1.-minf(1.,1.62*frown))
	var cheek_goal:=minf(1.,.76*warmth+.27*smile+.091*voice.y)
	cheek=lerpf(cheek,cheek_goal,ease if cheek_goal<cheek else quick)
	var narrow:=.20*reading+.13*concentrate+.15*running
	squint=lerpf(squint,clampf(narrow+.68*cheek+.29*frown-.27*lift-.13*brow,-.48,.88),quick)
	var near:=minf(.037,.031/maxf(.75,distance)) if engaged else .0
	anim.smile=warmth
	anim.acknowledge=response
	anim.pitch+=.047*lift-.061*response+.011*finish
	anim.expression.a+=.052*response-.033*lift
	# An active blink is always >= 1 in the atlas. Zero selects the
	# shader fallback for distant walkers, the studio and older rigs.
	anim.fixation=Color(fixation.x,fixation.y,1.+closure,near)
	anim.brows=Color(clampf(lift,-.71,1.),brow,frown,squint)
	anim.cheeks=Color(cheek,crooked,voice.z,voice.w)
