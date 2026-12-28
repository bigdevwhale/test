extends "res://game/shop_fittings.gd"
## Storefronts anchored to the survey footprints. Negative X is on the
## viewer's left when looking towards the facade.
func build() -> void:
	shaders(1994)
	for houses in [t.d.houses,t.world.city.houses]:
		for b in houses:
			if not b.has("stores"):continue
			for i in b.stores.size():
				var data: Array=b.stores[i]
				var f:=Transform3D(Basis(U,data[3]),Vector3(data[1],b.y,data[2]))
				var ground:Vector3=f*Vector3(0,0,1.9)
				f.origin.y=t.world.ground(ground.x,ground.z)
				f=pos(f,0,0,.19)
				match int(b.id):
					28994762:
						if not i:post(f)
						else:paper(f)
					28965737:aliya(f)
					28965738:milyash(f)
					28966405:alex(f)
					28999858:salon(f)
					88734664:hardware(f)
					28995659:insurance(f)
					28943651:vega(f)
					28943873:press(f)
					28937830:market(f)
					31127481:grocer(f)

func post(f:Transform3D) -> void:
	# The two entrances share the narrow end wall below a stack of loggias.
	part(f,Vector3(0,-.741,-.105),12.819,3.83,.208,Color("d2b88c"),"brickw")
	for s:int in [-1,1]:
		var m:=pos(f,s*3.101,0,0)
		flight(m,2.52,1.149,4,.147,PUTTY_STONE)
		var c:=CHALK if s>0 else Color("174434")
		part(m,Vector3(0,.558,.095),1.498,2.224,.215,SLATE)
		part(m,Vector3(0,.613,.194),1.259,2.144,.178,c,"enamel")
		part(m,Vector3(-.486,1.416,.298),.062,.378,.071,ZINC,"steel")
		var tray:=pos(m,s*1.272,1.418,.077)
		signboard(pos(tray,0,.431,.124),"25",.48,.317,BLUE,FRAME)
		for j in 3:part(tray,Vector3(0,.122*j,.122),.461,.079,.031,Color("a5937b"))
		var vase:=pos(m,s*1.521,.01,1.521)
		lathe(vase,[Vector2(.259,.0),Vector2(.392,.277),Vector2(.414,.399),Vector2(.362,.449),Vector2(.0,.449)],BLUE,"enamel",12)
		ball(vase.origin+U*.42,Vector3(.36,.142,.36),GREEN)
		obstacle(vase.origin,.394)
	display(pos(f,0,1.1,.056),1.999,1.452,5,3)
	bars(pos(f,0,1.1,.216),2.121,1.442)
	signboard(pos(f,3.129,2.978,.209),"ПОЧТА РОССИИ",3.39,.529,NAVY,FRAME)
	signboard(pos(f,-3.589,2.897,.22),"ПРЕССА",3.54,.497,GREEN,LEMON)
	part(f,Vector3(5.577,1.018,.132),.524,.664,.278,BLUE,"enamel")
	part(f,Vector3(5.577,1.495,.282),.41,.054,.024,INK)
	letters("ПОЧТА",pos(f,5.577,1.242,.288),.397,.081,CHALK,.01)
	# Vertical glazed loggias on the gable, distinctive brick quoins on the corner.
	for j in 4:
		for s:int in [-1,1]:
			var m:=pos(f,s*1.668,3.381+2.945*j,.47)
			var c:=Color("594737") if (j+s)%3 else FRAME
			part(m,Vector3.ZERO,3.305,1.046,.956,Color("bfbeba") if j%2 else WHITE_ALU,"metal")
			window(pos(m,0,1.065,.491),3.181,1.71,4,0.,c)
			part(m,Vector3(0,2.853,.0),3.374,.136,1.117,ALU,"metal")
			for s2:int in [-1,1]:part(m,Vector3(s2*1.602,1.037,0),.072,1.858,1.,c)
	for s:int in [-1,1]:
		for i in 16:part(f,Vector3(s*5.976,3.115+i*.773,-.132),.994,.119,.086,LAVA,"brick")
	ac(pos(f,4.96,2.538,.281))

