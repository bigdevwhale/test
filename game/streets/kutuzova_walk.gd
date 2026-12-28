extends "res://game/streets/avenues_base.gd"
## Pavement furniture recorded with the corresponding street elevations.
## Railings stop short of the pedestrian entrances, garage lanes and ramps.

const Streets = preload("res://game/streets.gd")
const LIGHT_STEEL := Color("b6bab4")
const OXIDE := Color("9b5142")
const COBALT := Color("2c587f")
const FRONT := {
	"K5a":3,"D1":1,"D5":1,"M23":1,"M29":3,"M31":1,"M33":7,"K26":3,
	"T3":3,"T5":1,"T7":1,"T13":3,"T15":1,"P16":3,"P18":3,
	"K3":3,"K3a":0,"K5":2,"K6":1,"K7":2,"K12":7,"K13":3,"K14":0,"K15":7,
	"K16":7,"K17":3,"K18":1,"K19":1,"K20":5,"K21":7,"K21a":1,"K21b":3,
	"K22a":5,"K23a":1,"K23d":3,"K24":1,"K25":1,
	"Z1a":1,"Z2":1,"Z2a":1,"Z3":5,"Z4":3,"Z4a":2,"Z5":1,"Z7":0,"Z13":1,"Z13a":1,
}


func outside(b: Dictionary) -> void:
	var tag: String=b.avenue.tag
	if not FRONT.has(tag):return
	var walls: Array=b.avenue.walls
	var j := int(FRONT[tag])
	var a := Vector3(walls[j][0],b.y,walls[j][1])
	var v: Array=walls[(j+1)%walls.size()]
	var c := Vector3(v[0],b.y,v[1])
	var right := a.direction_to(c)
	var f := Transform3D(Basis(right,U,right.cross(U)),a.lerp(c,.5))
	var extent := a.distance_to(c)*.5
	if tag not in ["K14w","Z5","K13","K21","K3a"]:
		var x := extent-1.024
		# The blue plate at no. 13 is below the sill at the edge
		# of the footway. The X-ray room's plate is on its left.
		if tag=="D5":x=-extent+.774
		if tag in ["T13","T15"]:x=.32
		var y := 1.03 if tag in ["T13","T15"] else 3.126
		for dx in [-.276,.276]:
			part(f,Vector3(x+dx,y+.177,.098),.046,.048,.207,IRON,"metal")
		address(pos(f,x,y,.21),tag)
	match tag:
		"T3":
			rail_line(f,-25.97,-4.4,.92,3)
			rail_line(f,-2.62,25.89,.92,3)
		"T7":
			rail_line(f,-25.92,-7.75,1.05,3)
			rail_line(f,-5.62,26.38,1.05,3)
		"T13":
			rail_line(f,-26.57,26.17,1.52,4)
		"T15":
			rail_line(f,-26.7,26.7,1.62,4)
		"M33":
			priority(grounded(f,24.32,4.23))
		"K3":
			rail_line(f,-30.73,-14.514,13.473,0)
			rail_line(f,-3.49,4.234,13.473,0)
			rail_line(f,8.441,29.724,13.473,0)
			# Narrow apron between the two side doors.
			bed(grounded(f,8.611,5.13),9.346,1.617)
			crossing(-344.3,814.97,.999,-.04,8.5,true)
		"K5","K7":
			rail_line(f,-5.77,5.679,7.157,0)
		"K6":
			kerb(f,-17.29,-12.306,4.59)
			kerb(f,-7.984,12.9,4.59)
			juniper_row(f)
		"K14":
			for s: float in [-1.,1.]:
				var plinth_ := grounded(f,14.427*s,6.42)
				part(plinth_,Vector3(.0,-.624,.0),4.821,1.627,.539,Color("d9d4c8"),"stone")
				part(plinth_,Vector3(.0,1.026,.0),4.958,.104,.673,Color("e2dacf"),"stone")
				t.rail(Town.v2(plinth_*Vector3(-2.409,.0,.0)),Town.v2(plinth_*Vector3(2.409,.0,.0)))
				lantern(grounded(f,3.552*s,4.377))
				rail_line(f,-1.2+12.9*s,-1.2+21.7*s,13.75,1)
			warning(grounded(f,-18.477,23.613))
		"K17":
			crossing(-661.14,820.998,.999,-.017,8.5,false)
		"K20":
			stop(grounded(f,28.267,13.617))
		"K21":
			crossing(-733.2,810.301,.714,.701,8.5,false)
			kerb(f,-18.466,-5.341,9.103)
			kerb(f,-.047,12.611,9.103)
			# The low steel edge links the ramp to the east parking bay.
			rail_line(f,1.261,9.941,5.343,1)
		"K24":
			crossing(-823.91,721.22,.714,.701,8.5,false)
		"Z3":
			rail_line(f,-17.46,-5.59,7.24,2)
			rail_line(f,-1.47,12.87,7.24,2)
		"Z4a":
			gas_crossing(f)
			if not t.yards.has(str(int(b.id))):slide(grounded(f,-13.21,6.094))
		"Z7":
			rail_line(f,-15.08,11.027,7.727,2)
		"Z13a":
			for edge in [[-27.46,-13.93],[-9.77,10.36],[14.72,28.62]]:
				rail_line(f,edge[0],edge[1],8.37,1)
			for x_ in [-13.93,-9.77,10.36,14.72]:
				var pin := grounded(f,x_,8.37)
				part(pin,Vector3(.0,-.268,.0),.262,1.721,.264,Color("c5ab81"),"brickw")
				part(pin,Vector3(.0,1.416,.0),.303,.086,.319,Color("4d6c7d"),"metal")
			for centre in [-17.331,.0,18.729]:
				bed(grounded(f,centre,3.892),4.601,1.379)


