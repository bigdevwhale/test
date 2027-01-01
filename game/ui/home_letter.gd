extends RefCounted
## A real photograph of the pier, a folded envelope and a few lines of
## Nina's letter. The sheets slide apart when the second action has focus.
const S=preload("res://game/ui/summer.gd")
const Prints=preload("res://game/ui/stills.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const CARD:=Rect2(.0,.0,388.,163.)
const PHOTO:=Rect2(.0,.0,252.,163.)
const PAGE:=Rect2(.0,.0,356.,193.)
const POST:=Color("356261")
const SEAL:=Color("a34c32")
const WRITING:=Color("263939")
const FINISH:=["Ты даже не представляешь,","что я там увидела."]
const FIRST:=["Вырежи последние","семь секунд. Прошу тебя."]
var memory:=Prints.new().still("show")
var focus:=.0
var finished:=false
var base:=Transform2D.IDENTITY
var rest:=Transform2D.IDENTITY
var photo:=Transform2D.IDENTITY
var sheet:=Transform2D.IDENTITY

func layout(size:Vector2,t:float,aim:Vector2)->void:
	var ease:=smoothstep(.0,1.,focus)
	var o:=Vector2(size.x-464.,size.y-252.-ease*18.)+aim*.7
	rest=Transform2D(-.081,Vector2(size.x-464.,size.y-252.))
	var angle:=-.081+.037*ease
	var scale:=1.+.054*ease
	base=Transform2D(angle,Vector2.ONE*scale,.0,o)
	photo=base*Transform2D(-.186-.174*ease,Vector2(-53.-89.*ease,-85.-3.*ease))
	sheet=base*Transform2D(.114-.047*ease,Vector2(32.,-38.-140.*ease))
	if t<1.:
		var rise:=(1.-smoothstep(.14,.89,t))*48.
		base.origin.y+=rise
		sheet.origin.y+=rise
		photo.origin.y+=rise

func touches(p:Vector2)->bool:
	return CARD.grow(7.).has_point(rest.affine_inverse()*p) or CARD.has_point(base.affine_inverse()*p) or PHOTO.has_point(photo.affine_inverse()*p) or PAGE.has_point(sheet.affine_inverse()*p)

func draw(c:Control)->void:
	var anchor:=base*Vector2(198,45)
	Ink.shade(c,anchor,Vector2(348,216),.32)
	c.draw_set_transform_matrix(photo)
	paper(c,PHOTO,Color("f1e4c5"))
	Prints.frame(c,memory,Rect2(9.,9.,234.,140.),Color("ffedcc"))
	c.draw_rect(Rect2(10.,10.,232.,138.),Color("824228",.17),false,2.)
	c.draw_set_transform_matrix(sheet)
	paper(c,PAGE,Color("f3e7c7"))
	for j in 6:S.rule(c,Vector2(9.,13.+j*32.),Vector2(PAGE.size.x-9.,13.+j*32.),Color(POST,.23),1.)
	S.rule(c,Vector2(28.,5.),Vector2(28.,PAGE.size.y-4.),Color(SEAL,.24),1.)
	var alpha:=smoothstep(.27,.79,focus)
	if alpha>.0:
		var words:=FINISH if finished else FIRST
		for i in 2:
			S.label(c,words[i],Vector2(39.,41.+i*32.),21,Color(WRITING,alpha),510,true)
		S.label(c,"Мама",Vector2(309.,105.),22,Color(POST,alpha),650,true,0,1.)
	c.draw_set_transform_matrix(base)
	paper(c,CARD,Color("e9cf9d"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(177,70),Vector2(0,163)]),Color("ebd5ac"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(388,0),Vector2(213,70),Vector2(388,163)]),Color("e4c896"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,163),Vector2(194,59),Vector2(388,163)]),Color("f1d8ae"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(194,88),Vector2(388,0)]),Color("ab714c",.29))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(194,82),Vector2(388,0)]),Color("f9e3b8"))
	S.rule(c,Vector2(.0,.0),Vector2(194,81),Color("fff0cb"),1.4)
	S.rule(c,Vector2(194,81),Vector2(388,0),Color("fff0cb"),1.4)
	for j in 18:
		var x:=9.+21.*j
		var hue:=POST if j%2==0 else SEAL
		S.rule(c,Vector2(x,10),Vector2(x+10,2),hue,4.7)
		S.rule(c,Vector2(x,161),Vector2(x+10,153),hue,4.7)
	var seal:=Vector2(320.,74.)
	for j in 4:
		var wave:=PackedVector2Array()
		for i in 49:wave.append(Vector2(213.+i*1.6,84.+j*6.+3.*sin(i*.28)))
		c.draw_polyline(wave,Color(POST,.58),1.2,true)
	c.draw_arc(seal,42.,-.23,6.,80,Color(POST,.91),1.7,true)
	c.draw_arc(seal,37.,.42,6.51,80,Color(POST,.82),1.2,true)
	S.emblem(c,seal-Vector2(0,8),17.,POST)
	S.label(c,"VIII · 96",seal+Vector2(0,24),13,POST,720,false,0,.5)
	S.label(c,"Август",Vector2(37.,85.),51,WRITING,695,true)
	S.rule(c,Vector2(36.,99.),Vector2(225.,99.),Color(SEAL,.65))
	S.label(c,"МЕСТО  № 43",Vector2(39.,128.),20,SEAL,720,false,3)
	c.draw_set_transform(Vector2.ZERO)

func paper(c:Control,area:Rect2,tint:Color)->void:
	for i in 6:
		var mask:=area.grow(i*1.6)
		mask.position+=Vector2(-1,5+i)
		c.draw_rect(mask,Color("15160f",.055))
	c.draw_rect(area,tint)
	c.draw_rect(area.grow(-.83),Color("fff4db",.62),false,1.3,true)