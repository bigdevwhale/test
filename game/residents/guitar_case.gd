extends Node3D
## A hardshell for the folk guitar. The two halves share a hinge, and the lid
## leans back against the pavement. All dimensions below are in metres.
const Parts=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const FRAME:=Color("2e2728")
const LEATHER:=Color("463433")
const EDGE:=Color("694b3b")
const BRASS:=Color("c3934e")
const GOLD:=Color("efc780")
const LINER:=Color("85232a")
const PLUSH:=Color("a43a2c")
const SHADE:=Color("521522")
const TURN:=-.154
const SIDE:=.229
const OFFSET:=.188
const HINGE:=.121
const LID:=.057
const OPEN:=-.148
const OUTLINE:=[
	Vector2(-.348,.0),Vector2(-.338,.093),Vector2(-.308,.155),
	Vector2(-.256,.198),Vector2(-.186,.218),Vector2(-.126,.21),
	Vector2(-.059,.166),Vector2(-.012,.151),Vector2(.046,.167),
	Vector2(.093,.174),Vector2(.144,.159),Vector2(.181,.121),
	Vector2(.195,.093),Vector2(.227,.082),Vector2(.647,.081),
	Vector2(.695,.077),Vector2(.722,.052),Vector2(.737,.0)]
var across:=Vector2.RIGHT
var ahead:=Vector2.DOWN
var location:=Vector2.ZERO
var size_factor:=1.
var case_mesh:MeshInstance3D
static var shared_mesh:Mesh
static var shared_material:ShaderMaterial

static func centre(at:Vector2,forward:Vector2)->Vector2:
	return at+forward*.939-forward.orthogonal()*.426


func build(p,a)->void:
	var direction:=Vector2(sin(a.home),cos(a.home))
	location=centre(a.xz,direction)
	size_factor=clampf(float(p.models.heights[a.kind])*a.size/1.748,.87,1.12)
	ahead=direction.rotated(-TURN)
	across=ahead.orthogonal()
	# Estimate the local pavement plane over the span of the case.
	var dx:float=(p.height(location+across*.47)-p.height(location-across*.47))/.94
	var dz:float=(p.height(location+ahead*.39)-p.height(location-ahead*.39))/.78
	var x:=Vector3(across.x,dx,across.y).normalized()
	var y:=Vector3(ahead.x,dz,ahead.y).cross(x).normalized()
	var level:float=p.height(location)
	for point:Vector2 in [Vector2(-.374,.393),Vector2(-.374,-.399),Vector2(.416,.261),Vector2(.416,-.283)]:
		var offset:=point*size_factor
		var q:=location+offset.x*across+offset.y*ahead
		level=maxf(level,p.height(q)-dx*offset.x-dz*offset.y)
	var origin:=Vector3(location.x,level+.003,location.y)
	transform=Transform3D(Basis(x,y,x.cross(y)).scaled(Vector3.ONE*size_factor),origin)
	if case_mesh:return
	_warm()
	case_mesh=MeshInstance3D.new()
	case_mesh.name="Открытый футляр"
	case_mesh.mesh=shared_mesh
	case_mesh.material_override=shared_material
	add_child(case_mesh)


static func _warm()->void:
	if shared_mesh:return
	var m:=Parts.new()
	assemble(m)
	var host:=Node3D.new()
	var instance:=m.node(host)
	shared_mesh=instance.mesh
	shared_material=instance.material_override
	host.free()


func push(q:Vector2)->Vector2:
	# Round corners on a walking radius. Treat both halves together, so
	# approaching the case head-on never leaves a foot caught in the hinge.
	var d:=q-location
	if d.length_squared()>1.55:return q
	var local:=Vector2(d.dot(across),d.dot(ahead))
	var half:=Vector2(.496,.394)*size_factor
	var along:=local.clamp(-half,half)
	var gap:=local-along
	if gap.length_squared()>=.309*.309:return q
	if gap.length_squared()>.000001:
		local=along+gap.normalized()*.309
	elif half.x-absf(local.x)<half.y-absf(local.y):
		local.x=(half.x+.309)*(-1. if local.x<.0 else 1.)
	else:
		local.y=(half.y+.309)*(-1. if local.y<.0 else 1.)
	return location+across*local.x+ahead*local.y

