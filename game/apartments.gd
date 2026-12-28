extends "res://game/detail.gd"
## Closer views of the five single-entrance blocks on Osipenko.
const U := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
const PLASTIC := Color("dddcd4")
const ALU := Color("adb1b0")
const ZINC := Color("858e92")
const IRON := Color("39454a")
const BLACK := Color("242c30")
const GREY := Color("7d7a72")
const WOOD := Color("977153")
const GAS := Color("cda64a")
const STONE := Color("aaa597")
const GREEN := Color("426956")
const Artwork = preload("res://game/endwall.gd")
const Signs = preload("res://game/streets.gd")
var rnd := RandomNumberGenerator.new()
const W:=14.95
const D:=14.83
const EDGE:=16.31
const STOREY:=2.908
const BOTTOM:=1.107
const RUST:=Color("994632")
const CHALK:=Color("c5bcae")
const BRASS:=Color("c0a466")
var art
var address:=0
var brick:=CHALK

func start() -> void:
	rnd.seed = 1979
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/sh/rooms.gdshader")
	m.set_shader_parameter("atlas", preload("res://tex/rooms.png"))
	t.world.feed(m)
	t.mats.rooms = m
	art=Artwork.new(t,186)
	var render:=ShaderMaterial.new()
	render.shader=preload("res://game/sh/socle.gdshader")
	t.world.feed(render)
	render.set_shader_parameter("trowel",preload("res://tex/plaster_grey_04_d.jpg"))
	render.set_shader_parameter("normal_tex",preload("res://tex/plaster_grey_04_n.jpg"))
	t.mats.footing=render

func part(f: Transform3D, p: Vector3, w: float, h: float, d: float, c: Color, m := "paint") -> void:
	t.box(m, f.translated_local(p), Vector3(w,h,d), c, true)

func glass(f: Transform3D, width: float, h: float, style: int) -> void:
	var a := f.origin - f.basis.x * (width*.5)
	var b := a + f.basis.x * width
	t.quad("rooms", a,b,b+U*h,a+U*h, Color((style+.5)/9.0, rnd.randf(), rnd.randf()), Rect2(0,0,1,1))

func window(f: Transform3D, floor_no: int, width:=1.42, height:=1.46, pvc:=true) -> void:
	var w := width
	var wide := w>1.91
	var old := not pvc
	var col := Color("958575") if old else PLASTIC
	var h := height
	var id := rnd.randi_range(0,8)
	# Dark bevel, sill, rectangular frame and the operable sash.
	part(f, Vector3(0,-.048,-.034), w+.193,h+.11,.059, GREY, "stone")
	glass(f,w,h,id)
	for s in [-1,1]:
		part(f, Vector3(s*(w-.065)/2,0,.026),.078,h,.094,col)
	for y in [0,h-.071]: part(f,Vector3(0,y,.024), w,.074,.09,col)
	if wide:
		for s in [-1,1]: part(f,Vector3(s*w/6,.066,.037),.089,h-.112,.097,col)
	else:
		var x := -.131 if id%2 else .119
		part(f,Vector3(x,.064,.036),.084,h-.109,.097,col)
	if old: part(f,Vector3(0,1.128,.032),w-.145,.064,.089,col)
	part(f,Vector3(0,-.065,.077),w+.21,.059,.269,ZINC,"enamel")
	if floor_no == 0 and ((address==1 and not wide) or rnd.randf()<.082):
		for i in 12:
			var p := f * Vector3((i-5.5)*w/12.0,0,.18)
			rod(p,p+U*1.52,.009,IRON,"enamel",6)
		for y in [.18,1.25]: part(f,Vector3(0,y,.169),w,.025,.02,IRON)

func cooler(f: Transform3D) -> void:
	part(f,Vector3(0,0,.206),.791,.486,.338,PLASTIC)
	for x in [-.291,.291]:
		part(f,Vector3(x,-.06,.21),.05,.057,.43,ZINC)
		part(f,Vector3(x,-.14,.02),.05,.392,.062,ZINC)
	var c := f * Vector3(-.103,.245,.384)
	rod(c,c+f.basis.z*.009,.197,IRON,"paint",18)
	for i in 5: ring(c+f.basis.z*.014, f.basis.z,.042+i*.038,.006,ALU,"enamel",20,5)
	for j in 3:
		var span := f.basis.x.rotated(f.basis.z,j*PI/3)*.199
		rod(c-span,c+span,.006,PLASTIC,"paint",5)
	part(f,Vector3(.269,.338,.381),.128,.043,.018,Color("487096"))
	pipe([f*Vector3(.34,.14,.08),f*Vector3(.61,.14,.08),f*Vector3(.75,.27,.08),f*Vector3(.75,.63,.08)],.02,PLASTIC)

