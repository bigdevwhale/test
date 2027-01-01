extends SceneTree
## Standalone rain test. Check the palm, a head-sized keep-out volume and the
## real folding fabric, including transitions, both hands and both meshes.
const Figures=preload("res://game/citizens.gd")
const Poses=preload("res://tests/motion.gd")
# The dummy rendering server need not retain MultiMesh instances.
# Inspect the actual transform submitted by the pose solver.
class Study extends Figures:
	var pole:=Transform3D.IDENTITY
	func add(j:int,m:Transform3D,data:Color,who:int)->void:
		if j==motion.props.canopy or j==motion.props.canopy_low:pole=m
		super.add(j,m,data,who)

var figures:=Study.new()
var failures:=0
var count:=0
var grip_error:=.0
var minimum_rail:=INF
var minimum_cloth:=INF
var minimum_lift:=INF
var poses:Dictionary={}
var minimum_inset:=INF
var pair_rail:=INF
var pair_cloth:=INF
var together:=0
var edge:PackedVector3Array=[]
var closest:Dictionary={}

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<6:push_error(reason)
	failures+=1

func cloud(level:int,open:float)->PackedVector3Array:
	var key:=int(100.*open)+level*1000
	if poses.has(key):return poses[key]
	var motion:=figures.motion
	var prop:int=motion.props.canopy if level==0 else motion.props.canopy_low
	var arrays:=figures.sets[prop].mesh.surface_get_arrays(0)
	var full:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var closed:PackedFloat32Array=arrays[Mesh.ARRAY_CUSTOM0]
	var half:PackedFloat32Array=arrays[Mesh.ARRAY_CUSTOM1]
	var colours:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var t:=smoothstep(.237,.762,open)
	var out:=PackedVector3Array()
	for i in full.size():
		if colours[i].a>.05:continue
		var j:=4*i
		var a:=Vector3(closed[j],closed[j+1],closed[j+2])
		var b:=Vector3(half[j],half[j+1],half[j+2])
		var surface:=a*(1.-t)*(1.-2.*t)+b*4.*t*(1.-t)+full[i]*t*(2.*t-1.)
		check(surface.is_finite() and surface.y>.179 and surface.y<.85,"Invalid canopy vertex")
		out.append(surface)
	check(out.size()>120,"Missing cover")
	poses[key]=out
	return out

func head_volume(kind:int)->Vector4:
	var motion:=figures.motion
	var top:=motion.joints[motion.bind+7]
	var height:=figures.heights[kind]-top.y
	var skull:=motion.carried(4,top)+Vector3(.0,height*.431,.013)
	var point:=motion.m*skull
	var radius:=maxf(.134,.676*height)*motion.m.basis.y.length()
	return Vector4(point.x,point.y,point.z,radius)

func check_head(pole:Transform3D,ball:Vector4,layer:int,open:float,covered:bool,case_name:String)->void:
	var center:=Vector3(ball.x,ball.y,ball.z)
	var rail:=(center-pole.origin).slide(pole.basis.y.normalized()).length()-ball.w-.009
	if rail<pair_rail:closest.rail=case_name
	pair_rail=minf(rail,pair_rail)
	var cloth:=INF
	for pt in cloud(layer,open):cloth=minf(cloth,center.distance_squared_to(pole*pt))
	cloth=sqrt(cloth)-ball.w
	if cloth<pair_cloth:closest.cloth=case_name
	pair_cloth=minf(pair_cloth,cloth)
	if not covered:return
	var inset:=sheltered(pole,center,ball.w,edge)
	if inset<minimum_inset:closest.inset=case_name
	minimum_inset=minf(minimum_inset,inset)

static func sheltered(pole:Transform3D,center:Vector3,radius:float,rim:PackedVector3Array)->float:
	# All eight rib ends are vertices of the real fabric. The inward
	# distance from each projected seam must contain the entire head.
	var prev:=pole*rim[-1]
	var inset:=INF
	for tip in rim:
		var next:=pole*tip
		var normal:=Vector3.UP.cross(next-prev).normalized()
		if normal.dot(pole.origin-prev)<.0:normal=-normal
		inset=minf(inset,normal.dot(center-prev)-radius)
		prev=next
	return inset

