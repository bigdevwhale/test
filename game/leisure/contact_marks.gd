extends Node3D
## Short-lived debris in world space. Persistent rub marks use the saloon's
## existing enamel triangles in body space. No physics objects or decals.
const HOT=preload("res://game/sh/contact_spray.gdshader")
const PIECE=preload("res://game/sh/contact_debris.gdshader")
const RUB=preload("res://game/sh/contact_paint.gdshader")
const Contact=preload("res://game/leisure/car_contacts.gd")
const LIMIT:=48
const PATCHES:=6
enum {STONE, BARK, SCALE, LEAF, SNOW, WATER, DUST, SPARK}

class Grain:
	var kind:=0
	var age:=.0
	var life:=.0
	var pos:=Vector3.ZERO
	var v:=Vector3.ZERO
	var size:=Vector3.ONE
	var axis:=Vector3.UP
	var spin:=.0
	var angle:=.0
	var shade:=Color.WHITE
	var air:=.0
	var rest:=false
	var floor_at:=Vector3.ZERO
	var floor_n:=Vector3.UP

class Batch extends MultiMeshInstance3D:
	var used:=0
	var bounds:=AABB()

	func setup(source:ArrayMesh)->void:
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		multimesh=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data=true
		multimesh.mesh=source
		multimesh.instance_count=LIMIT
		multimesh.visible_instance_count=0
		hide()

	func place(p:Vector3,b:Basis,c:Color)->void:
		if used:bounds=bounds.expand(p)
		else:bounds=AABB(p,Vector3.ZERO)
		multimesh.set_instance_transform(used,Transform3D(b,p))
		multimesh.set_instance_custom_data(used,c)
		used+=1

	func publish()->void:
		if used:multimesh.custom_aabb=bounds.grow(.72)
		multimesh.visible_instance_count=used
		visible=used>0
		used=0

var _driver:Walker
var _grains:Array[Grain]=[]
var _active:=0
var _replace:=0
var _haze:=Batch.new()
var _leaves:=Batch.new()
var _bits:=Batch.new()
var _serial:=-1
var _next:=.0
var _local_y:=.5
var _chassis:=Transform3D.IDENTITY
var _chassis_inverse:=Transform3D.IDENTITY
var _random:=RandomNumberGenerator.new()
var _climate
var _scratches:=MeshInstance3D.new()
var _lacquer:=ShaderMaterial.new()
var _patches:Array[Array]=[]
var _panels:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _faces:Array[PackedInt32Array]=[]
var _area:Array[PackedVector4Array]=[]

func setup(w:Walker,body:Node3D)->void:
	_driver=w
	top_level=true
	global_transform=Transform3D.IDENTITY
	var scene:=w.get_parent()
	if scene and "sky" in scene and scene.sky:_climate=scene.sky.climate
	for i in LIMIT:_grains.append(Grain.new())
	var material:=ShaderMaterial.new()
	material.shader=PIECE
	_bits.setup(_stone(material))
	_leaves.setup(_leaf(material))
	var plume:=ShaderMaterial.new()
	plume.shader=HOT
	_haze.setup(_quad(plume))
	for batch in [_bits,_leaves,_haze]:add_child(batch)
	_lacquer.shader=RUB
	_scratches.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scratches.visibility_range_end=23.
	_scratches.hide()
	body.add_child(_scratches)
	if w.town and w.town.streets and w.town.streets.models.has(0):
		_panels_from(w.town.streets.models[0])

func reset(clear_paint:=true)->void:
	_serial=-1
	_next=.0
	_active=0
	_replace=0
	for batch in [_bits,_leaves,_haze]:batch.publish()
	if clear_paint:
		_patches.clear()
		_scratches.hide()
		_scratches.mesh=null

static func _model(verts:PackedVector3Array,uv:PackedVector2Array,ids:PackedInt32Array,
		mat:ShaderMaterial,leaf:=false)->ArrayMesh:
	var result:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_INDEX]=ids
	var flags:=PackedVector2Array()
	flags.resize(verts.size())
	flags.fill(Vector2.RIGHT if leaf else Vector2.ZERO)
	a[Mesh.ARRAY_TEX_UV2]=flags
	if not uv.is_empty():a[Mesh.ARRAY_TEX_UV]=uv
	var normals:=PackedVector3Array()
	normals.resize(verts.size())
	for k in range(0,ids.size(),3):
		var p:=verts[ids[k]]
		var n:=(verts[ids[k+2]]-p).cross(verts[ids[k+1]]-p).normalized()
		for j in 3:normals[ids[k+j]]+=n
	for i in normals.size():normals[i]=normals[i].normalized()
	a[Mesh.ARRAY_NORMAL]=normals
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,mat)
	return result

