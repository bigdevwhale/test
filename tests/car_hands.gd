extends SceneTree
## No map, GPU or player state. Checks the complete range of the steering
## wheel, reversals, contact with each section and arm articulation.
## --headless --path . --script res://tests/car_hands.gd
const Hands=preload("res://game/leisure/car_hands.gd")
const Cabin=preload("res://game/leisure/car_interior.gd")
var failures:=0
var checks:=0
var hands:Hands
var cabin:=Cabin.new()
var gap:=.0
var crush:=.0
var elbow_error:=.0
var min_span:=10.
var max_rate:=.0
var display_gap:=1.
var near_eye:=1.
var neck_gap:=1.
var hand_clearance:=1.
var pad_gap:=.0
var leg_gap:=1.
var denim:=PackedVector3Array()
var jacket:=PackedFloat32Array()

func check(ok:bool,description:String) -> void:
	checks+=1
	if ok:return
	if failures<12:push_error(description)
	failures+=1

func _initialize() -> void:
	call_deferred("run")

func survey() -> void:
	var last:=[Vector3.ZERO,Vector3.ZERO]
	var total:=2400
	for i in total+1:
		var wheel:=lerpf(-Cabin.FULL_LOCK,Cabin.FULL_LOCK,float(i)/total)
		hands.turn(wheel,.0)
		var left:=hands.arms[0]
		var right:=hands.arms[1]
		check(minf(left.open,right.open)<.00001,"Always keep a firm supporting palm")
		var separation:=left.wrist.distance_to(right.wrist)
		min_span=minf(separation,min_span)
		check(separation>.225,"No crossed wrists")
		for index in 2:
			var arm:=hands.arms[index]
			var lower:=arm.wrist.distance_to(arm.elbow)
			var upper:=arm.elbow.distance_to(arm.anchor)
			elbow_error=maxf(elbow_error,maxf(absf(lower-hands.lower),absf(upper-hands.upper)))
			check(arm.wrist.is_finite() and arm.elbow.is_finite(),"Invalid arm")
			check(absf(lower-hands.lower)<.0001 and absf(upper-hands.upper)<.0001,
				"Arm beyond reach at %.2f deg"%rad_to_deg(wheel))
			check(arm.elbow.y<arm.wrist.y+.035,"Bent elbow is below the grip")
			check(arm.side*arm.elbow.x>.105,"Elbow crosses the body")
			var frame:=arm.model.transform
			check(absf(frame.origin.length()-Hands.RADIUS)<.0001,"Lost sight of the rim")
			check(frame.origin.x*arm.side>.091,"Hand crossed the dash centre")
			if i>0:
				check(arm.wrist.distance_to(last[index])<.0026,"Discontinuity in handover")
			last[index]=arm.wrist

func passing()->void:
	# Two supported palms near the centre, then a soft transfer from
	# one hand to the other. The driver closes their grip after moving.
	for side:float in [-1.,1.]:
		var moves:=0
		var sliding:=-1
		for i in 241:
			var wheel:=side*Cabin.FULL_LOCK*i/240.
			hands.turn(wheel,.0)
			for j in 2:
				var arm:=hands.arms[j]
				if absf(wheel)<.18:
					check(arm.open<.00001,"Loose hand during a small correction")
					check(absf(arm.angle-wheel+arm.side*Hands.REST+.026)<.00001,"Spoke slipped on a small correction")
				if arm.open>.5 and sliding!=j:
					moves+=1
					sliding=j
		check(moves==3,"Missing alternating pull or push at high lock")
		hands.turn(.47*side,.0)
		check(maxf(hands.arms[0].open,hands.arms[1].open)>.9,"No finger release on the first regrip")
		for i in 60:hands.turn(.47*side,1./60.)
		for arm in hands.arms:check(arm.open<.001,"Grip remained open on a stationary wheel")

