extends "res://game/streets/sovetskaya_homes.gd"
## Tukaya apartment blocks. The coloured entries in the stack schedule
## are lower-to-upper balcony cladding, read from the road.

func start() -> void:
	if not t.mats.has("sov_folded"):
		super.start()
		model_sites.clear()
	else:
		materials(1963)
	for source in [t.d.houses,t.world.city.houses]:
		for original: Dictionary in source:
			if not original.has("tuk"):continue
			var b := original.duplicate()
			b.ks = original.tuk
			b.ks_frame = original.tuk_frame
			b.ks_doors = original.tuk_doors
			model_sites[b.ks] = b

# Face, footing, finish and ridge rise at each address.
const T_HOMES := {
	"t1":  ["e1d3b6","954833","brickw",.996],
	"t2":  ["d2c5ad","75372e","brickw",1.206],
	"t13": ["e3dac6","643f36","plaster",1.522],
	"t14": ["e4d1ad","817971","plaster",1.715],
	"t15": ["e2cb98","884741","plaster",1.479],
	"t15a":["cdbca0","875d4d","brickw",.785],
	"t16": ["dda47d","a19b8d","plaster",1.657],
	"t16a":["d9d3ad","8a4940","plaster",1.433],
	"t17": ["e2d29f","62423c","brickw",1.379],
	"t18": ["dfe0c8","5f3d33","plaster",1.625],
	"t24": ["dfd4b8","596882","plaster",1.419],
	"t24a":["e5d6ba","825546","plaster",1.937],
	"t32a":["dec599","9b644f","plaster",1.987],
	"l36a":["c6ad90","894c3d","brickw",.914],
	"l49a":["c4a589","754639","brickw",.762],
	"l83": ["cab49c","845141","brickw",.973],
}

const T_BAYS := {
	"t1":[[-43.17,"BBGW"],[-36.51,"CBBA"],[-26.47,"WWBW"],[-19.63,"BCAB"],
		[-9.71,"BBBW"],[-2.81,"BBBB"],[6.58,"WBWG"],[13.42,"CBWB"],
		[23.75,"GABW"],[30.47,"ABBB"],[39.71,"BWBB"],[46.17,"CCBW"]],
	"t2":[[-45.13,"BBBA"],[-35.41,"BCBB"],[-29.16,"WWBB"],[-19.51,"BWBB"],
		[-13.19,"BBBA"],[-3.63,"ABBB"],[2.62,"BBBW"],[12.23,"BCBB"],
		[18.5,"BBCB"],[28.31,"CWBB"],[34.79,"BBBA"],[44.35,"BCBW"]],
	"t13":[[-16.82,"BBB"],[-8.37,"BBA"],[.71,"BBW"],[9.22,"BCC"],[16.61,"ABW"]],
	"t14":[[-14.67,"ABB"],[-5.48,"BBA"],[4.18,"BBB"],[13.66,"MWB"]],
	"t15":[[-23.66,"BCB"],[-17.5,"BBA"],[-9.02,"BBB"],[3.86,"BBA"],[13.46,"BWB"],[22.92,"MBB"]],
	"t15a":[[-24.38,"ABGW"],[-15.04,"WWBW"],[-5.1,"ABAB"],[4.84,"CBBG"],[14.2,"BBCW"],[23.25,"CWGA"]],
	"t16":[[-23.31,"AAB"],[-14.41,"BAA"],[-5.35,"BCB"],[8.7,"AAB"],[15.72,"BBB"],[22.58,"ABB"]],
	"t16a":[[-43.8,"WCBB"],[-34.34,"BWAA"],[-27.43,"ABCB"],[-18.83,"CABW"],[-10.31,"BAGW"],
		[-3.17,"BBWW"],[6.73,"WWGA"],[13.62,"BAAW"],[22.73,"WBGW"],[29.84,"GCBW"],[39.82,"BBGA"],[46.13,"BWAW"]],
	"t17":[[-23.43,"BCA"],[-14.6,"BBA"],[-5.37,"BAB"],[4.05,"CAA"],[13.56,"BGB"],[22.93,"BWA"]],
	"t18":[[-22.87,"WWA"],[-14.16,"GWW"],[-6.2,"GAB"],[.31,"TTA"],[13.52,"BCB"],[22.27,"WWA"]],
	"t24":[[-22.65,"WCCG"],[-13.73,"CABB"],[-4.67,"WBBA"],[4.14,"ABBA"],[13.24,"BBBB"],[22.26,"GABC"]],
	"t24a":[[-17.11,"CCB"],[-7.87,"BAW"],[1.32,"CCB"],[10.23,"BCA"],[17.28,"WBB"]],
	"t32a":[[-15.16,"GS"],[-5.88,"CB"],[4.24,"CW"],[14.13,"GB"]],
	"l36a":[[-17.94,"GWGWW"],[-9.41,"CAWAW"],[-1.42,"CWWAW"],[10.73,"ABWWW"],[17.54,"AWWAB"]],
	"l49a":[[-20.66,"ABWG"],[-11.26,"WCWW"],[-2.84,"BBAC"],[7.94,"CABW"],[18.36,"CBBW"]],
	"l83":[[-8.16,"CCAWB"],[.16,"WCWWW"],[8.39,"ACGWC"]],
}

