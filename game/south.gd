extends "res://game/commercial.gd"
## Buildings south of the railway approaches, in the same metric frames as tools/south.py.
const ARENA := 1119334320
const SAPPHIRE := Color("14437d")
const DEEP_BLUE := Color("113a70")
const SKY := Color("2468a2")
const CARMINE := Color("bc1424")
const SUN := Color("f5bf21")
const SILL := Color("323541")
const GREY := Color("83828a")
const IVORY := Color("e2dcd7")
const POWDER := Color("b8c5cc")
const ICE := Color("f7f9fa")
const AQUA := Color("2fabae")
const BAND := [0,2,1,1,3,2,4,0,1,2,1,3,0,2,4]
const PALETTE := [SAPPHIRE, ICE, POWDER, Color("f3e5b4"),Color("e4eaeb")]
const RADIUS := 38.608
const ARC := .3961
const RIM := RADIUS*sin(ARC)
const FAR_Z := 46.655-RADIUS*(1.-cos(ARC))
var hedge:=[]

func build() -> void:
	materials(2112)
	rink(Transform3D(Basis(U,2.278),Vector3(153.98,12.37,1556.19)))
	youth(Transform3D(Basis(U,2.2189),Vector3(-932.5424,59.81,1946.2669)))
	t.many(t.hedge,hedge,[],194.)

# Follow the bow in plan, preserving the panel widths and glass mullions.
func curved(f:Transform3D,theta:float,level:float=.0,extra:=.0)->Transform3D:
	return pos(f,(RADIUS+extra)*sin(theta),level,46.655-RADIUS+(RADIUS+extra)*cos(theta),theta)

