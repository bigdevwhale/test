extends Control
## Painted miniatures in the season selector. All coordinates in logical pixels.
const S=preload("res://game/ui/summer.gd")
const INK:=Color("f3c98e")
const BLUE:=Color("bcd2d6")
const SUN:=Color("ffcc72")
const WHITE:=Color("fff9e8")
var mode:=0
var item:=0

func _init(type:int,index:int)->void:
	mode=type
	item=index
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func oval(p:Vector2,r:Vector2,c:Color)->void:
	var points:=PackedVector2Array()
	for i in 28:
		points.append(p+Vector2.from_angle(i*TAU/28.)*r)
	draw_colored_polygon(points,c)

func line(a:Vector2,b:Vector2,c:Color,w:=2.5)->void:
	draw_line(a,b,c,w,true)

func pine(p:Vector2,s:float,c:Color,snow:=false)->void:
	line(p,p-Vector2(0,18)*s,Color("524a3b"),1.7)
	for i in 3:
		var y:=p-Vector2(0,4.+i*5.3)*s
		var r:=(7.1-i*1.1)*s
		var top:=y-Vector2(0,11.8)*s
		draw_colored_polygon(PackedVector2Array([top,y-Vector2(r,0),y+Vector2(0,1.3),y+Vector2(r,0)]),c)
		if snow:line(top,y-Vector2(r*.74,1.),WHITE,1.8*s)

func rotunda(at:Vector2,scale_:float,cl:Color)->void:
	draw_set_transform(at,0.,Vector2.ONE*scale_)
	draw_rect(Rect2(-13,-3,26,3),cl)
	draw_rect(Rect2(-16,-1,32,1.7),cl)
	for x in [-10.3,-4.32,4.32,10.3]:
		draw_rect(Rect2(x-1.,-18.,2.,16.),cl)
	draw_rect(Rect2(-12.2,-19.3,24.4,2.1),cl)
	draw_rect(Rect2(-11.3,-7.2,22.6,1.2),cl)
	for i in 14:
		draw_rect(Rect2(-10.+i*1.5,-7,.67,4),cl)
	draw_colored_polygon(PackedVector2Array([Vector2(-13.6,-19.8),Vector2(-6.8,-23.6),
		Vector2(0,-29.),Vector2(7.5,-23.6),Vector2(13.6,-19.8)]),cl)
	line(Vector2(0,-26),Vector2(0,-32),cl,1.38)
	draw_circle(Vector2(0,-32),1.25,cl)
	draw_set_transform(Vector2.ZERO)

func season_stamp()->void:
	var sky:Color=[Color("b8d5d9"),Color("82bdcb"),Color("ebc993"),Color("9fb9ca")][item]
	var grass:Color=[Color("96af6b"),Color("6d9959"),Color("bd8046"),Color("e3e9e9")][item]
	var forest:Color=[Color("447965"),Color("286557"),Color("844e35"),Color("416575")][item]
	var frame:=StyleBoxFlat.new()
	frame.bg_color=sky
	frame.set_corner_radius_all(7)
	draw_style_box(frame,Rect2(0,0,115,74))
	var h:float=[21.,15.,29.,23.][item]
	draw_circle(Vector2(87,h),10.4,Color("ffedc5"),true,-1.,true)
	oval(Vector2(32,23),Vector2(17,2.5),Color(WHITE,.65))
	oval(Vector2(36,21),Vector2(8,3.8),Color(WHITE,.65))
	draw_colored_polygon(PackedVector2Array([Vector2(0,40),Vector2(31,35),Vector2(51,41),
		Vector2(97,32),Vector2(115,38),Vector2(115,70),Vector2(0,70)]),sky.lerp(forest,.39))
	draw_rect(Rect2(0,49,115,20),BLUE.lerp(sky,.48))
	for x in 7:
		var a:=Vector2(49+x*8,53+4.*sin(4.2*x))
		line(a,a+Vector2(6.6,0),Color(WHITE,.56),1.26)
	draw_colored_polygon(PackedVector2Array([Vector2(0,45),Vector2(25,42),Vector2(57,48),
		Vector2(95,65),Vector2(115,60),Vector2(115,74),Vector2(0,74)]),grass)
	pine(Vector2(10,52),1.27,forest,item==3)
	pine(Vector2(23,51),.94,forest,item==3)
	pine(Vector2(105,65),1.25,forest,item==3)
	rotunda(Vector2(57,54),1.073,WHITE)
	line(Vector2(41,56),Vector2(73,56),Color(forest,.61),1.37)
	if item==3:
		for i in 21:
			draw_circle(Vector2(6+((19*i)%104),4+((7*i)%53)),1.12,WHITE)
	else:
		var leaf:Color=[Color("f7dbca"),Color("50883e"),Color("dd8536")][item]
		line(Vector2(31,63),Vector2(30,40),forest,2.)
		for i in 8:
			draw_circle(Vector2(30,41)+Vector2.from_angle(i*4.9)*Vector2(6,7.9),6.1,leaf.lightened(.084*(i%3)))
		for i in 15:
			draw_circle(Vector2(4+((19*i)%71),60+((7*i)%10)),.88,leaf.lightened(.39))