static func points()->PackedVector2Array:
	var outline:=PackedVector2Array()
	const N:=4
	for i in OUTLINE.size()-1:
		var a:Vector2=OUTLINE[i]
		var b:Vector2=OUTLINE[i+1]
		var before:Vector2=OUTLINE[i-1] if i>0 else Vector2(b.x,-b.y)
		var after:Vector2=OUTLINE[i+2] if i+2<OUTLINE.size() else Vector2(a.x,-a.y)
		for j in N:
			var p:=a.cubic_interpolate_in_time(b,before,after,float(j)/N,a.distance_to(b),-a.distance_to(before),a.distance_to(b)+b.distance_to(after))
			outline.append(p)
	outline.append(OUTLINE.back())
	for i in range(outline.size()-2,0,-1):outline.append(outline[i]*Vector2(1.,-1.))
	return outline

static func half_case(m:Parts,ring:PackedVector2Array,lid:bool)->void:
	var depth:=LID if lid else HINGE
	var tilt:=Basis(R,OPEN) if lid else Basis.IDENTITY
	var base:=Transform3D(tilt,U*HINGE+tilt*(B*(-SIDE if lid else SIDE)-U*depth)-R*OFFSET)
	# Roll the shell around the brim and back into the plush. Rows contain
	# outward offset, height, finish colour, roughness and metal response.
	var bands:=[
		[-.012,.003,FRAME,.79,.0],[-.006,.004,FRAME,.77,.0],
		[-.001,.009,LEATHER,.62,.0],[.001,.014,EDGE,.51,.0],
		[.001,.017,FRAME,.58,.0],[.0,.019,LEATHER,.69,.0],
		[.0,depth-.011,LEATHER,.68,.0],[.001,depth-.009,FRAME,.66,.0],
		[.0016,depth-.005,BRASS,.47,.54],[.0,depth-.002,GOLD,.39,.69],
		[-.003,depth-.001,BRASS,.49,.59],[-.007,depth-.001,FRAME,.68,.0],
		[-.009,depth-.004,SHADE,.83,.0],[-.014,depth-.003,LINER,.91,.0],
		[-.019,depth-.006,PLUSH,.88,.0],[-.022,depth-.012,LINER,.94,.0],
		[-.022,.028,SHADE,.93,.0],[-.025,.023,SHADE,.94,.0],
		[-.031,.02,LINER,.91,.0]]
	var begin:=m.p.size()
	var size:=ring.size()
	for i in bands.size():
		var b:Array=bands[i]
		var prev:Array=bands[maxi(0,i-1)]
		var next:Array=bands[mini(i+1,bands.size()-1)]
		var delta:=Vector2(next[0]-prev[0],next[1]-prev[1]).normalized()
		for j in size:
			var at:=ring[j]
			var v:=(ring[(j+1)%size]-ring[(j-1+size)%size]).normalized()
			var radial:=Vector3(-v.y,.0,v.x)
			var n:=radial*delta.y-U*delta.x
			var taper:=1.-.41*smoothstep(.673,.727,at.x)
			var point:=Vector3(at.x,b[1],at.y)+radial*(float(b[0])*taper)
			var mat:Color=b[2]
			if i>12:
				var tuft:=sin(j*3.48+i*.13)*cos(j*.39+.73*i)
				point+=n*.00083*tuft*(1.-smoothstep(15.,18.,float(i)))
				mat=mat.lightened(.041*tuft)
			m.append(base*point,tilt*n,mat,Vector2(b[3],b[4]))
			if i==0:continue
			var k:=begin+(i-1)*size+j
			var end:=begin+(i-1)*size+(j+1)%size
			m.face(k,end,end+size,k+size)
	fill(m,base,begin,size,false)
	fill(m,base,begin+size*(bands.size()-1),size,true)
	if lid:
		pocket(m,base)
	else:
		tray(m,base)


