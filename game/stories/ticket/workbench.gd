extends Control
const S=preload("res://game/ui/summer.gd")
const UI=preload("res://game/ui/skin.gd")
const METAL:=Color("d4a967")
const BRONZE:=Color("58402c")
const SEAL:=Color("a43828")
const INK:=Color("353d3c")
const TAGS:=[
	["ВЫДАЧА","18:47","Чемодан  047","Багаж получен","Н. Сафина"],
	["ПРИЁМ","17:42","Ячейка  047","Сдан один чемодан","До 22 часов"],
	["ВОЗВРАТ","18:06","Поезд в 18:40","Вагон  5   •   18","Деньги выданы"]]
const TITLES:=["Подберите код к замку","Проявите след от копирки","Поставьте печати по времени"]
const ACTIONS:=[
	[["← →","Барабан"],["↑ ↓","Повернуть"],["Колесо","Крутить"],["E","Открыть"],["Esc","Убрать"]],
	[["Мышь","Вести карандаш"],["ЛКМ","Штриховать"],["Пробел","Держать и вести стрелками"],["Esc","Убрать"]],
	[["← →","Выбрать"],["ЛКМ","Печать"],["E","Печать"],["ПКМ","Снять последнюю"],["Esc","Убрать"]]]
var unit
var assembly:=Control.new()
var lid:ShaderMaterial
var brass:ColorRect
var slips:Array[Control]=[]
var tag:Control
var glass:Control
var overlay:Control

static func piece(base:Control,rect:Rect2,kind:int,col:=S.PAPER)->ColorRect:
	var paper:=ColorRect.new()
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.position=rect.position
	paper.size=rect.size
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/stories/ticket/surface.gdshader")
	m.set_shader_parameter("extent",rect.size)
	m.set_shader_parameter("kind",float(kind))
	m.set_shader_parameter("ink",col)
	paper.material=m
	paper.pivot_offset=paper.size*.5
	base.add_child(paper)
	return paper

static func layer(base:Control,at:Vector2,call:Callable)->Control:
	var c:=Control.new()
	c.position=at
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	base.add_child(c)
	if call.is_valid():c.draw.connect(call.bind(c))
	return c

func prepare(state)->void:
	unit=state
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim:=ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://game/sh/dusk.gdshader")
	shade.set_shader_parameter("sidelight",.0)
	shade.set_shader_parameter("strength",.69)
	dim.material=shade
	add_child(dim)
	add_child(assembly)
	assembly.mouse_filter=Control.MOUSE_FILTER_IGNORE
	match unit.station:
		0:
			UI.panel(assembly,Vector2(-645,-252),Vector2(1290,536),UI.fill(Color("180d0ee9"),55,Color.TRANSPARENT,0,38))
			lid=piece(assembly,Rect2(-654,-278,1308,546),0).material
			layer(assembly,Vector2.ZERO,belts)
			brass=piece(assembly,Rect2(-297,-193,594,383),2)
			glass=layer(assembly,Vector2.ZERO,dials)
			tag=layer(assembly,Vector2(450,-76),Callable())
			tag.rotation=-.16
			piece(tag,Rect2(-106,-87,212,312),1,Color("eee3c5"))
			layer(tag,Vector2.ZERO,tag_label)
			layer(tag,Vector2.ZERO,rope)
		1:
			var bg:=piece(assembly,Rect2(-474,-227,994,536),1,Color("927866"))
			bg.rotation=.05
			var form:=piece(assembly,Rect2(-513,-255,1026,520),1,Color("ebdfbf"))
			form.rotation=-.016
			layer(form,Vector2(513,255),receipt)
			form.add_child(unit.lead)
			unit.lead.position=Vector2(103,154)
			glass=layer(form,Vector2(103,154),pencil)
		2:
			for i in 3:
				var p:=layer(assembly,Vector2(462*(i-1),0),Callable())
				var slip:=piece(p,Rect2(-200,-236,400,472),1,[Color("f2ddaf"),Color("cddaca"),Color("f2c9b0")][i])
				slips.append(slip)
				layer(slip,Vector2(200,236),stub.bind(i))
				slip.rotation=[-.07,.023,-.05][i]
	overlay=layer(self,Vector2.ZERO,captions)
	advance()

