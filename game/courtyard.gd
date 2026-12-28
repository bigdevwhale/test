extends "res://game/playkit.gd"
## Play equipment in the common yard of Osipenko 5 and 7. Coordinates are
## on the ground, in the same frame as the paving and the parked cars.
const CYAN:=Color("17afa2")
const COBALT:=Color("323a9f")
const SUN:=Color("fac538")
const PLUM:=Color("8a4296")
const LEG:=Color("97a63d")
const LEMON:=Color("eac83c")
const VERMILION:=Color("af3626")
const SAGE:=Color("86b481")
const R:=Vector3.RIGHT
const B:=Vector3.BACK

func at(x:float,z:float,yaw:=.0)->Transform3D:
	return Transform3D(Basis(UP,yaw),t.gy(x,z))

func build()->void:
	little_chute(at(16.66,50.35,.792))
	boat_swing(at(20.913,46.34,.742))
	low_sand(at(14.03,53.35,.748))
	balance(at(17.463,56.772,.763))
	monkey(at(32.42,34.35,.755))
	roundabout(t.gy(32.172,53.422))
	shade_umbrella(at(40.85,48.09))
	plot(at(43.19,38.52,.809))
	gardens()
	drains()
	shrub_enclosure()

# Extruded plywood profile on Y/Z, rounded corners and a narrow finished edge.
func cut(f:Transform3D,outline:Array,thickness:float,colour:Color,rounds:=2)->void:
	var path:=PackedVector2Array()
	for p in outline:path.append(Vector2(p[0],p[1]))
	if Geometry2D.is_polygon_clockwise(path):path.reverse()
	for k in rounds:
		var smooth:=PackedVector2Array()
		for i in path.size():
			var a:=path[i]
			var b:=path[(i+1)%path.size()]
			var delta:=minf(.261,.058/maxf(.058,a.distance_to(b)))
			smooth.append(a.lerp(b,delta))
			smooth.append(a.lerp(b,1.-delta))
		path=smooth
	var idx:=Geometry2D.triangulate_polygon(path)
	var rim:=colour.darkened(.211)
	for s in [-1,1]:
		var points:=PackedVector3Array()
		for p in path:points.append(f*Vector3(s*thickness*.5,p.y,p.x))
		for k in range(0,idx.size(),3):
			var a:=points[idx[k]]
			var b:=points[idx[k+1]]
			var c:=points[idx[k+2]]
			if s>0:t.quad("enamel",c,b,a,a,colour,Rect2(0,0,.32,.298))
			else:t.quad("enamel",a,b,c,c,colour,Rect2(0,0,.32,.298))
		if s<0:continue
		for i in points.size():
			var a:=points[i]
			var b:=points[(i+1)%points.size()]
			t.quad("enamel",a,b,b-f.basis.x*thickness,a-f.basis.x*thickness,rim,Rect2(0,0,a.distance_to(b),thickness))

func bolt(f:Transform3D,p:Vector3,s:int)->void:
	var here:=f*p
	var axis:=f.basis.x*s
	rod(here,here+axis*.009,.024,SILVER,"steel",10)
	rod(here+axis*.009,here+axis*.018,.014,INK,"steel",6)
	ball(here+axis*.019,Vector3.ONE*.011,SILVER,"steel",6)

