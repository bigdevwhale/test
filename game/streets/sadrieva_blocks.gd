extends "res://game/streets/sadrieva_lowrise.gd"
## Repeated sections have measured ranges, orientation, service panels,
## paired end balconies and different ground uses on each street.

const BLOCKS := {
	"SD9a":["d0bfa1","d1c7af","936e58","45919e",2.92,.93,"brickw",false],
	"SD24":["c9b797","bbb7aa","85827e","3f5b88",2.89,1.008,"brickw",false],
	"SD25":["d4c7b1","dbcbb5","a49481","d6d5bd",2.99,1.17,"brickw",true],
	"SD52":["c4b197","ccbaa7","81544a","3a548f",2.883,.903,"brickw",false],
	"SD54":["cfc3aa","d0c3ad","986252","314d99",2.882,.92,"brickw",false],
	"SD56":["d1b798","c1ae98","9b806e","3b559b",2.879,.898,"brickw",false],
	"SD56a":["cdbca5","c6b7a2","83645a","395699",2.874,.856,"brickw",false],
	"SD58":["c1ae94","beae98","684841","36519c",2.876,.942,"brickw",false],
	"SD60":["c4b7a8","b99a7c","836559","e3e1d9",2.881,1.041,"brickw",false],
	"GR13":["ded2ba","c3b294","7a6356","3e55ac",2.896,.923,"brickw",false],
	"GR15":["e2dac8","c8b49b","806359","364fa4",2.888,.891,"brickw",false],
	"LM17":["c9b797","c4b39b","806452","3b5c82",2.93,1.053,"brickw",false],
	"LM42":["b9ad9a","b8a893","8d8175","2f52a4",2.9,.86,"brickw",false],
	"LM44":["c0b49e","c6b6a4","8d776a","3a599b",2.932,.876,"brickw",false],
	"LM46":["bdaf97","e6e5db","bab9b4","3d5699",2.901,.819,"brickw",false],
	"LM48":["b0a28f","ece6de","335640","3a5693",2.891,.786,"brickw",false],
	"BE47":["c0bdb0","cec9bd","796c64","819295",2.881,1.088,"stone",false],
	"KP14":["e1cc9a","dac69b","9a926f","314a96",2.912,.992,"plaster",true],
}

# Width sequence on the outward wall. E is the broad shop corner on 60.
const WINDOWS := {
	"SD9a":"DLDWWDLDWDDLWDWDDWLDWWDLDWDLDWLD",
	"SD24":"DLWDWLDWDLDDWLWDWLDLDD",
	"SD25":"WLDWDDWLDW",
	"SD52":"DWDLDWDDWLDWDDWLDWDWLDWDDWLWDLWD",
	"SD54":"WWDLDWDLDDWLDWDDLDWLDWWDLDWLD",
	"SD56":"WLDWDLDDWLDWLDDWLDWLDWDWDLDDWL",
	"SD56a":"DWDLWDDWLDWDDWLDWLDWDLWDWDDLWD",
	"SD58":"WDLWDDWLDWDLW",
	"SD60":"WLDDWLDWDWLDDLDWDWLDDLWDWLDWDE",
	"GR13":"WDLDWDDWLDW",
	"GR15":"DWLDWDDWLDW",
	"LM17":"WDWDLWDDWLDWDDWLDWLDWDWLDWWLDD",
	"LM42":"DLWDWLDDWLDDWLDWDLDWD",
	"LM44":"DWLDWWLDDDWLDDWDWLWDD",
	"LM46":"DLWDDWLDWDLDDWLDWWDLD",
	"LM48":"DLWLDLDDWLDWLDLDWDDWL",
	"BE47":"DDWLDWDDWLDW",
	"KP14":"WLDWDWLDWDWDLWDWDDLDWD",
}


func design() -> void:
	if BLOCKS.has(site):set_design(BLOCKS[site])
	else:super.design()


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if not BLOCKS.has(site):
		super.elevation(f,w,side,stairs,primary)
		return
	start_wall(f,w)
	if w<1.46:return
	block_finish(f,w)
	if not stairs.is_empty():
		stair_rows(f,w,stairs)
	elif w<17.3:
		narrow_end(f,w,edge_id)
	elif site=="GR15" and stairs.is_empty():
		_street_15(f)
	else:
		street_block(f,w,WINDOWS[site])
	if w>7.23:pipes(f,w,.287)
	if site=="SD60":
		if edge_id==3:salam(pos(f,w*.5-5.032,.0,.042))
		elif edge_id==0:salam_return(f,w)
	if site=="LM48" and side==0:
		green_front(f,w)
	if side==0 and primary and w>6.04 and site not in ["LM44","LM48","SD60"]:
		street_plate(pos(f,-w*.5+.811,2.14,.136),true)


