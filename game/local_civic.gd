extends "res://game/commercial.gd"
## Landmarks at the western end of Prospekt Lenina. The axes of the two
## forecourts turn through 135 degrees at the end of Kutuzova.
const GYM:=28994772
const ADMIN:=89137694
const SCHOOL:=Color("e5bd96")
const SAND:=Color("dec6a7")
const FOREST:=Color("3a7160")
const ROSE:=Color("a5473d")
const WHITE:=Color("f8f4eb")
const CORNICE:=Color("dcd3bd")
const IRON:=Color("42484b")
var shrubs:=[]

func build(b:Dictionary) -> void:
	materials(int(b.id))
	var outline:=PackedVector2Array()
	for q in b.poly: outline.append(Vector2(q[0],q[1]))
	t.block(outline)
	var f:=Transform3D(Basis(U,-b.rect[4]),Vector3(b.rect[0],b.y,b.rect[1]))
	if b.id==GYM:school(f)
	else:hall(f)
	t.many(t.hedge,shrubs,[],212.)

func block_body(f:Transform3D,w:float,d:float,h:float,wall:Color,roof:Color) -> void:
	part(f,-U*3.13,w+.156,3.669,d+.158,Color("58443d"),"stone")
	part(f,U*.513,w,h-.514,d,wall,"plaster")
	part(f,U*.529,w+.201,.105,d+.21,CORNICE)
	part(f,U*(h-.425),w+.273,.124,d+.272,CORNICE)
	part(f,U*(h-.319),w+.413,.164,d+.411,WHITE)
	part(f,U*(h-.172),w+.794,.178,d+.794,CORNICE)
	t.hip([f.origin.x,f.origin.z,w,d,-atan2(f.basis.z.x,f.basis.z.z)],f.origin.y+h,roof)

func point_trim(f:Transform3D,x:float,h:float,w:float,base:float) -> void:
	var p:=pos(f,x,base,.084)
	part(p,Vector3.ZERO,w,h-base,.246,CORNICE)
	part(p,U*.18,w-.11,h-base-.574,.304,WHITE)
	part(p,-U*.06,w+.137,.349,.415,WHITE)
	part(p,U*(h-base-.337),w+.147,.182,.394,WHITE)
	part(p,U*(h-base-.155),w+.282,.137,.496,CORNICE)

func classroom(f:Transform3D,w:float,n:int,front:=false)->void:
	var pitch:float=w/n
	for j in n:
		var x:float=(j+.5-n*.5)*pitch
		for i in 3:
			if front and i==0 and absf(x)<7.09:continue
			var m:=pos(f,x,.994+i*3.791,.019)
			window(m,minf(pitch*.684,2.52),2.185,3,1.687,WHITE)
		if j%2==0:
			point_trim(f,x-pitch*.5+.2,11.779,.486,.575)
	part(f,Vector3(0,11.712,.082),w+.029,.144,.247,WHITE)
	for side in [-1,1]:
		var a:=f*Vector3((w*.5-.34)*side,.212,.32)
		var b:=a+U*11.957
		pipe([a+f.basis.z*.213,a+U*.196,b,b+U*.261+f.basis.z*.207],.079,ALU,"enamel")
		for i in 4:
			rod(a+U*(i*2.7+.431),a+U*(i*2.7+.489),.098,WHITE)
	if n%2==0:point_trim(f,w*.5-.21,11.779,.486,.575)

