extends "res://tests/novella_company.gd"
## Four summer memories and a reverse shot of the photographer on the pier.
## Godot --path . --single-threaded-scene --windowed --resolution 1536x864 --audio-driver Dummy --disable-vsync --script res://tests/novella_company_roll.gd -- bake
## Without bake the pictures stay in build/novellas/company. --headless verifies the six JPEGs, including the group portrait.
const IDS:=["plate","echo","beacon","ticket","reverse"]

class Requisite:
	extends "res://game/stories/artifacts/objects.gd"
	var mark:=.0
	var start:=-1
	var first:=0
	var relative:=Transform3D.IDENTITY
	func point(p:Vector3,n:Vector3,tint:Color,finish:int)->void:
		if start<0 and mark>.0 and is_equal_approx(frame.origin.y,mark):
			start=vertices.size()
			first=indices.size()
			relative=frame.affine_inverse()
		super.point(p,n,tint,finish)

	# Detach the camera from the leather bag, or the lantern from its stand.
	# Each is the last local frame in its original game object.
	func lifted(id:String)->ArrayMesh:
		mark=.309 if id=="plate" else .434
		build(id)
		assert(start>0 and first>0)
		photo_start=-1
		vertices=vertices.slice(start)
		normals=normals.slice(start)
		colours=colours.slice(start)
		indices=indices.slice(first)
		for j in vertices.size():
			vertices[j]=relative*vertices[j]
			normals[j]=relative.basis*normals[j]
		for j in indices.size():indices[j]-=start
		return surface()

	# One of the three conical red pails at the ski jump.
	func pail()->ArrayMesh:
		const RED:=Color("b44132")
		var n:=48
		var lip:=-Y*.157
		var end:=-Y*.561
		for i in n:
			var a:=TAU*i/n
			var b:=TAU*(i+1)/n
			var u:=X*cos(a)+Z*sin(a)
			var v:=X*cos(b)+Z*sin(b)
			var p:=lip+u*.173
			var q:=lip+v*.173
			for s:float in [-1.,1.]:
				var c:=RED if s>0 else Color("692321")
				var off:=vertices.size()
				point(p,(u-Y*.34).normalized()*s,c,ENAMEL)
				point(end+u*.029,(u-Y*.34).normalized()*s,c,ENAMEL)
				point(end+v*.029,(v-Y*.34).normalized()*s,c,ENAMEL)
				point(q,(v-Y*.34).normalized()*s,c,ENAMEL)
				if s>0:quad(off,off+1,off+2,off+3)
				else:quad(off,off+3,off+2,off+1)
			rod(p,q,.006,TIN,METAL)
			rod(p-Y*.027-u*.01,q-Y*.027-v*.01,.004,OXBLOOD,ENAMEL)
			if i<n/2:
				var p1:=lip+(X*cos(a)+Y*sin(a))*.174
				var q1:=lip+(X*cos(b)+Y*sin(b))*.174
				rod(p1,q1,.0055,TIN,METAL)
		for s:float in [-1.,1.]:
			drum(lip+X*.175*s,.014,.017,TIN,METAL,X)
		drum(end,.031,.009,OXBLOOD,ENAMEL,Y)
		drum(Y*.017,.014,.125,Color("683725"),WOOD,X)
		return surface()

var kit:Dictionary={}
var ember:OmniLight3D
var current_id:=""
var frames:Dictionary={}
var failed:=0

func ready_props()->void:
	can.hide()
	kit.ticket=prop
	for id in ["plate","echo","beacon"]:
		var o:=MeshInstance3D.new()
		var make:=Requisite.new()
		o.mesh=make.pail() if id=="echo" else make.lifted(id)
		o.material_override=prop.material_override
		g.add_child(o)
		kit[id]=o
	ember=OmniLight3D.new()
	ember.light_color=Color("ffb762")
	ember.omni_range=1.28
	ember.omni_attenuation=1.27
	g.add_child(ember)

