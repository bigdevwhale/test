extends Control
## Quick marginal drawings, in pencil, lake blue and a single ochre wash.
## No painter's canvas or player photograph is used to preview a locked page.
const S:=preload("res://game/ui/summer.gd")
const INK:=Color("3a4242")
const COOL:=Color("467073")
const ROSE:=Color("9d452d")
const HONEY:=Color("e0a455")
const LIGHT:=Color("f7ead1")
var kind:=-1
var rng:=RandomNumberGenerator.new()

func _init()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(640.,412.)

func stroke(a:Vector2,b:Vector2,colour:=INK,w:=1.6)->void:
	var v:=a.direction_to(b)
	var p:=v.orthogonal()
	for n in 2:
		var line:=PackedVector2Array()
		var count:=maxi(2,ceili(a.distance_to(b)/9.))
		for k in count+1:
			var t:=float(k)/count
			var q:=a.lerp(b,t)+p*rng.randf_range(-.71,.71)
			if k in [0,count]:q+=v*rng.randf_range(-2.1,2.1)
			line.append(q)
		draw_polyline(line,Color(colour,colour.a*(.78 if n==0 else .44)),w*(.94 if n==0 else .58),true)

func line(x:float,y:float,a:float,b:float,c:=INK,w:=1.65)->void:
	stroke(Vector2(x,y),Vector2(a,b),c,w)

func ring(center:Vector2,r:float,colour:=INK,w:=1.53)->void:
	for j in 3:
		draw_arc(center+Vector2(rng.randf_range(-.81,.81),rng.randf_range(-.61,.64)),r+rng.randf_range(-.51,.7),.0,TAU,90,Color(colour,.51),w*.76,true)

func patch(points:Array,colour:Color,w:=1.64)->void:
	var path:=PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(path,colour)
	for i in path.size():stroke(path[i-1],path[i],INK,w)

func hatch(r:Rect2,c:=INK,step:=5.)->void:
	var n:=0.
	while n<r.size.x+r.size.y*.32:
		var a:=r.position+Vector2(minf(r.size.x,n),maxf(.0,n-r.size.x)/.32)
		var b:=r.position+Vector2(maxf(.0,n-r.size.y*.32),minf(r.size.y,n/.32))
		if a.distance_to(b)>1.:draw_line(a,b,Color(c,rng.randf_range(.15,.43)),rng.randf_range(.65,1.71),true)
		n+=rng.randf_range(.75,1.37)*step

func wheel(c:Vector2,r:float)->void:
	for k in 3:ring(c,r-k*5.,COOL if k==1 else INK,1.5)
	for k in 24:
		var u:=Vector2.from_angle(k*TAU/24.)
		var p:=c+u*r
		draw_line(c,p,Color(INK,.68),1.25,true)
		var f:=Vector2.from_angle((k-1)*TAU/24.)
		draw_line(c+u*(r-10.),c+f*r,Color(INK,.69),1.,true)
		if k%2!=0:continue
		draw_line(p,p+Vector2(0,12),INK,1.5,true)
		draw_circle(p+Vector2(0,12),9.,ROSE if k%4==0 else COOL,true,-1.,true)
		draw_rect(Rect2(p.x-5.,p.y+8.,10.,5.),LIGHT)
		draw_line(p+Vector2(-10.,9.),p+Vector2(10.,9.),INK,1.,true)
	for s in [-1,1]:
		stroke(c,c+Vector2(s*.43*r,r*1.23),INK,5.)
		stroke(c,c+Vector2(s*.38*r,r*1.23),COOL,2.1)
	draw_circle(c,12.,ROSE,true,-1.,true)
	draw_circle(c,6.,LIGHT,true,-1.,true)

