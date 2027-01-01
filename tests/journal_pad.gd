extends SceneTree
## --headless --script res://tests/journal_pad.gd
## Push real controller events through the viewport with no city or user library.
const Fixture=preload("res://tests/journal_ui.gd")
const Reader=preload("res://game/leisure/reader.gd")
class Books:
	extends "res://game/leisure/library.gd"
	func _init()->void:
		super("res://build/novellas/review/empty/")
		index.append({"title":"Другая книга","author":"Тест","id":"other","format":"Текст"})
	func open(id:String)->bool:
		if id!="other":return super.open(id)
		current=id
		selected=id
		text=STORY.repeat(3)
		place=0
		dirty=true
		return true
	func save()->bool:
		dirty=false
		return true
var host:=Fixture.Host.new()
var checks:=0
var failed:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(what)

func press(id:JoyButton)->void:
	for down in [true,false]:
		var button:=InputEventJoypadButton.new()
		button.button_index=id
		button.pressed=down
		root.push_input(button,true)

func run()->void:
	root.add_child(host)
	var j:=Fixture.Journal.new()
	root.add_child(j)
	j.setup(host)
	press(JOY_BUTTON_RIGHT_SHOULDER)
	check(j.stories and j.box.gamepad,"Shoulder to tales")
	press(JOY_BUTTON_DPAD_RIGHT)
	check(j.story_index==1,"Browse tales")
	press(JOY_BUTTON_A)
	check(host.last=="go" and j.tips.pin,"Set route")
	press(JOY_BUTTON_LEFT_SHOULDER)
	press(JOY_BUTTON_LEFT_SHOULDER)
	check(j.photos,"Shoulder cycles backwards")
	press(JOY_BUTTON_Y)
	check(host.last=="stories","Open film club")
	for id in [JOY_BUTTON_B,JOY_BUTTON_START]:
		host.last=""
		press(id)
		check(host.last=="back","Leave diary")
	j.queue_free()
	await process_frame
	var r:=Reader.new()
	root.add_child(r)
	var books:=Books.new()
	r.setup(host,books)
	press(JOY_BUTTON_A)
	check(books.place>0 and r.pad,"Read next page")
	press(JOY_BUTTON_LEFT_SHOULDER)
	check(books.place==0,"Read previous page")
	press(JOY_BUTTON_X)
	check(r.shelf and r.books.size()==2 and r.books[0].has_focus(),"Shelf")
	press(JOY_BUTTON_DPAD_DOWN)
	check(r.books[1].has_focus(),"Second title")
	press(JOY_BUTTON_A)
	check(not r.shelf and books.current=="other","Read chosen book")
	press(JOY_BUTTON_X)
	press(JOY_BUTTON_B)
	check(not r.shelf and books.current=="other","Return to open book")
	press(JOY_BUTTON_RIGHT_SHOULDER)
	check(books.place>0,"Next page with shoulder")
	for id in [JOY_BUTTON_B,JOY_BUTTON_START]:
		host.last=""
		press(id)
		check(host.last=="go" and not books.dirty,"Leave book")
	r.queue_free()
	await process_frame
	var prepare:=Reader.new()
	root.add_child(prepare)
	prepare.setup(host,books,true)
	prepare.back_to_map.connect(host.command.bind("map"))
	press(JOY_BUTTON_B)
	check(host.last=="map","Leave map shelf")
	print("Journal and reader controller ",checks," checks, ",failed," problems")
	quit(1 if failed>0 else 0)
