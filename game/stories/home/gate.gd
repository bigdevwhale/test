extends RefCounted
## Plate and sprocket geometry for the two gates of a hand synchroniser.
const H=preload("res://game/ui/summer.gd")
const Roll=preload("res://game/stories/home/duplex.gd")
const PITCH:=12.
const AMBER:=Color("ffb566")
const CHALK:=Color("efeddb")
const OLIVE:=Color("9dd5ba")
const BLACK:=Color("0b1213")
const LINES:=["Я хотела крикнуть тебе вдогонку. Он взял меня за рукав.",
	"«Лид, не зови. Она обернётся, а я её не отпущу»."]
const OPTIONS:=["Семь секунд только для мамы","Оставить оба кадра в фильме"]

static func scratches(c,p:Vector2,move:float,col:Color,under:bool)->void:
	var x0:=p.x-634.
	var sign_:=-1. if under else 1.
	c.draw_rect(Rect2(x0,p.y-32.,1268.,64.),Color("1b2926"))
	for i in range(-54,55):
		var x:float=p.x+i*PITCH+fposmod(move,1.)*PITCH
		if x<x0 or x>p.x+634.:continue
		var thick:=i%4==0
		var length:=11. if thick else 6.
		H.rule(c,Vector2(x,p.y+17.*sign_),Vector2(x,p.y+sign_*(17.-length)),Color(col,.38 if thick else .176),1.3)
		c.draw_rect(Rect2(x-2,p.y-24.*sign_-2,5,4),Color(BLACK,.82))
	for i in 3:
		var x:float=p.x+(Roll.BEATS[i]-41.+move)*PITCH
		for delta in range(-4,5):
			var val:float=exp(-absf(delta)*.64)*(13.+4.*sin(4.2*delta+i*7.))
			var a:=Vector2(x+delta*3.41,p.y)
			H.rule(c,a+Vector2(.0,val*1.29),a-Vector2(1.,val*1.26),col,2.1)
		H.diamond(c,Vector2(x,p.y+24.*sign_),4.7,col)
	c.draw_rect(Rect2(x0-1,p.y-32.,1270.,64.),Color(CHALK,.135),false,1.15,true)

static func pair(c,o:Vector2,size_:float,time:float,hold:bool)->void:
	var dy:=maxf(.0,7.-time)
	var u:=smoothstep(.0,.63,time)
	for side in 2:
		var box:=Rect2(Vector2(o.x+(side-.5)*(size_+19.)-size_*.5,o.y-size_*.5),Vector2.ONE*size_)
		c.draw_rect(box.grow(10.),BLACK)
		var col:=Color("fff3dc")
		if hold and side==1:col=Color(.4,.36,.33)
		if side==0 and hold and c.reference:
			c.draw_texture_rect(c.reference,box,false,col)
		else:c.shot.show(c,side,box,col)
		c.draw_rect(box,Color(CHALK,.41),false,1.34,true)
		var head:=box.position+Vector2(17.,36.)
		c.draw_rect(Rect2(head-Vector2(4.,25.),Vector2(95.,34.)),Color(BLACK,.61))
		H.label(c,"А    УЛИЦА" if side==0 else "Б    ОКНО",head+Vector2(7,-2),15,CHALK,720,false,1)
		var outer:float=box.position.x-32. if side==0 else box.end.x+32.
		for k in 20:
			var y:=box.position.y+fposmod(k*.05+time*.41,1.)*size_
			c.draw_rect(Rect2(outer-10.,y,19.,10.),Color(CHALK,.4))
	if hold:return
	for beat in Roll.BEATS:
		var pulse:=maxf(.0,1.-absf(time*Roll.FPS-beat)/2.3)
		var mark:=Vector2(o.x+(beat-41)*7.,o.y+size_*.5+49.)
		H.diamond(c,mark,5.+8.*pulse,Color(AMBER,.54+.46*pulse))
	if dy>.0:
		var x:=o.x-467.
		var y:=o.y+size_*.5+89.
		H.rule(c,Vector2(x,y),Vector2(x+934.,y),Color(CHALK,.32),2.)
		H.rule(c,Vector2(x,y),Vector2(x+934.*time/7.,y),AMBER,2.9)
		H.diamond(c,Vector2(x+934.*time/7.,y),5.2,AMBER)
		H.label(c,"%02d"%ceili(dy),Vector2(x-48,y+9.),24,Color(AMBER,u),620,false,2,.5)

