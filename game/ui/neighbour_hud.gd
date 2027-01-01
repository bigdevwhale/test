extends Control
## A greeting belongs at reading height, never above someone's head. The
## upper centre and lower margin stay clear for the film trail and world hints.
const Ink:=preload("res://game/ui/driving_ink.gd")
const S:=preload("res://game/ui/summer.gd")
const Art:=preload("res://game/ui/souvenir.gd")
const PAD_KEYS:={"V":"X","X":"LB","Z":"RB"}
const VOICE:=29
const SPEAKER:=21
const CUE:=22
const Icon:=preload("res://game/ui/glyph.gd")
const UI:=preload("res://game/ui/skin.gd")
var cue:Control
var prompt:Label
var key:Control
var action_key:Control
var ask:Label
var chat_key:Control
var chat:Label
var find_card:Control
var news:Label
var news_time:=.0
var caption:Label
var source:Label
var line:Control
var frame_hint:Control
var frame_words:Label
var framed:=false
var art_card:Control
var painting:TextureRect
var art_time:=.0
## Shown while a direction is followed on foot. ui/minimap.gd draws it.
var compass:Control
var line_left:=.0
var shown:=""
var extra:=false
var fade:=.0
var letter:Control
var pad:=false
var advised:=false

func layer(d:Vector2,parent:Control=self)->Control:
	var c:=Control.new()
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.size=d
	parent.add_child(c)
	return c

func keycap(parent:Control,letter_:String,p:Vector2)->Control:
	var k:=layer(Vector2(Ink.key_width(letter_),32.),parent)
	k.position=p
	k.draw.connect(func()->void:
		var controller:=pad and PAD_KEYS.has(letter_)
		var legend:String=PAD_KEYS[letter_] if controller else letter_
		if letter_=="V":Art.press(k,legend,Vector2(18.,16.),controller)
		else:Art.key(k,legend,Vector2(.0,16.),S.LIGHT,18,controller))
	return k

func _ready()->void:
	letter=Art.carried_letter(self)
	pad=Art.pad
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	line=layer(Vector2(500.,82.))
	line.draw.connect(subtitle)
	source=Ink.text(line,.0,2.,SPEAKER,S.BRASS,680,.0)
	caption=Ink.text(line,.0,46.,VOICE,Ink.LIGHT,600,.0)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	source.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for words in [source,caption]:words.add_theme_constant_override("shadow_outline_size",9)
	line.hide()
	cue=layer(Vector2(470.,54.))
	cue.draw.connect(callouts)
	action_key=keycap(cue,"V",Vector2(18.,11.))
	prompt=Ink.text(cue,68.,11.,CUE,Ink.LIGHT,585,.0)
	key=keycap(cue,"X",Vector2(230.,11.))
	ask=Ink.text(cue,276.,11.,CUE,Ink.LIGHT,585,.0)
	ask.text="Что посмотреть?"
	chat_key=keycap(cue,"Z",Vector2(230.,11.))
	chat=Ink.text(cue,276.,11.,CUE,Ink.LIGHT,585,.0)
	for t in [ask,prompt,chat]:t.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	chat_key.hide()
	chat.hide()
	cue.modulate.a=.0
	cue.hide()
	find_card=layer(Vector2(393.,64.))
	find_card.draw.connect(slip.bind(find_card))
	Icon.create(find_card,"bookmark",Vector2(17.,31.),30.,Ink.BRASS)
	news=Ink.text(find_card,45.,16.,20,Ink.LIGHT,600,286.)
	keycap(find_card,"J",Vector2(339.,14.))
	find_card.hide()
	frame_hint=layer(Vector2(388.,66.))
	frame_hint.draw.connect(slip.bind(frame_hint))
	Icon.create(frame_hint,"camera",Vector2(18.,31.),35.,Ink.BRASS)
	frame_words=Ink.text(frame_hint,49.,16.,20,Ink.LIGHT,600,248.)
	keycap(frame_hint,"F2",Vector2(327.,15.))
	frame_hint.hide()
	art_card=layer(Vector2(316.,251.))
	art_card.rotation=-.037
	art_card.draw.connect(taped_sketch)
	painting=TextureRect.new()
	painting.position=Vector2(11.,11.)
	painting.size=Vector2(294.,196.)
	painting.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	painting.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	painting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art_card.add_child(painting)
	art_card.hide()
	compass=layer(Vector2.ZERO)
	compass.hide()
	resized.connect(place)
	place()

func slip(card:Control)->void:
	S.board(card,Rect2(-14.,-2.,card.size.x+8.,66.))

func taped_sketch()->void:
	Ink.shade(art_card,art_card.size*.5,Vector2(246.,199.),.43)
	art_card.draw_rect(Rect2(Vector2.ZERO,art_card.size),S.PAPER)
	art_card.draw_line(Vector2(91.,7.),Vector2(228.,-4.),Color("c4b8abad"),18.,true)
	S.label(art_card,"Этюд в заметках",Vector2(19.,236.),19,S.INK,640,true)
	S.keycap(art_card,"J",Vector2(266.,229.),S.PRINT,17)

func callouts()->void:
	# Keys stand on the dimmed edge of the picture, with no tray under them.
	if not line.visible:edge_shade(cue,235.,.66)
	for k in [chat_key,key]:
		if k.visible:
			S.diamond(cue,Vector2(k.position.x-23.,27.),2.6,Color(S.BRASS,.85))

func subtitle()->void:
	edge_shade(line,size.y-line.position.y+110.,.8)

## Like a cinema subtitle: the lower edge dims, and no box covers the person.
func edge_shade(c:Control,tall:float,opacity:float)->void:
	Art.vignette(c,Rect2(-c.position.x,size.y-c.position.y-tall,size.x,tall),false,opacity)

