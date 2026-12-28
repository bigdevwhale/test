extends "res://game/streets/vahitova_gubkina_ukk.gd"
## Kindergartens 9 and 14. Separate wings, sun shelters, open entrance
## gates and the towers of Rodnichok are set out from each site's plan.

func _gu_gazebo(f: Transform3D,x: float,z: float,c: Color,reverse := false) -> void:
	var g := ground_frame(f,x,z)
	if reverse:g=pos(g,0,0,0,PI)
	part(g,-U*.376,5.75,.508,3.994,CONCRETE,"stone")
	t.add_deck(g,5.81,4.059,g.origin.y+.136)
	var white := GU_LIGHT
	for s: float in [-1.,1.]:
		for v: float in [-1.792,1.779]:
			var q := pos(g,s*2.7,.0,v)
			part(q,Vector3.ZERO,.121,2.52,.124,white,"enamel")
			obstacle(q.origin,.109,6)
		part(g,Vector3(s*2.697,.13,0),.073,1.142,3.642,c,"sov_folded")
		part(g,Vector3(s*2.697,1.219,0),.131,.09,3.684,white,"enamel")
		t.rail(Town.v2(g*Vector3(s*2.697,0,-1.81)),Town.v2(g*Vector3(s*2.697,0,1.81)))
	part(g,Vector3(0,.13,-1.809),5.45,1.813,.128,c,"sov_folded")
	part(g,Vector3(0,.473,-1.44),5.35,.098,.53,Color("b9864d"),"wood")
	t.rail(Town.v2(g*Vector3(-2.741,0,-1.427)),Town.v2(g*Vector3(2.741,0,-1.427)))
	roof(g,5.78,4.06,2.546,1.278,c,true,white,.194)

