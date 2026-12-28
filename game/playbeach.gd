extends "res://game/civic.gd"
## Marine playground and the large floor chess set by the splash pad.
const ICE := Color("e6e9df")
const BLUE := Color("218cbc")
const SEA := Color("306782")
const FOAM := Color("39bda9")
const NAVY := Color("202e40")
const TANGERINE := Color("ef7430")
const CORAL := Color("be5140")
const LEMON := Color("f6bf37")
const GRASS := Color("80bf57")
const CHROME := Color("c1c9ca")
const IRIS := Color("9186bd")
const VIOLET := Color("736497")
const SAND := Color("e4cfa1")
const SMALT := "smalt"

func build() -> void:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://game/sh/smalt.gdshader")
	t.mats.smalt=mat
	var basis := Basis(U,-.59)
	var f := Transform3D(basis,t.gy(651,134.5)+U*.088)
	var a := f.translated_local(Vector3(-7.215,0,2.973))
	var b := f.translated_local(Vector3(7.555,0,-3.156))
	star(f.translated_local(R*(-6.74)),CORAL,.017)
	star(f.translated_local(R*6.37),TANGERINE,.028)
	bed(a,4.452)
	bed(b,3.519)
	octopus(a.translated_local(U*.081))
	crocodile(b.translated_local(U*.064).rotated_local(U,-.832))
	climb(f.translated_local(Vector3(-7.63,.045,-5.588)))
	whale(f.translated_local(Vector3(-.72,.045,-3.811)).rotated_local(U,.384))
	swings(f.translated_local(Vector3(8.813,.049,4.531)).rotated_local(U,PI))
	incline(f.translated_local(Vector3(.29,.048,5.641)))
	chess(Transform3D(basis,t.gy(624,113)+U*.079))
	tunnel(Transform3D(basis,t.gy(611,102)))
	var surround := t.gy(612,101)
	for j in 5:
		var tint := [BLUE,SAND,FOAM,SAND,TURQUOISE][j] as Color
		rod(surround-U*.277,surround+U*(.036+j*.006),5.6-j*.751,tint,"paint",66)
	t.add_disc(surround+U*.065,5.6)

const TURQUOISE := Color("4cbfac")

func star(f: Transform3D,col: Color,y: float) -> void:
	# Two rubber surfaces, each with a soft five-armed sea star.
	part(f,Vector3(0,-.418,0),14.67,.41,18.375,SEA,"paint")
	t.add_deck(f,14.7,18.4,f.origin.y-.006)
	for i in 84:
		var a := TAU*i/84
		var b := TAU*(i+1)/84
		var u := Vector3(cos(a),0,sin(a))
		var v := Vector3(cos(b),0,sin(b))
		var p := u*(5.361+1.723*cos(a*5+.233)+.307*cos(a*10+.466))
		var q := v*(5.361+1.723*cos(b*5+.233)+.307*cos(b*10+.466))
		p.z*=1.21; q.z*=1.21
		var o := f.origin+U*y
		t.quad("paint",o,o+f.basis*q,o+f.basis*p,o,col,Rect2(0,0,1.66,6.41))

func bed(f: Transform3D, r: float) -> void:
	rod(f.origin-U*.121,f.origin+U*.066,r+.15,ICE,"paint",64)
	rod(f.origin-U*.11,f.origin+U*.077,r,SAND,"lido_sand",72)
	t.add_disc(f.origin+U*.077,r+.15)

