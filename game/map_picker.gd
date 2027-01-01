extends Control
## Opening view and M use one atlas. A selected address, double click and the
## walk button all use the same validated point, including seasonal detours.
const Cartography=preload("res://game/cartography.gd")
const Atlas=preload("res://game/atlas.gd")
const Safe=preload("res://game/destination.gd")
const UI=preload("res://game/ui/skin.gd")
const Icon=preload("res://game/ui/glyph.gd")
const S=preload("res://game/ui/summer.gd")
const Program=preload("res://game/stories/program.gd")
const Prints=preload("res://game/ui/stills.gd")
const MARK:=Color("c9422b")
const MUTED:=Color("5d6369")
const BRANCH:=Color("4b5157")
const RULE:=Color("847d7683")
const HOVER:=Color("24282c14")
const CHOSEN:=Color("24282c33")
const Views=preload("res://game/ui/views.gd")
const TOTAL:=Vector2(1920,1080)
const WIDTH:=569.
const X:=39.
const W:=491.
const N_ROWS:=6
const TABS:=[["Все","",57.],["Парки","grove wheel",87.],["У воды","water",93.],["В городе","civic rotunda pin",115.],["Плёнки","film",99.]]
var prints:=Prints.new()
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
	b.add_theme_font_override("font",S.sign_type(700 if style=="go" else 620) if style!="flat" else UI.font(590))
	b.add_theme_font_size_override("font_size",pt)
	for k in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		var bare:=StyleBoxEmpty.new()
		if k.ends_with("pressed"):bare.content_margin_top=4.
		b.add_theme_stylebox_override(k,bare)
	# The label or the ink lies under the caption, so Button still writes it.
	var face:=Control.new()
	face.show_behind_parent=true
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.size=b.size
	b.add_child(face)
	b.resized.connect(func()->void:face.size=b.size)
	b.draw.connect(face.queue_redraw)
	face.draw.connect(func()->void:surface(face,b,style))
	for k in ["font_color","font_pressed_color","font_hover_color"]:b.add_theme_color_override(k,S.LIGHT if style=="go" else S.INK)
	b.add_theme_color_override("font_disabled_color",Color(UI.MUTED,.59))
	parent.add_child(b)
	b.pressed.connect(handler)
	return b

static func surface(face:Control,b:Button,style:String)->void:
	var area:=Rect2(Vector2.ZERO,b.size)
	var down:=b.is_pressed()
	var hot:=b.is_hovered() and not b.disabled
	if style=="flat":
		if b.has_meta("row"):
			var state:int=b.get_meta("row")
			if state==2:S.marker(face,Rect2(44.,8.,minf(b.get_meta("span",300.)+22.,area.size.x-76.),34.),Color("c9422b1c"),b.position.y)
			elif hot or state==1:S.marker(face,Rect2(44.,12.,minf(b.get_meta("span",300.)+22.,area.size.x-76.),27.),Color("24282c12"),b.position.y)
			if b.get_meta("ruled",true):
				for x in range(56,int(area.size.x)-8,7):face.draw_circle(Vector2(x,area.size.y+.5),.9,Color(MARK,.34),true,-1.,true)
		elif b.has_meta("tab"):
			var chosen:bool=b.get_meta("tab")
			var y:=area.size.y-7.
			if chosen:
				S.pen(face,Vector2(3.,y),Vector2(area.size.x-3.,y-1.),MARK,3.4,area.size.x)
				S.pen(face,Vector2(9.,y+5.),Vector2(area.size.x-12.,y+4.),Color(MARK,.7),1.8,area.size.x*.3)
			elif hot:S.pen(face,Vector2(5.,y),Vector2(area.size.x-5.,y),Color(MARK,.45),2.,area.size.x)
		elif hot:face.draw_circle(area.get_center(),area.size.x*.46,Color(CHOSEN,.3),true,-1.,true)
		return
	# Labels printed on the same paper as the plan.
	var radius:=area.size.y*.5 if area.size.x<area.size.y*1.35 else 7.
	if b.disabled:S.ticket(face,area,Color("c9cccf"),Color(S.INK,.25),.85,radius)
	elif style=="go":S.ticket(face,area,Color("15181b") if down else Color("3a4046") if hot else Color("24282c"),Color(S.LIGHT,.32),1.,radius)
	else:S.ticket(face,area,Color("dfe1e3") if down else Color("ffffff") if hot else Color("f7f7f5"),Color(MARK,.75) if hot else Color(S.INK,.5),1.,radius)

