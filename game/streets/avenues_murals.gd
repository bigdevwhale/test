extends "res://game/commercial.gd"
## Original in-game interpretations of the three gable walls. Design
## coordinates run from 0..12 across and 0..16 up from the base. Shapes
## remain vector geometry with real smalt joints at walking distances.

const CHIPS := .12
const LIME := .53
const MIRROR := .92
const TEAL := Color("227e88")
const NAVY := Color("26466b")
const SKY := Color("83cdd2")
const MOSS := Color("497d56")
const GRASS := Color("99b877")
const INK := Color("343c57")
const CLAY := Color("a85f44")
const AMBER := Color("d7984f")
const SUN := Color("e9be64")
const PEARL := Color("dcd7c7")
const POWDER := Color("91a2ae")
const IRIS := Color("ac9aba")

var wall: Transform3D
var size_: Vector2
var mode: float


func prepare(f: Transform3D,w: float,base: float,h: float,surface: float) -> void:
	if not t.mats.has("av_mural"):
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/avenues_mural.gdshader")
		t.mats.av_mural=m
	size_=Vector2(w/12.,h/16.)
	wall=pos(f,-w*.5,base,.049)
	mode=surface
	dice.seed=84373


func polygon(points: PackedVector2Array,c: Color,level: float) -> void:
	var ix := Geometry2D.triangulate_polygon(points)
	if ix.is_empty():return
	c.a=mode
	var part_ := batch("av_mural",wall.origin)
	var first := part_.v.size()
	var tangent := wall.basis.x
	var z := .0047*level
	for p in points:
		p*=size_
		part_.v.append(wall*Vector3(p.x,p.y,z))
		part_.u.append(p)
		part_.c.append(c)
		part_.n.append(wall.basis.z)
		part_.t.append_array([tangent.x,tangent.y,tangent.z,1.])
	for i in range(0,ix.size(),3):
		var a := ix[i]
		var b := ix[i+1]
		var d := ix[i+2]
		if (points[b]-points[a]).cross(points[d]-points[a])<0.:
			part_.i.append_array([first+a,first+b,first+d])
		else:part_.i.append_array([first+a,first+d,first+b])


func shape_(coords: Array,c: Color,level: float) -> void:
	var pts := PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	polygon(pts,c,level)


func panel(x: float,y: float,w: float,h: float,c: Color,level: float) -> void:
	shape_([x,y,x+w,y,x+w,y+h,x,y+h],c,level)


func oval(p: Vector2,width: float,h: float,turn: float,c: Color,level: float,n:=18) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var theta := TAU*i/n
		pts.append(p+Vector2(cos(theta)*width,sin(theta)*h).rotated(turn))
	polygon(pts,c,level)


func line(points: PackedVector2Array,thickness: float,c: Color,level: float) -> void:
	var outline := PackedVector2Array()
	for i in points.size():
		var a := points[maxi(0,i-1)]
		var b := points[mini(points.size()-1,i+1)]
		var n := a.direction_to(b).orthogonal()*(thickness*.5)
		outline.append(points[i]+n)
		outline.insert(0,points[i]-n)
	polygon(outline,c,level)


func stroke(coords: Array,thickness: float,c: Color,level: float) -> void:
	var pts := PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	line(pts,thickness,c,level)


func stem(p: Vector2,a: Vector2,b: Vector2,q: Vector2,width: float,c: Color,level: float) -> void:
	var points := PackedVector2Array()
	for i in 16:points.append(p.bezier_interpolate(a,b,q,i/15.))
	line(points,width,c,level)


func leaf(p: Vector2,axis: Vector2,w: float,c: Color,level: float) -> void:
	var offset := axis.orthogonal().normalized()*w
	var tip := p+axis
	var bow := p+axis*.46
	var left := PackedVector2Array([p,p+axis*.22+offset*.72,bow+offset,tip-axis*.23+offset*.58,tip,bow+offset*.089])
	var right := PackedVector2Array([p,bow+offset*.053,tip,bow-offset*.747,p+axis*.17-offset*.379])
	polygon(left,c.lightened(.094),level)
	polygon(right,c.darkened(.168),level)
	shape_line(p,bow+offset*.076,tip,w*.084,c.lightened(.338),level+1.)


