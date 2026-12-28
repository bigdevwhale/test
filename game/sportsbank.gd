extends "res://game/commercial.gd"
## Upper pond. The brick entrance faces diagonally across the water. Its
## chamfer also defines the bearing of the entrance steps and canopy.
const BRICK := Color("bd715b")
const TRIM := Color("994e40")
const RED := Color("952f37")
const WARM := Color("f6dea4")
const PANE := Color("6c8c96")
const POST := Color("698252")
var cage := POST
const NET := Color("43524d")
const GREEN := Color("427152")
const TURF := Color("507353")
const CLAY := Color("9b5142")
const OFF_WHITE := Color("dcdccc")

func school(h: Dictionary) -> void:
	materials(int(h.id))
	var glow := ShaderMaterial.new()
	glow.shader=Shader.new()
	glow.shader.code="shader_type spatial; global uniform float night; void fragment(){ ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2)); EMISSION=ALBEDO*night*3.47; }"
	t.mats.accent=glow
	var f := Transform3D(Basis(U,-.39),t.gy(475.4,-172.4))
	var polygon := PackedVector2Array()
	for pt in h.poly:polygon.append(Vector2(pt[0],pt[1]))
	t.block(polygon)
	# Six horizontal bays of high glazing in a long straw-coloured gym.
	var hall := f.translated_local(Vector3(-12.28,0,1.82))
	part(hall,Vector3(0,-2.62,0),36.66,10.43,18.586,WARM,"brickw")
	part(hall,Vector3(0,-2.66,0),36.77,3.051,18.736,MARBLE,"plaster")
	part(hall,Vector3(0,7.46,0),37.076,.267,18.94,ZINC,"enamel")
	for side in [-1,1]:
		var m := hall.rotated_local(U,PI if side>0 else 0)
		var tr := m.translated_local(B*9.336)
		for j in 6:
			var pane := tr.translated_local(R*((j-2.5)*5.944))
			part(pane,Vector3(0,1.79,0),4.793,3.471,.102,PANE,"steel")
			for i in 5:
				var p := pane.translated_local(R*((i-2)*.928))
				var col := Color("516b74").lightened(.089*sin(i+j*3))
				part(p,Vector3(0,1.88,.058),.883,3.282,.028,col,"steel")
				part(p,Vector3(-.442,1.78,.089),.059,3.46,.069,OFF_WHITE)
				part(p,Vector3(0,4.24,.088),.937,.056,.084,OFF_WHITE)
			for k in [1.745,5.235]:part(pane,Vector3(0,k,.05),4.84,.086,.168,OFF_WHITE)
			part(pane,Vector3(2.932,1.758,.009),1.054,3.551,.108,BRICK,"brick")
			if j%2==1:
				rod(pane*Vector3(2.876,.05,.132),pane*Vector3(2.876,7.761,.132),.078,MARBLE)
		var roof := m.translated_local(Vector3(0,8.231,4.776)).rotated_local(R,.143)
		part(roof,Vector3(0,-.139,0),37.37,.193,9.79,RED,"metal")
		part(roof,Vector3(0,-.139,4.876),37.465,.264,.14,METAL)
	# Red-brick office part with stepped parapets and a tall pointed corner.
	var foot := [Vector2(4.91,11.21),Vector2(19.85,11.21),Vector2(24.55,6.56),
			Vector2(30.61,-3.52),Vector2(14.24,-11.25),Vector2(8.02,-10.33),Vector2(4.91,-7.31)]
	for j in foot.size():
		var a: Vector2=foot[j]
		var b: Vector2=foot[(j+1)%foot.size()]
		var mid := (a+b)*.5
		var m := f.translated_local(Vector3(mid.x,0,mid.y)).rotated_local(U,-(b-a).angle())
		var span := a.distance_to(b)
		part(m,Vector3(0,-2.323,-.333),span+.081,12.277,.689,BRICK,"brick")
		part(m,Vector3(0,-2.357,-.309),span+.128,2.781,.758,CHALK,"plaster")
		part(m,Vector3(0,9.793,-.361),span+.187,.192,.884,TRIM,"enamel")
		var p := f * Vector3(a.x,9.756,a.y)
		var q := f * Vector3(b.x,9.756,b.y)
		var r := f * Vector3(15,9.756,0)
		t.quad("metal",p,q,r,r,RED,Rect2(0,0,span,9.))
		t.quad("metal",q,p,r,r,RED,Rect2(0,0,span,9.))
		if j==1:
			door(m)
			continue
		var count := maxi(2,roundi(span/2.134))
		for k in count:
			var u := span*((k+.5)/count-.5)
			var bay := m.translated_local(R*u)
			for y in [1.19,4.55]:
				var c := bay*Vector3(0,y,.054)
				pane(Transform3D(bay.basis,c),.94,1.772)
				part(bay,Vector3(0,y+1.314,.098),.94,.054,.072,CHALK)
				part(bay,Vector3(0,y-.103,.115),1.14,.135,.257,CHALK)
				for s in [-.507,.507]:part(bay,Vector3(s,y,.067),.064,1.843,.092,MARBLE)
			var pilaster := bay.translated_local(R*(span/count*.486))
			part(pilaster,Vector3(0,.413,.136),.224,6.134,.281,TRIM,"brick")
			for s in [-1,1]:
				var cap := pilaster.translated_local(Vector3(s*.183,6.739,.146)).rotated_local(B,-s*.728)
				part(cap,Vector3(0,-.042,0),.534,.149,.256,TRIM,"brick")
			if j in [0,2]:
				var s := bay.translated_local(B*.194)
				var tint := Color("58f292") if j==2 else Color("ff5353")
				pipe([s*Vector3(-.72,.59,0),s*Vector3(-.72,6.244,0),s*Vector3(0,6.83,0),
					s*Vector3(.72,6.244,0),s*Vector3(.72,.59,0)],.029,tint,"accent",6)
			if j in [0,2] and k%2==1:
				part(bay,Vector3(0,8.052,.044),.753,.727,.106,TRIM,"brick")
				part(bay,Vector3(0,8.131,.111),.525,.541,.04,PANE,"steel")
			if j in [0,2]:
				var h_ := .29*(int(k/2) if j==0 else int((count-k-1)/2))
				part(bay,Vector3(0,9.663,-.291),span/count+.024,h_+.38,.612,BRICK,"brick")
				part(bay,Vector3(0,10.02+h_,-.291),span/count+.05,.092,.89,TRIM,"metal")

