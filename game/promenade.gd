extends "res://game/detail.gd"
## The pine waterfront, splash plaza and upper walking loop on Kamyshla.
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const MILK := Color("f1eee0")
const ZINC := Color("b6beba")
const TIMBER := Color("a97443")
const DECK := Color("a2a29b")
const IRON := Color("303237")
const INK := Color("1f2731")
const TURQUOISE := Color("2c9fa7")
const BLUE := Color("2388ba")
const ORANGE := Color("e27237")
const GREEN := Color("86bb65")
const SAND := Color("cfb995")
var rng := RandomNumberGenerator.new()
var low: float
var high: float

func build(y0: float, y1: float) -> void:
	low=y0
	high=y1
	rng.seed=2016
	t.wallmat("lido_sand","coast_sand_01",1.922,.431,0.,.93)
	preload("res://game/playbeach.gd").new(t,215).build()
	walkway()
	splash()
	marina()
	quay()
	gardens()
	sports()
	preload("res://game/lido.gd").new(t,299).build()
	upper()

func part(f: Transform3D,p: Vector3,w: float,h: float,d: float,c: Color,mat := "paint") -> void:
	t.box(mat,f.translated_local(p),Vector3(w,h,d),c,true)

func bench(f: Transform3D) -> void:
	t.d.benches.append({"name":"","x":f.origin.x,"z":f.origin.z,"dx":f.basis.z.x,"dz":f.basis.z.z,"custom":true,"view":0})

func walkway() -> void:
	var tr := Transform3D(Basis(U,-.59),Vector3(603,low+1.25,67)).translated_local(Vector3(-1.9,0,5.4))
	var center := tr.translated_local(Vector3(39,0,3.075))
	t.add_deck(center,78.0,4.75,center.origin.y)
	part(center,Vector3(0,-1.34,0),78.1,1.235,4.76,Color("69635b"),"stone")
	for i in 390:
		var frame_ := tr.translated_local(Vector3(.10+i*.2,-.103,3.075))
		part(frame_,Vector3.ZERO,.195,.103,4.75,DECK.lightened(rng.randf_range(-.082,.071)),"wood")
	for s in [.75,5.4]:
		for i in 6:
			part(tr,Vector3(6.5+i*13,-.101,s),12.98,.11,.185,TIMBER,"wood")
	# The kerb wall by the slabs on the shore is part of south_shore.gd.
	for pair in []:
		var w := float(pair[1]-pair[0])
		var mid := tr.translated_local(Vector3((pair[0]+pair[1])*.5,0,7.06))
		part(mid,Vector3(0,-.344,0),w,.795,.43,Color("adaeaa"),"stone")
		part(mid,Vector3(0,.451,0),w,.11,.55,Color("c4bcb0"),"stone")
		rect(mid,w,.51)
		var num := ceili(w/1.53)
		for j in range(1,num):
			part(mid,Vector3(-w*.5+w*j/num,.02,-.221),.015,.423,.011,Color("555754"))
	var shades := []
	var beds := []
	var bins := []
	var lights := []
	for d in [4.1,21.5,26.9,39.4,44.8,61.5,72.7]:
		var f := tr.translated_local(Vector3(d,0,4.41))
		shades.append(f)
		for x in [-1.57,0,1.57]:
			var rest := f.translated_local(R*x).rotated_local(U,PI)
			beds.append(rest)
			bench(rest)
			rect(rest,1.178,2.214)
		for x in [-2.27,2.27]: obstacle(f*Vector3(x,0,1.317),.071)
		var p := tr*Vector3(d-2.599,0,5.86)
		bins.append(Transform3D(tr.basis,p))
		obstacle(p,.197)
	for i in 11:
		if i==8: continue
		var p := tr*Vector3(1+i*7.52,0,.95)
		lights.append(Transform3D(tr.basis,p))
		t.lamp_pos.append(p+U*2.35)
		obstacle(p,.118)
	# Face the water between the canopies. Keep the rear feet on the boards
	# and the full width of the riding lane clear in front of the seats.
	var banks := preload("res://game/banks.gd").new(t)
	var seats := []
	for x in [9.6,15.2,33.6,53.8,67.1]:
		var p := tr.translated_local(Vector3(x,0,4.96)).rotated_local(U,PI)
		seats.append(p)
		bench(p)
		rect(p,2.066,.596)
	t.many(t.shape(banks.dock_seat),seats,[],260)
	t.many(t.shape(canopy),shades,[],408)
	t.many(t.shape(wave),beds,[],260)
	t.many(t.shape(bin_mesh),bins,[],212)
	t.many(t.shape(beacon),lights,[],370)

