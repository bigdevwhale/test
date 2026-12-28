extends "res://game/retail.gd"
## Old city entrance at Chaykovskogo. Separate street and car park frontages.
const CLARET := Color("78262b")
const FIR := Color("3c6853")
const WARM := Color("dbcec0")
const COLUMN := Color("8c7c75")
const ADDRESSES := [95610136,95610139,298751146,303943084]

func build() -> void:
	shaders(460)
	for site in t.world.city.houses:
		if int(site.id) not in ADDRESSES:continue
		var b:Array=site.rect
		var f:=Transform3D(Basis(U,-b[4]),Vector3(b[0],site.y,b[1]))
		match int(site.id):
			95610136:cafe(pos(f,0,0,0,PI))
			95610139:store(pos(f,0,0,b[3]*.5),false)
			298751146:garage(pos(f,0,.323,0))
			303943084:store(pos(f,0,0,b[3]*.5),true)

func entry(f: Transform3D,w: float,skin: Color,n:=2) -> void:
	flight(f,w,1.35,n,.146,Color("858583"))
	doors(pos(f,0,.146*n,.11),1.946,2.526,2,FRAME,.29)
	part(f,Vector3(0,2.928,.89),w+.18,.126,1.962,skin,"metal")
	part(f,Vector3(0,2.842,1.863),w+.26,.218,.088,skin,"enamel")
	for side: int in [-1,1]:
		var a:=f*Vector3((w*.5-.148)*side,2.914,1.713)
		rod(a,a-f.basis.z*1.656-U*.732,.045,SLATE)
	entry_light(f,0,2.87,.934)

func hip_edge(f: Transform3D,w: float,d: float,h: float,rise: float,c: Color) -> void:
	part(f,Vector3(0,h,-d*.5),w+.283,.149,d+.268,c,"metal")
	var extent:=Vector2(1.759,rise).length()
	for side:int in [-1,1]:
		for dim in [false,true]:
			var edge:=pos(f,0,h,-d*.5,(PI*.5 if dim else 0.)+(PI if side==-1 else 0.))
			var run:float=d if dim else w
			var across:float=w if dim else d
			var low:=edge*Vector3(0,.072,across*.5+.165)
			var high:=edge*Vector3(0,rise+.047,across*.5-1.594)
			var dx:=edge.basis.x*(run*.5+.165)
			var ridge:=edge.basis.x*(run*.5-1.594)
			t.quad("metal",low-dx,low+dx,high+ridge,high-ridge,c,Rect2(0,0,run+.33,extent))
			rod(low+dx,high+ridge,.045,c.lightened(.147),"enamel",7)
			part(edge,Vector3(0,-.045,across*.5+.165),run+.427,.138,.093,ALU,"enamel")
	part(f,Vector3(0,h+rise,-d*.5),w-2.944,.112,d-2.944,c,"metal")

