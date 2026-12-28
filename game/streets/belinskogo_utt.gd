extends "res://game/streets/belinskogo_church.gd"
## Belinskogo 30. The brick plinth outside the UTT carries a period
## flatbed lorry and a tracked tractor, in the same order as in the photo.

const UTT_BLUE:=Color("2e5084")
const UTT_MILK:=Color("d9dcd5")
const UTT_GREEN:=Color("35735a")
const UTT_STEEL:=Color("373f3d")
const UTT_GLASS:=Color("3c5055")
const TRACTOR:=Color("555b4d")
const LORRY:=Color("646750")
const TYRE:=Color("292a29")


func utt(b: Dictionary) -> void:
	var f:=site_frame(b)
	var main:=pos(f,-3.285,0.,0.)
	var w:=23.413
	var d:=19.71
	part(main,-U*.791,w+.12,1.165,d+.1,CAST,"stone")
	part(main,U*.36,w,7.613,d,UTT_MILK,"cassette")
	part(main,U*.32,w+.087,.62,d+.094,UTT_BLUE,"av_skin")
	part(main,U*7.58,w+.225,.432,d+.22,UTT_BLUE,"metal")
	rect(main,w+.11,d+.1)
	shed_roof(pos(main,0.,8.012,0.),w+.88,d+.71,1.894,UTT_BLUE)
	var front:=pos(main,.0,.0,d*.5)
	var frame_color:=Color("c4ced0")
	for s: float in [-1.,1.]:
		var face:=pos(main,0.,0.,s*d*.5,PI if s<0. else .0)
		var count:=7 if s>0. else 8
		for i in count:
			var x:=w*((i+.5)/count-.5)
			part(face,Vector3(x,.3,.046),1.69,7.69,.105,Color(UTT_BLUE,.55),"av_skin")
			for j in 2:
				var p:=pos(face,x,1.285+j*3.223,.116)
				window(p,1.602,1.556,3,1.197,frame_color)
				if (i*3+j)%5==1:
					part(p,Vector3(.0,1.53,.129),1.724,.086,.165,frame_color,"enamel")
			if s<0. and i in [3,6]:ac(pos(face,x+.859,3.63,.19))
		for edge: float in [-1.,1.]:
			part(face,Vector3(edge*(w*.5-.19),.41,.054),.377,7.566,.138,UTT_BLUE,"cassette")
			var drain:=face*Vector3(edge*(w*.5-.39),.515,.233)
			pipe([drain+face.basis.z*.153-U*.159,drain,drain+U*7.15,drain+U*7.43+face.basis.z*.21],.077,UTT_BLUE,"metal")
		var side:=pos(main,s*w*.5,.0,.0,s*PI*.5)
		for j in 2:
			for i in 5:
				if s>0. and i>=2:continue
				var x:=(i-2)*3.177
				window(pos(side,x,1.24+3.243*j,.025),1.54,1.615,3,1.2,frame_color)
		for i in 2:
			var shift:=1.154+2.274*i
			part(side,Vector3(shift,.944,.046),.419,6.652,.118,UTT_BLUE,"cassette")
	var band:=pos(front,1.018,6.851,.146)
	part(band,-U*.607,18.42,1.221,.133,UTT_MILK,"cassette")
	inscription(pos(band,.0,.0,.102),"ЛЕНИНОГОРСКОЕ УТТ",15.838,.754,UTT_GREEN)
	# Tall pale anniversary board between the first two window stacks.
	var board:=pos(front,-8.818,1.756,.332)
	part(board,Vector3.ZERO,3.105,5.641,.121,Color("d7ded6"),"cassette")
	for j in 4:
		lintel(pos(board,0.,0.,.084),-.93+j*.063,5.14-.09*j,1.14,-.618,.092,.032,UTT_GREEN)
	letters("УТТ",pos(board,.35,4.14,.087),1.42,.329,UTT_GREEN)
	for j in 3:
		part(board,Vector3(.0,3.43-j*.147,.087),2.245-.147*j,.048,.045,Color("6d6653"),"enamel")
	letters("70",pos(board,-.25,1.94,.104),1.695,.962,UTT_GREEN)
	letters("ЛЕТ",pos(board,.774,1.489,.106),.931,.269,Color("8d4938"))
	lintel(pos(board,0.,0.,.085),.02,.939,2.7,.307,.136,.049,UTT_GREEN)
	_gatehouse(f)
	_utt_fence(f)
	_truck_memorial(pos(f,16.79,.0,19.293))


