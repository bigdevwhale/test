extends "res://game/civic.gd"
## The skyline above the park and the smaller church in the east are over a
## kilometre apart. Local Y is zero at the courtyard, +Z faces the viewer.
const LIME := Color("f6e5c4")
const OCHRE := Color("dfb682")
const PALE := Color("e9cfaa")
# Yellow facing brick of the Ikhlas mosque, panoramas of 25 May 2025.
const STRAW := Color("d8ab66")
const STRAW_LIGHT := Color("e2bd80")
const STRAW_DARK := Color("b98757")
const SHADE := Color("9b7459")
const FAIENCE := Color("165ab0")
const LAPIS := Color("17487d")
const DOME := Color("1473cf")
const JADE := Color("174036")
const TIN := Color("96a1af")
const LIGHT_TIN := Color("c2cedc")
const PORCELAIN := Color("f0eade")
const IVORY := Color("e0d9c9")
const FOOT := Color("6b5d56")
## Beige-grey masonry of Trinity church, panoramas of May 2025.
const TRINITY_STONE := Color("9c8c78")
const TRINITY_TRIM := Color("ab9d8a")

func build() -> void:
	var masonry:=ShaderMaterial.new()
	masonry.shader=preload("res://game/sh/limestone.gdshader")
	masonry.set_shader_parameter("diffuse_map",preload("res://tex/brick_wall_10_d.jpg"))
	masonry.set_shader_parameter("normal_map",preload("res://tex/brick_wall_10_n.jpg"))
	t.mats.limestone=masonry
	ikhlas()
	trinity()

func at(f:Transform3D,x:float,y:float,z:float,angle:=0.0) -> Transform3D:
	return f.translated_local(Vector3(x,y,z)).rotated_local(U,angle)

func band(f:Transform3D,y:float,r:float,h:float,col:Color,mat:="limestone",n:=16,top:=-1.) -> void:
	rod(f.origin+U*y,f.origin+U*(y+h),r,col,mat,n,top)

# The pointed windows use two arcs, the church windows a semicircle.
func arch(width:float, height:float, pointed:bool, steps:=16) -> PackedVector2Array:
	var p:=PackedVector2Array([Vector2(-width*.5,0)])
	for j in steps+1:
		var r:=float(j)/steps
		if pointed:
			var a:=PI/3.*(1.-absf(2.*r-1.))
			var x:=width*(cos(a)-.5)
			p.append(Vector2(-x if r<.5 else x,height+width*sin(a)))
		else:
			p.append(Vector2(-width*.5*cos(r*PI),height+width*.5*sin(r*PI)))
	p.append(Vector2(width*.5,0))
	return p

func trim(f:Transform3D,w:float,h:float,r:float,c:Color,pointed:bool,mat:="paint") -> void:
	var line:=PackedVector3Array()
	for q in arch(w,h,pointed):
		line.append(f*Vector3(q.x,q.y,0))
	pipe(line,r,c,mat,7)

func window(f:Transform3D,w:float,h:float,pointed:=true,glass:=JADE,frame_col:=LIME) -> void:
	var rim:=arch(w,h,pointed)
	var n:=rim.size()/2
	for i in n:
		var a:=rim[i]
		var b:=rim[i+1]
		t.quad("enamel",f*Vector3(a.x,a.y,0),f*Vector3(-a.x,a.y,0),
			f*Vector3(-b.x,b.y,0),f*Vector3(b.x,b.y,0),glass,Rect2(a.x,a.y,-2*a.x,b.y-a.y))
	trim(at(f,0,0,.017),w+.08,h,.094,frame_col,pointed,"limestone")
	trim(at(f,0,0,.041),w-.037,h,.031,FOOT,pointed,"enamel")
	if w>1.05:trim(f,w+.427,h,.054,frame_col,pointed)
	part(f,Vector3(0,-.116,.061),w+.286,.133,.237,frame_col,"limestone")
	part(f,B*.064,.042,h+w*(.812 if pointed else .449),.063,DARK,"steel")
	var rows:=maxi(1,roundi(h/1.49))
	for j in rows:
		part(f,Vector3(0,(j+1)*h/rows,.059),w,.044,.058,DARK,"enamel")
	if w>1.23:
		for side in [-.246,.246]:
			part(f,Vector3(side*w,0,.033),.028,h,.037,DARK,"steel")

