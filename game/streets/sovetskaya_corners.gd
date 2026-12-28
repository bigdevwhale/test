extends "res://game/streets/sovetskaya_homes.gd"
## Four returns onto Tukaya and one onto Moryakova. Build the two
## perpendicular wings as a single shell across the diagonal land seam.

const RETURNS := {"l22":"m2","l28":"t27","l30":"t26","l45":"t29","l47":"t28"}
const RENDER := {
	"l22":["ead49a","ede5cb","ab7360"],
	"l28":["e4ccab","d18c6b","984e3f"],
	"l30":["e2c7a8","cb886d","734338"],
	"l45":["e1cc9f","e6dcc2","ad8062"],
	"l47":["d5bd98","e2d6c3","886246"],
}
const RETURN_SHOPS := {
	"l22":[[-5.4,6.52,"","796254"]],
	"m2":[[.16,6.6,"ЛАМА","efebdf"]],
	"l28":[[4.21,10.48,"АПТЕКА","ab3937"]],
	"l30":[[-6.3,9.12,"","486445"]],
	"l45":[[-12.72,10.85,"","865c41"],[8.61,8.71,"","4a7b61"]],
	"l47":[[-9.1,10.31,"","664635"],[8.83,10.36,"","544537"]],
	"t26":[[-38.3,8.31,"","45604f"],[-7.62,10.44,"","31584d"],[30.22,10.86,"","724540"]],
	"t27":[[-40.1,9.92,"","904531"],[-16.8,11.38,"","8c785f"],[22.9,10.75,"","83322b"],[44.8,8.41,"","834343"]],
	"t28":[[-18.6,8.43,"","484240"],[.13,10.27,"","945945"],[22.64,10.74,"","43534c"]],
	"t29":[[-23.6,8.62,"","dfae42"],[-6.87,10.11,"","e1b645"],[19.86,8.19,"","71534b"]],
}