func wave() -> void:
	# Two courses of bent steel and continuous slats, with the back facing inland.
	var last := Vector3.ZERO
	for i in 29:
		var d := float(i)/28
		var p := Vector3(0, .396+.431*exp(-pow((d-.105)/.138,2.0))+.097*sin(d*TAU*1.65)-.287*smoothstep(.842,1,d), d*2.254-1.144)
		if i:
			var f := t.at_(0,(p.y+last.y)/2,(p.z+last.z)/2,Vector3(-atan2(p.y-last.y,p.z-last.z),0,0))
			part(f,Vector3(0,-.011,0),1.236,.041,maxf(.056,p.distance_to(last)-.018),TIMBER,"wood")
			for s in [-.55,.55]:
				rod(last+R*s-U*.048,p+R*s-U*.048,.045,IRON,"enamel",7)
		last=p
	for x in [-.55,.55]:
		pipe([Vector3(x,0,-1.1),Vector3(x,.41,-1.102),Vector3(x,.62,-1.080),Vector3(x,.7,-.99)],.044,IRON)
		rod(Vector3(x,0,1.11),Vector3(x,.16,1.11),.043,IRON)
		rod(Vector3(x,0,-.095),Vector3(x,.334,-.061),.037,IRON)

func canopy() -> void:
	var f := Transform3D.IDENTITY
	for s in [-1,1]:
		part(f,Vector3(s*2.273,-.083,1.317),.103,2.943,.109,IRON,"enamel")
		part(f,Vector3(s*2.273,2.741,-.187),.105,.121,3.11,IRON,"enamel")
	for z in [-1.729,1.317]:
		part(f,Vector3(0,2.741,z),4.638,.121,.092,IRON,"enamel")
	for i in 20:
		part(f,Vector3(-2.173+i*.229,2.775,-.206),.122,.051,3.005,Color("5e4936"),"wood")
	for i in 9:
		part(f,Vector3(0,2.75,-1.50+i*.332),4.52,.038,.113,IRON)

func bin_mesh() -> void:
	rod(Vector3.ZERO,U*.782,.224,IRON,"enamel",18)
	ring(U*.745,U,.219,.027,INK)
	for i in 14:
		var p := Vector3(cos(i*TAU/14),0,sin(i*TAU/14))*.222
		rod(p+U*.053,p+U*.671,.038,TIMBER,"wood",6)

func beacon() -> void:
	part(Transform3D.IDENTITY,Vector3.ZERO,.145,1.43,.145,IRON)
	part(Transform3D.IDENTITY,U*1.427,.118,1.155,.118,MILK,"lamp")
	for s in [-.066,.066]:
		for z in [-.066,.066]:
			rod(Vector3(s,1.42,z),Vector3(s,2.615,z),.014,IRON,"enamel",5)
	for j in 10: part(Transform3D.IDENTITY,U*(1.404+.129*j),.161,.031,.161,INK,"enamel")

