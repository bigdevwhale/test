extends RefCounted
## Small walnut boards keep white text legible over snow, headlights and skies.
const Face:=preload("res://game/ui/summer.gd")
const UI:=preload("res://game/ui/skin.gd")
const LIGHT:=Face.LIGHT
const BRASS:=Face.BRASS
const SUN:=Face.SUN
const SKY:=Color("c6cbd0")
const DARK:=Color("121417")
static var wash:GradientTexture2D

## Callers give the reach of a soft pool. A small one becomes a solid plate
## over its middle. Behind a whole page or wheel it stays a dim background.
static func shade(canvas:Control,centre:Vector2,radius:Vector2,alpha:=1.)->void:
	if radius.y>230. or radius.y>180. and radius.x!=radius.y:
		if not wash:
			wash=GradientTexture2D.new()
			wash.width=256
			wash.height=256
			wash.fill=GradientTexture2D.FILL_RADIAL
			wash.fill_from=Vector2(.5,.5)
			wash.fill_to=Vector2(1.,.5)
			var grad:=Gradient.new()
			grad.offsets=PackedFloat32Array([0.,.39,.6,.75,.9,1.])
			grad.colors=PackedColorArray([DARK,Color(DARK,.97),Color(DARK,.84),Color(DARK,.46),Color(DARK,.087),Color(DARK,.0)])
			wash.gradient=grad
		canvas.draw_texture_rect(wash,Rect2(centre-radius,radius*2.),false,Color(Color.WHITE,alpha))
		return
	var half:=Vector2(radius.x*.8,radius.y*.6)
	var corner:=16.
	if absf(radius.x-radius.y)<radius.y*.2:
		half=Vector2.ONE*minf(radius.x,radius.y)*.78
		corner=half.x
	# Keep the whole board on the screen. A cut edge looks like a fault.
	var area:=Rect2(centre-half,half*2.)
	if canvas.is_inside_tree() and corner==16.:
		var origin:=canvas.global_position
		var screen:=Rect2(Vector2(16.,14.)-origin,canvas.get_viewport_rect().size-Vector2(32.,28.))
		area=area.intersection(screen)
	Face.board(canvas,area,clampf(alpha*1.3,.0,1.),corner)

static func text(parent:Control,x:float,y:float,pt:int,paint:Color,w:int,limit:float)->Label:
	var t:=UI.text(parent,"",x,y,pt,paint,w,limit)
	t.add_theme_color_override("font_shadow_color",Color(DARK,.85))
	t.add_theme_constant_override("shadow_offset_x",0)
	t.add_theme_constant_override("shadow_offset_y",2)
	t.add_theme_constant_override("shadow_outline_size",4)
	t.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return t

static func distance(d:float)->String:
	if d>=1000.:return ("%.1f км"%(d/1000.)).replace(".",",")
	return "%d м"%maxi(1,roundi(d))

static func key_width(s:String)->float:
	return maxf(34.,Face.width(s,18,680)+17.)

static func key(canvas:Control,s:String,p:Vector2)->float:
	var span:=key_width(s)
	var rect:=Rect2(p.x,p.y-16.,span,32.)
	Face.cap(canvas,rect,LIGHT,s,18)
	return rect.end.x