## After a live crowd tick. Returns the signed protection margins in metres
## for both people or Vector2.INF while one of them is behind the other.
static func street(a)->Vector2:
	if not a.moving or a.umbrella<.984 or a.off:return Vector2.INF
	if not a.anim.has("umbrella_pole") or a.anim.umbrella_share<.99:return Vector2.INF
	var b=a.mate if a.mate else a.lead
	if not b or b.off:return Vector2.INF
	var rim:=PackedVector3Array()
	var rain:=Figures.Motion.Props.Rain.new()
	var tip:=rain.rib(1.)
	for i in rain.PANELS:rim.append(rain.direction(i)*tip.x+Vector3.UP*tip.y)
	var room:=Vector2.ZERO
	for i in 2:
		var person=a if i==0 else b
		var center:=Vector3(person.xz.x,person.y+person.eyes_high,person.xz.y)
		room[i]=sheltered(a.anim.umbrella_pole,center,.156*person.size,rim)
	return room

func pair(owner:int,guest:int,layer:int,side:int,phase:float,share:float,open:float)->void:
	var scale:=1.+.037*cos(TAU*phase)
	var k:=1.+.043*sin(TAU*phase+.61)
	var y:=.061*sin(TAU*phase-1.6)
	var delta:=Vector3(side*(.76+.058*sin(TAU*phase)),y,.116*cos(3.41*phase))
	var top:=maxf(figures.heights[owner]*scale,delta.y+figures.heights[guest]*k)
	var target:=Vector3(.5*delta.x,top,.5*delta.z)/scale
	var action:={"mode":"walk","time":phase*6.,"umbrella":open,"umbrella_side":-1.,
		"umbrella_target":target,"umbrella_share":share,"umbrella_raise":.0}
	figures.reset()
	figures.draw(Vector3.ZERO,.0,phase,owner,owner%16,scale,1.,.0,layer,false,owner+10,action)
	var pole:=figures.pole
	var own:=head_volume(owner)
	var motion:=figures.motion
	var grip:=Poses.posed(motion,5,motion.joints[motion.bind+6]+Vector3(.026,.005,.0)*motion.stature)
	grip_error=maxf(grip_error,(motion.m*grip).distance_to(pole.origin))
	figures.draw(delta,.014,phase+.327,guest,guest%16,k,1.,.0,layer,false,guest+90,{"mode":"walk","umbrella":.0})
	var partner:=head_volume(guest)
	figures.show()
	var tag:="%d+%d layer %d side %d phase %.3f share %.2f open %.2f"%[owner,guest,layer,side,phase,share,open]
	check_head(pole,own,layer,open,open==1. and share==1.,tag+" carrier")
	check_head(pole,partner,layer,open,open==1. and share==1.,tag+" guest")
	together+=1

func couples()->void:
	for i in 8:
		var axis:=Vector3(sin(TAU*i/8.),.0,cos(TAU*i/8.))
		var tip:=Vector3.ZERO
		for v in cloud(0,1.):
			if axis.dot(v)>axis.dot(tip):tip=v
		edge.append(tip)
	var pairs:=[[1,21],[21,1],[9,0],[6,16],[15,17],[0,23],[6,26],[4,25],[8,27],[10,3]]
	for season in 3:
		figures.cool=1. if season>0 else .0
		figures.winter=1. if season==2 else .0
		for entry in pairs:
			for side:int in [-1,1]:
				for i in 10:
					var time:=i*.1
					var level:=0 if i%2==0 else 2
					pair(entry[0],entry[1],level,side,time,1.,1.)
					pair(entry[0],entry[1],level,side,time,time,1.)
					pair(entry[0],entry[1],level,side,time,1.,time+.1)
	print("Shared ",together," poses, minimum margin mm pole %.1f cloth %.1f coverage %.1f"%[
		1000.*pair_rail,1000.*pair_cloth,1000.*minimum_inset]," ",closest)
	check(pair_rail>.005 and pair_cloth>.005,"Head touched shared umbrella")
	check(minimum_inset>.0,"Part of a head outside shared canopy")

