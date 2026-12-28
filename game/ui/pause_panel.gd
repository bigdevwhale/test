extends Control
## Live preview over the city. Time, weather and all controls remain accessible
## without dismissing the scene. The keyboard page mirrors the playable modes.
const Art:=preload("res://game/ui/weather_art.gd")
const Climate:=preload("res://game/nature/climate.gd")
const UI:=preload("res://game/ui/skin.gd")
const Kit:=preload("res://game/ui/actions.gd")
const Icon:=preload("res://game/ui/glyph.gd")
const Views:=preload("res://game/ui/views.gd")
const TOTAL:=Vector2(654,1000)
const W:=582.
const X:=36.
var game:Node
var options:Dictionary
var pages:Array[Control]=[]
var controls:Dictionary={}
var time_label:Label
var status:Label
var cycle:Button
var actual:=1
var tab:=0
var live_hour:HSlider
var displayed:=-1

func style_button(b:Button,on:bool)->void:
	var season:=b.has_meta("season")
	var edge:=Color("62af9e") if on else UI.EDGE
	var rest:=UI.SELECTED if on else Color("182e3b")
	var ink:=UI.SEA if on else UI.INK
	b.add_theme_stylebox_override("normal",UI.fill(rest,13,edge,2 if on else 1))
	b.add_theme_stylebox_override("focus",UI.fill(Color.TRANSPARENT,13,UI.GOLD,2))
	b.add_theme_stylebox_override("hover",UI.fill(Color("2c4d5a"),13,UI.SEA if on else UI.MUTED))
	b.add_theme_stylebox_override("pressed",UI.fill(Color("253e49"),13,UI.SEA))
	for k in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(k,ink)
	if b.has_node("Caption"):
		var l:=b.get_node("Caption") as Label
		l.add_theme_color_override("font_color",ink)
	if season:b.get_node("Chosen").visible=on

func button(parent:Control,s:String,x:float,y:float,w:float,h:float,fn:Callable,sz:=20,on:=false)->Button:
	var b:=Button.new()
	b.text=s
	b.size=Vector2(w,h)
	b.position=Vector2(x,y)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",UI.font(610))
	b.add_theme_font_size_override("font_size",sz)
	b.focus_mode=Control.FOCUS_ALL
	style_button(b,on)
	parent.add_child(b)
	b.pressed.connect(fn)
	return b

func select(key:String,index:int)->void:
	for i in controls[key].size():style_button(controls[key][i],i==index)

func set_choice(key:String,index:int)->void:
	if key=="tab":
		tab=index
		for i in pages.size():pages[i].visible=i==index
	else:
		game.setting(key,float(index))
	select(key,index)
	if key=="season":set_cycle()

func toggle_cycle()->void:
	var round_year:=int(options.season)!=4
	game.setting("season",4. if round_year else float(actual))
	set_cycle()

func set_cycle()->void:
	var on:=int(options.season)==4
	cycle.text="✓  Весь год" if on else "Весь год"
	style_button(cycle,on)
	cycle.tooltip_text="Один сезон за игровые сутки. Удерживайте T для ускорения." if on else "Менять сезон каждые игровые сутки"
	select("season",actual if on else int(options.season))

func row(p:Control,key:String,titles:Array,y:float,sz:=20,height:=49.)->void:
	var w:=(W+9.)/titles.size()-9.
	controls[key]=[]
	var index:=0 if key=="tab" else int(options[key])
	for i in titles.size():
		var b:=button(p,titles[i],X+i*(w+9.),y,w,height,set_choice.bind(key,i),sz,index==i)
		controls[key].append(b)

