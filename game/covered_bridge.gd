extends "res://game/commercial.gd"
## Covered crossings over Chaikovskogo at the tennis centre and at no. 20a.
const NORTH:=Vector2(51.806,1505.27)
const SOUTH:=Vector2(65.629,1527.844)
const HALF:=1.736
const LEVEL:=29.421
const BEAM:=Color("387990")
const RAIL:=Color("b8d5d7")
const BEIGE:=Color("b9aea0")
const COLUMN:=Color("738286")
const AQUA:=Color("317ba2")

## The bridge at Chaikovskogo has pale steel, concrete piers and turquoise
## sheets on the panoramas of May 2025, the other one is blue.
var beam:=BEAM
var aqua:=AQUA
var pillar:=COLUMN
var skin:="blue_glass"

func build()->void:
	materials(373930205)
	var roof:=ShaderMaterial.new()
	roof.shader=preload("res://game/sh/polycarbonate.gdshader")
	t.mats.blue_glass=roof
	var teal:=roof.duplicate() as ShaderMaterial
	teal.set_shader_parameter("body",Vector3(.0,.29,.36))
	teal.set_shader_parameter("solid",.86)
	t.mats.teal_glass=teal
	_crossing(NORTH,SOUTH,LEVEL,22.53,17.715,36,42,true)
	# Footbridge 61412473, flights 968154960 and 968154962. The slope
	# of the avenue puts the second deck 38.94 m above the first.
	beam=Color("c4cccb")
	aqua=Color("2d9fa3")
	pillar=Color("aaa59b")
	skin="teal_glass"
	_crossing(Vector2(-662.71,2009.73),Vector2(-646.55,2032.50),68.36,22.54,22.69,39,39,false)

func _crossing(a0:Vector2,b0:Vector2,deck_y:float,n_length:float,s_length:float,
		n_steps:int,s_steps:int,city_sign:bool)->void:
	var dir:=a0.direction_to(b0)
	var start:=Transform3D(Basis(U,atan2(dir.x,dir.y)),Vector3(a0.x,deck_y,a0.y))
	var span:=a0.distance_to(b0)
	var centre:=pos(start,0,0,span*.5)
	part(centre,-U*.291,HALF*2.,.291,span+HALF*2.,BEIGE,"stone")
	t.add_deck(centre,2*HALF,span+2*HALF,deck_y,true)
	var a:=pos(start,0,0,-HALF)
	var b:=pos(start,0,0,span+HALF)
	var length_:=span+HALF*2
	for s:int in [-1,1]:
		var girder:=pos(centre,1.306*s,-.963,.0)
		part(girder,Vector3.ZERO,.285,.733,length_,beam,"metal")
		for y in [-.991,-.319]:
			part(girder,U*(.963+y),.382,.072,length_+.048,RAIL,"steel")
		var x:float=(HALF-.061)*s
		var left:=pos(a,x,0,2.*HALF if s<0 else .0)
		var right:=pos(b,x,0,-2.*HALF if s<0 else .0)
		wall(left.origin,right.origin,start.basis.x*s)
		for y in [-.594,-.118]:
			part(centre,Vector3(x,y,0),.104,.222,length_+.011,aqua,"enamel")
	var north:=pos(start,0,0,0,-PI*.5)
	var south:=pos(start,0,0,span,-PI*.5)
	for frame:Transform3D in [a,b]:
		var sign_:=1. if frame==b else -1.
		wall(frame*Vector3(-HALF+.062,.0,.0),frame*Vector3(HALF-.062,.0,.0),frame.basis.z*sign_)
		var previous:=Vector3.ZERO
		for i in 11:
			var h:=rib(frame,i)
			if i:
				var p:=frame*Vector3(-HALF+2*HALF*(i-1)/10.,2.211,0)
				var q:=frame*Vector3(-HALF+2*HALF*i/10.,2.211,0)
				t.quad(skin,p,q,h,previous,aqua,Rect2(i*.346,.0,.346,.715))
			previous=h
	cover(a,b,13)
	for side:int in [-1,1]:
		var f:=north if side<0 else south
		column(f,.0)
		stairs(f,n_length if side<0 else s_length,n_steps if side<0 else s_steps)
	if not city_sign:return
	# Mint bridge rail and a continuous band of aluminium across the road.
	var sign_board:=pos(centre,1.777,-.575,0,PI*.5)
	for s:int in [-1,1]:
		var q:=sign_board if s>0 else pos(centre,-1.777,-.575,0,-PI*.5)
		part(q,Vector3.ZERO,13.553,.941,.064,Color("d8e0de"),"enamel")
		for z in [.0,.896]:
			part(q,Vector3(.0,z,.041),13.573,.042,.024,Color("377e79"),"enamel")
		letters("Л Е Н И Н О Г О Р С К",pos(q,.0,.473,.071),8.396,.518,Color("296274"),.036)
		for j in 3:
			part(q,Vector3(5.647,.198*(1+j),.051),1.113,.169,.035,[Color("188352"),FRAME,Color("bd3933")][j],"enamel")

func city_blue()->bool:
	return skin=="blue_glass"

