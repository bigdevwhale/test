extends RefCounted
## Paths run along the paths that Walker can traverse. The gate over the railway
## is on two levels. Stop the pointer leading the player under the bridge.
const GEARS:={
	"plate":preload("res://game/stories/plate/instrument.gd"),
	"echo":preload("res://game/stories/echo/instrument.gd"),
	"beacon":preload("res://game/stories/beacon/instrument.gd"),
	"ticket":preload("res://game/stories/ticket/instrument.gd")
}
# From the first walk to the photograph without cutting through a courtyard.
# The same line is shown on the paper map. Only guide walkers close to it.
const FROM_ALLEY:=[[291.96,299.04],[308.53,277.5],[374.35,208.5],[376.65,196.5],[398.01,174.5],[401.48,158.5],[401.87,129.5],[423.86,104.5],[418.02,96.5],[418.65,93.5],[445.47,61.5],[441.38,47.5],[399.77,5.5],[399.9,2.5],[409.35,-8.5],[408.03,-16.5],[404.15,-22.5],[341.53,-83.5],[340.02,-86.5],[342,-93.5],[331.38,-105.35],[321.5,-106.99]]
const VIA:={
	"plate":[
		[[297,-125],[290.77,-131.28],[289.51,-134.53],[288.064,-141.913],[285.156,-154.707],[284.36,-156.28],[283.17,-161.51],[282.15,-166.92],[291.5,-171.64],[294.35,-172.19],[299.89,-173.65]],
		[[303.71,-178.92],[305.79,-179.39],[308.32,-178.46],[318.91,-180.05],[331.19,-181.65],[341.41,-180.16],[348.83,-179.63],[352.09,-184.38],[356.58,-189.67],[360.67,-194.91],[363.73,-200.51],[367.71,-207.39],[379,-219.61],[394.22,-246.12]]],
	"echo":[
		[[-614.598,-231.137],[-613.884,-226.645],[-609.037,-208.006],[-608.395,-203.759],[-608.48,-200.791],[-609.409,-196.512],[-612.942,-185.158],[-598.915,-146.709],[-591.57,-125.57],[-572.84,-130.44],[-562.9,-134.92],[-556.77,-140.91],[-550.74,-148.13],[-551.43,-139.42],[-550.48,-126.52],[-542.31,-122.32]],
		[[-533.158,-111.543],[-531.168,-106.564],[-529.059,-90.718],[-523.671,-72.438],[-522.09,-68.39],[-517.197,-63.472],[-516.11,-61.36],[-507.62,-59.86],[-491.7,-63.31],[-463.41,-76.55],[-448.79,-82.46],[-437.5,-86.34],[-427.28,-87.29],[-420.06,-92.68]]],
	"beacon":[
		[[1173.24,-530.94],[1173.43,-533.1],[1174.01,-535.06],[1176.03,-538.8],[1177.36,-540.33],[1179.08,-541.65],[1189.57,-546.32],[1199.09,-552.94],[1209.43,-559.34],[1219.57,-566.57],[1233.87,-576],[1237.74,-578.12],[1244.09,-580.75]],
		[[1247.85,-583.21],[1256.18,-590.96],[1262.87,-594.67],[1266.09,-597.02],[1273.67,-604.6],[1281.28,-613.38],[1284.48,-615.75],[1288.14,-616.66],[1292.29,-616.89],[1300.21,-616.19],[1305.54,-616.57],[1307.13,-617.09],[1308.64,-618],[1312.74,-621.66],[1315.36,-630.88],[1315.4,-632.67],[1314.86,-634.27],[1311.9,-638.85],[1305.9,-642.36],[1305.07,-640.78],[1302.53,-638.2],[1300.74,-637.45],[1302.6,-631.2]]],
	"ticket":[
		[[50.5,3887],[46,3901],[49,3919]],
		[[62,3926],[78,3929],[85,3926],[91,3911],[96,3909],[101.1449,3911.338],[100.3369,3915.256],[97.50887,3928.967]]]
}
var sites:={}
var route:=PackedVector2Array()
var aim:=Vector2.INF
var distance:=.0
var following:=false
var rest:=PackedFloat32Array()

func _init()->void:
	for id:String in GEARS:sites[id]=GEARS[id].sites()

func select(id:String,station:int)->void:
	route.clear()
	rest.clear()
	if id.is_empty():return
	if id=="plate" and station==0:
		for xy:Array in FROM_ALLEY:route.append(Vector2(xy[0],xy[1]))
	if station>0:
		route.append(sites[id][station-1].at)
		for point:Array in VIA[id][station-1]:route.append(Vector2(point[0],point[1]))
	route.append(sites[id][station].at)
	measure()

func measure()->void:
	rest.resize(route.size())
	if not rest.is_empty():rest[-1]=.0
	for i in range(route.size()-2,-1,-1):rest[i]=rest[i+1]+route[i].distance_to(route[i+1])

func point(p:Vector2,under:=false)->void:
	following=false
	if route.is_empty():
		aim=Vector2.INF
		return
	aim=route[-1]
	distance=p.distance_to(aim)
	if route.size()<2 or (distance<4.2 and not under):return
	var nearest:=INF
	var closest:=Vector2.INF
	var index:=0
	for i in range(1,route.size()):
		if under and i>=route.size()-1:break
		var q:=Geometry2D.get_closest_point_to_segment(p,route[i-1],route[i])
		var length:=p.distance_to(q)
		if length<=nearest:
			nearest=length
			index=i
			closest=q
	if nearest>24.:return
	following=true
	distance=nearest+rest[index]+closest.distance_to(route[index])
	# 4 m of look-ahead lets the marker clear a bend instead of pointing backwards.
	var reach:=maxf(.0,4.1-nearest*.71)
	aim=closest
	for i in range(index,route.size()):
		var len:=aim.distance_to(route[i])
		aim=aim.move_toward(route[i],reach)
		if reach<=len:break
		reach-=len
