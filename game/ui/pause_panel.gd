extends Control
## A page at the side of the real city. Keep the world visible at its actual
## exposure while the player adjusts the seasons, the light or the lens.
const S=preload("res://game/ui/summer.gd")
const Paper=preload("res://game/ui/souvenir.gd")
const Choice=preload("res://game/ui/options_choice.gd")
const Dial=preload("res://game/ui/options_dial.gd")
const Guide=preload("res://game/ui/options_guide.gd")
const Climate=preload("res://game/nature/climate.gd")
const UI=preload("res://game/ui/skin.gd")
const Views=preload("res://game/ui/views.gd")
const TOTAL:=Vector2(654,1000)
const W:=582.
const X:=36.
const MUTED:=Color("cfd2d6")
var game:Node
var options:Dictionary
var pages:Array[Control]=[]
var controls:Dictionary={}
var sliders:Dictionary={}
var time_label:Label
var status:Label
var cycle:Choice
var guide:=Guide.new()
var actual:=1
var tab:=0
var live_hour:Dial
var displayed:=-1
var shade:ShaderMaterial
var dragging:=false
var pending_save:=false

func setup(main:Node,settings_:Dictionary)->void:
	game=main
	options=settings_
	visibility_changed.connect(flush_hidden)
	size=TOTAL
	actual=game.sky.climate.months.max_axis_index()
	var sheet:=get_parent()
	if sheet is Control and sheet.get_child(0) is ColorRect:
		var dim:=sheet.get_child(0) as ColorRect
		shade=ShaderMaterial.new()
		shade.shader=preload("res://game/ui/options_backdrop.gdshader")
		dim.color=Color.WHITE
		dim.material=shade
		dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sheet.resized.connect(fit)
		fit()
	var close:=button(self,"close","",Rect2(564.,18.,54.,54.),game.command.bind("back"))
	close.token("close",close.size*.5,33.)
	close.tooltip_text="Назад  ·  Esc"
	row(self,"tab",["Мир","Настройки","Управление"],Rect2(X,92.,W,53.),"tab")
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
	footer()
	update_time(game.sky.hour,game.sky.climate.description())

func fit()->void:
	shade.set_shader_parameter("page",(42.+X+W)/maxf(1.,get_parent().size.x))

func _draw()->void:
	S.emblem(self,Vector2(X+22.,49.),23.)
	S.label(self,"Мир и настройки",Vector2(X+64.,65.),47,S.LIGHT,600,true)
	for y in [144.,847.]:
		S.rule(self,Vector2(X,y),Vector2(X+W,y),Color(S.LIGHT,.28),1.)
	if tab==0 and live_hour:
		var key:="LB / RB" if Paper.pad else "T"
		var help_:="Переключать разделы" if Paper.pad else "Удерживайте на прогулке, чтобы ускорить время"
		if live_hour.has_focus():
			key="← / →"
			help_="Выбрать время с точностью до минуты"
		var edge:=Paper.key(self,key,Vector2(X,803.),MUTED,18)
		S.label(self,help_,Vector2(edge+12.,809.),19,MUTED,540)

func button(p:Control,kind:String,caption:String,rect:Rect2,action:Callable)->Choice:
	var b:=Choice.new()
	b.setup(kind,caption,rect,action)
	p.add_child(b)
	return b

func row(p:Control,key:String,titles:Array,rect:Rect2,kind:="toggle")->void:
	var spare:=rect.size.x
	if kind=="topic":
		for caption in titles:spare-=S.width(caption,19,670)
	var x:=rect.position.x
	controls[key]=[]
	var index:=0 if key in ["tab","topic"] else int(options[key])
	for i in titles.size():
		var width:=spare/titles.size()+(S.width(titles[i],19,670) if kind=="topic" else .0)
		var box:=Rect2(x,rect.position.y,width,rect.size.y)
		x+=width
		var b:=button(p,kind,titles[i],box,set_choice.bind(key,i))
		b.select(index==i)
		controls[key].append(b)

func select(key:String,index:int)->void:
	for i in controls[key].size():controls[key][i].select(i==index)

