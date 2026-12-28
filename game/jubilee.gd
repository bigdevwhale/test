extends "res://game/commercial.gd"
## Park beyond Tukaya. Local +Z points from the stage into the audience.
const A:=2.36
const LEVEL:=-7.519
const RED:=Color("cc3035")
const STONE:=Color("ad9f89")
const EDGE:=Color("ddc6a9")
const ASH:=Color("795143")
const FIR:=Color("a96d45")
const TURQUOISE:=Color("2ca7b1")
const TUBE:=Color("4b545d")
const ALLOY:=Color("898e8f")
const SUN:=Color("f1af45")
const FABRIC:=Color("e1ddc2")
const RUBBER:=Color("335c51")
const VERMILION:=Color("bd4633")
var root:=Transform3D(Basis(U,A),Vector3(573.7,LEVEL,1114.6))
var lamps:=[]
var shrubs:=[]
var benches:=[]
var bins:=[]

func build() -> void:
	materials(79381079)
	var field:=pos(root,-39.617,0,-45.42)
	preload("res://game/sportsbank.gd").new(t,259).playing_field(field.origin.x,field.origin.z,A-PI*.5,20.584,11.331,Color("487f55"),2)
	stage(pos(root,1.66,0,-22.47))
	stands(pos(root,1.6,.019,1.46))
	play()
	landscape()
	t.many(t.shape(twin_lamp),lamps,[],380.)
	t.many(t.hedge,shrubs,[],190.)
	t.many(t.shape(bench),benches,[],168.)
	var forest:=preload("res://game/woodland.gd").new(t)
	t.many(t.shape(forest.bin_mesh),bins,[],146.)

func at(x:float,z:float,yaw:=.0)->Transform3D:
	var q:=pos(root,x,0,z,yaw)
	q.origin=t.gy(q.origin.x,q.origin.z)
	return q

func truss(a:Vector3,b:Vector3,u:Vector3,v:Vector3,n:int)->void:
	var corners:=[u+v,u-v,-u-v,-u+v]
	for i in 4:
		var s:Vector3=corners[i]
		var r:Vector3=corners[(i+1)%4]
		rod(a+s,b+s,.051,TUBE,"enamel",7)
		for j in n:
			var p:=a.lerp(b,float(j)/n)
			var q:=a.lerp(b,float(j+1)/n)
			rod(p+s,p+r,.026,ALLOY,"steel",6)
			if j%2==0:rod(p+s,q+r,.023,TUBE,"enamel",5)
			else:rod(p+r,q+s,.023,TUBE,"enamel",5)

