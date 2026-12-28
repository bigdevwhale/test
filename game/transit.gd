extends "res://game/civic.gd"
## Street furniture follows the approach heading. Transit pavilions share
## components, but rest on the individual slope at each mapped location.
const BLUE := Color("255188")
const BEAM := Color("32404a")
const PALE := Color("b8c2c3")
const SOOT := Color("14181a")
const GLASS := Color("6491a3")
var glass: StandardMaterial3D
var lights := ShaderMaterial.new()

func build(network: Dictionary) -> ShaderMaterial:
	glass=StandardMaterial3D.new()
	glass.albedo_color=Color(.19,.317,.377,.408)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness=.183
	glass.metallic=.311
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.vertex_color_use_as_albedo=false
	t.mats.platform_window=glass
	lights.shader=preload("res://game/sh/traffic.gdshader")
	t.mats.cross_light=lights
	for row in network.lights:traffic(row)
	var awnings := []
	var signs := []
	for row in network.stops:
		var front:=Vector3(row[3],0,-row[2])
		var pos:=t.gy(row[0],row[1])
		var f:=Transform3D(Basis(U.cross(front),U,front),pos)
		var post:=f.translated_local(Vector3(3.13,0,2.944))
		post.origin.y=t.world.ground(post.origin.x,post.origin.z)
		post.basis=post.basis.rotated(U,PI*.5)
		signs.append(post)
		obstacle(post.origin,.067,6)
		if not row[5]:continue
		# On the west side of Shashina the shop at 26A supplies the canopy and bench.
		if row[4]=="Военкомат" and row[0]<-460.:continue
		f.origin.y+=.087
		awnings.append(f)
		t.add_deck(f,5.94,2.971,f.origin.y)
		for s:int in [-1,1]:
			var q:=f.translated_local(Vector3(2.596*s,0,-.165))
			rect(q,.081,1.623)
		rect(f.translated_local(Vector3(0,0,-.97)),5.21,.087)
		var seat:=f*Vector3(-.25,0,-.424)
		t.d.benches.append({"name":"","x":seat.x,"z":seat.z,"dx":front.x,"dz":front.z,"view":0,"custom":true})
		rect(f.translated_local(Vector3(-.25,0,-.494)),2.921,.386)
		var title:String=row[4]
		if not title.is_empty():
			var word:=title.to_upper()
			var tr:=f.translated_local(Vector3(.0,2.539,1.338))
			letters(word,tr,clampf(word.length()*.189,.66,3.8),.187,CHALK,.009)
		t.small_lamp(f*Vector3(.0,2.2,-.103),.257)
	t.many(t.shape(shelter),awnings,[],219.)
	t.many(t.shape(bus_sign),signs,[],248.)
	return lights

func bus_sign() -> void:
	var f:=Transform3D.IDENTITY
	rod(U*(-.284),U*2.569,.044,ZINC,"enamel",10)
	part(f,Vector3(0,2.234,0),.619,.88,.066,PALE)
	for i in 2:
		var g:=f*t.at_(0,2.25,0,Vector3(0,i*PI,0))
		part(g,Vector3(0,0,.03),.592,.842,.018,BLUE)
		part(g,Vector3(0,.201,.047),.456,.534,.012,CHALK)
		part(g,Vector3(0,.375,.057),.375,.171,.011,SOOT)
		part(g,Vector3(0,.452,.065),.331,.068,.011,CHALK)
		for j in 4:part(g,Vector3(-.089+j*.073,.441,.067),.019,.087,.011,SOOT)
		for s:int in [-1,1]:
			var center:=g*Vector3(.121*s,.365,.061)
			rod(center,center+g.basis.z*.017,.038,SOOT,"enamel",12)

