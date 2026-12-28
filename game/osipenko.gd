extends "res://game/detail.gd"
## Eaves, timber sashes, metalwork, gates and the verge along Osipenko.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const WHITE:=Color("d9d8d1")
const ZINC:=Color("959a98")
const IRON:=Color("43423d")
const PIPE:=Color("bdad62")
const CONCRETE:=Color("acaaa1")
const RUBBER:=Color("323136")
const Signs=preload("res://game/streets.gd")
# Wall finish, frame, trim, windows facing the street, front gable, roof pitch.
const PALETTE={
	2:["brickw","dba468","e6d6c6","f6eddc",4,false, .43],
	4:["plaster","d6c6a9","634435","685442",4,false,.32],
	6:["brickw","d6cdb8","dcd9d1","f1e8d1",4,false,.389],
	8:["brickw","c9c2b6","e4e2dc","c9c2b6",4,false,.367],
	10:["plaster","d9d4c8","d7d4ca","dedbd2",4,false,.461],
	12:["planks","7d4733","91b0a7","fbf8de",3,false,.514],
	14:["brickw","d8d2c6","e4e2dc","d8d2c6",3,false,.473],
	16:["brickw","d3cdbe","9d7657","e9e3d6",2,true,.398],
	18:["planks","999d96","c4c6c1","d1c9b9",4,false,.341],
	20:["planks","caa46e","bda987","e8d7af",3,false,.484],
	22:["planks","957e5c","b7ada0","d3d4c9",3,false,.427],
	24:["brickw","dfad81","ece4d5","dcd8c7",3,true,.69]
}

func box(f:Transform3D,p:Vector3,w:float,h:float,d:float,c:Color,mat:="paint")->void:
	t.box(mat,f.translated_local(p),Vector3(w,h,d),c,true)

func gable(core:Transform3D,w:float,d:float,top:float,pitch:float,tone:Color,roof:Color,number:=0)->void:
	var span:=w*.5+.421
	var angle:=atan(pitch)
	var ridge:=top+span*pitch
	var slant:=span/cos(angle)
	for side in [-1,1]:
		var f:=core.translated_local(B*d*.5*side).rotated_local(U,0. if side==1 else PI)
		var peak:=f*Vector3(0,ridge,.03)
		t.quad("brickw" if number in [8,14,16] else "planks",f*Vector3(-w*.5,top-.041,0),f*Vector3(w*.5,top-.041,0),peak,peak,tone,Rect2(0,0,w,ridge-top))
		var slope:=core.translated_local(Vector3(side*span*.5,(ridge+top)*.5,0)).rotated_local(B,-side*angle)
		box(slope,Vector3(0,-.071,0),slant,.142,d+.827,WHITE)
		box(slope,Vector3.ZERO,slant+.047,.072,d+.84,roof,"metal")
		for end in [-1,1]:box(slope,Vector3(0,-.109,end*(d*.5+.41)),slant,.177,.054,tone)
		box(f,Vector3(0,top-.035,.039),w,.119,.162,WHITE)
		if number==16:
			box(slope,Vector3(0,-.223,d*.5+.441),slant,.186,.067,Color("f1e7db"))
			box(slope,Vector3(0,-.051,d*.5+.451),slant,.088,.071,Color("714936"))
			rod(f*Vector3(.0,ridge,.459),f*Vector3(w*.5+.426,top,.459),.044,WHITE,"enamel",8)
			continue
		if number in [8,14]:brick_gable(f,w,top,ridge,number)
		else:
			var louvre:=f.translated_local(Vector3(0,top+.276,.019))
			box(louvre,Vector3.ZERO,.76,.638,.082,WHITE)
			box(louvre,B*.044+U*.053,.666,.532,.067,IRON)
			for j in 7:box(louvre,Vector3(0,.085+.072*j,.108),.663,.034,.067,ZINC)
		if side<0:continue
		box(core,Vector3(1.,ridge-1.,-d*.223),.63,1.779,.61,Color("3563b4") if number==14 else Color("946044"),"enamel" if number==14 else "brick")
		box(core,Vector3(1.,ridge+.727,-d*.223),.727,.098,.728,ZINC,"enamel")
		for s in [-1,1]:
			box(core,Vector3(1.+s*.292,ridge+.821,-d*.223),.055,.351,.507,IRON)
		box(core,Vector3(1.,ridge+1.11,-d*.223),.815,.077,.79,IRON)
	box(core,Vector3(0,ridge+.013,0),.237,.106,d+.927,roof,"enamel")

const FIRED:=Color("a8492f")

func brick_gable(f:Transform3D,w:float,top:float,ridge:float,number:int)->void:
	# Red bricks laid into the pale gables, photographed in May 2026.
	box(f,Vector3(0,top-.041,.019),w+.06,.142,.07,FIRED,"brick")
	if number==8:
		for s:float in [-1.,1.]:
			box(f,Vector3(s*.372,top+.98,.016),.118,.79,.063,FIRED,"brick")
			box(f,Vector3(0,top+1.303+.336*s,.016),.862,.118,.063,FIRED,"brick")
			# A stepped cross on each side, three courses high.
			for q:Vector3 in [Vector3(-.23,.49,.3),Vector3(.23,.49,.3),Vector3(0,.572,.34),Vector3(-.23,.654,.3),Vector3(.23,.654,.3)]:
				box(f,Vector3(1.43*s+q.x,top+q.y,.014),q.z,.076,.061,FIRED,"brick")
	else:
		var vent:=f.translated_local(Vector3(0,top+.93,.012))
		box(vent,Vector3.ZERO,.79,.76,.062,FIRED,"brick")
		box(vent,Vector3(0,.121,.035),.531,.518,.033,IRON)

func brick_trim(win:Transform3D,w:float,h:float,panel:bool)->void:
	for s:float in [-1.,1.]:
		box(win,Vector3((w*.5+.119)*s,-.139,-.031),.158,h+.252,.121,FIRED,"brick")
	box(win,Vector3(0,h+.053,-.023),w+.522,.148,.146,FIRED,"brick")
	if panel:
		for q in [[-.61,-.34],[.0,-.34],[.61,-.34],[-.31,-.43],[.31,-.43],[-.61,-.52],[.0,-.52],[.61,-.52]]:
			box(win,Vector3(q[0],q[1],-.041),.3,.078,.094,FIRED,"brick")

func corner_bricks(core:Transform3D,w:float,d:float,top:float)->void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			for j in floori((top-.66)/.24):
				var long:=j%2==0
				box(core,Vector3((w*.5-.108)*x,.632+j*.24,(d*.5-.108)*z),.31 if long else .262,.23,.262 if long else .31,FIRED,"brick")

func brick_porch(wall:Transform3D)->void:
	# Projecting red-brick porch of No. 14, right of the front windows.
	var f:=wall.translated_local(R*4.392)
	var w:=2.913
	var d:=2.247
	var core:=f.translated_local(B*d*.5)
	rect(core,w,d)
	box(core,-U*1.41,w,3.93,d,FIRED,"brick")
	var front:=f.translated_local(B*d)
	box(front,Vector3(.572,.146,.026),1.083,2.081,.089,IRON)
	box(front,Vector3(.572,.171,.077),.964,1.993,.046,Color("4b3832"),"wood")
	box(front,Vector3(.187,1.11,.113),.043,.166,.046,ZINC,"steel")
	box(front,Vector3(.572,-.309,.391),1.44,.439,.804,CONCRETE,"stone")
	var side:=f.translated_local(Vector3(-w*.5,1.343,d*.49)).rotated_local(U,-PI*.5)
	box(side,Vector3(0,-.071,.013),1.391,.731,.075,Color("9d4b38"),"wood")
	box(side,Vector3(0,-.006,.041),1.236,.602,.05,Color("30383b"),"enamel")
	var cover:=core.translated_local(U*2.72).rotated_local(R,.139)
	box(cover,Vector3.ZERO,w+.461,.071,d+.584,Color("2f62ad"),"metal")
	box(cover,Vector3(0,-.108,0),w+.334,.104,d+.446,Color("7b4a36"),"wood")

func upper_bay(core:Transform3D,w:float,d:float,h:float,roof:Color,wall:Color)->void:
	# Two-storey plastered bay at the end seen over the garage of No. 6.
	# Each narrow window sits between two vertical trims on a flat face.
	var center:=core.translated_local(Vector3(.5*w-2.057,0.,.5*d-.031))
	var ground:=PackedVector2Array()
	const N:=5
	var eaves:=PackedVector3Array()
	var peak:=center*Vector3(0.,h+1.972,-.717)
	for i in N+1:
		var theta:=PI*(.2*i-.5)
		var out:=Vector3(sin(theta),.0,cos(theta))
		ground.append(Town.v2(center*(out*2.029)))
		eaves.append(center*(out*2.481+U*(h+.009)))
	t.block(ground)
	for i in N:
		var f:=center.rotated_local(U,PI*(.2*i-.4)).translated_local(B*1.927)
		var width:=1.264
		box(f,Vector3(0,-1.47,-.069),width,2.067,.151,Color("897565"),"footing")
		box(f,Vector3(0,.563,-.103),width,h-.556,.224,wall,"plaster")
		box(f,Vector3(-.602,.587,.027),.077,h-.554,.099,Color("cebb9d"),"plaster")
		box(f,Vector3(.0,h-.207,.025),width,.201,.198,Color("725442"),"wood")
		box(f,Vector3(.0,h-.237,.146),width,.089,.059,Color("493832"),"paint")
		# The lower glazing is hidden from the road at present.
		for floor_index in 2:
			if floor_index==0 and i in [0,4]:continue
			var sill:=1.13+3.03*floor_index
			var win:=f.translated_local(Vector3(0.,sill,.071))
			t.apartments.window(win,floor_index,.815,1.327,false)
			box(win,Vector3(.0,1.338,.047),1.028,.07,.185,Color("604536"))
			box(win,Vector3(.0,-.116,.078),1.079,.077,.291,WHITE)
		var corner:=eaves[i]
		var next:=eaves[i+1]
		t.quad("metal",corner,next,peak,peak,roof,Rect2(0,0,1.501,3.223))
		t.quad("wood",corner-U*.183,next-U*.183,next,corner,Color("594335"),Rect2(0,0,1.501,.183))
		rod(corner,peak,.061,roof.lightened(.11),"enamel",8,-1,false)
		rod(corner-U*.154,next-U*.154,.062,Color("634535"),"enamel",7,-1,false)