static func _stone(mat:ShaderMaterial)->ArrayMesh:
	# A broken wedge with a pointed end, large flat facet and uneven back.
	var base:=PackedVector3Array([Vector3(-.57,-.39,-.44),Vector3(-.44,-.33,.48),
		Vector3(.55,-.24,.23),Vector3(.34,-.39,-.38),Vector3(-.26,.46,-.13),
		Vector3(.174,.12,.16)])
	var faces:=PackedInt32Array([0,1,2,2,3,0,0,4,1,1,4,5,1,5,2,2,5,3,3,5,4,3,4,0])
	var verts:=PackedVector3Array()
	var ids:=PackedInt32Array()
	for i in faces:
		ids.append(verts.size())
		verts.append(base[i])
	return _model(verts,PackedVector2Array(),ids,mat)

static func _leaf(mat:ShaderMaterial)->ArrayMesh:
	var verts:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	# Narrow stalk and folded blade with alternating teeth.
	for j in 13:
		var t:=j/12.
		var span:=.018 if j<2 else .48*pow(maxf(.0,sin((t-.094)*PI/.907)),.661)
		if j%2==0:span*=.788
		for i in 3:
			var x:=float(i-1)
			verts.append(Vector3((t-.5),.19*t*t-.17*absf(x)*span+sin(t*5.)*x*.049,x*span))
			uv.append(Vector2(float(i)*.5,t))
		if j==0:continue
		for k in [0,1,3,1,4,3,1,2,4,2,5,4]:ids.append((j-1)*3+k)
	return _model(verts,uv,ids,mat,true)

static func _quad(mat:ShaderMaterial)->ArrayMesh:
	return _model(PackedVector3Array([Vector3(-1.,-1.,.0),Vector3(1.,-1.,.0),
		Vector3(1.,1.,.0),Vector3(-1.,1.,.0)]),
		PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),
		PackedInt32Array([0,1,2,2,3,0]),mat)

# Build a compact four-panel index once. The fleet mesh faces +Z, while
# the player's camera rig and the collision hull face -Z.
func _panels_from(mesh:ArrayMesh)->void:
	var src:=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var nrm:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
	var colour:PackedColorArray=src[Mesh.ARRAY_COLOR]
	var ids:PackedInt32Array=src[Mesh.ARRAY_INDEX]
	if colour.is_empty() or nrm.is_empty():return
	for i in 4:
		_faces.append(PackedInt32Array())
		_area.append(PackedVector4Array())
	var lookup:=PackedInt32Array()
	lookup.resize(xyz.size())
	for i in range(0,ids.size(),3):
		var first:=ids[i]
		if colour[first].a>=.2:continue
		var p:=xyz[first]
		if p.y>1. or p.y<.164:continue
		var b:=xyz[ids[i+1]]
		var c:=xyz[ids[i+2]]
		var m:=(p+b+c)/3.
		var side:=absf(m.z)<1.958
		if side and absf(m.x)<.72:continue
		var panel:=(0 if m.x>.0 else 1) if side else (2 if m.z>.0 else 3)
		var u:=2 if side else 0
		var lo:=p.min(b).min(c)
		var hi:=p.max(b).max(c)
		_area[panel].append(Vector4(lo[u],lo.y,hi[u],hi.y))
		for j in 3:
			var v:=ids[i+j]
			if lookup[v]==0:
				_panels.append(xyz[v])
				_normals.append(nrm[v])
				lookup[v]=_panels.size()
			_faces[panel].append(lookup[v]-1)
	_scratches.rotation.y=PI

