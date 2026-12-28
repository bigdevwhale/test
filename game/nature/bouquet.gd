extends RefCounted
## Solid parts of the plants in bloom.gdshader. COLOR.g*8 names the part, COLOR.b
## is a random number of the leaf or the ring of a petal, UV is (side, along).
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var u:=PackedVector2Array()
var c:=PackedColorArray()
var own:=PackedFloat32Array()
var i:=PackedInt32Array()
var rng:=RandomNumberGenerator.new()

func point(p:Vector3,normal:Vector3,uv:Vector2,part:int,seed_:float,at:=Vector3.ZERO,turn:=0.)->void:
	v.append(p)
	n.append(normal)
	u.append(uv)
	c.append(Color(1.,part/8.,seed_))
	own.append_array([at.x,at.y,at.z,turn])

func finish()->ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=u
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_CUSTOM0]=own
	a[Mesh.ARRAY_INDEX]=i
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb=AABB(Vector3(-1.2,-.2,-1.2),Vector3(2.4,2.2,2.4))
	return mesh

func tube(from:Vector3,to:Vector3,r0:float,r1:float,part:int,seed_:float,sides:=3)->void:
	var axis:=(to-from).normalized()
	var x:=axis.cross(Vector3.FORWARD).normalized()
	var start:=v.size()
	for k in sides:
		var d:=x.rotated(axis,TAU*k/sides)
		point(from+d*r0,d,Vector2(.5,0),part,seed_)
		point(to+d*r1,d,Vector2(.5,1),part,seed_)
	for k in sides:
		var a:=start+2*k
		var b:=start+2*((k+1)%sides)
		i.append_array([a,b,a+1,a+1,b,b+1])

func leaf(root:Vector3,turn:float,length_:float,rise:float,width:float)->void:
	var out:=Vector3(cos(turn),0,sin(turn))
	var across:=Vector3(-out.z,0,out.x)
	var seed_:=rng.randf()
	var start:=v.size()
	for k in 4:
		var t:=k/3.
		var at:=root+out*length_*t+Vector3.UP*(rise*(t-.62*t*t))
		var half:float=width*[.25,1.,.72,0.][k]
		var normal:=(Vector3.UP-out*(rise/length_)*(1.-1.24*t)).normalized()
		for s:float in ([-1.,1.] if k<3 else [0.]):
			point(at+across*s*half+Vector3.UP*half*.35*absf(s),(normal-across*s*.5).normalized(),Vector2(s,t),1,seed_)
	for k in 2:i.append_array([start+2*k,start+2*k+1,start+2*k+2,start+2*k+2,start+2*k+1,start+2*k+3])
	i.append_array([start+4,start+5,start+6])

func flowers()->ArrayMesh:
	rng.seed=7641
	for j in 3:
		var a:=j*2.21+.4
		var root:=Vector3(cos(a),0,sin(a))*.035
		var knee:=root+Vector3(cos(a)*.07,.46+.07*j,sin(a)*.07)
		var head:=knee+Vector3(cos(a+.5)*.11,.36-.05*j,sin(a+.5)*.11)
		tube(root,knee,.011,.009,0,.35)
		tube(knee,head,.009,.007,0,.35)
		leaf(root.lerp(knee,.35),a+1.9,.24,.16,.030)
		leaf(root.lerp(knee,.72),a-1.3,.19,.13,.024)
		var petals:=16
		for k in petals:
			var turn:=TAU*k/petals*(1. if j%2 else -1.)+j
			var ring:=fmod(k*.618,1.)
			var start:=v.size()
			for t:Vector2 in [Vector2(-.5,0),Vector2(.5,0),Vector2(-1,.62),Vector2(1,.62),Vector2(0,1)]:
				point(head,Vector3.UP,t,2,ring,head,turn)
			i.append_array([start,start+1,start+2,start+2,start+1,start+3,start+2,start+3,start+4])
		# The raised centre.
		var hub:=v.size()
		point(head+Vector3.UP*.034,Vector3.UP,Vector2(.5,1),3,.5,head)
		for k in 6:
			var d:=Vector3(cos(k*TAU/6.),0,sin(k*TAU/6.))
			point(head+d*.043+Vector3.UP*.006,(d+Vector3.UP*.5).normalized(),Vector2(.5,0),3,.5,head)
		for k in 6:i.append_array([hub,hub+1+k,hub+1+(k+1)%6])
	for k in 5:leaf(Vector3.ZERO,k*2.4+.3,rng.randf_range(.2,.3),.12,.036)
	return finish()

func wild()->ArrayMesh:
	rng.seed=9127
	for j in 16:
		var turn:=j*2.399963+rng.randf_range(-.3,.3)
		var root:=Vector3(cos(turn),0,sin(turn))*rng.randf_range(.01,.09)
		var seed_:=rng.randf()
		var start:=v.size()
		for k in 6:
			for s:float in [-1.,0.,1.]:point(root,Vector3.UP,Vector2(s,k/5.),1,seed_,root,turn)
		for k in 5:
			for q in 2:
				var a:=start+3*k+q
				i.append_array([a,a+1,a+3,a+3,a+1,a+4])
	for j in 3:
		var a:=j*2.1+.7
		var root:=Vector3(cos(a),0,sin(a))*.04
		var top:=root+Vector3(cos(a)*.07,.86+.07*j,sin(a)*.07)
		var way:=(top-root).normalized()
		tube(root,top,.0045,.003,2,.3)
		tube(top-way*.17,top-way*.05,.0105,.0105,3,.3,6)
	return finish()
