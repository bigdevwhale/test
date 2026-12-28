extends RefCounted
## A small collection made out of the player's own F2 photographs. It never
## takes a picture automatically or uses a photo from outside the game.
const Atlas=preload("res://game/atlas.gd")
const SUBJECTS:=[
	["family","Всей семьёй","Колесо обозрения","Поймайте в кадр взрослого и ребёнка на прогулке. Подойдут и родители с коляской."],
	["couple","Вдвоём","Аллея Нефтяников","Поищите пару на широкой аллее. Попробуйте снять обоих в тот момент, когда они возьмутся за руки."],
	["dog","На поводке","Автодром","Объектив пониже! Во время прогулки собака отвлекается на запахи. Можно позвать её клавишей V."],
	["cat","Кошачьи дела","Двор на Осипенко","Загляните во двор за качелями. Кошки любят сидеть возле скамеек и задерживаться у деревьев."],
	["run","Утренний круг","Аллея Нефтяников","Бегунов больше по утрам и перед закатом. Попробуйте поймать в кадр длинный шаг."],
	["bike","Велопрогулка","Автодром","В тёплую погоду по дорожкам парка ездят велосипедисты. Оставьте в кадре место впереди велосипеда."],
	["ball","Передача","Двор на Осипенко","Найдите игроков с мячом. Встаньте рядом, чтобы попасть в игру, или дождитесь паса и сделайте снимок."],
	["skate","На доске","Скейт-парк","В сухой летний день найдите скейтера у бетонной чаши. С трибун видно всю траекторию прыжка."],
	["angler","Тихий берег","Рыбацкий настил","У воды найдите рыбака с удочкой. Зимой у берега можно увидеть и тех, кто рыбачит у лунки."],
	["market","Из рук в руки","Торговые ряды","Загляните на рынок днём. Снимите продавца или покупателя у прилавка. У колеса обозрения продают сладкую вату."],
	["paint","За мольбертом","Маяк","У воды в ясный день можно встретить художника. Отойдите вбок, чтобы вместе с ним в кадр попал и холст."],
	["book","За чтением","Аллея Нефтяников","В сухую погоду поищите читателей на скамейках. Они иногда поднимают голову и переворачивают страницы."],
	["wait","В ожидании рейса","Остановка автобуса № 5","Утром и днём поищите пассажиров на остановке. Если повезёт, застанете прибытие автобуса № 5."],
	["rain","Под зонтом","Вход в парк Горького","Дождитесь дождя или смените погоду в меню. Найдите человека с раскрытым зонтом."],
	["keeper","Чистый город","Двор на Осипенко","Приходите утром. Дворников можно встретить на площадях, набережной и возле домов."],
	["cross","На зебре","Переход","Встаньте у тротуара и дождитесь пешехода на переходе. Не выходите на проезжую часть ради кадра."],
	["chess","Ваш ход","Шахматный павильон","В ясный день загляните под мозаичный навес у Нижнего пруда. Встаньте сбоку от стола и дождитесь хода."],
	["fetch","За мячом","Лужайка","Найдите собаку, которая играет с хозяином без поводка. Позовите её клавишей V, и она принесёт вам мяч."],
	["chat","За разговором","Аллея Нефтяников","Поищите двух друзей, остановившихся поговорить на обочине дорожки. В кадре должны быть оба."],
	["exercise","Разминка","Двор на Осипенко","Пройдите утром через жилые дворы. Рядом с уличными тренажёрами можно увидеть тех, кто вышел на зарядку."],
	["camera","Другой ракурс","Аллея Нефтяников","У фонтана или на аллее найдите человека со смартфоном. Попробуйте снять его, пока он сам делает фотографию."],
	["snow","После снегопада","Двор на Осипенко","Выберите в меню снежную зиму, затем утром загляните во двор. Дождитесь, пока дворник соберёт снег лопатой."],
	["boarding","На ступеньках","Остановка автобуса № 5","Займите место напротив дверей автобуса. В кадре должен быть пассажир, который заходит или выходит."],
	["wave","Привет!","Аллея Нефтяников","Подойдите к прохожему, нажмите V и сделайте снимок, пока вам отвечают. Подходит и взмах рукой, и кивок."],
	["guitar","Музыка на улице","Уличный концерт","Летом в ясный день после 9:30 поищите гитариста на набережной или на площади. Подойдите ближе и нажмите V, чтобы поаплодировать."],
	["pigeons","Голубиная стая","Голуби у площади","В сухую погоду днём подойдите к стайке без спешки. Нажмите V, чтобы рассыпать зерно. Попробуйте снять взлёт."],
	["shadow","В свете фонаря","Аллея Нефтяников","После заката отойдите от фонаря на три метра. Встаньте к нему спиной и опустите камеру так, чтобы в центре кадра была ваша тень."]]
