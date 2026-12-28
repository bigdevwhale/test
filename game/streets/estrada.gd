extends "res://game/commercial.gd"
## Поляна у летней эстрады. Зритель смотрит с севера из группы
## кольцевых скамеек на синюю сцену и павильон с белой кровлей.
const Grove=preload("res://game/streets/estrada_grove.gd")
const STAGE:=Vector3(120.751,14.01,-208.99)
const HALL:=Vector3(106.69,14.01,-198.78)
const COBALT:=Color("233878")
const BLUE:=Color("293f88")
const NAVY:=Color("202e56")
const SOFFIT:=Color("b1b8c2")
const WARM:=Color("fff1cb")
const IRON:=Color("38383a")
const WHITE:=Color("dadbd7")
const SIDING:=Color("969d9d")
const ALLOY:=Color("bac2c8")
const BITUMEN:=Color("505253")
const OAK:=Color("80503a")
const FRESH:=Color("a67248")
const LEVEL:=.87
const DEEP:=2.269
const WALL:=[
	Vector2(93.99,-250.22),Vector2(95.73,-249.59),Vector2(96.84,-248.57),
	Vector2(98.85,-246.74),Vector2(100.67,-246.13),Vector2(102.09,-245.4),
	Vector2(103.63,-243.58),Vector2(105.49,-242.53),Vector2(109.72,-240.38),
	Vector2(110.61,-238.87),Vector2(111.42,-238.37),Vector2(114.76,-236.8),
	Vector2(116.19,-235.35)]

func build() -> void:
	dice.seed=23112020
	if not t.mats.has("av_glass"):
		var glass:=ShaderMaterial.new()
		glass.shader=preload("res://game/sh/avenues_glass.gdshader")
		t.mats.av_glass=glass
	performance(Transform3D(Basis(U,-2.214297),STAGE))
	pavilion(Transform3D(Basis(U,-3.654),HALL))
	stalls()
	seats()
	slope()
	Grove.new(t,165).build()

