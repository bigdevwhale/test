extends "res://game/streets/kuibysheva_parts.gd"
## Individual residential elevations. Balcony codes run from the lowest
## projecting slab up to the coping, as seen from the street.

const HOMES := {
	"k6":  ["c4bdad","513e39","brickw"],
	"k7":  ["c8c0ae","a65045","brickw"],
	"k10": ["aea799","6e2c2b","brickw"],
	"k15a":["c5bdb0","694038","brickw"],
	"k23": ["cfbfab","8b4937","brickw"],
	"k33": ["bfaf97","a7523c","brickw"],
	"k35": ["c0b5ac","9b5849","brickw"],
	"k37": ["ddd9c8","878577","ks_precast"],
	"k38": ["d1c3aa","857a6b","brickw"],
	"k42": ["bca484","344968","brickw"],
	"s1":  ["c5baa4","754336","brickw"],
	"s1a": ["cbbda5","745141","brickw"],
	"s4":  ["cec1a8","868982","ks_precast"],
	"s6":  ["d4c8a9","888984","ks_precast"],
	"s10": ["c7bcb0","7b4938","brickw"],
	"s13": ["ded2b7","b8562d","plaster"],
	"s15a":["d5cbbb","7c786c","brickw"],
	"s23": ["ddcca7","b88452","plaster"],
	"s29": ["e0d5c1","91523c","brickw"],
}
const STREET_BAYS := {
	"k7":[[-51.61,"WOBC"],[-44.9,"BABB"],[-31.77,"GBBA"],[-24.84,"BBCB"],
			[-14.28,"VAWB"],[-7.61,"BKBB"],[11.64,"BBBA"],[18.4,"WBGB"],
			[31.32,"ABBC"],[38.1,"ABCB"],[50.92,"OBBW"],[57.34,"BBBA"]],
	"k10":[],
	"k15a":[[-42.86,"CCBA"],[-32.3,"GABA"],[-23.2,"CWBW"],[-13.7,"BABB"],
			[-2.2,"BCAA"],[8.3,"BGBA"],[17.9,"WWAB"],[28.5,"BBAW"],[39.1,"ABBC"]],
	"k33":[[-43.81,"CCAB"],[-31.1,"AGCW"],[-23.6,"WGAA"],[-11.5,"AAWA"],
			[1.64,"CCGA"],[14.06,"WAGW"],[25.3,"ABAA"],[33.5,"ACBC"],[42.73,"WWCA"]],
	"k35":[],
	"k38":[[-28.1,"CCBB"],[-21.45,"BGWA"],[-12.1,"BABB"],[-5.7,"CAAB"],
			 [10.33,"AAGA"],[16.71,"GAGG"],[25.41,"BCAC"],[30.7,"BAAG"]],
	"k42":[[-25.51,"CBWB"],[-12.06,"WWWW"],[25.1,"GGBC"]],
	"s1":[[-55.5,"BAAG"],[-39.65,"CGGB"],[-23.28,"WBBB"],[-12.32,"BAGB"],
			[8.57,"BCAA"],[23.88,"BGBC"],[39.61,"BAWA"],[56.18,"BGBB"]],
	"s4":[[-53.28,"LLLL"],[-46.1,"LLAL"],[-29.12,"LLLL"],[-21.02,"LLLL"],
			[-1.42,"LLML"],[6.22,"LLAL"],[25.25,"LLLL"],[33.09,"LLWL"],[51.31,"LLLL"]],
	"s6":[[-52.11,"LLML"],[-44.41,"LLAL"],[-25.63,"LLGL"],[-17.76,"LLLL"],
			[-.19,"LLLL"],[7.93,"LLAL"],[26.83,"LLML"],[34.51,"LLLL"],[51.45,"LLLL"]],
	"s10":[[-12.31,"CAGG"],[-3.14,"WGMA"],[7.18,"GAWA"],[13.12,"GAAB"]],
	"s13":[[-12.76,"WBB"],[-3.68,"WWG"],[3.71,"GAG"],[12.64,"WWA"]],
	"s23":[[-13.12,"AAA"],[-4.47,"WWB"],[4.17,"BAA"],[12.48,"BBG"]],
	"s29":[[-29.16,"WWA"],[-22.11,"BBA"],[-15.04,"ABB"],[-6.27,"BBT"],
			[3.69,"BWW"],[12.81,"BBB"],[20.32,"BBB"],[29.55,"AAC"]]
}
const SCREEN := {
	"B":Color("345695"), "W":Color("dddcd5"), "C":Color("c5c6bf"),
	"A":Color("979fa1"), "G":Color("778189"), "M":Color("8f7960"),
	"O":Color("b66a35"), "L":Color("73333a"), "T":Color("318477"),
	"K":Color("5b94c8"), "V":Color("9c3238"),
	"S":Color("9d9d97"), "R":Color("777f84"),
}

