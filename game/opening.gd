extends Control
## A still of the real pond while the city is assembled. Each exposed frame
## of the film leader follows the actual build, even on a slow first launch.
const S=preload("res://game/ui/summer.gd")
const Prints=preload("res://game/ui/stills.gd")
const Art=preload("res://game/ui/souvenir.gd")
const River=preload("res://game/ui/riverside.gd")
var portion:=.0
var view:Texture2D
var paint:Control
var note:=Control.new()
var river:=River.new()
var dim:=ColorRect.new()
var wind:=.0

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	view=Prints.new().still("home")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	paint=Control.new()
	add_child(paint)
	paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paint.draw.connect(lettering)
	paint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	Art.print_on(paint)
	paint.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note.draw.connect(excerpt)
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	note.use_parent_material=true
	fit()
	resized.connect(fit)

func fit()->void:
	River.shade(dim,true,size.x,size.y)
	queue_redraw()

func progress(value:float,_section:String)->void:
	# Clear the quote and leader before the title rows enter that space.
	# The view and sign stay in place throughout the handover.
	if value>=100. and portion<1.:
		create_tween().tween_property(note,"modulate:a",.0,.15)
	portion=clampf(value*.01,.0,1.)
	note.queue_redraw()

func _process(dt:float)->void:
	wind+=minf(dt,.11)
	if is_visible_in_tree():
		paint.queue_redraw()
		if note.modulate.a>.0:note.queue_redraw()

func _draw()->void:
	Prints.frame(self,view,Rect2(Vector2.ZERO,size))

func lettering()->void:
	var x:=maxf(148.,size.x*.078)
	var y:=(size.y-1080.)*.5
	river.draw(paint,wind,true)
	Art.heading(paint,Vector2(x,y+99.))

func excerpt()->void:
	var x:=maxf(148.,size.x*.078)
	var y:=(size.y-1080.)*.5
	var p:=Vector2(x,y+596.)
	S.label(note,"«Будешь в Лениногорске,",p,41,S.LIGHT,530,true)
	S.label(note,"найди нашу плёнку»",p+Vector2(0,59.),41,S.LIGHT,530,true)
	S.rule(note,p+Vector2(0,113.),p+Vector2(45.,113.),S.BRASS,2.)
	S.label(note,"Из письма мамы",p+Vector2(62.,121.),24,S.BRASS,600)
	leader(Vector2(x,size.y-112.))
	var mark:=Vector2(size.x-94,size.y-98.)
	Art.waves(note,mark-Vector2(238.,7.),S.BRASS,wind)
	S.label(note,"НИЖНИЙ ПРУД",mark,17,S.LIGHT,600,false,4,1.,.32)

## The film runs off its spool. A frame develops as each part of the city is
## ready: the pictures are neighbouring cuts of the pond behind the title.
func leader(p:Vector2)->void:
	const COUNT:=8
	const STEP:=58.
	const TALL:=48.
	var hub:=p+Vector2(30.,-4.)
	var start:=hub+Vector2(36.,-TALL*.5)
	var span:=COUNT*STEP+6.
	note.draw_rect(Rect2(hub.x,start.y,start.x-hub.x+span,TALL),Color("0d0f11e6"))
	for y:float in [.0,TALL]:S.rule(note,Vector2(hub.x,start.y+y),Vector2(start.x+span,start.y+y),Color(S.LIGHT,.26),1.)
	for i in COUNT*5:
		for y:float in [3.2,TALL-7.4]:
			note.draw_rect(Rect2(start+Vector2(6.+i*STEP*.2,y),Vector2(5.4,4.2)),Color(S.LIGHT,.5))
	var extent:=view.get_size()
	var cut:=Vector2(extent.x/COUNT,extent.x/COUNT*28./(STEP-6.))
	for i in COUNT:
		var area:=Rect2(start+Vector2(6.+i*STEP,10.),Vector2(STEP-6.,28.))
		note.draw_rect(area,Color("262a2e"))
		var shown:=clampf(portion*COUNT-i,.0,1.)
		if shown<=.0:continue
		var source:=Rect2(Vector2(cut.x*i,extent.y*.385-cut.y*.5),cut)
		area.size.x*=shown
		source.size.x*=shown
		note.draw_texture_rect_region(view,area,source,Color(1.25,1.25,1.25))
		if shown<1.:S.rule(note,Vector2(area.end.x,area.position.y),area.end,S.LIGHT,2.)
	note.draw_circle(hub,31.5,Color("0d0f11"),true,-1.,true)
	S.reel(note,hub,30.,S.BRASS,portion*19.+wind*.61)
