extends "res://game/streets/kuibysheva_homes.gd"
## Early two- and three-storey streets, corner wings and public buildings.

const CLASSIC := {
	# render, plinth, belt and reveals, floor height
	"k14":["e5cb8e","877867","e6d39c",3.41],
	"k16":["d5bb71","7d5f52","dfcc98",3.31],
	"k21":["dedcd3","a9a69c","eceae2",3.25],
	"k22":["e6d6a0","56463d","eee7d2",3.64],
	"k24":["d9d3a8","857b65","ede4cb",3.69],
	"k26":["d8b974","7d7161","debf7f",3.29],
	"k31":["aed8c8","68645a","f0eadd",3.33],
	"s7": ["dfbf7d","73604b","e7c889",3.31],
	"s9": ["d4b578","806c58","e5d6b7",3.31],
	"s11":["e3c98f","816655","f1e7d4",3.32],
	"s12":["d49f83","7c5743","e4b89d",3.43],
	"s18":["d9d3c4","664d44","e8e1d4",3.79],
	"s32":["d2b192","615c5a","ece8df",3.39],
	"s34":["cd8770","b08677","eae0cb",3.63],
	"s36":["d18c6c","b1785c","e5c592",3.65],
}
const DOORS := {
	"k14":[-8.67,4.84],"k22":[-2.88,7.41],"k24":[-9.47,5.28],"s32":[-6.86,11.67]
}

