extends "res://game/streets/sovetskaya_corners.gd"
## Trading pavilions from the lake to the western end of Leningradskaya.

func _ribbon_glass(f: Transform3D,width: float,h: float,pitch: float,colour: Color,
		style := .211,bar := .0) -> void:
	var n := maxi(1,roundi(width/pitch))
	for i in n:
		var x := width*((i+.5)/n-.5)
		pane(pos(f,x,0,.022),width/n,h,style)
		part(f,Vector3(x-width*.5/n,0,.063),.073,h,.092,colour,"enamel")
	part(f,Vector3(width*.5,0,.063),.073,h,.092,colour,"enamel")
	for y in [-.034,h-.041]:
		part(f,Vector3(0,y,.057),width+.062,.086,.117,colour,"enamel")
	if bar>.02:part(f,Vector3(0,bar,.064),width+.058,.065,.114,colour,"enamel")

func _department_store(b: Dictionary) -> void:
	# Two distinctly different sides. The bronze corner gallery faces
	# Kuybysheva. The bank of shop signs faces Leningradskaya.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var bronze := Color("75432a")
	var terracotta := Color("cfb394")
	var high := 14.834
	rect(f,w,d)
	part(f,Vector3(0,.134,0),w,high-.134,d,Color("d4b28f"),"brickw")
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(a,width,.353,Color("83614a"))
		part(a,Vector3(0,high-.221,.103),width+.381,.255,.324,PEWTER,"metal")
		if j in [1,2]:
			for i in 4:
				_ribbon_glass(pos(a,-1.11,1.49+i*3.431,.051),width-6.122,1.576,1.414,IVORY)
			downpipe(a,width*.5-.203,high)
			continue
		part(a,Vector3(0,.327,.038),width,high-.585,.126,terracotta,"cassette")
		_ribbon_glass(pos(a,0,11.866,.148),width-.612,1.836,1.468,IVORY,.221)
		_ribbon_glass(pos(a,2.658,4.659,.148),width-6.47,1.919,1.38,IVORY,.193,1.434)
		for strip: Array in [[.0,11.866,width-.612,1.836],[2.658,4.659,width-6.47,1.919]]:
			var center: float = strip[0]
			var y0: float = strip[1]
			var span: float = strip[2]
			var height: float = strip[3]
			var edge := pos(a,center,y0,.362)
			reveal(edge,span,height,.204,Color("c5b7a9"))
			part(edge,Vector3(0,height-.007,.021),span+.14,.108,.188,CREAM,"cassette")
			part(edge,Vector3(0,-.073,.038),span+.19,.096,.289,MILK,"enamel")
			for s: float in [-1.,1.]:
				part(edge,Vector3(s*(span*.5+.027),0,-.069),.079,height+.086,.258,CREAM,"cassette")
		for y in [4.271,6.639,9.748,11.681,13.821]:
			part(a,Vector3(0,y,.146),width+.091,.142,.197,CREAM,"cassette")
		if j==0:
			shop_strip(pos(a,0,8.39,.246),width-.427,1.437,"",Color("eeebe0"),Color("435f7a"))
			letters("МЕГА-СТОК",pos(a,1.3,8.39+.72,.35),9.6,1.24,Color("3f6f9b"),.09)
			for x in [-5.64,4.26]:
				add_cooler(a,x,7.338)
				add_cooler(a,x,8.021)
			part(a,Vector3(-width*.5+3.546,4.712,.171),5.73,2.374,.189,Color("eae7dc"),"enamel")
			var front := pos(a,0,0,2.67)
			rect(pos(a,0,0,1.346),width,2.672)
			part(front,Vector3(0,-.897,-1.29),width+.081,1.198,2.741,Color("b56e47"),"stone")
			_ribbon_glass(pos(front,0,.341,.012),width,3.349,1.488,bronze,.724,2.54)
			for s: float in [-1.,1.]:
				var side := pos(a,width*.5*s,.342,1.36,s*PI*.5)
				_ribbon_glass(side,2.67,3.347,1.36,bronze,.724,2.54)
			for i in range(-5,6):
				var u := width*i/11.
				if absf(u+6.25)<1.334 or absf(u-7.7)<1.334:continue
				part(front,Vector3(u,.3,.155),.069,3.431,.236,Color("995827"),"enamel")
			part(front,Vector3(0,2.868,.149),width+.11,.099,.156,Color("a86533"),"enamel")
			part(front,Vector3(0,.242,.051),width+.157,.159,.229,Color("cc8559"),"stone")
			awning(a,width+.42,3.124,3.721,COFFEE,false,true,.223)
			for x in [-6.25,7.7]:
				flight(pos(front,x,0,.014),3.64,.971,2,.157,Color("ba7756"),false)
				doors(pos(front,x,.311,.172),2.182,2.926,2,bronze,.257,2.248)
			letters("ОПТИКА",pos(a,7.22,4.463,3.201),8.913,1.116,BLUE,.139)
			var lens := a*Vector3(1.405,4.43,3.19)
			for s: float in [-1.,1.]:
				ring(lens+a.basis.x*(s*.412),a.basis.z,.371,.086,BLUE,"enamel",18,6)
			barrier(f,-w*.5,-8.56,d*.5+4.32,"barrier")
			barrier(f,-4.21,5.51,d*.5+4.34,"barrier")
		else:
			var yellow := Color("ddb045")
			shop_strip(pos(a,0,7.558,.167),width-.22,1.832,"ТОРГОВЫЙ ДОМ   ЦЕНТР",yellow,Color("a22e26"))
			shop_strip(pos(a,3.028,9.547,.231),width-6.942,1.797,"БЫТОВАЯ ЭЛЕКТРОНИКА",Color("ab332d"),IVORY)
			shop_strip(pos(a,-8.317,13.694,.225),12.337,.976,"ФРОНТСТАЙЛ",SMOKE,IVORY)
			shop_strip(pos(a,5.569,13.694,.228),14.612,.976,"askona   МАТРАСЫ И КРОВАТИ",JADE,IVORY)
			_ribbon_glass(pos(a,0,.412,.153),width-.716,2.602,1.337,IVORY,.223,1.902)
			awning(a,width+.032,1.876,3.207,COFFEE,true,false,.319)
			flight(pos(a,2.724,0,.193),12.667,1.122,3,.157,TAUPE)
			doors(pos(a,2.724,.471,.307),4.97,2.674,4,IVORY,.286,2.157)
			porch_marker(a,"ЛЕНИНГРАДСКАЯ","16",-width*.5+1.23,3.987,.294)
	for i in 5:
		add_part("ventilator",pos(f,i*5.023-10.,high,-7.946))
	for x in [-10.17,-2.613,6.938]:
		part(f,Vector3(x,high,.282),2.038,1.427,1.768,Color("a89b88"),"enamel")
		part(f,Vector3(x,high+1.399,.282),2.246,.112,1.983,PEWTER,"metal")

