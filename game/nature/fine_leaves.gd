extends RefCounted
## The nearest broad-leaved trees carry separate modelled leaves instead of
## cards. Each small card of the near crown becomes one twig with leaves, at the
## same place, so the crown keeps its shape while the two are blended.
const TREES:=6
const POOL:=8
const REACH:=17.
const SLOTS:=8
# leaves on a twig, length and half width of a leaf (share of the twig), outline
const FORM:={
	0:[21,.140,.062,0],3:[21,.168,.077,0],4:[12,.265,.150,1],
	5:[9,.400,.120,2],6:[18,.170,.062,0],10:[20,.160,.075,0]}
const COLOUR:={
	0:Color(.212,.3008,.0281),3:Color(.1329,.203,.0299),4:Color(.1326,.229,.0191),
	5:Color(.1831,.2711,.0388),6:Color(.2005,.3028,.029),10:Color(.1329,.203,.0299)}
var flora:Node3D
var sets:={}
# The same crowns with leaves of four triangles, beyond NEAR metres.
var distant:={}
const NEAR:=6.5
var pool:Array[MultiMeshInstance3D]=[]
var slots:=[]          # key, tree data, blend, wanted, slot of the crown
var at:=Vector2(1e9,1e9)
var look:=Vector2.ZERO
var stamp:=0
var active:=true
var winter:=0.
var level:=TREES

func build(owner_:Node3D)->void:
	flora=owner_
	for kind:int in FORM:
		var form:Array=FORM[kind]
		var mat:ShaderMaterial=flora.shader("fine_leaf")
		mat.set_shader_parameter("species",float(kind))
		mat.set_shader_parameter("outline",form[3])
		mat.set_shader_parameter("base_colour",COLOUR[kind]*Color(flora.leaf_mats[kind][0].get_shader_parameter("tint")).srgb_to_linear())
		var mesh:=twig(form,kind,false)
		mesh.surface_set_material(0,mat)
		var light:=twig(form,kind,true)
		light.surface_set_material(0,mat)
		for v in Flora.VARS:
			var slot:int=kind*Flora.VARS+v
			sets[slot]=crown(flora.meshes[slot][0],mesh)
			var far:MultiMesh=sets[slot].duplicate()
			far.mesh=light
			far.custom_aabb=sets[slot].custom_aabb
			distant[slot]=far
	for i in POOL:
		var mi:=MultiMeshInstance3D.new()
		mi.visible=false
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flora.add_child(mi)
		pool.append(mi)
		slots.append(["",PackedFloat32Array(),0.,false,-1])

func crown(source:ArrayMesh,mesh:ArrayMesh)->MultiMesh:
	var a:=source.surface_get_arrays(source.get_surface_count()-1)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
	# The innermost twigs carry few leaves on a living tree and are hidden by
	# the others. Leave out the darkest quarter of them.
	var order:=[]
	for i in p.size()/4:order.append(Vector2((c[i*4].r+c[i*4+2].r)*.5,i))
	order.sort_custom(func(a_,b_):return a_.x>b_.x)
	order.resize(int(order.size()*.74))
	var count:=order.size()
	var data:=PackedFloat32Array()
	data.resize(count*16)
	for i in count:
		var k:=int(order[i].y)*4
		var root:=(p[k]+p[k+1])*.5
		var grow:=(p[k+2]+p[k+3])*.5-root
		var flat:=p[k+1]-p[k]
		var size:=(grow.length()+flat.length())*.5
		var y:=grow.normalized()
		var x:=(flat-y*flat.dot(y)).normalized()
		var z:=x.cross(y)
		if z.dot(n[k+2])<0.:
			z=-z
			x=-x
		x*=size
		y*=size
		z*=size
		var o:=i*16
		data[o]=x.x;data[o+1]=y.x;data[o+2]=z.x;data[o+3]=root.x
		data[o+4]=x.y;data[o+5]=y.y;data[o+6]=z.y;data[o+7]=root.y
		data[o+8]=x.z;data[o+9]=y.z;data[o+10]=z.z;data[o+11]=root.z
		var m:=(n[k]+n[k+1]+n[k+2]+n[k+3]).normalized()
		var e:=m/(absf(m.x)+absf(m.y)+absf(m.z))
		var f:=Vector2(e.x,e.z)
		if e.y<0.:f=Vector2((1.-absf(e.z))*(-1. if e.x<0. else 1.),(1.-absf(e.x))*(-1. if e.z<0. else 1.))
		data[o+12]=(c[k].r+c[k+2].r)*.5
		data[o+13]=c[k+2].b
		data[o+14]=f.x
		data[o+15]=f.y
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=count
	mm.buffer=data
	# Bounds of the foliage alone, the stem below it does not count.
	var box:=AABB(p[0],Vector3.ZERO)
	for q in p:box=box.expand(q)
	mm.set_meta("box",box)
	mm.custom_aabb=box.grow(.8)
	return mm