func historic(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var poly := outline(b)
	if key=="k21" and model_sites.has("l13"):
		var union := Geometry2D.merge_polygons(poly,outline(model_sites.l13))
		if union.size()==1:poly=union[0]
		if not Geometry2D.is_polygon_clockwise(poly):poly.reverse()
	t.block(poly)
	var finish: Array = CLASSIC[key]
	var wall := Color(finish[0])
	var plinth := Color(finish[1])
	var trim := Color(finish[2])
	var fh: float = finish[3]
	var base := 1.072 if key=="s32" else .737
	if key=="k21":base = .385
	var high := base+int(b.lv)*fh+.415
	var fronts := elevations(poly,b.y)
	var stairs: Array = DOORS.get(key,b.ks_doors)
	var assigned := {}
	for u: float in stairs:
		var distance := INF
		var candidate := -1
		var x := 0.
		var ref := f*Vector3(u,0,-b.ks_frame[3]*.43)
		for j in fronts.size():
			var e: Transform3D = fronts[j][0]
			var width: float = fronts[j][1]
			if e.basis.z.dot(f.basis.z)>-.71 or width<4.:continue
			var local := e.affine_inverse()*ref
			var shift := clampf(local.x,-width*.5+1.588,width*.5-1.588)
			var score := hypot2(shift-local.x,local.z)
			if score<distance:
				candidate=j
				distance=score
				x=shift
		if candidate!=-1:assigned.get_or_add(candidate,[]).append(x)
	for i in fronts.size():
		var edge: Transform3D = fronts[i][0]
		var width: float = fronts[i][1]
		var along := edge.basis.z.dot(f.basis.z)
		var turn := edge.basis.z.dot(f.basis.x)
		var front := along>.902 and width>float(b.ks_frame[2])*.731
		var living := key in ["k14","k16","k26","k31","s7","s9","s11","s12","s32"]
		var west := key=="s34" and (turn<-.92 or along<-.92)
		var facing := Color("e2cc9c") if west else wall
		watertable(edge,width,base,Color("937e62") if west else plinth)
		var ground := wall
		if key=="k22":ground=Color("908577") if front else Color("c9b58e")
		if key=="k24":ground=Color("d8c8a9")
		if key=="s32":ground=Color("c2ab96")
		if key=="s34":ground=Color("e2c99a") if west else Color("ca9280")
		if key=="s36":ground=Color("d08b67")
		plane(edge,-width*.5,width*.5,base,base+fh,ground)
		plane(edge,-width*.5,width*.5,base+fh,high,facing)
		cornice(edge,width,high,trim,key in ["k22","k24","s18","s11","s32"])
		if key in ["s32","s34","s36","s18","k22","k24"] and not west:
			var height := .263 if key in ["s32","s34","s36"] else .144
			part(edge,Vector3(0,base+fh-.057,.043),width+.135,height,.118,trim)
			if key=="s32":
				part(edge,Vector3(0,base+fh-.716,.034),width+.135,.198,.081,trim)
		if width>8.:downpipe(edge,width*.5-.392,high)
		if width<2.8:continue
		if key=="k22" and _junction_face(edge,width,base,fh,trim):continue
		if front and key in ["k14","s32"]:
			projecting_bay(edge,width,key,base,fh,high,wall,trim,Color(b.roof))
		elif front and key in ["k22","k24"]:
			arches(edge,width,key,base,fh,high,wall,trim,Color(b.roof))
		elif front and key in ["k16","s7","s9","k26"]:
			ochre(edge,width,key,base,fh)
		elif key=="k24" and along<-.94 and (f.affine_inverse()*edge.origin).z < -8.:
			salon(edge,width,base,fh)
		elif key=="k21":
			corner_face(edge,width,base,fh,front,turn<-.82)
		elif key=="s34" and turn<-.92 and width>12.:
			_college_door(edge,width,base,fh)
		elif key=="k31" and (along<-.9 or turn>.9):
			_mint(edge,width,base,fh,trim,along<-.9)
		elif key=="s11" and turn>.84:
			pharmacy(edge,width,base,fh,trim)
		else:
			var n := maxi(1,roundi(width/(3.21 if living else 3.725)))
			var spacing := width/n
			var positions: Array = assigned.get(i,[])
			for x: float in positions:
				t.blocks.stairwell(pos(edge,x,0,.099),true)
				flight(pos(edge,x,0,.163),2.521,1.04,1,.153,CONCRETE,false)
				awning(pos(edge,x,0,.059),2.56,1.51,2.978,COPING,false,false,.103)
				sill_shadow(pos(edge,x,base+fh+.39,.013),1.512,1.932)
			for j in n:
				var u := (j+.5)*spacing-width*.5
				var skip := false
				for x: float in positions:
					if absf(x-u)<1.852:skip=true
				if skip:continue
				var ww := 1.44 if living else 1.803
				for level in int(b.lv):
					var y := base+fh*level+.677
					var public_ := key in ["s18","s34","s36"]
					var open := pos(edge,u,y,.016)
					if key=="s12" and front and absf(u+4.8)<2.13 and level==0:continue
					if public_:
						window(open,ww,1.972,3,1.391,IVORY)
						if level==0:bars(open,ww,1.972)
					else:
						sill_shadow(open,ww,1.792 if key=="k31" else 1.856)
					if key in ["k31","s11","k14"]:
						part(edge,Vector3(u,y+1.831,.091),ww+.293,.154,.193,trim)
				if key=="s34" and along<-.92 and j>0 and j%2==1:
					part(edge,Vector3(u-spacing*.5,base,.027),.963,high-base-.464,.097,Color("c49f76"),"plaster")
				elif key in ["s34","s36","s18"] and j>0 and not west:
					var item := u-spacing*.5
					var field := .251 if key=="s18" else .583
					part(edge,Vector3(item,base,.022),field,high-base-.47,.093,trim)
				if j%2==1 and key!="s18":grating(edge,u,.286)
			if key=="k31":
				gas_pipe(edge,width,base+fh-.28,-1)
				if width>16.:add_cooler(edge,1.451,base+2.403)
		if front and key=="s12":
			entry(pos(edge,-4.8,0,.051),2.812,BURGUNDY,3,1.5)
			shop_strip(pos(edge,-4.8,2.995,.142),6.31,.619,"ПРОДУКТЫ",BURGUNDY,IVORY)
		if front and key=="s18":
			barrier(edge,-width*.5-.481,width*.5+.369,5.849)
		if key=="s34" and turn>.92:
			barrier(edge,-width*.5+.166,width*.5-.114,3.678,"iron")
		if key=="s36" and along>.92:
			barrier(edge,-width*.5+.296,width*.5-.368,5.269,"iron")
		if front and key in ["k14","k16","k26","s7","s9","k31"]:
			var street := "КУЙБЫШЕВА" if key.begins_with("k") else "ШАШИНА"
			porch_marker(edge,street,key.substr(1),-width*.5+.934,2.86)
	if key=="k21":joined_roof(f,high,Color(b.roof))
	elif b.poly.is_empty():
		var w: float = b.ks_frame[2]
		var d: float = b.ks_frame[3]
		roof(f,w,d,high,minf(d*.195,2.81),Color(b.roof),true,wall,.43)
		for s: float in [-1.,1.]:
			add_part("ventilator",pos(f,s*w*.232,high+1.415,-.68))
	else:
		if key!="s34":t.poly_hip(poly,b.y+high,Color(b.roof),b.rect)
		if key=="s34":
			# Steep hips over the street wing and its two rear ends (av_kt11, sv34).
			for v: Array in [[-519.4,839.9,38.7,13.6,4.7,0.],[-506.2,842.,18.6,12.2,4.1,PI*.5],[-533.9,841.3,16.2,9.9,3.4,PI*.5]]:
				var c := f.affine_inverse()*Vector3(v[0],f.origin.y,v[1])
				roof(pos(f,c.x,0,c.z,v[5]),v[2],v[3],high,v[4],Color(b.roof),true,wall,.5)
			for x: float in [-13.84,-5.724,6.826,14.116]:
				var c := pos(f,x,high+3.,-.906)
				part(c,Vector3.ZERO,.951,2.369,.772,Color("345896"),"metal")
				part(c,Vector3(0,2.343,0),1.024,.119,.869,Color("294782"),"metal")

# Rear and north-eastern side of Leningradskaya 37 on the winter picture.
func _mint(f: Transform3D,w: float,base: float,fh: float,trim: Color,rear: bool) -> void:
	var places := [w*.06,w*.26,w*.41] if rear else [-w*.12,w*.2]
	for u: float in places:
		sill_shadow(pos(f,u,base+fh+.68,.016),1.12,1.72)
		part(f,Vector3(u,base+fh+2.42,.07),1.3,.13,.16,trim)
	for i in places.size():
		var u: float = places[i]
		if i==0:
			# Roller shutter.
			part(f,Vector3(u,base+.5,.05),1.36,1.95,.1,Color("dfe4e0"),"sov_folded")
			part(f,Vector3(u,base+2.4,.09),1.46,.24,.2,Color("e9ece8"),"enamel")
		elif rear:
			sill_shadow(pos(f,u,base+.68,.016),1.12,1.6)
	if rear:
		add_cooler(f,w*.16,base+fh*2.-1.)
		add_cooler(f,w*.19,base+1.4)
	else:
		var door := -w*.36
		part(f,Vector3(door,.1,.04),1.05,2.15,.09,Color("3f7f63"),"enamel")
		flight(pos(f,door,0,.05),1.6,.6,1,.1,CONCRETE,false)
		gas_pipe(f,w,base+fh+.6,-1)
		# The branch comes round the corner and drops in a loop beside it.
		var y := base+fh+.6
		var x := w*.5-1.2
		pipe([f*Vector3(x,y,.17),f*Vector3(x,1.45,.17),f*Vector3(x+.33,1.45,.17),f*Vector3(x+.33,y-1.1,.17)],.05,GAS,"enamel",8)
		pipe([f*Vector3(x-1.1,y,.17),f*Vector3(x-1.1,y-1.,.17),f*Vector3(x-.3,y-1.,.17),f*Vector3(x-.3,y-1.6,.17)],.04,GAS,"enamel",7)

func _junction_face(_f: Transform3D,_w: float,_base: float,_fh: float,_trim: Color) -> bool:
	return false # see kuibysheva_junction.gd

func _college_door(f: Transform3D,w: float,base: float,fh: float) -> void:
	# Western end seen from Kutuzova 11/34. The street-facing side on
	# Shashina has salmon panels, while this elevation is warm ochre.
	var center := -.364
	for s: float in [-1.,1.]:
		var u := s*w*.31
		for i in 2:
			var a := pos(f,u,base+fh*i+.666,.054)
			window(a,1.581,1.981,3,1.556,MILK)
			if i==0:bars(a,1.581,1.981)
	entry(pos(f,center,0,.165),2.614,Color("3c659a"),4,1.447,Color("665347"),true,0.,false,1.68)
	var e := pos(f,center,base+fh+.03,.062)
	sill_shadow(pos(e,0,.093,.017),1.674,2.462)
	part(e,Vector3(0,-.226,.716),3.977,.252,1.624,IVORY,"stone")
	part(e,Vector3(0,.004,1.449),3.832,1.186,.097,Color("2961ab"),"metal")
	part(e,Vector3(0,1.182,1.448),3.939,.077,.156,Color("254d88"),"enamel")
	for s: float in [-1.,1.]:
		part(e,Vector3(1.879*s,0,.766),.102,1.187,1.459,Color("2b5795"),"metal")
		part(e,Vector3(1.879*s,1.181,.768),.131,.077,1.558,Color("254d88"),"enamel")
		var q := pos(e,s*1.479,-.777,.657)
		part(q.rotated_local(R,-.697),Vector3(0,-.083,0),.167,.211,1.648,IVORY,"stone")
	for i in 19:
		part(e,Vector3((i-9)*.199,.055,1.508),.025,1.104,.031,Color("4273b7"),"enamel")
	porch_marker(f,"КУТУЗОВА","11",w*.5-1.071,2.719)

func cornice(f: Transform3D,w: float,top: float,c: Color,formal: bool) -> void:
	part(f,Vector3(0,top-.175,.114),w+.354,.189,.281,c)
	if formal:
		part(f,Vector3(0,top-.461,.047),w+.178,.117,.143,c.darkened(.063))
		part(f,Vector3(0,top-.296,.079),w+.237,.143,.206,c)

func bars(f: Transform3D,w: float,h: float) -> void:
	var n := maxi(3,roundi(w/.188))
	for j in n+1:
		part(f,Vector3(w*(float(j)/n-.5),-.048,.176),.017,h+.087,.024,GRAPHITE,"enamel")
	for y: float in [.111,h*.5,h-.097]:
		part(f,Vector3(0,y,.19),w+.071,.022,.031,GRAPHITE,"enamel")

func _sixteen(f: Transform3D,w: float,base: float,fh: float) -> void:
	# Distances from the left corner, read off the panorama of May 2025.
	var o := -w*.5
	for a: float in [2.45,5.3,8.15,10.6,12.05,14.3,15.85,18.05,20.75,23.6]:
		sill_shadow(pos(f,o+a,base+.703,.032),1.12,1.62)
	for a: float in [2.45,8.15,14.45,16.35,18.6,23.6]:
		sill_shadow(pos(f,o+a,base+fh+.721,.032),1.1,1.62)
	var brown := Color("55362f")
	for spec: Array in [[5.25,2.2,false],[11.65,3.1,true],[15.3,3.6,false],[21.2,2.2,false]]:
		var bay := pos(f,o+spec[0],base+fh-.113,.022)
		var width: float = spec[1]
		part(bay,Vector3(0,-.116,.5),width+.12,.171,1.12,TAUPE,"stone")
		part(bay,Vector3(0,0,.99),width,1.062,.09,brown,"metal")
		for s: float in [-1.,1.]:
			part(bay,Vector3(s*(width*.5-.04),0,.5),.08,1.062,.98,brown,"metal")
		if spec[2]:
			window(pos(bay,0,1.043,.93),width-.097,1.62,5,1.25,IVORY)
			for s: float in [-1.,1.]:
				window(pos(bay,s*(width*.5-.067),1.043,.5,s*PI*.5),.92,1.62,2,1.25)
			part(bay,Vector3(0,2.68,.5),width+.18,.1,1.2,COPING,"metal")
		else:
			if width<3.:sill_shadow(pos(bay,0,.053,.011),1.05,2.3)
			part(bay,Vector3(0,1.043,.99),width+.06,.06,.13,GRAPHITE,"enamel")
	for a: float in [4.,12.,20.]:grating(f,o+a,.293)

func ochre(f: Transform3D,w: float,key: String,base: float,fh: float) -> void:
	if key=="k16":
		_sixteen(f,w,base,fh)
		return
	var count := 12
	var pitch := (w-1.417)/count
	var boxes := [1,4,7,10]
	if key in ["s7","s9"]:boxes = [1,9]
	for i in count:
		var u := (i-(count-1)*.5)*pitch
		sill_shadow(pos(f,u,base+.703,.032),1.211,1.696)
		if i not in boxes:
			sill_shadow(pos(f,u,base+fh+.721,.032),1.181,1.694)
		else:
			var bay := pos(f,u,base+fh-.113,.022)
			var width := 2.91 if i not in [4,7] else 4.366
			var closed := i==4 or key=="s9" and i==9
			part(bay,Vector3(0,-.116,.591),width+.205,.171,1.39,TAUPE,"stone")
			part(bay,Vector3(0,0,1.149),width,1.062,.116,Color("5f423b"),"metal")
			for s: float in [-1.,1.]:
				part(bay,Vector3(s*(width*.5-.043),0,.613),.094,1.068,1.132,Color("624740"),"metal")
			if closed:
				window(pos(bay,0,1.043,1.067),width-.097,1.798,5,1.39,Color("d9d3ba"))
				for s: float in [-1.,1.]:
					window(pos(bay,s*(width*.5-.067),1.043,.568,s*PI*.5),1.116,1.793,2,1.371)
				part(bay,Vector3(0,2.855,.58),width+.18,.115,1.446,COPING,"metal")
			else:
				sill_shadow(pos(bay,0,.053,.011),1.121,2.372)
				part(bay,Vector3(0,1.043,1.15),width+.073,.079,.161,GRAPHITE,"enamel")
		if i%4==0:grating(f,u,.293)
	if key=="k26":
		entry(pos(f,-3.734,0,.143),2.64,Color("794640"),3,1.391)
		part(f,Vector3(-6.363,1.636,.173),1.943,1.028,.137,Color("875347"))
		part(f,Vector3(-6.363,1.745,.244),1.91,.091,.069,IVORY)

func projecting_bay(f: Transform3D,w: float,key: String,base: float,fh: float,top: float,
		wall: Color,trim: Color,rc: Color) -> void:
	var pale := key=="s32"
	# No 14: bay and gable measured on the panorama of May 2025.
	var cx := -6.49 if pale else 4.2
	var half := 2.373 if pale else 2.5
	var face := pos(f,cx,0,0)
	var a := [Vector2(-half,0),Vector2(-1.168,.934),Vector2(1.168,.934),Vector2(half,0)]
	for i in 3:
		var from: Vector2 = a[i]
		var to: Vector2 = a[i+1]
		var along := from.direction_to(to)
		var mid := (from+to)*.5
		var edge := pos(face,mid.x,0,mid.y,-along.angle())
		var width := from.distance_to(to)
		watertable(edge,width,base,Color("615c5a") if pale else Color("887864"))
		plane(edge,-width*.5,width*.5,base,top-.475,wall)
		part(edge,Vector3(0,top-.621,.06),width+.158,.141,.231,trim)
		part(edge,Vector3(0,top-.413,.068),width+.161,.079,.223,rc,"metal")
		if pale:
			for y: float in [base+fh-.713,base+fh-.056]:
				part(edge,Vector3(0,y,.028),width+.076,.198,.091,trim)
		for j in 2:
			var wy := base+j*fh+.662
			var ww := 1.483 if i==1 else .691
			sill_shadow(pos(edge,0,wy,.036),ww,1.76)
		t.rail(Town.v2(face*Vector3(from.x,0,from.y)),Town.v2(face*Vector3(to.x,0,to.y)))
	part(face,Vector3(0,top-.451,.427),2.618,.121,1.083,rc,"metal")
	pediment(pos(face,0,top-.035,.199),9.523 if pale else 8.2,2.472 if pale else 3.7,4.31 if pale else 6.4,wall,rc)
	var eye := .971 if pale else 1.52
	rod(face*Vector3(0,top+eye,.21),face*Vector3(0,top+eye,.276),.448,trim,"stone",24)
	rod(face*Vector3(0,top+eye,.279),face*Vector3(0,top+eye,.297),.322,
			Color("674b36") if not pale else Color("9b8772"),"enamel",24)
	for s: float in [-1.,1.]:
		var span := w*.5-s*cx-half-.352
		var count := maxi(1,roundi(span/3.122))
		for j in count:
			var x := cx+s*(half+span*(j+.5)/count)
			for k in 2:
				if pale and absf(x-10.02)<1.831 and k==0:continue
				sill_shadow(pos(f,x,base+.681+k*fh,.027),1.483,1.763)
			if j%3==0:grating(f,x,.396)
	if pale:
		entry(pos(f,10.02,0,.052),2.917,Color("334f79"),4,1.71)
		balcony(pos(f,10.53,base+fh-.097,0),3.22,INDIGO,"closed",true,1.039,3.13)
		porch_marker(f,"ШАШИНА","32",13.061,2.427)
		barrier(f,-w*.5-.511,6.91,5.636,"iron")
		barrier(f,13.647,w*.5+1.164,5.636,"iron")

func corner_face(f: Transform3D,w: float,_base: float,_fh: float,front: bool,side: bool) -> void:
	# Kuybysheva 21 and Lenina 13 are one smooth pale house. Openings are
	# measured from the street corner on the panoramas of May 2025; the wing
	# on Lenina mirrors the first bays. Its far half is estimated.
	var frame := Color("625e53")
	var wide := []
	var slim := []
	if front or side:
		var s := 1. if front else -1.
		for a: float in [2.75,6.6,10.45,14.6,18.55,22.5,26.5,30.4]:
			if a<w-1.2:wide.append(s*(a-w*.5))
		slim = [s*(8.55-w*.5),s*(12.33-w*.5)]
	else:
		var n := maxi(2,roundi(w/3.95))
		for i in n:wide.append(w*((i+.5)/n-.5))
	for u: float in wide:
		var low := pos(f,u,.52,.05)
		window(low,1.63,1.8,2,1.35,frame)
		bars(low,1.63,1.8)
		window(pos(f,u,4.52,.035),1.66,1.82,2,1.3,IVORY)
	for u: float in slim:
		var low := pos(f,u,.52,.05)
		window(low,.47,1.8,1,1.35,frame)
		bars(low,.47,1.8)
	if front or side:
		var x := (10.45-w*.5)*(1. if front else -1.)
		pediment(pos(f,x,7.3,.42),6.6,4.35,5.6,Color("ebe9e1"),Color("3d8a66"))
		# Deep white eaves along both slopes.
		for s: float in [-1.,1.]:
			var slope := pos(f,x+s*1.65,7.3+2.175,.42).rotated_local(B,-s*atan2(4.35,3.3))
			part(slope,Vector3(0,-.21,.26),5.5,.13,.62,IVORY)
	if front:
		var u := 4.33-w*.5
		doors(pos(f,u,.09,.095),1.1,2.02,1,Color("8b8d8a"),.3,1.8)
		flight(pos(f,u,0,.131),1.7,.7,1,.09,CONCRETE,false)
		# The board is legible only as pale lines on faded teal.
		part(f,Vector3(5.2-w*.5,3.02,.06),3.05,.47,.07,Color("7da39c"),"enamel")
		for j in 2:
			part(f,Vector3(5.2-w*.5,3.15+j*.15,.1),2.3-.35*j,.05,.02,IVORY)

func joined_roof(f: Transform3D,h: float,c: Color) -> void:
	# Two bisecting hips share a single valley at the inner corner.
	# There is no wall, cap or window on the diagonal OSM seam.
	var p := pos(f,0,h,0)
	var a := p*Vector3(-15.437,0,6.657)
	var b := p*Vector3(15.415,0,6.657)
	var d := p*Vector3(15.415,0,-6.654)
	var e := p*Vector3(-1.456,0,-6.654)
	var k := p*Vector3(-1.522,0,-27.087)
	var m := p*Vector3(-15.354,0,-27.087)
	var join := p*Vector3(-8.369,5.1,.009)
	var ridge := p*Vector3(8.739,5.1,0)
	var tip := p*Vector3(-8.369,5.1,-20.347)
	for r: Array in [[a,b,ridge,join],[b,d,ridge,ridge],[d,e,join,ridge],
					 [e,k,tip,join],[k,m,tip,tip],[m,a,join,tip]]:
		t.quad("metal",r[0],r[1],r[2],r[3],c,Rect2(0,0,r[0].distance_to(r[1]),7.091))
		rod(r[0],r[1],.061,c.lightened(.139),"enamel",7)
	for r: Array in [[a,join],[b,ridge],[d,ridge],[e,join],[k,tip],[m,tip],[join,ridge],[join,tip]]:
		rod(r[0],r[1],.073,c.lightened(.157),"steel",7)
	part(p,Vector3(0,-.116,0),30.829,.112,13.254,IVORY)
	part(p,Vector3(-8.471,-.111,-16.758),13.742,.111,20.646,IVORY)
	add_part("ventilator",pos(f,-8.51,h+4.55,-14.58))
	add_part("ventilator",pos(f,2.898,h+4.39,.484))

func arcade(f: Transform3D,w: float,h: float,c: Color,advert := false) -> void:
	var r := w*.5
	var bar := h-r
	var tint := Color(.044,dice.randf(),dice.randf())
	var cherry := Color("b82e3b")
	if advert:
		tint = cherry
		plane(f,-r,r,0,bar,cherry,"enamel")
		for i in 3:
			part(f,Vector3(0,.271+i*.527,.012),1.83-.237*i,.036,.034,IVORY)
		letters("ПИЦЦА",pos(f,0,bar+.374,.046),1.033,.283,IVORY,.027)
		letters("РОЛЛЫ",pos(f,0,bar+.109,.051),.826,.129,IVORY,.019)
	else:pane(f,w,bar)
	var center := f.origin+U*bar
	for ix in 18:
		var a := ix*PI/18.
		var e := (ix+1)*PI/18.
		var p := f.basis.x*cos(a)+U*sin(a)
		var q := f.basis.x*cos(e)+U*sin(e)
		t.quad("enamel" if advert else "glazing",center,center+p*r,center+q*r,center,tint,Rect2(0,0,1,1))
		t.quad("paint",center+p*r,center+p*(r+.181),center+q*(r+.181),center+q*r,c,Rect2(0,0,.18,.21))
		if not advert and ix%3==0:rod(center+f.basis.z*.046,center+p*r+f.basis.z*.046,.026,c,"enamel",6)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(r+.082),0,.017),.16,bar+.075,.143,c)
		part(f,Vector3(s*r,bar-.069,.029),.437,.143,.236,c)
	for i in 5:part(f,Vector3(r*(i-2)*.5,0,.046),.071,bar,.081,IVORY,"enamel")
	for y: float in [.031,bar*.61,bar]:part(f,Vector3(0,y,.071),w+.062,.073,.085,IVORY,"enamel")
	part(f,Vector3(0,h-.031,.025),.349,.303,.214,c)