func little_chute(f:Transform3D)->void:
	rect(f.translated_local(B*.761),.971,4.612)
	for i in 9:
		board(f,Vector3(.0,1.057,(i-4)*.117),Vector3(.893,.06,.111),Color("935436"),"wood")
	for s in [-1,1]:
		var side:=f.translated_local(R*s*.459)
		for z in [-.481,.481]:
			board(side,Vector3(0,-.157,z),Vector3(.098,2.104,.094),LEG)
			board(side,Vector3(0,1.94,z),Vector3(.108,.035,.108),SUN)
			board(side,Vector3(0,-.041,z),Vector3(.113,.14,.118),INK)
			for h in [.161,.968,1.811]:bolt(side,Vector3(.051*s,h,z),s)
		for y in [.529,1.032]:
			rod(side*Vector3(0,y,-.481),side*Vector3(0,y,.481),.022,INK)
		for h in [1.124,1.904]:
			rod(side*Vector3(0,h,-.491),side*Vector3(0,h,.491),.034,LIME)
		for j in 6:
			var z:float=(j-2.5)*.136
			rod(side*Vector3(0,1.12,z),side*Vector3(0,1.895,z),.018,Color("37894b"))
		cut(side.translated_local(R*.071*s),[[.314,1.107],[.33,1.917],[.372,1.982],
			[.62,1.982],[.79,1.904],[.894,1.066],[.771,.98],[.473,1.008]],.063,SUN)
		for y in [1.223,1.741]:bolt(side,Vector3(s*.105,y,.481),s)
	# Four timber steps, open behind the rail, and a beaded handrail.
	for i in 5:
		var z:float=-1.613+i*.232
		board(f,Vector3(0,.122+i*.209,z),Vector3(.677,.043,.245),Color("955b3b"),"wood")
	for s in [-1,1]:
		var stair:=f.translated_local(R*.359*s)
		cut(stair,[[-1.823,.008],[-1.689,.456],[-.538,1.519],[-.455,.791],[-1.738,-.061]],.054,VERMILION)
		pipe([stair*Vector3(0,.097,-1.774),stair*Vector3(0,.652,-1.774),
			stair*Vector3(0,.719,-1.693),stair*Vector3(0,1.631,-.619),
			stair*Vector3(0,1.702,-.488)],.022,SILVER,"steel",9)
		for j in 5:
			bolt(stair,Vector3(.028*s,.16+.219*j,-1.665+.23*j),s)
	# Rolled sheet with a shallow ramp, sloping middle and flattened run-out.
	var curve:=PackedVector2Array()
	for j in 30:
		var theta:=float(j)/29.
		var z:=.454+theta*2.941
		var h:=.207+.91*(1.-smoothstep(.016,.913,theta))
		h-=.034*smoothstep(.935,1.,theta)
		curve.append(Vector2(z,h))
		if not j:continue
		var a:=curve[j-1]
		var l:Vector3=f*Vector3(-.299,a.y,a.x)
		var r:Vector3=f*Vector3(.299,a.y,a.x)
		var n:Vector3=f*Vector3(.299,h,z)
		var m:Vector3=f*Vector3(-.299,h,z)
		t.quad("steel",r,l,m,n,Color("b3bbba"),Rect2(0,a.x,.598,l.distance_to(m)))
		t.quad("steel",l,r,n,m,Color("878e8f"),Rect2(0,a.x,.598,l.distance_to(m)))
	for s in [-1,1]:
		var profile:=[]
		for pt in curve:profile.append([pt.x,pt.y+.175+.072*maxf(0.,2.3-pt.x)])
		profile.append([3.442,.278])
		for j in curve.size():
			var p:=curve[curve.size()-1-j]
			profile.append([p.x,p.y-.088])
		var side:=f.translated_local(R*.321*s)
		cut(side,profile,.064,CYAN,1)
		for p in [curve[1],curve[12],curve[24],curve[28]]:
			bolt(side,Vector3(.034*s,p.y+.006,p.x),s)
		for p in [curve[11],curve[25]]:
			rod(side*Vector3(-.045*s,-.183,p.x),side*Vector3(-.045*s,p.y,p.x),.036,INK)
		pipe([side*Vector3(0,1.042,.544),side*Vector3(0,1.39,.548),side*Vector3(0,1.47,.669),
			side*Vector3(0,1.39,.862),side*Vector3(0,1.169,1.061)],.023,LEMON)
		var trim:=PackedVector3Array()
		for p in curve:trim.append(side*Vector3(-.033*s,p.y+.012,p.x))
		pipe(trim,.013,SILVER,"steel",7)