func address(f: Transform3D,tag: String) -> void:
	var street := "КУТУЗОВА"
	match tag.left(1):
		"Z":street="ЗАВАРЫКИНА"
		"D":street="САДРИЕВА"
		"M":street="МЕНДЕЛЕЕВА"
		"T":street="МОРЯКОВА"
		"P":street="КРУПСКОЙ"
	var n := tag.substr(1).replace("a","А").replace("b","Б").replace("d","Д")
	var plate := Color("2c5077")
	part(f,Vector3.ZERO,.738,.422,.044,WHITE,"enamel")
	part(f,Vector3(0.,.019,.027),.709,.389,.022,plate,"enamel")
	letters(street,pos(f,0.,.324,.05),.599,.084,WHITE,.009)
	letters(n,pos(f,0.,.155,.051),.138*n.length(),.169,WHITE,.011)


func grounded(f: Transform3D,x: float,z: float) -> Transform3D:
	var q := pos(f,x,.0,z)
	q.origin=t.gy(q.origin.x,q.origin.z)
	return q


func kerb(f: Transform3D,start: float,end: float,z: float) -> void:
	var n := maxi(1,roundi(absf(end-start)/1.11))
	var step := (end-start)/n
	for i in n:
		var q := grounded(f,start+step*(i+.5),z)
		part(q,Vector3(.0,-.213,.0),absf(step)-.014,.325,.174,Color("aaa89d"),"stone")


