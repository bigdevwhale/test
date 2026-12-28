extends "res://game/streets/lermontova_west.gd"
## Tolstogo between Sadrieva and Shashina: one line of kerb with round
## corners, uncut grass up to the walls, the trodden path before no. 8 and the
## pole with its strut at no. 6. Panoramas of 25 May 2025 (av_s1187, n1, n2,
## p0). The axis is the one of tools/photo_tolstogo.py.

const TL_AXIS := [Vector2(-446.68,2080.41),Vector2(-407.19,2051.3),Vector2(-363.36,2016.52),Vector2(-296.1,1964.16),Vector2(-263.99,1940.08)]
const TL_HALF := 2.92
var lush: Array[Vector3] = []
## Kerb between the side lanes: side, from, to along the street.
const TL_KERBS := [[1.,9.,43.5],[1.,59.4,184.5],[1.,194.5,220.],[-1.,9.,44.],[-1.,51.,105.],[-1.,114.5,184.5],[-1.,194.5,220.]]


func finish() -> void:
	wear.seed = 1187
	for run: Array in TL_KERBS:_tl_kerb(run[0],run[1],run[2])
	# Path on the south side, worn across the lawn of no. 8 to both porches.
	var line := []
	for i in 36:
		var s := 58.5+i*3.55
		line.append(_tl_at(s,8.3+.3*sin(s*.09)+.16*sin(s*.23)))
	trodden(line,1.25)
	line = []
	for i in 11:line.append(_tl_at(11.+i*3.7,6.7+.2*sin(i*.9)))
	trodden(line,1.2)
	# Up the slope of the pink block, av_s1112p1.
	line = []
	for i in 19:
		var k := i/18.
		var p := Vector2(-456.9,2077.6).lerp(Vector2(-466.9,2069.9),k)
		p += Vector2(.61,.79)*(.55*sin(k*4.2)+.12*sin(k*11.))
		line.append(p)
		for side: float in [-1.,1.]:
			for j in 3:
				var q := p+Vector2(.61,.79)*side*wear.randf_range(.16,.5)+Vector2(wear.randf_range(-.3,.3),0)
				lush.append(t.gy(q.x,q.y))
	trodden(line,.36)
	for strip: Array in [[58.,184.,3.4,7.4],[58.,184.,9.4,17.4],[10.,48.,3.4,5.8],[10.,48.,7.6,10.8],[115.,184.,-8.6,-3.4],[52.,104.,-9.,-3.4],[10.,43.,-8.,-3.4]]:
		_tl_grass(strip[0],strip[1],strip[2],strip[3],.6)
	# Slope of the pink block towards the crossing.
	for i in 520:
		var a := wear.randf()
		var b := wear.randf()
		var p := Vector2(-500.,2027.).lerp(Vector2(-463.,2078.5),a)+Vector2(.81,-.586)*b*9.5
		if t.world.on(p.x,p.y).r<.15 and t.world.on(p.x,p.y).g<.15:lawns.append(t.gy(p.x,p.y))
	_tl_slope_kerb()
	_tl_meadow()
	_tl_pole()
	_tl_corner()
	_tl_lush()
	super.finish()


func _tl_at(s: float,n: float) -> Vector2:
	var from := 0.
	for i in TL_AXIS.size()-1:
		var a: Vector2 = TL_AXIS[i]
		var b: Vector2 = TL_AXIS[i+1]
		var l := a.distance_to(b)
		if s<=from+l or i==TL_AXIS.size()-2:
			var d := (b-a)/l
			return a+d*(s-from)+Vector2(-d.y,d.x)*n
		from += l
	return TL_AXIS[-1]


