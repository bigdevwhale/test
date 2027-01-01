extends RefCounted
## Lettering, keys and buttons shared by the loading shot and the menus.
const WIDTH:=882.
const HEIGHT:=207.
static func city(c:Control,p:Vector2,w:float,paper:Color,_accent:Color)->void:
	var pt:=roundi(100.*w/S.type(620,true).get_string_size("Лениногорск",HORIZONTAL_ALIGNMENT_LEFT,-1,100).x)
	S.lit(c,"Лениногорск",p+Vector2(.0,w*HEIGHT/WIDTH*.76),pt,paper,620)

const S=preload("res://game/ui/summer.gd")
static func swash(c:Control,rect:Rect2,tint:Color,amount:=1.)->void:
	# A plain plate slides out behind the words. The callers still pass the
	# full reach of the old brush, so take its loose ends off here.
	if amount<=.0:return
	var area:=rect.grow_individual(-18.,-minf(9.,rect.size.y*.1),-18.,-minf(9.,rect.size.y*.1))
	area.size.x=maxf(area.size.y,area.size.x*amount)
	var alpha:=tint.a*smoothstep(.0,.25,amount)
	S.tin(c,area,Color(tint.lightened(.17),alpha),Color(tint.darkened(.07),alpha),minf(12.,area.size.y*.25),Color.TRANSPARENT,false,.34)

static func key(c:Control,letter:String,p:Vector2,colour:Color,pt:=20,button:=false,cap:=35.)->float:
	var span:=maxf(35.,S.width(letter,pt,670)+20.)
	var area:=Rect2(p.x,p.y-cap*.5,span,cap)
	if button and letter.length()==1:
		c.draw_circle(area.get_center(),cap*.485,Color(colour,colour.a*.19),true,-1.,true)
		c.draw_arc(area.get_center(),cap*.485,.0,TAU,48,colour,1.8,true)
	else:
		S.cap(c,area,colour,letter,pt)
		return area.end.x
	S.label(c,letter,area.get_center()+Vector2(0,pt*.36),pt,colour,670,false,0,.5)
	return area.end.x

static func heading(c:Control,p:Vector2)->void:
	var spot:=p+Vector2(21.,13.)
	S.emblem(c,spot,21.,S.BRASS)
	S.label(c,"ТАТАРСТАН",p+Vector2(62.,21.),22,S.BRASS,640,false,6)
	city(c,p+Vector2(-3.,56.),690.,S.LIGHT,S.BRASS)

static func waves(c:Control,p:Vector2,hue:Color,elapsed:float)->void:
	# The lighthouse of the lower pond, standing in moving water.
	var o:=p+Vector2(18.,-11.)
	S.Crest.draw(c,"lighthouse",o,60.,hue)
	S.Crest.draw(c,"wave",o+Vector2(1.6*sin(elapsed*.9),23.),48.,hue)
	S.Crest.draw(c,"wave",o+Vector2(3.-1.8*sin(elapsed*.7+.8),29.5),33.,Color(hue,hue.a*.6))

static func print_on(c:Control)->void:
	c.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

const Ink=preload("res://game/ui/driving_ink.gd")
static var pad:=false

static func device(e:InputEvent)->void:
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value)>.46:
		pad=true
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventMouseMotion and e.relative.length_squared()>6.:
		pad=false

static func press(c:Control,letter:String,at:Vector2,button:bool,pt:=20)->void:
	var span:=maxf(36.,S.width(letter,pt,670)+20.)
	if button and letter.length()==1:
		c.draw_circle(at,18.,S.BRASS,true,-1.,true)
		c.draw_arc(at,21.,.0,TAU,48,Color(S.LIGHT,.58),1.3,true)
	else:
		var step:=Vector2(span*.5,18.)
		var corner:=Rect2(at-step,step*2.)
		S.cap(c,corner,S.LIGHT,letter,pt)
		return
	S.label(c,letter,at+Vector2(0,pt*.36),pt,S.INK,720,false,0,.5)

static func action(c:Control,prompt:String,p:Vector2,gamepad:bool)->void:
	var button:="A" if gamepad else "E"
	var span:=S.width(prompt,27,620)
	var wide:=span+90.
	S.board(c,Rect2(p.x-wide*.5,p.y-33.,wide,66.))
	press(c,button,p+Vector2(35.-wide*.5,.0),gamepad,23)
	S.label(c,prompt,p+Vector2(67.-wide*.5,9.5),27,S.LIGHT,620)

static func carried_letter(c:Control)->Control:
	# Caption previews also run in a plain Control with no city attached.
	var layer:=c.get_parent().get_parent() if c.get_parent() else null
	var g=layer.get("main") if layer is CanvasLayer else null
	var story=g.get("cinema") if g else null
	return story.get("post") if story else null

static func reading(letter:Control)->bool:
	return is_instance_valid(letter) and (letter.open or letter.amount>.05)

static var falloff:Dictionary={}

static func vignette(c:Control,area:Rect2,top:bool,opacity:float)->void:
	# Quiet the whole edge, especially on snow. No dark island behind a
	# single short subtitle when the rest of the landscape is white.
	if not falloff.has(top):
		var shade:=GradientTexture2D.new()
		shade.width=4
		shade.height=256
		shade.fill_from=Vector2(.0,.0 if top else 1.)
		shade.fill_to=Vector2(.0,1. if top else .0)
		var tones:=Gradient.new()
		tones.offsets=PackedFloat32Array([.0,.38,.53,.74,.9,1.])
		tones.colors=PackedColorArray([Ink.DARK,Color(Ink.DARK,.97),Color(Ink.DARK,.91),
			Color(Ink.DARK,.59),Color(Ink.DARK,.123),Color(Ink.DARK,.0)])
		shade.gradient=tones
		falloff[top]=shade
	c.draw_texture_rect(falloff[top],area,false,Color(Color.WHITE,opacity))
