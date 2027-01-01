extends "res://tests/motion_studio.gd"
## Use the live articulation track in a deterministic conversation. A normal
## headless run just verifies the controls. With a display, also save stills
## of both sides of the conversation for inspecting wrist and finger poses.
const Resident=preload("res://game/residents/person.gd")
const Speech=preload("res://game/residents/voice_motion.gd")
const Crowd=preload("res://game/people.gd")
var problems:=0
var checks:=0
var fastest:=.0
var acceleration:=.0
var twist:=.0
var spike:=""
var gap:=.0
var spoken:=Speech.new()
var previews:=false

func check(passed:bool,what:String)->void:
	checks+=1
	if passed:return
	if problems<8:push_error(what)
	problems+=1

func actor(kind:int,job:String,seed_value:float)->Resident:
	var a:=Resident.new()
	a.kind=kind
	a.dye=posmod(kind*3+9,16)
	a.identify(634+kind,job,figures,seed_value)
	return a

func draw_actor(a:Resident,dt:float,cam:Vector3)->Dictionary:
	a.consider(dt)
	var anim:=a.pose(dt,cam,Vector2.INF,.0,true)
	anim.dt=dt
	var place:=Vector3(a.xz.x,.006,a.xz.y)
	figures.draw(place,a.look+a.body_yaw,a.phase,a.kind,a.dye,a.size,a.pace,.0,0,a.seat,a.uid,anim)
	return anim

func arm_joint(hand:int,j:int,p:Vector3)->Vector3:
	var m:=figures.motion
	if m.arm_mask&(1<<hand):return Poses.posed(m,hand*3+j,p)
	return m.carried(6+8*hand+j,p)

# Some poses carry recorded syllables without the full facial animation.
# The same GPU rows are reused across frames and must reset all channels.
func untracked_face()->void:
	var m:=figures.motion
	for mask in [true,false,false]:
		figures.reset()
		var control:={"mode":"talk","mouth":Vector2(.0,.0),"speaking":1.}
		if mask:
			control.fixation=Color(-.13,.19,1.3,.04)
			control.cheeks=Color(.43,.58,.9,.03)
			control.brows=Color(.2,.3,.4,.5)
		figures.draw(Vector3.ZERO,.0,.0,1,6,1.,.0,.0,0,false,31,control)
		var jaw:=m.states.get_pixel(1,m.row)
		check(jaw.b==-256.,"Closed recorded mouth is not at rest")
		for i in 3:
			var key:String=["fixation","brows","cheeks"][i]
			var expected:Color=control.get(key,Color(.0,.0,.0,.0))
			check(m.states.get_pixel(50+i,m.row).is_equal_approx(expected),"Incorrect muscle state for "+key)
		figures.show()

