extends SceneTree
## Original spool, frame-accurate seeking, muted controls, save while aligned and
## two possible treatments of the personal film. No external files are written.
const Film=preload("res://game/stories/home/duplex.gd")
const Page=preload("res://game/stories/home/splicer.gd")
const Journal=preload("res://game/stories/journal.gd")
const Movie=preload("res://game/stories/projection.gd")
var journal:=Journal.new()
var host
var outside:=true
var pad:=false
var checks:=0
var failures:=0
var ref:=Film.new()
var stage:Page
var shots:=false
var prefix:="seven"
var output:={}
var choice:=-1

func _initialize()->void:run.call_deferred()

func pat()->void:pass

func cancel()->void:pass

func store()->void:output=JSON.parse_string(JSON.stringify(journal.checkpoint()))

func decide(which:int)->void:
	choice=which
	journal.splice(which)
	store()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if failures<=5:push_error(what)
		failures+=1

func snap(what:String)->void:
	if not shots:return
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	check(picture.save_jpg("res://build/novellas/"+prefix+"_"+what+".jpg",.975)==OK,"shot "+what)

func key(k:Key,press:=true)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=k
	event.keycode=k
	event.pressed=press
	stage.handle(event)

func view()->void:
	stage=Page.new()
	root.add_child(stage)
	stage.setup(self,ref)
	stage.decided.connect(decide)

func tidy()->void:
	stage.queue_free()
	await process_frame
	stage=null

func run()->void:
	host=self
	var args:=OS.get_cmdline_user_args()
	shots=DisplayServer.get_name()!="headless"
	for opt in args:
		if opt.begins_with("prefix="):prefix=opt.trim_prefix("prefix=")
	if not ref.open():
		push_error("Missing or corrupt double strip")
		quit(1)
		return
	for i in Film.COUNT:
		check(ref.select(i) and ref.frame==i,"frame "+str(i))
	for i in [3,0,45,-1,113,48,111,12]:
		check(ref.select(i) and ref.frame==clampi(i,0,111),"seek")
	journal.restore({"cut":1,"aligned":true,"pier":true})
	check(not journal.pier and not journal.aligned and journal.cut<0,"bad save can't unlock")
	for id:String in Journal.Program.IDS:
		journal.resume(id)
		for p in range(1,9):
			if p in Journal.TASKS:journal.solved(id)
			else:journal.read_page(id,0)
	check(journal.unlocked() and journal.screening_route(),"unlocked")
	view()
	await snap("align")
	key(KEY_ENTER)
	check(stage.tried and stage.phase==Page.Phase.ALIGN,"no accidental pass")
	for k in 6:key(KEY_LEFT)
	for k in 6:stage.tick(.04)
	check(stage.offset==13. and ref.frame==45,"precise stepping")
	key(KEY_SPACE)
	for k in 32:stage.tick(.025)
	key(KEY_SPACE,false)
	check(stage.phase==Page.Phase.REVEAL and journal.aligned and journal.cut==-1,"held")
	await tidy()
	journal.restore(output)
	check(journal.aligned and journal.pier,"restored synced")
	view()
	for k in 48:stage.tick(.05)
	await snap("two")
	for k in 123:stage.tick(.05)
	check(stage.phase==Page.Phase.CUT,"scene played")
	await snap("cut")
	key(KEY_R)
	check(stage.phase==Page.Phase.REVEAL,"replay")
	for i in 107:stage.tick(.08)
	key(KEY_2)
	check(choice==1 and journal.cut==1,"both exposures shown")
	await tidy()
	journal.restore(output)
	check(journal.cut==1 and journal.aligned and journal.pier,"cut on disk")
	var film:=Movie.new()
	root.add_child(film)
	film.setup(journal.decisions())
	film.tail=ref
	film.advance(52.)
	await snap("screen")
	film.queue_free()
	await process_frame
	var saved:=journal.checkpoint()
	saved.aligned=false
	saved.cut=-1
	journal.restore(saved)
	view()
	var tap:=InputEventMouseButton.new()
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=true
	tap.position=stage.size*.5
	stage.handle(tap)
	var move:=InputEventMouseMotion.new()
	move.position=tap.position-Vector2(19.*12.,.0)
	stage.handle(move)
	tap.pressed=false
	stage.handle(tap)
	check(stage.phase==Page.Phase.REVEAL,"drag")
	for k in 106:stage.tick(.08)
	var gamepad:=InputEventJoypadButton.new()
	gamepad.button_index=JOY_BUTTON_A
	gamepad.pressed=true
	stage.handle(gamepad)
	check(choice==0 and journal.cut==0,"private")
	await tidy()
	var legacy:=journal.checkpoint()
	for k in ["cut","opened","pier","aligned"]:legacy.erase(k)
	journal.restore(legacy)
	check(journal.unlocked() and not journal.aligned and journal.cut==-1,"older save")
	for k in 7:await process_frame
	await create_timer(.45).timeout
	print("Two cameras ",checks," checks, ",failures," problems")
	quit(0 if failures==0 else 1)
