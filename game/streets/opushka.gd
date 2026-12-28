extends "res://game/commercial.gd"
## Кафе «На опушке». Southwest veranda beside the fairground.
## The long eave above the stairs faces southeast. The return window
## faces the blue bumper car roof, with the Ferris wheel beyond it.

const F:=Transform3D(Basis(U,-.669),Vector3(71.69,24.94,-346.17))
const IRON:=Color("2d3034")
const ROOF:=Color("364e67")
const SOFFIT:=Color("c29663")
const SIDING:=Color("464d52")
const LIP:=Color("61656a")
const CEDAR:=Color("725648")
const FASCIA:=Color("594b43")
const WARM:=Color("ffe2b8")
const FOUNDATION:=Color("5a554c")
const SEAT:=Color("434749")
const ENTRY:=5.16
const APRON:=8.32
const RISE:=.157
const AWNING:=3.27
const FRONT:=3.353
const EAVE:=6.314
const HALF:=5.627
const REAR:=-5.601
const NOSE:=8.521
const CENTRE:=(NOSE+REAR)*.5
const FLOWERS=preload("res://game/boulevard.gd")
var plants: Array=[]
var colours: Array=[]

func build() -> void:
	dice.seed=20220816
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://game/sh/avenues_cafe.gdshader")
	t.mats.opushka=glass
	if not t.mats.has("av_glass"):
		var standard:=ShaderMaterial.new()
		standard.shader=preload("res://game/sh/avenues_glass.gdshader")
		t.mats.av_glass=standard
	var center:=pos(F,.0,.0,(FRONT+REAR)*.5)
	rect(center,HALF*2.,FRONT-REAR)
	var deck:=pos(F,.0,.0,(NOSE+FRONT)*.5)
	t.add_deck(deck,HALF*2.+.027,NOSE-FRONT+.039,F.origin.y)
	top_rails()
	approach()
	terrace()
	menu()
	for x in [-4.805,4.103]:
		t.small_lamp(F*Vector3(x,2.296,4.09),.254)
	t.small_lamp(F*Vector3(6.276,2.338,5.057),.175)
	if not plants.is_empty():t.many(FLOWERS.blossoms(),plants,colours,79.)
	if t.restoring:return
	decking()
	roof()
	walls()
	furniture()

func decking() -> void:
	part(F,Vector3(.0,-2.636,CENTRE),11.245,2.411,NOSE-REAR,FOUNDATION,"stone")
	part(F,Vector3(.0,-.294,CENTRE),11.299,.198,NOSE-REAR+.057,FASCIA,"wood")
	part(F,Vector3(.0,-.099,(FRONT+REAR)*.5),11.218,.108,FRONT-REAR,SOFFIT,"wood")
	var count:=33
	var step_:=(NOSE-FRONT)/count
	for i in count:
		var col:=CEDAR.lightened(.086+.059*sin(6.984*i))
		part(F,Vector3(.0,-.097,FRONT+(i+.5)*step_),11.265,.097,step_-.005,col,"wood")
	for s:int in [-1,1]:
		var f:=pos(F,s*HALF,-.469,CENTRE,s*PI*.5)
		part(f,Vector3.ZERO,NOSE-REAR+.052,.381,.097,SIDING,"wood")
		part(f,Vector3(.0,.357,.026),NOSE-REAR+.059,.063,.078,LIP,"steel")
		for i in 77:
			part(f,Vector3((i-38)*.181,-1.7,-.018),.174,1.763,.177,FASCIA.darkened(.07*cos(i*2.18)),"post")
	for i in 60:
		part(F,Vector3((i-29.5)*.187,-2.,NOSE+.037),.182,1.776,.105,FASCIA,"post")
	part(F,Vector3(.0,-.243,NOSE+.047),11.287,.186,.114,IRON,"wood")

