extends "res://game/streets/kuibysheva_parts.gd"
## Chaikovskogo between Krupskoy and Shashina. Drawn from the Yandex
## panoramas at no. 8, 10, 12, 19a, 19b and 19d. Sizes come from the angles
## on the panorama, backs which are not visible there are an estimate.

const CHOCOLATE := Color("5b3a35")
const SAND := Color("bfaa82")
const TILE_RED := Color("8b3830")
const BAND_RED := Color("995b43")
const WASH := Color("8f9cab")
const TEAL := Color("158a93")

var grasses: Array[Vector3] = []
var lawns: Array[Vector3] = []

func old_brick() -> void:
	# Silicate brick of the eighties: grey, dirty, with bedding of nearly the
	# same tone, and faded red courses. The common wall shader with its last
	# colour step replaced, so weather and night stay the same.
	if t.mats.has("ch_silicate"):return
	var source: String = load("res://game/sh/wall.gdshader").code.replace('#include "','#include "res://game/sh/')
	var step_ := "base=brick_colour(paint,relief,ref,dist)*dirt;"
	assert(source.contains(step_),"wall.gdshader changed, revise old_brick()")
	var shader := Shader.new()
	shader.code = source.replace(step_,step_+"""
		float bed_=1.-smoothstep(.283,.613,relief.b);
		float grey_=dot(paint,vec3(.3,.55,.15));
		base=mix(base,mix(paint,vec3(grey_),.45)*1.02*dirt,.66*bed_);
		float age_=texture(noise_tex,ref*vec2(.17,.29)).r;
		float soot_=texture(noise_tex,ref*vec2(1.7,2.9)).r;
		base=mix(base,vec3(dot(base,vec3(.3,.55,.15)))*vec3(1.05,1.,.93),.12+.45*smoothstep(.38,.66,age_));
		base*=.72+.3*soot_+.24*age_;""").replace("slope=(relief.rg-.5)*1.875;","slope=(relief.rg-.5)*1.1;").replace("contact=.671+.329*","contact=.86+.14*")
	var m: ShaderMaterial = t.mats.brickw.duplicate()
	m.shader = shader
	t.world.feed(m)
	t.mats.ch_silicate = m

func tall_grass() -> void:
	# Uncut roadside grass with the shader of the Sovetskaya verges.
	if grasses.is_empty() and lawns.is_empty():return
	if not t.mats.has("ks_verge"):
		var blade := ShaderMaterial.new()
		blade.shader = load("res://game/sh/verge.gdshader")
		t.mats.ks_verge = blade
	t.many(t.shape(_tall_tuft),_grass_places(),[],74.,false)
	var out := []
	for p: Vector3 in lawns:
		var size := wear.randf_range(.8,1.3)
		out.append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(size,size*wear.randf_range(.75,1.1),size)),p))
	t.many(t.shape(_low_tuft),out,[],62.,false)

func turf(f: Transform3D,x0: float,x1: float,z0: float,z1: float,pitch: float) -> void:
	# Close rows of knee-high grass, half the height of the meadow at 19D.
	var before := grasses.size()
	sow(f,x0,x1,z0,z1,pitch)
	while grasses.size()>before:lawns.append(grasses.pop_back())

func _low_tuft() -> void:
	var dice_ := RandomNumberGenerator.new()
	dice_.seed = 19120
	for i in 18:
		var f := Basis(U,i*2.399963)
		var h := dice_.randf_range(.15,.33)
		var root := f*Vector3(0,-.04,dice_.randf_range(.02,.3))
		var tip := root+f.z*dice_.randf_range(.05,.17)+U*h
		var side := f.x*dice_.randf_range(.006,.01)
		var tint := Color("4c7029").lerp(Color("7d9a45"),dice_.randf())
		t.quad("ks_verge",root-side,root+side,tip+side*.2,tip-side*.2,tint,Rect2(0,0,1,1))

func _grass_places() -> Array:
	var out := []
	for p: Vector3 in grasses:
		var size := wear.randf_range(.8,1.25)
		out.append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(size,size*wear.randf_range(.8,1.1),size)),p))
	return out

