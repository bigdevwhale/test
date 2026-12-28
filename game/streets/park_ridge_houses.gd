extends "res://game/commercial.gd"
## The first two garden fronts on Shkolnaya, opposite Pereulok Pobedy.
## Local X follows the frontage, local Z faces downhill. Origin is the mapped gate.
const SIDES := Color("dedbd1")
const BAKED := Color("b5956f")
const SILVER := Color("b8bebb")
const IRON := Color("44474a")
const PALE := Color("dfded2")
const TILE_RED := Color("9e413d")
const RED_CAP := Color("7c332d")
const GREY_CAP := Color("8b9395")
const AGED := Color("85807b")
const BOARD := Color("845e42")
const STAIN := Color("59433a")
const DOOR := Color("6b4140")
var plot := Transform3D.IDENTITY

func build(number: int, y: float) -> void:
	plot = Transform3D(Basis(U,.426),Vector3(1154.49,y,-464.83))
	dice.seed = 256318+number*47
	if number==24:
		west()
		west_yard()
	elif number==26:
		green_home()
	elif number==20:
		corner_home()
	else:
		east()
		east_yard()

func grade_point(u: float, v: float) -> Vector3:
	var p := plot*Vector3(u,0,v)
	return t.gy(p.x,p.z)

func shell(f: Transform3D, w: float, d: float, h: float, tint: Color, material: String) -> void:
	rect(f,w+.08,d+.08)
	if t.restoring:return
	part(f,Vector3(0,-1.167,0),w+.094,1.569,d+.094,Color("858179"),"stone")
	part(f,Vector3(0,.388,0),w+.116,.061,d+.116,Color("aaa89d"),"paint")
	part(f,Vector3(0,.44,0),w,h-.44,d,tint,material)
	part(f,Vector3(0,h-.154,0),w+.088,.167,d+.088,PALE,"paint")
	for i: int in [-1,1]:
		for j: int in [-1,1]:
			part(f,Vector3((w*.5-.043)*i,.436,(d*.5-.043)*j),.147,h-.57,.147,PALE,"paint")

# Each slope has an underside, a thin metal rake and a white return at the
# eaves. The exposed sheet has a matte colour coating.
func roof(f: Transform3D, w: float, d: float, h: float, rise: float,
		tint: Color, zinc: Color, gable: Color, over := .417) -> void:
	if t.restoring:return
	var x := w*.5+over
	var z := d*.5+over
	var eaves := h-over*rise/(.5*d)+.117
	var top := h+rise+.117
	var wsl := Vector2(z,top-eaves).length()
	for side: int in [-1,1]:
		var a := f*Vector3(-side*x,eaves,side*z)
		var b := f*Vector3(side*x,eaves,side*z)
		var c := f*Vector3(side*x,top,0)
		var e := f*Vector3(-side*x,top,0)
		t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,wsl))
		var low := U*.117
		t.quad("paint",b-low,a-low,e-low,c-low,PALE,Rect2(0,0,x*2.,wsl))
		t.quad("paint",a-low,b-low,b,a,PALE,Rect2(0,0,x*2.,.117))
		t.quad("paint",b-low,c-low,c,b,PALE,Rect2(0,0,wsl,.117))
		t.quad("paint",e-low,a-low,a,e,PALE,Rect2(0,0,wsl,.117))
		rod(a,b,.037,zinc,"enamel",6)
		rod(b,c,.041,zinc,"enamel",6)
		rod(e,a,.041,zinc,"enamel",6)
		var left := f*Vector3(side*w*.5,h-.004,side*d*.5)
		var right := f*Vector3(side*w*.5,h-.004,-side*d*.5)
		var peak := f*Vector3(side*w*.5,h+rise+.012,0)
		t.quad("siding_wall",left,right,peak,peak,gable,Rect2(0,0,d,rise))
	rod(f*Vector3(-x-.037,top,0),f*Vector3(x+.037,top,0),.073,zinc,"enamel",8)

func window_at(f: Transform3D, width_: float, height_: float) -> void:
	part(f,Vector3(0,-.061,.012),width_+.137,height_+.124,.058,FRAME)
	t.blocks.room(f.translated_local(B*.052),width_,height_)
	part(f,Vector3(0,-.089,.096),width_+.164,.052,.23,ALU,"enamel")

