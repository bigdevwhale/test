extends "res://tests/car_hands_studio.gd"
## --headless --script res://tests/car_tyres.gd
## Measure the real saloon mesh and the per-instance data, without the city.
const Tyres=preload("res://game/leisure/car_tyres.gd")
const D=Tyres.AXLE
const B=Tyres.TRACK
const R=Tyres.RADIUS
var tread:Array[PackedVector3Array]=[]
var worst:=.0
var footprint:=INF

class SnowPatch:
	var world:=true
	var starts:=0
	var cover:=.0
	func begin(_eye:Vector3,snow:float)->void:
		starts+=1
		cover=snow
	func height(point:Vector2,base:float)->float:
		return base+cover*(.018 if point.x<.0 else .18)

func snow_layer()->void:
	var t:=Tyres.new()
	var pack:=SnowPatch.new()
	t.crowd={"level":0,"snow_contact":pack}
	var deck:={"pitch":.0,"camber":.0,"hubs":Vector4.INF}
	var car:={"heading":.0,"road":deck,"snow_cover":1.}
	t.support(car,Vector3.UP*4.65)
	verify(pack.starts==1,"Snow cache frozen with no pedestrians")
	verify(t.strokes.is_equal_approx(Vector4(.018,.035,.018,.035)),"Snow or soft shoulder displacement")
	t.crowd.level=2
	pack.cover=.0
	t.support(car,Vector3.UP*4.65)
	verify(t.strokes==Vector4.ZERO and pack.starts==1,"Unexpected pedestrian cache refresh")

func mesh_checks()->void:
	var fleet:Mesh=town.streets.models[0]
	var own:Mesh=drive.body.complete
	var side:=Vector3.ZERO
	var outer:=Vector3.ZERO
	for i in 4:
		verify(own.surface_get_material(i)==fleet.surface_get_material(i),"Lost a shared fleet material")
		tread.append(PackedVector3Array())
	# The shared model retains its original interior and wheel.
	var house:PackedVector3Array=fleet.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var floor_pan:PackedVector3Array=own.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	for i in house.size():
		if house[i].y>.242:continue
		side=side.max(house[i].abs())
		outer=outer.max(floor_pan[i].abs())
	verify(side.z>1.4 and outer.z<.96,"Footwell crosses the steered tyre")
	var a:=own.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var joints:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	for i in points.size():
		var p:=points[i]
		var j:=joints[i]
		if absf(j.y-R)>.001 or absf(absf(j.x)-D)>.001:continue
		if Vector2(p.y-R,p.z-j.x).length()<R-.0001:continue
		var k:=(0 if j.x>.0 else 2)+(0 if p.x>.0 else 1)
		tread[k].append(p)
	for patch in tread:verify(patch.size()>=84,"Missing tread vertices")

func projected(tilt:Vector2,heave:float,phase:float,h:float,grade:Vector2,twist:float)->void:
	var yaw:=Basis(Vector3.UP,phase)
	var axis:=yaw*Vector3(-grade.x,1.,grade.y).normalized()
	var location:=Vector3(1.74,h,-3.1)
	w.position=location
	drive.heading=phase
	drive.wheel_angle=.558*sin(phase)
	drive.spin=phase/TAU
	drive.rear_spin=phase/TAU*.9
	var road:=drive.road
	road.pitch=atan(grade.y)
	road.camber=atan(grade.x)
	road.elevation=h
	var lateral:=grade.x*Tyres.Contact.TRACK
	var along:=grade.y*D
	road.hubs=Vector4(h+along-lateral+twist,h+along+lateral-twist,h-along-lateral-twist,h-along+lateral+twist)
	var body:=Transform3D(yaw*Basis(Vector3.RIGHT,road.pitch+tilt.x)*Basis(Vector3.BACK,road.camber+tilt.y),
			location+Vector3.UP*(.0028+heave))
	drive.body.pose(body,drive,false,.0)
	var wheels:=drive.body.exterior
	var x:Vector4=wheels.get_instance_shader_parameter("tyre_x")
	var y:Vector4=wheels.get_instance_shader_parameter("tyre_y")
	var offset:Vector4=wheels.get_instance_shader_parameter("tyre_origin")
	var spin:Vector4=wheels.get_instance_shader_parameter("tyre_roll")
	var stroke:Vector4=wheels.get_instance_shader_parameter("tyre_stroke")
	var u:=Vector3(x.x,x.y,x.z)
	var v:=Vector3(y.x,y.y,y.z)
	var local:=Transform3D(Basis(u,v,u.cross(v)),Vector3(offset.x,offset.y,offset.z))
	var projected_pose:=wheels.global_transform*local
	verify(offset.w==1. and projected_pose.basis.y.distance_to(axis)<.00001,"Road axes stayed attached to the chassis")
	for i in 4:
		var hub:=Vector3(B if i%2==0 else -B,stroke[i],D if i<2 else -D)
		var compression:=clampf(.0044+.038*(local*hub).y,.0016,.008)
		var turn:=x.w if i==0 else y.w if i==1 else .0
		var pivot:=Vector3(hub.x,R,hub.z)
		var floor_offset:=twist if i==0 or i==3 else -twist
		var side:=1. if i%2==0 else -1.
		var axle:=1. if i<2 else -1.
		# The shadow reads the same frame and a bilinear stroke field.
		var t:=Vector2(.5+.5*side,.5+.5*axle)
		var dy:=lerpf(lerpf(stroke.w,stroke.z,t.x),lerpf(stroke.y,stroke.x,t.x),t.y)
		var shadow:=projected_pose*Vector3(hub.x,dy,hub.z)
		verify(absf(axis.dot(shadow-location)-floor_offset*axis.y)<.00004,"Contact shadow left the road")
		var lowest:=INF
		var patch_points:=0
		for point:Vector3 in tread[i]:
			# Spin then squash, then steer the upright around its hub.
			var p:=pivot+(point-pivot).rotated(Vector3.RIGHT,spin[i])
			p.y=maxf(.0,p.y-compression)
			p=pivot+(p-pivot).rotated(Vector3.UP,turn)+Vector3.UP*stroke[i]
			var delta:float=axis.dot(projected_pose*p-location)-floor_offset*axis.y
			lowest=minf(lowest,delta)
			if absf(delta)<.00004:patch_points+=1
		worst=maxf(absf(lowest),worst)
		footprint=minf(footprint,patch_points)
		verify(absf(lowest)<.00004 and patch_points>=4,"Unsupported contact patch")