func cafe(f:Transform3D) -> void:
	# Two offset wings, the short blank return faces the service yard.
	part(f,Vector3(0,-1.62,6.32),24.477,8.739,11.603,SILVER,"cassette")
	part(f,Vector3(-2.542,-1.62,-5.803),19.391,8.739,12.673,SILVER,"cassette")
	for k in range(2):
		var g:=pos(f,0,0,12.125) if k==0 else pos(f,-12.24,0,.0,-PI*.5)
		part(g,Vector3(0,.026,.037),24.319,3.661,.098,ALU,"metal")
		part(g,Vector3(0,-1.531,.067),24.296,1.975,.093,COLUMN,"stone")
		part(g,Vector3(0,3.876,.047),24.592,3.311,.137,Color("eae8df"),"cassette")
		var n:=0
		for i in range(-5,6):
			var x:=i*2.091
			if i in [-3,2]:
				part(g,Vector3(x,3.41,.211),2.239,4.027,.612,CLARET,"cassette")
				part(g,Vector3(x,7.372,.241),2.368,.118,.794,MIDNIGHT,"enamel")
			else:
				window(pos(g,x,4.57,.139),1.42,1.947,2,1.491,FRAME,.67)
			if i in [-2,1,5]:ac(pos(g,x+.177,4.425,.398))
			if i not in [-4,-3,2,3]:
				display(pos(g,x,.714,.147),1.804,2.358,[3,6,8,2,4,0,1][n],2,ALU,1.86)
				n+=1
		part(g,Vector3(0,3.072,.207),24.629,.974,.526,SCARLET,"metal")
		part(g,Vector3(0,3.051,.473),24.64,.073,.051,ALU,"enamel")
		part(g,Vector3(0,4.035,.488),24.64,.059,.05,MIDNIGHT,"enamel")
		for x in [-7.34,5.201]:entry(pos(g,x,0,.175),3.372,CLARET,2)
		if k==0:
			signboard(pos(g,-7.307,3.57,.517),"SUARE",5.04,.862,CLARET,CHALK,.715,.641)
			signboard(pos(g,5.201,3.57,.526),"SHIFA",5.33,.823,SCARLET,CHALK,.642,.65)
		else:
			signboard(pos(g,5.201,3.57,.524),"OZON",5.683,.79,Color("374ada"),CHALK,.621,.67)
			signboard(pos(g,-7.301,3.568,.52),"ПРОДУКТЫ",5.843,.8,SCARLET,CHALK)
			for j in 9:
				var p:=g*Vector3(-4.194+j*1.063,7.12,.158)
				rod(p,p+U*1.549,.031,SLATE)
				rod(p,p+U*1.413-g.basis.z*1.236,.03,SLATE)
			for y:float in [7.56,8.585]:
				part(g,Vector3(0,y,.287),9.787,.05,.058,SLATE,"enamel")
			inscription(pos(g,0,8.19,.401),"SUARE",8.84,1.523,FRAME)
		for j in [-1,1]:
			var a:=g*Vector3(j*11.88,.124,.23)
			pipe([a+U*6.985,a+U*4.147,a+U*3.936+g.basis.z*.283,a+U*.236+g.basis.z*.283,a+g.basis.z*.43],.061,SLATE)
	hip_edge(pos(f,0,0,12.16),24.643,11.68,7.096,1.03,FIR)
	hip_edge(pos(f,-2.548,0,.494),19.38,12.632,7.091,.976,FIR)
	for g in [pos(f,-2.557,0,-12.125,PI),pos(f,12.241,0,6.31,PI*.5)]:
		for i in 4:
			var x:float=(i-1.5)*2.282
			window(pos(g,x,4.385,.066),1.609,1.799,2,1.286)
			if i in [0,2,3]:window(pos(g,x,.737,.07),1.641,1.955,2,1.324)
		doors(pos(g,-1.124,.142,.144),1.984,2.61,2)

func garage(f: Transform3D) -> void:
	# The parts shop is one storey, with a set-back entrance around a small forecourt.
	part(f,Vector3(0,-1.634,-3.344),15.426,5.942,5.426,SILVER,"cassette")
	part(f,Vector3(3.996,-1.64,2.708),7.429,5.983,6.701,Color("acab9f"),"cassette")
	hip_edge(pos(f,0,0,-.618),15.561,5.46,4.308,.654,Color("639792"))
	hip_edge(pos(f,3.991,0,6.07),7.454,6.699,4.342,.676,Color("76a29b"))
	for j in 4:
		var g:Transform3D=[pos(f,-3.751,0,-.612),pos(f,3.996,0,6.077),
			pos(f,7.72,0,.015,PI*.5),pos(f,.267,0,2.716,-PI*.5)][j]
		var w:float=[7.939,7.416,12.078,6.671][j]
		part(g,Vector3(0,-1.264,.033),w+.034,1.82,.137,SLATE,"stone")
		part(g,Vector3(0,3.013,.051),w+.079,1.218,.198,Color("50585f"),"cassette")
		part(g,Vector3(0,3.017,.198),w+.102,.105,.094,Color("dc6c2f"),"enamel")
		if j<2:
			var s:=1 if j==0 else -1
			display(pos(g,-s*1.405,.68,.138),3.713,2.154,7,3,ALU,1.683)
			entry(pos(g,s*1.749,0,.117),2.701,SLATE,1)
			signboard(pos(g,0,3.649,.197),"LADA   Dеталь" if j==0 else "ФОРУМ  АВТО",w-.151,1.044,
				Color("515b61"),CHALK,.799,.575)
		elif j==2:
			for i in 3:
				display(pos(g,(i-1)*3.756,.815,.134),3.331,1.969,7,3,ALU,1.55)
			signboard(pos(g,0,3.651,.208),"АВТОЗАПЧАСТИ",9.167,.966,Color("515b61"),CHALK,.792,.635)
		else:
			for s: int in [-1,1]:ac(pos(g,s*1.183,2.116,.214))
	var q:=pos(f,0,.01,-6.065,PI)
	for x in [-4.02,4.02]:
		part(q,Vector3(x,.026,.088),4.278,3.589,.184,SLATE,"metal")
		for i in 13:part(q,Vector3(x,.08+i*.27,.207),4.08,.246,.061,ALU,"enamel")
		entry_light(q,x,3.927,.186)
	bollards(pos(f,-7.36,0,1.94,PI*.5),3,1.31)

