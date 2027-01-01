extends Control
## The drawings change as rumours become keepsakes. Placing a pin is
## always an explicit choice, independent of the notebook's visit count.
const UI=preload("res://game/ui/skin.gd")
const Book:=preload("res://game/ui/journal_book.gd")
const S:=Book.S
const Icon=preload("res://game/ui/glyph.gd")
const OPENERS:=["На аллее","В парке Горького","У нижнего пруда"]
const RETURN_TO:=["К Нине","К Лене","К Равилю"]
const STARTS:=[
	"В сухой день на Аллее Нефтяников Нина кормит голубей. Она знает, кто у них во дворе играет в шахматы.",
	"Летом в ясный день Лена пишет этюд у колеса обозрения. Она заметила в одной из кабинок необычного пассажира.",
	"В тёплую погоду Равиль рисует маяк у пруда. У его дочки на этот счёт есть вопрос."]
const CLUES:=[
	"Во дворе на Осипенко живёт Гроссмейстер. Позовите кота дважды клавишей V. Подождите, пока он ответит на первый зов.",
	"Сядьте на колесо обозрения. Когда кабинка поднимется на самый верх, посмотрите на сиденье напротив.",
	"Когда на пруду нет льда, пройдите вдоль берега за маяк. Куда деваются рисунки, которые Равиль забраковал?"]
const FOUND:=[
	"Два хода, два мяуканья. Гроссмейстер сел умываться с таким видом, будто всё рассчитал с самого начала.",
	"В кабинке ехал заяц в вязаном шарфе. Кто-то позаботился, чтобы наверху у него не мёрзли уши.",
	"Из листов с набросками вышла целая флотилия. Даже с воды видно, как у каждого кораблика по-своему загнут нос."]
# Leave space at the map entry point for the resident or animal to spawn.
const SOURCES:=[Vector2(288.271,293.983),Vector2(5.5,-204.57),Vector2(589.06,83.52)]
const SPEAKERS:=[Vector2(286.89,292.56),Vector2(7.313,-203.529),Vector2(590.925,84.515)]
const DESTINATIONS:=[Vector2(7.,42.),Vector2(3.36,-205.62),Vector2(583.,60.)]
const SUBJECTS:=[Vector2(4.06,39.66),Vector2(-.71,-211.64),Vector2(579.59,59.47)]
const ARRIVAL:=2.5
const TAGS:=["Первая зацепка","На поиски","Найдено"]
var book

func populate(parent)->void:
	book=parent
	name="Stories"
	size=parent.body.size
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var code:String=book.secrets.CODES[i]
		var step:int=book.secrets.progress.get(code,0)
		var title:String=OPENERS[i] if step<1 else book.secrets.TITLES[code]
		var slot:=Book.hit(self,Rect2(64.,199.+170.*i,610.,166.),pick.bind(i),entry.bind(i,step,title))
		var art:=Control.new()
		art.position=Vector2(75.,82.)
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		art.scale=Vector2.ONE*.76
		slot.add_child(art)
		art.draw.connect(stamp.bind(art,i,step))
		if step==2:Icon.create(slot,"check",Vector2(116.,120.),18.,Book.PALE)
	var i:int=book.story_index
	var code:String=book.secrets.CODES[i]
	var stage:int=book.secrets.progress.get(code,0)
	var title:String=OPENERS[i] if stage<1 else book.secrets.TITLES[code]
	var place:Vector2=DESTINATIONS[i] if stage==1 else SOURCES[i]
	var distance:float=book.here.distance_to(place)
	var units:=("%.1f км"%(distance/1000.)).replace(".",",") if distance>=1000. else "%d м"%roundi(distance)
	var pin:bool=book.tips.points_to(RETURN_TO[i] if stage==2 else title,place)
	if pin:book.enter_text="Снять метку"
	var label:String=RETURN_TO[i] if stage==2 else "Указать путь"
	book.drawing([8,0,9 if stage==2 else 1][i],Vector2(843.,42.),Vector2(591.,354.))
	Book.title(self,Vector2(832.,405.),title,34,645,600.)
	Book.note(self,Vector2(834.,489.),[STARTS,CLUES,FOUND][stage][i],23,570.,Book.INK,true)
	var hint:="Нажмите Z, чтобы поболтать. Ещё раз, чтобы задать вопрос."
	if stage==2:hint="Вернитесь к рассказчику и нажмите Z, чтобы поделиться находкой."
	Book.note(self,Vector2(834.,654.),hint,19,568.,Book.SAGE)
	Book.title(self,Vector2(839.,775.),units,23,620,218.,Book.MUTED)
	Book.action(self,1090.,342.,"Убрать метку" if pin else label,mark.bind(i),true,"direction")
	Book.turn_page(self,241.,book.advance_entry.bind(-1),book.advance_entry.bind(1),i,3)