func shape_line(p: Vector2,a: Vector2,b: Vector2,width: float,c: Color,level: float) -> void:
	line(PackedVector2Array([p,a,b]),width,c,level)


func flower(p: Vector2,scale_: float,angle: float) -> void:
	for i in 5:
		var spin := angle+TAU*i/5.
		var offset := Vector2.from_angle(spin)*scale_
		var tint := Color("f1e9e2") if i%2 else Color("dedfe6")
		oval(p+offset*.53,.553*scale_,.396*scale_,spin,tint,15.+.243*i,12)
		oval(p+offset*.204,.261*scale_,.071*scale_,spin,Color("d4bdc5"),17.,9)
	oval(p,.201*scale_,.174*scale_,angle,AMBER,19.,9)
	for i in 5:
		var offset := Vector2.from_angle(TAU*i/5.)*scale_*.201
		oval(p+offset,.044*scale_,.054*scale_,angle,SUN,20.,6)


func water(f: Transform3D,w: float,base: float,h: float) -> void:
	# Shashina 1A. White return, five punched windows in the left margin,
	# blossom above a spring and a distant band of foothills.
	prepare(f,w,base,h,LIME)
	var win_x := -.5*w+w*.131
	for i in 5:
		var win := pos(f,win_x,base+(i+.251)*h/5.,.185)
		t.blocks.room(win,1.021,1.551,true)
		part(win,Vector3(.0,-.071,.009),1.187,.054,.299,Color("b8b9b1"),"slate")
	if t.restoring:return
	panel(.054,.019,11.89,15.857,Color("e2e3dc"),0.)
	panel(1.11,1.042,10.17,14.01,NAVY,1.)
	shape_([1.11,9.52,3.8,7.88,5.51,8.314,8.11,8.642,11.28,7.6,11.28,15.052,1.11,15.052],TEAL,2.)
	var current := PackedVector2Array()
	for i in 13:
		var x := 1.16+i*.84
		current.append(Vector2(x,7.794+.55*sin(.736*x)))
	line(current,.78,Color("4b95b6"),3.)
	for i in 12:
		var x := 1.18+i*.826
		var tint := [TEAL,Color("3c9baf"),Color("5494ad"),Color("5bbcc0")][i%4] as Color
		shape_([x,8.1,x+.786,7.73,x+1.015,9.25,x+.426,10.74,x+.07,9.51],tint,3.6)
	var centre := Vector2(6.223,9.626)
	for i in 7:
		var rx := .429+i*.557
		for side in 2:
			var start := -.932+.211*i+PI*side
			var path := PackedVector2Array()
			for j in 17:
				var a := start+2.613*j/16.
				var p := Vector2(cos(a)*rx,sin(a)*rx*.557)
				path.append(centre+p.rotated(.23))
			line(path,.057+.019*i,Color("cedad6") if i%3 else SKY,5.+i*.44)
	# Faint landscape across the lower corner and a flock of drifting petals.
	shape_([2.62,1.726,2.62,6.239,7.534,6.584,7.46,2.25],CHALK,4.)
	shape_([2.79,1.972,2.79,6.064,7.371,6.384,7.29,2.39],Color("add2d5"),5.)
	shape_([2.79,4.82,4.31,5.611,5.12,5.352,6.33,5.748,7.319,5.176,7.29,2.392,2.79,1.979],Color("7da78a"),6.)
	shape_([2.79,1.992,2.79,4.213,4.83,4.672,5.49,4.592,7.317,4.85,7.29,2.392],GRASS,7.)
	for i in 17:
		var p := Vector2(3.21+.215*i,2.326+.219*float(i%3))
		leaf(p,Vector2(dice.randf_range(-.291,.307),dice.randf_range(.671,1.174)),.123,Color("d9dcb6"),8.)
	for i in 12:
		var p := Vector2(dice.randf_range(3.,10.29),dice.randf_range(7.21,12.37))
		leaf(p,Vector2.from_angle(.916+TAU*i/12.)*dice.randf_range(.51,.912),.182,
			SKY if i%2 else Color("f0eee3"),10.)
	for i in 7:
		var p := Vector2(8.234+.321*i,2.174+.573*i)
		leaf(p,Vector2.from_angle(.58+1.671*i)*1.233,.221,Color("4a466c") if i%2 else SKY,10.)
	stem(Vector2(11.13,14.74),Vector2(7.96,15.26),Vector2(7.863,11.66),Vector2(4.79,11.39),.093,INK,10.)
	for i in 13:
		var a := .9*i
		var u := float(i)/12.
		var p := Vector2(4.617+5.967*u,11.31+3.073*u)
		var d := Vector2(cos(a)*1.327,-.36+sin(a)*1.314)
		leaf(p,d,.318+.057*cos(a),GRASS if i%2 else MOSS,11.)
	for row in [[8.9,13.21,1.076,.55],[7.35,12.64,.772,.21],[9.595,14.341,.64,.04],[6.02,13.471,.64,.378]]:
		flower(Vector2(row[0],row[1]),row[2],row[3])

