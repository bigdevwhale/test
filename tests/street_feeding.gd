extends "res://tests/residents.gd"

func in_the_square(site)->void:
	var i:int=site.index
	var feeder=p.feeding
	var actor=site.actor
	var pitch=feeder.birds.groups[site.id]
	var center:Vector2=site.center
	var aim:=Vector3(center.x,p.height(center)+.172,center.y)
	sky(13.45,3 if i in [3,7,10] else 1,1)
	var album=p.social.moments
	var pin:Dictionary=album.viewpoint(center,actor.facing,"Голуби",[],3.02)
	test(not pin.is_empty(),"place to approach "+str(i))
	if pin.is_empty():return
	snap(pin.point)
	stand(pin.point,aim+Vector3.UP*.126)
	step(6)
	test(pitch.visible and pitch.birds.size()>=4 and not actor.off,"active flock "+str(i))
	if not pitch.visible or actor.off:return
	test(actor.anim.mode=="grain" and feeder.packet.node.is_visible_in_tree(),"bag visible")
	test(album.find(p,w.cam).get("id","")=="pigeons","frame the flock")
	test(feeder.pick(p,w.cam.global_position,-w.cam.global_basis.z)==site,"can feed at picture pin")
	await show("site_"+str(i))
	var player_tosses:int=feeder.tosses
	var previous:int=feeder.served
	var reach:Vector2=actor.xz+actor.facing.rotated(.77)*2.65
	stand(reach,p.social.head(actor)-Vector3.UP*.38)
	step(5)
	test(p.social.focus(p,w.cam.global_position,-w.cam.global_basis.z)==actor,"recognise the host")
	var overlay=p.social.overlay
	test(overlay.extra and overlay.shown=="Покормить голубей","show both options")
	if visible:
		test(overlay.prompt.position.x+overlay.prompt.get_minimum_size().x+10.<overlay.key.position.x,"leave room before X")
		test(overlay.ask.position.x+overlay.ask.get_minimum_size().x+10.<overlay.cue.size.x,"fit full question")
	key(KEY_V)
	step(6)
	test(p.social.last_from==actor.uid and p.social.sounded=="seeds","asked for grain")
	test(actor.greet_left>.0 and feeder.in_hand==site and actor.anim.mode=="grain","holds bag while answering")
	if i in [0,2,7]:await show("offer_"+str(i))
	look(aim)
	step(16,.05)
	test(player_tosses+1==feeder.tosses and feeder.grain.visible_instance_count>=feeder.HANDFUL,"first throw")
	if i in [0,4]:await show("scatter_"+str(i))
	step(33,.059)
	test(feeder.served>=previous+feeder.HANDFUL,"grain landed")
	key(KEY_V)
	step(6)
	test(feeder.tosses==player_tosses+2,"feed while aiming directly at birds")
	var pecks:=0
	var returned:=0
	# Watch at least one full scoop after the second request. A feeder
	# can spend 1.94–5.17 s observing the flock between 3.1–3.6 s throws.
	for j in 149:
		step(1,.079)
		for point in pitch.bites:
			test(absf(point.y-p.visible_ground(Vector2(point.x,point.z)))<.009,"bill at ground")
			pecks+=1
		if j==18 and i in [0,4,8]:
			w.cam.fov=27.
			await show("peck_"+str(i))
			w.cam.fov=w.fov
		if actor.anim.get("sprinkle",.0)>.0:returned+=1
		if j>67 and returned>=2 and pecks>=2 and feeder.served>previous+2*feeder.HANDFUL:break
	test(pecks>0 and returned>0 and feeder.served>previous+2*feeder.HANDFUL,"both hands feed the birds")
	stand(pin.point,aim+Vector3.UP*.638)
	p.ring()
	var flying:=0
	var onset:=false
	for j in 97:
		step(1,.047)
		flying=maxi(flying,feeder.birds.flying)
		if flying>=2 and not onset and j>=10:
			onset=true
			if i in [0,3,5,8]:await show("flight_"+str(i))
	test(flying>0,"scatter on bell")
	step(76,.079)
	test(feeder.birds.flying<pitch.birds.size(),"land again")
	stand(reach,p.social.head(actor))
	key(KEY_X)
	step(3)
	test(not p.social.tips.active.is_empty() and p.social.last_from==actor.uid,"ask the host for directions")
	print("Flock ",feeder.SITES[i][0]," birds ",pitch.birds.size()," pecks ",pecks," flying ",flying," grain ",feeder.served-previous)

