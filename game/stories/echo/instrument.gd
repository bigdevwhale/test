extends Control
## Aiming, band selection and call-and-response. Only the story director
## advances this control. The world and its input state belong to the director.
signal answer_accepted
signal solved
const Deck=preload("res://game/stories/echo/recorder.gd")
const Tape=preload("res://game/stories/echo/field_sound.gd")
const UI=preload("res://game/ui/skin.gd")
const SERIF=preload("res://tex/Literata.ttf")
const INK:=Color("fff3d4")
const AMBER:=Color("ffc174")
const CLEAR:=Color("a7f5d6")
const SHADOW:=Color("0c191a9f")
const BEATS:=[.38,.68,1.56]
const WIDTH:=[.098,.070,.075]
const TIME:=[1.54,1.42,1.88]
const LABELS:=["Голос родника","Звон красных вёдер","Стук у судейской вышки"]
const MEMO:=["Струя звенит у самого среза пушки.","Жесть откликается выше гула.","Стук идёт из-под синей крыши."]
enum Step { LISTEN, ANSWER, WIND, END }
var step:=Step.LISTEN
var station:=0
var tape:Tape
var deck:Deck
var lens:Camera3D
var direction:=Vector2.ZERO
var start:=Vector2.ZERO
var source:=Vector2.ZERO
var offset:=Vector2.ZERO
var movement:=Vector2.ZERO
var own_keys:={}
var held:=false
var recording:=false
var capture:=.0
var time:=.0
var finish_time:=.0
var strength:=.0
var dial:=2.
var notch:=2
var attempt:=""
var message_time:=.0
var missed:=0
var pulse:=.0
var motif:=.0
var played:=false
var taps:=PackedFloat64Array()
var click:=.0
var dusk:=.0
var volume:=Vector2.ZERO
var sensitivity:=.0016
var ready_to_use:=false

static func sites()->Array:
	return [
		{at=Vector2(-617.0285,-238.0878),yaw=2.616,pitch=-.145,
			name="Мостик у Пушки",hint="Встаньте на мостик у родника",
			point=Vector3(-617.5208,17.723,-234.905)},
		{at=Vector2(-535.52,-115.26),yaw=-.427,pitch=.103,
			name="Бирюзовая будка",hint="Подойдите к бирюзовой будке",
			point=Vector3(-528.6652,11.78085,-120.673)},
		{at=Vector2(-401.21,-105.23),yaw=2.367,pitch=-.095,
			name="Над судейской вышкой",hint="Поднимитесь по тропе за вышку",
			point=Vector3(-427.7,30.73,-93.57)}
	]

func setup(game,index:int)->void:
	station=index
	var spot:Dictionary=sites()[index]
	lens=game.walker.cam
	start=Vector2(spot.yaw,spot.pitch)
	direction=start
	var delta:=lens.global_position.direction_to(spot.point)
	source=Vector2(start.x+wrapf(atan2(-delta.x,-delta.z)-start.x,-PI,PI),asin(delta.y))
	sensitivity=clampf(game.walker.sens*.73,.0004,.005)
	dusk=game.sky.night
	notch=0 if index==1 else 2
	dial=float(notch)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tape=Tape.new()
	add_child(tape)
	tape.start(index)
	if DisplayServer.get_name()!="headless":
		deck=Deck.new()
		add_child(deck)
		deck.face.index=index
		deck.face.tuning=index==1
		fit()
		resized.connect(fit)
	ready_to_use=true
	tick(.0)

func fit()->void:
	var height:=minf(size.y*.657,size.x*.483)
	deck.size=Vector2(height*956./788.,height)
	deck.position=size-deck.size+Vector2(13.,6.)

func finish()->void:
	ready_to_use=false
	own_keys.clear()
	held=false
	if tape:tape.shut()
	hide()

func aim(relative:Vector2)->void:
	direction-=relative
	direction.x=clampf(direction.x,start.x-1.42,start.x+1.42)
	direction.y=clampf(direction.y,-1.16,.98)
	movement=(movement-relative*3.1).limit_length(1.)

func notice(text:String)->void:
	attempt=text
	message_time=2.25