func block_finish(f: Transform3D,w: float) -> void:
	if site in ["SD56","SD56a","BE47"]:
		var joint := Color("958476")
		for k in range(1,floors):
			part(f,Vector3(.0,base+storey*k-.091,.019),w+.073,.053,.045,joint,"stone")
		part(f,Vector3(.0,height-.429,.023),w+.197,.282,.112,band,"stone")
		var n := maxi(2,roundi(w/4.517))
		for j in range(1,n):part(f,Vector3((float(j)/n-.5)*w,base,.011),.036,height-base-.314,.038,joint,"stone")
	else:
		part(f,Vector3(.0,height-.324,.051),w+.178,.205,.138,band,"brickw")
		part(f,Vector3(.0,height-.097,.172),w+.36,.117,.274,roof_color,"metal")
	if site in ["GR13","GR15"]:
		var n := maxi(3,roundi(w/2.63))
		for j in n:
			var x := ((j+.5)/n-.5)*w
			part(f,Vector3(x,height-.868,.012),.177,.209,.072,IRON,"metal")
			if j%2==0:part(f,Vector3(x,height-.861,.045),.146,.212,.04,ASH,"metal")
	if site=="SD24":
		plane(pos(f,.0,base,.017),w,storey-.02,band,"brickw")
		plane(pos(f,.0,base-.19,.036),w,.421,Color("93918a"),"stone")
	if site=="LM46" or (site=="LM48" and edge_id in [1,2]):
		plane(pos(f,.0,base-.044,.028),w,storey+.052,band)
		part(f,Vector3(.0,base+storey,.077),w+.164,.187,.219,Color("2d6c58") if site=="LM48" else band,"enamel")
	if site in ["SD54","SD56","SD56a"] and w>14.:
		gas(f,w,base+storey-.173,Color("c49c50"))


func stair_rows(f: Transform3D,w: float,stairs: Array) -> void:
	for i in stairs.size():
		var x := float(stairs[i])
		var q := pos(f,x,.0,.054)
		_doors_built+=1
		bay_entrance(q,_doors_built)
		for k in range(1,floors):
			var narrow := site in ["SD24","SD54","SD56","SD56a","SD52"]
			t.blocks.room(pos(q,.0,base+k*storey-.33,.042),1.29,.812 if narrow else 1.315)
		var prev := -.5*w if i==0 else .5*(x+float(stairs[i-1]))
		var end := .5*w if i+1==stairs.size() else .5*(x+float(stairs[i+1]))
		for s: float in [-1.,1.]:
			var span := x-prev if s<0. else end-x
			var n := maxi(0,floori((span-.895)/2.64))
			if n==0:continue
			var step := (span-1.412)/n
			for c in n:
				var station := x+s*(1.249+(c+.5)*step)
				var full := c==n-1 and s>0. and span>6.55 and site in ["SD24","SD52","SD54","SD56","SD56a","GR13","GR15","SD58","LM42","LM44","LM46"]
				var twin := c==n-1 and s<0. and span>7.08 and site=="SD54"
				for k in floors:
					if (full or twin) and k>0:
						var width := minf(3.21,step-.156)
						group_bay(pos(f,station,base+k*storey,.062),width,i*3+c+(1 if twin else 0),k,.984)
						continue
					var width := 1.896 if c==n-1 else 1.344
					room(f,station,k,width)
					if k==0 and site in ["SD54","SD60","SD24"] and c==1:
						bars(pos(f,station,base+.779,.143),width,1.551)
				if c<n-1 and site.begins_with("LM4"):
					var after := .948 if c==n-2 else .672
					clay_panels(f,station+s*(.672+.5*(step-.672-after)),step-.672-after,0)
				if c%2==0:service(pos(f,station,.0,.018),6.1,1)
				if c==0 and s>0. and i%3==1:
					t.blocks.add(4,pos(f,station,base+storey-.172,.231))


func clay_panels(f: Transform3D,x: float,w: float,first: int) -> void:
	# Red brick between neighbouring windows of nos. 42-48.
	if w<.35:return
	for k in range(first,floors):
		plane(pos(f,x,base+k*storey+.785,.013),w-.1,1.44,Color("8d5b48"),"brickw")


