extends "res://game/commercial.gd"
## Street furniture on the two western approaches, measured separately
## from the spring and the larger jumping structures on the hillside.
const SILVER:=Color("969fa3")
const OXIDE:=Color("613b2b")
const TURQUOISE:=Color("207765")
const SPRING:=Vector3(-618.70,0,-234.49)
const ORIENT:=1.908796327
var site:=Transform3D(Basis(U,ORIENT),SPRING)
var panels:=[]

func build() -> void:
	lay_by()
	noticeboards()
	lighting()
	kiosk()
	side_fence()
	meadow()
	t.many(t.shape(_panel),panels,[],95.)

func _ground(u:float,v:float) -> Vector3:
	var p:=site*Vector3(u,0,v)
	return t.gy(p.x,p.z)

func _axis(p:Vector3,q:Vector3) -> Transform3D:
	var along:=p.direction_to(q)
	var normal:=along.cross(U).normalized()
	return Transform3D(Basis(along,normal.cross(along),normal),(p+q)*.5)

func _edge(u:float) -> float:
	return -13.477-.026*u

func lay_by() -> void:
	# Sawn kerb blocks, traditionally picked out in black and white.
	# Two openings line up with the paths across the planted strip.
	for pair in [[-38.437,-25.529],[-23.09,2.25],[5.245,10.73]]:
		var width:float=pair[1]-pair[0]
		var count:=roundi(width/1.056)
		for j in count:
			var u:float=pair[0]+width*j/count
			var x:float=pair[0]+width*(j+1)/count
			var p:=_ground(u,_edge(u))
			var q:=_ground(x,_edge(x))
			var paint:=Color("484341") if j%2==0 else CREAM
			part(_axis(p,q),-U*.116,p.distance_to(q)-.007,.245,.144,paint,"stone")
		# Low galvanised fence, one loop between each pair of uprights.
		count=roundi(width/2.488)
		for j in count:
			var u:float=pair[0]+width*j/count
			var x:float=pair[0]+width*(j+1)/count
			var p:=_ground(u,_edge(u)+.131)
			var q:=_ground(x,_edge(x)+.131)
			var f:=_axis(p,q)
			panels.append(f.scaled_local(Vector3(p.distance_to(q)/2.462,1.,1.)))
			t.rail(Town.v2(p),Town.v2(q))
			rod(p-U*.192,p+U*.83,.028,SILVER,"steel",7)
			if j+1==count:rod(q-U*.192,q+U*.83,.028,SILVER,"steel",7)
	for u:float in [-38.437,10.73]:
		for i in 6:
			var p:=_ground(u,_edge(u)-i*1.029)
			var q:=_ground(u,_edge(u)-(i+1)*1.029)
			var paint:=Color("464240") if i%2==0 else CREAM
			part(_axis(p,q),-U*.106,p.distance_to(q)-.007,.213,.147,paint,"stone")

func _panel() -> void:
	var f:=Transform3D.IDENTITY
	for h in [.203,.68]:
		part(f,U*h,2.462,.022,.021,SILVER,"steel")
	for i in 8:
		var x:=(i-3.5)*.303
		var line:=PackedVector3Array()
		line.append(Vector3(x-.141,.173,0))
		for j in 9:
			var phi:=PI*j/8.
			line.append(Vector3(x-.141*cos(phi),.54+.231*sin(phi),0))
		line.append(Vector3(x+.141,.173,0))
		pipe(line,.011,SILVER,"steel",5)

func noticeboards() -> void:
	# Two small roadside boards. The type in the street photo is below
	# readable resolution. Use the blue and green fields without inventing
	# instructions or attributing a message to the local authorities.
	for side:int in [-1,1]:
		var f:=Transform3D(Basis(U,ORIENT-PI*.5-.035*side),_ground(11.947,-16.837+1.619*side))
		var w:=1.873 if side<0 else 1.21
		for i:float in [-1.,1.]:
			part(f,Vector3(w*.37*i,-.248,0),.067,2.733,.067,ALU,"steel")
		part(f,U*1.171,w,1.278,.084,SILVER,"steel")
		part(f,Vector3(0,1.205,.045),w-.063,1.209,.011,FRAME,"enamel")
		var base:=Color("497f86") if side>0 else Color("4c727c")
		part(f,Vector3(0,2.252,.057),w-.064,.165,.009,base,"enamel")
		if side<0:
			part(f,Vector3(w*.167,1.319,.058),w*.525,.736,.009,Color("bdd9d9"),"paint")
			for i in 10:
				var p:=f*Vector3(w*.179-.236*sin(.868*i),1.357+.069*i,.077)
				var q:=f*Vector3(w*.179-.236*sin(.868*(i+1)),1.357+.069*(i+1),.077)
				rod(p,q,.017,base,"enamel",5)
		else:
			var m:=f*Vector3(.0,1.801,.074)
			ring(m,f.basis.z,.241,.016,base,"enamel",23,5)
			ball(m,Vector3(.153,.162,.016),Color("6298b1"),"enamel",13,f.basis)
			rod(m,m+U*.224,.145,Color("6298b1"),"enamel",10,.006)
		rect(f,w,.124)

