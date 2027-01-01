extends Control
## A small punched log folded under the left hand. No panels over the view.
const UI:=preload("res://game/ui/skin.gd")
const BOOK:=preload("res://tex/Literata.ttf")
const INK:=Color("302f29")
const PRINT:=Color("7c4835")
const RED:=Color("aa361b")
const WARM:=Color("ffe5a7")
var unit

func stamp(at:Vector2,mark:int,colour:Color,radius:=5.3)->void:
	var v:=Vector2(9. if mark else .0,.35 if mark else .0)
	if mark:draw_line(at-v,at+v,colour,2.*radius,true)
	draw_circle(at-v,radius,colour,true,-1.,true)
	if mark:draw_circle(at+v,radius,colour,true,-1.,true)

func log_strip()->void:
	var n:int=unit.desired.size()
	var shift:=smoothstep(.72,1.15,unit.elapsed) if unit.phase==unit.Phase.LISTEN and unit.first_call else 1.
	if shift<=.0:return
	var w:=421.
	var h:=144.
	var sc:=minf(size.y/1080.,size.x/1750.)
	var local:=Vector2(size.x-unit.lamp.size.x*.849,size.y-179.*sc)
	local.x-=w*sc*.94
	local.y+=(1.-shift)*220.*sc+5.*sin(unit.clock*.77)*sc
	draw_set_transform(local,-.047+.012*sin(unit.clock*1.12),Vector2.ONE*sc)
	# Faint folds, broken registration rule, torn edge and feed holes.
	var points:=PackedVector2Array([Vector2(2.,0.),Vector2(w,-2.),Vector2(w,h-3.),Vector2(0.,h)])
	for k in range(1,32):
		points.append(Vector2(2.2*sin(9.*k)+.7*cos(k),h-k*4.5))
	for i in 4:
		draw_rect(Rect2(-5.-i*4.,6.,w+5.+6.*i,h+i*3.),Color("0b13221a"))
	draw_colored_polygon(points,Color("d9c090").lerp(Color("f0daae"),unit.lamp.shutter*.78))
	for i in 52:
		var y:=2.7*i+1.6
		draw_line(Vector2(2.,y),Vector2(w,y-.8),Color(1.,.92,.76,.04+.037*sin(i*52.7)),1.)
	for i in 19:
		for y:float in [11.,h-11.]:
			var p:=Vector2(17.+i*21.,y)
			draw_circle(p+Vector2(.6,1.),3.8,Color("fff5d07f"),true,-1.,true)
			draw_circle(p,3.8,Color("3b3330"),true,-1.,true)
			draw_circle(p,3.1,Color("29282d"),true,-1.,true)
	for y in [23,72,121]:draw_line(Vector2(2.,y),Vector2(w,y-.9),Color("9850326a"),1.1,true)
	draw_line(Vector2(128.,21.),Vector2(127.,122.),Color("ae6346a0"),1.,true)
	draw_string(UI.font(670),Vector2(22.,54.),"Принято",0,-1.,21,PRINT)
	draw_string(UI.font(670),Vector2(26.,103.),"Ответ",0,-1.,21,PRINT)
	for i in n:
		var x:=160.+(i+(5-n)*.5)*43.
		var top:=Vector2(x,47.+.57*cos(i*24.))
		var low:=Vector2(x,94.+.63*sin(i*5.61))
		if i<unit.received:stamp(top,unit.CODE[unit.station][i],INK)
		elif i==unit.receive_mark:
			draw_circle(top,4.7,PRINT,true,-1.,true)
		if i<unit.accepted:
			var impact:float=unit.feedback if i==unit.accepted-1 else .0
			stamp(low,unit.desired[i],INK,5.25+impact*6.)
		elif i==unit.accepted and unit.phase==unit.Phase.SEND:
			if unit.button:stamp(low,int(unit.press_time>=unit.LONG),Color("8a5223"))
			elif unit.miss_time>.0:
				stamp(low,unit.missed,RED)
				draw_line(low+Vector2(-13.,10.),low+Vector2(13.,-11.),RED,2.1,true)
			elif unit.errors>=2:
				stamp(low,unit.desired[i],Color("482d2657"))
			var col:=Color(PRINT,.61+.36*sin(unit.clock*5.))
			draw_line(low+Vector2(-12.,15.),low+Vector2(12.,15.),col,2.6,true)
		else:
			draw_line(low+Vector2(-9.,15.),low+Vector2(9.,15.),Color("5935235e"),1.1,true)
	draw_set_transform(Vector2.ZERO)

