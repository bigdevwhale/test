extends Node
## Owns all transitions into and out of the four stories. No separate save file,
## pause loop or second avatar. Returning the instrument restores the exact lens.
const Program=preload("res://game/stories/program.gd")
const Home=preload("res://game/stories/home/legacy.gd")
const Jetty=preload("res://game/stories/theatre/screen.gd")
const House=preload("res://game/stories/home/window.gd")
const LAND:=Vector2(391.35,-155.03)
const S=preload("res://game/ui/summer.gd")
const Safe=preload("res://game/destination.gd")
const Reels=preload("res://game/stories/reels.gd")
const Page=preload("res://game/stories/evidence.gd")
const Trails=preload("res://game/stories/trails.gd")
const Evidence=preload("res://game/stories/artifacts/finds.gd")
const Compass=preload("res://game/stories/compass.gd")
const Hours:={"plate":[18.5,18.64,19.1],"echo":[17.52,18.04,18.76],"beacon":[20.45,20.54,20.66],"ticket":[19.18,19.38,19.55]}
const SCENES:=["stories","evidence","puzzle","screening","darkroom"]
var journal:=preload("res://game/stories/journal.gd").new()
var path:=Trails.new()
var host
var post:=preload("res://game/stories/home/letter.gd").new()
var dock:Jetty
var dock_timer:=.0
var house:House
var was_developed:=false
var outside:=false
var pad:=false
var finds:Evidence
var compass:Compass
var audio
var view
var last_flick:=-1000
var lens:={}
var stick:=Vector2.ZERO
var level:=.0

func setup(context)->void:
	host=context
	finds=Evidence.new()
	host.add_child(finds)
	finds.setup(host)
	compass=Compass.new()
	host.hud.root.add_child(compass)
	compass.setup(self)
	host.hud.root.add_child(post)
	post.setup(self)
	audio=preload("res://game/stories/effects.gd").new()
	add_child(audio)
	host.hud.closing.connect(release)
	refresh()

func pat()->void:
	if Time.get_ticks_msec()-last_flick<70:return
	last_flick=Time.get_ticks_msec()
	audio.play("paper",-4.,1.24,.434)

func chart(trail:Trails,id:String)->void:
	if id.is_empty():
		trail.select("",0)
		return
	trail.select(id,journal.site(id))
	if journal.at(id)==0:
		trail.route[-1]=finds.arrival(id).at
		trail.measure()

func below_bridge(id:String)->bool:
	var p:Vector3=host.walker.position
	return id=="ticket" and journal.site(id)==2 and p.y<76. and p.x>87. and p.z>3921.

func refresh()->void:
	for id:String in Program.IDS:finds.taken(id,journal.at(id)>0)
	chart(path,journal.active)

func location(id:String)->Dictionary:
	if id=="show":
		return {"at":LAND,"yaw":Jetty.ANGLE,"pitch":-.04,"name":Home.PIER,"hint":"Подойдите к проектору на деревянном настиле"}
	if id=="sill":
		return {"at":House.SPOT,"yaw":House.ANGLE,"pitch":.2,"name":Home.SILL,"hint":"Подойдите к деревянному окну на первом этаже"}
	return path.sites[id][journal.site(id)]

func ground(at:Vector2)->Vector3:
	return Vector3(at.x,host.world.ground(at.x,at.y)+host.town.lift(at.x,at.y),at.y)

func walking()->bool:
	var w:Walker=host.walker
	return host.hud.kind.is_empty() and w.active and w.seat.is_empty() and not w.on_tower and w.town.wheel.embarked<0 and host.outing.mode.is_empty() and not host.outing.drive.entry.active

func within_reach()->String:
	if not walking():return ""
	var w:Walker=host.walker
	var p:=Town.v2(w.position)
	if journal.unlocked() and p.distance_squared_to(LAND)<3.45*3.45:return "show"
	if journal.watched and p.distance_squared_to(House.SPOT)<2.4*2.4:return "sill"
	# A pin is optional. Walking back to a half-finished search should work
	# even after hiding its route or taking another reel to a different district.
	for id:String in Program.IDS:
		var step:=journal.at(id)
		if step==journal.DONE:continue
		if step>0:
			var at:Vector2=location(id).at
			if p.distance_squared_to(at)<=3.26*3.26 and absf(ground(at).y-w.position.y)<1.86:return id
			if journal.site(id)!=0:continue
		if w.cam.global_position.distance_squared_to(finds.focus(id))<6.87:return id
	return ""

func interact()->bool:
	var id:=within_reach()
	if id.is_empty():return false
	post.fold()
	host.people.social.tips.follow("")
	if id=="show":
		outside=true
		watch()
		return true
	if id=="sill":
		if not house or house.busy():return true
		if journal.knocked and not journal.developed:
			outside=true
			darkroom()
		elif house.knock() and journal.answer():
			unpin()
			host.store()
		return true
	journal.resume(id)
	refresh()
	host.store()
	if journal.at(id) in journal.TASKS:instrument()
	else:letter(id)
	return true

