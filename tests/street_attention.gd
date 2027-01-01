extends "res://tests/crosswalk_city.gd"
## Find two acquaintances in the seeded crowd, then give way at a real
## crossing. Neither residents nor their timers are moved by the observer.
var first_uid:=-1
var answered_uid:=-1

func eligible(a)->bool:
	if a.young or not a.moving or not a.path.double or a.role not in p.passers.ELIGIBLE:return false
	if a.priority>p.routine.attendance(a,g.sky.hour,p.models.rain,p.models.winter):return false
	return not a.voice.is_empty() and not a.lead

func candidates()->Array:
	var roster:={}
	var results:=[]
	for residents in p.grid.values():
		for a in residents:
			if eligible(a):roster.get_or_add(a.path.index,{})[a.uid]=a
	for path in roster:
		var list:Array=roster[path].values()
		for a in list:
			if a.going<.0:continue
			for b in list:
				if b.going>.0 or b.s-a.s<7.9 or b.s-a.s>96.:continue
				if not p.passers.recorded(p.social.lines,a,b) and not p.passers.recorded(p.social.lines,b,a):continue
				var chance:=fposmod(mini(a.uid,b.uid)*.23839+maxi(a.uid,b.uid)*.66719,1.)
				if chance>.427:continue
				var v:float=a.cruising if a.jog<=.0 else a.jog
				var u:float=b.cruising if b.jog<=.0 else b.jog
				var duration:float=(b.s-a.s)/(v+u)
				var at:float=a.s+v*duration
				results.append([duration,at,a,b])
	results.sort_custom(func(a,b):return a[0]<b[0])
	return results

func acquaintances()->void:
	var choices:=candidates()
	print("Potential passing encounters on one path ",choices.size())
	for choice in choices:
		var path=choice[2].path
		var point:Vector2=path.at(choice[1])
		var normal:Vector2=path.heading(choice[1]).orthogonal()
		var pos:=point+normal*3.48
		if not p.passable(pos,p.height(point)):pos=point-normal*3.48
		if not p.passable(pos,p.height(point)):continue
		snap(pos)
		look(Vector3(point.x,p.height(point)+1.15,point.y))
		var start:int=p.passers.exchanges
		var finish:=ceili((choice[0]+9.)/DT)
		for j in finish:
			step(1,DT)
			if p.passers.exchanges==start:continue
			var s=p.social
			if first_uid<0 and s.sounded=="friend" and s.speaker and s.next_speaker:
				var direct:bool=s.speaker.uid==choice[2].uid and s.next_speaker.uid==choice[3].uid
				var reverse:bool=s.speaker.uid==choice[3].uid and s.next_speaker.uid==choice[2].uid
				if not direct and not reverse:continue
				test(p.passers.recorded(s.lines,s.speaker,s.next_speaker),"Both parts recorded in the chosen order")
				first_uid=s.speaker.uid
				answered_uid=s.next_speaker.uid
				print("Encounter ",path.index," at ",pos," ",s.speaker.voice," ",first_uid," -> ",s.next_speaker.voice," ",answered_uid)
				test(s.speech.stream!=null and s.voice_motion.frames.size()>0,"Recorded greeting")
				await show("passing")
			if first_uid>=0 and s.sounded=="fine" and s.speaker:
				test(s.speaker.uid==answered_uid and s.speaker.uid!=first_uid,"Right listener answers the greeting")
				test(s.speaking_now>.0 and s.speech.stream!=null and s.voice_motion.frames.size()>0,"Recorded reply")
				await show("reply")
				return
		first_uid=-1
		answered_uid=-1
	test(false,"Find spoken exchange on a real passing route")

func courtesy(s,manual:bool)->bool:
	var recorded:=false
	for r in s.agents:
		if p.social.lines.get(r.a.voice,{}).has("yield"):recorded=true
	if not recorded:return false
	var heading:Vector2=s.axis
	var approach:Vector2=s.center-heading*(10.45 if manual else 11.4)+s.across*minf(2.07,s.width*.22)
	snap(approach,atan2(-heading.x,-heading.y))
	step(5)
	key(KEY_C)
	var car=g.outing.drive
	if not car.active:return false
	var lead:float=Contacts.forward(car.heading).dot(s.center-Town.v2(w.position))
	var bias:float=absf(Contacts.forward(car.heading).cross(s.center-Town.v2(w.position)))
	if lead<7.3 or lead>17.2 or bias>s.width*.44:
		g.outing.reset()
		return false
	if car.view_mode!=car.DRIVER:
		for i in 2:
			key(KEY_TAB)
			if car.view_mode==car.DRIVER:break
	var before:int=p.social.traffic.courtesies
	var moving:=false
	var slowed:=false
	var pressed:=false
	var stopped:=.0
	var willing:=false
	for i in 640:
		var d:float=Contacts.forward(car.heading).dot(s.center-Town.v2(w.position))
		if d<2.8:break
		for r in s.agents:
			if r.a.off or r.stage not in ["yield","cross"] or r.alarm>.0:continue
			if not p.social.lines.get(r.a.voice,{}).has("yield"):continue
			if r.stage=="yield" or r.elapsed<.43:moving=true
		# Brake early enough that the pedestrian safety limiter is never
		# needed. The other run keeps the accelerator down as a control.
		if manual and moving and d<6.26+car.speed*car.speed/15.:
			if not pressed and car.speed<1.6:break
			pressed=true
		var gas:=.56 if moving and not pressed else .0
		if manual and car.speed>3.32:gas=.0
		advance(gas,not moving or pressed)
		slowed=slowed or car.yielding
		if manual and (slowed or car.blocked):break
		if moving and absf(car.speed)<.57:
			stopped+=DT
			if stopped>3.1:break
		if p.social.traffic.courtesies>before:
			var a=p.social.speaker
			test((pressed and not slowed) if manual else slowed,"Correct brake source")
			test(a and a.role=="cross" and road.site(a.uid)==s.id and a.held_for<=.0 and absf(car.speed)<1.26,"Thank a stopped driver without stopping in the road")
			test(p.social.sounded=="yield" and p.social.speech.stream!=null,"Audible courtesy")
			print("Courtesy ",s.id," by ",a.uid," ",a.voice," at ",Town.v2(w.position)," manual ",manual)
			for j in 4:advance(.0,true)
			await show("thanks_manual" if manual else "thanks")
			willing=true
			break
	g.outing.reset()
	return willing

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
	screen_prefix="res://build/people_"
	sky(14.86)
	road=p.crosswalks
	street=w.town.streets
	await acquaintances()
	sky(10.27)
	for manual in [false,true]:
		var thanks:=false
		for id in SAMPLES:
			var s=road.spots[id]
			if s.state<0 or not setup_at(s):continue
			if await courtesy(s,manual):
				thanks=true
				break
		test(thanks,"A pedestrian thanks a careful driver" if manual else "A pedestrian thanks a driver after automatic braking")
	g.set_process(true)
	g.staging=false
	print("ATTENTION ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