func corner(b: Dictionary) -> void:
	var key: String = b.ks
	var wing: Dictionary = model_sites[RETURNS[key]]
	var f := block_frame(b)
	var g := block_frame(wing)
	var joined := Geometry2D.merge_polygons(outline(b),outline(wing))
	var poly: PackedVector2Array = joined[0]
	if not Geometry2D.is_polygon_clockwise(poly):poly.reverse()
	t.block(poly)
	var classic := key in ["l45","l47"]
	var base := .522 if key!="l22" else .45
	var fh := 3.116 if classic else 2.976
	var high := base+int(b.lv)*fh+.536
	var palette: Array = RENDER[key]
	var tone := Color(palette[0])
	var orange := Color(palette[1])
	var toe := Color(palette[2])
	for e in elevations(poly,b.y):
		var a: Transform3D = e[0]
		var w: float = e[1]
		var left := -w*.5
		var right := w*.5
		var direct := a.basis.z.dot(f.basis.z)
		var other := a.basis.z.dot(g.basis.z)
		var front: bool = direct>.93 and w>b.ks_frame[2]*.74
		var side: bool = other>.93 and w>wing.ks_frame[2]*.72
		var public_side: bool = side or front
		var back: bool = other<-.926 and w>wing.ks_frame[2]*.44
		var section: Dictionary = wing if side or back else b
		var origin := block_frame(section)
		var shift := (origin.affine_inverse()*a.origin).x
		var local_key: String = section.ks
		watertable(a,w,base,toe,"cassette" if public_side else "stone")
		plane(a,left,right,high-.551,high,tone)
		cornice(a,w,high,IVORY,classic)
		if w<2.33:
			plane(a,left,right,base,high-.54,tone)
			continue
		var axis := []
		if back:
			for u: float in wing.ks_doors:
				var x := shift-u
				if absf(x)<right-1.42:axis.append([x,2.969,"door"])
		var cols := _slot_plan(w,axis,3.376 if classic else 3.257)
		var index := 0
		for col: Array in cols:
			var l: float = col[0]
			var r: float = col[1]
			var x: float = col[2]
			var span := r-l
			var stair: bool = col[3]=="door"
			var shop := false
			if public_side:
				for info: Array in RETURN_SHOPS[local_key]:
					if absf(x+shift-info[0])<info[1]*.5+.672:shop=true
			if stair:t.blocks.stairwell(pos(a,x,0,.064),classic)
			for j in int(b.lv):
				var bottom := base+j*fh
				var wall := tone
				var mat := "plaster"
				if j==0 and public_side:
					wall = Color("cda888") if classic else Color("ddc7a8")
					mat = "cassette"
					if key=="l22":
						wall = tone
						mat = "plaster"
				if classic and j==3:wall=IVORY
				if key=="l22" and public_side and not shop and not stair:
					# Slightly deeper horizontal bands on the pale yellow render.
					for y: float in ([.12,.72,1.32,1.92,2.52] if j==0 else [1.5,2.1,2.66]):
						var gap := .86 if y>.6 and y<2.3 else 0.
						for s: float in ([-1.,1.] if gap>0. else [1.]):
							plane(a,x+gap if s>0. and gap>0. else l,r if s>0. else x-gap,bottom+y,bottom+y+.29,Color("d9bd7e"),"plaster",.012)
				if col[3]=="blank" or (j==0 and (shop or stair)):
					plane(a,l,r,bottom,bottom+fh,wall,mat)
					continue
				var bay: bool = classic and j==3 and public_side and index%5==1 and absf(x)<right-4.1
				var ww := minf(1.47 if not classic else 1.49,span-.588)
				if ww<.842:
					plane(a,l,r,bottom,bottom+fh,wall,mat)
					continue
				var low := bottom+(.168 if stair else .672)
				opening(a,l,r,bottom,bottom+fh,x,low,ww,1.738 if classic else 1.63,wall,mat,1 if classic else 0)
				if bay:
					var z := pos(a,x,bottom,0)
					add_part("slab",z.scaled_local(Vector3(.932,.9,.946)))
					add_part("rail_full",z.scaled_local(Vector3(.902,.914,.94)))
					part(z,Vector3(0,.141,1.026),2.821,.788,.059,toe,"sov_folded")
				if not classic and key!="l22" and j>0 and public_side:
					plane(a,x-ww*.5-.056,x+ww*.5+.056,bottom-.544,bottom+.635,orange,"cassette",.019)
			if not shop and public_side and not classic and key!="l22":
				plane(a,l,r,base+.24,base+.711,toe,"cassette",.017)
				plane(a,l,r,base+fh-.577,base+fh-.283,toe,"cassette",.017)
				part(a,Vector3(l+.149,base,.051),.283,fh-.11,.118,toe,"cassette")
			if index%3==0 and not shop and not stair:grating(a,x,.237,.642,.216)
			index+=1
		if classic:
			for u: float in [left+.418,right-.418]:
				part(a,Vector3(u,base,.053),.825,fh*3.,.158,tone.lightened(.174))
				part(a,Vector3(u,base+fh*3.-.361,.115),1.019,.289,.264,IVORY)
			part(a,Vector3(0,base+fh*3.-.141,.088),w+.274,.154,.242,IVORY)
		part(a,Vector3(0,base+fh-.119,.089),w+.144,.147,.238,IVORY)
		if w>11.:
			downpipe(a,left+.27,high)
			if w>46.:downpipe(a,right-.26,high)
		if public_side:
			for info: Array in RETURN_SHOPS[local_key]:
				_storefront(a,info[0]-shift,info[1],info[2],Color(info[3]),base,fh)
			_corner_accent(a,local_key,w,base,fh,high)
		elif back:
			gas_pipe(a,w,base+1.91,-1)
	t.poly_hip(poly,b.y+high,Color(b.roof),b.rect)
	for q: Transform3D in [f,g]:
		var width: float = b.ks_frame[2] if q==f else wing.ks_frame[2]
		for i in maxi(1,roundi(width/17.9)):
			var x := width*((i+.5)/maxf(1.,roundf(width/17.9))-.5)
			add_part("flue",pos(q,x,high+1.51,.64).scaled_local(Vector3(1.,1.147,1.36)))
	pollards(wing)
	if key=="l45":_tukaya_gate()