func slider(p:Control,key:String,lo:float,hi:float,step_value:float,y:float)->HSlider:
	var s:=HSlider.new()
	s.min_value=lo
	s.max_value=hi
	s.step=step_value
	s.value=float(options[key])
	s.size=Vector2(W,38)
	s.position=Vector2(X,y)
	for id:String in ["slider","grabber_area","grabber_area_highlight"]:
		var track:=UI.fill(Color("314956") if id=="slider" else UI.SEA,4)
		track.content_margin_top=3.
		track.content_margin_bottom=3.
		s.add_theme_stylebox_override(id,track)
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28"><circle cx="14" cy="14" r="13" fill="#0c1922"/><circle cx="14" cy="14" r="10.5" fill="#f2f7f6"/></svg>'
	for icon in ["grabber","grabber_highlight"]:
		var img:=Image.new()
		if img.load_svg_from_string(svg if icon=="grabber" else svg.replace("f2f7f6","ffcc72"))==OK:
			s.add_theme_icon_override(icon,ImageTexture.create_from_image(img))
	s.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	p.add_child(s)
	s.value_changed.connect(func(v:float)->void:game.setting(key,v))
	return s

func outdoors(p:Control)->void:
	UI.text(p,"Время года",X,175,25,UI.INK,660)
	cycle=button(p,"Весь год",465,169,153,42,toggle_cycle,19)
	controls.season=[]
	var views:=Views.new()
	for i in 4:
		var b:=button(p,"",X+i*148.,225.,138.,123.,set_choice.bind("season",i))
		b.set_meta("season",i)
		var texture:=views.picture("Сезон · "+Climate.SEASONS[i])
		if texture:
			var frame:=UI.panel(b,Vector2(5.,5.),Vector2(128.,77.),UI.fill(UI.NIGHT,9))
			frame.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
			var stamp:=TextureRect.new()
			stamp.texture=texture
			stamp.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			stamp.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
			frame.add_child(stamp)
			stamp.size=frame.size
		else:
			var stamp:=Art.new(0,i)
			b.add_child(stamp)
			stamp.position=Vector2(11.,7.)
		var medallion:=UI.panel(b,Vector2(96.,12.),Vector2(30.,30.),UI.fill(UI.NIGHT,15,Color("d4fdee88")))
		medallion.name="Chosen"
		Icon.create(medallion,"check",Vector2(15.,15.),22,UI.SEA)
		var l:=UI.text(b,Climate.SEASONS[i],.0,86,20,UI.INK,600,138.)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.name="Caption"
		controls.season.append(b)
	set_cycle()
	UI.text(p,"Погода",X,368,25,UI.INK,660)
	status=UI.text(p,"",176,375,18,UI.SECONDARY,500,442.)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	controls.weather=[]
	for i in Climate.WEATHER.size():
		var caption:String=Climate.WEATHER[i]
		var b:=button(p,"",X+(i%3)*197.,416.+int(i/3)*68.,188.,58.,set_choice.bind("weather",i))
		var symbol:=Art.new(1,i)
		b.add_child(symbol)
		symbol.position=Vector2(11.,9.)
		var l:=UI.text(b,"Облачно" if i==2 else caption,58,14,19,UI.INK,570,125.)
		l.name="Caption"
		b.tooltip_text=caption if i>0 else "Погода меняется сама"
		controls.weather.append(b)
	select("weather",int(options.weather))
	UI.text(p,"Время суток",X,642,25,UI.INK,660)
	time_label=UI.text(p,"",468.,636.,32,UI.GOLD,650,150.)
	time_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	live_hour=slider(p,"hour",0,23.+59./60.,1./60.,685.)
	row(p,"flow",["Остановить","Медленно","Обычно"],745.,20,50.)
	Kit.notice(p,"Удерживайте T во время прогулки, чтобы ускорить время",X,799,W,37.,17)

func settings(p:Control)->void:
	UI.text(p,"Графика",X,178,24,UI.INK,650)
	row(p,"quality",["Быстрая","Красивая","Максимум"],221.)
	UI.text(p,"Прохожие",X,291,24,UI.INK,650)
	row(p,"people",["Нет","Немного","Много"],335.)
	var y:=410.
	for pair in [["Музыка","music",.0,1.,.02],["Звуки города","world",.0,1.,.02],["Чувствительность мыши","mouse",.3,2.5,.05],["Угол обзора","fov",55.,95.,1.]]:
		var key:String=pair[1]
		var l:=UI.text(p,"",481.,y,21,UI.SEA,620,137.)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		UI.text(p,pair[0],X,y,22,UI.INK,570)
		var s:=slider(p,key,pair[2],pair[3],pair[4],y+31.)
		var value:=func(v:float)->void:l.text=("%d°"%roundi(v)) if key=="fov" else ("%d %%"%roundi(v*100.))
		s.value_changed.connect(value)
		value.call(s.value)
		y+=84.
	UI.text(p,"© Участники OpenStreetMap · ODbL",X,797.,16,UI.MUTED,490)

