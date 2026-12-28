extends Node3D
## Mutually exclusive physical activities. Books, the map and settings are
## overlays. Maps always end an activity only when a new place is chosen.
const Ride=preload("res://game/leisure/ride.gd")
const Rest=preload("res://game/leisure/rest.gd")
const Angling=preload("res://game/leisure/angling.gd")
const Gauge=preload("res://game/ui/activity_hud.gd")
var fx:=preload("res://game/leisure/ambience.gd").new()
var ride:=Ride.new()
var rest:=Rest.new()
var rod:=Angling.new()
var gauge:=Gauge.new()
var host
var w:Walker
var mode:=""
var last_touch:=.0
var show_keys:=.0
var rental:=false
var advice:=.0
var elapsed:=.0
var was_blocked:=false
var hidden:=false
var offered:=false

func setup(context)->void:
	host=context
	w=host.walker
	name="Activities"
	w.outing=self
	add_child(fx)
	rod.water_sound.connect(fx.water)
	host.hud.root.add_child(gauge)
	# Mesh the rider while the loading screen is up, not on the first ride.
	ride.make(self)

func travel_hint()->void:
	if offered:return
	offered=true
	advice=7.8

func update(dt:float)->void:
	# Player input & animation are advanced by Walker in the same frame.
	fx.ride(dt,ride,mode=="bike" and w.active,host.sound.moisture,host.sound.snow)
	if not w or not w.active:
		gauge.hide()
		return
	gauge.visible=not hidden
	gauge.advance(dt)
	if mode!="":return
	if advice>.0:
		advice-=dt
		if advice<4.2 and advice+dt>=4.2:gauge.message("Q   Занятия      B   Велосипед      G   Лечь      F   Рыбалка      R   Книга",4.38)
	# Offer a rental at the actual rack. A player can also get on a bike
	# anywhere outdoors with B.
	if w.seat.is_empty() and not w.on_tower and w.town.wheel.embarked<0:
		var close:=w.position.distance_to(Vector3(313.24,w.position.y,-204.87))<2.64
		if close!=rental:
			rental=close
			if rental:gauge.shortcuts([["E","Взять велосипед"]])
			else:gauge.shortcuts([])

func reset()->void:
	if not w:return
	if mode=="bike":ride.stop(w)
	if mode=="rest":rest.clean()
	if mode=="fish":rod.stop(w)
	var rental_bike:=w.town.get_node_or_null("RentalBicycle") if w.town else null
	if rental_bike:rental_bike.show()
	mode=""
	rental=false
	gauge.clear()
	host.tick=-1.
	advice=.0
	was_blocked=false
	hidden=false

func cancel()->void:
	if mode=="rest":
		rest.finish(w)
		gauge.clear()
		return
	reset()

func choose(which:String)->void:
	if mode==which:
		cancel()
		return
	if w.on_tower or w.town.wheel.embarked>=0:
		gauge.message("Сначала вернитесь на дорожку")
		return
	if mode!="":reset()
	if not w.seat.is_empty() and which!="fish":w.stand()
	host.hud.say("")
	host.near={}
	host.near_ride=false
	host.near_tower=false
	host.tick=-1.
	advice=.0
	gauge.clear()
	var local_rental:=rental
	rental=false
	match which:
		"bike":
			if local_rental:
				w.put(312.58,-203.82,PI*.5,-.156)
			if not ride.begin(w,self):
				gauge.message("Для велосипеда мало места. Отойдите немного от препятствия.",4.25,"bike")
				return
			var rental_bike:=w.town.get_node_or_null("RentalBicycle")
			if rental_bike:rental_bike.hide()
			gauge.shortcuts([["W","Ехать"],["A D","Поворот"],["Shift","Быстрее"],
				["Пробел","Тормоз"],["V","Звонок"],["B","Сойти"]])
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
	match mode:
		"bike":ride.look_by(w,d,Input.is_physical_key_pressed(KEY_ALT))
		"fish":rod.look_by(w,d)
		"rest":
			if not rest.rising:
				w.yaw-=d.x
				w.pitch=clampf(w.pitch-d.y,-.184,1.552)
		_:return false
	return true

func movement(dt:float)->bool:
	if mode=="":return false
	elapsed+=dt
	if show_keys>.0:
		show_keys-=dt
		if show_keys<=.0 and mode!="fish":gauge.shortcuts([])
	match mode:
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
	if mode=="" and not rental:return false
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
