extends Control
## Pull the continuous strip under the gate. Adjacent exposures are also hit targets.
const S=preload("res://game/ui/summer.gd")
const Program=preload("res://game/stories/program.gd")
const Prints=preload("res://game/ui/stills.gd")
const STOCK:=Color("1c1614")
const FRAME:=Vector2(812.,420.)
const STRIDE:=840.
const N:=5
var cinema
var diary
var art:=Prints.new()
var keys:=Program.IDS+["show"]
var index:=0
var slide:=.0
var tick_time:=.0
var hover:=""
var hits:={}
var barrier:=false
var pad:=false
var focus:=0
var options:Array=[]
var mouse_at:=Vector2.INF
var drag:=Vector2.INF
var drag_at:=.0
var drift:=false
var wash:=GradientTexture2D.new()

func setup(d,selection:String)->void:
	cinema=d
	diary=d.journal
	index=maxi(0,keys.find(selection))
	slide=index
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var g:=Gradient.new()
	g.colors=PackedColorArray([Color("120d0b02"),Color("120d0b16"),Color("120d0be1")])
	g.offsets=PackedFloat32Array([0.,.47,1.])
	wash.gradient=g
	wash.fill_from=Vector2(.5,.0)
	wash.fill_to=Vector2(.5,1.)
	refresh()

func centre()->Vector2:
	return Vector2(size.x*.5,(size.y-1080.)*.5+453.)

func refresh()->void:
	var id:String=keys[index]
	options.clear()
	if id=="show":
		if diary.unlocked():
			options.append(["watch","Смотреть ещё раз" if diary.watched else "На показ","Enter"])
			if diary.cut>=0:options.append(["recut","Семь секунд","R"])
			if diary.watched:
				options.append(["print","Снимок","F"])
				if diary.knocked:options.append(["darkroom","Восьмой в кадре" if diary.developed else "Четыре оборота","Z"])
				else:options.append(["sill","К окну деда","Z"])
		else:options.append(["missing","К недостающей плёнке","Enter"])
	elif diary.at(id)==diary.DONE:
		options=[["read","Перечитать","Enter"],["redo","Сыграть заново","R"]]
		if diary.unlocked():options.append(["watch","На показ","F"])
	else:
		var step:int=diary.at(id)
		options=[["visit","К находке" if step==0 else "Вернуться на место","Enter"]]
		if id!=diary.active:options.append(["guide","Показать путь","X"])
		else:options.append(["stop","Скрыть маршрут","X"])
		if step>0:options.append(["read","Письма","L"])
	focus=0
	hover=""
	queue_redraw()

func select(i:int)->void:
	var next:=posmod(i,N)
	if next==index:return
	slide=next+wrapf(slide-next,-N*.5,N*.5)
	index=next
	cinema.pat()
	refresh()

func act(cmd:String)->void:
	var id:String=keys[index]
	match cmd:
		"left":select(index-1)
		"right":select(index+1)
		"back":cinema.host.command("back")
		"visit","guide":cinema.follow(id,cmd=="visit")
		"read":cinema.review(id)
		"redo":
			diary.restart(id)
			cinema.follow(id,true)
		"stop":
			cinema.drop()
			refresh()
		"watch":cinema.watch()
		"recut":cinema.watch(false,true)
		"print":cinema.watch(true)
		"darkroom":cinema.darkroom()
		"sill":cinema.follow("sill",true)
		"missing":
			for i in Program.IDS.size():
				if diary.rolls[keys[i]].print<0:
					select(i)
					return
		_:
			if cmd.begins_with("pick"):select(int(cmd.substr(4)))

func pick_at(p:Vector2)->String:
	for what:String in hits:
		if hits[what].has_point(p):return what
	var d:=p-centre()
	if absf(d.y)>272.:return ""
	if absf(d.x)<FRAME.x*.5:return options[0][0]
	return "right" if d.x>0 else "left"

