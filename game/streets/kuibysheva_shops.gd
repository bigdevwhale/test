extends "res://game/streets/kuibysheva_civic.gd"
## Storefronts and civic entrances traced against street panoramas.

const BRICK_RED := Color("bd3d33")
const TOMATO := Color("c9362f")
const JADE := Color("457473")
const MINT := Color("91bab0")
const TAN := Color("d2c19d")
const SAND := Color("dbc088")

func market_materials() -> void:
	var shingle := ShaderMaterial.new()
	shingle.shader = preload("res://game/sh/kuibysheva_mansard.gdshader")
	t.world.feed(shingle)
	t.mats.ks_shingle = shingle
	var cobalt := ShaderMaterial.new()
	cobalt.shader = preload("res://game/sh/kuibysheva_cobalt.gdshader")
	t.world.feed(cobalt)
	t.mats.ks_cobalt = cobalt

func commerce(b: Dictionary) -> bool:
	match b.ks:
		"k15":post_office(b)
		"k17":market(b)
		"k18":appliances(b)
		"k28":pizzeria(b)
		"k37a":corner_shop(b)
		"s3":three_bays(b)
		"s6a":alma(b)
		"s8","s8b":sport(b)
		"s15":cosmetics(b)
		"s17":florist(b)
		"s17a":cafe(b)
		"s22","s24":office(b)
		"s26":orpheus(b)
		"s26a":pavilion(b)
		"s29a":kiosk(b)
		"s38":mansard_shop(b)
		_:return false
	return true

func mansard(f: Transform3D,w: float,d: float,h: float,rise: float,c: Color,mat := "metal") -> void:
	var x := w*.5+.424
	var z := d*.5+.424
	var inset := .968
	var high := h+rise
	var length_ := hypot2(inset,rise)
	for s: float in [-1.,1.]:
		var a := f*Vector3(-s*x,h,s*z)
		var b := f*Vector3(s*x,h,s*z)
		var p := f*Vector3(s*(x-inset),high,s*(z-inset))
		var e := f*Vector3(-s*(x-inset),high,s*(z-inset))
		var k := f*Vector3(s*x,h,-s*z)
		var m := f*Vector3(s*(x-inset),high,-s*(z-inset))
		t.quad(mat,a,b,p,e,c,Rect2(0,0,x*2,length_))
		t.quad(mat,b,k,m,p,c,Rect2(0,0,z*2,length_))
		rod(a,b,.088,c.lightened(.12),"enamel",7)
		rod(b,k,.088,c.lightened(.113),"enamel",7)
		rod(b,p,.056,c,"enamel",6)
	part(f,Vector3(0,h-.136,0),x*2,.128,z*2,IVORY)
	part(f,Vector3(0,high-.053,0),2.*(x-inset+.117),.116,2.*(z-inset+.117),c,"metal")

func dormer(f: Transform3D,y: float,w: float,h: float,c: Color) -> void:
	part(f,Vector3(0,y,-.273),w+.297,h+.196,.714,c,"metal")
	part(f,Vector3(0,y+h+.091,-.321),w+.46,.086,.906,c.lightened(.151),"metal")
	window(pos(f,0,y+.116,.1),w,h,3,0.,MILK)
	part(f,Vector3(0,y+.032,.21),w+.271,.086,.211,c,"enamel")

func barrel(f: Transform3D,w: float,d: float,rise: float,c: Color) -> void:
	# Shallow circular segment over the shop door.
	var r := (w*w*.25+rise*rise)/(2.*rise)
	var a := asin(w*.5/r)
	var center := f.origin-U*(r-rise)
	var trim := c.lightened(.111)
	var rim := PackedVector3Array()
	var arc := PackedVector3Array()
	for i in 17:
		var theta := lerpf(-a,a,i/16.)
		var p := center+f.basis.x*(r*sin(theta))+U*(r*cos(theta))
		var q := p+f.basis.z*d
		arc.append(p)
		rim.append(q)
		if i>0:
			t.quad("metal",rim[i-1],q,p,arc[i-1],c,Rect2(0,0,w/16.,d))
			t.quad("enamel",rim[i-1]-U*.111,q-U*.111,q,rim[i-1],trim,Rect2(0,0,w/16.,.111))
			t.quad("enamel",arc[i-1],p,q,rim[i-1],c.darkened(.133),Rect2(0,0,w/16.,d))
	pipe(rim,.055,trim,"enamel",7)
	for s: float in [-1.,1.]:
		var p := f*Vector3(s*(w*.5-.224),-.69,.034)
		pipe([p,p+U*.581+f.basis.z*(d*.866),p+U*.653],.031,GRAPHITE,"enamel",7)