func _rub(at:Vector2,force:float,drag:float)->void:
	if _faces.is_empty():return
	# Keep the point on the curved bumper rather than the outside corner
	# of the rectangular collision footprint. Skip the empty wheel arch.
	var side:=absf(at.x)>absf(at.y)
	var panel:=(0 if at.x<.0 else 1) if side else (2 if at.y>.0 else 3)
	var along:=clampf(at.y*Contact.LENGTH,-1.908,1.908) if side else clampf(-at.x*Contact.WIDTH,-.766,.766)
	var centre:=Vector2(along,.579+_random.randf_range(-.047,.082))
	var radius:=Vector2(.108+.128*force+.256*drag,.047+.061*force)
	if side:
		var arm:=absf(centre.x)-Contact.AXLE
		centre.y=maxf(centre.y,.349+sqrt(maxf(.0,.37*.37-arm*arm)))
	elif panel==2 and absf(centre.x)<.241:
		# The centre is almost entirely grille and licence plate. The
		# first painted seam at a central hit is just above the grille.
		centre.y=.708
		radius.y=.036+.014*force
	elif panel==2:
		centre.y=.467+_random.randf_range(-.014,.016)
	else:
		centre.y=.414+_random.randf_range(-.053,.052)
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var info:=PackedVector2Array()
	var key:=Vector2(_random.randf_range(.1,97.),maxf(force,.75*drag))
	var axis:=2 if side else 0
	var boxes:=_area[panel]
	var ids:=_faces[panel]
	for j in boxes.size():
		var box:=boxes[j]
		if box.x>centre.x+radius.x or box.z<centre.x-radius.x:continue
		if box.y>centre.y+radius.y or box.w<centre.y-radius.y:continue
		for i in 3:
			var q:=ids[j*3+i]
			var p:=_panels[q]
			verts.append(p)
			normals.append(_normals[q])
			uv.append((Vector2(p[axis],p.y)-centre)/radius)
			info.append(key)
	if verts.is_empty():return
	_patches.append([verts,normals,uv,info])
	if _patches.size()>PATCHES:_patches.pop_front()
	# Only rebuild on a discrete collision. One transparent draw covers
	# the surviving patches, including when inspecting the parked car.
	var all_v:=PackedVector3Array()
	var all_n:=PackedVector3Array()
	var all_uv:=PackedVector2Array()
	var all_keys:=PackedVector2Array()
	for patch in _patches:
		all_v.append_array(patch[0])
		all_n.append_array(patch[1])
		all_uv.append_array(patch[2])
		all_keys.append_array(patch[3])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=all_v
	a[Mesh.ARRAY_NORMAL]=all_n
	a[Mesh.ARRAY_TEX_UV]=all_uv
	a[Mesh.ARRAY_TEX_UV2]=all_keys
	var skin:=ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	skin.surface_set_material(0,_lacquer)
	_scratches.mesh=skin
	_scratches.show()

func _seed(kind:int,p:Vector3,v:Vector3,size:Vector3,c:Color,life:float,drag:float)->void:
	var slot:=_active
	if slot>=LIMIT:
		slot=_replace
		_replace=(_replace+1)%LIMIT
	else:
		_active+=1
	var bit:=_grains[slot]
	bit.kind=kind
	bit.age=.0
	bit.life=life*_random.randf_range(.85,1.14)
	bit.pos=p
	bit.v=v
	bit.size=size
	bit.air=drag
	bit.shade=c
	bit.spin=_random.randf_range(7.,21.)*(.42 if kind==LEAF or kind==DUST else 1.)
	bit.axis=Vector3(_random.randf_range(-1.,1.),.38,_random.randf_range(-1.,1.)).normalized()
	bit.angle=_random.randf_range(.0,TAU)
	bit.rest=false
	bit.floor_at=_chassis.origin
	bit.floor_n=_chassis.basis.y.normalized()

func _conifer(p:Vector3)->bool:
	# A collision with a spruce must not shed broad leaves. Look up the
	# nearest stem using the same spatial groups as Flora.plant.
	if not _driver.flora:return false
	var q:=Vector2(p.x,p.z)
	var first:=Vector2i(((q-Vector2.ONE*1.14)/Flora.CELL).floor())
	var last:=Vector2i(((q+Vector2.ONE*1.14)/Flora.CELL).floor())
	var best:=1.14*1.14
	var evergreen:=false
	for a in range(first.x,last.x+1):
		for b in range(first.y,last.y+1):
			var cell:Dictionary=_driver.flora.cells.get(Vector2i(a,b),{})
			for slot:int in cell:
				var species:=floori(float(slot)/Flora.VARS)
				if species==7 or species==9:continue
				var trees:PackedFloat32Array=cell[slot]
				for k in range(0,trees.size(),16):
					var d:=q.distance_squared_to(Vector2(trees[k+3],trees[k+11]))
					if d>=best:continue
					best=d
					evergreen=species==1 or species==2
	return evergreen

