extends "res://game/commercial.gd"
## Terrace seen from the lower path, and the gate at Shkolnaya 24.
## The rotunda itself and the action to climb it remain in gorky.gd.

# Open on the uphill bend. Keep these controls in sync with BLACK_WALL.
const EDGE := [
	Vector2(1301.76,-652.77), Vector2(1296.48,-651.91), Vector2(1290.44,-650.25),
	Vector2(1285.21,-647.78), Vector2(1283.14,-641.89), Vector2(1282.67,-636.08),
	Vector2(1282.91,-632.18), Vector2(1284.79,-629.08), Vector2(1293.07,-625.57),
	Vector2(1306.,-619.89), Vector2(1312.2,-633.01)
]
const IRONWORK := Color("292b2d")
const CAP := Color("97958d")
const ROAD_WHITE := Color("d7d6c9")
const POST := Color("393433")

func replace_house(b: Dictionary) -> bool:
	if not b.has("ridge_home"):return false
	preload("res://game/streets/park_ridge_houses.gd").new(t,230).build(int(b.ridge_home),float(b.y))
	return true

func build() -> void:
	white_curb()
	white_lights()
	terrace()
	crash_barrier()
	arch_lamp(Vector2(1305.22,-655.76))
	park_gate()

# X slopes along the fence, Y stays plumb even above the lower shelf.
func span_base(a: Vector3, b: Vector3) -> Transform3D:
	var along := a.direction_to(b)
	return Transform3D(Basis(along,U,along.cross(U).normalized()),(a+b)*.5)

func railing_panel(f: Transform3D, length_: float, serial: int) -> void:
	if t.restoring:return
	var patina := .5+.5*sin(serial*3.86)
	# Recessed bed joints, blocks with darker lower faces, overhanging coping.
	part(f,Vector3(0,-1.62,0),length_+.01,1.63,.346,Color("696662"),"stone")
	for row in 2:
		var col := Color("9b9586").lerp(Color("bfbcae"),.54*patina+.17*row)
		part(f,Vector3(0,-.653-row*.617,0),length_-.018,.589,.395,col,"stone")
	part(f,Vector3(0,-.055,0),length_+.01,.106,.445,CAP,"stone")
	part(f,Vector3(0,.028,0),length_-.022,.049,.46,Color("bab7ae"),"stone")
	# The centre of each bay has a small iron ring below the two top rails.
	for y: float in [.208,.847,1.068]:
		part(f,Vector3(0,y,0),length_,.034,.036,IRONWORK,"enamel")
	var n := maxi(3,roundi(length_/.36))
	for j in n*2:
		var x := length_*((j+.5)/(2*n)-.5)
		part(f,Vector3(x,.241,0),.017,.827,.017,IRONWORK,"enamel")
	var middle := f*Vector3(0,.53,.024)
	ring(middle,f.basis.z,.101,.012,IRONWORK,"enamel",13,5)
	for side: int in [-1,1]:
		var points := PackedVector3Array()
		for j in 8:
			var u := float(j)/7.
			points.append(f*Vector3(side*lerpf(.093,length_*.489,u),.506+.315*u*u,.026))
		pipe(points,.012,IRONWORK,"enamel",5)

func railing_post(p: Vector3, basis: Basis) -> void:
	if t.restoring:return
	var post_frame := Transform3D(basis,p)
	part(post_frame,Vector3(0,-.166,0),.116,1.365,.116,IRONWORK,"enamel")
	part(post_frame,Vector3(0,.082,0),.148,.044,.148,Color("393737"),"enamel")
	part(post_frame,Vector3(0,1.185,0),.14,.033,.14,Color("43413d"),"enamel")

# Match _wall_cut and _stitch_black in park_ridge.py. A continuous coping
# bridges the steepest part of the bank between the upright and the square.
func apron_height(p: Vector2) -> float:
	var top := t.world.ground(1290.,-636.)
	return top-.023*maxf(0.,p.x-1295.)-.009*maxf(0.,p.y+638.)