func rink(f:Transform3D)->void:
	var collision:=PackedVector2Array()
	const HALF_WIDTH:=22.008
	var length_:=FAR_Z+46.66
	var hall:=pos(f,0,0,(FAR_Z-46.66)*.5)
	part(hall,-U*1.41,44.013,13.264,length_,POWDER,"metal")
	part(hall,-U*2.813,44.068,3.575,length_+.044,SLATE,"stone")
	part(hall,U*11.794,44.163,.251,length_+.252,FRAME,"metal")
	part(hall,U*12.029,44.197,.088,length_+.271,SILL,"steel")
	# Stair towers at either side of the main doors.
	var wing:=HALF_WIDTH-RIM
	var mid:=(HALF_WIDTH+RIM)*.5
	collision.append(Town.v2(f*Vector3(-HALF_WIDTH,0,-46.66)))
	collision.append(Town.v2(f*Vector3(-HALF_WIDTH,0,FAR_Z)))
	for i in 31:
		collision.append(Town.v2(curved(f,ARC*(i-15.)/15.).origin))
	collision.append(Town.v2(f*Vector3(HALF_WIDTH,0,FAR_Z)))
	collision.append(Town.v2(f*Vector3(HALF_WIDTH,0,-46.66)))
	t.block(collision)
	for s:int in [-1,1]:
		var stair:=pos(f,s*mid,0,FAR_Z)
		part(stair,Vector3(0,.757,-.139),wing,12.33,.429,SAPPHIRE,"cassette")
		part(stair,Vector3((wing*.5-.593)*s,.731,.073),1.221,11.027,.158,ICE,"cassette")
		part(stair,Vector3(.0,11.728,.073),wing+.031,1.375,.158,ICE,"cassette")
		part(stair,Vector3(.0,13.09,.048),wing+.092,.114,.278,ALU,"steel")
		for y in 4:
			var pane_frame:=pos(stair,-.991*s,.831+2.724*y,.137)
			window(pane_frame,1.948,2.686,2,1.724 if y%2==0 else .981,FRAME)
		var side:=pos(hall,HALF_WIDTH*s,0,0,s*PI*.5)
		sidewall(side,length_,s)
		for p in [pos(stair,1.65*s,11.491,.196),curved(f,.237*s,11.653,.145)]:
			var tip:Vector3=p*Vector3(-.564*s,-.694,1.253)
			rod(p.origin,tip,.05,SILL,"enamel",8)
			rod(p.origin-U*.672,p.origin.lerp(tip,.721),.027,ALU,"steel",7)
			ball(tip,Vector3(.217,.074,.129),ALU,"steel",11,p.basis)
			ball(tip-U*.037,Vector3(.167,.06,.114),FRAME,"lamp",11,p.basis)
			t.small_lamp(tip-U*.671,.517)
	backwall(pos(f,0,0,-46.69,PI))
	# Lower black plinth, sweep of windows, blue belt, two courses of coloured cladding.
	for i in 30:
		var theta:=(i-14.5)*ARC/15.
		var q:=curved(f,theta)
		var width:=2.*RADIUS*tan(ARC/30.)
		var tone:Color=PALETTE[BAND[absi(i-15) if i>=15 else 14-i]]
		if i<15 and i in [3,11]:tone=SKY if i==3 else ICE
		part(q,Vector3(0,.732,-.216),width+.012,3.105,.438,ICE,"cassette")
		if i not in range(12,18):
			part(q,Vector3(0,-1.2,-.192),width+.016,1.955,.419,SLATE,"stone")
			if i not in [3,5,7,22,24,26]:
				window(pos(q,0,.839,.02),width-.093,2.65,1,2.145,FRAME)
		part(q,Vector3(0,3.713,-.147),width+.017,1.433,.465,SAPPHIRE,"cassette")
		part(q,Vector3(0,5.121,-.117),width+.009,6.882,.249,tone,"enamel")
		part(q,Vector3(0,7.994,.015),width+.014,.032,.048,ALU,"steel")
		part(q,Vector3(-width*.5,5.146,.012),.011,6.841,.008,ALU,"steel")
		part(q,Vector3(0,11.987,-.229),width+.024,1.408,.663,ICE,"cassette")
		part(q,Vector3(0,13.359,-.136),width+.031,.093,.523,ALU,"steel")
		# Roof cap between the straight hall and the bowed facade.
		var d:=pos(q,0,12.054,-2.085)
		part(d,Vector3.ZERO,width+.017,1.218,3.852,FRAME,"metal")
		if i%2==0:
			var p:=curved(f,(i-15.)*ARC/15.,13.438,-.119).origin
			var b:=curved(f,(i-13.)*ARC/15.,13.438,-.119).origin
			rod(p,p+U*.324,.024,ALU,"steel")
			rod(p+U*.319,b+U*.319,.026,ALU,"steel")
		var sill:=q*Vector3(0,5.156,.136)
		if i%5==1:t.small_lamp(sill+q.basis.z*.732,.526)
	for s:int in [-1,1]:
		var last:=curved(f,s*ARC,5.126)
		var cover:=pos(last,-.071*s,.0,-1.981,s*PI*.5)
		part(cover,Vector3.ZERO,4.07,8.262,.12,ICE,"cassette")
	inscription(curved(f,-.202,12.757,.341),"ЛЕДОВЫЙ ДВОРЕЦ",9.781,.756,SKY)
	inscription(curved(f,.0,12.716,.236),"НЕФТЯНИК",5.689,.924,CARMINE)
	inscription(curved(f,.189,12.735,.363),"БОЗ САРАЕ",6.744,.781,SAPPHIRE)
	skater(curved(f,-.182,9.081,.136),true)
	skater(curved(f,.159,9.083,.134),false)
	porch(pos(f,.0,.0,46.674))
	gardens(f)

func sidewall(f:Transform3D,length_:float,s:int)->void:
	var end_:=length_*.5
	part(f,Vector3(0,.762,.084),length_,1.077,.161,SAPPHIRE,"cassette")
	part(f,Vector3(0,10.452,.097),length_,1.236,.195,SKY,"cassette")
	for j in 17:
		var q:=pos(f,s*(end_-.553-j*(length_-1.112)/16.),.0,.102)
		part(q,U*.737,.832,11.154,.121,ICE if j%4 else SAPPHIRE,"cassette")
		if j in [1,2,3]:
			for k in 2:
				window(pos(q,2.77*s,2.07+k*3.955,.007),2.765,2.858,3,2.074,FRAME)
		if j in [4,14]:
			var door:=pos(q,2.721*s,.0,.036)
			doors(door,2.349,2.811,2,SAPPHIRE,2.21)
			part(door,Vector3(.0,3.015,.733),3.731,.173,1.882,ICE,"metal")
			for hand in [-1,1]:
				var p:=door*Vector3(1.524*hand,3.983,.061)
				rod(p,p+door.basis.z*1.461-U*.872,.042,ZINC,"steel")
		if j%4==0:
			var p:=q*Vector3(-.327,.066,.195)
			pipe([p+f.basis.z*.242,p+U*.337,p+U*11.772,p+U*12.01-f.basis.z*.19],.079,ALU,"steel",9)
			for k in 4:
				ring(p+U*(1.346+2.878*k),U,.085,.014,SLATE)
			part(q,Vector3(.715,6.771,.126),.504,.158,.234,DARK,"steel")
			part(q,Vector3(.715,6.731,.188),.414,.053,.141,ICE,"lamp")
	part(f,Vector3(-s*(end_-1.928),11.402,-.32),4.159,1.691,.909,ICE,"cassette")

