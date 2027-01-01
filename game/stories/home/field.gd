extends RefCounted
## The actual paper from the archive, held at arm's length. Its buttons work
## with the captured pointer. Looking around and walking remain available.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const P=preload("res://game/stories/program.gd")
const Art=preload("res://game/ui/stills.gd")
const LEFT:=67.
const WIDTH:=748.
const LOW:=.735
const TONES:=[Color("ffd19d"),Color("ade6d6"),Color("ffdc86"),Color("ffbf9b")]

static func pose(c)->void:
	var p:=Vector2(LEFT,c.size.y-814.)
	var u:=smoothstep(.0,.335,c.exposure)
	var tilt:float=[-.021,.016,-.016,.021][c.number]
	c.paper.scale=Vector2.ONE*LOW
	c.paper.position=p+Vector2(-56.,181.)*(1.-u)+Vector2(1.7*sin(1.92*c.age),2.33*sin(c.age*2.473))
	c.paper.rotation=tilt+(1.-u)*-.117+.0027*sin(1.22*c.age)
	c.areas.clear()
	var w:float=(WIDTH-14.*(c.choices.size()-1))/c.choices.size()
	for i in c.choices.size():c.areas.append(Rect2(p.x+i*(w+14.),c.size.y-176.,w,66.))
	c.queue_redraw()

static func paint(c)->void:
	var p:Vector2=c.paper.position
	var tint:Color=TONES[c.number]
	var story:Dictionary=P.CAST[c.id]
	var item:int=c.pages[c.page]
	var portrait:=item>=5
	var pic:Texture2D=c.photos.photograph(c.number) if portrait else c.stills.still(c.id)
	Ink.shade(c,Vector2(402.,c.size.y-470.),Vector2(858.,792.),.69)
	Ink.shade(c,p+Vector2(217.,-74.),Vector2(481.,187.),.82)
	S.label(c,"АВГУСТ   /   "+story.place.to_upper(),p+Vector2(9,-95),18,tint,718,false,2,.0,.58)
	var pt:=36 if S.width(story.name,36,618,false)<463. else 30
	S.label(c,story.name,p+Vector2(6,-41),pt,S.LIGHT,618,false,-1,.0,.53)
	c.draw_set_transform(p+Vector2(603.,-45.),-.128+.008*sin(.77*c.age))
	c.draw_rect(Rect2(-126,-115,283,224),Color(S.NIGHT,.55))
	c.draw_rect(Rect2(-132,-123,283,224),S.PAPER)
	Art.frame(c,pic,Rect2(-119,-110,257,163),Color("fff1d9"),Vector2(.5,.32))
	c.draw_set_transform(Vector2.ZERO)
	var y:float=c.size.y-230.
	Ink.shade(c,Vector2(391.,y+44.),Vector2(794.,248.),.88)
	var font:=25
	while font>19 and S.width(c.caption,font,595)>WIDTH-14.:font-=1
	S.label(c,c.caption,Vector2(LEFT+4.,y+5.),font,S.LIGHT,595,false,0,.0,.63)
	for i in c.areas.size():
		var box:Rect2=c.areas[i]
		var current:bool=i==c.cursor
		var text:=S.INK if current else S.LIGHT
		var hotkey:="E" if c.areas.size()==1 else str(i+1)
		if c.cinema.pad:hotkey="A" if current else "→"
		c.draw_rect(box,tint if current else Color("291e1ae5"))
		c.draw_rect(box,Color(tint,.81),false,1.42,true)
		var k:=S.keycap(c,hotkey,box.position+Vector2(17,33),text,19)
		var pts:=24
		while pts>18 and S.width(c.choices[i],pts,620)>box.size.x-76.:pts-=1
		S.label(c,c.choices[i],Vector2(k+12.,box.position.y+41.),pts,text,620)
	var n:=S.hint(c,"B" if c.cinema.pad else "Esc","Убрать",Vector2(LEFT,y+169.),S.LIGHT,21)+54.
	if portrait:n=S.hint(c,"X" if c.cinema.pad else "F","Снимок",Vector2(n,y+169.),tint,21)+48.
	if c.areas.size()>1:S.hint(c,"← →" if c.cinema.pad else "Tab","Выбрать",Vector2(n,y+169.),S.LIGHT,21)

static func input(c,e:InputEvent)->bool:
	if c.viewing:return false
	if e is InputEventMouseMotion:return true
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			c.cinema.cancel()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			c.cursor=posmod(c.cursor+1,c.choices.size())
		elif e.button_index==MOUSE_BUTTON_LEFT:c.pick(c.cursor)
		return true
	var k:=S.code(e)
	if not c.cinema.pad and k in [KEY_A,KEY_D,KEY_S,KEY_W,KEY_RIGHT,KEY_LEFT,KEY_UP,KEY_DOWN]:return true
	return false