func door(m: Transform3D) -> void:
	# The doors are on the two returns of a brick veranda. A low parapet
	# closes its front and there is a flight of stairs at either end.
	part(m,Vector3(0,-1.153,1.832),7.082,2.251,3.713,BRICK,"brick")
	t.add_deck(pos(m,0,0,1.832),7.082,3.716,m.origin.y+1.104)
	part(m,Vector3(0,1.068,3.584),7.083,.618,.264,BRICK,"brick")
	part(m,Vector3(0,1.672,3.584),7.103,.065,.331,TRIM,"enamel")
	t.rail(Town.v2(m*Vector3(-3.52,0,3.58)),Town.v2(m*Vector3(3.52,0,3.58)))
	for s: int in [-1,1]:
		var stair := pos(m,3.521*s,0,2.09,s*PI*.5)
		flight(stair,2.78,.482,7,.157,Color("c68a71"),false)
		var coping := stair.translated_local(R*(-s*1.35))
		for j in 8:
			part(coping,Vector3(0,-.939,.22+.339*j),.298,2.62-.147*j,.358,BRICK,"brick")
		t.rail(Town.v2(coping.origin),Town.v2(coping*Vector3(0,0,2.835)))
		part(stair,Vector3(0,3.714,1.27),3.29,.657,2.593,CHALK)
		part(stair,Vector3(0,4.369,1.27),3.451,.127,2.721,RED,"metal")
		for x in [3.074,5.384]:
			var p := m*Vector3(s*x,1.216,3.333)
			rod(p,p+U*2.612,.226,FRAME,"enamel",16)
			obstacle(p,.224)
		doors(pos(m,2.615*s,1.102,.058),1.117,2.539,2,FRAME,.435)
		entry_light(m,2.314*s,3.681,2.83)
	for j in 3:
		var frame_ := pos(m,(j-1)*1.287,0,0)
		for y: float in [1.533,4.766]:
			window(pos(frame_,0,y,.024),.886,1.748,1,1.366)
		for s: int in [-1,1]:
			var rib := pos(frame_,s*.594,0,.24)
			part(rib,U*.652,.127,6.277,.174,TRIM,"brick")
			var c := pos(rib,-s*.079,.423,0).rotated_local(B,-s*.369)
			part(c,Vector3.ZERO,.121,.34,.15,TRIM,"brick")
	part(m,Vector3(0,3.724,1.934),7.15,.659,3.91,CHALK)
	part(m,Vector3(0,4.372,1.946),7.24,.123,3.99,RED,"metal")
	letters("СПОРТИВНЫЙ КОМПЛЕКС имени И.И.ХАСАНОВА",pos(m,0,4.064,3.914),6.86,.358,RED)
	part(m,Vector3(0,4.977,.377),2.778,.54,.127,FRAME)
	letters("ТАТНЕФТЬ",pos(m,0,5.268,.461),2.471,.35,Color("187c4c"))
	for s: int in [-1,1]:
		var a := m*Vector3(.218*s,5.556,.528)
		var col := RED if s==1 else Color("147251")
		pipe([a,a-m.basis.x*.178+U*.382,a+m.basis.x*.153+U*.888,a+U*1.202],.124,col,"enamel",10)
	var poster := StandardMaterial3D.new()
	poster.albedo_texture=preload("res://tex/sport_panel.png")
	poster.roughness=.778
	t.mats.sport_panel=poster
	part(m,Vector3(0,6.641,.329),6.469,2.885,.24,SLATE)
	var left := m*Vector3(-3.173,6.706,.468)
	var right := m*Vector3(3.173,6.706,.468)
	t.quad("sport_panel",left,right,right+U*2.751,left+U*2.751,CHALK,Rect2(.008,0,.984,1))
	var top := m.translated_local(Vector3(0,9.907,-3.088))
	part(top,Vector3(0,-.084,0),6.932,.541,6.815,BRICK,"brick")
	for j in 4:
		var tr := top.rotated_local(U,j*PI*.5)
		var a := tr*Vector3(-3.52,.38,3.527)
		var b := tr*Vector3(3.52,.38,3.527)
		var c := tr*Vector3(0,5.744,0)
		t.quad("metal",a,b,c,c,RED,Rect2(0,0,7.,5.8))
		rod(a,c,.066,TRIM)
		part(tr,Vector3(0,.193,3.4),7.145,.241,.494,TRIM,"enamel")
	ball(top.origin+U*5.774,Vector3.ONE*.121,GOLD,"steel",12)

