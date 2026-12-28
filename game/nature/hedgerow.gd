extends ArrayMesh
## An instanced mid-distance spray, a close layer of botanically arranged
## leaves on forked stems, and shallow soil. All use the same local origin.
## The first two habits are the same clipped shrub grown from different
## stools. The others are free-standing plants with their own height, branch
## angle, leaf and colour (game/sh/hedge.gdshader). The species along the ponds are not documented.
const CLIPPED:=2
const HABITS:=[
	{"seed":180876,"stems":17,"outer":11,"reach":[.322,.435],"high":[.487,.853],"core":[.835,.976],"side":[.361,.529],"top":1.032,"arch":.0,"leaf":1.,"slim":1.,
		"cards":108,"mid":.453,"rise":[-.303,.252],"hub":[.033,.236],"card":[.249,.385],"shade":1.},
	{"seed":55217,"stems":16,"outer":10,"reach":[.309,.451],"high":[.452,.871],"core":[.791,.993],"side":[.347,.537],"top":1.041,"arch":.0,"leaf":1.04,"slim":.96,
		"cards":104,"mid":.446,"rise":[-.297,.266],"hub":[.029,.247],"card":[.241,.391],"shade":1.},
	# Low and wide, small dark leaves held close to the wood.
	{"seed":7319,"stems":19,"outer":14,"reach":[.351,.552],"high":[.281,.542],"core":[.531,.683],"side":[.402,.611],"top":.742,"arch":.05,"leaf":.73,"slim":1.21,
		"cards":88,"mid":.313,"rise":[-.213,.161],"hub":[.061,.334],"card":[.181,.287],"shade":.77},
	# Tall stems with a clear foot and large leaves.
	{"seed":90121,"stems":12,"outer":7,"reach":[.217,.391],"high":[.823,1.163],"core":[1.131,1.372],"side":[.251,.447],"top":1.413,"arch":.0,"leaf":1.33,"slim":1.03,
		"cards":82,"mid":.683,"rise":[-.394,.449],"hub":[.021,.201],"card":[.221,.353],"shade":1.},
	# Long wands bending over, narrow leaves of a fresh yellow-green.
	{"seed":33407,"stems":20,"outer":15,"reach":[.427,.613],"high":[.413,.749],"core":[.771,.947],"side":[.379,.587],"top":.961,"arch":.23,"leaf":.87,"slim":.63,
		"cards":79,"mid":.437,"rise":[-.251,.274],"hub":[.031,.281],"card":[.187,.319],"shade":1.12},
	# A thin, lopsided young plant. Its stems show through the leaves.
	{"seed":61543,"stems":9,"outer":6,"reach":[.203,.401],"high":[.447,.831],"core":[.769,1.013],"side":[.229,.433],"top":1.043,"arch":.04,"leaf":1.09,"slim":.91,
		"cards":43,"mid":.471,"rise":[-.271,.303],"hub":[.013,.187],"card":[.197,.307],"shade":1.05},
]
var sprays:=[]
var twigs:=[]
var paint:ShaderMaterial
var habit:=0
var soil:ArrayMesh
var b
var h:Dictionary
var rng:=RandomNumberGenerator.new()
const UP:=Vector3.UP
const FAR:=26.
const PATCH:=8.

func configure(land:World,coarse:Array,make:Callable)->void:
	sprays=coarse
	paint=ShaderMaterial.new()
	paint.shader=preload("res://game/sh/hedge.gdshader")
	land.feed(paint)
	for k in HABITS.size():
		habit=k
		h=HABITS[k]
		b=make.call()
		twigs.append(grow())
	b=null
	loam(make.call())

func between(key:String)->float:
	return rng.randf_range(h[key][0],h[key][1])