func parapet_walk() -> void:
	var laid := ShaderMaterial.new()
	laid.shader = preload("res://game/sh/terrace_asphalt.gdshader")
	t.world.feed(laid)
	for map: String in ["t","n","h","r"]:
		laid.set_shader_parameter(map+"_road",load("res://tex/asphalt_02_%s.jpg"%("d" if map=="t" else map)))
	laid.set_shader_parameter("t_dirt",load("res://tex/park_dirt_d.jpg"))
	t.mats.terrace_asphalt = laid
	var a: Vector2 = EDGE[7]
	var b: Vector2 = EDGE[9]
	var line := a.direction_to(b)
	var out := Vector2(-line.y,line.x)
	var axis := Vector3(line.x,0.,line.y)
	var basis := Basis(axis,U,axis.cross(U))
	var depth := 4.9
	var count := 12
	for i in count:
		var p := a.lerp(b,float(i)/count)
		var q := a.lerp(b,float(i+1)/count)
		var c := (p+q-out*depth)*.5
		var h := apron_height(c)
		var f := Transform3D(basis,Vector3(c.x,h,c.y))
		t.add_deck(f,p.distance_to(q)+.014,depth,h+.022)
		if t.restoring:continue
		var strip := PackedVector3Array()
		for r: Vector2 in [p,q,q-out*depth,p-out*depth]:
			var end := smoothstep(.3,1.96,minf(line.dot(r-a),line.dot(b-r)))
			var y := apron_height(r)+lerpf(.012,.03,end)
			strip.append(Vector3(r.x,y,r.y))
		t.quad("terrace_asphalt",strip[0],strip[1],strip[2],strip[3],Color.WHITE,Rect2(0,0,p.distance_to(q),depth))

func terrace() -> void:
	parapet_walk()
	var serial := 0
	var last := Vector3.ZERO
	for i in EDGE.size()-1:
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[i+1]
		t.rail(a,b)
		if t.restoring:continue
		var count := maxi(1,roundi(a.distance_to(b)/2.79))
		for j in count+1:
			var pt := a.lerp(b,float(j)/count)
			var p := t.gy(pt.x,pt.y)+U*.047
			if i in [7,8] or i==6 and j==count or i==9 and j==0:
				p.y=apron_height(pt)+.047
			if j:
				var f := span_base(last,p)
				railing_panel(f,last.distance_to(p),serial)
				railing_post(last,f.basis)
				serial+=1
				if i==EDGE.size()-2 and j==count:
					railing_post(p,f.basis)
			last=p

# Pressed metal W-section in white and black paint on the west verge.
# The pedestrian shortcut stays west of the rail and joins below its end.
const CORRUGATION := [
	Vector2(.0,.143),Vector2(.065,.083),Vector2(.012,0.),
	Vector2(.065,-.076),Vector2(.0,-.145)
]
func steel_strip(a: Vector3, b: Vector3, col: Color) -> void:
	if t.restoring:return
	var side := a.direction_to(b).cross(U).normalized()
	var along := a.distance_to(b)
	for j in CORRUGATION.size()-1:
		var u: Vector2 = CORRUGATION[j]
		var v: Vector2 = CORRUGATION[j+1]
		var start := side*u.x+U*u.y
		var end := side*v.x+U*v.y
		var uv := Rect2(0,0,along,u.distance_to(v))
		t.quad("enamel",a+start,b+start,b+end,a+end,col,uv)
		t.quad("enamel",a+end,b+end,b+start,a+start,col.darkened(.09),uv)

