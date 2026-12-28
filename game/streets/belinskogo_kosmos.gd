extends "res://game/streets/belinskogo_utt.gd"
## Krupskoy, 13 and 15. The classical portico and the rebuilt cinema
## share a wall. The two entrances are on different levels.

const KOS_WHITE := Color("dddcd5")
const KOS_RIB := Color("d4d4d0")
const KOS_SHADE := Color("32373b")
const KOS_ALU := Color("777e83")
const KOS_GREY := Color("9b9891")
const KOS_SLAB := Color("a39b90")
const KOS_FRAME := Color("e6e2d9")
const SHOP_GREEN := Color("448238")

func kosmos(b: Dictionary) -> void:
	var f:=site_frame(b)
	part(f,-U*1.72,51.354,2.127,24.49,Color("858077"),"stone")
	part(f,U*.39,51.206,11.189,24.42,KOS_WHITE,"cassette")
	part(f,U*11.52,51.297,.142,24.597,KOS_RIB,"metal")
	part(f,U*11.648,51.163,.126,24.374,KOS_ALU,"metal")
	rect(f,51.358,24.506)
	for z: float in [-11.98,11.98]:
		part(f,Vector3(0.,11.756,z),51.322,.337,.262,KOS_WHITE,"metal")
	for x: float in [-25.49,25.486]:
		part(f,Vector3(x,11.756,.0),.32,.337,24.39,KOS_WHITE,"metal")
	var row:=pos(f,25.606,0.,0.,PI*.5)
	_cinema_front(row)
	_cinema_side(pos(f,0.,0.,12.217))
	_cinema_rear(pos(f,-25.606,0.,0.,-PI*.5))
	for u: float in [-19.99,-10.9,.45,10.05,19.94]:
		vent(pos(f,u,11.78,-8.015),1.179,.721)
	for p: Vector2 in [Vector2(-20.3,18.55),Vector2(.6,19.47),Vector2(29.79,18.31)]:
		_kos_lamp(on_ground(f,p.x,p.y))

func _cinema_front(q: Transform3D) -> void:
	# Two tall bands of glazing separated by deep fluted piers. The upper
	# shadow line is deliberately narrow as seen from the lower entrance.
	var w:=23.62
	var step:=w/15.
	var frame_col:=Color("616768")
	var panel:=Color("d9d9d5")
	for j in 15:
		var x:=(j-7)*step
		var p:=pos(q,x,0.,.093)
		var upper:=pos(p,.0,9.547,-.009)
		part(upper,-U*.056,step-.27,2.07,.103,KOS_SHADE,"enamel")
		pane(pos(upper,.0,.0,.068),step-.37,1.98,.318)
		part(p,Vector3(.0,7.199,.22),step+.01,2.24,.376,panel,"cassette")
		if j<12:
			part(p,Vector3(.0,2.101,.0),step-.186,4.997,.15,KOS_SHADE,"enamel")
			pane(pos(p,.0,2.152,.118),step-.245,4.975,.291)
			for y: float in [2.148,3.535,5.151,7.075]:
				part(p,Vector3(.0,y,.147),step-.2,.063,.071,frame_col,"enamel")
		else:
			part(p,Vector3(.0,2.103,.122),step+.01,4.992,.227,Color("b38c43"),"cassette")

			if j==13:doors(pos(p,.0,2.144,.254),1.714,3.016,2,KOS_FRAME,.19,2.389)
	for j in 16:
		var x:=step*(j-7.5)
		part(q,Vector3(x,9.492,.337),.223,2.146,.587,KOS_RIB,"metal")
		if j<=12:
			part(q,Vector3(x,2.079,.312),.232,5.166,.608,KOS_RIB,"metal")
	for s: float in [-1.,1.]:
		part(q,Vector3(s*11.984,.29,.27),.42,11.45,.635,KOS_WHITE,"cassette")
	part(q,Vector3(0.,.173,.272),23.923,1.959,.632,KOS_SLAB,"stone")
	for y: float in [7.187,9.406,11.58]:
		part(q,Vector3(0.,y,.347),24.27,.12,.599,KOS_RIB,"metal")
	# Low openwork letters on top of the roof edge.
	var rack:=pos(q,-2.14,11.689,.164)
	for j in 8:
		var x:=(j-3.5)*1.739
		part(rack,Vector3(x,.0,-.055),.042,1.589,.046,KOS_ALU,"steel")
		var p:=rack*Vector3(x,.0,-.894)
		rod(p,rack*Vector3(x,1.48,-.043),.026,KOS_ALU,"steel",5)
	for y in [.31,1.404]:
		part(rack,Vector3(0.,y,-.011),12.69,.041,.067,KOS_ALU,"steel")
	inscription(pos(rack,.0,.91,.051),"КОСМОС",12.229,1.546,Color("adb1b0"))
	# Wide, shallow stone steps with a narrow border. Individual decks let
	# the camera climb the flight as well as approach the recessed doors.
	var base:=pos(q,.0,.24,.63)
	flight(base,23.895,1.627,12,.1587,KOS_SLAB,false)
	for s: float in [-1.,1.]:
		var edge:=pos(base,11.861*s,0.,.0)
		for j in 12:
			var d:=1.633+(11-j)*.328
			part(edge,Vector3(.0,j*.1587-.1,d),.239,.305,.33,KOS_SLAB.darkened(.19),"stone")
		part(edge,Vector3(.0,1.773,.72),.239,.142,1.468,KOS_SLAB.darkened(.19),"stone")

