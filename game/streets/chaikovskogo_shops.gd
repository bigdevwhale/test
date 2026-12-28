extends "res://game/streets/chaikovskogo_homes.gd"
## Individual service buildings, schools, corner shops and entrance porches.
## Each shop opening uses the same axis as its steps, ramp and apron.

const PUBLIC := {
	# Finish, plinth, material, base, storey height, window pitch
	"g6a":  ["a55e46","744e3d","brickw",.46,3.55,3.29],
	"g9s":  ["a89078","867568","cassette",.63,3.91,3.12],
	"g17a": ["b3aa99","72665e","brickw",.43,3.78,3.12],
	"g23a": ["a3a5ab","62666b","cassette",.68,3.88,2.38],
	"g38a": ["cbc8bf","8a8680","cassette",.35,3.55,3.36],
	"g50s": ["e3dac6","3c5390","cassette",.89,3.77,3.36],
	"g51":  ["ccc6b0","785d3d","cassette",.53,3.42,3.68],
	"g52":  ["deb65c","3f6a5c","plaster",.72,3.09,3.23],
	"h3":   ["d5c090","715750","plaster",.89,3.43,3.73],
	"h4":   ["a25b45","754b3a","brickw",.59,3.34,3.1],
	"h6":   ["c6c3b6","99958d","plaster",.43,3.51,3.86],
	"h7":   ["bcb8a8","907f77","brickw",.28,3.01,4.32],
	"h9":   ["e3decf","a3a39c","plaster",.61,3.68,3.65],
	"h13":  ["dccc9a","967d5f","plaster",.94,3.56,3.14],
	"h14a": ["b0cdac","7a897e","plaster",.79,3.21,3.06],
	"h15":  ["d6dbd3","638068","cassette",.72,3.48,4.71],
	"h17":  ["c7c3ac","847a6b","slate",.54,3.26,3.19],
	"h19":  ["c4b799","69605a","plaster",.45,3.56,2.87],
	"h19s": ["96543b","715042","brickw",.38,3.52,3.43],
	"h19b": ["d8c8a9","815f4e","brickw",.73,3.15,3.61],
	"h22s": ["c9c4a8","62725d","metal",.35,2.95,2.59],
	"h25":  ["d9d3bb","927962","brickw",.19,3.07,3.77],
	"h26":  ["d5c7ac","8c4039","brickw",.65,3.29,3.43],
	"h27":  ["b7ae97","7f6d5f","plaster",.74,3.35,3.56],
	"h29":  ["bea379","77563c","brickw",.81,3.54,3.53],
	"h30":  ["8a6759","5d3a30","brickw",.45,3.7,3.9],
	"h30a": ["ad7954","755a42","brickw",.69,3.35,3.11],
	"h31":  ["d8d1c1","86705b","plaster",.78,3.38,3.73],
	"h32b": ["adc4ad","798878","slate",.42,3.67,3.95],
	"h35":  ["bdb599","7d7061","brickw",.72,3.53,3.46],
}
const ORANGE := Color("d67423")
const EMBER := Color("d04c12")
const CARMINE := Color("ba302b")
const MUSTARD := Color("e6ad3f")
const OCEAN := Color("336891")

func _nameboard(f: Transform3D,x: float,y: float,z: float,w: float,h: float,
		name_: String,bg: Color,ink: Color) -> void:
	var a := pos(f,x,y,z)
	part(a,Vector3(0,-.046,-.034),w+.094,h+.115,.139,SLATE,"enamel")
	part(a,Vector3(0,0,.056),w,h,.096,bg,"enamel")
	letters(name_,pos(a,0,h*.498,.117),minf(w*.909,name_.length()*h*.56),h*.534,ink,.028)

func _shop_wall(f: Transform3D,x0: float,x1: float,y0: float,top: float,
		wall: Color,trim: Color,pitch: float,transom: float) -> void:
	if x1<=x0+.2:return
	var w := x1-x0
	var n := maxi(1,roundi(w/pitch))
	var h := top-y0
	plane(f,x0,x1,y0,top,wall,"cassette")
	for i in n:
		var x := x0+w*(i+.5)/n
		pane(pos(f,x,y0,.083),w/n-.037,h,.07)
	for i in n+1:
		var x := x0+w*i/n
		part(f,Vector3(x,y0,.121),.079,h+.014,.102,trim,"enamel")
	for y: float in [y0,top]:
		part(f,Vector3((x0+x1)*.5,y-.027,.146),w+.12,.077,.131,trim,"enamel")
	if transom>0.:
		part(f,Vector3((x0+x1)*.5,y0+transom,.148),w+.087,.059,.073,trim,"enamel")

func _doors(b: Dictionary,f: Transform3D) -> void:
	var key: String = b.cg
	for gate: Array in b.get("cg_shops",[]):
		var face := elevation(f,b.cg_edges[gate[0]])
		var q := pos(face,gate[1],0,.691 if key=="h30" else .123)
		var width: float = gate[2]
		var depth: float = gate[3]
		var n := int(gate[4])
		var ramp := int(gate[5])
		var h := .157*n
		var steel := PEWTER
		if key in ["g6a","g51"]:steel = COCOA
		if key in ["g50s","h25","h22s"]:steel = OCEAN
		if key in ["g38a","g23a"]:steel = GRAPHITE
		var glass_doors := key not in ["h13","h19s","h25","h30a"]
		var canopy := {
			"g51":BURGUNDY,"h4":LEAF,"h9":LEAF,"h13":CREAM,"h14a":LEAF,
			"h17":MUSTARD,"h19b":IVORY,"h29":COFFEE,"h30":COCOA,"h32b":PINE,
			"h26":CARMINE,
		}
		if key not in ["g6a","g9s","g23a","g38a","g50s","h6","h25","h30","h29"]:
			entry(q,width,canopy.get(key,ALU),n,depth,steel,glass_doors,6.*ramp)
			continue
		flight(q,width,depth,n,.157,TAUPE,ramp==0 and n>=3)
		if ramp:side_ramp(q,ramp,ramp*width*.5,6.,depth,h,TAUPE)
		if key=="h25":pass
		else:
			var doorwidth := 1.691 if key!="h29" else 2.64
			doors(pos(q,0,h,.102),doorwidth,2.369,2,steel,.257,2.027)
		if key=="g50s" and width>9.:
			for side: float in [-1.,1.]:
				var x := (width*.5-.17)*side
				var a := q*Vector3(x,h,.178)
				var c := q*Vector3(x,.183,depth+.328*n-.13)
				var mid := q*Vector3(x,h,depth)
				pipe([a+U*.96,mid+U*.96,c+U*.96],.052,LEAF,"enamel",8)
		if key=="h29":
			awning(q,width+.83,2.174,3.25,COCOA,true)
		if key=="h30":
			awning(q,width+.15,1.792,2.866,COCOA)
		if key=="g6a":awning(q,width+.177,1.624,2.856,COCOA,true)
		entry_light(q,0,h+2.463,.371)

func _ribbon(f: Transform3D,x0: float,x1: float,y: float,h: float,
		c: Color,d := .18,mat := "cassette") -> void:
	part(f,Vector3((x0+x1)*.5,y,d*.5+.023),x1-x0,h,d,c,mat)

func _front_glass(key: String) -> bool:
	return key in ["g6a","g9s","g23a","g38a","g50s","h6","h25","h26","h19","h7"]