# Two floodlights share the post at the forest edge behind the colonnade.
# The path up the hill passes to its east and continues north-east.
func white_lights() -> void:
	var p := t.gy(423.31,-311.46)
	obstacle(p,.109,8)
	t.lamp_pos.append(p+U*6.79+B*.18)
	if t.restoring:return
	var galvanized := Color("80847f")
	rod(p-U*.16,p+U*.293,.158,CAP,"stone",12)
	rod(p+U*.261,p+U*6.664,.073,galvanized,"enamel",9,.042)
	rod(p+U*6.59,p+U*6.755,.065,POST,"enamel",8)
	var f := Transform3D(Basis(U,-.147),p+U*6.686)
	part(f,Vector3(0,-.045,0),1.321,.059,.063,galvanized,"enamel")
	for side: int in [-1,1]:
		var arm := pos(f,.461*side,.152,.036,.14*side)
		for j: int in [-1,1]:
			part(arm,Vector3(.191*j,-.172,0),.021,.218,.048,POST,"enamel")
		var panel := arm.rotated_local(R,.524)
		part(panel,Vector3(0,-.123,0),.359,.254,.104,IRONWORK,"enamel")
		part(panel,Vector3(0,-.107,.053),.314,.217,.022,FRAME,"lamp")
		for j in 6:
			part(panel,Vector3(.052*(j-2.5),-.106,-.073),.017,.204,.044,POST,"enamel")
	var service := pos(f,0,-5.34,.067)
	part(service,Vector3(0,-.146,0),.168,.351,.087,galvanized,"enamel")
	part(service,Vector3(0,-.117,.05),.141,.288,.019,ALU,"enamel")

func white_curb() -> void:
	if t.restoring:return
	# Keep both forest approaches and the flat landing open.
	for span: Array in [
		[Vector2(408.74,-306.59),Vector2(410.24,-313.68)],
		[Vector2(410.24,-313.68),Vector2(421.62,-312.91)],
		[Vector2(421.62,-312.91),Vector2(432.38,-311.47)],
		[Vector2(441.47,-310.25),Vector2(438.28,-293.14)],
		[Vector2(438.28,-293.14),Vector2(433.51,-291.39)]
	]:
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		var n := maxi(2,roundi(a.distance_to(b)/1.038))
		var last := t.gy(a.x,a.y)
		for j in n:
			var q := a.lerp(b,float(j+1)/n)
			var p := t.gy(q.x,q.y)
			var f := span_base(last,p)
			var patina := .4+.23*sin(j*5.45)
			var shade := Color("afa995").lerp(Color("d4ccb5"),patina)
			part(f,Vector3(0,-.2,0),last.distance_to(p)-.008,.268,.181,shade,"stone")
			last=p

func crash_barrier() -> void:
	var last := Vector3.ZERO
	for i in 12:
		var z := -657.05-3.54*i
		var x := 1305.58+.28*i+.011*i*i
		var p := t.gy(x,z)
		var beam := p+U*.63
		if i:
			t.rail(Town.v2(last),Town.v2(beam))
			steel_strip(last,beam,IRONWORK if i%2==0 else ROAD_WHITE)
		if not t.restoring:
			var frame_ := Transform3D(Basis(U,-.091),p)
			part(frame_,Vector3(-.065,-.22,0),.113,1.01,.094,ZINC,"enamel")
			rod(beam-R*.128,beam+R*.054,.023,Color("57524e"),"enamel",6)
			if not i or i==11:
				part(frame_,Vector3(.034,.482,0),.105,.298,.052,CAP,"enamel")
		last=beam

func arch_lamp(at: Vector2) -> void:
	var p := t.gy(at.x,at.y)
	obstacle(p,.105,8)
	t.lamp_pos.append(p+Vector3(1.94,7.81,-.105))
	if t.restoring:return
	rod(p-U*.24,p+U*.216,.18,CAP,"stone",12)
	rod(p+U*.168,p+U*5.45,.086,ALU,"enamel",9,.054)
	rod(p+U*5.36,p+U*5.62,.068,ZINC,"enamel",9)
	var neck := PackedVector3Array([p+U*5.57,p+U*5.92])
	for j in 9:
		var a := j*.167
		neck.append(p+Vector3(1.887*(1.-cos(a)),6.12+1.79*sin(a),-.089*a))
	pipe(neck,.042,ZINC,"enamel",7)
	var f := Transform3D(Basis(B,.217),neck[-1])
	part(f,Vector3(.403,-.068,0),.694,.117,.207,Color("5c6262"),"enamel")
	part(f,Vector3(.406,-.083,0),.54,.034,.157,FRAME,"lamp")