func rail_line(f: Transform3D,start: float,end: float,z: float,style: int) -> void:
	var n := maxi(1,roundi(absf(end-start)/2.39))
	var step := (end-start)/n
	var color := IRON if style in [1,3,4] else LIGHT_STEEL
	var h := .957 if style==1 else .798
	var prev := Vector3.ZERO
	for i in n+1:
		var p := grounded(f,start+step*i,z)
		part(p,Vector3(.0,-.184,.0),.059,h+.268,.059,color,"enamel")
		if i>0:
			var a := prev
			var b := p.origin
			t.rail(Town.v2(a),Town.v2(b))
			for y in [.151,h]:
				rod(a+U*y,b+U*y,.026,color,"steel",6)
			if style==4:
				rod(a+U*.493,b+U*.493,.018,color,"steel",5)
				for k in range(1,4):
					var mid := a.lerp(b,k*.25)
					rod(mid+U*.135,mid+U*.489,.017,color,"steel",5)
			elif style in [2,3]:
				rod(a+U*.169,b+U*(h-.026),.019,color,"steel",5)
				rod(a+U*(h-.026),b+U*.169,.019,color,"steel",5)
			else:
				var count := 14 if style==1 else 9
				for j in range(1,count):
					var post := Transform3D(f.basis,a.lerp(b,float(j)/count))
					part(post,Vector3(.0,.149,.0),.026,h-.137,.027,color,"metal")
		prev=p.origin


func bed(f: Transform3D,w: float,depth: float) -> void:
	var c := Color("827d6a")
	part(f,Vector3(.0,-.366,.0),w,.481,depth,Color("635141"),"stone")
	for s: float in [-1.,1.]:
		part(f,Vector3(.0,-.124,s*.5*depth),w+.094,.293,.128,c,"stone")
		part(f,Vector3(s*.5*w,-.124,.0),.148,.291,depth,c,"stone")
	for i in roundi(w/.469):
		var x := -.5*w+.249+.469*i
		var p := f*Vector3(x,.119,.243*sin(i*2.114))
		var tip := p+U*(.286+.077*sin(1.37*i))
		rod(p,tip,.037,Color("687744"),"paint",5,.013)
		for j in 3:
			var end := tip+f.basis.x*(.089*cos(j*2.094))+f.basis.z*(.09*sin(j*2.094))+U*.151
			rod(tip,end,.026,Color("7e864a"),"paint",5,.072)


# Rounded junipers before the shopping gallery, wider than tall ones at the
# clinic of Shashina 54. Evergreen in winter.
func juniper_row(f: Transform3D) -> void:
	var mesh := ArrayMesh.new()
	var b := Flora.Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed=244427748
	for i in 420:
		var j := (i+.5)/420.
		var a := TAU*2.381966*i
		var out := Vector3(cos(a),0.,sin(a))
		var y := .1+2.05*j
		var radius := .98*sqrt(maxf(.02,1.-pow(j*1.12-.24,2.)*1.29))*rng.randf_range(.62,1.06)*(1.-.45*j*j)
		var width := rng.randf_range(.42,.74)*(1.1-.3*j)
		var across := out.cross(U).rotated(U,rng.randf_range(-.7,.7))*width
		var axis := (U+out*rng.randf_range(.2,.8)).normalized()*width*1.3
		var tile := Vector2(i%2,(i/2)%2)*.5
		var first := b.v.size()
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			b.v.append(out*radius+U*y+axis*(q.y-.25)+across*(q.x-.5))
			b.u.append(tile+.5*(Vector2(q.x,1.-q.y)*.968+Vector2(.016,.016)))
			b.n.append((out+U*(.1+.6*j)).normalized())
			b.c.append(Color(.42+.5*j,rng.randf(),j*j,.12+.2*q.y))
		b.i.append_array([first,first+1,first+2,first,first+2,first+3])
	var leaf := ShaderMaterial.new()
	leaf.shader=preload("res://game/sh/leaf.gdshader")
	leaf.set_shader_parameter("tex",preload("res://tex/leaf_spruce.png"))
	leaf.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
	leaf.set_shader_parameter("tint",Color(.68,.62,.42))
	leaf.set_shader_parameter("species",2)
	leaf.set_shader_parameter("wind",.24)
	leaf.set_shader_parameter("thin",.179)
	leaf.set_shader_parameter("conifer",true)
	t.world.feed(leaf)
	b.add(mesh,leaf)
	var rows := []
	for v: Vector2 in [Vector2(-15.4,.78),Vector2(-13.2,.86),Vector2(-6.6,1.02),Vector2(-4.7,.9),
			Vector2(-1.1,1.08),Vector2(1.6,1.),Vector2(6.1,1.12),Vector2(10.4,1.3)]:
		var g := grounded(f,v.x,3.7)
		rows.append(g.rotated_local(U,v.x*2.1).scaled_local(Vector3(v.y,v.y*1.04,v.y)))
		obstacle(g.origin,.6*v.y,7)
	t.many(mesh,rows,[],140.)


