extends RefCounted
## Reusable props. Each tool, order or shelf is one indexed surface. A paper
## bag or a bucket is kept by its owner, so temporal AA sees a stable node.
const Parts=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const F:=Vector3.BACK
const LEAF:=Color("517546")
const CREAM:=Color("f7e5b3")
const HONEY:=Color("d68724")
const BRASS:=Color("c69c58")
var shelf:Node3D
var library:Dictionary={}
var shown:Dictionary={}
var frame:=0

func build(parent:Node3D)->void:
	shelf=Node3D.new()
	shelf.name="Market"
	parent.add_child(shelf)
	var p:=Parts.new()
	for i in 3:
		_apple(p,Vector3.ZERO,i)
		_save(p,"fruit"+str(i))
	_jar(p,Vector3.ZERO)
	_save(p,"honey")
	for side in 2:
		_table(p,side)
		_save(p,"table_a" if side==0 else "table_b")
	_bouquet(p,Vector3.ZERO,0)
	_save(p,"flowers")
	for i in 3:
		var at:=Vector3((i-1)*.408,.278,-.055)
		_bucket(p,at)
		_bouquet(p,at+U*(.566+.026*i)+R*(i-1)*.021+F*.053,i+1)
		_sprigs(p,at,i)
	_save(p,"buckets")
	_bag(p)
	_save(p,"bag")
	_apple(p,Vector3(.067,-.218,-.067),1)
	_save(p,"inside")
	_jar(p,Vector3(.079,-.221,-.067))
	_save(p,"lid")
	p.tube(-U*.136,U*.362,.0068,Color("f4d3a6"),.0,.625,8,.0057)
	_save(p,"cotton")
	_cloud(p)
	var fluff:=ShaderMaterial.new()
	fluff.shader=preload("res://game/sh/market_sugar.gdshader")
	_save(p,"sugar",fluff)
	_badge(p)
	_save(p,"badge")

func _save(p:Parts,key:String,material:Material=null)->void:
	var part:=p.node(shelf,key)
	library[key]=[part.mesh,material if material else part.material_override]
	part.free()

func place(owner:Dictionary,key:String,where:Transform3D)->void:
	var node:MeshInstance3D=owner.get(key)
	if not node:
		node=MeshInstance3D.new()
		node.name=key
		node.mesh=library[key][0]
		node.material_override=library[key][1]
		shelf.add_child(node)
		owner[key]=node
	node.transform=where
	if not node.visible:node.show()
	shown[node]=frame

func finish()->void:
	var remove:Array=[]
	for node:MeshInstance3D in shown:
		if shown[node]!=frame:
			node.hide()
			remove.append(node)
	for node in remove:shown.erase(node)
	frame+=1

func reset()->void:
	for node:MeshInstance3D in shown:node.hide()
	shown.clear()
	frame+=1

static func _apple(p:Parts,at:Vector3,index:int)->void:
	var color:Color=[Color("b02923"),Color("adc74c"),Color("e69935")][index]
	var ribs:=16
	var profile:=[Vector2(.0,-.038),Vector2(.019,-.046),Vector2(.033,-.041),
		Vector2(.049,-.016),Vector2(.054,.008),Vector2(.05,.027),Vector2(.034,.042),
		Vector2(.019,.046),Vector2(.009,.037),Vector2(.0,.032)]
	var start:=p.p.size()
	for j in profile.size():
		var delta:Vector2=profile[mini(j+1,profile.size()-1)]-profile[maxi(0,j-1)]
		for i in ribs:
			var angle:=TAU*i/ribs
			var axis:=R*cos(angle)+F*sin(angle)
			var n:Vector3=(axis*delta.y-U*delta.x).normalized()
			var radius:float=profile[j].x*(1.+.037*sin(5.*angle+.17*j))
			var skin:=color.lightened(.061*cos(3.*angle+.1*j)+.063*maxf(.0,n.y))
			p.append(at+axis*radius+U*profile[j].y,n,skin,Vector2(.371,.007))
			if j==0:continue
			var k:=start+j*ribs+i
			var end:=start+j*ribs+(i+1)%ribs
			p.face(k-ribs,k,end,end-ribs)
	p.tube(at+U*.03,at+Vector3(.007,.062,.0),.0037,Color("604732"),.0,.71,6,.0023)
	p.ellipsoid(at+Vector3(.018,.056,.005),Vector3(.018,.003,.008),LEAF,.0,.61,Basis(F,.44),7,4)

