extends "res://game/streets/avenues_base.gd"
## Large square slabs of the central alley and of the walk to the oil
## monument, laid over the coarse ground map. Grey field, rose bands: visitors'
## photographs of the alley (Yandex Maps gallery of «Центральная аллея»).

const STEP := 1.5
const KERB := Color("a39c90")
var street
var half := 0.
var between := false


func surface_() -> void:
	if t.mats.has("alley_paving"):return
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://game/sh/alley_paving.gdshader")
	surface.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
	surface.set_shader_parameter("relief",preload("res://tex/concrete_wall_006_n.jpg"))
	surface.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
	surface.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
	surface.set_shader_parameter("flake",preload("res://tex/snow_02_n.jpg"))
	t.mats.alley_paving = surface


func lay(owner_) -> void:
	street = owner_
	surface_()
	for i in range(-120,143):
		var u := i*STEP
		strip(func(a: float,v: float) -> Vector3: return street.at(a,v).origin,
			u,u+STEP,-reach(u),reach(u),-reach(u+STEP),reach(u+STEP),wide_bands(u))
	# Between the hedges: six slabs, the outer ones rose, with a low kerb.
	# The asphalt aprons of both crossings stay clear.
	between = true
	for span: Array in [[221.,291.1],[327.2,410.4]]:
		var n := ceili((span[1]-span[0])/STEP)
		for i in n:
			var u0 := lerpf(span[0],span[1],float(i)/n)
			var u1 := lerpf(span[0],span[1],float(i+1)/n)
			strip(func(a: float,v: float) -> Vector3: return street.at(a,v).origin,
				u0,u1,-2.16,1.51,-2.16,1.51,Vector2(1.3,9.),-.325)
			if t.restoring:continue
			for v: float in [-2.27,1.62]:
				var mid := (u0+u1)*.5
				var stone: Transform3D = street.at(mid,v)
				if absf(mid-254.)<2. or absf(mid-399.)<2.:continue
				var a: Vector3 = street.at(u0,v).origin
				var b: Vector3 = street.at(u1,v).origin
				var x := (b-a).normalized()
				part(Transform3D(Basis(x,stone.basis.z.cross(x),stone.basis.z),(a+b)*.5),-U*.1,a.distance_to(b),.165,.23,KERB,"stone")


func far_reach(d: float) -> float:
	# The same outline as grade() in tools/avenues.py.
	var w := 5.55 if d<545. else 2.86
	if (d>300. and d<332.) or (d>508. and d<536.):w=11.56
	for c: float in [590.,643.,675.,708.7,741.,776.]:
		var r := 9.08 if c==590. or c==776. else 7.39
		if absf(d-c)<r:w=maxf(w,r)
	return w


func monument(owner_) -> void:
	# Walk from the pool of fame to the oil monument, 16 metres wide. Rose
	# fields lie on one side, as in the photographs around the pool and nearer
	# the monument. Where one field ends and the next begins is an estimate.
	street = owner_
	surface_()
	between = false
	for i in 152:
		var d := 57.+i*1.5
		half = .5 if d<204. else 0.
		strip(func(a: float,v: float) -> Vector3: return street.at(a,-v).origin,
			d,d+1.5,-8.3,8.3,-8.3,8.3,Vector2(3.5,9.) if d<136. else Vector2(0.,5.5) if d<204. else Vector2(4.5,7.))
	# Beyond the crossing the same slabs, narrower and with rose edges. No
	# photograph shows this part from the ground, so the bands are assumed.
	half = 0.
	var stops := [288.,300.,332.,508.,536.,545.]
	for c: float in [590.,643.,675.,708.7,741.,776.]:
		var r := 9.08 if c==590. or c==776. else 7.39
		stops.append_array([c-r,c+r])
	stops.append(793.8)
	stops.sort()
	for i in stops.size()-1:
		var a0: float = stops[i]
		var a1: float = stops[i+1]
		if a1-a0<.05:continue
		var w := far_reach((a0+a1)*.5)
		var edge := 4. if w>5. else 1.95
		var n := ceili((a1-a0)/STEP)
		for j in n:
			strip(func(a: float,v: float) -> Vector3: return street.at(a,-v).origin,
				lerpf(a0,a1,float(j)/n),lerpf(a0,a1,float(j+1)/n),-w,w,-w,w,
				Vector2(edge,edge+1.) if w<9. else Vector2(9.95,9.96))


func reach(u: float) -> float:
	# The same outline as grade() in tools/avenues.py.
	var w := 5.38 if u<-110. else 5.56 if u<63. else 7.9
	w = maxf(w,sqrt(maxf(0.,274.2-(u+4.46)*(u+4.46)))+.06)
	w = maxf(w,sqrt(maxf(0.,98.6-.4225*(u+93.51)*(u+93.51)))+.06)
	w = maxf(w,sqrt(maxf(0.,73.96-(u-68.)*(u-68.)))+.06)
	return maxf(w,sqrt(maxf(0.,106.1-(u-126.)*(u-126.)))+.06)


func wide_bands(u: float) -> Vector2:
	# Rose strip under the lamps. The round squares are all grey.
	if absf(u+4.5)<18.5 or absf(u+93.5)<14.5:return Vector2(90.,91.)
	return Vector2(4.5,7.) if u>63. else Vector2(3.,4.5)


func strip(place: Callable,u0: float,u1: float,a0: float,b0: float,a1: float,b1: float,band: Vector2,middle:=0.) -> void:
	var um := (u0+u1)*.5
	for v: float in [a0*.8,middle,b0*.8]:
		var c: Vector3 = place.call(um,v)
		if not between and t.world.on(c.x,c.z).r>.42:return
	if t.restoring:return
	var origin: Vector3 = place.call(um,middle)
	var axis: Vector3 = (place.call(u1,middle)-place.call(u0,middle))
	axis.y = 0.
	axis = axis.normalized()
	var b := batch("alley_paving",origin)
	var o: int = b.v.size()
	var n := maxi(2,ceili((b0-a0)/1.9))
	for k in 2:
		for j in n+1:
			var v := lerpf(a1 if k else a0,b1 if k else b0,float(j)/n)
			var u := u1 if k else u0
			var p: Vector3 = place.call(u,v)
			p.y = t.world.ground(p.x,p.z)+(.044 if j>0 and j<n else .034)
			b.v.append(p)
			b.n.append(U)
			b.t.append_array([axis.x,.0,axis.z,-1.])
			b.u.append(Vector2(u,v-middle))
			b.c.append(Color(band.x*.1,band.y*.1,half,1.))
	for j in n:
		var a := o+j
		var c := a+n+1
		for k: int in [a,c,a+1,a+1,c,c+1]:b.i.append(k)