func corner(rate:float,lock:float,direction:float,brake:float)->void:
	var t:=Tyres.new()
	var yaw:=PI-.32
	var radius:=-2.*D/tan(lock)
	var rear:=1.-smoothstep(.10,.82,brake)
	var turn:=direction/radius*4./rate
	var forward:=direction*4./rate
	var sample:={"ride_time":.0,"spin":.0,"rear_spin":.0,"heading":yaw,"wheel_angle":lock,"handbrake":brake}
	var point:=Vector2.ZERO
	t.roll(sample,point)
	var signed:=Vector4.ZERO
	for j in int(rate*2.):
		var mid:=yaw+.5*turn
		point-=Vector2(turn*D,forward).rotated(-mid)
		yaw=wrapf(yaw+turn,-PI,PI)
		sample.heading=yaw
		sample.spin=fposmod(sample.spin+forward/(R*TAU),1.)
		sample.rear_spin=fposmod(sample.rear_spin+forward*rear/(R*TAU),1.)
		sample.ride_time+=1./rate
		var previous:=t.phases
		t.roll(sample,point)
		for i in 4:signed[i]+=angle_difference(previous[i],t.phases[i])*R
	for i in 2:
		var local:=radius+(-B if i==0 else B)
		verify(absf(tan(t.turns[i])-2.*D/local)<.00001,"Steering axes miss a common turning centre")
		var run:=direction*8.*local/radius
		verify(absf(signed[i]-run/cos(t.turns[i]))<.0002,"Front tyre slip")
		verify(absf(signed[i+2]-run*rear)<.0002,"Rear tyre slip or handbrake lock")
	var before:=t.phases
	t.roll(sample,point)
	verify(t.phases==before,"Camera change advanced the wheels")

func skid()->void:
	# Exercise the integration too, including a view switch while the
	# handbrake is held and the driver is turning on a slope.
	var peak:=.0
	for rate:float in [24.,60.,120.]:
		reset()
		ground.incline=Vector2(.082,-.103)
		enter()
		var dt:=1./rate
		var rear:=.0
		var front:=.0
		var t:=drive.body.tyres
		for i in int(rate*4.):
			var elapsed:=dt*i
			var inputs:=Vector2(.0 if elapsed<2.1 else .82,-1.)
			var prior:=t.phases
			var before:=drive.handbrake
			drive.advance(w,dt,inputs,elapsed>2.73 and elapsed<3.32,.0)
			drive.update_pose(w,dt,.0)
			if i==int(rate)*3:drive.cycle_camera(w)
			for k in 4:
				var p:=t.road*Vector3(B if k%2==0 else -B,t.strokes[k],D if k<2 else -D)
				peak=maxf(peak,absf(ground.ground(p.x,p.z)-p.y))
			if before>.82 and drive.handbrake>.82:
				for k in 2:
					front+=absf(angle_difference(prior[k],t.phases[k]))
					rear+=absf(angle_difference(prior[k+2],t.phases[k+2]))
		verify(front>TAU and rear<.001,"Handbrake must lock only the rear axle")
	print("Driven slope maximum contact gap %.4f mm"%[peak*1000.])
	verify(peak<.00003,"Slope contacts")

func run()->void:
	studio()
	reset()
	enter()
	mesh_checks()
	snow_layer()
	for n in 64:
		var phase:=TAU*n/64.
		var grade:=Vector2(.154*cos(2.*phase),.271*sin(phase))
		projected(Vector2(.05*sin(5.*phase),.05*cos(3.*phase)),.04*sin(phase),phase,4.65,grade,.04*cos(9.*phase))
	projected(Vector2(-.0176,.015),.0,.13*TAU,.0,Vector2.ZERO,.0)
	for fps in [24.,60.,120.]:
		for lock in [-.558,-.242,.242,.558]:
			for direction in [1.,-1.]:
				for brake in [.0,.41,1.]:corner(fps,lock,direction,brake)
	var parked_at:=w.position
	var tyres:=drive.body.tyres
	var before:=tyres.phases
	w.position+=Vector3.RIGHT*2.
	drive.body.park(Transform3D(Basis.IDENTITY,parked_at),drive.spin,.0)
	verify(tyres.phases==before and tyres.turns==Vector2.ZERO and tyres.road.origin==parked_at,"Parking changed the contact frame")
	skid()
	print("Car tyres ",checks," checks, ",failures," failures. Peak gap %.3f mm, at least %d vertices in contact."%[worst*1000.,int(footprint)])
	stage.free()
	quit(1 if failures else 0)
