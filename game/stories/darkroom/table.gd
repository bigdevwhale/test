extends Control
## A small, optional fifth scene after the four films. No timer or wrong cut.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Prints=preload("res://game/stories/darkroom/prints.gd")
const Art=preload("res://game/ui/stills.gd")
const Bath=preload("res://game/stories/darkroom/bath.gdshader")
const ROOM:="res://snd/august_tray.ogg"
const GAP:=Vector2(572,389)
const DONE:=Vector2(541.,361.)
enum Phase { STACK, FIT, WATER, LIGHT, PHOTO }
var phase:=Phase.STACK
var d
var logbook
var prints:=Prints.new()
var clock:=.0
var age:=.0
var turn:=.0
var turned:=false
var fit:=.0
var selected:=-1
var hover:=0
var grab:=-1
var click:=Vector2.ZERO
var drag:=Vector2.ZERO
var pulling:=false
var places:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var moves:=0
var dish:=Control.new()
var print_:=TextureRect.new()
var water:=ShaderMaterial.new()
var left:=false
var right:=false
var automatic:=false
var stick:=.0
var wash:=.0
var force:=.0
var depth:=.0
var light:=.0
var photo:Texture2D
var reverse:=false
var flip:=.0
var slosh:=AudioStreamPlayer.new()
var delay:=.0
var water_time:=.0
var from_right:=false
var hints:={}
var surface:=ShaderMaterial.new()

func setup(director)->void:
	d=director
	logbook=d.journal
	var desk:=ColorRect.new()
	desk.show_behind_parent=true
	desk.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(desk)
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.shader=preload("res://game/stories/darkroom/worktop.gdshader")
	desk.material=surface
	resized.connect(update_surface)
	update_surface()
	prints.prepare(self)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 4:
		places[logbook.order[i]]=offset(i)
		prints.photograph(i)
	photo=Prints.read("reverse")
	if not photo:photo=Prints.read("company")
	if not photo:photo=prints.photograph(0)
	add_child(slosh)
	if ResourceLoader.exists(ROOM):slosh.stream=load(ROOM)
	slosh.bus="World"
	slosh.volume_db=5.5
	dish.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(dish)
	dish.draw.connect(draw_dish)
	dish.add_child(print_)
	print_.mouse_filter=Control.MOUSE_FILTER_IGNORE
	print_.position=Vector2(-495.,-330.)
	print_.size=Vector2(990.,660.)
	print_.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	print_.texture=photo
	water.shader=Bath
	print_.material=water
	dish.hide()
	if logbook.developed:
		change(Phase.PHOTO)
	elif logbook.order==logbook.TOGETHER:
		turn=1.
		turned=true
		change(Phase.FIT)
	else:
		if logbook.order!=logbook.MIXED:
			turned=true
			turn=1.
		d.pat()

func update_surface()->void:
	surface.set_shader_parameter("extent",size)

func change(stage:Phase)->void:
	phase=stage
	age=.0
	hints.clear()
	grab=-1
	selected=-1
	pulling=false
	surface.set_shader_parameter("red",1. if stage in [Phase.WATER,Phase.LIGHT] else .0)
	if stage==Phase.FIT:
		turned=true
		d.audio.play("stamp",-4.,.78,.11)
	elif stage==Phase.WATER:
		dish.show()
		wash_sound(.0,1.98)
	elif stage==Phase.LIGHT:
		logbook.developed=true
		d.host.store()
		wash_sound(6.32,2.4)
	elif stage==Phase.PHOTO:
		dish.hide()
		d.pat()
	queue_redraw()

func wash_sound(start:float,duration:float)->void:
	if not slosh.stream:return
	water_time=duration
	slosh.volume_db=6.
	slosh.play(start)

func centre()->Vector2:
	return size*.5+Vector2(0,8)

func offset(slot:int)->Vector2:
	return (Vector2(slot%2,slot/2)-Vector2(.5,.5))*GAP.lerp(DONE,fit)

