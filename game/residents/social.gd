extends RefCounted
## A voice belongs to a resident. Only the main exchange drives the prompts.
## A passerby can finish speaking quietly when you turn to someone else.
const Person=preload("res://game/residents/person.gd")
const Overlay=preload("res://game/ui/neighbour_hud.gd")
const Titles=preload("res://game/residents/tips.gd")
const Reactions=preload("res://game/residents/street_reactions.gd")
const TOPICS:={"turn":"later","pond":"walkthere","slush":"mind","shortcut":"scenic","remember":"story","home":"together","near":"yes"}
const AUDIBLE:=13.
const SOUND_FILE:="res://snd/neighbours/%s_%s.ogg"
var game
var traffic:=Reactions.new()
var street:=preload("res://game/residents/street_sounds.gd").new()
var tips:=Titles.new()
var tales:=preload("res://game/residents/tales.gd").new()
var film:=preload("res://game/residents/film_talk.gd").new()
var secrets:=preload("res://game/residents/keepsakes.gd").new()
var moments:=preload("res://game/residents/moments.gd").new()
var overlay:=Overlay.new()
var lines:Dictionary={}
var clips:Dictionary={}
var speech:=AudioStreamPlayer3D.new()
var pet_sound:=AudioStreamPlayer3D.new()
var steps:Array[AudioStreamPlayer3D]=[]
var voice_motion:=preload("res://game/residents/voice_motion.gd").new()
var mixer_clock:=false
var speaker:Person
var pending_line:=""
var pending_subtitle:=""
var bystander:Person
var partner_listening:Person
var background_listener:Person
var background:AudioStreamPlayer3D
var last_motion:=preload("res://game/residents/voice_motion.gd").new()
var remaining:=.0
var next_speaker:Person
var question:Person
var queued_chat:=false
var asking:=false
var followup:=""
var delay:=.0
var quiet:=2.5
var priority:=.0
var locked:=.0
var pet_pause:=.0
var cue_time:=.0
var seen:={}
var pet_index:=0
var interactions:=0
var sounded:=""
var voice_db:=-11.9
var voice_shield:=.42
var same_phrase:={}
var speaking_now:=.0
var last_from:=0
var show_sketch:=-1
var sketch_until:=.0
var rng:=RandomNumberGenerator.new()

func setup(g,_p)->void:
	game=g
	street.setup(g.sound)
	voice_motion.setup()
	last_motion.index=voice_motion.index
	last_motion.prosody=voice_motion.prosody
	last_motion.lag=voice_motion.lag
	last_motion.rate=voice_motion.rate
	background=AudioStreamPlayer3D.new()
	setup_channel(background,3.8,20.)
	mixer_clock=g.tour.is_empty() and DisplayServer.get_name()!="headless"
	moments.setup(g)
	tips.setup(g.world,g.neighbour_notes)
	tips.follow(g.neighbour_target)
	tips.restore_pin(g.map_goal)
	tips.seasonal_entrance(g.walker)
	lines=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	tips.recordings(lines)
	tales.setup(lines,g.recent_topics)
	rng.seed=17761902
	g.hud.root.add_child(overlay)
	setup_channel(speech,3.8,20.)
	setup_channel(pet_sound,2.4,15.)
	for i in 6:
		var step:=AudioStreamPlayer3D.new()
		setup_channel(step,1.58,8.)
		steps.append(step)

func setup_channel(channel:AudioStreamPlayer3D,unit:float,radius:float)->void:
	channel.bus=&"World"
	channel.unit_size=unit
	channel.max_distance=radius
	channel.max_db=.0
	game.sound.add_child(channel)

func voice(a:Person)->String:
	if a.young:return ""
	if a.kind in Person.MEN:
		if a.role=="chess":return "youth" if a.kind==1 else "timur"
		if a.role=="fetch":return "timur"
		return "youth" if a.kind in [0,1,11,15,16] and a.beat<.79 else "timur"
	if a.kind in Person.OLDER:return "nina"
	# The woman on the first fishing platform has a story about keeping
	# quiet on the water. Use her voice consistently for every response.
	if a.role=="angler" and a.kind==7:return "lida"
	if a.kind in [8,20]:return "lida" if a.energy<.76 else "anna"
	return ["anna","lena","lida","lena","anna"][posmod(a.uid*11+a.dye,5)]