func _tall_tuft() -> void:
	var dice_ := RandomNumberGenerator.new()
	dice_.seed = 19119
	for i in 24:
		var f := Basis(U,i*2.399963)
		var h := dice_.randf_range(.34,.66)
		var root := f*Vector3(0,-.05,dice_.randf_range(.02,.42))
		var lean := f.z*dice_.randf_range(.05,.24)
		var side := f.x*dice_.randf_range(.005,.009)
		var tint := Color("55732f").lerp(Color("97a05a"),dice_.randf())
		var middle := root+lean*.35+U*h*.62
		var tip := root+lean+U*h
		t.quad("ks_verge",root-side,root+side,middle+side*.8,middle-side*.8,tint,Rect2(0,0,1,1))
		t.quad("ks_verge",middle-side*.8,middle+side*.8,tip+side*.15,tip-side*.15,tint,Rect2(0,0,1,1))

func sow(f: Transform3D,x0: float,x1: float,z0: float,z1: float,pitch: float) -> void:
	# Loose rows in the frame of a house, never on paving.
	var x := x0
	while x<x1:
		var z := z0
		while z<z1:
			var p := f*Vector3(x+wear.randf_range(-.45,.45)*pitch,0,z+wear.randf_range(-.45,.45)*pitch)
			if t.world.on(p.x,p.z).r<.15 and t.world.on(p.x,p.z).g<.15:grasses.append(t.gy(p.x,p.z))
			z += pitch
		x += pitch

func radio_mast(x: float,z: float,high: float) -> void:
	# Steel tube with an antenna head, a landmark above no. 19B.
	var p := t.gy(x,z)
	var steel := Color("5c5963")
	part(Transform3D(Basis.IDENTITY,p),Vector3(0,-.5,0),2.6,.8,2.6,Color("9b9891"),"stone")
	rod(p,p+U*high*.5,.52,steel,"enamel",12,.42)
	rod(p+U*high*.5,p+U*(high-2.2),.42,steel,"enamel",12,.3)
	var head := p+U*(high-4.2)
	for y: float in [0.,1.5]:
		var last := head+U*y+Vector3(1.05,0,0)
		for i in 10:
			var a := TAU*(i+1)/10.
			var next := head+U*y+Vector3(cos(a)*1.05,0,sin(a)*1.05)
			rod(last,next,.05,steel,"enamel",5)
			last = next
	for i in 6:
		var way := Basis(U,TAU*i/6.)
		part(Transform3D(way,head+way.z*1.1),Vector3(0,-.2,0),.32,2.5 if i%2==0 else 1.9,.16,Color("c4c6c6"),"enamel")
		rod(head+U*.2,head+way.z*1.05,.04,steel,"enamel",5)
		rod(head+way.z*.7+U*1.4,head+way.z*.7+U*(3.6+.4*(i%3)),.03,steel,"enamel",4)
	obstacle(p,1.3,8)

func porch_wave() -> void:
	# Brown steel door under a bent sheet of turquoise profile.
	var f := Transform3D.IDENTITY
	var brown := Color("4b2f2b")
	part(f,Vector3(0,-.741,.52),1.75,.881,1.06,CEMENT,"stone")
	part(f,Vector3(0,.15,.02),1.24,2.2,.13,brown.darkened(.25),"enamel")
	part(f,Vector3(0,.18,.07),1.1,2.12,.09,brown,"enamel")
	part(f,Vector3(-.33,1.16,.12),.2,.33,.05,ALU,"steel")
	part(f,Vector3(.42,1.08,.13),.04,.2,.05,SILVER,"steel")
	for q: Array in [[-.9,1.62,.3,.24],[-.9,1.28,.26,.3]]:
		part(f,Vector3(q[0],q[1],.03),q[2],q[3],.02,IVORY,"enamel")
	var line := [Vector2(.02,2.98),Vector2(.42,2.95),Vector2(.78,2.85),Vector2(1.02,2.68),Vector2(1.08,2.5)]
	for i in 4:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var a := Vector3(-1.3,q.y,q.x)
		var b := Vector3(1.3,q.y,q.x)
		var c := Vector3(1.3,p.y,p.x)
		var e := Vector3(-1.3,p.y,p.x)
		var uv := Rect2(0,0,2.6,p.distance_to(q))
		t.quad("metal",a,b,c,e,TEAL,uv)
		t.quad("metal",e,c,b,a,TEAL.darkened(.3),uv)
	for i in 14:
		var x := -1.3+i*.2
		for k in 4:
			rod(Vector3(x,line[k].y+.004,line[k].x),Vector3(x,line[k+1].y+.004,line[k+1].x),.013,TEAL.lightened(.12),"enamel",4)
	for s: float in [-1.,1.]:
		rod(Vector3(s*1.2,2.3,.02),Vector3(s*1.2,2.5,1.05),.02,PEWTER,"steel",6)
		rod(Vector3(s*1.2,2.92,.02),Vector3(s*1.2,2.5,1.05),.016,PEWTER,"steel",6)