func _facing(key: String,i: int) -> bool:
	match key:
		"g9s","h35":return i==1
		"g17a":return i==4
		"g51","h4":return i==5
		"g52","h19b":return i==6
		"h9":return i==8
		"h14a":return i==10
		"h30":return i==4
	return i==0

func _office(b: Dictionary,e: Transform3D,i: int,n: int,y: float,h: float) -> void:
	var key: String = b.cg
	var row: Array = b.cg_edges[i]
	var w: float = row[2]
	var spec: Array = PUBLIC[key]
	var color_ := Color(spec[0])
	var mat: String = spec[2]
	var c := cos(row[3])
	var pitch: float = spec[5]
	if w<2.34 or key=="h7" or (key=="h30" and i in [0,6,7]):
		plane(e,-w*.5,w*.5,y,y+n*h,color_,mat if key!="h30" else "slate")
		return
	var count := maxi(1,roundi(w/pitch))
	var seg := w/count
	for k in count:
		var l := -w*.5+seg*k
		var r := l+seg
		var u := (l+r)*.5
		var edge := false
		for gate: Array in b.get("cg_shops",[]):
			if gate[0]==i and absf(gate[1]-u)<1.02+minf(1.16,seg*.348):edge=true
		var ww := minf(2.182 if key in ["h14a","g52","h15","h6","g51"] else 1.551,seg-.62)
		var wh := 1.786 if key in ["h14a","h15","h6","g51","h29","h35"] else 1.566
		for j in n:
			var base := y+h*j
			var sill := base+.877
			var finish_ := color_
			if key=="h30" and i==4:finish_ = Color("a85e42")
			elif key in ["g52","h14a"] and j==0:finish_ = color_.darkened(.045)
			if key=="h19b" and i==6 and j==0 and u>-1. and not edge:
				plane(e,l,r,base,base+h,finish_,mat)
				round_window(e,u,base+1.6,.5)
			elif (edge and j==0) or (key in ["g6a","g9s","g50s","h26"] and absf(c)<.7 and k%3!=0):
				plane(e,l,r,base,base+h,finish_,mat)
			else:
				opening(e,l,r,base,base+h,u,sill,ww,wh,finish_,mat,2 if ww>1.8 else (j+k)%2)
				if key in ["h30","h29","g51"] and i in [0,4,5] and (k+j*7)%9==2:
					t.blocks.add(4,pos(e,u-.272,sill-.681,.18))
	if key in ["h30","h3","h9","h31","g51"] and w>16.:
		downpipe(e,-w*.5+.129,y+n*h+.33)
		downpipe(e,w*.5-.127,y+n*h+.33)
	if key in ["g52","h14a","h15","g51"]:
		_ribbon(e,-w*.5,w*.5,y+h-.177,.183,IVORY,.124)

func _beer_house(f: Transform3D,w: float) -> void:
	var m := w*.5
	var brick := Color("a55740")
	plane(f,-m,m,.46,3.982,brick,"brickw")
	plane(f,1.41,m,3.969,7.56,brick,"brickw")
	for u: float in [-9.797,-7.14,-1.47,.643,6.41]:
		window(pos(f,u,1.179,.053),1.413,1.409,2,1.002,COCOA)
	for u: float in [3.7,7.626,10.48]:
		window(pos(f,u,4.929,.053),1.344,1.403,2,.0,COCOA)
	_ribbon(f,-m,1.47,3.574,.482,MILK,.221,"metal")
	_ribbon(f,1.37,m,7.384,.225,CONCRETE,.212,"enamel")
	_nameboard(f,-2.445,3.156,.273,7.93,.941,"ЗОЛОТАЯ КРУЖКА",COCOA,CREAM)
	_nameboard(f,3.591,3.141,.272,4.109,.986,"Салям",CARMINE,IVORY)
	for sign_: float in [-1.,1.]:
		part(f,Vector3(1.39+sign_*4.48,0,.629),.179,3.485,.191,COFFEE,"metal")
	_ribbon(f,-m,m,.52,.139,Color("d89b85"),.079,"brickw")
	downpipe(f,m-.314,7.51)

func _pharmacy(f: Transform3D,w: float,side: bool) -> void:
	var m := w*.5
	# On the end wall the glass takes the street half, the rest is plain
	# grey cladding with two service doors.
	var start := m-6.95 if not side else -m+.14
	var end_ := m*.984 if not side else -.44
	plane(f,-m,m,.35,7.871,Color("a3a5a3"),"cassette")
	_shop_wall(f,start,end_,.516,3.249,TAUPE,ALU,1.17,2.28)
	_shop_wall(f,start,end_,4.18,6.984,CEMENT,ALU,1.19,2.027)
	if not side:
		_nameboard(f,(start+m)*.5,3.262,.232,m-start+.114,.88,"АПТЕКА ФАРМ ПЛАНЕТА",ORANGE,MILK)
		for u: float in [-m+.95,-m+2.75]:
			part(f,Vector3(u,.36,.03),1.05,2.15,.07,Color("8b8e8e"),"enamel")
		var cross_ := pos(f,m+.059,3.661,1.064,PI*.5)
		part(cross_,Vector3(.357,-.09,.0),1.69,.176,.093,ALU,"enamel")
		for c: Array in [[ORANGE,1.316,.493,.0],[MILK,1.172,.344,.046]]:
			part(cross_,Vector3(0,-c[2]*.5,c[3]),c[1],c[2],.109,c[0],"enamel")
			part(cross_,Vector3(0,-c[1]*.5,c[3]),c[2],c[1],.109,c[0],"enamel")
	else:
		_nameboard(f,(start+end_)*.5,3.267,.22,end_-start,.88,"АПТЕКА",ORANGE,MILK)
		vent(pos(f,m*.57,.087,.54),.912,1.456)
		add_part("service",pos(f,m*.32,1.13,.061))

func _retail(f: Transform3D,w: float) -> void:
	var m:=w*.5
	plane(f,-m,m,.89,4.91,MILK,"cassette")
	_shop_wall(f,-m+.248,m-.226,1.189,3.584,IVORY,IVORY,1.376,1.38)
	_ribbon(f,-m-.082,m+.074,3.382,1.391,IVORY,.411)
	# Boards as in the panorama of May 2025: a yellow pharmacy with a
	# white plate, plain letters over the middle, the orange end.
	part(f,Vector3(-10.967,3.4,.4),6.5,1.36,.09,MUSTARD,"cassette")
	for y: float in [3.62,3.9]:part(f,Vector3(-10.967,y,.45),6.5,.1,.02,ORANGE,"enamel")
	_nameboard(f,-10.967,3.62,.47,4.3,.86,"АПТЕКА",IVORY,Color("c39a3a"))
	_nameboard(f,-4.311,4.021,.431,7.031,.578,"АВТО-СТАРТ",IVORY,INDIGO)
	_nameboard(f,-4.311,3.477,.43,7.024,.5,"АВТОЗАПЧАСТИ",IVORY,CARMINE)
	_nameboard(f,1.65,4.041,.431,3.697,.546,"ДЕНЬ",IVORY,SMOKE)
	_nameboard(f,1.65,3.475,.431,3.697,.521,"НОЧЬ",IVORY,SMOKE)
	part(f,Vector3(11.95,3.4,.4),6.2,1.36,.09,Color("dc5a33"),"cassette")
	letters("СПЕЦОДЕЖДА",pos(f,11.95,4.52,.46),5.2,.5,IVORY,.03)
	letters("МАГАЗИН",pos(f,11.95,3.86,.46),2.7,.3,IVORY,.03)
	for u: float in [-1.55,9.1]:
		part(f,Vector3(u,.89,.1),.62,2.6,.14,Color("dfae87"),"cassette")
	_ribbon(f,-6.7,-2.2,.9,.62,Color("dfae87"),.2)
	_ribbon(f,4.4,8.8,.9,.62,Color("dfae87"),.2)
	for u: float in [-13.14,-10.7]:t.blocks.add(4,pos(f,u,2.683,.169))
	# Free-standing reverse-osmosis dispenser on the right of the steps.
	var kiosk := ground_frame(f,8.802,3.364)
	part(kiosk,Vector3(0,-.16,0),1.354,2.297,.869,IVORY,"enamel")
	part(kiosk,Vector3(0,0,.022),1.392,.76,.949,Color("30699a"),"cassette")
	part(kiosk,Vector3(-.174,.786,.424),.633,.822,.101,GRAPHITE,"enamel")
	part(kiosk,Vector3(.37,1.194,.458),.289,.346,.083,TAUPE,"enamel")
	part(kiosk,Vector3(0,2.112,.04),1.621,.194,1.137,OCEAN,"metal")
	letters("ВОДА",pos(kiosk,0,1.921,.467),.923,.243,OCEAN,.026)
	rect(kiosk,1.42,.98)