func performance(f:Transform3D) -> void:
	# Leave the interior in play. The metal staircase is on the
	# audience's right and its handrails run down outside the stairs.
	t.add_deck(f,13.91,DEEP*2.+.031,f.origin.y+LEVEL)
	rect(pos(f,0.,0.,-DEEP+.021),13.98,.146)
	for s:int in [-1,1]:
		rect(pos(f,s*5.31,.0,.0),3.293,4.567)
	var g:=pos(f,3.019,.0,DEEP)
	for i in 5:
		var step_:=pos(g,.0,LEVEL*(4-i)/5.,(i+.5)*.303)
		t.add_deck(step_,1.173,.322,step_.origin.y)
		part(step_,Vector3(.0,-.077,.0),1.186,.077,.326,ZINC,"steel")
		part(step_,Vector3(.0,-.028,.156),1.182,.016,.029,ALLOY,"steel")
	for side:int in [-1,1]:
		var a:=g*Vector3(.61*side,LEVEL,.027)
		var b:=g*Vector3(.61*side,.0,1.52)
		t.rail(Town.v2(a),Town.v2(b))
		rod(a-U*.142,b-U*.142,.064,IRON,"steel",7)
		for j in 3:
			var p:=a.lerp(b,j*.5)
			rod(p-U*.193,p+U*.946,.023,CENTRE,"steel",7)
		rod(a+U*.927,b+U*.927,.034,ALLOY,"steel",8)
		rod(a+U*.476,b+U*.476,.016,IRON,"steel",7)
	for i in [-1,1]:
		t.small_lamp(f*Vector3(i*2.091,2.925,1.704),.284)
	if t.restoring:return
	# Blue-clad plinth with a shallow metal drip cap.
	part(f,Vector3(.0,-1.167,.0),13.926,1.938,DEEP*2.,NAVY,"stone")
	for i in 29:
		var p:=pos(f,.0,.771,(i-14)*.156)
		part(p,Vector3.ZERO,13.891,.099,.151,ALLOY.darkened(.187+.032*sin(3.876*i)),"wood")
	part(f,Vector3(.0,.0,DEEP),13.955,LEVEL-.044,.071,BLUE,"steel")
	part(f,Vector3(.0,LEVEL-.071,DEEP+.018),13.999,.063,.078,NAVY,"steel")
	part(f,Vector3(.0,.842,-DEEP),13.94,1.122,.132,BLUE,"steel")
	part(f,Vector3(.0,LEVEL,-DEEP+.139),7.656,2.884,.091,WHITE,"wood")
	part(f,Vector3(.0,3.092,.0),7.75,.674,4.5,COBALT,"steel")
	part(f,Vector3(.0,3.067,.0),7.637,.024,4.496,WHITE,"wood")
	part(f,Vector3(0.,3.746,0.),7.841,.08,4.846,NAVY,"steel")
	for s:int in [-1,1]:
		# The two broad sloping wings are enclosed. The recessed white
		# opening is distinctly narrower than the stage itself.
		var q:=pos(f,5.319*s,.0,.0)
		var roof:=q.rotated_local(B,-s*.511)
		part(q,Vector3(1.59*s,.758,.0),.121,1.236,4.54,BLUE,"steel")
		part(q,Vector3(-1.593*s,LEVEL,.0),.127,2.782,4.539,SOFFIT,"wood")
		part(roof,Vector3(-1.345*s,2.455,.0),3.912,.099,4.748,NAVY,"steel")
		for face in [-1,1]:
			var r:=pos(q,.0,.0,face*DEEP)
			sheet(r,s,face)
			var p:=r*Vector3(-1.625*s,3.778,.0)
			var b:=r*Vector3(1.637*s,1.933,.0)
			rod(p,b,.054,NAVY,"steel",8)
		var light:=f*Vector3(s*2.091,3.044,1.788)
		rod(light-U*.24,light,.077,IRON,"paint",12)
		rod(light-U*.246,light-U*.213,.079,WARM,"lamp",12)
		part(f,Vector3(3.645*s,.901,DEEP-.078),.109,2.219,.204,NAVY,"steel")
	part(f,Vector3(.0,3.093,DEEP),7.291,.639,.097,BLUE,"steel")
	part(f,Vector3(.0,3.739,-DEEP),7.747,.067,.088,NAVY,"steel")
	for i in 51:
		part(f,Vector3((i-25)*.141,3.093,DEEP+.049),.024,.631,.018,COBALT,"metal")
	part(f,Vector3(.0,3.083,DEEP+.023),7.442,.085,.136,NAVY,"steel")
	part(f,Vector3(.0,1.85,-DEEP-.037),7.779,1.912,.093,COBALT,"steel")
	for i in 99:
		part(f,Vector3((i-49)*.141,-.193,DEEP+.037),.026,.981,.019,COBALT,"metal")
	# Low rear panel seams and the microphone in the winter photograph.
	for i in range(-4,5):
		part(f,Vector3(i*.846,.908,-DEEP+.195),.013,2.135,.018,SOFFIT,"wood")
	var stand:=pos(f,-.527,LEVEL,.646)
	var p:=stand.origin
	for i in 3:
		rod(p+U*.103,p+Vector3(sin(TAU*i/3.),.0,cos(TAU*i/3.))*.257,.014,IRON,"steel",6)
	rod(p+U*.044,p+U*1.262,.017,IRON,"steel",7)
	rod(p+U*1.235-R*.111,p+U*1.346+R*.293,.012,IRON,"steel",7)
	rod(p+U*1.322+R*.204,p+U*1.36+R*.357,.021,IRON,"steel",7,.031)
	rod(p+U*1.358+R*.34,p+U*1.366+R*.394,.041,ZINC,"steel",9,.036)

const CENTRE:=Color("555963")

func sheet(f:Transform3D,side:int,face:int) -> void:
	for i in 23:
		var x:=(i-11)*.143
		var h:=2.848-x*side*.566
		var shade:=COBALT.darkened(.035+.036*sin(i*1.461))
		part(f,Vector3(x,.812,.0),.144,h-.812,.114,shade,"steel")
		part(f,Vector3(x+.059,.807,.067*face),.024,h-.826,.026,BLUE,"metal")

