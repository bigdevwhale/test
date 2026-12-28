extends "res://game/commercial.gd"
## Buildings on the east side of the duck pond, looking up from Kuybysheva.
const BLOCKS:=[28936641,28936645,28936649]
const IVORY:=Color("edeee4")
const BAND:=Color("f1bd76")
const TURQUOISE:=Color("81c7c4")
const BLUE:=Color("4e8ebb")
const IRON:=Color("505457")
const DARK_ASH:=Color("4c4a4b")
const WALL:=Color("d8ccb0")
const CLAY:=Color("b9b0a6")
const CORNER:=Color("1d7c80")
const NAVY:=Color("2c4c9c")
const BLOCKS_GREY:=Color("a3a19a")

func build(b:Dictionary)->void:
	materials(int(b.id))
	var r:Array=b.rect
	var f:=Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	if b.id==28936649:hotel(f,r[2],r[3])
	else:homes(f,r[2],r[3],b.id==28936645,b.get("levels",[]))

func hotel(f:Transform3D,w:float,d:float)->void:
	var siding:=ShaderMaterial.new()
	siding.shader=preload("res://game/sh/siding.gdshader")
	t.mats.siding=siding
	rect(f,w,d)
	var eave:=10.067
	part(f,-U*1.72,w+.106,2.214,d+.106,Color("9a958b"),"stone")
	part(f,U*.478,w,eave-.478,d,WALL,"siding")
	part(f,U*(eave-.181),w+.333,.29,d+.357,CHALK,"enamel")
	var south:=pos(f,0,0,d*.5)
	var north:=pos(f,0,0,-d*.5,PI)
	var west:=pos(f,-w*.5,0,0,-PI*.5)
	var east:=pos(f,w*.5,0,0,PI*.5)
	for i in 4:
		var x:float=[-5.784,-2.564,1.923,5.729][i]
		window(pos(south,x,7.877,0),1.382,1.421,2)
		if i!=1:window(pos(south,x,4.676,0),1.36,1.416,2)
	# Few, scattered lights towards the avenue (panorama key pan:pv17а).
	for row in [[-7.47,6.45,.92],[-7.47,3.,.92],[-3.76,8.,1.34],[-2.15,5.1,1.34],
			[1.34,8.,1.5],[.03,1.4,1.5],[2.72,1.4,1.4]]:
		window(pos(north,row[0],row[1],0),row[2],1.42,1 if row[2]<1. else 2)
	for x in [.38,2.36]:ac(pos(north,x,5.95,.03))
	for side in [south,north]:
		for j in 5:
			var x:float=-7.556+j*3.778
			for floor_ in 3:
				var p:=pos(side,x,.625+3.99*floor_,.066)
				part(p,Vector3.ZERO,.219,.189,.17,IRON,"steel")
				for y in [-.028,.187]:part(p,U*y,.163,.034,.156,FRAME,"lamp")
		for s in [-1,1]:
			var p:Vector3=side*Vector3(9.013*s,.41,.145)
			rod(p,p+U*9.711,.087,IVORY,"enamel")
			for y in [1.01,4.996,8.05]:ring(p+U*y,U,.085,.014,IRON)
	# Symmetric gable with a small attic window and brown metal slopes.
	for side in [west,east]:
		var a:Vector3=side*Vector3(-d*.5,eave,.0)
		var b:Vector3=side*Vector3(d*.5,eave,.0)
		var c:Vector3=side*Vector3(0,eave+3.325,0)
		t.quad("siding",a,b,c+side.basis.x*.001,c,IVORY,Rect2(0,0,d,3.325))
		window(pos(side,0,10.741,.014),1.183,1.088,2)
		if side==east:continue
		for level in 3:window(pos(side,0,1.384+3.217*level,0),1.274,1.483,2)
	for s in [-1.,1.]:
		var base:=pos(f,0,eave+1.754,s*(d*.25+.087)).rotated_local(R,s*.36)
		part(base,-U*.171,w+.707,.22,9.842,CLAY,"metal")
		for i in 28:
			part(base,Vector3(-9.436+i*.7,.023,0),.026,.061,9.935,Color("715348"),"enamel")
		var q:=f*Vector3(1.411*s,eave+2.982,-.715)
		part(Transform3D(f.basis,q),Vector3.ZERO,.92,1.453,.873,IRON,"brickw")
		part(Transform3D(f.basis,q),U*1.426,1.089,.135,.98,DARK,"steel")
	window(pos(west,-2.622,1.38,0),1.303,1.427,2)
	window(pos(west,5.448,1.38,0),1.501,1.271,2)
	# Single-storey service annex on the pond side.
	var ann:=pos(south,-4.592,0,1.577)
	rect(ann,8.651,3.384)
	part(ann,-U*.989,8.651,4.411,3.384,WALL,"siding")
	part(ann,U*3.365,8.927,.198,3.69,IVORY)
	part(pos(ann,0,3.675,.03).rotated_local(R,.112),Vector3.ZERO,9.017,.104,3.776,CLAY,"metal")
	window(pos(ann,.044,1.169,1.717),2.047,1.656,3)
	ac(pos(ann,2.838,2.583,1.721))
	ac(pos(south,-3.285,5.598,.03))
	# Three floors of the glazed stair enclosure facing the street.
	var lobby:=pos(north,w*.5-2.217,0,1.196)
	rect(lobby,5.76,2.459)
	part(lobby,-U*.893,5.76,1.481,2.491,Color("8f8b84"),"stone")
	part(lobby,U*.532,5.685,9.44,2.355,IVORY,"plaster")
	part(lobby,U*3.36+B*1.2,5.72,.72,.1,Color("a9acab"),"enamel")
	for j in 3:
		var y:=.716+j*3.1
		window(pos(lobby,0,y,1.191),5.584,2.997,4,2.338)
		window(pos(lobby,2.85,y,0,PI*.5),2.313,2.997,2,2.338)
	doors(pos(lobby,-.08,.281,1.365),2.39,2.63,2,FRAME,.23,2.269)
	part(lobby,Vector3(0,9.966,0),5.875,.193,2.685,IVORY)
	var entry:=pos(lobby,-.077,0,1.548)
	flight(entry,3.87,.811,2,.142,Color("8f8b84"),false)
	entry_light(entry,0,3.016,.512)
	for i in 3:
		var y:=.331+3.193*i
		if i<2:window(pos(north,-2.159,y+1.044,0),1.446,1.37,2)
		if i:
			var b:=pos(east,-.3,y,.046)
			part(b,B*.552,2.692,.137,1.306,IRON,"stone")
			window(pos(b,.023,.157,0),1.887,2.476,2,1.04)
			for k in 13:part(b,Vector3((k-6)*.219,.12,1.125),.042,.995,.04,IRON,"steel")
			part(b,U*1.109+B*1.125,2.679,.081,.071,IRON,"steel")
			for k in [-1,1]:part(b,Vector3(k*1.287,1.109,.599),.08,.061,1.049,IRON,"steel")
		else:doors(pos(east,3.233,.102,0),1.872,2.347,2,IRON)
	var sign_factory:=preload("res://game/gorky.gd").new(t)
	for sign_ in [[south,.106,"ОТЕЛЬ"]]:
		var h:=pos(sign_[0],sign_[1],6.361,.137)
		part(h,-U*.573,4.388,1.138,.244,BURGUNDY,"enamel")
		sign_factory.letters(sign_[2],pos(h,0,0,.139),Vector2(3.93,.904),t.mats.lamp,.053)
	# Red letters above the street door, and down the gable by the car park.
	letters("САУНА",pos(lobby,.1,3.45,1.28),2.3,.5,Color("b3202c"),.09)
	var strip:=pos(east,5.2,4.35,.04)
	part(strip,Vector3.ZERO,.86,4.5,.12,Color("b3202c"),"enamel")
	for i in 5:letters("ОТЕЛЬ"[i],pos(strip,0,3.72-i*.84,.075),.5,.6,Color("f4efe6"),.03)
	kiosk(pos(north,12.7,0,-1.3))
	# Narrow brown post at the far left corner, letters one above another.
	var blade:=pos(north,-w*.5-1.25,0,1.75)
	part(blade,-U*.832,.62,8.62,.42,Color("8a6a50"),"enamel")
	obstacle(blade.origin,.42)
	for q in [blade,blade.rotated_local(U,PI)]:
		for i in 9:
			var c:="АКВАМАРИН"[i]
			letters(c,pos(q,0,7.05-i*.62,.215),.46,.47,Color("be3023"),.05)
	for q in [south,north,east,west]:
		for i in [-1,1]:
			var p:Vector3=q*Vector3(i*5.36,5.66,1.203)
			t.small_lamp(p,.281)

