extends TextureRect
## The stereo recorder has an independent camera so it never clips into
## a bridge rail or a branch. All dimensions below are in metres.
const Reader=preload("res://game/moving_mesh.gd")
const HandShader=preload("res://game/sh/car_hands.gdshader")
const Face=preload("res://game/stories/echo/face.gd")
const INK:=Color("13191c")
const HARD:=Color("2a3336")
const CASE:=Color("305255")
const CHROME:=Color("abb2a9")
const NICKEL:=Color("6b787b")
const LEATHER:=Color("37271f")
const SIGNAL:=Color("d7442a")
var screen:=SubViewport.new()
var body:=Node3D.new()
var face:=Face.new()
var selector:=Node3D.new()
var hand:=ShaderMaterial.new()
var button:MeshInstance3D
var trigger:=Node3D.new()
const HANDLE:=Vector3(.157,.017,-.006)
const KEY_AXIS:=Vector3(-.698,.0,.716)
var levels:=Vector2.ZERO
var stroke:=.0
var eye:=Camera3D.new()
var paint:={}
var geometry:={}
var main_light:=DirectionalLight3D.new()
var glow:=.0

func part(mesh:Mesh,xform:Transform3D,c:Color)->void:
	# Bake the fixed trim together by material, including screws,
	# microphone cages, strain reliefs and the handle's rubber ridges.
	if not geometry.has(c):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		geometry[c]=tool
	geometry[c].append_from(mesh,0,xform)

func finish_parts(holder:Node3D)->void:
	for c:Color in geometry:
		var obj:=MeshInstance3D.new()
		obj.mesh=geometry[c].commit()
		obj.material_override=colour(c)
		holder.add_child(obj)
	geometry.clear()

func colour(c:Color)->StandardMaterial3D:
	if not paint.has(c):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=c
		mat.metallic=.55 if c in [CHROME,NICKEL] else .06
		mat.roughness=.28 if c in [CHROME,NICKEL] else .67
		paint[c]=mat
	return paint[c]

func block(p:Vector3,w:float,h:float,d:float,c:Color,roll:=.0)->void:
	var shape:=BoxMesh.new()
	shape.size=Vector3(w,h,d)
	part(shape,Transform3D(Basis(Vector3.BACK,roll),p),c)

func rod(p:Vector3,q:Vector3,r:float,c:Color,n:=18,top:float=-1.)->void:
	var axis:=p.direction_to(q)
	var shape:=CylinderMesh.new()
	shape.radial_segments=n
	shape.rings=1
	shape.height=p.distance_to(q)
	shape.bottom_radius=r
	shape.top_radius=top if top>.0 else r
	part(shape,Transform3D(Basis(Quaternion(Vector3.UP,axis)),(p+q)*.5),c)

func ball(p:Vector3,r:float,c:Color)->void:
	var shape:=SphereMesh.new()
	shape.radius=r
	shape.height=r*2.
	shape.radial_segments=24
	shape.rings=12
	part(shape,Transform3D(Basis.IDENTITY,p),c)

func bezel(p:Vector3,w:float,h:float,d:float,r:float,c:Color)->void:
	block(p,w-2.*r,h,d,c)
	for side:float in [-1.,1.]:
		var edge:=p+Vector3.RIGHT*side*(w*.5-r)
		block(edge+Vector3.RIGHT*side*r*.5,r,h-2.*r,d,c)
		for y:float in [-1.,1.]:
			var corner:=edge+Vector3.UP*y*(h*.5-r)
			rod(corner-Vector3.BACK*d*.5,corner+Vector3.BACK*d*.5,r,c,28)

func selector_mesh()->void:
	selector.position=Vector3(.0608,-.0238,.0368)
	body.add_child(selector)
	var axis:=Vector3.BACK
	rod(Vector3.ZERO,axis*.004,.0217,INK,48)
	rod(axis*.004,axis*.006,.0207,CHROME,48)
	rod(axis*.006,axis*.023,.0189,HARD,48)
	for i in 36:
		var ray:=Vector3(cos(i*TAU/36.),sin(i*TAU/36.),.0)
		rod(ray*.0189+axis*.006,ray*.0189+axis*.022,.00079,INK,8)
	rod(axis*.022,axis*.024,.0184,INK,48,.0172)
	rod(axis*.024,axis*.0245,.0147,NICKEL,48)
	rod(axis*.0245,axis*.0247,.0132,HARD,48)
	block(Vector3(.0106,0,.0252),.0165,.0029,.001,Color("ffc65c"))
	finish_parts(selector)

