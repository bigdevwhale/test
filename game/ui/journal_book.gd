extends Control
## A sewn notebook. Coordinates in the artwork refer to a flat two-page spread.
const LEAF:=preload("res://game/ui/journal_leaf.gdshader")
const Press:=preload("res://game/ui/journal_press.gd")
const S:=preload("res://game/ui/summer.gd")
const UI:=preload("res://game/ui/skin.gd")
const Glyph:=preload("res://game/ui/glyph.gd")
const W:=1512.
const H:=862.
const SEAM:=W*.5
const INK:=Color("2a332e")
const SAGE:=Color("395e54")
const RUST:=Color("933f27")
const MUTED:=Color("695e4c")
const LINEN:=Color("ddc29a")
const PALE:=Color("fff3d4")
const RULE:=Color("79593453")
const TOBACCO:=Color("553b2f")
const TABS:=[Color("324d46"),Color("783e30"),Color("94603a"),Color("394b55")]
const TITLES:=["Советы","Байки","Этюды","Фото"]
var paper:=ShaderMaterial.new()
var turn:Tween
var leafs:Array[Button]=[]
var section:=-1
var gamepad:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(W,H)
	var bg:=ColorRect.new()
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.size=size
	bg.material=paper
	paper.shader=LEAF
	add_child(bg)
	var marks:=Control.new()
	marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marks.size=size
	add_child(marks)
	marks.draw.connect(chapter_lines.bind(marks))

func _draw()->void:
	# Several offset, deckled stacks are visible beyond the soft cover.
	for i in 12:
		var margin:=18.+i*3.
		draw_rect(Rect2(-margin,-margin+17.,W+margin*2.,H+margin*2.),Color("04090712"))
	draw_rect(Rect2(-22.,-18.,W+44.,H+45.),Color("41281d"))
	draw_rect(Rect2(-20.,-16.,W+40.,H+38.),Color("79472e"))
	draw_dashed_line(Vector2(-17.,-11.),Vector2(-17.,H+15.),LINEN,1.3,5.)
	draw_dashed_line(Vector2(W+17.,-11.),Vector2(W+17.,H+15.),LINEN,1.3,5.)
	for i in 7:
		var m:=12.-1.8*i
		draw_rect(Rect2(-m,-m*.15,W+m*2.,H+m*1.35),Color("b89563") if i%2==0 else LINEN)
	var ribbon:=PackedVector2Array([Vector2(145.,H+10.),Vector2(189.,H+10.),Vector2(184.,H+73.),Vector2(164.,H+56.),Vector2(141.,H+72.)])
	draw_colored_polygon(ribbon,Color("893822"))
	for i in 5:draw_line(Vector2(148.+i*9.,H+12.),Vector2(144.+i*9.,H+59.),Color("eba47761"),1.,true)

func chapter_lines(c:Control)->void:
	for y in range(34,836,73):
		var a:=Vector2(SEAM,float(y))
		c.draw_circle(a,2.4,TOBACCO,true,-1.,true)
		c.draw_circle(a+Vector2(0,39),2.4,TOBACCO,true,-1.,true)
		c.draw_line(a,a+Vector2(-1,39),Color("5c4135"),3.,true)
		c.draw_line(a+Vector2(-2,1),a+Vector2(-3,38),Color("e2be86"),1.4,true)
	S.label(c,"ЛЕНИНОГОРСК",Vector2(69.,61.),15,RUST,725,false,3)
	S.diamond(c,Vector2(275.,55.),3.8,RUST)
	S.label(c,"ДНЕВНИК ПРОГУЛОК",Vector2(293.,61.),15,MUTED,625,false,2)
	c.draw_line(Vector2(67.,79.),Vector2(676.,79.),RULE,1.3,true)
	c.draw_line(Vector2(67.,180.),Vector2(676.,180.),RULE,1.5,true)
	c.draw_line(Vector2(832.,744.),Vector2(1445.,744.),RULE,1.5,true)
	for k in 2:
		var p:=Vector2(83.,834.) if k==0 else Vector2(1428.,834.)
		S.diamond(c,p,3.,RUST)
		S.rule(c,p+Vector2(8 if k==0 else -8,0),p+Vector2(53 if k==0 else -53,0),RULE)

func open_section(to:int,game)->void:
	if section==to:return
	if section>=0:
		if game.get("outing"):game.outing.fx.leaf()
		if turn:turn.kill()
		turn=create_tween()
		turn.tween_method(fold,.0,1.,.34)
	section=to
	for b in leafs:b.queue_redraw()