func store(f: Transform3D, grocery: bool) -> void:
	var w:=27.706 if grocery else 25.881
	var d:=17.664 if grocery else 11.946
	var paint:=Color("d4d4c8") if grocery else Color("ceb8a1")
	var trim:=RED if grocery else Color("b82827")
	part(f,Vector3(0,-2.,-d*.5),w,9.174,d,paint,"cassette" if grocery else "brickw")
	if not grocery:
		part(f,Vector3(1.913,-2.,-17.361),19.135,9.164,10.837,WARM,"brickw")
		parapet(pos(f,1.911,0,-12.051),19.111,10.978,7.165,ZINC)
	parapet(f,w,d,7.179,SLATE)
	var front:=pos(f,0,0,.048)
	part(front,Vector3(0,3.073,.101),w+.18,1.263,.366,trim,"metal")
	part(front,Vector3(0,3.02,.281),w+.226,.085,.064,CHALK,"enamel")
	part(front,Vector3(0,4.323,.294),w+.233,.073,.064,ALU,"enamel")
	part(front,Vector3(0,-1.481,.018),w+.055,2.035,.166,SLATE,"stone")
	for j in 9:
		var x:float=(j-4)*w/9.
		if j!=2:
			display(pos(front,x,.702,.142),w/9.-.44,2.113,(j+2)%8,2,FRAME,1.677)
			if not grocery and j in [3,4,8]:bars(pos(front,x,.733,.213),w/9.-.397,2.083)
		window(pos(front,x,4.776,.064),1.837,1.931,2,1.441,FRAME)
		if j in [1,6]:ac(pos(front,x+1.423,4.919,.244))
		if j in [0,4,8]:part(front,Vector3(x,4.497,.135),2.308,.094,.291,FRAME)
	var main:float=-w*2./9.
	entry(pos(front,main,0,.112),3.327,trim,2)
	signboard(pos(front,main*.5,3.729,.374),"Пятёрочка" if grocery else "МАГНИТ",
		9.018 if grocery else 7.079,1.108,trim,FRAME,.79,.715)
	if not grocery:signboard(pos(front,4.,3.716,.392),"МОЯ ЦЕНА",5.034,.855,LEMON,INK)
	else:
		var badge:=front*Vector3(3.191,3.706,.448)
		rod(badge,badge+front.basis.z*.078,.684,CHALK,"enamel",24)
		letters("5",pos(front,3.191,3.706,.579),.765,.992,SCARLET)
	for s:int in [-1,1]:
		var g:=pos(f,s*w*.5,.0,-d*.5,s*PI*.5)
		part(g,Vector3(0,-1.81,.037),d+.147,2.331,.14,SLATE,"stone")
		part(g,Vector3(0,3.064,.087),d+.063,1.271,.317,trim,"metal")
		for i in 4:
			var x:float=(i-1.5)*d*.225
			window(pos(g,x,4.632,.054),1.862,2.146,2,1.671)
			if i in [1,2]:ac(pos(g,x,2.213,.273))
		var p:=pos(g,-d*.241,.254,.118)
		doors(p,1.752,2.415,2,SLATE,1.66)
		part(p,Vector3(.0,2.515,.483),2.291,.127,1.19,ZINC,"metal")
		entry_light(p,0,2.46,.373)
	var dock:=pos(f,0,0,-d if grocery else -22.83,PI)
	for s:int in [-1,1]:
		part(dock,Vector3(s*4.716,.28,.036),3.852,3.318,.17,SLATE,"metal")
		for row in 11:part(dock,Vector3(s*4.716,.37+row*.296,.177),3.64,.282,.088,SILVER,"metal")
		for j in 3:window(pos(dock,1.443*s+2.941*j*s,4.538,.112),1.785,1.839,2,1.336)
