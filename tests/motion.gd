extends SceneTree
## Lightweight regression for the extra pose atlas and arm IK. No city build.
## Godot --headless --path . --script res://tests/motion.gd
const Figures=preload("res://game/citizens.gd")
const MODES:=["run","walk","sit","talk","listen","nod","wave","point","leash","read","photo","selfie","phone","call","cup","bag","watch","stretch","stroller","bike","wait","idle","ball","angler","on_bus"]
var figures:=Figures.new()
var motions:=0
var hands:=0
var maximum_error:=.0
var failures:=0
var max_leash:=.0
var max_bar:=.0
var max_handle:=.0
var max_rod:=.0
var max_rail:=.0
var max_foot:=.0
var max_pair:=.0

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<6:push_error(reason)
	failures+=1

static func posed(motion,index:int,at_bind:Vector3)->Vector3:
	var t:=motion.states as Image
	var pivot:=3+index*3+(1 if index>=6 else 0)
	var r:=t.get_pixel(pivot,motion.row)
	var g:=t.get_pixel(pivot+1,motion.row)
	var b:=t.get_pixel(pivot+2,motion.row)
	return Basis(Vector3(r.r,g.r,b.r),Vector3(r.g,g.g,b.g),Vector3(r.b,g.b,b.b))*at_bind+Vector3(r.a,g.a,b.a)

func chains(mode:String,kind:int,action:Dictionary)->void:
	var motion:=figures.motion
	for hand in 2:
		if motion.arm_mask&(1<<hand)==0:continue
		hands+=1
		var j:=motion.bind+hand*3
		var shoulder:=motion.carried(5+hand*8,motion.joints[j])
		for i in 3:
			var at:=motion.joints[j+i]
			var a:=posed(motion,hand*3+i,at)
			var b:=shoulder if i==0 else posed(motion,hand*3+i-1,at)
			var error:=a.distance_to(b)
			maximum_error=maxf(maximum_error,error)
			check(a.is_finite() and error<.0005,"Disconnected %d/%s arm %d bone %d"%[kind,mode,hand,i])
		var sign_x:=1. if hand==0 else -1.
		var local:=motion.joints[motion.bind+6]
		local.x*=-sign_x
		var model_grip:=posed(motion,hand*3+2,local+Vector3(-sign_x*.026,.005,.0)*motion.stature)
		if mode=="leash":
			max_leash=maxf(max_leash,model_grip.distance_to(motion.leash_grip()*motion.stature))
		elif mode=="bike":
			var steer:=Basis((motion.Props.HEAD-motion.Props.FRONT).normalized(),.231)
			var grip:=motion.Props.GRIP*Vector3(sign_x,1.,1.)
			var contact:=(motion.Props.FRONT+steer*(grip-motion.Props.FRONT))*motion.sizes[motion.bind>>3]
			max_handle=maxf(max_handle,model_grip.distance_to(contact))
		elif mode=="on_bus" and action.hold==1. and sign_x==action.side:
			max_rail=maxf(max_rail,(model_grip+Vector3.UP*motion.lift_y).distance_to(action.rail))
		elif mode=="angler":
			var bend:=motion.states.get_pixel(21,motion.row)
			var pivot:=Vector3.UP*bend.b
			var actual:=pivot+Basis(Vector3.UP,bend.g)*Basis(Vector3.RIGHT,bend.r)*(model_grip-pivot)
			var rod:=motion.rod_pose(kind,action)
			var target:=rod.origin
			if hand==0:
				var reel:=float(action.reel)
				var crank:=rod*Vector3(.086,-.091+.048*cos(reel),.055+.048*sin(reel))
				var care:=float(action.care)
				target=crank.lerp(Vector3(.16,1.185,.43)*motion.stature,care)+Vector3.RIGHT*(.055*motion.stature*sin(PI*care))
			var gap:=actual.distance_to(target)
			max_rod=maxf(max_rod,gap)
		elif mode=="stroller":
			var contact:=motion.Props.BAR*Vector3(sign_x,1.,1.)*clampf(motion.stature,.862,1.072)
			max_bar=maxf(max_bar,model_grip.distance_to(contact))

func foot_placement(action:Dictionary)->void:
	var motion:=figures.motion
	var person:=motion.bind>>3
	for side in 2:
		var j:=person*9+side*4
		var slot:=6+side*4
		var target:=motion.foot_target(person,side,action)
		for index in 3:
			var at:=motion.ankles[j+index]
			var a:=posed(motion,slot+index,at)
			var b:=motion.carried(0,at) if index==0 else posed(motion,slot+index-1,at)
			var error:=a.distance_to(b)
			maximum_error=maxf(maximum_error,error)
			check(a.is_finite() and error<.0005,"Disconnected leg %d/%d/%d"%[person,side,index])
		var toe:=motion.ankles[j+3]
		var point:=posed(motion,slot+3,toe)+Vector3.UP*motion.lift_y
		var expected:=target*(toe-motion.ankles[j+2])
		max_foot=maxf(max_foot,point.distance_to(expected))

