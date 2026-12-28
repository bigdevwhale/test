extends "res://game/detail.gd"
## Stair return, corrugated roof and wall fittings facing the playground on Osipenko.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const Z:=Vector3.BACK
const ZINC:=Color("969692")
const TRIM:=Color("d2cdbd")
const STEEL:=Color("515356")
const DARK:=Color("212226")
const GRANITE:=Color("afa596")
const BLUE:=Color("1c477c")
const PAPER:=Color("d4d0c3")
const WIRE:=Color("363337")

func part(f:Transform3D,p:Vector3,w:float,h:float,d:float,c:Color,mat:="paint")->void:
	t.box(mat,f.translated_local(p),Vector3(w,h,d),c,true)

func caption(s:String,f:Transform3D,w:float,h:float,c:Color)->void:
	preload("res://game/gorky.gd").new(t).letters(s,f,Vector2(w,h),t.plain(c,""),.0016)

func panel(f:Transform3D,number:int)->void:
	# The only address panel seen at number 5 from this side is very small.
	# Give the number precedence over the street on all five compact plates.
	var light:=number==5
	var ink:=BLUE if light else TRIM
	var col:=PAPER if light else BLUE
	var w:=.235 if light else .631
	var h:=.269 if light else .322
	part(f,-U*(h*.5+.011),w+.021,h+.021,.017,ZINC,"enamel")
	part(f,Vector3(0,-h*.5,.014),w,h,.015,col,"enamel")
	if light:
		caption("ОСИПЕНКО",f.translated_local(Vector3(0,.086,.024)),.196,.028,ink)
		caption("5",f.translated_local(Vector3(0,-.013,.024)),.086,.118,ink)
		for y in [-.099,.054]:part(f,Vector3(.0,y,.024),.204,.006,.003,ink)
	else:
		caption("ОСИПЕНКО",f.translated_local(Vector3(0,.092,.024)),.507,.064,ink)
		caption(str(number),f.translated_local(Vector3(0,-.049,.024)),.103,.158,ink)
	for s in [-1,1]:
		for side in [-1,1]:
			var p:=f*Vector3((w*.5-.011)*s,(h*.5-.012)*side,.021)
			rod(p,p+f.basis.z*.004,.0046,STEEL,"steel",6)

func note(f:Transform3D,w:float,h:float,ty:int)->void:
	# Offset sheets pasted on the side wall, some partly torn away.
	var col:Color=[Color("d7d2c7"),Color("c0bec0"),Color("a7a597"),Color("e1dac6")][ty%4]
	var text:=Color("767471") if ty%2==0 else Color("4a565d")
	part(f,-U*h*.5,w,h,.0017,col)
	var y:=h*.356
	part(f,Vector3(.0,y,.0016),w*.62,h*.061,.0014,text)
	for j in 6:
		var ratio:float=.515+.358*absf(sin(float(ty*7+j)*31.4+.314*j))
		part(f,Vector3(w*(-.417+ratio*.5),y-(j+2)*h*.089,.0016),w*ratio,.003,.0013,text)
	if ty==1:
		for i in 8:
			if i in [3,5]:continue
			var tab:=f.translated_local(Vector3((i-3.5)*w/8.,-h*.492,.001)).rotated_local(R,-.04*i)
			part(tab,-U*.038,w*.108,.039,.0017,col)
			part(tab,Vector3(.0,-.029,.001),.003,.022,.001,text)
	elif ty==2:
		var loose:=f.translated_local(Vector3(-.004,-h*.493,.0)).rotated_local(R,-.49)
		part(loose,-U*.036,w*.904,.037,.0017,col)

