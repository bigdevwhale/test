extends "res://game/commercial.gd"
## The forecourt between the concrete skate plaza and the pump track.
## In local coordinates +X heads towards the track, +Z to the channel.
const Y:=3.54
const FALL:=1.46
const WALL_START:=10.04
const RAIL:=Color("383e3d")
const TRIM_YA:=Color("747875")
const GRIT:=Color("c5c6c3")
const COPING_YA:=Color("b6b1a7")
const COPPER_YA:=Color("815039")
const CEDAR:=Color("a46240")
const STAIN:=Color("57453b")
const BOARD:=Color("e3b27e")
var square:=Transform3D(Basis(U,.81),Vector3(-565.,Y,81.))

func build() -> void:
	materials(51082)
	stage()
	entrance()
	shelter()
	basin()
	walk()
	stone_marker()

func at(x:float,z:float,y:=.0,turn:=.0)->Transform3D:
	return pos(square,x,y,z,turn)

func spot(x:float,z:float,y:=.0)->Vector3:
	return square*Vector3(x,y,z)

func rest(f:Transform3D,name_:String)->void:
	var p:=f.origin
	var d:=f.basis.z
	t.d.benches.append({name=name_,x=p.x,z=p.z,dx=d.x,dz=d.z,custom=true,view=0})

func stage()->void:
	# The long axis is parallel to the back of the square. A narrow
	# staircase occupies the whole short end opposite the black columns.
	var f:=at(13.13,-8.316)
	var top:=.462
	var w:=19.04
	var d:=10.32
	part(f,-U*.434,w,top+.398,d,STAIN,"planks")
	t.add_deck(f,w,d,Y+top)
	for i in 64:
		var z:=(i-31.5)*d/64.
		var seam:=sin(i*3.761)*.657
		for j in 3:
			var x0:=-w*.5 if j==0 else w*(float(j)/3.-.5)+seam
			var x1:=w*.5 if j==2 else w*(float(j+1)/3.-.5)+seam
			var c:=BOARD.darkened(dice.randf_range(.046,.137))
			part(f,Vector3((x0+x1)*.5,top-.061,z),x1-x0-.006,.061,d/64.-.006,c,"planks")
	for s:int in [-1,1]:
		for i in 3:
			part(f,Vector3(.0,i*.133,s*(d*.5+.021)),w,.122,.042,CEDAR,"wood")
		part(f,Vector3(.0,-.339,s*(d*.5+.014)),w,.334,.036,TRIM_YA,"stone")
		for j in 2:
			var step:=pos(f,s*(w*.5+.478-.317*j),.0,.0)
			var h:=.154*(j+1)
			part(step,-U*.045,.32,h+.037,d+.061,STAIN,"wood")
			for k in 2:
				part(step,Vector3((k-.5)*.16,h-.052,.0),.156,.052,d+.069,BOARD.darkened(.094),"planks")
			part(step,Vector3(.16*s,h-.075,.0),.021,.028,d+.058,BOARD,"wood")
			t.add_deck(step,.324,d+.045,Y+h)
	# Low risers at the long front edge also keep the front accessible.
	for j in 2:
		var m:=pos(f,.0,.0,d*.5+.506-.322*j)
		var h:=.154*(j+1)
		part(m,-U*.041,w,h-.007,.324,COPPER_YA,"wood")
		part(m,U*(h-.056),w+.01,.056,.327,BOARD.darkened(.138),"planks")
		t.add_deck(m,w+.018,.331,Y+h)
	t.rail(Town.v2(f*Vector3(-w*.5,.0,-d*.5)),Town.v2(f*Vector3(w*.5,.0,-d*.5)))

