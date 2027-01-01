extends Control
## Quick wheel. Tapping the original shortcuts always works, including F2.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Icon=preload("res://game/ui/glyph.gd")
const ITEMS:=[
	["stories","film","I","Киноплёнки","Письма, снимки и собранный фильм"],
	["bike","bike","B","Велосипед","Ехать по улицам и тропинкам"],
	["car","car","C","Машина","Сесть за руль машины рядом"],
	["garage","garage","K","Автопарк","Выбрать машину и цвет кузова"],
	["rest","rest","G","Отдых","Расстелить плед и смотреть в небо"],
	["fish","fish","F","Рыбалка","Забросить удочку у воды"],
	["reader","book","R","Книги","Выбрать книгу для чтения"],
	["notes","bookmark","J","Дневник","Советы, зарисовки и фотографии"]]
const ESCAPE:={"bike":"Сойти с велосипеда","rest":"Встать с травы","car":"Выйти из машины","bus":"Выйти на остановке","fish":"Смотать леску"}
const BELOW:=[["map","M","Карта"],["album","O","Открытки"],["menu","P","Мир и настройки"],["back","Q","Убрать"]]
const COUNT:=8
const ANGLE:=TAU/COUNT
var host
var icons:=[]
var center:=Vector2.ZERO
var select:=0
var last:=0
var hover:=""
var over:={}
var fade:=.0
var elapsed:=.0
var state:=""
var stick:=Vector2.ZERO
var arcs:=[]
var labels:=[]
var wheel:Control

func setup(context)->void:
	host=context
	state=host.outing.mode
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var cast:=ColorRect.new()
	cast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cast.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/dusk.gdshader")
	mat.set_shader_parameter("strength",.61)
	mat.set_shader_parameter("sidelight",.0)
	cast.material=mat
	add_child(cast)
	wheel=Control.new()
	wheel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(wheel)
	wheel.draw.connect(surface)
	for i in COUNT:
		var hand:=Vector2.UP.rotated(i*ANGLE)
		var entry:Array=ITEMS[i]
		var icon=Icon.create(wheel,entry[1],hand*280.-Vector2(0,20.),52.,S.LIGHT)
		icon.pivot_offset=Vector2.ONE*26.
		icons.append(icon)
		arcs.append(wedge(i,192.,357.))
		if entry[0]==state or (entry[0]=="car" and state=="bus"):select=i
	last=select
	layout()
	resized.connect(layout)

func layout()->void:
	center=size*.5-Vector2(0,16)
	wheel.position=center.round()
	wheel.queue_redraw()

func wedge(index:int,rin:float,rout:float)->PackedVector2Array:
	var polygon:=PackedVector2Array()
	var shift:=.012
	for i in 55:
		var t:float=float(i)/54.
		var v:=Vector2.UP.rotated((index-.5)*ANGLE+shift+t*(ANGLE-2.*shift))
		polygon.append(v*rout)
	for i in range(54,-1,-1):
		var t:float=float(i)/54.
		var v:=Vector2.UP.rotated((index-.5)*ANGLE+shift+t*(ANGLE-2.*shift))
		polygon.append(v*rin)
	return polygon

func point(v:Vector2)->int:
	return posmod(roundi(Vector2.UP.angle_to(v)/ANGLE),COUNT)

func shift_to(index:int)->void:
	if index==select:return
	select=posmod(index,COUNT)
	last=select
	fade=.0
	if host.get("cinema"):host.cinema.pat()

