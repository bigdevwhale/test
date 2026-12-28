extends "res://game/commercial.gd"
## The three climbing and play areas along the walk past the wheel.
## The bridge between the two towers has a clear opening at ground level.
const ORANGE := Color("bd4419")
const FERN := Color("566b4c")
const PALE := Color("e3c3a2")
const JOIST := Color("66422c")
const INK := Color("382f2a")
const CAP := Color("242a2c")
const TEAL := Color("368e93")
const ROPE := Color("393739")
const RED := Color("ae3423")
const BLUE := Color("28598a")
const FLAX := Color("e6c45f")
const CHERRY := Color("852932")
const RUBBER := Color("373c36")
const STAINLESS := Color("b6beba")
var little_wheel: MeshInstance3D
var round_base:Transform3D
var fasteners:Array[Transform3D]=[]
var knots:Array[Transform3D]=[]

func level(x:float,z:float,yaw:=.0) -> Transform3D:
	return Transform3D(Basis(U,yaw),t.gy(x,z))

func build() -> void:
	materials(104351)
	castle()
	gym()
	upper()
	little()
	# The close detail is shared by all three clearings.
	t.many(t.shape(func()->void:
		rod(-B*.006,B*.015,.022,STAINLESS,"steel",6)
		rod(B*.014,B*.027,.014,CAP,"steel",6)),fasteners,[],34)
	t.many(t.shape(func()->void:ball(Vector3.ZERO,Vector3.ONE*.038,ORANGE,"enamel",7)),knots,[],52)

func planks(f:Transform3D,w:float,h:float,boards:int,base:Color,vertical:=false) -> void:
	var pitch:float=(w if vertical else h)/boards
	for i in boards:
		var col:=base.lerp(JOIST,dice.randf_range(.017,.136))
		if vertical:part(f,Vector3((i+.5)*pitch-w*.5,0,0),pitch-.005,h,.059,col,"post")
		else:part(f,U*pitch*i,w,pitch-.006,.072,col,"wood")

func crest(f:Transform3D) -> void:
	var frame_ := PackedVector2Array([Vector2(-.229,.215),Vector2(.229,.215),Vector2(.19,-.061),Vector2(.0,-.253),Vector2(-.19,-.061)])
	for i in 5:
		var a:=f*Vector3(frame_[i].x,frame_[i].y,0.)
		var b:=f*Vector3(frame_[(i+1)%5].x,frame_[(i+1)%5].y,0.)
		rod(a,b,.022,RED,"enamel",7)
		t.quad("paint",b,a,f.origin,f.origin,Color("d9b677"),Rect2(0,0,.24,.21))
	var symbol:=PackedVector3Array()
	for v:Vector2 in [Vector2(-.103,.055),Vector2(-.073,-.063),Vector2(.073,-.063),Vector2(.103,.055),Vector2(.041,.0),Vector2(0.,.099),Vector2(-.041,0.),Vector2(-.103,.055)]:
		symbol.append(f*Vector3(v.x,v.y,.011))
	pipe(symbol,.016,CHERRY,"paint",7)

func coping(f:Transform3D,w:float,count:int) -> void:
	var dx:=w/count
	for j in count:
		var x:float=(j+.5)*dx-w*.5
		var h:=.198 if j%2 else .371
		var col:=PALE.lerp(WOOD,dice.randf()*.25)
		part(f,Vector3(x,0,0),dx-.006,h,.081,col,"post")
		part(f,Vector3(x,h-.015,0),dx,.018,.088,Color("aa8766"),"wood")
		if not j%2:fasteners.append(pos(f,x,.087,.042))
	part(f,-U*.056,w+.04,.078,.115,INK,"wood")