# From, to and colour of the closed part of the ground floor.
const T_SHEETED := {
	"t1":[-8.2,7.,"8c2a30"],
	"t2":[-20.7,-6.7,"7c3034"],
}

# Doors in the street front that have no stairwell behind them.
const T_SHOPDOORS := {"t15":[-20.9,-4.6],"t18":[17.6]}

func _t_number(key: String) -> String:
	return key.substr(1).replace("a","А")

func _t_street(key: String) -> String:
	return "ЛЕНИНГРАДСКАЯ" if key.begins_with("l") else ("ГАГАРИНА" if key=="g42" else "ТУКАЯ")

func _t_plan(b: Dictionary,w: float,front: bool,offset: float) -> Array:
	var axis := []
	if front:
		for row: Array in T_BAYS[b.ks]:
			if absf(row[0]-offset)<w*.5-.721:
				axis.append([row[0]-offset,3.396,row[1]])
		for u: float in T_SHOPDOORS.get(b.ks,[]):
			axis.append([u-offset,2.31,"room"])
	else:
		for u: float in b.ks_doors:
			if b.ks!="t24" and absf(u-offset)<w*.5-.911:
				axis.append([offset-u,2.847,"door"])
		if b.ks not in ["t24","l36a","t32a"]:
			for i in range(1,b.ks_doors.size()):
				var x: float = offset-(b.ks_doors[i]+b.ks_doors[i-1])*.5
				axis.append([x,3.33,"BBGW" if i%2 else "ABWC"])
	return _slot_plan(w,axis,3.023 if b.ks in ["t13","t14","t15","t16","t17","t18"] else 2.866)

func _t_shopspace(key: String,u: float) -> bool:
	for door: float in T_SHOPDOORS.get(key,[]):
		if absf(u-door)<.4:return true
	match key:
		"t1":return absf(u+14.55)<2.57
		"t13":return u< -1.9 or u>3.1
		"t15a":return absf(u-9.68)<4.03
		"t17":return true
		"t24":return absf(u-8.7)<3.54
	return false

func _t_colour(key: String,wall: Color,j: int,i: int,stair: bool) -> Color:
	match key:
		"t1":
			if j==0:return Color("8f2f33")
		"t14":
			if j==0:return Color("cb8f79")
		"t16":
			if j>0 and (i%2==0 or stair):return Color("ead3a6")
		"t16a":
			if j==0 and i%3==1:return Color("dc9d78")
		"t18":
			if j>0 and i%3==2:return Color("d5d9c4")
		"t24":
			if j==0 and i>10:return Color("d8b8a4")
	return wall

