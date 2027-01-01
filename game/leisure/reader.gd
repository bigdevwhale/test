extends Control
## A book floats at the right edge, leaving the view and ambient sound live.
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Icon=preload("res://game/ui/glyph.gd")
const Shelf=preload("res://game/leisure/library.gd")
const Codec=preload("res://game/leisure/ebook.gd")
const Page=preload("res://game/leisure/page.gd")
var library:Shelf
signal page_turned
signal back_to_map
var preparing:=false
var host
var sheet:Control
var page:Page
var gauge:Control
var tracker:Control
var foot:Label
var status:Label
var prompt:Button
var back:Button
var forward:Button
var file:FileDialog
var shelf:=false
var confirm:=""
var loader:=Thread.new()
var file_shown:=false
var message:=""
var transition:Tween
var save_in:=.0
var scroll:ScrollContainer
var y_scroll:=0
var books:Array[Button]=[]
var pad:=false
var page_hint:Label

func setup(context,lib:Shelf,at_map:=false)->void:
	preparing=at_map
	shelf=at_map
	mouse_force_pass_scroll_events=false
	host=context
	library=lib
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not library.open(library.selected):library.open(Shelf.EXAMPLE)
	var shade:=TextureRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil:=GradientTexture2D.new()
	veil.gradient=Gradient.new()
	veil.gradient.offsets=PackedFloat32Array([0.,.39,1.])
	veil.gradient.colors=PackedColorArray([Color("261b17"),Color("1e151236"),Color("1f171494")])
	if preparing:
		veil.gradient.colors=PackedColorArray([Color("261b17"),Color("1e1512c4"),Color("1f1714ce")])
	shade.texture=veil
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(place)
	get_window().files_dropped.connect(dropped)
	redraw()

func place()->void:
	if is_instance_valid(sheet):sheet.position=Vector2(maxf(6.,size.x-sheet.size.x-47.),(size.y-sheet.size.y)*.5).round()

func _exit_tree()->void:
	if loader.is_started():loader.wait_to_finish()
	if library and library.dirty:library.save()

func _process(dt:float)->void:
	if loader.is_started() and not loader.is_alive():
		var result=loader.wait_to_finish()
		if result is Dictionary:message=library.accept(result)
		else:message="Не удалось открыть этот файл"
		shelf=message!=""
		redraw()
	if save_in>.0:
		save_in-=dt
		if save_in<=.0 and library.dirty and not library.save():
			message=library.io_error
			if status:status.text=message

func redraw()->void:
	books.clear()
	page_hint=null
	if is_instance_valid(sheet):
		if is_instance_valid(scroll):y_scroll=scroll.scroll_vertical
		sheet.hide()
		sheet.queue_free()
		scroll=null
		page=null
		confirm=""
	sheet=Control.new()
	add_child(sheet)
	sheet.size=Vector2(812.,1000.)
	place()
	var base:=UI.panel(sheet,Vector2.ZERO,sheet.size,UI.fill(Color("271c18f8"),26,UI.EDGE,1,24))
	Kit.button(base,"",739,15,54,49,close,"close","ghost","Вернуться к карте  ·  R или Esc" if preparing else "Закрыть книгу  ·  R или Esc")
	if shelf:
		collection(base)
	else:
		document(base)
		if message=="" and library.dirty:save_in=.8

