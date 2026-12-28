extends "res://game/streets/vahitova_moryakova.gd"
## Four houses on the uphill side of Lyzhnaya across from the spring.
const LY_GREEN:=Color("acc3af")
const LY_FIR:=Color("324e3b")
const LY_IRON:=Color("392f32")
const LY_BROWN:=Color("6b4430")
const LY_OAK:=Color("704230")
const LY_RED:=Color("853d3c")
const LY_TAN:=Color("c58763")

func _ly_wall(f:Transform3D,w:float,d:float,h:float,col:Color,mat:="brickw") -> void:
	part(f,-U*1.832,w,1.832+h,d,col,mat)
	part(f,-U*1.857,w+.11,2.218,d+.112,col.darkened(.44),"stone")
	part(f,U*.354,w+.143,.058,d+.15,col.lightened(.053),"enamel")
	rect(f,w,d)

func _ly_sash(f:Transform3D,w:float,h:float,c:Color,n:=2,transom:=false) -> void:
	part(f,-U*.051,w+.173,h+.136,.086,c.darkened(.422),"enamel")
	glass(pos(f,0,0,.052),w,h,1.)
	for i in n+1:
		part(f,Vector3((float(i)/n-.5)*w,-.033,.067),.061,h+.078,.082,c,"enamel")
	for y in [-.038,h-.024]:
		part(f,Vector3(0,y,.067),w+.094,.061,.084,c,"enamel")
	if transom:part(f,Vector3(0,h*.732,.066),w,.049,.067,c,"enamel")
	part(f,Vector3(0,-.091,.081),w+.19,.056,.223,c.lightened(.093),"steel")

func _ly_stack(f:Transform3D,x:float,z:float,h:float,col:Color,w:=.741,d:=.687) -> void:
	var p:=pos(f,x,h-3.219,z)
	part(p,Vector3.ZERO,w,3.219,d,col,"brick")
	part(p,U*3.114,w+.111,.139,d+.091,col.lightened(.094),"brick")
	for i in [-1.,1.]:
		part(p,Vector3(i*(w*.5-.066),3.233,0),.059,.265,d-.103,col,"steel")
	part(p,U*3.479,w+.193,.079,d+.157,LY_IRON,"metal")

func _ly_arc(f:Transform3D,p:Vector2,q:Vector2,c:Color,h:=1.949,n:=0) -> void:
	var count:=n if n else maxi(1,roundi(p.distance_to(q)/3.34))
	var prev:=ground_frame(f,p.x,p.y).origin
	for i in count:
		var a:=p.lerp(q,(i+1.)/count)
		var point:=ground_frame(f,a.x,a.y).origin
		_ly_sheet(prev,point,c,h)
		prev=point

func _ly_sheet(a:Vector3,b:Vector3,col:Color,h:float) -> void:
	var w:=a.distance_to(b)
	if w<.04:return
	var x:=a.direction_to(b)
	var z:=x.cross(U).normalized()
	var trim:=col.darkened(.361)
	var rise:=minf(.356,.098*w)
	var steps:=maxi(5,roundi(2.518*w))
	var foot:=a
	var cap:=a+U*h
	for j in steps:
		var u:=(j+1.)/steps
		var point:=a.lerp(b,u)
		var crown:=point+U*(h+rise*4.*u*(1.-u))
		var d:=w/steps
		t.quad("sov_folded",foot,point,crown,cap,col,Rect2(d*j,0,d,h))
		t.quad("sov_folded",point-z*.031,foot-z*.031,cap-z*.031,crown-z*.031,
				col.darkened(.063),Rect2(-d*(j+1),0,d,h))
		rod(cap,crown,.034,trim,"enamel",6,-1,false)
		foot=point
		cap=crown
		var knot:=h+.048
		if j==0 or j+1==steps:
			var end:=a if j==0 else b
			var pillar:=Transform3D(Basis.IDENTITY,end)
			part(pillar,-U*.277,.11,knot+.281,.121,trim,"steel")
			part(pillar,U*knot,.132,.029,.141,col.lightened(.129),"enamel")
	var curb:=Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
	part(curb,-U*.377,w+.011,.49,.156,Color("524745"),"stone")
	t.rail(Town.v2(a),Town.v2(b))

