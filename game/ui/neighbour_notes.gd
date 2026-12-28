extends Control
## A small walking notebook. Streets, water and positions share the atlas
## coordinates, so a sketch also works when standing outside the centre.
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Icon=preload("res://game/ui/glyph.gd")
const PER_PAGE:=6
var game
var tips
var page:=0
var box:Panel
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

func setup(context)->void:
	game=context
	tips=game.people.social.tips
	artists=game.people.painters
	moments=game.people.social.moments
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
	box=UI.panel(self,Vector2.ZERO,Vector2(1072,856),UI.fill(Color("0b1c27fb"),27,UI.EDGE,1,25))
	resized.connect(place)
	place()
	Icon.create(box,"bookmark",Vector2(57.,63.),39.,UI.GOLD)
	heading=UI.text(box,"Советы горожан",92.,34.,36,UI.INK,670,340.)
	Kit.button(box,"",983.,32.,55.,53.,game.command.bind("go"),"close","ghost","Закрыть  ·  J")
	UI.line(box,Vector2(37.,113.),Vector2(998.,1.),UI.EDGE)
	status=UI.text(box,"",423.,48.,17,UI.SEA,580,159.)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	refresh()

func place()->void:
	if box:box.position=((size-box.size)*.5).round()

func refresh()->void:
	if body:
		body.hide()
		body.queue_free()
	body=Control.new()
	box.add_child(body)
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.size=box.size
	var count:=0
	for site in artists.SITES:
		if game.sketches.has(site[0]):count+=1
	if switcher:
		switcher.hide()
		switcher.queue_free()
	if other_tab:
		other_tab.hide()
		other_tab.queue_free()
	switcher=Kit.button(box,"Советы" if gallery else "Этюды  %d/%d"%[count,artists.SITES.size()],609.,32.,170.,54.,toggle_gallery,
		"bookmark" if gallery else "postcard","active","Открыть советы горожан" if gallery else "Собрать картины уличных художников",18)
	other_tab=Kit.button(box,"Советы" if photos else "Фото  %d/%d"%[moments.progress.size(),moments.SUBJECTS.size()],793.,32.,172.,54.,toggle_photos,
		"bookmark" if photos else "camera","active","Открыть советы горожан" if photos else "Город в кадре  ·  Снимки по F2",18)
	if photos:
		heading.text="Город в кадре"
		status.text="Снято  %d из %d"%[moments.progress.size(),moments.SUBJECTS.size()]
		photographs()
		return
	if gallery:
		heading.text="Город в этюдах"
		status.text="Собрано  %d из %d"%[count,artists.SITES.size()]
		paintings()
		return
	heading.text="Советы горожан"
	status.text="Посещено  %d из %d"%[tips.discovered(),entries.size()] if not entries.is_empty() else ""
	if entries.is_empty():
		Icon.create(body,"direction",Vector2(536.,282.),118.,UI.SEA)
		var heading:=UI.text(body,"Куда пойти дальше?",.0,391.,35,UI.INK,630,1072.)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var hint:=Kit.notice(body,"Подойдите к прохожему, посмотрите на него и нажмите V, чтобы поздороваться. Нажмите X, чтобы узнать об интересном месте. Советы останутся здесь, в заметках.",202.,465.,668.,127.,23)
		hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		Kit.button(body,"Продолжить прогулку",357.,659.,358.,67.,game.command.bind("go"),"walk","gold")
		return
	var start:=page*PER_PAGE
	for i in range(start,mini(start+PER_PAGE,entries.size())):
		var key:String=entries[i]
		var current:=key==picked
		var b:=Kit.button(body,"",34.,146.+float(i-start)*97.,465.,86.,select.bind(key),"","active" if current else "")
		var colour:Color=UI.SEA if tips.saved[key] else (UI.GOLD if tips.active==key else UI.SECONDARY)
		Icon.create(b,"check" if tips.saved[key] else UI.type_for(key),Vector2(35.,43.),31.,colour)
		UI.text(b,key,68.,13.,20,UI.INK,600,371.)
		var state:="Уже были" if tips.saved[key] else "В планах"
		if key==tips.active:state="Идём сюда"
		UI.text(b,state+"   ·   "+distance(key),68.,45.,17,colour,510)
	var pages:=ceili(float(entries.size())/PER_PAGE)
	if pages>1:
		Kit.button(body,"",36.,759.,52.,52.,flip.bind(-1),"prev","ghost","Раньше")
		var index:=UI.text(body,"%d / %d"%[page+1,pages],92.,770.,20,UI.SECONDARY,500,91.)
		index.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		Kit.button(body,"",188.,759.,52.,52.,flip.bind(1),"next","ghost","Дальше")
	Kit.keycap(body,"J",330.,769.,UI.SECONDARY)
	UI.text(body,"Закрыть",376.,771.,19,UI.SECONDARY)
	UI.line(body,Vector2(525.,146.),Vector2(1.,666.),UI.EDGE)
	var art:=Control.new()
	art.position=Vector2(553.,146.)
	art.size=Vector2(483.,289.)
	art.clip_contents=true
	body.add_child(art)
	art.draw.connect(sketch.bind(art))
	var title:=UI.text(body,picked,553.,469.,28,UI.INK,640,481.)
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.size.y=84.
	var quote:=UI.text(body,"«"+tips.SUGGESTIONS[picked][0]+"»",553.,563.,21,UI.SECONDARY,480,469.)
	quote.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	quote.size.y=136.
	Kit.button(body,"На карте",553.,750.,175.,62.,map_entry,"map")
	var action:="Убрать метку" if picked==tips.active else "Поставить метку"
	Kit.button(body,action,740.,750.,295.,62.,toggle,"direction","gold","Точное направление и расстояние до места")