func band_front(f: Transform3D,w: float,base: float,h: float,gates: Array) -> void:
	# The ground storey is washed pale blue up to the sills, black cables
	# hang under the gas pipe.
	var marks := gates.duplicate()
	marks.sort()
	var from := -w*.5
	for u: float in marks+[w*.5+.62]:
		plane(f,from,u-.62,base,base+.75,WASH,"ch_silicate",.013)
		from = u+.62
	var soot := Color("26262a")
	var y := base+h-.36
	var n := maxi(1,roundi(w/6.))
	for i in n:
		var a := f*Vector3(lerpf(-w*.5+.5,w*.5-.5,float(i)/n),y,.05)
		var b := f*Vector3(lerpf(-w*.5+.5,w*.5-.5,float(i+1)/n),y,.05)
		var m := (a+b)*.5-U*.07
		rod(a,m,.017,soot,"enamel",4,-1,false)
		rod(m,b,.017,soot,"enamel",4,-1,false)
	for u: float in gates:
		rod(f*Vector3(u+1.42,y,.05),f*Vector3(u+1.42,y+.95,.05),.014,soot,"enamel",4,-1,false)
		rod(f*Vector3(u+1.42,y+.95,.05),f*Vector3(u-1.1,y+.98,.05),.014,soot,"enamel",4,-1,false)

func annex_8(f: Transform3D) -> void:
	# Low brick lean-to with two grilles on the yard wall of no. 8.
	var c := Color("9b9189")
	part(f,Vector3(0,-.9,.85),4.4,3.05,1.7,c,"ch_silicate")
	var a := f*Vector3(-2.3,2.1,1.86)
	var b := f*Vector3(2.3,2.1,1.86)
	var e := f*Vector3(-2.3,2.5,.02)
	var g := f*Vector3(2.3,2.5,.02)
	t.quad("metal",a,b,g,e,Color("7c7f80"),Rect2(0,0,4.6,1.9))
	t.quad("metal",e,g,b,a,Color("5a5c5c"),Rect2(0,0,4.6,1.9))
	for s: float in [-1.,1.]:
		var p := f*Vector3(s*2.2,2.1,0)
		var q := f*Vector3(s*2.2,2.1,1.7)
		var r := f*Vector3(s*2.2,2.48,0)
		t.quad("brickw",p,q,r,r,c,Rect2(0,0,1.7,.4))
		t.quad("brickw",q,p,r,r,c,Rect2(0,0,1.7,.4))
	for u: float in [-1.05,.85]:
		part(f,Vector3(u,.75,1.7),1.35,1.05,.04,Color("4a4a48"))
		for i in 9:
			part(f,Vector3(u+(i-4)*.155,.75,1.74),.025,1.05,.025,Color("a9aaa4"),"enamel")
	t.rail(Town.v2(f*Vector3(-2.2,0,1.7)),Town.v2(f*Vector3(2.2,0,1.7)))
	for s: float in [-1.,1.]:
		t.rail(Town.v2(f*Vector3(s*2.2,0,0)),Town.v2(f*Vector3(s*2.2,0,1.7)))

