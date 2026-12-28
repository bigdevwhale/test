extends "res://game/streets/vahitova_gubkina_rubin.gd"
## House of Justice. Three different parapets, bronze vestibule,
## scale medallion and the raised corners belong to a single ensemble.
const GU_GILT := Color("bd9657")
const GU_COFFEE := Color("523b34")
const GU_HONEY := Color("dbbd8c")

func _gu_court(b: Dictionary) -> void:
	var f := block_frame(b)
	const BASE := .683
	const FH := 3.557
	const TOP := BASE+3.*FH
	var beige := Color("d0ab71")
	var white := Color("eee7d9")
	var brown := Color("835849")
	var wine := Color("745046")
	var port := pos(f,1.496,0,9.824)
	# Square main volume and the return blocks that extend back past
	# the cadastral outline on each side, visible from Promyshlennaya.
	rect(f,37.963,19.65)
	for s: float in [-1.,1.]:
		var inner := 17.73*s
		var outer := -26.91 if s<0. else 31.12
		var back := -27.82 if s<0. else -31.95
		var front := 8.525
		var w := absf(outer-inner)
		var d := front-back
		var tower := pos(f,(outer+inner)*.5,0,(front+back)*.5)
		rect(tower,w,d)
		var h := TOP+(1.77 if s<0. else 2.95)
		for j in 4:
			var g := frame_at(tower,w,d,j)
			var span := w if j<2 else d
			var corner := j==0
			var solid_side := (j==2 and s>0.) or (j==3 and s<0.)
			watertable(g,span,BASE,wine)
			_gu_wall(g,span,BASE,FH,3,beige,"plaster",[],3.169,1.818,1.952,3)
			plane(g,-span*.5,span*.5,TOP,h,GU_HONEY)
			if not solid_side:
				_gu_court_joints(g,span,h)
				if corner:
					window(pos(g,0,TOP+.321,.074),span-1.383,.883,8,.596,SILVER,.77)
				if span>16.:
					downpipe(g,-span*.5+.421,h+.027)
			part(g,Vector3(0,h-.196,.123),span+.199,.226,.194,GU_CARBON,"metal")
		roof(pos(tower,0,0,0,PI*.5),d,w,h+.168,1.536,Color(b.roof))
	# Centre of the front. Four white bays with brown spandrels above
	# the recessed glass entrance. Treat both façades as one continuous wall.
	var g := pos(f,.0,0,9.824)
	watertable(g,37.96,BASE,wine)
	var left := 1.496-7.57
	var right := 1.496+7.57
	for sign_: float in [-1.,1.]:
		var u0 := -18.978 if sign_<0. else right
		var u1 := left if sign_<0. else 18.978
		var width := u1-u0
		var face := pos(g,(u0+u1)*.5,0,0)
		_gu_wall(face,width,BASE,FH,3,beige,"plaster",[],3.146,1.995,1.941,3)
		_gu_court_joints(face,width,TOP)
		part(face,Vector3(0,TOP-.211,.031),width,.294,.256,GU_CARBON,"steel")
		downpipe(face,sign_*(width*.5-.473),TOP)
		plane(pos(f,sign_*18.978,.0,.61,sign_*PI*.5),-.78,.78,BASE,TOP,beige)
	for j in 4:
		var u := (j-1.5)*3.681
		var q := pos(port,u,0,.203)
		plane(q,-1.942,1.942,BASE,BASE+FH,white)
		for level in [1,2]:
			var y := BASE+float(level)*FH
			opening(q,-1.942,1.942,y,y+FH,0.,y+.987,2.288,2.148,brown,"sov_folded",3)
		for k in 2:
			var x := u-1.867+k*3.691
			var column := pos(port,x,BASE,.363)
			part(column,Vector3.ZERO,.763,TOP-BASE+.219,.604,white,"plaster")
			part(column,U*(TOP-BASE+.169),.926,.183,.659,GU_LIGHT,"stone")
			entry_light(port,x,TOP-.68,.754)
	part(port,Vector3(0,TOP-.079,.207),15.01,1.691,.674,white,"plaster")
	part(port,Vector3(0,TOP+1.543,.236),15.11,.161,.733,GU_LIGHT,"stone")
	part(port,Vector3(0,TOP+1.676,.206),7.494,.767,.674,white,"plaster")
	part(port,Vector3(0,TOP+2.42,.22),7.618,.139,.809,GU_LIGHT,"stone")
	var rear := pos(f,0,0,-9.821,PI)
	watertable(rear,37.956,BASE,GU_STONE)
	_gu_wall(rear,37.956,BASE,FH,3,beige,"plaster",[],3.454,1.814,1.864,3)
	part(f,U*(TOP-.087),38.,.257,20.,Color(b.roof),"metal")
	_gu_scales(pos(port,0,TOP+1.111,.672))
	_gu_lobby(port)
	for i in 3:
		var rod_ := port*Vector3((i-1.)*.39,4.981,3.911)
		var end_ := rod_+port.basis.x*(i-1.)*.733+U*2.761+port.basis.z*.766
		rod(rod_,end_,.026,GU_STONE,"steel",7,.021)
		var colours := [IVORY,Color("28478d"),Color("a64339")]
		if i==2:colours=[LEAF,IVORY,VERMILION]
		var side := -1. if i==0 else 1.
		for j in 3:
			var top := end_-U*(j*.246)
			var tail := port.basis.x*side*(.91+j*.037)-U*.368+port.basis.z*.448
			var low := top-U*.249
			var tint: Color = colours[j]
			t.quad("paint",top,low,low+tail,top+tail,tint,Rect2(0,0,1,.25))
			t.quad("paint",low,top,top+tail,low+tail,tint,Rect2(0,0,1,.25))
	porch_marker(port,"АГАДУЛЛИНА","12",11.982,3.056,.109)
	# Parking lines stop before the landing, leaving the central pair
	# of handrails and the broad visitor walkway clear.
	for side: int in [-1,1]:
		for i in 8:
			var x := side*(7.411+2.864*i)
			_gu_stripe(f,Vector2(x,21.28),Vector2(x,26.043),.105)
			if i:
				_gu_stripe(f,Vector2(x,21.28),Vector2(x-side*2.864,21.28),.105)

