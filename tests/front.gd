extends SceneTree
## --headless --script res://tests/front.gd
## Exercise real menu input and camera restoration without loading the city
## or opening a player profile.
const Front=preload("res://game/ui/front.gd")
const Social=preload("res://game/ui/neighbour_hud.gd")
const Books=preload("res://game/stories/journal.gd")
const Art=preload("res://game/ui/souvenir.gd")
const River=preload("res://game/ui/riverside.gd")
class Letter:
	extends Control
	var open:=false
	var amount:=.0
class Host:
	extends Node
	var hud:=Hud.new()
	var walker:={"cam":Camera3D.new()}
	var cinema:={"journal":Books.new(),"post":Letter.new(),"pad":false}
	var climate=preload("res://game/nature/climate.gd").new()
	var sky
	var town
	var world
	var hour:=10.37
	var last:=""
	func _ready()->void:
		sky=self
		town=self
		world=self
		climate.configure(1,2,true)
		var camera:Camera3D=walker.cam
		add_child(camera)
		camera.fov=75.
		camera.global_position=Vector3(187,37,93)
		camera.rotation=Vector3(.34,-2.1,.07)
		hud.main=self
		add_child(hud)
		hud.black.hide()
		add_child(cinema.post)
	func ground(_x:float,_z:float)->float:return 18.
	func lift(_x:float,_z:float)->float:return .0
	func set_hour(time:float,_force:bool)->void:hour=time
	func command(code:String)->void:last=code
	func pause(_yes:bool)->void:pass

var g:=Host.new()
var checks:=0
var failed:=0
func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	push_error(what)