func backwall(f:Transform3D)->void:
	part(f,Vector3(0,10.082,.031),44.13,1.74,.178,SAPPHIRE,"cassette")
	for k in 7:
		var q:=pos(f,(k-3.)*6.79,.0,.135)
		part(q,Vector3(0,.747,.0),.748,11.031,.134,ICE,"cassette")
		if k in [2,3,4]:
			var frame_:=pos(q,.0,.0,.074)
			part(frame_,Vector3(.0,0,.0),4.866,4.569,.262,SILL,"steel")
			part(frame_,Vector3(.0,.0,.155),4.513,4.31,.122,ALU,"metal")
			for j in 13:
				part(frame_,Vector3(.0,.23+j*.319,.236),4.465,.026,.057,ZINC,"steel")
			part(frame_,Vector3(0,4.709,.752),5.646,.114,1.889,POWDER,"metal")
		elif k in [1,5]:
			for j in 2: window(pos(q,0,1.238+j*4.297,.004),3.816,1.736,4,1.115,ALU)

func porch(f:Transform3D)->void:
	part(f,Vector3(.0,-.478,.996),13.463,.646,2.844,Color("d4c8b9"),"stone")
	t.add_deck(pos(f,0,0,.996),13.5,2.85,f.origin.y+.168)
	for i in 2:
		var face:=pos(f,-1.351+i*2.702,.168,.034)
		doors(face,2.265,3.374,2,FRAME,.176,2.629)
		part(face,Vector3(1.337,0,.047),.393,3.621,.19,ICE,"cassette")
	part(f,Vector3(.0,3.771,.747),12.556,1.409,2.985,DEEP_BLUE,"cassette")
	part(f,Vector3(.0,3.693,.911),12.381,.085,2.59,FRAME,"enamel")
	for i in 5:
		var point:=f*Vector3((i-2)*2.818,.181,1.981)
		rod(point,point+U*3.56,.225,SAPPHIRE,"enamel",16)
		rod(point,point+U*.089,.263,ZINC,"steel",16)
		ring(point+U*3.453,U,.243,.023,ALU)
		obstacle(point,.229)
	for side in [-1,1]:
		inscription(pos(f,2.015*side,4.459,2.287),"ВХОД" if side<0 else "КЕРҮ",1.922,.569,FRAME)
		entry_light(f,side*1.456,3.661,1.225)
		entry_light(f,side*4.172,3.661,1.21)
		var sign_:=pos(f,side*3.241,1.307,.071)
		part(sign_,Vector3.ZERO,.636,.91,.106,ICE,"enamel")
		part(sign_,U*.728+B*.062,.556,.142,.022,SKY,"enamel")
		for k in 6:
			part(sign_,Vector3(.0,.166+.083*k,.069),.451,.027,.014,ALU)
		var lean:=pos(f,side*6.829,.0,1.154,PI*.5*side)
		for j in 9:
			var q:=pos(lean,.0,.0,(j+.5)*.371)
			var h:=.168*(9-j)/9.
			part(q,-U*.291,2.407,.291+h,.379,Color("c4b8ac"),"stone")
			t.add_deck(q,2.403,.377,q.origin.y+h)

func gardens(f:Transform3D)->void:
	var flower:=preload("res://game/markers.gd").new(t)
	flower.rng.seed=21038
	for side in [-1,1]:
		flower.border(f,side*13.087,52.196,13.07,3.841,.156,1.)
		for i in 18:
			var q:=pos(f,side*(7.077+i*.703),0,49.76)
			hedge.append(q.rotated_local(U,i*2.73).scaled_local(Vector3(.866,.616,.851)))
		for i in 6:
			var q:=pos(f,side*23.4,0,38.126-i*13.663)
			q.origin=t.gy(q.origin.x,q.origin.z)
			if i in [1,4]:
				t.d.benches.append({name="",x=q.origin.x,z=q.origin.z,dx=q.basis.x.x*side,dz=q.basis.x.z*side,view=0})
	t.many(preload("res://game/boulevard.gd").blossoms(),flower.blooms,flower.colours,136.)