func stage(f:Transform3D)->void:
	# Two lateral stairways lead to the raised bandstand.
	part(f,-U*1.17,13.43,2.035,9.982,Color("5d5144"),"stone")
	for i in 56:
		part(f,Vector3((i-27.5)*.24,.864,0),.237,.072,9.987,ASH.lightened(dice.randf_range(.046,.174)),"wood")
	t.add_deck(f,13.444,10.01,f.origin.y+.936)
	for i in 43:
		part(f,Vector3((i-21)*.311,.008,5.001),.302,.827,.076,ASH,"wood")
	for s:int in [-1,1]:
		var stair:=pos(f,6.724*s,0,2.436,s*PI*.5)
		flight(stair,2.253,.437,6,.156,EDGE)
		for z in [-4.367,.0,4.573]:
			var p:=f*Vector3(6.286*s,.895,z)
			truss(p,p+U*5.862,f.basis.x*.194,f.basis.z*.194,10)
			obstacle(p,.317)
		for z in [-4.2,-2.14,.0]:
			var q:=pos(f,6.284*s,1.026,z,s*PI*.5)
			part(q,Vector3.ZERO,2.079,2.119,.061,TURQUOISE,"enamel")
			for j in 6:
				part(q,U*(j*.411+.022),2.13,.037,.119,TUBE,"enamel")
		var rail_a:=f*Vector3(s*6.37,0,-4.408)
		var rail_b:=f*Vector3(s*6.37,0,1.226)
		t.rail(Town.v2(rail_a),Town.v2(rail_b))
		t.rail(Town.v2(f*Vector3(s*6.62,0,4.79)),Town.v2(f*Vector3(s*6.62,0,3.546)))
		var top:=f*Vector3(s*6.284,6.667,-4.477)
		truss(top,top+f.basis.z*9.161,f.basis.x*.161,U*.163,16)
		for i in 6:
			var h:=U*(2.967+i*.565)
			rod(top-h,top+f.basis.z*9.123-h,.024,TUBE)
		for q in [pos(f,4.535*s,.924,4.421),pos(f,5.739*s,.924,-2.111)]:
			part(q,Vector3.ZERO,1.097,.517,.61,DARK,"paint")
			part(q,Vector3(0,.026,.267),1.014,.471,.152,SLATE,"enamel")
			for v in 12:
				part(q,Vector3(0,.03+.035*v,.354),.982,.013,.012,IRON_DARK,"paint")
			rect(q,1.034,.641)
	# Ribbed cream arch, four steel bows and diagonal cross-bracing.
	var roof:=func(i:int,z:float)->Vector3:
		var u:float=(i-11)*.064
		return f*Vector3(10.117*sin(u),-1.024+10.117*cos(u),z)
	for i in 22:
		var p:Vector3=roof.call(i,5.167)
		var q:Vector3=roof.call(i+1,5.167)
		var back:=f.basis.z*10.486
		t.quad("paint",p,q,q-back,p-back,FABRIC,Rect2(0,0,.65,10.5))
		t.quad("paint",q-U*.033,p-U*.033,p-back-U*.033,q-back-U*.033,FABRIC,Rect2(0,0,.65,10.5))
		rod(p-U*.06,p-back-U*.06,.047,TUBE)
		for z in [-4.719,-1.546,1.577,4.815]:
			var b:Vector3=roof.call(i,z)-U*.067
			var c:Vector3=roof.call(i+1,z)-U*.067
			rod(b,c,.051,TUBE)
			rod(b-U*.362,c-U*.362,.047,TUBE)
			rod(b-U*.362,c,.025,ALLOY,"steel")
			rod(b,b-U*.361,.024,ALLOY,"steel")
	var banner:=pos(f,0,.969,-3.873)
	part(banner,-B*.104,11.8,5.827,.189,FRAME)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://tex/gala.png")
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=.91
	t.mats.gala=mat
	var a:=banner*Vector3(-5.884,.01,.003)
	var b:=banner*Vector3(5.884,.01,.003)
	t.quad("gala",a,b,b+U*5.819,a+U*5.819,CHALK,Rect2(0,0,1,1))
	t.rail(Town.v2(a),Town.v2(b))
	t.rail(Town.v2(f*Vector3(-6.626,0,5.017)),Town.v2(f*Vector3(6.626,0,5.017)))
	t.rail(Town.v2(f*Vector3(-6.626,0,-5.017)),Town.v2(f*Vector3(6.626,0,-5.017)))
	for i in 6:
		var p:Vector3=roof.call(i*3+4,3.087)-U*.632
		var d:=f.basis*Vector3(0,.192,.174)
		rod(p+d,p-d,.148,TUBE,"paint")
		rod(p-d,p-d*1.103,.122,CHALK,"lamp")
		t.small_lamp(p-U*1.131,.724)

const IRON_DARK:=Color("292a29")

func bench()->void:
	var q:=Transform3D.IDENTITY
	for x in [-.598,.598]:
		for z in [-.132,.132]:
			part(q,Vector3(x,-.034,z),.045,.446,.052,TUBE,"enamel")
		part(q,Vector3(x,.377,0),.051,.051,.466,TUBE)
	for j in 4:
		part(q,Vector3(0,.427,(j-1.5)*.114),1.579,.052,.109,FIR,"wood")

func sector(f:Transform3D,a0:float,a1:float,r0:float,r1:float,y:float,h:float,sub:int,col:Color)->void:
	var curve:=PackedVector2Array()
	var wall:=PackedVector2Array()
	for i in sub+1:
		var a:=lerpf(a0,a1,float(i)/sub)
		var row:=f.rotated_local(U,a)
		var q:=row*Vector3(0,y,r0)
		var p:=row*Vector3(0,y,r1)
		curve.append(Town.v2(p))
		wall.append(Town.v2(q))
		if i==0:continue
		var back:=f.rotated_local(U,lerpf(a0,a1,float(i-1)/sub))
		var b:=back*Vector3(0,y,r1)
		var c:=back*Vector3(0,y,r0)
		t.quad("stone",b,p,q,c,col,Rect2(0,0,b.distance_to(p),r1-r0))
		t.quad("stone",q-U*h,c-U*h,c,q,STONE,Rect2(0,0,q.distance_to(c),h))
		if i==1:t.quad("stone",c-U*h,b-U*h,b,c,STONE,Rect2(0,0,r1-r0,h))
		if i==sub:t.quad("stone",p-U*h,q-U*h,q,p,STONE,Rect2(0,0,r1-r0,h))
		t.quad("stone",b-U*h,p-U*h,p,b,STONE,Rect2(0,0,b.distance_to(p),h))
	wall.reverse()
	curve.append_array(wall)
	t.add_paved_polygon(curve,f.origin.y+y)

