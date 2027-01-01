extends RefCounted
## Book drawing is separate from controls. A moving half-leaf has its own
## local frame, allowing the entire postcard, print and corners to foreshorten.
const S=preload("res://game/ui/summer.gd")
const INK:=Color("342f24")
const MOSS:=Color("254844")
const FAINT:=Color("785e44")
const BRICK:=Color("974127")
const COPPER:=Color("ca9257")
const MILK:=Color("f7f0da")
const EDGE:=Color("d4c199")
const GOLD:=Color("f5f6f7")
const POINT:=Vector2(960.,540.)
const CARD:=Vector2(576.,330.)
const SECTION:=["По аллее","От площади к озеру","Пруды","Тропа наверх","Две ротонды","Память города","Вдоль улиц","Лесная сторона"]
const TITLES:=["I","II","III","IV"]
const DYE:=[Color("94412b"),Color("326861"),Color("985d29"),Color("3c5063")]
const TILT:=[-.024,.021,.027,-.022,.026,-.028,.018,.033]
const TRAVEL:=[
	"От начала аллеи к фонтану","У фонтана на аллее","У Дворца бракосочетания","Прогуляйтесь по набережной",
	"Дойдите до конца пирса","Вдоль верхнего берега","Между мозаичными фигурами","На площадке над прудами",
	"В парке над лестницей","Вверх по лесной тропе","Найдите скамью в парке","У мемориала в центре города",
	"Загляните к фонтану","На улице возле сквера","У подножия трамплинов","За мостиком у родника"
]

static func centre(i:int)->Vector2:
	return Vector2(586. if i%4<2 else 1334.,356. if i%2==0 else 716.)

static func slot(i:int)->Rect2:
	return Rect2(centre(i)-CARD*.5,CARD)

static func _shadow(c:Control,r:Rect2,lift:=1.)->void:
	for i in range(6,0,-1):
		var shadow:=r.grow(i*1.63*lift)
		shadow.position+=Vector2(2.4,6.)*lift
		c.draw_rect(shadow,Color(.11,.061,.025,.048))
	c.draw_rect(Rect2(r.position+Vector2(1.,3.)*lift,r.size),Color(.12,.06,.02,.224))

static func _frame(c:Control,p:Vector2,q:Vector2,r:Vector2,t:Color)->void:
	c.draw_colored_polygon(PackedVector2Array([p,q,r]),t)

static func _corner(c:Control,signs:Vector2,filled:bool)->void:
	var x:=-Vector2(signs.x,0.)
	var y:=-Vector2(0.,signs.y)
	var p:=signs*(CARD*.5+Vector2(5.,5.))
	var span:=43.
	var lower:=p+Vector2(0.,3.5)
	var ink:=Color("4a412f") if filled else Color("96805b")
	_frame(c,lower,lower+x*span,lower+y*span,Color("3a281a48"))
	_frame(c,p,p+x*span,p+y*span,ink)
	_frame(c,p,p+x*span*.75,p+y*span*.75,Color("f1d59819"))
	S.rule(c,p+x*(span-4.),p+y*(span-4.),Color("f9d790b5"),1.4)
	S.rule(c,p+x*span,p+y*span,Color("2e201b99"),1.5)

static func _photo(c:Control,image:Texture2D,area:Rect2,dye:=Color.WHITE)->void:
	if not image:return
	var extent:=image.get_size()
	var factor:=maxf(area.size.x/extent.x,area.size.y/extent.y)
	var crop:=area.size/factor
	c.draw_texture_rect_region(image,area,Rect2((extent-crop)*.5,crop),dye)

static func _stamp(c:Control,p:Vector2,w:float,dye:Color)->void:
	var r:=w*.5
	c.draw_arc(p,r,0.,TAU,64,dye,1.9,true)
	c.draw_arc(p,r*.864,0.,TAU,64,dye,1.1,true)
	S.emblem(c,p,r*.63,dye)
	for row in 4:
		var path:=PackedVector2Array()
		for j in 17:
			path.append(p+Vector2(-1.-j*.148,.115*row-.134+sin(j*.623)*.06)*r)
		c.draw_polyline(path,dye,1.45,true)

