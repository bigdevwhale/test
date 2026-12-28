extends Control
## Opening view and M use one atlas. A selected address, double click and the
## walk button all use the same validated point, including seasonal detours.
const Cartography=preload("res://game/cartography.gd")
const Atlas=preload("res://game/atlas.gd")
const Safe=preload("res://game/destination.gd")
const UI=preload("res://game/ui/skin.gd")
const Icon=preload("res://game/ui/glyph.gd")
const Views=preload("res://game/ui/views.gd")
const TOTAL:=Vector2(1920,1080)
const WIDTH:=569.
const X:=39.
const W:=491.
const N_ROWS:=6
const TABS:=[["Все","",77.],["Парки","grove wheel",114.],["У воды","water",120.],["В городе","civic rotunda pin",150.]]
var map:=Cartography.new()
var sidebar:=Control.new()
var search:=LineEdit.new()
var key_cap:Control
var group:Label
var results:Array[Dictionary]=[]
var rows:Array[Button]=[]
var captions:Array[Label]=[]
var icons:Array[Control]=[]
var tips:Array[Control]=[]
var categories:Array[Button]=[]
var next:Button
var prev:Button
var go:Button
var arrow:Control
var route:Button
var name_label:Label
var details:Label
var note:Label
var photo:TextureRect
var backdrop:Control
var views:=Views.new()
var data:={}
var intro:bool
var from_id:=0
var cursor:=0
var selection:=0
var main:Node
var atlas:Atlas
var free_hint:Control
var compass:Control
var zooms:Control
var tracking:Button
var options:Control
var issue:Control
var books:Button

static func action(parent:Control,words:String,x:float,y:float,w:float,h:float,handler:Callable,pt:=20,style:="flat")->Button:
	var b:=Button.new()
	b.text=words
	b.size=Vector2(w,h)
	b.position=Vector2(x,y)
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",UI.font(680 if style=="go" else 590))
	b.add_theme_font_size_override("font_size",pt)
	var cta:=style=="go"
	var panel:=style=="map"
	var st:=UI.fill(UI.GOLD if cta else Color("10222fed") if panel else Color.TRANSPARENT,13,UI.EDGE if panel else Color.TRANSPARENT,1,7 if panel else 0)
	b.add_theme_stylebox_override("normal",st)
	b.add_theme_stylebox_override("hover",UI.fill(Color("ffdd91") if cta else Color("23404e"),12))
	b.add_theme_stylebox_override("pressed",UI.fill(Color("e6ad58") if cta else Color("2a4957"),12))
	b.add_theme_stylebox_override("disabled",UI.fill(UI.EDGE if cta else Color.TRANSPARENT,12))
	for k in ["font_color","font_pressed_color","font_hover_color"]:b.add_theme_color_override(k,UI.NIGHT if cta else UI.INK)
	b.add_theme_color_override("font_disabled_color",Color(UI.MUTED,.59))
	parent.add_child(b)
	b.pressed.connect(handler)
	return b

func symbol_button(parent:Control,symbol:String,x:float,y:float,side:float,fn:Callable,tip:String,style:="flat")->Button:
	var b:=action(parent,"",x,y,side,side,fn,20,style)
	b.tooltip_text=tip
	Icon.create(b,symbol,b.size*.5,side*.54,UI.INK)
	return b

func setup(game:Node,directory:Atlas,startup:bool)->void:
	main=game
	intro=startup
	atlas=directory
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	if size.x<1.:size=TOTAL
	map.size=Vector2(maxf(size.x-WIDTH,940.),maxf(1080.,size.y))
	map.position=Vector2(WIDTH,0.)
	add_child(map)
	map.setup(main,directory,intro)
	map.picked.connect(func(it:Dictionary,quick:bool)->void:
		choose(it,false)
		if quick:submit())
	map.turned.connect(func(angle:float)->void:
		data.yaw=angle
		data.pitch=.0)
	build_map_tools()
	var cover:=UI.panel(self,Vector2.ZERO,Vector2(WIDTH,size.y),UI.fill(UI.NIGHT,0,Color.TRANSPARENT,1,23))
	cover.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	cover.offset_top=0
	cover.offset_bottom=0
	cover.offset_right=WIDTH
	sidebar.size=Vector2(WIDTH,1080.)
	sidebar.mouse_filter=Control.MOUSE_FILTER_STOP
	sidebar.gui_input.connect(scroll)
	add_child(sidebar)
	build_search()
	build_photo()
	resized.connect(on_size)
	on_size()
	find_places("")
	if intro:choose(atlas.places[0],false)
	else:choose(Atlas.as_place("Вы здесь",map.me,map.orientation,main.walker.pitch),false)

