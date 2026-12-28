extends "res://game/streets/gorky_street_yards.gd"
## Short civic frontages, existing gate openings and grounds. All distances
## are in the same street-local coordinates used by the parcel bake.
const BEDS = preload("res://game/markers.gd")
const GREEN_GATE := Color("327867")
const OXIDE := Color("9d5346")
const MINT := Color("2f9a7a")
var scrims := []
const SANDSTONE := Color("c3a97c")
const BLUE := Color("397e9d")
var beds: BEDS
var civic_panels := []


func grounds(records: Array) -> void:
	beds=BEDS.new(t)
	beds.rng.seed=46176
	for b in records:
		match b.gorky_street.tag:
			"G1a":kindergarten()
			"G3":
				verge_growth()
				overhead_line()
				pool_bed()
			"G9":
				rail_line(333.62,-11.92,347.62,-11.81,"red")
				rail_line(347.62,-11.81,347.51,-24.12,"red")
				shrubs([[335.4,-14.6,1.15],[337.1,-13.9,.85],[338.6,-14.9,1.3],[340.9,-15.8,1.05],[343.8,-16.4,1.35],[345.6,-14.2,.8]])
			"G11":clipped_limes([[389.5,-34.9],[389.,-38.2],[388.2,-42.2],[388.9,-47.6]],true)
			"G15":old_pickets()
			"G17":green_gates()
			"G21":
				gas_stand()
				rail_line(594.8,-119.55,610.1,-119.32,"teal")
				rail_line(593.04,-117.13,586.25,-111.52,"teal")
				beds.border(origin(598.86,-117.24),.0,.0,4.531,1.041,.157,.18)
			"G31":
				rail_line(590.62,-7.43,613.97,-7.37,"white")
				rail_line(616.16,-7.37,652.83,-7.28,"white")
				rail_line(655.52,-7.28,685.81,-7.13,"white")
				rail_line(685.81,-7.13,700.,-7.02,"white")
				rail_line(700.,-7.02,711.6,-8.25,"white")
			"G33":
				rail_line(734.67,-49.37,758.43,-49.37,"white")
				rail_line(734.67,-49.37,734.67,-32.38,"white")
				rail_line(740.2,-2.5,750.,-1.95,"white")
				rail_line(750.,-1.95,782.,-1.25,"white")
				rail_line(782.,-1.25,792.,-.95,"white")
				blue_sheet(772.6,-12.2,780.9,-12.6)
				pollard(813.3,-.9)
				clipped_limes([[873.3,1.1],[905.6,2.2],[930.5,3.],[935.6,2.9]],false)
			"G36":clinic_garden()
			"G54":
				# The planted corner bed in front of the five-storey end wall.
				rail_line(741.6,10.6,744.4,9.05,"white")
				rail_line(744.4,9.05,751.,9.25,"white")
				rail_line(751.,9.25,753.,11.2,"white")
				var low := []
				for i in 26:low.append([dice.randf_range(742.6,752.),dice.randf_range(10.2,12.4),dice.randf_range(.34,.6)])
				shrubs(low)
			"C8":
				rail_line(133.9,75.78,158.73,75.38,"court")
				rail_line(164.8,75.38,186.32,75.14,"court")
				rail_line(133.9,75.78,133.7,124.44,"court")
				rail_line(186.32,75.14,186.72,124.63,"court")
				rail_line(133.7,124.44,186.72,124.63,"court")
				for s in [152.,171.3]:
					beds.border(origin(s,94.08),.0,.0,4.27,1.45,.136,.37)
	if not beds.blooms.is_empty():
		t.many(preload("res://game/boulevard.gd").blossoms(),beds.blooms,beds.colours,128.)
	if not scrims.is_empty():
		var sheet := QuadMesh.new()
		var veil := ShaderMaterial.new()
		veil.shader=preload("res://game/sh/scrim.gdshader")
		veil.set_shader_parameter("noise_tex",t.world.tex.noise_tex)
		sheet.material=veil
		t.many(sheet,scrims,[],140.,false)
	if not civic_panels.is_empty():
		t.many(t.shape(panel_cast),civic_panels,[],94.,true)