func patterned_trim(win:Transform3D,num:int,w:float,h:float,trim:Color,border:Color)->void:
	# Shaped timber casings, bay overhangs and old masonry rebates all
	# project beyond the glass, which remains a separate interior material.
	if num==16:
		var ledge:=Color("d3cbbb")
		for s:float in [-1.,1.]:
			box(win,Vector3((w*.5+.147)*s,-.138,.061),.18,h+.296,.155,ledge,"brickw")
			box(win,Vector3((w*.5+.256)*s,h+.167,.11),.189,.137,.234,WHITE,"brickw")
		box(win,Vector3(0,h+.089,.118),w+.55,.193,.23,ledge,"brickw")
		box(win,Vector3(0,h+.276,.162),w+.796,.073,.343,WHITE,"brickw")
		box(win,Vector3(0,-.134,.124),w+.382,.116,.277,ledge,"brickw")
	if num in [8,14]:brick_trim(win,w,h,false)
	if num in [12,20]:
		var sill:=Color("ebd8b7") if num==20 else border
		var stain:=Color("823e30") if num==20 else trim
		box(win,Vector3(0,h+.119,.081),w+.463,.128,.145,sill,"wood")
		box(win,Vector3(0,h+.233,.099),w+.528,.051,.157,stain)
		for s:float in [-1.,1.]:
			box(win,Vector3((w*.5+.139)*s,-.099,.123),.099,h+.208,.047,stain)
			box(win,Vector3((w*.5+.145)*s,-.242,.122),.066,.169,.069,sill)
			var corner:=win.translated_local(Vector3((w*.5+.128)*s,h+.161,.172))
			box(corner.rotated_local(B,.7854),Vector3(-.063,-.063,.0),.126,.126,.055,stain)
		for i in 7:
			var u:=(i-3)*w*.121
			box(win,Vector3(u,h+.081,.148),.063,.121,.042,stain)
		box(win,Vector3(0,-.178,.118),w+.332,.11,.143,sill)
	if num==6:
		for p:float in [-.49,.49]:
			box(win,Vector3(w*p,.0,.137),.063,h,.044,WHITE)
		box(win,Vector3(.0,h+.076,.078),w+.43,.085,.124,Color("955743"),"brick")
		box(win,Vector3(.0,h+.154,.097),w+.6,.058,.168,WHITE)
	if num==10:
		var wood:=Color("683833")
		for p:float in [-.5,.5]:box(win,Vector3(w*p,-.057,.154),.103,h+.188,.069,wood)
		box(win,Vector3(.0,h-.018,.152),w+.264,.103,.071,wood,"wood")
		box(win,Vector3(.0,-.097,.157),w+.355,.074,.193,wood,"wood")

func entrance_veranda(wall:Transform3D,num:int,w:float,roof:Color)->void:
	var u:=w*.361
	var front:=wall.translated_local(R*u)
	if num==12:
		var stain:=Color("714737")
		var awning:=front.translated_local(Vector3(.0,2.573,.81))
		box(awning.rotated_local(R,.187),Vector3.ZERO,2.389,.135,2.191,roof,"metal")
		box(front,Vector3(.0,.257,.069),1.16,2.327,.161,stain,"planks")
		box(front,Vector3(.0,.426,.184),.991,2.071,.143,Color("684333"),"wood")
		box(front,Vector3(.0,1.47,.263),.689,.731,.037,Color("425758"),"enamel")
		box(front,Vector3(.392,1.211,.288),.066,.156,.064,IRON,"steel")
		var deck:=front.translated_local(B*.694)
		box(deck,-U*.441,2.164,.697,1.447,Color("827562"),"stone")
		t.add_deck(deck,2.164,1.447,deck.origin.y+.256)
		for s:float in [-1.,1.]:
			var p:=front*Vector3(.942*s,.0,1.438)
			rod(p-U*.31,p+U*2.554,.073,stain,"wood",8)
			obstacle(p,.086)
			rod(p+U*1.951,p+U*2.412-front.basis.z*.517,.043,WHITE,"paint",7)
	if num==6:
		for y:float in [.613,2.842,2.971]:
			box(wall,Vector3(0.,y,.047),w-.43,.093,.092,Color("a34c3c"),"brick")
		for s:float in [-1.,1.]:
			for i in 9:
				box(wall,Vector3((.5*w-.219)*s,.731+i*.221,.11),.443,.132,.052,Color("9e493b"),"brick")
	if num==16:
		box(wall,Vector3(.0,2.954,.089),w+.083,.14,.192,WHITE,"brickw")
		box(wall,Vector3(.0,3.086,.082),w+.122,.046,.214,Color("966b58"),"brick")
	if num==20:
		for y:float in [.66,.835,2.886,2.991,3.099]:
			box(wall,Vector3(0.,y,.083),w-.117,.071,.168,Color("b8976a"),"wood")
		box(wall,Vector3(.0,3.221,.133),w+.241,.103,.246,Color("732f25"),"wood")

func home(b:Dictionary)->void:
	var num:=int(b.osip)
	var style:Array=PALETTE[num]
	var r:Array=b.rect
	var core:=Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	var w:float=r[2]
	var d:float=r[3]
	var finish:String=style[0]
	var siding:=Color(style[1])
	var trim:=Color(style[2])
	var border:=Color(style[3])
	var roof:=Color(b.roof)
	if num==24:
		yellow_house(core,w,d,roof)
		return
	var top:float=3.445+3.03*(b.lv-1.)
	if num==16:top=3.428
	rect(core,w,d)
	var socle:=Color("976254") if num in [2,6,12,20] else Color("968775")
	box(core,-2.16*U,w+.11,2.77,d+.114,socle,"footing")
	box(core,.576*U,w,top-.576,d,siding,finish)
	box(core,U*(top-.15),w+.278,.21,d+.278,trim)
	t.apartments.rnd.seed=56+num*79
	t.apartments.address=num
	for k in 4:
		var l:=w if k%2==0 else d
		var distance:=d if k%2==0 else w
		var wall:=core.rotated_local(U,k*PI*.5).translated_local(B*distance*.5)
		var count:=int(style[4]) if not k else maxi(2,floori(l/4.5))
		if num==16:count=2 if k%2==0 else 4
		if num==8 and k==1:
			# Twin small sashes in one red surround face the plot to the east.
			var pair:=wall.translated_local(Vector3(1.94,1.587,.099))
			for s:float in [-1.,1.]:
				var sash:=pair.translated_local(R*s*.501)
				t.apartments.window(sash,0,.803,.774,true)
			box(pair,Vector3(0,-.02,-.022),.197,.83,.131,FIRED,"brick")
			brick_trim(pair,1.814,.774,true)
			count=0
		if finish=="planks":
			for j in 20:
				box(wall,Vector3(0,.71+.135*j,.017),l-.13,.018,.048,siding.darkened(.23))
		for s in [-1,1]:
			box(wall,Vector3((l*.5-.135)*s,.601,.015),.321,top-.653,.099,border,finish if finish=="brickw" else "paint")
		for level in int(b.lv):
			for i in count:
				var x:float=l*((i+.5)/count-.5)
				if k==0:
					if num==4 and i==count-1:continue
					if num==12 and i==count-1:continue
					if num==10:x=[-3.548,-1.996,1.987,3.537][i]
					if num==16:x=-2.217 if i==0 else 1.879
					if num==20:x=[-3.917,-2.163,1.462][i]
					if num==14:
						if i==count-1:continue
						x=[-5.142,-1.306][i]
				var door:=k==(2 if num==8 else 1) and i==count-1 and level==0 and num not in [12,14]
				if door:
					box(wall,Vector3(x,.321,.081),1.136,2.274,.171,IRON)
					box(wall,Vector3(x,.401,.174),.991,2.126,.04,trim,"enamel")
					box(wall,Vector3(x,2.643,.706),1.81,.095,1.557,roof,"metal")
					box(wall,Vector3(x,-.566,.71),1.584,.929,1.415,CONCRETE,"stone")
					continue
				var h:=1.333 if num not in [2,4,24] else 1.476
				var width:=1.382 if num!=16 else 1.611
				if k==0 and num==10:width=1.043
				if k==0 and num==20:width=1.161
				var win:=wall.translated_local(Vector3(x,1.222+level*3.03,.099))
				box(win,Vector3(0,-.087,-.076),width+.267,h+.22,.093,border)
				t.apartments.window(win,level,width,h,num not in [10,12,16,20])
				if k==0:patterned_trim(win,num,width,h,trim,border)
				box(win,Vector3(0,h+.033,.022),width+.317,.107,.194,trim)
				for s in [-1,1]:
					box(win,Vector3((width*.5+.026)*s,-.015,.043),.077,h+.104,.112,trim)
					if num==12:
						box(win,Vector3((width*.5+.17)*s,-.129,.003),.219,h+.117,.135,trim)
						box(win,Vector3((width*.5+.17)*s,h+.079,.016),.206,.184,.131,border)
						ball(win*Vector3((width*.5+.17)*s,h+.148,.08),Vector3.ONE*.064,trim,"paint",7)
		var a:=wall*Vector3(l*.5-.341,top-.107,.226)
		var btm:=t.gy(a.x,a.z)
		pipe([a,btm+U*.478,btm+U*.283+wall.basis.z*.236],.062,ZINC,"steel",9)
		if not k:
			Signs.plate(t,wall.translated_local(Vector3(-l*.5+.776,2.413,.156)),str(num),.411,.395)
			entrance_veranda(wall,num,w,roof)
			if num==14:brick_porch(wall)
			if num in [12,14,20]:
				var p:=wall*Vector3(-l*.341,top-.321,.15)
				rod(p,p+U*2.9,.024,ZINC,"steel")
				for j in 5:
					var v:=wall.basis.x*(.511-j*.051)
					rod(p-v+U*(2.24+.14*j),p+v+U*(2.24+.14*j),.014,IRON)
	if b.hip:t.hip(r,core.origin.y+top,roof)
	elif style[5]:gable(core,w,d,top,style[6],siding,roof,num)
	else:gable(core.rotated_local(U,PI*.5),d,w,top,style[6],border,roof,num)
	if num==4:upper_bay(core,w,d,top,roof,siding)
	if num in [8,14]:corner_bricks(core,w,d,top)

