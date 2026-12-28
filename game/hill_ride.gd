extends "res://game/commercial.gd"
## Short return track behind the blue-roofed dodgem hall. The stations
## and the heights along the uneven loop are reconstructed from two views.
const WHITE:=Color("deddd4")
const STRAW:=Color("d4b155")
const YELLOW:=Color("d79d32")
const AQUA:=Color("449589")
const NAVY:=Color("244265")
const RUST:=Color("80503a")
const CARRIAGES:=6
const GAP:=1.52
const HALF:=6.38
const RADIUS:=3.33
const LENGTH:=4.*HALF+TAU*RADIUS
const STEPS:=176
const STATION:=4.32
var root:=Transform3D.IDENTITY
var track:=PackedVector3Array()
var lengths:=PackedFloat32Array()
var cars:Array[MeshInstance3D]=[]
var travel_time:=PackedFloat32Array()
var phase:=.0
var length_:=.0
var cycle:=.0

func local(s:float) -> Vector3:
	# Positive X runs along the station, west end to east end.
	s=fposmod(s+HALF,LENGTH)
	var p:=Vector3.ZERO
	var turn:=PI*RADIUS
	if s<2.*HALF:p=Vector3(s-HALF,0.,RADIUS)
	elif s<turn+2.*HALF:
		var a:=(s-2.*HALF)/RADIUS
		p=Vector3(HALF+RADIUS*sin(a),0,RADIUS*cos(a))
	elif s<turn+4.*HALF:
		p=Vector3(3.*HALF+turn-s,0,-RADIUS)
	else:
		var a:=(s-4.*HALF-turn)/RADIUS
		p=Vector3(-HALF-RADIUS*sin(a),0,-RADIUS*cos(a))
	var u:=s-2.*HALF
	p.y=.879
	if u>-.31 and u<turn*2.+2.*HALF+.628:
		var rise:=smoothstep(-.31,9.813,u)
		var dip:=smoothstep(10.47,20.2,u)
		var hump:=smoothstep(20.32,25.39,u)
		var fall:=smoothstep(25.42,32.819,u)
		p.y+=rise*2.71-dip*3.036+hump*.848-fall*.522
	return p

func station_at(s:float) -> Transform3D:
	var centre:=local(s)
	var tangent:=local(s-.03).direction_to(local(s+.03))
	var outward:=tangent.cross(U).normalized()
	return Transform3D(root.basis*Basis(tangent,outward.cross(tangent),outward),root*centre)

func build() -> void:
	root=Transform3D(Basis(U,-.322),t.gy(25.45,-272.53))
	rect(root,21.445,9.364)
	# Map run length to real distance. The climb and drop would shorten
	# the couplings visibly if each vehicle used a planar parameter.
	lengths.append(.0)
	for i in STEPS+1:
		var s:=LENGTH*i/STEPS
		track.append(root*local(s))
		if i:lengths.append(lengths[i-1]+track[i-1].distance_to(track[i]))
	length_=lengths[STEPS]
	var heights:=PackedFloat32Array()
	for i in STEPS:
		var y:=.0
		for j in CARRIAGES:y+=point_at(i*length_/STEPS+STATION-GAP*j).y
		heights.append(y/CARRIAGES)
	var max_y:=heights[0]
	for y in heights:max_y=maxf(max_y,y)
	travel_time.append(.0)
	for i in STEPS:
		var v:=sqrt(2.167*2.167+2.*9.81*(max_y-heights[i]))
		travel_time.append(travel_time[i]+length_/(STEPS*v))
	cycle=travel_time[STEPS]
	if not t.restoring:
		lattice()
		platform()
	edge()
	var coach:=t.shape(func()->void:coachwork(false))
	var first:=t.shape(func()->void:coachwork(true))
	for j in CARRIAGES:
		var car:=MeshInstance3D.new()
		car.mesh=first if j==0 else coach
		car.visibility_range_end=174
		t.add_child(car)
		cars.append(car)
	advance(0.)

func point_at(s:float) -> Vector3:
	s=fposmod(s,length_)
	var i:=clampi(lengths.bsearch(s)-1,0,STEPS-1)
	var u:=(s-lengths[i])/(lengths[i+1]-lengths[i])
	return track[i].lerp(track[i+1],u)