func set_choice(key:String,index:int)->void:
	match key:
		"tab":
			if dragging:finish_drag()
			tab=index
			for i in pages.size():pages[i].visible=i==index
			queue_redraw()
		"topic":guide.open(index)
		_:game.setting(key,float(index))
	select(key,index)
	if key=="season":set_cycle()
	if game.get("outing"):game.outing.fx.leaf()

func toggle_cycle()->void:
	var round_year:=int(options.season)!=4
	set_choice("season",4 if round_year else actual)

func set_cycle()->void:
	var on:=int(options.season)==4
	cycle.select(on)
	cycle.tooltip_text="Каждые игровые сутки начинается новый сезон" if on else "Менять сезон каждые игровые сутки"
	select("season",actual if on else int(options.season))

func slider(p:Control,key:String,lo:float,hi:float,step_value:float,y:float)->Dial:
	var s:=Dial.new()
	s.setup(key,lo,hi,step_value,float(options[key]))
	s.size=Vector2(W,88. if key=="hour" else 38.)
	s.position=Vector2(X,y)
	p.add_child(s)
	sliders[key]=s
	s.value_changed.connect(adjust.bind(key))
	s.drag_started.connect(func()->void:dragging=true)
	s.drag_ended.connect(finish_drag)
	return s

func adjust(v:float,key:String)->void:
	# Live preview should not write the entire walk for each pixel dragged.
	# Buttons and keyboard input keep their regular immediate commit.
	if dragging and game.has_method("store"):
		game.setting(key,v,false)
		pending_save=true
	else:game.setting(key,v)
	# The walker is paused, so its normal lens update cannot run. A ride
	# or boarding animation, on the other hand, owns its own camera.
	if key=="fov" and game.get("outing") and game.outing.mode=="":
		if game.town.wheel.embarked<0 and not game.outing.drive.entry.active:
			game.walker.cam.fov=v

func finish_drag(_changed:=false)->void:
	dragging=false
	if pending_save:
		pending_save=false
		game.store()

func flush_hidden()->void:
	if not is_visible_in_tree():finish_drag()

func headline(p:Control,words:String,y:float)->void:
	var title:=UI.text(p,words,X,y,25,S.LIGHT,610)
	title.add_theme_font_override("font",S.type(590,true))

func outdoors(p:Control)->void:
	headline(p,"Время года",164.)
	cycle=button(p,"cycle","Весь год",Rect2(447.,159.,171.,46.),toggle_cycle)
	cycle.token("rotate",Vector2(18.,23.),24.)
	controls.season=[]
	var views:=Views.new()
	for i in 4:
		var words:String=Climate.SEASONS[i]
		var b:=button(p,"season",words,Rect2(X+i*148.,206.,138.,128.),set_choice.bind("season",i))
		b.thumbnail(views.picture("Сезон · "+words),i)
		controls.season.append(b)
	set_cycle()
	headline(p,"Погода",350.)
	status=UI.text(p,"",X+124.,358.,18,MUTED,500,W-124.)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	controls.weather=[]
	for i in Climate.WEATHER.size():
		var title:String=Climate.WEATHER[i]
		var box:=Rect2(X+(i%3)*197.,394.+int(i/3)*56.,188.,47.)
		var b:=button(p,"weather","Облачно" if i==2 else title,box,set_choice.bind("weather",i))
		b.forecast(i)
		if i==0:b.tooltip_text="Погода меняется сама"
		if i==2:b.tooltip_text=title
		controls.weather.append(b)
	select("weather",int(options.weather))
	headline(p,"Время суток",578.)
	time_label=UI.text(p,"",468.,571.,34,S.BRASS,640,150.)
	time_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	live_hour=slider(p,"hour",0,23.+59./60.,1./60.,622.)
	live_hour.accessibility_name="Время суток"
	live_hour.focus_entered.connect(queue_redraw)
	live_hour.focus_exited.connect(queue_redraw)
	row(p,"flow",["Остановить","Медленно","Обычно"],Rect2(X,723.,W,46.))