func drying_frame(x: float,z: float,a: float) -> void:
	# Green pipe frame with a slatted table for beating carpets.
	var f := Transform3D(Basis(U,a),t.gy(x,z))
	var c := Color("2f6b4c")
	for u: float in [-1.5,1.5]:
		for v: float in [-.45,.45]:
			rod(f*Vector3(u,-.4,v),f*Vector3(u,1.95 if v<0. else .8,v),.03,c,"enamel",7)
		rod(f*Vector3(u,.8,-.45),f*Vector3(u,.8,.45),.025,c,"enamel",6)
	rod(f*Vector3(-1.5,1.95,-.45),f*Vector3(1.5,1.95,-.45),.03,c,"enamel",7)
	for i in 5:
		rod(f*Vector3(-1.5,.8,-.45+i*.225),f*Vector3(1.5,.8,-.45+i*.225),.022,c,"enamel",6)
	t.rail(Town.v2(f*Vector3(-1.5,0,0)),Town.v2(f*Vector3(1.5,0,0)))

## Long wall of no. 19D towards Krupskoy: flat glazed columns on the left,
## one bowed bay of three glazed bands, a window column at the right end.
func bowed_front(f: Transform3D,w: float,base: float,h: float,n: int) -> void:
	var m := w*.5
	var high := base+h*n
	watertable(f,w,base,Color("3c3738"))
	plane(f,-m,m,high,high+.452,SAND,"brickw")
	part(f,Vector3(0,high+.325,.045),w+.094,.139,.174,TILE_RED,"enamel")
	# Ordinary walls between the bays, with their window columns.
	for wall: Array in [[-m,-17.85,[]],[-14.55,-11.65,[]],[-8.35,-3.95,[-5.7]],[11.6,m,[15.2]]]:
		var last: bool = wall[1]>17.
		for j in n:
			var low := base+j*h
			var c := SAND if j==0 else CHOCOLATE
			var x: float = wall[0]
			for u: float in wall[2]:
				# At the right end pale courses run at the height of the windows.
				var tone := SAND if last else c
				opening(f,wall[0],wall[1],low,low+h,u,low+.78,1.45,1.5,tone,"brickw",0)
				if last and j>0:
					plane(f,wall[0],wall[1],low-.35,low+.62,CHOCOLATE,"brickw",.012)
				x = wall[1]
			if x<wall[1]:plane(f,x,wall[1],low,low+h,c,"brickw")
	for i in 4:
		plane(f,12.6+i*1.45,13.25+i*1.45,high-.28,high+.22,CHOCOLATE,"brickw",.014)
	plane(f,-17.85,-14.55,base,high,SAND,"brickw")
	plane(f,-11.65,-8.35,base,high,SAND,"brickw")
	for u: float in [-16.2,-10.]:_glazed_column(f,u,3.3,base,h,n)
	# Under the bowed bay the ground storey stays flat.
	for q: Array in [[-3.95,-.2,-2.2,1.6,.78,1.5],[-.2,1.85,.75,1.05,.02,2.25],[1.85,5.4,3.6,1.8,.78,1.5],
			[5.4,8.75,7.1,1.8,.78,1.5],[8.75,11.6,10.2,1.45,.78,1.5]]:
		opening(f,q[0],q[1],base,base+h,q[2],base+q[4],q[3],q[5],SAND,"brickw",1 if q[4]<.1 else 0)
	plane(f,-3.95,11.6,base+h,high,CHOCOLATE,"brickw")
	var points := []
	for x: float in [-3.95,-2.7,-1.4,-.1,1.05,1.75,1.95,3.1,4.3,5.5,6.7,7.75,8.65,8.85,10.2,11.6]:
		var d := (x-3.82)/7.8
		points.append(Vector3(x,0,.62+1.05*(1.-d*d)))
	for i in points.size()-1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var pier := b.x-a.x<.3
		var uv := Rect2(a.x,0,a.distance_to(b),1.05)
		var way := (b-a).normalized()
		var seg := Transform3D(f.basis*Basis(way,U,way.cross(U)),f*((a+b)*.5))
		var span := a.distance_to(b)
		if pier:
			part(seg,Vector3(0,base+h-.2,.02),.3,h*(n-1)+.5,.34,CHOCOLATE,"brickw")
			continue
		for j in range(1,n):
			var low := base+j*h
			var p := f*(a+U*(low-.12))
			var q := f*(b+U*(low-.12))
			t.quad("metal",p,q,q+U*1.17,p+U*1.17,MILK,uv)
			pane(pos(seg,0,low+1.09,0),span-.05,1.62)
			t.quad("enamel",p+U*2.83,q+U*2.83,q+U*(h+.02),p+U*(h+.02),MILK,uv)
			part(seg,Vector3(0,low+1.03,.03),span+.01,.07,.09,IVORY,"enamel")
			part(seg,Vector3(-span*.5,low+1.06,.03),.06,1.68,.07,IVORY,"enamel")
		# Soffit and lid close the bay from below and above.
		for y: float in [base+h-.12,high+.04]:
			var p := f*Vector3(a.x,y,0)
			var q := f*Vector3(b.x,y,0)
			var r := f*(b+U*y)
			var s := f*(a+U*y)
			t.quad("plaster",p,q,r,s,MILK,uv)
			t.quad("plaster",s,r,q,p,TILE_RED if y>high else MILK,uv)
	for i: int in [0,points.size()-1]:
		var a: Vector3 = points[i]
		part(f,Vector3(a.x,base+h-.2,a.z*.5),.3,h*(n-1)+.5,a.z+.2,CHOCOLATE,"brickw")
	for x: float in [-3.95,1.85,8.75,11.6]:
		part(f,Vector3(x,-1.2,.16),.42,base+h+1.1,.32,SAND.darkened(.06),"brickw")
	for x: float in [-14.4,-4.3,11.95]:
		rod(f*Vector3(x,.1,.14),f*Vector3(x,high+.3,.14),.055,MILK,"enamel",8)
	for q: Array in [[-m+.6,1.2],[-10.,2.2],[-3.4,1.1]]:
		part(f,Vector3(q[0],high+.4,-.4),q[1],.95,.8,TILE_RED,"metal")