func symbol_button(parent:Control,symbol:String,x:float,y:float,side:float,fn:Callable,tip:String,style:="flat")->Button:
	var b:=action(parent,"",x,y,side,side,fn,20,style)
	b.tooltip_text=tip
	Icon.create(b,symbol,b.size*.5,side*.54,S.INK)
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
	var cover:=UI.line(self,Vector2.ZERO,Vector2(WIDTH,size.y),Color.WHITE)
	var paper:=ShaderMaterial.new()
	paper.shader=preload("res://game/ui/atlas_paper.gdshader")
	cover.material=paper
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
	books.add_theme_constant_override("h_separation",0)
	books.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for key in ["normal","hover","pressed"]:
		var shape:StyleBoxEmpty=books.get_theme_stylebox(key).duplicate()
		shape.content_margin_left=56.
		books.add_theme_stylebox_override(key,shape)
	books.tooltip_text="Выбрать или загрузить книгу перед прогулкой  ·  R"
	Icon.create(books,"library",Vector2(31.,28.),28.,MARK)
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
	compass.draw.connect(func()->void:
		rose(compass,Vector2(30,57)))
	free_hint=UI.panel(self,Vector2.ZERO,Vector2(690,52),StyleBoxEmpty.new())
	free_hint.size=Vector2(560,52)
	free_hint.draw.connect(func()->void:
		S.ticket(free_hint,Rect2(0,0,560,48),Color("f7f7f5"),Color(S.INK,.5))
		mouse_sign(free_hint,Vector2(36,24),false)
		S.label(free_hint,"Выбрать место",Vector2(62,31),20,S.INK,600,true)
		S.diamond(free_hint,Vector2(258,24),3.,MARK)
		mouse_sign(free_hint,Vector2(298,24),true)
		S.label(free_hint,"Повернуть взгляд",Vector2(324,31),20,S.INK,600,true))

## Compass rose in two inks, as on old sheets.
static func rose(c:Control,at:Vector2)->void:
	c.draw_circle(at,38.,Color("fbfbf9d0"),true,-1,true)
	c.draw_arc(at,25.,.0,TAU,64,S.INK,1.2,true)
	c.draw_arc(at,21.5,.0,TAU,64,Color(S.INK,.6),1.,true)
	for i in 8:
		var k:=(i*2+1)%8 if i<4 else (i-4)*2
		var long:=k%2==0
		var tip:=Vector2.UP.rotated(k*PI*.25)*(33. if long else 19.)
		for side:int in [-1,1]:
			var hip:=tip.normalized().rotated(side*PI*.25)*(8.6 if long else 6.)
			var dark:=side==1
			var ink:=(MARK if k==0 else S.INK) if dark else Color("fbfbf9")
			c.draw_colored_polygon(PackedVector2Array([at,at+hip,at+tip]),ink)
			c.draw_polyline(PackedVector2Array([at,at+hip,at+tip,at]),S.INK,1.,true)
	c.draw_string_outline(S.type(720,true),at+Vector2(-8.,-38.),"С",HORIZONTAL_ALIGNMENT_LEFT,-1,24,7,Color("fbfbf9"))
	S.label(c,"С",at+Vector2(0,-38.),24,MARK,720,true,0,.5)