func enter()->void:
	var cmd:String=ITEMS[select][0]
	host.command(cmd)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or not host:return
	if e is InputEventMouse:
		var p:Vector2=e.position-center
		hover=""
		for k:String in over:
			if over[k].has_point(p):hover=k
		if e is InputEventMouseMotion:
			if p.length()>=105. and p.length()<437.:shift_to(point(p))
		elif e is InputEventMouseButton and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_RIGHT:host.command("back")
				MOUSE_BUTTON_WHEEL_UP:shift_to(select-1)
				MOUSE_BUTTON_WHEEL_DOWN:shift_to(select+1)
				MOUSE_BUTTON_LEFT:
					if hover!="":host.command(hover)
					elif p.length()<135.:enter()
					elif p.length()<437.:
						shift_to(point(p))
						enter()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_LEFT_X:stick.x=e.axis_value
		if e.axis==JOY_AXIS_LEFT_Y:stick.y=e.axis_value
		if stick.length()>.48:shift_to(point(stick))
		get_viewport().set_input_as_handled()
		return
	match S.code(e):
		KEY_LEFT,KEY_UP,KEY_W,KEY_A:shift_to(select-1)
		KEY_RIGHT,KEY_DOWN,KEY_S,KEY_D,KEY_TAB:shift_to(select+1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:enter()
		KEY_ESCAPE:host.command("back")
		_:return
	get_viewport().set_input_as_handled()

func _process(dt:float)->void:
	if not is_visible_in_tree() or not wheel:return
	fade=move_toward(fade,1.,dt*6.8)
	elapsed+=dt
	wheel.scale=Vector2.ONE*lerpf(.939,1.,smoothstep(.0,.24,elapsed))
	wheel.queue_redraw()

func surface()->void:
	if not host:return
	var o:=Vector2.ZERO
	var ink:=S.INK
	var gold:=S.BRASS
	var ivory:=S.LIGHT
	Ink.shade(wheel,o,Vector2(636.,618.),.66)
	S.glow(wheel,o,Vector2.ONE*560.,Color(Color("aeb1b4"),.13))
	S.tin(wheel,Rect2(-182.,-182.,364.,364.),Color("363738",.95),Color("161617",.96),182.)
	wheel.draw_arc(o,178.,.0,TAU,160,Color(gold,.49),1.6,true)
	for i in COUNT:
		var axis:=Vector2.UP.rotated(ANGLE*i)
		var hot:=i==select
		var hue:=ink if hot else ivory
		var radius:=357.
		var label:String=ITEMS[i][3]
		if i==2 and state=="bus":label="Автобус"
		var pos:=axis*280.
		var active:bool=ITEMS[i][0]==state or (i==2 and state=="bus")
		var back:=Color("262727e8") if not active else Color("494b4cf5")
		var inner:=Color(back.darkened(.32),back.a)
		var outer:=Color(back.lightened(.1),back.a)
		if hot:
			S.glow(wheel,pos,Vector2.ONE*(215.+14.*fade),Color(Color("b2b4b8"),.5))
			inner=Color("9d9fa2")
			outer=Color("d7dade")
		var tones:=PackedColorArray()
		for q in arcs[i]:tones.append(inner if q.length()<275. else outer)
		wheel.draw_polygon(arcs[i],tones)
		wheel.draw_arc(o,radius,ANGLE*(i-.5)-PI*.5+.013,ANGLE*(i+.5)-PI*.5-.013,44,Color(gold,1. if hot else .31),3.7 if hot else 1.65,true)
		if hot:S.diamond(wheel,axis*(radius+17.+4.*fade),7.2,gold)
		icons[i].scale=Vector2.ONE*(1.+.1*fade if hot else 1.)
		icons[i].set_glyph(ITEMS[i][1],hue if hot or not active else S.GREEN)
		S.label(wheel,label,pos+Vector2(0,41.),22,hue,650,false,0,.5)
		var key:=axis*407.
		S.keycap(wheel,ITEMS[i][2],key-Vector2(17,0),gold if hot else ivory,20,Color(S.NIGHT,.41))
	var action:String=ITEMS[select][0]
	var words:String=ITEMS[select][4]
	if action==state:words=ESCAPE[state]
	if action=="car":
		if state=="bus":words=ESCAPE.bus
		elif state.is_empty() and not host.outing.near_car:words="Вызвать машину поблизости"
	var main_name:String="Автобус" if action=="car" and state=="bus" else ITEMS[select][3]
	var font_size:=40 if S.width(main_name,40,600,true)<319. else 35
	S.label(wheel,main_name,Vector2(0,-37),font_size,gold,600,true,0,.5)
	S.paragraph(wheel,words,Vector2(0,11),305.,22,29.,ivory,500,false,.5)
	S.keycap(wheel,"Enter",Vector2(-35,108),gold,18)
	var edge:=Vector2(-408.,487.)
	over.clear()
	for item:Array in BELOW:
		var x:=edge.x
		edge.x=S.hint(wheel,item[1],item[2],edge,gold if item[0]==hover else ivory,22)
		over[item[0]]=Rect2(x-8,edge.y-29.,edge.x-x+16.,58.)
		edge.x+=63.
