extends SceneTree
## Lightweight numerical checks for the acoustic guitar and both arms.
## --headless --path . --script res://tests/guitar.gd
const Guitar=preload("res://game/residents/guitar.gd")
const Pose=preload("res://game/residents/guitar_pose.gd")
const Figures=preload("res://game/citizens.gd")
const Poses=preload("res://tests/motion.gd")
const CHORDS:=[[-1,0,2,2,1,0],[-1,3,2,0,1,0],[-1,-1,0,2,3,2],[0,2,2,0,0,0],[3,2,0,0,0,3],[-1,0,2,2,2,0],[-1,-1,0,2,3,1],[0,2,2,1,0,0]]
var figures:=Figures.new()
var guitar:=Guitar.new()
var p:={"models":figures}
var stage:=Node3D.new()
var errors:=0
var count:=0
var max_gap:=.0
var max_wrist:=Vector2.ZERO
var max_hit:=.0
var jump:=.0

func _initialize()->void:
	call_deferred("test")

func check(valid:bool,what:String)->void:
	if valid:return
	if errors<6:push_error(what)
	errors+=1

func validate_frets()->void:
	for item in CHORDS:
		var chord:=PackedInt32Array(item)
		var contacts:=Pose.layout(chord)
		var strings:=Pose.fingers(chord)
		for s in 6:
			if chord[s]<=0:continue
			var matched:=false
			for i in 4:
				if strings[i]!=s:continue
				var pt:=contacts[i]
				var n:=chord[s]
				matched=pt.x>Pose.fret(n) and pt.x<Pose.fret(n-1) and absf(pt.y-Pose.string_y(s,pt.x))<.0001
			check(matched,"Finger misses string %d"%s)

func geometry(node:MeshInstance3D)->int:
	var arrays:=node.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for i in positions.size():
		check(positions[i].is_finite() and normals[i].is_finite(),"Invalid guitar vertices")
	for i in indices:check(i>=0 and i<positions.size(),"Guitar index out of bounds")
	return indices.size()/3

func pose(a:Dictionary,k:int,chord:int,time:float,last:PackedVector3Array)->PackedVector3Array:
	var style:={"gaze":-.22,"pitch":.09,"mouth":Vector2(.44,.16)}
	var phase:=(k%17)/8.-1.
	var event:={"time":time,"play":1. if k<34 else .0,"attack":phase,"direction":1 if k<17 else -1,
		"force":1.,"lift":.83 if k==33 else .0,"greet":1. if k==35 else .0,"attention":1. if k>=34 else 0.,
		"grip":PackedInt32Array(CHORDS[chord]),"next_grip":PackedInt32Array(CHORDS[(chord+1)%CHORDS.size()]),
		"change":smoothstep(15.,22.,k)}
	var motion:=figures.motion
	var unit:float=figures.heights[a.kind]/1.748
	figures.reset()
	motion.clock=time
	guitar.pose(p,a,style,event)
	figures.draw(Vector3.UP*.006,a.look,.044,a.kind,a.dye,a.size,.0,.0,1 if k%4==0 else 0,false,77392,style)
	guitar.draw(p,a,style,300. if k%4==0 else 1.)
	guitar.finish()
	check(guitar.actor.visible and guitar.near.visible==(k%4!=0),"LOD mismatch")
	var controls:=motion.states.get_pixel(2,motion.row)
	check(controls.r>6. and controls.g>6.,"Specialised hands not active")
	check(motion.states.get_pixel(1,motion.row).b<.0,"Performance lost voice timing")
	var torso:=motion.states.get_pixel(21,motion.row)
	var pin:=Vector3.UP*torso.b
	var turn:=Basis(Vector3.UP,torso.g)*Basis(Vector3.RIGHT,torso.r)
	var to_body:=Transform3D(turn,pin-turn*pin)
	var now:=PackedVector3Array()
	for h in 2:
		var j:=h*3
		var b:=motion.bind+j
		var origin:=Poses.posed(motion,j,motion.joints[b])
		var elbow:=Poses.posed(motion,j+1,motion.joints[b+1])
		var wrist:=Poses.posed(motion,j+2,motion.joints[b+2])
		var finger:=Poses.posed(motion,j+2,motion.joints[b+2]-Vector3.UP*.1)
		var flex:=rad_to_deg((finger-wrist).angle_to(wrist-elbow))
		max_wrist[h]=maxf(max_wrist[h],flex)
		var actual:=motion.joints[motion.bind+6]
		if h==0:actual.x=-actual.x
		else:actual+=Pose.PICK*unit
		var held:=to_body*Poses.posed(motion,j+2,actual)
		var goal:Vector3=style.trade_l if h==0 else style.trade_r
		max_gap=maxf(max_gap,goal.distance_to(held))
		check(elbow.distance_to(origin)<.39*unit and held.is_finite(),"Arm not connected")
		now.append(to_body*elbow)
		now.append(to_body*wrist)
	if k in [8,25]:
		var strike:Vector3=style.pick_at
		max_hit=maxf(max_hit,absf(strike.z-Pose.string_z(strike.x)))
		check(absf(strike.y)<.001,"Stroke not centred on attack")
	if last.size() and k<33:
		for i in 4:jump=maxf(jump,last[i].distance_to(now[i]))
	count+=1
	return now

