extends "res://game/streets/tolstogo_blocks.gd"
## Stair cores, recessed windows, loggias and penthouses. Faces are measured
## from each mapped wall, including the returns around the courtyard at 33.

const HOMES := {
	"k11":    ["cabca2","997b64","brickw",3.09,"bbgaw"],
	"k11a":   ["b48a76","926e5a","brickw",3.14,"pwawr"],
	"kl20a":  ["c9b9a2","847362","brickw",3.07,"owabq"],
	"k18":    ["dcc68d","866445","ks_precast",3.17,"wwpww"],
	"k10":    ["d8c592","4b4d50","ks_precast",3.2,"wwwww"],
	"k16":    ["e6e4dc","84705c","ks_precast",3.13,"wwpww"],
	"k20":    ["d6bf84","883e36","ks_precast",3.18,"wpwwp"],
	"k23":    ["bcae93","783235","ks_precast",3.09,"babwg"],
	"k25":    ["c6d2c8","744139","ks_precast",3.1,"hwhhw"],
	"k25a":   ["c3c0ae","862f30","ks_precast",3.12,"abaqw"],
	"k27":    ["994733","873927","brickw",3.01,"wwwww"],
	"k27a":   ["d58955","7c4233","brickw",3.26,"wpsar"],
	"k30":    ["bfb097","7f3135","brickw",3.15,"abpwg"],
	"k31":    ["9c4938","773828","brickw",3.13,"wwppw"],
	"k31a":   ["a0543f","703c32","brickw",3.13,"pwwaw"],
	"k32":    ["ccbb9e","8e543e","brickw",3.13,"bbqab"],
	"k35a":   ["e3c179","9b6460","brickw",3.26,"bbbbb"],
	"kgr10":  ["bfb090","5e2b2c","ks_precast",3.11,"bpawq"],
	"kgr11":  ["e4e2d9","5e2b2c","ks_precast",3.16,"bwbgp"],
	# stone, plinth, surface, nominal bay pitch, panel colour sequence
	"g3":  ["c6b28a","62928d","ch_tile",3.17,"spwawpaws"],
	"g3a":  ["c9b68e","639d94","ks_precast",3.22,"pswawspwa"],
	"g4":  ["e8e6dd","a79e86","ch_tile",3.18,"pwaoo"],
	"g5":  ["dfbd63","827a6a","plaster",3.24,"wvwvwbv"],
	"g6":  ["e9e7de","9e715b","ch_tile",3.21,"bawbq"],
	"g8":  ["e9e7de","9d8b72","ch_tile",3.26,"bbwba"],
	"g9":   ["c9d3d8","8d8d8a","ks_precast",3.15,"wvwvw"],
	"g10":  ["eceae2","877667","ch_tile",3.14,"bbbwb"],
	"g11":  ["a9b7bd","818376","ks_precast",3.09,"aopwq"],
	"g13":  ["ecbf9f","a69786","ks_precast",3.16,"wpsqp"],
	"g16":  ["c6af8a","9d9182","brickw",3.13,"bgyra"],
	"g17":  ["929b9c","7d8080","ks_precast",3.17,"owags"],
	"g19":  ["d2ccbb","9d9a8b","ks_precast",3.12,"bwbwa"],
	"g19m": ["c9bfa4","2b4f9c","brickw",3.07,"wbwwb"],
	"g25":  ["cbbd9e","8a7a68","ch_tile",3.26,"ysyar"],
	"g27":  ["cfc7b3","7c786e","ch_tile",3.19,"bbpwa"],
	"g33":  ["d0cbb6","918477","brickw",3.08,"swgoa"],
	"g36":  ["ece8dc","958c7c","ks_precast",3.1,"wssag"],
	"g44w": ["d8ac8a","834f3d","plaster",3.34,"oww"],
	"g44":  ["d8ac8a","834f3d","plaster",3.34,"oww"],
	"g46":  ["cca782","d9d5c8","ch_tile_small",3.15,"psaaw"],
	"g48":  ["c5ad8b","ac8f77","brickw",3.09,"gwgbw"],
	"g50":  ["cbb595","907868","brickw",3.09,"sgpaw"],
	"kr2":  ["d3c9b6","2f3ea6","brickw",3.2,"wbwpb"],
	"kr4":  ["baa88f","8a4b3d","brickw",3.2,"bwbbw"],
	"kr5":  ["b3ada6","74383a","ch_silicate",3.6,"bwbbw"],
	"kr12": ["d8c069","8d897e","plaster",3.3,"bbbab"],
	"lm18": ["cfd0cb","77756f","ks_precast",3.05,"ppwpp"],
	"lm19": ["d8cfb9","a9a293","ks_precast",3.05,"bwpab"],
	"lm20": ["ab9b89","5b4b45","brickw",3.05,"bwbwg"],
	"h8":   ["a1978a","b59b94","ch_silicate",3.11,"bbwbr"],
	"h10":  ["a0958a","baa29b","ch_silicate",3.12,"bawaq"],
	"h12":  ["a0958a","baa29b","ch_silicate",3.12,"bbawa"],
	"h14":  ["96897a","8b8177","ch_silicate",3.12,"bwbba"],
	"h16":  ["a99684","852e32","brickw",3.07,"bbawb"],
	"h18":  ["beb697","815d50","ks_precast",3.16,"sypwp"],
	"h18w": ["bdb398","815d50","ks_precast",3.16,"psypw"],
	"h19d": ["5b3a35","3c3738","brickw",3.33,"wwwww"],
	"h20":  ["c7ac87","894c40","brickw",3.12,"brwas"],
	"h20a": ["c6aa87","873e32","brickw",3.09,"bwpwb"],
	"h21":  ["d5d4cb","867e67","ks_precast",3.21,"awaow"],
	"h22":  ["a39584","857a6e","brickw",3.15,"gwwps"],
}
const PANELS := {
	"s":Color("b7a688"),"p":Color("c9c0ac"),"w":Color("e1e2db"),"a":Color("939da4"),
	"b":Color("285493"),"q":Color("45699b"),"y":Color("c79d3f"),"r":Color("864237"),
	"v":Color("a3b3a8"),"g":Color("427454"),"o":Color("a7a09a"),
	# Extra shades of Gagarina 25.
	"t":Color("2a8a86"),"n":Color("5a4038"),"k":Color("d6cb92"),"l":Color("d2ab26"),
	"e":Color("a7a53f"),"f":Color("cdb95a"),"h":Color("98c2b3"),
	"m":Color("9a5535"),"x":Color("8f8574"),
}
# Blue balcony sheets by house, panoramas of May 2025.
const BLUES := {"kgr10":"2f3f92","kgr11":"2c3fa6","g6":"2f49a8","g8":"2f49a8","g10":"3a78cb","g27":"2e3f96",
	"kr2":"2f3ea6","kr4":"2c3cb0","kr5":"2a3c9c","kr12":"2b3a94"}