func _gate_shop(a: Transform3D,u: float,span: float,h: float,col: Color) -> void:
	var center := pos(a,u,0,.203)
	var arc := PackedVector3Array()
	for i in 18:
		var theta := float(i)*PI/17.
		var dx := span*.5*cos(theta)
		var y := h+.667*sin(theta)
		var upper := center*Vector3(dx,y,.391)
		var lower := center*Vector3(dx,h-.075,.392)
		if i>0:
			var prev := arc[-1]
			var left := Vector3(prev.x,lower.y,prev.z)
			t.quad("enamel",lower,left,prev,upper,col,Rect2(0,0,.51,.681))
		arc.append(upper)
	pipe(arc,.058,col.darkened(.21),"enamel",9)
	part(center,Vector3(0,h-.197,.257),span,.212,.277,col,"enamel")
	for x in [-.418,0.,.418]:
		part(center,Vector3(span*x,h-.548,.351),.054,.356,.076,IVORY,"enamel")

func _corner_accent(a: Transform3D,key: String,w: float,base: float,fh: float,high: float) -> void:
	var side := -1 if key in ["l22","l28","l47","t26","t29"] else 1
	var x := side*(w*.5-1.19)
	var street := "ЛЕНИНГРАДСКАЯ"
	if key.begins_with("t"):street="ТУКАЯ"
	if key=="m2":street="МОРЯКОВА"
	porch_marker(a,street,key.substr(1),x,base+fh-.602,.32)
	match key:
		"m2":
			var g := w*.5-13.
			_wide_gable(pos(a,g,high-.182,.03),12.4,4.5,8.,tone_of(key),Color("8c5041"))
			for dx: float in [g-2.55,g+2.55]:
				part(a,Vector3(dx,base+fh,.066),.42,fh+.2,.2,IVORY)
			part(a,Vector3(g,high-.36,.17),6.1,.15,.42,IVORY)
			part(a,Vector3(g,high-.21,.24),6.5,.1,.58,IVORY)
			for dx: float in [-1.5,1.82]:part(a,Vector3(dx,.1,.24),.34,2.6,.3,Color("c4472f"),"enamel")
			for span: Vector2 in [Vector2(-w*.5,-2.61),Vector2(2.622,w*.5)]:
				barrier(a,span.x,span.y,7.438,"xbar_black")
		"l22":
			barrier(a,-2.67,w*.5,7.76,"xbar_black")
		"l28":
			var center := pos(a,4.264,0,.178)
			roof(pos(center,0,0,1.028),11.86,2.68,3.366,.969,Color("3a7958"),false,IVORY,.246)
			pediment(pos(center,0,3.274,2.617),5.566,1.213,2.971,Color("8e3128"),Color("406d54"))
			letters("АПТЕКА",pos(center,0,3.641,2.691),3.409,.486,IVORY,.046)
			for s: float in [-1.,1.]:
				var p := center*Vector3(5.43*s,0,2.213)
				rod(p,p+U*3.351,.057,GRAPHITE,"enamel",8)
			part(a,Vector3(-w*.5+.735,4.781,.216),1.229,6.873,.419,Color("a63530"),"enamel")
			for i in 6:
				letters("АПТЕКА"[i],pos(a,-w*.5+.736,10.941-i*1.014,.442),.869,.846,IVORY,.039)
		"t26":
			var band := pos(a,-7.68,0,.321)
			awning(pos(band,0,0,.098),12.243,1.083,3.376,Color("3c6057"),true,false,.157)
			shop_strip(pos(band,0,2.77,.223),10.851,.574,"ПОРТ    МАРКЕТ",Color("31584d"),IVORY)
			for panel in [-15.49,-13.21,3.72]:
				part(a,Vector3(panel,.961,.178),1.457,1.354,.08,Color("407962"),"enamel")
				for j in 3:
					part(a,Vector3(panel,1.184+.223*j,.227),1.069,.12,.021,CREAM,"enamel")
			for j in 9:
				var u := -51.92+j*1.813
				window(pos(a,u,.423,.216),1.741,2.372,2,1.69,COFFEE,.275)
			awning(pos(a,-44.7,0,.071),16.934,1.296,2.941,Color("a37943"))
		"t27":
			var shelter := pos(a,21.417,0,.249)
			awning(shelter,9.416,1.967,2.964,Color("893832"),true,false,.207)
			roof(pos(shelter,0,0,.846),9.56,2.126,3.01,.463,Color("9e3b2b"))
			for s: float in [-1.,1.]:
				var pb := shelter*Vector3(s*4.371,-.226,1.74)
				rod(pb,pb+U*3.364,.059,COCOA,"enamel",7)
		"t28":
			var p := pos(a,24.161,0,.317)
			_gate_shop(a,24.161,8.29,3.151,Color("344a3f"))
			for col in [20.147,28.14]:part(p,Vector3(col-24.161,.17,.351),.214,2.992,.216,IVORY)
		"t29":
			for u in [-23.64,-6.71]:
				_gate_shop(a,u,9.26,3.363,Color("d4a135"))
				var p := pos(a,u,0,.412)
				part(p,Vector3(0,2.683,.262),8.884,.824,.541,Color("dbac35"),"cassette")
				var curve := PackedVector3Array()
				for j in 17:
					var x0 := j*.447-3.576
					curve.append(p*Vector3(x0,2.444+.588*cos(x0*.456),.517))
				pipe(curve,.169,IVORY,"enamel",9)
		"l45","l47":
			var cor := pos(a,side*(w*.5-2.37),base+fh*3.,.0)
			part(cor,Vector3(0,-.144,.513),4.886,.216,1.296,IVORY,"stone")
			part(cor,Vector3(0,.064,1.113),4.873,.904,.092,Color("975341"),"sov_folded")
			for s: float in [-1.,1.]:part(cor,Vector3(2.395*s,.063,.547),.098,.912,1.121,Color("975341"),"sov_folded")
			part(cor,Vector3(0,1.002,1.124),4.925,.063,.141,GRAPHITE,"enamel")
			var up := pos(a,side*(w*.5-2.38),high,.016)
			part(cor,Vector3(side*2.445,-.144,-1.813),1.247,.216,4.632,IVORY,"stone")
			part(cor,Vector3(side*2.991,.064,-1.811),.093,.904,4.634,Color("975341"),"sov_folded")
			part(cor,Vector3(side*2.995,1.003,-1.811),.141,.061,4.682,GRAPHITE,"enamel")
			part(up,Vector3(0,-.171,-2.329),4.672,1.966,4.758,Color("e9e3d6"))
			part(up,Vector3(0,1.673,-2.316),5.019,.251,5.166,IVORY)
			for s: float in [-1.,1.]:sill_shadow(pos(up,1.077*s,.231,.062),1.183,1.167)