func advance()->void:
	if not unit:return
	var appear:float=1.-smoothstep(.0,.48,unit.time)
	var y:float=appear*157.
	var tilt:float=sin(unit.time*1.35)*.005
	var mistake:float=smoothstep(2.18,2.6,unit.trouble)*sin(unit.time*55.)
	assembly.position=size*.5+Vector2(mistake*6.,36.+y+sin(unit.time*1.17)*2.1)
	assembly.rotation=-.017*appear+tilt
	assembly.modulate.a=1.-appear
	if lid:
		var t:=smoothstep(.29,.98,unit.elapsed)
		lid.set_shader_parameter("opening",t)
		brass.position.y=-193.-t*33.
		tag.rotation=-.163+.036*sin(unit.time*1.76)-.28*t
		tag.position.y=-76.-t*41.
	if glass:glass.queue_redraw()
	for i in slips.size():
		var card:=slips[i]
		var selected:bool=unit.cursor==i and not unit.complete
		card.position.y=-236.+ (21. if unit.selected.has(i) else -36. if selected else 6.)
		card.get_child(0).queue_redraw()
	overlay.queue_redraw()

func belts(c:Control)->void:
	for side in [-1,1]:
		var x:float=side*437.
		c.draw_rect(Rect2(x-55,-271,110,536),Color("241813b5"))
		c.draw_rect(Rect2(x-50,-277,100,542),Color("603626"))
		for j in [-1,1]:
			c.draw_dashed_line(Vector2(x+42*j,-271),Vector2(x+42*j,261),Color("b08055"),2.,7.,true,true)
		var trim:=Rect2(x-70,-156,140,132)
		c.draw_rect(trim,BRONZE,false,13.,true)
		c.draw_rect(trim,METAL,false,10.,true)
		S.rule(c,Vector2(x,-159),Vector2(x,-70),BRONZE,11.)
		S.rule(c,Vector2(x,-157),Vector2(x,-70),METAL,7.)
		for i in 5:
			var p:=Vector2(x,21+i*42)
			c.draw_circle(p,7.,METAL,true,-1,true)
			c.draw_circle(p,4.7,Color("241612"),true,-1,true)
	S.label(c,"Н. С.",Vector2(-587,197),29,Color("eddeb9ab"),550,true,3)

func screw(c:Control,p:Vector2,r:float)->void:
	for i in 4:
		c.draw_circle(p+Vector2(0,2-i),r*(1.-i*.13),[Color("48301e"),Color("b5946b"),Color("edd493"),METAL][i],true,-1,true)
	var d:=Vector2.from_angle(p.x+p.y)*r*.7
	S.rule(c,p-d,p+d,BRONZE,2.8)

func dials(c:Control)->void:
	if not unit:return
	c.draw_set_transform(Vector2(0,-33.*smoothstep(.29,.98,unit.elapsed)))
	for x in [-260,260]:
		for y in [-151,153]:screw(c,Vector2(x,y),11.)
	S.label(c,"З  А  М  О  К     •     8  7",Vector2(0,-143),20,Color("442f1c"),800,false,2,.5)
	for i in 3:
		var x:float=156.*(i-1)
		var current:bool=i==unit.cursor and not unit.complete
		var tone:=S.BRASS if current else METAL
		var window:=Rect2(x-64,-119,128,228)
		c.draw_rect(window.grow(5.),Color("392419"))
		if current:c.draw_rect(window.grow(6.),S.LIGHT,false,3.8,true)
		for j in 114:
			var y:=2.*j-114.
			var light:=.45+.32*cos(.016*y)+.21*exp(-absf(y+38.)*.12)
			var col:=Color("666353").lerp(Color("f3e5b7"),clampf(light,.0,1.))*.998
			c.draw_rect(Rect2(x-60,y-5.,120,2.1),Color(col,1.))
			if j%4==0:
				for side in [-1,1]:c.draw_rect(Rect2(x+side*54.-4.,y-5.,8.,1.4),Color(BRONZE,.52))
		var delta:float=unit.display[i]
		for step in range(roundi(delta)-2,roundi(delta)+3):
			var angle:float=(step-delta)*.811
			if absf(angle)>1.28:continue
			var y:=114.*sin(angle)-5.
			var scale_y:=maxf(.32,cos(angle))
			var pt:=roundi(68*scale_y)
			S.label(c,str(posmod(step,10)),Vector2(x,y+pt*.34),pt,Color("211d19"),800,false,0,.5)
		for side in [-1,1]:
			for j in 22:c.draw_rect(Rect2(x-60.,side*(110.-j*2.)-5.,120.,2.2),Color("241607",.89*pow(1.-j/22.,2.)))
			S.rule(c,Vector2(x-64.,side*40.-5.),Vector2(x+64.,side*40.-5.),Color("7151339a"),2.)
		var correct:bool=posmod(unit.numbers[i],10)==unit.CODE[i]
		if unit.attempts>=2 and correct:tone=S.GREEN
		if current or unit.attempts>=2:
			S.diamond(c,Vector2(x,135),11.,BRONZE)
			S.diamond(c,Vector2(x,135),8.,tone)
	for s in [-1,1]:
		var x:float=s*243.
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,-25),Vector2(x-20*s,-5),Vector2(x,15)]),SEAL)
	c.draw_set_transform(Vector2.ZERO)

