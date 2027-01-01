extends Control
## The projectionist's little synchroniser. Three scratches left by his
## chinagraph pencil line up with the three taps in both camera negatives.
signal decided(which:int)
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Roll=preload("res://game/stories/home/duplex.gd")
const Sound=preload("res://game/stories/effects.gd")
const Layout=preload("res://game/stories/home/gate.gd")
enum Phase {ALIGN,REVEAL,CUT}
var phase:=Phase.ALIGN
var manager
var shot
var reference:ImageTexture
var offset:=19.
var elapsed:=.0
var age:=.0
var held:=false
var latch:=.0
var slow:=.0
var cool:=.0
var drag:=Vector2.INF
var baseline:=.0
var selected:=0
var hits:Array[Rect2]=[]
var tried:=false
var voice:=AudioStreamPlayer.new()
var knocking:AudioStreamWAV
var reels:=Sound.new()
var pad:=false
var mat:=ShaderMaterial.new()

func setup(context,source)->void:
	manager=context
	shot=source
	pad=manager.pad
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var desk:=ColorRect.new()
	desk.show_behind_parent=true
	desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.shader=preload("res://game/stories/darkroom/worktop.gdshader")
	desk.material=mat
	add_child(desk)
	add_child(reels)
	add_child(voice)
	voice.bus="World"
	voice.volume_db=-2.
	knocking=Sound.echo_track(true)
	if knocking:voice.stream=knocking
	if manager.journal.cut>=0:selected=manager.journal.cut
	if manager.journal.aligned:
		offset=.0
		begin()
	else:
		shot.select(32)
		var p:Image=shot.texture.get_image()
		reference=ImageTexture.create_from_image(p.get_region(Rect2i(0,0,Roll.SIDE,Roll.SIDE)))
		shot.select(32+int(offset))
		reels.play("clasp",-6.)
	resized.connect(reframe)
	reframe()

func reframe()->void:
	mat.set_shader_parameter("extent",size)
	hits.clear()
	var o:=size*.5
	hits.append(Rect2(o+Vector2(-660.,365.),Vector2(636.,80.)))
	hits.append(Rect2(o+Vector2(24.,365.),Vector2(636.,80.)))
	queue_redraw()

func begin()->void:
	held=false
	drag=Vector2.INF
	phase=Phase.REVEAL
	voice.stop()
	elapsed=.0
	offset=.0
	shot.select(0)
	if not manager.journal.aligned:
		manager.journal.aligned=true
		manager.host.store()
	reels.play("metal",-8.,.872)
	queue_redraw()

func nudge(delta:float)->void:
	var last:=roundi(offset)
	offset=clampf(offset+delta,-31.,31.)
	if absf(offset)<.4:offset=.0
	if last!=roundi(offset) and cool<=.0:
		reels.play("key",-14.,1.43)
		cool=.11
	shot.select(32+roundi(offset))

func confirm()->void:
	if phase==Phase.ALIGN:
		if absf(offset)<=1.25:begin()
		else:
			tried=true
			manager.pat()
	elif phase==Phase.CUT and latch>=.47:
		decided.emit(selected)

func replay()->void:
	if phase==Phase.CUT:
		begin()
	elif phase==Phase.ALIGN and knocking:
		voice.play()

func back()->void:
	manager.cancel()

func handle(e:InputEvent)->void:
	if e is InputEventKey:pad=false
	if e is InputEventJoypadButton:pad=true
	var k:=S.code(e)
	if e is InputEventKey and not e.pressed and e.physical_keycode in [KEY_SPACE,KEY_E]:held=false
	if e is InputEventJoypadButton and not e.pressed and e.button_index==JOY_BUTTON_A:held=false
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
		back()
		return
	if phase==Phase.REVEAL:return
	var o:=size*.5
	if e is InputEventMouseMotion:
		pad=false
		if phase==Phase.ALIGN and drag.is_finite():nudge(baseline+(e.position.x-drag.x)/Layout.PITCH-offset)
		if phase==Phase.CUT:
			for i in hits.size():
				if hits[i].has_point(e.position):selected=i
		return
	if e is InputEventMouseButton:
		pad=false
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			drag=Vector2.INF
			held=false
			if phase==Phase.ALIGN and absf(offset)<1.25:begin()
			return
		if not e.pressed:return
		if e.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(o+Vector2(585.,-505.),Vector2(209.,81.)).has_point(e.position):
				back()
			elif phase==Phase.CUT:
				for i in hits.size():
					if hits[i].has_point(e.position):
						selected=i
						confirm()
						return
				if e.position.y>o.y+449.:replay()
			elif e.position.y>o.y+356.:
				if e.position.x<o.x:replay()
				else:held=true
			else:
				drag=e.position
				baseline=offset
		elif phase==Phase.ALIGN:
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:nudge(-1.)
			elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:nudge(1.)
		return
	if k in [KEY_R,KEY_X]:
		replay()
		return
	if phase==Phase.ALIGN:
		if e is InputEventKey and e.pressed and e.echo:k=e.physical_keycode
		match k:
			KEY_LEFT,KEY_A,KEY_DOWN:nudge(-1.)
			KEY_RIGHT,KEY_D,KEY_UP:nudge(1.)
			KEY_SPACE,KEY_E:held=true
			KEY_ENTER:
				if pad:held=true
				else:confirm()
			KEY_KP_ENTER:confirm()
		return
	match k:
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB,KEY_UP,KEY_DOWN:
			selected=1-selected
			manager.pat()
		KEY_1,KEY_2:
			selected=k-KEY_1
			confirm()
		KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:confirm()

func tick(dt:float)->void:
	var step:=minf(dt,.085)
	age+=step
	cool=maxf(.0,cool-step)
	match phase:
		Phase.ALIGN:
			if held:
				nudge(move_toward(offset,.0,19.*step)-offset)
				if absf(offset)<.45:
					begin()
					return
			if absf(offset)<1.25 and not drag.is_finite():
				slow+=step
				if slow>.41:begin()
			else:slow=.0
			if age>12.:tried=true
		Phase.REVEAL:
			var before:=elapsed
			elapsed+=step
			if elapsed>=1.62 and before<1.62 and knocking:voice.play()
			shot.select(floori(elapsed*Roll.FPS))
			if elapsed>=Roll.DURATION:
				phase=Phase.CUT
				latch=.0
				manager.pat()
		Phase.CUT:latch+=step
	queue_redraw()

func _draw()->void:
	if manager:Layout.draw(self)
