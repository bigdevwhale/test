extends "res://game/streets/vahitova_gubkina_stad.gd"
## Last drive on Osipenko. Both gables look down the unpaved fork.

const OS_CLINKER := Color("bd8259")
const OS_STAIN := Color("5a382e")
const OS_TILE := Color("704b40")
const OS_FASCIA := Color("f1e4ce")

func _near_gable(f: Transform3D,w: float,d: float,h: float,rise: float,
		tile: Color,wall: Color,mat := "brickw",eave := .32,fascia := OS_FASCIA) -> void:
	var half := w*.5
	var e := half+eave
	var edge := d*.5+eave
	var lip := eave*rise/half
	var rim := pos(f,0,h,0)
	var slope := hypot2(e,rise+lip)
	for s: float in [-1.,1.]:
		var apex := rim*Vector3(0,rise,s*edge)
		var rear := rim*Vector3(0,rise,-s*edge)
		var a := rim*Vector3(s*e,-lip,s*edge)
		var b := rim*Vector3(s*e,-lip,-s*edge)
		t.quad("metal",a,b,rear,apex,tile,Rect2(0,0,edge*2.,slope))
		var g := pos(rim,0,0,d*.5*s,0. if s>0 else PI)
		var l := g*Vector3(-half,0,0)
		var r := g*Vector3(half,0,0)
		t.quad(mat,l,r,g.origin+U*rise,g.origin+U*rise,wall,Rect2(0,0,w,rise))
		for p in [a,rim*Vector3(-s*e,-lip,s*edge)]:
			t.quad("wood",p-U*.237,apex-U*.237,apex,p,fascia,Rect2(0,0,slope,.237))
			rod(p,apex,.053,tile.lightened(.19),"enamel",6,-1,false)
		rod(a,b,.089,tile.lightened(.058),"enamel",8)
	rod(rim*Vector3(0,rise,-edge-.087),rim*Vector3(0,rise,edge+.087),.095,tile,"metal",8)

func _near_pipe(f: Transform3D,x: float,h: float,colour: Color,z := .31) -> void:
	var a := f*Vector3(x,.174,.109)
	pipe([a+f.basis.z*.245,a+U*.133,a+U*(h-.736),a+U*(h-.51)+f.basis.z*z,
		a+U*(h-.21)+f.basis.z*z],.062,colour,"enamel",8)
	for y in range(1,int(h-.4),2):
		rod(a+U*y,a+U*(y+.057),.071,colour.lightened(.08),"enamel",8)

func _near_sheet(f: Transform3D,a: Vector2,b: Vector2,c: Color,h := 1.94,pier := 0) -> void:
	# Follow the garden slope by short lengths rather than a floating rail.
	var prev := ground_frame(f,a.x,a.y).origin
	var n := maxi(1,ceili(a.distance_to(b)/2.45))
	for i in n+1:
		var q := a.lerp(b,float(i)/n)
		var p := ground_frame(f,q.x,q.y).origin
		if i:
			var along := prev.direction_to(p)
			var across := along.cross(U).normalized()
			var frame := Transform3D(Basis(along,across.cross(along),across),(p+prev)*.5)
			part(frame,U*.055,p.distance_to(prev)+.015,h-.051,.059,c,"sov_folded")
			part(frame,U*(h-.045),p.distance_to(prev)+.019,.067,.11,c.lightened(.159),"enamel")
			t.rail(Town.v2(prev),Town.v2(p))
		var post := Transform3D(f.basis,p)
		if pier and i%pier==0:
			part(post,-U*.38,.407,h+.562,.407,OS_CLINKER,"brickw")
			part(post,U*(h+.17),.51,.114,.51,OS_STAIN,"metal")
			obstacle(p,.217,6)
		else:
			part(post,-U*.266,.086,h+.346,.087,c.darkened(.171),"steel")
		prev=p

func _near_roller(f: Transform3D,w: float,h: float,c: Color,trim: Color) -> void:
	part(f,Vector3(0,-.013,.051),w+.104,h+.151,.145,GRAPHITE,"enamel")
	part(f,Vector3(0,.044,.148),w-.117,h-.065,.097,c,"enamel")
	var n := maxi(4,roundi(h/.215))
	for j in range(1,n):
		var y := (h-.063)*j/n
		part(f,Vector3(0,y,.199),w-.11,.016,.018,c.darkened(.21),"steel")
		part(f,Vector3(0,y-.015,.197),w-.113,.011,.016,c.lightened(.11),"enamel")
	for s in [-1.,1.]:
		part(f,Vector3(s*w*.5,-.047,.149),.119,h+.171,.18,trim,"metal")
	part(f,Vector3(0,h,.148),w+.224,.153,.187,trim,"metal")
	part(f,Vector3(0,.612,.219),.304,.053,.044,GRAPHITE,"enamel")

