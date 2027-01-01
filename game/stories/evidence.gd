extends Control
## A page can be handled in the field, then re-read later without changing the cut.
const Field=preload("res://game/stories/home/field.gd")
const S=preload("res://game/ui/summer.gd")
const Program=preload("res://game/stories/program.gd")
const Desk=preload("res://game/stories/ticket/workbench.gd")
const Prints=preload("res://game/ui/stills.gd")
const INK:=Color("2d332f")
const BLUE:=Color("25384d")
# Written today, not in 1996. The second part of a pair is the player's pick.
const RECENT:={"plate":[1],"echo":[1,3,7],"beacon":[1,3,7],"ticket":[1,7]}
const OXIDE:=Color("8f472c")
const STOCK:=[Color("f1e4c9"),Color("e9e3ca"),Color("dfdcd0"),Color("f1dac3")]
var id:=""
var cinema
var diary
var paper:ColorRect
var text_page:Control
var stills:=Prints.new()
const Photos=preload("res://game/stories/darkroom/prints.gd")
var photos:=Photos.new()
var viewing:=false
var upside:=false
var slate:=preload("res://game/stories/slate.gd").new()
var flip:=.0
var closeup:Control
var browse:=false
var carried:=false
var pages:Array[int]
var page:=0
var cursor:=0
var age:=.0
var caption:=""
var card:Array
var variants:Array
var choices:=[]
var areas:=[]
var number:=0
var code:=""
var exposure:=.0

func setup(d,story:String,review:=false)->void:
	id=story
	cinema=d
	diary=d.journal
	browse=review
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	number=Program.IDS.find(id)
	pages=diary.readable(id)
	page=pages.size()-1
	load_page()
	resized.connect(place)

func load_page()->void:
	if is_instance_valid(paper):
		paper.hide()
		paper.queue_free()
	var part:=pages[page]
	slate.reset()
	if part==7 and id=="echo" and not browse:slate.attach(self)
	if part>=5:
		photos.photograph(number)
	card=diary.page(id,part)
	variants=Program.choices(id,part)
	var book:Dictionary=Program.CAST[id]
	cursor=0
	exposure=.0
	choices.clear()
	var h:=700.
	var w:=1016.
	paper=Desk.piece(self,Rect2(.0,.0,w,h),1,STOCK[number])
	paper.rotation=[-.027,.018,-.015,.026][number]
	text_page=Desk.layer(paper,Vector2.ZERO,words)
	if browse:
		caption=book.name
		choices=["Предыдущая","К плёнкам","Следующая"] if pages.size()>1 else ["К плёнкам"]
		cursor=1 if choices.size()>1 else 0
	elif not variants.is_empty():
		caption=variants[0]
		choices=[variants[1],variants[2]]
	else:
		match part:
			1:
				caption=book.method
				choices=[book.acts[0]]
			5:
				caption=cinema.path.sites[id][2].hint
				choices=["В путь"]
			8:
				var all_done:bool=diary.unlocked() or (diary.found()==3 and diary.rolls[id].print<0)
				caption="На берегу ждёт кинопроектор" if all_done else "Плёнка готова для показа"
				choices=["Забрать плёнку","Путь к причалу" if all_done else "Сверить адреса"]
	place()
	cinema.pat()

func place()->void:
	if not is_instance_valid(paper):return
	if carried:
		Field.pose(self)
		return
	var pad:=(size.y-1080.)*.5
	paper.position=Vector2(size.x*.5-194.,pad+90.+31.*(1.-smoothstep(.0,.39,exposure)))
	areas.clear()
	var total:=-26.
	var spans:=[]
	for s:String in choices:
		var w:=S.width(s,27,625)+127.
		total+=w+26.
		spans.append(w)
	var x:=(size.x-total)*.5
	for w:float in spans:
		areas.append(Rect2(x,pad+921.,w,76.))
		x+=w+26.
	queue_redraw()

func advance(way:int)->void:
	page=posmod(page+way,pages.size())
	load_page()

func pick(n:int)->void:
	if browse:
		if choices[n]=="К плёнкам":cinema.book(id)
		else:advance(-1 if n==0 else 1)
	else:cinema.decide(n)

func inspect(enabled:bool)->void:
	viewing=enabled
	if carried:cinema.host.pause(viewing)
	cinema.pat()
	if enabled:
		photos.prepare(self)
		upside=false
		flip=.0
		closeup=Desk.layer(self,Vector2.ZERO,large)
		closeup.queue_redraw()
	elif is_instance_valid(closeup):
		closeup.hide()
		closeup.queue_free()
		closeup=null

