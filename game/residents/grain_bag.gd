extends RefCounted
## A small paper pouch shared by the neighbours feeding the pigeons.
## Local +X is the left arm, +Z faces the birds. One full turn of 'phase'
## includes a pause to watch the birds before reaching for more grain.
const Parts=preload("res://game/leisure/props.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const OPEN:=.465
const EMPTY:=.598
const RIM:=.105
const FILL:=.087
const CAPACITY:=24
# Rest knuckles differ across meshes. Measure these offsets from the side
# of the creased paper, with separate allowances for padded winter gloves.
const GRASP:={
	2:Vector4(.054,.51,.060,.60),4:Vector4(.058,.60,.060,.60),
	6:Vector4(.052,.51,.058,.60),9:Vector4(.056,.60,.058,.60),
	10:Vector4(.052,.51,.060,.60),14:Vector4(.054,.60,.054,.51),
	17:Vector4(.056,.42,.060,.60),19:Vector4(.058,.51,.062,.60),
	21:Vector4(.050,.51,.054,.51)}
var bags:Array[MultiMesh]=[]
var node:Node3D
var used:=PackedInt32Array([0,0,0])

static func palm(fingers:Vector3,roll:float)->Basis:
	var f:=fingers.normalized()
	var across:=Basis(f,roll)*Y.cross(f).normalized()
	return Basis(across,-f,f.cross(across)).orthonormalized()

## Locate the middle finger pad after the same arc used in walker_figure.
## A nearly closed hand holds the grain in the pocket behind the fingertips.
static func pinch(kind:int,curl:float,winter:bool)->Vector3:
	var d:=.067 if kind in [9,10,21] else .064
	var flex:=.023/curl
	var x:=.015 if kind==21 else .022
	x-=d*.337*curl
	var along:=clampf(d/flex,.0,3.64)
	var lip:=.007 if winter else .004
	return Vector3(flex+(x-flex)*cos(along)+lip,(x-flex)*sin(along)-.004,.008)

func pose(p,a,style:Dictionary,phase:float,amount:float,seed:int)->void:
	var t:=clampf(phase,.0,1.)
	var u:=smoothstep(.0,1.,amount)
	var size:float=p.models.heights[a.kind]/1.748
	var bias:=fposmod((a.kind*16+a.dye)*.8873+.157,1.)
	var winter:bool=p.models.winter>.16+bias*.65
	var pull:=1.-smoothstep(.247,.411,t)
	pull+=smoothstep(.81,1.,t)
	var dip:=smoothstep(.013,.161,t)*(1.-smoothstep(.209,.334,t))
	var cast:=smoothstep(.412,.59,t)*(1.-smoothstep(.641,.862,t))
	var aim:=sin(seed*2.39+a.uid*1.63)
	var clock:float=float(style.get("time",t*3.1))+.723*a.uid
	var breath:=sin(clock*1.71)
	var tilt:=.071*cast+.041*dip
	var lean:=.028+u*(.038+.067*dip+.089*cast)
	var twist:=.031+u*(.107*pull+.171*cast)
	var bag:=Vector3(.138,1.076,.318)
	bag=bag.lerp(Vector3(.092-.055*pull,1.081-.018*dip,.32+.029*pull),u)
	bag+=Vector3(.004*breath,.005*cos(clock*2.14),.003*breath)
	var around:=-.363-.266*pull*u+.042*breath
	var left:=Basis(Y,around)*Basis(Z,tilt*u)
	var loose:=.219
	var scoop:=smoothstep(.119,.218,t)*(1.-smoothstep(.431,.593,t))
	var close:=loose+.494*scoop-.167*cast
	var home:=bag+Vector3(-.055,.173,-.019)
	var into:=bag+left*Vector3(.007-.008*scoop,FILL+.001,-.029)
	var start:=Vector3(-.051,1.264,.343)
	var backswing:=Vector3(-.258,1.061,.235)
	var wide:=Vector3(-.179+.098*aim,1.102+.044*aim,.527)
	var rest:=Vector3(-.215,1.062,.351)
	var reach:=smoothstep(.406,.622,t)
	var settle:=smoothstep(.624,.78,t)
	var end:=smoothstep(.791,1.,t)
	var target:=home.lerp(into,smoothstep(.017,.144,t))
	target=target.lerp(start,smoothstep(.194,.290,t))
	target=target.lerp(backswing,smoothstep(.285,.426,t))
	target=target.lerp(wide,reach)-Y*(.065*sin(reach*PI))
	target=target.lerp(rest,settle)
	target=target.lerp(home,end)
	var f:=Vector3(.824,-.414,.35)
	f=f.lerp(Vector3(.71,-.531,.377),dip)
	f=f.lerp(Vector3(-.012,-.466,.942),smoothstep(.25,.419,t))
	f=f.lerp(Vector3(.236+.153*aim,-.044+.061*aim,.957),reach)
	f=f.lerp(Vector3(.189,-.14,.962),settle)
	f=f.lerp(Vector3(.824,-.414,.35),end)
	var roll:=lerpf(-1.09,.523,smoothstep(.208,.428,t))
	roll=lerpf(roll,.948,reach)
	roll=lerpf(roll,.257,settle)
	roll=lerpf(roll,-1.09,end)
	# During a greeting, withdraw from the open packet first. Blending a
	# dipped wrist straight to the idle pose would cut through the paper.
	var near_bag:=1.-smoothstep(.242,.359,t)+smoothstep(.823,.973,t)
	var withdraw:=(1.-smoothstep(.712,.996,u))*near_bag
	target=target.lerp(home+Vector3(-.062,.027,.009),withdraw)
	close=lerpf(close,.166,withdraw)
	f=f.lerp(Vector3(.824,-.414,.35),withdraw)
	roll=lerpf(roll,-1.09,withdraw)
	var right:=palm(f,roll)
	var axis:=Basis(Y,twist)*Basis(X,lean)
	var hint:=Vector3(-.93,-.336,.146).lerp(Vector3(-.447,-.898,-.773),smoothstep(.248,.431,t))
	hint=hint.lerp(Vector3(-.93,-.336,.146),end)
	style.mode="grain"
	style.lean=lean
	style.twist=twist
	style.umbrella=.0
	style.trade_l=bag*size
	style.trade_r=target*size
	style.axis_l=left.y
	style.axis_r=right.z
	style.forward_l=left.z
	style.forward_r=-right.y
	style.elbow_l=Vector3(.533,-.81,-.683)
	style.elbow_r=axis.transposed()*hint
	var fit:Vector4=GRASP.get(a.kind,Vector4(.055,.54,.06,.6))
	style.grip_l=fit.w if winter else fit.y
	style.grip_r=close
	style.anchor_l=-X*(fit.z if winter else fit.x)*size
	style.anchor_r=pinch(a.kind,close,winter)*size
	style.weight_r=lerpf(u,smoothstep(.0,.716,u),near_bag)
	style.pouch=left
	style.offer=right
	style.grain_size=size
	style.padded=winter
	style.hold_grain=smoothstep(.137,.231,t)*(1.-smoothstep(OPEN,EMPTY,t))*smoothstep(.76,.97,u)
	style.sprinkle=sin(PI*(t-OPEN)/(EMPTY-OPEN))*smoothstep(.74,.97,u) if t>OPEN and t<EMPTY else .0
	style.gaze=lerpf(float(style.get("gaze",.0)),.096*pull-.23*cast+.139*aim*(1.-pull),u)
	style.pitch=lerpf(float(style.get("pitch",.0)),-.354-.172*pull-.066*cast,u)
	style.smile=maxf(float(style.get("smile",.0)),(.286+.11*cast)*u)

# Paper pinched around the lower half, opening into two folded gussets.
# The creases and the rolled irregular lip continue on the inside.
const PAPER:=Color("d9a95e")
const LIP:=Color("efd395")
const GOLD:=Color("e2ad45")
const SHADOW:=Color("986332")
const FLOUR:=Color("f8df9f")
const LABEL:=Color("914329")
const RINGS:=[
	Vector3(.051,-.079,.039),Vector3(.055,-.069,.043),Vector3(.025,-.042,.031),
	Vector3(.0215,-.011,.031),Vector3(.0215,.029,.031),Vector3(.028,.046,.033),
	Vector3(.052,.065,.046),Vector3(.074,.090,.062),Vector3(.077,.102,.064),
	Vector3(.077,RIM,.064)]
const EDGE:=[Vector2(1.,.0),Vector2(.94,.63),Vector2(.856,.912),Vector2(.66,1.),
	Vector2(.0,.96),Vector2(-.66,1.),Vector2(-.891,.864),Vector2(-.97,.59),
	Vector2(-1.,.0),Vector2(-.93,-.62),Vector2(-.86,-.92),Vector2(-.67,-1.),
	Vector2(.0,-.967),Vector2(.69,-1.),Vector2(.893,-.884),Vector2(.947,-.657)]
var part:Parts

static func edge(row:int,i:int)->Vector3:
	var band:Vector3=RINGS[row]
	var uv:Vector2=EDGE[i]
	var swell:=smoothstep(.032,.096,band.y)
	var x:=uv.x*band.x
	var z:=uv.y*band.z
	if i%8==0:x*=.94-.189*swell
	if i%8==4:z+=.0023*swell*sin(i*1.73+row*.837)
	# The fingers grip one side. The opposite gusset stays plump with grain.
	var width:=clampf(-uv.x*3.,.0,1.) if uv.x!=.0 else .19
	if row<7:
		var bulge:float=[.012,.013,.043,.039,.037,.039,.017][row]
		x-=bulge*absf(uv.x)*width
		z+=signf(uv.y)*width*(bulge*.45+.003*sin(row*2.13+i*3.23))
		x+=width*.0056*sin(row*2.1+i*.7)
		if i%8==4:
			x-=.012
			z+=signf(uv.y)*.006*absf(sin(row*1.35+.3))
		if i==8:x+=.019*sin(row*.57+.45)
	var y:=band.y+.0039*sin(i*2.33-.58)*swell
	if row>0:y+=.003*sin(i*1.37+row*.754)
	return Vector3(x,y,z)

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color)->void:
	var head:=part.p.size()
	var n:=(b-a).cross(d-a).normalized()
	for pt:Vector3 in [a,b,c,d]:part.append(pt,n,tone,Vector2(.81,.0))
	part.face(head,head+1,head+2,head+3)