func _glazed_column(f: Transform3D,u: float,w: float,base: float,h: float,n: int) -> void:
	for j in n:
		var low := base+j*h
		var g := pos(f,u,low-(.12 if j>0 else .0),.0)
		part(g,Vector3(0,0,.3),w,1.2,.6,MILK,"metal")
		part(g,Vector3(0,2.82,.3),w,h-2.82,.6,MILK,"metal")
		for i in 3:pane(pos(g,(i-1)*w/3.,1.2,.6),w/3.-.05,1.62)
		for i in 4:part(g,Vector3((i-1.5)*w/3.,1.2,.6),.07,1.64,.07,IVORY,"enamel")
		for s: float in [-1.,1.]:pane(pos(g,s*w*.5,1.2,.3,s*PI*.5),.58,1.62)

## Red mansard of no. 19B: a steep storey with roof windows, then a hip.
func mansard(f: Transform3D,w: float,d: float,y: float,c: Color) -> void:
	var out := .55
	var rise := 2.75
	var lean := 1.35
	var low := [Vector3(-w*.5-out,y,d*.5+out),Vector3(w*.5+out,y,d*.5+out),
		Vector3(w*.5+out,y,-d*.5-out),Vector3(-w*.5-out,y,-d*.5-out)]
	var top := []
	for p: Vector3 in low:top.append(p+Vector3(-signf(p.x)*lean,rise,-signf(p.z)*lean))
	for i in 4:
		var a: Vector3 = low[i]
		var b: Vector3 = low[(i+1)%4]
		var q: Vector3 = top[(i+1)%4]
		var p: Vector3 = top[i]
		t.quad("metal",f*a,f*b,f*q,f*p,c,Rect2(0,0,a.distance_to(b),3.06))
		rod(f*a,f*b,.07,IVORY,"enamel",6,-1,false)
		rod(f*p,f*q,.05,c.lightened(.1),"enamel",6,-1,false)
		rod(f*a,f*p,.05,c.lightened(.1),"enamel",6,-1,false)
		var side := (b-a).normalized()
		var face := Basis(side,U,side.cross(U))
		var span := a.distance_to(b)
		var n := roundi((span-4.)/4.4)
		for k in n:
			var at := a.lerp(b,(2.+(k+.5)*(span-4.)/n)/span)
			var e := Transform3D(f.basis*face,f*(at+U*.75))
			# Windows stand in small boxes of the same red sheet.
			part(e,Vector3(0,-.1,-.72),1.35,1.5,.9,c,"metal")
			pane(pos(e,0,.12,-.255),1.05,1.12)
			for x: float in [-.52,0.,.52]:part(e,Vector3(x,.12,-.25),.05,1.12,.05,IVORY,"enamel")
	part(f,Vector3(0,y-.05,0),w+out*2.,.08,d+out*2.,IVORY,"plaster")
	roof(f,w+2.*(out-lean),d+2.*(out-lean),y+rise,1.55,c,true,MILK,.12)