func tune(delta:int)->void:
	if station!=1 or step!=Step.LISTEN:return
	var was:=notch
	notch=clampi(notch+delta,0,6)
	if was!=notch:
		tape.sound(Tape.TICK)
		message_time=.0

func handle(event:InputEvent)->void:
	if not ready_to_use or step>=Step.WIND:return
	if event is InputEventMouseMotion:
		if step==Step.LISTEN:aim(event.relative*sensitivity)
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:press(event.pressed)
		if not event.pressed:return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:tune(1)
			MOUSE_BUTTON_WHEEL_DOWN:tune(-1)
			MOUSE_BUTTON_RIGHT:
				if step==Step.ANSWER:replay()
		return
	if event is InputEventKey and not event.echo:
		var code:Key=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		own_keys[code]=event.pressed
		if code==KEY_SPACE:press(event.pressed)
		if not event.pressed:return
		match code:
			KEY_Q:tune(-1)
			KEY_E:tune(1)
			KEY_R:
				if step==Step.ANSWER:replay()

func centered()->bool:
	var threshold:float=WIDTH[station]+.018*smoothstep(12.,32.,time)
	if recording:threshold*=1.28
	return offset.length()<=threshold

func clean()->bool:
	return station!=1 or (notch==4 and absf(4.-dial)<.23)

func press(down:bool)->void:
	if held==down:return
	held=down
	if not down:
		if recording:
			tape.sound(Tape.STOP)
			if capture<.93:notice("Держите кнопку до конца записи")
		recording=false
		return
	if step==Step.ANSWER:
		respond()
	elif not centered() or not clean():
		missed+=1
		click=1.
		tape.sound(Tape.TICK)
		notice("Сначала поймайте звук" if not centered() else "Отделите звон от гула фильтром")

func replay()->void:
	motif=.0
	taps.clear()
	tape.sound(Tape.REPLAY)
	message_time=.0

func respond()->void:
	if not played:
		notice("Сначала послушайте три удара")
		return
	taps.append(time)
	click=1.
	tape.sound(Tape.KNOCK)
	message_time=.0
	if taps.size()!=3:return
	# Only the shape of the rhythm matters. A long pause never times out.
	var close:=taps[1]-taps[0]
	var long:=taps[2]-taps[1]
	if close>.047 and long>=maxf(.235,close*1.6):
		close_case()
	else:
		missed+=1
		replay()
		notice("Два удара подряд, пауза, ещё один")

func close_case()->void:
	recording=false
	step=Step.WIND
	message_time=.0
	finish_time=.0
	answer_accepted.emit()
	if station!=2:tape.sound(Tape.STOP)

func listen(dt:float)->void:
	var keys:=Vector2(float(own_keys.get(KEY_RIGHT,false))-float(own_keys.get(KEY_LEFT,false)),
			float(own_keys.get(KEY_DOWN,false))-float(own_keys.get(KEY_UP,false)))
	if keys.length_squared()>.0:aim(keys.limit_length(1.)*dt*(.44 if strength>.72 else .93))
	offset=Vector2((direction.x-source.x)*cos(source.y),direction.y-source.y)
	strength=exp(-offset.length_squared()*9.1)
	lens.global_basis=Basis.from_euler(Vector3(direction.y,direction.x,.0))
	lens.fov=lerpf(58.,49.,strength)-2.4*capture
	if held and centered() and clean():
		if not recording:
			tape.sound(Tape.LATCH)
			message_time=.0
		recording=true
		capture=minf(1.,capture+dt/TIME[station])
		if capture>=1.:
			if station==2:
				step=Step.ANSWER
				tape.sound(Tape.STOP)
				recording=false
				replay()
			else:close_case()
	else:
		if recording:tape.sound(Tape.STOP)
		recording=false
		capture=maxf(.0,capture-dt*.72)

func answer(dt:float)->void:
	motif+=dt
	pulse=.0
	if not taps.is_empty():return
	for at:float in BEATS:
		if motif>=at:pulse=maxf(pulse,exp(-11.*(motif-at)))
	if motif>1.79:played=true
	if motif>4.18:replay()