func _gatehouse(f: Transform3D) -> void:
	var gate:=pos(f,11.771,0.,-4.237)
	part(gate,-U*.43,6.814,.919,11.379,CAST,"stone")
	part(gate,U*.481,6.703,3.217,11.19,UTT_MILK,"cassette")
	part(gate,U*3.644,6.944,.237,11.72,UTT_BLUE,"metal")
	rect(gate,6.81,11.4)
	shed_roof(pos(gate,0,3.89,0),7.319,12.021,.869,UTT_BLUE)
	var face:=pos(gate,.0,0.,5.594)
	window(pos(face,-1.69,1.29,.032),2.18,1.824,3,1.327,FRAME)
	doors(pos(face,1.102,.368,.053),1.884,2.434,2,FRAME,.396,2.087)
	flight(pos(face,1.109,.0,.085),2.54,.9,2,.185,CAST,false)
	part(face,Vector3(1.031,3.033,.767),3.12,.128,1.779,UTT_BLUE,"metal")
	for j in 3:
		var outer:=pos(gate,3.362,1.113,(j-1)*3.43,PI*.5)
		window(outer,2.388,1.82,3,1.3,FRAME)
	# Continuation of the metal-clad repair shed behind the gate.
	var annex:=pos(gate,-.131,0.,-13.693)
	part(annex,-U*.61,6.362,4.255,16.183,Color(UTT_MILK,.55),"av_skin")
	shed_roof(pos(annex,0.,3.644,.0),6.79,16.56,.711,Color("848c89"))
	rect(annex,6.36,16.17)


func _utt_fence(f: Transform3D) -> void:
	var pier:=Color("a15440")
	var green:=Color("315449")
	var z:=12.048
	for entry: Array in [[-24.76,10.45,10],[14.68,22.26,2],[31.25,43.72,4]]:
		var x0: float=entry[0]
		var x1: float=entry[1]
		var n: int=entry[2]
		var w:=(x1-x0)/n
		var q:=pos(f,x0,0.,z)
		var last:=pos(f,x1,0.,z)
		t.rail(Town.v2(q.origin),Town.v2(last.origin))
		part(q,Vector3(.5*(x1-x0),-.673,0.),x1-x0,.961,.348,UTT_MILK,"stone")
		for i in n+1:
			var p:=pos(q,i*w,0.,0.)
			part(p,-U*.154,.401,2.132,.397,pier,"brickw")
			part(p,U*1.976,.49,.108,.494,IVORY,"stone")
			part(p,U*2.081,.213,.112,.209,green,"enamel")
			ball(p.origin+U*2.32,Vector3.ONE*.152,CHALK,"lamp",9)
			if i==n:continue
			for y: float in [.349,1.501,1.634]:
				part(p,Vector3(.5*w,y,.0),w-.27,.047,.048,green,"enamel")
			var count:=roundi(w/.22)
			for j in count:
				var x:=.215+(w-.43)*(j+.5)/count
				part(p,Vector3(x,.359,.0),.029,1.476,.028,green,"enamel")
			for j in 4:
				var centre:=p*Vector3(.215+(w-.43)*(j+.5)*.25,.931,.0)
				ring(centre,p.basis.z,.26,.02,green,"enamel",10,4)
	var wicket:=pos(f,12.5,.0,6.71)
	for s: float in [-1.,1.]:
		part(wicket,Vector3(s*1.1,-.139,0.),.082,2.858,.092,green,"steel")
	part(wicket,Vector3(0.,2.619,0.),2.433,.072,1.6,UTT_BLUE,"metal")
	for i in 9:
		var p:=pos(f,-16.81+3.433*i,.0,14.515)
		part(p,-U*.18,.466,.26,.472,CAST,"stone")
		rod(p.origin,p.origin+U*.868,.138,TYRE,"enamel",9)
		for y: float in [.15,.417,.689]:
			rod(p.origin+U*y,p.origin+U*(y+.107),.145,Color("d5ab45"),"paint",9)
		obstacle(p.origin,.188,7)
	# Wide vehicle gates to the right of the memorial.
	for s: float in [-1.,1.]:
		var q:=pos(f,26.77+s*4.517,.0,z)
		part(q,Vector3(0.,-.33,.0),.501,3.03,.503,pier,"brickw")
		part(q,U*2.69,.596,.116,.59,CHALK,"stone")
		var door:=pos(q,-s*2.261,.0,0.)
		part(door,U*.121,4.33,2.199,.062,Color(UTT_MILK,.55),"av_skin")
		for y: float in [.099,1.217,2.283]:
			part(door,Vector3(0.,y,.025),4.311,.116,.132,green,"metal")
	t.rail(Town.v2(f*Vector3(22.23,0.,z)),Town.v2(f*Vector3(31.311,0.,z)))