static func fill(m:Parts,t:Transform3D,first:int,count:int,lining:bool)->void:
	var rows:=count>>1
	var columns:=9 if lining else 1
	var inside:=t.affine_inverse()
	var start:=m.p.size()
	for i in rows+1:
		var a:=inside*m.p[first+i]
		var b:=inside*m.p[first+(count-i)%count]
		var edge_only:=i==0 or i==rows
		for j in columns+1:
			var u:=float(j)/columns
			var point:=a.lerp(b,u)
			var tone:=FRAME
			var n:=-U
			if lining:
				var roll:=sin(PI*u)*smoothstep(.0,.11,a.z)
				var nap:=sin(i*.218+.9*u)*cos(.72*i+3.*u)
				point.y+=roll*(.004+.00052*nap)
				n=(U+B*(cos(PI*u)*.063)).normalized()
				tone=SHADE.lerp(PLUSH,.30+.50*sqrt(maxf(.0,roll))+.058*nap)
			m.append(t*point,t.basis*n,tone,Vector2(.935 if lining else .72,.0))
			if i==0 or j==0:continue
			var k:=start+i*(columns+1)+j
			var prev:=k-columns-1
			# One triangle per strip at the two tips of the case.
			if not edge_only:
				m.ix.append(prev-1)
				m.ix.append(k if lining else k-1)
				m.ix.append(k-1 if lining else k)
			if i>1:
				m.ix.append(prev-1)
				m.ix.append(prev if lining else k)
				m.ix.append(k if lining else prev)


static func tray(m:Parts,t:Transform3D)->void:
	# Two plush rests hold the neck clear of the floor. A leather pull tab
	# lifts the small compartment between them.
	for x in [.253,.471]:
		m.box(t*Vector3(x,.049,.0),Vector3(.044,.058,.116),LINER,.0,.94)
		for s in [-1,1]:
			var q:=t*Vector3(x,.079,s*.039)
			m.ellipsoid(q,Vector3(.023,.026,.023),PLUSH,.0,.94,Basis.IDENTITY,12,6)
		m.ellipsoid(t*Vector3(x,.078,.0),Vector3(.023,.008,.058),SHADE,.0,.9)
	m.box(t*Vector3(.36,.044,.0),Vector3(.173,.053,.113),SHADE,.0,.9)
	m.box(t*Vector3(.36,.073,.0),Vector3(.174,.012,.114),LINER,.0,.87)
	m.box(t*Vector3(.372,.081,.033),Vector3(.028,.004,.046),EDGE,.0,.69)
	m.band(t*Vector3(.372,.084,.013),U,.005,.002,BRASS,.71,.36,9)
	# A handful of tips, each with a rounded struck rim.
	for item in [[-.24,.014,.013,.024],[-.152,.061,.012,.0236],[-.213,.036,.011,.024],
			[-.172,-.04,.012,.024],[-.193,-.048,.013,.0268],[.016,-.057,.011,.023]]:
		var radius:float=item[2]
		var coin:=t*Vector3(item[0],item[3],item[1])
		var silver:=Color("c4b598") if radius>.011 else Color("d4984e")
		m.band(coin+U*.0012,U,radius,.0025,silver,.64,.368,16)
		m.band(coin+U*.0025,U,radius*.79,.0006,silver.darkened(.19),.54,.489,14)
		m.band(coin+U*.0031,U,radius*.51,.0006,silver,.65,.36,10)
	pick(m,t*Vector3(.086,.024,.012),1.35,Color("2d918f"))
	pick(m,t*Vector3(.054,.024,.049),-.81,Color("efc483"))