# Small orange trailer beside the hotel. Plain panels, no trade mark copied.
func kiosk(f:Transform3D)->void:
	var orange:=Color("e08a26")
	rect(f,3.3,2.2)
	for x in [-1.1,1.1]:part(f,Vector3(x,-.3,0),.5,.62,1.7,DARK_ASH,"stone")
	part(f,U*.3,3.3,2.35,2.2,orange,"enamel")
	part(f,U*2.65,3.42,.1,2.34,orange.darkened(.25),"enamel")
	window(pos(f,.35,1.2,1.1),1.9,1.05,2)
	part(f,Vector3(.35,1.06,1.24),2.1,.07,.42,IVORY,"enamel")

# The houses climb the slope away from the avenue in six blocks. Terrain
# levels come from tools/victory_avenue.py (TERRACES).
func homes(f:Transform3D,w:float,d:float,close:bool,levels:Array)->void:
	var accent:=TURQUOISE if close else BLUE
	var roof:=Color("328588") if close else Color("305791")
	var foot:=BLOCKS_GREY if close else NAVY
	var eave:=15.879
	var n:=6
	var span:=w/n
	var blocks_:=[]
	for i in n:
		var g:=pos(f,(i-(n-1)*.5)*span,0,0)
		if levels.size()==n:g.origin.y=levels[i]
		blocks_.append(g)
	for i in n:
		var g:Transform3D=blocks_[i]
		rect(g,span,d)
		part(g,-U*1.987,span+.02,2.707,d+.152,foot,"stone")
		part(g,U*.69,span,eave-.671,d,IVORY,"plaster")
		part(g,U*eave,span+.16,.167,d+.511,roof,"metal")
		for s in [-1,1]:
			var m:=pos(g,0,eave+.543,s*d*.255).rotated_local(R,s*.141)
			part(m,Vector3.ZERO,span+.2,.119,d*.535,roof,"enamel")
			# Close the triangle under the sheets where the next roof is lower.
			var lower:bool=i==(0 if s<0 else n-1)
			if not lower:lower=blocks_[i+s].origin.y<g.origin.y-.05
			if lower:
				var x:float=s*span*.5
				var a:=g*Vector3(x,eave+.12,d*.5*s)
				var b:=g*Vector3(x,eave+.12,-d*.5*s)
				var c:=g*Vector3(x,eave+1.03,0)
				t.quad("plaster",a,b,c,c,IVORY,Rect2(0,0,d,.9))
		for x in [-.25,.25]:
			var h:=pos(g,x*span,16.12,1.148)
			part(h,Vector3.ZERO,1.449,1.227,.74,IVORY,"brickw")
			part(h,U*1.221,1.656,.124,.912,ZINC,"enamel")
	for s in [-1,1]:
		for j in n:
			var a:=pos(blocks_[j if s>0 else n-1-j],0,0,s*d*.5,PI if s<0 else .0)
			if j%2==0:t.blocks.plumbing(pos(a,-span*.5,0,0),span,eave,false)
			part(a,U*.742,1.992,15.224,.172,BAND,"plaster")
			if s<0:t.blocks.stairwell(pos(a,0,0,.186),false)
			for k in 5:
				var p:=pos(a,0,.79+k*2.965,.082)
				if s<0 and k:t.blocks.room(pos(p,0,-.183,.047),1.369,1.55)
				for sign_ in [-1,1]:
					t.blocks.room(pos(p,sign_*2.296,.804,0),1.324,1.573)
					t.blocks.room(pos(p,sign_*8.945,.804,0),1.634,1.573)
					balcony(pos(p,sign_*5.52,0,.007),accent,k==4,roof)
			for sign_ in [-1,1]:
				var f0:=pos(a,sign_*5.52,0,.475)
				rect(f0,3.664,1.031)
				part(f0,-U*.753,3.652,1.571,1.093,foot,"stone")
				var vent:=pos(a,sign_*4.169,15.344,.026)
				part(vent,Vector3.ZERO,.307,.157,.084,ZINC,"metal")
		var end:=pos(blocks_[n-1 if s>0 else 0],s*span*.5,0,0,s*PI*.5)
		part(end,Vector3(.42,.692,0),.86,15.268,.096,BAND if close else NAVY,"plaster")
		if close:part(end,Vector3(d*.5-.52,.692,0),1.12,15.268,.11,CORNER,"plaster")
		for i in 5:
			balcony(pos(end,-1.767,.79+i*2.965,.04),accent,i==4,roof)
			t.blocks.room(pos(end,2.377,1.628+i*2.965,.065),1.308,1.523)
		part(end,Vector3(-1.767,-.83,.476),3.657,1.615,1.029,foot,"stone")
		rect(pos(end,-1.767,0,.478),3.66,1.078)
	# Slim aerial on the roof at the northern end.
	if close:
		var tip:Vector3=blocks_[0]*Vector3(-span*.5+4.4,16.3,1.464)
		rod(tip,tip+U*5.336,.087,ZINC,"steel")
		for i in 3:
			var pole:=Transform3D(Basis(U,TAU*i/3.),tip)
			part(pole,Vector3(0,2.624,.401),.26,1.956,.137,IVORY,"enamel")
			for y in [2.83,4.217]:part(pole,Vector3(0,y,.248),.053,.052,.452,ZINC,"steel")

func balcony(f:Transform3D,col:Color,top:bool,roof:Color)->void:
	var tint:=col.lerp(IVORY,dice.randf_range(.0,.188))
	part(f,-U*.036+B*.442,3.663,.139,1.034,CHALK,"stone")
	part(f,U*.056+B*.482,3.6,.956,1.016,tint,"cassette")
	for x in [-1.752,1.752]:
		part(f,Vector3(x,.049,.491),.101,2.906,1.023,tint,"plaster")
	if dice.randf()<.118:
		t.blocks.room(pos(f,0,.255,.0),2.443,2.311)
		for i in 12:part(f,Vector3((i-5.5)*.298,1.014,.945),.03,.319,.035,ZINC,"steel")
		part(f,U*1.31+B*.946,3.53,.042,.062,ZINC,"steel")
	else:
		window(pos(f,0,1.023,.897),3.413,1.765,4 if dice.randf()<.636 else 5)
	if top:
		var canopy:=pos(f,0,3.378,.553).rotated_local(R,.619)
		part(canopy,Vector3.ZERO,3.805,.113,1.548,roof,"enamel")
		part(f,U*2.775+B*1.138,3.762,.098,.097,CHALK,"enamel")
