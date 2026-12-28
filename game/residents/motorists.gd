extends RefCounted
## Reuse the residents, palettes, expressions and three distances of detail.
## Vehicle occupants have their own pose table: the walking animation is
## replaced by steering samples and a seat restraint fitted to each coat.
const CARS:=[1,19,3,7,5,12,15,2,20,13,14]
const FRIENDS:=[10,16,6,17,21,11,8,18,22]
const PASSENGERS:=[
	[9,-.967,1],[16,.961,5],[21,.965,2],[8,-.964,8],
	[23,.54,4],[17,-.511,6],[24,-.523,1]]
const RISE:=[.0,.04,.0,.102,-.017]
const SIZE:=16
const MAX_SEATS:=156
var count:=0
var figures
var root:=Node3D.new()
var clock:=.0
var poses:=preload("res://game/residents/pose_atlas.gd").new(4,MAX_SEATS)
var state:=poses.image
var inertia:=Vector3.ZERO
var active:=ImageTexture.create_from_image(state)
var palettes:Array[ShaderMaterial]=[]
var straps:=PackedVector3Array()
var rows:=0
var passenger:=PackedByteArray()
var belt:=StandardMaterial3D.new()
var layers:={}
var used:Array[Batch]=[]
var gaze:={}
var actual:=PackedInt32Array()
var street_drivers:=0
var bus_riders:=0

class Batch:
	var mesh:=MultiMesh.new()
	var model:=MultiMeshInstance3D.new()
	var size:=0
	var bounds:=AABB()

	func place(at:Transform3D,custom:Color)->void:
		if size==mesh.instance_count:
			# Capacity is normally ample, even through the long lens.
			var all:=mesh.buffer
			mesh.instance_count=size*2
			all.resize(size*2*16)
			mesh.buffer=all
		mesh.set_instance_transform(size,at)
		mesh.set_instance_custom_data(size,custom)
		bounds=bounds.expand(at.origin) if size else AABB(at.origin,Vector3.ZERO)
		size+=1

	func commit()->void:
		mesh.custom_aabb=bounds.grow(1.63)
		mesh.visible_instance_count=size
		model.visible=true

func build(parent:Node,cast)->void:
	root.name="Водители и пассажиры"
	parent.add_child(root)
	figures=cast
	var f:=FileAccess.open("res://data/motorists.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="DRV1":
		push_error("Run tools/motorists.py after the cast is ready")
		return
	var types:=f.get_32()
	var seasons:=f.get_32()
	var width:=f.get_32()*3
	var frames:=f.get_32()
	var height:=types*seasons*(frames+4)
	rows=f.get_32()
	var length:=f.get_32()
	passenger=f.get_buffer(types)
	var data:=f.get_buffer(f.get_length()-f.get_position()).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	var table:=width*height*16
	if types!=figures.variants or seasons!=figures.seasons or data.size()!=table+types*seasons*rows*12:
		push_error("Rebuild data/motorists.bin from the current residents")
		return
	var skin:=ImageTexture.create_from_image(Image.create_from_data(width,height,false,Image.FORMAT_RGBAF,data.slice(0,table)))
	straps=data.slice(table).to_vector3_array()
	var sample:Mesh=figures.sets[0].mesh
	for i in 2:
		var old:ShaderMaterial=sample.surface_get_material(i)
		var mat:=old.duplicate() as ShaderMaterial
		for field in ["skin","postures"]:mat.set_shader_parameter(field,skin)
		mat.set_shader_parameter("resident_state",active)
		mat.set_shader_parameter("span",Vector2(1./width,1./height))
		mat.set_shader_parameter("walk_rows",float(frames))
		mat.set_shader_parameter("stand_rows",.0)
		mat.set_shader_parameter("sit_rows",.0)
		mat.set_shader_parameter("posture_rows",Vector4.ZERO)
		palettes.append(mat)
	belt.vertex_color_use_as_albedo=true
	belt.roughness=.86
	belt.cull_mode=BaseMaterial3D.CULL_DISABLED
	# Prepare the player's model before the first entry.
	layer(0,0,false)

func add_strap(mesh:ArrayMesh,id:int)->void:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var faces:=PackedInt32Array()
	for i in rows:
		var q:=id*rows+i
		var up:=(straps[maxi(id*rows,q-1)]-straps[mini((id+1)*rows-1,q+1)]).normalized()
		var right:=Vector3(up.y,-up.x,.0).normalized()
		var normal:=right.cross(up).normalized()
		for j in 5:
			var u:float=[-1.,-.91,.0,.91,1.][j]
			v.append(straps[q]+right*(u*.023)+normal*(.0028*(1.-absf(u))))
			n.append(normal)
			var k:float=.026 if j==0 or j==4 else .012 if j==2 else .019
			c.append(Color(k,k*1.04,k*1.11))
			if i==0 or j==0:continue
			var end:=v.size()-1
			for dx in [-6,-5,-1,-5,0,-1]:faces.append(end+dx)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_COLOR]=c
	arrays[Mesh.ARRAY_INDEX]=faces
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1,belt)

