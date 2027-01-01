extends "res://game/civic.gd"
## Родник «Пушка» at the foot of the ski hill. Local X runs up the street,
## local Z along the open end of the cast barrel. Match tools/park_west.py.
const CORE:=Color("363941")
const PALE:=Color("eeeae4")
const SEAL:=Color("eab745")
const MOSS:=Color("25573d")
const FOUNDRY:=Color("27252b")
const BOARD:=Color("b8783f")
const POND:=Vector3(-.27,0,3.48)
const CROSSING:=2.758
const DECK:=.073
const DECK_HALF:=3.88
const WATER:=-.136
var walk:=Transform3D(Basis(U,1.908796327),Vector3(-618.70,16.60,-234.49))
var scrolls:=[]
var arches:=[]

# Coatings are installed on both live and cached builds. Only the vertex
# batches are saved with the city. All sampler maps already exist in the town.
func _surface(shader:Shader)->ShaderMaterial:
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("site",walk.affine_inverse())
	finish.set_shader_parameter("noise_tex",t.world.tex.noise_tex)
	finish.set_shader_parameter("aggregate",t.world.tex.aggregate)
	return finish

func _finishes()->void:
	var mill:=_surface(preload("res://game/sh/spring_metal.gdshader"))
	t.mats.pw_rail=mill
	var cast:=mill.duplicate() as ShaderMaterial
	cast.set_shader_parameter("barrel",true)
	t.mats.pw_iron=cast
	var oak:=_surface(preload("res://game/sh/spring_timber.gdshader"))
	oak.set_shader_parameter("fibres",preload("res://tex/rough_wood_d.jpg"))
	oak.set_shader_parameter("grain_map",preload("res://tex/rough_wood_n.jpg"))
	oak.set_shader_parameter("varnish",preload("res://tex/rough_wood_r.jpg"))
	t.mats.pw_deck=oak
	var seat:=oak.duplicate() as ShaderMaterial
	seat.set_shader_parameter("across",false)
	t.mats.pw_bench=seat
	var slab:=_surface(preload("res://game/sh/spring_stone.gdshader"))
	slab.set_shader_parameter("mineral",preload("res://tex/coast_sand_01_d.jpg"))
	slab.set_shader_parameter("stone_normal",preload("res://tex/coast_sand_01_n.jpg"))
	t.mats.pw_stone=slab
	var plinth:=slab.duplicate() as ShaderMaterial
	plinth.set_shader_parameter("honed",true)
	t.mats.pw_granite=plinth

func _clamps(f:Transform3D)->void:
	# Two feet with their retaining nuts. The base is deep enough to touch
	# the flat stone even if the radius changes along the casting.
	for z:float in [-1.323,-.317]:
		var shoe:=f.translated_local(B*z)
		part(shoe,U*.832,.647,.028,.226,ZINC,"pw_rail")
		part(shoe,U*.861,.602,.015,.182,CORE,"pw_rail")
		for side:float in [-1.,1.]:
			var bolt:=shoe*Vector3(.269*side,.873,.0)
			rod(bolt,bolt+U*.008,.032,ZINC,"pw_rail",16)
			rod(bolt+U*.008,bolt+U*.03,.024,CORE,"pw_rail",6)
			rod(bolt+U*.03,bolt+U*.037,.011,ZINC,"pw_rail",10)
			rod(shoe*Vector3(.194*side,.853,0),shoe*Vector3(.143*side,1.072,0),.044,CORE,"pw_rail",12)

func _outlet(f:Transform3D)->void:
	var tr:=f.translated_local(-U*.032)
	var axis:=tr.basis.z
	# A hollow supply pipe fits inside the barrel. The last ring is under
	# the edge of the flowing water so the jet never hangs in the air.
	var p:=tr.origin
	rod(p+axis*.968,p+axis*1.014,.066,CORE,"pw_iron",24,.052)
	var tip:=tr.rotated_local(R,PI*.5)
	var lip:=PackedVector2Array([Vector2(.046,1.01),Vector2(.039,1.067),
		Vector2(.034,1.083),Vector2(.034,1.189),Vector2(.036,1.194),
		Vector2(.036,1.202),Vector2(.033,1.211),Vector2(.028,1.212),
		Vector2(.026,1.21),Vector2(.026,1.059)])
	lathe(tip,lip,Color("798582"),"pw_iron",32)
	ring(p+axis*1.093,axis,.037,.0054,BRASS,"pw_iron",26,8)
	rod(p+axis*1.074,p+axis*1.083,.0261,Color("090d0d"),"pw_iron",23)