func show_modal(kind:String,control:Control,shade:float,light:=.0)->void:
	S.screen(host,kind,control,shade,light)
	view=control
	host.sound.cinema=kind

func book(id:="")->void:
	if outside and host.hud.kind=="darkroom":
		return_from_show(journal.developed and not was_developed)
		return
	var menu:=Reels.new()
	show_modal("stories",menu,1.26)
	var focus:String=journal.active if journal.active!="" else journal.selected
	if journal.pier or journal.sill:focus="show"
	menu.setup(self,id if id!="" else focus)
	pat()

func letter(id:String,browse:=false)->void:
	var page:=Page.new()
	page.carried=not browse and journal.at(id) in [1,3,5,8] and host.outing.mode==""
	show_modal("evidence",page,.0 if page.carried else 1.04,.22)
	page.setup(self,id,browse)
	if page.carried:
		host.pause(false)
		host.sound.cinema=""

func reading_outside()->bool:
	return host.hud.kind=="evidence" and view and view.carried and not view.viewing

func review(id:String)->void:
	if journal.at(id)>0:letter(id,true)

func pin_name(id:String)->String:return "Август · "+location(id).name

func show_goal(picker)->void:
	var id:="show" if journal.pier else journal.active
	if id.is_empty():return
	for reel:Dictionary in picker.map.reels:
		if reel.roll!=id:continue
		var here:=reel.duplicate()
		here.title=pin_name(id)
		picker.choose(here,true)
		return

func unpin()->void:
	var tips=host.people.social.tips
	if tips.pin and tips.active.begins_with("Август · "):tips.follow("")

func drop()->void:
	post.fold()
	unpin()
	journal.pause()
	refresh()
	host.store()

func seek_pier(jump:=false)->void:
	if not journal.screening_route():return
	post.fold()
	var where:=location("show")
	unpin()
	refresh()
	if jump:
		var q:=Safe.resolve(host.walker,LAND)
		if q.is_finite() and q.distance_to(LAND)<2.:
			host.travel({"point":q,"yaw":where.yaw,"pitch":where.pitch,"title":""})
			host.hud.root.show()
			host.outing.hidden=false
			host.outing.advice=.0
			dock_timer=.0
			pier(.0)
			host.store()
			return
	host.people.social.tips.waypoint(Home.LABEL,LAND,Vector2.INF,3.2)
	host.store()
	host.command("go")
	host.hud.root.show()
	host.outing.hidden=false

func seek_sill(jump:=false)->void:
	if not journal.window_route():return
	post.fold()
	var where:=location("sill")
	unpin()
	refresh()
	if jump:
		var q:=Safe.resolve(host.walker,where.at)
		if q.is_finite() and q.distance_to(where.at)<2.1:
			host.travel({"point":q,"yaw":where.yaw,"pitch":where.pitch,"title":""})
			host.hud.root.show()
			host.outing.hidden=false
			host.outing.advice=.0
			host.store()
			return
	host.people.social.tips.waypoint(Home.SILL_LABEL,where.at,Vector2.INF,2.3)
	host.store()
	host.command("go")
	host.hud.root.show()
	host.outing.hidden=false

func window(dt:float)->void:
	var near:bool=Town.v2(host.walker.position).distance_squared_to(House.WALL)<160.*160.
	if near and not house:
		house=House.new()
		host.add_child(house)
		house.setup()
		house.answered.connect(reply)
	if not house:return
	house.visible=near
	if near:house.tick(dt,host.sky.night,journal.knocked,journal.knocked and not journal.developed)

func reply()->void:
	if journal.developed:return
	# Spoken to the player at the glass, so it uses the neighbours' subtitle.
	var s=host.people.social
	s.hush()
	var length:=maxf(house.speak()+.9,8.)
	s.overlay.say("Из форточки    ·    Лида",Home.LIDA,length)
	s.priority=length+.2

# Chairs on the jetty are taken once the whole film has been found.
func audience(people)->void:
	var stage=view.room if host.hud.kind=="screening" and view and is_instance_valid(view.room) else dock
	if stage and stage.is_inside_tree():stage.crowd(people)

func pier(dt:float)->void:
	if not dock and not journal.unlocked():return
	dock_timer-=dt
	if dock_timer<=.0:
		dock_timer=.42
		var near:bool=journal.unlocked() and Town.v2(host.walker.position).distance_squared_to(LAND)<172.*172.
		if near and not dock and host.hud.kind!="screening":
			dock=Jetty.new()
			host.add_child(dock)
			dock.setup(host)
		elif not near and dock:
			dock.hide()
			dock.queue_free()
			dock=null
	if dock:
		dock.visible=host.hud.kind!="screening"
		if dock.visible:dock.tick(dt,.0)