func name_of(a:Person)->String:
	if a.role=="feed":return "У голубей"
	if a.role=="guitarist":return game.people.buskers.title()
	if a.role=="audience":return "У музыканта"
	if a.role=="chess":return "В шахматном павильоне"
	if a.role=="fetch":return "На лужайке с собакой"
	if a.seat:return "На скамейке"
	if a.role=="painter":
		var card:Dictionary=game.people.painters.info(a.uid)
		return card.get("name","Художник")+"    ·    Этюд в заметках   J"
	if a.role=="vendor":
		var market:String=game.people.market.kind(a.uid)
		return {"fruit":"Фруктовый ряд","honey":"Лавка мёда","flowers":"Цветочная лавка","cotton":"Сладкая вата"}.get(market,"За прилавком")
	if a.role=="customer":return "Покупатель" if a.kind in Person.MEN else "Покупательница"
	if a.role=="cross":return "На переходе"
	if a.role=="keeper":return game.people.keepers.info(a.uid).get("name","Во дворе")
	if a.role=="wait":return "На остановке"
	if a.role=="angler":return "На рыбалке"
	if a.role=="ball":return "На площадке"
	if a.role=="leash":return "На прогулке с собакой"
	if a.role in ["play","family","stroller"]:return "На прогулке с детьми"
	if a.role=="run":return "На пробежке"
	if a.role=="bike":return "На велосипеде"
	if a.role=="skate":return "На скейтборде"
	return "Прохожий" if a.kind in Person.MEN else "Прохожая"

func reset()->void:
	hush()
	moments.reset()
	tales.reset()
	secrets.reset()
	quiet=1.9
	locked=.0
	priority=.0
	cue_time=.0
	pet_pause=.0
	sounded=""
	show_sketch=-1

func hush()->void:
	end_background()
	street.hush()
	traffic.reset()
	moments.posing_uid=0
	moments.framed_for=.0
	speech.stop()
	pet_sound.stop()
	for step in steps:step.stop()
	release_voice()
	next_speaker=null
	question=null
	queued_chat=false
	asking=false
	locked=.0
	priority=.0
	followup=""
	speaking_now=.0
	overlay.clear()

func end_background()->void:
	if bystander:
		bystander.stop_voice()
		end_listening(background_listener)
		background_listener=null
		background.stop()
		bystander=null

func finish_in_background()->void:
	# Swap the live channels and their playback cursors. No seeking, no
	# restart and no mid-word cut when the player starts a conversation.
	end_background()
	bystander=speaker
	remaining=speaking_now
	background_listener=partner_listening
	partner_listening=null
	var track:=background
	background=speech
	speech=track
	var motion:=last_motion
	last_motion=voice_motion
	voice_motion=motion
	speaker=null

func end_listening(a:Person)->void:
	if a and a.facial and a.facial.listening:a.facial.end(a.age)

func release_voice()->void:
	pending_line=""
	pending_subtitle=""
	if speaker:
		speaker.stop_voice()
	end_listening(partner_listening)
	partner_listening=null
	speaker=null

func allowed()->bool:
	return game.walker.active and game.hud.kind==""

func foot(a:Person,dist2:float)->void:
	if not allowed() or a.pace<.27 or a.role=="bike":return
	if dist2>18. and a.run<.44:return
	var w:Walker=game.walker
	var surface:String=w.town.surface(a.xz.x,a.xz.y,a.y)
	if game.sound.snow>.4:surface="snow"
	elif game.sound.moisture>.39 and surface in ["asphalt","stone","dirt"]:surface="wet"
	var options:Array=game.sound.foot.get(surface,[])
	if options.is_empty():return
	for step in steps:
		if step.playing:continue
		step.stream=options[rng.randi_range(0,options.size()-1)]
		step.global_position=Vector3(a.xz.x,a.y+.07,a.xz.y)
		step.pitch_scale=(1.15 if a.young else .936+a.energy*.112)+rng.randf_range(-.047,.062)
		step.volume_db=(-24.8 if a.young else -22.3)+a.run*3.6+rng.randf_range(-1.,1.)
		step.play()
		return

func head(a:Person)->Vector3:
	return Vector3(a.xz.x,a.y+a.eyes_high-.47*a.sit,a.xz.y)

func clip(voice_set:String,id:String)->AudioStream:
	var path:=SOUND_FILE%[voice_set,id]
	if not clips.has(path):clips[path]=load(path) if ResourceLoader.exists(path) else null
	return clips[path]

func pet_play(what:String,pos:Vector3,direct:bool,call_id:="")->void:
	if not direct and (pet_pause>.0 or pet_sound.playing or priority>.0):return
	var id:="collar"
	if what=="cat":id=call_id if call_id!="" else ("cat2" if rng.randf()<.58 else "cat4")
	if what=="dog":
		pet_index=(pet_index+1)%4
		id="dog%d"%(pet_index+1)
	pet_sound.stream=clip("dogs" if what=="dog" else "pets",id)
	pet_sound.volume_db=(-7.4 if direct else -17.)-(1.4 if what=="collar" else .0)
	pet_sound.pitch_scale=rng.randf_range(.932,1.085)
	pet_sound.global_position=pos
	if pet_sound.stream:pet_sound.play()
	pet_pause=6.73 if direct else rng.randf_range(11.,17.)

