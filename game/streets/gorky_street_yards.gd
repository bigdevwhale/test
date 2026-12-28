extends "res://game/streets/avenues_base.gd"
## Parcel walls, light gates, orchard fencing and the above-ground yellow
## pipe following the private side of Gorkogo. The old spring path is west
## of the first blue roof and stays outside all property boundaries.

const ORIGIN := Vector3(-184.,0.,8.)
const ROAD := 2.3160519174
const GAS := Color("bd932f")
const DRY := Color("a99e87")
const FENCE := {
	# colour, pier material colour, height, construction
	"amber":["553333","c6925f",2.01,"brick"],
	"cyan":["21696b","e0d2af",1.77,"sheet"],
	"umber":["543332","b47346",1.82,"slats"],
	"mesh":["444847","85847b",1.42,"wire"],
	"pine":["315340","6b6654",1.44,"sheet"],
	"green":["335d36","837460",1.48,"sheet"],
	"sage":["56714c","c2a97e",1.61,"picket"],
	"moss":["385344","867c69",1.83,"sheet"],
	"lead":["555554","8c8981",1.71,"sheet"],
	"mint":["327c72","857e70",1.42,"picket"],
	"bars":["53443c","93725d",1.27,"bars"],
	"brick":["6d3d39","c68e65",1.92,"brick"],
	"cloud":["859291","b0a290",1.67,"sheet"],
	"blue":["375a81","a8afb1",1.79,"sheet"]
}
const WITH_PIER := ["amber","umber","brick","sage"]
var groups := {}
var passages := []
var paint := {}
var sign_ := 1.
var color: Color
var pier: Color
var h: float
var fence_style: String
var family: String


func origin(s: float,d: float) -> Transform3D:
	var f := Basis(U,-ROAD)
	var p := ORIGIN+f*Vector3(s,0.,d)
	return Transform3D(f,t.gy(p.x,p.z))


func toward(a: Vector3,b: Vector3) -> Transform3D:
	var r := Vector3(b.x-a.x,0.,b.z-a.z).normalized()
	return Transform3D(Basis(r,U,r.cross(U)),a.lerp(b,.5))


func ground(f: Transform3D,x: float,z := 0.) -> Vector3:
	var p := f*Vector3(x,0.,z)
	return t.gy(p.x,p.z)


func assemble(home: Dictionary) -> void:
	var lot: Array = home.plot
	if lot.is_empty():return
	site = home.tag
	dice.seed = hash(site)+1296
	var left := float(lot[0])
	var right := float(lot[1])
	var y := float(lot[2])
	var middle := .5*(left+right)
	var wide := right-left
	sign_ = 1. if y>lot[3] else -1.
	var gate: float = sign_*(lot[4]-middle)
	var drive: float = sign_*(lot[5]-middle)
	family = lot[6]
	var spec: Array = FENCE[family]
	color = Color(spec[0])
	pier = Color(spec[1])
	h = spec[2]
	fence_style = spec[3]
	var f := origin(middle,y)
	if sign_<0.:f=f.rotated_local(U,PI)
	# Vehicle entrances are kept away from the single pedestrian door.
	# Each return and joint follows the terrain at its own station.
	var start := -wide*.5
	var stop := wide*.5
	var green := fence_style=="picket" or fence_style=="wire"
	var drive_w := 3.49 if green else 3.74
	var spans := [[gate,1.12,false],[drive,drive_w,true]]
	if gate>drive:spans.reverse()
	t.rail(Town.v2(f*Vector3(start,0.,0.)),Town.v2(f*Vector3(stop,0.,0.)))
	for span in spans:
		var low: float = float(span[0])-span[1]*.5
		var high: float = float(span[0])+span[1]*.5
		panel_line(f,start,low)
		if not (span[2] and site=="G22"):door(f,float(span[0]),span[1],span[2]) # the garage closes this gap
		start=high
	panel_line(f,start,stop)
	post(f,stop)
	if site.begins_with("G"):
		signplate(f,gate,gate<drive)
		passages.append(Vector2(lot[4],.863))
		passages.append(Vector2(lot[5],2.116))


func signplate(f: Transform3D,gate: float,left: bool) -> void:
	if site in ["G8","G18","G24"]:return
	var x := gate+(-1.32 if left else 1.32)
	var face := Transform3D(f.basis,ground(f,x,.181))
	var width := .649
	var y := h-.46
	var bg := Color("214478")
	part(face,Vector3(0.,y,0.),width,.309,.031,MARBLE,"paint")
	part(face,Vector3(0.,y+.013,.021),width-.026,.283,.026,bg,"enamel")
	letters("ГОРЬКОГО",pos(face,-.103,y+.16,.037),.345,.065,WHITE,.009)
	letters(site.substr(1),pos(face,.193,y+.16,.038),.174,.159,WHITE,.01)


