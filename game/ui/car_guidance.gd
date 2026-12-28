extends Control
## A navigation cue is only shown when the player chooses a destination.
## Directions are relative to the vehicle, even with the camera rotated.
const UI=preload("res://game/ui/skin.gd")
const Icon=preload("res://game/ui/glyph.gd")
var destination:Label
var direction:Label
var detail:Label
var arrow:Control
var icon:Control
var turns:=0
var snapshot:=""

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(36.,35.)
	size=Vector2(485.,130.)
	var plate:=UI.panel(self,Vector2.ZERO,size,UI.fill(Color("0a1924ed"),19,Color("d9ffff27"),1,9))
	var pad:=UI.panel(plate,Vector2(16.,19.),Vector2(92.,92.),UI.fill(Color("203e46"),16))
	icon=Icon.create(pad,"walk",Vector2(46.,46.),57,UI.GOLD)
	arrow=Control.new()
	arrow.size=pad.size
	arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pad.add_child(arrow)
	arrow.draw.connect(turn_arrow)
	destination=UI.text(plate,"",129.,12.,20,UI.SEA,620,331.)
	direction=UI.text(plate,"",128.,42.,27,UI.INK,680,338.)
	detail=UI.text(plate,"",129.,87.,17,UI.SECONDARY,500,338.)
	hide()

static func metres(d:float)->String:
	if d>=1000.:return ("%.1f км"%(d/1000.)).replace(".",",")
	return "%d м"%maxi(1,roundi(d))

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
			sub=metres(route.distance)+" за рулём"
			if route.walk>10.:sub+="    ·    "+metres(route.walk)+" пешком"
		"park":
			instruction="Дальше пешком"
			sub=metres(route.walk)+"    ·    C   Выйти после остановки"
		_:
			instruction=route.reason if not route.reason.is_empty() else "Нет пути по дороге"
			sub="M   Выбрать другое место"
	var token:=title+"|"+instruction+"|"+sub
	if token==snapshot:return
	snapshot=token
	destination.text=title
	direction.text=instruction
	detail.text=sub
	arrow.visible=route.state=="road"
	icon.visible=not arrow.visible
	if icon.visible:icon.set_glyph("walk" if route.state=="park" else "map",UI.GOLD)
	turns=next
	arrow.queue_redraw()

func turn_arrow()->void:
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
	arrow.draw_polyline(path,UI.GOLD,7.8,true)
	arrow.draw_circle(path[0],3.9,UI.GOLD,true,-1,true)
	arrow.draw_colored_polygon(PackedVector2Array([end,end-head*21.+head.orthogonal()*14.,end-head*21.-head.orthogonal()*14.]),UI.GOLD)