func chimney(f: Transform3D, h: float, w := .52) -> void:
	if t.restoring:return
	part(f,Vector3(0,h-.82,0),w,1.34,.455,PALE,"brickw")
	part(f,Vector3(0,h+.47,0),w+.089,.073,.51,SILVER,"enamel")
	for i: int in [-1,1]:
		for j: int in [-1,1]:
			part(f,Vector3((w-.11)*.5*i,h+.542,.162*j),.031,.163,.028,IRON,"enamel")
	part(f,Vector3(0,h+.69,0),w+.117,.056,.552,IRON,"enamel")

func drain(f: Transform3D, w: float, d: float, h: float, side: int) -> void:
	if t.restoring:return
	var x := (w*.5-.16)*side
	var z := d*.5
	var neck := f*Vector3(x,h-.16,z+.473)
	var along := f.basis.x
	rod(neck-along*(w+.235)*side,neck+along*.555*side,.066,PALE,"enamel",7)
	var p := f*Vector3(x,.0,z+.081)
	pipe([neck,neck-U*.123,p+U*(h-.531),p+U*.326,p+f.basis.z*.107+U*.204],.049,PALE,"enamel",7)
	for y in [.65,2.38]:
		rod(p+U*y,p+U*(y+.047),.057,ZINC,"enamel",7)

func doorstep(f: Transform3D, tint: Color) -> void:
	part(f,Vector3(0,.41,.053),1.103,2.14,.074,Color("a8a398"))
	part(f,Vector3(0,.41,.092),.972,2.047,.062,tint,"paint")
	for v in [.59,1.22]:
		part(f,Vector3(0,v,.137),.726,.437 if v<1. else 1.036,.031,tint.lightened(.064))
	part(f,Vector3(.357,1.31,.154),.083,.243,.031,IRON,"enamel")
	rod(f*Vector3(.354,1.471,.198),f*Vector3(.194,1.471,.198),.016,ALU)
	var canopy := pos(f,0,2.751,.565).rotated_local(R,.146)
	part(canopy,Vector3(0,-.071,0),1.62,.092,1.196,tint,"steel_wall")
	for side: int in [-1,1]:
		rod(f*Vector3(.675*side,2.227,.076),f*Vector3(.675*side,2.644,1.012),.019,IRON)
	for i in 3:
		var step_ := pos(f,0,0,.411+i*.292 if i else .276)
		var step_y := .41-i*.139
		part(step_,Vector3(0,-.735,0),1.38,.735+step_y,.566 if not i else .291,AGED,"stone")
		t.add_deck(step_,1.38,.566 if not i else .291,f.origin.y+step_y)

# Two pitched roofs along the street and a narrower return uphill.
# The attic window belongs to the end gable left of the front windows.
func west() -> void:
	var main := pos(plot,-14.64,0,-6.28)
	shell(main,9.84,7.96,3.257,SIDES,"siding_wall")
	roof(main,9.84,7.96,3.257,2.978,TILE_RED,RED_CAP,SIDES)
	var back := pos(plot,-15.475,0,-12.95)
	shell(back,7.45,5.38,3.208,SIDES,"siding_wall")
	roof(back,7.45,5.38,3.208,1.837,Color("913b3b"),RED_CAP,SIDES,.299)
	var wing := pos(plot,-8.39,0,-9.11,-PI*.5)
	shell(wing,12.3,2.66,2.87,SIDES,"siding_wall")
	roof(wing,12.3,2.66,2.87,1.081,RED_CAP,RED_CAP,SIDES,.316)
	for u: float in [-16.96,-11.89]:
		window_at(pos(plot,u,1.202,-2.3),1.81,1.369)
	for cord: float in [-15.95,-12.97]:
		chimney(pos(plot,cord,0,-6.542),6.167,.482)
	var end := pos(plot,-19.56,0,-6.28,-PI*.5)
	window_at(pos(end,0,4.047,0),.668,1.191)
	window_at(pos(end,-2.31,1.364,0),1.18,1.116)
	window_at(pos(plot,-9.72,4.04,-6.28,PI*.5),.668,1.19)
	doorstep(pos(end,.79,0,0),Color("39594c"))
	# Small dish and weatherproof meter inside the fence by the gate.
	var mount := pos(end,1.911,2.811,.188)
	part(mount,Vector3(0,-.294,-.126),.038,.311,.194,ZINC,"enamel")
	var aim := mount.rotated_local(U,-.47).rotated_local(R,-.328)
	ball(aim.origin,Vector3(.289,.296,.054),PALE,"enamel",10,aim.basis)
	rod(aim*Vector3(0,-.223,.01),aim*Vector3(0,-.061,.312),.012,IRON,"enamel",5)
	part(aim,Vector3(0,-.087,.31),.057,.043,.081,ZINC,"enamel")
	part(end,Vector3(1.727,1.524,.134),.422,.573,.239,Color("999c9b"),"enamel")
	for u: float in [-17.316,-13.213]:
		window_at(pos(plot,u,1.219,-15.64,PI),1.49,1.304)
	for v: float in [-13.48,-9.13,-4.76]:
		window_at(pos(plot,-7.06,1.357,v,PI*.5),1.193,1.07)
	drain(main,9.84,7.96,3.257,-1)