func turret(f:Transform3D,roof:bool) -> void:
	var top:=4.063 if roof else 3.887
	rect(f,1.854,1.887)
	part(f,U*.083,1.714,1.881,1.711,JOIST,"post")
	for s:int in [-1,1]:
		for j:int in [-1,1]:
			var p:=Vector3(.854*s,-.067,.854*j)
			part(f,p,.162,top+.142,.162,WOOD,"post")
			part(f,p,.181,.258,.181,INK,"steel")
	# Alternating open galleries and blind low boards.
	for side in 4:
		var face:=pos(f,0.,0.,0.,side*PI*.5)
		var fr:=pos(face,0,0,.894)
		planks(pos(fr,0,.092,0),1.588,1.844,11,HONEY.lerp(PALE,.62))
		part(fr,Vector3(0,1.892,0),1.87,.158,.151,JOIST,"wood")
		if side!=3 or not roof:
			part(fr,Vector3(0,.747,.06),.416,.511,.047,INK,"wood")
			for k in 4:part(fr,Vector3((k-1.5)*.084,.773,.087),.032,.47,.031,BASE,"post")
			for y in [.705,1.24]:part(fr,Vector3(0,y,.09),.501,.061,.079,JOIST,"wood")
		var join:bool=side==(1 if roof else 3)
		var exit_:bool=side==(3 if roof else 0)
		if not join and not exit_:
			planks(pos(fr,0,2.025,0),1.591,.733,10,PALE,true)
			part(fr,Vector3(0,2.73,0),1.828,.086,.13,JOIST,"wood")
			if roof:
				for x in [-.637,-.437,-.237,.237,.437,.637]:
					part(fr,Vector3(x,2.784,0),.087,top-2.744,.079,PALE,"post")
			else:
				for x in [-.613,-.479,.479,.613]:
					part(fr,Vector3(x,2.784,0),.108,top-2.744,.08,PALE,"post")
			for x in [-.682,.682]:
				fasteners.append(pos(fr,x,2.663,.054))
				fasteners.append(pos(fr,x,2.105,.054))
		else:
			for s:int in [-1,1]:
				part(fr,Vector3(.618*s,2.016,0),.24,.863,.111,PALE,"post")
				part(fr,Vector3(.618*s,2.864,0),.269,.056,.129,INK,"wood")
		coping(pos(fr,0,top,.06),1.924,11)
		for s:int in [-1,1]:
			for y in [.201,1.89,2.807,top-.153]:
				part(fr,Vector3(.847*s,y,.049),.188,.087,.032,INK,"steel")
				fasteners.append(pos(fr,.85*s,y+.047,.069))
	part(f,U*1.973,1.783,.065,1.787,PALE,"wood")
	if roof:
		# Turquoise polygonal cap, each course lays over the course below it.
		for i in 8:
			var r:=1.066-.122*i
			var y:=top+.12+.103*i
			rod(f.origin+U*y,f.origin+U*(y+.123),r,TEAL.lerp(PINE,i*.031),"enamel",10,r-.146)
		rod(f.origin+U*(top+.886),f.origin+U*(top+1.106),.166,FLAX,"steel",10,.024)
		ball(f.origin+U*(top+1.12),Vector3.ONE*.044,BRASS,"steel",8)

func portal(f:Transform3D) -> void:
	# Two independent load-bearing side pieces and an actual passage.
	for side:int in [-1,1]:
		var g:=pos(f,0,0,0,PI if side<0 else .0)
		part(g,Vector3(0,1.93,.571),2.697,.147,.152,JOIST,"wood")
		for s:int in [-1,1]:
			part(g,Vector3(s*1.061,-.024,.571),.174,2.03,.168,WOOD,"post")
			part(g,Vector3(s*1.061,-.036,.571),.21,.231,.188,INK,"steel")
			var brace:=pos(g,s*.938,1.491,.571).rotated_local(B,s*.495)
			part(brace,Vector3.ZERO,.121,.539,.149,JOIST,"post")
			part(g,Vector3(s*1.06,1.805,.671),.21,.12,.034,INK,"steel")
			fasteners.append(pos(g,s*1.06,1.864,.692))
		planks(pos(g,0,2.032,.632),2.488,.77,15,PALE,true)
		coping(pos(g,0,2.754,.632),2.536,15)
		crest(pos(g,0.,2.487,.68))
		for s:int in [-1,1]:
			for y in [2.242,2.555]:
				part(g,Vector3(s*.928,y,.667),.147,.169,.04,INK,"wood")
				fasteners.append(pos(g,s*.929,y+.08,.69))
	for i in 9:part(f,Vector3(0.,1.999,(i-4)*.143),2.476,.047,.137,PALE,"wood")

func wall_ramp(f:Transform3D) -> void:
	var g:=pos(f,0,2.045,.928).rotated_local(R,.953)
	planks(pos(g,0,-.071,0).rotated_local(R,PI*.5),1.019,2.47,13,PALE)
	for s:int in [-1,1]:
		part(g,Vector3(s*.493,-.156,1.268),.088,.204,2.65,JOIST,"wood")
		part(g,Vector3(s*.512,.051,1.223),.048,.053,2.554,INK,"steel")
		var cable:=PackedVector3Array()
		for j in 13:
			var u:=float(j)/12.
			cable.append(g*Vector3(.34*s,.805-.75*u-.197*sin(u*PI),2.484*u))
		pipe(cable,.019,ROPE,"paint",7)
		rod(f*Vector3(.338*s,2.868,.923),f*Vector3(.669*s,2.868,.923),.026,INK,"steel")
	for i in 7:
		part(g,Vector3(0,-.009,i*.339+.255),.749,.051,.056,WOOD,"wood")
		for s:int in [-1,1]:
			fasteners.append(pos(g,.273*s,.044,.251+i*.339).rotated_local(R,-PI*.5))
	rect(pos(f,0,0,1.681),1.114,1.491)

