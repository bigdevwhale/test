extends "res://game/civic.gd"
## Lenin Square and its colonnaded theatre. All distances in local metres.
const LIMESTONE := Color("ded8cb")
const WINDOW := Color("637e8a")
const COFFEE := Color("52392d")
const SILL := Color("9b8a80")
const ROOF := Color("6c3432")
const STONE := Color("b18c7b")
var base: Transform3D

func build() -> void:
	base=Transform3D(Basis(U,FACING),t.gy(41.03,768.33))
	theatre()
	pediment()
	stairs()
	monument()
	bust()
	walks()
	t.many(t.shape(bed_fence),bed_rows(),[],130.)

func floor_at(u: float,v: float) -> Transform3D:
	var q := base * Vector3(u,0,v)
	return Transform3D(base.basis,t.gy(q.x,q.z))

func theatre() -> void:
	# Two heights to the hall, with shallow projecting wings and fly tower behind.
	for item in [[33.64,-31.97,32.53,12.549],[36.89,-6.64,20.23,12.911],[10,-35.64,-31.12,10.865]]:
		var depth := float(item[2]-item[1])
		var height_ := float(item[3])
		var width := float(item[0])
		var hall := base.translated_local(B*((item[1]+item[2])*.5))
		block(hall,width,depth,height_)
		for s in [-1,1]:
			var wall := hall.translated_local(R*s*width*.5).rotated_local(U,s*PI*.5)
			var n:= int(depth/3.744)
			for i in n:
				var pos := wall.translated_local(R*depth*((i+.5)/n-.5))
				var z := (base.affine_inverse()*pos.origin).z
				if width<34 and z>-7 and z<21:continue
				for y in [2.302,6.113,9.743]:
					if y>9 and height_<11:continue
					if z< -10 and i%3==2:
						if y<3:part(pos,Vector3(0,1.746,.11),.594,9.747,.165,CHALK)
						continue
					if (i==1 or i==n-2) and y<3 and width>34:
						door(pos.translated_local(U*1.126))
						continue
					window(pos.translated_local(U*y),1.566,1.854,2,2)
			for side in [-1,1]:
				var end := wall.translated_local(R*side*(depth*.5-.4))
				part(end,Vector3(0,1.16,.192),.74,height_-2.016,.181,CHALK)
				part(end,Vector3(0,1.16,.192),.878,.42,.265,CHALK)
				rod(end*Vector3(.158,.033,.396),end*Vector3(.158,height_-.43,.396),.088,ZINC)
	# Tall side walls and pitched metal roof, visible from the viewing gallery.
	var ridge := base.translated_local(B*1.04)
	part(ridge,Vector3(0,12.438,0),27.667,1.109,64.241,LIMESTONE,"plaster")
	for sign_: float in [-1,1]:
		var f := ridge.translated_local(Vector3(sign_*7.45,15.151,.476)).rotated_local(B,-sign_*.257)
		part(f,Vector3.ZERO,15.47,.182,68.914,ROOF,"metal")
		for i in 41:
			part(f,Vector3(0,.153,-33.818+i*1.69),15.39,.082,.054,ROOF)
	part(ridge,Vector3(0,17.119,.476),.267,.22,68.98,ROOF,"metal")
	var wall := base.translated_local(B*32.54)
	# Three front doors, three high illuminated foyer bays, and paired outer windows.
	for x in [-8.019,-4.01,0,4.01,8.019]:
		var bay := wall.translated_local(R*x)
		if absf(x)<7.:
			window(bay.translated_local(U*5.13),2.735,6.192,3,4)
			door(bay.translated_local(U*1.129))
			part(bay,Vector3(0,4.213,.114),2.162,.126,.307,CHALK)
		else:
			for y in [1.804,5.697,9.648]:
				window(bay.translated_local(U*y),1.799,1.848,3,2)
	for x in [-14.013,-10.01,-6.012,-2.004,2.004,6.012,10.01,14.013]:
		var bay := wall.translated_local(R*x)
		part(bay,Vector3(0,1.13,.124),.892,11.07,.229,CHALK)
		part(bay,Vector3(0,1.13,.181),1.082,.49,.332,CHALK)
		part(bay,Vector3(0,11.728,.181),1.132,.515,.347,CHALK)
		lantern(bay.translated_local(Vector3(0,4.12,.315)))
		var col := base.translated_local(Vector3(x,1.112,35.157))
		column(col)
		obstacle(col.origin,.61)
	# Return facade and the stage door.
	for side in [-1,1]:
		var back := base.translated_local(B*-31.975).rotated_local(U,PI)
		for j in 3:
			for y in [2.06,5.929,9.741]:
				window(back.translated_local(Vector3(side*(7.54+j*3.403),y,0)),1.63,1.876,2,2)
	var rear := base.translated_local(B*-35.647).rotated_local(U,PI)
	door(rear.translated_local(U*.18))
	# Back entrance: a canopy on two piers, posters over the door, a tall stair window.
	part(rear,Vector3(0,3.42,1.35),6.6,.34,2.7,CHALK,"plaster")
	part(rear,Vector3(0,3.76,1.35),6.8,.07,2.9,SILL,"stone")
	for i in [-1,1]:
		var pier := rear.translated_local(Vector3(i*2.85,0,2.35))
		part(pier,-U*.4,.52,3.84,.52,CHALK,"plaster")
		rect(pier,.52,.52)
		part(rear,Vector3(i*2.05,1.35,.05),1.05,1.5,.05,Color("a8323a"),"enamel")
	window(rear.translated_local(U*7.05),2.3,4.7,3,4)
	for i in [-1,1]:
		for y in [2.12,5.42,8.003]:
			window(rear.translated_local(Vector3(i*2.965,y,0)),1.574,1.8,2,2)

