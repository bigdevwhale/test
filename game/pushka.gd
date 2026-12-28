extends "res://game/civic.gd"
## Родник «Пушка» at the foot of the ski hill. Local X runs up the street,
## local Z along the open end of the cast barrel. Match tools/park_west.py.
const CORE:=Color("363941")
const PALE:=Color("eeeae4")
const SEAL:=Color("eab745")
const MOSS:=Color("25573d")
const FOUNDRY:=Color("27252b")
const BOARD:=Color("e5a944")
const POND:=Vector3(-.27,0,3.48)
const CROSSING:=2.758
const DECK:=.073
const DECK_HALF:=3.88
const WATER:=-.136
var walk:=Transform3D(Basis(U,1.908796327),Vector3(-618.70,16.60,-234.49))
var scrolls:=[]
var arches:=[]

func build() -> void:
	paving()
	basin()
	bridge()
	casting_pipe()
	stone()
	gardens()
	benches()
	lanterns()
	t.many(t.shape(_scroll),scrolls,[],91.)
	t.many(t.shape(_arch),arches,[],76.)

func _radial(angle:float,radius:float,h:float) -> Vector3:
	return walk*(POND+Vector3(cos(angle)*radius,h,sin(angle)*radius))

func _band(a:float,b:float,r:float,h:float,outer:float,y:float,col:Color) -> void:
	# Positive winding around XZ. The radial rise also forms the inner
	# lining from below the water to the pavement and the narrow coping.
	var size:=Vector2(absf(b-a)*(r+outer)*.5,Vector2(r-outer,h-y).length())
	t.quad("stone",_radial(a,r,h),_radial(b,r,h),_radial(b,outer,y),_radial(a,outer,y),
			col,Rect2(Vector2.ZERO,size))

func paving() -> void:
	var rand:=RandomNumberGenerator.new()
	rand.seed=86054
	var rings:=[3.278,3.49,3.961,4.432,4.903,5.374,5.845,6.278,6.418]
	if not t.restoring:
		for i in rings.size()-1:
			var r:float=rings[i]
			var n:=roundi(PI*r*3.19)
			var stone_col:=Color("9e8374") if i>0 else Color("c1b6a4")
			var h:=DECK+(.029 if i==0 else .0)
			for j in n:
				var a:float=TAU*(j+.5*(i%2))/n
				var b:=a+TAU/n
				var tone:=stone_col.lerp(Color("bd977e"),rand.randf()*.46)
				tone=tone.lightened(rand.randf_range(-.114,.11))
				if i+2==rings.size():tone=Color("786764")
				_band(a,b,r,h-.009,rings[i+1],h-.009,Color("594a42"))
				_band(a+.004/r,b-.004/r,r+.004,h,rings[i+1]-.004,h,tone)
				if i==0:
					_band(a,b,r-.028,h-.082,r+.004,h,tone)
					_band(b,a,rings[i+1],h-.09,rings[i+1]-.004,h,tone)
				if i+2==rings.size():
					_band(a,b,rings[i+1]-.004,h,rings[i+1],h-.416,tone)
		# Half pavers on alternating rows keep the outer run straight and
		# leave a tread on both sides of the raised beds.
		for j in 10:
			var offset:=.405*float(j%2)
			for i in (10+j%2):
				var u0:=maxf(-4.05,-4.05+i*.81-offset)
				var u1:=minf(4.05,-4.05+(i+1)*.81-offset)
				var z:=-2.482-.535*j
				var tone:=Color("b79680").lerp(Color("8e7064"),rand.randf())
				part(walk,Vector3((u0+u1)*.5,-.328,z),u1-u0-.006,.386,.528,tone,"stone")
		part(walk,Vector3(0,-.416,-4.889),8.101,.463,5.357,Color("584a42"),"stone")
	# The two inaccessible water sectors are split exactly at the sides
	# of the bridge. A paved edge stays walkable around the whole rim.
	var center:=walk*POND
	t.add_disc(center+U*DECK,6.418)
	t.add_deck(walk.translated_local(-B*4.889),8.10,5.35,walk.origin.y+.058)
	for side:int in [-1,1]:
		var inner:=CROSSING-POND.z+side*.813
		var theta:=asin(inner/3.29)
		var arc:=PackedVector2Array()
		for i in 27:
			var angle:=lerpf(theta,side*PI-theta,i/26.)
			arc.append(Town.v2(_radial(angle,3.29,.0)))
		t.block(arc)
	# A couple of steps back from the kerb, the black fence sweeps around
	# the two benches, leaving open gates to the north and south.
	for i in 16:
		var a:=.021+i*(PI-.051)/16.
		var b:=.021+(i+1)*(PI-.051)/16.
		_fence(_radial(a,6.318,DECK),_radial(b,6.318,DECK),false,i==15)

