extends "res://game/civic.gd"
## Summer arrangements shown in photos of the swimming area.
const TANGERINE := Color("f37c21")
const STEEL := Color("bec3bd")
const MARINE := Color("11677b")
const GREY := Color("594a50")
const ORANGE := Color("ef5722")
const BIRCH := Color("bb8d63")
const TOP := Color("ce9b68")
const DARK_WOOD := Color("805336")
const GREEN := Color("89b844")
const LEMON := Color("f3c342")
var y: float
var pockets := []
var leaves := []
var rests := []
var floaters := []
var mats := []

func build() -> void:
	y=t.d.water[0].y
	var f := Transform3D(Basis(U,.023),t.gy(717,121.4))
	tower(f)
	craft()
	var shades := []
	for x in [708,726,748,774,789]:
		var z := 125. if x<735 else 124. if x<763 else 123. if x<789 else 122.
		var a := Transform3D(f.basis,t.gy(x,z)+U*.029)
		shades.append(a)
		for s in [-1,1]:
			var p := a.translated_local(R*s*1.988)
			rect(p,.126,.283)
			recline(a.translated_local(R*s*1.014))
			plants(a.translated_local(R*s*3.367))
			for j in 3:
				var p1 := a*Vector3(3.21*s,0,1.836-j*1.648)
				leaves.append(Transform3D(a.basis.scaled_local(Vector3(1,.76,.98)),t.gy(p1.x,p1.z)))
	t.many(t.shape(awning),shades,[],377)
	# Outside the swimming lane there is an uncovered length of river sand.
	for x in [707.4,722.3,731.2,737.5,759.,762.24,794.3]:
		var z := 122.11-maxf(0,x-742)*.081
		var m := Transform3D(Basis(U,.061+.11*cos(x)),t.gy(x,z)+U*.059)
		recline(m)
	t.many(t.shape(wicker),rests,[],236)
	t.many(t.hedge,leaves,[],218)
	t.many(t.shape(floral),pockets,[],144)
	for j in 19:
		var x := 684+j*7.64
		var z := 91.-.00173*(x-721.)*(x-721.)
		floaters.append(Transform3D(Basis(U,x),Vector3(x,y+.046,z)))
	var last := Vector3.ZERO
	for j in 32:
		var pos := Vector3(695.61+j*1.47,y+.037,106.24+.089*sin(j*.831))
		if j>0:rod(last,pos,.015,MARINE,"enamel",5)
		rod(pos-R*.167,pos+R*.167,.073,CHALK if j%2 else ORANGE,"paint",12)
		last=pos
	t.many(t.shape(buoy),floaters,[],307)
	fitness(Transform3D(Basis(U,-.71),t.gy(723.8,161.2)+U*.074))

func tower(f: Transform3D) -> void:
	for s in [-1,1]:
		for z in [-1,1]:
			var base := f*Vector3(1.675*s,-.293,1.456*z)
			var p := f*Vector3(.793*s,3.54,.682*z)
			rod(base,p,.033,STEEL,"steel")
			rod(p,p+U*1.135,.031,STEEL,"steel")
			rod(base,base.lerp(p,.12),.056,GREY)
			obstacle(base,.143)
		var rail_start := f*Vector3(-.793,3.576,.652*s)
		for rise in [.295,.754,1.058]:
			rod(rail_start+U*rise,rail_start+U*rise+f.basis.x*1.578,.019,STEEL)
		rod(f*Vector3(.795*s,3.563,.675),f*Vector3(.77*s,5.396,.379),.032,STEEL)
		rod(f*Vector3(.795*s,3.563,-.675),f*Vector3(.77*s,5.396,-.727),.032,STEEL)
		for rise in [.31,.735,1.062]:
			rod(f*Vector3(.792*s,3.571+rise,.676),f*Vector3(.792*s,3.571+rise,-.67),.024,STEEL)
		var p := f*Vector3(.872*s,3.883,-.115)
		ring(p,f.basis.x,.317,.085,ORANGE,"paint",32)
		ring(p,f.basis.x,.427,.012,CHALK,"paint",28,6)
		for j in 4:
			var a := TAU*(j+.41)/4
			var q := p+(.317*sin(a)*f.basis.z)+(.317*cos(a)*U)
			var d := (f.basis.z*cos(a)-U*sin(a))*.062
			rod(q-d,q+d,.087,CHALK)
	for side in [-.475,.475]:
		rod(f*Vector3(side,-.081,1.848),f*Vector3(side,3.591,.691),.035,STEEL)
	for j in range(1,14):
		var z := 1.821-j*.081
		rod(f*Vector3(-.461,.255*j,z),f*Vector3(.461,.255*j,z),.027,STEEL)
	part(f,Vector3(0,3.441,0),1.763,.151,1.562,GREY,"metal")
	part(f,Vector3(0,3.977,.287),1.287,.081,.412,WOOD,"wood")
	part(f,Vector3(0,4.141,.51),1.33,.291,.062,WOOD,"wood")
	for j in 14:
		var angle := (j-6.5)*.167
		var tr := f.translated_local(Vector3(0,4.931+1.062*cos(angle),1.062*sin(angle)-.116)).rotated_local(R,angle)
		part(tr,Vector3(0,-.035,0),1.904,.054,.184,GREY,"metal")
	rod(f*Vector3(-.697,3.49,.47),f*Vector3(-.697,7.166,.47),.024,STEEL)
	rod(f*Vector3(-.697,6.821,.47),f*Vector3(-.697,7.126,.47),.167,LEMON,"paint",16)
	# Lifesaving vests hung over the rear rail.
	for s in [-1,1]:
		var jacket := f.translated_local(Vector3(s*.443,4.101,.714))
		for q in [-.098,.098]:
			part(jacket,R*q,.175,.587,.145,ORANGE if s<0 else LEMON)
			part(jacket,Vector3(q,.375,.081),.12,.129,.026,CHALK)
		for r in [.105,.301]:part(jacket,U*r,.436,.034,.182,METAL)
	t.rail(Town.v2(f*Vector3(-.543,0,1.61)),Town.v2(f*Vector3(.543,0,1.61)))
	var board := Transform3D(f.basis,t.gy(706.8,127.4))
	for x in [-.734,.734]:
		rod(board*Vector3(x,-.211,0),board*Vector3(x,2.127,0),.046,ZINC)
	part(board,Vector3(0,.873,0),1.737,1.293,.128,MARINE)
	part(board,Vector3(0,.928,.059),1.624,.957,.059,CHALK)
	letters("СПАСАТЕЛЬНЫЙ ПОСТ",board.translated_local(Vector3(0,2.018,.071)),1.513,.133,CHALK,.012)
	for j in 3:
		var tr := board.translated_local(Vector3((j-1)*.52,.953,.101))
		part(tr,Vector3(0,.624,.026),.464,.238,.024,MARINE if j%2==0 else ORANGE)
		for k in 6:part(tr,Vector3(0,.037+k*.084,.024),.34+.061*sin(k*2+j),.016,.025,ZINC)
	rect(board,1.721,.19)