func advance(dt:float) -> void:
	# Two circuits and a short boarding stop. Ease over the first and
	# last seconds. The uniform motion between them follows the potential
	# of the whole consist rather than that of the leading carriage.
	var lap:=2.*cycle
	var ramp:=1.22
	var end:=lap+ramp
	phase=fposmod(phase+dt,end+6.)
	var run:=clampf(phase-3.,0.,end)
	if run<ramp:run=run*run/(2.*ramp)
	elif run>lap:run=lap-(end-run)*(end-run)/(2.*ramp)
	else:run-=ramp*.5
	var at:=fposmod(run,cycle)
	var i:=clampi(travel_time.bsearch(at)-1,0,STEPS-1)
	var s:=STATION+(i+(at-travel_time[i])/(travel_time[i+1]-travel_time[i]))*length_/STEPS
	for j in cars.size():
		var a:=point_at(s-.434-GAP*j)
		var b:=point_at(s+.434-GAP*j)
		var dir:=a.direction_to(b)
		var side:=dir.cross(U).normalized()
		cars[j].transform=Transform3D(Basis(dir,side.cross(dir),side),a.lerp(b,.5))

func lattice() -> void:
	var rails:=[PackedVector3Array(),PackedVector3Array()]
	var feet:=[Vector3.ZERO,Vector3.ZERO]
	var last:=[Vector3.ZERO,Vector3.ZERO]
	for i in STEPS+1:
		var f:=station_at(i*LENGTH/STEPS)
		var point:=f.origin
		var cross:=f.basis.z
		if i%2==0:rod(point-cross*.528-U*.063,point+cross*.528-U*.063,.038,STRAW,"steel",7)
		for j in 2:
			var sg:=1-2*j
			var a:=point+cross*sg*.438
			rails[j].append(a)
			if i%4!=0:continue
			var level_:=a.y-root.origin.y
			var b:=a+cross*sg*minf(.561,level_*.152)
			b.y=root.origin.y-.147
			rod(b,a,.046,WHITE,"enamel",8)
			var foot:=b+U*.222
			rod(b,foot,.111,BASE,"stone",8)
			if i:
				var previous:Vector3=feet[j]
				var top:Vector3=last[j]
				rod(foot,previous,.029,WHITE,"enamel",6)
				if maxi(roundi(level_*10.),roundi((top.y-root.origin.y)*10.))>9:
					rod(foot,top,.024,WHITE,"enamel",6)
					rod(previous,a,.023,WHITE,"enamel",6)
				if i%8==0:rod(top,a,.025,STRAW,"enamel",6)
			last[j]=a
			feet[j]=foot
			if level_>1.795:
				var mid:=a.lerp(b,.5)
				var brace:=mid-cross*sg*(.438*2.+minf(.561,level_*.152))
				rod(mid,brace,.031,WHITE,"enamel",7)
				rod(foot,brace,.023,WHITE,"enamel",6)
		if i%4==0:rod(feet[0],feet[1],.031,WHITE,"enamel",7)
	for rail:PackedVector3Array in rails:pipe(rail,.049,YELLOW,"steel",10)

func platform() -> void:
	# Narrow station canopy with a scalloped vinyl edge.
	var f:=pos(root,.018,0.,3.216)
	part(f,Vector3(.0,.818,.999),11.635,.118,.838,Color("947767"),"wood")
	for s:int in [-1,1]:
		for i in 7:
			var p:=f*Vector3((i-3)*1.891,-.136,1.023*s)
			rod(p,p+U*3.429,.043,WHITE,"enamel")
			rod(p+U*3.081,p-f.basis.z*s*1.022+U*3.758,.038,WHITE)
			if i<6:
				rod(p+U*3.226,p+U*3.226+f.basis.x*1.893,.034,WHITE)
				var prev:=p+U*3.271
				for j in 6:
					var v:=float(j+1)/6.
					var cur:=p+U*(3.258+.054*sin(v*PI*3.))+f.basis.x*1.891*v
					rod(prev,cur,.021,ZINC,"steel",6)
					prev=cur
		var g:=pos(f,0,3.407,.595*s).rotated_local(R,.31*s)
		for i in 5:
			var col:=AQUA if i%2==0 else Color("e2be69")
			part(g,Vector3((i-2)*2.437,0,0),2.441,.061,1.263,col,"paint")
			part(f,Vector3((i-2)*2.437,2.994,1.173*s),2.44,.289,.047,col,"paint")
			part(f,Vector3((i-2)*2.437,2.988,1.174*s),2.439,.028,.052,CREAM)
	for i in 16:
		var p:=f*Vector3((i-7.5)*.711,3.117,-1.198)
		ball(p,Vector3(.04,.061,.041),CHALK,"led",7)
	for s:int in [-1,1]:
		var stair:=pos(f,5.494*s,0,1.015)
		for i in 6:
			part(stair,Vector3((i+.5)*.265*s,.796-.141*i,.0),.269,.061,.784,ZINC,"steel")
		var p:=stair*Vector3(0,1.766,.317)
		var q:=p+stair.basis.x*s*1.624-U*.874
		rod(p,q,.038,WHITE)
		rod(q,q-U*.895,.035,WHITE)

