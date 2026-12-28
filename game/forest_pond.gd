extends "res://game/civic.gd"
## Looking in from Osipenko, the small pond is on the left. A second
## crossing leads past the stone embankment and the mosaic on the right.
const ALLOY := Color("bdc0bd")
const JOINT := Color("868b8f")
const GIRDER := Color("44525a")
const TREAD := Color("8c8275")
const STEEL := Color("777b7a")
const STONE := Color("c2b8a2")
const WET := Color("423327")
const TIMBER := Color("78634c")
const LIGHT := Color("bea47f")
const SILT := Color("877360")
var rng:=RandomNumberGenerator.new()

func build(data:Dictionary) -> void:
	rng.seed=94550895
	t.wallmat("park_asphalt","asphalt_02",2.63,.18,.13,.86,.0,.82)
	t.wallmat("deadwood","bark_brown_02",1.82,.18,.32,.827,.0,1.31)
	t.wallmat("end_grain","rough_wood",1.13,.221,.24,.911,.0,.973)
	var bank:=preload("res://game/banks.gd").new(t)
	for seat in data.seats:
		var frame_:=Transform3D(Basis(U,atan2(seat.dx,seat.dz)),t.gy(seat.x,seat.z))
		bank.sit(frame_)
		part(frame_,Vector3(0,-.279,-.044),2.18,.287,1.23,Color("968978"),"stone")
	t.many(t.shape(bank.seat),bank.seats,[],207)
	for index in data.crossings.size():crossing(data.crossings[index],index==1)
	shore()
	dead_trees()
	curbs()
	timber_bins(data.seats.slice(-3))
	garland()

func girder(f:Transform3D,a:Vector3,b:Vector3,wide:float,depth:float,col:Color,mat:="enamel") -> void:
	# All rail segments lie in the same vertical plane. Keep rectangular
	# section and square joints even on the raking upper chord.
	var tr:=f.translated_local((a+b)*.5)
	var axis:=a.direction_to(b)
	tr.basis=tr.basis*Basis(R,axis.cross(R),axis)
	part(tr,-U*depth*.5,wide,depth,a.distance_to(b)+.006,col,mat)

