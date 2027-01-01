extends "res://tests/residents.gd"
## -- shots=stories. Scripted inputs on the real map, with no user files.
const Person=preload("res://game/residents/person.gd")
const Tales=preload("res://game/residents/tales.gd")
const Keepsakes=preload("res://game/residents/keepsakes.gd")
const Page=preload("res://game/ui/stories_page.gd")
var s
var finds

func repertoire()->void:
	# A recorded line can exist yet be unreachable if nobody with that
	# voice does the right job. Check the actual cast across the seasons.
	var seasons:=[
		{"hour":8.,"models":{"rain":.0,"winter":.74,"cool":.9}},
		{"hour":14.,"models":{"rain":.0,"winter":.0,"cool":.0}},
		{"hour":19.,"models":{"rain":.66,"winter":.0,"cool":.57}}]
	var possible:={}
	var roles:={}
	for block:Array in p.corners.values()+p.grid.values():
		for a in block:
			if a.young or a.role in ["bike","cross","skate"] or not s.tales.stories.has(a.voice):continue
			if a.role=="wait" and p.transit.owns(a):continue
			var key:String=a.voice+"/"+a.role
			if roles.has(key):continue
			roles[key]=true
			var interests:Array=Tales.INTERESTS.get(a.role,[])
			for line:String in s.tales.stories[a.voice]:
				var id:String=a.voice+"/"+line
				if possible.has(id):continue
				for visit in seasons:
					if s.tales.suitable(line,visit,a,interests)>=.0:
						possible[id]=true
						break
	var topics:=0
	for voice:String in s.tales.stories:
		for line:String in s.tales.stories[voice]:
			topics+=1
			test(possible.has(voice+"/"+line),"a resident can tell "+voice+"/"+line)
	print("Personal stories ",possible.size(),"/",topics," across ",roles.size()," roles and voices")

func cast_check()->void:
	repertoire()
	var samples:=0
	var clues:=0
	var scenes:={}
	for block:Array in p.corners.values():
		for a in block:
			if a.role=="talk" and a.other:
				for id in s.tales.responses.get(a.voice+"/"+a.other.voice,[]):scenes[id]=true
	print("Paired scenes in town ",scenes.keys())
	for id in Tales.AMBIENT:test(id in scenes,"a pair in town can perform "+id)
	for voice:String in s.tales.stories:
		var resident:=Person.new()
		resident.voice=voice
		resident.uid=100+samples
		resident.job="idle"
		var series:=Tales.new()
		series.setup(s.lines)
		var fresh:={}
		for i in 5:
			var topic:=series.choose(p,resident,finds)
			test(topic.begins_with("ch_") and not fresh.has(topic),"distinct personal topic "+voice+" "+topic)
			fresh[topic]=true
			series.remember(resident,topic,p.local_seconds,2.)
			if topic in Tales.QUESTIONS:
				test(series.choose(p,resident,finds)==topic+"2","matching answer")
				test(series.cue(resident,p.local_seconds)==Tales.QUESTIONS[topic],"personal prompt")
				series.remember(resident,topic+"2",p.local_seconds,2.)
		var resumed:=Tales.new()
		var saved:Array=JSON.parse_string(JSON.stringify(series.heard.keys()))
		saved.append_array([42,null,"bad/entry",voice+"/ch_missing",saved[0]])
		# A reused manager may still have a pending prompt and hold-offs
		# for a different group of people with the same instance IDs.
		resumed.remember(resident,"cat_clue",p.local_seconds,2.)
		resumed.prompts["duet_keys"]=100.
		resumed.previous[resident.uid]="ch_sleep"
		resumed.setup(s.lines,saved)
		test(resumed.previous.is_empty() and resumed.specials.is_empty() and resumed.prompts.is_empty(),"clear old cast state for "+voice)
		test(resumed.heard.keys()==series.heard.keys(),"retain only known stories in order")
		test(not resumed.continuing(resident,p.local_seconds),"do not restore an unfinished conversation")
		test(resumed.choose(p,resident,finds)!=series.previous[resident.uid],"avoid the last topic on a new walk")
		for line:String in s.lines[voice]:
			if not line.begins_with("ch_") and not line.begins_with("duet_") and line.get_slice("_",0) not in Keepsakes.CODES:continue
			samples+=1
			var stream:AudioStream=s.clip(voice,line)
			test(stream!=null and absf(stream.get_length()-s.lines[voice][line][1])<.08,voice+" "+line+" recording length")
			test(s.voice_motion.index.has(voice+"_"+line),"lip sync "+line)
			if line in Tales.QUESTIONS:
				clues+=1
				test(s.lines[voice].has(Tales.SPECIAL.get(line,line+"2")),voice+" "+line+" reply")
	print("Dialogue ",samples," clips, ",clues," follow-ups, ",s.tales.responses.size()," pairs of voices")
	test(s.tales.stories.size()==6 and samples>=186 and clues>=42,"all voices and follow-ups recorded")
	var copy:=Keepsakes.new()
	copy.restore({"cat":2.,"bun":"2","unknown":1,"boat":-1})
	test(copy.progress=={"cat":2},"load only valid story states")