func stands(f:Transform3D)->void:
	const INNER:=14.997
	const WIDTH:=.925
	const RISE:=.321
	for arc in [[-1.869,-.573],[-.414,.496],[.651,1.796]]:
		var lo:float=arc[0]
		var hi:float=arc[1]
		for row in 9:
			var h:float=(row+1)*RISE
			var r0:float=INNER+row*WIDTH
			sector(f,lo,hi,r0,r0+WIDTH,h,h+.21,23,Color("b8ae98"))
			var d:=r0+.616
			var count:=maxi(2,floori((hi-lo-.054)*d/1.716))
			for j in count:
				var a:=lerpf(lo+.027,hi-.027,(j+.5)/count)
				var seat:=pos(f.rotated_local(U,a),0,h,d,PI)
				benches.append(seat)
				var front:=seat.basis.z
				if row in [1,4,7] and j in [1,count-2]:
					t.d.benches.append({name="Трибуны в Юбилейном",x=seat.origin.x,z=seat.origin.z,dx=front.x,dz=front.z,view=0,custom=true,stand_offset=.388})
			var r:=r0+.706
			for i in 11:
				var a:=lerpf(lo+.027,hi-.027,float(i)/11.)
				var b:=lerpf(lo+.027,hi-.027,float(i+1)/11.)
				t.rail(Town.v2(f.rotated_local(U,a)*B*r),Town.v2(f.rotated_local(U,b)*B*r))
		sector(f,lo,hi,23.322,25.104,9.*RISE,9.*RISE+.535,27,EDGE)
		var prev:=Vector3.ZERO
		for i in 19:
			var frame_:=pos(f.rotated_local(U,lerpf(lo,hi,i/18.)),0,9.*RISE,24.981)
			if i:
				for dh in [.417,.995]:
					rod(prev+U*dh,frame_.origin+U*dh,.033,ALLOY,"steel")
				t.rail(Town.v2(prev),Town.v2(frame_.origin))
			prev=frame_.origin
			rod(prev-U*.064,prev+U*1.003,.036,TUBE)
	# Narrow radial staircases leave two open passages up to the back.
	for ar in [[-1.967,-1.869],[-.573,-.414],[.496,.651],[1.796,1.894]]:
		for i in 18:
			var r0:=INNER+WIDTH*.5*i
			var h:=RISE*.5*(i+1)
			sector(f,ar[0],ar[1],r0,r0+WIDTH*.5,h,h+.129,4,Color("d9d3c4"))
		sector(f,ar[0],ar[1],23.322,25.113,9.*RISE,9.*RISE+.175,5,EDGE)
		var prev:=Vector3.ZERO
		for j in 5:
			var q:=f.rotated_local(U,lerpf(ar[0],ar[1],j*.25))*Vector3(0,9.*RISE,24.97)
			if j:
				for dy in [.428,1.]: rod(prev+U*dy,q+U*dy,.032,ALLOY,"steel")
				t.rail(Town.v2(prev),Town.v2(q))
			rod(q,q+U*1.01,.026,ALLOY,"steel")
			prev=q
	for s in [-1,1]:
		var angle:float=-1.967 if s==-1 else 1.894
		var a:=f.rotated_local(U,angle)*Vector3(0,.174,15.)
		var b:=f.rotated_local(U,angle)*Vector3(0,9.*RISE,23.31)
		var c:=f.rotated_local(U,angle)*Vector3(0,9.*RISE,24.98)
		for i in 7:
			var q:=a.lerp(b,i/6.)
			rod(q-U*.122,q+U*.949,.028,TUBE)
		for y in [.438,.953]:
			pipe([a+U*y,b+U*y,c+U*y],.032,ALLOY,"steel")
		t.rail(Town.v2(a),Town.v2(c))

