extends RefCounted
## Morning and daytime courtyard crews. Anchors are approximate pavement
## centres. The local search verifies the worker, both blade ends and heap.
const Pose = preload("res://game/residents/keepers_pose.gd")
const Kit = preload("res://game/residents/keepers_kit.gd")
const Vests = preload("res://game/residents/keepers_vest.gd")
# Place, pavement centre, working direction, model, dye, voice, name.
const SITES := [
	["Двор на Осипенко",Vector2(1.06,74.92),Vector2(0.74,-0.673),20,4,"lida","Лидия"],
	["У входа в парк",Vector2(166.5,6.7),Vector2(0.671,-0.741),2,7,"timur","Илдар"],
	["У аттракционов",Vector2(42.43,-231.67),Vector2(0.346,-0.938),17,9,"lena","Лена"],
	["Дворец культуры",Vector2(87.37,818.8),Vector2(-0.731,-0.682),4,0,"timur","Сергей"],
	["Аллея Нефтяников",Vector2(245.2,354.6),Vector2(-0.682,0.731),8,2,"anna","Роза"],
	["У лодочной станции",Vector2(562.22,93),Vector2(0.572,-0.82),13,5,"timur","Фарит"],
	["Сквер у загса",Vector2(433.66,152.72),Vector2(0.9,-0.436),21,11,"nina","Нина"],
	["У Вечного огня",Vector2(754,549),Vector2(0.873,0.487),0,10,"youth","Марат"],
	["Квартал Тукая",Vector2(-38,706.85),Vector2(0.692,-0.722),12,5,"timur","Виктор"],
	["Центральный рынок",Vector2(466.19,867.71),Vector2(0.516,0.857),8,14,"anna","Лариса"],
	["Сквер у мечети",Vector2(1014.78,-135.67),Vector2(-0.341,0.94),20,7,"lida","Альфия"],
	["Спортивный комплекс",Vector2(511.5,-141.5),Vector2(0.991,0.132),2,8,"timur","Олег"],
	["Парк «Яшьлек»",Vector2(-599.06,94.33),Vector2(0.148,-0.989),17,10,"lena","Яна"],
	["У беседки на аллее",Vector2(33,591),Vector2(-0.684,0.729),4,3,"timur","Халил"],
	["Вокзал Письмянка",Vector2(105.6,3886.18),Vector2(-0.689,0.725),13,4,"timur","Борис"],
	["Аллея Буровиков",Vector2(-883.69,514.47),Vector2(0.706,-0.708),21,12,"nina","Галина"],
	["У Троицкого храма",Vector2(2191.16,509.58),Vector2(0.831,0.557),0,9,"timur","Илья"],
	["Двор на Чайковского",Vector2(751.02,1209.23),Vector2(0.915,-0.403),12,1,"timur","Рустам"],
	["У «Магнита»",Vector2(497.38,645.54),Vector2(0.732,0.681),8,8,"anna","Алсу"],
	["Вдоль улицы Шашина",Vector2(-121.49,337.52),Vector2(-0.685,0.728),2,10,"timur","Павел"]
]
const CLEAR := [
	Vector2(-.65,.67),Vector2(.52,.67),Vector2(.0,.79),
	Vector2(-.58,1.16),Vector2(.49,1.16),Vector2(.0,1.36)]
var sites := preload("res://game/residents/keepers_sites.gd").new()
var cover := .0
var owners := {}
var work := {}
var active := {}
var locations := {}
var catalog:Array[Dictionary] = []
var vests := Vests.new()


func info(uid:int) -> Dictionary:
	if not owners.has(uid):return {}
	var card := catalog[owners[uid]]
	card.comment = "Сейчас отставлю лопату." if cover>.108 else "Сейчас отставлю щётку."
	return card


func build(p) -> void:
	reset()
	owners.clear()
	catalog.clear()
	locations.clear()
	work.clear()
	vests.open(p.models)
	for i in SITES.size():
		var s:Array = SITES[i]
		var face:Vector2 = s[2].normalized()
		var a = p.neighbour(s[1],face,"keeper",s[3],s[4],.089+.053*(i%5))
		a.voice = s[5]
		owners[a.uid] = i
		work[a.uid] = Pose.new(i,p.models.heights[a.kind])
		catalog.append({"index":i,"uid":a.uid,"position":s[1],"title":s[0],"name":s[6],"kind":s[3],"dye":s[4],"voice":s[5]})


func reserved(q:Vector2) -> bool:
	for centre:Vector2 in locations.values():
		if centre.distance_squared_to(q)<.89:return true
	return false