func keyboard(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		root.push_input(e,true)

func mouse(p:Vector2)->void:
	var cursor:=InputEventMouseMotion.new()
	cursor.position=p
	cursor.relative=Vector2(70,50)
	root.push_input(cursor,true)
	for down in [true,false]:
		var tap:=InputEventMouseButton.new()
		tap.position=p
		tap.pressed=down
		tap.button_index=MOUSE_BUTTON_LEFT
		root.push_input(tap,true)

func pad(code:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.pressed=down
		e.button_index=code
		root.push_input(e,true)

func stick(v:float)->void:
	var e:=InputEventJoypadMotion.new()
	e.axis=JOY_AXIS_LEFT_Y
	e.axis_value=v
	root.push_input(e,true)

func layout(opening:bool,active:bool,highlight:String)->void:
	var journal:Books=g.cinema.journal
	journal.restore({})
	if active:journal.resume("plate")
	var lens:Camera3D=g.walker.cam
	var before:=lens.global_transform
	var fov:=lens.fov
	var hour:=g.hour
	g.hud.home(opening,highlight)
	var menu:Front=g.hud.front
	if opening:
		expect(menu.rows[0][0]=="walk" and menu.rows[1][0]=="letter","One walk and one letter")
		expect(menu.cursor==(1 if highlight=="stories" else 0),"Reel focus")
		expect(menu.rows[1][1]==("Продолжить поиски" if active else "Письмо из дома"),"Search state")
		if active:expect(menu.rows[2][0]=="resume_story","Active goal still reachable")
		expect(not before.is_equal_approx(lens.global_transform),"Title view")
		var pos:=lens.global_position
		menu._process(.05)
		expect(pos.distance_to(lens.global_position)>.0001,"Living view")
	else:
		menu._process(.45)
		expect(before.is_equal_approx(lens.global_transform) and is_equal_approx(fov,lens.fov),"Pause kept camera")
		expect(is_equal_approx(hour,g.hour),"Pause kept time")
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for dimensions:Vector2 in [Vector2(1920,1080),Vector2(1920,1440),Vector2(2560,1080)]:
		menu.size=dimensions
		menu.reframe()
		for i in menu.rows.size():
			var p:=Vector2(menu.left+60.,menu.top+menu.spacing*i)
			expect(menu.pick(p)==i,"Hit test "+str(i))
			expect(p.y+menu.spacing*.5<dimensions.y-112.,"Footer collision "+str(i))
			g.last=""
			mouse(p)
			expect(g.last==menu.rows[i][0],"Mouse command "+str(i))
		var off:=Vector2(0.,0.)
		mouse(off)
		expect(menu.pick(off)==-1 and g.last=="quit","Background ignored")
		if opening:
			mouse(menu.letter.base*Vector2(87,91))
			expect(g.last=="letter","Envelope click")
			for i in 12:menu._process(.04)
			expect(is_equal_approx(menu.letter.focus,1.),"Pull letter out")
			expect(menu.pick(menu.letter.sheet*Vector2(144.,40.))==1,"Open letter hit target")
	menu.choose(0)
	menu._process(.34)
	stick(.9)
	stick(.8)
	expect(menu.cursor==1,"One action per stick movement")
	stick(.0)
	stick(-.9)
	expect(menu.cursor==0,"Stick release")
	stick(.0)
	pad(JOY_BUTTON_DPAD_DOWN)
	menu._process(.061)
	expect(menu.cursor==1 and menu.anim[1]>.0 and menu.anim[1]<1.,"Moving stroke")
	pad(JOY_BUTTON_A)
	expect(g.last=="letter" and g.cinema.pad,"Controller A")
	pad(JOY_BUTTON_Y)
	expect(g.last=="stories","Controller Y")
	pad(JOY_BUTTON_X)
	expect(g.last=="letter","Controller X")
	keyboard(KEY_I)
	expect(g.last=="stories" and not g.cinema.pad,"Film box shortcut")
	keyboard(KEY_N)
	expect(g.last=="letter","Read letter")
	keyboard(KEY_P)
	expect(g.last=="menu","Options shortcut")
	keyboard(KEY_M)
	expect(g.last=="map","Map shortcut")
	keyboard(KEY_UP)
	keyboard(KEY_ENTER)
	expect(g.last==("walk" if opening else "go"),"Resume by keyboard")
	if not opening:
		for entry in [[KEY_Q,"activities"],[KEY_K,"garage"],[KEY_J,"notes"],[KEY_O,"album"]]:
			keyboard(entry[0])
			expect(g.last==entry[1],"Pause shortcut "+entry[1])
		pad(JOY_BUTTON_B)
		expect(g.last=="go","Resume by controller")
	g.hud.close()
	expect(before.is_equal_approx(lens.global_transform) and is_equal_approx(fov,lens.fov),"Restore after menu")
	expect(is_equal_approx(hour,g.hour),"Clock restored")

func run()->void:
	root.add_child(g)
	var splash:=preload("res://game/opening.gd").new()
	g.hud.black.add_child(splash)
	splash.progress(74.,"")
	expect(splash.note.modulate.a==1. and is_equal_approx(splash.portion,.74),"Visible loader")
	splash.progress(100.,"")
	await process_frame
	await create_timer(.2).timeout
	await process_frame
	expect(splash.note.modulate.a==.0 and splash.paint.modulate.a==1.,"Clear quote before title rows")
	splash.free()
	for variant in [[true,false,""],[true,true,"stories"],[false,false,""],[false,true,"stories"]]:
		layout(variant[0],variant[1],variant[2])
		await process_frame
	var n:=Social.new()
	g.hud.root.add_child(n)
	var tips:={"active":"","track":Vector2.ZERO,"pin":false}
	keyboard(KEY_X)
	n.show_cue("Покормить голубей",true,false,"Поговорить о кино")
	n.framing("Кадр у фонтана",false)
	n.discovery("В дневнике новая запись")
	n.say("Матвей","Это на другой стороне пруда.",5.)
	n.update(.45,tips,g.walker.cam,true)
	expect(n.cue.visible and n.line.visible and not n.pad,"Keyboard captions")
	expect(n.frame_hint.visible and n.find_card.visible and n.frame_hint.position.y<n.find_card.position.y,"Stacked photo tips")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	n.update(.04,tips,g.walker.cam,true)
	expect(n.pad and Art.pad and n.chat.position.x-n.chat_key.position.x>=56.,"Shoulder button labels")
	g.cinema.post.open=true
	n.update(.05,tips,g.walker.cam,true)
	await process_frame
	await process_frame
	expect(not n.cue.visible and not n.line.visible,"Put away conversation")
	expect(not n.frame_hint.visible and not n.find_card.visible,"Put away photo tips")
	expect(g.hud.hint.self_modulate.a==.0 and g.hud.place.self_modulate.a==.0,"Fold away notices")
	g.cinema.post.open=false
	n.update(.05,tips,g.walker.cam,true)
	await process_frame
	expect(n.cue.visible and n.line.visible,"Return to conversation")
	expect(n.frame_hint.visible and n.find_card.visible and n.frame_hint.position.y<n.find_card.position.y,"Restored photo tips")
	expect(g.hud.place.self_modulate.a==1. and g.hud.hint.self_modulate.a==1.,"Return notices")
	expect(River.golden_hour(22.5)>19. and River.golden_hour(-21.5)<16.,"Time follows the season")
	var print_=River.new()
	for season in [0,2,3]:
		g.climate.configure(season,1,true)
		print_.season_print(g.climate.months)
		expect(print_.season==season,"Season "+str(season))
	g.climate.configure(1,2,true)
	print_.season_print(g.climate.months)
	expect(print_.season==1,"Summer restored")
	g.free()
	await process_frame
	print("City front ",checks," checks, ",failed," errors")
	quit(1 if failed>0 else 0)
