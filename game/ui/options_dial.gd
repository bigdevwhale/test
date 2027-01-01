extends HSlider
## The time slider is a panorama. Its twilight bands follow the same solar
## declination as the live sky, including the transitions between seasons.
const S=preload("res://game/ui/summer.gd")
const NOON:=12.+Sky3D.OFFSET-Sky3D.LONGITUDE/15.
const EDGE:=11.
const NIGHT:=Color("152f3d")
var clock:=false
var twilight:GradientTexture1D
var tilt:=99.
var dawn:=.25
var dusk:=.75

func setup(key:String,lo:float,hi:float,increment:float,initial:float)->void:
	clock=key=="hour"
	min_value=lo
	max_value=hi
	step=increment
	value=initial
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	# Keep native drag, key repeat and focus handling. Our cursor has
	# the same width as the transparent grabber, even at the endpoints.
	var thumb:=ImageTexture.create_from_image(Image.create(int(EDGE)*2,18,false,Image.FORMAT_RGBA8))
	for id:String in ["grabber","grabber_highlight","grabber_disabled"]:add_theme_icon_override(id,thumb)
	var clear:=StyleBoxEmpty.new()
	for id:String in ["slider","grabber_area","grabber_area_highlight","focus"]:add_theme_stylebox_override(id,clear)
	if clock:
		twilight=GradientTexture1D.new()
		twilight.width=512
		twilight.gradient=Gradient.new()
		twilight.gradient.colors=PackedColorArray([Color("213546"),Color("535075"),
			Color("ed9d65"),Color("f4d79a"),Color("76c1cf"),Color("fdce84"),
			Color("ed744f"),Color("565279"),Color("263344")])
		season(22.5)

func season(declination:float)->void:
	if absf(tilt-declination)<.12:return
	tilt=declination
	var arc:=acos(-tan(deg_to_rad(Sky3D.LATITUDE))*tan(deg_to_rad(tilt)))/TAU
	dawn=NOON/24.-arc
	dusk=NOON/24.+arc
	twilight.gradient.offsets=PackedFloat32Array([0.,dawn-.07,dawn,dawn+.072,NOON/24.,dusk-.073,dusk,dusk+.068,1.])
	queue_redraw()

func to_x(t:float)->float:
	return EDGE+(size.x-2.*EDGE)*t

func _draw()->void:
	var x:=to_x(ratio)
	var active:=has_focus() or get_rect().has_point(get_parent().get_local_mouse_position())
	var accent:=S.LIGHT if active else S.BRASS
	var p:=Vector2(x,roundf(size.y*.5))
	if clock:
		panorama()
		var a:=Vector2(x,8)
		var b:=Vector2(x,61)
		S.rule(self,a,b,S.INK,4.5)
		S.rule(self,a,b,accent,2.)
		S.diamond(self,b,9.,S.INK)
		S.diamond(self,b,6.6,accent)
		S.diamond(self,a,6.,S.INK)
		S.diamond(self,a,4.,accent)
	else:
		# A lamp on a groove. The lit part is what has been turned up.
		var start:=Vector2(EDGE,p.y)
		var groove:=Rect2(EDGE-4.,p.y-4.,size.x-EDGE*2.+8.,8.)
		S.plate(self,groove,Color("0c0c0c",.75),4,Color(S.LIGHT,.16),1)
		if x>EDGE+1.:S.tin(self,Rect2(start-Vector2(4.,4.),Vector2(x-EDGE+8.,8.)),Color("d4d7dc"),Color("9b9ea1"),4.,Color.TRANSPARENT,false,.0)
		S.glow(self,p,Vector2.ONE*(38. if active else 29.),Color(Color("b7b9bd"),.6))
		draw_circle(p+Vector2(0,2.),12.,Color("121212",.5),true,-1.,true)
		draw_circle(p,12. if active else 11.,Color("abadb1"),true,-1.,true)
		draw_circle(p-Vector2(.0,1.),9.5 if active else 8.5,Color("edf1f6"),true,-1.,true)

func panorama()->void:
	var w:=size.x
	var sky:=Rect2(EDGE,8.,w-EDGE*2.,48.)
	draw_texture_rect(twilight,sky,false)
	var midday:=Vector2(to_x(NOON/24.),28.)
	draw_circle(midday,9.,Color(S.LIGHT,.34),true,-1,true)
	draw_circle(midday,6.5,S.LIGHT,true,-1,true)
	for i in 21:
		var u:=float((i*37)%109)/109.
		if u>dawn-.061 and u<dusk+.057:continue
		draw_circle(Vector2(to_x(u),12.+(i*51)%21),.89,S.LIGHT,true,-1,true)
	for i in 4:
		var p:=midday+Vector2(45.+i*12.,-7.+5.*sin(i*4.4))
		S.rule(self,p-Vector2(3.2,1.7),p,NIGHT,1.)
		S.rule(self,p,p+Vector2(3.,-2.),NIGHT,1.)
	# Distant wooded hills, then roofs and the oil monument.
	var slope:=PackedVector2Array([sky.position+Vector2(0,49)])
	for i in 97:
		slope.append(Vector2(to_x(i/96.),38.+sin(i*.18)*4.+cos(i*.31)*3.+sin(i*4.)*.83))
	slope.append(sky.end+Vector2.DOWN)
	draw_colored_polygon(slope,Color(NIGHT,.46))
	for i in 36:
		var x:=to_x(i/36.)
		var h:=7.+(i*23)%11
		if i in [3,6,25,29]:h+=8.
		if i in [13,15,16,19,21]:h=6.
		draw_rect(Rect2(x,57.-h,(w-EDGE*2.)/36.+.45,h),NIGHT)
		if i in [4,11,26,34]:draw_rect(Rect2(x,50.-h,2.4,8.),NIGHT)
		if i/36.<dawn or i/36.>dusk-.03:
			for j in 3:
				if (i+j*5)%4==2:continue
				draw_rect(Rect2(x+2+j*4,59.-h+fmod((j*7+i)%4*3.,h-4.),2.,2.),S.BRASS)
	S.emblem(self,Vector2(to_x(.59),41.),14.,NIGHT)
	S.rule(self,sky.position+Vector2(0,49),sky.end+Vector2.DOWN,Color(S.LIGHT,.52),1.)
	for i in 25:
		var x:=to_x(i/24.)
		S.rule(self,Vector2(x,58.),Vector2(x,65. if i%6==0 else 61.),Color(S.LIGHT,.68),1.3)
		if i%6==0:S.label(self,"%02d"%i,Vector2(x,84),16,Color(S.LIGHT,.82),530,false,0,.5)