func lighting() -> void:
	var foot:=_ground(-10.329,-18.462)
	var head:=foot+U*6.92
	rod(foot-U*.32,head,.088,Color("ae754a"),"steel",9,.051)
	rod(foot-U*.061,foot+U*.119,.112,OXIDE,"steel",10,.096)
	rod(head-U*.203,head,.069,SILVER,"steel",9)
	obstacle(foot,.092,8)
	# The single wire is confined to the public lighting along Lyzhnaya.
	# It only attaches to poles actually present in this build's lamp list.
	for lamp in t.d.lamps:
		if not lamp[3]:continue
		var pt:=Vector2(lamp[0],lamp[1])
		if minf(pt.distance_to(Vector2(-648.43,-253.56)),pt.distance_to(Vector2(-618.21,-176.94)))>2.26:continue
		var top:=t.gy(pt.x,pt.y)+U*6.751
		var wire:=PackedVector3Array()
		for i in 19:
			var k:=i/18.
			wire.append(head.lerp(top,k)-U*(.101+.36*sin(k*PI)))
		pipe(wire,.009,CORE_SHADE,"enamel",5)

const CORE_SHADE:=Color("272329")

func kiosk() -> void:
	# Turquoise iron equipment store with a short blue awning and a
	# rack of red fire buckets on the side. The front faces the trail.
	var f:=Transform3D(Basis(U,-1.387),t.gy(-528.86,-122.312))
	part(f,-U*.284,2.793,.448,3.586,Color("665753"),"stone")
	part(f,U*.118,2.865,2.296,3.697,TURQUOISE,"steel_wall")
	rect(f,2.847,3.67)
	for side:float in [-1.,1.]:
		var p:=f*Vector3(side*1.427,2.356,1.849)
		var q:=f*Vector3(.0,2.751,1.849)
		var r:=f*Vector3(-side*1.427,2.356,1.849)
		var m:=Vector3(.0,.0,3.697)*side
		var offset:=f.basis*m
		if side<0:t.quad("steel_wall",p,r,q,q,TURQUOISE,Rect2(0,0,2.86,.365))
		else:t.quad("steel_wall",p-offset,r-offset,q-offset,q-offset,TURQUOISE,Rect2(0,0,2.86,.365))
		var roof:=pos(f,side*.782,2.543,.0).rotated_local(B,-side*.258)
		part(roof,Vector3.ZERO,1.663,.049,4.031,Color("45739a"),"metal")
		for i in 12:
			part(roof,Vector3(.142*(i-5.5),.041,0),.039,.028,4.036,Color("4a7c9f"),"steel")
		var post:=Vector3(side*1.39,.041,1.847)
		part(f,post,.092,2.389,.095,Color("366450"),"steel")
	var front:=pos(f,.0,.0,1.863)
	part(front,U*.105,1.231,2.106,.037,Color("155547"),"steel")
	for x in [-.568,.568]:
		part(front,Vector3(x,.117,.037),.049,2.151,.064,PINE,"enamel")
	part(front,Vector3(.487,.87,.084),.036,.227,.052,ZINC,"steel")
	var awning:=front.translated_local(Vector3(.0,2.367,.542)).rotated_local(R,.127)
	part(awning,Vector3.ZERO,2.301,.067,1.118,Color("527fa8"),"metal")
	for i in 16:
		part(awning,Vector3((i-7.5)*.141,.053,.0),.038,.041,1.139,Color("658ab4"),"steel")
	for side:float in [-1.,1.]:
		var p:=front*Vector3(.917*side,1.829,.0)
		rod(p,p+f.basis.z*.758+U*.448,.024,PINE,"steel",7)
	# Red triangular buckets and the sand chest.
	var rack:=pos(f,1.468,0,.108,PI*.5)
	for x in [-.757,.757]:
		part(rack,Vector3(x,.694,.0),.052,1.124,.049,BURGUNDY,"enamel")
	for y in [.871,1.687]:
		part(rack,U*y,1.567,.043,.041,BURGUNDY,"enamel")
	for i in 3:
		var p:=rack*Vector3((i-1)*.434,1.016,.179)
		rod(p,p+U*.418,.033,Color("b44132"),"enamel",14,.175)
		ring(p+U*.449,rack.basis.z,.157,.012,ALU,"steel",16,5)
		rod(p+U*.426,p+U*.438,.166,Color("5c2420"),"paint",14)
	var chest:=pos(rack,-.271,.0,.608)
	part(chest,-U*.124,.979,.826,.621,Color("aa3528"),"metal")
	part(chest,U*.675,1.07,.062,.705,Color("c13b34"),"enamel")
	rect(chest,1.03,.72)