func lighthouse(x:float,y:float,s:float)->void:
	var old:=size/Vector2(640.,412.)
	draw_set_transform(Vector2(x,y)*old,.0,old*s)
	patch([-34,0,-18,-172,18,-172,34,0],LIGHT)
	for i in 3:
		var h:float=i*56.
		var r:=34.-h*.092
		patch([-r,-h,r,-h,r-3.,-h-28.,3.-r,-h-28.],Color("c5603e"))
		draw_rect(Rect2(-4.,-h-46.,8.,12.),INK)
	hatch(Rect2(7.,-172.,13.,172.),INK,3.)
	patch([-21,-172,-21,-212,21,-212,21,-172],HONEY)
	for i in 5:line(i*10.-20.,-179.,i*10.-20.,-213.)
	patch([-35,-211,0,-238,35,-211],COOL)
	line(.0,-236.,.0,-252.,INK,2.)
	line(-31.,-172.,31.,-172.,INK,4.)
	for i in 9:line(i*7.5-30.,-171.,i*7.5-30.,-185.,INK,1.)
	line(-30.,-185.,30.,-185.)
	draw_set_transform(Vector2.ZERO,.0,old)

func grove(x:float,y:float,r:float)->void:
	for j in 18:
		var p:=Vector2(x,y)+Vector2.from_angle(rng.randf()*TAU)*r*rng.randf()
		var q:=r*rng.randf_range(.29,.57)
		var c:=Color(COOL.lerp(INK,rng.randf()),rng.randf_range(.07,.34))
		draw_circle(p,q,c,true,-1.,true)
		draw_arc(p,q,rng.randf_range(.0,3.),rng.randf_range(3.,6.2),16,c,1.,true)

func horizon()->void:
	var sun:=Vector2(416.,144.)
	for j in 13:
		var radius:=rng.randf_range(89.,101.)
		draw_circle(sun+Vector2.from_angle(j*2.39)*2.,radius,Color(HONEY,.076),true,-1.,true)
	for j in 170:
		var x:=rng.randf_range(45.,576.)
		var y:=rng.randf_range(296.,391.)
		var length:=rng.randf_range(6.,88.)
		var c:=HONEY if absf(x-393.)<43. else COOL
		draw_line(Vector2(x,y),Vector2(x+length,y+rng.randf_range(-1.6,1.6)),Color(c,rng.randf_range(.22,.64)),rng.randf_range(.72,2.4),true)
	var x:=59.
	while x<592.:
		var y:=rng.randf_range(215.,276.)
		var w:=rng.randf_range(13.,48.)
		draw_rect(Rect2(x,y,w,286.-y),Color(COOL,rng.randf_range(.07,.22)))
		hatch(Rect2(x,y,w,286.-y),COOL,4.7)
		draw_line(Vector2(x,y),Vector2(x+w,y),Color(INK,.45),1.45,true)
		x+=w+rng.randf_range(-5.,7.)
	for i in 34:
		grove(rng.randf_range(45.,593.),rng.randf_range(258.,286.),rng.randf_range(10.,28.))
	line(31.,294.,607.,291.,INK,2.)
	for i in 5:
		var a:=rng.randf_range(71.,338.)
		var y:=rng.randf_range(44.,144.)
		line(a,y,a+8.,y+4.,INK,1.)
		line(a+8.,y+4.,a+17.,y-2.,INK,1.)

func pump()->void:
	patch([225,289,301,145,332,145,422,287,389,287,321,182,251,289],COOL)
	patch([124,91,505,162,502,182,120,115],INK)
	patch([93,73,125,81,138,120,119,177,73,169,94,123],ROSE)
	for k in 6:line(80.+k*5.,163.,110.+k*3.,105.,LIGHT,1.)
	line(91.,173.,91.,289.,INK,2.4)
	line(115.,175.,115.,289.,INK,2.4)
	line(492.,177.,476.,247.,INK,7.)
	patch([458,194,511,192,509,272,477,266],ROSE)
	ring(Vector2(478.,242.),12.)
	ring(Vector2(319.,142.),15.,HONEY,5.)
	for i in 12:
		line(159.+i*23.,114.+i*4.4,158.+i*23.,82.+i*4.4,INK,1.)
	line(159.,82.,411.,131.)
	line(197.,286.,541.,286.,INK,4.)

