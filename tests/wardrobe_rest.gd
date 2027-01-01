extends "res://tests/motion_studio.gd"
## Check the free hand and the reaching hand through a complete seated
## exchange. Includes the standing and seated clips in both directions.
const Actor=preload("res://game/residents/person.gd")
const EYE:=Vector3(.32,1.52,2.7)
var failures:=0
var checks:=0
var speed:=[.0,.0,.0,.0]
var angular:=[.0,.0,.0,.0]
var max_gap:=.0
var at:=["","","",""]
var angle_at:=["","","",""]

static func make_actor(models:Figures,kind:int,dye:int,side:float)->Actor:
	var a:=Actor.new()
	a.kind=kind
	a.dye=dye
	a.xz=Vector2(side,.0)
	a.seat=true
	a.identify(31+kind,"rest",models,.44)
	return a

static func play(models:Figures,a:Actor,t:float,dt:float,answer:=true)->void:
	# Same entrance, exit, gesture envelope and 6 mm ground clearance
	# as the bench routine in residents/places.gd and the crowd renderer.
	a.consider(dt)
	var sit:=smoothstep(.0,1.70,t)*(1.-smoothstep(4.09,5.75,t)) if answer else 1.
	a.sit=move_toward(a.sit,sit,.91*dt) if answer else 1.
	a.job="sit" if a.sit<.998 else "idle"
	if t>=1.81 and t-dt<1.81:
		if answer:
			a.react("talk",1.94,Vector2(EYE.x,EYE.z),2.02)
			a.say_for(1.91,"bench","Вечером здесь тихо.")
		else:
			a.react("listen",2.34,Vector2(EYE.x,EYE.z),2.4)
			a.listen_for(2.31,"bench","Вечером здесь тихо.")
	var act:=a.pose(dt,EYE,Vector2.INF,.0,true)
	act.dt=dt
	var seated:=a.sit>.51
	var pos:=Vector3(a.xz.x,.0 if seated else .006,a.xz.y)
	models.draw(pos,a.body_yaw,.35,a.kind,a.dye,1.,.0,.0,0,seated,a.uid,act)

func check(ok:bool,msg:String)->void:
	checks+=1
	if ok:return
	if failures<8:push_error(msg)
	failures+=1

func joint(hand:int,which:int,p:Vector3)->Vector3:
	var m:=figures.motion
	if m.arm_mask&(1<<hand):return Poses.posed(m,3*hand+which,p)
	return m.carried(6+8*hand+which,p)

func rest_position(q:Vector3)->Vector3:
	var m:=figures.motion
	var t:=m.states.get_pixel(21,m.row)
	var balance:=m.states.get_pixel(49,m.row)
	var seat:=smoothstep(.04,.944,maxf(.0,m.seat))
	var contact:=smoothstep(.7,.961,seat)*smoothstep(.061,.227,q.z)
	contact*=1.-smoothstep(.625,.749,q.y)
	var upper:=1.-.94*contact
	q.y-=t.b
	q=Basis(Vector3.RIGHT,t.r*upper)*q
	q=Basis(Vector3.UP,t.g*upper)*q
	q=Basis(Vector3.BACK,-t.a*upper)*q
	q.y+=t.b+upper*balance.g
	q.x+=balance.r
	return m.m*q

func exchange(kind:int,season:int)->void:
	var m:=figures.motion
	var last:=[Vector3.ZERO,Vector3.ZERO]
	var axis:=[Vector3.ZERO,Vector3.ZERO]
	figures.cool=1. if season>0 else .0
	figures.winter=1. if season==2 else .0
	var a:=make_actor(figures,kind,4,.0)
	var gap:=.0
	for i in 349:
		var t:=i/60.
		figures.reset()
		m.clock=t+2.
		play(figures,a,t,1./60.)
		for hand in 2:
			var j:=m.bind+3*hand
			var wrist:=joint(hand,2,m.joints[j+2])
			var elbow:=joint(hand,1,m.joints[j+1])
			gap=maxf(gap,wrist.distance_to(joint(hand,1,m.joints[j+2])))
			gap=maxf(gap,elbow.distance_to(joint(hand,0,m.joints[j+1])))
			var along:=(joint(hand,2,m.joints[j+2]+Vector3.UP)-wrist).normalized()
			var point:=rest_position(wrist)
			if i:
				var active:bool=(m.arm_mask&(1<<hand))!=0
				var block:=0 if t<1.7 else 3 if t>4.09 else 1 if active else 2
				var delta:=point.distance_to(last[hand])*60.
				var turn:=absf(along.angle_to(axis[hand]))*60.
				if delta>speed[block]:
					speed[block]=delta
					at[block]="k%d s%d h%d f%d"%[kind,season,hand,i]
				if turn>angular[block]:
					angular[block]=turn
					angle_at[block]="k%d s%d h%d f%d"%[kind,season,hand,i]
			last[hand]=point
			axis[hand]=along
		figures.show()
	max_gap=maxf(max_gap,gap)
	check(gap<.00015,"Elbow or wrist separation on %d / %d by %.3f mm"%[kind,season,1000.*gap])

func test()->void:
	setup()
	check(figures.motion.enabled,"Missing seated transitions")
	for season in 3:
		for k in 24:exchange(k,season)
	print("Maximum wrist speeds ",speed," at ",at)
	print("Maximum rotations ",angular," at ",angle_at)
	print("Joint separation %.4f mm"%(max_gap*1000.))
	for i in 4:
		check(speed[i]<(.65 if i==2 else 2.2),"Wrist pop at "+at[i])
		check(angular[i]<(6. if i==2 else 12.),"Hand turn at "+angle_at[i])
	print("Seated hand transitions ",checks," checks, ",failures," failures")
	stage.free()
	quit(1 if failures>0 else 0)
