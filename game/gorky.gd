extends "res://game/detail.gd"
## Park entrances, viewing platforms and amusements.
const BLACK := Vector2(1291,-636)
const WHITE := Vector2(422,-297)
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const MILK := Color("eeeae2")
const LIMESTONE := Color("d4d0c4")
const STONE := Color("a99d8b")
const DARK := Color("292c32")
const IRON := Color("43494b")
const COPPER := Color("ad8053")
const ZINC := Color("939b9b")
const PINE := Color("90614a")
const GREEN := Color("558437")
const LEAF := Color("84b944")
var light_white: ShaderMaterial
var light_red: ShaderMaterial

func build() -> void:
	light_white = lit(Color("fff7db"),2.9)
	light_red = face_light()
	gateway()
	white()
	black()

func lit(color: Color, brightness: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/sh/sign.gdshader")
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("power",brightness)
	return mat

func letters(text: String, tr: Transform3D, size: Vector2, mat: Material, depth := .061) -> void:
	var key:="%s|%.5f"%[text,depth]
	var mesh:Mesh=t.buffer.signs.get(key) if t.restoring else t.lettering.get(key)
	if not mesh:
		var words:=TextMesh.new()
		words.font=preload("res://tex/PTSans-Bold.ttf")
		words.font_size=82
		words.pixel_size=.012
		words.depth=depth
		words.text=text
		words.curve_step=.47
		if t.capture_tiles:
			var surface:=ArrayMesh.new()
			surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,words.surface_get_arrays(0))
			mesh=surface
		else:mesh=words
		t.lettering[key]=mesh
	var bb := mesh.get_aabb()
	var f := tr.scaled_local(Vector3(size.x/maxf(bb.size.x,.01),size.y/maxf(bb.size.y,.01),1))
	var mi := t.put(mesh, f.translated_local(-bb.get_center()),mat)
	mi.visibility_range_end = 1270. if mat==light_red else clampf(size.y*420.,93.,1450.)

func part(tr: Transform3D,p: Vector3,w: float,h: float,d: float,c: Color,mat := "paint") -> void:
	t.box(mat,tr.translated_local(p),Vector3(w,h,d),c,true)

func gateway() -> void:
	# Entrance from Shashina. Measured from the first row of red round
	# pavers. Opposing green strips stand 4.24 m apart at the centre.
	var gate:=Transform3D(Basis(U,-PI*.25),t.gy(168.343,6.536))
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://game/sh/osipenko_gate.gdshader")
	t.mats.osi_gate=glass
	var steps:=[2.12,2.894,3.892,5.04,6.398,7.927,9.742,11.724]
	var heights:=[9.77,7.12,5.71,4.704,3.814,3.087,2.483,2.017]
	var setback:=[.0,.144,.291,.591,.752,.946,1.051,1.118]
	var fan:=[.0,.308,.614,.944,1.143,1.225,1.141,.963]
	for side:float in [-1.,1.]:
		for i in 8:
			var face:=gate.translated_local(Vector3(steps[i]*side,0.,-setback[i]))
			_gate_pylon(face,heights[i],fan[i]*side,side,i)
	_gate_letterboard(gate)
	_gate_entrance(gate)

func _gate_pylon(face:Transform3D,height:float,spread:float,side:float,index:int) -> void:
	# A fan opens out towards the sign. Narrow horizontal joints line up
	# across the boards, while the two projecting corners remain green.
	var length_:float=3.783-.047*index
	var back:=face*Vector3(spread,0.,-length_)
	var depth:=back.distance_to(face.origin)
	var toward:=back.direction_to(face.origin)
	var axis:=U.cross(toward)
	var base:=Transform3D(Basis(axis,U,toward),face.origin.lerp(back,.5))
	var front:=base.translated_local(B*depth*.5)
	var cap:=height-.18
	var bronze:=Color("79472d")
	var walnut:=Color("9b5942")
	var pale:=Color("c4a975")
	var green:=Color("56ab35")
	var trim:=Color("3c3834")
	var wood:=[walnut,bronze,pale,walnut,walnut,bronze,pale]
	part(base,Vector3(0,-.489,0),.424,cap+.476,depth-.495,trim,"post")
	part(base,Vector3(0,cap-.078,0),.465,.074,depth-.358,IRON,"steel")
	rect(base,.472,depth+.045)
	for k in 7:
		var step:=(depth-.493)/7.
		var color:Color=wood[k]
		var plate:=base.translated_local(B*((3-k)*step))
		part(plate,Vector3(0,-.145,0),.452,cap+.064,step-.012,color,"post")
	for i in ceili((cap-.376)/1.95):
		part(base,U*(.354+1.955*i),.46,.022,depth-.372,trim,"metal")
	var a:=front.translated_local(-B*.143)
	part(a,-U*.178,.452,cap+.102,.188,walnut,"post")
	part(a,Vector3(0,-.077,.084),.218,height+.075,.238,green,"enamel")
	part(a,Vector3(0,height-.197,-.054),.227,.211,.427,green,"enamel")
	var rear:=base.translated_local(-B*(depth*.5-.115))
	part(rear,-U*.144,.443,cap+.103,.239,bronze,"post")
	var blue:=Color(.0,.0,.0) if side>0. else Color(1.,1.,1.)
	for f:Transform3D in [a.translated_local(B*.216),rear.rotated_local(U,PI).translated_local(B*.131)]:
		var l:=f*Vector3(-.083,.252,0)
		var r:=f*Vector3(.083,.252,0)
		var lift:=height-.471 if f.origin.distance_to(a.origin)<.53 else cap-.365
		t.quad("osi_gate",l,r,r+U*lift,l+U*lift,blue,Rect2(.0,.0,1.,lift))
	if index==0:
		var mount:=front.translated_local(Vector3(-side*.287,height-.831,-1.194))
		part(mount,-U*.133,.211,.059,.172,trim,"steel")
		var beam:=mount.rotated_local(B,.524*side)
		part(beam,-U*.211,.118,.218,.193,trim,"enamel")
		part(beam,Vector3(-side*.066,-.184,0),.031,.163,.161,MILK,"lamp")
		t.small_lamp(beam.origin-U*1.713-axis*side*.574,.795)
		if side>0.:
			var symbol:=base.rotated_local(U,-PI*.5).translated_local(B*.237)
			part(symbol,Vector3(0,1.017,0),.461,.594,.03,MILK,"enamel")
			part(symbol,Vector3(0,1.063,.017),.33,.035,.01,IRON)
			part(symbol,Vector3(-.082,1.164,.017),.139,.249,.01,IRON)
			part(symbol,Vector3(.041,1.235,.017),.054,.211,.01,IRON)
			rod(symbol*Vector3(.074,1.488,.018),symbol*Vector3(.074,1.488,.039),.044,IRON,"steel",9)

