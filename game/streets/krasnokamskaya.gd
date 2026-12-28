extends "res://game/streets/vahitova_gubkina.gd"
## Krasnokamskaya between the market and No. 5, and the trading row on
## Gafiatullina. Sizes follow panoramas of May 2025 and the aerial picture.

const Verge := preload("res://game/streets/sovetskaya.gd")
var tufts := []

func verges(b: Dictionary) -> void:
	var row: Array = b.get("vah_grass",[])
	for i in range(0,row.size(),2):tufts.append(t.gy(row[i],row[i+1]))
	if b.ks=="kr5":_kr_hedge()

func finish() -> void:
	super.finish()
	if tufts.is_empty():return
	var grass := Verge.new(t,1135)
	grass.verges = tufts
	grass._verge_grass()

func _kr_hedge() -> void:
	# Untrimmed bushes in front of the pet shop at No. 3.
	var f := Transform3D(Basis(U,-.752),t.gy(412.27,714.015))
	for row: Array in [[-17.4,-8.9,14.6,2],[-4.9,-1.2,13.4,2]]:
		var n := ceili((row[1]-row[0])/.8)
		for i in n:
			for j: int in row[3]:
				plant(f,lerpf(row[0],row[1],(i+.5*j)/n)+wear.randf_range(-.15,.15),row[2]+j*.8+wear.randf_range(-.15,.15),
						wear.randf_range(.95,1.2),wear.randf_range(.85,1.15))

func _m_row(b: Dictionary) -> void:
	# Low trading row: red-brown sheet, a line of shutters, a deep eave.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var rust := Color("9c4a34")
	var dark := Color(b.roof)
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(a,span,.3,Color("6b5148"))
		plane(a,-span*.5,span*.5,.28,3.05,rust,"sov_folded")
		if j==0:
			for i in 7:
				var x := span*((i+.5)/7.-.5)
				if i%3==1:doors(pos(a,x,.12,.05),1.1,2.2,1,Color("d9d5cb"),.5,2.05)
				else:
					window(pos(a,x,.95,.05),2.5,1.45,3,1.05,Color("d9d5cb"))
					if i%2:part(a,Vector3(x,.9,.13),2.6,1.55,.05,Color("8b8f8d"),"sov_folded")
				part(a,Vector3(x,2.55,.1),3.1,.42,.06,[Color("7a2d2a"),Color("d8d3c6"),Color("365f91"),Color("7a2d2a"),Color("c9a23a"),Color("d8d3c6"),Color("7a2d2a")][i],"enamel")
			for i in 8:rod(a*Vector3(span*(i/7.-.5),-.5,1.35),a*Vector3(span*(i/7.-.5),3.,1.35),.04,dark,"steel",6)
			part(a,Vector3(0,2.98,.75),span+.6,.1,1.5,dark,"metal")
	roof(f,w,d,3.08,1.25,dark,false,rust,.45)

