extends "res://game/civic.gd"
## Park of Love. Centreline of the long walk through the stream valley is
## slightly west of north. Its zero point is the centre of the north bridge.
const WALNUT:=Color("996344")
const RUSSET:=Color("a64c38")
const TAN:=Color("c39777")
const LIGHT:=Color("f1e5c4")
const BARK:=Color("614532")
const CHERRY:=Color("843625")
const WATER:=-24.946
const BROOK:=Vector3(1042.811,-23.601,-53.56)
const ROT:=.267
var walk:=Transform3D(Basis(U,ROT),BROOK)
var lights:=[]
var shrubs:=[]
var bins:=[]
var rng:=RandomNumberGenerator.new()

func build() -> void:
	rng.seed=45102
	bridge(walk,4.603,.475)
	for row in [[954.5,-23.34,20.8,.84],[1008.,-23.601,-41.,1.107],[930.,-23.296,48.,.755]]:
		bridge(Transform3D(Basis(U,row[3]),Vector3(row[0],row[1],row[2])),2.982,.282)
	steps()
	play()
	switchbacks()
	ak_bars()
	stone_marker()
	brook()
	heading()
	garden()
	t.many(t.hedge,shrubs,[],268.)
	t.many(t.shape(lantern),lights,[],370.)
	t.many(t.shape(bin_mesh),bins,[],172.)

func ground(f:Transform3D,x:float,z:float,yaw:=.0) -> Transform3D:
	var q:=f*Vector3(x,0,z)
	return Transform3D(f.basis*Basis(U,yaw),t.gy(q.x,q.z))

func girder(a:Vector3,b:Vector3,w:float,h:float,col:Color,mat:="post") -> void:
	var axis:=a.direction_to(b)
	var x:=U.cross(axis).normalized()
	var y:=axis.cross(x)
	var tr:=Transform3D(Basis(x,y,axis),a.lerp(b,.5)-y*(h*.5))
	part(tr,Vector3.ZERO,w,h,a.distance_to(b)+.011,col,mat)

func fence(a:Vector3,b:Vector3,step:float,closely:=false) -> void:
	var n:=ceili(a.distance_to(b)/step)
	for j in n+1:
		var q:=a.lerp(b,float(j)/n)
		rod(q-U*.149,q+U*1.029,.038 if closely else .044,TAN,"enamel",6)
	if closely:
		var k:=ceili(a.distance_to(b)/.139)
		for j in range(1,k):
			var q:=a.lerp(b,float(j)/k)
			rod(q+U*.086,q+U*.993,.013,TAN,"enamel",5)
	else:
		for j in 3:
			var rise:=U*(.34+.204*j)
			rod(a+rise,b+rise,.019,CHERRY,"enamel",7)
	girder(a+U*.081,b+U*.081,.059,.072,TAN,"enamel")
	girder(a+U*1.044,b+U*1.044,.112,.094,RUSSET,"wood")
	t.rail(Town.v2(a),Town.v2(b))

func bridge(f:Transform3D,width:float,rise:float) -> void:
	var sections:=8
	var segment:=14.4/sections
	for s in [-1,1]:
		var pier:=f.translated_local(B*6.891*s)
		part(pier,-U*1.978,width+.531,1.93,.878,MARBLE,"stone")
	for j in sections:
		var z:=j*segment-7.2
		var h1:=.062+rise*(1.-pow(z/7.2,2))
		var h2:=.062+rise*(1.-pow((z+segment)/7.2,2))
		var mid:=f*Vector3(0,h1,z)
		var dest:=f*Vector3(0,h2,z+segment)
		var side:=f.basis.x*(width*.5-.04)
		var step:=mid.direction_to(dest)
		var tr:=Transform3D(Basis(f.basis.x,step.cross(f.basis.x),step),mid.lerp(dest,.5))
		var y:=tr.origin.y
		var stretch:=mid.distance_to(dest)
		var fill:=Color("e4cfae") if width>4. else WALNUT
		part(tr,-U*.245,width,.216,stretch+.017,BARK,"wood")
		for i in 12:
			var face:=Vector3(0,-.071,(i-5.5)*stretch/12.)
			part(tr,face,width+.042,.071,stretch/12.-.005,fill.darkened(rng.randf_range(.0,.107)),
					"stone" if width>4. else "wood")
		t.add_deck(Transform3D(f.basis,tr.origin),width+.07,segment+.108,y)
		for s in [-1,1]:
			var rail:Vector3=side*s
			girder(mid+rail-U*.143,dest+rail-U*.143,.186,.33,BARK)
			fence(mid+rail,dest+rail,1.27,true)
	for j in [-1,1]:
		var q:=f.translated_local(B*7.287*j)
		part(q,Vector3(0,.019,0),width,.043,.514,Color("dca947"),"stone")
		t.add_deck(q,width,.516,q.origin.y+.062)
		if width>4.:
			for s in [-1,1]:
				var end:=q.translated_local(R*s*2.35)
				part(end,-U*.41,.273,1.616,.285,LIGHT,"paint")
				part(end,U*1.188,.286,.041,.301,CHALK,"lamp")

