extends RefCounted

func key(u,k:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	u.handle(e)

func press(u,k:Key)->void:
	key(u,k,true)
	key(u,k,false)
	u.tick(.07)

func move(u,delta:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.relative=delta
	u.handle(e)
	u.tick(.04)

func hold(u,k:Key,t:float)->void:
	key(u,k,true)
	for j in ceili(30*t):u.tick(1./30.)
	key(u,k,false)

func pose(u,index:int)->void:
	for i in 25:u.tick(.033)
	match index:
		0:
			press(u,KEY_UP)
			press(u,KEY_UP)
			press(u,KEY_RIGHT)
			press(u,KEY_DOWN)
			press(u,KEY_DOWN)
			press(u,KEY_RIGHT)
		1:
			move(u,Vector2(-320,-8))
			key(u,KEY_SPACE,true)
			move(u,Vector2(892,-24))
			move(u,Vector2(-221,82))
			key(u,KEY_SPACE,false)
		2:
			press(u,KEY_RIGHT)
			press(u,KEY_E)
	for i in 6:u.tick(.033)

func exercise(u,index:int)->bool:
	if index!=1:
		press(u,KEY_E)
		if u.complete or u.attempts!=1:return false
	else:
		move(u,Vector2(880,0))
		move(u,Vector2(-636,0))
		if u.lead.stained!=0:return false
	pose(u,index)
	match index:
		0:
			press(u,KEY_DOWN)
			press(u,KEY_DOWN)
			press(u,KEY_E)
		1:
			key(u,KEY_SPACE,true)
			hold(u,KEY_LEFT,1.8)
			hold(u,KEY_DOWN,.17)
			hold(u,KEY_RIGHT,1.8)
			hold(u,KEY_UP,.18)
			hold(u,KEY_LEFT,1.8)
			hold(u,KEY_UP,.13)
			hold(u,KEY_RIGHT,1.8)
			key(u,KEY_SPACE,false)
		2:
			press(u,KEY_BACKSPACE)
			if not u.selected.is_empty():return false
			press(u,KEY_E)
			press(u,KEY_E)
			press(u,KEY_E)
	for t in 100:u.tick(1./30.)
	return u.complete and u.sent