func speaker_motion(kind:int,rate:int,seed_value:float)->void:
	var a:=actor(kind,"idle",seed_value)
	var m:=figures.motion
	var dt:=1./rate
	var cam:=Vector3(1.84,1.56,2.1)
	var before:Array[Vector3]=[Vector3.INF,Vector3.INF]
	var speed_before:Array[Vector3]=[Vector3.INF,Vector3.INF]
	var axis:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
	var brow:=.0
	var open:=.0
	var warm:=.0
	var turn:=.0
	var lift:=.0
	var jaw:=.0
	var low:=INF
	var high:=-INF
	var recording:=spoken.frames.size()/(2.*spoken.rate)
	for frame in ceili((recording+1.)*rate):
		var t:=frame*dt
		figures.reset()
		m.clock=t
		if frame==0:
			a.pose(.3,cam,Vector2.INF,.0,true)
			a.say_for(recording)
			a.react("talk",recording+.21,Vector2(cam.x,cam.z),recording+.72)
		a.mouth=spoken.at(t) if t<recording else Speech.NONE
		var anim:=draw_actor(a,dt,cam)
		var focus:=m.states.get_pixel(1,m.row)
		var expression:=m.states.get_pixel(48,m.row)
		var movement:=m.states.get_pixel(49,m.row)
		check(absf(expression.b)<=.231 and absf(expression.a)<=.136,"Unbounded eye lead")
		if frame==0:check(expression.b>.08 and a.eyes.x>a.gaze and a.gaze>a.body_yaw,"Gaze should lead the head and shoulders")
		if t<recording:
			check(focus.b<.0 and absf(fposmod(-focus.b,2.)-a.mouth.x)<.00004,"Articulation overwritten")
			jaw=maxf(jaw,a.mouth.x)
		brow=maxf(brow,expression.g)
		open=maxf(open,maxf(movement.b,movement.a))
		warm=maxf(warm,focus.a)
		turn=maxf(turn,absf(expression.r))
		for hand in 2:
			var start:=m.bind+3*hand
			var wrist:=m.joints[start+2]
			var elbow:=m.joints[start+1]
			var at:=arm_joint(hand,2,wrist)
			var direction:=(at-arm_joint(hand,2,wrist+Vector3.UP)).normalized()
			if m.arm_mask&(1<<hand):
				gap=maxf(gap,at.distance_to(arm_joint(hand,1,wrist)))
				gap=maxf(gap,arm_joint(hand,0,elbow).distance_to(arm_joint(hand,1,elbow)))
			if before[hand].is_finite():
				var velocity:=(at-before[hand])/dt
				var speed:=velocity.length()
				if speed>fastest:spike="kind %d side %d %.3f s"%[kind,hand,t]
				fastest=maxf(fastest,speed)
				twist=maxf(twist,axis[hand].angle_to(direction)/dt)
				if speed_before[hand].is_finite():
					acceleration=maxf(acceleration,velocity.distance_to(speed_before[hand])/dt)
				speed_before[hand]=velocity
			before[hand]=at
			axis[hand]=direction
			if t>.2 and t<recording:
				low=minf(low,at.y)
				high=maxf(high,at.y)
			lift=maxf(lift,at.z)
		check(anim.expression==a.anim.expression and a.gaze==anim.gaze,"Detached pose")
		figures.show()
	check(jaw>.42 and brow>.29 and warm>.32 and turn>.023,"Flat expression")
	check(open>.32 and lift>.15 and high-low>.14,"No hand emphasis")
	check(a.accent<.05 and a.engaged<.06 and a.warmth<.07,"Stale expression after speech")
	a.clear_attention()
	check(a.eyes==Vector2.ZERO and a.cant==.0 and a.mouth==Speech.NONE and a.reach_speed==.0,"Reset expression on travel")

func props(kind:int,job:String)->void:
	var a:=actor(kind,job,.52)
	var m:=figures.motion
	var cam:=Vector3(.32,1.7,1.53)
	var free_hand:=.0
	var before:Array[Vector3]=[Vector3.INF,Vector3.INF]
	for frame in range(-10,96):
		figures.reset()
		m.clock=frame/30.
		if frame==0:
			a.say_for(2.)
			a.react("talk",2.4,Vector2(.32,1.53),2.6)
		var voicing:=frame>=0 and frame<60
		a.mouth=spoken.at(m.clock) if voicing else Speech.NONE
		var anim:=draw_actor(a,1./30.,cam)
		var hands:=m.states.get_pixel(49,m.row)
		check(anim.mode==job and (not voicing or m.states.get_pixel(1,m.row).b<.0),"Lost held item or voice")
		check((roundi(m.states.get_pixel(0,m.row).a)&4)==0,"Moved locked shoulder frame")
		if job=="read":check(hands.b==.0 and hands.a==.0,"Reading hand moved off book")
		else:
			var held:=0 if job=="bag" and m.clearance>.0 else 1
			check(m.open_palm[held]==.0 and (m.arm_mask&(1<<held))!=0,"Prop hand used for gesture")
			if frame>90:check(m.open_palm[1-held]<.0,"Free hand did not relax")
			free_hand=maxf(free_hand,m.open_palm[1-held])
		for hand in 2:
			var wrist:=arm_joint(hand,2,m.joints[m.bind+3*hand+2])
			if before[hand].is_finite():
				check(wrist.distance_to(before[hand])<.104,"Abrupt wrist %s, %d, %d"%[job,kind,frame])
			before[hand]=wrist
		figures.show()
	if job!="read":check(free_hand>.15,"Dropped free-hand gesture")