func stereo(dt:float)->void:
	var on:=step==Step.LISTEN
	var strength_at_mic:=.15+.79*strength
	var scale:=smoothstep(.0,.32,time)*(1.-smoothstep(.0,.72,finish_time))
	var primary:=Tape.pair(offset.x,strength_at_mic)
	var other:=offset-Vector2(-.615 if station==0 else .533,-.19 if station==2 else .214)
	var trees:=offset+Vector2(.58,.14)
	var secondary:=.08+.5*exp(-other.length_squared()*5.4)
	if station==1:secondary+=.58
	tape.gain[0]=primary*(scale if on else .0)
	tape.gain[1]=Tape.pair(other.x,secondary*scale*(1. if on else .02))
	tape.gain[2]=Tape.pair(trees.x,(.08+.52*exp(-trees.length_squared()*3.))*scale*(1. if on else .08))
	tape.band=dial
	tape.deliver(dt)
	var signal_level:=tape.envelope(time)
	var peak:=maxf(click,pulse)
	var select:=exp(-.38*pow(dial-4.,2)) if station==1 else 1.
	volume=primary*(.83+.58*signal_level)*(.36+.64*select) if on else Vector2.ONE*(.105+.88*peak)
	volume+=Vector2.ONE*.04*sin(time*11.)

func tick(dt:float)->void:
	if not ready_to_use or step==Step.END:return
	time+=dt
	message_time=maxf(.0,message_time-dt)
	click*=exp(-dt*13.)
	movement*=exp(-dt*7.)
	dial=lerpf(dial,float(notch),1.-exp(-dt*17.))
	match step:
		Step.LISTEN:listen(dt)
		Step.ANSWER:answer(dt)
		Step.WIND:
			finish_time+=dt
			if finish_time>=1.17:
				step=Step.END
				solved.emit()
				return
	stereo(dt)
	if deck:
		var raised:=smoothstep(.0,.38,time)*(1.-smoothstep(.74,1.16,finish_time))
		deck.animate(time,dt,movement,volume,recording,click,dial,raised,dusk)
	queue_redraw()

func words(message:String,at:Vector2,pt:int,colour:Color,serif:=false,align:=.0)->void:
	var font:Font=SERIF if serif else UI.font(590)
	var p:=at-Vector2(align*font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x,.0)
	draw_string_outline(font,p+Vector2(0,2),message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(.02,.05,.06,.42*colour.a))
	draw_string(font,p,message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,colour)

func sweep(p:Vector2,r:float,from:float,to:float,c:Color,w:float)->void:
	draw_arc(p,r,from,to,52,SHADOW,w+3.,true)
	draw_arc(p,r,from,to,52,c,w,true)

func pickup(p:Vector2)->void:
	# Two short wavefronts show the monitored source without marking
	# a destination in the landscape. Follow the brighter side by ear or eye.
	var r:=lerpf(53.,32.,strength)
	var locked:=centered()
	var colour:=CLEAR if locked and clean() else AMBER
	var dot:=p+offset.limit_length(.08)*r*11.7
	draw_circle(p,4.7,SHADOW,true,-1,true)
	draw_circle(p,2.4,INK,true,-1,true)

	for j in 4:
		var centre:=PI*.5*j
		var amount:=.24+.32*strength
		sweep(p,r,centre-amount,centre+amount,colour if locked else INK,2.2)
	if not locked:
		draw_circle(dot,10.2,Color("172425"),true,-1,true)
		draw_circle(dot,6.8,AMBER,true,-1,true)
		draw_circle(dot,3.8,Color("fffce7"),true,-1,true)
	for j in 2:
		var angle:=PI if j==0 else .0
		var a:=volume[j]
		for k in 3:
			var size_:=clampf(4.3*a-k,.0,1.)
			if size_>.15:
				draw_arc(p,r+10.+k*8.,angle-.256,angle+.256,10,Color(colour,size_*.79),3.1,true)
	if capture>.0:
		sweep(p,r+4.,-PI*.5,TAU*capture-PI*.5,CLEAR,5.)
	if time>7.5 or missed>0:
		var tip:=""
		if not locked:
			if absf(offset.x)>absf(offset.y):tip="Правее" if offset.x>.0 else "Левее"
			else:tip="Ниже" if offset.y>.0 else "Выше"
		elif not clean():tip="Фильтр выше" if notch<4 else "Фильтр ниже" if notch>4 else ""
		if tip!="":words(tip,p+Vector2(0,96),24,INK,false,.5)