func entry(front:Transform3D,at_step:float) -> void:
	var paint:=Color("655449") if address in [3,5] else Color("50595b")
	var base:=front.translated_local(U*at_step)
	preload("res://game/porch.gd").new(t,116).recess(front,at_step,address,brick)
	part(base,Vector3(0,-.07,.036),1.63,2.368,.235,Color("696b69"),"stone")
	part(base,Vector3(0,0,.172),1.411,2.217,.074,BLACK)
	for j in 2:
		var x := -.187 if j==0 else .498
		var d := .955 if j==0 else .366
		part(base,Vector3(x,.025,.201),d,2.144,.063,paint,"enamel")
		part(base,Vector3(x,.104,.242),d-.049,.241,.011,ZINC,"steel")
		if not j:
			part(base,Vector3(x,1.55,.243),.569,.405,.019,BLACK)
			glass(base.translated_local(Vector3(x,1.576,.254)),.519,.346,6)
	pipe([base*Vector3(.151,.831,.23),base*Vector3(.151,.865,.314),base*Vector3(.151,1.262,.314),base*Vector3(.151,1.292,.23)],.017,ALU,"steel")
	part(base,Vector3(.57,1.121,.265),.166,.315,.041,BLACK)
	for i in 4:
		for j in 3:
			part(base,Vector3(.53+j*.042,1.166+i*.045,.293),.026,.018,.01,ALU)
	part(base,Vector3(.57,1.363,.294),.108,.039,.009,GREEN)
	for y in [.194,1.052,1.896]:
		var pin:=base*Vector3(-.669,y,.241)
		rod(pin,pin+U*.149,.019,IRON,"steel",7)
		rod(pin+U*.122,pin+U*.141,.022,ALU,"steel",7)
	part(base,Vector3(0,.009,.258),1.417,.014,.134,ZINC,"steel")
	for i in 4:
		part(base,Vector3(0,.024,.234+i*.025),1.389,.003,.008,IRON,"steel")

# A stacked run of individually enclosed projecting balconies faces the court.
# The deep, paired loggias on the other side are integrated into the masonry.
func screens(f:Transform3D, w:float, h:float, style:int, panes:int) -> void:
	var trim:Color=[PLASTIC,Color("827364"),ALU,PLASTIC,Color("c4c6c3"),Color("737574")][style]
	var fw:=.073 if style!=2 else .049
	glass(f,w,h,rnd.randi_range(0,8))
	for k in panes+1:
		var x:float=(float(k)/panes-.5)*(w-fw)
		part(f,Vector3(x,0,.033),fw,h,.072,trim)
		if k>0 and k<panes and (style==0 or style==3):
			part(f,Vector3(x+.047,.037,.039),.021,h-.077,.077,ZINC)
	for y in [0.,h-.074]:
		part(f,Vector3(0,y,.031),w,.074,.083,trim)
	if style in [1,5]:part(f,Vector3(0,h-.352,.047),w,.049,.043,trim)
	if style==3:
		var side:=f.translated_local(Vector3(-w*.5,.014,.006)).rotated_local(U,-.177)
		part(side,Vector3(.32,h-.135,.022),.613,.031,.053,trim)
		part(side,Vector3(.594,.014,.016),.036,h-.141,.047,trim)