func tone_of(key: String) -> Color:
	return Color(RENDER["l22" if key=="m2" else key][0])


func _wide_gable(f: Transform3D,w: float,rise: float,d: float,c: Color,metal: Color) -> void:
	# Gable flush with the wall. Boarded eaves stand well out and run level
	# for a short way at both feet.
	var out := .58
	var a := f*Vector3(-w*.5,0,0)
	var b := f*Vector3(w*.5,0,0)
	var top := f*Vector3(0,rise,0)
	t.quad("plaster",a,b,top,top,c,Rect2(0,0,w,rise))
	var run := hypot2(w*.5,rise)
	for s: float in [-1.,1.]:
		var slope := pos(f,s*w*.25,rise*.5,(out-d)*.5).rotated_local(B,-s*atan2(rise,w*.5))
		part(slope,Vector3(0,.05,0),run+.12,.1,d+out,metal,"metal")
		part(slope,Vector3(0,-.07,0),run+.1,.12,d+out,Color("efe9da"),"paint")
		part(slope,Vector3(0,-.16,(d+out)*.5),run+.14,.27,.07,Color("f3efe4"),"enamel")
		var foot := pos(f,s*(w*.5+.62),-.02,out*.5)
		part(foot,Vector3(0,-.06,0),1.5,.2,out+.05,Color("f3efe4"),"enamel")
		part(foot,Vector3(0,.14,-.1),1.56,.07,out+.3,metal,"metal")