func _near_osipenko(b: Dictionary) -> void:
	var yard := block_frame(b)
	var f := pos(yard,2.427,.0,.0)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	var h:=6.338
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.55,Color("947767"))
		if j==0:
			_gu_wall(g,span,.55,2.894,2,OS_CLINKER,"brickw",
				[[-3.147,5.35,"entry"],[.195,2.713,"room"],[3.749,4.532,"room"]],4.,1.587,1.467,0)
			entry(pos(g,-3.147,0,0),2.18,OS_TILE,3,1.26,OS_STAIN,false,.0,false,1.077)
			porch_marker(g,"ОСИПЕНКО","26",-4.825,2.115,.137)
			# Narrow projecting bay, a second white bargeboard above it.
			_near_gable(pos(g,-3.147,.0,-1.84),5.73,3.98,h,2.248,OS_TILE,
				OS_CLINKER,"brickw",.28)
			var dormer:=pos(g,-3.147,6.461,.191)
			part(dormer,Vector3.ZERO,1.362,1.074,.095,OS_FASCIA,"paint")
			part(dormer,Vector3(0,.063,.062),1.205,.944,.114,Color("586367"),"enamel")
			part(dormer,Vector3(0,.057,.127),.067,.984,.113,OS_FASCIA,"paint")
			part(dormer,Vector3(0,.544,.148),1.254,.064,.073,OS_FASCIA,"paint")
			part(dormer,Vector3(.0,-.074,.085),1.524,.083,.281,MILK,"steel")
			for i:float in [-1.,1.]:
				var left:=pos(g,-3.147+i*2.813,.0,.039)
				part(left,Vector3(0,.427,.051),.241,h-.418,.179,OS_CLINKER.darkened(.07),"brickw")
				_near_pipe(left,.0,h,OS_STAIN)
			_near_pipe(g,5.95,h,OS_STAIN)
		else:
			_gu_wall(g,span,.55,2.894,2,OS_CLINKER,"brickw",[],4.5,1.56,1.36,0)
			_near_pipe(g,-span*.5+.28,h,OS_STAIN)
		part(g,Vector3(0,h-.196,.026),span+.13,.158,.146,OS_FASCIA,"paint")
		part(g,Vector3(0,3.216,.025),span+.083,.088,.092,Color("d4a985"),"brickw")
	roof(f,w,d,h,2.73,OS_TILE,false,OS_CLINKER,.354)
	vent(pos(f,4.87,h+1.53,-1.6),.617,1.749)
	# Square-plan garage with two separate ribbed brown overhead doors.
	var bay := pos(yard,7.782,0,12.813)
	rect(bay,9.122,10.291)
	part(bay,-U*1.531,9.122,4.606,10.291,Color("d0a079"),"brickw")
	var face := pos(bay,0,0,5.147)
	for x in [-2.126,2.126]:
		_near_roller(pos(face,x,0,0),3.606,2.517,OS_STAIN,Color("935f42"))
	for x in [-4.336,.0,4.336]:
		part(face,Vector3(x,-.295,.058),.397,3.31,.184,Color("ead5b1"),"brickw")
	_near_gable(bay,9.122,10.291,3.075,2.018,OS_TILE,Color("cd9d72"))
	for x in [-4.391,4.391]:
		_near_pipe(face,x,3.17,OS_STAIN)
	# Garden boundary leaves a direct route from the fork to the porch.
	f=yard
	_near_sheet(f,Vector2(-2.01,17.33),Vector2(-12.72,-6.61),OS_STAIN,1.83,4)
	_near_sheet(f,Vector2(-12.72,-6.61),Vector2(-20.4,-27.84),Color("645b4e"),1.77)
	_near_sheet(f,Vector2(-20.4,-27.84),Vector2(-3.42,-42.68),Color("635d49"),1.78)
	_near_sheet(f,Vector2(-3.42,-42.68),Vector2(12.58,-36.19),LEAF,1.98)
	_near_sheet(f,Vector2(12.58,-36.19),Vector2(12.39,17.91),Color("704c39"),1.83,4)
	_near_sheet(f,Vector2(.366,17.33),Vector2(3.24,17.89),OS_STAIN,1.87,2)
	var gate := ground_frame(f,.57,17.34)
	part(gate,Vector3(0,1.201,.24),.484,.364,.152,Color("453834"),"enamel")
	part(gate,Vector3(0,1.432,.328),.351,.036,.013,SMOKE,"steel")
	var badge:=pos(gate,1.216,.0,.263,-.1924)
	porch_marker(badge,"ОСИПЕНКО","26",.0,1.328,.176)
	for j in 6:
		plant(f,-10.71+j*1.83,-20.71+j*.138,1.261,.931)
	for j in 5:
		var bed := ground_frame(f,-4.78+j*1.85,-27.5)
		part(bed,-U*.122,1.31,.223,5.43,Color("625040"),"stone")
		for i in 5:plant(f,-4.73+j*1.85,-29.65+i*1.08,.57,.53)
	for q: Vector2 in [Vector2(-5.84,8.75),Vector2(-4.77,10.32),Vector2(1.43,7.51)]:
		plant(f,q.x,q.y,1.151,1.371)

	# White-edged rectangle and raised beds behind the double garage.
	var bed_a:=Vector2(7.223,-18.635)
	var bed_b:=Vector2(11.947,-10.492)
	for j in 2:
		var s:=Vector2(bed_a.x if j==0 else bed_b.x,bed_a.y if j==0 else bed_b.y)
		for edge in [Vector2(s.x,(bed_a.y+bed_b.y)*.5),Vector2((bed_a.x+bed_b.x)*.5,s.y)]:
			var curb:=ground_frame(f,edge.x,edge.y)
			var dim:=Vector2(4.79,.139) if edge.y==s.y else Vector2(.139,8.225)
			part(curb,-U*.38,dim.x,.781,dim.y,Color("d4cfc3"),"stone")
	for i in 3:
		for j in 5:
			plant(f,8.159+i*1.428,-17.548+j*1.431,.741,.407)
	for i in 4:
		for j in 3:
			var row_bed:=ground_frame(f,5.091+i*1.791,-34.116+j*4.596)
			part(row_bed,-U*.166,1.292,.298,4.164,Color("67503e"),"stone")
