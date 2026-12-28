extends "res://game/detail.gd"
## Four surviving sheet-metal and wire reliefs. Local XY is measured on the
## plane of each gable. Narrow brackets separate ironwork from the brick.
const PATINA:=Color("594b3d")
const GREEN:=Color("46764a")
const WHITE:=Color("d9d4c6")
const BRASS:=Color("ab8744")
const OXIDE:=Color("784225")
const SLATE:=Color("373640")
var wall:Transform3D

func decorate(f:Transform3D,number:int)->void:
	if t.restoring:return
	wall=f.translated_local(Vector3(0,0,.219))
	match number:
		1:
			star(Vector2(-1.35,15.004),.44)
			star(Vector2(1.34,15.37),.469)
			star(Vector2(.74,14.17),.326,.714)
			woman(Vector2(-.471,14.),1.)
			woman(Vector2(.491,9.788),-1.)
			for p in [Vector2(1.19,12.83),Vector2(1.61,12.06),Vector2(.44,10.75),Vector2(-.401,10.32),Vector2(-1.29,9.12),Vector2(-1.52,8.234),Vector2(-1.,7.126)]:
				flower(p)
		3:
			dove()
		5:
			wall=wall.translated_local(Vector3(4.684,0,0))
			sprig()
		7:
			wildlife()

func point(p:Vector2,depth:=.0)->Vector3:
	return wall*Vector3(p.x,p.y,depth)

func brace(p:Vector2,radius:=.028)->void:
	var v:=point(p)
	rod(v-wall.basis.z*.236,v+wall.basis.z*.016,radius,OXIDE,"steel",7)

func line_(path:Array,width:=.032,c:=PATINA,d:=.0)->void:
	var pts:=PackedVector3Array()
	for p in path:pts.append(point(p,d))
	pipe(pts,width,c,"enamel",7)

func arc(a:Vector2,b:Vector2,c:Vector2,d:Vector2,r:=.037,col:=PATINA,z:=.0)->void:
	var path:=[]
	for i in 12:path.append(a.bezier_interpolate(b,c,d,i/11.))
	line_(path,r,col,z)

func loop_(p:Vector2,w:float,h:float,tilt:=.0,r:=.037,c:=PATINA)->void:
	var path:=[]
	for i in 23:
		var theta:=i*TAU/22.
		path.append(p+Vector2(w*cos(theta),h*sin(theta)).rotated(tilt))
	line_(path,r,c,.021)

func star(p:Vector2,w:float,tilt:=0.)->void:
	var path:=[]
	for j in 9:path.append(p+Vector2.from_angle(tilt+PI*j*.25)*w*(.188 if j%2 else 1.))
	line_(path,.026)
	for i in 2:line_([path[i*2],path[i*2+4]],.019)
	brace(p)

func leaf_(start:Vector2,axis:Vector2,width:float,c:Color,fold:=.112)->void:
	var v:=axis.orthogonal().normalized()
	var tip:=point(start+axis,.125)
	var root:=point(start)
	var mid:=point(start+axis*.529,fold)
	for s in [-1,1]:
		var inner:=point(start+axis*.267+v*width*s*.814,.04)
		var outer:=point(start+axis*.665+v*width*s,.081)
		var loop:=[root,inner,outer,tip]
		if s==1:loop.reverse()
		for k in 3:
			var a:Vector3=loop[k]
			var b:Vector3=loop[k+1]
			var col:Color=c.lightened(.11) if s==1 else c.darkened(.11)
			t.quad("enamel",mid,a,b,b,col,Rect2(0,0,.6,.44))
			t.quad("enamel",mid,b,a,a,col,Rect2(0,0,.6,.44))
	line_([start,start+axis*.87],.012,c,.041)