func _tukaya_gate() -> void:
	# Two arcs of wrought iron and eight pairs of narrow uprights in
	# front of the alley. The four risers span the original paving.
	var f := Transform3D(Basis(U,.839),Vector3(159.22,12.811,887.08))
	var pink := Color("bd826c")
	var trim := Color("c4947f")
	for i in 4:
		var y := (i+1)*.142
		var z := -.832+.397*i
		var p := pos(f,0,0,z)
		part(p,Vector3(0,-.342,.183),21.382,.342+y,.414,Color("a18f82"),"stone")
		part(p,Vector3(0,y-.046,-.016),21.421,.051,.081,Color("c4b8aa"),"stone")
		t.add_deck(pos(p,0,0,.181),21.441,.419,p.origin.y+y)
	var top := pos(f,0,.568,.932)
	part(top,Vector3(0,-.923,4.416),21.508,.927,9.235,pink,"stone")
	t.add_deck(pos(top,0,0,4.416),21.489,9.213,top.origin.y)
	for s: float in [-1.,1.]:
		var wall := pos(top,s*11.929,0,3.231)
		part(wall,Vector3(0,-1.471,.238),2.431,1.476,7.339,trim,"stone")
		t.add_deck(pos(wall,0,0,.236),2.431,7.334,wall.origin.y)
		for j in 3:
			part(top,Vector3(s*10.813,-.797,-1.363+j*.528),.36,.636+j*.091,.536,pink,"stone")
	var axis := pos(top,-.593,0,.487)
	var start := -.285
	var arc_length := 2.572
	for j in 8:
		var theta := start-j*arc_length/7.
		var dir := Vector2(cos(theta),-sin(theta))
		for r: float in [7.409,8.396]:
			var p := axis*Vector3(dir.x*r,0,dir.y*r)
			rod(p,p+U*4.479,.083,SMOKE,"enamel",9)
			rod(p,p+U*.407,.151,GRAPHITE,"enamel",10,.119)
			ring(p+U*.382,U,.122,.028,BRASS,"steel",8,5)
			ring(p+U*3.636,U,.094,.021,BRASS,"steel",8,5)
			ball(p+U*4.548,Vector3(.069,.119,.069),SMOKE,"enamel",7)
			obstacle(p,.122,8)
		for h: float in [3.76,4.186]:
			rod(axis*Vector3(dir.x*7.346,h,dir.y*7.346),axis*Vector3(dir.x*8.478,h,dir.y*8.478),.047,SMOKE,"enamel",6)
	for r: float in [7.409,8.396]:
		for i in 42:
			var a := start-i*arc_length/42.
			var b := start-(i+1)*arc_length/42.
			var p := axis*Vector3(r*cos(a),3.776,-r*sin(a))
			var q := axis*Vector3(r*cos(b),3.776,-r*sin(b))
			for y: float in [.0,.41]:rod(p+U*y,q+U*y,.071,SMOKE,"enamel",6,-1,false)
			rod(p,q+U*.41,.017,GRAPHITE,"enamel",5,-1,false)
			rod(p+U*.41,q,.017,GRAPHITE,"enamel",5,-1,false)
			rod(p,p+U*.41,.021,SMOKE,"enamel",5,-1,false)
	var rows := []
	for s: float in [-1.,1.]:
		add_lamp(rows,pos(top,s*11.84,0,4.72))
		for d in [20.,37.]:
			add_lamp(rows,ground_frame(f,s*8.438,d))
	t.many(t.shape(twin_lamp),rows,[],325)