const FRONT_BAYS := {
	"k11":[3.41,-5.7,5.7], "k11a":[3.12,-6.27,6.27],
	"kl20a":[3.21,-6.14,6.14],
	# Koshevogo 10, atmos_s1154_b3. Two equal sections, the outer stacks mirrored.
	"k10":[6.2,-25.,-6.5,6.5,25.],
	"k18":[5.73,-17.8,-7.3,1.31,13.04],
	# Koshevogo 16, panoramas of 26 May 2025. The last stack is estimated.
	"k16":[6.6,-19.4,-1.4,8.6,26.],
	"k20":[5.96,-37.41,-28.3,-17.91,-8.25,4.35,15.04,25.89,35.22],
	"k23":[3.22,-37.1,-23.7,-8.1,7.23,21.64,35.8],
	"k25":[6.38,-19.93,1.32,22.17],
	"k25a":[3.17,-37.41,-22.1,-7.69,6.42,22.11,36.57],
	"k27":[4.23,-17.66,-9.13,-2.14,2.14,9.23,17.66],
	"k27a":[3.72,-6.02,6.02],
	"k30":[4.35,-38.1,-30.37,-15.73,-4.88,12.41,23.33,37.23,48.26],
	"k31":[7.61,0.], "k31a":[6.07,.13],
	"k32":[5.94,-26.48,-18.04,-3.78,4.23,19.1,27.17],
	"k35a":[4.34,-6.89,6.89],
	# Griboedova, May 2025. No. 10: the first six are measured, the others mirrored.
	"kgr10":[3.23,-39.4,-26.6,-19.,-5.2,3.3,17.2,26.6,39.4],
	# No. 11: measured from -17.8 to 4.9, the rest repeats the section.
	"kgr11":[3.4,-39.4,Vector2(-32.2,5.1),Vector2(-26.6,5.1),-17.8,-7.3,Vector2(-.7,5.1),Vector2(4.9,5.1),11.5,22.,Vector2(31.,5.1),Vector2(36.6,5.1),43.9],
	# Width and centres of balcony stacks in the reference street view.
	"g3":[5.9,-8.32,8.52],"g3a":[5.94,-8.48,8.6],
	"g4":[3.21,-25.13,-13.48,11.62,24.53],
	"g5":[5.72,-40.46,-24.99,-8.01,8.14,24.4,40.46],
	"g6":[4.78,-25.61,-12.56,6.42,19.37,26.14],
	"g8":[4.71,-26.91,-14.86,5.75,18.64,27.56],
	"g9":[5.16,-28.3,-13.7,3.8,20.18,28.59],
	"g10":[4.53,-51.5,-39.2,-28.1,-16.3,-5.7,5.24,16.3,27.7,39.12,51.57],
	"g11":[3.01,-25.42,-9.6,6.33,21.8],
	"g13":[4.9,-25.8,-12.91,7.23,21.3],
	"g16":[5.14,-55.14,-49.09,-28.62,-22.57,-1.84,4.21,24.82,30.87,51.38,57.43],
	"g17":[3.03,-23.3,-6.84,8.6,24.2],
	"g19":[4.86,-24.8,-8.1,8.1,24.1],
	"g19m":[4.12,-10.65,7.76],"g25":[3.6,-10.3,10.3],
	"g27":[4.88,-46.5,-33.5,-13.,-.31,18.66,31.9,45.6],
	"g33":[3.03,-61.1,-45.5,-29.3,-13.2,2.77,18.8,34.41,50.4,65.62],
	"g36":[3.2,-41.24,-26.6,-11.33,4.35,20.34,35.6],
	"g46":[3.04,-26.25,-9.78,6.75,23.2],
	"g48":[3.05,-40.6,-24.61,-8.,8.15,24.4,40.72],
	"g50":[3.14,-39.84,-23.61,-7.77,8.09,24.33,40.4],
	"kr2":[3.5,-15.6,-6.8,16.,25.],
	"kr4":[3.6,-40.6,-26.,-16.2,-1.6,8.2,22.9,32.7],
	"kr5":[3.4,Vector2(-45.,5.1),-38.3,-28.,Vector2(-21.2,5.1),4.4,Vector2(11.2,5.1),Vector2(19.8,5.1),26.5,36.8,Vector2(43.6,5.1)],
	"kr12":[3.5,-27.5,-7.1,4.3,11.,27.5],
	"lm18":[7.4,-35.1,-23.3,-7.6,4.1,19.9,31.7,47.2],
	"lm19":[3.1,-41.8,-27.,-12.7,1.7,16.,30.4,43.4],
	"lm20":[3.1,-43.4,-30.6,-21.,-11.,11.4,21.8,31.4,43.2,58.4],
	"h8":[3.08,-26.6,-20.4,-10.65,-4.32,20.63,27.07],
	"h10":[3.03,-45.2,-32.2,-29.12,-16.63,-13.43,-.82,2.28,15.2,18.41,31.,34.5,44.91],
	"h12":[3.03,-45.38,-32.64,-29.11,-16.53,-13.18,-.81,2.36,15.2,18.62,31.2,34.56,45.26],
	"h14":[3.03,-44.3,-32.29,-28.57,-16.67,-12.93,-.33,2.94,15.1,18.49,31.12,34.77,45.2],
	"h16":[3.15,-29.36,-23.21,-11.3,-5.14,6.6,12.74,23.1,29.6],
	"h18":[4.52,-37.4,-25.4,-17.04,-9.62,1.58,15.75,22.17,31.31,40.77],
	"h19d":[4.96,-18.48,-9.71,7.77,17.92],
	"h20":[3.15,-41.5,-31.7,-21.7,-12.53,-2.61,8.22,18.42,28.43,38.46],
	"h20a":[2.92,-3.95,3.54],
	"h21":[4.75,-56.7,-41.1,-24.68,-8.13,8.35,24.64,41.08,56.5],
	"h22":[5.49,-26.65,-9.36,8.27,25.81]
}
# Balcony panels from the second floor up, by the position of the stack.
const STACK_PANELS := {
	"k10":{-25.:"ewfw",-6.5:"ewfw",6.5:"ewfe",25.:"wewf"},
	"kgr10":{-39.4:"babb",-26.6:"gaab",-19.:"nabw",-5.2:"bbwt",3.3:"nwww",17.2:"awww",39.4:"yabw"},
	"kgr11":{-17.8:"wwwb",-7.3:"wbaw",-.7:"awaw",4.9:"awaw"},
}
const RED_BANDS := ["h8","h10","h12","h14"]
const GABLES := {
	"k23":[2.33,3.54], "k27":[2.2,4.65], "k32":[-2.67,4.35],
	# End balconies are intentionally offset on just one corner of the house.
	"g3":[-3.66,5.57],"g3a":[3.49,5.64],"g9":[2.6,5.78],
	"g13":[2.54,5.91],"g19":[2.84,5.62],"g25":[-2.74,5.01],
	"g27":[2.57,4.72],"g48":[-2.43,4.94],"g50":[-2.48,4.97],
	"h8":[2.64,3.53],"h10":[2.81,3.5],"h12":[2.71,3.52],
	"h14":[2.8,3.51],"lm20":[-.2,3.3],"h19d":[-3.25,4.49],
}
# Gagarina 25, balcony panels from the ground floor up: outer column, two wide
# loggias, outer column. Middle block from pan:cga25, the block next to the
# square from pan:av_s1111. Only the first column of the far block is close
# enough to read, its other three are approximate.
const G25_PANELS := [
	["btabn","nwyyp","apntl","bnpaa"],
	["wttaa","wxxty","kyyly","bwpmw"],
	["wbwmn","wytna","taxbb","bsyaw"],
]
const G25_WIDTH := 6.05
var props := {}
var g25_block := -1
var g25_front := false