func pair_contact(a:int,b:int,t:float,width:float,tilt:=.0)->void:
	var motion:=figures.motion
	var h:=maxf(figures.heights[a],figures.heights[b])
	var level:=h*(.548 if maxi(a,b)>=23 else .543)+.012*sin(t*6.7)
	var slope:=tilt*.061*cos(TAU*t)
	var common:=Vector3(.0,level+absf(slope)*.5,.112+.034*sin(t*4.5))
	var grip:=Vector3.ZERO
	for side in 2:
		var person:=a if side==0 else b
		var yaw:=tilt*(.09+.112*sin(TAU*t+side*.83))
		var orientation:=Basis(Vector3.UP,yaw)
		var origin:=(side-.5)*Vector3(width,slope,.064+tilt*.076*sin(TAU*t))
		var action:={"mode":"talk" if t>.5 else "walk","joint_hold":1.,"joint_target":orientation.transposed()*(common-origin),
			"joint_forward":orientation.transposed()*Vector3.BACK}
		figures.draw(origin,yaw,fposmod(t+.148*side,1.),person,4,1.,1.,.0,1,false,person+1,action)
		check(motion.paired_hand==side and motion.arm_mask&(1<<side)!=0,"Inactive clasp")
		var s:=1. if side==0 else -1.
		var local:=motion.joints[motion.bind+6]
		local.x*=-s
		var at:=origin+orientation*posed(motion,side*3+2,local+Vector3(-s*motion.CLASP_RADIUS,.005,.0)*motion.stature)
		var plane:=motion.states.get_pixel(21,motion.row)
		var target:Vector3=action.joint_target
		check(absf(plane.a-s)<.00001 and absf(plane.r*target.x+plane.g*target.z+plane.b)<.00001,"Contact plane displaced")
		if side==0:grip=at
		else:
			var gap:=grip.distance_to(at)
			max_pair=maxf(max_pair,gap)
			check(gap<.012,"Clasp gap %d/%d at %.3f, width %.3f, error %.2f mm"%[a,b,t,width,gap*1000.])

static func fishing(t:float)->Dictionary:
	# Backswing, release, bobber watch, strike, landing and return.
	const P:=Vector4(.18,.0,.0,.0)
	const SHOTS:=[P,Vector4(1.86,-.11,1.,.0),Vector4(.35,.02,.0,1.),P,Vector4(1.02,-.16,.0,.0),
		Vector4(.63,-.117,.0,.0),Vector4(1.295,-.055,.0,.0),Vector4(.48,.01,.0,.8),P]
	const LIFT:=[.0,.0,.0,.0,1.,.463,.61,.0,.0]
	const CARE:=[.0,.0,.0,.0,.0,.0,1.,.0,.0]
	var beat:=clampf(7.*t,.0,7.99)
	var i:=floori(beat)
	var u:=smoothstep(.0,1.,beat-i)
	var p:Vector4=SHOTS[i].lerp(SHOTS[i+1],u)
	return {"rod_pitch":p.x,"rod_yaw":p.y,"cast":p.z,"flick":p.w,
		"hook":lerpf(LIFT[i],LIFT[i+1],u),"reel":TAU*1.6*t,"care":lerpf(CARE[i],CARE[i+1],u)}

func preview(mode:String,kind:int,t:float,i:int)->void:
	var sit:=mode=="read" or mode=="sit" and t>=1.
	var pace:=1. if mode in ["run","stroller","leash","walk","cup","bag"] else .0
	var action:={"mode":mode,"time":t*5.,"gaze":(t-.5)*.8,"amount":.5 if i==2 else 1.,"run":1. if mode=="run" else .0,
		"sit":t if mode=="sit" else (1. if sit else .0),"speaking":.5 if mode=="talk" else .0}
	if mode=="on_bus":
		var side:=1. if kind%2 else -1.
		action.side=side
		var size:=figures.heights[kind]/1.748
		action.rail=Vector3(side*.312,1.182+.161*t,.294)*size
		action.stair=1.
		action.foot_l=Vector3(.104,.129+.108*sin(t*PI),.105)*size
		action.foot_r=Vector3(-.104,-.074,-.105)*size
		action.foot_l_pitch=.176*sin(t*PI)
		action.foot_r_pitch=-.069*sin(t*PI)
		action.support=(Vector3.UP+Vector3.BACK*(t*.392)).normalized()
		action.hold=minf(1.,t*4.)
	if mode=="ball":action.strike=t
	if mode=="angler":action.merge(fishing(t))
	if mode=="bike":
		action.steer=.231
		action.distance=4.2*t
		action.speed=3.*t
	figures.draw(Vector3(i*.87,.0,.0),.35,t,kind,(i*7)%16,1.,pace,.0,1,sit,i+1,action)
	motions+=1
	chains(mode,kind,action)
	if mode=="on_bus":foot_placement(action)

