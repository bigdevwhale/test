extends "res://game/civic.gd"
## Prokhladny. A steel frame carries the two landings and the lower footbridge.
## The ground, walk collision and rails use the flight schedule in cool_spring.py.
const STEEL := Color("343943")
const FRAME := Color("252831")
const TIMBER := Color("c58664")
const EDGE := Color("a96743")
const MOSS := Color("817a69")
var f := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()
var joints := {}

func build(plan:Dictionary) -> void:
	f=Transform3D(Basis(U,plan.rotation),Vector3(plan.origin[0],0,plan.origin[1]))
	rng.seed=500318
	t.wallmat("larch","rough_wood",1.33,.139,.016,.646,.0,.58,true)
	t.mats.larch.set_shader_parameter("rough_mid",.51)
	# Leading plank tucks into the asphalt at the top of the cut.
	span(f,1.19,1.58,1.94,7.539,7.539,0,[])
	var hole:Array=plan.opening
	for i in plan.walk.size():
		var q:Array=plan.walk[i]
		var w:float=q[3]
		var frame_:=f.translated_local(R*q[0])
		span(frame_,q[1],q[2],w,q[4],q[5],q[6],hole if i==9 else [])
		if i==2:continue
		for side:int in [-1,1]:
			var x:float=q[0]+side*w*.5
			handrail(Vector3(x,q[4],q[1]),Vector3(x,q[5],q[2]))
			if i==4 or i==9:
				var entry:=.97 if i==4 else .92
				handrail(Vector3(side*entry,q[4],q[1]),Vector3(x,q[4],q[1]))
				handrail(Vector3(x,q[5],q[2]),Vector3(side*(.92 if i==4 else .905),q[5],q[2]))
	# Two short lateral flights under the promenade lamps.
	for side:int in [-1,1]:
		var rot:=f.translated_local(B*5.05).rotated_local(U,-side*PI*.5)
		for p:Array in plan.wings:
			span(rot,-p[0],-p[1],1.78,p[2],p[3],p[4],[])
			for z in [4.16,5.94]:
				handrail(Vector3(p[0]*side,p[2],z),Vector3(p[1]*side,p[3],z))
	collars(hole)
	for b in [[2.515,4.875,11.44,-PI*.5],[1.416,4.875,14.871,PI],[1.19,1.575,31.72,-PI*.5]]:
		seat(f.translated_local(Vector3(b[0],b[1],b[2])).rotated_local(U,b[3]))
	bin_mesh(f.translated_local(Vector3(2.435,4.875,13.139)))
	bin_mesh(f.translated_local(Vector3(1.187,1.575,29.845)))
	for p in [[-2.95,7.68,4.166,1],[.967,6.69,5.939,-1],[3.031,4.875,10.367,-1],
			[-1.79,4.875,15.241,1],[.943,3.225,20.441,-1],[-.918,1.575,24.623,1],
			[1.628,1.575,30.491,-1],[-.905,3.39,37.57,1]]:
		lamp(f.translated_local(Vector3(p[0],p[1],p[2])),p[3])
	source(f.translated_local(Vector3(-1.672,4.875,11.959)).rotated_local(U,PI*.5))
	stream()