const DIRECTORY:="user://city_photos/"
var game
var progress:Dictionary={}
var recent:=-1
var until:=.0
var posing_uid:=0
var framed_for:=.0
var cooldown:={}
var latest:Texture2D
var last_frame:=""

func setup(g)->void:
	game=g
	for row in SUBJECTS:
		var id:String=row[0]
		var item=g.photo_notes.get(id)
		if not item is Dictionary or not item.get("where") is String:continue
		if not (item.get("x") is float or item.get("x") is int):continue
		if not (item.get("z") is float or item.get("z") is int):continue
		var point:=Vector2(item.x,item.z)
		if not Rect2(-3070.,-1820.,8340.,6940.).has_point(point):continue
		if FileAccess.file_exists(DIRECTORY+id+".jpg"):
			progress[id]={"where":str(item.where).left(80),"time":str(item.get("time","")).left(5),"x":point.x,"z":point.y}

func reset()->void:
	posing_uid=0
	framed_for=.0
	recent=-1

# Leave room for both people and their approach. A map jump to this pin
# should put the visitor in front of the scene, facing the subject.
func viewpoint(target:Vector2,face:Vector2,title:String,actors:=[],radius:=3.86)->Dictionary:
	var p=game.people
	for offset:float in [.0,.71,-.71,1.42,-1.42,2.13,-2.13,PI]:
		var at:=target+face.rotated(offset)*radius
		var y:float=p.height(at)
		if not p.passable(at,y) or p.scenes.covers(p.scenes.roads,at):continue
		if absf(y-p.height(target))>.87:continue
		var eye:=Vector3(at.x,y+1.62,at.y)
		var clear:=true
		for a in actors:
			var nearest:=Geometry2D.get_closest_point_to_segment(at,a.anchor,a.entrance)
			if nearest.distance_squared_to(at)<2.78 or not p.social.clear_path(eye,Vector3(a.anchor.x,a.y+1.23,a.anchor.y)):
				clear=false
				break
		if clear and p.social.clear_path(eye,Vector3(target.x,p.height(target)+1.16,target.y)):
			return {"title":title,"point":at,"sight":target}
	return {}

func moving_subject(here:Vector2,id:String,title:String)->Dictionary:
	# A landmark alone can be hundreds of metres from the next jogger.
	# Look up real walkers when opening the hint. Give them room to pass.
	var p=game.people
	var choices:=[]
	var seen:={}
	var rain:float=p.models.rain
	if id=="rain" and rain<.065:rain=.43
	var hour:float=game.sky.hour
	if hour<6.8 or hour>20.2:hour=8.43 if id=="run" else 14.13
	var density:float=p.routine.street_density(maxi(1,p.level),hour,.0,p.models.winter)
	for entries in p.grid.values():
		for a in entries:
			if a.uid in seen:continue
			seen[a.uid]=true
			if id=="run":
				if a.role!="run":continue
			elif a.role not in ["walk","family","commute","couple","camera"] or a.partner_side!=0 or not p.models.wants_umbrella(a.kind,a.dye,rain):continue
			var lead=a.lead if a.lead else a
			var rate:float=p.routine.attendance(lead,hour,rain,p.models.winter)
			if lead.priority>density*rate or p.near_vehicle(a):continue
			choices.append(a)
	choices.sort_custom(func(a,b)->bool:return here.distance_squared_to(a.xz)<here.distance_squared_to(b.xz))
	for a in choices:
		var view:=viewpoint(a.xz,a.facing.rotated(.57),title,[],5.16)
		if not view.is_empty():return view
	return {}