func steps() -> void:
	var f:=walk
	# Two flights of twelve with a landing at the turn. The walkable
	# surfaces cover the nosings, including the first and last riser.
	for flight in 2:
		var z:float=-28.78-flight*10.057
		var h:float=-.036+flight*1.9835
		for i in 12:
			var a:=f.translated_local(Vector3(0,h+(i+1)*1.9835/12.,z-(i+.5)*.732))
			part(a,-U*.515,4.45,.491,.746,Color("b3927a"),"stone")
			part(a,-U*.046,4.48,.054,.746,LIGHT,"stone")
			part(a,Vector3(0,.004,.293),4.47,.014,.059,TAN,"enamel")
			t.add_deck(a,4.478,.757,a.origin.y+.012)
		var landing:=f.translated_local(Vector3(0,h+1.9835,z-9.418))
		part(landing,-U*.788,4.48,.812,1.301,LIGHT,"stone")
		t.add_deck(landing,4.48,1.303,landing.origin.y+.024)
		for s in [-1,1]:
			var a:=f*Vector3(s*2.219,h+.165,z)
			var b:=f*Vector3(s*2.219,h+1.998,z-8.785)
			var c:=b-f.basis.z*1.268
			girder(a-U*.135,b-U*.135,.297,.568,WALNUT,"wood")
			girder(b-U*.135,c-U*.135,.297,.583,WALNUT,"wood")
			fence(a,b,1.377)
			if not (flight==1 and s==1):fence(b,c,1.377)

func switchbacks() -> void:
	# Four traverses inclined by just over two percent. At each end, a level
	# landing goes round the end of the rail into the following traverse.
	for i in 4:
		var left:float=2.24 if i==0 or i==3 else 3.136
		var right:=45.63
		var height:float=-.037+.99175*i
		var z:float=-28.78-i*6.70667
		var a:=walk*Vector3(left,height+.99175*(i%2),z)
		var b:=walk*Vector3(right,height+.99175*(1-i%2),z)
		var ax:=a.direction_to(b)
		var n:=walk.basis.z
		var basis:=Basis(ax,n.cross(ax),n)
		var tr:=Transform3D(basis,a.lerp(b,.5))
		var size:=a.distance_to(b)
		part(tr,-U*.316,size+.034,.271,2.786,BARK,"wood")
		part(tr,-U*.051,size+.032,.068,2.862,TAN,"planks")
		for j in 22:
			var m:=a.lerp(b,(j+.5)/22.)
			t.add_deck(Transform3D(walk.basis,m),size/22.+.13,2.874,m.y+.023)
		for s in [-1,1]:
			var w:Vector3=n*s*1.37
			var start:=a+w
			var finish:=b+w
			if (i==1 and s<0) or (i==2 and s>0):start+=walk.basis.x*2.813
			if (i==0 and s<0) or (i==1 and s>0) or (i==2 and s<0) or (i==3 and s>0):
				finish-=walk.basis.x*2.765
			fence(start,finish,1.768)
			for j in 16:
				var p:=a.lerp(b,float(j)/15.)+w
				rod(p-U*1.84,p,.074,BARK,"enamel",7)
		if i<3:
			var sign_:=1. if i%2==0 else -1.
			var turn:Vector3=(b if i%2==0 else a)-walk.basis.x*(1.384*sign_)
			var other:=turn-n*6.70667
			var s:=Transform3D(walk.basis,turn.lerp(other,.5))
			part(s,-U*.261,2.887,.277,3.994,WALNUT,"planks")
			t.add_deck(s,2.898,4.022,s.origin.y+.016)
			var outer:=walk.basis.x*1.384*sign_
			fence(turn+outer,other+outer,1.707)
			fence(turn-outer-n*1.37,other-outer+n*1.37,1.427)