func labor(f: Transform3D,w: float,base: float,h: float) -> void:
	# Lenina 6. The muted smalt palette and stepped surround follow the
	# site. The workers, oil derrick and easel are new drawings.
	prepare(f,w,base,h,CHIPS)
	if t.restoring:return
	var red := Color("a34c3d")
	var brass := Color("bf904e")
	var dark := Color("41526a")
	var smoke := Color("bfb2a2")
	for x in [2.91,8.35]:
		panel(x,.057,.688,15.691,POWDER,1.)
		panel(x-.261,.057,.252,15.691,brass,1.)
		panel(x+.205,.471,.268,14.61,dark,2.)
	panel(2.313,2.447,7.383,11.948,smoke,3.)
	panel(2.051,2.819,7.901,11.17,dark,4.)
	panel(1.957,3.019,8.134,10.819,brass,5.)
	panel(2.17,3.237,7.695,10.422,POWDER,6.)
	for s: float in [-1.,1.]:
		var x := 6.+s*4.064
		panel(x-.156,3.364,.263,9.392,CLAY,6.)
		panel(x+.191,3.412,.146,9.885,dark,7.)
		for i in 9:
			panel(x-.135,3.56+i*1.042,.447,.126,PEARL if i%2 else red,8.)
	panel(2.667,3.538,6.693,9.755,Color("748297"),7.)
	# A rising sun behind the industrial silhouette.
	oval(Vector2(6.425,10.391),2.014,2.159,.27,red,8.,30)
	oval(Vector2(6.537,10.566),1.682,1.609,.0,AMBER,9.,30)
	oval(Vector2(6.58,10.548),1.298,1.242,.0,SUN,10.,22)
	for i in 13:
		var theta := .257+i*.197
		var p := Vector2(6.45,10.37)
		var d := Vector2.from_angle(theta)
		line(PackedVector2Array([p+d*2.17,p+d*(2.473+.207*cos(3.13*i))]),.102,PEARL,10.)
	for row in [[2.93,6.3,.51,4.57],[3.58,6.34,.73,3.71],[4.49,6.16,.41,2.981],[8.49,5.9,.49,5.021]]:
		panel(row[0],row[1],row[2],row[3],brass,10.)
		for i in 4:
			panel(row[0]+.123,row[1]+.361+i*.686,row[2]*.628,.282,red if i%2 else dark,11.)
	stroke([3.11,7.37,4.143,12.741,4.633,12.741,5.681,7.37],.181,NAVY,12.)
	for i in 4:
		var y := 8.056+i*1.059
		var span := 1.091-.189*i
		stroke([4.391-span,y,4.391+span,y,4.579-span,y+.994,4.214+span,y+.994],.076,PEARL,13.)
	panel(3.46,12.534,1.649,.167,INK,14.)
	for i in 4:
		var y := 3.739+i*.279
		stem(Vector2(2.932,y),Vector2(4.197,y+.53),Vector2(6.317,y-.716),Vector2(9.148,y+.178),.113,POWDER if i%2 else SUN,13.)
	worker(Vector2(4.84,4.35),1.05,Color("315271"),Color("c4d2d3"),true)
	worker(Vector2(7.23,4.491),.939,Color("864b3e"),Color("d4b28b"),false)
	stroke([7.391,4.346,8.56,8.086,9.216,4.416],.093,INK,18.)
	panel(7.836,5.49,1.267,1.863,PEARL,19.)
	shape_([7.963,5.63,7.963,6.527,8.322,6.91,8.769,6.317,8.995,6.501,8.995,5.632],TEAL,20.)
	stroke([7.811,5.423,9.23,5.423],.135,AMBER,21.)
	stroke([2.57,3.21,6.22,3.091,9.57,3.34],.097,INK,21.)


