extends RefCounted
## Directions are bearings to real places in the existing atlas, never a
## straight-line walking route. A remembered tip can be reopened on the map.
const Atlas=preload("res://game/atlas.gd")
const SUGGESTIONS:={
	"Белая ротонда":["У развилки есть лестница к белой ротонде. Сверху весь пруд как на ладони.","photo"],
	"Чёрная ротонда":["Если высоты не боитесь, заберитесь на чёрную ротонду. Вот там вид!","run"],
	"Монумент нефти":["Пройдитесь вдоль клумб на аллее. В самом конце увидите монумент нефти.","walk"],
	"Аллея Нефтяников":["На аллее лучше всего идти по центральной дорожке.","run"],
	"Мозаика":["У пруда есть мозаика. Издалека и не разглядишь, надо поближе подойти.","photo"],
	"Маяк":["А вы маяк на берегу видели? У меня там любимое место для фотографий.","photo"],
	"Шахматный павильон":["На набережной поищите большие шахматы. Мы с внуком к ним каждый раз заходим.","play"],
	"Площадка с осьминогом":["Мы с детьми к осьминогу ходим. Он прямо на берегу, рядом с шахматами.","play"],
	"Сухой фонтан":["Видели сухой фонтан на набережной? Это возле лодочной станции.","family"],
	"Пирс на Большом пруду":["На Большом пруду есть пирс. Я обычно там с удочкой сижу.","rest"],
	"Лодочная станция":["Спуститесь к лодочной станции. Оттуда хорошо видно противоположный берег.","walk"],
	"Верхний пруд":["Да до Верхнего пруда и пешком недалеко. А там на берегу отдохнёте.","leash"],
	"Мостик к памятнику Горькому":["У маленького пруда есть мостик. Перейдёте на другую сторону и попадёте в парк.","couple"],
	"Маленький пруд у Осипенко":["За деревьями на Осипенко есть маленький пруд. С мостика его видно.","leash"],
	"Колесо обозрения":["С колеса весь парк видно. Подойдите к входу, там можно сесть в кабинку.","couple"],
	"Взлёт":["За деревьями в парке есть цепочная карусель. Вы на ней катались?","play"],
	"Деревянный городок":["А вы уже были в деревянном городке? Поднимайтесь от колеса по аллее.","family"],
	"Спортивная площадка в лесопарке":["Мы после пробежки к турникам идём. Они рядом с деревянным городком.","run"],
	"Двор на Осипенко":["Загляните во двор на Осипенко. Там хорошо отдохнуть на скамейке у площадки.","family"],
	"Развилка у Белой ротонды":["Хотите к ротонде? Там у спорткомплекса развилка, от неё и начинается подъём.","run"],
	"Фонтан Балерины":["У фонтана с балериной есть лавочки. Там фотографии как открытки получаются.","photo"],
	"Памятник Тукаю":["Хотите немного тишины? Пройдите по аллее до памятника Тукаю.","read"],
	"Дворец культуры":["На площади развернитесь к Дворцу культуры. Фасад лучше видно, если отойти подальше.","photo"],
	"Центральный рынок":["На Гагарина есть рынок. Заодно загляните в торговые ряды неподалёку.","bag"],
	"Монумент «Время»":["А вы большие часы на набережной видели? Я там весь механизм разглядывал.","watch"],
	"Аллея почётных нефтяников":["Погуляйте по аллее почётных нефтяников и посмотрите на фонтаны.","walk"],
	"Обелиск Славы":["По аллее Славы можно пройти до самого обелиска.","walk"],
	"Аллея Героев":["На аллею Героев сходите. Мы туда обычно пешком идём.","walk"],
	"Мостик через Камышлу":["Мне нравится мостик через Камышлу. Там остановишься и слышно ручей.","couple"],
	"Качели у ручья":["Там у ручья качели есть.","play"],
	"Павильон у воды":["На нижнем пруду есть павильон у самой воды. Я там иногда читаю.","read"],
	"Лыжные трамплины":["Вы на Лыжной трамплины видели? Снизу они вообще огромные.","run"],
	"Родник Пушка":["До родника Пушка прогуляйтесь. Только там спуск, смотрите под ноги.","leash"],
	"Прогулка у ручья":["У ручья есть маленький мост. Мы с собакой любим там гулять.","leash"],
	"Рыбацкий настил":["Я с удочкой хожу на настил у стадиона.","rest"],
	"Скейт-парк":["Если будете у прудов на Лыжной, загляните в скейт-парк. Какие там виражи!","run"],
	"Набережная у санатория":["У санатория есть дорожка вдоль воды. На велосипеде там одно удовольствие.","run"],
	"Аллея Буровиков":["Знаете аллею Буровиков на Менделеева? Оттуда до пруда рукой подать.","couple"],
	"Утки на Куйбышева":["На Куйбышева есть пруд. Присядьте на берегу, может, увидите уток.","family"],
	"Трибуны в Юбилейном":["В Юбилейном парке есть сцена. Поднимитесь на самый верхний ряд, оттуда всё видно.","photo"],
	"Игровая площадка в Юбилейном":["В Юбилейном есть ещё одна площадка. Заходили туда с детьми?","play"],
	"Стела «1955»":["На Чайковского стоит стела с большими цифрами. Я по ней сразу город узнаю.","photo"],
	"Ледовый дворец Нефтяник":["Если пойдёте по Чайковского, обратите внимание на Ледовый дворец.","exercise"],
	"Станция Письмянка":["На юге города есть станция Письмянка. А дальше переход над путями.","wait"],
	"Переход над путями":["У станции поднимитесь на переход. Сверху хорошо видно, как расходятся пути.","photo"],
	"Стела на въезде":["Будете выезжать из города, посмотрите на стелу у дороги.","commute"]
}
var points:Dictionary={}
var spoken:Dictionary={}
var saved:Dictionary={}
var active:=""
var track:=Vector2.INF
var pin:=false
var sight:=Vector2.INF
const LANDMARK_RADIUS:=14.
var radius:=LANDMARK_RADIUS