func site(i:int)->Dictionary:
	var row:Array=SUBJECTS[i]
	var title:String=row[2]
	var p=game.people
	var here:=Town.v2(game.walker.position)
	var nearest:=Vector2.INF
	if row[0]=="shadow":
		return {"title":title,"point":Vector2(288.093,298.792),"sight":Vector2(290.61,298.953)}
	if row[0] in ["run","rain"]:
		var pin:=moving_subject(here,row[0],row[1])
		if not pin.is_empty():return pin
	if row[0]=="pigeons":
		var best:={}
		for flock in p.feeding.sites:
			if here.distance_squared_to(flock.center)>=here.distance_squared_to(nearest):continue
			var goal:=viewpoint(flock.center,flock.actor.facing,"Голуби · "+p.feeding.SITES[flock.index][0],[],3.02)
			if goal.is_empty():continue
			best=goal
			nearest=flock.center
		if not best.is_empty():return best
	if row[0]=="guitar":
		var chosen:Array=[]
		for group in p.buskers.SITES:
			if chosen.is_empty() or here.distance_squared_to(group[1])<here.distance_squared_to(chosen[1]):chosen=group
		if not chosen.is_empty():
			var target:Vector2=chosen[1]
			var face:Vector2=chosen[2]
			return {"title":"Гитара · "+chosen[0],"point":target+face*3.78,"sight":target}
	if row[0]=="bike":
		# Two cycle paths meet north of the fairground. Leave the rider
		# some runway towards the camera, on a path beside the play area.
		return {"title":"Велопрогулка в парке","point":Vector2(62.1,-303.4),"sight":Vector2(53.71,-299.1)}
	if row[0]=="cat":
		return {"title":"Двор на Осипенко","point":Vector2(5.96,43.32),"sight":Vector2(3.,40.)}
	if row[0]=="chess":return {"title":title,"point":Vector2(620.7,108.28),"sight":Vector2(624.,113.)}
	if row[0]=="fetch":
		var player:=Vector2.INF
		for field in p.fetch.games:
			if field.state<0:continue
			if field.center.distance_squared_to(here)<nearest.distance_squared_to(here):
				nearest=field.center
				player=field.owner
		if nearest.is_finite():return {"title":"Игра с собакой","point":nearest,"sight":player}
	if row[0] in ["chat","exercise","camera","book"]:
		var jobs:Array={"chat":["talk"],"exercise":["exercise"],"camera":["photo","selfie"],"book":["read"]}[row[0]]
		var choices:=[]
		for corner in p.corners.values():
			for a in corner:
				if a.state<0 or a.joint_order==1 or a.activity not in jobs:continue
				# Prefer a scene present even at the lower population setting.
				if a.priority>(.56 if row[0]=="exercise" else .662):continue
				choices.append(a)
		choices.sort_custom(func(a,b)->bool:return here.distance_squared_to(a.anchor)<here.distance_squared_to(b.anchor))
		for a in choices:
			if not p.check_site(a):continue
			var focus:Vector2=a.anchor
			var direction:=Vector2(sin(a.home),cos(a.home))
			var group:=[a]
			if a.other:
				focus=a.anchor.lerp(a.other.anchor,.5)
				direction=a.anchor.direction_to(a.other.anchor).orthogonal()
				group.append(a.other)
			var view:=viewpoint(focus,direction,row[1],group)
			if not view.is_empty():return view
	if row[0] in ["wait","boarding"]:
		var stop:=.0
		for distance:float in p.transit.stops:
			var q:Vector2=p.transit.stops[distance]
			if q.distance_squared_to(here)<nearest.distance_squared_to(here):
				stop=distance
				nearest=q
		if nearest.is_finite():
			var trip=game.walker.town.streets.line.trip
			var along:Vector2=trip.heading(stop)
			for offset:float in [6.8,-6.8,5.25,-5.25,4.2,-4.2]:
				var at:=nearest+along*offset-along.orthogonal()*.31
				if not p.passable(at,p.height(at)) or p.scenes.covers(p.scenes.roads,at):continue
				var focus:Vector2=trip.point(stop) if row[0]=="boarding" else nearest
				return {"title":"Остановка автобуса № 5","point":at,"sight":focus}
			return {"title":"Остановка автобуса № 5","point":nearest}
	if row[0]=="cross":
		var locations:=[]
		for spot in p.crosswalks.spots:
			if spot.state<0 or spot.agents.is_empty() or spot.agents[0].a.priority>.67:continue
			locations.append(spot)
		locations.sort_custom(func(a,b)->bool:return here.distance_squared_to(a.center)<here.distance_squared_to(b.center))
		for spot in locations:
			if not p.crosswalks.inspect(p,spot):continue
			for side:float in [1.,-1.]:
				var q:Vector2=spot.center+spot.across*(spot.edge+1.48)*side+spot.axis*2.94
				if p.passable(q,p.height(q)) and not p.scenes.covers(p.scenes.roads,q):
					return {"title":"Пешеходный переход","point":q,"sight":spot.center}
	if row[0] in ["keeper","snow"]:
		var crew:Array=p.keepers.SITES.duplicate()
		crew.sort_custom(func(a,b)->bool:return here.distance_squared_to(a[1])<here.distance_squared_to(b[1]))
		for where in crew:
			var view:=viewpoint(where[1],where[2],"Работа во дворе")
			if not view.is_empty():return view
	for item in Atlas.landmarks(game.world.d.spots):
		if item.title==title:return {"title":title,"point":item.point}
	return {"title":"Аллея Нефтяников","point":Vector2(291.96,299.04)}