static func pick(m:Parts,at:Vector3,angle:float,tone:Color)->void:
	var frame:=Transform3D(Basis(U,angle),at)
	var shape:=[Vector2(-.017,.0),Vector2(-.007,.0085),Vector2(.003,.012),
		Vector2(.010,.011),Vector2(.013,.005),Vector2(.013,-.005),
		Vector2(.010,-.011),Vector2(.003,-.012),Vector2(-.007,-.0085)]
	var base:=m.p.size()
	for a:Vector2 in shape:
		m.append(frame*Vector3(a.x,.0013,a.y),U,tone,Vector2(.34,.0))
		if m.p.size()<base+3:continue
		m.ix.append(base)
		m.ix.append(m.p.size()-1)
		m.ix.append(m.p.size()-2)
	m.band(frame*Vector3(.003,.0015,.0),U,.0025,.0003,tone.lightened(.42),.0,.48,10)


static func pocket(m:Parts,t:Transform3D)->void:
	# Keep a folded paper sleeve of spare strings under the cloth flap.
	var paper:=t.translated_local(Vector3(-.171,.026,-.036)).rotated_local(U,.174)
	var ivory:=Color("f1dcc0")
	m.box(paper.origin,Vector3(.112,.005,.119),ivory,.0,.82,paper.basis)
	for j in 3:
		var at:=paper.translated_local(Vector3((j-1)*.025,.003,-.031))
		m.loop(at.origin,at.basis.y,.0175,.00091,Color("316e70"),.0,.75,20,4)
	m.box(paper*Vector3(.0,.003,-.055),Vector3(.111,.001,.006),Color("2d6564"),.0,.77,paper.basis)
	# The cloth gradually returns to the padding at both sides and at
	# the closed end. A folded hem follows the opening over the packet.
	var lip:=[]
	var seam:=[]
	var start:=m.p.size()
	const NX:=20
	const NZ:=12
	for ix in NX+1:
		var x:=-.288+.228*ix/NX
		var across_pocket:=smoothstep(.0,.038,minf(x+.288,-.06-x))
		for iz in NZ+1:
			var z:=lerpf(-.021,.096,float(iz)/NZ)
			var drape:=across_pocket*(1.-smoothstep(.038,.096,z))
			var fold:=.0012*sin(.83*ix+.21*iz)*sin(iz*.47+.7)
			var y:=.019+drape*(.02+fold)
			var at:=t*Vector3(x,y,z)
			if iz==0:lip.append(at)
			if iz==1:seam.append(at+t.basis.y*.00042)
			m.append(at,t.basis.y,LINER.lightened(.034*drape),Vector2(.94,.0))
			var k:=start+ix*(NZ+1)+iz
			if ix and iz:m.face(k-NZ-2,k-NZ-1,k,k-1)
	for ix in NX+1:
		for iz in NZ+1:
			var k:=start+ix*(NZ+1)+iz
			var axis:=m.p[k+(NZ+1 if ix<NX else 0)]-m.p[k-(NZ+1 if ix>0 else 0)]
			var v:=m.p[k+int(iz<NZ)]-m.p[k-int(iz>0)]
			m.n[k]=v.cross(axis).normalized()
	m.curve(lip,.0029,PLUSH,.0,.76,8)
	for i in NX:
		m.tube(seam[i],seam[i].lerp(seam[i+1],.68),.00065,Color("d78759"),.0,.83,4)
	# Retaining band inside the narrow section of the lid.
	var ribbon:=t.translated_local(Vector3(.421,.029,.0))
	m.box(ribbon.origin,Vector3(.054,.019,.121),SHADE,.0,.9,t.basis)
	for s in [-1,1]:
		m.box(ribbon*Vector3(.0,.009,s*.043),Vector3(.054,.002,.003),PLUSH,.0,.82,t.basis)