# Opposite side of the entrance. The pale main roof sits behind orchard
# trees and the front canopy beside a short, lower roof of red sheets.
func east() -> void:
	var main := pos(plot,17.89,0,-9.55,-PI*.5)
	var tint := Color("d8ccae")
	shell(main,11.88,7.90,3.267,tint,"brickw")
	roof(main,11.88,7.90,3.267,2.352,Color("aab1b4"),GREY_CAP,PALE)
	chimney(pos(plot,18.424,0,-13.403),5.562,.512)
	var side := pos(plot,23.69,0,-7.06)
	shell(side,3.7,6.4,2.932,Color("b1a387"),"siding_wall")
	roof(side,3.7,6.4,2.932,1.316,TILE_RED,RED_CAP,PALE,.312)
	for u: float in [16.016,19.564]:
		window_at(pos(plot,u,1.284,-3.61),1.504,1.352)
		window_at(pos(plot,u,1.36,-15.49,PI),1.328,1.193)
	window_at(pos(plot,17.89,3.993,-3.61),.65,.827)
	for v: float in [-13.54,-9.236,-5.75]:
		window_at(pos(plot,13.94,1.167,v,-PI*.5),1.751,1.424)
	window_at(pos(plot,21.84,1.36,-13.19,PI*.5),1.236,1.213)
	window_at(pos(plot,24.298,1.276,-3.86),1.24,1.332)
	doorstep(pos(plot,22.716,0,-3.86),Color("7e624e"))
	drain(main,11.88,7.9,3.267,1)
	var canopy := pos(plot,22.83,0,-2.596)
	part(canopy.translated_local(U*2.757).rotated_local(R,.137),Vector3.ZERO,5.613,.135,2.738,RED_CAP,"steel_wall")
	for u: float in [-2.49,.829,2.363]:
		part(canopy,Vector3(u,-.142,1.312),.107,2.801,.098,Color("71553b"),"post")
	part(canopy,Vector3(0,2.522,1.32),5.505,.132,.087,Color("78583f"),"planks")

func garage(u: float, z: float, w: float, d: float, h: float, brick: Color, door: Color, top: Color) -> void:
	var centre := grade_point(u,z)
	centre.y = grade_point(u,z+d*.33).y
	var f := Transform3D(plot.basis,centre)
	rect(f,w+.07,d+.07)
	if t.restoring:return
	part(f,Vector3(0,-.773,0),w+.08,.984,d+.08,AGED,"stone")
	part(f,Vector3(0,.202,0),w,h-.202,d,brick,"brick")
	var zed := d*.5
	var half := w*.5-.33
	# Slightly pitched roof and visible folded edge.
	var cap := f.translated_local(U*h).rotated_local(R,-.037)
	part(cap,Vector3(0,-.043,0),w+.263,.152,d+.433,top,"steel_wall")
	part(cap,Vector3(0,-.162,zed+.193),w+.274,.203,.086,top.darkened(.17),"enamel")
	part(f,Vector3(0,.021,zed+.047),2.*half,.313,.41,AGED,"stone")
	part(f,Vector3(0,.037,zed+.089),2.*half+.093,h-.112,.136,IRON,"enamel")
	for s: int in [-1,1]:
		var leaf := f.translated_local(Vector3(s*half*.5,0,zed+.153))
		part(leaf,Vector3(0,.086,.009),half-.029,h-.22,.062,door,"paint")
		part(leaf,Vector3(0,h-.23,.059),half-.018,.056,.055,door.darkened(.123),"enamel")
		var point := leaf*Vector3(-s*(half*.5-.145),1.261,.084)
		rod(point+U*.093,point-U*.085,.018,ZINC,"enamel",6)
		for y: float in [.321,1.92]:
			var hinge := leaf*Vector3(s*(half*.5-.017),y,.057)
			rod(hinge,hinge+U*.163,.024,IRON,"enamel",6)
		if u>0.:
			for j in 9:
				part(leaf,Vector3((j-4)*half*.104,.098,.049),.034,h-.382,.022,door.darkened(.057))