static func draw(c)->void:
	var o:Vector2=c.size*.5
	var align:bool=c.phase==c.Phase.ALIGN
	var choosing:bool=c.phase==c.Phase.CUT
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("04171652"))
	var motion:float=(c.offset/21. if align else -c.elapsed*2.7)
	for side:int in [-1,1]:
		var axis:Vector2=o+Vector2(side*(o.x-24.),-68.)
		c.draw_circle(axis+Vector2(8,15),187.,Color("030e0ebc"),true,-1,true)
		c.draw_circle(axis,187.,Color("253335"),true,-1,true)
		c.draw_arc(axis,179.,.0,TAU,92,Color("be95685c"),9.,true)
		c.draw_circle(axis,154.,Color("1a1917"),true,-1,true)
		for ring in range(69,151,7):c.draw_arc(axis,ring,.0,TAU,88,Color("64534454"),1.7,true)
		H.reel(c,axis,184.,Color("a28157db"),motion+side*.31)
		c.draw_circle(axis,17.,Color("0b1415"),true,-1,true)
		c.draw_circle(axis,9.,Color("a99375"),true,-1,true)
		c.draw_arc(axis,188.,3.84,5.51,36,Color("f8ce958b"),3.1,true)
		H.rule(c,axis+Vector2(-10.,-1.),axis+Vector2(10.,1.),BLACK,2.1)
	var width:=minf(c.size.x*.87,1624.)
	var top:=o-Vector2(width*.5,451.)
	H.label(c,"АВГУСТ   /   27 VIII 1996",top,19,AMBER,710,false,4)
	H.label(c,"Прервать" if c.manager.outside else "К плёнкам",Vector2(o.x+width*.5-69.,top.y),21,CHALK,570,false,0,1.)
	H.keycap(c,"B" if c.pad else "Esc",Vector2(o.x+width*.5-48.,top.y-8.),CHALK,18)
	if align:
		H.label(c,"Семь секунд",o-Vector2(0,395.),64,CHALK,570,true,-1,.5)
		pair(c,o-Vector2(0,107.),467.,.0,true)
		var half:=o+Vector2(0,248.)
		var tone:=OLIVE if absf(c.offset)<1.4 else AMBER
		H.label(c,"А",half-Vector2(674.,26.),24,CHALK,645)
		H.label(c,"Б",half+Vector2(-674.,43.),24,tone,645)
		scratches(c,half-Vector2(0,34.),.0,CHALK,false)
		scratches(c,half+Vector2(0,34.),c.offset,tone,true)
		var label:="Совместите три удара на обеих лентах."
		if c.tried:label="Сдвиньте нижнюю ленту "+("влево." if c.offset>.0 else "вправо.")
		H.label(c,label,o+Vector2(0,377.),31,CHALK,560,true,0,.5)
		var line:=o+Vector2(-574.,456.)
		var next:=H.hint(c,"X" if c.pad else "R","Послушать",line,CHALK,21)+74.
		next=H.hint(c,"← →","Двигать ленту",Vector2(next,line.y),CHALK,21)+74.
		H.hint(c,"A" if c.pad else "Пробел","Удерживать для совмещения",Vector2(next,line.y),AMBER,21)
		return
	if not choosing:
		pair(c,o-Vector2(0,51.),759.,c.elapsed,false)
		return
	var ease:=smoothstep(.0,.52,c.latch)
	pair(c,o-Vector2(0,182.),464.,7.,false)
	var note:=o+Vector2(-663.,121.+70.*(1.-ease))
	c.draw_set_transform(note,-.012)
	c.draw_rect(Rect2(7,8,1326,196),BLACK)
	c.draw_rect(Rect2(.0,.0,1326,196),H.PAPER)
	H.label(c,"НИНЕ   /   КАРАНДАШОМ НА КОРОБКЕ",Vector2(43.,42.),18,H.PRINT,725,false,4)
	H.label(c,LINES[0],Vector2(42.,94.),31,H.INK,485,true)
	H.label(c,LINES[1],Vector2(42.,151.),35,H.INK,635,true)
	H.label(c,"Лида",Vector2(1277.,158.),27,H.PRINT,635,true,0,1.)
	c.draw_set_transform(Vector2.ZERO)
	if ease<.91:return
	for i in 2:
		var box:Rect2=c.hits[i]
		var current:bool=c.selected==i
		var col:=H.INK if current else H.PAPER
		c.draw_rect(box,AMBER if current else BLACK)
		c.draw_rect(box,AMBER if current else Color(CHALK,.56),false,1.6,true)
		H.keycap(c,("A" if current else "→") if c.pad else str(i+1),box.position+Vector2(25,40),col,20)
		H.label(c,OPTIONS[i],box.position+Vector2(90,50),27,col,630)
	H.hint(c,"X" if c.pad else "R","Прокрутить ещё раз",o+Vector2(-148.,488.),CHALK,21)