func low_roof(core:Transform3D,w:float,d:float,h:float,rise:float,roof:Color,wall:Color,cover:="metal",face:="brickw")->void:
	var x:=w*.5
	var e:=x+.448
	var z:=d*.5+.431
	var lip:=.448*rise/x
	var base:=core.translated_local(U*h)
	for side:float in [-1.,1.]:
		var f:=base.rotated_local(U,PI if side<0 else .0)
		t.quad(face,f*Vector3(-x,-.013,d*.5),f*Vector3(x,-.013,d*.5),
				f*Vector3(.0,rise,d*.5),f*Vector3(.0,rise,d*.5),wall,Rect2(.0,.0,w,rise))
		var edge:=f*Vector3(e,-lip,z)
		var rear:=f*Vector3(e,-lip,-z)
		var peak:=f*Vector3(0.,rise,z)
		var tip:=f*Vector3(0.,rise,-z)
		t.quad(cover,edge,rear,tip,peak,roof,Rect2(.0,.0,2.*z,edge.distance_to(peak)) if cover=="metal" else Rect2(.0,.0,z,.5*edge.distance_to(peak)))
		t.quad("post",rear-U*.166,edge-U*.166,edge,rear,roof,Rect2(.0,.0,2.*z,.166))
		for p:Vector3 in [edge,f*Vector3(-e,-lip,z)]:
			t.quad("paint",p-U*.196,peak-U*.196,peak,p,Color("d4b68f"),Rect2(.0,.0,e,.196))
			rod(p,peak,.043,roof,"enamel",8,-1,false)
		rod(rear,edge,.076,roof.darkened(.137),"enamel",9)
	rod(base*Vector3(0,rise,-z-.06),base*Vector3(0,rise,z+.06),.092,roof,"metal",9)

func yellow_house(core:Transform3D,w:float,d:float,roof:Color)->void:
	# The upper room faces the drive from a gable, with no full storey
	# below the eaves. A separate narrow outbuilding stands on the left.
	var cream:=Color("d6b788")
	var brick:=Color("ba8854")
	var stain:=Color("664131")
	var h:=4.338
	rect(core,w,d)
	box(core,-U*1.73,w+.146,2.38,d+.137,Color("937664"),"stone")
	box(core,U*.573,w,h-.573,d,cream,"brickw")
	low_roof(core,w,d,h,3.376,roof,cream)
	t.apartments.address=24
	t.apartments.rnd.seed=1247
	for side in 4:
		var g:=core.rotated_local(U,side*PI*.5)
		var face:=g.translated_local(B*(w*.5 if side%2 else d*.5))
		var span:=d if side%2 else w
		for i:float in [-1.,1.]:
			box(face,Vector3((span*.5-.186)*i,.616,.023),.321,h-.627,.098,brick,"brickw")
			var x:=(span*.5-.219)*i
			pipe([face*Vector3(x,h-.087,.474),face*Vector3(x,h-.451,.105),
					face*Vector3(x,.443,.105),face*Vector3(x,.276,.414)],.059,stain,"enamel",9)
		if side==0:
			t.apartments.window(face.translated_local(Vector3(-.193,4.657,.084)),1,1.695,1.636,false)
			box(face,Vector3(-.192,6.311,.088),1.892,.061,.146,brick,"brickw")
			t.apartments.window(face.translated_local(Vector3(-4.18,1.382,.098)),0,1.357,1.573,false)
			box(face,Vector3(-2.212,.242,.11),1.377,2.426,.189,IRON)
			box(face,Vector3(-2.212,.346,.229),1.207,2.234,.091,stain,"post")
			box(face,Vector3(-2.212,1.504,.29),.876,.933,.043,Color("445655"),"enamel")
			box(face,Vector3(-1.783,1.213,.338),.194,.047,.079,ZINC,"steel")
			box(face,Vector3(-2.212,2.79,.602),2.161,.103,1.563,roof,"metal")
			for i in 2:
				var p:=face.translated_local(Vector3(-2.212,0,1.091-.189*i))
				var top:=.145+.133*i
				box(p,-U*.394,1.917,top+.394,2.18-.38*i,Color("978a78"),"stone")
				t.add_deck(p,1.917,2.18-.38*i,p.origin.y+top)
			Signs.plate(t,face.translated_local(Vector3(-3.211,2.577,.117)),"24",.446,.384)
		else:
			for u:float in [-.327,0.,.327]:
				t.apartments.window(face.translated_local(Vector3(u*span,1.431,.091)),0,1.461,1.657,false)
			if side==2:t.apartments.window(face.translated_local(Vector3(.0,4.663,.075)),1,1.331,1.468,false)
	# Stepped roof over the low east extension.
	var wing:=core.translated_local(Vector3(6.979,.0,.609))
	rect(wing,2.805,10.891)
	box(wing,-U*1.442,2.805,4.585,10.891,brick,"brickw")
	var slope:=wing.translated_local(U*3.688).rotated_local(B,-.367)
	box(slope,Vector3.ZERO,3.681,.136,11.67,roof,"metal")
	for s:float in [-1.,1.]:
		var face:=wing.rotated_local(U,PI if s<0. else .0)
		var z:=5.447
		var apex:=face*Vector3(-1.405*s,4.286,z)
		t.quad("brickw",face*Vector3(-1.405,3.128,z),face*Vector3(1.405,3.128,z),
				apex,apex,brick,Rect2(.0,.0,2.81,1.159))
	var chimney:=core.translated_local(Vector3(1.941,5.954,-2.678))
	box(chimney,Vector3.ZERO,.651,1.417,.633,brick,"brick")
	box(chimney,U*1.396,.791,.112,.749,IRON,"metal")
	var p:=core*Vector3(-10.977,0.,-.632)
	var shed:=Transform3D(core.basis,t.gy(p.x,p.z))
	rect(shed,4.661,11.19)
	box(shed,-U*1.138,4.661,3.883,11.19,brick,"brickw")
	low_roof(shed,4.661,11.19,2.737,1.529,Color("793f32"),brick)
	box(shed,Vector3(0,.068,5.621),3.833,2.369,.128,stain,"metal")
	for i in 17:
		box(shed,Vector3((i-8)*.21,.084,5.698),.038,2.301,.034,stain.lightened(.082),"enamel")
	var post:=func(u:float,v:float)->Vector2:return Town.v2(core*Vector3(u,0,v))
	for q in [[-13.358,4.983,-13.341,10.36],[-13.341,10.36,-4.203,10.561],
			[-.762,10.825,1.696,11.159],[1.696,11.159,1.68,13.921],
			[8.527,13.892,8.552,5.82],[8.572,-4.998,9.248,-10.193],
			[9.248,-10.193,6.891,-16.008],[-13.359,-6.221,-13.366,-11.541]]:
		fence(post.call(q[0],q[1]),post.call(q[2],q[3]),stain,4,1.933)
	fence(post.call(-.762,10.825),post.call(.06,9.011),stain,3,1.881,true)
	for u:float in [-4.207,-.763]:
		var point:Vector2=post.call(u,10.685)
		var pillar:=Transform3D(core.basis,t.gy(point.x,point.y))
		box(pillar,-U*.317,.389,2.518,.421,brick,"brickw")
		box(pillar,U*2.186,.437,.116,.458,stain,"metal")

func glass_blocks(f:Transform3D,columns:int,rows:int)->void:
	var w:=columns*.202
	var h:=rows*.202
	box(f,Vector3(0.,-.017,-.071),w+.042,h+.032,.086,Color("968f7c"),"stone")
	for i in columns:
		for j in rows:
			var u:=(i+.5-.5*columns)*.202
			var glass:=f.translated_local(Vector3(u,j*.202,.0))
			var tint:=Color("8ea7a1").lerp(Color("445458"),fposmod((i*3+j)*.431,.53))
			box(glass,Vector3(0.,.0,-.021),.179,.18,.067,tint,"enamel")
			box(glass,Vector3(.0,.034,.012),.109,.117,.012,tint.darkened(.174),"enamel")