func fence_post(p: Vector3, h: float, col: Color) -> void:
	var f := Transform3D(plot.basis,p)
	part(f,Vector3(0,-.179,0),.083,h+.226,.083,col,"paint")
	part(f,Vector3(0,h+.033,0),.103,.034,.103,col.darkened(.116),"enamel")

func fence_line(points: Array, height_: float, solid: bool) -> void:
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var k := maxi(1,ceili(a.distance_to(b)/2.43))
		var p := grade_point(a.x,a.y)
		t.rail(Town.v2(p),Town.v2(grade_point(b.x,b.y)))
		if t.restoring:continue
		if i==0:fence_post(p,height_+.051,IRON if solid else STAIN)
		for j in k:
			var pt := a.lerp(b,float(j+1)/k)
			var q := grade_point(pt.x,pt.y)
			var axis := p.direction_to(q)
			var f := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(p+q)*.5)
			var span := p.distance_to(q)
			var h := height_+dice.randf_range(-.047,.031)
			if solid:
				# Galvanised sheets catch the light in individual bays.
				var shade := Color("a4aaae").lerp(Color("bec2c3"),dice.randf())
				part(f,Vector3(0,-.287,0),span+.037,.421,.123,Color("717169"),"stone")
				part(f,Vector3(0,.068,0),span-.035,h-.068,.047,shade,"steel_wall")
				part(f,Vector3(0,h-.024,0),span-.034,.041,.067,shade.darkened(.052),"enamel")
			else:
				for y: float in [.321,1.076]:
					part(f,Vector3(0,y,-.021),span,.074,.054,STAIN,"planks")
				var pickets := maxi(2,floori(span/.139))
				for m in pickets:
					var offset := span*((m+.5)/pickets-.5)
					var tint := BOARD.lerp(Color("a9845f"),dice.randf_range(.04,.84))
					var rise := h-.058+sin(m*4.29)*.019
					var board := pos(f,offset,.027,.035)
					part(board,Vector3.ZERO,dice.randf_range(.068,.086),rise,.036,tint,"post")
			fence_post(q,h+.034,IRON if solid else STAIN)
			p=q

func wicket() -> void:
	# Leave room between the open leaf and the hedge on the brick side.
	var p := grade_point(-21.578,1.184)
	var q := grade_point(-22.11,.107)
	t.rail(Town.v2(p),Town.v2(q))
	if t.restoring:return
	var x := p.direction_to(q)
	var w := p.distance_to(q)
	var f := Transform3D(Basis(x,U,x.cross(U).normalized()),(p+q)*.5)
	for h in [.257,1.132]:
		part(f,Vector3(0,h,0),w,.088,.058,STAIN,"post")
	for j in 9:
		part(f,Vector3(w*(float(j)/9.-.444),.086,.034),.084,1.363,.045,BOARD,"post")
	rod(p+U*.258,q+U*1.193,.022,STAIN,"enamel",5)
	part(f,Vector3(w*.39,.929,.083),.161,.058,.068,ZINC,"enamel")

func west_yard() -> void:
	garage(-31.59,-2.81,4.59,6.11,2.788,Color("b1af9e"),SILVER,Color("a7a5a2"))
	garage(-26.86,-2.78,4.77,6.25,2.715,BAKED,DOOR,Color("969795"))
	fence_line([Vector2(-24.44,.349),Vector2(-21.578,1.184)],1.42,false)
	wicket()
	fence_line([Vector2(-19.855,1.183),Vector2(-12.686,.784),Vector2(-6.19,.281),
			Vector2(-5.238,-.641),Vector2(-4.406,-4.592)],1.423,false)
	fence_line([Vector2(-4.406,-4.592),Vector2(-4.162,-10.287),
			Vector2(-4.514,-16.341),Vector2(-5.806,-21.209)],1.604,true)

func east_yard() -> void:
	garage(27.231,-5.015,3.257,8.52,2.94,Color("bdb79f"),FRAME,Color("a95047"))
	garage(30.612,-4.953,3.439,8.271,2.923,Color("b7b29b"),SILVER,Color("aa5245"))
	fence_line([Vector2(4.076,-18.669),Vector2(4.497,-11.099),Vector2(5.243,-4.014),
			Vector2(6.298,-.471),Vector2(8.311,.867),Vector2(12.463,1.127),
			Vector2(19.427,1.256),Vector2(23.866,.949),Vector2(25.617,-.773)],1.469,true)

