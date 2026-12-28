extends "res://game/streets/avenues_flats.gd"
## Kutuzova and Zavarykina. Street-facing bays and courtyard stairwells
## have independent spacing. See the orientation notes in docs/kutuzova.md.

# Brick, base, balcony colour, floor spacing, sill height, pitched roof.
const FLATS := {
	"K5":["c7b18b","7f4d43","467795",2.92,.749,true],
	"K7":["d2b88a","733730","39568b",2.92,.703,true],
	"K22a":["c5b095","875448","886e5e",2.93,1.138,false],
	"K23a":["c1ae92","625456","375785",2.86,.846,false],
	"K23d":["d3cab8","834a41","cec9bb",2.87,.881,true],
	"K25":["c6b7a0","6c5249","656d8a",2.92,.716,false],
	"Z2":["d2cabd","73322e","3d558d",2.92,.779,false],
	"Z2a":["a05f42","80523b","2e4e89",2.94,.828,false],
	"Z4":["cfc7ba","843634","516783",2.89,.726,false],
	"Z4a":["cdcac1","877467","b6b6b1",2.94,.793,true],
	"Z13":["bda98f","743b34","acaaa9",2.86,.746,true],
}
const BAY_PATTERN := {
	"K5":"DWLLDWDWLWDWDLLDWWDWL",
	"K7":"WLDWDLDDWLWDWLDWLDWDW",
	"K22a":"WLDWDLDDWLW",
	"K23a":"WDLDDWLDWLDWLLDWDWLDDLDWLDWDLLDW",
	"K23d":"DDWLDWLDWD",
	"K25":"DWDLDWLDWDWLDLDDD",
	"Z2":"WLDWLDWDLDWDDLLWLDWDLDDLWDWLDDWD",
	"Z2a":"DLLWDWDDWLLDDWLDWDLLWD",
	"Z4":"DLWDWLDLDWDWLLDWDWLDLDDWLDDLWDW",
	"Z4a":"DWDLWLLDWDWDLLDWLDW",
	"Z13":"WLDDWDDWDWLDDWDLDWDLD",
}
var edge_id := -1