func say(a:Person,key:String,direct:=false,suffix:="")->float:
	if not a or a.young or a.voice.is_empty():return .0
	var choices:Dictionary=lines.get(a.voice,{})
	if key=="thanks" and direct and a.role=="ball":
		if a.ball.returns%2 and choices.has("cheer"):key="cheer"
		elif not choices.has("thanks"):return .0
	var written:=direct and suffix!="" and not choices.has(key)
	if not choices.has(key) and not written:
		if not direct:return .0
		key="hi" if choices.has("hi") else "hello"
	# A missing directional cue may still be read. Never play a second
	# greeting or abruptly change the speaker's voice in the middle of a chat.
	var spoken:Array=[suffix,clampf(suffix.length()*.065,2.4,6.)] if written else choices.get(key,[])
	if spoken.is_empty():return .0
	if not direct and (priority>0. or speaking_now>.0):return .0
	if not direct and game.people.local_seconds<float(same_phrase.get(a.voice+key,-1.)):return .0
	if direct and speaker==a and priority<=.0 and speaking_now>.07 and speech.stream:
		# Keep the gesture immediate. Let a spontaneous remark finish before
		# the reply, including the breath between the two recordings.
		pending_line=key
		pending_subtitle=suffix
		next_speaker=null
		priority=speaking_now+.3
		return speaking_now+float(spoken[1])/speech.pitch_scale
	if bystander==a:end_background()
	if direct and speaker and speaker!=a and speaking_now>.14 and speech.stream and background:
		finish_in_background()
	release_voice()
	speaker=a
	next_speaker=null
	followup=""
	speech.stop()
	speech.stream=null if written else clip(a.voice,key)
	speech.global_position=head(a)
	speech.pitch_scale=.947+.102*a.beat
	var to_driver:=key in Reactions.ROAD_LINES
	voice_db=-6.5 if direct else (-5.1 if to_driver else -11.9)
	voice_shield=.0 if direct else .42
	speech.volume_db=voice_db+game.sound.outside_db*voice_shield
	voice_motion.start(a.voice,key if speech.stream else "")
	a.mouth=voice_motion.at(.0)
	a.inflections=voice_motion.inflection(.0)
	if speech.stream:speech.play()
	var length:float=spoken[1]/speech.pitch_scale
	speaking_now=length+.14
	a.say_for(length,key,spoken[0])
	# A partner reacts to their own conversation, never to a passing
	# driver's warning or a remark addressed to the player.
	if not direct and (key.begins_with("duet_") or key in TOPICS or key in TOPICS.values() or key in ["actor","reply","family"] or key.begins_with("sell") or key.begins_with("buy")):
		var peer:Person=other(a)
		if peer and not peer.off and peer.greet_left<=.0 and peer.speak_for<=.0 and peer.xz.distance_squared_to(a.xz)<6.5:
			partner_listening=peer
			peer.listen_for(length,key,spoken[0])
	a.response=length+(5.7 if direct else rng.randf_range(15.,26.))
	if key=="visit":a.recommendation=""
	sounded=key
	last_from=a.uid
	quiet=length+rng.randf_range(3.43,6.1)
	same_phrase[a.voice+key]=game.people.local_seconds+29.
	if direct:priority=maxf(2.2,length+.43)
	var subtitle:String=spoken[0] if suffix=="" else suffix
	if direct or to_driver or (a.xz.distance_squared_to(Town.v2(game.walker.cam.global_position))<23. and key not in ["call","dog"]):
		var screen_time:=maxf(2.2,length+.43) if suffix=="" else clampf(.076*subtitle.length()+.67,4.7,8.5)
		var title:=name_of(a)
		if a.role=="painter" and not key.begins_with("art"):
			title=game.people.painters.info(a.uid).get("name","Художник")
		if key.begins_with("duet_"):title="Разговор рядом"
		overlay.say(title,subtitle,screen_time)
		if suffix!="":
			screen_time=maxf(screen_time,length+.56)
			overlay.line_left=screen_time
			priority=screen_time
	return length

func clear_path(cam:Vector3,to:Vector3,through_door:=false)->bool:
	var n:=ceili(cam.distance_to(to)/.29)
	var w:Walker=game.walker
	if w.trunk_between(cam,to):return false
	# Street obstacles do not include the bus while it is serving a stop.
	# Its door openings are handled separately by the photographer.
	var bus=w.town.streets.line
	if not through_door and bus and bus.online and Town.v2(cam).distance_squared_to(bus.position)<25.*25.:
		var local:Transform3D=game.people.transit.frame.affine_inverse()
		var shell:=AABB(Vector3(-1.22,.19,-5.75),Vector3(2.44,2.78,11.50))
		if shell.intersects_segment(local*cam,local*to)!=null:return false
	for i in range(1,n):
		var at:=cam.lerp(to,float(i)/float(n))
		var q:=Town.v2(at)
		if w.world.ground(q.x,q.y)>at.y or w.town.push(q,at.y).distance_squared_to(q)>.001:return false
	return true