func approach() -> void:
	var run:=(APRON-HALF)/8.
	var stair:=pos(F,HALF,.0,ENTRY,PI*.5)
	for j in 8:
		var step_:=pos(stair,.0,-RISE*(j+1),run*(j+.5))
		t.add_deck(step_,3.09,run+.026,step_.origin.y)
		part(step_,-U*1.383,3.051,1.314,run,FASCIA,"post")
		part(step_,-U*.069,3.078,.069,run+.021,CEDAR.lightened(.128-.036*cos(j*2.)),"wood")
		part(step_,Vector3(.0,-.062,run*.5+.013),3.082,.054,.021,Color("968979"),"steel")
		for s:int in [-1,1]:
			if j in [1,3,5,7]:
				flowerpot(pos(step_,1.611*s,-.056,.0),.269 if j%4 else .216)
			part(step_,Vector3(1.539*s,-.209,.0),.081,.206,run+.012,IRON,"wood")
	for s:int in [-1,1]:
		var x:=s*1.488
		var b:=stair*Vector3(x,.0,-.022)
		var a:=stair*Vector3(x,-RISE*8.,run*8.-.04)
		var c:=stair*Vector3(x,.0,-.457)
		pipe([a+U*.912,b+U*.939,c+U*.939],.026,SEAT,"steel",7)
		rod(a+U*.484,b+U*.514,.019,SEAT,"steel",6)
		for j in 14:
			var p:=a.lerp(b,j/13.)
			var w:=.021 if j in [0,6,13] else .011
			part(Transform3D(stair.basis,p),-U*.176,w*2.,1.112,w*2.,IRON,"steel")
			if j in [0,6,13]:rod(p-U*.132,p+U*.051,.048,SEAT,"steel",7)
		rod(c,c+U*.963,.022,SEAT,"steel",6)
		t.rail(Town.v2(a),Town.v2(c))

func flowerpot(f: Transform3D,r: float) -> void:
	lathe(f,PackedVector2Array([Vector2(.126,-.181),Vector2(.146,.0),
		Vector2(r*.816,.197),Vector2(r*.857,.205),Vector2(r*.861,.248),Vector2(r*.736,.254),
		Vector2(r*.713,.201)]),Color("5a6147"),"enamel",13)
	rod(f.origin+U*.167,f.origin+U*.216,r*.716,Color("504333"),"stone",11)
	for j in 12:
		var a:=j*2.4
		var size:=.19+.078*sin(j*.316)
		var p:=f*Vector3(.472*r*cos(a),.18+.061*float(j)/12.,.471*r*sin(a))
		plants.append(Transform3D(Basis(U,a*1.826).scaled_local(Vector3(size,size*1.238,size)),p))
		colours.append(Color(.066 if j%4 else .939,dice.randf(),dice.randf()))

func top_rails() -> void:
	for q in [[Vector2(-5.537,3.321),Vector2(-5.537,8.48)],
				[Vector2(-5.535,8.434),Vector2(5.536,8.434)],
				[Vector2(5.533,8.46),Vector2(5.533,6.657)]]:
		var a:=F*Vector3(q[0].x,.0,q[0].y)
		var b:=F*Vector3(q[1].x,.0,q[1].y)
		t.rail(Town.v2(a),Town.v2(b))
		var count:=ceili(a.distance_to(b)/1.182)
		for i in count+1:
			var p:=a.lerp(b,i/float(count))
			rod(p,p+U*1.051,.023,SEAT,"steel",6)
			if not i:continue
			var prev:=a.lerp(b,(i-1)/float(count))
			rod(p+U*.143,prev+U*.973,.014,SEAT,"steel",6)
			rod(p+U*.973,prev+U*.143,.014,SEAT,"steel",6)
		for y in [.139,.987,1.06]:
			rod(a+U*y,b+U*y,.026 if y>1. else .017,IRON,"steel",7)
	for x in [-5.434,5.434]:
		var p:=F*Vector3(x,0.,8.368)
		part(Transform3D(F.basis,p),Vector3.ZERO,.247,3.022,.242,IRON,"post")
		obstacle(p,.147,8)
	# Orange-clad supports in the winter frontal photograph.
	for size in [[-.029,1.27,5.759],[-4.363,.638,3.431]]:
		var pier:=pos(F,size[0],.0,8.094)
		var w:float=size[1]
		var h:float=size[2]
		rect(pier,w,.69)
		if t.restoring:continue
		part(pier,Vector3(.0,-.091,.0),w-.072,h+.084,.607,FASCIA,"wood")
		var n:=ceili(h/.166)
		for j in n:
			var ochre:=Color("bd552f").lightened(.024*sin(j*2.721))
			part(pier,U*(h*j/n),w,h/n-.006,.659,ochre,"wood")
		for side:int in [-1,1]:
			var x:=side*(w*.5-.021)
			part(pier,Vector3(x,.0,.316),.044,h,.044,Color("9b4524"),"post")
		part(pier,Vector3.ZERO,w+.034,.076,.704,IRON,"steel")
		# A triangular wooden cap meets the rafters, with no floating ends.
		for j in 16:
			var x:=(float(j)-7.5)*w/16.
			var top:=6.285-absf(x+float(size[0]))*.585
			if top>h+.004:
				part(pier,Vector3(x,h-.01,.0),w/16.+.001,top-h+.009,.635,Color("b65231"),"post")