func _everest(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var wall := Color("deded6")
	var red := Color("bb3d33")
	var blue := Color("345799")
	var h := 9.813
	t.block(poly)
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var w: float = e[1]
		var along := a.basis.z.dot(f.basis.z)
		var mid := f.affine_inverse()*a.origin
		watertable(a,w,.439,Color("74473e"))
		plane(a,-w*.5,w*.5,.436,h,wall,"cassette")
		part(a,Vector3(0,h-.172,.127),w+.357,.211,.299,Color("375d94"),"metal")
		part(a,Vector3(0,.421,.054),w+.081,1.177,.136,red,"cassette")
		if along>.94 and w>40.:
			part(a,Vector3(0,1.588,.054),w+.09,5.951,.136,blue,"cassette")
			var front := pos(a,-.52,0,.161)
			for s: float in [-1.,1.]:
				part(front,Vector3(s*5.711,.617,.049),1.346,8.868,.324,red,"cassette")
				part(front,Vector3(s*15.61,1.567,.116),3.027,3.723,.344,red,"cassette")
				part(front,Vector3(s*15.61,2.062,.334),2.519,2.179,.124,IVORY,"enamel")
				part(front,Vector3(s*15.61,4.021,.441),2.642,.188,.521,COPING,"metal")
			part(front,Vector3(0,9.418,.049),12.802,.491,.322,red,"cassette")
			for i in 4:
				cobalt_pane(pos(front,0,.774+i*2.114,.042),10.142,2.094,7,Color("3b465b"))
			letters("ЭВЕРЕСТ",pos(front,0,8.924,.18),6.373,.634,IVORY,.074)
			flight(pos(front,0,0,.147),14.43,1.429,5,.157,Color("824536"),true)
			doors(pos(front,0,.783,.197),4.576,2.679,4,INDIGO,.293,2.064)
			awning(front,6.27,1.746,3.346,INDIGO,false,true,.245)
			for s: float in [-1.,1.]:
				rod(front*Vector3(3.018*s,.771,1.607),front*Vector3(3.018*s,3.513,1.607),.061,BLUE,"enamel",8)
			for q in [[-20.137,"КУХНИ",LEAF],[-14.769,"МЕБЕЛЬ",VERMILION],[19.63,"ШКАФЫ",COCOA]]:
				shop_strip(pos(front,q[0],4.741,.107),5.387,.829,q[1],q[2],IVORY)
			porch_marker(front,"ЛЕНИНГРАДСКАЯ","25",7.44,2.631)
		elif along>.93 and w>28.:
			var door := -.825 if mid.x<0. else -1.32
			var a0 := pos(a,door,0,.163)
			flight(a0,3.866,1.696,5,.154,TAUPE,true)
			doors(pos(a0,0,.77,.024),2.307,2.628,2,INDIGO,.345,2.163)
			awning(a0,3.627,1.652,3.424,red)
			for s: float in [-1.,1.]:
				var p := pos(a0,s*5.783,1.841,.065)
				for k in 5:
					part(p,Vector3(0,1.046*k,0),4.892,.914,.125,[COCOA,IVORY,blue,IVORY,SAND][k],"enamel")
				letters("МЕБЕЛЬ" if s<0. else "КУХНИ",pos(p,0,2.546,.077),3.681,.457,IVORY)
			for s: float in [-1.,1.]:downpipe(a,s*(w*.5-.271),h)
		elif w>20.:
			for i in maxi(1,roundi(w/18.3)):
				var u := -w*.5+6.6+i*15.32
				part(a,Vector3(u,.029,.141),4.218,3.734,.139,Color("8b8b83"),"sov_folded")
				part(a,Vector3(u,3.717,.149),4.462,.148,.247,PEWTER,"enamel")
	flat_cap(poly,b.y+h,PEWTER)
	for x in [-36.45,3.361,38.44]:
		part(f,Vector3(x,h,-.35),5.146,1.167,4.727,CEMENT,"enamel")
		part(f,Vector3(x,h+1.142,-.35),5.484,.141,5.095,PEWTER,"metal")

func _atmosphere(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	part(f,Vector3(0,-.86,0),w,8.28,d,Color("d7d4cb"),"cassette")
	for j in 4:
		var face := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(face,width,.612,Color("675756"))
		if j<2:pediment(pos(face,0,7.365,.143),w+.527,3.029,2.199,CREAM,Color("585458"))
		_ribbon_glass(pos(face,0,4.212,.097),width-1.383,1.781,1.604,IVORY,.217)
		for i in 3:
			part(face,Vector3((i-1)*width*.317,4.17,.179),.43,1.893,.193,MILK)
		if j!=0:
			downpipe(face,-width*.5+.293,7.4)
			continue
		shop_strip(pos(face,0,8.244,.639),9.312,1.131,"АТМОСФЕРА",Color("283d5e"),IVORY)
		shop_strip(pos(face,-7.527,6.025,.233),6.17,.872,"FIX   price",Color("67a932"),Color("234078"))
		shop_strip(pos(face,3.742,6.017,.233),4.589,.996,"НАХОДКА",Color("366653"),IVORY)
		for x in [2.717,8.106]:
			var door := pos(face,x,0,.141)
			flight(door,3.357,2.16,4,.157,TAUPE)
			doors(pos(door,0,.629,.094),2.732,2.417,2,GRAPHITE,.246)
			barrel(pos(door,0,3.021,.071),3.664,2.327,.857,Color("354760"))
			shop_strip(pos(door,0,2.748,2.426),3.481,.55,"НАХОДКА" if x<4. else "АТМОСФЕРА",LEAF if x<4. else INDIGO,IVORY)
			for s: float in [-1.,1.]:
				rod(door*Vector3(1.509*s,.65,2.116),door*Vector3(1.509*s,3.319,2.116),.059,GRAPHITE,"enamel",7)
		for x in [-9.117,-2.718,6.369]:
			add_cooler(face,x,3.328)
		for x in [-9.311,-4.857,-3.284]:
			part(face,Vector3(x,1.288,.097),1.376,1.314,.098,IVORY,"sov_folded")
		porch_marker(face,"ЛЕНИНГРАДСКАЯ","41",10.33,3.71,.211)
		barrier(face,-w*.5-1.13,-1.581,5.114,"iron")
		barrier(face,10.26,14.151,5.164,"iron")
	roof(pos(f,0,0,0,PI*.5),d,w,7.417,3.021,Color("584c49"),false,CREAM)

func _trading_rows(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var brick := Color("96513e")
	var gallery: bool = b.ks=="l41b"
	var poly := outline(b)
	t.block(poly)
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var width: float = e[1]
		var dot_ := a.basis.z.dot(f.basis.z)
		var length_ := width*.5
		watertable(a,width,.404,Color("7e4937"))
		plane(a,-length_,length_,.397,4.913,brick,"brickw")
		part(a,Vector3(0,4.757,.119),width+.343,.271,.33,Color("7e4634"),"brickw")
		if gallery or absf(dot_)>.91:
			var n := maxi(1,roundi(width/5.116))
			for j in n:
				var u := width*((j+.5)/n-.5)
				if j%3==0:doors(pos(a,u,.103,.08),minf(width/n-.28,2.233),2.684,2,COFFEE,.357)
				else:window(pos(a,u,.693,.08),width/n-.366,2.162,3,1.716,COCOA,.377)
				part(a,Vector3(u,3.962,.481),width/n+.022,.186,1.169,Color("65443a"),"metal")
			awning(a,width+.157,1.469,3.192,COCOA,false,false,.177)
		else:
			doors(pos(a,0,.157,.088),1.691,2.639,2,COCOA,.321)
			flight(a,2.188,.811,1,.157,TAUPE,false)
	t.poly_hip(poly,b.y+4.888,Color(b.roof) if gallery else Color("5d4a42"),b.rect)
	if not gallery:_corner_pavilion(f)

# Blind niche with a pointed head, slightly darker than the brick around it.
func _lancet(f: Transform3D,w: float,h: float,tone: Color,mat: String,z: float) -> void:
	plane(f,-w*.5,w*.5,0.,h,tone,mat,z)
	var tip := f*Vector3(0,h+w*.62,z)
	t.quad(mat,f*Vector3(-w*.5,h,z),f*Vector3(w*.5,h,z),tip,tip,tone,Rect2(0,0,w,w*.62))

func _corner_pavilion(row: Transform3D) -> void:
	var p := pos(row,14.07,0,11.6)
	p.origin.y = t.gy(p.origin.x,p.origin.z).y-.1
	var brick := Color("86493a")
	var dark := Color("6e3a2e")
	var white := Color("e6e3da")
	var w := 20.
	var d := 7.2
	rect(p,w,d)
	part(p,Vector3(0,-1.3,0),w,4.3,d,brick,"brickw")
	part(p,Vector3(0,-1.3,0),w+.16,1.5,d+.16,Color("8d6a58"),"stone")
	part(p,Vector3(0,2.99,0),8.9,.75,d-.05,brick,"brickw")
	part(p,Vector3(0,3.74,-.1),8.9,.1,d-.3,Color("6b5249"),"metal")
	for i in 6:
		var a := pos(p,(i-2.5)*3.05,.42,d*.5)
		_lancet(a,1.55,1.55,dark,"brickw",.012)
		if i%2==1:_lancet(pos(a,0,.12,0),.98,1.3,Color("d3cec2"),"plaster",.024)
		_lancet(pos(p,(2.5-i)*3.05,.42,-d*.5,PI),1.55,1.55,dark,"brickw",.012)
	# Sloping brown cover between the white ends, on pale struts.
	var shade := p*Transform3D(Basis(R,.5),Vector3(0,3.62,d*.5+.36))
	part(shade,Vector3.ZERO,8.9,.07,1.25,Color("63463c"),"metal")
	for i in 5:
		var x := (i-2.)*1.95
		rod(p*Vector3(x,2.9,d*.5),p*Vector3(x,3.3,d*.5+.86),.07,Color("d9cdb4"),"enamel",6)
	for s: float in [-1.,1.]:
		var cap_ := pos(p,s*(w*.5-2.8),2.98,0)
		part(cap_,U*0.,5.8,1.52,d+.24,white,"plaster")
		part(cap_,U*1.5,5.98,.08,d+.42,Color("a99f8d"),"enamel")
		roof(cap_,5.9,d+.34,1.56,1.95,Color("dcdddb"),true,white,.12)
		letters("А",pos(cap_,s*1.1,.76,d*.5+.15),.72,.86,Color("3f86ad"))
		var end := pos(p,s*w*.5,0,0,s*PI*.5)
		for x: float in [-1.75,1.75]:
			plane(end,x-.72,x+.72,.35,2.5,dark,"brickw",.012)
		part(end,Vector3(0,.12,.03),1.05,2.15,.08,Color("3b302b"),"enamel")
	part(p,Vector3(8.2,4.4,-2.4),.75,2.1,.75,white,"plaster")
	porch_marker(pos(p,0,0,d*.5),"ЛЕНИНГРАДСКАЯ","41А",8.6,2.3)

func _magnit_wing(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var pink: bool = b.ks=="l35b"
	var band := Color("ac385c") if pink else Color("b52e28")
	var h := 4.512 if pink else 4.164
	var floor_y := 1.073 if pink else .473
	var x := 6. if pink else -6.43
	rect(f,w,d)
	part(f,Vector3(0,-.424,0),w,h+.424,d,Color("ece7d8"),"cassette")
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(a,width,floor_y,PEWTER)
		part(a,Vector3(0,h-.817,.091),width+.221,.811,.216,band,"enamel")
		part(a,Vector3(0,h-.052,.094),width+.293,.086,.284,SILVER,"metal")
		if j==0:
			var front := pos(a,x,0,.051)
			flight(front,4.911,1.378,7 if pink else 3,.153,CONCRETE)
			doors(pos(front,0,floor_y,.129),2.562,2.427,2,IVORY,.318)
			if not pink:barrel(pos(front,0,2.83,.148),4.447,1.472,.653,band)
			if pink:
				_ribbon_glass(pos(a,-2.682,1.752,.071),12.17,1.567,1.184,IVORY,.337,.842)
				for i in 5:part(a,Vector3(-2.682,1.311+i*.39,.178),12.331,.066,.079,IVORY,"enamel")
				letters("МАГНИТ   КОСМЕТИК",pos(a,-1.441,h-.426,.215),10.612,.471,IVORY,.033)
			else:
				part(a,Vector3(-2.331,h-.749,.201),13.452,.696,.115,IVORY,"enamel")
				letters("МАГНИТ",pos(a,-2.331,h-.413,.299),7.862,.584,band,.048)
			for s: float in [-1.,1.]:entry_light(a,x+s*1.892,h-1.091,.414)
		if j>1:downpipe(a,-width*.5+.411,h)
	if not pink:
		barrier(f,-w*.5,-8.221,d*.5+12.71,"xbar_black")
		barrier(f,-4.31,w*.5,d*.5+12.71,"xbar_black")
	add_part("ventilator",pos(f,2.65,h,-.681))

func _stop_shop(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var side := w-5.73
	var tint := Color("c1c3ba")
	var face := frame_at(f,w,d,0)
	t.block(outline(b))
	part(f,Vector3(2.865,-.557,0),side,3.827,d,tint,"sov_folded")
	part(f,Vector3(2.865,-.619,0),side+.071,.976,d+.074,PEWTER,"stone")
	for j in 3:
		window(pos(face,1.14+j*2.15,.84,.042),1.93,2.012,2,1.56,COFFEE)
	doors(pos(face,-2.337,.122,.052),1.438,2.47,1,IVORY,.341)
	flight(pos(face,-2.337,0,0),2.24,1.132,1,.143,TAUPE,false)
	var shelter := pos(f,-w*.5+2.86,0,0)
	part(shelter,Vector3(0,-.663,-d*.5),5.732,3.957,.188,tint,"sov_folded")
	t.rail(Town.v2(shelter*Vector3(-2.86,0,-d*.5)),Town.v2(shelter*Vector3(2.86,0,-d*.5)))
	for s: float in [-1.,1.]:
		var post := pos(shelter,-2.72,0,s*(d*.5-.217))
		part(post,Vector3(0,-.536,0),.193,3.837,.196,Color("9e483b"),"enamel")
		obstacle(post.origin,.112)
	part(shelter,Vector3(0,3.199,0),5.747,.11,d,IVORY,"enamel")
	var floor_ := pos(shelter,0,0,.427)
	part(floor_,Vector3(0,-.572,.0),5.734,.626,d+.785,Color("9d9688"),"stone")
	t.add_deck(floor_,5.721,d+.777,floor_.origin.y+.054)
	var schedule := pos(shelter,1.384,0,-d*.5+.132)
	part(schedule,Vector3(0,1.134,0),1.346,.938,.083,SMOKE,"enamel")
	part(schedule,Vector3(0,1.162,.053),1.28,.866,.029,CREAM,"enamel")
	part(schedule,Vector3(0,1.814,.083),1.27,.196,.035,BLUE,"enamel")
	for j in 6:
		var ink := COFFEE if j%2==0 else PEWTER
		for col in 3:
			part(schedule,Vector3(-.413+col*.402,1.226+.093*j,.092),.293,.026,.021,ink,"enamel")
	var stop := pos(face,-3.629,0,.176)
	part(stop,Vector3(0,1.674,0),.539,.877,.122,BLUE,"enamel")
	part(stop,Vector3(0,1.907,.074),.442,.567,.071,IVORY,"enamel")
	part(stop,Vector3(0,1.995,.123),.376,.224,.042,SMOKE,"enamel")
	for j in 3:part(stop,Vector3(-.117+j*.113,2.097,.154),.083,.095,.023,IVORY,"enamel")
	for x in [-.111,.111]:rod(stop*Vector3(x,1.983,.152),stop*Vector3(x,1.983,.183),.042,SMOKE,"enamel",8)
	var bench := pos(shelter,.26,.061,-1.964)
	for j in 4:
		part(bench,Vector3(0,.427,(j-1.5)*.117),3.755,.067,.105,Color("885042"),"planks")
	for x in [-1.52,1.52]:part(bench,Vector3(x,-.323,0),.141,.759,.452,GRAPHITE,"steel")
	t.rail(Town.v2(bench.origin-bench.basis.x*1.819),Town.v2(bench.origin+bench.basis.x*1.819))
	roof(f,w,d,3.249,1.259,Color(b.roof),true,tint,.467)

func _booth(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var h := 3.529
	var key: String = b.ks
	var mint := key=="l48"
	var tint := Color("a6c4ac") if mint else Color("deddd3")
	if key=="l10b":
		h=3.25
		tint=Color("a39b8d")
	rect(f,w,d)
	part(f,Vector3(0,-.681,0),w,h+.681,d,tint,"cassette" if mint else ("brickw" if key=="l10b" else "sov_folded"))
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(a,width,.38,Color("827166"))
		if j==0:
			var u := -6.7 if mint else .13
			entry(pos(a,u,0,.114),2.66,Color("386452") if mint else COCOA,1,1.083)
			if mint:
				for x in [-11.,-.6,4.2,9.17]:
					window(pos(a,x,.683,.084),1.763,1.896,2,1.44,IVORY)
				shop_strip(pos(a,-6.69,2.936,.199),7.784,.626,"АПТЕКА",Color("30644b"),IVORY)
			else:
				for s: float in [-1.,1.]:
					window(pos(a,2.194*s,1.012,.094),1.457,1.459,2,.99,IVORY)
		if j<2:
			part(a,Vector3(0,h-.397,.079),width+.181,.443,.277,COFFEE if not mint else LEAF,"enamel")
	if key=="l14a":
		part(f,Vector3(0,h-.06,.0),w+.14,.747,d+.11,Color("932f2d"),"enamel")
	elif key=="l14b":
		shop_strip(pos(f,0,h-.476,d*.5+.211),w,.726,"ЦВЕТЫ",VERMILION,IVORY)
	else:
		roof(f,w,d,h,1.593 if mint else (1.75 if key=="l10b" else 1.122),Color(b.roof))

func trading(b: Dictionary) -> bool:
	match b.ks:
		"l16":_department_store(b)
		"l25":_everest(b)
		"l41":_atmosphere(b)
		"l41a","l41b":_trading_rows(b)
		"l35b","l35m":_magnit_wing(b)
		"l52":_stop_shop(b)
		"l10b","l14a","l14b","l26a","l48":_booth(b)
		_:return false
	return true