func rail_line(s0: float,d0: float,s1: float,d1: float,style: String) -> void:
	var a := origin(s0,d0).origin
	var b := origin(s1,d1).origin
	var f := toward(a,b)
	var width := Town.v2(a).distance_to(Town.v2(b))
	var step := 2.818 if style=="rose" else 2.48
	var n := maxi(1,roundi(width/step))
	var span := width/n
	var prev := Vector3.ZERO
	var coat: Color = {"court":Color("3c4243"),"red":Color("4a4b41"),"teal":GREEN_GATE,
		"white":Color("b8bbb5"),"veil":MINT,"nursery":Color("2a2e31"),"iron":Color("26282a"),"green":GREEN_GATE,"rose":OXIDE,"xbar":Color("3b3f42")}[style]
	var height_: float = {"court":1.697,"red":.982,"teal":.828,"white":.791,"veil":1.18,"nursery":1.46,"iron":.56,
		"green":1.253,"rose":1.962,"xbar":.93}[style]
	t.rail(Town.v2(a),Town.v2(b))
	for i in n+1:
		var p := ground(f,(float(i)/n-.5)*width)
		var pin := Transform3D(f.basis,p)
		if style=="rose":
			part(pin,-U*.75,.448,height_+.87,.438,Color("d4c3a2"),"brickw")
			part(pin,U*(height_+.116),.558,.094,.544,COPING,"stone")
			part(pin,U*(height_+.21),.387,.074,.392,OXIDE,"metal")
		else:
			part(pin,-U*.216,.073,height_+.305,.073,coat,"steel")
			part(pin,U*(height_+.086),.097,.037,.087,IRON,"steel")
		if i>0:
			var segment := Transform3D(f.basis,prev.lerp(p,.5))
			var floor_ := minf(prev.y,p.y)
			var z := .185 if style=="red" else .053
			match style:
				"nursery":
					stamp("welded",pos(segment,.0,.09,.0).scaled_local(Vector3(span-.04,height_-.09,1.)),coat)
				"court":
					stamp("bars",pos(segment,.0,z,.0).scaled_local(Vector3(span-.04,height_-z,1.)),coat)
				"rose":
					var low := Transform3D(f.basis,segment.origin)
					low.origin.y=floor_
					part(low,Vector3(0.,-.65,.0),span+.01,1.02,.246,SANDSTONE,"brickw")
					part(low,Vector3(0.,.354,.0),span-.283,1.339,.119,OXIDE,"stone")
					for y in [.344,1.615]:
						part(low,Vector3(0.,y,.0),span-.268,.114,.178,OXIDE.darkened(.13),"stone")
					var outer := low.rotated_local(U,PI)
					civic_panels.append(pos(outer,0.,.992,.081).scaled_local(Vector3((span-.325)/2.36,1.,1.)))
				"veil":
					# Mesh cloth stretched over the panels, a little slack.
					stamp("wire",pos(segment,.0,z,.0).scaled_local(Vector3(span-.034,height_-.038,1.)),coat)
					scrims.append(pos(segment,0.,height_*.5,.03).scaled_local(Vector3(span-.06,height_-.08,1.)))
					rod(prev+U*height_,p+U*height_,.024,coat,"steel",6)
				"green":
					stamp("wire",pos(segment,.0,z,.0).scaled_local(Vector3(span-.034,height_-.038,1.)),coat)
					part(segment,Vector3(0.,-.124,.0),span-.036,.733,.037,coat,"metal")
					rod(prev+U*height_,p+U*height_,.027,coat,"steel",6)
				_:
					for y in [z+.097,height_-.061]:
						rod(prev+U*y,p+U*y,.026,coat,"enamel",6)
					if style!="teal":
						rod(prev+U*(z+.091),p+U*(height_-.061),.017,coat,"steel",5)
						rod(prev+U*(height_-.061),p+U*(z+.091),.017,coat,"steel",5)
					if style=="red":
						var low := Transform3D(f.basis,segment.origin)
						low.origin.y=floor_
						part(low,-U*.94,span+.052,1.177,.266,OXIDE,"stone")
						part(low,U*.233,span+.068,.062,.301,COPING,"stone")
						ring(segment.origin+U*.563,f.basis.z,.149,.019,coat,"enamel",12,5)
		prev=p


