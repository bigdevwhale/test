extends RefCounted
## Lettering for the city title, the projectionist's box and field work.
## Positions in these helpers are baselines. All the art is vector drawn.
const UI=preload("res://game/ui/skin.gd")
const Crest=preload("res://game/ui/crest.gd")
const BOOK=preload("res://tex/Literata.ttf")
## Graphite and white. BRASS keeps its old name but is a pale grey now; SUN is
## the only bright accent and belongs to goals, routes and limits.
const LIGHT:=Color("f5f6f7")
const BRASS:=Color("d6dade")
const SUN:=Color("f2654a")
const GREEN:=Color("c5d8a4")
const INK:=Color("22262a")
const NIGHT:=Color("16181b")
const PAPER:=Color("fbf0dc")
const PRINT:=Color("9a4a2a")
static var fonts:Dictionary={}

static func type(weight:=550,serif:=false,space:=0)->Font:
	if not serif and space==0:return UI.font(weight)
	var k:=Vector3i(weight,int(serif),space)
	if not fonts.has(k):
		var face:=FontVariation.new()
		face.base_font=BOOK if serif else UI.FAMILY
		face.variation_opentype={0x77676874:weight}
		face.spacing_glyph=space
		fonts[k]=face
	return fonts[k]

static func width(s:String,pt:int,w:=550,serif:=false,space:=0)->float:
	return type(w,serif,space).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x

static func label(c:Control,s:String,p:Vector2,pt:int,col:=LIGHT,w:=550,serif:=false,space:=0,anchor:=0.,shadow:=.0)->void:
	var f:=type(w,serif,space)
	if anchor!=.0:p.x-=anchor*f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	p=p.round()
	if shadow>.0:c.draw_string_outline(f,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color("0e0e0e",shadow*col.a))
	c.draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

static func lines_for(line:String,px:float,pt:int,w:=500,serif:=false)->PackedStringArray:
	var f:=type(w,serif)
	var rows:=PackedStringArray()
	for paragraph in line.split("\n"):
		var text:=""
		for word in paragraph.split(" ",false):
			var next:=text+" "+word if not text.is_empty() else word
			if not text.is_empty() and f.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>px:
				rows.append(text)
				text=word
			else:text=next
		rows.append(text)
	return rows

static func paragraph(c:Control,s:String,p:Vector2,px:float,pt:int,leading:float,col:=LIGHT,w:=500,serif:=false,anchor:=.0)->float:
	for row in lines_for(s,px,pt,w,serif):
		label(c,row,p,pt,col,w,serif,0,anchor)
		p.y+=leading
	return p.y

static func rule(c:Control,a:Vector2,b:Vector2,col:=BRASS,lw:=1.4)->void:
	c.draw_line(a,b,col,lw,true)

static func diamond(c:Control,p:Vector2,r:float,col:=BRASS)->void:
	# One round marker everywhere, like the bolts on an enamel house number.
	c.draw_circle(p,r*.82,col,true,-1.,true)

static var plates:Dictionary={}

static func plate(c:Control,rect:Rect2,fill:Color,radius:=10,edge:=Color.TRANSPARENT,thick:=2)->void:
	var id:=[fill,radius,edge,thick]
	if not plates.has(id):
		# Fades create a new tint each frame. Do not keep all of them.
		if plates.size()>240:plates.clear()
		plates[id]=UI.fill(fill,radius,edge,thick)
	c.draw_style_box(plates[id],rect)

static func outline(rect:Rect2,radius:float)->PackedVector2Array:
	var r:=clampf(radius,.5,minf(rect.size.x,rect.size.y)*.5-.05)
	var path:=PackedVector2Array()
	var steps:=clampi(roundi(r*.24),6,40)
	for k in 4:
		var centre:=Vector2(rect.end.x-r if k in [0,3] else rect.position.x+r,rect.end.y-r if k<2 else rect.position.y+r)
		for i in steps+1:path.append(centre+Vector2.from_angle(PI*.5*(k+i/float(steps)))*r)
	return path

static func tinted(path:PackedVector2Array,a:Color,b:Color,y0:float,y1:float)->PackedColorArray:
	var tones:=PackedColorArray()
	for p in path:tones.append(a.lerp(b,clampf((p.y-y0)/maxf(.1,y1-y0),.0,1.)))
	return tones

static var shades:Dictionary={}

static func cast(c:Control,rect:Rect2,radius:float,alpha:float,spread:=14)->void:
	var id:=Vector3i(roundi(radius),roundi(alpha*20.),spread)
	if id.y<=0:return
	if not shades.has(id):
		if shades.size()>160:shades.clear()
		var box:=StyleBoxFlat.new()
		box.draw_center=false
		box.set_corner_radius_all(id.x)
		box.shadow_color=Color("0b0b0b",id.y/20.)
		box.shadow_size=spread
		box.shadow_offset=Vector2(0,spread*.36)
		shades[id]=box
	c.draw_style_box(shades[id],rect)

