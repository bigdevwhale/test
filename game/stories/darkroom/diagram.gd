extends Control
## One pencil sketch on four photo backs. The texture gets cut up only after drawing.
const S=preload("res://game/ui/summer.gd")
const BLUE:=Color("2b4856")
const RED:=Color("a6432e")
const FAINT:=Color("71654869")
const PALE:=Color("f2e5c7")
const O:=Vector2(540,370)
var pen:=RandomNumberGenerator.new()

func stroke(points:Array,c:=BLUE,w:=2.4,closed:=false)->void:
	var pts:=PackedVector2Array()
	if closed:points.append(points[0])
	for k in range(1,points.size()):
		var a:Vector2=points[k-1]
		var b:Vector2=points[k]
		var count:=maxi(2,roundi(a.distance_to(b)/9.))
		for j in count:
			pts.append(a.lerp(b,float(j)/count)+Vector2(pen.randf_range(-.74,.74),pen.randf_range(-.74,.74)))
	pts.append(points[-1])
	draw_polyline(pts,c,w,true)

func oval(o:Vector2,r:float,h:float,col:=BLUE,width:=2.4)->void:
	var points:=[]
	for k in maxi(24,int(r*.47)):
		points.append(o+Vector2(r,h)*Vector2.from_angle(k*TAU/maxi(24,int(r*.47))))
	stroke(points,col,width,true)

func outline(rect:Rect2,c:=BLUE,w:=2.5)->void:
	var r:=rect
	stroke([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)],c,w,true)

func pencil(at:Vector2,s:String,pt:=26,tint:=BLUE,tilt:=-.049)->void:
	draw_set_transform(at,tilt,Vector2(1.,.98))
	S.label(self,s,Vector2.ZERO,pt,tint,500,true)
	draw_set_transform(Vector2.ZERO)

func tick(p:Vector2)->void:
	var sign_:=1. if p.x<540. else -1.
	var up:=1. if p.y<360. else -1.
	stroke([p+Vector2(0,23*up),p,p+Vector2(sign_*23,0)],FAINT,2.4)

func actor(o:Vector2,s:float,k:int)->void:
	draw_set_transform(o,pen.randf_range(-.09,.09),Vector2.ONE*s)
	oval(Vector2(0,-45),9.2,11.3,BLUE,2.4)
	stroke([Vector2(0,-20),Vector2(0,-34)],BLUE,3.)
	var feet:=15. if k in [3,5] else 11.
	stroke([Vector2(-feet,0),Vector2(0,-19),Vector2(feet,-1)],BLUE,2.4)
	var hand:=-59. if k in [1,2] else -20.
	stroke([Vector2(-19,hand),Vector2(0,-31),Vector2(20,-19)],BLUE,2.5)
	if k==6:stroke([Vector2(-14,-49),Vector2(-5,-54),Vector2(9,-49)],RED,4.)
	if k in [2,4,5]:stroke([Vector2(-13,-38),Vector2(-10,-49),Vector2(0,-55),Vector2(7,-55),Vector2(13,-38)],BLUE,4.)
	draw_set_transform(Vector2.ZERO)

