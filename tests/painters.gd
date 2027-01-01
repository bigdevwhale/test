extends SceneTree
## Standalone check. No city mesh, simulation loop, sound or GPU viewport.
## Godot --headless --path . --script res://tests/painters.gd
const Artists=preload("res://game/residents/painters.gd")
const Pose=preload("res://game/residents/painter_pose.gd")
const Stand=preload("res://game/residents/painter_stand.gd")
const Figures=preload("res://game/citizens.gd")
var painters:=Artists.new()
var models:=Figures.new()
var stage:=Node3D.new()
var scenes:=Verge.new()
var residents:Array[Artist]=[]
var failures:=0
var checks:=0
var worst:=.0
var reach:=.0
var foot:=.0
var stretch:=.0
var closest:=.0
var canvas_min:=1.
var palette_min:=1.

class Artist:
	extends "res://game/residents/person.gd"
	var anchor:=Vector2.ZERO
	var entrance:=Vector2.ZERO
	var home:=.0
	var activity:="painter"
	var target_place:=Vector2.ZERO

class Verge:
	var paths:={}
	var roads:={}
	var closed:=false
	func covers(_area:Dictionary,_q:Vector2)->bool:
		return closed
	func room(_p,_q:Vector2,_who)->bool:
		return not closed

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<5:push_error(reason)
	failures+=1

func neighbour(q:Vector2,face:Vector2,role:String,kind:int,dye:int,weight:float)->Artist:
	var a:=Artist.new()
	a.anchor=q
	a.xz=q
	a.kind=kind
	a.dye=dye
	a.priority=weight
	a.size=.969+fposmod(.042*residents.size(),.065)
	a.facing=face
	a.identify(1501+residents.size(),role,models,.341)
	residents.append(a)
	return a

func height(q:Vector2)->float:
	return .029*q.x+.017*q.y

func passable(q:Vector2,y:float)->bool:
	return absf(height(q)-y)<.12

func pose_at(a:Artist,pose:Pose,dt:float)->void:
	var point:=Vector3(a.xz.x,a.y+.006,a.xz.y)
	var cam:=point+Vector3(.71,a.eyes_high,-1.291)
	a.consider(dt)
	painters.update(self,a,dt)
	var style:=a.pose(dt,cam,Vector2.INF,.0,true)
	painters.draw(self,a,style,4.,dt)
	var kit:Stand=painters.active[a.uid]
	models.draw(point,a.look+a.body_yaw,.0,a.kind,a.dye,a.size,.0,.0,1,false,a.uid,style)
	kit.attach(pose)
	check(style.has("contact_l") and style.has("contact_r"),"No hand transforms")
	if not style.has("contact_l") or not style.has("contact_r"):return
	# Compare the actual shaft transform to the plane used by the fragment
	# shader; also check the grip and palette contact against the final IK.
	var brush_tip:=kit.brush.transform*(Vector3.UP*Pose.HANDLE)
	var hand:=models.motion
	var r0:=hand.states.get_pixel(18,hand.row)
	var r1:=hand.states.get_pixel(19,hand.row)
	var r2:=hand.states.get_pixel(20,hand.row)
	var orientation:=Basis(Vector3(r0.r,r0.g,r0.b),Vector3(r1.r,r1.g,r1.b),Vector3(r2.r,r2.g,r2.b)).transposed()
	var pelvis:=Basis(Vector3.UP,style.twist)*Basis(Vector3.RIGHT,style.lean)
	var direction:=kit.facing*pelvis*orientation*Vector3(.0,-.47,1.).normalized()
	var expected:=pose.tip-direction*Pose.HANDLE
	if pose.wet:canvas_min=minf(canvas_min,direction.dot(pose.panel.basis.z))
	if pose.dip>.999:palette_min=minf(palette_min,-direction.dot(pose.palette.basis.y))
	check(hand.forearm.angle_to(-orientation.y)<.58,"Brush wrist flexion excessive")
	var joint:Vector3=kit.facing*style.contact_r/pose.height
	# Protect the lower frame, retaining clips and the spare brushes. Expand
	# each obstacle by the radius of the ferrule.
	var to_board:=pose.panel.affine_inverse()
	var start:=to_board*(joint-direction*.128)
	var end:=to_board*brush_tip
	for box:AABB in [AABB(Vector3(-.307,-.202,-.0165),Vector3(.614,.0215,.075)),
			AABB(Vector3(-.18,-.185,-.0095),Vector3(.036,.008,.007)),
			AABB(Vector3(.144,-.185,-.0095),Vector3(.036,.008,.007)),
			AABB(Vector3(-.352,-.272,-.021),Vector3(.069,.196,.084))]:
		check(box.grow(.0083).intersects_segment(start,end)==null,"Brush touches easel")
	var left:Vector3=kit.facing*style.contact_l/pose.height
	check(joint.is_finite() and left.is_finite() and brush_tip.is_finite(),"Invalid work pose")
	reach=maxf(reach,maxf(joint.distance_to(expected),left.distance_to(pose.palette_hand)))
	stretch=maxf(stretch,absf(kit.brush.basis.y.length()-1.)*Pose.HANDLE)
	if pose.wet:worst=maxf(worst,brush_tip.distance_to(pose.point(pose.mark)))
	if pose.dip>.999:
		var blob:Vector3=kit.palette.transform*Pose.DAUBS[pose.loaded]
		closest=maxf(closest,brush_tip.distance_to(blob))
	check(joint.distance_to(kit.brush.position)<.0002,"Handle detached")
	check(pose.progress>=0. and pose.progress<=Pose.STROKES and pose.mark.x<1. and pose.mark.y<1.,"Outside the page")
	check(not models.motion.umbrella and models.motion.arm_mask==3,"Missing occupied hand")
	checks+=1

