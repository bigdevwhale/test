extends "res://game/streets/sovetskaya_homes.gd"
## Vakhitova and Gafiatullina. Long sidewalk elevations, stair locations,
## end galleries and the business frontages are separate schedules.

func start() -> void:
	if not t.mats.has("sov_folded"):
		super.start()
		model_sites.clear()
	else:
		materials(1972)
	for source in [t.d.houses,t.world.city.houses]:
		for original: Dictionary in source:
			if not original.has("vah"):continue
			var b := original.duplicate()
			b.ks = original.vah
			b.ks_frame = original.vah_frame
			b.ks_doors = original.vah_doors
			model_sites[b.ks] = b

const V_WALL := {
	"sh31":["cfb894","865345",.803],
	"sh31a":["c1ab84","795548",.816],
	"sh33":["c8af88","89584a",.802],
	"sh35":["c3af8c","834d3d",.815],
	"sh37":["bb9974","7a5145",.842],
	"sh41":["d3bb99","794033",.823],
	"sh43":["c7b18b","6d3932",.853],
	"sh45":["bfaa8b","744c3c",.847],
	"sh45a":["c8b290","874c3b",.829],
	"sh49":["dfdad1","873a37",.808],
	"sh51":["b69f7c","803d35",.821],
	"sh51a":["b8a585","754d44",.841],
	"sh53":["c8b390","7f3833",.834],
	"sh76":["b6a281","784839",.817],
	"sh76a":["b4a07f","764234",.821],
	"v3":["958468","7c725f",.81],
	"v5":["b9a78a","252c63",.862],
	"v6":["cdbd9a","345489",.874],
	"h7":["aba27f","214480",.827],
	"h9":["cb9272","776053",.842],
	"kr5":["d5cebb","8d8a83",.93],
}
const V_GALLERIES := {
	"sh31":[[-28.52,"GWWW"],[-19.67,"WTAG"],[-12.42,"CBWA"],[-2.15,"WAAL"],
		[5.77,"BCAA"],[13.56,"BCWA"],[20.32,"BWAW"],[28.67,"WBBB"]],
	"sh31a":[[-29.03,"GAC"],[-21.08,"ABC"],[-12.28,"BBG"],[-3.73,"WWA"],
		[4.09,"BGA"],[12.28,"WWB"],[19.87,"WCB"],[27.13,"CCA"]],
	"sh33":[[-28.99,"ABC"],[-21.36,"CWA"],[-11.46,"BGC"],[-3.87,"AAC"],
		[4.97,"WAW"],[11.51,"BBW"],[21.05,"AGB"],[28.37,"CBB"]],
	"sh35":[[-29.12,"GAB"],[-20.62,"ABC"],[-11.95,"AGW"],[-3.27,"WWA"],
		[4.15,"WAB"],[10.97,"CCW"],[20.41,"BGW"],[29.03,"CWB"]],
	"sh37":[[-28.75,"WBC"],[-21.76,"AAG"],[-12.16,"AWB"],[-5.21,"TCA"],
		[2.62,"GWM"],[8.91,"CCB"],[18.05,"AAC"],[26.76,"GWW"]],
	"sh41":[[-30.33,"BBWW"],[-22.37,"CBWB"],[-13.43,"ABWW"],[-6.34,"BBCC"],
		[5.17,"ABGB"],[12.61,"BGAA"],[20.78,"CBBW"],[29.11,"GGAA"]],
	"sh43":[[-29.62,"BBBC"],[-21.56,"BBCC"],[-13.24,"ABBW"],[-5.36,"ACBB"],
		[4.01,"AWCG"],[12.59,"BACB"],[21.21,"WBBC"],[29.3,"BGWC"]],
	"sh45":[[-29.54,"GABW"],[-21.05,"BCAA"],[-13.25,"CBAG"],[-5.46,"BBBC"],
		[4.19,"BBAB"],[11.56,"AAAC"],[21.17,"CWWB"],[29.87,"AWGW"]],
	"sh45a":[[-29.31,"AACB"],[-21.93,"BCAG"],[-13.72,"ACBC"],[-4.28,"ABGC"],
		[4.29,"GAAA"],[12.42,"BBBA"],[20.17,"BBGW"],[29.42,"CBBC"]],
	"sh49":[[-15.04,"WOW"],[-7.26,"OWW"],[1.23,"WOW"],[9.11,"WOB"],[15.21,"WOW"]],
	"sh51":[[-22.29,"WBW"],[-14.28,"MWW"],[-8.23,"AAL"],[-.72,"BBC"],
		[6.39,"BBW"],[13.71,"BBG"],[21.32,"BBC"]],
	"sh51a":[[-30.09,"ABWB"],[-21.58,"BBBA"],[-14.21,"BWAC"],[-5.17,"ABBB"],
		[5.41,"CBWW"],[14.47,"GCBB"],[23.78,"BBWC"],[30.19,"ABWW"]],
	"sh53":[[-29.03,"CWG"],[-21.72,"WLC"],[-13.24,"GAL"],[-5.07,"WAG"],
		[4.28,"ABB"],[11.42,"WBB"],[20.73,"TBC"],[28.14,"AWW"]],
	"sh76":[[-29.27,"WBWC"],[-23.11,"CGAW"],[-15.98,"WWBA"],[1.92,"CBBB"],
		[8.46,"BBGB"],[15.45,"ABAW"],[26.69,"CCBA"]],
	"sh76a":[[-55.52,"WWAB"],[-48.01,"ACCW"],[-40.31,"CGGW"],[-33.83,"GBBW"],
		[-26.08,"ABBB"],[-18.59,"BBBC"],[-10.39,"WWGG"],[-3.67,"BBAC"],
		[4.57,"BCAA"],[11.69,"WAWG"],[19.57,"BBBC"],[26.38,"ABBB"],
		[34.51,"AGBW"],[40.94,"WBCG"],[49.51,"CAAW"],[56.48,"BBCC"]],
	"v3":[[-30.83,"ACBB"],[-21.08,"BCGW"],[-13.22,"WBBB"],[-4.31,"BCAB"],
		[3.27,"BBCW"],[12.22,"AAGB"],[19.35,"BCBW"],[29.1,"ABBA"]],
	"v5":[[-46.2,"BTTW"],[-38.83,"ATBB"],[-29.36,"BTCW"],[-22.15,"GTBB"],
		[-12.71,"BTTG"],[-5.65,"BTBW"],[3.74,"BMTA"],[11.15,"BTBW"],
		[20.34,"CTGB"],[27.82,"BTBA"],[36.72,"ACBB"],[43.53,"WBGA"]],
	"v6":[[-41.48,"BBBW"],[-33.83,"GAWW"],[-24.5,"BBWC"],[-17.01,"BBGW"],
		[-7.85,"BBAW"],[-.66,"BCBW"],[8.75,"WWBB"],[15.51,"CBWB"],
		[24.98,"BABB"],[32.04,"BBBB"],[41.35,"BCBB"]],
	"h7":[[-43.62,"BBBA"],[-36.9,"CWBA"],[-27.03,"PPBB"],[-20.84,"CCBB"],
		[-13.6,"ACBW"],[-3.4,"WCCB"],[5.1,"AABB"],[12.16,"WWGG"],
		[21.73,"BBAB"],[28.42,"CBBA"]],
	"h9":[[-14.7,"WBBA"],[-7.6,"ABBB"],[14.3,"CAGB"],[21.53,"BBCC"],[29.35,"WBGB"]],
	"kr5":[[-54.2,"RACR"],[-41.1,"ARRA"],[-27.,"RRAR"],[-13.4,"ARAR"],[.9,"RARA"],
		[15.1,"RRAA"],[28.9,"ARRR"],[42.7,"RAAR"],[54.6,"ARAR"]],
}
# Stacks of balconies on the street side of Krasnokamskaya 5, between the
# stairs. Those at -31, -23, -2.9, 4.7 and 15.6 are on the panoramas.
const V_STREET := {"kr5":[[-53.1,"RARR"],[-41.1,"RRAR"],[-31.,"ARRR"],[-23.2,"RRRA"],
	[-2.9,"RRAR"],[4.7,"RRRR"],[15.6,"ARRR"],[25.2,"RARR"],[32.5,"RRRA"],[42.9,"ARRR"],[53.,"RRAR"]]}