func home(b: Dictionary) -> void:
	var key: String = b.ks
	if key=="k6":
		point_house(b)
		return
	if not b.poly.is_empty():
		folded_block(b)
		return
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var finish: Array = HOMES[key]
	var c := Color(finish[0])
	var plinth := Color(finish[1])
	var base := .81
	var fh := FLAT_H
	var count := int(b.lv)
	if key in ["s13","s23","s29"]:fh = 2.993
	if key=="k7":base = .939
	if key=="s1":base = .968
	var high := base+fh*count+.515
	panel_width = w/roundf(w/3.05)
	rect(f,w,d)
	for j in 4:
		var frame := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(frame,width,base,plinth)
		plane(frame,-width*.5,width*.5,high-.515,high,c,finish[2])
		part(frame,Vector3(0,high-.138,.073),width+.221,.143,.186,
				Color("365e86") if key=="k7" else COPING,"enamel")
		if j<2:
			long_face(b,frame,width,base,fh,j==0)
		else:
			end_face(b,frame,width,base,fh,j==2)
	home_roof(b,f,w,d,high,c)
	front_fittings(b,frame_at(f,w,d,0),w,base,fh)

func home_roof(b: Dictionary,f: Transform3D,w: float,d: float,h: float,c: Color) -> void:
	var key: String = b.ks
	var colour := Color(b.roof)
	var rise := 1.117
	if key=="k7":rise = .561
	if key=="k10":rise = 1.977
	if key in ["s13","s23","s29","k42"]:rise = 1.98
	var apron := .119 if key=="k7" else .455
	roof(f,w,d,h,rise,colour,key in ["s13","s23","s29","k42","s10"],c,apron)
	var count := maxi(2,b.ks_doors.size())
	if key=="k10":count = 5
	if key=="k42":count = 4
	for i in count:
		var offset := w*((i+.5)/count-.5)
		var flue := pos(f,offset,h+rise*.425,.93)
		if key in ["s13","s23","s29"]:
			part(flue,Vector3.ZERO,.738,2.14,.837,CLAY,"brickw")
			part(flue,Vector3(0,1.56,0),.818,.94,.896,Color("824130"),"metal")
			part(flue,Vector3(0,2.413,0),.898,.085,.953,SLATE,"metal")
			continue
		var second := key in ["k7","k10","s1","s4","s6","k35"]
		for s: float in [-1.,1.] if second else [1.]:
			var vent_ := pos(flue,s*1.41,0,-1.62)
			var style := "flue" if key in ["k7","k10","s1","k42"] else "ventilator"
			add_part(style,vent_.scaled_local(Vector3(.915,1.071,1.966)))
		if i%2==0:
			var p := f*Vector3(offset+1.703,h+rise*.622,-1.984)
			rod(p,p+U*1.332,.079,COPING,"enamel",8)
			rod(p+U*1.219,p+U*1.337,.171,PEWTER,"metal",9)
		if key in ["k7","s1"]:
			part(f,Vector3(offset,h+.18,3.922),.91,.533,1.144,TAUPE,"brickw")
			part(f,Vector3(offset,h+.628,3.922),1.02,.087,1.283,COPING,"metal")

func _column_plan(b: Dictionary,front: bool,w: float) -> Array:
	var key: String = b.ks
	var placed := []
	var porch_side := front if key=="k35" else not front
	if porch_side:
		for door: float in b.ks_doors:
			var x := door if front else -door
			placed.append([x,2.56,"door"])
		var doors_: Array = placed.duplicate()
		doors_.sort_custom(_order)
		# The paired loggias are centred on the party walls, not on the
		# stairwell. Each half has independently replaced frames.
		for i in range(1,doors_.size()):
			var center: float = (doors_[i-1][0]+doors_[i][0])*.5
			if key in ["k35","k10"]:
				placed.append([center-1.719,3.43,["WAAA","BBBB","WAAG","CCAG"][i%4]])
				placed.append([center+1.719,3.43,["ABBB","BABB","CCAA","ACGG"][i%4]])
			else:
				var styles := ["BWAB","CWAB","ABBA","BAAB"]
				if key in ["s4","s6"]:styles = ["LLLL","LLMA","LLAL","LALA"]
				if key in ["s13","s23","s29"]:styles = ["BWA","ABA","WWG","AAA"]
				placed.append([center,3.49,styles[i%4]])
		if key=="k10":
			for u: float in [-30.41,-24.29,-6.86,8.73,24.45,30.73]:
				placed.append([u,3.56,"AWBG" if u>0 else "GACW"])
	elif front:
		for marker: Array in STREET_BAYS.get(key,[]):
			placed.append([float(marker[0]),3.59 if key in ["s13","s23","s29","k42"] else 3.42,marker[1]])
	else:
		for i in 6:
			placed.append([w*((i+.5)/6.-.5),3.49,"BCWA"])
	placed.sort_custom(_order)
	placed.append([w*.5,0.,""])
	var plan := []
	var edge := -w*.5
	for mark: Array in placed:
		var left: float = mark[0]-mark[1]*.5
		var gap := left-edge
		var n := maxi(1,roundi(gap/(2.722 if key not in ["s13","s23","s29"] else 2.86)))
		if gap>0.:
			for i in n:
				var a := lerpf(edge,left,float(i)/n)
				var e := lerpf(edge,left,float(i+1)/n)
				var slot := "blind" if e-a<1.78 else "room"
				plan.append([a,e,(a+e)*.5,slot])
		var right: float = minf(w*.5,mark[0]+mark[1]*.5)
		if mark[1]>.01 and right-edge>.5:
			plan.append([maxf(edge,left),right,mark[0],mark[2]])
		edge = right
	return plan

func _order(a: Array,b: Array) -> bool:
	return a[0]<b[0]