func post_office(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var wall := Color("c8bead")
	var inset := Color("a0584a")
	t.block(poly)
	var h := 8.717
	for row: Array in elevations(poly,b.y):
		var face: Transform3D = row[0]
		var w: float = row[1]
		var street := face.basis.z.dot(f.basis.z)>.94 and w>38.
		var count := maxi(1,roundi(w/3.064))
		var step := w/count
		watertable(face,w,.687,TAUPE)
		plane(face,-w*.5,w*.5,.687,h,wall,"brickw")
		part(face,Vector3(0,h-.626,.05),w+.123,.456,.12,inset,"brickw")
		part(face,Vector3(0,h-.147,.116),w+.293,.176,.283,IVORY)
		if w<2.88:continue
		for i in count:
			var u := w*((i+.5)/count-.5)
			if not (street and absf(u)<4.03):
				plane(face,u-step*.367,u+step*.367,3.376,4.876,inset,"brickw",.019)
			for j in 2:
				if j==0 and street and absf(u)<4.03:continue
				var v := pos(face,u,1.176+j*3.743,.043)
				window(v,1.938,2.104,3,1.597)
				if j==0:bars(v,1.943,2.131)
			if i%6==1:
				add_cooler(face,u+1.24,3.681)
		if w>11.:
			downpipe(face,-w*.5+.341,h)
			downpipe(face,w*.5-.341,h)
		if not street:continue
		part(face,Vector3(0,.381,.097),7.83,3.187,.137,Color("d4d0c3"),"cassette")
		var entrance := pos(face,-.271,0,.043)
		flight(entrance,5.2,2.106,5,.155,CONCRETE,false)
		side_ramp(entrance,1,2.6,7.331,2.106,.775,TAUPE)
		doors(pos(entrance,0,.781,.124),2.231,2.57,2,IVORY,.67,2.189)
		for s: float in [-1.,1.]:
			window(pos(entrance,2.365*s,1.061,.144),1.81,2.23,2,1.899)
		awning(entrance,6.3,2.3,3.464,Color("2446a3"),true,true,.6)
		for dx: float in [-2.5,2.5]:
			var a := entrance*Vector3(dx,.791,.321)
			var k := entrance*Vector3(dx,.791,2.07)
			var end := entrance*Vector3(dx,.168,3.542)
			for p in [a,k,end]:rod(p,p+U*.933,.029,SILVER,"steel",7)
			for dy: float in [.19,.633,.919]:
				pipe([a+U*dy,k+U*dy,end+U*dy],.026,SILVER,"steel",7)
			t.rail(Town.v2(a),Town.v2(end))
		shop_strip(pos(face,-9.438,3.524,.134),9.443,.878,"ПОЧТА РОССИИ",Color("354d82"),IVORY)
		porch_marker(face,"КУЙБЫШЕВА","15",-4.478,2.182)
		for n in 5:
			var x := -14.3+n*2.047
			var box_ := ground_frame(face,x,2.771)
			part(box_,Vector3(0,-.116,0),1.041,.414,.574,Color("e2dccc"),"stone")
			part(box_,Vector3(0,.244,0),1.088,.095,.635,Color("467963"),"enamel")
			foliage.append(pos(box_,0,.265,0).scaled_local(Vector3(.812,.368,.461)))
	flat_cap(poly,b.y+h,Color(b.roof))
	for q: Vector2 in [Vector2(-19.,-3.),Vector2(-5.,-8.6),Vector2(.7,4.2),Vector2(17.,8.507)]:
		add_part("ventilator",pos(f,q.x,h-.034,q.y))

func market(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var h := 5.615
	var red := Color("c93425")
	var shade := Color("493933")
	rect(f,w,d)
	for i in 4:
		var p := frame_at(f,w,d,i)
		var width := w if i<2 else d
		watertable(p,width,1.683,Color("e3e3da"),"cassette")
		plane(p,-width*.5,width*.5,1.683,h,Color("e2d28a"),"cassette")
		part(p,Vector3(0,3.614,.054),width+.159,.48,.134,IVORY,"cassette")
		part(p,Vector3(0,4.012,.077),width+.214,1.043,.161,red,"cassette")
		part(p,Vector3(0,5.044,.086),width+.19,.462,.153,IVORY,"cassette")
		for j in (5 if i<2 else 3):
			var x := width*((j+.5)/(5. if i<2 else 3.)-.5)
			dormer(pos(p,x,0,.048),6.462,2.34,1.456,shade)
			if i==0 and j==4:continue
			window(pos(p,x,1.951,.079),3.29 if i<2 else 2.348,1.623,2,1.14,IVORY)
			grating(p,x,.392,1.61,.274)
		for x: float in [-.421,-.272,-.128,.128,.272,.421]:
			part(p,Vector3(x*width,4.866,.259),.159,.088,.29,GRAPHITE,"enamel")
			part(p,Vector3(x*width,4.828,.337),.173,.039,.127,CHALK,"lamp")
		if i==1:
			entry(pos(p,0,0,.158),3.409,GRAPHITE,2,1.484,GRAPHITE,false)
	mansard(f,w,d,h,3.913,shade,"ks_shingle")
	var a := frame_at(f,w,d,0)
	# Rounded returns under the illuminated central sign.
	for s: float in [-1.,1.]:
		var edge := a*Vector3(2.139*s,4.573,.13)
		rod(edge,edge+a.basis.z*.121,.623,IVORY,"enamel",16)
		rod(edge+a.basis.z*.123,edge+a.basis.z*.174,.523,Color("ab262a"),"enamel",16)
	part(a,Vector3(0,3.952,.167),4.284,1.238,.148,IVORY,"enamel")
	part(a,Vector3(0,4.047,.246),4.282,1.041,.141,Color("ab262a"),"enamel")
	letters("МАГНИТ",pos(a,0,4.577,.337),4.112,.627,IVORY,.054)
	corner_porch(a,w,d,h,shade)
	porch_marker(a,"КУЙБЫШЕВА","17",16.573,2.667,.317)

func corner_porch(a: Transform3D,w: float,d: float,h: float,shade: Color) -> void:
	# A raised terrace wraps the south-eastern corner under a flat brown roof.
	# Above it a white glazed box cuts through the mansard.
	var tiles := Color("8f4640")
	var top := .95
	var e := w*.5
	var left := 10.37
	var deck := pos(a,(left+e+2.3)*.5,0,0)
	var span := e+2.3-left
	part(deck,Vector3(0,-1.2,1.33),span,1.2+top,2.66,tiles,"cassette")
	part(deck,Vector3(0,top,1.33),span+.06,.05,2.72,Color("b8a89a"),"stone")
	t.add_deck(pos(deck,0,0,1.33),span,2.66,deck.origin.y+top+.05)
	var side := pos(a,e+1.15,0,-1.9)
	part(side,Vector3(0,-1.2,0),2.3,1.2+top,3.8,tiles,"cassette")
	part(side,Vector3(0,top,0),2.36,.05,3.8,Color("b8a89a"),"stone")
	t.add_deck(side,2.3,3.8,side.origin.y+top+.05)
	side_ramp(pos(a,left+3.4,0,0),-1,-3.4,7.492,1.906,.948,Color("974f47"),BURGUNDY)
	# Steps leave the terrace on its outer side and come down to the street.
	var steps := pos(a,e+2.95,0,-3.4)
	flight(steps,1.3,1.1,6,.158,Color("a79b8d"),false)
	var hand := Color("86443f")
	var runs := [
		[Vector3(left,top,2.56),Vector3(e+2.2,top,2.56)],
		[Vector3(e+2.2,top,2.56),Vector3(e+2.2,top,-2.1)],
		[Vector3(e+3.6,top,-3.3),Vector3(e+3.6,top,-2.3)],
		[Vector3(e+3.6,top,-2.3),Vector3(e+3.6,.1,-.35)]]
	for r: Array in runs:
		var p := a*(r[0] as Vector3)
		var q := a*(r[1] as Vector3)
		var n := maxi(1,roundi(p.distance_to(q)/1.45))
		for i in n+1:
			var m := p.lerp(q,float(i)/n)
			rod(m,m+U*1.02,.026,hand,"enamel",6)
		for y: float in [.36,.68,1.0]:rod(p+U*y,q+U*y,.024,hand,"enamel",6)
		t.rail(Town.v2(p),Town.v2(q))
	# Shop doors, then a glazed corner on slim posts.
	doors(pos(a,12.0,top+.05,.1),1.9,2.5,2,IVORY,.25,2.1)
	part(a,Vector3(15.6,top+.05,.09),4.1,2.75,.1,SLATE,"cassette")
	doors(pos(a,14.6,top+.05,.16),1.7,2.45,2,Color("a63a32"),.4,2.05)
	window(pos(a,16.7,top+.05,.15),1.9,2.6,2,2.1,GRAPHITE)
	shop_strip(pos(a,14.35,3.85,1.7),3.0,.82,"АПРЕЛЬ",Color("28337c"),IVORY)
	shop_strip(pos(a,17.35,3.85,1.7),2.7,.82,"ГРОМАДА",Color("8f4a26"),Color("eec79a"))
	var end := pos(a,e,0,0,PI*.5)
	window(pos(end,.95,top+.05,.06),1.5,3.4,2,2.3,Color("5b3a34"))
	window(pos(end,3.9,1.9,.06),1.5,1.7,2,1.2,IVORY)
	shop_strip(pos(end,3.9,3.75,.1),1.9,1.0,"АПРЕЛЬ",Color("28337c"),IVORY)
	var lid := pos(a,(12.6+e+1.7)*.5,4.72,1.0)
	part(lid,Vector3.ZERO,e+1.7-12.6,.2,2.5,Color("5b413a"),"metal")
	for x: float in [12.8,15.9,e+1.5]:
		var p := a*Vector3(x,top,2.05)
		rod(p,p+U*3.8,.05,Color("5b3a34"),"enamel",7)
	# The box is slightly proud of both walls.
	var box_ := pos(a,e-2.35,5.15,-2.65)
	part(box_,Vector3.ZERO,5.1,4.5,5.7,Color("e2e1da"),"cassette")
	part(box_,Vector3(0,4.5,0),5.6,.16,6.2,shade,"metal")
	window(pos(box_,0,2.35,2.87),4.7,1.95,4,0.,Color("5b3a34"))
	window(pos(box_,2.57,2.35,0,PI*.5),5.3,1.95,7,0.,Color("5b3a34"))
	# Maroon sheeting closes the yard behind the terrace.
	for i in 5:
		var p := ground_frame(a,e+.95+i*1.9,-8.1)
		part(p,Vector3(0,-.2,0),1.88,2.35,.06,Color("3b2b28"),"enamel")
	t.rail(Town.v2(a*Vector3(e,0,-8.1)),Town.v2(a*Vector3(e+9.5,0,-8.1)))

func appliances(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var h := 5.822
	var bright := Color("e0c4b0")
	var frame := Color("b3cdc1")
	var cap := Color("355a57")
	var center := pos(f,.883,0,1.026)
	var width := w-4.81
	var depth := d-2.052
	rect(center,width,depth)
	part(center,Vector3(0,-.237,0),width,h+.249,depth,bright,"plaster")
	part(center,Vector3(0,-2.14,0),width+.176,2.911,depth+.176,frame,"stone")
	roof(center,width,depth,h,4.35,Color(b.roof),true,bright,.589)
	for s: float in [-1.,1.]:
		var wing_width := (w-width)*.5-s*.883
		var x := s*(width+wing_width)*.5
		var wing := pos(center,x,0,-1.7)
		part(wing,Vector3(0,-.62,0),wing_width,4.158,depth-2.116,bright)
		roof(wing,wing_width,depth-2.116,3.541,.949,Color(b.roof),true,bright,.298)
		rect(wing,wing_width,depth-2.116)
	var a := frame_at(center,width,depth,0)
	part(a,Vector3(0,h-.388,.15),width+1.157,.421,.856,Color("32484a"),"metal")
	for j in 5:
		var x := (j-2.)*4.653
		if j==2:continue
		var opening_ := pos(a,x,0,.132)
		part(opening_,Vector3(0,.627,.03),3.64,4.149,.264,frame,"stone")
		window(pos(opening_,0,1.051,.214),3.026,2.953,2,1.812,IVORY)
		# The upper lights are plain pale green panels.
		part(opening_,Vector3(0,4.02,.2),3.05,.6,.08,Color("9fc4bb"),"enamel")
	flight(a,4.436,1.316,3,.156,Color("786f65"),false)
	doors(pos(a,0,.465,.141),2.338,2.713,2,IVORY,.419,2.276)
	barrel(pos(a,0,3.51,.068),4.692,1.816,.83,Color("2f625b"))
	part(a,Vector3(0,3.213,1.822),4.127,.613,.141,Color("36655b"),"enamel")
	inscription(pos(a,0,3.611,1.921),"РЕАЛ",3.739,.677,Color("d8b63e"))
	for s: int in [-1,1]:
		var side := frame_at(center,width,depth,2 if s<0 else 3)
		part(side,Vector3(0,h-.371,.114),depth+1.168,.419,.839,Color("32484a"),"metal")
		for offset: float in [3.31,7.91,11.243]:
			pot(a,s*offset,3.362)
		barrier(a,s*2.33,s*12.138,4.113,"barrier")
	var back := frame_at(center,width,depth,1)
	entry(pos(back,-2.214,0,.049),2.386,cap,2,1.268,PEWTER,false)
	for x in [-8.,5.94,9.]:grating(back,x,1.382,.956,.679)

func pizzeria(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var width := w-4.25
	var blue := Color("35419a")
	var orange := Color("d15a2b")
	var band := Color("714c42")
	rect(f,w,d)
	var c := Color("dfd0a8")
	part(f,Vector3(0,-.8,-1.34),w,5.219,d-2.68,c)
	roof(pos(f,0,0,-1.34),w,d-2.68,4.355,1.396,Color("858f9e"),true,c)
	part(f,Vector3(0,-.234,.102),width,6.042,d-.204,blue,"cassette")
	roof(pos(f,0,0,.102),width,d-.204,5.829,3.1,Color(b.roof),true,blue)
	var a := frame_at(f,w,d,0)
	watertable(a,width,1.102,Color("4e5057"))
	for i in 3:
		for s: float in [-1.,1.]:
			part(a,Vector3(s*7.219,1.642+i*.592,.051),9.78,.531,.079,orange,"cassette")
	for x: float in [-9.147,-4.58,4.58,9.147]:
		window(pos(a,x,1.28,.071),2.991,2.724,3,1.758,Color("c5c6b8"))
	flight(a,8.625,1.741,6,.156,Color("61656a"),false)
	side_ramp(a,-1,-4.305,8.418,1.739,.937,Color("747875"))
	doors(pos(a,0,.935,.075),1.943,2.483,2,GRAPHITE,.17)
	part(a,Vector3(0,4.276,.065),width+.147,1.096,.173,band,"enamel")
	var p := a*Vector3(-3.747,4.827,.186)
	rod(p,p+a.basis.z*.146,.417,orange,"enamel",20)
	letters("Д",pos(a,-3.747,4.828,.337),.518,.527,IVORY,.041)
	letters("ДОДО ПИЦЦА",pos(a,.192,4.819,.182),6.576,.593,IVORY,.032)
	letters("ПИЦЦЕРИЯ  ·  ДОСТАВКА",pos(a,-8.029,4.823,.177),6.788,.285,IVORY,.02)
	letters("ПИЦЦЕРИЯ  ·  КИЛТЕРҮ",pos(a,7.838,4.827,.177),7.08,.285,IVORY,.02)
	shop_strip(pos(a,0,3.54,.168),2.111,.502,"ДОДО",blue,IVORY)
	for s: float in [-1.,1.]:
		pot(a,s*5.313,2.989)
		downpipe(a,s*11.88,5.72)
	entry(pos(f,-w*.5,0,.092,-PI*.5),2.51,COPING,3,1.242,GRAPHITE,false)

func corner_shop(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	var wall := Color("daae96")
	var band := Color("474449")
	part(f,Vector3(0,-.335,0),w,3.968,d,wall)
	part(f,Vector3(0,3.154,0),w+.321,1.022,d+.321,band,"metal")
	part(f,Vector3(0,4.129,0),w+.417,.063,d+.416,GRAPHITE,"enamel")
	var p := frame_at(f,w,d,0)
	watertable(p,w,.518,Color("8b6a60"))
	for s: float in [-1.,1.]:
		for j in 6:
			part(p,Vector3(s*(w*.5-.214),j*.531,.062),.423,.254,.151,Color("d48568"),"cassette")
	var base := pos(p,2.059,0,.034)
	flight(base,3.214,1.553,1,.149,CONCRETE,false)
	doors(pos(base,0,.157,1.123),2.979,2.478,3,IVORY,.695,2.21)
	for s: float in [-1.,1.]:
		window(pos(base,s*1.493,.101,.532,s*PI*.5),1.06,2.541,2,1.917)
		t.rail(Town.v2(base*Vector3(s*1.49,0,0)),Town.v2(base*Vector3(s*1.49,0,1.121)))
	t.rail(Town.v2(base*Vector3(-1.492,0,1.122)),Town.v2(base*Vector3(1.492,0,1.122)))
	barrel(pos(base,0,2.821,-.037),3.657,1.546,.8,Color("9d4634"))
	shop_strip(pos(base,0,2.741,1.553),3.424,.747,"Салям",Color("b74432"),Color("e9be53"))
	var shop := pos(p,-3.21,0,.088)
	window(pos(shop,.948,.562,.076),2.448,2.132,3,1.579,COCOA)
	doors(pos(shop,-1.171,.147,.084),1.391,2.533,1,COCOA,.583,2.09)
	shop_strip(pos(shop,.08,3.09,.194),4.817,.815,"КРУЖКА",Color("5c4138"),IVORY)
	var side := frame_at(f,w,d,3)
	shop_strip(pos(side,0,3.323,.206),3.175,.653,"Салям",Color("a44132"),Color("f4d378"))
	part(side,Vector3(0,.521,.048),5.953,2.231,.107,MILK)
	add_cooler(side,-2.047,2.449)

func three_bays(_b: Dictionary) -> void:
	pass # Shashina 3, see kuibysheva_corner.gd

func alma(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := 8.433
	var c := Color("d9c093")
	for row: Array in elevations(poly,b.y):
		var g: Transform3D = row[0]
		var w: float = row[1]
		watertable(g,w,.88,Color("834936"),"brickw")
		plane(g,-w*.5,w*.5,.88,h,c,"cassette")
		part(g,Vector3(0,3.39,.047),w+.122,.497,.126,Color("78513c"),"cassette")
		part(g,Vector3(0,4.15,.048),w+.141,.378,.15,IVORY,"cassette")
		part(g,Vector3(0,8.137,.093),w+.262,.306,.179,IVORY,"enamel")
		if w<3.36:continue
		var n := maxi(1,roundi(w/4.721))
		for j in n:
			var y := 5.232
			var x := w*((j+.5)/n-.5)
			window(pos(g,x,y,.054),1.92,1.864,2,1.507)
			if j%2==1:add_cooler(g,x-1.566,5.1)
		if w>8.:
			downpipe(g,w*.5-.331,h)
			for i in 2:
				rod(g*Vector3(-w*.5,h+.214+i*.312,.027),g*Vector3(w*.5,h+.214+i*.312,.027),.019,GRAPHITE,"enamel",6)
			for j in n+1:
				var p := g*Vector3(w*(float(j)/n-.5),h-.048,.033)
				rod(p,p+U*.59,.022,GRAPHITE,"enamel",6)
	t.poly_hip(poly,b.y+h,Color("777a81"),b.rect)
	var face := pos(f,0,0,12.531)
	var d := pos(face,-2.935,0,.074)
	part(d,Vector3(0,-.091,-.462),4.271,3.704,1.09,c,"cassette")
	rect(pos(d,0,0,-.466),4.228,1.076)
	flight(d,6.053,1.526,5,.159,Color("8e5c4c"),false)
	side_ramp(d,-1,-3.019,6.84,1.546,.795,Color("9b614f"))
	doors(pos(d,0,.793,.112),2.31,2.327,2,FRAME,.433,1.97)
	pediment(pos(d,0,3.381,1.826),4.177,1.173,2.203,IVORY,COPING)
	for s: float in [-1.,1.]:
		part(d,Vector3(s*1.667,.756,1.542),.146,2.696,.147,IVORY,"enamel")
	var wing := pos(f,7.461,0,13.269)
	pediment(pos(wing,0,h-.397,.629),10.074,2.423,4.299,c,COPING)
	for s: float in [-1.,1.]:
		var g := pos(wing,1.533*s,0,1.018,s*.394)
		for j in 4:
			cobalt_pane(pos(g,0,.917+j*1.832,.036),3.32,1.827,2,SILVER)
		part(g,Vector3(1.545*s,.868,-.348),.254,7.912,.938,IVORY)
		rect(pos(g,0,0,-.264),3.19,.671)
	var sign_ := pos(face,-9.491,3.141,-.647)
	part(sign_,Vector3.ZERO,6.81,1.371,.296,IVORY,"cassette")
	for i in 4:
		letters("Алма"[i],pos(sign_,(i-1.5)*1.227,.678,.186),1.11,1.008,
				Color("9d352e") if i in [0,3] else Color("32814c"),.083)
	shop_strip(pos(face,-2.036,6.981,.166),5.672,.724,"ЕвроСВЕТ",Color("3c5066"),IVORY)
	var entry_bay := pos(face,-7.12,0,-.806)
	part(entry_bay,Vector3(.138,6.024,.059),8.987,.926,.194,IVORY,"cassette")
	part(entry_bay,Vector3(.076,7.166,.079),9.828,.683,.185,Color("947049"),"cassette")
	part(entry_bay,Vector3(.131,7.341,.208),6.171,.281,.103,Color("dccb93"),"enamel")
	for step in 7:
		var x := 4.93+step*.456
		var point := f*Vector3(x,9.493-.366*absf(7.481-x),13.816)
		var upper := f*Vector3(x,10.43-.45*absf(7.49-x),14.031)
		rod(point,upper,.019,SILVER,"steel",7)
	var side := pos(f,14.197,0,.0,PI*.5)
	for j in 4:
		if j>1:cobalt_pane(pos(side,-7.5,.913+j*1.849,.079),2.6,1.846,2,ALU)
	pediment(pos(side,-7.5,8.32,-.2),2.9,.95,.6,Color("3d63a8"),Color("2f5590"))
	# Seen from Engelsa: a post-borne lean-to at the corner, the door in a low
	# annex under a long blue slope, a smaller slope beyond it.
	lean_to(side,-13.2,-10.1,2.45,3.1,true)
	lean_to(side,-10.3,-5.7,2.15,3.45,false)
	lean_to(side,-5.4,-2.7,1.9,3.05,true)
	var annex := pos(side,-7.9,0.,0.)
	part(annex,Vector3(0.,-.6,.85),4.4,3.1,1.7,c,"cassette")
	part(annex,Vector3(0.,-.6,.86),4.44,1.5,1.72,Color("834936"),"brickw")
	rect(pos(annex,0.,0.,.85),4.4,1.7)
	window(pos(annex,.7,1.35,1.72),1.1,.75,2)
	var lobby := pos(side,-10.8,0.,0.)
	part(lobby,Vector3(0.,-.6,.55),1.45,3.1,1.1,c,"cassette")
	rect(pos(lobby,0.,0.,.55),1.45,1.1)
	doors(pos(lobby,0.,.05,1.14),1.05,2.1,2,IVORY,.2)
	# Red and green letters of the shop, each at its own tilt, a leaf on the last.
	var board := pos(side,-11.25,3.35,.17)
	part(board,Vector3.ZERO,3.7,1.25,.16,IVORY,"cassette")
	for i in 4:
		var g := pos(board,(i-1.5)*.84,.62+[.06,.1,-.06,.02][i],.1).rotated_local(B,[.1,-.05,.06,-.08][i])
		letters("аАма"[i],g,.95,[.98,.92,.8,.98][i],Color("c3262b") if i in [0,3] else Color("2f8a4a"),.08)
	part(board.rotated_local(B,0.),Vector3(1.62,1.08,.1),.3,.12,.05,Color("2f8a4a"),"enamel")
	porch_marker(side,"ШАШИНА","6А",-10.77,3.667)

func lean_to(f: Transform3D,x0: float,x1: float,depth: float,h: float,posts: bool) -> void:
	# Blue sheet roof falling away from the wall, white soffit edge and cheek.
	var w := x1-x0
	var fall := .85
	var tilt := atan2(fall,depth)
	var top := pos(f,(x0+x1)*.5,h,.05).rotated_local(R,tilt)
	var run := Vector2(depth,fall).length()
	part(top,Vector3(0.,-.03,run*.5),w,.06,run,Color("2d4f8c"),"metal")
	part(top,Vector3(0.,-.13,run-.03),w+.04,.16,.05,IVORY,"enamel")
	for s: float in [-1.,1.]:
		part(top,Vector3(s*w*.5,-.13,run*.5),.05,.16,run,IVORY,"enamel")
		if posts:
			var p := f*Vector3((x0+x1)*.5+s*(w*.5-.12),0.,depth-.15)
			rod(p-U*.5,p+U*(h-fall),.05,Color("6b4038"),"steel",8)
			obstacle(p,.07,6)

func sport(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var main: bool = b.ks=="s8b"
	var c := Color("d9c386") if not main else Color("e2dacf")
	var paint := Color("df8955")
	var high := 7.043 if not main else 7.717
	rect(f,w,d)
	part(f,Vector3(0,.348,0),w,high-.337,d,c)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(g,width,.488,Color("797774"))
		cornice(g,width,high,IVORY,main)
		if main and j==2:
			hall_portal(g,width,high)
			continue
		if j>1 and not (j==2 and not main):continue
		if main:
			for i in 12:
				var u := width*((i+.5)/12.-.5)
				var opening_ := pos(g,u,2.117,.012)
				window(opening_,2.042,3.239,3,2.344)
				part(opening_,Vector3(-1.88,-1.469,.041),.392,6.682,.141,IVORY)
		else:
			var n := maxi(1,roundi(width/7.613))
			for i in n:
				var u := width*((i+.5)/n-.5)
				var x := u-width*.5/n
				var low := 2.347
				part(g,Vector3(x,low-.46,.123),1.004,high-low+.21,.302,paint)
				part(g,Vector3(x,high-.311,.216),1.023,.217,.226,paint.lightened(.206))
				if i==(n>>1)-(1 if j==0 else 0) and j<2:
					part(g,Vector3(u,.024,.041),4.201,4.217,.097,Color("85877d"),"enamel")
					for s: float in [-1.,1.]:
						part(g,Vector3(u+s*2.087,.023,.082),.058,4.211,.064,PEWTER,"steel")
						for y: float in [.41,2.113,3.87]:
							part(g,Vector3(u+s*2.069,y,.132),.174,.047,.046,GRAPHITE,"steel")
					part(g,Vector3(u+.89,2.256,.112),.362,.274,.026,PUTTY)
					part(g,Vector3(u,.038,.117),.045,4.191,.061,PEWTER,"steel")
					part(g,Vector3(u-1.153,.076,.113),1.097,2.029,.119,Color("868780"),"enamel")
					part(g,Vector3(u-.739,.914,.212),.041,.277,.089,GRAPHITE,"steel")
				elif i<2 or i==n-1:
					for k in 2:
						window(pos(g,u,1.116+k*3.072,.047),1.974,1.804,2,1.358)
				else:
					window(pos(g,u,low,.024),width/n-1.032,1.632,5,0.,MILK)
			downpipe(g,width*.5-.251,high)
	if main:roof(f,w,d,high,3.86,Color(b.roof),false,IVORY,.297)
	else:
		roof(f,w,d,high,.787,Color(b.roof),false,c,.336)
		for s: float in [-1.,1.]:
			add_part("ventilator",pos(f,s*22.48,high+.223,-4.271))
		var door := frame_at(f,w,d,1)
		entry(pos(door,-34.613,0,.083),3.124,COPING,3,1.473)

func hall_portal(f: Transform3D,w: float,top: float) -> void:
	# Facing Shashina. The yellow arched inset sits in the white gable of
	# the smaller wing. The long wall with service doors is round the corner.
	var gold := Color("d5aa64")
	var trim := Color("f0ece1")
	var landing := 1.261
	pediment(pos(f,0,top-.116,.287),w+.678,3.92,1.556,trim,Color("8b989c"))
	part(f,Vector3(0,.438,.116),11.003,top-.45,.253,gold)
	flight(f,12.611,2.547,8,.158,Color("b1a691"),true)
	arcade(pos(f,0,landing,.286),5.766,5.584,IVORY)
	doors(pos(f,0,landing,.416),4.283,2.961,4,Color("cebda7"),.619,2.364)
	shop_strip(pos(f,0,4.298,.469),4.532,.419,"СПОРТИВНАЯ ШКОЛА № 1",Color("86744f"),IVORY)
	for s: float in [-1.,1.]:
		var pier := pos(f,s*5.287,.429,.117)
		part(pier,Vector3(0,0,.157),.674,top-.524,.622,trim)
		part(pier,Vector3(0,top-1.179,.227),1.102,.422,.959,trim)
		for x in [7.221,11.021]:
			arcade(pos(f,s*x,1.989,.083),2.197,4.037,trim)
		var light := f*Vector3(3.981*s,3.192,.586)
		ball(light,Vector3.ONE*.138,CHALK,"lamp",8)
		t.small_lamp(light,.234)
	var center := f*Vector3(0,top+1.273,.343)
	rod(center,center+f.basis.z*.059,.881,gold,"stone",24)
	ring(center+f.basis.z*.107,f.basis.z,.879,.092,IVORY,"stone",24,6)
	for i in 5:
		var x := (i-2)*.243
		ring(center+f.basis.x*x+U*(.104 if i%2==0 else -.086)+f.basis.z*.143,f.basis.z,.145,.028,IVORY,"enamel",13,5)
	for s: float in [-1.,1.]:
		barrier(f,s*7.389,s*14.556,6.104,"barrier")
		for i in 4:
			plant(f,s*(7.839+i*1.623),6.842,.983,.622)

func cosmetics(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var h := 7.561
	var c := Color("d3b88a")
	var top := Color("497966")
	rect(f,w,d)
	part(f,Vector3(0,-.655,0),w,h+.655,d,c,"cassette")
	part(f,Vector3(0,.087,0),w+.145,.619,d+.135,Color("894535"),"stone")
	for y: float in [3.861,6.93]:
		part(f,Vector3(0,y,0),w+.247,.559,d+.235,Color("af3530") if y<5. else Color("ac4965"),"cassette")
	part(f,Vector3(0,h,0),w+.18,1.074,d+.216,top,"metal")
	var a := frame_at(f,w,d,0)
	var door := pos(a,7.931,0,.012)
	flight(door,7.321,2.416,5,.159,Color("826c5f"),true)
	side_ramp(door,-1,-3.656,7.17,2.37,.795,Color("9b7967"))
	doors(pos(door,0,.799,.071),3.201,2.813,3,DARK,.271,2.437)
	awning(door,6.934,2.719,3.487,TOMATO,true)
	for j in 3:
		window(pos(a,-13.913+j*6.203,.741,.135),5.721,3.037,4,2.523,SILVER,.382)
		window(pos(a,-13.913+j*6.203,4.618,.132),5.795,2.314,5,0.,SILVER,.371)
	arcade(pos(door,0,4.71,.136),5.217,4.049,IVORY)
	pediment(pos(door,0,7.756,.18),6.927,1.442,2.672,c,top)
	shop_strip(pos(door,0,4.129,.224),6.758,1.031,"МАГНИТ",TOMATO,IVORY)
	shop_strip(pos(door,0,5.237,.259),6.613,.815,"МАГНИТ КОСМЕТИК",IVORY,Color("b82e5a"))
	shop_strip(pos(a,-6.468,3.824,.296),9.227,.967,"КОСМЕТИК",Color("b13d74"),IVORY)
	barrier(a,-16.3,-1.146,9.37)
	barrier(a,13.7,17.33,9.37)
	for x in [-15.,-10.74,-6.58,-2.61]:
		plant(a,x,5.919,1.234,.91)
	var r := frame_at(f,w,d,3)
	shop_strip(pos(r,0,4.47,.169),8.712,1.738,"−20%",Color("af4266"),IVORY)

func florist(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var wall := Color("c6c5b9")
	rect(f,w,d)
	part(f,Vector3(0,-.69,0),w,5.637,d,wall)
	roof(f,w,d,4.913,2.238,Color(b.roof),true,wall,.342)
	var a := frame_at(f,w,d,0)
	watertable(a,w,.547,Color("747875"))
	for j in 8:
		var x := (j-3.5)*3.989
		if j in [0,2,5]:
			doors(pos(a,x,.186,.06),1.775,2.571,2,Color("746e68"),.513)
			flight(pos(a,x,0,.082),2.148,1.117,1,.173,CONCRETE,false)
		else:window(pos(a,x,.681,.083),2.832,2.149,2,1.513)
	shop_strip(pos(a,-12.456,2.79,.258),7.116,.837,"ADONIS",Color("332d2c"),Color("c4a765"))
	shop_strip(pos(a,-12.528,2.403,.212),6.177,.367,"МАГАЗИН ЦВЕТОВ",Color("354434"),Color("b8c17a"))
	part(a,Vector3(2.233,3.33,.16),21.416,.631,.329,Color("bda693"),"cassette")
	var accents := [Color("c94468"),Color("d3938f"),Color("933167"),IVORY,Color("c65464")]
	for j in 5:
		var u := -11.643+j*.591
		var point := ground_frame(a,u,1.388)
		part(point,Vector3(0,-.068,0),.441,.607,.487,Color("745242"),"wood")
		for k in 6:
			var delta := Vector3(wear.randf_range(-.179,.188),.795+wear.randf_range(-.12,.148),
					wear.randf_range(-.144,.169))
			rod(point.origin+U*.42,point*delta,.013,LEAF,"enamel",5)
			ball(point*delta,Vector3(.126,.121,.128),accents[(j+k)%5],"paint",6)

func cafe(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var wall := Color("a5bfd4")
	var cap := Color("885448")
	rect(f,w,d)
	part(f,Vector3(0,-.384,0),w,3.719,d,wall)
	roof(f,w,d,3.304,1.489,cap,false,wall,.298)
	var a := frame_at(f,w,d,0)
	watertable(a,w,.361,Color("5d6568"))
	for j in 6:
		var x := -6.749+j*2.661
		if absf(x+1.33)<1.531:continue
		arcade(pos(a,x,1.106,.094),1.004,1.717,Color("744f48"))
	var p := pos(a,-1.47,0,.057)
	flight(p,2.796,1.18,1,.151,CONCRETE,false)
	doors(pos(p,0,.148,.061),1.31,2.206,1,Color("663c37"),.483,2.01)
	pediment(pos(p,0,3.057,.631),3.384,1.729,2.317,wall,GRAPHITE)
	shop_strip(pos(p,0,2.427,.742),3.103,.703,"Алые паруса",Color("35729a"),IVORY)
	add_cooler(a,-4.477,2.507)
	for j in 2:
		var table := ground_frame(a,3.151+j*2.172,3.827)
		rod(table.origin-U*.084,table.origin+U*.76,.062,GRAPHITE,"steel",8)
		rod(table.origin+U*.727,table.origin+U*.796,.493,WOOD,"wood",18)
		obstacle(table.origin,.344,7)
		for s: float in [-1.,1.]:
			var chair := pos(table,s*.763,0,.039,s*PI*.5)
			part(chair,Vector3(0,.426,0),.447,.066,.462,WOOD,"wood")
			part(chair,Vector3(0,.433,.21),.427,.423,.059,WOOD,"wood")
			for x in [-.177,.177]:
				for z in [-.178,.178]:
					part(chair,Vector3(x,-.071,z),.033,.513,.032,GRAPHITE,"steel")

func office(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var bureau: bool = b.ks=="s24"
	var c := Color("a39379") if bureau else Color("e1e2d9")
	var z := d*.5
	var front := z if bureau else z-7.75
	var wing := 10.621
	var top := 11.813 if bureau else 10.986
	var under := 1.214 if bureau else .593
	var fh := 3.346
	var main := pos(f,0,0,(front-z)*.5)
	var depth := z+front
	var cap := Color(b.roof)
	rect(main,w,depth)
	roof(main,w,depth,top,2.218,cap,true,c,.413)
	for j in 4:
		var len_ := (w if j<2 else depth)
		var a := frame_at(main,w,depth,j)
		if not bureau and j==0:
			len_ = w-2.*wing
			for s: float in [-1.,1.]:
				var p := pos(f,s*(w-wing)*.5,0,(z+front)*.5)
				var h := z-front
				rect(p,wing,h)
				part(p,Vector3(0,-.51,0),wing,top+.51,h,c,"brickw")
				part(p,Vector3(0,-1.301,0),wing+.151,under+1.301,h+.071,TAUPE,"stone")
				roof(pos(p,0,0,-1.782,PI*.5),h+3.564,wing,top+.081,1.868,cap)
				var face := frame_at(p,wing,h,0)
				for m in 3:
					for k in 3:
						sill_shadow(pos(face,(k-1)*3.159,under+.812+fh*m,0),1.655,1.817)
					sill_shadow(pos(p,s*wing*.5,under+.812+fh*m,.617,s*PI*.5),1.622,1.826)
				downpipe(face,s*(wing*.5-.183),top)
			plane(a,-len_*.5,len_*.5,under,top,c,"brickw")
			watertable(a,len_,under,TAUPE)
			entry(a,5.132,cap,4,1.721,GRAPHITE,true,0.,true,2.493)
			for k in 2:
				window(pos(a,0,under+fh*(k+1)+.704,.032),3.181,2.213,4,1.678)
			continue
		var n := (8 if j<2 else 4) if bureau else (8 if j==1 else 6)
		var pw := len_/n
		watertable(a,len_,under,Color("696b67") if bureau else TAUPE)
		for k in n:
			var u := (float(k)+.5)*pw-len_*.5
			var open_: bool = bureau and j==2 and k in [1,2]
			for level in 3:
				var y := under+fh*level
				var y1 := (top if level==2 else y+fh)
				var lo := k*pw-len_*.5
				var hi := lo+pw
				if open_ and level==0:
					plane(a,lo,hi,y,y1,c)
				else:
					opening(a,lo,hi,y,y1,u,y+.723,2.55 if bureau else 1.861,
							1.921 if bureau else 1.816,c,"plaster" if bureau else "brickw",3)
			if bureau:
				grating(a,u,.183,2.29,.666)
				if k in [2,3,5,6] and j==0:
					for y in [3.966,7.311,10.655]:
						part(a,Vector3(u,y,.331),2.896,.168,.916,TAUPE,"metal")
						for s: float in [-1.,1.]:
							rod(a*Vector3(u+s*1.35,y-.513,.047),a*Vector3(u+s*1.35,y,.786),.023,GRAPHITE,"steel",6)
			elif j==3 and k in [2,4]:
				add_cooler(a,u+1.007,5.958 if k==2 else 9.114)
		for s: float in [-1.,1.]:
			downpipe(a,s*(len_*.5-.279),top)
		if bureau and j==2:
			entry(a,5.391,BLUE,7,2.316,SMOKE,true,0.,true,2.819)
			porch_marker(a,"ШАШИНА","24",-4.329,2.211)
		elif not bureau and j==1:
			porch_marker(a,"ШАШИНА","22",len_*.5-1.144,2.611)
	if bureau:
		var p := frame_at(f,w,d,0)
		barrier(p,-15.62,16.494,2.817,"barrier")

func orpheus(b: Dictionary) -> void:
	var f := block_frame(b)
	var h := 6.734
	var wall := Color("d19b54")
	var blue := Color("3657a1")
	var poly := outline(b)
	t.block(poly)
	for e in elevations(poly,b.y):
		var face: Transform3D = e[0]
		var w: float = e[1]
		plane(face,-w*.5,w*.5,.544,h,wall)
		watertable(face,w,.544,Color("8a756d"))
		part(face,Vector3(0,h-.154,.108),w+.224,.199,.333,IVORY)
		if face.basis.z.dot(f.basis.z)>.94 and (w>20. or (w>6. and w<7.)):continue
		if w<4.2:continue
		var count := maxi(1,roundi(w/4.087))
		for j in count:
			for level in 2:
				var x := w*((j+.5)/count-.5)
				var a := pos(face,x,.943+level*3.011,.052)
				window(a,1.486,1.826,2,1.411,MILK)
	flat_cap(poly,b.y+h,blue)
	mansard(pos(f,-2.889,0,-3.958),34.621,18.471,h,3.407,blue)
	var center := pos(f,0,0,5.297)
	for s: float in [-1.,1.]:
		var ext := 13.21 if s>0. else 10.008
		var y := h+(.16 if s>0. else .08)
		var d := ext+2.759
		var p := pos(f,16.866*s,0,ext)
		var roof_frame := pos(p,0,0,-d*.5)
		mansard(roof_frame,6.617,d,y,3.418,blue)
		for x in [-1.604,1.604]:
			window(pos(p,x,4.163,.101),1.537,1.898,2,1.433)
			dormer(pos(p,x,0,.336),y+.564,1.329,1.983,blue)
			if s<0.:window(pos(p,x,1.027,.1),1.449,1.838,2,1.4)
		var side := frame_at(roof_frame,6.617,d,2 if s<0. else 3)
		for j in 3:
			dormer(pos(side,(j-1)*d*.277,0,.328),y+.559,1.335,1.916,blue)
		downpipe(p,s*3.133,h)
		for x in [7.871,11.771]:
			for level in 2:
				window(pos(center,x*s,1.003+3.113*level,.042),1.602,1.91,2,1.437)
			dormer(pos(center,x*s,0,.333),h+.487,1.45,2.176,blue)
	atrium(pos(center,-1.239,0,.007))
	var panel := pos(center,4.895,0,.097)
	part(panel,Vector3(0,0,0),2.652,10.143,.379,wall)
	part(panel,Vector3(0,9.973,0),2.764,.197,.508,blue,"metal")
	for j in 5:
		letters("ОРФЕЙ"[j],pos(panel,0,8.666-1.312*j,.211),1.044,1.037,Color("27457c"),.105)
	var right := pos(f,16.867,0,13.245)
	flight(right,5.129,1.33,2,.157,CONCRETE,false)
	doors(pos(right,-.918,.314,.096),1.887,2.477,2,IVORY,.393,2.121)
	window(pos(right,1.443,.813,.078),2.007,1.863,2,1.334)
	bars(pos(right,1.443,.816,.247),2.06,1.859)
	part(right,Vector3(0,2.943,.097),6.625,1.205,.326,TOMATO,"enamel")
	var p := right*Vector3(-2.436,3.596,.265)
	rod(p,p+right.basis.z*.071,.66,IVORY,"enamel",24)
	rod(p+right.basis.z*.074,p+right.basis.z*.121,.588,TOMATO,"enamel",24)
	letters("5",pos(right,-2.458,3.573,.392),.798,.979,IVORY,.04)
	letters("Пятёрочка",pos(right,.61,3.534,.274),4.371,.583,IVORY,.053)
	ball(p+right.basis.z*.132+U*.531+right.basis.x*.278,Vector3(.279,.136,.047),LEAF,
			"paint",8,right.basis.rotated(right.basis.z,.296))
	part(right,Vector3(-3.284,3.072,.081),.809,3.661,.338,IVORY,"enamel")
	for j in 7:
		letters("РУСАЛКА"[j],pos(right,-3.278,6.273-j*.461,.282),.31,.397,TOMATO if j%2==0 else BLUE,.035)
	for span in [Vector2(-20.167,-2.803),Vector2(.438,14.771),Vector2(19.047,21.217)]:
		barrier(f,span.x,span.y,18.733,"ribbon")
	for s: float in [-1.,1.]:
		var p0 := pos(f,s*20.52,0,0,s*PI*.5)
		barrier(p0,-18.732*s,-13.528*s,0.,"ribbon")
		plant(f,-1.24+5.23*s,12.393,1.832,.883)

func atrium(f: Transform3D) -> void:
	var rim := [Vector2(-4.622,-.073),Vector2(-4.027,3.019),Vector2(-2.194,4.817),
			Vector2(2.194,4.817),Vector2(4.027,3.019),Vector2(4.622,-.073)]
	var cap := Color("627cb8")
	var rimcolour := Color("8398ab")
	var high := 10.679
	var peak := f*Vector3(0,14.191,2.733)
	var hull := PackedVector2Array()
	for uv: Vector2 in rim:
		hull.append(Town.v2(f*Vector3(uv.x,0,uv.y)))
	t.block(hull)
	flat_cap(hull,f.origin.y+2.656,PEWTER)
	for i in rim.size()-1:
		var q: Vector2 = rim[i]
		var r: Vector2 = rim[i+1]
		var u := q.direction_to(r)
		var cen := (q+r)*.5
		var wall := pos(f,cen.x,0,cen.y,-atan2(u.y,u.x))
		var w := q.distance_to(r)
		var left := f*Vector3(q.x,high,q.y)
		var right := f*Vector3(r.x,high,r.y)
		t.quad("metal",left,right,peak,peak,cap,Rect2(0,0,w,5.341))
		rod(left,peak,.056,INDIGO,"enamel",7)
		rod(left,right,.084,rimcolour,"enamel",8)
		if i==rim.size()-2:rod(right,peak,.056,INDIGO,"enamel",7)
		part(wall,Vector3(0,2.658,.044),w+.102,.811,.318,IVORY,"cassette")
		var n := roundi(w/1.398)
		var h := (high-3.454)/4.
		t.quad("ks_cobalt",wall*Vector3(-w*.5,3.454,0),wall*Vector3(w*.5,3.454,0),
				right,left,IVORY,Rect2(0,0,n,4.))
		for j in n+1:
			var x := w*(float(j)/n-.5)
			part(wall,Vector3(x,3.454,.031),.067,high-3.458,.098,
					rimcolour if j==0 or j==n else GRAPHITE,"enamel")
		for j in 5:
			part(wall,Vector3(0,3.458+j*h,.043),w+.073,.053,.104,GRAPHITE,"enamel")
		if i==2:
			doors(pos(wall,0,.129,.033),3.667,2.515,4,INDIGO,.215,2.123)
			flight(wall,4.366,1.121,1,.141,TAUPE,false)
			letters("ОРФЕЙ",pos(wall,0,3.057,.216),2.412,.412,BLUE,.056)
			entry_light(wall,0,2.567,.145)
		else:
			watertable(wall,w,.271,PEWTER)
			window(pos(wall,0,.389,.038),w-.136,2.179,n,1.691,INDIGO,.276)
	ball(peak,Vector3(.107,.21,.107),IVORY,"steel",7)

func pavilion(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var h := 3.672
	t.block(poly)
	var blue := Color("333a89")
	var wall := Color("c5c6bf")
	for e in elevations(poly,b.y):
		var face: Transform3D = e[0]
		var w: float = e[1]
		plane(face,-w*.5,w*.5,.373,h,wall,"cassette")
		watertable(face,w,.378,Color("696b67"))
		part(face,Vector3(0,h-.238,.063),w+.128,.262,.275,blue,"metal")
		if w>18.:
			var n := ceili(w/6.44)
			for i in n:
				var x := w*((i+.5)/n-.5)
				window(pos(face,x,1.384,.063),2.694,1.317,3,1.071,IVORY,.247)
	flat_cap(poly,b.y+h,Color(b.roof))
	# Short return faces Shashina. The corner of the Ozon kiosk is recessed
	# two metres from the shelter. Visitors can walk under its canopy.
	var shop := pos(f,18.483,0,-3.065,PI*.5)
	var stop := pos(f,20.724,0,2.847,PI*.5)
	part(shop,Vector3(0,.026,.057),4.332,3.587,.233,blue,"cassette")
	doors(pos(shop,0,.123,.192),2.031,2.548,2,INDIGO,.22,2.17)
	flight(shop,2.423,1.594,1,.125,TAUPE,false)
	shop_strip(pos(shop,.013,2.767,.351),4.449,1.059,"OZON",blue,IVORY)
	part(shop,Vector3(2.126,2.754,.722),.156,.835,1.029,blue,"enamel")
	part(stop,Vector3(-1.257,2.535,1.419),8.769,.176,3.207,IVORY,"metal")
	part(stop,Vector3(-1.26,2.662,1.434),8.863,.697,3.224,Color("e1e3d8"),"cassette")
	for x in [-5.481,-2.889,.227,2.967]:
		part(stop,Vector3(x,-.216,2.766),.074,2.821,.076,Color("375769"),"enamel")
		obstacle(stop*Vector3(x,0,2.766),.08,6)
	letters("Остановка  «Военкомат»",pos(stop,-1.167,3.004,3.064),7.579,.412,Color("584440"),.036)
	letters("Военкомат",pos(stop,-5.701,3.001,1.441,-PI*.5),2.708,.307,Color("584440"),.039)
	for k in 2:
		var seat := pos(stop,-1.29+k*2.519,.0,.598)
		for s: float in [-1.,1.]:
			part(seat,Vector3(s*.876,-.222,0),.058,.694,.448,GRAPHITE,"steel")
		for j in 4:
			part(seat,Vector3(0,.423,-.208+.141*j),2.288,.081,.132,Color("84634b"),"wood")
		t.add_deck(seat,2.297,.539,seat.origin.y+.51)
	entry_light(stop,-1.224,2.47,1.16)

func kiosk(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var a := frame_at(f,w,d,2)
	var c := Color("c3b699")
	rect(f,w,d)
	part(f,Vector3(0,-.477,0),w,3.883,d,c)
	part(f,Vector3(0,3.282,0),w+.313,.597,d+.353,Color("a34131"),"metal")
	part(f,Vector3(0,3.869,0),w+.539,.081,d+.519,Color("b75342"),"enamel")
	for j in 2:
		var p := pos(a,(j-.5)*5.293,0,.053)
		doors(pos(p,.552,.157,.068),1.297,2.348,1,IVORY,.754,2.052)
		flight(pos(p,.584,0,.051),1.842,1.347,1,.15,CEMENT,false)
		window(pos(p,-1.114,.816,.097),1.678,1.756,2,1.279)
		awning(pos(p,0,0,.037),5.201,1.42,2.714,Color("ad463b"))
	shop_strip(pos(a,2.613,2.847,1.538),5.031,.699,"Цветочный",Color("3d2c2d"),IVORY)
	shop_strip(pos(a,-2.627,2.847,1.538),5.127,.701,"ФОТО  ·  РЕКЛАМА",Color("302e2b"),Color("e4c78b"))
	for x in [2.019,4.279]:
		pot(a,x,1.215)
	var end := frame_at(f,w,d,0)
	add_cooler(end,-3.489,2.551)
	entry(pos(end,1.356,0,.057),1.833,VERMILION,1,1.379,IVORY,false,0.,false,1.244)

func mansard_shop(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var top := 7.274
	var c := Color("ded1b2")
	var red := Color("c64031")
	var tile := Color("6b4142")
	var plinth := Color("423f41")
	t.block(poly)
	var street := pos(f,-16.025,0,0,-PI*.5)
	var south := pos(f,0,0,-9.327,PI)
	for e in elevations(poly,b.y):
		var face: Transform3D = e[0]
		var w: float = e[1]
		var shop := face.basis.z.dot(street.basis.z)>.875 or face.basis.z.dot(south.basis.z)>.875
		plane(face,-w*.5,w*.5,.786,top,c)
		watertable(face,w,.788,plinth if shop else Color("8a6054"))
		part(face,Vector3(0,top-.187,.129),w+.283,.249,.527,IVORY)
		if shop:
			part(face,Vector3(0,.813,.014),w+.086,2.526,.128,Color("d4d0c7"),"cassette")
			part(face,Vector3(0,3.319,.148),w+.296,.874,.272,red,"cassette")
		elif w>6.:
			var n := maxi(2,floori(w/4.059))
			for j in n:
				window(pos(face,w*((j+.5)/n-.5),4.697,.047),1.582,1.722,2,1.334,IVORY)
	flat_cap(poly,b.y+top,Color(b.roof))
	mansard(pos(f,0,0,-2.36),31.971,13.872,top,3.19,tile,"ks_shingle")
	mansard(pos(f,-10.882,0,5.093),10.202,8.398,top+.033,3.181,tile,"ks_shingle")
	for face: Transform3D in [street,south]:
		var on_end := face==street
		var central := .264 if on_end else 3.747
		var row := [-7.05,-3.645,3.682,7.025] if on_end else [-13.81,-9.787,-5.868,-1.69,8.311,12.722]
		for x: float in row:
			window(pos(face,x,1.117,.127),1.691,1.931,3,1.228,IVORY)
			window(pos(face,x,4.876,.091),1.667,1.686,2,1.276)
			if not on_end or absf(x)>5.:
				dormer(pos(face,x,0,.353),top+.584,1.594,1.891,Color("d9d3c4"))
		var bay := pos(face,central,0,.348)
		part(bay,Vector3(0,4.178,-.314),4.216,5.712,1.137,c)
		pediment(pos(bay,0,9.852,.41),4.823,1.068,2.947,c,tile)
		window(pos(bay,0,4.719,.291),1.981,1.87,2,1.543)
		window(pos(bay,0,7.815,.303),2.064,1.892,2,1.441)
		if on_end:
			window(pos(face,central,1.107,.121),2.308,1.959,3,1.135)
		else:
			flight(bay,5.18,1.269,4,.162,TAUPE,false)
			side_ramp(bay,-1,-2.59,6.886,1.266,.648,TAUPE)
			doors(pos(face,central,.643,.143),2.651,2.548,2,GRAPHITE,.223,2.127)
			awning(bay,4.389,1.683,3.257,Color("8a5344"),true,true,.437)
			for s: float in [-1.,1.]:
				part(bay,Vector3(s*1.76,.623,1.278),.39,2.927,.461,COCOA,"stone")
		shop_strip(pos(bay,0,3.282,.461 if on_end else 1.736),4.87,1.011,"МАГНИТ",red,IVORY)
	var service := pos(f,-11.717,0,9.311)
	entry(service,3.88,TAUPE,3,2.41,GRAPHITE,false,0.,true)
	porch_marker(street,"ШАШИНА","38",8.137,2.396,.214)
