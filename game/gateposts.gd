extends "res://game/commercial.gd"
## The southwest approach and the median on Kuibysheva have different signs.
const NICKEL:=Color("bbbcc1")
const PALE:=Color("d8d6d1")
const IRON:=Color("434546")
const FERN:=Color("16715b")
const NAVY:=Color("255274")
const TEAL:=Color("158093")
const RED:=Color("b32e34")
const FIRE:=Color("cc4826")
const BASE_Y:=84.59

func build()->void:
	materials(2511425458)
	west(Transform3D(Basis(U,-1.257),Vector3(-2711.7,BASE_Y,3339.8)))
	city(Transform3D(Basis(U,.83),t.gy(976.31,1073.346)))

func city(f:Transform3D)->void:
	var floor_:=pos(f,0,0,.0)
	part(floor_,-U*.454,2.973,.587,2.733,PALE,"stone")
	t.add_deck(floor_,2.974,2.734,floor_.origin.y+.133)
	part(f,Vector3(0,.121,.0),1.958,.391,1.687,TEAL,"stone")
	rect(f,1.978,1.689)
	for s:int in [-1,1]:
		var height:float=11.412 if s>0 else 9.646
		part(f,Vector3(s*.277,.502,.0),.143,height,.173,Color("206b8b"),"enamel")
		part(f,Vector3(s*.277,height+.5,.0),.14,.056,.17,ALU,"steel")
	for i in 16:
		var y:=.546+.664*i
		var d:=.271 if i%2 else -.271
		var a:=f*Vector3(d,y,.0)
		var b:=f*Vector3(-d,y+.664,.0)
		rod(a,b,.051,FRAME,"enamel",7)
	for s:int in [-1,1]:
		var sign_:=f.rotated_local(U,PI if s==-1 else .0)
		var q:=pos(sign_,0,7.126,.131)
		# Flat metal pennant with the town's founding year.
		part(q,Vector3.ZERO,1.471,.467,.112,Color("aeb8bf"),"enamel")
		for i in 2:
			var u:=pos(q,(i-.5)*.753,.115,.0).rotated_local(B,.119 if (s==1)==(i==0) else -.119)
			part(u,Vector3.ZERO,.796,.624,.153,TEAL,"enamel")
			part(u,Vector3(.0,.631,.0),.804,.114,.168,RED,"enamel")
		letters("ЛЕНИНОГОРСК",pos(q,.0,.441,.122),1.386,.184,FRAME,.025)
		letters("1955",pos(q,.0,-.074,.133),.761,.264,FRAME,.029)
	t.small_lamp(f*Vector3(-1.268,7.217,1.777),.432)

func west(f:Transform3D)->void:
	# Battered base and four small flagpoles outside the paved turning area.
	var flags:=preload("res://game/local_civic.gd").new(t,341)
	for i in 4:
		var p:=f*Vector3(-14.21+2.146*i,.0,-1.443)
		p=t.gy(p.x,p.z)
		var head:=p+U*6.502
		rod(p,head,.052,NICKEL,"steel",10,.028)
		rod(p-U*.157,p+U*.172,.146,SLATE,"metal",10)
		ball(head,Vector3.ONE*.064,GOLD)
		flags.flag(head-U*.062,f.basis,i%2==1,1.227,.761)
		obstacle(p,.136)
	var pad:=pos(f,0,.0,.0)
	rod(pad.origin-U*1.73,pad.origin+U*.097,12.31,Color("b6ad98"),"stone",64)
	t.add_disc(pad.origin+U*.097,12.31)
	ring(pad.origin+U*.074,U,12.361,.07,GREY_BORDER,"stone",64)
	var shrine:=pos(f,.0,.096,.0)
	part(shrine,Vector3.ZERO,4.323,1.931,3.713,NICKEL,"metal")
	rect(shrine,4.383,3.824)
	for i in 4:
		var q:=shrine.rotated_local(U,i*PI*.5)
		var w:=4.311 if i%2==0 else 3.712
		var z:=1.876 if i%2==0 else 2.162
		for j in 28:
			part(q,Vector3((j-13.5)*w/28.,.0,z),.065,1.934,.043,PALE,"steel")
		if i%2:continue
		for k in [-1,1]:
			var p:=pos(q,1.524*k,1.928,z-.667)
			part(p,Vector3.ZERO,1.319,1.622,1.313,PALE,"enamel")
			part(p,Vector3(0,.235,.664),1.091,1.261,.031,Color("595047"),"steel")
			for s in 7:
				part(p,Vector3(0,.379+s*.153,.688),.957 if s>0 else .521,.035,.012,PALE,"enamel")
		var emblem:=pos(q,0,2.011,z-.103)
		part(emblem,Vector3.ZERO,1.722,1.216,.143,Color("563b32"),"steel")
		part(emblem,Vector3(.0,.065,.088),1.586,1.082,.071,BRASS,"steel")
		for j in 9:
			var r:=pos(emblem,(j-4)*.167,.129,.15)
			var col:Color=[BURGUNDY,FERN,SLATE][j%3]
			part(r,Vector3.ZERO,.161,.963,.062,col,"enamel")
			ball(r*Vector3(.0,dice.randf_range(.297,.757),.069),Vector3(.112,.147,.036),GOLD,"steel",8,r.basis)
		var medal:=q*Vector3(.0,1.796,z+.064)
		rod(medal,medal+q.basis.z*.078,.191,GOLD,"steel",18)
		ring(medal+q.basis.z*.087,q.basis.z,.15,.018,BRASS,"steel",20)
	var base:=pos(shrine,0,1.914,0)
	tower(base)
	for s:int in [-1,1]:
		var sign_:=pos(shrine,s*5.961,.0,-1.453,-s*.287)
		for j in range(4):
			var x:float=(j-1.5)*2.192
			var p:=sign_*Vector3(x,.0,.0)
			part(sign_,Vector3(x,-.133,.0),.261,1.72,.242,NAVY,"steel")
			obstacle(p,.192)
		part(sign_,Vector3(0,1.458,0),7.931,1.396,.455,PALE,"metal")
		part(sign_,Vector3(s*3.925,.0,.0),.337,2.961,.542,NICKEL,"steel")
		obstacle(sign_*Vector3(s*3.925,0,0),.302)
		part(sign_,Vector3(.0,2.816,.0),7.989,.083,.562,FRAME,"enamel")
		var line_:="ЛЕНИНОГОРСК" if s<0 else "ХӘЕРЛЕ ЮЛ"
		inscription(pos(sign_,0,2.164,.286),line_,7.286,.77,RED)
		inscription(pos(sign_,.0,2.163,-.276,PI),"ЛЕНИНОГОРСК",7.228,.721,RED)
		t.small_lamp(sign_*Vector3(0,1.081,2.167),.739)