func _ly_gate(f:Transform3D,p:Vector2,q:Vector2,c:Color,h:=1.874) -> void:
	var a:=ground_frame(f,p.x,p.y).origin
	var b:=ground_frame(f,q.x,q.y).origin
	if b.distance_to(a)<2.861:return
	var w:=a.distance_to(b)
	var x:=a.direction_to(b)
	var z:=x.cross(U).normalized()
	var base:=Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
	# Vehicle leaves stay shut. The wicket beside them is open and the
	# walking gap is measured between the posts, not the offset screen.
	for side:float in [-1.,1.]:
		var start:=w*(side-1.)*.25
		var end:=w*(side+1.)*.25
		var last:=base*Vector3(start,h+.227*(1.-absf(start)*2./w),0.)
		var n:=ceili((end-start)/.147)
		for j in n+1:
			var u:=lerpf(start,end,float(j)/n)
			var y:=h+.227*(1.-absf(u)*2./w)
			var pt:=base*Vector3(u,y,0.)
			if j:
				rod(last,pt,.03,c,"enamel",7,-1,false)
				rod(last-U*.194,pt-U*.194,.016,c,"enamel",6,-1,false)
			part(base,Vector3(u,.133,.0),.031,y-.112,.032,c,"enamel")
			last=pt
		part(base,Vector3(side*w*.25,.098,0),w*.5,.087,.081,c,"steel")
		part(base,Vector3(side*w*.5,-.257,0),.139,h+.37,.137,c.darkened(.314),"steel")
		ball(base*Vector3(side*w*.5,h+.153,0),Vector3.ONE*.083,c,"enamel",8)
	part(base,Vector3(.0,.117,0),.071,h+.189,.094,c,"steel")
	t.rail(Town.v2(a),Town.v2(b))

func _ly_worker(f:Transform3D,w:float,d:float,h:float,c:Color,tile:Color,
		gate_color:Color) -> void:
	_ly_wall(f,w,d,h,c)
	roof(f,w,d,h+.104,1.021,tile,true,c,.282)
	var front:=pos(f,.0,.074,d*.5)
	_near_roller(front,w-1.383,h-.478,gate_color,LY_IRON)
	for i:float in [-1.,1.]:
		_near_pipe(front,(w*.5-.101)*i,h,tile)

