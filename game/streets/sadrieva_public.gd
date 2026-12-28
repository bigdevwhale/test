extends "res://game/streets/sadrieva_terraces.gd"
## Storefronts by the east road, checked against both directions of view.
## The two layer cake roofs spring directly from the first cornice.
const STORES := {
	"KR3":["cac0a5","b7aa92","a7775d","d7d4cb",2.947,.755,"brickw",false],
	"SD7a":["eee9d9","e9d39f","8e8272","806656",3.167,.253],
	"SD21":["ede6cd","eeebdd","4d302a","7d4f38",1.451,1.023,"plaster",false],
	"SD58a":["b8a077","b89668","b8938a","9d5144",1.64,.72,"brickw",false],
	"SD24a":["e5dac4","d1c1a7","99735d","814239",2.756,1.006,"plaster",false],
	"SD44a":["deccac","d6c3a6","572823","a06b53",3.474,.712,"plaster",false],
	"GR14":["a15f40","c78962","67443b","9b4838",2.942,.876,"brickw",false],
}


func design() -> void:
	if STORES.has(site):set_design(STORES[site])
	else:super.design()


func cap() -> void:
	if not site in ["SD21","SD58a","SD24a"]:
		super.cap()
		return
	if t.restoring:return
	var r: Array=house.rect.duplicate()
	var short := site=="SD24a"
	var inset := .334 if short else .791
	r[2]-=2.*inset
	r[3]-=2.*inset
	var y := float(house.y)+height+(.72 if short else 2.647)
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],y,r[1]))
	part(f,Vector3(.0,-.041,.0),r[2]+.051,.083,r[3]+.042,roof_color,"metal")
	if site=="SD21":
		t.hip([r[0],r[1],3.71,3.54,r[4]],y+.034,SLATE)
	else:vent(pos(f,-.322*r[2],.0,.326),.631,.414)


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if not STORES.has(site):
		super.elevation(f,w,side,stairs,primary)
		return
	start_wall(f,w)
	if site=="KR3":
		pet_store(f,w,side)
		return
	if site=="SD7a":
		doctor(f,w,side,stairs)
		return
	if site in ["SD21","SD58a","SD24a"]:mansard(f,w,side)
	if side!=0:
		if side==2:
			var a := pos(f,.0,.0,.037)
			flight(a,1.923,1.024,4,base*.25,GRIT,false)
			doors(pos(a,.0,base,.037),1.272,2.117,2,COFFEE,1.801,1.943)
			canopy(pos(a,.0,base+2.271,.0),2.243,1.12,.396,roof_color)
			pipes(f,w)
		elif site=="GR14":
			part(f,Vector3(.0,height-.703,.263),w+1.184,.72,.731,Color(roof_color,.81),"av_skin")
			window(pos(f,.08,1.431,.052),1.654,1.288,2)
		elif site=="SD24a":
			part(f,Vector3(.0,base,.031),w,2.651,.11,Color(wall_color,.81),"av_skin")
		else:
			if side==1:t.blocks.add(4,pos(f,.395,2.252,.31))
			if site!="SD44a":
				for s: float in [-1.,1.]:
					window(pos(f,s*.28*w,base+.534,.048),1.393,1.561,2)
		return
	match site:
		"SD21":vita(f)
		"SD58a":izobilie(f)
		"SD24a":kedr(f)
		"SD44a":paired_counter(f,w)
		"GR14":farm_counter(f,w)