func _truck_memorial(f: Transform3D) -> void:
	part(f,-U*.225,8.94,.438,9.12,Color("716659"),"stone")
	part(f,U*.206,8.659,2.338,8.757,Color("9d513d"),"brickw")
	part(f,U*2.514,8.821,.121,8.872,Color("c0b9ab"),"stone")
	part(f,U*2.63,8.589,.06,8.662,Color("665f54"),"stone")
	rect(f,8.97,9.14)
	for s: float in [-1.,1.]:
		var plaque:=pos(f,s*1.283,1.235,4.427)
		part(plaque,Vector3.ZERO,.927,.587,.089,Color("524739"),"enamel")
		part(plaque,Vector3(.0,.038,.061),.834,.517,.028,BRASS,"steel")
		for j in 5:
			part(plaque,Vector3(0,.122+.082*j,.083),.49+.029*j,.014,.019,Color("65503b"),"enamel")
	# Low wrought iron boundary with repeating circle and small crown.
	for i in 4:
		var side:=pos(f,.0,.0,.0,i*PI*.5)
		side=pos(side,0.,.0,5.119 if i%2==0 else 5.053)
		var w:=10.091 if i%2==0 else 10.214
		for y: float in [.106,.459]:
			part(side,U*y,w,.039,.037,SLATE,"enamel")
		for j in 8:
			var x:=w*(j/7.-.5)
			part(side,Vector3(x,-.139,.0),.054,.763,.053,SLATE,"enamel")
			ball(side*Vector3(x,.645,.0),Vector3.ONE*.047,SLATE,"enamel",6)
			if j==7:continue
			for k in 4:
				var p:=side*Vector3(x+w*(k+.5)/28.,.282,.0)
				ring(p,side.basis.z,.17,.014,SLATE,"enamel",9,4)
		t.rail(Town.v2(side*Vector3(-.5*w,0.,0.)),Town.v2(side*Vector3(.5*w,0.,0.)))
	_utt_lamp(pos(f,-4.954,.0,4.886))
	_utt_lamp(pos(f,4.964,.0,4.886))
	_tractor(pos(f,-1.976,2.699,.622))
	_lorry(pos(f,1.886,2.699,.177))


func _utt_lamp(f: Transform3D) -> void:
	lathe(f,PackedVector2Array([Vector2(.16,.0),Vector2(.155,.15),Vector2(.087,.21),Vector2(.068,1.043),
		Vector2(.043,1.284),Vector2(.047,3.568),Vector2(.161,3.678),Vector2(.14,3.721)]),UTT_STEEL,"enamel",9)
	ball(f.origin+U*3.904,Vector3.ONE*.228,Color("e5e3d5"),"lamp",13)
	ring(f.origin+U*3.871,U,.313,.021,UTT_STEEL,"enamel",14,5)
	for s: float in [-1.,1.]:
		var path:=PackedVector3Array()
		for i in 10:
			var t_:=(i+.0)/9.
			path.append(f*Vector3(s*(.139*sin(PI*t_)+.275*t_),3.316+t_*.57,0.))
		pipe(path,.017,UTT_STEEL,"enamel",5)
	obstacle(f.origin,.142,8)



func _axle(q: Transform3D,x: float,y: float,z: float,r: float,d: float,c: Color,mat: String,n:=13) -> void:
	var p:=q*Vector3(x,y,z)
	rod(p-q.basis.x*(.5*d),p+q.basis.x*(.5*d),r,c,mat,n)