func glass_gable(f: Transform3D,w: float,h: float,rise: float) -> void:
	# White framed bay in the middle of the front, glazed up to its tip.
	var deep := 1.5
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w*.5-.2),-.6,deep*.5),.4,h+.6,deep,IVORY,"plaster")
	part(f,Vector3(0,3.05,deep*.5),w,.4,deep,IVORY,"plaster")
	var n := 4
	for j in 3:
		var y := 3.45+j*(h-3.45)/3.
		for i in n:
			pane(pos(f,(i-1.5)*(w-.8)/n,y,deep-.12),(w-.8)/n-.05,(h-3.45)/3.-.06,.07)
		part(f,Vector3(0,y-.05,deep-.1),w-.7,.2,.1,IVORY,"enamel")
	for i in n+1:
		part(f,Vector3((i-n*.5)*(w-.8)/n,3.45,deep-.1),.14,h-3.4,.1,IVORY,"enamel")
	var a := f*Vector3(-w*.5,h,deep)
	var b := f*Vector3(w*.5,h,deep)
	var tip := f*Vector3(0,h+rise,deep)
	t.quad("glazing",a,b,tip,tip,Color(.16,.33,.62),Rect2(0,0,1,1))
	part(f,Vector3(0,h-.1,deep-.08),w,.16,.14,IVORY,"enamel")
	rod(a,tip,.1,IVORY,"enamel",7)
	rod(b,tip,.1,IVORY,"enamel",7)
	var back := -f.basis.z*(deep+3.2)
	var ridge := tip+back
	t.quad("metal",b,b+back,ridge,tip,TILE_RED,Rect2(0,0,4.7,w*.6))
	t.quad("metal",a+back,a,tip,ridge,TILE_RED,Rect2(0,0,4.7,w*.6))

func red_office_trim(f: Transform3D,w: float,d: float,y: float) -> void:
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			for k: Array in [[sx*(w*.5-.35),sz*(d*.5+.04),.8,.12],[sx*(w*.5+.04),sz*(d*.5-.35),.12,.8]]:
				part(f,Vector3(k[0],-.3,k[1]),k[2],y+.3,k[3],IVORY,"plaster")