func shaft(a:Artist,pose:Pose)->void:
	# The brush moves with the hand. Its centreline, expressed in the palm's
	# rest frame, is invariant. Check that line against the actual curled hand.
	var style:={}
	pose.motion(style,.0)
	var direction:=Vector3(.0,-.47,1.).normalized()
	var knuckle:=models.motion.joints[8*a.kind+6]
	var centre:Vector3=knuckle+style.brush_pinch*pose.height
	var start:=centre-direction*.128*pose.height
	var end:=centre+direction*Pose.HANDLE*pose.height
	var data:=models.sets[a.kind*5].mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var bone:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	var weight:PackedByteArray=data[Mesh.ARRAY_CUSTOM1]
	var tri:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var scale:=clampf(knuckle.y/.78,.68,1.18)
	var grip:float=style.grip_r
	var rim:=.023*scale/grip
	var hand:={}
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var pads:=Vector3.ONE
	var tangent:=Vector3(.0,direction.z,-direction.y)
	for j in vertices.size():
		if bone[j*4]!=16 or weight[j*4]<128:continue
		var point:=vertices[j]
		var depth:=maxf(.0,knuckle.y-point.y)
		if depth>.0:
			var relaxed:=.24+.175*smoothstep(-.012,.025,(knuckle.z-point.z)/scale)
			var angle:=minf(3.64,depth/rim)
			var x:=point.x-knuckle.x-relaxed*depth*grip-rim
			point.x=knuckle.x+rim+x*cos(angle)
			point.y=knuckle.y+x*sin(angle)
		var rest:=(vertices[j]-knuckle)/pose.height
		var thumb:=(uv[j].x>.598 and uv[j].y<.549) or (uv[j].x>.721 and uv[j].y<.688)
		var pad:=0 if thumb else (1 if rest.z>.013 else 2)
		var amount:=smoothstep(-.011,.014,-rest.y)
		if pad==1:amount=smoothstep(.012,.048,-rest.y)
		if pad==2:amount=smoothstep(.014,.056,-rest.y) if rest.z>=-.01 else .0
		var move:Vector3=style.brush_pads[pad]*(.001*amount*pose.height)
		point+=Vector3.RIGHT*move.x+tangent*move.y+direction*move.z
		var outside:=(point-centre).slide(direction)
		point+=outside*maxf(.0,.0058*pose.height/maxf(.00001,outside.length())-1.)
		var wrap:=amount*(.91 if pad==1 else (.49 if pad==2 else .13))
		point=centre+(point-centre).rotated(direction,wrap)
		if amount>.55:
			var gap:=Geometry3D.get_closest_point_to_segment(point,start,end).distance_to(point)/pose.height
			pads[pad]=minf(pads[pad],gap)
		hand[j]=point
	var hits:=0
	var count:=0
	for j in range(0,tri.size(),3):
		if not hand.has(tri[j]) or not hand.has(tri[j+1]) or not hand.has(tri[j+2]):continue
		count+=1
		var point=Geometry3D.segment_intersects_triangle(start,end,hand[tri[j]],hand[tri[j+1]],hand[tri[j+2]])
		if point!=null:hits+=1
	print("Artist ",a.kind," hand triangles ",count," shaft intersections ",hits," pad radii ",pads*1000.)
	check(pads[pads.max_axis_index()]<.00645,"Fingers do not touch the handle")
	check(count>40 and hits==0,"Brush cuts through the hand")