func octopus(f: Transform3D) -> void:
	ball(f*Vector3(0,1.571,0),Vector3(.961,1.137,.931),IRIS,SMALT,36,f.basis)
	ball(f*Vector3(0,.622,0),Vector3(1.079,.801,.987),VIOLET,SMALT,28,f.basis)
	obstacle(f.origin,1.036)
	# Eight raised tentacles curling back into the sand, squashy in section
	# with a pink band of suction cups on the inside.
	for i in 8:
		var m := f.rotated_local(U,i*TAU/8+.201)
		var prev := m.origin
		var path := PackedVector3Array()
		for j in 36:
			var u := j/35.
			var wave := sin(PI*u)
			var pos := m*Vector3(.226*sin(TAU*u+i),.666*(1-u)+wave*wave*(.612+.16*cos(i*4.3))-.176*u,.61+2.663*u)
			var r := .237-.091*u
			path.append(pos-m.basis.x*(r*.903))
			if j:
				rod(prev,pos,r+.003,IRIS,SMALT,12,r,false)
				ball(prev,Vector3.ONE*r,IRIS,SMALT,12)
			if j%4==0 and j<32:
				ball(pos-m.basis.x*r,Vector3.ONE*.061,Color("dba298"),SMALT,8)
			prev=pos
		pipe(path,.046,Color("e59982"),SMALT,7)
		t.rail(Town.v2(m*Vector3(0,0,.54)),Town.v2(m*Vector3(.04,0,3.305)))
	for side in [-1,1]:
		var m := f.rotated_local(U,side*.475)
		var eye := m*Vector3(0,1.677,.928)
		ball(eye,Vector3(.187,.205,.083),NAVY,SMALT,18,m.basis)
		ball(eye+m.basis.z*.029,Vector3(.164,.181,.074),ICE,SMALT,18,m.basis)
		ball(eye+m.basis.z*.098-m.basis.x*side*.03,Vector3(.066,.099,.034),BLUE,SMALT,12,m.basis)
		ball(eye+m.basis.z*.128-m.basis.x*side*.027,Vector3(.039,.062,.015),NAVY,"enamel",12,m.basis)
		ball(eye+m.basis.z*.148+U*.039-m.basis.x*side*.034,Vector3.ONE*.016,CHALK,"paint",8)
	var smile := PackedVector3Array()
	for i in 15:
		var u := (i-7)/7.
		smile.append(f*Vector3(u*.338,1.166+.148*u*u,.893-.037*u*u))
	pipe(smile,.026,NAVY)

func crocodile(f: Transform3D) -> void:
	var neck := f*Vector3(0,.206,.127)
	ball(neck,Vector3(.65,.502,1.143),GRASS,SMALT,28,f.basis)
	ball(f*Vector3(0,.228,1.159),Vector3(.543,.242,.995),GRASS,SMALT,28,f.basis)
	ball(f*Vector3(0,.409,1.453),Vector3(.445,.063,.653),CORAL,SMALT,20,f.basis)
	var upper := f.translated_local(Vector3(0,.586,.685)).rotated_local(R,-.26)
	ball(upper*Vector3(0,0,.609),Vector3(.561,.287,.924),GRASS,SMALT,30,upper.basis)
	for side in [-1,1]:
		var p := upper*Vector3(.277*side,.211,.119)
		ball(p,Vector3.ONE*.194,GRASS,SMALT,16)
		ball(p+upper.basis.z*.121,Vector3.ONE*.118,CHALK,SMALT,14)
		ball(p+upper.basis.z*.214,Vector3.ONE*.065,TANGERINE,"enamel",12)
		ball(p+upper.basis.z*.26,Vector3(.021,.055,.026),DARK,"paint",10,upper.basis)
		for j in 6:
			var q := upper*Vector3(side*(.419-.008*j*j),-.156,.553+j*.163)
			rod(q-U*.14,q+U*.021,.006,CHALK,SMALT,7,.055)
		for j in [-1,1]:
			var tr := f.translated_local(Vector3(.662*side,.126,.516*j)).rotated_local(U,-side*.441*j)
			ball(tr.origin,Vector3(.459,.173,.173),GRASS,SMALT,16,tr.basis)
			for k in 3:ball(tr*Vector3(.348*side,-.053,(k-1)*.117),Vector3(.125,.083,.061),GRASS,SMALT,10,tr.basis)
	for i in 14:
		var v := (i+1)/14.
		var q := f*Vector3(.781*v*v,.153+.087*sin(TAU*v),-.431-1.855*v)
		ball(q,Vector3(.429-.352*v,.274-.205*v,.451-.23*v),GRASS,SMALT,14,f.basis)
		rod(q+U*(.237-.174*v),q+U*(.443-.274*v),.122-.08*v,FOAM,SMALT,6,.006)
	rect(f,1.32,4.08)