func play()->void:
	var court:=preload("res://game/playkit.gd").new(t,126)
	var f:=at(1.,-51.2)
	f.origin.y+=.078
	part(f,-U*.393,27.83,.394,13.245,RUBBER,"paint")
	t.add_deck(f,27.83,13.245,f.origin.y)
	var fort:=pos(f,2.4,0,1.103,PI)
	for s:int in [-1,1]:
		var tower:=pos(fort,s*1.57,0,0)
		rect(tower,1.278,1.278)
		for p:int in [-1,1]:
			for q in [-1,1]:
				var foot:=Vector3(.611*p,0,.606*q)
				part(tower,foot-U*.096,.123,3.124,.126,HONEY,"post")
				part(tower,foot-U*.142,.132,.276,.141,DARK)
				part(tower,foot+U*2.914,.143,.117,.144,RED)
			var roof:=pos(tower,p*.398,3.266,0).rotated_local(B,-p*.574)
			part(roof,-U*.044,.992,.103,1.649,RED,"enamel")
			part(tower,Vector3(.592*p,1.245,.595),.123,1.087,.092,RED,"enamel")
		part(tower,U*1.134,1.357,.101,1.316,WOOD,"wood")
		for yaw:float in [PI,PI*.5*s]:
			var face:=pos(tower,0,0,0,yaw)
			part(face,Vector3(0,1.24,.631),1.121,.312,.061,CHALK)
			part(face,Vector3(0,2.082,.631),1.121,.283,.061,CHALK)
			for v in [-1,1]:
				part(face,Vector3(.416*v,1.552,.631),.291,.534,.061,CHALK)
			for side_:int in [-1,1]:
				for y in [1.564,1.821,2.081]:
					part(face,Vector3(.0,y-.038,.631+.036*side_),.622,.069,.043,RED,"enamel")
				for k in [-1,0,1]:
					part(face,Vector3(.271*k,1.538,.631+.037*side_),.068,.589,.044,RED,"enamel")
		if s==1:court.steps(tower)
		else:court.chute(tower)
	for i in 16:
		part(fort,Vector3((i-7.5)*.122,1.158,0),.115,.078,1.09,HONEY,"wood")
		for s in [-1,1]:
			part(fort,Vector3((i-7.5)*.122,1.233,.491*s),.113,.842,.07,RED if i%2==0 else VERMILION)
	rect(fort,1.889,1.046)
	court.seesaw(pos(f,-1.13,0,-4.219,-.86))
	court.roundabout(f*Vector3(9.144,0,3.456))
	court.arch(pos(f,-10.433,0,-.741,-PI*.5))
	net(pos(f,-5.824,0,.722))
	for i in 4:
		var spring:=pos(f,8.371+3.642*(i%2),0,-4.391+(i/2)*3.461)
		toy(spring.rotated_local(U,i*1.766),RED if i%2==0 else SUN)
	var sport:=at(1.2,51.9)
	sport.origin.y+=.092
	part(sport,-U*.432,26.764,.433,16.56,RUBBER)
	t.add_deck(sport,26.764,16.56,sport.origin.y)
	net(pos(sport,-6.531,.0,-3.36,.1))
	net(pos(sport,-6.267,.0,2.542,PI*.5))
	for i in 6:
		var tr:=pos(sport,1.859+(i%3)*4.237,0,-3.365+(i/3)*6.11)
		trainer(tr.rotated_local(U,-.161 if i%2 else .797))
	var round_:=at(-28.,54.)
	rod(round_.origin-U*.313,round_.origin+U*.092,9.039,STONE,"stone",55)
	t.add_disc(round_.origin+U*.092,9.039)
	for i in 4:
		var q:=pos(round_,0,.092,0,PI*i*.5+.412)
		var b:=pos(q,0,0,4.217)
		part(b,Vector3(0,.691,0),1.071,.087,.719,ALLOY,"steel")
		part(b,Vector3(0,-.027,0),.364,.719,.367,STONE,"stone")
		rect(b,1.11,.7)
		for s in [-1,1]:
			var p:=pos(b,.952*s,.0,0,PI*.5*s)
			benches.append(p)
			rect(p,1.506,.346)

func net(f:Transform3D)->void:
	for s in [-1,1]:
		for z in [-1,1]:
			var m:=pos(f,s*1.736,0,z*1.065)
			part(m,-U*.114,.147,2.852,.149,HONEY,"post")
			part(m,U*2.677,.174,.096,.176,DARK)
			obstacle(m.origin,.092)
		for y in [.24,2.542]:
			part(f,Vector3(s*1.732,y,0),.077,.094,2.181,HONEY,"post")
		for i in 6:
			var p:=f*Vector3(1.721*s,.26,(i-2.5)*.371)
			rod(p,p+U*2.281,.017,IRON_DARK,"enamel",6)
			for j in 6:ball(p+U*(.388*j),Vector3.ONE*.038,TUBE,"paint",6)
		for j in 7:
			var p:=f*Vector3(s*1.72,.253+.384*j,-1.061)
			rod(p,p+f.basis.z*2.127,.014,IRON_DARK,"enamel",6)
		part(f,Vector3(0,2.529,1.061*s),3.564,.109,.092,HONEY,"post")
		t.rail(Town.v2(f*Vector3(s*1.725,0,-1.038)),Town.v2(f*Vector3(s*1.725,0,1.038)))
	for i in 10:
		var q:=f*Vector3((i-4.5)*.35,2.576,-1.066)
		rod(q,q+f.basis.z*2.133,.027,RED if i%2 else DARK,"enamel",8)
	for s in [-1,1]:
		var a:=f*Vector3(.722*s,2.557,.77)
		rod(a,a-U*.594,.013,IRON_DARK)
		ring(a-U*.688,f.basis.z,.101,.017,SUN)