func bay(f:Transform3D, floor_no:int, s:int, recessed:bool) -> void:
	var w:=5.193 if recessed else 3.582
	var d:=1.561 if recessed else 1.195
	var style:=rnd.randi_range(0,5)
	var panel:Color=[PLASTIC,Color("9d8e76"),Color("858b87"),Color("d4d7d0"),Color("b8b8b2"),Color("808988")][style]
	if address==5 and not recessed:
		style=[1,1,1,0,2][floor_no] if s<0 else [0,0,2,0,0][floor_no]
		panel=Color("97312b") if s>0 and floor_no==2 else Color("cacbc7") if floor_no!=2 else Color("776e64")
	if address==5 and recessed:
		panel=Color("7d8482") if floor_no in [0,2] else Color("dadbd3")
		style=2 if floor_no in [0,2] else 0
	var h:=STOREY-.131
	part(f,Vector3(0,-.121,d*.5),w+.082,.139,d+.067,STONE,"stone")
	var exposed:=not recessed or floor_no in [0,1,2]
	var skin:="slate" if exposed else "brickw"
	if exposed:
		part(f,Vector3(0,.01,d-.023),w,1.05,.081,panel,skin)
		if (floor_no+address+s)%2==1 and panel.r>.6:
			for i in 7:part(f,Vector3(0,.055+i*.139,d+.022),w,.014,.014,panel.darkened(.171))
		else:
			for i in 9:part(f,Vector3((i-4)*w*.112,.063,d+.021),.024,.93,.018,panel.lightened(.071))
		if recessed and style==2:
			for j in 6:
				var p:Vector3=f*Vector3((j-2.5)*.844,.506,d+.05)
				var path:=PackedVector3Array()
				for k in 5:path.append(p+f.basis.x*(.281*cos(k*PI*.5))+U*(.327*sin(k*PI*.5)))
				pipe(path,.029,IRON,"enamel",5)
	else:part(f,Vector3(0,.01,d-.065),w,1.049,.135,brick,skin)
	part(f,Vector3(0,1.021,d+.014),w+.02,.076,.187,ZINC,"enamel")
	var height:=h-1.071
	var face:=f.translated_local(Vector3(0,1.083,d+.034))
	var panes:=7 if recessed else 5
	screens(face,w,height,style,panes)
	for sign_ in [-1,1]:
		if not recessed:
			var side:=f.translated_local(Vector3(w*.5*sign_,.0,d*.5)).rotated_local(U,sign_*PI*.5)
			part(side,Vector3(0,.011,0.),d,1.049,.047,panel,"slate")
			screens(side.translated_local(U*1.082),d,height,style,2)
			part(side,Vector3(0,1.04,.021),d,.058,.094,ZINC)
		part(f,Vector3(sign_*(w*.5-.014),-.015,d+.052),.061,h+.057,.082,ZINC)
	if floor_no==4 or not recessed:
		part(f,Vector3(0,h-.039,d*.5),w+.13,.088,d+.216,ALU,"enamel")
		part(f,Vector3(0,h-.076,d+.095),w+.13,.136,.049,ZINC)
		if floor_no==4 and not recessed:
			part(f,Vector3(0,h+.05,d*.494),w+.08,.5,d,Color("d7d7cd"),"plaster")

func wall(f:Transform3D,w:float) -> void:
	var a:=f.origin-f.basis.x*w*.5
	var b:=a+f.basis.x*w
	var foot:=Color("ab5b4b") if address==1 else Color("d0aba2") if address!=7 else Color("bf9787")
	t.quad("footing",a-U*2.35,b-U*2.35,b+U*BOTTOM,a+U*BOTTOM,foot,Rect2(0,0,w,BOTTOM+2.35))
	t.quad("brickw",a+U*BOTTOM,b+U*BOTTOM,b+U*EDGE,a+U*EDGE,brick,Rect2(0,0,w,EDGE-BOTTOM))
	part(f,Vector3(0,BOTTOM-.055,.035),w+.042,.084,.085,Color("8b817a"),"stone")
	if address==1:
		part(f,Vector3(0,12.928,.014),w,EDGE-12.928,.036,Color("ddd3bf"),"plaster")
	for i in [-1,0,1]:
		var x:float=w*(.402*i-.086 if i==0 else .402*i)
		if f.basis.z.z>.42 and f.basis.z.x<0 and i==0:continue
		part(f,Vector3(x,.159,.024),.745,.458,.066,Color("675954"),"stone")
		part(f,Vector3(x,.174,.059),.688,.41,.018,Color("241d1c"))
		for k in 9:part(f,Vector3(x+(k-4)*.078,.174,.068),.012,.413,.023,IRON)
		part(f,Vector3(x,.592,.091),.804,.035,.157,ZINC,"enamel")