func pose(kind:int,side:int,level:int,open:float,raised:bool)->float:
	var motion:=figures.motion
	var phase:=fposmod(.73*open+side*.074+kind*.106,1.)
	var who:=200+kind*3+side
	var hand:=motion.LEFT if side>0 else motion.RIGHT
	var anim:={"mode":"wave","time":phase*6.,"umbrella":open,"umbrella_side":side,"umbrella_raise":1. if raised else .0}
	figures.reset()
	figures.draw(Vector3.ZERO,.0,phase,kind,kind%16,1.,1.,.0,level,false,who,anim)
	figures.show()
	count+=1
	var prop:int=motion.props.canopy if level==0 else motion.props.canopy_low
	check(figures.counts[prop]==1 and motion.umbrella_hand==hand,"Canopy missing or swapped hands")
	check(motion.curl[1-hand]<-1. and motion.curl[hand]>=.0,"Occupied hand waved")
	var pole:=figures.pole
	var local:=motion.joints[motion.bind+6]
	local.x*=-side
	var grip:=Poses.posed(motion,hand*3+2,local+Vector3(-side*.026,.005,.0)*motion.stature)
	grip_error=maxf(grip_error,grip.distance_to(pole.origin))
	var head:=motion.carried(4,motion.joints[motion.bind+7])
	var height:=figures.heights[kind]-motion.joints[motion.bind+7].y
	var center:=head+Vector3(.0,height*.431,.013)
	var radius:=maxf(.134,.676*height)
	var size:=pole.basis.y.length()
	var eye:=pole.affine_inverse()*center
	var rail:=Vector2(eye.x,eye.z).length()*size-radius-.009
	minimum_rail=minf(rail,minimum_rail)
	var nearest:=INF
	for vertex in cloud(level,open):nearest=minf(nearest,eye.distance_squared_to(vertex))
	minimum_cloth=minf(minimum_cloth,sqrt(nearest)*size-radius)
	return pole.origin.y

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	figures.build(stage)
	if not figures.motion.enabled:
		push_error("Missing or stale movement library")
		quit(1)
		return
	figures.rain=1.
	for kind in figures.variants:
		if kind>=figures.variants-figures.CHILDREN:
			for dye in 16:check(not figures.wants_umbrella(kind,dye),"Child owns adult umbrella")
			continue
		for layer in 3:
			figures.cool=1. if layer>0 else .0
			figures.winter=1. if layer==2 else .0
			for side:int in [-1,1]:
				for level:int in [0,2]:
					for i in 12:
						var open:=(i+1.)/12.
						var high:=pose(kind,side,level,open,true)
						var low:=pose(kind,side,level,open,false)
						if open==1.:minimum_lift=minf(minimum_lift,high-low)
	couples()
	check(grip_error<.002,"Cane left the hand")
	check(minimum_rail>.005 and minimum_cloth>.005,"Head touched umbrella")
	check(minimum_lift>.122,"Failed to lift at crossing")
	figures.reset()
	for mode in ["phone","leash","bike","stroller","angler","ball","run","stretch","read"]:
		figures.draw(Vector3.ZERO,.0,.22,0,0,1.,.0,.0,0,mode=="read",count,{"mode":mode,"umbrella":1.})
		count+=1
	figures.draw(Vector3.ZERO,.0,.22,0,0,1.,.0,.0,2,false,count)
	figures.draw(Vector3.ZERO,.0,.22,0,0,1.,.0,.0,0,false,count+1,{"mode":"walk","umbrella":.0})
	check(figures.counts[figures.motion.props.canopy]==0 and figures.counts[figures.motion.props.canopy_low]==0,"Ineligible cover")
	figures.show()
	print("Rain ",count," poses, maximum grip gap %.3f mm, head clearance %.1f mm shaft / %.1f mm cloth, minimum lift %.1f mm"%[1000.*grip_error,1000.*minimum_rail,1000.*minimum_cloth,1000.*minimum_lift])
	print("Rain failures ",failures)
	quit(0 if failures==0 else 1)