func _blocked(key: String,u: float) -> bool:
	match key:
		"k7":return (u>7.2 and u<53.4) or absf(u+5.34)<1.76 or absf(u+58.92)<2.87 or absf(u+48.3)<2.59
		"k10":return absf(u-6.47)<2.12
		"k38":return absf(u+12.2)<3.15 or absf(u-1.22)<3.84 or absf(u-26.5)<2.92
		"k42":return absf(u-6.24)<2.23
		"s1":return absf(u)<3.66
		"s4":return absf(u+4.3)<1.6
		"s6":return absf(u+3.1)<1.62
		"s10":return absf(u-9.83)<4.03
		"s13":return absf(u-7.9)<1.76
		"s23":return absf(u-9.11)<2.42
		"s29":return u>-10.31 and u<27.79
	return false

func long_face(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,front: bool) -> void:
	var key: String = b.ks
	var lv := int(b.lv)
	var spec: Array = HOMES[key]
	var c := Color(spec[0])
	var mat: String = spec[2]
	var plan := _column_plan(b,front,w)
	var index := 0
	for col: Array in plan:
		var left: float = col[0]
		var right: float = col[1]
		var u: float = col[2]
		var style: String = col[3]
		var span := right-left
		var wide := span>2.42 and (index+int(b.id))%4==0
		var ww := minf(2.093 if wide else 1.492,span-.37)
		var h := 1.486
		var stair := style=="door"
		var bay := style not in ["door","blind","room"]
		if stair:
			t.blocks.stairwell(pos(f,u,0,.063),false)
			if index%3==0:add_part("service",pos(f,u+1.087,.79,.07))
		elif index%2==1 and not (front and _blocked(key,u)):
			grating(f,u,base-.456)
		for j in lv:
			var low := base+fh*j
			var high := low+fh
			var tint := c
			if j==0 and front and key=="s1":tint = Color("dfac5c")
			var facing := "plaster" if j==0 and front and key=="s1" else mat
			if style=="blind" or (j==0 and (stair or (front and _blocked(key,u)))):
				plane(f,left,right,low,high,tint,facing)
			elif stair:
				opening(f,left,right,low,high,u,low+.101,1.454,1.635,c,mat)
			elif bay and j>0:
				var code := style[mini(j-1,style.length()-1)]
				plane(f,left,right,low,high,tint,facing)
				var frame := pos(f,u,low+.041,0)
				var depth := 1.19 if key in ["s13","s23","s29","k35"] else 1.019
				var shade: Color = SCREEN[code]
				var type := "closed" if code in ["B","C","W","T","K","V"] else ("vinyl" if code=="M" else "aluminium")
				if code=="L" and (j+index)%4==0:type = "closed"
				if key in ["s4","s6"]:shade = SCREEN.L.darkened(.09*(1.+sin(index*1.73+j*.79)))
				var bw := minf(span-.026,3.499 if key in ["s13","s23","s29","k35"] else 3.249)
				balcony(frame,bw,shade,type,j==lv-1,depth,fh)
			else:
				opening(f,left,right,low,high,u,low+.773,ww,h,tint,facing,2 if wide else 0)
			if front and key in ["s13","s23"] and style=="blind" and j>0:
				plane(f,left,right,low,high,Color("deb273"),"paint",.021)
		if not stair and not bay and index%14==3 and span>2.52:
			add_cooler(f,right-.493,base+fh*(1+index%maxi(1,lv-2))-.43)
		index+=1
	for s: int in [-1,1]:
		downpipe(f,s*(w*.5-.338),base+fh*lv+.514)
	if key in ["k7","s1","s13","s23","s29"]:
		for x: float in [-w*.23,w*.241] if w>54. else [.05]:
			downpipe(f,x,base+fh*lv+.515)
	if not front:
		gas_pipe(f,w,base+1.93,-1)
	if key=="s1" and front:
		part(f,Vector3(0,base+fh-.12,.067),w+.08,.132,.131,IVORY)
	if key in ["s13","s23"] and front:
		for u: float in [-14.87,-1.53,1.55,14.87]:
			for j in range(1,lv):
				part(f,Vector3(u,base+j*fh-.379,.039),1.239,1.031,.066,Color("deae74"))
				part(f,Vector3(u,base+j*fh+.651,.076),1.316,.064,.125,IVORY)

func add_cooler(f: Transform3D,u: float,y: float) -> void:
	t.blocks.add(4,pos(f,u,y,.064))
	var q := pos(f,u,y,.038)
	pipe([q*Vector3(.32,.08,.28),q*Vector3(.435,.068,.103),
		q*Vector3(.49,-.086,0),q*Vector3(.49,-.224,.01)],.023,IVORY,"enamel",6)