func ak_bars() -> void:
	var f:=Transform3D(Basis(U,-.219),Vector3(1027.13,-23.51,-5.684))
	obstacle(f.origin,.947)
	monolith(f,[[-.223,.43,-.191],[.007,.565,-.191],[.28,.616,-.13],
		[.838,.713,-.058],[1.224,.816,.011],[1.584,.938,.083],[1.899,.981,.095],[2.116,1.018,.081],
		[2.322,.956,.066],[2.658,1.048,.052],[2.902,1.023,.027],[3.126,.925,.015],[3.19,.806,.0]],Color("d4c7b1"),.844,rng.randi_range(17,22047))
	casting("leopard",f.translated_local(Vector3(.041,3.179,0)),1.099,Color("f7f5ea"),.038,.55)
	for j in 3:
		var x:=f.rotated_local(U,j*TAU/3.).translated_local(B*1.656)
		rod(x.origin-U*.049,x.origin+U*.084,.159,DARK,"steel",14)
		rod(x.origin+U*.084,x.origin+U*.098,.116,LIGHT,"lamp",14)
		t.small_lamp(x.origin+U*1.93,.486)
	for j in 2:
		var b:=f.rotated_local(U,j*PI+.17)
		for k in range(-9,10):
			var a:=k*.071
			var m:=ground(b,sin(a)*14.154,cos(a)*14.154)
			if absf(m.origin.x-1027.4)<2.78 or m.origin.distance_to(Vector3(1036.31,-23.51,4.93))<2.1:continue
			shrubs.append(m.rotated_local(U,k*.257).scaled_local(Vector3(.969,.591,1.018)))

func stone_marker() -> void:
	var f:=Transform3D(Basis(U,.146),t.gy(1009.35,-19.75))
	rod(f.origin-U*.37,f.origin+U*.095,2.073,CHALK,"stone",42)
	t.add_disc(f.origin+U*.097,2.079)
	monolith(f,[[-.28,1.22,.087],[.383,1.276,.057],[.719,1.199,.035],[1.139,1.082,.0],
			[1.555,.936,-.069],[1.772,.763,-.126],[1.975,.554,-.095],[2.176,.254,-.061],
			[2.25,.04,-.128]],Color("c5a06f"),.578,rng.randi_range(17,22047))
	obstacle(f.origin,1.188)
	var plaque:=f.translated_local(Vector3(-.119,1.155,.592))
	part(plaque,-B*.329,1.003,.653,.521,Color("503c29"),"stone")
	part(plaque,B*.111,1.028,.642,.074,DARK,"enamel")
	for i in [-1,1]:
		for j in [-1,1]:
			ball(plaque*Vector3(i*.464,.326+j*.274,.19),Vector3.ONE*.021,MARBLE,"steel",8)
	for s in [["САДРИЕВ",.372,.804,.122],["Исмагил Аюпович",.225,.856,.076]]:
		letters(s[0],plaque.translated_local(Vector3(0,s[1],.196)),s[2],s[3],MARBLE,.007)
	for j in 128:
		var az:=TAU*j/128.
		var r:=rng.randf_range(1.238,1.945)
		ball(f*Vector3(cos(az)*r,.101,sin(az)*r),Vector3(.111,.04,.098),CHALK.darkened(rng.randf_range(.0,.197)),"stone",6)
	t.small_lamp(plaque*Vector3(0,-.153,1.558),.349)