func _t_row(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,front: bool,offset := 0.) -> void:
	var key: String = b.ks
	var n := int(b.lv)
	var spec: Array = T_HOMES[key]
	var wall := Color(spec[0])
	var mat: String = spec[2]
	var high := base+n*fh+.48
	var plan := _t_plan(b,w,front,offset)
	for i in plan.size():
		var bay: Array = plan[i]
		var l: float = bay[0]
		var r: float = bay[1]
		var x: float = bay[2]
		var tag: String = bay[3]
		var stair := tag=="door"
		var plain := tag in ["room","door","blank"]
		var covered := front and _t_shopspace(key,x+offset)
		if stair:
			t.blocks.stairwell(pos(f,x,0,.068),false)
		elif not covered and i%3==1:
			grating(f,x,base-.412)
		var aperture := minf(1.482 if i%3 else 1.994,2.*minf(r-x,x-l)-.362)
		for j in n:
			var y := base+j*fh
			var c := _t_colour(key,wall,j,i,stair)
			if front and j==0 and key in T_SHEETED:
				# Dark red ribbed sheet closes part of the ground floor.
				var span: Array = T_SHEETED[key]
				if key=="t1" and x+offset<span[0]:c=wall
				elif x+offset>span[0] and x+offset<span[1]:
					plane(f,l,r,y,y+fh,Color(span[2]),"sov_folded",.03)
					continue
			if tag=="blank" or (j==0 and (covered or stair)):
				plane(f,l,r,y,y+fh,c,mat)
			elif j>0 and not plain:
				var code := tag[mini(j-1,tag.length()-1)]
				var shade: Color = SCREEN.get(code,PEWTER)
				if key=="t18" and code=="T":shade = Color("86b1b6")
				var style := "closed" if code in ["B","C","W"] else ("vinyl" if code=="M" else "aluminium")
				var width := minf(r-l-.108,3.246)
				var u := (l+r)*.5
				plane(f,l,r,y,y+fh,c,mat)
				if code=="S":
					sill_shadow(pos(f,u,y+.178,.029),1.546,2.287)
					style = "rail_full"
				balcony(pos(f,u,y+.057,.01),width,shade,style,j==n-1,.952,fh)
			elif stair:
				opening(f,l,r,y,y+fh,x,y+.094,1.31,1.523,c,mat)
			elif aperture>.71:
				opening(f,l,r,y,y+fh,x,y+.772,aperture,1.536,c,mat,2 if aperture>1.8 else 0)
			else:
				plane(f,l,r,y,y+fh,c,mat)
			if key=="t14" and front and not stair and aperture>.71 and (plain or j==0):
				_t_checks(f,l,r,x,aperture,y,fh,j==0)
			if key in ["t14","t16"] and i%3==0 and j>0:
				part(f,Vector3(l+.061,y,.038),.142,fh+.006,.081,CREAM,"plaster")
		if tag=="room" and i%11==4:
			add_cooler(f,l+.418,base+fh*mini(3,n-1)-.487)
	for s: float in [-1.,1.]:downpipe(f,s*(w*.5-.29),high)
	if not front:
		gas_pipe(f,w,base+2.054,1)
	if key in ["t14","t16","t18","t24","t24a","t32a"]:
		part(f,Vector3(0,base+fh-.121,.038),w+.102,.143,.122,Color("93a5a2") if key=="t18" else CREAM,"plaster")

func _t_end(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,left: bool) -> void:
	var key: String = b.ks
	var spec: Array = T_HOMES[key]
	var face := Color(spec[0])
	var mat: String = spec[2]
	var n := int(b.lv)
	var xs := []
	match key:
		"t1","t2":xs = [-w*.23,w*.23]
		"t13":xs = [-2.7,.1,3.29] if left else [-3.1,2.12]
		"t14","t15","t16","t17","t18":xs = [-w*.239,w*.231]
		"t24","t24a","t32a":xs = [-w*.271,w*.28]
		"l83","l36a":xs = [-w*.264,.27,w*.281]
		_:xs = [-w*.271] if left else []
	var edge := -w*.5
	for i in range(maxi(1,xs.size())):
		var r: float = (xs[i]+xs[i+1])*.5 if i+1<xs.size() else w*.5
		for j in n:
			var y := base+fh*j
			var tone := _t_colour(key,face,j,i+1,false)
			if xs.is_empty() or j==0 and key in ["t13","t24"]:
				plane(f,edge,r,y,y+fh,tone,mat)
			else:
				var width := 1.475 if i==0 or key!="t13" else 1.209
				opening(f,edge,r,y,y+fh,xs[i],y+.768,width,1.526,tone,mat)
				if key=="t14":_t_checks(f,edge,r,xs[i],width,y,fh,j==0)
		edge = r
	if key=="t24":
		var u := -4.96 if left else 2.91
		entry(pos(f,u,0,.137),2.581,Color("3c5378"),3,1.377,MILK,false,0.,false,1.357)
		window(pos(f,1.66 if left else -2.91,1.51,.086),1.49,1.52,2,1.42,IVORY)
	if key=="t13":
		_t_pharmacy_end(f,w,left)
	if key=="t14" and left:
		porch_marker(f,"ШАШИНА","21",w*.5-1.11,2.89)
	if key in ["t14","t16","t18"]:
		part(f,Vector3(0,base+fh-.121,.038),w+.102,.143,.122,CREAM,"plaster")
	grating(f,.221,base-.411)