func shelter() -> void:
	var f:=Transform3D.IDENTITY
	part(f,Vector3(0,-.385,0),5.947,.386,2.97,Color("a7a397"),"stone")
	for x in [-2.594,-1.301,0.,1.301,2.594]:
		part(f,Vector3(x,0,-.975),.095,2.52,.092,BEAM,"enamel")
	for y in [.114,.831,2.287]:
		part(f,Vector3(0,y,-.974),5.231,.075,.078,BEAM,"enamel")
	for j in 4:
		part(f,Vector3(1.298*(j-1.5),.207,-.974),1.229,2.107,.018,GLASS,"platform_window")
		for r in 2:
			part(f,Vector3(1.298*(j-1.5),1.23+r*.076,-.93),1.20,.034,.007,PALE)
	for s:int in [-1,1]:
		var x:=s*2.594
		part(f,Vector3(x,0,.652),.096,2.46,.092,BEAM,"enamel")
		part(f,Vector3(x,.185,-.144),.018,2.139,1.498,GLASS,"platform_window")
		for y in [.114,.831,2.287]:part(f,Vector3(x,y,-.166),.082,.071,1.614,BEAM,"enamel")
		for k in 2:part(f,Vector3(x,1.23+k*.076,-.132),.026,.041,1.467,PALE)
	# Ribbed translucent barrel roof, eaves and front name panel.
	for j in 8:
		var a:=Vector3(0,2.371+.294*sin(j*PI/8.),-1.24+j*.317)
		var b:=Vector3(0,2.371+.294*sin((j+1)*PI/8.),-1.24+(j+1)*.317)
		var m:=t.at_(0,(a.y+b.y)*.5,(a.z+b.z)*.5,Vector3(-atan2(b.y-a.y,b.z-a.z),0,0))
		part(m,Vector3.ZERO,5.655,.025,a.distance_to(b)+.01,GLASS,"enamel")
		for x in [-2.609,-1.31,0.,1.31,2.609]:
			rod(a+R*x,b+R*x,.038,BEAM,"steel",7)
	part(f,Vector3(0,2.349,1.289),5.687,.374,.076,BLUE,"enamel")
	part(f,Vector3(0,2.328,1.286),5.689,.038,.086,PALE,"enamel")
	part(f,Vector3(0,2.368,-1.191),5.663,.131,.127,BEAM,"steel")
	part(f,Vector3(0,2.41,.349),3.12,.059,.145,CHALK,"lamp")
	for x in [-1.56,-.25,1.06]:
		part(f,Vector3(x,0,-.643),.072,.853,.069,BEAM,"enamel")
		part(f,Vector3(x,0,-.26),.072,.39,.069,BEAM,"enamel")
		part(f,Vector3(x,.371,-.444),.067,.049,.52,BEAM,"enamel")
	for j in 4:
		part(f,Vector3(-.25,.42,-.588+j*.113),3.01,.04,.1,HONEY,"wood")
	for j in 3:part(f,Vector3(-.25,.555+j*.123,-.581),3.01,.102,.049,WOOD,"wood")
	part(f,Vector3(2.01,.801,-.871),.751,1.19,.084,BLUE,"enamel")
	part(f,Vector3(2.01,.848,-.823),.684,1.068,.022,CHALK)
	for i in 10:
		part(f,Vector3(2.01,.946+i*.086,-.809),.573,.011,.008,BEAM if i<9 else BLUE)

