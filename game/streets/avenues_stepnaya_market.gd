extends "res://game/streets/avenues_stepnaya_school.gd"
## Storefronts on the gables, the separate red kiosk at Lermontova
## and the two different heights of the building at Koshevogo 6A.

const ST_RED := Color("913837")
const ST_BLUE := Color("29478d")
const ST_GREEN := Color("2c5042")
const ST_FAWN := Color("d9c29d")
const ST_MILK := Color("e1dbcd")
const ST_IRON := Color("3c3836")


func store_design() -> void:
	finish="av_skin"
	base=.275
	storey=3.193
	plinth=Color("645a54")
	match site:
		"meat":
			wall_color=Color(ST_FAWN,.55)
			plinth=ST_GREEN
			base=.969
			storey=2.038
		"gem":
			finish="cassette"
			plinth=ST_BLUE
			wall_color=ST_MILK
			storey=2.701
		"kiosk":
			wall_color=Color("984c39")
			finish="brick"
			storey=2.676
		"S23a":
			wall_color=Color(ST_MILK,.55)
			storey=2.957


func short_shop_wall(f: Transform3D,w: float,side: int) -> void:
	# Two short balcony stacks over each shop. At the opposite end
	# of 3 the wall continues down to the basement.
	if site=="S3" and side==1:
		for k in floors:room(f,2.96,k,1.396)
		pipes(f,w)
		number(pos(f,-w*.5+.71,2.371,.136),true)
		return
	for s: float in [-1.,1.]:
		for k in range(1,floors):
			var tone:=SILL_MARKET
			var style:=0
			if site=="S3":
				if (k+roundi(s))%3!=1:tone=ST_BLUE
				if s>0. and k in [1,2]:
					style=2
					tone=Color("83796e")
				if s<0. and k==3:tone=Color("356875")
			elif side==1:
				if k==1 and s>0.:tone=Color("76393c")
				if k==3:
					tone=Color("868785")
					style=2
			elif k==1 or (k==floors-1 and s>0.):
				tone=Color("676b6a")
				style=2
			loggia(pos(f,s*1.656,base+k*storey,.016),3.268,tone,1.127,style)
	if side==3 and site=="S1":
		t.blocks.add(4,pos(f,-4.679,base+storey+.042,.242))
	elif side==3 and site=="S3":
		t.blocks.add(4,pos(f,-4.316,base+storey+.194,.226))
	if side==1:_builder_shop(f,w)


const SILL_MARKET := Color("d2cfc8")


func _builder_shop(f: Transform3D,w: float) -> void:
	var white:=Color("e1dcd6")
	part(f,Vector3(.0,-.36,.096),w+.124,3.717,.221,white,"plaster")
	part(f,Vector3(.0,3.238,.57),w+.396,.197,1.439,white,"metal")
	part(f,Vector3(.0,3.415,.56),w+.354,.115,1.427,ST_RED,"metal")
	part(f,Vector3(.0,3.408,1.23),w+.415,.198,.136,ST_RED,"enamel")
	var q:=pos(f,-1.756,.0,.194)
	for s: float in [-1.,1.]:
		window(pos(q,1.41*s,.625,.401,s*PI*.5),.882,2.494,1,1.825,FRAME)
	doors(pos(q,.0,.625,.866),2.777,2.528,3,FRAME,.714,1.982)
	rect(pos(q,.0,.0,.44),2.802,.862)
	flight(pos(q,.0,.0,.893),3.932,1.187,4,.157,Color("5b5550"))
	var rack:=pos(f,2.972,2.401,.291)
	part(rack,-U*.528,6.102,1.091,.152,Color("254277"),"enamel")
	letters("СТРОЙМАРКЕТ",pos(rack,0.,-.032,.096),5.641,.513,Color("d4b768"),.026)
	number(pos(f,-w*.5+.669,2.137,.234))
	var step:=pos(q,3.54,.0,1.696)
	part(step,Vector3(0.,-.81,.0),3.17,1.437,1.574,GRIT,"stone")
	t.add_deck(step,3.175,1.57,step.origin.y+.629)
	for y: float in [.756,1.514]:
		part(step,Vector3(.0,y,.699),3.163,.044,.065,ST_IRON,"steel")
	for i in 12:
		part(step,Vector3(-1.54+i*.279,.617,.695),.038,.947,.044,ST_IRON,"steel")