func settings(p:Control)->void:
	headline(p,"Графика",176.)
	row(p,"quality",["Быстрая","Красивая","Максимум"],Rect2(X,220.,W,48.))
	headline(p,"Прохожие",285.)
	row(p,"people",["Нет","Немного","Много"],Rect2(X,329.,W,48.))
	var y:=406.
	for pair in [["Музыка","music",.0,1.,.02],["Звуки города","world",.0,1.,.02],["Чувствительность мыши","mouse",.3,2.5,.05],["Угол обзора","fov",55.,95.,1.]]:
		var key:String=pair[1]
		var l:=UI.text(p,"",481.,y,23,S.BRASS,630,137.)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		UI.text(p,pair[0],X,y,23,S.LIGHT,560)
		var s:=slider(p,key,pair[2],pair[3],pair[4],y+36.)
		s.accessibility_name=pair[0]
		var value:=func(v:float)->void:l.text=("%d°"%roundi(v)) if key=="fov" else ("%d %%"%roundi(v*100.))
		s.value_changed.connect(value)
		value.call(s.value)
		y+=94.
	UI.text(p,"© Участники OpenStreetMap · ODbL",X,800.,16,MUTED,490)

func help(p:Control)->void:
	row(p,"topic",Guide.TOPICS,Rect2(X,157.,W,47.),"topic")
	p.add_child(guide)
	guide.position=Vector2(X,217.)
	guide.size=Vector2(W,621.)
	guide.mouse_filter=Control.MOUSE_FILTER_IGNORE

func footer()->void:
	controls.links={}
	for item in [["Карта","map","map",X,121.,"Карта города  ·  M"],
			["Занятия","activities","bike",163.,146.,"Круг занятий  ·  Q"],
			["Открытки","album","postcard",321.,162.,"Открытки  ·  O"],
			["Выйти","quit","exit",503.,115.,"Выйти из игры"]]:
		var b:=button(self,"link",item[0],Rect2(item[3],862.,item[4],51.),game.command.bind(item[1]))
		b.token(item[2],Vector2(17.,25.),28.)
		b.tooltip_text=item[5]
		b.accessibility_name=item[5]
		controls.links[item[1]]=b
	controls.links.go=button(self,"go","Продолжить прогулку",Rect2(X,930.,420.,61.),game.command.bind("go"))
	controls.links.back=button(self,"back","Назад",Rect2(X+W-133.,930.,133.,61.),game.command.bind("back"))

func update_time(h:float,condition:String)->void:
	var minute:=mini(1439,roundi(fposmod(h,24.)*60.))
	if minute!=displayed:
		displayed=minute
		time_label.text="%02d:%02d"%[int(minute/60),minute%60]
		if not live_hour.has_focus():live_hour.set_value_no_signal(fposmod(h,24.))
	if status.text!=condition:status.text=condition
	live_hour.season(game.sky.climate.solar_tilt)
	var i:int=game.sky.climate.months.max_axis_index()
	if i!=actual:
		actual=i
		if int(options.season)==4:select("season",actual)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or not game:return
	var pad:=Paper.pad
	Paper.device(e)
	if pad!=Paper.pad:
		guide.queue_redraw()
		controls.links.back.queue_redraw()
		queue_redraw()
	var code:=S.code(e)
	if code==KEY_NONE:return
	var focus:=get_viewport().gui_get_focus_owner()
	if e is InputEventJoypadButton:
		match e.button_index:
			JOY_BUTTON_LEFT_SHOULDER:code=KEY_PAGEUP
			JOY_BUTTON_RIGHT_SHOULDER:code=KEY_PAGEDOWN
			JOY_BUTTON_B,JOY_BUTTON_START:
				get_viewport().set_input_as_handled()
				game.command("back")
				return
	var page:="tab"
	if code in [KEY_LEFT,KEY_RIGHT]:
		if focus:
			if not focus is Choice or focus.kind not in ["tab","topic"]:return
			page=focus.kind
	elif code not in [KEY_PAGEUP,KEY_PAGEDOWN]:
		if not focus and code in [KEY_UP,KEY_DOWN]:
			get_viewport().set_input_as_handled()
			controls.tab[tab].grab_focus()
		return
	var current:=tab if page=="tab" else guide.topic
	var move:=-1 if code in [KEY_PAGEUP,KEY_LEFT] else 1
	var next:=posmod(current+move,controls[page].size())
	get_viewport().set_input_as_handled()
	set_choice(page,next)
	controls[page][next].grab_focus()