func _v_free(key: String,x: float) -> bool:
	match key:
		"sh31","sh37":return true
		"sh41":return absf(x)<3.42
		"sh43":return x< -27.37
		"sh76":return absf(x+28.1)<4.69 or absf(x+6.6)<6.31
		"h7":return x>-.32 and x<36.6
		"h9":return (x>.8 and x<17.7) or absf(x-26.1)<3.05
		"v5":return x>37.53
	return false

func _v_gallery(f: Transform3D,width: float,script_: String,level: int,count: int,deep := false) -> void:
	var code := script_[mini(script_.length()-1,maxi(level-1,0))]
	var colour: Color = SCREEN.get(code,PEWTER)
	if deep:
		# Vakhitova 5: navy siding, bottle green sheets and beige panels.
		if code=="B":colour = Color("2b3088")
		elif code=="T":colour = Color("1f5a42")
		elif code=="M":colour = Color("b3a272")
	if code=="R":colour = Color("470f19")
	elif code=="P":colour = Color("b9cbb8")
	var style := "closed" if code in ["B","T","W","R","P"] else ("aluminium" if code in ["A","C"] else "vinyl")
	balcony(f,width,colour,style,level==count-1,.974,FLAT_H)

func _v_face(b: Dictionary,f: Transform3D,w: float,front: bool) -> void:
	var key: String = b.ks
	var n := int(b.lv)
	var base: float = V_WALL[key][2]
	var top := base+FLAT_H*n
	var axes := []
	if front:
		for q: Array in V_GALLERIES[key]:
			axes.append([q[0],3.39,q[1]])
	else:
		for x: float in b.ks_doors:
			axes.append([-x,2.876,"door"])
		for q: Array in V_STREET.get(key,[]):axes.append([q[0],3.39,q[1]])
		for i in range(1,b.ks_doors.size()):
			if V_STREET.has(key):break
			var x: float = -(b.ks_doors[i]+b.ks_doors[i-1])*.5
			axes.append([x,3.39,"BBCW" if i%2 else "ACGB"])
	var slots := _slot_plan(w,axes,2.955)
	for i in slots.size():
		var bay: Array = slots[i]
		var l: float = bay[0]
		var r: float = bay[1]
		var x: float = bay[2]
		var tag: String = bay[3]
		var door := tag=="door"
		var shop := front and _v_free(key,x)
		if door:
			if key=="kr5":_v_brown_door(pos(f,x,0,.059))
			else:t.blocks.stairwell(pos(f,x,0,.059),false)
		elif not shop and i%3==1:
			grating(f,x,base-.393)
		var width := minf(1.48 if i%3 else 1.979,2.*minf(r-x,x-l)-.38)
		for j in n:
			var y := base+j*FLAT_H
			var c := Color(V_WALL[key][0])
			var mat := "brickw"
			if key=="sh49":
				mat="plaster"
			elif key=="sh51a" and j>1 and i%3==0:
				c=Color("bc8468")
			elif key=="sh76" and j==0:
				c=Color("d4d7cc")
				mat="plaster"
			elif key=="h9" and j<2:
				c = Color("e6e0d2" if j==0 else "e0bb6c")
				mat = "plaster"
			elif key=="kr5":mat = "plaster"
			elif key=="h7" and j==0 and front and x>29.4:
				c = Color("92cf95")
				mat = "plaster"
			if tag=="blank" or (j==0 and (door or shop)):
				plane(f,l,r,y,y+FLAT_H,c,mat)
			elif j>0 and tag not in ["door","room"]:
				plane(f,l,r,y,y+FLAT_H,c,mat)
				_v_gallery(pos(f,(l+r)*.5,y+.051,.011),minf(r-l-.12,3.22),tag,j,n,key=="v5")
			elif door:
				opening(f,l,r,y,y+FLAT_H,x,y+.093,1.33,1.49,c,mat)
			elif width>.87:
				opening(f,l,r,y,y+FLAT_H,x,y+.742,width,1.517,c,mat,2 if width>1.82 else 0)
			else:
				plane(f,l,r,y,y+FLAT_H,c,mat)
			if key=="h9" and j==1:
				# White paint reaches the middle of the second floor windows.
				var pale := Color("e6e0d2")
				var hole := width*.5 if tag=="room" and width>.87 else (.665 if door else 0.)
				if hole>0.:
					plane(f,l,x-hole,y,y+1.31,pale,mat,.012)
					plane(f,x+hole,r,y,y+1.31,pale,mat,.012)
					plane(f,x-hole,x+hole,y,y+(.09 if door else .73),pale,mat,.012)
				else:plane(f,l,r,y,y+1.31,pale,mat,.012)
		if i%12==5 and tag=="room":
			add_cooler(f,l+.316,base+FLAT_H*mini(3,n-1)-.44)
	for side: int in [-1,1]:
		downpipe(f,side*(w*.5-.186),top+.147)
	if not front:gas_pipe(f,w,base+2.123,1)
	if key=="h9":
		part(f,Vector3(0,base+FLAT_H*2.-.069,.037),w+.08,.131,.121,COCOA,"enamel")