func slide(f:Transform3D) -> void:
	var left:=PackedVector3Array()
	var right:=PackedVector3Array()
	for i in 26:
		var u:=float(i)/25.
		var v:=clampf((u-.04)/.855,0.,1.)
		var h:=2.049-1.785*(v*v*(3.-2.*v))
		var a:=Vector3(.454,h,.84+u*3.955)
		left.append(f*(a-R*.908))
		right.append(f*a)
		if i:
			var a0:=left[i-1]
			var b0:=right[i-1]
			var v1:=left[i]
			var v2:=right[i]
			var extent:=Rect2(.01,u*4.4,.908,.18)
			t.quad("steel",v1,v2,b0,a0,STAINLESS,extent)
			t.quad("steel",v2-U*.031,v1-U*.031,a0-U*.031,b0-U*.031,ZINC,extent)
		if i in [3,15,23]:
			var p:=a-U*.067
			for s:int in [-1,1]:
				rod(f*Vector3(s*.333,-.067,p.z),f*Vector3(s*.333,p.y,p.z),.036,INK,"steel")
			rod(f*(p-R*.884),f*p,.051,INK,"steel")
	for run:PackedVector3Array in [left,right]:
		var edge:=PackedVector3Array()
		for j in run.size():
			edge.append(run[j]+U*(.179+.367*(1.-smoothstep(.0,6.,j))-.124*smoothstep(19.,25.,j)))
			if j:
				var p:=run[j-1]-U*.053
				var q:=run[j]-U*.053
				t.quad("steel",p,q,edge[j],edge[j-1],ALU,Rect2(.01,j*.18,.18,.252))
				t.quad("steel",q,p,edge[j-1],edge[j],ALU,Rect2(.01,j*.18,.18,.252))
		pipe(edge,.031,ALU,"steel",8)
		pipe(run,.033,ZINC,"steel",8)
	rect(pos(f,0,0,2.838),.959,3.951)

func rope_wall(f:Transform3D) -> void:
	for x in [-1.6,.0,1.6]:
		var p:=f*Vector3(x,0,0)
		rod(p-U*.099,p+U*2.664,.061,INK,"steel")
		ball(p+U*2.664,Vector3.ONE*.064,CAP,"enamel",8)
		obstacle(p,.073,7)
	rod(f*Vector3(-1.615,2.558,0),f*Vector3(1.615,2.558,0),.058,INK,"steel")
	for j in 9:
		var x:=(j-4)*.393
		var line:=PackedVector3Array()
		for i in 7:
			var p:=f*Vector3(x,.217+.375*i-.087*absf(sin(x*1.9635)),.025*sin(PI*i/6.))
			if j%4:knots.append(Transform3D(f.basis,p))
			line.append(p)
		if j%4:pipe(line,.018,ROPE,"paint",6)
	for i in 7:
		var line:=PackedVector3Array()
		for j in 9:
			var x:=(j-4)*.393
			line.append(f*Vector3(x,.217+.375*i-.087*absf(sin(x*1.9635)),.025*sin(PI*i/6.)))
		pipe(line,.017,ROPE,"paint",7)
	rect(f,3.227,.153)

func castle() -> void:
	var f:=level(75.07,-294.21,-2.975)
	var west:=pos(f,-2.128,0.,0.)
	var east:=pos(f,2.128,0.,0.)
	turret(west,true)
	turret(east,false)
	portal(f)
	wall_ramp(east)
	slide(pos(west,0,0,0,-PI*.5))
	rope_wall(pos(f,4.729,.0,1.292,.173))
	# Lower timber bridge behind the gate with side ropes.
	var lower:=pos(f,.357,.0,-3.561)
	for s:int in [-1,1]:
		for j:int in [-1,1]:
			var a:=lower*Vector3(.642*s,0.,.688*j)
			rod(a-U*.078,a+U*2.38,.074,HONEY,"post")
			rod(a+U*2.357,a+U*2.4,.08,INK,"steel")
		var hand:=PackedVector3Array()
		for i in 6:
			var p:=lower*Vector3(s*.631,.0,.68-i*.273)
			rod(p+U*1.27,p+U*2.17,.029,HONEY,"wood",7)
			hand.append(p+U*2.17)
		pipe(hand,.039,JOIST,"wood")
	planks(pos(lower,0.,1.16,.0),1.33,.092,1,PALE)
	for i in 9:part(lower,Vector3(0,1.178,(i-4)*.149),1.379,.073,.14,PALE,"wood")
	rect(lower,1.389,1.402)
	var kit:=preload("res://game/playkit.gd").new(t,102)
	kit.steps(lower.rotated_local(U,PI))
	var a:=west*Vector3(.216,2.051,-.861)
	var b:=lower*Vector3(-.186,1.25,.618)
	var dir:=a.direction_to(b)
	var xaxis:=U.cross(dir).normalized()
	var yaxis:=dir.cross(xaxis)
	for j in 9:
		var u:=(j+.5)/9.
		var bridge:=Transform3D(Basis(xaxis,yaxis,dir),a.lerp(b,u)-U*.107*sin(u*PI))
		part(bridge,-U*.056,.931,.056,a.distance_to(b)/9.-.032,HONEY,"wood")
		for s:int in [-1,1]:rod(bridge.origin+xaxis*s*.437,bridge.origin+xaxis*s*.437+U*.72,.016,ROPE,"paint",6)
	for s:int in [-1,1]:
		var cord:=PackedVector3Array()
		for i in 11:
			var u:=i*.1
			cord.append(a.lerp(b,u)+xaxis*s*.437+U*(.74-.107*sin(u*PI)))
		pipe(cord,.024,ROPE,"paint",7)
	# At the low end a pedestrian could hit the planks from below.
	rect(Transform3D(Basis(U,atan2(dir.x,dir.z)),a.lerp(b,.61)),1.,a.distance_to(b)*.835)