func on_size()->void:
	if size.x<WIDTH:return
	sidebar.position.y=maxf(.0,floorf((size.y-1080.)*.5))
	map.size=Vector2(size.x-WIDTH,size.y)
	zooms.position=Vector2(size.x-104.,40.)
	compass.position=Vector2(size.x-103.,size.y-181.)
	free_hint.position=Vector2(WIDTH+floorf((map.size.x-free_hint.size.x)*.5),size.y-115.)
	free_hint.visible=map.size.x>=1200.
	map.reserve=[Rect2(23.,23.,options.size.x+22.,74.),Rect2(map.size.x-116.,25.,92.,202.),
		Rect2(15.,size.y-96.,205.,91.),Rect2(map.size.x-342.,size.y-59.,335.,56.),
		Rect2(map.size.x-111.,size.y-190.,89.,130.)]
	if free_hint.visible:map.reserve.append(Rect2(free_hint.position-map.position,free_hint.size).grow(9))
	map.queue_redraw()

func build_map_tools()->void:
	options=Control.new()
	options.position=Vector2(WIDTH+38.,40.)
	options.size=Vector2(633 if not intro else 491,56.)
	options.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(options)
	action(options,"Весь город",0,0,161,56,func()->void:map.set_view(map.extent.get_center(),map.min_scale),21,"map")
	action(options,"Центр",172,0,121,56,func()->void:map.set_view(map.CENTER,map.CITY_SCALE),21,"map")
	if not intro:
		action(options,"Где я",304,0,131,56,func()->void:map.set_view(map.me,maxf(1.43,map.scale_px)),21,"map")
	books=action(options,"Мои книги",446. if not intro else 304.,0.,187.,56.,main.hud.read_book,20,"map")
	books.add_theme_stylebox_override("normal",UI.fill(Color("1d373dec"),13,Color("3f605f"),1,7))
	books.add_theme_constant_override("h_separation",0)
	books.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for key in ["normal","hover","pressed"]:
		var shape:StyleBoxFlat=books.get_theme_stylebox(key).duplicate()
		shape.content_margin_left=56.
		books.add_theme_stylebox_override(key,shape)
	books.tooltip_text="Выбрать или загрузить книгу перед прогулкой  ·  R"
	Icon.create(books,"library",Vector2(31.,28.),28.,UI.SEA)
	zooms=Control.new()
	zooms.size=Vector2(62,202)
	zooms.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(zooms)
	symbol_button(zooms,"plus",0,0,62,func()->void:map.zoom(1.56),"Приблизить  +","map")
	symbol_button(zooms,"minus",0,69,62,func()->void:map.zoom(1./1.56),"Отдалить  −","map")
	tracking=symbol_button(zooms,"locate",0,143,62,focus_place,"Показать выбранное место","map")
	compass=Control.new()
	compass.size=Vector2(60,102)
	compass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(compass)
	UI.text(compass,"С",22.,.0,22,UI.INK,680)
	compass.draw.connect(func()->void:
		compass.draw_circle(Vector2(30,57),31.,Color("0c1922b4"),true,-1,true)
		compass.draw_arc(Vector2(30,57),30.,.0,TAU,55,Color("91afbe7e"),1.4,true)
		compass.draw_colored_polygon(PackedVector2Array([Vector2(30,34),Vector2(22,57),Vector2(38,57)]),UI.GOLD)
		compass.draw_colored_polygon(PackedVector2Array([Vector2(30,80),Vector2(22,57),Vector2(38,57)]),UI.MUTED))
	free_hint=UI.panel(self,Vector2.ZERO,Vector2(690,52),UI.fill(Color("0b1922ee"),26,UI.EDGE))
	var hint:=UI.text(free_hint,"Щелчок для выбора места   ·   Правая кнопка для поворота",8.,11.,20,UI.INK,500,674)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func build_search()->void:
	Icon.create(sidebar,"logo",Vector2(66,66),52,UI.GOLD)
	UI.text(sidebar,"Лениногорск",114.,22.,42,UI.INK,690)
	UI.text(sidebar,"Р Е С П У Б Л И К А   Т А Т А Р С Т А Н",117.,81.,15,UI.SEA,660)
	symbol_button(sidebar,"close",X+W-42.,32.,48.,cancel,"Закрыть карту  Esc")
	search.position=Vector2(X,132)
	search.size=Vector2(W,65)
	search.placeholder_text="Место, улица или дом"
	search.clear_button_enabled=true
	search.max_length=120
	search.add_theme_font_override("font",UI.font(510))
	search.add_theme_font_size_override("font_size",24)
	search.add_theme_color_override("font_color",UI.INK)
	search.add_theme_color_override("font_placeholder_color",UI.SECONDARY)
	search.add_theme_color_override("caret_color",UI.GOLD)
	search.add_theme_color_override("selection_color",UI.SELECTED)
	search.add_theme_color_override("font_selected_color",UI.INK)
	for k in ["normal","focus"]:
		var st:=UI.fill(UI.BASE,15,UI.EDGE if k=="normal" else UI.SEA,2)
		st.content_margin_left=59.
		st.content_margin_right=21.
		search.add_theme_stylebox_override(k,st)
	sidebar.add_child(search)
	Icon.create(sidebar,"search",Vector2(X+30.,164.5),27,UI.SECONDARY)
	key_cap=UI.panel(sidebar,Vector2(X+W-53.,148.),Vector2(33.,33.),UI.fill(UI.TILE,7,UI.EDGE))
	UI.text(key_cap,"F",11.,3.,18,UI.SECONDARY,610)
	search.text_changed.connect(find_places)
	search.focus_entered.connect(show_results)
	search.focus_exited.connect(show_results)
	search.text_submitted.connect(func(_value:String)->void:
		if results.size()>0:highlight(cursor))
	search.gui_input.connect(typing)
	var x:=X
	for i in TABS.size():
		var tab:Array=TABS[i]
		var item:=action(sidebar,tab[0],x,216,tab[2],43,filter.bind(i),20)
		x+=tab[2]+10.
		categories.append(item)
	UI.line(sidebar,Vector2(X,281),Vector2(W,1),UI.EDGE)
	group=UI.text(sidebar,"",X,299.,18.,UI.SECONDARY,625,354.)
	prev=symbol_button(sidebar,"prev",X+W-99,289,44.,page.bind(-1),"Назад")
	next=symbol_button(sidebar,"next",X+W-43,289,44.,page.bind(1),"Дальше")
	issue=Control.new()
	issue.size=Vector2(W,205)
	issue.position=Vector2(X,397)
	issue.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(issue)
	Icon.create(issue,"pin",Vector2(W*.5,30),48,UI.MUTED)
	var msg:=UI.text(issue,"Место не найдено",0,80,27,UI.INK,650,W)
	msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var help:=UI.text(issue,"Укажите точку прямо на карте",0,125,21,UI.SECONDARY,480,W)
	help.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in N_ROWS:
		var y:=344.+i*52.
		var b:=action(sidebar,"",X-9.,y,W+18.,50.,highlight.bind(i))
		b.gui_input.connect(scroll)
		rows.append(b)
		var art:Control=Icon.create(b,"pin",Vector2(27,25),25)
		icons.append(art)
		captions.append(UI.text(b,"",56.,8.,23,UI.INK,510,W-86.))
		tips.append(Icon.create(b,"next",Vector2(W-8.,25.),20,UI.MUTED))