func end_face(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,left: bool) -> void:
	var key: String = b.ks
	var finish: Array = HOMES[key]
	var c := Color(finish[0])
	var mat: String = finish[2]
	var lv := int(b.lv)
	if key=="k7":
		# This broad blind end and paired stack face the turn from Osipenko.
		plane(f,-w*.5,w*.5,base,base+fh*lv,c,mat)
		var lower := "WGWG" if left else "WGBB"
		var upper := "WCWW" if left else "GBWA"
		if left:
			lower = "WWGG"
			upper = "WCGA"
		else:
			lower = "AWOB"
			upper = "AWBB"
		for j in range(1,lv):
			var y := base+j*fh+.041
			for i in 2:
				var x := -.26+(i-.5)*3.383
				var code := (lower if i==0 else upper)[j-1]
				var kind := "aluminium" if code in ["A","G"] else "closed"
				if i==1 and j==4:kind = "closed"
				balcony(pos(f,x,y,0),3.369,SCREEN[code],kind,j==lv-1,1.138,fh)
		for s: float in [-1.,1.]:
			plane(f,s*1.67-.802,s*1.67+.802,base+.711,base+2.202,c.darkened(.054),"brickw",.014)
			part(f,Vector3(s*1.67,base+2.174,.036),1.983,.135,.067,PUTTY,"stone")
		part(f,Vector3(-1.63,-.144,.081),.869,1.985,.126,GRAPHITE,"enamel")
		part(f,Vector3(-1.63,-.046,.164),.758,1.789,.049,Color("696b67"),"enamel")
		part(f,Vector3(-1.39,.706,.21),.056,.174,.059,COPING,"steel")
		gas_pipe(f,w,base+1.853,1 if left else -1)
		return
	if key=="k10":
		clad_end(f,w,base,fh,lv,left)
		return
	if key in ["s4","s6","k10","k35","k42"]:
		plane(f,-w*.5,w*.5,base,base+lv*fh,c,mat)
		if key in ["s4","s6"]:
			for j in lv:
				if key=="s4" and not left:
					# Two unequal columns face Kuybysheva.
					sill_shadow(pos(f,.04,base+j*fh+.84,0),1.42,1.411)
					sill_shadow(pos(f,2.31,base+j*fh+.84,0),1.12,1.411)
					continue
				var u := 1.751 if left else -1.751
				sill_shadow(pos(f,u,base+j*fh+.84,0),1.362,1.411)
		else:
			var slots := [-2.26,2.26] if key!="k10" else [-.315]
			for u: float in slots:
				for j in lv:sill_shadow(pos(f,u,base+j*fh+.81,0),1.548,1.419)
		if left:gas_pipe(f,w,2.634,1)
		return
	for i in 3:
		var x := (i-1)*w/3.
		for j in lv:
			var y := base+j*fh
			if i==1 and j>0 and key in ["k33","k38","s1"]:
				plane(f,x-w/6.,x+w/6.,y,y+fh,c,mat)
				balcony(pos(f,x,y,0),3.36,SCREEN["WGBA"[j-1]],"closed",j==lv-1)
			else:
				opening(f,x-w/6.,x+w/6.,y,y+fh,x,y+.775,1.521,1.49,c,mat)
	if left:gas_pipe(f,w,2.654,1)

func clad_end(f: Transform3D,w: float,base: float,fh: float,lv: int,left: bool) -> void:
	# Pale insulated panels with a stepped orange band. The two ends mirror
	# each other so that the band climbs away from the street.
	var top := base+fh*lv
	var pale := Color("d9dcd8")
	var orange := Color("c8713f")
	plane(f,-w*.5,w*.5,base,top,pale,"cassette")
	var out := .034
	part(f,Vector3(0,base,out),w+.09,1.02,.07,orange,"cassette")
	var s := 1. if left else -1.
	# Three runs joined by short uprights.
	var x := [-w*.5,-w*.13,w*.2,w*.5]
	var y := [top-4.05,top-3.02,top-1.98]
	for i in 3:
		var a: float = x[i]*s
		var b: float = x[i+1]*s
		part(f,Vector3((a+b)*.5,y[i],out),absf(b-a),1.0,.07,orange,"cassette")
		if i<2:part(f,Vector3(b,y[i],out),.86,y[i+1]-y[i]+1.0,.071,orange,"cassette")
	for e: float in [-1.,1.]:
		part(f,Vector3(e*(w*.5-.02),0,.03),.24,top+.36,.12,Color("6b2f2c"),"enamel")

func gabled_hood(f: Transform3D,w: float,d: float,rise: float,c: Color) -> void:
	# Two green slopes with a closed white gable over the steps.
	var x := w*.5
	var peak := Vector3(0,rise,d)
	for z: float in [d,0.]:
		var a := f*Vector3(-x,0,z)
		var b := f*Vector3(x,0,z)
		var top := f*Vector3(0,rise,z)
		if z>0.:t.quad("paint",a,b,top,top,IVORY,Rect2(0,0,w,rise))
	var edge := .16
	for s: float in [-1.,1.]:
		var low0 := f*Vector3(s*(x+edge),-.06,d+edge)
		var low1 := f*Vector3(s*(x+edge),-.06,0)
		var top0 := f*Vector3(0,rise+.05,d+edge)
		var top1 := f*Vector3(0,rise+.05,0)
		var uv := Rect2(0,0,d,hypot2(x,rise))
		if s<0.:t.quad("metal",low1,low0,top0,top1,c,uv)
		else:t.quad("metal",low0,low1,top1,top0,c,uv)
		# Underside, so that the slope is not open from below.
		if s<0.:t.quad("paint",low0-U*.05,low1-U*.05,top1-U*.05,top0-U*.05,IVORY,uv)
		else:t.quad("paint",low1-U*.05,low0-U*.05,top0-U*.05,top1-U*.05,IVORY,uv)
	rod(f*(peak+Vector3(0,.05,edge)),f*Vector3(0,rise+.05,0),.05,c.darkened(.15),"enamel",6)

func red_tiles(f: Transform3D,u: float,v0: float,v1: float) -> void:
	# Short slabs keep to the ground between the kerb and the steps.
	var n := ceili((v1-v0)/.62)
	for i in n:
		var a := ground_frame(f,u,lerpf(v0,v1,float(i)/n)).origin
		var b := ground_frame(f,u,lerpf(v0,v1,float(i+1)/n)).origin
		var side := f.basis.x*.74
		var c := Color("96594c").lightened(.05*(i%3))
		var up := U*.035
		t.quad("brickw",b-side+up,b+side+up,a+side+up,a-side+up,c,Rect2(0,i*.62,1.48,.62))