func roadside(row: Array) -> void:
	# Plain grey post measured in a panorama: one head for each direction of
	# the street, priority sign on top and a separate stop-line plate.
	var front:=Vector3(row[2],0,row[3])
	var base:=Vector3(row[6],0,row[7])
	base.y=t.world.ground(base.x,base.z)
	var f:=Transform3D(Basis(U.cross(front),U,front),base)
	rod(base-U*.38,base+U*4.1,.057,ZINC,"steel",9)
	obstacle(base,.1,7)
	for turn:float in [0.,PI]:
		var m:=Transform3D(f.basis*Basis(U,turn),base+U*2.62).translated_local(Vector3(.0,0,.17))
		part(m,Vector3(.0,-.5,0),.34,1.,.2,SOOT,"enamel")
		for j in 3:
			part(m,Vector3(0,.42-j*.32,.15),.31,.026,.22,Color("171a1c"))
		t.quad("cross_light",m*Vector3(-.155,-.47,.104),m*Vector3(.155,-.47,.104),
			m*Vector3(.155,.47,.104),m*Vector3(-.155,.47,.104),Color(float(row[5]),.6,.6),
			Rect2(0,0,1,1))
	var s:=f.translated_local(Vector3(0,3.72,.07))
	if row[8]:
		for ring_:Array in [[1.,0.,Color("bb3d32")],[.7,.012,CHALK]]:
			var k:float=ring_[0]
			var z:float=ring_[1]
			t.quad("paint",s*Vector3(0,-.4*k,z),s*Vector3(.4*k,.28*k,z),s*Vector3(-.4*k,.28*k,z),s*Vector3(-.4*k,.28*k,z),ring_[2],Rect2(0,0,1,1))
	else:
		for ring_:Array in [[1.,0.,CHALK],[.7,.012,Color("d9a21f")]]:
			var k:float=ring_[0]*.42
			var z:float=ring_[1]
			t.quad("paint",s*Vector3(0,-k,z),s*Vector3(k,0,z),s*Vector3(0,k,z),s*Vector3(-k,0,z),ring_[2],Rect2(0,0,1,1))
	var q:=f*Vector3(.25,0,2.5)
	q.y=t.world.ground(q.x,q.z)
	var plate:=Transform3D(f.basis,q)
	rod(q-U*.3,q+U*2.45,.03,ZINC,"steel",7)
	obstacle(q,.06,6)
	part(plate,Vector3(0,2.02,.035),.84,.36,.02,CHALK,"paint")
	letters("СТОП",plate.translated_local(Vector3(0,2.2,.05)),.64,.2,Color("17191c"),.008)

func traffic(row: Array) -> void:
	if row.size()>6:
		roadside(row)
		return
	# Two signals, one mounted over the right-hand lane and one at eye level.
	var front:=Vector3(row[2],0,row[3])
	var half_width:=float(row[4])*.5
	var base:=Vector3(row[0],0,row[1])+front*8.46+U.cross(front)*(half_width+.973)
	base.y=t.world.ground(base.x,base.z)
	var f:=Transform3D(Basis(U.cross(front),U,front),base)
	var span:=half_width+.972
	rod(base-U*.38,base+U*6.28,.093,ZINC,"steel",9,.068)
	rod(base,base+U*.42,.142,BEAM,"enamel",10)
	obstacle(base,.123,7)
	rod(base+U*6.138,f*Vector3(-span,6.138,0),.065,PALE,"steel",9)
	rod(base+U*5.58,f*Vector3(-1.138,6.138,0),.037,ZINC,"steel",7)
	for point in [Vector3(0,2.682,.183),Vector3(-span+.336,5.637,.178)]:
		var m:=f.translated_local(point)
		part(m,Vector3(.0,-.568,0),.402,1.134,.236,SOOT,"enamel")
		for j in 3:
			part(m,Vector3(0,.468-j*.352,.176),.359,.029,.264,Color("171a1c"))
		t.quad("cross_light",m*Vector3(-.18,-.529,.122),m*Vector3(.18,-.529,.122),
			m*Vector3(.18,.529,.122),m*Vector3(-.18,.529,.122),Color(float(row[5]),.6,.6),
			Rect2(0,0,1,1))
	# Yield triangle with a narrow white outer bead.
	var a:=f*Vector3(-.374,4.152,.127)
	var b:=f*Vector3(0,3.516,.127)
	var c:=f*Vector3(.374,4.152,.127)
	var mid:=(a+b+c)/3.+front*.013
	t.quad("enamel",a,b,c,c,Color("bb3d32"),Rect2(0,0,1,1))
	t.quad("paint",a.lerp(mid,.22),b.lerp(mid,.22),c.lerp(mid,.22),c.lerp(mid,.22),CHALK,Rect2(0,0,1,1))