func _v_brown_door(f: Transform3D) -> void:
	# Krasnokamskaya 5: a dark steel door under a brown lean-to on two posts.
	var brown := Color("4a3029")
	var sheet := Color("5d3b30")
	part(f,Vector3(0,-.35,.72),2.1,.45,1.44,CONCRETE,"stone")
	t.add_deck(pos(f,0,0,.72),2.1,1.44,f.origin.y+.1)
	part(f,Vector3(0,-.35,1.62),2.1,.3,.36,CONCRETE,"stone")
	part(f,Vector3(0,.1,.02),1.34,2.3,.1,Color("7b776f"),"enamel")
	part(f,Vector3(0,.12,.07),1.08,2.12,.08,Color("33302e"),"steel")
	part(f,Vector3(.4,1.05,.13),.05,.3,.05,SILVER,"steel")
	part(f,Vector3(-.74,1.35,.05),.16,.26,.06,Color("9a9c99"),"enamel")
	var roof_ := pos(f,0,2.78,.02).rotated_local(Vector3.RIGHT,.27)
	part(roof_,Vector3(0,0,.95),2.7,.06,1.95,sheet,"sov_folded")
	part(roof_,Vector3(0,-.1,1.9),2.7,.13,.06,brown,"wood")
	for s: float in [-1.,1.]:
		part(roof_,Vector3(s*1.22,-.1,.95),.08,.1,1.9,brown,"wood")
		part(f,Vector3(s*1.2,-.5,1.72),.1,2.78,.1,brown,"wood")
	t.small_lamp(f*Vector3(0,2.42,.3),.12)