# Sheet-metal figures on the facade. The outlines use metre coordinates in the tangent plane.
func cutout(f:Transform3D,outline:PackedVector2Array)->void:
	var ids:=Geometry2D.triangulate_polygon(outline)
	assert(not ids.is_empty())
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	for i in outline:
		a.append(f*Vector3(i.x,i.y,.047))
		b.append(f*Vector3(i.x,i.y,-.014))
	for k in range(0,ids.size(),3):
		var x:=ids[k]
		var y:=ids[k+1]
		var z:=ids[k+2]
		t.quad("enamel",a[x],a[y],a[z],a[z],CARMINE,Rect2(0,0,.481,.481))
		t.quad("enamel",b[y],b[x],b[z],b[z],CARMINE,Rect2(0,0,.481,.481))
	for k in outline.size():
		var j:=(k+1)%outline.size()
		t.quad("enamel",b[k],b[j],a[j],a[k],CARMINE,Rect2(0,0,.412,.12))

func skater(f:Transform3D,hockey:bool)->void:
	if hockey:
		cutout(f,PackedVector2Array([
			Vector2(-.87,.42),Vector2(-1.04,.46),Vector2(-1.011,.648),Vector2(-.914,.948),Vector2(-.753,.946),
			Vector2(-.648,.637),Vector2(-.721,.541),Vector2(-.507,.285),Vector2(-.406,.147),Vector2(-.18,.117),
			Vector2(-.115,-.049),Vector2(-.163,-.142),Vector2(-.612,-.077),Vector2(-.881,.048),
			Vector2(-.797,-.291),Vector2(-.638,-.873),Vector2(-.468,-1.209),Vector2(-.392,-1.261),
			Vector2(-.425,-1.332),Vector2(-.69,-1.252),Vector2(-.97,-.912),Vector2(-1.223,-.334),
			Vector2(-1.274,-.607),Vector2(-1.481,-.808),Vector2(-1.614,-.718),Vector2(-1.751,-1.029),
			Vector2(-1.831,-1.021),Vector2(-1.736,-.626),Vector2(-1.528,-.524),Vector2(-1.473,-.167),
			Vector2(-1.441,.062),Vector2(-1.305,.247),Vector2(-1.393,.486),Vector2(-1.229,.751),Vector2(-1.027,.825)]))
		ball(f*Vector3(-.905,1.022,.0),Vector3(.326,.343,.066),CARMINE,"enamel",17,f.basis)
		var a:=f*Vector3(-.712,.253,.023)
		var b:=f*Vector3(.756,-.475,.023)
		var c:=f*Vector3(1.135,-.247,.023)
		pipe([a,b,c],.045,CARMINE,"enamel")
		rod(b,c,.072,CARMINE,"enamel",8)
	else:
		cutout(f,PackedVector2Array([
			Vector2(-.193,.977),Vector2(-.167,.72),Vector2(.159,.645),Vector2(.817,.401),
			Vector2(1.201,.323),Vector2(1.289,.227),Vector2(1.142,.158),Vector2(.643,.261),
			Vector2(.043,.399),Vector2(.205,-.077),Vector2(.348,-.239),Vector2(.814,-.572),
			Vector2(1.26,-1.043),Vector2(1.208,-1.12),Vector2(1.011,-1.057),
			Vector2(.555,-.692),Vector2(.236,-.535),Vector2(.382,-.981),Vector2(.698,-1.233),Vector2(.633,-1.284),
			Vector2(.388,-1.217),Vector2(.167,-.924),Vector2(-.066,-.558),Vector2(-.188,-.451),
			Vector2(-.257,-.157),Vector2(-.456,-.027),Vector2(-.414,.344),Vector2(-.417,.548),
			Vector2(-1.143,.735),Vector2(-1.282,.663),Vector2(-1.361,.788),Vector2(-1.24,.878),
			Vector2(-.615,.81),Vector2(-.468,.884),Vector2(-.495,1.142)]))
		ball(f*Vector3(-.327,1.052,.0),Vector3(.223,.282,.061),CARMINE,"enamel",16,f.basis)
		ball(f*Vector3(-.527,1.18,.0),Vector3(.116,.116,.063),CARMINE,"enamel",12,f.basis)