const GREY_BORDER:=Color("807b6b")

func tower(f:Transform3D)->void:
	# Open, crossed lattice below the three flared leaves.
	var lower:=f.origin
	var crown:=lower+U*8.202
	rod(lower,crown,.175,SLATE,"steel",12)
	for index in 3:
		var q:=f.rotated_local(U,TAU*index/3.)
		var shaft:=pos(q,0,.0,.826)
		for s:int in [-1,1]:
			var p:=shaft*Vector3(.326*s,-.056,0)
			part(shaft,Vector3(.302*s,-.106,0),.122,8.243,.146,ALU,"steel")
			for j in 8:
				var a:=p+U*(.145+j*.991)
				var b:=a-shaft.basis.x*(.629*s)+U*.864
				rod(a,b,.055,PALE,"steel",7)
				rod(a,a-shaft.basis.x*(.629*s),.051,NICKEL,"steel",7)
			rod(p+U*8.176,p+U*8.296,.115,IRON,"steel")
		var petal:=pos(q,.0,7.912,.0)
		var prev:=Vector3.ZERO
		for i in 12:
			var v:=i/11.
			var p:=petal*Vector3(.0,v*8.171,.988+.587*pow(v,4.1))
			if i:
				var delta:=p-prev
				var slice:=Transform3D(petal.basis,prev).rotated_local(R,atan2(delta.dot(petal.basis.z),delta.y))
				part(slice,-U*.012,.858+.089*v,delta.length()+.017,.773,NICKEL,"metal")
				for j in range(5):
					part(slice,Vector3(.0,.146*j,.39),.824,.017,.024,PALE,"steel")
			prev=p
		crest(pos(q,.0,11.632,1.446))
	rod(crown-U*.35,crown+U*6.047,.896,GREY_BORDER,"steel",14)
	rod(crown+U*5.982,crown+U*8.92,.109,ALU,"steel",12)
	# Top ornament shaped like a drop of oil.
	var flame:=pos(f,0,16.943,.0)
	lathe(flame,[Vector2(.041,.0),Vector2(.296,.018),Vector2(.297,.171),
		Vector2(.155,.218),Vector2(.174,.333),Vector2(.663,.584),Vector2(.831,.859),
		Vector2(.858,1.168),Vector2(.016,2.614)],GOLD,"steel",28)
	for i in 12:
		var q:=flame.rotated_local(U,i*TAU/12.)
		var a:=q*Vector3(.0,1.171,.879)
		var m:=q.rotated_local(U,.272)*Vector3(.0,1.855,.489)
		var b:=q.rotated_local(U,.487)*Vector3(.0,2.386,.174)
		rod(a,m,.074,RED,"enamel",8,.043)
		rod(m,b,.044,FIRE,"enamel",8,.013)
	t.small_lamp(flame.origin+U*2.087,.563)

func crest(f:Transform3D)->void:
	part(f,Vector3(.0,-.897,.0),1.586,1.747,.138,IRON,"steel")
	part(f,Vector3(.0,-.839,.077),1.485,1.638,.044,FERN,"enamel")
	var a:=f*Vector3(-.727,.796,.111)
	var b:=f*Vector3(.727,.796,.111)
	var c:=f*Vector3(.0,-.577,.111)
	t.quad("enamel",b,a,c,c,Color("42283a"),Rect2(0,0,1.449,1.38))
	for s:int in [-1,1]:
		var p:=f*Vector3(s*.718,.794,.126)
		var m:=f*Vector3(s*.296,.284,.126)
		var z:=f*Vector3(.0,-.594,.126)
		pipe([p,m,z],.027,CHALK)
		for k in 5:
			ball(f*Vector3(s*(.139+.103*k),-.551+.102*k,.146),Vector3(.089,.145,.041),GOLD,"steel",9,f.basis*Basis(B,-s*.816))
	var medallion:=f*Vector3(0,-1.876,.0)
	rod(medallion-f.basis.z*.247,medallion,.467,BRASS,"steel",28)
	ring(medallion,f.basis.z,.383,.044,GOLD,"steel",28)
	for i in 5:
		var q:=f.basis*Vector3(cos(TAU*i/5.),sin(TAU*i/5.),.0)
		rod(medallion,medallion+q*.284,.094,GOLD,"steel",7,.021)
