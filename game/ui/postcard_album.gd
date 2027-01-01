extends Control
## City postcards. Four pictures per spread, in the same order as the bench
## indices on disk. A map preview is never written back as a player's picture.
const S=preload("res://game/ui/summer.gd")
const Views=preload("res://game/ui/views.gd")
const Leaf=preload("res://game/ui/postcard_leaf.gd")
const Paper=preload("res://game/ui/postcard_paper.gdshader")
const PAPER_SIZE:=Vector2(1920.,1080.)
const TURN_TIME:=.434
const MAP:=-2
const BACK:=-3
const PREV:=-4
const NEXT:=-5
const TAP:=-6
const TAB:=-20

var main
var spots:Array=[]
var owned:Array[int]=[]
var captured:Dictionary={}
var pictures:Dictionary={}
var views:=Views.new(8)
var sheet:=ShaderMaterial.new()
var layout:=Transform2D.IDENTITY
var spreads:=1
var selected:=0
var hover:=-1
var spread:=0
var previous:=0
var turn:=1.
var large:=-1
var slide:=1.
var direction:=0
var hit:Dictionary={}
var highlight:=1.
var paper:ColorRect

func setup(game,places:Array,seen:Dictionary)->void:
	main=game
	spots=places
	spreads=maxi(1,ceili(places.size()/4.))
	for i in spots.size():
		if seen.has(spots[i].name):owned.append(i)
	paper=ColorRect.new()
	paper.show_behind_parent=true
	paper.mouse_filter=MOUSE_FILTER_IGNORE
	sheet.shader=Paper
	paper.material=sheet
	add_child(paper)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_resize)
	_resize()
	_prepare(0)
	set_process(false)

func _resize()->void:
	var zoom:=minf(size.x/PAPER_SIZE.x,size.y/PAPER_SIZE.y)
	if zoom<=.0:return
	layout=Transform2D(.0,Vector2.ONE*zoom,.0,(size-PAPER_SIZE*zoom)*.5)
	paper.size=PAPER_SIZE*zoom
	paper.position=layout.origin
	queue_redraw()

func _card_path(index:int)->String:
	if "tour" not in main or not main.tour.is_empty():return ""
	return "user://cards/%d.jpg"%index

func _prepare(n:int)->void:
	for i in range(n*4,mini(n*4+4,spots.size())):
		if i in pictures:continue
		# A tour or simulated session may have a mock collection. Never
		# substitute a real user's JPEG in a preview of somebody else's game.
		var file:=_card_path(i) if i in owned else ""
		var texture:Texture2D=null
		if not file.is_empty() and FileAccess.file_exists(file):
			var image:=Image.new()
			if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(file))==OK and not image.is_empty():
				image.generate_mipmaps()
				texture=ImageTexture.create_from_image(image)
				captured[i]=true
		if not texture:texture=views.picture(spots[i].name)
		pictures[i]=texture

func _process(dt:float)->void:
	turn=minf(turn+dt/TURN_TIME,1.)
	slide=minf(slide+dt/.227,1.)
	highlight=minf(highlight+dt/.156,1.)
	queue_redraw()
	if turn>=1. and slide>=1. and highlight>=1.:set_process(false)

func _select(i:int)->void:
	if i<0 or i>=spots.size() or selected==i:return
	selected=i
	highlight=.0
	set_process(true)
	queue_redraw()

func _page(n:int,at:=-1)->void:
	if n<0 or n>=spreads or spots.is_empty():return
	if n!=spread:
		if main.get("outing"):main.outing.fx.leaf()
		previous=spread
		spread=n
		_prepare(n)
		turn=.0
		set_process(true)
		hover=-1
	_select(mini(spots.size()-1,n*4+(selected%4 if at<0 else at)))
	queue_redraw()

func _enlarge(i:int,step:=0)->void:
	if i not in owned:return
	if main.get("outing"):main.outing.fx.leaf()
	selected=i
	spread=floori(i/4.)
	_prepare(spread)
	turn=1.
	direction=step
	slide=.0
	large=i
	hover=-1
	set_process(true)
	queue_redraw()

func _turn(step:int)->void:
	if large<0:
		_page(spread+step)
	elif owned.size()>1:
		_enlarge(owned[posmod(owned.find(large)+step,owned.size())],step)

func _close()->void:
	if large<0:
		main.command("back")
		return
	large=-1
	hover=-1
	highlight=.0
	set_process(true)
	queue_redraw()