func hit(p:Vector2)->int:
	for i in 4:
		if Rect2(centre()+offset(i)-Prints.SHEET*.5,Prints.SHEET).has_point(p):return i
	return -1

func exchange(a:int,b:int)->void:
	selected=-1
	if not logbook.swap_prints(a,b):return
	moves+=1
	d.host.store()
	d.pat()
	if logbook.order==logbook.TOGETHER:change(Phase.FIT)

func tap(target:int)->void:
	if not turned:
		turn_over()
	elif selected>=0:exchange(selected,target)
	else:
		selected=target
		d.pat()

func turn_over()->void:
	if phase==Phase.STACK:
		turned=not turned
		selected=-1
		grab=-1
		pulling=false
	elif phase==Phase.PHOTO:reverse=not reverse
	else:return
	d.pat()

func back()->void:
	if phase==Phase.STACK and (selected>=0 or grab>=0):
		selected=-1
		grab=-1
		pulling=false
		return
	d.book("show")

func action(k:int)->void:
	if k==KEY_I:
		d.book("show")
		return
	match phase:
		Phase.STACK:
			match k:
				KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:hover^=1
				KEY_UP,KEY_DOWN,KEY_W,KEY_S:hover^=2
				KEY_1,KEY_2,KEY_3,KEY_4:
					hover=k-KEY_1
					tap(hover)
				KEY_SPACE,KEY_X,KEY_F:turn_over()
				KEY_ENTER,KEY_KP_ENTER,KEY_E:tap(hover)
		Phase.FIT:
			if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:change(Phase.WATER)
		Phase.PHOTO:
			if k in [KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_X,KEY_F]:turn_over()
			elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:d.book("show")

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		back()
		return
	if phase==Phase.WATER:
		if event is InputEventKey:
			match event.physical_keycode if event.physical_keycode else event.keycode:
				KEY_LEFT,KEY_A:left=event.pressed
				KEY_RIGHT,KEY_D:right=event.pressed
				KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER:automatic=event.pressed
		elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_RIGHT_X]:stick=event.axis_value
		elif event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A:automatic=event.pressed
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:automatic=event.pressed
		elif event is InputEventMouseMotion:
			force=clampf(force+event.relative.x*.011,-1.,1.)
		return
	if event is InputEventMouseMotion and phase==Phase.STACK:
		var slot:=hit(event.position)
		if slot>=0:hover=slot
		if grab>=0:
			drag=event.position-click
			pulling=drag.length()>18.
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=event.position
		if event.pressed:
			for k:int in hints:
				if hints[k].has_point(p):
					if k==KEY_ESCAPE:back()
					else:action(k)
					return
		if phase==Phase.STACK:
			var slot:=hit(p)
			if event.pressed:
				if slot>=0:
					grab=slot
					hover=slot
					click=p
					drag=Vector2.ZERO
					pulling=false
			elif grab>=0:
				var start:=grab
				grab=-1
				if slot>=0:
					if pulling and slot!=start and turned:exchange(start,slot)
					else:tap(slot)
				pulling=false
		elif event.pressed:
			if phase==Phase.PHOTO:turn_over()
			elif phase==Phase.FIT:change(Phase.WATER)
		return
	action(S.code(event))

