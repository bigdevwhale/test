extends SceneTree
## The cast of the August film club, on the pier at the lower pond.
## Godot --path . --single-threaded-scene --windowed --resolution 1536x864 --audio-driver Dummy --disable-vsync --script res://tests/novella_company.gd -- bake
## Omit "bake" to render a preview only. Use --headless to check the packaged JPEG.
const DIR:="res://build/novellas/company/"
const FILE:="res://data/august_company.bin"
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var view:SubViewport
var lens:Camera3D
var base:=Transform3D.IDENTITY
var heading:=.0
var eye:Vector3
var reach_error:=.0
var bouncing:OmniLight3D
var prop:MeshInstance3D
var can:MeshInstance3D
var rack:=Transform3D.IDENTITY
var grasp:=Vector3.ZERO

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		run.call_deferred()
	elif OS.get_cmdline_user_args().has("bake"):
		push_error("A GPU is required to photograph the city")
		quit(1)
	else:
		quit(verify(FileAccess.get_file_as_bytes(FILE)))

# Extend the ordinary conversational smile for the photograph. The corner of
# the mouth rotates towards the cheek, carrying the lip lining and the crease
# with it. These are transient shape keys on this take's mesh copies.
func portrait(kind:int,lift:float,asymmetry:float)->void:
	var batch:MultiMesh=g.figures.sets[kind*5]
	var source:ArrayMesh=batch.mesh
	var posed:=ArrayMesh.new()
	for i in source.get_surface_count():
		var a:=source.surface_get_arrays(i)
		if i==0:
			var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var chart:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			var slots:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
			var joints:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
			for j in p.size():
				# At this proximity let the cuff drape over the upper arm.
				if kind==1 and slots[j].y<.5 and joints[j*4] in [6,7,14,15]:
					var y:=p[j].y
					var t:=smoothstep(1.11,1.399,y)*(1.-smoothstep(1.422,1.479,y))
					var x:=lerpf(.229,.199,smoothstep(1.237,1.391,y))*signf(p[j].x)
					var axis:=Vector3(x,y,.023)
					p[j]+=(p[j]-axis)*.336*t
				# Leave a finger's breadth around the wrist. The shirt
				# twists with the radius as he raises the camera.
				if kind==13 and joints[j*4] in [7,8,15,16]:
					var y:=p[j].y
					var t:=smoothstep(.831,.885,y)*(1.-smoothstep(.925,1.049,y))
					var x:=(.211-.087*(y-.883))*signf(p[j].x)
					var axis:=Vector3(x,y,.066-.246*(y-.883))
					if slots[j].y==2.:
						p[j]+=(p[j]-axis)*.059*t
					elif slots[j].y==.0:
						p[j]-=(p[j]-axis)*.042*t
				if slots[j].x<.0 or slots[j].y>.5:continue
				var uv:=chart[j]
				if uv.x>1.5 and uv.y>=1.:
					uv=Vector2(fposmod(uv.y,1.),.49962+(floorf(uv.y)-1.)/8192.)
				var side:=signf(p[j].x)
				var u:=absf(uv.y-.49962)
				var corner:=smoothstep(.004,.029,u)*(1.-smoothstep(.031,.067,u))
				var lip:=1.-smoothstep(.007,.041,absf(uv.x-.405))
				var d:=lift*(1.+side*asymmetry)*corner*lip
				p[j]+=Vector3(.34*side,1.,-.293)*d
			a[Mesh.ARRAY_VERTEX]=p
		posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},source.surface_get_format(i))
		posed.surface_set_material(i,source.surface_get_material(i))
	posed.custom_aabb=source.custom_aabb
	batch.mesh=posed