func build() -> void:
	var material := ShaderMaterial.new()
	material.shader=preload("res://game/sh/sports.gdshader")
	material.set_shader_parameter("gravel",preload("res://tex/coast_sand_01_d.jpg"))
	t.mats.field=material
	# The running path winds round a grass area with a small enclosed
	# football pitch across its southeast end. Both courts meet it at grade.
	playing_field(383.69,-.38,.789,21.14,11.02,Color("3b8567"),2)
	playing_field(421.47,.38,.826,15.28,8.48,Color("986265"),1)
	# Faded, unnetted goals are visible on the open part of the grass.
	var lawn:=Transform3D(Basis(U,-.755),t.gy(332.93,-49.43))
	for s:int in [-1,1]:
		var post:=lawn.rotated_local(U,PI if s<0 else 0.).translated_local(R*32.79)
		var left:=post.origin-post.basis.z*2.675
		var right:=post.origin+post.basis.z*2.675
		for p:Vector3 in [left,right]:
			rod(p-U*.08,p+U*2.16,.057,OFF_WHITE,"enamel",9)
			rod(p+U*2.095,p+post.basis.x*1.521,.029,POST,"enamel",7)
			obstacle(p,.09)
		rod(left+U*2.14,right+U*2.14,.056,OFF_WHITE,"enamel",9)
	# Its cage is blue on the panoramas from the street (627.9,-86; 659.5,-85.4).
	cage=Color("2f5fae")
	playing_field(635.5,-115.,.207,20.64,11.51,Color("3c8767"),2)
	cage=POST
	playing_field(622,-154,.415,20.64,11.51,Color("39586b"),2)
	tennis(Transform3D(Basis(U,.599),t.gy(509.73,-180.75)+U*.097))
	var facing:=ShaderMaterial.new()
	facing.shader=preload("res://game/sh/bankstone.gdshader")
	facing.set_shader_parameter("stones",preload("res://tex/bankstone_d.png"))
	facing.set_shader_parameter("relief",preload("res://tex/bankstone_n.png"))
	t.world.feed(facing)
	t.mats["bankstone"]=facing
	wall()
	trees()

