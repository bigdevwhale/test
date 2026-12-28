extends Control
## Opening view rendered by this game from the upper pond.
const VIEW := preload("res://tex/lake_view.jpg")
const SANS := preload("res://tex/PTSans-Regular.ttf")
const BOLD := preload("res://tex/PTSans-Bold.ttf")
const IVORY := Color("fff9e8")
const HONEY := Color("f6ce8e")
const DEEP := Color("092623")
var stage_name := "Карта города"
var portion := 0.
var title_font: FontVariation
var shade := GradientTexture2D.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_font=FontVariation.new()
	title_font.base_font=preload("res://tex/Literata.ttf")
	title_font.variation_opentype={"wght":448}
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.26,.466,.59,.79,1.])
	gradient.colors=PackedColorArray([Color(DEEP,.18),Color(DEEP,.027),Color(DEEP,.01),Color(DEEP,.20),Color(DEEP,.731),Color(DEEP,.97)])
	shade.gradient=gradient
	shade.fill_from=Vector2(.5,.0)
	shade.fill_to=Vector2(.5,1.)

func progress(value:float, section: String) -> void:
	portion=clampf(value*.01,0.,1.)
	if not section.is_empty():stage_name=section
	queue_redraw()

func _draw() -> void:
	var extent:=Vector2(VIEW.get_size())
	var view_size:=extent*maxf(size.x/extent.x,size.y/extent.y)
	draw_texture_rect(VIEW,Rect2((size-view_size)*.5,view_size),false)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	var x:=maxf(124.,size.x*.078)
	var width:=size.x-2.*x
	var y:=size.y-104.
	var p:=Vector2(x+16,y-244.)
	# Small three-petal oil monument with descending jets, drawn at screen resolution.
	for s:int in [-1,1]:
		var stem:=PackedVector2Array()
		for i in 15:
			var u:=float(i)/14.
			stem.append(p+Vector2(s*(.48+u*u*14.),16.-u*28.))
		draw_polyline(stem,HONEY,2.4,true)
	draw_line(p+Vector2(0,16),p-Vector2(0,16),HONEY,2.3,true)
	draw_line(p+Vector2(-10,16),p+Vector2(10,16),HONEY,2.5,true)
	draw_string(BOLD,Vector2(x+52,y-234),"Т А Т А Р С Т А Н",HORIZONTAL_ALIGNMENT_LEFT,-1,25,HONEY)
	draw_string(title_font,Vector2(x-5,y-101),"Лениногорск",HORIZONTAL_ALIGNMENT_LEFT,-1,118,IVORY)
	draw_string(SANS,Vector2(x,y-29),stage_name,HORIZONTAL_ALIGNMENT_LEFT,width-130.,30,IVORY)
	draw_string(BOLD,Vector2(x,y-29),"%d%%"%roundi(portion*100.),HORIZONTAL_ALIGNMENT_RIGHT,width,30,IVORY)
	draw_rect(Rect2(x,y,width,4.),Color(IVORY,.213))
	if portion>0:
		draw_rect(Rect2(x,y,width*portion,4.),HONEY)
		draw_circle(Vector2(x+width*portion,y+2),5.2,HONEY,true,-1,true)