func design() -> void:
	edge_id=-1
	var row: Array=FLATS[site]
	wall_color=Color(row[0])
	plinth=Color(row[1])
	balcony=Color(row[2])
	storey=row[3]
	base=row[4]
	pitched=row[5]
	finish="brickw"


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	edge_id+=1
	dice.seed=int(house.id)*103+edge_id
	masonry(f,w)
	if w<1.6:return
	if site in ["K5","K7"]:
		part(f,Vector3(0.,height-.77,.017),w+.08,.28,.084,Color("be855c"),"brickw")
		part(f,Vector3(0.,height-.455,.026),w+.138,.123,.131,Color("e4d8c3"),"brickw")
	elif site=="K22a":
		plane(pos(f,0.,base,.014),w,.572,Color("a27557"),"brickw")
		part(f,Vector3(0.,height-.622,.046),w+.149,.24,.14,Color("bb926d"),"brickw")
		if side==1:
			for k in floors:
				part(f,Vector3(.0,base+storey*k+.296,.035),w+.012,.27,.11,Color("c29677"),"brickw")
	elif site=="K23d":
		# The nine-storey tower beyond the clinic is ochre on the
		# lower floors and loses its colour towards the roof.
		for k in 5:
			var tone := Color("bd7661").lerp(wall_color,k/5.)
			plane(pos(f,0.,base+k*storey,.016),w,storey,tone,"brickw")
		part(f,Vector3(0.,height-.936,.03),w+.21,.196,.14,Color("a99d87"),"stone")
	elif site=="Z4" and edge_id==3:
		# The third towards Gorkogo has dark red panels on the ground floor.
		plane(pos(f,-.5*w+22.,base-.1,.03),44.,storey-.15,Color("8c2325"),"av_skin")
		part(f,Vector3(-.5*w+22.,base+storey-.28,.05),44.1,.09,.12,Color("681b1d"),"metal")
	elif site=="Z4a":
		part(f,Vector3(.0,base+storey-.181,.013),w+.091,.394,.071,Color("b26b4c"),"brickw")
		if side==0:
			for count in roundi(w/11.9):
				var station := w*((count+.5)/roundi(w/11.9)-.5)
				plane(pos(f,station,base+storey+.233,.017),.266,height-base-storey-.439,Color("b77257"),"brickw")
	if site=="Z2" and edge_id==2:
		pharmacy(f,w)
	elif site=="Z4a" and edge_id==2:
		planter_mosaic(f,w)
	elif site=="K23a" and side%2==1:
		paired_end(f,w,side)
	elif not stairs.is_empty():
		courtyard(f,w,[-3.75] if site=="K23d" else stairs)
	elif site=="Z13" and side==0:
		street_windows(f,w,BAY_PATTERN[site])
		service(f,w,maxi(2,roundi(w/6.81)))
		corner_shop(f,w)
	elif side==0 and primary:
		street_windows(f,w,BAY_PATTERN[site])
		service(f,w,maxi(2,roundi(w/6.81)))
	elif site=="Z2a" and w>23.:
		street_windows(f,w,"LLDWDWDWLDLLDWLDWDDWL")
	elif w>21.:
		array_windows(f,w,roundi(w/3.16))
	elif site=="Z2a" and edge_id in [0,4]:
		paired_end(f,w,side)
	elif site=="K23d":
		ends(f,w,3)
	elif site=="K22a" and w>13.:
		street_windows(f,w,"DWLLDW")
	elif site=="Z13" and side==1:
		# The end facing Gorkogo.
		paired_bays(f,w,.02*w,["e1e1dc","dcdcd7","55585a","595c5e","83898a","7d8485","dcdcd7","e1e1dc"],[0,0,1,1,1,1,0,0])
		for x: float in [-.1,.17]:room(f,x*w,0,1.41)
		part(f,Vector3(.39*w,.12,.05),1.06,2.18,.12,Color("3b3836"),"enamel")
		part(f,Vector3(.39*w,2.62,.09),2.3,.42,.09,Color("dcdedb"),"enamel")
	elif site=="K25" and edge_id==0:
		ends(f,w,2)
	elif w>5.6:
		ends(f,w,2 if site in ["K5","K7","Z4","Z13"] else 1)
	if w>7.23:pipes(f,w,.325)


func corner_shop(f: Transform3D,w: float) -> void:
	# Orange cladding of the shop at the Gorkogo end. The sign reads
	# "Мир ортопедии" as far as the panorama allows.
	var x := -.5*w+4.6
	for s: float in [-1.,1.]:part(f,Vector3(x+s*3.9,base-.2,.06),1.2,storey+.05,.09,Color("d9772f"),"av_skin")
	part(f,Vector3(x,base+storey-.75,.08),9.,.62,.12,Color("e8e7e2"),"enamel")
	letters("МИР ОРТОПЕДИИ",pos(f,x,base+storey-.44,.16),5.4,.34,Color("2d5b9c"),.02)
	part(f,Vector3(x,base-.62,.05),9.1,.45,.08,Color("d9772f"),"av_skin")


func street_windows(f: Transform3D,w: float,pattern: String) -> void:
	# A kitchen window is noticeably narrower than the bedroom window
	# beside it. Metal, timber and open balconies alternate by apartment.
	var spans: Array[float]=[]
	var total := 0.
	for c in pattern:
		var step := 2.67 if c=="D" else (3.17 if c=="W" else 3.74)
		spans.append(step)
		total+=step
	var scale := (w-1.42)/total
	var x := -.5*(w-1.42)
	for j in spans.size():
		var dx := spans[j]*scale
		var station := x+dx*.5
		x+=dx
		var key := pattern.substr(j,1)
		for k in floors:
			var bay := pos(f,station,base+k*storey,.047)
			if key=="L" and (k>0 or site in ["Z4a","Z2a"]):
				var mode := (k*2+j*9+int(house.id))%17
				if mode in [3,11] and site in ["K5","K7","Z4","Z13"]:
					t.blocks.terrace(bay,false)
					continue
				var tint := balcony
				if mode in [0,1,7,9,13]:tint=Color("c7c7c3")
				elif mode in [4,10]:tint=Color("8d9ea1")
				elif mode==8:tint=Color("847469")
				var frame := 0 if mode%3 else (1 if mode<9 else 2)
				loggia(bay,dx-.367,tint,.971,frame)
			else:
				var win := 1.392 if key=="D" else 2.012
				room(f,station,k,win)
				if k==0 and site in ["Z2","Z2a","K23a"] and j%5==1:
					bars(pos(f,station,base+.79,.167),win,1.525)
		if key=="D" and j%5==1:
			t.blocks.add(4,pos(f,station,base+storey*(1+(j%3)),.215))