func _gate_letterboard(gate:Transform3D)->void:
	var label:=gate.translated_local(Vector3(-14.915,0.,-1.531))
	var stain:=Color("995439")
	var bright:=Color("c1a06d")
	var cap:=Color("403b39")
	var width:=6.098
	part(label,-U*.221,width,1.989,.784,cap,"post")
	rect(label,width,.81)
	for j in 13:
		var x:=(j-6)*width/13.
		var tint:=bright if j in [0,4,5,8,9] else stain
		part(label,Vector3(x,-.097,0),width/13.-.011,1.856,.815,tint,"post")
	part(label,U*1.751,width+.073,.077,.852,IRON,"steel")
	for x:float in [-2.114,-.877,.402,1.567,2.783]:
		part(label,Vector3(x,1.793,.204),.064,1.276,.065,IRON,"steel")
	for y:float in [1.961,2.39,2.731]:
		part(label,Vector3(0,y,.252),5.574,.052,.064,IRON,"steel")
	rod(label*Vector3(2.793,2.884,.201),label*Vector3(3.968,1.31,-.532),.032,IRON,"steel")
	# Upper letters hang from an open steel frame. Two lines in Tatar
	# occupy the left half below the park's name.
	for a in [
			["ГОРЬКИЙ",-1.064,2.828,3.16,.474],
			["исемендәге",1.688,2.672,2.04,.179],
			["мәдәният",-1.699,2.379,2.058,.227],
			["һәм ял",-1.981,2.105,1.481,.214],
			["ПАРКЫ",1.113,2.231,2.934,.497]]:
		letters(a[0],label.translated_local(Vector3(a[1],a[2],.371)),Vector2(a[3],a[4]),light_white,.158)
	for a in [
			["ПАРК",-1.673,1.266,2.063,.514],
			["КУЛЬТУРЫ",.467,1.402,1.828,.219],
			["И ОТДЫХА",.467,1.119,1.829,.213],
			["им. ГОРЬКОГО",-.038,.567,5.351,.522]]:
		letters(a[0],label.translated_local(Vector3(a[1],a[2],.512)),Vector2(a[3],a[4]),light_white,.197)
	for x:float in [-1.889,1.735]:
		t.small_lamp(label*Vector3(x,1.771,.775),.301)

func _gate_entrance(gate:Transform3D)->void:
	# The service signs stand at the side turning, beyond the right fan.
	for side:int in [-1,1]:
		var f:=gate.translated_local(Vector3(13.45 if side<0 else 17.966,0,.574))
		var p:=f.origin+U*2.612
		var axis:=f.basis.z
		rod(f.origin-U*.791,p+.193*U,.037,ZINC,"steel")
		rod(p-axis*.06,p+axis*.02,.338,MILK)
		rod(p+axis*.019,p+axis*.032,.321,Color("c62b26"),"enamel",24)
		if side<0:
			part(f,Vector3(0,2.543,.038),.463,.145,.024,MILK)
		else:
			rod(p+axis*.031,p+axis*.037,.265,Color("255282"),"enamel",24)
			var slash:=f.translated_local(Vector3(0,2.621,.045)).rotated_local(B,.735)
			part(slash,-U*.284,.054,.568,.016,Color("c62b26"))
			part(f,Vector3(0,1.928,.016),.581,.286,.054,MILK)
			for k in 2:
				rod(f*Vector3(-.174+.251*k,1.994,.054),f*Vector3(-.174+.251*k,1.994,.068),.042,DARK)
			part(f,Vector3(-.054,2.034,.058),.441,.072,.036,DARK)
		obstacle(f.origin,.069,7)
	_gate_display(gate)

func _gate_park_rail(gate:Transform3D,a:Vector2,b:Vector2)->void:
	var segments:=maxi(1,ceili(a.distance_to(b)/2.623))
	var first:=gate*Vector3(a.x,.0,a.y)
	var last:=gate*Vector3(b.x,.0,b.y)
	for j in segments:
		var left:=first.lerp(last,float(j)/segments)
		var right:=first.lerp(last,float(j+1)/segments)
		left=t.gy(left.x,left.z)
		right=t.gy(right.x,right.z)
		t.rail(Town.v2(left),Town.v2(right))
		for y:float in [.207,1.151]:
			rod(left+U*y,right+U*y,.026,IRON,"steel",7,-1,false)
		for i in 14:
			var p:=left.lerp(right,i/13.)
			var r:=.033 if i==0 or i==13 else .014
			rod(p+U*(-.236 if r>.03 else .218),p+U*1.229,r,DARK,"steel",6,-1,false)

func _gate_display(gate:Transform3D)->void:
	# Two poster stands flank the walk inside the gate. The original boards
	# change with the programme, so these carry a local wheel and tree motif.
	for i in 2:
		var u:=2.693 if i==0 else 2.35
		var v:=-9.89 if i==0 else -23.44
		var p:=gate*Vector3(u,.0,v)
		var stand:=Transform3D(gate.basis,t.gy(p.x,p.z))
		var size:=.921 if i==0 else .836
		var wood:=Color("966741")
		var blue:=Color("4a8493") if i==0 else Color("ad3b40")
		var trim:=Color("504843")
		part(stand,-U*.544,size,2.351,.313,trim,"post")
		rect(stand,size,.331)
		for j in 8:
			part(stand,Vector3(size*(j-3.5)/8.,-.151,.169),size*.113,1.965,.059,wood.lightened(.057*(j%3)),"post")
		for x:float in [-1.,1.]:
			part(stand,Vector3(x*size*.524,-.422,.0),.044,3.396,.132,MILK,"steel")
		var face:=stand.translated_local(Vector3(.0,.659,.201))
		part(face,Vector3.ZERO,size*.878,.891,.089,trim,"steel")
		part(face,Vector3(.0,.043,.061),size*.789,.812,.025,Color("3c4f42"))
		part(face,Vector3(.0,.114,.086),size*.783,.548,.02,Color("739391"),"enamel")
		var rail:=face*Vector3(.0,.453,.118)
		ring(rail,face.basis.z,.222,.013,MILK,"enamel",20,5)
		for k in 8:
			var end:=face.basis.x*cos(k*TAU/8.)+U*sin(k*TAU/8.)
			rod(rail,rail+end*.216,.009,MILK,"enamel",5,-1,false)
			part(face,Vector3(.22*cos(k*TAU/8.),.435+.217*sin(k*TAU/8.),.143),.048,.077,.037,Color("bc7e40"))
		for s:float in [-1.,1.]:
			rod(rail,rail+s*face.basis.x*.141-U*.33,.018,IRON,"enamel",6,-1,false)
		var top:=stand.translated_local(Vector3(.0,2.037,.123))
		part(top,Vector3.ZERO,1.427,.891,.083,MILK,"enamel")
		part(top,Vector3(.0,.104,.047),1.346,.733,.033,blue,"enamel")
		for k in 7:
			var x:=.177*(k-3)
			var h:=.336+.258*fposmod(.477*k,.99)
			var left:=top*Vector3(x-.129,.141,.069+.006*k)
			var right:=left+top.basis.x*.253
			var apex:=(left+right)*.5+U*h
			t.quad("paint",left,right,apex,apex,Color("365549").lightened(.144*(k%3)),Rect2(.0,.0,.253,h))
		for y:float in [.016,.085]:
			part(top,Vector3(.0,y,.102),1.137,.034,.033,trim)
	# The apparent roofline in the winter view belongs to the technical
	# college. Along the actual opening, a fence turns sharply north.
	_gate_park_rail(gate,Vector2(19.147,-3.716),Vector2(5.47,-15.325))
	_gate_park_rail(gate,Vector2(5.47,-15.325),Vector2(5.071,-29.477))

