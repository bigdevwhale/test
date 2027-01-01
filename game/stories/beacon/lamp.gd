extends TextureRect
## A field signalling lamp, viewed from the shutter side. It is rendered in its
## own transparent world to keep the near field clear of trees, railings and fog.
const UI=preload("res://game/ui/skin.gd")
const PALM=preload("res://game/sh/car_hands.gdshader")
const HAND_ASSET:="res://data/car_hands.bin"
const READER=preload("res://game/moving_mesh.gd")
const ENAMEL=preload("res://game/stories/beacon/metal.gdshader")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var optics:=SubViewport.new()
var body:=Node3D.new()
var blades:Array[Node3D]=[]
var lever:=Node3D.new()
var dial:=Node3D.new()
var on:=StandardMaterial3D.new()
var pilot:=StandardMaterial3D.new()
var spill:=OmniLight3D.new()
var shutter:=.0
var charge:=.0
var fingers:ShaderMaterial
var brass:=coat("bd8a4f",.74)
var black:=coat("212527",.33)
var blued:=coat("334348",.57)
var rubber:=coat("161b1f",.06)
var shell:=coat("2c504e",.23,.42)
var dark:=coat("173337",.41,.4)
var old:=coat("72432a",.54)
var silver:=coat("acb1aa",.76)
var copper:=coat("9c6141",.64)
var plate:=coat("22292a",.15)

static func coat(c:String,metal:float,scar:=.1)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=ENAMEL
	m.set_shader_parameter("lacquer",Color(c))
	m.set_shader_parameter("steel",metal)
	m.set_shader_parameter("worn",scar)
	return m

func piece(parent:Node3D,mesh:Mesh,mat:Material,at:Vector3,axes:=Basis.IDENTITY)->MeshInstance3D:
	var q:=MeshInstance3D.new()
	q.mesh=mesh
	q.material_override=mat
	q.transform=Transform3D(axes,at)
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	return q

func block(parent:Node3D,mat:Material,at:Vector3,d:Vector3,angle:=.0)->MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=d
	return piece(parent,m,mat,at,Basis(Z,angle))

func tube(parent:Node3D,mat:Material,a:Vector3,b:Vector3,r:float,count:=28,r2:=-1.)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.bottom_radius=r
	m.top_radius=r if r2<.0 else r2
	m.height=a.distance_to(b)
	m.radial_segments=count
	m.rings=1
	var u:=a.direction_to(b)
	var v:=u.cross(Z if absf(u.z)<.88 else Y).normalized()
	return piece(parent,m,mat,(a+b)*.5,Basis(v,u,v.cross(u)))

func ring(parent:Node3D,mat:Material,p:Vector3,r:float,t:float,count:=68)->void:
	var m:=TorusMesh.new()
	m.rings=count
	m.ring_segments=10
	m.inner_radius=r-t
	m.outer_radius=r+t
	piece(parent,m,mat,p,Basis(X,PI*.5))

func screw(p:Vector3,a:float)->void:
	tube(body,silver,p,p+Z*.002,.0028,8)
	block(body,black,p+Z*.0021,Vector3(.0036,.00072,.00018),a)

func mark(s:String,p:Vector3,sc:float,ink:Color)->void:
	var label:=Label3D.new()
	label.text=s
	label.font=UI.font(760)
	label.font_size=38
	label.pixel_size=sc/38.
	label.outline_size=0
	label.modulate=ink
	label.shaded=true
	label.double_sided=false
	label.position=p
	body.add_child(label)

