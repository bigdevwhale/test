extends RefCounted
## Removable decorations along the path behind the amphitheatre.
## Each installation owns one solid batch and one emissive batch.
const Kit:=preload("res://game/nature/fiesta_mesh.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const BRASS:=Color("d4a84e")
const EDGES:=Color("ffe2a6")
const WHITE:=Color("fcf6e8")
const ENAMEL:=Color("eaece6")
const DARK:=Color("433b36")
const COLD:=Color("c2edff")
const BLUE:=Color("53b7f5")
const AMBER:=Color("ff7e1d")
const WARM:=Color("ffab38")
const MINT:=Color("07f477")
const METAL:=Color("a79f89")
var body:=Kit.new()
var bulbs:=Kit.new()
var rng:=RandomNumberGenerator.new()

func _place(parent:Node3D,f:Transform3D,mat:Dictionary)->void:
	body.place(parent,f,mat.solid,144.)
	bulbs.place(parent,f,mat.bulbs,155.,false)

func polar(angle:float)->Vector3:
	return R*sin(angle)+U*cos(angle)

func _snowflake(o:Vector3,r:float,c:Color,power:float)->void:
	for j in 6:
		var y:=polar(j*PI/3.)
		var x:=Vector3(y.y,-y.x,0)
		body.rod(o,o+y*r,r*.061,c,power,5)
		for s:int in [-1,1]:
			var a:=o+y*(r*.553)
			var b:=a+(y*.267+x*(s*.244))*r
			body.rod(a,b,r*.046,c,power,5)

func _medal(o:Vector3,level:int)->void:
	var r:=.437
	for j in 6:
		var a:=polar(j*PI/3.)
		var b:=polar((j+1)*PI/3.)
		var left:=o+a*r
		var right:=o+b*r
		body.quad(left-B*.107,right-B*.107,right+B*.107,left+B*.107,DARK,.0,.73)
		for s:int in [-1,1]:
			var p:=o+B*s*.107
			var e:=p+a*r
			var f:=p+b*r
			var g:=p+a*r*.797
			var h:=p+b*r*.797
			body.quad(e,f,h,g,BRASS if level!=1 else DARK,.037,.89)
			body.rod(e,f,.012,EDGES,.102,5,.96)
			if not level:body.tri(p+B*s*.139,g,h,BRASS if j%2==0 else EDGES,.137,.987)
			elif level==1:body.tri(p,g,h,DARK)
			else:
				var m:=p+(a+b)*r*.333
				body.tri(p,g,m,WHITE,1.96)
				body.tri(p,h,m,BLUE,1.536)
				body.tri(g,h,m,COLD,3.075)
				for tip in [p,g,h]:body.rod(m+B*(s*.009),tip+B*(s*.009),.011,DARK,.04,4)
				body.rod(p+B*s*.012,h+B*s*.012,.012,DARK,.03,4)
	for s:int in [-1,1]:
		var p:=o+B*(s*.139)
		if level:
			if level==1:_snowflake(p,.334,WHITE,4.27)
			bulbs.glow(p+B*.038*s,COLD,.71,.605,.183)
		for j in 3:
			var a:=polar(j*TAU/3+.507)*.338
			body.bead(p+a,.0235,EDGES,.036,6,.83)

func _wing(o:Vector3,span:Vector3,bulge:float)->void:
	var cross:=Vector3(span.y,-span.x,0).normalized()
	var prev:=o
	var back:=o
	for j in range(1,14):
		var t:=j/13.
		var arc:=sin(PI*t)
		var m:=o+span*(1.-pow(1.-t,1.502))+cross*(arc*bulge*.4)+B*(arc*.045)
		var left:=m+cross*(bulge*pow(arc,.86))
		var right:=m-cross*(bulge*pow(arc,.686))
		if j==1:body.tri(prev,left,right,EDGES,.291,.827)
		elif j==13:body.tri(prev,left,back,EDGES,.291,.827)
		else:body.quad(prev,left,right,back,EDGES,.291,.827)
		for edge in [[left,prev],[right,back]]:
			body.rod(edge[0],edge[1],.0155,AMBER,3.27,5,.361)
			bulbs.glow(edge[0],AMBER,.216,.397,.079)
		prev=left
		back=right
	body.rod(o,prev,.012,BRASS,.25,5,.811)

func _dragonfly(o:Vector3,angle:float,two_sides:bool)->void:
	var y:=polar(angle)
	var x:=Vector3(y.y,-y.x,0)
	body.shaft(o-U*.014-y*.513,o+y*.113,.018,.036,AMBER,3.341,6,.43)
	body.bead(o+y*.154,.05,AMBER,3.66,8,.35)
	for s:int in ([-1,1] if two_sides else [1]):
		_wing(o,x*s*.837+y*.358,.116)
		_wing(o,x*s*.628-y*.151,.092)
	bulbs.glow(o,AMBER,.496,.965,.126)

func arch(parent:Node3D,f:Transform3D,mat:Dictionary,h:PackedFloat32Array)->void:
	# Two separately levelled plinths support a shared metal arch. Keep
	# the opening horizontal even where the path has a transverse slope.
	var base:=maxf(h[0],h[1])+.291
	for s:int in [-1,1]:
		var x:=R*(s*2.162)
		var y:=h[0 if s<0 else 1]
		body.shaft(x+U*(y-.291),x+U*(y+.302),.659,.659,ENAMEL,.036,6,.31,true)
		body.shaft(x+U*(y+.296),x+U*(y+.327),.676,.672,WHITE,.046,6,.127,true)
		body.box(x+U*((base+y)*.5+1.102),Vector3(.14,1.76+base-y,.148),METAL,.05,.694)
		for j in 3:
			_medal(x+U*(base+.477+j*.673-(base-.291-y)*(1.-.5*j))+R*(s*(.349 if j==1 else 0.)),j)
		var support:=x+U*(base+.189)
		body.rod(support,support+U*1.738,.079,BRASS,.044,8,.591)
	var mid:=U*(base+1.217)
	for i in 38:
		var u:=polar(lerpf(-1.309,1.309,i/38.))
		var v:=polar(lerpf(-1.309,1.309,(i+1)/38.))
		for s:int in [-1,1]:
			var o:=mid+B*(.097*s)
			for r:float in [2.148,2.351]:
				body.rod(o+u*r,o+v*r,.018,BRASS,.774,6,.692)
			body.rod(o+u*2.148,o+u*2.35,.007,EDGES,.273,4)
		body.rod(mid+u*2.24-B*.113,mid+u*2.24+B*.113,.012,BRASS,.281,4)
		var p:=mid+u*(2.37 if i%4==0 else 2.24)
		body.bead(p,.026,WHITE,3.673,5)
		bulbs.glow(p,WARM,.237,.912,.108)
	_dragonfly(mid+polar(-.619)*2.258+B*.174,-.587,true)
	_dragonfly(mid+polar(.188)*2.135+B*.171,-1.207,false)
	_dragonfly(mid+polar(.829)*2.124+B*.171,-.782,false)
	_place(parent,f,mat)

func _petal(yaw:float,open:bool)->void:
	var x:=Vector3(sin(yaw),0,cos(yaw))
	var y:=U
	var z:=x.cross(y)
	var stem:=U*.231+x*.173
	var span:=1.133 if open else .894
	var height:=2.309 if open else 1.708
	var low:=stem
	var high:=stem
	var prev:=stem
	var outline:=EDGES if open else MINT
	var strength:=.554 if open else 3.149
	for j in range(1,21):
		var s:=j/20.
		var center:=stem+x*(span*s)+z*(sin(PI*s)*.113)
		var lower:=center+y*(pow(s,.53)*height*smoothstep(.242,1.311,s))
		var upper:=center+y*(pow(s,.43)*height)
		lower.y+=s*s*height*.205
		if j==20:lower=upper
		if not open:
			if j==1:body.tri(stem,upper,lower,Color("c5ee92"),.522)
			elif j==20:body.tri(low,high,lower,ENAMEL,.569)
			else:body.quad(low,high,upper,lower,Color("caee98"),.464)
			var vein:=lower.lerp(upper,.423)
			if j<12:
				body.rod(prev,vein,.016,MINT,1.341,5)
				prev=vein
		body.rod(low,lower,.018,outline,strength,6,.426)
		body.rod(high,upper,.019,outline,strength,6,.426)
		if j%2==1:
			var segment:=upper-lower
			body.rod(lower+z*.016,upper+z*.016,.0045,METAL,.146,4)
			var count:=maxi(1,floori(segment.length()/.147))
			for k in count:
				var p:=lower+segment*((k+.38)/count)+z*.037
				bulbs.glow(p,WHITE,.099,.612,.112)
		if not open:
			bulbs.glow(lower,MINT,.302,.497,.085)
			bulbs.glow(upper,MINT,.302,.497,.085)
		low=lower
		high=upper

func flower(parent:Node3D,f:Transform3D,mat:Dictionary)->void:
	body.shaft(-U*.136,U*.205,1.071,1.071,ENAMEL,.182,32,.31,true)
	body.shaft(U*.198,U*.219,1.08,1.08,WHITE,.153,32,.529,true)
	for j in 8:_petal(j*PI*.25,j%2==0)
	for i in 11:
		var az:=i*TAU/11.
		var dir:=R*sin(az)+B*cos(az)
		var base:=dir*.129+U*.216
		var point:=base+dir*(.124+.097*sin(1.761*i))+U*(1.986+.373*sin(3.627*i))
		body.rod(base,point,.012,EDGES,.36,6,.73)
		body.rod(point-U*.071,point,.023,BRASS,.446,6,.73)
		body.bead(point+U*.033,.064,WHITE,3.461,8)
		bulbs.glow(point+U*.057,WHITE,.394,.578,.156)
	bulbs.glow(U*.301,MINT,1.18,.647,.182)
	_place(parent,f,mat)

func curtain(parent:Node3D,f:Transform3D,mat:Dictionary)->void:
	# Two bays of the slatted timber screen with a walk-through opening.
	const WOOD:=Color("96603d")
	const STEEL:=Color("51413b")
	rng.seed=160723
	for side:int in [-1,1]:
		var origin:=R*(side*3.223)
		for j in 24:
			var p:=origin+R*((j-11.5)*.181)
			body.box(p+U*1.217,Vector3(.107,3.502,.142),WOOD*rng.randf_range(.837,1.124))
		for y:float in [.154,.937,2.77]:
			body.box(origin+U*y-B*.108,Vector3(4.309,.145,.095),WOOD)
		for j in 4:
			var p:=origin+R*((j-1.5)*1.411)
			body.box(p+U*1.548-B*.288,Vector3(.098,4.149,.133),STEEL,.0,.528)
		for i in 63:
			var a:=origin+R*((i-31)*.069)+U*2.914+B*rng.randf_range(.157,.37)
			var prev:=a
			var count:=rng.randi_range(16,25)
			var height:=rng.randf_range(1.639,2.375)
			for k in count:
				var t:=(k+1.)/count
				var p:=a-U*(height*t+rng.randf_range(-.033,.033))+R*(.062*sin(t*4.86+i*1.58))
				var c:=WARM.lerp(AMBER,rng.randf_range(.077,.762))
				if (k+1)%5==0 or k==count-1:
					body.rod(prev,p,.0038,Color("a79672"),.196,3)
					prev=p
				bulbs.glow(p,c,rng.randf_range(.094,.181),rng.randf_range(.421,1.021),.102)
				if k%6==0:body.bead(p,.014,c,2.441,5)
	body.box(U*2.965,Vector3(10.906,.153,1.134),STEEL)
	for j in 3:
		body.box(U*(3.174+j*.219),Vector3(10.731,.11,.102),WOOD)
	_place(parent,f,mat)

func stage(parent:Node3D,f:Transform3D,mat:Dictionary)->void:
	# The blue and white row sits just ahead of the year-round backdrop.
	body.box(Vector3(.0,1.197,-3.762),Vector3(11.489,.432,.043),Color("4386b1"),.557)
	for i in 19:
		var o:=Vector3((i-9)*.595,1.215,-3.661)
		_snowflake(o,.202,COLD if i%2 else BLUE,2.164)
		bulbs.glow(o+B*.034,BLUE,.581,.574,.113)
	_place(parent,f,mat)

func _board(origin:Vector3,x:Vector3,profile:Array,color:Color,thick:=.012)->void:
	# Slotted painted plywood. Close the edges so each panel has thickness
	# even when viewed straight along the longitudinal axis.
	var z:=x.cross(U)*thick*.5
	var contour:=PackedVector2Array()
	var p:=PackedVector3Array()
	for i in range(0,profile.size(),2):
		var a:=Vector2(profile[i],profile[i+1])
		contour.append(a)
		p.append(origin+x*a.x+U*a.y)
	var indices:=Geometry2D.triangulate_polygon(contour)
	for i in range(0,indices.size(),3):
		var a:=p[indices[i]]
		var b:=p[indices[i+1]]
		var c:=p[indices[i+2]]
		body.tri(a+z,b+z,c+z,color,.175,.041)
		body.tri(a-z,c-z,b-z,color,.175,.041)
	for i in p.size():
		var a:=p[i-1]
		var b:=p[i]
		body.quad(a-z,b-z,b+z,a+z,WHITE,.059)

func _rib(o:Vector3,x:Vector3,width:float,height:float)->void:
	var last:=o+U*height
	for j in 16:
		var az:=(j+1)*TAU/16.
		var p:=o+x*(sin(az)*width)+U*(cos(az)*height)
		body.tri(o,last,p,ENAMEL,.161)
		body.rod(last,p,.009,WHITE,.088,4)
		last=p

func _antler(o:Vector3,x:Vector3)->void:
	var shape:=[.0,.0,.074,.072,.149,.153,.191,.297,.213,.276,.196,.181,
		.25,.182,.391,.236,.453,.365,.514,.547,.53,.694,.553,.702,.566,.645,
		.544,.481,.628,.529,.69,.677,.712,.731,.73,.697,.711,.603,.678,.497,
		.756,.516,.832,.503,.806,.482,.695,.455,.611,.434,.562,.389,.52,.314,
		.568,.317,.682,.407,.712,.395,.689,.357,.604,.288,.448,.226,.312,.164,.135,.093,.081,.0]
	_board(o,x,shape,ENAMEL,.023)
	var z:=x.cross(U)
	_board(o+x*.381+U*.213,z,[.0,.0,.095,.117,.127,.263,.152,.306,.16,.245,.132,.113,.19,.149,.271,.243,.281,.217,.25,.143,.137,.071,.016,-.016],ENAMEL,.017)

func _village()->void:
	# The two cut-paper winter landscapes are viewed from either side.
	body.box(U*1.229,Vector3(1.151,.41,.243),Color("6fa9db"),.682)
	for s:int in [-1,1]:
		var f:=U*1.231+B*(s*.148)
		body.box(f+U*.206,Vector3(1.197,.02,.146),WHITE,.364)
		body.box(f-U*.207,Vector3(1.197,.022,.146),WHITE,.418)
		for j in 5:
			var p:=f+R*((j-2)*.137)-U*(.101+.016*cos(2.415*j))
			var c:=WHITE.lerp(BLUE,j*.097)
			body.box(p,Vector3(.123,.105,.012),c,.643)
			body.tri(p+R*.079+U*.047,p+U*.138,p-R*.079+U*.047,WHITE,1.354)
			body.box(p+B*s*.009,Vector3(.021,.088,.009),Color("86b3ce"),.448)
			for i in 2:
				body.box(p+R*(.034-i*.067)+B*(s*.008),Vector3(.026,.037,.006),WARM,2.211)
		for j in 13:
			var p:=f+R*((j-6)*.081)-U*.193+B*(s*(.026 if j%2 else .037))
			var h:float=(.106+.022*abs(j-6))*(.793+.277*sin(3.683*j))
			if j in [1,11,0,12]:h=.311+.048*sin(3.47*j)
			for k in 3:
				var a:=p+U*(h*k*.217)
				var d:=R*(h*(.319-.057*k))
				body.tri(a+d,a-d,a+U*h*.542,ENAMEL if j%2 else BLUE,.813 if j%2==0 else .981)
			body.bead(p+U*.024,.049,COLD,.995,5)
		for j in 11:
			var p:=f+R*((j-5)*.094)+U*(.116+.037*sin(4.115*j))
			if j%2:_snowflake(p,.032,WHITE,1.346)
			else:body.bead(p,.011,WHITE,2.211,5)
		for j in 5:
			var p:=f+R*((j-2)*.231)-U*.144+B*(s*.076)
			bulbs.glow(p,COLD,.279,.451,.059)

func reindeer(parent:Node3D,f:Transform3D,mat:Dictionary)->void:
	body.box(U*.031,Vector3(1.61,.072,.606),ENAMEL,.069)
	body.box(U*1.021,Vector3(1.217,.025,.453),WHITE,.129)
	body.box(U*1.443,Vector3(1.261,.019,.459),WHITE,.129)
	for i in 3:
		var z:=B*((i-1)*.142)
		_board(z,R,[-.67,1.111,-.499,1.065,.51,1.06,.617,1.028,.413,.896,.203,.816,-.134,.779,-.407,.818,-.6,.889],ENAMEL)
		_board(z,R,[-.574,1.003,-.684,1.114,-.764,1.267,-.911,1.594,-.919,1.743,-.811,1.804,-.689,1.653,-.564,1.53,-.351,1.441,-.541,1.438],WHITE)
	for s:int in [-1,1]:
		var o:=B*(s*.17)
		_board(o,R,[-.61,1.069,-.656,.942,-.544,.646,-.514,.421,-.513,.14,-.558,.054,-.407,.054,-.423,.089,-.424,.323,-.396,.649,-.433,.832,-.34,.919,-.298,1.028],ENAMEL,.021)
		var rear:=[.281,1.019,.31,.858,.391,.681,.521,.545,.493,.344,.441,.214,.433,.12,.362,.054,.482,.05,.535,.129,.682,.55,.609,.87,.572,1.019]
		if s<0:rear=[.42,1.018,.397,.853,.547,.683,.683,.583,.695,.138,.642,.057,.764,.056,.771,.148,.781,.631,.626,.754,.636,1.019]
		_board(o,R,rear,ENAMEL,.024)
		body.box(o+R*(-.471)+U*.471,Vector3(.018,.802,.112),WHITE,.071)
	_rib(R*.553+U*1.124,B,.23,.337)
	_rib(R*.656+U*1.154,B,.177,.263)
	_rib(-R*.568+U*1.187,B,.244,.319)
	_board(R*.626+U*1.424,R,[0,0,.127,-.05,.239,-.165,.293,-.274,.278,-.381,.219,-.342,.088,-.187],WHITE,.023)
	var head:=Vector3(-.879,1.748,.093)
	var face:=Vector3(-.588,.0,.809)
	var cross:=U.cross(face)
	for j in 4:
		var p:=head+face*(j*.099)-U*(.022*j*j)
		_rib(p,cross,.182-.022*j,.218-.039*j)
		if j:
			var prev:=head+face*((j-1)*.099)-U*(.022*(j-1)*(j-1))
			var a:=p+U*(.218-.039*j)
			var b:=prev+U*(.218-.039*(j-1))
			body.quad(a-cross*.067,b-cross*.067,b+cross*.067,a+cross*.067,WHITE,.078)
	for s:int in [-1,1]:
		var brow:=head+cross*(s*.147)+face*.102+U*.042
		var nose:=head+face*.302+cross*(s*.065)-U*.177
		body.rod(brow+U*.012,brow-U*.016,.013,Color("858b86"),.074,5)
		body.rod(nose+U*.022,nose-U*.021,.009,Color("717e7c"),.053,5)
		body.rod(head+cross*(s*.167),head+face*.251+cross*(s*.113)-U*.132,.009,WHITE,.072,5)
		var p:=head+cross*(s*.113)+U*.156
		_antler(p,cross*s)
		_board(p-U*.051,cross*s,[.0,.0,.093,.088,.218,.147,.297,.149,.261,.052,.167,-.017,.082,-.034],ENAMEL,.018)
		_board(p-U*.048+face*.013,cross*s,[.12,.025,.183,.072,.24,.093,.203,.043],Color("9faead"))
	_village()
	_place(parent,f,mat)