func _tractor(f: Transform3D) -> void:
	var panel:=Color("494f43")
	part(f,U*.562,1.162,.446,3.713,UTT_STEEL,"enamel")
	for s: float in [-1.,1.]:
		var track:=pos(f,s*.739,.0,.0)
		# Individual shoes on the upper and lower runs, then around the
		# drive sprocket and idler. The air between rollers stays visible.
		for e: float in [-1.,1.]:
			_axle(track,.0,.424,1.46*e,.39,.357,panel,"steel")
			_axle(track,.184*s,.424,1.46*e,.261,.048,UTT_STEEL,"steel")
			_axle(track,.209*s,.424,1.46*e,.124,.091,TRACTOR,"steel",9)
			part(track,U*(.412+.397*e),.44,.079,2.961,UTT_STEEL,"enamel")
			for j in 17:
				part(track,Vector3(.0,.412+.432*e,(j-8)*.173),.478,.055,.061,SLATE,"steel")
			for j in 9:
				var a:=(j+.5)*PI/9.
				var p:=pos(track,.0,.42+.412*cos(a),e*(1.46+.412*sin(a)))
				p.basis=p.basis*Basis(R,e*a)
				part(p,-U*.04,.459,.084,.162,SLATE,"steel")
		for j in 4:
			_axle(track,.0,.273,(j-1.5)*.505,.221,.387,panel,"steel",10)
			_axle(track,s*.196,.273,(j-1.5)*.505,.105,.052,SLATE,"steel",8)
		for j in 2:
			_axle(track,.0,.656,(j-.5)*1.23,.114,.255,SLATE,"steel",8)
		part(track,Vector3(.0,.324,0.),.393,.145,2.576,TRACTOR,"enamel")
		part(track,Vector3(.0,.941,-.266),.526,.117,2.945,TRACTOR,"enamel")
	# Square track-layer cab and projecting ventilated engine cover.
	part(f,Vector3(.0,.97,-1.056),1.741,.847,1.578,TRACTOR,"enamel")
	part(f,Vector3(.0,1.803,-1.055),1.715,.787,1.53,UTT_GLASS,"enamel")
	part(f,Vector3(.0,2.566,-1.045),1.856,.106,1.712,TRACTOR,"metal")
	for s: float in [-1.,1.]:
		for z: float in [-1.824,-.287]:
			part(f,Vector3(.814*s,1.734,z),.148,.876,.107,TRACTOR,"enamel")
		part(f,Vector3(s*.843,1.018,-1.097),.073,1.572,.083,TRACTOR,"enamel")
		part(f,Vector3(s*.855,1.791,-1.049),.091,.074,1.597,TRACTOR,"enamel")
	part(f,Vector3(.0,1.815,-.273),.072,.784,.074,TRACTOR,"enamel")
	part(f,Vector3(.0,.916,.929),1.232,1.117,2.382,TRACTOR,"enamel")
	part(f,Vector3(.0,2.0,.925),1.271,.112,2.492,Color("5b6052"),"enamel")
	part(f,Vector3(.0,1.021,2.123),1.136,.962,.059,Color("212625"),"enamel")
	for i in 9:
		part(f,Vector3((i-4)*.123,1.036,2.169),.042,.931,.067,TRACTOR,"steel")
	for s: float in [-1.,1.]:
		for j in 12:
			part(f,Vector3(.634*s,1.418,.52+.096*j),.035,.379,.043,panel,"metal")
		var spot:=f*Vector3(s*.658,2.038,1.777)
		rod(spot-f.basis.z*.12,spot,.107,UTT_STEEL,"enamel")
		rod(spot,spot+f.basis.z*.015,.083,ALU,"enamel")
	rod(f*Vector3(.287,2.118,.34),f*Vector3(.287,2.843,.34),.043,UTT_STEEL,"steel")
	part(f,Vector3(.0,.679,2.112),1.346,.213,.186,UTT_STEEL,"steel")
	part(f,Vector3(.0,.894,2.174),.828,.16,.022,SLATE,"enamel")
	letters("1950 г.",pos(f,0.,.967,2.192),.661,.112,CHALK,.01)


