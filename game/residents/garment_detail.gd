extends RefCounted
## tools/folk_layers.py fits cut pieces to the summer shirts. Merge them after
## head refinements, once at upload. Both levels keep one opaque draw per group.
const PATH:="res://data/wardrobe.bin"
var stream:FileAccess
var levels:=0
var variants:=0
var stencils:Texture2D

func open(base_variants:int) -> void:
	stream=FileAccess.open(PATH,FileAccess.READ)
	if not stream:return
	var signature:=stream.get_buffer(4).get_string_from_ascii()
	variants=stream.get_32()
	levels=stream.get_32()
	if signature!="WRD3" or variants!=base_variants or levels!=2:
		push_warning("Run tools/folk_layers.py after rebuilding pedestrians.bin")
		stream=null
		return
	var atlas:=Image.new()
	if atlas.load_png_from_buffer(stream.get_buffer(stream.get_32()))==OK:
		atlas.generate_mipmaps()
		stencils=ImageTexture.create_from_image(atlas)

func applies(i:int,lod:int) -> bool:
	return stream!=null and i<variants and lod<levels

static func remove_old_skirt(arrays:Array)->void:
	# Keep the original attributes and their offsets for all other parts.
	# Filter complete triangles only, once for each of the ten skirts.
	var tag:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var source:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var keep:=PackedInt32Array()
	var start:=0
	for i in range(0,source.size(),3):
		if tag[source[i]].y!=4.:continue
		if i>start:keep.append_array(source.slice(start,i))
		start=i+3
	if start<source.size():keep.append_array(source.slice(start))
	arrays[Mesh.ARRAY_INDEX]=keep

func append(arrays:Array) -> void:
	var n:=stream.get_32()
	var count:=stream.get_32()
	var packed:=stream.get_32()
	if not n:return
	var length:=52*n+4*count
	var block:=stream.get_buffer(packed).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	if block.size()!=length or count%3!=0:
		push_warning("Damaged garment pattern")
		return
	var offset:int=arrays[Mesh.ARRAY_VERTEX].size()
	var tag:=block.slice(32*n,40*n).to_vector2_array()
	if tag[-1]==Vector2(-1.,4.):remove_old_skirt(arrays)
	arrays[Mesh.ARRAY_VERTEX].append_array(block.slice(0,12*n).to_vector3_array())
	arrays[Mesh.ARRAY_NORMAL].append_array(block.slice(12*n,24*n).to_vector3_array())
	arrays[Mesh.ARRAY_TEX_UV].append_array(block.slice(24*n,32*n).to_vector2_array())
	arrays[Mesh.ARRAY_TEX_UV2].append_array(tag)
	arrays[Mesh.ARRAY_CUSTOM0].append_array(block.slice(40*n,44*n))
	arrays[Mesh.ARRAY_CUSTOM1].append_array(block.slice(44*n,48*n))
	arrays[Mesh.ARRAY_CUSTOM2].append_array(block.slice(48*n,52*n))
	var indices:=block.slice(52*n).to_int32_array()
	for i in count:
		indices[i]+=offset
	arrays[Mesh.ARRAY_INDEX].append_array(indices)