func setup(world,progress:Dictionary)->void:
	for place:Dictionary in Atlas.landmarks(world.d.spots):
		if place.title in SUGGESTIONS:points[place.title]=place.point
	for key:String in progress:
		if points.has(key) and progress[key] is bool:saved[key]=progress[key]

func recordings(lines:Dictionary)->void:
	# Match by the actual sentence, not by dictionary position. A wording
	# change must never cause a neighbour to describe a different place.
	var lookup:={}
	for key:String in points:lookup[SUGGESTIONS[key][0]]=key
	for voice:String in lines:
		var list:={}
		for key:String in lines[voice]:
			if not key.begins_with("tip"):continue
			var sentence:String=lines[voice][key][0]
			if lookup.has(sentence):list[lookup[sentence]]=key
		if not list.is_empty():spoken[voice]=list

func cue(voice:String,key:String)->String:
	return spoken.get(voice,{}).get(key,"ask")

func suggest(p:Vector2,who)->String:
	var best:=INF
	var chosen:=""
	var recorded:Dictionary=spoken.get(who.voice,{})
	for key:String in points:
		if key=="Монумент «Время»" and who.voice not in ["timur","youth"]:continue
		if key=="Шахматный павильон" and who.kind not in [4,9,10,14,21]:continue
		var q:Vector2=points[key]
		var distance:=q.distance_to(p)
		if distance<56. or key==active:continue
		var role:String=SUGGESTIONS[key][1]
		var interest:float=1. if who.role==role else (.67 if role=="photo" and who.role in ["camera","selfie"] else .0)
		if who.role=="angler" and role=="rest":interest=1.
		var walk:=p.direction_to(q)
		var same_side:=walk.dot(who.physical_face())
		var varied:=fposmod((who.uid+1)*.9243+float(abs(key.hash())%641)/641.+saved.size()*.61,1.)
		var score:float=distance*(.92+varied*.63-.3*interest)+maxf(.0,-same_side)*275.+(1500. if saved.has(key) else .0)
		# Prefer a complete spoken recommendation in this person's voice
		# when it still makes sense locally. Do not send a walker across town
		# just to play a sound.
		if not recorded.is_empty() and not recorded.has(key):score+=389.
		if who.role=="angler" and role=="rest":score-=331.
		if distance>700.:score+=distance*.61
		if score<best:
			best=score
			chosen=key
	if chosen!="":
		if not saved.has(chosen):saved[chosen]=false
		follow(chosen)
	return chosen