func upright(f:Transform3D,x:float,z:float,h:float,steel:=false) -> void:
	var p:=f*Vector3(x,0,z)
	var r:=.049 if steel else .055
	rod(p-U*.098,p+U*h,r,INK if steel else ORANGE,"steel" if steel else "enamel",10)
	rod(p+U*(h-.009),p+U*(h+.016),r+.004,CAP,"steel",10,r*.96)
	rod(p-U*.014,p+U*.013,r*1.67,RUBBER,"paint",12)
	obstacle(p,r*1.24,7)

func crosspiece(a:Vector3,b:Vector3,r:=.02) -> void:
	var dir:=a.direction_to(b)
	rod(a,b,r,STAINLESS,"steel",9)
	for p in [a,b]:
		rod(p-U*.037,p+U*.037,.061,CAP,"steel",10)
		rod(p-dir*.071,p+dir*.071,r+.009,ZINC,"steel",8)

func low_bar(f:Transform3D,length_:float,h:float,col:=STAINLESS) -> void:
	var x:=length_*.5
	var pts:=PackedVector3Array()
	for s:int in [-1,1]:
		var p:=f*Vector3(s*x,0,0)
		rod(p-U*.055,p+U*.046,.051,CAP,"steel",9)
		for j in 6:
			var a:float=(j if s==-1 else 5-j)*PI*.1
			pts.append(f*Vector3(s*(x-.113+.113*cos(a)),h-.113+.113*sin(a),0))
	pipe(pts,.028,col,"steel",9)
	for s:int in [-1,1]:
		var p:=f*Vector3(s*x,0,0)
		rod(p,p+U*(h-.111),.028,col,"steel",9)
	rect(f,length_+.048,.094)

func exercise(f:Transform3D,mode:int) -> void:
	# Hand crank, rowing bench and the paired foot pedals.
	var pivot:=f*Vector3(.0,1.135,-.06)
	var side:=f.basis.x
	var inward:=f.basis.z
	upright(f,0,-.416,1.431,true)
	part(f,Vector3(0,-.013,-.1),.101,.132,1.29,CAP,"steel")
	part(f,Vector3(0,-.01,.51),.868,.117,.108,INK,"steel")
	rod(pivot-inward*.354,pivot,.067,ORANGE,"enamel")
	if mode==0:
		for s:int in [-1,1]:
			var ax:=pivot+side*s*.361
			rod(pivot,ax,.051,INK,"steel")
			ring(ax,side,.265,.022,STAINLESS,"steel",19)
			rod(ax+U*.261,ax-U*.261,.021,STAINLESS,"steel")
			rod(ax+U*.214*s,ax+U*.214*s+side*s*.132,.031,CAP)
		rect(f,.91,1.173)
	elif mode==1:
		var frame_:=pos(f,0,0,.733)
		part(frame_,Vector3(0,-.016,0),.09,.467,.097,CAP,"steel")
		for i in 4:
			part(frame_,Vector3(0,.422,(i-1.5)*.117),.517,.062,.108,WOOD.lerp(PALE,.18*i),"wood")
		part(frame_.rotated_local(R,-.145),Vector3(0,.395,.262),.093,.575,.091,CAP,"steel")
		for i in 4:part(frame_.rotated_local(R,-.145),Vector3(0,.599+.105*i,.225),.501,.097,.063,WOOD.lerp(PALE,.12*i),"wood")
		for s:int in [-1,1]:
			var p:=f*Vector3(.203*s,.519,-.303)
			rod(p-side*s*.232,p,.055,CAP,"steel")
			rod(p,p+inward*.349+U*.537,.026,ORANGE)
			rod(p+inward*.341+U*.528,p+inward*.491+U*.564,.038,RUBBER)
			part(f,Vector3(.19*s,.143,.0),.181,.097,.262,RUBBER)
		rect(pos(f,0,0,.336),.716,1.557)
	else:
		for s:int in [-1,1]:
			var a:=pivot+side*s*.295
			rod(pivot,a,.068,ORANGE)
			rod(a,a-U*.829+inward*s*.128,.044,INK,"steel")
			rod(a,a+U*.271-inward*s*.041,.027,STAINLESS,"steel")
			rod(a+U*.268-inward*s*.041,a+U*.467-inward*s*.071,.036,CAP)
			part(f,Vector3(s*.296,.258,.026+s*.128),.203,.048,.449,CAP,"steel")
			for i in 7:part(f,Vector3(s*.296,.305,-.129+s*.128+i*.054),.188,.009,.021,ZINC)
		rect(f,.891,1.151)