func edge() -> void:
	for s:int in [-1,1]:
		t.small_lamp(root*Vector3(4.251*s,2.961,3.251),.282)
	if t.restoring:return
	for j in 4:
		var f:=root.rotated_local(U,j*PI*.5)
		var half_w:=10.716 if j%2==0 else 4.65
		var half_d:=4.65 if j%2==0 else 10.716
		var panels:=9 if j%2==0 else 4
		var delta:=2.*half_w/panels
		for i in panels:
			var a:=f*Vector3(-half_w+i*delta,-.133,half_d)
			var b:=a+f.basis.x*delta
			rod(a,a+U*1.245,.034,BLUE,"enamel",8)
			for h in [.296,1.171]:rod(a+U*h,b+U*h,.025,BLUE,"enamel",7)
			for k in range(1,11):
				var p:=a.lerp(b,k/11.)
				rod(p+U*.295,p+U*1.171,.012,WHITE,"enamel",5)
	# Short rubble retaining wall with a pale cast coping at the rear.
	for i in 17:
		var f:=pos(root,(i-8)*1.242,0,-4.607)
		part(f,-U*1.524,1.239,1.719,.27,Color("938174"),"fieldstone")
		part(f,U*.162,1.24,.106,.347,MARBLE,"stone")

func coachwork(first:bool) -> void:
	var f:=Transform3D.IDENTITY
	part(f,U*.167,1.301,.21,1.082,NAVY,"steel")
	for i:int in [-1,1]:
		for s:int in [-1,1]:
			var p:=Vector3(.433*i,.141,.434*s)
			rod(p-B*.08,p+B*.08,.102,INK,"steel",11)
			var q:=p+B*.084*s
			rod(q,q+B*.014*s,.065,ZINC,"steel",10)
	part(f,U*.366,1.349,.106,1.2,WHITE,"enamel")
	part(f,Vector3(-.421,.441,0),.153,.647,1.034,NAVY,"paint")
	part(f,Vector3(-.136,.446,0),.543,.136,1.027,Color("45464b"),"paint")
	for s:int in [-1,1]:
		part(f,Vector3(.0,.401,.56*s),1.344,.353,.128,WHITE,"enamel")
		part(f,Vector3(.0,.516,.631*s),1.326,.074,.021,AQUA,"enamel")
		part(f,Vector3(-.366,.73,.56*s),.604,.156,.129,WHITE,"enamel")
		pipe([Vector3(-.396,.728,.56*s),Vector3(-.384,.939,.556*s),Vector3(-.291,.991,.556*s),Vector3(.038,.777,.556*s)],.023,ZINC,"steel",7)
		if s==1:
			pipe([Vector3(.283,.714,.559),Vector3(.29,.895,.518),Vector3(.29,.913,.465),Vector3(.29,.913,-.465),Vector3(.29,.895,-.518),Vector3(.283,.714,-.559)],.027,CAP,"paint",7)
	part(f,Vector3(.576,.401,0),.114,.353,1.163,WHITE,"enamel")
	rod(-R*.711+U*.271,-R*.873+U*.271,.055,DARK,"steel")
	if first:
		ball(R*.534+U*.66,Vector3(.259,.315,.623),AQUA,"enamel",13)
		for s:int in [-1,1]:ball(Vector3(.706,.758,.314*s),Vector3(.071,.077,.081),FLAX,"led",9)

const INK:=Color("222322")
const BLUE:=Color("275990")
const CAP:=Color("414644")
const FLAX:=Color("f7df90")