func bench(f:Transform3D,w:float,id:String)->void:
	rest(f,id)
	rect(f,w,.51)
	for s:int in [-1,1]:
		part(f,Vector3(w*.358*s,.006,.0),.081,.391,.49,RAIL,"enamel")
		part(f,Vector3(w*.358*s,.021,.0),.132,.063,.52,RAIL,"enamel")
	for j in 6:
		part(f,Vector3(.0,.394,(j-2.5)*.086),w,.059,.079,CEDAR.lightened(.061*cos(3.144*j)),"planks")

func entrance()->void:
	# Finished park photograph. Two pairs of benches either side of the
	# entrance, two upright columns and one short post in a circular bed.
	for v:float in [-10.781,-8.451,1.161,3.55]:
		bench(at(36.76,v,.012,-PI*.5),1.838,"У памп-трека")
	var group:=at(28.68,-5.33)
	for i in 48:
		var q:=pos(group,.0,.0,.0,TAU*i/48.)
		part(q,Vector3(.0,-.197,2.77),.378,.219,.156,GRIT,"stone")
	for a:Array in [[-.419,-.93,.781,.924,2.614],[.346,.64,.492,.451,2.332],[-.673,.907,.287,.483,1.983]]:
		var q:=pos(group,a[0],.0,a[1])
		part(q,-U*.146,a[2],a[4]+.146,a[3],RAIL,"enamel")
		part(q,U*a[4],a[2]+.051,.045,a[3]+.042,TRIM_YA,"steel")
		rect(q,a[2],a[3])
	for i in 4:
		var p:=at(-6.43,-11.59+.821*i)
		var base:=t.gy(p.origin.x,p.origin.z)
		p.origin=base
		t.rail(Town.v2(p.origin),Town.v2(p*Vector3(.736,.0,.0)))
		pipe(PackedVector3Array([p.origin,p*Vector3(0.,.728,.0),p*Vector3(.129,.789,.0),
			p*Vector3(.619,.789,.0),p*Vector3(.731,.728,.0),p*Vector3(.731,.0,.0)]),.031,RAIL)
	guide()
	for q:Vector3 in [Vector3(-22.2,8.36,.0),Vector3(-9.57,14.87,.018),
			Vector3(19.88,12.069,.0),Vector3(38.17,6.51,.0),
			Vector3(-12.112,26.86,-FALL),Vector3(24.61,26.144,-FALL)]:
		lantern(at(q.x,q.y,q.z))

func guide()->void:
	var f:=at(-12.83,-5.336,.0,-1.89)
	f.origin=t.gy(f.origin.x,f.origin.z)
	part(f,-U*.216,.736,2.081,.21,Color("d4962f"),"enamel")
	part(f,Vector3(.0,.067,.111),.684,1.781,.035,Color("222728"),"enamel")
	for s:int in [-1,1]:
		var a:=pos(f,.0,.932+.392*s,.133).rotated_local(B,-.56*s)
		part(a,-U*.427,.131,.863,.023,Color("e3911f"),"enamel")
	rect(f,.732,.192)

func lantern(f:Transform3D)->void:
	var m:=pos(f,.0,.0,.0,.0)
	var h:=4.436
	rod(m.origin-U*.254,m.origin+U*h,.051,RAIL,"enamel",9,.038)
	obstacle(f.origin,.101)
	part(m,Vector3(.0,h-.039,.431),.061,.063,.884,RAIL,"enamel")
	part(m,Vector3(.0,h-.087,.678),.128,.054,.473,RAIL,"enamel")
	part(m,Vector3(.0,h-.096,.678),.095,.019,.421,CREAM,"lamp")
	t.small_lamp(m*Vector3(.0,h-.134,.677),.628)


