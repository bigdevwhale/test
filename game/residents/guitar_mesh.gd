extends RefCounted
## A small steel-string acoustic. Profiles and inlay are generated once.
## X points at the headstock. Positive Z faces the audience.
const Parts=preload("res://game/leisure/props.gd")
const Pose=preload("res://game/residents/guitar_pose.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const CREAM:=Color("eeddb5")
const INK:=Color("261714")
const EBONY:=Color("33201d")
const COPPER:=Color("ab5b36")
const SABLE:=Color("5b2b1d")
const PEARL:=Color("c4e1d9")
const HONEY:=Color("e5aa5d")
const GOLD:=Color("ce9557")
const SILVER:=Color("c3c4c1")
const WIRE:=Color("dcbb8b")
const BLUE:=Color("36716d")
const HOLE:=.047
const EDGE:=[
	Vector3(-.313,.0,.0),Vector3(-.313,.113,.0),Vector3(-.249,.188,.0),Vector3(-.176,.19,.0),
	Vector3(-.103,.19,.0),Vector3(-.062,.116,.0),Vector3(-.006,.116,.0),
	Vector3(.033,.116,.0),Vector3(.036,.145,.0),Vector3(.084,.145,.0),
	Vector3(.137,.145,.0),Vector3(.164,.084,.0),Vector3(.164,.0,.0)]
var p:Parts
var close:=true

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color,finish:=Vector2(.48,.0))->void:
	var offset:=p.p.size()
	var normal:=(b-a).cross(d-a).normalized()
	for pos:Vector3 in [a,b,c,d]:p.append(pos,normal,tone,finish)
	p.face(offset,offset+1,offset+2,offset+3)

func triangle(a:Vector3,b:Vector3,c:Vector3,tone:Color,finish:=Vector2(.48,.0))->void:
	var offset:=p.p.size()
	var normal:=(b-a).cross(c-a).normalized()
	for pos:Vector3 in [a,b,c]:p.append(pos,normal,tone,finish)
	p.ix.append_array(PackedInt32Array([offset,offset+2,offset+1]))

static func rim(samples:int)->PackedVector3Array:
	var outline:=PackedVector3Array()
	for i in 4:
		for j in samples:
			var start:Vector3=EDGE[i*3]
			outline.append(start.bezier_interpolate(EDGE[i*3+1],EDGE[i*3+2],EDGE[i*3+3],float(j)/samples))
	outline.append(EDGE[-1])
	for i in range(outline.size()-2,0,-1):outline.append(outline[i]*Vector3(1,-1,1))
	return outline

static func depth(q:Vector3)->float:
	# Shallow heel, deeper lower bout and a rounded edge against the ribs.
	return .102-.017*smoothstep(-.12,.16,q.x)-.011*smoothstep(.12,.19,absf(q.y))

func box_body()->void:
	var outline:=rim(12 if close else 5)
	var count:=outline.size()
	var steps:=[.0,.62,.86,.978,1.] if close else [.0,.78,1.]
	var tones:=[HONEY,Color("d59850"),Color("c47436"),Color("944724"),SABLE] if close else [HONEY,Color("cb873f"),Color("88442a")]
	var start:=p.p.size()
	# Leave the soundhole open. Every spoke joins the inner ring to the
	# corresponding point of the curved soundboard and shares its normal.
	for j in steps.size():
		for i in count:
			var edge:=outline[i]
			var radius:=edge.normalized()
			var point:Vector3=(radius*HOLE).lerp(edge,steps[j])
			p.append(point,B,tones[j],Vector2(.386,-1.))
			if j==0:continue
			var a:=start+j*count+i
			var b:=start+j*count+(i+1)%count
			p.face(a,a-count,b-count,b)
	for i in count:
		var j:=(i+1)%count
		var a:=outline[i]
		var b:=outline[j]
		var u:=a-B*depth(a)
		var v:=b-B*depth(b)
		var c:=a.normalized()*HOLE
		var d:=b.normalized()*HOLE
		quad(a-B*.0035,b-B*.0035,v+B*.003,u+B*.003,Color("793924"),Vector2(.384,-2.))
		triangle(-B*.106,u,v,SABLE,Vector2(.372,-3.))
		quad(c,c-B*.005,d-B*.005,d,CREAM)
		quad(c-B*.005,c-B*.043,d-B*.043,d-B*.005,INK)
		triangle(-B*.055,d-B*.043,c-B*.043,Color("150d09"))
		if close:
			var before:=outline[posmod(i-1,count)]
			var after:=outline[(j+1)%count]
			var inside_a:=B.cross((b-before).normalized())*-.0033
			var inside_b:=B.cross((after-a).normalized())*-.0033
			var layer:=B*.00038
			quad(a+layer,a+inside_a+layer,b+inside_b+layer,b+layer,CREAM)
			quad(a+inside_a+layer,a+inside_a*1.46+layer,b+inside_b*1.46+layer,b+inside_b+layer,EBONY)
			quad(a+inside_a*1.46+layer,a+inside_a*1.75+layer,b+inside_b*1.75+layer,b+inside_b*1.46+layer,GOLD)
			quad(a+layer,b+layer,b-B*.0035,a-B*.0035,CREAM)
			quad(u+B*.003,v+B*.003,v,u,CREAM)
		else:
			quad(a+B*.0003,b+B*.0003,b-B*.0035,a-B*.0035,CREAM)
			quad(u+B*.003,v+B*.003,v,u,CREAM)
	p.band(Vector3(-.314,.0,-.045),R,.007,.012,SILVER,.78,.28,10)
	p.band(Vector3(.17,-.017,-.053),R,.006,.02,SILVER,.78,.28,10)