func lantern() -> void:
	var f:=Transform3D.IDENTITY
	part(f,-U*.321,.109,4.48,.11,Color("ad876d"),"post")
	part(f,U*.038,.17,.284,.164,BARK,"enamel")
	var arm:=f.translated_local(U*4.078).rotated_local(B,.201)
	part(arm,R*.328,.926,.096,.127,WALNUT,"post")
	part(arm,Vector3(.657,-.059,0),.399,.062,.374,BARK,"enamel")
	part(arm,Vector3(.657,-.115,0),.324,.058,.277,CHALK,"lamp")
	girder(U*3.794,arm*Vector3(.423,0,0),.058,.06,TAN)

func bin_mesh() -> void:
	var a:=Transform3D.IDENTITY
	part(a,-U*.126,.441,.825,.44,CHALK,"stone")
	part(a,U*.693,.371,.008,.37,DARK,"enamel")
	for i in 4:
		var c:=a.rotated_local(U,PI*.5*i)
		part(c,Vector3(0,.69,.191),.44,.05,.058,LIGHT,"stone")
		part(c,Vector3(0,.581,.219),.441,.012,.009,TAN,"steel")

func bench(f:Transform3D) -> void:
	t.d.benches.append(dict_seat(f))
	var bin_:=ground(f,1.491,0.)
	bins.append(bin_)
	obstacle(bin_.origin,.243,8)

func dict_seat(f:Transform3D) -> Dictionary:
	return {"name":"","x":f.origin.x,"z":f.origin.z,"dx":f.basis.z.x,"dz":f.basis.z.z,"view":0}

func lamp(f:Transform3D) -> void:
	lights.append(f)
	obstacle(f.origin,.109,8)
	t.lamp_pos.append(f*Vector3(.657,4.092,0))

func garden() -> void:
	bench(Transform3D(Basis(U,2.407),t.gy(1017.645,4.06)))
	for x in [-1,1]:
		lamp(ground(walk,2.61*x,-12.1,PI if x>0 else 0.))
		lamp(ground(walk,2.63*x,-26.18,PI if x>0 else 0.))
		bench(ground(walk,2.493*x,-16.856,-PI*.5*x))
		bench(ground(walk,2.493*x,-23.28,-PI*.5*x))
	for z in [-32,14,32,49,66]:
		var f:=Transform3D(Basis.IDENTITY,t.gy(1027.92,z))
		bench(ground(f,-2.974,1.33,PI*.5))
		lamp(ground(f,2.275,.452,PI))
	for i in 8:
		var a:=i*PI*.25+.392
		var b:=Transform3D(Basis(U,a),t.gy(1027.13,-5.684))
		lamp(ground(b,0,13.668,PI*.5))