func reverse() -> void:
	for hz in [30.,60.,120.]:
		var dt:float=1./hz
		hands.turn(.0,.0)
		var actual:=.0
		var previous:=[hands.arms[0].wrist,hands.arms[1].wrist]
		var joints:=[hands.arms[0].elbow,hands.arms[1].elbow]
		var velocity:=[Vector3.ZERO,Vector3.ZERO]
		var peak_wrist:=.0
		var peak_elbow:=.0
		var peak_accel:=.0
		for command:float in [1.,-.58,-1.,1.,.0]:
			for i in roundi(hz*.65):
				actual=move_toward(actual,command,dt*(4.256 if absf(actual)>absf(command) else 2.791))
				var before:=hands.phase
				hands.turn(Cabin.FULL_LOCK*actual,dt)
				var rate:=absf(hands.phase-before)/dt
				max_rate=maxf(max_rate,rate)
				for j in 2:
					var arm:=hands.arms[j]
					var v:Vector3=(arm.wrist-previous[j])/dt
					peak_accel=maxf(peak_accel,v.distance_to(velocity[j])/dt)
					peak_wrist=maxf(peak_wrist,v.length())
					peak_elbow=maxf(peak_elbow,arm.elbow.distance_to(joints[j])/dt)
					velocity[j]=v
					previous[j]=arm.wrist
					joints[j]=arm.elbow
				check(rate<Hands.MAX_RATE+.0001,"Instant wrist acceleration on reversal")
				check(minf(hands.arms[0].open,hands.arms[1].open)<.00001,"Both hands loose in motion")
		print("%d Hz, peak wrist %.2f m/s, elbow %.2f m/s, wrist acceleration %.2f m/s²"%[hz,peak_wrist,peak_elbow,peak_accel])
		check(peak_wrist<2.17 and peak_elbow<1.6 and peak_accel<90.,"Discontinuous motion on a quick steering reversal")
		check(absf(hands.phase)<.001,"Hands have not returned to centre")
		for arm in hands.arms:
			check(absf(arm.angle+arm.side*Hands.REST+.026)<.00001,"Nine and three")
			check(arm.open<.00001,"Idle hand did not close")