func _branches(p:Vector3,normal:Vector3,tangent:Vector3,snow:float,energy:float)->void:
	var months:Vector4=_climate.months if _climate else Vector4(.0,1.,.0,.0)
	var frost:=snow>.144
	if not frost and (months.w>.253 or _conifer(p)):return
	var wind:float=_climate.ground.w if _climate else .21
	var breeze:=Vector3(.58,.0,.235)*wind
	for i in roundi(2.+5.*energy):
		var place:=p+Vector3.UP*_random.randf_range(1.09,2.14)
		place+=normal*_random.randf_range(.04,.31)+tangent*_random.randf_range(-.74,.74)
		var drift:=breeze+tangent*_random.randf_range(-.87,.87)+normal*_random.randf_range(.04,.65)
		drift.y=-_random.randf_range(.43,1.59)
		if frost:
			var size:=_random.randf_range(.018,.056)
			_seed(SNOW,place,drift,Vector3(size,size*.793,size*.91),Color(.76,.815,.9,.95),.89,1.23)
		else:
			var width:=_random.randf_range(.071,.117)
			var tint:=Color(.12,.214,.031).lerp(Color(.217,.386,.033),_random.randf())
			if months.z>.24:
				tint=tint.lerp(Color(.67,_random.randf_range(.165,.443),.014),smoothstep(.24,.76,months.z))
			tint.a=.83
			_seed(LEAF,place,drift,Vector3(width,width,width*.712),tint,1.82,1.87)

