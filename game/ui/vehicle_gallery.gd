extends Control
## Keyboard, gamepad and mouse share the same selection and colour.
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Specs=preload("res://game/leisure/vehicle_specs.gd")
const Dynamics=preload("res://game/leisure/car_dynamics.gd")
const Preview=preload("res://game/ui/car_preview.gd")
const PAINT:=["f2efe4","99a8af","2b353d","782e36","c6592c","efb533","477a6d","264f82"]
const NAMES:=["Фарфор","Серебро","Графит","Вишня","Медь","Янтарь","Хвоя","Морской синий"]
var host
var canvas:=Control.new()
var studio:=Preview.new()
var selected:=0
var shade:=0
var labels:Array[Label]=[]
var keys:Array[Button]=[]
var chips:Array[Button]=[]
var marks:Array[Control]=[]
var name_label:Label
var shade_label:Label
var model_class:Label
var length_label:Label
var base_label:Label
var sprint_label:Label
var pigment:=Color.WHITE

func setup(context)->void:
	host=context
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.line(self,Vector2.ZERO,Vector2(1920,1080),UI.NIGHT).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size=Vector2(1808,982)
	center()
	resized.connect(center)
	UI.text(canvas,"Автопарк",8.,.0,56,UI.INK,720)
	Kit.button(canvas,"",1738,7,60,55,close,"close","ghost","Выйти  ·  Esc")
	Kit.keycap(canvas,"A",454.,19.,UI.GOLD)
	Kit.keycap(canvas,"D",495.,19.,UI.GOLD)
	UI.text(canvas,"Сменить машину",543.,22.,19,UI.SECONDARY)
	Kit.keycap(canvas,"ЛКМ",779.,19.,UI.GOLD,62.)
	UI.text(canvas,"Вращать мышью",856.,22.,19,UI.SECONDARY)
	UI.line(canvas,Vector2(0,90),Vector2(1808,1),UI.EDGE)
	for j in Specs.Vehicles.BODY.size():
		var id:int=Specs.Vehicles.BODY[j]
		var y:=119.+96.*j
		var b:=Kit.button(canvas,"",.0,y,409.,84.,choose.bind(j))
		b.focus_mode=Control.FOCUS_NONE
		var tag:=UI.text(b,"%02d"%(j+1),22.,26.,20,UI.MUTED,630)
		labels.append(tag)
		keys.append(b)
		var data:Array=Specs.CARS[id]
		UI.text(b,data[0],77.,10.,25,UI.INK,650)
		UI.text(b,data[1],78.,44.,18,UI.SECONDARY,500)
		var mark:Control=Kit.Icon.create(b,"check",Vector2(365.,42.),27.,UI.SEA)
		marks.append(mark)
	canvas.add_child(studio)
	studio.position=Vector2(453.,119.)
	studio.size=Vector2(1355.,685.)
	name_label=UI.text(canvas,"",476.,137.,42,UI.INK,710)
	model_class=UI.text(canvas,"",479.,191.,21,UI.SEA,570)
	for item:Label in [name_label,model_class]:
		item.add_theme_color_override("font_shadow_color",Color("121313ed"))
		item.add_theme_constant_override("shadow_outline_size",9)
		item.add_theme_constant_override("shadow_offset_y",2)
	var rail:=UI.panel(canvas,Vector2(453,713),Vector2(1355,91),UI.fill(Color("1d1e1eee"),0))
	length_label=value(rail,24.,"Длина")
	base_label=value(rail,309.,"Колёсная база")
	sprint_label=value(rail,661.,"Разгон до 50 км/ч")
	Kit.button(rail,"",1192.,18.,60.,54.,step.bind(-1),"prev","ghost","Предыдущая")
	Kit.button(rail,"",1265.,18.,60.,54.,step.bind(1),"next","ghost","Следующая")
	Kit.keycap(canvas,"W",454.,838.,UI.GOLD)
	Kit.keycap(canvas,"S",495.,838.,UI.GOLD)
	shade_label=UI.text(canvas,"",545.,837.,21,UI.INK,580)
	for i in PAINT.size()+1:
		var b:=Kit.button(canvas,"",453.+i*73.,889.,62.,62.,colour.bind(i))
		b.focus_mode=Control.FOCUS_NONE
		chips.append(b)
	Kit.button(canvas,"Выехать",1358.,846.,450.,78.,depart,"arrow","gold","Enter",26)
	UI.text(canvas,"Enter   ·   На свободный участок дороги",1371.,938.,19,UI.SECONDARY)
	choose(Specs.Vehicles.BODY.find(host.outing.drive.garage.last_choice))