func follow(id:String,jump:bool)->void:
	if id=="show":
		seek_pier(jump)
		return
	if id=="sill":
		seek_sill(jump)
		return
	if id not in Program.IDS or journal.at(id)==journal.DONE:return
	post.fold()
	unpin()
	journal.mark(id)
	refresh()
	var s:=location(id)
	var destination:=finds.arrival(id) if journal.at(id)==0 else s
	if jump:
		var at:=Safe.resolve(host.walker,destination.at)
		if at.is_finite() and at.distance_to(destination.at)<2.1:
			host.people.social.tips.follow("")
			var place:={"point":at,"yaw":destination.yaw,"pitch":destination.pitch,"title":""}
			host.travel(place)
			host.outing.advice=.0
			host.hud.place.modulate.a=.0
			host.hud.root.show()
			if journal.at(id) in journal.LETTERS:letter(id)
			elif journal.at(id) in journal.TASKS:instrument()
			host.store()
			return
	var tips=host.people.social.tips
	tips.waypoint(pin_name(id),destination.at,Vector2.INF,3.2)
	host.store()
	host.command("go")
	host.hud.root.show()
	host.outing.hidden=false

func decide(which:int)->void:
	var id:=journal.active
	if id=="" or host.hud.kind!="evidence" or view.browse:return
	var part:=journal.at(id)
	if not journal.read_page(id,which):return
	refresh()
	unpin()
	if part in [3,5]:host.people.social.tips.waypoint(pin_name(id),location(id).at,Vector2.INF,3.2)
	host.store()
	match part:
		1:
			# The letter can be read on the move. If the owner has walked away,
			# point back to the real place instead of snatching the camera.
			if Town.v2(host.walker.position).distance_to(location(id).at)<3.26 or host.walker.cam.global_position.distance_squared_to(finds.focus(id))<6.87:
				instrument()
			else:
				host.people.social.tips.waypoint(pin_name(id),location(id).at,Vector2.INF,3.2)
				host.store()
				host.command("go")
		7:letter(id)
		8:
			host.command("go")
			if which==0:post.report(id)
			elif journal.unlocked():seek_pier()
			else:post.unfold()
		_:
			host.command("go")
			# Lift the view off the object once the player has chosen to set out.
			if part==3 and host.walker.pitch<-.46:level=.57

func borrow(hour:float)->void:
	var cam:Camera3D=host.walker.cam
	var c=host.sky.climate
	lens={"matrix":cam.global_transform,"fov":cam.fov,"hour":host.sky.hour,"climate":{}}
	for key in ["season","weather","year","forecast","ground","air","months","manual","sky_code","solar_tilt","cloud_drift"]:
		lens.climate[key]=c.get(key)
	c.configure(1,2,true)
	host.sky.set_hour(hour,true)
	host.town.festive.update(c.months.w,host.sky.night)

func saved_sky(options:Dictionary)->void:
	if lens.is_empty():return
	options.hour=lens.hour
	options.forecast=lens.climate.forecast
	options.year=lens.climate.year