## A mouse with the button to press filled in.
static func mouse_sign(c:Control,at:Vector2,right:bool)->void:
	var body:=S.outline(Rect2(at-Vector2(11,15),Vector2(22,30)),10.5)
	body.append(body[0])
	var side:=1. if right else -1.
	var cheek:=PackedVector2Array([at+Vector2(0,-2)])
	for i in 9:cheek.append(at+Vector2(0,-4.5)+Vector2(side*10.5*sin(i*PI/16.),-10.5*cos(i*PI/16.)))
	cheek.append(at+Vector2(side*10.5,-2))
	c.draw_colored_polygon(cheek,MARK)
	c.draw_polyline(body,S.INK,1.8,true)
	c.draw_line(at+Vector2(-10.5,-2),at+Vector2(10.5,-2),S.INK,1.5,true)
	c.draw_line(at+Vector2(0,-15),at+Vector2(0,-2),S.INK,1.5,true)

func build_search()->void:
	sidebar.draw.connect(func()->void:
		S.emblem(sidebar,Vector2(69,62),31.,MARK)
		S.label(sidebar,"Лениногорск",Vector2(117,74),42,S.INK,620,true)
		S.label(sidebar,"ПЛАН ГОРОДА    •    ТАТАРСТАН",Vector2(119,103),16,MARK,715,false,3)
		# A line to write on, in place of an input box.
		S.pen(sidebar,Vector2(X,188),Vector2(X+W,187),MARK if search.has_focus() else Color(S.INK,.75),2.6 if search.has_focus() else 1.8,2.)
		S.pen(sidebar,Vector2(X,276),Vector2(X+W,276),Color(S.INK,.4),1.2,5.))
	search.focus_entered.connect(sidebar.queue_redraw)
	search.focus_exited.connect(sidebar.queue_redraw)
	symbol_button(sidebar,"close",X+W-42.,32.,48.,cancel,"Закрыть карту  Esc")
	search.position=Vector2(X,132)
	search.size=Vector2(W,65)
	search.placeholder_text="Место, улица или дом"
	search.clear_button_enabled=true
	search.max_length=120
	search.add_theme_font_override("font",S.sign_type(520))
	search.add_theme_font_size_override("font_size",24)
	search.add_theme_color_override("font_color",S.INK)
	search.add_theme_color_override("font_placeholder_color",MUTED)
	search.add_theme_color_override("caret_color",MARK)
	search.add_theme_color_override("clear_button_color",S.INK)
	search.add_theme_color_override("clear_button_color_pressed",MARK)
	search.add_theme_color_override("selection_color",UI.SELECTED)
	search.add_theme_color_override("font_selected_color",UI.INK)
	for k in ["normal","focus"]:
		var st:=StyleBoxEmpty.new()
		st.content_margin_left=48.
		st.content_margin_right=21.
		search.add_theme_stylebox_override(k,st)
	sidebar.add_child(search)
	Icon.create(sidebar,"search",Vector2(X+18.,164.5),29,MARK)
	key_cap=UI.panel(sidebar,Vector2(X+W-42.,146.),Vector2(34.,35.),StyleBoxEmpty.new())
	key_cap.draw.connect(func()->void:S.cap(key_cap,Rect2(0,0,34,34),S.LIGHT,"F",18))
	search.text_changed.connect(find_places)
	search.focus_entered.connect(show_results)
	search.focus_exited.connect(show_results)
	search.text_submitted.connect(func(_value:String)->void:
		if results.size()>0:highlight(cursor))
	search.gui_input.connect(typing)
	var x:=X
	for i in TABS.size():
		var tab:Array=TABS[i]
		if tab[1]=="film" and map.reels.is_empty():continue
		var span:float=tab[2]+(27. if map.reels.is_empty() else .0)
		var item:=action(sidebar,tab[0],x,213,span,45,filter.bind(i),20)
		item.set_meta("tab",false)
		x+=span+10.
		categories.append(item)
	group=UI.text(sidebar,"",X,296.,19,MUTED,650,376.)
	prev=symbol_button(sidebar,"prev",X+W-99,289,44.,page.bind(-1),"Назад")
	next=symbol_button(sidebar,"next",X+W-43,289,44.,page.bind(1),"Дальше")
	issue=Control.new()
	issue.size=Vector2(W,205)
	issue.position=Vector2(X,397)
	issue.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(issue)
	Icon.create(issue,"pin",Vector2(W*.5,30),48,MUTED)
	var msg:=UI.text(issue,"Место не найдено",0,80,27,S.INK,650,W)
	msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var help:=UI.text(issue,"Укажите точку прямо на карте",0,125,21,MUTED,480,W)
	help.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in N_ROWS:
		var y:=344.+i*52.
		var b:=action(sidebar,"",X-9.,y,W+18.,50.,highlight.bind(i))
		b.set_meta("row",0)
		b.set_meta("ruled",i<N_ROWS-1)
		b.gui_input.connect(scroll)
		rows.append(b)
		var art:Control=Icon.create(b,"pin",Vector2(27,25),25)
		icons.append(art)
		captions.append(UI.text(b,"",56.,8.,23,UI.INK,510,W-86.))
		tips.append(Icon.create(b,"next",Vector2(W-8.,25.),20,UI.MUTED))