func arches(f: Transform3D,w: float,key: String,base: float,fh: float,top: float,
		wall: Color,trim: Color,rc: Color) -> void:
	var south := key=="k24"
	var u := 8.1 if south else -8.3
	var width := (w-1.11)/10.
	if south:
		# Uneven squares of pale and pinkish facing up to the window sills.
		for i in 24:
			var a := -w*.5+w*i/24.
			var tone: Color = [Color("cdbca4"),Color("b9ad98"),Color("c2a08c")][(i*7+i/3)%3]
			plane(f,a,a+w/24.,base,1.72,tone,"stone",.012)
	else:
		# Dark ground floor by the shops, ochre with pale green arches further on.
		plane(f,.9,w*.5,base,base+fh-.02,Color("d2ae6d"),"plaster",.012)
	for i in 10:
		var x := (i-4.5)*width
		if (x<u-2.37 if south else x>u+2.37):
			arcade(pos(f,x,.437,.089),2.437,3.127,Color("a3bfb6") if not south and x>.9 else trim,not south and i==3)
		elif absf(x-u)>2.34:
			window(pos(f,x,1.274,.053),1.727,1.961,3,1.413,IVORY)
		for j: int in [1,2]:
			var y := base+j*fh+.521
			var a := pos(f,x,y,.048)
			sill_shadow(a,1.679,1.988)
			for s: float in [-1.,1.]:
				part(a,Vector3(.899*s,-.056,-.004),.114,2.164,.127,trim)
			part(a,Vector3(0,1.999,.063),1.949,.155,.237,trim)
			if not south and j==2:part(a,Vector3(0,-1.11,-.03),1.72,1.02,.05,Color("d3a869"))
			if absf(x-u)>2.4 and j==2:
				part(a,Vector3(0,2.145,.073),2.183,.086,.291,trim)
		if i%2==1 and absf(x-u)>3.06:
			part(f,Vector3(x+width*.498,base+fh,.033),.324,2.*fh,.126,trim)
	for s: float in [-1.,1.]:
		for offset in [2.26,3.344]:
			var a := pos(f,u+s*offset,base+fh,.034)
			part(a,Vector3.ZERO,.364,2.*fh+.13,.237,trim)
			for y: float in [.177,fh-.069,2.*fh-.189]:
				part(a,Vector3(0,y,.093),.619,.216,.315,trim)
			part(a,Vector3(0,fh+.164,.059),.487,1.018,.233,trim)
	var ledge := pos(f,u,base+fh*2.,.051)
	part(ledge,Vector3(0,-.237,.53),3.533,.242,1.473,trim)
	for s: float in [-1.,1.]:
		var brace := pos(ledge,s*1.14,-.948,.293).rotated_local(R,-.734)
		part(brace,Vector3.ZERO,.316,.242,1.238,trim,"stone")
		part(ledge,Vector3(s*1.613,0,.563),.247,1.002,1.225,trim)
	for i in 11:
		var x := (i-5)*.251
		lathe(pos(ledge,x,.04,1.083),[Vector2(.095,0),Vector2(.074,.131),Vector2(.105,.282),
				Vector2(.057,.538),Vector2(.053,.761),Vector2(.088,.799)],trim,"stone",7)
	part(ledge,Vector3(0,.841,1.078),3.591,.136,.312,trim)
	pediment(pos(f,u,top-.161,.146),12.081,2.027,3.045,wall,rc)
	var rosette := f*Vector3(u,top+.563,.229)
	rod(rosette,rosette+f.basis.z*.149,.517,trim,"stone",22)
	ring(rosette+f.basis.z*.151,f.basis.z,.482,.065,trim.darkened(.142),"stone",24,6)
	for i in 14:
		var ring_x := f.basis.x*cos(TAU*i/14.)+U*sin(TAU*i/14.)
		ball(rosette+ring_x*.308+f.basis.z*.163,Vector3.ONE*.083,trim,"stone",6)
	if south:
		# The doorway is closed with a pale panel.
		part(f,Vector3(u,.212,.05),2.086,2.62,.09,Color("bdb39f"),"enamel")
		flight(pos(f,u,0,0),3.444,1.167,1,.174,CONCRETE,false)
		shop_strip(pos(f,u+4.5,2.988,.163),5.4,.741,"ПАРИКМАХЕРСКАЯ",Color("5f9d9c"),IVORY)
	else:
		part(f,Vector3(u,-.042,.157),3.211,3.846,.31,Color("4e4844"),"cassette")
		doors(pos(f,u,.154,.343),1.624,2.553,2,GRAPHITE,.377,2.037)
		shop_strip(pos(f,u,2.782,.49),2.717,.793,"NINJA",SMOKE,IVORY)
		flight(pos(f,u,0,.311),2.887,1.137,1,.155,CONCRETE,false)
		var second := pos(f,u-4.571,0,.035)
		entry(second,3.405,GRAPHITE,2,1.312,GRAPHITE)
		shop_strip(pos(second,0,3.047,1.765),5.839,.537,"КОСМЕТИКА",GRAPHITE,IVORY)

