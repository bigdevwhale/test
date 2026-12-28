extends RefCounted
## Archive written by tools/snow_contact.py. It contains the original
## texture samples plus a one-texel halo, so interpolation is continuous
## across pages. Keep only a small moving window in CPU memory.
const FILE:="res://data/snow_contact.bin"
const TILE:=64
const CELL:=8
const CELLS:=8
const LIMIT:=26
const ROOT:=Vector2(-1100.,-1250.)
const END:=Vector2(1500.,950.)
const OUTER:=Vector2(-3100.,-1850.)
const HALF:=Vector2(.5,.5)

class Page:
	var at:=Vector2.ZERO
	var ppm:=.0
	var sky_ppm:=.0
	var bytes:=PackedByteArray()
	var pitch:=0
	var plane:=0
	var shade:Image
	var start:=PackedInt32Array()
	var roads:=PackedFloat32Array()

	func read(raw:PackedByteArray,origin:Vector2,local:bool)->void:
		at=origin
		ppm=2. if local else .5
		sky_ppm=1. if local else .5
		var field_side:=int(ppm*TILE)+2
		var sky_side:=int(sky_ppm*TILE)+2
		var a:=field_side*field_side*4
		var b:=a+sky_side*sky_side
		bytes=raw.slice(0,a)
		pitch=field_side
		plane=field_side*field_side
		shade=Image.create_from_data(sky_side,sky_side,false,Image.FORMAT_R8,raw.slice(a,b))
		start=raw.slice(b,b+260).to_int32_array()
		roads=raw.slice(b+260).to_float32_array()
		assert(start.size()==65 and start[64]==roads.size())

	func cell(p:Vector2)->int:
		var q:=(p-at)/CELL
		return clampi(floori(q.x),0,7)+8*clampi(floori(q.y),0,7)

	func pixel(i:int)->Color:
		return Color8(bytes[i],bytes[i+plane],bytes[i+2*plane],bytes[i+3*plane])

	func exposure(p:Vector2)->Color:
		var q:=(p-at)*ppm+HALF
		var i:=floori(q.x)
		var j:=floori(q.y)
		var index:=j*pitch+i
		return pixel(index).lerp(pixel(index+1),q.x-i).lerp(
			pixel(index+pitch).lerp(pixel(index+pitch+1),q.x-i),q.y-j)

	func sky(p:Vector2)->float:
		var q:=(p-at)*sky_ppm+HALF
		var i:=floori(q.x)
		var j:=floori(q.y)
		return lerpf(lerpf(shade.get_pixel(i,j).r,shade.get_pixel(i+1,j).r,q.x-i),
			lerpf(shade.get_pixel(i,j+1).r,shade.get_pixel(i+1,j+1).r,q.x-i),q.y-j)

var archive:FileAccess
var table:=PackedByteArray()
var pages:={}
var order:Array[int]=[]
var loads:=0

func open()->bool:
	if not FileAccess.file_exists(FILE):return false
	archive=FileAccess.open(FILE,FileAccess.READ)
	if not archive or archive.get_buffer(4).get_string_from_ascii()!="SNC2":return false
	if archive.get_16()!=TILE or archive.get_16()!=CELL:return false
	var count:=archive.get_32()
	if count!=41*35+132*110:return false
	table=archive.get_buffer(count*12)
	return table.size()==count*12

static func inner(p:Vector2)->bool:
	return p.x>=ROOT.x and p.x<=END.x and p.y>=ROOT.y and p.y<=END.y

func page(p:Vector2,local:bool)->Page:
	var origin:=ROOT if local else OUTER
	var q:=((p-origin)/TILE).floor()
	var key:=(int(q.x)+41*int(q.y)) if local else (1435+int(q.x)+132*int(q.y))
	var found:Page=pages.get(key)
	if found:return found
	var offset:=table.decode_u32(12*key)
	var length:=table.decode_u32(12*key+4)
	var size:=table.decode_u32(12*key+8)
	archive.seek(offset)
	var raw:=archive.get_buffer(length).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	assert(raw.size()==size,"Regenerate data/snow_contact.bin with tools/snow_contact.py")
	var tile:=Page.new()
	tile.read(raw,origin+q*TILE,local)
	if pages.size()>=LIMIT:pages.erase(order.pop_front())
	pages[key]=tile
	order.append(key)
	loads+=1
	return tile

func layout(p:Vector2)->Color:
	var q:=p.clamp(OUTER,Vector2(5300.,5150.))
	return page(q,inner(q)).exposure(q)

func shelter(p:Vector2)->float:
	var gap:=(p-ROOT).min(END-p)
	var edge:=minf(gap.x,gap.y)
	var q:=p.clamp(OUTER,Vector2(5300.,5150.))
	if edge<=.0:return page(q,false).sky(q)
	var inside:=page(p,true).sky(p)
	if edge>=14.:return inside
	return lerpf(page(p,false).sky(q),inside,smoothstep(.0,14.,edge))