func shopfronts(f: Transform3D) -> void:
	# White panelling with a long red canopy on the south-eastern half. The
	# green doors and the ends are photographed, the middle is estimated.
	var white := Color("d8d9d4")
	part(f,Vector3(30.4,-.35,.06),45.8,3.36,.16,white,"cassette")
	part(f,Vector3(30.4,-.35,.075),45.9,.72,.17,Color("b7b6ae"),"stone")
	part(f,Vector3(33.6,2.93,.76),39.2,.66,1.5,Color("b92d25"),"enamel")
	part(f,Vector3(33.6,3.59,.76),39.3,.06,1.56,Color("8f2a25"),"metal")
	part(f,Vector3(33.6,2.87,.76),39.0,.06,1.44,white,"enamel")
	var leaf := Color("2f8a45")
	var green := pos(f,11.9,0,.14)
	flight(green,5.1,1.18,3,.16,CONCRETE,false)
	doors(pos(green,-1.1,.48,.03),1.7,2.22,2,leaf,.62,1.9)
	window(pos(green,1.2,.98,.03),1.9,1.62,3,1.1,leaf)
	for u: float in [18.9,23.4,27.9,32.4,36.9,41.4,45.4]:
		window(pos(f,u,.92,.15),2.5,1.5,3,1.06,IVORY)
	var second := pos(f,49.5,0,.14)
	flight(second,3.2,1.18,3,.16,CONCRETE,false)
	doors(pos(second,0,.48,.03),1.72,2.22,2,IVORY,.4,1.9)
	for u: float in [11.9,49.5,-5.34]:red_tiles(f,u,3.2,9.0)
	entry(pos(f,58.9,0,.05),2.3,Color("8a8f90"),3,1.3,Color("4a4d50"),false,0.,false,1.3)

func front_fittings(b: Dictionary,f: Transform3D,w: float,base: float,fh: float) -> void:
	var key: String = b.ks
	match key:
		"k7":
			var first := pos(f,-58.9,0,0)
			part(first,Vector3(0,-.196,.097),6.32,3.911,.176,Color("798289"),"cassette")
			entry(pos(first,-.29,0,.165),3.51,Color("406d79"),3,1.56,FRAME,true,0.,false,1.88)
			window(pos(first,1.917,1.024,.181),1.152,1.877,1,1.421)
			part(first,Vector3(0,3.184,.21),6.394,.471,.167,Color("f1eee8"),"enamel")
			part(first,Vector3(0,3.236,.298),1.184,.363,.069,Color("904e74"),"enamel")
			var second := pos(f,-48.42,0,.084)
			part(second,Vector3(0,-.096,.013),6.249,3.842,.247,Color("626669"),"cassette")
			entry(pos(second,0,0,.176),3.18,Color("687771"),4,1.457,FRAME,true)
			for s: float in [-1.,1.]:
				window(pos(second,s*2.15,1.127,.162),1.44,1.88,2,1.291)
			entry(pos(f,-5.34,0,.04),3.36,Color("53816a"),5,1.419,Color("774035"),false,0.,false,1.315)
			porch_marker(f,"КУЙБЫШЕВА","7",-62.42,2.9)
			shopfronts(f)
			add_cooler(f,-2.059,8.746)
			for i in 7:plant(f,-2.11+i*1.262,1.508,1.023+wear.randf()*.5,.828+wear.randf()*.551)
			# Gardens below the windows and tall bushes in the wide verge.
			for i in 13:
				plant(f,-44.6+i*2.83+wear.randf()*.9,1.21,1.24+wear.randf()*.56,1.15+wear.randf()*.7)
			for i in 15:
				var u := -57.+i*4.21+wear.randf()*1.6
				# Keep the paths to the doors open.
				if absf(u+5.34)<3.6 or absf(u-11.9)<3.6 or absf(u-49.5)<2.6 or absf(u-58.9)<2.4:continue
				plant(f,u,5.62+wear.randf()*.8,1.4+wear.randf()*.8,1.35+wear.randf()*.95)
		"k10":
			entry(pos(f,6.41,0,.076),3.107,Color("2f7a4c"),5,1.834,FRAME,true,-7.42,true,1.663)
			gabled_hood(pos(f,6.41,3.58,.076),3.72,2.2,.86,Color("2f7a4c"))
			porch_marker(f,"КУЙБЫШЕВА","10",w*.5-1.42,2.86)
		"k35":
			gas_pipe(f,w,3.144,1)
			for u: float in b.ks_doors:
				part(f,Vector3(u,2.541,.962),2.72,.121,1.976,Color("67483b"),"metal")
				part(f,Vector3(u,2.486,1.905),2.806,.173,.123,Color("794c41"),"enamel")
		"k38":
			barrier(f,-32.21,-16.3,4.23)
			barrier(f,-8.4,-2.76,4.23)
			barrier(f,5.67,21.8,4.23)
			for u: float in [-12.2,1.2,26.5]:
				entry(pos(f,u,0,.037),3.721,BURGUNDY,4,1.77)
				for s in [-1.,1.]:window(pos(f,u+s*2.221,1.132,.07),1.559,1.858,2,1.358)
		"k42":
			var p := pos(f,6.293,0,.064)
			flight(p,5.33,2.01,2,.157,Color("717d80"),false)
			part(p,Vector3(0,.27,.043),5.242,2.861,.108,Color("d9d4c9"),"cassette")
			doors(pos(p,0,.312,.126),1.578,2.386,2,IVORY,.654)
			window(pos(p,-1.543,.884,.143),1.051,1.733,1,.6)
			for s: float in [-1.,1.]:
				part(p,Vector3(s*2.627,.264,1.957),.161,2.856,.161,INDIGO,"enamel")
			pediment(pos(p,0,3.04,2.124),5.885,1.314,2.38,IVORY,INDIGO)
			porch_marker(f,"КУЙБЫШЕВА","42",10.29,2.53)
		"s1":
			var p := pos(f,0,0,.054)
			flight(p,7.708,2.047,6,.157,Color("9d654f"),true)
			part(p,Vector3(0,.14,.026),7.588,3.692,.137,Color("c78652"),"plaster")
			doors(pos(p,0,.94,.096),1.916,2.411,2,Color("dec8ae"),.53)
			for s: float in [-1.,1.]:
				window(pos(p,s*2.364,1.584,.141),1.682,1.617,2,1.138,Color("e0c3b0"))
				part(p,Vector3(s*3.756,.178,1.082),.254,1.288,2.248,Color("a4523b"),"stone")
			awning(p,7.9,2.509,3.458,Color("47665d"),true,true,.161)
			porch_marker(f,"ШАШИНА","1",4.952,3.032)
		"s4","s6":
			var x := -4.336 if key=="s4" else -3.127
			entry(pos(f,x,0,.036),2.464,Color("cd9b36"),2,1.432,Color("46535d"),false,0.,false,1.42)
			part(f,Vector3(x,2.923,1.884),3.129,.335,.16,Color("d79f37"),"enamel")
			porch_marker(f,"ШАШИНА","4" if key=="s4" else "6",x+2.072,2.157)
			var drain := -2.189 if key=="s4" else 1.624
			downpipe(f,drain,base+fh*5+.388)
		"s10":
			entry(pos(f,9.9,0,.048),3.41,BURGUNDY,4,1.725)
			shop_strip(pos(f,9.91,2.97,.146),7.69,.781,"КРАСНОЕ & БЕЛОЕ",BURGUNDY,IVORY)
			barrier(f,-16.,4.22,10.837)
		"s13":
			entry(pos(f,7.902,0,.045),2.703,Color("307b73"),5,1.66,Color("6d4836"),false,-5.877,false,1.186)
			porch_marker(f,"ШАШИНА","13",-15.42,2.536)
			barrier(f,-18.54,-4.32,8.13)
			barrier(f,10.9,18.76,8.13)
			stop_shelter(ground_frame(f,.67,10.021))
		"s23":
			entry(pos(f,9.22,0,.048),2.86,Color("825639"),3,1.591)
			porch_marker(f,"ШАШИНА","23",w*.5-1.439,2.582)
			barrier(f,-16.7,5.9,8.346)
		"s29":
			sweets(f)