func _tl_kerb(side: float,s0: float,s1: float) -> void:
	var line: Array[Vector2] = []
	var r := 3.4
	for i in 7:
		var a := PI*.5*(1.-i/6.)
		line.append(_tl_at(s0-r*sin(a),side*(TL_HALF+r*(1.-cos(a)))))
	var n := ceili((s1-s0)/2.)
	for i in range(1,n):line.append(_tl_at(lerpf(s0,s1,float(i)/n),side*TL_HALF))
	if side>0. and is_equal_approx(s1,43.5):
		# Round corner into the drive of no. 6, av_s1187p0.
		for q: Vector2 in [Vector2(-407.4,2055.2),Vector2(-405.9,2054.9),Vector2(-404.7,2055.6),Vector2(-404.,2056.9),Vector2(-402.6,2060.),Vector2(-399.8,2065.6)]:line.append(q)
		_tl_kerb_line(line,0.)
		return
	for i in 7:
		var a := PI*.5*i/6.
		line.append(_tl_at(s1+r*sin(a),side*(TL_HALF+r*(1.-cos(a)))))
	_tl_kerb_line(line,side)


func _tl_kerb_line(line: Array,side: float) -> void:
	for i in line.size()-1:
		var u := t.gy(line[i].x,line[i].y)
		var v := t.gy(line[i+1].x,line[i+1].y)
		var x := u.direction_to(v)
		var z := x.cross(U).normalized()
		# No kerb where the asphalt goes on behind it, at the mouths of lanes.
		var mid: Vector2 = (line[i]+line[i+1])*.5
		var out: Vector2 = (line[i+1]-line[i]).normalized().orthogonal()*-side
		if side!=0. and t.world.on(mid.x+out.x*1.3,mid.y+out.y*1.3).r>.62:continue
		part(Transform3D(Basis(x,z.cross(x),z),(u+v)*.5),Vector3(0,-.2,0),u.distance_to(v)+.03,.34,.16,Color("c4c0b6").darkened(.05*(i%3)),"stone")


func _tl_grass(s0: float,s1: float,n0: float,n1: float,pitch: float) -> void:
	var s := s0
	while s<s1:
		var n := n0
		while n<n1:
			var p := _tl_at(s+wear.randf_range(-.4,.4)*pitch,n+wear.randf_range(-.4,.4)*pitch)
			if t.world.on(p.x,p.y).r<.15 and t.world.on(p.x,p.y).g<.15:lush.append(t.gy(p.x,p.y))
			n += pitch
		s += pitch


func _tl_pole() -> void:
	var p := t.gy(-416.9,2065.8)
	var q := t.gy(-414.,2067.6)
	var wood := Color("b3a797")
	rod(p-U*.3,p+U*7.8,.14,wood,"ks_bark",8,.1)
	rod(q-U*.2,p+U*6.7,.11,wood.darkened(.1),"ks_bark",7,.09)
	var along := _tl_at(40.,0.)-_tl_at(30.,0.)
	var f := Transform3D(Basis(U,-atan2(along.y,along.x)+PI*.5),p)
	part(f,Vector3(0,7.4,0),1.7,.1,.1,wood.darkened(.2),"planks")
	for x: float in [-.75,-.3,.3,.75]:rod(f*Vector3(x,7.5,0),f*Vector3(x,7.67,0),.035,Color("d8dad6"),"enamel",6)
	obstacle(p,.17,6)


## Back of the diamond sign at the crossing and the brown sheet fence south of
## the lane, av_s1112p1 and x1. Length of the fence estimated.
func _tl_corner() -> void:
	var p := t.gy(-458.2,2074.5)
	rod(p-U*.2,p+U*2.9,.03,Color("a9adae"),"steel",7)
	var turn := Transform3D(Basis(U,1.15),p+U*2.5)
	part(turn.rotated_local(Vector3(0,0,1),PI*.25),Vector3(0,-.3,0),.6,.6,.03,Color("9aa2a8"),"enamel")
	_sheets([Vector2(-441.6,2108.),Vector2(-450.,2097.2),Vector2(-476.,2113.)],1.7,Color("5a3a30"))


