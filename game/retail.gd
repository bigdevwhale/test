extends "res://game/shop_fittings.gd"
## Landmarks along Chaykovskogo, Krupskoy, Koshevogo and Gagarina.
const SITES := [264492811,261128606,28999290,298751795,28937837,243776382]
const SCARLET := Color("bd2a29")
const MIDNIGHT := Color("313739")
const SILVER := Color("c2c4bf")
const BRICK := Color("be704e")

func build() -> void:
	shaders(1997)
	for houses in [t.d.houses,t.world.city.houses]:
		for b in houses:
			if int(b.id) not in SITES:continue
			match int(b.id):
				264492811:essen(Transform3D(Basis(U,-2.51),Vector3(40.29,b.y,1651.355)))
				261128606:
					var f:=Transform3D(Basis(U,.6421),Vector3(-78.492,b.y,1505.059))
					city(pos(f,0,0,16.346))
				28999290:polytechnic(Transform3D(Basis(U,-1.5777),Vector3(-880.361,b.y,1558.58)))
				298751795:hall(Transform3D(Basis(U,.6676),Vector3(-.284,b.y,1448.43)))
				28937837:
					var f:=Transform3D(Basis(U,.82559),Vector3(452.419,b.y,853.138))
					rect(f,50.932,23.54)
					bazaar(pos(f,0,0,11.771))
					trading_rows(pos(f,0,0,11.771))
				243776382:
					var f:=Transform3D(Basis(U,-.726),Vector3(609.59,b.y,711.057))
					rect(f,11.472,5.639)
					kiosk(pos(f,0,0,2.822))

func parapet(f:Transform3D,w:float,d:float,h:float,roof:Color) -> void:
	part(f,Vector3(0,h,-d*.5),w+.116,.185,d+.161,roof,"metal")
	part(f,Vector3(0,h+.153,-d*.5),w+.46,.084,d+.402,ALU,"enamel")
	for i in maxi(2,int(w/6.5)):
		var p := pos(f,dice.randf_range(-w*.372,w*.38),h+.22,dice.randf_range(-d*.784,-d*.26))
		part(p,Vector3.ZERO,2.666,.943,1.617,Color("858989"),"metal")
		part(p,U*.94,2.744,.139,1.796,SILVER,"enamel")
		for s:int in [-1,1]:
			var q:=p*Vector3(.611*s,1.08,0)
			rod(q,q+U*.135,.533,SLATE,"enamel",13)
			ring(q+U*.143,U,.421,.032,ALU)

func panes(f:Transform3D,w:float,h:float,sx:int,sy:int,c:Color,style:=.0) -> void:
	part(f,Vector3(0,-.027,-.058),w+.114,h+.088,.092,MIDNIGHT,"steel")
	for j in sy:
		var step:=w/sx
		for i in sx:
			pane(pos(f,(i+.5-sx*.5)*step,h*j/sy,.017),step,h/sy,style,.038)
		part(f,Vector3(0,h*j/sy,.059),w,.068,.087,c,"enamel")
	for j in sx+1:
		part(f,Vector3(w*(float(j)/sx-.5),0,.072),.074,h,.122,c,"enamel")

func bollards(f:Transform3D,n:int,spacing:float) -> void:
	for i in n:
		var p:=f*Vector3((i+.5-n*.5)*spacing,0,0)
		p=t.gy(p.x,p.z)
		rod(p,p+U*.759,.077,SLATE,"enamel",10)
		rod(p+U*.758,p+U*.843,.078,LEMON,"enamel",10,.077)
		rod(p+U*.843,p+U*.882,.082,ZINC,"steel")
		obstacle(p,.082,6)