func end_wall(f:Transform3D,right_side:bool) -> void:
	wall(f,D)
	var xs:=[-4.47,1.164] if right_side else [-2.732,2.781]
	var span:=[1.298,2.024] if right_side else [2.023,1.31]
	for i in 2:
		var x:float=xs[i]
		var w:float=span[i]
		# The red fill stops at lintel and sill. A few rows on No 1 were rendered over.
		for floor_no in 5:
			var y:=BOTTOM+floor_no*STOREY
			var repainted:=address==1 and floor_no>=3
			var mat:="plaster" if repainted else "brickw"
			var c:=Color("d7d0c0") if repainted else RUST.lerp(Color("bd6037"),rnd.randf()*.617)
			var bottom:=y-.043 if floor_no==0 else y-.646
			part(f,Vector3(x,bottom,.019),w+.063,y+.855-bottom,.081,c,mat)
			window(f.translated_local(Vector3(x,y+.849,.072)),floor_no,w,1.438,not (address==1 and floor_no==2 and i==1))
			if floor_no==4:
				part(f,Vector3(x,y+2.293,.021),w+.063,EDGE-y-2.293,.071,c,mat)
		if address==3 and not right_side and not i:
			for level in [2,3,4]:cooler(f.translated_local(Vector3(x-1.504,level*STOREY+2.593,0)))
		if address==7 and not right_side and i:cooler(f.translated_local(Vector3(x+.336,13.43,.132)))
	if (address==5 and right_side) or (not right_side and address in [1,3,7]):
		art.decorate(f,address)
	var gas:=Color("bd953b") if address==1 else Color("635447")
	var y:=3.811
	rod(f*Vector3(-D*.5,y,.123),f*Vector3(D*.5,y,.123),.038,gas)
	for i in 6:
		part(f,Vector3(-6.37+i*2.57,y-.047,.097),.051,.105,.189,IRON)
	if not right_side and address in [1,3,7]:
		var shed:=f.translated_local(Vector3(4.127,0,1.296))
		var tall:=address==7
		var h:=2.46 if tall else 1.10
		var roof:=Color("2d5a92") if address==1 else Color("777b81")
		part(shed,Vector3(0,-.781,0),5.87,h+.634,2.69,Color("ceaaa3"),"footing")
		if tall:
			part(shed,Vector3(0,1.098,.013),5.63,1.208,2.73,Color("764f41"),"brick")
			screens(shed.translated_local(Vector3(.23,1.231,1.406)),3.94,1.08,1,3)
		var cover:=shed.translated_local(U*(h-.012)).rotated_local(F,.147)
		part(cover,Vector3(0,.0,0),6.08,.098,2.88,roof,"metal")
		part(cover,Vector3(0,-.132,1.411),6.08,.156,.051,ALU)
		rect(shed,5.86,2.68)

func tower(b:Dictionary) -> void:
	address=int(b.osip)
	rnd.seed=1979+address
	# Grey-beige silicate brick with a pink cast. Both R/G and R/B were
	# measured on the lit gable and in shade in the photos of May 2026.
	brick=Color("beafa0") if address in [3,5] else Color("c1b3a5") if address==1 else Color("bfb0a3")
	var r:Array=b.rect
	var core:=Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	rect(core,W,r[3])
	var main:=core.translated_local(F*.781)
	var front:=main.translated_local(F*(D*.5))
	var rear:=main.translated_local(-F*D*.5).rotated_local(U,PI)
	wall(front,W)
	wall(rear,W)
	for s in [-1,1]:
		var side:=main.translated_local(R*s*W*.5).rotated_local(U,s*PI*.5)
		end_wall(side,s>0)
		# Broad piers frame the asymmetric window stacks on the rear.
		part(rear,Vector3(s*6.796,-1.3,.715),1.354,16.98,1.688,brick,"brickw")
		part(rear,Vector3(s*6.796,-1.7,.738),1.382,BOTTOM+1.67,1.757,Color("cdaba4"),"footing")
		part(rear,Vector3(s*6.796,15.65,.705),1.50,.112,1.889,ALU,"enamel")
		var plumb:=rear.translated_local(Vector3(s*6.427,0,1.747))
		var shoe:=t.world.ground(plumb.origin.x,plumb.origin.z)-plumb.origin.y+.254
		pipe([plumb*Vector3(0,15.69,.097),plumb*Vector3(0,15.47,0),plumb*Vector3(0,shoe+.08,0),plumb*Vector3(0,shoe,.237)],.073,ALU,"steel",11)
		for j in 6:
			var p:=plumb*Vector3(0,1.31+2.617*j,.0)
			rod(p,p+U*.049,.084,IRON,"enamel",9)
		for floor_no in 5:
			var start:=BOTTOM+floor_no*STOREY
			var modern:=rnd.randf()>.143 or (address==5 and not floor_no)
			window(front.translated_local(Vector3(s*2.479,start+.849,.043)),floor_no,1.298,1.438,modern)
			if not floor_no:
				window(front.translated_local(Vector3(s*5.36,start+.849,.048)),floor_no,2.025,1.438)
			else:
				bay(front.translated_local(Vector3(s*5.267,start,.018)),floor_no,s,false)
			bay(rear.translated_local(Vector3(s*3.501,start,0)),floor_no,s,true)
		var upper:=front.translated_local(Vector3(s*4.429,16.407,.617))
		part(upper,Vector3(0,-.076,0),5.528,.116,1.586,Color("c8c8bc"),"enamel")
		# Sleeve each end in the return wall. The stairwell glass stays clear.
		pipe([front*Vector3(W*.5*s,3.811,.118),front*Vector3(1.584*s,3.811,.118),
			front*Vector3(1.406*s,3.852,.124),front*Vector3(1.284*s,3.852,.173)],.026,IRON)
		rod(front*Vector3(1.376*s,3.852,.144),front*Vector3(1.291*s,3.852,.169),.046,ZINC,"steel",8)
		for a in [1.617,3.924,6.852]:
			var p:=front*Vector3(a*s,3.811,.119)
			rod(p-front.basis.z*.142,p,.021,IRON,"steel",6)
			ring(p,front.basis.x,.031,.009,ZINC,"steel",8,5)
	part(rear,Vector3(0,-1.26,.709),1.94,17.90,1.873,brick,"brickw")
	part(rear,Vector3(0,-1.77,.732),1.97,BOTTOM+1.77,1.888,Color("ceada4"),"footing")
	var level:=front*Vector3(0,0,1.887)
	var landing:=maxf(.08,t.world.ground(level.x,level.z)-front.origin.y+.118)
	entry(front,landing)
	for j in 5:
		var step_y:=maxf(2.884,landing+2.867)+(minf(STOREY,(14.864-maxf(2.884,landing+2.867))*.25))*j
		window(front.translated_local(Vector3(0,step_y,.801)),j+1,.818,1.178,address==5)
	Signs.plate(t,rear.translated_local(Vector3(6.78,3.267,1.613)),str(address),.438,.519)
	if address in [1,7]:dish(front.translated_local(Vector3(1.77,4.52,.053)))
	roof(main,b.roof)