func crossing(spec:Array,main:bool) -> void:
	var len_:float=spec[4]
	var width:float=spec[5]
	var f:=Transform3D(Basis(U,atan2(spec[2],spec[3])),Vector3(spec[0],spec[6],spec[1]))
	var half:=len_*.5
	var side:=width*.5
	# Asphalt approach -> expansion joint -> continuous walkway.
	part(f,-U*.245,width+.21,.196,len_,Color("858781"),"stone")
	part(f,-U*.053,width-.032,.053,len_,TREAD,"park_asphalt")
	t.add_deck(f,width+.18,len_+.202,f.origin.y)
	for sign_ in [-1,1]:
		var p:=f.translated_local(B*(half-.237)*sign_)
		part(p,-U*2.7,width+.405,2.273,.788,Color("88847a"),"stone")
		part(p,-U*.523,width+.351,.274,.83,Color("a7a799"),"stone")
		part(p,Vector3(0,-.081,.202*sign_),width+.01,.086,.061,STEEL,"steel")
		part(p,Vector3(0,-.088,.246*sign_),width+.123,.091,.024,DARK,"paint")
		part(f,Vector3(1.452*sign_,-.582,0),.143,.357,len_-.477,GIRDER,"enamel")
		part(f,Vector3(1.452*sign_,-.639,0),.273,.063,len_-.477,STEEL,"steel")
		# The asphalt is feathered up to the deck instead of ending in a lip.
		var lip:float=half*sign_
		var run_:=[f*Vector3(-side*sign_,-.001,lip),f*Vector3(side*sign_,-.001,lip),f*Vector3(side*sign_,-.062,lip+1.31*sign_),f*Vector3(-side*sign_,-.062,lip+1.31*sign_)]
		t.quad("park_asphalt",run_[3],run_[2],run_[1],run_[0],TREAD,Rect2(0,0,width,1.31))
		for mirror in [-1,1]:
			var wing:=p.translated_local(Vector3(mirror*(side+.296),-.062,sign_*.228)).rotated_local(U,sign_*mirror*.495)
			part(wing,Vector3(0,-1.785,sign_*.817),.213,1.751,1.816,STONE,"stone")
	for i in 12:
		var z:=lerpf(-half+.623,half-.623,i/11.)
		part(f,Vector3(0,-.602,z),width+.11,.364,.099,GIRDER,"enamel")
		part(f,Vector3(0,-.644,z),width+.13,.053,.147,STEEL,"steel")
	# The large span has five Warren bays, four horizontal rails and sloping ends.
	# The smaller crossing uses a lower handrail to keep the view of the pond.
	var count:=5 if main else 6
	var bay:=len_/count
	var height:=1.726 if main else 1.134
	var gauge:=.088 if main else .071
	for s in [-1,1]:
		var tr:=f.translated_local(R*s*side)
		t.rail(Town.v2(tr.origin-tr.basis.z*half),Town.v2(tr.origin+tr.basis.z*half))
		part(tr,-U*.308,.162,.379,len_+.066,STEEL,"enamel")
		part(tr,U*.069,.17,.036,len_+.062,ALLOY,"steel")
		for j in 4:
			var y:=.234+j*.168
			rod(tr*Vector3(-.052*s,y,-half),tr*Vector3(-.052*s,y,half),.013,JOINT,"steel",7)
		for j in count+1:
			var z:=j*bay-half
			var h:=height*(.51 if main and j in [0,count] else 1.)
			part(tr,Vector3(0,.067,z),gauge,h-.044,gauge,ALLOY,"enamel")
			part(tr,Vector3(0,.104,z),gauge+.028,.211,.218,JOINT,"steel")
			for k in [-1,1]:
				var bolt:=tr*Vector3(s*(gauge*.5+.013),.163,z+k*.072)
				rod(bolt-tr.basis.x*s*.039,bolt+tr.basis.x*s*.027,.021,ALLOY,"enamel",6)
			if j==count:continue
			var next:=height*(.51 if main and j==count-1 else 1.)
			girder(tr,Vector3(0,h,z),Vector3(0,next,z+bay),gauge+.006,gauge,ALLOY,"steel")
			var middle:=height-.04
			if main and (j==0 or j+1==count):middle=height*.741
			for corner in [z,z+bay]:
				girder(tr,Vector3(0,.113,corner),Vector3(0,middle,z+bay*.5),gauge-.006,gauge,ALLOY)
			var q:=tr.translated_local(Vector3(-.075*s,1.011,z+bay*.5))
			part(q,-U*.028,.064,.046,bay+.004,ALLOY,"steel")
			if main and (j==0 or j==count-1):
				var z0:=z if j==0 else z+bay
				part(tr,Vector3(-.075*s,.719,z0),.052,.295,.046,ALLOY,"steel")
	# Under the arch the yellow riprap gives way to dark battered supports.
	for s in [-1,1]:
		var post:=f.translated_local(Vector3(0,0,s*len_*.31))
		part(post,Vector3(0,-.796,0),width+.156,.187,.219,GIRDER,"enamel")
		for x in [-1.47,-.511,.511,1.47]:
			rod(post*Vector3(x,-3.22,0),post*Vector3(x,-.68,0),.107,GIRDER,"steel",9)
	if main:
		for s in [-1,1]:
			var a:=f*Vector3(s*side,0,-half+bay)
			rod(a+U*1.53,a+U*2.51,.018,ALLOY,"steel")
			rod(a+U*2.45,a+U*2.45+.19*f.basis.z,.015,ALLOY,"steel")
		part(f,Vector3(-side,.526,.104),.075,.787,.644,Color("a5adb3"),"enamel")

func rock_mesh() -> void:
	# Staggered broken faces of the light crushed limestone.
	var row:=PackedVector3Array()
	var n:=7
	for k in 4:
		var next:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*i/n
			var r:=float([.49,1.,.865,.414][k])*rng.randf_range(.837,1.263)
			var p:=Vector3(cos(a)*r,-.56+.346*k+rng.randf_range(-.131,.181),sin(a)*r*.806)
			if i==n:p=next[0]
			next.append(p)
			if i and k:t.quad("stone",row[i],row[i-1],next[i-1],p,Color.WHITE,Rect2(.78*i,k*.36,.78,.36))
		row=next
	for i in range(1,n-1):t.quad("stone",row[0],row[i+1],row[i],row[i],Color.WHITE,Rect2(0,0,.4,.3))