func _ly_green(b:Dictionary) -> void:
	var f:=block_frame(b)
	var tile:=Color("496251")
	var p:=pos(f,-2.962,0.,0.,PI*.5)
	_ly_wall(p,17.074,14.738,5.214,LY_GREEN,"plaster")
	_near_gable(p,17.074,14.738,5.214,2.287,tile,LY_GREEN,"plaster",.462,FRAME)
	# A lower gable over the single garage cuts into the east face.
	var lower:=pos(f,7.371,.0,-3.876,PI*.5)
	_ly_wall(lower,9.332,5.928,3.636,LY_GREEN,"plaster")
	_near_gable(lower,9.332,5.928,3.636,1.338,tile,LY_GREEN,"plaster",.343,FRAME)
	var front:=pos(lower,0,0,2.967)
	_near_roller(pos(front,1.687,.084,0),3.536,2.581,Color("45604f"),LY_FIR)
	for i in 12:
		var x:=-1.884+3.768*(i+.5)/12.
		part(front,Vector3(x+1.687,2.586-.041*x*x,.119),.326,.238,.172,
				LY_GREEN.lightened(.041),"plaster")
	_ly_sash(pos(front,-2.459,.88,0),2.911,1.852,FRAME,3,true)
	_ly_sash(pos(p,0.,5.542,7.383),3.016,.86,FRAME,3)
	var blue:=Color("68949f")
	var awn:=pos(front,-2.456,2.917,1.154).rotated_local(R,.105)
	part(awn,Vector3.ZERO,3.849,.063,2.364,blue,"enamel")
	for j in 8:part(awn,Vector3((j-3.5)*.546,-.057,0),.034,.112,2.437,FRAME,"steel")
	for u:float in [-4.25,-.66]:
		part(front,Vector3(u,-.277,2.145),.112,3.029,.11,FRAME,"enamel")
		obstacle(front*Vector3(u,0,2.144),.09,7)
	var g:=pos(f,0,0,-8.554,PI)
	for u:float in [-8.591,-6.887,-5.24,-3.544,-1.839,-.193,1.47,3.213]:
		_ly_sash(pos(g,u,1.9,0),1.116,.844,FRAME)
	for u:float in [-3.081,-.92,1.245,3.467,7.581]:
		_ly_sash(pos(g,u,3.346,0),1.46,1.391,FRAME,2,true)
	for j in [-1.,1.]:
		part(g,Vector3(0,3.039+j*.159,.043),20.714,.061,.102,FRAME,"enamel")
	for u:float in [-8.093,5.77]:
		_near_pipe(g,u,5.18,FRAME)
	for side:int in [0,1]:
		var face:=pos(p,.0,.0,7.376) if side==0 else pos(p,.0,.0,-7.376,PI)
		for u:float in ([-6.515,-1.933] if side==0 else [-5.372,-1.477,1.597,5.338]):
			_ly_sash(pos(face,u,3.249,.02),1.741,1.415,FRAME,2,true)
	_ly_sash(pos(p,-6.417,.907,7.383),1.817,1.687,FRAME,2,true)
	doors(pos(p,-4.04,.366,7.397),1.308,2.245,1,LY_FIR,.514,1.767)
	var entry:=pos(p,-4.04,.0,7.399)
	for i in 3:
		part(entry,Vector3(.0,-.256,1.263-.224*i),2.196,.364+.119*i,2.584-.441*i,
				Color("959485"),"stone")
		t.add_deck(pos(entry,.0,0.,1.263-.224*i),2.196,2.584-.441*i,f.origin.y+.108+.119*i)
	_ly_stack(f,-2.791,-3.133,8.448,Color("373a38"),1.067,1.035)
	_ly_stack(f,.239,-3.212,8.059,Color("454944"),.762,.775)
	# The shared masonry enclosure follows OSM 581635316 in three runs.
	_ly_arc(f,Vector2(10.33,-8.539),Vector2(19.692,-8.539),LY_FIR,1.965,3)
	# The panorama shows it running on between the lane and the house.
	_ly_arc(f,Vector2(10.33,-8.539),Vector2(9.4,-9.62),LY_FIR,1.965,1)
	_ly_arc(f,Vector2(9.4,-9.62),Vector2(-10.9,-9.62),LY_FIR,1.965,6)
	_ly_arc(f,Vector2(19.692,-8.539),Vector2(20.503,-6.456),LY_FIR,1.978,1)
	_ly_gate(f,Vector2(20.503,-6.456),Vector2(22.408,-1.556),LY_FIR)
	_ly_arc(f,Vector2(23.026,.03),Vector2(26.648,9.353),LY_FIR,1.965,3)
	_ly_arc(f,Vector2(26.648,9.353),Vector2(9.52,10.26),LY_FIR,1.931,5)
	var plaque:=ground_frame(f,20.18,-7.52).rotated_local(U,1.933)
	part(plaque,U*1.083,1.713,.416,.122,LY_FIR,"enamel")
	part(plaque,U*1.122,1.645,.337,.131,MILK,"enamel")
	part(plaque,Vector3(.442,1.165,.07),.016,.226,.007,LY_FIR,"enamel")
	letters("Р. ФАХРЕТДИНА",pos(plaque,-.191,1.291,.081),1.103,.119,LY_FIR,.006)
	letters("16",pos(plaque,.631,1.291,.081),.219,.189,LY_FIR,.006)