func grow()->ArrayMesh:
	rng.seed=h.seed
	var mesh:=ArrayMesh.new()
	# Multiple primary stems rise from the same stool. A mix of short,
	# clipped branches and tender shoots makes a broken top silhouette.
	for j in int(h.stems):
		var az:=2.399963*j
		var d:=radial(az)
		var side:=radial(az+1.57)
		var inward:bool=j>=h.outer
		var reach:=rng.randf_range(.031,.229) if inward else between("reach")
		var high:=between("core") if inward else between("high")
		var start:=d*rng.randf_range(.006,.136)-UP*.095
		var elbow:=start*.793+d*reach*.178+side*rng.randf_range(-.047,.048)+UP*.279*minf(1.,high*1.5)
		var bow:float=h.arch*(.35 if inward else 1.)
		var centre:=elbow.lerp(d*reach+high*UP,.47)+side*rng.randf_range(-.035,.035)+UP*bow*.62
		var top:=d*reach+(high-bow*.41)*UP
		var thick:=rng.randf_range(.009,.022)
		stem(start,elbow,thick,thick*.68,6)
		stem(elbow,centre,thick*.68,.0053,5)
		stem(centre,top,.0053,.00163,4)
		leaves(centre,top,az,8)
		for k in 5:
			var s:=1. if k%2==0 else -1.
			var turn:=az+s*rng.randf_range(.23,1.04)
			var base:=elbow.lerp(centre,k*.42) if k<3 else centre.lerp(top,.34 if k==3 else .65)
			var radius:=between("side") if not inward else rng.randf_range(.144,.326)
			var y:=minf(base.y+.21*(1.-bow*2.7)+rng.randf_range(-.14,.12),h.top)
			if k==0 and not inward:y=base.y+rng.randf_range(-.073,.116)
			var tip:=radial(turn)*radius+UP*y
			var fork:=base.lerp(tip,.509)+d*.018-UP*(.041-bow*.4)
			stem(base,fork,.00465,.00321,4)
			stem(fork,tip,.00321,.00134,3)
			leaves(fork,tip,turn,8)
	b.add(mesh,paint)
	mesh.set_meta("detailed_foliage",true)
	return mesh

func radial(a:float)->Vector3:return Vector3(cos(a),0,sin(a))

func vertex(p:Vector3,n:Vector3,uv:Vector2,ink:Color)->void:
	b.v.append(p)
	b.n.append(n.normalized())
	b.u.append(uv)
	b.c.append(ink)

func stem(p:Vector3,q:Vector3,r0:float,r1:float,sides:int)->void:
	var start:int=b.v.size()
	var d:=(q-p).normalized()
	var left:=d.cross(Vector3(.346,.284,.98)).normalized()
	var hue:=rng.randf()
	for i in sides:
		var u:=float(i)/sides
		var n:=left.rotated(d,u*TAU)
		vertex(p+n*r0,n,Vector2(u,p.y),Color(.19,hue,.0))
		vertex(q+n*r1,n,Vector2(u,q.y),Color(.19,hue,.0))
		var a:=start+i*2
		var h:=start+((i+1)%sides)*2
		b.i.append_array([a,a+1,h,h,a+1,h+1])

func leaves(base:Vector3,end:Vector3,az:float,count:int)->void:
	var axis:=(end-base).normalized()
	var left:=axis.cross(radial(az+1.31)).normalized()
	for i in count:
		var f:=float(i+1)/count
		var p:=base.lerp(end,f)
		var outward:=left.rotated(axis,2.4*i+az)
		var dir:=axis*.552+outward*.893+UP*rng.randf_range(.17,.56)
		var length_:=rng.randf_range(.049,.096)*(1.-f*.21)*float(h.leaf)
		var side:=dir.cross(UP)
		if side.length_squared()<.001:side=axis.cross(dir)
		side=side.normalized().rotated(dir.normalized(),rng.randf_range(-.515,.516))
		var normal:=side.cross(dir).normalized()
		var tone:=rng.randf()
		var spread:=rng.randf_range(.216,.331)*float(h.slim)
		dir=dir.normalized()
		var idx:int=b.v.size()
		var outer:=clampf(p.y*.772+Vector2(p.x,p.z).length()*.84,.0,1.)
		for j in 4:
			var u:=j/3.
			var tip:=p+dir*u*length_+normal*length_*(.127*sin(PI*u)-.062*u)
			var r:=length_*spread*(.014 if j==0 else 1. if j==1 else .813)
			for k:float in ([-1.,1.] if j<3 else [.0]):
				var nn:=normal+side*k*.294+dir*((u-.47)*.778)
				vertex(tip+side*r*k,nn,Vector2(k,u),Color(outer,tone,.3+.08*habit,u))
		for m in 2:
			var v:=idx+2*m
			b.i.append_array([v,v+1,v+2,v+2,v+1,v+3])
		b.i.append_array([idx+4,idx+5,idx+6])