func panel_cast() -> void:
	# Stamped floral rosettes in the reddish enclosure by Zavarykina.
	var f := Transform3D.IDENTITY
	var clay := OXIDE.darkened(.134)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.042,-.518,.0),.058,1.038,.052,clay,"stone")
		part(f,Vector3(.0,s*.498,.0),2.129,.061,.041,clay,"stone")
		for y in [-.301,.301]:
			var p := Vector3(s*.868,y,.012)
			rod(p,p+B*.05,.072,clay,"stone",8)
	for i in 8:
		var frame_ := f.rotated_local(B,PI*.25*i)
		ring(frame_*Vector3(0.,.248,.021),B,.112,.032,clay,"stone",10,5)
	rod(Vector3.ZERO,B*.091,.136,clay,"stone",12)


func green_gates() -> void:
	# Foot of the fence taken from the ground mosaic of May 2025.
	rail_line(503.4,-12.5,525.1,-11.95,"veil")
	rail_line(529.75,-11.75,531.9,-11.7,"veil")
	rail_line(531.9,-11.7,535.3,-26.44,"green")
	# Gas pipe on tall legs along the drive to no. 19.
	var run := PackedVector3Array()
	for p: Vector3 in [Vector3(532.5,.05,-12.4),Vector3(532.5,2.55,-12.4),Vector3(534.3,2.55,-19.3),Vector3(536.,2.55,-26.2),Vector3(536.,.05,-26.2)]:
		run.append(origin(p.x,p.z).origin+U*p.y)
	pipe(run,.075,GAS,"enamel",9)
	rod(run[2]-U*2.8,run[2],.045,GAS,"enamel",7)
	for i in [0,2,4]:obstacle(run[i],.1,6)
	# Wicket and two leaves: a fan of rods over plain bars in each.
	for row: Array in [[525.77,1.1,0],[527.35,1.5,1],[528.9,1.5,1]]:
		sun_leaf(origin(row[0],-11.95+(float(row[0])-525.1)*.043),row[1],row[2]==1)
	for s: float in [525.14,526.45,526.56,529.7]:
		var p := origin(s,-11.95+(s-525.1)*.043).origin
		rod(p-U*.2,p+U*1.5,.05,MINT,"enamel",8)
	t.rail(Town.v2(origin(525.1,-11.95).origin),Town.v2(origin(529.75,-11.75).origin))
	# Slabs over the pipe chamber on the lawn across the road, two iron lids.
	for s: float in [531.7,534.45]:
		var slab := origin(s,6.45)
		part(slab,-U*.2,2.7,.25,2.9,Color("a8a197"),"stone")
		for k in 14:
			var a := TAU*k/14.
			rod(slab*Vector3(.4+.34*cos(a),.06,.34*sin(a)),slab*Vector3(.4+.34*cos(a+TAU/14.),.06,.34*sin(a+TAU/14.)),.03,Color("6e4a3a"),"steel",5)
		rod(slab*Vector3(.4,.03,0.),slab*Vector3(.4,.075,0.),.33,Color("7d5444"),"steel",18)
	# Flowering bush leaning over the fence.
	shrubs([[511.2,-9.,3.5],[513.,-9.3,4.3],[514.7,-8.9,3.6]])


