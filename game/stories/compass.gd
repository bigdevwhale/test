extends Control
## The errand in one line, a glint on an undiscovered object. See ui/minimap.gd.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Program=preload("res://game/stories/program.gd")
const Ember=preload("res://game/ui/ember.gd")
var lamp:=Ember.new()
var anchor:=Vector3.ZERO
var d
var spot:=""
var target:=Vector2.INF
var beam:=Vector2.INF
var distance:=-1.
var pitch:=.0
var prompt:=""
var clock:=.0
var tag:=""
var detail:=""
var duration:=.0
var last:=""
var seen:=false
var pocket:=preload("res://game/stories/pocket.gd").new()

func setup(director)->void:
	d=director
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func project(cam:Camera3D,p:Vector3)->Vector2:
	if cam.is_position_behind(p):return Vector2.INF
	anchor=p
	var screen:=cam.unproject_position(p)
	if not Rect2(Vector2(33,50),size-Vector2(66,180)).has_point(screen):return Vector2.INF
	return screen

func update(dt:float)->void:
	var g=d.host
	var w:Walker=g.walker
	if not d.walking() or not g.hud.root.visible or g.outing.hidden:
		if seen:g.hud.hint.show()
		seen=false
		lamp.life=.0
		hide()
		return
	var p:=Town.v2(w.position)
	clock+=dt
	spot=d.within_reach()
	prompt=""
	target=Vector2.INF
	beam=Vector2.INF
	distance=-1.
	if spot!="" or seen:g.hud.hint.visible=spot.is_empty()
	seen=spot!=""
	var current:String="show" if d.journal.pier else "sill" if d.journal.sill else d.journal.active
	var guide=g.people.social.tips
	if guide.active!="" and not guide.active.begins_with("Август · "):current=""
	if spot=="show":
		prompt="Запустить кинопроектор" if not d.journal.watched else "Устроить ещё один показ"
		current="show"
		if d.dock:target=project(w.cam,d.dock.global_transform*Vector3(.0,2.3,1.91))
	elif spot=="sill":
		current="sill"
		if d.journal.knocked and not d.journal.developed:prompt="Взять снимки с подоконника"
		elif d.journal.developed:prompt="Постучать"
		else:prompt="Постучать. Два быстро, пауза, один"
		if d.house:
			if d.house.busy():prompt=""
			else:target=project(w.cam,d.house.global_transform*Vector3(.0,1.62,.2))
	elif current=="sill":
		var way:Vector2=d.House.SPOT-p
		distance=way.length()
		pitch=wrapf(atan2(way.x,-way.y)+w.yaw,-PI,PI)
		tag=d.Home.SILL
		detail=d.location("sill").hint
		if last!="sill":
			duration=6.9
			last="sill"
		duration=maxf(.0,duration-dt)
		if d.house and distance<45.:target=project(w.cam,d.house.global_transform*Vector3(.0,1.62,.2))
	elif not spot.is_empty():
		var about:Dictionary=Program.CAST[spot]
		var step:int=d.journal.at(spot)
		if step==0:prompt=about.action
		elif step in d.journal.LETTERS:prompt="Дочитать письмо"
		else:prompt=about.acts[d.journal.site(spot)]
		if step==0:target=project(w.cam,d.finds.focus(spot)+Vector3.UP*.21)
		else:target=project(w.cam,d.ground(d.location(spot).at)+Vector3.UP*.96)
		current=spot
	elif current=="show" or (current.is_empty() and d.dock and p.distance_to(d.LAND)<36.):
		var dest:Vector2=d.LAND
		if current=="show":
			var diff:=dest-p
			distance=diff.length()
			pitch=wrapf(atan2(diff.x,-diff.y)+w.yaw,-PI,PI)
			tag=d.Home.PIER
			detail="Деревянный настил на Верхнем пруду"
			if last!="pier":
				duration=6.9
				last="pier"
			duration=maxf(.0,duration-dt)
		if d.dock and p.distance_to(dest)<45.:target=project(w.cam,d.dock.global_transform*Vector3(.0,2.3,1.91))
	elif current.is_empty():
		for id:String in Program.IDS:
			var waiting:bool=d.journal.at(id)>0
			if d.journal.at(id)==d.journal.DONE:continue
			var at:Vector2=d.location(id).at
			if at.distance_squared_to(p)>17.*17.:continue
			var focus:Vector3=d.ground(at)+Vector3.UP*.8 if waiting else d.finds.focus(id)
			if focus.distance_to(w.position)>15.:continue
			target=project(w.cam,focus+Vector3.UP*.16)
			break
	else:
		var s:Dictionary=d.location(current)
		var step:int=d.journal.at(current)
		var dest:Vector3=d.ground(s.at)
		d.path.point(p,d.below_bridge(current))
		distance=d.path.distance
		pocket.update(d,current,distance,dt)
		var goal:Vector2=d.path.aim
		var diff:=goal-p
		pitch=wrapf(atan2(diff.x,-diff.y)+w.yaw,-PI,PI)
		tag=s.name
		detail=s.hint
		if step==0:
			dest=d.finds.focus(current)
			if distance<24.:target=project(w.cam,dest+Vector3.UP*.2)
		elif distance<32.:target=project(w.cam,dest+Vector3.UP*.96)
		if distance>=6. and not target.is_finite() and diff.length()<9.:
			beam=project(w.cam,d.ground(goal)+Vector3.UP*.57)
		var ident:String=current+str(step)
		if ident!=last:
			last=ident
			duration=6.9
		duration=maxf(.0,duration-dt)
	if duration>.0 and distance>850. and not seen:
		# Across districts this is a bearing. The shore and railway make
		# the actual walk longer. Time assumes the regular 2.5 m/s pace.
		var shortcut:="↑ → A" if d.pad else "I → Enter"
		detail="Пешком от %d мин   ·   Срезать путь   %s"%[floori(distance/150.),shortcut]
	if current.is_empty() or current in ["show","sill"] or seen:pocket.reset()
	lamp.update(target,w.cam.global_position.distance_to(anchor),seen,dt)
	visible=distance>=.0 or seen or lamp.shown()
	if visible:queue_redraw()

func _draw()->void:
	if distance>=.0:
		# The bearing and the distance live on the corner map. A new errand is
		# said once, in one line under the walk, and then leaves the view alone.
		if duration>.0 and prompt.is_empty() and not d.post.open:
			var show_:=smoothstep(.0,.7,duration)*smoothstep(6.9,6.4,duration)
			var pt:=26
			var gap:=16.
			while pt>17 and S.width(tag,pt,700)+gap+S.width(detail,pt,560)>size.x*.56:pt-=1
			var name_w:=S.width(tag,pt,700)
			var span:=name_w+gap+S.width(detail,pt,560)
			var at:=Vector2((size.x-span)*.5,size.y-32.)
			S.glow(self,Vector2(size.x*.5,at.y-8.),Vector2(span*.72+80.,58.),Color(Ink.DARK,.85*show_))
			S.label(self,tag,at,pt,Color(S.BRASS,show_),700,false,0,.0,.7)
			S.label(self,detail,at+Vector2(name_w+gap,.0),pt,Color(S.LIGHT,show_),560,false,0,.0,.7)
		if not d.post.open:pocket.draw(self,clock,d.post.lift,d.pad)
	if beam.is_finite():Ember.trail(self,beam,clock)
	lamp.draw(self)
	if not prompt.is_empty() and not d.post.open:
		var p:=Vector2(size.x*.5,size.y-84.)
		preload("res://game/ui/souvenir.gd").action(self,prompt,p,d.pad)