func toggle_gallery()->void:
	photos=false
	moments.recent=-1
	gallery=not gallery
	game.people.social.show_sketch=-1
	refresh()

func toggle_photos()->void:
	gallery=false
	photos=not photos
	game.people.social.show_sketch=-1
	moments.recent=-1
	refresh()

func choose_photo(index:int)->void:
	photo_index=posmod(index,moments.SUBJECTS.size())
	refresh()

func photographs()->void:
	const PAGE:=7
	var total:=ceili(float(moments.SUBJECTS.size())/PAGE)
	var first:=floori(float(photo_index)/PAGE)*PAGE
	for i in range(first,mini(first+PAGE,moments.SUBJECTS.size())):
		var row:Array=moments.SUBJECTS[i]
		var taken:bool=moments.progress.has(row[0])
		var b:=Kit.button(body,"",34.,145.+float(i-first)*86.,308.,65.,choose_photo.bind(i),"","active" if i==photo_index else "")
		Icon.create(b,"check" if taken else "camera",Vector2(29,32.5),26,UI.SEA if taken else UI.SECONDARY)
		UI.text(b,row[1],55.,18.,19,UI.INK,590,247.)
	Kit.button(body,"",35.,760.,52.,52.,choose_photo.bind(posmod(first-PAGE,total*PAGE)),"prev","ghost","Предыдущая страница")
	Kit.button(body,"",172.,760.,52.,52.,choose_photo.bind(posmod(first+PAGE,total*PAGE)),"next","ghost","Следующая страница")
	var pages:=UI.text(body,"%d / %d"%[first/PAGE+1,total],88.,770.,20,UI.SECONDARY,500,83.)
	pages.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	Kit.keycap(body,"J",274.,770.,UI.SECONDARY)
	UI.line(body,Vector2(362.,146.),Vector2(1.,666.),UI.EDGE)
	var row:Array=moments.SUBJECTS[photo_index]
	var taken:bool=moments.progress.has(row[0])
	var frame:=UI.panel(body,Vector2(381.,145.),Vector2(656.,376.),UI.fill(Color("061019") if taken else UI.BASE,9,UI.EDGE,1,7))
	frame.clip_contents=true
	var texture:Texture2D=moments.photo(photo_index)
	if texture:
		var picture:=TextureRect.new()
		picture.name="Photograph"
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.size=Vector2(646.,366.)
		picture.position=Vector2(5.,5.)
		picture.texture=texture
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame.add_child(picture)
	else:
		Icon.create(frame,"camera",Vector2(328.,102.),85.,UI.SEA)
		var heading:=UI.text(frame,"Найдите сюжет" if not taken else "Файл снимка недоступен",.0,170.,28,UI.INK,610,656.)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var how:="Удерживайте правую кнопку мыши, чтобы приблизить вид. Если в кадре есть сюжет, сверху появится его название. Нажмите F2 для снимка."
		if game.people.level<=0:how="Включите прохожих в настройках, чтобы найти в городе эту сцену."
		var words:=Kit.notice(frame,how,67.,225.,522.,128.,20)
		words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.text(body,row[1],383.,544.,29,UI.INK,645,650.)
	var text:String=row[3]
	if taken:
		var item:Dictionary=moments.progress[row[0]]
		text=item.where+"    ·    "+item.time+"\nНовый кадр этого сюжета обновит превью. Оригиналы останутся в папке «Изображения/Leninogorsk»."
	var caption:=Kit.notice(body,text,386.,590.,647.,126.,21)
	caption.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var target:=photo_target()
	Kit.button(body,"На карте",383.,750.,214.,62.,guide_to_photo.bind(true),"map")
	var action:="Убрать метку" if tips.points_to(target.title,target.point) else ("К месту съёмки" if taken else "Где искать")
	Kit.button(body,action,614.,750.,423.,62.,guide_to_photo.bind(false),"direction","gold","Поставить метку для прогулки")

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
		var title:String=artists.SITES[i][0]
		var unlocked:bool=game.sketches.has(title)
		var artist:String=artists.SITES[i][6]
		var highlight:bool=tips.active==title
		var b:=Kit.button(body,"",34.,145.+float(i)*86.,332.,76.,choose_sketch.bind(i),"","active" if i==picture_index else "")
		var colour:Color=UI.SEA if unlocked else (UI.GOLD if highlight else UI.SECONDARY)
		Icon.create(b,"postcard" if unlocked else ("direction" if highlight else "pin"),Vector2(29,38),27,colour)
		UI.text(b,title,55.,10.,19,UI.INK,610,267.)
		var sub:="Идём сюда" if highlight else (artist if unlocked else "Найти художника")
		var d:float=here.distance_to(artists.SITES[i][1])
		var unit:="%.1f км"%(d/1000.) if d>=1000. else "%d м"%roundi(d)
		UI.text(b,sub+"   ·   "+unit.replace(".",","),55.,40.,16,colour,510,266.)
	Kit.keycap(body,"J",40.,770.,UI.SECONDARY)
	UI.text(body,"Закрыть",87.,772.,19,UI.SECONDARY)
	Kit.button(body,"",237.,760.,52.,52.,choose_sketch.bind(picture_index-1),"prev","ghost","Предыдущий")
	Kit.button(body,"",304.,760.,52.,52.,choose_sketch.bind(picture_index+1),"next","ghost","Следующий")
	UI.line(body,Vector2(384.,146.),Vector2(1.,666.),UI.EDGE)
	var known:bool=game.sketches.has(info.title)
	var card:=UI.panel(body,Vector2(402,145),Vector2(635,429),UI.fill(Color("e5dfcb") if known else UI.BASE,8,UI.EDGE,1,7))
	card.clip_contents=true
	if known and info.texture:
		var picture:=TextureRect.new()
		# Setting the texture before the expand mode locks the first layout
		# to the original 960 × 640 image, even after requesting a smaller frame.
		picture.name="Canvas"
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.texture=info.texture
		picture.size=Vector2(621,414)
		picture.position=Vector2(7.,7.)
		picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(picture)
	else:
		Icon.create(card,"postcard",Vector2(317.,119.),91.,UI.SEA)
		var name:=UI.text(card,info.title,.0,197.,29,UI.INK,660,635.)
		name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var words:="В сухой летний день найдите мольберт рядом с этим местом. Подойдите к художнику и нажмите V, чтобы узнать историю картины."
		if game.people.level<=0:words="Включите прохожих в настройках. В сухой летний день поищите рядом с этим местом художника с мольбертом."
		var text:=Kit.notice(card,words,67.,245.,501.,128.,21)
		text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.text(body,info.name+"   ·   "+info.title if known else "Уличные художники",405.,595.,26,UI.INK,645,630.)
	var caption:String="«"+info.comment+"»" if known else "Отметьте место на карте и загляните туда днём. После встречи этюд останется в этой коллекции."
	var note:=Kit.notice(body,caption,407.,634.,625.,88.,21)
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	Kit.button(body,"На карте",405.,750.,214.,62.,guide_to_art.bind(true),"map")
	var action:="Убрать метку" if info.title==tips.active else "Поставить метку"
	Kit.button(body,action,634.,750.,403.,62.,guide_to_art.bind(false),"direction","gold")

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