func bay(row:Array,index:int)->void:
	var gable_roof:=index==9
	var at:=t.gy(row[0],row[1])
	var f:=Transform3D(Basis(U,-.219 if gable_roof else -.034),at)
	var w:float=row[2]
	var d:float=row[3]
	var front:=Color(row[4])
	var base:=Color(row[5])
	var roof:=Color(row[6])
	var core:=f.translated_local(-B*d*.5)
	var y:=2.945 if index==0 else 2.678
	rect(core,w,d)
	box(core,-U*1.615,w,y+1.615,d,base,"brick" if index==0 else "brickw")
	box(core,U*(y-.133),w+.186,.172,d+.181,CONCRETE,"stone")
	if gable_roof or index==3:
		low_roof(core,w,d,y+.017,1.067 if gable_roof else .997,roof,base)
		for s:float in [-1.,1.]:
			box(f,Vector3((.5*w-.157)*s,-.26,.032),.372,y+.267,.154,base.lightened(.134),"brickw")
		box(f,Vector3(0,y-.12,.042),w+.038,.224,.133,base.darkened(.21),"brickw")
	else:
		var slope:=core.translated_local(U*(y+.157)).rotated_local(R,-.036)
		box(slope,Vector3.ZERO,w+.345,.074,d+.447,roof,"metal")
		box(f,Vector3(0,y+.016,.127),w+.377,.19,.075,roof)
		box(f,Vector3(0,y+.192,.151),w+.387,.046,.128,roof.lightened(.145),"enamel")
		var run:=f*Vector3(.0,y+.197,.274)
		rod(run-f.basis.x*(.5*w+.13),run+f.basis.x*(.5*w+.13),.076,roof,"enamel",9)
	var n:=2 if index in [2,5] else 1
	var span:=minf(4.24,w/n-.491)
	if index==0:span=3.721
	if index==3 or index==7:span=2.973
	var roll:=index in [0,7,9]
	for slot in n:
		var tr:=f.translated_local(R*w/n*(slot+.5-.5*n))
		box(tr,Vector3(0,-.131,.037),span+.079,2.533,.137,Color("393735"),"steel")
		var panel:=front.darkened(.113*slot)
		if roll:
			box(tr,Vector3(.0,-.058,.114),span-.093,2.36,.059,panel,"enamel")
			for j in 17:
				box(tr,Vector3(.0,.054+.134*j,.139),span-.118,.019,.027,panel.darkened(.218))
			box(tr,Vector3(.0,.16,.173),.23,.059,.054,IRON,"steel")
		else:
			for side:float in [-1.,1.]:
				var u:=span*.249*side
				box(tr,Vector3(u,.013,.124),span*.494,2.287,.073,panel,"enamel")
				for j:float in [.21,1.921]:
					box(tr,Vector3(u*1.93,j,.163),.087,.251,.084,panel.darkened(.363))
					rod(tr*Vector3(u*1.958,j-.029,.195),tr*Vector3(u*1.958,j+.267,.195),.034,ZINC,"steel",7)
			box(tr,Vector3(.044,1.02,.191),.173,.157,.046,IRON)
			ring(tr*Vector3(.067,1.057,.211),tr.basis.z,.064,.013,ZINC)
		box(tr,Vector3(0,2.383,.214),span+.174,.061,.446,roof,"enamel")
		for side:float in [-1.,1.]:
			box(tr,Vector3(.494*span*side,.0,.169),.074,2.38,.116,panel.lightened(.076))
	if index==0:
		for s:float in [-1.,1.]:
			glass_blocks(f.translated_local(Vector3(2.435*s,2.113,.09)),3,3)
			box(f,Vector3(2.431*s,1.983,.092),.716,.089,.147,CONCRETE,"stone")
			box(f,Vector3(s*3.018,-.223,.022),.246,3.184,.143,Color("9b614d"),"brick")
	if index in [3,7]:
		for s:float in [-1.,1.]:
			box(f,Vector3(2.184*s,.0,.058),.234,2.57,.14,Color("c4bcb0"),"brickw")
			box(f,Vector3(2.184*s,2.47,.081),.261,.113,.168,IRON,"enamel")

func back_plot(row:Array,index:int)->void:
	var anchor:=t.gy(row[0],row[1])
	var f:=Transform3D(Basis(U,-row[4]),anchor)
	var w:float=row[2]
	var d:float=row[3]
	var h:float=row[5]
	var base:=Color(row[6])
	var roof:=Color(row[7])
	var end:=f.translated_local(B*d*.5)
	rect(f,w,d)
	if int(row[8])==3:
		# Narrow polytunnels with curved hoops and a light ridge.
		var r:=.5*d
		var sill:=h-r*.762
		box(f,-U*.744,w,.744+sill,d,Color("aaa89b"),"planks")
		var side:=f.basis.x*w*.5
		var runs:=ceili(w/1.803)
		for i in 8:
			var a:=PI*i/8.
			var b:=PI*(i+1.)/8.
			var p:=f*Vector3(0.,sill+sin(a)*r*.762,cos(a)*r)
			var q:=f*Vector3(0.,sill+sin(b)*r*.762,cos(b)*r)
			t.quad("enamel",p-side,p+side,q+side,q-side,roof,Rect2(0,0,w,p.distance_to(q)))
			for s:float in [-1.,1.]:
				var mid:=f.origin+side*s+U*sill
				t.quad("paint",mid,p+side*s,q+side*s,mid,roof,Rect2(0,0,r,r))
			for j in runs+1:
				var off:=side*(2.*j/runs-1.)
				rod(p+off,q+off,.024,ZINC,"enamel",5,-1,false)
		box(end,Vector3(.0,-.17,.039),.947,h*.516,.075,Color("7d9486"),"wood")
		return
	if index==0:
		limestone_hall(f,w,d,h)
		return
	box(f,-U*1.717,w,h+1.717,d,base,"plaster" if index<2 else "planks")
	box(f,-U*.714,w+.083,.965,d+.083,Color("817669"),"footing")
	if int(row[8])==1:
		if index<2:
			low_roof(f.rotated_local(U,PI*.5),d,w,h,.726,roof,base)
		else:
			low_roof(f,w,d,h,.609,roof,base)
	else:
		var slope:=f.translated_local(U*(h+d*.016)).rotated_local(R,-.037)
		box(slope,Vector3(.0,.0,.0),w+.231,.104,d+.327,roof,"metal")
		box(end,Vector3(.0,h-.024,.053),w+.239,.144,.171,roof)
	var door_w:=minf(1.047,w*.451)
	var x:=-w*.281
	box(end,Vector3(x,-.084,.063),door_w,2.116,.114,base.darkened(.324),"planks")
	box(end,Vector3(x,2.041,.078),door_w+.119,.088,.179,roof.darkened(.127),"wood")
	if w>4.53:
		box(end,Vector3(.223*w,1.32,.081),1.245,.759,.093,Color("575952"),"enamel")
		for j in 3:box(end,Vector3(.223*w+(j-1)*.612,1.299,.148),.063,.817,.073,WHITE)
		for j:float in [1.279,2.067]:box(end,Vector3(.223*w,j,.123),1.339,.068,.162,WHITE)

func bay_frame(a:Vector2,b:Vector2)->Transform3D:
	var p:=t.gy(a.x,a.y)
	var q:=t.gy(b.x,b.y)
	var side:=p.direction_to(q)
	var out:=side.cross(U).normalized()
	return Transform3D(Basis(side,out.cross(side),out),(p+q)*.5)

func fence(a:Vector2,b:Vector2,colour:Color,kind:int,h:float,gate:=false)->void:
	var length:=a.distance_to(b)
	if length<.1:return
	var units:=1 if gate else ceili(length/(2.2 if kind==0 else 2.71))
	var d:=length/units
	var c:=colour.darkened(.247)
	var brace:=Color("6b6053") if kind==0 else c
	t.rail(a,b)
	for j in units:
		var x:=a.lerp(b,float(j)/units)
		var y:=a.lerp(b,(j+1.)/units)
		var f:=bay_frame(x,y)
		for p in [x,y]:
			var anchor:=t.gy(p.x,p.y)
			var post:=Transform3D(Basis(U.cross(f.basis.z),U,f.basis.z),anchor)
			var heavy:bool=(kind==4 or (gate and kind==3))
			if heavy:
				box(post,-U*.32,.302,h+.52,.312,Color("d4c2b0"),"brickw")
				box(post,U*(h+.17),.379,.088,.402,ZINC,"enamel")
			else:
				box(post,-U*.18,.074,h+.287,.093,brace,"enamel")
				box(post,U*(h+.101),.089,.024,.094,ZINC)
			if not gate:break
		if kind!=2 and not gate:
			for u in [.212,h-.248]:
				box(f,Vector3(0,u,-.034),d,.069,.055,brace)
		if kind in [0,1,3] and not gate:
			var separation:=.126 if kind==0 else .168 if kind==3 else .156
			var w:=.081 if kind==0 else .057 if kind==3 else .019
			var n:=ceili(d/separation)
			for k in n:
				var pos:float=d*((k+.5)/n-.5)
				var high:float=h-.078+(.03*sin(k*13.39) if kind==0 else -.067*cos(pos*1.76))
				box(f,Vector3(pos,.061,.013),w,high,.028,colour,"planks" if kind==0 else "enamel")
				if kind==0:
					box(f,Vector3(pos,high+.047,.019),w*.71,.057,.032,colour)
		elif not gate:
			box(f,Vector3(0,-.061,.012),d-.033,h+.084,.038,colour,"metal")
			box(f,Vector3(0,h,.013),d,.049,.075,c,"enamel")
		else:
			var count:=1 if d<2 else 2
			for i in count:
				var tr:=f.translated_local(R*d*((i+.5)/count-.5))
				var w:=d/count-.091
				box(tr,Vector3(0,.067,0),w,h-.081,.057,colour,"metal" if kind in [0,2] else "enamel")
				for end in [-1,1]:
					box(tr,Vector3((w*.5-.021)*end,.092,.032),.046,h-.084,.063,brace)
				for k in [.094,h-.116]:box(tr,Vector3(0,k,.036),w,.058,.068,brace)
				box(tr,Vector3(w*.42,.892,.077),.084,.173,.077,IRON,"steel")
				rod(tr*Vector3(w*.423,.943,.135),tr*Vector3(w*.286,.943,.135),.018,ZINC,"steel")

func wall_span(a:Vector2,b:Vector2,h:float,cap:Color,cream:Color,units:int)->void:
	var direction:=Vector3(b.x-a.x,.0,b.y-a.y).normalized()
	var basis:=Basis(direction,U,direction.cross(U))
	t.rail(a,b)
	for j in units:
		var p:=a.lerp(b,j/float(units))
		var q:=a.lerp(b,(j+1.)/units)
		var x:=t.gy(p.x,p.y)
		var y:=t.gy(q.x,q.y)
		var width:=p.distance_to(q)
		var tr:=Transform3D(basis,(x+y)*.5)
		box(tr,-U*.781,width+.021,.973,.23,Color("a79680"),"stone")
		box(tr,U*.139,width+.013,h-.169,.177,cream,"plaster")
		box(tr,Vector3(.0,h-.071,.014),width+.077,.104,.267,cap,"enamel")
		box(tr,Vector3(.0,h+.025,.018),width+.083,.041,.302,cap.lightened(.11),"enamel")
		var post:=Transform3D(basis,x)
		box(post,-U*.551,.328,h+.763,.326,cream.darkened(.076),"brickw")
		box(post,U*(h+.147),.391,.079,.387,cap,"enamel")