func block(f: Transform3D,w: float,d: float,h: float) -> void:
	part(f,Vector3(0,-1.621,0),w+.08,2.787,d+.08,BASE,"stone")
	part(f,U*1.141,w,h-1.159,d,LIMESTONE,"plaster")
	part(f,U*1.1,w+.336,.126,d+.336,SILL,"stone")
	for i in 3:
		part(f,Vector3(0,h-.667+i*.233,0),w+.166+i*.283,.233,d+.166+i*.283,CHALK)
	part(f,U*h,w+.813,.137,d+.813,ROOF,"metal")
	rect(f,w,d)

func column(f: Transform3D) -> void:
	var shape := PackedVector2Array([Vector2(.732,.036),Vector2(.723,.16),Vector2(.674,.237),
		Vector2(.68,.283), Vector2(.601,.32),Vector2(.597,.391),Vector2(.549,.47),
		Vector2(.538,2.423),Vector2(.507,6.712),Vector2(.458,10.093),Vector2(.493,10.113),
		Vector2(.522,10.155),Vector2(.486,10.206),Vector2(.493,10.426),
		Vector2(.587,10.617),Vector2(.712,10.732),Vector2(.721,10.822)])
	part(f,Vector3.ZERO,1.473,.147,1.473,CHALK)
	lathe(f,shape,CHALK,"plaster",28)
	for level in [10.33,10.402,10.516]:
		ring(f*Vector3(0,level,0),U,.534,.029,CHALK)
	for i in 23:
		var col := f.rotated_local(U,i*TAU/23.)
		ball(col*Vector3(0,10.627,.618),Vector3(.067,.093,.047),CHALK,"paint",8,col.basis)
	part(f,U*10.812,1.398,.204,1.398,CHALK)
	part(f,U*11.016,1.604,.197,1.604,CHALK)

func window(f: Transform3D,w: float,h: float,n: int,m: int) -> void:
	part(f,Vector3(0,-.071,.036),w+.18,h+.166,.111,CHALK)
	part(f,Vector3(0,0,.109),w,h,.041,WINDOW,"window_glass")
	for i in range(1,n):part(f,Vector3((i*1./n-.5)*w,0,.139),.049,h,.063,MARBLE)
	for j in range(1,m):part(f,Vector3(0,j*h/m,.139),w,.045,.072,MARBLE)
	part(f,Vector3(0,h+.047,.13),w+.284,.143,.222,CHALK)
	part(f,Vector3(0,-.119,.15),w+.27,.129,.247,CHALK)