func store_elevation(f: Transform3D,w: float,side: int) -> void:
	# Rear walls of the two extensions touch the original masonry.
	if side==2 and site in ["meat","gem"]:return
	masonry(f,w)
	if site=="meat":
		plane(pos(f,0.,-.23,.121),w,1.164,Color(ST_GREEN,1.),"av_skin")
		part(f,Vector3(.0,height-.573,.161),w+.169,.537,.238,ST_GREEN,"metal")
		if side==0:_meat(f)
		elif side==1:
			for j in 2:
				window(pos(f,.693*(j*2-1),2.035,.175),1.103,.454,2,.0,ST_IRON)
		elif side==3:
			part(f,Vector3(-.698,.188,.161),1.044,2.308,.143,Color("5a4538"),"enamel")
			part(f,Vector3(-.971,1.186,.241),.043,.284,.071,IRON,"steel")
	elif site=="gem":
		part(f,Vector3(.0,2.738,.174),w+.18,.662,.293,ST_BLUE,"cassette")
		if side==0:_gem(f,w)
		elif side==3:
			for j in 2:window(pos(f,-.264+j*1.281,1.712,.016),.847,.648,1)
	elif site=="kiosk":
		if side==0:
			part(f,Vector3(2.314,.087,.089),3.107,2.702,.117,Color("717477"),"av_skin")
			part(f,Vector3(2.314,.161,.167),.043,2.52,.066,IRON,"steel")
			part(f,Vector3(1.303,.172,.158),1.024,2.05,.037,Color("67696d"),"metal")
		elif side==2:
			part(f,Vector3(.0,2.51,.118),w+.16,.778,.183,Color("347256"),"enamel")
			doors(pos(f,-3.04,.17,.041),1.343,2.26,2,FRAME)
			flight(pos(f,-3.04,.0,.065),2.04,.782,1,.166,GRIT,false)
			for j in 3:
				window(pos(f,-.562+j*2.091,.716,.036),1.683,1.649,2)
		elif side==1:
			part(f,Vector3(2.363,2.508,.138),3.677,.78,.228,Color("347256"),"enamel")
	elif site=="S23a":
		if side==0:_provisions(f)
		elif side==3:
			t.blocks.add(4,pos(f,3.279,2.179,.241))
			part(f,Vector3(.0,.08,.134),1.197,2.226,.074,MARBLE,"enamel")
			number(pos(f,4.223,2.229,.147),true)
		elif side==1:
			for j in 3:window(pos(f,-3.26+j*2.857,1.139,.048),1.738,1.362,2)
		var roof:=pos(f,.0,3.789,.068).rotated_local(R,-.49)
		part(roof,Vector3(.0,-.823,.312),w+.62,1.293,.141,Color(ST_RED,.55),"av_skin")
		part(roof,Vector3(.0,.437,.313),w+.62,.081,.217,ST_RED,"enamel")
		part(f,Vector3(.0,2.901,.76),w+1.492,.145,.263,ST_RED.darkened(.13),"enamel")


func _meat(f: Transform3D) -> void:
	for s: float in [-1.,1.]:
		var x:=s*1.347
		if s<0.:
			doors(pos(f,x,.117,.103),1.427,2.252,1,ST_IRON,1.143,1.971)
		else:
			part(f,Vector3(x,.122,.152),1.408,2.226,.083,ST_IRON,"enamel")
			part(f,Vector3(x-.527,.886,.217),.072,.246,.094,ZINC,"steel")
		flight(pos(f,x,.0,.18),1.728,.484,1,.119,GRIT,false)
		var print_:=pos(f,s*3.896,1.056,.148)
		part(print_,Vector3.ZERO,2.317,1.244,.086,ST_MILK,"enamel")
		part(print_,Vector3(.0,.058,.048),2.203,1.121,.03,Color("944e46"),"paint")
		# Distinct dark red and cream display panels, colour samples
		# only. The store photographs are not embedded textures.
		for i in 4:
			var p:=pos(print_,(i-1.42)*.425,.294+.267*(i%2),.079).rotated_local(B,.176*(i-2))
			part(p,Vector3.ZERO,.419,.415,.016,Color("b67762").lightened(.113*i),"paint")
	window(pos(f,0.,1.072,.184),.487,1.124,1)
	var awning:=pos(f,.0,2.996,.538).rotated_local(R,.27)
	part(awning,Vector3.ZERO,7.344,.097,1.177,Color(ST_GREEN,.81),"av_skin")
	var rack:=pos(f,.0,3.317,.277)
	part(rack,-U*.312,7.272,.638,.161,ST_GREEN,"enamel")
	inscription(pos(rack,0.,0.,.109),"МЯСНАЯ   ДОЛИНА",6.879,.393,Color("ad413b"))