func slat_fence(a:Vector2,b:Vector2,h:float,iron:Color,w:float,piers:bool,arch:float)->void:
	# The light passes through between the vertical bars, also on the
	# two vehicle doors. Each bay has its own sill and vertical piers.
	var units:=maxi(1,ceili(a.distance_to(b)/2.831))
	var direction:=Vector3(b.x-a.x,.0,b.y-a.y).normalized()
	var basis:=Basis(direction,U,direction.cross(U))
	t.rail(a,b)
	for j in units:
		var p:=a.lerp(b,j/float(units))
		var q:=a.lerp(b,(j+1.)/units)
		var x:=t.gy(p.x,p.y)
		var y:=t.gy(q.x,q.y)
		var span:=p.distance_to(q)
		var n:=ceili(span/(.126 if w<.04 else .153))
		var f:=Transform3D(basis,(x+y)*.5)
		var start:=Transform3D(basis,x)
		var z:=Vector3.ZERO
		if piers:
			box(start,-U*.326,.312,h+.531,.309,Color("c4bcb0"),"brickw")
			box(start,U*(h+.178),.379,.087,.383,Color("766051"),"stone")
			box(f,-U*.261,span,.408,.197,CONCRETE,"stone")
		else:
			box(start,-U*.344,.089,h+.437,.087,iron.darkened(.172),"steel")
			box(start,U*(h+.078),.104,.038,.108,iron.lightened(.094),"enamel")
		for i in n+1:
			var u:=i/float(n)
			var g:=x.lerp(y,u)
			var top:=h-.108+4.*arch*u*(1.-u)
			var crest:=g+U*top
			if i:
				rod(z,crest,.026,iron,"enamel",6,-1,false)
				var mid:=x.lerp(y,u-.5/n)
				box(Transform3D(basis,mid),Vector3(.0,.038,.017),w,top+.036,.031,iron,"enamel")
			z=crest
		rod(x+U*.213,y+U*.213,.029,iron,"enamel",6,-1,false)
		if arch>.1:rod(x+U*(h-.32),y+U*(h-.32),.025,iron,"enamel",6,-1,false)

const SHINGLE:=Color("6b5648")
const LIME_:=Color("ddd3bf")
const TAN:=Color("cfb78d")
const FORGED:=Color("242326")
const BRONZE:=Color("6d4c3a")
const GREYBRICK:=Color("bcb6ab")
const WINE:=Color("5f1d22")

func limestone_hall(f:Transform3D,w:float,d:float,h:float)->void:
	# The gable behind the iron gates. Its round window and dark verges are
	# visible from the street, the lower wall and the rear are estimates.
	const RISE:=3.62
	box(f,-U*1.717,w,h+1.717,d,LIME_,"stone")
	low_roof(f,w,d,h,RISE,SHINGLE,LIME_,"brickw","stone")
	var end:=f.translated_local(B*d*.5)
	box(end,Vector3(0,h-.301,.057),w-.32,.152,.166,LIME_.lightened(.12),"stone")
	box(end,Vector3(0,h-.121,.084),w-.27,.083,.231,LIME_.lightened(.16),"stone")
	var eye:=end*Vector3(0,h+2.007,.021)
	rod(eye-end.basis.z*.06,eye+end.basis.z*.048,.783,LIME_.lightened(.17),"stone",36)
	rod(eye,eye+end.basis.z*.063,.602,Color("2b2523"),"enamel",36)
	rod(eye,eye+end.basis.z*.069,.541,Color("333b3e"),"enamel",32)
	var x:=w*.5+.448
	for s:float in [-1.,1.]:
		for i in 7:
			var u:=(i+.5)/7.
			var p:=end*Vector3(s*x*u,h+RISE*(1.-u)-.448*RISE/(w*.5)*u-.177,.0)
			rod(p,p+end.basis.z*.431,.067,Color("3a2b26"),"wood",6)
	box(end,Vector3(2.31,.07,.058),2.93,2.327,.109,Color("503a31"),"metal")

func stone_pier(f:Transform3D,w:float,h:float,d:float,tone:Color,cap:bool)->void:
	box(f,-U*.812,w,h+.812,d,tone,"stone")
	for j in floori(h/.247):
		box(f,U*(.232+j*.247),w+.012,.017,d+.012,tone.darkened(.28),"stone")
	box(f,-U*.31,w+.076,.522,d+.076,tone.darkened(.13),"stone")
	if cap:
		var a:=f*Vector3(0,h+.613,0)
		var r:=w*.5+.153
		for i in 4:
			var g:=f.rotated_local(U,i*PI*.5)
			t.quad("brickw",g*Vector3(-r,h,r),g*Vector3(r,h,r),a,a,SHINGLE,Rect2(0,0,r,.36))
		box(f,U*(h-.064),2.*r,.07,2.*r,SHINGLE.darkened(.35),"wood")

func shingles(a:Vector3,b:Vector3,half:float,rise:float)->void:
	var axis:=(b-a).normalized()
	var out:=axis.cross(U).normalized()
	for s:float in [-1.,1.]:
		var lo:=a+out*half*s
		var lo2:=b+out*half*s
		if s>0.:t.quad("brickw",lo,lo2,b+U*rise,a+U*rise,SHINGLE,Rect2(0,0,a.distance_to(b)*.5,half*.65))
		else:t.quad("brickw",lo2,lo,a+U*rise,b+U*rise,SHINGLE,Rect2(0,0,a.distance_to(b)*.5,half*.65))
	for p:Vector3 in [a,b]:
		t.quad("wood",p-out*half,p+out*half,p+U*rise,p+U*rise,SHINGLE.darkened(.3),Rect2(0,0,half*2.,rise))
		t.quad("wood",p+out*half,p-out*half,p+U*rise,p+U*rise,SHINGLE.darkened(.3),Rect2(0,0,half*2.,rise))
	rod(a+U*(rise+.01),b+U*(rise+.01),.041,SHINGLE.darkened(.17),"wood",6)
	for s:float in [-1.,1.]:rod(a+out*half*s-U*.022,b+out*half*s-U*.022,.034,SHINGLE.darkened(.42),"wood",6)

func pale_wall(a:Vector2,b:Vector2,units:int)->void:
	# Limestone panels between tan piers on a rough base, under one long
	# shingled coping. The coping steps with the fall of the street.
	t.rail(a,b)
	var dir:=(b-a).normalized()
	var basis:=Basis(Vector3(dir.x,0,dir.y),U,Vector3(-dir.y,0,dir.x))
	for j in units:
		var p:=a.lerp(b,j/float(units))
		var q:=a.lerp(b,(j+1.)/units)
		var x:=t.gy(p.x,p.y)
		var y:=t.gy(q.x,q.y)
		var level:=minf(x.y,y.y)
		var mid:=(x+y)*.5
		mid.y=level
		var f:=Transform3D(basis,mid)
		var w:=p.distance_to(q)
		box(f,-U*.79,w+.012,1.234,.292,TAN.darkened(.14),"stone")
		box(f,U*.443,w+.012,1.671,.206,LIME_,"stone")
		var pier:=Transform3D(basis,Vector3(x.x,level,x.z))
		stone_pier(pier,.373,2.09,.314,TAN,false)
		shingles(Vector3(x.x,level+2.093,x.z),Vector3(y.x,level+2.093,y.z),.351,.379)

func meander(f:Transform3D,w:float,h:float,lift:Callable)->void:
	# Greek key strip in bronze. Each motif follows the arch when lift is set.
	var n:=maxi(2,roundi(w/(h*1.29)))
	var pitch:=w/n
	var bar:=h*.142
	for i in n:
		var u:=(i+.5)*pitch-w*.5
		var g:=f.translated_local(Vector3(u,lift.call(u/w+.5),0))
		var m:=pitch*.41
		box(g,Vector3(0,h-bar,0),2.*m,bar,.021,BRONZE,"enamel")
		box(g,Vector3(-m+bar*.5,bar,0),bar,h-2.*bar,.021,BRONZE,"enamel")
		box(g,Vector3(m-bar*.5,h*.36,0),bar,h*.5,.021,BRONZE,"enamel")
		box(g,Vector3(m*.42,h*.36,0),m*1.16,bar,.021,BRONZE,"enamel")
		box(g,Vector3(0,0,0),pitch,bar,.021,BRONZE,"enamel")

func curl(f:Transform3D,p:Vector2,r:float,turn:float,start:float,tone:Color,wire:=.013)->void:
	var path:=PackedVector3Array()
	for i in 13:
		var k:=i/12.
		var a:=start+turn*k*PI*2.1
		path.append(f*Vector3(p.x+cos(a)*r*(1.-.72*k),p.y+sin(a)*r*(1.-.72*k),0))
	pipe(path,wire,tone,"enamel",5)

func leaf_sheet(f:Transform3D,w:float,low:float,side:float,arch:float,tone:Color)->void:
	const N:=20
	for i in N:
		var a:=i/float(N)
		var b:=(i+1.)/N
		var p:=Vector3((a-.5)*w,low,0)
		var q:=Vector3((b-.5)*w,low,0)
		var y0:=side+arch*sin(a*PI)
		var y1:=side+arch*sin(b*PI)
		for s:float in [1.,-1.]:
			var z:=Vector3.BACK*.023*s
			var r:=[f*(p+z),f*(q+z),f*(Vector3(q.x,y1,0)+z),f*(Vector3(p.x,y0,0)+z)]
			if s<0.:r=[r[1],r[0],r[3],r[2]]
			t.quad("enamel",r[0],r[1],r[2],r[3],tone,Rect2(p.x,low,w/N,y0-low))
		rod(f*Vector3(p.x,y0,0),f*Vector3(q.x,y1,0),.032,tone.darkened(.2),"enamel",6,-1,false)