static func _table(p:Parts,side:int)->void:
	# Several varieties, in small batches. Keep the customer's jar within
	# reach on the near corner of the second display box.
	for col in 5:
		var row:=4-col if side==1 else col
		var h:=.77+.16+.05*(row%3)
		var center:=Vector3((col-2)*.49,h,.12)
		var syrup:Color=[Color("a65216"),Color("e59916"),Color("f8ce74"),Color("bc7725"),Color("d58917")][row]
		var count:=2+(row%3)
		for j in count:
			for i in 2:
				var pos:=center+Vector3((i-.5)*.144,.0,(j-1.6)*.141)
				if col==1 and i==1 and j>2:continue
				if col!=1 and j>=3:continue
				_shelf_jar(p,pos,syrup,.947+.187*sin(row*5.2))
		if row==0 or row==4:
			_shelf_jar(p,center+Vector3(.0,.0,.222),syrup,.74)
		elif col!=1:
			_jar(p,center+Vector3(.0,.078,.256))

static func _shelf_jar(p:Parts,at:Vector3,tint:Color,k:float)->void:
	p.tube(at,at+U*(.112*k),.048,tint,.065,.26,12,.052)
	p.tube(at+U*(.112*k),at+U*(.127*k),.052,tint.lightened(.13),.04,.218,12,.041,false)
	p.band(at+U*(.055*k),U,.052,.048*k,CREAM,.0,.67,12)
	p.band(at+U*(.136*k),U,.047,.021,BRASS,.677,.33,12)
	for side:int in [-1,1]:
		var label:=at+Vector3(.0,.057*k,.052*side)
		p.band(label,F,.017,.0021,tint.darkened(.137),.0,.62,6)
		p.band(label+F*(.002*side),F,.009,.002,HONEY,.0,.54,6)

static func _jar(p:Parts,at:Vector3)->void:
	# Amber body, double glass foot, cream paper label and crimped lid.
	var layers:=[[-.078,-.073,.041,.048,Color("89532c")],
		[-.073,-.064,.048,.052,Color("ecb957")],[-.064,.037,.052,.052,HONEY],
		[.037,.053,.052,.043,Color("eca542")],[.053,.06,.043,.043,Color("996327")]]
	for h:Array in layers:p.tube(at+U*h[0],at+U*h[1],h[2],h[4],.043,.18,14,h[3],false)
	p.band(at-U*.075,U,.044,.005,Color("985524"),.073,.21,14)
	p.band(at-U*.009,U,.0527,.056,CREAM,.0,.67,14)
	for side:float in [-1.,1.]:
		p.band(at+U*(-.009+side*.023),U,.0532,.003,Color("95713e"),.04,.47,14)
		var label:=at+Vector3(.0,-.009,.053*side)
		p.band(label,F,.018,.0024,Color("b36a31"),.0,.54,6)
		p.band(label+F*(.002*side),F,.014,.002,HONEY,.0,.42,6)
		for j:int in [-1,1]:
			p.ellipsoid(label+Vector3(.005*j,.004,.004*side),Vector3(.004,.006,.0017),CREAM,.0,.58,Basis(F,-j*.77),6,3)
		p.box(label+Vector3(.0,-.003,.004*side),Vector3(.014,.005,.003),Color("563b31"))
	p.band(at+U*.066,U,.0477,.021,BRASS,.761,.33,18)
	p.band(at+U*.076,U,.041,.004,Color("d7b373"),.651,.27,16)
	p.loop(at+U*.058,U,.0474,.0023,Color("805632"),.481,.38,16,5)
	for i in 12:
		var a:=TAU*i/12.
		p.box(at+Vector3(sin(a)*.0471,.066,cos(a)*.0471),Vector3(.008,.011,.003),Color("e2be77"),.57,.32,Basis(U,a))