func roll_bench(tr: Transform3D) -> void:
	for i in 23:
		var a := PI*(-.97+i*.086)
		var y := .474+.431*sin(a)
		var z := .556*cos(a)
		if z>.48 and y>.65: continue
		var f := tr.translated_local(Vector3(0,y,z)).rotated_local(R,a)
		part(f,Vector3.ZERO,2.057,.072,.054,TIMBER,"wood")
	for s in [-1,1]:
		ring(tr*Vector3(.874*s,.467,0),tr.basis.x,.404,.051,IRON)
	part(tr,Vector3(0,.352,.273),1.96,.104,.573,TIMBER,"wood")
	bench(tr)

const Jet = preload("res://game/jet.gd")

func splash() -> void:
	var p := t.gy(597,92)
	var plaza := [10.33,9.37,5.67,4.118]
	for i in plaza.size():
		var y := .051+i*.011
		rod(p-U*.313,p+U*y,plaza[i],[BLUE,SAND,TURQUOISE,Color("abb2a9")][i],"stone",72)
		t.add_disc(p+U*y,plaza[i])
	for i in 17:
		var theta := TAU*i/16.
		var dir := Vector3(cos(theta),0,sin(theta))
		var pt := p+U*.093+dir*(0.0 if i==16 else 1.75 if i%2 else 3.47)
		rod(pt,pt+U*.014,.143,IRON,"steel",18)
		ring(pt+U*.018,U,.094,.018,MILK,"lamp",16)
		Jet.add(t,pt,pt,3.54 if i==16 else 2.45 if i%2 else 1.48,[Color("55cef7"),Color("e56ec0"), Color("dff9ea")][i%3],true,.222,1200 if i==16 else 415)
	for i in 5:
		var a := i*TAU/5.0+.093
		var b := Transform3D(Basis(U,a),p+Vector3(sin(a),0,cos(a))*7.778)
		fish(b.translated_local(U*.587),[BLUE,TURQUOISE,GREEN,ORANGE,BLUE][i])
		obstacle(b.origin,.861)
	# A wave tunnel and a second circular blue motif link the fountain to
	# the free-form canopy over the reading and chess tables.
	shell()
	# Slim bent light standards, set in a row against the grassy slope.
	for j in 9:
		var spot := t.gy(573.73+9.194*j-1.6*maxi(0,j-6), 98.039+j*6.152+1.91*maxi(0,j-6))
		var height_ := rng.randf_range(3.21,4.068)
		var light := spot+Vector3(.58,height_+.37,-.43)
		rod(spot-U*.085,spot+U*height_,.055,IRON)
		rod(spot+U*height_,light,.053,IRON)
		rod(light-U*.057,light+U*.049,.146,IRON)
		rod(light-U*.079,light-U*.054,.121,MILK,"lamp")
		obstacle(spot,.053)
		t.lamp_pos.append(light-U*.26)

func fish(f: Transform3D,c: Color) -> void:
	ball(f.origin,Vector3(.94,.548,.426),c,"enamel",20,f.basis)
	ball(f*Vector3(.916,.064,0),Vector3(.349,.214,.164),c,"enamel",12,f.basis)
	for side in [-1,1]:
		var fin := f.rotated_local(B,side*.56)
		ball(f*Vector3(1.223,.238*side,0),Vector3(.508,.173,.129),c,"enamel",12,fin.basis)
		ball(f*Vector3(-.599,.14,.302*side),Vector3(.119,.122,.069),MILK,"enamel",12,f.basis)
		ball(f*Vector3(-.619,.139,.362*side),Vector3(.065,.067,.027),INK,"enamel",12,f.basis)
		ball(f*Vector3(.159,-.074,.379*side),Vector3(.34,.101,.082),c.lightened(.23),"enamel",14,f.basis.rotated(f.basis.z,.47))
	ball(f*Vector3(.191,.454,0),Vector3(.38,.178,.064),c.lightened(.22),"enamel",14,f.basis.rotated(f.basis.z,.24))

