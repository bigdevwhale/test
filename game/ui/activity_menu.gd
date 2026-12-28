extends Control
const UI=preload("res://game/ui/skin.gd")
const Kit=preload("res://game/ui/actions.gd")
const Icon=preload("res://game/ui/glyph.gd")
var host
var box:Control

func setup(context)->void:
	host=context
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var state:String=host.outing.mode
	box=UI.panel(self,Vector2.ZERO,Vector2(620.,939.),UI.fill(Color("0b1c27f5"),26,UI.EDGE,1,25))
	place()
	resized.connect(place)
	Icon.create(box,"logo",Vector2(59.,61.),40.,UI.GOLD)
	UI.text(box,"На прогулке",103.,32.,41,UI.INK,670)
	Kit.button(box,"",538,31,53,52,host.command.bind("go"),"close","ghost","Закрыть  ·  Q")
	var rows:=[
		["B","bike","Велосипед","Ехать по городу и лесным дорожкам","bike","Сойти с велосипеда"],
		["C","car","Машина","Выехать на ближайшую свободную дорогу","car","Выйти из машины"],
		["G","rest","Лечь на траву","Расстелить плед и смотреть в небо","rest","Встать с травы"],
		["F","fish","Рыбалка","Забросить удочку с берега или пирса","fish","Смотать леску"],
		["R","book","Читать книгу","С полки или из файла TXT, FB2, EPUB","reader","Читать книгу"],
		["J","bookmark","Заметки о городе","Советы горожан, этюды и ваши снимки","notes","Заметки о городе"]]
	for i in rows.size():
		var pair:Array=rows[i]
		var current:bool=pair[4]==state
		var b:=Kit.button(box,"",26.,116.+i*104.,568.,92.,host.command.bind(pair[4]),"","active" if current else "")
		UI.panel(b,Vector2(17,12),Vector2(68.,68.),UI.fill(Color(UI.SEA,.09),17))
		Icon.create(b,pair[1],Vector2(51.,46.),39.,UI.SEA)
		UI.text(b,pair[5] if current else pair[2],105.,11.,24,UI.INK,640,389.)
		UI.text(b,"Продолжить пешком" if current else pair[3],105.,49.,17,UI.SECONDARY,510,400.)
		Kit.keycap(b,pair[0],509.,28.,UI.GOLD,39.,35.,18)
	UI.line(box,Vector2(32.,752.),Vector2(556,1),UI.EDGE)
	Kit.button(box,"Карта",27,779,170,57,host.command.bind("map"),"map")
	Kit.button(box,"Альбом",205,779,176,57,host.command.bind("album"),"postcard")
	Kit.button(box,"Погода",389,779,205,57,host.command.bind("menu"),"sun")
	Kit.keycap(box,"Q",38.,869.,UI.SECONDARY)
	UI.text(box,"Скрыть меню",85.,870.,19,UI.SECONDARY)
	Kit.keycap(box,"F2",358.,869.,UI.SECONDARY,48.)
	UI.text(box,"Сделать снимок",418.,870.,19,UI.SECONDARY)

func place()->void:
	if box:box.position=Vector2(47.,(size.y-box.size.y)*.5).round()
