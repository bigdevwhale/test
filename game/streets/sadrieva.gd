extends "res://game/streets/sadrieva_public.gd"
## Main school, blue-roofed T wing to the north and the detached
## classroom block across the yard. Keep the entrances open in the fence.

const CLASSROOMS := {
	"SD51a":["ebe9db","f2eee3","b2aa95","789282",3.444,1.128],
	"SD51":["e1ddd2","efebe1","8e9795","6b8394",3.398,1.154],
	"SDwing":["dedfd8","ecebe2","849191","7b8886",3.396,1.024],
}


func design() -> void:
	if CLASSROOMS.has(site):set_design(CLASSROOMS[site])
	else:super.design()


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if not CLASSROOMS.has(site):
		super.elevation(f,w,side,stairs,primary)
		return
	start_wall(f,w)
	var sch := site=="SD51a"
	var special := side==0 and primary
	var n := maxi(1,roundi((w-.612)/(3.159 if sch else 3.319)))
	var dy := 1.846 if sch else 1.887
	# Slightly projecting keystones, sill courses and a deep roof shadow.
	part(f,Vector3(.0,height-.496,.054),w+.14,.313,.165,band)
	part(f,Vector3(.0,height-.337,.162),w+.402,.164,.319,band)
	part(f,Vector3(.0,height-.209,.228),w+.561,.114,.356,roof_color,"enamel")
	for k in range(1,floors):
		part(f,Vector3(0.,base+k*storey-.224,.012),w+.038,.16,.124,band)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(.5*w-.327),base+.015,.038),.634,height-base-.485,.145,band)
	for j in n:
		var x := ((j+.5)/n-.5)*(w-1.071)
		var door := false
		for offset: float in stairs:
			if absf(x-offset)<3.15:door=true
		var width := minf(1.945,(w-1.361)/n-.432)
		if side%2==1 and w<8.3:width=minf(width,1.273)
		for k in floors:
			if door and k==0:continue
			if sch and n==12 and k==1 and j in [3,8]:
				part(f,Vector3(x,base+k*storey+.775,.132),width+.378,dy+.28,.069,band)
			frame_light(f,x,k,width,.782,dy,true)
		if j%2==1 and not door:
			window(pos(f,x,.194,.058),width*.72,.544,2,.0,COPING)
		if sch and special and j%2==1:
			part(f,Vector3(x-1.21,base,.073),.264,height-base-.612,.199,band)
			part(f,Vector3(x-1.21,height-.817,.173),.423,.287,.22,COPING)
	if w>7.23:pipes(f,w,.354)
	if not special:return
	for x: float in stairs:assembly_entry(pos(f,x,.0,.059),sch)
	if sch:
		var pediment := pos(f,.0,height-.212,.0)
		gable(pediment,11.876,1.44,2.053,roof_color,band)
		gable(pos(pediment,.0,.212,.976),9.485,.553,1.51,roof_color,wall_color)
		part(pediment,Vector3(.0,-.517,.657),12.013,.387,1.638,band)
		part(pediment,Vector3(.0,-.306,.831),12.238,.174,1.79,COPING)
		for s: float in [-1.,1.]:
			var flag := pos(f,12.475+s*1.877,7.088,.359)
			wave_flag(flag,s>0.)
		front_rail(f,-23.085,-3.212,15.346)
		front_rail(f,3.239,21.694,15.346)
	elif site=="SD51":
		front_rail(f,-35.31,-13.751,11.296)
		front_rail(f,-9.041,11.764,11.296)
		front_rail(f,16.513,34.717,11.296)
	if site!="SDwing":street_plate(pos(f,w*.5-1.191,2.816,.138),true)


func assembly_entry(f: Transform3D,sch: bool) -> void:
	flight(f,5.082 if sch else 3.634,2.183,7,base/7.,Color("928778"))
	doors(pos(f,.0,base,.075),2.638,2.79,4,Color("d4d4c8"),.512,2.182)
	for s: float in [-1.,1.]:
		var station := 2.8 if sch else 2.064
		part(f,Vector3(s*station,-.321,.5),.491,base+3.254,1.205,band)
		part(f,Vector3(s*station,-.317,.544),.654,base+.52,1.283,plinth,"stone")
		part(f,Vector3(s*station,base+2.931,.618),.931,.327,1.48,COPING)
		for j in 2:
			var p := f*Vector3(station*s,base+.079,1.863+j*.552)
			rod(p,p+U*2.995,.096 if sch else .068,balcony,"enamel",8)
	if sch:
		part(f,Vector3(-1.937,base+.791,.183),.847,.591,.079,Color("26465b"),"enamel")
		letters("ШКОЛА",pos(f,-1.937,base+1.191,.238),.628,.115,WHITE,.012)
		letters("№14",pos(f,-1.937,base+.963,.238),.373,.18,WHITE,.016)
	var w := 6.449 if sch else 5.313
	part(f,Vector3(.0,base+2.975,1.396),w,.272,2.875,COPING)
	part(f,Vector3(.0,base+3.235,1.374),w+.194,.081,2.976,roof_color,"enamel")
	entry_light(f,.0,base+2.896,1.444)


func wave_flag(f: Transform3D,tatar: bool) -> void:
	var a := f*Vector3(.0,.0,-.226)
	var b := f*Vector3(.0,1.861,2.316)
	rod(a,b,.032,IRON,"metal",7)
	var colors := [Color("27835b"),WHITE,Color("ab4436")] if tatar else [WHITE,Color("305295"),Color("bd4638")]
	var levels := [.0,.484,.544,1.027] if tatar else [.0,.342,.684,1.026]
	# Both faces have geometry. The droop increases towards the free edge.
	var previous := b
	for j in range(1,11):
		var u := .1*j
		var phase := 1.51 if tatar else .0
		var q := b+f.basis.x*(1.901*u)-U*(.161*u*u)+f.basis.z*(.223*u*sin(phase+u*7.42))
		for k in 3:
			var top := U*float(levels[k])
			var bottom := U*float(levels[k+1])
			t.quad("paint",previous-top,q-top,q-bottom,previous-bottom,colors[k],Rect2(.0,.0,.19,.34))
			t.quad("paint",previous-bottom,q-bottom,q-top,previous-top,colors[k],Rect2(.0,.0,.19,.34))
		previous=q


func front_rail(f: Transform3D,left: float,right: float,d: float) -> void:
	var n := maxi(1,roundi((right-left)/2.723))
	var prev := Vector3.ZERO
	var paint := Color("55544f")
	for j in n+1:
		var x := lerpf(left,right,float(j)/n)
		var p := f*Vector3(x,.0,d)
		p.y=t.world.ground(p.x,p.z)
		rod(p-U*.246,p+U*1.325,.047,paint,"metal",6)
		if j>0:
			t.rail(Town.v2(prev),Town.v2(p))
			for y: float in [.162,1.153]:
				rod(prev+U*y,p+U*y,.032,paint,"metal",5)
			rod(prev+U*.186,p+U*1.152,.019,paint,"metal",5)
			rod(prev+U*1.149,p+U*.174,.019,paint,"metal",5)
		prev=p
