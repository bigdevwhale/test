extends "res://tests/residents.gd"
## Real-world entrance, interaction, posing and changes of venue and weather.
func score(m)->void:
	var strokes:=0
	var max_error:=.0
	for i in m.pieces.size():
		var track:Dictionary=m.pieces[i]
		var times:PackedFloat32Array=track.times
		test(track.duration>30. and track.end<track.duration,"tail after final chord")
		for t:float in times:
			var beat:Dictionary=m.at(i,t)
			max_error=maxf(max_error,absf(beat.attack))
			test(absf(beat.attack)<.001 and beat.play>.999 and beat.lift<.01,"pick contact on the recording")
			strokes+=1
		var prev:=.0
		for j in ceili(240*track.duration):
			var beat:Dictionary=m.at(i,j/240.)
			var move:float=beat.direction*sin(beat.attack*PI*.5)*beat.play
			test(absf(move-prev)<.234 or j==0,"continuous stroke")
			test(beat.change>=.0 and beat.change<=1. and beat.play>=.0 and beat.play<=1.,"weight limits")
			prev=move
	print("Guitar score ",strokes," strokes, max attack error ",max_error)

func performance(index:int)->void:
	var band=p.buskers
	var m=band.music
	var group:Dictionary=band.groups[index]
	var a=group.artist
	sky(14.64,1 if index%2==0 else 2,1)
	var forward:Vector2=a.facing
	var place:Vector2=a.xz+forward*3.78
	snap(place)
	step(2)
	test(band.current==index and not a.off,"street musician "+str(index))
	if band.current!=index:return
	for fan in group.audience:
		test(not fan.off and fan in p.visible_people and fan.xz.distance_to(a.xz)>2.49,"listener in front")
	test(band.shell.is_visible_in_tree() and band.guitar.actor.is_visible_in_tree(),"guitar and case")
	test(band.push(band.shell.location).distance_to(band.shell.location)>.39,"avoid case")
	test(m.artist==a.uid and m.playing and g.sound.at_performance,"music is playing")
	var target:Vector3=p.social.head(a)
	stand(place,target-Vector3.UP*.49)
	step(6)
	await show("concert_"+str(index))
	test(p.social.moments.find(p,w.cam).get("id","")=="guitar","photo from map pin")
	test(approach(a,2.38,.12),"musician available")
	key(KEY_V)
	step(7)
	test(a.greet_mode=="nod" and a.greet_left>.0 and p.social.last_from==a.uid,"artist acknowledges applause")
	test(m.applause>.0 and p.social.sounded in ["encore","thanks"] and m.blend>.74,"voice and claps")
	if index in [0,1,3]:await show("thanks_"+str(index))
	# "Encore" can last more than three seconds. Confirm X waits for
	# the artist's actual recording, including this speaker's pitch.
	var pending:float=p.social.speaking_now
	var before:int=p.social.interactions
	key(KEY_X)
	test(p.social.question==a and not p.social.queued_chat,"directions queued for this musician")
	step(ceili(pending/.077)+2,.077)
	test(p.social.interactions==before+1 and p.social.asking and p.social.speaker==a and not p.social.tips.active.is_empty(),"musician can suggest a place")
	test(m.playing and a.anim.mode=="guitar","keeps holding instrument")
	var time:float=m.offset
	g.pause(true)
	step(4,.05)
	test(m.offset==time and not m.playing and not m.voice.playing,"map pauses the performance")
	g.pause(false)
	step(4,.05)
	test(m.offset>time and m.playing and not m.voice.stream_paused,"return to performance")
	step(76,.097)
	p.social.hush()
	m.set_track(index,float(m.pieces[index%3].end)-.23)
	var old_count:int=band.applause
	var old_song:int=m.song
	step(37,.04)
	test(band.applause>old_count,"palm contacts at last chord")
	test(group.audience[0].anim.mode=="applaud","applause has an animation")
	if index in [0,1,2,4]:
		stand(a.xz+forward.rotated(-1.06)*5.48,target-Vector3.UP*.427+Vector3(forward.x,.0,forward.y)*1.47)
		step(4)
		await show("listeners_"+str(index))
	step(95,.1)
	test(m.song!=old_song and m.playing,"next piece")
	test(approach(group.audience[0],1.61,.381),"talk to spectator")
	key(KEY_V)
	step(3)
	test(p.social.last_from==group.audience[0].uid,"spectator responds")
	print("Show ",band.SITES[index][0]," ",group.audience.size()," listeners, ",band.applause-old_count," claps")
	sky(15.,1,4)
	snap(place)
	step(2)
	test(band.current==-1 and not m.playing and not band.shell.visible and not band.guitar.actor.visible,"no concert in rain")
	sky(14.,3,1)
	snap(place)
	step(2)
	test(band.current==-1,"no concert in winter")
	sky(23.37,1,1)
	snap(place)
	step(2)
	test(band.current==-1,"no concert at night")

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
	screen_prefix="res://build/music_"
	score(p.buskers.music)
	for i in p.buskers.SITES.size():
		await performance(i)
	sky(18.3)
	var album=p.social.moments
	var site:Dictionary=album.site(album.index_of("guitar"))
	snap(site.point)
	step(4)
	test(p.buskers.current>=0,"directions to a street performer")
	p.level=0
	step(2)
	test(p.buskers.current<0 and not p.buskers.music.voice.playing and not g.sound.at_performance,"turn off residents and audio")
	p.level=2
	step(2)
	test(p.buskers.current>=0 and p.buskers.music.playing,"back to busy town")
	g.staging=false
	print("PERFORMANCES ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
