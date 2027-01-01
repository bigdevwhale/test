extends Node3D
## Mutually exclusive physical activities. Books, the map and settings are
## overlays. Maps always end an activity only when a new place is chosen.
const Drive=preload("res://game/leisure/drive.gd")
const Ride=preload("res://game/leisure/ride.gd")
const Rest=preload("res://game/leisure/rest.gd")
const Angling=preload("res://game/leisure/angling.gd")
const Gauge=preload("res://game/ui/activity_hud.gd")
var fx:=preload("res://game/leisure/ambience.gd").new()
var ride:=Ride.new()
var drive:=Drive.new()
var bus:=preload("res://game/leisure/bus_ride.gd").new()
var route:=preload("res://game/leisure/car_route.gd").new()
var guide:=preload("res://game/ui/car_guidance.gd").new()
var rest:=Rest.new()
var rod:=Angling.new()
var gauge:=Gauge.new()
var minimap:=preload("res://game/ui/minimap.gd").new()
var vehicle_card:=preload("res://game/ui/vehicle_card.gd").new()
var host
var w:Walker
var mode:=""
var last_touch:=.0
var show_keys:=.0
var rental:=false
var near_car:=false
var advice:=.0
var walking_keys:Control
var walking_pad:=false
var elapsed:=.0
var was_blocked:=false
var hidden:=false
var offered:=false
var walk_origin:=Vector2.INF
var walk_heading:=Vector2.ZERO

func setup(context)->void:
	host=context
	w=host.walker
	name="Activities"
	w.outing=self
	add_child(fx)
	rod.water_sound.connect(fx.water)
	if host.get("world") and host.world.get("city"):
		host.hud.root.add_child(minimap)
		minimap.setup(host)
	host.hud.root.add_child(gauge)
	gauge.add_child(guide)
	gauge.add_child(vehicle_card)
	# Mesh the rider while the loading screen is up, not on the first ride.
	ride.make(self)
	drive.make(self,w)
	drive.feedback=preload("res://game/leisure/car_feedback.gd").new()
	add_child(drive.feedback)
	drive.feedback.setup(w,drive.body)
	route.setup(w)
	drive.road.network=route._net
	if "motorists" in host and host.motorists:drive.road.bystanders=host.motorists.departures

func travel_hint()->void:
	if offered:return
	offered=true
	advice=3.6

func walking_shortcuts(dt:float)->void:
	# Only the introductory controls yield. The group may have been replaced
	# by a bicycle, bus or fishing action since the previous frame.
	if not is_instance_valid(walking_keys) or walking_keys!=gauge.group:walking_keys=null
	if not walking_keys and advice<=.0:return
	advice=maxf(.0,advice-dt)
	if advice>.0:return
	var film=host.get("cinema")
	var neighbours=host.people.social.overlay
	var other:bool=hidden or gauge.chip!=null or not host.hud.hint.text.is_empty()
	other=other or neighbours.cue.is_visible_in_tree() or neighbours.line.is_visible_in_tree()
	if film:
		other=other or film.post.visible or film.post.open or film.post.delay>.0 or film.compass.visible
	if other:
		if not walking_keys or gauge.group_in>3.:advice=.56
		if walking_keys:
			gauge.shortcuts([])
			walking_keys=null
		return
	var pad:=preload("res://game/ui/souvenir.gd").pad
	if walking_keys and pad==walking_pad:return
	walking_pad=pad
	var rows:=[["→","Занятия"],["↑","Киноплёнки"],["Start","Пауза"]] if pad else [["Q","Занятия"],["I","Киноплёнки"],["M","Карта"]]
	if walking_keys:
		gauge.group.shortcuts(rows)
		gauge.group.queue_redraw()
		gauge.place()
	else:
		gauge.shortcuts(rows,4.)
		walking_keys=gauge.group