func pet_store(f: Transform3D,w: float,side: int) -> void:
	# The two projecting blue stacks are on the gable, not over the shop.
	if side==1 or side==3:
		if side==1:
			for k in range(1,floors):
				loggia(pos(f,-.184*w,base+k*storey,.057),3.12,Color("284477") if k!=3 else WHITE,1.062,0)
		for k in floors:room(f,.188*w,k,1.383)
		return
	if side==2:
		stair_rows(f,w,[-7.38,7.752])
		return
	var shop := pos(f,-6.57,.0,.041)
	flight(shop,3.26,1.18,3,.165,Color("995f50"),false)
	doors(pos(shop,.0,.497,.06),1.447,2.171,2,WHITE,.731,1.986)
	for s: float in [-1.,1.]:
		var station := pos(shop,s*1.393,.502,.06)
		window(station,1.237,2.143,1,1.461)
		for j in 3:
			part(station,Vector3(.0,.112+j*.321,.145),1.174,.178,.043,PINE,"enamel")
	var black := Color("24272b")
	part(shop,Vector3(.0,2.798,.214),6.026,.918,.493,black,"enamel")
	part(shop,Vector3(-5.154,2.796,.127),4.271,.915,.36,black,"enamel")
	part(shop,Vector3(-5.154,3.081,.315),4.015,.554,.061,WHITE,"enamel")
	letters("АПТЕКА",pos(shop,-5.151,3.365,.355),3.096,.399,Color("388459"),.039)
	letters("ЗОО",pos(shop,-1.521,3.321,.473),1.239,.402,Color("cc4544"),.043)
	letters("МАРКЕТ",pos(shop,.623,3.321,.473),2.991,.409,Color("3776b2"),.043)
	letters("ВСЁ ДЛЯ ПИТОМЦЕВ",pos(shop,.0,2.976,.475),3.589,.124,Color("a2b6ce"),.011)
	entry_light(shop,.0,2.746,.297)
	for i in 10:
		var x := (i-4.5)*(w-1.855)/10.
		if i in [3,7]:
			for k in range(1,floors):
				var color := balcony if k==1 else Color("8a8480")
				loggia(pos(f,x,base+k*storey,.051),3.18,color,1.014,2 if k==2 else 0)
			if i==7:room(f,x,0,1.927)
		else:
			for k in floors:
				if k==0 and i<6:continue
				room(f,x,k,1.326 if i%2 else 1.726)
	# A separate stairwell and shallow ochre portico on the right.
	bay_entrance(pos(f,-.018,.0,.115),1)
	street_plate(pos(f,1.896,2.423,.089),true)
	pipes(f,w,.451)


