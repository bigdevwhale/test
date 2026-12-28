extends "res://game/play_grove.gd"
## Playground among the trees on the hill, and the string of lamps in front of
## the big wheel. It hangs from the lamp by the boarding path (woodland.gd). The layout of the ground is in tools/hill_pad.py. The aerial
## picture gives the place and size of each piece, its kind is an estimate.
const POST := Color("2d3134")

func build() -> void:
	materials(471208)
	playground()
	t.many(t.shape(func()->void:ball(Vector3.ZERO,Vector3.ONE*.038,ORANGE,"enamel",7)),knots,[],52)
	festoon(Vector2(13.52,-205.71),Vector2(11.4,-227.2))

func playground() -> void:
	# Two frames 4 m long on the west side.
	swings(level(203.3,-476.4,.05),false)
	swings(level(203.3,-469.6,.02),true)
	tower(level(212.,-472.,-.17))
	# Pair of long rails, 1.5 m apart and 7.7 m from end to end.
	var rails:=level(217.4,-470.,PI*.5+.28)
	for s:int in [-1,1]:
		for j:int in [-1,1]:
			low_bar(pos(rails,j*1.93,0,.75*s),3.8,.72,STAINLESS if s>0 else ORANGE)
	for row in [[205.3,-463.8,2.9,0],[209.,-463.,3.05,1],[212.2,-462.1,-2.95,2],[216.,-462.,-2.8,2]]:
		exercise(level(row[0],row[1],row[2]),row[3])

func tower(f:Transform3D) -> void:
	# One deck under a white pitched roof with a steel slide towards the south.
	for s:int in [-1,1]:
		for j:int in [-1,1]:
			var p:=Vector3(s*.67,-.12,j*.67)
			part(f,p,.11,3.2,.11,TEAL,"enamel")
			obstacle(f*p,.09,6)
	part(f,U*1.92,1.42,.1,1.42,WOOD,"wood")
	for s:int in [-1,1]:
		part(f,Vector3(s*.69,2.09,0),.045,.69,1.24,RED if s>0 else FLAX,"enamel")
		var slope:=pos(f,0,0,0).translated_local(Vector3(s*.4,3.2,0)).rotated_local(B,-s*.56)
		part(slope,Vector3.ZERO,1.04,.05,1.72,Color("e4e5e0"),"enamel")
	slide(f)
	# Ladder on the north side.
	for s:int in [-1,1]:rod(f*Vector3(s*.31,-.05,-1.42),f*Vector3(s*.31,2.68,-.66),.026,TEAL)
	for i in 6:
		var u:=(i+1)/7.8
		rod(f*Vector3(-.31,2.73*u-.05,-1.42+.76*u),f*Vector3(.31,2.73*u-.05,-1.42+.76*u),.021,STAINLESS,"steel")
	rect(pos(f,0,0,-1.1),.68,.72)

func lamp_post(at:Vector2,away:Vector3) -> Vector3:
	var foot:=t.gy(at.x,at.y)
	var side:=U.cross(away).normalized()
	var f:=Transform3D(Basis(side,U,away),foot)
	part(f,-U*.3,.11,4.31,.11,POST,"enamel")
	var knee:=foot+U*3.97
	var tip:=knee+away*.71+U*.62
	rod(knee,tip,.057,POST,"enamel",4)
	rod(knee+(tip-knee)*.45-U*.061,tip-U*.061,.028,Color("ece4cc"),"lamp",6)
	obstacle(foot,.09,6)
	t.lamp_pos.append(tip-U*.1)
	return knee-U*.07

func festoon(from:Vector2,to:Vector2) -> void:
	# rotRev0: black cable with round milky bulbs, strung between dark posts.
	var span:=to-from
	var away:=Vector3(span.y,0,-span.x).normalized()
	var a:=t.gy(from.x,from.y)+U*3.93
	var b:=lamp_post(to,away)
	if t.restoring:return
	var n:=36
	var wire:=PackedVector3Array()
	for i in n+1:
		var u:=float(i)/n
		var p:=a.lerp(b,u)-U*(.92*4.*u*(1.-u))
		wire.append(p)
		if i==0 or i==n:continue
		rod(p-U*.002,p-U*.071,.019,CAP,"paint",6)
		ball(p-U*.107,Vector3.ONE*.041,Color("f3e6c4"),"lamp",7)
	pipe(wire,.009,CAP,"paint",5)