func twig(form:Array,kind:int,light:bool)->ArrayMesh:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var t:=PackedFloat32Array()
	var u:=PackedVector2Array()
	var c:=PackedColorArray()
	var ix:=PackedInt32Array()
	var rng:=RandomNumberGenerator.new()
	rng.seed=4100+kind
	var count:int=form[0]
	# A forked twig: the leader and two side shoots.
	var forks:=[[Vector3(0,0,0),Vector3(.02,.86,.05)],[Vector3(0,.18,0),Vector3(-.38,.66,.10)],[Vector3(0,.30,0),Vector3(.37,.74,-.08)]]
	for f:Array in forks:
		var side:=Vector3(.0065,0,0)
		var k:=v.size()
		for pt:Vector3 in [f[0]-side,f[0]+side,f[1]]:
			v.append(pt)
			n.append(Vector3.BACK)
			t.append_array([0.,1.,0.,1.])
			u.append(Vector2(.5,0))
			c.append(Color(.5,clampf(pt.y,0.,1.),1.))
		ix.append_array([k,k+1,k+2])
	for i in count:
		var f:Array=forks[i%3]
		var s:=(i/3+.6+rng.randf_range(-.2,.2))/ceilf(count/3.)
		var stem:Vector3=f[1]-f[0]
		var at_:Vector3=f[0]+stem*clampf(s,.05,1.)
		var sign_:=1. if (i/3)%2 else -1.
		var y:=stem.normalized()
		var x:=Vector3(y.y,-y.x,0).normalized()
		# Leaves leave the twig sideways, the last ones carry on forward.
		var dir:=(x*sign_*(1.05-.55*s)+y*(.35+.65*s)+Vector3.BACK*rng.randf_range(-.55,.75)).normalized()
		var normal:=(Vector3.BACK+Vector3(rng.randf_range(-.75,.75),rng.randf_range(-.6,.75),0)).normalized()
		var across:=dir.cross(normal).normalized()
		normal=across.cross(dir).normalized()
		var size:float=form[1]*rng.randf_range(.72,1.22)
		var wide:float=form[2]*size/form[1]*rng.randf_range(.88,1.12)
		at_+=dir*size*.16
		var fold:=rng.randf_range(.22,.55)
		var droop:=rng.randf_range(.05,.34)
		var twist:=rng.randf_range(-.35,.35)
		var own:=rng.randf()
		var layout:Array
		var tri:Array
		if light:
			layout=[[-1.,0.],[0.,0.],[1.,0.],[-1.,1.],[0.,1.],[1.,1.]]
			tri=[0,3,1,1,3,4,1,4,2,2,4,5]
		elif form[3]==0:
			layout=[[-.62,0.],[.62,0.],[-1.,.32],[1.,.32],[-.62,.74],[.62,.74],[0.,1.],[0.,.42]]
			tri=[7,1,0,7,3,1,7,5,3,7,6,5,7,4,6,7,2,4,7,0,2]
		else:
			layout=[[-1.,0.],[0.,0.],[1.,0.],[-1.,.5],[0.,.5],[1.,.5],[-1.,1.],[0.,1.],[1.,1.]]
			tri=[0,3,1,1,3,4,1,4,2,2,4,5,3,6,4,4,6,7,4,7,5,5,7,8]
		var first:=v.size()
		for q:Array in layout:
			var w:float=q[0]
			var l:float=q[1]
			var p:=at_+dir*size*l+across*wide*w
			p+=normal*(wide*absf(w)*fold+wide*w*twist*l-size*droop*l*l)
			var m:=(normal-across*w*fold*1.5-across*twist*l+dir*droop*2.*l).normalized()
			v.append(p)
			n.append(m)
			t.append_array([dir.x,dir.y,dir.z,1.])
			u.append(Vector2(w*.5+.5,l))
			c.append(Color(own,clampf(.30+.75*at_.y+.3*absf(at_.x)+normal.z*.05,0.,1.),0.))
		for k:int in tri:ix.append(first+k)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TANGENT]=t
	a[Mesh.ARRAY_TEX_UV]=u
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_INDEX]=ix
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