const RED_STONE := "rotunda_rock"
const APRON := "rotunda_terrace"
const LIME := "rotunda_lime"
const CAST := "rotunda_iron"
const BAND := "rotunda_belt"
const GILT := "rotunda_brass"
const CHEQUER := "rotunda_tread"
const ALU_CAP := Color("a6a6a4")
const FOUND := Color("958b78")
const INK := Color("34353a")
const BLACKENED := Color("28292e")
const RUST := Color("6b4937")
const LOW_GOLD := Color("cda76b")
const LEAF_GOLD := Color("efc570")

func finishes() -> void:
	if t.mats.has(LIME):return
	var rock := ShaderMaterial.new()
	rock.shader=preload("res://game/sh/rotunda_rock.gdshader")
	t.world.feed(rock)
	rock.set_shader_parameter("foot",t.world.ground(410.729,-289.256))
	rock.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
	rock.set_shader_parameter("grain",preload("res://tex/gravel_floor_02_n.jpg"))
	rock.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
	t.mats[RED_STONE]=rock
	var paving := ShaderMaterial.new()
	paving.shader=preload("res://game/sh/rotunda_paver.gdshader")
	t.world.feed(paving)
	paving.set_shader_parameter("t_stone",preload("res://tex/herringbone_pavement_02_d.jpg"))
	paving.set_shader_parameter("n_stone",preload("res://tex/herringbone_pavement_02_n.jpg"))
	paving.set_shader_parameter("h_stone",preload("res://tex/herringbone_pavement_02_h.jpg"))
	paving.set_shader_parameter("r_stone",preload("res://tex/herringbone_pavement_02_r.jpg"))
	t.mats[APRON]=paving
	var names := [LIME,CAST,BAND,GILT,CHEQUER]
	for i in names.size():
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/rotunda_surface.gdshader")
		t.world.feed(m)
		m.set_shader_parameter("finish",i)
		var site := WHITE if i==0 else BLACK
		m.set_shader_parameter("foot",t.world.ground(site.x,site.y))
		m.set_shader_parameter("flake",preload("res://tex/white_plaster_02_h.jpg"))
		m.set_shader_parameter("nrm",preload("res://tex/white_plaster_02_n.jpg"))
		t.mats[names[i]]=m

func face_light() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://game/sh/rotunda_glyph.gdshader")
	t.world.feed(mat)
	return mat

# A continuous section, including the underside of each moulding. Keep the
# corners sharp where the face changes direction abruptly.
func curved_profile(f: Transform3D, radius: float, half_angle: float,
		profile: PackedVector2Array, n: int, tint: Color, material: String) -> void:
	if t.restoring:return
	var target := batch(material,f.origin)
	var h := .0
	for j in profile.size():
		var a := profile[maxi(0,j-1)]
		var p := profile[j]
		var b := profile[mini(profile.size()-1,j+1)]
		var delta := (b-a).normalized()
		if j:h+=p.distance_to(a)
		var first := target.v.size()
		for i in n+1:
			var arc := half_angle*(float(i)*2./n-1.)
			var radial := f.basis.x*sin(arc)+f.basis.z*cos(arc)
			var tangent := f.basis.x*cos(arc)-f.basis.z*sin(arc)
			target.v.append(f.origin+radial*(radius+p.x)+U*p.y)
			target.n.append((radial*delta.y-U*delta.x).normalized())
			target.c.append(tint)
			target.u.append(Vector2(radius*arc,h))
			target.t.append_array([tangent.x,tangent.y,tangent.z,1.])
			if i<n and j:
				var now := first+i
				var old := now-n-1
				target.i.append_array([old,now+1,old+1,old,now,now+1])

func bow_tube(f: Transform3D,radius: float,span: float,level: float,
		width: float,tint: Color,mat := "enamel") -> void:
	if t.restoring:return
	var pts := PackedVector3Array()
	for i in 57:
		var az := span*(float(i)/28.-1.)
		pts.append(f*Vector3(radius*sin(az),level,radius*cos(az)))
	pipe(pts,width,tint,mat,6)

func span_frame(a: Vector3,b: Vector3) -> Transform3D:
	var along := a.direction_to(b)
	return Transform3D(Basis(along,U,along.cross(U)),(a+b)*.5)

func balustrade(a: Vector3,b: Vector3) -> void:
	t.rail(Town.v2(a),Town.v2(b))
	if t.restoring:return
	var w := a.distance_to(b)
	var f := span_frame(a,b)
	# Square feet and necks flank the turned centre. On the gallery the
	# bronze-coloured cap is much narrower than the painted rail below it.
	part(f,Vector3(0,.866,0),w+.069,.088,.147,MILK,LIME)
	part(f,Vector3(0,.952,0),w+.078,.032,.196,Color("c4b397"),"enamel")
	var count := maxi(2,roundi((w-.532)/.332))
	var far_range := range_end
	range_end=364
	for i in count:
		var x := (w-.488)*((i+.5)/count-.5)
		var pin := f.translated_local(R*x)
		part(pin,Vector3(0,-.139,0),.127,.365,.127,MILK,LIME)
		part(pin,Vector3(0,.18,0),.142,.032,.142,LIMESTONE,LIME)
		lathe(pin,[Vector2(.074,.203),Vector2(.075,.231),Vector2(.054,.259),
			Vector2(.034,.287),Vector2(.032,.316),Vector2(.052,.336),
			Vector2(.081,.369),Vector2(.09,.415),Vector2(.084,.459),Vector2(.061,.492),
			Vector2(.032,.521),Vector2(.036,.559),Vector2(.054,.602),Vector2(.071,.621),
			Vector2(.071,.656)],MILK,LIME,10)
		part(pin,Vector3(0,.651,0),.123,.228,.123,MILK,LIME)
	range_end=far_range

