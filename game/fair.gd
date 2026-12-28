extends "res://game/civic.gd"
## Fairground on the upper clearings. Dimensions follow the roof, hardstands
## and the winding course. The vehicles are purpose-built approximate models.
const CEDAR := Color("8d5f3d")
const FRAME := Color("563726")
const BLUE := Color("25598d")
const SEA := Color("3b859c")
const LIGHT := Color("e0e6dc")
const RED := Color("b82e24")
const WINE := Color("811f23")
const STRAW := Color("f5cb5b")
const LEMON := Color("e9ab27")
const GREEN := Color("4c9065")
const TRIM := Color("d2cabe")
const TYRE := Color("201f21")
const SEAT := Color("3c2829")
const FLEET := [RED,SEA,STRAW,GREEN,BLUE,RED,LEMON,CHALK,SEA,WINE,LEMON,BLUE]

var chain:Chain
const Chain=preload("res://game/streets/chain_carousel.gd")
var platform: MeshInstance3D
var circuit := Transform3D.IDENTITY
const Grove=preload("res://game/play_grove.gd")
const Hills=preload("res://game/hill_ride.gd")
var children:Grove
var hills:Hills
var clock := 0.
var running:=.0

func build() -> void:
	arena()
	driving_school()
	take_off()
	roundabout()
	children=Grove.new(t,143)
	children.build()
	hills=Hills.new(t,165)
	hills.build()
	booth(51.46,-306.72,.987)
	advance(0.)

func arena() -> void:
	var f := Transform3D(Basis(U,-.323),t.gy(20.34,-251.68))
	part(f,-U*1.22,24.032,1.53,11.917,BASE,"cutstone")
	rect(f,24.,11.91)
	part(f,U*.305,23.688,.053,11.447,Color("586366"),"steel")
	for i in 12:
		part(f,Vector3((i-5.5)*1.934,.356,0),.018,.006,10.741,ZINC,"steel")
	for side: int in [-1,1]:
		var s := f.rotated_local(U,PI if side<0 else 0)
		var roof := s.translated_local(Vector3(0,4.818,3.073)).rotated_local(R,.225)
		part(roof,-U*.093,25.124,.198,6.51,Color("3166a6"),"metal")
		part(roof,Vector3(0,-.196,3.214),25.145,.285,.136,CHALK,"enamel")
		part(roof,Vector3(0,-.333,3.219),25.145,.141,.129,RED,"enamel")
		part(s,Vector3(0,.381,5.454),23.771,.447,.177,WINE,"enamel")
		part(s,Vector3(0,.376,5.239),23.732,.212,.244,TYRE,"paint")
		part(s,Vector3(0,.816,5.48),23.846,.056,.186,MARBLE)
		part(s,Vector3(11.733,.343,0),.27,.455,10.879,WINE)
		part(s,Vector3(11.53,.357,0),.222,.218,10.871,TYRE)
		for j in 9:
			var p := s*Vector3((j-4)*2.905,.302,5.446)
			rod(p,p+U*3.924,.094,LIGHT,"enamel",10)
			rod(p,p+U*.724,.127,RED,"enamel",10)
			var g := p+U*3.659
			rod(g,g-s.basis.z*5.478+U*1.471,.071,LIGHT)
			rod(g,g-s.basis.z*5.479,.055,ZINC)
			for k in 6:
				var a := g-s.basis.z*(k*.91)
				rod(a,a-s.basis.z*.458+U*(.161+.216*k),.023,LIGHT,"enamel",6)
				rod(a-s.basis.z*.457+U*(.161+.216*k),a-s.basis.z*.914,.023,LIGHT,"enamel",6)
			if j%2==0:
				part(s,Vector3((j-4)*2.905,3.857,3.367),.153,.086,2.822,LIGHT,"led")
			if j<8:
				var left := p+U*3.661
				var right := left+s.basis.x*2.905
				rod(left,right,.039,BLUE)
				for k in 7:
					var light := left.lerp(right,(k+.5)/7.)-U*.052
					ball(light,Vector3(.059,.076,.059),[LIGHT,LEMON,RED,LEMON][k%4],"led",8)
		for y in [1.32,2.71,3.929]:
			rod(s*Vector3(-11.608,y,-5.447),s*Vector3(-11.608,y,5.447),.033,LIGHT)
		for k in 17:
			rod(s*Vector3(-11.61,.737,k*.66-5.28),s*Vector3(-11.61,3.948,k*.66-5.28),.012,ZINC,"enamel",5)
		for i in [-1,1]:
			var x: float = i*6.479
			t.small_lamp(s*Vector3(x,3.847,3.575),.296)
	# Overhead contact grid for the spring-loaded collector poles.
	for i in 48:
		var x := (i-23.5)*.49
		rod(f*Vector3(x,3.763,-5.44),f*Vector3(x,3.763,5.44),.005,ZINC,"steel",4,-1,false)
	for i in 18:
		var z := (i-8.5)*.619
		rod(f*Vector3(-11.62,3.768,z),f*Vector3(11.62,3.768,z),.005,ZINC,"steel",4,-1,false)
	part(f,Vector3(0,3.321,6.388),7.334,.939,.115,BLUE,"enamel")
	letters("АВТОДРОМ",f.translated_local(Vector3(0,3.781,6.477)),6.373,.606,CHALK,.089)
	t.small_lamp(f*Vector3(0,4.044,7.708),.46)
	for i in 10:
		var p := f.translated_local(Vector3((i%5-2)*4.659+.231*cos(i*4.68),.361,
					1.963*(1 if i<5 else -1)+sin(i*1.308)*.901)).rotated_local(U,i*2.42+.632)
		car(p,FLEET[i],true)
	# Ticket barrier and steps.
	var entry := f.translated_local(R*7.318+B*6.3)
	for i in 3:
		var tr := entry.translated_local(B*(i*.36-.22))
		var y := (3-i)*.112
		part(tr,-U*.754,2.295,y+.754,.381,MARBLE,"cutstone")
		t.add_deck(tr,2.3,.368,tr.origin.y+y)
	for side: int in [-1,1]:
		var p := entry*Vector3(side*1.105,0,-.617)
		rod(p,p+U*1.452,.029,RED)
		rod(p+U*1.446,p+U*1.104+entry.basis.z*1.491,.032,LIGHT)
		rod(p+entry.basis.z*1.491,p+U*1.104+entry.basis.z*1.491,.029,RED)
		t.rail(Town.v2(p),Town.v2(p+entry.basis.z*1.491))