func fold(amount:float)->void:
	paper.set_shader_parameter("ripple",amount)

static func hit(parent:Control,where:Rect2,callback:Callable,paint:Callable,help:="")->Button:
	var b:=Press.new()
	b.artwork=paint
	b.position=where.position
	b.size=where.size
	b.tooltip_text=help
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func tab(index:int,callback:Callable)->Button:
	var b:=hit(self,Rect2(23.+212.*index,-69.,200.,69.),callback,paint_tab.bind(index))
	leafs.append(b)
	return b

func paint_tab(c:Control,hover:bool,index:int)->void:
	var active:=section==index
	var top:=.0 if active else (3. if hover else 8.)
	var x:=c.size.x
	var ink:=RUST if active else PALE
	var col:Color=LINEN.lightened(.42) if active else TABS[index].lightened(.15 if hover else .0)
	var path:=PackedVector2Array([Vector2(0,68),Vector2(3,top+7),Vector2(12,top),Vector2(x-8,top),Vector2(x-2,top+7),Vector2(x,68)])
	c.draw_colored_polygon(path,col)
	if not active:c.draw_rect(Rect2(1.,60.,x-2.,8.),Color("27160933"))
	S.label(c,TITLES[index],Vector2(x*.5,top+40.),23,ink,680,false,0,.5)
	if active:S.diamond(c,Vector2(23.,32.),4.2,RUST)

func film(c:Control,hover:bool)->void:
	var base:=Color("814626") if hover else Color("362c25")
	c.draw_rect(Rect2(Vector2(0,4),Vector2(c.size.x,57.)),base)
	for k in 21:
		for y in [8,51]:c.draw_rect(Rect2(9.+15.*k,y,7.,5.),Color("f7dea7ad"))
	S.reel(c,Vector2(32.,32.),12.,S.BRASS,.43)
	S.label(c,"Кинокружок «Август»",Vector2(58.,39.),19,PALE,585)
	S.keycap(c,"Y" if gamepad else "I",Vector2(277.,32.),S.BRASS,17)

func back(c:Control,hover:bool)->void:
	var col:=S.BRASS if hover else PALE
	var x:=S.keycap(c,"B" if gamepad else "J",Vector2(6.,30.),col,18,Color(S.INK,.53))
	S.label(c,"Назад",Vector2(x+13.,38.),21,col,630,false,0,.0,.9)

static func title(parent:Control,p:Vector2,text:String,pt:=35,w:=620,limit:=617.,colour:=INK,serif:=true)->Label:
	var t:=Label.new()
	var px:=mini(pt,floori(pt*(limit-1.)/maxf(1.,S.width(text,pt,w,serif))))
	t.add_theme_font_override("font",S.type(w,serif))
	t.add_theme_color_override("font_color",colour)
	t.add_theme_font_size_override("font_size",px)
	t.position=p
	t.size.x=limit
	t.text=text
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

static func note(parent:Control,p:Vector2,text:String,pt:int,limit:float,colour:=INK,serif:=false)->Label:
	var t:=title(parent,p,"",pt,490,limit,colour,serif)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.text=text
	t.size.y=t.get_minimum_size().y
	return t

static func row(parent:Control,at:Rect2,callback:Callable,label:String,detail:String,selected:bool,done:bool,id:int)->Button:
	return hit(parent,at,callback,listing.bind(label,detail,selected,done,id))

static func listing(c:Control,hot:bool,label:String,detail:String,selected:bool,done:bool,id:int)->void:
	var y:=c.size.y*.5
	var ink:=RUST if selected or hot else INK
	var baseline:=y+9. if detail.is_empty() else y-.5
	if selected or hot:
		for k in 5:
			var a:=Vector2(45.+k*3.,baseline-15.+k*4.8)
			var b:=Vector2(77.+S.width(label,24,590,true)+k*1.6,baseline-17.+k*4.9)
			c.draw_line(a,b,Color("d6932459" if selected else "c59b5334"),5.,true)
		if selected:
			c.draw_line(Vector2(-12,y+5),Vector2(12.,y-2.),RUST,2.4,true)
			c.draw_polyline(PackedVector2Array([Vector2(3,y-6),Vector2(12,y-2),Vector2(6,y+6)]),RUST,2.1,true)
	S.label(c,"%02d"%(id+1),Vector2(22.,baseline-2.),17,MUTED,560)
	var pt:=mini(24,floori(24.*(c.size.x-116.)/maxf(1.,S.width(label,24,590,true))))
	S.label(c,label,Vector2(65.,baseline),pt,ink,590,true)
	if not detail.is_empty():S.label(c,detail,Vector2(66.,baseline+28.),18,SAGE if done else MUTED,550)
	var p:=Vector2(c.size.x-26.,y)
	c.draw_circle(p,12.,Color(SAGE,.49 if done else .31),false,1.35,true)
	if done:
		c.draw_polyline(PackedVector2Array([p+Vector2(-7,-3),p+Vector2(1,6),p+Vector2(17,-13)]),SAGE,3.54,true)
	c.draw_line(Vector2(15.,c.size.y-1.),Vector2(c.size.x,c.size.y-1.),RULE,1.,true)