func column(f: Transform3D,h: float) -> void:
	obstacle(f.origin,.276,12)
	if t.restoring:return
	# Smooth shafts enter the paving without a freestanding square plinth.
	lathe(f,[Vector2(.279,-.347),Vector2(.279,.021),Vector2(.275,.059),
		Vector2(.272,.551),Vector2(.267,h*.47),Vector2(.254,h-.208),
		Vector2(.253,h-.161),Vector2(.258,h-.142),Vector2(.276,h-.126),
		Vector2(.283,h-.099),Vector2(.281,h-.087),Vector2(.274,h-.082),
		Vector2(.284,h-.064),Vector2(.297,h-.053),Vector2(.306,h-.016),
		Vector2(.302,h+.026)],MILK,LIME,30)
	ring(f.origin+U*(h-.083),U,.277,.006,Color("cfcac1"),LIME,28,5)

func spot_bracket(f: Transform3D) -> void:
	if t.restoring:return
	var case_ := f.rotated_local(R,.477)
	part(case_,Vector3(0,-.063,0),.186,.127,.056,INK,CAST)
	part(case_,Vector3(0,-.049,.029),.157,.101,.017,Color("c2c1bc"),"lamp")
	for side: int in [-1,1]:
		rod(f*Vector3(.089*side,-.043,.0),f*Vector3(.089*side,.076,-.086),.009,IRON,"enamel",5)
	var points := PackedVector3Array()
	for i in 9:
		var u := float(i)/8.
		points.append(f*Vector3(.062+.582*u,.01+.13*u-.046*sin(PI*u),-.032-.041*u))
	pipe(points,.008,INK,CAST,5)

func white_title(f: Transform3D,radius: float,h: float) -> void:
	# Two arched bars run behind the lettering. The diagonals are visible
	# from the forest and do not cross the front of the word.
	var name := "ЛЕНИНОГОРСК"
	var widths := [.986,.896,.992,.981,.991,1.112,.787,1.112,.839,.971,.947]
	var pitch := deg_to_rad(9.54)
	var mid := h+2.036
	for j: float in [-.478,.487]:
		bow_tube(f,radius-.097,pitch*5.156,mid+j,.023,ALU_CAP)
	for i in name.length():
		var radial := f.rotated_local(U,(i-5)*pitch)
		var tr := radial.translated_local(B*radius)
		letters(name[i],tr.translated_local(U*mid),Vector2(widths[i],1.143),light_red,.131)
		if t.restoring:continue
		if i%2==0:
			var x := -.118 if i%4==0 else .094
			var foot := tr*Vector3(x,h+1.069,-.138)
			var tip := tr*Vector3(x,mid+.499,-.138)
			rod(foot,tip,.023,ALU_CAP,"enamel",7)
			rod(tip-U*.089,foot-tr.basis.z*.349,.014,ALU_CAP,"enamel",6)
			if i in [2,6]:
				part(tr,Vector3(x-.045,mid-.247,-.243),.241,.258,.139,ALU_CAP,"enamel")
				part(tr,Vector3(x-.043,mid-.212,-.316),.191,.191,.02,Color("888985"),"enamel")

func white_wing(f: Transform3D,h: float,side: int) -> void:
	var w := 3.682
	var depth := 4.231
	var across := R*w*side
	var away := -B*depth
	var outer := f.translated_local(across)
	var rear := f.translated_local(away)
	var corner := rear.translated_local(across)
	for tr: Transform3D in [outer,rear,corner]:column(tr,h)
	balustrade(f.origin,outer.origin)
	balustrade(outer.origin,corner.origin)
	# Square fascia with a narrow zinc drip edge. The roof remains open.
	for beam in [f, rear]:
		var transverse: Transform3D = beam.translated_local(across*.5)
		part(transverse,Vector3(0,h,0),w+.84,.835,.889,MILK,LIME)
		part(transverse,Vector3(0,h+.813,0),w+.964,.095,.954,MILK,LIME)
		part(transverse,Vector3(0,h+.891,0),w+1.047,.104,1.045,MILK,LIME)
		part(transverse,Vector3(0,h+.99,0),w+1.136,.069,1.137,ALU_CAP,"enamel")
	for beam in [f,outer]:
		var along: Transform3D = beam.translated_local(away*.5)
		part(along,Vector3(0,h+.002,0),.846,.837,depth-.76,MILK,LIME)
		part(along,Vector3(0,h+.813,0),.962,.083,depth-.803,MILK,LIME)
		part(along,Vector3(0,h+.892,0),1.021,.103,depth-.88,MILK,LIME)
		part(along,Vector3(0,h+.982,0),1.113,.071,depth-.912,ALU_CAP,"enamel")
	# The outer plinth is visible at the city side of the west portico.
	part(f,Vector3(w*.5*side,-1.276,-depth*.5),w+.982,1.148,depth+.969,LIMESTONE,LIME)
	var base := f.translated_local((across+away)*.5)
	part(base,-U*.203,w+1.028,.191,depth+1.038,FOUND,APRON)
	t.add_deck(base,w+1.028,depth+1.038,f.origin.y-.012)
	rect(base.translated_local(B*(depth*.5+.246)),w+.998,.512)
	rect(base.translated_local(R*side*(w*.5+.246)),.507,depth+1.)
	spot_bracket(f.translated_local(Vector3(w*side,h+.126,-depth-.506)).rotated_local(U,PI))
	spot_bracket(f.translated_local(Vector3(w*side,h+.145,.49)))
	t.small_lamp(f*Vector3(1.38*side,4.414,-1.611),.611)