func fishing_story()->void:
	snap(Vector2(389.21,-151.66))
	step(5)
	for a in p.visible_people.duplicate():
		if a.role!="angler" or a.voice!="lida" or a.uid not in p.anglers.active:continue
		if not approach(a,2.77,1.66):continue
		key(KEY_Z)
		test(s.speaker==a and s.sounded=="ch_fish","a fishing story in the angler's own voice")
		step(23)
		test(a.needs_hand() and a.anim.mode=="angler","keep hold of the fishing rod while speaking")
		await show("angler")
		return
	test(false,"speak with the woman fishing from the platform")

func until_quiet()->void:
	for i in 220:
		if s.locked<=.0 and s.speaking_now<=.0 and s.question==null:break
		step(1)

func simple_chat()->void:
	var neighbour=find_neighbour()
	if not neighbour:
		test(false,"neighbour for a conversation")
		return
	step(4)
	test(not s.overlay.chat.text.is_empty(),"Z prompt at talking distance")
	var before:int=s.interactions
	var destination:String=s.tips.active
	key(KEY_V)
	key(KEY_Z)
	key(KEY_Z)
	test(s.question==neighbour and s.queued_chat,"one question queued during greeting")
	for i in 140:
		step(1)
		if s.interactions>=before+2:break
	test(s.speaker==neighbour and s.sounded.begins_with("ch_"),"chat starts after greeting")
	test(s.interactions==before+2 and s.tips.active==destination,"conversation leaves directions alone")
	step(17)
	test(neighbour.mouth.x>=.0 and neighbour.greet_mode=="talk","talking face and body")
	test(neighbour.inflections==s.voice_motion.inflection(s.voice_motion.cursor),"intonation shares the recording clock")
	test(neighbour.anim.has("fixation") and neighbour.anim.fixation.b>=1.,"close dialogue has a live eyelid pose")
	await show("local")
	key(KEY_Z)
	test(s.question==neighbour,"queue an answer")
	look(w.cam.global_position+w.cam.global_basis.z)
	until_quiet()
	test(not s.question and s.interactions==before+2,"turning away cancels queued reply")

func locals(i:int):
	if i<0:return p.feeding.sites[0].actor
	for who in p.idlers:
		if who.uid==p.painters.catalog[i].uid:return who
	return null

func rumour(code:String,site:Vector2,i:int,known:=false)->void:
	snap(site)
	step(10)
	var who=locals(i)
	if not who or who.off:
		test(false,"storyteller for "+code)
		return
	test(who.xz.distance_to(Page.SPEAKERS[i+1])<.6,"map points to the right resident "+code)
	test(site.distance_to(who.xz)>1. and p.passable(site,p.height(site)),"leave standing room for "+code)
	if not approach(who,1.98) and not approach(who,2.67):
		test(false,"walk to "+code)
		return
	print("Meeting ",code," at ",who.xz," facing ",who.physical_face()," from ",Town.v2(w.position))
	step(5)
	var before:int=s.interactions
	key(KEY_Z)
	if known:
		test(s.sounded==code+"_known","remembers discovery of "+code)
		return
	test(s.sounded==code+"_clue" and s.speaker==who,"personal clue for "+code)
	test(finds.progress.get(code)==1 and finds.recent==code,"write clue")
	step(19)
	test(s.overlay.chat.text==Tales.QUESTIONS[code+"_clue"],"visible reply to "+code)
	test(s.overlay.line.get_rect().end.y<s.overlay.cue.get_rect().position.y,"transcript clears controls")
	await show(code+"_question")
	key(KEY_Z)
	test(s.question==who,"follow-up queued")
	for j in 145:
		step(1)
		if s.interactions>=before+2:break
	test(s.sounded==code+"_how" and s.speaker==who,"delayed answer "+code)
	test(s.voice_motion.frames.size()>0,"recorded answer with facial motion")
	step(15)
	await show(code+"_answer")

