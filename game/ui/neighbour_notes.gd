extends Control
## A small walking notebook. Streets, water and positions share the atlas
## coordinates, so a sketch also works when standing outside the centre.
const Book:=preload("res://game/ui/journal_book.gd")
const Drawing:=preload("res://game/ui/journal_sketch.gd")
const Tales:=preload("res://game/ui/stories_page.gd")
const S:=Book.S
const FOLIO:=7
const PER_PAGE:=6
var game
var tips
var page:=0
var box:=Book.new()
var body:Control
var entries:Array=[]
var picked:=""
var here:=Vector2.ZERO
var gallery:=false
var picture_index:=0
var heading:Label
var status:Label
var switcher:Button
var artists
var photos:=false
var photo_index:=0
var moments
var other_tab:Button
var stories_tab:Button
var stories:=false
var story_index:=0
var enter_text:="Отметить место"
var secrets
var header:Array[Button]=[]

func setup(context)->void:
	game=context
	tips=game.people.social.tips
	artists=game.people.painters
	moments=game.people.social.moments
	secrets=game.people.social.secrets
	stories=not secrets.recent.is_empty() and moments.recent<0 and game.people.social.show_sketch<0
	story_index=maxi(0,secrets.CODES.find(secrets.recent))
	photos=moments.recent>=0
	photo_index=maxi(0,moments.recent)
	if not photos:
		for i in moments.SUBJECTS.size():
			if not moments.progress.has(moments.SUBJECTS[i][0]):
				photo_index=i
				break
	gallery=game.people.social.show_sketch>=0
	picture_index=maxi(0,game.people.social.show_sketch)
	if not gallery:
		for i in artists.SITES.size():
			var title:String=artists.SITES[i][0]
			if title==tips.active:
				picture_index=i
				break
			if game.sketches.has(title):picture_index=i
	here=Town.v2(game.walker.position)
	entries=tips.saved.keys()
	entries.reverse()
	picked=tips.active if entries.has(tips.active) else (entries[0] if not entries.is_empty() else "")
	page=maxi(0,floori(float(entries.find(picked))/PER_PAGE))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	add_child(box)
	resized.connect(place)
	place()
	box.tab(0,advice)
	stories_tab=box.tab(1,toggle_stories)
	switcher=box.tab(2,toggle_gallery)
	other_tab=box.tab(3,toggle_photos)
	header.append(Book.hit(box,Rect2(970.,-74.,325.,61.),game.command.bind("stories"),box.film))
	header.append(Book.hit(box,Rect2(1367.,-76.,154.,61.),game.command.bind("back"),box.back))
	heading=Book.title(box,Vector2(66.,88.),"",37,655)
	status=Book.title(box,Vector2(69.,145.),"",19,590,612.,Book.MUTED,false)
	refresh()

func place()->void:
	var sc:=minf((size.x-110.)/(Book.W+46.),(size.y-65.)/(Book.H+166.))
	sc=clampf(sc,.18,1.08)
	box.scale=Vector2.ONE*sc
	box.position=((size-box.size*sc)*.5).round()
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("10201d42"))
	draw_set_transform(box.position,.0,box.scale)
	var y:=Book.H+63.
	var section:="LB  RB" if box.gamepad else "Tab"
	var accept:="A" if box.gamepad else "Enter"
	if not (stories or photos or gallery) and entries.is_empty():
		S.hint(self,section,"Сменить раздел",Vector2(546.,y),S.LIGHT,19)
		S.hint(self,accept,"Закрыть",Vector2(821.,y),S.LIGHT,19)
		return
	var pos:=S.hint(self,section,"Раздел",Vector2(291.,y),S.LIGHT,19)
	pos=S.hint(self,"← →","Листать",Vector2(pos+63.,y),S.LIGHT,19)
	pos=S.hint(self,"↑ ↓","Выбрать",Vector2(pos+63.,y),S.LIGHT,19)
	S.hint(self,accept,enter_text,Vector2(pos+63.,y),S.LIGHT,19)

func drawing(kind:int,at:=Vector2(814.,66.),area:=Vector2(631.,426.))->Control:
	var art:=Drawing.new()
	art.position=at
	art.size=area
	art.kind=kind
	body.add_child(art)
	return art

