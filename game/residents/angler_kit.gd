extends Node3D
## Reuse the player's cork handle, reel, guides, float and three local fish.
## Meshes are shared. Each neighbour has their own crank, leader and water.
const Parts=preload("res://game/leisure/props.gd")
const Pole=preload("res://game/leisure/rod.gd")
const Fish=preload("res://game/leisure/pond_fish.gd")
const Cast=preload("res://game/residents/angler_cast.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const ZINC:=Color("b8bcb4")
const RUBBER:=Color("272c2a")
const PAINT:=[Color("52716c"),Color("7d774b"),Color("3c6171"),Color("87534c")]
var stock:Node3D
var seen:=false
var rod:MeshInstance3D
var crank:MeshInstance3D
var far:MeshInstance3D
var bobber:MeshInstance3D
var case_:MeshInstance3D
var folded:MeshInstance3D
var fish:Node3D
var tail:Node3D
var species:=-1
var water:MeshInstance3D
var line:=ImmediateMesh.new()
var filament:=MeshInstance3D.new()
var tip:=Vector3.ZERO
var mouth:=Vector3.ZERO
var bait:=Vector3.ZERO

static func inventory()->Node3D:
	var shelf:=Node3D.new()
	shelf.name="Fishing gear"
	shelf.hide()
	var pole:=Pole.new()
	# Build only the parts that travel with a third-person rig.
	pole.add_child(pole.handle)
	pole.add_child(pole.bobber)
	pole.handle.add_child(pole.spool)
	pole.add_child(pole.catch_view)
	pole.catch_view.add_child(pole.tail)
	pole.add_child(pole.palm)
	pole.rod()
	pole.float_mesh()
	var shaft:=pole.handle.get_node("Rod") as MeshInstance3D
	var bend:=ShaderMaterial.new()
	bend.shader=preload("res://game/sh/angler_carbon.gdshader")
	splice_blank(shaft,bend)
	shaft.reparent(shelf,false)
	pole.spool.get_node("Crank").reparent(shelf,false)
	pole.bobber.get_node("Quill").reparent(shelf,false)
	pole.free()
	var k:=Parts.new(bend)
	blank(k,6,.019,.008)
	k.tube(B*.169,-B*.104,.027,Color("946445"),.0,.77,7)
	k.tube(-U*.095-B*.107,-U*.095+B*.025,.058,RUBBER,.12,.58,7)
	k.node(shelf,"Distant rod")
	# The distant mesh keeps the silhouette and footprint without the hardware.
	k=Parts.new()
	k.box(U*.119,Vector3(.34,.235,.247),Color("555a46"))
	k.box(U*.227,Vector3(.358,.046,.255),RUBBER)
	k.node(shelf,"Distant creel")
	for id in PAINT.size():gear(k,shelf,id)
	var patch:=MeshInstance3D.new()
	patch.name="Ripples"
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*1.8
	var wet:=ShaderMaterial.new()
	wet.shader=preload("res://game/sh/angler_water.gdshader")
	wet.render_priority=3
	patch.mesh=plane
	patch.material_override=wet
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shelf.add_child(patch)
	for id in Fish.DEPTH.size():
		var body:=Node3D.new()
		body.name="Catch%d"%id
		shelf.add_child(body)
		var fluke:=Node3D.new()
		fluke.name="Tailfin"
		body.add_child(fluke)
		Fish.new().setup(body,fluke,id)
	return shelf

static func blank(k:Parts,sides:int,radius:float,end:float)->void:
	var segments:=14 if sides>=10 else 7
	for i in segments:
		var s:=float(i)/segments
		var t:=float(i+1)/segments
		k.tube((-B*.095).lerp(Pole.TIP,s),(-B*.095).lerp(Pole.TIP,t),
			lerpf(radius,end,s),Pole.COAL,.44,.309,sides,lerpf(radius,end,t),false)

static func splice_blank(shaft:MeshInstance3D,bend:ShaderMaterial)->void:
	# The original straight rod has one long tapered tube. Replace just that
	# span with short rings, so shaft and guides bend together under load.
	var a:=shaft.mesh.surface_get_arrays(0)
	var k:=Parts.new(bend)
	k.p=a[Mesh.ARRAY_VERTEX]
	k.tex=a[Mesh.ARRAY_TEX_UV]
	# Short, tucked butt behind the hand, clear of the coat in the idle pose.
	for i in k.p.size():
		# Keep the cork behind the black foregrip.
		if k.p[i].z<.166 and absf(k.tex[i].x-.791)<.001:
			k.p[i].x*=.923
			k.p[i].y*=.923
		if k.p[i].z>.102:k.p[i].z=.102+(k.p[i].z-.102)*.248
	k.n=a[Mesh.ARRAY_NORMAL]
	k.c=a[Mesh.ARRAY_COLOR]
	var triangles:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	for i in range(0,triangles.size(),3):
		var x:=triangles[i]
		var y:=triangles[i+1]
		var z:=triangles[i+2]
		if maxf(absf(k.p[x].z-k.p[y].z),absf(k.p[x].z-k.p[z].z))>1.8:continue
		k.ix.append(x)
		k.ix.append(y)
		k.ix.append(z)
	blank(k,16,.0148,.00294)
	var mesh:=k.node(shaft,"Segmented")
	shaft.mesh=mesh.mesh
	shaft.material_override=bend
	mesh.free()

static func gear(k:Parts,shelf:Node3D,id:int)->void:
	# Ribbed tackle case or enamel bait bucket, with a folded steel bail.
	var paint:Color=PAINT[id]
	if id%2==0:
		k.box(U*.111,Vector3(.346,.211,.242),paint,.066,.739)
		k.box(U*.224,Vector3(.356,.055,.254),paint.lightened(.113),.068,.491)
		k.box(U*.199,Vector3(.359,.011,.259),RUBBER,.0,.773)
		for s:int in [-1,1]:
			for j in 7:
				k.box(Vector3((j-3)*.045,.102,.121*s),Vector3(.012,.153,.008),paint.lightened(.056))
			k.box(Vector3(s*.105,.195,.133),Vector3(.038,.063,.012),RUBBER)
			k.box(Vector3(s*.105,.187,.142),Vector3(.024,.031,.009),ZINC,.763,.303)
			k.box(Vector3(s*.096,.256,.0),Vector3(.032,.015,.033),RUBBER)
			k.box(Vector3(s*.096,.256,-.043),Vector3(.018,.014,.089),RUBBER)
			k.band(Vector3(s*.11,.195,-.131),R,.009,.057,ZINC,.691,.413,9)
		k.band(Vector3(.0,.262,-.082),R,.014,.203,RUBBER,.0,.755,11)
		for x in 3:
			k.box(Vector3((x-1)*.063,.254,.059),Vector3(.057,.009,.068),paint.lightened(.15))
	else:
		k.tube(U*.004,U*.258,.111,paint,.14,.486,29,.141,false)
		k.tube(U*.258,U*.011,.136,paint.darkened(.17),.094,.517,29,.108,false)
		k.band(U*.109,U,.121,.009,Color("30504d"),.215,.123,28)
		k.loop(U*.256,U,.14,.007,ZINC,.71,.345,31,8)
		k.loop(U*.012,U,.11,.005,RUBBER,.05,.69,31,7)
		var bail:=[]
		for j in 19:
			var a:=PI*j/18.
			bail.append(Vector3(.148*cos(a),.219-.046*sin(a),.149*sin(a)))
		k.curve(bail,.0032,ZINC,.71,.292)
		k.band(U*.173+B*.146,R,.008,.103,RUBBER)
		k.band(U*.152,U,.124,.006,Color("28443b"),.101,.102,28)
		k.loop(U*.154,U,.122,.0026,Color("5a7672"),.108,.228,28,5)
		for s:int in [-1,1]:k.band(R*s*.141+U*.217,R,.012,.023,ZINC,.63,.424,11)
	# Vacuum flask behind the case, with a dark base, steel shoulder and cup.
	var at:=Vector3(.054,.0,-.196)
	k.band(at+U*.141,U,.049,.276,paint.darkened(.43),.126,.598,16)
	k.band(at+U*.014,U,.05,.021,RUBBER,.05,.74,16)
	k.tube(at+U*.252,at+U*.284,.049,ZINC,.79,.263,16,.039)
	k.band(at+U*.301,U,.041,.046,ZINC,.75,.273,16)
	k.band(at+U*.277,U,.041,.006,RUBBER,.08,.652,16)
	k.node(shelf,"Tackle%d"%id)

func copy_part(label:String)->MeshInstance3D:
	var node:=stock.get_node(label).duplicate(0) as MeshInstance3D
	add_child(node)
	return node

func setup(library:Node3D,trip:Cast)->void:
	stock=library
	name="Fishing"
	rod=copy_part("Rod")
	crank=copy_part("Crank")
	far=copy_part("Distant rod")
	bobber=copy_part("Quill")
	for detail:MeshInstance3D in [crank,bobber]:detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water=copy_part("Ripples")
	case_=copy_part("Tackle%d"%(floori(trip.seed*6.)%4))
	folded=copy_part("Distant creel")
	case_.position=trip.bag
	case_.rotation.y=atan2(trip.side.x,trip.side.z)+PI*.5+.336*sin(trip.seed)
	folded.transform=case_.transform
	var nylon:=StandardMaterial3D.new()
	nylon.cull_mode=BaseMaterial3D.CULL_DISABLED
	nylon.albedo_color=Color("929c94")
	nylon.roughness=.612
	nylon.metallic=.119
	filament.mesh=line
	filament.material_override=nylon
	filament.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(filament)

func fish_mesh(id:int)->void:
	if species==id:return
	species=id
	if fish:fish.free()
	var title:="Catch%d"%id
	fish=stock.get_node(title).duplicate(0) as Node3D
	tail=fish.get_node("Tailfin")
	for part:MeshInstance3D in fish.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fish)


