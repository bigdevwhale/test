extends RefCounted
## Fishermen are ordinary neighbours, with the same voices, clothes, attention
## and distance budget. Only the tackle and the water below it belong here.
const Cast=preload("res://game/residents/angler_cast.gd")
const Kit=preload("res://game/residents/angler_kit.gd")
const Life=preload("res://game/residents/routine.gd")
const ADULTS:=[14,4,2,12,16,3,7,10,19,21,0,22]
# Bank or outside corner of a platform, direction into water, attendance.
# Leave the seats, approaches and the player's usual casting lane in the middle.
const SITES:=[
	[391.42,-148.03,-.43,.90,.079],
	[472.04,-109.89,-.39,.92,.251],
	[409.31,-53.16,.71,-.70,.364],
	[351.36,-93.66,.55,-.84,.311],
	[460.40,-9.82,.61,-.80,.55],
	[562.11,-112.89,-.22,.98,.44],
	[681.92,-45.46,.92,.392,.112],
	[786.91,-36.19,.16,.99,.31],
	[669.94,93.65,.67,-.74,.19],
	[619.78,-58.34,-.02,1.,.41],
	[559.68,70.50,.68,-.73,.22],
	[849.69,-62.32,.23,.97,.52],
	[822.17,104.40,-.44,-.90,.57],
	# Circular fishing platforms by Yunost and the west basin.
	[-744.97,247.38,.36,.93,.125],
	[-776.79,253.34,.58,.82,.39],
	[-711.89,213.69,.88,.48,.345],
	[-798.08,213.66,-.20,.98,.193],
	[-678.19,319.63,-.69,-.72,.23],
	[-812.35,384.23,.71,-.70,.52],
	[-850.50,247.27,.93,.38,.43],
	[-890.67,357.59,-.53,.85,.39],
	[-877.62,476.43,-.65,-.76,.271],
	[-939.78,531.76,-.65,-.76,.32],
	# Quieter neighbourhood ponds.
	[180.78,-127.30,.48,.88,.33],
	[245.39,-113.09,-.76,-.65,.194],
	[-515.77,107.16,-.75,-.66,.31],
	[892.81,754.34,-.83,-.56,.227],
	[1361.77,276.55,-.16,-.99,.26]]
const PLAYER:=[Vector2(389.21,-151.66),Vector2(477.11,-110.34),Vector2(406.06,-54.07),
	Vector2(-749.17,243.15),Vector2(-796.47,208.07),Vector2(249.82,-121.4),
	Vector2(-695.14,341.022),Vector2(677.90,-42.10)]
var trips:={}
var active:={}
var stock:Node3D
var climate

func build(p)->void:
	# Prepare shared fish and pole meshes at load, before any close-up catch.
	stock=Kit.inventory()
	p.models.root.add_child(stock)
	var scene:Node=p.player.get_parent()
	if scene and "sky" in scene and scene.sky:climate=scene.sky.climate
	var rng:=RandomNumberGenerator.new()
	rng.seed=768423
	var last:=-1
	for site:Array in SITES:
		var q:=Vector2(site[0],site[1])
		var dir:=Vector2(site[2],site[3]).normalized()
		last=Life.ensemble(p,ADULTS,rng,last)
		var a=p.neighbour(q,dir,"angler",last,rng.randi_range(0,15),site[4])
		a.phase=rng.randf()

func reserved(p,q:Vector2)->bool:
	for pos:Vector2 in PLAYER:
		if pos.distance_squared_to(q)<9.61:return true
	for spot:Dictionary in p.player.town.d.spots:
		if q.distance_squared_to(Vector2(spot.x,spot.z))<9.61:return true
	return false

func open_water(p,q:Vector2,level:float)->bool:
	var town:Town=p.player.town
	var water:=town.water_at(q.x,q.y)
	if absf(water-level)>.04 or p.height(q)>water-.082:return false
	return town.push(p.player.flora_push(q),water+.33).distance_squared_to(q)<.00001

func reach(p,q:Vector2,fwd:Vector2,y:float,length:float)->Vector3:
	# The landing, winter hole and entire retrieve are over actual water,
	# including when the shoreline mesh extends underneath a timber deck.
	var end:=q+fwd*length
	var level:float=p.player.town.water_at(end.x,end.y)
	if level>y-.11 or level<y-1.64:return Vector3.INF
	var side:=fwd.orthogonal()
	for i in 9:
		var u:=float(i)/8.
		var at:=q+fwd*lerpf(2.17,length,u)
		if not open_water(p,at,level):return Vector3.INF
		if i in [0,4,8]:
			for s:float in [-.36,.36]:
				if not open_water(p,at+side*s,level):return Vector3.INF
	return Vector3(end.x,level,end.y)

func check(p,a)->bool:
	var fwd:Vector2=a.facing
	for i in 19:
		var q:Vector2=a.anchor
		if i>0:
			var side:=1. if i%2 else -1.
			q+=fwd.orthogonal()*side*(.57+.391*floori((i-1)*.5))
			q+=fwd*([.0,.24,-.29][floori((i-1)*.5)%3])
		if reserved(p,q) or not p.scenes.room(p,q,a):continue
		var floor_y:float=p.height(q)
		if not p.passable(q-fwd*.47,floor_y):continue
		if absf(p.height(q+fwd.orthogonal()*.19)-p.height(q-fwd.orthogonal()*.19))>.076:continue
		var bag:=Vector3.INF
		for side in [1.,-1.]:
			var at:Vector2=q+fwd.orthogonal()*(side*.574)-fwd*.08
			if not p.scenes.room(p,at,a) or not p.passable(at,floor_y):continue
			var level:float=p.height(at)
			if absf(p.height(at+fwd*.157)-level)>.046 or absf(p.height(at-fwd*.157)-level)>.046:continue
			bag=Vector3(at.x,level,at.y)
			break
		if bag==Vector3.INF:continue
		var target:=reach(p,q,fwd,floor_y,7.23+2.69*a.beat)
		if target==Vector3.INF:target=reach(p,q,fwd,floor_y,5.63)
		if target==Vector3.INF:continue
		a.xz=q
		a.anchor=q
		a.entrance=q
		a.y=floor_y
		a.target_place=Vector2(target.x,target.z)
		a.home=atan2(fwd.x,fwd.y)
		a.look=a.home
		trips[a.uid]=Cast.new(a,target,bag)
		return true
	return false

func draw(p,a,style:Dictionary,d:float,dt:float)->void:
	var trip:Cast=trips[a.uid]
	var frozen:bool=climate.ground.z>.36 if climate else p.models.winter>.62
	var kit:Kit=active.get(a.uid)
	if not kit:trip.first=true
	trip.tick(a,style,dt,frozen)
	if not kit:
		kit=Kit.new()
		p.models.root.add_child(kit)
		kit.setup(stock,trip)
		active[a.uid]=kit
	kit.seen=true
	var origin:=Vector3(a.xz.x,a.y+.006,a.xz.y)
	var person:=Transform3D(Basis(Vector3.UP,a.look+a.body_yaw).scaled(Vector3.ONE*a.size),origin)
	var grip:Transform3D=person*p.models.motion.rod_pose(a.kind,style)
	kit.apply(trip,person,grip,style,p.player.cam.global_position,d)

func finish()->void:
	for uid in active.keys():
		var kit:Kit=active[uid]
		if not kit.seen:
			kit.queue_free()
			active.erase(uid)
		else:kit.seen=false

func reset()->void:
	for kit:Kit in active.values():kit.queue_free()
	active.clear()

func activity(a)->String:
	var trip:Cast=trips.get(a.uid)
	return trip.stage if trip else "ready"