func lantern(f: Transform3D) -> void:
	lathe(f,[Vector2(.186,-.197),Vector2(.186,.079),Vector2(.091,.348),
		Vector2(.079,.531),Vector2(.04,2.407)],IRON,"metal",9)
	for j in 3:
		var x := (j-1)*.434
		var y := 2.891 if j==1 else 2.409
		var lamp := pos(f,x,y,.0)
		pipe([f*Vector3(.0,1.923,.0),f*Vector3(x*.748,2.019,.0),lamp.origin],.033,IRON,"metal",7)
		lathe(lamp,[Vector2(.046,.0),Vector2(.131,.102),Vector2(.163,.438)],Color("cfccb4"),"lamp",6)
		lathe(lamp,[Vector2(.204,.425),Vector2(.206,.481),Vector2(.041,.636)],IRON,"metal",6)
		for k in 6:
			var axis := lamp.basis*Vector3(cos(k*PI/3.),.0,sin(k*PI/3.))
			var a := lamp.origin+axis*.129+U*.11
			rod(a,lamp.origin+axis*.172+U*.434,.014,IRON,"metal",5)
	t.small_lamp(f*Vector3(0.,2.574,.0),.297)



func priority(f: Transform3D) -> void:
	var p := pos(f,.0,.0,.0,.5*PI)
	rod(p.origin-U*.264,p.origin+U*2.537,.036,ZINC,"steel",7)
	var q := pos(p,.0,2.31,.062)
	q.basis=q.basis*Basis(B,.25*PI)
	part(q,Vector3(.0,-.331,.0),.662,.662,.043,ZINC,"metal")
	part(q,Vector3(.0,-.322,.024),.644,.644,.023,WHITE,"enamel")
	part(q,Vector3(.0,-.237,.042),.474,.474,.021,Color("d9b746"),"enamel")
	part(p,Vector3(.0,1.362,.045),.612,.366,.036,WHITE,"enamel")
	pipe([p*Vector3(.022,1.386,.071),p*Vector3(.022,1.556,.071),
			p*Vector3(-.052,1.601,.071),p*Vector3(-.229,1.601,.071)],.025,SLATE,"enamel",6)
	rod(p*Vector3(.022,1.546,.074),p*Vector3(.236,1.546,.074),.012,SLATE,"enamel",5)
	rod(p*Vector3(.022,1.546,.074),p*Vector3(.022,1.681,.074),.012,SLATE,"enamel",5)


func warning(f: Transform3D) -> void:
	var face := pos(f,.0,.0,.0,-.5*PI)
	rod(face.origin-U*.226,face.origin+U*2.557,.046,ZINC,"steel",7)
	for j in 2:
		var frame := pos(face,.0,2.669,.024*j)
		var d := .55-.136*j
		var a := frame*Vector3(-d,-.604*d,0.)
		var b := frame*Vector3(d,-.604*d,0.)
		var c := frame*Vector3(.0,1.083*d,0.)
		t.quad("paint",a,b,c,c,OXIDE if j==0 else WHITE,Rect2(0,0,1,1))
		t.quad("metal",b,a,c,c,ZINC,Rect2(0,0,1,1))
	for sign_ in [-1,1]:
		var head := face*Vector3(sign_*.108,2.724+.04*sign_,.037)
		rod(head,head+face.basis.z*.024,.044,IRON,"paint",7)
		var ankle := head-U*.199
		rod(head,ankle,.023,IRON,"paint",6)
		for s: float in [-1.,1.]:
			rod(ankle,ankle-U*.074+face.basis.x*(.064*s),.021,IRON,"paint",6)