func car(f: Transform3D,col: Color,bumper: bool) -> void:
	var axle := f.basis.z
	if bumper:
		# Rounded black rubber belt around an enamel tub.
		ball(f*Vector3(0,.186,0),Vector3(1.158,.183,.741),TYRE,"paint",18,f.basis)
		ball(f*Vector3(0,.298,0),Vector3(1.093,.156,.664),LIGHT,"enamel",18,f.basis)
		ball(f*Vector3(0,.352,0),Vector3(1.031,.163,.61),col,"enamel",18,f.basis)
		rod(f*Vector3(-.669,.59,.395),f*Vector3(-.826,3.391,.395),.017,DARK,"steel")
		rod(f*Vector3(-.866,3.394,.395),f*Vector3(-.794,3.394,.395),.031,ZINC,"steel")
		for i in 8:
			ring(f*Vector3(-.689-i*.003,.91+.041*i,.395),U,.039,.013,ZINC,"steel",9,5)
	else:
		part(f,Vector3(0,.177,0),1.68,.14,.821,DARK)
		for side: int in [-1,1]:
			for x in [-.584,.602]:
				var w := f*Vector3(x,.218,side*.463)
				rod(w-axle*.086,w+axle*.086,.206,TYRE,"paint",14)
				rod(w+axle*.086*side,w+axle*.107*side,.128,ZINC,"steel",12)
				rod(w+axle*.107*side,w+axle*.113*side,.074,CHALK,"paint",10)
	ball(f*Vector3(.545,.482,0),Vector3(.498,.267,.538),col,"enamel",14,f.basis)
	ball(f*Vector3(-.649,.51,0),Vector3(.336,.25,.532),col,"enamel",14,f.basis)
	for side: int in [-1,1]:
		var a := f.rotated_local(U,PI if side<0 else 0.)
		ball(a*Vector3(0,.484,.485),Vector3(.911,.22,.11),col,"enamel",14,a.basis)
		ball(a*Vector3(0,.568,.586),Vector3(.573,.044,.026),LIGHT,"enamel",10,a.basis)
		var head := f*Vector3(.938,.53,.27*side)
		ball(head,Vector3(.074,.086,.084),STRAW,"led",10,f.basis)
		ball(f*Vector3(-.935,.544,.244*side),Vector3(.039,.071,.091),RED,"led",8,f.basis)
	part(f,Vector3(-.165,.471,0),.627,.118,.818,SEAT)
	part(f.translated_local(Vector3(-.456,.473,0)).rotated_local(B,.122),Vector3.ZERO,.166,.549,.847,SEAT)
	ball(f*Vector3(-.542,1.017,0),Vector3(.098,.064,.43),SEAT,"paint",10,f.basis)
	var p := f*Vector3(.173,.818,-.143)
	var axis := f.basis*Vector3(-.92,1,0).normalized()
	rod(p-axis*.327,p,.034,ZINC)
	ring(p,axis,.163,.019,DARK,"paint",16,6)
	rod(p-axle*.154,p+axle*.154,.017,DARK)
	part(f,Vector3(.978,.386,0),.048,.118,.359,METAL,"enamel")
	for i in 6:part(f,Vector3(1.004,.403,(i-2.5)*.052),.012,.081,.013,ZINC,"steel")