func craft() -> void:
	# Two-tone rigid inflatable rescue boat at the shoreline.
	var f := Transform3D(Basis(U,-.687),Vector3(704.1,y+.062,113.1))
	for sign_ in [-1,1]:
		var p := f*Vector3(.791*sign_,.129,.068)
		var a := p+f.basis.z*1.605
		var b := p-f.basis.z*1.154
		var c := f*Vector3(.491*sign_,.247,-1.752)
		var d := f*Vector3(0,.329,-1.966)
		var tint := Color("66726b")
		pipe(PackedVector3Array([a,b,c,d]),.266,tint,"paint",18)
		ball(a,Vector3.ONE*.266,tint,"paint",16)
		for j in 4:
			var q := f*Vector3(sign_*.789,.137,1.501-j*.841)
			rod(q-f.basis.z*.029,q+f.basis.z*.029,.278,ORANGE)
		rod(a+U*.264,b+U*.265,.017,CHALK)
	part(f,Vector3(0,-.221,-.067),1.387,.129,3.224,Color("586260"))
	for z in [.774,-.542]:part(f,Vector3(0,.172,z),1.291,.058,.332,WOOD,"wood")
	part(f,Vector3(0,.071,1.689),.326,.616,.256,METAL)
	ball(f*Vector3(0,.637,1.768),Vector3(.246,.197,.379),DARK,"enamel",14,f.basis)
	rect(f,1.959,3.445)

func awning() -> void:
	var f := Transform3D()
	for s in [-1,1]:
		part(f,Vector3(1.991*s,-.321,0),.14,2.961,.134,METAL)
		for h in [.036,2.336]:
			part(f,Vector3(1.991*s,h,0),.183,.192,.189,DARK)
		for v in [-1,1]:
			rod(Vector3(s*1.991,2.091,0),Vector3(s*1.991,2.676,1.44*v),.041,METAL)
		part(f,Vector3(1.99*s,2.626,0),.154,.12,3.924,METAL)
	for z in [-1.814,0,1.814]:
		part(f,Vector3(0,2.716,z),4.635,.136,.123,METAL)
	for j in 26:
		part(f,Vector3((j-12.5)*.179,2.846,0),.123,.067,3.94,Color("8f674c"),"wood")

func wicker() -> void:
	var path := PackedVector3Array()
	for j in 27:
		var z := (j-13)*.088
		var y0 := .365+.503*pow(maxf(0.,z),1.264)+.098*cos((z+.465)*3.161)
		var a := atan(.601*pow(maxf(z,0),.264)-.296*sin((z+.465)*3.161))
		var tr := Transform3D(Basis(R,-a),Vector3(0,y0,z))
		part(tr,Vector3(0,-.034,0),.974,.045,.082,BIRCH,"wood")
		path.append(tr.origin-U*.047)
	for x in [-.445,.445]:
		var side := PackedVector3Array()
		for q in path:side.append(q+R*x)
		pipe(side,.041,METAL)
		for v in [2,18]:
			rod(Vector3(x,-.167,path[v].z),path[v]+R*x,.06,METAL)
		rod(Vector3(x,.074,-1.039),Vector3(x,.074,.511),.032,METAL)

