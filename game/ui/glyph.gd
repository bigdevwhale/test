extends Control
## Rounded two-tone signs in a 24-unit optical square. The same outlines
## are used in list entries, the atlas symbols, controls and chapter marks.
const UI=preload("res://game/ui/skin.gd")
const Crest=preload("res://game/ui/crest.gd")
var kind:="pin"
var tint:=UI.SEA
var stroke:=1.75
var turn:=1.7

static func create(parent:Control,symbol:String,at:Vector2,side:float,c:Color=UI.SEA):
	var icon=load("res://game/ui/glyph.gd").new()
	icon.kind=symbol
	icon.tint=c
	icon.position=at-Vector2.ONE*side*.5
	icon.size=Vector2.ONE*side
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func set_glyph(symbol:String,c:Color)->void:
	if symbol==kind and tint==c:return
	kind=symbol
	tint=c
	queue_redraw()

## Corners are turned, never cut. A closed outline also gets a soft body, so a
## sign reads as a small object and not as bent wire.
func line(coords:Array,w:=.0,fill:=.24)->void:
	var raw:=PackedVector2Array()
	for i in range(0,coords.size()-1,2):raw.append(Vector2(coords[i],coords[i+1]))
	var closed:=raw.size()>3 and raw[0].is_equal_approx(raw[-1])
	if closed:raw.remove_at(raw.size()-1)
	var path:=PackedVector2Array()
	var n:=raw.size()
	for i in n:
		if not closed and (i==0 or i==n-1):
			path.append(raw[i])
			continue
		var p:=raw[i]
		var a:=raw[posmod(i-1,n)]
		var b:=raw[(i+1)%n]
		var r:=minf(turn,minf(p.distance_to(a),p.distance_to(b))*.42)
		var from:=p.move_toward(a,r)
		var to:=p.move_toward(b,r)
		for k in 5:
			var u:=k*.25
			path.append(from.lerp(p,u).lerp(p.lerp(to,u),u))
	if closed:
		if fill>.0:draw_colored_polygon(path,Color(tint,tint.a*fill))
		path.append(path[0])
	var lw:=stroke if w==.0 else w
	draw_polyline(path,tint,lw,true)
	if not closed:
		for j in [0,path.size()-1]:draw_circle(path[j],lw*.485,tint,true,-1,true)

func hoop(x:float,y:float,r:float,fill:=.24)->void:
	if fill>.0:draw_circle(Vector2(x,y),r,Color(tint,tint.a*fill),true,-1,true)
	draw_arc(Vector2(x,y),r,-PI,PI,40,tint,stroke,true)

func dot(x:float,y:float,r:float,c:=tint)->void:
	draw_circle(Vector2(x,y),r,c,true,-1,true)

## The one warm detail: a lit window, a lamp, a low sun. On paper it is ink.
func lamp()->Color:
	return Color(Color("d2d5da") if tint.get_luminance()>.42 else tint,tint.a)