func _ly_bay(b:Dictionary) -> void:
	var f:=block_frame(b)
	var tile:=Color("59403c")
	var render_:=Color("c58561")
	_ly_wall(f,14.229,11.555,3.719,render_,"plaster")
	roof(f,14.23,11.56,3.867,2.371,tile,true,render_,.502)
	var east:=pos(f,7.127,.0,.0,PI*.5)
	var strip:=[Vector2(-1.51,-.08),Vector2(-.43,1.411),
		Vector2(2.69,1.411),Vector2(3.77,-.08)]
	var finial:=east*Vector3(1.13,5.295,.33)
	var poly:=PackedVector2Array()
	for q:Vector2 in strip:poly.append(Town.v2(east*Vector3(q.x,0,q.y)))
	t.block(poly)
	for i in strip.size()-1:
		var a:Vector2=strip[i]
		var end:Vector2=strip[i+1]
		var wall:=pos(east,(a.x+end.x)*.5,.0,(a.y+end.y)*.5,-a.direction_to(end).angle())
		var w:=a.distance_to(end)
		part(wall,-U*.518,w+.005,4.264,.136,render_,"plaster")
		part(wall,U*3.667,w+.162,.149,.345,MILK,"enamel")
		var pane_w:=w-.356
		_ly_sash(pos(wall,.0,.675,.079),pane_w,2.684,LY_OAK,2 if i==1 else 1)
		var left:=east*Vector3(1.13+(a.x-1.13)*1.138,3.826,a.y*1.14+.078)
		var right:=east*Vector3(1.13+(end.x-1.13)*1.138,3.826,end.y*1.14+.078)
		t.quad("metal",left,right,finial,finial,tile,Rect2(0,0,w,2.198))
		rod(left,finial,.057,tile.lightened(.067),"metal",6)
		rod(left,right,.068,LY_OAK,"enamel",7)
	rod(finial,finial+U*.204,.061,LY_IRON,"steel",7,.012)
	var north:=pos(f,.0,0.,-5.784,PI)
	for u:float in [-4.396,-1.532,1.412,4.205]:
		_ly_sash(pos(north,u,.86,.021),1.297,2.449,LY_OAK)
	_ly_sash(pos(east,-3.93,.904,.021),1.402,2.299,LY_OAK,2)
	var south:=pos(f,.0,0.,5.784)
	for u:float in [-5.51,-2.131,1.82]:
		_ly_sash(pos(south,u,.918,0),1.717,2.267,LY_OAK)
	doors(pos(south,3.294,.346,.019),1.21,2.391,1,LY_IRON,.733,1.825)
	awning(pos(south,3.29,.0,.0),2.589,1.527,2.847,tile)
	for i in 3:
		part(south,Vector3(3.294,-.338,.816-.141*i),2.586,.452+.114*i,1.673-.281*i,
				Color("978775"),"stone")
		t.add_deck(pos(south,3.294,.0,.816-.141*i),2.586,1.673-.281*i,f.origin.y+.114+.114*i)
	for side:int in [-1,1]:
		_near_pipe(south,6.967*side,3.858,tile)
		_near_pipe(north,6.967*side,3.858,tile)
	_ly_stack(f,-2.113,-1.376,6.943,Color("4e3332"),1.378,.969)
	# Behind the house a long shallow work bay and the return shed sit
	# under two distinct ridges, one visible above the garden gates.
	var shed:=ground_frame(f,-5.117,-17.228).rotated_local(U,PI*.5)
	_ly_worker(shed,9.221,7.787,3.435,render_,tile,Color("58433b"))
	var aux:=ground_frame(f,-4.961,-27.973).rotated_local(U,PI*.5)
	_ly_wall(aux,11.937,6.773,4.892,Color("a57348"),"brickw")
	var slant:=pos(aux,.0,5.276,.0).rotated_local(R,-.094)
	part(slant,Vector3.ZERO,12.58,.152,7.564,tile,"metal")
	# Continue both returns to the actual gradient of the single pitch.
	for j in 4:
		var end:=frame_at(aux,11.937,6.773,j)
		var wh:=5.969 if j<2 else 3.387
		var left:=end*Vector3(-wh,4.887,0)
		var right:=end*Vector3(wh,4.887,0)
		var rise_l:=.407+tan(.094)*(aux.affine_inverse()*left).z
		var rise_r:=.407+tan(.094)*(aux.affine_inverse()*right).z
		t.quad("brickw",left,right,right+U*rise_r,left+U*rise_l,
				Color("a57348"),Rect2(0,0,2.*wh,maxf(rise_l,rise_r)))
	for u:float in [-4.258,.947]:_ly_sash(pos(aux,u,2.788,3.389),1.181,1.753,LY_OAK)
	_ly_arc(f,Vector2(-6.991,11.342),Vector2(4.832,11.747),LY_BROWN,2.103,4)
	_ly_gate(f,Vector2(6.441,11.76),Vector2(11.04,11.863),LY_BROWN)
	_ly_arc(f,Vector2(11.04,11.863),Vector2(12.807,11.977),LY_BROWN,2.101,1)
	_ly_arc(f,Vector2(12.807,11.977),Vector2(12.312,-15.883),LY_BROWN,2.156,8)
	_ly_arc(f,Vector2(12.312,-15.883),Vector2(10.435,-19.184),LY_BROWN,2.156,1)
	_ly_gate(f,Vector2(10.435,-19.184),Vector2(8.842,-23.571),LY_BROWN)
	_ly_arc(f,Vector2(8.842,-23.571),Vector2(2.027,-34.246),LY_BROWN,2.1,4)
	_ly_arc(f,Vector2(2.027,-34.246),Vector2(-11.941,-34.085),LY_BROWN,2.132,4)

