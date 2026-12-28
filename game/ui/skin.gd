extends RefCounted
## Shared typography and palette for the map, pause screen and postcards.
const FAMILY:=preload("res://tex/Onest.ttf")
const INK:=Color("f2f7f6")
const SECONDARY:=Color("a7bbc3")
const MUTED:=Color("839fa9")
const GOLD:=Color("ffcc72")
const SEA:=Color("79ddc4")
const NIGHT:=Color("0c1922")
const BASE:=Color("11232e")
const TILE:=Color("1a313e")
const EDGE:=Color("304552")
const SELECTED:=Color("244245")
static var faces:Dictionary={}

static func font(weight:=500)->FontVariation:
	if not faces.has(weight):
		var face:=FontVariation.new()
		face.base_font=FAMILY
		face.variation_opentype={0x77676874:weight}
		faces[weight]=face
	return faces[weight]

static func fill(bg:Color,radius:=10,border:=Color.TRANSPARENT,thickness:=1,shadow:=0)->StyleBoxFlat:
	var st:=StyleBoxFlat.new()
	st.bg_color=bg
	st.set_corner_radius_all(radius)
	st.corner_detail=10
	st.set_border_width_all(0 if border.a<.01 else thickness)
	st.border_color=border
	st.anti_aliasing=true
	if shadow>0:
		st.shadow_color=Color("030b1159")
		st.shadow_size=shadow
		st.shadow_offset=Vector2(1,shadow*.35)
	return st

static func panel(parent:Control,p:Vector2,s:Vector2,style:StyleBoxFlat)->Panel:
	var c:=Panel.new()
	c.position=p
	c.size=s
	c.add_theme_stylebox_override("panel",style)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

static func line(parent:Control,p:Vector2,s:Vector2,colour:Color)->ColorRect:
	var edge:=ColorRect.new()
	edge.color=colour
	edge.position=p
	edge.size=s
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(edge)
	return edge

static func text(parent:Control,words:String,x:float,y:float,pt:int,col:=INK,weight:=500,width:=.0)->Label:
	var caption:=Label.new()
	caption.add_theme_font_override("font",font(weight))
	caption.add_theme_font_size_override("font_size",pt)
	caption.add_theme_color_override("font_color",col)
	caption.position=Vector2(x,y)
	if width>.0:
		caption.clip_text=true
		caption.size.x=width
		caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.text=words
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(caption)
	return caption

static func type_for(title:String)->String:
	var key:=title.to_lower().replace("ё","е")
	if key.contains("колесо") or key.contains("аттрак"):return "wheel"
	if key.contains("белая ротонда") or key.contains("черная ротонда"):return "rotunda"
	for s in ["озер","мост","набереж","пруд","родник","маяк","пляж","вод","пирс","сквер на менделе","остров","каскад","бассейн"]:
		if key.contains(s):return "water"
	for s in ["парк","алле","проспект","улиц","сквер","лес","двор","бульвар","лыж","тропа","горки","стадион","сад","площадк"]:
		if key.contains(s):return "grove"
	for s in ["памятник","площадь","зал","театр","музе","дворец","фонтан","монумент","стел","галерея","загс","здание","школа","библиотек","обелиск","академи","дом ","мемориал"]:
		if key.contains(s):return "civic"
	return "pin"