func boat_swing(f:Transform3D)->void:
	var high:=2.309
	for s in [-1,1]:
		var side:=f.translated_local(R*s*1.319)
		for d in [-1,1]:
			var p:=side*Vector3(0,-.157,d*.796)
			var q:=side*Vector3(0,high,0)
			var m:=Transform3D(frame(p.direction_to(q)),p)
			board(m,Vector3.ZERO,Vector3(.108,p.distance_to(q),.096),Color("a3aa3f"))
			board(m,Vector3.ZERO,Vector3(.128,.219,.123),INK)
			obstacle(p,.094,6)
		cut(side.translated_local(R*.081*s),[[-.487,1.655],[-.139,2.411],[0.,2.5],[.167,2.385],[.492,1.638]],.061,PLUM)
		var shield:=[]
		for j in 17:shield.append([-.60+j*.075,.852-.111*cos(j*PI*.5)])
		for j in 17:shield.append([.612-j*.076,.658-.181*sin(j*PI/16)])
		cut(side.translated_local(R*.074*s),shield,.059,CYAN)
		for p in [Vector2(0,2.27),Vector2(.205,1.82),Vector2(-.205,1.82),Vector2(-.512,.73),Vector2(.512,.73)]:
			bolt(side,Vector3(.113*s,p.y,p.x),s)
	rod(f*Vector3(-1.519,high,0),f*Vector3(1.519,high,0),.044,COBALT)
	var hub:=f*Vector3(0,.468,0)
	rod(hub-UP*.112,hub,.434,Color("3c485b"),"enamel",32)
	ring(hub,UP,.476,.063,Color("2d5391"),"enamel",40)
	for i in 12:
		var theta:=i*TAU/12
		var b:=f.basis.x.rotated(UP,theta)
		rod(hub-.026*UP,hub+b*.47+UP*.016,.013,Color("242e3a"))
	for i in 4:ring(hub-UP*.021,UP,.076+.103*i,.012,Color("293b45"))
	for s in [-1,1]:
		var from:=f*Vector3(s*.53,high-.018,0)
		ring(from,f.basis.x,.071,.021,SILVER,"steel",14)
		for sign_ in [-1,1]:
			var bottom:=f*Vector3(s*.326,.481,sign_*.326)
			var top:=from-UP*.074
			rod(bottom,top,.015,Color("873530"),"enamel",8)
			rod(bottom,bottom.lerp(top,.28),.026,INK)
			rod(top,bottom.lerp(top,.914),.019,SILVER,"steel")
			ring(bottom,f.basis.z,.042,.012,INK)
	obstacle(hub,.536)

func low_sand(f:Transform3D)->void:
	if not t.mats.has("play_sand"):
		t.wallmat("play_sand","coast_sand_01",1.381,.325,.16,.936,.0,1.173)
	# Geometry shared by the timber bins. A pile made by a spade, two
	# scoops and a small bucket mould interrupt the loose, uneven fill.
	if not t.restoring:sand_fill(f)
	rect(f,2.23,2.23)
	for i in 4:
		var tr:=f.rotated_local(UP,i*PI*.5)
		for y in [-.071,.041,.148]:
			board(tr,Vector3(0,y,1.032),Vector3(2.13,.104,.047),CYAN if y<.148 else Color("be6850"))
		board(tr,Vector3(.0,.247,.993),Vector3(2.227,.037,.239),Color("c49261"),"wood")
		board(tr,Vector3(1.052,-.066,1.052),Vector3(.069,.329,.069),INK)
		var a:=tr*Vector3(.957,.28,.944)
		t.quad("wood",a,tr*Vector3(.962,.28,.476),tr*Vector3(.43,.279,.946),tr*Vector3(.43,.279,.946),WOOD,Rect2(0,0,.49,.48))
		for s in [-1,1]:pin(tr,Vector3(.986*s,.19,1.062))