## Knee-high fresh grass of May, greener than the roadside tufts.
func _tl_lush() -> void:
	if lush.is_empty():return
	_tl_blades()
	var out := []
	for p: Vector3 in lush:
		var size := wear.randf_range(.85,1.3)
		out.append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(size,size*wear.randf_range(.7,1.1),size)),p))
	t.many(t.shape(_lush_tuft.bind(Color("3f7222"),Color("7fae3c"))),out,[],62.,false)


func _lush_tuft(low: Color,high: Color) -> void:
	var dice_ := RandomNumberGenerator.new()
	dice_.seed = 1187
	for i in 17:
		var f := Basis(U,i*2.399963)
		var h := dice_.randf_range(.2,.4)
		var root := f*Vector3(0,-.04,dice_.randf_range(.02,.34))
		var tip := root+f.z*dice_.randf_range(.05,.18)+U*h
		var side := f.x*dice_.randf_range(.008,.014)
		var tint := low.lerp(high,dice_.randf())
		t.quad("ks_verge",root-side,root+side,tip+side*.2,tip-side*.2,tint,Rect2(0,0,1,1))


## Kerb between the asphalt and the slope of the pink block, one round corner
## from Sadrieva into the lane (av_s1112p1 and x1).
func _tl_slope_kerb() -> void:
	var a := Vector2(-505.2,2003.5)
	var b := Vector2(-456.5,2072.8)
	var c := Vector2(-455.9,2083.7)
	var e := Vector2(-497.2,2102.8)
	var line: Array[Vector2] = []
	var n := ceili(a.distance_to(b)/2.)
	for i in n:line.append(a.lerp(b,float(i)/n))
	# Quadratic corner through the crossing of both edges.
	var top := Vector2(-452.3,2078.8)
	for i in 9:
		var k := i/8.
		line.append(b.lerp(top,k).lerp(top.lerp(c,k),k))
	line.append(c.lerp(Vector2(-471.9,2096.5),.5))
	line.append(Vector2(-471.9,2096.5))
	n = 13
	for i in range(1,n+1):line.append(Vector2(-471.9,2096.5).lerp(e,float(i)/n))
	_tl_kerb_line(line,0.)


## Meadow past no. 12: tall yellowish grass and young pines (av_s1187p1).
func _tl_meadow() -> void:
	var out := []
	var eye := Vector2(-126.56,1834.91)
	for i in 2600:
		var turn := deg_to_rad(-61.27)+wear.randf_range(-1.05,1.05)
		var r := lerpf(7.5,34.,sqrt(wear.randf()))
		var p := eye+Vector2(sin(turn),-cos(turn))*r
		var on = t.world.on(p.x,p.y)
		if on.r>.1 or on.g>.1:continue
		var size := wear.randf_range(1.05,1.7)
		out.append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(size,size*wear.randf_range(.85,1.25),size)),t.gy(p.x,p.y)))
	_tl_blades()
	if not out.is_empty():t.many(t.shape(_lush_tuft.bind(Color("55762a"),Color("a3aa4a"))),out,[],70.,false)
	# Bearings from the picture, distances and heights estimated.
	var pines := []
	for q: Array in [[60.,52.,4.6],[90.,47.,5.],[122.,44.,6.4],[162.,32.,5.],[192.,31.,4.2],[214.,36.,4.8],[235.,28.,7.],[287.,27.,7.8],[410.,28.,6.8],[440.,31.,5.4],[466.,28.,6.8]]:
		var turn := deg_to_rad(-61.27)+(float(q[0])-250.)/242.
		pines.append([eye.x+sin(turn)*q[1],eye.y-cos(turn)*q[1],q[2]])
	preload("res://game/streets/yanitskogo.gd").new(t).pines(pines)


func _tl_blades() -> void:
	if t.mats.has("ks_verge"):return
	var blade := ShaderMaterial.new()
	blade.shader = load("res://game/sh/verge.gdshader")
	t.mats.ks_verge = blade