func place(at:Vector2,yaw:float,hour:float,distance:float,height:float,
		aim:float,fov:float,power:float,blur:float,roll:float)->void:
	heading=deg_to_rad(yaw)
	var p:=Vector3(at.x,g.world.ground(at.x,at.y)+g.town.lift(at.x,at.y),at.y)
	base=Transform3D(Basis(Y,heading),p)
	eye=base*Vector3(.0,height,distance)
	var pitch:=atan2(aim-height,distance)
	g.walker.put(eye.x,eye.z,heading,pitch)
	lens.fov=fov
	lens.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,heading,roll)),eye)
	g.walker.cam.fov=fov
	g.walker.cam.global_transform=lens.global_transform
	focus(distance,blur)
	g.sky.set_hour(hour,true)
	g.town.festive.update(g.sky.climate.months.w,g.sky.night)
	bouncing.global_position=base*Vector3(-1.04,1.81,1.76)
	bouncing.light_energy=power
	ember.light_energy=.0
	for k in kit.keys():
		kit[k].visible=k==current_id or (current_id=="reverse" and k=="plate")
	g.figures.reset()
	g.figures.motion.clock=11.173
	reach_error=.0
	print("Scene ",current_id," at ",base.origin)

func hold_camera(t:Transform3D)->void:
	kit.plate.global_transform=base*t
	grasp=t*Vector3(-.112,.0,.031)
	support(1,t.basis*Vector3(.816,.181,.476),Y,Vector3(-.49,-.77,-.32),.228)
	grasp=t*Vector3(.024,-.081,.053)
	support(0,t.basis*Vector3(-.982,.019,.027),t.basis*Z,Vector3(.463,-.972,-.23),.117)

# Only the portrait meshes receive these material copies. Use the existing
# expression lines and strand coordinates of the town renderer.
func projectionist()->void:
	var head:ArrayMesh=g.figures.sets[13*5].mesh
	for i in 2:
		var old:ShaderMaterial=head.surface_get_material(i)
		var fresh:=ShaderMaterial.new()
		var fragment:=old.shader.code
		if i==0:
			fragment=fragment.replace("float maturity=plain.b;","float maturity=.924;")
			fragment=fragment.replace(".208*maturity_line+.126*fold_depth", ".336*maturity_line+.164*fold_depth")
			fragment=fragment.replace("c=mix(c,hair_color,hair*.975);","""
				float grey=smoothstep(.076,.124,symmetry)*(1.-smoothstep(.249,.367,UV.x));
				grey+=.29*moustache*smoothstep(.006,.027,symmetry);
				float strand_mix=pigment_field(vec2(symmetry*816.,UV.x*109.));
				hair_color=mix(hair_color,vec3(.184,.171,.156),grey*clamp(.42+strand_mix,.0,1.));
				c=mix(c,hair_color,hair*.975);
			""")
		else:
			fragment=fragment.replace("ALBEDO=(hue+", """
				float temples=smoothstep(18.,92.,abs(q.x))*(1.-smoothstep(30.,172.,q.y));
				float grey=.15+.45*temples;
				hue=mix(hue,vec3(.205,.190,.180),grey*smoothstep(-.62,.52,.45*ridge+strand_value+.16));
				ALBEDO=(hue+""")
			# At the window the comb cards read as carved ledges. Keep their
			# direction, but let one lock run softly into the next.
			fragment=fragment.replace("exp2(1.33*clamp(","exp2(.52*clamp(")
			fragment=fragment.replace(",.308*near*(1.-cheek)",",.09*near*(1.-cheek)")
			fragment=fragment.replace("intensity=.922+pigment*(t.r-.5)","intensity=.922+.36*pigment*(t.r-.5)")
		fresh.shader=Shader.new()
		fresh.shader.code=fragment
		for parameter in old.shader.get_shader_uniform_list():
			var k:String=parameter.name
			var value=old.get_shader_parameter(k)
			if value!=null:fresh.set_shader_parameter(k,value)
		head.surface_set_material(i,fresh)