func update(dt:float)->void:
	# Player input & animation are advanced by Walker in the same frame.
	fx.ride(dt,ride,mode=="bike" and w.active,host.sound.moisture,host.sound.snow)
	fx.drive(dt,drive,mode=="car" and w.active,host.sound.moisture,host.sound.snow)
	if not w or not w.active:
		gauge.hide()
		return
	gauge.visible=not hidden
	gauge.modulate.a=.0 if drive.entry.active else move_toward(gauge.modulate.a,1.,dt*6.2)
	if not drive.entry.active:gauge.advance(dt)
	if mode=="car":navigate(dt)
	if mode=="bus":gauge.show_bus(bus,w.town.streets.network.stops)
	if drive.parked:drive.park_tick(w,dt,host.sky.night)
	if mode!="" or drive.entry.active:
		vehicle_card.stop()
		return
	if not rental:walking_shortcuts(dt)
	if drive.garage.requested:
		var waiting:=drive.garage.request_step(w,dt)
		if not waiting.is_empty():
			drive.garage.release_request()
			choose("car",waiting)
			return
	var candidate:={}
	var close:=false
	if w.seat.is_empty() and not w.on_tower and w.town.wheel.embarked<0:
		candidate=drive.garage.pending(w) if drive.garage.requested else drive.garage.find(w,drive)
		close=w.position.distance_to(Vector3(313.24,w.position.y,-204.87))<2.64
	near_car=not candidate.is_empty()
	var reading:bool=host.get("cinema") and host.cinema.post.open
	if reading:vehicle_card.stop()
	else:vehicle_card.update(w,candidate,dt)
	var pad:=preload("res://game/ui/souvenir.gd").pad
	if close!=rental or (close and walking_pad!=pad):
		rental=close
		walking_pad=pad
		var key_:="A" if pad else "E"
		gauge.shortcuts([[key_,"Взять велосипед"]] if close else [])
	if rental and gauge.group:gauge.group.visible=not reading and not gauge.chip

func navigate(dt:float)->void:
	var tips=host.people.social.tips
	route.tick(dt,w,drive,tips.active,tips.track)
	guide.display(route,tips.active)

func reset()->void:
	if not w:return
	vehicle_card.stop()
	drive.garage.release_request()
	if drive.entry.active:drive.entry.cancel(w,drive)
	if mode=="bus":bus.reset(w)
	if mode=="bike":ride.stop(w)
	if mode=="car":
		drive.force_exit(w)
		route.clear()
		guide.hide()
		fx.engine_off()
		host.people.social.overlay.show()
	if mode=="rest":rest.clean()
	if mode=="fish":rod.stop(w)
	var rental_bike:=w.town.get_node_or_null("RentalBicycle") if w.town else null
	if rental_bike:rental_bike.show()
	mode=""
	walk_origin=Vector2.INF
	rental=false
	near_car=false
	gauge.clear()
	host.tick=-1.
	advice=.0
	was_blocked=false
	hidden=false

func leave_car()->bool:
	if mode!="car":return true
	if drive.entry.active:drive.entry.cancel(w,drive)
	var view:=w.cam.global_transform
	if not drive.stop(w):
		if absf(drive.speed)>1.05:
			gauge.message("Сначала остановитесь. S — тормоз, Пробел — ручник.",3.23,"car")
		else:gauge.message("Рядом нет места для выхода. Припаркуйтесь чуть дальше.",3.45,"car")
		return false
	reset()
	if drive.animate_door:
		drive.entry.start(w,drive,fx,true,view)
	else:fx.door()
	host.people.social.quiet=1.5
	return true

func cancel()->void:
	if mode=="bus":
		bus.leave(self)
		return
	if mode=="car":
		leave_car()
		return
	if mode=="rest":
		rest.finish(w)
		gauge.clear()
		return
	reset()

