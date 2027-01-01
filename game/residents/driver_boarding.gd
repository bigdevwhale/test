extends RefCounted
## Only the selected car's poses are kept in memory. Slice a single
## trajectory for the person, coat and actual opening of this door.
const ATLAS:="res://data/driver_boarding.bin"
const TO_SEAT:=.62
const SPACE:=.67
const WIDTH:=21*3
var group:=-1
var rooms:=0
var samples:=0
var variants:=0
var source:=PackedByteArray()
var palms:=PackedVector3Array()
var selected:=-1
var opening:=-1.
var palettes:Array[ShaderMaterial]=[]

func load_model(model:int,seasons:int)->bool:
	var file:=FileAccess.open(ATLAS,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="BRD2":
		push_error("Run tools/driver_boarding.py")
		return false
	var count:=file.get_32()
	if file.get_32()!=seasons:return false
	rooms=file.get_32()
	samples=file.get_32()
	variants=file.get_32()
	palms=file.get_buffer(seasons*variants*12).to_vector3_array()
	for i in count:
		var id:=file.get_32()
		var size:=file.get_32()
		if id!=model:
			file.seek(file.get_position()+size)
			continue
		var length:=WIDTH*seasons*rooms*samples*16
		source=file.get_buffer(size).decompress(length,FileAccess.COMPRESSION_DEFLATE)
		if source.size()!=length:return false
		group=model
		selected=-1
		return true
	return false

static func rotation(values:PackedFloat32Array,i:int)->Basis:
	return Basis(Vector3(values[i],values[i+4],values[i+8]),
		Vector3(values[i+1],values[i+5],values[i+9]),
		Vector3(values[i+2],values[i+6],values[i+10]))

static func offset(values:PackedFloat32Array,i:int)->Vector3:
	return Vector3(values[i+3],values[i+7],values[i+11])

func fit(frames:PackedFloat32Array,person:int,clothing:int,ratio:float)->void:
	# Leave each driver's own build intact. Rescale just the offsets in
	# the pose, shifting the pivot from the ground to the seat as the
	# driver lowers their weight. The palms must stay on the same pulls.
	var reach:=palms[clothing*variants]-palms[person]
	for i in samples:
		var base:=i*WIDTH*4
		var t:=float(i)/(samples-1)
		var pivot:=rotation(frames,base)*Vector3(0.,.994,.0)+offset(frames,base)
		pivot.y*=smoothstep(.331,.49,t)
		var grip:=Vector3.ZERO
		for bone in 21:
			var at:=base+12*bone
			var home:=offset(frames,at)
			var pos:=pivot.lerp(home,ratio)
			if bone==6 or bone==14:
				var hand:=at+24
				var palm:=reach*Vector3(-1. if bone==6 else 1.,1.,1.)
				grip=rotation(frames,hand)*palm+(offset(frames,hand)-pivot)*(1.-ratio)
			if bone==6 or bone==14:pos+=grip*.16
			elif bone==7 or bone==15:pos+=grip*.62
			elif bone==8 or bone==16:pos+=grip
			frames[at+3]=pos.x
			frames[at+7]=pos.y
			frames[at+11]=pos.z

func select(model:int,materials:Array[ShaderMaterial],figures,kind:int,clothing:int,room:float)->bool:
	if group!=model and not load_model(model,figures.seasons):return false
	if variants!=figures.variants:return false
	var person:=clothing*variants+kind
	if selected==person and is_equal_approx(room,opening):return true
	var span:=clampf((room-SPACE)/(1.-SPACE),.0,1.)*(rooms-1)
	var length:=samples*WIDTH*16
	var start:=(clothing*rooms+floori(span))*length
	var data:=source.slice(start,start+length)
	var weight:=span-floorf(span)
	if weight>.00001 or kind!=0:
		var values:=data.to_float32_array()
		if weight>.00001:
			var next:=source.slice(start+length,start+2*length).to_float32_array()
			for i in values.size():values[i]=lerpf(values[i],next[i],weight)
		if kind!=0:fit(values,person,clothing,figures.heights[kind]/figures.heights[0])
		data=values.to_byte_array()
	var image:=Image.create_from_data(WIDTH,samples,false,Image.FORMAT_RGBAF,data)
	var texture:=ImageTexture.create_from_image(image)
	if palettes.is_empty():
		for old in materials:palettes.append(old.duplicate() as ShaderMaterial)
	for mat in palettes:mat.set_shader_parameter("postures",texture)
	selected=person
	opening=room
	return true

func pose(progress:float)->Color:
	# The resident shader accepts an absolute posture row below -4.5.
	# Its linear sampler interpolates the bone transforms in both directions.
	return Color(.0,.0,-5.-clampf(progress,.0,1.)*(samples-1),.0)

static func fingers(t:float)->Color:
	var latch:=smoothstep(.0,.08,t)*(1.-smoothstep(.226,.302,t))
	var pull:=smoothstep(.35,.419,t)
	var left:=.23+.72*(latch+pull)-.37*sin(PI*smoothstep(.795,.98,t))
	var right:=.26+.69*smoothstep(.417,.515,t)
	return Color(left,right,.19,.87)