static func _place(c,i:int)->void:
	var r:=Rect2(-CARD*.5,CARD)
	var blank:=Color("cbae7138")
	c.draw_rect(r,blank)
	c.draw_rect(r.grow(-6.),Color("a2896268"),false,1.3,true)
	# Faint dispatch lines and a perforated local postage vignette.
	for n in 3:
		S.rule(c,Vector2(-27.,72.+22.*n),Vector2(218.,72.+22.*n),Color("8d6a423b"),1.25)
	var stamp:=Rect2(-238.,-89.,186.,154.)
	_shadow(c,stamp,.41)
	c.draw_rect(stamp,EDGE)
	var ink:=Color("886139a9")
	c.draw_rect(stamp.grow(-8.),ink,false,1.3,true)
	for k in 2:
		var x:=stamp.position.x+stamp.size.x*k
		var y:=stamp.position.y+stamp.size.y*k
		for j in 13:c.draw_circle(Vector2(x,stamp.position.y+6+j*11.83),2.52,Color("b49a72"),true,-1.,true)
		for j in 16:c.draw_circle(Vector2(stamp.position.x+5+j*11.69,y),2.52,Color("b49a72"),true,-1.,true)
	var image:=Rect2(stamp.position+Vector2(13.,13.),Vector2(160.,99.))
	c.draw_rect(image,Color("cfb58a"))
	_photo(c,c.pictures.get(i),image,Color(.84,.72,.48,.5))
	S.label(c,"ЛЕНИНОГОРСК",Vector2(stamp.get_center().x,stamp.end.y-17.),14,FAINT,690,false,1,.5)
	_stamp(c,Vector2(-117.,73.),91.,Color("70462796"))
	var pos:=Vector2(-22.,-41.)
	var text:String=c.spots[i].name
	var lines:=S.lines_for(text,264.,26,680,true)
	if lines.size()>1:pos.y-=14.
	for line in lines:
		S.label(c,line,pos,26,INK,680,true)
		pos.y+=32.
	var caption:String=TRAVEL[i] if i<TRAVEL.size() else "На прогулке по городу"
	S.paragraph(c,caption,pos+Vector2(0,4.),272.,19,24.,FAINT,540)
	S.label(c,"%02d"%(i+1),Vector2(205.,111.),18,FAINT,620)

static func _filled(c,i:int)->void:
	var r:=Rect2(-CARD*.5,CARD)
	_shadow(c,r,1. if c.selected!=i else 1.46)
	c.draw_rect(r,MILK)
	c.draw_rect(r,Color("fffbee"),false,1.6,true)
	var picture:=Rect2(-273.,-150.,546.,259.)
	c.draw_rect(picture,EDGE)
	_photo(c,c.pictures.get(i),picture)
	c.draw_rect(picture,Color("38241042"),false,1.6,true)
	var title:String=c.spots[i].name
	var font:=25 if S.width(title,25,600,true)<370. else 21
	S.label(c,title,Vector2(-250.,144.),font,INK,600,true)
	if i in c.captured:
		S.emblem(c,Vector2(193.,136.),13.,FAINT)
	else:
		S.label(c,"из архива",Vector2(194.,142.),16,FAINT,520,false,0,1.)
	S.label(c,"%02d"%(i+1),Vector2(232.,143.),18,FAINT,650,false,0,.5)

static func _open(c,base:Transform2D,folio:int,moving:=false)->void:
	var side:=folio%2
	var x:=586. if side==0 else 1334.
	c.draw_set_transform_matrix(base)
	if moving:
		c.draw_rect(Rect2(235.+725.*side,131.,725.,810.),Color("ebdbb9"))
		c.draw_rect(Rect2(251.+709.*side,147.,691.,776.),Color("be99674c"),false,1.3,true)
	var heading:String=SECTION[folio] if folio<SECTION.size() else "Лениногорск"
	S.label(c,heading.to_upper(),Vector2(x,163.),17,FAINT,665,false,4,.5)
	for sign_:int in [-1,1]:
		var start:=S.width(heading.to_upper(),17,665,false,4)*.5+17.
		S.rule(c,Vector2(x+start*sign_,157.),Vector2(x+253.*sign_,157.),Color("926d466c"))
		S.diamond(c,Vector2(x+266.*sign_,157.),3.8,FAINT)
	for n in 2:
		var i:=folio*2+n
		if i>=c.spots.size():break
		var point:=centre(i)
		var focus:float=smoothstep(.0,1.,c.highlight) if i==c.selected and c.large<0 else .0
		var t:=Transform2D(TILT[i%TILT.size()]*(1.-focus*.38),Vector2.ONE*(1.+.014*focus),.0,point-Vector2(0.,focus*3.))
		c.draw_set_transform_matrix(base*t)
		if i in c.owned:_filled(c,i)
		else:_place(c,i)
		if focus>.0:
			# Thin sill and folded index ribbon at the outer edge.
			var r:=Rect2(-CARD*.5,CARD)
			c.draw_rect(r.grow(5.),Color(BRICK,focus*.82),false,2.4,true)
			var dx:float=-1. if side==0 else 1.
			var edge:=Vector2(dx*(CARD.x*.5+3.),-69.)
			var flag:=PackedVector2Array([edge,edge+Vector2(dx*39.,0.),edge+Vector2(dx*28.,17.),
				edge+Vector2(dx*39.,34.),edge+Vector2(0.,34.)])
			c.draw_colored_polygon(flag,Color(BRICK,focus))
			S.diamond(c,edge+Vector2(dx*14.,17.),5.,Color(MILK,focus))
		for sx in [-1,1]:
			for sy in [-1,1]:_corner(c,Vector2(sx,sy),i in c.owned)
	c.draw_set_transform_matrix(base)
	S.label(c,str(folio+1),Vector2(x,922.),19,FAINT,590,true,0,.5)
	for s:int in [-1,1]:S.rule(c,Vector2(x+s*24.,914.),Vector2(x+s*59.,914.),Color("ac845881"))

