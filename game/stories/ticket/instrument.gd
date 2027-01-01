extends Control
## Three physical records of a route: a luggage tag, a carbon and the clerk's journal.
signal answer_accepted
signal solved
const S=preload("res://game/ui/summer.gd")
const Desk=preload("res://game/stories/ticket/workbench.gd")
const Rub=preload("res://game/stories/ticket/rubbing.gd")
const CODE:=[0,4,7]
const ORDER:=[1,2,0]
const HINT:=[
	"Номер на бирке подходит и к замку.",
	"Проведите грифелем по всей рамке, от края до края.",
	"Ищите время на каждом листке. Начните с самой ранней отметки."]
var station:=0
var cursor:=0
var numbers:=[8,6,9]
var display:=[8.,6.,9.]
var selected:Array[int]=[]
var lead:=Rub.new()
var brush:=Vector2(184.,66.)
var keys:={}
var held:=false
var dragged:=Vector2.ZERO
var pointer:=Vector2(-162.,0.)
var moving:=false
var time:=.0
var trouble:=.0
var attempts:=0
var note:=""
var press:=.0
var scratch_delay:=.0
var complete:=false
var elapsed:=.0
var sent:=false
var desk:Desk
var audio:=preload("res://game/stories/effects.gd").new()

static func sites()->Array:
	return [
		{at=Vector2(76.9,3884.5),yaw=2.827,pitch=.157,name="Вход в вокзал",hint="Подойдите к вокзалу со стороны города"},
		{at=Vector2(57.,3926.),yaw=-.42,pitch=.12,name="У перрона",hint="Обойдите вокзал справа и выйдите к перрону"},
		{at=Vector2(93.7,3947.2),yaw=1.379,pitch=-.157,name="Переход над путями",hint="По лестнице у вокзала поднимитесь на переход"}
	]

func setup(_game,index:int)->void:
	station=index
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(audio)
	desk=Desk.new()
	add_child(desk)
	desk.prepare(self)
	if station==0:audio.play("clasp",-6.,.89)
	else:audio.play("paper",.0,.95)
	if station==2:audio.play("train",-3.,1.)

func finish()->void:
	if is_instance_valid(desk):desk.unit=null
	# The rubbing is attached to the slip in the second scene only.
	if is_instance_valid(lead) and not lead.get_parent():lead.free()
	hide()

func _exit_tree()->void:
	finish()

func fault(s:String)->void:
	trouble=2.6
	attempts+=1
	note=s
	audio.play("key",-4.,.62,.12)

func turn(n:int)->void:
	if complete:return
	numbers[cursor]+=n
	audio.play("metal",1.,.94+.08*cursor,.12)
	trouble=.0

func move_by(n:int)->void:
	cursor=posmod(cursor+n,3)
	if station==2 and selected.size()<3:
		while selected.has(cursor):cursor=posmod(cursor+n,3)
	audio.play("paper",-7.,1.4,.51)

func back()->void:
	if selected.is_empty() or complete:return
	cursor=selected.pop_back()
	trouble=.0
	audio.play("paper",1.,1.2,.36)

func accept_answer()->void:
	complete=true
	answer_accepted.emit()

func attempt()->void:
	match station:
		0:
			for i in 3:
				if posmod(numbers[i],10)!=CODE[i]:
					fault("Защёлка держит. На бирке три цифры.")
					if attempts>=2:cursor=i
					return
			accept_answer()
			audio.play("clasp",1.)
		2:
			if selected.has(cursor):
				fault("Здесь уже стоит печать.")
				return
			if ORDER[selected.size()]!=cursor:
				fault("Сначала более ранняя квитанция." if selected.is_empty() else "Между ними было ещё одно событие.")
				return
			selected.append(cursor)
			press=.36
			trouble=.0
			audio.play("stamp",.0,1.05-.075*selected.size(),.11)
			if selected.size()==3:accept_answer()
			else:
				cursor=posmod(cursor+1,3)
				if selected.has(cursor):cursor=posmod(cursor+1,3)

func select_mouse()->void:
	var stride:=156. if station==0 else 462.
	cursor=clampi(1+roundi(pointer.x/stride),0,2)

func handle(e:InputEvent)->void:
	if complete:return
	if e is InputEventMouseMotion:
		var delta:Vector2=e.relative
		if station==1:
			brush=(brush+delta).clamp(Vector2.ZERO,Rub.SPAN)
			moving=true
		elif station==0 and held:
			dragged.y-=delta.y
			if absf(dragged.y)>=28.:
				var count:=int(dragged.y/28.)
				turn(clampi(count,-5,5))
				dragged.y=fmod(dragged.y,28.)
		else:
			pointer=(pointer+delta).clamp(Vector2(-660,-225),Vector2(660,225))
			select_mouse()
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if station==2:back()
			elif station==0:attempt()
			return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var n:=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
			if station==0:turn(n)
			elif station==2:move_by(-n)
			return
	var k:int=e.physical_keycode if e is InputEventKey else KEY_NONE
	if e is InputEventKey and not k:k=e.keycode
	if e is InputEventKey and k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_A,KEY_W,KEY_D,KEY_S]:
		if e.pressed:keys[k]=true
		else:keys.erase(k)
		if station==1 or not e.pressed:return
		if k in [KEY_A,KEY_LEFT]:move_by(-1)
		if k in [KEY_D,KEY_RIGHT]:move_by(1)
		if station==0:
			if k in [KEY_UP,KEY_W]:turn(1)
			if k in [KEY_DOWN,KEY_S]:turn(-1)
		pointer.x=(cursor-1)*(156. if station==0 else 462.)
		return
	if e is InputEventKey and e.echo:return
	if k in [KEY_BACKSPACE,KEY_DELETE] and e.pressed:
		if station==2:back()
		return
	var mouse:bool=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	if not mouse and k not in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:return
	if station==1:
		held=e.pressed
		lead.last=brush/5. if held else Vector2.INF
	elif station==0 and mouse:
		if e.pressed:
			held=true
			dragged=Vector2.ZERO
		else:
			held=false
			if [posmod(numbers[0],10),posmod(numbers[1],10),posmod(numbers[2],10)]==CODE:attempt()
	elif e.pressed:attempt()

func axis(first:int,second:int)->float:
	return 1. if keys.has(first) or keys.has(second) else .0

func tick(dt:float)->void:
	if sent:return
	time+=dt
	press=maxf(.0,press-dt)
	trouble=maxf(.0,trouble-dt)
	if station==0:
		for i in 3:display[i]=lerpf(display[i],numbers[i],1.-exp(-dt*17.))
	if station==1 and not complete:
		var delta:=Vector2(axis(KEY_RIGHT,KEY_D)-axis(KEY_LEFT,KEY_A),axis(KEY_DOWN,KEY_S)-axis(KEY_UP,KEY_W))
		brush=(brush+delta.normalized()*dt*525.).clamp(Vector2.ZERO,Rub.SPAN)
		scratch_delay-=dt
		if held and (moving or not delta.is_zero_approx() or not lead.last.is_finite()):
			lead.pencil(brush)
			moving=false
			if scratch_delay<=.0:
				scratch_delay=.55
				audio.play("paper",-3.,1.1+.19*sin(time*4.),.48)
			if lead.percentage>=.72:
				accept_answer()
				audio.play("paper",.0,.83)
	if complete:
		elapsed+=dt
		if station==1:lead.fix(smoothstep(.0,.52,elapsed))
		if elapsed>=[1.43,2.38,1.71][station]:
			sent=true
			solved.emit()
	desk.advance()