func brick_gable(a:Vector3,b:Vector3,tip:Vector3) -> void:
	t.quad("brickw",a,b,tip,tip,STRAW,Rect2(0,0,1,1))
	if t.restoring:return
	var q=t.parts["brickw|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n:int=q.u.size()
	var wide:=a.distance_to(b)
	q.u[n-4]=Vector2.ZERO
	q.u[n-3]=Vector2(wide,0)
	for k in [n-2,n-1]:q.u[k]=Vector2(wide*.5,-(tip-a.lerp(b,.5)).length())

# Hipped or gabled sheet-metal roof, with raised seams along the folds.
func roof(f:Transform3D,w:float,d:float,h:float,run:float,c:Color) -> void:
	for s in [-1,1]:
		var a:Vector3=f*Vector3(-w*.5*s,0,d*.5*s)
		var b:Vector3=f*Vector3(w*.5*s,0,d*.5*s)
		var c1:Vector3=f*Vector3(run*s,h,0)
		var e:Vector3=f*Vector3(-run*s,h,0)
		var l:=b.distance_to(c1)
		t.quad("enamel",a,b,c1,e,c,Rect2(0,0,w,l))
		var end:Vector3=f*Vector3(w*.5*s,0,-d*.5*s)
		if run<w*.49:t.quad("enamel",b,end,c1,c1,c,Rect2(0,0,d,h))
		else:brick_gable(b,end,c1)
		rod(a,b,.073,c.darkened(.09),"enamel",7)
		rod(b,end,.073,c.darkened(.09),"enamel",7)
		rod(a,e,.043,c,"steel",7)
		rod(b,c1,.043,c,"steel",7)
		var m:=maxi(7,int(w/.62))
		for j in range(1,m):
			var frac:=float(j)/m
			rod(a.lerp(b,frac),e.lerp(c1,frac),.017,c.lightened(.16),"steel",5)
	if run>.002:rod(f*Vector3(-run,h,0),f*Vector3(run,h,0),.064,c,"enamel",8)

func crescent(f:Transform3D,k:float) -> void:
	rod(f.origin,f.origin+U*(1.025*k),.024*k,GOLD,"steel",8,.014*k)
	ball(f.origin+U*.395*k,Vector3(.108,.182,.108)*k,GOLD,"steel")
	ball(f.origin+U*.704*k,Vector3(.061,.098,.061)*k,GOLD,"steel")
	var old:=Vector3.ZERO
	var r0:=.001
	for j in 17:
		var a:=.294*PI+1.412*PI*j/16.
		var q:Vector3=f*Vector3(.289*cos(a)*k,(1.323+.289*sin(a))*k,0)
		var r:float=(.002+.059*sin(j*PI/16.))*k
		if j>0:rod(old,q,r0,GOLD,"steel",8,r,false)
		old=q
		r0=r

func pinnacles(f:Transform3D,k:float,blue:Color) -> void:
	band(f,0,k,.27*k,LIME,"limestone",12,k*1.171)
	band(f,.27*k,1.171*k,.139*k,CHALK,"paint",12)
	band(f,.409*k,.873*k,1.528*k,CHALK,"lamp",12)
	for j in 8:
		var s:=f.rotated_local(U,j*TAU/8.)
		rod(s*Vector3(0,.348*k,k),s*Vector3(0,2.079*k,k),.12*k,PALE,"limestone",7)
		trim(at(s,0,.412*k,.971*k),.737*k,1.135*k,.071*k,LIME,true,"limestone")
	band(f,1.99*k,1.092*k,.26*k,LIME,"paint",12,1.194*k)
	band(f,2.25*k,1.121*k,3.985*k,blue,"enamel",12,.023*k)
	for j in 8:
		var s:=f.rotated_local(U,j*TAU/8.)
		rod(s*Vector3(0,2.23*k,1.121*k),s*Vector3(0,6.21*k,.026*k),.022*k,blue.lightened(.18),"steel",6)
	crescent(at(f,0,6.225*k,0),k*1.204)

func ikhlas() -> void:
	var main:=Transform3D(Basis(U,.274),Vector3(1031.5,-17.283,-160.48))
	var wing:=Transform3D(Basis(U,-.297),Vector3(1006.78,-17.283,-148.58))
	var tower:=Transform3D(Basis(U,.266),Vector3(1016.72,-17.283,-161.448))
	obstacle(main.origin,9.531,16)
	rect(wing,12.19,21.14)
	rect(tower,5.63,5.63)
	# Faceted prayer hall. An octagon fits the chamfered eastern corners.
	var fac:=main.rotated_local(U,PI/8.)
	for info in [[-.69,9.945,1.596,FOOT],[.906,9.924,.174,STRAW_LIGHT],[1.08,9.847,8.767,STRAW],
				 [9.847,9.959,.27,LIME],[10.117,10.074,.167,CHALK]]:
		band(fac,info[0],info[1],info[2],info[3],"brickw",8)
	for i in 8:
		var s:=at(main.rotated_local(U,i*PI/4.),0,0,9.12)
		for j in [-1,1]:
			var x:=float(j)*1.153
			window(at(s,x,1.554,.027),1.275,5.732 if j>0 else 4.68,true,JADE,STRAW_LIGHT)
			part(s,Vector3(j*3.411,.956,.047),.456,8.948,.381,STRAW_DARK,"brickw")
			part(s,Vector3(j*3.411,.965,.195),.31,8.947,.17,STRAW_LIGHT,"brickw")
			part(s,Vector3(j*3.411,9.408,.181),.587,.42,.487,LIME,"brickw")
			part(s,Vector3(j*3.459,.188,.306),.318,.22,.21,DARK,"steel")
			part(s,Vector3(j*3.459,.418,.334),.188,.044,.155,CHALK,"lamp")
		part(s,U*8.944+B*.02,6.639,.146,.11,STRAW_LIGHT,"paint")
		part(s,U*9.382+B*.02,6.639,.061,.116,CHALK,"paint")
	band(fac,10.284,10.347,1.238,FAIENCE,"enamel",8,5.98)
	# Four narrow spires at every other angle and larger pointed blind arches.
	for j in 4:
		var f:=at(main.rotated_local(U,PI/4.+j*PI/2.),0,0,9.844)
		band(f,-.74,1.207,1.775,FOOT,"stone",8)
		band(f,1.03,1.096,10.092,STRAW_LIGHT,"brickw",8)
		band(f,11.122,1.1,.791,STRAW_LIGHT,"brickw",8,.751)
		band(f,11.91,.735,3.717,STRAW,"brickw",8)
		for k in range(-2,3):
			var a:=f.rotated_local(U,k*PI*.25)
			trim(at(a,0,1.364,1.069),.791,9.523,.074,STRAW_LIGHT,true,"brickw")
			part(a,Vector3(0,1.9,1.03),.3,8.3,.045,JADE,"enamel")
		pinnacles(at(f,0,15.627,0),.78,LAPIS)
		obstacle(f.origin,1.177,8)
	# A flared blue dome over an octagonal row of gabled skylights.
	var dome:=PackedVector2Array([Vector2(6.719,10.983),Vector2(6.929,11.36),
			Vector2(6.929,11.596),Vector2(6.796,11.782),Vector2(6.768,12.227),
			Vector2(6.619,12.873),Vector2(6.274,13.775),Vector2(5.549,14.764),
			Vector2(4.411,15.761),Vector2(3.017,16.58),Vector2(1.776,17.07),
			Vector2(.901,17.495),Vector2(.319,17.947),Vector2(.041,18.022)])
	lathe(main,dome,DOME,"enamel",64)
	for j in 32:
		var s:=main.rotated_local(U,j*TAU/32.)
		var seam:=PackedVector3Array()
		for q in dome:seam.append(s*Vector3(0,q.y,q.x+.008))
		pipe(seam,.021,FAIENCE,"enamel",5)
	for j in 8:
		var s:=at(main.rotated_local(U,j*PI*.25),0,11.291,6.895)
		window(s,1.725,.31,true,LAPIS,CHALK)
		trim(at(s,0,.03,.044),2.27,.494,.131,CHALK,true)
		for k in [-1,1]:
			var tip:Vector3=s*Vector3(0,2.52,0)
			var side:Vector3=s*Vector3(k*1.336,.372,0)
			t.quad("enamel",side,side-s.basis.z*1.11,tip-s.basis.z*1.11,tip,
				FAIENCE,Rect2(0,0,1.11,2.608))
	crescent(at(main,0,17.948,0),1.538)
	# The tall minaret stands behind the passage, left of the dome from the stream.
	part(tower,-U*.698,5.941,1.713,5.941,FOOT,"stone")
	part(tower,U*.986,5.37,12.661,5.37,STRAW,"brickw")
	for j in 4:
		var side:=at(tower.rotated_local(U,j*PI*.5),0,0,2.699)
		trim(at(side,0,.673,.045),4.726,10.698,.261,STRAW_LIGHT,true,"brickw")
		trim(at(side,0,1.449,.179),3.37,9.546,.103,LIME,true)
		trim(at(side,0,1.552,.119),1.554,8.625,.081,STRAW_LIGHT,true)
		part(side,Vector3(0,2.519,.024),.627,7.049,.067,STRAW_DARK,"brickw")
		part(side,Vector3(0,4.954,.078),.227,3.461,.084,DARK,"enamel")
	band(tower,13.27,3.597,1.711,FAIENCE,"enamel",8,1.842)
	band(tower,14.4,1.928,8.731,STRAW,"brickw",12,1.783)
	for j in 6:
		var f:=tower.rotated_local(U,j*PI/3.)
		rod(f*Vector3(0,14.918,1.926),f*Vector3(0,23.109,1.793),.069,STRAW_LIGHT,"brickw")
		for i in 2:
			part(f,Vector3(0,17.151+2.409*i,1.849-i*.042),.327,.771,.138,JADE,"enamel")
	band(tower,23.061,1.82,.321,STRAW_LIGHT,"brickw",16,2.312)
	band(tower,23.382,2.372,.192,LIME,"brickw",16)
	ring(tower.origin+U*24.417,U,2.256,.056,DARK)
	for j in 32:
		var s:=tower.rotated_local(U,j*TAU/32.)
		rod(s*Vector3(0,23.574,2.256),s*Vector3(0,24.417,2.256),.019,DARK,"steel",6)
	pinnacles(at(tower,0,23.512,0),1.533,LAPIS)
	# Two-storey south wing with a blind polygonal bay and a blue gable roof.
	part(wing,-U*.667,12.35,1.598,21.551,FOOT,"stone")
	part(wing,U*.931,12.109,9.172,21.23,STRAW,"brickw")
	part(wing,U*10.076,12.345,.208,21.574,STRAW_LIGHT,"brickw")
	roof(at(wing,0,10.284,0,PI*.5),21.78,12.772,3.1,10.889,FAIENCE)
	for k in [-1,1]:
		var side:=at(wing,6.087*k,0,0,k*PI*.5)
		for j in 6:
			window(at(side,(j-2.5)*3.289,1.692,0),1.294,5.837,true,JADE,STRAW_LIGHT)
		for j in 7:part(side,Vector3(3.289*(j-3),1.014,.045),.368,8.883,.247,STRAW_LIGHT,"brickw")
		part(wing,Vector3(5.704*k,.666,10.599),.532,10.155,.669,STRAW_LIGHT,"brickw")
	var bay:=at(wing,0,0,10.411)
	band(bay,.08,3.099,.97,FOOT,"stone",8)
	band(bay,1.,2.984,7.384,STRAW_LIGHT,"brickw",8)
	band(bay,8.336,3.341,.224,CHALK,"paint",8)
	band(bay,8.56,3.448,2.12,FAIENCE,"enamel",8,.025)
	obstacle(bay.origin,3.081,8)
	passage()
	load("res://game/ikhlas_yard.gd").new(t,1200).build()
	for p in [Vector2(1028,-147),Vector2(1039,-150.2),Vector2(1019.4,-148.3)]:
		t.small_lamp(t.gy(p.x,p.y)+U*1.25,1.18)

func passage() -> void:
	var f:=Transform3D(Basis(U,.102),Vector3(1018.81,-17.283,-149.264))
	for k in [-1,1]:
		var side:=at(f,3.716*k,0,0)
		part(side,-U*.417,1.881,1.114,4.706,FOOT,"stone")
		part(side,U*.697,1.789,7.587,4.494,STRAW,"brickw")
		part(side,U*8.284,1.941,.271,4.651,CHALK,"brickw")
		rect(side,1.898,4.69)
		var prev:=Vector3.ZERO
		for j in 13:
			var a:=PI*j/36.
			var xy:=Vector3(k*5.69*(cos(a)-.5),3.303+5.69*sin(a),0)
			if j:
				for sign_ in [-1,1]:
					var col:Vector3=B*2.114*sign_
					var q:=f*(prev+col)
					var r:=f*(xy+col)
					var upper:=r+U*(8.573-xy.y)
					var lower:=q+U*(8.573-prev.y)
					var uv:=Rect2(absf(xy.x),0,absf(xy.x-prev.x),8.573-(xy.y+prev.y)*.5)
					if k*sign_>0:t.quad("brickw",r,q,lower,upper,STRAW,uv)
					else:t.quad("brickw",q,r,upper,lower,STRAW,uv)
				var v:=f*(prev+B*2.114)
				var u:=f*(xy+B*2.114)
				t.quad("paint",v,u,u-f.basis.z*4.228,v-f.basis.z*4.228,LIME,Rect2(0,0,.5,4.228))
			prev=xy
	for s in [1,-1]:trim(at(f,0,.011,2.146*s),5.699,3.313,.142,CHALK,true)
	part(f,U*8.566,9.185,.246,4.719,STRAW_LIGHT,"brickw")
	roof(at(f,0,8.812,0),9.638,5.41,1.147,3.041,FAIENCE)
	part(f,U*8.438,2.79,.188,.248,CHALK,"lamp")
	t.small_lamp(f*Vector3(0,3.16,1.93),1.73)

func cross_top(f:Transform3D,k:float) -> void:
	var p:=f.origin
	var horizontal:=f.basis.x
	rod(p,p+U*2.52*k,.041*k,GOLD,"steel",8)
	for params in [[1.808,.707,0.],[2.248,.327,0.],[.981,.409,-.15]]:
		var y:float=params[0]*k
		var d:Vector3=k*(horizontal*params[1]+U*params[2])
		rod(p+U*y-d,p+U*y+d,.039*k,GOLD,"steel",8)
		for s in [-1,1]:ball(p+U*y+d*s,Vector3.ONE*.065*k,GOLD,"steel",8)
	ball(p+U*.347*k,Vector3(.128,.16,.128)*k,GOLD,"steel",10)
	ball(p+U*2.52*k,Vector3.ONE*.071*k,GOLD,"steel",8)
	ring(p+U*1.808*k,f.basis.z,.289*k,.023*k,GOLD,"steel",20,5)

func cupola(f:Transform3D,k:float) -> void:
	var profile:=PackedVector2Array([Vector2(.639,0),Vector2(.635,.345),Vector2(.689,.464),
			Vector2(.861,.628),Vector2(.992,.882),Vector2(.974,1.068),Vector2(.832,1.292),
			Vector2(.612,1.482),Vector2(.34,1.74),Vector2(.144,2.035),Vector2(.058,2.283)])
	var m:=f.scaled_local(Vector3(k,k,k))
	# Keep the vertical coordinates and radii at the same scale.
	for j in 17:
		var s:=m.rotated_local(U,j*TAU/17.)
		var d:=PackedVector3Array()
		for q in profile:d.append(s*Vector3(0,q.y,q.x+.012))
		pipe(d,.015*k,LIGHT_TIN,"steel",5)
	lathe(m,profile,LIGHT_TIN,"steel",34)
	cross_top(at(f,0,k*2.239,0,-.196),k*.719+.184)

func trinity() -> void:
	# Two bays, a long nave, a semicircular eastern apse and a western bell
	# tower. Building collision uses the survey polygon from the district grid.
	var f:=Transform3D(Basis(U,-.4404),Vector3(2181.3175,-19.796,490.935))
	var hall:=at(f,6.099,0,0)
	var apse:=at(f,11.632,0,0)
	var bell:=at(f,-11.871,0,0)
	part(f,Vector3(-2.039,-.96,0),28.944,1.886,11.057,FOOT,"stone")
	part(f,Vector3(-2.609,.824,0),27.496,7.618,10.36,TRINITY_STONE,"limestone")
	part(f,Vector3(-2.609,8.38,0),27.976,.215,10.631,TRINITY_TRIM,"limestone")
	roof(at(f,-3.015,8.596,0),27.917,11.081,1.895,11.901,TIN)
	for item in [[hall,11.73,11.35,10.747],[bell,9.43,11.044,13.376]]:
		var a:Transform3D=item[0]
		var w:float=item[1]
		var d:float=item[2]
		var h:float=item[3]
		part(a,-U*.827,w+.301,1.912,d+.32,FOOT,"stone")
		part(a,U*1.08,w,h-1.08,d,TRINITY_STONE,"limestone")
		part(a,U*(h-.573),w+.147,.28,d+.146,TRINITY_TRIM,"limestone")
		part(a,U*(h-.242),w+.382,.246,d+.389,TRINITY_TRIM,"limestone")
		roof(at(a,0,h,0),w+.96,d+.93,2.196,1.316,TIN)
		for s in [-1,1]:
			var face:=at(a,0,0,d*.5*s,0. if s==1 else PI)
			for k in [-1,1]:
				part(face,Vector3((w*.5-.38)*k,.981,.055),.73,h-.991,.565,TRINITY_TRIM,"limestone")
				part(face,Vector3((w*.5-.38)*k,1.012,.224),.922,1.061,.446,TRINITY_STONE,"limestone")
				part(face,Vector3((w*.5-.38)*k,h-.712,.234),1.007,.404,.508,TRINITY_TRIM,"limestone")
				if a==hall:
					var v:=at(face,3.376*k,1.771,.054)
					window(v,1.659,4.797,false,JADE,TRINITY_TRIM)
				else:
					window(at(face,2.216*k,2.117,.045),1.217,4.47,false,JADE,TRINITY_TRIM)
					window(at(face,2.216*k,8.238,.066),1.253,3.354,false,JADE,TRINITY_TRIM)
			if a==hall:
				part(face,B*.192,2.461,4.355,.233,JADE,"enamel")
				window(at(face,0,4.366,.155),1.635,3.718,false,JADE,TRINITY_TRIM)
				trim(at(face,0,1.085,.217),3.037,7.588,.14,TRINITY_TRIM,false,"limestone")
				trim(at(face,0,1.085,.219),3.45,7.528,.075,TRINITY_TRIM,false)
				trim(at(face,0,.512,.35),2.564,3.316,.171,TRINITY_TRIM,false)
				ball(face*Vector3(-.193,1.765,.38),Vector3.ONE*.078,GOLD,"steel")
	for s in [-1,1]:
		var gallery:=at(f,-3.374,0,5.206*s,0. if s==1 else PI)
		for j in 3:
			window(at(gallery,(j-1)*2.424,2.028,.036),1.189,4.246,false,JADE,TRINITY_TRIM)
			part(gallery,Vector3((j-1.5)*2.424,1.017,.1),.408,7.442,.38,TRINITY_TRIM,"limestone")
	band(apse,.101,4.696,.917,FOOT,"stone",24)
	band(apse,1.017,4.557,6.228,TRINITY_STONE,"limestone",24)
	band(apse,7.244,4.739,.224,TRINITY_TRIM,"limestone",24)
	band(apse,7.468,5.013,1.986,TIN,"enamel",24,.025)
	for j in 3:window(at(apse.rotated_local(U,PI*.5+(j-1)*.924),0,2.366,4.555),1.266,2.796,false,JADE,TRINITY_TRIM)
	# Four small bulbs on ribbed metal drums around the larger central one.
	for j in 5:
		var a:=TAU*j/4.+PI*.25
		var mid:=j==4
		var reach:=0. if mid else 5.465
		var base:=at(hall,cos(a)*reach,12.181 if mid else 11.074,sin(a)*reach)
		var k:=1.693 if mid else .824
		band(base,0,.649*k,2.854*k,LIGHT_TIN,"steel",12)
		for i in 12:
			var r:=base.rotated_local(U,TAU*i/12.)
			rod(r*Vector3(0,k*.433,k*.639),r*Vector3(0,k*2.764,k*.639),.053*k,TIN,"steel",6)
		band(base,2.728*k,.748*k,.18*k,LIGHT_TIN,"steel")
		cupola(at(base,0,k*2.901,0),k)
	var west:=at(bell,-4.819,0,0,-PI*.5)
	part(west,B*.102,3.613,5.127,.211,JADE,"enamel")
	trim(at(west,0,1.093,.261),4.134,4.014,.224,TRINITY_TRIM,false,"limestone")
	window(at(west,0,7.563,.1),1.66,3.432,false,JADE,TRINITY_TRIM)
	for j in 2:
		var base:=at(bell,0,14.286+j*4.242,0)
		var a:=6.987-j*.431
		part(base,-U*.164,a,4.427,a,TRINITY_STONE,"limestone")
		part(base,U*4.144,a+.38,.303,a+.39,TRINITY_TRIM,"limestone")
		for i in 4:
			var side:=at(base.rotated_local(U,i*PI*.5),0,0,a*.5+.021)
			window(at(side,0,.677,0),1.829,2.092,false,DARK if j else JADE,TRINITY_TRIM)
			for k in [-1,1]:part(side,Vector3(k*(a*.5-.332),0,.069),.631,4.146,.422,TRINITY_TRIM,"limestone")
	var profile:=PackedVector2Array([Vector2(5.198,22.932),Vector2(5.377,23.128),Vector2(4.829,23.691),
		Vector2(4.526,24.439),Vector2(3.887,25.322),Vector2(3.078,25.931),Vector2(1.862,26.451),Vector2(.659,26.678)])
	lathe(bell.rotated_local(U,PI*.25),profile,TIN,"enamel",4)
	for j in 4:
		var face:=bell.rotated_local(U,j*PI*.5)
		for i in 13:
			var rope:=PackedVector3Array()
			for q in profile:rope.append(face*Vector3((i-6)*.1178*q.x,q.y,.7087*q.x))
			pipe(rope,.032,LIGHT_TIN,"steel",5)
	band(bell,26.438,.731,1.37,LIGHT_TIN,"enamel")
	cupola(at(bell,0,27.7,0),1.102)
	for x in [-12.,-1.,10.]:
		t.small_lamp(f*Vector3(x,1.417,6.494),.492)
