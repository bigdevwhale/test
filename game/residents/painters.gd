extends RefCounted
## Seven sketching spots. The atlas names are also stable keys for the album.
const FILES:=["wheel","beacon","pump","pavilion","ikhlas","trinity","station"]
const Pose=preload("res://game/residents/painter_pose.gd")
const Stand=preload("res://game/residents/painter_stand.gd")
# Title, search centre, landmark, person, dye, voice, name, comment, sight line.
const SITES:=[
	["Колесо обозрения",Vector2(7.21,-202.36),Vector2(-.71,-211.64),22,7,"lena","Лена",
		"Выбрали кабинку? Пока она обойдёт круг, я успею положить все тени.",.423],
	["Маяк",Vector2(591.74,84.67),Vector2(593.,66.),14,3,"timur","Равиль",
		"Посмотрите на воду. А отражение всё время куда-то плывёт.",.184],
	["Станок-качалка",Vector2(517.62,155.46),Vector2(523.86,160.97),1,5,"timur","Илья",
		"Вот этот жёлтый я замешивал три раза. Чуть солнце вышло — и опять другой.",.159],
	["Беседка на аллее",Vector2(16.48,596.29),Vector2(30.42,585.41),9,11,"nina","Нина",
		"С утра здесь кружево на земле. Это решётка отбрасывает тень.",.047],
	["Мечеть Ихлас",Vector2(1017.18,-127.43),Vector2(1024.76,-159.02),18,12,"anna","Альфия",
		"Видите синеву на куполе? А в тени я добавляю туда каплю лилового.",.236],
	["Свято-Троицкий храм",Vector2(2198.92,518.86),Vector2(2181.32,490.94),3,9,"timur","Виктор",
		"Купола здесь серебристые. Сегодня они взяли цвет прямо у облаков.",.294],
	["Станция Письмянка",Vector2(80.37,3884.39),Vector2(70.56,3904.01),20,13,"lida","Лида",
		"Мой дед встречал нас у большого окна. Поэтому я начинаю с него.",.124]]
var catalog:Array[Dictionary]=[]
var owners:={}
var active:={}
var work:={}
var easels:={}

func entry(i:int)->Dictionary:
	var s:Array=SITES[i]
	return {"index":i,"title":s[0],"name":s[6],"comment":s[7],"kind":s[3],"dye":s[4],"voice":s[5],
		"position":s[1],"uid":-1,"texture":null}

func info(uid:int)->Dictionary:
	return info_at(owners[uid]) if owners.has(uid) else {}

func info_at(index:int)->Dictionary:
	if index<0 or index>=SITES.size():return {}
	while catalog.size()<=index:catalog.append(entry(catalog.size()))
	var card:=catalog[index]
	if not card.texture:
		var path:String="res://tex/painters/"+FILES[index]+".png"
		if ResourceLoader.exists(path):card.texture=load(path)
		elif FileAccess.file_exists(path):
			# Direct headless tests before the first editor import.
			var image:=Image.load_from_file(path)
			if image and not image.is_empty():
				image.generate_mipmaps()
				card.texture=ImageTexture.create_from_image(image)
	return card

func build(p)->void:
	reset()
	catalog.clear()
	owners.clear()
	work.clear()
	easels.clear()
	for i in SITES.size():
		var s:Array=SITES[i]
		var point:Vector2=s[1]
		var facing:=point.direction_to(s[2]).rotated(.249)
		var a=p.neighbour(point,facing,"painter",s[3],s[4],.109+.025*(i%4))
		if i==2:a.beat=.856
		a.voice=s[5]
		owners[a.uid]=i
		var card:=entry(i)
		card.uid=a.uid
		catalog.append(card)
		work[a.uid]=Pose.new(i,p.models.heights[a.kind],s[8])

static func planar(fwd:Vector2,x:float,z:float)->Vector2:
	return fwd.orthogonal()*x+fwd*z