func _v_end(b: Dictionary,f: Transform3D,w: float,right: bool) -> void:
	var key: String = b.ks
	var n := int(b.lv)
	var base: float = V_WALL[key][2]
	var twin := right and key in ["v3","v5","h7"]
	var wall := Color(V_WALL[key][0])
	for j in n:
		var y := base+j*FLAT_H
		var c := wall
		var mat := "brickw"
		if key=="h9" and j<2:
			c = Color("e6e0d2" if j==0 else "e0bb6c")
			mat = "plaster"
		elif key=="kr5":mat = "plaster"
		if key=="v6" and right:
			for s: float in [-1.,1.]:
				var z := s*w*.25
				var shade := Color("365891")
				opening(f,z-w*.25,z+w*.25,y,y+FLAT_H,z+s*.687,y+.72,1.51,1.49,shade,"plaster")
			plane(f,-1.23,1.23,y,y+FLAT_H,CREAM,"plaster",.021)
			continue
		if twin and j>0:
			plane(f,-w*.5,w*.5,y,y+FLAT_H,c,mat)
			if key=="v3":
				_v_three_gallery(f,j)
				continue
			for s: int in [-1,1]:
				var code := "BBAC" if s<0 else "BBAW"
				if key=="v5":code = "ABAB" if s<0 else "WBGA"
				elif key=="h7":code = "ABBB" if s<0 else "ABBW"
				# No. 7 keeps a blank strip of brick at the street corner.
				var u := s*1.66+(.95 if key=="h7" else 0.)
				_v_gallery(pos(f,u,y+.038,.011),3.29,code,j,n)
		elif twin and key in ["v5","h7"] and j==0:
			plane(f,-w*.5,w*.5,y,y+FLAT_H,Color("92cf95") if key=="h7" else IVORY,"plaster")
		elif (twin or (key in ["h9","v6"] and right)):
			for s: int in [-1,1]:
				var u := s*w*.25
				opening(f,u-w*.25,u+w*.25,y,y+FLAT_H,s*1.76,y+.732,2.031,1.524,c,mat,2)
		elif key in ["v5","h9"]:
			opening(f,-w*.5,w*.5,y,y+FLAT_H,-2.16,y+.761,1.472,1.5,c,mat)
		else:
			plane(f,-w*.5,w*.5,y,y+FLAT_H,c,mat)
	if right:
		var street := "ВАХИТОВА" if key.begins_with("v") else "ГАФИАТУЛЛИНА"
		if key=="v3":
			_v_plate(pos(f,-w*.5+1.02,3.05,.05),"3")
			return
		if key=="h7":return
		if key=="kr5":
			porch_marker(f,"КРАСНОКАМСКАЯ","5",-w*.5+1.2,3.2,.1)
			return
		porch_marker(f,street,key.substr(1),-w*.5+.861,3.47 if key=="v5" else 3.14,.167)