func _screw(at:Transform3D,d:float)->void:
	var p:=at.translated_local(B*d).rotated_local(U,sin(at.origin.z*128.)*2.)
	var v:=p.origin
	rod(v-U*.001,v+U*.001,.0134,Color("503c2f"),"pw_rail",12)
	rod(v,v+U*.0033,.0108,Color("74746c"),"pw_rail",12,.0087)
	for a:float in [.0,PI*.5]:
		part(p.rotated_local(U,a),U*.0033,.012,.00062,.0025,DARK,"pw_rail")

func _post(p:Vector3,rise:float,straight:bool)->void:
	var frame_:=Transform3D(walk.basis,p)
	part(frame_,-U*.174,.043,rise+.229,.043,CORE,"pw_rail")
	# The flat saddle and cap have different dimensions from the post.
	part(frame_,U*.003,.093,.014,.089,FOUNDRY,"pw_rail")
	part(frame_,U*.017,.066,.049,.066,CORE,"pw_rail")
	part(frame_,U*.063,.078,.014,.078,FOUNDRY,"pw_rail")
	part(frame_,U*(rise+.019),.061,.012,.061,CORE,"pw_rail")
	part(frame_,U*(rise+.049),.062,.014,.062,Color("495054"),"pw_rail")
	if straight:
		var cap:=frame_.translated_local(U*(rise+.063))
		part(cap,Vector3.ZERO,.05,.009,.05,CORE,"pw_rail")
	else:ball(p+U*(rise+.084),Vector3.ONE*.044,CORE,"pw_rail",14)

func build() -> void:
	_finishes()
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
	t.quad("pw_stone",_radial(a,r,h),_radial(b,r,h),_radial(b,outer,y),_radial(a,outer,y),
			col,Rect2(Vector2.ZERO,size))

func paving() -> void:
	var rand:=RandomNumberGenerator.new()
	rand.seed=86054
	var rings:=[3.278,3.49,3.961,4.432,4.903,5.374,5.845,6.278,6.418]
	if not t.restoring:
		for i in rings.size()-1:
			var r:float=rings[i]
			var n:=roundi(PI*r*3.19)
			var stone_col:=Color("8f786c") if i>0 else Color("ad9e89")
			var h:=DECK+(.029 if i==0 else .0)
			for j in n:
				var a:float=TAU*(j+.5*(i%2))/n
				var b:=a+TAU/n
				var tone:=stone_col.lerp(Color("b18c74"),rand.randf()*.46)
				tone=tone.lightened(rand.randf_range(-.114,.11))
				if i+2==rings.size():tone=Color("786764")
				_band(a,b,r,h-.004,rings[i+1],h-.004,Color("594a42"))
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
				part(walk,Vector3((u0+u1)*.5,-.328,z),u1-u0-.006,.386,.528,tone,"pw_stone")
		part(walk,Vector3(0,-.416,-4.889),8.101,.463,5.357,Color("584a42"),"pw_stone")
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
		rod(walk*(POND-U*.626),walk*(POND-U*.542),2.667,Color("61584a"),"pw_stone",64)
		# Two courses of warm granite under the cast iron.
		part(walk,Vector3(0,-.477,-.866),.773,1.211,2.136,Color("a09181"),"pw_granite")
		part(walk,Vector3(0,.728,-.861),.849,.105,2.239,MARBLE,"pw_granite")
		for i:float in [-1.,1.]:
			part(walk,Vector3(0,.814,-.82+.503*i),.397,.222,.122,FOUNDRY,"pw_rail")
			part(walk,Vector3(0,.819,-.82+.503*i),.515,.041,.197,ZINC,"pw_rail")
	rect(walk.translated_local(-B*.834),.895,2.287)
	preload("res://game/nature/spring_water.gd").install(t,walk,POND,WATER)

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
		part(at,-U*.064,k-.004,.064,1.697,BOARD.lerp(Color("ca9864"),.35+.32*sin(11.*x)+.18*sin(16.2*x)),"pw_deck")
		t.add_deck(at,k+.009,1.694,at.origin.y)
		for s:float in [-1.,1.]:
			_screw(at,.635*s)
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
			part(beam,-U*.204,p.distance_to(q)+.014,.146,.097,FOUNDRY,"pw_rail")
			if i>0. or j!=2:_fence(p,q,true,j==4 or (i<0. and j==1))
			if i<0. and j==2:
				for x:float in [a,b]:
					var start:=walk*Vector3(x,_rise(x),z)
					var tip:=walk*Vector3(x,_rise(x),1.126)
					_fence(start,tip,true,true)
					rod(tip-U*.11,start-U*.097,.031,CORE,"pw_rail",7)
		# Lower corner braces, visible in the reflection.
		for x in [left+.41,right-.41]:
			var anchor:=walk*Vector3(x,-.203,z)
			rod(anchor,anchor+U*.393,.053,FOUNDRY,"pw_rail",8)
	for i in 5:
		var x:=left+(right-left)*(i+.5)/5.
		part(walk,Vector3(x,_rise(x)-.163,CROSSING),.096,.088,1.661,CORE,"pw_rail")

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
		_post(pt,rise,high)
	for i in n:
		var frame_:=f.translated_local(R*((i+.5)*k-width*.5))
		scrolls.append(frame_.scaled_local(Vector3(k/.334,rise/1.048,1.)))
	for y in [.082,.617,.993 if high else .969]:
		part(f,U*y*rise/1.048,width+.008,.035,.038,CORE,"pw_rail")
	t.rail(Town.v2(p),Town.v2(q))