func gym() -> void:
	# The two bent orange upper rails, the column with protruding pegs,
	# and the short stainless bars are visible together from the fork.
	var f:=level(77.069,-313.801,-.664)
	for i in 3:
		upright(f,0,i*1.984,2.284)
		if i<2:
			crosspiece(f*Vector3(0,2.221,i*1.984),f*Vector3(0,2.221,(i+1)*1.984),.023)
		for j in 6:
			var p:=f*Vector3(.0,.309+j*.331,i*1.984)
			var dir:=f.basis.z
			rod(p-dir*.154,p+dir*.154,.023,STAINLESS,"steel",8)
			for s:int in [-1,1]:
				rod(p+dir*s*.137,p+dir*s*.167,.033,CAP,"steel",8)
	var rack:=level(79.24,-310.59,.157)
	for i in 2:
		var g:=pos(rack,-3.371*i,0,0)
		for j in 2:upright(g,0,3.966*j,2.197)
		var bar:=PackedVector3Array()
		for j in 15:
			var u:=float(j)/14.
			bar.append(g*Vector3(-.311*sin(PI*u),2.119+.275*sin(PI*u),3.966*u))
		pipe(bar,.034,ORANGE,"enamel",9)
		low_bar(pos(g,-.356,0.0,2.221,.51),1.147,.405)
		crosspiece(g*Vector3(0,2.111,3.966),g*Vector3(-1.68,2.111,3.966))
	upright(rack,-1.68,3.966,2.226)
	upright(rack,-5.052,3.966,2.226)
	for i in 2:
		var g:=pos(rack,-3.371*i,0,3.966)
		crosspiece(g*Vector3(-1.68,2.111,0),g*Vector3(-3.371,2.111,0),.02)
	upright(rack,-6.742,3.966,2.22)
	for i in 2:low_bar(level(74.29+i*.384,-307.79+i*.495,.557),1.742,.547)
	for i in 2:low_bar(level(78.61-1.593*i,-304.997-.357*i,-.126),1.134,.593,ORANGE)
	for row in [[79.587,-301.731,-2.942,1],[76.916,-301.087,2.872,0],[73.991,-301.02,-2.92,2],[69.96,-300.98,2.824,2]]:
		exercise(level(row[0],row[1],row[2]),row[3])
	# Climbing ladders and the low lines in the southern half.
	var cage:=level(67.04,-278.69,-.55)
	for j in 4:
		for s:int in [-1,1]:upright(cage,1.668*j,.657*s,2.57)
		crosspiece(cage*Vector3(j*1.668,2.448,-.657),cage*Vector3(j*1.668,2.448,.657))
		if j==3:continue
		for s:int in [-1,1]:
			crosspiece(cage*Vector3(j*1.668,2.448,s*.657),cage*Vector3(j*1.668+1.668,2.448,s*.657))
		if j==0:
			for i in 7:
				var p:=cage*Vector3(0,.313+i*.29,.657)
				rod(p,p+cage.basis.x*1.668,.019,STAINLESS,"steel")
			rect(pos(cage,.833,0,.657),1.698,.097)
		if j==1:
			for i in 5:
				var p:=cage*Vector3(1.668+.278*(i+1),2.443,-.657)
				rod(p,p+cage.basis.z*1.314,.021,STAINLESS,"steel")
		if j==2:
			for s:int in [-1,1]:
				var p:=cage*Vector3(4.17,2.447,.323*s)
				rod(p-U*.645,p,.019,ROPE,"paint")
				ring(p-U*.764,cage.basis.x,.119,.021,FLAX,"paint",16)
	for j in 3:
		low_bar(level(61.352+j*.486,-287.873+j*.831,.615),2.67,.968 if j else .719)
		var g:=level(58.23+j*2.377,-278.26+j*1.434,-.633)
		# Inclined sit-up bench with ankle pads.
		part(pos(g,0,.496,-.2).rotated_local(R,.204),-U*.076,.455,.083,1.616,WOOD,"wood")
		for s:int in [-1,1]:
			var z:=s*.711-.2
			var a:=g*Vector3(.0,.0,z)
			rod(a-U*.056,a+U*(.49-s*.155),.055,ORANGE)
			rod(a-g.basis.x*.284+U*.055,a+g.basis.x*.284+U*.055,.045,INK)
		var top:=g*Vector3(0,.857,-.988)
		rod(top-U*.338,top,.033,STAINLESS,"steel")
		rod(top-g.basis.x*.197,top+g.basis.x*.197,.066,RUBBER)
		rect(pos(g,0,0,-.2),.537,1.89)
	for j in 3:exercise(level(80.48,-289.6+j*3.108,-1.45),j)
	rope_wall(level(75.16,-276.163,1.073))

