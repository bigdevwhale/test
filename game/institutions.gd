extends "res://game/commercial.gd"
## Scale from survey footprints. All frontage coordinates are relative to the
## entrance and face out into the forecourt (+Z).
const FACADES := [28964873,28944253,28938161,28944099]
const FLOWERS = preload("res://game/boulevard.gd")
var plants := []
var colours := []

func build(b: Dictionary) -> void:
	materials(int(b.id))
	if not b.poly.is_empty():
		var p := PackedVector2Array()
		for q in b.poly:p.append(Vector2(q[0],q[1]))
		t.block(p)
	match int(b.id):
		28944253:preload("res://game/streets/avenues_museum.gd").new(t,420).raise(self,b)
		28964873:college(Transform3D(Basis(U,-.753),Vector3(257.76,b.y,40.14)))
		28938161:office(Transform3D(Basis(U,.827),Vector3(548.62,b.y,431.35)))
		28944099:kai(Transform3D(Basis(U,.838),Vector3(-39.7,b.y,565.17)))
	if not plants.is_empty():t.many(FLOWERS.blossoms(),plants,colours,164.)

func wing(f: Transform3D,w: float,d: float,h: float,wall: Color,roof: Color,trim_h: float) -> void:
	# Foundations continue below the cut slopes behind the main entrance.
	part(f,-U*4.82,w+.136,5.24,d+.136,Color("696561"),"stone")
	part(f,U*.41,w,h-.41,d,wall,"cassette")
	part(f,U*(h-.17),w+.476,.213,d+.49,ALU)
	part(f,U*h,w+.443,trim_h,d+.451,roof,"metal")
	part(f,U*(h+trim_h),w+.568,.074,d+.585,roof,"enamel")
	for i in maxi(1,roundi(w/22.)):
		var x := w*((i+.5)/maxf(1,roundf(w/22.))-.5)
		vent(pos(f,x,h+trim_h,-d*.25),1.142,dice.randf_range(.66,1.26))

func back(f: Transform3D,w: float,rows: int,n: int,h := 3.46) -> void:
	for j in n:
		var x := w*((j+.5)/float(n)-.5)
		for y in rows:
			var p := pos(f,x,.996+y*h,.027)
			window(p,minf(w/n*.637,2.273),2.066,3,1.58)
			if dice.randf()<.064:ac(pos(p,.56,-.63,.18))
	for s: int in [-1,1]:
		var a := f*Vector3(s*(.5*w-.278),.393,.156)
		pipe([a+f.basis.z*.281-U*.14,a,a+U*(h*rows-.9),a+U*(h*rows-.54)+f.basis.z*.172],.072,ALU,"enamel",8)

func riser(f: Transform3D,w: float,sill: float,top: float,height: float,glazing: float) -> void:
	# A projecting gable breaks the roof line. Match both sides of the
	# glazed panel to the pitch of the two slopes.
	var half := w*.5
	var mid := f*Vector3(0,top+height,.144)
	for s: int in [-1,1]:
		var a := f*Vector3(s*half,top,.144)
		var rear := f.basis.z*1.52
		var point := f*Vector3(0,top,.144)
		t.quad("cassette",point,a,mid,point,CREAM,Rect2(0,0,half,height))
		t.quad("cassette",a,point,point,mid,CREAM,Rect2(0,0,half,height))
		t.quad("cassette",a-rear,point-rear,point-rear,mid-rear,CREAM,Rect2(0,0,half,height))
		t.quad("cassette",point-rear,a-rear,mid-rear,point-rear,CREAM,Rect2(0,0,half,height))
		var roof := f*Transform3D(Basis(B,-s*atan2(height,half)),Vector3(s*half*.5,top+height*.5,-.51))
		part(roof,Vector3.ZERO,Vector2(half,height).length()+.339,.196,1.908,FRAME,"enamel")
		part(roof,U*.194,Vector2(half,height).length()+.37,.083,1.93,Color("31614b"),"metal")
		part(f,Vector3(s*(half-.157),sill,.143),.336,top-sill,.346,FRAME,"cassette")
	part(f,Vector3(0,sill,-.392),w,top-sill,1.07,CREAM,"cassette")
	var clear := w-.895
	var high := top-.234+height*(1.-clear/w)
	var cap := top-.23+height
	var g := pos(f,0,sill,.201)
	pane(g,clear,high-sill,glazing,.168)
	var left := f*Vector3(-clear*.5,high,.201)
	var right := f*Vector3(clear*.5,high,.201)
	var peak := f*Vector3(0,cap,.201)
	t.quad("glazing",left,right,peak,peak,Color(glazing,.168,.63),Rect2(0,0,1,1))
	var columns := 5 if w>4. else 2
	for j in columns+1:
		var x := clear*(float(j)/columns-.5)
		part(f,Vector3(x,sill,.25),.056,cap-sill-absf(x)*height/half,.078,FRAME,"enamel")
	for y in range(1,8):
		var h := sill+(high-sill)*y/7.
		part(f,Vector3(0,h,.251),clear,.055,.07,FRAME)