func _v_apartments(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var base: float = V_WALL[key][2]
	var top := base+int(b.lv)*FLAT_H
	var poly := outline(b)
	t.block(poly)
	for j in 4:
		var wall := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(wall,span,base,Color(V_WALL[key][1]))
		if j<2:_v_face(b,wall,span,j==0)
		else:_v_end(b,wall,span,j==3)
		part(wall,Vector3(0,top-.036,0.),span+.073,.433,.164,Color(V_WALL[key][0]),"brickw")
		part(wall,Vector3(0,top+.357,.017),span+.272,.117,.273,COPING,"metal")
	flat_cap(poly,b.y+top+.132,Color(b.roof))
	for u: float in b.ks_doors:
		for s: int in [-1,1]:
			add_part("ventilator",pos(f,u+1.147*s,top+.095,s*1.68).scaled_local(Vector3(.973,1.022,1.56)))
	match key:
		"v3":_v_three()
		"v5":_v_five(f,w,d)
		"v6":_v_six(frame_at(f,w,d,3))
		"h7":_h_seven(f,w,d)
		"h9":_h_nine(frame_at(f,w,d,0))

func _v_five(f: Transform3D,w: float,d: float) -> void:
	var a := frame_at(f,w,d,0)
	var e := frame_at(f,w,d,3)
	var green := Color("58a92c")
	var trim := Color("e6e3d8")
	var length_ := 11.84
	var centre := (w-length_)*.5
	part(a,Vector3(centre,-.31,.154),length_,3.851,.221,trim,"plaster")
	part(a,Vector3(centre,-.71,.19),length_+.04,1.574,.246,Color("96867d"),"cassette")
	for x: float in [38.32,41.61,44.91]:
		window(pos(a,x,1.584,.241),1.304,1.378,2,1.113)
		if x>44.:continue
		var cellar := pos(a,x,.26,.302)
		part(cellar,Vector3(0,0,.048),1.932,.417,.098,SMOKE,"steel")
		var brow := pos(cellar,0,.364,.02).rotated_local(Vector3.RIGHT,.393)
		part(brow,Vector3(0,0,.476),2.08,.079,.998,SLATE,"sov_folded")
	shop_strip(pos(a,centre,3.072,.42),length_+.09,.689,"i-market",green,IVORY)
	part(e,Vector3(0,-.726,.064),d+.09,1.562,.207,Color("97867d"),"cassette")
	for k in 2:
		var s := -1. if k==0 else 1.
		var counter := pos(e,s*2.412,0,.116)
		flight(counter,2.1,1.087,5,.159,GRAPHITE)
		doors(pos(counter,0,.798,.042),1.341,2.116,2,SLATE,.422,2.082)
		entry_light(counter,0,3.011,.437)
		var bar_ := pos(e,s*d*.25,3.064,.813)
		var tint := green if k==0 else Color("444345")
		part(bar_,Vector3(0,.587,-.39),d*.5,.087,.89,SLATE,"steel")
		shop_strip(bar_,d*.5+.003,.683,"i-market" if k==0 else "МО&ДА",tint,IVORY)
		for side: int in [-1,1]:
			var x := s*d*.25+side*(d*.25-.381)
			rod(e*Vector3(x,-.26,.837),e*Vector3(x,3.07,.837),.034,SMOKE,"steel",7)
	porch_marker(a,"ВАХИТОВА","5",w*.5-.913,2.656,.297)
	porch_marker(e,"ГАГАРИНА","54",-d*.5+.86,2.625,.198)
	barrier(e,-8.7,-4.18,7.36,"xbar_black")
	barrier(e,2.55,8.29,7.36,"xbar_black")
	for x: float in [-6.21,5.48]:plant(e,x,5.94,1.17,1.17)

func _v_six(f: Transform3D) -> void:
	barrier(f,-15.88,5.4,14.18,"barrier")
	for j in 5:plant(f,-10.07+j*1.93,8.63,.88+.19*(j%2),.93)
	# A large board on two posts, square to the street.
	var g := street_frame(1119.3,332.4,-PI*.5)
	for side: float in [-1.,1.]:
		var post := g*Vector3(side*1.25,0,-.12)
		rod(post-U*.4,post+U*8.,.1,COPING,"steel",8)
		obstacle(post,.12,7)
	var sign_ := pos(g,0,5.,0)
	part(sign_,Vector3.ZERO,5.3,3.1,.2,Color("1f6b43"),"enamel")
	for y in [.06,2.3,3.0]:
		part(sign_,Vector3(0,y,.11),5.16,.045,.023,CREAM,"enamel")
	for j in 3:
		var x := -1.64+1.64*j
		part(sign_,Vector3(x,.6,.117),1.16,.92,.032,Color("8d3f36"),"enamel")
		part(sign_,Vector3(x,1.85,.113),1.3,.24,.029,IVORY,"enamel")

func street_frame(s: float,n: float,turn := 0.) -> Transform3D:
	# Station along Vakhitova and offset across it, as in photo_vahitova.py.
	# Without a turn X follows the street and Z looks to the even side.
	var a := Vector2(cos(.7608),sin(.7608))
	var o := Vector2(-506.13,254.98)+a*s+Vector2(-a.y,a.x)*n
	return Transform3D(Basis(U,-.7608+turn),t.gy(o.x,o.y))

func _v_plate(f: Transform3D,num: String) -> void:
	# Tall blue plate with small lines above a large number.
	part(f,Vector3.ZERO,.72,1.16,.035,Color("2b3f9b"),"enamel")
	letters("ВАХИТОВА",pos(f,0,.93,.024),.5,.1,IVORY,.006)
	for k in 2:part(f,Vector3(0,.68-.09*k,.02),.42-.1*k,.025,.006,Color("b9c3e2"))
	part(f,Vector3(0,.56,.02),.66,.012,.006,IVORY)
	letters(num,pos(f,0,.44,.024),.24,.34,IVORY,.008)

func _v_clear(a: Vector3,b: Vector3,c: Vector3,e: Vector3) -> void:
	if not t.mats.has("av_glass"):
		var clear := ShaderMaterial.new()
		clear.shader = load("res://game/sh/avenues_glass.gdshader")
		t.mats.av_glass = clear
	t.quad("av_glass",a,b,c,e,Color(0.,0.,.5),Rect2(0,0,1,1))
	t.quad("av_glass",b,a,e,c,Color(0.,0.,.5),Rect2(0,0,1,1))

func _v_three_gallery(f: Transform3D,j: int) -> void:
	# End wall to Vakhitova, May 2025. Every tenant glazed the gallery in a
	# different way. The fifth floor lies above the frame of the photograph.
	var y := j*FLAT_H+float(V_WALL["v3"][2])+.038
	for s: int in [-1,1]:
		var a := pos(f,s*1.66,y,.011)
		match j:
			1:
				balcony(a,3.29,Color("2a5fae") if s<0 else Color("4a7cc4"),"closed" if s<0 else "vinyl",false,.974,FLAT_H)
			2:
				var deep := Color("2b3192")
				balcony(a,3.29,deep,"closed",false,.974,FLAT_H)
				for k in 8:part(a,Vector3(0,.13+k*.112,1.085),3.2,.02,.03,deep.darkened(.3),"enamel")
			3:
				balcony(a,3.29,Color("8fb0ba"),"aluminium",false,.974,FLAT_H)
				for k in 6:part(a,Vector3(-1.6+k*.64,.08,1.09),.025,.95,.02,Color("5d6f77"),"enamel")
			_:
				balcony(a,3.29,Color("b9bab4"),"aluminium",false,.974,FLAT_H)
				# A clear canopy on thin brackets.
				var lo := 2.66
				var l := a*Vector3(-1.72,lo,1.42)
				var r := a*Vector3(1.72,lo,1.42)
				var u := a*Vector3(1.72,lo+.24,.02)
				var v := a*Vector3(-1.72,lo+.24,.02)
				_v_clear(l,r,u,v)
				rod(l,r,.018,SMOKE,"steel",5)
				for k in 4:rod(l.lerp(r,k/3.),v.lerp(u,k/3.),.014,SMOKE,"steel",5)

func _v_white_kerb(points: Array,low := -.12,high := .13,wide := .16) -> void:
	# Whitewashed kerb along points in the frame of the street.
	for i in points.size()-1:
		var from: Vector2 = points[i]
		var to: Vector2 = points[i+1]
		var n := maxi(1,ceili(from.distance_to(to)/1.9))
		for k in n:
			var p := from.lerp(to,float(k)/n)
			var q := from.lerp(to,float(k+1)/n)
			var a := street_frame(p.x,p.y).origin
			var b := street_frame(q.x,q.y).origin
			var x := (b-a).normalized()
			var z := x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),(a+b)*.5),Vector3(0,low,0),
					a.distance_to(b)+.03,high-low,wide,Color("f4f2ec").darkened(.04*((i+k)%3)),"plaster")