func web_point(f:Transform3D,a:float,u:float) -> Vector3:
	var d:=.129+3.625*u-.44*sin(PI*u)
	return f*Vector3(sin(a)*d,4.117-3.939*u-.283*sin(PI*u),cos(a)*d)

func net_peak(f:Transform3D) -> void:
	var p:=f.origin
	rod(p-U*.147,p+U*4.32,.154,HONEY,"post",13,.124)
	rod(p-U*.147,p+U*.614,.171,INK,"steel",12)
	rod(p+U*3.958,p+U*4.239,.175,RED,"enamel",12)
	ball(p+U*4.237,Vector3(.158,.088,.158),INK,"enamel")
	obstacle(p,.176,9)
	for i in 8:
		var a:=i*PI*.25
		var b:=a+PI*.25
		var line:=PackedVector3Array()
		for j in 17:line.append(web_point(f,a,j/16.))
		pipe(line,.029,RED,"paint",8)
		var pin:=line[16]
		rod(pin-U*.303,pin+U*.051,.076,STAINLESS,"steel")
		rod(pin-U*.184,pin-U*.107,.183,CAP,"paint",10)
		obstacle(pin,.154,6)
		for j in range(1,9):
			var u:=float(j)/8.
			var rise:=web_point(f,a,u)
			var fall:=web_point(f,b,u)
			knots.append(Transform3D(f.basis,rise))
			if j==1:
				rod(rise,fall,.02,ROPE,"paint",7)
				continue
			var belt:=PackedVector3Array()
			for k in 5:
				var v:=k*.25
				belt.append(rise.lerp(fall,v)-U*.107*u*sin(v*PI))
			pipe(belt,.021,ROPE,"paint",7)
			if j>3:
				var p1:=web_point(f,a,u-.125).lerp(web_point(f,b,u-.125),.5)-U*.107*(u-.125)
				rod(belt[2],p1,.019,ROPE,"paint",6)
				knots.append(Transform3D(f.basis,belt[2]))
				if j in [5,7]:rod(p1,belt[4 if i%2 else 0],.017,RED,"paint",7)
		# A player can walk around the outside of the anchors.
		t.rail(Town.v2(pin),Town.v2(web_point(f,b,1.)))