func continuity(index:int)->void:
	# A stroke leaves and returns to the same edge of the canvas. Check all
	# joins, including the change to short accents once the scene is complete.
	var pose:=Pose.new(index,1.748,.382)
	var style:={}
	for visit in 33:
		for phase in [.0,.078,.231,.384,.537,.688,.865]:
			pose.elapsed=pose.span*(visit+phase)-.00001
			if pose.elapsed<.0:continue
			pose.motion(style,.0)
			var before:=pose.tip
			var grip:=pose.axis
			var paint:=pose.loaded
			pose.elapsed+=.00002
			pose.motion(style,.0)
			check(before.distance_to(pose.tip)<.0002,"Visible brush jump on transfer")
			check(grip.distance_to(pose.axis)<.0002,"Wrist snap on transfer")
			check(paint==pose.loaded,"Changed pigment in mid-air")
		pose.elapsed=pose.span*(visit+.81)
		pose.motion(style,.0)
		var paint:=pose.loaded
		pose.elapsed=pose.span*(visit+.838)
		pose.motion(style,.0)
		check(pose.loaded!=paint and pose.dip>.999,"No fresh colour on brush")
		pose.elapsed=pose.span*(visit+.909)
		pose.motion(style,.0)
		var before:=pose.progress
		pose.attention=1.
		pose.motion(style,.0)
		check(not pose.wet and pose.tip.distance_to(pose.resting)<.001 and pose.progress==before,"Question left a stray stroke")
		pose.attention=.0

func study(a:Artist)->void:
	scenes.closed=true
	check(not painters.check(self,a),"Stood in a blocked area")
	scenes.closed=false
	check(painters.check(self,a),"No safe spot")
	var card:=painters.info(a.uid)
	var pose:Pose=painters.work[a.uid]
	continuity(pose.index)
	shaft(a,pose)
	check(card.kind==a.kind and card.voice==a.voice and card.position==a.xz,"Card for wrong resident")
	check(card.texture and card.texture.get_size()==Vector2(960.,640.),"Missing album image")
	var previous:=.0
	for tile in 17:
		models.reset()
		for sample in 56:
			pose.elapsed=pose.span*(tile+sample/56.)
			pose_at(a,pose,.0)
			check(pose.progress>=previous,"Lost paint on brush return")
			previous=pose.progress
		models.show()
	var stand:Stand=painters.active[a.uid]
	var bounds:Array=painters.easels[a.uid]
	check(painters.reserved(bounds[0]) and painters.push(bounds[0]).distance_to(bounds[0])>.52,"Walked into canvas")
	for i in 3:
		var pt:Vector3=Pose.FEET[i]+Vector3.UP*pose.foot_y[i]
		var floor_point:=stand.transform*pt
		foot=maxf(foot,absf(height(Vector2(floor_point.x,floor_point.z))-floor_point.y))
	var frozen:=pose.elapsed
	# A greeting may arrive at a lower corner, while dipping, or on the
	# return arc. Exercise both directions of the shoulder turn mid-stroke.
	for side in [-1,1]:
		models.reset()
		for sample in [5.1,10.117,11.46,13.392,8.822,15.865,15.925]:
			pose.elapsed=pose.span*sample
			for i in 8:
				pose.interruption=.125*i
				a.body_yaw=.11*side
				a.gaze=.81*side
				pose_at(a,pose,.0)
		models.show()
	a.clear_attention()
	pose.elapsed=frozen
	pose.interruption=.0
	a.react("nod",2.63,a.xz+a.facing.rotated(.853),1.81)
	a.say_for(1.37)
	models.reset()
	for i in 44:pose_at(a,pose,.043)
	models.show()
	check(absf(pose.elapsed-frozen)<.0001 and pose.attention>.998 and not pose.wet,"Kept painting while speaking")
	models.reset()
	for i in 74:pose_at(a,pose,.037)
	models.show()
	check(pose.elapsed>frozen and pose.attention<.001,"Did not resume after the player left")
	painters.finish()
	check(painters.active.is_empty(),"Unused stand still visible")

func test()->void:
	root.add_child(stage)
	models.build(stage)
	painters.build(self)
	check(residents.size()==Artists.SITES.size() and painters.info(-1).is_empty(),"Bad roster")
	if not models.motion.enabled:
		check(false,"Incompatible poses")
		quit(1)
		return
	for a in residents:study(a)
	check(canvas_min>.34 and palette_min>.28,"Brush penetrated canvas or palette")
	print("Brush angles from canvas and palette surfaces %.1f / %.1f degrees minimum"%[rad_to_deg(asin(canvas_min)),rad_to_deg(asin(palette_min))])
	check(worst<.0005,"Visible bristles missed the canvas")
	check(closest<.007,"Missed a paint well")
	check(foot<.002,"Floating easel foot")
	check(reach<.019 and stretch<.019,"Pose exceeded normal reach")
	print("Studied ",residents.size()," sites, ",checks," poses, tip error %.3f mm, dip %.2f mm, foot %.3f mm, grip %.2f mm, handle %.2f mm"%[worst*1000.,closest*1000.,foot*1000.,reach*1000.,stretch*1000.])
	painters.reset()
	stage.queue_free()
	await process_frame
	print("Painter failures ",failures)
	quit(1 if failures>0 else 0)