func build_photo()->void:
	var frame:=UI.panel(sidebar,Vector2(X,678),Vector2(W,224),UI.fill(UI.BASE,15))
	frame.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	backdrop=UI.line(frame,Vector2.ZERO,frame.size,UI.BASE)
	var topographic:=ShaderMaterial.new()
	topographic.shader=preload("res://game/sh/contours.gdshader")
	topographic.set_shader_parameter("elevation",main.world.tex.outer_height)
	backdrop.material=topographic
	Icon.create(backdrop,"locate",Vector2(W*.5,68),69,UI.SEA)
	photo=TextureRect.new()
	photo.size=frame.size
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(photo)
	var gradient:=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("05152000"),Color("06111e73"),Color("06141dfc")])
	gradient.gradient.offsets=PackedFloat32Array([0.,.49,1.])
	gradient.fill_from=Vector2(.5,.345)
	gradient.fill_to=Vector2(.5,1.)
	gradient.width=8
	gradient.height=160
	var shade:=TextureRect.new()
	shade.size=frame.size
	shade.texture=gradient
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(shade)
	name_label=UI.text(frame,"",21.,139.,27,UI.INK,710,W-42.)
	details=UI.text(frame,"",23.,181.,18,Color("d4e4ee"),520,W-46.)
	note=UI.text(sidebar,"",X,916.,19,UI.SECONDARY,500,W)
	go=action(sidebar,"Начать прогулку",X,961.,W,76.,submit,27,"go")
	arrow=Icon.create(go,"arrow",Vector2(W-42.,38.),30,UI.NIGHT)
	go.tooltip_text="Enter"
	route=action(sidebar,"Поставить метку",X,961.,213.,76.,mark,20,"map")
	route.tooltip_text="Показать направление, остаться здесь  ·  N"
	route.hide()