static func _bucket(p:Parts,at:Vector3)->void:
	# Sill in shop_fittings.display sits 278 mm above the market landing.
	var metal:=Color("739391")
	p.tube(at,at+U*.465,.061,metal,.369,.436,16,.094,false)
	p.band(at+U*.444,U,.094,.004,Color("263738"),.107,.712,16)
	for h:float in [.018,.376,.465]:
		p.loop(at+U*h,U,.061+h*.071,.0046,Color("a3b3aa"),.631,.4,16,6)

static func _sprigs(p:Parts,at:Vector3,dye:int)->void:
	for i in 12:
		var az:=TAU*i/12.+.63*dye
		var axis:=(R*cos(az)+F*(sin(az)*.72))
		var low:=at+U*.431+axis*.055
		var tip:=at+axis*(.133+.027*sin(i+3.26))+U*(.615+.067*cos(az*3.))+F*.068
		var blade:=low.direction_to(tip)
		var rot:=Basis(Quaternion(U,blade))
		p.tube(low,tip,.0027,LEAF,.0,.751,5,.0017)
		var side:=1. if i%2 else -1.
		p.ellipsoid(tip-blade*.034,Vector3(.019,.065,.008),LEAF.lightened(.11*side),.0,.786,rot,6,4)
		if i%2:continue
		for j in 3:
			var bud:=tip+rot*Vector3(.009*sin(j*2.39),j*.013,.008*cos(j*2.39))
			p.ellipsoid(bud,Vector3(.008,.011,.008),CREAM,.0,.781,rot,6,3)

static func _bouquet(p:Parts,at:Vector3,dye:int)->void:
	var rose:Color=[Color("e36666"),Color("c54b65"),Color("d499ba"),Color("fbbe4a")][dye%4]
	var paper:Color=[Color("e9cfbb"),Color("b5b5c8"),Color("c2d5bf"),Color("d7bf98")][dye%4]
	# Alternating folds of florist's paper. A slanted open edge leaves the
	# stems visible from above, from either side of the bouquet.
	var rows:=[[-.11,.031],[.052,.023],[.129,.054],[.256,.139]]
	var start:=p.p.size()
	var sides:=24
	for j in rows.size():
		for i in sides:
			var a:=TAU*i/sides
			var n:=R*cos(a)+F*sin(a)
			var pleat:=.93 if i%2 else 1.048
			var dy:float=rows[j][0]
			if j==3:dy+=.032*cos(a-.3)+.019*sin(5.*a+.4)
			var q:Vector3=at+n*rows[j][1]*pleat+U*dy
			var nn:Vector3=(n-U*(.54 if j>1 else .0)).normalized()
			var c:=paper.darkened(.071*(i%2))
			p.append(q,nn,c,Vector2(.821,.0))
			p.append(q,-nn,c.darkened(.171),Vector2(.821,.0))
			if not j:continue
			var k:=start+(j*sides+i)*2
			var z:=start+(j*sides+(i+1)%sides)*2
			p.face(k-2*sides,k,z,z-2*sides)
			p.face(z-2*sides+1,z+1,k+1,k-2*sides+1)
	for i in 13:
		var angle:=2.39996*i+.711*dye
		var axis:=R*cos(angle)+F*sin(angle)
		var h:=.314+.024*cos(i*1.791+.412*dye)-.002*i
		var tip:=at+axis*(sqrt(i)*.034)+U*h
		var mid:=at+U*.074+axis*.011
		p.tube(at-U*(.248+.024*sin(angle))-axis*.018,mid,.0043,LEAF,.0,.683,6)
		p.tube(mid,tip,.004,Color("4b6443"),.0,.753,6)
		var dir:=mid.direction_to(tip)
		var base:=Basis(Quaternion(U,(dir+axis*.527).normalized()))
		p.ellipsoid(tip+axis*.005-U*.031,Vector3(.029,.069,.009),Color("496e49"),.0,.673,Basis(Quaternion(U,(axis*.64+U).normalized())),7,4)
		var tint:=rose.lightened(.086*cos(i*3.)) if i%3 else Color("fff3db")
		for petal in 6:
			var around:=base*Basis(U,angle+petal*TAU/6.)
			var point:=tip+around.z*.021
			p.ellipsoid(point,Vector3(.021,.009,.03),tint,.0,.734,around*Basis(R,-.627),7,4)
		p.ellipsoid(tip+base.y*.009,Vector3(.016,.017,.016),Color("e6ad3b") if i%3==0 else tint.darkened(.235),.0,.78,base,8,4)
	var ribbon:=Color("fff6df")
	p.band(at+U*.088,U,.04,.019,ribbon,.0,.836,14)
	for side:float in [-1.,1.]:
		var lace:=at+Vector3(0,.084,.04)
		p.curve([lace,lace+Vector3(.033*side,.026,.004),lace+Vector3(.053*side,.008,.013),lace+Vector3(.038*side,-.004,.012),lace],.0042,ribbon,.0,.798,6)
		p.curve([lace,lace+Vector3(.017*side,-.033,.013),lace+Vector3(.035*side,-.063,.008)],.004,ribbon,.0,.792,6)