func choose(p:Vector3,ahead:Vector2)->void:
	var q:=Vector2(p.x,p.z)
	var found:=[]
	var centre:=Vector2i(floori(q.x/Flora.CELL),floori(q.y/Flora.CELL))
	for i in range(-1,2):
		for j in range(-1,2):
			var cell:Dictionary=flora.cells.get(centre+Vector2i(i,j),{})
			for slot:int in cell:
				if not sets.has(slot):continue
				var d:PackedFloat32Array=cell[slot]
				for k in range(0,d.size(),16):
					var to:=Vector2(d[k+3],d[k+11])-q
					var far:=to.length()
					if far>REACH:continue
					# Trees behind the back wait, those being shown stay a little longer.
					var key:="%.2f %.2f"%[d[k+3],d[k+11]]
					var held:=false
					for s:Array in slots:held=held or (s[3] and s[0]==key)
					var rank:=far+(9. if to.dot(ahead)<-1.5 else 0.)-(2.5 if held else 0.)
					found.append([rank,key,slot,d.slice(k,k+16)])
	found.sort_custom(func(a,b):return a[0]<b[0])
	if found.size()>level:found.resize(level)
	var want:={}
	for f:Array in found:want[f[1]]=f
	for s:Array in slots:
		s[3]=want.has(s[0])
		if s[3]:want.erase(s[0])
	for key:String in want:
		for i in POOL:
			var s:Array=slots[i]
			if s[3] or s[2]>0.:continue
			var f:Array=want[key]
			var d:PackedFloat32Array=f[3]
			slots[i]=[key,d,0.,true,f[2]]
			var mi:=pool[i]
			mi.transform=Transform3D(Vector3(d[0],d[4],d[8]),Vector3(d[1],d[5],d[9]),Vector3(d[2],d[6],d[10]),Vector3(d[3],d[7],d[11]))
			var box:AABB=sets[f[2]].get_meta("box")
			var mid:=box.get_center()
			mi.set_instance_shader_parameter("dome",Vector3(mid.y,maxf(box.size.x,box.size.z)*.47,box.size.y*.5))
			mi.set_instance_shader_parameter("stand",Vector4(d[0],d[2],d[5],d[12]))
			break

## Half a metre of slack keeps a tree from changing back and forth.
func refine(q:Vector2)->void:
	for i in POOL:
		var s:Array=slots[i]
		if s[4]<0 or (s[2]<=0. and not s[3]):continue
		var far:=Vector2(s[1][3],s[1][11]).distance_to(q)
		var mi:=pool[i]
		var close:=far<NEAR+(.5 if mi.multimesh==sets[s[4]] else -.5)
		var mm:MultiMesh=sets[s[4]] if close else distant[s[4]]
		if mi.multimesh!=mm:mi.multimesh=mm

func follow(p:Vector3)->void:
	if not flora or pool.is_empty():return
	var q:=Vector2(p.x,p.z)
	var cam:=flora.get_viewport().get_camera_3d()
	var back:=cam.global_transform.basis.z if cam else Vector3.BACK
	var ahead:=-Vector2(back.x,back.z).normalized()
	var instant:=q.distance_to(at)>30.
	var on:=active and winter<.02
	if not on:
		for s:Array in slots:s[3]=false
		at=Vector2(1e9,1e9)
	elif q.distance_to(at)>.8 or ahead.dot(look)<.9:
		at=q
		look=ahead
		choose(p,ahead)
	refine(q)
	var now:=Time.get_ticks_msec()
	var step:=1. if instant else clampf((now-stamp)/450.,0.,.25)
	stamp=now
	var moved:=false
	for i in POOL:
		var s:Array=slots[i]
		var goal:=1. if s[3] else 0.
		if s[2]==goal:continue
		moved=true
		s[2]=move_toward(s[2],goal,step)
		pool[i].visible=s[2]>0.
		pool[i].set_instance_shader_parameter("shown",s[2])
	if not moved:return
	var list:=PackedVector4Array()
	for i in SLOTS:
		var s:Array=slots[i]
		list.append(Vector4(s[1][3],s[1][11],s[2],0.) if s[2]>0. else Vector4(1e7,1e7,0.,0.))
	for kind:int in FORM:
		flora.leaf_mats[kind][0].set_shader_parameter("wholes",SLOTS)
		flora.leaf_mats[kind][0].set_shader_parameter("whole",list)