func span(tr:Transform3D, v0:float, v1:float, width:float, y0:float, y1:float, steps:int, hole:Array) -> void:
	var n:=maxi(1,steps)
	var pitch:=(v1-v0)/n
	var count:=2 if steps else maxi(3,roundi(pitch/.142))
	var strip:=pitch/count
	var holes:=not hole.is_empty()
	for i in n:
		var v:=v0+(i+.5)*pitch
		var h:=lerpf(y0,y1,(i+.5)/n)
		# Scalloped cutout above two live trunks has its own rail, never a
		# transparent collision surface over the gap.
		if holes:
			deck_around_trees(tr,v0,v1,width,h,hole)
		else:
			t.add_deck(tr.translated_local(B*v),width+.008,pitch+.01,h)
		for j in count:
			var z:=v-pitch*.5+(j+.5)*strip
			if holes and absf(z-hole[1])<hole[3]*.5+.05:
				var middle:float=hole[0]+.48
				var left:float=middle-hole[2]*.5
				var right:float=middle+hole[2]*.5
				board(tr,-width*.5,left,h,z,strip)
				board(tr,right,width*.5,h,z,strip)
			else:board(tr,-width*.5,width*.5,h,z,strip)
		if steps:
			part(tr,Vector3(0,h-.091,v-pitch*.5+.013),width-.088,.144,.037,EDGE,"larch")
			part(tr,Vector3(0,h-.063,v+pitch*.5-.024),width-.126,.039,.037,FRAME,"steel")
	for side:int in [-1,1]:
		var x:=(width*.5-.057)*side
		member(tr*Vector3(x,y0-.159,v0),tr*Vector3(x,y1-.159,v1),.101,.185,FRAME)
		var bays:=maxi(1,ceili((v1-v0)/2.13))
		for j in bays+1:
			var k:=float(j)/bays
			var p:=tr*Vector3(x,lerpf(y0,y1,k)-.133,lerpf(v0,v1,k))
			var ground:=t.gy(p.x,p.z)
			if p.y-ground.y<.048:continue
			part(Transform3D(Basis.IDENTITY,ground-U*.176),Vector3.ZERO,.223,.318,.223,MOSS,"stone")
			part(tr,Vector3(x,ground.y+.09,lerpf(v0,v1,k)),.071,maxf(.07,p.y-ground.y-.04),.073,STEEL,"steel")
			if side==1:member(p,tr*Vector3(-x,p.y,lerpf(v0,v1,k)),.069,.081,FRAME)
			if j and p.y-ground.y>.774:
				member(ground+U*.1,p-tr.basis.z*.701-U*.041,.052,.054,STEEL)
	if width>2.91:
		member(tr*Vector3(0,y0-.114,v0),tr*Vector3(0,y1-.114,v1),.073,.148,FRAME)

func deck_around_trees(tr:Transform3D, v0:float, v1:float, w:float, h:float,hole:Array) -> void:
	var a:float=hole[1]-hole[3]*.5
	var b:float=hole[1]+hole[3]*.5
	var left:float=hole[0]+.48-hole[2]*.5
	var right:float=hole[0]+.48+hole[2]*.5
	for q in [[-w*.5,w*.5,v0,a],[-w*.5,w*.5,b,v1],[-w*.5,left,a,b],[right,w*.5,a,b]]:
		t.add_deck(tr.translated_local(Vector3((q[0]+q[1])*.5,0,(q[2]+q[3])*.5)),q[1]-q[0]+.01,q[3]-q[2]+.01,h)

func board(tr:Transform3D, a:float,b:float,h:float,v:float,pitch:float) -> void:
	if t.restoring or b-a<.025:return
	var colour:=TIMBER.lerp(Color("daab88"),rng.randf_range(.0,.48)).lerp(EDGE,rng.randf_range(.0,.343))
	var w:=b-a
	part(tr,Vector3(.5*(a+b),h-.048,v),w,.048,pitch-.0058,colour,"larch")
	if w<=.22:return
	for x in [a+.069,b-.069]:
		var p:=tr*Vector3(x,h-.0021,v-.018)
		rod(p,p+U*.0035,.0067,Color("766965"),"steel",6)

func member(a:Vector3,b:Vector3,w:float,h:float,col:Color,material:="steel") -> void:
	if t.restoring:return
	var right:=a.direction_to(b)
	var out:=right.cross(U).normalized()
	var y:=out.cross(right)
	if out.length_squared()<.001:return
	t.box(material,Transform3D(Basis(right,y,out),(a+b)*.5-y*h*.5),Vector3(a.distance_to(b)+.006,h,w),col,true)

func handrail(a:Vector3, b:Vector3) -> void:
	if a.distance_to(b)<.04:return
	var p:=f*a
	var q:=f*b
	t.rail(Vector2(p.x,p.z),Vector2(q.x,q.z))
	if t.restoring:return
	var n:=maxi(1,roundi(Vector2(b.x-a.x,b.z-a.z).length()/.148))
	var bays:=maxi(1,ceili(n/10.))
	member(p+U*.102,q+U*.102,.036,.046,FRAME,"enamel")
	member(p+U*.977,q+U*.977,.059,.045,STEEL,"enamel")
	member(p+U*1.022,q+U*1.022,.088,.048,TIMBER,"larch")
	for i in n+1:
		var loc:=a.lerp(b,float(i)/n)
		var key:=Vector3i((loc*100.).round())
		if joints.has(key):continue
		joints[key]=true
		var heavy:=i==0 or i==n or (i*bays)%n<bays
		var thick:=.047 if heavy else .021
		part(f,loc-U*(.104 if heavy else -.084),thick,1.082 if heavy else .892,thick,STEEL,"enamel")
		if heavy:part(f,loc+U*.048,.077,.016,.078,FRAME,"steel")