func roof() -> void:
	# A broad navy sheet-metal gable continues out over the open veranda.
	var rise:=3.694
	var run:=Vector2(EAVE,rise).length()
	var angle:=atan2(rise,EAVE)
	for s:int in [-1,1]:
		var r:=pos(F,0.,6.578,1.043).rotated_local(B,-s*angle)
		var mid:=s*run*.5
		part(r,Vector3(mid,-.149,.0),run,.156,16.337,ROOF,"slate")
		part(r,Vector3(mid,-.279,.0),run,.136,16.277,SOFFIT,"wood")
		part(r,Vector3(s*run,-.264,.0),.107,.249,16.327,SIDING,"metal")
		for z in [-8.121,8.121]:
			part(r,Vector3(mid,-.297,z),run,.223,.149,IRON,"wood")
			part(r,Vector3(mid,-.082,z),run,.09,.159,LIP,"steel")
		for i in 25:
			part(r,Vector3(mid,.006,(i-12)*.672),run,.039,.037,ROOF.lightened(.033),"metal")
		var out:=F*Vector3(s*6.267,2.567,-7.076)
		var eave:=F*Vector3(s*6.267,2.567,9.068)
		rod(out,eave,.072,LIP,"steel",10)
		var drain:=F*Vector3(s*5.78,.0,-5.119)
		pipe([out+F.basis.z*1.957,drain+U*2.228,drain-U*.773,drain-U*.894+F.basis.x*s*.237],.051,IRON,"steel",9)
		for z in [-5.458,3.298,8.391]:
			part(r,Vector3(mid,-.403,z-1.043),run,.163,.161,CEDAR,"wood")
		var last:=out
		for i in 56:
			var p:=out.lerp(eave,i/55.)-U*(.101+.025*sin(i*.766))
			rod(last,p,.007,IRON,"enamel",5)
			rod(p,p-U*.034,.017,IRON,"enamel",6)
			lathe(Transform3D(Basis.IDENTITY,p-U*.052),PackedVector2Array([Vector2(.008,-.034),
				Vector2(.027,-.015),Vector2(.027,.007),Vector2(.011,.026)]),WARM,"led",7)
			last=p
		# The gable at the terrace is open. The triangular transom is
		# recessed all the way to the doors, under the sloping soffits.
		var a:=F*Vector3(.0,2.615,-5.56)
		var b:=a+F.basis.x*(5.603*s)
		var c:=b+U*.464
		var d:=a+U*3.743
		t.quad("wood",a,b,c,d,SOFFIT,Rect2(0,0,5.603,3.74))
		t.quad("wood",b,a,d,c,SIDING,Rect2(0,0,5.603,3.74))
		for j in 17:
			var soffit:=pos(r,s*(.24+j*.414),-.302,(FRONT+NOSE)*.5-1.043)
			part(soffit,Vector3.ZERO,.407,.026,NOSE-FRONT+.81,
				SOFFIT.darkened(.052*absf(sin(j*2.813))),"wood")
	# The warm roof lining and open stair landing are seen on the side view.
	part(F,Vector3(.0,2.613,(FRONT+REAR)*.5),11.367,.176,FRONT-REAR,SOFFIT,"wood")
	var transom:=pos(F,.0,.0,FRONT)
	for i in 12:
		var x:=(i-6)*.934
		var p:=transom*Vector3(x,2.588,.015)
		var q:=p+transom.basis.x*.934
		var a:=3.681-absf(x)*.585
		var b:=3.681-absf(x+.934)*.585
		t.quad("opushka",p,q,q+U*b,p+U*a,Color.BLACK,Rect2(0.,0.,.934,maxf(a,b)))
		part(transom,Vector3(x,2.541,.039),.064,a+.048,.124,IRON,"enamel")
	part(transom,Vector3(5.604,2.536,.039),.062,.492,.124,IRON,"enamel")
	part(transom,Vector3(.0,2.599,.041),11.231,.114,.146,IRON,"enamel")
	part(transom,Vector3(.0,3.564,.041),9.346,.067,.129,IRON,"enamel")
	rod(F*Vector3(.0,6.588,-7.168),F*Vector3(.0,6.588,9.299),.082,LIP,"metal",9)


func panel(f: Transform3D,w: float,base: float,h: float) -> void:
	if w<.02 or h<.02:return
	part(f,Vector3(0.,base,-.029),w,h,.128,IRON,"wood")
	var count:=maxi(1,roundi(h/.168))
	for i in count:
		var step_:=h/count
		var c:=SIDING.lightened(.018+.016*sin(i*3.771+w))
		part(f,Vector3(0.,base+step_*i,.037),w,step_-.008,.034,c,"wood")
	part(f,Vector3(0.,base,-.11),w,h,.075,SOFFIT,"wood")