func white() -> void:
	finishes()
	var frame_ := Transform3D(Basis(U,-.168),t.gy(WHITE.x,WHITE.y))
	var middle := frame_.translated_local(B*1.04)
	var r := 8.847
	var h := 5.538
	var prev := middle.origin
	for i in 10:
		var tr := middle.rotated_local(U,PI*(float(i)/9.-.5)).translated_local(B*r)
		column(tr,h)
		if i:balustrade(prev,tr.origin)
		prev=tr.origin
		if i==0 or i==9:
			white_wing(Transform3D(frame_.basis,tr.origin),h,-1 if i==0 else 1)
	curved_profile(middle,r,PI*.5,[
		Vector2(-.437,h+.812),Vector2(-.437,h+.026),Vector2(-.437,h),
		Vector2(-.418,h),Vector2(.398,h),Vector2(.427,h),Vector2(.427,h+.026),
		Vector2(.428,h+.777),Vector2(.429,h+.814),Vector2(.469,h+.821),
		Vector2(.478,h+.832),Vector2(.478,h+.898),Vector2(.489,h+.917),
		Vector2(.512,h+.922),Vector2(.531,h+.954),Vector2(.535,h+1.018),
		Vector2(.517,h+1.036),Vector2(-.518,h+1.036),Vector2(-.53,h+1.02),
		Vector2(-.53,h+.931),Vector2(-.474,h+.906),Vector2(-.474,h+.83),
		Vector2(-.437,h+.812)],84,MILK,LIME)
	curved_profile(middle,r,PI*.5,[Vector2(.561,h+1.021),Vector2(.561,h+1.066),
		Vector2(.537,h+1.071),Vector2(-.559,h+1.071),Vector2(-.559,h+1.026)],
		80,ALU_CAP,"enamel")
	for i in [-1,1]:
		var mount := middle.rotated_local(U,i*1.08)
		spot_bracket(mount.translated_local(Vector3(0,h+.178,r+.468)))
	white_title(middle,r,h)

	white_ledge(middle,r)
	var st := frame_.translated_local(Vector3(-9.817,0.,9.52)).rotated_local(U,-.451)
	st.origin.y = t.world.ground(st.origin.x,st.origin.z)
	# Dressed rose stone with a dark metal tablet set into the lower half.
	commemorative_stone(st)
	var plaque:=st.translated_local(Vector3(-.023,.637,.506))
	part(plaque,-B*.172,.793,.817,.332,Color("744c48"),"stone")
	part(plaque,B*.006,.847,.855,.038,Color("41403e"),"enamel")
	var silver:=Landmarks.metal_mat(Color("cfc9bd"),.169,.59)
	for i in [-1,1]:
		for j in [-1,1]:
			ball(plaque*Vector3(.375*i,.424+.371*j,.056),Vector3.ONE*.0146,ZINC,"steel",7)
	for row in [["Реставрация",.784,.373,.05],["«Белой ротонды»",.697,.579,.071],
				["г. Лениногорск",.605,.324,.039],["Выполнена на средства ПАО «Татнефть»",.539,.77,.038],
				["Генеральный директор",.477,.429,.038],["Н.У. Маганов",.418,.267,.04],
				["НГДУ «Лениногорскнефть»",.348,.589,.041],["Р.С. Нурмухаметов",.291,.383,.039],
				["Подрядная организация",.227,.499,.038],["ООО «СпецРемСтрой»",.169,.467,.039],
				["С.А. Кондратьев",.108,.363,.04],["Август 2017 г.",.047,.287,.041]]:
		letters(row[0],plaque.translated_local(Vector3(0,row[1],.049)),Vector2(row[2],row[3]),silver,.005)
	obstacle(st.origin,.813)

func white_ledge(f: Transform3D,radius: float) -> void:
	# Facing of the raised terrace. The separate lower path touches the
	# uphill side of the stone and returns along the western portico.
	curved_profile(f,radius,PI*.5,[Vector2(.779,-1.34),Vector2(.779,-.23),
		Vector2(.774,-.172),Vector2(.739,-.161)],84,LIMESTONE,LIME)
	curved_profile(f,radius,PI*.5,[Vector2(.76,-.176),Vector2(.827,-.175),
		Vector2(.831,-.158),Vector2(.831,-.05),Vector2(.824,-.025),
		Vector2(.803,-.01),Vector2(.619,-.009),Vector2(.605,-.025),
		Vector2(.604,-.164)],84,Color("b8ad96"),"stone")
	curved_profile(f,radius,PI*.5,[Vector2(.616,-.024),Vector2(.36,-.023),
		Vector2(-1.531,-.046),Vector2(-1.559,-.083),Vector2(-1.559,-.446)],84,FOUND,APRON)
	var n := 46
	var centre := radius-.369
	var edge_strip := PackedVector2Array()
	for i in n+1:edge_strip.append(Town.v2(f*(radial((float(i)/n-.5)*PI)*(radius+.746))))
	for i in n+1:edge_strip.append(Town.v2(f*(radial((.5-float(i)/n)*PI)*(radius-.05))))
	t.block(edge_strip)
	for i in n:
		var az := ((i+.5)/n-.5)*PI
		var point := f.rotated_local(U,az).translated_local(B*centre)
		t.add_deck(point,PI*centre/n+.167,2.337,f.origin.y-.023)
		if t.restoring:continue
		var edge := f.rotated_local(U,az-PI/(2.*n))
		part(edge,Vector3(0,-.165,radius+.817),.013,.152,.036,Color("8b8474"),"stone")

func commemorative_stone(f: Transform3D) -> void:
	# A broken, irregular slab. The cuts in successive layers run obliquely
	# and the tablet sits in a small milled bed, leaving the edges exposed.
	if t.restoring:return
	# A shallow poured apron follows the grass instead of standing on a
	# cylindrical pedestal. Soil reaches close to the back of the rock.
	var centre := f.origin+U*.014
	var rim := PackedVector3Array()
	for i in 33:
		var az := i*TAU/32.
		var q := radial(az)
		var radius := pow(pow(absf(q.x),3.12)+pow(absf(q.z),3.12),-1./3.12)
		var p := f*(q*Vector3(.874,1.,.817)*radius*(1.+.037*sin(az*7.)+.023*cos(az*11.)))
		p.y=t.world.ground(p.x,p.z)+.018
		rim.append(p)
		if i:t.quad("stone",rim[i-1],p,centre,centre,Color("baae92"),Rect2(.0,.0,.216,.975))
	var levels := [
		Vector3(.802,-.31,.012),Vector3(.765,-.049,.011),Vector3(.758,.091,-.019),
		Vector3(.821,.176,.015),Vector3(.767,.273,.022),Vector3(.784,.353,.034),
		Vector3(.734,.436,.004),Vector3(.747,.518,.008),Vector3(.679,.599,-.025),
		Vector3(.715,.663,-.031),Vector3(.671,.784,-.039),Vector3(.683,.872,-.018),
		Vector3(.601,.973,-.046),Vector3(.648,1.083,-.008),Vector3(.625,1.183,-.026),
		Vector3(.563,1.246,-.043),Vector3(.581,1.359,-.023),Vector3(.546,1.433,-.034),
		Vector3(.533,1.526,.007),Vector3(.49,1.625,-.006),Vector3(.453,1.748,.013),
		Vector3(.421,1.793,-.041),Vector3(.39,1.895,-.034),Vector3(.387,1.991,-.052),
		Vector3(.349,2.104,-.041),Vector3(.314,2.137,-.074),Vector3(.224,2.176,-.123),
		Vector3(.21,2.252,-.117),Vector3(.162,2.294,-.149),Vector3(.055,2.342,-.156)]
	var b := batch(RED_STONE,f.origin)
	var first := b.v.size()
	var n := 53
	var rough := FastNoiseLite.new()
	rough.seed=8702
	rough.frequency=3.831
	rough.fractal_octaves=3
	for row in levels.size():
		var cut: Vector3=levels[row]
		var k0 : Vector3=levels[maxi(row-1,0)]
		var k1 : Vector3=levels[mini(row+1,levels.size()-1)]
		var y := cut.y
		cut.x=lerpf(cut.x,(k0.x+k1.x)*.5,.379)
		var amount := smoothstep(.042,.23,cut.x)
		for j in n:
			var a := j*TAU/n+.044*sin(row*2.7+j*.377)
			var x := sin(a)
			var z := cos(a)
			var jitter := rough.get_noise_3d(x*.614,y*.541,z*.639)
			var crack := rough.get_noise_3d(x*1.471,y*2.267,z*1.371)
			var ratio := pow(pow(absf(x),2.59)+pow(absf(z),2.59),-.3861)
			var variation := (.094*jitter+.033*crack+.026*sin(4.*a+1.891*y))*amount
			var r := cut.x*ratio+variation
			var px := x*r+cut.z
			var py := y+(.079*x-.064*z+.027*crack+.035*jitter+.048*sin(y*5.+a))*amount
			var pz := z*r*.923
			if z>0.:
				var outside := maxf(absf(px+.022)-.422,absf(py-1.063)-.434)
				var edge := smoothstep(.001,.08,outside)
				var bed := .491+(.052*jitter-.015+.094*crack)*edge
				pz=minf(pz,bed)
			b.v.append(f*Vector3(px,py,pz))
			b.u.append(Vector2(a,y))
			b.c.append(Color("87504b").lightened(maxf(0.,jitter*.143+crack*.091)))
			if row:
				var k := first+row*n+j
				var next := first+row*n+(j+1)%n
				b.i.append_array([k-n,next,next-n,k-n,k,next])
	for row in levels.size():
		for j in n:
			var k := first+row*n+j
			var prev := first+row*n+(j+n-1)%n
			var next := first+row*n+(j+1)%n
			var along := b.v[next]-b.v[prev]
			var up := b.v[k+n if row<levels.size()-1 else k]-b.v[k-n if row else k]
			var side := f.basis*radial(j*TAU/n)
			var normal := along.cross(up).normalized().lerp(side,.184).normalized()
			b.n.append(normal)
			var tangent := U.cross(normal).normalized()
			b.t.append_array([tangent.x,tangent.y,tangent.z,1.])
			if row==levels.size()-1:
				var tip := f*Vector3(-.157,2.354,0)
				t.quad(RED_STONE,b.v[k],b.v[next],tip,tip,Color("985650"),Rect2(0,0,.032,.073))