func door(f: Transform3D) -> void:
	part(f,Vector3(0,0,.051),1.959,2.911,.12,MARBLE)
	part(f,Vector3(0,0,.134),1.758,2.77,.124,COFFEE,"post")
	for s in [-1,1]:
		var leaf := f.translated_local(R*s*.411)
		part(leaf,Vector3(0,.057,.206),.806,2.137,.085,HONEY,"post")
		for y in [.177,1.144]:
			part(leaf,Vector3(0,y,.248),.598,.842,.022,WOOD,"post")
			part(leaf,Vector3(0,y+.045,.259),.517,.752,.032,HONEY,"post")
		part(leaf,Vector3(0,2.271,.208),.748,.428,.02,WINDOW,"window_glass")
		for u in [-.125,.125]:
			part(leaf,Vector3(u,2.271,.22),.038,.428,.03,WOOD)
		var handle := leaf.translated_local(Vector3(-s*.289,.762,.332))
		rod(handle.origin,handle.origin+U*.478,.024,GOLD,"steel")
		for y in [0,.478]:rod(handle.origin+U*y,handle*Vector3(0,y,-.089),.019,BRASS,"steel")

func lantern(f: Transform3D) -> void:
	part(f,Vector3(0,-.096,0),.128,.558,.095,DARK)
	part(f,Vector3(0,.259,.327),.047,.042,.663,DARK)
	var p:=f*Vector3(0,.183,.517)
	rod(p,p+U*.09,.24,METAL,"enamel",6,.079)
	rod(p-U*.337,p,.105,CHALK,"lamp",6,.174)
	rod(p-U*.431,p-U*.337,.047,DARK,"enamel",6,.131)
	for i in 6:
		var v:=Vector3(sin(i*TAU/6),0,cos(i*TAU/6))
		rod(p+v*.109-U*.342,p+v*.179,.016,METAL,"enamel",5)
	t.lamp_pos.append(p-U*.374+B*.25)

func pediment() -> void:
	var tr := base.translated_local(Vector3(0,12.213,34.413))
	part(tr,Vector3.ZERO,30.612,1.029,3.664,MARBLE,"plaster")
	for i in 4:
		part(tr,Vector3(0,.022+.918*i/3.,1.823+i*.05),30.683+.12*i,.114,.176,CHALK)
	for i in 49:
		part(tr,Vector3((i-24)*.633,1.134,1.966),.223,.235,.341,CHALK)
	part(tr,Vector3(0,1.347,0),31.396,.152,4.379,CHALK)
	var f := tr.translated_local(Vector3(0,1.476,2.098))
	var left := Vector3(-15.437,0,0)
	var right := Vector3(15.437,0,0)
	var apex := U*3.918
	t.quad("plaster",f*left,f*right,f*apex,f*apex,Color("d4cfc5"),Rect2(0,0,30.9,3.918))
	for s in [-1,1]:
		var ridge := f.translated_local(Vector3(s*7.854,1.979,0)).rotated_local(B,-s*.2513)
		part(ridge,Vector3(0,0,-2.085),16.33,.217,4.831,CHALK)
		part(ridge,Vector3(0,.204,-2.107),16.557,.119,5.096,ROOF,"metal")
		for j in 35:
			part(ridge,Vector3((j-17)*.448,-.151,.116),.18,.185,.229,CHALK)
			part(ridge,Vector3((j-17)*.448,-.198,.138),.24,.057,.235,MARBLE)
		# A wreath of plaster leaves, flanked by draped banners.
		var curve := PackedVector3Array()
		for j in 19:
			var a := lerpf(-1.331,.991,j/18.)
			var leaf := f.translated_local(Vector3(s*1.223*cos(a),1.828+1.379*sin(a),.089))
			curve.append(leaf.origin)
			for k in [-1,1]:
				ball(leaf*Vector3(.087*k,.037,.01),Vector3(.104,.243,.068),CHALK,"paint",8,leaf.basis*Basis(B,s*a-.387*k))
		pipe(curve,.068,MARBLE,"paint",7)
		for j in 10:
			var ribbon := f.translated_local(Vector3(s*(1.566+j*.43),1.153-j*.035+.143*sin(j*.91),.082))
			ball(ribbon.origin,Vector3(.398,.627-.031*j,.104),CHALK,"paint",10,ribbon.basis*Basis(B,-s*.935))
		for j in 14:
			var ornament := f.translated_local(Vector3(s*(1.123+j*.392),.37+.102*sin(j*1.89),.079))
			ball(ornament.origin,Vector3(.226,.082,.093),CHALK,"paint",8,ornament.basis*Basis(B,.267*cos(j*2.08)))
	# Central lyre in the portico relief.
	for s in [-1,1]:
		var arc := PackedVector3Array()
		for j in 14:
			var a := -1.571+j*.168
			arc.append(f*Vector3(s*.53*cos(a),1.841+.88*sin(a),.128))
		pipe(arc,.08,CHALK,"paint")
	part(f,Vector3(0,2.265,.142),1.124,.126,.133,CHALK)
	for j in 5:part(f,Vector3((j-2)*.138,1.121,.119),.031,1.143,.057,CHALK)

