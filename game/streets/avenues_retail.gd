extends "res://game/streets/avenues_base.gd"
## Separate retail buildings and the low link between Lenina 26 and 28.
const CEDAR := Color("754434")
const CARMINE := Color("aa322e")
const GREEN := Color("397035")
const EMERALD := Color("158353")
const MIDNIGHT := Color("1b2028")
const ROYAL := Color("27518f")
const FACADE := Color("e4e6df")
const LIGHT_STONE := Color("b0a399")


func design() -> void:
	finish = "cassette"
	pitched = false
	match site:
		"L7":
			# Two full storeys below the habitable mansard.
			floors=2
			storey=3.24
			base=.317
			wall_color=FACADE
			finish="av_skin"
			plinth=Color("645344")
		"L26court":
			storey=3.681
			base=.697
			wall_color=Color("d9c198")
			plinth=Color("6d463c")
		"L29a":
			storey=3.16
			base=.749
			plinth=Color("838079")
			finish="brickw"
			wall_color=Color("d5cebf")
		"V11a":
			storey=4.048
			base=.377
			plinth=Color("343330")
			wall_color=Color("66686b")
		"V16a":
			storey=3.077
			base=.242
			finish="plaster"
			wall_color=Color("deb980")
			plinth=Color("796454")
		"D14a":
			storey=3.355
			base=.477
			finish="brick"
			wall_color=Color("cba468")
			plinth=Color("814735")


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	masonry(f,w)
	if w<3.2:return
	match site:
		"L7":insurance(f,w,side,stairs,primary)
		"L26court":energy(f,w,side)
		"L29a":kam_bank(f,w,side)
		"V11a":boutique(f,w,side)
		"V16a":grocery(f,w,side)
		"D14a":courtyard(f,w,side,primary)


func cap() -> void:
	if t.restoring:return
	if site=="L29a":
		ridge()
	elif site in ["L7","D14a"]:
		mansard(2.404 if site=="L7" else 2.891)
	else:
		super.cap()


func mansard(rise: float) -> void:
	# Two pitches follow the actual returns. The shallow summit is inset
	# from the outside wall. At reflex corners the same mitre works inwards.
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	var n := footprint.size()
	for i in n:
		var a := footprint[i]
		var first := (a-footprint[(i-1+n)%n]).normalized()
		var second := (footprint[(i+1)%n]-a).normalized()
		var out := (first+second).rotated(PI*.5)/maxf(.41,1.+first.dot(second))
		outer.append(a+out*.366)
		inner.append(a-out*.923)
	var y := float(house.y)+height
	for i in n:
		var j := (i+1)%n
		var a := Vector3(outer[i].x,y,outer[i].y)
		var b := Vector3(outer[j].x,y,outer[j].y)
		var c := Vector3(inner[j].x,y+rise,inner[j].y)
		var d := Vector3(inner[i].x,y+rise,inner[i].y)
		t.quad("metal",a,b,c,d,roof_color,Rect2(0.,0.,a.distance_to(b),d.distance_to(a)))
		rod(a,d,.049,roof_color.darkened(.176),"enamel",6)
		rod(c,d,.043,roof_color.darkened(.116),"enamel",6)
		var wall_a := Vector3(footprint[i].x,y,footprint[i].y)
		var wall_b := Vector3(footprint[j].x,y,footprint[j].y)
		t.quad("paint",wall_a,wall_b,b,a,COPING,Rect2(0,0,a.distance_to(b),.47))
	var save := footprint
	footprint=inner
	horizontal(y+rise,roof_color.darkened(.063))
	footprint=save


func ridge() -> void:
	var r: Array=house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],float(house.y)+height,r[1]))
	var w := .5*float(r[2])+.385
	var d := .5*float(r[3])+.428
	var rise := 2.54
	for s: float in [-1.,1.]:
		var a := f*Vector3(-s*w,0.,s*d)
		var b := f*Vector3(s*w,0.,s*d)
		var c := f*Vector3(s*w,rise,.0)
		var e := f*Vector3(-s*w,rise,.0)
		t.quad("metal",a,b,c,e,roof_color,Rect2(0,0,2.*w,5.87))
		b=f*Vector3(s*(w-.327),0.,s*d)
		c=f*Vector3(s*(w-.327),rise,0.)
		var g := f*Vector3(s*(w-.327),0.,-s*d)
		t.quad("brickw",b,g,c,c,wall_color,Rect2(0,0,2.*d,rise))
		rod(c,b,.052,roof_color,"enamel",6)
		rod(c,g,.052,roof_color,"enamel",6)
	rod(f*Vector3(-w,rise,.0),f*Vector3(w,rise,.0),.081,roof_color,"enamel",7)
	part(f,Vector3(0.,-.016,.0),w*2.,.026,d*2.,COPING)