func overlapping_lines(site)->void:
	var social=p.social
	var host=site.actor
	var friend
	for actor in p.visible_people:
		if actor!=host and not actor.off and not actor.young and actor.xz.distance_squared_to(host.xz)<140. and social.lines.get(actor.voice,{}).has("hi"):
			friend=actor
			break
	test(friend!=null,"two adults at the same square")
	social.reset()
	social.same_phrase.erase(host.voice+"coo")
	var length:float=social.say(host,"coo")
	test(length>1.,"host comments on flock")
	step(5,.05)
	var first_clip=social.speech.stream
	var tossed:int=p.feeding.tosses
	site.voice_cooldown=.0
	p.feeding.cooldown=.0
	key(KEY_V)
	test(social.speech.stream==first_clip and social.pending_line=="seeds","do not interrupt comment")
	step(8,.05)
	key(KEY_X)
	test(social.question==host and social.sounded=="coo" and social.priority>.0,"hold question until grain")
	for i in 74:
		if social.pending_line.is_empty():break
		step(1,.05)
	test(social.sounded=="seeds" and social.speech.stream!=first_clip and p.feeding.tosses==tossed,"complete comment before handover")
	step(16,.05)
	test(p.feeding.tosses==tossed+1 and social.sounded=="seeds","one throw with the invitation")
	# Voice length and pitch both vary with the host at each square.
	var remain:float=social.speaking_now
	test(remain>.0 and remain<3.2 and social.question==host,"question held through the invitation")
	step(ceili(remain/.05)+2,.05)
	test(social.asking and not social.question and social.last_from==host.uid,"directions follow grain")
	if friend:
		social.reset()
		social.same_phrase.erase(friend.voice+"hi")
		var hi:float=social.say(friend,"hi")
		step(2,.05)
		var old_channel=social.speech
		var before:float=social.voice_motion.cursor
		social.say(host,"seeds",true)
		test(social.bystander==friend and social.speaker==host and old_channel==social.background,"another passerby keeps speaking nearby")
		step(2,.05)
		test(social.last_motion.cursor>before and social.voice_motion.cursor>0. and social.background.volume_db<social.speech.volume_db,"both lip tracks advance")
		test(friend.inflections==social.last_motion.inflection(social.last_motion.cursor),"background intonation follows the original voice")
		test(host.inflections==social.voice_motion.inflection(social.voice_motion.cursor),"foreground intonation follows the new voice")
		step(ceili((hi+.4)/.05),.05)
		test(not social.bystander and friend.mouth==social.voice_motion.NONE and friend.inflections==Vector4.ZERO,"release the passerby's pose")
	social.hush()
	test(not social.speaker and not social.bystander and social.pending_line.is_empty(),"silence both on exit")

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
	p.level=2
	screen_prefix="res://build/flock_"
	test(p.feeding.sites.size()==p.feeding.SITES.size(),"all sites have room")
	for site in p.feeding.sites:await in_the_square(site)
	var first=p.feeding.sites[0]
	var point:Vector2=first.center+Vector2(-3.2,1.58)
	for pair in [[9.,4],[23.58,1],[9.,1]]:
		sky(pair[0],1,pair[1])
		p.level=1
		snap(point)
		step(7)
		test((p.feeding.birds.active>0)==(pair[0]<20. and pair[1]==1),"weather and schedule")
	stand(first.actor.xz+first.actor.facing.rotated(.77)*2.65,p.social.head(first.actor))
	step(7)
	key(KEY_V)
	step(31,.056)
	key(KEY_X)
	step(3)
	test(p.social.question==first.actor and p.social.sounded=="seeds","wait for the rest of the line")
	step(48,.054)
	test(p.social.asking and not p.social.question and p.social.last_from==first.actor.uid,"reply after feeding")
	overlapping_lines(first)
	p.level=0
	step(2)
	test(not p.feeding.birds.active and not p.feeding.grain.visible_instance_count,"no trace with residents disabled")
	p.level=2
	step(3)
	test(p.feeding.birds.active>0,"back to busy town")
	# The last step resumes the sound sources and uploads the ground.
	g.pause(true)
	await g.get_tree().process_frame
	g.staging=false
	print("PIGEON SQUARES ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