func sun_leaf(f: Transform3D,w: float,full: bool) -> void:
	for m: float in [-1.,1.]:part(f,Vector3(m*(w*.5-.02),.06,0.),.045,1.34,.045,MINT,"steel")
	for y: float in [.06,.66,1.36]:part(f,U*y,w,.04,.04,MINT,"steel")
	for i in roundi(w/.13):
		var x := (i+.5)*.13-w*.5
		rod(f*Vector3(x,.08,0.),f*Vector3(x,.67,0.),.008,MINT,"enamel",5)
	var hub := Vector3(0.,.69,0.)
	for i in (11 if full else 5):
		var a := PI*(i+.5)/(11 if full else 5)
		var d := Vector3(cos(a),sin(a),0.)
		var reach := minf(.66/maxf(d.y,.01),(w*.5-.03)/maxf(absf(d.x),.01))
		rod(f*(hub+d*.12),f*(hub+d*reach),.009,MINT,"enamel",5)
	rod(f*hub,f*(hub+B*.03),.1,MINT,"enamel",12)


func pollard(s: float,d: float) -> void:
	# A bent bare trunk cut at the top, stubs like a fist.
	var p := origin(s,d).origin
	obstacle(p,.14,7)
	var bark := Color("8f7d68")
	var run: Array[Vector3] = [p-U*.2,p+Vector3(-.03,.9,.02),p+Vector3(-.13,1.8,.03),p+Vector3(-.15,2.7,0.),p+Vector3(-.09,3.5,.02)]
	for i in 4:rod(run[i],run[i+1],.115-.014*i,bark,"post",9,.101-.014*i)
	var top := run[4]
	rod(top-U*.12,top+U*.16,.15,bark.darkened(.12),"post",9,.19)
	for i in 13:
		var a := 2.4*i
		var q := Vector3(cos(a),.75+.5*sin(i*1.7),sin(a)).normalized()
		rod(top+U*.06,top+U*.06+q*(.3+.09*sin(i*2.3)),.035,bark.darkened(.1),"post",5,.014)


func clinic_garden() -> void:
	# The red panel wall turns down the drive next to the green clinic.
	# The walk to the sanatorium passes through the wider opening.
	rail_line(707.72,18.41,707.73,41.01,"rose")
	rail_line(707.83,55.55,708.38,69.84,"rose")
	rail_line(663.34,16.9,688.83,17.46,"rose")
	rail_line(700.86,17.76,707.72,18.41,"rose")
	rail_line(708.38,69.84,708.52,90.01,"rose")
	for s in [676.1,683.02,689.31]:
		beds.border(origin(s,29.24),.0,.0,5.887,1.191,.148,.391)
	beds.border(origin(700.97,27.61),.0,.0,2.77,1.251,.125,.186)


func kindergarten() -> void:
	# Light welded panels right behind the narrow walk. One gate, near the
	# Osipenko end, stands open.
	rail_line(27.27,-13.35,31.55,-13.35,"nursery")
	rail_line(35.65,-13.35,101.95,-13.45,"nursery")
	rail_line(31.55,-13.35,31.05,-15.35,"nursery")
	rail_line(35.65,-13.35,36.15,-15.35,"nursery")
	rail_line(27.27,-13.35,27.73,-80.33,"court")
	rail_line(101.95,-13.45,101.54,-82.7,"court")
	rail_line(27.73,-80.33,101.54,-82.7,"court")
	var plaque := origin(37.6,-13.24)
	part(plaque,U*.9,1.06,.591,.067,Color("306393"),"metal")
	letters("ДЕТСКИЙ САД",pos(plaque,0.,1.35,.052),.917,.092,CREAM,.011)
	letters("№ 7",pos(plaque,0.,1.111,.052),.487,.195,CREAM,.011)
	beds.border(origin(53.11,-25.03),.0,.0,4.633,1.457,.114,.21)
	beds.border(origin(71.89,-32.08),.0,.0,4.23,1.147,.123,.66)
	slide(origin(67.1,-24.45))
	sandbox(origin(46.43,-22.56))
	veranda(origin(35.13,-68.41))
	veranda(origin(91.43,-39.62))