func actor(x:float,z:float,kind:int,dye:int,who:int,angle:float,smile:float,roll:float,
		jaw:float,move:String,time:float,scale:float,touch:=Vector3.INF,extra:Dictionary={})->void:
	var p:=base*Vector3(x,.0,z)
	var yaw:=deg_to_rad(angle)+heading
	var h:float=g.figures.heights[kind]*scale
	var sight:=eye-p-Y*h*.933
	var glance:=wrapf(atan2(sight.x,sight.z)-yaw,-PI,PI)
	var tilt:=asin(sight.normalized().y)
	if extra.has("lean"):tilt+=extra.lean.x*.97
	var action:={"mode":move,"gaze":glance,"pitch":tilt,"smile":smile,"time":time,"clock":time,"amount":.948,"freedom":.842}
	var laugh:=.0 if jaw<.141 else .33
	action.expression=Color(roll,.08,.0,.0)
	action.fixation=Color(.0,.0,1.,.011)
	action.brows=Color(.211+absf(roll),.052,.0,.148+absf(roll)+laugh)
	action.cheeks=Color(smile*.886,roll*1.23,.113,.052)
	action.mouth=Vector2(jaw,.37+absf(roll))
	if touch!=Vector3.INF and not extra.has("lean"):
		var inv:=Basis(Y,-deg_to_rad(angle))
		action.joint_target=inv*(touch-Vector3(x,.0,z))/scale
		action.joint_hold=1.
		action.joint_forward=inv*Basis(Y,.681)*Z
	action.merge(extra,true)
	action.erase("lean")
	g.figures.draw(p,yaw,.225,kind,dye,scale,.0,.0,0,false,who,action)

	if extra.has("lean"):
		var m=g.figures.motion
		var bend:Vector2=extra.lean
		var waist:=h*.548/scale
		var top:=Y*waist
		var curve:=Basis(Z,-bend.y)*Basis(X,bend.x)
		var parent:=Transform3D(Basis(Y,deg_to_rad(angle)).scaled(Vector3.ONE*scale),Vector3(x,.0,z))
		rack=(parent*Transform3D(curve,top-curve*top)).affine_inverse()
		grasp=touch
		m.states.set_pixel(21,m.row,Color(bend.x,.0,waist,bend.y))
		var waist_motion:Color=m.states.get_pixel(49,m.row)
		m.states.set_pixel(49,m.row,Color(.0,.0,waist_motion.b,waist_motion.a))

# Solve the parents’ relaxed hands on the children's shoulders and Nina's
# grip on the rim in the unscaled body frame before rotating the spine.
func support(side:int,fingers:Vector3,thumb:Vector3,elbow:Vector3,amount:float)->void:
	var m=g.figures.motion
	var q:Basis=rack.basis
	var local:=rack*grasp
	var end:Vector3=m.hold(side,local,q*fingers,q*thumb,amount,1.,q*elbow,.014)
	var row:int=m.row
	var s:Image=m.states
	var a:=s.get_pixel(0,row)
	a.a=float(4+m.arm_mask)
	s.set_pixel(0,row,a)
	var b:=s.get_pixel(2,row)
	b.r=m.curl.x
	b.g=m.curl.y
	b.a=fposmod(b.a,2.)
	s.set_pixel(2,row,b)
	var c:=s.get_pixel(49,row)
	c.b=m.open_palm.x
	c.a=m.open_palm.y
	s.set_pixel(49,row,c)
	reach_error=maxf(reach_error,end.distance_to(local))

# Blue enamel reel tin. The same pressed metal, oxidised rim and paper
# stock as the club's other period objects.
func film_can()->void:
	can=MeshInstance3D.new()
	var h:=preload("res://game/stories/artifacts/kit.gd").new()
	var blue:=Color("527681")
	var edge:=Color("aeb8ac")
	h.drum(Vector3.ZERO,.121,.046,Color("3a565a"),h.ENAMEL,Z,72)
	h.drum(-Z*.022,.1226,.004,h.TIN,h.METAL,Z,72)
	h.drum(Z*.011,.123,.028,blue,h.ENAMEL,Z,72)
	h.drum(-Z*.002,.1236,.003,edge,h.METAL,Z,72)
	h.drum(Z*.025,.1225,.0039,edge,h.METAL,Z,72)
	h.drum(Z*.026,.1199,.004,blue,h.ENAMEL,Z,72)
	h.drum(Z*.028,.107,.002,Color("273f47"),h.ENAMEL,Z,72)
	h.drum(Z*.028,.1046,.0029,Color("789094"),h.ENAMEL,Z,72)
	h.drum(Z*.029,.099,.002,blue,h.ENAMEL,Z,72)
	h.emblem(Z*.031,.174)
	can.mesh=h.surface()
	can.material_override=prop.material_override
	g.add_child(can)

