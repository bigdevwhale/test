extends "res://tests/motion_studio.gd"
## Lightweight shape, rigging and free-arm regressions. Run with --headless.
const Resident=preload("res://game/residents/person.gd")
const PIECES:=[3,1,10,11,10,3,3,10,1,10,10,0,11,10,10,1,3,0,3,10,1,10,16,16,11,16,11,16]
var checks:=0
var problems:=0
var extra:=0
var gap:=.0
var min_angle:=INF
var max_angle:=.0
var max_speed:=.0
var travel:=.0
var show_detail:=false
var reach_speed:=.0
var reach_twist:=.0
var reach_kind:=0
var reach_rotation:=0
var reached:=0

func skin_seam(surface:Array,first:int,kind:int,level:int)->void:
	# Detect a seam that only opens when the hand turns. Each corner of the
	# new forearm's bottom edge must share a PED4 position, bone weights,
	# material layer and skin age with the existing wrist at this level.
	var pts:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var tag:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	var chart:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV]
	var joints:PackedByteArray=surface[Mesh.ARRAY_CUSTOM0]
	var weights:PackedByteArray=surface[Mesh.ARRAY_CUSTOM1]
	var shade:PackedByteArray=surface[Mesh.ARRAY_CUSTOM2]
	var seen:={}
	for i in first:
		if tag[i].y==.0:seen[pts[i]]=i
	var sides:=[0,0]
	var linked:=true
	for i in range(first,pts.size()):
		if tag[i].x!=18. or not chart[i].is_equal_approx(Vector2(.875,.875)):continue
		if not seen.has(pts[i]):
			linked=false
			continue
		var j:int=seen[pts[i]]
		sides[0 if pts[i].x<0 else 1]+=1
		linked=linked and tag[j].x==shade[4*i+1] and shade[4*j+3]==shade[4*i+3]
		for slot in 4:
			if not weights[4*i+slot]:continue
			var total:=0
			for orig in 4:
				if joints[4*j+orig]==joints[4*i+slot]:total+=weights[4*j+orig]
			linked=linked and total==weights[4*i+slot]
	check(linked and mini(sides[0],sides[1])>=3,"Wrist boundary on %d / %d"%[kind,level])

func check(ok:bool,reason:String)->void:
	checks+=1
	if ok:return
	if problems<8:push_error(reason)
	problems+=1

func validate_mesh(kind:int,level:int)->void:
	var surface:=figures.sets[kind*5+level].mesh.surface_get_arrays(0)
	var pts:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=surface[Mesh.ARRAY_NORMAL]
	var code:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	var bones:PackedByteArray=surface[Mesh.ARRAY_CUSTOM0]
	var weights:PackedByteArray=surface[Mesh.ARRAY_CUSTOM1]
	var shade:PackedByteArray=surface[Mesh.ARRAY_CUSTOM2]
	var indices:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
	var first:=pts.size()
	var tags:={}
	var ok:=true
	for i in pts.size():
		if code[i].y!=14. or code[i].x<.0:continue
		first=mini(first,i)
		tags[int(code[i].x)]=true
		ok=ok and pts[i].is_finite() and normals[i].length()>.94
		ok=ok and absf(1.1+float(shade[4*i+2])/255.-figures.heights[kind])<.002
		var amount:=0
		for j in 4:
			amount+=weights[4*i+j]
			ok=ok and bones[4*i+j]<21
		ok=ok and amount==255
	check(ok,"Invalid garment vertices on %d / %d"%[kind,level])
	var expected:int=PIECES[kind] if level<2 else 0
	check(tags.has(expected) if expected>0 else tags.is_empty(),"Missing garment on %d / %d"%[kind,level])
	if not expected:return
	var utility:=kind in [0,1,3,8,12,15,20,22,23,24,25,26,27]
	check(tags.has(16)==utility and tags.has(17)==utility,"Unpaired cargo pockets")
	var dress:=kind in [6,7,9,18,19]
	check(tags.has(19)==dress and tags.has(20)==dress and tags.has(21)==dress,"Broken belt or buckle")
	if dress:
		var replacement:=0
		for i in range(0,indices.size(),3):
			var j:=indices[i]
			if code[j].y==4.:
				ok=ok and j>=first and code[j].x== -1. and shade[4*j+1]==5
				replacement+=1
		check(ok and replacement==(816 if level else 2944),"Unmatched skirt panels on %d / %d"%[kind,level])
		var columns:=35 if level else 65
		var rows:=13 if level else 24
		var welded:=true
		for row in rows:
			var last:=pts.size()-row*columns-1
			var start:=last-columns+1
			welded=welded and pts[last]==pts[start] and normals[last].is_equal_approx(normals[start])
			for j in 4:
				welded=welded and bones[4*last+j]==bones[4*start+j] and weights[4*last+j]==weights[4*start+j]
		check(welded,"A gap in the back seam on %d / %d"%[kind,level])
	check(tags.has(18)==(expected==10),"Shirt with no forearm under its cuff")
	if expected==10:skin_seam(surface,first,kind,level)
	if expected==1:
		check(tags.has(2) and tags.has(9),"Missing cuff turnback or front facing")
	var seen:={}
	for j in range(indices.size()-3,-1,-3):
		var a:=indices[j]
		if a<first:break
		for i in 3:
			var b:=indices[j+i]
			ok=ok and b>=first and b<pts.size() and code[b]==code[a]
			seen[b]=true
	check(ok and seen.size()>=.997*(pts.size()-first),"Stray garment triangles on %d / %d"%[kind,level])
	extra+=pts.size()-first