func sweets(f: Transform3D) -> void:
	var k := pos(f,1.619,0,.037)
	part(k,Vector3(0,-.215,.024),12.597,3.788,.198,Color("d3c4a8"),"cassette")
	for y in [.067,.722]:
		part(k,Vector3(0,y,.145),12.682,.291,.122,Color("b96747"),"cassette")
	window(pos(k,1.457,1.056,.125),4.521,1.552,3,1.189)
	entry(pos(k,-3.117,0,.178),2.839,Color("ae3628"),2,1.432)
	part(k,Vector3(0,2.819,.255),12.66,.657,.311,Color("b7352d"),"enamel")
	var palette := ["4084bc","fccf5b","f19a48","f6c355","ee885c","f3cd4f","ea7737","77ab62","88ac65"]
	for i in 9:
		letters("Вкусняшки"[i],pos(k,(i-4.)*.615,3.14,.434),.549,.485,Color(palette[i]),.029)
	var sign_ := pos(f,13.43,0,.042)
	part(sign_,Vector3(0,-.126,.065),10.648,3.597,.097,Color("79564a"),"cassette")
	window(pos(sign_,-2.816,.61,.112),3.61,2.074,3,1.77,COFFEE)
	doors(pos(sign_,.72,.146,.119),1.816,2.582,2,COCOA,.38)
	shop_strip(pos(sign_,0,2.828,.172),10.681,.552,"ШКАФ-КУПЕ",COCOA,IVORY)
	entry(pos(f,20.511,0,.061),3.71,COFFEE,3,1.418)
	shop_strip(pos(f,23.329,2.917,.171),7.681,.527,"КАРАВАН",GRAPHITE,Color("e4d59a"))
	porch_marker(f,"ШАШИНА","29",-11.82,2.445)

func shop_strip(f: Transform3D,w: float,h: float,label: String,background: Color,text: Color) -> void:
	part(f,Vector3.ZERO,w,h,.155,background,"enamel")
	part(f,Vector3(0,h-.038,.02),w+.042,.048,.224,background.lightened(.163),"steel")
	letters(label,pos(f,0,h*.498,.091),minf(w*.899,label.length()*h*.496),h*.629,text,.026)

