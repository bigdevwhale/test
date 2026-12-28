extends "res://game/streets/vahitova_pediments.gd"
## Split-level shop entries at 31, the continuous awnings facing
## Leningradskaya and the corner units further up Shashina.

func _sh_thirty_one(f: Transform3D) -> void:
	var ochre := Color("bd9e75")
	var tan := Color("cda688")
	var green := Color("267342")
	var red := Color("a13d39")
	# Continuous brick plinth. The florist and pharmacy share a red tile
	# valance, while the bank occupies the rightmost beige cassette bays.
	part(f,Vector3(-1.146,-.226,.141),65.472,3.825,.234,tan,"cassette")
	part(f,Vector3(-16.872,2.973,.367),33.281,.479,.33,red,"sov_folded")
	var cap := pos(f,-16.872,3.54,.038).rotated_local(R,.315)
	part(cap,Vector3(0,-.076,.447),33.494,.136,.948,red,"sov_folded")
	for x: float in [-31.17,-25.13,-17.83,-11.72,-6.11,-2.61]:
		window(pos(f,x,.689,.292),2.441,1.976,2,1.511,IVORY,.619)
	for x: float in [-28.26,-20.71]:
		flight(pos(f,x,0,.319),1.977,.841,1,.141,TAUPE,false)
		doors(pos(f,x,.142,.338),1.214,2.381,1,IVORY,.173,1.92)
	for x: float in [-32.58,-24.86,-19.09]:
		ac(pos(f,x,2.31,.411))
	part(f,Vector3(-24.952,2.633,.551),16.732,.571,.135,IVORY,"enamel")
	inscription(pos(f,-30.13,2.918,.696),"ДАРУХАНӘ",5.573,.356,SMOKE)
	inscription(pos(f,-25.301,2.934,.693),"ЗАРЯ",3.167,.384,Color("be3637"))
	inscription(pos(f,-20.43,2.916,.691),"АПТЕКА",4.431,.369,SMOKE)
	shop_strip(pos(f,-12.297,2.69,.693),8.118,.649,"ЦВЕТОЧНЫЙ РАЙ",Color("813d4b"),IVORY)
	for x: float in [-17.19,-14.53,-9.17]:plant(f,x,1.09,.52,.71)
	var bank := pos(f,19.147,0,.367)
	part(bank,Vector3(0,-.139,0),28.21,3.442,.101,ochre,"cassette")
	part(bank,Vector3(0,-.268,.038),28.22,.671,.123,Color("724d3b"),"stone")
	for x: float in [-11.92,-8.46,-5.51,-2.32,1.41,5.13,11.86]:
		window(pos(bank,x,.648,.162),2.111,1.973,1,1.59,SLATE,.824)
	entry(pos(bank,8.48,0,.227),2.612,MILK,1,1.02,ALU)
	part(bank,Vector3(.02,2.868,.233),28.67,.76,.211,MILK,"cassette")
	part(bank,Vector3(0,2.881,.388),28.16,.061,.118,green,"enamel")
	inscription(pos(bank,6.53,3.216,.45),"СБЕРБАНК",6.86,.521,green)
	ball(bank*Vector3(2.41,3.227,.492),Vector3(.394,.394,.153),green,"enamel",10)
	for j in 3:
		var u := pos(bank,2.421,3.12+j*.104,.672).rotated_local(B,.471)
		part(u,Vector3.ZERO,.477,.039,.037,MILK,"enamel")
	var service := pos(f,1.191,0,.363)
	part(service,Vector3(0,-.075,.006),7.183,3.376,.122,MILK,"cassette")
	for y: float in [.511,2.722]:
		part(service,Vector3(0,y,.147),7.057,.284,.089,Color("3b4178"),"enamel")
	doors(pos(service,1.062,.168,.192),1.861,2.433,2,IVORY,.64,2.085)
	window(pos(service,-1.47,.816,.188),2.153,1.736,2,1.311,IVORY,.23)
	awning(service,6.873,.928,3.216,Color("79636b"))
	for u in [-29.17,-14.32,6.77,19.73]:
		var aim := pos(f,u,0,.566)
		entry_light(aim,.0,2.681,.019)