const STEP_Y := .223
const STEP_R := 1.197
const TURN := TAU/19.
const RUN := 76
const DECK := 14.14
const MID_STEP := 34
const MID := STEP_Y+(DECK-STEP_Y)*MID_STEP/RUN
const BLACK_RADIUS := 3.714
const PIPE_RADIUS := 3.419
const OFFSET := PI*.125

func radial(a: float) -> Vector3:
	return Vector3(sin(a),0,cos(a))

func black_post(c: Vector3,h: float) -> void:
	obstacle(c,.264)
	if t.restoring:return
	# Wider cylindrical shoes and the two circumferential welds distinguish
	# the eight uprights from the central pipe of the stair.
	var base := c+U*STEP_Y
	var finish := c+U*h
	rod(base,finish,.211,INK,CAST,20,.213,false)
	rod(base-U*.027,base+U*.049,.269,BLACKENED,CAST,20)
	rod(base+U*.044,base+U*1.117,.244,BLACKENED,CAST,20,.235)
	rod(base+U*1.116,base+U*1.402,.233,IRON,CAST,20,.224)
	rod(finish-U*.481,finish,.225,IRON,CAST,20,.23)
	for level: float in [1.124,1.396]:
		ring(base+U*level,U,.23 if level<1.2 else .223,.008,INK,CAST,20,5)
	ring(finish-U*.476,U,.221,.018,BLACKENED,CAST,20,5)

func tread_plate(c: Vector3,a: float) -> void:
	var left := radial(a-TURN*.5)
	var right := radial(a+TURN*.5)
	var v := [c+left*STEP_R,c+right*STEP_R,c+right*.286,c+left*.286]
	var down := U*.052
	var sz := Rect2(0,0,.389,.91)
	t.quad(CHEQUER,v[0],v[1],v[2],v[3],IRON,sz)
	t.quad(CAST,v[1]-down,v[0]-down,v[3]-down,v[2]-down,BLACKENED,sz)
	for i in [0,1,3]:
		var p: Vector3=v[i]
		var q: Vector3=v[(i+1)%4]
		var extent := Rect2(0,0,p.distance_to(q),.052)
		t.quad(CAST,p-down,q-down,q,p,Color("4e5053") if i==0 else INK,extent)

func helix(c: Vector3) -> void:
	# Leave the backs of the steps open. Triangular plates are welded to
	# the central shaft with folded lips and four continuous handrails.
	var anchor := PI*.571
	var stride := (DECK-STEP_Y)/RUN
	rod(c+U*STEP_Y,c+U*(DECK+1.106),.323,INK,CAST,32)
	rod(c+U*(DECK+1.101),c+U*(DECK+1.139),.346,IRON,CAST,32)
	var far_range := range_end
	range_end=242
	var guide := PackedVector3Array()
	var upper := PackedVector3Array()
	for i in RUN+1:
		var az := anchor+TURN*i
		var point := c+U*(STEP_Y+stride*i)
		if i:tread_plate(point,az)
		var pin := point+radial(az)*(STEP_R-.042)
		if i<2 or i>RUN-2 or abs(i-MID_STEP)<2:continue
		if i%2==0:
			rod(pin-U*.034,pin+U*1.032,.018,INK,CAST,6,-1.,false)
			if i:rod(pin-U*.049,pin+U*.025,.026,IRON,CAST,7)
		var bend := point+U*(stride*.5)+radial(az+TURN*.5)*(STEP_R-.042)
		if i<MID_STEP:
			guide.append(pin)
			if i<MID_STEP-2:guide.append(bend)
		else:
			upper.append(pin)
			if i<RUN-2:upper.append(bend)
	for length_: PackedVector3Array in [guide,upper]:
		for level: float in [.249,.523,.779,1.047]:
			var path := PackedVector3Array()
			for p in length_:path.append(p+U*level)
			pipe(path,.026 if level>1. else .015,IRON,CAST,6)
	range_end=far_range