func rhythm(p:Vector2)->void:
	# The top row is the recovered pattern. The lower traces answer
	# every strike immediately, even when the game is muted.
	var x0:=p.x-120.
	var y0:=p.y-36.
	var shape:=minf(motif,1.93)
	for j in 3:
		var beat:float=BEATS[j]
		var at:=Vector2(x0+200.*(beat-BEATS[0]),y0)
		var present:=shape>=beat or played
		var flash:=exp(-8.*(shape-beat)) if shape>=beat and taps.is_empty() else .0
		var col:=AMBER if present else Color("fff3d473")
		for i in range(-2,3):
			var h:float=[6.,13.,20.,11.,4.][i+2]*(1.+flash*.83)
			var dir:=Vector2(i*7.,.0)
			draw_line(at+dir-Vector2.UP*h,at+dir+Vector2.UP*h,SHADOW,8.,true)
			draw_line(at+dir-Vector2.UP*h,at+dir+Vector2.UP*h,col,4.,true)
		if flash>.02:draw_circle(at,38.+(1.-flash)*26.,Color(AMBER,flash),false,3.,true)
	if not played:return
	for i in 3:
		var pos:=Vector2(x0+200.*(BEATS[i]-BEATS[0]),y0+76.)
		draw_circle(pos,11.,SHADOW,true,-1,true)
		draw_circle(pos,8.,CLEAR if i<taps.size() else INK,i<taps.size(),-1. if i<taps.size() else 2.,true)
	if taps.size()==2:
		var enough:=time-taps[1]>=maxf(.235,1.6*(taps[1]-taps[0]))
		if enough:draw_circle(Vector2(x0+236.,y0+76.),18.+2.*sin(time*10.),CLEAR,false,3.,true)

func instruction()->String:
	if message_time>.0:return attempt
	if step==Step.WIND:
		return ["Плёнка поймала шум воды.","Слышно, как дужка задевает жесть.","Два удара рядом. Один вдогонку."][station]
	if step==Step.ANSWER:
		if not played:return "Послушайте стук. Следите за вспышками."
		if taps.size()==2:
			var enough:=time-taps[1]>=maxf(.235,1.6*(taps[1]-taps[0]))
			return "Теперь третий удар" if enough else "Пауза…"
		return "Повторите три удара в своём темпе"
	if not centered():
		if time>11. or missed>0:return MEMO[station]
		return "Поверните микрофон в сторону огонька"
	if not clean():return "Поверните фильтр, чтобы убрать гул"
	if recording:return "Записывайте, пока кольцо не замкнётся"
	return "Звук чистый. Удерживайте кнопку записи"

func controls()->String:
	match step:
		Step.ANSWER:return "ЛКМ или пробел   ·   стучать       R   ·   послушать ещё"
		Step.LISTEN:
			if station==1 and centered() and not clean():return "Колесо мыши или Q / E   ·   настроить фильтр"
			if centered():return "ЛКМ или пробел   ·   удерживать"
			return "Мышь или стрелки   ·   навести"
	return ""

func _draw()->void:
	if not ready_to_use or step==Step.END:return
	var x:=size.x*.052
	var y:=size.y
	# Thin vignette leaves the landscape completely visible between
	# the raised recorder and the field notes in the lower left.
	var path:=PackedVector2Array([Vector2(0,y-388),Vector2(size.x,y-388),size,Vector2(0,y)])
	draw_polygon(path,PackedColorArray([Color("05121500"),Color("05121500"),Color("05121533"),Color("051215e8")]))
	var label:String=LABELS[station]
	if step==Step.WIND:label="Стук в ответ" if station==2 else "На плёнке"
	elif step==Step.ANSWER:label="Ответьте на стук"
	words(label,Vector2(x,y-165),49,INK,true)
	words(instruction(),Vector2(x,y-103),30,INK)
	words(controls(),Vector2(x,y-51),25,AMBER)
	words("Esc   ·   убрать прибор",Vector2(size.x-54.,60),22,INK,false,1.)
	if step==Step.LISTEN:pickup(size*.5)
	elif step==Step.ANSWER:rhythm(size*.5)