func shore() -> void:
	var colors:=[]
	var stones:=[]
	var herbs:=[]
	var lake:Dictionary=t.d.water[1]
	var h:float=lake.y
	for i in lake.poly.size()-1:
		var p:Array=lake.poly[i]
		var q:Array=lake.poly[i+1]
		var a:=Vector2(p[0],p[1])
		var b:=Vector2(q[0],q[1])
		if minf(a.x,b.x)>330.:continue
		var length_:=a.distance_to(b)
		var shore_side:=(b-a).normalized().orthogonal()
		for k in ceili(length_*32.):
			var distance_:float=pow(rng.randf(),1.42)*5.493-.413
			var v:=a.lerp(b,rng.randf())+shore_side*distance_
			var pt:=t.gy(v.x,v.y)
			if pt.y<h-.39 or pt.y>h+2.06 or t.world.on(v.x,v.y).g>.19:continue
			if v.x>321. and rng.randf()<.91:continue
			if v.x>304. and distance_>.16 and rng.randf()<.398:continue
			var orient:=Basis.from_euler(Vector3(rng.randfn()*.215,rng.randf()*TAU,rng.randfn()*.21))
			var radius:=rng.randf_range(.066,.296)
			if rng.randf()<.104:radius*=1.53
			var scale_:=Vector3(1,rng.randf_range(.51,.89),rng.randf_range(.82,1.264))*radius
			stones.append(Transform3D(orient.scaled_local(scale_),pt-U*radius*.091))
			var c:=Color("e6c696").lerp(Color("695f52"),rng.randf()*.74)
			colors.append(c.darkened(.235 if pt.y<h+.1 else 0.))
			if distance_>.362 and rng.randf()<.094:
				herbs.append(Transform3D(orient.scaled_local(Vector3.ONE*rng.randf_range(.27,.631)),pt))
	# Shoreline pebbles and the rocky bed of the wooded cut.
	for i in 884:
		var x:=rng.randf_range(239.,281.)
		var z:=lerpf(-127.,-146.,(x-239.)/42.)+rng.randfn()*2.51
		var p:=t.gy(x,z)
		var level:float=lerpf(t.d.water[7].y,h,clampf((x-251.)/30.,0,1))
		if p.y<level-.36 or p.y>level+1.23 or t.world.on(x,z).g>.15:continue
		var scale_:=rng.randf_range(.113,.436)
		var orient:=Basis.from_euler(Vector3(rng.randfn()*.228,rng.randf()*TAU,rng.randfn()*.612))
		stones.append(Transform3D(orient.scaled_local(Vector3.ONE*scale_),p))
		colors.append(Color("977f65").lerp(Color("676454"),rng.randf()))
		if p.y>level+.08 and rng.randf()<.354:herbs.append(Transform3D(orient.scaled_local(Vector3.ONE*.631),p))
	var small:Dictionary=t.d.water[7]
	for i in small.poly.size()-1:
		var a:=Vector2(small.poly[i][0],small.poly[i][1])
		var b:=Vector2(small.poly[i+1][0],small.poly[i+1][1])
		var rough:=a.y>-112 or a.x<198 or a.x>238
		for j in (20 if rough else 6):
			var v:=a.lerp(b,rng.randf())+(b-a).normalized().orthogonal()*rng.randf_range(-.423,1.723)
			var p:=t.gy(v.x,v.y)
			if p.y<small.y-.18 or p.y>small.y+.497:continue
			var y:=rng.randf_range(.29,.782) if rough else rng.randf_range(.164,.46)
			if v.x>240:y*=.62
			var tr:=Basis(U,rng.randf()*TAU).scaled_local(Vector3.ONE*y)
			# Ducks are fed here: the clay at the east end has no rushes.
			if v.x>240. and v.y>-124.:continue
			if rng.randf()>.214:herbs.append(Transform3D(tr,p-U*.066))
			else:
				stones.append(Transform3D(tr.scaled_local(Vector3(.314,.25,.273)),p))
				colors.append(Color("877a60").lerp(Color("534338"),rng.randf()))
	var rock:=t.shape(rock_mesh)
	t.many(rock,stones,colors,163)
	var edge:=preload("res://game/mekhebbet.gd").new(t)
	t.many(t.shape(edge.rushes),herbs,[],109,false)