func loam(buffer)->void:
	soil=ArrayMesh.new()
	b=buffer
	for k in 5:
		var distance_:=float(k)/4.
		for i in 23:
			var d:=radial(i*TAU/23.)
			var p:=d*distance_*rng.randf_range(.378,.492)
			p.y=(.015+.044*(1.-distance_)+.023*rng.randf()) if k<4 else -.024
			vertex(p,UP+d*.143,Vector2(p.x,p.z),Color(distance_,rng.randf(),1.))
			if k>0:
				var a:=(k-1)*23+i
				var j:=(k-1)*23+((i+1)%23)
				if k>1:b.i.append_array([a,a+23,j])
				b.i.append_array([j,a+23,j+23])
	b.add(soil,paint)
	b=null

## Without `loose` the sites form a clipped hedge of one species. Loose sites
## are single plants, where neighbours never share a habit.
func plant(t:Town,sites:Array,limit:float,loose:=false)->void:
	var broad:={}
	var close:={}
	var earth:={}
	var last:=-1
	for raw:Transform3D in sites:
		var o:=raw.origin
		# Position-dependent and independent of the order cities are loaded.
		rng.seed=hash(Vector2i(roundi(o.x*113.),roundi(o.z*113.)))
		var local:=raw.basis.get_scale().abs()
		var z:=raw.basis.z.normalized()
		var ground:=t.world.ground(o.x,o.z)
		var bed:=absf(o.y-ground)<.112
		var root:=o
		if bed:
			root+=z*rng.randf_range(-.061,.061)
			root+=raw.basis.x.normalized()*rng.randf_range(-.048,.048)
			root.y=t.world.ground(root.x,root.z)-.019
		var wave:=sin(o.x*1.52+o.z*.683)*.079+.026*cos(o.z*3.47-o.x*1.416)
		var gain:=rng.randf_range(.878,1.081)
		local*=Vector3(rng.randf_range(.884,1.108),gain+wave,rng.randf_range(.917,1.107))
		var az:=rng.randf()*TAU
		var basis:=Basis(UP,az).rotated(Vector3.RIGHT,rng.randf_range(-.081,.081))
		var bush:=Transform3D(basis.scaled_local(local),root)
		var kind:=rng.randi()%CLIPPED
		if loose:
			kind=CLIPPED+rng.randi()%(HABITS.size()-CLIPPED)
			if kind==last:kind=CLIPPED+(kind-CLIPPED+1)%(HABITS.size()-CLIPPED)
			last=kind
		broad.get_or_add(kind,[]).append(bush)
		var tile:=Vector2i((Vector2(root.x,root.z)/PATCH).floor())
		close.get_or_add(Vector3i(tile.x,tile.y,kind),[]).append(bush)
		if bed:
			var pad:=.52 if loose else 1.
			var ellipse:=Basis(UP,az).scaled_local(Vector3(local.x*pad,1.-.4*float(loose),local.z*pad))
			earth.get_or_add(tile,[]).append(Transform3D(ellipse,root))
	for kind:int in broad:t.many(sprays[kind],broad[kind],[],limit)
	for key:Vector3i in close:t.many(twigs[key.z],close[key],[],FAR,false)
	for batch:Array in earth.values():t.many(soil,batch,[],FAR+5.,false)
