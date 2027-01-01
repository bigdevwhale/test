extends SceneTree
## --headless --path . --script res://tests/grain.gd
## Exercise the same arm matrices, meshes and release phase as the street scene.
const Figures=preload("res://game/citizens.gd")
const Grain=preload("res://game/residents/grain_bag.gd")
const Poses=preload("res://tests/motion.gd")
const CAST:=[4,9,10,14,21,2,6,17,19]
var f:=Figures.new()
var p:={"models":f}
var grains:=Grain.new()
var failures:=0
var count:=0
var max_angle:=Vector2.ZERO
var max_gap:=.0
var max_step:=.0
var min_reach:=1.
var low:=1.
var high:=.0
var margin:=1.

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<8:push_error(reason)
	failures+=1

func right_hand(person:int)->PackedVector3Array:
	var surface:=f.sets[person*5].mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var joints:PackedByteArray=surface[Mesh.ARRAY_CUSTOM0]
	var weights:PackedByteArray=surface[Mesh.ARRAY_CUSTOM1]
	var slots:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	var hand:=PackedVector3Array()
	var skin:=8. if person>=2*f.variants else .0
	for i in pos.size():
		if joints[i*4]==16 and weights[i*4]>=128 and slots[i].y==skin:hand.append(pos[i])
	check(hand.size()>40,"Missing hand %d"%person)
	return hand

# Reapply the grip curve from walker_figure, then map the deformed fingertips
# into the paper bag. A scoop must reach the grain while clearing both gussets.
func scoop(style:Dictionary,hand:PackedVector3Array)->void:
	var knuckle:=f.motion.joints[f.motion.bind+6]
	var size:=clampf(knuckle.y/.78,.68,1.18)
	var radius:=.023*size/float(style.grip_r)
	var lowest:=1.
	for vertex in hand:
		var v:=vertex-knuckle
		var d:=-v.y
		var bend:=minf(3.64,d/radius)
		if bend>.002:
			var relaxed:=.24+.175*smoothstep(-.012,.025,-v.z/size)
			var dx:float=v.x-relaxed*d*style.grip_r-radius
			v=Vector3(radius+dx*cos(bend),dx*sin(bend),v.z)
		var point:Vector3=style.contact_r+style.offer*(v-style.anchor_r)
		var q:Vector3=style.pouch.transposed()*(point-style.contact_l)/style.grain_size
		lowest=minf(lowest,q.y)
		if q.y<Grain.RIM+.003:
			var rise:=clampf(inverse_lerp(.065,.092,q.y),.0,1.)
			var depth:=lerpf(.046,.061,rise)
			var width:=lerpf(.043,.056,rise)
			margin=minf(margin,minf(width-absf(q.x),depth-absf(q.z)))
	low=minf(low,lowest)
	high=maxf(high,lowest)
	check(lowest<Grain.FILL+.008 and lowest>Grain.FILL-.024,"Missed surface %d: %.3f"%[f.motion.bind>>3,lowest])

func arms(style:Dictionary,active:bool)->PackedVector3Array:
	var m:=f.motion
	var bend:=m.states.get_pixel(21,m.row)
	var pivot:=Vector3.UP*bend.b
	var turn:=Basis(Vector3.UP,bend.g)*Basis(Vector3.RIGHT,bend.r)
	var body:=Transform3D(turn,pivot-turn*pivot)
	var now:=PackedVector3Array()
	for h in 2:
		var slot:=h*3
		var elbow:=body*Poses.posed(m,slot+1,m.joints[m.bind+slot+1])
		var wrist:=body*Poses.posed(m,slot+2,m.joints[m.bind+slot+2])
		now.append(elbow)
		now.append(wrist)
		if h==1 and not active:continue
		var along:=body*Poses.posed(m,slot+2,m.joints[m.bind+slot+2]-Vector3.UP*.1)
		var angle:=rad_to_deg((along-wrist).angle_to(wrist-elbow))
		max_angle[h]=maxf(max_angle[h],angle)
		var at:=m.joints[m.bind+6]
		if h==0:at.x=-at.x
		at+=style.anchor_l if h==0 else style.anchor_r
		var contact:=body*Poses.posed(m,slot+2,at)
		var expected:Vector3=style.trade_l if h==0 else style.trade_r
		var gap:=contact.distance_to(expected)
		max_gap=maxf(max_gap,gap)
		check(gap<.001 and angle<59.,"Grip slipped or wrist twisted")
	return now