func sun(p:Vector2,r:float)->void:
	S.glow(self,p,Vector2.ONE*r*3.,Color(SUN,.34))
	draw_circle(p,r,Color("f7ae52"),true,-1,true)
	draw_circle(p-Vector2(.5,.8)*r*.16,r*.84,Color("ffd77f"),true,-1,true)
	for j in 8:
		var v:=Vector2.from_angle(j*PI*.25)
		var a:=p+v*(r+2.9)
		var b:=p+v*(r+(5.6 if j%2 else 4.6))
		line(a,b,SUN,2.2)
		for q in [a,b]:draw_circle(q,1.1,SUN,true,-1,true)

func cloud(p:Vector2,cl:Color)->void:
	for pass_ in 2:
		var tone:=cl.darkened(.2) if not pass_ else cl.lightened(.24)
		for q in [Vector3(-9.6,1.4,5.6),Vector3(-2,-2.,8.6),Vector3(7.6,.6,6.4)]:
			draw_circle(p+Vector2(q.x,q.y)-Vector2(.7,1.5)*pass_,q.z-1.5*pass_,tone,true,-1,true)
		if not pass_:draw_rect(Rect2(p+Vector2(-9.6,1),Vector2(17.2,6)),tone)

func weather_icon()->void:
	var mid:=Vector2(20,20)
	match item:
		0:
			for i in 2:
				var p:=PI*i
				draw_arc(mid,12.3,p+.41,p+PI-.214,22,INK,2.41,true)
				var ed:=mid+Vector2.from_angle(p+PI-.21)*12.3
				line(ed,ed+Vector2(-4.3,6.2).rotated(p),INK,2.28)
				line(ed,ed+Vector2(6.8,3.3).rotated(p),INK,2.28)
		1:sun(mid,9.)
		2:
			sun(Vector2(25,14),6.96)
			cloud(Vector2(17,25),BLUE)
		3:
			cloud(Vector2(23,18),Color("a39c98"))
			cloud(Vector2(17,25),BLUE)
		4,5,8:
			cloud(Vector2(20,14),Color("8296a0") if item==5 else BLUE)
			for i in 3:
				var p:=Vector2(11.+i*9.,28.)
				if item==8:
					for k in 3:
						var d:=Vector2.from_angle(k*PI/3.)*3.1
						line(p-d,p+d,BLUE,1.48)
				else:
					line(p+Vector2(2,-4),p+Vector2(-1,2),BLUE,2.14)
					if item==5:line(p+Vector2(.6,5),p+Vector2(-.84,8),BLUE,2.07)
		6:
			for i in 4:
				draw_arc(Vector2(19,26),15.6-i*2.9,PI,TAU,30,[Color("bf6345"),SUN,Color("70a478"),BLUE][i],2.65,true)
			oval(Vector2(26.,29.),Vector2(12.,4.),Color("92b3bb"))
		7:
			for i in 4:
				var p:=Vector2(5+(i%2)*5,10+i*6)
				line(p,p+Vector2(24,0),BLUE,2.85)

func _draw()->void:
	if mode==0:season_stamp()
	elif mode==1:weather_icon()
	else:rotunda(Vector2(25,49),1.45,INK)