func swings(f:Transform3D,wide:bool) -> void:
	var size:=2.107 if wide else 1.736
	for s:int in [-1,1]:
		var apex:=f*Vector3(s*size,2.528,0)
		for j:int in [-1,1]:
			var p:=f*Vector3(s*(size+.183),-.061,j*.927)
			rod(p,apex,.079,PALE,"post",11)
			rod(p,p.lerp(apex,.152),.087,TEAL,"steel",10)
			rod(p.lerp(apex,.88),apex,.084,TEAL,"steel",10)
			obstacle(p,.094,6)
		rod(f*Vector3(s*(size+.12),.912,-.591),f*Vector3(s*(size+.12),.912,.591),.042,TEAL)
		rod(apex-f.basis.z*.142,apex+f.basis.z*.142,.094,TEAL,"steel",10)
	rod(f*Vector3(-size-.184,2.537,0),f*Vector3(size+.184,2.537,0),.09,TEAL,"enamel",12)
	var sling:=pos(f,0,0,0.,.061)
	if wide:
		ring(sling.origin+U*.479,U,.757,.069,TEAL,"paint",36)
		for r in [.17,.39,.61]:
			ring(sling.origin+U*(.298+.181*r),U,r,.016,ROPE,"paint",16,6)
		for i in 12:
			var a:=i*PI/6.
			var h:=sling.basis*Vector3(sin(a),0,cos(a))
			pipe([sling.origin+U*.282,sling.origin+U*.334+h*.213,sling.origin+U*.414+h*.59,sling.origin+U*.479+h*.754],.018,ROPE,"paint",6)
		obstacle(sling.origin,.766,14)
		for s:int in [-1,1]:
			var p:=sling*Vector3(s*.621,2.536,.0)
			var q:=sling*Vector3(s*.569,1.014,.0)
			ring(p,sling.basis.x,.111,.022,ZINC,"steel",13)
			rod(p,q,.021,ROPE,"paint")
			for j:int in [-1,1]:rod(q,sling*Vector3(s*.584,.483,j*.482),.019,ROPE,"paint")
			knots.append(Transform3D(sling.basis,q))
	else:
		for i:int in [-1,1]:
			var seat:=pos(f,.789*i,0,0)
			part(seat,U*.482,.505,.064,.272,RUBBER)
			part(seat,U*.462,.527,.027,.293,TEAL,"steel")
			rect(seat,.564,.341)
			for s:int in [-1,1]:
				var p:=seat*Vector3(s*.294,2.537,0)
				ring(p,seat.basis.x,.111,.023,ZINC,"steel",15)
				rod(p-U*.098,seat*Vector3(s*.246,.485,.0),.014,ALU,"steel",7)
				rod(seat*Vector3(s*.264,1.15,0),seat*Vector3(s*.248,.609,.0),.023,FLAX,"paint",7)

func upper() -> void:
	net_peak(level(45.29,-323.81,.131))
	swings(level(37.25,-316.161,-.458),true)
	swings(level(48.21,-333.592,-.668),false)
	# Stepping rounds cut from debarked logs, with visible ends and collars.
	for j in 12:
		var p:=t.gy(43.51+j*.931,-313.17+1.062*sin(.822*j))
		var h:=.166+.227*sin(j*.905)*sin(j*.905)
		rod(p-U*.153,p+U*h,.177,WOOD.lerp(PALE,dice.randf()*.455),"post",11)
		rod(p+U*(h-.083),p+U*(h-.051),.181,TEAL if j%2 else RED,"paint",11)
		rod(p+U*h,p+U*(h+.018),.169,PALE,"wood",11,.163)
		ring(p+U*(h+.016),U,.119,.005,JOIST,"wood",13,5)
		obstacle(p,.18,7)
	var walk:=level(53.676,-324.486,.994)
	for j in 5:
		var base:=pos(walk,(j-2)*1.417,.0,.194*cos(PI*j))
		for s:int in [-1,1]:
			var p:=base*Vector3(s*.432,.0,.0)
			rod(p-U*.07,p+U*.323,.079,INK,"steel")
		rod(base.origin-base.basis.x*.691+U*.325,base.origin+base.basis.x*.691+U*.325,.108,HONEY,"wood",10)
		rect(base,1.383,.215)

func parasol(f:Transform3D,r:float,h:float,colors:Array,lights:bool) -> void:
	var n:=24
	var ang:=TAU/n
	for i in n:
		var a:=ang*i
		var b:=ang*(i+1)
		var c:Color=colors[(i/2)%colors.size()]
		var e1:=f*Vector3(sin(a)*r,h,cos(a)*r)
		var e2:=f*Vector3(sin(b)*r,h,cos(b)*r)
		var top:=f*Vector3(.0,h+r*.387,.0)
		var inner:=top.lerp(e1,.672)+U*.075
		var outer:=top.lerp(e2,.672)+U*.075
		var uv:=Rect2(.01,.01,r*ang,r*.33)
		t.quad("paint",e1,e2,outer,inner,c,uv)
		t.quad("paint",e2,e1,inner,outer,c,uv)
		t.quad("paint",inner,outer,top,top,c,Rect2(.01,.01,r*.667*ang,r*.658))
		t.quad("paint",outer,inner,top,top,c,Rect2(.01,.01,r*.667*ang,r*.658))
		var dh:=minf(.153,r*.062)
		var d1:=e1-U*dh*(1. if i%2 else .674)
		var d2:=e2-U*dh*(.674 if i%2 else 1.)
		t.quad("paint",d1,d2,e2,e1,c,uv)
		t.quad("paint",d2,d1,e1,e2,c,uv)
		if i%2==0:
			pipe([e1,inner,top],.013*r,ZINC if lights else MARBLE,"steel",6)
			if lights:
				rod(e1,top-U*(.76*r),.022,ALU,"steel")
				ball(d1,Vector3.ONE*.064,FLAX,"led",8)
	rod(f.origin+U*(h+.351*r),f.origin+U*(h+.47*r),r*.045,BRASS,"steel",10,.016)