func tick(dt:float)->void:
	clock+=dt
	age+=dt
	delay=maxf(.0,delay-dt)
	if slosh.playing:
		water_time-=dt
		slosh.volume_db=6.-52.*(1.-smoothstep(.0,.112,water_time))
		if water_time<=.0:slosh.stop()
	if phase in [Phase.STACK,Phase.FIT]:
		turn=move_toward(turn,1. if turned else .0,dt*2.56)
		if phase==Phase.FIT:fit=smoothstep(.04,.77,age)
		for i in 4:
			var idx:int=logbook.order[i]
			var to:=offset(i)
			if i==grab and pulling:to+=drag
			places[idx]=places[idx].lerp(to,1.-exp(-dt*(24. if i==grab else 14.)))
	elif phase in [Phase.WATER,Phase.LIGHT]:
		var target:=float(right)-float(left)
		if absf(stick)>.23:target=stick
		if target==.0:target=force
		if automatic:target=sin(age*4.7)
		if phase==Phase.LIGHT:
			target=.0
			light=smoothstep(.05,1.53,age)
			if age>=1.94:
				change(Phase.PHOTO)
				return
		force=lerpf(force,.0,1.-exp(-dt*3.6))
		var old:=wash
		wash=lerpf(wash,target,1.-exp(-dt*5.36))
		var speed:=absf(wash-old)
		if phase==Phase.WATER:
			depth=minf(1.,depth+minf(speed,3.*dt)*.099)
			if (wash>.28 and not from_right or wash<-.28 and from_right) and delay<=.0 and age>1.17:
				from_right=wash>.0
				wash_sound(1.95 if from_right else 4.77,.82)
				delay=.479
			if depth>=1.:change(Phase.LIGHT)
		dish.position=centre()+Vector2(wash*18.,0.)
		dish.rotation=wash*.039
		surface.set_shader_parameter("red",1.-light)
		dish.scale=Vector2.ONE*(1.-.016*absf(wash)+.072*light)
		water.set_shader_parameter("time",clock)
		water.set_shader_parameter("progress",depth)
		water.set_shader_parameter("tilt",wash)
		water.set_shader_parameter("lamp",light)
	else:flip=move_toward(flip,1. if reverse else .0,dt*2.62)
	queue_redraw()

func hint(k:int,key:String,caption:String,at:Vector2,colour:=S.LIGHT)->float:
	var x:=S.hint(self,key,caption,at,colour,22)
	hints[k]=Rect2(at-Vector2(18,33),Vector2(x-at.x+36.,66.))
	return x+66.

func draw_dish()->void:
	var tray:=Rect2(-563,-389,1126,778)
	dish.draw_rect(Rect2(tray.position+Vector2(12.,17.),tray.size),Color("0c080988"))
	for part in [[.0,"351c1b"],[-5.,"d0855d"],[-11.,"9f4336"],[-21.,"512421"],[-28.,"1d1415"],[-29.,"321516"]]:
		dish.draw_rect(tray.grow(part[0]),Color(part[1]))
	for k in 6:
		var p:=Vector2(-522.+k*5.,-263.)
		dish.draw_line(p,p+Vector2(0,522.),Color("ae665268"),1.8,true)
	dish.draw_rect(Rect2(-511,-346,1022,692),Color("c4865a"))
	for x in [-531.,531.]:
		for y in [-353.,353.]:dish.draw_circle(Vector2(x,y),6.,Color("683328"),true,-1,true)