func document(base:Control)->void:
	var night:=library.dark
	Kit.button(base,"Мои книги",20,15,181,49,toggle,"library","","Открыть полку  ·  Tab")
	Kit.button(base,"Загрузить",210,15,168,49,choose_file,"load","ghost","Добавить файл с компьютера  ·  Ctrl + O")
	Kit.button(base,"A−",489,15,65,49,change.bind(-2),"","","Уменьшить шрифт",18).disabled=library.pt<=19
	Kit.button(base,"A+",559,15,65,49,change.bind(2),"","","Увеличить шрифт",22).disabled=library.pt>=39
	Kit.button(base,"",641,15,63,49,toggle_light,"sun" if night else "moon","active" if night else "","Дневной режим" if night else "Вечерний режим")
	var paper:=Color("302b29") if night else Color("f6efdb")
	var shade:=Color("aea69e") if night else Color("796349")
	var ink:=Color("eae7d5") if night else Color("45372b")
	var body:=UI.panel(base,Vector2(19.,79.),Vector2(774.,826.),UI.fill(paper,12))
	for j in 17:
		UI.line(body,Vector2(1.+j,10.),Vector2(1.,806.),Color(Color("2e1803"),.10*pow(1.-j/17.,1.04)))
	var record:=library.record(library.current)
	UI.text(body,record.title,52,24,20,ink,630,395.)
	var by:=UI.text(body,record.author,450,26,17,shade,500,266.)
	by.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	UI.line(body,Vector2(52.,65.),Vector2(664.,1.),Color(shade,.27))
	page=Page.new()
	body.add_child(page)
	page.position=Vector2(52.,85.)
	page.size=Vector2(668.,661.)
	page.turn.connect(turn)
	UI.line(body,Vector2(52.,763.),Vector2(664.,1.),Color(shade,.23))
	Icon.create(body,"bookmark",Vector2(60.,791.),20.,shade)
	status=UI.text(body,message if message!="" else "Закладка сохраняется автоматически",80,780,16,shade,500,474.)
	foot=UI.text(body,"",552.,777.,18,ink,600,166.)
	foot.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	back=Kit.button(base,"",20,924,79,56,turn.bind(-1),"prev","","Назад  ·  ←")
	forward=Kit.button(base,"",711,924,81,56,turn.bind(1),"next","gold","Дальше  ·  →")
	page_hint=UI.text(base,"",132,924,16,UI.SECONDARY,500,550.)
	page_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	show_controls(pad)
	tracker=Control.new()
	tracker.position=Vector2(130.,949.)
	tracker.size=Vector2(552.,28.)
	base.add_child(tracker)
	tracker.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tracker.gui_input.connect(scrub)
	UI.panel(tracker,Vector2(0.,13.),Vector2(552.,4.),UI.fill(UI.EDGE,2))
	gauge=UI.panel(tracker,Vector2(0.,13.),Vector2(1.,4.),UI.fill(UI.SEA,2))
	refresh_page(0)

func refresh_page(step:int)->void:
	page.refresh(library)
	var frac:=library.percent(library.current)
	if page.next<0:frac=1.
	gauge.size.x=maxf(0.,roundf(552.*frac))
	foot.text="Конец" if page.next<0 else "%d %%"%int(100.*frac)
	back.disabled=library.place==0
	forward.disabled=page.next<0
	back.modulate.a=.43 if back.disabled else 1.
	forward.modulate.a=.43 if forward.disabled else 1.
	if step==0:return
	if transition and transition.is_valid():transition.kill()
	page.position.x=52.+step*8.
	page.modulate.a=.42
	transition=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	transition.tween_property(page,"position:x",52.,.14)
	transition.tween_property(page,"modulate:a",1.,.14)
	save_in=.65