func _gu_stripe(f: Transform3D,a: Vector2,b: Vector2,width: float) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/1.051))
	var p := ground_frame(f,a.x,a.y).origin+U*.049
	for i in n:
		var v := a.lerp(b,float(i+1)/n)
		var q := ground_frame(f,v.x,v.y).origin+U*.049
		var normal := p.direction_to(q).cross(U).normalized()*width*.5
		t.quad("paint",p-normal,p+normal,q+normal,q-normal,Color("dbdacf"),Rect2(0,0,width,p.distance_to(q)))
		p=q

func _gu_court_joints(f: Transform3D,w: float,top: float) -> void:
	var tint := Color("ae9674")
	var n := roundi(w/1.211)
	for i in range(1,n):
		var x := lerpf(-w*.5,w*.5,float(i)/n)
		for j in 3:
			var y := .778+j*3.557
			part(f,Vector3(x,y,.002),.013,.632,.013,tint,"metal")
			part(f,Vector3(x,y+2.854,.002),.013,.611,.013,tint,"metal")
	for j in 3:
		var y := .721+j*3.557
		part(f,Vector3(0,y+.406,.003),w,.018,.02,tint,"metal")
		part(f,Vector3(0,y+3.082,.003),w,.018,.02,tint,"metal")
	part(f,Vector3(0,top-.313,.013),w,.049,.051,tint,"metal")

func _gu_lobby(f: Transform3D) -> void:
	var g := pos(f,0,.0,3.912)
	rect(pos(g,0,0,-1.849),17.148,3.918)
	part(g,Vector3(0,-1.297,-1.876),17.299,1.922,4.051,GU_COFFEE,"stone")
	for side: float in [-1.,1.]:
		window(pos(g,side*4.953,.626,.06),6.792,2.907,5,1.986,GU_COFFEE,.271)
		window(pos(g,side*8.478,.626,-1.968,side*PI*.5),3.861,2.892,3,1.966,GU_COFFEE,.265)
		part(g,Vector3(side*8.486,.574,.017),.313,2.963,.387,GU_COFFEE,"metal")
		part(g,Vector3(side*1.573,.574,.017),.213,2.963,.323,GU_COFFEE,"metal")
		_gu_wall_plate(g,side*1.856,1.877,BURGUNDY)
	doors(pos(g,.0,.625,.098),2.921,2.916,4,GU_COFFEE,.182,2.426)
	part(g,Vector3(0,3.519,-1.911),17.76,1.471,4.561,GU_COFFEE,"sov_folded")
	part(g,Vector3(0,4.958,-1.918),17.966,.126,4.632,GU_STONE,"steel")
	inscription(pos(g,0,4.248,.433),"ДОМ ПРАВОСУДИЯ",9.323,.719,GU_GILT)
	flight(pos(g,0,0,.112),16.208,.969,4,.154,Color("a66e59"),false)
	for s: float in [-1.,1.]:
		var p := g*Vector3(s*.864,.622,.25)
		var m := g*Vector3(s*.864,.622,1.112)
		var q := g*Vector3(s*.864,.159,2.186)
		for v: Vector3 in [p,m,q]:rod(v,v+U*.982,.034,GU_STONE,"steel",7)
		pipe([p+U*.974,m+U*.974,q+U*.974],.036,GU_COFFEE,"steel",7)
		t.rail(Town.v2(p),Town.v2(q))
		entry_light(g,s*3.7,3.471,.164)

func _gu_scales(f: Transform3D) -> void:
	var p := f.origin
	var x := f.basis.x
	var z := f.basis.z
	rod(p-z*.138,p,.849,GU_COFFEE,"metal",30)
	ring(p,z,.842,.052,GU_GILT,"metal",36,6)
	rod(p-U*.637,p+U*.671,.039,GU_GILT,"metal",7)
	rod(p-x*.594+U*.198,p+x*.594+U*.198,.041,GU_GILT,"metal",7)
	ball(p+U*.511,Vector3(.09,.119,.081),GU_GILT,"metal",8)
	for s: float in [-1.,1.]:
		var arm := p+x*(s*.447)+U*.214
		var scale_ := arm-U*.431
		for k: float in [-1.,1.]:rod(arm,scale_+x*(k*.208),.019,GU_GILT,"metal",6)
		rod(scale_-U*.072,scale_,.074,GU_GILT,"metal",10,.228)
