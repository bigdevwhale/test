extends RefCounted
## tools/paved_walks.py fits the guides to actual pavement. Each pair of
## centimetre samples is a left and right bound on the centre of a person.
## Terrain can still change with the season, these plan-view limits cannot.
const PATH:="res://data/paved_walks.bin"

# Small map patches around shop windows, gazebos and stops. A visitor at
# a stop has no long route and must still avoid setting off across a lawn.
var plots:={}
var tiles:=PackedByteArray()

func load_sites()->void:
	var file:=FileAccess.open("res://data/walk_sites.bin",FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="PLZ1":
		push_error("Missing surface lookup. Run tools/paved_walks.py")
		return
	var expected:=file.get_32()
	tiles=file.get_buffer(file.get_length()-8).decompress(expected,FileAccess.COMPRESSION_DEFLATE)
	assert(tiles.size()==expected and expected%516==0)
	for i in range(0,tiles.size(),516):
		plots[Vector2i(tiles.decode_s16(i),tiles.decode_s16(i+2))]=i+4

func paved(q:Vector2)->bool:
	var x:=floori(q.x*4.)
	var z:=floori(q.y*4.)
	var first:int=plots.get(Vector2i(x>>6,z>>6),-1)
	if first<0:return false
	return bool(tiles[first+((z&63)<<3)+((x&63)>>3)] & (1<<(x&7)))

func approach(person,q:Vector2)->bool:
	if person.path:
		var s:float=person.path.curve.get_closest_offset(q)
		var d:Vector2=q-person.path.at(s)
		var f:Vector2=person.path.heading(s)
		if absf(d.dot(f))>.17:return false
		return d.length()<=person.path.edge(s,f.cross(d))
	return paved(q)

static func rows()->Array:
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="PAV1":
		push_error("Missing walks. Run tools/paved_walks.py after -- shots=walkways.")
		return []
	var expected:=file.get_32()
	var src:=StreamPeerBuffer.new()
	src.data_array=file.get_buffer(file.get_length()-8).decompress(expected,FileAccess.COMPRESSION_DEFLATE)
	if src.get_available_bytes()!=expected:return []
	var out:=[]
	for i in src.get_u32():
		var id:=src.get_u16()
		var wide:=bool(src.get_u8())
		var street:=bool(src.get_u8())
		var count:=src.get_u32()
		var slices:=src.get_u32()
		assert(count>1 and slices>1)
		var coordinates:PackedVector2Array=src.get_data(8*count)[1].to_vector2_array()
		var margin:PackedByteArray=src.get_data(2*slices)[1]
		out.append({"guide":id,"p":coordinates,"side":wide,"street":street,"margin":margin})
	assert(src.get_available_bytes()==0)
	return out