func worker(p: Vector2,s: float,coat: Color,glow: Color,helmet: bool) -> void:
	var turn := 1. if helmet else -1.
	var x := p.x
	var y := p.y
	var shadow := INK
	# Two legs, a lit trouser crease and turned work boots.
	for side: float in [-1.,1.]:
		var ankle := Vector2(x+side*.47*s,y+.161*s)
		var knee := Vector2(x+side*.328*s,y+.989*s)
		var hip := Vector2(x+side*.247*s,y+2.01*s)
		shape_line(hip,knee,ankle,.437*s,shadow,14.)
		shape_line(hip+Vector2.RIGHT*.081,knee+Vector2.RIGHT*.074,ankle,.135*s,glow,15.)
		oval(ankle+Vector2.RIGHT*side*.117,.344*s,.149*s,.0,shadow,16.,8)
	var torso := PackedVector2Array()
	for q in [Vector2(-.612,1.83),Vector2(-.779,3.205),Vector2(-.302,3.683),Vector2(.512,3.461),Vector2(.698,2.924),Vector2(.489,1.712)]:
		torso.append(p+s*q)
	polygon(torso,coat,16.)
	stroke([x-.473*s,y+3.26*s,x-.24*s,y+2.98*s,x-.075*s,y+1.91*s],.132,glow,17.)
	stroke([x-.476*s,y+1.954*s,x+.488*s,y+1.864*s],.109,AMBER,18.)
	var head := p+Vector2(.0,3.947*s)
	oval(head,.437*s,.523*s,.02,INK,16.,12)
	oval(head+Vector2(.108*turn,-.091)*s,.339*s,.449*s,.201*turn,glow,17.,10)
	stroke([x+.181*turn*s,y+4.083*s,x+.267*turn*s,y+3.836*s,x+.168*turn*s,y+3.807*s],.058,shadow,18.)
	if helmet:
		oval(head+Vector2(.0,.322)*s,.523*s,.29*s,.064,AMBER,18.,12)
		panel(x-.511*s,y+4.114*s,1.112*s,.133*s,PEARL,19.)
	else:
		oval(head+Vector2(.126,.316)*s,.463*s,.329*s,.166,INK,18.,12)
		oval(head+Vector2(.458,.154)*s,.213*s,.191*s,.07,Color("8c513f"),19.,9)
	var elbow := Vector2(x+.746*turn*s,y+2.38*s)
	var hand := Vector2(x+.975*turn*s,y+2.96*s)
	shape_line(Vector2(x+.464*turn*s,y+3.268*s),elbow,hand,.249*s,glow,19.)
	oval(hand,.173*s,.224*s,.149,glow,20.,9)
	var tool := Vector2(.42*turn,1.21)*s
	line(PackedVector2Array([hand-tool*.451,hand+tool]),.059,PEARL,21.)