const WHITE_ALU:=Color("eae8df")
func paper(f:Transform3D) -> void:
	var c:=Color("523531")
	part(f,Vector3(0,-.664,-.113),5.997,3.627,.328,Color("cfb898"),"brickw")
	part(f,Vector3(0,-.634,.064),6.137,1.641,.14,c,"plaster")
	booth(f,2.89,2.291,2.11,.062,c)
	doors(pos(f,0,.092,2.165),2.03,2.059,2,BLUE,.555,1.667)
	var roof:=f.rotated_local(R,-.063)
	part(roof,Vector3(0,2.211,1.301),3.321,.219,2.613,FRAME,"metal")
	signboard(pos(f,0,2.709,2.531),"КАНЦТОВАРЫ",3.621,.498,RED,FRAME)
	display(pos(f,2.09,1.113,.104),1.331,1.236,1,1)
	entry_light(f,0,2.266,2.377)

func aliya(f:Transform3D) -> void:
	part(f,Vector3(0,-.887,-.045),7.351,3.838,.309,Color("bebcbc"),"cassette")
	part(f,Vector3(0,-.636,.132),7.37,.871,.143,BURGUNDY,"metal")
	display(pos(f,-1.869,.849,.126),1.721,1.535,1,2)
	bars(pos(f,-1.869,.857,.264),1.845,1.501)
	var m:=pos(f,1.37,0,0)
	booth(m,2.613,2.74,1.379,.144,FRAME)
	flight(m,2.73,1.572,1,.144,LAVA,false)
	doors(pos(m,0,.145,1.432),2.399,2.528,2,FRAME,.593,1.856)
	pitched(pos(m,0,2.843,0),3.037,1.751,.389,BLUE,BLUE)
	signboard(pos(m,0,2.284,1.573),"АЛИЯ",2.316,.724,Color("6bb5c3"),LEMON,.93,.79)
	entry_light(m,0,2.728,1.53)

func milyash(f:Transform3D) -> void:
	part(f,Vector3(0,-1.,-.094),18.441,4.21,.246,CHALK,"plaster")
	for i in 6:
		part(f,Vector3(-8.98+i*3.591,-.828,.069),.168,4.083,.13,Color("c77e60"))
	for y in [-.27,.684,2.372,3.148]:
		part(f,Vector3(0,y,.102),18.44,.152,.151,Color("d18769"))
	var m:=pos(f,-5.785,0,.146)
	flight(m,3.21,1.465,2,.146,GRANITE,false)
	doors(pos(m,0,.292,.14),2.661,2.244,2,FRAME,.421,1.791)
	arch(pos(m,0,2.511,.141),2.988,1.491,Color("17574d"))
	for x in [-8.115,-1.945,1.66,5.238,8.018]:
		var w:=1.951 if absf(x)<7. else 1.191
		display(pos(f,x,.895,.164),w,1.391,3,2)
		bars(pos(f,x,.871,.253),w+.094,1.447)
	signboard(pos(f,1.533,2.867,.364),"МИЛЯШ",9.379,.944,Color("f6dc76"),RED,.68,.728)
	var badge:=pos(f,-2.36,2.844,.506)
	rod(badge.origin,badge.origin+badge.basis.z*.042,.391,GREEN,"enamel",18)
	letters("24",pos(badge,0,0,.063),.614,.374,LEMON)
	ac(pos(f,6.896,2.63,.379))

func alex(f:Transform3D) -> void:
	var m:=pos(f,-.147,0,.029)
	booth(m,3.376,2.8,2.616,.121,Color("aaaeb1"))
	flight(m,3.623,2.817,1,.139,GRANITE,false)
	part(m,Vector3(0,.041,2.643),3.359,2.838,.17,Color("d7d4cb"),"cassette")
	doors(pos(m,.363,.141,2.778),1.341,2.381,1,NAVY,.334,1.989)
	pitched(pos(m,0,2.841,.0),3.615,2.959,1.455,FRAME,FRAME)
	signboard(pos(m,-.997,1.623,2.791),"АЛЕКС",1.197,.637,BLUE,CHALK)
	signboard(pos(m,-1.776,1.634,1.35,-PI*.5),"ФОТО",1.624,.624,BLUE,CHALK)
	ac(pos(m,1.763,4.027,.158))