func working_elbows()->void:
	# Both grips stay put while a groundskeeper moves one elbow at a time.
	# A reused dictionary must leave all unrelated roles alone.
	var m:=figures.motion
	var base:={"lean":.19,"twist":.12,"trade_l":Vector3(.158,1.203,.387),
		"trade_r":Vector3(-.105,1.095,.421),"speaking":.57,"mouth":Vector2(.713,-.25)}
	for mode in ["keeper","vendor","customer"]:
		var left:=Vector3.ZERO
		var right:=Vector3.ZERO
		for mask in 4:
			figures.reset()
			m.clock=3.12
			var action:=base.duplicate()
			action.mode=mode
			if mask&1:action.elbow_l=Vector3(.938,-.75,-.303)
			if mask&2:action.elbow_r=Vector3(-.789,-.644,-.473)
			figures.draw(Vector3.ZERO,.0,.114,0,2,1.,.0,.0,1,false,7212,action)
			var l:=posed(m,1,m.joints[m.bind+1])
			var r:=posed(m,4,m.joints[m.bind+4])
			if mask==0:
				left=l
				right=r
			check((l.distance_to(left)>.001)==(mode=="keeper" and (mask&1)!=0),"Wrong left elbow hint")
			check((r.distance_to(right)>.001)==(mode=="keeper" and (mask&2)!=0),"Wrong right elbow hint")
			check(action.contact_l.distance_to(base.trade_l)<.0001 and action.contact_r.distance_to(base.trade_r)<.0001,"Tool slipped on elbow adjustment")
			check(m.states.get_pixel(2,m.row).g<=1.,"Tool received a sphere grip")
			var encoded:=m.states.get_pixel(1,m.row).b
			check(encoded<.0 and absf(fposmod(-encoded,2.)-.713)<.00003,"Working gesture overwrote speech")
			figures.show()

func ball_grip()->void:
	# Solve the sphere centre through the wrist, torso, squat and scale just
	# as the vertex shader does. A larger person still picks up the same ball.
	var m:=figures.motion
	var maximum:=.0
	for season in 3:
		figures.cool=1. if season>0 else .0
		figures.winter=1. if season==2 else .0
		for i:int in [0,1,3,5]:
			for size:float in [.956,1.,1.053]:
				var unit:=figures.heights[i]/1.748
				var actor:={"xz":Vector2.ZERO,"body_yaw":.0,"size":size,"look":.0,"y":.0,"age":1.}
				var game:={"a":actor,"height":size*unit,"pickup":Vector3(-.215*unit*size,.043,.327*unit*size),"stage":"collect"}
				for frame:float in [.923,1.34,1.864]:
					figures.reset()
					var style:={}
					game.time=frame
					preload("res://game/residents/fetch_pose.gd").pose(game,actor,style)
					figures.draw(Vector3.UP*.006,.0,.0,i,13,size,.0,.0,0,false,7230,style)
					var grip:=m.states.get_pixel(2,m.row)
					check(grip.g>4. and grip.g<=5. and grip.r<=1.,"Sphere grip in wrong hand")
					var ground:=smoothstep(.193,.396,-m.lift_y)
					var centre:=m.joints[m.bind+6]+Vector3(1.21-.21*ground,-.72*ground,.0)*(.043/size)
					var torso:=m.states.get_pixel(21,m.row)
					var pivot:=Vector3.UP*torso.b
					var turn:=Basis(Vector3.UP,torso.g)*Basis(Vector3.RIGHT,torso.r)
					var world:=m.m*(pivot+turn*(posed(m,5,centre)-pivot)+Vector3.UP*m.lift_y)
					maximum=maxf(maximum,world.distance_to(game.person*style.contact_r))
					if frame<1.:maximum=maxf(maximum,world.distance_to(game.pickup))
					figures.show()
	check(maximum<.0005,"Ball does not follow palm")
	print("Maximum ball grip error %.4f mm"%(maximum*1000.))