func portal_frame(a:Vector2,b:Vector2)->Transform3D:
	var p:=t.gy(a.x,a.y)
	var q:=t.gy(b.x,b.y)
	var axis:=Vector3(q.x-p.x,0,q.z-p.z).normalized()
	return Transform3D(Basis(axis,U,axis.cross(U)),Vector3((p.x+q.x)*.5,maxf(p.y,q.y)-.03,(p.z+q.z)*.5))

func iron_gate(a:Vector2,b:Vector2)->void:
	# Two forged leaves seen between the limestone portal and the long wall.
	t.rail(a,b)
	var f:=portal_frame(a,b)
	var w:=a.distance_to(b)-.07
	leaf_sheet(f,w,.076,2.103,.631,FORGED)
	var face:=f.translated_local(B*.047)
	for y:float in [.112,.532,1.443]:
		box(face,Vector3(0,y-.018,0),w,.037,.036,FORGED.darkened(.2),"enamel")
	for s:float in [-1.,1.]:
		box(face,Vector3((w*.5-.034)*s,.08,0),.068,2.05,.044,FORGED.darkened(.2),"enamel")
	box(face,Vector3(0,.08,0),.091,2.63,.047,FORGED.darkened(.2),"enamel")
	meander(face.translated_local(U*.164),w-.14,.327,func(_u:float)->float:return 0.)
	meander(face.translated_local(U*1.79),w-.14,.218,func(u:float)->float:return .631*sin(u*PI))
	# Diamond lattice below the arched band.
	for s:float in [-1.,1.]:
		for i in range(-5,25):
			var x0:=-w*.5+.08+i*.187
			var lo:=Vector2(x0,.57)
			var hi:=Vector2(x0+.86,1.43)
			if lo.x< -w*.5+.05:lo=Vector2(-w*.5+.05,.57-w*.5+.05-x0)
			if hi.x>w*.5-.05:hi=Vector2(w*.5-.05,.57+w*.5-.05-x0)
			if hi.x-lo.x<.05 or lo.y>1.4:continue
			rod(face*Vector3(lo.x*s,lo.y,0),face*Vector3(hi.x*s,hi.y,0),.008,Color("454043"),"enamel",4,-1,false)
	var seal:=face.translated_local(Vector3(0,1.47,.035))
	rod(seal*Vector3(0,0,-.02),seal*Vector3(0,0,.004),.437,FORGED,"enamel",28)
	for r:float in [.437,.361]:ring(seal*Vector3(0,0,.012),seal.basis.z,r,.018,BRONZE,"enamel",28,5)
	for i in 6:
		var a6:=i*PI/3.+PI/6.
		curl(seal,Vector2(cos(a6),sin(a6))*.187,.112,1. if i%2 else -1.,a6,BRONZE,.014)
	for s:float in [-1.,1.]:
		curl(face,Vector2(s*(w*.5-.39),.86),.224,s,PI*.5,BRONZE.darkened(.2),.015)
		curl(face,Vector2(s*(w*.5-.72),.77),.137,-s,0.,BRONZE.darkened(.2),.013)
	# Spears follow the arch and rise towards the cresting in the middle.
	for i in 15:
		var u:=(i+1.)/16.
		if absf(u-.5)<.09:continue
		var p:=f*Vector3((u-.5)*w,2.103+.631*sin(u*PI),0)
		rod(p,p+U*.151,.011,FORGED,"enamel",5)
		rod(p+U*.151,p+U*.234,.026,FORGED,"enamel",6,.002)
	var crest:=f.translated_local(U*2.77)
	for s:float in [-1.,1.]:
		curl(crest,Vector2(s*.181,.183),.166,s,-PI*.5,FORGED,.017)
		curl(crest,Vector2(s*.47,.049),.121,-s,PI*.5,FORGED,.015)
		curl(crest,Vector2(s*.106,.419),.095,-s,-PI*.5,FORGED,.014)
	rod(crest.origin,crest*Vector3(0,.66,0),.017,FORGED,"enamel",6)
	for i in 5:
		var tip:=Vector3(cos(PI*(i+.5)/5.)*.143,.61+sin(PI*(i+.5)/5.)*.143,0)
		rod(crest*Vector3(0,.61,0),crest*tip,.031,FORGED,"enamel",5,.006)

func wicket_portal(a:Vector2,b:Vector2)->void:
	# Left flank with the meter, two tan piers and a recessed iron wicket.
	t.rail(a,b)
	var f:=portal_frame(a,b)
	var w:=a.distance_to(b)
	stone_pier(f.translated_local(R*(-w*.5+.21)),.481,2.43,.43,TAN,false)
	# The panel closes the whole flank between the two piers.
	var flank:=w-2.271-.21
	box(f,Vector3(-w*.5+.21+flank*.5,-.6,-.021),flank,3.01,.3,LIME_,"stone")
	box(f,Vector3(-w*.5+1.113,1.31,.172),.273,.655,.119,ZINC,"enamel")
	stone_pier(f.translated_local(R*(w*.5-2.271)),.562,2.61,.53,TAN,false)
	stone_pier(f.translated_local(R*(w*.5-.322)),.637,2.61,.53,TAN,false)
	var door:=f.translated_local(R*(w*.5-1.311))
	leaf_sheet(door,1.333,.081,2.292,.0,FORGED)
	var face:=door.translated_local(B*.043)
	meander(face.translated_local(U*.149),1.25,.274,func(_u:float)->float:return 0.)
	meander(face.translated_local(U*1.94),1.25,.187,func(_u:float)->float:return 0.)
	for s:float in [-1.,1.]:
		for i in range(-3,7):
			var x0:=-.62+i*.187
			var lo:=Vector2(x0,.51)
			var hi:=Vector2(x0+.87,1.38)
			if lo.x< -.62:lo=Vector2(-.62,.51-.62-x0)
			if hi.x>.62:hi=Vector2(.62,.51+.62-x0)
			if hi.x-lo.x<.05:continue
			rod(face*Vector3(lo.x*s,lo.y,0),face*Vector3(hi.x*s,hi.y,0),.008,Color("454043"),"enamel",4,-1,false)
		curl(face,Vector2(.29*s,.77),.203,s,PI*.5,BRONZE.darkened(.2),.014)
	box(face,Vector3(.561,1.05,.031),.04,.191,.061,ZINC,"steel")
	box(f,Vector3(w*.5-.33,1.52,.29),.103,.192,.061,IRON,"enamel")
	# Hipped shingled cap with a lower shoulder over the flank.
	var top:=f.translated_local(Vector3(w*.5-1.291,2.661,0))
	var lo:=[Vector3(-1.45,0,.611),Vector3(1.45,0,.611),Vector3(1.45,0,-.611),Vector3(-1.45,0,-.611)]
	var hi:=[Vector3(-.87,.707,.09),Vector3(.87,.707,.09),Vector3(.87,.707,-.09),Vector3(-.87,.707,-.09)]
	for i in 4:
		var k:=(i+1)%4
		t.quad("brickw",top*(lo[i] as Vector3),top*(lo[k] as Vector3),top*(hi[k] as Vector3),top*(hi[i] as Vector3),SHINGLE,Rect2(0,0,1.45,.42))
	box(top,Vector3(0,.688,0),1.76,.043,.21,SHINGLE.darkened(.2),"wood")
	box(top,Vector3(0,-.071,0),2.85,.083,1.17,SHINGLE.darkened(.4),"wood")
	shingles(f*Vector3(-w*.5-.19,2.401,0),f*Vector3(w*.5-2.62,2.401,0),.441,.431)

func red_leaf(a:Vector2,b:Vector2,low:float,side:float,arch:float)->void:
	t.rail(a,b)
	var f:=portal_frame(a,b)
	var w:=a.distance_to(b)-.06
	leaf_sheet(f,w,low,side,arch,WINE)
	var face:=f.translated_local(B*.041)
	var n:=ceili(w/.231)
	for i in n+1:
		var u:=i/float(n)
		var x:=(u-.5)*w
		var y:=side+arch*sin(u*PI)
		rod(face*Vector3(x,low,0),face*Vector3(x,y,0),.011,FORGED,"enamel",5,-1,false)
	for s:float in [-1.,1.]:
		for v:float in [.27,.74]:
			curl(face,Vector2(s*w*.2,lerpf(low,side,v)),minf(.19,w*.17),s if v<.5 else -s,PI*.5,FORGED,.014)
	curl(f,Vector2(-w*.13,side+arch+.08),minf(.16,w*.14),1.,-PI*.5,FORGED,.014)
	curl(f,Vector2(w*.13,side+arch+.08),minf(.16,w*.14),-1.,-PI*.5,FORGED,.014)

func red_canopy()->void:
	# Red translucent barrel over the parking bay behind the gate of No. 2.
	var g:=t.gy(-159.49,-18.62)
	var back:=Vector3(-.349,0,-.937).normalized()
	var f:=Transform3D(Basis(back.cross(-U).normalized(),U,-back),g)
	const HALF:=2.31
	const SPRING:=2.76
	const DEPTH:=7.92
	const N:=12
	var skin:=Color("a52631")
	var arc:=PackedVector3Array()
	for i in N+1:
		var a:=PI*i/N
		arc.append(Vector3(-cos(a)*HALF,SPRING+sin(a)*1.29,.43))
	for i in N:
		var p:=arc[i]
		var q:=arc[i+1]
		var z:=Vector3(0,0,-DEPTH)
		t.quad("enamel",f*p,f*(p+z),f*(q+z),f*q,skin,Rect2(0,0,DEPTH,p.distance_to(q)))
		t.quad("enamel",f*q,f*(q+z),f*(p+z),f*p,skin.darkened(.21),Rect2(0,0,DEPTH,p.distance_to(q)))
	for j in 4:
		var row:=PackedVector3Array()
		for p in arc:row.append(f*(p+Vector3(0,-.028,-DEPTH*j/3.)))
		pipe(row,.031,FORGED,"enamel",6)
		for s:float in [-1.,1.]:
			var post:=f*Vector3(HALF*s,0,.4-DEPTH*j/3.)
			var foot:=t.gy(post.x,post.z)
			rod(foot-U*.2,Vector3(post.x,g.y+SPRING,post.z),.046,FORGED,"enamel",7)
			obstacle(foot,.07,6)
	for s:float in [-1.,1.]:
		rod(f*Vector3(HALF*s,SPRING,.43),f*Vector3(HALF*s,SPRING,.43-DEPTH),.043,FORGED,"enamel",6)
		curl(f.translated_local(B*.41),Vector2(s*.79,SPRING+.52),.323,s,0.,FORGED,.015)
	rod(f*Vector3(-HALF,SPRING,.41),f*Vector3(HALF,SPRING,.41),.027,FORGED,"enamel",6)