func little() -> void:
	round_base=level(23.94,-233.62)
	obstacle(round_base.origin,3.966,22)
	swings(level(13.873,-232.11,.283),false)
	var p:=round_base.origin
	rod(p-U*.621,p+U*.185,3.719,Color("968875"),"stone",40,3.692)
	ring(p+U*.173,U,3.671,.039,BLUE,"steel",40)
	rod(p,p+U*3.713,.243,RED,"enamel",18)
	little_wheel=MeshInstance3D.new()
	little_wheel.mesh=t.shape(func()->void:
		var root:=Transform3D.IDENTITY
		rod(U*.187,U*.343,3.104,RED,"enamel",46)
		rod(U*.337,U*.359,3.106,PALE,"wood",46)
		parasol(root,3.241,2.61,[CHALK,FLAX],true)
		for i in 8:
			var g:=pos(root,0,0,0,PI*i*.25)
			var col:Color=[BLUE,RED,TEAL,ORANGE][i%4]
			var arm:=g.basis.z
			var p1:=g*Vector3(.0,.335,2.284)
			rod(p1,p1+U*2.636,.035,BRASS,"steel",10)
			rod(p1,p1+U*.38,.156,col,"enamel",12,.12)
			# Streamlined little two-seaters, arranged tangentially.
			ball(p1+U*.546,Vector3(.646,.254,.421),col,"enamel",13,g.basis)
			ball(p1+U*.695,Vector3(.419,.174,.349),INK,"paint",12,g.basis)
			part(g,Vector3(-.368,.973,2.284),.095,.256,.632,col,"enamel")
			ball(p1-g.basis.x*.361+U*.879,Vector3(.071,.064,.327),CHALK,"paint",10,g.basis)
			ring(p1+arm*.424+U*.543,arm,.119,.023,CHALK,"paint",13)
			for s:int in [-1,1]:
				pipe([p1+arm*s*.315+U*.618,p1+arm*s*.315+U*.803+g.basis.x*.065,p1+arm*s*.316+U*.803+g.basis.x*.281,p1+arm*s*.329+U*.587+g.basis.x*.299],.021,ALU,"steel",7)
			var base:=p1-arm*.414
			rod(base,base+U*2.583,.039,FLAX,"enamel")
			var knot:=p1+U*2.431
			rod(knot,knot-arm*2.29-U*.337,.021,FLAX)
		for j in 9:ring(U*(1.166+j*.11),U,.25,.031,FLAX,"led",16,6))
	t.add_child(little_wheel)
	little_wheel.visibility_range_end=156
	t.small_lamp(p+U*2.244,.368)
	# Sweet cart by the triangle between the wheel and the arena.
	var g:=level(22.84,-223.18,1.037)
	rect(g,1.476,.78)
	part(g,U*.205,1.427,.724,.709,RED,"enamel")
	part(g,U*.92,1.561,.067,.887,ALU,"steel")
	part(g,Vector3(0,.247,.359),1.379,.089,.027,CHALK)
	letters("СЛАДКАЯ ВАТА",pos(g,0,.649,.368),1.252,.145,CHALK,.011)
	for side:int in [-1,1]:
		for j:int in [-1,1]:
			var wheel:=g*Vector3(.565*j,.143,.359*side)
			ring(wheel,g.basis.z,.092,.032,RUBBER,"paint",14)
			rod(wheel-g.basis.z*.048,wheel+g.basis.z*.048,.077,ZINC,"steel")
	rod(g*Vector3(-.515,.965,-.309),g*Vector3(-.515,2.901,-.309),.023,STAINLESS,"steel")
	rod(g*Vector3(-.515,2.591,-.309),g*Vector3(0,2.591,0),.025,ALU,"steel")
	parasol(g,1.404,2.173,[RED,RED,CHALK],false)
	var drum:=pos(g,.297,.986,0)
	lathe(drum,[Vector2(.162,0),Vector2(.207,.151),Vector2(.314,.199),Vector2(.326,.41),Vector2(.293,.42),Vector2(.27,.238),Vector2(.001,.236)],STAINLESS,"steel",20)
	ring(drum.origin+U*.414,U,.322,.018,ALU,"steel",19)
	for j in 5:
		var bot:=g*Vector3(-.373,.987,.0)
		var tip:=g*Vector3(-.373+.089*cos(j*2.51),1.429+dice.randf()*.126,.104*sin(j*2.51))
		rod(bot,tip,.006,PALE,"wood",6)
	rod(g*Vector3(-.373,.987,0),g*Vector3(-.373,1.113,0),.095,FLAX,"enamel",11)

func advance(sec:float) -> void:
	little_wheel.transform=round_base.rotated_local(U,-TAU*sec/18.)