static func sand_level(x:float,z:float)->float:
	var edge:=1.-smoothstep(.722,1.032,maxf(absf(x),absf(z)))
	var pile:=Vector2(x-.296,z-.242)
	var scoop:=Vector2(x+.047,z+.33)
	var ridge:=Vector2(x+.514,z-.193)
	var castle:=Vector2(x-.551,z+.393)
	var undulation:=.012*sin(x*11.+3.1*sin(z*9.))+.009*cos(z*12.69+x*7.)+.004*sin(x*43.-z*23.)
	var heaps:=.177*exp(-5.84*pile.length_squared())+.112*exp(-7.44*ridge.length_squared())
	var trenches:=-.119*exp(-12.613*scoop.length_squared())-.077*exp(-54.8*(ridge+Vector2(.16,.27)).length_squared())
	var mould:=.146*(1.-smoothstep(.085,.163,castle.length()))
	return .158+(undulation+heaps+trenches+mould)*edge

func sand_fill(f:Transform3D)->void:
	var q:=batch("play_sand",f.origin)
	const NX:=32
	const PITCH:=2.065/NX
	for j in NX+1:
		var z:=j*PITCH-1.0325
		for i in NX+1:
			var x:=i*PITCH-1.0325
			var h:=sand_level(x,z)
			var dx:=(sand_level(x+.019,z)-sand_level(x-.019,z))/.038
			var dz:=(sand_level(x,z+.019)-sand_level(x,z-.019))/.038
			var light:=smoothstep(.054,.259,h)*(.644+.356*smoothstep(.011,.169,1.032-maxf(absf(x),absf(z))))
			var u:=(f.basis*Vector3(1.,dx,0.)).normalized()
			var k:=q.v.size()
			q.v.append(f*Vector3(x,h,z))
			q.n.append((f.basis*Vector3(-dx,1.,-dz)).normalized())
			q.c.append(Color("bf9d75").lerp(Color("f0d7ae"),light))
			q.u.append(Vector2(x,z))
			q.t.append_array([u.x,u.y,u.z,1.])
			if i>0 and j>0:
				q.i.append_array([k-NX-2,k-NX-1,k,k-NX-2,k,k-1])

func balance(f:Transform3D)->void:
	rect(f,2.872,.736)
	for s in [-1,1]:
		var side:=f.translated_local(B*.216*s)
		pipe([side*Vector3(-.366,-.094,0),side*Vector3(-.202,.481,0),side*Vector3(-.109,.562,0),
			side*Vector3(.109,.562,0),side*Vector3(.202,.481,0),side*Vector3(.366,-.094,0)],.029,COBALT)
	rod(f*Vector3(0,.573,-.271),f*Vector3(0,.573,.271),.052,INK,"steel")
	var tilted:=f.translated_local(UP*.61).rotated_local(B,.344)
	board(tilted,Vector3(.0,-.068,.0),Vector3(2.573,.128,.112),Color("a73521"))
	for s in [-1,1]:
		var end:=tilted.translated_local(R*(1.093*s)).rotated_local(UP,PI if s>0 else 0.)
		board(end,Vector3(.0,.066,.0),Vector3(.425,.062,.357),Color("b94438"))
		board(end.rotated_local(B,.245),Vector3(-.174,.135,0),Vector3(.052,.339,.365),SUN)
		board(end,Vector3(-.166,.152,0),Vector3(.111,.224,.051),COBALT)
		pipe([end*Vector3(.266,.054,-.157),end*Vector3(.266,.342,-.157),end*Vector3(.266,.399,-.084),
			end*Vector3(.266,.399,.084),end*Vector3(.266,.342,.157),end*Vector3(.266,.054,.157)],.021,COBALT)
		rod(end*Vector3(-.14,-.111,0),end*Vector3(-.14,.017,0),.109,TIRE)
		for k in [-1,1]:bolt(end.rotated_local(UP,PI*.5),Vector3(.064*k,.021,.214),k)