func focus(p,cam:Vector3,direction:Vector3)->Person:
	var best:=INF
	var found:Person
	for a:Person in p.visible_people:
		if a.off or a.young or (a.role=="wait" and p.transit.owns(a)):continue
		var point:=head(a)
		var lower:=point-Vector3.UP*.65
		var target:=Geometry3D.get_closest_points_between_segments(cam,cam+direction*5.25,lower,point)[1]
		var offset:=target-cam
		var d:=offset.length()
		if d>5.25 or d<.09:continue
		var dot:=offset.dot(direction)/d
		if dot<.96-.087/d:continue
		var score:=d*.203+(1.-dot)*26.+(.085 if a.role in ["run","bike"] else .0)
		if score>=best or not clear_path(cam,point):continue
		best=score
		found=a
	return found

func local_remark(p,a:Person)->String:
	# A reader may look up from the page, a runner can invite the player
	# along. Avoid repeating a line already heard from a different face.
	var key:=""
	match a.role:
		"keeper":key="shovel" if p.keepers.cover>.122 else "sweep"
		"chess":key="chess"
		"angler":
			var trip=p.anglers.trips.get(a.uid)
			key="winterfish" if trip and trip.frosty else "angle"
		"run":key="sport"
		"audience":
			if p.buskers.music.playing:key="show"
		"ball":key="playing"
		"read":key="pages"
		"bag":key="bagchat"
		"photo","selfie","camera":key="photohello"
	if a.voice=="nina" and game.walker.zoom>.52 and key=="":key="photohello"
	if key=="" or not lines.get(a.voice,{}).has(key):return ""
	if float(same_phrase.get(a.voice+key,-1.))>p.local_seconds:return ""
	return key

func greeting(p,a:Person)->String:
	if not a.recommendation.is_empty() and tips.saved.get(a.recommendation,false) and lines.get(a.voice,{}).has("visit"):
		return "visit"
	if a.greet_count>0 and p.local_seconds-a.seen_at<156.:
		if a.greet_count>=3 and a.greet_count%3!=2:
			var memory:="helloagain" if a.greet_count%3==0 else "familiar"
			if lines.get(a.voice,{}).has(memory):return memory
		if a.greet_count%3==1:return "back"
		if a.greet_count%3==2:
			if p.models.rain>.28 and (a.voice!="timur" or a.umbrella>.7):return "rain"
			if p.models.winter>.44:return "cold"
			if p.hour>8. and p.hour<17. and p.models.rain<.06:return "sun"
			return "free" if a.voice=="nina" and not a.seat else "nice"
	if a.greet_count<=0 or p.local_seconds-a.seen_at>=156.:
		var remark:=local_remark(p,a)
		if remark!="":return remark
	if p.hour<10.5 and p.hour>=4.8:return "morning"
	if p.hour>=17.7 and p.hour<23.6:return "evening"
	if a.greet_count>0 and lines.get(a.voice,{}).has("meet"):return "meet"
	if a.greet_count>1:return "free"
	return "hi" if a.beat>.48 else "hello"

func address(key:Key,p)->bool:
	if not key in [KEY_V,KEY_X,KEY_Z] or not allowed():return false
	var cam:Camera3D=game.walker.cam
	var eye:=cam.global_position
	var direction:=-cam.global_basis.z
	var follow:=key==KEY_Z or (key==KEY_X and not asking)
	if locked>0. or follow and speaking_now>.0 and priority>.0:
		# Queue only one question, and only for the current speaker.
		if follow and not question and priority>.0:
			# Short greetings can finish just before the gesture does. The
			# audio channel is then free, but the same person is still there.
			var neighbour:=focus(p,eye,direction)
			if neighbour and neighbour.uid==last_from and neighbour.greet_count>0 and (neighbour==speaker or p.local_seconds-neighbour.seen_at<2.+priority):
				if key==KEY_Z and not tales.eligible(neighbour):return true
				question=neighbour
				queued_chat=key==KEY_Z
				if question.role not in ["cross","bike"]:question.held_for=maxf(question.held_for,maxf(locked,speaking_now)+.42)
		return true
	if key==KEY_V:
		if p.fetch.active:
			var activity:String=p.fetch.target(p,eye,direction)
			if activity=="aim":return true
			if not activity.is_empty() and p.fetch.use(p,eye,direction):
				var owner:Person=p.fetch.host(p.fetch.last_uid)
				var calling:bool=p.fetch.last_action=="fetch"
				if calling:pet_play("dog",p.fetch.last_position,true)
				if owner and not owner.off:
					owner.observation=1.75
					owner.look_at=Town.v2(eye)
					owner.look_pitch=eye.y-head(owner).y
					if priority<=.0:
						next_speaker=owner
						followup="pet" if calling else ("cheer" if owner.voice=="timur" else "thanks")
						delay=1.34 if calling else .77
				locked=.57
				return true
		for person in p.nearby_idlers:
			if person.ball and person.joint_order==0 and person.ball.return_pass(p,person,eye,direction):
				locked=.57
				return true
	var pet=p.pets.visible_target(eye,direction) if key==KEY_V else null
	if pet:
		if p.pets.greet(eye,direction):
			var call_id:=secrets.call_cat(self,pet,p.local_seconds)
			pet_play(p.pets.last_pet,p.pets.last_position,true,call_id)
			if p.pets.last_pet=="dog" and priority<=.0:
				for owner:Person in p.visible_people:
					if owner.role!="leash" or owner.off or not lines.get(owner.voice,{}).has("pet"):continue
					var dog=p.pets.dogs.get(owner.get_instance_id())
					if not dog or dog.greet_for<1.3 or dog.pos.distance_squared_to(Town.v2(p.pets.last_position))>.16:continue
					owner.react("nod",1.77,Town.v2(eye),.74)
					next_speaker=owner
					followup="pet"
					delay=1.38
					break
			locked=.86
		return true
	var a:=focus(p,eye,direction)
	if key==KEY_V and (not a or a.role=="feed"):
		var site=p.feeding.pick(p,eye,direction,a)
		if site:
			asking=false
			p.feeding.offer(p,site,eye,direction)
			locked=maxf(.38,minf(1.11,speaking_now))
			return true
	if not a:return false
	return respond(p,a,key==KEY_X,eye,key==KEY_Z)