func pharmacy(f: Transform3D,w: float,base: float,fh: float,trim: Color) -> void:
	var n := maxi(3,roundi(w/3.664))
	for i in n:
		var u := w*((i+.5)/n-.5)
		sill_shadow(pos(f,u,base+fh+.708,.024),1.721,1.903)
		if i<2 or i>4:sill_shadow(pos(f,u,base+.629,.032),1.66,1.863)
		if i==1 or i==n-2:
			var p := pos(f,u,base+.073,.952)
			part(p,Vector3(0,0,-.495),3.983,fh*2.,1.089,Color("e0cba9"))
			for j in 2:
				window(pos(p,0,j*fh+.531,.063),1.551,1.823,2,1.402,trim)
			part(p,Vector3(0,fh*2.,-.392),4.371,.136,1.418,trim)
	var d := pos(f,-w*.5+3.46*w/n,0,.099)
	part(d,Vector3(0,-.388,.169),9.628,4.212,.369,Color("a48674"),"cassette")
	part(d,Vector3(0,1.042,.337),9.723,1.688,.092,Color("536967"),"cassette")
	for s: float in [-1.,1.]:
		window(pos(d,s*2.569,.897,.409),1.462,1.992,2,1.396)
	entry(pos(d,0,0,.398),2.482,LEAF,2,1.294,Color("275345"),false,0.,false,1.203)
	shop_strip(pos(d,2.576,3.049,.518),4.206,.612,"АПТЕКА",Color("9da49b"),Color("aa322c"))
	porch_marker(d,"ШАШИНА","11",4.076,4.163,.464)