static func fittings(m:Parts)->void:
	var angle:=Basis(R,OPEN)
	# Two brass hinge barrels and their leaves. The lid rests on its back
	# while the deeper tray sits on four small feet.
	for x in [-.219,-.153]:
		var pin:=Vector3(x-OFFSET,HINGE,.0)
		m.band(pin,R,.006,.047,BRASS,.74,.36,9)
		for s in [-1,1]:
			m.band(pin+R*(.013*s),R,.0068,.012,GOLD,.68,.39,9)
		for side in [1,-1]:
			var tilt:=Basis.IDENTITY if side>0 else angle
			m.box(pin+tilt*Vector3(.0,-.006,.013*side),Vector3(.042,.006,.026),BRASS,.64,.41,tilt)
	for q:Vector2 in [Vector2(-.18,-.147),Vector2(-.18,.147),Vector2(.065,.102),Vector2(.568,.0)]:
		m.band(Vector3(q.x-OFFSET,.004,SIDE+q.y),U,.009,.008,FRAME,.0,.78,9)
	# Latches, on the outside wall of the tray.
	for q:Vector3 in [Vector3(-.2,.216,-.089),Vector3(.09,.174,.0),Vector3(.634,.081,.0)]:
		var frame:=Transform3D(Basis(U,q.z),Vector3(q.x-OFFSET,HINGE-.028,SIDE+q.y))
		m.box(frame.origin,Vector3(.039,.039,.005),BRASS,.71,.46,frame.basis)
		m.box(frame*Vector3(.0,.004,.004),Vector3(.026,.034,.004),FRAME,.0,.59,frame.basis)
		m.box(frame*Vector3(.0,.001,.008),Vector3(.022,.032,.006),GOLD,.72,.36,frame.basis)
		m.band(frame*Vector3(.0,-.012,.013),frame.basis.x,.0042,.026,BRASS,.73,.32,9)
		for s in [-1,1]:
			m.band(frame*Vector3(s*.0155,.012,.003),frame.basis.z,.0021,.002,GOLD,.62,.49,7)
		var clip:=Vector3(q.x-OFFSET,HINGE+.003,.0)+angle*Vector3(.0,.0,-SIDE-q.y+.012)
		m.box(clip,Vector3(.035,.004,.018),BRASS,.66,.42,angle*frame.basis)
		m.box(clip-B*.006+U*.004,Vector3(.026,.004,.004),GOLD,.66,.35,angle)
	# Rolled leather handle with twin stitched ridges and brass hoops.
	var handle:=Vector3(.346-OFFSET,.073,SIDE+.081)
	for sign_:int in [-1,1]:
		var lug:=handle+R*(sign_*.095)
		m.box(lug,Vector3(.032,.039,.009),EDGE,.0,.66)
		m.box(lug+B*.007,Vector3(.027,.016,.009),BRASS,.67,.42)
		m.loop(lug+B*.021,U,.014,.0035,GOLD,.66,.37,11,6)
		m.band(lug-U*.014+B*.006,B,.0034,.004,BRASS,.72,.38,8)
	var path:=[handle+Vector3(-.095,.0,.033),handle+Vector3(-.077,.0,.053),
		handle+Vector3(-.058,.0,.059),handle+Vector3(.058,.0,.059),
		handle+Vector3(.077,.0,.053),handle+Vector3(.095,.0,.033)]
	m.curve(path,.013,LEATHER,.0,.63,10)
	for k in [0,5]:m.ellipsoid(path[k],Vector3(.013,.013,.011),LEATHER,.0,.69,Basis.IDENTITY,8,4)
	for h in [-1,1]:
		m.tube(path[2]+U*(.0128*h),path[3]+U*(.0128*h),.00084,EDGE,.0,.58,5)
		m.band(handle+R*(.056*h)+B*.059,R,.0138,.011,FRAME,.0,.72,12)
		m.band(handle+R*(.049*h)+B*.059,R,.0138,.002,BRASS,.51,.5,12)


static func assemble(m:Parts)->void:
	var ring:=points()
	half_case(m,ring,false)
	half_case(m,ring,true)
	fittings(m)