static func _binding(c)->void:
	for y in [219.,380.,540.,700.,861.]:
		for side:int in [-1,1]:
			var p:=Vector2(960.+side*28.,y)
			c.draw_circle(p,10.,Color("48332464"),true,-1.,true)
			c.draw_circle(p,8.5,COPPER,true,-1.,true)
			c.draw_circle(p,6.,INK,true,-1.,true)
		var a:=Vector2(960.,y)
		c.draw_arc(a+Vector2(0,5),28.,PI,TAU,32,Color("3c282155"),9.,true)
		c.draw_arc(a,28.,PI,TAU,32,Color("70512a"),6.7,true)
		c.draw_arc(a,28.,PI,TAU,32,Color("e7b76e"),4.6,true)
		c.draw_arc(a,29.,PI*1.04,PI*1.61,12,Color("ffefb5"),2.,true)

static func _pages(c)->void:
	if c.turn>=1.:
		_open(c,c.layout,c.spread*2)
		_open(c,c.layout,c.spread*2+1)
	else:
		var t:=smoothstep(.0,1.,c.turn)
		var forward:bool=c.spread>c.previous
		_open(c,c.layout,(c.previous if forward else c.spread)*2)
		_open(c,c.layout,(c.spread if forward else c.previous)*2+1)
		var face:int=int(forward) if t<.5 else int(not forward)
		var leaf:int=(c.previous if t<.5 else c.spread)*2+face
		var bend:=sin(PI*t)
		var width:=maxf(.004,absf(cos(PI*t)))
		var basis:=Transform2D(Vector2(width,(-.043 if face==1 else .043)*bend),Vector2(0.,1.+.032*bend),Vector2.ZERO)
		basis.origin=POINT-basis*POINT
		var plane:Transform2D=c.layout*basis
		var x:=960.-725.*width if face==0 else 960.
		c.draw_rect(Rect2(x-30.*bend,131.,725.*width+60.*bend,810.),Color(.16,.095,.044,bend*.294))
		if width>.019:
			_open(c,plane,leaf,true)
			c.draw_rect(Rect2(235.+725.*face,131.,725.,810.),Color(.28,.143,.075,bend*.24))
	c.draw_set_transform_matrix(c.layout)
	_binding(c)

static func _arrow(c,side:int,enabled:bool)->void:
	var p:=Vector2(82. if side<0 else 1838.,540.)
	var action:int=c.PREV if side<0 else c.NEXT
	var hue:=S.BRASS if enabled and c.hover==action else S.LIGHT
	if enabled:c.hit[action]=Rect2(p-Vector2(51.,89.),Vector2(102.,178.))
	else:hue=Color(S.LIGHT,.244)
	if c.hover==action and enabled:c.draw_circle(p,41.,Color("e5c7851d"),true,-1.,true)
	c.draw_arc(p,41.,0.,TAU,64,Color(hue,hue.a*.33),1.6,true)
	var tip:=p+Vector2(8.*side,0.)
	for dy in [-1.,1.]:S.rule(c,tip,tip+Vector2(-16.*side,16.*dy),hue,3.8)