func vista(f: Transform3D,w: float,sill: float,n: int,gable: bool,door:=false) -> void:
	var a:=f*Vector3(-w*.5,sill,.011)
	var b:=f*Vector3(w*.5,sill,.011)
	var ledge:=U*(2.567-sill)
	t.quad("opushka" if gable else "av_glass",a,b,b+ledge,a+ledge,Color.BLACK,Rect2(0,0,1,1))
	for i in n+1:
		var x:=(i/float(n)-.5)*w
		part(f,Vector3(x,sill,.028),.068,2.577-sill,.133,IRON,"enamel")
	for y in [sill,2.071,2.512]:
		part(f,Vector3(0.,y,.029),w+.035,.068,.134,IRON,"enamel")
	if sill>.1:
		panel(f,w,.0,sill)
		part(f,Vector3(.0,sill-.022,.061),w+.074,.048,.161,LIP,"steel")
		var pane:=pos(f,.0,sill+.417,.078)
		for s:int in [-1,1]:
			part(pane,Vector3(s*(w*.5/n-.03),0.,0.),.043,1.623-sill,.057,SEAT,"enamel")
		part(pane,Vector3.ZERO,w/n,.053,.058,SEAT,"enamel")
	if door:
		for s:int in [-1,1]:
			part(f,Vector3(s*(w*.5-.036),.0,.068),.068,2.095,.079,SEAT,"enamel")
		var u:=f*Vector3(-.351,.763,.091)
		pipe([u,u+f.basis.z*.078,u+f.basis.z*.078+U*.624,u+U*.624],.022,ALU,"steel",7)
		part(f,Vector3(.0,.0,.064),w,.058,.176,LIP,"steel")

func walls() -> void:
	# Facing the rides. The poster is fixed to the glass of the right door.
	var front:=pos(F,0.,0.,FRONT)
	var x:=-HALF
	for cell in [[.48,0],[2.784,3],[.584,0],[2.481,3],[.497,0],[2.759,3],[1.046,1],[.623,0]]:
		var w:float=cell[0]
		var f:=pos(front,x+w*.5,.0,.0)
		if cell[1]==0:
			panel(f,w,0.,2.647)
			if w<.6:
				var p:=f*Vector3(.0,1.954,.067)
				rod(p,p+f.basis.z*.099,.102,LIP,"enamel",13)
				rod(p+f.basis.z*.091,p+f.basis.z*.127,.094,WARM,"lamp",13,.08)
		else:
			vista(f,w,.0 if cell[1]==1 else .371,cell[1],true,cell[1]==1)
		x+=w
	# Two tripartite windows on each side under the continuous lamp string.
	for s:int in [-1,1]:
		var f:=pos(F,HALF*s,.0,(FRONT+REAR)*.5,PI*.5*s)
		for i in [-1,1]:
			var pane:=pos(f,i*2.429,0.,.0)
			vista(pane,2.766,.417,3,false)
			panel(pos(f,i*4.144,0.,.0),.67,.0,2.667)
		panel(f,2.096,.0,2.641)
		for z in [REAR+.065,FRONT-.067]:
			part(F,Vector3(s*(HALF-.014),0.,z),.158,2.638,.166,LIP,"post")
	# The less visible uphill wall includes one side door and a service hatch.
	var back:=pos(F,.0,.0,REAR,PI)
	panel(back,11.237,.0,2.618)
	part(back,Vector3(-2.836,.103,.071),1.134,2.208,.091,IRON,"steel")
	part(back,Vector3(-2.836,.167,.112),1.031,2.092,.078,SIDING,"enamel")
	part(back,Vector3(-2.427,1.146,.178),.113,.036,.051,ALU,"steel")
	part(back,Vector3(3.203,.947,.071),1.956,1.099,.143,IRON,"metal")
	for j in 10:
		part(back,Vector3(3.203,.993+j*.102,.159),1.821,.094,.069,LIP,"steel")
	# Narrow electrical box and camera on the right, outside the queue.
	var upper:=pos(F,5.756,2.436,2.874,PI*.5)
	part(upper,Vector3(.0,.031,.0),.131,.134,.171,LIP,"steel")
	var camera:=pos(upper,.0,.0,.093,-.584).rotated_local(R,.462)
	part(camera,Vector3(.0,-.067,.044),.126,.129,.232,ALU,"enamel")
	rod(camera*Vector3(.0,.0,.16),camera*Vector3(.0,.0,.178),.049,IRON,"steel",11)