func doctor(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	part(f,Vector3(.0,base+2.*storey-.243,.063),w+.117,.219,.189,COPING)
	part(f,Vector3(.0,height-.417,.111),w+.31,.188,.258,wall_color)
	var teeth := int(w/.517)
	for j in teeth:part(f,Vector3(w*((j+.5)/teeth-.5),height-.529,.173),.251,.196,.243,COPING)
	if side==2:
		stair_rows(f,w,stairs)
		return
	if side!=0:
		for s: float in [-1.,1.]:
			for k in floors:frame_light(f,2.147*s,k,1.324,.846,1.613,true)
		return
	var q := pos(f,4.95,.0,.058)
	# Low mint-green surround, barred sash and a green fascia over the door.
	var green := Color("19724f")
	part(q,Vector3(.0,.214,.1),8.94,3.082,.192,Color("c3dfbc"))
	var door := pos(q,2.349,.0,.215)
	flight(door,2.184,1.099,2,.119,GRIT,false)
	doors(pos(door,.0,.244,.033),1.412,2.267,2,WHITE,.233,2.027)
	window(pos(q,-1.646,.876,.241),4.219,1.668,4,1.293)
	for i in 22:part(q,Vector3(-3.693+.196*i,.884,.433),.022,1.666,.026,DRAIN,"steel")
	part(q,Vector3(.0,2.657,.462),9.134,.861,.625,green,"enamel")
	letters("ДОКТОР",pos(q,-3.173,3.056,.798),2.411,.39,Color("e27b58"),.041)
	letters("ПИЛЮЛЬКИН",pos(q,-.451,3.061,.798),2.823,.381,WHITE,.042)
	letters("АПТЕКА",pos(q,2.818,3.061,.798),2.497,.382,WHITE,.042)
	entry_light(q,2.372,2.6,.572)
	for i in 16:
		var x := (i-7.5)*(w-.835)/16.
		if i in [2,8,13]:
			part(f,Vector3(x,3.645,.027),3.239,2.634,.078,band)
			part(f,Vector3(x,3.639,.134),3.319,.153,.215,COPING)
			var rail := pos(f,x,base+storey*2.,.041)
			part(rail,Vector3(.0,-.131,.498),1.837,.14,1.104,Color("c7b499"),"stone")
			part(rail,Vector3(0.,.937,.964),1.753,.059,.067,COFFEE,"metal")
			for j in 11:part(rail,Vector3((j-5)*.167,.0,.962),.029,.964,.033,COFFEE,"metal")
			for s: float in [-1.,1.]:
				part(rail,Vector3(s*.836,.928,.477),.042,.059,.973,COFFEE,"metal")
				part(rail,Vector3(s*.836,.042,.493),.032,.878,.034,COFFEE,"metal")
			doors(pos(rail,.0,.046,.026),1.249,2.284,2,WHITE,.432,1.913)
		else:frame_light(f,x,2,1.498,.711,1.477,true)
		frame_light(f,x,1,1.312,.571,1.74,true)
		if i not in [8,9,10]:frame_light(f,x,0,1.443,.932,1.517,true)
	street_plate(pos(f,10.513,2.227,.097))
	pipes(f,w,.536)


func mansard(f: Transform3D,w: float,side: int) -> void:
	var short := site=="SD24a"
	var rise := .72 if short else 2.647
	var inset := .334 if short else .791
	var a := f*Vector3(-.5*w-.263,height-.114,.263)
	var b := f*Vector3(.5*w+.263,height-.114,.263)
	var c := f*Vector3(.5*w-inset,height+rise,-inset)
	var d := f*Vector3(-.5*w+inset,height+rise,-inset)
	# Soft shingles on the pharmacy, sheet metal on the other two.
	var soft := site=="SD21"
	if soft and not t.mats.has("shingle"):
		t.wallmat("shingle","grey_roof_tiles_02",1.15,.201,.0,.95,.0,.45)
		t.mats["shingle"].set_shader_parameter("pattern",.42)
	t.quad("shingle" if soft else "metal",a,b,c,d,roof_color,Rect2(.0,.0,w,rise))
	part(f,Vector3(.0,height-.198,.175),w+.552,.098,.198,roof_color,"enamel")
	var n := maxi(2,floori(w/.255))
	if not soft:
		for j in range(1,n):rod(a.lerp(b,float(j)/n),d.lerp(c,float(j)/n),.019,roof_color.darkened(.161),"metal",5)
	if short or side%2==1:return
	var stations := [-3.894,.0,3.894] if site=="SD21" else [-6.243,-4.127,3.859,6.192]
	for x: float in stations:
		var q := pos(f,x,height+.43,-.141)
		part(q,Vector3(.0,-.087,-.269),1.773,1.838,.823,roof_color if site=="SD58a" else COPING,"metal")
		part(q,Vector3(.0,1.779,-.26),1.918,.102,1.015,roof_color,"enamel")
		window(pos(q,.0,.018,.17),1.485,1.618,2,.0)


func vita(f: Transform3D) -> void:
	var orange := Color("da7530")
	var green := Color("35794b")
	flight(f,2.597,1.596,6,.17,Color("be967c"))
	doors(pos(f,.0,1.024,.048),1.746,2.388,2,COCOA,.228,2.124)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.319,1.014,.381),.363,2.784,.898,green,"enamel")
		var t0 := f*Vector3(1.184*s,.018,1.564)
		rod(t0,t0+U*3.721,.053,green,"enamel",8)
		for j in 3:
			var q := pos(f,s*(2.361+j*1.507),1.338,.047)
			window(q,1.107,2.192,1,1.121)
			plane(pos(q,.0,.118,.176),.923,1.971,orange,"paint")
			var p := q*Vector3(.0,1.072,.191)
			rod(p,p+f.basis.z*.038,.452,WHITE,"enamel",16)
			for k in 2:part(q,Vector3(.0,.827+.214*k,.248),.563 if k else .324,.056,.018,Color("6295b3"))
	var awning := pos(f,.0,3.519,.0)
	gable(awning,3.117,1.978,.649,roof_color,orange)
	part(awning,Vector3(.0,-.157,1.963),3.181,.472,.09,orange,"enamel")
	letters("АПТЕКА",pos(awning,-.69,.06,2.025),1.259,.199,WHITE,.027)
	letters("ВИТА",pos(awning,.769,.057,2.025),.924,.217,WHITE,.028)
	part(awning,Vector3(.101,-.129,2.028),.174,.392,.023,green)
	part(awning,Vector3(.015,.003,2.036),.342,.133,.024,green)
	entry_light(awning,.0,-.186,.735)
	pipes(f,12.95,.148)