func school(f:Transform3D)->void:
	# Two long outer bars, the cross-piece and the short gym wing follow
	# all recesses of the H-shaped footprint, including the rear courts.
	for side in [-1,1]:
		var q:=pos(f,side*39.896,0,0,PI*.5)
		block_body(q,77.154,12.493,12.401,SCHOOL,FOREST)
		classroom(pos(q,0,0,6.247*side,0. if side==1 else PI),77.15,20)
		classroom(pos(q,-20.47,0,-6.249*side,PI if side==1 else .0),36.07,9)
		classroom(pos(q,24.614,0,-6.249*side,PI if side==1 else .0),27.86,7)
		classroom(pos(q,-38.582,0,0,-PI*.5),12.49,3)
		classroom(pos(q,38.582,0,0,PI*.5),12.49,3)
		classroom(pos(f,side*20.287,0,-10.709,PI),26.686,7)
	var g:=pos(f,1.,0,-24.331,PI*.5)
	block_body(g,27.526,12.514,12.268,SCHOOL,FOREST)
	for s in [-1,1]:classroom(pos(g,0,0,6.264*s,PI if s==-1 else 0.),27.316,7)
	classroom(pos(g,13.775,0,0,PI*.5),12.441,3)
	block_body(pos(f,0,0,-4.145),67.417,13.02,12.413,SCHOOL,FOREST)
	var entry:=pos(f,0,0,2.373)
	classroom(entry,67.18,18,true)
	part(entry,Vector3(0,-.331,1.188),14.765,.957,2.419,COCOA,"stone")
	part(entry,Vector3(0,3.527,1.181),14.883,1.254,2.547,WHITE)
	var lobby:=pos(entry,0,.624,2.389)
	for s in [-1,1]:
		window(pos(lobby,4.027*s,.167,.0),6.215,2.449,5,.0,WHITE)
		window(pos(lobby,7.263*s,.166,-1.167,s*PI*.5),2.11,2.438,2)
		part(entry,Vector3(s*7.263,.536,2.356),.288,3.043,.288,WHITE)
	doors(lobby,1.874,2.786,2,WHITE,.29,2.255)
	rect(pos(entry,0,0,1.273),14.71,2.374)
	flight(pos(lobby,0,-.621,.102),14.554,.524,4,.157,Color("a06054"),false)
	var sign_:=pos(lobby,0,3.135,.121)
	for i in 2:
		var q:=pos(sign_,(i-.5)*3.11,0,0)
		part(q,Vector3.ZERO,3.112,.629,.053,Color("377449") if i==0 else Color("ad3b38"),"enamel")
		letters("11 НЧЕ ГИМНАЗИЯ" if i==0 else "ГИМНАЗИЯ № 11",pos(q,0,.323,.037),2.814,.198,WHITE,.008)
	for x in [-5.,0.,5.]:entry_light(entry,x,3.524,2.265)
	# Gabled finial and white dentils on the central bay.
	for s in [-1,1]:
		var r:=pos(entry,1.671*s,13.136,.089).rotated_local(B,-s*.468)
		part(r,Vector3.ZERO,3.812,.142,.641,WHITE)
		part(r,U*.145,3.894,.081,.651,FOREST,"metal")
	var a:=entry*Vector3(-3.42,12.24,.201)
	var b:=entry*Vector3(3.42,12.24,.201)
	var peak:=entry*Vector3(0,13.965,.201)
	t.quad("plaster",a,b,peak,peak,SCHOOL,Rect2(0,0,6.84,1.725))
	for j in 59:
		part(entry,Vector3((j-29)*1.111,11.944,.233),.253,.269,.229,WHITE)
	# Clipped edges of the two beds and the diagonal rows inside, from above.
	for line:Array in [[[-361.5,745.],[-359.6,771.]],[[-359.,743.],[-345.8,766.]],[[-358.,774.],[-346.,773.2]],
			[[-311.9,744.],[-312.2,769.]],[[-314.6,742.6],[-324.,758.]],[[-315.,772.8],[-327.,773.8]]]:
		var from:=Vector2(line[0][0],line[0][1])
		var to:=Vector2(line[1][0],line[1][1])
		var count:=roundi(from.distance_to(to)/.96)
		for j in count:
			var spot:=from.lerp(to,(j+.5)/count)
			shrubs.append(Transform3D(Basis(U,j*1.013),t.gy(spot.x,spot.y)).scaled_local(Vector3(1.62,.852,1.5)))
	for q:Vector2 in [Vector2(-356.5,762.),Vector2(-317.,761.5)]:
		shrubs.append(Transform3D(Basis(U,1.),t.gy(q.x,q.y)).scaled_local(Vector3(3.2,1.1,3.2)))
	for s in [-1,1]:
		for j in 2:
			var v:=pos(f,8.94*s,0,14.18+j*10.47)
			pedestal(v,1.057,1.072,.128,2,.095,PALE_STONE)
			part(v,U*.245,.698,.661,.694,WHITE,"stone")
			part(v,U*.899,.796,.092,.807,PALE_STONE,"stone")
			lathe(v.translated_local(U*.977),[Vector2(.205,0),Vector2(.182,.142),Vector2(.279,.214),
				Vector2(.282,.366),Vector2(.158,.518),Vector2(.139,.866),Vector2(.177,1.155),
				Vector2(.057,1.224)],WHITE,"plaster",12)
			ball(v*Vector3(0,2.323,.023),Vector3(.158,.194,.164),WHITE,"plaster",11)
			rect(v,.757,.759)
	railings(f,65.175,44.1,4.041)
	railings(f,59.6,44.1,4.3)
	for s in [-1,1]:portal(f,s*2.35,56.2)