func plant(p: Vector3,size: float,red: bool) -> void:
	var basis := Basis(U,TAU*dice.randf()).scaled_local(Vector3(size,size*dice.randf_range(.81,1.026),size))
	plants.append(Transform3D(basis,p))
	colours.append(Color(.0 if red else .9,dice.randf(),dice.randf()))

func vase(f: Transform3D,red: bool) -> void:
	var c := COFFEE if red else CHALK
	lathe(f,PackedVector2Array([Vector2(.159,0),Vector2(.156,.037),Vector2(.077,.078),Vector2(.052,.15),
		Vector2(.043,.337),Vector2(.065,.496),Vector2(.136,.574),Vector2(.212,.767),
		Vector2(.215,.843),Vector2(.239,.866),Vector2(.238,.891),Vector2(.185,.9),Vector2(.132,.67)]),c,"enamel",15)
	for j in 10:plant(f*Vector3(.135*cos(j*2.4),.746+dice.randf()*.042,.135*sin(j*2.4)),.269,j%4!=1)
	plant(f.origin+U*.8,.31,true)
	obstacle(f.origin,.154,7)

func college(f: Transform3D) -> void:
	wing(pos(f,13.105,0,-9.6),104.41,19.21,10.66,CREAM,PINE,1.484)
	wing(pos(f,-33.01,.003,11.63),29.34,33.42,10.65,CREAM,PINE,1.41)
	back(pos(f,13.105,0,-19.206,PI),104.41,3,28)
	back(pos(f,65.31,0,-9.6,PI*.5),19.19,3,4)
	back(pos(f,-33.01,0,28.34),29.32,3,8)
	back(pos(f,-47.679,0,11.63,-PI*.5),33.39,3,9)
	back(pos(f,-18.34,0,14.18,PI*.5),28.36,3,7)
	for span in [[-18.33,-3.85,4],[3.85,65.31,17]]:
		var width: float = (span[1]-span[0])/span[2]
		for i in span[2]:
			var x: float = span[0]+width*(i+.5)
			part(f,Vector3(x,.41,.057),width-.97,10.2,.134,Color("ded1ba"),"cassette")
			part(f,Vector3(x-width*.5,.414,.115),1.013,10.23,.42,COCOA,"cassette")
			for j in 3:
				var clear := 2.45 if j==0 else 1.94
				window(pos(f,x,.682+j*3.58,.151),width-1.11,clear,3,clear-.49)
				if j and i%3!=2:ac(pos(f,x-.764,1.16+j*3.58,.402))
	part(f,Vector3(64.93,.426,.09),.686,10.21,.38,COCOA,"cassette")
	# Rose-coloured glazed stairwell above the pair of entrance doors.
	riser(pos(f,0,0,.32),7.61,4.23,11.87,1.51,.92)
	flight(f,8.994,2.11,1,.115,Color("aba09a"),false)
	doors(pos(f,0,.115,.121),2.34,3.376,2)
	for s: int in [-1,1]:
		doors(pos(f,2.282*s,.115,.121),2.22,3.376,2)
		part(f,Vector3(s*3.698,.091,1.92),.677,3.36,.664,COCOA,"cassette")
		part(f,Vector3(s*3.698,3.31,1.92),.795,.256,.796,CREAM)
		rect(pos(f,3.698*s,0,1.92),.688,.683)
	part(f,Vector3(0,3.48,1.212),9.374,1.177,2.71,FRAME,"cassette")
	inscription(pos(f,0,4.076,2.586),"ЛЕНИНОГОРСКИЙ НЕФТЯНОЙ ТЕХНИКУМ",8.84,.432,Color("baa57c"))
	entry_light(f,-2.,3.422,1.61)
	entry_light(f,2.,3.422,1.61)
	ac(pos(f,3.24,5.032,.657))
	ac(pos(f,-3.24,5.032,.657))
	for x: float in [-3.02,1.43,1.94,2.46,3.01]:vase(pos(f,x,.115,2.204),absf(x)>2.98)
	var garden := pos(f,0,0,26.963)
	part(garden,-U*.093,7.83,.246,7.73,Color("423324"),"stone")
	for i in 4:
		var e := pos(garden,0,0,0,PI*.5*i)
		part(e,Vector3(0,-.17,3.89),7.91,.367,.115,Color("aca398"),"stone")
		part(e,Vector3(0,.173,3.89),7.904,.048,.125,Color("c4bcb0"),"stone")
	for i in 29:
		for j in 29:
			var x := (i-14+dice.randf()*.52)*.25
			var z := (j-14+dice.randf()*.56)*.25
			if x*x+z*z<.33:continue
			plant(garden*Vector3(x,.139,z),dice.randf_range(.372,.53),maxf(absf(x),absf(z))>2.66 or (i+j)%5==0)
	rect(garden,7.894,7.902)
	var p := garden.origin
	rod(p,p+U*7.776,.106,ALU,"steel",11,.061)
	rod(p,p+U*.584,.215,ZINC,"steel",14,.18)
	for i in 3:
		var basis := garden.basis * Basis(U,TAU*i/3.)
		var b := p+U*7.453
		var a := b+basis*Vector3(1.359,1.232,0)
		pipe([b,b+basis.x*.26+U*.482,b.lerp(a,.631)+U*.096,a],.037,ALU,"steel")
		rod(b-U*1.11,b.lerp(a,.714),.021,ZINC)
		ball(a,Vector3(.54,.137,.188),ZINC,"enamel",12,basis*Basis(B,.391))
		ball(a-U*.065,Vector3(.439,.128,.16),FRAME,"lamp",12,basis*Basis(B,.391))
	t.lamp_pos.append(p+U*8.331)