func _auto_parts(f: Transform3D,w: float) -> void:
	var m := w*.5
	var color_ := Color("cec9bc")
	plane(f,-m,m,.4,7.872,color_,"plaster")
	_ribbon(f,-m,m,.431,2.699,Color("d8c077"),.031,"plaster")
	_shop_wall(f,-m+.331,m-.298,.728,3.257,color_,IVORY,1.51,1.003)
	var count := roundi(w/4.366)
	var pitch := w/count
	for j in count:
		var u := (float(j)+.5)*pitch-m
		part(f,Vector3(u-pitch*.5,.34,.147),.233,7.088,.259,color_,"plaster")
		window(pos(f,u,4.411,.012),pitch-.769,1.984,4,1.371,SILVER)
		for s: float in [-1.,1.]:
			item_at("window_guard",pos(f,u+s*(pitch-.77)*.25,4.442,.159).scaled_local(
					Vector3((pitch-.77)/3.08,1.296,1.)))
	_ribbon(f,-m,m,7.404,.298,Color("a7a5a0"),.259,"stone")
	var canopy := pos(f,0,3.598,.029).rotated_local(R,.132)
	part(canopy,Vector3(0,0,.712),w+.09,.15,1.563,OCEAN,"metal")
	part(canopy,Vector3(0,-.076,1.481),w+.132,.241,.124,OCEAN,"enamel")
	for i in 12:
		var u := (float(i)+.5)*w/12.-m
		rod(f*Vector3(u,2.856,.19),f*Vector3(u,3.398,1.271),.038,ALU,"steel",7)
	_ribbon(f,18.717,29.363,3.246,1.2,CARMINE,1.506,"metal")
	_nameboard(f,15.175,3.084,1.544,6.884,.71,"АВТОЗАПЧАСТИ",MUSTARD,Color("9d3525"))
	for i in 3:
		var y := 2.469-i*.711
		var text_: String = ["ГАЗ","УАЗ","ВАЗ"][i]
		_nameboard(f,14.971,y,.199,1.042,.415,text_,MUSTARD,Color("97392c"))
		letters(text_,pos(f,17.093,y+.223,.228),2.388,.527,Color("dbbe72"),.024)
	for u: float in [-39.87,-21.3,1.5,35.18,42.68]:
		t.blocks.add(4,pos(f,u,3.993,.182))
	for u: float in [-33.7,-29.4,-25.1,-20.71,-16.3,-11.92,-7.55,-3.12]:
		part(f,Vector3(u,2.597,.195),3.976,.529,.042,Color("8b3632"),"enamel")
	for u: float in [18.77,29.045]:
		pot(f,u,1.118)
	address(f,"h6",44.,3.91)

func _garages(f: Transform3D,w: float,wash: bool) -> void:
	var m := w*.5
	if wash:
		plane(f,-m,m,.42,7.981,Color("c5b99d"),"plaster")
		_shop_wall(f,-m+.38,m-.38,4.83,6.575,CREAM,ALU,1.183,1.329)
		_ribbon(f,-m-.32,m+.32,3.941,.79,Color("d3c7b1"),.438)
		inscription(pos(f,0,4.353,.482),"М О Й К А",5.843,.526,Color("774e3b"))
	else:
		plane(f,-m,m,.25,3.737,Color("bab6a9"),"brickw")
	var count := 2 if wash else roundi(w/4.896)
	var pitch := w/count
	for j in count:
		var u := (float(j)+.5)*pitch-m
		var d := pos(f,u,.0,.091)
		var width := 3.343 if wash else 3.171
		var height := 3.214 if wash else 2.749
		part(d,Vector3.ZERO,width+.28,height+.106,.174,Color("575455"),"stone")
		var tint := Color("43494b") if wash else ([Color("596b57"),Color("94917e"),Color("474d55"),Color("595551")][j%4] as Color)
		for s: float in [-1.,1.]:
			var x := width*.248*s
			part(d,Vector3(x,.036,.091),width*.49,height-.083,.121,tint,"metal")
			for y: float in [.22,height-.271]:
				part(d,Vector3(x,y,.172),width*.491,.045,.036,tint.darkened(.281),"steel")
				part(d,Vector3((width*.5-.056)*s,y,.212),.147,.123,.051,GRAPHITE,"steel")
		if wash:
			for i in 5:
				part(d,Vector3(0,.413+.561*i,.181),width,.031,.087,PEWTER,"steel")
		else:
			letters(str(66+j),pos(d,-.839,1.81,.193),.298,.206,MILK,.015)

func _magnet(f: Transform3D,w: float) -> void:
	# The left third keeps the yellow brick, the rest is clad in white panels
	# with four windows and red fields between them, panorama of May 2025.
	var m := w*.5
	var edge := -m+w*.285
	var post := t.gy(-872.2,2108.1)
	rod(post-U*.3,post+U*8.4,.1,Color("c3c5c2"),"stone",9,.075)
	obstacle(post,.14,7)
	plane(f,-m,edge,.1,7.591,Color("d0ac7a"),"brickw")
	plane(f,edge,m,.58,7.591,Color("eceae2"),"cassette",.05)
	part(f,Vector3((edge+m)*.5,.0,.03),m-edge,1.42,.12,Color("8c2430"),"metal")
	part(f,Vector3(edge,.0,.03),.07,7.6,.1,Color("dcdad2"),"enamel")
	var spots := [-1.7,1.2,5.,7.75]
	for x: float in spots:
		window(pos(f,x,4.02,.07),1.95,1.66,3,.0,MILK)
	for r: Array in [[-.7,.2],[2.2,4.],[6.,6.75]]:
		plane(f,r[0],r[1],4.02,5.68,Color("d2503f"),"cassette",.062)
	inscription(pos(f,3.2,6.62,.1),"МАГНИТ",4.7,.8,CARMINE)
	part(f,Vector3(.05,6.2,.08),.95,.84,.06,CARMINE,"enamel")
	part(f,Vector3(.05,6.38,.12),.48,.46,.04,MILK,"enamel")
	# The small red line on the right is not legible.
	part(f,Vector3(7.7,6.72,.08),1.9,.13,.03,CARMINE,"enamel")
	part(f,Vector3(7.7,6.42,.08),1.4,.13,.03,CARMINE,"enamel")
	# Outdoor unit and lamp on the brick.
	part(f,Vector3(-m+1.5,5.6,.3),.95,.65,.42,Color("c9c9c4"),"enamel")
	for u: float in [-4.3,2.4]:
		vent(pos(f,u,7.433,-2.631),1.417,.431)