func shelter()->void:
	var f:=at(25.483,15.746,.024)
	var width:=16.617
	part(f,-U*.393,width,.409,5.98,STAIN,"planks")
	for j in 35:
		var c:=STAIN.lightened(.071+.064*sin(j*4.77))
		part(f,Vector3(.0,.014,(j-17)*.171),width,.047,.165,c,"planks")
	t.add_deck(f,width,5.98,f.origin.y+.061)
	# The upper metal skin folds down towards the southeast. The uprights
	# stand inside the eaves. Slats on the short end give some shade.
	var roof:=pos(f,.0,3.257,.0).rotated_local(R,.077)
	part(roof,Vector3(.0,-.116,.0),16.876,.116,5.921,RAIL,"enamel")
	part(roof,Vector3.ZERO,16.934,.044,5.956,Color("858f94"),"metal")
	for j in 21:
		part(roof,Vector3((j-10)*.822,.037,.0),.021,.038,5.915,ZINC,"enamel")
	for j in 6:
		var x:=(j-2.5)*3.159
		for s:int in [-1,1]:
			var p:=f*Vector3(x,.0,2.228*s)
			rod(p,p+U*(3.23-.177*s),.051,RAIL,"enamel",9)
			rod(p,p+U*.149,.079,ZINC,"enamel",10)
			obstacle(p,.091)
		part(roof,Vector3(x,-.211,.0),.094,.109,5.753,RAIL,"enamel")
		if j==5:continue
		bench(pos(f,x+1.579,.059,-1.778),3.01,"У ручья")
		if j%2==0:
			var bulb:=pos(roof,x+1.579,-.17,-.634)
			part(bulb,-U*.083,1.197,.084,.093,RAIL,"enamel")
			part(bulb,-U*.091,1.118,.019,.072,CREAM,"lamp")
			t.small_lamp(bulb.origin-U*.135,.419)
	for i in 22:
		var z:=-2.094+.2091*i
		part(f,Vector3(7.891,.261,z),.063,2.68-.077*z,.141,CEDAR.darkened(.175*sin(i)),"planks")
	t.rail(Town.v2(f*Vector3(7.891,.0,-2.16)),Town.v2(f*Vector3(7.891,.0,2.24)))
	var box:=at(34.613,10.716,.029)
	part(box,Vector3.ZERO,.919,1.713,.624,Color("b1b2ac"),"enamel")
	part(box,U*1.711,.951,.067,.65,GRIT,"steel")
	for s:int in [-1,1]:
		part(box,Vector3(s*.219,.19,-.311),.431,1.434,.023,GRIT,"enamel")
		part(box,Vector3(s*.071,1.031,-.331),.018,.103,.015,SLATE,"enamel")
		for i in 6:
			part(box,Vector3(s*.22,.289+i*.043,-.331),.241,.013,.012,TRIM_YA,"steel")
	rect(box,.921,.66)

func edge(x:float)->float:
	var z:=23.665-7.193*smoothstep(-21.09,-13.183,x)+7.193*smoothstep(-13.183,-3.302,x)
	z-=4.816*smoothstep(-3.302,12.15,x)
	return z