func pump(f: Transform3D) -> void:
	# Two external cranks, narrow white Samson posts, and a wire bridle
	# running around the profiled yellow horsehead of the museum exhibit.
	var red := Color("c23a2b")
	var yellow := Color("eabf31")
	var green := Color("048056")
	var gray := Color("c9cfc8")
	part(f,Vector3(0,-.362,0),4.268,1.466,2.06,Color("9d5349"),"cassette")
	part(f,Vector3(0,1.092,0),4.316,.088,2.105,Color("aea39a"),"stone")
	rect(f,4.31,2.071)
	part(f,Vector3(-.171,1.188,0),3.832,.15,1.431,gray,"enamel")
	part(f,Vector3(-.347,1.32,0),.633,.645,.656,gray,"enamel")
	rod(f*Vector3(-.349,2.14,-.459),f*Vector3(-.349,2.14,.459),.506,gray,"enamel",24)
	var a := f*Vector3(.777,3.785,0)
	var fn := f.basis.z
	for s: int in [-1,1]:
		var v := fn*s
		for end: int in [-1,1]:
			var b := f*Vector3(.799+end*.563,1.332,s*.558)
			rod(b,a+v*.214,.083,gray,"enamel",8,.063)
			rod(b+U*.141,a-v*.174,.039,gray)
		rod(f*Vector3(.245,1.434,s*.532),f*Vector3(1.301,1.434,s*.532),.066,gray)
		var k := pos(f,-.347,2.196,.55*s)
		part(k,Vector3(0,-.143,0),1.122,.286,.147,red,"enamel")
		rod(k.origin-v*.14,k.origin+v*.18,.164,ALU,"steel",12)
		for m: int in [-1,1]:
			var c := k.origin+k.basis.x*(m*.571)
			ring(c,fn,.207,.079,red,"enamel",20)
			rod(c+v*.058,c+v*.092,.034,ZINC,"steel",7)
		var b := f*Vector3(-.733,1.714,s*.749)
		var q := f*Vector3(-.941,3.694,s*.612)
		rod(b,q,.079,green,"enamel",8,.066)
		rod(q-v*.59,q+v*.098,.115,red,"enamel",13)
		rod(q+v*.09,q+v*.148,.071,ZINC,"steel")
		rod(b,b+U*.779,.076,green,"enamel",8)
		rod(b+U*.502-v*.207,b+U*.502+v*.052,.113,green)
		ball(a+v*.241,Vector3(.576,.383,.082),green,"enamel",18,f.basis*Basis(B,-.418))
		var core := f*Vector3(-1.228,2.161,.348*s)
		ring(core,fn,.36,.065,gray,"enamel",19)
		rod(core-v*.282,core+v*.088,.108,ZINC,"steel",12)
		for j in 6:
			rod(core,core+f.basis*(R.rotated(B,j*TAU/6.)*.355),.028,gray)
		for i: int in [-1,1]:
			rod(core+U*(.357*i),f*Vector3(-1.833,1.684,s*.344)+U*(.13*i),.013,SLATE)
	part(f,Vector3(-1.829,1.338,0),.373,.219,.769,gray,"enamel")
	rod(f*Vector3(-1.829,1.662,-.397),f*Vector3(-1.829,1.662,.402),.186,ZINC,"steel",18)
	var bar := f*Transform3D(Basis(B,.153),Vector3(.141,3.882,0))
	part(bar,Vector3(0,-.179,0),3.035,.358,.206,gray,"enamel")
	for j: int in [-1,1]:part(bar,Vector3(0,j*.171,0),3.127,.039,.368,gray,"enamel")
	var arc := PackedVector3Array()
	var hub := bar*Vector3(1.457,0,0)
	for i in 18:
		var theta := -.754+i*.091
		var point := bar*Vector3(1.031+1.031*cos(theta),1.012*sin(theta),0)
		arc.append(point)
		rod(hub,point,.097,yellow,"enamel",7,.095)
	for s: int in [-1,1]:
		var face := hub+fn*(s*.136)
		for i in 17:
			var p := arc[i]+fn*(s*.132)
			var q := arc[i+1]+fn*(s*.132)
			if s<0:
				t.quad("enamel",face,q,p,p,yellow,Rect2(0,0,.6,.1))
			else:
				t.quad("enamel",face,p,q,q,yellow,Rect2(0,0,.6,.1))
		rod(face,face+fn*(s*.038),.211,FRAME,"enamel",18)
		rod(face,face+fn*(s*.063),.065,SLATE,"enamel",10)
	var end_pt := arc[7]-U*2.683
	rod(arc[7],end_pt,.019,ZINC,"steel")
	rod(end_pt-U*1.38,end_pt,.048,green,"enamel",10)
	rod(end_pt-U*.138,end_pt+U*.124,.123,red,"enamel",10)
	obstacle(end_pt,.137,8)