func column(f:Transform3D,z:float)->void:
	var top:=f*Vector3(0,-.537,z)
	var bottom:=t.gy(top.x,top.z)
	var h:=top.y-bottom.y
	if h<1.173:return
	var p:=Transform3D(f.basis,bottom)
	for s:int in [-1,1]:
		var v:=pos(p,s*.876,0,.0)
		part(v,-U*.547,.382,h+.513,.437,pillar,"metal" if city_blue() else "stone")
		part(v,-U*.724,.743,1.129,.754,Color("8b8582"),"stone")
		part(v,U*.387,.57,.082,.642,ALU,"steel")
		# Only the lower path is obstructed by columns.
		var a:=Town.v2(v.origin-v.basis.z*.247)
		var b:=Town.v2(v.origin+v.basis.z*.247)
		for d in [-.218,.218]:
			var x:Vector2=Town.v2(v.basis.x)*d
			t.rail(a+x,b+x,-INF,top.y-.31)
	part(p,U*(h-.469),3.431,.409,.697,RAIL,"steel")
	if h>3.324 and city_blue():
		for s in [-1,1]:
			var p1:=p*Vector3(s*.864,1.084,0)
			var p2:=p*Vector3(-s*.864,h-.324,0)
			rod(p1,p2,.074,beam,"steel",7)

func stairs(f:Transform3D,length_:float,count:int)->void:
	var base:=f*Vector3(0,0,length_)
	var low:=t.world.ground(base.x,base.z)+.037
	var deck_y:=f.origin.y
	var rise:=(deck_y-low)/count
	var depth:=(length_-HALF-3.348)/count
	var z:=HALF
	var level:=deck_y
	var clearance:=false
	for course in 3:
		var start:=pos(f,0,level-deck_y,z)
		var n:=count/3
		# The floor of each straight flight is a series of discrete risers,
		# while the roof and the side panels slope continuously.
		for j in n:
			var q:=pos(f,0,level-deck_y,z+depth*.5)
			part(q,-U*(rise+.196),HALF*2,rise+.163,depth+.003,pillar,"steel")
			part(q,-U*.042,HALF*2-.031,.043,depth+.021,BEIGE,"stone")
			part(q,Vector3(.0,.0,depth*.414),3.1,.008,.032,SLATE,"steel")
			t.add_deck(q,HALF*2.,depth+.022,level+.003,true)
			if not clearance and level-t.world.ground(q.origin.x,q.origin.z)<3.15:
				t.rail(Town.v2(q.origin-q.basis.x*HALF),Town.v2(q.origin+q.basis.x*HALF),-INF,level-1.144)
				clearance=true
			z+=depth
			level-=rise
		var end_:=pos(f,0,level-deck_y,z)
		link(start,end_,3)
		if course==2:break
		var rest:=pos(end_,0,0,.837)
		part(rest,-U*.357,HALF*2,.358,1.698,BEIGE,"stone")
		t.add_deck(rest,HALF*2,1.712,level,true)
		link(end_,pos(end_,0,.0,1.674),1)
		column(rest,.0)
		z+=1.674

func link(a:Transform3D,b:Transform3D,n:int)->void:
	cover(a,b,n)
	for side:int in [-1,1]:
		var x:=a.basis.x*side*(HALF-.059)
		wall(a.origin+x,b.origin+x,a.basis.x*side)
		var u:=a.origin+x*.769-U*.417
		var v:=b.origin+x*.769-U*.417
		rod(u,v,.138,RAIL,"steel",7)
		rod(u-U*.056,v-U*.056,.158,ALU,"steel",7)

func wall(a:Vector3,b:Vector3,normal:Vector3)->void:
	var n:=maxi(1,ceili(a.distance_to(b)/1.813))
	var last:=a
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		rod(p-U*.192,p+U*2.238,.057,beam,"steel",8)
		if i:
			var delta:=normal*.024
			var w:=last.distance_to(p)
			t.quad(skin,last+delta,p+delta,p+delta+U*2.245,last+delta+U*2.245,aqua,Rect2(.0,.0,w,2.246))
			for j in 6:
				var k:=last.lerp(p,(j+.5)/6.)-normal*.084
				rod(k+U*.178,k+U*.981,.018,RAIL,"steel",6)
			t.rail(Town.v2(last),Town.v2(p),minf(last.y,p.y)-3.527)
		last=p
	for h in [.024,.176,1.041,2.19]:
		var offset:Vector3=U*h-normal*(.111 if h<1.112 else .01)
		rod(a+offset,b+offset,.038 if h<2. else .054,RAIL,"steel",8)

func rib(f:Transform3D,i:int)->Vector3:
	var d:=.2*i-1.
	return f*Vector3(HALF*d,3.054-.832*d*d,.0)

func cover(a:Transform3D,b:Transform3D,n:int)->void:
	var prev:=a
	for i in n+1:
		var q:=Transform3D(a.basis,a.origin.lerp(b.origin,float(i)/n))
		for j in 10:
			var x:=rib(q,j)
			var y:=rib(q,j+1)
			rod(x,y,.052,RAIL,"steel",8)
			if i>0:
				t.quad(skin,rib(prev,j),x,y,rib(prev,j+1),aqua,Rect2(.0,.0,prev.origin.distance_to(q.origin),.426))
				if j in [2,5,8]:rod(rib(prev,j),x,.042,beam,"steel",7)
		if i%2==1:
			var m:=q.translated_local(U*2.745)
			part(m,Vector3.ZERO,1.176,.068,.174,beam,"enamel")
			part(m,-U*.033,1.061,.042,.136,CHALK,"lamp")
			t.small_lamp(m.origin-U*.391,.214)
		prev=q