func _gu_pchelka(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	const BASE := .594
	const FH := 3.202
	const H := BASE+2.*FH
	var ivory := Color("dad1be")
	var dim := Color("747369")
	t.block(p)
	for row: Array in elevations(p,b.y):
		var g: Transform3D = row[0]
		var w: float = row[1]
		var normal := f.basis.inverse()*g.basis.z
		var m := f.affine_inverse()*g.origin
		var main := normal.z>.92 and absf(m.x)<1.86
		var service := normal.z<-.9 and absf(m.x)<1.86
		var layout := []
		if main or service:layout=[[.0,3.264,"entry"]]
		watertable(g,w,BASE,dim)
		_gu_wall(g,w,BASE,FH,2,ivory,"brickw",layout,3.569,1.969,1.643,3)
		part(g,Vector3(.0,H-.267,.065),w+.18,.318,.266,GU_LIGHT)
		if main:
			entry(pos(g,.08,.0,.08),5.239,GU_SPRUCE,3,2.313,IVORY,true,.0,true)
			_gu_wall_plate(g,-1.698,1.764,INDIGO)
		if service:_sh_low_door(g,0.,GU_IVY)
		if w>11.26:downpipe(g,-w*.5+.231,H)
	_gu_wings(f,[[-11.53,-10.11,14.32,12.79,1.86],[11.37,-10.98,13.71,12.03,1.923],
		[-11.81,11.27,13.04,11.49,1.831],[12.02,9.82,13.41,12.42,1.911],
		[-.318,.186,14.03,11.79,1.691]],H+.048,Color(b.roof))
	var path := [Vector2(2.61,43.53),Vector2(43.63,41.22),Vector2(39.12,-40.51),
		Vector2(-29.21,-36.69),Vector2(-26.56,11.28),Vector2(-44.74,12.3),
		Vector2(-42.88,46.05),Vector2(-2.01,43.863)]
	for i in path.size()-1:_gu_fence(f,path[i],path[i+1],"gu_wire")
	_gu_gate(f,Vector2(.3,43.72),4.39,IVORY)
	for sign_: float in [-1.,1.]:
		var edge := .3+sign_*1.488
		_gu_walk_edge(f,Vector2(edge,11.12),Vector2(edge,48.821),IVORY)
		for j in 17:
			plant(f,.3+sign_*(2.617+wear.randf_range(-.37,.37)),23.7+1.141*j,1.14,.531)
		for j in 10:plant(f,.3+sign_*(4.03+j*1.521),40.43,1.587,.864)
		for j in 17:
			var u := .36+sign_*(1.983+.374*sin(j*1.936))
			var a := ground_frame(f,u,43.72+j*.268).origin
			rod(a-U*.036,a+U*.266,.023,LEAF,"enamel",5,.016,false)
			ball(a+U*.276,Vector3(.084,.092,.084),[VERMILION,GU_GOLD,IVORY][j%3],"plaster",6)
	var signboard := ground_frame(f,-3.186,43.871)
	shop_strip(pos(signboard,0,1.38,.114),1.724,.294,"ПЧЁЛКА",GU_GOLD,GU_IVY)
	_gu_gazebo(f,27.3,5.8,GU_TILE)
	_gu_gazebo(f,29.1,17.7,GU_TILE,true)
	_gu_gazebo(f,-3.1,-28.5,PEWTER)
	_gu_gazebo(f,13.9,-32.6,GU_STONE)

func _gu_roof_tower(f: Transform3D,w: float,colour: Color,centre := false) -> void:
	var r := .5*w
	for side in 4:
		var g := frame_at(f,w,w,side)
		part(g,Vector3(0,.0,0),w+.17,1.796,.167,GU_LIGHT,"plaster")
		for i in 4:
			var p := pos(g,lerpf(-r+.644,r-.644,i/3.),.618,.115)
			window(p,.679,.7,1,.534,GU_STONE)
		part(g,Vector3(0,1.31,.1),w+.313,.35,.119,colour,"brickw")
		part(g,Vector3(0,1.609,.11),w+.42,.172,.181,IVORY)
	var rise := 3.411 if centre else 2.339
	roof(f,w+.22,w+.22,1.801,rise,colour,true,GU_LIGHT,.228)
	var pole_ := f.origin+U*(1.8+rise)
	rod(pole_-U*.16,pole_+U*1.818,.047,GU_STONE,"steel",7,.015)
	ball(pole_+U*.148,Vector3(.098,.173,.098),GU_GOLD,"metal",9)

func _gu_rodnichok(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	t.block(p)
	const BASE := .823
	const FH := 3.431
	const H := BASE+2.*FH
	var c := Color(b.roof)
	var ivory := Color("ede3cd")
	var terracotta := Color("994d37")
	for row: Array in elevations(p,b.y):
		var g: Transform3D = row[0]
		var w: float = row[1]
		var normal := f.basis.inverse()*g.basis.z
		var m := f.affine_inverse()*g.origin
		var centre := normal.z>.95 and absf(m.x)<3.
		var wing := normal.z>.95 and absf(m.x)>12.
		var layout := []
		if centre:
			layout=[[.0,w,"blank"]]
		elif wing:
			var u := 19.2*signf(m.x)-m.x
			layout=[[u,3.756,"entry"]]
		elif normal.z<-.94:
			for u: float in [-19.2,.73,19.2]:layout.append([m.x-u,3.391,"entry"])
		watertable(g,w,BASE,terracotta,"brickw")
		if not centre:
			_gu_wall(g,w,BASE,FH,2,ivory,"plaster",layout,3.193,1.96,1.928,3,"nursery")
			for s: float in [-1.,1.]:
				var u := s*(w*.5-.158)
				part(g,Vector3(u,BASE,.047),.393,H-BASE,.201,GU_LIGHT)
				downpipe(g,u-s*.332,H)
			if wing:
				var u := 19.2*signf(m.x)-m.x
				var tower := pos(g,u,.0,1.061)
				rect(pos(g,u,0,.59),3.617,1.267)
				part(tower,Vector3(0,-.8,-.52),3.64,H+1.71,1.327,GU_LIGHT)
				part(tower,Vector3(0,-.98,.062),3.693,1.821,.298,terracotta,"brickw")
				pediment(pos(tower,0,H+.77,.208),4.22,1.667,3.491,GU_LIGHT,GU_STONE)
				for s: float in [-1.,1.]:
					window(pos(tower,s*.512,4.03,.181),.766,2.03,1,1.268,MILK)
				_sh_vent(tower,0,H+.351,IVORY)
				entry(pos(tower,0,0,.218),2.963,c,5,1.475,GU_STONE,false,.0,false,1.463)
			elif normal.z<-.94:
				for u: float in [-19.2,.73,19.2]:_sh_low_door(g,m.x-u,c)
		else:
			plane(g,-w*.5,w*.5,BASE,H,ivory)
			var entrance := pos(g,0,.0,1.086)
			part(entrance,Vector3(0,.0,-.647),10.624,H+.672,1.427,GU_LIGHT)
			rect(pos(entrance,0,0,-.57),10.59,1.199)
			window(pos(entrance,0,4.68,.112),8.949,2.59,8,1.632,SLATE)
			entry(pos(entrance,0,.0,.192),6.49,c,5,2.728,MILK,true,.0,true,3.1)
			for s: float in [-1.,1.]:
				window(pos(entrance,s*4.299,1.749,.171),1.47,1.657,2,1.179,IVORY)
			_gu_wall_plate(entrance,-2.16,2.03,INDIGO)
			shop_strip(pos(entrance,0,4.02,.198),4.52,.45,"РОДНИЧОК",terracotta,IVORY)
			var last := Vector3.ZERO
			for i in 25:
				var u := -5.85+i*.4875
				var q := entrance*Vector3(u,H+.327+1.211*(1.-pow(u/5.85,2.)),.424)
				if i:
					var v := entrance.basis.z*3.59
					t.quad("metal",q,last,last-v,q-v,c,Rect2(u,0,.53,3.591))
					rod(last,q,.096,terracotta,"metal",8)
					var a := last-U*.393
					var e := q-U*.393
					t.quad("plaster",a,e,q,last,GU_LIGHT,Rect2(u,0,.51,.39))
				last=q
		part(g,Vector3(0,H-.159,.042),w+.138,.274,.251,IVORY)
		part(g,Vector3(0,H-.387,.029),w+.087,.136,.128,terracotta,"brickw")
	_gu_wings(f,[[-20.62,0.,30.41,28.49,3.66],[21.36,0.,28.87,28.56,3.591],
		[.757,-4.24,13.02,20.13,3.249]],H+.086,c)
	for x: float in [-19.2,19.2]:_gu_roof_tower(pos(f,x,H+2.787,.1),4.66,c)
	_gu_roof_tower(pos(f,.713,H+2.651,-1.023),5.085,c,true)
	_gu_fence(f,Vector2(-66.39,29.58),Vector2(-52.67,30.11),"gu_iron",4)
	_gu_fence(f,Vector2(-46.81,30.33),Vector2(-1.51,32.06),"gu_iron",4)
	_gu_fence(f,Vector2(2.89,32.25),Vector2(48.58,34.01),"gu_iron",4)
	_gu_gate(f,Vector2(.692,32.155),4.183,GU_STONE)
	_gu_gate(f,Vector2(-49.72,30.22),5.712,GU_STONE)
	_gu_fence(f,Vector2(48.58,34.01),Vector2(49.98,-61.78),"gu_iron",5)
	_gu_fence(f,Vector2(49.98,-61.78),Vector2(-63.67,-65.21),"gu_iron",5)
	_gu_fence(f,Vector2(-63.67,-65.21),Vector2(-66.39,29.58),"gu_iron",5)
	for x: float in [-24.1,-6.95,15.4,29.5]:
		_gu_gazebo(f,x,-35.94,c,true)
		_gu_gazebo(f,x,-53.4,c)
		for s: float in [-1.,1.]:
			plant(f,x+s*4.37,-35.94,1.251,.764)
			plant(f,x+s*4.37,-53.4,1.251,.754)
	for y in [-35.94,-53.4]:
		for x: float in [-24.1,-6.95,15.4,29.5]:
			var corner := ground_frame(f,x-2.161,y+(5.198 if y< -40 else 6.426))
			for j in 4:
				var g := pos(corner,0,0,0,j*PI*.5)
				var tint := [GU_BLUE,GU_TILE,GU_GOLD,GU_SPRUCE][j] as Color
				part(g,Vector3(0,-.183,1.485),3.02,.417,.093,tint,"enamel")
				part(g,Vector3(0,.196,1.485),3.194,.058,.259,tint,"enamel")
			part(corner,-U*.098,2.924,.193,2.923,Color("ccb580"),"stone")
	for x: float in [-31.,-23.,-10.,10.,23.,31.]:
		plant(f,x,19.34,1.619,.725)
	_gu_walk_edge(f,Vector2(-.936,18.43),Vector2(-.936,32.18),CONCRETE)
	_gu_walk_edge(f,Vector2(2.32,18.43),Vector2(2.32,32.18),CONCRETE)