func _unhandled_key_input(e:InputEvent)->void:
	if not is_visible_in_tree() or not e.pressed or e.echo:return
	if photos:
		if e.physical_keycode==KEY_LEFT:choose_photo(photo_index-1)
		elif e.physical_keycode==KEY_RIGHT:choose_photo(photo_index+1)
		else:return
		get_viewport().set_input_as_handled()
		return
	if gallery:
		if e.physical_keycode==KEY_LEFT:choose_sketch(picture_index-1)
		elif e.physical_keycode==KEY_RIGHT:choose_sketch(picture_index+1)
		else:return
		get_viewport().set_input_as_handled()
		return
	if entries.is_empty():return
	if e.physical_keycode==KEY_LEFT:flip(-1)
	elif e.physical_keycode==KEY_RIGHT:flip(1)
	else:return
	get_viewport().set_input_as_handled()

func sketch(c:Control)->void:
	var target:Vector2=tips.points[picked]
	var delta:Vector2=(target-here).abs()
	var zoom:=minf(1.37,minf(368./maxf(1.,delta.x),193./maxf(1.,delta.y)))
	var center:=here.lerp(target,.5)
	var base:=c.size*.5
	var rect:=Rect2(Vector2.ZERO,c.size)
	c.draw_rect(rect,Color("193541"))
	for i in 12:c.draw_line(Vector2(i*44.,.0),Vector2(i*44.,c.size.y),Color("ffffff0b"),1.)
	for i in 7:c.draw_line(Vector2(.0,i*44.),Vector2(c.size.x,i*44.),Color("ffffff0b"),1.)
	for pond:Array in game.town.pools:
		var bounds:Rect2=pond[0]
		if not Rect2((bounds.position-center)*zoom+base,bounds.size*zoom).intersects(rect):continue
		var poly:=PackedVector2Array()
		for q:Vector2 in pond[1]:poly.append((q-center)*zoom+base)
		if poly.size()>2:c.draw_polyline(poly,Color("427e91"),3.,true)
	for street:Dictionary in game.world.city.streets:
		var path:=PackedVector2Array()
		var near:=false
		for row:Array in street.p:
			var p:Vector2=(Vector2(row[0],row[1])-center)*zoom+base
			path.append(p)
			if not near and rect.grow(47.).has_point(p):near=true
		if path.size()>1 and near:c.draw_polyline(path,Color("435760"),clampf(street.w*zoom*.6,1.3,7.),true)
	var start:Vector2=(here-center)*zoom+base
	var end:Vector2=(target-center)*zoom+base
	if start.distance_to(end)>1.:c.draw_dashed_line(start,end,UI.GOLD,2.4,8.)
	c.draw_circle(start,12.,UI.NIGHT)
	c.draw_circle(start,7.6,UI.SEA)
	c.draw_circle(end,22.,Color(UI.GOLD,.21))
	c.draw_circle(end,12.,UI.GOLD)
	c.draw_circle(end,5.,UI.NIGHT)
	c.draw_string(UI.font(670),Vector2(20.,32.),"С",HORIZONTAL_ALIGNMENT_LEFT,-1,16,UI.INK)
	c.draw_line(Vector2(26.,38.),Vector2(26.,61.),UI.INK,2.)
	c.draw_rect(Rect2(15.,239.,129.,37.),Color("0b1c27ed"))
	c.draw_string(UI.font(570),Vector2(29.,264.),distance(picked),HORIZONTAL_ALIGNMENT_LEFT,-1,18,UI.INK)