func lodge(b: Dictionary) -> void:
	materials(int(b.id))
	var f := Transform3D(Basis(U,-1.102),Vector3(b.rect[0],b.y,b.rect[1]))
	rect(f,33.39,17.87)
	part(f,-U*3.819,33.57,4.737,18.028,TRIM,"brick")
	part(f,U*.866,33.392,6.463,17.874,CREAM,"plaster")
	for j in 4:
		var m:=f.rotated_local(U,PI*.5*j)
		var span := 17.868 if j%2 else 33.39
		var face := pos(m,0,0,16.697 if j%2 else 8.937)
		part(face,Vector3(0,6.914,0),span+.417,.29,.492,RED,"enamel")
		var n := 5 if j%2 else 9
		for i in n:
			var x := span*((i+.5)/n-.5)
			for k in 2:
				if not k and j==1 and i==2:
					flight(face,4.52,2.191,5,.164,Color("aa8c76"))
					doors(pos(face,0,.82,.055),2.86,2.819,3,FRAME,.479)
					part(face,Vector3(0,3.564,1.454),5.369,.207,3.281,RED,"metal")
					entry_light(face,0,3.502,2.29)
				else:
					window(pos(face,x,1.41+3.021*k,.02),1.569,1.854,2,1.352)
			if i and i%2==0:
				part(face,Vector3(x-span/n*.5,.956,.097),.357,5.987,.284,TRIM,"brick")
		for s: int in [-1,1]:
			part(face,Vector3(s*(span*.5-.259),.854,.039),.528,6.052,.24,BRICK,"brick")
	t.hip(b.rect,b.y+7.204,RED)
	for s: int in [-1,1]:
		var g:=pos(f,s*12.537,0,8.926)
		part(g,Vector3(0,2.296,.353),4.543,4.692,.935,BRICK,"brick")
		window(pos(g,0,4.128,.855),2.679,1.76,3)
		var top := g*Vector3(0,8.817,.873)
		t.quad("brick",g*Vector3(-2.506,6.91,.873),g*Vector3(2.506,6.91,.873),top,top,BRICK,Rect2(0,0,5.,1.96))
		for sign_:int in [-1,1]:
			var bar:=g*Transform3D(Basis(B,.646*sign_),Vector3(-sign_*1.324,7.828,.378))
			part(bar,Vector3.ZERO,3.558,.157,1.657,RED,"metal")

func tennis(f: Transform3D) -> void:
	# The fenced rectangle is visible between the two red roofs.
	part(f,-U*1.38,29.36,1.376,18.32,BASE,"stone")
	var a := f*Vector3(-14.721,0,9.194)
	var b := f*Vector3(14.721,0,9.194)
	var c := f*Vector3(14.721,0,-9.194)
	var e := f*Vector3(-14.721,0,-9.194)
	t.quad("field",a,b,c,e,Color("437761"),Rect2(-14.721,-9.194,29.442,18.388))
	t.add_deck(f,29.44,18.39,f.origin.y)
	for s: int in [-1,1]:
		var m:=f.rotated_local(U,PI if s==-1 else 0)
		grid(m*Vector3(-14.7,0,-9.17),m*Vector3(-14.7,0,9.17))
		grid(m*Vector3(-14.7,0,9.17),m*Vector3(-2.28,0,9.17))
		grid(m*Vector3(-.13,0,9.17),m*Vector3(14.7,0,9.17))
		var p := f*Vector3(0,0,s*6.37)
		rod(p,p+U*1.092,.047,DARK)
	t.rail(Town.v2(f*(B*6.37)),Town.v2(f*(-B*6.37)))
	for j in 13:
		var y := 1.091-.079*j
		pipe([f*Vector3(0,y,-6.37),f*Vector3(0,y*.834,0),f*Vector3(0,y,6.37)],
			.027 if j==0 else .006,CHALK if j==0 else NET,"enamel",6)
	for i in 145:
		var z := (i-72)*.088
		rod(f*Vector3(0,.022,z),f*Vector3(0,.91+.181*absf(z)/6.36,z),.005,NET,"enamel",4,-1,false)

