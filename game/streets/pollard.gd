extends RefCounted
## Cut-back limes of the streets. Six different trees: number and height of the
## limbs, lean of the stem, swollen heads and young shoots all differ, so that
## neighbours in a row are not copies of each other.
const KINDS:=6
const U:=Vector3.UP
const Detail:=preload("res://game/detail.gd")

## Limbs of a tree: [path, radius at the fork, radius below the head].
static func limbs(kind:int,slim:=false)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=6100+kind*37+(500 if slim else 0)
	var lean:=Vector3(rng.randf_range(-.09,.09),0,rng.randf_range(-.09,.09))
	var fork:float=[1.72,2.12,1.92,2.36,1.60,2.02][kind]+(.35 if slim else 0.)
	var wide:float=[1.,.90,1.06,.94,1.10,.98][kind]
	var stem:=PackedVector3Array()
	for h:float in [-.28,-.05,.16,.5,1.12]:stem.append(lean*pow(maxf(h,0.)/fork,1.6)+U*h)
	stem.append(lean*pow(1.4/fork,1.6)+Vector3(lean.z,0,-lean.x)*.3+U*1.4)
	stem.append(lean+U*(fork+.08))
	var arms:=[]
	var count:int=[4,3,5,2,4,3][kind]
	var turn:=rng.randf()*TAU
	for j in count:
		turn+=TAU/count+rng.randf_range(-.42,.42)
		var out:=Vector3(cos(turn),0,sin(turn))
		var side:=Vector3(-out.z,0,out.x)
		var reach:=rng.randf_range(.5,1.02)*(.52 if slim else 1.)
		var rise:=rng.randf_range(.95,1.75)
		var start:=stem[-1]-U*(.10+.13*j)
		var bow:=rng.randf_range(-.16,.16)
		var path:=PackedVector3Array()
		var knee:=rng.randf_range(.42,.72)
		for k in 7:
			var s:=k/6.
			# Steep out of the fork, bent once where the old cut was.
			var flat:=pow(s,rng.randf_range(.72,.80)) if k else 0.
			var up:=s*s*.35+s*.65
			path.append(start+out*reach*flat+side*bow*sin(PI*s/knee*.5)*s+U*rise*up)
		var thick:=rng.randf_range(.088,.128)*wide
		arms.append([path,thick,thick*rng.randf_range(.62,.76)])
	return {"stem":stem,"wide":wide,"arms":arms,"seed":rng.randi()}

static func tube(d,path:PackedVector3Array,radii:PackedFloat32Array,col:Color,mat:String,sides:int)->void:
	var q=d.batch(mat,path[0])
	var f:=Detail.frame(path[0].direction_to(path[1]))
	var length_:=0.
	for i in path.size():
		var a:=maxi(i-1,0)
		var b:=mini(i+1,path.size()-1)
		var axis:=path[a].direction_to(path[b])
		var z:=f.x.cross(axis).normalized()
		f=Basis(axis.cross(z),axis,z)
		if i:length_+=path[i-1].distance_to(path[i])
		Detail.circle(q,path[i],f,radii[i],Vector2(radii[b]-radii[a],maxf(.001,path[a].distance_to(path[b]))),length_,col,sides,i>0)

static func build(d,kind:int,mat:String,bark:Color,lime:Color,slim:=false)->void:
	if d.t.restoring:return
	var plan:=limbs(kind,slim)
	var rng:=RandomNumberGenerator.new()
	rng.seed=plan.seed
	var stem:PackedVector3Array=plan.stem
	var w:float=plan.wide
	# Whitewash up to breast height, then bare bark on the same stem.
	tube(d,stem.slice(0,5),PackedFloat32Array([.262*w,.232*w,.198*w,.176*w,.163*w]),lime,mat,12)
	tube(d,stem.slice(4),PackedFloat32Array([.163*w,.160*w,.176*w]),bark,mat,12)
	knob(d,stem[-1]-U*.02,Vector3(.174*w,.15*w,.174*w),bark,mat,10)
	for arm:Array in plan.arms:
		var path:PackedVector3Array=arm[0]
		var radii:=PackedFloat32Array()
		for i in path.size():
			var s:=float(i)/(path.size()-1)
			radii.append(lerpf(arm[1],arm[2],s)*(1.+.07*sin(i*2.7+arm[1]*90.)))
		tube(d,path,radii,bark,mat,9)
		# Healed cuts swell into a knuckle, new shoots leave it on all sides.
		var tip:=path[-1]
		var way:=path[-2].direction_to(tip)
		var fist:float=arm[2]*rng.randf_range(1.35,1.75)
		knob(d,tip,Vector3(fist,fist*rng.randf_range(.85,1.15),fist),bark.darkened(.07),mat,8)
		for k in rng.randi_range(7,10):
			var a:=k*2.39996+rng.randf()
			var dir:=(way*rng.randf_range(.5,1.1)+Vector3(cos(a),rng.randf_range(.0,.55),sin(a))*rng.randf_range(.45,.85)).normalized()
			var l:=rng.randf_range(.42,.86)
			var shoot:=PackedVector3Array([tip+dir*fist*.5,tip+dir*l*.45+U*.05,tip+dir*l*.8+U*l*.34])
			var r:=rng.randf_range(.0085,.016)
			tube(d,shoot,PackedFloat32Array([r,r*.7,r*.3]),bark.darkened(.12),mat,4)

static func knob(d,at:Vector3,size:Vector3,col:Color,mat:String,sides:int)->void:
	d.ball(at,size,col,mat,sides)

## Where the leaves sit: [centre, size] for every head.
static func crowns(kind:int,slim:=false)->Array:
	var plan:=limbs(kind,slim)
	var rng:=RandomNumberGenerator.new()
	rng.seed=plan.seed+1
	var spread:float=sqrt(4./plan.arms.size())
	var res:=[]
	for arm:Array in plan.arms:
		res.append([arm[0][-1]+U*rng.randf_range(-.06,.12),spread*rng.randf_range(.88,1.16)])
	return res