func conversation(kind:int,job:String,umbrella_side:int=0,with_partner:=false)->void:
	# Follow the same actor through the attack, speech and release. A
	# shared clock keeps the canopy steady through the change of mode.
	var a:=actor(kind,job,.289)
	var m:=figures.motion
	a.pace=1. if job=="walk" else .0
	a.seat=job=="sit"
	a.sit=1. if a.seat else .0
	a.umbrella=1. if umbrella_side else .0
	a.umbrella_side=umbrella_side
	if with_partner:
		a.anim.joint_hold=1.
		a.anim.joint_target=Vector3(.32,.954,.115)
		a.anim.joint_forward=Vector3.BACK
	var moved:=.0
	var active:=false
	var last:Array[Vector3]=[Vector3.INF,Vector3.INF]
	for frame in range(-10,99):
		var t:=frame/30.
		figures.reset()
		m.clock=t
		a.phase=fposmod(t,1.)
		a.xz.y=t*figures.stride(kind)*a.pace
		var cam:=Vector3(.34,1.58,2.1+a.xz.y)
		if frame==0:
			a.say_for(2.)
			a.react("talk",2.2,Vector2(cam.x,cam.z),2.6)
		a.mouth=spoken.at(t) if t>=.0 and t<2. else Speech.NONE
		var anim:=draw_actor(a,1./30.,cam)
		var seated:=m.seat>=.5
		check(a.seat==seated and (not seated or m.pace==.0),"Lost seated pose")
		if umbrella_side:
			var held:=0 if umbrella_side>0 else 1
			check(m.umbrella and m.umbrella_hand==held and m.open_palm[held]==.0 and m.curl[held]>.8,"Dropped umbrella during conversation")
		if with_partner:
			check(m.paired_hand==0 and m.open_palm.x==.0 and m.curl.x>.25,"Lost companion's hand while talking")
		if anim.mode=="talk":
			active=true
			moved=maxf(moved,maxf(m.open_palm.x,m.open_palm.y))
		for hand in 2:
			var wrist:=arm_joint(hand,2,m.joints[m.bind+3*hand+2])
			if last[hand].is_finite():
				check(wrist.distance_to(last[hand])<.114,"Abrupt wrist %s, %d, %d"%[job,kind,frame])
			last[hand]=wrist
		figures.show()
	check(active and moved>.11 and a.anim.mode==job,"Conversation did not finish in "+job)
	check(maxf(m.open_palm.x,m.open_palm.y)<=.0,"Hand remained raised in "+job)

func stride_motion(kind:int)->void:
	var m:=figures.motion
	var a:=actor(kind,"walk",.63)
	var low:=INF
	var high:=-INF
	a.pace=1.
	for i in 66:
		figures.reset()
		a.phase=fposmod(i/66.,1.)
		a.xz.y=a.phase*figures.stride(kind)
		draw_actor(a,1./60.,Vector3(.0,1.66,2.1))
		check(m.arm_mask==3 and m.open_palm.x<.0 and m.open_palm.y<.0,"Stiff walking arm")
		for hand in 2:
			var j:=m.bind+3*hand
			var shoulder:=arm_joint(hand,0,m.joints[j])
			var elbow:=arm_joint(hand,1,m.joints[j+1])
			var wrist:=arm_joint(hand,2,m.joints[j+2])
			var flex:=(elbow-shoulder).angle_to(wrist-elbow)
			check(flex>.031 and flex<1.17,"Unnatural elbow at stride %d / %d / %d"%[kind,i,hand])
			check(m.curl[hand]>.15 and m.curl[hand]<.51,"Unnatural walking grip")
			gap=maxf(gap,wrist.distance_to(arm_joint(hand,1,m.joints[j+2])))
			gap=maxf(gap,elbow.distance_to(arm_joint(hand,0,m.joints[j+1])))
			low=minf(low,wrist.z)
			high=maxf(high,wrist.z)
		figures.show()
	check(high-low>.16,"Short hand swing")

