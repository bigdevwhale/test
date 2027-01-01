extends RefCounted
## Each route carries one of two voices, decided by what the player kept.
## The player can read at walking pace and take the slip out again with L.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const NOTES:={
	"plate":[
		["На полях у Лиды","На мозаике две дырки. В правой Ринат. В левой его кепка. Кепка держалась смирнее."],
		["Листок Рината","На мозаике меня напечатали в цвете. Лиде выдали второй экземпляр газеты."],
		["На полях у Лиды","На лестнице села батарейка. Ринат три раза сбегал за новой. Два раза не той стороной вставил."],
		["Листок Рината","С лестницы видно весь пруд. А я смотрел вниз на Лиду. Честно, я думал, она ещё не снимает."]],
	"echo":[
		["Ильдар   •   план съёмки","Вёдра вернуть до обхода. У завхоза абсолютный слух. В прошлый раз узнал своё по записи."],
		["Ася   •   в клеточку","Ведро в записи свистит, а если крикнуть в него «папа», получается голос директора школы."],
		["Ильдар   •   для себя","На тропе к вышке дочка шла на шаг впереди. Ровно настолько, чтобы я мог схватиться за капюшон."],
		["Ася   •   в клеточку","Папа всегда свистел по дороге наверх. На повороте перестал. Потом я услышала, как он считает ступени."]],
	"beacon":[
		["На плане двора","Сосны закрывают огонь. Встать у просвета. Кто опять забыл здесь термос, зайдите к Вере."],
		["Край звёздной карты","Малая Медведица над домом. Большая по швам обоев. Одна звезда мигает даже в пасмурную ночь."],
		["На плане двора","У парапета встать на цыпочки. Если огонёк не отвечает, позвонить в квартиру 17. Звонок не работает."],
		["Край звёздной карты","Вера сказала, последняя звезда в ручке ковша сегодня у бабушки. Вернётся к девяти."]],
	"ticket":[
		["На бланке телеграммы","Два слова дописаны сбоку. «Папе скажу». Оба зачёркнуты. Под ними время отправления."],
		["В домашнем конверте","Положил тебе в карман мелочь на чай. В другом кармане ключ. Замок я так и не сменил."],
		["На бланке телеграммы","Кассирша запомнила Нину. Первой за всё лето та спросила, во сколько поезд перестанет быть виден с моста."],
		["В домашнем конверте","У нас с папой уговор. Когда отходит поезд, тот, кто остался, машет с перехода до последнего вагона."]]
}
# On the long first walk, the back of the enclosed photograph becomes
# legible in three places. None is needed to pick up the camera.
const BACK:=[
	["Оборот снимка","Та же аллея. У мамы на фото каблук застрял в шве между плитками. Дома она всегда говорила, что бежала."],
	["Из маминого письма","«Я надела всё самое красивое. Мне же восемнадцать. Думала, на вокзале из вагона сразу увидят, что я артистка»."],
	["Под маркой","На свету видно ещё одну строчку. «Если Ринат скажет, что плёнка засвечена, попроси показать руки. Он тогда прячет пальцы»."]
]
const FOLDS:=[36.,221.,409.]
var through:=-1
var text:=""
var author:=""
var id:=""
var index:=-1
var signature:=""
var elapsed:=.0
var pinned:=false
var flashed:=false
var hide:=false

func reset()->void:
	signature=""
	pinned=false
	flashed=false
	hide=false
	elapsed=.0

func approach(d,remaining:float,dt:float)->void:
	var travel:float=d.path.rest[0]-remaining
	if not signature.begins_with("alley") and signature!="":reset()
	if not d.path.following:
		reset()
		return
	if through<2 and remaining>30.:
		for i in range(2,through,-1):
			if travel<FOLDS[i]:continue
			through=i
			if travel-FOLDS[i]>48.:break
			reset()
			signature="alley"+str(i)
			id="plate"
			index=i
			author=BACK[i][0]
			text=BACK[i][1]
			flashed=true
			d.pat()
			break
	if flashed and not pinned:elapsed+=dt