func sprig()->void:
	var a:=Vector2(-.574,13.787)
	var b:=Vector2(.327,14.173)
	var c:=Vector2(-.922,11.67)
	var d:=Vector2(.913,11.56)
	var e:=Vector2(-.755,9.206)
	for pair in [[a,Vector2(-.504,8.112)],[b,Vector2(.337,6.41)],[c,Vector2(-.919,9.23)],[d,Vector2(.888,10.293)],[e,Vector2(-.769,7.99)]]:
		line_(pair,.047,GREEN)
		brace(pair[0])
		brace(pair[1])
	for i in [8.073,9.205,10.232]:
		line_([Vector2(-1.05,i),Vector2(1.113 if i>8.3 else .336,i)],.034,GREEN)
	for q in [[.33,12.94,.557,.759],[-.562,11.62,-.403,.831],[.334,10.34,.53,.604],[.315,7.281,-.448,.625],[.338,7.051,.543,.615]]:
		leaf_(Vector2(q[0],q[1]),Vector2(q[2],q[3]),.144,GREEN)
	for p in [a,b,c,d,e]:
		var scale_:float=.927 if p==a else .66
		var colour:Color=BRASS if p==d else WHITE
		for i in 6:
			var theta:float=i*TAU/6.+p.y
			var dir:=Vector2.from_angle(theta)
			leaf_(p,dir*.637*scale_,.21*scale_,colour,.194)
			var tip:=point(p+dir*.626*scale_,.236)
			rod(point(p+dir*.129,.151),tip,.017,colour)
			ball(tip,Vector3.ONE*.042,BRASS,"enamel",6)
		var post:=point(p,.18)
		rod(post,post+wall.basis.z*.194,.136*scale_,BRASS,"enamel",9,.113*scale_)
		ring(point(p,.39),wall.basis.z,.101*scale_,.029,OXIDE)

func flower(p:Vector2)->void:
	brace(p)
	for i in 7:
		var v:=p+Vector2.from_angle(i*TAU/7)*.178
		loop_(v,.088,.088,0,.021)
		loop_(v,.053,.049,0,.012)
	loop_(p,.106,.106,.0,.035)

func woman(p:Vector2,s:float)->void:
	loop_(p,.137,.188,.35*s,.021)
	loop_(p+Vector2(0,.121),.168,.085,.114*s,.022)
	brace(p)
	for i in 4:
		var y:=i*.068
		arc(p+Vector2(-1.084*s,-.067-y),p+Vector2(-.427*s,-.984-y),
			p+Vector2(-.483*s,.214-y),p+Vector2(.196*s,-.488-y),.019)
		arc(p+Vector2(.113*s,-.421-y),p+Vector2(.872*s,.021-y),
			p+Vector2(1.012*s,-.771-y),p+Vector2(1.676*s,-.674-y),.02)
		arc(p+Vector2(.461*s,-.734-y),p+Vector2(.123*s,-1.167-y),
			p+Vector2(-.921*s,-1.35-y),p+Vector2(-1.147*s,-1.616-y),.021)
		arc(p+Vector2(-1.21*s,-2.085-y),p+Vector2(-.581*s,-1.797-y),
			p+Vector2(.023*s,-2.887-y),p+Vector2(1.361*s,-2.543-y),.021)
	for i in 6:
		var k:=i*.41
		arc(p+Vector2(.572*s,-.732),p+Vector2(.77*s,-1.374),
			p+Vector2((k*.81-1.071)*s,-1.624),p+Vector2((k-1.023)*s,-2.427),.014)
		loop_(p+Vector2((.421-.111*i)*s,-.972-.23*i),.071,.068,0,.018)
	brace(p-Vector2(0,2.526))