func props(o:Vector2,wet:bool)->void:
	# The pile of proofs is kept clear of the pencil and film can.
	draw_set_transform(o+Vector2(-914.,34.),-.38)
	for part in [[15.,22.,191.,"080807aa"],[0.,8.,191.,"171a19"],[0.,6.,189.,"665143"],[0.,0.,190.,"aa8963"],[0.,0.,186.,"665044"],[0.,0.,181.,"8c7557"],[0.,0.,172.,"403a31"],[0.,0.,168.,"526358"],[0.,0.,147.,"34483f"],[0.,0.,144.,"435548"]]:
		draw_circle(Vector2(part[0],part[1]),part[2],Color(part[3]),true,-1,true)
	for k in 6:
		var radius:=161.+k*3.
		draw_arc(Vector2.ZERO,radius,-.78,.57,43,Color("d9b7866a"),1.8,true)
	draw_rect(Rect2(-73,-42,217,87),Color("dbc298"))
	S.label(self,"АВГУСТ",Vector2(-49,6),27,S.PRINT,715,false,4)
	S.label(self,"8 мм    1996",Vector2(-49,28),16,S.INK,580,false,2)
	for k in 6:
		var l:=-596.+142.*k
		draw_rect(Rect2(-129,l,133.,141.),Color("20170ef5"))
		draw_rect(Rect2(-107.,l+3.,89.,131.),Color("895630a8"))
		for j in 6:
			for sign_ in [-1,1]:draw_rect(Rect2(-70.+57.*sign_,l+j*24.,12.,16.),Color("ce9d72a1"))
	draw_set_transform(o+Vector2(817.,87.),.235)
	if wet:
		# Rounded steel tongs and a line of droplets.
		for dir in [-1,1]:
			var line:=PackedVector2Array([Vector2(0,185),Vector2(dir*13,132),Vector2(dir*27,-111),Vector2(dir*19,-142)])
			draw_polyline(line,Color("210f0b"),23.,true)
			draw_polyline(line,Color("c97b58"),15.,true)
			draw_polyline(line,Color("713128"),9.,true)
			draw_rect(Rect2(dir*19.-12.,-184.,24.,54.),Color("b84229"))
		for i in 12:
			var v:=Vector2(-38.-69.*absf(sin(i*3.13)),sin(i*13.4)*51.-219.)
			draw_circle(v,i*.53+.4,Color("1c0c0cef"),true,-1,true)
			draw_circle(v+Vector2(0,i*.33),i*.133,Color("d4734bb2"),true,-1,true)
	else:
		var tip:=PackedVector2Array([Vector2(-13,-183),Vector2(13,-183),Vector2(1,-236)])
		draw_rect(Rect2(-6,-181,33,410),Color("0d080a91"))
		draw_colored_polygon(tip,Color("cd9b72"))
		draw_line(Vector2(1,-236),Vector2(1,-225),Color("0f1b18"),3.7,true)
		draw_rect(Rect2(-13,-184,26,408),Color("6d2923"))
		draw_rect(Rect2(-9,-184,12,408),Color("ba4b30"))
		draw_line(Vector2(-12,-183),Vector2(-12,210),Color("eb9352"),2.4)
		draw_rect(Rect2(-13,174,26,31),Color("98764f"))
		for i in 4:draw_line(Vector2(-14,178+i*7),Vector2(14,178+i*7),Color("caa67f"),2.)
	draw_set_transform(Vector2.ZERO)
	if wet:draw_rect(Rect2(Vector2.ZERO,size),Color("3e03043a"))
	Ink.shade(self,o-Vector2(0,5),Vector2(774.,555.),.31)