func start() -> void:
	if not t.mats.has("ks_precast"):
		super.start()
	else:
		materials(1982)
	old_brick()
	# Facing tiles of the panel blocks with their dark mortar joints.
	for row: Array in [["ch_tile",Vector2(.76,.73),.026],["ch_tile_small",Vector2(.46,.42),.04]]:
		if t.mats.has(row[0]):continue
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://game/sh/cladding.gdshader")
		tile.set_shader_parameter("pitch",row[1])
		tile.set_shader_parameter("joint_tone",.24)
		tile.set_shader_parameter("seam",row[2])
		t.mats[row[0]] = tile

func finish() -> void:
	super.finish()
	tall_grass()
	for kind: String in props:
		t.many(t.shape(_street_item.bind(kind)),props[kind],[],204. if kind!="fence" else 156.)

func item_at(kind: String,f: Transform3D) -> void:
	props.get_or_add(kind,[]).append(f)

func street_frame(b: Dictionary) -> Transform3D:
	var r: Array = b.cg_frame
	return Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))

func elevation(f: Transform3D,row: Array) -> Transform3D:
	return pos(f,row[0],0,row[1],-row[3])

func footprint(b: Dictionary,f: Transform3D) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for edge: Array in b.cg_edges:
		polygon.append(Town.v2(elevation(f,edge)*Vector3(-edge[2]*.5,0,0)))
	# Both the core and the outer districts defer surveyed contours here.
	t.block(polygon)
	return polygon

func address(f: Transform3D,key: String,x: float,y: float) -> void:
	var road := "ГАГАРИНА" if key.begins_with("g") else "ЧАЙКОВСКОГО"
	var n := key.substr(1).replace("a","А").replace("b","Б").replace("d","Д").trim_suffix("w")
	if key.begins_with("k"):road = "КОШЕВОГО"
	if key.begins_with("lm"):
		road = "ЛЕРМОНТОВА"
		n = key.substr(2)
	if key.begins_with("kr"):
		road = "КРУПСКОЙ"
		n = key.substr(2).replace("a","А")
	if key.begins_with("kgr"):
		road = "ГРИБОЕДОВА"
		n = key.substr(3)
	if key=="kl20a":
		road = "ЛЕРМОНТОВА"
		n = "20А"
	match key:
		"g3a":
			road = "АГАДУЛЛИНА"
			n = "1"
		"g44w":
			road = "ТУКАЯ"
			n = "32"
		"g19m":
			road = "ДОБРОЛЮБОВА"
			n = "11"
		"g9s","g50s","h19s","h22s":
			return
	porch_marker(f,road,n,x,y,.126)

func _street_item(kind: String) -> void:
	var f := Transform3D.IDENTITY
	if kind=="porch_wave":
		porch_wave()
		return
	if kind=="k_cast":
		# The original pale aggregate balcony panels have repeated
		# recessed lozenges. One short section is shared along the row.
		part(f,Vector3(0,0,0),2.88,.831,.051,Color("c9c7bc"),"stone")
		for y: float in [-.027,.834]:
			part(f,Vector3(0,y,.041),2.93,.071,.171,MILK,"stone")
		for i in 8:
			for j in 2:
				var p := Vector3((i-3.5)*.352,.219+.392*j,.036)
				var up := Vector3(.0,.158,.0)
				var side := Vector3(.143,.0,.0)
				var tip := p+B*.098
				for v in [[up,-side],[-side,-up],[-up,side],[side,up]]:
					t.quad("stone",p+v[0],p+v[1],tip,tip,MILK,Rect2(.0,.0,.23,.197))
		return
	if kind.begins_with("porch"):
		var shade := {"porch":Color("686f70"),"porch_turquoise":Color("157f8e"),
				"porch_ochre":Color("8c5940"),"porch_burgundy":Color("824038")}
		var tint: Color = shade[kind]
		for s: float in [-1.,1.]:
			part(f,Vector3(s*.843,.126,.041),.228,2.391,.319,CONCRETE,"stone")
			rod(Vector3(s*1.11,1.936,.121),Vector3(s*1.11,2.591,1.175),.033,PEWTER,"steel",7)
		part(f,Vector3(0,-.741,.746),2.69,.881,1.533,CEMENT,"stone")
		part(f,Vector3(0,.122,.782),2.79,.047,1.619,CONCRETE,"stone")
		part(f,Vector3(0,.162,.042),1.517,2.28,.197,SMOKE,"enamel")
		part(f,Vector3(0,.195,.112),1.413,2.18,.114,GRAPHITE.lightened(.07),"enamel")
		part(f,Vector3(-.212,.19,.175),.018,2.174,.018,SMOKE,"enamel")
		part(f,Vector3(-.086,1.121,.191),.036,.35,.052,SILVER,"steel")
		part(f,Vector3(-.481,1.301,.219),.192,.353,.075,ALU,"steel")
		for i in 4:
			part(f,Vector3(-.481,1.343+i*.048,.262),.102,.021,.021,SMOKE)
		var canopy := pos(f,0,2.73,0).rotated_local(R,.094)
		part(canopy,Vector3(0,0,.814),2.92,.133,1.744,tint,"metal")
		part(canopy,Vector3(0,-.027,1.681),3.,.202,.079,tint,"metal")
		part(canopy,Vector3(0,-.036,1.71),3.02,.043,.081,SILVER,"enamel")
		part(f,Vector3(.0,2.528,.883),.481,.046,.179,MILK)
		part(f,Vector3(.0,2.487,.884),.374,.041,.149,IVORY)
		return
	if kind=="bench":
		for s: float in [-1.,1.]:
			part(f,Vector3(.641*s,-.14,.0),.108,.571,.44,GRAPHITE,"enamel")
			part(f,Vector3(.641*s,.419,-.194),.074,.391,.065,GRAPHITE,"enamel")
		for i in 3:
			part(f,Vector3(0,.431,(i-1)*.168),1.95,.069,.151,LEAF,"planks")
		for i in 2:
			part(f,Vector3(0,.582+i*.15,-.184),1.95,.135,.071,LEAF,"planks")
		return
	if kind=="fence":
		for s: float in [-1.,1.]:
			part(f,Vector3(.967*s,-.247,0),.058,1.983,.061,LEAF,"enamel")
		for i in 8:
			part(f,Vector3(.235*(i-3.5),.179,0),.026,1.44,.023,LEAF,"enamel")
		for y: float in [.177,1.59]:
			part(f,Vector3(0,y,0),1.973,.054,.064,LEAF,"enamel")
		for s: float in [-1.,1.]:
			rod(Vector3(-.914,.873-s*.649,.024),Vector3(.914,.873+s*.649,.024),.019,LEAF,"enamel",5)
		return
	if kind=="window_guard":
		for q in 9:
			part(f,Vector3((q-4)*.188,0,0),.024,1.51,.021,Color("69635a"),"enamel")
		for y: float in [.038,.638,1.431]:
			part(f,Vector3(0,y,0),1.635,.031,.028,Color("69635a"),"enamel")
		return
	push_error("Missing street item "+kind)