func _kr_pavilion(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var wall := Color("a89a86")
	var high := 3.35
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(a,span,.35,Color("6a5a52"))
		plane(a,-span*.5,span*.5,.33,high,wall,"sov_folded")
		if j!=0:continue
		var n := maxi(3,roundi(span/3.4))
		for i in n:
			var x := span*((i+.5)/n-.5)
			if i%4==2:doors(pos(a,x,.12,.05),1.3,2.3,2,MILK,.5,2.1)
			else:window(pos(a,x,1.05,.05),1.9,1.35,2,.95)
	roof(f,w,d,high,1.7 if d>10. else 1.1,Color(b.roof),true,wall,.45)

func _kr_lux(b: Dictionary) -> void:
	# Pavilion with a skirt of metal tiles. The narrow end faces the street.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var stone := Color("c39a5c")
	var tile := Color("7d1f2c")
	var shutter := Color("e4e4df")
	var high := 2.8
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(a,span,.3,Color("7b6248"))
		plane(a,-span*.5,span*.5,.28,high,stone,"brickw")
		part(a,Vector3(0,high-.12,.3),span+1.,.14,.62,Color("4a2024"),"metal")
		if j==1:continue
		if j>1:
			for i in 5:window(pos(a,span*((i+.5)/5.-.5),1.,.05),1.7,1.3,2,.9)
	var a := frame_at(f,w,d,0)
	doors(pos(a,-3.85,.14,.04),1.,2.15,1,shutter,2.,2.06)
	for x: float in [-1.45,3.9]:
		part(a,Vector3(x,.82,.02),1.75,1.55,.1,shutter,"sov_folded")
		part(a,Vector3(x,2.34,.06),1.85,.2,.2,shutter,"enamel")
	part(a,Vector3(1.8,.14,.02),1.4,2.3,.1,shutter,"sov_folded")
	part(a,Vector3(1.8,2.4,.06),1.5,.18,.2,shutter,"enamel")
	flight(pos(a,1.35,0,0),2.1,.75,1,.14,TAUPE,false)
	part(a,Vector3(-2.75,1.45,.03),.36,.5,.02,IVORY,"enamel")
	part(a,Vector3(2.75,1.6,.03),.34,.36,.02,Color("3f7dc4"),"enamel")
	part(a,Vector3(-5.,1.2,.03),.6,1.2,.02,Color("e3b63a"),"enamel")
	# Hipped skirt, its courses drawn by low battens.
	roof(pos(f,0,0,0,PI*.5),d,w,high,1.55,tile,true,stone,.62)
	for k in 4:
		var q := .1+k*.2
		part(a,Vector3(0,high+1.55*q-.01,.62-(w*.5+.62)*q),w+1.24-(w+1.24)*.864*q,.05,.07,tile.lightened(.1),"metal")
	var board := pos(a,-3.75,high+.55,.35)
	part(board,Vector3.ZERO,2.75,1.,.1,Color("e8bd24"),"enamel")
	part(board,Vector3(0,-.03,-.02),2.85,1.06,.06,Color("a8322c"),"enamel")
	letters("КАЛИНКА",pos(board,-.2,.55,.07),2.1,.4,Color("c22f2a"),.03)
	part(board,Vector3(0,.12,.06),1.9,.13,.02,Color("4b7f3a"))
	letters("Люкс",pos(a,-.4,high+1.05,.1),2.9,.95,Color("c4252b"),.1)
	for x: float in [-1.6,.8]:rod(a*Vector3(x,high+.4,0.),a*Vector3(x,high+1.4,.05),.025,SMOKE,"steel",5)
	# Empty frame of a former sign and an aerial.
	var tan_ := Color("b9a88a")
	for y: float in [1.75,2.05]:rod(a*Vector3(1.3,high+y,-1.4),a*Vector3(5.2,high+y,-1.4),.035,tan_,"steel",5)
	for x: float in [1.3,3.2,5.2]:rod(a*Vector3(x,high+.4,-1.4),a*Vector3(x,high+2.05,-1.4),.035,tan_,"steel",5)
	rod(a*Vector3(4.9,high+.4,-1.5),a*Vector3(4.9,high+3.1,-1.5),.02,SMOKE,"steel",5)
	for y: float in [2.3,2.6,2.9]:rod(a*Vector3(4.6,high+y,-1.5),a*Vector3(5.2,high+y,-1.5),.009,SMOKE,"steel",4)
	# Dark kiosk against the right corner.
	var hut := pos(a,7.05,0,-1.)
	var brown := Color("3a3330")
	rect(hut,2.9,2.6)
	part(hut,Vector3(0,-.5,0),2.9,2.95,2.6,brown,"sov_folded")
	part(hut,Vector3(0,2.45,.1),3.1,.12,2.9,Color("5a4c46"),"metal")
	part(hut,Vector3(-.6,.1,1.32),.95,2.05,.05,brown.lightened(.08),"sov_folded")
	part(hut,Vector3(.75,.9,1.33),.75,1.15,.02,IVORY,"enamel")
	ball(hut*Vector3(.75,1.72,1.35),Vector3(.2,.2,.02),Color("c4353a"),"enamel",12)

func _kr_windows(b: Dictionary) -> void:
	# Window workshop: tall yellow hall and a glazed lean-to with a falling
	# edge in front of it, then an open porch with the stairs.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var yellow := Color("d3b45c")
	var wine := Color(b.roof)
	var lean := 2.1
	var high := 7.6
	var hall := pos(f,0,0,-lean*.5)
	rect(hall,w,d-lean)
	for j in 4:
		var a := frame_at(hall,w,d-lean,j)
		var span := w if j<2 else d-lean
		watertable(a,span,.3,Color("67564f"))
		plane(a,-span*.5,span*.5,.28,high,yellow,"sov_folded")
	roof(hall,w,d-lean,high,1.25,wine,false,yellow,.55)
	var a := frame_at(hall,w,d-lean,0)
	part(a,Vector3(0,high-.22,.52),w+1.1,.3,.12,wine,"metal")
	for x: float in [2.7,9.2]:window(pos(a,x,5.1,.05),1.3,1.3,2)
	part(a,Vector3(5.9,4.7,.06),3.6,1.9,.06,Color("c9c7bb"),"enamel")
	for k in 9:
		var q := pos(a,4.5+k%5*.7,5.+(k/5)*.85,.1)
		part(q,Vector3.ZERO,.5,.6,.01,Color("8d9088"),"enamel")
		part(q,Vector3(0,.05,.008),.4,.5,.01,Color("dfe0d8"),"enamel")
	# Lean-to: distance along the front and height of the falling edge.
	var g := frame_at(f,w,d,0)
	var x0 := -w*.5
	var edge := [[0.,7.45],[3.6,7.],[6.8,5.95],[9.4,5.05],[11.8,4.25]]
	var sill := 4.
	var closed := pos(f,x0+5.9,0,d*.5-lean*.5)
	rect(closed,11.8,lean)
	plane(g,x0,x0+9.6,-.6,sill,yellow,"sov_folded")
	plane(g,x0+9.6,x0+11.8,-.6,3.55,yellow,"sov_folded")
	var glaze := func(x: float) -> float:
		for i in edge.size()-1:
			if x<=edge[i+1][0]:return lerpf(edge[i][1],edge[i+1][1],inverse_lerp(edge[i][0],edge[i+1][0],x))
		return 4.25
	for i in 12:
		var l := i*.983
		var r := (i+1)*.983
		var low := sill if l<9.5 else 3.55
		var p := g*Vector3(x0+l,low,0)
		var q := g*Vector3(x0+r,low,0)
		var u := g*Vector3(x0+r,glaze.call(r),0)
		var v := g*Vector3(x0+l,glaze.call(l),0)
		t.quad("ks_smoke",p,q,u,v,Color("c9cdc4"),Rect2(0,0,1,1))
		rod(p,v,.03,MILK,"steel",5)
		if v.y-p.y>1.9:rod(p+U*1.6,q+U*1.6,.02,MILK,"steel",4,-1,false)
		var back := g.basis.z*lean
		t.quad("metal",v,u,u-back+U*.45,v-back+U*.45,wine,Rect2(0,0,1,2))
		rod(v,u,.09,wine,"enamel",6)
	var side := pos(f,x0,0,d*.5-lean*.5,-PI*.5)
	plane(side,-lean*.5,lean*.5,-.6,sill,yellow,"sov_folded")
	t.quad("ks_smoke",side*Vector3(-lean*.5,sill,0),side*Vector3(lean*.5,sill,0),side*Vector3(lean*.5,7.45,0),side*Vector3(-lean*.5,7.9,0),Color("c9cdc4"),Rect2(0,0,2,1))
	for x: float in [-lean*.5,0.,lean*.5]:rod(side*Vector3(x,sill,0),side*Vector3(x,7.45,0),.03,MILK,"steel",5)
	var cheek := pos(f,x0+11.8,0,d*.5-lean*.5,PI*.5)
	plane(cheek,-lean*.5,lean*.5,-.6,4.3,yellow,"sov_folded")
	var poster := pos(g,x0+2.85,2.05,.03)
	part(poster,Vector3.ZERO,1.65,1.95,.02,Color("efe6dd"),"enamel")
	letters("Окна \"ФЭСТ\"",pos(poster,0,1.72,.02),1.45,.24,Color("b3262d"),.008)
	part(poster,Vector3(-.42,.85,.015),.6,.62,.01,Color("a9b3ba"))
	for k in 3:
		part(poster,Vector3(.35,1.38-.17*k,.015),.62,.07,.01,Color("b3565a"))
		part(poster,Vector3(-.35,.56-.21*k,.015),.75,.11,.01,Color("55504c"))
	# Open porch: burgundy brow, a stair up to the first floor.
	var mid := x0+15.75
	for k in 2:
		var v := [g*Vector3(x0+11.8,3.75,.5),g*Vector3(x0+19.7,3.2,.5),g*Vector3(x0+19.7,4.,-lean),g*Vector3(x0+11.8,4.55,-lean)]
		if k==0:t.quad("metal",v[0],v[1],v[2],v[3],wine,Rect2(0,0,8,3))
		else:t.quad("metal",v[1],v[0],v[3],v[2],wine.darkened(.4),Rect2(0,0,8,3))
	rod(g*Vector3(x0+11.8,3.75,.5),g*Vector3(x0+19.7,3.2,.5),.08,wine,"enamel",6)
	rod(g*Vector3(mid,-.5,.3),g*Vector3(mid,3.45,.3),.05,wine,"steel",6)
	part(a,Vector3(mid,.1,.05),7.7,3.3,.05,yellow.darkened(.35),"sov_folded")
	doors(pos(a,mid-2.4,.1,.1),1.1,2.2,1,MILK,.6,2.05)
	part(a,Vector3(mid-.2,-.1,.75),1.4,.95,.7,Color("d6d4cc"),"enamel")
	for k in 9:part(a,Vector3(mid+1.1+k*.27,.15+k*.26,.75),.3,.05,1.,wine,"steel")
	for z: float in [.25,1.25]:
		rod(a*Vector3(mid+.95,.1,z),a*Vector3(mid+3.4,2.4,z),.045,wine,"steel",5)
		rod(a*Vector3(mid+.95,1.05,z),a*Vector3(mid+3.4,3.3,z),.03,wine,"steel",5)
	rect(pos(a,mid+2.3,0,.8),2.8,1.2)
	# Narrow bay by the end with its own brow and a stove pipe.
	var bay := pos(f,x0+21.2,0,d*.5-lean*.5)
	rect(bay,3.,lean)
	for j in [0,2,3]:
		var e := frame_at(bay,3.,lean,j)
		var span := 3. if j==0 else lean
		plane(e,-span*.5,span*.5,-.6,3.2,yellow,"sov_folded")
		plane(e,-span*.5,span*.5,3.2,4.1,Color("a7aaa0"),"metal")
	part(bay,Vector3(0,4.1,.2),3.5,.12,lean+.9,wine,"metal")
	rod(bay*Vector3(-.4,4.1,.2),bay*Vector3(-.4,6.2,.2),.09,SMOKE,"steel",8)
	ball(bay*Vector3(-.4,6.25,.2),Vector3(.17,.06,.17),SMOKE,"steel",8)