func menu() -> void:
	# Rectangle and title follow the photograph of the glass entry.
	var f:=pos(F,4.486,1.407,FRONT+.047)
	part(f,-U*.284,.448,.568,.018,Color("3c302d"),"enamel")
	letters("Кафе",pos(f,.0,.214,.015),.15,.048,WARM,.002)
	letters("«На Опушке»",pos(f,.0,.139,.015),.387,.054,WARM,.002)
	letters("РЕЖИМ РАБОТЫ",pos(f,.0,.063,.015),.242,.026,CHALK,.002)
	letters("10⁰⁰–20⁰⁰",pos(f,.0,-.04,.015),.391,.079,WARM,.002)
	letters("БЕЗ ОБЕДА И ВЫХОДНЫХ",pos(f,.0,-.145,.015),.401,.023,WARM,.002)
	# Small easel beside the upper handrail.
	var sign_:=pos(F,5.278,.04,4.084,PI*.5-.164).rotated_local(R,-.157)
	part(sign_,Vector3.ZERO,.668,.849,.078,SOFFIT,"wood")
	part(sign_,Vector3(.0,.044,.042),.603,.758,.013,Color("3b434e"),"enamel")
	letters("Мороженое",pos(sign_,.0,.681,.055),.552,.08,MARBLE,.003)
	letters("от 30 руб.",pos(sign_,.0,.556,.055),.448,.071,CHALK,.003)
	letters("КОФЕ",pos(sign_,.0,.366,.055),.35,.105,CHALK,.003)
	letters("Выпечка",pos(sign_,.0,.197,.055),.481,.078,MARBLE,.003)
	obstacle(sign_.origin,.287,9)

func table(f: Transform3D,exposed: bool) -> void:
	var c:=FASCIA if exposed else SOFFIT
	part(f,U*.697,.742,.056,.714,c,"wood")
	for s:int in [-1,1]:
		for i in [-1,1]:
			part(f,Vector3(.313*s,0.,.274*i),.027,.7,.027,IRON,"enamel")
	for side:int in [-1,1]:
		var chair:=pos(f,.619*side,.0,.062*side,-side*PI*.5)
		part(chair,U*.425,.409,.037,.387,SEAT,"enamel")
		for s:int in [-1,1]:
			part(chair,Vector3(s*.183,.0,-.184),.024,.817,.021,IRON,"enamel")
			part(chair,Vector3(s*.183,.0,.178),.024,.447,.021,IRON,"enamel")
		part(chair,Vector3(.0,.668,-.182),.396,.142,.025,SEAT,"enamel")
	if exposed:rect(f,1.629,.71)

func terrace() -> void:
	for q in [[-3.682,4.46,.079],[-.832,4.441,-.069],[2.119,4.458,.089],
				[-3.469,7.163,.112],[-.792,7.121,-.041],[2.177,7.23,-.091]]:
		table(pos(F,q[0],.0,q[1],q[2]),true)
	for i in 8:
		if i in [0,3,4]:continue
		var f:=pos(F,-4.823+i*1.382,.915,8.468)
		part(f,Vector3(.0,.0,.096),1.074,.167,.205,Color("525b48"),"wood")
		part(f,Vector3(.0,.159,.094),1.004,.016,.167,Color("51463c"),"stone")
		for j in 9:
			var size:=.213+dice.randf_range(-.02,.054)
			plants.append(pos(f,(j-4)*.109,.141,.073,dice.randf()*TAU).scaled_local(Vector3.ONE*size))
			colours.append(Color(.034 if j%3 else .976,dice.randf(),dice.randf()))

func furniture() -> void:
	for i in 3:
		for j in 2:
			var f:=pos(F,(i-1)*3.211,.019,1.877-j*3.31)
			table(f,false)
			var p:=f*Vector3(.0,2.105,.0)
			rod(p,p+U*.489,.009,IRON,"steel",6)
			rod(p,p+U*.19,.178,Color("a77b54"),"enamel",14,.063)
			rod(p-U*.042,p+U*.021,.094,WARM,"lamp",9,.14)
	part(F,Vector3(.0,.0,-3.785),5.394,.978,.851,FASCIA,"wood")
	part(F,Vector3(.0,.974,-3.78),5.571,.084,1.039,SOFFIT,"wood")
	for j in 3:
		var y:=1.154+j*.43
		part(F,Vector3(0.,y,-5.27),6.385,.062,.36,SOFFIT,"wood")
		part(F,Vector3(.0,y+.061,-5.332),6.21,.034,.054,WARM,"led")
		for i in 13:
			var p:=pos(F,(i-6)*.448,y+.064,-5.258)
			rod(p.origin,p.origin+U*(.161+.079*cos(i+j)),.081,CREAM,"enamel",7)