func instrument()->void:
	var id:=journal.active
	if journal.at(id) not in journal.TASKS:return
	var index:=journal.site(id)
	var s:=location(id)
	var unit:Control=Trails.GEARS[id].new()
	show_modal("puzzle",unit,.0)
	borrow(Hours[id][index])
	var cam:Camera3D=host.walker.cam
	cam.global_transform=Transform3D(Basis.from_euler(Vector3(s.pitch,s.yaw,.0)),ground(s.at)+1.66*Vector3.UP)
	cam.fov=65.
	# Save the answer synchronously. Keep the view while the print develops,
	# the lights respond or the tape winds down.
	unit.answer_accepted.connect(completed.bind(id,unit.get_instance_id(),false),CONNECT_ONE_SHOT)
	unit.solved.connect(completed.bind(id,unit.get_instance_id()),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	view.setup(host,index)
	if host.tour.is_empty():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func completed(id:String,instance:int,present:=true)->void:
	if not view or view.get_instance_id()!=instance or host.hud.kind!="puzzle" or journal.active!=id:return
	if journal.solved(id):host.store()
	if present and journal.at(id) in journal.LETTERS:letter(id)

func cancel()->void:
	match host.hud.kind:
		"stories":host.command("back")
		"evidence":
			if view.viewing:view.inspect(false)
			elif view.browse:book(view.id)
			else:host.command("go")
		"screening":return_from_show()
		"puzzle":host.command("go")
		"darkroom":view.back()

func release(kind:String)->void:
	if kind not in SCENES:return
	stick=Vector2.ZERO
	if view and view.has_method("finish"):view.finish()
	view=null
	if not lens.is_empty():
		var cam:Camera3D=host.walker.cam
		cam.global_transform=lens.matrix
		cam.fov=lens.fov
		var c=host.sky.climate
		for k in lens.climate:c.set(k,lens.climate[k])
		c.next_send=-1.
		host.sky.set_hour(lens.hour,true)
		host.town.festive.update(c.months.w,host.sky.night)
		lens={}
	host.sound.cinema=""

func darkroom()->void:
	if not journal.knocked or not journal.unlocked():return
	was_developed=journal.developed
	var table:=preload("res://game/stories/darkroom/table.gd").new()
	show_modal("darkroom",table,.0)
	table.setup(self)

func watch(kept:=false,redo:=false)->void:
	if not journal.unlocked():return
	if dock:dock.hide()
	var room:=preload("res://game/stories/screening.gd").new()
	show_modal("screening",room,.0)
	borrow(20.55)
	host.people.preview_schedule=true
	room.finished.connect(film_end.bind(room.get_instance_id()),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	room.setup(self,journal.decisions(),kept,redo)

func film_end(instance:int)->void:
	if not view or view.get_instance_id()!=instance or host.hud.kind!="screening":return
	journal.watched=true
	if journal.pier:
		journal.pier=false
		unpin()
	host.store()
	return_from_show(true)

func return_from_show(finished:=false)->void:
	if outside:
		outside=false
		host.command("go")
		if finished:post.deliver()
	else:book("show")

func pad_input(e:InputEvent)->void:
	if e is InputEventJoypadMotion:
		match e.axis:
			JOY_AXIS_RIGHT_X,JOY_AXIS_LEFT_X:stick.x=e.axis_value
			JOY_AXIS_RIGHT_Y,JOY_AXIS_LEFT_Y:stick.y=e.axis_value
		return
	if not e is InputEventJoypadButton:return
	var map:={JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_X:KEY_ENTER,JOY_BUTTON_Y:KEY_R,
		JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
		JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
		JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}
	if not map.has(e.button_index):return
	var key:=InputEventKey.new()
	key.physical_keycode=map[e.button_index]
	key.keycode=key.physical_keycode
	key.pressed=e.pressed
	view.handle(key)

func _input(e:InputEvent)->void:
	if not host or not host.ready_:return
	if level>.0 and ((e is InputEventMouseMotion and e.relative.length()>2.) or (e is InputEventJoypadMotion and absf(e.axis_value)>.16)):
		level=.0
	if e is InputEventKey and e.pressed:pad=false
	if e is InputEventJoypadButton and e.pressed:pad=true
	if not view:
		if host.hud.kind=="" and e is InputEventJoypadButton and e.pressed:
			if post.open:
				var k:=S.code(e)
				if k==KEY_I:k=KEY_Z
				if post.key(k,true) or k==KEY_Z:
					get_viewport().set_input_as_handled()
					return
			match e.button_index:
				JOY_BUTTON_START:host.command("pause")
				JOY_BUTTON_DPAD_LEFT:
					if not post.key(KEY_N,true):return
				JOY_BUTTON_DPAD_DOWN:
					if not compass.pocket.toggle(self):return
				JOY_BUTTON_DPAD_RIGHT:host.command("activities")
				JOY_BUTTON_DPAD_UP:
					if host.outing.mode!="":return
					host.command("stories")
				JOY_BUTTON_A:
					if not interact():return
				_:return
			get_viewport().set_input_as_handled()
		return
	if reading_outside():
		if e is InputEventMouseMotion:return
		if S.code(e) in [KEY_N,KEY_M,KEY_Q,KEY_J,KEY_K,KEY_C,KEY_B,KEY_G,KEY_O,KEY_P,KEY_F2,KEY_R,KEY_H]:
			host.command("go")
			return
	if e is InputEventKey and e.physical_keycode==KEY_F11:return
	get_viewport().set_input_as_handled()
	if S.code(e)==KEY_ESCAPE:
		cancel()
		return
	if host.hud.kind=="puzzle" and (e is InputEventJoypadButton or e is InputEventJoypadMotion):pad_input(e)
	else:view.handle(e)

func _process(dt:float)->void:
	if not host or not host.ready_:return
	if level>.0:
		if not walking():level=.0
		else:
			host.walker.pitch=lerpf(host.walker.pitch,-.084,1.-exp(-dt*7.9))
			level=maxf(.0,level-dt)
	if view:
		if host.hud.kind=="puzzle" and stick.length()>.24:
			var motion:=InputEventMouseMotion.new()
			motion.relative=stick.normalized()*pow(inverse_lerp(.24,1.,minf(stick.length(),1.)),1.6)*dt*527.
			view.handle(motion)
		view.tick(dt)
	pier(dt)
	window(dt)
	compass.update(dt)
	post.update(dt)
