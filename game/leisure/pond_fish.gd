extends RefCounted
## A small catch is only assembled for the active rod. All dimensions
## refer to a reference fish of about 36 cm, facing to the angler's right.
const Kit=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const TITLES:=["Карась","Окунь","Линь"]
const WIDTH:=[.0378,.0328,.0343]
const DEPTH:=[.0618,.0483,.0433]
const BACK:=[.079,.0621,.053]
const HUES:=[
	["44351e","b28a42","d2b776","e6d9ac","796137","714524","322a1b"],
	["29342b","768238","b8ad52","ebdcb1","536036","d86021","383522"],
	["383625","6d6438","989245","cbb468","504937","674935","312823"]]
var k:=Kit.new()
var species:=0
var shade:=Color.WHITE
var fin_colour:=Color.WHITE
var dark:=Color.WHITE
var tongue:=Color.WHITE
var w:=.0
var upper:=.0
var lower:=.0
var profile:=PackedVector3Array()
var ordinates:=PackedFloat32Array()

func setup(body:Node3D,tail:Node3D,id:int)->void:
	species=id
	shade=Color(HUES[id][4])
	fin_colour=Color(HUES[id][5])
	dark=Color(HUES[id][6])
	tongue=Color(HUES[id][2])
	w=WIDTH[id]
	upper=BACK[id]
	lower=DEPTH[id]
	# (position along body, half-width, dorsal and ventral extents)
	var base:=[[-.153,.11,.08,.105],[-.139,.197,.191,.175],[-.118,.323,.234,.231],
			[-.086,.51,.45,.48],[-.052,.74,.773,.77],[-.012,.967,.99,.982],
			[.021,1.,1.,.992],[.056,.914,.854,.912],[.074,.832,.71,.747],
			[.101,.644,.458,.516],[.123,.443,.277,.298],[.142,.232,.124,.086],[.15,.095,.074,.033]]
	for i in base.size():
		var v:Array=base[i]
		var envelope:=Vector3(v[1],v[2],v[3])
		if id==2 and i in [3,4,5]:envelope+=Vector3(.1,.04,.05)
		if id==1 and i in [3,4]:envelope+=Vector3(.023,.055,.014)
		var dy:=.0026*sin((float(v[0])+.07)*26.)+.0015
		profile.append(Vector3(w*envelope.x,upper*envelope.y+dy,dy-lower*envelope.z))
		ordinates.append(v[0])
	shape(body)
	fins(body,tail)

func sample_at(x:float)->Vector3:
	var j:=0
	while j<ordinates.size()-2 and x>=ordinates[j+1]:j+=1
	var f:=clampf(inverse_lerp(ordinates[j],ordinates[j+1],x),0.,1.)
	return profile[j].cubic_interpolate(profile[j+1],profile[maxi(0,j-1)],profile[mini(j+2,profile.size()-1)],f)

func point(x:float,theta:float)->Vector3:
	var h:=sample_at(x)
	return Vector3(x,.5*(h.y+h.z+(h.y-h.z)*sin(theta)),h.x*cos(theta))

func surface(x:float,y:float,s:int,rise:=.0)->Vector3:
	var g:=sample_at(x)
	var v:=clampf((2.*y-g.y-g.z)/maxf(.001,g.y-g.z),-.995,.995)
	return Vector3(x,y,(g.x*sqrt(1.-v*v)+rise)*s)

func shape(body:Node3D)->void:
	var rings:=59
	var meridians:=38
	var ramp:=HUES[species] as Array
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/scales.gdshader")
	mat.set_shader_parameter("species",species)
	var skin:=Kit.new(mat)
	for i in rings+1:
		var x:=lerpf(-.153,.15,float(i)/rings)
		for j in meridians:
			var a:=TAU*j/meridians
			var h:=sin(a)
			var p:=point(x,a)
			var tangent:=point(x+.0005,a)-point(x-.0005,a)
			var n:=tangent.cross(point(x,a+.01)-point(x,a-.01)).normalized()
			var c:=Color(ramp[3]).lerp(Color(ramp[2]),smoothstep(-.78,-.32,h))
			c=c.lerp(Color(ramp[1]),smoothstep(-.39,.42,h))
			c=c.lerp(Color(ramp[0]),smoothstep(.22,.96,h))
			skin.append(p,n,c,Vector2(x,p.y))
			if i==0:continue
			var t:=i*meridians+j
			var u:=i*meridians+(j+1)%meridians
			skin.face(t-meridians,t,u,u-meridians)
	skin.node(body,"Scales")
	var iris:Color=[Color("b29659"),Color("e0c369"),Color("cb6c2c")][species]
	for s:int in [-1,1]:
		var radius:=.0104 if species!=2 else .00745
		var eye:=surface(.108,.0131,s)
		var v:=B*s
		k.ellipsoid(eye,Vector3(radius*1.12,radius*1.12,.004),dark,.132,.423)
		k.ellipsoid(eye+v*.0019,Vector3(radius,radius,.0046),iris,.539,.214)
		k.ellipsoid(eye+v*.0047,Vector3(radius*.639,radius*.657,.0033),Color("0c1012"),.193,.133)
		k.ellipsoid(eye+v*.0074+U*.0028+R*.0022,Vector3(.0023,.00165,.00081),Color("edece2"),.53,.129)
		k.ellipsoid(surface(.129,.0103,s),Vector3(.0027,.00125,.00093),dark,.08,.518)
		for j in 3:
			var edge:=[]
			for i in 16:
				var u:=i/15.
				var q:=lerpf(.57,-.66,u)
				var x:=.083-.021*sin(PI*u)-j*.003+.007*u
				edge.append(surface(x,q*(upper if q>.0 else lower),s,.00086))
			k.curve(edge,.00127 if j==0 else .000685,dark if j==0 else tongue,.114,.366,7)
		var jaw:=[]
		for i in 8:
			var t:=i/7.
			jaw.append(surface(.149-.026*t,.0038-.011*t,s,.00053))
		k.curve(jaw,.00112,dark,.082,.351,6)
		if species==2:
			k.curve([jaw[3],jaw[3]-U*.005-R*.005,jaw[3]-U*.022-R*.006],.00081,shade,.036,.422,6)
	for i in 2:
		k.ellipsoid(Vector3(.147+i*.001,.0035-i*.004,.0),Vector3(.0056,.00256,.0086),tongue.lerp(shade,.32),.036,.283)
	k.node(body,"Gills and eyes")