func blue_office(f: Transform3D,w: float,d: float) -> void:
	# Office of the filling station as it shows behind the canopy: beige left
	# half with a wide window, blue panels over a white ground storey on the
	# right. Sides and back are an estimate in the same finish.
	var blue := Color("27509c")
	var white := Color("d3d7d8")
	var roof_ := Color("3a62a0")
	var top := 6.5
	var hall := PackedVector2Array()
	for c: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		hall.append(Town.v2(f*Vector3(c.x*w*.5,0,c.y*d*.5)))
	t.block(hall)
	for i in 4:
		var long_ := i%2==0
		var span := w if long_ else d
		var e := pos(f,0,0,0,i*PI*.5)
		e = pos(e,0,0,(d if long_ else w)*.5)
		plane(e,-span*.5,span*.5,-1.2,.35,Color("7b7c7e"),"stone",.03)
		if i==0:
			opening(e,-w*.5,-2.25,.35,3.35,-4.6,1.25,2.1,1.5,SAND,"plaster",2)
			opening(e,-w*.5,-2.25,3.35,top,-4.6,4.1,3.3,1.45,SAND,"plaster",2)
			plane(e,-2.25,-.35,.35,3.6,white,"cassette")
			plane(e,-2.25,-.35,3.6,top,blue,"cassette")
			part(e,Vector3(.15,.35,.08),1.,top-.4,.16,SAND,"plaster")
			plane(e,-.35,.65,.35,top,SAND,"plaster")
			opening(e,.65,3.9,.35,3.6,2.6,1.1,1.4,1.6,white,"cassette",0)
			plane(e,3.9,w*.5,.35,3.6,white,"cassette")
			opening(e,.65,4.4,3.6,top,2.9,4.05,1.3,1.4,blue,"cassette",0)
			plane(e,4.4,w*.5,3.6,top,blue,"cassette")
		else:
			var n := 5
			var seg := span/n
			for k in n:
				var u := (k+.5)*seg-span*.5
				for j in 2:
					opening(e,u-seg*.5,u+seg*.5,.35+j*3.25,3.6+j*2.9,u,1.2+j*2.95,1.4,1.45,
							white if j==0 else blue if k%2==0 else SAND,"cassette",0)
		part(e,Vector3(0,5.72,.05),span+.12,.78,.1,SAND,"cassette")
	roof(f,w,d,top,2.3,roof_,true,MILK,.6)
	var front := pos(f,0,0,d*.5)
	var gate := pos(front,5.1,0,0)
	part(gate,Vector3(0,-1.,.75),1.9,1.35,1.5,Color("a7a49c"),"stone")
	t.add_deck(pos(gate,0,0,.75),1.9,1.5,front.origin.y+.35)
	flight(ground_frame(gate,0,1.5),1.6,.3,2,.16,TAUPE,false)
	part(gate,Vector3(0,.35,.03),1.05,2.2,.09,blue.darkened(.15),"enamel")
	part(gate,Vector3(.36,1.35,.1),.04,.2,.05,SILVER,"steel")
	# Gable on the left and the arched dormer on the right of the roof.
	var g := pos(front,-4.2,top+.02,.5)
	for q: Array in [[Vector3(-2.3,0,0),Vector3(0,1.75,0)],[Vector3(0,1.75,0),Vector3(2.3,0,0)]]:
		var a: Vector3 = g*q[0]
		var b: Vector3 = g*q[1]
		t.quad("metal",a,b,b-front.basis.z*4.8,a-front.basis.z*4.8,roof_,Rect2(0,0,2.8,4.8))
	t.quad("metal",g*Vector3(-2.3,0,0),g*Vector3(2.3,0,0),g*Vector3(0,1.75,0),g*Vector3(0,1.75,0),blue.darkened(.35),Rect2(0,0,4.6,1.7))
	var arch := pos(front,3.1,top+.12,-.2)
	var last := arch*Vector3(1.5,0,.5)
	for i in 10:
		var a := PI*(i+1)/10.
		var next := arch*Vector3(cos(a)*1.5,sin(a)*1.3,.5)
		t.quad("plaster",arch*Vector3(0,0,.5),last,next,next,Color("9a6b56"),Rect2(0,0,.6,.6))
		t.quad("metal",last,last-front.basis.z*3.,next-front.basis.z*3.,next,roof_,Rect2(0,0,3.,.45))
		rod(last,next,.07,Color("5a3a34"),"enamel",5,-1,false)
		last = next
	part(arch,Vector3(0,.2,.48),.75,.7,.07,Color("5d2f2b"),"enamel")

func fuel_canopy(f: Transform3D,w: float,d: float) -> void:
	# Flat roof on four posts with two dispensers. The brand is not legible.
	var blue := Color("27509c")
	var low := 3.55
	part(f,Vector3(0,low,0),w,.95,d,blue,"cassette")
	part(f,Vector3(0,low+.95,0),w+.08,.06,d+.08,Color("b3c4c4"),"metal")
	part(f,Vector3(0,low-.03,0),w-.1,.04,d-.1,MILK,"cassette")
	for s: float in [-1.,1.]:
		part(f,Vector3(0,low+.12,s*(d*.5+.02)),3.2,.7,.06,IVORY,"enamel")
	for x: float in [-4.6,4.6]:
		for z: float in [-1.6,1.6]:
			part(f,Vector3(x,-1.,z),.3,low+1.05,.3,IVORY,"enamel")
			obstacle(f*Vector3(x,0,z),.24,4)
	for x: float in [-2.2,2.2]:
		var q := ground_frame(f,x,0.)
		part(q,Vector3(0,-.4,0),1.5,.58,2.4,Color("a7a49c"),"stone")
		part(q,Vector3(0,.18,0),.75,1.75,.5,IVORY,"enamel")
		for s: float in [-1.,1.]:
			part(q,Vector3(0,1.2,s*.26),.6,.45,.03,GRAPHITE,"enamel")
			part(q,Vector3(0,.35,s*.26),.6,.6,.03,blue,"enamel")
		obstacle(q.origin,.62,6)