func driving_school() -> void:
	var pts: Array = t.d.park.track
	var n := pts.size()
	var last := [Vector3.ZERO,Vector3.ZERO]
	for i in n+1:
		var p: Array = pts[i%n]
		var a: Array = pts[posmod(i-1,n)]
		var b: Array = pts[(i+1)%n]
		var c := t.gy(p[0],p[1])
		var along := t.gy(a[0],a[1]).direction_to(t.gy(b[0],b[1]))
		var across := U.cross(along).normalized()
		for j in 2:
			var pt := c+across*(1.217 if j==0 else -1.217)
			pt=t.gy(pt.x,pt.z)
			if i:
				var prev: Vector3 = last[j]
				var midpoint := pt.lerp(prev,.5)
				var axis := prev.direction_to(pt)
				var side := axis.cross(U).normalized()
				var f := Transform3D(Basis(axis,side.cross(axis),side),midpoint)
				part(f,-U*.088,pt.distance_to(prev)+.019,.194,.126,CHALK if (i/3)%2 else RED,"paint")
				part(f,Vector3(0,.021,-.231 if j else .231),pt.distance_to(prev)+.015,.009,.071,LIGHT)
			last[j]=pt
		if i in [31,82,151]:
			var f := Transform3D(Basis(along,across.cross(along)*-1.,-across),c)
			car(f,FLEET[i%12],false)
			rect(f,1.991,1.191)
	for row in [[13.61,-194.31,-.724],[35.32,-196.17,.56],[30.45,-181.04,-1.18]]:
		var f := Transform3D(Basis(U,row[2]),t.gy(row[0],row[1]))
		rod(f.origin-U*.313,f.origin+U*1.764,.037,ZINC,"steel")
		part(f,U*1.597,.266,.729,.19,DARK,"enamel")
		for i in 3:
			var p := f*Vector3(0,2.187-.224*i,.094)
			rod(p,p+f.basis.z*.03,.089,[RED,LEMON,GREEN][i],"led" if i==2 else "paint",12)
			part(f,Vector3(0,2.282-.224*i,.15),.187,.024,.113,METAL)
		obstacle(f.origin,.097)

func perimeter(f: Transform3D,r: float,col: Color) -> void:
	var prev := Vector3.ZERO
	for i in 41:
		var a := i*TAU/40
		var point := f*Vector3(sin(a)*r,0,cos(a)*r)
		point = t.gy(point.x,point.z)
		rod(point-U*.29,point+U*1.023,.033,LIGHT)
		if i:
			for h in [.189,.924]:rod(prev+U*h,point+U*h,.025,col,"enamel",7)
			rod(prev+U*.238,point+U*.88,.013,LIGHT,"enamel",6)
			rod(prev+U*.88,point+U*.238,.013,LIGHT,"enamel",6)
		prev=point
	obstacle(f.origin,r,36)