func corner(a: float, d: float) -> Vector3:
	var h := .81+2.35*pow(absf(cos(2*a)),.46)
	var height_ := 3.37 - (3.37-h)*pow(d,4.86) - .81*pow(d,16.)*(1.-absf(cos(2*a)))
	var r := 5.84/maxf(absf(sin(a)),absf(cos(a)))
	return Vector3(cos(a)*r*d,height_,sin(a)*r*d)

func shell() -> void:
	var f := Transform3D(Basis(U,-.59), t.gy(624,113))
	rod(f.origin-U*.36,f.origin+U*.064,8.52,TURQUOISE,"stone",64)
	t.add_disc(f.origin+U*.064,8.52)
	for i in 96:
		var a := i*TAU/96
		var b := (i+1)*TAU/96
		for j in 12:
			var r0 := maxf(.009,j/12.)
			var r1 := (j+1)/12.
			var p0 := f*corner(a,r0)
			var p1 := f*corner(b,r0)
			var p2 := f*corner(b,r1)
			var p3 := f*corner(a,r1)
			var col := MILK if j<9 or j==11 else TURQUOISE if i%24<13 else BLUE
			var uv := Rect2(0,0,.33,.74)
			t.quad("smalt",p0,p1,p2,p3,col,uv)
			t.quad("plaster",p1-U*.146,p0-U*.146,p3-U*.146,p2-U*.146,MILK,uv)
			if j==11:
				t.quad("paint",p2,p3,p3-U*.147,p2-U*.147,MILK,uv)
				t.quad("paint",p3,p2,p2-U*.147,p3-U*.147,MILK,uv)
	for s in [-1,1]:
		for z in [-1,1]:
			var foot := f * Vector3(s*5.84,0,z*5.84)
			rod(foot-U*.292,foot+U*1.63,.179,MILK,"paint",12,.067)
			obstacle(foot,.287)
			var table := f.translated_local(Vector3(s*3.473,.067,z*2.033))
			rod(table.origin,table.origin+U*.731,.129,IRON)
			part(table,Vector3(0,.728,0),1.15,.077,1.15,MILK)
			for i in 8:
				for j in 8:
					if (i+j)%2==0:part(table,Vector3((i-3.5)*.136,.806,(j-3.5)*.136),.136,.008,.136,IRON)
			rect(table,1.12,1.12)
			for side in [-1,1]:
				var seat := table.translated_local(Vector3(0,0,1.236*side))
				rod(seat.origin,seat.origin+U*.413,.104,IRON)
				rod(seat.origin+U*.404,seat.origin+U*.465,.289,ORANGE,"enamel",16)
				bench(seat.rotated_local(U,PI if side>0 else 0))
	for x in [-2.156,0,2.156]:
		var p := f * Vector3(x,3.91,.84)
		var color := ORANGE if x<0 else GREEN if x>0 else BLUE
		ball(p,Vector3(1.11,1.125,1.8),color,"smalt",22,f.basis)
		if x==0:
			var axis := f.basis.z*.898+U*.438
			rod(p,p+axis*1.844,.63,BLUE,"smalt",24,1.04)
			ring(p+axis*1.844,axis,1.029,.073,MILK,"enamel",32)
			rod(p+axis*1.833,p+axis*1.85,.99,Color("173743"),"paint",28)
	t.lamp_pos.append(f * Vector3(0,2.824,0))

