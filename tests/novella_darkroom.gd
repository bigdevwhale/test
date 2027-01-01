extends SceneTree
## The optional scene, gestures and save checkpoints without launching the city.
const Desk=preload("res://game/stories/darkroom/table.gd")
const Page=preload("res://game/stories/evidence.gd")
const Log=preload("res://game/stories/journal.gd")
const FX=preload("res://game/stories/effects.gd")
const Pocket=preload("res://game/stories/pocket.gd")
const Slides=preload("res://game/stories/darkroom/prints.gd")
var journal:=Log.new()
var audio:=FX.new()
var desk:Desk
var host
var path:=preload("res://game/stories/trails.gd").new()
var saved:={}
var route:=""
var prefix:="proof"
var gallery:=false
var checks:=0
var failed:=0
var require_photos:=true

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<12:push_error(what)

func pat()->void:pass

func book(id:String)->void:route=id

func store()->void:
	saved=JSON.parse_string(JSON.stringify(journal.checkpoint()))

func shot(name:String)->void:
	if not gallery:return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_jpg("res://build/novellas/"+prefix+"_"+name+".jpg",.96)==OK,"shot "+name)

func key(k:Key,press:=true)->InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=press
	return e

func pad(button:JoyButton,down:=true)->InputEventJoypadButton:
	var e:=InputEventJoypadButton.new()
	e.button_index=button
	e.pressed=down
	return e