func salon(f:Transform3D) -> void:
	part(f,Vector3(0,-.888,.036),9.196,4.447,.198,Color("f5c066"),"plaster")
	part(f,Vector3(0,-.371,.148),9.223,.873,.134,LAVA,"stone")
	for x in [-4.33,1.457,4.408]:
		part(f,Vector3(x,.461,.127),.276,3.217,.184,CHALK)
	part(f,Vector3(0,3.274,.206),9.182,.216,.126,BURGUNDY)
	var m:=pos(f,-1.18,0,.175)
	flight(m,2.668,.863,1,.14,Color("66625a"),false)
	doors(pos(m,0,.141,.184),1.962,2.382,2,Color("493329"),.412,1.923)
	var roof:=m.translated_local(U*2.813).rotated_local(R,.213)
	part(roof,Vector3.ZERO,2.88,.095,3.41,SLATE,"metal")
	for s:int in [-1,1]:
		var p := m*Vector3(s*1.332,0,1.58)
		rod(p,p+U*2.538,.047,INK)
		ring(p+U*2.275-m.basis.z*.181,m.basis.x,.171,.021,INK)
		obstacle(p,.055)
	display(pos(f,2.891,.7,.229),2.343,2.023,6,2,SLATE,1.634)
	signboard(pos(f,-1.156,3.233,.316),"СТУДИЯ КРАСОТЫ",3.891,.687,NAVY,FRAME,.872,.421)

func hardware(f:Transform3D) -> void:
	part(f,Vector3(0,-1.,-.071),13.797,5.064,.314,Color("c9b297"),"cassette")
	part(f,Vector3(0,-.806,.136),13.867,1.465,.157,Color("864c3f"),"cassette")
	for x in [-5.633,.56,4.914]:
		display(pos(f,x,1.061,.193),1.793,1.702,5 if x<0 else 3,2,FRAME)
		bars(pos(f,x,1.092,.303),1.957,1.722)
	var door:=pos(f,2.526,0,.197)
	flight(door,3.319,.992,5,.159,Color("ad9481"))
	doors(pos(door,0,.801,.13),1.712,2.379,2,COCOA,.586,1.934)
	signboard(pos(door,0,3.497,.293),"СТРОЙКА",4.521,.858,CHALK,Color("cd9427"))
	door=pos(f,-3.22,0,.219)
	flight(door,3.13,1.522,5,.159,GRANITE,false)
	part(door,Vector3(-2.256,-.471,.686),1.531,1.267,1.39,GRANITE,"stone")
	t.add_deck(pos(door,-2.256,0,.686),1.531,1.383,door.origin.y+.795)
	doors(pos(door,0,.795,.026),1.654,2.262,2,BLUE,.66,1.834)
	ramp(pos(door,-2.262,.79,1.356),1.51,5.215,.793)
	arch(pos(door,0,3.05,.037),2.021,1.62,SLATE)
	signboard(pos(door,0,3.042,1.755),"ПОЧТА РОССИИ",3.378,.481,BLUE,FRAME)
	part(door,Vector3(1.411,1.271,.083),.518,.725,.302,BLUE)

func insurance(f:Transform3D) -> void:
	part(f,Vector3(0,-.96,.171),8.489,4.17,.617,Color("ccc2b2"),"cassette")
	flight(f,3.851,1.608,6,.137,Color("887d76"))
	for s:int in [-1,1]:
		var m:=pos(f,2.149*s,0,1.928)
		part(m,Vector3.ZERO,.121,3.174,.133,COCOA,"enamel")
		rect(m,.147,.152)
		display(pos(f,s*2.761,1.142,.497),1.746,1.467,7,2)
	doors(pos(f,0,.827,.527),2.481,2.155,3,SLATE,.371,1.767)
	part(f,Vector3(0,3.087,1.085),5.242,.326,2.399,BLUE,"metal")
	signboard(pos(f,0,3.105,2.38),"ЮГОРИЯ   СТРАХОВАНИЕ",5.342,.556,BLUE,FRAME,.845,.492)
	entry_light(f,0,3.021,1.653)