func monkey(f:Transform3D)->void:
	for s in [-1,1]:
		var end:=f.translated_local(R*(1.795*s))
		for d in [-1,1]:
			var p:=end*Vector3(0,-.13,.428*d)
			rod(p,p+UP*2.507,.035,VERMILION)
			ball(p+UP*2.388,Vector3.ONE*.045,VERMILION,"enamel",6)
			obstacle(p,.071,7)
		for k in 6:
			var y:=.266+.295*k
			rod(end*Vector3(.0,y,-.418),end*Vector3(.0,y,.418),.021,LEMON)
		for d in [-1,1]:
			var path:=PackedVector3Array()
			for k in 5:path.append(f*Vector3((k-2)*.896,2.354-.203*(k%2),d*.396))
			pipe(path,.026,LEMON)
	for k in range(1,8):
		var x:float=(k-4)*.442
		var y:float=2.354-.203*absf(sin(k*PI*.25))
		var p:Vector3=f*Vector3(x,y-.209,0)
		for s in [-1,1]:
			rod(p+s*.392*f.basis.z,p+s*.392*f.basis.z+UP*.241,.023,LEMON)
		rod(p-.397*f.basis.z,p+.397*f.basis.z,.021,LEMON)
	# Ladder near the path to the neighbouring block.
	var ladder:=at(37.92,31.12,.748)
	for s in [-1,1]:
		var p:=ladder*Vector3(.72*s,-.116,0)
		rod(p,p+UP*2.346,.045,Color("90512a"))
		obstacle(p,.063,6)
	for i in 8:rod(ladder*Vector3(-.734,.18+i*.251,0),ladder*Vector3(.734,.18+i*.251,0),.024,GOLD)

func shade_umbrella(f:Transform3D)->void:
	var p:=f.origin
	obstacle(p,.164,7)
	rod(p-UP*.62,p+UP*2.413,.093,Color("977453"),"wood",10)
	rod(p+UP*1.994,p+UP*2.654,1.388,Color("a04b35"),"metal",12,.092)
	ring(p+UP*2.,UP,1.368,.046,Color("b97b52"))
	for j in 6:
		var axis:=R.rotated(UP,j*PI/3.)
		rod(p+UP*1.49,p+UP*2.034+axis*1.189,.031,Color("59403b"))

func plot(f:Transform3D)->void:
	# Utility compound under the trees.
	rect(f,5.918,5.79)
	for i in 4:
		var edge:=f.rotated_local(UP,i*PI*.5)
		for j in 4:
			var p:Vector3=edge*Vector3((j-1.5)*1.938,0,2.91)
			p=t.gy(p.x,p.z)
			rod(p-UP*.141,p+UP*1.732,.041,Color("406547"))
			if j==3:continue
			for k in range(1,13):
				var v:=p+edge.basis.x*(k*1.938/13.)
				rod(v-UP*.128,v+UP*1.642,.011,Color("645440"),"paint",5)
			for y in [.16,1.58]:
				rod(p+UP*y,p+UP*y+edge.basis.x*1.938,.023,INK)
	board(f,-.76*UP,Vector3(3.42,2.851,3.713),Color("a39c89"),"brickw")
	board(f,2.056*UP,Vector3(3.52,.143,3.816),INK,"slate")
	board(f,Vector3(.44,.108,1.865),Vector3(1.289,1.822,.095),Color("48584c"))

func shrub_enclosure()->void:
	# Dark mesh on steel posts round the shrubs by the drive of No. 5, as in
	# the photo of 1 May 2026. The far side is hidden and stays an estimate.
	var rust:=Color("3b332d")
	var line:=[Vector2(-6.23,41.01),Vector2(1.83,47.91),Vector2(7.75,47.49),Vector2(9.95,43.21)]
	for j in 3:
		var a:Vector2=line[j]
		var b:Vector2=line[j+1]
		var n:=ceili(a.distance_to(b)/2.43)
		t.rail(a,b)
		for i in n+1:
			var u:=a.lerp(b,i/float(n))
			var p:=t.gy(u.x,u.y)
			if i<n or j==2:
				rod(p-UP*.22,p+UP*1.391,.031,rust,"steel",6)
				obstacle(p,.05,6)
			if i==n:continue
			var v:=a.lerp(b,(i+1.)/n)
			var q:=t.gy(v.x,v.y)
			for y:float in [.09,1.31]:rod(p+UP*y,q+UP*y,.013,rust,"enamel",5,-1,false)
			for y:float in [.334,.578,.822,1.066]:rod(p+UP*y,q+UP*y,.0045,rust,"enamel",4,-1,false)
			for k in range(1,18):
				var w:=p.lerp(q,k/18.)
				rod(w+UP*.09,w+UP*1.31,.0045,rust,"enamel",4,-1,false)