func basin() -> void:
	if not t.restoring:
		for j in 57:
			var a:=TAU*j/57.
			var b:=TAU*(j+1)/57.
			var col:=Color("988472").darkened(.091*sin(17.*a))
			_band(a,b,2.638,-.551,2.974,-.274,col.darkened(.37))
			_band(a,b,2.974,-.274,3.248,.021,col)
			_band(a,b,3.248,.021,3.299,.094,col.lightened(.11))
		rod(walk*(POND-U*.626),walk*(POND-U*.542),2.667,Color("61584a"),"stone",64)
		# Two courses of warm granite under the cast iron.
		part(walk,Vector3(0,-.477,-.866),.773,1.211,2.136,Color("bead99"),"stone")
		part(walk,Vector3(0,.728,-.861),.849,.105,2.239,MARBLE,"stone")
		for i:float in [-1.,1.]:
			part(walk,Vector3(0,.814,-.82+.503*i),.397,.222,.122,FOUNDRY,"steel")
			part(walk,Vector3(0,.819,-.82+.503*i),.515,.041,.197,ZINC,"steel")
	rect(walk.translated_local(-B*.834),.895,2.287)
	var water:=ShaderMaterial.new()
	water.shader=preload("res://game/sh/park_west_pool.gdshader")
	t.world.feed(water)
	water.set_shader_parameter("ripples",t.world.tex.noise_n)
	t.mats.pw_pool=water
	var plane:=PlaneMesh.new()
	plane.size=Vector2(6.56,6.56)
	var liquid:=t.put(plane,walk.translated_local(POND+U*WATER),water)
	liquid.visibility_range_end=121.
	liquid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nozzle:=walk*Vector3(0,1.128,1.21)
	var impact:=walk*Vector3(0,WATER,1.611)
	var jet:=preload("res://game/jet.gd")
	# Continuous, lit stream with a fine spray. The material bends each
	# ring to the physical trajectory and narrows it with increasing speed.
	var core:=CylinderMesh.new()
	core.height=1.
	core.radial_segments=12
	core.rings=53
	core.cap_top=false
	core.cap_bottom=false
	var jet_mat:=ShaderMaterial.new()
	jet_mat.shader=preload("res://game/sh/park_west_jet.gdshader")
	var current:=t.put(core,Transform3D(walk.basis,nozzle),jet_mat)
	current.custom_aabb=AABB(Vector3(-.05,-1.34,-.05),Vector3(.1,1.42,.55))
	current.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	current.visibility_range_end=108.
	jet.add(t,nozzle,impact,.316,Color("bdd9e2"),false,.033,23)
	for i in 7:
		var r:=Vector3(.108*sin(i*TAU/7.),.0,.121*cos(i*TAU/7.))
		jet.add(t,impact,impact+r,.036,CHALK,false,.042,12)

func _rise(x:float) -> float:
	var u:=(x-POND.x)/DECK_HALF
	return .114+.132*maxf(.0,1.-u*u)

func bridge() -> void:
	var left:=POND.x-DECK_HALF
	var right:=POND.x+DECK_HALF
	var k:=DECK_HALF*2./51.
	for i in 51:
		var x:=left+k*(i+.5)
		var y:=_rise(x)
		var at:=walk.translated_local(Vector3(x,y,CROSSING))
		part(at,-U*.064,k-.004,.064,1.697,BOARD.darkened(.032+.052*sin(11.*x)),"planks")
		t.add_deck(at,k+.009,1.694,at.origin.y)
		for s:float in [-1.,1.]:
			rod(at.origin+at.basis.z*.635*s,at.origin+at.basis.z*.635*s+U*.004,.009,
					FOUNDRY,"steel",6)
	for i:float in [-1.,1.]:
		var z:=CROSSING+.807*i
		# The central opening on the barrel side is just wide enough to
		# reach the water. Rail ends return towards the jet on both sides.
		var marks:=[left,-2.324,-.762,.762,2.239,right]
		for j in marks.size()-1:
			var a:float=marks[j]
			var b:float=marks[j+1]
			var p:=walk*Vector3(a,_rise(a),z)
			var q:=walk*Vector3(b,_rise(b),z)
			var beam:=_axis(p,q)
			part(beam,-U*.204,p.distance_to(q)+.014,.146,.097,FOUNDRY,"steel")
			if i>0. or j!=2:_fence(p,q,true,j==4 or (i<0. and j==1))
			if i<0. and j==2:
				for x:float in [a,b]:
					var start:=walk*Vector3(x,_rise(x),z)
					var tip:=walk*Vector3(x,_rise(x),1.126)
					_fence(start,tip,true,true)
					rod(tip-U*.11,start-U*.097,.031,CORE,"steel",7)
		# Lower corner braces, visible in the reflection.
		for x in [left+.41,right-.41]:
			var anchor:=walk*Vector3(x,-.203,z)
			rod(anchor,anchor+U*.393,.053,FOUNDRY,"steel",8)
	for i in 5:
		var x:=left+(right-left)*(i+.5)/5.
		part(walk,Vector3(x,_rise(x)-.163,CROSSING),.096,.088,1.661,CORE,"steel")