func essen(f:Transform3D) -> void:
	# Two bays in plan. The second stops at the recessed loading bay.
	part(f,Vector3(6.182,-4.043,-39.421),63.193,13.933,78.851,SILVER,"metal")
	part(f,Vector3(-31.324,-3.765,-30.881),12.866,13.649,61.798,LIGHT_SHELL,"metal")
	part(f,Vector3(6.182,-3.957,-39.421),63.382,4.474,79.052,SLATE,"stone")
	part(f,Vector3(-31.324,-3.957,-30.881),13.11,4.464,61.996,SLATE,"stone")
	parapet(pos(f,6.182,0,0),63.224,78.91,9.847,ALU)
	parapet(pos(f,-31.324,0,0),12.94,61.742,9.842,ALU)
	for s:int in [-1,1]:
		var m:=pos(f,s*25.951,0,.043)
		for j in 6:
			var c:Color=[Color("858784"),Color("53a530"),CHALK,ALU,Color("5ba22b"),Color("3d4549")][j]
			part(m,Vector3(0,.222+1.583*j,.074),23.48,1.593,.228,c,"metal")
		panes(pos(m,0,4.819,.201),23.104,1.309,13,1,ZINC)
		part(m,Vector3(0,.115,s*.01),.377,9.611,.417,SLATE,"enamel")
		for j in 3:
			part(m,Vector3((j-1)*7.893,.134,.172),.171,9.494,.154,ALU,"enamel")
			ac(pos(m,(j-1)*7.893,7.292,.238))
		var block:=pos(f,37.778*s,0,-30.818,PI*.5*s)
		part(block,Vector3(0,.1,.132),61.59,.231,.352,SLATE,"stone")
		part(block,Vector3(0,7.058,.136),61.56,2.733,.185,SCARLET,"metal")
		for j in 12:
			var x:float=(j-5.5)*5.
			part(block,Vector3(x,.41,.145),.237,9.452,.344,ALU,"enamel")
			window(pos(block,x+1.311,5.164,.25),1.378,1.885,2,1.314,SLATE)
			if j in [2,3,7,9]:
				part(block,Vector3(x+1.747,.118,.282),2.964,3.8,.182,Color("676b6c"),"slate")
				for k in 7:part(block,Vector3(x+1.747,.671+k*.446,.386),2.832,.092,.057,MIDNIGHT)
	part(f,Vector3(0,.135,.531),29.444,10.223,1.42,SCARLET,"metal")
	part(f,Vector3(0,10.333,.512),29.56,.116,1.566,ZINC,"steel")
	rect(pos(f,0,0,.579),29.48,1.337)
	for s:int in [-1,1]:
		part(f,Vector3(s*10.47,.179,1.276),6.112,8.666,.247,CHALK,"enamel")
		panes(pos(f,s*10.47,.221,1.414),5.734,8.372,5,7,ALU)
		doors(pos(f,3.701*s,.198,1.436),6.813,3.714,6,SLATE,.227,2.64)
		display(pos(f,5.227*s,.426,1.619),2.927,3.222,8,2,SLATE,2.41)
		entry_light(f,s*3.35,4.218,3.515)
		part(f,Vector3(s*7.178,.028,4.147),.143,4.381,.164,ZINC,"steel")
		rect(pos(f,7.18*s,0,4.149),.209,.209)
	part(f,Vector3(0,4.231,2.821),15.409,.281,3.659,COCOA,"metal")
	part(f,Vector3(0,4.447,2.875),15.639,1.153,3.76,SCARLET,"cassette")
	inscription(pos(f,0,8.43,1.335),"ЭССЕН",9.424,1.758,CHALK)
	letters("Торговый центр      Сатып алу үзәге",pos(f,0,6.792,1.34),10.476,.481,CHALK)
	signboard(pos(f,-24.031,8.05,.364),"ДЕТСКИЙ МИР",11.92,1.569,MIDNIGHT,CHALK,.897,.61)
	flight(f,14.864,4.075,1,.177,Color("aea699"),false)
	bollards(pos(f,0,0,5.11),9,1.74)
	for s:int in [-1,1]:
		var a:=pos(f,s*14.,0,8.752)
		var p:=a.origin
		a.origin=t.gy(p.x,p.z)
		for j in 9:
			var q:=pos(a,0,.066,.336*j)
			part(q,Vector3.ZERO,.937,.376,.644,SILVER,"steel")
			for end:int in [-1,1]:
				rod(q*Vector3(end*.39,.407,0),q*Vector3(end*.39,.917,.163),.026,ALU,"steel",7)
			rod(q*Vector3(-.446,.917,.163),q*Vector3(.446,.917,.163),.033,SCARLET)
		rect(pos(a,0,0,1.32),1.09,3.596)
const LIGHT_SHELL:=Color("d4d7d4")

