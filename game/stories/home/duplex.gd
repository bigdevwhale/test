extends RefCounted
## Matched exposures are side by side in each JPEG. One decoded frame is shared
## between the editing loupe and the projector. No two decoders to synchronise.
const FILE:="res://data/august_seven.bin"
const FPS:=16
const COUNT:=112
const DURATION:=7.
const SIDE:=800
const BEATS:=[32,37,51]
const S=preload("res://game/ui/summer.gd")
var stream:FileAccess
var starts:=PackedInt64Array()
var frame:= -1
var texture:ImageTexture
var error:=""

func open(path:=FILE)->bool:
	starts.clear()
	frame=-1
	stream=FileAccess.open(path,FileAccess.READ)
	if not stream or stream.get_length()<13:return false
	if stream.get_buffer(4).get_string_from_ascii()!="NINA" or stream.get_32()!=FPS or stream.get_32()!=COUNT:return false
	for i in COUNT:
		if stream.get_length()-stream.get_position()<4:return false
		var bytes:=stream.get_32()
		if bytes<1 or bytes>6*1024*1024 or stream.get_position()+bytes>stream.get_length():return false
		starts.append(stream.get_position())
		stream.seek(stream.get_position()+bytes)
	starts.append(stream.get_position()+4)
	return stream.get_position()==stream.get_length() and select(0)

func select(index:int)->bool:
	if starts.size()!=COUNT+1 or not stream:return false
	var f:=clampi(index,0,COUNT-1)
	if frame==f:return true
	stream.seek(starts[f])
	var pixels:=Image.new()
	if pixels.load_jpg_from_buffer(stream.get_buffer(starts[f+1]-starts[f]-4))!=OK or pixels.get_size()!=Vector2i(SIDE*2,SIDE):
		error="Кадр %d не удалось проявить"%f
		return false
	pixels.convert(Image.FORMAT_RGBA8)
	if not texture:texture=ImageTexture.create_from_image(pixels)
	else:texture.update(pixels)
	frame=f
	return true

func show(c:Control,half:int,rect:Rect2,modulate:=Color.WHITE)->void:
	if texture:c.draw_texture_rect_region(texture,rect,Rect2(half*SIDE,0,SIDE,SIDE),modulate)

func project(c:Control,t:float)->void:
	if t<.0:return
	select(floori(t*FPS))
	var opening:=smoothstep(.0,.32,t)
	var fade:=opening*(1.-smoothstep(6.51,7.,t))
	c.draw_rect(Rect2(.0,.0,1920.,1080.),Color("071011"))
	var strength:=Color(.992,.938,.839,fade)
	show(c,0,Rect2(63.,66.,888.,888.),strength)
	show(c,1,Rect2(969.,66.,888.,888.),strength)
	for n in BEATS:
		var pulse:=maxf(.0,1.-absf(t*FPS-n)/2.8)
		if pulse>.0:S.diamond(c,Vector2(960.,992.),8.+10.*pulse,Color(S.BRASS,pulse))
	S.label(c,"С улицы",Vector2(508.,1018.),32,Color(S.LIGHT,fade),525,true,0,.5)
	S.label(c,"Из комнаты",Vector2(1411.,1018.),32,Color(S.LIGHT,fade),525,true,0,.5)