func broken_stem(root:Vector3,height:float,radius:float,tilt:Vector3) -> void:
	var start:=t.world.ground(root.x,root.z)-root.y-.251
	var tr:=Transform3D(Basis(U,rng.randf()*TAU),root)
	var slices:=[start,-.213,.017,height*.312,height*.64,height]
	var previous:=PackedVector3Array()
	var n:=15
	for j in slices.size():
		var ring_:=PackedVector3Array()
		for i in n+1:
			var a:=i*TAU/n
			var y:float=slices[j]
			var k:=clampf(y/height,0.,1.)
			var splinter:=rng.randf_range(-.148,.225)*radius if j==5 else 0.
			var bulge:=.906+.145*sin(5.*a+.46*k)+.088*sin(9.*a-1.6*k)
			var r:=radius*bulge*(1.12-.266*k)
			var p:=tr*Vector3(r*cos(a),y+splinter,r*sin(a))+tilt*k
			if i==n:p=ring_[0]
			ring_.append(p)
			if i and j:
				var dry:=TIMBER.lerp(LIGHT,rng.randf()*.47)
				var col:=WET if j<3 else WET.lerp(dry,(k+.504)*.731)
				t.quad("deadwood",previous[i],previous[i-1],ring_[i-1],p,col,Rect2(a*r,y,r*TAU/n,y-float(slices[j-1])))
		previous=ring_
	var tip:=root+U*(height-.071)+tilt
	for i in n:
		t.quad("end_grain",previous[i+1],previous[i],tip,tip,TIMBER,Rect2(i*.036,0,.043,radius))
	for i in 7:
		var v:=tr.basis.rotated(U,TAU*i/7).x*radius
		var point:=root+v*.49+U*minf(height*.65,radius)
		var end:=root+v*rng.randf_range(1.38,1.97)-U*.142
		rod(point,end,radius*.48,WET,"deadwood",7,radius*.15)
	obstacle(root,radius*.927,9)

func dead_trees() -> void:
	# Sawn trunks staggered across the brown, shallower pond.
	var y:float=t.d.water[7].y
	var stumps:=[
		[201.4,-121.4,.51,.486],[202.16,-121.31,.62,.319],[214.09,-117.06,.94,.284],
		[217.82,-119.91,.87,.297],[222.83,-112.86,.24,.315],[225.77,-122.58,.79,.291],
		[211.95,-109.51,.112,.245],[233.16,-118.65,.18,.282],[209.4,-115.67,.17,.22],
		[194.48,-125.07,.444,.586],[191.76,-111.93,.36,.33]]
	for spec in stumps:
		var root:=Vector3(spec[0],y,spec[1])
		broken_stem(root,spec[2],spec[3],Vector3(rng.randfn()*.056,0,rng.randfn()*.06))
	# Fallen branches arch above the water surface. Bark becomes darker
	# below the wet line and pale on the snapped ends.
	for spec in [[218.3,-113.43,.57,4.87],[223.38,-124.47,-.321,3.54],
			[190.47,-116.24,.586,7.31],[185.4,-119.23,-.243,8.48],[213.52,-122.49,.848,3.04]]:
		var root:=Vector3(spec[0],y-.131,spec[1])
		var axis:=Basis(U,spec[2]).x
		var next:=root
		for i in 5:
			var d:float=(i+1)*.2
			var p:Vector3=root+axis*spec[3]*d+U*(sin(d*PI)*.174+rng.randf_range(.032,.127))
			rod(next,p,.094-.014*i,WET.lightened(.11*i),"deadwood",8,.081-.014*i)
			if i==2 or i==3:
				var branch:=(axis+axis.cross(U)*(1 if i==3 else -1)+U*.527)*rng.randf_range(.571,1.27)
				rod(next,next+branch,.047,Color("897969"),"deadwood",7,.021)
				rod(next+branch,next+branch+axis*.271+U*.42,.023,LIGHT,"deadwood",6,.007)
			next=p
	# Two rising pairs at the head of the pond. Exposed roots and the
	# narrow remnants of bare branches stand out against the foliage.
	for spec in [[188.77,-116.23,.7,.451],[191.72,-109.22,1.1,.285],[191.28,-110.04,-.73,.207],
			[196.61,-108.53,-1.23,.338],[189.87,-124.41,-.49,.242]]:
		var radius:float=spec[3]
		var root:=Vector3(spec[0],y,spec[1])
		var lean:=Vector3(spec[2],0,rng.randf_range(-1.,1.))
		broken_stem(root,.47,radius*1.26,lean*.037)
		var prev:=root
		for i in 7:
			var k:float=(i+1)/7.
			var p:=root+lean*k+U*15.46*k+R*rng.randf_range(-.314,.314)
			var r:=radius*(1.-k*.927)
			rod(prev,p,r+radius*.15,Color("645a50"),"deadwood",9,r)
			if i>1 or rng.randf()>.661:
				var arm:=Basis(U,rng.randf()*TAU).x
				var joint:=prev+arm*rng.randf_range(.578,2.087)+U*rng.randf_range(.72,2.26)
				rod(prev,joint,r*.64,TIMBER,"deadwood",8,r*.26)
				for s in [-1,1]:
					var tip:Vector3=joint+arm*.808+arm.cross(U)*s*.766+U*rng.randf_range(.334,2.36)
					rod(joint,tip,r*.304,TIMBER,"deadwood",6,.022)
					rod(tip,tip+U*.655+arm*.241,.023,Color("645e50"),"deadwood",5,.007)
			prev=p

