extends SceneTree
## Off-screen layout and input tests. The world textures are the same as in
## play. Leave 3D geometry to the walk and destination integration tests.
class Preview:
	extends Node
	var hud:=Hud.new()
	var world:=World.new()
	var walker:=Walker.new()
	var seen:={}
	var sky:=Sky3D.new()
	var opt:={"hour": 16.3, "music": .6,"world": .8,"mouse": 1.,"fov":68.,
		"quality":2,"flow":1,"people":1,"season":1,"weather":2}
	var last:={}
	func command(k:String)->void:last={"action":k}
	func travel(place:Dictionary)->void:last=place
	func setting(key:String,value:float)->void:opt[key]=value
	func setup()->void:
		hud.main=self
		world.read()
		walker.world=world
		walker.flora=Flora.new()
		walker.town=Town.new()
		walker.town.world=world
		walker.town.d=world.d
		walker.position=Vector3(24.,0.,66.)
		walker.yaw=-.75
		sky.climate.configure(1,2,true)
		sky.hour=opt.hour
		add_child(hud)
		hud.black.color=Color.TRANSPARENT
		for i in [0,2,4,7,9,12,15]:seen[world.d.spots[i].name]=true
	func finish()->void:
		hud.close()
		walker.town.free()
		walker.flora.free()
		walker.cam.free()
		walker.free()
		world.free()
		sky.sun.free()
		sky.moon.free()
		sky.free()

var game:=Preview.new()
var prefix:="preview"
var pages:PackedStringArray
var failures:=0
var checks:=0

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	printerr("UI CHECK: ",what)

