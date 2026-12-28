extends "res://game/streets/sovetskaya_shops.gd"
## Sunken shopfronts, restored gables, stepped towers and civic buildings.

# Wall, accent, projecting bay centre, pediment rise, visible balcony.
const GABLES := {
	"l18":["d8c795","c8a878",5.831,3.825,0.],
	"l20":["e2ded1","d1bda5",0.,0.,0.],
	"l32a":["d5c7ae","bd9d79",0.,0.,0.],
	"l44":["e3a98a","edc3a3",5.326,3.226,0.],
	"l56":["bdc69b","ccd4ac",-11.88,2.947,5.47],
	"l81":["dfa186","e8b89d",-8.747,2.624,8.231],
	"l87":["d1c3ad","ba9f86",-1.334,2.144,0.],
	"l93":["e0b696","cf8971",8.416,2.579,0.],
}

func _oriel(f: Transform3D,center: float,base: float,fh: float,high: float,wall: Color) -> void:
	var a := pos(f,center,base+fh+.092,.021)
	var q := pos(a,0,0,.587)
	part(q,Vector3(0,-.183,0),3.603,fh+.178,1.173,wall)
	part(q,Vector3(0,-.231,0),3.742,.142,1.313,IVORY)
	for side: int in [-1,1]:
		var edge := pos(a,1.548*side,.0,.707,side*.664)
		part(edge,Vector3(0,0,.1),1.144,fh-.127,.286,wall)
		window(pos(edge,0,.733,.261),.709,1.538,1,1.137)
	window(pos(a,0,.687,1.215),1.76,1.691,2,1.293)
	roof(pos(f,center,0,.658),3.881,1.404,high-.376,.66,Color("696566"))