func group()->void:
	g.figures.reset()
	g.figures.motion.clock=11.173

	# Ildar, Asya and her wave.
	actor(-1.045,-.022,2,7,103,34.,.79,.045,.013,"walk",2.4,1.,
			Vector3(-.939,1.102,.522),{"lean":Vector2(.082,.055)})
	support(1,Vector3(.188,-.665,.727),X,Vector3(-.432,-.853,-.27),.238)
	actor(-.803,.468,25,6,104,-7.,1.,-.098,.229,"wave",.351,1.044)

	# Lida is watching Rinat instead of the shutter. Their palms meet.
	var clasp:=Vector3(-.253,.922,.267)
	var offset:=Vector3(.009,-.013,.0)
	actor(-.524,.087,5,14,100,23.950,1.,.081,.104,"walk",1.24,1.,
			clasp-offset,{"gaze":.641,"pitch":.264,"fixation":Color(.106,.022,1.,.049)})
	actor(-.035,-.053,1,12,96,-11.,.864,-.068,.011,"walk",.49,.989,
			clasp+offset,{"freedom":.933,"brows":Color(.32,.354,0.,.134)})
	var m=g.figures.motion
	var fingers:Color=m.states.get_pixel(2,m.row)
	fingers.r=.434
	m.states.set_pixel(2,m.row,fingers)

	# Nina holds the club's film. Each hand follows the can's local axes.
	actor(.468,.046,6,7,97,5.,.936,.032,.032,"walk",.6,1.,
			Vector3.INF,{"lean":Vector2(.055,.041)})
	var tin:=Transform3D(Basis(Y,-.186)*Basis(X,-.114)*Basis(Z,.181),Vector3(.49,1.128,.247))
	can.global_transform=base*tin
	grasp=tin*Vector3(.114,-.048,.024)
	support(0,tin.basis*Vector3(-.864,-.482,.123),Y,Vector3(.344,-.923,-.28),.162)
	grasp=tin*Vector3(-.093,-.072,.031)
	support(1,tin.basis*Vector3(.916,-.393,.116),Y,Vector3(-.451,-.93,-.33),.086)

	# Nasima, her son and the railway luggage.
	actor(1.088,.135,7,0,105,-29.,.841,-.065,.017,"walk",1.86,1.,
			Vector3(1.047,.998,.665),{"lean":Vector2(.131,-.057)})
	support(0,Vector3(-.216,-.737,.621),-X,Vector3(.365,-.935,-.112),.245)
	actor(.898,.584,26,0,106,13.,1.,.035,.226,"walk",.924,.969,
			Vector3.INF,{"lean":Vector2(.075,.023)})
	prop.global_transform=base*Transform3D(Basis(Y,-.224),Vector3(.329,.003,.493))
	g.figures.show()

func focus(distance:float,blur:float)->void:
	var glass:=CameraAttributesPractical.new()
	glass.dof_blur_far_enabled=true
	glass.dof_blur_far_distance=distance+1.073
	glass.dof_blur_far_transition=36.
	glass.dof_blur_amount=blur
	lens.attributes=glass

func scene()->void:
	# The pier centre, yaw and deck follow the placement in banks.gd.
	var dock=g.world.d.lower_shore.piers[0]
	var angle:float=dock[2]
	var p:=Vector3(dock[0],g.world.d.water[0].y+.774,dock[1])
	heading=angle+PI
	base=Transform3D(Basis(Y,heading),p+Basis(Y,angle)*Z*(13.43*.5-.953))

	# A tripod with a slight roll. Keep the case tag, both
	# children and the hands in focus, letting the opposite shore soften.
	const OFFSET:=Vector3(.771,1.363,4.49)
	eye=base*OFFSET
	var tilt:=atan2(1.045-OFFSET.y,Vector2(OFFSET.x,OFFSET.z).length())
	g.walker.put(eye.x,eye.z,heading,tilt)
	lens.fov=24.947
	lens.global_transform=Transform3D(Basis.from_euler(Vector3(tilt,heading+atan2(OFFSET.x,OFFSET.z),-.017)),eye)
	g.walker.cam.fov=lens.fov
	g.walker.cam.global_transform=lens.global_transform
	focus(4.5,.143)
	g.sky.set_hour(19.434,true)
	g.town.festive.update(g.sky.climate.months.w,g.sky.night)
	bouncing.global_position=base*Vector3(-1.3,1.9,2.1)
	bouncing.light_energy=1.09
	group()