func cat()->void:
	snap(Page.DESTINATIONS[0])
	step(8)
	var pet=p.pets.cats.get(1)
	if not pet:
		test(false,"resident cat")
		return
	test(pet.key==-1,"stable home ID")
	for j in 12:
		var spot:Vector2=pet.pos+Vector2.from_angle(j*PI/6.)*2.35
		if not p.passable(spot,p.height(pet.pos)):continue
		stand(spot,pet.model.body.global_position+Vector3.UP*.28)
		if p.pets.visible_target(w.cam.global_position,-w.cam.global_basis.z)==pet:break
	key(KEY_V)
	test(finds.progress.get("cat")==1 and pet.greet_for>1.3,"one call is not enough")
	for j in 99:
		look(pet.model.body.global_position+Vector3.UP*.27)
		step(1)
		if pet.greet_for<1.17:break
	test(s.overlay.shown=="Позвать ещё раз","return cue for second meow")
	key(KEY_V)
	test(finds.progress.get("cat")==2 and pet.checkmate>0.,"two calls to the same cat")
	w.cam.fov=39.
	step(48)
	look(pet.model.body.global_position+Vector3.UP*.24)
	step(3)
	test(pet.model.groom>.1,"cat raises a paw")
	await show("cat")
	w.cam.fov=w.fov

func ride()->void:
	var wheel=w.town.wheel
	snap(Page.DESTINATIONS[1])
	test(Page.DESTINATIONS[1].distance_to(wheel.queue)<1.5,"pin next to wheel queue")
	step(4)
	wheel.toggle(w)
	step(5)
	test(wheel.embarked>=0 and finds.rabbit and finds.rabbit.visible,"passenger on board")
	if not finds.rabbit:return
	look(finds.rabbit.global_transform*Vector3(0,.32,0))
	step(16)
	test(finds.progress.get("bun")==1,"rider waits for the top")
	var left:float=PI-wheel.angle-wheel.embarked*wheel.STEP
	wheel.update(fposmod(left,TAU)/TAU*wheel.REVOLUTION)
	wheel.view(w)
	look(finds.rabbit.global_transform*Vector3(0,.32,.0))
	step(23)
	test(finds.progress.get("bun")==2,"see passenger at the top")
	await show("bunny")
	wheel.toggle(w)
	step(4)
	test(wheel.embarked<0 and not finds.rabbit.visible,"leave wheel cleanly")

func boats()->void:
	snap(Vector2(589.06,83.52))
	step(7)
	var fleet:Node3D=finds.flotilla
	if not fleet or fleet.get_child_count()<1:
		test(false,"paper boats in open water")
		return
	test(fleet.get_child_count()>=3,"paper flotilla")
	var centre:=Vector3.ZERO
	for ship:Node3D in fleet.get_children():
		var at:=ship.global_position
		var point:=Town.v2(at)
		centre+=at
		test(p.anglers.open_water(p,point,at.y-.029),"paper hull away from the bank")
	centre/=float(fleet.get_child_count())
	print("Paper boats ",fleet.get_child_count()," centre ",centre)
	var origin:Vector2=Page.DESTINATIONS[2]
	var h:float=p.height(origin)
	test(h>centre.y and p.passable(origin,h),"route leads to a dry bank")
	test(Town.v2(centre).distance_to(Page.SUBJECTS[2])<.6,"map points to the fleet")
	stand(origin,centre)
	test(s.clear_path(w.cam.global_position,centre+Vector3.UP*.09),"unobstructed from the shore")
	w.cam.fov=45.
	step(26)
	test(finds.progress.get("boat")==2,"watch folded sketches")
	await show("boats")
	w.cam.fov=w.fov
	var ice:float=g.sky.climate.ground.z
	g.sky.climate.ground.z=.93
	step(2)
	test(not fleet.visible,"no boats under ice")
	g.sky.climate.ground.z=ice

