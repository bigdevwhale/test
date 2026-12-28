extends "res://game/streets/sovetskaya_yards.gd"
## Individual wings, balconies and ground-floor uses on Leningradskaya.
## The rear stair axes come from mapped entrances. Front projections have
## their own sequence, expressed in metres to preserve the asymmetry.

# Wall finish, plinth finish, wall material, ridge height above parapet.
const SLABS := {
	"l10": ["e6d280","9b755c","plaster",4.1],
	"l10a":["b8a188","775548","brickw",.547],
	"l10v":["c8d6dd","705446","brickw",2.941],
	"l14": ["c8b07f","997566","brickw",.654],
	"l19": ["bf674e","805747","brickw",.534],
	"l21a":["9c5641","6e4a44","brickw",2.747],
	"l24": ["ead8a2","ad7967","plaster",3.7],
	"l26": ["dbcdab","9b6b56","plaster",1.763],
	"l29": ["a08a63","654645","brickw",.479],
	"l29a":["ba9a79","9d493d","brickw",.441],
	"l31": ["a8936c","875045","brickw",.47],
	"l32": ["e5c992","925546","plaster",1.925],
	"l34": ["ebe0c9","b26854","plaster",1.967],
	"l35": ["bca68d","825140","brickw",.487],
	"l36": ["d8bf8c","a66854","plaster",1.976],
	"l38": ["e3cca0","ae755a","plaster",1.942],
	"l39": ["c1ae91","855f4d","brickw",.188],
	"l43": ["b09a76","856044","brickw",.55],
	"l49": ["b9ae90","9c735c","cassette",.527],
	"l51": ["c1a68b","975641","brickw",.504],
	"l53": ["b8ab95","8a5546","brickw",.544],
	"l55": ["b5a893","936551","brickw",.474],
	"l61": ["b3a893","926459","brickw",.131],
	"l71": ["dfc69a","694d40","plaster",1.875],
	"l73": ["dfc89f","92533f","plaster",1.451],
	"l77": ["dcd7ad","7f674f","plaster",1.754],
	"l85": ["e3d3ad","93483e","cassette",1.214],
	"k44": ["e2e4dd","51817d","ks_precast",.914],
	"k48": ["edefeb","356981","ks_precast",.542],
}