func city(f:Transform3D) -> void:
	part(f,Vector3(0,-4.311,-16.345),44.406,14.592,32.686,CREAM,"cassette")
	part(f,Vector3(0,-3.672,-16.345),44.519,4.471,32.887,LAVA,"stone")
	parapet(f,44.417,32.671,10.274,RED)
	for h in [1.357,4.62,8.29]:
		part(f,Vector3(0,h,.046),44.65,1.484,.229,SCARLET,"cassette")
		for s:int in [-1,1]:part(f,Vector3(22.192*s,h,-16.346),.201,1.481,32.659,SCARLET,"cassette")
	var tower:=pos(f,-13.751,0,.0)
	part(tower,Vector3(0,-.464,.713),8.797,13.579,3.166,RED,"brick")
	part(tower,Vector3(0,.133,1.765),5.806,12.445,1.176,DARK,"cassette")
	rect(pos(tower,0,0,1.037),8.832,2.604)
	panes(pos(tower,-1.352,4.229,2.422),3.566,8.097,3,5,SLATE)
	for j in 4:
		var slope:=pos(tower,0,12.715,-.951,j*PI*.5)
		var a:=slope*Vector3(-4.992,0,4.991)
		var b:=slope*Vector3(4.992,0,4.991)
		var peak:=slope*Vector3(0,6.038,0)
		t.quad("metal",a,b,peak,peak,Color("542835"),Rect2(0,0,9.978,6.33))
		rod(a,peak,.075,SLATE)
		part(slope,Vector3(0,-.308,4.742),10.021,.319,.562,SLATE,"metal")
	doors(pos(tower,0,.371,2.415),6.643,3.462,6,FRAME,.192,2.613)
	flight(tower,10.942,4.12,3,.124,PUTTY_STONE,false)
	part(tower,Vector3(0,3.89,2.411),11.427,1.915,4.217,RED,"cassette")
	signboard(pos(tower,0,4.746,4.577),"СИТИ",9.15,1.571,CHALK,RED,.615,.83)
	entry_light(tower,-2.,3.813,3.469)
	entry_light(tower,2.,3.813,3.469)
	for j in 3:
		display(pos(f,-4.688+j*3.29,1.713,.246),3.047,2.824,2 if j==1 else 4,3,RED)
	signboard(pos(f,4.496,7.51,.321),"МАГНИТ",10.329,1.473,CHALK,SCARLET,.91,.718)
	signboard(pos(f,-3.821,9.781,.319),"ЭЛЬДОРАДО",9.635,1.43,CHALK,RED,.827,.579)
	signboard(pos(f,22.435,6.012,-11.33,PI*.5),"DNS",15.49,4.614,Color("d36128"),CHALK,.614,.558)
	for x:float in [-6.,.4,6.84,16.46]:
		var brace:=pos(f,x,7.936,.288)
		rod(brace.origin,brace*Vector3(0,.116,1.116),.046,ZINC)
		part(brace,Vector3(0,.06,1.141),.669,.201,.441,DARK)
		part(brace,Vector3(0,.039,1.141),.538,.046,.364,CHALK,"lamp")
	var stall:=pos(f,10.834,0,.022)
	booth(stall,7.544,4.158,3.373,.236,Color("767376"))
	flight(stall,7.855,3.692,2,.122,GRANITE,false)
	doors(pos(stall,0,.213,3.38),7.248,3.191,6,SLATE,.312,2.485)
	for s:int in [-1,1]:
		display(pos(stall,2.49*s,.414,3.517),2.131,2.781,2,2,SLATE)
	signboard(pos(stall,0,3.79,3.562),"САЛЮТЫ",7.562,.875,SCARLET,LEMON)

func kiosk(f:Transform3D) -> void:
	# Two neighbouring serving windows under a graphite fascia.
	part(f,Vector3(0,-1.62,-2.83),11.47,5.031,5.628,Color("d9d6d1"),"cassette")
	parapet(f,11.548,5.65,3.376,Color("514f4c"))
	for s:int in [-1,1]:
		var m:=pos(f,s*2.868,0,0)
		signboard(pos(m,0,3.088,.246),"FRESH FOOD" if s<0 else "ЧАЙХАНА",5.747,.815,INK,CHALK,.673,.566)
		display(pos(m,1.103,.427,.057),2.511,2.139,0 if s<0 else 3,2,FRAME)
		doors(pos(m,-1.439,.133,.029),1.879,2.476,2,FRAME,.444,1.91)
		display(pos(m,s*2.901,.495,-1.892,s*PI*.5),2.692,2.06,0 if s>0 else 3,2)
		part(m,Vector3(2.697*s,.022,0),.186,2.689,.168,SLATE)
		flight(pos(m,-1.439,0,0),2.141,.544,1,.144,PUTTY_STONE,false)
		ac(pos(m,0,3.551,-1.822))
		entry_light(m,-1.339,2.647,.597)
		var bar:=pos(m,1.033,.0,.293)
		part(bar,Vector3(0,.847,0),2.53,.064,.517,COCOA,"wood")
		for x in [-.954,.954]:
			part(bar,Vector3(x,0,0),.075,.856,.069,SLATE,"enamel")
		rect(bar,2.417,.383)