func _v_three() -> void:
	# The neighbour's fence left of the end wall: pale brick posts and
	# dark vertical bars, with a return along the lawn.
	var row := []
	for s: float in [988.,992.,996.,1000.]:row.append(street_frame(s,306.5))
	for n: float in [302.5,298.5,294.5,290.5,286.5]:row.append(street_frame(1000.,n))
	for i in row.size():
		var q: Transform3D = row[i]
		part(q,Vector3(0,-.4,0),.42,2.2,.42,Color("bfa988"),"brickw")
		part(q,Vector3(0,1.8,0),.52,.08,.52,COPING,"stone")
		if i==0:continue
		var a: Vector3 = row[i-1].origin
		var b: Vector3 = q.origin
		for y: float in [.28,1.42]:rod(a+U*y,b+U*y,.025,COCOA,"steel",6)
		for k in 21:
			var c := a.lerp(b,(k+1)/22.)
			rod(c+U*.14,c+U*1.6,.012,COCOA,"steel",5)
		t.rail(Town.v2(a),Town.v2(b))

func _h_seven(f: Transform3D,w: float,d: float) -> void:
	var a := frame_at(f,w,d,0)
	for row: Array in [[2.82,6.34,"b2352c"],[11.26,9.86,"416993"],[17.77,3.05,"285f9e"],
			[24.5,9.87,"6d8383"],[33.09,6.89,"395da9"]]:
		var x: float = row[0]
		var width: float = row[1]
		var tint := Color(row[2])
		var shop := pos(a,x,0,.071)
		for side: int in [-1,1]:
			if width<4.:continue
			window(pos(shop,side*width*.314,1.459,.034),minf(width*.29,2.12),1.51,2,1.055)
		flight(shop,2.46,1.217,5,.154,TAUPE)
		doors(pos(shop,0,.77,.038),1.663,2.298,2,IVORY,.45,2.087)
		awning(shop,3.13,1.536,3.178,tint,false,true,.282)
		part(shop,Vector3(0,3.223,1.558),2.174,.222,.082,IVORY,"enamel")
	add_cooler(a,-.6,2.306)
	add_cooler(a,34.6,3.1)
	add_cooler(a,38.9,3.1)
	# Sign and plate on the street wall beside the corner, panorama of May 2025.
	var jade := Color("2f7a5a")
	var vertical := pos(a,w*.5-2.15,3.75,.2)
	part(vertical,Vector3.ZERO,.98,7.,.16,MILK,"enamel")
	for i in 6:
		letters("МАЛЫШ+"[i],pos(vertical,0,6.2-i*1.12,.1),.68,.86,jade,.05)
	var plate := pos(a,w*.5-1.02,1.75,.05)
	part(plate,Vector3.ZERO,.62,1.42,.035,Color("2b3f9b"),"enamel")
	for k in 3:part(plate,Vector3(0,1.16-.12*k,.02),.44-.06*k,.035,.006,IVORY)
	letters("7",pos(plate,0,.52,.024),.26,.46,IVORY,.008)
	pipe([a*Vector3(w*.5-.3,.3,.12),a*Vector3(w*.5-.3,3.62,.12),a*Vector3(w*.5-2.6,3.62,.12)],.03,GRAPHITE,"steel",6)
	# Stairs climb along the end wall from the street corner to a glazed lobby.
	var end := frame_at(f,w,d,3)
	var rise := .152
	var high := rise*5.
	var pad := pos(end,.35,high,1.1)
	part(pad,Vector3(0,-1.9,0),5.3,1.9,2.2,CONCRETE,"stone")
	t.add_deck(pad,5.34,2.24,pad.origin.y)
	flight(pos(end,-2.28,0,1.1,-PI*.5),2.2,.04,5,rise,TAUPE,false)
	var p0 := end*Vector3(-3.95,.16,2.12)
	var p1 := end*Vector3(-2.35,high,2.12)
	var p2 := end*Vector3(-1.15,high,2.12)
	for q: Vector3 in [p0,p1,p2]:rod(q-U*.1,q+U*.93,.026,MILK,"steel",6)
	for y: float in [.45,.92]:pipe([p0+U*y,p1+U*y,p2+U*y],.022,MILK,"steel",6)
	t.rail(Town.v2(p0),Town.v2(p2))
	rod(end*Vector3(-3.9,1.05,.09),end*Vector3(-2.3,1.72,.09),.024,GRAPHITE,"steel",6)
	var lobby := pos(end,.95,high,1.02)
	rect(lobby,3.95,2.04)
	for face: Array in [[pos(lobby,0,0,1.),3.9,4],[pos(lobby,1.95,0,0,PI*.5),2.,2]]:
		var g: Transform3D = face[0]
		part(g,Vector3.ZERO,face[1],.92,.08,Color("e3e4de"),"cassette")
		window(pos(g,0,.94,-.03),face[1],1.42,face[2],0.,Color("6a4a3c"))
	var way := pos(lobby,-1.95,0,0,-PI*.5)
	doors(pos(way,0,.02,-.02),1.9,2.34,2,IVORY,.92,2.1)
	part(lobby,Vector3(-.7,2.42,.05),5.6,.24,2.5,IVORY,"metal")
	entry_light(lobby,-2.6,2.4,.2)