func key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func mouse(point:Vector2,button:=MOUSE_BUTTON_LEFT,double:=false)->void:
	var cursor:=InputEventMouseMotion.new()
	cursor.position=point
	cursor.global_position=point
	root.push_input(cursor,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=down
		e.position=point
		e.global_position=point
		e.button_index=button
		e.double_click=down and double
		root.push_input(e,true)

func tap(target:Control)->void:
	mouse(target.get_global_rect().get_center())

func interact()->void:
	var hud:=game.hud
	hud.map(true)
	await process_frame
	await process_frame
	var picker= hud.picker
	var map=picker.map
	print("Logical extent ",picker.size)
	expect(picker.intro and picker.data.title=="Аллея Нефтяников" and not picker.go.disabled,"opening point")
	key(KEY_DOWN)
	expect(picker.cursor==1 and picker.data.title==picker.results[1].title,"keyboard focus")
	key(KEY_PAGEDOWN)
	expect(picker.from_id==6,"next page")
	key(KEY_PAGEUP)
	expect(picker.from_id==0,"previous page")
	tap(picker.categories[2])
	expect(picker.selection==2 and not picker.results.is_empty(),"water filter")
	key(KEY_RIGHT)
	expect(picker.selection==3,"city filter")
	key(KEY_F)
	expect(picker.search.has_focus(),"search shortcut")
	picker.search.text="Осипенко 5"
	picker.search.text_changed.emit(picker.search.text)
	await process_frame
	expect(picker.results.size()>0 and picker.selection==0,"address lookup")
	key(KEY_ENTER)
	await process_frame
	expect(picker.data.title.contains("Осипенко") and picker.data.title.contains("5") and not picker.search.has_focus(),"choose search result")
	expect(game.last.is_empty(),"search confirm does not teleport")
	var anchor:=Vector2(470.,398.)
	var before:Vector2=map.unproject(anchor)
	var old_scale:float=map.scale_px
	mouse(map.global_position+anchor,MOUSE_BUTTON_WHEEL_UP)
	expect(map.scale_px>old_scale and before.distance_to(map.unproject(anchor))<.035,"wheel anchor")
	var target:Vector2=map.project(map.active_point)+Vector2(92.,-63.)
	mouse(map.global_position+target,MOUSE_BUTTON_RIGHT)
	expect(absf(picker.data.yaw-atan2(-92.,63.))<.003,"right mouse orientation")
	var position_before:Vector2=picker.data.point
	var yaw_before:float=picker.data.yaw
	var zoom_before:float=map.scale_px
	var focus_before:Vector2=map.focus
	var dir:="user://ui_book_%d/"%Time.get_ticks_usec()
	var shelf:=preload("res://game/leisure/library.gd").new(dir)
	hud.library=shelf
	tap(picker.books)
	await process_frame
	expect(hud.reader!=null and hud.reader.shelf and picker.process_mode==Node.PROCESS_MODE_DISABLED,"library on map")
	if hud.reader:
		key(KEY_TAB)
		expect(not hud.reader.shelf,"reader open on map")
		key(KEY_R)
		await process_frame
		expect(hud.reader==null and hud.picker==picker,"restore picker")
		key(KEY_R)
		await process_frame
		expect(hud.reader!=null and hud.reader.shelf,"R opens shelf")
		if hud.reader:
			key(KEY_ESCAPE)
			await process_frame
	expect(map.focus==focus_before and map.scale_px==zoom_before and picker.data.point==position_before and picker.data.yaw==yaw_before and picker.search.text=="Осипенко 5","preserved point, angle, search & zoom")
	if FileAccess.file_exists(dir+"shelf.json"):DirAccess.remove_absolute(ProjectSettings.globalize_path(dir+"shelf.json"))
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	# A roof with a number on it answers with its address.
	var tried:=0
	for entry:Dictionary in picker.atlas.index:
		if tried==12:break
		if not picker.atlas.house_at(entry.address,map.houses).has("address"):continue
		tried+=1
		map.set_view(entry.address,6.)
		map.queue_redraw()
		await process_frame
		var roof:Vector2=map.project(entry.address)
		if map.hit(roof)>=0:continue
		mouse(map.global_position+roof)
		expect(picker.data.has("address") and picker.data.title==entry.title,"address of a roof "+entry.title+" / "+picker.data.title)
	expect(tried==12,"numbered roofs")
	map.set_view(focus_before,zoom_before)
	await process_frame
	await process_frame
	# Test a fresh arbitrary position at a high zoom where no marker is hit.
	var free:Vector2=map.size*.5+Vector2(-172.,61.)
	for i in 12:
		if map.hit(free)<0:break
		free.x+=33.
	mouse(map.global_position+free)
	expect(picker.data.title=="Точка на карте" and picker.data.point.is_finite(),"arbitrary point")
	mouse(map.global_position+free,MOUSE_BUTTON_LEFT,true)
	expect(game.last.get("title","")=="Точка на карте" and game.last.point==picker.data.point,"double click lands on the selection")
	game.last={}
	hud.map(false)
	await process_frame
	expect(hud.picker.data.title=="Вы здесь","current place")
	key(KEY_ENTER)
	expect(game.last.get("action","")=="go","continue at current position")
	hud.menu(game.opt)
	await process_frame
	var settings=hud.panel
	tap(settings.controls.weather[4])
	expect(int(game.opt.weather)==4,"rain")
	tap(settings.controls.season[3])
	expect(int(game.opt.season)==3,"winter")
	tap(settings.cycle)
	expect(int(game.opt.season)==4,"year")
	tap(settings.controls.tab[1])
	expect(settings.tab==1 and settings.pages[1].visible and not settings.pages[0].visible,"settings page")
	tap(settings.controls.quality[1])
	expect(int(game.opt.quality)==1,"quality")
	tap(settings.controls.tab[2])
	expect(settings.tab==2 and settings.pages[2].visible,"keys")
	print("Controls ",checks," checks, ",failures," problems")

func _initialize()->void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("page="):pages=a.trim_prefix("page=").split(",")
		if a.begins_with("prefix="):prefix=a.trim_prefix("prefix=")
	if pages.is_empty():pages=PackedStringArray(["start","chosen","full","climate","options","book"])
	go.call_deferred()

func await_page(label:String)->void:
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var result:=img.save_jpg("res://build/%s_%s.jpg"%[prefix,label],.96)
	print("Layout ",label," ",img.get_size()," ",result)

func go()->void:
	root.add_child(game)
	game.setup()
	var hud:=game.hud
	for tag in pages:
		hud.close()
		match tag:
			"interact":
				await interact()
				continue
			"opening":
				var start:=preload("res://game/opening.gd").new()
				hud.black.add_child(start)
				start.progress(62.,"")
				await await_page("opening")
				start.queue_free()
				continue
			"book":hud.album(game.world.d.spots,game.seen)
			"shelf":
				hud.map(true)
				hud.read_book()
			"options","climate","keys":
				hud.menu(game.opt)
				if tag=="options":hud.panel.set_choice("tab",1)
				if tag=="keys":hud.panel.set_choice("tab",2)
			_:
				hud.map(tag!="walk")
				var picks:={"chosen":"Осипенко 5","group":"Шашина","name":"Колесо обозрения","water":"Маленький пруд","nil":"ЖЧС"}
				if picks.has(tag):
					hud.picker.search.text=picks[tag]
					hud.picker.find_places(picks[tag])
					if tag in ["group","nil"]:hud.picker.search.grab_focus()
					elif not hud.picker.results.is_empty():hud.picker.highlight(0)
				if tag=="full":hud.picker.map.set_view(hud.picker.map.extent.get_center(),.01)
				if tag=="centre":hud.picker.map.set_view(Vector2(312,-55),1.24)
				if tag=="far":hud.picker.map.set_view(Vector2(340.,2193.),.88)
		hud.sheet.modulate.a=1.
		await await_page(tag)
	game.finish()
	game.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