func _draw()->void:
	pen.seed=271996
	draw_rect(Rect2(.0,.0,1080.,720.),PALE)
	for i in 52:
		var y:=8.+i*14.
		draw_line(Vector2(0,y),Vector2(1080,y),Color(BLUE,pen.randf_range(.022,.048)),1.2)
	for i in 251:
		var q:=Vector2(pen.randf_range(.0,1080.),pen.randf_range(.0,720.))
		draw_circle(q,pen.randf_range(.35,2.2),Color(RED,pen.randf_range(.018,.11)),true,-1,true)
	for x in [24.,1056.]:
		for y in [23.,697.]:tick(Vector2(x,y))
	for i in 7:actor(Vector2(400.+46.*i,118.+abs(i-3)*2.),[1.16,.83,1.,1.29,1.1,1.16,.84][i],i)
	stroke([Vector2(358,131),Vector2(496,140),Vector2(625,135),Vector2(728,123)],BLUE,1.8)
	pencil(Vector2(59,80),"Нас семеро.",33,BLUE)
	pencil(Vector2(56,124),"Все влезли?",25,RED)
	stroke([Vector2(247,118),Vector2(292,106),Vector2(347,109)],RED,2.)
	stroke([Vector2(326,97),Vector2(347,109),Vector2(330,120)],RED,2.2)
	pencil(Vector2(786,82),"Только тихо!",30,RED,.06)
	pencil(Vector2(781,125),"Он услышит.",23,BLUE,.056)
	# Body, pentaprism, leatherette, winding knobs, etched exposure scales.
	outline(Rect2(228,248,631,246),Color(BLUE,.46),1.6)
	outline(Rect2(233,247,622,238),BLUE,4.)
	outline(Rect2(251,218,87,28))
	outline(Rect2(748,223,74,24))
	outline(Rect2(385,221,24,24))
	for k in 12:
		var x:=255.+k*7.
		stroke([Vector2(x,223),Vector2(x+2,241)],BLUE,1.55)
	stroke([Vector2(416,246),Vector2(454,180),Vector2(618,181),Vector2(655,246)],BLUE,4.)
	outline(Rect2(492,164,92,16),BLUE,2.3)
	pencil(Vector2(468,221),"АВГУСТ",24,RED,.0)
	for y in [313.,455.]:stroke([Vector2(235,y),Vector2(851,y)],BLUE,2.4)
	outline(Rect2(261,267,55,26))
	outline(Rect2(330,267,25,26))
	for row in 11:
		for col in 10:
			var p:=Vector2(251+14*col,326+row*11)
			for offset in [0.,443.]:
				var v:=p+Vector2(offset,0)
				stroke([v+Vector2(0,3),v+Vector2(6,-2)],Color(BLUE,.39),1.48)
	draw_circle(O,136.,PALE,true,-1,true)
	for r:float in [139.,134.,125.,107.,96.,88.,80.,75.,56.]:oval(O,r,r*.973,BLUE,3.8 if r==134. or r==80. else 2.)
	for j in 108:
		var v:=Vector2.from_angle(TAU*j/108.)*Vector2(1.,.976)
		draw_line(O+v*107.,O+v*(123. if j%5==1 else 116.),BLUE,2.,true)
	for k in 8:
		var a:=TAU*k/8.
		var q:=O+Vector2.from_angle(a)*42.
		var p:=O+Vector2.from_angle(a-.64)*73.
		var b:=O+Vector2.from_angle(a+.78)*42.
		stroke([p,q,b],BLUE,1.9)
	draw_circle(O,39.,Color(BLUE,.84),true,-1,true)
	draw_circle(O-Vector2(14,17),9.,PALE,true,-1,true)
	draw_circle(O-Vector2(3,27),3.7,PALE,true,-1,true)
	# A single shutter release winds across all four pieces.
	var cable:=[Vector2(300,215),Vector2(270,179),Vector2(211,167),Vector2(154,183),Vector2(108,235),Vector2(106,293),Vector2(159,368),Vector2(202,417),Vector2(189,472),Vector2(144,494),Vector2(105,478),Vector2(112,443),Vector2(145,434),Vector2(175,483),Vector2(220,525),Vector2(274,549),Vector2(515,556),Vector2(704,551),Vector2(836,539),Vector2(914,500),Vector2(967,431),Vector2(939,324),Vector2(933,264)]
	var line:=PackedVector2Array()
	for i in cable.size()-1:
		for j in 9:line.append(cable[i].cubic_interpolate(cable[i+1],cable[maxi(0,i-1)],cable[mini(i+2,cable.size()-1)],j/9.))
	draw_polyline(line,Color(RED,.26),8.,true)
	draw_polyline(line,RED,3.7,true)
	outline(Rect2(921,206,23,55),RED,3.4)
	outline(Rect2(908,194,44,13),RED,3.)
	pencil(Vector2(58,610),"Ася, спрячь тросик",27,BLUE,.035)
	pencil(Vector2(75,654),"в рукав.",26,BLUE,.018)
	pencil(Vector2(631,615),"Щёлкай, когда он скажет",25,BLUE,-.042)
	pencil(Vector2(675,662),"«Улыбнитесь!»",34,RED,-.042)
	stroke([Vector2(678,674),Vector2(953,663)],RED,2.2)