func _h_nine(a: Transform3D) -> void:
	# Panorama of May 2025: three yellow boards on one line, a stair at the
	# left door and a raised walk with black rails at the workshop.
	var yellow := Color("f0b61e")
	var blue := Color("2a62b4")
	var red := Color("c4302a")
	var iron := Color("26282b")
	plane(a,8.95,12.2,.86,3.72,Color("dfbd8e"),"plaster",.02)
	for row: Array in [[.9,8.8],[8.95,12.1],[12.25,17.75]]:
		var mid: float = (row[0]+row[1])*.5
		var width: float = row[1]-row[0]
		var board := pos(a,mid,2.72,.74)
		part(board,Vector3.ZERO,width,.96,.15,yellow,"enamel")
		part(board,Vector3(0,.96,-.33),width+.06,.07,.94,GRAPHITE,"metal")
	var first := pos(a,4.85,2.72,.83)
	letters("ТЕПЛ",pos(first,-2.98,.4,0),1.55,.56,red,.036)
	letters("ЦЕНТР",pos(first,.02,.44,0),2.7,.62,blue,.036)
	ball(first*Vector3(-1.72,.46,.01),Vector3(.27,.33,.03),MILK,"enamel",12)
	ball(first*Vector3(-1.72,.42,.035),Vector3(.13,.2,.02),red,"enamel",8)
	for row: Array in [["ГАЗОВЫЕ КОТЛЫ",.76],["КОЛОНКИ",.5],["ПЛИТЫ",.24]]:
		letters(row[0],pos(first,2.72,row[1],0),1.9 if row[1]>.7 else 1.15,.14,blue,.02)
	var second := pos(a,10.52,2.72,.83)
	for row: Array in [["ЗАТОЧКА",.8,1.],["ЦЕПЕЙ ДЛЯ БЕНЗО-ЭЛЕКТРОПИЛ",.59,2.9],["ДИСКОВЫХ ПИЛ",.38,1.6],["КУХОННЫХ НОЖЕЙ",.17,1.8]]:
		letters(row[0],pos(second,0,row[1],0),row[2],.115,blue,.018)
	var third := pos(a,15.,2.72,.83)
	letters("КЛЮЧ-СЕРВИС",pos(third,.5,.4,0),4.1,.52,red,.036)
	ball(third*Vector3(-2.2,.6,.01),Vector3(.2,.2,.03),red,"enamel",10)
	part(third,Vector3(-2.2,.14,.005),.13,.34,.03,red,"enamel")
	for x: float in [1.05,8.8,12.17,17.6]:
		rod(a*Vector3(x,-.9,.78),a*Vector3(x,2.72,.78),.045,iron,"steel",7)
	window(pos(a,2.2,1.5,.05),1.05,1.42,2,1.05)
	window(pos(a,7.3,1.46,.05),2.25,1.5,3,1.1)
	window(pos(a,10.45,1.46,.05),1.62,1.5,2,1.1)
	window(pos(a,14.6,1.5,.05),1.3,1.42,2,1.05)
	window(pos(a,16.6,1.5,.05),1.2,1.42,2,1.05)
	# Left door.
	var door := pos(a,4.2,0,.092)
	flight(door,2.1,1.19,5,.156,GRAPHITE,false)
	doors(pos(door,0,.78,.047),1.32,2.2,2,MILK,.394,2.023)
	part(door,Vector3(-1.35,1.3,.02),.78,1.45,.05,Color("d8a52c"),"enamel")
	entry_light(door,0,2.88,.35)
	for s: float in [-1.,1.]:_h_iron_rail([door*Vector3(s*.98,.78,.2),door*Vector3(s*.98,.78,1.2),door*Vector3(s*.98,.13,2.7)],iron)
	# Workshop: a raised walk with the steps on its left.
	var pad := pos(a,14.35,.78,.86)
	part(pad,Vector3(0,-1.9,0),5.9,1.9,1.55,Color("8d5a4a"),"stone")
	t.add_deck(pad,5.94,1.58,pad.origin.y)
	flight(pos(a,11.42,0,.86,-PI*.5),1.5,.04,5,.156,GRAPHITE,false)
	doors(pos(a,12.95,.78,.1),1.05,2.15,1,Color("9b9c98"),.4,2.02)
	entry_light(a,12.95,2.88,.45)
	_h_iron_rail([a*Vector3(9.9,.13,1.58),a*Vector3(11.45,.78,1.58),a*Vector3(17.25,.78,1.58),a*Vector3(17.25,.78,.2)],iron)
	entry(pos(a,26.1,0,.058),2.41,GRAPHITE,4,1.18)

