extends Control
## A small speedometer, passenger information and one short-lived prompt.
const Dial:=preload("res://game/ui/driving_dial.gd")
const Hints:=preload("res://game/ui/driving_hints.gd")
const Stop:=preload("res://game/ui/driving_stop.gd")
var counter:=Dial.new()
var passenger:=Stop.new()
var chip:Hints
var hint:Label
var group:Hints
var toast_in:=.0
var group_in:=-1.
var compact:=false

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(counter)
	add_child(passenger)
	resized.connect(place)
	place()

func place()->void:
	var zoom:=clampf(minf(size.x/1660.,size.y/1020.),.65,1.)
	var sc:=zoom*(.81 if compact else .97)
	counter.scale=Vector2.ONE*sc
	counter.position=Vector2(size.x-counter.size.x*sc-24.*zoom,size.y-counter.size.y*sc-14.*zoom)
	passenger.scale=Vector2.ONE*zoom
	if chip:position_hint(chip,zoom)
	if group:position_hint(group,zoom)

func position_hint(row:Hints,zoom:float)->void:
	# Leave the wheel, the handlebars and the driver's hands unobstructed.
	var riding:=passenger.visible or counter.visible
	var left:=zoom*532. if passenger.visible else 90.
	var width:=maxf(260.,size.x-left-90.)
	var sc:=minf(zoom,width/maxf(1.,row.size.x))
	var x:=maxf(left,(size.x-sc*row.size.x)*.5)
	if row.top!=riding:
		row.top=riding
		row.queue_redraw()
	row.scale=Vector2.ONE*sc
	row.position=Vector2(x,(44.*zoom if riding else size.y-102.*zoom)).round()

func show_speed(v:float,d:float,gear:=-2,cockpit:=false)->void:
	var smaller:=cockpit or gear==-2
	var resize:=not counter.visible or compact!=smaller
	compact=smaller
	counter.read(v,d,gear)
	if resize:place()

func show_bus(ride,stops:Array)->void:
	var boarding:=not passenger.visible
	passenger.display(ride,stops)
	if boarding and passenger.visible:
		shortcuts([["Tab","Камера"],["Мышь","Обзор"],["Backspace","Вернуться"],["P","Управление"]],5.)

func message(line:String,hold:=4.4,icon:="")->void:
	if chip:
		chip.hide()
		chip.queue_free()
		chip=null
		hint=null
	if line.is_empty():
		if group:group.show()
		return
	if group:group.hide()
	chip=Hints.new()
	add_child(chip)
	chip.message(line,icon)
	hint=chip.hint
	toast_in=hold
	place()

func shortcuts(rows:Array,hold:=-1.)->void:
	if group:
		group.hide()
		group.queue_free()
		group=null
	if rows.is_empty():return
	group=Hints.new()
	add_child(group)
	group.shortcuts(rows)
	group_in=hold
	if chip:group.hide()
	place()

func clear()->void:
	counter.hide()
	passenger.hide()
	shortcuts([])
	message("")

func advance(dt:float)->void:
	if counter.visible:counter.advance(dt)
	if chip:
		# A brief camera notice must not cause old driving controls to
		# flash up again. Deferred prompts still get their first showing.
		if group and group.modulate.a>.0 and group_in>.0:
			group_in=maxf(.0,group_in-dt)
			if group_in<=.0:shortcuts([])
		toast_in=maxf(.0,toast_in-dt)
		chip.modulate.a=move_toward(chip.modulate.a,1. if toast_in>.0 else .0,dt*(6. if toast_in>.0 else 3.2))
		if toast_in<=.0 and chip.modulate.a<.004:message("")
	elif group:
		if group_in>.0:group_in=maxf(.0,group_in-dt)
		group.modulate.a=move_toward(group.modulate.a,.0 if group_in==.0 else 1.,dt*(3.45 if group_in==.0 else 5.7))
		if group_in==.0 and group.modulate.a<.004:shortcuts([])