func audience()->void:
	var max_turn:=.0
	var max_contact:=.0
	var tests:=0
	var m:=figures.motion
	for kind:int in [2,6,7,9,10,12,15,19,21,22]:
		var a:={"kind":kind,"uid":kind}
		for layer in 2:
			figures.cool=layer
			for i in 25:
				var phase:=float(i)/24.
				var style:={"gaze":-.22,"pitch":.09,"mouth":Vector2(.44,.16)}
				figures.reset()
				m.clock=kind*.441+phase*.286
				guitar.applaud(p,a,style,phase,1.)
				figures.draw(Vector3.UP*.006,.0,.0,kind,kind%16,1.,.0,.0,0,false,85462,style)
				var active:=m.states.get_pixel(2,m.row)
				check(active.r>8. and active.g>8.,"Audience hands inactive")
				var l:Vector3=style.contact_l
				var r:Vector3=style.contact_r
				if i==0:max_contact=maxf(max_contact,absf(l.x-r.x))
				if i==12:check(l.x-r.x>.182,"Clap too narrow")
				for hand in 2:
					var f:=hand*3
					var j:=m.bind+f
					var elbow:=Poses.posed(m,f+1,m.joints[j+1])
					var wrist:=Poses.posed(m,f+2,m.joints[j+2])
					var pad:=Poses.posed(m,f+2,m.joints[j+2]-Vector3.UP*.1)
					max_turn=maxf(max_turn,rad_to_deg((pad-wrist).angle_to(wrist-elbow)))
				tests+=1
	check(max_contact<.0005,"Applause out of reach")
	check(max_turn<65.,"Wrist flexion during applause")
	print("Audience ",tests," poses, max turn %.1f, contact %.4f mm"%[max_turn,max_contact*1000.])

func attachment(kind:int,layer:int)->void:
	var neutral:=Pose.anchor(kind,layer)
	var mesh:=guitar.current.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
	var paint:PackedColorArray=mesh[Mesh.ARRAY_COLOR]
	var at_neck:=0
	var at_heel:=0
	for i in pos.size():
		if pos[i].distance_to(neutral*Pose.NECK_PIN)<.013:
			check(paint[i].a>.999,"Front pin detached from strap")
			at_neck+=1
		if pos[i].distance_to(neutral*Pose.TAIL_PIN)<.013:
			check(paint[i].a<.001,"Rear pin detached from strap")
			at_heel+=1
	check(at_neck>20 and at_heel>20,"Strap pins missing")
	for i in 41:
		var t:=float(i)/40.
		var above:=sin(PI*t)
		var style:={}
		Pose.arrange(style,{"attack":1.-2.*t,"lift":above,"time":t*2.7,"force":1.},kind,1.,layer)
		var frame:Transform3D=style.instrument
		check((frame*Pose.NECK_PIN).distance_to(neutral*Pose.NECK_PIN+style.neck_shift)<.00001,"Front strap slip")
		check((frame*Pose.TAIL_PIN).distance_to(neutral*Pose.TAIL_PIN+style.tail_shift)<.00001,"Rear strap slip")
		if above>.14:
			check(style.stress<.0001,"Second attack on a silent return")
			check(style.pick_at.z>Pose.string_z(.0)+.012,"Pick caught strings between downstrokes")

func test()->void:
	root.add_child(stage)
	figures.build(stage)
	guitar.build(p)
	var detailed:=geometry(guitar.near)
	var low:=geometry(guitar.far)
	check(low<detailed and low<4000,"Excessive geometry at distance")
	validate_frets()
	audience()
	for i:int in [1,17,3,8]:
		for layer in 2:
			figures.cool=layer
			var a:={"kind":i,"dye":(i*5+4)%16,"size":.97+.019*(i%4),"look":.39,"body_yaw":.0,"xz":Vector2.ZERO,"y":.0}
			for c in CHORDS.size():
				var last:=PackedVector3Array()
				for k in 36:last=pose(a,k,c,i*1.173+c*3.1+k*.014,last)
			geometry(guitar.current)
			attachment(i,layer)
	check(max_gap<.001,"Grip outside instrument")
	check(max_wrist.x<65. and max_wrist.y<57.,"Overextended wrist")
	check(max_hit<.0026,"Pick passed over the strings")
	check(jump<.045,"Elbows or wrists jumped on change")
	guitar.finish()
	check(not guitar.actor.visible,"Inactive instrument remained visible")
	print("Guitar ",count," poses, ",detailed," / ",low," triangles. Grip %.4f mm, pick %.2f mm, joint step %.1f mm, flexion "%[max_gap*1000.,max_hit*1000.,jump*1000.],max_wrist,", ",errors," failures")
	guitar.reset()
	stage.free()
	quit(1 if errors else 0)