func stairs() -> void:
	var start := base.translated_local(B*32.415)
	for j in 8:
		var outer := 6.998-j*.39
		var tr := start.translated_local(B*outer*.5)
		var height_ := (j+1)*.141
		part(tr,U*(height_-.246),30.183,.223,outer,BASE,"stone")
		part(tr,U*(height_-.041),30.24,.041,outer+.021,SILL,"stone")
		t.add_deck(tr,30.246,outer+.021,tr.origin.y+height_)
		for i in range(-9,10):part(tr,Vector3(i*1.584,height_,outer*.5-.188),.012,.003,.382,BASE)
	for s in [-1,1]:
		var f := start.translated_local(R*s*16.015+B*3.436)
		part(f,Vector3(0,-.655,0),1.81,1.763,6.976,GRANITE,"stone")
		part(f,U*1.108,1.92,.109,7.125,SILL,"stone")
		rect(f,1.85,7.093)
		for z in [-3.21,.21,3.21]:
			var end := f.translated_local(Vector3(-.622*s,1.217,z))
			part(end,Vector3.ZERO,.518,.93,.518,BASE,"stone")
			part(end,U*.93,.598,.102,.598,GRANITE,"stone")
		for i in 16:
			var col := f.translated_local(Vector3(-.622*s,1.217,(i-7.5)*.381))
			lathe(col,PackedVector2Array([Vector2(.123,0),Vector2(.114,.129),
				Vector2(.068,.164),Vector2(.114,.286),Vector2(.128,.385),
				Vector2(.061,.709),Vector2(.122,.819),Vector2(.104,.887)]),GRANITE,"stone",12)
		part(f,Vector3(-.622*s,2.067,0),.339,.119,6.633,BASE,"stone")