## A small solid board. Lamplight falls from above: a brighter upper edge, a
## soft sheen over the first half and a darker lower lip.
static func tin(c:Control,rect:Rect2,top:Color,bottom:Color,radius:=12.,inset:=Color.TRANSPARENT,bolts:=false,shadow:=.42)->void:
	if rect.size.x<4. or rect.size.y<4. or top.a<.004:return
	cast(c,rect,radius,shadow*top.a)
	var path:=outline(rect,radius)
	var y0:=rect.position.y
	var y1:=rect.end.y
	c.draw_polygon(path,tinted(path,top,bottom,y0,y1))
	var half:=Rect2(rect.position+Vector2(2.,2.),Vector2(rect.size.x-4.,rect.size.y*.47))
	if half.size.y>5.:
		var sheen:=outline(half,maxf(1.,radius-2.))
		c.draw_polygon(sheen,tinted(sheen,Color(1.,1.,1.,.07*top.a),Color(1.,1.,1.,.0),half.position.y,half.end.y))
	path.append(path[0])
	c.draw_polyline_colors(path,tinted(path,Color(top.lightened(.42),top.a),Color(bottom.darkened(.38),bottom.a),y0,y1),1.7,true)
	if inset.a>.0:
		var gap:=clampf(rect.size.y*.075,4.,9.)
		var line:=outline(rect.grow(-gap),maxf(2.,radius-gap*.7))
		line.append(line[0])
		c.draw_polyline(line,Color(inset,inset.a*top.a),clampf(rect.size.y*.027,1.5,4.),true)
	if bolts:
		var d:=clampf(rect.size.y*.032,2.4,6.4)
		for side:float in [rect.position.x+rect.size.y*.16,rect.end.x-rect.size.y*.16]:
			var at:=Vector2(side,rect.get_center().y)
			c.draw_circle(at+Vector2(0,d*.4),d*1.12,Color(bottom.darkened(.5),top.a),true,-1.,true)
			c.draw_circle(at,d,Color(Color("cfd8ea"),top.a),true,-1.,true)
			c.draw_circle(at-Vector2(d,d)*.25,d*.42,Color(1.,1.,1.,top.a),true,-1.,true)

static var halo:GradientTexture2D
static var ray:GradientTexture2D

static func ramp(radial:bool)->GradientTexture2D:
	var t:=GradientTexture2D.new()
	t.width=256
	t.height=256 if radial else 4
	var g:=Gradient.new()
	if radial:
		t.fill=GradientTexture2D.FILL_RADIAL
		t.fill_from=Vector2(.5,.5)
		t.fill_to=Vector2(1.,.5)
		g.offsets=PackedFloat32Array([.0,.12,.3,.55,.8,1.])
		g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.66),Color(1,1,1,.31),Color(1,1,1,.105),Color(1,1,1,.022),Color(1,1,1,0)])
	else:
		g.offsets=PackedFloat32Array([.0,.07,.35,.7,1.])
		g.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,.62),Color(1,1,1,.17),Color(1,1,1,0)])
	t.gradient=g
	return t

## Lamplight on the air. An ellipse, soft all the way out.
static func glow(c:Control,at:Vector2,reach:Vector2,col:Color)->void:
	if not halo:halo=ramp(true)
	c.draw_texture_rect(halo,Rect2(at-reach,reach*2.),false,col)

static func beam(c:Control,rect:Rect2,col:Color)->void:
	if not ray:ray=ramp(false)
	c.draw_texture_rect(ray,rect,false,col)

## A cord of warm bulbs between two hooks. They come on one after another.
static func garland(c:Control,a:Vector2,b:Vector2,sag:float,count:int,t:float,lit:=1.,scale:=1.,alpha:=1.)->void:
	var cord:=PackedVector2Array()
	for i in 41:
		var u:=i/40.
		cord.append(a.lerp(b,u)+Vector2(sin(t*.62+u*3.)*2.6*scale*sin(PI*u),4.*u*(1.-u)*(sag+sin(t*.81+a.x*.01)*2.2*scale)))
	c.draw_polyline(cord,Color(Color("161717"),.9*alpha),2.1*scale,true)
	for i in count:
		var u:=(i+.5)/count
		var k:=u*40.
		var hook:=cord[int(k)].lerp(cord[mini(40,int(k)+1)],k-int(k))
		var hang:=Vector2(sin(t*1.13+i*1.9)*1.5*scale,.0)
		var on:=smoothstep(u-.08,u+.05,lit*1.14)*(.93+.07*sin(t*2.3+i*2.7))
		var bulb:=hook+hang+Vector2(0,13.*scale)
		glow(c,bulb,Vector2.ONE*62.*scale,Color(Color("ffab4d"),.52*on*alpha))
		c.draw_line(hook,bulb-Vector2(0,5.*scale),Color(Color("161717"),alpha),4.2*scale,true)
		c.draw_circle(bulb,5.6*scale,Color(Color("8a6040").lerp(Color("ffd890"),on),alpha),true,-1.,true)
		c.draw_circle(bulb,3.*scale,Color(Color("fff6df"),on*alpha),true,-1.,true)