func subject(a)->String:
	if a.role=="guitarist":return "guitar"
	if a.umbrella>.67 and (not progress.has("rain") or a.role=="walk"):return "rain"
	if a.greet_count>0 and a.greet_left>.14 and a.greet_mode in ["wave","nod"] and game.people.local_seconds-a.seen_at<2.1:
		if a.role not in ["painter","cross","keeper","chess","fetch","vendor","customer","ball"]:return "wave"
	if a.job in ["photo","selfie"]:return "camera"
	match a.role:
		"chess","exercise":return a.role
		"talk":
			if a.job in ["talk","listen"] and a.other and a.other.job in ["talk","listen"] and a.xz.distance_squared_to(a.other.xz)<6.31:
				return "chat"
		"keeper":
			var pose=game.people.keepers.work.get(a.uid)
			return "snow" if pose and pose.snow else "keeper"
		"stroller":return "family"
		"child","family","play":
			var peer=game.people.social.other(a)
			if peer and not peer.off and peer.xz.distance_squared_to(a.xz)<14.:return "family"
		"couple":return "couple"
		"run":
			if a.run>.15 or a.job=="stretch":return "run"
		"bike","skate","ball","angler","wait":return a.role
		"cross":
			if game.people.crosswalks.crossing(a.uid):return "cross"
		"painter":return "paint"
		"vendor","customer":return "market"
	if a.job=="read":return "book"
	return "rain" if a.umbrella>.67 else ""

func framed(cam:Camera3D,where:Vector3)->float:
	var offset:=where-cam.global_position
	if offset.length_squared()>17.*17. or offset.length_squared()<.22:return INF
	if offset.dot(-cam.global_basis.z)<.25:return INF
	var size:=cam.get_viewport().get_visible_rect().size
	var relative:=cam.unproject_position(where)/size
	if relative.x<.086 or relative.x>.914 or relative.y<.066 or relative.y>.929:return INF
	return relative.distance_squared_to(Vector2(.5,.46))+.0064*offset.length()