# Two neighbouring roofs visible on either side of the turn. No. 26 has a
# green gable along the street, pale lap siding and a detached garage.
const MINT := Color("a4c699")
const SPRUCE := Color("377757")
const GREEN_GATE := Color("315a47")
const GARNET := Color("843d3f")

func green_home() -> void:
	var main := pos(plot,-44.28,0,-6.67)
	shell(main,11.36,10.10,3.193,MINT,"siding_wall")
	roof(main,11.36,10.10,3.193,3.31,SPRUCE,GREEN_GATE,PALE,.392)
	for i: int in [-1,1]:
		var end := pos(main,5.68*i,0,0,i*PI*.5)
		window_at(pos(end,0,4.027,0),.871,1.311)
		window_at(pos(end,2.476,1.179,0),1.392,1.31)
		if i<0:window_at(pos(end,-1.983,1.186,0),1.31,1.31)
		else:doorstep(pos(end,-1.84,0,0),GREEN_GATE)
	for u: float in [-47.06,-41.43]:
		window_at(pos(plot,u,1.181,-1.62),1.713,1.363)
		window_at(pos(plot,u,1.201,-11.72,PI),1.542,1.29)
	drain(main,11.36,10.1,3.193,-1)
	# Antenna and small dish above the ridge.
	var pin := main*Vector3(-3.941,6.422,-.472)
	rod(pin-U*.658,pin+U*.734,.013,ZINC,"enamel",6)
	var aerial := pos(main,-3.941,7.079,-.472,.514)
	part(aerial,Vector3.ZERO,1.171,.016,.018,ALU,"enamel")
	for i in 5:part(aerial,Vector3((i-2)*.24,0,0),.013,.018,.411-.038*i,ZINC,"enamel")
	var aim := pos(main,1.712,6.546,-.221,-.51).rotated_local(R,-.26)
	ball(aim.origin,Vector3(.32,.33,.06),Color("c2ba9e"),"enamel",10,aim.basis)
	rod(aim*Vector3(.0,-.249,.03),aim*Vector3(.0,-.041,.344),.012,AGED,"enamel",6)
	garage(-54.87,-3.35,4.91,8.26,2.792,Color("c8c8bf"),Color("393837"),SILVER)
	green_fence()
	garden_post()

func green_fence() -> void:
	var a := grade_point(-52.41,.626)
	var b := grade_point(-38.638,.773)
	t.rail(Town.v2(a),Town.v2(b))
	var bench := Transform3D(plot.basis,grade_point(-39.388,1.267)).rotated_local(U,.168)
	if t.restoring:return
	var axis := a.direction_to(b)
	var f := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(a+b)*.5)
	var span := a.distance_to(b)
	var n := maxi(13,roundi(span/.12))
	for j in 8:
		var p := a.lerp(b,float(j)/7)
		fence_post(p,1.423,GREEN_GATE)
	for y in [.243,1.028]:
		part(f,Vector3(0,y,-.021),span,.061,.041,GREEN_GATE,"enamel")
	for i in n:
		var tint := GREEN_GATE.lerp(Color("366950"),sin(i*4.66)*.3+.32)
		var x := span*((i+.5)/n-.5)
		part(f,Vector3(x,.016,.023),.082,1.319,.043,tint,"post")
	# White garden bench is just inside the end of the drive.
	for side: int in [-1,1]:
		for z in [-.19,.212]:
			part(bench,Vector3(.561*side,-.101,z),.044,.951 if z<0. else .576,.044,PALE,"enamel")
		part(bench,Vector3(.561*side,.36,.0),.054,.051,.502,PALE,"enamel")
	for i in 4:
		part(bench,Vector3(.0,.414,(i-1.5)*.117),1.26,.037,.106,PALE,"planks")
	for h: float in [.606,.771]:
		part(bench,Vector3(.0,h,-.188),1.269,.128,.037,PALE,"planks")

func garden_post() -> void:
	var p := grade_point(-50.31,4.814)
	obstacle(p,.11,8)
	if t.restoring:return
	part(Transform3D(plot.basis,p),Vector3(0,-.198,0),.087,1.36,.097,PALE,"paint")
	var cover := pos(Transform3D(plot.basis,p),0,.831,0)
	part(cover,Vector3.ZERO,.431,.594,.297,SILVER,"enamel")
	part(cover,Vector3(0,.582,0),.495,.069,.378,IRON,"enamel")
	part(cover,Vector3(0,.484,.159),.317,.033,.011,AGED,"enamel")
	part(cover,Vector3(.146,.265,.16),.037,.044,.023,ZINC,"enamel")