func _stair(f: Transform3D,key: String,x: float,num: int,seat: bool) -> void:
	var door := pos(f,x,.0,.11)
	var item := "porch"
	if key in RED_BANDS and key!="h14":item = "porch_wave"
	elif key=="h14" or key in ["k25a","kgr10","kgr11"]:item = "porch_turquoise"
	elif key in ["h19d","h16","h18","h18w"]:item = "porch_burgundy"
	elif key in ["g16","g33","g44","g19m"]:item = "porch_ochre"
	item_at(item,door)
	t.add_deck(pos(door,0,0,.811),2.79,1.66,door.origin.y+.166)
	t.small_lamp(door*Vector3(0,2.44,.933),.144)
	add_part("service",pos(door,1.21,.84,.05))
	if num<=3 or key in FRONT_BAYS and key in RED_BANDS:
		part(door,Vector3(-1.296,1.522,.047),.532,.224,.036,INDIGO,"enamel")
		letters(str(num),pos(door,-1.296,1.633,.072),.115 if num<10 else .201,.148,IVORY,.007)
	if seat and key in ["h10","h12","h14","g19","h19d","g6","g5","g27"]:
		var seat_frame := ground_frame(door,-3.22,1.23)
		item_at("bench",seat_frame)
		t.rail(Town.v2(seat_frame*Vector3(-.84,0,0)),Town.v2(seat_frame*Vector3(.84,0,0)))

func _gap(plan: Array,left: float,right: float,pitch: float,blank := false) -> void:
	if left+.01>=right:return
	if right-left<1.88 or blank:
		plan.append([left,right,"blind"])
		return
	var count := maxi(1,roundi((right-left)/pitch))
	for i in count:
		plan.append([lerpf(left,right,float(i)/count),lerpf(left,right,float(i+1)/count),"room"])

func _layout(key: String,r: Array) -> Array:
	var a: float = r[3]
	var w: float = r[2]
	var left := -w*.5
	var right := w*.5
	var front := cos(a)>.91
	if r.size()>5:return [[left,right,"blind"]]
	var end_ := absf(sin(a))>.91
	var pitch: float = HOMES[key][3]
	var features := []
	for u: float in r[4]:
		features.append([u,3.319,"door"])
	if w<3.09:
		return [[left,right,"blind"]]
	# At No. 19 a single column of small windows borders the blue bays.
	if end_ and key in ["k25a","kgr10","kgr11","k30","k18","k20"] and w>10.9 and r[4].is_empty():
		return [[left,-3.17,"blind"],[-3.17,0.,"room"],[0.,3.17,"room"],[3.17,right,"blind"]]
	if key=="lm19" and sin(a)*1.>.9:
		# End wall towards Lermontova.
		return [[left,-3.05,"blind"],[-3.05,-.35,"room"],[-.35,2.3,"room"],[2.3,right,"blind"]]
	if end_ and key in ["k27a","k31","k31a","k35a"] and w>11.26 and r[4].is_empty():
		return [[left,left+2.18,"room"],[left+2.18,right,"blind"]]
	if end_ and key=="g19" and w>11.72 and r[4].is_empty():
		return [[left,-3.19,"blind"],[-3.19,-.571,"room"],[-.571,right,"bay"]]
	if front and FRONT_BAYS.has(key) and (key!="g33" or r[1]>0.):
		var bays: Array = FRONT_BAYS[key]
		for i in range(1,bays.size()):
			# A pair holds the offset and a width of its own.
			var own: bool = bays[i] is Vector2
			var x: float = (bays[i].x if own else bays[i])-r[0]
			var wide_: float = bays[i].y if own else bays[0]
			if absf(x)+wide_*.5<w*.5-.19:
				features.append([x,wide_,"bay"])
		if key=="g25":
			features.append([-.5*G25_WIDTH,G25_WIDTH,"bay"])
			features.append([.5*G25_WIDTH,G25_WIDTH,"bay"])
	elif key=="h19d" and end_ and w>29.9:
		for u: float in [-13.84,-2.14,5.42]:
			features.append([u,6.244,"bay"])
	elif end_ and GABLES.has(key) and w>10.9 and r[4].is_empty():
		var g: Array = GABLES[key]
		features.append([g[0],g[1],"bay"])
	elif end_ and key in ["g33","h19d"] and w>22. and r[4].is_empty():
		var count := maxi(1,roundi(w/15.5))
		for j in count:
			features.append([w*((j+.5)/count-.5),3.29,"bay"])
	elif key=="h18w" and (absf(a)>2.94 or w>10. and r[4].is_empty()) and not end_:
		features.append([0.,minf(4.73,w-1.11),"bay"])
	# Plain end walls carry the mosaic, the flag or just two small lights.
	var end_wall := end_ and w<17.3 and features.is_empty()
	if (key=="g19m" and end_) or (key=="h18w" and end_ and sin(a)>.0 and r[0]<-16.):
		return [[left,right,"blind"]]
	if end_wall:
		if w<6.4 or key in ["g13","h18"]:return [[left,right,"blind"]]
		var offset := 1.693 if sin(a)>0 else -1.693
		return [[left,offset-1.47,"blind"],[offset-1.47,offset+1.47,"room"],[offset+1.47,right,"blind"]]
	var result := []
	features.sort_custom(func(x:Array,y:Array)->bool:return x[0]<y[0])
	var start := left
	for col: Array in features:
		var half_width: float = col[1]*.5
		var l: float = col[0]-half_width
		var h: float = col[0]+half_width
		if l<start-.021 or h>right+.021:continue
		_gap(result,start,l,pitch)
		result.append([l,h,col[2]])
		start = h
	_gap(result,start,right,pitch)
	return result

