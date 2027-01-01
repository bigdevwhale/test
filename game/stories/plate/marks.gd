extends Control
## Painted graduations and ink live in the same paper coordinate system as
## the emulsion. No independent panel or cursor layer over the camera.
const Typeface=preload("res://game/ui/skin.gd")
const Serif=preload("res://tex/Literata.ttf")
const Optics=preload("res://game/stories/plate/optics.gd")
const Ink=preload("res://game/stories/plate/ink.gd")
const BONE=Color("f1e7ce")
const BRASS=Color("eac281")
const COAL=Color("162124dc")
const RED=Color("e57751")
var finder
var u:=1.
var centre:Vector2

func label(word:String,at:Vector2,h:float,col:Color,face:Font=null)->void:
	var font:Font=face if face else Typeface.font(525)
	var pt:=maxi(12,roundi(h*u))
	var w:=font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1.,pt).x
	var y:float=(font.get_ascent(pt)-font.get_descent(pt))*.5
	draw_string(font,at*u+Vector2(-w*.5,y),word,HORIZONTAL_ALIGNMENT_LEFT,-1.,pt,col)

func etched(a:Vector2,b:Vector2,glow:Color)->void:
	draw_line(a*u,b*u,COAL,.0033*u,true)
	draw_line(a*u,b*u,glow,.00149*u,true)

func triangle(a:Vector2,b:Vector2,c:Vector2,col:Color)->void:
	draw_colored_polygon(PackedVector2Array([a*u,b*u,c*u]),col)

func _glass()->void:
	var light:=BONE.lerp(BRASS,finder.shade)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			if x<0 and y>0 and finder.overlay<.87:continue
			var at:=Vector2(x*.531,y*.337)
			etched(at,at-Vector2(x*.053,0.),light)
			etched(at,at-Vector2(0.,y*.053),light)
			var mark:=Vector2(x*.197,y*.132)
			etched(mark,mark-Vector2(x*.017,0.),Color("f9f2d3bb"))
			etched(mark,mark-Vector2(0.,y*.017),Color("f9f2d3bb"))
	if finder.index!=2:
		for i in 4:
			var a:=i*PI*.5
			draw_arc(Vector2.ZERO,u*.065,a+.182,a+PI*.5-.182,28,COAL,.003*u,true)
			draw_arc(Vector2.ZERO,u*.065,a+.182,a+PI*.5-.182,28,light,.0012*u,true)
			etched(Vector2.from_angle(a)*.05,Vector2.from_angle(a)*.082,light)
	else:
		etched(Vector2(-.142,0.),Vector2(-.111,0.),light)
		etched(Vector2(.142,0.),Vector2(.111,0.),light)
	# Opposing needles close when the film and scene coincide.
	var e:Vector3=finder._error().abs()
	var gap:=clampf(maxf(e.x,maxf(e.y,e.z))-1.,0.,13.)*.0047
	var y:=.338
	for side in [-1.,1.]:
		var d:float=side*(.011+gap)
		etched(Vector2(d,y),Vector2(d+side*.012,y-.01),light)
		etched(Vector2(d,y),Vector2(d+side*.012,y+.01),light)
	draw_circle(Vector2(0.,y)*u,.0068*u,COAL,true,-1.,true)
	draw_circle(Vector2(0.,y)*u,.0049*u,Color("946144").lerp(Color("ffd571"),finder.shade),true,-1.,true)