func choose(which:String,choice:Dictionary={})->void:
	if which=="car" and drive.entry.active:return
	if which=="car" and drive.garage.requested and choice.is_empty():
		drive.garage.release_request()
		gauge.message("Поездка отменена",1.4,"car")
		return
	if mode=="bus":
		bus.leave(self)
		return
	if drive.entry.active:drive.entry.cancel(w,drive)
	if mode==which:
		cancel()
		return
	if w.on_tower or w.town.wheel.embarked>=0:
		gauge.message("Сначала вернитесь на дорожку")
		return
	if mode=="car":
		if not leave_car():return
		if drive.entry.active:drive.entry.cancel(w,drive)
	if mode!="":reset()
	if not w.seat.is_empty() and which!="fish":w.stand()
	host.hud.say("")
	host.near={}
	host.near_ride=false
	host.near_tower=false
	host.tick=-1.
	advice=.0
	gauge.clear()
	vehicle_card.stop()
	drive.garage.release_request()
	var local_rental:=rental
	rental=false
	near_car=false
	match which:
		"car":
			var before:=Town.v2(w.position)
			var looking:=Vector2(w.yaw,w.pitch)
			if choice.is_empty():choice=drive.garage.find(w,drive)
			var kind:String=choice.get("kind","")
			if kind=="bus":
				bus.begin(self,choice.driver)
				return
			if kind=="traffic" and choice.driver.v>.15:
				drive.garage.hail(choice.driver)
				gauge.message("Водитель останавливается. Подойдите к машине.",3.1,"car")
				return
			if not drive.begin(w,self,choice):
				var message:="Не нашлось свободного участка дороги. Подойдите ближе к улице."
				if kind!="":message="Рядом с машиной препятствие. Попробуйте через секунду."
				gauge.message(message,3.8,"car")
				return
			host.people.social.hush()
			if before.distance_to(Town.v2(w.position))>15.:
				host.people.reset()
				host.flora.follow(w.position)
				host.town.lamp_halos.step(w.cam.global_position,host.sky.night)
			if drive.animate_door:
				drive.entry.start(w,drive,fx)
			else:fx.engine_on(drive.spec.note)
			var distance:=roundi(before.distance_to(Town.v2(w.position)))
			if distance>64:
				walk_origin=before
				walk_heading=looking
				gauge.message("Вы в %d м от места прогулки     ·     Backspace   Вернуться"%distance,6.2,"car")
			gauge.shortcuts([["W S","Газ и тормоз"],["A D","Руль"],["C","Выйти"],["P","Управление"]],4.6)
			gauge.show_speed(.0,drive.travelled,0)
			navigate(.0)
		"bike":
			if local_rental:
				w.put(312.58,-203.82,PI*.5,-.156)
			if not ride.begin(w,self):
				gauge.message("Для велосипеда мало места. Отойдите немного от препятствия.",4.25,"bike")
				return
			var rental_bike:=w.town.get_node_or_null("RentalBicycle")
			if rental_bike:rental_bike.hide()
			gauge.shortcuts([["W","Ехать"],["Пробел","Тормоз"],["B","Сойти"],["P","Управление"]],4.6)
			fx.play("mount",-21.6)
			gauge.show_speed(.0,.0)
		"rest":
			if not rest.begin(w,self):
				gauge.message("Найдите ровное место на траве, в стороне от дорожки.",4.14,"rest")
				return
			gauge.shortcuts([["R","Открыть книгу"],["E","Встать"]])
		"fish":
			if not rod.begin(w,self,gauge,host.sky.climate.ground.z>.36):
				gauge.message("Подойдите к воде или выйдите на пирс и посмотрите на озеро.",4.75,"fish")
				return
		_:return
	mode=which
	elapsed=.0
	last_touch=-2.
	show_keys=7.4

func look(d:Vector2)->bool:
	if drive.entry.active:return true
	match mode:
		"bus":bus.look_by(d)
		"car":drive.look_by(w,d,Input.is_physical_key_pressed(KEY_ALT))
		"bike":ride.look_by(w,d,Input.is_physical_key_pressed(KEY_ALT))
		"fish":rod.look_by(w,d)
		"rest":
			if not rest.rising:
				w.yaw-=d.x
				w.pitch=clampf(w.pitch-d.y,-.184,1.552)
		_:return false
	return true

