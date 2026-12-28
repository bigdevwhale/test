extends Node3D
## Cork fishing rod, reel, line guides and a two-piece float. All actions
## happen in world space, including the cast and the return to water.
const Parts=preload("res://game/leisure/props.gd")
const Fish=preload("res://game/leisure/pond_fish.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const METAL:=Color("83878a")
const COAL:=Color("24282a")
const BRASS:=Color("ca9551")
const TIP:=Vector3(.0,.008,-2.36)
const NIL:=Vector3.ZERO
# The fabric is a step lighter than the coal grip, so the fingers read on it.
const GLOVE:=Color("444d51")
const THREAD:=Color("68736f")
const HAND:=Vector3(.035,.004,.058)
var handle:=Node3D.new()
var spool:=Node3D.new()
var bobber:=Node3D.new()
var catch_view:=Node3D.new()
var palm:=Node3D.new()
var tail:=Node3D.new()
var line:=ImmediateMesh.new()
var silhouette:MeshInstance3D
var species:=-1
var depth:=.055
var net:=Parts.new()
static var hand:Mesh

# Shape the hand once with the script, so the first cast does not stall.
static func _static_init()->void:
	var k:=Parts.new()
	grasp(k)
	var holder:=Node3D.new()
	hand=k.node(holder,"Hand").mesh
	holder.free()

func build()->void:
	if handle.get_parent():return
	name="Fishing"
	add_child(handle)
	add_child(bobber)
	handle.add_child(spool)
	add_child(catch_view)
	catch_view.add_child(tail)
	add_child(palm)
	cradle()
	palm.hide()
	rod()
	float_mesh()
	silhouette=MeshInstance3D.new()
	add_child(silhouette)
	var finish:=StandardMaterial3D.new()
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.albedo_color=Color("98a5a1")
	finish.roughness=.663
	finish.metallic=.14
	silhouette.mesh=line
	silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	silhouette.material_override=finish
	bobber.hide()
	catch_view.hide()

func rod()->void:
	var k:=net
	var cork:=Color("af7947")
	for j in 17:
		var r:=.018+.002*cos(j*.34)
		k.band(B*(.342-j*.026),B,r,.027,cork.lightened(.053*sin(j*47.)),.0,.791,17)
	k.band(B*.364,B,.022,.03,COAL,.08,.725)
	k.band(B*.038,B,.0196,.25,COAL,.35,.393)
	for z in [-.081,.162]:
		k.band(B*z,B,.021,.012,BRASS,.61,.326)
	k.tube(-B*.095,TIP,.0148,COAL,.44,.309,17,.00294)
	for j in 6:
		var at:=Vector3(0.,-.001,-.236-.396*j)
		k.band(at,B,.0159-j*.0021,.031,METAL,.707,.305,15)
		for edge in [-.021,.021]:k.band(at+B*edge,B,.0152-j*.0021,.007,BRASS,.69,.32,13)
		var hole:=at-U*(.036-j*.004)
		k.loop(hole,B,.0154-j*.002,.00194,METAL,.794,.283,14,5)
		k.tube(at,hole+U*(.015-j*.002),.0029,METAL,.672,.29,6)
		k.tube(hole+B*.008+U*.013,at+B*.031,.00167,METAL,.65,.3,5)
	k.loop(TIP-U*.007,B,.005,.00153,METAL,.69,.28,10,5)
	k.tube(-B*.017,-U*.083,.0087,METAL,.54,.343,9)
	var pivot:=-U*.091
	k.ellipsoid(pivot,Vector3(.039,.039,.045),COAL,.47,.424)
	k.band(pivot-B*.047,B,.033,.052,METAL,.61,.327,17)
	k.band(pivot-B*.048,B,.036,.034,Color("c9c5a5"),.08,.621,20)
	for side:int in [-1,1]:
		k.band(pivot-B*.047+B*side*.021,B,.041,.009,BRASS,.74,.305,18)
	k.curve([pivot+R*.038,pivot+R*.051-B*.081,pivot-U*.029-B*.115,
			pivot-R*.051-B*.079,pivot-R*.04],.0024,METAL,.68,.236)
	k.node(handle,"Rod")
	spool.position=pivot
	k.tube(NIL,-R*.052,.0064,METAL,.69,.31)
	k.tube(-R*.052,-R*.057+U*.048,.0049,COAL,.57,.324)
	k.band(-R*.072+U*.048,R,.011,.035,COAL,.037,.723)
	k.node(spool,"Crank")
	var cuff:=MeshInstance3D.new()
	cuff.name="Cuff"
	cuff.mesh=hand
	cuff.material_override=k.mat
	handle.add_child(cuff)

# Right hand: palm against the right side of the grip, fingers underneath,
# thumb along the blank. The wrist trails beside the butt.
static func palm_skin(q:Vector3)->float:
	var d:=Parts.egg(q,Vector3(.037,.002,.055),Vector3(.0215,.034,.045))
	d=Parts.melt(d,Parts.egg(q,Vector3(.042,.002,.098),Vector3(.0215,.027,.036)),.026)
	d=Parts.melt(d,Parts.egg(q,Vector3(.024,.026,.07),Vector3(.0165,.0155,.031)),.018)
	for j in 4:
		d=Parts.melt(d,Parts.egg(q,Vector3(.0365,-.0165+absf(j-1.2)*.002,.003+.0212*j),Vector3(.0125,.0165,.0115)),.012)
	return d

static func on_palm(y:float,z:float)->Vector3:
	# Point of the back of the hand seen from the right.
	var x:=.062
	for i in 6:x-=palm_skin(Vector3(x,y,z))*.95
	return Vector3(x,y,z)

static func grasp(k:Parts)->void:
	k.blob(HAND,Basis.IDENTITY,func(q:Vector3)->float:return palm_skin(q+HAND),.042,GLOVE,.86,34,22)
	for j in 4:
		var z:=.002+.0212*j
		var r:=.0102 if j<3 else .0091
		var reach:float=[-196.,-207.,-203.,-190.][j]
		var path:=[]
		for i in 19:
			var t:=i/18.
			var az:=deg_to_rad(lerpf(-24.,reach,t))
			var far:=lerpf(.0385,.0194+r,smoothstep(.0,.3,t))
			path.append(Vector3(cos(az)*far,sin(az)*far,z-.003*sin(PI*t)))
		k.curve(path,r,GLOVE.darkened(.08),.0,.87,16)
		k.ellipsoid(path[-1],Vector3.ONE*r,GLOVE.darkened(.08),.0,.87,Basis.IDENTITY,16,10)
		for i in [6,12]:
			k.loop(path[i],(path[i+1]-path[i-1]).normalized(),r*.99,.0007,GLOVE.darkened(.34),.0,.86,20,5)
		# Side seam of the finger, on the outer curve.
		var seam:=[]
		for i in range(2,15):seam.append(path[i]+Vector3(path[i].x,path[i].y,0.).normalized()*r)
		k.curve(seam,.0006,THREAD.darkened(.2),.0,.8,5)
	var line_:=[Vector3(.026,.025,.078),Vector3(.0195,.0335,.058),Vector3(.0105,.0345,.036),
		Vector3(.003,.033,.015),Vector3(-.002,.0315,-.004)]
	var thumb:=[]
	for i in 17:
		var i0:=mini(floori(i*.25),3)
		thumb.append((line_[i0] as Vector3).cubic_interpolate(line_[i0+1],line_[maxi(0,i0-1)],line_[mini(4,i0+2)],i*.25-i0))
	k.curve(thumb,.0119,GLOVE.darkened(.03),.0,.87,18)
	for i in [0,16]:k.ellipsoid(thumb[i],Vector3.ONE*.0119,GLOVE.darkened(.03),.0,.87,Basis.IDENTITY,18,10)
	k.loop(thumb[9],(thumb[10]-thumb[8]).normalized(),.0118,.0007,GLOVE.darkened(.34),.0,.86,22,5)
	k.curve(thumb.slice(2).map(func(q:Vector3)->Vector3:return q+U*.0119),.00065,THREAD,.0,.8,5)
	for j in 3:
		var stitch:=[]
		for i in 6:stitch.append(on_palm(lerpf(-.012,.004+j*.004,i*.2),lerpf(.0135+.0212*j,.05+.009*j,i*.2)))
		k.curve(stitch,.0007,THREAD.darkened(.2),.0,.8,5)
	# Wrist, a short knit cuff and the jacket falling away to the elbow.
	var wrist:=Vector3(.05,-.005,.137)
	var elbow:=Vector3(.112,-.226,.497)
	var lead:=(elbow-wrist).normalized()
	hose(k,[Vector3(.043,.002,.1),Vector3(.047,.0,.12),wrist,wrist+lead*.014],[.0235,.0262,.0265,.0268],GLOVE,0)
	k.loop(wrist+lead*.004,lead,.0268,.0012,GLOVE.darkened(.34),.0,.85,32,6)
	hose(k,[wrist+lead*.004,wrist+lead*.012,wrist+lead*.03,wrist+lead*.05,wrist+lead*.075],[.0265,.0288,.0291,.0293,.0293],Color("38464a"),46)
	k.loop(wrist+lead*.021,lead,.0291,.0008,Color("3d6f69"),.0,.84,40,5,2.)
	k.sleeve(elbow,wrist+lead*.05,[Vector2(-.2,.07),Vector2(.1,.067),Vector2(.36,.061),Vector2(.6,.054),
		Vector2(.8,.046),Vector2(.92,.0405),Vector2(.975,.0365),Vector2(1.,.0305)],Color("455458"),.0,.838,32)

# A tube of changing radius. Ribs run along it like a knitted cuff.
static func hose(k:Parts,points:Array,radii:Array,col:Color,ribs:int)->void:
	var start:=k.p.size()
	var sides:=maxi(24,ribs*3)
	for j in points.size():
		var axis:Vector3=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		var x:=U.cross(axis).normalized()
		var z:=x.cross(axis)
		for i in sides:
			var az:=TAU*i/sides
			var wave:=cos(az*ribs) if ribs>0 else 0.
			var d:=x*cos(az)+z*sin(az)
			var turn:=(z*cos(az)-x*sin(az))*(sin(az*ribs)*.55 if ribs>0 else 0.)
			k.append(points[j]+d*(radii[j]+wave*.0005),(d+turn).normalized(),col.darkened(.14-.14*wave) if ribs>0 else col,Vector2(.88,0.))
			if j==0:continue
			var a:=start+j*sides+i
			var b:=start+j*sides+(i+1)%sides
			k.face(a-sides,a,b,b-sides)

func float_mesh()->void:
	var k:=net
	k.ellipsoid(NIL,Vector3(.029,.059,.029),Color("c4381c"),.0,.326)
	k.band(U*.012,U,.0287,.016,Color("ffde8e"),.02,.37)
	k.band(U*.068,U,.0079,.107,Color("f7ddb3"),.02,.34)
	k.band(U*.099,U,.0092,.058,Color("e9401e"),.0,.33)
	k.band(U*.131,U,.0094,.024,Color("ffee82"),.02,.37)
	k.band(-U*.063,U,.006,.076,Color("38382a"))
	k.node(bobber,"Quill")

# A short-bodied freshwater fish. Local head +X, fins trail towards -X.
func catch_kind(id:int)->void:
	if species==id:return
	species=id
	for item:Node in catch_view.get_children():
		if item!=tail:item.free()
	for item:Node in tail.get_children():item.free()
	Fish.new().setup(catch_view,tail,species)
	depth=Fish.DEPTH[species]

func filament(eye:Vector3,start:Vector3,last:Vector3,sag:float)->void:
	var head:=to_local(start)
	var end:=to_local(last)
	var view:=to_local(eye)
	var right:=(end-head).cross(view-head).normalized()
	if right.is_zero_approx():right=R
	line.clear_surfaces()
	if head.distance_to(end)<.021:return
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 21:
		var u:=i*.05
		var point:=head.lerp(end,u)-U*(sag*4.*u*(1.-u))
		var w:=maxf(.00041,point.distance_to(view)*.000318)
		line.surface_set_normal(U)
		line.surface_add_vertex(point+right*w)
		line.surface_set_normal(U)
		line.surface_add_vertex(point-right*w)
	line.surface_end()

func aim(eye:Vector3,yaw:float,pitch:float,tug:float,reel:float)->Vector3:
	var h:=Basis(U,yaw)
	# Keep the wrist below eye level on high piers and banks.
	var t:=Transform3D(h*Basis(R,pitch+tug*.846),eye+h*Vector3(.279,-.364+tug*.118,-.496))
	handle.global_transform=t
	spool.rotation.x=reel
	return t*TIP

func float_at(p:Vector3,angle:float,tilt:float)->void:
	bobber.show()
	bobber.global_transform=Transform3D(Basis(U,angle)*Basis(R,tilt),p)

func wriggle(p:Vector3,yaw:float,phase:float,size_:float)->void:
	catch_view.show()
	var body:=Basis(U,yaw+sin(phase)*.067)*Basis(B,cos(.73*phase)*.039)*Basis(R,.078*sin(.62*phase))
	catch_view.global_transform=Transform3D(body.scaled(Vector3.ONE*size_),p)
	tail.rotation.y=sin(phase-.73)*.411

func cradle()->void:
	# The palm is the seating plane for the belly. Keep the glove full
	# sized for small specimens. Flex the thumb around the near side.
	var k:=net
	var glove:=Color("394042")
	var edge:=Color("222c30")
	var strip:=Color("6d7773")
	var sleeve:=Color("566462")
	var elbow:=Vector3(-.278,-.281,.456)
	var wrist:=Vector3(-.089,-.026,.061)
	var across:=(wrist-elbow).normalized()
	var seam:=across.cross(U).normalized()
	var cuff:=elbow.lerp(wrist,.826)
	k.sleeve(elbow,wrist,[Vector2(-.18,.073),Vector2(.07,.068),Vector2(.43,.066),
		Vector2(.566,.057),Vector2(.583,.061),Vector2(.66,.062),Vector2(.68,.054),
		Vector2(.726,.059),Vector2(.799,.057),Vector2(.817,.049),Vector2(.853,.037),
		Vector2(1.,.029)],sleeve,.0,.879,21)
	k.curve([elbow+seam*.067,cuff+seam*.053],.0023,Color("3b504e"),.0,.831)
	k.tube(cuff+across*.001,cuff+across*.056,.054,glove,.01,.867,24,.045)
	for j in 18:
		k.band(cuff+across*(.006+j*.00273),across,.0541-j*.000434,.00184,edge.lightened(.111),.0,.887,24)
	k.tube(wrist-across*.036,wrist+across*.021,.039,glove,.0,.83,19,.035)
	k.ellipsoid(Vector3(-.044,-.029,.025),Vector3(.059,.025,.048),glove,.015,.779,Basis(U,-.034),22,14)
	k.ellipsoid(Vector3(-.003,-.02,.007),Vector3(.042,.023,.048),glove,.0,.8,Basis(U,.29),19,11)
	# Tapered fingers, slightly spread and cupped upwards.
	for i in 4:
		var y:=.002-absf(i-1.6)*.003
		var z:=.036-i*.021
		var d:=.084-absf(i-1.08)*.012
		var r:=.0108-i*.00047
		var a:=Vector3(.002,-.021,z)
		var b:=Vector3(.026,-.013,z-.008)
		var c:=Vector3(d*.773,y,z-.017)
		var g:=Vector3(d,.022,z-.03)
		for p:Vector3 in [b,c,g]:k.ellipsoid(p,Vector3.ONE*r,glove,.0,.732,Basis.IDENTITY,10,7)
		k.tube(a,b,r*1.1,glove,.0,.745,12,r)
		k.tube(b,c,r,glove,.0,.752,12,r)
		k.tube(c,g,r,edge,.0,.777,12,r*.958)
		k.curve([a+B*r,b+B*r,c+B*r],r*.116,strip,.0,.866,5)
	var thumb:=[Vector3(-.058,-.026,.044),Vector3(-.046,-.002,.054),Vector3(-.026,.023,.052),
		Vector3(.004,.04,.046),Vector3(.016,.043,.039)]
	k.ellipsoid(thumb[0],Vector3(.038,.03,.021),glove,.0,.731)
	k.ellipsoid(thumb[1],Vector3(.023,.025,.019),glove,.0,.791)
	for j in range(1,thumb.size()):
		var h:=.0165-j*.00095
		k.tube(thumb[j-1],thumb[j],h+.0017,glove,.0,.767,14,h)
		k.ellipsoid(thumb[j],Vector3.ONE*h,edge if j==4 else glove,.0,.767)
	k.curve([thumb[1]+B*.019,thumb[2]+B*.014,thumb[3]+B*.013],.0011,strip,.02,.768,6)
	k.node(palm,"Left glove")

func support(point:Vector3,yaw:float,rise:float,depth:float)->void:
	palm.visible=rise>.001
	if not palm.visible:return
	var pull:=1.-rise
	var h:=Basis(U,yaw)
	var place:=point+h*Vector3(-.21*pull,-depth-.336*pull,-.015+.25*pull)
	palm.global_transform=Transform3D(h*Basis(B,-.73*pull),place)

func mouth()->Vector3:
	return catch_view.global_transform*Vector3(.147,.006,.0)