func tag_label(c:Control)->void:
	var rect:=Rect2(-91,-70,182,278)
	c.draw_rect(rect,Color(SEAL,.72),false,2.6,true)
	c.draw_circle(Vector2(0,-43),14.,BRONZE,true,-1,true)
	c.draw_circle(Vector2(0,-43),8.,Color("3c211a"),true,-1,true)
	S.label(c,"БАГАЖ",Vector2(0,15),20,SEAL,800,false,5,.5)
	S.label(c,"047",Vector2(0,97),74,INK,720,false,0,.5)
	S.rule(c,Vector2(-70,118),Vector2(70,118),SEAL,2.)
	S.label(c,"ПИСЬМЯНКА",Vector2(0,158),18,SEAL,740,false,1,.5)
	S.label(c,"27  VIII",Vector2(0,189),16,INK,530,false,1,.5)

func rope(c:Control)->void:
	var curve:=PackedVector2Array([Vector2(20,-191),Vector2(-7,-119),Vector2(0,-43),Vector2(38,-118),Vector2(48,-193)])
	c.draw_polyline(curve,BRONZE,6.,true)
	c.draw_polyline(curve,Color("c8ac72"),3.3,true)

func receipt(c:Control)->void:
	c.draw_rect(Rect2(-475,-222,950,439),Color(INK,.53),false,1.9,true)
	S.label(c,"КВИТАНЦИЯ",Vector2(-432,-149),39,INK,810,false,5)
	S.label(c,"дубликат",Vector2(428,-151),26,INK,470,true,0,1.)
	S.rule(c,Vector2(-435,-131),Vector2(435,-131),INK,1.5)
	c.draw_dashed_line(Vector2(-407,169),Vector2(404,169),Color(INK,.56),1.8,8.)
	S.label(c,"Место для отметки кассира",Vector2(0,201),20,Color(INK,.8),480,false,1,.5)
	c.draw_rect(Rect2(-410,-101,820,240),Color("756c5b",.45),false,1.8,true)

func pencil(c:Control)->void:
	if not unit or unit.complete:return
	var b:Vector2=unit.brush
	var down:bool=unit.held
	c.draw_arc(b,37.,.0,TAU,40,Color(INK,.53),1.4,true)
	c.draw_set_transform(b+Vector2(0,0 if down else -6.),-.94)
	c.draw_rect(Rect2(15,4,311,29),Color("43190426"))
	c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(42,-15),Vector2(42,15)]),Color("c19461"))
	c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(13,-6),Vector2(13,6)]),INK)
	c.draw_rect(Rect2(41,-15,300,30),Color("be7634"))
	c.draw_rect(Rect2(41,-14,300,7),Color("edb657"))
	c.draw_rect(Rect2(41,7,300,8),Color("754023"))
	S.label(c,"КАРАНДАШ   2М",Vector2(106,5),12,Color("59351e"),740,false,2)
	c.draw_rect(Rect2(315,-15,13,30),BRONZE)
	c.draw_rect(Rect2(331,-15,7,30),Color("522617"))
	c.draw_set_transform(Vector2.ZERO)