## Letters lit like a window in the evening.
static func lit(c:Control,s:String,p:Vector2,pt:int,col:Color,w:=600,anchor:=.0)->void:
	var f:=type(w,true)
	var span:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	p=(p-Vector2(anchor*span,.0)).round()
	glow(c,p+Vector2(span*.5,-pt*.3),Vector2(span*.68,pt*1.5),Color(Color("aeb1b4"),.2*col.a))
	c.draw_string_outline(f,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,maxi(6,pt/7),Color(Color("181819"),.3*col.a))
	c.draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,maxi(3,pt/22),Color(Color("b8bbbf"),.28*col.a))
	c.draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

static var lettering:Dictionary={}

## Literata for signs and map names. Its own word space closes up at this size.
static func sign_type(weight:=620)->Font:
	if not lettering.has(weight):
		var face:FontVariation=type(weight,true).duplicate()
		face.spacing_space=3
		lettering[weight]=face
	return lettering[weight]

## A plain printed label. The corners are punched like those of a ticket, and
## one thin line runs inside the edge. A radius of half the height gives a disc.
static func ticket_edge(rect:Rect2,notch:float)->PackedVector2Array:
	var path:=PackedVector2Array()
	var corners:=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	for k in 4:
		for i in 9:path.append(corners[k]+Vector2.from_angle(PI*.5*(k+1)-PI*.5*i/8.)*notch)
	return path

static func ticket(c:Control,rect:Rect2,fill:Color,line:Color,alpha:=1.,radius:=7.)->void:
	if rect.size.x<4. or rect.size.y<4. or alpha<.004:return
	var least:=minf(rect.size.x,rect.size.y)
	var disc:=radius>=least*.44
	var notch:=clampf(radius,3.,least*.2)
	cast(c,rect.grow(-2.),radius if disc else 3.,.38*alpha,10)
	var path:=outline(rect,radius) if disc else ticket_edge(rect,notch)
	c.draw_colored_polygon(path,Color(fill,fill.a*alpha))
	path.append(path[0])
	c.draw_polyline(path,Color(fill,fill.a*alpha),1.2,true)
	var inner:=rect.grow(-4.)
	var rim:=outline(inner,maxf(1.,radius-4.)) if disc else ticket_edge(inner,notch)
	rim.append(rim[0])
	c.draw_polyline(rim,Color(line,line.a*alpha),1.3,true)

## The quiet dark label behind instructions. Always a complete shape.
static func board(c:Control,rect:Rect2,alpha:=1.,radius:=7.)->void:
	ticket(c,rect,Color("1c1f23e0"),Color(LIGHT,.2),alpha,radius)

## A pen line that does not quite keep to the ruler.
static func pen(c:Control,a:Vector2,b:Vector2,col:=INK,w:=1.6,seed_:=.0)->void:
	var span:=a.distance_to(b)
	var side:=a.direction_to(b).orthogonal()
	var line:=PackedVector2Array()
	var n:=maxi(2,ceili(span/11.))
	for i in n+1:
		var s:=span*i/n
		line.append(a.lerp(b,i/float(n))+side*(sin(s*.031+seed_)*.8+sin(s*.113+seed_*1.7)*.45))
	c.draw_polyline(line,col,w,true)

## Felt-tip over printed words, in three uneven passes.
static func marker(c:Control,rect:Rect2,col:Color,seed_:=.0)->void:
	var h:=rect.size.y/2.6
	for i in 3:
		var y:=rect.position.y+i*h*.8
		var a:=sin(seed_+i*2.1)*7.
		var b:=sin(seed_*1.3+i*3.7)*9.
		c.draw_colored_polygon(PackedVector2Array([Vector2(rect.position.x+a+4.,y),Vector2(rect.end.x+b+5.,y-1.5),
			Vector2(rect.end.x+b,y+h),Vector2(rect.position.x+a,y+h+1.5)]),col)