func _gem(f: Transform3D,w: float) -> void:
	# Blue fascia bows up between two small tile emblems.
	for j in 17:
		var x:=(j-8)*w/17.
		var high:=.811*(1.-pow(absf(x)/(w*.5),2.))
		part(f,Vector3(x,2.731,.256),w/17.+.025,.687+high,.344,ST_BLUE,"cassette")
		if absf(x)<w*.286:
			var down:=.369+.491*absf(x)
			part(f,Vector3(x,2.799-down,.122),w/17.+.026,down,.195,ST_BLUE,"cassette")
	for s: float in [-1.,1.]:
		var x:=s*1.278
		part(f,Vector3(x,-.018,.107),1.693,2.824,.22,ST_BLUE,"cassette")
		doors(pos(f,x,.15,.226),1.43,2.392,2,FRAME,.168,2.105)
		flight(pos(f,x,.0,.24),1.875,.578,1,.156,GRIT,false)
		part(f,Vector3(s*5.133,2.989,.482),1.102,.702,.083,Color("4a84b5"),"enamel")
		var emblem:=pos(f,s*5.133,3.031,.536).rotated_local(B,PI*.25)
		part(emblem,-U*.206,.42,.421,.072,ST_MILK,"enamel")
	for j in 5:
		var x:=(j-2)*.936
		var rack:=pos(f,x,3.684-x*x*.083,.476)
		inscription(rack,"АЛМАЗ".substr(j,1),.746,.617,CHALK)
	entry_light(f,.0,2.736,.334)


func _provisions(f: Transform3D) -> void:
	var left:=pos(f,-3.436,.0,.169)
	doors(pos(left,0.,.471,.0),1.714,2.222,2,FRAME,.74,2.068)
	flight(left,2.665,.701,3,.157,Color("534d48"),false)
	window(pos(f,.342,.937,.073),1.878,1.66,2,.0,ST_RED)
	var q:=pos(f,4.383,.0,.739)
	part(q,Vector3(.0,-.219,-.399),3.331,3.236,.991,ST_MILK,"av_skin")
	rect(pos(q,.0,.0,-.369),3.314,.97)
	doors(pos(q,.0,.641,.144),1.656,2.289,2,ST_IRON,.219,2.118)
	for s: float in [-1.,1.]:
		window(pos(q,s*1.219,.738,.148),.667,1.972,1,1.328,ST_IRON)
	flight(pos(q,.0,.0,.241),2.478,1.165,4,.161,Color("435a46"))
	var hood:=pos(q,.0,3.674,.426).rotated_local(R,-.633)
	part(hood,-U*.708,3.493,1.413,.169,ST_MILK,"av_skin")
	part(q,Vector3(.0,3.021,.826),3.703,.419,.127,ST_MILK,"enamel")
	letters("П Р О Д У К Т Ы",pos(q,.0,3.183,.913),3.12,.188,Color("3a62a2"))
	part(q,Vector3(.0,3.483,.282),3.668,.089,1.013,ST_RED,"enamel")
	part(f,Vector3(-5.27,2.566,.124),2.133,.409,.097,Color("473432"),"enamel")
	letters("Бар",pos(f,-5.27,2.763,.184),.844,.201,CHALK)
	for x: float in [-1.937,2.376]:
		part(f,Vector3(x,.0,1.239),.489,.591,.466,Color("49756d"),"metal")
		part(f,Vector3(x,.588,1.239),.537,.036,.513,IRON,"enamel")
		rect(pos(f,x,0.,1.24),.484,.461)