func build_photo()->void:
	# A print stuck on the page, slightly askew.
	var print_:=Control.new()
	print_.position=Vector2(X,676)
	print_.size=Vector2(W,228)
	print_.pivot_offset=print_.size*.5
	print_.rotation=-.011
	print_.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(print_)
	print_.draw.connect(func()->void:
		S.cast(print_,Rect2(Vector2.ZERO,print_.size),2.,.5,9)
		print_.draw_rect(Rect2(Vector2.ZERO,print_.size),Color("ffffff")))
	var tape:=Control.new()
	tape.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var frame:=UI.panel(print_,Vector2(9,9),Vector2(W-18.,210.),UI.fill(S.NIGHT,1))
	print_.add_child(tape)
	tape.draw.connect(func()->void:
		for side:Array in [[Vector2(28,2),-.62],[Vector2(W-28.,2),.58]]:
			tape.draw_set_transform(side[0],side[1])
			tape.draw_rect(Rect2(-41,-12,82,24),Color("d9dcdcd0"))
			for e in [-41.,39.5]:tape.draw_rect(Rect2(e,-12,1.5,24),Color("b4b9bba0"))
			tape.draw_rect(Rect2(-41,-4,82,5),Color("ffffff50")))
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
	gradient.gradient.colors=PackedColorArray([Color("14161900"),Color("14161973"),Color("141619f4")])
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
	name_label=UI.text(frame,"",18.,120.,28,S.LIGHT,620,W-54.)
	name_label.add_theme_font_override("font",S.sign_type(600))
	details=UI.text(frame,"",20.,166.,19,Color("f2f3f4"),545,W-46.)
	note=UI.text(sidebar,"",X,918.,19,MUTED,550,W)
	go=action(sidebar,"Начать прогулку",X,961.,W,76.,submit,27,"go")
	arrow=Icon.create(go,"arrow",Vector2(W-42.,38.),30,S.LIGHT)
	go.tooltip_text="Enter"
	route=action(sidebar,"Поставить метку",X,961.,213.,76.,mark,20,"map")
	route.tooltip_text="Показать направление, остаться здесь  ·  N"
	route.hide()

func points_here()->bool:
	if data.has("roll"):
		if main.outing.mode=="car":return main.people.social.tips.active==main.cinema.pin_name(data.roll)
		return main.cinema.journal.pier if data.roll=="show" else data.roll==main.cinema.journal.active
	if not main.get("people"):return false
	var guide=main.people.social.tips
	return guide.points_to(data.title,data.point)