func points_here()->bool:
	var guide=main.people.social.tips
	return guide.points_to(data.title,data.point)

func buttons(same:bool)->void:
	var with_pin:=not intro and not same
	route.visible=with_pin
	route.disabled=go.disabled
	arrow.visible=not with_pin
	if with_pin:
		go.text="Переместиться"
		go.position.x=X+226.
		go.size.x=W-226.
		go.add_theme_font_size_override("font_size",22)
		if points_here():
			route.text="Убрать метку"
			route.tooltip_text="Отменить маршрут  ·  N"
		else:
			var driving:bool=main.outing.mode=="car"
			route.text="Проложить путь" if driving else "Поставить метку"
			route.tooltip_text="Проложить маршрут по улицам  ·  N" if driving else "Продолжить прогулку к этой точке  ·  N"
	else:
		go.text="Начать прогулку" if intro else "Продолжить прогулку"
		go.size.x=W
		go.position.x=X
		go.add_theme_font_size_override("font_size",27)

func mark()->void:
	if data.is_empty() or go.disabled or intro or data.title=="Вы здесь":return
	var guide=main.people.social.tips
	if points_here():guide.follow("")
	else:guide.waypoint(data.title,data.point)
	main.store()
	main.command("go")

func current_route()->void:
	if map.driving_line.size()<2 or not map.walking_goal.is_finite():return
	var bounds:Rect2=map.trip_bounds().grow(12.)
	var ratio:=minf((map.size.x-261.)/bounds.size.x,(map.size.y-306.)/bounds.size.y)
	map.set_view(bounds.get_center(),minf(4.5,ratio))
	var guide=main.outing.guide
	var journey=main.outing.route
	note.text=guide.metres(journey.distance)+" за рулём"
	if journey.walk>10.:note.text+="    ·    "+guide.metres(journey.walk)+" пешком"

func cancel()->void:main.command("go")

func focus_place()->void:
	if data.is_empty() or go.disabled:return
	map.set_view(data.point,maxf(map.scale_px,1.86))

func _unhandled_key_input(e:InputEvent)->void:
	if not is_visible_in_tree() or not (e is InputEventKey and e.pressed) or search.has_focus():return
	match e.physical_keycode:
		KEY_R:main.hud.read_book()
		KEY_O:
			if not e.ctrl_pressed:return
			main.hud.read_book()
			if main.hud.reader:main.hud.reader.choose_file()
		KEY_N:mark()
		KEY_F:search.grab_focus()
		KEY_ENTER,KEY_KP_ENTER:submit()
		KEY_EQUAL,KEY_KP_ADD:map.zoom(1.5)
		KEY_MINUS,KEY_KP_SUBTRACT:map.zoom(1./1.5)
		KEY_PAGEUP:page(-1)
		KEY_PAGEDOWN:page(1)
		KEY_UP,KEY_DOWN:
			if results.is_empty():return
			var idx:=clampi(from_id+cursor+(1 if e.physical_keycode==KEY_DOWN else -1),0,results.size()-1)
			from_id=(idx/N_ROWS)*N_ROWS
			highlight(idx%N_ROWS)
		KEY_LEFT,KEY_RIGHT:
			filter(posmod(selection+(1 if e.physical_keycode==KEY_RIGHT else -1),TABS.size()))
		KEY_SLASH:search.grab_focus()
		KEY_HOME:focus_place()
		_:return
	get_viewport().set_input_as_handled()

func typing(e:InputEvent)->void:
	if not e is InputEventKey or not e.pressed:return
	match e.keycode:
		KEY_ESCAPE:
			search.release_focus()
			search.accept_event()
		KEY_DOWN,KEY_UP:
			if not results.is_empty():
				var delta:=1 if e.keycode==KEY_DOWN else -1
				var idx:=clampi(from_id+cursor+delta,0,results.size()-1)
				from_id=(idx/N_ROWS)*N_ROWS
				cursor=idx%N_ROWS
				show_results()
			search.accept_event()

