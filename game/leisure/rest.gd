extends RefCounted
## Roll out a woven throw along the local slope. The player stays at the
## original point while the camera reclines, breathes and returns to standing.
const Parts=preload("res://game/leisure/props.gd")
const FACING=preload("res://game/leisure/ride.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
var bed:Node3D
var feet:Node3D
var origin:=Transform3D.IDENTITY
var lying:=Transform3D.IDENTITY
var clock:=.0
var rising:=false
var yaw:=.0
var target:Vector3
var incline:=.0
var start_angle:=.0
var foliage:Array[ShaderMaterial]=[]

func under_branches(w:Walker,p:Vector2)->bool:
	# Leave room for the head and blanket under low crowns. The collision
	# grid contains trunks only and deliberately ignores shrubs.
	var centre:=Vector2i(floori(p.x/Flora.CELL),floori(p.y/Flora.CELL))
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			var cell:Dictionary=w.flora.cells.get(centre+Vector2i(x,z),{})
			for slot:int in cell:
				var k:=floori(float(slot)/Flora.VARS)
				if k not in [2,7,9]:continue
				var trees:PackedFloat32Array=cell[slot]
				for i in range(0,trees.size(),16):
					var d:=2.91 if k==2 else 1.42
					var r:=.45+d*trees[i+5]
					if p.distance_squared_to(Vector2(trees[i+3],trees[i+11]))<r*r:return true
	return false

func suitable(w:Walker,dir:Vector2)->bool:
	var p:=Town.v2(w.position)
	var side:=Vector2(-dir.y,dir.x)
	var lo:=INF
	var hi:=-INF
	var previous:=.0
	for i in 8:
		var s:=-.821+.261*i
		var m:=p+dir*s
		var y:=w.world.ground(m.x,m.y)
		if i>0 and absf(previous-y)>.093:return false
		previous=y
		lo=minf(y,lo)
		hi=maxf(y,hi)
		for j in [-1,0,1]:
			var q:Vector2=m+side*(.291*j)
			if not FACING.clear(w,q,w.position.y):return false
			if w.town.water_at(q.x,q.y)>w.position.y-.135:return false
			if w.town.lift(q.x,q.y,w.position.y)>.041:return false
			var h:=w.world.ground(q.x,q.y)
			if absf(h-y)>.078:return false
			if w.town.surface(q.x,q.y)!="grass":return false
	return hi-lo<.486

func begin(w:Walker,parent:Node3D)->bool:
	if under_branches(w,Town.v2(w.position)):return false
	var found:=false
	for delta:float in [.0,.49,-.49,.94,-.94,1.52,-1.52,PI]:
		yaw=w.yaw+delta
		if suitable(w,FACING.along(yaw)):
			found=true
			break
	if not found:return false
	origin=w.cam.global_transform
	start_angle=w.pitch
	w.vel=Vector2.ZERO
	w.zoom=.0
	var dir:=FACING.along(yaw)
	var p:=Town.v2(w.position)
	var head:=p-dir*.538
	var end:=p+dir*.807
	var y:=w.world.ground(head.x,head.y)
	target=Vector3(head.x,y+.337,head.y)
	incline=atan2(w.world.ground(end.x,end.y)-y,1.345)
	w.yaw=yaw
	w.pitch=.998+incline*.25
	rising=false
	clock=0.
	foliage.assign(w.flora.ground_mats)
	for mat in foliage:mat.set_shader_parameter("blanket",Vector4(p.x,p.y,dir.x,dir.y))
	decorate(w,parent)
	return true

func decorate(w:Walker,parent:Node3D)->void:
	bed=Node3D.new()
	bed.name="Woven throw"
	parent.add_child(bed)
	bed.position=w.position
	bed.rotation.y=yaw
	var k:=Parts.new()
	var colour:=Color("8a6151")
	var weave:=Color("bb9372")
	var dark:=Color("554940")
	# The cloth follows each 7 cm contour. Its small folds break the outline.
	for j in 35:
		for i in 21:
			var u:=(i-10)*.061
			var v:=(j-17)*.062-.14
			var q:=bed.transform*Vector3(u,0,v)
			var h:=w.world.ground(q.x,q.z)
			var rumple:=.0041*sin(27.*u+v*5.)+.0028*sin(41.*v-13.*u)
			var c:=colour
			if j%8==0 or i%8==2:c=weave
			elif j%8==1 or i%8==3:c=dark
			elif (j+1)%4==0 or (i+1)%4==0:c=Color("80554a")
			var normal:=Vector3(-.113*cos(27.*u+v*5.),1.,-.12*cos(41.*v-13.*u)).normalized()
			k.append(Vector3(u,h-w.position.y+.027+rumple,v),normal,c,Vector2(.94,.0))
			var a:=j*21+i
			if j>0 and i>0:k.face(a-22,a-1,a,a-21)
	# Short strands catch the light along the far edge.
	for i in 72:
		var x:=(i-35.5)*.0166
		var p:=k.p[roundi(clampf((x+.61)/.061,.0,20.))]
		p.x=x
		k.tube(p,p+Vector3(.007*sin(i),-.003,-.039-.011*cos(2.4*i)),.0023,weave,.0,.87,5)
	k.node(bed,"Throw")
	feet=Node3D.new()
	bed.add_child(feet)
	# Lower torso and legs form a continuous contour as you look down.
	var garment:=Color("566463")
	var denim:=Color("41505a")
	var light:=Color("718081")
	var waist:=Vector3(0.,terrain(w,Vector3.ZERO)+.126,.031)
	var shoulder:=Vector3(.0,.0,.326)
	shoulder.y=terrain(w,shoulder)+.124
	k.ellipsoid(shoulder,Vector3(.191,.096,.117),garment,.0,.856,Basis(R,incline),33,16)
	k.ellipsoid(shoulder+U*.021+B*.092,Vector3(.124,.064,.121),Color("354348"),.0,.883,Basis(R,incline),26,14)
	k.ellipsoid(waist,Vector3(.175,.088,.109),denim,.0,.881,Basis(R,incline),25,13)
	k.sleeve(shoulder,waist,[Vector2(-.03,.181),Vector2(.084,.194),Vector2(.301,.186),
		Vector2(.49,.178),Vector2(.698,.167),Vector2(.735,.172),Vector2(.813,.164),
		Vector2(.854,.173),Vector2(.948,.169),Vector2(.975,.164),Vector2(1.075,.152)],garment,.0,.886,30,.531)
	var zipper:=[]
	for i in 12:
		var u:=i/11.
		zipper.append(shoulder.lerp(waist,u)+U*lerpf(.107,.092,u))
	k.curve(zipper,.007,Color("3d4c50"),.01,.843,9)
	k.curve(zipper.duplicate().map(func(p:Vector3)->Vector3:return p+U*.008),.0014,light,.074,.624,5)
	for side:int in [-1,1]:
		var hip:=waist+Vector3(.079*side,.0,-.038)
		var knee:=Vector3(side*.147,.0,-.424)
		var ankle:=Vector3(side*.193,.0,-.929)
		knee.y=terrain(w,knee)+(.25 if side>0 else .132)
		ankle.y=terrain(w,ankle)+.109
		k.sleeve(hip,knee,[Vector2(-.101,.079),Vector2(.0,.092),Vector2(.17,.089),Vector2(.49,.083),
			Vector2(.712,.077),Vector2(.749,.078),Vector2(.83,.071),Vector2(.92,.075),Vector2(1.05,.069)],denim,.01,.873,23)
		var edging:=[]
		for j in 17:
			var u:=float(j)/16.
			var shift:=lerpf(.091,.071,u)
			edging.append(hip.lerp(knee,u)+Vector3(side*.656,.767,.0)*shift)
		k.curve(edging,.00325,Color("344551"),.0,.863,6)
		k.curve(edging.map(func(p:Vector3)->Vector3:return p+U*.0028),.00079,Color("a38c64"),.0,.853,6)
		k.ellipsoid(knee,Vector3(.073,.073,.085),denim,.0,.869,Basis(R,incline),20,12)
		k.sleeve(knee,ankle,[Vector2(-.036,.068),Vector2(.122,.063),Vector2(.28,.067),Vector2(.46,.064),
			Vector2(.638,.059),Vector2(.78,.05),Vector2(.81,.057),Vector2(.86,.053),Vector2(.889,.054),Vector2(.911,.045)],denim,.0,.858,21)
		k.tube(ankle+B*.076-U*.003,ankle,.042,Color("b1a891"),.0,.841,14)
		var f:=Basis(B,-side*(.356 if side==1 else .635))*Basis(R,1.368)
		var shoe:=Color("5a5044")
		k.ellipsoid(ankle+f*Vector3(0.,-.032,-.061),Vector3(.056,.026,.148),Color("c7baa5"),.0,.659,f,22,10)
		k.ellipsoid(ankle+f*Vector3(.002*side,.006,-.062),Vector3(.054,.045,.137),shoe,.01,.78,f,22,11)
		k.ellipsoid(ankle+f*Vector3(.0,.018,.009),Vector3(.051,.053,.079),Color("453d36"),.01,.829,f)
		k.ellipsoid(ankle+f*Vector3(0.,.039,-.068),Vector3(.034,.012,.072),shoe,.0,.83,f,20,10)
		for i in 6:
			var spot:=ankle+f*Vector3(0.,.06-i*.0021,-.027-i*.0173)
			var h:=f*Vector3(.027,.0,.006)
			k.tube(spot-h,spot+h,.0026,Color("d8c29d"),.01,.718,7)
			h=f*Vector3(-.027,-.0012,.006)
			k.tube(spot-h,spot+h,.0025,Color("d8c29d"),.01,.715,7)
		var arm:=Vector3(.351*side,.088,.107)
		arm.y+=terrain(w,arm)
		k.ellipsoid(shoulder+R*(.164*side),Vector3(.078,.075,.09),garment,.0,.862,Basis(R,incline),24,13)
		k.sleeve(shoulder+R*(.16*side),arm,[Vector2(-.04,.061),Vector2(.169,.071),Vector2(.52,.066),
			Vector2(.759,.059),Vector2(.89,.065),Vector2(1.,.056)],garment,.0,.853,16)
		k.ellipsoid(arm,Vector3.ONE*.056,garment,.0,.851)
		var wrist:=Vector3(.318*side,.089,-.171)
		wrist.y+=terrain(w,wrist)
		k.sleeve(arm,wrist,[Vector2(.00,.058),Vector2(.417,.055),Vector2(.626,.051),Vector2(.695,.057),
			Vector2(.8,.049),Vector2(.846,.05),Vector2(.891,.039),Vector2(1.,.038)],garment,.0,.859,16)
		var hand:=wrist-B*.046
		var glove:=Color("373e3e")
		k.ellipsoid(hand,Vector3(.052,.031,.072),glove,.01,.698)
		for j in 4:
			var root:=hand+R*((j-1.6)*side*.021)-B*.029
			var end:=root-B*(.083-.01*absf(1.-j))-R*side*.029
			k.curve([root,root.lerp(end,.48)-U*.005,end-U*.014],.0104,glove,.0,.741,8)
			k.ellipsoid(end-U*.014,Vector3.ONE*.0104,glove)
		k.ellipsoid(hand-R*side*.044+U*.001,Vector3(.016,.016,.047),glove,.0,.75,Basis(U,.34*side))
	k.node(feet,"Traveller")
	feet.hide()

func terrain(w:Walker,local:Vector3)->float:
	var q:=bed.transform*local
	return w.world.ground(q.x,q.z)-bed.position.y

func finish(w:Walker)->void:
	if rising:return
	rising=true
	lying=w.cam.global_transform
	clock=.0
	w.pitch=clampf(start_angle,-.36,.136)
	w.yaw=wrapf(w.yaw,-PI,PI)

func update(w:Walker,dt:float)->bool:
	clock+=dt
	var beat:=sin(w.breath*1.231)
	w.pitch=clampf(w.pitch,-.184,1.552)
	if rising:
		var up:=Transform3D(Basis.from_euler(Vector3(w.pitch,w.yaw,0.)),w.position+U*1.66)
		w.cam.global_transform=lying.interpolate_with(up,smoothstep(.0,1.06,clock))
		feet.visible=clock<.69
		return clock>=1.06
	var to:=Transform3D(Basis.from_euler(Vector3(w.pitch+beat*.0022,w.yaw,.017)),target+U*beat*.0048)
	var t:=smoothstep(.0,1.512,clock)
	feet.visible=clock>.26
	w.cam.global_transform=origin.interpolate_with(to,t) if t<1. else to
	return false

func clean()->void:
	for mat in foliage:mat.set_shader_parameter("blanket",Vector4.ZERO)
	foliage.clear()
	if is_instance_valid(bed):
		bed.hide()
		bed.queue_free()
	bed=null
	feet=null