func crossing(x: float,z: float,dx: float,dz: float,width: float,overhead: bool) -> void:
	var tangent := Vector3(dx,.0,dz).normalized()
	var along := tangent.cross(U)
	var centre := Vector3(x,.0,z)
	for sign_: float in [-1.,1.]:
		var q := centre+along*(width*.5+.783)*sign_-tangent*1.94*sign_
		var normal := -tangent*sign_
		var f := Transform3D(Basis(U.cross(normal),U,normal),t.gy(q.x,q.z))
		Streets.crossing(t,f)
		if overhead and sign_>0.:
			var head := f.origin+U*5.746
			var tip := head-along*4.344
			rod(f.origin-U*.23,head,.094,ZINC,"steel",9,.059)
			rod(head,tip,.059,ZINC,"steel",8)
			rod(head-U*.893,tip+along*2.328,.037,ZINC,"steel",8)
			var sign_frame := Transform3D(f.basis,tip)
			part(sign_frame,Vector3(.0,-.433,.062),.886,.866,.089,Color("c2c346"),"enamel")
			for turn in [0.,PI]:
				var card := pos(sign_frame,.0,.0,.062,turn)
				part(card,Vector3(.0,-.353,.052),.713,.706,.046,Color("244b82"),"paint")
				var peak := card*Vector3(.0,.284,.086)
				t.quad("paint",card*Vector3(-.311,-.253,.086),
					card*Vector3(.311,-.253,.086),peak,peak,CHALK,Rect2(0,0,1,1))
				var body := card*Vector3(.0,-.078,.101)
				var shoulder := card*Vector3(.018,.031,.101)
				rod(body,shoulder,.028,SLATE,"paint",6)
				rod(shoulder,shoulder+U*.053,.031,SLATE,"paint",6)
				for s: float in [-1.,1.]:
					rod(body,body+card.basis.x*(.064*s)-U*.107,.017,SLATE,"paint",6)
					rod(shoulder,body+card.basis.x*(.073*s),.015,SLATE,"paint",6)

	for i in 8:
		var shift := along*(i-3.5)*.939
		for j in 3:
			var a := centre+shift+tangent*(j-1.5)*1.111
			var b := a+tangent*1.111
			var pts := PackedVector3Array()
			for q in [a+along*.211,b+along*.211,b-along*.211,a-along*.211]:
				pts.append(t.gy(q.x,q.z)+U*.03)
			t.quad("paint",pts[0],pts[1],pts[2],pts[3],Color("c4c6c0"),Rect2(0,0,1.111,.427))


func stop(f: Transform3D) -> void:
	var blue := Color("365e96")
	part(f,Vector3(.0,-.276,.0),5.583,.357,2.167,Color("99958a"),"stone")
	t.add_deck(f,5.583,2.167,f.origin.y+.082)
	for i in 5:
		var x := (i-2)*1.24
		part(f,Vector3(x,.015,-.835),.083,2.611,.083,blue,"metal")
		if i<4:
			display_glass(pos(f,x+.62,.334,-.811),1.201,1.913,true)
			part(f,Vector3(x+.62,.102,-.83),1.231,.241,.077,blue,"av_skin")
	for y in [.361,2.197]:
		part(f,Vector3(.0,y,-.833),5.012,.067,.067,blue,"steel")
	for s: float in [-1.,1.]:
		var side := pos(f,s*2.478,.0,.0,s*.5*PI)
		for j in [-1,1]:
			part(side,Vector3(j*.846,.0,.0),.087,2.391,.087,blue,"steel")
		part(side,Vector3(.0,.0,.0),1.646,.816,.053,blue,"av_skin")
		display_glass(pos(side,.0,.822,.013),1.626,1.437,true)
		t.rail(Town.v2(f*Vector3(s*2.474,.0,-.856)),Town.v2(f*Vector3(s*2.474,.0,.874)))
	t.rail(Town.v2(f*Vector3(-2.446,.0,-.826)),Town.v2(f*Vector3(2.446,.0,-.826)))
	for j in 8:
		var a := PI/8.*j
		var b := a+PI/8.
		var p := U*(2.277+.571*sin(a))+B*(1.027*cos(a))
		var q := U*(2.277+.571*sin(b))+B*(1.027*cos(b))
		var d := R*2.619
		t.quad("metal",f*(p-d),f*(p+d),f*(q+d),f*(q-d),blue,Rect2(0,0,5.22,.366))
		t.quad("paint",f*(p+d-U*.034),f*(p-d-U*.034),f*(q-d-U*.034),f*(q+d-U*.034),Color("6785a3"),Rect2(0,0,5.22,.366))
	for i in 4:
		part(f,Vector3(0.,.481,-.573+i*.123),4.063,.078,.113,Color("806446"),"planks")
	for x in [-1.77,.0,1.77]:
		part(f,Vector3(x,.0,-.342),.118,.484,.413,blue,"metal")
	var bin := pos(f,-2.962,.0,.547)
	part(bin,Vector3(.0,.0,.0),.426,.691,.456,blue,"av_skin")
	part(bin,Vector3(.0,.692,.0),.391,.02,.422,DARK,"metal")


