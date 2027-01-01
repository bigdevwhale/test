extends Control
## City names light a short garland, one bulb after another. Keep the top 120
## pixels free for the walking route, and the lowest line for one action.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Art=preload("res://game/ui/souvenir.gd")
var heading:=false
var letter:Control
var drop:=.0
var text:="":
	set(value):
		if text==value:return
		text=value
		queue_redraw()
var reveal:=1.:
	set(value):
		reveal=value
		queue_redraw()

func _init(title:=false)->void:
	heading=title
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a=.0

func _ready()->void:
	letter=Art.carried_letter(self)
	set_process(letter!=null or heading)
	set_process_input(not heading)
	visibility_changed.connect(queue_redraw)

func _process(_dt:float)->void:
	# Hud owns the fade and the story compass can hide a contextual action.
	# Suppress just this drawing while the page is in front of the player.
	var busy:=Art.reading(letter)
	# A route says where to go next. It takes the place of the street name.
	if heading and not busy:
		var director=letter.get("d") if letter else null
		var trail=director.compass if director else null
		busy=trail!=null and trail.visible and trail.distance>=.0 and trail.duration>.0
	self_modulate.a=.0 if busy else 1.
	if heading and modulate.a>.0:
		var below:=78. if notice_above() else .0
		if not is_equal_approx(below,drop):
			drop=move_toward(drop,below,_dt*420.) if modulate.a>.1 else below
			queue_redraw()

## Car and bicycle notices use the same top edge. Both must stay readable.
func notice_above()->bool:
	var layer:=get_parent().get_parent() if get_parent() else null
	var game=layer.get("main") if layer is CanvasLayer else null
	var outing=game.get("outing") if game else null
	if not outing or not outing.gauge.is_visible_in_tree():return false
	for row in [outing.gauge.chip,outing.gauge.group]:
		if is_instance_valid(row) and row.visible and row.top:return true
	return false

func _input(e:InputEvent)->void:
	var old:=Art.pad
	Art.device(e)
	if Art.pad!=old:queue_redraw()

func _draw()->void:
	if text.is_empty():return
	if heading:
		var pt:=68
		while pt>30 and S.width(text,pt,580,true)>size.x*.74:pt-=1
		var span:=S.width(text,pt,580,true)
		var x:=size.x*.5
		Art.vignette(self,Rect2(0,0,size.x,340.),true,.5)
		draw_set_transform(Vector2(0,drop))
		S.label(self,"ЛЕНИНОГОРСК",Vector2(x+4.,66.),18,Color(S.BRASS,reveal),640,false,8,.5,.4)
		S.label(self,text,Vector2(x,136.-10.*(1.-reveal)),pt,S.LIGHT,580,true,0,.5,.45)
		var half:=clampf(span*.42,130.,300.)
		S.rule(self,Vector2(x-half*.5*reveal,162.),Vector2(x+half*.5*reveal,162.),Color(S.LIGHT,.5*reveal),1.5)
		return
	var o:=Vector2(size.x*.5,size.y-84.)
	if text.begins_with("E – "):
		var message:=text.trim_prefix("E – ")
		Art.action(self,message.left(1).to_upper()+message.substr(1),o,Art.pad)
	else:
		var span:=S.width(text,26,585)
		S.board(self,Rect2(o.x-span*.5-28.,o.y-30.,span+56.,60.))
		S.label(self,text,o+Vector2(0,9),26,S.LIGHT,585,false,0,.5,.55)
