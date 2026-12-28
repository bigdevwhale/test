extends Control
## Transient tooltips, a compact bicycle display, and the walk activities.
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Icon=preload("res://game/ui/glyph.gd")
var counter:Control
var speed:Label
var transport
var gear_label:Label
var last_gear:=-3
var length_label:Label
var chip:Control
var hint:Label
var toast_in:=.0
var group:Control
var last_meter:=-1
var last_speed:=-1

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	counter=UI.panel(self,Vector2.ZERO,Vector2(220,103),UI.fill(Color("0a1823e8"),20,Color("d9ffff22"),1,9))
	transport=Icon.create(counter,"bike",Vector2(37.,36.),36,UI.SEA)
	gear_label=UI.text(counter,"",15.,69.,18,UI.GOLD,690,43.)
	gear_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	speed=UI.text(counter,"0",67.,7.,41,UI.INK,650,77.)
	speed.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	UI.text(counter,"км/ч",145.,29.,18,UI.SECONDARY,500)
	UI.line(counter,Vector2(20,65),Vector2(180,1),UI.EDGE)
	length_label=UI.text(counter,"",22,69,18,UI.SEA,540,179.)
	length_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	counter.hide()
	resized.connect(place)
	place()

func place()->void:
	if counter:counter.position=Vector2(42.,size.y-144.)
	if chip:chip.position=Vector2((size.x-chip.size.x)*.5,size.y-112.)
	if group:group.position=Vector2((size.x-group.size.x)*.5,size.y-112.)

func show_speed(v:float,d:float,gear:=-2)->void:
	if last_gear!=gear:
		last_gear=gear
		transport.set_glyph("bike" if gear==-2 else "car",UI.SEA)
		gear_label.text="" if gear==-2 else ("R" if gear<0 else ("N" if gear==0 else "D%d"%gear))
		length_label.position.x=22. if gear==-2 else 58.
		length_label.size.x=179. if gear==-2 else 144.
	var km:=roundi(absf(v)*3.6)
	var m:=floori(d)
	if km!=last_speed:
		last_speed=km
		speed.text=str(km)
	if m!=last_meter:
		last_meter=m
		length_label.text=("%d м"%m) if m<1000 else ("%.2f км"%(m*.001)).replace(".",",")
	counter.show()

func message(line:String,hold:=4.4,icon:="")->void:
	if chip:
		chip.hide()
		chip.queue_free()
		chip=null
	if line=="":
		if group:group.show()
		return
	if group:group.hide()
	var width:=minf(size.x-104.,UI.font(540).get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+51.+(38. if icon!="" else .0))
	chip=UI.panel(self,Vector2.ZERO,Vector2(width,61),UI.fill(Color("0a1922ee"),17,Color("ffffff25"),1,8))
	var x:=25.
	if icon!="":
		Icon.create(chip,icon,Vector2(36.,31.),27,UI.SEA)
		x=59.
	hint=UI.text(chip,line,x,15.,22,UI.INK,540,width-x-17.)
	toast_in=hold
	chip.modulate.a=.0
	place()

func shortcuts(rows:Array)->void:
	if group:
		group.hide()
		group.queue_free()
		group=null
	if rows.is_empty():return
	group=UI.panel(self,Vector2.ZERO,Vector2(10.,62.),UI.fill(Color("0a1922e8"),17,Color("ffffff24"),1,8))
	var x:=18.
	for pair in rows:
		var w:=maxf(35.,UI.font(630).get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+18.)
		Kit.keycap(group,pair[0],x,14.5,UI.GOLD,w)
		x+=w+9.5
		UI.text(group,pair[1],x,17.,19,UI.INK,530)
		x+=UI.font(530).get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+25.
	group.size.x=x-4.
	if chip:group.hide()
	place()

func clear()->void:
	counter.hide()
	shortcuts([])
	message("")

func advance(dt:float)->void:
	if not chip:return
	if toast_in>.0:toast_in-=dt
	chip.modulate.a=move_toward(chip.modulate.a,1. if toast_in>.0 else .0,dt*(6. if toast_in>.0 else 3.2))
	if toast_in<=.0 and chip.modulate.a<.004:message("")