func paired_end(f: Transform3D,w: float,side: int) -> void:
	# Twin glassed-in loggias on the end wall visible from Kutuzova 21.
	var middle := w*(.061 if side==3 else -.063)
	var dx := w*.267
	for k in floors:
		for s: float in [-1.,1.]:
			var x := middle+s*dx*.5
			if k==0 and site=="K23a":
				room(f,x,k,1.623)
			else:
				var shade := Color("ebe9dd") if (k==3 or s>0. and k==2) else balcony
				var style := 1 if k==floors-1 or (k==2 and s<0.) else 0
				loggia(pos(f,x,base+k*storey,.021),dx-.049,shade,1.037,style)
	for s: float in [-1.,1.]:
		part(f,Vector3(middle+s*(dx+.046),base,.16),.187,height-base-.243,.383,wall_color,"brickw")


func courtyard(f: Transform3D,w: float,stairs: Array) -> void:
	if site not in ["Z2","Z2a","Z4"]:
		stair_bays(f,w,stairs)
		service(f,w,maxi(1,roundi(w/6.37)))
		return
	gas(f,w,3.184)
	for i in stairs.size():
		var entry := float(stairs[i])
		stair(pos(f,entry,0.,.041))
		var roof := pos(f,entry,2.488,.683)
		roof.basis=roof.basis*Basis(R,.072)
		part(roof,Vector3.ZERO,2.632,.084,1.568,Color("853638"),"metal")
		part(roof,Vector3(0.,-.084,.702),2.638,.114,.119,Color("7e3030"),"enamel")
		for k in range(1,floors):room(f,entry,k,1.274,-.334)
		for s: float in [-1.,1.]:
			var j := i+int(s)
			var extent := absf(float(stairs[j])-entry)*.5 if j>=0 and j<stairs.size() else .5*w-s*entry
			var n := maxi(0,floori((extent-1.)/2.39))
			for col in n:
				var x := entry+s*(1.23+(col+.5)*(extent-1.46)/n)
				var win := 1.862 if col==n-1 else 1.374
				room(f,x,0,win)
				if (i+col)%3!=0:
					bars(pos(f,x,base+.797,.16),win,1.526)
				if col==0:
					var lid := pos(f,x,.652,.084)
					lid.basis=lid.basis*Basis(R,.586)
					part(lid,Vector3(.0,-.071,.423),1.552,.075,.947,plinth,"metal")
					for a: float in [-1.,1.]:
						part(f,Vector3(x+a*.762,-.067,.297),.073,.423,.617,GRIT,"stone")
				for k in range(1,floors):
					if col==n-1 and s>0. and extent>6.36:
						var shade := FOG if k%3 else balcony
						loggia(pos(f,x,base+k*storey,.066),2.94,shade,.971,1 if k==2 else 0)
					else:
						room(f,x,k,win)
			if extent>5.3 and (i+int(s))%2==0:
				t.blocks.add(4,pos(f,entry+s*2.83,base+storey-.26,.228))


