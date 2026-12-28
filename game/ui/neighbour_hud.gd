extends Control
## A short cue at conversational distance. No names over people's heads.
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Icon=preload("res://game/ui/glyph.gd")
var cue:Panel
var prompt:Label
var key:Control
var action_key:Control
var ask:Label
var caption:Label
var source:Label
var line:Panel
var frame_hint:Panel
var frame_words:Label
var art_card:Panel
var painting:TextureRect
var art_time:=.0
var compass:Panel
var destination:Label
var bearing:Control
var navigation:Label
var line_left:=.0
var shown:=""
var extra:=false
var fade:=.0
var last_heading:=""

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	cue=UI.panel(self,Vector2.ZERO,Vector2(470.,54.),UI.fill(Color("0b1c27e8"),15,Color("d9ffff22"),1,7))
	action_key=Kit.keycap(cue,"V",13.,10.,UI.GOLD)
	prompt=UI.text(cue,"Поздороваться",58,13,19,UI.INK,550)
	key=Kit.keycap(cue,"X",228.,10.,UI.GOLD)
	ask=UI.text(cue,"Что посмотреть?",273.,13.,19,UI.INK,550)
	cue.modulate.a=.0
	line=UI.panel(self,Vector2.ZERO,Vector2(500.,82.),UI.fill(Color("07141edc"),16,Color("d9ffff1c"),1,8))
	source=UI.text(line,"",22,10,16,UI.SEA,630)
	caption=UI.text(line,"",22,34,23,UI.INK,500)
	line.hide()
	compass=UI.panel(self,Vector2.ZERO,Vector2(430.,62.),UI.fill(Color("0a1823e5"),17,Color("d9ffff27"),1,7))
	bearing=Control.new()
	bearing.position=Vector2(31.,31.)
	bearing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	compass.add_child(bearing)
	bearing.draw.connect(func()->void:
		bearing.draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(10,10),Vector2(0,6),Vector2(-10,10)]),UI.GOLD)
	)
	destination=UI.text(compass,"",60.,6.,20,UI.INK,650,337.)
	navigation=UI.text(compass,"",60.,33.,15,UI.SEA,530,337.)
	compass.hide()
	frame_hint=UI.panel(self,Vector2.ZERO,Vector2(374.,58.),UI.fill(Color("0b1c27ee"),16,Color("d9ffff27"),1,7))
	Icon.create(frame_hint,"camera",Vector2(32.,29.),29.,UI.SEA)
	frame_words=UI.text(frame_hint,"",58.,14.,20,UI.INK,605,240.)
	Kit.keycap(frame_hint,"F2",309.,13.,UI.GOLD,49.)
	frame_hint.hide()
	art_card=UI.panel(self,Vector2.ZERO,Vector2(318.,254.),UI.fill(Color("0b1c27f5"),15,Color("d9ffff23"),1,7))
	painting=TextureRect.new()
	painting.position=Vector2(12.,12.)
	painting.size=Vector2(294.,196.)
	painting.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	painting.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	painting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art_card.add_child(painting)
	UI.text(art_card,"Этюд в заметках",18.,216.,19,UI.INK,610,204.)
	Kit.keycap(art_card,"J",261.,214.,UI.GOLD)
	art_card.hide()
	resized.connect(place)
	place()

func place()->void:
	cue.position=Vector2(roundf((size.x-cue.size.x)*.5),size.y-177.)
	line.position=Vector2(roundf((size.x-line.size.x)*.5),size.y-(255. if fade>.05 else 194.)-line.size.y*.32)
	compass.position=Vector2(size.x-compass.size.x-36.,35.)
	frame_hint.position=Vector2(roundf((size.x-frame_hint.size.x)*.5),36.)
	art_card.position=Vector2(36.,35.)

func say(who:String,words:String,duration:float)->void:
	var max_width:=maxf(270.,minf(900.,size.x-162.))
	var natural:=UI.font(500).get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	var width:=minf(max_width,maxf(natural+4.,310.))
	var two:=natural>max_width-.5
	source.text=who
	caption.text=words
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if two else TextServer.AUTOWRAP_OFF
	caption.size=Vector2(width,70. if two else 34.)
	line.size=Vector2(width+44.,112. if two else 79.)
	line_left=duration
	line.modulate.a=.0
	line.show()
	place()

func show_cue(words:String,with_ask:bool,advice:=false)->void:
	if shown==words and extra==with_ask:return
	extra=with_ask
	shown=words
	action_key.visible=not advice
	prompt.position.x=22. if advice else 58.
	prompt.text=words
	ask.visible=with_ask
	key.visible=with_ask
	var width:=ceilf(UI.font(550).get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)
	if with_ask:
		key.position.x=maxf(228.,prompt.position.x+width+17.)
		ask.position.x=key.position.x+45.
		cue.size.x=ask.position.x+ceilf(UI.font(550).get_string_size(ask.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)+22.
	else:cue.size.x=width+(44. if advice else 80.)
	place()

func framing(words:String,known:bool)->void:
	frame_hint.visible=not words.is_empty()
	if words.is_empty():return
	frame_words.text=words
	frame_words.add_theme_color_override("font_color",UI.SEA if known else UI.INK)

func art(picture:Texture2D)->void:
	if not picture:return
	painting.texture=picture
	art_time=6.4
	art_card.modulate.a=.0
	art_card.show()

func update(dt:float,tips,cam:Camera3D,permitted:bool)->void:
	if art_time>.0:
		art_time=maxf(.0,art_time-dt)
		art_card.visible=permitted and art_time>.0
		art_card.modulate.a=minf(1.-smoothstep(5.43,6.17,art_time),smoothstep(.0,.37,art_time))
	line_left=maxf(.0,line_left-dt)
	line.visible=line_left>.0
	if line.visible:
		line.modulate.a=minf(move_toward(line.modulate.a,1.,dt*9.),smoothstep(.0,.32,line_left))
	var old:=fade
	fade=move_toward(fade,1. if permitted and not shown.is_empty() else .0,dt*6.4)
	cue.modulate.a=fade
	cue.visible=fade>.002
	if (old>.05)!=(fade>.05):place()
	compass.visible=not tips.active.is_empty()
	if compass.visible:
		var delta:Vector2=tips.track-Town.v2(cam.global_position)
		var heading:=Town.v2(-cam.global_basis.z).normalized()
		var right:=Town.v2(cam.global_basis.x).normalized()
		bearing.rotation=atan2(delta.dot(right),delta.dot(heading))
		var d:=delta.length()
		var value:=("%.1f км"%(d/1000.)).replace(".",",") if d>=1000. else "%d м"%roundi(d)
		var hint:="M  Карта" if tips.pin else "M  Карта     J  Заметки"
		if last_heading!=tips.active+value+hint:
			destination.text=tips.active
			navigation.text=value+" до места     "+hint
			last_heading=tips.active+value+hint

func clear()->void:
	art_time=.0
	if art_card:art_card.hide()
	if frame_hint:frame_hint.hide()
	line_left=.0
	fade=.0
	cue.hide()
	line.hide()
	show_cue("",false)