func black_floor(c: Vector3,high: bool) -> void:
	# Annular iron landing with a clear well above the flight. Radial
	# ribs below it catch skylight through the open drum.
	var rr := BLACK_RADIUS if high else 2.013
	var tr := Transform3D(Basis.IDENTITY,c)
	var inner := 1.203
	var n := 76 if high else 57
	lathe(tr,[Vector2(rr,-.066),Vector2(rr,-.021),
		Vector2(rr-.013,-.009),Vector2(rr-.054,0.),
		Vector2(inner+.047,0.),Vector2(inner+.011,-.001),
		Vector2(inner,-.019),Vector2(inner,-.071)],Color("67594a"),CHEQUER,n)
	lathe(tr,[Vector2(inner,-.009),Vector2(inner,-.169),
		Vector2(inner+.037,-.18),Vector2(inner+.052,-.068),
		Vector2(rr-.052,-.068),Vector2(rr-.043,-.181),
		Vector2(rr,-.174),Vector2(rr,-.042)],BLACKENED,CAST,n)
	for k in 19:
		var span := tr.rotated_local(U,k*TURN)
		part(span,Vector3(0,-.183,(rr+inner)*.5),.041,.121,rr-inner-.023,INK,CAST)
		part(span,Vector3(0,-.197,(rr+inner)*.5),.098,.023,rr-inner-.023,IRON,CAST)
		for a: int in [0,1]:
			var r := (1.493+.708*a) if high else 1.579
			if a and not high:continue
			var from := span*Vector3(0,-.143,r)
			var to := span*Vector3(sin(TURN)*r,-.143,cos(TURN)*r)
			rod(from,to,.024,INK,CAST,5,-1.,false)
	if not high:
		for i in 12:
			var p := c+radial(i*TAU/12)*(rr-.046)
			rod(p,p+U*1.116,.019,INK,CAST,7,-1.,false)
		for y: float in [.276,.563,.811,1.103]:
			ring(c+U*y,U,rr-.046,.027 if y>1. else .017,IRON,CAST,56,6)
	else:
		# The top handrail continues around the mouth of the spiral.
		var guard := tr.rotated_local(U,PI*.571+PI)
		for k in 13:
			var az := PI*.817*(k/6.-1.)
			var p := guard*(radial(az)*1.245)
			rod(p-U*.012,p+U*1.022,.017,INK,CAST,6,-1.,false)
		for y: float in [.303,.624,.999]:
			bow_tube(guard,1.245,PI*.817,y,.026 if y>.8 else .017,IRON,CAST)

func flower(f: Transform3D, radius: float) -> void:
	var axis := f.basis.z
	for k in 9:
		var ray := f.rotated_local(B,k*TAU/9.)
		var centre := ray*Vector3(0,radius*.66,0)
		ball(centre,radius*Vector3(.171,.423,.112),IRON,CAST,6,ray.basis)
	rod(f.origin-axis*.018,f.origin+axis*.022,radius*.354,INK,CAST,9,radius*.277)

func black_crown(f: Transform3D) -> void:
	var radius := BLACK_RADIUS-.083
	# Lower fringe of short bars, a flat cast rim and eight arches. The posts
	# align with the columns. The top is open, including the space overhead.
	for y: float in [.084,.383,.481]:
		ring(f.origin+U*y,U,radius,.022 if y<.42 else .027,INK,CAST,96,6)
	lathe(f,[Vector2(radius-.048,.481),Vector2(radius-.048,.408),
			Vector2(radius-.031,.397),Vector2(radius+.032,.397),
			Vector2(radius+.048,.411),Vector2(radius+.048,.458),
			Vector2(radius+.039,.479),Vector2(radius-.048,.481)],INK,CAST,96)
	var old := range_end
	range_end=242
	for k in 8:
		var centre := f.rotated_local(U,k*PI*.25)
		var pin := centre.rotated_local(U,OFFSET).translated_local(B*radius)
		var p := pin.origin
		rod(p+U*.407,p+U*1.193,.047,IRON,CAST,9)
		part(pin,U*.014,.32,.377,.115,INK,BAND)
		ring(p+U*1.181,U,.049,.015,IRON,CAST,10,5)
		rod(p+U*1.177,p+U*1.334,.049,INK,CAST,9,.013)
		ball(p+U*1.34,Vector3.ONE*.021,INK,CAST,7)
		var arch := PackedVector3Array()
		for j in 25:
			var u := (j-12)/12.
			var az := u*OFFSET
			var height_ := 1.012-.254*u*u
			var pos := centre*(radial(az)*radius)
			arch.append(pos+U*height_)
			if absf(u)>.947:continue
			if absf(u)>.112:
				rod(pos+U*.476,pos+U*height_,.009,INK,CAST,5,-1.,false)
			if absf(u)<.865:
				rod(pos+U*.085,pos+U*.391,.011,IRON,CAST,5,-1.,false)
		pipe(arch,.019,INK,CAST,6)
		var front := centre.translated_local(B*(radius+.037))
		ring(front.origin+U*.682,front.basis.z,.173,.013,IRON,CAST,20,5)
		flower(front.translated_local(U*.684),.111)
		flower(front.translated_local(U*.238),.107)
		var arc := PackedVector3Array()
		for m in 17:
			var u := (m-8.)/8.
			var g := centre*(radial(u*.167)*(radius+.023))
			arc.append(g+U*(.357-.211*u*u))
		pipe(arc,.012,IRON,CAST,5)
		for a in [-1,1]:
			var stud := centre.rotated_local(U,a*.247).translated_local(Vector3(0,.659,radius+.013))
			rod(stud.origin-stud.basis.z*.021,stud.origin+stud.basis.z*.018,.047,IRON,CAST,7)
	range_end=old

func black_drum(f: Transform3D) -> void:
	var rr := BLACK_RADIUS
	lathe(f,[Vector2(rr-.079,-.033),Vector2(rr-.079,-1.628),
		Vector2(rr-.076,-1.644),Vector2(rr-.012,-1.644),
		Vector2(rr,-1.633),Vector2(rr,-1.598),
		Vector2(rr,-.146),Vector2(rr,-.082),
		Vector2(rr-.008,-.064),Vector2(rr-.079,-.046)],INK,BAND,96)
	for y: float in [-1.629,-.124,-.031]:
		ring(f.origin+U*y,U,rr,.017,IRON,CAST,96,6)
	for i in 8:
		var tr := f.rotated_local(U,i*PI*.25+OFFSET)
		# Vertical joints interrupt the rolled plate. A radial rib above
		# each column supports the bottom edge of the belt.
		part(tr,Vector3(0,-1.641,rr-.221),.126,1.493,.35,BLACKENED,CAST)
		part(tr,Vector3(0,-1.606,rr),.013,1.441,.007,Color("3e3a39"),BAND)
		rod(tr*Vector3(0,-.183,rr-.467),tr*Vector3(0,-1.573,rr-.117),.044,INK,CAST,6)
	black_crown(f)

func gold_bar(f: Transform3D,a: Vector2,b: Vector2,w: float,offset := .0) -> void:
	var p := (a+b)*.5
	var tr := f.translated_local(Vector3(p.x,p.y,offset)).rotated_local(B,(b-a).angle())
	part(tr,-U*(w*.5),a.distance_to(b),w,.077,LEAF_GOLD,GILT)

func gold_curve(f: Transform3D,c: Vector2,r: Vector2,start: float,end: float,t_: float,n: int) -> void:
	var vv := PackedVector3Array()
	var back := f.basis.z*.078
	for i in n+1:
		var az := lerpf(start,end,float(i)/n)
		var d := Vector2.from_angle(az)
		var out := c+d*r
		var inside := c+d*(r-Vector2.ONE*t_)
		vv.append(f*Vector3(out.x,out.y,.039))
		vv.append(f*Vector3(inside.x,inside.y,.039))
		if i==0:continue
		var a := vv[i*2-2]
		var b := vv[i*2]
		var p := vv[i*2+1]
		var q := vv[i*2-1]
		var uv := Rect2(0,0,a.distance_to(b),t_)
		t.quad(GILT,a,b,p,q,LEAF_GOLD,uv)
		t.quad(GILT,a-back,b-back,b,a,LOW_GOLD,uv)
		t.quad(GILT,p-back,q-back,q,p,LOW_GOLD,uv)
		if end-start<TAU-.01:
			if i==1:t.quad(GILT,q-back,a-back,a,q,LOW_GOLD,uv)
			if i==n:t.quad(GILT,b-back,p-back,p,b,LOW_GOLD,uv)