func marina() -> void:
	var pier := Transform3D(Basis(U,2.428),Vector3(556,low,56))
	for i in 5:
		var tr := pier.translated_local(Vector3(-2.44*i,0,2.241))
		var color: Color = [BLUE,MILK,Color("65a2be"),GREEN,BLUE][i]
		for s in [-1,1]:
			ball(tr*Vector3(.685*s,.113,0),Vector3(.26,.32,1.812),MILK,"enamel",18,tr.basis)
			ball(tr*Vector3(.685*s,.235,0),Vector3(.23,.216,1.683),color,"enamel",16,tr.basis)
			part(tr,Vector3(.413*s,.49,-.54),.648,.103,.681,color,"enamel")
			part(tr.rotated_local(R,-.145),Vector3(.413*s,.432,-.837),.641,.641,.116,color,"enamel")
			pipe([tr*Vector3(.759*s,.356,-.93),tr*Vector3(.759*s,.735,-.93),tr*Vector3(.759*s,.737,-.1),tr*Vector3(.759*s,.378,.02)],.028,ZINC,"steel")
		part(tr,Vector3(0,.302,-.09),1.46,.17,2.61,MILK,"enamel")
		rod(tr*Vector3(0,.43,.344),tr*Vector3(0,.845,.268),.026,INK)
		ring(tr*Vector3(0,.871,.261),U,.161,.021,IRON)
		obstacle(tr.origin,.972)
	var frame_ := Transform3D(pier.basis,pier*Vector3(-4.846,.341,-.38))
	part(frame_,Vector3(0,-.418,0),13.3,.422,1.604,DECK,"wood")
	t.add_deck(frame_,13.3,1.604,frame_.origin.y)
	for s in [-1,1]:
		for i in 7:
			var p := frame_*Vector3((i-3)*2.12,0,.68*s)
			rod(p-U*.719,p+U*.129,.084,IRON)

func wall_course(a:Vector3,b:Vector3,c:Vector3,d:Vector3,h:float,fill:Color) -> void:
	t.quad("stone",a,b,c,d,fill,Rect2(0,0,a.distance_to(b),a.distance_to(d)))
	for pair in [[a,b],[b,c],[c,d],[d,a]]:
		t.quad("stone",pair[0]-U*h,pair[1]-U*h,pair[1],pair[0],fill,Rect2(0,0,pair[0].distance_to(pair[1]),h))

func quay() -> void:
	# Two courses of precast coping. The same mitres close both the paved
	# corners of the shore and their walking surfaces at the landing stage.
	var edge := PackedVector2Array([Vector2(532,19),Vector2(526,29),Vector2(526,35),
			Vector2(528,40),Vector2(568,76),Vector2(590,54),Vector2(606,65)])
	var offsets := PackedVector3Array()
	for i in edge.size():
		var a:=edge[maxi(0,i-1)].direction_to(edge[i])
		var b:=edge[i].direction_to(edge[mini(i+1,edge.size()-1)])
		var bisector:=(a+b).normalized()
		offsets.append(Vector3(-bisector.y,0,bisector.x)/maxf(.49,maxf(bisector.dot(a),bisector.dot(b))))
	for i in edge.size()-1:
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[i+1]
		var runs := ceili(a.distance_to(b)/1.652)
		var line := (b-a).normalized()
		var basis := Basis(U,-line.angle())
		var span := a.distance_to(b)/runs
		for j in runs:
			var q := a.lerp(b,(j+.5)/runs)
			var top := low+.704+.162*smoothstep(571.,588.,q.x)
			var tr := Transform3D(basis,Vector3(q.x,top,q.y))
			var grey := Color("aeaa9f").lightened(rng.randf_range(-.047,.048))
			# West of the boat station the stone slope begins.
			if q.x<533.4 or i<3 or i==5:continue
			var p1 := tr.origin-basis.x*(span*.5)
			var p2 := tr.origin+basis.x*(span*.5)
			var m1 := offsets[i].lerp(offsets[i+1],float(j)/runs)
			var m2 := offsets[i].lerp(offsets[i+1],float(j+1)/runs)
			var v1 := p1+m1*2.85
			var v2 := p2+m2*2.85
			var v3 := p2-m2*1.193
			var v4 := p1-m1*1.193
			t.add_paved_polygon(PackedVector2Array([Town.v2(v1),Town.v2(v2),Town.v2(v3),Town.v2(v4)]),top)
			var joint := basis.x*.005
			var down := U*.036
			wall_course(v1-down,v2-down,v3-down,v4-down,1.545,Color("766f61"))
			wall_course(v1+joint,v2-joint,v3-joint,v4+joint,.118,grey)
			var lip := U*.033
			wall_course(v4+lip+joint+m1*.358,v3+lip-joint+m2*.358,v3+lip-joint,v4+lip+joint,.149,Color("ccc3b2"))
			if i==3 and j%4==0 and j>10:
				var p := tr*Vector3(0,0,-.813)
				rod(p,p+U*.24,.084,INK)
				rod(p+U*.21,p+U*.26,.132,IRON)
			if i==4 and j>2 and j<runs-4:
				var kerb := tr.translated_local(B*5.762)
				part(kerb,Vector3(0,-.086,0),span-.014,.519,.344,Color("ccc5b4"),"stone")
				part(kerb,Vector3(0,.433,0),span-.014,.081,.398,MILK,"stone")
	# A short floating timber link from the boat hire jetty to the shore.
	var link := Transform3D(Basis(U,2.428),Vector3(556,low+.471,63.2))
	part(link,Vector3(0,-.372,0),1.416,.358,7.621,DECK,"wood")
	t.add_deck(link,1.416,7.621,link.origin.y)
	for j in 35:
		part(link,Vector3(0,-.034,(j-17)*.216),1.442,.035,.205,TIMBER,"wood")
	for s in [-.664,.664]:
		for z in [-3.611,-1.291,1.238,3.669]:
			rod(link*Vector3(s,-1.211,z),link*Vector3(s,.088,z),.088,IRON)