func _scroll() -> void:
	# Interlaced lower ellipses and a pair of opposed S curls. Shared as
	# one small mesh along the bridge and around the far side of the pond.
	var line:=PackedVector3Array()
	for i in 23:
		var a:=i*TAU/22.
		line.append(Vector3(.207*cos(a),.366+.256*sin(a),.005*sin(a*2.)))
	pipe(line,.011,FOUNDRY,"pw_rail",6)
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
		pipe(line,.011,FOUNDRY,"pw_rail",6)
	rod(Vector3(0,.633,0),Vector3(0,.847,0),.011,FOUNDRY,"pw_rail",6)
	rod(Vector3(0,.787,-.018),Vector3(0,.787,.018),.02,FOUNDRY,"pw_rail",7)

func _arch() -> void:
	var line:=PackedVector3Array()
	for i in 23:
		var u:=float(i)/22.-.5
		line.append(Vector3(u,.857+.169*cos(u*PI),.0))
	pipe(line,.016,FOUNDRY,"pw_rail",6)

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
	lathe(barrel,profile,CORE,"pw_iron",80)
	rod(f.origin+axis*.954,f.origin+axis*.985,.108,Color("0d0e0e"),"pw_iron",24)
	ball(f.origin-axis*2.031,Vector3.ONE*.065,SEAL,"pw_iron",12)
	for k in [-1,1]:
		rod(f*Vector3(.151*k,0,-.644),f*Vector3(.393*k,0,-.644),.076,SEAL,"pw_iron",14)
		ball(f*Vector3(.375*k,0,-.644),Vector3.ONE*.081,GOLD,"pw_iron",10)
	for pair in [[-1.639,.31],[-1.533,.29],[-.724,.258],[-.569,.249],[.903,.198],[1.106,.215]]:
		ring(f.origin+axis*pair[0],axis,pair[1],.018,SEAL,"pw_iron",58,12)
	_clamps(walk)
	_outlet(f)
	# Nine open circles cast into the lip.
	for i in 9:
		var line:=PackedVector3Array()
		for j in 23:
			var a:=TAU*j/22.
			var z:=1.004+.081*sin(a)
			var r:=.205+(z-1.004)*.072
			var phi:=i*TAU/9.+.319*cos(a)
			line.append(f*Vector3(sin(phi)*r,cos(phi)*r,z))
		pipe(line,.011,SEAL,"pw_iron",9)
	# Flat gilded strips on the two rear collars. Each third strip
	# unfolds into two symmetrical gilded tendrils.
	for band in [[-1.528,-1.207,.284,.272],[-.724,-.569,.256,.247]]:
		var n:=21
		for i in n:
			var phi:=i*TAU/n
			var p:=f*Vector3(sin(phi)*band[2],cos(phi)*band[2],band[0])
			var q:=f*Vector3(sin(phi)*band[3],cos(phi)*band[3],band[1])
			rod(p,q,.012,SEAL,"pw_iron",6)
			if i%3==0:
				var span:=.41 if band[1]>-1. else .338
				var z0:float=band[1]
				var r0:float=band[3]
				var fall:=.056 if z0> -1. else .029
				var tip:=f*Vector3(sin(phi)*(r0-fall*span),cos(phi)*(r0-fall*span),z0+span)
				rod(q,tip,.008,SEAL,"pw_iron",6)
				ball(tip,Vector3.ONE*.016,SEAL,"pw_iron",8)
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
						pipe(curl,.008,SEAL,"pw_iron",5)
		ring(f.origin+axis*band[1],axis,band[3],.013,SEAL,"pw_iron",40,6)