func sight(s:float)->void:
	var p:=size*.5
	var diff:Vector2=unit.goal-unit.look
	var close:=1.-smoothstep(.02,.085,diff.length())
	var colour:=Color("fff0cbcf").lerp(Color("ffc14f"),close)
	var r:=s*(23.-6.*close)
	for j in 4:
		var a:=.82+j*TAU*.25
		draw_arc(p,r,a-.52,a+.52,17,Color("06202d88"),4.6*s,true)
		draw_arc(p,r,a-.52,a+.52,17,colour,1.55*s,true)
	if unit.phase!=unit.Phase.FIND:return
	if unit.elapsed>4.5 or unit.hint_time>.0:
		var u:=-diff.normalized()
		var v:=u.orthogonal()
		var tip:=p+u*s*(43.+3.*sin(unit.clock*3.1))
		for sign_:float in [-1.,1.]:
			draw_line(tip,tip+(v*sign_*.67-u)*13.*s,WARM,s*2.7,true)

func words(font:Font,txt:String,n:int,p:Vector2,c:Color,width:float)->void:
	var length:=font.get_string_size(txt,0,-1.,n).x
	if length>width:n=int(n*width/length)
	draw_string(font,p+Vector2(1.,2.),txt,0,-1.,n,Color("14151ac9"))
	draw_string(font,p,txt,0,-1.,n,c)

func _draw()->void:
	if unit==null or unit.phase==unit.Phase.ASCEND:return
	var sc:=minf(size.y/1080.,size.x/1650.)
	if unit.phase in [unit.Phase.FIND,unit.Phase.CALL]:sight(sc)
	if unit.phase in [unit.Phase.LISTEN,unit.Phase.SEND,unit.Phase.REPLY]:log_strip()
	var main:=""
	var controls:=""
	match unit.phase:
		unit.Phase.FIND:
			main="Поймайте огонёк в кольцо"
			controls="Мышь или стрелки"
		unit.Phase.CALL:
			main="Дайте один короткий сигнал"
			controls="ЛКМ или пробел"
		unit.Phase.LISTEN:
			if unit.elapsed>1. or not unit.first_call:main="Смотрите на огонёк…"
		unit.Phase.SEND:
			main=["Повторите сигнал","Передайте в обратном порядке","Точки на тире, тире на точки"][unit.station]
			controls="Щелчок — точка, удержание — тире    ПКМ  повтор"
			if unit.errors>=2:
				controls="←  точка      →  тире      ПКМ  повтор"
			if unit.miss_time>.0:
				main="Нужна точка. Нажмите и отпустите" if unit.missed==1 else "Нужно тире. Удерживайте чуть дольше"
		unit.Phase.REPLY:
			if unit.elapsed>1.2 and unit.station!=2:main="Сигнал принят"
	if unit.phase==unit.Phase.GATHER:return
	var p:=Vector2(68.*sc,size.y-112.*sc)
	var width:=minf(size.x*.43-96.*sc,size.x-unit.lamp.size.x*.849-510.*sc)
	if main:words(BOOK,main,roundi(33*sc),p,Color("fff3db"),width)
	if controls:
		controls+="     Esc  выйти"
	else:controls="Esc  выйти"
	words(UI.font(535),controls,roundi(21*sc),p+Vector2(.0,49.*sc),WARM,width)
