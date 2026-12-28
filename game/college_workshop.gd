extends "res://game/commercial.gd"
## Low, long blue roof facing the running track. The taller three-storey
## building is set back across the yard, behind this one.
const EAVES:=4.36
const ROOF:=Color("527688")
const EDGE:=Color("445e6f")
const PIER:=Color("c2ba9e")
const SILL:=Color("d4d8d2")
const MORTAR:=Color("adaca2")
const RETURN:=Color("485863")
const FENCE:=Color("475355")

func build(b:Dictionary)->void:
	materials(int(b.id))
	var f:=Transform3D(Basis(U,-b.rect[4]),Vector3(b.rect[0],b.y,b.rect[1]))
	var w:float=b.rect[2]
	var d:float=b.rect[3]
	rect(f,w,d)
	var skin:=Color("c8c0a3")
	part(f,-U*1.78,w+.071,2.411,d+.066,Color("858987"),"stone")
	part(f,U*.53,w,EAVES-.53,d,skin,"brickw")
	# Eaves, fascia, drip flashing and two thin, folded roof planes.
	var run:=d*.5+.51
	var rise:=1.706
	var slope:=atan2(rise,run)
	var depth:=Vector2(run,rise).length()
	for side in 2:
		var frame_:=f.rotated_local(U,PI if side else 0.)
		var roof:=pos(frame_,0,EAVES+rise*.5,run*.5).rotated_local(R,slope)
		part(roof,-U*.114,w+.839,.153,depth+.093,ROOF,"slate")
		part(frame_,Vector3(0,EAVES-.178,run-.025),w+.921,.236,.127,EDGE,"enamel")
		var face:=pos(frame_,0,0,d*.5)
		part(face,Vector3(0,.499,.019),w+.08,.112,.148,MORTAR,"stone")
		part(face,Vector3(0,EAVES-.351,.027),w+.17,.144,.146,SILL,"stone")
		var n:=23
		var cell:float=w/n
		for i in n:
			var bay:=face.translated_local(R*((i+.5)*cell-w*.5))
			var pier:=cell*.5-.122
			# Narrow piers and tall, recessed steel windows. Leave the two
			# service entrances on the paved side away from the track.
			if not side and i in [3,11,16]:
				gate(bay,cell)
			elif i!=n-1 or side:
				var light:=Color("d3d5ca") if i%7 else Color("b6beba")
				var unit:=pos(bay,0,1.072,.053)
				window(unit,3.546,2.514,4,1.863,light,.17)
				part(unit,Vector3(0,.818,.09),3.657,.043,.048,light,"enamel")
				part(unit,Vector3(0,-.139,.021),3.978,.134,.33,MORTAR,"stone")
				for s:int in [-1,1]:
					part(unit,Vector3(1.928*s,-.032,.073),.148,2.781,.238,PIER,"brickw")
				part(unit,Vector3(0,2.644,.075),4.09,.153,.31,PIER,"stone")
			part(bay,Vector3(pier,.561,.068),.364,3.541,.227,skin,"brickw")
			if i in [0,5,11,17,21]:
				downpipe(pos(bay,pier+.197,0,.263))
			elif (i+side*2)%7==2:
				var box_:=pos(bay,pier,3.588,.204)
				part(box_,Vector3.ZERO,.338,.159,.246,RETURN,"enamel")
				part(box_,Vector3(0,-.043,.08),.265,.051,.157,SILL,"lamp")
		# Each return is closed to the underside of the steel sheet.
		var end:=pos(frame_,w*.5,0,0,PI*.5)
		var g0:=end*Vector3(-d*.5,EAVES-.049,0)
		var g1:=end*Vector3(d*.5,EAVES-.049,0)
		var crown:=end*Vector3(0,EAVES+rise-.09,0)
		t.quad("brickw",g0,g1,crown,crown,skin,Rect2(0,0,d,rise))
		for s:int in [-1,1]:
			var gable:=pos(end,s*run*.5,EAVES+rise*.5-.145,.418).rotated_local(B,-s*slope)
			part(gable,Vector3.ZERO,depth+.11,.207,.147,EDGE,"enamel")
			window(pos(end,s*5.947,1.233,.053),2.272,2.088,3,1.45,SILL,.172)
		for j in 9:
			part(end,Vector3(0,4.501+j*.054,.048),1.209,.033,.071,RETURN,"enamel")
		if not side:doors(pos(end,0,.058,.094),2.751,2.83,2,RETURN)
		part(end,Vector3(0,.502,.006),d+.09,.112,.163,MORTAR,"stone")
	rod(f*Vector3(-w*.5-.559,EAVES+rise+.016,0),f*Vector3(w*.5+.559,EAVES+rise+.016,0),.109,EDGE)
	for j in 6:
		vent(pos(f,-50.13+j*18.624,EAVES+.59,3.25),.721,.90+(j%3)*.131)
	for p in [[Vector2(289.16,-51.24),Vector2(365.93,24.53)],
			[Vector2(359.43,38.18),Vector2(370.91,26.24)],
			[Vector2(365.7,51.9),Vector2(371.3,44.95)],
			[Vector2(371.3,44.95),Vector2(388.91,60.3)]]:
		compound(p[0],p[1])

func downpipe(f:Transform3D)->void:
	pipe([f*Vector3(0,.17,.367),f*Vector3(0,.51,0),f*Vector3(0,3.841,0),
		f*Vector3(0,4.016,.226),f*Vector3(0,4.282,.226)],.066,ALU,"enamel",9)
	for h in [.613,1.978,3.416]:
		rod(f*Vector3(0,h,0),f*Vector3(0,h+.053,0),.079,EDGE,"enamel",8)

func gate(f:Transform3D,width:float)->void:
	var h:=3.37
	part(f,B*.064,width-.974,h+.097,.149,RETURN,"steel")
	for s:int in [-1,1]:
		var leaf:=f.translated_local(R*(width-1.11)*.25*s)
		part(leaf,B*.168,(width-1.126)*.5,h,.069,EDGE,"slate")
		part(leaf,Vector3(0,h-.097,.208),(width-1.143)*.5,.086,.07,RETURN,"enamel")
		for y in [.47,1.58,2.85]:
			part(leaf,Vector3(s*(width-1.31)*.25,y,.241),.27,.086,.106,RETURN,"enamel")
	part(f,Vector3(0,3.56,.331),width-.34,.129,.842,ALU,"metal")

func compound(a:Vector2,b:Vector2)->void:
	var along:=b-a
	var n:=ceili(along.length()/2.77)
	var p:=t.gy(a.x,a.y)
	t.rail(a,b)
	for j in n+1:
		var k:=a.lerp(b,float(j)/n)
		var q:=t.gy(k.x,k.y)
		rod(q-U*.14,q+U*1.785,.041,FENCE,"enamel",6)
		rod(q+U*1.755,q+U*1.801,.049,ALU,"enamel",7)
		if j>0:
			for h in [.151,1.686]:
				rod(p+U*h,q+U*h,.025,FENCE,"enamel",6)
			var old:=range_end
			range_end=76
			for i in range(1,16):
				var u:=float(i)/16.
				var at_:=p.lerp(q,u)
				rod(at_+U*.147,at_+U*1.769,.011,FENCE,"enamel",4,-1,false)
			range_end=old
		p=q