# At the junction of Shkolnaya and the track uphill, a yellow pipe rises
# over the driveway and a pair of swing leaves flank the walking opening.
func on_earth(f: Transform3D, x: float, z: float) -> Vector3:
	var p := f*Vector3(x,0,z)
	return t.gy(p.x,p.z)

func overhead(f: Transform3D) -> void:
	var ochre := Color("d1aa37")
	var path := PackedVector3Array()
	var centre := f*Vector3(.32,4.421,1.229)
	var xaxis := f.basis.x
	var zaxis := f.basis.z
	for side: int in [-1,1]:
		var edge := PackedVector3Array()
		var high := centre+xaxis*(side*4.481)
		var rise := on_earth(f,.32+side*4.481,1.229)+U*2.559
		edge.append(high-xaxis*side*.17)
		edge.append(high-xaxis*side*.066-U*.021)
		edge.append(high-U*.108)
		edge.append(rise+U*.149)
		edge.append(rise+U*.042+xaxis*side*.031)
		edge.append(rise+xaxis*side*.105)
		var supports := [Vector2(-5.279,1.529),Vector2(-11.519,2.273),
				Vector2(-17.784,2.436),Vector2(-23.547,2.468),
				Vector2(-29.167,1.721),Vector2(-34.355,1.216)] if side<0 else [
				Vector2(5.953,1.418),Vector2(12.684,2.993),Vector2(19.768,3.151),
				Vector2(25.127,2.799),Vector2(29.081,1.436),Vector2(32.461,.734),
				Vector2(37.422,2.857),Vector2(40.323,5.783),
				Vector2(43.456,8.479),Vector2(46.751,11.132)]
		for j in supports.size():
			var pt: Vector2 = supports[j]
			var ground := on_earth(f,pt.x,pt.y)
			var p := ground+U*(2.614+.044*cos(pt.x))
			if side<0 and j>=2:p.y=lerpf(p.y,centre.y-2.27,.53)
			if not j:p.y=rise.y
			edge.append(p)
			var tip := p-U*.053
			rod(ground-U*.126,tip,.04,POST,"enamel",7)
			rod(tip-U*.043,tip+U*.009,.077,POST,"enamel",8)
			ring(p,xaxis,.069,.009,BASE,"enamel",9,5)
			obstacle(ground,.056,8)
		var loc := .32+side*3.812
		var pole := on_earth(f,loc,1.229)
		var link := centre+xaxis*(side*3.812)
		rod(pole-U*.123,link-U*.035,.039,POST,"enamel",7)
		ring(link,xaxis,.069,.009,BASE,"enamel",9,5)
		obstacle(pole,.054,8)
		var end := edge[-1]
		if side>0:
			var branch := end+zaxis*.066
			edge.append(branch-U*.073)
			edge.append(branch-U*1.019)
			var pipe_end := on_earth(f,51.097,13.114)+U*1.211
			edge.append(pipe_end)
			edge.append(pipe_end-zaxis*.13-U*.071)
			edge.append(pipe_end-zaxis*.13-U*1.372)
			path.append_array(edge)
			continue
		edge.append(end+xaxis*side*.238)
		edge.append(end+xaxis*side*.32-zaxis*.031)
		edge.append(end+xaxis*side*.353-zaxis*.123)
		edge.append(end+xaxis*side*.353-zaxis*2.03)
		edge.append(end+xaxis*side*.353-zaxis*2.12-U*.041)
		var drop := end+xaxis*side*.353-zaxis*2.148
		drop.y = t.world.ground(drop.x,drop.z)
		edge.append(drop-U*.144)
		obstacle(drop,.057,8)
		if side<0:edge.reverse()
		path.append_array(edge)
	pipe(path,.055,ochre,"enamel",10)