func towerlet(f: Transform3D,w: float) -> void:
	var h := height+1.762
	var depth := .811
	part(f,Vector3(0.,base,.298),w,h-base,.973,FACADE,"av_skin")
	for i in 3:
		window(pos(f,0.,base+i*2.824+.576,.791),w-.769,1.622,3)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w*.5-.174),base,.832),.309,h-base,.218,ROYAL,"av_skin")
		part(f,Vector3(s*(w*.5-.07),base,.389),.102,h-base,depth,ROYAL,"av_skin")
	gable(pos(f,0.,h,-1.167),w+.072,2.184,.892,roof_color,FACADE)


func insurance(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	plane(pos(f,0.,base+storey+.083,.016),w,storey+.211,ROYAL,"av_skin")
	if side in [1,3]:
		towerlet(pos(f,0.,0.,.019),3.619)
		return
	if side==2:
		var n := maxi(2,roundi(w/3.431))
		for x_: float in stairs:stair(pos(f,x_,0.,.074))
		for j in n:
			var x := ((j+.5)/n-.5)*(w-1.42)
			var near := false
			for x_: float in stairs:near = near or absf(x-x_)<1.967
			if not near:window(pos(f,x,base+.769,.037),1.81,1.717,2)
			window(pos(f,x,base+storey+.683,.037),1.816,1.782,2)
		pipes(f,w)
		return
	var steps := 3 if primary else 2
	var span := (w-4.1)/steps
	for i in steps:
		var x := ((i+.5)-.5*steps)*span
		# The bay lining is white, the setbacks and vertical seams are blue.
		var bx := pos(f,x,.0,.118)
		if not primary:bx=pos(f,-4.47 if i==0 else .263,.0,.172)
		var width := minf(3.479,span-.495)
		part(bx,Vector3(0.,base,.07),width,storey*2.+.245,.294,FACADE,"av_skin")
		for k in 2:
			window(pos(bx,0.,base+.741+k*storey,.226),2.154,1.624,3)
		part(bx,Vector3(0.,height-.277,-.227),width,.426,1.023,FACADE,"av_skin")
		var dormer := pos(bx,0.,height+.152,-.227)
		# Round-headed dormers, panorama of May 2025.
		part(dormer,Vector3(0.,0.,-.283),1.673,.8,1.126,FACADE,"av_skin")
		rod(dormer*Vector3(0.,.8,-.95),dormer*Vector3(0.,.8,.28),.8365,FACADE,"enamel",28)
		rod(dormer*Vector3(0.,.8,.27),dormer*Vector3(0.,.8,.294),.62,Color("4d5d68"),"enamel",24)
		window(pos(dormer,0.,.16,.297),1.3,.7,2)
	if primary:
		towerlet(pos(f,-w*.5+1.819,.0,.037),3.456)
		towerlet(pos(f,w*.5-1.839,.0,.037),3.473)
		number(pos(f,-w*.5+4.836,2.981,.213),true)
	else:
		towerlet(pos(f,-w*.5+1.846,.0,.037),3.371)
		towerlet(pos(f,6.13,.0,.026),4.531)
		var entry := pos(f,6.13,0.,.024)
		part(entry,Vector3(0.,.0,.467),4.592,2.991,1.293,WHITE,"av_skin")
		rect(pos(entry,0.,0.,.557),4.58,1.119)
		doors(pos(entry,0.,.467,1.151),2.562,2.347,2,WHITE,.683,1.948)
		for s: float in [-1.,1.]:
			window(pos(entry,s*1.791,.986,1.135),.729,1.694,1)
			window(pos(entry,s*2.281,.986,.546,s*PI*.5),.917,1.711,1)
		flight(pos(entry,0.,0.,1.128),3.231,.737,3,.156,Color("a9867b"))
		var lean := pos(entry,0.,3.481,.779).rotated_local(R,.526)
		part(lean,Vector3.ZERO,5.014,.135,2.177,roof_color,"metal")
		part(entry,Vector3(0.,3.396,1.389),4.511,1.073,.143,WHITE,"enamel")
		letters("СТРАХОВАЯ КОМПАНИЯ",pos(entry,0.,4.226,1.491),3.975,.185,Color("25384f"),.024)
		inscription(pos(entry,0.,3.777,1.507),"Чулпан",2.739,.524,Color("288eb1"))
		letters("ЛЕНИНОГОРСКИЙ ФИЛИАЛ",pos(entry,0.,2.893,1.174),3.457,.158,ROYAL,.021)
		entry_light(entry,0.,2.932,1.41)
		t.blocks.add(4,pos(f,3.081,base+storey+.954,.221))


func energy(f: Transform3D,w: float,side: int) -> void:
	if side in [1,3]:return
	part(f,Vector3(0.,height-.469,.059),w,.461,.179,CEDAR,"metal")
	if side==2:
		for j in 4:window(pos(f,(j-1.5)*3.277,1.31,.062),1.69,1.66,2)
		return
	for x: float in [-6.063,-2.698,.671]:
		var a := pos(f,x,1.386,.053)
		window(a,2.25,1.691,2)
		for j in 12:
			part(a,Vector3((j-5.5)*.186,0.,.179),.021,1.68,.041,IRON,"enamel")
	var red := Color("bd3727")
	part(f,Vector3(-3.763,3.543,.176),7.723,.567,.178,red,"enamel")
	inscription(pos(f,-3.699,3.833,.312),"ТАТЭНЕРГОСБЫТ",6.002,.316,WHITE)
	var a := pos(f,4.31,0.,.104)
	part(a,Vector3(0.,.272,.271),3.548,2.93,.918,CEDAR,"wood")
	rect(pos(a,0.,0.,.393),3.511,.82)
	doors(pos(a,0.,.603,.766),1.913,2.396,2,Color("674339"),.479,2.017)
	flight(pos(a,0.,0.,.81),2.79,1.241,4,.151,GRIT,false)
	ramp(pos(a,-1.388,0.,1.47,-PI*.5),1.319,5.893,.605)
	var roof := pos(a,-.603,3.444,1.27).rotated_local(R,.156)
	part(roof,Vector3.ZERO,6.531,.142,2.688,CEDAR,"metal")
	for s: float in [-1.,1.]:
		var p := a*Vector3(2.94*s-.573,0.,2.401)
		rod(p-U*.12,p+U*3.305,.047,BASE,"steel",7)
		part(a,Vector3(s*1.41,1.224,.778),.597,1.581,.049,Color("4a3830"),"enamel")
	entry_light(a,0.,3.194,1.751)


func kam_bank(f: Transform3D,w: float,side: int) -> void:
	var red := Color("a64939")
	var blue := Color("205882")
	var roof := Color("a33337")
	if side in [1,3]:
		pipes(f,w)
		return
	if side==2:
		for i in 4:window(pos(f,(i-1.5)*3.692,1.283,.048),1.611,1.792,2)
		doors(pos(f,0.,.273,.055),1.511,2.458,2,ALU)
		return
	# Pale sand-lime brick with red diamond inlays and a separate green
	# service shutter. The crest on the sign is replaced by type only.
	for x: float in [-8.753,-5.514,-3.158,-1.551,1.55,4.361,7.143,8.656]:
		for i in 5:
			var tile := pos(f,x,base+.433+i*.544,.026)
			tile.basis = tile.basis*Basis(B,PI*.25)
			part(tile,Vector3(0.,-.154,.0),.307,.307,.062,red,"brick")
	part(f,Vector3(-7.186,.0,.051),2.113,2.672,.116,Color("284642"),"metal")
	part(f,Vector3(-7.173,.03,.119),.031,2.481,.05,IRON,"enamel")
	for x: float in [-4.308,-2.341,2.796,5.781]:
		var a := pos(f,x,1.148,.031)
		window(a,1.12,1.85,2,1.279)
		for j in 7:part(a,Vector3((j-3)*.153,0.,.173),.018,1.837,.029,IRON,"enamel")
		for y in [.123,.916,1.63]:part(a,Vector3(0.,y,.172),1.124,.024,.034,IRON,"enamel")
		part(a,Vector3(0.,1.922,.097),1.283,.146,.179,red,"brick")
		part(a,Vector3(0.,-.224,.058),.73,.112,.138,red,"brick")
	var entry := pos(f,0.,0.,.09)
	doors(pos(entry,0.,.665,.027),1.285,2.309,1,WHITE,.318,2.036)
	flight(entry,2.207,1.174,5,.134,Color("8d8a85"))
	for s: float in [-1.,1.]:
		part(entry,Vector3(s*1.248,.0,1.362),.136,3.412,.128,blue,"enamel")
		part(entry,Vector3(s*.977,1.339,.137),.447,.641,.106,blue,"enamel")
	gable(pos(entry,0.,3.304,-.18),3.611,2.36,.786,roof,CEDAR)
	part(entry,Vector3(0.,3.116,2.173),3.493,.568,.149,EMERALD,"enamel")
	inscription(pos(entry,0.,3.395,2.305),"КАМКОМБАНК",3.119,.284,WHITE)
	t.blocks.add(4,pos(f,-3.797,3.221,.231))
	entry_light(entry,0.,3.131,1.163)


func mirror_wall(f: Transform3D,w: float,columns: int) -> void:
	var h := 6.29
	var span := w/columns
	var join := 1.258
	part(f,Vector3.ZERO,w,h,.142,Color("34434b"),"enamel")
	for i in columns:
		for j in 5:
			var pane_ := pos(f,((i+.5)/columns-.5)*w,j*join,.091)
			display_glass(pane_,span,join,true)
	for j in 6:
		part(f,Vector3(0.,j*join-.034,.134),w+.072,.067,.11,MIDNIGHT,"enamel")
	for i in columns+1:
		part(f,Vector3((float(i)/columns-.5)*w,.0,.129),.067,h,.121,MIDNIGHT,"enamel")


func boutique(f: Transform3D,w: float,side: int) -> void:
	var charcoal := Color("1e2026")
	part(f,Vector3(0.,height-.217,.081),w+.248,.237,.271,charcoal,"enamel")
	if side==0:
		var width := w*.654
		var x := .5*(w-width)-.162
		mirror_wall(pos(f,x,.477,.121),width,4)
		part(f,Vector3(x,7.35,.258),width+.501,1.26,.536,charcoal,"enamel")
		inscription(pos(f,w*.292,8.013,.594),"MODNO",5.041,.587,WHITE)
		var a := pos(f,-w*.5+2.663,.717,.119)
		part(a,Vector3.ZERO,3.132,5.543,.126,Color("272733"),"enamel")
		# A commemorative nine on the temporary May banner seen in the
		# panorama. Its wreath and star are separate geometry.
		var crest := a*Vector3(0.,3.912,.173)
		for j in 5:
			var star := pos(a,0.,3.914,.114)
			star.basis = star.basis*Basis(B,j*TAU/5.)
			var left := star*Vector3(-.292,.162,.061)
			var right := star*Vector3(.292,.162,.061)
			var tip := star*Vector3(0.,1.018,.062)
			t.quad("enamel",left,right,tip,tip,MORTAR,Rect2(0,0,.643,.919))
		ring(crest,a.basis.z,.974,.03,Color("94766a"),"enamel",24,6)
		letters("9",pos(a,0.,2.233,.178),.609,.829,WHITE,.021)
		letters("МАЯ",pos(a,0.,1.512,.178),.895,.276,CREAM,.017)
		letters("ЗА ПОБЕДУ",pos(a,0.,.749,.171),2.216,.303,WHITE,.022)
		number(pos(f,w*.5-1.131,2.824,.366),true)
	elif side==3:
		mirror_wall(pos(f,-.381,.477,.112),w-.98,4)
		var entry := pos(f,-1.621,0.,.442)
		part(entry,Vector3(0.,.0,.046),2.856,3.252,.339,charcoal,"enamel")
		doors(pos(entry,0.,.38,.276),2.372,2.604,2,ALU,.229,2.129)
		flight(pos(entry,0.,.0,.328),3.146,1.161,3,.128,ASH)
		part(entry,Vector3(0.,3.1,.677),3.654,.093,1.574,charcoal,"enamel")
		inscription(pos(entry,0.,3.659,.141),"MODNO",2.717,.342,WHITE)
		entry_light(entry,0.,3.057,1.23)
	elif side==2:
		doors(pos(f,1.231,.319,.047),1.812,2.513,2,ALU)
		for i in 3:t.blocks.add(4,pos(f,(i-1.5)*2.165,5.51,.19))


func grocery(f: Transform3D,w: float,side: int) -> void:
	part(f,Vector3(0.,height-.418,.117),w+.365,.282,.294,CREAM)
	if side==0:
		for x_: float in [-2.143,.07,2.29]:
			window(pos(f,x_,base+storey+.858,.036),1.329,1.414,2)
		doors(pos(f,.134,.137,.033),1.604,2.252,2,COCOA,1.419,2.091)
		flight(pos(f,.134,0.,.128),1.91,.537,1,.142,GRIT,false)
		part(f,Vector3(.134,2.488,.233),2.063,.093,.611,CREAM,"enamel")
		window(pos(f,2.26,1.687,.061),.871,.634,1)
		var red := Color("a73727")
		inscription(pos(f,-1.22,3.463,.181),"ИЗОБИЛИЕ",3.917,.421,red)
		var q := pos(f,2.936,.0,.172)
		pipe([q*Vector3(.0,.32,.0),q*Vector3(.0,2.513,.0),q*Vector3(-1.36,2.513,.0),
				q*Vector3(-1.36,.753,.0),q*Vector3(-1.716,.753,.0)],.034,Color("ce9d5a"),"enamel",7)
		number(pos(f,1.371,2.814,.111))
	elif side==3:
		for j in 4:
			var x := (j-1.5)*3.374
			window(pos(f,x,base+storey+.858,.056),1.533,1.464,2)
		window(pos(f,-2.316,.853,.051),2.12,1.517,2)
		doors(pos(f,1.756,.16,.072),1.337,2.277,1,CEDAR)
	elif side==1:
		for j in 4:window(pos(f,(j-1.5)*3.484,base+storey+.878,.046),1.362,1.415,2)


func courtyard(f: Transform3D,w: float,side: int,primary: bool) -> void:
	part(f,Vector3(0.,height-.19,.06),w+.19,.146,.181,Color("d4a774"),"brick")
	if side==0 and primary:
		var a := pos(f,-.62,0.,.097)
		doors(pos(a,0.,.439,.172),2.715,2.614,2,WHITE,.344)
		flight(a,4.922,1.827,3,.147,Color("8c7460"),false)
		# Black, barrel-vaulted entrance canopy with repeated steel hoops.
		var span := 2.189
		for i in 5:
			var hoop := pos(a,0.,3.055,.052+i*.642)
			arch(hoop,span,1.223,.044,IRON,"enamel")
			if i in [0,4]:
				for s: float in [-1.,1.]:
					part(hoop,Vector3(s*span,-2.612,.0),.091,2.653,.086,IRON,"enamel")
		for i in 16:
			var u := i*PI/16.
			var v := (i+1)*PI/16.
			var b := a*Vector3(span*cos(u),3.055+1.223*sin(u),2.648)
			var c := a*Vector3(span*cos(v),3.055+1.223*sin(v),2.648)
			var back := a.basis.z*2.674
			t.quad("metal",b,c,c-back,b-back,Color("6d4f3d"),Rect2(0.,0.,b.distance_to(c),2.674))
			if i%2==0:rod(b,b-back,.026,IRON,"enamel",6)
		for s: float in [-1.,1.]:
			var x := s*3.645
			window(pos(f,x,1.167,.077),2.05,1.747,2)
			part(f,Vector3(x,1.95,.219),2.174,1.142,.092,FACADE,"av_skin")
		window(pos(f,3.656,base+storey+.822,.085),2.181,1.543,3)
		var sign := pos(f,-3.667,4.165,.143)
		part(sign,Vector3.ZERO,2.048,2.194,.164,CREAM)
		for j in 5:
			var hue: Color = [CARMINE,HONEY,GREEN,Color("4381ab"),ROYAL][j]
			arch(pos(sign,0.,.936,.113),.896-.128*j,.893-.129*j,.074,hue)
		number(pos(f,w*.5-.941,3.71,.176))
		entry_light(a,0.,2.926,1.215)
	elif side==0:
		part(f,Vector3(2.103,.0,.071),2.061,2.367,.157,CEDAR,"metal")
		window(pos(f,-.781,base+storey+.83,.086),1.735,1.571,2)
	elif side!=3:
		var n := maxi(2,floori(w/4.147))
		for j in n:
			for k in 2:
				window(pos(f,((j+.5)/n-.5)*w,base+k*storey+.838,.064),1.52,1.542,2)