func gas_crossing(f: Transform3D) -> void:
	var ochre := Color("bc9552")
	var a := grounded(f,-22.63,9.742).origin
	var b := grounded(f,-9.41,9.742).origin
	var y := maxf(a.y,b.y)+4.691
	var up := Vector3(a.x,y,a.z)
	var down := Vector3(b.x,y,b.z)
	pipe([a-U*.083,up-U*.364,up.lerp(down,.021),down.lerp(up,.022),down-U*.43,b-U*.213],.087,ochre,"enamel",8)
	for v in [a,b]:
		rod(v-U*.234,v+U*1.427,.111,Color("726747"),"metal",8)
		rod(v+U*1.414,v+U*1.491,.128,ZINC,"steel",8)
	var pipe_y := maxf(3.733,b.y+3.377-f.origin.y)
	pipe([f*Vector3(-8.613,pipe_y,.341),f*Vector3(-9.337,pipe_y,.341),
			f*Vector3(-9.4,pipe_y-.233,.341),Vector3(b.x,f.origin.y+pipe_y-.233,b.z)],.069,ochre,"enamel",8)


func slide(f: Transform3D) -> void:
	var green := Color("39695e")
	for s: float in [-1.,1.]:
		for z in [-.636,.636]:
			part(f,Vector3(s*.667,-.441,z),.106,3.519,.106,green,"metal")
		part(f,Vector3(s*.658,1.317,.0),.057,.623,1.225,Color("91693e"),"wood")
	part(f,Vector3(.0,1.231,.0),1.426,.09,1.418,Color("9b7d51"),"planks")
	gable(pos(f,.0,2.722,-.872),1.961,1.872,.719,Color("ba773f"),Color("c28a4f"))
	var deck := pos(f,.0,1.304,.584)
	deck.basis=deck.basis*Basis(R,.421)
	part(deck,Vector3(.0,-.056,1.478),.854,.063,2.957,Color("aaa7a0"),"metal")
	for s: float in [-1.,1.]:
		part(deck,Vector3(s*.443,-.026,1.486),.079,.176,2.983,green,"enamel")
	var steps := pos(f,.0,1.302,-.586,PI)
	steps.basis=steps.basis*Basis(R,.692)
	for s: float in [-1.,1.]:
		part(steps,Vector3(s*.47,-.047,.983),.079,.124,1.971,green,"metal")
	for j in 6:
		var at := steps*Vector3(.0,.0,.143+j*.326)
		part(Transform3D(f.basis,at),Vector3.ZERO,.912,.056,.214,Color("976b45"),"planks")
	t.rail(Town.v2(f*Vector3(.0,.0,-1.982)),Town.v2(f*Vector3(.0,.0,3.11)))