func pavilion(f:Transform3D) -> void:
	rect(f,9.269,7.148)
	var door:=pos(f,-3.693,.0,3.606)
	t.small_lamp(door*Vector3(.0,2.52,.211),.18)
	if t.restoring:return
	part(f,Vector3(.0,-.829,.0),9.198,1.033,7.116,BITUMEN,"stone")
	part(f,Vector3(.0,.187,.0),9.16,2.609,7.063,SIDING,"wood")
	for s:int in [-1,1]:
		var front:=pos(f,0.,0.,s*3.556,PI if s<0 else .0)
		var side:=pos(f,s*4.603,.0,.0,s*PI*.5)
		for a in [front,side]:
			var width:=9.23 if a==front else 7.151
			for i in 17:
				part(a,Vector3(.0,.208+i*.151,.0),width,.147,.05,SIDING.lightened(.061*cos(i*3.725)),"wood")
			part(a,Vector3(width*.5,.163,.026),.089,2.617,.068,ALLOY,"steel")
			part(a,Vector3(.0,.165,.043),width,.113,.083,CENTRE,"steel")
			for x in [-1.473,1.473]:
				if s==1 and a==front:continue
				window(pos(a,x,.941,.065),1.167,1.147,2,.75)
	# Grey service door and two white-framed casements.
	part(door,Vector3(.0,.056,.055),1.144,2.127,.106,ALLOY,"steel")
	part(door,Vector3(.0,.094,.112),1.035,2.036,.068,BITUMEN,"steel")
	part(door,Vector3(.425,1.011,.169),.126,.031,.064,IRON,"steel")
	part(door,Vector3(.0,2.28,.116),1.239,.071,.321,ALLOY,"steel")
	for u in [-.554,2.312]:
		var a:=pos(f,u,.948,3.603)
		window(a,1.143,1.059,2,.743)
	for j in [-1,1]:
		var p:=f*Vector3(j*4.431,.0,3.721)
		pipe([p-U*.117+B*.134,p+U*.14,p+U*2.452,p+U*2.781+f.basis.z*.269],.053,ALLOY,"metal",9)
	hip(f)

func hip(f:Transform3D) -> void:
	# A shallow hipped roof, with the ridge shortened to a couple
	# of metres. Raised seams meet the hips rather than stopping in air.
	for s:int in [-1,1]:
		var a:=pos(f,.0,2.788,.0,PI if s<0 else .0)
		var p:=a*Vector3(-5.029,.0,3.966)
		var q:=a*Vector3(5.029,.0,3.966)
		var u:=a*Vector3(1.014,2.264,.0)
		var v:=a*Vector3(-1.014,2.264,.0)
		var side:=a*Vector3(5.029,.0,-3.966)
		t.quad("slate",p,q,u,v,ALLOY,Rect2(.01,.0,10.058,4.59))
		t.quad("slate",q,side,u-a.basis.z*.021,u+a.basis.z*.021,ALLOY,Rect2(.01,.0,7.932,4.61))
		rod(q,u,.056,WHITE,"steel",7)
		rod(p,v,.056,WHITE,"steel",7)
		part(a,Vector3(.0,-.116,3.949),10.094,.137,.129,SIDING,"metal")
		part(a,Vector3(5.026,-.116,.0),.132,.137,7.898,SIDING,"metal")
		part(a,Vector3(.0,-.116,.0),9.982,.121,7.878,SOFFIT,"wood")
		for i in range(-12,13):
			var x:=i*.393
			var h:=minf(1.,(5.029-absf(x))/4.015)
			rod(a*Vector3(x,.0,3.966),a*Vector3(x,h*2.264,3.966*(1.-h)),.017,SOFFIT,"metal",5)
		for i in range(-9,10):
			var z:=i*.405
			var h:=1.-absf(z)/3.966
			rod(a*Vector3(5.029,.0,z),a*Vector3(5.029-h*4.015,h*2.264,z),.017,SOFFIT,"metal",5)
	rod(f*Vector3(-1.049,5.044,.0),f*Vector3(1.049,5.044,.0),.071,WHITE,"steel",8)
	# Vent at the front appears as a dark triangular grille in the snow.
	var dormer:=pos(f,1.176,3.267,3.233)
	part(dormer,Vector3(0.,-.017,.0),1.473,.091,.156,ALLOY,"steel")
	for i in range(-6,7):
		var h:=1.14-absf(float(i))*.157
		part(dormer,Vector3(i*.107,.0,.0),.109,h,.067,DARK,"steel")
		part(dormer,Vector3(i*.107,.0,.045),.024,h,.051,ZINC,"metal")
	for s:int in [-1,1]:
		var p:=dormer*Vector3(.747*s,.0,.031)
		var q:=dormer*Vector3(.0,1.204,.031)
		var b:=dormer.basis.z
		rod(p,q,.043,ALLOY,"steel",6)
		t.quad("slate",p,q,q-b*2.246,p-b*2.246,ALLOY,Rect2(0,0,1.477,2.246))
		t.quad("slate",q,p,p-b*2.246,q-b*2.246,SOFFIT,Rect2(0,0,1.477,2.246))