func advice()->void:
	stories=false
	gallery=false
	photos=false
	game.people.social.show_sketch=-1
	moments.recent=-1
	secrets.recent=""
	refresh()

func refresh()->void:
	if body:
		body.hide()
		body.queue_free()
	enter_text="Отметить место"
	body=Control.new()
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.size=box.size
	box.add_child(body)
	box.open_section(1 if stories else (2 if gallery else (3 if photos else 0)),game)
	queue_redraw()
	if stories:
		heading.text="Городские байки"
		status.text="Разгадано  %d из 3"%secrets.count()
		var sheet:=Tales.new()
		body.add_child(sheet)
		sheet.populate(self)
	elif photos:
		heading.text="Город в кадре"
		status.text="Снято  %d из %d"%[moments.progress.size(),moments.SUBJECTS.size()]
		photographs()
	elif gallery:
		var count:=0
		for site in artists.SITES:
			if game.sketches.has(site[0]):count+=1
		heading.text="Город в этюдах"
		status.text="Собрано  %d из %d"%[count,artists.SITES.size()]
		paintings()
	else:
		heading.text="Советы горожан"
		status.text="Посещено  %d из %d"%[tips.discovered(),entries.size()] if not entries.is_empty() else "Пока нет записей"
		if entries.is_empty():blank()
		else:places()

func blank()->void:
	Book.title(body,Vector2(70.,226.),"С чего начать?",32,620,611.,Book.RUST)
	Book.note(body,Vector2(72.,307.),"Подойдите к прохожему, посмотрите на него и завяжите разговор.",24,512.,Book.INK,true)
	var instructions:=[["V","Поздороваться"],["Z","Поболтать"],["X","Узнать, что посмотреть"]]
	var legend:=Control.new()
	legend.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(legend)
	legend.draw.connect(func()->void:
		for i in 3:
			var p:=Vector2(77.,470.+78.*i)
			S.hint(legend,instructions[i][0],instructions[i][1],p,Book.SAGE,25)
			S.rule(legend,p+Vector2(-5.,37.),p+Vector2(570.,37.),Book.RULE)
	)
	drawing(-1,Vector2(812.,116.),Vector2(648.,422.))
	Book.title(body,Vector2(852.,533.),"У нижнего пруда",31,640)
	Book.note(body,Vector2(853.,600.),"По совету прохожего здесь появится схема прогулки. Любое место можно отметить на карте.",22,535.,Book.MUTED,true)
	Book.action(body,959.,361.,"Закрыть дневник",game.command.bind("back"),true,"walk")

func places()->void:
	if tips.active==picked:enter_text="Снять метку"
	var start:=page*PER_PAGE
	for i in range(start,mini(start+PER_PAGE,entries.size())):
		var k:String=entries[i]
		var state:="Уже были" if tips.saved[k] else "В планах"
		if k==tips.active:state="Идём сюда"
		Book.row(body,Rect2(66.,191.+(i-start)*91.,609.,91.),select.bind(k),k,state+"   ·   "+distance(k),k==picked,tips.saved[k],i)
	var pages:=ceili(float(entries.size())/PER_PAGE)
	if pages>1:Book.turn_page(body,241.,flip.bind(-1),flip.bind(1),page,pages)
	var art:=Control.new()
	art.position=Vector2(816.,55.)
	art.size=Vector2(642.,374.)
	art.clip_contents=true
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(art)
	art.draw.connect(sketch.bind(art))
	Book.title(body,Vector2(833.,457.),picked,35,665,608.)
	Book.note(body,Vector2(834.,534.),"«"+tips.SUGGESTIONS[picked][0]+"»",23,601.,Book.MUTED,true)
	Book.action(body,818.,202.,"На карте",map_entry,false,"map")
	Book.action(body,1090.,342.,"Убрать метку" if picked==tips.active else "Поставить метку",toggle,true,"direction")

func toggle_stories()->void:
	gallery=false
	photos=false
	stories=not stories
	secrets.recent=""
	game.people.social.show_sketch=-1
	moments.recent=-1
	refresh()

