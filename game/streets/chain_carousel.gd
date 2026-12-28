extends "res://game/commercial.gd"
## Chain carousel from the winter view across the carved wooden swing.
## The sixteen suspension points match the spacing of the outer ring.
const COUNT:=16
const ARM:=4.36
const HEAD:=7.968
const LENGTH:=7.19
const RATE:=TAU/9.93
const WHITE:=Color("d9d9cf")
const RED:=Color("913b36")
const BLUE:=Color("244e78")
const CENTRE:=Color("596e83")
const LEMON:=Color("d0ab4d")
const GREEN:=Color("367756")
const TREAD:=Color("5d514b")
const CHAIN:=Color("525556")
const PALETTE:=[RED,LEMON,BLUE,GREEN]
var base:Transform3D
var crown:MeshInstance3D
var sets:Array[MultiMesh]=[]
var alpha:=.0
var speed:=.0
var deflection:=.0
var swing_speed:=.0
var lag:=.0

func build(f:Transform3D) -> void:
	base=f
	crown=MeshInstance3D.new()
	crown.mesh=t.shape(turntable)
	crown.visibility_range_end=257.
	t.add_child(crown)
	for color:Color in PALETTE:
		var frame:=MultiMesh.new()
		frame.transform_format=MultiMesh.TRANSFORM_3D
		frame.mesh=t.shape(func()->void: carrier(color))
		frame.instance_count=4
		var section:=MultiMeshInstance3D.new()
		section.multimesh=frame
		section.visibility_range_end=212.
		t.add_child(section)
		sets.append(frame)
	update(.0,false)
	# Stationary foot, slotted mast and roller housing.
	for i in 4:
		var q:=pos(f,0.,.0,.0,TAU*i/4.)
		t.small_lamp(q*Vector3(.0,6.811,2.833),.235)
	if t.restoring:return
	lathe(f,PackedVector2Array([Vector2(1.09,.157),Vector2(.992,.246),
		Vector2(.951,.467),Vector2(.517,1.336),Vector2(.444,1.621),
		Vector2(.427,1.768),Vector2(.423,6.598),Vector2(.535,6.621),
		Vector2(.556,6.838),Vector2(.424,6.957)]),WHITE,"enamel",32)
	for k in 6:
		var q:=pos(f,0.,0.,0.,k*TAU/6.)
		part(q,Vector3(0.,1.617,.429),.261,5.037,.044,BLUE,"enamel")
		for i in 12:
			part(q,Vector3(.0,1.78+i*.397,.447),.113,.254,.028,MARBLE,"enamel")
		rod(q*Vector3(0.,.175,.93),q*Vector3(.0,1.764,.476),.051,CENTRE,"steel",7)
	for high in [.193,.477,1.592,6.572,6.776]:
		ring(f.origin+U*high,U,1.021 if high<.6 else .51,.051,CENTRE,"enamel",22,6)

func turntable() -> void:
	var f:=Transform3D.IDENTITY
	lathe(f,PackedVector2Array([Vector2(.371,6.917),Vector2(.632,6.994),
			Vector2(.616,7.181),Vector2(.281,7.296),Vector2(.255,7.943),
			Vector2(.337,8.084),Vector2(.143,8.21),Vector2(.064,8.221)]),CENTRE,"enamel",22)
	ring(U*7.157,U,.512,.061,WHITE,"steel",20,7)
	for i in COUNT:
		var p:=pos(f,.0,.0,.0,i*TAU/COUNT)
		var pin:=p*Vector3(.0,HEAD,ARM)
		rod(p*Vector3(.0,7.059,.468),pin,.064,WHITE,"enamel",7,.041)
		rod(p*Vector3(.0,7.978,.245),pin+U*.132,.031,CENTRE,"steel",7)
		rod(pin,pin+U*.357,.052,BLUE,"enamel",7)
		rod(pin,pin-U*.107,.057,CHAIN,"steel",7)
		var plate:=pos(p,.0,HEAD-.009,ARM+.119,TAU/(COUNT*2.))
		plate.origin=p*Vector3(sin(TAU/32.)*4.371,HEAD-.009,cos(TAU/32.)*4.371)
		# Pale scalloped sheet with two chevrons, visible from underneath.
		part(plate,Vector3(.0,.0,.0),1.662,.292,.093,WHITE,"enamel")
		part(plate,Vector3(.0,.046,.001),1.485,.277,.094,WHITE,"enamel")
		for x in [-.45,-.04,.361]:
			for s in [-1,1]:
				var dash:=pos(plate,x,.142,.054).rotated_local(B,s*.715)
				part(dash,Vector3(-.109,-.033,.0),.237,.066,.029,RED if i%2 else BLUE,"enamel")
		for x in [-.692,.692]:
			rod(plate*Vector3(x,.139,-.04),plate*Vector3(x,.139,.071),.046,CREAM,"led",6)