func bazaar(f:Transform3D) -> void:
	part(f,Vector3(0,-3.449,-11.766),50.924,11.216,23.531,Color("908883"),"metal")
	part(f,Vector3(0,-2.456,-11.766),51.152,2.935,23.764,Color("6d635a"),"stone")
	parapet(f,51.097,23.734,7.592,Color("423e3e"))
	# Long glazed front and LED-coloured fittings along the covered passage.
	for side in [-1,1]:
		var m:=pos(f,25.421*side,0,-11.75,side*PI*.5)
		for j in 5:window(pos(m,(j-2)*4.184,3.264,.081),2.844,1.906,3,1.327)
		part(m,Vector3(0,5.783,.109),23.67,1.12,.257,Color("564e47"),"metal")
		doors(pos(m,3.836,.202,.195),2.794,2.746,2,SLATE,.418)
	flight(f,51.23,3.069,1,.181,Color("b49786"),false)
	part(f,Vector3(0,3.324,1.781),51.464,.161,4.104,Color("5b5352"),"metal")
	part(f,Vector3(0,3.25,3.684),51.531,.381,.264,Color("524643"),"enamel")
	for i in 16:
		var x := (i-7.5)*3.147
		var m:=pos(f,x,0,.087)
		if i in [3,7,8,13]:
			doors(pos(m,0,.184,.07),2.964,3.082,3,SLATE,.423,2.426)
		else:
			display(pos(m,0,.459,.067),2.967,2.724,[3,4,0,1,7][i%5],2,SLATE,1.962)
		window(pos(m,0,4.099,.044),2.739,1.544,3,1.069,ZINC)
		if i%2==0:
			var p:=m*Vector3(-1.572,.083,3.489)
			rod(p,p+U*3.247,.071,SLATE,"enamel",7)
			obstacle(p,.082,6)
		var c:Color=[Color("b2498c"),Color("de9664"),Color("4cb796"),Color("4d89bd")][i%4]
		part(m,Vector3(0,3.159,.982),1.23,.113,.154,c,"accent")
		t.small_lamp(m*Vector3(0,2.943,1.112),.148)
	signboard(pos(f,0,6.586,.303),"ЦЕНТРАЛЬНЫЙ РЫНОК",19.387,1.562,Color("7d3931"),CHALK,.915,.64)
	for x in [-19.15,19.15]:
		ac(pos(f,x,5.623,.294))
		ac(pos(f,x+1.267,5.623,.294))
	for i in 3:
		var m:=pos(f,(i-1)*12.,0,-23.532,PI)
		part(m,Vector3(0,.21,.076),4.134,4.845,.197,PUTTY_STONE,"slate")
		for s:int in [-1,1]:part(m,Vector3(2.096*s,.0,.152),.218,5.116,.27,DARK,"steel")