func movement(dt:float)->bool:
	if mode=="bus":
		bus.step(self,dt)
		return true
	if drive.entry.active:
		drive.entry.step(w,drive,fx,dt)
		return true
	if mode=="":return false
	elapsed+=dt
	if show_keys>.0:
		show_keys-=dt
		if show_keys<=.0 and mode!="fish":gauge.shortcuts([])
	match mode:
		"car":
			drive.input(w,dt,host.sky.climate.ground.y,host.sky.night)
			if walk_origin.is_finite() and (drive.travelled>.047 or absf(drive.speed)>.236):
				walk_origin=Vector2.INF
				if gauge.chip and gauge.hint.text.contains("Backspace"):gauge.message("")
			gauge.show_speed(drive.speed,drive.travelled,drive.gear,drive.view_mode==Drive.DRIVER)
			gauge.counter.visible=not hidden
			if drive.blocked and not was_blocked and elapsed-last_touch>2.65:
				last_touch=elapsed
				if drive.yielding:gauge.message("Пропускаем пешеходов",2.4,"car")
				else:gauge.message("Путь занят.  S   Назад        C   Выйти после остановки",2.4,"car")
			was_blocked=drive.blocked
		"bike":
			ride.input(w,dt,host.sky.climate.ground.y,host.sky.night)
			gauge.show_speed(ride.speed,ride.travelled)
			gauge.counter.visible=not hidden
			if ride.blocked and not was_blocked and elapsed-last_touch>1.47:
				last_touch=elapsed
				gauge.message("S   Отъехать назад        B   Сойти с велосипеда",2.65,"bike")
			was_blocked=ride.blocked
		"rest":
			if rest.update(w,dt):reset()
		"fish":rod.step(w,dt)
	return true

func use_action()->bool:
	if mode=="fish":rod.interact()
	elif mode!="":cancel()
	elif rental:choose("bike")
	else:return false
	return true

func key(k:Key)->bool:
	if mode=="bus":
		match k:
			KEY_C,KEY_E,KEY_SPACE:bus.leave(self)
			KEY_BACKSPACE:bus.leave(self,true)
			KEY_TAB:
				bus.look=Vector2.ZERO
				bus.view=(bus.view+1)%3
			KEY_H:hidden=not hidden
			KEY_B,KEY_R,KEY_F,KEY_G:gauge.message("Сначала выйдите из автобуса",2.3)
			_:return false
		return true
	if drive.entry.active and k in [KEY_TAB,KEY_SPACE,KEY_E,KEY_C]:return true
	if mode=="" and not rental:return false
	if mode=="car":
		match k:
			KEY_E,KEY_C:leave_car()
			KEY_BACKSPACE:
				if walk_origin.is_finite() and drive.travelled<=.047 and absf(drive.speed)<=.236:
					w.put(walk_origin.x,walk_origin.y,walk_heading.x,walk_heading.y)
					host.people.reset()
					host.flora.follow(w.position)
					host.town.lamp_halos.step(w.cam.global_position,host.sky.night)
					gauge.message("Снова пешком",1.77,"walk")
			KEY_TAB:
				drive.cycle_camera(w)
				var label:String=["Вид сзади","Из салона","Вид сверху"][drive.view_mode]
				gauge.message(label+"     ·     Tab   Сменить вид",2.03,"car")
			KEY_V:fx.horn()
			KEY_SPACE:pass
			KEY_H:
				hidden=not hidden
				if hidden:gauge.shortcuts([])
			_:return false
		return true
	match k:
		KEY_ESCAPE:if mode!="":cancel();return true
		KEY_SPACE:
			if mode=="bike":return true
			return use_action()
		KEY_E:return use_action()
		KEY_V:
			if mode=="bike":fx.ring();return true
		KEY_H:
			if mode=="":return false
			hidden=not hidden
			if hidden:gauge.shortcuts([])
			return true
	return false