func microphones()->void:
	# A matched pair on an angled bridge, two foam windscreens and leads.
	for sign_:float in [-1.,1.]:
		var base:=Vector3(sign_*.041,.076,-.008)
		var shoe:=base+Vector3.UP*.016
		rod(base,shoe,.012,INK,20)
		rod(base+Vector3.UP*.007,shoe,.009,CHROME,20)
		var m:=shoe+Vector3.UP*.012
		var axis:=Vector3(.655*sign_,.367,-.725).normalized()
		var centre:=m+axis*.041
		rod(m-axis*.029,centre,.0134,HARD,32)
		for i in 4:
			var start:=m+axis*(-.025+i*.004)
			rod(start,start+axis*.0013,.0147,NICKEL if i==3 else INK,32)
		rod(m+axis*.015,m+axis*.023,.0153,CHROME,32)
		rod(m+axis*.019,m+axis*.021,.0155,SIGNAL if sign_>.0 else INK,32)
		var a:=m+axis*.045
		var b:=a+axis*.043
		rod(a,b,.022,INK,28)
		ball(a,.022,INK)
		ball(b,.022,INK)
		var last:=m-axis*.028
		for i in range(1,11):
			var t:=i*.1
			var q:=(m-axis*.028).lerp(base+Vector3(-.021*sign_,.0,.026),t)
			q.x-=.014*sign_*sin(t*PI)
			q.z+=.016*sin(t*PI)
			rod(last,q,.0024,INK,10)
			last=q
	rod(Vector3(-.055,.091,-.008),Vector3(.055,.091,-.008),.0062,NICKEL)
	rod(Vector3(-.024,.091,-.008),Vector3(.024,.091,-.008),.0077,INK)

func shell()->void:
	bezel(Vector3.ZERO,.228,.158,.061,.012,HARD)
	bezel(Vector3(0,0,.008),.229,.159,.032,.011,CASE)
	bezel(Vector3(0,0,.026),.226,.156,.006,.010,NICKEL)
	bezel(Vector3(0,0,.030),.222,.151,.009,.009,INK)
	bezel(Vector3(0,0,.034),.211,.141,.005,.006,CASE)
	for side:float in [-1.,1.]:
		for y:float in [-1.,1.]:
			var p:=Vector3(.0963*side,.0609*y,.0366)
			rod(p,p+Vector3.BACK*.0015,.0044,INK,16)
			rod(p+Vector3.BACK*.0015,p+Vector3.BACK*.0023,.0033,CHROME,16)
			block(p+Vector3.BACK*.0025,.0056,.00095,.0004,HARD,y*.64+side*.311)
		# Rubber bumpers protect the end cheeks.
		var edge:=Vector3(side*.108,0,.031)
		rod(edge-Vector3.UP*.067,edge+Vector3.UP*.067,.006,HARD)
	# Rubber handgrip uses the same diameter as the door pulls.
	for side:float in [-1.,1.]:
		block(Vector3(.13,side*.065,-.006),.058,.012,.026,NICKEL)
		rod(Vector3(.157,side*.056,-.006),Vector3(.157,side*.076,-.006),.019,HARD,32)
		rod(Vector3(.157,side*.068,-.006),Vector3(.157,side*.070,-.006),.0194,CHROME,32)
	rod(Vector3(.157,-.057,-.006),Vector3(.157,.057,-.006),.018,INK,32)
	for i in 24:
		var p:=Vector3(.157,-.054+i*.0046,-.006)
		rod(p,p+Vector3.UP*.0017,.0182,HARD,28)
	# A leather carrying strap hangs off the far side.
	var start:=Vector3(-.111,.051,-.002)
	rod(start,start+Vector3.LEFT*.009,.011,CHROME)
	var last:=start+Vector3.LEFT*.009
	for i in range(1,17):
		var t:=i/16.
		var p:=start+Vector3(-.009-.021*sin(t*1.83)-.017*sin(t*4.),-.288*t,.044*t)
		rod(last,p,.0076,LEATHER,10)
		last=p
	for i in 5:
		block(Vector3(.014*i-.095,.081,.013),.0123,.010,.018,CHROME if i>0 else INK)
	var press:=BoxMesh.new()
	press.size=Vector3(.028,.012,.023)
	button=MeshInstance3D.new()
	button.mesh=press
	button.material_override=colour(SIGNAL)
	button.position=Vector3(.086,.082,.004)
	body.add_child(button)
	microphones()
	rod(HANDLE+KEY_AXIS*.012,HANDLE+KEY_AXIS*.018,.0117,INK,24)
	finish_parts(body)
	body.add_child(trigger)
	rod(-KEY_AXIS*.005,KEY_AXIS*.002,.0103,SIGNAL,24,.0092)
	finish_parts(trigger)
	selector_mesh()