func _red_panel(f: Transform3D,x0: float,x1: float,y0: float,h: float,u: float,ww: float) -> void:
	# The red courses run on between the windows as one band per storey.
	var a := y0+.758
	var b := y0+h-.592
	if ww<=0.:
		plane(f,x0,x1,a,b,BAND_RED,"ch_silicate",.012)
		return
	plane(f,x0,u-ww*.5-.042,a,b,BAND_RED,"ch_silicate",.012)
	plane(f,u+ww*.5+.042,x1,a,b,BAND_RED,"ch_silicate",.012)

func _loggia(f: Transform3D,key: String,p: Array,c: Color,mat: String,
		index: int,low: float,h: float,j: int,count: int) -> void:
	var x0: float = p[0]
	var x1: float = p[1]
	var width := x1-x0
	var u := (x0+x1)*.5
	var code: String = HOMES[key][4]
	var seed_ := (index*3+int(absf(f.origin.x)*.71))%code.length()
	var tag := code[(j+seed_)%code.length()]
	if key in ["g19","h8","h10","h14","g10","h16"] and j==1:tag="b"
	if key in ["g6","g8"] and j==count-1:tag="b"
	if key=="g19" and width>6.1:tag="w" if j%2==0 else "b"
	if key=="g16" and j==0:tag="b"
	# White loggias, a turquoise one on the top floor of the end wall.
	if key=="g13":tag="t" if j==count-1 and width>5.5 else "w"
	if g25_front:
		tag=G25_PANELS[g25_block][0 if u<-7. else 1 if u<0. else 2 if u<7. else 3][j]
	if STACK_PANELS.has(key) and j>0:
		for spot: float in STACK_PANELS[key]:
			if absf(spot-u)<.6:tag = STACK_PANELS[key][spot][j-1]
	var colour: Color = PANELS[tag]
	if tag=="b" and BLUES.has(key):colour = Color(BLUES[key])
	var style := "closed"
	if tag=="o":style="open"
	elif g25_front:style="vinyl" if tag in ["w","t","k","p"] else "aluminium"
	elif (index+j*3)%5==0:style="aluminium"
	elif tag=="w" or tag=="p":style="vinyl"
	if key=="k10":style = "vinyl"
	var wide := width>4.11
	# Green loggia on the ground floor, brown porch under a stack.
	var ground_bay := key=="kgr11" and j==0 and absf(u+.7)<.6
	if ground_bay:colour = Color("2f6a4a")
	if key=="kgr10" and j==0 and absf(u+19.)<.6:
		plane(f,x0,x1,low,low+h,c,mat)
		var gate := pos(f,u,.0,.11)
		item_at("porch_burgundy",gate)
		t.add_deck(pos(gate,0,0,.811),2.79,1.66,gate.origin.y+.166)
		return
	if not ground_bay and (key=="k35a" and j==1) or not ground_bay and j==0 and (key in ["kr2","kr4","kr12","k27","k27a","k31","k31a","k35a","k11","k11a","kl20a","k25","k25a","k23","kgr10","kgr11"] or key in RED_BANDS or key in ["g3","g3a","g44","h16","h19d","h20","h22"]):
		var ww := 2.096 if wide else 1.49
		opening(f,x0,x1,low,low+h,u,low+.772,ww,1.483,c,mat,2 if wide else 0)
		if key in RED_BANDS and key!="h14":
			_red_panel(f,x0,x1,low,h,u,ww)
			if index%4==1:item_at("window_guard",pos(f,u,low+.772,.11).scaled_local(Vector3(ww/1.635,1.,1.)))
		return
	if style=="open":
		var d := minf(1.105,width*.32)
		var m := x0+d+.23
		opening(f,x0,m,low,low+h,x0+.142+d*.5,low+.08,d,2.175,c,mat,1)
		opening(f,m,x1,low,low+h,(m+x1)*.5,low+.783,minf(2.04,x1-m-.28),1.473,c,mat)
	else:
		plane(f,x0,x1,low,low+h,c,mat)
	var depth := .868 if wide else .966
	if key=="h19d":depth = 1.11
	if key in ["k27","k31","k31a"]:depth = .646
	balcony(pos(f,u,low+.011,.008),width*.962,colour,style,j==count-1,depth,h)
	if key=="g17" and j==count-1:
		# White slabs over the top loggias, panorama of May 2025.
		part(f,Vector3(u,low+h-.12,.62),width+1.6,.16,1.35,IVORY,"plaster")
	if key=="k10":_k10_loggia(f,u,width,low,depth,j,count,h,c)
	if key=="k16" and wide and j==0:_void(f,u,width,low,depth)
	if key in ["k20","k18","k16"] and wide:
		for side: float in [-1.,1.]:
			var cast := pos(f,u+side*width*.237,low+.125,depth*1.117+.07)
			item_at("k_cast",cast.scaled_local(Vector3(width*.466/2.88,1.,1.)))
	if key=="g19" and width>6.1 and j==0:
		part(f,Vector3(u,-.227,.514*depth),width*.963,low+.234,depth,colour,"enamel")
	if wide:
		# Wide multi-apartment loggias have masonry piers separating the
		# glazing. They also hide the unpainted ends of the floor slabs.
		var pier := Color("a3b3a8") if key=="g5" else c.lightened(.025)
		for s: float in [-1.,1.]:
			part(f,Vector3(u+s*(width*.5-.061),low-.067,.498*depth),
					.173,h+.025,1.13*depth,pier,"plaster" if key=="g5" else "brickw")
		if style!="open":
			part(f,Vector3(u,low+1.024,1.106*depth),.105,1.682,.096,IVORY,"enamel")

## Concrete edging of the bed along the wall towards the street.
func _low_edge(f: Transform3D,b: Dictionary) -> void:
	var v: float = float(b.cg_frame[3])*.5+2.6
	for i in 11:
		var x := -15.+i*3.05
		var g := ground_frame(f,x,v)
		part(g,Vector3(0,-.5,0),3.03,.86,.3,Color("8f897f") if i%3 else Color("9b958a"),"stone")


## Koshevogo 10: raised frames on the parapets, dark slab edges, ribbed dark
## sheets down to the ground under the lowest loggia.
func _k10_loggia(f: Transform3D,u: float,w: float,low: float,depth: float,j: int,count: int,h: float,c: Color) -> void:
	var z := depth*1.117+.03
	var dark := Color("4b4d50")
	part(f,Vector3(u,low-.3,z*.5),w*.96,.34,z+.02,dark,"plaster")
	var line := Color("c9c9bf")
	for s: float in [-1.,1.]:
		var m := u+s*w*.24
		for y: float in [.34,.72]:part(f,Vector3(m,low+y,z),w*.3,.035,.03,line,"plaster")
		for e: float in [-1.,1.]:
			for k: float in [-1.,1.]:
				var a := f*Vector3(m+e*w*.15,low+(.355 if k<0. else .738),z)
				rod(a,f*Vector3(m+e*(w*.15+.19),low+.547,z),.018,line,"plaster",4)
	ball(f*Vector3(u,low+.545,z),Vector3(.1,.1,.02),line,"plaster",6)
	if j==count-1:part(f,Vector3(u,low+h+.02,z*.5),w+.1,.12,z+.12,dark,"metal")
	if j>0:return
	part(f,Vector3(u,-.6,z*.5),w*.95,low+.35,z-.06,dark,"metal")
	var n := roundi(w/.2)
	for i in n:part(f,Vector3(u-w*.475+w*.95*(i+.5)/n,-.5,z-.02),.07,low+.2,.03,dark.lightened(.05),"metal")
	part(f,Vector3(u+.1,.85,z+.02),.55,.35,.02,Color("b9b7ae"),"metal")