func collars(hole:Array) -> void:
	var nodes:=PackedVector3Array()
	var p:=Vector3(hole[0],1.575,hole[1])
	# Rounded railing clears the two central trunks.
	for i:int in [-1,1]:
		for j in 9:
			var theta:=PI*j/8
			nodes.append(p+Vector3(i*cos(theta)*.733,0,i*(.91+.646*sin(theta))))
	for i in nodes.size():
		handrail(nodes[i],nodes[(i+1)%nodes.size()])

func seat(tr:Transform3D) -> void:
	t.d.benches.append({name="У родника",x=tr.origin.x,z=tr.origin.z,dx=tr.basis.z.x,dz=tr.basis.z.z,view=0,custom=true})
	for i in 6:
		part(tr,Vector3(0,.419,.197-.085*i),1.82,.044,.077,Color("d79f6a"),"larch")
	for i in 5:
		var frame_:=tr.translated_local(Vector3(0,.516+.092*i,-.229-.016*i)).rotated_local(R,-.172)
		part(frame_,Vector3.ZERO,1.825,.086,.038,TIMBER,"larch")
	for s:int in [-1,1]:
		var stance:=tr.translated_local(R*s*.755)
		var loop:=PackedVector3Array()
		for q:Vector2 in [Vector2(-.191,.012),Vector2(-.236,.05),Vector2(-.208,.327),
				Vector2(-.169,.379),Vector2(.167,.379),Vector2(.218,.316),Vector2(.162,.041),Vector2(.216,.014)]:
			loop.append(stance*Vector3(0,q.y,q.x))
		pipe(loop,.026,STEEL,"enamel",9)
		rod(stance*Vector3(0,.347,-.182),stance*Vector3(0,.948,-.332),.022,STEEL)
		part(stance,Vector3(0,0,0),.087,.018,.481,STEEL,"steel")
		var arm:=PackedVector3Array()
		for i in 11:
			var a:=PI*i/10.
			arm.append(stance*Vector3(0,.426+.218*sin(a),-.02+.236*cos(a)))
		pipe(arm,.021,FRAME,"enamel",9)
		for y in [.547,.85]:
			rod(stance*Vector3(0,y,-.211-.173*(y-.52)),stance*Vector3(0,y,-.196-.173*(y-.52)),.01,ZINC,"steel")

func bin_mesh(tr:Transform3D) -> void:
	rod(tr.origin,tr.origin+U*.732,.201,FRAME,"steel",20)
	for i in 16:
		var rim:=tr.rotated_local(U,i*TAU/16.)
		part(rim,B*.213+U*.067,.071,.603,.024,TIMBER,"larch")
		for height in [.126,.615]:
			rod(rim*Vector3(0,height,.215),rim*Vector3(0,height,.23),.007,ZINC,"steel",6)
	for h in [.051,.688,.74]:ring(tr.origin+U*h,U,.218,.019,STEEL,"steel")
	rod(tr.origin+U*.729,tr.origin+U*.735,.169,Color("151214"),"paint",20)
	obstacle(tr.origin,.243,8)

func lamp(tr:Transform3D,side:int) -> void:
	var p:=tr.origin
	rod(p-U*.12,p+U*.184,.098,FRAME,"steel",10,.076)
	rod(p+U*.174,p+U*3.546,.047,STEEL,"enamel",12,.036)
	ball(p+U*3.58,Vector3.ONE*.064,FRAME,"enamel",9)
	var arm:=PackedVector3Array()
	for i in 23:
		var a:=PI*i/22.
		arm.append(tr*Vector3(.302*side*(1.-cos(a)),3.105+.369*sin(a),0))
	pipe(arm,.023,STEEL,"enamel",8)
	for s:int in [1,-1]:
		var filigree:=PackedVector3Array()
		for i in 28:
			var a:=TAU*i/32.
			var r:=.165-.101*i/28.
			filigree.append(tr*Vector3((.211+s*r*cos(a))*side,3.203+.059*s+r*sin(a),0))
		pipe(filigree,.011,FRAME,"enamel",6)
	var lantern:=tr.translated_local(Vector3(.604*side,2.822,0))
	lathe(lantern,PackedVector2Array([Vector2(.305,.031),Vector2(.31,.057),Vector2(.264,.077),
		Vector2(.19,.109),Vector2(.127,.158),Vector2(.101,.245),Vector2(.104,.273),
		Vector2(.053,.277),Vector2(.056,.319),Vector2(.022,.324)]),STEEL,"enamel",18)
	ball(lantern.origin+U*.051,Vector3(.194,.139,.194),CHALK,"lamp",13)
	ring(lantern.origin+U*.018,U,.229,.011,FRAME,"steel")
	t.small_lamp(lantern.origin-U*.136,.186)
	obstacle(p,.063,7)