func respond(p,a:Person,ask:bool,eye:Vector3,chat:=false)->bool:
	var line:=""
	var recollection:=[]
	if chat:
		if tales.eligible(a) and not tales.continuing(a,p.local_seconds) and game.get("cinema"):recollection=film.pick(game.cinema.journal,a)
		line=tales.choose(p,a,secrets) if recollection.is_empty() else "film_"+recollection[0]
		if line.is_empty():return false
	elif not ask:line=greeting(p,a)
	asking=ask
	var painter:=a.role=="painter" and not ask and not chat
	var aim:=Town.v2(eye)
	var title:=""
	var words:String="" if recollection.is_empty() else recollection[3]
	if ask:
		title=tips.suggest(aim,a)
		if title.is_empty():return false
		words=Titles.SUGGESTIONS[title][0]
		aim=tips.track
		line=tips.cue(a.voice,title)
		if not tips.saved[title]:a.recommendation=title
		if line=="ask" and a.greet_count>=2 and lines.get(a.voice,{}).has("offer"):line="offer"
		game.store()
	elif not chat and a.role=="guitarist":
		p.buskers.music.encourage()
		var known:Dictionary=lines.get(a.voice,{})
		line="encore" if known.has("encore") and (a.greet_count%2==0 or not known.has("thanks")) else "thanks"
	elif painter:
		var card:Dictionary=p.painters.info(a.uid)
		if card.is_empty():return false
		line="art%d"%card.index
		words=card.comment
		moments.recent=-1
		show_sketch=card.index
		sketch_until=p.local_seconds+14.
		if not game.sketches.has(card.title):
			game.sketches[card.title]=true
			game.store()
		overlay.art(card.texture)
	var length:=say(a,line,true,words)
	if length<=.0:return false
	if not recollection.is_empty():
		film.told(game.cinema.journal,recollection[0])
		game.store()
	var rushed:=a.role in ["run","bike","skate"] and a.pace>.67
	var gesture:="nod" if rushed or a.needs_hand() or a.beat>.69 else "wave"
	if ask:gesture="point"
	var duration:=maxf(1.59,length+.24) if not ask else 3.4
	var hold:=.0 if rushed and not ask else (maxf(3.77,length+.38) if ask else 1.17)
	if a.role=="bike":hold=.0
	if a.role in ["guitarist","feed"]:gesture="nod"
	if a.role=="cross" and p.crosswalks.crossing(a.uid):
		hold=.0
		gesture="nod"
		aim=Town.v2(eye)
	if painter:
		hold=length+.14
		duration=length+.18
	if ask:duration=maxf(duration,length*.72)
	if chat:
		tales.remember(a,line,p.local_seconds,length)
		secrets.hear(self,line,p.local_seconds)
		gesture="talk"
		hold=duration+(2.2 if tales.continuing(a,p.local_seconds) else .58)
	a.react(gesture,duration,aim,hold)
	a.greet_count+=1
	a.seen_at=p.local_seconds
	a.aware=duration+.65
	var partner=other(a)
	if partner:
		partner.observation=duration*.83
		partner.look_at=a.xz if chat else Town.v2(eye)
		partner.look_pitch=(head(a).y if chat else eye.y)-head(partner).y
		if chat and partner.moving:partner.held_for=maxf(partner.held_for,hold)
	locked=maxf(1.35,length+.09)
	interactions+=1
	return true