func post(f: Transform3D,x: float) -> void:
	if t.restoring:return
	var p := Transform3D(f.basis,ground(f,x))
	if family in WITH_PIER:
		var w := .421 if family=="amber" else .344
		var c := pier.darkened(dice.randf_range(.0,.053))
		part(p,-U*.49,w,h+.591,w,c,"brickw")
		part(p,U*(h+.092),w+.071,.046,w+.069,c.darkened(.165),"stone")
		part(p,U*(h+.136),w+.099,.061,w+.096,COPING,"stone")
		part(p,U*(h+.196),w+.033,.042,w+.031,COPING,"stone")
		if family=="amber":
			part(p,U*(h+.238),w-.121,.037,w-.119,IRON,"metal")
	else:
		var c := color.darkened(.213)
		part(p,-U*.239,.093,h+.341,.097,c,"steel")
		part(p,U*(h+.094),.108,.033,.115,ZINC,"enamel")


func panel_line(f: Transform3D,start: float,stop: float) -> void:
	if stop<=start+.03:return
	var step := 3.02 if family=="amber" else 2.626
	var count := maxi(1,roundi((stop-start)/step))
	for i in count:
		var a := lerpf(start,stop,float(i)/count)
		var b := lerpf(start,stop,float(i+1)/count)
		var p := ground(f,a)
		var q := ground(f,b)
		var frame_ := Transform3D(f.basis,p.lerp(q,.5))
		frame_.origin.y=minf(p.y,q.y)
		post(f,a)
		var brick := family in WITH_PIER
		var width := maxf(.031,b-a-(.296 if brick else .052))
		var skirt := .232 if brick else .061
		var tint := color.darkened(dice.randf_range(.0,.056))
		if brick:
			part(frame_,Vector3(0.,-.52,0.),b-a,.743,.217,pier,"brickw")
			part(frame_,Vector3(0.,.208,0.),b-a,.052,.245,GRIT,"stone")
		var face := pos(frame_,0.,skirt,0.)
		var rise := h-skirt
		match fence_style:
			"wire","picket","slats","bars":
				stamp(fence_style,face.scaled_local(Vector3(width,rise,1.)),tint)
			_:
				tint.a=.54
				part(face,Vector3(0.,-.08,0.),width,rise+.079,.067,tint,"av_skin")
				part(face,Vector3(0.,rise-.027,0.),width+.057,.053,.092,color.darkened(.079),"metal")
				for y in [.167,rise-.26]:
					part(face,Vector3(0.,y,-.059),width+.077,.058,.044,ZINC,"steel")


func door(f: Transform3D,x: float,w: float,vehicle: bool) -> void:
	var pivot := ground(f,x)
	var g := Transform3D(f.basis,pivot)
	var high := h+(.082 if vehicle else .076)
	var gap := .219 if family in WITH_PIER else .071
	var width := w-gap*2.
	post(f,x-w*.5)
	var n := 2 if vehicle else 1
	for i in n:
		var leaf := width/n
		var edge := 1. if i else -1.
		var at := pos(g,edge*(width-leaf)*.5,.057,.003)
		var color_ := color.darkened(.071 if i else .035)
		var paint_ := color_.darkened(.217)
		if family=="mesh":
			stamp("wire",at.scaled_local(Vector3(leaf,high-.09,1.)),color_)
		elif family in ["mint","sage","bars"]:
			stamp("bars" if family=="bars" else "picket",at.scaled_local(Vector3(leaf,high-.09,1.)),color_)
		else:
			color_.a=.54
			part(at,Vector3.ZERO,leaf-.031,high-.096,.057,color_,"av_skin")
		for s: float in [-1.,1.]:
			part(at,Vector3(s*(leaf*.5-.028),0.,.029),.053,high-.058,.076,paint_,"steel")
		for y in [.02,high-.123]:
			part(at,Vector3(0.,y,.031),leaf,.062,.083,paint_,"steel")
		for y in [.23,high-.359]:
			var p := at*Vector3(edge*leaf*.5,y,.068)
			rod(p,p+U*.147,.034,IRON,"steel",7)
		var brace_a := at*Vector3(edge*(leaf*.5-.024),.057,-.064)
		var brace_b := at*Vector3(-edge*(leaf*.5-.024),high-.137,-.064)
		rod(brace_a,brace_b,.037,ZINC,"steel",6)
	if vehicle:
		part(g,Vector3(.0,h*.53,.081),.456,.073,.086,SLATE,"steel")
		rod(g*Vector3(-.06,.051,.08),g*Vector3(-.06,.544,.08),.024,IRON,"steel",7)
		return
	var knob := pos(g,width*.311,1.024,.091)
	part(knob,Vector3.ZERO,.088,.148,.054,DARK,"steel")
	part(knob,Vector3(-.032,.073,.059),.152,.031,.072,ALU,"steel")
	if family in ["cyan","amber","umber","brick","moss"]:
		var iron := Color("2c3231")
		var portal := pos(g,0.,high-.011,.128)
		for s: float in [-1.,1.]:
			part(portal,Vector3(s*(w*.5-.024),-.249,0.),.052,.569,.051,iron,"steel")
		if family=="cyan":
			arch(portal,w*.516,.473,.036,iron,"steel")
			arch(portal,w*.391,.369,.021,iron,"steel")
			for i in 3:
				var p := g*Vector3(0.,.386+i*.459,.129)
				ring(p,g.basis.z,.173,.018,iron,"steel",12,5)
				rod(p-g.basis.x*.369,p+g.basis.x*.369,.012,IRON,"steel",6)
		else:
			part(portal,U*.288,w+.099,.056,.075,iron,"steel")
	if family in ["blue","amber","cloud"]:
		var mail := pos(g,-.089,.813,.128)
		part(mail,Vector3.ZERO,.317,.229,.127,pier.darkened(.261),"metal")
		part(mail,Vector3(.0,.172,.078),.227,.034,.029,IRON,"steel")
		part(mail,U*.221,.354,.047,.184,SLATE,"metal")

