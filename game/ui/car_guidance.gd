extends Control
## A navigation cue is only shown when the player chooses a destination.
## Directions are relative to the vehicle, even with the camera rotated.
const Ink:=preload("res://game/ui/driving_ink.gd")
const Icon=preload("res://game/ui/glyph.gd")
var destination:Label
var direction:Label
var detail:Label
var icon:Control
var turns:=0
var snapshot:=""
var near:=.0
var current:=""

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_parent_control().resized.connect(place)
	place()
	size=Vector2(485.,130.)
	icon=Icon.create(self,"walk",Vector2(53.,59.),56,Ink.BRASS)
	destination=Ink.text(self,119.,3.,20,Ink.BRASS,640,365.)
	direction=Ink.text(self,117.,18.,34,Ink.LIGHT,680,369.)
	detail=Ink.text(self,119.,69.,22,Ink.SKY,560,362.)
	# The place is already named under the corner map.
	destination.hide()
	hide()

func place()->void:
	var area:=get_parent_control().size
	# Sits on the corner map and shares its width.
	var zoom:=clampf(minf(area.x/1660.,area.y/1020.),.62,1.)
	scale=Vector2.ONE*zoom*.767
	position=Vector2(30.*zoom,area.y-(326.+22.+14.)*zoom-118.*scale.y).round()

static func metres(d:float)->String:
	return Ink.distance(d)

func display(route,title:String)->void:
	if title.is_empty() or route.state.is_empty():
		hide()
		return
	show()
	var instruction:=""
	var sub:=""
	var angle:float=route.turn
	var degree:=absi(roundi(rad_to_deg(angle)))
	var next:=0
	match route.state:
		"road":
			var units:=metres(route.before)
			var delay:=" через "+units if route.before>=6. else ""
			if degree>139:
				instruction="Разворот"+delay
				next=2 if angle>.0 else -2
			elif degree>0:
				next=1 if angle>.0 else -1
				instruction=("Направо" if next==1 else "Налево")+delay
			else:
				instruction="Прямо  "+units
			sub=metres(route.distance)+" по дороге"
			if route.walk>10.:sub+="   ·   "+metres(route.walk)+" пешком"
		"park":
			instruction="Дальше пешком"
			sub=metres(route.walk)+"   ·   C   Выйти после остановки"
		_:
			instruction=route.reason if not route.reason.is_empty() else "Нет пути по дороге"
			sub="M   Выбрать другое место"
	var token:=title+"|"+instruction+"|"+sub+"|"+str(next)
	if token==snapshot:return
	snapshot=token
	destination.text=title
	direction.text=instruction
	detail.text=sub
	detail.add_theme_font_size_override("font_size",mini(22,int(22.*350./maxf(1.,Ink.Face.width(sub,22,560)))))
	current=route.state
	icon.visible=current!="road"
	if icon.visible:icon.set_glyph("walk" if current=="park" else "map",Ink.BRASS)
	turns=next
	near=1.-smoothstep(6.,90.,route.before) if next else .0
	direction.add_theme_font_size_override("font_size",mini(34,int(34.*360./maxf(1.,Ink.Face.width(instruction,34,680)))))
	queue_redraw()

func _draw()->void:
	var origin:=Vector2(53.,59.)
	var c:=Ink.BRASS.lerp(Color("c2c5c9"),near)
	Ink.Face.board(self,Rect2(0.,.0,485.,118.),1.,24.)
	draw_circle(origin,44.,Color(Ink.DARK,.51),true,-1.,true)
	draw_arc(origin,45.,.0,TAU,92,Color(c,.54),2.1,true)
	if near>.004:draw_arc(origin,45.,-PI*.5,-PI*.5+TAU*near,84,c,4.4,true)
	if icon.visible:return
	draw_set_transform(origin-Vector2(46.,46.))
	turn_arrow(c)

func turn_arrow(col:Color)->void:
	# Round corners and a triangular head read at half resolution as well.
	var path:=PackedVector2Array()
	var head:=Vector2.UP
	var end:=Vector2(46.,15.)
	var side:=signi(turns)
	if turns==0:
		path.append(Vector2(46.,74.))
		path.append(Vector2(46.,31.))
	elif absi(turns)==1:
		path.append(Vector2(46.-side*16.,73.))
		for i in 12:
			var a:=PI*.5*i/11.
			path.append(Vector2(46.-side*16.*cos(a),45.-16.*sin(a)))
		path.append(Vector2(46.+side*14.,29.))
		end=Vector2(46.+side*33.,29.)
		head=Vector2.RIGHT*side
	else:
		path.append(Vector2(46.-side*19.,74.))
		for i in 21:
			var a:=PI*i/20.
			path.append(Vector2(46.-side*19.*cos(a),42.-19.*sin(a)))
		path.append(Vector2(46.+side*19.,48.))
		end=Vector2(46.+side*19.,66.)
		head=Vector2.DOWN
	draw_polyline(path,col,7.8,true)
	draw_circle(path[0],3.9,col,true,-1,true)
	draw_colored_polygon(PackedVector2Array([end,end-head*21.+head.orthogonal()*14.,end-head*21.-head.orthogonal()*14.]),col)