func toggle_gallery()->void:
	stories=false
	secrets.recent=""
	photos=false
	moments.recent=-1
	gallery=not gallery
	game.people.social.show_sketch=-1
	refresh()

func toggle_photos()->void:
	stories=false
	secrets.recent=""
	gallery=false
	photos=not photos
	game.people.social.show_sketch=-1
	moments.recent=-1
	refresh()

func choose_photo(index:int)->void:
	photo_index=posmod(index,moments.SUBJECTS.size())
	refresh()

func photographs()->void:
	var rows:Array=moments.SUBJECTS
	var total:=ceili(float(rows.size())/FOLIO)
	var first:=floori(float(photo_index)/FOLIO)*FOLIO
	for i in range(first,mini(first+FOLIO,rows.size())):
		var row:Array=rows[i]
		var taken:bool=moments.progress.has(row[0])
		var label:String=moments.progress[row[0]].where if taken else row[2]
		Book.row(body,Rect2(66.,191.+(i-first)*78.,609.,78.),choose_photo.bind(i),row[1],label,i==photo_index,taken,i)
	Book.turn_page(body,241.,choose_photo.bind(posmod(first-FOLIO,total*FOLIO)),choose_photo.bind(posmod(first+FOLIO,total*FOLIO)),floori(float(first)/FOLIO),total)
	var row:Array=rows[photo_index]
	var taken:bool=moments.progress.has(row[0])
	var texture:Texture2D=moments.photo(photo_index)
	if texture:Book.print_mount(body,texture,"Photograph")
	else:
		drawing(7,Vector2(897.,26.),Vector2(467.,284.))
		Book.title(body,Vector2(844.,309.),"Как снять сюжет" if not taken else "Файл снимка недоступен",26,640,551.,Book.RUST)
		var how:="Удерживайте правую кнопку мыши. Когда появится название сюжета, нажмите F2."
		if game.people.level<=0:how="Включите прохожих в настройках, чтобы найти в городе эту сцену."
		Book.note(body,Vector2(845.,359.),how,21,573.,Book.SAGE)
	Book.title(body,Vector2(839.,517.),row[1],31,645,596.)
	var text:String=row[3]
	if taken:
		var item:Dictionary=moments.progress[row[0]]
		text=item.where+"    ·    "+item.time+"\nНовый кадр заменит снимок в дневнике. Оригиналы останутся в папке «Изображения/Leninogorsk»."
	Book.note(body,Vector2(841.,582.),text,21,586.,Book.MUTED,true)
	var target:=photo_target()
	Book.action(body,818.,202.,"На карте",guide_to_photo.bind(true),false,"map")
	var action:="Убрать метку" if tips.points_to(target.title,target.point) else ("К месту съёмки" if taken else "Где искать")
	if action=="Убрать метку":enter_text="Снять метку"
	Book.action(body,1090.,342.,action,guide_to_photo.bind(false),true,"direction")

func photo_target()->Dictionary:
	var row:Array=moments.SUBJECTS[photo_index]
	if not moments.progress.has(row[0]):return moments.site(photo_index)
	var item:Dictionary=moments.progress[row[0]]
	return {"title":"Фото · "+row[1],"point":Vector2(item.x,item.z)}

func guide_to_photo(on_map:bool)->void:
	var target:=photo_target()
	if tips.points_to(target.title,target.point) and not on_map:tips.follow("")
	else:tips.waypoint(target.title,target.point,target.get("sight",Vector2.INF))
	moments.recent=-1
	game.store()
	game.command("map" if on_map else "go")

func choose_sketch(index:int)->void:
	picture_index=posmod(index,artists.SITES.size())
	refresh()