func _cinema_side(q: Transform3D) -> void:
	var w:=51.255
	# Cladding curves slightly in the very wide street view. Both the
	# cadastral wall and the roof line on the overhead shot are straight.
	part(q,Vector3(0.,.01,.066),w,3.589,.137,Color(KOS_SHADE,.55),"av_skin")
	for j in 22:
		var x:=w*((j+.5)/22.-.5)
		var shade:=KOS_WHITE.darkened(.021 if j%5==1 else .0)
		part(q,Vector3(x,3.527,.043),w/22.-.018,8.002,.154,shade,"cassette")
		part(q,Vector3(x+w/44.,3.658,.098),.016,7.831,.027,KOS_ALU,"metal")
	for j in 2:
		var x:=-11.895+22.78*j
		var face:=pos(q,x,0.,.16)
		doors(pos(face,.0,.407,.0),2.773,2.921,3,ALU,.136,2.369)
		surround(pos(face,.0,.407,.0),2.771,2.892,.088,.112,KOS_ALU)
		flight(pos(face,0.,.158,.02),3.431,.893,2,.132,KOS_SLAB,false)
		entry_light(face,1.807,2.638,.084)
	for j in 16:
		var x:=(j-7.5)*3.219
		part(q,Vector3(x,3.478,.841),.069,.121,1.63,KOS_ALU,"steel")
		var p:=q*Vector3(x,3.49,1.65)
		rod(p,q*Vector3(x,4.32,.133),.025,KOS_ALU,"steel",5)
	part(q,Vector3(0.,3.56,.853),w,.079,1.61,Color(KOS_ALU,.81),"av_skin")
	part(q,Vector3(0.,3.457,1.682),w,.168,.126,KOS_SHADE,"metal")
	for u: float in [-23.74,23.984]:
		pipe([q*Vector3(u,.319,.526),q*Vector3(u,.552,.198),q*Vector3(u,3.486,.198)],.094,KOS_ALU,"metal")

func _cinema_rear(q: Transform3D) -> void:
	part(q,Vector3(.0,-.465,.074),24.431,4.27,.141,Color(KOS_SHADE,.55),"av_skin")
	for i in 3:
		var x:=(i-1)*7.42
		for j in 3:
			part(q,Vector3(x+(j-1)*.39,7.28,.092),.218,1.083,.082,KOS_ALU,"metal")
		if i==0:continue
		window(pos(q,x,1.42,.155),2.316,1.662,3,1.036,ALU)
	doors(pos(q,-7.42,.367,.169),2.166,2.679,2,KOS_ALU,.683,2.226)
	flight(pos(q,-7.42,.0,.169),2.662,1.14,3,.123,KOS_SLAB)
	for s: float in [-1.,1.]:
		var p:=q*Vector3(s*10.42,.438,.191)
		pipe([p-U*.218+q.basis.z*.293,p,p+U*10.973],.083,KOS_ALU,"metal")

func _kos_lamp(q: Transform3D) -> void:
	part(q,-U*.11,.315,.285,.315,KOS_GREY,"stone")
	rod(q.origin+U*.132,q.origin+U*3.473,.072,KOS_SHADE,"steel",8,.043)
	part(q,U*3.494,.598,.103,.593,KOS_SHADE,"enamel")
	part(q,U*3.467,.548,.055,.541,CHALK,"lamp")
	obstacle(q.origin,.109,7)



func grocery(b: Dictionary) -> void:
	var f:=site_frame(b)
	# The outermost northern wing keeps its original cornice and two
	# recessed niches even though the present frontage has changed use.
	var q:=pos(f,2.38,.0,-22.905)
	part(q,-U*1.704,42.323,2.429,21.346,Color("85807b"),"stone")
	part(q,U*.71,42.158,6.712,21.218,KOS_GREY,"plaster")
	rect(q,42.3,21.34)
	shed_roof(pos(q,.0,7.537,.0),42.71,21.71,1.391,KOS_ALU)
	_shop_portico(pos(q,21.087,.0,.0,PI*.5))
	_shop_north(pos(q,.0,.0,-10.612,PI))
	_shop_rear(pos(q,-21.086,.0,.0,-PI*.5))