func inlay()->void:
	# A pearl and turquoise mosaic laid between concentric ebony lines.
	var count:=96 if close else 32
	for i in count:
		var a:=Basis(B,TAU*i/count)*R
		var b:=Basis(B,TAU*(i+1)/count)*R
		var at:=B*.00048
		quad(at+a*.047,at+a*.061,at+b*.061,at+b*.047,EBONY)
		at+=B*.00016
		quad(at+a*.050,at+a*.0585,at+b*.0585,at+b*.050,CREAM)
		if not close:continue
		at+=B*.00016
		quad(at+a*.051,at+a*.0575,at+b*.0575,at+b*.051,BLUE if (i/4)%2==0 else SABLE)
		at+=B*.00016
		var mid:=(a+b).normalized()
		var tone:=PEARL if i%2==0 else GOLD
		triangle(at+a*.0543,at+mid*.0513,at+b*.0543,tone)
		triangle(at+a*.0543,at+b*.0543,at+mid*.0572,tone)
		quad(at+a*.0482,at+a*.049,at+b*.049,at+b*.0482,COPPER)
		quad(at+a*.0595,at+a*.06,at+b*.06,at+b*.0595,COPPER)
	# Tortoiseshell pickguard below the treble strings, following the inlay.
	var centre:=Vector3(.014,-.079,.0012)
	var guard:=PackedVector3Array()
	for i in 15:
		var angle:=lerpf(3.802,5.963,i/14.)
		guard.append(Vector3(.064*cos(angle),.064*sin(angle),.0012))
	for point:Vector2 in [Vector2(.092,-.041),Vector2(.090,-.069),Vector2(.077,-.089),Vector2(.042,-.104),Vector2(.003,-.108),Vector2(-.047,-.098),Vector2(-.079,-.078),Vector2(-.081,-.063)]:
		guard.append(Vector3(point.x,point.y,.0012))
	for i in guard.size():
		var a:=guard[i]
		var b:=guard[(i+1)%guard.size()]
		var last:=a
		for j in 4:
			var edge:=a.cubic_interpolate(b,guard[posmod(i-1,guard.size())],guard[(i+2)%guard.size()],(j+1)*.25)
			triangle(centre,edge,last,Color("60332a"),Vector2(.293,-4.))
			last=edge

func bridge()->void:
	var at:=R*Pose.BRIDGE
	p.box(at-R*.006+B*.0041,Vector3(.036,.141,.008),EBONY,-3.,.46)
	p.box(at-R*.009+B*.0082,Vector3(.029,.086,.0043),INK,-3.,.42)
	p.box(at+U*.0004+B*.011,Vector3(.003,.073,.005),CREAM,.0,.56,Basis(B,.043))
	for s:int in [-1,1]:
		p.ellipsoid(at-R*.005+U*(.068*s)+B*.0038,Vector3(.018,.012,.0041),EBONY,-3.,.43,Basis.IDENTITY,12 if close else 6,4)
		p.band(at-R*.009+U*(.062*s)+B*.0084,B,.0034,.0008,PEARL,.22,.33,9)
	if close:
		for j in 6:
			var pin:=at-R*.014+U*Pose.string_y(j,Pose.BRIDGE)+B*.0111
			p.ellipsoid(pin,Vector3(.0034,.0034,.0033),CREAM,.08,.42,Basis.IDENTITY,9,4)
			p.band(pin+B*.0032,B,.00145,.00053,INK,.0,.53,7)