func follow(key:String)->void:
	pin=false
	radius=LANDMARK_RADIUS
	sight=Vector2.INF
	active=key if points.has(key) and saved.has(key) else ""
	track=points.get(active,Vector2.INF)

func points_to(title:String,point:Vector2)->bool:
	return not active.is_empty() and active==title and track.distance_squared_to(point)<14.

func waypoint(title:String,point:Vector2,look_at:=Vector2.INF,arrival:=LANDMARK_RADIUS)->void:
	if title.is_empty() or not point.is_finite():return
	# A pin, even one on a landmark, is not a tip received from a person.
	# Keep the original marker when following a suggestion already on file.
	if not look_at.is_finite() and saved.has(title) and point.distance_squared_to(points[title])<12.25:
		follow(title)
		return
	pin=true
	active=title.left(96)
	track=point
	sight=look_at
	radius=clampf(arrival,1.,LANDMARK_RADIUS) if is_finite(arrival) else LANDMARK_RADIUS

func arrived(point:Vector2)->bool:
	return pin and point.distance_squared_to(track)<=radius*radius

func checkpoint()->Dictionary:
	if not pin:return {}
	var mark:={"title":active,"x":track.x,"z":track.y}
	if radius<LANDMARK_RADIUS:mark.radius=radius
	if sight.is_finite():
		mark.sx=sight.x
		mark.sz=sight.y
	return mark

func restore_pin(d:Dictionary)->void:
	if not d.get("title") is String:return
	if not (d.get("x") is float or d.get("x") is int):return
	if not (d.get("z") is float or d.get("z") is int):return
	var q:=Vector2(d.x,d.z)
	if not Rect2(-3070.,-1820.,8340.,6940.).has_point(q):return
	var look_at:=Vector2.INF
	if (d.get("sx") is float or d.get("sx") is int) and (d.get("sz") is float or d.get("sz") is int):
		var focus:=Vector2(d.sx,d.sz)
		if focus.distance_squared_to(q)<625.:look_at=focus
	var r=d.get("radius",LANDMARK_RADIUS)
	waypoint(d.title,q,look_at,float(r) if r is float or r is int else LANDMARK_RADIUS)

# A winter installation moves the park entrance. Re-evaluate the original
# atlas point on both transitions, without changing custom photo positions.
func seasonal_entrance(w:Walker)->void:
	if not pin or active!="Парк Юбилейный" or sight.is_finite():return
	for row in Atlas.PLACES:
		if row[0]!=active:continue
		var place:=Atlas.as_place(active,Vector2(row[1],row[2]),.0,.0)
		var seasonal:Dictionary=Atlas.Safe.seasonal(w.town,place)
		var q:Vector2=Atlas.Safe.resolve(w,seasonal.point)
		if q.is_finite():track=q
		return

func visit(point:Vector2)->String:
	var found:=""
	if arrived(point):found=active
	for key:String in saved:
		if saved[key] and (pin or key!=active):continue
		if point.distance_squared_to(points[key])>196.:continue
		saved[key]=true
		if found=="" or not pin and key==active:found=key
	if found!="" and found==active and (not pin or arrived(point)):follow("")
	return found

func mark(picker,key:String)->void:
	if key.is_empty():return
	if pin:
		var where:=Atlas.as_place(active,track,.0,-.074)
		if sight.is_finite():where.sight=sight
		picker.choose(where,true)
		return
	for item:Dictionary in picker.atlas.places:
		if item.title!=key:continue
		picker.search.text=key
		picker.find_places(key)
		picker.choose(item,true)
		return

func discovered()->int:
	return saved.values().count(true)
