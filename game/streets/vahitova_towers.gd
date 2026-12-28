extends "res://game/streets/vahitova_row.gd"
## Staggered apartment blocks in the courtyards, the supermarket tower
## and the school. Sides with uninterrupted glazing use full-height bays.

func _sh_corner_house(b: Dictionary) -> void:
	var tall: bool = b.ks=="sh53b"
	var base := .818 if tall else .804
	var fh := 2.98 if tall else FLAT_H
	var count := int(b.lv)
	var top := base+fh*count
	var p := outline(b)
	var f := block_frame(b)
	var brick := Color("deb099") if tall else Color("c4b391")
	var foundation := Color("975347") if tall else Color("825643")
	t.block(p)
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var w: float = face[1]
		var mid := f.affine_inverse()*g.origin
		var normal := f.basis.inverse()*g.basis.z
		var side := _sh_side(normal)
		var upper := (mid.x<0. and normal.x<-.92 and absf(mid.z)<9.) if tall else (
				absf(mid.x)>14.9 and absf(mid.z)<2. and absf(normal.x)>.92)
		var slots := []
		if tall and side==2 and mid.x< -6. and w>16.:
			slots.append([.42-mid.z,2.88,"door"])
			slots.append([w*.5-2.143,4.04,"brown"])
		elif tall and side==3 and w>22.:
			slots.append([-w*.5+1.661,3.18,"brown"])
			for u: float in [-10.63,-3.22,5.51,11.616]:
				slots.append([u,3.911,"white"])
		elif tall and side==0:
			slots.append([w*.5-1.742,3.291,"brown"])
		elif not tall and upper:
			slots.append([.0,2.841,"door"])
		elif not tall and w>14.73 and side<2:
			for u: float in [-1.,1.]:slots.append([u*(w*.5-2.246),4.193,"blue"])
		var bays := _slot_plan(w,slots,3.119 if tall else 3.061)
		watertable(g,w,base,foundation)
		for i in bays.size():
			var cell: Array=bays[i]
			var l: float=cell[0]
			var r: float=cell[1]
			var x: float=cell[2]
			var kind: String=cell[3]
			if kind=="door":
				if tall:
					var house := pos(g,x,0,1.827)
					rect(house,4.152,3.544)
					part(house,Vector3(0,-.483,0),4.152,3.556,3.544,foundation,"brickw")
					roof(house,4.175,3.622,3.028,1.138,Color("855a4e"),true,brick,.226)
					entry(pos(house,0,0,1.841),2.1,PEWTER,2,.891,SLATE,false)
					for s: float in [-1.,1.]:
						window(pos(house,2.079*s,1.022,0,PI*.5*s),1.376,1.382,2)
				else:t.blocks.stairwell(pos(g,x,0,.068),false)
			for j in count:
				var y := base+j*fh
				var tint := brick if j>1 or not tall else Color("c28272")
				var m := "ks_precast" if tall else "brickw"
				if kind in ["white","brown","blue"] and j>0:
					plane(g,l,r,y,y+fh,tint,m)
					var col := MILK if kind=="white" else (Color("68443d") if kind=="brown" else INDIGO)
					balcony(pos(g,x,y+.043,.015),r-l-.064,col,"closed",j==count-1,.983,fh)
				elif (kind=="door" and j==0) or kind=="blank" or w<5.72 or (side==0 and tall):
					plane(g,l,r,y,y+fh,tint,m)
				else:
					var width := minf(1.476,r-l-.443)
					opening(g,l,r,y,y+fh,x,y+(.107 if kind=="door" else .737),width,1.492,tint,m)
			if i%6==2:grating(g,x,.482)
		if side==0 and w>12.:
			porch_marker(g,"ШАШИНА",b.number,-w*.5+.87,2.673,.129)
		part(g,Vector3(0,top-.036,.022),w+.08,.462,.119,brick,"plaster")
		part(g,Vector3(0,top+.371,.068),w+.17,.128,.239,PEWTER,"metal")
		if w>11.62:downpipe(g,w*.5-.122,top+.351)
	flat_cap(p,b.y+top+.201,Color(b.roof))
	if tall:
		part(f,Vector3(-1.73,top+.122,-3.71),8.396,2.673,5.426,brick,"plaster")
		part(f,Vector3(-1.73,top+2.661,-3.71),8.728,.197,5.759,PEWTER,"metal")
		# Low enclosed lobby below the brown corner stack. Its two windows
		# face the fenced parking strip visible in the winter street view.
		var annex := pos(f,7.011,0,17.625)
		rect(annex,4.557,3.456)
		part(annex,Vector3(0,-.55,0),4.557,3.296,3.456,Color("99594c"),"brickw")
		part(annex,Vector3(0,-.338,0),4.606,.682,3.521,Color("885044"),"stone")
		roof(annex,4.567,3.456,2.793,1.016,Color("a3a29d"),true,brick,.369)
		for s: float in [-1.,1.]:
			window(pos(annex,s*1.014,.88,1.779),.952,1.359,2,.627,IVORY)
		window(pos(annex,-2.335,.88,-.14,-PI*.5),.979,1.359,2,.627,IVORY)
		if not t.yards.has(str(int(b.id))):barrier(f,-5.24,13.07,21.32,"barrier")
	else:
		for s: int in [-1,1]:
			add_part("ventilator",pos(f,s*11.23,top+.215,s*8.96))