func izobilie(f: Transform3D) -> void:
	var green := Color("699335")
	var red := Color("99433f")
	var ivory := Color("e7ddc6")
	flight(f,6.161,1.608,4,.178,Color("998778"),false)
	doors(pos(f,.0,.711,.062),2.712,2.493,2,red,.397,2.044)
	part(f,Vector3(.0,3.048,.136),2.881,.454,.11,WHITE,"enamel")
	letters("МЫ ОТКРЫЛИСЬ",pos(f,.0,3.261,.216),2.422,.183,red,.027)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.794,.237,.592),.459,3.172,1.441,wall_color,"brickw")
		part(f,Vector3(s*1.788,3.297,.641),.546,.148,1.487,band,"stone")
		part(f,Vector3(s*1.792,.026,.598),.563,.694,1.457,plinth,"stone")
		var poster := pos(f,s*5.736,1.241,.131)
		part(poster,Vector3.ZERO,5.037,2.216,.198,COFFEE,"enamel")
		plane(pos(poster,.0,.096,.106),4.841,2.019,ivory,"paint")
		# Produce displays with shelves and coloured boxes behind the window.
		var colors := [Color("c29850"),Color("899958"),Color("b07954"),Color("aeaaa1"),Color("78a197")]
		for j in 9:
			for k in 2:
				var x := (j-4)*.477
				var hue: Color=colors[dice.randi()%5]
				part(poster,Vector3(x,.247+.723*k,.157),.358,dice.randf_range(.334,.659),.087,hue,"paint")
		plane(pos(poster,.0,1.765,.193),4.827,.322,red,"paint")
		var label := "ПРОДУКТЫ" if s<0. else "МОЛОЧНЫЕ ПРОДУКТЫ"
		letters(label,pos(poster,.0,1.921,.219),2.812,.183,WHITE,.029)
		part(f,Vector3(s*5.65,3.814,.089),7.214,.437,.193,green if s>0. else Color("b76234"),"enamel")
		var barrier := pos(f,s*5.689,.0,1.91)
		for u: float in [-1.,1.]:
			var p := barrier*Vector3(2.679*u,.012,.0)
			rod(p,p+U*.87,.045,red,"metal",7)
		part(barrier,Vector3(.0,.852,.0),5.427,.059,.061,red,"metal")
		t.rail(Town.v2(barrier*Vector3(-2.688,.0,.0)),Town.v2(barrier*Vector3(2.688,.0,.0)))
	gable(pos(f,.0,3.539,.0),5.091,2.247,.594,roof_color,COPING)
	part(f,Vector3(.0,4.217,.061),4.414,1.494,.614,green)
	gable(pos(f,.0,5.629,-.944),4.497,1.32,2.226,roof_color,green)
	gable(pos(f,.0,5.701,.269),2.031,.137,.992,COPING,Color("9db5bc"))
	part(f,Vector3(.0,4.772,.443),4.574,.78,.197,Color("6a4341"),"enamel")
	inscription(pos(f,.0,5.131,.559),"Изобилие",3.467,.591,Color("e9bebb"))
	entry_light(f,.0,3.336,1.26)
	pipes(f,18.55,.243)


func kedr(f: Transform3D) -> void:
	var ochre := Color("d4a948")
	flight(f,2.345,1.297,6,.169,Color("956548"))
	doors(pos(f,.0,1.016,.138),1.135,2.244,1,WHITE,.825,2.086)
	part(f,Vector3(.0,3.277,.46),1.909,.226,.947,CREAM)
	for s: float in [-1.,1.]:
		window(pos(f,s*1.635,1.277,.046),1.242,1.842,1,1.298,COFFEE)
		part(f,Vector3(s*.808,1.008,.417),.227,2.336,.938,band)
		var d := f*Vector3(s*2.347,.0,.812)
		rod(d-U*.619,d+U*3.173,.047,IRON,"metal",7)
		rod(d+U*2.687,d+U*2.768,.139,IRON,"metal",8)
		rod(d+U*2.746,d+U*3.092,.166,CHALK,"lamp",6)
		rod(d+U*3.086,d+U*3.171,.244,IRON,"metal",6)
		for j in 6:
			var x := PI*j/3.
			var off := f.basis.x*(.164*sin(x))+f.basis.z*(.164*cos(x))
			rod(d+off+U*2.726,d+off+U*3.099,.02,IRON,"metal",5)
	part(f,Vector3(.0,3.521,.392),2.019,1.611,.573,COCOA,"wood")
	part(f,Vector3(.0,3.683,.69),1.847,.293,.051,ochre,"enamel")
	letters("КЕДР",pos(f,.0,4.586,.707),1.851,.553,ochre,.083)
	letters("ПРОДУКТЫ",pos(f,.0,3.829,.727),1.202,.131,COCOA,.035)
	entry_light(f,.0,3.172,.475)