# Four classrooms around a lower central link. Coordinates are the measured corners,
# including the small offsets of the east and west blocks.
func youth(f:Transform3D)->void:
	for wing in [[-17.82,6.19,-3.99,18.375],[4.73,5.429,16.854,18.17],
			[-16.5,-18.31,-4.63,-5.22],[4.45,-18.38,17.825,-5.12]]:
		var width:float=wing[2]-wing[0]
		var depth:float=wing[3]-wing[1]
		var s:=signf(wing[0])
		var q:=pos(f,(wing[0]+wing[2])*.5,.0,(wing[1]+wing[3])*.5)
		shell(q,width,depth,8.448)
		if wing[1]>.0:main_wall(pos(q,0,0,depth*.5),width,s)
		else:windows(pos(q,0,0,depth*.5),width,3)
		windows(pos(q,0,0,-depth*.5,PI),width,3)
		var side:=pos(q,width*.5*s,.0,0,PI*s*.5)
		windows(side,depth,3)
		windows(pos(q,-width*.5*s,.0,0,-PI*s*.5),depth,2)
		for hand in [-1,1]:
			var p:=side*Vector3((depth*.5-.228)*hand,.128,.145)
			pipe([p+side.basis.z*.274,p+U*.231,p+U*8.15,p+U*8.248+side.basis.z*.239],.062,SILL,"enamel")
			for i in 4:ring(p+U*(.642+i*2.235),U,.067,.013,DARK,"steel")
		if wing[1]>0:ac(pos(side,width*.357,3.717,.253))
	var centre:=pos(f,-.804,0,-.331)
	shell(centre,13.263,14.416,7.284)
	for side in [-1,1]:
		var q:=pos(centre,side*6.632,0,0,PI*.5*side)
		windows(q,10.132,3)
		var g:=pos(f,side*8.789,0,19.429,PI*.5)
		t.d.benches.append({name="",x=g.origin.x,z=g.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,view=0})
		for k in 6:
			var p:=pos(f,side*(11.11+k*1.011),0,19.346,.716*k)
			hedge.append(p.scaled_local(Vector3(1.37,.943,1.203)))
		for i in 3:
			var p:=pos(f,side*15.764,0,21.13+i*1.121,.48*i)
			hedge.append(p.scaled_local(Vector3(1.37,.967,1.383)))
		var lamp:=pos(f,side*17.452,0,25.852,-PI*.5*side)
		var base:=lamp.origin
		var point:=base+U*5.56
		rod(base,point,.079,DARK,"enamel",8)
		var tip:=point+lamp.basis.z*1.227
		rod(point,tip,.071,DARK,"enamel",8)
		part(lamp,Vector3(.0,5.472,.784),.111,.079,.812,FRAME,"lamp")
		t.small_lamp(tip-U*.337,.734)
		obstacle(base,.112)
	var lobby:=pos(f,.37,.0,6.89)
	windows(pos(centre,0,0,-7.218,PI),8.,2)
	for s in [-1,1]:
		window(pos(lobby,1.268*s,4.729,.017),1.898,1.496,2,1.097,SILL)
		window(pos(lobby,2.411*s,.326,.124),2.251,2.687,2,2.281,SILL)
		entry_light(lobby,1.812*s,3.081,1.049)
		var post:=lobby*Vector3(3.612*s,.0,1.648)
		rod(post,post+U*3.217,.073,SILL)
		obstacle(post,.101)
	doors(pos(lobby,0,.341,.193),2.428,2.668,2,SILL,.15,2.234)
	flight(pos(lobby,0,0,.165),7.691,1.633,2,.168,SLATE,false)
	part(lobby,Vector3(.0,3.107,1.063),8.56,.374,2.844,SILL,"metal")
	part(lobby,Vector3(.0,3.37,2.37),7.611,1.175,.372,SUN,"enamel")
	inscription(pos(lobby,0,3.83,2.591),"ВЫСОТА",4.681,.402,SILL)
	letters("Ц Е Н Т Р",pos(lobby,0,4.281,2.599),2.414,.138,SILL,.017)
	decorative_walk(pos(f,.379,.0,22.435))

