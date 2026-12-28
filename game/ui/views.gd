extends RefCounted
## Load one selected photograph at a time on the map. The larger album
## keeps at most the unlocked pictures alive for the lifetime of the sheet.
const PATH:="res://data/views.bin"
var source:FileAccess
var offset:=0
var catalog:={}
var available:={}
var last_used:=[]
var limit:=4

func _init(cache_size:=4)->void:
	limit=cache_size
	if not FileAccess.file_exists(PATH):return
	source=FileAccess.open(PATH,FileAccess.READ)
	if not source or source.get_buffer(4).get_string_from_ascii()!="VUE1":return
	var n:=source.get_32()
	if n<3 or n>1000000:return
	var data=JSON.parse_string(source.get_buffer(n).get_string_from_utf8())
	if data is Dictionary:catalog=data
	offset=source.get_position()

func picture(title:String)->Texture2D:
	if not catalog.has(title):return null
	last_used.erase(title)
	last_used.append(title)
	if available.has(title):return available[title]
	var pair:Array=catalog[title]
	if pair.size()<2 or pair[0]<0 or pair[1]<=0:return null
	source.seek(offset+int(pair[0]))
	var img:=Image.new()
	if img.load_jpg_from_buffer(source.get_buffer(int(pair[1])))!=OK:return null
	img.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(img)
	available[title]=tex
	while last_used.size()>limit:available.erase(last_used.pop_front())
	return tex