func road_stele(x: float,z: float,a: float) -> void:
	# Grey concrete blocks set on one another at the turn to no. 19B.
	var f := Transform3D(Basis(U,a),t.gy(x,z))
	var grey := Color("77797a")
	var y := -.3
	for q: Array in [[1.15,.44],[.75,.5],[.85,.42],[.28,.36],[.7,.42]]:
		part(f,Vector3(0,y,0),q[1],q[0],q[1]*.7,grey if q[0]!=.28 else Color("9b9c9a"),"stone")
		y += q[0]
	part(f,Vector3(0,y,0),.3,.18,.26,Color("aba9a4"),"stone")
	obstacle(f.origin,.28,6)

func gate_signs(x: float,z: float,a: float) -> void:
	var f := Transform3D(Basis(U,a),t.gy(x,z))
	rod(f*Vector3(0,-.3,0),f*Vector3(0,3.1,0),.035,SILVER,"steel",8)
	for y: float in [2.05,2.75]:
		var c := f*Vector3(0,y,.05)
		for i in 16:
			var p := c+(f.basis.x*cos(TAU*i/16.)+U*sin(TAU*i/16.))*.33
			var q := c+(f.basis.x*cos(TAU*(i+1)/16.)+U*sin(TAU*(i+1)/16.))*.33
			t.quad("enamel",c,p,q,q,Color("9da1a3"),Rect2(0,0,.3,.3))
			t.quad("enamel",c,q,p,p,Color("9da1a3"),Rect2(0,0,.3,.3))
	obstacle(f.origin,.08,5)

func round_window(f: Transform3D,u: float,y: float,r: float) -> void:
	# Porthole of the ground storey at no. 19B.
	for i in 16:
		var a := TAU*i/16.
		var b := TAU*(i+1)/16.
		var p := f*Vector3(u+cos(a)*r,y+sin(a)*r,.03)
		var q := f*Vector3(u+cos(b)*r,y+sin(b)*r,.03)
		t.quad("glazing",f*Vector3(u,y,.03),p,q,q,Color(.16,.33,.62),Rect2(0,0,.4,.4))
		rod(p,q,.05,Color("6d5a4c"),"enamel",5,-1,false)

func stone_fence(f: Transform3D,x0: float,x1: float,v: float) -> void:
	# Dark bars between stone pillars on a low plinth, by the car park.
	var n := maxi(1,roundi(absf(x1-x0)/3.4))
	var iron := Color("3a3431")
	var stone := Color("84654f")
	for i in n+1:
		var p := ground_frame(f,lerpf(x0,x1,float(i)/n),v)
		part(p,Vector3(0,-.5,0),.5,2.15,.5,stone,"stone")
		part(p,Vector3(0,1.65,0),.62,.12,.62,stone.darkened(.25),"stone")
		if i==n:break
		var q := ground_frame(f,lerpf(x0,x1,float(i+1)/n),v)
		var way := q.origin-p.origin
		var x := way.normalized()
		var z := x.cross(U).normalized()
		var g := Transform3D(Basis(x,z.cross(x),z),(p.origin+q.origin)*.5)
		var span := way.length()-.5
		part(g,Vector3(0,-.5,0),span,.85,.3,stone,"stone")
		for y: float in [.5,1.36]:part(g,Vector3(0,y,0),span,.045,.04,iron,"enamel")
		for k in 14:part(g,Vector3((k-6.5)*span/14.,.35,0),.024,1.12,.024,iron,"enamel")
		t.rail(Town.v2(p.origin),Town.v2(q.origin),minf(p.origin.y,q.origin.y)-.2,maxf(p.origin.y,q.origin.y)+1.6)