func fan(a:Vector3,b:Vector3,c:Vector3,tone:Color)->void:
	var head:=part.p.size()
	var n:=(b-a).cross(c-a).normalized()
	for pt:Vector3 in [a,b,c]:part.append(pt,n,tone,Vector2(.726,.0))
	part.ix.append_array(PackedInt32Array([head,head+2,head+1]))

func seed_at(builder:Parts,at:Vector3,i:int,scale_:float)->void:
	var grain:=Color("ad7430") if i%7==0 else GOLD if i%4==1 else FLOUR
	var axes:=Basis(Y,5.18*i)*Basis(Z,.273*sin(3.21*i))
	builder.ellipsoid(at,Vector3(.0062,.0027,.0031)*scale_,grain,.0,.573,axes,6,3)

func to_mesh()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=part.p
	a[Mesh.ARRAY_NORMAL]=part.n
	a[Mesh.ARRAY_COLOR]=part.c
	a[Mesh.ARRAY_TEX_UV]=part.tex
	a[Mesh.ARRAY_INDEX]=part.ix
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,part.mat)
	part=null
	return mesh

func packet(detailed:bool)->ArrayMesh:
	part=Parts.new()
	for i in EDGE.size():
		var j:=(i+1)%EDGE.size()
		var tone:=PAPER.darkened(.19 if i%8 in [0,7] else .03*(i%3))
		for row in RINGS.size()-1:
			var a:=edge(row,i)
			var b:=edge(row+1,i)
			var c:=edge(row+1,j)
			var d:=edge(row,j)
			var shade:Color=LIP if row==8 else (tone.darkened(.11) if row==0 else tone)
			panel(a,b,c,d,shade)
			if row>=6:
				var inward:=Vector3(.982,1.,.982)
				panel(d*inward,c*inward,b*inward,a*inward,SHADOW if row<8 else LIP)
				if row==8:panel(b,b*inward,c*inward,c,LIP)
		var lower:=Vector3(-.004,-.079,.0)
		var a:=edge(0,i)
		var b:=edge(0,j)
		fan(a,b,lower,SHADOW)
		var mound:=Vector3(.0,FILL,.0)
		var core:=Vector3(.0,.010,.0)
		var chord:=Vector3(.948,1.,.948)
		var fillet:=Color("d9a13f")
		panel(edge(6,j),edge(6,i),edge(6,i)*chord+core,edge(6,j)*chord+core,fillet)
		fan(edge(6,j)*chord+core,edge(6,i)*chord+core,mound,fillet)
	if detailed:
		# Herringbone stamp along the folded top. A stylised ear of wheat
		# on kraft paper, without labels or printed textures.
		var motif:=Basis(X,.555)
		var at:=Vector3(0.,.079,.0569)
		part.tube(at-motif.y*.010,at+motif.y*.009,.00078,LABEL,.0,.65,6)
		for j in 3:
			for side:int in [-1,1]:
				var pos:=at+motif.y*(.005*j-.004)+X*(side*.004)
				part.ellipsoid(pos,Vector3(.0056,.00186,.0012),LABEL,.0,.682,motif*Basis(Z,.56*side),6,4)
		for i in 42:
			var angle:=i*2.39
			var radius:=sqrt(float(i)/42.)
			var point:=Vector3(cos(angle)*.055*radius,FILL-.009*radius*radius,sin(angle)*.036*radius)
			seed_at(part,point,i,.863+.173*sin(i*3.23))
	return to_mesh()