func build_shell()->void:
	# Rolled lip, flared hood and five heat sinks ahead of the sight glass.
	tube(body,dark,-Z*.145,-Z*.060,.096,72,.084)
	ring(body,old,-Z*.142,.094,.0031)
	ring(body,brass,-Z*.145,.096,.0017)
	tube(body,shell,-Z*.069,Z*.041,.084,80,.083)
	for i in 5:
		var z:float=-.068+i*.009
		tube(body,blued,Z*z,Z*(z+.0036),.089,68)
		ring(body,black,Z*(z+.0037),.0884,.0009)
	tube(body,dark,Z*.027,Z*.047,.087,80)
	ring(body,brass,Z*.030,.087,.0012)
	ring(body,silver,Z*.045,.087,.0017)
	tube(body,shell,Z*.047,Z*.061,.087,76,.079)
	ring(body,dark,Z*.061,.078,.0024)
	tube(body,blued,Z*.060,Z*.065,.078,76)
	ring(body,old,Z*.066,.078,.0014)
	for k in 6:
		var a:=TAU*(k+.5)/6.
		var dir:=Vector3(cos(a),sin(a),.0)
		screw(dir*.072+Z*.065,.51+k)
	# The rear finder window shows that the filament is lit even when the
	# beam faces away. Shutter louvres share a connecting rod on its right.
	var p:=Vector3(0,.009,.067)
	tube(body,brass,p-Z*.002,p+Z*.007,.052,68,.050)
	ring(body,black,p+Z*.006,.049,.002)
	ring(body,brass,p+Z*.007,.046,.001)
	on.albedo_color=Color("694128")
	on.emission_enabled=true
	on.emission=Color("ffb446")
	on.roughness=.28
	on.metallic=.18
	tube(body,on,p+Z*.005,p+Z*.0077,.045,70)
	for i in 7:
		var y:float=(i-3)*.0117
		var l:=sqrt(.0442*.0442-y*y)
		var pivot:=Node3D.new()
		body.add_child(pivot)
		pivot.position=p+Y*y+Z*.0145
		block(pivot,dark,Vector3.ZERO,Vector3(l*2.,.0112,.0014))
		block(pivot,brass,Y*.0052+Z*.00085,Vector3(l*1.94,.00082,.00072))
		blades.append(pivot)
	ring(body,old,p+Z*.015,.0452,.0027)
	ring(body,brass,p+Z*.016,.043,.0011)
	tube(body,old,Vector3(.047,-.034,.080),Vector3(.047,.054,.080),.0025)
	# Individually stamped scale and index. No screen-space meter.
	for k in 25:
		var a:float=lerpf(-1.0,1.0,float(k)/24.)
		var dir:=Vector3(sin(a),cos(a),.0)
		var major:=k%6==0
		block(body,brass if major else silver,p+dir*.056+Z*.001,Vector3(.0018 if major else .0009,.006 if major else .0028,.001),-a)
	dial.position=p+Z*.005
	body.add_child(dial)
	block(dial,copper,Y*.055,Vector3(.0023,.014,.0013))
	# Lower faceplate and amber jewel.
	block(body,old,Vector3(.0,-.050,.069),Vector3(.087,.019,.006))
	block(body,plate,Vector3(.0,-.050,.072),Vector3(.084,.016,.001))
	mark("АВГУСТ · 96",Vector3(.0,-.05,.073),.0105,Color("eed49d"))
	for s:float in [-1.,1.]:screw(Vector3(s*.037,-.050,.0726),s*.61)
	pilot.albedo_color=Color("a95923")
	pilot.emission_enabled=true
	pilot.emission=Color("ff9729")
	var light:=Vector3(-.059,.012,.066)
	tube(body,pilot,light,light+Z*.004,.0056)
	ring(body,brass,light+Z*.004,.0065,.0011,24)
	spill.position=Vector3(.0,.012,.123)
	spill.light_color=Color("ffa050")
	spill.omni_range=.32
	spill.light_size=.044
	spill.shadow_enabled=false
	body.add_child(spill)