func salon(f: Transform3D,w: float,base: float,fh: float) -> void:
	# Entrance in the return facing the yard, seen in the hairdresser's photos.
	var cocoa := Color("644c40")
	var beige := Color("dab376")
	var ink := Color("203058")
	var cream := Color("e6d3ac")
	var g := pos(f,.76,0,.065)
	var top := base+fh
	plane(f,-w*.5,w*.5,.621,top-.209,beige,"plaster",.038)
	watertable(f,w,.659,cocoa)
	gas_pipe(f,w,top-.402)
	for j in 2:
		for x in [-2.434,-.168,2.369]:
			sill_shadow(pos(f,x,top+.473+j*fh,.026),1.277,1.862)
	var near := pos(g,-2.36,1.215,.041)
	window(near,1.264,1.552,2,1.256,IVORY)
	part(near,Vector3(0,1.382,.114),1.347,.264,.127,PUTTY,"metal")
	part(near,Vector3(0,1.677,.161),1.415,.163,.286,MILK)
	flight(g,2.692,1.817,1,.161,cocoa,false)
	part(g,Vector3(1.397,-.361,.922),.281,1.237,2.047,cocoa,"stone")
	part(g,Vector3(1.401,.842,.932),.327,.066,2.154,PUTTY,"stone")
	rect(pos(g,1.395,0,.931),.277,2.122)
	part(g,Vector3(0,.162,.065),1.293,2.371,.136,SMOKE,"enamel")
	part(g,Vector3(0,.206,.139),1.207,2.265,.042,ink,"enamel")
	part(g,Vector3(-.442,1.108,.198),.195,.049,.107,ALU,"steel")
	part(g,Vector3(-1.293,1.718,.038),.523,.632,.064,cream,"enamel")
	for i in 4:
		part(g,Vector3(-1.293,1.831+i*.116,.089),.337,.028,.022,cocoa)
	for s: float in [-1.,1.]:
		var a := g*Vector3(.951*s,.166,1.422)
		var b := g*Vector3(.951*s,2.772,1.422)
		rod(a,b,.052,GRAPHITE,"enamel",8)
		rod(b,b-g.basis.z*1.434,.054,GRAPHITE,"enamel",7)
		rod(b-U*.436,b-g.basis.z*.732,.034,GRAPHITE,"enamel",7)
		ring(b-U*.144-g.basis.z*.235,g.basis.x,.114,.019,GRAPHITE,"enamel",11,5)
		obstacle(a,.069,7)
	var rim := PackedVector3Array()
	var center := g*Vector3(0,2.791,0)
	for j in 17:
		var theta := (j-8)*PI/16.
		var a := center+g.basis.x*(1.217*sin(theta))+g.basis.z*(1.921*cos(theta))
		rim.append(a)
		if j>0:
			var b := rim[j-1]
			t.quad("enamel",b,a,a+U*.792,b+U*.792,cream,Rect2(0,0,.243,.792))
			t.quad("metal",center+U*.794,b+U*.794,a+U*.794,a+U*.794,cocoa,Rect2(0,0,.25,1.947))
			if j%2==0:
				ball(a.lerp(b,.5)+U*.111,Vector3(.191,.096,.142),cocoa,"paint",7)
	pipe(rim,.046,GRAPHITE,"enamel",7)
	letters("ЧАРОДЕЙКА",pos(g,0,3.257,1.944),1.717,.224,Color("953b37"),.016)
	entry_light(g,0,2.75,.944)
	var dish := pos(g,-2.741,4.822,.587,-.562)
	var tilt := (dish.basis.z+U*.437).normalized()
	var fix := g*Vector3(-2.741,4.404,.013)
	rod(fix,dish.origin,.036,TAUPE,"steel",7)
	rod(dish.origin,dish.origin+tilt*.069,.334,IVORY,"enamel",17,.421)
	ring(dish.origin+tilt*.071,tilt,.414,.022,ALU,"steel",17,5)
	rod(dish.origin-U*.314,dish.origin+tilt*.426,.026,SILVER,"steel",6)
	ball(dish.origin+tilt*.435,Vector3(.072,.059,.059),IVORY,"enamel",7)