func meadow() -> void:
	# The low rail by the meadow ends before each diagonal path.
	for stretch in [[-550.72,-40.38,-535.12,-38.99],[-533.88,-38.909,-516.75,-37.22]]:
		var p:=t.gy(stretch[0],stretch[1])
		var q:=t.gy(stretch[2],stretch[3])
		var count:=ceili(p.distance_to(q)/2.98)
		for j in count:
			var x:=p.lerp(q,float(j)/count)
			var y:=p.lerp(q,float(j+1)/count)
			x=t.gy(x.x,x.z)
			y=t.gy(y.x,y.z)
			rod(x-U*.146,x+U*.648,.023,OXIDE,"steel",7)
			rod(x+U*.519,y+U*.519,.016,Color("57453b"),"steel",6)
			if j+1==count:rod(y-U*.146,y+U*.648,.023,OXIDE,"steel",7)
			t.rail(Town.v2(x),Town.v2(y))

func side_fence() -> void:
	# Enclosure along the worn outside track. Its lower edge contains
	# short gaps, the upper strip is chalky with a dark iron rail.
	var pts:=[Vector2(-551.81,-117.13),Vector2(-550.335,-115.11),
			Vector2(-544.715,-112.173),Vector2(-541.494,-104.042),
			Vector2(-537.335,-97.134),Vector2(-534.633,-92.033)]
	for i in pts.size()-1:
		var a:Vector2=pts[i]
		var b:Vector2=pts[i+1]
		var n:=ceili(a.distance_to(b)/2.819)
		for j in n:
			var u:=a.lerp(b,float(j)/n)
			var v:=a.lerp(b,float(j+1)/n)
			var p:=t.gy(u.x,u.y)
			var q:=t.gy(v.x,v.y)
			var span:=p.distance_to(q)
			var f:=_axis(p,q)
			var tint:=Color("adaca0").lightened(.072*sin(i*.713+j))
			part(f,U*.118,span-.021,1.483,.061,tint,"steel_wall")
			for h:float in [.229,1.412]:
				part(f,U*h,span+.007,.044,.118,OXIDE,"steel")
			rod(p-U*.415,p+U*1.749,.042,OXIDE,"steel",7)
			if i==pts.size()-2 and j==n-1:
				rod(q-U*.415,q+U*1.749,.042,OXIDE,"steel",7)
			t.rail(u,v)
	# Grey metering box immediately to the left of the blue awning.
	var p:=t.gy(-529.395,-125.517)
	var box_f:=Transform3D(Basis(U,-1.462),p)
	part(box_f,-U*.388,.151,6.287,.144,Color("69635a"),"wood")
	part(box_f,Vector3(.0,.99,.241),.757,1.03,.389,Color("aba79d"),"steel")
	part(box_f,Vector3(.0,1.033,.451),.712,.943,.037,Color("c2baaf"),"steel")
	part(box_f,Vector3(.28,1.338,.482),.031,.109,.042,CORE_SHADE,"metal")
	for j in 4:
		part(box_f,Vector3(-.119,1.213+.063*j,.478),.309,.018,.021,SILVER,"steel")
	rod(p+U*4.44,t.gy(-528.484,-127.545),.044,OXIDE,"steel",7)
	rod(p+U*5.58,p+U*5.58+box_f.basis.x*.39,.024,SILVER,"steel",6)
	obstacle(p,.277,7)
	var lead:=[p+U*5.721,p+U*4.791,p+U*3.018,p+U*2.186+box_f.basis.z*.213]
	pipe(lead,.019,CORE_SHADE,"paint",6)
	var mast:=t.gy(-551.029,-45.983)
	rod(mast-U*.459,mast+U*7.58,.116,Color("aaa89b"),"stone",9,.079)
	rod(mast+U*6.549,t.gy(-552.991,-45.781)-U*.093,.091,Color("b8b2a1"),"stone",9)
	obstacle(mast,.143,8)
	t.rail(Town.v2(mast),Vector2(-552.991,-45.781))
	for y in [6.369,7.034]:
		var axis:=Transform3D(Basis(U,-.164),mast+U*y)
		part(axis,Vector3.ZERO,1.288,.057,.086,CORE_SHADE,"steel")
		for s:int in [-1,1]:
			var end:=axis*Vector3(.517*s,.0,.0)
			rod(end,end+U*.129,.06,Color("435a4e"),"enamel",8)