func fretboard()->void:
	# A D profile to the back of the mahogany neck and a separate board.
	var near:=Pose.fret(20)-.008
	var length:=Pose.NUT-near
	var mount:=.145
	var steps:=12 if close else 6
	for i in steps:
		var a:=PI*i/steps
		var b:=PI*(i+1)/steps
		var q:=Vector3(mount,.027*cos(a),-.004-.021*sin(a))
		var t:=Vector3(mount,.027*cos(b),-.004-.021*sin(b))
		var u:=Vector3(Pose.NUT,.022*cos(a),-.004-.018*sin(a))
		var v:=Vector3(Pose.NUT,.022*cos(b),-.004-.018*sin(b))
		quad(q,u,v,t,COPPER,Vector2(.416,-3.))
	p.ellipsoid(Vector3(.16,.0,-.043),Vector3(.036,.026,.043),SABLE,-3.,.44,Basis.IDENTITY,15 if close else 7,6)
	var a:=Vector3(near,-.029,.0059)
	var b:=Vector3(Pose.NUT,-.022,.0059)
	var c:=Vector3(Pose.NUT,.022,.0059)
	var d:=Vector3(near,.029,.0059)
	quad(a,b,c,d,EBONY,Vector2(.59,-3.))
	for q in [[a,b],[b,c],[c,d],[d,a]]:
		var lip:=B*.0017 if close else O
		quad(q[1]-lip,q[0]-lip,q[0]-B*.011,q[1]-B*.011,INK)
		if close:quad(q[1],q[0],q[0]-B*.0017,q[1]-B*.0017,CREAM)
	p.box(Vector3(Pose.NUT,.0,.0063),Vector3(.0041,.045,.0053),CREAM)
	for i in range(1,21):
		var x:=Pose.fret(i)
		var w:=lerpf(.022,.029,(Pose.NUT-x)/length)
		if close:
			p.tube(Vector3(x,-w,.0062),Vector3(x,w,.0062),.00104,SILVER,.82,.29,7)
		else:
			p.box(Vector3(x,.0,.0064),Vector3(.0019,w*2.,.001),SILVER,.58,.34)
		if i not in [3,5,7,9,12,15,17,19]:continue
		var centre:=Vector3((x+Pose.fret(i-1))*.5,.0,.0062)
		if i==12:
			for s in [-1,1]:p.band(centre+U*(s*.008),B,.0028,.0006,PEARL,.16,.28,9)
		else:
			p.band(centre,B,.0031,.0006,PEARL,.16,.28,9)
		if close:p.band(centre+U*w-B*.004,U,.0015,.00074,CREAM,.08,.33,7)