func landmark()->void:
	# Round pavilion, minaret, church kupolas or the station's arched windows.
	if kind==6:
		patch([96,292,96,173,542,173,542,292],LIGHT)
		patch([77,177,114,141,534,141,568,177],COOL)
		for i in 15:
			draw_rect(Rect2(119.+i*28.,187.,17.,54.),COOL)
			line(127.+i*28.,187.,127.+i*28.,241.,LIGHT,1.)
		patch([239,291,239,124,319,76,402,124,402,291],LIGHT)
		patch([217,125,319,60,424,125,399,125,319,79,239,125],ROSE)
		for i in 5:draw_rect(Rect2(263.+i*24.,154.,18.,115.),COOL)
		S.label(self,"ПИСЬМЯНКА",Vector2(320.,137.),16,ROSE,720,false,1,.5)
		return
	if kind==3:
		for x in [174.,203.,270.,362.,438.,467.]:
			line(x,141.,x,290.,COOL,7.)
			patch([x-9.,145.,x-6.,167.,x+6.,167.,x+9.,145.],LIGHT)
		patch([140,148,212,87,315,38,406,77,496,148],Color("72a199"))
		for i in 9:line(172.+i*36.,143.,315.,38.)
		for i in 17:ring(Vector2(189.+i*16.,257.),12.,COOL,1.)
		line(175.,239.,465.,239.,INK,4.)
		line(138.,151.,500.,151.,INK,6.)
		line(140.,290.,502.,290.,INK,5.)
		return
	patch([177,291,177,198,219,173,422,173,469,198,469,291],LIGHT)
	for i in 8:draw_rect(Rect2(200.+i*32.,212.,17.,48.),COOL)
	if kind==4:
		patch([141,291,147,104,181,104,190,291],LIGHT)
		patch([130,105,163,25,196,105],COOL)
		for i in 4:line(152.,139.+i*40.,177.,139.+i*40.,COOL,4.)
		draw_circle(Vector2(320.,169.),85.,COOL,true,-1.,true)
		draw_arc(Vector2(320.,169.),84.,PI,TAU,55,INK,2.7,true)
		draw_rect(Rect2(229.,169.,181.,62.),LIGHT)
		line(228.,168.,411.,169.,INK,6.)
		line(320.,82.,320.,49.,INK,2.)
		draw_arc(Vector2(320.,49.),12.,.01,4.91,22,HONEY,4.1,true)
	else:
		for j in 3:
			var x:float=225.+j*94.
			var y:=106. if j==1 else 148.
			patch([x-28.,277.,x-28.,y,x+28.,y,x+28.,277.],LIGHT)
			patch([x-26.,y,x-36.,y-23.,x-22.,y-40.,x,y-58.,x+21.,y-40.,x+36.,y-23.,x+27.,y],COOL)
			line(x,y-58.,x,y-90.,INK,2.)
			line(x-9.,y-79.,x+9.,y-79.,INK,2.)
			for k in 3:line(x-15.+k*15.,y+17.,x-15.+k*15.,y+54.,COOL,7.)
	hatch(Rect2(366.,196.,85.,89.),INK,5.)

func camera()->void:
	patch([97,156,501,138,572,172,569,307,98,321],Color("544c43"))
	patch([98,134,493,103,572,146,497,172,98,185],LIGHT)
	patch([101,164,293,151,459,146,564,161,562,194,106,210],LIGHT)
	patch([257,153,295,91,378,88,417,146],COOL)
	draw_rect(Rect2(154.,112.,51.,22.),INK)
	draw_rect(Rect2(432.,100.,47.,23.),ROSE)
	draw_circle(Vector2(181.,251.),16.,ROSE,true,-1.,true)
	hatch(Rect2(107.,210.,131.,101.),LIGHT,4.)
	for j in 4:
		var p:=Vector2(327.+8.*j,218.+7.*j)
		draw_circle(p,104.,INK,true,-1.,true)
		ring(p,102.,LIGHT,2.8)
	for r in [96.,91.,71.,66.,57.]:ring(Vector2(351.,239.),r,LIGHT,1.3)
	for j in 58:
		var ray:=Vector2.from_angle(j*TAU/58.)
		draw_line(Vector2(351.,239.)+ray*91.,Vector2(351.,239.)+ray*80.,LIGHT,1.15,true)
	draw_circle(Vector2(351.,239.),55.,COOL,true,-1.,true)
	draw_circle(Vector2(351.,239.),41.,Color("223739"),true,-1.,true)
	draw_circle(Vector2(334.,222.),12.,LIGHT,true,-1.,true)
	S.label(self,"ЛЕТО",Vector2(308.,133.),19,LIGHT,700,false,2)
	draw_arc(Vector2(149.,254.),88.,1.4,4.5,50,INK,5.,true)


