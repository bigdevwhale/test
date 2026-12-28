extends Control
## Thin, hand drawn signs in a 24-unit optical square. The same outlines
## are used in list entries, the atlas symbols, controls and chapter marks.
const UI=preload("res://game/ui/skin.gd")
var kind:="pin"
var tint:=UI.SEA
var stroke:=1.68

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

func line(coords:Array,w:=.0)->void:
	var path:=PackedVector2Array()
	for i in range(0,coords.size()-1,2):path.append(Vector2(coords[i],coords[i+1]))
	var lw:=stroke if w==.0 else w
	draw_polyline(path,tint,lw,true)
	for j in [0,path.size()-1]:draw_circle(path[j],lw*.485,tint,true,-1,true)

func hoop(x:float,y:float,r:float)->void:
	draw_arc(Vector2(x,y),r,-PI,PI,40,tint,stroke,true)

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
			line([11,20,20,20,16,14,19,14,14.6,8.5,17,8.5,12,2,7,8.5,9.4,8.5,5,14,8,14,4,20,11,20])
			line([12.,20.,12.,22.])
		"civic":
			line([2,8,12,2.4,22,8,2,8])
			for i in [5,10,14,19]:line([i,11,i,17])
			line([4,19.5,20,19.5])
			line([2,22,22,22])
		"house":
			line([2.,11.,12.,2.,22.,11.])
			line([5.,9.,5.,21.,10.,21.,10.,14.,14.,14.,14.,21.,19.,21.,19.,9.])
		"water":
			for j in [7,12.5,18]:
				var pts:=PackedVector2Array()
				for i in 41:pts.append(Vector2(i*.5+2,j+sin(i*PI*.1)*1.47))
				draw_polyline(pts,tint,stroke,true)
		"wheel":
			hoop(12.,10.,8.3)
			hoop(12.,10.,1.7)
			for i in 8:
				var p:=Vector2.UP.rotated(i*TAU/8.)
				draw_line(Vector2(12,10)+p*2.9,Vector2(12,10)+p*8.,tint,1.16,true)
			line([7,22.,12,12,17.,22.])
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
			line([2.,5.,9.,2.4,15.,5.,22.,2.4,22.,19.,15.,21.6,9.,19.,2.,21.6,2.,5.])
			line([9.,2.4,9.,19.])
			line([15.,5.,15.,21.6])
		"camera":
			line([2.,7.,6.5,7.,8.5,4.,15.5,4.,17.5,7.,22.,7.,22.,20.,2.,20.,2.,7.])
			hoop(12,13,4.27)
			line([18.7,9.6,19.1,9.6],1.6)
		"postcard":
			line([2,4,22,4,22,20,2,20,2,4])
			line([3.,18.,9.,11.5,13.,15.,16.6,11.8,22.,17.2])
			hoop(7,8.4,1.46)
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
			line([13.,3.,5.,3.,5.,21.,13.,21.])
			line([10.,12.,22.,12.])
			line([17.,7.,22.,12.,17.,17.])
		"book":
			line([2.,4.5,6.4,4.,9.,4.4,12.,6.,15.,4.4,17.6,4.,22.,4.5,22.,18.5,17.,18.,14.4,18.75,12.,20.,9.6,18.75,7.,18.,2.,18.5,2.,4.5])
			line([12.,6.,12.,20.])
		"library":
			for x in [3.,7.,12.]:
				line([x,4.,x,20.])
			line([16.,5.,21.,20.],2.)
		"bookmark":
			line([5.5,2.7,18.5,2.7,18.5,21.,12.,16.8,5.5,21.,5.5,2.7])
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
			hoop(12.,12.,4.7)
			for j in 8:
				var a:=Vector2.UP.rotated(j*PI*.25)
				draw_line(Vector2.ONE*12.+a*7.7,Vector2.ONE*12.+a*10.45,tint,stroke,true)
		"moon":
			draw_arc(Vector2(12.,12.),9.,.17,4.52,31,tint,stroke,true)
			draw_arc(Vector2(18.86,5.65),8.09,1.31,3.46,31,tint,stroke,true)
		"lock":
			draw_arc(Vector2(12.,9.),5.,PI,TAU,22,tint,stroke,true)
			line([5.,10.,19.,10.,19.,21.,5.,21.,5.,10.])
			line([12.,14.,12.,16.8],1.9)
		"car":
			line([2.4,11.,4.7,9.,6.8,4.7,17.2,4.7,19.3,9.,21.6,11.,21.6,17.4,2.4,17.4,2.4,11.])
			line([4.7,9.,19.3,9.])
			line([5.4,13.,8.,13.])
			line([16.,13.,18.6,13.])
			line([5.3,18.3,5.3,20.2],3.2)
			line([18.7,18.3,18.7,20.2],3.2)
		"bike":
			hoop(5.1,16.3,4.)
			hoop(18.9,16.3,4.)
			line([5.1,16.3,8.75,9.3,15.7,8.,11.5,16.3,5.1,16.3])
			line([11.5,16.3,7.7,6.6])
			line([5.8,6.5,10.,6.5])
			line([18.9,16.3,14.4,4.,18.4,4.])
		"rest":
			draw_arc(Vector2(17.,6.),3.,-PI,PI,25,tint,stroke,true)
			line([2.,17.,4.,16.,7.,14.,10.,14.,15.,16.8,18.,17.,22.,16.])
			line([2.,21.,8.,20.,16.,21.,22.,20.])
			line([2.,11.,4.4,14.,4.8,9.])
		"fish":
			line([1.5,8.,6.,10.8,9.,8.,13.,6.6,17.,7.,20.,9.,22.5,12.,20.,15.,17.,17.,13.,17.4,9.,16.,6.,13.2,1.5,16.,1.5,8.])
			draw_circle(Vector2(17.5,11.3),1.08,tint,true,-1,true)
			draw_arc(Vector2(20.3,12.),6.3,2.37,3.9,18,tint,1.36,true)
		"walk":
			hoop(13.45,3.9,2.18)
			line([5.,12.5,7.4,9.,12.,8.,16.,11.5,20.2,12.])
			line([12.,8.,10.5,14.,6.,21.])
			line([10.5,14.,15.,16.5,17.3,21.5])
		"pause":
			for x in [8.,16.]:line([x,4.,x,20.],3.2)
		"rotate":
			draw_arc(Vector2(12.,12.),8.,-.94,4.06,38,tint,stroke,true)
			line([6.,3.,6.,8.6,11.,8.6])
		"settings":
			for j in 3:
				var r:=5.+j*7.
				var k:=8.+j%2*8.
				line([2.5,r,k-2.5,r])
				line([k+2.5,r,21.5,r])
				hoop(k,r,2.4)
		_:
			draw_arc(Vector2(12.,9.),7.34,PI*.792,PI*2.208,32,tint,stroke,true)
			line([6.17,13.46,12.,22.,17.83,13.46])
			hoop(12.,9.,2.62)