func whale(f: Transform3D) -> void:
	# Two pierced side panels and curved timber seats inside the orca.
	for side in [-.688,.688]:
		var m := f.translated_local(B*side)
		for j in 52:
			var a := TAU*j/52.
			var b := TAU*(j+1)/52.
			var p := m*Vector3(2.121*cos(a),1.019+1.049*sin(a)+.21*cos(a),0)
			var q := m*Vector3(2.121*cos(b),1.019+1.049*sin(b)+.21*cos(b),0)
			var x := m*Vector3(1.48*cos(a)-.116,1.031+.768*sin(a)+.104*cos(a),0)
			var y := m*Vector3(1.48*cos(b)-.116,1.031+.768*sin(b)+.104*cos(b),0)
			var delta := m.basis.z*.056
			var uv := Rect2(0,0,.225,.566)
			for s in [-1,1]:
				t.quad("paint",p+delta*s,q+delta*s,y+delta*s,x+delta*s,NAVY,uv)
				t.quad("paint",q+delta*s,p+delta*s,x+delta*s,y+delta*s,NAVY,uv)
			t.quad("paint",p+delta,p-delta,q-delta,q+delta,METAL,uv)
			t.quad("paint",x+delta,y+delta,y-delta,x-delta,NAVY,uv)
		var a := m*Vector3(-1.716,.873,0)
		ball(a,Vector3(.229,.171,.075),ICE,"enamel",16,f.basis)
		ball(a+m.basis.z*side*.084,Vector3(.087,.084,.049),DARK,"paint",12,f.basis)
		ball(m*Vector3(.62,.226,0),Vector3(.715,.154,.063),CHALK,"paint",18,m.basis)
		ball(m*Vector3(1.654,1.31,0),Vector3(.174,.481,.072),CHALK,"paint",16,m.basis.rotated(m.basis.z,.47))
		for s in [-.062,.062]:
			var p := m*Vector3(.091,1.838,s)
			var q := m*Vector3(.789,2.127,s)
			var r := m*Vector3(1.08,2.97,s)
			var v := m*Vector3(.782,2.723,s)
			t.quad("paint",p,q,r,v,NAVY,Rect2(0,0,1,1))
			t.quad("paint",q,p,v,r,NAVY,Rect2(0,0,1,1))
	for i in 25:
		var a := (i-12)*.095
		var m := f.translated_local(Vector3(1.596*sin(a)-.114,1.076-.761*cos(a)+.105*sin(a),0))
		part(m.rotated_local(B,.56*a),-U*.059,.145,.069,1.36,HONEY,"wood")
	rect(f,3.98,1.455)
	for i in [-1,1]:
		var p := f.translated_local(Vector3(.814*i,0,0)).rotated_local(U,PI if i==1 else 0)
		t.d.benches.append({"name":"","x":p.origin.x,"z":p.origin.z,"dx":p.basis.z.x,"dz":p.basis.z.z,"custom":true,"view":0})

func swings(f: Transform3D) -> void:
	for x in [-4.149,.0,4.149]:
		var p := f * Vector3(x,2.446,0)
		for s in [-1,1]:
			var foot := f * Vector3(x,-.173,1.298*s)
			rod(foot,p,.066,CHROME,"steel",12)
			rod(foot,foot.lerp(p,.162),.073,NAVY)
			rod(p,p+(p-foot)*.086,.072,CHROME,"steel")
			obstacle(foot,.097)
		rod(f*Vector3(x,.882,-.747),f*Vector3(x,.882,.747),.026,CHROME)
	rod(f*Vector3(-4.336,2.446,0),f*Vector3(4.336,2.446,0),.079,CHROME,"steel",14)
	for i in 4:
		var tr := f.translated_local(R*((i-1.5)*1.965))
		var tint: Color=[LEMON,CORAL,FOAM,BLUE][i]
		for s in [-1,1]:
			var p := tr*Vector3(.313*s,2.416,0)
			var q := tr*Vector3(.313*s,.589,.006)
			ring(p,tr.basis.x,.109,.024,NAVY,"enamel",12,6)
			for j in 24:
				var pos := q.lerp(p,(j+.46)/24.)
				var axis := tr.basis.z if j%2==0 else tr.basis.x
				ring(pos,axis,.043,.0069,METAL,"steel",7,4)
			for side in [-1,1]:
				rod(q,tr*Vector3(.254*s,.465,.198*side),.023,NAVY)
		part(tr,U*.443,.608,.075,.447,tint,"paint")
		if i<2:
			part(tr,Vector3(0,.499,-.205),.598,.463,.069,tint)
			for s in [-1,1]:part(tr,Vector3(.265*s,.517,0),.068,.235,.4,tint)
			rod(tr*Vector3(-.263,.746,.164),tr*Vector3(.263,.746,.164),.034,NAVY)
		rect(tr,.56,.42)