func play() -> void:
	# A small, open court with paired timber frames. The climbing ropes
	# and the basket swing sit under separate, braced crossbars.
	var court:=Transform3D(Basis(U,ROT),Vector3(1049.8,-23.638,-75.12))
	var sand:=Color("d4b68f")
	var brown:=Color("84604a")
	for i in 4:
		var s:=court.rotated_local(U,i*PI*.5)
		var length_:=16.617 if i%2==0 else 12.22
		var deep:=6.083 if i%2==0 else 8.332
		for j in 17:
			var width:=length_/17.
			part(s,Vector3((j-8)*width,-.147,deep),width-.006,.188,.106,MARBLE,"stone")
	for i in 3:
		var p:Vector3=[Vector3(-3.597,0,-2.636),Vector3(3.564,0,-2.618),Vector3(.34,0,2.573)][i]
		var f:=court.translated_local(p).rotated_local(U,.299 if i==0 else (-.573 if i==1 else .131))
		var h:=2.75 if i!=1 else 2.134
		var width:=2.024 if i!=1 else 1.714
		rod(f*Vector3(-width-.36,h,0),f*Vector3(width+.36,h,0),.141,WALNUT,"wood",12)
		for s in [-1,1]:
			var end:=f.translated_local(R*s*width)
			for k in [-1,1]:
				var foot:=end*Vector3(s*.183,-.081,k*1.169)
				var join:=end*Vector3(-s*.087,h+.249,-k*.063)
				rod(foot,join,.117,sand,"post",12,.096)
				rod(foot,foot.lerp(join,.095),.128,brown,"enamel",10)
				obstacle(foot,.145,7)
			rod(end*Vector3(0,h,-.33),end*Vector3(0,h,.33),.042,DARK,"steel")
			rod(end*Vector3(.107*s,.824,.814),end*Vector3(.107*s,.824,-.814),.056,TAN,"post")
			rod(end*Vector3(-.69*s,h,0),end*Vector3(.061*s,1.774,.481),.057,sand,"post")
		if i==0:
			for s in [-1,1]:
				var seat:=f.translated_local(R*.864*s)
				part(seat,U*.473,.581,.072,.311,Color("3c423e"),"enamel")
				for k in [-1,1]:
					var anchor:=seat*Vector3(.359*k,h-.131,0)
					ring(anchor,seat.basis.x,.077,.022,DARK,"steel",12,5)
					rod(anchor,seat*Vector3(.256*k,.529,.093),.017,DARK,"steel",6)
					rod(anchor-U*.907,seat*Vector3(.256*k,.529,-.098),.016,DARK,"steel",6)
			t.rail(Town.v2(f.origin-f.basis.x*1.467),Town.v2(f.origin+f.basis.x*1.467))
		elif i==1:
			var a:=f*Vector3(-1.608,0,1.109)
			var b:=f*Vector3(1.608,0,1.109)
			var c:=f*Vector3(-1.592,h-.063,0)
			var d:=f*Vector3(1.592,h-.063,0)
			for j in 10:rod(a.lerp(b,j/9.),c.lerp(d,j/9.),.014,CHERRY,"enamel",5)
			for j in 7:rod(a.lerp(c,j/6.),b.lerp(d,j/6.),.017,TAN,"enamel",5)
			for j in 6:
				rod(f*Vector3(-1.748,j*.324,-1.12+j*.177),f*Vector3(1.748,j*.324,-1.12+j*.177),.041,RUSSET,"post")
			for s in [-1,1]:
				rod(f*Vector3(1.54*s,0,-1.12),f*Vector3(1.54*s,h,0),.061,WALNUT,"post")
			rect(f,width*2.15,2.061)
		else:
			var o:=f.origin+U*.636
			ring(o,U,.767,.062,brown,"enamel",24)
			for j in 19:
				var p1:=f.rotated_local(U,TAU*j/19.)
				rod(o-U*.22,p1*Vector3(.767,.636,0),.014,CHERRY,"enamel",6)
			for j in range(1,5):ring(o-U*(.225-j*.047),U,j*.157,.013,TAN,"enamel",22,5)
			for s in [-1,1]:
				for k in [-1,1]:
					rod(f*Vector3(1.124*s,h,0),f*Vector3(.563*s,.636,k*.517),.024,DARK,"enamel",7)
			obstacle(o,.807,14)
	# Free-standing birch balance beams along the outside edge.
	for j in 8:
		var f:=court.translated_local(Vector3(-5.65+1.559*j,0,5.119+.24*sin(j*1.402)))
		var y:=.162+.046*(j%3)
		rod(f.origin-U*.107,f.origin+U*y,.229,brown,"post",12)
		rod(f.origin+U*y,f.origin+U*(y+.017),.213,LIGHT,"wood",12)
		t.add_disc(f.origin+U*(y+.017),.231)
	for j in 2:lamp(ground(court,8.47,4.27-j*9.1,PI))