func handful()->ArrayMesh:
	part=Parts.new()
	for i in 11:
		var az:=i*2.39
		var r:=sqrt(float(i)/11.)
		seed_at(part,Vector3(.015*cos(az)*r,.003*sin(az),.011*sin(az)*r),i,.92)
	return to_mesh()

func batch(mesh:ArrayMesh)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=CAPACITY
	mm.visible_instance_count=0
	var visual:=MultiMeshInstance3D.new()
	visual.multimesh=mm
	node.add_child(visual)
	bags.append(mm)

func build(p)->void:
	reset()
	node=Node3D.new()
	node.name="Зёрна"
	p.models.root.add_child(node)
	batch(packet(true))
	batch(packet(false))
	batch(handful())

func reset()->void:
	if is_instance_valid(node):node.queue_free()
	node=null
	bags.clear()
	used.fill(0)

func put(i:int,frame:Transform3D)->void:
	if used[i]==CAPACITY:return
	bags[i].set_instance_transform(used[i],frame)
	used[i]+=1

func finish()->void:
	for i in bags.size():
		if bags[i].visible_instance_count!=used[i]:bags[i].visible_instance_count=used[i]
	used.fill(0)

func draw(p,a,style:Dictionary,distance_squared:float)->Vector3:
	if not style.has("pouch"):return Vector3(a.xz.x,a.y,a.xz.y)
	if not is_instance_valid(node):build(p)
	var m:=Transform3D(Basis(Y,a.look+a.body_yaw).scaled(Vector3.ONE*a.size),Vector3(a.xz.x,a.y+.006,a.xz.y))
	var unit:float=style.grain_size
	var bag:Vector3=style.get("contact_l",style.trade_l)
	var hand:Vector3=style.get("contact_r",style.trade_r)
	var detail:=distance_squared<12.*12.
	var frame:=Transform3D(style.pouch.scaled(Vector3.ONE*unit),bag)
	put(0 if detail else 1,m*frame)
	# Roll the grains across the fingers as they uncurl. The emitter is the
	# same point as the handful, including its world orientation and scale.
	var roll:=1.-smoothstep(.119,.59,float(style.grip_r))
	var aim:=Vector3(.026,.022,.001).lerp(Vector3(.038,-.026,.004),roll)
	if style.padded:aim.x+=.009
	elif a.kind==21:aim.x-=.004
	hand+=style.offer*(aim*unit-style.anchor_r)
	var origin:=m*hand
	if detail and style.hold_grain>.022:
		var size:=unit*sqrt(float(style.hold_grain))
		var turn:=Basis(style.offer.z,style.offer.x,style.offer.y)
		put(2,m*Transform3D(turn.scaled(Vector3.ONE*size),hand))
	return origin