func large(c:Control)->void:
	var o:=size*.5
	c.draw_rect(Rect2(Vector2.ZERO,size),Color(S.NIGHT,.965))
	var tag:="Карандаш на обороте   /   Часть рисунка" if upside else "Семейный архив   /   Лето 1996 года"
	S.label(c,tag,Vector2(o.x,o.y-427.),24,S.BRASS,615,false,2,.5)
	photos.card(c,number,o,flip,2.1,lerpf(-.017,.022,flip))
	var x:=S.hint(c,"Пробел","Перевернуть",Vector2(o.x-287,o.y+461.),S.LIGHT,22)+73.
	S.hint(c,"Esc","К письму",Vector2(x,o.y+461.),S.BRASS,22)

func handle(e:InputEvent)->void:
	if carried and Field.input(self,e):return
	if pages[page]>=5:
		var action:=S.code(e)
		var click:bool=e is InputEventMouseButton and e.pressed
		if viewing:
			if action in [KEY_F,KEY_ENTER,KEY_E,KEY_KP_ENTER,KEY_I] or (click and (e.button_index==MOUSE_BUTTON_RIGHT or (e.button_index==MOUSE_BUTTON_LEFT and e.position.y>size.y*.5+415. and e.position.x>size.x*.5+30.))):
				inspect(false)
			elif action in [KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_X] or (click and e.button_index==MOUSE_BUTTON_LEFT):
				upside=not upside
				cinema.pat()
			return
		if id=="echo" and pages[page]==7 and not browse:
			var replay:=Rect2(size*.5+Vector2(-615.,202.),Vector2(334.,105.))
			if action==KEY_R or (click and e.button_index==MOUSE_BUTTON_LEFT and replay.has_point(e.position)):
				slate.listen(cursor)
				return
		var box:=Rect2(size*.5-Vector2(834.,184.),Vector2(567.,469.))
		if action in [KEY_F,KEY_X] or (click and e.button_index==MOUSE_BUTTON_LEFT and box.has_point(e.position)):
			inspect(true)
			return
	if e is InputEventMouseMotion:
		for i in areas.size():
			if areas[i].has_point(e.position):cursor=i
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			cinema.cancel()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(48.,size.y-115.,171.,77.).has_point(e.position):
				cinema.cancel()
				return
			for i in areas.size():
				if areas[i].has_point(e.position):
					pick(i)
					return
		if browse and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			advance(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		return
	match S.code(e):
		KEY_LEFT,KEY_UP,KEY_A,KEY_W:
			if browse:advance(-1)
			else:cursor=posmod(cursor-1,choices.size())
		KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S,KEY_TAB:
			if browse:advance(1)
			else:cursor=posmod(cursor+1,choices.size())
		KEY_1,KEY_2,KEY_3:
			var n:=S.code(e)-KEY_1
			if n<choices.size():pick(n)
		KEY_ENTER,KEY_E,KEY_SPACE,KEY_KP_ENTER:pick(cursor)
		KEY_I:cinema.book(id)

func tick(dt:float)->void:
	age+=dt
	slate.tick(dt,cursor)
	if viewing:
		flip=move_toward(flip,1. if upside else .0,dt*2.7)
		closeup.queue_redraw()
		return
	exposure+=dt
	if carried or exposure<.6:place()
	queue_redraw()

func words(c:Control)->void:
	var part:=pages[page]
	var today:bool=part in RECENT[id] or (id=="beacon" and part==5 and diary.rolls[id].a==1)
	var mark:="МОНТАЖ   /   АВГУСТ  2026" if part==8 else "ПИСЬМО   /   АВГУСТ  2026" if today else "АРХИВ   /   ЛЕТО  1996"
	var title:String=card[0]
	var body:String=card[1]
	var signed:String=card[2]
	var ink:=BLUE if id in ["plate","beacon"] else INK
	var pt:=31
	var spacing:=46.
	while pt>24 and S.lines_for(body,889.,pt,450,true).size()*spacing>389.:
		pt-=1
		spacing=pt*1.435
	c.draw_rect(Rect2(24,22,968,656),Color(INK,.19),false,1.3,true)
	if number==1:
		for k in 12:c.draw_line(Vector2(36.,163.+k*39.),Vector2(982.,163.+k*39.),Color(BLUE,.092),1.2,true)
		c.draw_line(Vector2(49.,22.),Vector2(49.,678.),Color(OXIDE,.36),1.4,true)
	if number==2:
		var dots:=[Vector2(748,66),Vector2(785,63),Vector2(809,80),Vector2(843,88),Vector2(861,116),Vector2(912,112),Vector2(934,74)]
		for i in dots.size():
			S.diamond(c,dots[i],5.,OXIDE)
			if i>0:c.draw_line(dots[i-1],dots[i],Color(OXIDE,.53),1.3,true)
		c.draw_line(dots[-1],dots[3],Color(OXIDE,.53),1.3,true)
	else:
		var sig:=Vector2(890,96)
		c.draw_set_transform(sig,-.1)
		c.draw_rect(Rect2(-69,-31,138,62),Color(OXIDE,.87),false,2.4,true)
		c.draw_rect(Rect2(-63,-25,126,50),Color(OXIDE,.61),false,1.4,true)
		S.label(c,"№  0%d / %02d"%[number+1,page+1],Vector2(0,7),20,OXIDE,735,false,1,.5)
		c.draw_set_transform(Vector2.ZERO)
	S.label(c,mark,Vector2(65,78),19,OXIDE,710,false,4)
	var head:=47 if S.width(title,47,665,true)<777 else 39
	S.label(c,title,Vector2(61,155),head,ink,665,true)
	S.paragraph(c,body,Vector2(64,222),889.,pt,spacing,ink,450,true)
	S.rule(c,Vector2(62,602),Vector2(950,602),Color(INK,.36))
	S.label(c,signed,Vector2(947,644),26,ink,570,true,0,1.)
	if browse and part in [3,7]:
		var which:int=diary.rolls[id].a if part==3 else diary.rolls[id].b
		if which>=0:S.label(c,variants[which+1],Vector2(64,644),21,OXIDE,720)

func _draw()->void:
	if not cinema:return
	if carried:
		Field.paint(self)
		return
	var pad:=(size.y-1080.)*.5
	var start:=Vector2(size.x*.5-807.,pad+172.)
	var data:Dictionary=Program.CAST[id]
	var tint:Color=data.colour
	S.label(self,"ПЛЁНКА  0%d    /    АВГУСТ"%(number+1),start,21,tint,720,false,4)
	S.paragraph(self,data.name,start+Vector2(-3,87),574.,54,69.,S.LIGHT,570,true)
	var photo:=start+Vector2(255,377.)
	draw_set_transform(photo,-.063+.003*sin(age*1.02))
	draw_rect(Rect2(-255,-146,520,337),Color("0310117d"))
	draw_rect(Rect2(-264,-157,520,335),S.PAPER)
	var portrait:=pages[page]>=5
	var image:=photos.photograph(number) if portrait else stills.still(id if page%2==0 else data.back)
	Prints.frame(self,image,Rect2(-249.,-141.,490.,260.),Color("fff1d9"),Vector2(.5,.32))
	S.label(self,Photos.TITLES[number] if portrait else data.place,Vector2(-239,157),23,INK,560,true)
	S.label(self,"%d   /   %d"%[page+1,pages.size() if browse else 5],Vector2(232,155),19,OXIDE,720,false,1,1.)
	draw_rect(Rect2(-67,-177,142,54),Color("ceba8788"))
	draw_set_transform(Vector2.ZERO)
	if pages[page]==7 and not browse:
		slate.paint(self,id,cursor,photo)
		if id=="echo":
			S.hint(self,"F","Снимок",Vector2(photo.x-221.,pad+797.),tint,21)
			S.hint(self,"R","Остановить" if slate.preview.playing else "Послушать",Vector2(photo.x-30.,pad+797.),tint,21)
		else:S.hint(self,"F","Рассмотреть снимок",Vector2(photo.x-147.,pad+797.),tint,21)
	elif portrait:S.hint(self,"F","Рассмотреть снимок",Vector2(photo.x-147.,pad+797.),tint,21)
	S.label(self,caption,Vector2(size.x*.5,pad+873.),31,S.LIGHT,565,false,0,.5,.38)
	for i in areas.size():
		var box:Rect2=areas[i]
		var focus:=i==cursor
		var col:=S.INK if focus else S.LIGHT
		draw_rect(box,tint if focus else Color(S.NIGHT,.36))
		draw_rect(box,Color(tint,1. if focus else .6),false,1.6,true)
		var key:="E" if choices.size()==1 else str(i+1)
		S.keycap(self,key,Vector2(box.position.x+29.,box.get_center().y),col,20)
		S.label(self,choices[i],box.position+Vector2(80,48),27,col,625)
	S.hint(self,"Esc","К плёнкам" if browse else "Убрать",Vector2(62,size.y-84),S.LIGHT)
