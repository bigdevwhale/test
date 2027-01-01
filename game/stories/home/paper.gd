extends RefCounted
## Letterpress, perforations and folds drawn at the UI scale. The street is
## always visible to the right, even on a narrow display or from a car.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Story=preload("res://game/stories/home/legacy.gd")
const PEN:=Color("2e3b4c")
const SEAL:=Color("94371c")
const STOCK:=Color("f4e3bf")
const MOSS:=Color("1a503f")
const BOARD:=Color("2f1d17")

static func ticket(c:Control,w:float,h:float,stub:float)->void:
	var area:=Rect2(.0,.0,w,h)
	for i in 4:
		var margin:=float(i)*3.
		c.draw_rect(Rect2(7.+margin,11.+margin,w+1.,h+3.),Color("05091337"))
	c.draw_rect(area,STOCK)
	c.draw_rect(area.grow(-9.),Color(SEAL,.56),false,1.3,true)
	c.draw_rect(area.grow(-14.),Color(SEAL,.3),false,1.4,true)
	c.draw_rect(Rect2(w-stub,14.,stub-14.,h-28.),Color("d89b5132"))
	for k in range(1,int(h/9.)):c.draw_circle(Vector2(w-stub,k*9),2.1,Color(SEAL,.42),true,-1,true)
	for k in range(3,int(w-4),15):
		c.draw_circle(Vector2(k,.0),3.1,Color(BOARD,.91),true,-1,true)
		c.draw_circle(Vector2(k,h),3.1,Color(BOARD,.91),true,-1,true)
	for side:float in [.0,h]:c.draw_circle(Vector2(w-stub,side),7.4,BOARD,true,-1,true)
	var centre:=Vector2(w-stub*.5-7.,h*.5)
	S.label(c,"МЕСТО",centre-Vector2(0,40),16,SEAL,710,false,2,.5)
	S.label(c,"43",centre+Vector2(0,18),53,SEAL,715,true,-1,.5)
	S.label(c,"8 мм",centre+Vector2(0,51),18,SEAL,645,false,1,.5)
	for k in 5:
		var u:float=float(k-2)
		var a:=Vector2(206.+u*2.7,.0)
		var b:=Vector2(a.x+2.5,h)
		S.rule(c,a,b,Color(Color.WHITE if k<2 else SEAL,.052 if k!=2 else .025),3.)

static func photo(c,at:Vector2,angle:float,span:float)->void:
	if not c.photo:return
	c.draw_set_transform(at,angle,Vector2.ONE*span/244.)
	c.draw_rect(Rect2(7.,10.,244.,282.),Color(BOARD,.38))
	c.draw_rect(Rect2(.0,.0,244.,282.),S.PAPER)
	c.draw_rect(Rect2(9.,10.,226.,226.),PEN)
	c.draw_texture_rect(c.photo,Rect2(10.,11.,224.,224.),false,Color("fff1d9"))
	S.label(c,"27 августа",Vector2(151.,262.),18,SEAL,565,true,0,.5)
	c.draw_set_transform(Vector2.ZERO)

static func fragment(c,u:float)->void:
	var s:=Vector2(636.,238.)
	var p:=Vector2(50.,c.size.y-s.y-52.-c.lift)
	p+=Vector2(-895.*(1.-u),18.*(1.-u))
	if c.invitation:photo(c,p+Vector2(596.,-40.),.091+sin(c.time)*.006,201.)
	c.draw_set_transform(p,lerpf(-.112,-.023,u)+sin(c.time*1.22)*.002)
	ticket(c,s.x,s.y,118.)
	S.label(c,c.author.to_upper(),Vector2(37,48),18,SEAL,750,false,3)
	var pt:=23
	while pt>18 and S.lines_for(c.notification,460.,pt,540,true).size()>4:pt-=1
	S.paragraph(c,c.notification,Vector2(36.,83.),459.,pt,pt*1.303,PEN,540,true)
	S.hint(c,"←" if c.pad else "N",c.foot,Vector2(37.,198.),SEAL,19)
	if c.can_follow and not c.pad:S.hint(c,"Enter","К цели",Vector2(337.,198.),MOSS,19)
	c.draw_set_transform(Vector2.ZERO)