func climb(f: Transform3D) -> void:
	for i in 4:
		var x := (i-1.5)*2.603
		for s in [-1,1]:
			var a := f*Vector3(x,-.143,1.629*s)
			var p := f*Vector3(x,2.443,0)
			rod(a,p,.067,CHROME,"steel",12)
			rod(p,p+(p-a)*.084,.07,CHROME,"steel")
			rod(a,a.lerp(p,.153),.076,NAVY)
			obstacle(a,.085)
		if i==1 or i==3:
			for j in 10:
				var y := .171+j*.216
				var w := .71*(2.371-y)
				rod(f*Vector3(x,y,-w),f*Vector3(x,y,w),.038,BLUE if j%2==0 else LEMON)
			t.rail(Town.v2(f*Vector3(x,0,-1.633)),Town.v2(f*Vector3(x,0,1.633)))
		else:
			var point := f*Vector3(x,1.124,0)
			ring(point,f.basis.x,.951,.133,LEMON,"paint",28,9)
			for a in [0,.73,-.73]:
				var p := f*Vector3(x,1.126+.958*cos(a),.958*sin(a))
				ball(p,Vector3(.143,.056,.06),IRONWORK,"steel",9,f.basis)
			rod(f*Vector3(x,.148,-1.51),f*Vector3(x,.148,1.51),.064,CHROME,"steel")
	rod(f*Vector3(-4.135,2.45,0),f*Vector3(4.135,2.45,0),.072,CHROME,"steel")
	for i in 8:
		var p := f*Vector3(-3.915,2.251-i*.261,0)
		rod(p,p+f.basis.x*2.605,.017,FOAM,"paint",7)
		var q := f*Vector3(-3.915+i*.315,0,0)
		rod(q+U*.16,q+U*2.438,.016,FOAM,"paint",7)
	t.rail(Town.v2(f*Vector3(-3.915,0,0)),Town.v2(f*Vector3(-1.318,0,0)))
	for j in 2:
		var a := f*Vector3(1.308,1.168,1.322*j-.658)
		var b := a+f.basis.x*2.599
		rod(a,b,.044,IRIS)
	for j in 8:
		var x := 1.503+j*.312
		var p := f*Vector3(x,.177,0)
		rod(p-f.basis.z*1.387,p+f.basis.z*1.387,.036,LEMON)
		for s in [-1,1]:
			rod(p+f.basis.z*s*1.387,f*Vector3(x,1.168,s*.66),.016,IRIS)

const IRONWORK := Color("555961")

func incline(f: Transform3D) -> void:
	for j in 19:
		var x := -4.5+j*.394
		var y := minf(.916,.051+j*.098)
		var tr := f.translated_local(Vector3(x,0,.71))
		part(tr,Vector3(0,-.17,0),.396,y+.168,1.434,BLUE if j%2 else FOAM)
		part(tr,Vector3(0,y-.014,0),.385,.035,1.453,Color("d4b377"),"wood")
		t.add_deck(tr,.397,1.456,f.origin.y+y+.03)
		for s in [-1,1]:
			var p := tr*Vector3(0,y,.699*s)
			if j%2==0:rod(p-U*.144,p+U*.619,.031,CHROME,"steel")
			if j<18:rod(p+U*.609,p+f.basis.x*.397+U*(.609+minf(.098,.916-y)),.031,LEMON)
	var tr := f.translated_local(Vector3(2.893,.54,.71)).rotated_local(B,-.485)
	part(tr,Vector3(0,-.05,0),1.923,.066,1.319,CHROME,"steel")
	for s in [-.65,.65]:part(tr,Vector3(0,0,s),1.982,.164,.069,TANGERINE)
	for s in [-.718,.718]:
		t.rail(Town.v2(f*Vector3(-4.53,0,s+.71)),Town.v2(f*Vector3(3.661,0,s+.71)))