func polytechnic(f:Transform3D) -> void:
	# Main classroom block, return wings and the taller staircase tower.
	for box_ in [[-8.173,0,40.31,38.97],[-31.55,0,6.785,9.506],[14.592,0,5.626,13.16]]:
		var m:=pos(f,box_[0],0,box_[1])
		part(m,Vector3(0,-3.193,-box_[3]*.5),box_[2],17.034,box_[3],BRICK,"brick")
		part(m,Vector3(0,-3.235,-box_[3]*.5),box_[2]+.187,4.068,box_[3]+.144,Color("dcb1ab"),"stone")
		parapet(m,box_[2]+.561,box_[3]+.451,13.784,Color("596b6a"))
	for j in 13:
		var x := -29.237+j*3.065
		var col:=Color("dcb693") if j<5 else Color("eaad97")
		part(f,Vector3(x,.812,.062),3.041,12.737,.142,col,"brickw")
		for i in 4:
			if not i and absf(x)<7.79:continue
			var m:=pos(f,x,1.084+i*3.293,.162)
			window(m,2.311,2.132,3,1.722)
			if not i:bars(pos(m,0,0,.148),2.424,2.209)
	for i in range(-2,3):
		part(f,Vector3(-8.14,i*3.295+6.641,.268),40.28,.764,.372,BRICK,"brick")
	for q in [[17.07,-6.47,12.95,PI*.5],[-34.82,-4.75,9.501,-PI*.5],
			  [-28.331,-23.92,29.011,-PI*.5],[-8.173,-39.02,40.01,PI],
			  [11.373,-26.052,25.63,PI*.5]]:
		var count:=int(q[2]/3.592)
		for j in count:
			var m:=pos(f,q[0],0,q[1],q[3])
			for i in 4:window(pos(m,(j-(count-1)*.5)*q[2]/count,1.179+3.281*i,.46),2.191,1.996,3,1.472)
	part(f,Vector3(12.12,.077,.238),6.064,17.114,3.824,BRICK,"brick")
	part(f,Vector3(12.12,17.181,.242),6.217,.137,3.975,SLATE,"enamel")
	rect(pos(f,12.12,0,1.079),6.043,2.142)
	for i in 4:window(pos(f,10.471,1.741+3.607*i,2.191),1.694,2.626,2,1.479)
	part(f,Vector3(13.458,.529,2.201),1.876,14.088,.221,PEACH,"brickw")
	part(f,Vector3(.0,4.407,.377),15.738,1.035,.166,BLUE)
	signboard(pos(f,0,4.859,.602),"ЛЕНИНОГОРСКИЙ ПОЛИТЕХНИЧЕСКИЙ КОЛЛЕДЖ",15.89,.957,BLUE,FRAME,.944,.471)
	flight(f,15.74,2.623,1,.154,Color("b69989"),false)
	for j in 3:
		var m:=pos(f,4.051*(j-1),0,.193)
		doors(pos(m,0,.151,.126),3.067,2.876,3,COCOA,.69,2.216)
		entry_light(m,0,3.171,1.82)
		arch(pos(m,0,3.067,1.682),2.241,1.041,Color("286559"))
		for s:int in [-1,1]:
			var p:=pos(m,s*1.761,.139,2.09)
			part(p,Vector3.ZERO,.413,3.266,.416,Color("974a3c"),"brick")
			rect(p,.433,.428)
	part(f,Vector3(0,3.268,1.311),13.691,.407,2.617,Color("934a34"),"brick")
	part(f,Vector3(-27.94,5.137,.254),5.947,7.437,.292,BLUE)
	signboard(pos(f,-27.94,11.23,.531),"ЛПК",5.192,2.118,BLUE,FRAME)
	for i in 3:display(pos(f,-27.98,5.774+i*1.319,.434),5.293,1.176,[2,7,8][i],3,BLUE)