func stalls() -> void:
	var pair:=Transform3D(Basis(U,-3.78),Vector3(97.75,14.01,-208.35))
	for i in 2:
		var f:=pos(pair,2.195*(2*i-1),.0,.0)
		rect(f,4.215,4.088)
		t.small_lamp(f*Vector3(.0,2.623,1.611),.143)
		if t.restoring:continue
		part(f,Vector3(.0,-.423,.0),4.311,.571,4.222,IRON,"wood")
		part(f,Vector3(.0,.097,-1.968),4.236,2.63,.081,OAK,"post")
		part(f,Vector3(.0,2.631,.0),4.358,.179,4.219,CENTRE,"metal")
		part(f,Vector3(.0,2.598,.0),4.079,.089,4.059,FRESH,"wood")
		for s:int in [-1,1]:
			for j in 17:
				part(f,Vector3(s*2.001,.101,(j-8)*.173-.54),.069,2.474,.167,OAK.darkened(.111*sin(j*3.41)),"post")
			for end:int in [-1,1]:
				part(f,Vector3(s*2.052,.017,end*1.98),.207,2.74,.226,CENTRE,"metal")
				part(f,Vector3(s*2.051,.174,end*2.097),.138,2.454,.033,IRON,"enamel")
			part(f,Vector3(.0,2.526,s*2.06),4.184,.262,.109,IRON,"metal")
		for j in 21:
			part(f,Vector3((j-10)*.18,.124,1.249),.172,.846,.117,OAK,"post")
		part(f,Vector3(.0,.966,1.246),3.939,.091,.536,FRESH,"wood")
		for j in 3:
			part(f,Vector3(.0,.563+j*.577,-1.744),3.961,.066,.358,FRESH,"wood")
		part(f,Vector3(.0,2.518,.0),1.36,.096,.107,CREAM,"lamp")
	# Low yellow concession cart in the gap between the blue stage
	# and the door. No speculative text on the awning.
	var cart:=Transform3D(Basis(U,-3.368),Vector3(110.51,14.01,-204.89))
	rect(cart,1.661,.961)
	if t.restoring:return
	var red:=Color("ad3736")
	var gold:=Color("d9b034")
	var green:=Color("357359")
	part(cart,Vector3(.0,.197,.0),1.598,.716,.896,gold,"enamel")
	part(cart,Vector3(.0,.226,.0),1.616,.183,.938,green,"enamel")
	part(cart,Vector3(.0,.908,.0),1.671,.073,.948,green,"metal")
	for s:int in [-1,1]:
		for side:int in [-1,1]:
			var p:=cart*Vector3(s*.667,.156,side*.425)
			rod(p,p+cart.basis.z*side*.101,.15,IRON,"enamel",12)
			rod(p+cart.basis.z*side*.1,p+cart.basis.z*side*.112,.071,ALU,"steel",10)
			rod(p+U*.796,p+U*1.686,.026,green,"metal",6)
		var half:=pos(cart,.0,2.039,.0).rotated_local(R,s*.387)
		part(half,Vector3(.0,-.076,.318*s),1.891,.093,.642,red,"enamel")
		part(cart,Vector3(.0,1.651,.553*s),1.899,.163,.044,red,"enamel")
		for k in 13:
			part(cart,Vector3((k-6)*.144,1.607,.553*s),.135,.069,.043,red,"enamel")
		part(cart,Vector3(s*.752,.967,.0),.089,.806,.811,IRON,"steel")
	for k in 6:
		part(cart,Vector3((k-2.5)*.198,.973,.182),.157,.191,.167,CREAM if k%2 else BURGUNDY,"enamel")