func universal_wall(f: Transform3D,w: float,side: int) -> void:
	var ochre:=Color("d6bd8b")
	part(f,Vector3(.0,-1.763,-.129),w+.012,2.441,.278,GRIT,"stone")
	part(f,Vector3(.0,.664,-.113),w+.025,4.317,.239,Color(ochre,.55),"av_skin")
	part(f,Vector3(.0,4.748,.054),w+.624,.235,.273,SILL_MARKET,"enamel")
	if side==3:
		# South-facing entrance on Lermontova, both shops share a
		# single pitched roof. Keep the two distinct landings.
		var shop:=pos(f,8.871,.0,.0)
		var red:=Color("a6302c")
		part(shop,Vector3(.0,.578,.085),20.118,3.844,.229,ST_MILK,"cassette")
		for i in 7:
			window(pos(shop,-8.479+2.015*i,1.138,.216),1.878,1.858,2,1.368,FRAME)
		doors(pos(shop,6.517,.649,.178),3.638,2.806,4,FRAME,.253,2.313)
		flight(pos(shop,6.487,.0,.272),6.021,1.236,4,.163,GRIT)
		part(shop,Vector3(.0,3.176,.464),20.337,1.282,.708,red,"enamel")
		inscription(pos(shop,3.966,3.824,.846),"МАГНИТ",6.476,.873,CHALK)
		for m in 2:
			var a:=pos(shop,-.685,3.35,.86)
			part(a,Vector3(.0,.801*m,.0),.954,.075,.056,WHITE,"enamel")
			for s: float in [-1.,1.]:
				part(a,Vector3(s*.443,m*.421,.0),.068,.469,.056,WHITE,"enamel")
		# Two short stiles and a recessed chevron inside the open frame.
		var mark:=pos(shop,-.685,3.54,.901)
		for s: float in [-1.,1.]:
			part(mark,Vector3(s*.272,0.,.0),.097,.501,.049,WHITE,"enamel")
			var stem:=pos(mark,s*.133,.356,.0)
			stem.basis=stem.basis*Basis(B,s*.7)
			part(stem,Vector3(.0,-.172,.0),.098,.361,.048,WHITE,"enamel")
		var pub:=pos(f,-12.781,.0,.164)
		doors(pos(pub,.0,.315,.0),1.495,2.324,2,ST_IRON,.391,2.173)
		flight(pub,2.897,.831,2,.158,GRIT,false)
		part(pub,Vector3(.0,3.323,.119),5.632,1.014,.146,ST_IRON,"enamel")
		inscription(pos(pub,.0,3.848,.208),"ПИВЗАВОДЪ",4.896,.551,ST_MILK)
		var cover:=pos(pub,.0,3.151,.663).rotated_local(R,.347)
		part(cover,Vector3.ZERO,3.755,.128,1.478,ST_MILK,"av_skin")
		window(pos(f,-6.894,1.35,.042),3.617,1.731,3)
		var awning:=pos(f,-6.894,3.281,.719).rotated_local(R,.34)
		part(awning,Vector3.ZERO,5.808,.139,1.727,ST_MILK,"metal")
		t.blocks.add(4,pos(f,-2.588,2.716,.278))
		t.blocks.add(4,pos(f,-3.572,2.716,.263))
		canopy(pos(f,-2.964,1.532,.0),3.439,1.56,1.045,ST_MILK)
	elif w>20.:
		var x:=-w*.255
		part(f,Vector3(x,.122,.124),2.175,2.869,.117,Color("77746f"),"enamel")
		for j in 3:window(pos(f,-.071+j*2.543,2.632,.064),1.641,.789,2)
		t.blocks.add(4,pos(f,x+2.233,2.544,.289))


func store_roof() -> void:
	if t.restoring:return
	var f:=step_origin()
	if site=="O6a":
		# The rear wall runs over the shop roof. The lower part is
		# hidden by the adjoining volume, avoiding any coplanar faces.
		var main:=pos(f,-14.554,.0,4.48)
		part(main,Vector3(.0,height-.237,.0),101.294,.211,12.499,roof_color,"metal")
		var end:=pos(f,36.121,.0,4.48,PI*.5)
		part(end,Vector3(.0,.0,-.103),12.371,height,.217,wall_color,"brickw")
		for k in range(2,floors):
			for s: float in [-1.,1.]:room(end,2.102*s,k,1.45)
		for j in 6:vent(pos(main,16.56*(j-2.5),height,.0),.836,.64)
		hipped(pos(f,49.552,4.971,.0),31.891,39.934,2.748,Color("9d9e9c"))
		return
	var r: Array=house.rect
	part(f,Vector3(.0,height-.126,.0),r[2]+.129,.137,r[3]+.197,roof_color,"metal")
	if site=="meat" or site=="gem":
		var slope:=pos(f,.0,height+.026,.125).rotated_local(R,.083)
		part(slope,Vector3.ZERO,r[2]+.379,.097,r[3]+.485,Color(roof_color,.81),"av_skin")
	if site=="S23a":
		part(f,Vector3(.0,height-.066,.0),r[2]+.177,.456,r[3]+.249,ST_RED,"metal")