func other(a:Person):
	if a.moving:
		return a.lead if a.lead else a.mate
	return a.other

func reply(a:Person,peer:Person)->String:
	# Use only answers that make sense for the invitation. In particular,
	# Nina's question is addressed to a woman, and coffee isn't a walk.
	if peer.young or peer.voice==a.voice or a.voice=="youth" or peer.voice=="youth":return ""
	if a.voice=="nina" and peer.kind in Person.MEN:return ""
	if peer.voice in ["anna","lena"] and a.voice in ["lena","anna"]:return "reply"
	if peer.voice=="lida" and a.voice=="timur" and peer.beat>.5:return "reply"
	if peer.voice=="timur" and a.voice in ["anna","lena","lida"] and peer.beat<.65:return "reply"
	return "yes"

func caution(a:Person,p)->String:
	if a.voice=="youth":return "bell"
	if not p.bicycle and lines.get(a.voice,{}).has("horn"):return "horn"
	if a.voice=="lida":
		for b:Person in p.visible_people:
			if b.young and b.xz.distance_squared_to(a.xz)<26.:return "bike"
		return "bell" if other(a) else "pass"
	return "bike"

func overhear(p,a:Person)->String:
	if a.young or a.response>.0 or a.greet_left>.0 or a.sit>.3 and a.job=="read":return ""
	if a.role=="feed":
		var site=p.feeding.owners.get(a.uid)
		if site and p.feeding.birds.groups[site.id].visible and site.pause>.2:return "coo"
	if a.role=="vendor" and p.market.dialogue(a.uid):
		var buyer=other(a)
		if buyer and not buyer.off and buyer.response<=.0:return "sell"+p.market.kind(a.uid)
	if a.job=="call":return "call"
	if a.job in ["talk","listen"]:
		var peer:Person=other(a)
		if not peer or peer.off or a.xz.distance_squared_to(peer.xz)>6.5:return ""
		if not peer.young and peer.response<=.0 and peer.greet_left<=.0 and a.role in ["talk","couple"]:
			var exchange:=tales.exchange(a,peer,p.local_seconds)
			if exchange!="" and peer.xz.distance_squared_to(p.road_origin)<59.:return exchange
		if a.job!="talk":return ""
		if peer.young:return "family"
		if peer.response<=.0:
			var topic:=posmod(floori(a.age*.017)+a.uid,8)
			if peer.voice!=a.voice and topic in [1,3,5,6,7]:
				var prompt:="shortcut" if topic==1 else "remember" if topic==3 else "turn"
				if topic in [6,7] and p.models.winter>.48:prompt="slush"
				elif topic==6 and p.hour>=7. and p.hour<=19. and p.models.rain<.18:prompt="pond"
				var answer:String=TOPICS[prompt]
				var appropriate:bool=prompt!="remember" or (a.kind in Person.OLDER)==(peer.kind in Person.OLDER)
				if prompt in ["turn","pond"] and (a.seat or peer.seat):appropriate=false
				if appropriate and lines.get(a.voice,{}).has(prompt) and lines.get(peer.voice,{}).has(answer):
					if float(same_phrase.get(peer.voice+answer,-1.))<=p.local_seconds:return prompt
			if not game.near.is_empty() and a.beat<.57 and lines.get(a.voice,{}).has("near") and peer.voice!=a.voice and lines.get(peer.voice,{}).has("yes"):return "near"
			if peer.voice!=a.voice and (floori(a.age*.021)+a.uid)%2==0 and lines.get(a.voice,{}).has("home") and lines.get(peer.voice,{}).has("together"):return "home"
			var answer:=reply(a,peer)
			if not answer.is_empty() and float(same_phrase.get(peer.voice+answer,-1.))<=p.local_seconds:return "actor"
	if a.job in ["selfie","photo"] and a.voice=="lena":return "photo"
	if a.job=="wait" or a.role=="wait" and a.job=="watch":return "wait"
	if a.role=="leash" and a.break_time>.0:return "dog"
	if a.role=="run" and a.job=="stretch" and lines.get(a.voice,{}).has("pause"):return "pause"
	if a.role=="run" and a.job=="watch":return "hurry"
	if a.aware>.3 and a.near_since>.7:
		if p.models.rain>.39 and a.voice not in ["timur","lena"]:return "rain"
		if p.models.winter>.48:return "cold"
		if a.seat or (a.voice!="nina" and a.role in ["camera","cup"]):return "nice"
	return ""