static func held(c,u:float)->void:
	var j=c.d.journal
	var t:=float(Time.get_ticks_msec())*.001
	var point:=Vector2(60.,(c.size.y-1080.)*.5+106.)
	point+=Vector2(-1032.*(1.-u),107.*(1.-u)+2.*sin(t*1.93))
	var angle:=lerpf(-.168,-.018,u)+.0023*sin(t*.96)
	Ink.shade(c,point+Vector2(337.,468.),Vector2(629.,813.),u*.53)
	var corner:=point+Vector2(695.,-17.).rotated(angle)
	photo(c,corner,angle+.121,239.)
	c.draw_set_transform(point+Vector2(7.,11.),angle+.019)
	c.draw_rect(Rect2(.0,.0,711.,861.),Color("c19669"))
	c.draw_set_transform(point,angle)
	var frame:=Rect2(0.,0.,711.,868.)
	c.draw_rect(Rect2(5.,9.,712.,871.),Color(BOARD,.43))
	c.draw_rect(frame,S.PAPER)
	c.draw_rect(Rect2(.0,.0,707.,322.),STOCK)
	c.draw_rect(Rect2(21.,20.,669.,279.),Color(SEAL,.45),false,1.25,true)
	var room:bool=j.unlocked()
	S.label(c,"ИЗ КАЗАНИ     /     ЛИЧНО",Vector2(43.,56.),18,SEAL,715,false,4)
	S.label(c,Story.NAME,Vector2(41.,112.),43,PEN,655,true,-1)
	c.draw_circle(Vector2(617.,83.),49.,Color(SEAL,.72),false,2.,true)
	c.draw_circle(Vector2(617.,83.),44.,Color(SEAL,.57),false,1.4,true)
	S.label(c,"27 VIII",Vector2(617.,81.),17,SEAL,725,false,1,.5)
	S.label(c,"1996",Vector2(617.,104.),19,SEAL,715,false,2,.5)
	for k in 4:S.rule(c,Vector2(41.,165.+k*32.),Vector2(661.,165.+k*32.),Color(PEN,.115),1.)
	if j.watched and j.cut in [0,1]:
		S.paragraph(c,Story.LAST if j.developed else Story.LATE[j.cut],Vector2(43.,157.),612.,22,31.,PEN,515,true)
	else:
		var notice:=Story.NOTE.replace("\n\n","\n")
		var pt:=24
		while pt>18 and S.lines_for(notice,610.,pt,510,true).size()>4:pt-=1
		S.paragraph(c,notice,Vector2(43.,157.),610.,pt,32.,PEN,510,true)
	S.label(c,"Мама",Vector2(652.,287.),24,SEAL,640,true,0,1.)
	for k in range(0,711,18):
		c.draw_rect(Rect2(k,317.,11.,2.),Color(SEAL,.33))
	S.label(c,"Кто есть кто" if c.reverse else "Четыре адреса",Vector2(42.,363.),26,PEN,665,true)
	S.hint(c,"RB" if c.pad else "Пробел","Адреса" if c.reverse else "Кто есть кто",Vector2(292.,354.),SEAL,19)
	S.label(c,"%d ИЗ 4"%j.found(),Vector2(662.,359.),17,SEAL,775,false,2,1.)
	var p:=Town.v2(c.d.host.walker.position)
	if c.reverse:who(c)
	for i in range(0 if c.reverse else 4):
		var id:String=c.IDS[i]
		var row:=Vector2(36.,381.+i*80.)
		var current:bool=c.cursor==i
		var place:Dictionary=c.d.location(id)
		var done:bool=j.at(id)==j.DONE
		if current:
			c.draw_rect(Rect2(row,Vector2(636.,78.)),Color("d7c089") if not done else Color("c7d6b3"))
		if done:S.diamond(c,row+Vector2(31.,39.),10.,MOSS)
		else:S.keycap(c,str(i+1) if not c.pad else ("A" if current else "·"),row+Vector2(11.,39.),Color("5d3a2b"),19)
		var title:String=Story.NAMES[id] if j.at(id)==0 or done else place.name
		var where:String=Story.PIECES[id] if done else Story.PLACES[id] if j.at(id)==0 else "Продолжить поиски"
		S.label(c,title,row+Vector2(70.,33.),25,PEN if not done else MOSS,635,true)
		S.label(c,where,row+Vector2(71.,61.),20,SEAL if not done else MOSS,535)
		if not done:
			var dist:String=Ink.distance(c.remaining(id,p))
			S.label(c,dist,row+Vector2(617.,46.),20,PEN,690,false,0,1.)
		elif current and c.quiver>.0:
			S.label(c,"Снято",row+Vector2(617.,46.),18,MOSS,680,false,0,1.)
		S.rule(c,row+Vector2(1.,78.),row+Vector2(635.,78.),Color(PEN,.27))
	if c.reverse:pass
	elif room:
		if c.cursor==4:c.draw_rect(Rect2(36.,704.,636.,66.),Color("d7c089"))
		S.hint(c,"5" if not c.pad else "A","К окну деда" if j.epilogue() else "К проектору на причале",Vector2(48.,737.),PEN,22)
		if j.knocked:S.hint(c,"Z" if not c.pad else "Y","Снимки",Vector2(481.,737.),SEAL,20)
	else:
		S.label(c,"Пятый адрес появится, когда сойдутся четыре.",Vector2(45.,748.),22,PEN,490,true)
	c.draw_rect(Rect2(0.,787.,711.,81.),BOARD)
	var at:=Vector2(29.,827.)
	var button:="A" if c.pad else "Enter"
	var collecting:bool=c.cursor==4 or j.at(c.IDS[c.cursor])!=j.DONE
	if collecting:S.hint(c,button,"Показать путь",at,S.BRASS,20)
	else:S.hint(c,"↑ ↓" if c.pad else "Tab","Выбрать адрес",at,S.LIGHT,20)
	if not c.pad and (j.active!="" or j.pier):S.hint(c,"⌫","Скрыть путь",at+Vector2(270.,0.),S.LIGHT,19)
	elif c.pad:S.hint(c,"↑ ↓","Адрес",at+Vector2(297.,0.),S.LIGHT,19)
	else:S.hint(c,"I","Плёнки",at+Vector2(298.,0.),S.LIGHT,19)
	S.hint(c,"B" if c.pad else "N","Сложить",at+Vector2(506.,0.),S.LIGHT,20)
	c.draw_set_transform(Vector2.ZERO)

static func who(c)->void:
	for i in Story.WHO.size():
		var y:=391.+i*56.
		S.label(c,Story.WHO[i][0],Vector2(43.,y+36.),23,PEN,635,true)
		S.label(c,Story.WHO[i][1],Vector2(276.,y+35.),18,SEAL,535)
		S.rule(c,Vector2(37.,y+55.),Vector2(671.,y+55.),Color(PEN,.2))