## Dark space under the lowest loggias, tiled piers at both sides.
func _void(f: Transform3D,u: float,w: float,low: float,depth: float) -> void:
	plane(f,u-w*.5+.1,u+w*.5-.1,-2.1,low-.1,Color("4a4139"),"stone",.075)
	for s: float in [-1.,1.]:
		part(f,Vector3(u+s*(w*.5-.12),-2.1,.52*depth),.34,low+2.05,1.12*depth,Color("8d7963"),"stone")


func _wall(f: Transform3D,key: String,r: Array,base: float,h: float,count: int,
		start: int,planned: bool) -> int:
	var spec: Array = HOMES[key]
	var c := Color(spec[0])
	var plinth := Color(spec[1])
	var mat: String = spec[2]
	var w: float = r[2]
	var high := base+h*count
	panel_width = w/maxf(1.,roundf(w/float(spec[3])))
	if w<.07:return start
	if key=="g46" and w>60. and cos(r[3])>.9:_g46_shops(f,w,base)
	else:watertable(f,w,base,plinth)
	plane(f,-w*.5,w*.5,high,high+.452,c,mat)
	part(f,Vector3(0,high+.325,.045),w+.094,.139,.174,COPING,"enamel")
	var order := start
	var index := 0
	var banded := key in RED_BANDS and key!="h14"
	var plan := _layout(key,r)
	g25_front=key=="g25" and g25_block>=0 and cos(r[3])>.91
	for p: Array in plan:
		var x0: float = p[0]
		var x1: float = p[1]
		var u := (x0+x1)*.5
		var span := x1-x0
		if p[2]=="blind":
			plane(f,x0,x1,base,high,c,mat)
			if banded:
				for j in count:_red_panel(f,x0,x1,base+j*h,h,0.,0.)
			continue
		var stair: bool = p[2]=="door"
		var wide := (index%4==0 or key=="h19d") and span>2.65
		var ww := minf(span-.41,1.337 if stair else (2.115 if wide else 1.46))
		if stair:
			order += 1
			_stair(f,key,u,order,not planned and x0>4.7-w*.5)
		elif index%2==1 and base>.629 and key not in ["g44w","g46"]:
			grating(f,u,base-.474)
		for j in count:
			var low := base+j*h
			var tint := c
			var finish_ := mat
			if key in ["g44","g44w"]:
				tint = Color("dcb28d") if j>0 else Color("d6bea0")
				# On Gagarina only the end away from Tukaya has white upper floors.
				if key=="g44" and cos(r[3])>.9:
					tint = Color("e8e2d5") if j>0 and u<-7.8 else Color("dcb28d")
			elif key=="g5" and stair:
				tint = Color("f1e8d4")
			elif key=="h19d" and ((index+1)%5==0 or stair or j==0):
				tint = SAND
			elif key in ["g6","g8","g10"] and j==0:
				tint = Color("e2dace")
			if p[2]=="bay":
				_loggia(f,key,p,tint,finish_,index,low,h,j,count)
			elif j==0 and key=="g44w" and absf(r[1]-4.)<.08 and absf(u+6.21)<5.75:
				# The existing Rusalka entrance, displays and arch are built by Shops.
				plane(f,x0,x1,low,low+h,tint,finish_)
			elif j==0 and stair:
				plane(f,x0,x1,low,low+h,tint,finish_)
				if banded:_red_panel(f,x0,x1,low,h,u,1.2)
			else:
				var hh := 1.13 if stair else 1.495
				var sill := low+(.164 if stair else .782)
				if banded and stair:
					# Landing windows sit in the grey courses under the band.
					hh = .7
					sill = low+.03
				var kind := 0 if stair else (2 if wide else 1 if (index+j*3)%8==3 else 0)
				opening(f,x0,x1,low,low+h,u,sill,ww,hh,tint,finish_,kind)
				if banded:_red_panel(f,x0,x1,low,h,u,0. if stair else ww)
				if not stair and (j*7+index*3+int(absf(f.origin.z)))%39==1 and span>2.87:
					t.blocks.add(4,pos(f,u-.451,sill-.663,.187))
		if key=="g5" and index%5==1:
			part(f,Vector3(x0,base,.018),.28,high-base+.36,.119,IVORY,"plaster")
		index += 1
	if key=="g44" and cos(r[3])>.9:
		part(f,Vector3(-7.8,base-.1,.05),.62,h*count,.17,Color("a5583f"),"plaster")
	if key in ["g44","g44w"]:
		for j in [0,1,3]:
			part(f,Vector3(0,base+j*h-.157,.048),w+.202,.179,.146,CREAM,"plaster")
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(w*.5-.247),base,.044),.522,high-base+.17,.128,CREAM,"plaster")
	if key in ["g3","g3a"]:
		part(f,Vector3(0,base-.081,.03),w+.122,.123,.123,Color("98c5b7"),"plaster")
	if key=="k35a":
		part(f,Vector3(0,base+2.*h-.114,.037),w+.21,.226,.194,INDIGO,"enamel")
	if key in ["k27","k31","k31a","k27a"]:
		part(f,Vector3(0,base+h-.102,.063),w+.28,.166,.197,Color("ddc7ad"),"brickw")
		if key=="k27a":
			for x: float in [-w*.377,w*.377]:
				part(f,Vector3(x,base+h,.031),.365,h*(count-1)+.117,.076,Color("ecd1ae"),"brickw")
	if key in ["k30","k32"] and (absf(r[3])>1.36 or w>25.):
		gas_pipe(f,w,base+h-.235,1 if not r[4].is_empty() else 0)
	if w>11.26:
		downpipe(f,-w*.5+.337,high+.39)
		if w>29.7:downpipe(f,w*.5-.334,high+.39)
		if key in RED_BANDS:gas_pipe(f,w,base+h-.23,1 if not r[4].is_empty() else 0)
	if key=="h10" and not r[4].is_empty():band_front(f,w,base,h,r[4])
	if key=="h8" and cos(r[3])>.9:annex_8(ground_frame(f,-10.2,0.))
	return order