func gate_leaf(a: Vector3, b: Vector3) -> void:
	t.rail(Town.v2(a),Town.v2(b))
	if t.restoring:return
	var f := span_base(a,b)
	var width := a.distance_to(b)
	var col := Color("454849")
	for h: float in [.227,1.128]:
		part(f,Vector3(0,h,0),width,.047,.044,col,"enamel")
	for j in 15:
		var x := (width-.038)*(float(j)/14.-.5)
		var thick := .039 if not j or j==14 else .016
		part(f,Vector3(x,.26,0),thick,.892,thick,col,"enamel")
	rod(a+U*.256,b+U*1.126,.013,POST,"enamel",5)
	for h: float in [.182,1.08]:
		rod(a+U*h,a+U*(h+.164),.059,BASE,"enamel",7)

func traffic_signs(f: Transform3D) -> void:
	var p := on_earth(f,5.732,-.479)
	var high := p+U*2.54
	var n := f.basis.z
	var frame_ := Transform3D(f.basis,high)
	obstacle(p,.055,7)
	rod(p-U*.157,p+U*2.817,.034,ALU,"enamel",8)
	rod(high+n*.042,high+n*.081,.376,ZINC,"enamel",32)
	rod(high+n*.08,high+n*.089,.366,FRAME,"paint",32)
	rod(high+n*.088,high+n*.095,.335,Color("be3027"),"paint",32)
	part(frame_,Vector3(0,-.055,.097),.474,.11,.008,FRAME,"paint")
	for h: float in [-.139,.139]:
		part(frame_,Vector3(0,h,.027),.583,.048,.045,ALU,"enamel")
		rod(high+U*(h-.007),high+U*(h+.053),.051,ZINC,"enamel",7)
	var q := on_earth(f,-3.484,-2.682)
	obstacle(q,.056,7)
	rod(q-U*.119,q+U*2.926,.036,ALU,"enamel",8)
	if t.restoring:return
	var c := q+U*2.572-n*.048
	var across := f.basis.x
	var a := c-across*.44+U*.293
	var b := c+across*.44+U*.293
	var e := c-U*.467
	# Oncoming walkers see the galvanised back, facing out is a yield sign.
	var uv := Rect2(0,0,.88,.76)
	t.quad("enamel",b,a,e,e,ALU,uv)
	t.quad("paint",a-n*.016,b-n*.016,e-n*.016,e-n*.016,Color("c12a21"),uv)
	var inset := c+U*.078
	var ia := inset.lerp(a,.79)-n*.021
	var ib := inset.lerp(b,.79)-n*.021
	var ie := inset.lerp(e,.79)-n*.021
	t.quad("paint",ia,ib,ie,ie,FRAME,uv)
	for h: float in [.125,-.099]:
		rod(c+U*h+n*.048,c+U*(h+.054)+n*.048,.049,ZINC,"enamel",7)

func park_gate() -> void:
	var f := Transform3D(Basis(U,.426),t.gy(1154.49,-464.83))
	overhead(f)
	traffic_signs(f)
	var left := on_earth(f,-4.32,-3.506)
	var right := on_earth(f,5.206,-3.516)
	for p: Vector3 in [left,right]:
		rod(p-U*.104,p+U*1.294,.047,POST,"enamel",8)
		rod(p-U*.109,p+U*.052,.103,Color("918e7f"),"stone",7)
		obstacle(p,.066,8)
	gate_leaf(left,on_earth(f,-.907,-5.616))
	gate_leaf(right,on_earth(f,1.343,-4.895))