func playing_field(x: float,z: float,yaw:float,w:float,d:float,col:Color,kind:int) -> void:
	var f := Transform3D(Basis(U,yaw),t.gy(x,z)+U*.065)
	part(f,-U*1.93,2*w,1.874,2*d,BASE,"stone")
	var a := f*Vector3(-w,0,d)
	var b := f*Vector3(w,0,d)
	var c := f*Vector3(w,0,-d)
	var e := f*Vector3(-w,0,-d)
	t.quad("field",a,b,c,e,col,Rect2(-w,-d,2*w,2*d))
	t.add_deck(f,2*w,2*d,f.origin.y)
	for s in [-1,1]:
		var m := f.rotated_local(U,PI if s==-1 else 0)
		if kind==1:
			basket(m.translated_local(R*14.64))
		else:
			goal(m.translated_local(R*18.435),3.076,2.07)
		grid(m*Vector3(w,0,d),m*Vector3(-w,0,d))
		grid(m*Vector3(w,0,d),m*Vector3(w,0,1.171))
		grid(m*Vector3(w,0,-1.171),m*Vector3(w,0,-d))

func grid(a: Vector3,b: Vector3) -> void:
	t.rail(Town.v2(a),Town.v2(b))
	var n := ceili(a.distance_to(b)/2.837)
	for j in n+1:
		var p := a.lerp(b,float(j)/n)
		rod(p-U*.192,p+U*3.267,.046,cage)
		rod(p+U*3.257,p+U*3.301,.051,CHALK)
	for y in [.113,1.521,3.187]:rod(a+U*y,b+U*y,.032,cage)
	# Finer netting has a shorter draw distance than its frame.
	var old := range_end
	range_end=108
	for j in 17:
		var rise := .274+j*.174
		rod(a+U*rise,b+U*rise,.0051,NET if cage==POST else cage,"enamel",4,-1,false)
	for i in range(1,n*15):
		var p := a.lerp(b,float(i)/(n*15.))
		rod(p+U*.094,p+U*3.205,.0051,NET if cage==POST else cage,"enamel",4,-1,false)
	range_end=old

func goal(f: Transform3D,width: float,h: float,striped := true) -> void:
	for s in [-1,1]:
		var m := f.translated_local(B*width*.5*s)
		var prev := m.origin
		for j in range(6):
			var q := m.origin+U*(h*(j+1)/6.)
			rod(prev,q,.053,CHALK if not striped or j%2==0 else RED)
			prev=q
		pipe(PackedVector3Array([m.origin+U*h,m*Vector3(.677,h,0),m*Vector3(1.34,.04,0),m.origin+U*.04]),.029,CHALK)
		obstacle(m.origin,.094)
		t.rail(Town.v2(m.origin),Town.v2(m.origin+m.basis.x*1.337))
	for j in 11:
		rod(f*Vector3(0,h,(j/11.-.5)*width),f*Vector3(0,h,((j+1)/11.-.5)*width),.053,CHALK if not striped or j%2 else RED)
	var old := range_end
	range_end=95
	for j in ceili(width/.144):
		var m := f.translated_local(B*(j*.144-width*.5))
		pipe(PackedVector3Array([m*Vector3(0,h,0),m*Vector3(.676,h,0),m*Vector3(1.34,.07,0)]),.006,CHALK,"paint",4)
	var rows:=ceili(h/.144)
	for j in rows:
		var v := Vector3(1.34-.673*j/rows,.07+(h-.07)*j/rows,0)
		rod(f*(v-B*width*.5),f*(v+B*width*.5),.006,CHALK,"paint",4,-1,false)
	range_end=old
	t.rail(Town.v2(f*Vector3(1.333,0,-width*.5)),Town.v2(f*Vector3(1.333,0,width*.5)))

func basket(f: Transform3D) -> void:
	pipe(PackedVector3Array([f.origin,f.origin+U*2.577,f*Vector3(-1.337,3.473,0)]),.088,Color("4a6771"))
	obstacle(f.origin,.097)
	part(f,Vector3(-1.379,2.911,0),.082,1.255,1.854,CHALK)
	for z in [-.28,.28]:part(f,Vector3(-1.431,3.07,z),.015,.423,.034,RED)
	for y in [3.07,3.47]:part(f,Vector3(-1.433,y,0),.015,.034,.602,RED)
	var p := f*Vector3(-1.733,3.07,0)
	ring(p,U,.233,.015,RED,"enamel",24,7)
	for i in 12:
		var a := TAU*i/12
		var b := TAU*(i+.92)/12
		var start := p+.233*Vector3(sin(a),0,cos(a))
		var end := p-U*.411+.167*Vector3(sin(b),0,cos(b))
		rod(start,end,.005,CHALK,"paint",5)
		rod(p+.233*Vector3(sin(b),0,cos(b)),p-U*.411+.167*Vector3(sin(a),0,cos(a)),.005,CHALK,"paint",5)