func click(p:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.pressed=down
	e.button_index=MOUSE_BUTTON_LEFT
	desk.handle(e)

func finger(a:int,b:int)->void:
	var start:=desk.centre()+desk.offset(a)
	var end:=desk.centre()+desk.offset(b)
	click(start,true)
	var e:=InputEventMouseMotion.new()
	e.position=end
	e.relative=end-start
	desk.handle(e)
	click(end,false)

func film()->void:
	for id:String in Log.Program.IDS:
		journal.resume(id)
		for k in range(1,9):
			if k in Log.TASKS:journal.solved(id)
			else:journal.read_page(id,k%2)
	journal.watched=true
	store()

func lay()->void:
	if is_instance_valid(desk):desk.free()
	desk=Desk.new()
	root.add_child(desk)
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.setup(self)
	desk.tick(.63)

func exposure(mode:int)->void:
	desk.handle(key(KEY_ENTER))
	check(desk.phase==Desk.Phase.WATER,"tray")
	if mode==0:desk.handle(key(KEY_SPACE))
	if mode==1:desk.handle(pad(JOY_BUTTON_A))
	for i in 20:
		if mode==2:
			desk.handle(key(KEY_LEFT,i%2==0))
			desk.handle(key(KEY_RIGHT,i%2==1))
		if mode==3:
			var drag:=InputEventMouseMotion.new()
			drag.relative=Vector2(185.*(1-i%2*2),0.)
			desk.handle(drag)
		for j in 35:desk.tick(1./60.)
		if i==3 and mode==0:await shot("tray")
		if desk.phase==Desk.Phase.PHOTO:break
	check(desk.phase==Desk.Phase.PHOTO and journal.developed,"exposure %d"%mode)

func choices(id:String)->void:
	var letter:=Page.new()
	root.add_child(letter)
	letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letter.setup(self,id,false)
	letter.advance(-1)
	letter.tick(.6)
	check(letter.pages[letter.page]==7,"final choice")
	for i in 2:
		if i==1:letter.handle(key(KEY_RIGHT))
		if id=="echo":
			letter.handle(key(KEY_R))
			check(letter.slate.preview.playing and letter.slate.variant==i,"preview "+str(i))
		check(letter.cursor==i,"cursor")
		await shot(id+"_choice"+str(i))
	letter.free()

func notes(id:String)->void:
	var memo:=Pocket.new()
	var proof:=journal.checkpoint()
	var view:=Control.new()
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painted:=[false]
	view.draw.connect(func()->void:painted[0]=memo.draw(view,1.3,.0,id=="echo"))
	var k:=0
	for leg in [4,6]:
		for pick in 2:
			journal.rolls[id].step=leg
			journal.rolls[id].a=pick
			path.select(id,journal.site(id))
			memo.update(self,id,path.rest[0]*.5,.7)
			check(memo.flashed and memo.index==k,"walking note "+id)
			check(Slides.S.width(memo.author.to_upper(),17,745,false,2)<425.,"long author "+id)
			check(Slides.S.lines_for(memo.text,470.,23,510,true).size()<=5,"long note "+id)
			if k==3:
				view.queue_redraw()
				await shot(id+"_pocket")
				if gallery:check(painted[0],"missing drawing for note "+id)
			k+=1
	journal.restore(proof)
	view.free()

func run()->void:
	host=self
	root.add_child(audio)
	var args:=OS.get_cmdline_user_args()
	gallery=DisplayServer.get_name()!="headless"
	require_photos=not args.has("--draft")
	for a in args:
		if a.begins_with("prefix="):prefix=a.trim_prefix("prefix=")
	if gallery:DirAccess.make_dir_recursive_absolute("res://build/novellas")
	if require_photos:
		for name:String in Log.Program.IDS+["company","reverse"]:
			var photo:=Slides.read(name)
			check(photo!=null and photo.get_width()>=1350,"photograph "+name)
	film()
	var proof:=saved.duplicate(true)
	for bad in [[0,0,0,0],[1,2,-1,0],[.5,2,1,3],[{},2,1,3],[1,2]]:
		var fixture:=proof.duplicate(true)
		fixture.contact=bad
		fixture.developed=true
		journal.restore(fixture)
		check(not journal.developed and journal.order==Log.MIXED,"bad print layout")
	journal.restore(proof)
	var lake:=TextureRect.new()
	lake.texture=Slides.Art.new().still("home")
	lake.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	lake.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(lake)
	lake.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/dusk.gdshader")
	mat.set_shader_parameter("strength",1.04)
	mat.set_shader_parameter("sidelight",.22)
	shade.material=mat
	lake.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id:String in Log.Program.IDS:
		await choices(id)
		shade.hide()
		await notes(id)
		shade.show()
		var letter:=Page.new()
		root.add_child(letter)
		letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letter.setup(self,id,true)
		letter.advance(-2)
		letter.tick(.5)
		await shot(id)
		letter.handle(key(KEY_F))
		check(letter.viewing,"portrait "+id)
		await shot(id+"face")
		letter.handle(key(KEY_SPACE))
		letter.tick(.5)
		check(letter.flip>.999,"pencil "+id)
		if id=="plate":await shot("quadrant")
		letter.handle(key(KEY_F))
		check(not letter.viewing and letter.page==2,"return to letter "+id)
		letter.free()
	lake.free()
	lay()
	check(desk.slosh.stream!=null,"missing tray foley")
	await shot("faces")
	desk.handle(key(KEY_SPACE))
	desk.tick(.6)
	await shot("mixed")
	finger(0,1)
	check(journal.order==[0,2,3,1],"drag")
	journal.restore(saved)
	lay()
	check(desk.turned and journal.order==[0,2,3,1],"resume puzzle")
	desk.handle(key(KEY_2))
	desk.handle(key(KEY_4))
	check(journal.order==[0,1,3,2],"number controls")
	desk.handle(pad(JOY_BUTTON_DPAD_LEFT))
	desk.handle(pad(JOY_BUTTON_A))
	desk.handle(pad(JOY_BUTTON_DPAD_RIGHT))
	desk.handle(pad(JOY_BUTTON_A))
	desk.tick(1.)
	check(journal.order==Log.TOGETHER and desk.phase==Desk.Phase.FIT,"reassemble")
	await shot("plan")
	var joined:=saved.duplicate(true)
	for mode in 4:
		journal.restore(joined)
		lay()
		await exposure(mode)
		if mode==0:await shot("father")
	journal.restore(saved)
	lay()
	check(journal.developed and desk.phase==Desk.Phase.PHOTO,"keep discovered photograph")
	desk.handle(key(KEY_SPACE))
	desk.tick(.6)
	await shot("letter")
	desk.handle(key(KEY_ENTER))
	check(route=="show","return to box")
	desk.queue_free()
	audio.queue_free()
	for i in 6:await process_frame
	await create_timer(.2).timeout
	print("Darkroom ",checks," checks, ",failed," problems")
	quit(0 if failed==0 else 1)
