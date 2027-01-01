extends Button
## Ink, marginal marks and the four little photographs on the options page.
## A real Button keeps the mouse, keyboard and gamepad on the same action.
const S=preload("res://game/ui/summer.gd")
const Art=preload("res://game/ui/weather_art.gd")
const Paper=preload("res://game/ui/souvenir.gd")
const Icon=preload("res://game/ui/glyph.gd")
const SOFT:=Color("e0e4e8")
var kind:String
var caption:String
var picked:=false
var stamp:Texture2D
var glyph
var lift:=.0
var anim:Tween

func setup(style:String,words:String,rect:Rect2,action:Callable)->void:
	kind=style
	caption=words
	position=rect.position
	size=rect.size
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	accessibility_name=words
	flat=true
	var blank:=StyleBoxEmpty.new()
	for id:String in ["normal","focus","hover","pressed","hover_pressed","disabled"]:add_theme_stylebox_override(id,blank)
	pressed.connect(action)
	mouse_entered.connect(highlight)
	mouse_exited.connect(highlight)
	focus_entered.connect(highlight)
	focus_exited.connect(highlight)

func token(symbol:String,at:Vector2,side:float)->void:
	glyph=Icon.create(self,symbol,at,side,SOFT)
	if kind=="close":accessibility_name="Назад"

func thumbnail(picture:Texture2D,index:int)->void:
	stamp=picture
	if not stamp:
		glyph=Art.new(0,index)
		glyph.pivot_offset=Vector2(57.5,37.)
		glyph.scale=Vector2(128./115.,78./74.)
		add_child(glyph)

func forecast(index:int)->void:
	glyph=Art.new(1,index)
	glyph.position=Vector2(5.,4.)
	glyph.scale=Vector2.ONE*.91
	add_child(glyph)

func highlight()->void:
	if not is_inside_tree() or not is_visible_in_tree():return
	var target:=1. if is_hovered() or has_focus() else .0
	if anim and anim.is_valid():anim.kill()
	anim=create_tween()
	anim.tween_method(fade,lift,target,.123).set_trans(Tween.TRANS_SINE)

func fade(t:float)->void:
	lift=t
	queue_redraw()

func select(on:bool)->void:
	if picked==on:return
	picked=on
	queue_redraw()

func _make_custom_tooltip(words:String)->Object:
	var wrap:=PanelContainer.new()
	var paper:=S.UI.fill(Color(S.INK,.97),10,Color(S.BRASS,.55),1,6)
	paper.set_content_margin_all(11.)
	wrap.add_theme_stylebox_override("panel",paper)
	var hint:=Label.new()
	hint.text=words
	hint.add_theme_font_override("font",S.type(540))
	hint.add_theme_font_size_override("font_size",18)
	hint.add_theme_color_override("font_color",S.LIGHT)
	wrap.add_child(hint)
	return wrap

func _draw()->void:
	var c:=size*.5
	var ink:=S.BRASS if picked else SOFT.lerp(S.LIGHT,lift)
	var gold:=S.BRASS.lerp(S.LIGHT,lift*.48)
	var hot:=is_hovered() or has_focus()
	if glyph:
		if kind=="weather":glyph.modulate.a=1. if picked else .85+.15*lift
		elif kind!="season":glyph.set_glyph(glyph.kind,ink)
	if has_focus() and not is_hovered():
		S.plate(self,Rect2(Vector2.ONE,size-Vector2(2,2)),Color(S.BRASS,.06),12,Color(S.BRASS,.7),2)
	elif hot and kind!="season":
		S.plate(self,Rect2(Vector2.ONE,size-Vector2(2,2)),Color(S.LIGHT,.09*lift),12)
	match kind:
		"tab","topic":
			if picked:
				if kind=="tab":
					Paper.swash(self,Rect2(.0,.0,size.x,size.y-2.),gold)
					ink=S.INK
				else:
					S.rule(self,Vector2(1.,size.y-1.),size-Vector2(1.,1.),gold,2.4)
					S.diamond(self,Vector2(c.x,size.y-1.),4.,gold)
			var pt:=23 if kind=="tab" else 19
			S.label(self,caption,c+Vector2(0,pt*.3),pt,ink,670 if picked else 560,false,0,.5)
		"toggle":
			var width:=S.width(caption,21,590)
			if picked:
				S.glow(self,c,Vector2(width*.75+44.,40.),Color(Color("b7b9bd"),.3))
				S.plate(self,Rect2(c.x-width*.5-22.,c.y-19.,width+44.,38.),Color(S.BRASS,.2),19,Color(S.BRASS,.85),2)
			S.label(self,caption,c+Vector2(0,7.),21,ink,590,false,0,.5)
		"cycle":
			S.label(self,caption,Vector2(39.,c.y+7.),20,ink,580)
			var at:=Vector2(size.x-18.,c.y)
			draw_arc(at,9.,0.,TAU,32,ink,1.6,true)
			if picked:draw_circle(at,5.3,gold,true,-1,true)
		"weather":
			if picked:
				S.plate(self,Rect2(-3.,1.,size.x-4.,size.y-2.),Color(S.BRASS,.17),14,Color(S.BRASS,.75),2)
			S.label(self,caption,Vector2(50.,c.y+6.7),19,ink,620 if picked else 520)
		"season":
			photo(ink)
		"link":
			S.label(self,caption,Vector2(41.,c.y+7.),20,gold if hot else SOFT,560)
		"back":
			var x:=Paper.key(self,"B" if Paper.pad else "Esc",Vector2(11.,c.y),ink,18,Paper.pad)
			S.label(self,caption,Vector2(x+10,c.y+7.),20,ink,570)
		"go":
			Paper.swash(self,Rect2(-18.,-4.,size.x+36.,size.y+8.),gold)
			var tip:=Vector2(43.+lift*5.,c.y)
			S.rule(self,tip-Vector2(21.,.0),tip,S.INK,2.3)
			draw_polyline(PackedVector2Array([tip-Vector2(9.,8.),tip,tip-Vector2(9.,-8.)]),S.INK,2.1,true)
			S.label(self,caption,Vector2(64.+lift*5.,c.y+9.),26,S.INK,650)

func photo(ink:Color)->void:
	var mid:=Vector2(size.x*.5,49.-lift*4.-(3. if picked else .0))
	var rect:=Rect2(-64.,-39.,128.,78.)
	var angle:=-.045 if picked else -.017*lift
	draw_set_transform(mid,angle)
	draw_rect(Rect2(rect.position+Vector2(.0,3.),rect.size).grow(4.),Color(S.NIGHT,.4))
	draw_rect(rect.grow(3.2 if picked else 1.6),ink if picked else Color(S.LIGHT,.62+.3*lift))
	if not stamp and glyph:
		glyph.position=mid-glyph.pivot_offset
		glyph.rotation=angle
		glyph.modulate=Color.WHITE if picked else Color(.87,.87,.87).lerp(Color.WHITE,lift)
	if stamp:
		var box:=stamp.get_size()
		var extent:=rect.size*minf(box.x/rect.size.x,box.y/rect.size.y)
		var gain:=1. if picked else .78+.22*lift
		draw_texture_rect_region(stamp,rect,Rect2((box-extent)*.5,extent),Color(gain,gain,gain))
	if picked:
		S.diamond(self,Vector2(0,41.),7.1,ink)
	draw_set_transform(Vector2.ZERO)
	S.label(self,caption,Vector2(size.x*.5,117.),21,ink,650 if picked else 540,false,0,.5)
