extends Control
## A small in-world locator and the plate from the same texture as the car.
const Ink = preload("res://game/ui/driving_ink.gd")
const Specs = preload("res://game/leisure/vehicle_specs.gd")
var card:Control
var caption:Label
var action:Label
var paint:=Color.WHITE
var plate := AtlasTexture.new()
var plate_box := TextureRect.new()
var pin := Vector2.INF
var last := ""
var last_paint := Color.TRANSPARENT

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	card=Control.new()
	card.size=Vector2(429.,109.)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.draw.connect(draw_badge)
	caption=Ink.text(card,50.,6.,26,Ink.LIGHT,675,378.)
	action=Ink.text(card,55.,52.,20,Ink.BRASS,600,213.)
	card.add_child(plate_box)
	plate_box.position=Vector2(269,53)
	plate_box.size=Vector2(132,29)
	plate_box.texture=plate
	plate_box.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate_box.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate.a=.0
	hide()

func draw_badge()->void:
	Ink.Face.board(card,Rect2(-14.,-10.,card.size.x+2.,109.),1.,18.)
	Ink.key(card,"C",Vector2(7.,66.))
	var c:=Vector2(24.,23.)
	card.draw_circle(c,11.,paint,true,-1.,true)
	card.draw_circle(c,12.5,Ink.LIGHT,false,1.3,true)

func stop() -> void:
	last=""
	modulate.a=.0
	hide()

func label_for(choice:Dictionary) -> String:
	match choice.kind:
		"bus":return "Войти в автобус" if choice.driver.doors>.61 and choice.driver.v<.07 else "К двери на остановке"
		"traffic":
			if choice.get("request",false):return "Отмена   ·   %d м"%ceili(choice.distance)
			return "Остановить" if choice.driver.v>.15 else "Сесть за руль"
		"own":return "Снова за руль"
	return "Сесть за руль"

func update(w:Walker,choice:Dictionary,dt:float) -> void:
	if choice.is_empty():
		if not visible:return
		modulate.a=move_toward(modulate.a,.0,dt*9.5)
		if modulate.a<.01:stop()
		return
	if not visible:show()
	var text:=Specs.title(choice.group)
	var finish:Color=choice.paint
	if last!=text or finish!=last_paint:
		if not plate.atlas and w.town.mats.has("auto"):
			plate.atlas=w.town.mats.auto.get_shader_parameter("plates")
		plate_box.visible=choice.group!=2 and plate.atlas!=null
		var number:=posmod(floori(finish.a),64)
		plate.region=Rect2(512*(number%4),112*(number>>2),512,112)
		paint=Color(finish.linear_to_srgb(),1.)
		card.queue_redraw()
		caption.text=text
		last=text
		last_paint=finish
		modulate.a=.23
	var line:=label_for(choice)
	if action.text!=line:
		action.text=line
		action.size.x=211. if plate_box.visible else 350.
	modulate.a=move_toward(modulate.a,1.,dt*8.)
	card.position=Vector2(size.x-card.size.x-26.,size.y-151.+13.*(1.-modulate.a))
	pin=Vector2.INF
	var target:Vector3=choice.at.origin+Vector3.UP*(1.46 if choice.group==2 else .961)
	if not w.cam.is_position_behind(target):
		var screen:=w.cam.unproject_position(target)
		pin=get_global_transform_with_canvas().affine_inverse()*screen
	queue_redraw()

func _draw() -> void:
	if not pin.is_finite() or not Rect2(Vector2(24,22),size-Vector2(48,200)).has_point(pin):return
	draw_circle(pin,13.,Color(Ink.DARK,.65),true,-1.,true)
	for i in 4:
		var theta:=float(i)*PI*.5
		draw_arc(pin,13.,theta-.58,theta+.58,8,Ink.LIGHT,2.1,true)
	Ink.Face.diamond(self,pin,5.1,Ink.BRASS)