func _axis(p:Vector3,q:Vector3) -> Transform3D:
	var along:=p.direction_to(q)
	var normal:=along.cross(U).normalized()
	return Transform3D(Basis(along,normal.cross(along),normal),(p+q)*.5)

func _fence(p:Vector3,q:Vector3,high:bool,last:bool) -> void:
	var f:=_axis(p,q)
	# Posts stay plumb even where the deck pitches at either end.
	f.basis.y=U
	var width:=p.distance_to(q)
	var rise:=1.048 if high else .926
	var n:=maxi(1,roundi(width/.338))
	var k:=width/n
	if not high:
		var arch:=f.scaled_local(Vector3(width,1.,1.))
		arches.append(arch)
	for pt:Vector3 in ([p,q] if last else [p]):
		part(Transform3D(Basis.IDENTITY,pt),-U*.174,.043,rise+.229,.043,CORE,"steel")
		if not high:ball(pt+U*(rise+.072),Vector3.ONE*.044,CORE,"enamel",9)
	for i in n:
		var frame_:=f.translated_local(R*((i+.5)*k-width*.5))
		scrolls.append(frame_.scaled_local(Vector3(k/.334,rise/1.048,1.)))
	for y in [.082,.617,.993 if high else .969]:
		part(f,U*y*rise/1.048,width+.008,.035,.038,CORE,"enamel")
	t.rail(Town.v2(p),Town.v2(q))

func _scroll() -> void:
	# Interlaced lower ellipses and a pair of opposed S curls. Shared as
	# one small mesh along the bridge and around the far side of the pond.
	var line:=PackedVector3Array()
	for i in 23:
		var a:=i*TAU/22.
		line.append(Vector3(.207*cos(a),.366+.256*sin(a),.005*sin(a*2.)))
	pipe(line,.011,FOUNDRY,"enamel",6)
	for side:float in [-1.,1.]:
		line.clear()
		line.append(Vector3(.164*side,1.008,0))
		line.append(Vector3(.106*side,.934,0))
		line.append(Vector3(.041*side,.898,0))
		line.append(Vector3(.0,.844,0))
		for i in 21:
			var phi:=PI+.2741*i
			var rad:=.094-.00257*i
			line.append(Vector3(side*(.091+rad*cos(phi)),.786+rad*sin(phi),0))
		pipe(line,.011,FOUNDRY,"enamel",6)
	rod(Vector3(0,.633,0),Vector3(0,.847,0),.011,FOUNDRY,"steel",6)
	rod(Vector3(0,.787,-.018),Vector3(0,.787,.018),.02,FOUNDRY,"steel",7)

func _arch() -> void:
	var line:=PackedVector3Array()
	for i in 23:
		var u:=float(i)/22.-.5
		line.append(Vector3(u,.857+.169*cos(u*PI),.0))
	pipe(line,.016,FOUNDRY,"enamel",6)