func hall(f:Transform3D) -> void:
	# Swooping metal facade and an inset curved window, from the club's photos.
	var sand:=Color("d4a669")
	part(f,Vector3(0,-3.117,0),48.107,8.151,44.806,Color("d9d4c9"),"metal")
	for s:int in [-1,1]:
		var roof := f*Transform3D(Basis(B,-s*.198),Vector3(-6.+s*11.977,7.216,0))
		var eave := 15.261 if s==1 else 9.289
		roof=roof.translated_local(R*s*(eave-11.977))
		part(roof,Vector3.ZERO,2*eave+.353,.181,45.339,LIGHT_SHELL,"metal")
		var m:=pos(f,s*24.062,.046,0,PI*s*.5)
		part(m,Vector3(0,0,-.572),44.831,6.116 if s<0 else 4.904,1.173,LIGHT_SHELL,"metal")
		for i in 12:
			window(pos(m,(i-5.5)*3.627,1.282,.061),3.372,2.629,3,1.987,ZINC)
			part(m,Vector3((i-6)*3.627,0,.041),.228,5.117,.274,ALU)
	var m:=pos(f,0,0,22.422)
	for i in 36:
		var x := i*1.3365-24.057
		var h1 := 9.567-absf(x+6.)*.198
		var h2 := 9.567-absf(x+7.3365)*.198
		for s:int in [-1,1]:
			var g:=pos(f,0,0,s*22.428,PI if s==-1 else 0.)
			var p:=g*Vector3(x,.741,.007)
			var q:=p+g.basis.x*1.3365
			t.quad("metal",p,q,q+U*h2,p+U*h1,LIGHT_SHELL,Rect2(0,0,1.336,6.073))
	# Tile seams follow the outline of the orange panel, including both bevels.
	for i in 26:
		var x := -17.541+i*1.603
		var h := 12.559-pow(x+7.09,2.)*.00697
		var y := 12.559-pow(x+8.693,2.)*.00697
		var p := m*Vector3(x,.142,.209)
		var q := p+m.basis.x*1.603
		var a := p+U*h
		var b := q+U*y
		if i<2:p+=m.basis.x*((2-i)*1.198)
		if i<1:q+=m.basis.x*1.198
		if i==25:q-=m.basis.x*1.246
		t.quad("cassette",p,q,b,a,sand,Rect2(0,0,1.603,h))
		rod(a,b,.055,Color("bb9558"),"enamel",7)
	var glass:=Color("669aba")
	for i in 14:
		var x:= -.225+1.482*i
		var h0:=7.477-x*x*.00772
		var h1:=7.477-pow(x+1.482,2.)*.00772
		var p:=m*Vector3(x,1.311,.313)
		var q:=m*Vector3(x+1.479,1.311,.313)
		t.quad("steel",p,q,q+U*h1,p+U*h0,glass,Rect2(0,0,1.482,h0))
		rod(p,p+U*h0,.041,ALU,"enamel",6)
		rod(p+U*h0,q+U*h1,.046,SLATE,"enamel",7)
		for j in 4:
			if j*1.606<h1:rod(p+U*(j*1.606),q+U*(j*1.606),.039,ALU,"enamel",6)
	var g:=pos(m,8.361,0,.413)
	flight(g,10.261,2.544,2,.157,Color("a49985"),false)
	doors(pos(g,0,.321,.103),5.804,3.349,5,ALU,.413,2.387)
	for s:int in [-1,1]:
		var p:=pos(g,4.608*s,.317,2.123)
		part(p,Vector3.ZERO,.523,3.411,.542,FRAME,"cassette")
		rect(p,.51,.51)
		entry_light(g,1.63*s,3.548,1.611)
	part(g,Vector3(0,3.673,1.082),9.874,.743,2.939,FRAME,"cassette")
	inscription(pos(m,-8.742,7.915,.278),"TENNIS",6.588,.722,GREEN)
	inscription(pos(m,-3.562,7.915,.278),"HALL",3.452,.722,RED)
	for s:int in [-1,1]:
		var p:=m*Vector3(-6.144+.641*s,9.359,.38)
		ball(p,Vector3(.746,.702,.164),GREEN if s<0 else RED,"enamel",18,m.basis)
		ring(p+m.basis.z*.101,m.basis.z,.528,.043,CHALK)
	var courts:=preload("res://game/sportsbank.gd").new(t,263)
	for center in [Vector2(-28.61,1484.41),Vector2(31.72,1413.22)]:
		var court:=Transform3D(Basis(U,-.903),t.gy(center.x,center.y)+U*.126)
		courts.tennis(court)
		for s:int in [-1,1]:
			var fence:=pos(court,0,0,s*9.101,PI if s==-1 else 0.)
			for k:int in [-1,1]:
				part(fence,Vector3(k*8.331,.339,.022),12.536,2.329,.039,Color("258577"),"paint")
			for x in [-13.,.6,13.]:
				var pole:=pos(fence,x,0,.339)
				rod(pole.origin-U*.279,pole.origin+U*7.254,.096,ZINC,"enamel",8,.069)
				for k:int in [-1,1]:
					var light := pos(pole,.341*k,7.014,0).rotated_local(R,-.785)
					part(light,Vector3.ZERO,.649,.427,.214,SLATE)
					part(light,Vector3(0,.039,-.128),.538,.339,.086,CHALK,"lamp")
				obstacle(pole.origin,.101,7)