func dove()->void:
	for s in [-1.,1.]:
		for i in 3:
			arc(Vector2(.31*s+i*.117*s,7.61),Vector2(2.5*s,8.9),
				Vector2(.12*s+i*.43*s,9.58),Vector2(1.22*s,11.64),.075,SLATE)
			arc(Vector2(.97*s,11.62),Vector2(1.63*s,12.41),
				Vector2(1.46*s,13.83),Vector2(.18*s,13.84),.023)
		arc(Vector2(.227*s,14.036),Vector2(1.57*s,14.36),
			Vector2(1.31*s,13.85),Vector2(1.44*s,12.892),.071)
		brace(Vector2(s*1.082,8.821))
		brace(Vector2(s*1.09,13.93))
	loop_(Vector2(0,13.79),.251,.182,0,.045)
	loop_(Vector2(.27,11.94),.167,.151,0.,.037)
	line_([Vector2(.386,11.991),Vector2(.633,11.86),Vector2(.423,11.863)])
	arc(Vector2(.41,11.88),Vector2(.848,10.352),Vector2(-1.5,10.58),Vector2(-.72,9.091))
	for i in 4:
		var h:=i*.23
		arc(Vector2(.168,11.89-h*.843),Vector2(-.182,11.98-h),
			Vector2(-.47,11.32-h),Vector2(-1.154,12.09-h*.69),.042)
		arc(Vector2(-1.153,12.09-h*.69),Vector2(-1.,11.253-h*.732),
			Vector2(.023,11.42-h*.69),Vector2(.128,11.35-h*.801),.025)
	for i in 5:
		loop_(Vector2(-.16,10.198-i*.302),.549-.059*i,.16,-.28,.036)
	loop_(Vector2(.611,9.026),.137,.151,0,.031)
	brace(Vector2(0,10.274))

func wildlife()->void:
	loop_(Vector2(1.08,14.804),.286,.229,0,.088,SLATE)
	for d in [Vector2(-2.31,.0),Vector2(-1.326,-.482),Vector2(-.408,-1.45)]:
		var p:=Vector2(1.065,14.84)
		var v:Vector2=d.orthogonal().normalized()*.163
		line_([p,p+d+v,p+d-v,p],.026,SLATE)
		leaf_(p+d,-d*.391,.131,SLATE)
	brace(Vector2(1.08,14.804))
	# Hare, a half sun, then the open curves of the elk and its antlers.
	loop_(Vector2(-.451,11.891),.826,.267,.146,.069,SLATE)
	loop_(Vector2(.55,12.342),.149,.209,.118,.049,SLATE)
	for s in [-1.,1.]:
		leaf_(Vector2(.53,12.484),Vector2(s*.167,.423),.068,SLATE)
		arc(Vector2(.516,12.385),Vector2(.12,12.283),Vector2(.262,11.64),
			Vector2(.696,11.664+s*.076),.038,SLATE)
	line_([Vector2(-1.047,11.855),Vector2(-1.414,11.461),Vector2(-.317,11.508)],.071,SLATE)
	brace(Vector2(-.451,11.898))
	arc(Vector2(.281,10.31),Vector2(.334,11.04),Vector2(1.321,11.091),Vector2(1.404,10.31),.079,SLATE)
	line_([Vector2(.281,10.31),Vector2(1.848,10.31)],.046,SLATE)
	brace(Vector2(.721,10.31))
	arc(Vector2(-1.43,7.26),Vector2(-1.211,8.629),Vector2(-.46,7.647),Vector2(1.473,8.376),.076,SLATE)
	loop_(Vector2(.839,7.659),.61,.39,.721,.107,SLATE)
	loop_(Vector2(-.768,7.714),.373,.174,.27,.078,SLATE)
	for j in 3:
		arc(Vector2(-.718,7.728),Vector2(-.831,8.48),Vector2(-.087,8.093),Vector2(.626+j*.29,8.713),.043,SLATE)
	for j in 6:leaf_(Vector2(j*.416-1.22,8.36),Vector2((j-2.5)*.167,.356),.087,SLATE)
	for x in [-.189,.071,.778,1.091]:
		arc(Vector2(x,7.529),Vector2(x-.232,7.103),Vector2(x+.382,7.227),
			Vector2(x+.021,6.641),.043,SLATE)
	line_([Vector2(-1.413,6.703),Vector2(1.35,6.703)],.066,SLATE)
	brace(Vector2(.782,7.886))