func stop_shelter(f: Transform3D) -> void:
	var brown := Color("433f3d")
	var length_ := 5.761
	for x: float in [-2.84,-1.418,0.,1.418,2.84]:
		part(f,Vector3(x,-.291,-.681),.073,2.734,.073,brown,"enamel")
	for i in 4:
		screen_glass(pos(f,(i-1.5)*1.422,.383,-.698),1.374,1.937)
	for y in [.345,2.286]:
		part(f,Vector3(0,y,-.697),length_,.079,.081,brown,"enamel")
	part(f.rotated_local(R,-.04),Vector3(0,2.392,.059),length_+.37,.117,2.231,brown,"metal")
	part(f,Vector3(0,2.281,1.014),length_+.411,.207,.089,brown,"enamel")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*2.839,-.225,.694),.073,2.688,.073,brown,"enamel")
		for y in [.352,2.291]:
			part(f,Vector3(s*2.843,y,.005),.068,.064,1.437,brown,"enamel")
		screen_glass(pos(f,s*2.839,.382,.004,s*PI*.5),1.342,1.943)
		t.rail(Town.v2(f*Vector3(2.84*s,0,-.69)),Town.v2(f*Vector3(2.84*s,0,.69)))
		for i in 2:part(f,Vector3(s*(.611+1.389*i),-.208,-.393),.087,.678,.382,brown,"steel")
	for j in 3:
		part(f,Vector3(0,.436,-.543+j*.135),4.795,.066,.122,Color("90674b"),"wood")
	t.rail(Town.v2(f*Vector3(-2.836,0,-.66)),Town.v2(f*Vector3(2.836,0,-.66)))
	t.add_deck(pos(f,0,.499,-.392),4.695,.423,f.origin.y+.497)