func _sh_supermarket(a: Transform3D,w: float) -> void:
	# Projection, glazed ends and a full return stair visible in the
	# shop photograph. The horizontal gas service bends up the left pier.
	var frame := pos(a,0,0,2.277)
	var scarlet := Color("b93139")
	var green := Color("409656")
	var width := w+1.538
	rect(frame,width,4.48)
	part(frame,Vector3(0,-1.147,0),width,5.961,4.48,Color("e1e2d9"),"cassette")
	part(frame,Vector3(0,-1.342,0),width+.082,2.284,4.629,Color("936a5f"),"stone")
	for j in [0,2,3]:
		var g := frame_at(frame,width,4.48,j)
		var span := width if j==0 else 4.48
		part(g,Vector3(0,4.175,.179),span+.41,.842,.468,scarlet,"enamel")
		if j==0:
			for x: float in [-13.94,-10.65,-7.41,-4.18,5.46,8.52,11.58,14.61]:
				window(pos(g,x,1.361,.113),2.414,2.126,3,1.561,MILK,.621)
			var gate := pos(g,1.045,0,.147)
			entry(gate,4.944,green,6,1.874,SLATE,true,-10.05,true,3.69)
			part(gate,Vector3(0,3.573,.918),5.133,.819,2.149,green,"cassette")
			part(gate,Vector3(0,3.817,1.932),5.682,.759,.359,green,"enamel")
			inscription(pos(g,-6.422,4.611,.51),"Пятёрочка",7.449,.518,MILK)
			var logo := pos(g,-10.874,4.662,.517)
			ball(logo.origin,Vector3(.581,.581,.112),MILK,"enamel",12)
			ball(logo*Vector3(0,0,.104),Vector3(.521,.521,.063),scarlet,"enamel",12)
			letters("5",pos(logo,0,.025,.184),.696,.773,MILK,.036)
			ball(logo*Vector3(.316,.512,.113),Vector3(.224,.119,.089),green,"enamel",7)
			porch_marker(g,"ШАШИНА","68",-span*.5+.81,3.262,.217)
		else:
			window(pos(g,.12,1.45,.101),2.081,1.89,2,1.296,MILK,.216)
	part(frame,Vector3(0,4.788,0),width+.626,.22,4.811,PEWTER,"metal")
	var a0 := a*Vector3(-w*.5-.25,4.32,.531)
	var a1 := a*Vector3(-w*.5-.25,7.398,.531)
	var a2 := a*Vector3(-w*.5+4.048,7.398,.531)
	pipe([a0,a1,a2],.067,GAS,"metal",7)

