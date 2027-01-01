extends Control
## One line of contextual controls, or a spoken-length notification.
const Ink:=preload("res://game/ui/driving_ink.gd")
const Face:=Ink.Face
const Icon:=preload("res://game/ui/glyph.gd")
var rows:Array=[]
var hint:Label
var top:=false

func _init()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	modulate.a=.0

const KEYS:=["E","S","C","B","M","Tab","Backspace"]
var pieces:PackedStringArray
var inset:=.0

## "S   Назад        C   Выйти" holds keys between wide gaps. Draw those as keys.
func split(line:String)->PackedStringArray:
	var parts:=PackedStringArray()
	var keyed:=false
	for word in line.split("  ",false):
		var part:=word.strip_edges()
		if part.is_empty():continue
		parts.append(part)
		keyed=keyed or part in KEYS
	return parts if keyed else PackedStringArray()

func run_pieces(draw_:bool)->float:
	var x:=inset
	for i in pieces.size():
		var part:=pieces[i]
		if part=="·":continue
		if part in KEYS:
			if i>0:
				if draw_:Face.diamond(self,Vector2(x+7.,26.),2.2,Color(Ink.BRASS,.73))
				x+=25.
			if draw_:Ink.key(self,part,Vector2(x,26.))
			x+=Ink.key_width(part)+11.
		else:
			if draw_:Face.label(self,part,Vector2(x,34.),22,Ink.LIGHT,590,false,0,.0,.76)
			x+=Face.width(part,22,590)+11.
	return x-11.

func message(line:String,icon:String)->void:
	var x:=.0
	if not icon.is_empty():
		Icon.create(self,icon,Vector2(18.,26.),32.,Ink.BRASS)
		x=46.
	var width:=Face.width(line,23,590)+6.
	hint=Ink.text(self,x,10.,23,Ink.LIGHT,590,width)
	hint.text=line
	size=Vector2(width+x,52.)
	pieces=split(line)
	if not pieces.is_empty():
		hint.hide()
		inset=x
		size.x=run_pieces(false)

func shortcuts(list:Array)->void:
	rows=list
	var w:=.0
	for pair in rows:
		if pair[1].is_empty():w+=Face.width(pair[0],22,650)
		else:w+=Ink.key_width(pair[0])+11.+Face.width(pair[1],20,570)
		w+=37.
	size=Vector2(w-37.,52.)

func _draw()->void:
	Face.board(self,Rect2(-24.,-4.,size.x+48.,60.))
	if not pieces.is_empty():run_pieces(true)
	if rows.is_empty():return
	var x:=.0
	for pair in rows:
		if x>.0:
			Face.diamond(self,Vector2(x-18.5,26.),2.2,Color(Ink.BRASS,.73))
		if pair[1].is_empty():
			Face.label(self,pair[0],Vector2(x,34.),22,Ink.BRASS,650,false,0,.0,.87)
			x+=Face.width(pair[0],22,650)
		else:
			x=Ink.key(self,pair[0],Vector2(x,26.))+11.
			Face.label(self,pair[1],Vector2(x,33.),20,Ink.LIGHT,570,false,0,.0,.76)
			x+=Face.width(pair[1],20,570)
		x+=37.