func scrub(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var ratio:=clampf(e.position.x/tracker.size.x,.0,1.)
		var cursor:=roundi(library.text.length()*ratio)
		if ratio>.999:
			library.move(library.text.length()-1)
			cursor=page.preceding(library)
		library.jump(cursor)
		refresh_page(1)
		tracker.accept_event()

func turn(j:int)->void:
	if not page or shelf:return
	if j>0 and page.next>=0:
		library.move(page.next,true)
	elif j<0 and library.place>0:
		var target:=library.back()
		library.move(target if target>=0 else page.preceding(library))
	else:return
	page_turned.emit()
	refresh_page(j)

func change(amount:int)->void:
	if shelf:return
	library.pt=clampi(library.pt+amount,19,39)
	library.previous.erase(library.current)
	library.dirty=true
	redraw()

func toggle_light()->void:
	library.dark=not library.dark
	library.dirty=true
	redraw()

func toggle()->void:
	if loader.is_started() or file_shown:return
	message=""
	shelf=not shelf
	redraw()

func collection(base:Control)->void:
	Icon.create(base,"library",Vector2(59,63),42.,UI.GOLD)
	UI.text(base,"Мои книги",101,34,41,UI.INK,650)
	Kit.button(base,"К чтению",552,23,160,52,toggle,"book")
	UI.text(base,"Выберите книгу заранее. На прогулке нажмите R." if preparing else "Библиотека на этом компьютере",42,102,20,UI.SECONDARY)
	prompt=Kit.button(base,"Загрузить книгу",42,155,264,63,choose_file,"load","gold","Загрузить книгу  ·  Ctrl + O",20)
	var format_text:=Kit.notice(base,"TXT и FB2 до 16 МБ\nEPUB без защиты до 64 МБ",333,151,414.,71.,18)
	format_text.add_theme_color_override("font_color",UI.INK)
	UI.line(base,Vector2(42.,246.),Vector2(728.,1.),UI.EDGE)
	Kit.notice(base,"Нажмите на название, чтобы продолжить с закладки.",42,247,720.,52.,17)
	scroll=ScrollContainer.new()
	scroll.position=Vector2(31.,308.)
	scroll.size=Vector2(750.,578.)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	base.add_child(scroll)
	var area:=Control.new()
	area.custom_minimum_size=Vector2(721.,library.index.size()*112.)
	scroll.add_child(area)
	var i:=0
	for item:Dictionary in library.index:
		var y:=i*112.
		var id:String=item.id
		var b:=Kit.button(area,"",11,y,622,99,resume_book.bind(id),"","active" if id==library.current else "")
		books.append(b)
		var swatch:Color=[Color("ad6446"),Color("36776f"),Color("a34d2e"),Color("9d7450"),Color("6d506c")][absi(id.hash())%5]
		var cover:=UI.panel(b,Vector2(17,15),Vector2(52.,68.),UI.fill(swatch,5,Color("ffffff38")))
		UI.line(cover,Vector2(5.,1.),Vector2(1.,66.),Color("00000033"))
		Icon.create(cover,"book",Vector2(28.,33.),24.,Color("f8edd3"))
		UI.text(b,item.title,88,18,22,UI.INK,640,431.)
		UI.text(b,item.format+("   ·   "+item.author if item.author!="" else ""),88,54,16,UI.SECONDARY,500,425.)
		var percent:=int(library.percent(id)*100.)
		var l:=UI.text(b,("%d %%"%percent) if percent>0 else "Начало",505,36,17,UI.SEA,520,93.)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		if id!=Shelf.EXAMPLE:
			var action:=Kit.button(area,"",645,y+15,70,68,remove_book.bind(id),"trash","ghost","Убрать копию с полки")
			action.name="item_"+id
		i+=1
	if pad:select_book(0)
	else:scroll.set_deferred("scroll_vertical",y_scroll)
	UI.line(base,Vector2(42.,900.),Vector2(728.,1.),UI.EDGE)
	status=Kit.notice(base,"Можно перетащить файл в это окно. На полке сохраняется только текст книги без иллюстраций." if message.is_empty() else message,42,903,727.,82.,18)
	if message!="":status.add_theme_color_override("font_color",UI.GOLD)
	if loader.is_started():prompt.disabled=true

func remove_book(id:String)->void:
	if loader.is_started() or not shelf:return
	if confirm!=id:
		confirm=id
		status.text="Убрать «%s» с полки? Нажмите на корзину ещё раз. Исходный файл останется на компьютере."%str(library.record(id).title).left(42)
		status.add_theme_color_override("font_color",UI.GOLD)
		return
	message="Книга удалена с полки" if library.forget(id) else "Не удалось удалить копию"
	redraw()

func close()->void:
	if file_shown:return
	if loader.is_started():
		status.text="Подождите, книга загружается…"
		return
	if library.dirty:library.save()
	if preparing:back_to_map.emit()
	else:host.command("go")

func resume_book(id:String)->void:
	if loader.is_started():return
	if not library.open(id):
		status.text="Не удалось открыть текст. Загрузите файл ещё раз."
		return
	shelf=false
	message=""
	redraw()

func choose_file()->void:
	if file_shown or loader.is_started():return
	file=FileDialog.new()
	file.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	file.access=FileDialog.ACCESS_FILESYSTEM
	file.use_native_dialog=true
	file.filters=PackedStringArray(["*.txt,*.fb2,*.epub; Книги для прогулки","*.txt; Текст","*.fb2; FictionBook","*.epub; EPUB"])
	file.title="Добавить книгу на полку"
	file.mode_overrides_title=false
	var documents:=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if DirAccess.dir_exists_absolute(documents):file.current_dir=documents
	file.file_selected.connect(select_path)
	file.canceled.connect(dismiss)
	add_child(file)
	file_shown=true
	file.popup_centered_ratio(.68)

func dropped(paths:PackedStringArray)->void:
	if not is_visible_in_tree() or file_shown or loader.is_started() or paths.is_empty():return
	if paths.size()==1 and paths[0].get_extension().to_lower() in ["txt","fb2","epub"]:
		select_path(paths[0])
	else:
		shelf=true
		message="Перетащите одну книгу в формате TXT, FB2 или EPUB"
		redraw()

func dismiss()->void:
	file_shown=false
	if is_instance_valid(file):file.queue_free()
	file=null

func select_path(path:String)->void:
	dismiss()
	if loader.is_started():return
	shelf=true
	message="Открываю книгу…"
	if loader.start(import_file.bind(path))!=OK:message="Не удалось начать загрузку"
	redraw()

func import_file(path:String)->Dictionary:
	return Codec.new().content(path)

func show_controls(gamepad:bool)->void:
	pad=gamepad
	if page_hint:
		page_hint.text="LB / RB   Листать     X   Полка     B   Назад" if pad else "Листайте колёсиком или стрелками"

func select_book(delta:int)->void:
	if books.is_empty():return
	var index:=books.find(get_viewport().gui_get_focus_owner())
	if index<0:index=library.index.find(library.record(library.current))
	books[posmod(maxi(index,0)+delta,books.size())].grab_focus()

func pad_button(button:JoyButton)->void:
	match button:
		JOY_BUTTON_B:
			if shelf and not preparing:toggle()
			else:close()
		JOY_BUTTON_START:close()
		JOY_BUTTON_X:toggle()
		JOY_BUTTON_A:
			if shelf:
				select_book(0)
				var index:=books.find(get_viewport().gui_get_focus_owner())
				if index>=0:resume_book(library.index[index].id)
			else:turn(1)
		JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP:
			if shelf:select_book(-1)
			else:turn(-1)
		JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN:
			if shelf:select_book(1)
			else:turn(1)
		_:return
	get_viewport().set_input_as_handled()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or file_shown:return
	if e is InputEventJoypadButton:
		if not pad:show_controls(true)
		if e.pressed:pad_button(e.button_index)
		return
	if pad and (e is InputEventKey or e is InputEventMouseButton):show_controls(false)
	if e is InputEventMouseButton and e.pressed and not shelf:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			turn(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			get_viewport().set_input_as_handled()
			return
	if not e is InputEventKey or not e.pressed:return
	var k:int=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	if k==KEY_F11:return
	if k in [KEY_ENTER,KEY_KP_ENTER] and get_viewport().gui_get_focus_owner()!=null:return
	get_viewport().set_input_as_handled()
	if e.echo and k not in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP]:return
	if e.ctrl_pressed and k==KEY_O:
		choose_file()
		return
	match k:
		KEY_ESCAPE:
			if shelf and not preparing:toggle()
			else:close()
		KEY_R:close()
		KEY_TAB:toggle()
		KEY_LEFT,KEY_UP,KEY_PAGEUP:turn(-1)
		KEY_RIGHT,KEY_DOWN,KEY_PAGEDOWN,KEY_SPACE:turn(1)
		KEY_EQUAL,KEY_KP_ADD:change(2)
		KEY_MINUS,KEY_KP_SUBTRACT:change(-2)
		KEY_HOME:
			if page:library.jump(0);refresh_page(-1)
		KEY_END:
			if page:
				library.move(library.text.length()-1)
				library.jump(page.preceding(library))
				refresh_page(1)