func _sh_market_row(f: Transform3D) -> void:
	var yellow := Color("dfcead")
	var shops := [
		[-26.71,12.611,"",Color("6b3f36"),-.64],
		[-14.93,10.622,"",Color("6f654a"),.69],
		[-2.25,14.622,"ФАБРИКА КАЧЕСТВА",Color("9b5146"),1.42],
		[23.58,18.544,"",Color("914946"),-1.42]]
	part(f,Vector3(0,-.091,.011),67.951,3.576,.121,yellow,"plaster")
	for row: Array in shops:
		_storefront(f,row[0],row[1],row[2],row[3],.839,FLAT_H,row[4])
	var store := pos(f,9.643,0,.149)
	part(store,Vector3(0,-.211,.072),9.143,3.941,.219,Color("e1b699"),"plaster")
	for u: float in [-3.19,3.238]:
		window(pos(store,u,.987,.212),2.255,1.49,2,.0,Color("765d51"),.731)
	var vestibule := pos(store,-.121,0,.222)
	flight(vestibule,3.041,2.261,4,.154,TAUPE,true)
	doors(pos(vestibule,0,.617,.041),1.91,2.279,2,IVORY,.311,2.081)
	awning(pos(store,-.23,0,.327),5.07,2.153,3.004,SLATE,true,false,.128)
	part(store,Vector3(-.25,2.861,2.352),5.16,.61,.25,Color("303131"),"enamel")
	inscription(pos(store,.234,3.172,2.566),"МАРКЕТ",3.459,.343,MILK)
	ball(store*Vector3(-1.932,3.195,2.516),Vector3(.269,.269,.139),Color("d4a638"),"enamel",9)
	ball(store*Vector3(-2.256,3.186,2.539),Vector3(.251,.251,.14),Color("bc4247"),"enamel",9)
	for u: float in [-30.74,-11.38,.46,18.42,28.67]:ac(pos(f,u,3.82,.198))

func _sh_electro(f: Transform3D) -> void:
	var a := pos(f,0,0,2.48)
	rect(a,9.52,4.876)
	var ochre := Color("dabb89")
	var brown := Color("604337")
	part(a,Vector3(0,-1.322,0),9.52,4.252,4.876,ochre,"cassette")
	part(a,Vector3(0,-1.312,0),9.65,1.927,5.,Color("733b32"),"stone")
	part(a,Vector3(0,2.895,0),9.856,.192,5.244,brown,"metal")
	var store := frame_at(a,9.52,4.876,3)
	shop_strip(pos(store,.0,2.454,.15),4.632,.57,"ЭЛЕКТРОМИР",brown,IVORY)
	for x: float in [-1.242,1.22]:window(pos(store,x,.79,.116),1.597,1.512,1,.0,brown,.412)
	var entry_ := pos(a,4.693,0,2.258,PI*.25)
	flight(pos(entry_,0,0,.118),2.281,.937,3,.151,COCOA,true)
	doors(pos(entry_,0,.453,.111),1.237,2.277,1,brown,.42,2.066)
	var lateral := frame_at(a,9.52,4.876,0)
	part(lateral,Vector3(-.11,.732,.047),8.67,1.871,.178,brown,"enamel")
	for i in 12:
		var u := -3.621+1.385*(i%6)
		var y := 1.18+floori(i/6.)*.906
		var cell := pos(lateral,u,y,.197)
		part(cell,Vector3(0,-.382,0),1.311,.789,.063,MILK,"enamel")
		var n := i%3
		var cord := pos(cell,0,0,.067).rotated_local(B,.664*n)
		part(cord,Vector3(-.194,-.163,0),.058,.327,.072,SMOKE,"enamel")
		ball(cord*Vector3(.016,.049,.043),Vector3(.262,.212,.08),[SAND,COPING,LEAF][n],"enamel",7)

