extends RefCounted
## Once the former driver steps clear of the door the car can immediately
## move away. Keep their gait, clothes and world position independent of it.
const Vehicles=preload("res://game/vehicles.gd")
var model:=MultiMeshInstance3D.new()
var start:=Vector3.ZERO
var finish:=Vector3.ZERO
var facing:=.0
var pace:=1.
var phase:=.0
var outfit:=0
var age:=.0
var unseen:=.0

static func clear(streets,p:Vector3)->bool:
	var flat:=Vector2(p.x,p.z)
	if streets.host and streets.host.has_method("push"):
		if streets.host.push(flat,p.y).distance_squared_to(flat)>.00004:return false
	for car in streets.fleet:
		if not car.online:continue
		var delta:Vector2=flat-car.position
		if absf(delta.dot(car.ahead))<car.half+.39 and absf(delta.cross(car.ahead))<car.width+.39:return false
	return true

func path(at:Transform3D,group:int,streets,waiting:bool)->void:
	var x:=-1.272-(Vehicles.measure(group).y-.887)
	start=at*Vector3(x,.0,.424+(.15 if group==37 else .0))
	facing=atan2(at.basis.z.x,at.basis.z.z)+2.14
	finish=start
	# Stop at the rear quarter, away from the swing of the door. A
	# fence, a parked car or neighbouring traffic can shorten the step.
	var choices:=[Vector3(-.25,.0,1.55),Vector3(-.03,.0,1.37),Vector3(-.86,.0,1.02),Vector3(-1.06,.0,-.61)]
	if waiting:
		# The incoming player waits by the front wing. During the handoff
		# the two paths diverge at the latch instead of crossing.
		choices=[Vector3(-.48,.0,-1.47),Vector3(-.12,.0,-1.39),Vector3(-.86,.0,-.94)]
	for delta:Vector3 in choices:
		for i in range(1,10):
			var trial:=start+at.basis*delta*(i/9.)
			if not clear(streets,trial):break
			if finish.distance_squared_to(start)<trial.distance_squared_to(start):finish=trial
		if finish.distance_squared_to(start)>1.42:break
	if streets.host and streets.host.has_method("lift") and streets.host.world:
		for end in [true,false]:
			var p:=finish if end else start
			p.y=streets.host.world.ground(p.x,p.z)+streets.host.lift(p.x,p.z,p.y)
			if end:finish=p
			else:start=p

func spawn(parent:Node,cast,at:Transform3D,group:int,kind:int,dye:int,clothing:int,streets,waiting:=false)->void:
	path(at,group,streets,waiting)
	outfit=kind*16+dye+512*clothing
	pace=cast.stride(kind)
	phase=cast.rest_phase(.0)
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=cast.sets[(kind+clothing*cast.variants)*5].mesh
	mesh.instance_count=1
	mesh.set_instance_transform(0,Transform3D.IDENTITY)
	mesh.custom_aabb=AABB(Vector3(-.87,-.2,-.87),Vector3(1.74,2.4,1.74))
	model.name="К двери" if waiting else "Провожающий_%d"%outfit
	model.multimesh=mesh
	parent.add_child(model)

func stride(a:Vector3,b:Vector3,t:float,yaw:float)->void:
	# Accelerate for the first half step and ease onto the final heel.
	var k:=t*t*(3.-2.*t)
	var distance:=a.distance_to(b)
	var walk:=smoothstep(.0,.23,t)*(1.-smoothstep(.68,1.,t))*smoothstep(.04,.31,distance)
	model.global_transform=Transform3D(Basis(Vector3.UP,yaw),a.lerp(b,k))
	model.multimesh.set_instance_custom_data(0,Color(fposmod(phase+distance*k/pace,1.),outfit,walk,.0))

func approach(progress:float,pause:float)->void:
	# Start the first step as the old driver pushes the door shut.
	var t:=clampf((.18*1.36-progress*1.36+pause)/(.18*1.36+.55),.0,1.)
	var route:=start-finish
	var forward:=atan2(route.x,route.z)
	var yaw:=lerp_angle(forward+.4,forward,smoothstep(.0,.27,t))
	yaw=lerp_angle(yaw,facing,smoothstep(.55,1.,t))
	stride(finish,start,t,yaw)

func advance(dt:float,camera:Camera3D)->bool:
	age+=dt
	var distance:=start.distance_to(finish)
	var duration:=maxf(.66,distance/1.49)
	var t:=clampf(age/duration,.0,1.)
	var route:=finish-start
	var forward:=atan2(route.x,route.z) if distance>.01 else facing
	var yaw:=lerp_angle(facing,forward,smoothstep(.0,.32,age))
	yaw=lerp_angle(yaw,facing+.27,smoothstep(.69,1.32,t+maxf(.0,age-duration)))
	stride(start,finish,t,yaw)
	if age<4.:return true
	var p:=model.global_position
	var far:=p.distance_squared_to(camera.global_position)>80.*80.
	unseen=.0 if camera.is_position_in_frustum(p+Vector3.UP) else unseen+dt
	if not far and unseen<2.:return true
	model.queue_free()
	return false
