extends RefCounted
## Seven-ply maple deck with bent ends. Its four wheels have separate
## pivots per truck; wheel rotation follows distance, never animation time.
const Parts=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const DECK:=.092
const AXLE:=.213
const RADIUS:=.029
const WIDTH:=.083
const TYRE:=Color("e2d6ad")
const NUT:=Color("888580")
const ALLOY:=Color("a5a9a7")
const CARBON:=Color("383739")
const GRIT:=Color("28292b")
const MAPLE:=Color("c1925f")
const PRINT:=Color(.916,.89,.941,.5)
var p:Parts

func _init(parts:Parts)->void:
	p=parts

static func kick(z:float)->float:
	var amount:=maxf(.0,absf(z)-.269)
	return amount*amount*2.081

static func point(x:float,z:float,down:float)->Vector3:
	var half:=.104-.003*cos(12.*z)
	var nose:=maxf(.0,absf(z)-.319)
	var edge:=half*sqrt(maxf(.003,1.-pow(nose/.096,2.)))
	return Vector3(x*edge,DECK+kick(z)+.0023*x*x-down,z)

func deck()->void:
	var strips:=8
	var rows:=42
	for side in 2:
		var surf:=p.p.size()
		for j in rows+1:
			var z:=lerpf(-.414,.414,float(j)/rows)
			for i in strips+1:
				var x:=lerpf(-1.,1.,float(i)/strips)
				var pos:=point(x,z,float(side)*.012)
				var slope:=4.162*maxf(.0,absf(z)-.269)*signf(z)
				var n:=Vector3(-.043*x,1.,-slope).normalized()*(1.-2.*side)
				p.append(pos,n,GRIT if side==0 else PRINT,Vector2(.94 if side==0 else .52,.0))
				if i and j:
					var v:=surf+j*(strips+1)+i
					if side==0:p.face(v-strips-2,v-1,v,v-strips-1)
					else:p.face(v-strips-1,v,v-1,v-strips-2)
	# Compress the veneer layers along the rolled edge. Chips leave small
	# bare patches beneath the dark grip and the painted underside.
	for sign_:int in [-1,1]:
		for i in 3:
			var line:=[]
			for j in rows+1:
				line.append(point(sign_,lerpf(-.414,.414,float(j)/rows),.002+.004*i))
			p.curve(line,.00273,MAPLE if i!=1 else Color("965739"),.0,.746,5)
		p.band(Vector3(.0,DECK+kick(.414)-.005,.414*sign_),R,.007,.031,MAPLE,.0,.76,8)
		for edge:int in [-1,1]:
			for t:int in [-1,1]:
				var bolt:=Vector3(edge*.022,DECK+.0018,(AXLE+.028*t)*sign_)
				p.band(bolt,U,.005,.002,NUT,.67,.39,8)
				p.box(bolt+U*.001,Vector3(.006,.001,.0016),CARBON,.0,.61,Basis(U,.76*sign_))
		var axle:=B*(AXLE*sign_)
		p.box(axle+U*.075,Vector3(.067,.013,.081),CARBON,.03,.69)
		p.box(axle+U*.066,Vector3(.058,.008,.072),NUT,.56,.47)
		p.tube(axle+U*.066+B*(sign_*.028),axle+U*.032,.0108,ALLOY,.59,.39,7)
		p.tube(axle+U*.063-B*(sign_*.021),axle+U*.033,.013,Color("d3934c"),.12,.51,8)
		p.band(axle+U*.034,R,.011,.133,ALLOY,.73,.34,9)
		p.band(axle+U*RADIUS,R,.005,.201,NUT,.76,.35,8)
	# Chipped grip tape, tail skid marks and a simple screen print.
	for i in 14:
		var side:=1 if i%2 else -1
		var z:=sin(i*4.74)*.334
		var x:=.578*sin(i*.671)
		var upper:=point(x,z,-.00154)
		var other:=point(x+.203*side,z+.011,-.00167)
		p.tube(upper,other,.00083,Color("807664"),.08,.793,4,.00023)
		var scrape:=point(x*.8,z,.013)
		p.tube(scrape,point(x*.8-.083,z+.017,.0132),.0011,MAPLE,.0,.91,4,.00043)
	for j in 3:
		p.box(Vector3(.0,.079,(j-1)*.025),Vector3(.151,.0016,.013),TYRE,.0,.55,Basis(U,.379))

func wheels()->void:
	for s:int in [-1,1]:
		var center:=R*(s*WIDTH)
		p.band(center,R,RADIUS,.032,TYRE,.01,.58,16)
		for inner:int in [-1,1]:
			var cap:=center+R*(.016*inner)
			p.band(cap,R,.019,.002,PRINT,.07,.63,12)
			p.band(cap,R,.011,.004,ALLOY,.71,.26,10)
			p.band(cap,R,.007,.006,NUT,.55,.31,6)
			p.band(cap+U*.023,R,.003,.0019,Color("906842"),.08,.71,6)