## Street plinth of Gagarina 46, May 2025: white split tile under a blue
## strip, a cafe with ochre walls and an arched canopy, and the blue and
## grey corner shop. Positions come from the panorama opposite no. 32A.
func _g46_shops(f: Transform3D,w: float,base: float) -> void:
	var m := w*.5
	var cobalt := Color("2f86d2")
	var ochre := Color("d79a5f")
	var grey := Color("a7a9a8")
	part(f,Vector3(0,-3.4,.0),w+.04,3.4+base,.05,CEMENT,"stone")
	plane(f,-m,4.5,-2.6,base,Color("e0ddd2"),"brickw",.071)
	part(f,Vector3((4.5-m)*.5,base-.03,.075),m+4.5,.09,.09,INDIGO,"enamel")
	# The cafe.
	plane(f,4.5,23.6,-2.6,base,ochre,"plaster",.074)
	part(f,Vector3(14.05,-2.4,.09),19.1,1.27,.07,CEMENT,"stone")
	for u: float in [7.9,11.3,20.2]:
		window(pos(f,u,-.63,.1),2.16,1.72,2,.0,COFFEE)
	for u: float in [6.1,9.6,18.3,22.6]:
		part(f,Vector3(u,-.63,.1),.86,1.72,.05,Color("a5633d"),"plaster")
	var gate := ground_frame(f,15.9,.12)
	gate.origin.y += .17
	flight(gate,2.6,1.35,1,.17,TAUPE,false)
	doors(pos(gate,0,.17,.05),1.46,2.2,2,COFFEE,.3,1.95)
	for s: float in [-1.,1.]:
		part(gate,Vector3(s*1.28,-.2,.36),.36,2.96,.72,ochre,"plaster")
	# Half-round canopy over the door, pale board under it.
	part(gate,Vector3(0,2.5,.42),2.9,.34,.86,Color("d9c98f"),"plaster")
	for i in 9:
		var a := PI*i/9.
		var b := PI*(i+1)/9.
		var p := gate*Vector3(-cos(a)*1.45,2.84+sin(a)*.62,.05)
		var q := gate*Vector3(-cos(b)*1.45,2.84+sin(b)*.62,.05)
		rod(p+gate.basis.z*.82,q+gate.basis.z*.82,.06,Color("8a6748"),"enamel",6)
		t.quad("plaster",p+gate.basis.z*.82,q+gate.basis.z*.82,q,p,Color("c98f5c"),Rect2(0,0,.4,.8))
	# The corner shop.
	plane(f,23.6,m+.02,-2.6,base+.06,grey,"cassette",.09)
	for band: Array in [[23.6,1.05],[27.05,1.25],[30.9,1.05],[32.9,.8]]:
		plane(f,band[0],band[0]+band[1],-2.6,base+.06,cobalt,"cassette",.105)
	window(pos(f,25.8,-.45,.12),1.5,1.35,2,.0,MILK)
	window(pos(f,32.35,-.45,.12),1.02,1.35,1,.0,MILK)
	var shop := ground_frame(f,29.4,.13)
	part(shop,Vector3(0,-.1,.0),2.86,2.62,.1,MILK,"enamel")
	doors(pos(shop,0,.1,.06),1.7,2.2,2,MILK,.3,1.9)
	for s: float in [-1.,1.]:pane(pos(shop,s*1.13,.35,.13),.42,1.95)
	flight(shop,3.1,1.1,1,.12,TAUPE,false)
	var board := pos(f,29.4,base-.72,.16)
	part(board,Vector3.ZERO,3.1,.72,.12,Color("3a5bd0"),"enamel")
	part(board,Vector3(0,.04,.05),1.95,.6,.09,Color("7c2f86"),"enamel")
	letters("OZON",pos(board,0,.5,.105),1.55,.36,IVORY,.02)

func _column_mural(f: Transform3D,w: float,top: float) -> void:
	# Two angular volutes and four long strips of pale ceramic tile on
	# the brick-red gable next to Gagarina 19.
	var facade := pos(f,0,.82,.039).scaled_local(Vector3(w/12.3,(top-.96)/18.,1))
	var cream := Color("ceb697")
	plane(facade,-4.52,4.52,0,17.92,Color("9d5940"),"brickw")
	for i in 4:
		var x := (i-1.5)*1.01
		plane(facade,x-.246,x+.246,0,12.43,cream,"brickw",.016)
	plane(facade,-3.39,3.39,15.77,16.22,cream,"brickw",.016)
	plane(facade,-2.89,2.89,14.46,14.86,cream,"brickw",.016)
	for sign_: float in [-1.,1.]:
		var hand := facade.scaled_local(Vector3(sign_,1.,1.))
		# Keep winding positive on both sides of the ceramic pattern.
		for b: Array in [[3.06,12.42,3.62,15.79],[1.16,12.42,3.08,12.97],
				[1.16,12.93,1.69,14.46],[2.43,13.34,2.89,14.48],[2.04,13.34,2.5,13.77]]:
			var mid: float = (b[0]+b[2])*.5
			part(hand,Vector3(mid,b[1],.008),b[2]-b[0],b[3]-b[1],.029,cream,"brickw")
	var vestibule := pos(f,1.32,0,.109)
	part(vestibule,Vector3(0,-.413,.836),3.716,2.721,1.649,INDIGO,"metal")
	var pitch := pos(vestibule,0,2.983,0).rotated_local(R,.397)
	part(pitch,Vector3(0,0,.9),3.889,.142,1.941,INDIGO,"metal")
	for s: float in [-1.,1.]:
		var p := vestibule*Vector3(1.853*s,2.26,0)
		t.quad("metal",p,p+U*.791,p+vestibule.basis.z*1.664,p+vestibule.basis.z*1.664,INDIGO,Rect2(0,0,1.667,.791))
	t.rail(Town.v2(vestibule*Vector3(-1.85,0,1.637)),Town.v2(vestibule*Vector3(1.85,0,1.637)))
	for s: float in [-1.,1.]:
		t.rail(Town.v2(vestibule*Vector3(s*1.85,0,0)),Town.v2(vestibule*Vector3(s*1.85,0,1.637)))

func _flag_mural(f: Transform3D,w: float,h: float) -> void:
	var colors := [Color("c9c4af"),Color("326199"),Color("aa3f3d")]
	# The flag fills only the upper corner, below it is a faded blue patch.
	var width := minf(w*.62,5.4)
	var left := -w*.5+.5
	for j in 3:
		for i in 23:
			var a := float(i)/23.
			var b := float(i+1)/23.
			var y0 := h-4.6+2.*a+.38*sin(a*TAU-1.2)-j*.62
			var y1 := h-4.6+2.*b+.38*sin(b*TAU-1.2)-j*.62
			var p := f*Vector3(left+width*a,y0,.029)
			var q := f*Vector3(left+width*b,y1,.029)
			t.quad("plaster",p,q,q+U*.62,p+U*.62,colors[j],Rect2(width*a,j,width/23.,.62))
	plane(f,left+.3,left+2.6,h-9.9,h-8.,Color("6d8fb0"),"plaster",.02)