func planter_mosaic(f: Transform3D,w: float) -> void:
	# Two stepped leaves and a terracotta flowerpot are part of the end
	# brickwork, distinguishable above the parking bays and the gas pipe.
	var palette := [Color("67916c"),Color("7e996d"),Color("5e7d5f"),Color("8c959b")]
	var pattern := [
		"    aa   bb    ",
		"  aaac c cbba  ",
		" aaa c c c aaa ",
		"aaa  c c c  aaa",
		" caa   c   aac ",
		"  caa  c  aac  ",
		"   caa c aac   ",
		"     cacac     ",
		"       c       ",
		"       c       ",
		"       c       ",
		" ddddddddddddd ",
		"   ddddddddd   ",
		"    ddddddd    ",
		"     ddddd     ",
	]
	var unit := w*.0425
	for j in pattern.size():
		var line: String = pattern[j]
		for i in line.length():
			var index := "abcd".find(line.substr(i,1))
			if index<0:continue
			plane(pos(f,(i-7)*unit,height-3.56-j*unit,.061),unit+.002,unit+.002,palette[index],"brickw")
	for s: float in [-1.,1.]:
		for j in 9:
			var x := s*(.5*w-1.11-(j%2)*.466)
			plane(pos(f,x,base+.43+j*1.585,.023),.471,1.076,palette[j%3],"brickw")
	gas(f,w,3.368)


func pharmacy(f: Transform3D,w: float) -> void:
	var orange := Color("bd6b2e")
	var red := Color("a13d34")
	var name_blue := Color("2f516a")
	for k in range(1,floors):
		for s: float in [-1.,1.]:
			var shade := Color("cccac4") if s>0. and k!=floors-1 else Color("8c9295")
			loggia(pos(f,s*1.759,base+k*storey,.064),3.461,shade,1.037,1 if s<0. else 0)
	part(f,Vector3(0.,-.751,.464),w,.963,1.11,COCOA,"brickw")
	part(f,Vector3(-w*.25,.147,.419),w*.5,3.39,.971,orange,"cassette")
	part(f,Vector3(w*.25,.147,.421),w*.5,3.39,.966,Color("d4b8aa"),"cassette")
	for s: float in [-1.,1.]:
		var shop := pos(f,s*3.23,3.123,.941)
		part(shop,Vector3.ZERO,6.42,.817,.527,Color("c4c6be"),"enamel")
		part(shop,Vector3(.0,.821,.056),6.53,.036,.646,SLATE,"metal")
		entry_light(f,s*1.14,3.043,1.17)
		if s<0.:
			inscription(pos(shop,.228,.413,.303),"АПТЕКА",4.611,.532,red)
			for axis in 2:
				part(shop,Vector3(-2.516,.189 if axis else .311,.315),.164 if axis else .466,
						.477 if axis else .167,.128,Color("267358"),"enamel")
		else:
			inscription(pos(shop,.924,.43,.306),"Нежность",4.018,.418,name_blue)
			letters("МАГАЗИН",pos(shop,-1.954,.511,.313),1.746,.164,name_blue,.026)
			part(shop,Vector3(-1.961,.186,.281),1.739,.151,.034,name_blue,"enamel")
	var platform := pos(f,-.17,.0,.967)
	flight(platform,6.48,1.007,4,.144,Color("817b6e"),false)
	for s: float in [-1.,1.]:
		var frame := pos(f,s*1.065,.581,.994)
		doors(frame,1.792,2.411,2,Color("6b787a") if s<0. else WHITE,.275,2.077)
		var a := f*Vector3(2.51*s,.57,1.17)
		var b := a+f.basis.z*.872
		rod(a,a+U*.88,.038,ALU,"steel",7)
		rod(b,b+U*.88,.038,ALU,"steel",7)
		for y in [.34,.87]:rod(a+U*y,b+U*y,.026,WHITE,"steel",7)
		t.rail(Town.v2(a),Town.v2(b))
	window(pos(f,4.087,1.046,.947),3.291,1.79,3,1.53,FOG,.14)
	part(f,Vector3(-5.43,.388,.974),.952,1.756,.261,ZINC,"enamel")
	part(f,Vector3(-5.423,.411,1.129),.886,1.682,.025,COPING,"enamel")
	for j in 5:part(f,Vector3(-5.421,1.76+j*.045,1.149),.47,.023,.022,ASH,"metal")