func dish(f:Transform3D) -> void:
	var p:=f*Vector3(0,0,.31)
	rod(f.origin,p,.021,ALU)
	var pole:=f.basis.z.rotated(f.basis.x,-.336).rotated(U,-.497)
	var bowl:=Transform3D(frame(pole),p)
	lathe(bowl,[Vector2(.031,0),Vector2(.158,.033),Vector2(.292,.108),Vector2(.299,.13),Vector2(.177,.059),Vector2(.027,.019)],PLASTIC,"enamel",18)
	rod(p,bowl*Vector3(.028,.41,0),.014,IRON)
	ball(bowl*Vector3(.028,.41,0),Vector3.ONE*.045,ZINC)
	pipe([p,f*Vector3(0,0,.121),f*Vector3(-.321,-.735,.127),f*Vector3(-1.001,-.764,.122)],.011,IRON)

func roof(f:Transform3D,sheet:String) -> void:
	var span:=W*.5+.43
	var ridge:=EDGE+1.922
	var depth:=D+2.39
	var tilt:=atan2(1.923,span)
	var colour:=Color(sheet)
	for s in [-1,1]:
		var gable:=f.translated_local(F*s*D*.501).rotated_local(U,0. if s==1 else PI)
		var top:=gable*Vector3(0,ridge,.016)
		t.quad("plaster",gable*Vector3(-span,EDGE-.026,0),gable*Vector3(span,EDGE-.026,0),top,top,PLASTIC,Rect2(0,0,W,1.94))
		var slope:=f.translated_local(Vector3(s*span*.5,EDGE+.946,-.745)).rotated_local(F,-s*tilt)
		part(slope,Vector3(0,-.144,0),span/cos(tilt),.169,depth,PLASTIC)
		part(slope,Vector3(0,.026,0),span/cos(tilt)+.102,.069,depth+.099,colour,"metal")
		var edge:=f.translated_local(Vector3(s*(span-.472),EDGE+.092,-.741))
		for y in [.334,.613]:
			rod(edge*Vector3(0,y,-7.42),edge*Vector3(0,y,7.42),.023,ZINC,"steel")
		for i in 9:
			var anchor:=edge*Vector3(0,0,1.85*(i-4))
			rod(anchor,anchor+.641*U,.021,IRON)
		part(f,Vector3(s*1.68,ridge-.49,-.329),.677,.965,2.15,brick,"brickw")
		part(f,Vector3(s*1.68,ridge+.435,-.329),.896,.128,2.37,colour,"metal")
	part(f,Vector3(0,ridge+.033,-.745),.282,.117,depth+.2,colour,"metal")
	rod(f*Vector3(.71,ridge-.26,-2.62),f*Vector3(.71,ridge+2.13,-2.62),.041,ZINC,"steel")