func tunnel(f: Transform3D) -> void:
	var m := f.rotated_local(U,-PI*.5)
	for j in 24:
		var a := PI*j/24.
		var b := PI*(j+1)/24.
		var u := Vector3(1.136*cos(a),1.285*sin(a),0)
		var v := Vector3(1.136*cos(b),1.285*sin(b),0)
		var col := BLUE if j>3 and j<21 else ICE
		var uv := Rect2(0,0,.15,2.51)
		t.quad(SMALT,m*(u+B*1.292),m*(v+B*1.292),m*(v-B*1.292),m*(u-B*1.292),col,uv)
		t.quad(SMALT,m*(v+B*1.292),m*(u+B*1.292),m*(u-B*1.292),m*(v-B*1.292),NAVY,uv)
		rod(m*(u+B*1.29),m*(v+B*1.29),.088,ICE,SMALT,10)
	for side in [-1,1]:
		var p := m*Vector3(side*.954,.772,.626)
		ball(p,Vector3.ONE*.237,ICE,SMALT,18)
		ball(p+m.basis.z*.117+m.basis.x*.138*side,Vector3.ONE*.119,NAVY,"paint",12)
		var q := m*Vector3(side*1.32,.223,-.315)
		ball(q,Vector3(.582,.134,.361),FOAM,SMALT,18,m.basis)
		var tail := m*Vector3(.707*side,.433,-1.86)
		ball(tail,Vector3(.482,.393,1.157),BLUE,SMALT,20,m.basis.rotated(U,-.534*side))
		rect(m.translated_local(R*side*1.117),.173,2.571)
	part(m,U*.057,2.174,.044,2.494,TANGERINE)

func chess(f: Transform3D) -> void:
	# A position after the opening, with space to walk around the pieces.
	for i in 8:
		for j in 8:
			part(f,Vector3((i-3.5)*.436,0,(j-3.5)*.436),.435,.032,.435,CHALK if (i+j)%2 else DARK)
	t.add_deck(f,3.49,3.49,f.origin.y+.033)
	for s in [-1,1]:
		var color := CHALK if s<0 else DARK
		var m := f.rotated_local(U,PI if s>0 else 0)
		for j in 8:
			var u := (j-3.5)*.436
			var idx: int=[1,2,3,4,5,3,2,1][j]
			var v := 1.091 if j!=4 else .218
			var a := m.translated_local(Vector3(u,.034,-v))
			man(a,0,color)
			var b := m.translated_local(Vector3(u,.034,-1.526))
			if j==6:b=b.translated_local(Vector3(-.436,0,.872))
			man(b,idx,color)

func man(f: Transform3D,kind: int,col: Color) -> void:
	var h: float=[.341,.49,.462,.517,.587,.665][kind]
	var profile := PackedVector2Array([Vector2(0,0),Vector2(.147,.005),Vector2(.147,.042),
			Vector2(.126,.055),Vector2(.126,.071),Vector2(.094,.112),Vector2(.067,h*.575),
			Vector2(.064,h*.681),Vector2(.11,h*.743),Vector2(.105,h*.792),Vector2(.06,h*.811),Vector2(0,h*.822)])
	lathe(f,profile,col,"enamel",16)
	match kind:
		0:ball(f.origin+U*h*.926,Vector3.ONE*.099,col,"enamel",14)
		1:
			rod(f.origin+U*h*.744,f.origin+U*h,.119,col,"enamel",16)
			for i in 6:
				var p := f.rotated_local(U,TAU*i/6.)
				part(p,Vector3(0,h-.006,.09),.061,.079,.049,col,"enamel")
		2:
			ball(f*Vector3(0,h,-.024),Vector3(.062,.164,.083),col,"enamel",14,f.basis)
			ball(f*Vector3(0,h+.086,.052),Vector3(.079,.067,.135),col,"enamel",16,f.basis.rotated(f.basis.x,.29))
			for s in [-.037,.037]:
				rod(f*Vector3(s,h+.135,0),f*Vector3(s,h+.194,-.022),.025,col,"enamel",7,.005)
		3:
			ball(f.origin+U*h*.931,Vector3(.094,.127,.094),col,"enamel",14)
			ball(f.origin+U*(h+.058),Vector3.ONE*.037,col,"enamel",10)
		4,5:
			rod(f.origin+U*h*.73,f.origin+U*h,.056,col,"enamel",16,.135)
			ball(f.origin+U*h,Vector3.ONE*.078,col,"enamel",14)
			if kind==4:
				for i in 7:
					var v := f*Vector3(.118*cos(TAU*i/7),h+.011,.118*sin(TAU*i/7))
					ball(v,Vector3.ONE*.026,col,"enamel",8)
			else:
				part(f,U*h,.047,.186,.047,col)
				part(f,U*(h+.099),.153,.047,.047,col)
	obstacle(f.origin,.136,8)