func hood(f:Transform3D,number:int)->void:
	var c:=Color("148563") if number==5 else Color("28684f") if number==1 else Color("2e6085")
	var fade:=c.lerp(Color("b8baa3"),.17)
	# Ribbed galvanized roofing folds around the two brick piers. The soffit
	# has a continuous fascia with a narrow drip on the outer edge.
	var pivot:=f.translated_local(Vector3(0,2.833,.321)).rotated_local(R,.255)
	part(pivot,Vector3(0,-.061,.942),2.668,.055,1.904,TRIM,"enamel")
	for j in 32:
		var x:float=(float(j)-15.5)*.084
		var stripe:=fade if j%11==3 else c
		var rib:=pivot.translated_local(Vector3(x,0,1.0))
		part(rib,Vector3(0,-.011,0),.084,.013,1.973,stripe,"enamel")
		part(rib,Vector3(0,.014,0),.037,.007,1.976,stripe,"enamel")
		for s in [-1,1]:
			var edge:=rib.translated_local(Vector3(s*.024,.004,.0)).rotated_local(Z,s*.544)
			part(edge,Vector3(0,-.017,0),.006,.032,1.973,stripe,"enamel")
		if j%4==2:
			for z in [.019,.839]:
				var p:=rib*Vector3(0,.021,z)
				rod(p,p+rib.basis.y*.006,.011,ZINC,"steel",6)
	for side in [-1,1]:
		var sill:=f.translated_local(Vector3(side*1.204,2.35,1.143))
		part(sill,Vector3(0,-.055,0),.197,.132,2.024,TRIM,"enamel")
		var beam:=sill.translated_local(Z*.296)
		part(beam,Vector3(.0,.051,.157),.194,.058,.176,STEEL,"steel")
		rod(f*Vector3(1.213*side,2.311,1.296),f*Vector3(1.213*side,2.514,1.296),.015,ZINC,"steel")
	part(f,Vector3(0,2.265,2.126),2.596,.102,.107,TRIM,"enamel")
	part(f,Vector3(0,2.256,2.178),2.628,.019,.027,ZINC,"steel")
	for s in [-1,1]:
		part(f,Vector3(1.233*s,2.241,1.155),.098,.124,2.025,TRIM,"enamel")
		part(f,Vector3(1.237*s,2.226,1.191),.112,.022,2.011,STEEL,"steel")
		var slot:=f.translated_local(Vector3(1.287*s,2.279,2.171))
		part(slot,Vector3(0,-.043,.0),.051,.095,.028,Color("94704d"),"steel")
		for y in [-.021,.021]:
			var p:=slot*Vector3(.0,y,.01)
			rod(p,p+slot.basis.z*.009,.008,STEEL,"steel",6)
	part(f,Vector3(0,2.312,.465),.414,.086,.134,STEEL,"enamel")
	part(f,Vector3(0,2.267,.478),.354,.048,.118,TRIM,"enamel")
	t.lamp_pos.append(f*Vector3(0,2.211,.785))

func satellite(f:Transform3D,red:bool)->void:
	var size:=.335 if red else .284
	var shade:=Color("c6212c") if red else Color("d9d4c7")
	var yaw:=.962 if red else .158
	var hub:=f.translated_local(Vector3(-.119 if red else -.219,.237,.439 if red else .498))
	var dish:=hub.rotated_local(U,yaw).rotated_local(R,-.145)
	var axis:=dish.basis.z
	# U-shaped wall bracket with a swivel, feed arm and short return lead.
	part(f,Vector3(0,-.116,0),.108,.228,.037,STEEL,"steel")
	for y in [-.092,.092]:
		var anchor:=f*Vector3(0,y,.014)
		rod(anchor,anchor+f.basis.z*.029,.013,ZINC,"steel",6)
	var root:=hub.origin-axis*.123
	pipe([f.origin,f*Vector3(0,.0,.19),root-U*.221,root-U*.119,root+U*.037],.019,STEEL,"steel",8)
	rod(root-axis*.011,hub.origin,.047,ZINC,"steel",8)
	rod(root+axis*.066,hub.origin,.105,STEEL,"steel",10,.065)
	rod(root-U*.211,hub.origin-U*.012,.016,STEEL,"steel",7)
	var shell:=Transform3D(frame(axis),hub.origin)
	var profile:=PackedVector2Array([Vector2(.001,-.012),Vector2(.111,-.002),Vector2(.21,.02),Vector2(size-.004,.071),Vector2(size,.086)])
	for j in 9:
		var ratio:float=1.-float(j)/8.
		profile.append(Vector2(maxf(.001,(size-.006)*ratio),.083*ratio*ratio))
	lathe(shell,profile,shade,"enamel",36)
	ring(hub.origin+axis*.081,axis,size-.002,.005,shade,"enamel",36,5)
	var eye:=dish*Vector3(0,-size*.59,.307)
	pipe([root-U*.126,dish*Vector3(0,-size-.066,-.018),dish*Vector3(0,-size-.053,.187),eye],.009,STEEL,"enamel",6)
	rod(eye-axis*.047,eye+axis*.024,.026,TRIM,"enamel",10,.021)
	rod(eye-axis*.051,eye-axis*.044,.03,shade,"enamel",12)
	if red:
		# The red circle at the entrance is a receiving dish.
		caption("МТС",dish.translated_local(Vector3(.024,.043,.028)),.218,.069,Color("f4ede7"))
		ball(dish*Vector3(-.119,.043,.021),Vector3(.022,.038,.006),TRIM,"paint",12,dish.basis)
	else:
		ring(dish*Vector3(0,0,.002),axis,.079,.006,Color("586c85"),"paint",26,5)
		part(dish,Vector3(.042,-.021,.009),.126,.028,.008,Color("ab5e51"))
		for j in 9:
			var pivot:=dish.rotated_local(Z,(j-4)*.231)
			part(pivot,Vector3(0,.162,.042),.021,.046,.006,Color("794945"))