func monument() -> void:
	var f := Transform3D(base.basis,t.gy(96.2,820.5))
	pedestal(f,8.48,8.48,.167,4,.445,GRANITE)
	part(f,U*.668,4.75,.559,4.75,STONE,"stone")
	part(f,U*1.227,4.808,.087,4.808,SILL,"stone")
	rect(f,4.79,4.79)
	for i in 3:
		rod(f.origin+U*(1.305+i*.361),f.origin+U*(1.668+i*.361),1.243,STONE,"stone",64)
		ring(f.origin+U*(1.657+i*.361),U,1.241,.015,GRANITE,"stone",60)
	lathe(f,PackedVector2Array([Vector2(1.229,2.337),Vector2(1.221,2.428),
		Vector2(1.074,2.481),Vector2(1.166,2.517),Vector2(1.191,2.686),
		Vector2(1.128,2.736),Vector2(.932,2.765)]),METAL,"steel",64)
	for j in 89:
		var leaf := f.rotated_local(U,j*TAU/89)
		ball(leaf*Vector3(0,2.578,1.169),Vector3(.028,.12,.021),ORNAMENT,"steel",8,leaf.basis*Basis(B,-.542))
	for i in 3:
		var v := 2.709+i*.804
		rod(f.origin+U*v,f.origin+U*(v+.805),.985,STONE,"stone",68)
		ring(f.origin+U*v,U,.989,.017,GRANITE,"stone",64)
	for i in 5:
		var tr := f.rotated_local(U,(i-2)*.193).translated_local(Vector3(0,4.212,.998))
		letters("ЛЕНИН"[i],tr,.143,.223,DARK,.057)
	lathe(f,PackedVector2Array([Vector2(.985,5.08),Vector2(1.085,5.143),
		Vector2(1.117,5.234),Vector2(1.159,5.248),Vector2(1.143,5.361),Vector2(.974,5.407),
		Vector2(.949,5.477),Vector2(.017,5.49)]),GRANITE,"stone",64)
	ball(f.origin+U*5.463,Vector3(.881,.149,.839),Color("40433e"),"steel",34)
	casting("monument",f.translated_local(U*5.579),1.96,Color("524941"),.619,.426)
	for s in [-1,1]:
		var tr := f.translated_local(Vector3(s*3.1,.333,3.093))
		rod(tr.origin,tr.origin+U*.117,.177,DARK)
		rod(tr.origin+U*.114,tr.origin+U*.127,.131,CHALK,"lamp")
		t.lamp_pos.append(tr*Vector3(0,4.318,.067))

func bust() -> void:
	var f := Transform3D(base.basis,t.gy(-19.4,718.3)).rotated_local(U,PI)
	pedestal(f,3.076,3.067,.123,3,.224,Color("bfb4a6"))
	part(f,U*.372,1.024,.213,1.031,CHALK,"stone")
	part(f,U*.585,.837,1.763,.841,Color("c7bbac"),"stone")
	part(f,U*2.35,.96,.134,.959,MARBLE,"stone")
	part(f,U*2.479,.885,.11,.876,CHALK,"stone")
	part(f,Vector3(0,1.138,.444),.652,.759,.044,BASE,"steel")
	letters("Г. ТУКАЙ",f.translated_local(Vector3(0,1.589,.481)),.521,.084,MARBLE,.019)
	letters("1886 – 1913",f.translated_local(Vector3(0,1.372,.481)),.456,.061,MARBLE,.019)
	casting("tukay",f.translated_local(U*2.585),1.79,Color("ded1bb"),.08,.7)
	rect(f,1.054,1.021)
	for s in [-1,1]:
		var pot := f.translated_local(Vector3(s*2.46,0,.931))
		lathe(pot,PackedVector2Array([Vector2(.36,0),Vector2(.301,.12),Vector2(.154,.187),
			Vector2(.212,.32),Vector2(.517,.446),Vector2(.55,.648),Vector2(.516,.696),Vector2(.13,.652)]),MARBLE,"stone",27)
		obstacle(pot.origin,.449)
		for j in 17:
			var petal := pot.rotated_local(U,j*TAU/17)
			var p := petal*Vector3(0,.71,.292+.138*sin(j*4.876))
			ball(p,Vector3(.147,.083,.167),Color("547041"),"paint",8)
			ball(p+U*.098,Vector3(.095,.059,.096),Color("b92a35") if j%3 else CHALK,"paint",8)

func bed_rows() -> Array:
	# Low black sections behind the beds on either side of the monument, on
	# the side of the theatre. Seen in spring and in autumn photographs. The
	# distance from the plinth follows the edge of the beds and is estimated.
	var rows := []
	for s: int in [-1,1]:
		for span: Vector2 in [Vector2(5.3,12.05),Vector2(18.3,29.7)]:
			var n := roundi((span.y-span.x)/2.28)
			var w := (span.y-span.x)/n
			for i in n:
				var a := floor_at(s*(span.x+i*w),54.75).origin
				var b := floor_at(s*(span.x+(i+1)*w),54.75).origin
				var x := (b-a).normalized()
				rows.append(Transform3D(Basis(x*(a.distance_to(b)/2.28),U,x.cross(U).normalized()),(a+b)*.5))
				t.rail(Town.v2(a),Town.v2(b))
	return rows