func value(parent:Control,x:float,title:String)->Label:
	UI.text(parent,title,x,10.,18,UI.SECONDARY)
	return UI.text(parent,"",x,34.,29,UI.INK,660)

func center()->void:
	canvas.position=((size-canvas.size)*.5).round()

func close()->void:
	host.command("go")

func step(amount:int)->void:
	choose(posmod(selected+amount,keys.size()))

func choose(index:int)->void:
	if index<0 or index>=keys.size():return
	selected=index
	var id:int=Specs.Vehicles.BODY[index]
	var data:Array=Specs.CARS[id]
	name_label.text=data[0]
	model_class.text=data[1]
	var model:=Specs.Vehicles.measure(id)
	length_label.text=("%.2f м"%(model.x*2.)).replace(".",",")
	base_label.text=("%.2f м"%(model.z*2.)).replace(".",",")
	var test:=Dynamics.new()
	test.spec.set_group(id)
	for i in 800:
		test.power(1./120.,Vector2.UP,false,1.)
		if test.speed*3.6>=50.:
			sprint_label.text=("%.1f с"%((i+1)/120.)).replace(".",",")
			break
	for j in keys.size():
		var on:=index==j
		marks[j].visible=on
		labels[j].add_theme_color_override("font_color",UI.SEA if on else UI.MUTED)
		var style:=UI.fill(UI.SELECTED if on else UI.BASE,14,UI.SEA if on else UI.EDGE,2 if on else 1)
		keys[j].add_theme_stylebox_override("normal",style)
		keys[j].add_theme_stylebox_override("hover",style if on else UI.fill(UI.TILE,14,UI.MUTED))
	colour(host.outing.drive.garage.palette.get(id,0))

func colour(index:int)->void:
	shade=posmod(index,chips.size())
	var id:int=Specs.Vehicles.BODY[selected]
	var original:=Specs.paint(id)
	pigment=original if not shade else Color(Color(PAINT[shade-1]).srgb_to_linear(),original.a)
	shade_label.text="Заводской цвет" if not shade else NAMES[shade-1]
	host.outing.drive.garage.palette[id]=shade
	for i in chips.size():
		var col:=Color(original.linear_to_srgb(),1.) if not i else Color(PAINT[i-1])
		chips[i].tooltip_text="Заводской цвет" if not i else NAMES[i-1]
		for state:String in ["normal","pressed","hover"]:
			var border:=UI.SEA if shade==i else UI.INK if state!="normal" else Color("ffffff3d")
			chips[i].add_theme_stylebox_override(state,UI.fill(col,31,border,5 if shade==i else 2))
	studio.display(host.town.streets,id,pigment)

func depart()->void:
	if not is_visible_in_tree():return
	var id:int=Specs.Vehicles.BODY[selected]
	host.outing.drive.garage.last_choice=id
	host.command("go")
	host.outing.choose("car",{"kind":"hire","group":id,"paint":pigment})

func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_K,KEY_Q,KEY_ESCAPE:close()
			KEY_LEFT,KEY_A,KEY_UP:step(-1)
			KEY_RIGHT,KEY_D,KEY_DOWN:step(1)
			KEY_W:colour(shade-1)
			KEY_S:colour(shade+1)
			KEY_ENTER,KEY_KP_ENTER:depart()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:choose(event.physical_keycode-KEY_1)
			_:return
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:depart()
			JOY_BUTTON_B:close()
			JOY_BUTTON_DPAD_UP:step(-1)
			JOY_BUTTON_DPAD_DOWN:step(1)
			JOY_BUTTON_DPAD_LEFT:colour(shade-1)
			JOY_BUTTON_DPAD_RIGHT:colour(shade+1)
			_:return
	else:return
	get_viewport().set_input_as_handled()