func _draw()->void:
	if not d:return
	var o:=centre()
	var pad:=(size.y-1080.)*.5
	var bottom:=pad+1004.
	var tender:=phase in [Phase.WATER,Phase.LIGHT]
	props(o,tender)
	var gold:=Color("ffb278") if tender else S.BRASS
	var x:=o.x-848.
	hints.clear()
	S.label(self,"АВГУСТ   /   ПОСЛЕ ПОКАЗА",Vector2(x,pad+65.),18,gold,710,false,4)
	S.label(self,"Восьмой в кадре",Vector2(x-3,pad+122.),43,S.LIGHT,570,true)
	hint(KEY_ESCAPE,"Esc","К прогулке" if "outside" in d and d.outside else "К плёнкам",Vector2(o.x+637.,pad+84.))
	if phase in [Phase.STACK,Phase.FIT]:
		var note:="На оборотах четырёх снимков что-то нарисовано."
		if turned:note="Поменяйте карточки местами, чтобы линии совпали."
		if phase==Phase.FIT:note="Между карточками нашёлся крошечный негатив."
		S.label(self,note,Vector2(o.x+174.,pad+106.),24,S.LIGHT,530,false,0,.5)
		for pass_ in 2:
			for i in 4:
				if (grab==i and pulling)!=(pass_==1):continue
				var idx:int=logbook.order[i]
				var outline:=Color.TRANSPARENT
				var focus:=selected==i or i==grab
				if phase==Phase.STACK:
					if focus:outline=S.BRASS
					elif i==hover:outline=S.GREEN
				var r:float=.03*[-1.,.61,.37,-.43][idx]*(1.-turn)
				prints.card(self,idx,o+places[idx],smoothstep(.0,1.,turn),1.04 if grab==i and pulling else 1.,r,outline,focus)
		if phase==Phase.STACK:
			var x1:=hint(KEY_SPACE,"Пробел","Лицевая сторона" if turned else "Перевернуть",Vector2(o.x-515.,bottom),gold)
			x1=hint(KEY_RIGHT,"← → ↑ ↓","Выбрать",Vector2(x1,bottom))
			hint(KEY_ENTER,"Enter","Поменять местами" if selected>=0 else "Взять карточку",Vector2(x1,bottom))
			if turned and (moves>6 or clock>36.):
				var note_:="Начните с лиц.\nЧеловечки\nнаверху." if logbook.order[0]!=0 or logbook.order[1]!=1 else "Совместите\nкрасный тросик\nвнизу."
				S.paragraph(self,note_,Vector2(o.x+611.,o.y-32.),231.,24,36.,gold,520,true)
		else:
			hint(KEY_ENTER,"Enter","Проявить негатив",Vector2(o.x-160.,bottom),gold)
	elif tender:
		S.label(self,"Плавно качайте ванночку влево и вправо" if phase==Phase.WATER else "Теперь можно зажечь свет",Vector2(o.x+110.,pad+106.),24,S.LIGHT,530,false,0,.5)
		if phase==Phase.WATER:
			hint(KEY_LEFT,"←  →","Наклонять",Vector2(o.x-409.,bottom))
			hint(KEY_SPACE,"Пробел","Удерживать для проявки",Vector2(o.x-123.,bottom),gold)
			for k in 8:
				var y:=o.y+149.-43.*k
				S.diamond(self,Vector2(o.x+695.,y),7.,gold if depth>=float(k+1)/8. else Color(S.LIGHT,.17))
	else:portrait(o,bottom)

func portrait(o:Vector2,y:float)->void:
	var scale_:=absf(cos(PI*flip))
	draw_set_transform(o,-.017+.034*flip,Vector2(.035+.965*scale_,1.))
	var frame:=Rect2(-572.,-387.,1144.,782.)
	draw_rect(Rect2(frame.position+Vector2(13,16),frame.size),Color("06151299"))
	draw_rect(frame,S.PAPER)
	if flip<.5:
		Art.frame(self,photo,Rect2(-550.,-366.,1100.,699.),Color("fff1de"))
		S.label(self,"Киномеханик Сафин. Общий снимок со стороны зала.",Vector2(-537.,375.),26,S.INK,520,true)
		S.label(self,"3   VI   96",Vector2(532.,371.),22,S.PRINT,725,false,3,1.)
	else:
		for line in 12:
			var yy:=-237.+line*49.
			S.rule(self,Vector2(-514,yy),Vector2(514,yy),Color(S.INK,.16),1.1)
		S.label(self,"Нине, в Казань",Vector2(-485,-304),40,S.PRINT,560,true)
		var lines:=[
			"Я всё думала, почему дядя Саша смотрит на меня.",
			"Тросик-то у меня из рукава торчал. Он сразу понял.",
			"",
			"Сказал всем «Улыбнитесь!» и сам улыбнулся.",
			"Я нажала.",
			"",
			"Ты говорила, что от папы остались одни снимки",
			"незнакомых людей. Что его самого у тебя нет.",
			"",
			"Теперь есть."]
		for i in lines.size():S.label(self,lines[i],Vector2(-485,-245.+49.*i),32,S.INK,465,true)
		S.label(self,"Ася    •    август 2026",Vector2(493.,323.),31,S.PRINT,545,true,0,1.)
	draw_set_transform(Vector2.ZERO)
	var x:=hint(KEY_SPACE,"Пробел","Перевернуть",Vector2(o.x-297.,y),S.BRASS)
	hint(KEY_ENTER,"Enter","К прогулке" if "outside" in d and d.outside else "К плёнкам",Vector2(x,y))