func bed_fence() -> void:
	var f := Transform3D.IDENTITY
	var black := Color("24272a")
	for s: int in [-1,1]:
		part(f,Vector3(s*1.06,-.2,0.),.07,.9,.07,black,"enamel")
		part(f,Vector3(s*1.06,.7,0.),.094,.035,.094,black,"enamel")
	for y: float in [.12,.55]:part(f,Vector3(0.,y,0.),2.08,.032,.026,black,"enamel")
	for i in 15:part(f,Vector3((i-7)*.132,.12,0.),.017,.5,.017,black,"enamel")

func seat(f: Transform3D) -> void:
	t.d.benches.append({x=f.origin.x,z=f.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,name="",view=0})

func walks() -> void:
	var lamps := []
	for s in [-1,1]:
		for v in [46,67,86,106,126,146]:
			add_lamp(lamps,floor_at(s*28.62,v).rotated_local(U,PI*.5))
		for v in [59.3,71.8,84.6]:
			seat(floor_at(s*12.82,v).rotated_local(U,s*PI*.5))
		for v in [-112,-83]:
			add_lamp(lamps,floor_at(-4.784+s*3.846,v).rotated_local(U,PI*.5))
	t.many(t.shape(twin_lamp),lamps,[],420)
	alcove(floor_at(126.,-133.2))
	alcove(floor_at(-93.5,-133.))

func alcove(f: Transform3D) -> void:
	# Openwork shelter along the footpath. All eight bays are walkable.
	var center := f.origin
	rod(center-U*.26,center+U*.141,2.117,BASE,"stone",8)
	t.add_disc(center+U*.141,1.987)
	lathe(f,PackedVector2Array([Vector2(2.245,3.376),Vector2(2.112,3.667),
		Vector2(1.719,4.217),Vector2(1.13,4.638),Vector2(.684,4.811),
		Vector2(.298,5.036),Vector2(.173,5.27),Vector2(.019,5.681)]),DARK,"steel",24)
	rod(center+U*3.301,center+U*3.39,2.211,DARK,"steel",40)
	ball(center+U*5.451,Vector3(.107,.137,.107),GOLD,"steel")
	for i in 8:
		var frame_ := f.rotated_local(U,i*TAU/8)
		var post := frame_.translated_local(B*1.873)
		rod(post.origin,post.origin+U*3.388,.07,METAL)
		rod(post.origin,post.origin+U*.509,.121,DARK)
		obstacle(post.origin,.092)
		for y in [.542,2.439,2.87,3.175]:
			ring(post.origin+U*y,U,.082,.021,BRASS)
		var arc := PackedVector3Array()
		for q in 16:
			var a := PI*q/15.
			var tr := frame_.rotated_local(U,PI/8.)
			arc.append(tr*Vector3(.719*cos(a),2.441+.622*sin(a),1.732))
		pipe(arc,.052,METAL)
		for j in 6:
			var tr := frame_.rotated_local(U,PI/8.)
			ring(tr*Vector3((j-2.5)*.242,3.187,1.743),tr.basis.z,.102,.017,METAL,"enamel",12,5)
		var rib := PackedVector3Array()
		for v in [Vector2(2.24,3.399),Vector2(2.125,3.69),Vector2(1.731,4.234),Vector2(1.141,4.663),Vector2(.694,4.834),Vector2(.268,5.078)]:
			rib.append(frame_ * Vector3(0,v.y,v.x))
		pipe(rib,.037,METAL)
	ball(center+U*3.053,Vector3(.26,.26,.26),CHALK,"lamp")
	t.lamp_pos.append(center+U*2.88)