func _sh_end_face(b: Dictionary,a: Transform3D,w: float,base: float,front: bool) -> void:
	var key: String = b.ks
	var n := int(b.lv)
	var c := Color(V_WALL[key][0])
	var mat := "plaster" if key=="sh49" else "brickw"
	for i in n:
		var y := base+i*FLAT_H
		if front and key=="sh43":
			if i:
				plane(a,-w*.5,w*.5,y,y+FLAT_H,c,mat)
				_v_gallery(pos(a,-.786,y+.037,.026),4.613,"BBGC",i,n)
			else:
				for s: int in [-1,1]:
					var u := s*w*.25
					opening(a,u-w*.25,u+w*.25,y,y+FLAT_H,u,y+.673,1.871,1.429,IVORY,"plaster")
		elif front and key in ["sh33","sh35"] and i==0:
			plane(a,-w*.5,w*.5,y,y+FLAT_H,CREAM,"plaster")
		elif key in ["sh33","sh35","sh37","sh41","sh49","sh51a","sh76","sh76a"]:
			opening(a,-w*.5,w*.5,y,y+FLAT_H,-2.06 if i%2==0 else -2.046,y+.68,1.451,1.512,c,mat)
		else:plane(a,-w*.5,w*.5,y,y+FLAT_H,c,mat)
	if not front:return
	match key:
		"sh33":
			entry(pos(a,-.651,0,.052),2.338,COCOA,3,1.435,Color("496e50"),false)
			part(a,Vector3(-.34,2.991,.216),7.547,.589,.163,COCOA,"enamel")
			for i in 6:
				part(a,Vector3(-3.42+i*.936,3.126,.317),.79,.188,.041,LEAF if i<2 else CREAM,"enamel")
			for i in 4:plant(a,2.441+i*.955,.841,.914,.569)
		"sh35":
			var shop := pos(a,1.139,0,.126)
			entry(shop,2.632,Color("d6a652"),3,1.248,SLATE)
			part(shop,Vector3(.011,2.911,.111),7.623,.757,.168,Color("dcb04e"),"enamel")
			inscription(pos(shop,0,3.232,.244),"ЗООТОВАРЫ",5.111,.35,Color("904236"))
		"sh43":
			shop_strip(pos(a,3.329,2.572,.219),4.331,.53,"САЛЯМ",Color("9f3934"),IVORY)
		"sh53":_sh_electro(a)

func _sh_slab(b: Dictionary) -> void:
	var key: String=b.ks
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	var base: float=V_WALL[key][2]
	var top := base+int(b.lv)*FLAT_H
	var poly := outline(b)
	var plaster := key=="sh49"
	t.block(poly)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,base,Color(V_WALL[key][1]))
		if j<2:_v_face(b,g,span,j==0)
		else:_sh_end_face(b,g,span,base,j==2)
		part(g,Vector3(0,top-.074,.021),span+.098,.422,.155,Color(V_WALL[key][0]),"plaster" if plaster else "brickw")
		part(g,Vector3(0,top+.314,.053),span+.288,.127,.242,COPING,"metal")
		if j==0 or (j==2 and key in ["sh33","sh35","sh37","sh43","sh45a"]):
			porch_marker(g,"ШАШИНА",b.number,span*.5-.951,3.786,.161)
	var a := frame_at(f,w,d,0)
	flat_cap(poly,b.y+top+.114,Color(b.roof))
	for u: float in b.ks_doors:
		for s: int in [-1,1]:
			add_part("ventilator",pos(f,u+1.076*s,top+.116,1.484*s).scaled_local(Vector3(.939,.923,1.574)))
	if key in ["sh33","sh35","sh37","sh51","sh53"]:
		part(f,Vector3(0,top+.136,0),w*.41,.229,d*.63,COPING,"metal")
	match key:
		"sh31":_sh_thirty_one(a)
		"sh37":_sh_market_row(a)
		"sh41":
			part(a,Vector3(0,-.328,.101),6.533,3.698,.182,Color("974e32"),"brickw")
			entry(pos(a,.01,0,.128),3.493,Color("856655"),5,1.828,SLATE,false)
			awning(pos(a,0,0,.116),6.773,2.618,3.308,CREAM,true)
		"sh43":
			entry(pos(a,-30.581,0,.074),3.634,BRICK_RED,4,1.833,SLATE)
		"sh49":
			var side := frame_at(f,w,d,1)
			for i in 2:
				var u: float = -b.ks_doors[i]
				part(side,Vector3(u,2.742,.821),2.271,.079,1.641,Color("568196"),"sov_folded")
				part(side,Vector3(u,.052,.131),1.38,2.361,.081,Color("296da4"),"enamel")
			for s: int in [-1,1]:
				for i in range(1,4):
					balcony(pos(side,s*14.64,base+i*FLAT_H+.042,.043),3.39,
						Color("cb6850") if i==2 else MILK,"vinyl",i==3,.939)
		"sh53":
			for i in 5:plant(a,-13.02+i*4.033,7.596,.961,.66)
		"sh76":
			_storefront(a,-28.1,8.227,"ДЕТСКИЙ МАГАЗИН",Color("774558"),base,FLAT_H)
			_storefront(a,-6.44,11.318,"",Color("8a3964"),base,FLAT_H)