func panel()->void:
	var art:=SubViewport.new()
	art.size=Vector2i(1024,672)
	art.disable_3d=true
	screen.add_child(art)
	art.add_child(face)
	face.size=Vector2(art.size)
	var plate:=MeshInstance3D.new()
	var shape:=QuadMesh.new()
	shape.size=Vector2(.2048,.1344)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=art.get_texture()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.roughness=.68
	mat.emission_enabled=true
	mat.emission_texture=art.get_texture()
	mat.emission=Color.WHITE
	mat.emission_energy_multiplier=.205
	mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	plate.material_override=mat
	plate.mesh=shape
	plate.position=Vector3(0,0,.03667)
	body.add_child(plate)

func grasp()->void:
	var f:=FileAccess.open("res://data/car_hands.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="HND2":return
	var pivot:=Vector3(f.get_float(),f.get_float(),f.get_float())
	var lengths:=Vector2(f.get_float(),f.get_float())
	var arm:=MeshInstance3D.new()
	arm.mesh=Reader.read(f,null)
	arm.material_override=hand
	hand.shader=HandShader
	arm.transform=Transform3D(Basis(Vector3.UP,.055),Vector3(.157,-.003,-.006))
	hand.set_shader_parameter("wrist",pivot)
	hand.set_shader_parameter("lengths",lengths)
	hand.set_shader_parameter("forearm",Basis(Quaternion(Vector3.BACK,Vector3(.09,-.71,.72).normalized())))
	hand.set_shader_parameter("bicep",Basis(Quaternion(Vector3.BACK,Vector3(.08,-.28,.96).normalized())))
	hand.set_shader_parameter("contact",Vector4(.0,1.,.0,.055))
	arm.custom_aabb=AABB(Vector3(-.16,-.6,-.16),Vector3(.47,.78,.85))
	body.add_child(arm)

func _ready()->void:
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.size=Vector2i(956,788)
	screen.own_world_3d=true
	screen.transparent_bg=true
	screen.msaa_3d=Viewport.MSAA_2X
	add_child(screen)
	texture=screen.get_texture()
	screen.add_child(body)
	screen.add_child(eye)
	eye.current=true
	eye.fov=39.
	eye.near=.023
	eye.far=2.
	var sky:=Environment.new()
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("f7f3e7")
	sky.ambient_light_energy=.81
	eye.environment=sky
	screen.add_child(main_light)
	main_light.rotation_degrees=Vector3(-53,-38,0)
	main_light.light_color=Color("fff0d6")
	main_light.light_energy=1.36
	main_light.shadow_enabled=true
	main_light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	main_light.directional_shadow_max_distance=1.12
	shell()
	panel()
	grasp()
	body.position=Vector3(-.032,-.059,-.518)

func animate(t:float,dt:float,motion:Vector2,vu:Vector2,record:bool,tap:float,band:float,raise_hand:float,dusk:float)->void:
	var g:=1.-exp(-dt*12.)
	levels=levels.lerp(vu,g)
	stroke=lerpf(stroke,maxf(tap,float(record)),1.-exp(-28.*dt))
	glow=lerpf(glow,float(record or tap>.1),1.-exp(-18.*dt))
	face.lit=glow
	face.vu=levels.clamp(Vector2(.02,.02),Vector2(.98,.98))
	if record:face.reels+=dt*3.93
	face.queue_redraw()
	main_light.light_energy=.73-.46*dusk
	eye.environment.ambient_light_energy=.46-.25*dusk
	selector.rotation.z=-Face.pointer(band)
	button.position.y=.082-.006*stroke
	trigger.position=HANDLE+KEY_AXIS*(.0205-.0047*stroke)
	hand.set_shader_parameter("contact",Vector4(.84*(1.-stroke),1.,.0,.055))
	hand.set_shader_parameter("grip",Vector4(1.,.0,.0,.4+.53*stroke))
	var breath:=sin(t*1.82)
	body.rotation=Vector3(-.238-.03*motion.y+.009*breath,-.18+.08*motion.x,.027+.01*cos(t*1.34)+.031*motion.x)
	body.position=Vector3(-.032+.012*motion.x,-.059+.009*motion.y+.0021*breath-.0043*stroke-.35*(1.-raise_hand),-.518)
