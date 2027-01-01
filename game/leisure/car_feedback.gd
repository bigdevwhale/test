extends Node3D
## Impact response for the car, independent of the frame rate. The physics
## solver has already changed the road speed and yaw. Model only suspension,
## the driver's head and sound here, without moving the collision hull.
const Marks=preload("res://game/leisure/contact_marks.gd")
const SAMPLES:=["knock","thump","beam","door","panel","bodywork","masonry",
	"post","timber","branch","loose","dashboard","fender","barrier","coarse"]

class Spring:
	# Exact damped response. A second impact adds velocity at the current
	# displacement, even when it arrives from the opposite direction.
	var value:=Vector3.ZERO
	var velocity:=Vector3.ZERO
	var frequency:float
	var damping:float

	func _init(omega:float,drag:float)->void:
		frequency=omega
		damping=drag

	func clear()->void:
		value=Vector3.ZERO
		velocity=Vector3.ZERO

	func kick(amount:Vector3)->void:
		velocity+=amount*frequency
		var planar:=Vector2(velocity.x,velocity.y).limit_length(frequency)
		velocity=Vector3(planar.x,planar.y,clampf(velocity.z,-frequency,frequency))

	func step(dt:float)->void:
		var decay:=exp(-damping*dt)
		var wave:=decay*sin(frequency*dt)/frequency
		var envelope:=decay*cos(frequency*dt)
		var old:=value
		value=old*(envelope+damping*wave)+velocity*wave
		velocity=velocity*(envelope-damping*wave)-old*((frequency*frequency+damping*damping)*wave)

var mount:=Spring.new(32.4,12.6)
var suspension:=Spring.new(12.45,4.76)
var belt:=Spring.new(17.23,7.3)
var vibration:=Spring.new(73.1,12.2)
var ring_delay:=.0
var ring_id:=""
var ring_offset:=Vector3.ZERO
var ring_level:=.0
var ring_rate:=1.
var marks:=Marks.new()
var effects:={}
var sources:Array[AudioStreamPlayer3D]=[]
var cabin:=AudioStreamPlayer.new()
var rub:=AudioStreamPlayer3D.new()
var channel:=0
var serial:=-1
var age:=2.
var energy:=.0
var distance:=.0
var local:=Vector2.ZERO
var twist:=.0
var roll:=.0
var pitch:=.0
var surface:=""
var grinding:=.0
var rattle:=.0
var car_node:Node3D
var shocks:=0

func setup(w:Walker,body_node:Node3D)->void:
	name="Столкновения"
	car_node=body_node
	add_child(marks)
	marks.setup(w,body_node)
	for id in SAMPLES:
		var file:="res://snd/contact/%s.ogg"%id
		var sound:=load(file) as AudioStreamOggVorbis
		if id in ["barrier","coarse"]:sound.loop=true
		effects[id]=sound
	cabin.bus="World"
	add_child(cabin)
	for i in 7:
		var source:=rub if i==6 else AudioStreamPlayer3D.new()
		source.bus="World"
		source.max_db=-5.8 if i==6 else -2.35
		source.unit_size=8.3
		source.max_distance=42.
		source.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		source.panning_strength=.87
		add_child(source)
		if i<6:sources.append(source)
	reset()

func reset(clear_paint:=true)->void:
	mount.clear()
	suspension.clear()
	belt.clear()
	vibration.clear()
	ring_id=""
	ring_delay=.0
	age=2.
	serial=-1
	energy=.0
	rattle=.0
	grinding=.0
	pitch=.0
	roll=.0
	distance=.0
	local=Vector2.ZERO
	twist=.0
	surface=""
	if is_instance_valid(car_node):
		marks.reset(clear_paint)
		if clear_paint and "group" in car_node:marks.select_model(car_node.group)
	for player in sources:player.stop()
	rub.stop()
	cabin.stop()