func paintings()->void:
	var info:Dictionary=artists.info_at(picture_index)
	for i in artists.SITES.size():
		var entry:Array=artists.SITES[i]
		var title:String=entry[0]
		var known:bool=game.sketches.has(title)
		var sub:String="Идём сюда" if tips.active==title else (entry[6] if known else "Найти художника")
		var d:=here.distance_to(entry[1])
		var unit:="%.1f км"%(d/1000.) if d>=1000. else "%d м"%roundi(d)
		Book.row(body,Rect2(66.,191.+i*78.,609.,78.),choose_sketch.bind(i),title,sub+"   ·   "+unit.replace(".",","),i==picture_index,known,i)
	Book.turn_page(body,241.,choose_sketch.bind(picture_index-1),choose_sketch.bind(picture_index+1),picture_index,artists.SITES.size())
	var known:bool=game.sketches.has(info.title)
	if known and info.texture:Book.print_mount(body,info.texture,"Canvas")
	else:drawing(picture_index)
	var heading_:String=info.name+"   ·   "+info.title if known else info.title
	Book.title(body,Vector2(839.,517.),heading_,30,645,596.)
	var note:="В сухой летний день найдите здесь художника с мольбертом. Подойдите и нажмите V, чтобы услышать рассказ о картине."
	if game.people.level<=0:note="Включите прохожих в настройках. В сухой летний день поищите рядом с этим местом художника с мольбертом."
	if known:note="«"+info.comment+"»"
	Book.note(body,Vector2(841.,582.),note,21,586.,Book.MUTED,true)
	Book.action(body,818.,202.,"На карте",guide_to_art.bind(true),false,"map")
	var action:="Убрать метку" if info.title==tips.active else "Поставить метку"
	if action=="Убрать метку":enter_text="Снять метку"
	Book.action(body,1090.,342.,action,guide_to_art.bind(false),true,"direction")

func guide_to_art(on_map:bool)->void:
	var info:Dictionary=artists.info_at(picture_index)
	if tips.active==info.title and not on_map:tips.follow("")
	else:
		# The atlas entry is a safe approach. Never put someone on the easel.
		for row in tips.Atlas.PLACES:
			if row[0]!=info.title:continue
			tips.waypoint(info.title,Vector2(row[1],row[2]))
			break
	game.people.social.show_sketch=-1
	game.store()
	game.command("map" if on_map else "go")

func distance(key:String)->String:
	var d:=here.distance_to(tips.points[key])
	return ("%.1f км"%(d/1000.)).replace(".",",") if d>=1000. else "%d м"%roundi(d)

func select(key:String)->void:
	if picked==key:return
	picked=key
	refresh()

func flip(dir:int)->void:
	page=posmod(page+dir,ceili(float(entries.size())/PER_PAGE))
	picked=entries[page*PER_PAGE]
	refresh()

func toggle()->void:
	tips.follow("" if picked==tips.active else picked)
	game.store()
	game.command("go")

func map_entry()->void:
	tips.follow(picked)
	game.store()
	game.command("map")

func advance_entry(step:int,turn:=false)->void:
	if stories:
		story_index=posmod(story_index+step,3)
		refresh()
	elif photos:choose_photo(photo_index+step)
	elif gallery:choose_sketch(picture_index+step)
	elif not entries.is_empty():
		if turn and entries.size()>PER_PAGE:
			flip(step)
			return
		var i:=posmod(entries.find(picked)+step,entries.size())
		page=floori(float(i)/PER_PAGE)
		select(entries[i])

func activate()->void:
	if stories:body.get_node("Stories").mark(story_index)
	elif photos:guide_to_photo(false)
	elif gallery:guide_to_art(false)
	elif picked.is_empty():game.command("back")
	else:toggle()

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:advance_entry(-1)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:advance_entry(1)
		else:return
		accept_event()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	var pad:bool=e is InputEventJoypadButton
	if box.gamepad!=pad and (pad or e is InputEventKey or e is InputEventMouseButton):
		box.gamepad=pad
		for tip in header:tip.queue_redraw()
		queue_redraw()
	if not pad or not e.pressed:return
	var shoulder:bool=e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]
	navigate(KEY_TAB if shoulder else S.code(e),e.button_index==JOY_BUTTON_LEFT_SHOULDER)

func _unhandled_key_input(e:InputEvent)->void:
	if not is_visible_in_tree() or not e.pressed or e.echo:return
	navigate(S.code(e),e.shift_pressed)