func gilded_letter(f: Transform3D,ch: String,w: float) -> void:
	var edge := w*.5
	var x := edge-.049
	var h := .243
	match ch:
		"Л":
			for i: int in [-1,1]:
				gold_bar(f,Vector2(i*x,-h+.006),Vector2(i*.013,h-.004),.101)
			gold_bar(f,Vector2(-.054,h-.028),Vector2(.054,h-.028),.064,.001)
		"Е","Г":
			gold_bar(f,Vector2(-x,-h),Vector2(-x,h),.098)
			gold_bar(f,Vector2(-x,h-.046),Vector2(edge,h-.046),.092,.001)
			if ch=="Е":
				gold_bar(f,Vector2(-x,0),Vector2(edge-.064,0),.087,.001)
				gold_bar(f,Vector2(-x,-h+.046),Vector2(edge,-h+.046),.092,.001)
		"И","Н":
			for side in [-1,1]:
				gold_bar(f,Vector2(side*x,-h),Vector2(side*x,h),.098)
			var y := h-.031 if ch=="И" else .0
			gold_bar(f,Vector2(-x,-y),Vector2(x,y),.094,.001)
		"О":
			gold_curve(f,Vector2.ZERO,Vector2(edge,h+.009),0.,TAU,.092,23)
		"Р":
			gold_bar(f,Vector2(-x,-h),Vector2(-x,h),.098)
			gold_bar(f,Vector2(-x,h-.046),Vector2(.05,h-.046),.092,.002)
			gold_bar(f,Vector2(-x,-.039),Vector2(.05,-.039),.091,.002)
			gold_curve(f,Vector2(.048,.079),Vector2(edge-.048,.164),-PI*.5,PI*.5,.092,11)
		"С":
			gold_curve(f,Vector2(.036,0.),Vector2(edge+.036,h+.011),.642,TAU-.642,.096,18)
		"К":
			gold_bar(f,Vector2(-x,-h),Vector2(-x,h),.098)
			gold_bar(f,Vector2(-x,.003),Vector2(-.029,.003),.1,.003)
			for i: int in [-1,1]:gold_bar(f,Vector2(-.057,0),Vector2(x,i*(h-.012)),.097,.002)

func blazon(f: Transform3D) -> void:
	var under := Color("bd8d43")
	part(f,Vector3(0,-.303,-.012),.736,.659,.073,LOW_GOLD,GILT)
	part(f,Vector3(0,-.319,.024),.675,.673,.021,LEAF_GOLD,GILT)
	part(f,Vector3(0,-.326,.024),.302,.023,.024,LOW_GOLD,GILT)
	part(f,Vector3(0,-.217,.041),.704,.018,.023,under,GILT)
	part(f,Vector3(0,.176,.041),.661,.017,.024,under,GILT)
	for i: int in [-1,1]:
		part(f,Vector3(.32*i,-.277,.044),.015,.534,.029,under,GILT)
		var jet := PackedVector3Array()
		for j in 17:
			var u := (j-8.)/8.
			var x := .152*i*(u+1.)
			var y := .129-.187*u*u
			jet.append(f*Vector3(x,y,.067))
		pipe(jet,.014,under,GILT,5)
		var spiral := PackedVector3Array()
		for j in 20:
			var a := PI*(-.31+2.01*j/19.)
			var r := .103-.063*j/19.
			spiral.append(f*Vector3(i*(.148+r*cos(a)),r*sin(a)-.11,.066))
		pipe(spiral,.013,under,GILT,5)
	part(f,Vector3(0,-.198,.038),.047,.204,.039,under,GILT)
	var mat := Landmarks.metal_mat(under,.121,.574)
	letters("ЛЕНИНОГОРСК",f.translated_local(Vector3(0,.27,.059)),Vector2(.655,.093),mat,.012)
	letters("1955",f.translated_local(Vector3(0,-.271,.061)),Vector2(.226,.081),mat,.011)

func drum_caption(f: Transform3D) -> void:
	# Block capitals on the cylinder have a triangular Л, broad circular О
	# and short squared crossbars. Each stroke follows its own radial frame.
	var widths: Array[float]=[.45,.439,.493,.479,.493,.587,.376,.587,.421,.504,.477]
	var name := "ЛЕНИНОГОРСК"
	for j in 3:
		var tr := f.rotated_local(U,j*TAU/3.+OFFSET)
		if not t.restoring:
			var x := -2.943
			for i in widths.size():
				x+=.5*widths[i]
				var glyph := tr.rotated_local(U,x/BLACK_RADIUS)
				glyph = glyph.translated_local(Vector3(0,-.731,BLACK_RADIUS+.024))
				gilded_letter(glyph,name[i],widths[i])
				x+=.5*widths[i]+.058
		var badge := tr.rotated_local(U,PI/3.).translated_local(Vector3(0,-.764,BLACK_RADIUS+.034))
		# The plate to the right of one inscription has lost its relief.
		if j==0:
			part(badge,Vector3(0,-.326,-.023),.717,.686,.047,Color("584339"),BAND)
		else:blazon(badge)

func black() -> void:
	finishes()
	var c := t.gy(BLACK.x,BLACK.y)
	t.lookout=c+U*DECK
	# Two low circular steps are walkable all the way around the supports.
	rod(c-U*.533,c+U*.107,4.291,STONE,"stone",76)
	rod(c+U*.096,c+U*STEP_Y,4.017,GREY_STONE,"stone",76)
	t.add_disc(c+U*.107,4.291)
	t.add_disc(c+U*STEP_Y,4.017)
	for i in 8:
		var az := OFFSET+TAU*i/8.
		black_post(c+radial(az)*PIPE_RADIUS,DECK-.164)
	obstacle(c,1.31)
	var cap := Transform3D(Basis.IDENTITY,t.lookout)
	if not t.restoring:
		helix(c)
		black_floor(c+U*MID,false)
		black_floor(t.lookout,true)
		black_drum(cap)
	drum_caption(cap)
	# Faint diffuse spill under the two landings and the three existing
	# park lamps. No added shadow-casting lights per letter.
	for i in [-1,1]:t.small_lamp(c+Vector3(i*1.471,MID-.452,.522),.208)
	for p in [Vector2(1284,-633),Vector2(1297,-642),Vector2(1293,-628)]:
		t.d.lamps.append([p.x,p.y,.26,false])

const GREY_STONE := Color("928e85")
const WARM := Color("ebe5d7")
