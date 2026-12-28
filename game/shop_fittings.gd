extends "res://game/commercial.gd"
const BLUE := Color("244b81")
const RED := Color("bb3432")
const NAVY := Color("192d4a")
const GREEN := Color("147761")
const LEMON := Color("f6c849")
const LAVA := Color("823f30")
const PEACH := Color("deb395")
const INK := Color("242a2c")

func shaders(seed_value: int) -> void:
	materials(seed_value)
	if t.mats.has("shop"):return
	var m:= ShaderMaterial.new()
	m.shader=preload("res://game/sh/store.gdshader")
	m.set_shader_parameter("rooms",preload("res://tex/shops.png"))
	t.mats.shop=m
	var light := ShaderMaterial.new()
	light.shader = Shader.new()
	light.shader.code="shader_type spatial; global uniform float night; void fragment(){ ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2)); EMISSION=ALBEDO*night*1.249; ROUGHNESS=.43; }"
	t.mats.sign_light=light

func display(f: Transform3D,w: float,h: float,room_no: int,n:=2,c:=FRAME,bar:=.0) -> void:
	var a:=f.origin-f.basis.x*(w*.5)
	var b:=a+f.basis.x*w
	var col:=Color((room_no+.5)/9.,dice.randf_range(.334,.749),0.)
	t.quad("shop",a,b,b+U*h,a+U*h,col,Rect2(0,0,1,1))
	for i in n+1:part(f,Vector3((float(i)/n-.5)*w,0,.03),.064,h,.078,c,"enamel")
	for y in [-.028,h]:part(f,Vector3(0,y,.041),w+.082,.066,.094,c,"enamel")
	if bar>.02:part(f,Vector3(0,bar,.038),w+.034,.056,.075,c,"enamel")
	part(f,Vector3(0,-.077,.057),w+.166,.077,.247,c,"enamel")

func signboard(f: Transform3D,word: String,w: float,h: float,base: Color,col: Color,sx:=.88,sy:=.629) -> void:
	part(f,Vector3(0,-h*.5,-.102),w,h,.203,base,"enamel")
	part(f,Vector3(0,-h*.485,.012),w-.053,h-.037,.034,base,"sign_light")
	letters(word,pos(f,0,0,.052),w*sx,h*sy,col,.035)
	t.small_lamp(f*Vector3(0,.134,.496),.168)

func bars(f: Transform3D,w:float,h:float) -> void:
	var n:=ceilf(w/.157)
	for i in int(n)+1:
		var x := w*(i/n-.5)
		part(f,Vector3(x,0,0),.021,h,.021,INK,"enamel")
	for y in [.123,h*.354,h-.141]:part(f,Vector3(0,y,0),w+.09,.023,.023,INK,"enamel")
	for s: int in [-1,1]:
		var arc:=PackedVector3Array()
		for j in 17:
			var a:=PI*j/16.
			arc.append(f*Vector3(s*w*.235+cos(a)*w*.228,h*.341+.411*sin(a),.02))
		pipe(arc,.022,INK,"enamel",6)

func arch(f: Transform3D,w:float,d:float,c:Color) -> void:
	for j in 16:
		var angle := (j+.5)*PI/16.
		var q:=f*Transform3D(Basis(B,angle-PI*.5),Vector3(cos(angle)*w*.5,sin(angle)*w*.5,d*.5))
		part(q,Vector3.ZERO,w*.102,.057,d,c,"enamel")
	for x:float in [-w*.475,w*.475]:
		pipe([f*Vector3(x,-.633,.0),f*Vector3(x,-.096,d*.752),f*Vector3(x,.0,d)],.028,INK)
		var a:=f*Vector3(x,-.221,d*.319)
		ring(a,f.basis.x,.141,.017,INK,"enamel",13)
	for s in [0,d]:
		var pts := PackedVector3Array()
		for j in 19:pts.append(f*Vector3(w*.5*cos(j*PI/18.),w*.5*sin(j*PI/18.),s))
		pipe(pts,.055,INK)
		rod(f*Vector3(-w*.5,0,s),f*Vector3(w*.5,0,s),.046,INK)
	entry_light(f,0,.171,d*.662)

func booth(f:Transform3D,w:float,h:float,d:float,sill:float,c:Color) -> void:
	part(f,Vector3(0,-.833,d*.5),w,sill+.836,d,LAVA,"stone")
	for s: int in [-1,1]:
		part(f,Vector3(s*(w*.5-.088),sill,d*.5),.173,h-sill,d,c,"cassette")
		var side := pos(f,s*w*.5,sill+.733,d*.48,s*PI*.5)
		window(pos(side,0,0,.047),d*.667,1.357,2,1.024)
	part(f,Vector3(0,h-.097,d*.5),w+.064,.181,d+.084,c)
	rect(pos(f,0,0,d*.5),w,d)
	t.add_deck(pos(f,0,0,d*.5),w,d,f.origin.y+sill)

func pitched(f:Transform3D,w:float,d:float,rise:float,c:Color,under:Color) -> void:
	for s: int in [-1,1]:
		var roof := f*Transform3D(Basis(B,-s*atan2(rise,w*.5)),Vector3(s*w*.25,rise*.5,d*.5))
		var ln:=Vector2(w*.5,rise).length()+.091
		part(roof,Vector3.ZERO,ln,.116,d+.23,c,"metal")
		part(roof,Vector3(0,-.122,d*.5+.108),ln,.194,.074,c,"enamel")
	var a:=f*Vector3(-w*.491,0,d)
	var b:=f*Vector3(w*.491,0,d)
	var mid:=f*Vector3(0,rise,d)
	t.quad("slate",a,b,mid,mid,under,Rect2(0,0,w,rise))
	part(f,Vector3(0,-.137,d*.5),w,.164,d+.066,under,"enamel")

func ramp(f:Transform3D,w:float,length_:float,h:float) -> void:
	var rise:=atan2(h,length_)
	var incline:=f.rotated_local(R,rise)
	part(incline,Vector3(0,-.391,length_*.5),w,.391,Vector2(h,length_).length(),PUTTY_STONE,"stone")
	for j in 21:
		var z:=length_*j/20.
		t.add_deck(pos(f,0,0,z),w,length_*.062,f.origin.y-h*j/20.)
	for s: int in [-1,1]:
		var a:=f*Vector3(s*(w*.5-.037),0,0)
		var b:=f*Vector3(s*(w*.5-.037),-h,length_)
		for i in 4:
			var p:=a.lerp(b,i/3.)
			rod(p,p+U*.86,.028,ALU,"steel",7)
		rod(a+U*.86,b+U*.86,.033,ALU,"steel",7)
		t.rail(Town.v2(a),Town.v2(b))

const PUTTY_STONE:=Color("94897f")