func verge_growth() -> void:
	# Irises, peonies and tall grass on the private side, where the
	# panoramas show more than a mown strip.
	var tufts := []
	for run: Array in [[17.6,22.,9],[25.6,28.,4],[55.,63.5,9],[90.5,97.,5],[133.,146.,7],[200.,207.,5],
			[217.5,230.,11],[254.,273.,16],[279.6,282.6,3],[316.,331.,10]]:
		var n: int = run[2]
		for i in n:
			var p := origin(lerpf(run[0],run[1],(i+dice.randf())/n),-3.32+dice.randf_range(-.28,.28))
			var size := dice.randf_range(.5,.86)
			var low := 1.15 if run[0]==55. else .98
			tufts.append(p.rotated_local(U,dice.randf()*TAU).scaled_local(Vector3(size*1.5,size*low,size*1.25)))
			# Lower growth between the bushes, down to the kerb.
			if i%2==0:
				var q := origin(lerpf(run[0],run[1],(i+dice.randf())/n),-3.9+dice.randf_range(-.2,.3))
				tufts.append(q.rotated_local(U,dice.randf()*TAU).scaled_local(Vector3(size*1.2,size*.55,size)))
	t.many(t.hedge,tufts,[],150.)


func shrubs(rows: Array) -> void:
	var list := []
	for row: Array in rows:
		var size: float = row[2]
		list.append(origin(row[0],row[1]).rotated_local(U,dice.randf()*TAU).scaled_local(Vector3(size*1.2,size*dice.randf_range(.85,1.1),size)))
	t.many(t.hedge,list,[],150.)


func clipped_limes(rows: Array,mushroom: bool) -> void:
	# Hard-pruned limes: leafy pillars by the kerb, round heads at no. 11.
	var leaves := []
	for row: Array in rows:
		var p := origin(row[0],row[1]).origin
		obstacle(p,.16,7)
		rod(p-U*.2,p+U*.95,.15,Color("d9d6ca"),"post",8,.135)
		rod(p+U*.95,p+U*3.3,.135,Color("6f5f4e"),"post",8,.08)
		var n := 5 if mushroom else 8
		for i in n:
			var y := 2.35+i*.32 if mushroom else .9+i*.46
			var size := dice.randf_range(1.25,1.5) if mushroom else dice.randf_range(.72,1.)*(1.35 if i>5 else 1.)
			var off := Vector3(dice.randf_range(-.16,.16),y,dice.randf_range(-.16,.16))
			leaves.append(Transform3D(Basis(U,dice.randf()*TAU),p+off).scaled_local(Vector3(size,size*.9,size)))
	t.many(t.hedge,leaves,[],180.)


func old_pickets() -> void:
	# Weathered fence with gaps between nos. 15 and 17, wild shrubs behind.
	var a := origin(486.4,-11.4).origin
	var b := origin(500.9,-12.1).origin
	var f := toward(a,b)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	var n := roundi(w/.17)
	for i in n:
		if dice.randf()<.07:continue
		var p := Transform3D(f.basis,ground(f,(float(i)/n-.5)*w)).rotated_local(B,dice.randf_range(-.05,.05))
		part(p,-U*.1,.1,dice.randf_range(1.2,1.5),.025,Color("6b6257").darkened(dice.randf_range(0.,.3)),"planks")
	for i in 5:
		var p := ground(f,(i/4.-.5)*w,-.07)
		rod(p-U*.3,p+U*1.35,.05,Color("4f4840"),"post",6)
		if i<4:
			var q := ground(f,((i+1)/4.-.5)*w,-.06)
			for y: float in [.35,1.]:rod(p+U*y,q+U*y,.03,Color("5b5248"),"post",5)
	var rows := []
	for i in 13:
		var s := dice.randf_range(487.6,497.)
		rows.append([s,lerpf(-12.4,-12.9,(s-487.)/10.)-dice.randf_range(0.,2.6),dice.randf_range(1.1,2.)])
	for i in 6:rows.append([dice.randf_range(488.,497.),-11.75+dice.randf_range(-.15,.2),dice.randf_range(.4,.7)])
	shrubs(rows)


