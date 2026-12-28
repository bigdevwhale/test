extends "res://game/streets/vahitova_homes.gd"
## Individual stalls form the edge of the market on Gafiatullina.
## Both the shop axes and the two stair flights at no. 6 face the road.

func _h_green(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var olive := Color("41ad66")
	var ochre := Color("c8953f")
	var fascia := Color("5b4938")
	var h := 3.32
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(a,span,.36,COCOA)
		plane(a,-span*.5,span*.5,.34,h,ochre,"sov_folded")
		part(a,Vector3(0,h-.081,.024),span+.44,.169,.31,fascia,"enamel")
		if j==0:
			part(a,Vector3(3.47,.229,.09),1.68,2.24,.083,Color("c9781f"),"sov_folded")
			for s: float in [-1.,1.]:
				part(a,Vector3(3.47+s*.802,.23,.144),.084,2.23,.074,fascia,"enamel")
			part(a,Vector3(3.86,1.31,.184),.19,.06,.073,SILVER,"steel")
			part(a,Vector3(3.48,2.551,.077),.717,.253,.107,MILK)
			for i in 20:
				rod(a*Vector3(-11.35+1.15*i,2.817,.085),a*Vector3(-10.77+1.15*i,3.257,.085),.021,fascia,"steel",6)
			for i in 6:
				var u := -11.7+i*4.68
				part(a,Vector3(u,-.28,.912),.094,3.54,.087,SLATE,"steel")
				rod(a*Vector3(u,2.49,.918),a*Vector3(u+(.49 if i<5 else -.49),3.117,.911),.027,SLATE,"steel",6)
			part(a,Vector3(0,3.02,.588),w+1.3,.3,1.39,IVORY,"sov_folded")
			porch_marker(a,"ГАФИАТУЛЛИНА","2",-9.4,2.021,.151)
		elif j==1:
			entry(pos(a,-4.24,0,.066),2.02,olive,1,1.05,CREAM,false,0.,false,1.11)
			window(pos(a,3.22,1.29,.093),2.44,1.315,3)
		else:
			for u: float in [-4.7,0.,4.7]:
				part(a,Vector3(u,.257,.027),3.36,2.428,.108,Color("a98249"),"sov_folded")
				part(a,Vector3(u,2.642,.094),3.46,.126,.118,fascia)
	roof(f,w,d,h,4.7,olive,true,ochre,.784)
	var vent_ := pos(f,5.2,h+3.75,-.61)
	part(vent_,Vector3.ZERO,.642,1.07,.62,olive,"metal")
	part(vent_,U*1.028,.831,.195,.837,SLATE,"metal")
	# White kiosk between the pavilion and the trading row.
	var stall := pos(f,-w*.5-2.7,0,d*.5-2.6)
	rect(stall,2.7,2.5)
	part(stall,Vector3(0,-.6,0),2.7,3.15,2.5,Color("e6e6e0"),"sov_folded")
	part(stall,Vector3(0,2.55,.15),3.,.14,3.,Color("c9cbc7"),"metal")
	window(pos(stall,.35,1.05,1.27),1.3,1.05,2)
	doors(pos(stall,1.37,.02,0,PI*.5),.95,2.1,1,Color("c9cbc7"),.4,2.)

func _h_flight(f: Transform3D,steps: int,rise: float,width: float,tint: Color) -> float:
	var run := .302
	var length_ := steps*run
	var total := steps*rise
	for i in steps:
		var deck := pos(f,(i+.5)*run,(i+1)*rise,0.)
		part(deck,-U*.048,run+.026,.048,width,tint.darkened(.13),"steel")
		part(deck,Vector3(-run*.5,-.043,0.),.042,.051,width+.034,tint.lightened(.12),"steel")
		t.add_deck(deck,run+.028,width,deck.origin.y)
	for sign_: int in [-1,1]:
		var z := sign_*(width*.5-.035)
		var bottom := f*Vector3(.048,rise,z)
		var top := f*Vector3(length_-.049,total,z)
		rod(bottom-U*.154,top-U*.164,.088,tint,"steel",6)
		for y: float in [.21,.576,1.036]:
			rod(bottom+U*y,top+U*y,.029 if y<1. else .049,tint,"steel",7)
		for i in 4:
			var p := bottom.lerp(top,float(i)/3.)
			rod(p-U*.127,p+U*1.042,.033,tint,"steel",6)
		t.rail(Town.v2(bottom),Town.v2(top),bottom.y-.23,top.y+1.01)
	return total

func _h_stairs(a: Transform3D) -> void:
	var vermilion := Color("984036")
	var ochre := Color("927456")
	var green := Color("49794a")
	var rise := .166
	var y := _h_flight(pos(a,10.81,0,3.41,PI),10,rise,1.423,vermilion)
	var landing := pos(a,6.975,y,2.208)
	part(landing,-U*.114,1.683,.114,3.779,vermilion,"steel")
	t.add_deck(landing,1.71,3.823,landing.origin.y)
	for x in [-.748,.746]:
		for z in [-1.76,1.73]:
			rod(landing*Vector3(x,-y-.35,z),landing*Vector3(x,0,z),.059,vermilion,"steel",7)
	for s: int in [-1,1]:
		var x := 6.975+.839*s
		var tint := ochre if s<0 else vermilion
		var top := y+_h_flight(pos(a,x,y,1.265,PI if s<0 else 0.),11,rise,1.394,tint)
		var u := x+s*4.16
		var high := pos(a,u,top,1.126)
		part(high,-U*.142,1.743,.142,2.163,tint,"steel")
		t.add_deck(high,1.783,2.162,high.origin.y)
		doors(pos(a,u,top,.072),1.384,2.148,2,COCOA,.471,1.963)
		for j in 9:
			var base := high*Vector3(-.84+j*.21,0,1.01)
			rod(base,base+U*.971,.023,tint,"steel",6)
		rod(high*Vector3(-.864,.97,1.015),high*Vector3(.862,.97,1.015),.045,tint,"steel",7)
		for p in [-.74,.741]:
			part(high,Vector3(p,-top-.4,1.027),.083,top+3.021,.084,tint,"steel")
		if s<0:
			var slope := pos(a,x-1.742,top+1.68,1.125)
			slope = slope.rotated_local(Vector3.BACK,-.475)
			part(slope,Vector3.ZERO,5.918,.117,2.41,green,"sov_folded")
			part(slope,Vector3(0,-.061,1.221),5.947,.215,.146,green,"metal")
		else:
			awning(pos(a,u-.45,0,0),2.5,.9,top+2.5,COCOA,false,false,.11)

func _h_brick(b: Dictionary) -> void:
	# Panorama of May 2025. The right part behind the betting shop's gable
	# sign is of pale brick, the last axis carries maroon shopfronts.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var red := Color("b4502f")
	var green := Color("2f7d63")
	var pale := Color("b7a48c")
	var maroon := Color("701f26")
	var high := 6.611
	var face := frame_at(f,w,d,0)
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(a,span,.481,Color("784133"))
		if j==0:
			plane(a,-span*.5,9.2,.463,high,red,"brickw")
			plane(a,9.2,span*.5,.463,high,pale,"brickw")
			for x: float in [-15.7,-12.4,-8.7,-5.2,6.98]:
				window(pos(a,x,4.297,.043),1.32,1.5,2)
			for x: float in [-15.7,-12.4,-7.4,-2.1]:
				window(pos(a,x,1.882,.05),1.7,.86,2)
			doors(pos(a,-4.6,.2,.05),1.3,2.3,1,GRAPHITE,.4,2.1)
			awning(pos(a,-4.6,0,.05),1.9,1.1,2.75,maroon,false,false,.1)
			# Dark grille and boxed ducts between the stair and the sign.
			part(a,Vector3(10.5,3.55,.06),2.3,2.75,.09,Color("4b4441"),"sov_folded")
			for x: float in [9.3,11.7]:part(a,Vector3(x,3.4,.13),.16,2.95,.16,Color("8b8378"),"metal")
			part(a,Vector3(10.4,.2,.07),1.9,2.5,.14,Color("24503f"),"sov_folded")
			# Green door in a frame of white brick under the sign.
			part(a,Vector3(13.55,-.2,.34),2.75,3.3,.68,Color("d3cdbd"),"brickw")
			rect(pos(a,13.55,0,.34),2.75,.7)
			part(a,Vector3(13.55,.16,.7),1.5,2.55,.06,Color("1d8a66"),"sov_folded")
			for s: float in [-1.,1.]:part(a,Vector3(13.55+s*.78,.12,.72),.08,2.63,.08,Color("166b50"),"enamel")
			part(a,Vector3(14.05,1.3,.75),.06,.3,.06,SMOKE,"steel")
			var side := pos(a,16.2,0,.3)
			part(side,Vector3(0,-.2,0),2.55,3.5,.6,maroon,"sov_folded")
			rect(side,2.55,.6)
			window(pos(side,-.55,.5,.31),1.05,2.2,2,1.5,Color("5a1a20"))
			doors(pos(side,.62,.05,.3),1.,2.5,1,Color("5a1a20"),.5,2.1)
			awning(pos(side,0,0,.25),2.7,.9,3.15,Color("4f3230"),false,false,.12)
			# Banner of the upper floor with a football.
			var banner := pos(a,16.1,3.9,.1)
			part(banner,Vector3.ZERO,2.75,2.3,.08,Color("a92a30"),"enamel")
			part(banner,Vector3(-.95,.35,.05),.75,1.5,.02,Color("6f1c22"),"enamel")
			ball(banner*Vector3(.5,1.2,.05),Vector3(.7,.7,.05),MILK,"enamel",16)
			ball(banner*Vector3(.5,1.2,.09),Vector3(.24,.24,.04),SMOKE,"enamel",5)
			for i in 5:
				var v := Vector3(sin(TAU*i/5.),cos(TAU*i/5.),0.)
				ball(banner*(Vector3(.5,1.2,.08)+v*.54),Vector3(.13,.13,.03),SMOKE,"enamel",5)
			# Advertisements between the floors.
			for i in 7:
				part(a,Vector3(-15.4+i*1.06,3.02,.14),1.02,.6,.085,
					[CREAM,BLUE,SAND,VERMILION,MILK,Color("d9b346"),BLUE][i],"enamel")
			_h_stairs(a)
			porch_marker(a,"ГАФИАТУЛЛИНА","6",-6.9,3.05,.12)
		else:
			var n := 7 if j==1 else 3
			for i in n:
				var x := span*((i+.5)/n-.5)
				var tint := CREAM if j==3 and i==0 else red
				for y in [0.,3.21]:
					opening(a,x-span*.5/n,x+span*.5/n,.47+y,3.72+y if y==0. else high,
						x,1.348+y,1.762,1.43 if y>0. else .982,tint,"brickw")
		part(a,Vector3(0,high-.208,.038),span+.14,.215,.15,CREAM if j else Color("8f8c86"),"brickw")
		if j:part(a,Vector3(0,3.64,.046),span+.06,.117,.148,Color("864334"),"brickw")
		downpipe(a,span*.5-.176,high)
	roof(f,w,d,high,1.9,green,true,red,.523)
	# Roof lantern clad in green sheet.
	var post := pos(f,8.2,high+.5,.9)
	part(post,Vector3.ZERO,1.15,2.3,.8,green,"metal")
	part(post,U*2.3,1.35,.16,1.,green.darkened(.25),"metal")
	var p := pos(face,14.3,3.2,.95)
	part(p,Vector3.ZERO,2.75,3.05,.16,Color("8f1d27"),"enamel")
	t.quad("enamel",p*Vector3(-1.375,3.05,.081),p*Vector3(1.375,3.05,.081),
		p*Vector3(0,4.35,.081),p*Vector3(0,4.35,.081),Color("8f1d27"),Rect2(0,0,2.7,1.21))
	t.quad("enamel",p*Vector3(-1.375,1.9,.083),p*Vector3(.6,4.,.083),
		p*Vector3(0,4.33,.083),p*Vector3(-1.375,3.05,.083),Color("b3303a"),Rect2(0,0,1,1))
	for s: float in [-1.,1.]:
		rod(p*Vector3(s*1.5,2.96,.05),p*Vector3(0,4.42,.05),.07,Color("5d2a2c"),"steel",6)
	letters("СТАВКИ",pos(p,0,3.02,.1),1.2,.26,IVORY,.02)
	letters("НА СПОРТ",pos(p,0,2.68,.1),1.45,.24,IVORY,.02)
	letters("ФОНБЕТ",pos(p,0,2.12,.11),2.4,.5,IVORY,.04)
	letters("СПОРТКА",pos(p,0,1.5,.1),1.35,.22,IVORY,.02)
	letters("СТАВКАЛАР",pos(p,0,1.2,.1),1.6,.22,IVORY,.02)
	part(p,Vector3(0,.1,.1),2.5,.85,.06,IVORY,"enamel")
	letters("АРЕНДА",pos(p,0,.68,.14),1.9,.34,VERMILION,.026)
	part(p,Vector3(0,.2,.135),1.8,.13,.01,Color("a8423c"))
	for x: float in [-1.42,1.42]:
		rod(p*Vector3(x,-3.6,-.05),p*Vector3(x,3.,-.05),.05,Color("6d2a2c"),"steel",6)

func _h_discount(b: Dictionary) -> void:
	# Panoramas of May 2025 from both ends. The short west wing shares the
	# windows, roof and red zigzag with the long one. One continuous
	# surface prevents a seam here. Positions follow the photographs.
	var f := block_frame(b)
	var d: float = b.ks_frame[3]
	var a := frame_at(f,b.ks_frame[2],d,0)
	var left := -29.1
	var right := 10.1
	var gate := 15.1
	var wide := right-left
	var hall := pos(f,(right+left)*.5,0,.013)
	var yellow := Color("f2b530")
	var red := Color("cf2f22")
	var wine := Color("6d4436")
	var white := Color("ece7da")
	var base := .43
	var top := 4.05
	rect(hall,wide,d)
	part(hall,Vector3(0,-2.61,0),wide,2.61+base,d,Color("8a5a40"),"stone")
	for j in [1,2,3]:
		var e := frame_at(hall,wide,d,j)
		var span := wide if j==1 else d
		plane(e,-span*.5,span*.5,base,top,white,"plaster")
		part(e,Vector3(0,1.149,.032),span+.13,.2,.05,red,"metal")
		if j==1:
			for u: float in [-13.,10.]:
				part(e,Vector3(u,.191,.076),3.25,3.342,.111,TAUPE,"sov_folded")
				awning(pos(e,u,0,.018),4.336,1.401,3.611,wine,false,false,.11)
	roof(pos(f,(gate+left)*.5,0,0),gate-left,d,top,.95,Color(b.roof),true,white,.75)
	part(a,Vector3((left+gate)*.5,top-.2,.5),gate-left+1.3,.22,.6,wine,"metal")
	plane(a,left,-20.4,base,top,white,"plaster")
	plane(a,-20.4,6.3,base,top,yellow,"sov_folded")
	plane(a,6.3,right,base,top,white,"plaster")
	part(a,Vector3((left+right)*.5,.5,.02),wide,.16,.04,red,"enamel")
	for row: Array in [[-17.5,3.],[-12.,2.2],[-8.4,2.1],[.6,2.2],[4.2,2.2]]:
		window(pos(a,row[0],1.35,.06),row[1],1.62,3 if row[1]>2.5 else 2,1.2,IVORY,.213)
	# Red band dropping into a chevron between the windows.
	var line := [-20.3,1.08,-15.6,1.08,-14.75,1.95,-13.9,1.08,-11.,1.08,-10.2,1.95,-9.4,1.08,-5.2,1.08]
	for i in range(0,line.size()-2,2):
		rod(a*Vector3(line[i],line[i+1],.05),a*Vector3(line[i+2],line[i+3],.05),.085,red,"enamel",5)
	line = [-1.,1.08,1.9,1.08,2.4,1.75,2.9,1.08,6.3,1.08]
	for i in range(0,line.size()-2,2):
		rod(a*Vector3(line[i],line[i+1],.05),a*Vector3(line[i+2],line[i+3],.05),.085,red,"enamel",5)
	# Thin brown frame along the front with the handrail of the ramp.
	for i in 15:
		var u := -20.2+1.95*i
		if absf(u+3.1)<1.7:continue
		rod(a*Vector3(u,-.327,2.067),a*Vector3(u,2.8,2.067),.032,wine,"steel",7)
	for y: float in [.55,1.02]:
		rod(a*Vector3(-20.2,y,2.067),a*Vector3(-4.9,y,2.067),.026,wine,"steel",6)
		rod(a*Vector3(-1.2,y,2.067),a*Vector3(7.1,y,2.067),.026,wine,"steel",6)
	t.rail(Town.v2(a*Vector3(-20.2,0,2.067)),Town.v2(a*Vector3(-13.4,0,2.067)))
	t.rail(Town.v2(a*Vector3(-1.,0,2.067)),Town.v2(a*Vector3(7.1,0,2.067)))
	rod(a*Vector3(-20.2,2.8,2.067),a*Vector3(7.1,2.8,2.067),.036,wine,"steel",7)
	var door := pos(a,-3.1,0,.06)
	flight(door,3.7,1.447,3,.143,TAUPE,false)
	doors(pos(door,0,.43,.013),3.1,2.35,4,SILVER,.267,2.05)
	side_ramp(door,-1,-1.85,8.15,1.451,.429,TAUPE,wine)
	# Separate red letters on the yellow wall under the eaves.
	letters("МАГНИТ",pos(a,-17.,3.44,.1),3.7,.62,red,.09)
	part(a,Vector3(-14.55,3.14,.05),.62,.62,.09,red,"enamel")
	letters("М",pos(a,-14.55,3.44,.16),.4,.34,IVORY,.03)
	letters("МОЯ ЦЕНА",pos(a,-11.4,3.44,.1),4.8,.62,red,.09)
	letters("МАГНИТ КОСМЕТИК",pos(a,2.5,3.44,.1),7.4,.52,red,.09)
	# White end with a double door and the two vending machines.
	doors(pos(a,-24.6,.43,.05),1.7,2.3,2,IVORY,2.1,2.12)
	flight(pos(a,-24.6,0,.05),2.2,.7,3,.143,TAUPE,false)
	for j in 2:
		var q := pos(a,-22.3+.95*j,.091,.524)
		part(q,Vector3.ZERO,.82,1.9,.72,Color("3f7fc0") if j==0 else IVORY,"enamel")
		part(q,Vector3(0,1.184,.38),.6,.45,.03,SMOKE,"enamel")
		rect(q,.82,.728)
	# Service end: a cooler, the pink sign and an open shed with a gate.
	add_cooler(a,7.4,3.05)
	var pink := Color("d8418f")
	letters("5",pos(a,8.7,2.95,.05),.55,1.05,pink,.05)
	porch_marker(a,"ГАФИАТУЛЛИНА","12",8.6,3.5,.06)
	var shed := pos(f,(right+gate)*.5,0,0)
	var room_ := gate-right
	for s: float in [-1.,1.]:
		if s<0.:continue
		part(shed,Vector3(room_*.5-.06,-.4,0),.12,top+.3,d,white,"sov_folded")
	part(shed,Vector3(0,-.4,-d*.5+.06),room_,top+.3,.12,Color("8d8a80"),"sov_folded")
	rect(shed,room_,d)
	part(shed,Vector3(0,top-.12,0),room_,.1,d,Color("3b2d28"),"metal")
	var leaf := pos(a,(right+gate)*.5,.05,.03)
	part(leaf,Vector3.ZERO,room_-.2,1.95,.07,Color("e9c22c"),"sov_folded")
	for s: float in [-1.,1.]:
		rod(leaf*Vector3(-s*(room_*.5-.2),.1,.05),leaf*Vector3(s*(room_*.5-.2),1.85,.05),.022,wine,"steel",5)
	part(leaf,Vector3(0,.85,.045),.5,.35,.01,IVORY)
	for x: float in [right+.06,gate-.06]:part(a,Vector3(x,-.4,.03),.14,top+.3,.14,wine,"steel")
	vent(pos(hall,6.742,4.6,-.374),.814,.831)

func _v_shifa(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var a := frame_at(f,w,d,0)
	var white := Color("dedfd9")
	var dark := Color("62686b")
	var high := 6.516
	rect(f,w,d)
	for j in 4:
		var e := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(e,span,.361,SLATE)
		if j==0:
			# Grey band above, white siding behind the parked cars below.
			plane(e,-span*.5,span*.5,.31,2.75,white,"sov_folded")
			plane(e,-span*.5,span*.5,2.75,high,dark,"cassette")
			part(e,Vector3(0,2.7,.03),span+.05,.08,.07,dark.darkened(.2),"metal")
		else:plane(e,-span*.5,span*.5,.31,high,PUTTY,"cassette")
		part(e,Vector3(0,high-.156,.018),span+.26,.212,.244,PEWTER,"metal")
		if j!=0:
			part(e,Vector3(0,high-1.617,.042),span,.944,.092,Color("be3935"),"cassette")
			for s: float in [-1.,1.]:
				var entry_ := pos(e,s*(span*.5-5.22),0,.072)
				part(entry_,Vector3(0,.239,0),3.29,3.713,.128,ALU,"sov_folded")
				part(entry_,Vector3(0,2.526,.089),2.923,.445,.152,SLATE,"steel")
				awning(entry_,4.33,1.427,4.059,COPING,false,true,.187)
				downpipe(e,s*(span*.5-1.18),high-.053)
	part(f,Vector3(0,high-.245,0),w,.116,d,Color("afa9a0"),"metal")
	for x: float in [-17.62,-10.07,8.52,13.16]:
		var rooftop := pos(f,x,high-.167,-6.216)
		part(rooftop,Vector3.ZERO,2.427,.847,1.776,SILVER,"metal")
		for sx in [-.58,.58]:ring(rooftop*Vector3(sx,.857,0),U,.384,.063,GRAPHITE,"steel",10,5)
	var vestibule := pos(a,-20.45,0,.138)
	var red := Color("c82d36")
	var green := Color("50803f")
	part(vestibule,Vector3(0,.362,.12),14.81,5.61,.135,white,"cassette")
	for i in 12:
		var x := -6.71+i*1.225
		window(pos(vestibule,x,.422,.286),1.161,2.969,1,2.341,SILVER,.202)
	var direct := pos(vestibule,-1.23,0,.416)
	doors(pos(direct,0,.452,.147),3.71,2.806,4,SILVER,.122,2.261)
	flight(direct,5.629,1.604,3,.151,CONCRETE,false)
	side_ramp(direct,1,2.814,5.58,1.524,.453,TAUPE)
	awning(vestibule,14.965,2.37,3.377,white,false,true,.953)
	for u: float in [-7.32,7.3]:
		part(vestibule,Vector3(u,-.76,1.358),.311,5.006,2.593,red,"cassette")
		rect(pos(vestibule,u,0,1.358),.317,2.601)
	inscription(pos(vestibule,-2.631,3.839,2.421),"Торговый центр",6.171,.566,red)
	inscription(pos(vestibule,4.031,3.839,2.421),"Сәүдә үзәге",4.991,.497,red)
	inscription(pos(vestibule,.682,5.171,.371),"Пятёрочка",9.126,1.051,red)
	letters("УНИВЕРСАМ",pos(vestibule,3.882,5.989,.401),2.891,.219,green,.031)
	ball(vestibule*Vector3(-5.141,5.294,.405),Vector3(1.02,1.02,.113),red,"enamel",16)
	letters("5",pos(vestibule,-5.15,5.39,.547),1.139,1.53,IVORY,.041)
	part(vestibule,Vector3(-7.29,4.159,1.23),.282,3.96,2.65,IVORY,"cassette")
	part(vestibule,Vector3(-7.31,4.161,2.518),.364,4.107,.197,red,"enamel")
	var flag_ := pos(vestibule,-7.123,6.795,1.294,PI*.5)
	letters("SHIFA",flag_,2.139,.471,red,.042)
	# Banners between the grey posts, in the order of the photograph. Sheets
	# whose lettering cannot be read carry only their colours.
	var section := 4.62
	for i in 8:
		var p := pos(a,-11.05+4.76*i,2.86,.12)
		var tone: Color = [Color("cf8c9c"),Color("dfe3da"),Color("3b74b4"),Color("dadccf"),
				Color("c4333a"),Color("a9c4d2"),Color("b9323a"),Color("a44534")][i]
		part(p,Vector3.ZERO,section,2.62,.06,tone,"enamel")
		match i:
			0:
				part(p,Vector3(1.,.3,.035),1.9,1.9,.012,Color("e4dcd9"))
				for k in 3:part(p,Vector3(-1.2,1.7-.4*k,.035),1.4-.3*k,.14,.012,Color("f1e6e6"))
			1:
				for k in 5:
					var q := pos(p,-1.8+.9*k,.0,.034)
					var peak: float = [.6,1.,1.5,1.05,.65][k]
					part(q,Vector3.ZERO,.9,peak,.012,Color("4f9a50"))
				part(p,Vector3(.1,1.35,.04),2.9,.36,.012,Color("bf4a45"))
			2:letters("Дом Книги",pos(p,.0,1.2,.05),3.9,.62,Color("e3c64e"),.02)
			3:
				letters("Морея",pos(p,-.1,1.72,.05),2.6,.62,Color("6f8a3c"),.02)
				pipe([p*Vector3(-1.75,1.3,.05),p*Vector3(-.6,1.02,.05),p*Vector3(.9,1.08,.05),p*Vector3(1.75,1.5,.05)],.035,Color("8aa64a"),"enamel",5)
				part(p,Vector3(1.55,.35,.04),.9,.3,.012,Color("c06a9a"))
			4:
				part(p,Vector3(0,0,.035),section,1.22,.02,Color("86a92f"))
				letters("ЦиркуЛь",pos(p,0,1.97,.05),3.4,.66,MILK,.02)
				letters("ЗОО",pos(p,-1.4,.66,.06),1.3,.5,Color("e6dc5a"),.02)
				letters("КОРМОВ",pos(p,.75,.62,.06),2.3,.4,MILK,.02)
			5:
				letters("ВПРОК",pos(p,0,1.2,.05),3.2,.78,Color("33528f"),.02)
				part(p,Vector3(0,1.75,.035),3.1,.1,.012,Color("6d8aa8"))
			6:
				letters("АПТЕКА",pos(p,-.3,2.12,.05),2.7,.42,MILK,.02)
				part(p,Vector3(0,.12,.035),4.3,1.5,.012,Color("cb474b"))
				for k in 3:part(p,Vector3(-.2,1.25-.38*k,.05),3.2-.3*(k%2),.2,.012,Color("ecdcd8"))
			7:letters("МАКСАВИТ",pos(p,0,1.6,.05),3.9,.55,MILK,.02)
		if i%2==0:
			var p0 := p*Vector3(-section*.5,3.5,-.051)
			pipe([p0,p0+U*.35,p0+U*.35+p.basis.z*.541],.031,SMOKE,"steel",6)
			part(p,Vector3(-section*.5,3.76,.467),.413,.094,.223,GRAPHITE,"steel")
	# Roof sign on a light frame. The letters stand above the wall.
	for u: float in [-.4,1.8,4.,6.2,8.4,10.4]:
		rod(a*Vector3(u,high,-.25),a*Vector3(u,8.1,-.25),.025,SMOKE,"steel",5)
	for y: float in [6.95,7.9]:rod(a*Vector3(-.4,y,-.25),a*Vector3(10.4,y,-.25),.02,SMOKE,"steel",5)
	inscription(pos(a,5.1,7.45,-.1),"Галамарт",10.7,1.55,Color("d4481f"))
	for q: Array in [[-2.,5.55,.85,.5,"2f8a45"],[-1.85,6.3,.95,.2,"3560a8"],[-1.4,7.15,.75,-.35,"7a3f86"],
			[-1.,7.5,.5,.2,"d49a2c"],[-.35,7.85,.38,.5,"3d9a50"]]:
		var petal := pos(a,q[0],q[1],.12).rotated_local(Vector3.BACK,q[3])
		part(petal,Vector3.ZERO,q[2],float(q[2])*.8,.12,Color(q[4]),"enamel")
	# Kiosk with white siding on the parking side.
	var stall := pos(a,3.6,0,2.)
	rect(stall,6.615,2.67)
	part(stall,Vector3(0,-.519,0),6.6,3.05,2.66,Color("dcdcd6"),"paint")
	for j in 4:
		var e := frame_at(stall,6.6,2.66,j)
		var span := 6.6 if j<2 else 2.66
		for k in 13:part(e,Vector3(0,.12+k*.19,.004),span,.012,.012,Color("a9aaa5"))
	part(stall,Vector3(0,2.5,0),6.95,.24,3.,Color("3d3c40"),"metal")
	for x: float in [-3.26,3.26]:part(stall,Vector3(x,-.3,1.31),.1,2.85,.08,Color("3d3c40"),"enamel")
	for x: float in [-2.15,1.7]:
		var glazed := pos(stall,x,.72,1.351)
		window(glazed,1.75 if x<0. else 2.1,1.4,2)
		var half := .43 if x<0. else .52
		for s: float in [-1.,1.]:
			var decal := pos(glazed,s*half,.03,.075)
			part(decal,Vector3.ZERO,half*1.75,.42,.012,Color("2d2a4c"))
			if s<0.:letters("ТАБАК",pos(decal,0,.21,.012),half*1.3,.14,MILK,.006)
			else:rod(decal*Vector3(0,.21,.012),decal*Vector3(0,.21,.02),.13,Color("b9505a"),"enamel",12)
	doors(pos(stall,-.45,.11,1.372),.98,2.2,1,FRAME,.3,2.1)
	part(stall,Vector3(.35,1.05,1.345),.34,.5,.02,Color("3b3a52"))
	# Board on the roof of the kiosk, every letter in its own colour.
	var board := pos(stall,-.15,2.76,.55)
	part(board,Vector3.ZERO,5.1,.92,.1,Color("25252b"),"enamel")
	var word := "САЛЮТЫ"
	for i in 6:
		letters(word[i],pos(board,-1.95+.78*i,.46,.06),.62,.62,
				[Color("e8c33a"),Color("d9783a"),Color("e3d9d2"),Color("a89ad0"),Color("d9583a"),Color("e6cf3f")][i],.03)
	ac(pos(stall,2.75,2.76,.6))
