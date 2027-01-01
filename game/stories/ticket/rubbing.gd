extends Control
## The pencil leaves permanent marks, including where the mouse passed between frames.
const S=preload("res://game/ui/summer.gd")
const SPAN:=Vector2(820.,240.)
const CELLS:=Vector2i(164,48)
const BLUE:=Color("2e3548")
var paper:=Image.create(CELLS.x,CELLS.y,false,Image.FORMAT_R8)
var print_mask:=ImageTexture.create_from_image(paper)
var texture_ink:=ShaderMaterial.new()
var percentage:=.0
var stained:=0
var last:=Vector2.INF

func _init()->void:
	texture_ink.shader=preload("res://game/stories/ticket/rubbing.gdshader")
	texture_ink.set_shader_parameter("print_mask",print_mask)
	material=texture_ink
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=SPAN

func pencil(tip:Vector2)->void:
	var cursor:=tip/5.
	var start:=last if last.is_finite() else cursor
	last=cursor
	var count:=maxi(1,ceili(start.distance_to(cursor)/5.))
	for k in count:
		var p:=start.lerp(cursor,float(k+1)/count)
		for y in range(maxi(int(p.y)-10,0),mini(int(p.y)+11,CELLS.y)):
			for x in range(maxi(int(p.x)-16,0),mini(int(p.x)+17,CELLS.x)):
				var dist:=Vector2((p.x-x)/16.,(p.y-y)/10.).length_squared()
				if dist>=1.:continue
				var previous:=paper.get_pixel(x,y).r
				var weight:=1.-smoothstep(.35,1.,dist)
				if previous>=weight:continue
				if previous<.57 and weight>=.57:stained+=1
				paper.set_pixel(x,y,Color(weight,0.,0.))
	print_mask.update(paper)
	percentage=float(stained)/(CELLS.x*CELLS.y)

func fix(t:float)->void:
	texture_ink.set_shader_parameter("fixative",t)

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,SPAN),Color(BLUE,.21))
	for i in 64:
		var v:=i*4.5-40.
		draw_line(Vector2(0,v+40).clamp(Vector2.ZERO,SPAN),Vector2(SPAN.x,v).clamp(Vector2.ZERO,SPAN),Color(BLUE,.068),1.35,true)
	S.label(self,"БИЛЕТНАЯ КАССА   •   ПИСЬМЯНКА",Vector2(410,46),24,BLUE,725,false,4,.5)
	S.rule(self,Vector2(35,68),Vector2(785,68),BLUE,2.2)
	S.label(self,"ВОЗВРАТ",Vector2(41,160),70,BLUE,800,false,6)
	S.label(self,"18:06",Vector2(775,158),86,BLUE,730,false,0,1.)
	S.rule(self,Vector2(35,181),Vector2(785,181),BLUE,2.2)
	S.label(self,"27 АВГ 1996   /   ПОЕЗД В 18:40   /   1 МЕСТО",Vector2(410,216),24,BLUE,675,false,2,.5)
