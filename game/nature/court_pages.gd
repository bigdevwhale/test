extends RefCounted
## Only the sixteen neighbourhood pages in reach of the walker are resident.
## Wrap the page index so walking over a boundary uploads just one row.
const PATH:="res://data/grounds.bin"
var grid:=4
const SIZE:=48
const SIDE:=292
var texture:=Texture2DArray.new()
var file:FileAccess
var index:={}
var active:={}
var last:=Vector2i(-2000,-2000)
var empty:Image
var queue:=[]

func setup(textures:Dictionary,cells:=4)->void:
	grid=cells
	var blank:=Image.create(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	blank.fill(Color(0,0,0,0))
	empty=blank
	empty.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in grid*grid:layers.append(empty)
	var result:=texture.create_from_images(layers)
	if result!=OK:return
	textures["courts"]=texture
	if not FileAccess.file_exists(PATH):return
	file=FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="YRD1":return
	var span:=file.get_16()
	var size:=span*file.get_16()+4
	if span!=SIZE or size!=SIDE:return
	var n:=file.get_32()
	var table:=file.get_buffer(n*12)
	if table.size()!=n*12:return
	for i in range(0,n*12,12):
		index[Vector2i(table.decode_s16(i),table.decode_s16(i+2))]=Vector2i(table.decode_u32(i+4),table.decode_u32(i+8))

func around(p:Vector2)->void:
	if index.is_empty():return
	move_window(p,true)
	RenderingServer.global_shader_parameter_set("plot_focus",Vector4(p.x,p.y,1. if not active.is_empty() else .0,.0))

## The map only calls this while it is dragged and needs every page at once.
func move_window(p:Vector2,walking:=false)->void:
	var origin:=Vector2i((p/SIZE).round())
	if origin!=last:
		# The shader stops at 70 m, two metres short of a row that has just
		# come within reach. Unpack one page per frame. A jump waits for all.
		var near:=walking and maxi(absi(origin.x-last.x),absi(origin.y-last.y))<2
		last=origin
		queue.clear()
		var half:=grid>>1
		for i in grid:
			for j in grid:
				var q:=origin+Vector2i(i-half,j-half)
				var slot:=posmod(q.x,grid)+posmod(q.y,grid)*grid
				if not index.has(q):
					if active.erase(slot):texture.update_layer(empty,slot)
					continue
				if active.get(slot,Vector2i(1<<15,1<<15))==q:continue
				if near:queue.append([q,slot])
				else:load_page(q,slot)
	if not queue.is_empty():
		var next:Array=queue.pop_front()
		load_page(next[0],next[1])

func load_page(q:Vector2i,slot:int)->void:
	var entry:Vector2i=index[q]
	file.seek(entry.x)
	var bytes:=file.get_buffer(entry.y).decompress(SIDE*SIDE*4,FileAccess.COMPRESSION_DEFLATE)
	if bytes.size()!=SIDE*SIDE*4:return
	var image:=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,bytes)
	image.generate_mipmaps()
	texture.update_layer(image,slot)
	active[slot]=q