func bay_entrance(f: Transform3D,n: int) -> void:
	var paint := Color("3c8288") if site in ["SD24","SD54","SD56","SD56a","SD60"] else Color("664644")
	if site=="LM42":paint=Color("2f54a8")
	var hue := Color("484e4d") if n%2==1 else Color("66493e")
	flight(f,2.456,.961,2,.149,Color("979182"),false)
	part(f,Vector3(.0,.235,.044),1.722,2.381,.172,Color("bfb6a6"),"stone")
	part(f,Vector3(.0,.284,.161),1.493,2.232,.119,SLATE,"metal")
	part(f,Vector3(.0,.313,.232),1.371,2.137,.073,hue,"metal")
	part(f,Vector3(-.311,.331,.274),.036,2.111,.036,hue.darkened(.21),"metal")
	part(f,Vector3(.477,1.241,.295),.044,.342,.084,ALU,"steel")
	part(f,Vector3(.923,1.13,.098),.164,.357,.132,SLATE,"metal")
	part(f,Vector3(-1.01,1.662,.123),.418,.302,.062,Color("355575"),"enamel")
	letters(str(n),pos(f,-1.01,1.811,.171),.113,.161,WHITE,.012)
	var wide := 3.285 if site in ["SD54","SD24"] else 2.814
	var p := pos(f,.0,2.995,.916)
	p.basis=p.basis*Basis(R,.208)
	part(p,Vector3(0.,-.12,.0),wide,.127,2.026,Color(paint,.81),"av_skin")
	part(p,Vector3(0.,-.215,.977),wide+.097,.169,.083,paint.darkened(.13),"metal")
	for s: float in [-1.,1.]:
		var x := s*(.5*wide-.212)
		part(f,Vector3(x,-.266,1.384),.081,3.126,.091,paint.darkened(.24),"steel")
		rod(f*Vector3(x,1.813,1.36),f*Vector3(x,2.871,.316),.036,paint,"steel",7)
	if site=="SD54" and n in [2,3]:
		part(f,Vector3(.0,.331,.294),1.326,2.111,.053,Color("d4d2c7"),"enamel")
		# Repeated black door inlays below the turquoise sheds.
		for i in 8:
			var a := pos(f,.036,1.731,.338)
			a.basis=a.basis*Basis(B,i*PI*.25)
			part(a,Vector3(0.,0.,.0),.057,.211,.028,SLATE,"metal")
		part(f,Vector3(0.,.58,.351),.919,.233,.038,Color("6b6471"),"metal")
	part(f,Vector3(.0,2.681,.69),.546,.078,.197,CHALK,"lamp")
	t.small_lamp(f*Vector3(0.,2.587,.686),.152)


func group_bay(f: Transform3D,w: float,i: int,k: int,d: float) -> void:
	var mode := posmod(i*113+k*7+int(house.id),23)
	var color := balcony
	var frame := 0
	if mode in [0,4,7,13,16,19,21]:
		color=Color("dfded5")
	elif mode in [2,8,11,14,22]:
		color=Color("8b8b82")
		frame=2
	elif mode in [5,17]:
		color=Color("47685d")
		frame=1
	if site in ["SD56","SD56a"] and mode%2==0:
		color=balcony
		frame=0
	if site=="SD60":
		color=Color("d2cfc7") if mode!=7 else Color("407794")
		frame=0
	if site=="GR15" and k==1 and i>6:color=Color("983b31")
	if site=="GR15" and k==4 and i<6:color=Color("3c54ac")
	loggia(f,w,color,d,frame)


## Griboedova 15 towards the street, panorama of 26 May 2025. Measured from the
## western corner to 4.4 m, the eastern loggias are mirrored.
func _street_15(f: Transform3D) -> void:
	var white := Color("dfded5")
	var blue := Color("3148a8")
	var grey := Color("9aa3a0")
	for row: Array in [[-12.3,4.9,[grey,white,white,blue]],[-5.6,3.4,[white,grey,white,blue]],
			[4.4,3.2,[blue,grey,blue,grey]],[12.2,4.9,[white,grey,white,blue]]]:
		for k in floors:
			if k==0:
				if row[0]==4.4:loggia(pos(f,row[0],base,.046),row[1],Color("a52f2b"),1.016,0)
				else:room(f,row[0],k,1.9)
				continue
			loggia(pos(f,row[0],base+k*storey,.046),row[1],row[2][k-1],1.016,2 if row[2][k-1]==grey else 0)
	for x: float in [-8.6,-2.4,.7,7.9]:
		for k in floors:room(f,x,k,1.33)