func stone() -> void:
	var f:=walk.translated_local(Vector3(1.524,.022,-5.856)).rotated_local(U,PI-.131)
	part(f,-U*.131,1.733,.554,.813,MARBLE,"pw_stone")
	part(f,U*.416,1.78,.094,.871,PALE,"pw_stone")
	# The granite face rises on the left. A flat milled pocket receives
	# the dark nameplate. The back is left as roughly split stone.
	monolith(f,[[.492,.735,-.018],[.581,.787,-.012],[.763,.801,-.018],
			[1.063,.852,-.016],[1.257,.761,-.067],[1.38,.65,-.14],
			[1.49,.367,-.339],[1.545,.22,-.399],[1.563,.16,-.431]],
			PALE,.526,92124,.263)
	rect(f,1.73,.821)
	var plate:=f.translated_local(Vector3(-.096,.638,.265))
	part(plate,Vector3.ZERO,1.012,.667,.055,DARK,"pw_rail")
	for i:float in [-1.,1.]:
		part(plate,Vector3(.472*i,.036,.056),.006,.595,.006,LIGHT_GOLD,"pw_rail")
		part(plate,Vector3(0,.334+.3*i,.056),.944,.004,.006,LIGHT_GOLD,"pw_rail")
		for j in [-1.,1.]:
			ball(plate*Vector3(.447*i,.334+.28*j,.06),Vector3.ONE*.011,GOLD,"pw_rail",7)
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
		part(f,-U*.316,3.257,.417,4.114,Color("483a2d"),"pw_stone")
		for k in 4:
			var edge:=f.rotated_local(U,k*PI*.5)
			var length_:=3.222 if k%2==0 else 4.079
			var d:=2.04 if k%2==0 else 1.612
			for i in 9:
				part(edge,Vector3(0,.119+.025*i,d),length_,.014,.011,MOSS,"pw_rail")
			for i in 7:
				part(edge,Vector3(length_*(i/6.-.5),.09,d),.023,.272,.024,MOSS,"pw_rail")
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
		part(m,-U*.047,.377,.433,.435,Color("aa907a"),"pw_stone")
		part(m,U*.375,.405,.047,.467,Color("594b40"),"pw_rail")
		for i in 2:
			var p:=m.origin+m.basis.z*.176*(i*2-1)
			rod(p+U*.477,p+U*.482,.011,FOUNDRY,"pw_rail",7)
	for i in 4:
		part(f,Vector3(0,.422,(i-1.5)*.114),1.893,.055,.107,BOARD.darkened(i*.019),"pw_bench")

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
		rod(foot-U*.473,foot+U*4.596,.043,FOUNDRY,"pw_rail",10)
		rod(foot+U*2.886,f*Vector3(2.18*s-.27,4.215,0),.018,FOUNDRY,"pw_rail",6)
		obstacle(foot,.069,6)
		var lamp:=f*Vector3(.648*s-.27,4.163,0)
		rod(lamp-U*.188,lamp+U*.117,.019,CORE,"pw_rail",7)
		rod(lamp-U*.21,lamp-U*.121,.159,FOUNDRY,"pw_rail",12,.077)
		rod(lamp-U*.45,lamp-U*.21,.119,CHALK,"lamp",12,.126)
		rod(lamp-U*.488,lamp-U*.45,.084,FOUNDRY,"pw_rail",12,.136)
		t.small_lamp(lamp-U*.581,.953)
	rod(f*Vector3(-3.917,4.218,0),f*Vector3(3.358,4.218,0),.037,FOUNDRY,"pw_rail",8)
