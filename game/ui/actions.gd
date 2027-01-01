extends RefCounted
## Labelled UI actions, shortcuts and icon buttons shared by in-game panels.
const UI=preload("res://game/ui/skin.gd")
const Icon=preload("res://game/ui/glyph.gd")

static func button(parent:Control,words:String,x:float,y:float,w:float,h:float,action:Callable,symbol:="",tone:="",hint:="",pt:=19)->Button:
	var b:=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	parent.add_child(b)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.tooltip_text=hint
	b.focus_mode=Control.FOCUS_ALL
	b.flat=false
	var normal:=UI.TILE
	var hover:=Color("515253")
	var edge:=UI.EDGE
	var ink:=UI.INK
	var glyph:=UI.SEA
	match tone:
		"gold":
			normal=UI.GOLD;hover=Color("d3d6db");edge=Color.TRANSPARENT;ink=UI.NIGHT;glyph=ink
		"active":
			normal=UI.SELECTED;hover=Color("4f5052");edge=Color("7b7d7f");ink=UI.SEA;glyph=UI.SEA
		"ghost":
			normal=Color.TRANSPARENT;hover=UI.TILE;edge=Color.TRANSPARENT;ink=UI.SECONDARY;glyph=ink
		"danger":
			normal=Color("a34d2e");hover=Color("a34d2e");edge=Color("a34d2e");ink=Color("ffbbac");glyph=ink
		"pale":
			normal=Color("d7dadf37");hover=Color("c0c3c742");edge=Color("65676938");ink=Color("4d4e4f");glyph=ink
	for item in [["normal",normal],["hover",hover],["pressed",hover.darkened(.1)],["disabled",normal]]:
		b.add_theme_stylebox_override(item[0],UI.fill(item[1],14,edge,1,8 if tone=="gold" else 0))
	b.add_theme_stylebox_override("focus",UI.fill(Color.TRANSPARENT,14,Color(UI.SEA,.83),2))
	var gap:=11. if symbol!="" and words!="" else 0.
	var side:=minf(h-12.,pt+5.) if symbol!="" else 0.
	var tw:=minf(w-18.-gap-side,ceilf(UI.font(600).get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x)+2.) if words!="" else 0.
	var left:=(w-tw-gap-side)*.5
	if side>0.:Icon.create(b,symbol,Vector2(left+side*.5,h*.5),side,glyph)
	if words!="":
		var title:=UI.text(b,words,left+side+gap,.0,pt,ink,600,maxf(tw,1.))
		title.size.y=h
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if action.is_valid():b.pressed.connect(action)
	return b

static func keycap(parent:Control,txt:String,x:float,y:float,col:=UI.INK,w:=34.,h:=32.,pt:=17)->Control:
	var box:=UI.panel(parent,Vector2(x,y),Vector2(w,h),UI.fill(Color("f3f7fc"),8,Color("888a8d"),1))
	box.get_theme_stylebox("panel").border_width_bottom=4
	var l:=UI.text(box,txt,0,-1,pt,UI.NIGHT,700,w)
	l.size.y=h
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return box

static func notice(parent:Control,txt:String,x:float,y:float,w:float,h:=52.,pt:=17)->Label:
	var label:=UI.text(parent,txt,x,y,pt,UI.SECONDARY,500,w)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size.y=h
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label