func _scale()->void:
	var focus:bool=finder.index==2
	var value:float=finder.wheel if focus else finder.wheel*.5
	var first:=0 if focus else 10
	var last:=18 if focus else 34
	for i in range(first,last+1):
		var angle:float=(i-value)*.247
		if absf(angle)>1.405:continue
		var text:=str(i*2)
		if focus:
			text="∞" if i==18 else str(Optics.RANGES[i]).trim_suffix(".0").replace(".",",")
		var pos:=Vector2(.706,sin(angle)*.27)
		var strength:=clampf(cos(angle)*1.13,.0,1.)
		var paint:=Color(BONE,strength*strength)
		if absf(angle)<.065:paint=BRASS
		label(text,pos,.023*strength,paint)
		draw_line((pos-Vector2(.035,0))*u,(pos-Vector2(.026,0))*u,paint,.0016*u,true)
		draw_line((pos+Vector2(.035,0))*u,(pos+Vector2(.026,0))*u,paint,.0016*u,true)
		for j in 3:
			var a:=angle+.06175*(j+1)
			if absf(a)>1.44 or i==last:continue
			var yy:=sin(a)*.27
			draw_line(Vector2(.672,yy)*u,Vector2(.677+(.004 if j==1 else 0.),yy)*u,paint,.001*u,true)
	triangle(Vector2(.634,-.01),Vector2(.634,.01),Vector2(.658,0.),RED)
	label("м" if focus else "мм",Vector2(.706,-.304),.019,BONE)
	label("РЕЗКОСТЬ" if focus else "ОБЪЕКТИВ",Vector2(.706,.308),.0185,Color("cbbfa3"))

func _controls()->void:
	var y:=.465
	var pos:=minf(.686,finder.format.x*.5-.079)
	label("Esc   убрать",Vector2(pos,y),.0215,Color("dad5bf"))
	if finder.exposed>=0.:
		label(finder.instruction(),Vector2(0.,-.465),.027,BONE)
		return
	var title:=str(finder.instruction())
	var positive:bool=finder.match_view
	var color:=BRASS if positive or finder.hint_time>0. else BONE
	label(title,Vector2(0.,-.465),.028,color)
	var shortcut:="пробел   убрать снимок" if finder.comparing else "пробел   наложить снимок"
	var ring:="колесо   масштаб" if finder.index==1 else "колесо   резкость"
	label("мышь   навести",Vector2(-.5,y),.0225,BONE)
	if finder.index==0:
		label(shortcut,Vector2(0.,y),.0225,BONE)
	else:
		label(shortcut,Vector2(-.2,y),.0225,BONE)
		label(ring,Vector2(.165,y),.0225,BONE)
	label("ЛКМ   затвор",Vector2(.45,y),.0225,BRASS if positive else BONE)
	# Film counter and the small opening through which the advance claw is seen.
	var c:=Vector2(-pos,-.465)
	draw_circle(c*u,u*.031,Color("747062"),true,-1.,true)
	draw_circle(c*u,u*.029,Color("181f20"),true,-1.,true)
	draw_arc(c*u,.024*u,-2.62,-.52,25,Color("a79670"),.0016*u,true)
	label("%02d"%(finder.index+1),c+Vector2(0.,.002),.022,BRASS,Typeface.font(720))
	if finder.format.x>1.61:label("36",c+Vector2(.056,0.),.019,Color("cdbd9a"))

func _paper()->void:
	var p:Vector4=finder.card
	var base:=u
	draw_set_transform(centre+Vector2(p.x,p.y)*base,p.w)
	u*=p.z
	var dye:=Color("594c34")
	var mark:=Color("854330db")
	draw_rect(Rect2(Vector2(-.475,.353)*u,Vector2(.39,.068)*u),mark,false,.0025*u,true)
	label("АВГУСТ · 96",Vector2(-.28,.388),.043,mark,Typeface.font(735))
	label("№  %02d"%(finder.index+1),Vector2(.279,.383),.043,dye,Serif)
	if finder.index==2 and finder.margin>.02:
		Ink.write(self,u,.428+.264*finder.margin)
	if finder.exposed>=.33:
		p=finder.fresh
		draw_set_transform(centre+Vector2(p.x,p.y)*base,p.w)
		u=base*p.z
		label("Сегодня",Vector2(.0,.382),.039,Color(dye,smoothstep(.33,.9,finder.exposed)),Serif)
	u=base

func _draw()->void:
	if not is_instance_valid(finder):return
	centre=size*.5
	u=minf(size.y,size.x/1.53)
	draw_set_transform(centre)
	if finder.exposed<0.:
		_glass()
		_scale()
	_controls()
	_paper()
	draw_set_transform(Vector2.ZERO)