static func _heading(c)->void:
	S.emblem(c,Vector2(240.,59.),27.)
	S.label(c,"Открытки Лениногорска",Vector2(293.,76.),47,S.LIGHT,680,true)
	var progress:="%d из %d"%[c.owned.size(),c.spots.size()]
	S.label(c,progress,Vector2(1689.,72.),31,GOLD,650,true,0,1.)
	var right:=1662.-S.width(progress,31,650,true)
	for j in c.spots.size():
		var p:=Vector2(right-(c.spots.size()-1-j)*17.,61.)
		S.diamond(c,p,5.4,GOLD if j in c.owned else Color("ffffff3b"))
	for j in c.spreads:
		var selected:bool=j==c.spread
		var key:int=c.TAB-j
		var w:=76. if selected or c.hover==key else 61.
		var r:=Rect2(1704.,218.+j*65.,w,56.)
		var bg:Color=DYE[j%DYE.size()]
		_shadow(c,r,.5)
		c.draw_rect(r,bg.lightened(.11) if selected else bg)
		S.rule(c,r.position+Vector2(4.,2.),Vector2(r.end.x-3.,r.position.y+2.),Color("fff0c144"))
		S.label(c,TITLES[j] if j<TITLES.size() else str(j+1),r.get_center()+Vector2(0.,8.),23,GOLD if selected else MILK,680,true,0,.5)
		c.hit[key]=r

static func _viewer(c)->void:
	var i:int=c.large
	var image:Texture2D=c.pictures.get(i)
	var extent:=image.get_size() if image else Vector2(960.,540.)
	var size:=extent*minf(1480./extent.x,798./extent.y)
	var shade:Rect2=c.layout.affine_inverse()*Rect2(Vector2.ZERO,c.size)
	c.draw_rect(shade,Color("071714cc"))
	var t:=smoothstep(.0,1.,c.slide)
	var centre_:Vector2=POINT+Vector2(c.direction*(1.-t)*115.,-34.+(1.-t)*31.)
	var basis:=Transform2D((1.-t)*-.028,Vector2.ONE*(.93+.07*t),.0,centre_)
	c.draw_set_transform_matrix(c.layout*basis)
	var r:=Rect2(-size*.5-Vector2(27.,27.),size+Vector2(54.,114.))
	_shadow(c,r,3.)
	c.draw_rect(r,MILK)
	var area:=Rect2(-size*.5,size)
	if image:c.draw_texture_rect(image,area,false)
	else:c.draw_rect(area,EDGE)
	c.draw_rect(area,Color("442f1367"),false,1.35,true)
	var y:=r.end.y-31.
	var name:String=c.spots[i].name
	var text:="С прогулки" if i in c.captured else "Из городского архива"
	var pt:=clampi(floori(770.*32./S.width(name,32,635,true)),18,33)
	if size.x<816.:
		S.label(c,name,Vector2(0.,y-13.),mini(pt,26),INK,635,true,0,.5)
		S.label(c,text,Vector2(0.,y+13.),17,FAINT,580,false,0,.5)
	else:
		S.label(c,name,Vector2(r.position.x+43.,y),pt,INK,635,true)
		S.label(c,text,Vector2(r.end.x-104.,y-4.),21,FAINT,560,false,0,1.)
		S.emblem(c,Vector2(r.end.x-62.,y-17.),20.,BRICK)
	c.draw_set_transform_matrix(c.layout)
	c.hit[c.TAP]=basis*r
	var count:="%d из %d"%[c.owned.find(i)+1,c.owned.size()]
	S.label(c,count,Vector2(960.,60.),23,S.LIGHT,625,false,1,.5)

static func _button(c,action:int,key:String,caption:String,p:Vector2)->void:
	var ink:Color=S.BRASS if c.hover==action else S.LIGHT
	var right:=S.hint(c,key,caption,p,ink,21)
	c.hit[action]=Rect2(p-Vector2(8.,24.),Vector2(right-p.x+16.,48.))

static func draw_album(c)->void:
	c.draw_set_transform_matrix(c.layout)
	var y:=1022.
	if c.large>=0:
		_viewer(c)
		_arrow(c,-1,c.owned.size()>1)
		_arrow(c,1,c.owned.size()>1)
		if c.owned.size()>1:S.hint(c,"←  →","Листать",Vector2(253.,y))
		_button(c,c.MAP,"M","На карте",Vector2(842.,y))
		_button(c,c.BACK,"Esc","К альбому",Vector2(1487.,y))
	else:
		_heading(c)
		_pages(c)
		_arrow(c,-1,c.spread>0)
		_arrow(c,1,c.spread<c.spreads-1)
		S.hint(c,"←  ↑  ↓  →","Выбрать",Vector2(224.,y))
		if c.selected in c.owned:
			_button(c,c.selected,"Enter","Рассмотреть",Vector2(594.,y))
			_button(c,c.MAP,"M","На карте",Vector2(1007.,y))
		else:
			_button(c,c.MAP,"Enter","Показать на карте",Vector2(594.,y))
			S.label(c,"На месте нажмите E",Vector2(1007.,y+7.),20,S.BRASS,555)
		_button(c,c.BACK,"Esc","Закрыть",Vector2(1520.,y))