func courtyard_gate()->void:
	# From the photo of 2 May 2026 and the panorama of 2025: the wicket and
	# the double gate of No. 2, a low panel, then the limestone portal and
	# the forged gate of No. 4. They share one tiled forecourt.
	for q in [Vector2(-162.41,-16.74),Vector2(-160.81,-17.33),Vector2(-157.6,-18.27),Vector2(-156.42,-18.08)]:
		var post:=Transform3D(Basis(U,.29),t.gy(q.x,q.y))
		box(post,-U*.6,.443,2.96,.443,GREYBRICK,"brickw")
		box(post,U*2.36,.546,.077,.546,CONCRETE,"stone")
		box(post,U*2.437,.412,.071,.412,CONCRETE,"stone")
	# The photographed wicket is shut. Here it stands open into the yard, so
	# the paved access to No. 2 can still be walked.
	red_leaf(Vector2(-161.06,-17.36),Vector2(-161.44,-18.43),.13,2.05,.34)
	red_leaf(Vector2(-160.6,-17.4),Vector2(-157.82,-18.2),.13,2.03,.42)
	var low_a:=Vector2(-157.38,-18.24)
	var low_b:=Vector2(-156.64,-18.12)
	red_leaf(low_a,low_b,.79,1.93,.27)
	var plinth:=portal_frame(low_a,low_b)
	box(plinth,-U*.5,low_a.distance_to(low_b)+.03,1.111,.271,GREYBRICK,"brickw")
	red_canopy()
	var start:=Vector2(-156.12,-18.13)
	var finish:=Vector2(-147.42,-20.92)
	var portal:=start.lerp(finish,.461)
	var pillar:=start.lerp(finish,.931)
	wicket_portal(start,portal)
	iron_gate(portal,pillar)
	var f:=portal_frame(pillar,finish)
	stone_pier(f,.671,2.52,.61,TAN,true)
	obstacle(f.origin,.36,8)

func red_entry(a:Vector2,b:Vector2)->void:
	var f:=bay_frame(a,b)
	f.basis=Basis(U.cross(f.basis.z),U,f.basis.z)
	f.origin.y=t.gy(-121.47,-20.56).y
	var w:=a.distance_to(b)
	var frame_:=Color("75312b")
	var brick:=Color("ae6346")
	t.rail(a,b)
	box(f,Vector3(.0,-.145,.0),w,1.212,.117,frame_,"metal")
	box(f,Vector3(.0,1.117,.0),w-.081,1.061,.077,Color("75888a"),"enamel")
	for i:float in [-.5,-.172,.172,.5]:
		box(f,Vector3(w*i,.041,.083),.062,2.302,.116,frame_)
	for y:float in [1.029,2.16,2.334]:
		box(f,Vector3(.0,y,.046),w+.147,.084,.173,frame_)
	box(f,Vector3(.411,.741,.16),.097,.193,.041,ZINC,"steel")
	for s:float in [-1.,1.]:
		box(f,Vector3((w*.5+.256)*s,-.557,.039),.507,3.451,.29,brick,"brick")
		box(f,Vector3((w*.5+.256)*s,2.465,.085),.509,.091,.338,CONCRETE,"stone")
	glass_blocks(f.translated_local(Vector3(.0,2.421,.163)),6,2)
	box(f,Vector3(.0,2.89,.036),w+1.085,.106,.467,Color("93463a"),"metal")

func boundary(row:Array,index:int)->void:
	var a:float=row[0]
	var b:float=row[1]
	var z:float=row[2]
	var c:=Color(row[3])
	var kind:=int(row[4])
	var gate:float=row[5]
	var width:float=row[6]
	var high:float=row[7]
	var p:=func(x:float)->Vector2:return Vector2(x,z+.031*(x-a))
	if index==0:
		pale_wall(p.call(a),p.call(b),6)
		return
	if index==1:
		var l:float=gate-width*.5
		var r:float=gate+width*.5
		red_entry(p.call(l),p.call(r))
		wall_span(p.call(a),p.call(l-.215),2.453,IRON,Color("a45b42"),1)
		wall_span(p.call(r+.327),p.call(r+1.064),2.347,IRON,Color("a55b43"),1)
		slat_fence(p.call(r+1.064),p.call(b),1.198,Color("693831"),.051,false,.056)
		return
	if index==3:
		fence(p.call(a),p.call(gate-width*.5),c,3,high)
		fence(p.call(gate-width*.5),p.call(gate+width*.5),c,2,1.591,true)
		var timber:=bay_frame(p.call(gate-width*.5),p.call(gate+width*.5))
		for y:float in [.092,.309,.526,.743,.96,1.177,1.394,1.611]:
			box(timber,Vector3(.0,y,.061),width-.159,.058,.068,Color("ac7859"),"planks")
		slat_fence(p.call(gate+width*.5),p.call(-65.91),high,Color("785447"),.086,false,-.124)
		slat_fence(p.call(-65.91),p.call(-37.14),high,Color("824535"),.058,true,.192)
		return
	if index in [6,8]:
		var left:Vector2=p.call(gate-width*.5)
		var right:Vector2=p.call(gate+width*.5)
		slat_fence(p.call(a),left,high,c,.024 if index==6 else .067,index==6,.088)
		slat_fence(left,right,high+.138,c,.029,true,-.093)
		slat_fence(right,p.call(b),high,c,.024 if index==6 else .066,false,.071)
		return
	if index==4:
		slat_fence(p.call(a),p.call(b),1.284,c,.074,false,.082)
	else:
		fence(p.call(a),p.call(gate-width*.5),c,kind,high)
		fence(p.call(gate-width*.5),p.call(gate+width*.5),c,kind,maxf(1.63,high),true)
		fence(p.call(gate+width*.5),p.call(b),c,kind,high)
	if index==4 or index==5:
		var post:=t.gy(b-.673,z+.031*(b-a))
		var f:=Transform3D(Basis(U,-.031),post)
		box(f,Vector3(0,.732,.13),.377,.328,.151,Color("315388"),"enamel")
		box(f,Vector3(0,.967,.212),.246,.023,.022,IRON)
		box(f,Vector3(0,1.05,.112),.411,.063,.224,Color("5d7ca6"))

func powerline(a:Vector3,b:Vector3,sag:float,radius:float)->void:
	var path:=PackedVector3Array()
	for i in 16:
		var x:=float(i)/15.
		path.append(a.lerp(b,x)-U*(4*x*(1.-x)*sag))
	pipe(path,radius,Color("2a2927"),"paint",5)

func utilities()->void:
	var last:=Vector3.ZERO
	var i:=0
	for x:float in t.d.osipenko.poles:
		var p:=t.gy(x,-15.6 if x< -154. else t.road_z(x)-(3.853 if x>135. else 5.838 if x>41. and x<42. else 4.32))
		var f:=Transform3D(Basis(U,-.03),p)
		box(f,-U*.64,.232,9.21,.23,CONCRETE,"stone")
		box(f,U*8.367,.091,.11,.874,IRON,"steel")
		box(f,U*7.68,.288,.062,.243,IRON)
		obstacle(p,.156,7)
		var top:=p+U*8.455
		for side in [-.341,.0,.341]:
			var end:Vector3=top+B*side
			rod(end,end+U*.117,.067,Color("667573"),"enamel",7)
			if i>0:powerline(last+U*.115+B*side,end+U*.115,.619,.012)
		if i%2==0 or i==9:
			var head:=p+U*8.327+B*2.803
			pipe([p+U*6.872,p+U*7.678+B*.38,p+U*8.057+B*.985,head],.042,IRON)
			var mount:=Transform3D(Basis(R,-.094),head)
			box(mount,-U*.053,.414,.139,1.016,ZINC,"enamel")
			box(mount,-U*.136,.338,.095,.864,WHITE,"lamp")
			t.small_lamp(head-U*.221,.73)
		if i==7:
			var stake:=t.gy(p.x+2.061,p.z-.521)
			rod(stake-.516*U,p+U*7.37,.089,Color("786b5d"),"wood",10,.066)
			rod(stake-.317*U,stake+U*1.747,.139,CONCRETE,"stone",8)
			for y:float in [1.451,1.683]:
				rod(stake+U*y,stake+U*(y+.038),.151,IRON,"steel",9)
			obstacle(stake,.147,7)
		if i in [3,5,6,9]:
			box(f,Vector3(0,1.376,.197),.378,.627,.242,Color("979994"),"enamel")
			box(f,Vector3(0,1.741,.33),.169,.087,.013,RUBBER)
			for j in 4:box(f,Vector3(0,1.429+j*.037,.329),.273,.014,.026,IRON)
		last=top
		i+=1
	# Plain pole at the left edge of the forecourt, without a lamp.
	var side_pole:=t.gy(-157.5,-9.9)
	box(Transform3D(Basis(U,.31),side_pole),-U*.64,.226,9.03,.226,CONCRETE,"stone")
	obstacle(side_pole,.156,7)
	supply()
	hydrant()