func casting_pipe() -> void:
	if t.restoring:return
	var f:=walk.translated_local(U*1.16)
	var axis:=f.basis.z
	var barrel:=f.rotated_local(R,PI*.5)
	var profile:=PackedVector2Array([Vector2(.024,-1.999),Vector2(.126,-1.978),
			Vector2(.227,-1.914),Vector2(.276,-1.822),Vector2(.287,-1.686),
			Vector2(.302,-1.635),Vector2(.297,-1.572),Vector2(.28,-1.532),
			Vector2(.273,-1.474),Vector2(.25,-.667),Vector2(.235,-.491),
			Vector2(.178,.573),Vector2(.182,.741),Vector2(.209,1.112),
			Vector2(.196,1.18),Vector2(.17,1.219),Vector2(.126,1.232),
			Vector2(.104,1.219),Vector2(.103,.963)])
	lathe(barrel,profile,CORE,"enamel",42)
	rod(f.origin+axis*.954,f.origin+axis*.985,.108,Color("0d0e0e"),"enamel",24)
	ball(f.origin-axis*2.031,Vector3.ONE*.065,SEAL,"enamel",12)
	for k in [-1,1]:
		rod(f*Vector3(.151*k,0,-.644),f*Vector3(.393*k,0,-.644),.076,SEAL,"enamel",14)
		ball(f*Vector3(.375*k,0,-.644),Vector3.ONE*.081,GOLD,"enamel",10)
	for pair in [[-1.639,.31],[-1.533,.29],[-.724,.268],[-.569,.263],[.903,.207],[1.106,.215]]:
		ring(f.origin+axis*pair[0],axis,pair[1],.018,SEAL,"enamel",33,7)
	# Open circles in the narrow muzzle band, not a solid yellow ring.
	for i in 9:
		var line:=PackedVector3Array()
		for j in 23:
			var a:=TAU*j/22.
			var z:=1.004+.081*sin(a)
			var r:=.207+(z-1.004)*.072
			var phi:=i*TAU/9.+.319*cos(a)
			line.append(f*Vector3(sin(phi)*r,cos(phi)*r,z))
		pipe(line,.011,SEAL,"enamel",6)
	# Flat gilded strips on the two rear collars. Each third strip
	# unfolds into two symmetrical gilded tendrils.
	for band in [[-1.528,-1.207,.286,.274],[-.724,-.569,.269,.258]]:
		var n:=21
		for i in n:
			var phi:=i*TAU/n
			var p:=f*Vector3(sin(phi)*band[2],cos(phi)*band[2],band[0])
			var q:=f*Vector3(sin(phi)*band[3],cos(phi)*band[3],band[1])
			rod(p,q,.012,SEAL,"enamel",6)
			if i%3==0:
				var span:=.41 if band[1]>-1. else .338
				var z0:float=band[1]
				var r0:float=band[3]
				var fall:=.071 if z0> -1. else .033
				var tip:=f*Vector3(sin(phi)*(r0-fall*span),cos(phi)*(r0-fall*span),z0+span)
				rod(q,tip,.008,SEAL,"enamel",6)
				ball(tip,Vector3.ONE*.016,SEAL,"enamel",8)
				for s:float in [-1.,1.]:
					for turn in 2:
						var curl:=PackedVector3Array()
						var scale:=1. if turn==0 else .51
						for j in 22:
							var a:=float(j)/21.
							var radius:=scale*(.134-.106*a)
							var phase:=a*5.87
							var t0:=z0+span*(.321+.355*turn)-radius*cos(phase)
							var theta:float=phi+s*scale*(.182+.164*(1.-a)*sin(phase))
							var r:=r0-fall*(t0-z0)
							curl.append(f*Vector3(sin(theta)*r,cos(theta)*r,t0))
						pipe(curl,.008,SEAL,"enamel",5)
		ring(f.origin+axis*band[1],axis,band[3],.013,SEAL,"enamel",40,6)

func stone() -> void:
	var f:=walk.translated_local(Vector3(1.524,.022,-5.856)).rotated_local(U,PI-.131)
	part(f,-U*.131,1.733,.554,.813,MARBLE,"stone")
	part(f,U*.416,1.78,.094,.871,PALE,"stone")
	# The granite face rises on the left. A flat milled pocket receives
	# the dark nameplate. The back is left as roughly split stone.
	monolith(f,[[.492,.735,-.018],[.581,.787,-.012],[.763,.801,-.018],
			[1.063,.852,-.016],[1.257,.761,-.067],[1.38,.65,-.14],
			[1.49,.367,-.339],[1.545,.22,-.399],[1.563,.16,-.431]],
			PALE,.526,92124,.263)
	rect(f,1.73,.821)
	var plate:=f.translated_local(Vector3(-.096,.638,.265))
	part(plate,Vector3.ZERO,1.012,.667,.055,DARK,"enamel")
	for i:float in [-1.,1.]:
		part(plate,Vector3(.472*i,.036,.056),.006,.595,.006,LIGHT_GOLD,"steel")
		part(plate,Vector3(0,.334+.3*i,.056),.944,.004,.006,LIGHT_GOLD,"steel")
		for j in [-1.,1.]:
			ball(plate*Vector3(.447*i,.334+.28*j,.06),Vector3.ONE*.011,GOLD,"enamel",7)
	var rows:=["Родник обустроен силами","ОАО «Татнефть» в память",
		"Анатолия Ивановича Щеповских","председателя",
		"Лениногорского Горисполкома,","министра экологии РТ.",
		"С уважением и благодарностью"]
	for i in rows.size():
		var text_:String=rows[i]
		var w:=minf(.865,text_.length()*(.024 if i==6 else .032))
		var font_sz:=.04 if i==6 else .053
		var place:=plate.translated_local(Vector3(.092 if i==6 else .0,.566-.075*i,.064))
		letters(text_,place,w,font_sz,LIGHT_GOLD,.005)