# Lida's right hand holds the body. Rinat tests the dial while she waits.
func mosaic()->void:
	var at:=Vector2(301.12,-180.82)
	place(at,21.,18.953,2.54,1.421,1.424,25.17,1.174,.054,.022)
	var cam:=Transform3D(Basis(Y,.45)*Basis(X,.259)*Basis(Z,-.122)*.861,Vector3(-.024,1.248,.313))
	actor(-.299,.064,5,14,100,42.,.93,.038,.102,"walk",1.24,1.,Vector3.INF,
			{"lean":Vector2(.119,.09),"gaze":.442,"pitch":.24,"fixation":Color(.044,-.061,1.,.04)})
	hold_camera(cam)
	actor(.303,-.118,1,12,96,-33.,.9,-.073,.164,"walk",.49,.989,Vector3.INF,
			{"lean":Vector2(.227,-.105),"gaze":-.302,"pitch":-.399,"fixation":Color(-.046,-.057,1.,.04)})
	grasp=cam*Vector3(.092,.079,-.014)
	support(1,cam.basis*Vector3(-.49,-.291,.718),-X,Vector3(-.341,-.732,-.495),-.376)

# Catch the swing just outside the hut with the three fire buckets.
func jump()->void:
	var at:=Vector2(-535.33,-115.57)
	place(at,-23.,19.09,3.04,1.37,1.218,26.31,1.345,.052,-.015)
	var hook:=Vector3(-.425,1.298,.403)
	var turn:=Basis(Z,-.584)*Basis(X,-.31)
	kit.echo.global_transform=base*Transform3D(turn,hook)
	actor(-.16,.033,2,7,103,23.,1.,.049,.239,"walk",2.4,1.,hook+turn.y*.017,
			{"lean":Vector2(.12,.106),"gaze":.469,"pitch":-.204})
	support(1,Vector3(-.083,-.811,.563),turn.x,Vector3(-.59,-.745,-.315),.864)
	actor(.443,.133,25,6,104,-43.,1.,-.107,.566,"walk",.65,1.044,Vector3.INF,
			{"lean":Vector2(.072,-.061),"gaze":-.568,"pitch":.427,"brows":Color(.36,.1,0.,.666)})
	grasp=Vector3(.374,1.184,.259)
	support(0,Vector3(-.428,.866,-.151),X-Z,Vector3(.376,-.844,-.016),.087)

# Light spilling through the shutter reaches the boy and his mother.
func hill()->void:
	var at:=Vector2(1245.84,-581.636)
	place(at,127.,20.07,2.494,1.151,1.148,25.69,.586,.071,.016)
	var lamp:=Transform3D(Basis(Y,-.46)*Basis(X,-.141)*Basis(Z,-.061)*.815,Vector3(-.187,.913,.453))
	kit.beacon.global_transform=base*lamp
	ember.global_position=base*(lamp.origin+Vector3(.061,.141,.073))
	ember.light_energy=.229
	actor(-.212,.166,26,0,106,-19.,.835,.061,.148,"walk",.92,.969,Vector3.INF,
			{"lean":Vector2(.057,.066),"gaze":1.146,"pitch":.345})
	grasp=lamp*Vector3(-.073,-.044,-.032)
	support(1,lamp.basis*Vector3(.714,-.684,.19),Y,Vector3(-.426,-.852,-.038),.246)
	grasp=lamp*Vector3(.039,.133,-.012)
	support(0,Vector3(-.152,-.731,.584),-X,Vector3(.52,-.789,-.316),.671)
	actor(.227,-.128,7,0,105,-39.,.86,-.081,.061,"walk",1.86,1.,Vector3(-.058,.988,.288),
			{"lean":Vector2(.189,-.076),"gaze":-.19,"pitch":-.389})
	support(1,Vector3(-.24,-.621,.774),X,Vector3(-.392,-.717,-.144),.218)