func supply()->void:
	# Utility pipes step up in front of the service openings. Their low
	# sections follow the garden walls, past the lamp on the old post.
	var bends:=[
		[-146.95,-20.41,2.612],[-141.19,-20.137,2.558],
		[-132.478,-19.893,2.561],[-124.906,-19.659,2.589],
		[-124.517,-19.551,3.346],[-118.079,-19.362,3.278],
		[-115.753,-19.282,3.247],[-115.375,-19.282,2.364],
		[-107.719,-19.311,2.298],[-99.466,-19.233,2.317],
		[-99.178,-19.012,2.969],[-92.665,-18.669,3.046],
		[-84.713,-18.634,2.991],[-79.902,-18.524,2.887],
		[-79.589,-18.529,2.41],[-72.272,-18.244,2.457],[-65.991,-18.142,2.438],
		[-59.236,-17.892,2.363],[-51.324,-17.672,2.358],
		[-43.379,-17.452,2.401],[-37.282,-17.249,2.36],
		[-37.18,-16.742,3.011],[-32.199,-16.586,3.034],
		[-31.86,-16.583,2.381],[-25.347,-16.514,2.378],[-17.42,-16.242,2.512],
		[-10.727,-16.01,2.515],[-10.562,-15.796,2.992],
		[-5.151,-15.695,3.011],[-4.928,-15.688,2.521],[1.124,-15.583,2.524],
		[8.973,-15.345,2.544],[16.672,-15.028,2.618],[16.978,-14.876,3.086],
		[23.282,-14.813,2.972],[23.537,-14.786,2.452],[30.855,-14.742,2.487],
		[36.449,-14.521,2.447],[41.616,-14.436,2.577],[41.931,-14.32,2.991],
		[46.818,-14.133,3.05],[47.093,-14.074,2.483],[53.833,-13.962,2.518],
		[60.012,-13.761,2.472],[63.938,-13.658,2.489],[64.123,-13.593,2.965],
		[69.115,-13.435,3.004],[69.643,-13.416,2.409],[77.621,-13.396,2.464],
		[84.917,-13.294,2.421],[88.985,-13.179,2.49],[89.214,-12.813,2.967],
		[94.852,-12.586,2.989],[95.167,-12.548,2.513],[101.616,-12.548,2.516],
		[108.197,-12.444,2.503],[113.119,-12.264,2.618],[117.349,-12.092,2.552]]
	var run:=PackedVector3Array()
	for i in bends.size():
		var a:Array=bends[i]
		var p:=t.gy(a[0],a[1])
		var q:Vector3=p+U*a[2]
		run.append(q)
		if a[2]>2.865 or i in [3,20,36,45,54]:continue
		if i+1<bends.size() and bends[i+1][0]-a[0]<1.:continue
		rod(p-U*.21,q,.037,Color("897259"),"enamel",8)
		rod(q-U*.118,q+U*.036,.061,IRON,"steel",7)
		if i%4==0:
			rod(q-R*.1,q+R*.074,.062,Color("9d8b63"),"enamel",8)
		obstacle(p,.051,6)
	pipe(run,.044,PIPE,"enamel",8)
	# The two changes of grade are carried above the gates at the corner.
	var x0:=t.gy(-174.73,-.794)
	var x1:=t.gy(-169.86,-6.085)
	var x2:=t.gy(-162.66,-16.21)
	var x3:=t.gy(-156.26,-17.61)
	var x4:=t.gy(-147.02,-20.38)
	pipe([x0+U*2.525,x0+U*4.86,x1+U*4.86,x1+U*2.54,
		x2+U*2.654,x2+U*3.041,x3+U*3.142,x3+U*4.963,x4+U*5.02,run[0]],.056,PIPE)
	for p in [x2,x3,x4]:
		rod(p-U*.192,p+U*(4.963 if p==x3 else 3.02 if p==x2 else 5.0),.045,Color("897259"),"enamel",8)
		obstacle(p,.072)
	obstacle(x1,.082)

func hydrant()->void:
	var p:=t.gy(24.151,-6.528)
	var f:=Transform3D(Basis(U,-.611),p)
	var red:=Color("aa352d")
	var pale:=Color("eddcc0")
	lathe(f,PackedVector2Array([Vector2(.192,-.187),Vector2(.192,.071),
			Vector2(.12,.126),Vector2(.104,.714),Vector2(.157,.773),
			Vector2(.164,.839),Vector2(.119,.943),Vector2(.07,.96),Vector2(.01,.97)]),red,"enamel",16)
	for v in [.239,.571]:
		rod(p+U*v,p+U*(v+.081),.119,pale,"enamel",13)
	for s:float in [-1.,1.]:
		var valve:=f.translated_local(U*.684).rotated_local(B,s*.5*PI)
		rod(valve.origin,valve*Vector3(.0,.209,.0),.071,red,"enamel")
		rod(valve*Vector3(.0,.194,.0),valve*Vector3(.0,.241,.0),.092,IRON,"steel",8)
	obstacle(p,.167,9)

func border(a:Vector2,b:Vector2,h:=.109)->void:
	var count:=ceili(a.distance_to(b)/1.07)
	for i in count:
		var frame_:=bay_frame(a.lerp(b,float(i)/count),a.lerp(b,(i+1.)/count))
		var colour:Color=Color("afa998").lerp(Color("877e71"),fposmod((frame_.origin.x+frame_.origin.z)*.4141,1.)*.74)
		box(frame_,Vector3(0,-.183,0),a.distance_to(b)/count-.008,.183+h,.161,colour,"stone")

func verges()->void:
	var drives:Array=t.d.osipenko.drives
	for s in [-1,1]:
		var cuts:Array=[]
		if s<0:
			for d in drives:cuts.append([d[0]-.5*d[2]-1.07,d[0]+.5*d[2]+1.07])
			cuts.append([119.5,128.51])
		else:cuts=[[-53.82,-48.12],[-16.72,-10.65],[31.27,37.83],[81.3,87.46],[128.68,135.37]]
		cuts.sort_custom(func(a,b):return a[0]<b[0])
		var path:=func(x:float)->Vector2:return Vector2(x,t.road_z(x)+s*3.097)
		var prev:=-149.81
		for cut in cuts:
			if cut[0]>prev:border(path.call(prev),path.call(cut[0]),.116)
			border(path.call(cut[0]),path.call(cut[1]),.026)
			prev=cut[1]
		if prev<134.41:border(path.call(prev),path.call(134.42),.116)
		border(path.call(maxf(prev,134.42)),path.call(145.),.112)
	for seg in t.d.osipenko.bend:
		border(Vector2(seg[0],seg[1]),Vector2(seg[2],seg[3]),seg[4])
	for seg in t.d.osipenko.kerbs:
		border(Vector2(seg[0],seg[1]),Vector2(seg[2],seg[3]),.067)

func corner_panels(a:Vector2,b:Vector2,count:int)->void:
	# Facing the spruces on Osipenko 2. Scalloped red panels on a raised
	# pale footing. Keep the two faces and the crown aligned on the grade.
	var lacquer:=Color("803930")
	var rim:=Color("4b2d26")
	var start:=t.gy(a.x,a.y)
	var finish:=t.gy(b.x,b.y)
	var axis:=start.direction_to(finish)
	var normal:=axis.cross(U).normalized()
	var basis:=Basis(axis,U,normal)
	t.rail(a,b)
	for k in count:
		var p:=start.lerp(finish,k/float(count))
		var q:=start.lerp(finish,(k+1.)/count)
		var d:=p.distance_to(q)
		var f:=Transform3D(basis,(p+q)*.5)
		box(f,-U*.41,d+.015,.846,.31,Color("c69f7e"),"brickw")
		box(f,U*.433,d+.013,.083,.389,CONCRETE,"stone")
		box(f,U*.502,d,.09,.067,rim,"enamel")
		var base:=p+U*.561
		var top:=p+U*1.713
		for i in 12:
			var u:=(i+1.)/12.
			var at:=p.lerp(q,u)
			var bottom:=at+U*.561
			var y:=1.713+1.285*u*(1.-u)
			var peak:=at+U*y
			t.quad("metal",base,bottom,peak,top,lacquer,Rect2(d*i/12.,0,d/12.,1.461))
			var s:=normal*.046
			t.quad("metal",bottom-s,base-s,top-s,peak-s,lacquer,Rect2(-d*(i+1)/12.,0,d/12.,1.461))
			rod(top,peak,.039,rim,"enamel",6,-1,false)
			if i in [3,7]:
				rod(bottom+s*.506,peak+s*.506,.013,rim,"enamel",6,-1,false)
			base=bottom
			top=peak
		for pt:Vector3 in ([p] if k+1<count else [p,q]):
			var post:=Transform3D(basis,pt)
			box(post,-U*.362,.106,2.284,.111,rim,"steel")
			box(post,U*1.919,.133,.038,.137,Color("ac8a67"),"enamel")

func corner_gate()->void:
	# One arched run stands parallel to the wall of No. 2. It ends at the
	# first pier of the gates on the shared forecourt.
	corner_panels(Vector2(-170.426,-6.501),Vector2(-162.62,-16.56),4)

func build()->void:
	var sector:Dictionary=t.d.osipenko
	for i in sector.garages.size():bay(sector.garages[i],i)
	for i in sector.fronts.size():boundary(sector.fronts[i],i)
	for row:Array in sector.get("dividers",[]):
		for j in row.size()-1:
			var a:=Vector2(row[j][0],row[j][1])
			var b:=Vector2(row[j+1][0],row[j+1][1])
			fence(a,b,Color("6d625a"),2,1.574)
	# West side is enclosed by the Gorkogo 2 and Chkalova 1 plots. Only the
	# east side of the lane belongs to this house.
	corner_gate()
	for q in [[-170.426,-6.501,-182.947,-18.124],
			[-182.947,-18.124,-199.4,-33.425],[-199.4,-33.425,-195.185,-39.319],
			[-195.185,-39.319,-187.714,-44.825],[-187.714,-44.825,-175.955,-50.583]]:
		fence(Vector2(q[0],q[1]),Vector2(q[2],q[3]),Color("8b483a"),4,1.648)
	courtyard_gate()
	for i in sector.get("sheds",[]).size():back_plot(sector.sheds[i],i)
	verges()
	utilities()