func aerials(front:Transform3D)->void:
	satellite(front.translated_local(Vector3(-1.182,3.994,1.128)),true)
	satellite(front.translated_local(Vector3(1.727,4.946,.027)),false)
	# A dark coax loop follows the wall. It never spans the yard.
	pipe([front*Vector3(1.72,4.957,.056),front*Vector3(1.558,4.87,.082),
		front*Vector3(1.531,4.488,.096),front*Vector3(1.621,4.027,.096),
		front*Vector3(1.745,3.892,.105),front*Vector3(2.059,3.858,.11),
		front*Vector3(5.434,3.902,.074),front*Vector3(6.991,3.893,.062),
		front*Vector3(7.048,3.841,.057),front*Vector3(7.043,.896,.056),
		front*Vector3(7.067,.742,.025),front*Vector3(7.075,.612,-.03)],.012,WIRE,"enamel",6)
	for y in [1.357,2.444,3.709]:
		part(front,Vector3(7.044,y,.051),.042,.016,.061,ZINC)
	# Flush green cable cover below the small sign at the outside corner.
	part(front,Vector3(7.292,1.467,.037),.128,.261,.067,Color("30945b"),"enamel")
	part(front,Vector3(7.299,1.563,.072),.115,.027,.017,STEEL)

func recess(front:Transform3D,at_step:float,number:int,brick:Color)->void:
	var foot:=Color("b76551") if number==1 else Color("cdaaa4")
	# The two projecting masonry piers have continuous side faces below the
	# awning. Keeping the core above door height creates an actual recess.
	var base:=front.translated_local(U*at_step)
	for s in [-1,1]:
		var p:=front.translated_local(Vector3(1.08*s,0,.542))
		part(p,Vector3(.0,-1.47,.0),.484,2.56,1.169,foot,"footing")
		part(p,Vector3(.0,1.088,.0),.472,15.402,1.146,brick,"brickw")
		part(p,Vector3(.0,16.47,.0),.568,.083,1.211,ZINC,"steel")
		rect(p,.464,1.135)
	part(base,Vector3(0,2.283,.365),1.713,16.394-at_step-2.283,.804,brick,"brickw")
	var apron:=base.translated_local(Z*.913)
	part(apron,Vector3(0,-.682,0),1.824,.649,1.887,GRANITE,"stone")
	part(apron,Vector3(0,-.053,0),1.863,.053,1.928,Color("bbad96"),"stone")
	t.add_deck(apron,1.863,1.928,base.origin.y)
	hood(base,number)
	var left:=base.translated_local(Vector3(-.84,1.35,.664)).rotated_local(U,PI*.5)
	for a in [[.084,.014,.206,.268,-.067],[-.186,.099,.192,.204,.014],[.267,.128,.116,.148,.053],
			[.284,-.036,.117,.094,-.067],[-.187,-.075,.149,.112,-.083]]:
		var page:=left.translated_local(Vector3(a[0],a[1],.008)).rotated_local(Z,a[4])
		note(page,a[2],a[3],int(a[0]*12+4))
	if number==5:
		aerials(front)
		cycle(front)
		panel(front.translated_local(Vector3(7.28,2.765,.023)),number)
	else:
		panel(front.translated_local(Vector3(-6.923,2.564,.024)),number)

