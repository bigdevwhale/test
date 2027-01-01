extends RefCounted
## The mark over a place that matters: one bulb from the jetty's garland.
## It warms up when it comes into view, sways a little and lights the dust.
const S=preload("res://game/ui/summer.gd")
const CORD:=Color("1d110c")
const AMBER:=Color("ff9d3f")
const GLASS:=Color("ffc877")
const CORE:=Color("fff4d6")
var at:=Vector2.INF
var life:=.0
var near:=.0
var size:=1.
var age:=.0

## target is INF when nothing should be marked. distance is in metres.
func update(target:Vector2,distance:float,reached:bool,dt:float)->void:
	age+=dt
	if target.is_finite():
		if life<=.0:age=.0
		at=target
		life=minf(1.,life+dt*1.7)
		size=lerpf(size,lerpf(1.42,1.02,smoothstep(4.,38.,distance)),1. if life<.05 else 1.-exp(-dt*6.))
	else:life=maxf(.0,life-dt*5.)
	near=move_toward(near,1. if reached else .0,dt*2.4)

func shown()->bool:return life>.001 and at.is_finite()

## Tungsten catches in two weak blinks, then burns almost evenly.
func heat()->float:
	var start:=smoothstep(.0,.9,age)*(1.-.55*smoothstep(.16,.2,age)*smoothstep(.34,.27,age))
	return start*(.955+.03*sin(age*6.1)+.015*sin(age*17.3))

func draw(c:Control)->void:
	if not shown():return
	var show_:=smoothstep(.0,.55,life)
	var hot:=heat()*show_
	var k:=size*(1.+.08*near)
	var swing:=.085*sin(age*1.31)+.03*sin(age*2.17+1.)
	# Hung from a cord that fades into the air. The bulb ends over the place.
	var hook:=at-Vector2(.0,66.*k)
	var low:=hook+Vector2(.0,46.*k).rotated(swing)
	var breath:=1.+.05*sin(age*1.9)+.16*near
	S.glow(c,low,Vector2.ONE*104.*k*breath,Color(AMBER,.42*hot))
	S.glow(c,low,Vector2.ONE*44.*k*breath,Color(GLASS,.74*hot))
	# Dust rises slowly through the lamplight and goes out at its edge.
	for i in 7:
		var u:=fposmod(age*(.085+.011*i)+i*.381,1.)
		var drift:=Vector2((fposmod(i*.618,1.)-.5)*74.+9.*sin(age*.7+i*2.1),34.-u*78.)*k
		var glint:=sin(PI*u)*(.45+.55*absf(sin(age*.9+i*1.7)))
		c.draw_circle(low+drift,(.9+.35*(i%3))*k,Color(CORE,.72*glint*hot),true,-1.,true)
	var cord:=PackedVector2Array()
	var tones:=PackedColorArray()
	for i in 9:
		var u:=i/8.
		cord.append(hook.lerp(low-Vector2(.0,13.*k).rotated(swing),u))
		tones.append(Color(CORD,show_*smoothstep(.0,.75,u)*.9))
	c.draw_polyline_colors(cord,tones,2.1*k,true)
	c.draw_set_transform(low,swing,Vector2.ONE*k)
	# A dark rim keeps the shape on snow and on a bright wall.
	c.draw_colored_polygon(pear(1.9),Color(CORD,.42*show_))
	var shape:=pear(.0)
	var lit:=PackedColorArray()
	for p in shape:
		var inner:=clampf(1.-p.distance_to(Vector2(.0,2.))/15.,.0,1.)
		lit.append(Color(Color("7a4a26").lerp(Color("ffb04e").lerp(GLASS,inner),hot),show_*.96))
	c.draw_polygon(shape,lit)
	c.draw_circle(Vector2(.0,2.6),5.9,Color(Color("ffdc9a"),.75*hot),true,-1.,true)
	# The filament: a small bright loop on two supports.
	var wire:=PackedVector2Array()
	for i in 15:
		var u:=i/14.
		wire.append(Vector2(lerpf(-3.1,3.1,u),3.4-4.2*sin(PI*u)+1.1*cos(u*TAU*3.)))
	c.draw_polyline(wire,Color(CORE,hot),1.5,true)
	c.draw_arc(Vector2(-.6,2.),7.2,PI*.93,PI*1.3,10,Color(1.,1.,1.,.6*show_),1.3,true)
	# Brass thread and a black holder.
	c.draw_rect(Rect2(-4.3,-11.6,8.6,4.8),Color(Color("b9793c"),show_))
	for y in [-10.4,-8.6]:c.draw_line(Vector2(-4.3,y),Vector2(4.3,y-.5),Color(Color("6d3f1f"),show_),.9,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-3.2,-17.),Vector2(3.2,-17.),Vector2(5.2,-11.2),Vector2(-5.2,-11.2)]),Color(CORD,show_))
	c.draw_line(Vector2(-3.4,-15.6),Vector2(-4.3,-12.),Color(Color("8a5b3b"),.8*show_),1.,true)
	c.draw_set_transform(Vector2.ZERO)

static func pear(grow:float)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in 33:
		var a:=lerpf(-PI*.5+.42,PI*1.5-.42,i/32.)
		var neck:=smoothstep(.15,-1.,sin(a))
		var r:=Vector2(lerpf(8.6,7.,neck),lerpf(8.8,9.6,neck))
		out.append(Vector2(cos(a)*r.x,sin(a)*r.y+1.6)+Vector2.from_angle(a)*grow)
	return out

## Two or three sparks on the path ahead, one after another.
static func trail(c:Control,p:Vector2,t:float)->void:
	for i in 3:
		var beat:=.35+.65*pow(.5+.5*sin(t*2.6-i*1.05),2.)
		var q:=p+Vector2(.0,9.-i*11.)
		S.glow(c,q,Vector2.ONE*(19.-i*3.),Color(AMBER,.55*beat))
		c.draw_circle(q,2.7-i*.45,Color(CORE,beat),true,-1.,true)