func carrier(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh=mesh
	mi.visibility_range_end=257
	t.add_child(mi)
	return mi

func take_off() -> void:
	var launch:=Transform3D(Basis.IDENTITY,t.gy(52.39,-237.77))
	perimeter(launch,7.166,BLUE)
	rod(launch.origin-U*.391,launch.origin+U*.169,6.388,TRIM,"stone",54)
	chain=Chain.new(t,186)
	chain.build(launch)
	var board:=launch.translated_local(Vector3(.0,.466,7.251))
	part(board,Vector3.ZERO,2.621,.776,.079,BLUE,"enamel")
	letters("ВЗЛЁТ",board.translated_local(Vector3(.0,.427,.051)),2.146,.421,CHALK)

func roundabout() -> void:
	circuit = Transform3D(Basis.IDENTITY,t.gy(36.51,-291.35))
	perimeter(circuit,6.803,RED)
	rod(circuit.origin-U*.15,circuit.origin+U*.213,5.896,RED,"enamel",48)
	rod(circuit.origin+U*.192,circuit.origin+U*.28,5.837,BLUE,"enamel",48)
	platform = carrier(t.shape(func()->void:
		rod(U*.287,U*.461,5.655,TRIM,"enamel",52)
		for r in [2.41,3.789,5.311]:ring(U*.452,U,r,.043,LIGHT,"paint",44,5)
		for i in 12:
			var f := Transform3D(Basis(U,i*TAU/12),Vector3.ZERO)
			car(f.translated_local(Vector3(.0,.457,4.504)).scaled_local(Vector3.ONE*.903),FLEET[i],false)
			if not i%2:
				car(f.rotated_local(U,PI/6.).translated_local(Vector3(0,.456,1.864)).scaled_local(Vector3.ONE*.739),FLEET[11-i],false)
		rod(U*.411,U*3.743,.376,STRAW,"enamel",18,.177)
		# Traffic lights and red-and-cream sunshade.
		for k in 6:
			var f := Transform3D(Basis(U,k*PI/3.),U*2.013)
			part(f,Vector3(0,0,.252),.312,1.136,.174,METAL)
			for j in 3:
				var p := f*Vector3(0,.901-.343*j,.331)
				rod(p,p+f.basis.z*.06,.135,[RED,STRAW,GREEN][j],"led" if k%3==j else "paint",12)
		for i in 24:
			var tr := Transform3D(Basis(U,i*TAU/24),Vector3.ZERO)
			var col := RED if i%2==0 else LIGHT
			var a := tr*Vector3(-.338,3.314,2.553)
			var b := tr*Vector3(.338,3.314,2.553)
			var c := tr*Vector3(.025,4.349,.177)
			var d := tr*Vector3(-.025,4.349,.177)
			t.quad("paint",a,b,c,d,col,Rect2(0,0,.664,2.64))
			t.quad("paint",b,a,d,c,LIGHT,Rect2(0,0,.664,2.64))
			rod(a,b,.082,col)
			ball(a-U*.086,Vector3.ONE*.066,STRAW,"led",8)
			if not i%4:rod(a,tr*Vector3(0,2.72,.229),.029,STRAW)
		ball(U*4.32,Vector3(.301,.351,.301),LEMON)))
	t.small_lamp(circuit.origin+U*4.33,.324)
	var sign_ := circuit.translated_local(Vector3(.0,.666,6.982))
	part(sign_,Vector3.ZERO,3.24,.704,.088,RED,"enamel")
	letters("СВЕТОФОР",sign_.translated_local(Vector3(0,.331,.077)),2.833,.362,CHALK,.029)

func booth(x:float,z:float,dir:float) -> void:
	var f := Transform3D(Basis(U,dir),t.gy(x,z))
	rect(f,4.782,3.6)
	part(f,-U*.556,4.883,3.226,3.62,CEDAR,"wood")
	part(f,U*2.63,5.537,.182,4.477,Color("375057"),"metal")
	for side in [-1,1]:
		part(f,Vector3(2.396*side,0,1.91),.147,2.708,.157,FRAME,"post")
		part(f,Vector3(.827*side,.921,1.863),1.592,1.291,.116,DARK,"steel")
		part(f,Vector3(.827*side,.935,1.944),1.441,1.151,.053,Color("404e55"),"enamel")
	part(f,Vector3(0,.856,2.085),3.861,.074,.571,LEMON,"wood")
	letters("КАССА",f.translated_local(Vector3(0,2.428,1.978)),2.705,.351,CHALK)
	t.small_lamp(f*Vector3(0,2.634,2.757),.38)

func advance(elapsed:float,open:=true) -> void:
	chain.update(elapsed,open)
	running=move_toward(running,1. if open else .0,.35*elapsed)
	if running==.0 and elapsed>.0:return
	var dt:=elapsed*running
	clock = fposmod(clock+dt,108.)
	children.advance(clock)
	hills.advance(dt)
	platform.transform=circuit.rotated_local(U,TAU*clock/27.)