# Individual stack patterns. W white PVC, B cobalt iron, A aluminium,
# G unfinished steel, M timber cladding. The index increases by floor.
const STACKS := {
	"l10a":[[-29.46,"GBAA"],[-20.14,"BBWA"],[-10.29,"WAAA"],[.05,"GBGA"],[11.37,"MWGB"],[21.75,"BAWA"],[30.8,"CBAA"]],
	"l24":[[-20.5,"AA"],[-10.3,"AA"],[16.9,"BG"]],
	"l26":[[-12.48,"BA"],[-3.63,"MW"],[5.14,"AA"],[13.12,"BW"]],
	"l29":[[-29.62,"BMAW"],[-20.13,"GWBG"],[-7.75,"AGBB"],[9.41,"BCAB"],[23.12,"BWBA"],[30.67,"BBAW"]],
	"l29a":[[-28.46,"MABA"],[-18.59,"AWWB"],[-5.28,"BAWA"],[6.1,"ABAW"],[18.34,"GGWA"],[28.27,"WWGA"]],
	"l31":[[-32.22,"ACBG"],[-27.75,"BABA"],[-13.52,"BBWA"],[-5.92,"BGAB"],[5.12,"WGBA"],[15.33,"AMAA"],[28.63,"BBAA"],[32.04,"BABG"]],
	"l32":[[-27.91,"BBB"],[-17.42,"CAA"],[-9.44,"GWA"],[.24,"BWG"],[9.17,"AMW"],[18.32,"WWW"],[28.08,"BGA"]],
	"l34":[[-29.66,"WWA"],[-21.74,"GAC"],[-10.6,"AAB"],[-.83,"GMA"],[7.94,"BGG"],[18.38,"BWW"],[28.5,"AAG"]],
	"l35":[[-44.16,"AAWW"],[-30.76,"BGAA"],[-19.11,"ACGB"],[-6.72,"BBAW"],[8.71,"BBAC"],[22.13,"WABC"],[34.66,"ABAM"],[43.53,"BAWA"]],
	"l36":[[-27.1,"AWB"],[-19.72,"BBG"],[-11.14,"CGA"],[-1.16,"ACW"],[8.17,"AGB"],[19.43,"BAG"],[27.19,"AGG"]],
	"l38":[[-22.74,"BWA"],[-13.24,"GWA"],[-3.1,"AAG"],[6.71,"ACW"],[16.15,"AAA"],[23.48,"BBG"]],
	"l39":[[-31.81,"AGGA"],[-22.72,"BABB"],[-13.22,"CGWA"],[-4.59,"MAMC"],[6.56,"WWWA"],[14.43,"ABBB"],[23.38,"ACWG"],[32.74,"ABGA"],[41.19,"GBCW"]],
	"l43":[[-31.22,"BGAA"],[-23.08,"BWWW"],[-14.67,"BGWA"],[-6.31,"BGWA"],[3.29,"AGMA"],[12.64,"MGAG"],[22.12,"CGWB"],[30.02,"BWWC"]],
	"l51":[[-28.46,"BAWW"],[-17.55,"AABW"],[-9.23,"BAMA"],[4.27,"BBAA"],[14.98,"ACBA"],[26.13,"GWAA"]],
	"l53":[[-27.13,"WABW"],[-13.52,"GAWA"],[5.34,"AABB"],[20.73,"WWMA"],[29.16,"AGGW"]],
	"l55":[[-28.11,"BAAA"],[-15.04,"WMAA"],[-3.69,"AWWB"],[8.73,"ACWA"],[19.55,"WWWA"],[28.7,"BBAA"]],
	"l71":[[-13.02,"BAG"],[-3.47,"WWB"],[6.14,"CAW"],[13.02,"BAA"]],
	"l73":[[-21.72,"BWBA"],[-13.67,"BBWA"],[-5.04,"WBBG"],[4.11,"AAWA"],[12.86,"CBBA"],[22.1,"AAAW"]],
	"l77":[[-12.52,"WW"],[-3.28,"WW"],[4.85,"WW"],[13.32,"WA"]],
	"l85":[[-30.11,"WWWW"],[.54,"WCWW"],[31.52,"WWWA"]],
}

# Shop entrance centres and widths correspond to the hardstands in the
# surface generator. Empty captions are intentionally left unlettered.
const COUNTERS := {
	"l24":[[-20.1,5.4,"","b23331"],[-8.6,5.6,"","bd3a33"],[24.2,4.6,"","3e69a4"]],
	"l26":[[7.8,9.4,"","2c363b"]],
	"l32":[[-22.,8.15,"","275461"]],
	"l34":[[14.8,8.52,"","9d4337"]],
	"l36":[[20.3,9.71,"","80483b"]],
	"l38":[[.6,8.26,"","2c4f9c"]],
	"l39":[[-18.3,14.18,"ЦЕНТР","ab302e"],[-4.5,9.44,"OZON","2853ce"]],
	"l43":[[-13.9,4.9,"LED","e2e0d5"],[-5.6,6.2,"БАРС","373b39"],[12.6,4.6,"","d9d6cc"],[17.6,5.,"КУЛИНАРИЯ","2a2626"],[27.9,6.6,"АПТЕКА","46a5a2"]],
	"l53":[[-29.4,9.,"АККУМУЛЯТОРЫ","b3302c"],[-18.2,9.22,"","8a412f"],[6.1,10.76,"","2b4c8e"]],
	"l71":[[-11.1,8.65,"","2f8f86"],[2.77,9.36,"","2a7f74"],[12.48,8.47,"САН МЯСЫЧ","452e32"]],
	"l73":[[-3.21,11.21,"","39594a"]],
	"l77":[[-11.5,9.37,"","486752"],[6.4,11.13,"АЛЛА","b68a44"]],
}

