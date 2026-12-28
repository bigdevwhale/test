extends "res://game/civic.gd"
## Offline meshes and repeating street details outside the old map.
## The same polygons drive collision, address resolution and the map view.
const GLASS := Color("58737c")
const LIGHT := Color("b8bebb")
const BLUE := Color("43606d")
const GREEN := Color("476455")
const PIPE := Color("858b87")
const RED := Color("8c463b")
const TRIM := Color("dddbcc")
const DEEP := Color("423836")
const FACADE := preload("res://game/sh/district.gdshader")
const DATA := "res://data/districts.bin"
const DISTANCES := [383.,392.,284.,173.,487.,117.,252.,326.,182.,127.,249.,249.,249.,249.,174.,312.,238.,160.,234.,235.,194.,167.,154.,234.]

func build() -> void:
	var src := FileAccess.get_file_as_bytes(DATA)
	if src.size()<12:
		push_error("Missing district meshes. Run tools/district_mesh.py")
		return
	var file := StreamPeerBuffer.new()
	file.data_array=src.slice(4).decompress(src.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var city:Dictionary=t.world.city
	var version:=file.get_u32()
	if version not in [0x3252474c,0x3352474c] or file.get_u32()!=city.houses.size():
		push_error("City and district mesh versions differ. Regenerate tools/district_mesh.py")
		return
	var material := ShaderMaterial.new()
	material.shader=FACADE
	t.mats.district_glass=material
	t.world.feed(material)
	material.set_shader_parameter("rooms",preload("res://tex/rooms.png"))
	material.set_shader_parameter("cement_albedo",preload("res://tex/concrete_wall_006_d.jpg"))
	material.set_shader_parameter("brick",preload("res://tex/brick_wall_10_d.jpg"))
	material.set_shader_parameter("roof",preload("res://tex/box_profile_metal_sheet_d.jpg"))
	material.set_shader_parameter("boards",preload("res://tex/brown_planks_09_d.jpg"))
	for k:String in ["brick","cement","roof","boards"]:
		var scan:String={"brick":"brick_wall_10","cement":"concrete_wall_006","roof":"box_profile_metal_sheet","boards":"brown_planks_09"}[k]
		for ch:String in ["h","n","r"]:
			material.set_shader_parameter(k+"_"+ch,load("res://tex/%s_%s.jpg"%[scan,ch]))
	var tiles:=file.get_u32()
	for tile in tiles:
		if tile%30==0:await t.stage(76.+1.47*tile/tiles)
		var nv := file.get_u32()
		var ni := file.get_u32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = file.get_data(nv*12)[1].to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = file.get_data(nv*12)[1].to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = file.get_data(nv*8)[1].to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = file.get_data(nv*8)[1].to_vector2_array()
		a[Mesh.ARRAY_COLOR] = file.get_data(nv*16)[1].to_color_array()
		a[Mesh.ARRAY_INDEX] = file.get_data(ni*4)[1].to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var mi := t.put(mesh,Transform3D.IDENTITY,material)
		mi.visibility_range_end=3160.
		mi.visibility_range_end_margin=106.
	var kit := []
	for id in DISTANCES.size():
		kit.append(street_section(id) if id>=16 and id<=20 or id==23 else t.shape(component.bind(id)))
	var chunks:=file.get_u32()
	for group in chunks:
		if group%120==0:await t.stage(77.5+2.25*group/chunks)
		var kind := file.get_u32()
		var count := file.get_u32()
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=kit[kind]
		mm.use_colors=version==0x3352474c and kind in [10,11,12,13,21,22]
		mm.instance_count=count
		mm.buffer=file.get_data(count*(64 if mm.use_colors else 48))[1].to_float32_array()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.visibility_range_end=DISTANCES[kind]
		mi.visibility_range_end_margin=14.
		if (kind>=15 and kind<=20) or kind in [5,8,9,23]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(mi)
	var fences:PackedVector2Array=file.get_data(file.get_u32()*16)[1].to_vector2_array()
	for i in range(0,fences.size(),2):
		t.rail(fences[i],fences[i+1])
	assert(file.get_available_bytes()==0)
	for h in city.houses:
		if h.has("jub"):continue
		if h.has("bel"):continue
		if h.has("vah"):continue
		if h.has("tuk"):continue
		if h.has("cg"):continue
		if h.has("kam"):continue
		if h.has("agd"):continue
		if h.has("sov"):continue
		if h.id==preload("res://game/south.gd").ARENA:continue # curved front has a custom footprint
		if h.poly.is_empty():
			var r:Array=h.rect
			rect(Transform3D(Basis(U,-r[4]),Vector3(r[0],h.y,r[1])),r[2],r[3])
		else:
			var polygon := PackedVector2Array()
			for q in h.poly:polygon.append(Vector2(q[0],q[1]))
			t.block(polygon)
	t.d.lamps.append_array(city.lamps)

func street_section(kind:int) -> Mesh:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/sh/roadside.gdshader")
	material.set_shader_parameter("layer",3 if kind==23 else kind-16)
	if kind==23:material.set_shader_parameter("pigment",Vector3(.62,.44,.085))
	material.set_shader_parameter("bitumen",preload("res://tex/asphalt_02_d.jpg"))
	material.set_shader_parameter("bitumen_n",preload("res://tex/asphalt_02_n.jpg"))
	material.set_shader_parameter("bitumen_r",preload("res://tex/asphalt_02_r.jpg"))
	material.set_shader_parameter("bitumen_h",preload("res://tex/asphalt_02_h.jpg"))
	material.set_shader_parameter("cement_n",preload("res://tex/concrete_wall_006_n.jpg"))
	material.set_shader_parameter("cement_r",preload("res://tex/concrete_wall_006_r.jpg"))
	material.set_shader_parameter("cement_h",preload("res://tex/concrete_wall_006_h.jpg"))
	material.set_shader_parameter("cement",preload("res://tex/concrete_wall_006_d.jpg"))
	t.world.feed(material)
	# Subdivide long edges so the kerb stays on the terrain at changes of grade.
	if kind == 16:
		var block := BoxMesh.new()
		block.size = Vector3(1,.166,1)
		block.subdivide_width = 4
		block.material = material
		return block
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	patch.subdivide_width = 6
	patch.subdivide_depth = 4 if kind in [17,20] else 0
	patch.material = material
	return patch

func component(kind: int) -> void:
	var f := Transform3D.IDENTITY
	match kind:
		0,1:
			# Reinforced concrete balcony with a grooved screen. Some were
			# enclosed by their owners with brown or white window frames.
			part(f,Vector3(0,-.106,.546),2.553,.142,1.151,Color("a79f8e"),"stone")
			var c := LIGHT if kind==1 else Color("97887b")
			part(f,Vector3(0,.038,1.048),2.509,.855,.075,c,"metal")
			for s in [-1,1]:
				part(f,Vector3(1.217*s,.045,.528),.071,.853,1.091,c,"metal")
				part(f,Vector3(1.217*s,.887,.531),.066,.061,1.091,DEEP)
				for z in [.075,1.048]:part(f,Vector3(1.217*s,0,z),.055,1.006,.055,METAL)
			part(f,Vector3(0,.897,1.05),2.499,.062,.083,DARK)
			if kind==1:
				part(f,Vector3(0,.963,1.053),2.476,1.638,.029,GLASS,"steel")
				for s in [-1,1]:
					part(f,Vector3(1.229*s,.963,.517),.034,1.639,1.077,GLASS,"steel")
					part(f,Vector3(1.229*s,.945,.538),.064,1.673,.077,TRIM)
				for j in 5:part(f,Vector3((j-2)*.608,.91,1.075),.064,1.72,.071,TRIM)
				for h in [.958,2.214,2.587]:part(f,Vector3(0,h,1.081),2.498,.061,.061,TRIM)
				part(f,Vector3(0,2.638,.561),2.591,.068,1.263,PIPE,"metal")
			else:
				for j in 9:part(f,Vector3((j-4)*.277,.033,1.097),.021,.858,.021,METAL)
		2,3:
			var public_ := kind==2
			var w := 2.337 if public_ else 1.784
			var width := 1.293 if public_ else 1.067
			var hue := BLUE if public_ else GREEN
			part(f,Vector3(0,.193,0),width+.297,2.427,.137,LIGHT,"stone")
			part(f,Vector3(0,.249,.087),width+.103,2.275,.12,METAL)
			part(f,Vector3(0,.295,.176),width,2.159,.088,hue,"metal")
			part(f,Vector3(0,1.53,.237),width*.557,.677,.041,DARK)
			part(f,Vector3(0,1.571,.267),width*.492,.59,.041,GLASS,"steel")
			part(f,Vector3(.357,1.064,.259),.032,.267,.031,LIGHT,"steel")
			for i in 3:
				part(f,Vector3(0,-.442,.702-.211*i),w-.102*i,.502+i*.125,1.461-.398*i,Color("ac9f8b"),"stone")
			var awning := f.translated_local(Vector3(0,2.727,.765)).rotated_local(R,.148)
			part(awning,Vector3(0,-.103,0),w+.288,.131,1.645,RED if not public_ else LIGHT,"metal")
			for s in [-1,1]:
				part(f,Vector3(s*(w-.315)*.5,.075,1.313),.063,.833,.063,METAL)
				var rail_ := f.translated_local(Vector3(s*(w-.315)*.5,1.159,.693)).rotated_local(R,.393)
				part(rail_,Vector3.ZERO,.058,.061,1.448,METAL)
				rod(Vector3(s*.758,1.951,0),Vector3(s*.758,2.452,1.186),.036,METAL,"enamel",6)
			part(f,Vector3(0,2.54,.613),.443,.032,.18,CHALK,"lamp")
			part(f,Vector3(-.857,1.416,.132),.137,.278,.13,ZINC,"steel")
		4:
			part(f,Vector3(0,-.361,0),.498,1.327,.496,Color("985d48"),"brick")
			part(f,Vector3(0,.939,0),.616,.081,.639,GREY_STONE,"stone")
			part(f,Vector3(0,1.019,0),.312,.067,.304,METAL)
		5:
			part(f,Vector3(0,0,.183),.683,.522,.361,TRIM,"enamel")
			rod(Vector3(-.106,.254,.361),Vector3(-.106,.254,.39),.204,ZINC,"enamel",12)
			for k in 6:part(f,Vector3(-.106,.106+.065*k,.395),.387,.011,.036,TRIM)
		6:
			part(f,Vector3(0,-.273,0),4.75,4.633,.22,DEEP,"stone")
			for s in [-1,1]:
				part(f,Vector3(1.111*s,.03,.127),2.197,4.087,.13,BLUE,"metal")
				for h in [.07,1.884,3.947]:
					part(f,Vector3(1.123*s,h,.196),2.211,.113,.065,METAL)
				part(f,Vector3(.094*s,.065,.201),.092,4.003,.094,METAL)
		7:
			part(f,Vector3(0,-.051,0),1.694,1.171,1.063,GREY_STONE,"stone")
			part(f,Vector3(0,1.106,0),1.916,.129,1.27,PIPE,"metal")
			for s in [-.367,.367]:part(f,Vector3(s,.861,.543),.518,.149,.03,DEEP)
		8:
			part(f,Vector3.ZERO,.105,1,.118,PIPE,"steel")
			for y in [.081,.273,.445,.611,.801,.947]:part(f,U*y,.162,.003,.138,ZINC,"steel")
		9:
			for s in [-.686,.686]:part(f,Vector3(s,.772,.023),.082,1.669,.091,TRIM)
			part(f,Vector3(0,.746,.079),1.639,.073,.291,TRIM,"enamel")
			part(f,Vector3(0,2.396,.026),1.497,.117,.127,TRIM)
		10,11,12,13,21:
			# One metre in local X becomes the exact span of this bay. Uprights
			# stay vertical even where the sheet follows a sloping verge.
			var thick:=kind==11
			var open:=kind==13 or kind==21
			var post:float=.112 if thick else .032
			var rail:=Color("969491")
			var length_:=1.-post*.83
			if kind in [10,11]:
				var foot:=.186 if thick else -.141
				part(f,Vector3(0,foot,0),length_,1.612-foot,.033,Color("f1f1ed"),"metal")
				part(f,Vector3(0,1.598,0),length_+.011,.042,.098,Color.WHITE,"enamel")
				if thick:
					part(f,Vector3(0,-.254,0),1.,.452,.207,Color("c5bba9"),"stone")
					part(f,Vector3(0,.162,0),1.,.068,.238,Color("d4d0c3"),"stone")
			elif kind==12 or kind==21:
				var count:=12 if kind==12 else 13
				var step:=length_/count
				for j in count:
					var centre:float=(float(j)+.5-count*.5)*step
					var top:float=1.647 if not open else 1.462+.169*cos(PI*centre*2.)
					var grey:=.891+sin(j*128.564)*.102
					part(f,Vector3(centre,-.064,.049),step*(.959 if not open else .71),top+.064,.036,Color(grey,grey*.983,grey*.907),"post")
			else:
				for j in 14:
					var centre:float=(float(j)-6.5)*length_/14.
					part(f,Vector3(centre,-.026,.041),.011,1.644,.027,Color.WHITE,"enamel")
			for h in [.303,1.293]:
				part(f,Vector3(0,h,-.052),length_,.058,.061,rail,"enamel")
			for s in [-1,1]:
				var x_:float=s*(.5-post*.25)
				var depth:=.29 if thick else .11
				part(f,Vector3(x_,-.247,0),post*.501,1.984,depth,Color("e1c4a4") if thick else rail,"brickw" if thick else "enamel")
				part(f,Vector3(x_,1.733,0),post*.523,.038,depth+.045,Color("decfbc") if thick else rail,"stone" if thick else "enamel")
		14:
			for s in [-1,1]:
				var pos:Vector3=R*s*2.166
				part(f,pos-U*.224,.18,2.079,.224,Color("626260"),"steel")
				part(f,pos+U*1.838,.226,.041,.262,ZINC,"steel")
				for h in [.224,1.332]:
					var anchor:Vector3=pos+U*h-B*.141
					rod(anchor,anchor+U*.123,.026,METAL,"steel",7)
			# Galvanized letterbox on the roadside face. Hinges stay on the inside.
			part(f,Vector3(2.287,1.193,.116),.296,.229,.091,Color("51636b"),"enamel")
			part(f,Vector3(2.287,1.411,.124),.315,.026,.13,ZINC,"steel")
			part(f,Vector3(2.287,1.352,.166),.232,.026,.014,DEEP)
			part(f,Vector3(2.287,1.312,.176),.248,.021,.029,ZINC,"steel")
			rod(Vector3(2.287,1.269,.165),Vector3(2.287,1.269,.18),.017,ZINC,"steel",8)
		22:
			part(f,Vector3(0,.098,.0),.98,1.533,.039,Color("f6f5f2"),"metal")
			for s in [-1,1]:
				part(f,Vector3(.485*s,.093,.0),.03,1.572,.083,Color("aaa89b"),"enamel")
			for h in [.079,.831,1.619]:
				part(f,Vector3(.0,h,-.033),1.,.051,.08,Color("b1afa9"),"enamel")
			rod(Vector3(-.442,.159,-.075),Vector3(.439,1.603,-.075),.019,Color("bab5ac"),"enamel",6)
			part(f,Vector3(.394,.847,.041),.109,.158,.046,Color("8a8481"),"enamel")
			part(f,Vector3(.374,.91,.079),.073,.028,.049,Color("ebebe9"),"steel")
		15:
			for j in range(5):part(f,Vector3((j-2)*.20,-.111,0),.082,.225,2.752,GREY_STONE,"stone")
			for s in [-.762,.762]:
				part(f,Vector3(0,.101,s),1.004,.063,.151,DEEP,"steel")
				part(f,Vector3(0,.146,s),1.004,.089,.057,DEEP,"steel")
				part(f,Vector3(0,.215,s),1.004,.043,.082,LIGHT,"steel")

const GREY_STONE := Color("887f72")