const PALE_STONE:=Color("c3b4a1")
func railings(f:Transform3D,z:float,width:float,gap:float)->void:
	var n:=ceili((width-gap)/2.341)
	var fence:=t.shape(func()->void:
		var g:=Transform3D.IDENTITY
		var d:float=(width-gap)/n
		part(g,-U*.333,.092,1.432,.087,IRON,"enamel")
		for y in [.146,.831]:
			part(g,Vector3(d*.5,y,0),d,.044,.036,IRON,"enamel")
		for i in range(1,14):
			part(g,Vector3(d*i/14.,.16,0),.018,.68,.018,IRON,"enamel"))
	var panels:=[]
	for s in [-1,1]:
		for i in n:
			var x:float=(gap+(width-gap)*(float(i)/n))*s
			var q:=pos(f,x,0,z,PI if s<0 else .0)
			q.origin=t.gy(q.origin.x,q.origin.z)
			panels.append(q)
		t.rail(Town.v2(f*Vector3(s*gap,0,z)),Town.v2(f*Vector3(s*width,0,z)))
	t.many(fence,panels,[],189.)

# White gate arch with a pointed top, seen behind the trees on av_kt2.
func portal(f:Transform3D,x:float,z:float)->void:
	var g:=pos(f,x,0,z)
	g.origin=t.gy(g.origin.x,g.origin.z)
	for d in [-.55,.55]:
		var tip:=g*Vector3(0,2.72,d)
		for s in [-1,1]:
			var a:=g*Vector3(s*.8,2.02,d)
			part(g,Vector3(s*.8,-.25,d),.15,2.29,.15,WHITE,"enamel")
			rod(a,tip,.075,WHITE,"enamel",6)
			t.rail(Town.v2(g*Vector3(s*.8,0,-.55)),Town.v2(g*Vector3(s*.8,0,.55)))
	for s in [-1,1]:
		for y in [.5,1.25,2.]:rod(g*Vector3(s*.8,y,-.55),g*Vector3(s*.8,y,.55),.03,WHITE,"enamel",5)
	rod(g*Vector3(0,2.72,-.55),g*Vector3(0,2.72,.55),.05,WHITE,"enamel",6)