func gardens() -> void:
	var basis := Basis(U,-.59)
	var f := Transform3D(basis,Vector3(603, -20.14, 67))
	for row in [[-12,25.8],[30.2,58.8],[63.2,87.6]]:
		var total := float(row[1]-row[0])
		var num := ceili(total/1.667)
		for j in num:
			var p := f*Vector3(row[0]+total*(j+.5)/num,0,35.656)
			var tr := Transform3D(basis,t.gy(p.x,p.z))
			part(tr,Vector3(0,-.158,0),total/num-.009,.275,.232,Color("b8b2a6"),"stone")
	# The low rolled benches face the chess pavilion and the water jets.
	for d in [-5.0, -1.6, 21.3, 32.2, 35.6]:
		var p := f*Vector3(d,0,34.19)
		var tr := Transform3D(basis,t.gy(p.x,p.z)).rotated_local(U,PI)
		roll_bench(tr)
		rect(tr,1.946,1.021)
	# A little row of cycle hoops near the lower entrance.
	for d in range(6):
		var p := f*Vector3(65.5+1.23*d,0,13.2)
		var tr := Transform3D(basis,t.gy(p.x,p.z))
		var path := PackedVector3Array()
		for j in 14:
			var a := PI*j/13.
			path.append(tr * Vector3(0,.94*sin(a)-.059,.552*cos(a)))
		pipe(path,.032,IRON,"steel")
		rect(tr,.062,1.09)

func sports() -> void:
	var f := Transform3D(Basis(U,0),t.gy(729,147))
	for x in [-9.3,9.3]:
		part(f,Vector3(x,.026,0),.065,.017,9.21,MILK)
	for z in [-4.6,4.6]:
		part(f,Vector3(0,.029,z),18.6,.017,.065,MILK)
		var p := f * Vector3(0,0,z*1.112)
		rod(p-U*.172,p+U*2.661,.055,BLUE)
		rod(p-U*.111,p+U*1.14,.097,ORANGE)
		obstacle(p,.119)
	for j in 10:part(f,Vector3(0,1.421+j*.113,0),.01,.009,10.22,INK)
	for j in 80:part(f,Vector3(0,1.426,(j-39.5)*.127),.009,1.019,.009,INK)
	part(f,Vector3(0,2.423,0),.025,.067,10.22,MILK)
	t.rail(Town.v2(f*Vector3(0,0,-5.09)),Town.v2(f*Vector3(0,0,5.09)))