func vega(f:Transform3D) -> void:
	part(f,Vector3(0,-.671,-.067),10.882,4.746,.258,Color("eae0ca"),"plaster")
	var door:=pos(f,2.629,0,.105)
	flight(door,1.945,.768,3,.146,COCOA)
	doors(pos(door,0,.446,.113),1.438,2.287,1,COCOA,.908,1.879)
	arch(pos(door,0,2.783,0),1.972,1.672,SLATE)
	for x in [-3.884,-.657]:
		display(pos(f,x,1.35,.147),1.893,1.58,2,2)
		bars(pos(f,x,1.36,.259),2.056,1.62)
	signboard(pos(f,-2.45,3.51,.294),"ВЕГА",5.287,.822,CREAM,NAVY,.66,.725)
	var side:=pos(f,-5.631,0,-2.744,-PI*.5)
	signboard(pos(side,0,3.51,.349),"ВЕГА",4.204,.813,CREAM,NAVY,.75,.739)
	display(pos(side,.983,.673,.253),2.384,2.261,2,2,BLUE)
	ac(pos(f,4.674,3.21,.298))

func press(f:Transform3D) -> void:
	# Two storeys, limestone base, pink render and a recessed white vestibule.
	part(f,Vector3(2.187,-.976,-.011),23.743,4.941,.267,Color("c4a463"),"cassette")
	for x in [-7.87,-4.891,4.643,7.743,11.132]:
		display(pos(f,x,1.192,.171),1.405,1.797,7,2,FRAME,1.331)
	part(f,Vector3(0,.15,.123),5.512,3.145,.211,FRAME)
	booth(f,4.848,2.874,2.24,.249,FRAME)
	flight(f,5.15,2.318,2,.146,GRANITE,false)
	doors(pos(f,0,.293,2.267),4.604,2.571,5,FRAME,.559,2.082)
	pitched(pos(f,0,2.982,0),5.406,2.635,1.363,BLUE,CHALK)
	entry_light(f,0,2.822,2.454)
	# No signboards on this front in the street panorama of May 2025.

func market(f:Transform3D) -> void:
	part(f,Vector3(0,-.921,-.051),15.908,4.955,.498,WHITE_ALU,"cassette")
	part(f,Vector3(0,-.526,.195),15.898,.887,.148,Color("777672"),"stone")
	for x in [-6.251,-3.465,3.465,6.251]:
		display(pos(f,x,.511,.241),2.611,2.346,4 if x<0 and x>-5 else (0 if x<-5 else (3 if x<5 else 1)),3,SLATE,1.916)
	flight(f,4.117,1.62,2,.149,Color("9e988b"),false)
	doors(pos(f,0,.293,.289),3.93,2.692,4,SLATE,.371,2.2)
	part(f,Vector3(0,2.988,.886),5.369,.196,2.024,RED)
	signboard(pos(f,0,3.505,.369),"МАГНИТ",15.954,1.017,RED,FRAME,.367,.768)
	entry_light(f,0,2.931,1.291)

func grocer(f:Transform3D) -> void:
	part(f,Vector3(0,-1.,.139),9.217,4.266,.466,Color("e6af79"),"plaster")
	for i in [-2.939,.027]:display(pos(f,i,1.02,.446),1.882,1.619,3,2)
	flight(pos(f,2.864,0,0),2.781,.833,3,.141,PUTTY_STONE)
	doors(pos(f,2.864,.423,.433),1.423,2.377,2,COCOA,.47,1.943)
	signboard(pos(f,-.847,3.052,.737),"РУСАЛКА",4.453,.576,CHALK,RED)
	arch(pos(f,2.855,2.796,.413),2.06,1.617,Color("744f48"))