func _ly_timber(b:Dictionary) -> void:
	var f:=block_frame(b)
	var p:=pos(f,0,0,0,PI*.5)
	var tile:=Color("9e3534")
	var stain:=Color("80452e")
	_ly_wall(p,12.304,13.079,5.267,stain,"wood")
	_near_gable(p,12.304,13.079,5.267,2.387,tile,LY_OAK,"wood",.511,LY_OAK)
	# Broad gable glazing with narrow oak mullions, continuing into the
	# triangular top lights. Each pane is cut by the true slope.
	var g:=pos(p,.0,.0,6.561)
	var slope:=2.387/6.152
	for i in 8:
		var u:=-5.486+1.3715*i
		var b0:=u+1.3715
		var h1:=7.474-slope*absf(u)
		var h2:=7.474-slope*absf(b0)
		var a:=g*Vector3(u,4.059,.028)
		var c:=g*Vector3(b0,4.059,.028)
		t.quad("ks_smoke",a,c,c+U*(h2-4.059),a+U*(h1-4.059),FRAME,
				Rect2(u+5.488,.0,1.372,maxf(h1,h2)-4.059))
		part(g,Vector3(u,4.01,.066),.111,h1-3.98,.146,LY_OAK,"wood")
		if i==7:part(g,Vector3(b0,4.01,.066),.111,h2-3.98,.146,LY_OAK,"wood")
		rod(a+U*(h1-4.059),c+U*(h2-4.059),.078,LY_OAK,"wood",7)
	part(g,Vector3(0,3.941,.072),11.483,.136,.164,LY_OAK,"wood")
	part(g,Vector3(0,5.221,.082),11.111,.108,.103,LY_OAK,"wood")
	for s:int in [-1,1]:
		_ly_sash(pos(g,3.61*s,1.091,.028),1.935,2.057,LY_OAK,2,true)
		var side:=pos(p,6.172*s,0,0,PI*.5*s)
		for u:float in [-3.714,.318,4.171]:
			_ly_sash(pos(side,u,.984,.0),1.551,1.638,LY_OAK)
			_ly_sash(pos(side,u,3.431,.0),1.616,1.397,LY_OAK)
		for u:float in [-5.85,5.85]:_near_pipe(side,u,5.313,tile)
	for j in 17:
		part(g,Vector3(.0,.517+j*.19,.012),12.266,.019,.027,stain.darkened(.287),"wood")
	doors(pos(g,.019,.436,.0),1.727,2.264,1,LY_OAK,.439,1.871)
	for i in 4:
		part(g,Vector3(0,-.418,1.408-.132*i),3.657,.527+.111*i,2.828-.267*i,
				LY_OAK,"stone")
		t.add_deck(pos(g,.0,.0,1.408-.132*i),3.657,2.828-.267*i,f.origin.y+.109+.111*i)
	var rooflet:=pos(g,0,2.892,1.456)
	_near_gable(rooflet,4.057,2.92,.133,1.05,tile,stain,"wood",.194,LY_OAK)
	for s:int in [-1,1]:
		part(g,Vector3(s*1.674,-.239,2.651),.193,3.368,.193,stain,"wood")
		obstacle(g*Vector3(s*1.674,0,2.651),.124,7)
	_ly_stack(f,-1.191,-1.834,7.567,Color("883f36"))
	_ly_arc(f,Vector2(21.953,-17.66),Vector2(29.675,3.765),LY_RED,2.163,7)
	_ly_gate(f,Vector2(29.675,3.765),Vector2(26.234,7.616),LY_RED)
	_ly_arc(f,Vector2(25.108,8.873),Vector2(-14.774,8.034),LY_RED,2.111,11)