func check(p,a) -> bool:
	if not owners.has(a.uid):return false
	if locations.has(a.uid):return true
	var index:int = owners[a.uid]
	var s:Array = SITES[index]
	var pose:Pose = work[a.uid]
	var scale:float = pose.height*a.size
	var center:Vector2 = s[1]
	var facing:Vector2 = s[2].normalized()
	# Resolve the final ground shader's paving and winter banks before doing
	# expensive collisions. A flat patch of pavers beats a nearby grass verge.
	var options := []
	for i in 89:
		var q := center
		if i:q+=Vector2.from_angle(2.399963*i+index*.8)*(.831*sqrt(float(i)))
		var paving:Color = p.player.world.on(q.x,q.y)
		if paving.r>.24 or maxf(paving.g,paving.b)<.24:continue
		var sole := sites.sample(index,q-center)
		if sole.x<.18:continue
		for turn:float in [.0,PI,.921,-.921]:
			var f := facing.rotated(turn)
			var r := f.orthogonal()
			var middle := q+f*scale*.861
			var path:Color = p.player.world.on(middle.x,middle.y)
			if path.r>.21 or maxf(path.g,path.b)<.19:continue
			var area := sites.sample(index,middle-center)
			if area.x<.24:continue
			var hi := sites.sample(index,middle-center+r*.39*scale)
			var lo := sites.sample(index,middle-center-r*.39*scale)
			var bank := maxf(absf(hi.y-lo.y),absf(area.y-sole.y))
			var score := 1.5*area.x+sole.x+.67*(hi.x+lo.x)-area.y-3.1*bank-.062*sqrt(float(i))-.019*absf(turn)
			var depth := area.y*.5+(hi.y+lo.y)*.25
			var rise := Vector2((hi.y-lo.y)/(.78*scale),(depth-sole.y)/(.861*scale))
			options.append([score,q,f,sole.y,rise.limit_length(.087)])
	options.sort_custom(func(x,y):return x[0]>y[0])
	for item:Array in options:
		var q:Vector2 = item[1]
		var f:Vector2 = item[2]
		var r := f.orthogonal()
		var middle := q+f*scale*.861
		if not p.scenes.room(p,q,a) or not p.scenes.room(p,middle,a):continue
		var h:float = p.height(q)
		var sy:float = (p.height(q+f*scale)-h)/scale
		var sx:float = (p.height(q+r*scale*.37)-p.height(q-r*scale*.37))/(scale*.74)
		if absf(sy)>.067 or absf(sx)>.059:continue
		var ok := true
		for test:Vector2 in CLEAR:
			var pos := q+(f*test.y+r*test.x)*scale
			var level := h+(test.x*sx+test.y*sy)*scale
			if absf(p.height(pos)-level)>.029 or not p.passable(pos,h) or p.scenes.covers(p.scenes.paths,pos) or p.scenes.covers(p.scenes.roads,pos):
				ok = false
				break
		if not ok:continue
		pose.stand(h,maxf(.0,item[3]-.009),Vector2(sx,sy),item[4],-.006/scale)
		a.anchor = q
		a.xz = q
		a.entrance = q
		a.y = pose.grade(cover)
		a.facing = f
		a.target_place = middle
		a.home = atan2(f.x,f.y)
		a.look = a.home
		catalog[index].position = q
		locations[a.uid] = middle
		return true
	return false


func update(p,a,dt:float) -> void:
	a.pace = .0
	a.run = .0
	a.look = a.home
	var pose:Pose = work[a.uid]
	pose.season(cover)
	var person:Vector2 = Vector2(p.player.position.x,p.player.position.z)
	var close:bool = person.distance_squared_to(a.target_place)<.91 and absf(p.player.position.y-a.y)<2.4
	pose.advance(a,dt,close)


func draw(p,a,style:Dictionary,distance_squared:float,dt:float) -> void:
	if not locations.has(a.uid):return
	var pose:Pose = work[a.uid]
	pose.season(cover)
	# The grade still sets the tool slope. The feet follow the actual,
	# already sampled surface, which can include a separate paving slab.
	pose.grade(cover)
	var kit:Kit = active.get(a.uid)
	if not kit:
		kit = Kit.new()
		p.models.root.add_child(kit)
		var at := Vector3(a.xz.x,a.y+.006,a.xz.y)
		kit.build(Transform3D(Basis(Vector3.UP,a.home).scaled(Vector3.ONE*pose.height*a.size),at),p.models,a)
		active[a.uid] = kit
	kit.position.y = a.y+.006
	if distance_squared>=1600.:pose.advance(a,dt)
	# Turn the shoulders towards the speaker only as the tool comes in.
	# Turning first would pull the far hand off the shaft at full reach.
	var swivel := .12*pose.attention
	a.body_yaw = clampf(a.body_yaw,-swivel,swivel)
	pose.motion(style,a.body_yaw)
	kit.offer(style,a.body_yaw,distance_squared)


func finish() -> void:
	# models.show() must already have assigned this frame's visible slots.
	for uid in active.keys():
		var kit:Kit = active[uid]
		if not kit.seen:
			kit.queue_free()
			active.erase(uid)
		else:kit.attach(work[uid],vests)


func reset() -> void:
	for kit:Kit in active.values():
		if is_instance_valid(kit):kit.queue_free()
	active.clear()
	for pose:Pose in work.values():
		pose.interruption = .0
		pose.attention = .0