func fish_pose(trip:Cast,person:Transform3D,scale_:float)->void:
	var spook:=trip.age*20.8
	var nod:=sin(spook)
	var forward:=person.basis.z.normalized()
	var hand:=person.origin+person.basis.orthonormalized()*Vector3(.16,1.185,.438)*scale_
	var perch:Vector3=hand+U*(Fish.DEPTH[trip.species]*trip.size-.009)
	var waterline:=trip.hole-U*.092
	# Lift head first, clear the rail, then settle the belly onto the palm.
	var cradle:=smoothstep(.648,.975,trip.lift)
	var middle:Vector3=trip.hole+U*(perch.y-trip.hole.y+.42)-forward*.787
	var rise:=smoothstep(.0,.681,trip.lift)
	var at:=waterline.lerp(middle,rise)
	at=at.lerp(perch,cradle)
	var how:=trip.toss
	if how>.0:
		# On a tall platform the release must still carry over the rail.
		var arc:=maxf(.96,person.origin.y+1.394-lerpf(perch.y,waterline.y,.47))
		at=perch.lerp(waterline,how)+U*(4.*how*(1.-how)*arc)
	var restless:=1.-.73*cradle+.52*how
	at+=U*(.011*nod*restless)
	var yaw:=sin(spook*.517)*.25*restless-.071
	var lean:=lerpf(1.11,.041,cradle)-.88*how+.09*nod*restless
	var roll:=.198*sin(spook*.7)*restless
	var frame:Basis=person.basis.orthonormalized()*Basis(U,yaw)*Basis(B,lean)*Basis(R,roll)
	fish.transform=Transform3D(frame.scaled(Vector3.ONE*trip.size),at)
	tail.rotation.y=sin(spook-.61)*.382*restless
	mouth=fish.transform*Vector3(.147,.006,.0)

