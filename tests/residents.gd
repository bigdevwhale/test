extends RefCounted
## Integrated QA on the real map: the stock input path, encounters, spatial
## voices, the atlas, cycling, parking, moving traffic and transitions.
var g
var w:Walker
var p
var hud:Hud
var visible:=false
var checks:=0
var problems:=0
var pictures:=0
var roles:={}
var frame_times:Array[float]=[]
var jobs:={}
var total_cats:=0
var total_dogs:=0
var ball_sites:=0
var screen_prefix:="res://build/scene_"
const SITES:=[Vector2(38,-235),Vector2(4,40),Vector2(311,294),Vector2(70,-308),Vector2(589,86),
	Vector2(84,821),Vector2(368,242),Vector2(1032,4),Vector2(-540,43),Vector2(249,-138)]

func test(condition:bool,what:String)->void:
	checks+=1
	if condition:return
	problems+=1
	printerr("RESIDENT FAILURE ",what," at ",w.position," mode ",g.outing.mode)

func key(k:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	g._unhandled_key_input(e)

func show(tag:String,n:=9)->void:
	if not visible:return
	w.flora.follow(w.cam.global_position)
	g.town.light_near(w.cam.global_position,g.sky.night)
	if hud.sheet:hud.sheet.modulate.a=1.
	for i in n:await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic:=w.get_viewport().get_texture().get_image()
	var result:=pic.save_jpg(screen_prefix+tag+".jpg",.956)
	test(result==OK,"save "+tag)
	print("Shot ",tag," ",pic.get_size()," ",result)
	pictures+=1

func snap(pos:Vector2,yaw:=-.76,pitch:=-.074)->void:
	hud.close()
	w.put(pos.x,pos.y,yaw,pitch)
	w.active=true
	w.suspended=false
	w.set_process(false)
	hud.say("")
	hud.place.modulate.a=.0
	p.reset()
	p.tick(.0,w.cam.global_position,g.sky.night)

func sky(hour:float,season:=1,weather:=1)->void:
	g.opt.season=season
	g.opt.weather=weather
	g.sky.climate.configure(season,weather,true)
	g.sky.set_hour(hour,true)
	g.figures.weather(g.sky.climate)

func step(n:int,dt:=.041)->void:
	for i in n:
		var start:=Time.get_ticks_usec()
		p.tick(dt,w.cam.global_position,g.sky.night)
		if i>=2:frame_times.append((Time.get_ticks_usec()-start)*.001)

func look(point:Vector3)->void:
	w.cam.look_at(point)
	w.yaw=w.cam.global_rotation.y
	w.pitch=w.cam.global_rotation.x

func stand(q:Vector2,point:Vector3)->void:
	w.position=Vector3(q.x,p.height(q),q.y)
	w.eye=w.position.y
	w.cam.global_position=w.position+Vector3.UP*1.66
	look(point)

func survey()->void:
	var sampled:={}
	for a:Vector2 in SITES:
		snap(a)
		step(23)
		var present:={}
		var within:=0
		for who in p.locals+p.nearby_idlers:
			if who.off or a.distance_squared_to(who.xz)>p.RANGE*p.RANGE:continue
			present[who.role]=present.get(who.role,0)+1
			roles[who.role]=roles.get(who.role,0)+1
			if who.xz.distance_squared_to(a)<900.:
				within+=1
				jobs[who.job]=true
			if who.role=="ball" and who.joint_order==0:ball_sites+=1
			if who.moving and who.young:test(who.lead!=null or who.mate!=null,"a child has an adult")
			if who.uid in sampled:continue
			sampled[who.uid]=true
			test(who.kind<p.models.variants and who.xz.is_finite(),"valid actor")
			if not who.young:test(who.voice in p.social.lines,"resident voice")
		total_cats+=p.pets.cats_active
		total_dogs+=p.pets.dogs_active
		var cats:=[]
		for cat in p.pets.cats.values():cats.append(cat.pos.round())
		print("Site ",a," under 30m ",within," cats ",cats," dogs ",p.pets.dogs_active," ",present)
	test(total_cats>0 and total_dogs>0,"pet populations")
	for job:String in ["leash","family","stroller","couple","child","bike","run","talk","play","photo"]:
		test(job in roles,"role "+job)
	print("Jobs ",jobs.keys()," unique residents ",sampled.size()," ball sites ",ball_sites)
	var sum:=0.
	for value in frame_times:sum+=value
	frame_times.sort()
	print("People logic ms, mean %.3f, p95 %.3f, p99 %.3f"%[sum/frame_times.size(),frame_times[floori(.95*frame_times.size())],frame_times[floori(.99*frame_times.size())]])

func approach(person,distance:=2.46,side:=.13)->bool:
	var eye:Vector3=p.social.head(person)
	var dir:Vector2=person.physical_face()
	for angle in [side,-side,.6,-.6,1.3,-1.3]:
		var here:Vector2=person.xz+dir.rotated(angle)*distance
		if not p.passable(here,person.y):continue
		if not p.social.clear_path(Vector3(here.x,p.height(here)+1.66,here.y),eye):continue
		stand(here,eye-Vector3.UP*.285)
		p.tick(.012,w.cam.global_position,g.sky.night)
		if p.social.focus(p,w.cam.global_position,-w.cam.global_basis.z)==person:return true
	return false

func find_neighbour():
	for a in [SITES[2],SITES[0],SITES[5],SITES[4]]:
		snap(a)
		step(4)
		for person in p.visible_people.duplicate():
			if person.young or person.needs_hand() or person.moving or person.seat:continue
			if approach(person):return person
		for person in p.visible_people.duplicate():
			if person.young or person.role!="walk":continue
			if approach(person):return person
	return null

func talk()->void:
	var s=p.social
	var who=find_neighbour()
	test(who!=null,"person in sight")
	if not who:return
	print("Conversation ",who.uid," ",who.voice," ",who.role," ",who.xz)
	step(5)
	var before:int=s.interactions
	key(KEY_V)
	test(s.speaker==who and s.speech.stream!=null and s.speech.bus==&"World","spatial greeting")
	test(who.greet_count==1 and who.greet_left>.0 and s.speech.global_position.distance_to(s.head(who))<.2,"addressed once")
	key(KEY_V)
	test(s.interactions==before+1,"input debounce")
	step(11)
	test(who.mouth.x>=.0 and who.anim.mouth==who.mouth and s.voice_motion.cursor>.38,"pose follows the recording")
	test(s.moments.find(p,w.cam).get("id","")=="wave","a friendly greeting in the photo album")
	await show("hello")
	step(44)
	look(s.head(who))
	key(KEY_V)
	test(s.sounded=="back" and who.greet_count==2,"return greeting")
	step(57)
	look(s.head(who))
	key(KEY_X)
	var target:String=s.tips.active
	test(target!="" and s.tips.saved.has(target) and s.tips.track.is_finite(),"new suggestion")
	if target=="":return
	test(s.overlay.caption.text==s.tips.SUGGESTIONS[target][0],"local subtitle")
	step(12)
	await show("direction")
	key(KEY_J)
	test(hud.kind=="notes" and w.suspended and not s.speech.playing and who.mouth.x<.0,"notebook pauses voices and facial motion")
	await show("notes")
	key(KEY_J)
	key(KEY_M)
	test(hud.kind=="map" and hud.picker.data.title==target,"atlas selection")
	await show("atlas")
	key(KEY_M)
	test(hud.kind=="" and w.active,"map return")
	var progress:Dictionary=s.tips.saved.duplicate()
	var copy_tips=load("res://game/residents/tips.gd").new()
	copy_tips.setup(g.world,progress)
	test(copy_tips.saved==progress,"persisted tips")
	var q:Vector2=s.tips.track
	snap(q)
	step(1)
	test(s.tips.active=="" and s.tips.saved[target] and s.tips.discovered()>=1,"arrive")
	print("Tip ",target," ",q," total ",s.tips.points.size())
	test(s.tips.points.size()==s.tips.SUGGESTIONS.size(),"all tips mapped")
	if not visible:return
	for i in 12:s.tips.suggest(q,who)
	key(KEY_J)
	await show("notebook")
	key(KEY_J)
	s.tips.follow("")

func exchange()->void:
	var who=find_neighbour()
	if not who:
		test(false,"neighbour for two-part conversation")
		return
	var s=p.social
	var before:int=s.interactions
	key(KEY_V)
	key(KEY_X)
	test(s.question==who and s.interactions==before+1,"question follows greeting")
	var opening:String=s.sounded
	var duration:float=s.locked
	test(duration>.0 and duration<9.,"bounded greeting duration")
	# A resident recognising a returning visitor can take longer than a
	# simple hello. Allow exactly that recording and one scheduling frame.
	for i in ceili(duration/.041)+2:
		step(1)
		if not s.question:break
	print("Follow-up to ",opening," after ",duration,"s, result ",s.sounded)
	var target:String=s.tips.active
	test(target!="" and s.interactions==before+2 and s.speaker==who,"spoken answer after greeting")
	if target=="":return
	test(s.sounded in ["ask","offer"] or s.sounded.begins_with("tip"),"directions do not sound like a greeting")
	var q:Vector2=s.tips.track
	var visited:Dictionary=s.tips.saved.duplicate()
	var copy=load("res://game/residents/tips.gd").new()
	copy.setup(g.world,visited)
	copy.follow(target)
	test(copy.active==target and copy.track==q,"resume route")
	copy.follow("no such place")
	test(copy.track==Vector2.INF and copy.active.is_empty(),"old selection safe")
	var other:String=copy.suggest(q,who)
	test(copy.visit(q)==target and copy.active==other and copy.saved[target],"passing a place off route")
	p.level=0
	step(2)
	test(s.overlay.compass.visible and not s.overlay.line.visible and s.overlay.shown.is_empty(),"navigate quietly")
	test(not p.address(KEY_X) and not p.address(KEY_V),"no hidden neighbours")
	snap(q)
	step(2)
	test(not s.overlay.compass.visible and s.tips.saved[target],"arrive with crowd off")
	p.level=2
	snap(SITES[1])
	test(who.greet_left==.0 and who.held_for==.0 and who.speak_for==.0,"no stale interaction")
	print("Exchange ",who.voice," ",target)
	# Reproduce the final fraction of a short greeting. The recording
	# has ended but a quick follow-up is still inside the input lock.
	who=find_neighbour()
	if not who:return
	before=s.interactions
	key(KEY_V)
	s.speaking_now=.0
	s.release_voice()
	s.locked=.07
	key(KEY_X)
	test(s.question==who,"question accepted just after a short voice")
	step(3)
	test(s.interactions==before+2 and s.speaker==who,"late follow-up not lost")
	s.tips.follow("")

func animals()->void:
	for label in ["cat","dog"]:
		var success:=false
		for loc in SITES:
			snap(loc)
			step(5)
			var pets:Dictionary=p.pets.cats if label=="cat" else p.pets.dogs
			for pet in pets.values().duplicate():
				var aim:Vector3=pet.model.body.global_position+Vector3.UP*pet.model.scale*.76
				for ang in 8:
					var v:Vector2=pet.pos+Vector2.from_angle(ang*.785398)*(3.48 if label=="dog" else 2.4)
					if not p.passable(v,p.height(pet.pos)):continue
					stand(v,aim)
					if p.pets.target(w.cam.global_position,-w.cam.global_basis.z)!=label:continue
					key(KEY_V)
					success=p.pets.last_pet==label and p.social.pet_sound.stream!=null
					if success:
						step(8)
						look(pet.model.body.global_position+Vector3.UP*pet.model.scale*.80)
						step(1)
						await show(label)
						break
				if success:break
			if success:break
		test(success,"call "+label)

func football()->void:
	var player=null
	for site in [Vector2(12.,56.),Vector2(56.,-299.),Vector2(-17.5,867.1),Vector2(256.,254.),Vector2(631.,132.)]:
		snap(site)
		step(4)
		for a in p.nearby_idlers:
			if a.ball and a.ball.ready and not a.young and site.distance_to(a.xz)<29.:
				player=a
				break
		if player:break
	test(player!=null,"live kickabout")
	if not player:return
	var ball=player.ball
	var centre:Vector2=player.xz.lerp(player.other.xz,.5)
	var side:Vector2=player.xz.direction_to(player.other.xz).orthogonal()
	stand(centre+side*4.85,Vector3(centre.x,player.y+.76,centre.y))
	step(27)
	await show("kickabout")
	var returned:int=ball.returns
	for i in 168:
		step(1)
		var at:Vector2=Town.v2(ball.position)
		if at.distance_to(centre)>1.16:continue
		stand(at+side*.77,ball.position)
		step(1)
		if not ball.can_return(p,player,w.cam.global_position,-w.cam.global_basis.z):continue
		p.social.locked=.0
		key(KEY_V)
		break
	test(ball.returns>returned and ball.passes>=2,"return a pass with V")
	print("Football ",centre," passes ",ball.passes," returns ",ball.returns)

func anglers()->void:
	var visitor=null
	for pos:Vector2 in [Vector2(389.21,-151.66),Vector2(-749.,243.),Vector2(677.,-42.)]:
		snap(pos)
		step(4)
		for a in p.visible_people.duplicate():
			if a.role=="angler" and a.uid in p.anglers.active:
				visitor=a
				break
		if visitor:break
	test(visitor!=null,"angler near real shore")
	if not visitor:return
	var trip=p.anglers.trips[visitor.uid]
	var stages:={}
	for j in 470:
		step(1,.092)
		var stage:String=p.anglers.activity(visitor)
		stages[stage]=true
		if stages.size()==7:break
	test(stages.size()==7 and trip.water.is_finite(),"complete cast and release")
	test(visitor.needs_hand(),"keeps hold of rod")
	print("Fishing ",visitor.uid," ",visitor.xz," ",stages.keys())
	if approach(visitor,2.77,1.66):
		step(2)
		key(KEY_V)
		test(visitor.greet_mode=="nod" and visitor.held_for>.0,"greet angler")
	else:test(false,"meet angler")
	snap(SITES[5])
	test(not p.anglers.active.has(visitor.uid),"remove distant fishing gear")

func bell()->void:
	for loc in SITES:
		snap(loc)
		step(3)
		var near=[]
		for a in p.visible_people:
			if a.xz.distance_to(loc)<8.:near.append(a)
		if near.is_empty():continue
		key(KEY_B)
		if g.outing.mode!="bike":continue
		key(KEY_V)
		test(p.bell,"bell event")
		step(1)
		var reacted:=false
		for a in near:
			if a.heard>.0:reacted=true
		test(reacted and not p.bell,"yield to bicycle")
		key(KEY_B)
		return
	test(false,"neighbour for bell test")

func returning_walkers()->void:
	# A jogger accelerates in either direction on an open stretch.
	for heading:float in [-1.,1.]:
		var a=p.Resident.new()
		a.moving=true
		a.going=heading
		a.s=16.
		a.limit=34.
		a.speed=1.1
		a.jog=3.1
		a.cruising=1.1
		a.pace=1.
		a.role="run"
		a.break_in=900.
		for i in 20:p.routine.outing(a,p,.1,false,true)
		test(a.speed>2.65 and a.run>.98,"jog on the way back")
		a.s=1. if heading<.0 else 33.
		for i in 22:p.routine.outing(a,p,.1,false,true)
		test(a.speed<1.46 and a.run<.1,"slow before turning")

func car()->void:
	returning_walkers()
	var drive=g.outing.drive
	var parked:=0
	for site in SITES:
		snap(site)
		step(2)
		key(KEY_C)
		if g.outing.mode!="car":
			print("No road near ",site)
			continue
		parked+=1
		test(drive.active and drive.body.visible and g.outing.gauge.counter.visible,"board")
		if roundi(site.distance_to(Town.v2(w.position)))>64:
			test(g.outing.walk_origin==site,"remember distant start")
			var angle:Vector2=g.outing.walk_heading
			key(KEY_BACKSPACE)
			test(not drive.active and not drive.parked and w.active,"undo distant boarding")
			test(Town.v2(w.position).distance_to(site)<.01 and Vector2(w.yaw,w.pitch).is_equal_approx(angle),"restore walk and direction")
			step(2)
			key(KEY_C)
			test(drive.active,"board after undo")
		print("Parking ",site," -> ",Town.v2(w.position)," offset ",roundi(site.distance_to(Town.v2(w.position))))
		key(KEY_C)
		test(not drive.active and g.outing.mode=="" and drive.parked and drive.body.visible,"park")
		test(w.town.push(w.flora_push(Town.v2(w.position)),w.position.y).distance_to(Town.v2(w.position))<.01,"safe pavement")
		var before:Vector2=drive.parked_at
		g.outing.update(.062)
		test(g.outing.near_car,"parked car prompt")
		key(KEY_C)
		test(drive.active and not drive.parked and Town.v2(w.position).distance_to(before)<.12,"return to car")
		key(KEY_C)
	test(parked>=6,"find a car across town")
	snap(Vector2(292.,299.))
	step(5)
	key(KEY_C)
	test(drive.active,"car at start")
	if not drive.active:return
	step(2)
	await show("sedan")
	key(KEY_V)
	test(g.outing.fx.horn_gap>.0 and p.bell,"horn reaches street")
	step(1)
	for i in 3:
		key(KEY_TAB)
		test(drive.view_mode==(i+1)%3 and w.cam.global_position.is_finite(),"camera "+str(i))
		await show(["driver","overlook","follow"][i])
	var stopped:=false
	var top:=.0
	for i in 93:
		w.auto=Vector2(.0,-1.)
		g.outing.movement(.04)
		g.outing.drive.guard_traffic(w,.04)
		g.town.streets.move(.04,Town.v2(w.position),false)
		step(1,.04)
		g.outing.update(.04)
		top=maxf(top,drive.speed)
		if drive.speed>1.55 and not stopped:
			key(KEY_BACKSPACE)
			test(drive.active and not g.outing.walk_origin.is_finite(),"no teleport in motion")
			key(KEY_C)
			test(drive.active and g.outing.mode=="car","no moving exit")
			stopped=true
	test(top>1.55 and drive.travelled>1.3,"travel")
	print("Auto peak ",top," m/s trip ",drive.travelled," m, ",drive.rpm," rpm")
	w.auto=Vector2.ZERO
	await show("moving")
	key(KEY_M)
	test(w.suspended and drive.active,"map suspends drive")
	key(KEY_M)
	test(w.active and drive.active,"resume drive")
	for j in 87:drive.advance(w,.04,Vector2.ZERO,true,.0)
	test(absf(drive.speed)<.08,"brake")
	key(KEY_C)
	test(g.outing.mode=="" and not drive.active and absf(w.cam.near-.06)<.001,"back on foot")
	if drive.parked:
		g.outing.update(.15)
		look(Vector3(drive.parked_at.x,drive.parked_y+.86,drive.parked_at.y))
		await show("parked")
	snap(Vector2(296.,303.))
	test(not drive.parked,"parked car cleared after a jump")
	key(KEY_C)
	g.travel({"point":SITES[0],"yaw":-.7,"pitch":.0,"title":"Парк"})
	test(g.outing.mode=="" and not drive.body.visible and not drive.active,"travel cancels car")
	if not visible:return
	sky(22.5)
	key(KEY_C)
	await show("night",17)
	key(KEY_C)
	sky(15.6)

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	p.level=2
	sky(16.7)
	snap(Vector2(291.96,299.04))
	var approaching:=0
	for a in p.visible_people:
		if not a.moving or not w.cam.is_position_in_frustum(p.social.head(a)):continue
		if a.xz.distance_to(Town.v2(w.position))<17.:approaching+=1
	test(approaching>=2,"company on the opening promenade")
	print("Nearby walkers in opening view ",approaching)
	test(p.models.variants>=28 and p.models.motion.enabled,"animated population")
	for pack in p.social.lines:
		for id in p.social.lines[pack]:
			var clip:AudioStream=p.social.clip(pack,id)
			var duration:float=p.social.lines[pack][id][1]
			test(clip!=null and absf(clip.get_length()-duration)<.13,"clip "+pack+" "+id)
	await show("entrance",20)
	key(KEY_Q)
	await show("activity")
	key(KEY_Q)
	key(KEY_J)
	await show("empty_notes")
	key(KEY_J)
	survey()
	await talk()
	exchange()
	await animals()
	anglers()
	await football()
	bell()
	await car()
	p.level=0
	step(2)
	test(not p.models.root.visible and p.visible_people.is_empty() and not p.social.speech.playing,"crowd setting off")
	p.level=1
	snap(SITES[0])
	test(p.models.root.visible,"crowd setting restored")
	print("RESIDENTS ",checks," checks, ",problems," problems, ",pictures," frames")
	return 0 if problems==0 else 1