func scroll(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:page(-1)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:page(1)
		else:return
		accept_event()

func page(dir:int)->void:
	from_id=clampi(from_id+N_ROWS*dir,0,maxi(0,((results.size()-1)/N_ROWS)*N_ROWS))
	cursor=0
	show_results()

func filter(index:int)->void:
	selection=index
	search.text=""
	search.release_focus()
	find_places("")

func find_places(term:String)->void:
	results=atlas.lookup(term)
	if not term.strip_edges().is_empty():selection=0
	var category:String=TABS[selection][1]
	if selection>0:results=results.filter(func(entry:Dictionary)->bool:return category.contains(UI.type_for(entry.title)))
	map.pick_category=category
	map.queue_redraw()
	for i in categories.size():
		var tab:=categories[i]
		var selected:=i==selection
		tab.add_theme_color_override("font_color",UI.SEA if selected else UI.SECONDARY)
		tab.add_theme_stylebox_override("normal",UI.fill(UI.SELECTED if selected else UI.BASE,12))
	from_id=0
	cursor=0
	show_results()

func show_results()->void:
	var total:=results.size()
	var plain:=search.text.strip_edges().is_empty()
	key_cap.visible=plain and not search.has_focus()
	group.text=("Места для прогулки" if plain else "Поиск") if total<=N_ROWS else "%s     %d–%d из %d"%["Места" if plain else "Найдено",from_id+1,mini(total,from_id+N_ROWS),total]
	prev.visible=total>N_ROWS
	next.visible=total>N_ROWS
	prev.disabled=from_id==0
	next.disabled=from_id+N_ROWS>=total
	prev.modulate.a=.36 if prev.disabled else 1.
	next.modulate.a=.36 if next.disabled else 1.
	issue.visible=total==0
	for i in N_ROWS:
		var j:=from_id+i
		rows[i].visible=j<total
		if j>=total:continue
		var title:String=results[j].title
		captions[i].text=title
		rows[i].tooltip_text=title
		var chosen:bool=title==data.get("title","")
		var hot:=i==cursor and search.has_focus()
		var glyph:="house" if results[j].has("address") else UI.type_for(title)
		var base:Color=map.type_colors.get(glyph,UI.SECONDARY)
		icons[i].set_glyph(glyph,UI.GOLD if chosen else base)
		tips[i].set_glyph("check" if chosen else "next",UI.GOLD if chosen else UI.MUTED)
		rows[i].add_theme_stylebox_override("normal",UI.fill(Color("263438") if chosen else UI.TILE if hot else Color.TRANSPARENT,11))
		captions[i].add_theme_font_override("font",UI.font(650 if chosen or hot else 490))
		captions[i].add_theme_color_override("font_color",UI.GOLD if chosen else UI.INK)

func highlight(i:int)->void:
	if i<0 or from_id+i>=results.size():return
	cursor=i
	search.release_focus()
	choose(results[from_id+i],true)

func choose(entry:Dictionary,center_on:bool)->void:
	entry=Safe.seasonal(main.walker.town,entry)
	var p:Vector2=entry.point
	data=entry.duplicate()
	var same:bool=entry.title=="Вы здесь"
	var corrected:=p if same else Safe.resolve(main.walker,p)
	map.active_name=entry.title
	map.active_point=corrected
	name_label.text=entry.title
	details.text=""
	var texture:=views.picture(entry.title)
	photo.texture=texture
	photo.visible=texture!=null
	backdrop.visible=not photo.visible
	go.disabled=not corrected.is_finite()
	tracking.disabled=go.disabled
	if go.disabled:
		buttons(same)
		note.text="Проход закрыт. Выберите место рядом."
		map.queue_redraw()
		show_results()
		return
	if entry.has("address") or entry.has("sight"):
		var direction:Vector2=corrected-entry.get("address",entry.get("sight"))
		if direction.length()>.3:
			data.yaw=atan2(direction.x,direction.y)
	data.point=corrected
	map.active_yaw=data.yaw
	if center_on:
		map.set_view(corrected,maxf(map.scale_px,5.62 if entry.has("address") else 3.04 if entry.has("sight") else 1.94 if entry.has("street") else 1.51))
	var distance:float=corrected.distance_to(map.me)
	var km:="%.1f км"%(distance/1000.) if distance>1000 else "%d м"%roundi(distance)
	details.text=Atlas.coords(corrected)+("    ·    "+km+" от вас" if not intro and not same else "")
	note.text="Двойной щелчок сразу переносит на место"
	var diff:=corrected.distance_to(p)
	if diff>.7:
		note.text="Свободный проход в %d м от метки"%maxi(1,roundi(diff))
	elif same:note.text="Выберите любую точку на карте"
	elif entry.title=="Колесо обозрения":note.text="Нажмите E у входа, чтобы прокатиться"
	elif entry.title=="Чёрная ротонда":note.text="Нажмите E у подножия, чтобы подняться"
	buttons(same)
	map.queue_redraw()
	show_results()

func submit()->void:
	if data.is_empty() or go.disabled:return
	if data.title=="Вы здесь":cancel()
	else:main.travel(data)