func _burst(car,hit:Dictionary,trail:bool)->void:
	var kind:String=hit.kind
	var at:Vector2=hit.at
	var plane:Vector2=hit.normal
	var n:=Vector3(plane.x,.0,plane.y).normalized()
	var t:=Vector3(-n.z,.0,n.x)
	var p:Vector3=hit.point
	var slide:float=hit.slide
	var scrape:float=car.scrape
	var force:float=clampf(hit.strength,.0,1.)
	var snow:float=car.snow_cover
	var wet:float=car.wet
	var rubbing:=smoothstep(1.71,11.91,slide)*sqrt(scrape)
	var energy:=rubbing if trail else maxf(force,rubbing)
	if energy<.036:return
	if trail:
		p=_chassis*Vector3(at.x*Contact.WIDTH,_local_y,-at.y*Contact.LENGTH)
	else:
		_local_y=clampf((_chassis_inverse*p).y,.24,.89)
	var other:Vector2=hit.other_velocity
	var relative:Vector2=hit.velocity-other
	if relative.dot(Vector2(t.x,t.z))<.0:t=-t
	var carry:=t*minf(4.4,slide*.34)
	if other.length_squared()>.01:
		# A shunt in moving traffic retains the shared normal velocity
		# after the impulse. A tangential hit scatters flakes along both cars.
		var after:Vector2=hit.velocity+hit.delta
		carry+=n*clampf(after.dot(plane),-16.,4.68)
		carry+=t*clampf(other.dot(Vector2(t.x,t.z)),-6.,6.)
	var metal:=kind in ["car","bus","parked","lamp","fence"]
	var wall:=kind=="wall"
	var bark:=kind=="tree"
	var water:=kind=="water"
	var ground:=kind=="terrain"
	if not (metal or wall or bark or water or ground):return
	if not trail and not (water or ground) and (force>.09 or (slide>2.7 and scrape>.2)):
		_rub(at,force,rubbing)
	if water or ground:
		p.y=_chassis.origin.y+.065
	if not trail and bark and force>.194:_branches(p,n,t,snow,force)
	var frost:=(ground or water) and snow>.16
	var splash:=(water or (ground and wet>.64)) and not frost
	# Keep steel flashes short and close to their source. A painted bumper
	# nudging another one at parking speed mainly dislodges dirt.
	var hard:=kind=="lamp" or kind=="fence"
	if metal and energy>(.214 if hard or trail else .382):
		var count:=1 if trail else roundi(1.+energy*(4. if hard else 3.))
		for i in count:
			var side:=_random.randf_range(-1.,1.) if slide<2.1 else _random.randf()
			var launch:=n*_random.randf_range(.071,.39)+t*side*_random.randf_range(1.17,4.52)
			launch.y=_random.randf_range(-1.3,1.87)
			if not trail and i==0:launch.y=2.38+1.83*energy
			var start:=p+t*_random.randf_range(-.038,.038)
			_seed(SPARK,start,carry+launch*(.651+.41*energy),Vector3.ONE*_random.randf_range(.004,.008),
				Color(1.,_random.randf_range(.364,.667),.103),.147+.112*energy,1.56)
	var solids:=roundi(energy*(4. if metal else 9.))
	if trail:solids=1 if _random.randf()<energy else 0
	for i in solids:
		var len:=_random.randf_range(.018,.044)*(.73+.43*energy)
		var shape:=Vector3(len,len*.689,len*.753)
		var tint:=Color(.417,.383,.333,.863)
		var id:=STONE
		if bark:
			id=BARK
			shape*=Vector3(1.733,.481,.42)
			tint=Color(.154,.063,.017).lerp(Color(.593,.321,.137),_random.randf())
			tint.a=.814
		elif metal:
			id=SCALE
			shape*=Vector3(.817,.265,.788)
			tint=Color(.19,.254,.285,.358) if i%2 else Color(.054,.121,.174,.313)
		elif frost:
			id=SNOW
			tint=Color(.75,.804,.891,.947)
		elif splash:
			id=WATER
			shape*=Vector3(.9,.497,.496)
			tint=Color(.486,.61,.725,.097)
		elif ground:
			tint=Color(.214,.163,.116,.884)
		var grain:=_random.randf_range(.631,1.04)
		tint*=Color(grain,grain,grain)
		var launch:=carry+t*_random.randf_range(-2.87,2.87)*energy+n*_random.randf_range(.09,.49)
		launch.y=_random.randf_range(-.57,2.91)*energy
		if not trail and i<2:launch.y=(2.84+_random.randf_range(.0,1.28))*energy
		_seed(id,p+t*_random.randf_range(-.07,.07),launch,shape,tint,.67+energy*.4,.39)
	var tone:=Color(.446,.401,.347,.19)
	if bark:tone=Color(.38,.249,.122,.138)
	elif metal:tone=Color(.39,.381,.349,.083)
	elif frost:tone=Color(.794,.867,.951,.231)
	elif splash:tone=Color(.48,.623,.713,.162)
	elif ground:tone=Color(.371,.264,.17,.266)
	if not (splash or frost):tone.a*=1.-.78*wet
	tone.a*=.457+.643*energy
	var plumes:=1 if trail else roundi(2.+energy*(1. if metal else 4.))
	for i in plumes:
		var width:=_random.randf_range(.239,.522)*(.531+.615*energy)
		var drift:=carry*.677+n*_random.randf_range(.14,.68)+t*_random.randf_range(-1.414,1.414)
		drift.y=_random.randf_range(.56,2.73)*(.47+.84*energy)
		if not i and not trail:drift.y=1.69+2.36*energy
		var place:=p+t*_random.randf_range(-.131,.131)
		_seed(DUST,place,drift,Vector3.ONE*width,tone,.406+.273*energy,3.54)