func _t_home(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var base := .831 if key in ["t13","t17","t24","l36a","l83"] else .774
	var fh := 2.946 if key=="t32a" else FLAT_H
	var high := base+int(b.lv)*fh+.48
	var spec: Array = T_HOMES[key]
	var wall := Color(spec[0])
	var rise: float = spec[3]
	var poly := outline(b)
	t.block(poly)
	var edges := []
	if key=="l36a":
		edges = elevations(poly,b.y)
	else:
		for k in 4:edges.append([frame_at(f,w,d,k),w if k<2 else d])
	for row: Array in edges:
		var e: Transform3D = row[0]
		var width: float = row[1]
		var local := f.affine_inverse()*e
		var forward := local.basis.z.z
		watertable(e,width,base,Color(spec[1]))
		plane(e,-width*.5,width*.5,high-.48,high,wall,spec[2])
		part(e,Vector3(0,high-.119,.081),width+.195,.163,.212,MILK,"enamel")
		if absf(forward)>.96:
			_t_row(b,e,width,base,fh,forward>0.,local.origin.x)
		elif width>5.:
			_t_end(b,e,width,base,fh,local.basis.z.x<0.)
		else:
			plane(e,-width*.5,width*.5,base,high-.48,wall,spec[2])
	if key=="l36a":
		flat_cap(poly,b.y+high,Color(b.roof))
	else:
		roof(f,w,d,high,rise,Color(b.roof),rise>1.19,wall,.29)
	var count := maxi(2,b.ks_doors.size())
	for i in count:
		var x := w*((i+.5)/count-.5)
		var chimney := pos(f,x,high+rise*.344,-1.23)
		if rise>1.19:
			part(chimney,Vector3.ZERO,.786,1.772,.651,Color(b.roof),"metal")
			part(chimney,Vector3(0,1.729,0),.927,.113,.824,SLATE,"metal")
		else:
			add_part("ventilator",chimney.scaled_local(Vector3(.976,1.248,1.411)))
	var a := frame_at(f,w,d,0)
	if key=="l36a":a=pos(f,-7.54,0,8.885)
	_t_details(b,f,a,w,base,fh)

func _t_pharmacy_end(e: Transform3D,w: float,left: bool) -> void:
	var a := pos(e,(w*.5-2.95)*(1. if left else -1.),0,.082)
	if left:
		part(a,Vector3(0,0,.053),5.952,.392,.211,Color("422f30"),"stone")
		shop_strip(pos(a,0,2.904,.223),6.12,.728,"АПТЕКА",Color("20604f"),Color("e9cf55"))
		for s: float in [-1.,1.]:
			window(pos(a,s*1.35,.648,.071),1.978,1.947,1,.0,Color("3d3333"),.332)
		porch_marker(e,"ШАШИНА","19",-w*.5+1.4,2.581)
	else:
		shop_strip(pos(a,0,2.896,.205),6.02,.656,"АПТЕКА",Color("282232"),IVORY)
		window(pos(a,.681,1.089,.066),1.327,1.436,2,1.083,GRAPHITE)
		add_cooler(e,-4.478,2.246)
		ac(pos(e,-1.276,2.179,.089))

func _t_facing(f: Transform3D,u0: float,u1: float,y0: float,y1: float,c: Color,mat := "cassette",z := .05) -> void:
	part(f,Vector3((u0+u1)*.5,y0,z),u1-u0,y1-y0,.09,c,mat)

func _t_thirteen(f: Transform3D) -> void:
	# May 2025: a dark board runs over the left half, a parcel office with
	# an ochre surround stands under it. The second pharmacy is at the right end.
	var board := Color("3a2a26")
	_t_facing(f,-19.3,-1.75,2.84,3.42,board,"cassette",.13)
	_t_facing(f,-19.3,-7.55,0.,.42,Color("4a3230"),"stone",.03)
	var a := pos(f,-16.8,0,.13)
	flight(a,2.31,.92,1,.157,TAUPE,false)
	doors(pos(a,0,.157,.03),1.52,2.33,2,GRAPHITE,.24,2.08)
	for s: float in [-1.,1.]:
		part(a,Vector3(1.09*s,.06,.02),.52,2.72,.12,IVORY,"cassette")
	window(pos(f,-13.4,1.17,.08),1.78,1.5,2,0.,Color("4b3a35"))
	window(pos(f,-10.1,1.17,.08),1.02,1.5,1,0.,Color("4b3a35"))
	_t_facing(f,-7.5,-1.8,-.5,2.84,Color("b48432"))
	var b := pos(f,-6.47,0,.13)
	flight(b,1.93,.87,1,.157,TAUPE,false)
	doors(pos(b,0,.157,.03),1.29,2.39,1,Color("1f2022"),.24,2.12)
	window(pos(f,-3.55,.93,.13),2.27,1.76,1,0.,Color("4b3a35"))
	rod(f*Vector3(-7.13,3.13,.17),f*Vector3(-7.13,3.13,.22),.19,IVORY,"enamel",16)
	letters("СДЭК",pos(f,-5.86,3.135,.19),1.92,.36,IVORY,.05)
	# Separate small shop before the pharmacy, no readable name.
	_t_facing(f,3.25,7.62,-.5,2.86,Color("c9b48a"))
	_t_facing(f,3.55,6.05,2.52,2.8,Color("6f8a80"),"enamel",.11)
	window(pos(f,4.8,.98,.12),2.41,1.45,2,0.,IVORY)
	flight(pos(f,6.86,0,.12),1.41,.74,1,.157,TAUPE,false)
	doors(pos(f,6.86,.157,.12),.98,2.2,1,IVORY,.24,2.02)

func _t_checks(f: Transform3D,l: float,r: float,x: float,span: float,y: float,fh: float,low: bool) -> void:
	# Painted squares of no. 14: teal under the ground-floor windows and in
	# two thin bands beside them, brick strips through the upper windows.
	var teal := Color("7fa3a8")
	var brick := Color("c08873")
	var a := maxf(l,x-span*.5-.13)
	var b := minf(r,x+span*.5+.13)
	if low:
		plane(f,a,b,y+.02,y+.73,teal,"plaster",.02)
		for h: float in [.83,2.03]:
			plane(f,l,a,y+h,y+h+.23,teal,"plaster",.02)
			plane(f,b,r,y+h,y+h+.23,teal,"plaster",.02)
		plane(f,l,a,y+2.5,y+fh-.13,teal,"plaster",.02)
		plane(f,b,r,y+2.5,y+fh-.13,teal,"plaster",.02)
	else:
		a = maxf(l,a-.14)
		b = minf(r,b+.14)
		plane(f,a,b,y,y+.73,brick,"plaster",.02)
		plane(f,a,b,y+2.36,y+fh,brick,"plaster",.02)
		plane(f,a,x-span*.5-.06,y+.73,y+2.36,brick,"plaster",.02)
		plane(f,x+span*.5+.06,b,y+.73,y+2.36,brick,"plaster",.02)

func _t_seventeen(e: Transform3D,w: float) -> void:
	# Bays measured from the panorama of May 2025. The right-hand end of
	# the row is hidden by trees there, its two windows are an estimate.
	var x := w*.5
	var brown := Color("54433c")
	var orange := Color("c4532b")
	var yellow := Color("d3aa48")
	var white := Color("dfdbcf")
	var green := Color("1c563f")
	_t_facing(e,-x,-20.3,-.5,2.9,brown)
	window(pos(e,-24.95,.74,.12),2.36,1.83,2,0.,GRAPHITE)
	flight(pos(e,-21.71,0,.12),1.6,.8,1,.157,TAUPE,false)
	doors(pos(e,-21.71,.157,.12),1.13,2.3,1,IVORY,.24,2.06)
	_t_facing(e,-20.3,-15.62,-.5,2.9,yellow)
	_t_facing(e,-19.98,-19.32,.02,2.9,orange,"cassette",.11)
	_t_facing(e,-19.98,-15.9,2.42,2.9,orange,"cassette",.12)
	flight(pos(e,-17.62,0,.12),1.9,.8,1,.157,TAUPE,false)
	doors(pos(e,-17.62,.157,.12),1.38,2.2,2,IVORY,.24,2.02)
	_t_facing(e,-15.62,-5.65,-.5,2.9,yellow)
	window(pos(e,-13.72,.71,.12),2.12,1.85,1,0.,IVORY)
	window(pos(e,-10.55,.71,.12),2.02,1.85,1,0.,GRAPHITE)
	window(pos(e,-7.42,.71,.12),1.36,1.85,1,0.,GRAPHITE)
	_t_facing(e,-5.65,-3.92,.02,2.9,Color("6b352d"))
	doors(pos(e,-4.78,.05,.12),1.12,2.28,1,GRAPHITE,.24,2.02)
	_t_facing(e,-3.92,14.86,-.5,2.9,white)
	window(pos(e,.18,.67,.12),2.41,1.86,2,0.,GRAPHITE)
	_t_facing(e,-1.72,2.02,-.02,.58,green,"cassette",.14)
	flight(pos(e,3.52,0,.12),3.3,1.02,1,.157,TAUPE,false)
	doors(pos(e,3.52,.157,.12),1.42,2.26,2,IVORY,.24,2.04)
	for s: float in [-1.,1.]:
		window(pos(e,3.52+s*1.21,.32,.12),.62,1.98,1,0.,IVORY)
	shop_strip(pos(e,3.6,2.34,.24),2.52,.4,"ИЗОБИЛИЕ",Color("97312b"),IVORY)
	_t_facing(e,5.62,14.86,-.02,.58,green,"cassette",.14)
	_t_facing(e,8.42,8.6,.1,2.9,Color("2e332f"),"enamel",.12)
	_t_facing(e,14.86,x,-.5,2.9,brown)
	for u: float in [18.1,23.2]:
		window(pos(e,u,.74,.12),2.7,1.83,2,0.,GRAPHITE)
	# One sloping sheet over the whole row, light soffit beneath.
	var lid := pos(e,0,3.17,1.29)
	lid.basis = lid.basis*Basis(Vector3.RIGHT,.13)
	part(lid,Vector3.ZERO,w+.288,.09,2.62,Color("74554f"),"metal")
	part(lid,Vector3(0,-.055,0),w+.07,.05,2.52,CREAM)
	part(e,Vector3(0,2.84,2.57),w+.29,.2,.07,CREAM,"enamel")

func _t_pharmacy_right(f: Transform3D) -> void:
	var e := pos(f,13.74,0,.166)
	part(e,Vector3(0,.01,.037),11.978,3.411,.093,Color("d9c8a9"),"plaster")
	part(e,Vector3(0,.014,.078),11.983,.303,.126,SMOKE,"stone")
	for u: float in [-3.88,-.274]:
		window(pos(e,u,1.197,.126),2.153,1.314,1,0.,SMOKE)
		part(e,Vector3(u,2.377,.149),2.204,.185,.269,SLATE,"metal")
		for i in 12:
			part(e,Vector3(u,1.189+i*.109,.192),2.134,.096,.051,Color("4e4143"),"enamel")
	var door := pos(e,3.861,0,.171)
	flight(door,3.091,1.629,3,.157,Color("494243"),false)
	doors(pos(door,0,.471,.047),1.689,2.235,2,GRAPHITE,.116,2.067)
	side_ramp(door,-1,-1.526,7.199,1.629,.471,Color("4c4648"))
	var p := door*Vector3(1.437,.431,.11)
	var q := door*Vector3(1.437,.431,1.64)
	var r := door*Vector3(1.437,.095,2.473)
	pipe([p+U*.979,q+U*.979,r+U*.979],.033,SMOKE,"enamel",7)
	for point in [p,q,r]:rod(point,point+U*.979,.026,SMOKE,"enamel",6)
	t.rail(Town.v2(p),Town.v2(r))
	for i in 5:
		var s := float(i)/4.
		var u := -2.31-s*5.648
		add_part("scroll",pos(door,u,.398-s*.337,1.654).scaled_local(Vector3(.651,.68,1.)))
	part(e,Vector3(0,2.848,1.082),11.996,.153,2.134,Color("322f3a"),"steel")
	part(e,Vector3(0,2.841,1.092),11.859,.028,2.014,MILK)
	for u: float in [-5.768,-2.16,1.938,5.712]:
		rod(e*Vector3(u,.004,1.859),e*Vector3(u,2.915,1.859),.031,SMOKE,"enamel",8)
	for u: float in [-4.47,-1.41,1.364,4.211]:
		entry_light(e,u,2.793,1.237)
	part(e,Vector3(0,2.926,2.136),12.031,.698,.142,Color("271f32"),"enamel")
	letters("ДАРУХАНӘ  АПТЕКА",pos(e,-3.091,3.264,2.222),4.821,.369,IVORY,.041)
	letters("АПРЕЛЬ",pos(e,2.804,3.264,2.23),4.731,.536,IVORY,.044)
	var purple := Color("bd268d")
	ring(e*Vector3(-.121,3.258,2.243),e.basis.z,.304,.049,purple,"enamel",18,5)
	letters("А",pos(e,-.121,3.258,2.245),.436,.541,purple,.046)
	for turn in [0.,PI*.5]:
		part(pos(e,5.821,3.286,2.26).rotated_local(B,turn),Vector3(0,-.091,0),.586,.182,.113,purple,"enamel")

func _t_details(b: Dictionary,f: Transform3D,e: Transform3D,w: float,base: float,fh: float) -> void:
	var key: String = b.ks
	var x := w*.5-1.23
	match key:
		"t1":
			entry(pos(e,-14.55,0,.069),2.974,Color("224e87"),3,1.617,Color("344a60"),true,0.,true)
			part(e,Vector3(-14.55,2.932,1.241),3.58,.246,2.319,Color("2b567e"),"metal")
		"t13":
			_t_thirteen(e)
			_t_pharmacy_right(e)
			barrier(f,-23.6,22.6,17.5,"t_cross")
			x = -.93
		"t14":
			barrier(f,-19.6,19.4,19.3,"t_cross")
		"t15a":
			_storefront(e,9.68,6.446,"АРС",Color("604037"),base,fh)
		"t17":
			_t_seventeen(e,w)
			x = -26.082
		"t15":
			# Two doors in the street front, a portal and a dark lean-to.
			_t_facing(e,-22.,-19.75,.05,2.75,Color("cf9d76"),"plaster",.06)
			entry(pos(e,-20.9,0,.1),1.24,Color("7a5a45"),1,.9,Color("354a3e"),false)
			entry(pos(e,-4.6,0,.08),1.3,Color("33302f"),1,1.05,GRAPHITE,false)
		"t18":
			plane(e,-2.62,-.71,base+.03,base+.69,Color("dc9a70"),"plaster",.03)
			entry(pos(e,17.6,0,.08),1.46,Color("8d2f33"),2,1.12,MILK,false)
			part(e,Vector3(18.9,2.62,.09),.82,.42,.08,Color("a93238"),"enamel")
		"t24":
			entry(pos(e,8.7,0,.127),3.294,Color("2a4366"),4,1.678,GRAPHITE,true,0.,true)
			part(e,Vector3(4.9,2.749,.177),4.033,.538,.143,Color("426291"),"enamel")
			part(e,Vector3(8.7,3.135,1.124),4.917,.171,2.448,Color("2f4560"),"metal")
		"l36a":x = -12.704
	porch_marker(e,_t_street(key),_t_number(key),x,2.762,.237 if key in ["t13","t17"] else .096)
