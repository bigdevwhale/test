extends RefCounted
## Only the prints currently being handled hold GPU textures.
const FILE:="res://data/august_stills.bin"
var archive:FileAccess
var index:={}
var loaded:={}

func _init()->void:
	if not FileAccess.file_exists(FILE):return
	archive=FileAccess.open(FILE,FileAccess.READ)
	if not archive or archive.get_buffer(4).get_string_from_ascii()!="SUM1":return
	while archive.get_position()+16<archive.get_length():
		var key:=archive.get_buffer(12).get_string_from_ascii()
		var length:=archive.get_32()
		if length<1 or length+archive.get_position()>archive.get_length():break
		index[key]=[archive.get_position(),length]
		archive.seek(archive.get_position()+length)

func still(key:String)->Texture2D:
	if loaded.has(key):return loaded[key]
	if not index.has(key):return preload("res://tex/lake_view.jpg")
	var picture:=Image.new()
	archive.seek(index[key][0])
	if picture.load_jpg_from_buffer(archive.get_buffer(index[key][1]))!=OK:
		return preload("res://tex/lake_view.jpg")
	picture.convert(Image.FORMAT_RGBA8)
	picture.generate_mipmaps()
	loaded[key]=ImageTexture.create_from_image(picture)
	return loaded[key]

static func frame(c:Control,img:Texture2D,area:Rect2,tint:=Color.WHITE,where:=Vector2(.5,.5))->void:
	var extent:=img.get_size()
	var span:=area.size/maxf(area.size.x/extent.x,area.size.y/extent.y)
	c.draw_texture_rect_region(img,area,Rect2((extent-span)*where,span),tint)
