extends SceneTree
## Deterministic two-way walk. The pavement has a row of tree wells and a
## channel along its edge. Also checks greetings, bells and the crowd switch.
const Animals = preload("res://game/residents/animals.gd")

class Ground extends World:
	func on(x:float,_z:float) -> Color:
		return Color(.97 if x< -1.41 else .0,.0,.0,.0)
	func ground(x:float,z:float) -> float:
		return .021*x+.12*sin(z*.56)

class TestCrowd:
	var level := 2
	var models = {"rain":.0,"winter":.0}
	var locals:Array=[]
	var idlers:Array=[]
	var floor_:Ground
	func height(p:Vector2) -> float:
		return floor_.ground(p.x,p.y)
	func passable(p:Vector2,y:float) -> bool:
		if p.x< -1.394 or p.x>21.59 or absf(height(p)-y)>.19:return false
		for i in 4:
			var trunk := Vector2(5.*i-.809,6.72+i*3.47)
			if p.distance_squared_to(trunk)<.3136:return false
		return true

var failures := 0

func check(ok:bool, description:String) -> void:
	if ok:return
	if failures < 12:push_error(description)
	failures+=1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var city := Node3D.new()
	root.add_child(city)
	var test := TestCrowd.new()
	var walker := Walker.new()
	var ground := Ground.new()
	var town := Town.new()
	town.d = {"benches":[]}
	town.world = ground
	walker.town = town
	walker.world = ground
	city.add_child(walker)
	walker.set_process(false)
	test.floor_ = ground
	var pets := Animals.new()
	pets.build(walker,city)
	pets.homes.clear()
	pets.add_home(Vector2(17.,8.),Vector2.RIGHT,23,.12,true)
	var observer := Vector3(3.41,1.66,11.)
	ground.snowpack.marks.active = true
	ground.snowpack.marks.centre = Town.v2(observer)
	var longest := .0
	var lead := .0
	var least := 999.
	var total := 0
	var slips := 0
	var last := {}
	var tick_usec := 0
	var frames := 2500
	for i in frames:
		var dt := .02
		var t := i*dt
		var loop := fposmod(t,42.)
		var reverse := loop>21.
		var speed := 1.243
		var z := minf(18.,(loop-21. if reverse else loop)*speed)
		if reverse:z = 18.-z
		var direction := PI if reverse else .0
		var pause := loop>14.48 and loop<21. or loop>35.48
		if pause:
			direction += smoothstep(5.21,6.51,fposmod(loop,21.)-14.48)*PI
		var owners := []
		for who in 4:
			var x := 5.*who
			var pos := Vector3(x,ground.ground(x,z),z)
			var hand := pos+Basis(Vector3.UP,direction)*Vector3(-.263,1.017,.19)
			owners.append({"who":who,"appearance":who+2396,"yaw":direction,"position":pos,
				"hand":hand,"speed":.0 if pause else speed,"sniff":pause,"yielding":i>433 and i<532})
		var start := Time.get_ticks_usec()
		pets.tick(dt,observer,.0,test,owners,i==444)
		tick_usec += Time.get_ticks_usec()-start
		check(pets.dogs_active==4 and pets.cats_active==1,"Lost an animal")
		for who in pets.dogs:
			var dog = pets.dogs[who]
			var person:Vector3 = owners[who].position
			var where := Vector2(person.x,person.z)
			check(test.passable(dog.pos,dog.floor_y),"Dog entered a tree or water at %s"%dog.pos)
			var length:float = dog.pos.distance_to(where)
			longest = maxf(longest,length)
			least = minf(least,length)
			lead = maxf(lead,dog.model.collar.distance_to(owners[who].hand))
			if length>1.92:slips+=1
			if last.has(who):
				check(dog.pos.distance_to(last[who])<.082,"Dog position jump")
			last[who] = dog.pos
			total+=1
		for a in pets.cats.values():check(test.passable(a.pos,a.floor_y),"Cat left a dry territory")
	print("Pets ",total," dog samples, leash %.2f m, owner distance %.2f–%.2f m, long steps "%[lead,least,longest],
		slips,", tick %.3f ms for 4 dogs and a cat"%(tick_usec*.001/frames))
	check(longest < 2.65 and least>.316,"Out of reach or through owner")
	check(ground.snowpack.marks.count>100,"Moving paws made no tracks in snow")
	var cat = pets.cats[23]
	for a in [cat,pets.dogs[0]]:
		var centre:Vector3 = a.model.body.global_position+Vector3.UP*(a.model.scale*.8)
		observer = centre+Vector3(1.,1.4,1.06)
		var aim := observer.direction_to(centre)
		check(pets.target(observer,aim)==("cat" if a==cat else "dog"),"Wrong animal in focus")
		check(pets.target(observer,-aim)=="","Reacted behind the player")
		check(pets.greet(observer,aim),"No response to greeting")
		check(not pets.greet(observer,aim),"Repeated greeting too soon")
	var at:Vector2 = cat.pos
	observer = Vector3(at.x+.42,1.64,at.y+.48)
	walker.outing={"mode":"bike","ride":{"speed":5.71}}
	for i in 72:
		pets.tick(.024,observer,.0,test,[],i==0)
	check(cat.pos.distance_to(at)>1.24,"Cat did not retreat from a bicycle bell")
	at = cat.pos
	walker.outing={"mode":"car","drive":{"speed":7.8,"heading":.0}}
	walker.position = Vector3(at.x-6.,.0,at.y)
	pets.tick(.03,walker.position+Vector3(0.,3.8,5.),.0,test,[],true)
	check(cat.retreat>.0 and pets.eye==Town.v2(walker.position),"Cat ignored car")
	check(pets.car_gap(pets.eye+Vector2(.6,2.1))==.0 and pets.car_gap(pets.eye+Vector2(1.63,.0))>.41,"Wrong car footprint")
	var car_start:Vector2 = cat.pos
	walker.outing.drive.speed = .0
	walker.position = Vector3(car_start.x,.0,car_start.y+2.727)
	for i in 61:pets.tick(.026,walker.position+Vector3(0.,2.8,5.),.0,test,[],false)
	check(pets.car_gap(cat.pos)>.172,"Cat wandered through a parked car")
	walker.outing = {"mode":"","drive":{"parked":true,"parked_at":Town.v2(walker.position),"heading":PI*.5}}
	pets.tick(.026,observer,.0,test,[],false)
	check(pets.eye==Town.v2(observer) and pets.car_gap(Town.v2(walker.position)+Vector2(1.95,.0))<.001,"Parked vehicle replaced player or lost orientation")
	test.level = 0
	pets.tick(.0,observer,.0,test,[],false)
	check(pets.cats_active+ pets.dogs_active==0 and not pets.root.visible,"Crowd disabled with visible pets")
	pets.reset()
	city.free()
	ground.free()
	town.free()
	print("Pet checks failed ",failures)
	quit(1 if failures else 0)