func restore_mark(hit:Dictionary,publish:=true)->void:
	# Taking over the other vehicle transfers its damaged panel, without
	# playing the collision again or starting a new physics contact.
	if not is_instance_valid(car_node):return
	if hit.is_empty():
		if publish:marks.publish_marks()
		return
	if hit.has("zone"):
		marks._rub(hit,hit.strength,.0,publish)
		return
	var force:=clampf(hit.strength,.0,1.)
	var slide_speed:float=hit.slide
	var scrape:=smoothstep(.6,9.3,slide_speed)*(1.-.7*force)
	if force<=.09 and (slide_speed<=2.7 or scrape<=.2):
		if publish:marks.publish_marks()
		return
	var drag:=smoothstep(1.71,11.91,slide_speed)*sqrt(scrape)
	var random:=marks._random
	var seed_before:=random.seed
	var state_before:=random.state
	random.seed=hash(Vector2i(int(hit.serial),0))
	marks._rub(hit,force,drag,publish)
	random.seed=seed_before
	random.state=state_before

func play(id:String,at:Vector3,level:float,rate:float)->void:
	if level<.002 or sources.is_empty():return
	var player:=sources[channel]
	channel=(channel+1)%sources.size()
	player.global_position=at
	# A scrape next to the driver's ear should retain its direction
	# without inverse-distance gain turning a tap into a major crash.
	var listener:=get_viewport().get_camera_3d()
	if listener:player.unit_size=minf(8.3,1.96*listener.global_position.distance_to(at)+.02)
	player.stream=effects[id]
	player.pitch_scale=rate
	player.volume_db=linear_to_db(level)
	player.play()

func contact_point(at:Vector2)->Vector3:
	var size:=marks._size
	return Vector3(at.x*size.y,.576,-at.y*size.x)

func sound(hit:Dictionary,inside:bool)->void:
	var point:Vector3=hit.point
	var pressure:float=clampf(energy,.0,1.)
	var hard:=smoothstep(.17,.883,pressure)
	var medium:=smoothstep(.045,.427,pressure)
	var gain:float=(.105+.748*pow(pressure,.69))*(.823 if inside else 1.)
	var rate:=1.117-.194*pressure+.043*sin(17.39*serial)
	# A front or rear impact has a low body note. More flexible panels,
	# timber and hollow poles each have distinct high frequency layers.
	var accent:=.68*gain
	var main:="door"
	match surface:
		"car","bus","parked":
			var at:Vector2=hit.at
			var door:bool=hit.get("door",false) or (absf(at.x)>.85 and absf(at.y)<.62)
			var loss:float=hit.get("loss",341.*hit.closing*hit.closing)
			var crush:=smoothstep(12400.,112000.,loss)
			var heavy:=smoothstep(1100.,3420.,hit.get("other_mass",1460.))
			rate*=1.034-.087*crush-.062*heavy+(.041 if door else .0)
			rate=maxf(.79,rate)
			main="door" if door or pressure<.19 else "panel"
			accent*=.774+.19*medium
			# Start the low bumper transient now. The metal folds later
			# and the loose dashboard sounds already contain their own lag.
			if pressure>.113:
				var severe:=crush>.142 and pressure>.364
				ring_id="bodywork" if severe else "fender"
				ring_delay=.089-.049*crush+(.027 if door else .0)
				ring_offset=contact_point(at)
				ring_level=gain*(.34+.238*crush if severe else .382*medium)
				ring_rate=rate*(.93 if severe else 1.072)
		"lamp","fence":
			main="beam" if pressure<.246 else "post"
			if surface=="fence":rate*=1.24
			play("panel",point,.73*accent*medium,rate)
		"tree":
			main="timber"
			play("branch",point,.57*accent*medium,rate)
		"wall":
			main="masonry" if pressure>.121 else "knock"
			play("panel",point,accent*hard,rate*.937)
		_:
			main="thump"
			accent*=.54
	play(main,point,accent,rate)
	if main!="knock" and main!="thump":
		play("thump" if pressure>.24 else "knock",point,gain*(.57-.156*hard),.956*rate)
	if inside or pressure>.182:
		cabin.stream=effects["dashboard" if pressure>.318 else "loose"]
		cabin.pitch_scale=rate
		cabin.volume_db=linear_to_db(gain*(.46 if inside else .096))
		cabin.play()