func curbs() -> void:
	# Borders are sampled from the outline of the entire path network.
	for row:Array in t.d.park.curbs:
		for j in row.size()-1:
			var a:=Vector2(row[j][0],row[j][1])
			var b:=Vector2(row[j+1][0],row[j+1][1])
			if a.distance_squared_to(b)<.00025:continue
			var p:=t.gy(a.x,a.y)
			var q:=t.gy(b.x,b.y)
			var z:=p.direction_to(q)
			var x:=U.cross(z).normalized()
			var tr:=Transform3D(Basis(x,z.cross(x),z),(p+q)*.5)
			part(tr,-U*.167,.108,.205,p.distance_to(q)-.004,STONE.darkened(rng.randf()*.22),"stone")

func litter_bin()->void:
	# Dark box with timber slats, beside the seats of the painted wall.
	var f:=Transform3D.IDENTITY
	part(f,-U*.06,.36,.11,.34,DARK,"enamel")
	part(f,U*.05,.347,.633,.323,DARK,"enamel")
	for s:float in [-1.,1.]:
		for i in 7:
			part(f,Vector3(0,.069+i*.089,.176*s),.401,.069,.026,WOOD.darkened(.2),"larch")
			part(f,Vector3(.187*s,.069+i*.089,0),.026,.069,.337,WOOD.darkened(.24),"larch")

func timber_bins(seats:Array)->void:
	var rows:=[]
	for i in seats.size():
		var seat:Dictionary=seats[i]
		var side:=Vector2(seat.dz,-seat.dx)*(1.63 if i==0 else -1.63)
		var f:=Transform3D(Basis(U,atan2(seat.dx,seat.dz)),t.gy(seat.x+side.x,seat.z+side.y))
		rows.append(f)
		rect(f,.42,.39)
	t.many(t.shape(litter_bin),rows,[],74,false)

func garland()->void:
	# Strings of small lamps across the walk past the lodge, photographed on
	# 31 October 2025 from the fork. Posts and sag are estimated.
	var feet:=[Vector2(232.4,-214.9),Vector2(228.7,-221.7),Vector2(223.9,-216.4),Vector2(219.1,-223.1)]
	var tips:=[]
	for v:Vector2 in feet:
		var p:=t.gy(v.x,v.y)
		rod(p-U*.3,p+U*4.07,.044,DARK,"enamel",9,.036)
		obstacle(p,.08,6)
		tips.append(p+U*4.02)
	for i in 3:
		var a:Vector3=tips[i]
		var b:Vector3=tips[i+1]
		var previous:=a
		for j in range(1,17):
			var k:=j/16.
			var p:=a.lerp(b,k)-U*2.6*k*(1.-k)
			rod(previous,p,.007,DARK,"enamel",4)
			if j<16:ball(p-U*.052,Vector3(.034,.045,.034),[Color("ffd9a2"),Color("fff1d8"),Color("ffb3a8")][j%3],"led",7)
			previous=p