static func _bag(p:Parts)->void:
	var kraft:=Color("c39360")
	var cord:=Color("805234")
	var outline:=[Vector2(-.024,-.139),Vector2(.029,-.134),Vector2(.067,-.113),Vector2(.114,-.136),
		Vector2(.159,-.137),Vector2(.159,.136),Vector2(.111,.134),Vector2(.067,.113),
		Vector2(.026,.134),Vector2(-.024,.138)]
	# A folded open top with a dark interior, card bottom and twisted handles.
	for i in outline.size():
		var a:Vector2=outline[i]
		var b:Vector2=outline[(i+1)%outline.size()]
		var edge:=(b-a).normalized()
		var n:=Vector3(edge.y,.0,-edge.x)
		var left:=Vector3(a.x,.0,a.y)
		var right:=Vector3(b.x,.0,b.y)
		var low:=Vector3(.067,-.383,.0)
		var points:=[left*.925+low-R*.062, right*.925+low-R*.062,
			right-U*(.143+.007*cos(i+1)),left-U*(.143+.007*cos(i))]
		for inside in 2:
			var start:=p.p.size()
			for j in 4:
				var at:Vector3=points[j if inside else 3-j]
				var color:=kraft.darkened((.274 if inside else .0)+.056*sin(i*3.)+.128*maxf(.0,-at.y))
				p.append(at,-n if inside else n,color,Vector2(.741,.0))
			p.face(start,start+1,start+2,start+3)
	p.box(Vector3(.066,-.381,.0),Vector3(.17,.005,.251),kraft.darkened(.22))
	for side in 2:
		var x:float=[-.021,.157][side]
		var high:float=[.0,-.071][side]
		var knot:=Color("6d4d37")
		for sign_:int in [-1,1]:
			p.band(Vector3(x,-.162,.075*sign_),R,.008,.008,knot,.27,.54,8)
		var line:=[]
		for j in 17:
			var a:=PI*j/16.
			var dy:float=sin(a)*(.161+high)
			line.append(Vector3(x+.0027*sin(3.*a),-.161+dy,-.076*cos(a)))
		p.curve(line,.0054,cord,.0,.821,7)
		var center:=Vector3(x+(.003 if side else -.006),-.257,.0)
		p.band(center,R,.061,.003,Color("895839"),.0,.73,16)
		p.band(center+R*(.002 if side else -.002),R,.052,.003,CREAM,.0,.784,16)
		var mark:=center+R*(.005 if side else -.005)
		p.ellipsoid(mark+U*.013+F*.009,Vector3(.003,.026,.014),LEAF,.0,.78,Basis(R,.56),8,4)
		p.ellipsoid(mark-U*.013-F*.01,Vector3(.003,.023,.011),LEAF.darkened(.13),.0,.79,Basis(R,-.675),8,4)