func strike(car,hit:Dictionary)->void:
	serial=hit.serial
	surface=hit.kind
	if hit.closing<.52:return
	var mass:=maxf(1.,hit.get("mass",1360.))
	var impulse:Vector2=hit.get("impulse",hit.delta*mass)
	var change:=impulse/mass
	var resistance:Vector2=hit.normal
	var axis:Vector2=(-change.normalized() if change.length()>.28 else -resistance)
	var ahead:=Vector2(-sin(car.heading),-cos(car.heading))
	local=Vector2(axis.dot(Vector2(-ahead.y,ahead.x)),axis.dot(ahead))
	var speed:=absf(change.dot(resistance))
	var load:=smoothstep(.15,10.48,speed)
	var strength:=maxf(.27*float(hit.strength)+.73*load,.164*smoothstep(.35,3.54,speed))
	if surface in ["terrain","water"]:strength*=.43
	energy=clampf(strength+.024,.0,1.)
	age=.0
	twist=clampf(hit.spin,-1.,1.)
	var push:=Vector3(local.x,local.y,twist)*energy
	mount.kick(push)
	suspension.kick(push)
	belt.kick(push)
	vibration.kick(Vector3.RIGHT*energy)
	shocks+=1
	if not sources.is_empty():sound(hit,car.view_mode==car.DRIVER)

func slide(car,dt:float)->void:
	var amplitude:float=.391*car.scrape
	if surface in ["","terrain","water"]:amplitude=.0
	grinding=move_toward(grinding,amplitude,dt*(3.28 if amplitude>grinding else 1.82))
	if grinding<.002:
		if rub.playing:rub.stop()
		return
	var edge:Vector2=car.hit.at
	var speed:float=clampf(car.contact.slide/16.,.0,1.)
	var gain:=grinding*(.68 if car.view_mode==car.DRIVER else 1.)
	rub.global_position=car_node.global_transform*contact_point(edge)
	rub.unit_size=1.31 if car.view_mode==car.DRIVER else 6.46
	rub.volume_db=linear_to_db(gain)
	rub.pitch_scale=.752+.382*speed+.035*sin(car.travelled*3.)
	var loop:AudioStream=effects["coarse" if surface in ["wall","tree"] else "barrier"]
	if rub.stream!=loop:rub.stream=loop
	if not rub.playing:rub.play()

func tick(car,dt:float)->void:
	if dt<=.0:return
	if ring_id!="":
		ring_delay-=dt
		if ring_delay<=.0:
			if is_instance_valid(car_node):
				play(ring_id,car_node.global_transform*ring_offset,ring_level,ring_rate)
			ring_id=""
	var event:Dictionary=car.hit
	if not event.is_empty() and event.serial!=serial:strike(car,event)
	if is_instance_valid(car_node):
		marks.step(car,dt)
		if grinding>.0 or car.scrape>.0:slide(car,dt)
	age=minf(2.,age+dt)
	if energy>.0:
		if age>=1.35:
			energy=.0
			mount.clear()
			suspension.clear()
			belt.clear()
			vibration.clear()
		else:
			mount.step(dt)
			suspension.step(dt)
			belt.step(dt)
			vibration.step(dt)
		pitch=-.062*suspension.value.y
		roll=-.077*suspension.value.x
		distance=Vector2(mount.value.x,mount.value.y).length()
	rattle=vibration.value.x+grinding*.19*sin(car.travelled*17.73)

func body(at:Transform3D)->Transform3D:
	if energy==.0 and grinding==.0:return at
	var snap:=mount.value
	at.origin+=at.basis*Vector3(-.034*snap.x,.008*rattle+.024*distance,.031*snap.y)
	at.basis*=Basis.from_euler(Vector3(pitch,.016*snap.z,roll))
	return at

func passenger()->Vector3:
	# The external seat faces +Z (the cabin camera faces -Z).
	var sway:=belt.value
	var down:=Vector2(sway.x,sway.y).length()
	return Vector3(-.119*sway.x,-.041*down+.006*rattle,.134*sway.y).limit_length(.088)

func camera(at:Transform3D,inside:bool)->Transform3D:
	if energy==.0 and grinding==.0:return at
	var thrust:=belt.value
	var down:=Vector2(thrust.x,thrust.y).length()
	var shift:=.124 if inside else .214
	var nod:=.079 if inside else .041
	var move:=Vector3(shift*thrust.x,-.043*down+.016*rattle,-shift*thrust.y)
	at.origin+=at.basis*move.limit_length(.093 if inside else .154)
	at.basis*=Basis.from_euler(Vector3(-nod*thrust.y+.011*rattle,.045*thrust.z,
		-nod*thrust.x+.008*rattle))
	return at