func _draw()->void:
	draw_set_transform(Vector2.ZERO,0.,size/24.)
	match kind:
		"rotunda","logo":
			line([1.5,22.,22.5,22.])
			line([3,19.5,21,19.5])
			for i in [4.5,9.5,14.5,19.5]:
				line([i,10,i,18.])
			line([2,8,22,8])
			draw_arc(Vector2(12.,10.4),9.2,PI*1.12,PI*1.88,27,tint,stroke,true)
			line([12.,1.4,12.,.5],1.35)
		"grove":
			line([12,1.8,17.4,9.2,15.2,9.2,20.4,17.8,3.6,17.8,8.8,9.2,6.6,9.2,12,1.8])
			line([12.,17.8,12.,22.2],2.1)
		"civic":
			line([2.4,8.4,12,2.6,21.6,8.4,2.4,8.4])
			for i in [5.4,12,18.6]:line([i,11.6,i,17.4],2.1)
			line([2.8,21,21.2,21],2.1)
		"road":
			line([8.2,2.6,2.6,21.4],2.)
			line([15.8,2.6,21.4,21.4],2.)
			for y in [4.,10.6,17.4]:line([12.,y,12.,y+3.2],2.)
		"house":
			line([4.6,10.2,4.6,21.,19.4,21.,19.4,10.2])
			line([2.,11.6,12.,2.8,22.,11.6],2.)
			line([9.4,20.6,9.4,14.4,14.6,14.4,14.6,20.6])
			dot(12.,9.4,1.5,lamp())
		"water":
			Crest.draw(self,"water",Vector2(12.,12.),24.,tint,size.x/24.)
		"wheel":
			hoop(12.,10.,8.1,.14)
			for i in 8:
				var p:=Vector2.UP.rotated(i*TAU/8.)
				draw_line(Vector2(12,10)+p*2.4,Vector2(12,10)+p*7.4,Color(tint,tint.a*.6),1.1,true)
				dot(12.+p.x*8.1,10.+p.y*8.1,1.75,tint if i%2 else lamp())
			dot(12.,10.,1.9)
			line([6.6,22.,12,11.4,17.4,22.])
		"clock":
			hoop(12.,12.,9.)
			line([12.,6.5,12.,12.,15.5,14.])
		"search":
			hoop(10.,10.,7.35)
			line([15.3,15.3,21.4,21.4])
		"plus","minus":
			line([5,12,19,12],2.)
			if kind=="plus":line([12,5,12,19],2.)
		"direction":
			line([20.,3.,15.,21.,11.,13.,3.,10.,20.,3.])
		"locate":
			hoop(12.,12.,7.)
			hoop(12.,12.,2.)
			for i in 4:
				var r:=Vector2.UP.rotated(i*PI*.5)
				draw_line(Vector2.ONE*12.+r*7.,Vector2.ONE*12.+r*10.,tint,stroke,true)
		"map":
			line([2.4,5.6,8.8,3.,15.2,5.6,21.6,3.,21.6,18.4,15.2,21.,8.8,18.4,2.4,21.,2.4,5.6])
			line([8.8,3.6,8.8,18.],1.2)
			line([15.2,6.,15.2,20.4],1.2)
			dot(12.,10.6,2.1,lamp())
			line([12.,12.,12.,14.8],1.4)
		"camera":
			line([2.2,7.2,6.8,7.2,8.6,4.2,15.4,4.2,17.2,7.2,21.8,7.2,21.8,20.,2.2,20.,2.2,7.2])
			hoop(12,13.4,4.1,.3)
			dot(12.,13.4,1.6,lamp())
			dot(18.7,10.2,.95)
		"postcard":
			line([2,5,22,5,22,19.4,2,19.4,2,5])
			line([2.8,6.2,12.,13.4,21.2,6.2])
			dot(12.,13.6,2.5,lamp())
		"close":
			line([5.8,5.8,18.2,18.2],1.93)
			line([18.2,5.8,5.8,18.2],1.93)
		"arrow":
			line([3.,12.,21.,12.],2.)
			line([13.5,4.5,21.,12.,13.5,19.5],2.)
		"prev","next":
			var d:=3.35 if kind=="next" else -3.35
			line([12.-d,5.,12.+d,12.,12.-d,19.],1.9)
		"check":line([4.5,12.,9.5,17.,20,6.6],2.2)
		"exit":
			line([13.5,3.4,4.4,3.4,4.4,20.6,13.5,20.6])
			draw_rect(Rect2(4.4,3.4,8.2,17.2),Color(tint,tint.a*.24))
			dot(9.7,12.,1.15,lamp())
			line([13.6,12.,21.8,12.],1.9)
			line([18.,8.2,21.8,12.,18.,15.8],1.9)
		"book":
			line([2.2,5.,7.,4.2,12.,6.4,17.,4.2,21.8,5.,21.8,18.4,17.,17.8,12.,20.,7.,17.8,2.2,18.4,2.2,5.])
			line([12.,6.8,12.,19.4])
			for y in [9.2,12.6]:
				line([5.,y-.3,9.,y+.4],1.1)
				line([15.,y+.4,19.,y-.3],1.1)
		"library":
			line([2.6,5.,7.,5.,7.,20.,2.6,20.,2.6,5.])
			line([7.,3.,12.,3.,12.,20.,7.,20.,7.,3.])
			line([13.6,6.4,17.6,5.2,21.8,19.,17.8,20.2,13.6,6.4])
			line([8.8,7.,10.2,7.],1.5)
			line([1.6,22.,22.4,22.],1.5)
		"bookmark":
			line([4.,3.,20.,3.,20.,21.,4.,21.,4.,3.])
			line([7.6,3.4,7.6,20.6],1.1)
			line([12.4,3.4,12.4,11.6,14.7,9.6,17.,11.6,17.,3.4],1.5)
			dot(14.7,6.2,1.,lamp())
		"load":
			line([4.,14.,4.,20.,20.,20.,20.,14.])
			line([12.,15.,12.,3.])
			line([7.,8.,12.,3.,17.,8.])
		"trash":
			line([3.5,6.,20.5,6.])
			line([9.,5.8,9.,2.8,15.,2.8,15.,5.8])
			line([5.5,6.,6.5,21.,17.5,21.,18.5,6.])
			for x in [10.,14.]:line([x,10.,x,17.],1.28)
		"sun":
			hoop(12.,12.,4.7,.6)
			for j in 8:
				var a:=Vector2.UP.rotated(j*PI*.25)
				line([12.+a.x*7.8,12.+a.y*7.8,12.+a.x*10.2,12.+a.y*10.2],1.9)
		"moon":
			draw_arc(Vector2(12.,12.),9.,.17,4.52,31,tint,stroke,true)
			draw_arc(Vector2(18.86,5.65),8.09,1.31,3.46,31,tint,stroke,true)
		"lock":
			draw_arc(Vector2(12.,9.),5.,PI,TAU,22,tint,stroke,true)
			line([5.,10.,19.,10.,19.,21.,5.,21.,5.,10.])
			line([12.,14.,12.,16.8],1.9)
		"car":
			line([2.2,12.4,4.4,10.6,7.,5.2,17.,5.2,19.6,10.6,21.8,12.4,21.8,18.,2.2,18.,2.2,12.4])
			line([4.8,10.7,19.2,10.7],1.4)
			dot(6.2,14.3,1.5,lamp())
			dot(17.8,14.3,1.5,lamp())
			line([10.2,14.6,13.8,14.6],1.3)
			line([5.2,19.2,5.2,20.4],3.)
			line([18.8,19.2,18.8,20.4],3.)
		"bike":
			hoop(5.3,16.2,4.2,.18)
			hoop(18.7,16.2,4.2,.18)
			line([5.3,16.2,8.7,9.2,15.7,8.4,11.4,16.2,5.3,16.2],0.,0.)
			line([11.4,16.2,7.9,6.6])
			line([5.9,6.3,10.1,6.3],2.3)
			line([18.7,16.2,15.,4.8,18.4,4.2])
			dot(18.9,7.6,1.3,lamp())
		"rest":
			dot(17.4,6.4,3.2,lamp())
			line([2.,13.4,7.,8.,11.4,12.6],1.4)
			line([2.2,16.8,16.8,14.2,21.8,18.4,7.,21.4,2.2,16.8])
			line([7.4,15.9,12.2,20.3],1.1)
		"fish":
			line([1.8,7.6,6.6,11.,11.,7.2,16.,6.6,20.,8.8,22.4,12.,20.,15.2,16.,17.4,11.,16.8,6.6,13.,1.8,16.4,3.4,12.,1.8,7.6])
			dot(18.2,11.,1.25,lamp())
			draw_arc(Vector2(19.6,12.),5.6,2.4,3.88,18,tint,1.3,true)
			line([10.4,10.6,11.8,12.,10.4,13.4],1.1)
		"walk":
			dot(13.7,4.,2.5)
			line([5.,12.6,7.8,9.2,12.2,8.4,15.6,11.8,19.6,12.2],2.1)
			line([12.,9.,10.6,14.2,6.4,21.],2.5)
			line([10.8,14.,14.8,16.6,16.8,21.4],2.5)
		"pause":
			for x in [8.,16.]:line([x,4.,x,20.],3.2)
		"film":
			hoop(11.2,11.2,9.1)
			for i in 5:
				var p:=Vector2.from_angle(1.13+i*TAU/5.)*5.2
				dot(11.2+p.x,11.2+p.y,1.95,lamp())
			dot(11.2,11.2,1.25)
			line([11.2,20.3,17,20.3,20.4,21.4,22.8,21.2])
		"garage":
			line([2.4,21,2.4,9.4,12,3.2,21.6,9.4,21.6,21],0.)
			line([5.8,12.,18.2,12.,18.2,21.,5.8,21.,5.8,12.])
			for y in [15.,18.]:line([6.4,y,17.6,y],1.1)
			dot(12.,8.2,1.35,lamp())
		"rotate":
			draw_arc(Vector2(12.,12.),8.,-.94,4.06,38,tint,stroke,true)
			line([6.,3.,6.,8.6,11.,8.6])
		"settings":
			for j in 3:
				var r:=5.+j*7.
				var k:=8.+j%2*8.
				line([2.5,r,21.5,r],1.5)
				dot(k,r,3.1)
				dot(k,r,1.35,lamp() if tint.get_luminance()>.42 else UI.INK)
		_:
			draw_arc(Vector2(12.,9.),7.34,PI*.792,PI*2.208,32,tint,stroke,true)
			line([6.17,13.46,12.,22.,17.83,13.46])
			dot(12.,9.,2.7,lamp())