func sit(f:Transform3D,tag:="У эстрады") -> void:
	t.d.benches.append({name=tag,x=f.origin.x,z=f.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,custom=true,view=0})

func seats() -> void:
	for q in [Vector3(114.07,1.675,-229.52),Vector3(103.71,1.682,-229.66),
			Vector3(107.78,1.722,-232.28),Vector3(111.35,1.668,-234.97)]:
		var f:=Transform3D(Basis(U,.307),t.gy(q.x,q.z))
		round_bench(f,q.y)
	var short_bench:=Transform3D(Basis(U,.174),t.gy(109.39,-226.72))
	sit(short_bench)
	slat(short_bench,1.911)
	# Additional stepped seats flank the two shaded booths.
	var bank:=Transform3D(Basis(U,-4.11),Vector3(88.22,14.01,-218.82))
	for i in 3:
		var riser:=pos(bank,.0,.247*i,.866-.854*i)
		t.add_deck(riser,9.71,.878,riser.origin.y)
		part(riser,Vector3(.0,-1.461,.0),9.724,1.456,.861,BITUMEN,"metal")
		part(riser,Vector3(.0,-.081,.0),9.74,.083,.891,OAK,"wood")
		for j in 5:
			var seat:=pos(riser,(j-2)*1.925,.0,-.163)
			# Keep one step clear at the end of each run.
			if j==4:continue
			if i==0:sit(seat)
			if not t.restoring:slat(seat,1.892)
	var a:=bank*Vector3(-4.84,.0,-1.331)
	var b:=bank*Vector3(4.84,.0,-1.331)
	t.rail(Town.v2(a),Town.v2(b))
	t.rail(Town.v2(bank*Vector3(-4.83,0.,.886)),Town.v2(bank*Vector3(2.789,0.,.886)))
	cafe_benches()
	flowerbed()

func slat(f:Transform3D,w:float) -> void:
	for s:int in [-1,1]:
		part(f,Vector3(w*.341*s,-.073,.0),.072,.434,.382,IRON,"steel")
		part(f,Vector3(w*.341*s,-.017,.0),.161,.043,.464,CENTRE,"steel")
	for j in 6:
		part(f,Vector3(.0,.345,(j-2.5)*.079),w,.093,.073,FRESH.lightened(.053*sin(j*3.4)),"wood")

func round_bench(f:Transform3D,radius:float) -> void:
	var mid:=radius-.239
	obstacle(f.origin,radius,24)
	for i in 6:
		var q:=pos(f,.0,.0,.0,i*TAU/6.)
		part(q,Vector3(.0,-.119,mid),.219,.444,.374,IRON,"steel")
		sit(pos(q,.0,.0,mid))
	if t.restoring:return
	for r in [mid-.143,mid+.143]:
		ring(f.origin+U*.293,U,r,.047,IRON,"metal",43,6)
	# A thin gap between laths reveals the dark annular metal frame.
	for i in 106:
		var p:=pos(f,.0,.0,.0,i*TAU/106.)
		var color:=OAK.lightened(.192*absf(sin(i*1.213)))
		part(p,Vector3(.0,.305,mid),.069,.14,.488,color,"wood")
		if i%6==0:
			var bolt:=p*Vector3(.0,.445,mid-.125)
			rod(bolt,bolt+U*.003,.011,ZINC,"steel",6)

func flowerbed() -> void:
	var p:=t.gy(107.74,-211.74)
	obstacle(p,1.595,21)
	var rows:=[]
	var colors:=[]
	for i in 49:
		var q:=Transform3D(Basis(U,i*TAU/49.),p)
		part(q,Vector3(.0,-.139,1.583),.201,.365,.162,Color("c9c7bc"),"stone")
		part(q,Vector3(.0,.188,1.588),.202,.051,.172,WHITE,"stone")
	rod(p+U*.021,p+U*.158,1.505,Color("4c463c"),"stone",41)
	for i in 117:
		var angle:=i*2.39996323
		var r:=sqrt((i+.416)/117.)*1.418
		var size:=.295+.151*absf(sin(i*1.347))
		var v:=p+Vector3(cos(angle)*r,.143,sin(angle)*r)
		rows.append(Transform3D(Basis(U,angle).scaled_local(Vector3(size,size,size)),v))
		colors.append(Color(.183 if r<.86 else .926,dice.randf(),dice.randf()))
	t.many(preload("res://game/boulevard.gd").blossoms(),rows,colors,103.)