func kai(f: Transform3D) -> void:
	var cream := Color("e2cda6")
	var aqua := Color("d9cbae")
	var roof := Color("858e90")
	var blue := Color("144983")
	wing(pos(f,22.03,0,-6.544),71.044,13.09,10.968,cream,roof,.36)
	wing(pos(f,2.7,.002,-23.829),15.221,21.556,10.96,cream,BURGUNDY,.724)
	wing(pos(f,51.145,.004,-16.11),12.768,6.012,10.935,cream,roof,.306)
	back(pos(f,27.56,0,-13.106,PI),34.492,3,10)
	back(pos(f,-9.214,0,-13.106,PI),8.35,3,2)
	back(pos(f,2.7,0,-34.613,PI),15.125,3,4)
	back(pos(f,-4.917,0,-23.84,-PI*.5),21.42,3,6)
	back(pos(f,10.328,0,-23.84,PI*.5),21.42,3,6)
	back(pos(f,-13.514,0,-6.539,-PI*.5),13.074,3,3)
	back(pos(f,57.556,0,-9.561,PI*.5),19.09,3,5)
	back(pos(f,51.135,0,-19.142,PI),12.734,3,3)
	part(f,Vector3(22.017,-1.013,.079),71.02,1.957,.164,COCOA,"brick")
	# May 2025: three-part windows about 2.7 m apart in a smooth cream wall,
	# each with a pale green panel below it.
	var apron := Color("b3c8b6")
	for j in 26:
		var x := -11.9+j*2.71
		for i in 3:
			if not i and absf(x)<5.9: continue
			window(pos(f,x,1.42+3.335*i,.06),1.68,2.02,3,1.42)
			part(f,Vector3(x,.66+3.335*i,.03),1.86,.72,.06,apron,"enamel")
	for i in [1,2]:part(f,Vector3(22.,.5+3.335*i,.04),71.02,.07,.1,aqua)
	for s: int in [-1,1]:
		part(f,Vector3(s*5.405,.242,2.569),.219,3.717,.224,FRAME,"enamel")
		rect(pos(f,5.405*s,0,2.569),.226,.233)
		doors(pos(f,4.018*s,.913,.28),3.639,2.984,4)
		rod(f*Vector3(1.882*s,3.992,1.581),f*Vector3(.986*s,5.918,3.439),.031,FRAME)
		var flag := f*Transform3D(Basis(U,-.441*s)*Basis(B, .169*s),Vector3(s*1.151,5.422,3.131))
		for i in 3:
			part(flag,Vector3(.546*s,-.22*i,.076*i),1.094,.235,.034,([CHALK,blue,BURGUNDY] if s<0 else [Color("268246"),CHALK,BURGUNDY])[i])
	for s: int in [-1,1]:
		part(f,Vector3(s*1.6,.899,2.569),.217,3.111,.226,FRAME,"enamel")
		rect(pos(f,1.60*s,0,2.569),.228,.233)
	flight(f,10.53,2.591,6,.152,Color("9e988b"))
	doors(pos(f,0,.913,.289),3.948,2.977,4,FRAME,.659)
	part(f,Vector3(0,3.812,1.521),11.75,.297,3.295,FRAME)
	var fascia := f*Transform3D(Basis(R,-.317),Vector3(0,4.002,3.21))
	part(fascia,Vector3.ZERO,11.771,1.183,.213,BURGUNDY,"metal")
	entry_light(f,-1.78,3.746,2.01)
	entry_light(f,1.78,3.746,2.01)
	# The panorama shows no boards on the wall. A plate beside the doors is
	# an estimate, so is the exact place of the small red and white sign.
	var plate := pos(f,5.92,2.05,.05)
	part(plate,Vector3.ZERO,.54,.52,.03,blue,"enamel")
	letters("КНИТУ-КАИ",pos(plate,0.,.36,.022),.44,.09,CHALK,.008)
	letters("Лениногорский филиал",pos(plate,0.,.17,.022),.46,.045,CHALK,.008)
	var stele := pos(f,8.6,0.,8.4)
	stele.origin=t.gy(stele.origin.x,stele.origin.z)
	part(stele,Vector3(0.,-.2,0.),1.25,.42,.5,Color("c9c6bf"),"stone")
	for s: int in [-1,1]:
		var arm := stele*Transform3D(Basis(B,-s*.5),Vector3(0.,.22,.05*s))
		part(arm,Vector3(0.,0.,0.),.24,1.15 if s>0 else .85,.07,FRAME,"enamel")
	for i in 4:
		var flame := stele*Transform3D(Basis(B,.32-.2*i),Vector3(-.2+.1*i,.62,.0))
		part(flame,Vector3.ZERO,.13,.78-.13*absf(i-1.),.05,Color("cf3526") if i%2 else Color("e2653a"),"enamel")
	rect(stele,1.2,.5)