func hall(f:Transform3D)->void:
	var main:=pos(f,9.43,0,.0,PI*.5)
	var side:=pos(f,-9.202,0,-12.24)
	var roof:=Color("ad3731")
	block_body(main,32.37,16.267,13.722,SAND,roof)
	block_body(side,21.214,8.209,13.596,SAND,roof)
	var front:=pos(main,0,0,8.14)
	# Eleven bays on the front and a shallow projecting central portico.
	var center:=pos(front,0,0,2.184)
	part(center,Vector3(0,-2.889,-1.207),14.478,3.737,2.474,COCOA,"stone")
	part(center,Vector3(0,.841,-1.211),14.411,13.273,2.488,SAND,"plaster")
	var rows:=[.0,4.611,8.477]
	for j:int in [-5,-4,-3,-2,-1,0,1,2,3,4,5]:
		var inner:=absi(j)<3
		var m:=center if inner else front
		var x:float=j*2.881
		for i in 3:
			if j==0 and i==0:continue
			var sill:=1.68 if i==0 else float(rows[i])+.794
			var q:=pos(m,x,sill,.082)
			window(q,1.336,2.315 if i==0 else 2.606,2,1.744 if i==0 else 1.821,WHITE)
			if i==1:
				part(q,Vector3(0,2.725,.038),1.726,.152,.252,WHITE)
				part(q,Vector3(0,2.887,.019),1.444,.089,.147,CORNICE)
		if inner:
			point_trim(m,x-1.433,12.41,.917,4.816)
		elif j!=5:
			point_trim(m,x+1.348 if j>0 else x-1.348,11.971,.593,4.746)
	point_trim(center,7.049,12.41,.917,4.816)
	for m in [center,front]:
		var w:=14.711 if m==center else 32.701
		part(m,Vector3(0,4.447,.101),w,.259,.412,WHITE)
		part(m,Vector3(0,4.688,.163),w+.121,.081,.594,CORNICE)
		part(m,Vector3(0,12.342 if m==center else 11.924,.118),w,.232,.486,WHITE)
		var y:=14.088 if m==center else 13.328
		var n:=ceili(w/.751)
		for j in n:
			part(m,Vector3(((j+.5)/n-.5)*w,y-.33,.191),.287,.218,.314,CORNICE)
	# Split cornice, gable and dentils above the entrance.
	var a:=center*Vector3(-7.627,13.941,.235)
	var b:=center*Vector3(7.627,13.941,.235)
	var peak:=center*Vector3(0,16.571,.235)
	t.quad("plaster",a,b,peak,peak,SAND,Rect2(0,0,15.254,2.631))
	for s:int in [-1,1]:
		var ridge:=pos(center,s*3.794,15.177,-1.92).rotated_local(B,-s*.329)
		part(ridge,Vector3.ZERO,8.341,.251,5.041,WHITE)
		part(ridge,U*.254,8.456,.121,5.119,roof,"metal")
		for j in 10:part(ridge,Vector3((j-4.5)*.795,-.208,2.164),.237,.209,.469,CORNICE)
		part(center,Vector3(s*5.167,13.887,.251),4.936,.326,.537,WHITE)
		var p := center*Vector3(s*.211,4.281,.274)
		var top := p+center.basis*Vector3(s*.615,1.486,.711)
		rod(p,top,.024,BRASS,"steel")
		flag(top,center.basis,s>0,.81,.466)
		var sign_:=pos(center,s*1.647,2.283,.137)
		for i in 2:
			part(sign_,U*(i*.811),.668,.742,.094,Color("824635") if i==0 else PINE,"enamel")
			for k in 6:
				part(sign_,Vector3(.0,i*.811+.132+k*.077,.051),.472 if k>0 else .307,.015,.013,GOLD)
		entry_light(center,s*2.906,4.35,.315)
		var m:=pos(center,2.821*s,0,3.552)
		lathe(m,[Vector2(.283,0),Vector2(.249,.62),Vector2(.315,.667),Vector2(.316,.733)],IRON,"enamel",10)
		obstacle(m.origin,.296)
		var end:=pos(main,s*16.204,0,0,PI*.5*s)
		for j in 5:
			for i in 3:
				window(pos(end,(j-2)*3.156,1.457+i*3.916,.008),1.423,2.301,2,1.826,WHITE)
	for i in 3:
		for j in 6:
			var x:float=(j-2.5)*3.52
			window(pos(side,x,1.527+i*3.874,-4.119,PI),1.459,2.338,2,1.639,WHITE)
			window(pos(side,x,1.527+i*3.874,4.119),1.459,2.338,2,1.639,WHITE)
		for j in 8:
			window(pos(main,-13.213+j*3.337,1.413+i*3.974,-8.156,PI),1.464,2.345,2,1.724,WHITE)
		for j in 2:
			window(pos(side,-10.638,1.491+i*3.858,(j-.5)*3.345,-PI*.5),1.544,2.298,2,1.671,WHITE)
	flight(center,7.717,1.299,6,.152,Color("807373"),false)
	doors(pos(center,0,.909,.087),1.63,3.048,2,COCOA,.88,2.442)
	for s:int in [-1,1]:
		part(center,Vector3(.949*s,.916,.087),.236,3.204,.362,WHITE)
		part(center,Vector3(.963*s,3.973,.145),.367,.182,.394,WHITE)
	part(center,Vector3(0,4.139,.123),2.394,.182,.483,WHITE)
	entry_light(center,0,4.35,.34)
	for j:int in [-5,-4,-3,-2,-1,0,1,2,3,4,5]:
		var m:=center if abs(j)<3 else front
		var x:float=j*2.842
		var loc:=m*Vector3(x,4.831,1.087)
		var beam:=SpotLight3D.new()
		beam.light_color=Color("6288da")
		beam.spot_angle=39.21
		beam.spot_range=12.59
		beam.spot_attenuation=.471
		beam.spot_angle_attenuation=.817
		beam.light_volumetric_fog_energy=.014
		beam.visible=false
		t.add_child(beam)
		beam.look_at_from_position(loc,loc+U*7.26-m.basis.z*.98)
		t.floodlights.append(beam)
	for s in [-1,1]:
		for i in 11:
			var q:=pos(center,s*(5.68+i*1.038),0,3.085)
			q.origin=t.gy(q.origin.x,q.origin.z)
			shrubs.append(q.rotated_local(U,.719*i).scaled_local(Vector3(1.728,.589,1.612)))

func flag(top:Vector3,basis:Basis,regional:bool,w:float,h:float)->void:
	if not t.mats.has("pennant"):
		var material:=ShaderMaterial.new()
		material.shader=preload("res://game/sh/pennant.gdshader")
		t.mats.pennant=material
	var point:=func(u:float,v:float)->Vector3:
		var offset:=Vector3(-w*u*.941,-v*h-.088*u,w*(.307*u+.107*sin(u*7.6-v*.343)))
		return top+basis*offset
	for j in 18:
		var a:=float(j)/18.
		var b:=float(j+1)/18.
		var edges:=[.0,.467,.534,1.] if regional else [.0,.333,.667,1.]
		var shades:=[Color("23924a"),WHITE,Color("bc232e")] if regional else [WHITE,Color("2646a6"),Color("c81f30")]
		for i in 3:
			t.quad("pennant",point.call(a,edges[i+1]),point.call(b,edges[i+1]),point.call(b,edges[i]),
					point.call(a,edges[i]),shades[i],Rect2(a,edges[i],b-a,edges[i+1]-edges[i]))