func wall() -> void:
	# Fieldstone facing with a course of small squared blocks and a thin cap,
	# as on photogoroda.com/foto-98467. The crest swells over the half-round
	# recess below the entrance of the sports centre.
	var path := [Vector2(377,-168.7),Vector2(395.7,-160.31),Vector2(408.91,-148.89),
		Vector2(436.1,-133.796),Vector2(452.33,-125.719),Vector2(465.98,-121.897),
		Vector2(481.51,-118.96),Vector2(483.032,-119.796),Vector2(485.173,-120.763),
		Vector2(487.893,-120.357),Vector2(489.771,-118.941),Vector2(491.672,-116.944),
		Vector2(497.14,-116.43),Vector2(501.409,-116.27),Vector2(505.664,-116.251),Vector2(528.05,-118.771),Vector2(555.514,-120.236),Vector2(564.327,-119.074)]
	for span:Array in [[0,12],[13,path.size()-1]]:
		var line:=PackedVector2Array()
		var crest:=PackedFloat32Array()
		var corners:=PackedInt32Array()
		for i in range(span[0],span[1]):
			var recess:=i>5 and i<11
			var n:=maxi(1,ceili(path[i].distance_to(path[i+1])/(.27 if recess else .4 if i>4 and i<12 else 1.6)))
			if i==6 or i==11:corners.append(line.size())
			for k in n+(1 if i==span[1]-1 else 0):
				var d:=float(k)/n
				# The recess is a smooth curve between two sharp corners.
				line.append(path[i].cubic_interpolate(path[i+1],path[maxi(i-1,6)],path[mini(i+2,11)],d) if recess else path[i].lerp(path[i+1],d))
				crest.append(1.117+.718*pow(sin(PI*clampf((i+d-5.7)/5.4,0.,1.)),1.3))
		for i in line.size()-1:t.rail(line[i],line[i+1])
		fieldstones(line,crest,corners)