func fittings()->void:
	# Leather-clad top bridge, brass fastening shoes and the knurled switch.
	for side:float in [-1.,1.]:
		var a:=Vector3(.044*side,.066,-.047)
		block(body,old,a,Vector3(.023,.016,.041))
		tube(body,brass,a,a+Y*.048,.0063)
		tube(body,brass,a+Y*.048,a+Y*.054-X*.009*side,.0063)
	tube(body,old,Vector3(-.036,.12,-.047),Vector3(.036,.12,-.047),.008)
	for i in 18:
		var a:=Vector3(.0037*(i-8.5),.12,-.047)
		tube(body,black,a,a+X*.0029,.00865,16)
	# Two D-grips. The rigid centre of each one uses the palm's actual bore.
	var stream:=FileAccess.open(HAND_ASSET,FileAccess.READ)
	assert(stream and stream.get_buffer(4).get_string_from_ascii()=="HND2")
	var wrist:=Vector3(stream.get_float(),stream.get_float(),stream.get_float())
	var lengths:=Vector2(stream.get_float(),stream.get_float())
	var arm:=READER.read(stream,null)
	for side:float in [1.,-1.]:
		var grip:=Vector3(side*.132,-.028,.002)
		tube(body,black,grip-Y*.068,grip+Y*.065,.0188)
		for s:float in [-1.,1.]:
			var seat:=grip+s*Y*.066
			var foot:=Vector3(side*.076,s*.031-.008,-.009)
			tube(body,old,seat-Y*.004,seat+Y*.004,.021)
			tube(body,brass,seat+Y*.003,seat+Y*.0042,.0217)
			tube(body,dark,seat,foot,.012)
			tube(body,brass,foot-Z*.018,foot+Z*.018,.014)
			tube(body,silver,foot+Z*.018,foot+Z*.022,.008,6)
		var hand:=ShaderMaterial.new()
		hand.shader=PALM
		hand.set_shader_parameter("wrist",wrist)
		hand.set_shader_parameter("lengths",lengths)
		hand.set_shader_parameter("forearm",Basis.from_euler(Vector3(.90,.23,.0)))
		hand.set_shader_parameter("bicep",Basis.from_euler(Vector3(.77,.21,.0)))
		hand.set_shader_parameter("grip",Vector4(side,0.,0.,.0))
		hand.set_shader_parameter("contact",Vector4(.0,1.,.0,.0))
		var handmodel:=piece(body,arm,hand,grip,Basis.from_scale(Vector3(side,1.,1.)))
		handmodel.custom_aabb=AABB(Vector3(-.28,-.45,-.08),Vector3(.62,.85,.66))
		if side>.0:fingers=hand
	lever.position=Vector3(.098,.009,.025)
	body.add_child(lever)
	tube(lever,brass,Vector3.ZERO,X*.031,.005)
	tube(lever,old,X*.029,X*.029+Y*.01,.011)
	tube(lever,copper,X*.029+Y*.01,X*.029+Y*.014,.010)
	tube(body,old,Vector3(.098,-.034,.025),lever.position,.007)

func spot(pos:Vector3,color_:Color,energy:float)->void:
	var key:=DirectionalLight3D.new()
	optics.add_child(key)
	key.position=pos
	key.look_at(Vector3.ZERO)
	key.light_color=color_
	key.light_energy=energy

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	optics.size=Vector2i(992,760)
	optics.transparent_bg=true
	optics.own_world_3d=true
	optics.msaa_3d=Viewport.MSAA_4X
	optics.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(optics)
	texture=optics.get_texture()
	var cam:=Camera3D.new()
	cam.near=.025
	cam.far=2.
	cam.fov=35.
	cam.current=true
	optics.add_child(cam)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("abb9d4")
	env.ambient_light_energy=.33
	env.tonemap_exposure=.81
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	cam.environment=env
	spot(Vector3(-.48,.93,.58),Color("ffdfb4"),.82)
	spot(Vector3(1.,.44,-.67),Color("9fcaff"),1.36)
	spot(Vector3(-.9,.26,-.33),Color("ffa051"),.98)
	optics.add_child(body)
	build_shell()
	fittings()
	pose(Vector2.ZERO,.0,.0,.0,.0)

func pose(turn:Vector2,value:float,marker:float,dusk:float,dt:float)->void:
	shutter=lerpf(shutter,value,1.-exp(-dt*29.))
	charge=lerpf(charge,marker,1.-exp(-dt*17.))
	body.rotation=Vector3(.174+.01*sin(dusk*1.7)+turn.y*.065,.202-turn.x*.20,-.081+.008*sin(dusk*.92)-shutter*.011)
	body.position=Vector3(.008+.0024*sin(dusk*1.63),-.043+.0028*sin(dusk*1.19)-.0027*shutter,-.626)
	for vane in blades:vane.rotation.x=lerpf(.18,1.54,shutter)
	lever.rotation.z=-.42*shutter
	fingers.set_shader_parameter("contact",Vector4(.0,1.,.0,-.092*shutter))
	dial.rotation.z=.87-1.73*charge
	on.emission_energy_multiplier=.22+4.4*shutter
	pilot.emission_energy_multiplier=.6+1.9*shutter
	spill.light_energy=.002+.132*shutter