func journal()->void:
	key(KEY_J)
	var book=hud.sheet.get_child(-1)
	test(hud.kind=="notes" and book.stories,"open latest discovery directly")
	if not book.stories:book.toggle_stories()
	await show("journal"+str(finds.count()))
	var page=book.body.get_node("Stories")
	test(page and page.get_child_count()>=3,"three illustrated entries")
	if finds.count()==0:
		page.mark(0)
		test(hud.kind=="" and s.tips.pin and s.tips.active==finds.TITLES.cat,"set a clue waypoint")
		var spot:Vector2=Page.DESTINATIONS[0]
		test(s.tips.track==spot and s.tips.sight==Page.SUBJECTS[0],"spot leaves room for the cat")
		var pin:Dictionary=JSON.parse_string(JSON.stringify(s.tips.checkpoint()))
		s.tips.follow("")
		s.tips.restore_pin(pin)
		test(s.tips.sight.distance_to(Page.SUBJECTS[0])<.01 and s.tips.radius==Page.ARRIVAL,"saved clue sight line and arrival radius")
		s.tips.visit(spot+Vector2.RIGHT*6.)
		test(s.tips.pin,"keep the clue within the last few metres")
		test(s.tips.visit(spot)==finds.TITLES.cat and not s.tips.pin,"arrive at the right doorstep")
		s.tips.waypoint("Сад",spot)
		test(s.tips.visit(spot+Vector2.RIGHT*12.)=="Сад","normal map pins retain the landmark radius")
	else:
		book.toggle_photos()
		test(not book.stories and book.photos,"leave stories for photographs")
		book.toggle_gallery()
		test(book.gallery and not book.photos,"from photos to art")
		book.toggle_stories()
		test(book.stories and not book.gallery,"back to stories")
		book.body.get_node("Stories").mark(1)
		test(hud.kind=="" and s.tips.active==Page.RETURN_TO[1] and s.tips.track==Page.SOURCES[1] and s.tips.sight==Page.SPEAKERS[1],"revisit the painter after the discovery")
		s.tips.follow("")

func overheard(reel=null)->void:
	for a in p.idlers:
		if a.role!="talk" or not a.other or s.tales.exchange(a,a.other,p.local_seconds)=="":continue
		var b=a.other
		if a.xz.length()>1500.:continue
		var mid:Vector2=a.anchor.lerp(b.anchor,.5)
		snap(mid+Vector2(4,3))
		if a.off or b.off:continue
		a.clock=12.
		b.clock=12.
		step(38)
		if a.off or b.off or a.xz.distance_to(b.xz)>2.43:continue
		mid=a.xz.lerp(b.xz,.5)
		for side in [1.,-1.]:
			var q:Vector2=mid+a.xz.direction_to(b.xz).orthogonal()*2.68*side
			if not p.passable(q,a.y):continue
			stand(q,s.head(a).lerp(s.head(b),.5)-Vector3.UP*.21)
			if not s.clear_path(w.cam.global_position,s.head(a)) or not s.clear_path(w.cam.global_position,s.head(b)):continue
			if reel:
				if await record_pair(reel,a,b):return
				continue
			s.quiet=.0
			step(2)
			if not s.sounded.begins_with("duet_"):continue
			var first=s.speaker
			var second=s.other(first)
			var id:String=s.sounded
			test(s.next_speaker==second,"listener will reply "+id)
			test(s.partner_listening==second and second.facial.hearing(second.age),"listener receives the incoming line")
			step(12)
			test(first.job=="talk" and second.job=="listen","speaker and listener have different actions")
			test(first.aware<=.0 and second.aware<=.0 and first.observation>.0 and second.observation>.0,"a passer-by does not break their eye contact")
			test(first.look_at.distance_to(second.xz)<.1 and second.look_at.distance_to(first.xz)<.1,"conversation partners face one another")
			await show("dialogue")
			var nod:=.0
			for j in 165:
				step(1)
				nod=maxf(nod,second.anim.get("acknowledge",.0))
				if s.speaker==second:break
			test(nod>.64,"listener reacts to the end of a phrase")
			test(s.partner_listening==first and first.facial.hearing(first.age),"listener changes with the speaker")
			test(s.sounded==id+"2" and s.speaker==second,"second voice answers")
			test(first.job=="listen" and second.job=="talk","gestures follow the change of voice")
			for j in 165:
				step(1)
				if s.speaker==first:break
			test(s.sounded==id+"3" and s.speaker==first,"first voice finishes the exchange")
			test(s.partner_listening==second and not first.facial.listening,"last line reaches the other actor")
			print("Three-turn scene ",id," ",first.voice," ",second.voice)
			return
	test(false,"ambient conversation on a real street")

