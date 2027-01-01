extends RefCounted
## Rumours live separately from directions. A route is never replaced by
## talking, and seeing something first changes the owner's next line.
const Toys=preload("res://game/residents/story_props.gd")
const CODES:=["cat","bun","boat"]
const TITLES:={"cat":"Мат в два мяу","bun":"Безбилетник","boat":"Бумажная флотилия"}
const CAT_HOME:=Vector2(4.06,39.66)
const BEACON:=Vector2(593.,66.)
var progress:={}
var recent:=""
var until:=.0
var last_call:=-100.
var watched:=.0
var watching:=""
var rabbit:Node3D
var flotilla:Node3D
var prepared:=false
var focus:=Vector3.INF

func reset()->void:
	last_call=-100.
	recent=""
	watched=.0
	watching=""
	focus=Vector3.INF
	if rabbit:rabbit.hide()
	if flotilla:flotilla.hide()

func restore(raw:Dictionary)->void:
	progress.clear()
	for k in CODES:
		var step=raw.get(k)
		if (step is float or step is int) and (step==1 or step==2):progress[k]=int(step)

func count()->int:
	return progress.values().count(2)

func line(p,a)->String:
	var code:=""
	if a.role=="feed" and p.feeding.owners.has(a.uid):
		var spot:int=p.feeding.owners[a.uid].index
		if spot==0 and a.voice=="nina":code="cat"
		if spot==7 and a.voice=="timur" and progress.get("cat")==2:return "cat_known"
	elif a.role=="painter":
		match p.painters.owners.get(a.uid,-1):
			0:code="bun"
			1:code="boat"
	elif a.role=="chess" and a.voice=="timur" and progress.get("cat")==2:return "cat_known"
	if code.is_empty():return ""
	return code+("_known" if progress.get(code)==2 else "_clue")

func note(s,code:String,stage:int,now:float)->void:
	if progress.get(code,0)>=stage:return
	progress[code]=stage
	recent=code
	until=now+15.
	s.show_sketch=-1
	s.moments.recent=-1
	s.overlay.discovery(TITLES[code] if stage==2 else "Новая байка в заметках")
	s.game.store()

func hear(s,key:String,now:float)->void:
	if not (key.ends_with("_clue") or key.ends_with("_how")):return
	var code:=key.get_slice("_",0)
	if code not in CODES:return
	note(s,code,1,now)
	recent=code
	until=now+15.

func cat_cue(pet,now:float)->String:
	if pet.key!=-1 or now-last_call>18.:return "Позвать кошку"
	return "Кот слушает…" if pet.greet_for>1.3 else "Позвать ещё раз"

func call_cat(s,pet,now:float)->String:
	if not pet.model.cat or pet.key!=-1:return ""
	if now-last_call>18.:
		last_call=now
		return "cat2"
	last_call=-100.
	pet.greet_for=4.8
	pet.checkmate=4.8
	pet.goal=pet.pos
	pet.action="answer"
	pet.timer=4.98
	note(s,"cat",2,now)
	return "cat4"

func on_wheel(wheel,t:float)->bool:
	var cabin:Node3D=wheel.cabins[wheel.embarked]
	if not rabbit:
		rabbit=Toys.bunny()
		cabin.add_child(rabbit)
	elif rabbit.get_parent()!=cabin:rabbit.reparent(cabin,false)
	rabbit.show()
	var pos:float=fposmod(wheel.angle+float(wheel.embarked)*wheel.STEP,TAU)
	var lift:=1.-smoothstep(.62,1.66,absf(pos-PI))
	var ears:=rabbit.get_node("Ear") as Node3D
	ears.rotation.z=-.83+.58*lift+.027*sin(t*2.7)
	rabbit.rotation.z=.062+.012*sin(t*1.63)
	focus=rabbit.global_transform*Vector3(.0,.326,.032)
	return lift>.41

func launch(p)->void:
	prepared=true
	flotilla=Node3D.new()
	flotilla.name="PaperFleet"
	p.player.town.add_child(flotilla)
	# The nearest open water lies along the diagonal shore northwest
	# of the light. Leave room around each hull for wind drift.
	for candidate:Vector2 in [Vector2(579.98,59.72),Vector2(581.4,58.85),Vector2(580.14,57.95),
			Vector2(578.7,61.08),Vector2(578.21,59.69),Vector2(583.21,56.78),
			Vector2(577.6,57.66),Vector2(580.1,55.8),Vector2(576.48,62.24)]:
		var h:float=p.player.town.water_at(candidate.x,candidate.y)
		if h< -50. or h>500.:continue
		var clear_water:bool=p.anglers.open_water(p,candidate,h)
		for j in 8:
			if not clear_water:break
			clear_water=p.anglers.open_water(p,candidate+Vector2.from_angle(PI*.25*j)*.72,h)
		if not clear_water:continue
		var i:=flotilla.get_child_count()
		var ship:=Toys.paper_boat(i)
		flotilla.add_child(ship)
		ship.set_meta("anchor",Vector3(candidate.x,h,candidate.y))
		if i>=4:break

func float_paper(p,cam:Camera3D,t:float)->bool:
	if not prepared:launch(p)
	flotilla.show()
	var best:=.0
	for ship:Node3D in flotilla.get_children():
		var i:=ship.get_index()
		var u:float=t*(.39+i*.021)+2.57*i
		ship.position=ship.get_meta("anchor")+Vector3(.217*cos(u),.021+.012*sin(4.3*u),.236*sin(.82*u))
		ship.rotation=Vector3(.091*sin(4.17*u),1.25-.52*i+.29*cos(.57*u),.055*cos(5.2*u))
		var delta:=ship.global_position-cam.global_position
		var dot:float=-cam.global_basis.z.dot(delta.normalized())
		if dot>best:
			best=dot
			focus=ship.global_position+Vector3.UP*.093
	return best>.96

func tick(s,p,cam:Camera3D,dt:float)->void:
	if dt<=.0:return
	var now:float=p.local_seconds
	if now>until:recent=""
	var wheel=p.player.town.wheel
	var candidate:=""
	if wheel.embarked>=0:
		if on_wheel(wheel,now):candidate="bun"
	elif rabbit and rabbit.visible:rabbit.hide()
	var near:=Town.v2(cam.global_position).distance_squared_to(BEACON)<37.*37.
	if near and p.level>0 and s.game.sky.climate.ground.z<=.36:
		if float_paper(p,cam,now) and not p.road_user:candidate="boat"
	elif flotilla and flotilla.visible:flotilla.hide()
	if candidate!=watching:
		watched=.0
		watching=candidate
	if candidate=="" or progress.get(candidate)==2:return
	var distance:=focus.distance_to(cam.global_position)
	var aim:=-cam.global_basis.z.dot(cam.global_position.direction_to(focus))
	var centered:=aim>(.938 if candidate=="bun" else .974)
	if not centered or distance>23. or p.player.outing.hidden:
		watched=.0
		return
	watched+=dt
	if watched<.53:return
	if candidate=="boat" and not s.clear_path(cam.global_position,focus):
		watched=.0
		return
	note(s,candidate,2,now)