func toy(f:Transform3D,col:Color)->void:
	var spring:=PackedVector3Array()
	for i in 85:
		var theta:=i*TAU/14.
		spring.append(f*Vector3(.112*sin(theta),i*.0053,.112*cos(theta)))
	pipe(spring,.023,TUBE)
	part(f,U*.434,.359,.087,.746,CHALK)
	for s in [-1,1]:
		var p:=pos(f,s*.185,.487,0)
		ball(p.origin,Vector3(.031,.153,.376),col,"enamel",15,f.basis)
		ball(p*Vector3(0,.173,-.336),Vector3(.039,.162,.151),col,"enamel",14,f.basis)
		ball(p*Vector3(.039*s,.224,-.379),Vector3.ONE*.033,DARK,"paint",8)
	rod(f*Vector3(-.278,.719,-.241),f*Vector3(.278,.719,-.241),.021,TUBE)
	obstacle(f.origin,.379)

func trainer(f:Transform3D)->void:
	rect(f,1.506,1.881)
	part(f,-U*.054,.18,2.171,.179,TUBE)
	part(f,U*1.995,.866,.106,.157,RED,"enamel")
	part(f,U*.021,.486,.072,.483,DARK,"steel")
	for s:int in [-1,1]:
		var m:=f.rotated_local(U,PI if s==-1 else 0.)
		part(m,Vector3(0,.062,.395),.111,.431,.129,RED)
		part(m,Vector3(0,.452,.412),.367,.101,.397,DARK,"enamel")
		part(m,Vector3(0,.722,.168),.343,.384,.078,RED,"enamel")
		for i in [-1,1]:
			var p:=m*Vector3(.379*i,2.034,.0)
			pipe([p,m*Vector3(.468*i,1.966,.596),m*Vector3(.479*i,1.411,.794),
				m*Vector3(.481*i,1.221,.701),m*Vector3(.483*i,1.225,.452)],.052,RED)
			rod(m*Vector3(.477*i,1.22,.679),m*Vector3(.477*i,1.221,.435),.059,DARK)
			ball(p,Vector3.ONE*.095,IRON_DARK)

func landscape()->void:
	# Leave the four radial approaches and the gate of the football field open.
	for i in 21:
		var theta:=i*TAU/21+.08
		var point:=Vector2(1.6+sin(theta)*29.431,1.46+cos(theta)*29.431)
		if point.x< -24. and point.y< -14.:continue
		if point.y< -23. and absf(point.x)<11.88:continue
		var f:=at(point.x,point.y,theta)
		if t.world.on(f.origin.x,f.origin.z).g>.395:continue
		if i%2==0:
			add_lamp(lamps,f)
		else:
			t.d.benches.append({name="",x=f.origin.x,z=f.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,view=0})
			var bin_:Transform3D=f.translated_local(R*1.434)
			bin_.origin=t.gy(bin_.origin.x,bin_.origin.z)
			bins.append(bin_)
			obstacle(bin_.origin,.212)
		for j in 6:
			var q:=f*Vector3(-2.866+j*.947,0,-.912)
			if t.world.on(q.x,q.z).g>.27:continue
			var h:=dice.randf_range(.589,.917)
			shrubs.append(Transform3D(Basis(U,theta+j*.513).scaled_local(Vector3(1.373,h,1.366)),t.gy(q.x,q.z)))
	for side in [-1,1]:
		for k in 8:
			add_lamp(lamps,at(50.*side,-57.+19.71*k))
		for q in [at(15.862*side,-51.1,PI*.5),at(16.531*side,46.,PI*.5)]:
			t.d.benches.append({name="",x=q.origin.x,z=q.origin.z,dx=-side,dz=.0,view=0})
	for q in [at(17.92,-37.,PI),at(-15.3,-39.3,PI),at(11.9,62.59,PI),at(-24.4,63.9,PI)]:
		add_lamp(lamps,q)