func cycle(front:Transform3D)->void:
	var wheel:=Color("2d2a27")
	var colour:=Color("d6b438")
	var p:=front*Vector3(-5.586,.0,.455)
	var f:=Transform3D(front.basis,t.gy(p.x,p.z)).rotated_local(R,-.132)
	f.origin+=U*.014
	var back:=f*Vector3(.507,.336,.0)
	var fork:=f*Vector3(-.571,.336,.0)
	var seat:=f*Vector3(.174,.742,.0)
	var crank:=f*Vector3(.082,.295,.0)
	var bar:=f*Vector3(-.389,.761,.0)
	var crown:=f*Vector3(-.428,.646,.0)
	var axis:=f.basis.z
	for center:Vector3 in [back,fork]:
		ring(center,axis,.311,.028,wheel,"paint",30,6)
		ring(center,axis,.285,.011,ZINC,"steel",28,5)
		rod(center-axis*.082,center+axis*.082,.026,STEEL,"steel",8)
		for j in 18:
			var a:=j*TAU/18.
			var tip:=center+f.basis*Vector3(cos(a),sin(a),.0)*.285
			rod(center+axis*(.058 if j%2 else -.058),tip,.0017,ZINC,"steel",4,-1,false)
	rod(seat,bar,.0195,colour)
	rod(crank,crown,.025,colour)
	rod(bar,crown,.025,colour)
	rod(crank,seat,.019,colour)
	for s in [-1,1]:
		var a:Vector3=axis*s
		rod(back+a*.066,crank+a*.026,.013,colour)
		rod(back+a*.066,seat+a*.011,.012,colour)
		rod(fork+a*.066,crown+a*.023,.017,TRIM)
		rod(crown+a*.023,fork.lerp(crown,.691)+a*.035,.021,STEEL,"steel")
		var pedal:Vector3=crank+a*.098+f.basis*Vector3(-.128,-.101,0)*s
		rod(crank+a*.098,pedal,.014,DARK)
		rod(pedal,pedal+a*.119,.009,ZINC,"steel",6)
		part(Transform3D(f.basis,pedal+a*.059),-U*.014,.101,.027,.099,wheel)
	rod(crank-axis*.11,crank+axis*.11,.028,DARK)
	ring(crank+axis*.076,axis,.087,.009,STEEL,"steel",20,5)
	ring(back+axis*.079,axis,.042,.006,STEEL,"steel",16,5)
	for h in [-1.,1.]:
		rod(crank+axis*.076+U*.088*h,back+axis*.079+U*.042*h,.004,DARK,"steel",5)
	rod(seat,f*Vector3(.209,.867,0),.014,ZINC,"steel")
	ball(f*Vector3(.17,.871,0),Vector3(.134,.031,.072),DARK,"paint",8,f.basis)
	var stem:=f*Vector3(-.474,.921,0)
	pipe([bar,bar+U*.118,stem],.015,STEEL)
	rod(stem-axis*.314,stem+axis*.314,.013,STEEL,"steel",8)
	for s in [-1.,1.]:
		rod(stem+axis*.19*s,stem+axis*.315*s,.021,DARK,"paint",8)
		pipe([stem+axis*.175*s,stem+axis*.13*s-f.basis.x*.071,bar-f.basis.x*.107+axis*.048*s,crown],.003,DARK,"enamel",5)
	for a:Vector3 in [back,fork]:
		var pt:=t.gy(a.x,a.z)
		var dy:=pt.y-a.y+.336
		# The two tyres meet the same strip of asphalt.
		if absf(dy)>.10:push_warning("Bicycle contact at %s is off by %.2f m"%[a,dy])
	rect(f,1.743,.448)