func chess()->void:
	# Two pieces on a foreshortened board. The cat stays a surprise.
	for y in 7:
		var y0:=202.+12.*y+1.68*y*y
		var y1:=202.+12.*(y+1)+1.68*(y+1)*(y+1)
		for x in 8:
			var a:float=(x-4)*(41.+y*4.)
			var b:float=(x-4)*(45.+y*4.)
			var p:=PackedVector2Array([Vector2(312.+a,y0),Vector2(353.+a+y*4.,y0),Vector2(357.+b+y*4.,y1),Vector2(312.+b,y1)])
			draw_colored_polygon(p,COOL if (x+y)%2==0 else LIGHT)
			stroke(p[0],p[1],INK,1.)
			stroke(p[0],p[3],INK,1.)
	line(36.,368.,586.,368.,INK,2.4)
	line(41.,374.,582.,374.,INK,3.)
	patch([183,296,197,269,206,182,193,169,193,123,207,123,207,140,225,140,225,123,240,123,240,140,256,140,256,123,272,123,272,169,260,184,268,267,282,296],LIGHT)
	hatch(Rect2(210.,182.,26.,80.),INK,3.)
	for y in [169.,182.,264.,270.,289.]:line(197.,y,269.,y,INK,2.)
	patch([344,268,363,254,380,171,343,94,384,119,397,66,417,119,459,94,426,171,437,254,454,268],Color("344a48"))
	for p in [Vector2(343.,94.),Vector2(397.,66.),Vector2(459.,94.)]:
		draw_circle(p,12.,ROSE,true,-1.,true)
		ring(p,12.,INK,1.)
	line(393.,49.,402.,32.,ROSE,2.)
	line(368.,64.,351.,52.,ROSE,2.)
	line(426.,66.,451.,50.,ROSE,2.)
	for y in [165.,173.,251.,264.]:line(365.,y,440.,y,ROSE,4.)
	hatch(Rect2(381.,179.,20.,71.),LIGHT,4.)

func paper_boats()->void:
	for u:Vector2 in [Vector2(149.,336.),Vector2(238.,361.),Vector2(426.,350.)]:
		var a:=u.x
		var b:=u.y
		patch([a-28.,b-7.,a,b-39.,a+21.,b-2.],LIGHT)
		patch([a,b-39.,a,b-3.,a+25.,b-4.],HONEY)
		patch([a-42.,b-18.,a,b-5.,a+43.,b-15.,a+19.,b+4.,a-21.,b+2.],LIGHT)
		line(a-35.,b-11.,a-4.,b+1.,ROSE,1.)

func _draw()->void:
	rng.seed=120796+kind*43
	draw_set_transform(Vector2.ZERO,.0,size/Vector2(640.,412.))
	if kind==7:
		camera()
		return
	if kind==8:
		chess()
		return
	horizon()
	match kind:
		-1:
			wheel(Vector2(192.,170.),99.)
			lighthouse(463.,295.,.91)
		0:wheel(Vector2(307.,145.),120.)
		1:lighthouse(339.,294.,1.)
		2:pump()
		9:
			lighthouse(356.,284.,1.)
			paper_boats()
		_:landmark()
	for x in [55.,588.]:
		var h:=rng.randf_range(112.,159.)
		line(x,322.,x+4.,310.-h,INK,3.)
		for k in 7:grove(x+rng.randf_range(-18.,21.),rng.randf_range(301.-h,370.-h),rng.randf_range(14.,42.))
