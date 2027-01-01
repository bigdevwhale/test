extends "res://tests/novella_company_roll.gd"
## Two synchronised camera angles, using the same cast and props as the stills.
## Render only. Nothing here is loaded by a normal walk.
const Craft=preload("res://game/stories/theatre/craft.gd")
const STOP:=Vector2(291.96,299.04)
const DATA:="res://data/august_seven.bin"
const FPS:=16
const LENGTH:=7
const TOTAL:=FPS*LENGTH
const WIDTH:=800
const OUT:="res://build/novellas/last/"
const CONTACT:=[2.,2.3125,3.1875]
var cabin:Node3D
var warm:OmniLight3D
var cool:OmniLight3D
var direct:OmniLight3D
var bulbs:Array[OmniLight3D]=[]
var mounted:Transform3D
var key_light:OmniLight3D
var sill:=Craft.new()
var blink:Array[StandardMaterial3D]=[]
var height:=.0
var max_error:=.0

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(verify_movie())
	else:run.call_deferred()

func verify_movie()->int:
	var file:=FileAccess.open(DATA,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="NINA":return 1
	var rate:=file.get_32()
	var count:=file.get_32()
	if rate!=FPS or count!=TOTAL:return 1
	for i in count:
		var photo:=Image.new()
		if photo.load_jpg_from_buffer(file.get_buffer(file.get_32()))!=OK or photo.get_size()!=Vector2i(WIDTH*2,WIDTH):return 1
	print("Moscow time 20:54. ",count," double exposures, ",rate," fps")
	return int(file.get_position()!=file.get_length())

func lamp(in_room:Node3D,source:OmniLight3D,at:Vector3,tone:Color,radius:float,power:float)->void:
	in_room.add_child(source)
	source.position=at
	source.light_color=tone
	source.omni_range=radius
	source.light_energy=power
	source.omni_attenuation=1.05
	source.light_specular=.48

func living_room()->void:
	cabin=Node3D.new()
	warm=OmniLight3D.new()
	cool=OmniLight3D.new()
	direct=OmniLight3D.new()
	key_light=OmniLight3D.new()
	g.add_child(cabin)
	var h:=sill
	var ivory:=h.PINE
	var wall:=Color("31504e")
	var rim:=Color("935335")
	var top:=.908
	h.box(Vector3(.0,top-.037,.063),3.12,.074,.334,ivory)
	h.box(Vector3(.0,top-.081,.067),3.08,.031,.326,h.CEDAR)
	h.box(Vector3(.0,.214,.0),4.,1.23,.117,wall)
	h.box(Vector3(.0,2.966,.0),4.,.619,.117,wall)
	h.box(Vector3(.0,.957,.0),3.,.107,.097,ivory)
	h.box(Vector3(.0,2.652,.0),3.,.117,.097,ivory)
	for x:float in [-1.46,-.72,.593,1.44]:
		h.box(Vector3(x,1.776,-.018),.071,1.685,.099,ivory)
		for edge:float in [-1.,1.]:
			h.box(Vector3(x+.044*edge,1.776,-.018),.023,1.687,.062,rim)
			h.box(Vector3(x+.039*edge,1.776,.046),.014,1.675,.019,h.OAK)
		h.box(Vector3(x,1.776,.05),.005,1.648,.012,h.OAK)
	for x:float in [-.696,.62]:
		h.box(Vector3(x,1.436,.048),.015,.084,.013,h.BRASS)
		h.rod(Vector3(x,1.437,.048),Vector3(x,1.437,.101),.007,h.BRASS)
		h.rod(Vector3(x,1.437,.101),Vector3(x,1.358,.101),.009,h.BRASS)
	for i in 2:
		var v:=Vector3(.318,.954+i*.031,.096)
		h.box(v,.191,.025,.137,h.RED if i==0 else wall,Basis(Y,.237-i*.34))
		h.box(v+Vector3(.0,.001,.005),.182,.016,.138,h.PINE,Basis(Y,.237-i*.34))
	# Projector parts, a tea glass, curtains and wall photographs.
	h.rod(Vector3(.045,.911,.083),Vector3(.045,1.024,.083),.039,h.INK,24)
	for i in 3:
		h.rod(Vector3(.045,.933+i*.032,.083),Vector3(.045,.938+i*.032,.083),.041,h.ZINC,24)
	h.box(Vector3(-2.082,1.22,1.19),.08,3.65,4.76,wall)
	h.box(Vector3(.0,1.27,3.37),5.31,3.9,.091,wall)
	h.box(Vector3(.0,2.82,1.48),5.31,.1,3.8,h.OAK)
	h.box(Vector3(.0,-.038,1.48),5.31,.089,3.84,h.CEDAR)
	for i in 6:
		var p:=Vector3(-2.021,1.388+(i%2)*.51,.291+floori(i*.5)*.436)
		h.box(p,.045,.36,.33,h.VARNISH)
		h.box(p+X*.028,.012,.327,.302,h.PINE)
		var picture:=MeshInstance3D.new()
		var mesh:=QuadMesh.new()
		mesh.size=Vector2(.248,.231)
		picture.mesh=mesh
		picture.position=p+X*.04
		picture.rotation.y=PI*.5
		var finish:=StandardMaterial3D.new()
		finish.roughness=.47
		finish.albedo_texture=preload("res://game/ui/stills.gd").new().still(["water","rail","lights","plate","brook","beacon"][i])
		finish.albedo_color=Color("f9d5a5")
		picture.material_override=finish
		cabin.add_child(picture)
	for i in 10:
		var x:=-.77-float(i)*.041
		h.rod(Vector3(x,2.871,.067+sin(i*4.3)*.035),Vector3(x-.124,.974,.14+sin(i*4.3)*.064),.049,Color("d4a972" if i%2==0 else "b07047"),12)
	h.box(Vector3(-1.06,.394,1.713),1.31,.746,.594,h.CEDAR)
	h.box(Vector3(-1.06,.795,1.713),1.36,.068,.62,h.VARNISH)
	for i in 12:
		var x:=-1.52+.049*i
		var b:=.113+.046*sin(i*7.26)
		h.box(Vector3(x,.85+b,1.505),.046,b*2.,.247,[wall,h.RED,h.OAK,h.INK][i%4])
		h.box(Vector3(x,.923,1.376),.049,.011,.009,h.BRASS)
	var shade:=Vector3(-1.157,1.502,1.179)
	h.rod(shade-Y*.71,shade,.019,h.BRASS)
	h.rod(shade-Y*.718,shade-Y*.693,.126,h.BRASS)
	h.rod(shade-Y*.117,shade+Y*.165,.171,h.LIGHT,44)
	for i in 2:h.rod(shade-Y*(.139-i*.28),shade-Y*(.117-i*.28),.18,rim,48)
	h.finish(cabin)
	h.coat(h.LIGHT).emission_energy_multiplier=2.27
	lamp(cabin,warm,shade+X*.21,Color("ffad70"),3.42,1.13)
	# At the window the body occludes the table light. Keep the warm
	# contour on the shoulder without shining through a bent arm.
	warm.shadow_enabled=true
	warm.shadow_bias=.013
	warm.shadow_normal_bias=.37
	warm.light_size=.089
	warm.light_specular=.191
	lamp(cabin,cool,Vector3(.85,1.97,-.318),Color("b3d9ff"),3.74,.44)
	lamp(cabin,direct,Vector3(.07,1.83,-.333),Color("ffd092"),1.92,.36)
	lamp(cabin,key_light,Vector3(.752,1.64,.211),Color("ffe2bd"),2.6,.141)
	for i in 7:
		var bulb:=OmniLight3D.new()
		lamp(cabin,bulb,Vector3(-2.87+i*1.14,2.281+.047*(i-3)*(i-3),-15.91),Color("ffad47"),1.79,.0)
		bulbs.append(bulb)
		var m:=MeshInstance3D.new()
		var shell:=SphereMesh.new()
		shell.radius=.043
		shell.height=.086
		m.mesh=shell
		m.position=bulb.position
		var color:=StandardMaterial3D.new()
		m.material_override=color
		color.albedo_color=Color("763913")
		color.emission_enabled=true
		color.emission=Color("ffb55d")
		blink.append(color)
		cabin.add_child(m)
		h.rod(m.position,m.position+Y*.1,.024,h.BLACK)
		if i>0:h.rod(bulbs[i-1].position+Y*.1,m.position+Y*.1,.009,h.INK)
	for x:float in [-2.87,3.97]:
		h.rod(Vector3(x,-1.,-15.91),Vector3(x,3.041,-15.91),.046,h.OAK,16)
	h.finish(cabin)

func locate(pos:Vector2,degrees:float,hour:float)->void:
	current_id="ticket"
	place(pos,degrees,hour,1.44,1.58,1.531,27.,.0,.085,.0)
	mounted=base
	cabin.global_transform=base
	g.walker.put(pos.x,pos.y,heading,.0)
	# Keep the tripod and props on the same local datum on the slight slope.
	var screen:=base*Vector3(.0,.0,-3.78)
	mounted.origin.y=g.world.ground(screen.x,screen.z)+g.town.lift(screen.x,screen.z)
	cabin.global_transform=mounted
	base=mounted
	height=g.figures.heights[13]
	bouncing.light_color=Color("ffd6ab")
	bouncing.omni_range=5.

func bob(t:float,hit:float,spread:float)->float:
	var x:=(t-hit)/spread
	return exp(-x*x)

func walk(t:float)->void:
	# Two slower strides at the sound. Integrate the same pace curve into
	# root motion and gait phase, so the planted foot stays on the ground.
	var pause:=smoothstep(1.82,2.54,t)*(1.-smoothstep(3.76,4.53,t))
	var at:=.0
	for i in 100:
		var u:float=t*(i+.5)*.01
		at+=t*.01*1.229*(1.-.94*smoothstep(1.82,2.54,u)*(1.-smoothstep(3.76,4.53,u)))
	var yaw:=deg_to_rad(174.4)-.041*sin(.91*t)
	var p:=Vector3(-.421+.098*at,.0,-3.72-.995*at)
	var w:=base*p
	w.y=g.world.ground(w.x,w.z)+g.town.lift(w.x,w.z)
	var h:=Transform3D(Basis(Y,heading+yaw),w)
	var phase:float=fposmod(.342+at/g.figures.strides[6],1.)
	var pace:=1.-pause*.9
	var action:={"mode":"walk","gaze":-.077-pause*.665,"pitch":-.274*pause-.008,"amount":.86,"time":t+5.73,"clock":t+5.73,"smile":.0}
	g.figures.draw(w,heading+yaw,phase,6,7,1.,pace,.0,0,false,97,action)
	var swing:=sin(phase*TAU)*pace
	rack=Transform3D.IDENTITY
	var pack:=Transform3D(Basis(Y,1.582)*Basis(Z,.027+.082*swing),Vector3(-.425,.304+.018*cos(phase*TAU*2.)*pace,.044+.088*swing))
	grasp=pack*Y*.542
	var m=g.figures.motion
	var grip:=Vector3(.716,-.59,.18)
	var elbow:=Vector3(-.621,-.687,-.487)
	var target:Vector3=m.hold(1,grasp,grip,pack.basis.x,.823,1.,elbow,.014)
	grasp=target
	# Her wrist tilts away when the right knee comes through.
	# Keep the handle planted and give the lower corner clearance.
	pack.basis=Basis(Z,-.124-.02*swing)*pack.basis
	pack.origin=target-pack.basis*Y*.542
	prop.global_transform=h*pack
	support(1,grip,pack.basis.x,elbow,.823)
	bouncing.global_position=w+base.basis*Vector3(-1.54,1.87,.94)
	bouncing.light_energy=1.04
	for i in 7:
		var u:=smoothstep(3.51+i*.38,3.722+i*.38,t)
		bulbs[i].light_energy=1.02*u
		blink[i].emission_energy_multiplier=9.1*u

func inside(t:float)->void:
	var lift:=smoothstep(.42,1.52,t)*(1.-smoothstep(3.43,5.51,t))
	var strike:=.0
	for k:float in CONTACT:strike+=bob(t,k,.056)
	var answer:=smoothstep(3.38,4.52,t)
	var look:=smoothstep(4.24,5.97,t)
	var turn:=-.915*look+.081
	var age:=113.71+t
	var lean:=.054+.042*lift-.063*look
	var hand:=Vector3(.188,1.149+lift*.367,.258-.153*lift-.067*strike+.032*sin(3.37*t)*(1.-lift))
	var roll:=.044+.057*answer+.005*sin(4.64*t)
	var jaw:=.055+look*.173*(.41+.34*sin(t*16.83)+.25*sin(t*24.91))
	actor(-.084,.47,13,6,112,163.,.085+.615*answer,roll,jaw,"walk",age,1.,hand,
		{"lean":Vector2(lean,-.045*lift),"gaze":-.155+turn,"pitch":.124-.107*answer+.025*sin(t*2.15),
		"brows":Color(.17+.224*lift,.155,.0,.324),"fixation":Color(.0,.0,1.,.026)})
	support(1,Vector3(.035,.904,-.374),-X,Vector3(.382,-.81,.474),.836)
	max_error=maxf(max_error,reach_error)

func set_lens(where:Vector3,aim:Vector3,fov:float,t:float)->void:
	eye=base*where
	var point:=base*aim
	lens.fov=fov
	lens.look_at_from_position(eye,point,Y)
	lens.rotate_object_local(Z,.0031*sin(t*4.9)+.0051*cos(2.4*t))
	g.walker.cam.fov=fov
	g.walker.cam.global_transform=lens.global_transform

func view_at(t:float,angle:int)->void:
	var u:=smoothstep(.0,7.,t)
	if angle==1:
		var from:=Vector3(1.497-.147*u,1.592+.011*sin(2.6*t),.134+.177*u)
		var to:=Vector3(.0,height*.885-.018+.019*u,.213+.126*u)
		set_lens(from,to,34.21-5.7*u,t)
	else:
		var from:=Vector3(-.647+.087*u,1.58+.027*cos(2.6*t),-.152)
		var to:=base.affine_inverse()*prop.global_position
		to+=Vector3(-.075,.68,.0)
		to.x=-.077+.135*u
		set_lens(from,to,32.1-9.83*u,t)

func take(t:float,angle:int,f:int)->Image:
	g.figures.reset()
	g.figures.motion.clock=t+11.17
	reach_error=.0
	walk(t)
	inside(t)
	view_at(t,angle)
	g.figures.show()
	for k in f:await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(OUT)
	var snap:=args.has("preview")
	var location:=args.has("location")
	var a:=args[0] if not args.is_empty() else "test"
	var where:=STOP
	var yaw:=-37.1
	var hour:=19.86
	if args.size()>=6:
		where=Vector2(float(args[2]),float(args[3]))
		yaw=float(args[4])
		hour=float(args[5])
	await prepare(Vector2i(WIDTH,WIDTH))
	ready_props()
	portrait(13,.0021,.156)
	projectionist()
	living_room()
	if location:
		var scenes:=[Vector3(18.23,66.08,8.),Vector3(18.23,66.08,73.),Vector3(18.23,66.08,151.),
				Vector3(291.96,299.04,-43.6),Vector3(-26.87,718.,-133.),Vector3(87.6,811.9,46.77),
				Vector3(339.8,-175.37,-91.),Vector3(-42.,57.,-116.),Vector3(287.,293.,-45.5)]
		for i in scenes.size():
			var p:Vector3=scenes[i]
			locate(Vector2(p.x,p.y),p.z,hour)
			var left:=await take(.63,0,9)
			left.save_jpg(OUT+a+"first"+str(i)+".jpg",.965)
			var right:=await take(5.96,0,4)
			right.save_jpg(OUT+a+"far"+str(i)+".jpg",.965)
		locate(where,yaw,hour)
		for f in [0,32,63,105]:
			var image:=await take(float(f)/FPS,1,7)
			image.save_jpg(OUT+a+"profile"+str(f)+".jpg",.965)
	elif snap:
		locate(where,yaw,hour)
		for f in [0,19,32,42,51,61,83,104]:
			for view_angle in 2:
				var picture:=await take(float(f)/FPS,view_angle,7)
				picture.save_jpg(OUT+a+"_"+str(f)+"_"+str(view_angle)+".jpg",.978)
	elif args.has("bake"):
		locate(where,yaw,hour)
		# Two passes prevent temporal effects bleeding from one lens to the other.
		for view_angle in 2:
			for f in TOTAL:
				var frame:=await take(float(f)/FPS,view_angle,14 if f==0 else 2)
				if frame.get_size()!=Vector2i(WIDTH,WIDTH):failed+=1
				frame.save_png(OUT+"lens"+str(view_angle)+"_"+str(f)+".png")
				if f%16==0:print("Camera ",view_angle," frame ",f)
		if failed==0:
			var stream:=FileAccess.open(OUT+"screen.bin",FileAccess.WRITE)
			stream.store_buffer("NINA".to_ascii_buffer())
			stream.store_32(FPS)
			stream.store_32(TOTAL)
			var sheet:=Image.create(WIDTH*2,WIDTH,false,Image.FORMAT_RGB8)
			for i in TOTAL:
				for side in 2:
					var item:=Image.load_from_file(OUT+"lens"+str(side)+"_"+str(i)+".png")
					item.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(item,Rect2i(0,0,WIDTH,WIDTH),Vector2i(WIDTH*side,0))
				var photo:=sheet.save_jpg_to_buffer(.906)
				stream.store_32(photo.size())
				stream.store_buffer(photo)
			stream.close()
			print("Compiled ",TOTAL," double frames")
	print("Window hand reach error ",snappedf(max_error,.0001))
	quit(failed)