func source(tr:Transform3D) -> void:
	# The older account describes a spout. The carved name, coping and bowl
	# are an interpretation of the obscured side of the upper landing.
	var shale:=Color("969083")
	part(tr,Vector3(0,0,.183),1.31,1.311,.331,shale,"stone")
	part(tr,Vector3(0,1.293,.186),1.401,.092,.441,Color("c4baaa"),"stone")
	part(tr,Vector3(0,.989,.358),1.183,.214,.048,STEEL,"enamel")
	letters("ПРОХЛАДНЫЙ",tr.translated_local(Vector3(0,1.099,.39)),1.035,.119,CHALK,.009)
	var axis:=tr.basis.z
	var tap:=tr*Vector3(0,.883,.336)
	rod(tap,tap+axis*.107,.089,ZINC,"steel",20)
	rod(tap+axis*.097,tap+axis*.32,.043,ZINC,"steel",18,.035)
	ring(tap+axis*.312,axis,.037,.006,CHALK,"steel",20)
	rod(tap+axis*.312,tap+axis*.327,.029,FRAME,"paint",12)
	var sink:=tr.translated_local(B*.819)
	part(sink,Vector3(0,.003,0),1.46,.262,.812,MOSS,"stone")
	for side:int in [-1,1]:
		part(sink,Vector3(.676*side,.224,0),.121,.158,.824,shale,"stone")
		part(sink,Vector3(0,.224,.36*side),1.241,.158,.097,shale,"stone")
		part(sink,Vector3(.667*side,.384,0),.127,.024,.826,Color("bfb4a0"),"stone")
		part(sink,Vector3(0,.384,.36*side),1.215,.024,.103,Color("bfb4a0"),"stone")
	rect(tr.translated_local(B*.617),1.477,1.239)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/spring.gdshader")
	mat.set_shader_parameter("ripples",t.world.tex.noise_n)
	var pool:=PlaneMesh.new()
	pool.size=Vector2(1.259,.663)
	var liquid:=t.put(pool,sink.translated_local(U*.312),mat)
	liquid.visibility_range_end=108.
	liquid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		preload("res://game/jet.gd").add(t,tap+axis*.328,sink.origin+U*.307,.022,Color("c4d2dd"),false,.025 if i==0 else .031,83)
	for i in 5:
		var spot:=sink.origin+U*.321
		var splash:=Vector3(.076*cos(i*TAU/5.),0,.077*sin(i*TAU/5.))
		preload("res://game/jet.gd").add(t,spot,spot+splash,.022,CHALK,false,.031,11)

func stream() -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/rill.gdshader")
	mat.set_shader_parameter("ripples",t.world.tex.noise_n)
	t.world.feed(mat)
	t.mats.rill=mat
	if t.restoring:return
	# Shallow water slides beneath the deck. Both ends run into the earth
	# under shrubs and boulders, well before the height field blends out.
	var last:=Vector3.ZERO
	for i in 109:
		var u:=(i-54)*.251
		var v:=26.32-.072*u+.53*sin(.29*u)
		var point:=f*Vector3(u,.494-.008*u,v)
		var right:=f.basis.z*2.365
		if i:
			t.quad("rill",last+right,point+right,point-right,last-right,CHALK,Rect2(u-.251,-2.365,.251,4.73))
		last=point
		for side:int in [-1,1]:
			if rng.randf()<.23:continue
			var r:=rng.randf_range(.073,.34)
			var pos:=point+f.basis.z*side*rng.randf_range(.685,1.779)
			var g:=t.gy(pos.x,pos.z)
			if absf(g.y-point.y)>.491:continue
			var tint:=Color("867c67").lerp(Color("55534a"),rng.randf())
			ball(g,Vector3(r*1.12,r*.68,r*.84),tint,"stone",7,Basis(U,rng.randf_range(-PI,PI)))