func trading_rows(f:Transform3D) -> void:
	# Leave a through passage behind the delivery doors. The rows divide
	# around a central walking aisle between Krasnokamskaya and Gafiatullina.
	var palette:=[Color("407578"),Color("427486"),Color("b2574a"),Color("5a8b69"),Color("b67a46")]
	range_end=174
	var goods:=[]
	for i in 4:
		var col:Color=[Color("bc4326"),Color("ced677"),Color("f4b433"),Color("8ca056")][i]
		goods.append(t.shape(fruit_box.bind(col,i)))
	var trays:=[[],[],[],[]]
	for j in 4:
		for k in 9:
			if (k==4 and j!=2) or (k==0 and j==0) or (k==8 and j==3):continue
			var x:float=-22.74+5.364*k+.31*(j%2)
			var m:=pos(f,x,0,-38.7-12.148*j,PI if j%2==1 else 0.)
			m.origin.y=t.world.ground(m.origin.x,m.origin.z)
			rect(pos(m,0,0,-.157),4.821,3.98)
			var color:Color=palette[(k*3+j*2)%palette.size()]
			part(m,Vector3(0,-.59,-.613),4.8,3.194,3.082,Color("d4cdbd"),"metal")
			part(m,Vector3(0,-.041,-.658),4.813,.226,3.063,SLATE,"slate")
			var open:bool=(k+3*j)%7>1
			if open:
				display(pos(m,0,.701,.944),4.404,1.56,[0,3,7,6][(j+k)%4],3)
			else:
				part(m,Vector3(0,.134,.96),4.272,2.1,.072,ALU,"slate")
				part(m,Vector3(0,.144,1.),4.34,.067,.041,INK,"steel")
			for s:int in [-1,1]:
				part(m,Vector3(2.303*s,.038,1.026),.136,2.547,.136,color,"enamel")
				part(m,Vector3(2.328*s,.067,1.797),.048,2.341,.048,SLATE,"enamel")
				rod(m*Vector3(2.324*s,2.226,1.813),m*Vector3(2.324*s,1.918,.991),.026,SLATE,"steel",6)
				var e:=pos(m,0,2.881,-.063+s*1.217)
				var h:=e*Transform3D(Basis(R,.19*s),Vector3.ZERO)
				part(h,Vector3(0,-.147,0),5.215,.156,2.631,color,"metal")
				part(m,Vector3(0,2.417,-.061+2.435*s),5.21,.154,.086,color,"enamel")
			part(m,Vector3(0,2.771,-.05),5.263,.187,.178,ALU,"enamel")
			part(m,Vector3(0,2.314,.996),4.923,.18,.312,color,"enamel")
			if not open:continue
			part(m,Vector3(0,.032,1.377),4.254,.807,.871,color,"slate")
			part(m,Vector3(0,.835,1.396),4.269,.045,.882,COCOA,"wood")
			part(m,Vector3(0,2.331,1.529),1.864,.039,.096,CHALK,"lamp")
			if (j+k)%3==1:continue
			for i in 6:
				var tray:=pos(m,(i-2.5)*.654,.879,1.527)
				trays[(i/2+j+k)%4].append(tray)
	for i in 4:t.many(goods[i],trays[i],[],54.)
	for x in [-35.7,33.128]:
		for k in 4:
			var m:=pos(f,x,0,-16.2+k*8.859,(.5*PI if x<0 else -.5*PI))
			if x<0. and k<2:continue
			m.origin.y=t.world.ground(m.origin.x,m.origin.z)
			part(m,Vector3(0,-1.,-.66),7.83,3.782,4.9,Color("d7d4ca"),"metal")
			part(m,Vector3(0,2.725,-.168),8.149,.287,6.557,palette[(k+3)%5],"metal")
			part(m,Vector3(0,2.341,1.992),7.91,.413,.493,palette[(k+3)%5],"enamel")
			display(pos(m,-1.318,.54,1.801),4.376,1.581,k+2,3)
			doors(pos(m,2.293,.112,1.84),1.618,2.198,2,FRAME,.34,1.942)
			rect(pos(m,0,0,-.637),7.868,4.913)
	range_end=356

func fruit_box(color:Color,kind:int) -> void:
	var tr:=Transform3D.IDENTITY
	part(tr,Vector3(0,.016,0),.596,.102,.473,BRASS,"wood")
	for s:int in [-1,1]:
		part(tr,Vector3(0,.065,s*.235),.612,.089,.027,HONEY,"wood")
		part(tr,Vector3(s*.295,.059,0),.025,.134,.461,HONEY,"wood")
	for j in 4:
		for k in 5:
			var p:=Vector3((k-2.)*.104,.132+dice.randf()*.031,(j-1.5)*.099)
			var tint:=color.lightened(dice.randf()*.13)
			ball(p,Vector3(.056,.05 if kind<3 else .067,.055),tint,"enamel",6)
	for j in 4:
		var p:=Vector3(dice.randf_range(-.146,.146),.217,dice.randf_range(-.097,.097))
		ball(p,Vector3(.061,.053,.054),color,"enamel",6)