func _shop_portico(q: Transform3D) -> void:
	var wall:=Color("8b8580")
	var white:=Color("e0d9ce")
	for s: float in [-1.,1.]:
		var wing:=pos(q,7.564*s,0.,1.149)
		part(wing,-U*1.03,6.065,1.989,2.443,KOS_GREY,"stone")
		part(wing,U*.952,5.989,6.39,2.413,wall,"plaster")
		rect(wing,6.073,2.459)
		var p:=pos(wing,.0,0.,1.217)
		part(p,Vector3(.0,1.256,.057),3.291,4.163,.126,wall.darkened(.17),"plaster")
		part(p,Vector3(.0,1.38,.128),3.052,3.892,.1,KOS_GREY,"plaster")
		part(p,Vector3(.0,5.821,.082),3.322,.638,.169,wall.darkened(.14),"plaster")
		for x: float in [-2.586,-1.914,1.914,2.586]:
			part(p,Vector3(x,.978,.155),.356,5.968,.435,white,"plaster")
			part(p,Vector3(x,.869,.184),.475,.251,.517,KOS_GREY,"stone")
			part(p,Vector3(x,6.745,.179),.529,.176,.578,KOS_FRAME,"plaster")
			part(p,Vector3(x,6.594,.159),.431,.154,.497,white,"plaster")
		for y: float in [.822,5.456,6.954]:
			part(p,Vector3(.0,y,.098),6.106,.102,.473,KOS_GREY,"stone")
		var axis:=pos(q,2.453*s,.964,2.076)
		lathe(axis,PackedVector2Array([Vector2(.439,.0),Vector2(.449,.14),Vector2(.37,.259),
			Vector2(.328,.338),Vector2(.297,5.481),Vector2(.369,5.572),Vector2(.4,5.704),
			Vector2(.427,5.832)]),SHOP_GREEN,"enamel",17)
		part(axis,U*5.818,.925,.122,.898,KOS_FRAME,"plaster")
		obstacle(axis.origin,.361)
		part(q,Vector3(s*4.395,1.055,.986),.213,5.706,2.255,KOS_FRAME,"plaster")
		for y: float in [1.124,4.537]:
			window(pos(q,s*3.176,y,.052),1.284,1.535,2,.0,white)
	for i in 2:
		var x:=(i-.5)*2.12
		doors(pos(q,x,.967,.078),2.055,2.778,2,SHOP_GREEN,.429,2.227)
		window(pos(q,x,4.537,.035),1.521,1.558,2,1.022,white)
	for i in 61:
		part(q,Vector3((i-30)*.353,6.877,2.735),.158,.213,.197,Color("b1a99c"),"plaster")
	part(q,Vector3(.0,6.787,1.231),21.54,.18,2.916,white,"plaster")
	part(q,Vector3(.0,7.081,1.375),21.718,.325,2.944,wall,"plaster")
	part(q,Vector3(.0,7.387,1.323),21.96,.156,3.126,JOINT,"metal")
	var a:=q*Vector3(-6.07,7.46,2.751)
	var b:=q*Vector3(6.07,7.46,2.751)
	var p:=q*Vector3(.0,10.06,2.751)
	t.quad("plaster",a,b,p,p,wall,Rect2(0,0,12.14,2.6))
	for s: float in [-1.,1.]:
		var cap:=q*Vector3(6.07*s,7.46,2.751)
		var rear:=q.basis.z*6.352
		if s<0.:t.quad("metal",cap-rear,cap,p,p-rear,KOS_ALU,Rect2(0,0,6.35,6.6))
		else:t.quad("metal",cap,cap-rear,p-rear,p,KOS_ALU,Rect2(0,0,6.35,6.6))
		lintel(pos(q,.0,.0,2.844),s*3.14,8.786,6.28,-2.678*s,.214,.319,KOS_GREY,"stone")
		lintel(pos(q,.0,.0,2.887),s*3.16,8.967,6.32,-2.674*s,.12,.366,JOINT,"metal")
	var signboard:=pos(q,.0,7.198,3.018)
	part(signboard,Vector3.ZERO,10.526,1.265,.167,Color("a72931"),"enamel")
	letters("Пятёрочка",pos(signboard,.566,.638,.111),7.362,.701,KOS_FRAME,.05)
	ring(signboard*Vector3(-4.027,.639,.125),signboard.basis.z,.458,.046,KOS_FRAME,"paint",19,6)
	letters("5",pos(signboard,-4.028,.621,.119),.548,.674,white,.039)
	lintel(pos(signboard,0.,0.,.157),-3.99,1.114,.443,.277,.112,.039,SHOP_GREEN)
	var plaque:=pos(q,7.621,5.152,2.679)
	part(plaque,Vector3.ZERO,1.817,.374,.049,Color("31537f"),"enamel")
	letters("КРУПСКОЙ 13",pos(plaque,0.,.184,.031),1.65,.165,white,.012)
	# Building steps continue through the recessed bay to the inner doors.
	var deck:=pos(q,.0,.0,1.169)
	part(deck,-U*.118,9.451,1.088,2.53,KOS_SLAB,"stone")
	t.add_deck(deck,9.454,2.538,deck.origin.y+.97)
	flight(pos(q,.0,.157,2.389),9.461,.963,5,.1626,KOS_SLAB,false)
	for x: float in [-2.473,2.473]:
		var a1:=q*Vector3(x,.979,3.29)
		var b1:=q*Vector3(x,.268,4.968)
		rod(a1,a1+U*.997,.035,ALU,"steel",7)
		rod(b1,b1+U*.997,.035,ALU,"steel",7)
		rod(b1+U*.997,a1+U*.997,.043,ALU,"steel")
	_shop_ramp(pos(q,4.27,.0,3.585,PI*.5))