func _ly_corner(b:Dictionary) -> void:
	var f:=block_frame(b)
	var tan:=Color("b38a64")
	var tile:=Color("534043")
	_ly_wall(f,13.101,11.06,5.767,tan)
	roof(f,13.117,11.061,5.891,2.386,tile,true,tan,.412)
	var g:=pos(f,1.232,0,-5.55,PI)
	_near_gable(pos(g,.0,5.77,-1.211),5.961,3.67,.019,2.131,tile,Color("46495d"),
			"steel_wall",.24,Color("cbbe9f"))
	_ly_sash(pos(g,0,5.943,.734),1.291,1.412,LY_OAK)
	for side:int in range(4):
		var face:=frame_at(f,13.122,11.081,side)
		for u:float in [-3.642,.0,3.633]:
			if side!=1 or u!=.0:_ly_sash(pos(face,u,1.082,.0),1.411,1.749,LY_OAK)
			_ly_sash(pos(face,u,3.579,.0),1.519,1.689,LY_OAK,2,true)
	var entry:=pos(f,.0,.0,-5.553,PI)
	doors(pos(entry,.0,.321,.034),1.222,2.119,1,LY_IRON,.418,1.91)
	awning(entry,2.251,1.547,2.567,tile)
	_ly_stack(f,-4.217,1.118,7.537,Color("443433"))
	_ly_arc(f,Vector2(-10.778,-10.338),Vector2(-3.997,-10.615),LY_IRON,2.103,2)
	_ly_arc(f,Vector2(-2.288,-10.621),Vector2(7.237,-10.759),LY_IRON,2.103,3)
	_ly_gate(f,Vector2(7.237,-10.759),Vector2(11.869,-10.819),LY_IRON)
	_ly_arc(f,Vector2(11.869,-10.819),Vector2(15.739,-10.801),LY_IRON,2.103,1)
	_ly_arc(f,Vector2(15.739,-10.801),Vector2(16.531,7.924),LY_IRON,2.143,6)