func _h_iron_rail(points: Array,iron: Color) -> void:
	for i in points.size()-1:
		var p: Vector3 = points[i]
		var q: Vector3 = points[i+1]
		var n := maxi(2,roundi(p.distance_to(q)/.17))
		for y: float in [.12,.95]:rod(p+U*y,q+U*y,.021,iron,"steel",5)
		for j in n+1:
			var c := p.lerp(q,float(j)/n)
			rod(c+U*(.12 if j%8 else -.1),c+U*.95,.011 if j%8 else .024,iron,"steel",4,-1,false)
		t.rail(Town.v2(p),Town.v2(q))

func _h_wings(b: Dictionary) -> void:
	var p := outline(b)
	var f := block_frame(b)
	var base := .811
	var top := base+FLAT_H*6.
	t.block(p)
	for segment: Array in elevations(p,b.y):
		var face: Transform3D = segment[0]
		var span: float = segment[1]
		var mid := f.affine_inverse()*face.origin
		var normal := f.basis.inverse()*face.basis.z
		var major := absf(mid.z)>16. and span>18.
		var lobby := absf(mid.z)>6. and absf(mid.z)<9. and mid.x*normal.x>0.
		var brick := Color("c2b49a")
		watertable(face,span,base,Color("716257"))
		var slots := []
		if major:
			for s: float in [-1.,1.]:
				slots.append([s*(span*.5-2.513),4.972,"CWGBC"])
		elif span>25.:
			for x: float in [-6.68,6.68]:slots.append([x,3.54,"ACGBW"])
		elif lobby:
			slots.append([0.,2.83,"door"])
			t.blocks.stairwell(pos(face,0,0,.069),false)
		var layout := _slot_plan(span,slots,3.)
		for tag: Array in layout:
			var l: float = tag[0]
			var r: float = tag[1]
			var x: float = tag[2]
			var kind: String = tag[3]
			for i in 6:
				var y := base+FLAT_H*i
				var tint := brick if i%2 else brick.darkened(.044)
				if major and absf(x)<1.9:tint=Color("ae6c55")
				if kind in ["CWGBC","ACGBW"] and i>0:
					plane(face,l,r,y,y+FLAT_H,tint,"brickw")
					_v_gallery(pos(face,x,y+.04,.031),r-l-.126,kind,i,6)
				elif kind=="door" and i>0:
					opening(face,l,r,y,y+FLAT_H,x,y+.18,1.261,1.473,tint,"brickw")
				elif (kind=="room" and span>6.) or (major and i==0 and r-l>1.82):
					var width := minf(1.51,r-l-.461)
					opening(face,l,r,y,y+FLAT_H,x,y+.75,width,1.512,tint,"brickw")
				else:
					plane(face,l,r,y,y+FLAT_H,tint,"brickw")
		part(face,Vector3(0,top-.026,0),span+.092,.461,.221,brick,"brickw")
		part(face,Vector3(0,top+.384,.038),span+.158,.11,.187,COPING,"metal")
		if major:
			porch_marker(face,"ГАФИАТУЛЛИНА","7А",-span*.5+.836,2.81,.128)
			for s: int in [-1,1]:
				downpipe(face,s*(span*.5-.223),top+.421)
	flat_cap(p,b.y+top+.166,Color(b.roof))
	for s: int in [-1,1]:
		for u: float in [8.44,15.77]:
			add_part("ventilator",pos(f,s*u,top+.193,s*14.19))