func entry(c:Control,hot:bool,i:int,stage:int,title:String)->void:
	var active:bool=book.story_index==i
	var ink:=Book.RUST if hot or active else Book.INK
	S.label(c,"0%d    ·    "%(i+1)+TAGS[stage],Vector2(170.,60.),18,Book.MUTED,610)
	S.label(c,title,Vector2(167.,107.),27,ink,645,true)
	S.rule(c,Vector2(14.,163.),Vector2(608.,163.),Book.RULE)
	if active or hot:
		S.diamond(c,Vector2(574.,89.),6.,ink)
		S.rule(c,Vector2(549.,89.),Vector2(597.,89.),ink,1.9)
		S.rule(c,Vector2(169.,120.),Vector2(168.+S.width(title,27,645,true),117.),Color(ink,.55),2.)

func pick(i:int)->void:
	if i==book.story_index:return
	book.story_index=i
	book.refresh()

func mark(i:int)->void:
	var code:String=book.secrets.CODES[i]
	var stage:int=book.secrets.progress.get(code,0)
	var title:String=[OPENERS[i],book.secrets.TITLES[code],RETURN_TO[i]][stage]
	var place:Vector2=DESTINATIONS[i] if stage==1 else SOURCES[i]
	if book.tips.points_to(title,place):book.tips.follow("")
	else:book.tips.waypoint(title,place,SUBJECTS[i] if stage==1 else SPEAKERS[i],ARRIVAL)
	book.secrets.recent=""
	book.game.store()
	book.game.command("go")

func stamp(c:Control,i:int,stage:int)->void:
	var ink:=Color("4a3125")
	var paper:=Color("ffe5b5")
	var gold:=Color("f7ad5d")
	var leaf:=Color("bfcd96")
	var sky:Color=[Color("7e5941"),Color("704631"),Color("32554b")][i]
	if stage==0:c.modulate=Color(.86,.95,1.,.73)
	c.draw_circle(Vector2.ZERO,69.,sky,true,-1.,true)
	c.draw_arc(Vector2.ZERO,73.,-.71,4.36,88,Book.RUST if stage==2 else Book.SAGE,1.8,true)
	c.draw_arc(Vector2.ZERO,65.,1.02,3.98,60,Color(paper,.27),1.,true)
	if stage==2:
		c.draw_circle(Vector2(53,49),17.,Book.PALE,true,-1.,true)
		c.draw_circle(Vector2(53,49),14.,Book.SAGE,true,-1.,true)
	c.draw_circle(Vector2(33,-31),16.,gold,true,-1.,true)
	for p in [Vector2(-45,-21),Vector2(6,-49),Vector2(51,8),Vector2(-21,-37)]:
		c.draw_circle(p,1.7,paper,true,-1.,true)
	if stage==0:
		c.draw_string(UI.font(670),Vector2(-21,24),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,70,paper)
		return
	if i==0:
		for x in 6:
			for y in 2:
				c.draw_rect(Rect2(-42.+14*x,23.+14*y,14.,14.),paper if (x+y)%2==0 else ink)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-35,-35),Vector2(-8,-16),Vector2(5,-16),Vector2(28,-35),Vector2(31,13),Vector2(-37,13)]),ink)
		c.draw_circle(Vector2(-3,6),30.,ink,true,-1.,true)
		for s:float in [-1.,1.]:
			c.draw_arc(Vector2(-3+s*13,-1),6.,3.42,5.99,13,leaf,2.7,true)
			for j in 2:c.draw_line(Vector2(-3+s*12,9+4*j),Vector2(-3+s*46,6+j*11),paper,1.45,true)
		c.draw_circle(Vector2(-3,7),3.,gold)
	elif i==1:
		c.draw_arc(Vector2.ZERO,55.,.0,TAU,82,leaf,2.,true)
		for j in 9:
			var dir:=Vector2.from_angle(j*TAU/9.)
			c.draw_line(Vector2.ZERO,dir*55.,Color(leaf,.7),1.25,true)
			c.draw_circle(dir*55.,5.,gold)
		for s:float in [-1.,1.]:
			c.draw_line(Vector2(s*8,6),Vector2(s*16,-31),paper,14.,true)
			c.draw_line(Vector2(s*10,-6),Vector2(s*16,-29),Color("cc7955"),6.,true)
		c.draw_circle(Vector2(0,9),24.,paper,true,-1.,true)
		for s:float in [-1.,1.]:c.draw_circle(Vector2(s*9,8),2.65,ink)
		c.draw_circle(Vector2(0,13),2.1,ink)
		c.draw_line(Vector2(-19,31),Vector2(20,27),Color("ef6551"),10.,true)
		c.draw_line(Vector2(-10,30),Vector2(-19,49),Color("ef6551"),9.,true)
	else:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-33,11),Vector2(-4,-32),Vector2(33,14)]),paper)
		c.draw_colored_polygon(PackedVector2Array([Vector2(10,11),Vector2(-4,-32),Vector2(33,14)]),gold)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-51,-1),Vector2(1,13),Vector2(51,-1),Vector2(27,26),Vector2(-23,26)]),paper)
		c.draw_line(Vector2(-48,1),Vector2(1,14),Color("c7624e"),3.2,true)
		for j in 3:
			c.draw_line(Vector2(-44+j*8,31+8*j),Vector2(39-j*7,31+8*j),leaf,1.7,true)