func cycle(a:Dictionary,hand:PackedVector3Array,seed_:int)->void:
	var world:=Transform3D(Basis(Vector3.UP,a.look+a.body_yaw).scaled(Vector3.ONE*a.size),Vector3(a.xz.x,a.y+.006,a.xz.y))
	var last:=PackedVector3Array()
	var first:=Vector3.ZERO
	var release:=.0
	for i in 81:
		var style:={"time":i*.03875+a.kind*1.691}
		var phase:=float(i)/80.
		grains.pose(p,a,style,phase,1.,seed_)
		f.reset()
		f.motion.clock=style.time
		f.draw(world.origin,a.look+a.body_yaw,.271,a.kind,a.dye,a.size,.0,.0,0,false,a.uid,style)
		var shot:=grains.draw(p,a,style,1.)
		grains.finish()
		var now:=arms(style,true)
		if not last.is_empty():
			for j in 4:max_step=maxf(max_step,last[j].distance_to(now[j]))
		last=now
		var local:=world.affine_inverse()*shot
		var tossing:=phase>Grain.OPEN and phase<Grain.EMPTY
		check(local.is_finite() and (style.sprinkle>.0)==tossing,"Release event at wrong time")
		check(grains.bags[0].visible_instance_count==1 and grains.bags[1].visible_instance_count==0,"Wrong packet LOD")
		check((grains.bags[2].visible_instance_count==1)==(style.hold_grain>.022),"Grain amount out of sync")
		if tossing:
			check(local.distance_to(style.contact_r)<.106,"Emitter left the hand")
			release=maxf(release,style.sprinkle)
		if i==37:first=local
		if i==48:min_reach=minf(min_reach,local.z-first.z)
		if seed_==0 and i in [12,13,14,15]:scoop(style,hand)
		count+=1
	check(release>.97,"Missing release")

func withdraw(a:Dictionary)->void:
	# Ask for directions directly during a scoop. Fingertips have to rise
	# past the opening before the wrist turns toward the resting position.
	for i in 13:
		var style:={}
		grains.pose(p,a,style,.163,1.-float(i)/12.,1)
		f.reset()
		f.draw(Vector3.ZERO,.0,.271,a.kind,a.dye,a.size,.0,.0,0,false,a.uid,style)
		var q:Vector3=style.pouch.transposed()*(style.contact_r-style.contact_l)/style.grain_size
		if i<4:check(q.y>=Grain.FILL,"Dipped below grain on greeting")
		elif i==4:check(q.y>=Grain.RIM+.048,"Wrist failed to clear bag")
		else:check(q.y>Grain.RIM+.048 or q.x<-.107,"Right hand cut through packet %d: %s"%[i,str(q)])
		check(style.sprinkle==.0,"Grain escaped during retrieval")

func interrupt(a:Dictionary)->void:
	for i in 11:
		var style:={"pitch":.044,"gaze":.338,"mouth":Vector2(.58,-.32)}
		grains.pose(p,a,style,.53,i*.1,5)
		f.reset()
		f.draw(Vector3.ZERO,.0,.271,a.kind,a.dye,a.size,.0,.0,1,false,a.uid,style)
		arms(style,i==10)
		var shot:=grains.draw(p,a,style,284.)
		grains.finish()
		check(shot.is_finite() and grains.bags[1].visible_instance_count==1 and grains.bags[2].visible_instance_count==0,"Distant packet")
		if i==0:
			check(style.sprinkle==.0 and style.hold_grain==.0 and style.weight_r==.0,"Feeding during conversation")
			check(style.pitch==.044 and style.gaze==.338,"Missing attention")
			check(f.motion.states.get_pixel(1,f.motion.row).b<.0,"Speech disconnected")

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	f.build(stage)
	grains.build(p)
	for kind:int in CAST:
		var a:={"kind":kind,"uid":kind+1,"dye":2,"size":.944+.009*(kind%11),
			"look":.824,"body_yaw":-.071,"xz":Vector2(-28.,15.51),"y":1.817}
		for layer in 3:
			f.cool=1. if layer>0 else .0
			f.winter=1. if layer==2 else .0
			var hand:=right_hand(kind+layer*f.variants)
			for seed_ in 3:cycle(a,hand,seed_)
			interrupt(a)
			withdraw(a)
	grains.finish()
	for bag in grains.bags:check(bag.visible_instance_count==0,"Leaked packet")
	check(min_reach>.145 and max_step<.072,"Short or discontinuous throw")
	check(margin>-.003,"Fingers crossed the paper rim")
	print("Feeding ",count," poses. Wrist ",max_angle,", grip %.4f mm, step %.1f mm, reach %.1f mm"%[1000.*max_gap,1000.*max_step,1000.*min_reach])
	print("Grain contact %.1f..%.1f mm below top. Min margin %.1f mm. Failures %d"%[(Grain.RIM-high)*1000.,(Grain.RIM-low)*1000.,margin*1000.,failures])
	grains.reset()
	stage.free()
	quit(1 if failures>0 else 0)