func blue_sheet(s0: float,d0: float,s1: float,d1: float) -> void:
	var a := origin(s0,d0).origin
	var b := origin(s1,d1).origin
	var f := toward(a,b)
	var w := Town.v2(a).distance_to(Town.v2(b))
	t.rail(Town.v2(a),Town.v2(b))
	var c := Color("2c4f93")
	c.a=.54
	for i in 4:
		var p := Transform3D(f.basis,ground(f,((i+.5)/4.-.5)*w))
		part(p,-U*.15,w/4.+.01,2.,.05,c,"av_skin")
		part(p,Vector3(-w/8.,-.3,-.05),.07,2.2,.07,IRON,"steel")


func pool_bed() -> void:
	# Concrete kerb and a rim of irises around the bed in front of the pool.
	var line := [Vector2(180.6,-8.85),Vector2(177.6,-8.85),Vector2(176.4,-10.4),Vector2(177.6,-12.1),Vector2(200.6,-12.1),Vector2(202.,-10.4),Vector2(200.6,-8.85),Vector2(198.,-8.85)]
	var plants := []
	for i in line.size()-1:
		var a := origin(line[i].x,line[i].y).origin
		var b := origin(line[i+1].x,line[i+1].y).origin
		var w := a.distance_to(b)
		var n := maxi(1,ceili(w/3.))
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,float(j+1)/n)
			var f := toward(t.gy(p.x,p.z),t.gy(q.x,q.z))
			part(f,-U*.3,w/n+.03,.43,.15,Color("a5a097"),"stone")
		if i==0 or i==line.size()-2:continue
		for j in roundi(w/.8):
			var p := a.lerp(b,(j+.5)/maxf(1.,roundf(w/.8)))
			var middle := origin(189.,-10.6).origin
			p += (middle-p).normalized()*.45
			var size := dice.randf_range(.3,.44)
			plants.append(Transform3D(Basis(U,dice.randf()*TAU),t.gy(p.x,p.z)).scaled_local(Vector3(size*1.5,size*.6,size*1.2)))
	t.many(t.hedge,plants,[],150.)


# Concrete posts of the overhead line on the private side: station, strut.
# The lamps stand at 32.2, 112.7, 195 and 276.8 and carry the wires as well.
# Posts at 88 and 133 are hidden by crowns in the panoramas and are assumed.
const POSTS := [[-3.8,0.],[62.,0.],[88.4,0.],[133.4,0.],[154.6,0.],[177.,1.],[214.,0.],[241.7,0.],[314.,0.],[340.4,1.]]
const LAMPS := [32.2,112.7,195.,276.8]

func overhead_line() -> void:
	var posts := []
	var tops := []
	for row: Array in POSTS:
		var f := origin(row[0],-2.95)
		posts.append(f)
		obstacle(f.origin,.15,6)
		tops.append([row[0],f.origin+U*7.62])
		if row[1]>0.:
			rod(f*Vector3(-2.7,-.2,0),f*Vector3(-.05,6.2,0),.075,Color("5a5049"),"post",7)
			obstacle(t.gy((f*Vector3(-2.55,0,0)).x,(f*Vector3(-2.55,0,0)).z),.12,6)
	for s: float in LAMPS:
		tops.append([s,origin(s,-2.95).origin+U*6.78])
	tops.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	t.many(t.shape(line_post),posts,[],420.)
	var out := origin(0.,0.).basis.z
	for i in tops.size()-1:
		var a: Vector3 = tops[i][1]
		var b: Vector3 = tops[i+1][1]
		var sag := .012*a.distance_to(b)
		for side: float in [-.42,-.14,.14,.42]:
			var line := PackedVector3Array()
			for j in 7:
				var k := j/6.
				line.append(a.lerp(b,k)+out*side-U*sag*4.*k*(1.-k))
			pipe(line,.008,Color("3a3b3c"),"steel",3)


