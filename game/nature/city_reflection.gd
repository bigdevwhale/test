extends RefCounted
## Analytic reflections of nearby blocks. The data are shared by all windows.
## Keep the spatial search on the CPU and only upload when the walker moves.
const CAPACITY:=20
const STRIDE:=72.
const RADIUS:=114.
const GREY:=[Color("acaba2"),Color("c4b8aa"),Color("b8ad95"),Color("beb1a1")]
const WARM:=[Color("d4b995"),Color("d8cbb1"),Color("d7b597"),Color("cacaaf")]
const PRIVATE:=[Color("9b7764"),Color("a7a492"),Color("98a9af"),Color("b89c82")]
var bins:={}
var surfaces:Array[ShaderMaterial]=[]
var last:=Vector2(INF,INF)
var limit:=0

class Block:
	var frame:Vector4
	var half:Vector4
	var tone:Vector4
	var score:=.0
	func _init(b:Dictionary)->void:
		var r:Array=b.rect
		frame=Vector4(r[0],r[1],cos(r[4]),sin(r[4]))
		var floors:=maxf(1.,b.lv)
		var height:=floors*(3.25 if b.kind=="stalin" else 2.935)+.827
		if b.kind=="hall":height=maxf(4.05,height)
		if b.kind in ["cottage","house"]:height+=.91
		half=Vector4(r[2]*.5,r[3]*.5,b.y,height)
		var palette:=GREY if b.kind=="flat" else WARM if floors>=2. else PRIVATE
		var col:Color=palette[absi(int(b.id))%palette.size()].srgb_to_linear()
		tone=Vector4(col.r,col.g,col.b,floors)
	func weight(p:Vector2)->float:
		var delta:=p-Vector2(frame.x,frame.y)
		var axis:=Vector2(frame.z,frame.w)
		var dx:=maxf(.0,absf(delta.dot(axis))-half.x)
		var dz:=maxf(.0,absf(delta.cross(axis))-half.y)
		var distance:=dx*dx+dz*dz
		score=distance/(.56+minf(1.7,half.w*.042+(half.x+half.y)*.011))
		return distance

func setup(t:Town)->void:
	for entry in ["rooms","glazing","shop","district_glass","ks_cobalt","av_glass","vah_bronze","auto","autoglass"]:
		if not t.mats.has(entry):continue
		var m:ShaderMaterial=t.mats[entry]
		t.world.feed(m)
		if entry=="rooms":m.set_shader_parameter("far_wall",preload("res://tex/backrooms.png"))
		surfaces.append(m)
	for land in [t.d,t.world.city]:
		for item in land.houses:
			var block:=Block.new(item)
			var p:=cell(Vector2(block.frame.x,block.frame.y))
			bins.get_or_add(p,[]).append(block)

static func cell(p:Vector2)->Vector2i:
	return Vector2i(floori(p.x/STRIDE),floori(p.y/STRIDE))

func update(position:Vector3,q:int)->void:
	var p:=Vector2(position.x,position.z)
	var maximum:int=[0,14,CAPACITY][q]
	if (p-last).length_squared()<24. and maximum==limit:return
	limit=maximum
	last=p
	var data: Array[Block]=[]
	var index:=cell(p)
	for z in range(index.y-3,index.y+4):
		for x in range(index.x-3,index.x+4):
			for block:Block in bins.get(Vector2i(x,z),[]):
				if block.weight(p)<RADIUS*RADIUS:data.append(block)
	data.sort_custom(func(a:Block,b:Block)->bool:return a.score<b.score)
	var sheets:=PackedVector4Array()
	var dimensions:=PackedVector4Array()
	var colours:=PackedVector4Array()
	sheets.resize(CAPACITY)
	dimensions.resize(CAPACITY)
	colours.resize(CAPACITY)
	var count:=mini(limit,data.size())
	for i in count:
		sheets[i]=data[i].frame
		dimensions[i]=data[i].half
		colours[i]=data[i].tone
	for mat in surfaces:
		mat.set_shader_parameter("building_count",count)
		mat.set_shader_parameter("reflection_level",q)
		mat.set_shader_parameter("wall_frames",sheets)
		mat.set_shader_parameter("wall_bounds",dimensions)
		mat.set_shader_parameter("wall_colours",colours)