func partners()->void:
	# The exchange belongs to both residents, but their glances at the
	# pavement should be independent. No city or audio scene is needed.
	var life:=Crowd.Life.new()
	var dt:=1./30.
	var elapsed:=Vector3.ZERO
	for profile in 6:
		var a:=Crowd.Resident.new()
		var b:=Crowd.Resident.new()
		a.kind=1
		b.kind=17
		a.identify(41+profile*2,"couple",figures,.178+.3198*profile)
		b.identify(42+profile*2,"couple",figures,.267+.1451*profile)
		a.mate=b
		b.lead=a
		b.partner_side=-1
		for person in [a,b]:
			person.pace=1.
			person.break_in=100.
		var town:={"local_seconds":.0,"models":figures}
		for frame in range(-21,249):
			var t:=frame*dt
			town.local_seconds=t+16.3*5.-a.uid*.564
			a.xz=Vector2(-.48,1.09*t+.025)
			b.xz=Vector2(.48,1.09*t-.025)
			for person in [a,b]:
				life.outing(person,town,dt,false,true)
				person.pose(dt,Vector3(.0,1.5,2.+a.xz.y),Vector2.INF,.0,true)
			if frame<0:continue
			check(not (a.job=="talk" and b.job=="talk"),"Both partners started a line")
			var looking:=int(absf(a.gaze+a.body_yaw)>.61)+int(absf(b.gaze+b.body_yaw)>.61)
			elapsed[looking]+=dt
		a.mate=null
		b.lead=null
	print("Partners checking the path / one facing the other / mutual attention (seconds) ",elapsed)
	check(elapsed.x>1. and elapsed.y>13. and elapsed.z>12.,"Partners moved in lockstep or ignored each other")

func listener(seated:bool)->void:
	var m:=figures.motion
	var a:=actor(9 if seated else 0,"listen",.289)
	a.seat=seated
	a.sit=1. if seated else .0
	a.listen_for(2.94,"actor","")
	var dt:=1./30.
	var responded:=false
	for frame in 112:
		figures.reset()
		m.clock=frame*dt
		var anim:=draw_actor(a,dt,Vector3(.31,1.53,2.1))
		if anim.acknowledge>.94:
			# The control has the same body, phase, nod and breathing clock.
			# Remove just the listener's shoulder response from the second draw.
			var bend:=m.states.get_pixel(21,m.row)
			var weight:=m.states.get_pixel(49,m.row)
			var plain:=anim.duplicate()
			plain.acknowledge=.0
			figures.draw(Vector3(.0,.006,.0),a.look+a.body_yaw,a.phase,a.kind,a.dye,a.size,a.pace,.0,0,a.seat,a.uid+137,plain)
			var rest:=m.states.get_pixel(21,m.row)
			var balance:=m.states.get_pixel(49,m.row)
			check(bend.r-rest.r>.012 and absf(bend.a-rest.a)>.008 and weight.g-balance.g>.002,"Listener did not move the shoulders")
			check(absf(weight.r-balance.r)<.0001 and absf(bend.b-rest.b)<.0001,"Listener moved away from the support")
			responded=true
		figures.show()
	check(responded and a.anim.acknowledge<.001,"Listener failed to acknowledge and settle")

func capture(label:String)->void:
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_jpg(out+label+".jpg",.97)==OK,"Save preview")