func buttons(same:bool)->void:
	var film:=data.has("roll")
	var with_pin:bool=not same and ((film and not data.complete) or (not film and not intro))
	route.visible=with_pin
	route.disabled=go.disabled
	arrow.visible=not with_pin
	if with_pin:
		go.text="К причалу" if data.get("roll","")=="show" else "К находке" if film else "Переместиться"
		go.position.x=X+226.
		go.size.x=W-226.
		go.add_theme_font_size_override("font_size",22)
		if points_here():
			route.text="Скрыть маршрут" if film else "Убрать метку"
			route.tooltip_text="Отменить маршрут  ·  N"
		else:
			var driving:bool=main.get("outing")!=null and main.outing.mode=="car"
			route.text="Проложить путь" if driving else "Идти пешком" if film else "Поставить метку"
			route.tooltip_text="Проложить маршрут по улицам  ·  N" if driving else "Продолжить прогулку к этой точке  ·  N"
	else:
		go.text="К плёнке" if film else "Начать прогулку" if intro else "Продолжить прогулку"
		go.size.x=W
		go.position.x=X
		go.add_theme_font_size_override("font_size",27)

func mark()->void:
	if data.is_empty() or go.disabled or data.title=="Вы здесь":return
	if data.has("roll"):
		if data.complete:return
		if points_here():
			main.cinema.drop()
			main.command("go")
		else:main.cinema.follow(data.roll,false)
		return
	if intro or not main.get("people"):return
	var guide=main.people.social.tips
	if main.get("cinema") and (main.cinema.journal.active!="" or main.cinema.journal.pier or main.cinema.journal.sill):main.cinema.drop()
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

func cancel()->void:main.command("back" if "parent_screen" in main else "go")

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
			filter(posmod(selection+(1 if e.physical_keycode==KEY_RIGHT else -1),categories.size()))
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
	if TABS[index][1]=="film" and not map.reels.is_empty():
		# Retain a selected reel, or open at the first unscreened story.
		var candidate:=0
		for i in range(map.reels.size()-1,-1,-1):
			var entry:=map.reels[i]
			if not entry.complete:candidate=i
			if entry.active or entry.roll==data.get("roll",""):
				candidate=i
				break
		cursor=candidate
		choose(map.reels[candidate],false)
		var area:=Rect2(map.reels[0].point,Vector2.ZERO)
		for entry in map.reels:area=area.expand(entry.point)
		map.set_view(area.get_center(),minf((map.size.x-310.)/area.size.x,(map.size.y-282.)/area.size.y))

func find_places(term:String)->void:
	var query:=Atlas.normalized(term)
	if not term.strip_edges().is_empty():selection=0
	var category:String=TABS[selection][1]
	if category=="film":results=map.reels.duplicate()
	else:
		results=atlas.lookup(term)
		if selection>0:results=results.filter(func(entry:Dictionary)->bool:return category.contains(UI.type_for(entry.title)))
		if not query.is_empty():
			results=results.duplicate()
			for entry:Dictionary in map.reels:
				var movie:Dictionary=Program.CAST[entry.roll]
				var keys:=Atlas.normalized("%s %s %s кинокружок Август плёнка плёнки истории"%[movie.name,movie.place,movie.item])
				if keys.contains(query):results.append(entry)
	map.pick_category=category
	map.queue_redraw()
	for i in categories.size():
		var tab:=categories[i]
		var selected:=i==selection
		for key in ["font_color","font_hover_color"]:tab.add_theme_color_override(key,MARK if selected else S.INK)
		tab.set_meta("tab",selected)
		tab.queue_redraw()
	from_id=0
	cursor=0
	show_results()

