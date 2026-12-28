extends Control
## Paged text, shaped with the same font that draws it. Page boundaries store
## Unicode character positions, so font and theme changes never lose the line.
const PrintFace=preload("res://tex/Literata.ttf")
const Shelf=preload("res://game/leisure/library.gd")
signal turn(step:int)
var ink:=Color("352b22")
var serif:=FontVariation.new()
var starts:=PackedInt32Array()
var rows:=PackedStringArray()
var next:=-1
var leading:=36.
var point:=25
var allowed:=16

func _init()->void:
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	serif.base_font=PrintFace
	serif.variation_opentype={0x77676874:410}

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			turn.emit(-1 if e.position.x<size.x*.3 else 1)
			accept_event()

func shape(part:String)->TextParagraph:
	var a:=TextParagraph.new()
	a.width=maxf(52.,size.x-1.)
	a.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	a.add_string(part,serif,point)
	return a

func refresh(lib:Shelf)->void:
	ink=Color("dfded5") if lib.dark else Color("362e29")
	point=lib.pt
	leading=maxf(ceilf(serif.get_height(point)),roundf(point*1.50))
	allowed=maxi(1,floori(size.y/leading))
	var first:=lib.place
	var part:=lib.text.substr(first,4400)
	var a:=shape(part)
	rows.clear()
	starts.clear()
	var total:=a.get_line_count()
	var lines:=mini(total,allowed)
	for j in lines:
		var r:=a.get_line_range(j)
		var row:=part.substr(r.x,r.y-r.x).trim_suffix("\n")
		if r.x>0 and part[r.x-1]!="\n":row=row.lstrip(" ")
		rows.append(row.rstrip(" "))
		starts.append(first+r.x)
	var after:=a.get_line_range(lines).x if total>lines else part.length()
	while after<part.length() and part[after] in [" ","\n","\t"]:after+=1
	next=first+after if first+after<lib.text.length() and after>0 else -1
	queue_redraw()

func preceding(lib:Shelf)->int:
	if lib.place==0:return 0
	var head:=maxi(0,lib.place-4200)
	var part:=lib.text.substr(head,lib.place-head).rstrip(" \t\n")
	if part.is_empty():return head
	var a:=shape(part)
	var row:=a.get_line_count()-allowed
	return head+(a.get_line_range(row).x if row>0 else 0)

func _draw()->void:
	var y:=roundf((leading-serif.get_height(point))*.5+serif.get_ascent(point))
	for i in rows.size():
		if not rows[i].is_empty():draw_string(serif,Vector2(0,y),rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,point,ink)
		y+=leading