func drains()->void:
	for q in [Vector2(-14.76,23.41),Vector2(33.64,20.56),Vector2(5.36,48.85),Vector2(59.78,47.41)]:
		var p:=t.gy(q.x,q.y)
		var dy:=t.world.ground(q.x,q.y+.5)-t.world.ground(q.x,q.y-.5)
		var dx:=t.world.ground(q.x+.5,q.y)-t.world.ground(q.x-.5,q.y)
		var v:=Vector3(-dx,1,-dy).normalized()
		var base:=Transform3D(frame(v),p+UP*.019)
		rod(p-UP*.096,base.origin,.465,Color("696866"),"stone",36)
		rod(base.origin,base.origin+v*.009,.36,INK,"steel",36)
		for r in [.132,.226,.312,.365]:ring(base.origin+v*.011,v,r,.009,INK,"steel",32,5)
		for i in 12:
			var dir:=base.basis.x.rotated(v,i*PI/6)
			rod(base.origin+v*.009+dir*.087,base.origin+v*.009+dir*.304,.008,INK,"steel",5)

func gardens()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=21061979
	var flowers:=[]
	var colours:=[]
	# Low hand-set limestone border. Each stone follows the local ground,
	# with remnants of limewash and blue-green paint on the upper surface.
	for bed in [Vector4(25.15,41.01,1.278,.906),Vector4(27.29,38.93,1.595,.962)]:
		var tr:=at(bed.x,bed.y,.811)
		var count:=32
		var outline:=PackedVector3Array()
		for i in count:
			var a:=TAU*i/count
			var pt:=tr*Vector3(bed.z*cos(a),0,bed.w*sin(a))
			var p:=t.gy(pt.x,pt.z)
			outline.append(p+UP*.088)
			var sc:=rng.randf_range(.783,1.16)
			var tilt:=Basis(UP,-a+.811).rotated(R,rng.randf_range(-.163,.169))
			var col:=Color("8f8878").lerp(Color("cdc7b5"),rng.randf()*.834)
			ball(p+UP*.026,Vector3(.158,.138,.187)*sc,col,"stone",7,tilt)
			if rng.randf()>.35:
				var dry:=Color("ceccc0") if i%4==0 else Color("4c7366")
				ball(p+UP*.132*sc,Vector3(.117,.045,.112)*sc,dry,"paint",7,tilt)
		var centre:=tr.origin+UP*.108
		for i in count:
			var p:=outline[i]
			var q:=outline[(i+1)%count]
			t.quad("stone",p,q,centre,centre,Color("4b372a"),Rect2(0,0,.26,.891))
		for j in 71:
			var phi:=rng.randf()*TAU
			var r:=sqrt(rng.randf())*.912
			var p:=tr*Vector3(r*bed.z*cos(phi),0,r*bed.w*sin(phi))
			var height:=rng.randf_range(.17,.398)
			var size:=rng.randf_range(.237,.495)
			var mat:=Basis(UP,rng.randf()*TAU).scaled_local(Vector3(size,height,size))
			flowers.append(Transform3D(mat,t.gy(p.x,p.z)+UP*.067))
			colours.append(Color(1.,rng.randf(),rng.randf()))
	t.many(preload("res://game/boulevard.gd").blossoms(),flowers,colours,79.)