func _slot_plan(w: float,axis: Array,step: float) -> Array:
	axis.sort_custom(_order)
	axis.append([w*.5,0.,""])
	var plan := []
	var edge := -w*.5
	for mark: Array in axis:
		var l := maxf(-w*.5,mark[0]-mark[1]*.5)
		var r := minf(w*.5,mark[0]+mark[1]*.5)
		if r<=edge+.02:continue
		if l>edge+.01:
			var repeat := maxi(1,roundi((l-edge)/step))
			for j in repeat:
				var p := lerpf(edge,l,float(j)/repeat)
				var q := lerpf(edge,l,float(j+1)/repeat)
				plan.append([p,q,(p+q)*.5,"room" if q-p>1.82 else "blank"])
		if mark[1]>.01:
			l = maxf(l,edge)
			plan.append([l,r,clampf(mark[0],l+.03,r-.03),mark[2]])
		edge = r
	return plan

func _axes(b: Dictionary,w: float,front: bool) -> Array:
	var name: String = b.ks
	var axes := []
	var stair := front if name=="k48" else not front
	if stair:
		for u: float in b.ks_doors:
			axes.append([u if front else -u,3.376 if name=="k48" else 2.854,"door"])
		if name not in ["l10","l10v","l14","l19","l21a","l49","l77","l85"]:
			var n := b.ks_doors.size() as int
			for i in range(1,n):
				var center: float = (b.ks_doors[i-1]+b.ks_doors[i])*(.5 if front else -.5)
				var pair := name in ["k48","k44"]
				if pair:
					var broad := 5.86 if name=="k48" else 4.93
					axes.append([center-broad*.51,broad,"WWWWWWWW"])
					axes.append([center+broad*.51,broad,"CCWWWAWW"])
				else:
					axes.append([center,3.27,["ABWA","BGAW","CAWB","ABBG"][i%4]])
	elif name=="l49":
		axes.append([-.41,5.08,"atrium"])
	elif name=="l14":
		axes.append([-9.2,3.79,"service"])
	elif name in ["k48","k44"]:
		for i in b.ks_doors.size():
			var u: float = b.ks_doors[i]
			axes.append([-u if not front else u,6.32 if name=="k48" else 5.51,"WWWWWAWW"])
	else:
		for row: Array in STACKS.get(name,[]):
			axes.append([row[0],4.919 if name=="l85" else 3.42,row[1]])
	return _slot_plan(w,axes,3.31 if name in ["l10","l14","l19","l21a","l49"] else 2.854)

func _skip_store(name: String,u: float) -> bool:
	if name=="l14":return absf(u+9.2)<6.31
	for q: Array in COUNTERS.get(name,[]):
		if absf(u-q[0])<q[1]*.5+.81:return true
	return false

func _storefront(f: Transform3D,center: float,width: float,label: String,accent: Color,
		base: float,fh: float,offset := 0.) -> void:
	var a := pos(f,center,0,.074)
	var high := base+fh-.116
	var lhs := -width*.5
	var rhs := width*.5
	part(a,Vector3(0,-.091,.021),width,high+.075,.126,CREAM,"cassette")
	part(a,Vector3(0,-.152,.031),width+.025,.493,.194,COFFEE,"stone")
	for side: int in [-1,1]:
		var start := lhs+.387 if side<0 else offset+1.316
		var end := offset-1.316 if side<0 else rhs-.387
		var span := end-start
		if span<.863:continue
		var count := maxi(1,roundi(span/2.09))
		for j in count:
			var u := start+(j+.5)*span/count
			window(pos(a,u,.613,.137),span/count-.128,high-1.291,2,high-1.66,IVORY,.213)
	flight(pos(a,offset,0,.192),2.453,1.176,2,.157,TAUPE,false)
	doors(pos(a,offset,.314,.161),1.764,2.382,2,IVORY,.38,2.092)
	awning(pos(a,offset,0,.082),2.871,1.319,2.663,accent,false,true,.121)
	if label!="":
		shop_strip(pos(a,0,high-.552,.217),width-.133,.617,label,accent,{"LED":LEAF,"ЛАМА":VERMILION,"КУЛИНАРИЯ":VERMILION}.get(label,IVORY))
	else:
		part(a,Vector3(0,high-.426,.18),width+.077,.458,.311,accent,"enamel")