func street_block(f: Transform3D,w: float,pattern: String) -> void:
	var total := 0.
	var widths: Array[float]=[]
	for token in pattern:
		var step := 2.457 if token=="D" else (3.098 if token=="W" else 3.909)
		widths.append(step)
		total+=step
	var start := -.5*(w-1.24)
	for i in widths.size():
		var dx := widths[i]*(w-1.24)/total
		var x := start+.5*dx
		start+=dx
		var token := pattern.substr(i,1)
		var width := 1.334 if token=="D" else 1.911
		for k in floors:
			if k==0 and site=="SD60" and x>w*.5-10.13:continue
			if k==0 and site=="LM48":continue
			if token in ["L","E"] and k>0 and (site!="LM48" or k>=2):
				group_bay(pos(f,x,base+k*storey,.046),dx-.333,i,k,1.103 if site=="SD60" else 1.016)
			else:
				room(f,x,k,width)
		if site.begins_with("LM4") and i+1<widths.size() and token!="L" and pattern.substr(i+1,1)!="L":
			var next_ := widths[i+1]*(w-1.24)/total
			var gap := .5*(dx+next_)-.5*width-(.667 if pattern.substr(i+1,1)=="D" else .956)
			clay_panels(f,x+.5*width+.5*gap,gap,1 if site=="LM48" else 0)
		if token=="D" and i%4==1:
			t.blocks.add(4,pos(f,x,base+(2+i%2)*storey-.178,.25))
		if i%2==0 and token!="E":service(pos(f,x,.0,.003),6.19,1)


func narrow_end(f: Transform3D,w: float,wall: int) -> void:
	if site in ["LM44","LM46"] and wall==0 or site=="LM42" and wall==2:
		lermontova_end(f,w)
		return
	if site in ["GR13","GR15"] and wall==2:return
	if site=="SD60" and wall==0:
		for k in range(1,floors):
			room(f,-2.671,k,1.371)
			room(f,1.241,k,1.331)
		return
	if site=="SD24":
		for k in floors:
			if k==0:
				room(f,-1.81,k,1.473)
				room(f,1.51,k,1.472)
			else:
				for s: float in [-1.,1.]:
					group_bay(pos(f,s*1.656,base+k*storey,.047),3.207,wall+int(s),k,1.11)
		return
	for k in floors:
		for s: float in [-1.,1.]:
			room(f,1.424*s,k,1.371)
			if k==3 and s>0. and site=="SD54":
				t.blocks.add(4,pos(f,2.711,base+k*storey+.293,.24))
	service(f,w,2)


func lermontova_end(f: Transform3D,w: float) -> void:
	var left := [Color("74746f"),Color("7e8581"),Color("d8d8d2"),Color("2450ad")]
	var right := [Color("848580"),Color("83887e"),Color("e1e2d9"),Color("dfded7")]
	if site=="LM42":
		# Blue and white panels on the street end, panorama of June 2026.
		left=[Color("3a5ba6"),WHITE,Color("3a5ba6"),Color("8b908c")]
		right=[WHITE,Color("8b908c"),Color("3a5ba6"),WHITE]
	if site=="LM46":
		left=[WHITE,Color("385ca1"),Color("35569e"),Color("46954b")]
		right=[Color("345b9e"),WHITE,Color("7b837e"),WHITE]
	var width := .264*w
	for s: float in [-1.,1.]:
		var x := s*(width*.5+.053)
		room(f,x,0,1.883)
		for k in range(1,floors):
			var hue: Color=left[k-1] if s<0. else right[k-1]
			var style := 2 if k in [1,2] and site=="LM44" else 0
			loggia(pos(f,x,base+k*storey,.039),width,hue,1.112,style)
	if site=="LM44":
		letters("1969",pos(f,.0,height-.778,.106),1.814,.397,Color("946852"),.032)
		t.blocks.add(4,pos(f,-width-.735,base+2*storey+.613,.266))
	else:
		t.blocks.add(4,pos(f,-width-.628,base+3*storey+.512,.217))