func cafe_benches() -> void:
	# Two short rows and the lateral bench seen looking uphill in 2020.
	# Shorten the bay to leave the more recent ticket booth accessible.
	var f:=Transform3D(Basis(U,-.553),Vector3(48.5,22.39,-302.1))
	for s:int in [-1,1]:
		for side:int in [-1,1]:
			var seat:=pos(f,s*1.058,.0,1.67*side,PI if side>0 else .0)
			sit(seat,"У кафе")
			slat(seat,1.669)
			var basket:=pos(f,s*2.551,.0,1.82*side,PI if side>0 else .0)
			bin_box(basket)
	var lateral:=pos(f,-2.523,.0,.0,PI*.5)
	sit(lateral,"У кафе")
	slat(lateral,1.991)

func bin_box(f:Transform3D) -> void:
	rect(f,.521,.433)
	if t.restoring:return
	part(f,Vector3(.0,-.08,.0),.347,.615,.351,IRON,"steel")
	part(f,Vector3(.0,.481,.0),.443,.051,.415,DARK,"steel")
	for side:int in [-1,1]:
		part(pos(f,.192*side,.0,.0).rotated_local(B,-side*.079),Vector3(.0,-.044,.0),
			.038,.785,.422,CENTRE,"steel")
		part(f,Vector3(.0,.522,side*.195),.476,.214,.046,IRON,"steel")
		part(f,Vector3(.224*side,.721,.0),.058,.029,.438,LIGHT_RIM,"steel")
		for i in 8:
			part(f,Vector3(.0,.143+i*.074,side*.212),.365+i*.011,.063,.041,FRESH,"wood")

const LIGHT_RIM:=Color("8e8f91")
func slope() -> void:
	# An undulating retaining edge on the high side of the open square.
	# The lower run changes direction at the fork to the children's area.
	var knots:PackedVector3Array=[]
	for i in WALL.size()-1:
		var a:Vector2=WALL[maxi(i-1,0)]
		var b:Vector2=WALL[i]
		var c:Vector2=WALL[i+1]
		var d:Vector2=WALL[mini(i+2,WALL.size()-1)]
		var n:=ceili(b.distance_to(c)/.557)
		for j in n:
			var p:=b.cubic_interpolate(c,a,d,float(j)/n)
			knots.append(t.gy(p.x,p.y))
	var end:Vector2=WALL.back()
	knots.append(t.gy(end.x,end.y))
	for j in knots.size()-1:
		var a:=knots[j]
		var b:=knots[j+1]
		var v:=(b-a)*Vector3(1.,.0,1.)
		var f:=Transform3D(Basis(U,atan2(-v.z,v.x)),(a+b)*.5)
		var d:=v.length()
		t.rail(Town.v2(a),Town.v2(b))
		if t.restoring:continue
		var rise:=.761+.106*sin(j*.183)
		for i in 6:
			var col:=GRANITE.lightened(.151*absf(sin(j*.448+i*6.132)))
			part(f,Vector3(.0,rise-.927+i*.151,.0),d-.006,.147,.352,col,"stone")
		part(f,Vector3(.0,-.731,.0),d+.016,.976,.312,GRANITE,"stone")
		part(f,Vector3(.0,rise-.022,.0),d+.004,.103,.461,ALLOY,"stone")
	for anchor in [Vector3(98.74,-244.81,-.667),Vector3(103.71,-241.02,-.681),Vector3(115.23,-234.30,-.517)]:
		var p:=t.gy(anchor.x,anchor.y)
		var seat:=Transform3D(Basis(U,anchor.z),p)
		sit(seat)
		slat(seat,1.914)
		for side:int in [-1,1]:
			var q:=seat*Vector3(.671*side,.0,-.116)
			rod(q-U*.14,q+U*.486,.038,IRON,"steel",7)