func _swell(key: String,tint: Color,j: int,col: int,stair: bool) -> Color:
	match key:
		"l29a":
			if j==0:return Color("e5d28c")
		"l49":
			if j==0:return Color("7d5548")
		"l85":
			if j==0:return Color("813631")
		"l36":
			if j==0:return Color("d9a26a")
		"l32","l38":
			if j==0:return Color("dbb768")
		"l71":
			if j==0:return Color("cf9a55")
		"l73":
			if j==0:return Color("dcc072")
		"l19","l21a":
			if stair or col%4==0:return Color("e2d4b8")
		"k48","k44":
			var low := 4 if key=="k48" else 2
			if j<low:
				return Color("91c88d") if not stair else Color("84c686")
			if j==low:return Color("bddeb2")
	return tint

func _house_wall(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,front: bool,
		xshift := .0) -> void:
	var spec: Array = SLABS[b.ks]
	var color := Color(spec[0])
	var mat: String = spec[2]
	var lv := int(b.lv)
	var key: String = b.ks
	var plan := _axes(b,w,front)
	var n := 0
	var highrise := key in ["k44","k48"]
	for col: Array in plan:
		var l: float = col[0]
		var r: float = col[1]
		var u: float = col[2]
		var code: String = col[3]
		var span := r-l
		var staircase := code=="door"
		var plain := code in ["blank","room","atrium","door","service"]
		var trim := minf(1.49 if n%4 else 1.99,2.*minf(u-l,r-u)-.316)
		if key=="l14":trim = minf(span-.627,2.021 if n%4==0 else 1.641)
		var form := 2 if trim>1.81 else 0
		if staircase:
			if key=="k48":
				var a := pos(f,u,0,.063)
				flight(a,3.71,1.297,1,.143,TAUPE,false)
				doors(pos(a,0,.143,.091),2.828,2.237,2,BLUE,.223)
				awning(a,4.027,1.505,2.583,BLUE,false,true,.239)
				part(a,Vector3(0,2.573,.801),4.153,.229,1.61,Color("3c659a"),"metal")
			else:t.blocks.stairwell(pos(f,u,0,.068),false)
		elif n%3==1 and not (front and _skip_store(key,u+xshift)):
			grating(f,u,base-.412)
		for j in lv:
			var y := base+j*fh
			var tone := _swell(key,color,j,n,staircase)
			var facing := "plaster" if key=="l29a" and j==0 else mat
			var covered := j==0 and front and _skip_store(key,u+xshift)
			if code=="blank" or code=="atrium" or covered or (j==0 and staircase):
				plane(f,l,r,y,y+fh,tone,facing)
			elif staircase:
				var h := .939 if highrise else 1.52
				var sill := y+.084 if not highrise else y+.667
				opening(f,l,r,y,y+fh,u,sill,1.566 if highrise else 1.296,h,tone,facing)
			elif not plain and (j>0 or highrise):
				var letter := code[clampi(j-1,0,code.length()-1)]
				var shade: Color = SCREEN.get(letter,SILVER)
				var kind := "closed" if letter in ["B","C","W"] else ("vinyl" if letter=="M" else "aluminium")
				if highrise and j<(4 if key=="k48" else 2):shade = Color("86c282")
				var size := minf(span-.071,6.372 if highrise else 4.854)
				plane(f,l,r,y,y+fh,tone,facing)
				if highrise:
					var cen := (l+r)*.5
					# Continuous horizontal balcony glazing in two joined bays.
					for s: float in [-1.,1.]:
						balcony(pos(f,cen+s*size*.248,y+.046,-.091),size*.502,shade,kind,j==lv-1,.714,fh)
				else:
					balcony(pos(f,(l+r)*.5,y+.046,0),size,shade,kind,j==lv-1,1.074,fh)
			elif trim<.7:
				plane(f,l,r,y,y+fh,tone,facing)
			else:
				opening(f,l,r,y,y+fh,u,y+.771,trim,1.523,tone,facing,form)
				if key=="l43" and n%2==1:
					# Panels of red brick between the windows of one floor.
					for s: float in [-1.,1.]:
						var near := u+s*(trim*.5+.07)
						var far := r-.03 if s>0. else l+.03
						plane(f,minf(near,far),maxf(near,far),y+.72,y+2.34,Color("93573f"),"brickw",.013)
				if key=="l85" and j>0 and n%3!=0:
					plane(f,u-trim*.5-.022,u+trim*.5+.022,y-.511,y+.729,Color("974a40"),"cassette",.027)
			if key in ["l19","l21a"] and j>=1 and (n+1)%3==0:
				part(f,Vector3(r-.053,y,.063),.196,fh+.041,.181,CREAM,"brickw")
		if not staircase and plain and n%14==5 and lv>2:
			add_cooler(f,r-.461,base+fh*mini(3,lv-1)-.545)
		n+=1
	if key in ["l29","l31"]:_courses(f,w,base,fh,lv,[.36,2.53])
	var upper := base+lv*fh+.48
	for s: float in [-1.,1.]:downpipe(f,s*(w*.5-.293),upper)
	if not front and not highrise:gas_pipe(f,w,base+1.902,1)
	if key in ["l24","l26","l32","l34","l36","l38","l71","l73","l77"]:
		part(f,Vector3(0,base+fh-.155,.083),w+.082,.168,.135,IVORY)
		if key=="l77":part(f,Vector3(0,base+fh-.274,.168),w+.128,.338,.125,Color("78a944"),"enamel")
	if key=="l85":
		part(f,Vector3(0,base+fh-.104,.078),w+.121,.137,.137,Color("d5bd90"))
	if front:
		for q: Array in COUNTERS.get(key,[]):
			_storefront(f,q[0]-xshift,q[1],q[2],Color(q[3]),base,fh)

