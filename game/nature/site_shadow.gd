extends RefCounted
## Site contact field. Keep the four-by-four neighbourhood around the
## camera. Four new tiles enter on a straight 24 m walk.
const PATH:="res://data/contact_light.bin"
const GRID:=4
var span:=24
var pixels:=384
var source:FileAccess
var index:={}
var active:={}
var last:=Vector2i(-2000,-2000)
var texture:ImageTexture
var canvas:Image
var job:=-1
var pending:=Vector2i.ZERO

func setup(textures:Dictionary) -> void:
	if not FileAccess.file_exists(PATH) or OS.has_environment("LN_NO_CONTACT"):return
	source=FileAccess.open(PATH,FileAccess.READ)
	if not source or source.get_buffer(4).get_string_from_ascii()!="SHD1":return
	span=source.get_16()
	pixels=span*source.get_16()
	var count:=source.get_32()
	var table:=source.get_buffer(count*12)
	assert(table.size()==count*12 and span==24 and pixels<=512)
	for offset in range(0,table.size(),12):
		index[Vector2i(table.decode_s16(offset),table.decode_s16(offset+2))]=Vector2i(table.decode_u32(offset+4),table.decode_u32(offset+8))
	canvas=Image.create(pixels*GRID,pixels*GRID,false,Image.FORMAT_R8)
	canvas.fill(Color.BLACK)
	canvas.generate_mipmaps()
	texture=ImageTexture.create_from_image(canvas)
	textures["site_shadow"]=texture

func around(eye:Vector2) -> void:
	if not texture:return
	if job>=0:
		if not WorkerThreadPool.is_task_completed(job):return
		WorkerThreadPool.wait_for_task_completion(job)
		job=-1
		show(pending)
	var centre:=Vector2i((eye/span).round())
	if centre==last:return
	# Unpacking a row takes most of a frame, so do it beside the walk. The
	# window reaches at least 36 m ahead. Only a jump across town waits.
	if maxi(absi(centre.x-last.x),absi(centre.y-last.y))<2:
		pending=centre
		job=WorkerThreadPool.add_task(compose.bind(centre),true)
		return
	compose(centre)
	show(centre)

func show(centre:Vector2i) -> void:
	last=centre
	texture.update(canvas)
	RenderingServer.global_shader_parameter_set("site_centre",Vector2(centre)*span)

func compose(centre:Vector2i) -> void:
	var sheet:=Image.create(pixels*GRID,pixels*GRID,false,Image.FORMAT_R8)
	sheet.fill(Color.BLACK)
	var kept:={}
	var portion:=Rect2i(0,0,pixels,pixels)
	for z in GRID:
		for x in GRID:
			var key:=centre+Vector2i(x-2,z-2)
			if not index.has(key):continue
			var block:Image=active.get(key)
			if block==null:
				var entry:Vector2i=index[key]
				source.seek(entry.x)
				var raw:=source.get_buffer(entry.y).decompress(pixels*pixels,FileAccess.COMPRESSION_DEFLATE)
				if raw.size()!=pixels*pixels:continue
				block=Image.create_from_data(pixels,pixels,false,Image.FORMAT_R8,raw)
			kept[key]=block
			sheet.blit_rect(block,portion,Vector2i(x,z)*pixels)
	sheet.generate_mipmaps()
	active=kept
	canvas=sheet