func shell(f:Transform3D,w:float,d:float,h:float)->void:
	part(f,-U*1.917,w+.086,2.425,d+.089,SLATE,"stone")
	part(f,U*.49,w,3.611,d,GREY,"cassette")
	part(f,U*4.095,w,h-4.096,d,IVORY,"cassette")
	part(f,U*(h-.178),w+.437,.218,d+.44,DARK,"metal")
	part(f,U*(h+.038),w+.894,.166,d+.898,SILL,"enamel")
	t.hip([f.origin.x,f.origin.z,w,d,-atan2(f.basis.z.x,f.basis.z.z)],f.origin.y+h+.195,Color("858992"))

func windows(f:Transform3D,w:float,n:int)->void:
	for j in n:
		var x:float=(j+.5-n*.5)*w/n
		for i in 2:
			var p:=pos(f,x,1.191+3.546*i,.021)
			window(p,2.236,2.139,3,1.397,SILL)
			part(p,Vector3(.0,2.128,.104),2.374,.116,.184,SLATE,"steel")

func main_wall(f:Transform3D,w:float,s:float)->void:
	for j in 2:
		var x:float=(w*.5-2.196-2.779*j)*s
		for i in 2:
			var q:=pos(f,x,1.949+i*3.46,.036)
			window(q,2.139,1.971,3,1.277,SILL)
			part(q,Vector3(.0,1.942,.106),2.243,.108,.186,SLATE,"steel")
			if i==0:
				part(q,Vector3(0,-.798,-.037),2.224,.834,.137,SILL,"steel")
				pane(pos(q,0,-.78,.045),2.085,.754,.0)
				for k in [-1,1]:
					part(q,Vector3(k*.343,-.785,.083),.058,.776,.057,SILL,"steel")
			if j==1:
				var p:=q*Vector3(-s*1.215,-.311,.092)
				rod(p,p+f.basis.z*.266,.021,ALU,"steel")
				ball(p+f.basis.z*.281,Vector3(.123,.078,.199),DARK,"paint",12,q.basis)
	for j in 11:
		var dx:=(-w*.5+.673+j*(w-1.346)/10.)*s
		for k in 6:
			var h:=1.844+k*.571+dice.randf_range(-.198,.138)
			if dx*s>w*.5-6.49 and (h<4.066 or h>5.19):continue
			if dice.randf()<.612:continue
			part(f,Vector3(dx,h,.018),.632,.096,.037,GREY if h>4.096 else IVORY,"enamel")
	if s<0:
		inscription(pos(f,2.942,5.966,.158),"ЯШЬЛӘР ҮЗӘГЕ",5.735,.534,FRAME)
		for q in [[.247,2.126,.661],[1.127,2.807,1.204],[2.46,4.048,1.663]]:
			part(f,Vector3(q[0],q[1],.074),q[2],q[2],.058,AQUA,"cassette")
	else:
		inscription(pos(f,-.826,4.569,.154),"МОЛОДЁЖНЫЙ ЦЕНТР",8.286,.454,FRAME)

func decorative_walk(f:Transform3D)->void:
	# Two longitudinal running bonds in a mixed tan and charcoal entrance apron.
	var tones:=[Color("bfb4a3"),Color("817f79"),Color("878279"),Color("b59f8b"),Color("9e988f")]
	part(f,-U*.581,15.683,.622,8.158,Color("756e66"),"stone")
	for row in 25:
		var n:=22+row%2
		for i in n:
			var edge:=row%2==1 and i in [0,n-1]
			var col:Color=tones[dice.randi()%tones.size()]
			var x:float=(i-(n-1)*.5)*.711
			if edge:x-=signf(x)*.17775
			var w:=.347 if edge else .702
			var q:=pos(f,x,.044,(row-12)*.325)
			var a:=q*Vector3(-w*.5,0,.158)
			var b:=q*Vector3(w*.5,0,.158)
			t.quad("stone",a,b,b-q.basis.z*.316,a-q.basis.z*.316,col,Rect2(q.origin.x,q.origin.z,w,.316))
	t.add_deck(f,15.683,8.158,f.origin.y+.044)
