extends Node3D
## Impact response for the car, independent of the frame rate. The physics
## solver has already changed the road speed and yaw. Model only suspension,
## the driver's head and sound here, without moving the collision hull.
const Marks=preload("res://game/leisure/contact_marks.gd")
const SAMPLES:=["knock","thump","beam","door","panel","bodywork","masonry",
	"post","timber","branch","loose","dashboard","fender","barrier","coarse"]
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
		source.max_db=.0
		source.unit_size=8.3
		source.max_distance=42.
		source.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		source.panning_strength=.87
		add_child(source)
		if i<6:sources.append(source)
	reset()

func reset(clear_paint:=true)->void:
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
	if is_instance_valid(car_node):marks.reset(clear_paint)
	for player in sources:player.stop()
	rub.stop()
	cabin.stop()

func play(id:String,at:Vector3,level:float,rate:float)->void:
	if level<.002 or sources.is_empty():return
	var player:=sources[channel]
	channel=(channel+1)%sources.size()
	player.global_position=at
	player.stream=effects[id]
	player.pitch_scale=rate
	player.volume_db=linear_to_db(level)
	player.play()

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
			# A broad door flexes, a hard nose impact crushes the front.
			# The camera impulse saturates early for comfort. Keep varying the
			# timbre with relative speed even after the camera reaches its cap.
			var door:bool=hit.get("door",false)
			var crush:=smoothstep(8.,21.,float(hit.closing))
			rate*=1.032-.105*crush+(.036 if door else .0)
			main="door" if door or pressure<=.173 else "panel"
			if pressure>.51:
				var body_gain:=lerpf(.455,.76,crush)*(.76 if door else 1.)
				play("bodywork",point,body_gain*gain*hard,rate*(.903 if surface=="bus" else 1.))
			if pressure>.091 and (door or pressure<=.51):
				play("fender",point,(.69 if door else .58)*accent*medium,rate)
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
	var impulse:Vector2=hit.delta
	var resistance:Vector2=hit.normal
	var axis:Vector2=(-impulse.normalized() if impulse.length()>.28 else -resistance)
	var ahead:=Vector2(-sin(car.heading),-cos(car.heading))
	local=Vector2(axis.dot(Vector2(-ahead.y,ahead.x)),axis.dot(ahead))
	var strength:float=maxf(hit.strength,.24*smoothstep(.35,4.,hit.closing))
	if surface in ["terrain","water"]:strength*=.43
	energy=clampf(strength+.024,.0,1.)
	age=.0
	twist=clampf(hit.spin,-1.,1.)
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
	var speed:float=clampf(absf(car.speed)/16.,.0,1.)
	var gain:=grinding*(.68 if car.view_mode==car.DRIVER else 1.)
	rub.global_position=car_node.global_transform*Vector3(.906*edge.x,.695,-2.163*edge.y)
	rub.volume_db=linear_to_db(gain)
	rub.pitch_scale=.752+.382*speed+.035*sin(car.travelled*3.)
	var loop:AudioStream=effects["coarse" if surface in ["wall","tree"] else "barrier"]
	if rub.stream!=loop:rub.stream=loop
	if not rub.playing:rub.play()

func tick(car,dt:float)->void:
	if dt<=.0:return
	var event:Dictionary=car.hit
	if not event.is_empty() and event.serial!=serial:strike(car,event)
	if is_instance_valid(car_node):
		marks.step(car,dt)
		if grinding>.0 or car.scrape>.0:slide(car,dt)
	age=minf(2.,age+dt)
	if age>=1.35:energy=.0
	# A fast load transfer followed by a softer return. The small
	# high-frequency component dies out well before the springs settle.
	var ring:=energy*exp(-5.83*age)*sin(19.2*age)
	pitch=-.046*ring*local.y
	roll=-.067*ring*local.x
	distance=energy*exp(-10.1*age)*sin(29.3*age)
	rattle=energy*exp(-12.2*age)*sin(73.1*age)+grinding*.19*sin(car.travelled*17.73)

func body(at:Transform3D)->Transform3D:
	if energy==.0 and grinding==.0:return at
	at.origin+=at.basis*Vector3(-.031*local.x*distance,.009*rattle+.021*absf(distance),.026*local.y*distance)
	at.basis*=Basis.from_euler(Vector3(pitch,.012*twist*distance,roll))
	return at

func passenger()->Vector3:
	# The external seat faces +Z (the cabin camera faces -Z).
	var sway:=energy*exp(-7.3*age)*sin(17.23*age)
	return Vector3(-local.x*.116*sway,-.041*absf(sway)+.006*rattle,local.y*.134*sway)

func camera(at:Transform3D,inside:bool)->Transform3D:
	if energy==.0 and grinding==.0:return at
	var thrust:=energy*exp(-7.3*age)*sin(17.23*age)
	var shift:=.124 if inside else .214
	var nod:=.079 if inside else .041
	at.origin+=at.basis*Vector3(local.x*shift*thrust,-.043*absf(thrust)+.016*rattle,-local.y*shift*thrust)
	at.basis*=Basis.from_euler(Vector3(-local.y*nod*thrust+.011*rattle,.032*twist*thrust,
		-local.x*nod*thrust+.008*rattle))
	return at