func paired_counter(f: Transform3D,w: float) -> void:
	var cream := Color("ddcead")
	var red := Color("9d3329")
	part(f,Vector3(.0,3.064,.146),w+.036,1.461,.369,cream)
	part(f,Vector3(.0,4.501,.211),w+.244,.09,.398,Color("b69f7c"),"enamel")
	for s: float in [-1.,1.]:
		var station := -1.032+s*3.994
		var wid := 5.969 if s<.0 else 6.728
		window(pos(f,station+.17,.743,.042),wid,2.586,6,1.737,Color("bdac96"))
		for j in 3:
			var section := pos(f,station+(j-1)*1.748,1.187,.209)
			plane(section,1.127,.514,Color("764f41"),"paint")
			plane(pos(section,.0,.314,.014),.786,.034,Color("c29d6f"),"paint")
	var q := pos(f,-.868,.0,.14)
	part(q,Vector3(.0,.0,.097),2.506,3.091,.434,cream)
	flight(q,2.936,1.166,2,.141,GRIT,false)
	doors(pos(q,.0,.288,.408),1.894,2.568,2,Color("dfd0b1"),.231,2.091)
	gable(pos(q,.0,2.903,.0),2.974,1.409,.346,Color("ad9478"),cream)
	part(f,Vector3(-5.511,3.374,.391),4.471,.76,.128,Color("422928"),"enamel")
	letters("Золотая КРУЖКА",pos(f,-5.514,3.742,.467),4.172,.329,Color("cfad64"),.035)
	letters("Красное",pos(f,4.257,3.763,.358),1.934,.342,red,.046)

	letters("&Белое",pos(f,5.981,3.763,.358),1.467,.341,WHITE,.045)
	part(f,Vector3(7.401,3.449,.392),.684,.614,.145,red,"enamel")
	letters("К&Б",pos(f,7.401,3.741,.479),.557,.224,WHITE,.034)
	entry_light(q,.0,2.817,.836)


func farm_counter(f: Transform3D,w: float) -> void:
	# The portal stands at the corner of the street, panorama of 25 May 2025.
	var q := pos(f,-2.1,.0,.195)
	part(f,Vector3(.0,height-.698,.41),w+1.084,.716,.938,Color(roof_color,.81),"av_skin")
	part(f,Vector3(.0,height-.812,.394),w+1.093,.138,1.016,COCOA,"wood")
	part(q,Vector3(.0,.824,.186),2.613,2.721,.981,COFFEE,"brickw")
	flight(q,2.451,1.711,5,.175,Color("897c6c"))
	doors(pos(q,.0,.881,.69),1.55,2.243,2,COCOA,.567,2.08)
	for s: float in [-1.,1.]:
		part(q,Vector3(1.09*s,.812,.867),.22,2.417,.431,band,"brickw")
		part(q,Vector3(1.085*s,3.068,.919),.333,.157,.451,COCOA)
		part(q,Vector3(1.081*s,.72,.872),.344,.154,.46,COCOA)
	part(q,Vector3(.0,3.166,.958),2.62,.34,.828,COCOA,"wood")
	for k in 7:
		# Low arch over the board.
		var rise := .27*sqrt(1.-pow((k-3)/3.6,2.))
		part(q,Vector3((k-3)*.374,3.5,.958),.38,rise,.8,COCOA.lightened(.08),"wood")
	letters("ЛАВКА ФЕРМЕРА",pos(q,.0,3.34,1.398),2.36,.176,Color("e5c290"),.034)
	window(pos(f,.72,1.38,.052),1.12,1.45,1)
	part(f,Vector3(2.575,.045,.166),1.582,3.233,.484,wall_color,"brickw")
	entry_light(q,.0,3.079,1.115)