func _mirage(f: Transform3D,w: float) -> void:
	# White porch with a recessed door, main room of white siding under a bright
	# blue tiled canopy, three windows in blue frames. Panorama of May 2025.
	var m := w*.5
	var white := Color("e4e5e2")
	var blue := Color("2b66c0")
	var split := -m+5.6
	var solid := -m+3.4
	plane(f,-m,solid,.1,3.3,white,"cassette")
	plane(f,solid,split,2.75,3.3,white,"cassette")
	var back := pos(f,0,0,-1.25)
	plane(back,solid,split,.1,2.8,Color("b9bab6"),"cassette")
	for u: float in [solid,split]:
		part(f,Vector3(u,.1,-.62),.06,2.7,1.26,white,"enamel")
	part(f,Vector3((solid+split)*.5,2.72,-.62),split-solid,.06,1.26,white,"enamel")
	part(f,Vector3((solid+split)*.5,-.1,-.62),split-solid,.3,1.26,Color("8d8a84"),"stone")
	doors(pos(back,(solid+split)*.5+.25,.2,.05),1.15,2.1,1,SLATE)
	part(f,Vector3((split-m)*.5,3.3,.0),split+m+.1,.12,.3,white,"enamel")
	inscription(pos(f,-m+1.75,2.95,.06),"МИРАЖ",1.75,.36,INDIGO)
	plane(f,split,m,.1,3.55,Color("dddcd4"),"siding_wall")
	part(f,Vector3(split+.05,.1,.03),.1,3.3,.08,blue,"enamel")
	var span := (m-split)
	for k in 3:
		var u: float = split+span*[.2,.475,.72][k]
		var wide: float = [2.55,2.45,2.05][k]
		part(f,Vector3(u,.95,.03),wide+.3,1.95,.07,blue,"enamel")
		window(pos(f,u,1.1,.08),wide,1.65,3,.0,Color("d9dcdc"))
	var canopy := pos(f,(split+m)*.5,3.98,-.1).rotated_local(R,.62)
	part(canopy,Vector3(0,0,.5),span+.5,.07,1.55,blue,"metal")
	for k in 40:
		part(canopy,Vector3((k-19.5)*(span+.4)/40.,.06,.5),.05,.05,1.55,blue.lightened(.12),"enamel")
	part(f,Vector3((split+m)*.5,3.05,.98),span+.5,.12,.06,Color("dfe1e0"),"enamel")