# Measure the skin/rim clearance after the vertex shader's local flexion,
# pressure and radius compensation. Include the raised rests at the spokes.
func section(arm:Hands.Arm,points:PackedVector3Array,weights:PackedVector2Array) -> void:
	var control:Vector4=arm.material.get_shader_parameter("grip")
	var contact:Vector4=arm.material.get_shader_parameter("contact")
	var front:=Vector4(1.,1.,1.,1.)
	var pad:=1.
	var grip_frame:=hands.transform*arm.model.transform
	var face:=cabin.panel.transposed()
	var middle:=(cabin.speed.position+cabin.tach.position)*.5
	var eye:=face*(cabin.eye()-middle)
	for i in points.size():
		if weights[i].x>.5:continue
		var p:=points[i]
		if p.z>.043:continue
		var finger:=maxf(.0,weights[i].y)
		var thumb:=maxf(.0,-weights[i].y)
		var spoke_y:=cos(control.x*1.335+control.y)
		var lift:=maxf(1.-smoothstep(.082,.295,absf(spoke_y)),1.-smoothstep(-.969,-.902,spoke_y))
		lift*=(1.-contact.y)*(1.-contact.z)
		var flex:=finger*(control.z*.344+.021*control.w+.56*contact.z)-thumb*(.56*lift+.155*contact.x)
		var q:=Vector2(p.x,p.z).rotated(flex-contact.w)
		p.y+=thumb*(.0011*control.z-.0004*control.w+control.x*.0012+.006*contact.x-.008*contact.y)
		q.y+=thumb*(.012*lift+.003*contact.x)
		q.x+=thumb*.002*contact.y
		var arc:=asin(clampf(p.y/(.172+q.x),-.82,.82))
		var theta:=control.x*(PI*.5-arc)+control.y
		var y:=cos(theta)
		var centring:=(y-.24)/.208
		var bump:=sin(theta*12.)
		var radius:=lerpf(.0182+.0054*exp(-centring*centring)+.0015*bump*bump,.018,contact.y)
		var section_r:=q.length()
		var curve:=1.-smoothstep(.030,.059,section_r)
		var swell:=(radius-.020)*curve
		var press:=maxf(radius-.00072,section_r+swell+(.0031*control.z+.011*contact.z)*finger)
		q*=press/maxf(.0001,section_r)
		var spoke:=maxf(1.-smoothstep(.10,.266,absf(y)),1.-smoothstep(-.973,-.916,y))
		var inner:=smoothstep(.002,.021,-q.x)*spoke*(1.-.55*thumb)*(1.-contact.y)*(1.-contact.z)
		if q.y>.0:q.y+=maxf(.0,.0286-q.y)*inner
		else:q.y-=maxf(.0,.0238+q.y)*inner
		# The x displacement accounts for the side arc on the real rim.
		var along:=(1.-smoothstep(.042,.093,q.y))*(1.-maxf(contact.y,contact.z))
		var radial:=lerpf(.172+q.x,sqrt(maxf(.0,(.172+q.x)*(.172+q.x)-p.y*p.y)),along)
		var ring:=Vector2(Vector2(radial,p.y).length()-.172,q.y)
		var distance:=ring.length()-radius
		crush=maxf(crush,-distance)
		if thumb>.65:pad=minf(pad,distance)
		# Project the moving digits into the actual cluster's local plane.
		# The wheel's own spokes occasionally pass the speed display.
		var patch:=Vector2(radial-.172,q.y).rotated(contact.w)
		var digit:=grip_frame*Vector3(patch.x,p.y,patch.y)
		var local:=face*(digit-middle)
		if local.z<eye.z:
			var projected:=eye+(local-eye)*(eye.z/(eye.z-local.z))
			var inset:=maxf(absf(projected.x)-.026,absf(projected.y-.003)-.053)
			display_gap=minf(display_gap,inset)
		for j in 4:
			if absf(p.y-(.030-.021*j))<.007 and p.z<-.004:
				front[j]=minf(front[j],distance)
	var spoke_y:=cos(control.x*1.335+control.y)
	# Oppose the thumb on open rim sections. It must lift for a passing spoke.
	if control.z<.02 and absf(spoke_y)>.295 and spoke_y>-.902:
		pad_gap=maxf(pad_gap,pad)
		check(pad<.0012,"Thumb slipped on clear rim")
	for j in 4:
		if control.z<.02:gap=maxf(gap,front[j])
		check(front[j]<.0042,"Lost finger contact %d, %.2f mm"%[j,front[j]*1000.])

func arm_reach(arm:Hands.Arm,points:PackedVector3Array,weights:PackedVector2Array) -> void:
	var pose:=hands.transform*arm.model.transform
	var first:Basis=arm.material.get_shader_parameter("forearm")
	var second:Basis=arm.material.get_shader_parameter("bicep")
	var base:=hands.wrist+first.z*hands.lower
	var crown:=Vector3.ZERO
	var stamps:=0
	var clothing:=0
	var palm:=(hands.transform*arm.wrist)
	# Locate every patch of the short sleeve, coat and watch along the
	# solved arm. Both the real eye and the cabin's door frame must clear it.
	for i in points.size():
		var part:=roundi(weights[i].x)
		if part<2:continue
		if part>=10 and arm.side>.0:continue
		var point:=points[i]
		var d:=point.z-hands.lower
		var k:=smoothstep(-.038,.038,d)
		var radius:=Vector3(point.x,point.y,.0)
		var section:Vector3=(first*radius).lerp(second*radius,k)
		section*=lerpf(1.,radius.length()/maxf(.0001,section.length()),.85)
		var p:=pose*(base+first.z.lerp(second.z,k)*d+section)
		neck_gap=minf(neck_gap,cabin.eye().distance_to(p))
		hand_clearance=minf(hand_clearance,minf(.785+p.x,.785-p.x))
		if part==12:
			crown+=p
			stamps+=1
		if part==8 or part==9:clothing+=1
	check(clothing>1800,"Summer outfit missing")
	if arm.side<.0:
		check(stamps>90,"Missing watch face")
		crown/=stamps
		var arm_axis:Vector3=pose.basis*first.z
		var along:=arm_axis.dot(crown-palm)
		check(absf(along-.030)<.002,"Watch slips down the arm")
		var radial:=crown.distance_to(palm+arm_axis*along)
		check(radial>.031 and radial<.037,"Watch floats above the wrist")