func palm(a:Resident)->Vector3:
	var m:=figures.motion
	var side:=0 if m.open_palm.x>m.open_palm.y else 1
	var local:=m.joints[m.bind+6]
	if side==0:local.x=-local.x
	var at:=arm_joint(side,2,local)
	var torso:=m.states.get_pixel(21,m.row)
	var pivot:=Vector3.UP*torso.b
	var rotation:=Basis(Vector3.BACK,-torso.a)*Basis(Vector3.UP,torso.g)*Basis(Vector3.RIGHT,torso.r)
	return m.m*(pivot+rotation*(at-pivot))

func preview(actor_id:int)->void:
	var a:=actor(actor_id,"idle",.289)
	var b:=actor(6 if actor_id==0 else 0,"listen",.245)
	a.xz=Vector2(-.405,0.)
	b.xz=Vector2(.405,.02)
	a.look=.28
	b.look=-.44
	var cam:=Vector3(.047,1.53,2.71)
	lens.fov=27.
	lens.look_at_from_position(cam,Vector3(.0,1.31,.0))
	for frame in range(-27,170):
		var t:=frame/30.
		if frame==0:
			a.say_for(4.2)
			a.react("talk",4.4,Vector2(cam.x,cam.z),5.2)
		if frame>=0 and frame<126:a.mouth=spoken.at(t)
		else:a.mouth=Speech.NONE
		b.observation=1.
		b.look_at=a.xz
		b.look_pitch=a.eyes_high-b.eyes_high
		figures.reset()
		figures.motion.clock=t+3.
		draw_actor(a,1./30.,cam)
		var hand:=palm(a)
		draw_actor(b,1./30.,cam)
		figures.show()
		var label:="%02d_%03d"%[actor_id,frame+9]
		if frame in [-9,9,21,32,41,57,72,98,112,123,159]:
			await capture(label)
		if frame in [41,72,112,159]:
			var view:=lens.transform
			lens.look_at_from_position(hand+Vector3(.197,.145,.49),hand)
			await capture(label+"_hand")
			lens.transform=view
	for j in 4:
		a.job="walk"
		a.pace=1.
		figures.reset()
		for i in 4:
			var passer:=actor((actor_id+i)%figures.variants,"walk",i*.139)
			passer.xz.x=(i-1.5)*.705
			passer.pace=1.
			passer.phase=fposmod(j*.241+.17*i,1.)
			draw_actor(passer,.31,cam)
		figures.show()
		lens.look_at_from_position(Vector3(.534,1.12,4.87),Vector3(.0,.99,.0))
		await capture("%02d_walk_%d"%[actor_id,j])

func test()->void:
	previews=DisplayServer.get_name()!="headless"
	setup()
	spoken.setup()
	spoken.start("anna","art4")
	if not figures.motion.enabled or spoken.frames.is_empty():
		push_error("Missing voice or movement library")
		quit(1)
		return
	untracked_face()
	for rate in [30,60]:
		for kind in [0,5,9,14,17,20,24]:
			speaker_motion(kind,rate,kind*.376)
	for job in ["cup","leash","call","read","bag"]:props(0,job)
	props(5,"bag")
	for kind in [0,9,24]:
		conversation(kind,"walk")
		conversation(kind,"sit")
	for side in [-1,1]:conversation(5,"walk",side)
	conversation(0,"walk",0,true)
	for kind in [0,5,7,9,16,24]:stride_motion(kind)
	partners()
	listener(false)
	listener(true)
	print("Maximum wrist speed %.3f m/s (%s), acceleration %.2f m/s², palm angular speed %.3f rad/s, joint gap %.4f mm"%[fastest,spike,acceleration,twist,gap*1000.])
	check(gap<.0005,"Disconnected arm")
	check(fastest<3.2 and acceleration<65. and twist<14.,"Wrist jerk while raising or lowering a hand")
	if previews:
		out="res://build/conversations/posture/"
		DirAccess.make_dir_recursive_absolute(out)
		for kind in [0,9]:await preview(kind)
	print("EXPRESSIVE MOTION ",checks," checks, ",problems," problems")
	stage.free()
	quit(1 if problems else 0)