func _angle_roof(b: Dictionary,y: float) -> void:
	# Two hips meet along the same diagonal as the masonry at Gagarina 44
	# and Tukaya 32. The western wall has a 4.5 m offset behind the shop.
	var corners := []
	for p: Array in b.poly:
		corners.append(Vector3(p[0],y,p[1]))
	var start := 3 if b.cg=="g44" else 0
	var end_ := 1 if b.cg=="g44" else 4
	var last := corners.size()
	var ridge: Vector3 = (corners[start]+corners[(start+1)%last])*.5+U*1.126
	var tip: Vector3 = (corners[end_]+corners[end_+1])*.5+U*1.126
	tip = tip.move_toward(ridge,6.13 if b.cg=="g44" else 8.114)
	for i in last:
		if i==start:continue
		var a: Vector3 = corners[i]
		var z: Vector3 = corners[(i+1)%last]
		var c: Vector3 = ridge if (i+1)%last==start else tip
		var d: Vector3 = ridge if i==(start+1)%last else tip
		var uv := Rect2(0,0,a.distance_to(z),a.distance_to(d))
		if (z-a).cross(d-a).y>0.:t.quad("metal",a,z,c,d,Color(b.roof),uv)
		else:t.quad("metal",z,a,d,c,Color(b.roof),uv)
		rod(a,z,.082,COPING,"enamel",7)
	rod(ridge,tip,.084,RIDGE,"enamel",7)

# Three blocks, each about a storey half higher than the last one.
func _climbing(b: Dictionary,f: Transform3D) -> void:
	var levels: Array = b.levels
	var count := levels.size()
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	var span := w/count
	for i in count:
		var x := (i+.5)*span-.5*w
		var g := pos(f,x,0,0)
		g.origin.y=levels[i]
		var part_ := b.duplicate()
		part_.erase("levels")
		part_.cg_frame=[g.origin.x,g.origin.z,span,d,b.cg_frame[4]]
		var rows := []
		for row: Array in b.cg_edges:
			if absf(sin(row[3]))<.5:
				var doors_ := []
				for u: float in row[4]:
					# Door positions run along the wall, reversed at the back.
					var at := u*cos(row[3])-x
					if absf(at)<span*.5:doors_.append(at*cos(row[3]))
				rows.append([0.,row[1],span,row[3],doors_])
			else:
				var edge := [signf(row[0])*span*.5,row[1],row[2],row[3],row[4]]
				if i!=(0 if row[0]<0. else count-1):edge.append(true)
				rows.append(edge)
		part_.cg_edges=rows
		g25_block=i
		var outline := PackedVector2Array()
		for edge: Array in rows:outline.append(Town.v2(elevation(g,edge)*Vector3(-edge[2]*.5,0,0)))
		home(part_,g,outline)
	g25_block=-1
	g25_front=false

func home(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	if b.has("levels"):
		_climbing(b,f)
		return
	var key: String = b.cg
	if TL_LOOK.has(key):
		tolstogo(b,f,polygon)
		return
	var n := int(b.lv)
	var base := .789
	if key in ["g3","g3a"]:base = 1.74
	elif key in ["g19","h19d"]:base = 1.063
	elif key in RED_BANDS:base = .697
	elif key=="lm18":base = 2.4
	elif key=="kr5":base = 1.65
	elif key=="kr4":base = 1.4
	elif key=="kr2":base = .66
	elif key=="kr12":base = 1.25
	elif key=="lm19":base = 1.15
	elif key=="lm20":base = 1.9
	# Five storeys of flats above a plinth which becomes a full shop
	# storey where the street falls towards Tukaya.
	elif key=="g46":base = 1.71
	elif key=="k10":base = 1.6
	elif key=="k16":base = 1.05
	elif key=="kgr10":base = .98
	var h := 2.946 if key in ["g3","g3a","g44","g44w","h19d"] else FLAT_H
	var top := base+h*n+.451
	var order := 5 if key=="h18w" else 0
	# The layout already includes each surveyed seat and its collision.
	var planned: bool = t.yards.has(str(int(b.id)))
	var plaque := false
	for row: Array in b.cg_edges:
		if key in ["g44","g44w"] and absf(row[2]-17.927)<.04:continue
		var e := elevation(f,row)
		var width: float = row[2]
		if key=="h19d" and absf(sin(row[3]))>.9 and width>29.9:bowed_front(e,width,base,h,n)
		else:order = _wall(e,key,row,base,h,n,order,planned)
		if key=="g19m" and sin(row[3])<-.88:_column_mural(e,width,top)
		if key=="h18w" and sin(row[3])>.841 and row[0]<-16.:_flag_mural(e,width,top)
		if not plaque and g25_block<=0 and width>11. and cos(row[3])>.95 and row[4].is_empty():
			var x := width*.5-1.124
			if key in ["g44","g19","h8","h21"]:x = -x
			if key=="g46":address(e,key,-25.1,.61)
			else:address(e,key,x,base+2.357)
			plaque = true
		if width>10.9 and cos(row[3])<-.93 and n<7:
			for i in maxi(1,roundi(width/15.1)):
				var x := ((i+.57)/roundf(width/15.1)-.5)*width
				add_part("ventilator" if key not in RED_BANDS else "flue",pos(e,x,top-.041,-2.62))
	if key=="k16":_low_edge(f,b)
	flat_cap(polygon,f.origin.y+top-.014,Color(b.roof))
	if key in ["g3","g3a"]:
		part(f,Vector3(.0,top-.11,-2.15),5.08,2.61,4.77,Color("c9b9a2"),"brickw")
		part(f,Vector3(.0,top+2.46,-2.15),5.43,.168,5.09,Color("717775"),"metal")
		for j in 4:
			add_part("ventilator",pos(f,(j-1.5)*5.75,top-.196,3.76))
	if key in ["g44","g44w"]:_angle_roof(b,f.origin.y+top)
	if key in ["k27","k27a","k31","k31a","k35a","k11","k11a","kl20a"]:
		var x_size: float = b.cg_frame[2]
		var depth: float = b.cg_frame[3]
		var long_x := x_size>depth
		var r := f if long_x else f.rotated_local(U,PI*.5)
		roof(r,maxf(x_size,depth),minf(x_size,depth),top,1.24,Color(b.roof),false,Color(HOMES[key][0]))
		for v: float in [-.27,.27]:
			var cap := pos(r,v*maxf(x_size,depth),top-.051,1.75)
			part(cap,Vector3.ZERO,.627,1.709,.897,Color(b.roof),"brickw")
			part(cap,Vector3(.0,1.709,.0),.794,.113,1.04,COPING,"enamel")
	if key=="g5":
		roof(f,b.cg_frame[2],b.cg_frame[3],top,1.016,Color(b.roof))