func strand(eye:Vector3,start:Vector3,end:Vector3,sag:float,n:int)->void:
	var right:=(end-start).cross(eye-start).normalized()
	if right.is_zero_approx():right=R
	if start.distance_squared_to(end)<.000003:return
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n+1:
		var u:=float(i)/n
		var point:=start.lerp(end,u)-U*(sag*4.*u*(1.-u))
		var w:=maxf(.00041,point.distance_to(eye)*.000264)
		line.surface_set_normal(U)
		line.surface_add_vertex(point+right*w)
		line.surface_set_normal(U)
		line.surface_add_vertex(point-right*w)
	line.surface_end()

func apply(trip:Cast,person:Transform3D,grip:Transform3D,style:Dictionary,eye:Vector3,d:float)->void:
	# Player's rod points along -Z. NPCs face +Z with +X on the left.
	var mount:=grip.translated_local(B*.055).rotated_local(U,PI)
	var close:=d<22.*22.
	rod.visible=close
	crank.visible=close
	far.visible=not close
	case_.visible=close
	folded.visible=not close and d<64.*64.
	var shown:=rod if close else far
	shown.transform=mount
	shown.set_instance_shader_parameter("tension",trip.bend)
	if close:
		crank.transform=mount.translated_local(-U*.091).rotated_local(R,-trip.reel)
	bobber.visible=d<42.*42.
	filament.visible=close
	var landed:=trip.lift>.01 and trip.toss<1. and d<38.*38.
	if landed:fish_mesh(trip.species)
	if fish:fish.visible=landed
	water.visible=d<47.*47. and (trip.frosty or trip.disturbance>.004)
	if water.visible:
		water.position=(trip.hole if trip.frosty else trip.ripple)+U*.013
		water.set_instance_shader_parameter("spread",trip.spread)
		water.set_instance_shader_parameter("strength",trip.disturbance)
		water.set_instance_shader_parameter("ice",1. if trip.frosty else .0)
	if not bobber.visible:return
	tip=mount*(Pole.TIP-U*trip.bend+B*(.294*trip.bend*trip.bend))
	if landed:fish_pose(trip,person,grip.basis.y.length())
	var idle:=tip-U*(.714+.046*sin(trip.age*2.186))+trip.side*(.092*sin(trip.age*1.578))
	var flight:=trip.launch
	bait=idle.lerp(trip.water+U*trip.bob,flight)
	bait+=U*(flight*(1.-flight)*(.82 if trip.frosty else 3.75))
	var attach:=.0
	if landed:
		var u:=smoothstep(.0,.21,trip.lift)
		bait=bait.lerp(mouth.lerp(tip,.197),u)
		bait=bait.lerp(idle,smoothstep(.0,.22,trip.toss))
		attach=u*(1.-smoothstep(.0,.08,trip.toss))
	bobber.transform=Transform3D(Basis(U,atan2(person.basis.z.x,person.basis.z.z))*Basis(R,trip.tilt).scaled(Vector3.ONE*.746),bait)
	if close:
		var sag:=.017+.082*flight*(1.-attach)
		line.clear_surfaces()
		strand(eye,tip,bait,sag,16)
		if attach>.08:strand(eye,bait,bait.lerp(mouth,attach),.008,4)
		elif flight<.985:strand(eye,bait,bait-U*.219,.0,1)
		if d<42.:
			strand(eye,mount*Vector3(0.,-.091,-.08),mount*Vector3(0.,-.037,-.236),.0,1)
			guides(eye,mount,trip.bend)

func guides(eye:Vector3,mount:Transform3D,bend:float)->void:
	var width:=(mount.origin-tip).cross(eye-tip).normalized()*.00033
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 7:
		var q:=Vector3(.0,-.037+j*.004,-.236-j*.396)
		var u:=(-q.z-.095)/2.265
		q.y-=bend*u*u
		q.z+=.294*bend*bend*u*u*u
		var p:=mount*q if j<6 else tip
		line.surface_set_normal(U)
		line.surface_add_vertex(p+width)
		line.surface_set_normal(U)
		line.surface_add_vertex(p-width)
	line.surface_end()