func partitions(rows: Array) -> void:
	for row in rows:
		var a := origin(row[0],row[1]).origin
		var b := origin(row[2],row[3]).origin
		t.rail(Town.v2(a),Town.v2(b))
		var length_ := Town.v2(a).distance_to(Town.v2(b))
		var f := toward(a,b)
		if row[4] in ["C2","G2","G6","G16","C15","C1"]:
			family = {"C2":"blue","G2":"amber","G6":"umber","G16":"moss","C15":"cloud","C1":"brick"}[row[4]]
			var spec: Array=FENCE[family]
			color=Color(spec[0])
			pier=Color(spec[1])
			h=spec[2]
			fence_style=spec[3]
			panel_line(f,-length_*.5,length_*.5)
			continue
		if t.restoring:continue
		var count := maxi(1,roundi(length_/3.426))
		var tint := DRY.darkened(dice.randf_range(.119,.417))
		var width := length_/count
		var height_ := dice.randf_range(1.34,1.668)
		for j in count:
			var p := ground(f,width*(j+.5)-length_*.5)
			var wood := Transform3D(f.basis,p)
			part(wood,-U*.376,width+.031,height_+.37,.066,tint,"post")
			part(wood,Vector3(width*.5,-.221,0.),.082,height_+.289,.126,BASE,"post")
			part(wood,Vector3(0.,height_-.052,0.),width+.062,.072,.089,tint.darkened(.113),"planks")
	gas_line()


