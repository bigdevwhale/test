extends Control
## A letter carried through the city. Does not suspend, recapture the pointer,
## change the clock or take over WASD. A personal errand is only a waypoint.
const Story=preload("res://game/stories/home/legacy.gd")
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Roll=preload("res://game/stories/home/duplex.gd")
const Trails=preload("res://game/stories/trails.gd")
const Paper=preload("res://game/stories/home/paper.gd")
const IDS:=["plate","echo","beacon","ticket","show"]
var photo:ImageTexture
var routes:={}
var lift:=.0
var invitation:=false
var d
var open:=false
var reverse:=false
var pad:=false
var cursor:=0
var amount:=.0
var time:=.0
var display:=.0
var delay:=.0
var notification:=""
var author:=""
var foot:=""
var can_follow:=false
var loose:=""
var near_last:=""
var quiver:=.0

func setup(context)->void:
	d=context
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func ready_to_read()->bool:
	var g=d.host
	return g.ready_ and g.hud.kind=="" and g.walker.active and not g.outing.drive.entry.active

func hint(title:String,body:String,tail:String,wait:=.15,stay:=13.)->void:
	invitation=false
	author=title
	notification=body
	foot=tail
	display=stay
	delay=wait
	time=.0
	can_follow=false
	loose=""

func intro(full:=false)->void:
	var j=d.journal
	if full:
		unfold()
		return
	if j.opened or j.begun():return
	hint("От мамы",Story.FIRST,"Развернуть письмо",3.9,14.4)
	invitation=true

# The enclosure is the actual first frame of the reel, photographed from
# the starting alley. Retain a small print, not a second open movie reader.
func enclose()->void:
	if photo or DisplayServer.get_name()=="headless":return
	var film:=Roll.new()
	if not film.open():return
	var still:=film.texture.get_image().get_region(Rect2i(0,0,Roll.SIDE,Roll.SIDE))
	still.resize(448,448,Image.INTERPOLATE_LANCZOS)
	still.generate_mipmaps()
	photo=ImageTexture.create_from_image(still)

func remaining(id:String,at:Vector2)->float:
	var path:Trails=routes[id]
	path.point(at,d.below_bridge(id))
	return path.distance

func report(id:String)->void:
	# Continue walking even when the last sheet is stowed. This line is also
	# recorded on the inside of the folded ticket for the next visit.
	var j=d.journal
	hint("Место № 43     •     "+str(j.found())+" / 4",Story.CRUMBS[id],"К проектору" if j.unlocked() else "Другие адреса",.56,14.3)
	can_follow=true
	loose=Story.next(d)

func deliver()->void:
	if d.journal.cut<0:return
	hint("Из Казани     •     мама",Story.LAST if d.journal.developed else Story.LATE[d.journal.cut],"Развернуть письмо",.84,16.)
	can_follow=d.journal.epilogue()
	loose="show" if can_follow else ""

func fold()->void:
	open=false
	display=.0
	delay=.0
	can_follow=false
	loose=""
	if amount>.1:d.pat()
	queue_redraw()

func unfold()->void:
	var j=d.journal
	display=.0
	loose=""
	open=true
	reverse=false
	enclose()
	for id:String in Story.P.IDS:
		if not routes.has(id):routes[id]=Trails.new()
		d.chart(routes[id],id)
	quiver=.0
	cursor=maxi(0,IDS.find(Story.next(d)))
	if not j.opened:
		j.opened=true
		d.host.store()
	d.pat()
	d.host.hud.root.show()
	d.host.outing.hidden=false
	queue_redraw()

func toggle(on_pad:=false)->void:
	pad=on_pad
	if open:fold()
	else:unfold()

func point(id:String)->void:
	if id=="show":
		if not d.journal.unlocked():return
		if d.journal.epilogue():d.seek_sill()
		else:d.seek_pier()
		return
	if d.journal.at(id)==d.journal.DONE:
		cursor=IDS.find(id)
		quiver=1.
		d.pat()
		return
	d.follow(id,false)