func _courses(f: Transform3D,w: float,base: float,fh: float,lv: int,rows: Array) -> void:
	# Raised brick courses that rule the facade horizontally.
	for j in lv:
		for y: float in rows:
			plane(f,-w*.5,w*.5,base+j*fh+y,base+j*fh+y+.085,Color("66543f"),"brickw",.011)

func _house_end(b: Dictionary,f: Transform3D,w: float,base: float,fh: float,which: int) -> void:
	var spec: Array = SLABS[b.ks]
	var tint := Color(spec[0])
	var key: String = b.ks
	var mat: String = spec[2]
	var lv := int(b.lv)
	var bay := (key in ["l31","l35","l51","l55"] and which==3) or (key in ["l53","l31"] and which==2)
	var windows := key in ["l10","l10a","l10v","l14","l19","l21a","l24","l26","l32","l34","l36","l38","l43","l49","l71","l73","l77","l85","k44","k48"]
	for j in lv:
		var y := base+j*fh
		var tone := _swell(key,tint,j,0,false)
		if key=="l49" and j>0 and j%2==0:tone=Color("dedacb")
		if bay:
			plane(f,-w*.5,w*.5,y,y+fh,tone,mat)
			for s: float in [-1.,1.]:
				var u := s*1.564
				if j>0:
					var style := ("WBAW" if which==3 else "ABAC")[j-1]
					balcony(pos(f,u,y+.011,.008),3.12,SCREEN[style],"closed",j==lv-1)
				else:
					sill_shadow(pos(f,u,y+.768,.021),1.686,1.495)
		elif windows:
			var count := 3 if key in ["l10","l14","l19","l21a","l49","l85"] else 2
			for i in count:
				var u := w*((i+.5)/count-.5)
				var a := u-.5*w/count
				var c := u+.5*w/count
				if i==1 and key in ["l10","l49","l85"]:
					plane(f,a,c,y,y+fh,tone,mat)
				else:
					opening(f,a,c,y,y+fh,u,y+.814,1.279,1.448,tone,mat)
		else:
			plane(f,-w*.5,w*.5,y,y+fh,tone,"plaster" if key=="l29a" and j==0 else mat)
	if key=="l29a":gas_pipe(f,w,base+1.723,-1)
	if key in ["l29","l29a"]:_courses(f,w,base+(fh if key=="l29a" else 0.),fh,lv-(1 if key=="l29a" else 0),[.3,.88,1.46,2.04,2.62])
	if key=="l49" and which==3:
		# Side entrance of the hotel under a red canopy.
		doors(pos(f,2.6,0,.07),1.5,2.3,2,COFFEE,.3)
		roof(pos(f,2.6,0,.75),3.2,1.4,2.7,.45,Color("9c322b"))
		part(f,Vector3(-2.4,2.55,.09),3.4,.55,.12,Color("d8d5c8"),"enamel")
	if key=="l53" and which==2:
		shop_strip(pos(f,w*.5-1.9,base+2.27,.146),3.9,.617,"",Color("b3302c"),IVORY)
	if key=="l55" and which==2:
		part(f,Vector3(0,.2,.05),w+.05,1.25,.1,Color("3c5fa0"),"enamel")
	if key in ["l24","l26","l32","l34","l36","l38","l71","l73","l77"]:
		part(f,Vector3(0,base+fh-.155,.083),w+.082,.168,.135,IVORY)
	if key=="l77":part(f,Vector3(0,base+fh-.274,.168),w+.128,.338,.125,Color("78a944"),"enamel")