const LIGHT_GOLD:=Color("e2be86")

func gardens() -> void:
	var shrubs:=[]
	for side:int in [-1,1]:
		var f:=walk.translated_local(Vector3(1.776*side,0,-4.681))
		part(f,-U*.316,3.257,.417,4.114,Color("483a2d"),"stone")
		for k in 4:
			var edge:=f.rotated_local(U,k*PI*.5)
			var length_:=3.222 if k%2==0 else 4.079
			var d:=2.04 if k%2==0 else 1.612
			for i in 9:
				part(edge,Vector3(0,.119+.025*i,d),length_,.014,.011,MOSS,"enamel")
			for i in 7:
				part(edge,Vector3(length_*(i/6.-.5),.09,d),.023,.272,.024,MOSS,"enamel")
		rect(f,3.22,4.079)
		for i in 5:
			var m:=f.translated_local(Vector3((i-2)*.582,.097,1.489))
			shrubs.append(m.rotated_local(U,i*1.257).scaled_local(Vector3.ONE*(.401+.052*sin(i*7.))))
		if side<0:
			for i in 4:
				var m:=f.translated_local(Vector3((i-1.5)*.686,.099,-1.158))
				shrubs.append(m.scaled_local(Vector3(.553,.361,.583)))
	t.many(t.hedge,shrubs,[],111.)

func _bench(f:Transform3D) -> void:
	for s:float in [-1.,1.]:
		var m:=f.translated_local(R*.657*s)
		part(m,-U*.047,.377,.433,.435,Color("aa907a"),"stone")
		part(m,U*.375,.405,.047,.467,Color("594b40"),"steel")
		for i in 2:
			var p:=m.origin+m.basis.z*.176*(i*2-1)
			rod(p+U*.477,p+U*.482,.011,FOUNDRY,"steel",7)
	for i in 4:
		part(f,Vector3(0,.422,(i-1.5)*.114),1.893,.055,.107,BOARD.darkened(i*.019),"wood")

func benches() -> void:
	for row:Dictionary in t.d.spots:
		if row.name=="Родник Пушка":
			row.custom=true
			var y:=walk.origin.y+DECK
			var f:=Transform3D(Basis(U,atan2(row.dx,row.dz)),Vector3(row.x,y,row.z))
			_bench(f)
	for a in [1.32,2.218]:
		var f:=Transform3D(Basis(U,1.908796327-a-PI*.5),_radial(a,5.86,DECK))
		_bench(f)
		t.d.benches.append({name="",x=f.origin.x,z=f.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,
				view=0,custom=true})

func lanterns() -> void:
	# Two pendant lanterns on a steel wire brace over the little footbridge.
	var f:=walk.translated_local(B*1.104)
	for s:float in [-1.,1.]:
		var foot:=f*Vector3(3.553*s-.27,0,0)
		rod(foot-U*.473,foot+U*4.596,.043,FOUNDRY,"steel",10)
		rod(foot+U*2.886,f*Vector3(2.18*s-.27,4.215,0),.018,FOUNDRY,"steel",6)
		obstacle(foot,.069,6)
		var lamp:=f*Vector3(.648*s-.27,4.163,0)
		rod(lamp-U*.188,lamp+U*.117,.019,CORE,"steel",7)
		rod(lamp-U*.21,lamp-U*.121,.159,FOUNDRY,"steel",12,.077)
		rod(lamp-U*.45,lamp-U*.21,.119,CHALK,"lamp",12,.126)
		rod(lamp-U*.488,lamp-U*.45,.084,FOUNDRY,"steel",12,.136)
		t.small_lamp(lamp-U*.581,.953)
	rod(f*Vector3(-3.917,4.218,0),f*Vector3(3.358,4.218,0),.037,FOUNDRY,"steel",8)