func peghead()->void:
	var axis:=Basis(U,.159)
	var at:=Transform3D(axis,R*Pose.NUT-B*.003)
	var outline:=[Vector2(.0,.0216),Vector2(.021,.023),Vector2(.045,.0335),Vector2(.154,.038),Vector2(.177,.043),Vector2(.179,.033),Vector2(.171,.019),Vector2(.167,.0)]
	for side in [-1,1]:
		for i in range(1,outline.size()):
			var a:Vector3=at*Vector3(outline[i-1].x,side*outline[i-1].y,.0)
			var b:Vector3=at*Vector3(outline[i].x,side*outline[i].y,.0)
			if side==1:
				var tmp:=a
				a=b
				b=tmp
			triangle(at*Vector3(.087,.0,.0),a,b,EBONY,Vector2(.323,-3.))
			triangle(at*Vector3(.087,.0,-.017),b-axis.z*.017,a-axis.z*.017,COPPER,Vector2(.406,-3.))
			quad(b,a,a-axis.z*.017,b-axis.z*.017,SABLE,Vector2(.429,-3.))
			if close:p.tube(a,b,.00107,CREAM,.0,.63,5)
		for j in 3:
			var post:Vector3=at*Vector3(.043+.041*j,(.0245-.003*j)*side,.0)
			p.band(post,axis.z,.0035,.026,SILVER,.89,.24,10 if close else 6)
			p.band(post+axis.z*.001,axis.z,.0064,.0019,SILVER,.78,.26,10)
			p.band(post-axis.z*.021,axis.z,.009,.009,SILVER,.81,.31,12 if close else 6)
			p.tube(post-axis.z*.021,post+U*(.029*side)-axis.z*.021,.0029,SILVER,.76,.29,6)
			p.ellipsoid(post+U*(.03*side)-axis.z*.021,Vector3(.0102,.0052,.0068),CREAM,.17,.36,axis,10 if close else 6,4)
			if close:
				for row in 3:p.band(post+axis.z*(.0047+.0015*row),axis.z,.004,.0011,GOLD,.66,.31,8)
	# Close the two broad faces and the short wall below the nut.
	var top:=at*Vector3(.0,.0216,.0)
	var base:=at*Vector3(.0,-.0216,.0)
	triangle(at*Vector3(.087,.0,.0),top,base,EBONY,Vector2(.323,-3.))
	triangle(at*Vector3(.087,.0,-.017),base-axis.z*.017,top-axis.z*.017,COPPER,Vector2(.406,-3.))
	quad(base,top,top-axis.z*.017,base-axis.z*.017,SABLE,Vector2(.429,-3.))
	# A small inlaid eight-pointed star, with no brand or lettering.
	var pin:Vector3=at*Vector3(.135,.0,.0007)
	for j in 8:
		var az:=TAU*j/8.
		var dir:=axis*Vector3(cos(az),sin(az),.0)
		var cross:=axis.z.cross(dir)
		triangle(pin+dir*.002-cross*.0026,pin+dir*(.017 if j%2==0 else .011),pin+dir*.002+cross*.0026,PEARL,Vector2(.293,.26))
	if not close:return
	for j in 6:
		var y:=Pose.string_y(j,Pose.NUT)
		var y0:=Pose.string_y(j,Pose.BRIDGE)
		var end:=Vector3(Pose.NUT,y,Pose.STRING_Z)
		var start:=Vector3(Pose.BRIDGE-.043*y0,y0,Pose.string_z(Pose.BRIDGE))
		var pinhead:=Vector3(Pose.BRIDGE-.014,y0,.0127)
		var w:=lerpf(.00071,.00041,j/5.)
		var tone:=WIRE if j<3 else SILVER
		var wire:=[pinhead]
		for k in 13:wire.append(start.lerp(end,k/12.))
		var h:=mini(j,5-j)
		var side:=1. if j<3 else -1.
		var post:Vector3=at*Vector3(.043+.041*h,(.0219-.003*h)*side,.0074)
		wire.append(post)
		p.curve(wire,w,tone,2.,.261,5)

func guitar(parent:Node3D,detail:bool)->MeshInstance3D:
	close=detail
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/guitar.gdshader")
	p=Parts.new(mat)
	box_body()
	inlay()
	bridge()
	fretboard()
	peghead()
	var node:=p.node(parent,"Spruce top" if close else "Guitar at distance")
	p=null
	return node


func pick(parent:Node3D)->MeshInstance3D:
	p=Parts.new()
	const AMBER:=Color("e68834")
	var shape:=[Vector2(.0,.0),Vector2(-.017,-.010),Vector2(-.022,-.011),Vector2(-.027,-.008),Vector2(-.029,.0),Vector2(-.027,.008),Vector2(-.022,.011),Vector2(-.017,.010)]
	for i in shape.size():
		var a:=Vector3(shape[i].x,shape[i].y,.00074)
		var b:=Vector3(shape[(i+1)%shape.size()].x,shape[(i+1)%shape.size()].y,.00074)
		triangle(Vector3(-.017,.0,.00074),b,a,AMBER)
		triangle(Vector3(-.017,.0,-.00074),a-B*.00148,b-B*.00148,AMBER)
		quad(a,b,b-B*.00148,a-B*.00148,COPPER)
	p.band(Vector3(-.022,.0,.0008),B,.0026,.0003,Color("be4221"),.0,.38,9)
	var node:=p.node(parent,"Amber pick")
	p=null
	return node

static func shoulder(kind:int,layer:int)->float:
	var top:=1.485 if kind==1 else 1.461
	if kind==17:top=1.448
	if kind==8:top=1.456
	return top+layer*.014

