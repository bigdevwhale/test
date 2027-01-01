extends Control
## Opening borrows the real city camera. The pause sheet keeps the player's
## exact view, including when they are in the middle of a bus ride.
const S=preload("res://game/ui/summer.gd")
const Art=preload("res://game/ui/souvenir.gd")
const River=preload("res://game/ui/riverside.gd")
const Letter=preload("res://game/ui/home_letter.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const GUIDES:={"letter":"N","stories":"I","map":"M","activities":"Q","menu":"P","album":"O","notes":"J"}
const PAD_GUIDES:={"letter":"X","stories":"Y"}
var host
var title:=false
var cursor:=0
var rows:Array
var left:=.0
var top:=.0
var spacing:=.0
var elapsed:=.0
var runner:=.0
var anim:=PackedFloat32Array()
var before:=Transform3D.IDENTITY
var lens:=.0
var origin:=Vector3.ZERO
var base_hour:=-1.
var held:=false
var gamepad:=false
var river:=River.new()
var letter:Letter
var drift:=Vector2.ZERO
var aim:=Vector2.ZERO
var hints:Dictionary={}
var icons:Array=[]
const Icon=preload("res://game/ui/glyph.gd")
const SIGNS:={"walk":"walk","go":"walk","letter":"postcard","resume_story":"film","map":"map","activities":"bike","notes":"bookmark","menu":"settings","quit":"exit"}
const ABOUT:={"walk":"Аллея Нефтяников","go":"Вернуться туда, где вы остановились","letter":"Мамина просьба и четыре адреса",
	"resume_story":"Сразу к следующей цели","map":"Места, улицы и дома","activities":"Велосипед, машина, рыбалка, книги",
	"notes":"Советы, байки и этюды","menu":"Время года, погода, звук, управление","quit":"Прогулка сохранится"}

func setup(g,opening:bool,highlight:="")->void:
	host=g
	Art.print_on(self)
	title=opening
	mouse_filter=Control.MOUSE_FILTER_STOP
	gamepad=g.cinema.get("pad")==true
	var journal=g.cinema.journal
	var active:bool=not journal.active.is_empty()
	var begun:bool=active or journal.rolls.values().any(func(line):return line.step>0 or line.print>=0)
	if title:
		river.season_print(g.sky.climate.months)
		letter=Letter.new()
		letter.finished=journal.get("cut") in [0,1]
		before=g.walker.cam.global_transform
		lens=g.walker.cam.fov
		base_hour=g.sky.hour
		g.sky.set_hour(River.golden_hour(g.sky.climate.solar_tilt)+.14,true)
		var x:=695.
		var z:=66.
		origin=Vector3(x,g.world.ground(x,z)+g.town.lift(x,z)+9.3,z)
		g.walker.cam.fov=39.
		fly()
		rows=[["walk","Начать прогулку"],["letter","Продолжить поиски" if begun else "Письмо из дома"]]
		if active:rows.append(["resume_story","К последней плёнке"])
		# The reel box sits beside the letter now. Return to that line.
		if highlight=="stories":highlight="letter"
	else:
		if highlight=="stories":highlight="letter"
		if highlight=="album":highlight="notes"
		rows=[["go","Продолжить"],["letter","История «Август»"]]
	rows.append(["map","Карта города"])
	if not title:
		rows.append_array([["activities","Занятия"],["notes","Дневник"]])
	rows.append_array([["menu","Настройки"],["quit","Выйти из игры"]])
	for i in rows.size():
		if rows[i][0]==highlight:cursor=i
		anim.append(.0)
		icons.append(Icon.create(self,SIGNS[rows[i][0]],Vector2.ZERO,34.,S.LIGHT))
	anim[cursor]=1.
	runner=float(cursor)
	reframe()
	resized.connect(reframe)

func reframe()->void:
	left=maxf(148.,size.x*.078)
	top=(size.y-1080.)*.5+(480. if title else 284.)
	spacing=(73. if rows.size()>5 else 83.) if title else 77.
	var shade:=get_parent().get_child(0) as ColorRect
	if shade:River.shade(shade,title,size.x,size.y)
	if letter:letter.layout(size,elapsed,drift)
	queue_redraw()

func restore()->void:
	if not title:return
	host.walker.cam.global_transform=before
	host.walker.cam.fov=lens
	host.sky.set_hour(base_hour,true)

func fly()->void:
	var t:=elapsed*.079
	var orient:=Vector3(deg_to_rad(-4.+sin(t*.72)*.67),deg_to_rad(-287.+sin(t)*2.9),.0)
	var pos:=origin+Vector3(sin(t*.9)*3.,sin(t*1.6)*.28,1.1*(cos(t)-1.))
	host.walker.cam.global_transform=Transform3D(Basis.from_euler(orient),pos)

func _process(dt:float)->void:
	if not visible or not is_visible_in_tree() or not host:return
	elapsed+=dt
	if title:
		fly()
		drift=drift.lerp(aim,1.-exp(-dt*3.1))
		letter.focus=move_toward(letter.focus,1. if rows[cursor][0]=="letter" else .0,dt*2.7)
		letter.layout(size,elapsed,drift)
	runner=lerpf(runner,float(cursor),1.-exp(-dt*21.))
	for i in rows.size():
		var on:=i==cursor
		anim[i]=move_toward(anim[i],1. if on else .0,dt*(4.4 if on else 6.7))
	queue_redraw()

func pick(p:Vector2)->int:
	if letter and letter.touches(p):return 1
	if p.x<left-66. or p.x>left+535.:return -1
	var i:=roundi((p.y-top)/spacing)
	return i if i>=0 and i<rows.size() else -1

func choose(i:int)->void:
	if i<0 or i>=rows.size() or i==cursor:return
	cursor=i
	if host.get("outing"):host.outing.fx.leaf()

func enter(name_:String)->void:
	Art.pad=gamepad
	if host.cinema.get("pad")!=null:host.cinema.pad=gamepad
	host.command(name_)

func shortcut(p:Vector2)->String:
	for action in hints:
		if hints[action].has_point(p):return action
	return ""

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or not host:return
	if e is InputEventMouseMotion:
		if e.relative.length_squared()>1.:
			aim=Vector2(12.,9.)*(Vector2(.5,.5)-e.position/size)
			var row:=pick(e.position)
			choose(row)
			mouse_default_cursor_shape=CURSOR_POINTING_HAND if row>=0 or shortcut(e.position)!="" else CURSOR_ARROW
			gamepad=false
		return
	if e is InputEventKey and e.physical_keycode==KEY_F11:return
	get_viewport().set_input_as_handled()
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_Y:
		if absf(e.axis_value)<.35:held=false
		if absf(e.axis_value)>.67 and not held:
			held=true
			gamepad=true
			choose(posmod(cursor+signi(int(e.axis_value*2.)),rows.size()))
		return
	if e is InputEventMouseButton and e.pressed:
		gamepad=false
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP:choose(posmod(cursor-1,rows.size()))
			MOUSE_BUTTON_WHEEL_DOWN:choose((cursor+1)%rows.size())
			MOUSE_BUTTON_LEFT:
				var h:=pick(e.position)
				var action:=shortcut(e.position)
				if h>=0:enter(rows[h][0])
				elif action!="":enter(rows[cursor][0] if action=="accept" else action)
			MOUSE_BUTTON_RIGHT:if not title:enter("go")
		return
	var code:=S.code(e)
	if code==KEY_NONE:return
	gamepad=e is InputEventJoypadButton
	match code:
		KEY_UP,KEY_W,KEY_LEFT,KEY_A:choose(posmod(cursor-1,rows.size()))
		KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D:choose((cursor+1)%rows.size())
		KEY_ESCAPE:if not title:enter("go")
		KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER:enter(rows[cursor][0])
		KEY_I:enter("stories")
		KEY_N:enter("letter")
		KEY_X:if gamepad:enter("letter")
		KEY_P:enter("menu")
		KEY_M:enter("map")
		KEY_Q,KEY_J,KEY_O,KEY_B,KEY_C,KEY_K,KEY_F,KEY_G,KEY_R:
			if not title:
				enter({KEY_Q:"activities",KEY_J:"notes",KEY_O:"album",KEY_B:"bike",KEY_C:"car",KEY_K:"garage",KEY_F:"fish",KEY_G:"rest",KEY_R:"reader"}[code])

func _draw()->void:
	if not host:return
	var y:=(size.y-1080.)*.5
	river.draw(self,elapsed,title,drift,1. if title else .64)
	if title:
		Art.heading(self,Vector2(left,y+99.))
		letter.draw(self)
	else:
		Art.city(self,Vector2(left-3.,y+72.),440.,S.LIGHT,S.BRASS)
		S.label(self,"ПАУЗА",Vector2(left,y+214),23,S.BRASS,660,false,6)
		S.rule(self,Vector2(left+142,y+205),Vector2(left+309,y+205),Color(S.BRASS,.66))
		var clock:float=host.sky.hour
		var text:="%02d:%02d" % [int(clock),int(clock*60)%60]
		var point:=Vector2(size.x-86.,y+117)
		S.board(self,Rect2(point.x-392.,point.y-71.,424.,196.),1.,18.)
		sunset(point-Vector2(330.,17.),clock)
		S.rule(self,point+Vector2(-362.,66.),point+Vector2(.0,66.),Color(S.LIGHT,.2),1.4)
		S.reel(self,point+Vector2(-346.,95.),14.,S.BRASS,elapsed*.2)
		S.label(self,"Плёнки «Августа»",point+Vector2(-320.,103.),21,S.LIGHT,560)
		S.label(self,"%d из 4"%host.cinema.journal.found(),point+Vector2(0,103.),21,S.BRASS,700,false,0,1.)
		S.label(self,text,point,49,S.LIGHT,570,false,0,1.,.25)
		S.label(self,host.sky.climate.description(),point+Vector2(0,42),23,S.LIGHT,510,false,0,1.,.23)
	menu()
	hints.clear()
	var bottom:=Vector2(left,size.y-84.)
	bottom.x=hint("accept","A" if gamepad else "Enter","Выбрать",bottom)+40.
	if not title:
		bottom.x=hint("go","B" if gamepad else "Esc","Продолжить",bottom)+40.
		if not gamepad:
			bottom.x=hint("stories","I","Киноплёнки",bottom)+40.
			hint("album","O","Открытки",bottom)
	else:
		hint("stories","Y" if gamepad else "I","Киноплёнки",bottom)

func hint(action:String,button:String,word:String,p:Vector2)->float:
	var x:=Art.key(self,button,p,S.LIGHT,19,gamepad)+13.
	S.label(self,word,Vector2(x,p.y+7.),21,S.LIGHT,540)
	x+=S.width(word,21,540)
	hints[action]=Rect2(p.x-8,p.y-25,x-p.x+16,50.)
	return x

func menu()->void:
	var pt:=43 if title else 38
	for i in rows.size():
		var ink:=1.-pow(1.-anim[i],3.)
		var row:String=rows[i][0]
		var at:=Vector2(left+12.*ink,top+spacing*i)
		var words:String=rows[i][1]
		var span:=S.width(words,pt,560,true)
		if ink>.01:
			# The chosen line is lit softly.
			var breath:=.94+.06*sin(elapsed*1.9)
			S.glow(self,at+Vector2(150.,2.),Vector2(470.*lerpf(.6,1.,ink),62.),Color(S.LIGHT,.16*ink*breath))
			S.beam(self,Rect2(left+40.,at.y+spacing*.5-4.,430.*ink,1.6),Color(S.LIGHT,.55*ink))
			S.glow(self,at+Vector2(17.,.0),Vector2.ONE*78.,Color(S.LIGHT,.2*ink*breath))
			S.label(self,ABOUT[row],at+Vector2(59.,29.),19,Color(S.BRASS,ink*ink),500,false,0,.0,.3)
			var hotkey:String=(PAD_GUIDES if gamepad else GUIDES).get(row,"")
			if hotkey!="":Art.key(self,hotkey,at+Vector2(82.+span,-8.),Color(S.LIGHT,ink*ink*.9),17,gamepad,31.)
		var icon=icons[i]
		icon.position=at+Vector2(.0,-17.)
		icon.set_glyph(SIGNS[row],Color(S.BRASS,.75).lerp(S.LIGHT,ink))
		S.label(self,words,at+Vector2(58.,pt*.33-10.*ink),pt,Color(S.LIGHT,.9).lerp(Color.WHITE,ink),560,true,0,.0,.45)

func sunset(p:Vector2,hour:float)->void:
	var dusk:=River.golden_hour(host.sky.climate.solar_tilt)+.48
	var dawn:=River.NOON*2.-dusk
	if hour<dawn or hour>dusk:
		draw_circle(p,18.,S.LIGHT,true,-1.,true)
		draw_circle(p+Vector2(7,-6),16.,Color("24282c"),true,-1.,true)
		S.diamond(self,p+Vector2(24,-14),3.)
		S.diamond(self,p+Vector2(10,-21),2.)
	else:
		var set_:=1.-smoothstep(.0,1.3,minf(hour-dawn,dusk-hour))
		var sun:=p+Vector2(0,7.*set_-4.)
		draw_circle(sun,12.,S.BRASS,true,-1.,true)
		for j in 9:
			var dir:=Vector2.from_angle(PI*j/8.-PI)
			S.rule(self,sun+dir*16.,sun+dir*23.,S.BRASS,2.)
		for i in 2:
			var a:=Vector2(24.-i*7.,0)
			var at:=p+Vector2(.0,15.+i*6.)
			S.rule(self,at-a,at+a,S.BRASS,2.)
