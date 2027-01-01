extends SceneTree
## --headless --script res://tests/options_panel.gd
const Page=preload("res://game/ui/pause_panel.gd")
const S=preload("res://game/ui/summer.gd")
class Preview:
	extends Node
	var opt:={hour=18.3,season=1,weather=0,quality=1,flow=1,people=2,music=.6,world=.8,mouse=1.,fov=68.}
	var sky:={climate=Page.Climate.new(),hour=18.3}
	var last:=""
	var saves:=0
	var previewed:=0
	var quality_applied:=0
	func store()->void:saves+=1
	func command(code:String)->void:last=code
	func setting(key:String,value:float,save:=true)->void:
		if save:store()
		else:previewed+=1
		if save and key=="quality":quality_applied+=1
		opt[key]=value
		if key=="hour":sky.hour=value
		if key in ["season","weather"]:sky.climate.configure(int(opt.season),int(opt.weather),true)

var app:=Preview.new()
var checks:=0
var failures:=0
var panel:Page
func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<10:push_error(what)

func tap(target:Control,x:=.5)->void:
	var rect:=target.get_global_rect()
	var p:=rect.position+rect.size*Vector2(x,.5)
	var move:=InputEventMouseMotion.new()
	move.position=p
	move.global_position=p
	root.push_input(move,true)
	for down in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		click.position=p
		click.global_position=p
		root.push_input(click,true)

func key(k:Key)->void:
	for down in [true,false]:
		var press:=InputEventKey.new()
		press.pressed=down
		press.keycode=k
		press.physical_keycode=k
		root.push_input(press,true)

func joy(button:JoyButton)->void:
	for down in [true,false]:
		var input:=InputEventJoypadButton.new()
		input.button_index=button
		input.pressed=down
		root.push_input(input,true)

func scrub(hide:bool)->void:
	var s:=panel.live_hour
	var rect:=s.get_global_rect()
	var before:=app.saves
	var previews:=app.previewed
	var cursor:=rect.position+Vector2(s.to_x(.33),23.)
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=cursor
	press.global_position=cursor
	press.pressed=true
	root.push_input(press,true)
	for i in 12:
		var motion:=InputEventMouseMotion.new()
		motion.relative=Vector2(7.,.0)
		cursor+=motion.relative
		motion.global_position=cursor
		motion.position=cursor
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion,true)
	expect(app.previewed-previews>=11,"Missing preview")
	expect(app.saves==before,"Saved during slider drag")
	if hide:panel.hide()
	press.pressed=false
	press.position=cursor
	press.global_position=cursor
	root.push_input(press,true)
	expect(app.saves==before+1 and not panel.pending_save,"One save on release or Esc")
	panel.show()

func choices(id:String)->void:
	for j in panel.controls[id].size():
		var b:Button=panel.controls[id][j]
		tap(b)
		var picked:int=panel.guide.topic if id=="topic" else int(app.opt[id])
		expect(picked==j,id+" option "+str(j))
		for other in panel.controls[id]:expect(other.picked==(other==b),"Highlight "+id)
		if id=="topic":
			for group in panel.Guide.GROUPS[j]:
				for row in group[1]:
					expect(S.width(row[1],20,500)+132.<=Page.W,"Caption: "+row[1])
					expect(S.width(row[0],18,680)<100.,"Key: "+row[0])

func run()->void:
	root.add_child(app)
	var sheet:=Control.new()
	app.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(ColorRect.new())
	panel=Page.new()
	sheet.add_child(panel)
	panel.setup(app,app.opt)
	panel.position=Vector2(42.,40.)
	await process_frame
	expect(panel.size==Page.TOTAL,"Bounds")
	expect(panel.time_label.text=="18:18","Clock")
	choices("season")
	panel.update_time(app.sky.hour,app.sky.climate.description())
	expect(panel.actual==3 and panel.live_hour.dusk-panel.live_hour.dawn<.36,"Winter")
	tap(panel.cycle)
	expect(app.opt.season==4 and panel.cycle.picked,"Cycle")
	app.sky.climate.year=1.
	app.sky.climate.advance(.0,.0,false,true)
	panel.update_time(app.sky.hour,app.sky.climate.description())
	expect(panel.controls.season[1].picked and panel.live_hour.dusk-panel.live_hour.dawn>.67,"Summer")
	tap(panel.cycle)
	expect(app.opt.season==1 and not panel.cycle.picked,"Hold current season")
	choices("weather")
	choices("flow")
	for x in [.0,.25,.5,.75,1.]:
		tap(panel.live_hour,panel.live_hour.to_x(x)/Page.W)
		panel.update_time(app.sky.hour,app.sky.climate.description())
		expect(absf(app.sky.hour-panel.live_hour.max_value*x)<.011,"Minute cursor "+str(x))
	expect(panel.time_label.text=="23:59","Before midnight")
	key(KEY_LEFT)
	expect(absf(app.sky.hour-23.-58./60.)<.003,"One minute back")
	scrub(false)
	scrub(true)
	tap(panel.controls.tab[1])
	choices("quality")
	expect(app.quality_applied==3,"Missing graphics presets")
	choices("people")
	for id in ["music","world","mouse","fov"]:
		var s:Page.Dial=panel.sliders[id]
		tap(s,.5)
		expect(absf(float(app.opt[id])-(s.min_value+s.max_value)*.5)<.001,"Slider "+id)
	key(KEY_PAGEDOWN)
	expect(panel.pages[2].visible and panel.tab==2,"Next page")
	choices("topic")
	key(KEY_RIGHT)
	expect(panel.guide.topic==0 and panel.tab==2,"Topic wrap")
	key(KEY_LEFT)
	expect(panel.guide.topic==3 and panel.tab==2,"Previous topic")
	key(KEY_PAGEDOWN)
	expect(panel.pages[0].visible and panel.tab==0,"Wrap")
	key(KEY_PAGEUP)
	expect(panel.pages[2].visible and panel.tab==2,"Previous page")
	joy(JOY_BUTTON_RIGHT_SHOULDER)
	expect(panel.tab==0,"Next gamepad page")
	joy(JOY_BUTTON_LEFT_SHOULDER)
	expect(panel.tab==2,"Previous gamepad page")
	joy(JOY_BUTTON_B)
	expect(app.last=="back","Controller back")
	for code in panel.controls.links:
		tap(panel.controls.links[code])
		expect(app.last==code,"Shortcut "+code)
	var tip:Control=panel.cycle._make_custom_tooltip(panel.cycle.tooltip_text)
	expect(tip!=null and tip.get_child_count()==1,"Hover hint")
	tip.free()
	app.free()
	await process_frame
	print("Options ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