func coat_profile(points:PackedVector3Array,weights:PackedVector2Array)->void:
	# Conservative cross sections of the actual winter jacket, including
	# the shader's maximum quilting height, in 10 mm bands.
	jacket.resize(27)
	for i in points.size():
		var p:=points[i]
		var layer:=roundi(weights[i].x)
		if layer not in [2,3,4,8] or p.z>hands.lower+.01:continue
		var bin:=clampi(floori(p.z*100.),0,26)
		var radius:=Vector2(p.x,p.y).length()*(1.108 if layer==3 else 1.)
		jacket[bin]=maxf(jacket[bin],radius)

func knee_room(arm:Hands.Arm)->void:
	var wrist:=hands.transform*arm.wrist
	var axis:=(hands.transform*arm.elbow-wrist).normalized()
	for p in denim:
		var delta:=p-wrist
		var along:=clampf(delta.dot(axis),.0,hands.lower)
		var slot:=floori(along*100.)
		var volume:=maxf(jacket[slot],maxf(jacket[maxi(0,slot-1)],jacket[slot+1]))
		leg_gap=minf(leg_gap,(delta-axis*along).length()-volume)

func footwell() -> void:
	var arrays:=hands.lap.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var weights:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	for i in vertices.size():
		if roundi(weights[i].x)==5 and vertices[i].y>.61:denim.append(vertices[i])
	var closest:=10.
	var cushion:=.0
	for p in vertices:
		near_eye=minf(near_eye,p.distance_to(cabin.eye()))
		var q:=cabin.tilt.transposed()*(p-cabin.wheel.position)
		var dist:=Vector2(Vector2(q.x,q.y).length()-Hands.RADIUS,q.z).length()-.025
		closest=minf(closest,dist)
		check(p.x<-.156 and p.x>-.672,"Hit console or door")
		check(p.z>-.433 or p.y<.625,"Shin inside dashboard")
		if p.z>-.25:cushion=maxf(cushion,p.y)
	check(closest>.005,"Knees touch the bottom of the steering wheel")
	check(cushion>.76,"Lap is below cushion")
	check(near_eye>.092,"Camera inside the jacket at maximum lean")
	print("Knee clearance %.1f mm"%(closest*1000.))
	cabin.update_cabin(true,7.,.43,1900.,false)
	check(hands.lap.is_visible_in_tree() and hands.arms[0].model.is_visible_in_tree(),"Driver missing")
	cabin.update_cabin(false,.0,.0,810.,false)
	check(not hands.lap.is_visible_in_tree() and not hands.arms[1].model.is_visible_in_tree(),
		"Driver visible outside the cabin")
	cabin.update_cabin(true,.0,-.7,890.,false)
	check(absf(hands.phase-Hands.travel(-.7*Cabin.FULL_LOCK))<.0001,"Stale wheel when returning")