func rushes() -> void:
	for i in 23:
		var a:=2.39996*i
		var f:=Transform3D(Basis(U,a),Vector3(.157*sin(a),-.111,.157*cos(a)))
		var h:=rng.randf_range(.361,.876)
		var col:=Color("89914b").darkened(rng.randf_range(.0,.361))
		var w:=rng.randf_range(.016,.039)
		var outer:=rng.randf_range(.134,.445)
		var root:=f.origin
		var mid:=f*Vector3(0,h*.71,outer*.226)
		var tip:=f*Vector3(0,h,outer)
		var dx:=f.basis.x*w
		for dir in [-1.,1.]:
			var side:Vector3=dx*dir
			t.quad("paint",root-side,root+side,mid+side*.85,mid-side*.85,col,Rect2(0,0,.03,.45))
			t.quad("paint",mid-side*.85,mid+side*.85,tip,tip,col.lightened(.05),Rect2(0,0,.03,.27))
		if i%6==0:
			var stalk:=f*Vector3(0,h+.277,.093)
			rod(root,stalk,.011,col,"paint",5)
			rod(stalk-U*.178,stalk,.024,BARK,"paint",6)

func brook() -> void:
	# Follow the cut bank, omitting the space below the timber decks and
	# keeping tufts out of the walking line on the adjoining towpaths.
	var rows:=[]
	var stones:=[]
	var colors:=[]
	for surface in t.d.water:
		if not surface.get("stream",false) or surface.has("slope"):continue
		var shape:Array=surface.poly
		for j in range(1,shape.size()):
			var a:=Vector2(shape[j-1][0],shape[j-1][1])
			var b:=Vector2(shape[j][0],shape[j][1])
			var n:=ceili(a.distance_to(b)/.728)
			var lush:=rng.randf()>.422
			for i in n:
				var p:=a.lerp(b,(i+.16)/n)+Vector2.from_angle(rng.randf()*TAU)*.314
				var h:=t.world.ground(p.x,p.y)
				if h<WATER-.298 or h>WATER+.617 or t.lift(p.x,p.y)>.15:continue
				var f:=Transform3D(Basis(U,rng.randf()*TAU),Vector3(p.x,h,p.y))
				if lush and rng.randf()>.197:
					rows.append(f.scaled_local(Vector3.ONE*rng.randf_range(.672,1.412)))
				elif rng.randf()>.567:
					stones.append(f.scaled_local(Vector3(.337,.162,.227)*rng.randf_range(.551,1.537)))
					colors.append(Color("97775b").lerp(Color("909083"),rng.randf()))
	t.many(t.shape(rushes),rows,[],119.,false)
	var edge:=preload("res://game/banks.gd").new(t)
	t.many(t.shape(edge.rock),stones,colors,110.)

func heading() -> void:
	# An ornamental planting on the lawn. The inscription is mentioned by
	# local gardeners. The precise spacing is reconstructed at garden scale.
	var glyphs:={
		"Л":[7,5,5,5,5,5,5],"Е":[7,4,4,7,4,4,7],"Н":[5,5,5,7,5,5,5],
		"И":[17,17,19,21,25,17,17],"О":[7,5,5,5,5,5,7],"Г":[7,4,4,4,4,4,4],
		"Р":[7,5,5,7,4,4,4],"С":[7,4,4,4,4,4,7],"К":[17,18,20,24,20,18,17]}
	var origin:=Transform3D(Basis(U,-.047),t.gy(1052,21.92))
	var offset:=0
	for letter in "ЛЕНИНОГОРСК":
		var width:=5 if letter in ["И","К"] else 3
		var mask:Array=glyphs[letter]
		for row in 7:
			for j in width:
				if (int(mask[row]) & (1<<(width-j-1)))==0:continue
				var f:=ground(origin,(offset+j)*.794,row*.738)
				shrubs.append(f.rotated_local(U,j*.935).scaled_local(Vector3(.787,.489,.791)))
		offset+=width+1
	for item in [[1008.,-39.5],[974.,-44.3],[939.,-33.7],[919.,-14.47],[920.64,9.279],
				 [942.71,53.79],[966.23,49.05],[996.1,44.47],[1063.,34.16],[1093.7,1.411],
				 [1095.7,-23.707],[1112.,-54.56],[1124.,-56.055],[1125.,-12.113]]:
		var f:=Transform3D(Basis(U,atan2(1027.-item[0],-5.684-item[1])),t.gy(item[0],item[1]))
		if t.lift(item[0],item[1])>.1:continue
		bench(f)
		lamp(ground(f,-1.676,0.,.21))