func handle(e:InputEvent)->void:
	if e is InputEventMouseMotion:
		mouse_at=e.position
		if not drag.is_finite() and e.relative.length_squared()>2.:
			hover=pick_at(mouse_at)
			pad=false
		if drag.is_finite() and (absf(e.position.x-drag.x)>24. or drift):
			drift=true
			slide=drag_at+(drag.x-e.position.x)/STRIDE
		return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				if absf(e.position.y-centre().y)<268.:
					drag=e.position
					drag_at=slide
				else:act(pick_at(e.position))
			elif drag.is_finite():
				if drift:
					var f:=slide-drag_at
					if absf(f)>.16:select(index+signi(roundi(f*10.)))
				else:act(pick_at(e.position))
				drift=false
				drag=Vector2.INF
		elif e.pressed:
			match e.button_index:
				MOUSE_BUTTON_RIGHT:act("back")
				MOUSE_BUTTON_WHEEL_UP:act("left")
				MOUSE_BUTTON_WHEEL_DOWN:act("right")
		return
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_X:
		if not barrier and absf(e.axis_value)>.67:
			barrier=true
			pad=true
			select(index+(1 if e.axis_value>0 else -1))
		elif absf(e.axis_value)<.28:barrier=false
		return
	var code:=S.code(e)
	if not code:return
	hover=""
	pad=e is InputEventJoypadButton
	match code:
		KEY_ESCAPE,KEY_I:act("back")
		KEY_A,KEY_LEFT:act("left")
		KEY_D,KEY_RIGHT:act("right")
		KEY_UP,KEY_W:focus=posmod(focus-1,options.size())
		KEY_DOWN,KEY_S,KEY_TAB:focus=(focus+1)%options.size()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:select(code-KEY_1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:act(options[focus][0])
		KEY_X,KEY_R,KEY_L,KEY_F,KEY_Z:
			for item:Array in options:
				if item[2]==OS.get_keycode_string(code):
					act(item[0])
					return

func tick(dt:float)->void:
	tick_time+=dt
	if not drift:
		slide=lerpf(slide,float(index),1.-exp(-dt*12.6))
		if absf(slide-index)<.0008:slide=float(index)
	queue_redraw()

func item(i:int,offset:float)->void:
	var id:String=keys[i]
	var showtime:=id=="show"
	var summary:Dictionary=Program.CAST.get(id,{})
	var accent:Color=S.BRASS if showtime else summary.colour
	var highlight:=1.-smoothstep(.0,.83,absf(offset))
	var tone:=lerpf(.42,1.,highlight)
	var txt:=Color(S.LIGHT,.41+.59*highlight)
	var pos:=centre()+Vector2(STRIDE*offset,0.)
	var image_rect:=Rect2(pos-FRAME*.5,FRAME)
	Prints.frame(self,art.still(id),image_rect,Color(tone,tone,tone))
	draw_texture_rect(wash,image_rect,false)
	var title:String="Сеанс у пруда" if showtime else summary.name
	var sub:String="ЭПИЛОГ" if showtime else summary.place.to_upper()
	var take:=pos+Vector2(-365.,94.)
	S.label(self,sub,take,19,Color(accent,txt.a),745,false,4,.0,.31)
	S.label(self,title,take+Vector2(-3,74),53,txt,620,false,-1,.0,.16)
	draw_rect(image_rect.grow(3.),Color(accent,highlight*.96),false,2.)
	var number:="A  •  "+("ФИНАЛ" if showtime else "%02d"%[i+1])
	S.label(self,number,pos+Vector2(-399,-228),16,Color(accent,.63+highlight*.37),760,false,4)
	var state:=""
	if showtime:state="ЖДЁТ ЗРИТЕЛЕЙ" if diary.unlocked() else "НУЖНЫ ВСЕ ПЛЁНКИ"
	elif diary.at(id)==diary.DONE:state="СНЯТО"
	elif diary.at(id)>0:state="СЦЕНА %d ИЗ 3"%(diary.site(id)+1)
	else:state="ПЛЁНКА  •  8 ММ"
	S.label(self,state,pos+Vector2(393,-228),16,Color(accent,.7+highlight*.3),750,false,3,1.)
	for f in 20:
		var x:=pos.x+42.*f-399.
		for sign_ in [-1,1]:
			if sign_==1 and absf(x-centre().x)<126.:continue
			var y:float=pos.y+sign_*255.
			draw_rect(Rect2(x-11,y-7.,22,15),Color("a89f96",.37+.49*highlight))
			draw_rect(Rect2(x-9,y-5.,18,12),Color("fbf3e6",.19+.45*highlight))

func call_to(item_:Array,box:Rect2,on:bool)->void:
	var colour:=S.BRASS if on else Color(S.LIGHT,.91)
	var cmd:String=item_[0]
	var key:String=item_[2]
	if pad:key="A" if on else ""
	if on:
		S.tin(self,box,colour.lightened(.17),colour.darkened(.07),12.)
		colour=S.INK
	hits[cmd]=box
	var start:=box.position+Vector2(24,box.size.y*.5)
	if key!="":start.x=S.keycap(self,key,start,colour,19)+13.
	S.label(self,item_[1],start+Vector2(0,9),25,colour,655)

func _draw()->void:
	if not cinema:return
	hits.clear()
	var o:=centre()
	var base:=o.y-453.
	var margin:=maxf(96.,size.x*.061)
	var screen:=Vector2(size.x-104.,base+92.)
	S.reel(self,Vector2(margin+22,base+82),30.,S.BRASS,slide*.95+tick_time*.135)
	S.label(self,"Кинокружок «Август»",Vector2(margin+78,base+104),53,S.LIGHT,580,true)
	S.label(self,"Мама просит вырезать семь секунд. На её старом билете четыре адреса.",Vector2(margin,base+158),24,S.LIGHT,465)
	S.label(self,"%d   /   4"%diary.found(),Vector2(screen.x-111,base+103),30,S.BRASS,630,false,0,1.)
	S.hint(self,"B" if pad else "Esc","Назад",screen-Vector2(76,0),Color(S.LIGHT,.88),21)
	hits.back=Rect2(screen-Vector2(91,31),Vector2(145,62))
	# A black film base and worn, punched margins.
	draw_rect(Rect2(.0,o.y-264.,size.x,538.),Color("120d0cac"))
	draw_rect(Rect2(.0,o.y-269.,size.x,538.),STOCK)
	for i in N:
		var offset:=wrapf(i-slide,-N*.5,N*.5)
		if absf(offset)<size.x/(2.*STRIDE)+.6:item(i,offset)
	for side in [-1,1]:
		var aim:=o+Vector2(side*501.,0.)
		var hot:=hover==("left" if side<0 else "right")
		draw_circle(aim,38.,Color(S.NIGHT,.59),true,-1,true)
		var arrow:=PackedVector2Array([aim+Vector2(-7*side,-15),aim+Vector2(8*side,0),aim+Vector2(-7*side,15)])
		draw_polyline(arrow,S.BRASS if hot else S.LIGHT,4.,true)
	for i in N:
		var p:=o+Vector2((i-2)*48.,253.)
		var gold:=S.BRASS if i==index else Color(S.LIGHT,.49)
		S.diamond(self,p,8. if i==index else 4.,gold)
		hits["pick"+str(i)]=Rect2(p-Vector2(20,21),Vector2(40,42))
	var current:String=keys[index]
	var hook:String
	var method:String
	if current=="show":
		hook="У Верхнего пруда зажигают гирлянды. Для вас оставили стул в первом ряду. Сегодня показывают ваш монтаж." if diary.unlocked() else "На берегу ждёт кинопроектор. Соберите все четыре истории, чтобы увидеть фильм в своей версии."
		method=("Летний кинотеатр   /   8 мм   /   %d секунд"%(55 if diary.cut==1 else 48)) if diary.unlocked() else "Собрано плёнок    %d  /  4"%diary.found()
		if diary.unlocked() and diary.cut<0:
			hook="В коробке нашлись сразу две съёмки. Семь секунд со двора, семь из комнаты. Можно узнать, что случилось у окна."
			method="Подберите момент, когда обе камеры снимали одновременно"
		if diary.watched and not diary.knocked:
			hook="Мама просит сходить к окну деда и постучать за неё. Два раза быстро, пауза и ещё раз."
			method="После показа   /   Окно у аллеи"
		elif diary.watched and not diary.developed:
			hook="На четырёх фотографиях с лета 1996-го одинаковые карандашные линии. Что получится, если положить снимки рядом?"
			method="После показа   /   Четыре оборота"
	else:
		var data:Dictionary=Program.CAST[current]
		hook=data.hook
		method=data.method
		if diary.at(current)==diary.DONE:
			hook=diary.page(current,8)[1]
			method="Финал    ·    "+diary.page(current,8)[0]
		elif diary.at(current)>0:
			method="Дальше    ·    "+cinema.location(current).name
	S.paragraph(self,hook,Vector2(o.x,base+786.),1250.,30,41.,S.LIGHT,480,false,.5)
	S.label(self,method,Vector2(o.x,base+904.),22,S.BRASS,610,false,1,.5)
	var widths:=[]
	var total:=-20.
	var over:=-1
	for i in options.size():
		var pair:Array=options[i]
		var w:=S.width(pair[1],25,655)+61.+maxf(34.,S.width(pair[2],19,680)+18.)
		if hover==pair[0]:over=i
		widths.append(w)
		total+=20.+w
	var x:=o.x-total*.5
	for i in options.size():
		call_to(options[i],Rect2(x,base+951.,widths[i],70.),(focus if over<0 else over)==i)
		x+=widths[i]+20.