func layer(id:int,detail:int,bus:bool)->Batch:
	var key:=id*8+detail+(4 if bus and detail<2 else 0)
	if layers.has(key):return layers[key]
	var result:=Batch.new()
	var m:ArrayMesh=figures.sets[id*5+detail].mesh.duplicate()
	# The final material of a nearby walker is a contact shadow projected
	# under the feet. It would produce a black square on the carpet.
	if detail<2:m.surface_remove(m.get_surface_count()-1)
	for i in m.get_surface_count():m.surface_set_material(i,palettes[i])
	if not bus and detail<2:add_strap(m,id)
	result.mesh.transform_format=MultiMesh.TRANSFORM_3D
	result.mesh.use_custom_data=true
	result.mesh.mesh=m
	result.mesh.instance_count=SIZE
	result.mesh.visible_instance_count=0
	result.model.name="Сиденье_%d"%key
	result.model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.model.multimesh=result.mesh
	result.model.hide()
	root.add_child(result.model)
	layers[key]=result
	return result

func begin(dt:float)->void:
	clock+=dt
	poses.begin(Engine.get_frames_drawn())
	inertia=Vector3.ZERO
	for batch in used:batch.size=0
	count=0
	street_drivers=0
	bus_riders=0
	actual.clear()

func sit(at:Transform3D,detail:int,kind:int,dye:int,who:int,bus:bool,phase:float,expression:Color)->void:
	if count>=MAX_SEATS or palettes.is_empty():return
	var id:=kind*16+dye
	var bias:=fposmod(id*.8873+.157,1.)
	var clothing:=2 if figures.winter>.16+bias*.65 else 1 if figures.cool>.115+bias*.728 else 0
	var item:Batch=layer(kind+clothing*figures.variants,detail,bus)
	count+=1
	actual.append(kind)
	if not item.size and not item.model.visible:used.append(item)
	# -1 in state.z selects the unblended base pose for this seat.
	var row:=poses.base+count
	state.set_pixel(0,row,Color(.0,.0,-1.,.0))
	state.set_pixel(1,row,expression)
	var grip:=.24 if passenger[kind] else .976
	var moving:=inertia.length_squared()>.00000036
	state.set_pixel(2,row,Color(grip,grip,fposmod(.567*who+.177*kind+.19,1.),-.9 if moving else .87))
	if moving:state.set_pixel(3,row,Color(inertia.x,inertia.y,inertia.z,.0))
	var custom:=Color(row+clampf(phase,.0001,.9999),4096.+512.*clothing+id,1.,.0)
	item.place(at,custom)

func finish()->void:
	if count:active.update(state)
	for i in range(used.size()-1,-1,-1):
		var batch:=used[i]
		if batch.size:
			batch.commit()
		else:
			batch.model.hide()
			used.remove_at(i)

static func seat(at:Transform3D,group:int,front:=true)->Transform3D:
	var centre:=Vector3(.598,.62,4.864) if group==2 else Vector3(.378 if front else -.378,RISE[group]*.78,.023)
	return Transform3D(at.basis,at*centre)

func player(body,steer:float,look:float,kick:=Vector3.ZERO)->void:
	inertia=kick
	if body.inside or not body.visible:return
	var at:Transform3D=body.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	sit(seat(at,0),0,0,4,0,false,.5,Color(clampf(steer*.36+look*.53,-.78,.78),-.024,.0,.048))

static func concern(pulse)->Vector3:
	# A startled occupant first ducks, then checks the other car or a
	# mirror. The short seat impulse itself dies away sooner than the look.
	if not pulse:return Vector3.ZERO
	var t:float=pulse.age
	var alert:float=smoothstep(.03,.46,pulse.gain)*(1.-smoothstep(.59,pulse.release,t))
	var jolt:float=pulse.gain*exp(-5.65*t)*sin(t*12.18)
	var direction:Vector3=pulse.whiplash
	var turn:=clampf(atan2(direction.x,maxf(.008,direction.z)),-1.,1.)
	if direction.z<-.031 and absf(direction.x)<.018:turn=-.59
	return Vector3(turn*smoothstep(.106,.56,t)*alert,-.36*jolt-.072*alert,alert)