func hills(f: Transform3D,w: float,base: float,h: float) -> void:
	# Lenina 6A. Three arched colour fields looking across a meadow. A
	# crooked mirrored stream catches the changing sky on the middle field.
	prepare(f,w,base,h,LIME)
	if t.restoring:return
	var pink := Color("cc9ba8")
	var blush := Color("e6ad89")
	var meadow := Color("69836b")
	var evening := Color("d88576")
	panel(.034,.013,11.92,15.746,Color("dfddd2"),0.)
	for row in [[2.282,10.822,1.48,pink],[5.817,12.994,1.92,IRIS],[9.581,10.73,1.687,blush]]:
		var x := float(row[0])
		var y := float(row[1])
		var radius := float(row[2])
		var c := row[3] as Color
		oval(Vector2(x,y),radius,radius,.0,c,2.,27)
		panel(x-radius,1.248,radius*2.,y-1.228,c,2.3)
	# Left arch, trees and a low blue pond.
	shape_([.803,1.249,.803,7.54,1.536,7.97,2.096,8.731,3.743,7.012,3.743,1.249],meadow,3.)
	shape_([.803,1.249,.803,4.43,1.81,4.852,2.293,4.699,3.744,5.318,3.744,1.249],Color("4a86b5"),4.)
	for i in 6:
		var y := 1.518+i*.411
		stroke([.94,y,1.548,y+.094,2.672,y-.066,3.53,y+.14],.087,SKY,5.)
	stem(Vector2(1.097,4.895),Vector2(1.988,6.822),Vector2(1.29,10.138),Vector2(2.715,11.621),.217,INK,6.)
	for i in 17:
		var p := Vector2(dice.randf_range(1.322,3.153),dice.randf_range(7.29,11.479))
		oval(p,.443,.482,dice.randf(),meadow if i%3 else MOSS,7.+.073*i,8)
		if i%2:flower(p,.327,.377*i)
	for i in 14:
		var p := Vector2(.988+.169*i,4.664+.184*sin(i))
		leaf(p,Vector2(.119*sin(i),.813+.167*cos(i)),.174,GRASS,8.)
	# Right arch, broad slopes in low sun.
	oval(Vector2(9.93,10.778),.581,.581,.0,Color("f1d7ad"),4.,22)
	for i in 7:
		var y := 9.812-i*1.098
		var c := [evening,CLAY,blush,MOSS,TEAL,pink,meadow][i] as Color
		shape_([7.905,1.25,7.905,y,8.764,y+.396*sin(i),9.416,y+.434*cos(i*.597),
			10.234,y-.244,11.254,y+.136,11.254,1.25],c,5.+i)
	for i in 13:
		var p := Vector2(dice.randf_range(8.239,10.8),dice.randf_range(2.01,5.96))
		oval(p,.163,.117,.096*i,Color("db9fac"),13.+i*.07,7)
	# Inlay follows the shape of the stream with a metallised normal map.
	var path := PackedVector2Array()
	for i in 27:
		var y := 1.306+.511*i
		path.append(Vector2(5.865+sin(y*1.171)*(.637-.021*y),y))
	mode=MIRROR
	line(path,.193,Color("acb5bf"),4.)
	shape_([3.899,1.248,3.899,6.994,4.474,7.613,5.158,7.921,5.67,8.705,6.944,8.773,7.692,8.237,7.692,1.248],Color("9ba5ab"),5.)
	for i in 47:
		var p := Vector2(dice.randf_range(4.06,7.612),dice.randf_range(1.45,6.812))
		var c := POWDER.lerp(PEARL,dice.randf())
		oval(p,.066,.132,dice.randf_range(-.31,.31),c,6.21+i*.024,6)
	mode=LIME
	for i in 11:
		var p := Vector2(4.261+.291*i,1.99+.383*i)
		leaf(p,Vector2(.308*cos(i),.67),.076,INK.lightened(.128),9.)