func flag(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	t.quad("stone",a,b,c,d,color,Rect2(.007,.0,a.distance_to(b),a.distance_to(d)))

func slab(x:float,xe:float,z0:float,z1:float)->void:
	var a:=spot(x,z0,.018)
	var b:=spot(xe,z1,.018)
	var c:=spot(xe,WALL_START,.018)
	var d:=spot(x,WALL_START,.018)
	flag(a,b,c,d,GRIT.darkened(.057+.019*cos(4.14*x)))
	t.add_paved_polygon(PackedVector2Array([Town.v2(a),Town.v2(b),Town.v2(c),Town.v2(d)]),Y+.018)

func barrier(a:Vector3,b:Vector3)->void:
	# A thin handrail, separate balusters and a full-height backing wall.
	var up:=U*.019
	var beam:=U*.951
	var base:=U*(FALL+.133)
	var ua:=a+up
	var ub:=b+up
	flag(ua-base,ub-base,ub,ua,COPING_YA.lightened(.052*sin(3.606*a.x)))
	rod(ua,ub,.061,GRIT,"stone",8)
	rod(ua+U*.104,ub+U*.104,.027,RAIL,"enamel",6)
	rod(ua+beam,ub+beam,.032,STAIN,"wood",8)
	var n:=ceili(a.distance_to(b)/.139)
	for i in n:
		var p:=a.lerp(b,float(i)/n)
		rod(p,p+beam+up,.024 if i==0 else .013,RAIL,"enamel",6)
	t.rail(Town.v2(a),Town.v2(b))

func run_wall(x0:float,x1:float)->void:
	var n:=ceili((x1-x0)/.817)
	for i in n:
		var x:=lerpf(x0,x1,float(i)/n)
		var xe:=lerpf(x0,x1,(i+1.)/n)
		slab(x,xe,edge(x),edge(xe))
		barrier(spot(x,edge(x)),spot(xe,edge(xe)))

func walk()->void:
	var x0:=-21.71
	var x1:=36.98
	var a:=12.15
	var b:=15.42
	var head:=edge(a)
	run_wall(x0,a)
	run_wall(b,x1)
	slab(a,b,head,head)
	# Retain the ends of the upper terrace, away from both ramps.
	for s:int in [-1,1]:
		var x:=x0 if s<0 else x1
		var span:=edge(x)-WALL_START
		var n:=ceili(span)
		for j in n:
			var t0:=float(j)/n
			var t1:=(j+1.)/n
			if s>0:
				t0=1.-t0
				t1=1.-t1
			barrier(spot(x,WALL_START+t0*span),spot(x,WALL_START+t1*span))
	var rise:=(FALL+.018)/9.
	var depth:=.433
	for i in 9:
		var top:=.018-rise*(i+1)
		var step:=at((a+b)*.5,head+(i+.5)*depth,top)
		var h:=top+FALL+.131
		part(step,-U*h,b-a,h-.031,depth+.003,COPING_YA,"stone")
		part(step,-U*.055,b-a,.055,depth+.018,GRIT,"stone")
		part(step,Vector3(.0,-.054,depth*.5+.013),b-a,.027,.014,TRIM_YA,"enamel")
		t.add_deck(step,b-a,depth+.007,Y+top)
	for s:int in [-1,1]:
		var x:=a if s<0 else b
		var p:=spot(x,head,.966)
		var q:=spot(x,head+9.*depth,.966-FALL)
		rod(p,q,.038,STAIN,"wood",8)
		rod(p-U*.785,q-U*.785,.026,RAIL,"enamel",7)
		for i in 28:
			var foot:=p.lerp(q,i/27.)
			rod(foot-U*(1.079 if i<27 else .978),foot,.022 if i%3==0 else .011,RAIL,"enamel",6)
		t.rail(Town.v2(p),Town.v2(q))
		for i in 9:
			var z:=head+(i+.5)*depth
			var width:=.067
			var h:=FALL+.164-rise*i
			part(square,Vector3(x,-FALL-.162,z),width,h,depth+.002,GRIT,"stone")


func spring_finishes(f:Transform3D)->void:
	var stone:=ShaderMaterial.new()
	stone.shader=preload("res://game/sh/spring_stone.gdshader")
	stone.set_shader_parameter("mineral",preload("res://tex/coast_sand_01_d.jpg"))
	stone.set_shader_parameter("stone_normal",preload("res://tex/coast_sand_01_n.jpg"))
	stone.set_shader_parameter("honed",true)
	stone.set_shader_parameter("bath",true)
	var clamps:=ShaderMaterial.new()
	clamps.shader=preload("res://game/sh/spring_metal.gdshader")
	for finish:ShaderMaterial in [stone,clamps]:
		finish.set_shader_parameter("site",f.affine_inverse())
		finish.set_shader_parameter("noise_tex",t.world.tex.noise_tex)
		finish.set_shader_parameter("aggregate",t.world.tex.aggregate)
	t.mats.ya_cap=stone
	t.mats.ya_metal=clamps

func basin()->void:
	# The dark polished disk sits under the bowed part of the retaining
	# wall. A black pipe enters at the side and bends into its centre.
	var f:=at(-12.986,20.781,-FALL)
	spring_finishes(f)
	var end:=pos(f,.0,.0,-3.992)
	var rock:=Color("485359")
	var inner:=Color("343f40")
	rod(f.origin-U*.327,f.origin+U*.086,2.053,rock,"ya_cap",64)
	rod(f.origin+U*.085,f.origin+U*.113,2.007,inner,"ya_cap",64)
	obstacle(f.origin,2.056,32)
	for i in 48:
		var q:=f.rotated_local(U,TAU*i/48.)
		var c:=rock.lightened(.011+.031*sin(3.733*i))
		part(q,Vector3(.0,.072,1.977),.262,.198,.127,c,"ya_cap")
		part(q,Vector3(.0,.268,1.977),.258,.038,.157,Color("90948c"),"ya_cap")
	# Slim steel edging reflects moving water between each pair of blocks.
	ring(f.origin+U*.269,U,1.903,.009,TRIM_YA,"ya_metal",86,8)
	var p:=f*Vector3(.0,.557,.0)
	part(end,Vector3(.0,-.196,-.139),.575,.837,.558,rock,"ya_cap")
	part(end,Vector3(.0,.628,-.139),.652,.108,.592,GRIT,"ya_cap")
	rect(pos(end,.0,.0,-.139),.574,.837)
	var inlet:=end*Vector3(.0,.582,.137)
	rod(inlet-U*.239,inlet+U*.21,.161,TRIM_YA,"ya_metal",20)
	rod(inlet-f.basis.z*.061,p-f.basis.z*.153,.062,Color("282d2e"),"ya_metal",20)
	var points:=PackedVector3Array()
	for i in 12:
		var a:=PI*.5*i/11.
		points.append(p-f.basis.z*(.161-.161*sin(a))-U*(.161-.161*cos(a)))
	pipe(points,.069,Color("c7cacc"),"ya_metal",16)
	var low:=p-U*.155
	rod(low-U*.273,low,.057,Color("a7a9a7"),"ya_metal",16)
	# Leave radial clearance around the swept elbow even at the last
	# segment of the bend. The retaining band covers both cut edges.
	rod(low-U*.042,low+U*.018,.076,ZINC,"ya_metal",24)
	ring(low+U*.016,U,.075,.0026,TRIM_YA,"ya_metal",24,6)
	ring(low-U*.04,U,.074,.0026,TRIM_YA,"ya_metal",24,6)
	rod(low-U*.198,low-U*.144,.072,Color("5b6162"),"ya_metal",24)
	# The pipe crosses the coping on a saddle. Two flanges close
	# around a dark gasket just before the elbow.
	var d:=f.basis.z
	var saddle:=p-d*1.98
	part(f,Vector3(.0,.306,-1.98),.289,.019,.137,RAIL,"ya_metal")
	rod(saddle-U*.234,saddle-U*.056,.035,TRIM_YA,"ya_metal",16)
	ring(saddle,d,.068,.011,TRIM_YA,"ya_metal",24)
	var joint:=p-d*.467
	rod(joint-d*.082,joint+d*.082,.076,RAIL,"ya_metal",28)
	rod(joint-d*.015,joint+d*.015,.105,Color("262423"),"ya_metal",32)
	for s:float in [-1.,1.]:
		rod(joint+d*(s*.022-.011),joint+d*(s*.022+.011),.111,Color("777f7e"),"ya_metal",32)
	for i in 6:
		var theta:=i*PI/3.
		var nut:=joint+.092*(f.basis.x*cos(theta)+U*sin(theta))
		rod(nut-d*.048,nut+d*.048,.0117,ZINC,"ya_metal",6)
	for s:float in [-1.,1.]:
		var bolt:=saddle+f.basis.x*(.103*s)-U*.233
		rod(bolt,bolt+U*.019,.015,ZINC,"ya_metal",6)
	ring(low-U*.142,U,.068,.005,Color("b89c64"),"ya_metal",24)
	t.rail(Town.v2(inlet),Town.v2(p))
	var water:=CylinderMesh.new()
	water.top_radius=1.928
	water.bottom_radius=1.928
	water.height=.008
	water.cap_bottom=false
	water.radial_segments=56
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sh/yashlek_spring.gdshader")
	m.set_shader_parameter("bed",preload("res://tex/gravel_floor_02_d.jpg"))
	t.put(water,pos(f,.0,.216,.0),m).visibility_range_end=108.

func stone_marker()->void:
	# Small pale block by the upper pavement opposite the sports school.
	var p:=t.gy(-629.727,95.319)
	var f:=Transform3D(Basis(U,-1.428),p)
	part(f,Vector3(.0,-.511,.0),1.467,.968,.837,Color("4e5053"),"stone")
	part(f,Vector3(.0,.457,.0),1.528,.063,.906,Color("716d6b"),"stone")
	for j in 3:
		for i in 2:
			part(f,Vector3((j-1)*.507,.518,(i-.5)*.451),.503,.014,.446,Color("8f9296").darkened(.098*sin(i*.7+j*3.2)),"stone")
		part(f,Vector3((j-1)*.488,-.493,.421),.484,.945,.024,Color("414245").darkened(.047*cos(1.33*j)),"stone")
	part(f,Vector3(.559,.515,-.225),.319,.713,.286,Color("424449"),"stone")
	part(f,Vector3(.559,1.228,-.225),.325,.031,.298,Color("8f9296"),"stone")
	monolith(f,[[.507,.605,.006],[.67,.646,.0],[.998,.664,.0],
		[1.32,.613,.015],[1.56,.589,.047],[1.676,.423,.157],
		[1.736,.171,.403],[1.753,.064,.446]],Color("d2ac70"),.623,16015,.236)
	rect(f,1.49,.873)
	var plaque:=pos(f,.0,.894,.238)
	part(plaque,Vector3.ZERO,.478,.472,.018,Color("ddb791"),"enamel")
	for s:int in [-1,1]:
		for d:int in [-1,1]:
			var a:=plaque*Vector3(.216*s,.233+.214*d,.018)
			rod(a,a+plaque.basis.z*.008,.009,CREAM,"steel",9)
	var text_width:=[.198,.438,.361,.196,.223,.275,.197]
	var rows:=["Парк «Яшьлек»","открыт в год парков и скверов","в честь 60-летия города",
		"Лениногорска.","Подарок городу","от ПАО «Татнефть»","август 2015 г."]
	for i in rows.size():
		letters(rows[i],pos(plaque,.0,.439-.035*i,.021),text_width[i],.026,Color("372c24"),.003)
	# Small inlays evoke the oil spire and the low mosaic on the anniversary plaque.
	var dark:=Color("554033")
	var tab:=pos(plaque,.0,.021,.022)
	for i in 7:
		var x:=(i-3)*.024
		var h:=.066-.038*absf(sin(.77*(i-4.)))
		part(tab,Vector3(x,.0,.0),.0236,h,.002,Color("776650").lightened(.293*cos(2.295*i)),"enamel")
	rod(tab*Vector3(-.049,.026,.002),tab*Vector3(-.048,.159,.002),.0042,dark,"enamel",6,.0023)
	for s:int in [-1,1]:
		rod(tab*Vector3(-.049,.111,.002),tab*Vector3(-.049+s*.011,.142,.002),.003,dark,"enamel",5)
	letters("60",pos(tab,-.078,.077,.005),.079,.066,Color("9d443e"),.004)
	letters("ЛЕНИНОГОРСК",pos(tab,.026,.076,.005),.109,.011,dark,.002)