func stub(c:Control,i:int)->void:
	if not unit:return
	var target:bool=unit.cursor==i and not unit.complete
	var pair:Array=TAGS[i]
	c.draw_rect(Rect2(-179,-215,358,430),Color(INK,.66),false,2.4,true)
	S.label(c,"СТ.  ПИСЬМЯНКА",Vector2(0,-164),20,INK,610,false,3,.5)
	S.rule(c,Vector2(-150,-141),Vector2(150,-141),INK,1.8)
	S.label(c,pair[0],Vector2(0,-90),31,INK,750,false,5,.5)
	S.label(c,pair[1],Vector2(0,-8),68,INK,600,true,0,.5)
	S.label(c,pair[2],Vector2(0,42),24,INK,560,false,1,.5)
	S.rule(c,Vector2(-150,67),Vector2(150,67),INK,1.8)
	S.label(c,pair[3],Vector2(0,112),23,INK,500,true,0,.5)
	S.label(c,pair[4],Vector2(0,152),23,INK,500,true,0,.5)
	S.label(c,"27  VIII   1996",Vector2(0,198),19,INK,620,false,2,.5)
	if target:
		S.diamond(c,Vector2(0,-273),10.,S.BRASS)
		S.rule(c,Vector2(-144,-273),Vector2(-26,-273),S.BRASS,2.)
		S.rule(c,Vector2(26,-273),Vector2(144,-273),S.BRASS,2.)
	if not unit.selected.has(i):return
	var n:int=unit.selected.find(i)+1
	var t:float=smoothstep(.04,.31,unit.press) if n==unit.selected.size() else .0
	c.draw_set_transform(Vector2(111.,127.),-.21,Vector2.ONE*(1.+.65*t))
	var mark:=Color(SEAL,.83-.55*t)
	c.draw_arc(Vector2.ZERO,74.,.0,TAU-.1,70,mark,6.,true)
	c.draw_arc(Vector2.ZERO,65.,.18,TAU,70,mark,2.,true)
	S.label(c,"%02d"%n,Vector2(0,19),52,mark,810,false,0,.5)
	S.label(c,"АРХИВ",Vector2(0,-26),15,mark,700,false,2,.5)
	S.label(c,"АВГУСТ",Vector2(0,43),14,mark,700,false,2,.5)

func captions(c:Control)->void:
	if not unit:return
	var base:=size*.5
	var i:int=unit.station
	var centre:=Vector2(base.x,base.y-422.)
	var kicker:String=["БАГАЖ","ПЕРРОН","ПЕРЕХОД"][i]
	S.label(c,"ПИСЬМЯНКА     /     "+kicker,centre-Vector2(0,39),19,S.BRASS,725,false,4,.5,.5)
	var brief:String=TITLES[i]
	if unit.complete:brief=["Открылся","Касса вернула деньги","В 18:40 поезд ушёл"][i]
	S.label(c,brief,centre+Vector2(0,28),50,S.LIGHT,570,true,0,.5,.44)
	var msg:String=["Ищите подсказку на чемодане","Держите карандаш и заштрихуйте пустое поле","Выберите самый ранний документ"][i]
	if i==2 and unit.selected.size()>0:msg="Найдите следующую отметку"
	if unit.time>12. or unit.attempts>=2:msg=unit.HINT[i]
	if unit.trouble>0.:msg=unit.note
	if unit.complete:msg=["Из-под подкладки выпала квитанция","На обороте отпечаталось время возврата","Чемодан забрали через семь минут"][i]
	S.label(c,msg,Vector2(base.x,base.y+394.),29,S.LIGHT if unit.trouble<=0. else S.BRASS,610,false,0,.5,.5)
	var row:Array=ACTIONS[i]
	var w:=-41.
	for item:Array in row:w+=maxf(34.,S.width(item[0],19,680)+18.)+12.+S.width(item[1],21)+41.
	var x:=base.x-w*.5
	for item:Array in row:
		x=S.hint(c,item[0],item[1],Vector2(x,base.y+469.),S.LIGHT,21)+41.