func shared_views() -> void:
	var car:=Node3D.new()
	root.add_child(car)
	cabin.reparent(car,false)
	check(cabin.share_driver(car) and cabin.share_driver(car),"Share the actual column once")
	check(cabin.wheel.get_parent()==car and hands.get_parent()==car,"Driver is still inside hidden cabin")
	for i in 11:
		var turn:=i*.2-1.
		cabin.update_cabin(false,7.,turn,3900.,true)
		check(hands.visible and cabin.wheel.visible and not hands.lap.visible,"Street view hands")
		var expect:=cabin.tilt*Basis(Vector3.BACK,-turn*Hands.LOCK)
		check(cabin.wheel.basis.is_equal_approx(expect),"Outside view detached from the wheel")
		var phase:=hands.phase
		cabin.update_cabin(true,7.,turn,3900.,true)
		check(hands.visible and hands.lap.visible,"Inside view lost the driver")
		check(absf(hands.phase-phase)<.218,"Switching view jumps to a new grip")
	hands.support(.84,false,.0)
	var gas:Vector4=hands.cloth.get_shader_parameter("support")
	hands.support(.0,true,1./60.)
	var brake:Vector4=hands.cloth.get_shader_parameter("support")
	check(gas.x>.83 and brake.y>.0 and brake.y<1. and brake.z>.0,"No heel transfer")
	hands.timepiece(14.25)
	var dial:Vector2=hands.arms[0].material.get_shader_parameter("dial")
	check(absf(dial.y-PI*.5)<.0001 and absf(dial.x-TAU*2.25/12.)<.0001,"Watch drift")
	cabin.park_driver()
	check(not hands.visible and not cabin.visible and cabin.wheel.visible,"Parked driver visible")
	check(cabin.wheel.basis.is_equal_approx(cabin.tilt),"Parked rim at full lock")
	cabin.update_cabin(false,.0,.0,810.,false)
	check(hands.visible and absf(hands.phase)<.00001,"Stale grip after return")
	car.free()

func run() -> void:
	root.add_child(cabin)
	cabin.setup()
	if not cabin.loaded:
		push_error("Missing car interior")
		quit(1)
		return
	hands=cabin.driver
	hands.setup(cabin.wheel.position,cabin.tilt,cabin.eye())
	if not hands.loaded:
		push_error("Missing driver mesh")
		quit(1)
		return
	check(hands.get_child_count()==3 and hands.arms.size()==2,"Exactly two driver arms")
	check(hands.arms[0].model.mesh==hands.arms[1].model.mesh,"Reuse the same hand mesh")
	check(Hands.LOCK==Cabin.FULL_LOCK,"Steering units")
	footwell()
	survey()
	passing()
	reverse()
	var arrays:=hands.arms[0].model.mesh.surface_get_arrays(0)
	coat_profile(arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_TEX_UV2])
	for i in 25:
		var wheel:=lerpf(-Cabin.FULL_LOCK,Cabin.FULL_LOCK,float(i)/24.)
		hands.turn(wheel,.0)
		for arm in hands.arms:
			section(arm,arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_TEX_UV2])
			arm_reach(arm,arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_TEX_UV2])
			knee_room(arm)
	check(not denim.is_empty() and jacket[22]>.05 and leg_gap>.001,"Winter coat reaches a knee during a lower grip")
	print("Winter coat to knee %.1f mm"%(1000.*leg_gap))
	check(neck_gap>.102 and hand_clearance>.004,"Sleeves cross the eye plane or cabin wall")
	print("Camera clearance %.1f mm, door %.1f mm, thumb %.2f mm"%[1000.*neck_gap,1000.*hand_clearance,1000.*pad_gap])
	check(crush<.00076 and gap<.0019,"Skin to rim tolerance")
	check(display_gap>.003,"Finger covers the central screen")
	print("Clearance to the screen %.1f mm, clothing to eye %.1f mm"%[1000.*display_gap,1000.*near_eye])
	var tick:=Time.get_ticks_usec()
	for i in 3000:
		hands.turn(Hands.LOCK*sin(i*.019),1./60.)
	print("Two arms %.1f us/update"%((Time.get_ticks_usec()-tick)/3000.))
	shared_views()
	print("Driver checks %d failed %d, nearest wrists %.1f mm, elbow error %.3f mm, speed %.2f rad/s, finger gap %.2f mm, compression %.2f mm"%
		[checks,failures,1000.*min_span,1000.*elbow_error,max_rate,1000.*gap,1000.*crush])
	quit(1 if failures>0 else 0)