func place()->void:
	cue.position=Vector2(roundf((size.x-cue.size.x)*.5),size.y-191.)
	line.position=Vector2(roundf((size.x-line.size.x)*.5),size.y-(214. if fade>.05 else 138.)-line.size.y)
	line.queue_redraw()
	var top:=35.
	art_card.position=Vector2(44.,top+13.)
	if art_card.visible:top+=290.
	frame_hint.position=Vector2(45.,top)
	if frame_hint.visible:top+=75.
	find_card.position=Vector2(45.,top)

func say(who:String,words:String,duration:float)->void:
	var limit:=maxf(270.,minf(1120.,size.x-162.))
	var natural:=S.width(words,VOICE,600)
	var width:=minf(limit,maxf(natural+10.,maxf(S.width(who,SPEAKER,680)+60.,350.)))
	var two:=natural>limit-1.
	source.text=who.get_slice("    ·    Этюд в заметках",0)
	caption.text=words
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if two else TextServer.AUTOWRAP_OFF
	var height:=41.
	if two:height=maxf(76.,UI.font(600).get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,width,VOICE).y+9.)
	source.size=Vector2(width,31.)
	caption.size=Vector2(width,height)
	line.size=Vector2(width,height+50.)
	line_left=duration
	line.modulate.a=.0
	line.show()
	cue.queue_redraw()
	place()

func discovery(words:String)->void:
	news_time=5.1
	news.text=words
	find_card.show()
	place()

func show_cue(words:String,with_ask:bool,advice:=false,reply:="")->void:
	if shown==words and extra==with_ask and chat.text==reply and advised==advice and pad==Art.pad:return
	advised=advice
	if pad!=Art.pad:
		pad=Art.pad
		for k in [action_key,chat_key,key]:k.queue_redraw()
	chat_key.visible=not reply.is_empty()
	chat.visible=chat_key.visible
	chat.text=reply
	extra=with_ask
	shown=words
	action_key.visible=not advice
	prompt.position.x=18. if advice else 68.
	prompt.text=words
	ask.visible=with_ask
	key.visible=with_ask
	prompt.size.x=ceilf(S.width(words,CUE,585))+2.
	var edge:=prompt.position.x+prompt.size.x
	if chat.visible:
		chat_key.position.x=edge+47.
		chat.position.x=chat_key.position.x+(60. if pad else 49.)
		chat.size.x=ceilf(S.width(reply,CUE,585))+2.
		edge=chat.position.x+chat.size.x
	if with_ask:
		key.position.x=edge+47.
		ask.position.x=key.position.x+(60. if pad else 49.)
		ask.size.x=ceilf(S.width(ask.text,CUE,585))+2.
		edge=ask.position.x+ask.size.x
	cue.size.x=edge+22.
	cue.queue_redraw()
	place()

func framing(words:String,known:bool)->void:
	var prior:=frame_hint.visible
	framed=not words.is_empty()
	frame_hint.visible=framed and not Art.reading(letter)
	if prior!=frame_hint.visible:place()
	if not framed:return
	frame_words.text=words
	frame_words.add_theme_color_override("font_color",S.GREEN if known else Ink.LIGHT)

func art(picture:Texture2D)->void:
	if not picture:return
	painting.texture=picture
	art_time=6.4
	art_card.modulate.a=.0
	art_card.show()
	place()

func update(dt:float,tips,cam:Camera3D,permitted:bool)->void:
	var reading:=Art.reading(letter)
	if pad!=Art.pad:show_cue(shown,extra,advised,chat.text)
	var prev:=art_card.visible
	var frame_before:=frame_hint.visible
	frame_hint.visible=framed and not reading
	if news_time>.0:
		news_time=maxf(.0,news_time-dt)
		find_card.visible=news_time>.0 and not reading
		find_card.modulate.a=minf(1.-smoothstep(4.8,5.1,news_time),smoothstep(.0,.37,news_time))
	if art_time>.0:
		art_time=maxf(.0,art_time-dt)
		art_card.visible=permitted and art_time>.0 and not reading
		art_card.modulate.a=minf(1.-smoothstep(5.43,6.17,art_time),smoothstep(.0,.37,art_time))
	if prev!=art_card.visible or frame_before!=frame_hint.visible:place()
	line_left=maxf(.0,line_left-dt)
	var was_speaking:=line.visible
	line.visible=line_left>.0 and not reading
	if was_speaking!=line.visible:cue.queue_redraw()
	if line.visible:
		line.modulate.a=minf(move_toward(line.modulate.a,1.,dt*9.),smoothstep(.0,.32,line_left))
	var old:=fade
	# One thing at a time. The first letter and a fresh route come before
	# the greeting. The keys themselves still work.
	var settled:bool=true
	if is_instance_valid(letter):
		if letter.get("invitation") and letter.display>.0:settled=false
		var director=letter.get("d")
		var trail=director.compass if director else null
		if trail and trail.visible and trail.distance>=.0 and trail.duration>.0:settled=false
	fade=move_toward(fade,1. if permitted and settled and not shown.is_empty() else .0,dt*6.4)
	cue.modulate.a=fade
	cue.visible=fade>.002 and not reading
	if (old>.05)!=(fade>.05):place()
	compass.visible=not reading and not tips.active.is_empty() and not tips.active.begins_with("Август · ")

func clear()->void:
	news_time=.0
	if find_card:find_card.hide()
	art_time=.0
	if art_card:art_card.hide()
	framed=false
	if frame_hint:frame_hint.hide()
	line_left=.0
	fade=.0
	cue.hide()
	line.hide()
	show_cue("",false)