func show_results()->void:
	var total:=results.size()
	var plain:=search.text.strip_edges().is_empty()
	key_cap.visible=plain and not search.has_focus()
	group.text=("Места для прогулки" if plain else "Поиск") if total<=N_ROWS else "%s     %d–%d из %d"%["Места" if plain else "Найдено",from_id+1,mini(total,from_id+N_ROWS),total]
	if map.pick_category=="film":group.text="Кинокружок «Август»    ·    1996"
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
		# Only a cut title needs to be told in full.
		rows[i].tooltip_text=title if S.width(title,23,620,true)>W-88. else ""
		var chosen:bool=title==data.get("title","") or (data.has("roll") and data.roll==results[j].get("roll",""))
		var hot:=i==cursor and search.has_focus()
		var glyph:="film" if results[j].has("roll") else "house" if results[j].has("address") else "road" if results[j].has("street") else UI.type_for(title)
		var base:Color={"water":Color("33727d"),"rotunda":MARK,"film":MARK,"grove":Color("4f7140"),"civic":Color("5f6973"),"wheel":Color("8c5a86")}.get(glyph,MUTED)
		var checked:bool=results[j].get("complete",false)
		icons[i].set_glyph(glyph,MARK if chosen else base)
		tips[i].set_glyph("check" if chosen or checked else "next",MARK if chosen else BRANCH if checked else MUTED)
		rows[i].set_meta("row",2 if chosen else 1 if hot else 0)
		rows[i].set_meta("span",S.width(title,23,620 if chosen or hot else 500,true))
		rows[i].queue_redraw()
		captions[i].add_theme_font_override("font",S.sign_type(620 if chosen or hot else 500))
		captions[i].add_theme_color_override("font_color",MARK if chosen else S.INK)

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
	var film:=entry.has("roll")
	map.active_name=entry.title
	map.active_point=corrected
	name_label.text=Program.CAST[entry.roll].name if film else entry.title
	var pt:=28
	while pt>21 and S.width(name_label.text,pt,615,false)>W-60.:pt-=1
	name_label.add_theme_font_size_override("font_size",pt)
	details.text=""
	var texture:=prints.still(entry.roll) if film else views.picture(entry.title)
	var nearby:=""
	if same:
		var best:=32.*32.
		for it:Dictionary in atlas.places:
			var value:=p.distance_squared_to(it.point)
			if value>=best:continue
			var candidate:=views.picture(it.title)
			if not candidate:continue
			texture=candidate
			nearby=it.title
			best=value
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
	var label:="Начало прогулки" if intro else "Ваше место на карте" if same else "Здесь можно пройти"
	if entry.has("address"):label="Дом и двор"
	elif entry.has("street"):label="Улица"
	elif entry.get("album",false):label="В альбоме" if map.seen.has(entry.title) else "Здесь можно снять открытку"
	if film:label=Program.CAST[entry.roll].place
	elif not nearby.is_empty():label="Рядом   ·   "+nearby
	details.text=label+("    ·    "+km+" от вас" if not intro and not same else "")
	tracking.tooltip_text="Показать место     "+Atlas.coords(corrected)
	note.text="Двойной щелчок сразу переносит на место"
	var diff:=corrected.distance_to(p)
	if diff>.7:
		note.text="Свободный проход в %d м от метки"%maxi(1,roundi(diff))
	elif same:note.text="Выберите любую точку на карте"
	elif film:
		note.text="Снято   ·   Письма и повтор истории" if entry.complete else "Август   ·   "+main.cinema.location(entry.roll).name
	elif entry.title=="Колесо обозрения":note.text="Нажмите E у входа, чтобы прокатиться"
	elif entry.title=="Чёрная ротонда":note.text="Нажмите E у подножия, чтобы подняться"
	buttons(same)
	map.queue_redraw()
	show_results()

func submit()->void:
	if data.is_empty() or go.disabled:return
	if data.title=="Вы здесь":cancel()
	elif data.has("roll"):
		if data.complete:main.cinema.book(data.roll)
		else:main.cinema.follow(data.roll,true)
	else:main.travel(data)