func key(k:int,on_pad:=false)->bool:
	if not ready_to_read():return false
	if k==KEY_N:
		toggle(on_pad)
		return true
	if not open:
		if can_follow and display>.0 and time>.75 and k in [KEY_ENTER,KEY_KP_ENTER] and loose!="" and visible:
			point(loose)
			return true
		return false
	pad=on_pad
	var j=d.journal
	if k==KEY_SPACE or (pad and k==KEY_RIGHT):
		reverse=not reverse
		d.pat()
		queue_redraw()
		return true
	if reverse and k in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER]:reverse=false
	match k:
		KEY_ESCAPE,KEY_BACKSPACE:
			if k==KEY_BACKSPACE:d.drop()
			else:fold()
		KEY_1,KEY_2,KEY_3,KEY_4:point(IDS[k-KEY_1])
		KEY_5:
			if j.unlocked():point("show")
		KEY_TAB,KEY_UP,KEY_DOWN:
			if k!=KEY_TAB and not pad:return false
			cursor=posmod(cursor+(-1 if k==KEY_UP else 1),5 if j.unlocked() else 4)
			d.pat()
		KEY_ENTER,KEY_KP_ENTER:point(IDS[cursor])
		KEY_Z:
			if not j.knocked:return false
			fold()
			d.outside=true
			d.darkroom()
		_:return false
	return true

func nearby()->void:
	if near_last!="" or d.journal.active!="" or d.journal.pier or d.journal.sill:return
	var w:Walker=d.host.walker
	for id:String in Story.P.IDS:
		var step:int=d.journal.at(id)
		if step==d.journal.DONE:continue
		var point:Vector2=d.location(id).at
		if point.distance_squared_to(Town.v2(w.position))>34.*34.:continue
		near_last=id
		var text:String=Story.NAMES[id]+". "+Story.PLACES[id]+"."
		if step>0:text="Продолжение рядом. "+d.location(id).hint+"."
		hint("Почерк мамы",text,"Письмо из дома",.0,9.3)
		can_follow=true
		loose=id
		return

func update(dt:float)->void:
	if not ready_to_read():
		if open:fold()
		amount=.0
		hide()
		return
	var g=d.host
	var contact=g.people.social.overlay
	# The greeting keys share the bottom of the view. Slide up above them.
	# The first letter does not wait for a passing remark. Later slips do.
	lift=move_toward(lift,178. if contact.cue.is_visible_in_tree() or contact.line.is_visible_in_tree() else .0,dt*821.)
	var quiet:bool=g.hud.root.visible and not g.outing.hidden and not g.outing.near_car and (invitation or not contact.line.is_visible_in_tree())
	var idle:bool=d.walking() and quiet and d.compass.spot in ["","sill"]
	var slip=d.compass.pocket
	if slip.signature!="" and slip.flashed and not slip.hide and slip.elapsed<11.:idle=false
	if idle and not open and display<=.0:
		nearby()
		if near_last!="" and d.location(near_last).at.distance_squared_to(Town.v2(g.walker.position))>95.*95.:near_last=""
	if open:
		quiver=maxf(.0,quiver-dt*1.72)
		if not g.hud.root.visible or g.outing.hidden:fold()
	var speed:=minf(dt,.085)
	amount=move_toward(amount,1. if open else .0,speed*3.79)
	var show_hint:=display>.0 and idle and not open
	if show_hint:
		if delay>.0:
			delay=maxf(.0,delay-speed)
			if delay==.0:
				if invitation:enclose()
				d.pat()
		else:
			time+=speed
			display=maxf(.0,display-speed)
	visible=amount>.001 or (show_hint and delay<=.0 and display>.0)
	if visible:queue_redraw()

func _draw()->void:
	if not visible:return
	if amount>.001:
		Paper.held(self,smoothstep(.0,1.,amount))
		return
	if delay>.0 or display<=.0:return
	Paper.fragment(self,smoothstep(.0,.56,time)*smoothstep(.0,.78,display))