func _gable_house(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var poly := outline(b)
	var spec: Array = GABLES[key]
	var wall := Color(spec[0])
	var c := Color(spec[1])
	var metal := Color(b.roof)
	var base := 1.142 if key=="l81" else .589
	var fh := 3.037 if key=="l18" else 2.946
	var high := base+2*fh+.388
	t.block(poly)
	var right := key=="l18"
	for edge in elevations(poly,b.y):
		var a: Transform3D = edge[0]
		var w: float = edge[1]
		var m := .5*w
		var c0 := f.affine_inverse()*a.origin
		var direct := a.basis.z.dot(f.basis.z)
		var side := a.basis.z.dot(f.basis.x)
		var front: bool = side<-.938 and w>24. if right else direct>.931 and w>b.ks_frame[2]*.74
		var returned := direct>.93 and right and w>22.
		watertable(a,w,base,Color("555c66") if right else Color("8d7564"))
		plane(a,-m,m,high-.397,high,wall)
		cornice(a,w,high,IVORY,false)
		var count := maxi(1,roundi(w/3.815))
		var span := w/count
		if w<2.77:
			plane(a,-m,m,base,high-.38,wall)
			continue
		var focus: float = spec[2]
		var balcony_x: float = spec[4]
		var upstairs := spec[3] as float
		var has_bay: bool = front and upstairs>.01
		for i in count:
			var u := span*(i+.5)-m
			var door := false
			if direct<-.924:
				for x: float in b.ks_doors:
					if absf(x-(c0.x-u))<span*.5+.48:door=true
			if front and key=="l20" and absf(u-7.7)<2.13:door=true
			if front and key=="l44" and absf(u-7.4)<2.:door=true
			if front and key in ["l32a","l87"] and i==(count>>1):door=true
			if returned and absf(u+4.37)<1.956:door=true
			if right and direct<-.92 and w>21. and absf(u)<1.872:door=true
			for j in 2:
				var y := base+j*fh
				var tint := c if front and i%3==0 else wall
				if (j==0 and (door or (front and right))) or (has_bay and j==1 and absf(u-focus)<2.69):
					plane(a,u-.5*span,u+.5*span,y,y+fh,tint)
					continue
				var ww := minf(1.575 if not right else 1.782,span-.568)
				opening(a,u-.5*span,u+.5*span,y,y+fh,u,y+.733,ww,1.628,tint,"plaster",1)
				if j==1 and i%3==0:
					part(a,Vector3(u,y-.074,.056),ww+.327,.824,.119,c)
			if i%2==0 and not door:grating(a,u,base-.312,.654,.213)
		if front:
			if has_bay:
				pediment(pos(a,focus,high-.212,.496),11.428,upstairs,7.44,c if key!="l18" else wall,metal)
				_oriel(a,focus,base,fh,high,wall)
				var eye := a*Vector3(focus,high+upstairs*.356,.538)
				if key in ["l44","l56","l81","l93"]:
					rod(eye,eye+a.basis.z*.051,.369,Color("5c413a"),"enamel",16)
					ring(eye+a.basis.z*.072,a.basis.z,.371,.038,IVORY,"stone",15,5)
				else:
					vent(pos(a,focus,high+.914,.568),1.099,.423)
			if balcony_x!=0.:
				balcony(pos(a,balcony_x,base+fh+.018,.014),4.019,
						Color("2d6e53") if key=="l56" else IVORY,"closed",true,1.052,fh)
			match key:
				"l18":
					_storefront(a,-11.89,7.799,"Мир",Color("3c3537"),base,fh)
					_storefront(a,-2.841,8.987,"KINGSTORE",Color("342f30"),base,fh)
					_storefront(a,11.42,8.853,"",Color("523b34"),base,fh)
					barrier(a,-m,-7.2,5.131,"xbar_black")
					barrier(a,.57,m,5.163,"xbar")
				"l20":
					entry(pos(a,7.7,0,.1),2.203,Color("963d35"),2,1.071,Color("7e4032"),false,0.,false,1.274)
					barrier(a,-m,5.62,5.416,"xbar_black")
					barrier(a,9.78,m,5.416,"xbar_black")
					for x in [-8.19,-.49,6.43]:
						pediment(pos(a,x,high+.127,-1.815),2.655,1.183,4.32,CREAM,metal)
						part(a,Vector3(x,high+.136,-1.743),1.344,.717,.149,GRAPHITE,"enamel")
				"l44":
					entry(pos(a,7.4,0,.051),2.6,COFFEE,3,1.265)
					shop_strip(pos(a,7.1,3.114,.206),4.4,.56,"УНИВЕРСАМ",Color("353736"),IVORY)
					part(a,Vector3(11.4,3.114,.12),3.7,.5,.14,Color("2d68ae"),"enamel")
					barrier(a,-m,5.4,2.9,"xbar")
					barrier(a,9.6,m,2.9,"xbar")
				"l81":
					entry(pos(a,-11.6,0,.05),1.7,Color("7f8a80"),4,1.1,IVORY,false)
				"l32a","l87":
					entry(a,2.819,metal,3,1.286)
			var number := key.substr(1).replace("a","А")
			porch_marker(a,"ЛЕНИНГРАДСКАЯ",number,-m+1.053,base+2.277)
		if returned:
			entry(pos(a,-4.37,0,.101),2.891,COFFEE,2,1.164)
			shop_strip(pos(a,-4.317,2.977,.185),7.423,.556,"ЖАР-СВЕЖАР",Color("a74632"),IVORY)
			porch_marker(a,"КУЙБЫШЕВА","32",m-1.189,2.675)
			barrier(a,-m,-6.47,5.354,"xbar")
			barrier(a,-2.262,m,5.319,"xbar")
		if direct<-.925:
			for u: float in b.ks_doors:
				var x := c0.x-u
				if absf(x)<m-1.146:
					t.blocks.stairwell(pos(a,x,0,.057),true)
		if w>11.4:downpipe(a,m-.318,high)
	if b.poly.is_empty():
		roof(f,b.ks_frame[2],b.ks_frame[3],high,2.371,metal,true,wall,.416)
	else:
		t.poly_hip(poly,b.y+high,metal,b.rect)
	var stack := f*Vector3(1.924,high+.912,4.31)
	if Geometry2D.is_point_in_polygon(Town.v2(stack),poly):add_part("flue",Transform3D(f.basis,stack))

func _towers(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var poly := outline(b)
	var wall := Color("ded9ca") if key!="l23" else Color("cec9bd")
	if key=="l21":wall=Color("d3bf9c")
	var c := Color("3c69a6") if key in ["l27","l27b"] else Color("aaa492")
	var h := .81+9.*FLAT_H+.716
	t.block(poly)
	var targets := []
	if key=="l23":
		targets = [Vector2(-14.53,-13.26),Vector2(12.2,-4.18)]
	elif key=="l21":
		targets = [Vector2(-3.2,-10.24),Vector2(14.,-3.5)]
	elif key=="l25a":
		targets = [Vector2(-7.,5.04),Vector2(19.2,12.38)]
	else:
		targets = [Vector2(b.ks_doors[0],-b.ks_frame[3]*.5)]
	var locations := []
	for e in elevations(poly,b.y):
		var face: Transform3D = e[0]
		var w: float = e[1]
		var m := w*.5
		var front := absf(face.basis.z.dot(f.basis.z))>.931
		var broad := front and w>14.911
		var count := maxi(1,roundi(w/3.27))
		var span := w/count
		panel_width = span
		watertable(face,w,.814,Color("81756b"))
		plane(face,-m,m,h-.728,h,wall,"ks_precast")
		part(face,Vector3(0,h-.136,.123),w+.242,.173,.238,COPING,"enamel")
		if w<5.4:
			plane(face,-m,m,.81,h-.724,wall,"ks_precast")
			continue
		var door := 300.
		for uv: Vector2 in targets:
			var p := face.affine_inverse()*(f*Vector3(uv.x,0,uv.y))
			if absf(p.z)<.88 and absf(p.x)<m-1.23:
				door=p.x
				locations.append(pos(face,p.x,h,-4.254))
				t.blocks.stairwell(pos(face,p.x,0,.129),false)
		for j in count:
			var x := span*(j+.5)-m
			var porch := absf(x-door)<span*.5+.613
			var strip := broad and j in [1,2,count-2] and not porch
			var blind := not front and (j==0 or key=="l21")
			for i in 9:
				var y := .81+i*FLAT_H
				if strip or blind or (porch and i==0):
					plane(face,x-span*.5,x+span*.5,y,y+FLAT_H,wall,"ks_precast")
					if strip:
						var shade := c if (i+j)%7 else CEMENT
						var style := "closed" if (i+j)%3 else "aluminium"
						balcony(pos(face,x,y,.032),span-.014,shade,style,i==8,.537)
					elif blind and key=="l23" and i>1 and i<8:
						plane(face,x-span*.421,x+span*.421,y,y+FLAT_H,Color("ae7857"),"ks_precast",.017)
				else:
					opening(face,x-span*.5,x+span*.5,y,y+FLAT_H,x,y+(.163 if porch else .816),1.371 if j%2==0 else 1.542,1.465,wall,"ks_precast")
			if j%3==0 and not porch:grating(face,x,.42)
			if j%6==4:add_cooler(face,x+.707,6.38)
		if key=="l21" and not front:
			# Meander laid in red brick over the blank ends.
			for box: Array in [[-3.,3.,23.6,24.5],[-3.,-2.1,21.2,23.6],[-3.,1.2,20.3,21.2],[2.1,3.,20.9,23.6],[-.9,0.,18.2,20.3],[0.,3.,18.2,19.1],
					[-2.4,2.4,15.4,16.3],[-2.4,-1.5,11.9,15.4],[1.5,2.4,11.9,15.4],[-2.4,-.7,11.,11.9],[.7,2.4,11.,11.9],
					[-3.,3.,8.6,9.5],[2.1,3.,6.2,8.6],[-1.2,3.,5.3,6.2],[-3.,-2.1,3.2,7.4],[-3.,1.2,3.2,4.1]]:
				var k := minf(1.,(m-.7)/3.)
				plane(face,box[0]*k,box[1]*k,box[2],box[3],Color("a8644a"),"brickw",.02)
		if broad:
			downpipe(face,-m+.227,h)
			if door<200.:porch_marker(face,"ЛЕНИНГРАДСКАЯ",key.substr(1).replace("a","А").replace("b",""),door+1.671,2.762)
	flat_cap(poly,b.y+h,PEWTER)
	for q: Transform3D in locations:
		part(q,Vector3.ZERO,5.63,2.263,4.482,wall,"ks_precast")
		part(q,Vector3(0,2.189,0),5.882,.188,4.746,COPING,"enamel")
		add_part("ventilator",pos(q,1.51,2.331,0))

func _terracotta(b: Dictionary) -> void:
	# The folded red end of 19 looks quite different from the five
	# glazed horizontal bands on its long return towards the pond.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var h := 16.091
	var red := Color("b36048")
	var column := Color("cead86")
	rect(f,w,d)
	part(f,Vector3(0,-.723,0),w,h+.723,d,red,"brickw")
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var m := width*.5
		watertable(a,width,.551,Color("80554a"))
		for i in 4:
			var x := width*(float(i)/3.-.5)
			part(a,Vector3(x,.529,.099),.461,h-.466,.188,column,"brickw")
		if j<2:
			for level in 5:
				_ribbon_glass(pos(a,-.087,1.029+level*2.868,.219),width-.782,1.642,1.337,PEWTER,.072)
			if j==1:t.blocks.stairwell(pos(a,5.59,0,.386),false)
		else:
			for i in 5:
				sill_shadow(pos(a,-m*.698,1.06+2.861*i,.033),1.21,1.631)
			part(a,Vector3(1.931,5.389,.127),6.771,3.011,.231,Color("aeac62"),"cassette")
		for y in [3.047,13.946,h-.529]:
			part(a,Vector3(0,y,.126),width+.216,.423,.177,column,"brickw")
		part(a,Vector3(0,h-.061,.171),width+.369,.142,.394,PEWTER,"metal")
	var a := frame_at(f,w,d,0)
	porch_marker(a,"ЛЕНИНГРАДСКАЯ","19",-w*.5+1.034,3.261,.315)
	barrier(f,-w*.5-2.67,w*.5+5.881,d*.5+10.194,"xbar_black")
	for x in [-4.6,.641,6.59]:plant(f,x,d*.5+4.427,1.533,1.066)

func _terrace_red(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var home_: bool = b.ks=="l21a"
	var high := 12.893 if home_ else 10.376
	var col := Color("a5523d") if b.ks=="l21a" else Color("bc6d53")
	var tile := Color(b.roof)
	rect(f,w,d)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var count := maxi(2,roundi(width/3.741))
		var span := width/count
		var lv := 4 if home_ else 3
		var fh := (high-.896)/lv
		watertable(a,width,.896,Color("7e594f"))
		for i in count:
			var u := span*(i+.5)-width*.5
			for level in lv:
				var low := .896+fh*level
				var blank := (not home_ and j==0 and absf(u)<4.1) or (home_ and j==1 and level==0 and absf(u-2.2)<2.119)
				var tint := TAN if i%3==1 else col
				if blank:plane(a,u-span*.5,u+span*.5,low,low+fh,tint,"brickw")
				else:opening(a,u-span*.5,u+span*.5,low,low+fh,u,low+.75,1.55,1.65,tint,"brickw")
		part(a,Vector3(0,high-.2,.091),width+.216,.21,.217,IVORY)
		if j==1 and home_:t.blocks.stairwell(pos(a,2.22,0,.086),false)
		if j==0:
			if home_:porch_marker(a,"ЛЕНИНГРАДСКАЯ","21А",-width*.5+1.21,3.443)
			else:
				cobalt_pane(pos(a,0,2.778,.156),4.199,high-2.771,4,ALU)
				entry(a,5.784,BLUE,3,1.73,IVORY,true,-3.23)
				pediment(pos(a,0,high-.014,.463),7.511,2.71,6.881,IVORY,tile)
	if home_:
		mansard(f,w,d,high,2.961,tile)
		for s: float in [-1.,1.]:
			for x in [-8.14,-3.,3.,8.14]:
				dormer(pos(f,x,0,s*(d*.5-.274),0 if s>0. else PI),high+.487,1.45,1.626,tile)
		barrier(f,-w*.5,w*.5,d*.5+4.831,"xbar_black")
		# West end: gable over a tall blue pane, glazed porch below.
		var e := frame_at(f,w,d,3)
		pediment(pos(e,0,high-.25,.45),6.6,3.4,5.,col,tile)
		cobalt_pane(pos(e,0,4.1,.12),2.7,high-4.2,3,ALU)
		part(e,Vector3(0,-.4,1.3),5.4,.8,2.6,Color("8a8279"),"stone")
		rect(pos(e,0,0,1.3),5.4,2.6)
		window(pos(e,0,.4,2.6),5.3,2.4,6,1.9,IVORY,.1)
		for s: float in [-1.,1.]:window(pos(e,2.68*s,.4,1.3,PI*.5*s),2.5,2.4,3,1.9,IVORY,.1)
		part(e,Vector3(0,2.8,1.4),6.,.5,3.1,Color("a8352c"),"enamel")
	else:roof(f,w,d,high,2.31,tile,false,col)

func _school(b: Dictionary) -> void:
	var school: bool = b.ks=="l40"
	var f := block_frame(b)
	var poly := outline(b)
	var levels := int(b.lv)
	var base := .869
	var fh := 3.362
	var top := base+levels*fh+.391
	var color := Color("e6c6b7") if school else Color("c2ad92")
	var stone := Color("81695e")
	var tint := Color("5f8b96")
	t.block(poly)
	for e in elevations(poly,b.y):
		var face: Transform3D = e[0]
		var w: float = e[1]
		var z := (f.affine_inverse()*face.origin).z
		var forward := face.basis.z.dot(f.basis.z)
		var center := forward>.954 and (absf(z-6.3)<1. if school else absf(z-4.4)<1.1)
		var n := maxi(1,roundi(w/(4.81 if school else 5.943)))
		var span := w/n
		# The gymnasium wings to the north have blind ends under a metal mansard.
		var spot := f.affine_inverse()*face.origin
		var gym := school and forward<-.95 and absf(spot.x)>26. and spot.z<-24.
		watertable(face,w,2. if gym else base,Color("8d8172") if gym else stone,"brickw")
		plane(face,-w*.5,w*.5,base,top,color,"plaster" if school else "brickw")
		if gym:
			part(face,Vector3(0,8.1,.12),w+.5,top-7.9,.3,Color("8f979b"),"metal")
			window(pos(face,0,8.9,.3),1.1,1.2,1,.0,GRAPHITE,.1)
			for x: float in [-1.7,1.7]:add_cooler(face,x,4.2)
			continue
		part(face,Vector3(0,top-.182,.127),w+.354,.211,.292,IVORY)
		if w<3.2:continue
		for j in levels:
			var y := base+j*fh
			for i in n:
				var u := span*(i+.5)-w*.5
				if center and j==0 and absf(u)<4.384:continue
				if school and forward<-.965 and w<15. and i==0:continue
				if school and center:
					part(face,Vector3(u,y,.057),span-.52,fh-.138,.123,Color("eae8db"),"plaster")
				var a := pos(face,u,y+.733,.14 if school and center else .021)
				_ribbon_glass(a,span-(1.031 if school else .694),1.892 if school else 1.916,.839,IVORY,.118,1.467)
				part(a,Vector3(0,-.067,.073),span-.624,.084,.331,IVORY,"enamel")
		if w>9.6:downpipe(face,-w*.5+.256,top)
		if center:
			if school:
				flight(face,10.837,2.046,5,.157,Color("968077"),true)
				doors(pos(face,0,.785,.132),5.769,2.559,4,IVORY,.461,2.16)
				awning(face,11.741,2.179,3.376,tint,true,true,.327)
				shop_strip(pos(face,0,3.277,2.168),10.875,.611,"СРЕДНЯЯ ШКОЛА № 6",tint,IVORY)
				for s: float in [-1.,1.]:
					part(face,Vector3(s*4.771,.728,.191),2.697,2.641,.418,Color("b67b64"),"brickw")
					grating(face,s*4.76,.369)
			else:
				entry(face,4.264,Color("335c88"),3,1.68,IVORY,true,-3.814,true)
				shop_strip(pos(face,0,3.021,1.917),4.715,.43,"ДЕТСКИЙ САД № 12",BLUE,IVORY)
	flat_cap(poly,b.y+top,PEWTER)
	for uv in [Vector2(-16.,.3),Vector2(.6,-.9),Vector2(12.,.2)]:
		add_part("ventilator",pos(f,uv.x,top,uv.y))
	var gate := 48.16 if school else 25.71
	var side_length := 45.7 if school else 39.5
	for s: float in [-1.,1.]:
		barrier(f,minf(3.43*s,side_length*s),maxf(3.43*s,side_length*s),gate,"iron")
		var post := ground_frame(f,s*3.436,gate)
		part(post,Vector3(0,-.231,0),.267,2.071,.271,GRAPHITE,"enamel")
		part(post,Vector3(0,1.833,0),.317,.126,.316,PEWTER,"steel")
		var a := pos(f,s*side_length,0,gate,s*PI*.5)
		barrier(a,-37. if s<0. else .03,-.03 if s<0. else 37.,0.,"iron")
	if school:
		barrier(f,-38.,-31.,-35.4,"iron")
		barrier(f,-28.4,38.,-35.4,"iron")
	if not school:
		var gazebo := ground_frame(f,-26.35,15.913)
		part(gazebo,Vector3(0,-.3,0),7.471,.493,4.464,TAUPE,"stone")
		t.add_deck(gazebo,7.471,4.464,gazebo.origin.y+.193)
		part(gazebo,Vector3(0,.176,-2.116),7.32,2.363,.143,Color("355d94"),"sov_folded")
		for x in [-3.519,.0,3.519]:
			var p := gazebo*Vector3(x,.173,2.114)
			rod(p,p+U*2.452,.064,BLUE,"enamel",8)
			obstacle(p,.105,7)
		roof(gazebo,7.351,4.281,2.548,.798,BLUE,true,MILK,.244)

func _red_court(b: Dictionary) -> void:
	# Two long red-brick wings return onto the rear slab. Striped concrete
	# balcony panels and thin brick piers are visible above the bus stop.
	var poly := outline(b)
	var f := block_frame(b)
	var c := Color("b76b53")
	var high := 15.938
	var base := .91
	t.block(poly)
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var w: float = e[1]
		var mid := f.affine_inverse()*a.origin
		var dot_ := a.basis.z.dot(f.basis.z)
		var side := a.basis.z.dot(f.basis.x)
		var end := dot_>.94 and mid.z>31.
		var recess := (dot_>.92 and mid.z<0.) or (absf(side)>.95 and absf(mid.x)<36.)
		watertable(a,w,base,Color("894d40"),"brickw")
		plane(a,-w*.5,w*.5,base,high,c,"brickw")
		part(a,Vector3(0,high-.146,.091),w+.238,.154,.193,COPING,"metal")
		if end:
			for j in 5:
				var y := base+j*FLAT_H
				for s: float in [-1.,1.]:
					var span := w*.5-.613
					var x := s*w*.239
					_ribbon_glass(pos(a,x,y+1.062,.129),span,1.547,1.126,ALU,.092)
					part(a,Vector3(x,y+.017,.207),span+.084,1.046,.241,Color("d4c6b2"),"stone")
					for i in 12:
						var u := x+span*((i+.5)/12.-.5)
						part(a,Vector3(u,y+.12,.331),.083,.772,.104,Color("c2b9a7"),"stone")
			part(a,Vector3(0,.867,.347),.433,high-.922,.241,c,"brickw")
			continue
		var n := maxi(1,roundi(w/3.298))
		var span := w/n
		for i in n:
			var x := span*(i+.5)-w*.5
			var stair := recess and i%7==3
			if stair:t.blocks.stairwell(pos(a,x,0,.051),false)
			if not recess and i%6 in [2,3]:continue
			for j in 5:
				var y := base+j*FLAT_H
				if stair and j==0:continue
				if recess and i%7 in [0,1]:
					balcony(pos(a,x,y,.011),span-.057,CEMENT,"aluminium",j==4,.684)
				else:
					sill_shadow(pos(a,x,y+(.071 if stair else .765),.023),1.62,1.502)
			if i%2==0 and not stair:grating(a,x,.433)
		if recess:gas_pipe(a,w,base+1.897,-1)
		downpipe(a,-w*.5+.283,high)
	flat_cap(poly,b.y+high,PEWTER)
	for s: float in [-1.,1.]:
		for z in [-22.38,-5.95,8.48,24.49]:
			add_part("ventilator",pos(f,s*41.533,high,z))

func _transneft(b: Dictionary) -> void:
	# Sloping blue entrance tower between two curved light-brick wings.
	# Panorama from 54.59634 52.44529 and the aerial picture.
	var f := block_frame(b)
	var poly := outline(b)
	var blue := Color("365891")
	var deep_blue := Color("28447c")
	var wall := Color("d9bc89")
	var band := Color("9d774c")
	var top := 12.9
	t.block(poly)
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var width: float = e[1]
		var local := f.affine_inverse()*a.origin
		var end := absf(local.x)>25.
		var front := a.basis.z.dot(f.basis.z)>.366 and not end
		watertable(a,width,.7 if end else 1.212,blue,"cassette")
		plane(a,-width*.5,width*.5,.69 if end else 1.211,top,wall,"brickw")
		for y: float in [9.35,11.3] if front or end else [1.223,11.3]:
			part(a,Vector3(0,y,.041),width+.135,.114,.135,band,"brickw")
		part(a,Vector3(0,top-.153,.084),width+.231,.165,.197,blue,"enamel")
		if front and absf(local.x-1.5)<6.:continue
		if width>10.:downpipe(a,-width*.5+.251,top)
		if end and local.x>0.:
			_transneft_end(a,width,blue,band,top)
			continue
		var n := maxi(1,roundi(width/(1.9 if front else 3.651)))
		var span := width/n
		for i in n:
			var u := span*(i+.5)-width*.5
			if front:
				# Tall blue ribbons through three floors.
				if i%2:cobalt_pane(pos(a,u,1.5,.05),span*.62,6.9,1,blue)
				else:part(a,Vector3(u,1.3,.05),span*.3,7.4,.12,blue,"cassette")
				continue
			if end and i%2==0:continue
			for j in 4:
				var face := pos(a,u,1.75+j*2.8,.031)
				window(face,1.881,1.604,2,1.194,blue,.254)
				if j in [1,2]:part(face,Vector3(0,-.268,.091),2.13,.263,.173,blue,"enamel")
	flat_cap(poly,b.y+top,PEWTER)
	# Blue block through the whole depth, its front rising to the north.
	var tower := pos(f,1.5,0,6.3)
	rect(pos(tower,0,0,-8.),8.,16.)
	part(tower,Vector3(0,-.643,-8.),8.,13.95,16.,blue,"cassette")
	var lo := 13.3
	var hi := 18.3
	var v := [tower*Vector3(-4,lo,0),tower*Vector3(4,lo,0),tower*Vector3(-4,hi,0),
			tower*Vector3(-4,lo,-9),tower*Vector3(4,lo,-9),tower*Vector3(-4,hi,-9)]
	t.quad("cassette",v[0],v[1],v[2],v[2],blue,Rect2(0,0,8,5))
	t.quad("cassette",v[4],v[3],v[5],v[5],blue,Rect2(0,0,8,5))
	t.quad("cassette",v[3],v[0],v[2],v[5],blue,Rect2(0,0,9,5))
	t.quad("metal",v[1],v[4],v[5],v[2],blue,Rect2(0,0,9,9.4))
	rod(v[2],v[1],.12,deep_blue,"enamel",7)
	var slope := func(x: float) -> float: return lerpf(hi,lo,(x+4.)/8.)-.25
	t.quad("brickw",tower*Vector3(-4,4.6,.07),tower*Vector3(-.9,4.6,.07),
			tower*Vector3(-.9,slope.call(-.9),.07),tower*Vector3(-4,slope.call(-4.),.07),wall,Rect2(0,0,3.1,12))
	t.quad("ks_cobalt",tower*Vector3(-3.7,1.7,.12),tower*Vector3(-1.9,1.7,.12),
			tower*Vector3(-1.9,slope.call(-1.9)-1.6,.12),tower*Vector3(-3.7,slope.call(-3.7)-1.3,.12),IVORY,Rect2(0,0,2,5))
	for x: float in [-3.7,-2.8,-1.9]:
		rod(tower*Vector3(x,1.7,.14),tower*Vector3(x,slope.call(x)-1.5,.14),.045,IVORY,"enamel",6)
	for j in 10:
		rod(tower*Vector3(-3.7,1.7+j*1.3,.14),tower*Vector3(-1.9,1.7+j*1.3,.14),.035,IVORY,"enamel",6)
	part(tower,Vector3(-.55,.2,.2),.42,14.6,.5,deep_blue,"cassette")
	# Leaning fin at the joint with the south wing.
	var g := [tower*Vector3(2.9,0,2.3),tower*Vector3(4.2,0,2.3),tower*Vector3(4.2,12.9,.1),tower*Vector3(2.9,12.9,.1),
			tower*Vector3(2.9,0,0),tower*Vector3(4.2,0,0)]
	t.quad("cassette",g[0],g[1],g[2],g[3],deep_blue,Rect2(0,0,1.3,13))
	t.quad("cassette",g[4],g[0],g[3],g[3],deep_blue,Rect2(0,0,2.3,13))
	t.quad("cassette",g[1],g[5],g[2],g[2],deep_blue,Rect2(0,0,2.3,13))
	rect(pos(tower,3.55,0,1.1),1.3,2.2)
	part(tower,Vector3(2.7,13.2,-6.),1.7,3.4,1.7,blue,"cassette")
	part(tower,Vector3(2.7,16.6,-6.),1.95,.12,1.95,deep_blue,"enamel")
	var door := pos(tower,1.2,0,.03)
	flight(door,3.1,1.7,4,.157,TAUPE)
	doors(pos(door,0,.629,.1),2.6,2.4,2,INDIGO,.317)
	awning(door,3.2,1.9,3.2,blue,false,true,.3)
	shop_strip(pos(door,0,3.55,.2),3.1,.42,"ТРАНСНЕФТЬ",blue,IVORY)
	# Brick posts and forged panels around the court.
	for row: Array in [[[-11.8,1159.1],[-45.5,1121.9]],[[-45.5,1121.9],[-42.1,1117.6]],
			[[-42.1,1112.],[-43.2,1109.],[-40.1,1105.9]],[[-40.1,1105.9],[-13.9,1075.7],[-5.3,1065.3]]]:
		for i in row.size()-1:
			_forged(Vector2(row[i][0],row[i][1]),Vector2(row[i+1][0],row[i+1][1]),wall)
	var bed := t.gy(-31.5,1115.4)
	ring(bed+U*.2,U,2.3,.16,Color("a9a39a"),"stone",24,6)
	for i in 9:
		var at := bed+Basis(U,i*2.4).x*(.25+.2*i)
		foliage.append(Transform3D(Basis(U,i*1.7),at).scaled_local(Vector3(.8,.45,.8)))

func _transneft_end(a: Transform3D,width: float,blue: Color,band: Color,top: float) -> void:
	# Blind south end: lean-to glazing on the left, ladder on the right.
	var m := width*.5
	for y: float in [5.4,7.3]:part(a,Vector3(-m*.68,y,.04),m*.6,.1,.12,band,"brickw")
	part(a,Vector3(-m*.36,.7,.06),.18,top-.8,.3,Color("c9aa78"),"brickw")
	var p := [a*Vector3(-m+1.,6.1,.08),a*Vector3(-m*.05,6.1,.08),a*Vector3(-m*.05,2.5,2.3),a*Vector3(-m+1.,2.5,2.3)]
	t.quad("ks_cobalt",p[3],p[2],p[1],p[0],IVORY,Rect2(0,0,4,2))
	for k in 5:rod(p[0].lerp(p[1],k/4.),p[3].lerp(p[2],k/4.),.055,blue,"enamel",6)
	for e: Array in [[p[0],p[1]],[p[3],p[2]]]:rod(e[0],e[1],.08,blue,"enamel",6)
	for k: int in [0,1]:
		var q: Vector3 = p[3] if k==0 else p[2]
		var o: Vector3 = p[0] if k==0 else p[1]
		var foot := Vector3(o.x,q.y,o.z)
		if k==0:t.quad("cassette",foot,q,o,o,blue,Rect2(0,0,2,3))
		else:t.quad("cassette",q,foot,o,o,blue,Rect2(0,0,2,3))
		rod(q,Vector3(q.x,a.origin.y,q.z),.07,blue,"enamel",7)
	part(a,Vector3((-m+1.-m*.05)*.5,2.42,1.15),m*.95-1.,.1,2.3,blue,"enamel")
	window(pos(a,m*.42,4.6,.04),2.3,1.2,2,.0,blue,.2)
	var x := m-.75
	for s: float in [-.24,.24]:rod(a*Vector3(x+s,1.9,.32),a*Vector3(x+s,top+1.2,.32),.035,GRAPHITE,"steel",6,-1,false)
	for i in 32:rod(a*Vector3(x-.24,2.1+i*.37,.32),a*Vector3(x+.24,2.1+i*.37,.32),.018,GRAPHITE,"steel",5,-1,false)

func _forged(p: Vector2,q: Vector2,wall: Color) -> void:
	var n := maxi(1,roundi(p.distance_to(q)/2.62))
	var iron := Color("6a463d")
	for i in n+1:
		var at := p.lerp(q,float(i)/n)
		var post := Transform3D(Basis(U,-(q-p).angle()),t.gy(at.x,at.y))
		part(post,Vector3(0,-.45,0),.5,2.2,.5,wall,"brickw")
		roof(post,.5,.5,1.76,.2,Color("a5573f"),true,wall,.05)
		ball(post*Vector3(0,2.02,0),Vector3(.07,.07,.07),IVORY,"stone",7)
		if i==n:break
		var next := p.lerp(q,float(i+1)/n)
		var a := t.gy(at.x,at.y)
		var c := t.gy(next.x,next.y)
		t.rail(at,next,minf(a.y,c.y)-.2,maxf(a.y,c.y)+1.7)
		for y: float in [.22,.5,1.22,1.45]:rod(a+U*y,c+U*y,.02,iron,"enamel",5,-1,false)
		for j in range(1,14):
			var foot := a.lerp(c,j/14.)
			rod(foot+U*.12,foot+U*(1.56+.12*sin(j*PI/14.)),.014,iron,"enamel",5,-1,false)
		for j in 3:
			ring(a.lerp(c,(j+1)/4.)+U*.86,(c-a).cross(U).normalized(),.19,.016,iron,"enamel",9,4)

func _gable_villa(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var w: float = e[1]
		var front := a.basis.z.dot(f.basis.z)>.93
		watertable(a,w,.466,Color("9c725e"))
		plane(a,-w*.5,w*.5,.434,6.419,Color("efebdf"),"plaster")
		var n := maxi(1,roundi(w/4.61))
		for i in n:
			var x := w*((i+.5)/n-.5)
			if front and i==n-1:
				part(a,Vector3(x,.078,.147),4.341,2.729,.326,Color("5e4d44"),"sov_folded")
			else:
				for j in 2:window(pos(a,x,1.208+j*2.864,.039),1.439,1.501,2,1.108)
		if front:
			pediment(pos(a,4.786,6.217,.688),6.287,3.19,7.693,IVORY,Color(b.roof))
			var tr := pos(a,4.747,6.273,.746)
			window(tr,2.175,1.816,2)
			awning(pos(a,-2.429,0,0),4.267,1.916,3.343,Color(b.roof),true)
	t.poly_hip(poly,b.y+6.436,Color(b.roof),b.rect)
	var fence := ground_frame(f,0,20.763)
	for s: float in [-1.,1.]:
		_boundary(fence,-8.792 if s<0. else 3.411,-1.661 if s<0. else 8.974,0,1.981,Color("9a3e34"),false,true)

func _mayak() -> void:
	# Small shop at the edge of the pines, panorama from 54.60562 52.46203.
	var f := Transform3D(Basis(U,.1),t.gy(1046.5,85.8))
	var white := Color("e9e9e4")
	var green := Color("1f9c4e")
	rect(f,14.6,5.4)
	part(f,Vector3(0,-.6,0),14.6,3.7,5.4,white,"cassette")
	part(f,Vector3(0,2.72,0),14.8,.52,5.6,green,"enamel")
	part(f,Vector3(0,3.24,0),14.7,.06,5.5,PEWTER,"metal")
	var a := pos(f,0,0,2.7)
	part(a,Vector3(1.5,2.6,.2),1.9,1.15,.35,white,"enamel")
	part(a,Vector3(-4.1,.62,.05),6.1,1.95,.09,Color("2d7f56"),"enamel")
	letters("МАЯК",pos(a,-2.9,1.2,.11),2.7,.75,white,.02)
	flight(pos(a,1.5,0,.03),2.6,1.1,2,.16,TAUPE)
	doors(pos(a,1.5,.32,.08),1.5,2.15,2,FRAME,.3)
	window(pos(a,3.6,.95,.06),1.3,1.4,2,1.)
	var tile := pos(a,5.6,0,.04)
	flight(tile,1.7,1.,3,.15,TAUPE)
	doors(pos(tile,0,.45,.06),1.,2.05,1,PEWTER,.2)

func bespoke(b: Dictionary) -> bool:
	if GABLES.has(b.ks):
		_gable_house(b)
		return true
	match b.ks:
		"l19":_terracotta(b)
		"l21a","l23a":_terrace_red(b)
		"l23","l21","l25a","l27","l27b":
			_towers(b)
			if b.ks=="l21":_mayak()
		"l10c":_gable_villa(b)
		"l35a","l40":_school(b)
		"l46":_red_court(b)
		"l57":_transneft(b)
		_:return false
	return true