# Project the walker's chest from a real nearby light. Check both the
# illuminated line of sight and the view of the same patch of ground.
# A distant luminous bulb or a zero-opacity shadow does not count.
func silhouette(p,cam:Camera3D)->float:
	if game.sky.night<.49 or not game.personal_shadow.visible:return INF
	if not game.walker.seat.is_empty() or cam.global_basis.z.y<.23:return INF
	var origin:Vector3=game.personal_shadow.global_position
	var chest:=origin+Vector3.UP*1.29
	var best:=INF
	for lamp:OmniLight3D in game.town.lights:
		if not lamp.visible or not lamp.shadow_enabled or lamp.shadow_opacity<.42 or lamp.light_energy<1.6:continue
		var bulb:=lamp.global_position
		var ray:=chest-bulb
		if ray.y>-.9 or ray.length_squared()>105.:continue
		var floor_y:=origin.y
		var at:=origin
		for k in 2:
			at=chest+ray*((floor_y-chest.y)/ray.y)
			floor_y=p.visible_ground(Town.v2(at))
		if absf(floor_y-at.y)>.19 or at.distance_squared_to(origin)<1.17:continue
		if bulb.distance_to(at)>lamp.omni_range*.76:continue
		at.y=floor_y+.048
		var score:=framed(cam,at)
		if score>.094 or score>=best:continue
		if not p.social.clear_path(cam.global_position,at):continue
		if not p.social.clear_path(bulb.lerp(chest,.16),chest):continue
		best=score
	return best

func find(p,cam:Camera3D)->Dictionary:
	if game.outing.mode!="" or not game.walker.active:return {}
	var best:=silhouette(p,cam)
	var found:Dictionary={"id":"shadow","person":null} if best<INF else {}
	if p.level<=0:return found
	for a in p.visible_people:
		# People at the door also occur in the pedestrian contact list.
		# Do not score the same person twice as a waiting passenger.
		if a.off or a.role=="wait" and p.transit.owns(a):continue
		var id:=subject(a)
		if id=="":continue
		var head:Vector3=p.social.head(a)
		var score:=framed(cam,head-Vector3.UP*(.20 if a.young else .265))
		if score>=best or not cam.is_position_in_frustum(head):continue
		if not p.social.clear_path(cam.global_position,head):continue
		if id in ["couple","chat"] or id=="family" and a.role!="stroller":
			var partner=p.social.other(a)
			if not partner or partner.off or not cam.is_position_in_frustum(p.social.head(partner)):continue
			if not p.social.clear_path(cam.global_position,p.social.head(partner)):continue
		best=score
		found={"id":id,"person":a}
	# The passenger is only visible through the open door on these steps.
	# At the top of the stairs she is already inside the bus.
	if p.transit.doors_open:
		var eye:Vector3=p.transit.frame.affine_inverse()*cam.global_position
		for r in p.transit.riders:
			if r.stage not in ["up","down"] or not r.near or r.at.x>-.66:continue
			if eye.x> -1.245:continue
			# From the platform, the sight line must pass through the
			# opening, not through the side panel beside it.
			if r.at.x> -1.245:
				var portion:float=(-1.245-eye.x)/(r.at.x-eye.x)
				if absf(lerpf(eye.z,r.at.z,portion)-r.at.z)>.566:continue
			var head:Vector3=p.social.head(r.actor)
			var score:=framed(cam,head-Vector3.UP*.346)
			if score>=best or not cam.is_position_in_frustum(head):continue
			if not p.social.clear_path(cam.global_position,head,true):continue
			best=score
			found={"id":"boarding","person":r.actor}
	for flock in p.feeding.birds.groups:
		if not flock.visible:continue
		for bird in flock.birds:
			var score:=framed(cam,bird.position)
			if score>=best or bird.position.distance_squared_to(cam.global_position)>83.:continue
			if not p.social.clear_path(cam.global_position,bird.head):continue
			best=score
			found={"id":"pigeons","person":null}
	for group in [p.pets.cats,p.pets.dogs]:
		for pet in group.values():
			if not pet.model.body.is_visible_in_tree():continue
			var medium:Vector3=pet.model.body.global_position+Vector3.UP*(pet.model.scale*.76)
			var score:=framed(cam,medium)
			if score>=best or medium.distance_squared_to(cam.global_position)>92.:continue
			if not p.social.clear_path(cam.global_position,medium):continue
			best=score
			var id:="cat" if pet.model.cat else "dog"
			if p.fetch.active and id=="dog":
				for field in p.fetch.games:
					if field.pet==pet:
						id="fetch"
						break
			found={"id":id,"person":null}
	return found