## A key you could press: a bright top standing on a darker skirt.
static func cap(c:Control,rect:Rect2,col:Color,text:String,pt:int)->void:
	var lum:=col.get_luminance()
	var a:=pow(col.a,.55)
	var top:=Color("f7faff")
	var bottom:=Color("dadee2")
	var skirt:=Color("787a7c")
	var ink:=INK
	if lum<.36:
		top=col.lightened(.2)
		bottom=col.lightened(.03)
		skirt=col.darkened(.45)
		ink=LIGHT
	elif col.s>.28:
		top=col.lightened(.24)
		bottom=col
		skirt=col.darkened(.36)
	var r:=minf(8.,rect.size.y*.26)
	var face:=Rect2(rect.position,rect.size-Vector2(0,3.))
	cast(c,rect,r,.36*a,5)
	c.draw_colored_polygon(outline(Rect2(rect.position+Vector2(0,3.),face.size),r),Color(skirt,a))
	var path:=outline(face,r)
	c.draw_polygon(path,tinted(path,Color(top,a),Color(bottom,a),face.position.y,face.end.y))
	path.append(path[0])
	c.draw_polyline(path,Color(top.lightened(.3),a),1.2,true)
	label(c,text,face.get_center()+Vector2(0,pt*.36),pt,Color(ink,a),720,false,0,.5)

static func keycap(c:Control,key:String,p:Vector2,col:=LIGHT,pt:=20,_back:=Color.TRANSPARENT)->float:
	var span:=maxf(34.,width(key,pt,720)+20.)
	var rect:=Rect2(p.x,p.y-17.,span,35.)
	cap(c,rect,col,key,pt)
	return rect.end.x

static func hint(c:Control,key:String,caption:String,p:Vector2,col:=LIGHT,pt:=21)->float:
	p.x=keycap(c,key,p,col,pt-2)+12.
	label(c,caption,p+Vector2(0,pt*.36),pt,col,550)
	return p.x+width(caption,pt)

static func emblem(c:Control,p:Vector2,r:float,col:=BRASS)->void:
	Crest.draw(c,"monument",p,r*2.3,col)

static func reel(c:Control,p:Vector2,r:float,col:=BRASS,rot:=.0)->void:
	# A pressed steel spool. The holes are real holes; the sheen stays put
	# while the spool turns under it.
	var hub:=r*.085
	var hole:=r*.225
	var ring:=r*.565
	for i in 10:
		var hole_at:=rot+floorf((i+1)*.5)*TAU/5.
		var web:=rot+(floorf(i*.5)+.5)*TAU/5.
		var shape:=PackedVector2Array()
		for k in 7:shape.append(Vector2.from_angle(lerpf(web,hole_at,k/6.))*r)
		var axis:=Vector2.from_angle(hole_at)
		var turn_:=signf(web-hole_at)
		for k in 9:shape.append(axis*ring+axis.rotated(turn_*PI*k/8.)*hole)
		for k in 4:shape.append(Vector2.from_angle(lerpf(hole_at,web,k/3.))*hub)
		var tones:=PackedColorArray()
		for j in shape.size():
			var sheen:=.5+.5*cos(2.*(shape[j].angle()+.9))
			tones.append(Color(col.darkened(.34*(1.-sheen)),col.a))
			shape[j]+=p
		c.draw_polygon(shape,tones)
	for i in 5:c.draw_arc(p+Vector2.from_angle(rot+i*TAU/5.)*ring,hole,.0,TAU,28,Color(col.darkened(.3),col.a*.8),1.1,true)
	c.draw_arc(p,r,.0,TAU,72,col,1.3,true)
	if r>20.:c.draw_arc(p,r*.89,.0,TAU,72,Color(col.darkened(.55),col.a*.7),1.1,true)
	c.draw_arc(p,hub,.0,TAU,20,Color(col.darkened(.3),col.a*.8),1.1,true)

static func code(e:InputEvent)->int:
	if e is InputEventKey and e.pressed and not e.echo:return e.physical_keycode if e.physical_keycode else e.keycode
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A:return KEY_ENTER
			JOY_BUTTON_B:return KEY_ESCAPE
			JOY_BUTTON_X:return KEY_X
			JOY_BUTTON_Y:return KEY_I
			JOY_BUTTON_DPAD_UP:return KEY_UP
			JOY_BUTTON_DPAD_DOWN:return KEY_DOWN
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER:return KEY_LEFT
			JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER:return KEY_RIGHT
			JOY_BUTTON_START:return KEY_ESCAPE
	return KEY_NONE

static func screen(g,kind:String,view:Control,shade:float=.0,light:float=.0)->void:
	g.pause(true)
	var sheet:Control=g.hud.open(kind)
	var dim:ColorRect=sheet.get_child(0)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dim.color=Color.WHITE if shade>.0 else Color.TRANSPARENT
	if shade>.0:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://game/sh/dusk.gdshader")
		mat.set_shader_parameter("strength",shade)
		mat.set_shader_parameter("sidelight",light)
		dim.material=mat
	sheet.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