func green_front(f: Transform3D,w: float) -> void:
	# Two metal arches project above the steps in the pale ground floor.
	var sea := Color("276656")
	var sill := base+storey-.341
	part(f,Vector3(.0,base-.027,.052),w+.017,sill-base+.041,.135,Color(band,.54),"av_skin")
	part(f,Vector3(.0,sill,.092),w+.113,.28,.291,sea,"enamel")
	var n := 18
	for j in n:
		var x := (w-1.045)*((j+.5)/n-.5)
		var q := pos(f,x,.0,.142)
		if j in [5,16]:
			flight(q,3.356,1.218,4,.159,Color("97918b"),false)
			doors(pos(q,.0,.632,.058),1.918,2.329,2)
			for s: float in [-1.,1.]:
				var p := q*Vector3(s*1.42,.0,1.292)
				rod(p,p+U*2.841,.046,ZINC,"steel",7)
			if j==16:dome_porch(q)
			else:
				for i in 10:
					var a := (i*.1-.5)*PI
					var b := ((i+1)*.1-.5)*PI
					var p := q*Vector3(sin(a)*1.517,2.895+.783*cos(a),.018)
					var r := q*Vector3(sin(b)*1.517,2.895+.783*cos(b),.018)
					var d := q.basis.z*1.836
					t.quad("metal",p,r,r+d,p+d,Color("777667"),Rect2(0.,0.,.431,1.836))
					rod(p+d,r+d,.036,DRAIN,"steel",7)
			entry_light(q,.0,3.22,.91)
		else:window(pos(q,.0,1.293,.026),1.662,1.848,2,1.308)


func dome_porch(f: Transform3D) -> void:
	# Half dome of stained sheet over the door, on six posts with a grating
	# below the edge. Panorama of May 2025.
	var sheet := Color("7d6f56")
	var r := 1.95
	var centre := pos(f,.0,3.1,.55)
	var ring := 14
	for i in ring:
		var a := -PI*.5+PI*i/ring-.0
		var b := -PI*.5+PI*(i+1)/ring
		var pa := centre.basis*Vector3(sin(a),0,cos(a))
		var pb := centre.basis*Vector3(sin(b),0,cos(b))
		var o := centre.origin
		part(Transform3D(Basis(U,atan2((pa+pb).x,(pa+pb).z)),o+(pa+pb)*r*.5-U*.42),Vector3.ZERO,r*PI/ring+.03,.42,.05,sheet.lightened(.12),"av_skin")
		rod(o+pa*r-U*.44,o+pb*r-U*.44,.035,DRAIN,"steel",6)
		rod(o+pa*r,o+pb*r,.045,DRAIN,"steel",6)
		for j in 5:
			var u := j*PI*.1
			var v := (j+1)*PI*.1
			var p0 := o+pa*r*cos(u)+U*1.25*sin(u)
			var p1 := o+pb*r*cos(u)+U*1.25*sin(u)
			var p2 := o+pb*r*cos(v)+U*1.25*sin(v)
			var p3 := o+pa*r*cos(v)+U*1.25*sin(v)
			t.quad("metal",p0,p1,p2,p3,sheet,Rect2(0.,0.,.44,.4))
	for a: float in [-1.35,-.62,.62,1.35]:
		var p := centre*Vector3(sin(a)*(r-.08),0,cos(a)*(r-.08))
		rod(Vector3(p.x,f.origin.y,p.z),p-U*.4,.05,ZINC,"steel",7)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(r-.04),3.1,.28),.05,.42,.6,sheet,"av_skin")
	part(f,Vector3(3.3,.0,.35),1.05,1.75,.62,Color("a9aba6"),"metal")


func salam(f: Transform3D) -> void:
	# Grey green tiles, the door at the left under the orange sign, two large
	# tinted windows at the right. Panorama of 25 May 2025.
	var teal := Color("277976")
	part(f,Vector3(.0,-.637,.296),9.78,.681+base,.762,Color("6f7670"),"stone")
	part(f,Vector3(.0,base,.188),9.78,storey-.172,.493,Color("8f968a"),"cassette")
	for x: float in [.35,3.3]:
		window(pos(f,x,base+.517,.483),2.45,1.766,2,1.302)
	var q := pos(f,-3.15,.0,.502)
	flight(q,2.7,1.239,5,.164,ASH)
	doors(pos(q,.0,.816,.039),1.55,2.25,2)
	var cover := pos(f,.0,3.601,1.018)
	cover.basis=cover.basis*Basis(R,.25)
	part(cover,Vector3(.0,-.056,.0),9.991,.217,2.213,Color(teal,.81),"av_skin")
	part(cover,Vector3(.0,-.363,.986),9.991,.392,.113,teal,"enamel")
	letters("САЛЯМ",pos(f,-3.15,3.146,2.202),2.1,.36,Color("e2682c"),.036)
	entry_light(q,.0,2.905,.981)
	ramp(pos(q,1.4,.0,.686,PI*.5),1.416,5.495,.814)


func salam_return(f: Transform3D,w: float) -> void:
	plane(pos(f,-w*.251,base,.033),w*.5,storey-.18,Color("b7ada0"),"stone")
	window(pos(f,-w*.248,base+.539,.11),2.151,1.788,2,1.313)
	part(f,Vector3(-w*.26,base+storey-.565,.347),w*.54,.36,.91,Color("346d6f"),"metal")