func index_of(id:String)->int:
	for i in SUBJECTS.size():
		if SUBJECTS[i][0]==id:return i
	return -1

func observe(p,cam:Camera3D,permitted:bool,dt:float)->void:
	if recent>=0 and p.local_seconds>until:recent=-1
	var in_frame:=find(p,cam) if permitted and game.walker.zoom>.52 else {}
	var id:String=in_frame.get("id","")
	var i:=index_of(id)
	p.social.overlay.framing(SUBJECTS[i][1] if i>=0 else "",progress.has(id))
	var who=in_frame.get("person")
	if not who or who.young or who.role not in ["family","couple","play"]:
		posing_uid=0
		framed_for=.0
		return
	# Friends who just answered a greeting may notice a camera. They only
	# stop briefly, keep their companion and resume the original walk.
	if who.uid!=posing_uid:
		posing_uid=who.uid
		framed_for=.0
	framed_for+=dt
	if framed_for<.51 or who.greet_count<=0 or p.local_seconds-who.seen_at>36.:return
	if who.greet_left>.0 or who.speak_for>.0 or who.yielding>.0 or who.umbrella>.18:return
	if float(cooldown.get(who.uid,-1.))>p.local_seconds:return
	var aim:=Town.v2(cam.global_position)
	if who.xz.distance_to(aim)>7.8 or who.facing.dot(who.xz.direction_to(aim))<-.24:return
	var peer=p.social.other(who)
	if not peer or peer.off or peer.xz.distance_to(who.xz)>2.38:return
	for actor in [who,peer]:
		actor.react("wave" if actor==peer and not actor.young else "nod",2.32,aim,1.98)
		cooldown[actor.uid]=p.local_seconds+21.

func save(subject_info:Dictionary,shot:Image,point:Vector2,hour:float)->String:
	var id:String=subject_info.get("id","")
	var i:=index_of(id)
	if i<0 or shot==null or shot.is_empty():return ""
	var picture:Image=shot.duplicate()
	if picture.get_width()>1280:
		picture.resize(1280,maxi(1,roundi(1280.*picture.get_height()/picture.get_width())),Image.INTERPOLATE_LANCZOS)
	# In automated visits keep only a preview in RAM, never touch the album.
	if game.tour.is_empty():
		if DirAccess.make_dir_recursive_absolute(DIRECTORY)!=OK:return ""
		if picture.save_jpg(DIRECTORY+id+".jpg",.92)!=OK:return ""
	var title:="Лениногорск"
	var dist:=320.
	for row in Atlas.PLACES:
		var d:=point.distance_to(Vector2(row[1],row[2]))
		if d<dist:
			dist=d
			title=row[0]
	for b in game.world.d.spots:
		var d:=point.distance_to(Vector2(b.x,b.z))
		if d<dist:
			dist=d
			title=b.name
	var minutes:=posmod(roundi(hour*60.),1440)
	progress[id]={"x":point.x,"z":point.y,"time":"%02d:%02d"%[minutes/60,minutes%60],"where":title}
	last_frame=id
	latest=ImageTexture.create_from_image(picture)
	recent=i
	until=game.people.local_seconds+16.
	game.people.social.show_sketch=-1
	game.store()
	return SUBJECTS[i][1]

func photo(i:int)->Texture2D:
	var id:String=SUBJECTS[i][0]
	if not progress.has(id):return null
	if id==last_frame and latest:return latest
	if not game.tour.is_empty():return null
	var path:=DIRECTORY+id+".jpg"
	if not FileAccess.file_exists(path):return null
	var img:=Image.load_from_file(path)
	if not img or img.is_empty():return null
	return ImageTexture.create_from_image(img)