func help(p:Control)->void:
	var groups:=[
		["На прогулке","walk",["WASD","Идти","Shift","Ускориться","ПКМ","Приблизить","E","Действие","H","Подсказки","F2","Снимок","T","Ход времени","F11","Весь экран"]],
		["Люди и занятия","bookmark",["V","Поздороваться","X","Спросить о месте","J","Заметки и фото","Q","Все занятия","G","Лечь на траву","F","Рыбалка","ЛКМ","Подсечь рыбу","R","Читать книгу"]],
		["Поездки","car",["B","Велосипед","C","Машина","W S","Вперёд и назад","A D","Руль","Пробел","Тормоз","Alt","Осмотреться","V","Подать сигнал","Tab","Вид из машины"]]]
	var y:=170.
	for group:Array in groups:
		Icon.create(p,group[1],Vector2(X+18.,y+17.),30.)
		UI.text(p,group[0],X+49.,y,23,UI.INK,650)
		var keys:Array=group[2]
		for j in range(keys.size() >> 1):
			var x:=X+300.*(j%2)
			var top:=y+42.+floori(j/2.)*38.
			Kit.keycap(p,keys[2*j],x,top,UI.SEA,83.,31.,16)
			UI.text(p,keys[2*j+1],x+94.,top+3.,18,UI.INK,520,201.)
		y+=203.
	Kit.notice(p,"M  Карта     O  Открытки     В книге Tab открывает полку, Ctrl + O загружает файл, стрелки листают страницы.",X,785.,W,55.,18)

func setup(main:Node,settings_:Dictionary)->void:
	game=main
	options=settings_
	size=TOTAL
	actual=game.sky.climate.months.max_axis_index()
	UI.panel(self,Vector2.ZERO,TOTAL,UI.fill(Color("0b1922f7"),24,UI.EDGE,1,25))
	Icon.create(self,"logo",Vector2(57.,53.),45.,UI.GOLD)
	UI.text(self,"Лениногорск",97.,23.,39,UI.INK,670)
	Kit.button(self,"",566.,25.,52.,52.,game.command.bind("go"),"close","ghost","Закрыть  ·  Esc")
	row(self,"tab",["Прогулка","Настройки","Управление"],98.,20,50.)
	for i in 3:
		var page:=Control.new()
		page.size=TOTAL
		page.mouse_filter=Control.MOUSE_FILTER_IGNORE
		page.visible=i==0
		add_child(page)
		pages.append(page)
	outdoors(pages[0])
	settings(pages[1])
	help(pages[2])
	UI.line(self,Vector2(X,850.),Vector2(W,1.),UI.EDGE)
	Kit.button(self,"Карта",X,866,154,50,game.command.bind("map"),"map","","Открыть карту  ·  M")
	Kit.button(self,"Занятия",199,866,165,50,game.command.bind("activities"),"bike","","Чем заняться  ·  Q")
	Kit.button(self,"Открытки",373,866,178,50,game.command.bind("album"),"postcard","","Открытки  ·  O")
	Kit.button(self,"",560,866,58,50,game.command.bind("quit"),"exit","danger","Выйти из игры")
	Kit.button(self,"Продолжить прогулку",X,932,W,54,game.command.bind("go"),"walk","gold","Продолжить  ·  Esc",22)
	update_time(game.sky.hour,game.sky.climate.description())

func update_time(h:float,condition:String)->void:
	var minute:=roundi(h*60.)%1440
	if minute!=displayed:
		displayed=minute
		time_label.text="%02d:%02d"%[int(minute/60),minute%60]
		if not live_hour.has_focus():live_hour.set_value_no_signal(h)
	if status.text!=condition:status.text=condition
	var i:int=game.sky.climate.months.max_axis_index()
	if i!=actual:
		actual=i
		if int(options.season)==4:select("season",actual)
