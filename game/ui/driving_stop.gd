extends Control
## Passenger cue, tied to the same stop offsets and loop as Streets.drive.
const Ink:=preload("res://game/ui/driving_ink.gd")
const Face:=Ink.Face
var names:={}
var stop:=-1.
var destination:=""
var detail:=""
var requested:=false
var opened:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(444.,126.)
	position=Vector2(42.,35.)
	hide()

func identify(trip,stops:Array)->void:
	names.clear()
	for s:float in trip.stops:
		var pos:Vector2=trip.point(s)
		var heading:Vector2=trip.heading(s)
		if is_zero_approx(s):
			names[s]="Лыжная"
			continue
		if absf(s-trip.station)<70.:
			names[s]="Станция Письмянка"
			continue
		# Use the platform on this side of the road, facing this bus.
		for row:Array in stops:
			var offset:=Vector2(row[0],row[1])-pos
			if offset.length_squared()>60. or heading.dot(Vector2(row[2],row[3]))<.98:continue
			if offset.dot(heading.orthogonal())> -4.:continue
			var label:String=row[4]
			if label=="6 школа":label="Школа № 6"
			if not label.is_empty():names[s]=label
			break

func display(ride,stops:Array)->void:
	var line=ride.line
	if not line or not line.online:
		hide()
		return
	if not visible:
		identify(line.trip,stops)
		show()
	var doors:bool=ride.at_stop()
	var point:float=line.last_stop
	var distance:=INF
	if not doors:
		for s:float in line.trip.stops:
			if s==line.last_stop:continue
			var gap:=fposmod(s-line.s,line.trip.length)
			if gap<distance:
				distance=gap
				point=s
	var wording:="Двери открыты" if doors else "Через "+Ink.distance(distance)
	if point==stop and detail==wording and ride.request==requested and opened==doors:return
	stop=point
	opened=doors
	requested=ride.request
	detail=wording
	destination=names.get(point,"Остановка")
	queue_redraw()

func _draw()->void:
	var c:=Ink.BRASS if not requested else Ink.SUN
	var origin:=Vector2(49.,57.)
	Ink.shade(self,origin+Vector2(101.,.0),Vector2(371.,152.),.74)
	draw_circle(origin,39.,Color(Ink.DARK,.63),true,-1.,true)
	draw_arc(origin,39.,.0,TAU,82,c,2.,true)
	draw_arc(origin,45.,-1.11,1.11,21,Color(c,.54),1.6,true)
	Face.label(self,"5",origin+Vector2(0,16.),46,c,690,false,0,.5)
	Face.label(self,detail,Vector2(115.,27.),19,Ink.BRASS,640,false,0,.0,.61)
	Face.label(self,destination,Vector2(114.,65.),31,Ink.LIGHT,680,false,0,.0,.59)
	var sub:="Выйти" if opened else ("Отменить выход" if requested else "Выйти на следующей")
	Ink.key(self,"C",Vector2(115.,98.))
	Face.label(self,sub,Vector2(161.,105.),19,Ink.LIGHT,570,false,0,.0,.71)