# Let the case hang from the actual reach of Nina's hand. The small
# handle, its tag and the whole case move together as one rigid object.
func station()->void:
	var at:=Vector2(75.4,3887.)
	place(at,-155.,19.44,3.25,1.212,.956,29.52,1.235,.123,-.019)
	var pack:=Transform3D(Basis(Y,.158)*Basis(Z,-.065),Vector3(-.214,.345,.278))
	actor(.224,.0,6,7,97,-8.,.226,-.031,.016,"walk",.6,1.,pack*Y*.542,
			{"lean":Vector2(.073,-.097),"gaze":-.572,"pitch":.114})
	var m=g.figures.motion
	var q:Basis=rack.basis
	var grip:=Vector3(.021,-.492,-.858)
	var elbow:=Vector3(-.428,-.799,-.38)
	var target:Vector3=m.hold(1,rack*grasp,q*grip,q*pack.basis.x,.823,1.,q*elbow,.014)
	grasp=rack.affine_inverse()*target
	pack.origin=grasp-pack.basis*Y*.542
	prop.global_transform=base*pack
	support(1,grip,pack.basis.x,elbow,.823)

# Same deck and sunlight as the group shot. The other camera is low,
# looking from the bench back towards the photographer.
func reverse()->void:
	var dock=g.world.d.lower_shore.piers[0]
	var yaw:float=dock[2]
	var centre:=Vector2(dock[0],dock[1])+Vector2(sin(yaw),cos(yaw))*1.28
	place(centre,-19.,19.434,2.148,.862,1.396,21.5,1.135,.23,-.025)
	base.origin.y=g.world.d.water[0].y+.774
	var h:=base.origin.y+.862
	lens.global_position.y=h
	eye.y=h
	actor(.0,.0,13,6,112,-6.,1.,-.069,.229,"walk",1.306,1.,Vector3.INF,
			{"lean":Vector2(.128,.036),"brows":Color(.335,.142,.0,.526),"pitch":-.161,"fixation":Color(.0,-.019,1.,.014)})
	var cam:=Transform3D(Basis(Y,.066)*Basis(X,.012)*Basis(Z,.082)*.866,Vector3(-.052,1.238,.393))
	hold_camera(cam)

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		run.call_deferred()
	elif OS.get_cmdline_user_args().has("bake"):
		push_error("A GPU is required to photograph the city")
		quit(1)
	else:
		var result:=verify(FileAccess.get_file_as_bytes(FILE))
		for id in IDS:
			result+=verify(FileAccess.get_file_as_bytes(path_for(id)))
		quit(result)

func path_for(id:String)->String:
	return "res://data/august_"+id+".bin"

func record(id:String)->void:
	current_id=id
	match id:
		"plate":mosaic()
		"echo":jump()
		"beacon":hill()
		"ticket":station()
		"reverse":reverse()
	g.figures.show()
	for i in 16:await process_frame
	await RenderingServer.frame_post_draw
	var img:=view.get_texture().get_image()
	var expected:=1 if id in ["ticket","reverse"] else 2
	print(id," • ",g.figures.motion.active," actors • worst hand error ",snappedf(reach_error*1000.,.01)," mm")
	if img.is_empty() or g.figures.motion.active!=expected or reach_error>.011:
		push_error("Check the staging for "+id)
		failed+=1
		return
	var jpg:=img.save_jpg_to_buffer(.955)
	if verify(jpg)!=0:
		failed+=1
		return
	frames[id]=jpg
	write_out(DIR+id+".jpg",jpg)

func write_out(path:String,bytes:PackedByteArray)->void:
	var dst:=FileAccess.open(path,FileAccess.WRITE)
	if not dst or not dst.store_buffer(bytes):
		failed+=1
		push_error("Could not save "+path)
		return
	dst.close()
	if FileAccess.get_file_as_bytes(path)!=bytes:failed+=1

func run()->void:
	await prepare(Vector2i(2016,1344))
	ready_props()
	portrait(13,.00471,.156)
	projectionist()
	for id in IDS:await record(id)
	if failed==0 and OS.get_cmdline_user_args().has("bake"):
		for id in IDS:write_out(path_for(id),frames[id])
	quit(failed)