func fieldstones(line:PackedVector2Array,crest:PackedFloat32Array,corners:PackedInt32Array,base:=PackedFloat32Array())->void:
	# One strip per face. Panels share their corners, their heights and, away
	# from the sharp ends of the recess, their normals, so neither the arc nor
	# the course shows a break. The stones are drawn by tools/bankstone.py.
	const HALF:=.2
	const COURSE:=.262
	const PROUD:=.017
	const LIP:=.243
	const CAP:=.04
	const CAPSTONE:=Color("c9bfb4")
	var last:=line.size()-1
	var tangent:=PackedVector2Array()
	for i in last:tangent.append((line[i+1]-line[i]).normalized())
	var run:=.0
	for i in last:
		var step:=line[i].distance_to(line[i+1])
		var ends:=[]
		for k in 2:
			var j:=i+k
			var before:=tangent[maxi(j-1,0)]
			var after:=tangent[mini(j,last-1)]
			var mean:=(before+after).normalized()
			# Mitre the thickness. Both sides of a corner meet in one line.
			var out:=Vector3(-mean.y,0,mean.x)/maxf(.6,mean.dot(tangent[i]))
			var smooth:Vector2=tangent[i] if j in corners else mean
			ends.append([Vector3(line[j].x,base[j] if base else -16.736,line[j].y),out,Vector3(-smooth.y,0,smooth.x),crest[j]])
		for side:float in [1.,-1.]:
			var a:Array=ends[0] if side>0. else ends[1]
			var b:Array=ends[1] if side>0. else ends[0]
			var u0:=run if side>0. else -run-step
			var na:Vector3=a[2]*side
			var nb:Vector3=b[2]*side
			var pa:Vector3=a[0]
			var pb:Vector3=b[0]
			var oa:Vector3=a[1]*side
			var ob:Vector3=b[1]*side
			var ha:float=a[3]-COURSE
			var hb:float=b[3]-COURSE
			masonry(pa+oa*HALF-U*.62,pb+ob*HALF-U*.62,pb+ob*HALF+U*(hb+.02),pa+oa*HALF+U*(ha+.02),
				[Vector2(u0,.02),Vector2(u0+step,.02),Vector2(u0+step,hb+.66),Vector2(u0,ha+.66)],na,nb)
			var fa:=pa+oa*(HALF+PROUD)
			var fb:=pb+ob*(HALF+PROUD)
			masonry(fa+U*ha,fb+U*hb,fb+U*b[3],fa+U*a[3],
				[Vector2(u0,2.28),Vector2(u0+step,2.28),Vector2(u0+step,2.54),Vector2(u0,2.54)],na,nb)
			# Soffits of the course and of the cap close the shadow lines.
			slab(pa+oa*HALF+U*ha,pb+ob*HALF+U*hb,fb+U*hb,fa+U*ha,-U,-U,CAPSTONE,u0)
			slab(fa+U*a[3],fb+U*b[3],pb+ob*LIP+U*b[3],pa+oa*LIP+U*a[3],-U,-U,CAPSTONE,u0)
			slab(pa+oa*LIP+U*a[3],pb+ob*LIP+U*b[3],pb+ob*LIP+U*(b[3]+CAP),pa+oa*LIP+U*(a[3]+CAP),na,nb,CAPSTONE,u0)
		var p:Array=ends[0]
		var q:Array=ends[1]
		slab(p[0]+p[1]*LIP+U*(p[3]+CAP),q[0]+q[1]*LIP+U*(q[3]+CAP),q[0]-q[1]*LIP+U*(q[3]+CAP),p[0]-p[1]*LIP+U*(p[3]+CAP),U,U,CAPSTONE,run)
		run+=step
	for i in [0,last]:
		var t2:Vector2=tangent[0] if i==0 else -tangent[last-1]
		var n:=Vector3(-t2.x,0,-t2.y)
		var out:=Vector3(t2.y,0,-t2.x)
		var p:=Vector3(line[i].x,base[i] if base else -16.736,line[i].y)
		var h:=crest[i]-COURSE
		masonry(p-out*HALF-U*.62,p+out*HALF-U*.62,p+out*HALF+U*(h+.02),p-out*HALF+U*(h+.02),
			[Vector2(1.3,.02),Vector2(1.7,.02),Vector2(1.7,h+.66),Vector2(1.3,h+.66)],n,n)
		masonry(p-out*(HALF+PROUD)+U*h,p+out*(HALF+PROUD)+U*h,p+out*(HALF+PROUD)+U*crest[i],p-out*(HALF+PROUD)+U*crest[i],
			[Vector2(.0,2.28),Vector2(.434,2.28),Vector2(.434,2.54),Vector2(.0,2.54)],n,n)
		slab(p-out*LIP+U*crest[i],p+out*LIP+U*crest[i],p+out*LIP+U*(crest[i]+CAP),p-out*LIP+U*(crest[i]+CAP),n,n,CAPSTONE,.0)

func masonry(a:Vector3,b:Vector3,c:Vector3,e:Vector3,metres:Array,na:Vector3,nb:Vector3)->void:
	t.quad("bankstone",a,b,c,e,Color.WHITE,Rect2(0,0,1,1))
	if t.restoring:return
	var q=t.parts["bankstone|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n:int=q.u.size()
	for k in 4:q.u[n-4+k]=Vector2(metres[k].x/10.24,1.-metres[k].y/2.56)
	shade(q,na,nb)

func slab(a:Vector3,b:Vector3,c:Vector3,e:Vector3,na:Vector3,nb:Vector3,col:Color,u0:float)->void:
	t.quad("stone",a,b,c,e,col,Rect2(u0+.01,.01,a.distance_to(b),a.distance_to(e)))
	if t.restoring:return
	shade(t.parts["stone|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]],na,nb)

func shade(q,na:Vector3,nb:Vector3)->void:
	# Corner order of Town.quad: a, b, c above b, e above a.
	var n:int=q.n.size()
	var way:Vector3=q.v[n-3]-q.v[n-4]
	for k in 4:
		var normal:=na if k==0 or k==3 else nb
		var along:=(way-normal*way.dot(normal)).normalized()
		q.n[n-4+k]=normal
		for j in 3:q.t[(n-4+k)*4+j]=along[j]

func trees() -> void:
	var shrubs := []
	var f := Transform3D(Basis(U,-.39),t.gy(475.4,-172.4))
	for j in 11:
		var p := f*Vector3(-31.66+4.41*j,.0,14.53)
		var tr := Transform3D(f.basis.scaled_local(Vector3(.936,1.85,.94)),t.gy(p.x,p.z))
		shrubs.append(tr)
		shrubs.append(tr.translated_local(U*.673).scaled_local(Vector3(.648,.609,.652)))
	t.many(t.hedge,shrubs,[],411)