func update(d,current:String,remaining:float,dt:float)->void:
	var stage:int=d.journal.at(current)
	if current=="plate" and stage==0 and d.path.rest.size()>1:
		approach(d,remaining,dt)
		return
	if stage not in [4,6] or d.path.rest.size()<2:
		if signature!="":reset()
		return
	var choice:int=d.journal.rolls[current].a
	var label:=current+str(stage)+str(choice)
	if label!=signature:
		reset()
		signature=label
		id=current
		index=stage-4+clampi(choice,0,1)
		var entry:Array=NOTES[id][index]
		author=entry[0]
		text=entry[1]
	var travel:float=d.path.rest[0]-remaining
	if not flashed and remaining>13. and travel>=minf(43.,d.path.rest[0]*.325):
		flashed=true
		d.pat()
	if flashed and not pinned:elapsed+=dt

func toggle(d)->bool:
	if signature=="" or d.journal.active!=id or not d.walking():return false
	if not flashed or hide or elapsed>10.9:
		flashed=true
		hide=false
		pinned=true
		elapsed=1.
	else:
		pinned=false
		hide=true
	d.pat()
	return true

func draw(c:Control,t:float,lift:=.0,pad:=false)->bool:
	if signature=="" or not flashed or hide or elapsed>11.:return false
	var alpha:=smoothstep(.0,.48,elapsed)*(1.-smoothstep(10.24,11.,elapsed))
	var lines:=S.lines_for(text,470.,23,510,true)
	var h:=105.+32.*lines.size()
	var o:=Vector2(53.-480.*(1.-alpha),c.size.y-h-65.-lift+28.*(1.-alpha)+1.2*sin(t*2.7))
	var white:=id!="beacon"
	var paint:=Color("2b3b40") if white else Color("f5e6ae")
	var stamp:=S.PRINT if white else S.BRASS
	var tone:Color={"plate":Color("f1e4c8"),"echo":Color("eae4cf"),"beacon":Color("163044"),"ticket":Color("efd3a7")}[id]
	c.draw_set_transform(o,lerpf(-.128,-.021,alpha))
	var frame:=Rect2(.0,.0,542.,h)
	c.draw_rect(Rect2(Vector2(6,9),frame.size),Color(S.NIGHT,alpha*.44))
	c.draw_rect(frame,Color(tone,alpha*.97))
	if id=="echo":
		for k in range(12,541,23):c.draw_line(Vector2(k,0),Vector2(k,h),Color(paint,.071*alpha),1.)
		for k in range(12,int(h),23):c.draw_line(Vector2(0,k),Vector2(542,k),Color(paint,.071*alpha),1.)
		S.rule(c,Vector2(25,1),Vector2(25,h),Color(stamp,.41*alpha),1.7)
	elif id=="plate":
		for k in 24:
			c.draw_rect(Rect2(10.+k*22.,h-16.,12.,7.),Color(paint,.55*alpha))
	elif id=="beacon":
		for k in 63:
			var p:=Vector2(12.+fposmod(k*53.67,518.),6.+fposmod(k*17.53,h-11.))
			c.draw_circle(p,1.43 if k%4==0 else .8,Color(paint,alpha*(.36 if p.x>329 else .15)),true,-1,true)
	else:
		c.draw_rect(frame.grow(-8.),Color(stamp,.34*alpha),false,1.8,true)
		for i in 12:c.draw_circle(Vector2(542.,(i+.5)*h/12.),4.,Color(S.INK,.69*alpha),true,-1,true)
	S.label(c,author.to_upper(),Vector2(37.,42.),17,Color(stamp,alpha),745,false,2)
	S.rule(c,Vector2(35.,55.),Vector2(509.,55.),Color(stamp,.45*alpha))
	for i in lines.size():S.label(c,lines[i],Vector2(36.,89.+i*32.),23,Color(paint,alpha),510,true)
	S.keycap(c,"↓" if pad else "L",Vector2(478,31),Color(stamp,alpha),17)
	c.draw_set_transform(Vector2.ZERO)
	return true