func vehicle(car,at:Transform3D,detail:int,eye:Vector3,dt:float,kick:=Vector3.ZERO,shock:=Vector3.ZERO)->void:
	inertia=kick
	var bus:bool=car.group==2
	var serial:int=car.index+1
	var kind:int=13 if bus else CARS[(serial*7+car.group*5)%CARS.size()]
	var dye:int=(serial*11+car.group*3)%16
	var driver:=seat(at,car.group)
	var relative:=driver.basis.transposed()*(eye-(driver.origin+Vector3.UP*1.219))
	var target:float=car.steer*.769
	var own:=clock+.871*serial
	var carries:bool=not bus and (serial*13+car.group*19)%7<=1
	var speaking:=smoothstep(.532,.85,sin(own*1.49)) if carries and car.v<5.64 else .0
	speaking*=1.-shock.z
	var tilt:=-.022+.015*sin(own*1.78)
	if relative.z>-.2 and absf(relative.x)<5. and relative.z<6. and car.v<3.36:
		target=clampf(atan2(relative.x,relative.z),-1.11,1.11)
		tilt=clampf(atan2(relative.y,maxf(.07,relative.length())),-.32,.32)
	elif carries and car.v<1.38:
		target-=.62*speaking
	var offset:=Vector2(target*(1.-shock.z)+shock.x,tilt+shock.y)
	var aim:Vector2=gaze.get(serial,offset)
	aim=aim.move_toward(offset,dt*lerpf(1.68,3.54,shock.z))
	gaze[serial]=aim
	var phase:=.5+.5*roundf(car.steer*63.)/(63.*.46)
	sit(driver,detail,kind,dye,serial,bus,phase,Color(aim.x,aim.y,speaking*.61,lerpf(.07+.14*speaking,-.39,shock.z)))
	street_drivers+=1
	if bus:
		for j in PASSENGERS.size():
			var person:Array=PASSENGERS[j]
			var t:=own+j*13.423
			var pos:=Vector3(person[1],.915,3.331-.734*person[2]+.187)
			var talk:=smoothstep(.1,.83,sin(t*1.54)) if j in [0,6] else .0
			var face:float=signf(person[1])*.52*sin(t*.71)
			if j in [0,6]:face=lerpf(face,(.87 if j==0 else -.87),.5+.49*sin(own*.61))
			var pose:=Transform3D(at.basis,at*pos)
			sit(pose,detail,person[0],(3*j+serial)%16,serial*17+j,true,
				.48+.38*sin(t*.736),Color(lerpf(face,shock.x*.8,shock.z),-.09+.13*sin(t*.83)+shock.y,talk*.62*(1.-shock.z),lerpf(.28,-.35,shock.z)))
			bus_riders+=1
	elif carries:
		var type:int=FRIENDS[(serial*5+car.group)%FRIENDS.size()]
		var answer:=smoothstep(.469,.856,-sin(own*1.49)) if car.v<5.64 else .0
		answer*=1.-shock.z
		sit(seat(at,car.group,false),detail,type,(dye+7)%16,serial+751,false,.32+.43*answer,
			Color(lerpf(.54*speaking-.21*sin(own*.438),shock.x,shock.z),-.115+.082*answer+shock.y,.49*answer,lerpf(.28,-.42,shock.z)))

func tick(dt:float,camera:Camera3D,streets,drive)->void:
	begin(dt)
	if drive.active and drive.body:
		var kick:Vector3=drive.feedback.passenger() if drive.feedback else Vector3.ZERO
		player(drive.body,drive.wheel_angle,drive.look,kick)
	var lens:=camera.global_position
	for car in streets.fleet:
		if not car.online or car.level>=4:continue
		if car.position.distance_squared_to(Vector2(lens.x,lens.z))>82.*82.:continue
		var detail:=0 if car.level<=1 else 1 if car.level==2 else 2
		var kick:Vector3=streets.seat_kick(car) if streets.has_method("seat_kick") else Vector3.ZERO
		var shock:=concern(streets.shocks.get(car)) if "shocks" in streets else Vector3.ZERO
		vehicle(car,streets.aligned(car.position,car.ahead),detail,lens,dt,kick,shock)
	finish()
