extends SceneTree
## Godot --path . --single-threaded-scene --headless --script res://tests/journal_city.gd -- --city
## Runs in tour mode. Photos remain in RAM, even during the city shoot.
const BASE:="res://build/novellas/journal/"
const Visit:=preload("res://tests/residents.gd")
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var visit:=Visit.new()
var g:Stage
var p
var hud
var w:Walker
var tips
var fail:=0
var checks:=0

func _initialize()->void:
	call_deferred("run")

func verify(v:bool,msg:String)->void:
	checks+=1
	if v:return
	fail+=1
	push_error(msg)

func capture(tag:String)->void:
	if not visit.visible:return
	w.flora.follow(w.cam.global_position)
	g.town.light_near(w.cam.global_position,g.sky.night)
	if hud.sheet:hud.sheet.modulate.a=1.
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(BASE+tag+".jpg",.96)==OK,"Save "+tag)

func key(book,k:Key)->void:
	var input:=InputEventKey.new()
	input.physical_keycode=k
	input.pressed=true
	book._unhandled_key_input(input)

func journal():
	g.command("notes")
	var book=hud.sheet.get_child(-1)
	verify(hud.kind=="notes" and book.tips==tips,"Journal on top")
	return book

func check_frame(book,title:String)->void:
	var picture:TextureRect=book.body.find_child(title,true,false)
	verify(picture!=null and picture.get_parent().get_global_rect().encloses(picture.get_global_rect()),"Frame "+title)
	if title=="Canvas":verify(picture!=null and picture.size==Vector2(621,414),"Art size")

func paintings()->void:
	var artist=p.painters
	var card:Dictionary=artist.info_at(0)
	var site:Vector2=artist.SITES[0][1]
	visit.snap(site)
	visit.step(17)
	var host
	for person in p.idlers:
		if person.uid==card.uid:host=person
	verify(host!=null,"Found artist")
	if not host:return
	verify(visit.approach(host,2.52,1.097) or visit.approach(host,2.13,-1.411),"Meet artist")
	visit.step(6)
	visit.look(p.social.head(host))
	visit.key(KEY_V)
	visit.step(22)
	var overlay=p.social.overlay
	verify(g.sketches.has(card.title),"Spoken sketch")
	verify(overlay.caption.text==card.comment,"True caption")
	verify(overlay.line.get_rect().end.y<overlay.cue.get_rect().position.y,"Caption and controls separate")
	for t:Label in [overlay.prompt,overlay.chat,overlay.ask]:
		verify(t.visible and not t.text.is_empty() and t.size.x>=t.get_theme_font("font").get_string_size(t.text,0,-1,t.get_theme_font_size("font_size")).x-1.,"Cue label "+t.text)
	verify(overlay.prompt.position.x+overlay.prompt.get_minimum_size().x+10.<overlay.key.position.x,"Control spacing")
	verify(overlay.ask.position.x+overlay.ask.get_minimum_size().x+10.<overlay.cue.size.x,"Full question")
	await capture("chat")
	var proof:=Image.create(320,180,false,Image.FORMAT_RGB8)
	if visit.visible:
		hud.root.hide()
		w.cam.fov=39.
		visit.look(p.social.head(host)-Vector3.UP*.39)
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		proof=root.get_texture().get_image()
		w.cam.fov=w.fov
		hud.root.show()
	var book=journal()
	verify(book.gallery and book.picture_index==0,"Recent sketch")
	await capture("canvas")
	check_frame(book,"Canvas")
	for index in 7:
		book.choose_sketch(index)
		verify(book.gallery and book.picture_index==index,"Choose art")
		if index==1 or index==5:await capture("art"+str(index))
	book.choose_sketch(1)
	book.guide_to_art(false)
	verify(w.active and tips.active=="Маяк","Guide to another artist")
	visit.step(2)
	p.social.overlay.framing("Дневной этюд",false)
	await capture("framing")
	p.social.moments.save({"id":"paint"},proof,Town.v2(w.position),g.sky.hour)
	book=journal()
	verify(book.photos and book.photo_index==p.social.moments.index_of("paint"),"Current photograph")
	var saved:Dictionary=p.social.moments.progress.paint
	verify(book.photo_target().point.distance_to(Vector2(saved.x,saved.z))<.001,"Actual photo location")
	await capture("photo")
	check_frame(book,"Photograph")
	book.choose_photo(p.social.moments.index_of("chess"))
	verify(book.photo_target().title=="Шахматный павильон","Photo hints")
	await capture("lens")
	book.choose_photo(0)
	book.guide_to_photo(false)
	verify(w.active and tips.active=="Колесо обозрения","Photo path")
	hud.close()

func finds()->void:
	p.social.secrets.progress={"cat":1,"bun":2}
	p.social.secrets.recent="cat"
	p.social.show_sketch=-1
	p.social.moments.recent=-1
	var book=journal()
	verify(book.stories and book.body.get_node("Stories").get_child_count()>=3,"Three chapters")
	await capture("tale")
	key(book,KEY_RIGHT)
	verify(book.story_index==1,"Next tale")
	await capture("found")
	book.other_tab.pressed.emit()
	verify(book.photos and not book.stories,"Enter photographs")
	book.switcher.pressed.emit()
	verify(book.gallery and not book.photos,"Enter gallery")
	book.stories_tab.pressed.emit()
	verify(book.stories and not book.gallery,"Enter tales")
	book.body.get_node("Stories").mark(0)
	verify(hud.kind=="" and tips.pin and tips.active=="Мат в два мяу","Quest pin")
	tips.follow("")

func run()->void:
	if "--city" not in OS.get_cmdline_user_args():
		print("Supply -- --city for the journal test.")
		quit()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE))
	g=Stage.new()
	g.tour=PackedStringArray(["test_journal"])
	root.add_child(g)
	await g.assembled
	g.set_process(false)
	hud=g.hud
	w=g.walker
	p=g.people
	tips=p.social.tips
	hud.close()
	hud.root.show()
	hud.black.hide()
	w.set_process(false)
	g.pause(false)
	g.staging=true
	p.level=2
	visit.g=g
	visit.hud=hud
	visit.w=w
	visit.p=p
	visit.visible=DisplayServer.get_name()!="headless"
	visit.sky(15.7)
	visit.snap(Vector2(291.96,299.04))
	visit.step(7)
	var book=journal()
	verify(book.entries.is_empty(),"Clean book")
	await capture("blank")
	key(book,KEY_TAB)
	verify(book.stories,"Tab to stories")
	key(book,KEY_TAB)
	verify(book.gallery,"Tab to art")
	book.advice()
	book.activate()
	verify(hud.kind=="","Back to walking")
	for title:String in tips.points:
		tips.saved[title]=tips.saved.size()%3==0
	tips.follow("Маяк")
	book=journal()
	verify(book.picked=="Маяк","Active destination")
	await capture("map")
	key(book,KEY_LEFT)
	await capture("places")
	key(book,KEY_DOWN)
	book.map_entry()
	verify(hud.kind=="map" and tips.active==book.picked,"Map entry")
	g.command("go")
	await paintings()
	await finds()
	g.command("pause")
	book=journal()
	key(book,KEY_I)
	verify(hud.kind=="stories" and g.parent_screen=="pause","Journal to film club")
	g.command("back")
	verify(hud.kind=="pause","Film club back to pause")
	book=journal()
	g.command("back")
	verify(hud.kind=="pause","Journal back to pause")
	g.command("go")
	print("Journal ",checks," checks, ",fail," errors")
	quit(1 if fail else 0)