func _shop_ramp(q: Transform3D) -> void:
	var length_:=8.316
	var start:=q.origin+U*.97
	var end:=q.origin+q.basis.z*length_
	end.y=t.world.ground(end.x,end.z)+.058
	var slab:=q
	slab.origin=start
	slab.basis=q.basis*Basis(R,atan2(start.y-end.y,length_))
	part(slab,Vector3(.0,-.153,.5*start.distance_to(end)),1.492,.153,start.distance_to(end),KOS_SLAB,"stone")
	for i in 18:
		var mid:=start.lerp(end,(i+.5)/18.)
		t.add_deck(Transform3D(q.basis,mid),1.474,length_/18.+.03,mid.y)
	for s: float in [-1.,1.]:
		var off:=s*.682*q.basis.x
		for j in 7:
			var p:=start.lerp(end,j/6.)+off
			rod(p-U*.067,p+U*.929,.029,ALU,"steel",7)
			part(Transform3D(q.basis,p),-U*.979,.137,.902,.153,CAST,"stone")
		for y in [.194,.609,.933]:
			rod(start+off+U*y,end+off+U*y,.03,ALU,"steel",7)
		t.rail(Town.v2(start+off),Town.v2(end+off))


func _shop_north(q: Transform3D) -> void:
	# Two arched rear openings and a row of compressor units, from the
	# view across the landscaped square.
	part(q,Vector3(.0,-.47,.087),42.151,.948,.269,Color("72695e"),"stone")
	for p: float in [-15.84,-12.61,-6.745]:
		window(pos(q,p,1.732,.064),1.61,1.62,2,.796,ALU)
	var strip:=pos(q,-6.786,.0,.116)
	part(strip,Vector3(.0,.454,.131),19.681,6.719,.246,Color("d4d2ca"),"plaster")
	for i in 3:
		var x:=-6.271+i*3.69
		for j in 2:
			window(pos(strip,x,1.016+2.663*j,.278),1.762,2.149,3,1.657,KOS_FRAME)
	for i in 3:
		var m:=pos(q,10.573+i*3.468,1.094,.13)
		if i!=1:
			arched_recess(m,1.976,3.334,SLATE)
			arch_stones(pos(m,.0,2.346,.0),.988,.178,.124,KOS_FRAME)
			window(pos(m,.0,.0,.03),1.892,2.238,3,1.46,KOS_FRAME)
		else:
			doors(pos(m,.0,-.55,.055),2.626,2.838,3,KOS_ALU,.67,2.25)
			flight(pos(m,.0,-1.10,.049),3.293,.918,4,.138,CAST)
	for j in 5:ac(pos(q,-18.845+5.416*j,3.76,.387))
	for j in 3:ac(pos(q,4.861+j*.94,3.26,.322))
	for y: float in [5.89,6.84,7.221]:
		part(q,Vector3(.0,y,.153),42.188,.141,.35,KOS_GREY,"stone")
	for s: float in [-1.,1.]:
		var p:=q*Vector3(19.456*s,.475,.263)
		pipe([p-U*.07+q.basis.z*.168,p,p+U*6.925],.082,KOS_ALU,"metal")


func _shop_rear(q: Transform3D) -> void:
	for i in 4:
		var u:=(i-1.5)*4.575
		window(pos(q,u,4.433,.048),1.646,1.37,3,.953,KOS_FRAME)
		if i>1:continue
		window(pos(q,u,1.566,.044),1.525,1.461,2,1.08,KOS_FRAME)
	part(q,Vector3(4.641,.317,.113),5.87,3.75,.234,Color("787c7e"),"metal")
	for j in 13:
		part(q,Vector3(4.641,.377+.298*j,.244),5.669,.276,.046,Color("a3a5a2"),"metal")
	part(q,Vector3(4.643,4.223,1.528),6.271,.158,3.176,ALU,"metal")