func begin(p,dt:float,cam:Vector3,night:float,bell:bool)->void:
	traffic.noise=false
	if dt<=.0 or not allowed():return
	priority=maxf(.0,priority-dt)
	locked=maxf(.0,locked-dt)
	quiet=maxf(.0,quiet-dt)
	pet_pause=maxf(.0,pet_pause-dt)
	speaking_now=maxf(.0,speaking_now-dt)
	if show_sketch>=0 and p.local_seconds>sketch_until:show_sketch=-1
	var listener:Vector2=p.road_origin
	if bystander:
		remaining-=dt
		if remaining<=.0 or bystander.off or listener.distance_squared_to(bystander.xz)>399.:
			end_background()
		else:
			background.global_position=head(bystander)
			background.volume_db=move_toward(background.volume_db,-22.+game.sound.outside_db*.42,dt*40.)
			bystander.mouth=last_motion.advance(dt,background,mixer_clock)
			bystander.inflections=last_motion.inflection(last_motion.cursor)
	if not pending_line.is_empty() and speaking_now<=.0 and speaker:
		if not speaker.off and listener.distance_squared_to(speaker.xz)<70. and not p.road_user:
			say(speaker,pending_line,true,pending_subtitle)
	if question and locked<=.0 and speaking_now<=.0:
		var waiting:=question
		var chat:=queued_chat
		question=null
		queued_chat=false
		if not waiting.off and not p.road_user and game.outing.mode=="" and focus(p,cam,-game.walker.cam.global_basis.z)==waiting:
			respond(p,waiting,not chat,cam,chat)
	if speaker:
		if speaker.off or listener.distance_squared_to(speaker.xz)>399.:
			speech.stop()
			speaking_now=.0
		if speaking_now<=.0:release_voice()
		else:
			speech.global_position=head(speaker)
			speech.volume_db=voice_db+game.sound.outside_db*voice_shield
			speaker.mouth=voice_motion.advance(dt,speech,mixer_clock)
			speaker.inflections=voice_motion.inflection(voice_motion.cursor)
	if next_speaker:
		delay-=dt
		if delay<=.0:
			var who:=next_speaker
			var key:=followup
			next_speaker=null
			if not who.off and listener.distance_squared_to(who.xz)<70. and clear_path(cam,head(who)):
				if key.begins_with("duet_"):
					var partner:Person=other(who)
					if partner and not partner.off and partner.xz.distance_squared_to(who.xz)<6.5:
						var spoken:=say(who,key)
						if spoken>.0 and key.ends_with("2"):
							next_speaker=partner
							followup=key.trim_suffix("2")+"3"
							delay=spoken+.24+partner.beat*.27
				else:say(who,key)
	traffic.tick(self,p,dt)
	var best:=INF
	var candidate:Person
	var request:=""
	for a:Person in p.visible_people:
		var diff:=listener-a.xz
		var d:=diff.length_squared()
		if d>19.*19. or (p.road_user and not p.bicycle and traffic.elapsed>=.0):continue
		if bell and d<(.74*AUDIBLE*AUDIBLE if p.bicycle else 289.):
			a.heard=1.6
			a.aware=1.52
			if p.road_user and not a.seat:a.yielding=1.8
			a.observation=1.58
			a.look_at=listener
			a.look_pitch=.0
			if d<91. and d<best and not a.young and a.response<2. and priority<=.0:
				if not clear_path(cam,head(a)):continue
				request=caution(a,p) if p.road_speed>5.6 or not p.bicycle or a.voice=="lida" else "bell"
				best=d
				candidate=a
			continue
		if d>86.:
			a.near_since=.0
			continue
		var front:=a.facing.dot(diff)
		if d<10.8 and front>-.81 and not p.road_user:
			a.near_since+=dt
			# Walking past a conversation shouldn't pull both faces toward
			# the camera. A greeting or a bell can still interrupt them.
			if a.near_since<.36 and d>1.3 and a.beat>.2 and a.greet_left<=.0 and a.job not in ["talk","listen","call","read","photo","selfie"]:
				a.aware=.63+.51*a.energy
		else:a.near_since=.0
		if a.young or a.response>.0 or priority>.0 or speaking_now>.0 or next_speaker:continue
		var key:=""
		if p.road_user:
			if traffic.pause<=.0 and a.yielding>.1 and p.road_speed>4.7 and d<21. and quiet<1.6:key=caution(a,p)
		elif d<1.38 and front>.24 and a.pace<.5 and a.moving and a.held_for<=.0 and quiet<2.4:key="pass"
		elif (quiet<=.0 or a.role=="vendor" and quiet<=2.63) and d<46.:
			# A face met earlier may recognise you on a second pass. Keep
			# this brief, and only when you really look at one another.
			var elapsed:float=p.local_seconds-a.seen_at
			if a.greet_count>0 and elapsed>13. and elapsed<420. and a.recognised_at<a.seen_at and d<16. and front>.27 and a.near_since>.18 and not a.job in ["call","read","photo","selfie"]:
				if -game.walker.cam.global_basis.z.dot(cam.direction_to(head(a)))>.7:
					key=greeting(p,a) if not a.recommendation.is_empty() and tips.saved.get(a.recommendation,false) else "back"
					if key=="back" and a.greet_count>1:
						var familiar:="helloagain" if a.beat<.49 else "familiar"
						if lines.get(a.voice,{}).has(familiar):key=familiar
			if key.is_empty():key=overhear(p,a)
		if key=="" or key not in lines.get(a.voice,{}) or float(same_phrase.get(a.voice+key,-1.))>p.local_seconds:continue
		var rank:=d+(.0 if key in TOPICS or key in ["actor","family","pass"] or key.begins_with("sell") or key in tales.AMBIENT else 3.4)
		if rank<best and clear_path(cam,head(a)):
			candidate=a
			request=key
			best=rank
	if not candidate or request=="" or priority>.0:return
	var length:=say(candidate,request)
	if length<=.0:return
	if request in tales.AMBIENT:
		tales.prompts[request]=p.local_seconds+124.
		next_speaker=other(candidate)
		followup=request+"2"
		delay=length+.24+candidate.beat*.26
	elif request in TOPICS or request=="actor" or request.begins_with("sell"):
		var partner=other(candidate)
		if partner:
			next_speaker=partner
			match request:
				"sellfruit":followup="buyfruit"
				"sellhoney":followup="thanks"
				"sellflowers":followup="yes"
				"sellcotton":followup="buycotton"
				_:followup=TOPICS[request] if request in TOPICS else reply(candidate,partner)
			delay=length+.24+partner.beat*.31
	elif request in ["back","visit","helloagain","familiar"]:
		candidate.recognised_at=p.local_seconds
		var wave:=not candidate.needs_hand() and candidate.run<.44 and candidate.beat>.39
		candidate.react("wave" if wave else "nod",1.84,listener)
	elif request in ["pass","bell","bike","horn"]:
		candidate.react("nod",1.3,listener)
	quiet+=night*2.7