# Verify the encoded bytes, including in --headless builds without a GPU.
func verify(bytes:PackedByteArray)->int:
	var decoded:=Image.new()
	if bytes.is_empty() or decoded.load_jpg_from_buffer(bytes)!=OK:
		push_error("Could not decode the company JPEG")
		return 1
	var size:=decoded.get_size()
	if size.x<1700 or size.x*2!=size.y*3:
		push_error("Expected a print-quality landscape photograph")
		return 1
	decoded.resize(32,24,Image.INTERPOLATE_BILINEAR)
	var extrema:=Vector2(1.,.0)
	for y in decoded.get_height():
		for x in decoded.get_width():
			var value:=decoded.get_pixel(x,y).get_luminance()
			extrema=Vector2(minf(extrema.x,value),maxf(extrema.y,value))
	if extrema.y-extrema.x<.34:
		push_error("Unlit photograph")
		return 1
	print("Company • ",size," • ",bytes.size()," bytes")
	return 0

func develop(img:Image)->int:
	if img.is_empty() or g.figures.motion.active!=7 or reach_error>.012:
		push_error("Incomplete group portrait, check all 7 figures and four hand targets")
		return 1
	var file:=img.save_jpg_to_buffer(.965)
	if verify(file)!=0:return 1
	var targets:=[DIR+"company.jpg"]
	if OS.get_cmdline_user_args().has("bake"):targets.append(FILE)
	for path:String in targets:
		var stream:=FileAccess.open(path,FileAccess.WRITE)
		if not stream or not stream.store_buffer(file):
			push_error("Could not save "+path)
			return 1
		stream.close()
		if FileAccess.get_file_as_bytes(path)!=file:return 1
	print("Seven actors • worst hand error ",snappedf(reach_error*1000.,.01)," mm")
	return 0

func prepare(size:Vector2i)->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_company")
	root.add_child(g)
	await g.assembled
	g.hud.root.hide()
	g.hud.black.hide()
	g.staging=true
	g.pause(true)
	g.walker.set_process(false)
	g.people.reset()
	var finds=g.cinema.finds if g.get("cinema") and g.cinema.get("finds") else null
	if not finds:
		finds=preload("res://game/stories/artifacts/finds.gd").new()
		g.add_child(finds)
		finds.setup(g)
	for id in finds.objects:finds.taken(id,id!="ticket")
	prop=finds.objects.ticket
	film_can()
	bouncing=OmniLight3D.new()
	g.add_child(bouncing)
	bouncing.omni_range=6.
	bouncing.light_color=Color("ffede0")
	bouncing.light_indirect_energy=.0
	g.sky.climate.configure(1,2,true)
	g.figures.weather(g.sky.climate)
	root.disable_3d=true
	view=SubViewport.new()
	view.size=size
	view.msaa_3d=Viewport.MSAA_4X
	view.world_3d=g.get_world_3d()
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	lens=Camera3D.new()
	lens.near=.04
	lens.far=g.walker.cam.far
	view.add_child(lens)
	lens.make_current()
	portrait(2,.0011,.15)
	portrait(25,.0022,-.08)
	portrait(5,.0022,.14)
	portrait(1,.0016,-.08)
	portrait(6,.0018,.12)
	portrait(7,.0008,-.09)
	portrait(26,.0018,.15)

func run()->void:
	await prepare(Vector2i(2448,1632))
	scene()
	for i in 18:await process_frame
	await RenderingServer.frame_post_draw
	quit(develop(view.get_texture().get_image()))
