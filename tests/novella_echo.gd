extends RefCounted
## Script the same inputs as the player without moving the camera directly.
const Echo=preload("res://game/stories/echo/instrument.gd")

static func wait_for(unit,span:float)->void:
	var steps:=ceili(span*60.)
	for i in steps:
		if unit.step==Echo.Step.END:return
		unit.tick(span/steps)

static func button(unit,down:bool,key:=KEY_SPACE)->void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=down
	unit.handle(event)

static func tap(unit,key:=KEY_SPACE)->void:
	button(unit,true,key)
	button(unit,false,key)

static func pan(unit,target:Vector2)->void:
	var from:Vector2=unit.direction
	for i in range(1,28):
		var next:=from.lerp(target,smoothstep(.0,27.,i))
		var e:=InputEventMouseMotion.new()
		e.relative=(unit.direction-next)/unit.sensitivity
		unit.handle(e)
		unit.tick(1./60.)

static func filter(unit)->void:
	for i in 4:
		if i<2:tap(unit,KEY_E)
		else:
			var wheel:=InputEventMouseButton.new()
			wheel.button_index=MOUSE_BUTTON_WHEEL_UP
			wheel.pressed=true
			unit.handle(wheel)
		wait_for(unit,.108)
	wait_for(unit,.31)

func pose(unit,index:int)->void:
	wait_for(unit,.57)
	pan(unit,unit.source+Vector2(-.024,.012))
	if index==1:filter(unit)
	button(unit,true)
	wait_for(unit,2.7 if index==2 else .89)

func exercise(unit,index:int)->bool:
	button(unit,true)
	wait_for(unit,.39)
	button(unit,false)
	if unit.capture>0. or unit.step!=Echo.Step.LISTEN:return false
	pan(unit,unit.source)
	if index==1:
		button(unit,true)
		wait_for(unit,.41)
		button(unit,false)
		if unit.capture>0.:return false
		filter(unit)
	button(unit,true)
	wait_for(unit,Echo.TIME[index]+.11)
	button(unit,false)
	if index==2:
		if unit.step!=Echo.Step.ANSWER:return false
		wait_for(unit,1.98)
		tap(unit)
		wait_for(unit,.55)
		tap(unit)
		wait_for(unit,.21)
		tap(unit)
		if unit.step!=Echo.Step.ANSWER or not unit.taps.is_empty():return false
		wait_for(unit,2.36)
		tap(unit)
		wait_for(unit,.29)
		tap(unit)
		wait_for(unit,.88)
		tap(unit)
	wait_for(unit,1.42)
	return unit.step==Echo.Step.END