func point_house(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var lv := int(b.lv)
	var c := Color("a39789")
	var high := .739+lv*FLAT_H+.483
	rect(f,w,d)
	for j in 4:
		var frame := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(frame,width,.739,Color("52403b"))
		plane(frame,-width*.5,width*.5,.739,high,c,"brickw")
		part(frame,Vector3(0,high-.18,.06),width+.147,.211,.157,MILK)
		for s: float in [-1.,1.]:
			downpipe(frame,s*(width*.5-.243),high)
		if j<2:
			for i in lv:
				var y := .739+FLAT_H*i
				for s: int in [-1,1]:
					var anchor := pos(frame,s*3.93,y,0)
					if i==0:
						var x := s*3.752
						part(frame,Vector3(x,-.145,.678),1.53,2.939,.199,Color("5e3634"),"metal")
						part(frame,Vector3(x-.756,-.144,.618),.189,3.01,1.311,PUTTY,"brickw")
						sill_shadow(pos(frame,s*5.61,y+.764,.033),1.172,1.461)
					else:
						var finish := "WWGWWW"[i-1] if s<0 else "AWWAWW"[i-1]
						balcony(anchor,4.528,SCREEN[finish],"closed",i==lv-1)
				if j==0:
					if i>0:sill_shadow(pos(frame,0,y+.045,0),1.122,1.655)
				else:
					sill_shadow(pos(frame,0,y+.641,0),1.243,1.578)
			if j==0:
				entry(pos(frame,0,0,.052),2.79,Color("2f8794"),2,1.357,Color("2d6f9c"),false,0.,false,1.654)
				porch_marker(frame,"КУЙБЫШЕВА","6",1.451,2.034)
		else:
			for i in lv:
				var y := .739+FLAT_H*i
				for s: float in [-1.,1.]:
					# Kuybysheva sees one stack by the far corner and a blank wall.
					if j==2 and s>0.:continue
					if i>0:
						balcony(pos(frame,3.261*s,y,0),2.853,
							Color("a9bda6") if j==2 and i==1 else (Color("d8d6c6") if i%4 else SILVER),"closed",i==lv-1,.977)
					else:sill_shadow(pos(frame,s*3.24,y+.747,0),1.617,1.54)
			gas_pipe(frame,width,2.54,1)
	roof(f,w,d,high,2.1,Color(b.roof),true,c,.314)
	for s: float in [-1.,1.]:
		add_part("ventilator",pos(f,s*3.35,high+1.153,-.27).scaled_local(Vector3(1.44,.992,1.)))

func folded_block(b: Dictionary) -> void:
	var key: String = b.ks
	var spec: Array = HOMES[key]
	var f := block_frame(b)
	var poly := outline(b)
	var c := Color(spec[0])
	var plinth := Color(spec[1])
	var mat: String = spec[2]
	var lv := int(b.lv)
	var high := .79+lv*FLAT_H+.518
	t.block(poly)
	var turns: Array = []
	if key=="k37":
		turns = [[30.,-6.9],[29.4,8.2],[16.8,18.4],[3.2,17.9],[-14.7,21.1],[-27.8,21.]]
	elif key=="k23":
		turns = [[21.8,2.9],[15.8,10.9],[-4.3,10.5],[-34.3,10.6]]
	else:
		for u: float in b.ks_doors:turns.append([u,-b.ks_frame[3]*.487])
	var walls := elevations(poly,b.y)
	var entries := {}
	for q: Array in turns:
		var a := f*Vector3(q[0],0,q[1])
		var best := INF
		var candidate := -1
		var x := 0.
		for i in walls.size():
			var e: Transform3D = walls[i][0]
			var w: float = walls[i][1]
			var m := e.affine_inverse()*a
			var shift := clampf(m.x,-w*.5+1.567,w*.5-1.567)
			var score := hypot2(m.x-shift,m.z)
			if key in ["s1a","s15a","k37"] and e.basis.z.dot(f.basis.z)>.66:score+=11.04
			if w>4.18 and score<best:
				best=score
				candidate=i
				x=shift
		if candidate!=-1:entries.get_or_add(candidate,[]).append(x)
	for i in walls.size():
		var e: Transform3D = walls[i][0]
		var w: float = walls[i][1]
		var along := e.basis.z.dot(f.basis.z)
		var street := along>.826
		var bays := w>12.2 and (absf(along)>.72 or key=="k37")
		watertable(e,w,.79,plinth)
		plane(e,-w*.5,w*.5,.79,high,c,mat)
		part(e,Vector3(0,high-.119,.076),w+.157,.146,.182,COPING,"enamel")
		if key=="s1a" and w>13. and e.basis.z.dot(f.basis.x)<-.98:
			preload("res://game/streets/avenues_murals.gd").new(t,384).water(e,w,.79,high-.927)
			continue
		if w<2.77:continue
		if w>9.2:downpipe(e,-w*.5+.34,high)
		var n := maxi(1,roundi(w/(3.68 if key=="k37" else 3.093)))
		var span := w/n
		var positions: Array = entries.get(i,[])
		for x: float in positions:
			t.blocks.stairwell(pos(e,x,0,.054),false)
			for j in range(1,lv):
				sill_shadow(pos(e,x,.827+j*FLAT_H,.033),1.526,1.693)
		for col in n:
			var u := span*(col+.5)-w*.5
			var stair := false
			for x: float in positions:
				if absf(x-u)<2.133:stair=true
			if stair:continue
			var clinic := key=="k23" and street and w>40. and u< -w*.5+8.218
			var pair := bays and ((col%6 in [2,3]) if key=="k37" else (col%5 in [1,3]))
			if key=="s15a" and street and w>5.28:pair=(col in [0,n-1])
			var end_loggia := key=="s1a" and street and w<11.1
			if end_loggia:pair=true
			for j in lv:
				if clinic and j==0:continue
				var y := .79+j*FLAT_H
				if pair and j>0:
					var style: String = ["BABB","WWAA","AWBB","ABBA","BGAA"][(i+col)%5]
					if end_loggia:style = "CCCC" if col!=1 else "CWCW"
					var shade: Color = SCREEN[style[j-1]]
					if end_loggia and style[j-1]=="C":shade=Color("858b73")
					balcony(pos(e,u,y+.018,0),minf(span-.056,4.09),shade,
							"aluminium" if style[j-1] in ["A","G"] else "closed",j==lv-1)
				else:
					sill_shadow(pos(e,u,y+.762,.011),minf(span-.72,1.832 if col%3==0 else 1.497),1.492)
			if col%3==0 and not clinic:grating(e,u,.32)
		if key=="k23" and street and w>40.:
			var door := pos(e,-w*.5+4.141,0,.052)
			part(door,Vector3(0,-.243,.868),7.78,1.069,1.912,Color("a58469"),"brickw")
			cobalt_pane(pos(door,-.124,.731,1.837),7.426,2.068,7,IVORY)
			part(door,Vector3(-.122,2.146,1.89),7.438,.069,.094,IVORY,"enamel")
			doors(pos(door,3.813,.132,.934,PI*.5),1.604,2.646,2,FRAME,.26)
			part(door,Vector3(0,2.756,1.11),8.389,.441,2.64,IVORY,"enamel")
			letters("СТОМАТОЛОГИЯ",pos(door,0,2.982,2.47),4.817,.314,GRAPHITE,.039)
			rect(pos(door,0,0,.97),7.724,1.96)
			flight(pos(door,3.822,0,.996,PI*.5),1.814,.781,1,.152,CONCRETE,false)
		if key=="k37" and w>12. and not street:
			plane(e,-w*.5,w*.5,high-1.392,high-.749,Color("bd806c"),"plaster",.017)
	if key in ["s1a","s15a"]:
		t.poly_hip(poly,b.y+high,Color(b.roof),b.rect)
	else:
		flat_cap(poly,b.y+high,Color(b.roof))
		for q: Array in turns:
			var anchor := pos(f,q[0],high-.094,q[1])
			if Geometry2D.is_point_in_polygon(Town.v2(anchor.origin),poly):add_part("ventilator",anchor)

func pediment(f: Transform3D,w: float,rise: float,d: float,c: Color,cap: Color) -> void:
	var a := f*Vector3(-w*.5,0,0)
	var b := f*Vector3(w*.5,0,0)
	var c0 := f*Vector3(0,rise,0)
	var out := f.basis.z*d
	t.quad("plaster",a,b,c0,c0,c,Rect2(0,0,w,rise))
	t.quad("plaster",b-out,a-out,c0-out,c0-out,c,Rect2(0,0,w,rise))
	var length_ := hypot2(w*.5,rise)
	for s: float in [-1.,1.]:
		var slope := pos(f,s*w*.25,rise*.5,-d*.5).rotated_local(B,-s*atan2(rise,w*.5))
		part(slope,Vector3(0,-.013,0),length_+.11,.108,d+.12,cap,"metal")
		part(slope,Vector3(0,-.087,d*.5+.023),length_+.091,.138,.101,cap.lightened(.053),"enamel")
	part(f,Vector3(0,-.081,-d*.5),w,.079,d,c)