func _accent(b: Dictionary,f: Transform3D,w: float,base: float,fh: float) -> void:
	var key: String = b.ks
	var hw := w*.5
	var upper := base+fh*int(b.lv)+.479
	match key:
		"l10":
			barrier(f,-hw+.2,hw-.12,3.98,"iron")
			for i in 12:
				plant(f,w*((i+.42)/12.-.5),2.771,1.54,.899)
			for i in 34:
				var post := ground_frame(f,lerpf(-hw+.2,hw-.12,i/33.),3.98)
				part(post,Vector3(0,-.4,0),.44,1.84,.44,Color("c4ad7d"),"brickw")
				part(post,Vector3(0,1.44,0),.54,.09,.54,Color("a58f66"),"stone")
			for x in [-43.,-30.7,-18.4,-6.1,6.2,18.5,30.8,43.1]:
				var cap := pos(f,x,upper+.301,-.268)
				pediment(cap,3.5,2.15,5.2,Color("e6d280"),Color(b.roof))
				window(pos(cap,0,.2,.067),1.2,1.02,2)
		"l14":
			var darkblue := Color("244992")
			var c := pos(f,-9.2,0,.067)
			part(c,Vector3(0,.0,.324),11.97,3.282,.761,Color("d4bf93"),"brickw")
			var landing := pos(c,-1.35,0,.71)
			flight(landing,7.976,.978,2,.157,TAUPE,false)
			for s: float in [-1.,1.]:
				var x := -.37+s*1.314
				part(c,Vector3(x,.311,.717),1.168,2.337,.157,COCOA,"enamel")
				part(c,Vector3(x,.374,.806),1.048,2.195,.089,Color("624133"),"enamel")
				part(c,Vector3(x+s*.382,1.384,.875),.044,.342,.052,ALU,"steel")
			window(pos(c,-3.65,1.153,.732),1.296,1.426,2)
			window(pos(c,3.41,1.129,.733),1.577,1.477,2)
			awning(c,12.41,1.966,2.787,darkblue,false,true,.909)
			for x in [-15.,-11.31,-7.75]:
				part(c,Vector3(x,.727,.092),3.411,1.424,.112,Color("cec8b6"),"enamel")
				for j in 4:
					part(c,Vector3(x-.36,.956+j*.272,.16),1.813,.112,.026,JADE)
					part(c,Vector3(x+1.033,.956+j*.272,.16),.631,.114,.026,Color("a78464"))
			part(c,Vector3(8.06,.794,.063),4.271,1.754,.119,Color("5d929b"),"enamel")
			part(c,Vector3(8.06,1.114,.132),4.27,.493,.05,IVORY,"enamel")
		"l24","l26":
			var gaps := [-23.2,-17.,-11.6,-5.6,21.4,26.6] if key=="l24" else [3.6,12.]
			var left := -hw+.27
			for i in range(0,gaps.size(),2):
				if gaps[i]>left+1.5:barrier(f,left,gaps[i],4.8,"barrier")
				left = gaps[i+1]
			if hw-left>1.5:barrier(f,left,hw-.15,4.8,"barrier")
		"l39":
			pass
		"l43":
			for p: Vector2 in [Vector2(-hw,-17.),Vector2(-11.,-8.7),Vector2(-2.4,9.8)]:
				barrier(f,p.x,p.y,5.83,"xbar_black")
			# Low shrubs along the kerb in front of the shops.
			for i in 20:
				if i%7!=6:plant(f,10.6+i*1.12,9.15,1.5,.72+.1*(i%3))
		"l38":
			barrier(f,-hw,-3.4,5.6,"xbar")
			barrier(f,4.8,hw,5.6,"xbar")
		"l36":
			# Cellar shop under a small yellow gable.
			var porch := pos(f,12.6,0,.05)
			for s: float in [-1.,1.]:
				part(porch,Vector3(1.45*s,-.5,1.),.35,2.9,2.,Color("a39c8e"),"stone")
			doors(pos(porch,0,.02,.06),1.7,2.15,2,GRAPHITE,.2)
			pediment(pos(porch,0,2.4,2.2),3.6,1.05,2.2,Color("e0b84a"),Color("b5a03c"))
		"l49":
			var stripe := pos(f,-.41,0,.087)
			for j in range(1,5):
				var z := pos(stripe,0,base+fh*j-.189,.042)
				window(z,4.92,fh+.047,3,0.,PEWTER,.763)
			part(stripe,Vector3(0,0,.065),5.14,3.339,.197,PUTTY,"cassette")
			doors(pos(stripe,0,.129,.19),4.649,2.634,4,IVORY,.799)
			flight(stripe,5.384,1.193,1,.141,TAUPE,false)
			awning(stripe,5.986,1.686,2.756,Color("8b3630"),false,false,.231)
			roof(pos(stripe,0,0,.887),5.798,1.683,2.961,.519,Color("88322f"))
			shop_strip(pos(stripe,0,3.471,1.661),4.667,.509,"НЕФТЯНИК",IVORY,Color("264461"))
			for j in 23:
				var u := w*(float(j)/22.-.5)
				part(f,Vector3(u,upper,.122),.036,.582,.039,GRAPHITE,"enamel")
			part(f,Vector3(0,upper+.532,.121),w,.046,.048,GRAPHITE,"enamel")
		"l53":
			var shelter := ground_frame(f,-6.11,12.547)
			stop_shelter(shelter)
		"l71","l73":
			barrier(f,-hw+.22,-5.58,5.42,"xbar")
			barrier(f,-.916,hw-.14,5.44,"xbar")
		"l85":
			for x in [-30.11,.54,31.52]:
				pediment(pos(f,x,upper-.12,.92),6.153,1.29,5.473,Color("aa5245"),COFFEE)
		"k48":
			for u: float in b.ks_doors:
				if absf(u)<70.:plant(f,u-4.71,4.923,1.276,.836)
	if key=="l39":return
	var number := key.substr(1).replace("a","А").replace("v","В")
	var plaque := hw-1.153
	if key in ["l24","l43","l71","l73","l77"]:plaque=-hw+1.34
	porch_marker(f,"КУЙБЫШЕВА" if key.begins_with("k") else "ЛЕНИНГРАДСКАЯ",number,plaque,2.595)