func recline(f: Transform3D) -> void:
	rests.append(f)
	rect(f,.984,2.368)
	t.d.benches.append({"name":"","x":f.origin.x,"z":f.origin.z,"dx":-f.basis.z.x,"dz":-f.basis.z.z,"custom":true,"view":0})

func plants(f: Transform3D) -> void:
	for x in [-.499,.499]:part(f,Vector3(x,-.316,0),.094,.592,4.259,MARBLE,"stone")
	for z in [-2.121,2.121]:part(f,Vector3(0,-.316,z),1.079,.592,.097,MARBLE,"stone")
	part(f,Vector3(0,-.339,0),.984,.547,4.13,DARK_WOOD,"stone")
	for j in 8:pockets.append(f.translated_local(B*((j-3.5)*.501)+U*.264))
	rect(f,1.061,4.31)

func floral() -> void:
	for k in 8:
		var axis := Vector3(sin(k*2.311),0,cos(k*2.311))
		var p := axis*.318+U*(.197+.183*(sin(k*3.01)+1))
		rod(Vector3.ZERO,p,.014,Color("51652e"),"post",4)
		ball(p,Vector3(.158,.124,.147),Color("5d3742"),"paint",6)
		if k%3==0:ball(p+U*.124,Vector3(.11,.089,.129),CHALK,"paint",6)

func buoy() -> void:
	ball(Vector3.ZERO,Vector3(.164,.216,.164),ORANGE,"enamel",14)
	rod(U*.089,U*.162,.149,CHALK,"paint",14,.094)
	rod(-U*.164,-U*.04,.084,METAL)

func fitness(f: Transform3D) -> void:
	part(f,Vector3(0,-.331,0),15.976,.332,7.44,Color("3b9997"))
	part(f,Vector3(-3.23,.002,0),9.425,.006,7.356,Color("385767"))
	t.add_deck(f,15.976,7.44,f.origin.y+.01)
	for x in [-6.46,-4.76,-3.06,-1.36]:
		for z in [-2.341,-1.047]:
			var p := f*Vector3(x,0,z)
			rod(p,p+U*2.581,.059,MARINE,"enamel",10)
			rod(p+U*2.401,p+U*2.652,.066,LEMON)
			rod(p,p+U*.197,.085,DARK)
			obstacle(p,.066)
		if x< -1.37:
			for z in [-2.341,-1.047]:
				var p := f*Vector3(x,2.426,z)
				rod(p,p+f.basis.x*1.704,.027,LEMON)
	for j in 17:
		var p := f*Vector3(-6.421+j*.311,2.426,-2.337)
		rod(p,p+f.basis.z*1.291,.021,CHALK)
	for z in [.71,1.43,2.79]:
		var points := PackedVector3Array()
		for q in [Vector3(-6.631,0,z),Vector3(-6.631,1.215,z),
				Vector3(-6.547,1.282,z),Vector3(-3.288,1.282,z),Vector3(-3.228,1.212,z),Vector3(-3.228,0,z)]:
			points.append(f*q)
		pipe(points,.052,MARINE)
		rod(points[2],points[3],.057,LEMON)
		t.rail(Town.v2(points[0]),Town.v2(points[5]))
	for i in 4:
		var m := f.translated_local(Vector3(2.612+3.475*(i%2),0,-1.876+3.756*floorf(i/2.)))
		var p := m.origin
		rod(p,p+U*1.724,.093,LEMON)
		rod(p,p+U*.231,.164,METAL)
		rod(p+U*1.716,p+U*1.844,.121,MARINE)
		for s in [-1,1]:
			var side := m.rotated_local(U,PI if s==-1 else 0)
			var seat_ := side.translated_local(B*.875)
			rod(p+U*.181,seat_.origin+U*.511,.054,LEMON)
			part(seat_,U*.485,.517,.077,.38,DARK)
			part(seat_,Vector3(0,.562,.166),.429,.416,.084,MARINE)
			for k in [-1,1]:
				var path := PackedVector3Array()
				var high := 1.691 if i%2==0 else .936
				for v in [Vector3(0,high,0),Vector3(k*.372,high,.1),Vector3(k*.381,high-.267,.58),Vector3(k*.381,high-.277,.964)]:
					path.append(side*v)
				pipe(path,.036,MARINE)
				rod(path[2],path[3],.043,DARK)
				part(side,Vector3(k*.224,.208,.246),.177,.074,.29,DARK)
			rod(p+U*1.49-side.basis.x*.169,p+U*1.49+side.basis.x*.169,.079,ZINC,"steel")
		rect(m,.756,2.091)