func office(f: Transform3D) -> void:
	var light := Color("dac5ab")
	var seal := Color("615656")
	var base := Color("89878a")
	wing(pos(f,0,0,-8.512),61.878,17.027,11.489,light,BURGUNDY,.087)
	wing(pos(f,23.765,.001,-33.112),14.341,32.243,11.476,light,BURGUNDY,1.837)
	back(pos(f,-30.958,0,-8.517,-PI*.5),17.046,3,4)
	back(pos(f,30.949,0,-8.6,PI*.5),17.2,3,5)
	back(pos(f,30.949,0,-37.4,PI*.5),23.6,3,6)
	back(pos(f,-7.161,0,-17.046,PI),47.526,3,11)
	back(pos(f,16.584,0,-33.116,-PI*.5),32.212,3,8)
	back(pos(f,23.766,0,-49.243,PI),14.323,3,4)
	part(f,Vector3(0,-1.483,.075),61.892,2.513,.219,base,"stone")
	for span in [[-30.43,30.55,16]]:
		var width: float = (span[1]-span[0])/span[2]
		for i in span[2]:
			var x: float = span[0]+width*(i+.5)
			part(f,Vector3(x,1.016,.134),2.127,10.343,.163,Color("827a6b"),"cassette")
			for s: int in [-1,1]:
				part(f,Vector3(x+s*1.283,1.02,.148),.428,10.32,.382,Color("dcc69a"),"cassette")
				part(f,Vector3(x+s*1.04,1.02,.15),.07,10.32,.36,Color("6d4a37"),"enamel")
			for j in 3:
				window(pos(f,x,1.281+j*3.436,.217),1.976,2.033,3,1.525)
			for k in 10:
				part(f,Vector3(x-.91+k*.204,1.279,.394),.017,2.047,.018,SLATE,"steel")
			if x>-14.931:
				part(f,Vector3(x,11.541,-1.463),1.811,2.141,2.391,MARBLE)
				window(pos(f,x,11.749,-.266),1.647,1.732,2,1.292)
				part(f,Vector3(x,13.666,-1.568),2.041,.121,2.774,ALU)
	var roof := f*Transform3D(Basis(R,-.929),Vector3(7.997,11.609,.206))
	part(roof,Vector3.ZERO,46.085,3.053,.237,BURGUNDY,"metal")
	part(f,Vector3(7.997,13.763,-8.522),46.11,.095,12.722,BURGUNDY,"metal")
	part(f,Vector3(7.997,11.592,-9.619),46.072,2.157,13.967,BURGUNDY,"metal")
	# Upper storey is a glazed lookout with a rounded tin canopy.
	var loft := pos(f,-22.961,11.572,0)
	part(loft,Vector3(0,0,-7.812),15.989,2.68,15.426,base)
	window(pos(loft,0,.108,-.079),15.618,2.516,13,1.88,ALU,.139)
	for j in 16:
		var x := (j-7.5)
		var y := 2.612+1.654*sqrt(maxf(0.,1.-pow(x*.125,2.)))
		part(loft,Vector3(x,2.591,-7.821),1.,y-2.59,15.824,BURGUNDY,"metal")
		var slant := loft*Transform3D(Basis(B,-x*.029),Vector3(x,y,-7.801))
		part(slant,Vector3.ZERO,1.042,.127,16.34,BURGUNDY,"metal")
	var a := loft.origin
	rod(a+U*3.997,a+U*4.637,.857,BURGUNDY,"metal",24,.658)
	rod(a+U*4.638,a+U*6.264,.122,ZINC,"steel")
	ball(a+U*5.61,Vector3(.178,.559,.342),Color("138655"),"enamel")
	# The porch faces the boulevard, on the north-eastern side (aerial picture).
	var ent := pos(f,30.95,0,-21.4,PI*.5)
	window(pos(ent,0,3.681,.179),6.964,7.519,6,3.693,ALU)
	for j in 4:part(ent,Vector3(0,5.247+j*1.263,.29),7.02,.058,.094,ALU,"enamel")
	part(ent,Vector3(0,8.514,.359),4.71,1.317,.089,FRAME)
	letters("ТАТНЕФТЬ",pos(ent,0,9.185,.444),3.69,.502,Color("177748"))
	letters("НЕФТЕГАЗОДОБЫВАЮЩЕЕ",pos(ent,0,8.138,.334),5.17,.239,CHALK)
	letters("УПРАВЛЕНИЕ",pos(ent,0,7.732,.334),2.855,.247,CHALK)
	letters("«ЛЕНИНОГОРСКНЕФТЬ»",pos(ent,0,7.191,.335),6.436,.418,FRAME)
	flight(ent,11.011,1.75,3,.17,Color("836358"),false)
	part(ent,Vector3(0,0,.76),10.828,1.179,1.52,COCOA,"cassette")
	part(ent,Vector3(0,1.092,.77),10.806,3.217,1.54,SLATE)
	rect(pos(ent,0,0,.79),10.885,1.62)
	window(pos(ent,0,1.128,1.57),10.63,3.046,11,2.146)
	for i in 2:part(ent,Vector3(0,1.832+.713*i,1.66),10.68,.056,.1,FRAME)
	for s: int in [-1,1]:
		var side := pos(ent,s*5.406,0,.79,PI*.5*s)
		window(pos(side,0,1.131,0),1.45,3.072,2,2.145)
		doors(pos(ent,s*4.46,.51,1.73),1.57,2.244,2,COCOA,.918)
		entry_light(ent,4.46*s,4.246,1.98)
	part(ent,Vector3(0,4.312,1.4),11.732,.649,2.8,Color("211d1e"),"enamel")
	letters("НГДУ    «ЛЕНИНОГОРСКНЕФТЬ»",pos(ent,0,4.657,2.83),8.297,.338,Color("70b783"),.018)