func _kiosk(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	# Stall before no. 22: pale walls, shuttered show windows between blue posts,
	# green fascia that turns blue at the end. Panorama of May 2025.
	var pale := Color("c9ccc8")
	var green := Color("2f6b52")
	var blue := Color("28499c")
	for i in b.cg_edges.size():
		var e := elevation(f,b.cg_edges[i])
		var w: float = b.cg_edges[i][2]
		var m := w*.5
		plane(e,-m,m,-.4,2.95,pale,"siding_wall")
		part(e,Vector3(0,-.5,.03),w+.04,.75,.06,Color("4b5563"),"enamel")
		if i==0:
			for k in 3:
				var u := -m+1.55+k*2.75
				part(e,Vector3(u,.8,.03),2.35,1.75,.05,Color("9fa4a2"),"enamel")
				for j in 8:part(e,Vector3(u-1.02+j*.29,.8,.06),.05,1.75,.03,Color("d8dad6"),"enamel")
				part(e,Vector3(u+1.32,.25,.05),.22,2.6,.08,blue,"enamel")
		elif i==1:
			part(e,Vector3(-.4,1.7,.18),.8,.55,.34,Color("7c7f80"),"enamel")
		part(e,Vector3(0,2.75,.35),w+(.9 if i%2==0 else .0),.1,.8,Color("d5d8d4"),"enamel")
		part(e,Vector3(0,2.84,.42),w+(1. if i%2==0 else .1),.56,.7,green if i!=1 else blue,"metal")
	flat_cap(polygon,f.origin.y+3.42,green.darkened(.1))

func _service_front(key: String,f: Transform3D,w: float) -> void:
	var m := w*.5
	match key:
		"g6a":_beer_house(f,w)
		"g38a":_pharmacy(f,w,false)
		"g50s":_retail(f,w)
		"g23a":
			# After the renovation: dark grey cladding, clear glass in bays of
			# two panes and a deep orange band. The door is at the street end.
			var dark := Color("4d5156")
			plane(f,-m,m,.05,4.851,dark,"cassette")
			part(f,Vector3((9.4-m)*.5+.1,.98,.05),m+9.2,2.56,.05,Color("20282b"),"enamel")
			for j in 9:
				# An empty sales floor behind plain glass, without curtains.
				var from := f*Vector3(-m+.2+(m+9.2)*j/9.,.98,.105)
				var to := f*Vector3(-m+.2+(m+9.2)*(j+1)/9.,.98,.105)
				t.quad("av_glass",from,to,to+U*2.56,from+U*2.56,Color(1.,.4,.35),Rect2(0,0,1,1))
				part(f,Vector3(-m+.2+(m+9.2)*(j+.5)/9.,.98,.09),.06,2.56,.07,PEWTER,"enamel")
			for j in 10:
				part(f,Vector3(-m+.2+(m+9.2)*j/9.,.05,.12),.34,3.5,.2,dark,"cassette")
			part(f,Vector3((9.2-m)*.5+.1,.93,.13),m+9.2,.06,.14,PEWTER,"enamel")
			_ribbon(f,-m-.094,9.5,3.485,1.211,Color("c4531a"),.364)
			_ribbon(f,9.75,m+.125,3.7,1.15,Color("c4531a"),.62)
		"g9s":
			var c := CARMINE
			plane(f,-m,m,.61,4.851,Color("9c8771"),"cassette")
			_shop_wall(f,-m+.128,m-.117,.916,3.558,GRAPHITE,GRAPHITE,1.37,2.25)
			_ribbon(f,-m-.094,m+.125,3.485,1.211,c,.364)
			for j in 6:
				var u := (j+.5)*w/6.-m
				part(f,Vector3(u,.831,.162),.236,2.641,.182,PEWTER,"cassette")
			_nameboard(f,-2.084,3.552,.394,8.33,.963,"ПРОДУКТЫ",CARMINE,MILK)
		"h6":_auto_parts(f,w)
		"h7":_garages(f,w,false)
		"h19":_garages(f,w,true)
		"h25":_mirage(f,w)
		"h26":_magnet(f,w)

func _office_detail(key: String,e: Transform3D,w: float,y: float,top: float) -> void:
	match key:
		"h9":
			for s: float in [-1.,1.]:
				var p := e*Vector3(4.024*s,2.289,.319)
				for k in 3:
					var f := e.rotated_local(B,k*PI/3.)
					var a := p+f.basis.x*1.117
					for i in 20:
						var angle := TAU*(i+1)/20.
						var b := p+f.basis.x*cos(angle)*1.117+f.basis.y*sin(angle)*.523
						rod(a,b,.021,Color("817f6d"),"enamel",5)
						a = b
				ball(p,Vector3(.135,.135,.135),GOLD,"enamel",8)
		"h19b":
			var gable := pos(e,-.22,.0,.312)
			glass_gable(pos(gable,-4.7,0,-.3),4.6,top+1.9,1.9)
			# A yellow and blue board, its text is not legible.
			part(e,Vector3(5.9,4.35,.12),4.6,1.05,.14,Color("d9b23c"),"enamel")
			part(e,Vector3(5.9,4.5,.2),3.7,.5,.03,Color("2d5c9c"),"enamel")
		"h29":
			for u: float in [-23.217,-3.17,20.44]:
				_glass_peak(pos(e,u,.0,.138),3.85,top,1.514,COCOA)
			for i in 10:
				var u := w*((i+.5)/10.-.5)
				part(e,Vector3(u,y,.104),.266,top-y,.297,COFFEE,"brickw")
			_ribbon(e,-5.518,5.963,3.392,.437,COCOA,2.136,"metal")
		"h30":
			# The stair tower stands at the street end, panorama of May 2025.
			_ribbon(e,-18.4,-12.1,.345,top+.9,Color("8a6759"),.607,"brickw")
			part(e,Vector3(-15.25,.345,.35),4.1,top+.92,.6,Color("55413a"),"metal")
			_shop_wall(pos(e,-15.25,.0,.67),-1.75,1.75,2.873,6.883,CEMENT,IVORY,1.08,1.716)
			doors(pos(e,8.6,.5,.08),1.7,2.3,2,Color("5a3d33"),.257,2.027)

func _glass_peak(f: Transform3D,w: float,h: float,rise: float,c: Color) -> void:
	part(f,Vector3(0,h-.207,.42),w+.137,.277,1.24,c,"metal")
	_shop_wall(pos(f,0,0,.296),-w*.381,w*.381,3.697,h-.188,PEWTER,ALU,.936,1.913)
	for k in 3:
		part(f,Vector3(0,3.969+k*2.347,.435),w*.803,.133,.119,ALU,"enamel")
	for sign_: float in [-1.,1.]:
		part(f,Vector3(w*.446*sign_,.31,.193),w*.114,h-.282,.649,c,"brickw")
	var a := f*Vector3(-w*.5,h,.653)
	var b := f*Vector3(w*.5,h,.653)
	var tip := f*Vector3(0,h+rise,.653)
	t.quad("glazing",a,b,tip,tip,Color(.16,.33,.62),Rect2(0,0,1,1))
	rod(a,tip,.097,c,"metal",7)
	rod(b,tip,.097,c,"metal",7)
	rod((a+b)*.5,tip,.059,SILVER,"steel",6)

func _wing(b: Dictionary,f: Transform3D,index: int,length_: float,centre: float,
		levels: int,base: float,h: float) -> void:
	var local := b.duplicate()
	var walls: Array = b.cg_edges.duplicate()
	var edge: Array = walls[index].duplicate()
	edge[2] = length_
	walls[index] = edge
	local.cg_edges = walls
	local.cg_shops = []
	for g: Array in b.get("cg_shops",[]):
		var gate := g.duplicate()
		gate[1] -= centre
		local.cg_shops.append(gate)
	var face := pos(f,centre,0,0)
	_office(local,face,index,levels,base,h)
	plane(face,-length_*.5,length_*.5,base+levels*h,base+levels*h+.398,
			Color(PUBLIC[b.cg][0]),PUBLIC[b.cg][2])
	part(face,Vector3(0,base+levels*h+.286,.036),length_+.096,.134,.217,COPING,"enamel")

func _tall_hall(e: Transform3D,w: float,i: int) -> void:
	# The hall behind the red office: grey blue ribbed sheet on uneven strips,
	# a steel flue at the corner. Panorama of May 2025.
	var steel := Color("76868e")
	plane(e,-w*.5,w*.5,-1.5,10.9,steel,"steel_wall")
	part(e,Vector3(0,10.85,.03),w+.1,.12,.14,steel.darkened(.35),"enamel")
	if i!=6:return
	for q: Array in [[-w*.5+4.6,11.25,3.6],[1.5,11.1,8.],[w*.5-3.,11.2,4.]]:
		part(e,Vector3(q[0],-1.,.06),q[2],q[1]+1.,.08,steel.lightened(.07 if q[2]<5. else -.04),"steel_wall")
	rod(e*Vector3(-w*.5+2.4,.3,.75),e*Vector3(-w*.5+2.4,11.8,.75),.42,Color("a5abac"),"steel",14)
	rod(e*Vector3(-w*.5+1.1,.3,.7),e*Vector3(-w*.5+1.1,5.,.7),.32,Color("9a8f86"),"steel",12)

func _commercial_roof(b: Dictionary,f: Transform3D,polygon: PackedVector2Array,
		base: float,h: float,top: float) -> void:
	var key: String = b.cg
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	var finish_ := Color(b.roof)
	match key:
		"g6a":
			var low := base+h+.37
			var right := w*.5-1.42
			part(f,Vector3(0,low-.13,0),w+.094,.139,d+.247,COPING,"metal")
			part(f,Vector3(1.42+right*.5,top-.084,0),right+.14,.12,d+.181,finish_,"metal")
			part(f,Vector3(1.418,low-.07,0),.147,h+.093,d,Color("a55740"),"brickw")
			vent(pos(f,-4.14,low,-1.69),.843,.891)
			return
		"h4":
			var pitch := pos(f,0,top+1.348,0).rotated_local(R,-.145)
			part(pitch,Vector3(0,0,0),w+.983,.239,d+1.183,finish_,"metal")
			for row: Array in b.cg_edges:
				var p := elevation(f,row)
				var a := p*Vector3(-row[2]*.5,top,0)
				var z := p*Vector3(row[2]*.5,top,0)
				var l := (f.affine_inverse()*a).z
				var r := (f.affine_inverse()*z).z
				t.quad("brickw",a,z,z+U*(1.381+r*.146),a+U*(1.381+l*.146),
						Color("985a48"),Rect2(0,0,row[2],1.463))
		"h19b":
			mansard(f,w,d,top,TILE_RED)
			red_office_trim(f,w,d,top)
		"h3","h9","h19","h19s","h32b","h29":
			if key=="h9":
				roof(pos(f,-6.47,0,.076),27.73,23.91,top,2.21,finish_)
				roof(pos(f,13.504,0,-2.61),16.,15.64,top,1.594,finish_)
			else:
				roof(f,w,d,top,1.015 if key=="h29" else 1.53,finish_)
	if key=="h30":
		var hall := PackedVector2Array()
		for q: Array in [[12.12,-15.06],[37.33,-15.06],[37.33,15.06],[12.12,15.06]]:hall.append(Town.v2(f*Vector3(q[0],0,q[1])))
		if not Geometry2D.is_polygon_clockwise(hall):hall.reverse()
		flat_cap(hall,f.origin.y+10.88,Color("6d7474"))
		roof(pos(f,-12.6,0,4.51),49.6,12.4,top,1.7,Color("75675f"),false)
		return
	flat_cap(polygon,f.origin.y+top-.012,finish_)
	# Green sheet roof over the main body, seen above the trees and from the air.
	if key=="g52":roof(pos(f,.7,0,3.05),37.4,13.9,top-.05,1.9,finish_)
	if key in ["h3","h29","h35","h31","g52","h14a"]:
		for i in 3:
			add_part("ventilator",pos(f,(i-1)*minf(w*.317,12.67),top-.052,-1.39))

func commercial(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	var key: String = b.cg
	if key=="g51":
		_labour_office(f)
		return
	if key=="h22s":
		_kiosk(b,f,polygon)
		return
	var spec: Array = PUBLIC[key]
	var base: float = spec[3]
	var h: float = spec[4]
	# The third storey of the red office is its mansard.
	var storeys := 2 if key=="h19b" else int(b.lv)
	var top: float = base+h*storeys+.391
	for i in b.cg_edges.size():
		var row: Array = b.cg_edges[i]
		var e := elevation(f,row)
		var width: float = row[2]
		var front := _facing(key,i)
		if key=="h30" and i in [0,1,5,6,7]:
			_tall_hall(e,width,i)
			continue
		var count := storeys
		if key=="g6a" and i==3:count -= 1
		var height := base+h*count
		watertable(e,width,base,Color(spec[1]))
		if key=="g6a" and i==2:
			var right := width*.5-1.417
			_wing(b,e,i,right,-width*.5+right*.5,2,base,h)
			_wing(b,e,i,width-right,right*.5,1,base,h)
			continue
		if front and _front_glass(key):
			_service_front(key,e,width)
		elif key=="g38a" and i==1:
			_pharmacy(e,width,true)
		else:
			_office(b,e,i,count,base,h)
			if front:_office_detail(key,e,width,base,top)
			plane(e,-width*.5,width*.5,height,height+.406,Color(spec[0]),spec[2])
		if key!="g6a" or i!=0:
			part(e,Vector3(0,height+.286,.041),width+.131,.146,.181,Color(b.roof),"enamel")
		if front and key in ["h3","g52","h14a","h15","h29","h31","h35","h30a"]:
			address(e,key,width*.5-1.16,base+2.878)
	_commercial_roof(b,f,polygon,base,h,top)
	_doors(b,f)

func _fire_school(b: Dictionary,f: Transform3D) -> void:
	# Two-storey boarded house opposite no. 10. The ground climbs three
	# metres along the front, the colours change at one level.
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	var green := Color("2c7b56")
	var brown := Color("4a3029")
	var split := 2.25
	var eave := 5.95
	for row: Array in b.cg_edges:
		var e := elevation(f,row)
		var half: float = row[2]*.5
		plane(e,-half,half,-.7,split,brown,"planks")
		plane(e,-half,half,split,eave,green,"planks")
		for s: float in [-1.,1.]:
			part(e,Vector3(s*(half-.06),-.7,.03),.14,eave+.7,.07,green.darkened(.15),"wood")
	roof(f,w,d,eave,2.9,Color(b.roof),true,MILK,.75)
	var front := pos(f,0,0,d*.5)
	# Three windows and then shuttered ones, the far half is an estimate.
	var x := -w*.5+4.2
	var i := 0
	while x<w*.5-1.2:
		if i<3:window(pos(front,x,3.35,.03),2. if i==0 else 1.75,1.7,3,.0,IVORY)
		else:
			part(front,Vector3(x,3.5,.05),1.5,1.35,.07,Color("5a3d2f"),"planks")
			for s: float in [-1.,1.]:
				part(front,Vector3(x+s*.78,3.44,.05),.09,1.47,.1,brown,"wood")
		x += 3.1
		i += 1
	var back := pos(f,0,0,-d*.5,PI)
	for j in 14:window(pos(back,(j-6.5)*3.8,3.35,.03),1.6,1.6,2,.0,IVORY)
	part(front,Vector3(-w*.5+1.35,2.42,.07),2.1,.5,.06,Color("b5464c"),"enamel")
	part(front,Vector3(-w*.5+1.35,2.6,.105),1.5,.05,.012,Color("e6cfc9"))
	part(front,Vector3(-w*.5+1.35,2.74,.105),1.2,.05,.012,Color("e6cfc9"))
	# Boarded porch at the corner, its door faces the lane.
	var porch := pos(f,-w*.5-.8,0,d*.5-1.25)
	part(porch,Vector3(0,-.6,0),1.6,3.35,2.3,brown.lightened(.05),"planks")
	part(porch,Vector3(0,2.75,.05),1.85,.1,2.6,Color("6b6a66"),"metal")
	part(porch,Vector3(.05,.42,1.17),.95,1.95,.08,Color("8a4a35"),"planks")
	part(porch,Vector3(.35,1.35,1.23),.05,.18,.05,SILVER,"steel")
	flight(pos(porch,.05,0,1.15),1.4,.7,2,.18,TAUPE,false)
	rect(porch,1.7,2.4)
	# Painted figures in yellow protective suits, simplified.
	for q: Array in [[3.05,0.],[4.7,1.],[6.35,2.],[6.95,3.]]:
		_painted_figure(pos(front,-w*.5+q[0],.18+q[0]*.045,.035),int(q[1]))

func _painted_figure(f: Transform3D,pose: int) -> void:
	var suit := Color("d8a520")
	var ink := Color("26221f")
	var z := .006*pose
	# Flat silhouettes of rounded strokes, as on the painted boards.
	var lean := .05*(1. if pose%2 else -1.)
	rod(f*Vector3(0,.86,z),f*Vector3(lean,1.36,z),.155,suit,"paint",8,.19)
	rod(f*Vector3(-.15,.84,z+.02),f*Vector3(.15,.84,z+.02),.05,ink,"paint",6)
	rod(f*Vector3(lean,1.5,z),f*Vector3(lean,1.74,z),.12,suit,"paint",8,.1)
	rod(f*Vector3(lean+.03,1.57,z+.06),f*Vector3(lean+.03,1.68,z+.06),.075,ink,"paint",7)
	for s: float in [-1.,1.]:
		var knee := f*Vector3(s*.14+lean,.46,z)
		var foot := f*Vector3(s*(.24 if pose==1 else .15),.1,z)
		rod(f*Vector3(s*.08,.86,z),knee,.085,suit,"paint",7)
		rod(knee,foot,.08,suit if s>0. or pose!=1 else ink,"paint",7)
		rod(foot,foot+f.basis.x*s*.11,.065,ink,"paint",6)
		var shoulder := f*Vector3(s*.17+lean,1.36,z)
		var raised := pose==1 or pose==2 and s<0.
		var elbow := f*Vector3(s*(.4 if raised else .33),1.42 if raised else 1.1,z)
		var hand := f*Vector3(s*(.56 if raised else .2),1.8 if raised else .92,z+.05)
		rod(shoulder,elbow,.06,suit,"paint",6)
		rod(elbow,hand,.055,suit,"paint",6,.04)
	if pose!=1:part(f,Vector3(-.23,.9,z+.008),.15,.5,.014,Color("cfd0cb"),"paint")

# Gagarina 51 at the corner of Vakhitova. Two blocks with a yard gate
# between them, by three panoramas of May 2025.
const OFFICE_PLAN := [[-25.39,-16.36],[-10.26,-16.36],[-10.26,3.37],[25.39,3.37],[25.39,13.2],
	[20.55,13.2],[20.55,16.36],[.7,16.36],[.7,4.3],[-3.7,4.3],[-3.7,16.36],[-25.39,16.36]]

func footprint(b: Dictionary,f: Transform3D) -> PackedVector2Array:
	if b.cg!="g51":return super.footprint(b,f)
	var plan := PackedVector2Array()
	for q: Array in OFFICE_PLAN:plan.append(Town.v2(f*Vector3(q[0],0,q[1])))
	if not Geometry2D.is_polygon_clockwise(plan):plan.reverse()
	t.block(plan)
	return plan

func _labour_office(f: Transform3D) -> void:
	_labour_main(f)
	_labour_corner(f)
	_labour_wing(f)
	_labour_gate(f)

func _labour_main(f: Transform3D) -> void:
	var beige := Color("c0b08f")
	var olive := Color("4c5540")
	var green := Color("2f9a48")
	var base := 1.15
	var h := 3.4
	var top := base+3.*h+.3
	var front := pos(f,0,0,16.36)
	var side := pos(f,25.39,0,9.865,PI*.5)
	# Street wall: seven axes, the last one has no window by the entrance.
	plane(front,.7,20.55,.3,base,beige,"cassette")
	part(front,Vector3(10.62,-3.,.017),19.95,3.42,.084,Color("8f897d"),"stone")
	for k in 7:
		var u := 3.2+3.15*k
		var l := .7 if k==0 else u-1.575
		var r := 25.39 if k==6 else u+1.575
		for j in 3:
			var y := base+h*j
			if j==0 and k==6:continue
			opening(front,l,minf(r,20.55) if j==0 else r,y,y+h,u,y+.86,1.42,1.8,beige,"cassette",2)
		part(front,Vector3(u,base+h+2.7,.0),1.5,h-1.88,.05,olive,"metal")
		if k in [1,3,4,6]:t.blocks.add(4,pos(front,u+1.02,base+h+1.7,.18))
		if k in [0,2,4]:t.blocks.add(4,pos(front,u+1.05,base+1.9,.18))
	# End wall to Vakhitova. Two window axes stand towards the yard.
	for j in 3:
		var y := base+h*j
		plane(side,-6.495 if j else -3.335,-2.65,y,y+h,beige,"cassette")
		opening(side,-2.65,-.35,y,y+h,-1.5,y+.86,1.15,1.8,beige,"cassette",2)
		opening(side,-.35,1.95,y,y+h,.8,y+.86,1.15,1.8,beige,"cassette",2)
		plane(side,1.95,6.495,y,y+h,beige,"cassette")
		if j<2:
			for x: float in [-1.5,.8]:part(side,Vector3(x,y+2.7,.0),1.2,h-1.88,.05,olive,"metal")
	plane(side,-3.335,6.495,.3,base,beige,"cassette")
	part(side,Vector3(1.58,-3.,.017),9.83,3.42,.084,Color("8f897d"),"stone")
	t.blocks.add(4,pos(side,-3.3,base+h+.35,.18))
	# Yard sides are an estimate.
	var back := pos(f,13.045,0,3.37,PI)
	watertable(back,24.69,.4,Color("8f897d"))
	plane(back,-12.345,12.345,.3,base,beige,"cassette")
	for k in 7:
		for j in 3:
			var y := base+h*j
			opening(back,-12.345+3.527*k,-12.345+3.527*(k+1),y,y+h,-12.345+3.527*(k+.5),y+.86,1.42,1.8,beige,"cassette",2)
	var left := pos(f,.7,0,9.865,-PI*.5)
	watertable(left,12.99,.4,Color("8f897d"))
	plane(left,-6.495,6.495,.3,top,beige,"cassette")
	t.blocks.add(4,pos(left,2.2,base+h+1.6,.18))
	plane(front,.7,25.39,top-.3,top,beige,"cassette")
	plane(side,-6.495,6.495,top-.3,top,beige,"cassette")
	plane(back,-12.345,12.345,top-.3,top,beige,"cassette")
	part(front,Vector3(10.62,base+h-.17,.06),19.9,.15,.15,beige.darkened(.12),"stone")
	# Broad boarded soffit, bright green edge and a low sheet roof.
	var mid := pos(f,13.045,0,9.865)
	part(mid,Vector3(0,top-.04,0),26.1,.1,14.4,Color("8b7a68"),"sov_soffit" if t.mats.has("sov_soffit") else "metal")
	part(mid,Vector3(0,top+.06,0),26.2,.4,14.5,green,"enamel")
	roof(mid,24.69,12.99,top+.45,1.15,green,true,green,.75)

func _labour_corner(f: Transform3D) -> void:
	# The entrance is cut into the corner under the upper floors. Two flights
	# between rough stone parapets come down to the street.
	var beige := Color("c0b08f")
	var stone := Color("a2947c")
	var base := 1.15
	var slab := pos(f,22.97,0,14.78)
	part(slab,Vector3(0,-1.5,0),4.84,1.5+base,3.16,stone,"stone")
	t.add_deck(slab,4.9,3.2,f.origin.y+base)
	plane(pos(f,0,0,13.2),20.55,25.39,base,base+3.4,beige.darkened(.06),"cassette")
	plane(pos(f,20.55,0,14.78,PI*.5),-1.58,1.58,base,base+3.4,beige.darkened(.06),"cassette")
	part(slab,Vector3(0,base+3.2,0),4.84,.2,3.16,beige.lightened(.1),"plaster")
	part(f,Vector3(25.14,base,16.11),.44,3.25,.44,CREAM.lightened(.3),"plaster")
	doors(pos(f,23.7,base,13.25),1.35,2.2,2,SLATE,.5,2.1)
	entry_light(pos(f,22.9,0,14.3),0,base+3.12,0)
	var front := pos(f,0,0,16.36)
	part(front,Vector3(22.75,base+2.6,.03),4.5,.72,.13,Color("2a55a5"),"enamel")
	for y: float in [2.82,3.02]:part(front,Vector3(23.1,base+y,.1),2.5 if y<2.9 else 1.5,.07,.01,Color("aebfe0"))
	var badge := front*Vector3(23.1,base+3.95,.02)
	rod(badge,badge+f.basis.z*.05,.36,Color("3f74bd"),"enamel",20)
	part(front,Vector3(23.1,base+3.88,.07),.4,.12,.015,Color("c9d6ea"))
	flight(pos(f,21.85,0,16.36),2.2,.25,7,base/7.,TAUPE,false)
	flight(pos(f,24.35,0,16.36),2.3,1.2,7,base/7.,TAUPE,false)
	for q: Array in [[20.62,2.5],[23.1,2.75],[25.63,3.75]]:
		_parapet(f,q[0],16.36,16.36+q[1],base+.85,.5,stone)
	_parapet(f,25.63,13.2,16.36,base+.85,base+.85,stone)
	# Two teal hoods over the cellar windows, planters and the white kerb.
	var teal := Color("2c8f88")
	for u: float in [13.8,17.9]:
		var hood := pos(front,u,.62,.42).rotated_local(R,.36)
		part(hood,Vector3.ZERO,2.3,.05,.95,teal.lightened(.12),"metal")
		for s: float in [-1.,1.]:part(front,Vector3(u+s*1.1,-.1,.4),.05,.72,.7,teal,"metal")
		part(front,Vector3(u,-.1,.72),2.2,.5,.05,teal,"metal")
	for u: float in [9.3,13.,16.4]:
		var tub := ground_frame(f,u,18.5)
		rod(tub.origin,tub.origin+U*.3,.36,Color("3d6a4a"),"enamel",12,.42)
		foliage.append(pos(tub,0,.22,0).scaled_local(Vector3(.8,.4,.8)))
	var before := ground_frame(f,1.5,21.4)
	for i in 9:
		var next := ground_frame(f,1.5+2.1*(i+1),21.4)
		_kerb_piece(before.origin,next.origin)
		before = next
	_kerb_piece(ground_frame(f,1.5,21.4).origin,ground_frame(f,1.5,19.4).origin)

func _kerb_piece(a: Vector3,b: Vector3) -> void:
	var x := (b-a).normalized()
	var z := x.cross(U).normalized()
	part(Transform3D(Basis(x,z.cross(x),z),(a+b)*.5),Vector3(0,-.12,0),a.distance_to(b)+.02,.24,.15,Color("f4f2ec"),"plaster")

func _parapet(f: Transform3D,u: float,v0: float,v1: float,y0: float,y1: float,c: Color) -> void:
	# Side wall of an outer stair with a sloping cap.
	var at := func(x: float,y: float,v: float) -> Vector3:return f*Vector3(u+x,y,v)
	var run := v1-v0
	t.quad("stone",at.call(.16,-.8,v1),at.call(.16,-.8,v0),at.call(.16,y0,v0),at.call(.16,y1,v1),c,Rect2(0,0,run,1.8))
	t.quad("stone",at.call(-.16,-.8,v0),at.call(-.16,-.8,v1),at.call(-.16,y1,v1),at.call(-.16,y0,v0),c,Rect2(0,0,run,1.8))
	t.quad("stone",at.call(-.16,-.8,v1),at.call(.16,-.8,v1),at.call(.16,y1,v1),at.call(-.16,y1,v1),c,Rect2(0,0,.32,1.3))
	var pale := c.lightened(.35)
	for s: float in [-1.,1.]:
		var a: Vector3 = at.call(s*.21,y0+.0,v0)
		var b: Vector3 = at.call(s*.21,y1+.0,v1)
		if s>0.:t.quad("stone",b,a,a+U*.08,b+U*.08,pale,Rect2(0,0,run,.08))
		else:t.quad("stone",a,b,b+U*.08,a+U*.08,pale,Rect2(0,0,run,.08))
	t.quad("stone",at.call(-.21,y1+.08,v1),at.call(.21,y1+.08,v1),at.call(.21,y0+.08,v0),at.call(-.21,y0+.08,v0),pale,Rect2(0,0,.42,run))
	t.quad("stone",at.call(-.21,y1,v1),at.call(.21,y1,v1),at.call(.21,y1+.08,v1),at.call(-.21,y1+.08,v1),pale,Rect2(0,0,.42,.08))
	t.rail(Town.v2(f*Vector3(u,0,v0)),Town.v2(f*Vector3(u,0,v1)))

func _labour_wing(f: Transform3D) -> void:
	# Two storeys: cream render above, sandy tiles and a brown plinth below.
	var cream := Color("cfc0a4")
	var tile := Color("b79d68")
	var plinth := Color("4b2c28")
	var green := Color("2f9a48")
	var base := .85
	var h := 3.1
	var top := base+2.*h
	var faces := [[pos(f,-14.545,0,16.36),21.69],[pos(f,-3.7,0,10.33,PI*.5),12.06],
		[pos(f,-6.98,0,3.37,PI),6.56],[pos(f,-10.26,0,-6.495,PI*.5),19.73],
		[pos(f,-17.825,0,-16.36,PI),15.13],[pos(f,-25.39,0,0,-PI*.5),32.72]]
	for i in 6:
		var e: Transform3D = faces[i][0]
		var w: float = faces[i][1]
		watertable(e,w,base,plinth)
		if i==0:
			# Local x is the distance along the wall minus the wall centre.
			for q: Array in [[-10.845,-5.2,-7.1],[-5.2,-1.8,-3.45],[-1.8,2.2,-.05],[2.2,10.845,4.55]]:
				opening(e,q[0],q[1],base+h,top,q[2],base+h+.85,1.35,1.6,cream,"plaster",2)
			opening(e,-10.845,-4.,base,base+h,-7.1,base+.85,1.35,1.5,tile,"cassette",2)
			plane(e,-4.,10.845,base,base+h,tile,"cassette")
		elif i in [1,2]:
			plane(e,-w*.5,w*.5,base,base+h,tile,"cassette")
			plane(e,-w*.5,w*.5,base+h,top,cream)
		else:
			var n := roundi(w/3.6)
			for k in n:
				var l := -w*.5+w*k/n
				for j in 2:
					opening(e,l,l+w/n,base+h*j,base+h*(j+1),l+w*.5/n,base+h*j+.85,1.35,1.55,
							cream if j else tile,"plaster" if j else "cassette",2)
		plane(e,-w*.5,w*.5,top,top+.3,cream)
		part(e,Vector3(0,base+h-.1,.03),w+.06,.12,.1,Color("8a7458"),"enamel")
	var face: Transform3D = faces[0][0]
	doors(pos(face,-.35,.31,.06),1.15,2.15,1,plinth,1.,2.1)
	flight(pos(face,-.35,0,.05),3.2,1.3,2,.157,TAUPE,false)
	var hood := pos(face,-1.2,3.2,.05).rotated_local(R,.32)
	part(hood,Vector3(0,0,.75),4.9,.07,1.55,Color("7c2930"),"metal")
	part(hood,Vector3(0,-.2,1.5),4.9,.22,.05,Color("7c2930"),"metal")
	for x: float in [-3.5,1.1]:rod(face*Vector3(x,1.7,.08),face*Vector3(x,2.75,1.4),.025,SLATE,"steel",6)
	# Notice sheet with small print: only the headings are legible.
	part(face,Vector3(5.8,1.45,.06),3.7,2.3,.06,Color("d9d9d6"),"enamel")
	part(face,Vector3(7.05,3.45,.095),1.1,.24,.012,Color("3c7f57"))
	for k in 5:part(face,Vector3(4.9,3.1-k*.24,.095),1.3-.12*(k%3),.05,.012,Color("8f949b"))
	part(face,Vector3(6.75,1.75,.095),1.4,.95,.012,Color("9b7f78"))
	letters("РАБОТА РОССИИ",pos(face,5.9,4.42,.08),3.,.36,Color("2c5ba0"),.03)
	for a: float in [0.,PI*.5]:
		var mark := pos(face,4.05,4.27,.08)
		part(mark,Vector3(0,-.09 if a==0. else -.28,0),.56 if a==0. else .18,.18 if a==0. else .56,.05,Color("d24a30"),"enamel")
	part(face,Vector3(2.4,2.1,.07),.75,.4,.03,Color("8a6b3c"),"enamel")
	t.blocks.add(4,pos(face,2.4,2.7,.18))
	t.blocks.add(4,pos(faces[1][0],-5.2,4.7,.18))
	roof(pos(f,-14.545,0,9.865),21.69,12.99,top+.3,1.5,green,true,cream,.55)
	roof(pos(f,-17.825,0,-4.,PI*.5),24.72,15.13,top+.28,1.5,green,true,cream,.55)

func _labour_gate(f: Transform3D) -> void:
	# Concrete fence closing the yard, a low passage behind it.
	var pale := Color("cfd0ca")
	for i in 2:
		var g := ground_frame(f,-2.6+2.2*i,15.9)
		part(g,Vector3(0,-.5,0),2.14,2.75,.13,pale,"stone")
		for x: float in [-.8,-.27,.27,.8]:
			for y: float in [.3,.82,1.34,1.86]:
				var stud := g*Vector3(x,y,.05)
				rod(stud,stud+g.basis.z*.07,.2,pale.lightened(.12),"stone",4,.05)
	var link := pos(f,-1.5,0,4.3)
	plane(link,-2.2,2.2,-.5,3.3,Color("c9c0ac"))
	part(link,Vector3(0,3.25,-.5),4.5,.14,1.2,Color("8f9190"),"metal")
	var low := ground_frame(f,-1.6,9.5)
	for i in 3:foliage.append(pos(low,-.5+.5*i,.1+1.2*i,.3*(i%2)).rotated_local(U,i*2.1).scaled_local(Vector3(2.6-.4*i,2.4,2.4-.4*i)))
