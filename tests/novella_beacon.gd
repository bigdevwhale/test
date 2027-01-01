extends RefCounted
## Model a player's actions, including a miss, an incorrect reply and a replay.
const ANSWERS:=[[0,1,0],[0,1,0,1],[1,1,0,0,1]]

func wait_for(unit,seconds:float)->void:
	var n:=ceili(seconds*20.)
	for i in n:
		if unit.phase==unit.Phase.DONE or unit.ended:return
		unit.tick(seconds/n)

func mouse(unit,down:bool,button:=MOUSE_BUTTON_LEFT)->void:
	var action:=InputEventMouseButton.new()
	action.button_index=button
	action.pressed=down
	unit.handle(action)

func key(unit,k:Key,down:bool)->void:
	var action:=InputEventKey.new()
	action.keycode=k
	action.pressed=down
	unit.handle(action)

func align(unit,index:int)->bool:
	wait_for(unit,1.92 if index==2 else 1.17)
	mouse(unit,true)
	mouse(unit,false)
	if unit.phase!=unit.Phase.FIND:return false
	if index==1:
		key(unit,KEY_RIGHT,true)
		wait_for(unit,.18)
		key(unit,KEY_RIGHT,false)
	var motion:=InputEventMouseMotion.new()
	motion.relative=(unit.look-unit.goal)/unit.SENSITIVITY
	unit.handle(motion)
	wait_for(unit,.63)
	return unit.phase==unit.Phase.CALL

func call_out(unit)->void:
	key(unit,KEY_E,true)
	wait_for(unit,.11)
	key(unit,KEY_E,false)

func prepare(unit,index:int)->bool:
	if not align(unit,index):return false
	call_out(unit)
	wait_for(unit,5.48)
	return unit.phase==unit.Phase.SEND and unit.received==ANSWERS[index].size()

func type_mark(unit,mark:int)->void:
	mouse(unit,true)
	wait_for(unit,.57 if mark==1 else .12)
	mouse(unit,false)
	wait_for(unit,.21)

func pose(unit,index:int)->void:
	if not prepare(unit,index):return
	type_mark(unit,ANSWERS[index][0])
	mouse(unit,true)
	wait_for(unit,.47)

func exercise(unit,index:int)->bool:
	if not prepare(unit,index):return false
	var word:Array=ANSWERS[index]
	type_mark(unit,word[0])
	type_mark(unit,1-word[1])
	if unit.errors!=1 or unit.accepted!=1 or unit.phase!=unit.Phase.SEND:return false
	mouse(unit,true,MOUSE_BUTTON_RIGHT)
	mouse(unit,false,MOUSE_BUTTON_RIGHT)
	if unit.phase!=unit.Phase.LISTEN:return false
	wait_for(unit,5.2)
	if unit.accepted!=1 or unit.phase!=unit.Phase.SEND:return false
	for i in range(1,word.size()):
		if i==1:
			key(unit,KEY_SPACE,true)
			wait_for(unit,1.67 if word[i] else .1)
			key(unit,KEY_SPACE,false)
		elif i==2:
			var code:=KEY_LEFT if word[i]==0 else KEY_RIGHT
			key(unit,code,true)
			key(unit,code,false)
		else:type_mark(unit,word[i])
		wait_for(unit,.32)
	wait_for(unit,6.)
	if index==2 and unit.phase!=unit.Phase.GATHER:return false
	wait_for(unit,13.)
	return unit.phase==unit.Phase.DONE