# LN_REEL=stories with -- shots=film_city uses the same spots and controls
# as the tests, but advances the scene and audio together in real frames.
func record_pair(reel,a,b)->bool:
	s.quiet=99.
	w.cam.fov=33.
	await reel.wait_frames(26)
	s.quiet=.0
	await reel.next()
	if not s.sounded.begins_with("duet_"):return false
	reel.begin("neighbours")
	reel.start_frame-=10
	var key_id:String=s.sounded
	var track:Vector3=s.head(a).lerp(s.head(b),.5)-Vector3.UP*.248
	var heard:={}
	for j in 470:
		heard[s.sounded]=true
		var mix_at:=.47 if s.speaker==a else (.53 if s.speaker==b else .5)
		track=track.lerp(s.head(a).lerp(s.head(b),mix_at)-Vector3.UP*.248,.053)
		look(track)
		w.cam.fov=33.-4.*smoothstep(.0,213.,float(j))
		await reel.next()
		if not s.next_speaker and s.speaking_now<=.0:break
	await reel.wait_frames(17)
	reel.end()
	test(heard.has(key_id+"2") and heard.has(key_id+"3"),"both replies recorded")
	return true

func record_chat(reel,a,tag:String)->void:
	if not a or a.off:
		test(false,"absent resident "+tag)
		return
	if not approach(a,1.58,.22) and not approach(a,1.9,.68):
		test(false,"meet "+tag)
		return
	s.quiet=99.
	w.cam.fov=43.
	var goal:Vector3=s.head(a)-Vector3.UP*.24
	look(goal)
	await reel.wait_frames(18)
	reel.begin(tag)
	await reel.wait_frames(12)
	for turn in 2:
		var times:int=s.interactions
		key(KEY_Z)
		test(s.speaker==a and s.interactions==times+1,"speak with "+tag)
		print("Recorded ",tag," ",a.voice," ",s.sounded)
		for j in 225:
			var focus:Vector3=s.head(a)-Vector3.UP*.24
			goal=goal.lerp(focus,.084)
			look(goal)
			w.cam.fov=43.-6.*smoothstep(.0,104.,float(Engine.get_process_frames()-reel.start_frame))
			await reel.next()
			if s.speaking_now<=.0 and s.locked<=.0:break
		await reel.wait_frames(11 if turn==0 else 17)
		if not s.tales.continuing(a,p.local_seconds):break
	reel.end()

func film(reel)->void:
	g=reel.g
	w=g.walker
	p=g.people
	hud=g.hud
	hud.root.show()
	s=p.social
	sky(15.27)
	await record_chat(reel,find_neighbour(),"pottery")
	await overheard(reel)
	snap(Page.SOURCES[1])
	step(10)
	await record_chat(reel,locals(0),"easel")
	w.cam.fov=w.fov
	hud.root.hide()

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	g.staging=true
	g.set_process(false)
	p.level=2
	screen_prefix="res://build/conversations/story_"
	if visible:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(screen_prefix.get_base_dir()))
	sky(15.27)
	s=p.social
	finds=s.secrets
	cast_check()
	await simple_chat()
	await overheard()
	await rumour("cat",Page.SOURCES[0],-1)
	await journal()
	await rumour("bun",Page.SOURCES[1],0)
	await rumour("boat",Page.SOURCES[2],1)
	await cat()
	await ride()
	await boats()
	await journal()
	test(finds.count()==3,"all discoveries")
	var copy:=Keepsakes.new()
	copy.restore(JSON.parse_string(JSON.stringify(finds.progress)))
	test(copy.count()==3,"round trip discoveries")
	await rumour("cat",Page.SOURCES[0],-1,true)
	await rumour("bun",Page.SOURCES[1],0,true)
	await rumour("boat",Page.SOURCES[2],1,true)
	await fishing_story()
	print("STORIES ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