func finish(p,cam:Vector3,dt:float)->void:
	if not allowed():
		overlay.hide()
		return
	if p.level>0 and dt>.0:street.tick(p,dt,Town.v2(cam),game.sound.outside_db)
	if p.level>0 and pet_pause<=.0 and p.pets.dogs_active>0 and not p.road_user:
		for dog in p.pets.dogs.values():
			if dog.pos.distance_squared_to(Town.v2(cam))<12. and dog.model.body.visible:
				pet_play("collar",dog.model.body.global_position,false)
				break
	var w:Walker=game.walker
	overlay.visible=not w.outing.hidden
	secrets.tick(self,p,w.cam,dt)
	var can:bool=p.level>0 and w.outing.mode=="" and not w.on_tower and w.town.wheel.embarked<0
	cue_time-=dt
	if cue_time<=.0:
		moments.observe(p,w.cam,can,.113-minf(.0,cue_time))
		cue_time=.113
		var words:=""
		var more:=false
		var advice:=false
		var chat:=""
		if can:
			var dir:=-w.cam.global_basis.z
			var pet=p.pets.visible_target(cam,dir)
			if p.fetch.active:
				match p.fetch.target(p,cam,dir):
					"fetch":words="Позвать с мячом"
					"throw":words="Бросить мяч"
					"aim":
						words="Повернитесь к лужайке"
						advice=true
			for person in p.nearby_idlers:
				if not words.is_empty():break
				if person.ball and person.joint_order==0 and person.ball.can_return(p,person,cam,dir):
					words="Вернуть мяч"
					break
			if words.is_empty():
				if pet:words=secrets.cat_cue(pet,p.local_seconds) if pet.model.cat else "Позвать собаку"
				else:
					var target:=focus(p,cam,dir)
					if (not target or target.role=="feed") and p.feeding.pick(p,cam,dir,target):
						words="Покормить голубей"
						more=target!=null
					elif target:
						words="Об этюде" if target.role=="painter" else "Поздороваться"
						if target.role=="guitarist":words="Поаплодировать"
						more=true
					if tales.eligible(target):
						chat="Вопрос задан" if queued_chat and question==target else tales.cue(target,p.local_seconds)
		overlay.show_cue(words,more,advice,chat)
	var from_map:=tips.arrived(Town.v2(w.position))
	# Passing a destination at speed should not erase it from the navigator.
	var parked:bool=w.outing.mode!="car" or (absf(w.outing.drive.speed)<=1.05 and w.outing.route.state in ["","park","unavailable"])
	var title:=tips.visit(Town.v2(w.position)) if parked else ""
	if not title.is_empty():
		game.store()
		overlay.say("Метка на карте  ·  M" if from_map else "Заметки  ·  J","Вы на месте!  "+title,4.)
		priority=4.2
	overlay.update(dt,tips,w.cam,can)
	if w.outing.mode=="car":overlay.compass.hide()