static func _cloud(p:Parts)->void:
	# Hand-spun candy has a slightly leaning, undulating envelope. Its spun
	# threads are shaded in object space so they move with the stick.
	var points:=PackedVector3Array()
	var sides:=52
	var sections:=32
	for j in sections+1:
		var v:=PI*(float(j)/sections-.5)
		for i in sides:
			var a:=TAU*i/sides
			var radius:=.116*(1.+.043*cos(v*5.96-.3)+.093*sin(3.*a+v*1.72)+.044*cos(a*7.+v*4.8))
			radius+=.0018*sin(a*13.+v*4.)+.0017*cos(a*9.-v*12.)
			radius*=cos(v)*(1.+.163*sin(v))
			# One loose tuft on the near upper edge reaches the lips. The
			# spun cone curves away again below the nose and above the chin.
			var side:=wrapf(a+1.343,-PI,PI)
			radius+=.018*exp(-side*side/.126-(v-.892)*(v-.892)/.042)
			radius-=.006*exp(-side*side/.08-(v-.546)*(v-.546)/.021)
			var height:=.151*sin(v)+.008*cos(3.*a-v*6.)*cos(v)
			points.append(Vector3(cos(a)*radius-.086*height,height,radius*sin(a)))
	var start:=p.p.size()
	for j in sections+1:
		for i in sides:
			var cur:=j*sides+i
			var next:=j*sides+(i+1)%sides
			var dir:=points[mini(j+1,sections)*sides+i]-points[maxi(j-1,0)*sides+i]
			var edge:=points[next]-points[j*sides+(i+sides-1)%sides]
			var n:=dir.cross(edge).normalized()
			if j==0:n=-U
			elif j==sections:n=U
			var color:=Color("f49db4").lightened(.061*cos(i*.65+j*.709)+.067*sin(j*.783))
			p.append(points[cur],n,color,Vector2(.83,.0))
			if j:p.face(start+cur-sides,start+cur,start+next,start+next-sides)

	# Sparse, curved fibres catch light at grazing angles. Each loop sinks
	# gently into the surface, even where the envelope changes curvature.
	for i in 41:
		var j:=4+(i*7)%23
		var seam:=[]
		for k in 9:
			var u:=k/8.
			var ring:=(i*17+k)%sides
			var q:=points[j*sides+ring].lerp(points[(j+1)*sides+ring],u)
			var lift:float=.00323*sin(PI*u)-.00139
			seam.append(q+q.normalized()*lift)
		p.curve(seam,.00033+.00005*cos(i*.761),Color("f7adc8"),.91,.833,4)

static func _badge(p:Parts)->void:
	var rim:=Color("6c563d")
	p.box(Vector3.ZERO,Vector3(.082,.045,.007),rim,.41,.474)
	p.box(F*.004,Vector3(.079,.042,.002),Color("faf5da"),.068,.428)
	p.box(Vector3(.0,.015,.006),Vector3(.077,.011,.002),Color("63836c"))
	p.box(Vector3(.012,.002,.006),Vector3(.038,.004,.002),rim)
	p.box(Vector3(.008,-.007,.006),Vector3(.03,.003,.002),rim)
	p.band(Vector3(-.024,-.003,.006),F,.009,.002,Color("b14d3c"),.0,.44,9)
	p.box(Vector3(-.018,.006,.007),Vector3(.009,.005,.002),LEAF,.0,.66,Basis(F,.44))
	p.box(Vector3(.0,.026,-.003),Vector3(.016,.01,.004),BRASS,.451,.49)