func tenement(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var key: String = b.ks
	var lv := int(b.lv)
	var base := 1.063 if key in ["l29a","l53","l85"] else .794
	if key=="l10":base=.473
	var fh := 2.946 if key in ["l24","l26","l32","l34","l36","l38","l71","l73","l77"] else FLAT_H
	var spec: Array = SLABS[key]
	var wall := Color(spec[0])
	var toe := Color(spec[1])
	var metal := Color(b.roof)
	var rise: float = spec[3]
	var high := base+lv*fh+.48
	var pitched := rise>1.3
	if key in ["l39","l61"]:
		_bent_house(b,base,fh)
		return
	rect(f,w,d)
	for j in 4:
		var face := frame_at(f,w,d,j)
		var width := w if j<2 else d
		panel_width = width/maxf(1.,roundf(width/3.08))
		watertable(face,width,base,toe,"cassette" if key in ["l49","l85"] else "stone")
		plane(face,-width*.5,width*.5,high-.48,high,wall,spec[2])
		part(face,Vector3(0,high-.124,.086),width+.233,.157,.211,IVORY if pitched else PEWTER,"enamel")
		if j<2:_house_wall(b,face,width,base,fh,j==0)
		else:_house_end(b,face,width,base,fh,j)
	roof(f,w,d,high,rise,metal,pitched,wall,.395 if pitched else .222)
	var n := maxi(2,b.ks_doors.size())
	for i in n:
		var x := w*((i+.5)/n-.5)
		var chimney := pos(f,x,high+rise*.444,-1.074)
		if pitched and key!="l10":
			part(chimney,Vector3(0,0,0),.858,2.136,.737,Color("a04133"),"metal")
			part(chimney,Vector3(0,2.077,0),.981,.123,.896,SLATE,"metal")
		else:
			add_part("flue" if key=="l10" else "ventilator",
					chimney.scaled_local(Vector3(.976,1.248,1.411)))
	if key=="k48":
		for u: float in b.ks_doors:
			var block := pos(f,u,high+.11,-.84)
			part(block,Vector3.ZERO,4.241,2.587,4.226,CEMENT,"ks_precast")
			part(block,Vector3(0,2.573,0),4.573,.223,4.59,PEWTER,"enamel")
	_accent(b,frame_at(f,w,d,0),w,base,fh)
	if key=="l43":
		var foot := preload("res://game/streets/stepped_plinth.gd").new(t,range_end)
		for j in 4:foot.footing(frame_at(f,w,d,j),w if j<2 else d,toe)
		for u: float in b.ks_doors:foot.steps(pos(frame_at(f,w,d,1),-u,0,.07),2.5,1.5,TAUPE)
		for q: Array in COUNTERS.l43:foot.steps(pos(frame_at(f,w,d,0),q[0],0,.27),2.45,1.9,TAUPE)

func _bent_house(b: Dictionary,base: float,fh: float) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var lv := int(b.lv)
	var high := base+fh*lv+.557
	var spec: Array = SLABS[key]
	var c := Color(spec[0])
	var poly := outline(b)
	t.block(poly)
	var edges := elevations(poly,b.y)
	for e in edges:
		var a: Transform3D = e[0]
		var w: float = e[1]
		var normal := a.basis.z.dot(f.basis.z)
		var center := f.affine_inverse()*a.origin
		watertable(a,w,base,Color(spec[1]))
		plane(a,-w*.5,w*.5,high-.568,high,c,spec[2])
		part(a,Vector3(0,high-.147,.11),w+.239,.155,.238,MILK,"enamel")
		if w<4.2:
			plane(a,-w*.5,w*.5,base,high-.55,c,spec[2])
			continue
		if key=="l39" and w>92.:
			var adapted := b.duplicate()
			adapted.ks_doors=[]
			for u: float in b.ks_doors:adapted.ks_doors.append(u-center.x)
			_house_wall(adapted,a,w,base,fh,normal>0.,center.x)
			if normal>0.:
				porch_marker(a,"ЛЕНИНГРАДСКАЯ","39",w*.5-1.399,2.565)
				for p: Vector2 in [Vector2(-56.,-21.6),Vector2(-14.8,-6.8),Vector2(-1.4,54.)]:
					barrier(f,p.x,p.y,17.3,"xbar")
			continue
		var n := maxi(1,roundi(w/3.15))
		var span := w/n
		for i in n:
			var x := span*(i+.5)-w*.5
			var stair := normal<-.77 and i%5==2
			var bay := normal>.77 and i%5 in [1,3]
			if stair:t.blocks.stairwell(pos(a,x,0,.082),false)
			for j in lv:
				var low := base+fh*j
				if j==0 and stair:
					plane(a,x-.5*span,x+.5*span,low,low+fh,c,spec[2])
				elif j>0 and bay:
					plane(a,x-.5*span,x+.5*span,low,low+fh,c,spec[2])
					balcony(pos(a,x,low+.046,0),span-.073,SILVER if i%2 else IVORY,
							"aluminium" if i%3==0 else "closed",j==lv-1)
				else:
					opening(a,x-.5*span,x+.5*span,low,low+fh,x,low+(.11 if stair else .784),
							minf(1.62,span-.56),1.503,c,spec[2])
		if w>18.:
			downpipe(a,-w*.5+.258,high)
			if normal<-.75:gas_pipe(a,w,base+1.915,-1)
	if key=="l61":
		porch_marker(pos(f,-.4,0,19.429),"ЛЕНИНГРАДСКАЯ","61",-1.13,2.645)
	flat_cap(poly,b.y+high,Color(b.roof))
	for k in range(2,20,2):
		var x := b.ks_frame[2]*(k/20.-.5) as float
		var tr := pos(f,x,high-.132,11.132-absf(x)*.392 if key=="l61" else -2.104)
		if Geometry2D.is_point_in_polygon(Town.v2(tr.origin),poly):add_part("ventilator",tr)