func _move(bit:Grain,dt:float)->bool:
	bit.age+=dt
	if bit.age>=bit.life:return false
	if bit.rest:return true
	var v:=bit.v
	bit.v*=exp(-bit.air*dt)
	if bit.kind==LEAF:
		bit.v.y-=4.36*dt
		bit.v+=Vector3(cos(bit.angle),.0,sin(bit.angle))*dt*2.347
	elif bit.kind!=DUST:
		bit.v.y-=9.81*dt
	bit.pos+=(v+bit.v)*(.5*dt)
	bit.angle+=bit.spin*dt
	# Leaves and chips can glance off the bonnet. Never carry a wisp,
	# spark or falling fragment into the first-person camera.
	var local:=_chassis_inverse*bit.pos
	if absf(local.x)<.858 and absf(local.z)<2.13:
		var hood:=.802 if local.z<.0 else .927
		var cap:=lerpf(hood,1.479,1.-smoothstep(.493,1.224,absf(local.z)))
		if local.y<cap and local.y>.149:
			if bit.kind==DUST or bit.kind==SPARK or local.y<cap-.177:return false
			if bit.v.y<.0:
				bit.pos+=_chassis.basis.y*(cap-local.y+.012)
				bit.v.y*=-.315
				bit.v+=_chassis.basis.z*signf(local.z)*.517
				bit.spin*=.671
	if bit.kind==DUST:return true
	var offset:=bit.floor_n.dot(bit.pos-bit.floor_at)
	if offset>.183:return true
	if _driver.world and not _driver.world.h.is_empty():
		var ground:=Contact.ground(_driver,Vector2(bit.pos.x,bit.pos.z),bit.floor_at.y)
		offset=bit.pos.y-ground
	var radius:=bit.size.y*.422
	if offset>=radius:return true
	if bit.kind==SPARK or bit.kind==WATER:return false
	bit.pos+=Vector3.UP*(radius-offset)/maxf(.75,bit.floor_n.y)
	var down:=bit.v.dot(bit.floor_n)
	if down>=.0:return true
	if down>-.86 or bit.kind==LEAF or bit.kind==SNOW:
		bit.rest=true
		bit.life=minf(bit.life,bit.age+.29)
		bit.angle=.0
	else:
		bit.v=(bit.v-bit.floor_n*down)*.578-bit.floor_n*down*.292
		bit.spin*=.52
	return true

func _put(bit:Grain)->void:
	var age:=bit.age/bit.life
	var c:=bit.shade
	if bit.kind==DUST:
		c.a*=smoothstep(.0,.125,age)*(1.-smoothstep(.142,.994,age))
		var r:=bit.size.x*(.318+.812*sqrt(age))
		var b:=Basis(Vector3.BACK,bit.angle).scaled(Vector3(r,r,r*(1.+.47*bit.axis.x)))
		_haze.place(bit.pos,b,c)
	elif bit.kind==SPARK:
		var heat:=1.-smoothstep(.083,1.,age)
		c.g*=.34+.66*heat
		c.b*=heat
		c.a=1.+heat
		var width:=bit.size.x*(.61+.44*heat)
		var trail:=bit.v*(.019+.013*heat)
		if trail.length_squared()<.000001:trail=Vector3.RIGHT*width
		var cross:=trail.cross(Vector3.UP)
		if cross.length_squared()<.000001:cross=trail.cross(Vector3.BACK)
		var b:=Basis(trail,cross.normalized()*width,trail.cross(cross).normalized()*width)
		_haze.place(bit.pos,b,c)
	else:
		var size:=bit.size*maxf(.001,1.-smoothstep(.76,1.,age))
		var b:=Basis(bit.axis,bit.angle).scaled_local(size)
		if bit.kind==LEAF:_leaves.place(bit.pos,b,c)
		else:_bits.place(bit.pos,b,c)

func step(car,dt:float)->void:
	if dt<=.0:return
	var hit:Dictionary=car.hit
	var fresh:=not hit.is_empty() and int(hit.serial)!=_serial
	var rubbing:bool=not hit.is_empty() and car.scrape>.171
	if not fresh and not rubbing and not _active:return
	# Feedback runs before the render pose. Use solved wheel pose values,
	# especially on fast slides where last frame's shell can be metres away.
	var rot:=Basis(Vector3.UP,car.heading)*Basis(Vector3.RIGHT,car.pitch)*Basis(Vector3.BACK,car.camber)
	_chassis=Transform3D(rot,_driver.global_position)
	_chassis_inverse=_chassis.inverse()
	var steps:=clampi(ceili(dt*60.),1,8)
	var i:=0
	while i<_active:
		var bit:=_grains[i]
		var live:=true
		for j in steps:
			if _move(bit,dt/steps):continue
			live=false
			break
		if live:
			i+=1
		else:
			_active-=1
			_grains[i]=_grains[_active]
			_grains[_active]=bit
	_next-=dt
	if fresh:
		_serial=int(hit.serial)
		_random.seed=hash(Vector2i(_serial,roundi(hit.point.x*7.+hit.point.z*17.)))
		_burst(car,hit,false)
		_next=.123
	elif rubbing and _next<=.0:
		_burst(car,hit,true)
		_next=lerpf(.147,.067,car.scrape)
	for j in _active:_put(_grains[j])
	_bits.publish()
	_haze.publish()
	_leaves.publish()
