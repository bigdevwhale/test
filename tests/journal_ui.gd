extends SceneTree
## --headless --script res://tests/journal_ui.gd
## Exercise compact and wide layouts without opening a city or player profile.
const Journal:=preload("res://game/ui/neighbour_notes.gd")
const Caption:=preload("res://game/ui/neighbour_hud.gd")
class Photos:
	extends "res://game/residents/moments.gd"
	func site(i:int)->Dictionary:return {"title":SUBJECTS[i][2],"point":Vector2(1.,2.)}
class Host:
	extends Node
	var outing
	var walker:={"position":Vector3.ZERO}
	var town:={"pools":[]}
	var world:={"city":{"streets":[]}}
	var people:={"social":{"show_sketch":-1,"tips":preload("res://game/residents/tips.gd").new(),"moments":Photos.new(),"secrets":preload("res://game/residents/keepsakes.gd").new()},"painters":preload("res://game/residents/painters.gd").new(),"level":1}
	var sketches:={}
	var last:=""
	func command(s:String)->void:last=s
	func store()->void:pass

var checks:=0
var failed:=0
var host:=Host.new()
var panel:=Control.new()
var overlay:=Caption.new()

func _initialize()->void:
	call_deferred("run")

func verify(v:bool,msg:String)->void:
	checks+=1
	if v:return
	failed+=1
	push_error(msg)

func layout(s:Vector2)->void:
	panel.size=s
	var book:=Journal.new()
	panel.add_child(book)
	book.setup(host)
	var spread:=book.box.get_rect()
	var rect:=book.box.get_global_rect()
	verify(Rect2(Vector2.ZERO,s).encloses(rect),"Spread fits")
	verify(book.box.position.y>70.*book.box.scale.y,"Tabs fit")
	verify(book.box.size==Vector2(1512,862) and spread.size.is_equal_approx(book.box.size*book.box.scale),"Page size")
	book.toggle_photos()
	for i in book.moments.SUBJECTS.size():
		book.choose_photo(i)
		verify(book.photo_target().title==book.moments.SUBJECTS[i][2],"Photo target")
	book.toggle_gallery()
	for i in 7:
		book.choose_sketch(i)
		verify(book.picture_index==i,"Art index")
	book.toggle_stories()
	for i in 3:
		book.advance_entry(1)
		verify(book.story_index==(i+1)%3,"Tale index")
		book.activate()
		verify(host.last=="go" and book.tips.pin,"Set pin")
		book.activate()
		verify(not book.tips.pin,"Clear pin")
	book.advice()
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_I
	event.pressed=true
	book._unhandled_key_input(event)
	verify(host.last=="stories","I opens film club")
	book.queue_free()
	await process_frame

func run()->void:
	root.add_child(panel)
	root.add_child(host)
	panel.add_child(overlay)
	for s in [Vector2(1280,720),Vector2(1440,1080),Vector2(1920,1080),Vector2(2460,1080)]:await layout(s)
	var cam:=Camera3D.new()
	root.add_child(cam)
	var tips=host.people.social.tips
	for fact:String in tips.SUGGESTIONS:
		tips.points[fact]=Vector2(float(tips.points.size()+1),10.)
		tips.saved[fact]=false
		overlay.show_cue("Покормить голубей",true,false,"Поболтать")
		overlay.say("Лена",tips.SUGGESTIONS[fact][0],5.)
		overlay.update(.2,tips,cam,true)
		verify(overlay.line.get_rect().end.y<overlay.cue.get_rect().position.y,"Caption and cues")
		for t:Label in [overlay.prompt,overlay.chat,overlay.ask]:
			verify(t.size.x>=t.get_theme_font("font").get_string_size(t.text,0,-1,t.get_theme_font_size("font_size")).x-1.,"Visible cue "+t.text)
		verify(overlay.ask.position.x+overlay.ask.get_minimum_size().x+10.<overlay.cue.size.x,"Full question")
	for j in 36:
		var delta:=Vector2.from_angle(float(j)*TAU/36.)*Vector2(256.,126.)
		var b:=Vector2(321.,187.)
		var names:=Journal.legends(b+delta,b-delta)
		for pos in names:
			var bounds:=Rect2(pos-Vector2(51.,17.),Vector2(102.,22.))
			verify(Rect2(7.,7.,628.,360.).encloses(bounds),"Map label fits")
			verify(not Rect2(21.,15.,32.,72.).intersects(bounds),"North arrow")
			verify(not bounds.grow(12.).has_point(b+delta) and not bounds.grow(22.).has_point(b-delta),"Clear endpoints")
	var book:=Journal.new()
	panel.add_child(book)
	book.setup(host)
	for i in tips.saved.size():book.advance_entry(1)
	verify(book.page==0 and book.picked==book.entries[0],"All tips reachable")
	print("Journal UI ",checks," checks, ",failed," errors")
	quit(1 if failed>0 else 0)