func _sh_tower(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	var base := 4.994
	var fh := 3.074
	var top := base+8.*fh
	var cream := Color("d8d0bc")
	var lime := Color("afc966")
	var slate := Color("8c939a")
	t.block(p)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var half := width*.5
		watertable(g,width,.775,Color("916657"))
		plane(g,-half,half,.77,base,cream,"ks_precast")
		if j==1:
			entry(pos(g,-1.1,0,.116),3.774,Color("7d7871"),5,1.947,SLATE)
			porch_marker(g,"ШАШИНА","68",2.653,2.76)
		if j!=0:
			for x: float in [-.37,-.23,.23,.37]:
				window(pos(g,width*x,1.24,.099),1.81,2.441,3,1.81)
		var rows := []
		if j<2:
			for s: float in [-1.,1.]:
				rows.append([s*7.84,7.311,"gallery" if j==0 else "rooms"])
				rows.append([s*2.841,2.321,"lime"])
			if j==1:rows.append([-.17,2.559,"lift"])
		else:
			rows.append([.81,8.693,"panel"])
		var bays := _slot_plan(width,rows,2.941)
		for slot: Array in bays:
			var l: float=slot[0]
			var r: float=slot[1]
			var x: float=slot[2]
			var tag: String=slot[3]
			for i in 8:
				var y := base+i*fh
				var mat := "ks_precast"
				var c := cream if j>1 else slate
				if tag=="gallery":
					plane(g,l,r,y,y+fh,c,mat)
					for s: float in [-1.,1.]:
						balcony(pos(g,x+s*1.813,y+.026,.018),3.603,MILK,"closed",i==7,.926,fh)
				elif tag=="rooms":
					for s: float in [-1.,1.]:
						var u := x+s*1.817
						opening(g,u-1.829,u+1.829,y,y+fh,u,y+.723,1.617,1.492,cream,mat)
				elif tag=="panel" or tag=="blank":
					plane(g,l,r,y,y+fh,lime if tag=="panel" else c,mat)
				else:
					var seal := lime if tag=="lime" else (cream if tag=="room" and j==0 else c)
					var ww := minf(1.53,r-l-.412)
					opening(g,l,r,y,y+fh,x,y+(.18 if tag=="lift" else .728),ww,1.537,seal,mat)
			for edge: float in [l,r]:
				if tag in ["lime","gallery","panel"]:
					part(g,Vector3(edge,base,.063),.063,top-base,.139,Color("777f86"),"metal")
		cornice(g,width,top,cream,false)
		part(g,Vector3(0,top-.016,.011),width+.312,.522,.208,Color("959799"),"ks_precast")
		part(g,Vector3(0,top+.49,.033),width+.43,.127,.352,COPING,"metal")
	flat_cap(p,b.y+top+.242,Color(b.roof))
	part(f,Vector3(-1.132,top+.183,-2.36),8.97,2.831,6.426,cream,"ks_precast")
	part(f,Vector3(-1.132,top+2.942,-2.36),9.38,.223,6.84,slate,"metal")
	for x: float in [-10.23,9.89]:add_part("ventilator",pos(f,x,top+.214,-2.481))
	_sh_supermarket(frame_at(f,w,d,0),w)

func _sh_school(b: Dictionary) -> void:
	var p := outline(b)
	var f := block_frame(b)
	var base := .647
	var fh := 3.343
	var top := base+fh*3.
	var amber := Color("bd744f")
	var white := Color("e4dece")
	var stone := Color("66544b")
	t.block(p)
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var w: float = face[1]
		var normal := f.basis.inverse()*g.basis.z
		var central := normal.z>.93 and w>92.
		var mid := f.affine_inverse()*g.origin
		var layout := []
		if central:
			layout.append([-2.17-mid.x,13.663,"door"])
			layout.append([-21.58-mid.x,2.966,"service"])
		var n := 3
		var height := base+fh*n
		watertable(g,w,base,stone)
		var bays := _slot_plan(w,layout,3.575)
		for index in bays.size():
			var cell: Array=bays[index]
			var l: float=cell[0]
			var r: float=cell[1]
			var x: float=cell[2]
			var tag: String=cell[3]
			if tag=="service":entry(pos(g,x,0,.057),2.483,PEWTER,2,1.421,SLATE)
			var count := 4 if tag=="door" else 1
			for i in count:
				var left := lerpf(l,r,float(i)/count)
				var right := lerpf(l,r,float(i+1)/count)
				var u := (left+right)*.5
				var window_width := minf(2.664,right-left-.566)
				var colour := white if (index%9==0 and not central) else amber
				for floor_id in n:
					var y := base+floor_id*fh
					if (tag in ["service","door"] and floor_id==0) or window_width<.89:
						plane(g,left,right,y,y+fh,white)
						continue
					if floor_id>0:colour=white if index%7!=2 else amber
					opening(g,left,right,y,y+fh,u,y+.643,window_width,2.134,colour,"plaster",3)
					part(g,Vector3(u,y+.451,.031),window_width+.351,.181,.177,white)
				if index%3==0:
					part(g,Vector3(left,base,.064),.312,height-base,.211,white)
		for j in n:
			part(g,Vector3(0,base+fh*j+.083,.084),w+.171,.304,.167,white)
		cornice(g,w,height,white,false)
		part(g,Vector3(0,height-.032,.028),w+.122,.478,.197,white)
		part(g,Vector3(0,height+.378,.033),w+.249,.126,.305,PEWTER,"metal")
		if w>11.4:
			for s: float in [-1.,1.]:downpipe(g,s*(w*.5-.182),height+.421)
	flat_cap(p,b.y+top+.191,Color(b.roof))
	var porch := pos(f,-2.17,.0,31.277)
	rect(pos(porch,0,0,-2.258),13.619,4.646)
	part(porch,Vector3(0,-.331,-2.28),13.541,3.719,4.611,white,"sov_folded")
	for s: int in [-1,1]:
		window(pos(porch,s*3.764,1.071,.086),4.21,1.923,5,1.379,IVORY,.506)
		var wall := pos(porch,s*6.802,0,-2.31,PI*.5*s)
		window(pos(wall,0,.929,.052),3.861,2.104,4,1.523,IVORY,.698)
		var board := pos(porch,s*4.371,2.181,.244)
		part(board,Vector3.ZERO,1.111,.723,.112,BURGUNDY,"enamel")
		for i in 4:
			part(board,Vector3(0,.176+i*.109,.073),.91-.081*(i%2),.027,.023,CREAM,"enamel")
	pediment(pos(porch,0,3.281,.071),14.127,1.598,4.984,white,PEWTER)
	part(porch,Vector3(0,3.255,.124),14.131,.114,.211,SLATE,"metal")
	flight(pos(porch,0,0,.086),4.463,.753,1,.144,CONCRETE,true)
	doors(pos(porch,0,.141,.171),2.843,2.772,4,IVORY,.733,2.141)
	shop_strip(pos(porch,0,3.454,.21),3.669,.308,"ДОБРО ПОЖАЛОВАТЬ",LEAF,IVORY)
	shop_strip(pos(porch,0,3.146,.21),3.674,.311,"ХУШ КИЛӘСЕЗ",BRICK_RED,IVORY)
	inscription(pos(porch,0,4.076,.233),"ШКОЛА № 8",2.57,.352,Color("82423e"))
	porch_marker(porch,"ШАШИНА","55",-5.931,2.423,.291)
	for x: float in [-5.746,5.746]:
		var pier := ground_frame(porch,x,.443)
		part(pier,Vector3.ZERO,.219,3.267,.22,IVORY,"metal")
		rect(pier,.227,.227)
	for u: float in [-41.6,-22.41,-5.57,16.,38.08]:
		add_part("ventilator",pos(f,u,top+.128,17.742))
	# Keep both paved pedestrian routes open.
	barrier(f,-54.78,-5.23,42.84,"iron")
	barrier(f,1.02,54.64,42.84,"iron")
	for u: float in [-5.07,.931]:
		var gate := ground_frame(f,u,42.83)
		part(gate,Vector3(0,-.182,0),.146,1.913,.164,GRAPHITE,"steel")
		rect(gate,.164,.174)
	for u: float in [-47.21,-39.62,-25.83,-18.54,16.51,20.18,30.77,39.16,46.84]:
		plant(f,u,34.71,.957,.754)

func _sh_kiosk(b: Dictionary) -> void:
	# The whole rectangular outline includes the covered forecourt. The
	# service window faces Shashina. The entrance faces north, under the eave.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var shade := 4.307
	var span := w-shade
	var hall := pos(f,-shade*.5,0,0.)
	var a := frame_at(hall,span,d,0)
	var end := frame_at(hall,span,d,3)
	var blue := Color("255ba1")
	var band := Color("7a9dad")
	var ink := Color("202633")
	var honey := Color("ddc393")
	var edge := w*.5-.155
	rect(hall,span,d)
	part(hall,Vector3(0,-.328,0),span,3.407,d,honey,"plaster")
	part(hall,Vector3(0,-.36,0),span+.046,.615,d+.046,band,"stone")
	part(hall,Vector3(0,.847,0),span+.049,.672,d+.049,band,"plaster")
	window(pos(a,.708,1.083,.062),3.619,1.382,4,.769,FRAME,.331)
	for u in [-1.132,2.553]:
		part(a,Vector3(u,.636,.187),.061,.403,.108,SLATE,"metal")
	part(a,Vector3(.699,.997,.195),3.799,.081,.528,MILK,"metal")
	porch_marker(a,"ШАШИНА","40А",3.273,1.623,.157)
	ac(pos(frame_at(hall,span,d,1),-2.6,2.017,.178))
	# Three blue risers, one metal-framed door and two narrow windows.
	var g := pos(end,-.069,.055,.035)
	part(g,Vector3(0,.38,.012),1.537,2.194,.058,blue,"plaster")
	doors(pos(g,.018,.382,.071),1.094,2.153,1,IVORY,.654,1.899)
	for sign_: float in [-1.,1.]:
		window(pos(g,sign_*2.227,.987,.049),1.059,1.409,2,.542,ink,.546)
	flight(g,2.046,.637,3,.127,CONCRETE,false)
	for i in 3:
		part(g,Vector3(0,i*.127,.637+(3-i)*.328+.022),2.048,.095,.023,blue,"enamel")
	var plaque := pos(g,-.852,1.528,.116)
	part(plaque,Vector3.ZERO,.431,.615,.023,Color("2a2a29"))
	letters("ПивЧё",pos(plaque,0,.523,.017),.368,.083,Color("efdc42"),.008)
	letters("РЕЖИМ РАБОТЫ",pos(plaque,0,.391,.019),.317,.036,IVORY,.005)
	letters("ЭШ ВАКЫТЫ",pos(plaque,0,.334,.019),.26,.035,IVORY,.005)
	letters("10–23",pos(plaque,0,.19,.021),.31,.102,Color("efdc42"),.007)
	entry_light(g,0,2.933,.619)
	var landing := pos(end,0,.0,shade*.5)
	part(landing,Vector3(0,-.433,0),d+.09,.488,shade,Color("b1a591"),"stone")
	t.add_deck(landing,d+.087,shade,f.origin.y+.055)
	# The long blue metal apron only folds round the first half of each end.
	var half := w*.5+.227
	var z := d*.5+.356
	part(f,Vector3(0,3.046,.018),half*2.,.145,z*2.,MILK,"metal")
	part(f,Vector3(0,3.183,-.61),half*2.,.195,(z-.615)*2.,RIDGE,"sov_folded")
	for i in 15:
		part(f,Vector3(w*.5-shade*.5,3.028,-3.15+.45*i),shade+.215,.029,.018,Color("b8b7b2"),"metal")
	var p := f*Vector3(-half,3.045,z)
	var q := f*Vector3(half,3.045,z)
	var r := f*Vector3(half-.681,4.441,z-.798)
	var s := f*Vector3(-half+.681,4.441,z-.798)
	t.quad("sov_folded",p,q,r,s,blue,Rect2(0,0,half*2.,1.614))
	rod(p,q,.038,blue,"enamel",7)
	rod(r,s,.048,blue,"enamel",7)
	for sign_: float in [-1.,1.]:
		var j := f*Vector3(sign_*half,3.045,.077)
		var k := f*Vector3(sign_*(half-.681),4.441,.296)
		var top := r if sign_>0. else s
		var bottom := q if sign_>0. else p
		if sign_>0.:t.quad("sov_folded",bottom,j,k,top,blue,Rect2(0,0,z,1.616))
		else:t.quad("sov_folded",j,bottom,top,k,blue,Rect2(0,0,z,1.616))
		rod(bottom,top,.048,blue,"enamel",7)
		rod(k,top,.048,blue,"enamel",7)
		rod(j,k,.036,blue,"enamel",7)
	part(f,Vector3(0,3.291,1.397),2.*half-1.339,1.134,2.194,PEWTER,"metal")
	# Four slim posts support the roof over an unobstructed path from
	# the tree strip to the door. A short wind screen shields the back.
	for u in [w*.5-shade+.217,edge]:
		for v in [-d*.5+.092,d*.5-.137]:
			var post := pos(f,u,.0,v)
			rect(post,.094,.094)
			part(post,Vector3(0,-.062,0),.087,3.137,.087,ink,"steel")
			part(post,Vector3(0,.054,0),.157,.102,.157,ink,"steel")
	var barrier_ := pos(f,edge,0,-d*.5+1.001,PI*.5)
	part(barrier_,Vector3(0,.691,0),1.817,1.227,.074,Color("455875"),"enamel")
	for y in [.65,1.888]:
		part(barrier_,Vector3(0,y,0),1.918,.072,.089,ink,"metal")
	part(barrier_,Vector3(-.886,-.061,0),.083,3.137,.094,ink,"steel")
	rect(barrier_,1.911,.091)

func _sh_substation(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	part(f,Vector3(0,-1.156,0),w,4.773,d,Color("ccbaa3"),"brickw")
	part(f,Vector3(0,-1.28,0),w+.121,1.901,d+.143,Color("625751"),"stone")
	part(f,Vector3(0,3.562,0),w+.291,.242,d+.323,Color("817973"),"metal")
	for j in 2:
		var g := frame_at(f,w,d,j)
		for u: float in [-3.23,.0,3.23]:
			var face := pos(g,u,.042,.125)
			if j==1:
				part(face,Vector3.ZERO,2.612,2.837,.178,Color("695d51"),"sov_folded")
				part(face,Vector3(0,.062,.131),.048,2.593,.074,SLATE,"metal")
				part(face,Vector3(.581,1.421,.11),.451,.317,.053,Color("d2b955"),"enamel")
			else:
				for k in 6:
					part(face,Vector3(0,2.003+.105*k,0),.933,.073,.131,SLATE,"steel")
		downpipe(g,w*.5-.157,3.622)
	barrier(f,-7.41,7.36,8.36,"iron")

# The long footprint opposite the lobby of 53B is a row of individual
# garages. The light masonry, paired doors and stepped copings face NW.
func _sh_garages(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	if t.restoring:return
	var widths := [3.51,3.98,3.73,3.41,3.86,3.37,3.54,3.51,3.67,3.51,3.59,3.77,3.76,3.66]
	var shades := ["434941","45494a","5c4039","3c4145","657279","394039","48545c",
			"514741","2b353d","424d4d","565653","414647","32383c","394044"]
	var masonry := ["c3bfb1","c2c2b9","ac9676","d9d5c6","cbc4b7","cecbbe","cdcfc3",
			"c6ab87","c2b8a2","d5d3c8","cfcbba","cdb78a","dadbd2","d6d5ca"]
	var heights := [2.78,2.77,2.893,2.64,2.687,2.82,2.878,2.83,2.61,2.662,2.736,2.745,2.826,3.188]
	var total := 0.
	for value: float in widths:total+=value
	var next := -w*.5
	var last_y := f.origin.y
	for i in widths.size():
		var length_: float = widths[i]*w/total
		var u := next+length_*.5
		next+=length_
		var g := ground_frame(f,u,d*.5)
		# Keep a short threshold on the downhill side of each change in level.
		var y := snappedf(g.origin.y,.058)
		g.origin.y = y if i==0 else clampf(y,last_y-.274,last_y+.274)
		last_y=g.origin.y
		var colour := Color(masonry[i])
		var panel := Color(shades[i])
		var finish := "brickw" if i in [0,2,7,8,11] else "plaster"
		var top: float=heights[i]
		var opening_h := minf(2.55,top-.435)
		var opening_w := length_*(.745 if i%3 else .695)
		var jamb := (length_-opening_w)*.5
		# Recess the two leaves behind the piers and lintel. The hardware
		# is on the outside of the frame with a narrow triangular drip edge.
		part(g,Vector3(0,-1.2,-(d+.267)*.5),length_-.003,top+1.179,d-.267,colour,finish)
		part(g,Vector3(0,-.69,-.156),length_-.005,.777,.322,Color("85837a"),"stone")
		part(g,Vector3(0,opening_h,-.114),length_-.005,top-opening_h,.302,colour,finish)
		part(g,Vector3(0,.049,-.165),opening_w+.043,opening_h+.028,.225,Color("232729"),"metal")
		for side: float in [-1.,1.]:
			var x := side*(length_-jamb)*.5
			part(g,Vector3(x,-.352,-.121),jamb-.002,opening_h+.35,.311,colour,finish)
			part(g,Vector3(x,-.539,-.115),jamb-.002,.693,.334,colour.darkened(.29),"stone")
			var leaf := panel.lightened(.042 if side<0. else .0)
			part(g,Vector3(side*opening_w*.247,.077,-.046),opening_w*.481,opening_h-.105,.055,leaf,"metal")
			for h: float in [.29,opening_h-.46]:
				part(g,Vector3(side*(opening_w*.5-.027),h,.017),.051,.174,.059,SLATE,"steel")
			if i in [2,3,7,10]:
				part(g,Vector3(side*.631,opening_h*.588,-.013),opening_w*.432,.041,.035,leaf.darkened(.16),"metal")
		part(g,Vector3(0,1.035,-.004),.248,.092,.057,GRAPHITE,"steel")
		part(g,Vector3(-.06,.969,.051),.073,.089,.056,Color("74746f"),"metal")
		part(g,Vector3(0,opening_h+.017,.058),opening_w+.073,.081,.167,colour.darkened(.275),"stone")
		part(g,Vector3(0,top-.031,-d*.5),length_-.002,.119,d+.255,colour.darkened(.16),"stone")
		part(g,Vector3(0,top+.085,-d*.5),length_+.01,.048,d+.321,Color("505457"),"metal")
		part(g,Vector3(0,top+.056,.154),length_+.01,.116,.044,PEWTER,"metal")
		if i%3==1:
			part(g,Vector3(opening_w*.328,opening_h+.208,.05),.264,.114,.046,Color("454b48"),"metal")
			for j in 3:
				part(g,Vector3(opening_w*.328,opening_h+.211+.038*j,.074),.272,.017,.041,ALU,"metal")
		if i in [2,5,10]:
			var vent := pos(g,.514,top+.124,-d*.678)
			part(vent,Vector3.ZERO,.219,.418,.228,SLATE,"metal")
			part(vent,Vector3(0,.412,0),.34,.066,.329,PEWTER,"metal")