func navigate(code:int,reverse:bool)->void:
	match code:
		KEY_LEFT:advance_entry(-1,true)
		KEY_RIGHT:advance_entry(1,true)
		KEY_UP:advance_entry(-1)
		KEY_DOWN:advance_entry(1)
		KEY_TAB:
			var next:=posmod(box.section+(-1 if reverse else 1),4)
			[advice,toggle_stories,toggle_gallery,toggle_photos][next].call()
		KEY_ESCAPE:game.command("back")
		KEY_I:game.command("stories")
		KEY_ENTER,KEY_KP_ENTER:activate()
		_:return
	get_viewport().set_input_as_handled()

func sketch(c:Control)->void:
	var target:Vector2=tips.points[picked]
	var delta:Vector2=(target-here).abs()
	var zoom:=minf(1.37,minf(512./maxf(1.,delta.x),252./maxf(1.,delta.y)))
	var center:=here.lerp(target,.5)
	var base:=c.size*.5
	var rect:=Rect2(Vector2.ZERO,c.size)
	c.draw_rect(rect,Color("eee1bd"))
	for i in 16:c.draw_line(Vector2(i*44.,.0),Vector2(i*44.,c.size.y),Color("76593c29"),1.)
	for i in 9:c.draw_line(Vector2(.0,i*44.),Vector2(c.size.x,i*44.),Color("76593c29"),1.)
	for pond:Array in game.town.pools:
		var bounds:Rect2=pond[0]
		if not Rect2((bounds.position-center)*zoom+base,bounds.size*zoom).intersects(rect):continue
		var poly:=PackedVector2Array()
		for q:Vector2 in pond[1]:poly.append((q-center)*zoom+base)
		if poly.size()>2:c.draw_polyline(poly,Color("5d9699"),3.,true)
	for street:Dictionary in game.world.city.streets:
		var path:=PackedVector2Array()
		var near:=false
		for row:Array in street.p:
			var p:Vector2=(Vector2(row[0],row[1])-center)*zoom+base
			path.append(p)
			if not near and rect.grow(47.).has_point(p):near=true
		if path.size()>1 and near:c.draw_polyline(path,Color("b69773"),clampf(street.w*zoom*.6,1.3,7.),true)
	var start:Vector2=(here-center)*zoom+base
	var end:Vector2=(target-center)*zoom+base
	if start.distance_to(end)>1.:c.draw_dashed_line(start,end,Book.RUST,3.2,8.)
	c.draw_circle(start,12.,Book.PALE,true,-1.,true)
	c.draw_circle(start,8.5,Book.SAGE,true,-1.,true)
	c.draw_circle(end,22.,Color(Book.RUST,.18),true,-1.,true)
	c.draw_circle(end,13.,Book.RUST,true,-1.,true)
	c.draw_circle(end,6.,Book.PALE,true,-1.,true)
	c.draw_arc(end+Vector2(-1,1),22.,.21,6.1,57,Book.RUST,1.3,true)
	c.draw_rect(rect,Color("94704d8a"),false,3.,true)
	c.draw_rect(rect.grow(-6.),Color("94704d6f"),false,1.2,true)
	S.label(c,"С",Vector2(35.,34.),17,Book.INK,660,true,0,.5)
	c.draw_line(Vector2(35.,46.),Vector2(35.,78.),Book.INK,2.2,true)
	c.draw_polyline(PackedVector2Array([Vector2(28.,56.),Vector2(35.,43.),Vector2(42.,56.)]),Book.INK,1.9,true)
	var marks:=legends(start,end)
	for j in 2:
		var s:="Вы здесь" if j==0 else distance(picked)
		var pos:Vector2=marks[j]
		var f:=S.type(655)
		var p:=pos-Vector2(S.width(s,19,655)*.5,.0)
		c.draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1.,19,6,Book.PALE)
		S.label(c,s,p,19,Book.SAGE if j==0 else Book.RUST,655)

# Put each legend on the outward side of its marker. This leaves both
# endpoints clear, even for an almost vertical path or a very short walk.
static func legends(start:Vector2,end:Vector2)->PackedVector2Array:
	var bottom:=start.y>=end.y
	return PackedVector2Array([
		Vector2(clampf(start.x,69. if bottom or start.y>125. else 114.,573.),start.y+(36. if bottom else -26.)),
		Vector2(clampf(end.x,69. if not bottom or end.y>130. else 114.,573.),end.y+(-31. if bottom else 43.))
	])