func fan(base:PackedVector3Array,tips:PackedVector3Array,accent:Color,side:=1,membrane:=.0)->void:
	# Two faces with a curved membrane between each pair of tapering rays.
	var count:=base.size()
	var from:=k.p.size()
	var rows:=6
	for i in count:
		var root:=base[i]
		var out:=tips[i]
		var near:=maxi(0,i-1)
		var far:=mini(i+1,count-1)
		for j in rows:
			var a:=j/float(rows-1)
			var v:=root.lerp(out,a)+Vector3(-.0026,.0001,.0011*side)*sin(a*PI)
			var dir:=base[far].lerp(tips[far],a)-base[near].lerp(tips[near],a)
			var normal:=dir.cross(out-root).normalized()
			if normal.is_zero_approx():normal=B
			var c:=shade.lerp(accent,.33+a*.61)
			c=c.lerp(dark,.34*smoothstep(.71,.96,a))
			c=c.lightened(.08*membrane*(.5+.5*cos(i*2.9)))
			k.append(v,normal,c,Vector2(.472,.086))
			if not j or not i:continue
			var q:=from+i*rows+j
			k.face(q-rows-1,q-1,q,q-rows)
	var back:=k.p.size()
	for i in range(from,back):
		k.append(k.p[i],-k.n[i],k.c[i],k.tex[i])
		if (i-from)<rows or (i-from)%rows==0:continue
		var q:=i+back-from
		k.face(q-rows-1,q-rows,q,q-1)
	for i in count:
		var tip:=tips[i]
		var middle:=base[i].lerp(tip,.53)+Vector3(-.0026,0,.0011*side)
		var tint:=accent.lightened(.08).lerp(shade,.17)
		k.tube(base[i],middle,.00086,tint,.089,.455,6,.00068)
		k.tube(middle,tip,.00068,tint,.089,.413,6,.00028)

func fins(body:Node3D,tail:Node3D)->void:
	var pair:=species==1
	for d in (2 if pair else 1):
		var base:=PackedVector3Array()
		var tips:=PackedVector3Array()
		var rays:=14 if pair and d==0 else 10 if species==2 else 21
		for i in rays:
			var f:=i/float(rays-1)
			var x:=lerpf(.048 if species!=2 else .013,-.092,f)
			if pair:x=lerpf(.049,-.039,f) if d==0 else lerpf(-.044,-.102,f)
			var root:=Vector3(x,sample_at(x).y-.0036,.0)
			var size:=.014+.022*sin(PI*pow(f,.58))
			if species==2:size=.016+.017*sin(PI*f)
			if pair:size=(.018+.032*sin(PI*pow(f,.733)))*(1. if d==0 else .646)
			var spread:=.016+.011*f
			if pair:spread=.011+.014*f
			base.append(root)
			tips.append(root+Vector3(-spread-.003*f,size*(1. if i%2==0 else .946),.004*cos(f*PI)))
		fan(base,tips,shade.lightened(.095 if pair else .054),1,1.)
		if pair and d==0:
			k.ellipsoid(tips[-3]-U*.006,Vector3(.007,.005,.0015),dark)
	for side:int in [-1,1]:
		for u in 3:
			var base:=PackedVector3Array()
			var tips:=PackedVector3Array()
			if side<0 and u==2:continue
			for i in 12:
				var f:=i/11.
				var arc:=sin(PI*f)
				if u==0:
					var v:=surface(.062-.009*f,-.011-.017*f,side,-.00059)
					base.append(v)
					tips.append(v+Vector3(-.063-.008*arc+.021*f,.001-.022*f,side*(.003+.003*arc)))
				else:
					var x:=(.031 if u==1 else -.063)-f*.016
					var p:=Vector3(x,sample_at(x).z+.004,(.012*side) if u==1 else .0)
					base.append(p)
					tips.append(p+Vector3(-.036-.014*f,-.037-.004*arc+.026*f,side*.008))
			fan(base,tips,fin_colour,side)
	k.node(body,"Fins")
	tail.position=Vector3(-.138,.0,.0)
	var base:=PackedVector3Array()
	var tips:=PackedVector3Array()
	for i in 22:
		var f:=i/21.
		var a:=2.*f-1.
		var u:=absf(a)
		var extent:=.039+.029*pow(u,.79)-.014*smoothstep(.86,1.,u)
		if species==2:extent=.062-.024*pow(u,3.)
		base.append(Vector3(.002,.012*a,.0))
		tips.append(Vector3(-extent,a*(.042 if species==2 else .054),.004*sin(TAU*f)))
	fan(base,tips,fin_colour)
	k.node(tail,"Tail")