func instance_data()->void:
	# The upper person ids must not spill into another season or into the
	# umbrella bit. A rounded phase must never advance into a neighbour's row.
	figures.cool=1.
	figures.winter=1.
	figures.rain=.0
	figures.reset()
	for i in figures.motion.ACTIVE:
		var kind:=i%figures.variants
		var art:=kind*16+15+1024
		var group:=(kind+2*figures.variants)*5
		figures.draw(Vector3.ZERO,.0,.999999,kind,15,1.,1.,.0,0,false,79000+i,{"mode":"walk"})
		var packed:Color=figures.waiting[group].back()[2]
		check(floori(packed.r)==i+1 and floori(packed.g)==art,"Pose or person id wrapped")
	figures.show()
	figures.reset()
	figures.rain=1.
	figures.draw(Vector3.ZERO,.0,.184,0,0,1.,.3,.0,0,false,2076,{"mode":"wave"})
	check(figures.motion.umbrella and figures.motion.arm_mask==3 and figures.motion.curl.x<-.99,"Wet greeting lost umbrella")
	figures.draw(Vector3.ZERO,.0,.184,0,0,1.,.3,.0,0,false,2077,{"mode":"bike"})
	check(not figures.motion.umbrella and figures.motion.arm_mask==3,"Busy hand got umbrella")
	figures.show()
	figures.rain=.0
	for angle in [-.79,.16,.28]:
		figures.reset()
		figures.draw(Vector3.ZERO,.0,.184,2,1,1.,.0,.0,0,false,5142,{"mode":"point","point_yaw":angle})
		check(figures.motion.arm_mask==2,"A turning guide swapped pointing hands")
		figures.show()
	var stale:=Figures.Motion.new()
	var mismatch:=Image.create(1,1,false,Image.FORMAT_RGBAF)
	check(not stale.setup(mismatch,figures.variants,figures.seasons,48,32,16,figures.heights,{"skin":null}),"Stale atlas accepted")

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	figures.build(stage)
	if not figures.motion.enabled:
		push_error("Missing or stale movement library")
		quit(1)
		return
	for kind in figures.variants:
		check(figures.stride(kind,1.)>figures.stride(kind),"Run is shorter than walk")
		for season in 3:
			figures.cool=1. if season>0 else .0
			figures.winter=1. if season==2 else .0
			for i in 8:
				figures.reset()
				for j in MODES.size():preview(MODES[j],kind,i/7.,j)
				figures.show()
				check(figures.motion.active==MODES.size(),"Not all poses active")
	for season in 3:
		figures.cool=1. if season>0 else .0
		figures.winter=1. if season==2 else .0
		for i in 12:
			figures.reset()
			for pair in [Vector2i(0,5),Vector2i(11,18),Vector2i(17,15),Vector2i(9,4),Vector2i(7,22),Vector2i(24,0),Vector2i(13,25),Vector2i(26,12),Vector2i(5,27)]:
				for width in [.712,.819,.908]:
					pair_contact(pair.x,pair.y,i/12.,width)
					pair_contact(pair.x,pair.y,i/12.,width,1.)
			figures.show()
	check(max_foot<.0005,"Boarding step slipped")
	print("Maximum foot target error %.3f mm, hand clasp gap %.2f mm"%[max_foot*1000.,max_pair*1000.])
	check(max_leash<.01 and max_bar<.012 and max_handle<.012 and max_rod<.012 and max_rail<.012,"Grip alignment")
	print("Maximum boarding handrail grip error %.2f mm"%(max_rail*1000.))
	print("Maximum fishing rod and reel grip error %.2f mm"%(max_rod*1000.))
	working_elbows()
	ball_grip()
	instance_data()
	print("Maximum bicycle grip error at a turn %.2f mm"%(max_handle*1000.))
	print("Motion test ",motions," poses, ",hands," IK chains, joint error %.4f mm, grip gap %.1f mm, pram gap %.1f mm"%[maximum_error*1000.,max_leash*1000.,max_bar*1000.])
	var start:=Time.get_ticks_usec()
	for i in 120:
		figures.reset()
		for j in 35:
			var mode:String=MODES[j%MODES.size()]
			var action:={"mode":mode,"time":i*.016,"gaze":.32,"amount":1.}
			figures.draw(Vector3(j*.87,.0,.0),.31,i*.017,j%figures.variants,j%16,1.,.72,.0,2,false,j,action)
		figures.show()
	print("35 visible residents on CPU, mixed gestures %.3f ms/frame"%((Time.get_ticks_usec()-start)/120000.))
	print("Motion failures ",failures)
	quit(0 if failures==0 else 1)