static func action(parent:Control,x:float,width:float,text:String,callback:Callable,stamp:=false,glyph:="")->Button:
	var b:=hit(parent,Rect2(x,760.,width,66.),callback,paint_action.bind(text,stamp))
	if not glyph.is_empty():Glyph.create(b,glyph,Vector2(width*.5-S.width(text,22,650)*.5-9.,33.),25.,RUST)
	return b

static func paint_action(c:Control,hot:bool,text:String,stamp:bool)->void:
	var y:=c.size.y*.5
	var w:=c.size.x
	var ink:=Color("bf4e26") if hot else RUST
	if stamp:
		var low:=y-27.
		var a:=PackedVector2Array([Vector2(2.,low+4.),Vector2(w-2.,low),Vector2(w-1.,low+54.),Vector2(3.,low+58.),Vector2(2.,low+4.)])
		if hot:c.draw_colored_polygon(a.slice(0,4),Color("bc663625"))
		c.draw_polyline(a,ink,2.6,true)
		c.draw_line(a[0]+Vector2(4.,4.),a[1]+Vector2(-4.,4.),Color(ink,.52),1.1,true)
		c.draw_line(a[3]-Vector2(-4.,4.),a[2]-Vector2(4.,4.),Color(ink,.52),1.1,true)
	var centre:=Vector2(w*.5+(16. if c.get_child_count()>0 else .0),y+9.)
	S.label(c,text,centre,22,ink,650,false,0,.5)
	if not stamp or hot:
		var r:=S.width(text,22,650)*.5
		c.draw_line(centre+Vector2(-r,6.),centre+Vector2(r,4.),Color(ink,.73),1.7 if hot else 1.,true)

static func turn_page(parent:Control,x:float,previous:Callable,next:Callable,page:int,total:int)->void:
	hit(parent,Rect2(x,757.,74.,63.),previous,arrow.bind(-1))
	hit(parent,Rect2(x+188.,757.,74.,63.),next,arrow.bind(1))
	var num:=title(parent,Vector2(x+71.,770.),"%d  /  %d"%[page+1,total],22,600,120.,MUTED,true)
	num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func arrow(c:Control,hot:bool,sign_:int)->void:
	var p:=c.size*.5
	var ink:=RUST if hot else INK
	c.draw_line(p+Vector2(-24.,.0),p+Vector2(24.,.0),ink,2.3,true)
	c.draw_polyline(PackedVector2Array([p+Vector2(12.*sign_,-9),p+Vector2(24.*sign_,0),p+Vector2(12.*sign_,9)]),ink,2.1,true)

static func print_mount(parent:Control,photo:Texture2D,kind:String)->void:
	var frame:=Control.new()
	frame.position=Vector2(809.,55.)
	frame.size=Vector2(660.,454.)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	frame.draw.connect(mount.bind(frame))
	var pic:=TextureRect.new()
	pic.name=kind
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture=photo
	pic.size=Vector2(621,414) if kind=="Canvas" else Vector2(634.,412.)
	pic.position=((frame.size-pic.size)*.5).round()
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	var ties:=Control.new()
	frame.add_child(ties)
	ties.size=frame.size
	ties.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ties.draw.connect(tape.bind(ties))

static func mount(c:Control)->void:
	for i in 5:c.draw_rect(Rect2(-i*2.,i*1.6,c.size.x+i*4.,c.size.y+i*2.),Color("3d210f13"))
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("fff9e6"))
	c.draw_rect(Rect2(Vector2.ONE*3.,c.size-Vector2.ONE*6.),RULE,false,1.,true)

static func tape(c:Control)->void:
	for a in [Vector2(25.,22.),c.size-Vector2(25.,23.)]:
		c.draw_set_transform(a,-.56)
		c.draw_rect(Rect2(-61.,-15.,122.,30.),Color("bf9e64ab"))
		for j in 6:c.draw_line(Vector2(-61.,-14.+j*5.),Vector2(61.,-14.+j*5.),Color("f9d79367"),1.1,true)