func check(p,a)->bool:
	if not owners.has(a.uid):return false
	var index:int=owners[a.uid]
	var s:Array=SITES[index]
	var pose:Pose=work[a.uid]
	var scale:float=pose.height*a.size
	var center:Vector2=s[1]
	var landmark:Vector2=s[2]
	var sight:=center.direction_to(landmark)
	# Search around the marked view. Keep the entrance, desks, walking lanes,
	# kneeling anglers and the approach from the map marker clear.
	for i in 69:
		var q:=center
		if i>0:q+=Vector2.from_angle(2.399963*i+index*.93)*(.83*sqrt(float(i)))
		var delta:=q.direction_to(landmark)
		if delta.dot(sight)<.817 or q.distance_squared_to(landmark)<31.:continue
		if not p.scenes.room(p,q,a):continue
		var y:float=p.height(q)
		var facing:=delta.rotated(.249)
		var board:=q+planar(facing,Pose.CENTRE.x,Pose.CENTRE.z)*scale
		var rear:=q+planar(facing,-.337,.936)*scale
		if not p.scenes.room(p,board,a) or not p.scenes.room(p,rear,a):continue
		if not p.passable(q-facing*.495,y) or not p.passable(q+facing.orthogonal()*.573,y):continue
		var ok:=true
		for j in Pose.FEET.size():
			var foot:Vector3=Pose.FEET[j]
			var at:=q+planar(facing,foot.x,foot.z)*scale
			var level:float=p.height(at)
			if absf(level-y)>.119 or not p.passable(at,y) or p.scenes.covers(p.scenes.paths,at) or p.scenes.covers(p.scenes.roads,at):
				ok=false
				break
			pose.foot_y[j]=(level-y-.006)/scale
		if not ok:continue
		a.anchor=q
		a.xz=q
		a.entrance=q
		a.y=y
		a.facing=facing
		a.target_place=landmark
		a.home=atan2(facing.x,facing.y)
		a.look=a.home
		catalog[index].position=q
		easels[a.uid]=[board,rear]
		return true
	return false

func reserved(q:Vector2)->bool:
	for uid in easels:
		var middle:Vector2=easels[uid][0]
		if q.distance_squared_to(middle)<1.19:return true
	return false

func push(q:Vector2)->Vector2:
	for uid in active:
		var footprint:Array=easels[uid]
		var middle:Vector2=footprint[0]
		if q.distance_squared_to(middle)>1.21:continue
		var closest:=Geometry2D.get_closest_point_to_segment(q,middle,footprint[1])
		var offset:=q-closest
		if offset.length_squared()<.347:
			if offset.length_squared()<.000001:offset=Vector2.RIGHT
			q=closest+offset.normalized()*.59
	return q

func update(_p,a,dt:float)->void:
	a.pace=.0
	a.run=.0
	a.look=a.home
	var pose:Pose=work.get(a.uid)
	if pose:pose.advance(a,dt)

func draw(p,a,style:Dictionary,distance_squared:float,dt:float)->void:
	if not easels.has(a.uid):return
	var pose:Pose=work[a.uid]
	var kit:Stand=active.get(a.uid)
	if not kit:
		kit=Stand.new()
		p.models.root.add_child(kit)
		var at:=Vector3(a.xz.x,a.y+.006,a.xz.y)
		kit.build(Transform3D(Basis(Vector3.UP,a.home).scaled(Vector3.ONE*pose.height*a.size),at),pose,info(a.uid).texture)
		active[a.uid]=kit
	if distance_squared>=1600.:pose.advance(a,dt)
	a.body_yaw=clampf(a.body_yaw,-.37,.37)
	pose.motion(style,a.body_yaw)
	kit.offer(style,pose,a.body_yaw,distance_squared)

func finish()->void:
	for uid in active.keys():
		var kit:Stand=active[uid]
		if not kit.seen:
			kit.queue_free()
			active.erase(uid)
		else:kit.attach(work[uid])

func reset()->void:
	for kit:Stand in active.values():
		if is_instance_valid(kit):kit.queue_free()
	active.clear()
	for pose:Pose in work.values():pose.interruption=.0