func carrier(col:Color) -> void:
	# Two chain legs from the hinge. Local +X is tangent to the rotation.
	var f:=Transform3D(Basis.IDENTITY,-U*LENGTH)
	for side:int in [-1,1]:
		var a:=Vector3(.0,-.076,.049*side)
		var b:=f*Vector3(-.01,.587,.248*side)
		rod(a,b,.012,CHAIN,"steel",6,-1,false)
		rod(b,b-U*.142,.023,ALU,"steel",6)
		for j in 17:
			var p:=a.lerp(b,(j+1.)/18.)
			rod(p,p-U*.049,.017,ALU,"steel",4,-1,false)
		var z:=side*.238
		pipe([f*Vector3(-.179,-.032,z),f*Vector3(-.235,.337,z),
			  b-U*.135,f*Vector3(.198,.271,z),f*Vector3(.197,-.039,z)],.017,CHAIN,"steel",6)
		rod(f*Vector3(-.212,.222,z),f*Vector3(.199,.219,z),.029,col,"enamel",7)
	part(f,Vector3(.0,-.052,.0),.435,.068,.495,TREAD,"enamel")
	part(f,Vector3(.0,-.037,.0),.441,.067,.452,col,"enamel")
	var back:=f.rotated_local(B,.109)
	part(back,Vector3(-.19,.01,.0),.061,.376,.45,col,"enamel")
	part(back,Vector3(-.19,.383,.0),.063,.043,.392,col,"enamel")
	rod(f*Vector3(.199,.198,-.231),f*Vector3(.199,.198,.231),.018,ALU,"steel",7)

func update(dt:float,running:bool) -> void:
	if dt>.0 and not running and speed==.0 and absf(deflection)+absf(swing_speed)+absf(lag)<.00001:return
	# Radial acceleration uses the instantaneous radius of the chair.
	# Damping lets empty chairs settle when the motor stops.
	var remaining:=minf(dt,.34)
	while remaining>.0:
		var step_:=minf(remaining,.025)
		var before:=speed
		speed=move_toward(speed,RATE if running else .0,.103*step_)
		var drive:=(speed-before)/step_
		alpha=fposmod(alpha+(speed+before)*.5*step_,TAU)
		var radius:=ARM+LENGTH*sin(deflection)
		var force:=speed*speed*radius*cos(deflection)-9.81*sin(deflection)
		swing_speed+=(force/LENGTH-1.11*swing_speed)*step_
		deflection=clampf(deflection+swing_speed*step_,-.044,.283)
		lag=lerpf(lag,atan(drive*radius/9.81),1.-exp(-step_*2.741))
		remaining-=step_
	crown.transform=base.rotated_local(U,alpha)
	for i in COUNT:
		sets[i%4].set_instance_transform(i>>2,suspension(i))

func suspension(i:int) -> Transform3D:
	var hinge:=pos(crown.transform,0.,.0,.0,TAU*i/COUNT).translated_local(Vector3(.0,HEAD,ARM))
	return hinge.rotated_local(R,-deflection).rotated_local(B,-lag)
