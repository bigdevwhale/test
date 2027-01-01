extends Control
## Analogue sweep over a digit display. The outer needle follows continuous
## wheel speed. The digits have a narrow deadband against vibration at rest.
const Ink:=preload("res://game/ui/driving_ink.gd")
const Face:=Ink.Face
const Icon:=preload("res://game/ui/glyph.gd")
const CENTRE:=Vector2(157.,157.)
const ORIGIN:=2.46
const SPAN:=TAU+PI-ORIGIN*2.
var target:=.0
var needle:=.0
var kmh:=-1
var metres:=-1
var gear:=-2
var distance:=""
var bike:Control
var change:=.0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=CENTRE*2.
	bike=Icon.create(self,"bike",CENTRE+Vector2(0,68),36,Ink.BRASS)
	hide()

func read(v:float,d:float,transmission:int)->void:
	var fresh:=not visible or (gear==-2)!=(transmission==-2)
	target=absf(v)*3.6
	if fresh:
		needle=target
		kmh=-1
		bike.visible=transmission==-2
	show()
	if gear!=transmission or fresh:
		gear=transmission
		change=.26 if not fresh else .0
		queue_redraw()
	if absf(target-kmh)>.545:
		kmh=roundi(target)
		queue_redraw()
	if metres!=floori(d):
		metres=maxi(0,floori(d))
		var next:=("%d м"%metres) if metres<1000 else ("%.2f км"%(metres*.001)).replace(".",",")
		if next!=distance:
			distance=next
			queue_redraw()

func advance(dt:float)->void:
	if not visible:return
	var delta:=absf(target-needle)
	if delta<.007 and change<=.0:return
	needle=lerpf(needle,target,1.-exp(-dt*15.)) if delta>.015 else target
	change=maxf(.0,change-dt)
	queue_redraw()

func _draw()->void:
	var pedal:=gear==-2
	var end:=50 if pedal else 140
	var major:=10 if pedal else 20
	var mark:=1 if pedal else 2
	var fraction:=clampf(needle/end,.0,1.)
	var angle:=ORIGIN+SPAN*fraction
	Ink.shade(self,CENTRE,Vector2.ONE*214.,.87)
	draw_arc(CENTRE,131.,ORIGIN,ORIGIN+SPAN,128,Color(Ink.LIGHT,.41),2.1,true)
	draw_arc(CENTRE,136.,ORIGIN+SPAN*.857,ORIGIN+SPAN,28,Color(Ink.SUN,.84),2.,true)
	if fraction>.001:
		draw_arc(CENTRE,131.,ORIGIN,angle,128,Ink.BRASS,3.8,true)
	for j in range(0,end+1,mark):
		var main:=j%major==0
		var half:=j%(major>>1)==0
		var heading:=ORIGIN+SPAN*float(j)/end
		var u:=Vector2.from_angle(heading)
		var a:=CENTRE+u*(109. if main else (115. if half else 119.))
		var b:=CENTRE+u*125.
		var col:=Ink.BRASS if j<=needle else Ink.LIGHT
		draw_line(a,b,Color(col,1. if half else .61),3.1 if main else 1.65,true)
		if main:
			Face.label(self,str(j),CENTRE+u*92.+Vector2(0,6),17,col,650,false,0,.5,.75)
	# A floating needle leaves the central speed and units legible on turns.
	var ray:=Vector2.from_angle(angle)
	var side:=ray.orthogonal()
	var base:=CENTRE+ray*105.
	var tip:=CENTRE+ray*138.
	draw_line(base,tip,Color(Ink.DARK,.87),7.4,true)
	draw_colored_polygon(PackedVector2Array([base+side*4.3,base-side*4.3,tip]),Ink.SUN)
	draw_line(base,tip,Color("c2c5c9"),1.8,true)
	draw_circle(tip,4.,Ink.BRASS,true,-1.,true)
	Face.label(self,str(kmh),CENTRE+Vector2(0,11),69 if kmh<100 else 61,Ink.LIGHT,680,false,0,.5,.54)
	Face.label(self,"км/ч",CENTRE+Vector2(0,37),18,Ink.SKY,540,false,0,.5,.78)
	if not pedal:
		var name_:="R" if gear<0 else ("N" if gear==0 else "D%d"%gear)
		var c:=Color("c2c5c9") if gear<0 else Ink.BRASS
		var pulse:=smoothstep(.0,.26,change)
		var p:=CENTRE+Vector2(0,70.)
		draw_circle(p,22.,Color(c,.115+pulse*.26),true,-1.,true)
		draw_arc(p,22.+pulse*3.,.0,TAU,55,Color(c,.75),1.6,true)
		Face.label(self,name_,p+Vector2(0,8),22,c,760,false,0,.5,.48)
	Face.label(self,distance,CENTRE+Vector2(0,119),18,Ink.SKY,590,false,0,.5,.78)