func passage(kind:int,layer:int,dye:int)->void:
	var m:=figures.motion
	var action:={"mode":"walk","run":.0,"freedom":1.,"speed":1.26,
		"maturity":1. if kind in Resident.OLDER else -1. if kind>22 else .0}
	var a:=[Vector3.INF,Vector3.INF]
	var width:=Vector2(INF,-INF)
	var bend:=Vector2(INF,-INF)
	figures.cool=1. if layer>0 else .0
	figures.winter=1. if layer==2 else .0
	for i in 49:
		var step:=i/48.
		action.clock=2.3+step*figures.stride(kind)/1.26
		action.time=action.clock
		figures.reset()
		figures.draw(Vector3.ZERO,.0,step,kind,dye,1.,1.,.0,0,false,3999+kind,action)
		check(m.arm_mask==3 and m.relaxed,"Static wrists")
		for hand in 2:
			var j:=m.bind+3*hand
			var shoulder:=Poses.posed(m,hand*3,m.joints[j])
			var elbow:=Poses.posed(m,hand*3+1,m.joints[j+1])
			var wrist:=Poses.posed(m,hand*3+2,m.joints[j+2])
			var angle:=(elbow-shoulder).angle_to(wrist-elbow)
			width.x=minf(width.x,wrist.z)
			width.y=maxf(width.y,wrist.z)
			bend.x=minf(bend.x,angle)
			bend.y=maxf(bend.y,angle)
			gap=maxf(gap,wrist.distance_to(Poses.posed(m,hand*3+1,m.joints[j+2])))
			gap=maxf(gap,elbow.distance_to(Poses.posed(m,hand*3,m.joints[j+1])))
			if i:
				max_speed=maxf(max_speed,wrist.distance_to(a[hand])*48.*1.26/figures.stride(kind))
			a[hand]=wrist
		figures.show()
	travel+=width.y-width.x
	min_angle=minf(min_angle,bend.x)
	max_angle=maxf(max_angle,bend.y)
	if show_detail and layer==0:
		print("%2d range mm %d / %d elbow %d / %d"%[kind,1000*width.x,1000*width.y,rad_to_deg(bend.x),rad_to_deg(bend.y)])

func adjust(kind:int,layer:int,dye:int)->void:
	var m:=figures.motion
	var action:={"mode":"walk","run":.0,"freedom":1.,"speed":1.26}
	var last:=[Vector3.INF,Vector3.INF]
	var axis:=[Vector3.ZERO,Vector3.ZERO]
	var high:=.0
	figures.cool=1. if layer>0 else .0
	figures.winter=1. if layer==2 else .0
	for i in 83:
		var t:=i/30.
		action.clock=2.3+t
		action.time=t
		action.adjust=smoothstep(.15,.83,t)*(1.-smoothstep(1.81,2.351,t))
		var step:=fposmod(.08+t*1.26/figures.stride(kind),1.)
		figures.reset()
		figures.draw(Vector3.ZERO,.0,step,kind,dye,1.,1.,.0,0,false,3999+kind,action)
		for hand in 2:
			var j:=m.bind+3*hand
			var wrist:=Poses.posed(m,hand*3+2,m.joints[j+2])
			var elbow:=Poses.posed(m,hand*3+1,m.joints[j+1])
			var direction:=(Poses.posed(m,hand*3+2,m.joints[j+2]+Vector3.UP)-wrist).normalized()
			gap=maxf(gap,wrist.distance_to(Poses.posed(m,hand*3+1,m.joints[j+2])))
			gap=maxf(gap,elbow.distance_to(Poses.posed(m,hand*3,m.joints[j+1])))
			if i:
				var velocity:=wrist.distance_to(last[hand])*30.
				var roll:=absf(direction.angle_to(axis[hand]))*30.
				if velocity>reach_speed:
					reach_kind=kind
					reach_speed=velocity
				if roll>reach_twist:
					reach_rotation=kind
					reach_twist=roll
			last[hand]=wrist
			axis[hand]=direction
			high=maxf(high,wrist.y/figures.heights[kind])
		figures.show()
	if (kind in [5,7,10,16,19,21,22,23] and layer==0) or (kind>=23 and layer>0):
		check(high>.64,"Hand never reached the strap on %d / %d"%[kind,layer])
		reached+=1

func test()->void:
	show_detail=OS.get_cmdline_user_args().has("detail")
	setup()
	var fabric:=figures.sets[0].mesh.surface_get_material(0) as ShaderMaterial
	var ink:=fabric.get_shader_parameter("shirt_ink") as Texture2D
	check(ink!=null and ink.get_size()==Vector2(768,768),"Missing screen print stencils")
	for kind in figures.variants:
		for level in 3:validate_mesh(kind,level)
		for layer in 3:
			passage(kind,layer,6)
			if layer==0 or kind in [5,7,19] or kind>=23:adjust(kind,layer,6)
	check(extra<69000,"Raised pieces exceeded vertex budget")
	print("Straps %d. Reach %.2f m/s (model %d), palm %.2f rad/s (model %d)"%[reached,reach_speed,reach_kind,reach_twist,reach_rotation])
	check(reach_speed<3.2 and reach_twist<14.,"Jerky strap transition")
	check(gap<.0005,"Disconnected elbow or wrist")
	check(min_angle>.03 and max_angle<1.17,"Unnatural elbow angle")
	check(max_speed<3.0,"Jump between free-arm poses")
	print("Garment vertices %d. Elbow %.1f to %.1f degrees. Average swing %.1f cm. Max %.2f m/s. Gap %.3f mm."%
		[extra,rad_to_deg(min_angle),rad_to_deg(max_angle),100.*travel/(3.*figures.variants),max_speed,gap*1000.])
	print("WARDROBE ",checks," checks, ",problems," problems")
	stage.free()
	quit(1 if problems else 0)