func _lorry_wheel(q: Transform3D,fender: bool) -> void:
	var r:=.529
	_axle(q,0.,r,.0,r,.281,TYRE,"enamel",19)
	for s: float in [-1.,1.]:
		_axle(q,s*.137,r,.0,.341,.041,LORRY,"enamel",13)
		_axle(q,s*.165,r,.0,.174,.087,TRACTOR,"steel",10)
		ring(q*Vector3(.106*s,r,.0),q.basis.x,.414,.075,TYRE,"enamel",14,6)
		for j in 6:
			var a:=j*TAU/6.
			_axle(q,s*.197,r+.214*cos(a),.214*sin(a),.032,.046,UTT_STEEL,"steel",5)
	for i in 17:
		var a:=i*TAU/17.
		var block:=pos(q,.0,r+r*cos(a),r*sin(a))
		block.basis=block.basis*Basis(R,a)
		part(block,-U*.043,.263,.052,.098,TYRE,"enamel")
	if fender:
		for i in 13:
			var a:=(i-6)*PI/13.
			var arc:=pos(q,.0,r+.726*cos(a),.726*sin(a))
			arc.basis=arc.basis*Basis(R,a)
			part(arc,-U*.023,.557,.069,.203,LORRY,"enamel")


func _lorry(f: Transform3D) -> void:
	part(f,Vector3(.0,.629,-.086),1.133,.239,5.962,UTT_STEEL,"steel")
	for z: float in [2.148,-1.711]:
		_axle(f,.0,.526,z,.113,2.07,UTT_STEEL,"steel")
		for s: float in [-1.,1.]:
			_lorry_wheel(pos(f,s*.976,.0,z),z>0.)
			if z<0.:_axle(f,s*.699,.53,z,.519,.24,TYRE,"enamel")
	# Split windscreen with a curved roof cap, narrow bonnet and rounded
	# pressed front wings. The bonnet tapers a little at the radiator.
	var cab:=pos(f,.0,.0,.653)
	part(cab,Vector3(.0,.763,0.),1.81,1.047,1.277,LORRY,"enamel")
	part(cab,Vector3(.0,1.72,.0),1.783,.584,1.218,UTT_GLASS,"enamel")
	part(cab,Vector3(.0,2.294,.0),1.785,.083,1.199,LORRY,"enamel")
	ball(cab.origin+U*2.345,Vector3(.921,.154,.659),LORRY,"enamel",17,cab.basis)
	for s: float in [-1.,1.]:
		for z: float in [-.573,.582]:
			part(cab,Vector3(s*.864,1.748,z),.09,.651,.121,LORRY,"enamel")
		part(cab,Vector3(s*.899,.816,-.086),.069,.919,.89,LORRY,"enamel")
		part(cab,Vector3(s*.938,1.568,-.404),.04,.048,.155,UTT_STEEL,"steel")
		part(cab,Vector3(s*.93,.554,.0),.437,.072,1.39,TRACTOR,"metal")
	for z: float in [-.628,.636]:
		part(cab,Vector3(.0,1.73,z),.054,.592,.048,LORRY,"enamel")
	part(f,Vector3(0.,.889,2.085),1.278,.719,1.791,LORRY,"enamel")
	ball(f*Vector3(0.,1.554,2.047),Vector3(.66,.256,1.053),LORRY,"enamel",17,f.basis)
	part(f,Vector3(.0,.788,2.99),.836,.841,.069,UTT_STEEL,"enamel")
	for j in 8:
		part(f,Vector3((j-3.5)*.106,.788,3.045),.039,.819,.071,LORRY,"enamel")
	for s: float in [-1.,1.]:
		var p:=f*Vector3(s*.826,1.292,2.816)
		rod(p-f.basis.z*.286,p,.141,LORRY,"enamel",10)
		rod(p,p+f.basis.z*.024,.111,ALU,"enamel",10)
		ring(p,f.basis.z,.129,.026,UTT_STEEL,"enamel",10,5)
		for j in 8:
			part(f,Vector3(s*.65,1.331,1.678+.071*j),.029,.184,.023,TRACTOR,"enamel")
	part(f,Vector3(.0,.672,3.058),2.284,.155,.187,UTT_STEEL,"steel")
	part(f,Vector3(.0,.927,-1.871),2.317,.123,3.627,TRACTOR,"planks")
	for s: float in [-1.,1.]:
		for j in 4:
			part(f,Vector3(1.134*s,1.075+j*.182,-1.876),.076,.164,3.588,LORRY,"planks")
		for j in 5:
			part(f,Vector3(1.175*s,.93,-.117-.874*j),.056,.941,.103,UTT_STEEL,"steel")
		for y: float in [1.046,1.275,1.504]:
			part(f,Vector3(0.,y,-1.88+1.79*s),2.276,.216,.072,LORRY,"planks")