func strap(parent:Node3D,kind:int,layer:int)->MeshInstance3D:
	# Spline over the left shoulder and obliquely down the back, with a
	# leather return around the hip. The stitch line follows the same rails.
	var frame:=Pose.anchor(kind,layer)
	var left:=frame*Pose.NECK_PIN
	var right:=frame*Pose.TAIL_PIN
	var y:=shoulder(kind,layer)
	var chest:=.188 if kind in [1,3] else .176
	var front:=chest+layer*.019
	var back:=-.115-layer*.031
	var tuck:=frame*Vector3(-.292,.017,-.136)
	var waist:=Vector3(-.166,1.049,back+.081)
	var through:=[
		left,left+Vector3(.012,.036,-.018),Vector3(.127,1.253,front+.029),
		Vector3(.136,y-.115,front),Vector3(.137,y-.041,.136),Vector3(.137,y-.012,.096),
		Vector3(.136,y,.051),Vector3(.135,y+.005,.007),Vector3(.133,y-.004,-.043),
		Vector3(.122,y-.032,-.082),Vector3(.102,y-.075,back+.005),Vector3(.073,1.342,back),Vector3(-.036,1.207,back+.026),
		Vector3(-.118,1.104,back+.049),waist,waist.lerp(tuck,.52)+Vector3(-.008,.0,-.002),
		tuck,frame*Vector3(-.319,.004,-.104),
		frame*Vector3(-.324,.0,-.079),right]
	var line:=PackedVector3Array()
	for i in through.size()-1:
		var v:Vector3=through[i]
		var count:=5 if i>=2 and i<10 else 4
		for j in count:
			line.append(v.cubic_interpolate(through[i+1],through[maxi(i-1,0)],through[mini(through.size()-1,i+2)],float(j)/count))
	line.append(right)
	var trim:Color=[Color("405551"),Color("743d32"),Color("334953")][kind%3]
	var hide:=Color("4b2d21")
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/guitar.gdshader")
	p=Parts.new(mat)
	var lanes:=[-1.,-.91,-.77,-.72,-.12,.12,.72,.77,.91,1.]
	var tones:=[INK,GOLD,CREAM,trim,COPPER,trim,CREAM,GOLD,INK]
	var last:PackedVector3Array
	var buckle:=Transform3D.IDENTITY
	for i in line.size():
		var at:=line[i]
		var y_axis:=line[maxi(0,i-1)].direction_to(line[mini(i+1,line.size()-1)])
		var arm:=smoothstep(27.,48.,i)
		var along:=Vector3(1.-arm*.421,-arm*.862,.0)
		var x:=along.slide(y_axis).normalized()
		var z:=x.cross(y_axis).normalized()
		var width:=.022-.009*(1.-smoothstep(.0,7.,i))-.01*smoothstep(line.size()-9,line.size()-1,i)
		if i==10:buckle=Transform3D(Basis(x,y_axis,z),at)
		var points:=PackedVector3Array()
		for lane:float in lanes:points.append(at+x*(lane*width)+z*(.00088*(1.-lane*lane)))
		if i>0:
			for j in points.size()-1:
				var col:Color=hide if i<6 or i>line.size()-11 else tones[j]
				quad(last[j],last[j+1],points[j+1],points[j],col,Vector2(.83,.0))
			quad(last[0]-z*.003,points[0]-z*.003,points[-1]-z*.003,last[-1]-z*.003,hide)
			for k in [0,-1]:quad(last[k],points[k],points[k]-z*.003,last[k]-z*.003,hide)
		last=points
	for sign_:int in [-1,1]:
		p.box(buckle*Vector3(.024*sign_,.0,.001),Vector3(.004,.033,.006),GOLD,.76,.34,buckle.basis)
		p.box(buckle*Vector3(.0,.016*sign_,.001),Vector3(.052,.004,.006),GOLD,.76,.34,buckle.basis)
	p.box(buckle*Vector3(.0,.0,.0036),Vector3(.048,.003,.003),GOLD,.79,.27,buckle.basis)
	for pin:Vector3 in [left,right]:
		p.band(pin,frame.basis.x,.008,.009,GOLD,.74,.34,12)
	# The two pins move with the instrument while the shoulder stays put.
	# Bake the signed influence of each pin into vertex alpha.
	for i in p.p.size():
		var neck:=1.-smoothstep(.035,.262,p.p[i].distance_to(left))
		var tail:=1.-smoothstep(.042,.251,p.p[i].distance_to(right))
		var col:=p.c[i]
		col.a=.5+.5*(neck-tail)
		p.c[i]=col
	var node:=p.node(parent,"Striped shoulder strap")
	p=null
	return node
