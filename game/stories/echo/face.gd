extends Control
## Painted metal fascia at five pixels per millimetre. The needles read
## the pre-fader microphone pair. Only the cassette turns while recording.
const UI=preload("res://game/ui/skin.gd")
const HAND=preload("res://tex/Literata.ttf")
const INK:=Color("242821")
const BONE:=Color("eee3bf")
const RED:=Color("b63622")
const BLACK:=Color("0c1314")
const NOTCHES:=[160,260,430,700,1100,1800,2900]
var vu:=Vector2.ZERO
var reels:=.0
var lit:=.0
var index:=0
var tuning:=false

func box(x:float,y:float,w:float,h:float,col:Color,r:=0)->void:
	var rect:=Rect2(x,y,w,h)
	if r>0:draw_style_box(UI.fill(col,r),rect)
	else:draw_rect(rect,col)

func label(at:Vector2,s:String,pt:int,c:Color,serif:=false)->void:
	var face:Font=HAND if serif else UI.font(750)
	var width:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(face,at-Vector2(width*.5,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func meter(x:float,channel:String,power:float)->void:
	# Two pivoted needles behind a single piece of slightly smoked acrylic.
	var pivot:=Vector2(x,241.)
	var a0:=-2.343
	var a1:=-.799
	draw_arc(pivot,193.,a0,-1.167,38,INK,4.,true)
	draw_arc(pivot,191.,-1.167,a1,16,RED,12.,true)
	for i in 21:
		var dir:=Vector2.from_angle(lerpf(a0,a1,i/20.))
		var major:=i%5==0
		draw_line(pivot+dir*173.,pivot+dir*(204. if major else 189.),RED if i>=15 else INK,4. if major else 2.,true)
		if major:
			label(pivot+dir*149.+Vector2(0,7),["−20","−10","−5","0","+3"][i/5],21,RED if i>14 else INK)
	label(Vector2(x,162.),channel,38,Color("3c4035"))
	var pointer:=Vector2.from_angle(lerpf(a0,a1,power))
	draw_line(pivot+pointer*62.+Vector2(8,3),pivot+pointer*201.+Vector2(9,3),Color("33221367"),8.,true)
	draw_line(pivot+pointer*62.,pivot+pointer*202.,RED,6.,true)
	draw_line(pivot+pointer*62.,pivot+pointer*199.,Color("751e13"),2.,true)

func spool(at:Vector2,angle:float)->void:
	draw_circle(at,66.,BLACK,true,-1,true)
	draw_circle(at,59.,Color("503932"),true,-1,true)
	draw_circle(at,50.,Color("938d74"),true,-1,true)
	draw_circle(at,43.,BONE,true,-1,true)
	draw_circle(at,29.,BLACK,true,-1,true)
	for j in 6:
		var ray:=Vector2.from_angle(angle+TAU*j/6.)
		draw_line(at+ray*18.,at+ray*32.,BONE,10.,true)
	draw_circle(at,13.,Color("515353"),true,-1,true)
	draw_circle(at-Vector2(1,2),8.,Color("b8b8b0"),true,-1,true)

static func pointer(n:float)->float:
	return lerpf(-3.64,.498,n/6.)

func _draw()->void:
	box(0,0,1024,672,Color("28464a"))
	for j in range(0,672,5):
		draw_line(Vector2(0,j),Vector2(1024,j),Color(1.,.98,.83,.014+.019*sin(j*55.)),2.)
	box(76,8,872,239,Color("627876"),24)
	box(76,4,872,235,BLACK,24)
	box(95,18,834,201,Color("755f43"),13)
	box(98,24,828,195,BONE,12)
	for i in 12:
		box(100,24+i*3,824,4,Color(.27,.18,.08,.23-.019*i))
	meter(309.,"Л",vu.x)
	meter(715.,"П",vu.y)
	draw_line(Vector2(512,46),Vector2(512,197),Color("bcaa83"),3.)
	box(95,195,834,30,BLACK,8)
	draw_colored_polygon(PackedVector2Array([Vector2(256,25),Vector2(415,25),Vector2(311,196),Vector2(125,196)]),Color("ffffff19"))
	draw_line(Vector2(104,24),Vector2(919,24),Color("ffffff6b"),4.)
	# Cast cassette door, two turning hubs and a strip of hand-labelled tape.
	box(54,277,554,347,Color("466466"),20)
	box(53,270,553,346,Color("09181b"),20)
	box(65,280,530,324,Color("242d2f"),13)
	box(85,300,488,280,BLACK,15)
	box(103,316,450,243,Color("8b4e32"),12)
	box(104,322,449,95,Color("cfaa6e"),8)
	box(144,419,364,118,BLACK,30)
	spool(Vector2(189,467),reels)
	spool(Vector2(470,467),reels*.918)
	for i in 11:
		var x:=262.+i*13.
		draw_line(Vector2(x,468),Vector2(x,454 if i%5 else 442),BONE,4.)
	draw_line(Vector2(254,479),Vector2(400,479),Color("e4814a"),5.)
	draw_set_transform(Vector2(325,366),-.044)
	draw_colored_polygon(PackedVector2Array([Vector2(-231,-55),Vector2(235,-55),Vector2(229,-35),Vector2(237,-24),Vector2(232,-9),Vector2(235,48),Vector2(-232,47),Vector2(-227,30),Vector2(-234,3),Vector2(-229,-12)]),Color("fceab8"))
	label(Vector2(-2,16),"АВГУСТ  ·  96",53,Color("27395c"),true)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([Vector2(356,302),Vector2(553,302),Vector2(345,569),Vector2(257,569)]),Color("e0f9ff0e"))
	label(Vector2(338,662),"СТЕРЕО    •    МК  0%d"%(index+1),32,BONE)
	# Paint marks around the recessed selector are in the same frame as the knob.
	var axle:=Vector2(816,455)
	for i in 25:
		var ray:=Vector2.from_angle(pointer(i*.25))
		var hot:=i==16 and tuning
		draw_line(axle+ray*111.,axle+ray*(140. if i%4==0 else 126.),Color("ffb762") if hot else BONE,9. if hot else 5. if i%4==0 else 3.,true)
		if i%8==0:label(axle+ray*164.+Vector2(0,8),str(NOTCHES[i/4]),24,BONE)
	label(Vector2(818,648),"ФИЛЬТР",34,BONE)
	draw_circle(Vector2(661,601),25.,BLACK,true,-1,true)
	draw_circle(Vector2(661,601),18.,Color("531b16").lerp(Color("ff4a26"),lit),true,-1,true)
	draw_circle(Vector2(655,595),6.,Color("ffc9b2"),true,-1,true)
	for i in 5:
		draw_circle(Vector2(988,84+i*26),7.,BLACK,true,-1,true)