func _show_map()->void:
	if spots.is_empty():return
	var spot:Dictionary=spots[selected]
	var title:String=spot.name
	var hud=main.hud
	main.command("map")
	if hud.kind!="map" or not is_instance_valid(hud.picker):return
	for place:Dictionary in hud.atlas.places:
		if place.title==title:
			# The ordinary city entry may be an overview tens of metres
			# from the bench. Preserve the atlas and adjust only this visit.
			var seat:=place.duplicate()
			var aim:=Vector2(spot.dx,spot.dz).normalized()
			seat.point=Vector2(spot.x,spot.z)
			if not spot.get("photo_only",false):
				seat.sight=seat.point
				seat.point+=aim*1.1
				seat.yaw=atan2(aim.x,aim.y)
				seat.pitch=-.37
			else:
				seat.yaw=atan2(-aim.x,-aim.y)
				seat.pitch=Walker.view_pitch(spot)
			hud.picker.choose(seat,true)
			if not hud.picker.go.disabled:
				if selected in owned:hud.picker.note.text="Открытка уже в альбоме"
				elif spot.get("photo_only",false):hud.picker.note.text="Нажмите E, чтобы снять открытку"
				else:hud.picker.note.text="Сядьте на скамью и задержитесь на несколько секунд"
			return

func _activate(action:int)->void:
	if action==MAP:_show_map()
	elif action==BACK:_close()
	elif action==PREV:_turn(-1)
	elif action==NEXT:_turn(1)
	elif action<=TAB:_page(TAB-action,0)
	elif action==TAP:_close()
	elif action>=0:
		_select(action)
		if action in owned:_enlarge(action)
		else:_show_map()

func _hit(point:Vector2)->int:
	for k:int in hit:
		if hit[k].has_point(point):return k
	if large<0 and turn>=1.:
		for i in range(spread*4,mini(spread*4+4,spots.size())):
			if Leaf.slot(i).has_point(point):return i
	return -1

func _keys(key:int)->bool:
	if large>=0:
		match key:
			KEY_LEFT,KEY_UP,KEY_PAGEUP:_turn(-1)
			KEY_RIGHT,KEY_DOWN,KEY_PAGEDOWN:_turn(1)
			KEY_HOME:_enlarge(owned.front())
			KEY_END:_enlarge(owned.back())
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE:_close()
			KEY_O:main.command("back")
			KEY_M,KEY_X:_show_map()
			_:return false
		return true
	match key:
		KEY_ESCAPE,KEY_O:main.command("back")
		KEY_LEFT,KEY_RIGHT:
			var step:=1 if key==KEY_RIGHT else -1
			var target:=selected+step*2
			if target>=0 and target<spots.size():_page(floori(target/4.),target%4)
		KEY_DOWN,KEY_UP,KEY_TAB:
			var step:=1 if key==KEY_DOWN or (key==KEY_TAB and not Input.is_key_pressed(KEY_SHIFT)) else -1
			var target:=selected+step
			if target>=0 and target<spots.size():_page(floori(target/4.),target%4)
		KEY_PAGEUP:_turn(-1)
		KEY_PAGEDOWN:_turn(1)
		KEY_HOME:_page(0,0)
		KEY_END:_page(spreads-1,3)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_activate(selected)
		KEY_M,KEY_X:_show_map()
		_:return false
	return true

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or not main:return
	if e is InputEventMouse:
		var action:=_hit(layout.affine_inverse()*(get_global_transform().affine_inverse()*e.position))
		if e is InputEventMouseMotion:
			if action!=hover:
				hover=action
				mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover!=-1 else CURSOR_ARROW
				if action>=0:_select(action)
				queue_redraw()
			return
		if e is InputEventMouseButton and e.pressed:
			get_viewport().set_input_as_handled()
			match e.button_index:
				MOUSE_BUTTON_RIGHT:_close()
				MOUSE_BUTTON_LEFT:_activate(action)
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT:_turn(-1)
				MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT:_turn(1)
		return
	var key:=S.code(e)
	if key==KEY_NONE:return
	hover=-1
	if _keys(key):get_viewport().set_input_as_handled()

func _draw()->void:
	if not main:return
	hit.clear()
	draw_set_transform_matrix(layout)
	Leaf.draw_album(self)
	draw_set_transform_matrix(Transform2D.IDENTITY)