func upper() -> void:
	# Handrails on the dam, staggered waterside reeds and willows.
	# Follow the upper dam. The lower promenade is open at the stairs.
	# It stands on the beam above the concrete slope. The bend by the college
	# is light with five rails, the dam is darker with four.
	var rows:Array=t.d.quay
	var foot:=[]
	for q:Array in rows:
		var out:=Vector2(q[2]-q[0],q[3]-q[1]).normalized()
		foot.append(Vector3(q[2]-out.x*.12,-16.708,q[3]-out.y*.12))
	for j in foot.size():
		var bend:=j<=27
		var paint:=Color("a9b0b3") if bend else Color("5f5953")
		if j%3==0 or j==foot.size()-1:
			rod(foot[j]-U*.1,foot[j]+U*1.1,.036,paint,"enamel")
			if j:t.rail(Town.v2(foot[maxi(0,(j-1)/3*3)]),Town.v2(foot[j]))
		if j:
			for y:float in ([.2,.42,.64,.86,1.08] if bend else [.27,.54,.81,1.08]):
				rod(foot[j-1]+U*y,foot[j]+U*y,.029 if y>1. else .017,paint,"enamel")
	var reeds := []
	var colors := []
	for id in 2:
		var pond: Dictionary=t.d.water[id]
		var y: float=pond.y
		var outline: Array=pond.poly
		if id==1:rng.state=-185681823875296506
		for i in outline.size()-1:
			var a := Vector2(outline[i][0],outline[i][1])
			var b := Vector2(outline[i+1][0],outline[i+1][1])
			for j in int(a.distance_to(b)/2.2):
				var mid := a.lerp(b,rng.randf())
				# Stones all along the lower shore, no reeds on the panoramas.
				if id==0:continue
				if id==1 and (mid.x<382. or mid.x>473 and mid.y> -85):continue
				if id==1 and mid.x<474. and mid.y> -82.:continue
				if (mid-Vector2(391,-151)).length()<9 or (mid-Vector2(478,-111)).length()<9:continue
				if (mid-Vector2(679,-45)).length()<12 or (mid-Vector2(782,-43)).length()<12:continue
				if rng.randf()>.35:continue
				for k in 21:
					var v := mid+Vector2(rng.randfn(),rng.randfn())*1.424
					var h := t.world.ground(v.x,v.y)
					if h<y-.49 or h>y+.181:continue
					var tr := Transform3D(Basis(U,rng.randf()*TAU).scaled_local(Vector3.ONE*rng.randf_range(.527,1.27)),Vector3(v.x,h-.065,v.y))
					if id==0 or mid.x<440.:reeds.append(tr)
	var grass := t.shape(func() -> void:
		for i in 12:
			var a := i*TAU/12
			var x := Vector3(cos(a),0,sin(a))
			var z := U.cross(x)
			var p := x*rng.randf_range(.037,.187)
			var tip := x*rng.randf_range(.236,.511)+U*rng.randf_range(.54,1.26)
			var mid := tip*.48+U*.118
			var color := Color("808839") if i%2 else Color("626d2f")
			for s in [-.017,.017]:
				t.quad("paint",p-z*s,p+z*s,mid+z*s,mid-z*s,color,Rect2(0,0,.04,.57))
				t.quad("paint",mid-z*s,mid+z*s,tip,tip,color.lightened(.061),Rect2(0,0,.04,.5))
		rod(Vector3.ZERO,U*1.16,.009,Color("798041"),"paint",5)
		rod(U*.98,U*1.18,.027,Color("715331"),"post",7)
	)
	t.many(grass,reeds,colors,165)
	if t.d.has("corner_stair"):preload("res://game/pond_stair.gd").new(t).build(t.d.corner_stair)