func corner_home() -> void:
	var turn := pos(plot,49.61,0,-.41,-.692)
	plot = turn
	shell(turn,10.6,12.68,3.389,Color("d3c7ac"),"brickw")
	roof(turn,10.6,12.68,3.389,3.138,Color("a74640"),RED_CAP,PALE,.437)
	drain(turn,10.6,12.68,3.389,1)
	chimney(pos(plot,-1.521,0,.681),6.455,.531)
	var return_ := pos(plot,-6.765,0,1.72)
	shell(return_,2.93,4.96,2.911,Color("c9bea9"),"brickw")
	roof(return_,2.93,4.96,2.911,1.133,Color("a33a34"),RED_CAP,PALE,.326)
	window_at(pos(plot,-6.733,1.277,4.2),1.326,1.181)
	doorstep(pos(plot,-8.23,0,1.637,-PI*.5),GARNET)
	for x: float in [-3.649,.082,3.605]:
		window_at(pos(plot,x,1.215,6.34),1.537,1.443)
		window_at(pos(plot,x,1.327,-6.34,PI),1.493,1.312)
	for side: int in [-1,1]:
		var f := pos(plot,5.3*side,0,0,PI*.5*side)
		window_at(pos(f,0,4.511,0),.834,1.02)
		window_at(pos(f,4.508*side,1.221,0),1.281,1.451)
		window_at(pos(f,2.351*side,1.221,0),1.281,1.451)
	# Satellite dish just below the eaves on the return to No. 22.
	var s := pos(plot,-7.38,2.817,4.398,-.45).rotated_local(R,-.313)
	ball(s.origin,Vector3(.326,.331,.06),PALE,"enamel",10,s.basis)
	rod(s*Vector3(0,-.229,0),s*Vector3(0,-.105,.321),.014,ZINC,"enamel",6)
	part(s,Vector3(.0,-.113,.32),.036,.051,.056,FRAME,"enamel")
	var curb := Vector2(-5.226,9.663)
	var far := Vector2(13.104,9.663)
	var a := grade_point(curb.x,curb.y)
	var b := grade_point(far.x,far.y)
	red_masonry(a,b)
	var end := grade_point(13.21,1.496)
	red_masonry(b,end)
	# A separate red-capped garage remains square to the drive.
	plot = Transform3D(Basis.IDENTITY,Vector3(1186.915,turn.origin.y,-483.586))
	garage(0,0,4.872,7.257,2.839,Color("b29e8a"),GARNET,RED_CAP)

func red_masonry(a: Vector3, b: Vector3) -> void:
	t.rail(Town.v2(a),Town.v2(b))
	if t.restoring:return
	var n := maxi(2,roundi(a.distance_to(b)/3.643))
	var previous := a
	for i in n+1:
		var site := a.lerp(b,float(i)/n)
		site.y=t.world.ground(site.x,site.z)
		var pin := Transform3D(plot.basis,site)
		var limestone := Color("d3c7ae")
		part(pin,Vector3(0,-.263,0),.378,1.942,.383,limestone,"brickw")
		part(pin,Vector3(0,1.637,0),.432,.087,.443,PALE,"stone")
		part(pin,Vector3(0,1.716,0),.453,.047,.455,Color("887663"),"enamel")
		if i:
			var run := site.direction_to(previous)
			var panel := Transform3D(Basis(run,U,run.cross(U).normalized()),(previous+site)*.5)
			var w := previous.distance_to(site)-.366
			part(panel,Vector3(0,-.217,0),w+.017,.374,.266,limestone,"brickw")
			# Narrow lattice below the claret steel panels.
			for j in 17:
				var p := panel*Vector3(w*((j+.5)/17.-.5),.227,.0)
				var d := panel.basis.x*(.47*w/17.)
				rod(p-d-U*.089,p+d+U*.097,.009,IRON,"enamel",4)
				rod(p+d-U*.089,p-d+U*.097,.009,IRON,"enamel",4)
			part(panel,Vector3(0,.331,0),w,1.013,.071,GARNET,"steel_wall")
			for h: float in [.301,1.343]:
				part(panel,Vector3(0,h,0),w,.052,.095,RED_CAP,"enamel")
		previous=site