func gas_line() -> void:
	# Two independent runs. The shared driveway has a raised crossing,
	# the public cross street an underground section between two risers.
	for path in [
		[[-12.76,-.85,2.52],[13.,-.85,2.53],[35.,-1.1,2.48],[45.5,-1.2,2.49],
		 [45.5,-1.2,4.27],[50.91,-1.36,4.29],[50.91,-1.36,2.55],
		 [80.,-1.71,2.54],[115.,-1.8,2.48],[161.,-1.58,2.57],[175.24,-1.43,2.61],
		 [175.24,-1.43,.1]],
		[[189.3,-1.23,.1],[189.3,-1.23,2.48],[230.,-1.19,2.56],[287.,-.84,2.49],[331.04,-.447,2.53],
		 [331.04,-.447,.06]]
	]:
		var positions := PackedVector3Array()
		for coord in path:
			var p: Vector3 = origin(coord[0],coord[1]).origin+U*coord[2]
			if not positions.is_empty():
				var prev := positions[-1]
				var n := maxi(1,ceili(prev.distance_to(p)/5.8))
				for i in range(1,n):
					var q := prev.lerp(p,float(i)/n)
					q.y=t.world.ground(q.x,q.z)+2.53
					positions.append(q)
			positions.append(p)
		pipe(positions,.053,GAS,"enamel",9)
		for i in range(1,positions.size()-1):
			var pipe_at := positions[i]
			var low := t.gy(pipe_at.x,pipe_at.z)
			if pipe_at.y-low.y>3.1:continue
			var s := (pipe_at-ORIGIN).dot(Basis(U,-ROAD).x)
			var support := true
			for opening in passages:
				if absf(opening[0]-s)<opening[1]:support=false
			if not support:continue
			rod(low-U*.24,pipe_at,.041,IRON,"steel",7)
			rod(low,low+U*.21,.074,GRIT,"stone",8)
			var clamp_ := Transform3D(Basis(U,-ROAD),pipe_at)
			part(clamp_,Vector3(0.,-.084,0.),.097,.045,.238,DRAIN,"steel")
			ring(pipe_at,clamp_.basis.x,.062,.013,SLATE,"steel",8,5)
	# Yellow valve stand at the Osipenko end of no. 2.
	var stand := origin(-12.72,-.853)
	stand=stand.rotated_local(U,PI)
	for s: float in [-1.,1.]:
		var root := stand*Vector3(s*.326,.02,.094)
		var upper := stand*Vector3(s*.326,1.73,.094)
		rod(root,upper,.077,GAS,"enamel",10)
		for y in [1.01,1.19]:
			rod(root+U*y,root+U*(y+.047),.111,IRON,"steel",9)
		rod(root+U*.572,root+U*.572+stand.basis.z*.349,.026,GAS,"enamel",6)
		var spindle := root+U*1.123
		rod(spindle,spindle+stand.basis.z*.26,.036,IRON,"steel",8)
		ring(spindle+stand.basis.z*.264,stand.basis.z,.119,.022,Color("82453d"),"enamel",10,6)
	rod(stand*Vector3(-.32,1.672,.094),stand*Vector3(.32,1.672,.094),.072,GAS,"enamel",8)
	rod(stand*Vector3(0.,1.72,.094),stand*Vector3(0.,2.52,.012),.055,GAS,"enamel",8)
	part(stand,Vector3(0.,.476,.456),.89,.286,.041,DRY,"metal")
	letters("ОПАСНО  ГАЗ",pos(stand,0.,.621,.484),.771,.083,BURGUNDY,.011)


func stamp(key: String,f: Transform3D,c: Color) -> void:
	groups.get_or_add(key,[]).append(f)
	paint.get_or_add(key,[]).append(c)


func display() -> void:
	for key in groups:
		var model := t.shape(unit_panel.bind(key))
		t.many(model,groups[key],paint[key],127.,key!="wire")


func unit_panel(key: String) -> void:
	var f := Transform3D.IDENTITY
	var metal := key!="picket"
	for y in [.11,.799]:
		part(f,Vector3(0.,y,-.033),1.,.026,.061,Color.WHITE,"steel" if metal else "post")
	if key=="wire":
		# Two offset sets of diagonal strands, clipped to one panel.
		for i in range(-10,16):
			for side: int in [-1,1]:
				var k := i/16.
				var a := maxf(.0,-k*1.6)
				var b := minf(1.,(1.-k)*1.6)
				if b-a<.02:continue
				rod(Vector3(side*(k+.625*a-.5),a,.012*side),Vector3(side*(k+.625*b-.5),b,.012*side),
					.0031,Color.WHITE,"steel",4,-1.,false)
		return
	if key=="welded":
		# Thin uprights with a flat cross behind them.
		for i in 17:
			rod(Vector3((i+.5)/17.-.5,.02,0.),Vector3((i+.5)/17.-.5,1.,0.),.0055,Color.WHITE,"steel",4,-1.,false)
		for s: float in [-1.,1.]:
			rod(Vector3(-.5*s,.42,-.02),Vector3(0.,.8,-.02),.007,Color.WHITE,"steel",4,-1.,false)
			rod(Vector3(-.5*s,.42,-.02),Vector3(0.,.11,-.02),.007,Color.WHITE,"steel",4,-1.,false)
		return
	var count := 14 if key=="picket" else (21 if key=="slats" else 18)
	var w := .048 if key=="picket" else (.039 if key=="slats" else .011)
	for j in count:
		var x := (j+.5)/count-.5
		var c := Color.WHITE.darkened(.048 if j%3==0 else .009)
		var y := 1.-(.032 if key=="picket" else .0)
		part(f,Vector3(x,0.,.01),w,y,.038,c,"post" if key=="picket" else "enamel")
		if key=="picket":
			part(f,Vector3(x,y,.01),w*.637,.033,.036,c,"post")
		elif key=="bars":
			var tr := pos(f,x,.87,.02).rotated_local(B,PI*.25)
			part(tr,Vector3(-.022,-.019,0.),.045,.045,.047,Color.WHITE,"steel")