func line_post() -> void:
	var f := Transform3D.IDENTITY
	rod(-U*.4,U*7.9,.125,Color("a39d92"),"stone",8,.085)
	part(f,U*7.5,.07,.07,1.02,Color("6c6a66"),"steel")
	for side: float in [-.42,-.14,.14,.42]:
		rod(Vector3(0,7.55,side),Vector3(0,7.65,side),.03,Color("d8d6cf"),"enamel",6)


func slide(f: Transform3D) -> void:
	rect(f,4.996,1.65)
	for s: float in [-1.,1.]:
		for m: float in [-1.,1.]:
			part(f,Vector3(-.67+s*.481,-.684,m*.497),.116,2.174,.116,BLUE,"steel")
		part(f,Vector3(-.67,1.345,s*.51),1.178,.664,.092,OXIDE,"post")
		var rail := pos(f,.961,.766,s*.447).rotated_local(B,-.494)
		part(rail,Vector3(.0,.0,.0),2.736,.171,.09,GOLD,"paint")
		part(rail,Vector3(0.,-.121,-s*.228),2.734,.083,.46,ZINC,"steel")
	part(f,Vector3(-.68,1.276,.0),1.221,.108,1.137,WOOD,"planks")
	for i in 6:
		part(f,Vector3(-2.421+i*.21,.19+i*.211,0.),.25,.078,.933,BLUE,"post")
	for s: float in [-1.,1.]:
		var cap_ := pos(f,-.68,2.568,s*.374).rotated_local(R,s*.423)
		part(cap_,Vector3.ZERO,1.575,.107,.899,OXIDE,"metal")
		for m: float in [-1.,1.]:
			part(f,Vector3(-.68+m*.461,1.734,s*.498),.079,.921,.079,GREEN_GATE,"steel")


func sandbox(f: Transform3D) -> void:
	rect(f,3.13,2.36)
	part(f,-U*.431,2.994,.6,2.24,Color("b99c6b"),"stone")
	for s: float in [-1.,1.]:
		part(f,Vector3(0.,-.38,s*1.119),3.073,.723,.113,GOLD,"planks")
		part(f,Vector3(s*1.494,-.38,0.),.113,.727,2.196,BLUE,"planks")
		part(f,Vector3(0.,.31,s*1.119),3.124,.077,.254,OXIDE,"planks")


func veranda(f: Transform3D) -> void:
	rect(f,5.47,3.4)
	part(f,-U*.55,5.47,.874,3.417,GRIT,"stone")
	for s: float in [-1.,1.]:
		for m: float in [-1.,1.]:
			part(f,Vector3(s*2.54,.268,m*1.521),.136,2.43,.144,BLUE,"post")
		part(f,Vector3(2.57*s,.278,0.),.106,.833,3.127,Color("d3b678"),"post")
	part(f,Vector3(.0,.358,-1.571),5.31,1.585,.115,Color("91b59d"),"post")
	for i in 5:
		part(f,Vector3((i-2)*1.054,.441,-1.487),.896,.673,.045,[GOLD,BLUE,OXIDE][i%3],"post")
	gable(pos(f,0.,2.65,-1.96),5.812,3.879,.876,BLUE,CREAM)



func gas_stand() -> void:
	var ochre := Color("b18c47")
	var a := origin(596.23,-117.533).origin
	var b := origin(589.37,-117.533).origin
	var c := origin(589.37,-111.41).origin
	var h := maxf(a.y,b.y)+3.327
	for p in [a,b,c]:
		rod(p-U*.246,Vector3(p.x,h,p.z),.067,Color("654f42"),"metal",7)
		rod(p-U*.106,p+U*.388,.088,Color("80695a"),"metal",7)
	var p0 := origin(601.683,-117.533).origin
	var p1 := origin(601.683,-115.99).origin
	for ends in [[b,p0],[p0,p1],[b,c]]:
		var v0 := Vector3(ends[0].x,h,ends[0].z)
		var v1 := Vector3(ends[1].x,h,ends[1].z)
		rod(v0,v1,.069,ochre,"enamel",8)
