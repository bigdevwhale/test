extends "res://game/streets/krupskoy.gd"
## Surveyed blocks on Gagarina and Chaikovskogo. The two flights of the
## elevated crossing at no. 20a are built alongside the first footbridge
## by covered_bridge.gd. Here we add only the side barriers and approaches.

const Shelter := preload("res://game/streets/bus_shelter.gd")

func replace_house(b: Dictionary) -> bool:
	if not b.has("cg"):return false
	var key: String = b.cg
	if lermontova(b) or krupskoy(b):return true
	if key=="h19v":
		blue_office(street_frame(b),b.cg_frame[2],b.cg_frame[3])
		return true
	if key=="h19c":
		var roof_ := street_frame(b)
		fuel_canopy(roof_,b.cg_frame[2],b.cg_frame[3])
		# Grass before the fence and under the three birches.
		sow(roof_,-26.,9.,16.,34.,.66)
		# Fence of the yard behind it, from the aerials. Local x runs along
		# the short side of the plot, z to the east.
		_fence(roof_,-28.,7.,15.3,"bars")
		_fence(roof_,-28.,-9.,-23.7,"bars")
		_fence(pos(roof_,-28.,0,0,PI*.5),-15.3,23.7,0.,"bars")
		return true
	if not (key=="g10w" or HOMES.has(key) or TL_LOOK.has(key) or PUBLIC.has(key) or SOUTH.has(key) or EAST.has(key)):return false
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1964
	var f := street_frame(b)
	var p := footprint(b,f)
	if key=="g10w":
		_fire_school(b,f)
		_verge(key,f)
		return true
	if HOMES.has(key) or TL_LOOK.has(key):home(b,f,p)
	elif SOUTH.has(key):south(b,f,p)
	elif EAST.has(key):east(b,f,p)
	else:commercial(b,f,p)
	_verge(key,f)
	_columns(b)
	return true

func _columns(b: Dictionary) -> void:
	# Trunks clipped to a column. Shoots grow from the stem all the way up.
	for q: Array in b.get("cg_grown",[]):_grown(t.gy(q[0],q[1]),q[2],q[3])
	for q: Array in b.get("ks_limes",[]):
		var p := t.gy(q[0],q[1])
		var tr := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p).scaled_local(Vector3.ONE*wear.randf_range(.94,1.1))
		rod(tr*Vector3(0,-.25,0),tr*Vector3(.02,1.15,0),.17,Color("dfded2"),"ks_bark",9,.15)
		rod(tr*Vector3(.02,1.13,0),tr*Vector3(.06,4.9,.03),.15,Color("73604c"),"ks_bark",9,.1)
		obstacle(p,.18,7)
		for i in 9:
			var out := Basis(U,i*2.4).x
			var size := lerpf(.62,1.12,sin(PI*(i+.8)/10.))
			foliage.append(tr.translated_local(Vector3(.04,1.75+i*.4,.02)+out*.2).rotated_local(U,i*1.9).scaled_local(Vector3(size,size*1.15,size)))

func _grown(p: Vector3,high: float,wide: float) -> void:
	# A tree that keeps its leaves down to the first metre: a narrow poplar
	# or a conical lime, built from the same leafy shoots as the columns.
	var slim := wide<3.
	var tr := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p)
	var girth := high*.013+.03
	# Only the leafy part of a shrub is used here. Its stool of bare stems
	# would hang in the air under the crown.
	var crowns := [[],[]]
	rod(tr*Vector3(0,-.25,0),tr*Vector3(0,1.15,0),girth,Color("dfded2") if slim else Color("6b5c4c"),"ks_bark",9,girth*.9)
	rod(tr*Vector3(0,1.13,0),tr*Vector3(.05,high*.93,.03),girth*.9,Color("73604c"),"ks_bark",9,.03)
	obstacle(p,girth+.03,7)
	var y := 1.5 if slim else 1.9
	var i := 0
	while y<high-.5:
		var k := y/high
		var r := wide*.5*(sin(PI*clampf(k*.8+.18,0.,1.)) if slim else minf(1.,(1.-k)*1.3+.06)*minf(1.,.62+k*2.4))
		var size := .95 if slim else 2.05
		var ring := maxf(r-size*.42,.1)
		var n := 2 if slim else maxi(2,ceili(TAU*ring/2.))
		for j in n:
			var out := Basis(U,TAU*j/n+i*1.3+wear.randf()*.3).x
			var s := size*wear.randf_range(.86,1.16)
			var place := tr.translated_local(Vector3(0,y+wear.randf_range(-.2,.2)-size*.4,0)+out*ring).rotated_local(U,wear.randf()*TAU)
			place = place.rotated_local(R,wear.randf_range(-.3,.3))
			crowns[(i+j)%2].append(place.scaled_local(Vector3(s,s*(1.5 if slim else 1.),s)))
			if not slim and j%2==0:
				rod(tr*Vector3(0,maxf(y-.7,1.7),0),place*Vector3(0,.35*s,0),girth*.3,Color("73604c"),"ks_bark",5,.02)
		y += .7 if slim else 1.2
		i += 1
	bushes(crowns,170.)

func _thicket(n0: float,n1: float) -> void:
	# Overgrown garden at Gagarina 17, panorama of May 2025: shrubs close the
	# space under the crowns behind the path. Every place is an estimate.
	var crowns := [[],[]]
	for row: float in [1182.3,1188.4,1190.6,1192.8,1195.,1197.4,1200.3]:
		var n := n0+wear.randf()*2.
		while n<n1:
			var p := _gagarina_frame(row+wear.randf_range(-.6,.6),n,1.).origin
			var high := wear.randf_range(.75,1.2)*(1.75 if wear.randf()<.3 else 1.)
			for i in 5:
				var out := Basis(U,i*TAU/4.+wear.randf()*.5).x*(.0 if i==4 else .55*high)
				var place := Transform3D(Basis(U,wear.randf()*TAU),p+out+U*(.55*high if i==4 else -.12))
				crowns[i%2].append(place.scaled_local(Vector3(1.15,1.25,1.15)*high))
			obstacle(p,.3,5)
			n += wear.randf_range(1.9,3.6)*(2. if row<1185. else 1.)
	bushes(crowns,140.)

func _gagarina_frame(s: float,n: float,toward: float) -> Transform3D:
	# Station and offset as in photo_gagarina.py. The front looks across the
	# street: towards the odd side (1) or the even side (-1).
	var a := Vector2(cos(.7608),sin(.7608))
	var o := Vector2(-506.13,254.98)+a*s+Vector2(-a.y,a.x)*n
	return Transform3D(Basis(U,-.7608+toward*PI*.5),t.gy(o.x,o.y))

func _street_item(kind: String) -> void:
	var f := Transform3D.IDENTITY
	match kind:
		"w_beam":
			# Folded galvanised steel, with a web, two ridges and rolled
			# lower edge. Narrow highlights follow the folds when walking.
			var profile := [
				Vector2(.411,.003),Vector2(.426,.061),Vector2(.477,.112),
				Vector2(.537,.103),Vector2(.596,.024),Vector2(.658,.103),
				Vector2(.722,.116),Vector2(.769,.037),Vector2(.786,.006)]
			for j in range(1,profile.size()):
				var a: Vector2 = profile[j-1]
				var b: Vector2 = profile[j]
				var p := Vector3(-1.502,a.x,a.y)
				var q := Vector3(-1.502,b.x,b.y)
				var span := R*3.004
				var tint := SILVER if j not in [3,6] else PEWTER
				t.quad("steel",p,p+span,q+span,q,tint,Rect2(.0,.0,3.004,a.distance_to(b)))
				t.quad("steel",p,q,q+span,p+span,tint,Rect2(.0,.0,a.distance_to(b),3.004))
			part(f,Vector3(-1.431,-.271,-.099),.136,1.044,.173,PEWTER,"steel")
			part(f,Vector3(-1.432,.461,-.041),.199,.295,.081,SILVER,"steel")
			for y: float in [.501,.707]:
				part(f,Vector3(-1.434,y,.121),.047,.048,.042,GRAPHITE,"steel")
		"rails":
			for x: float in [-1.47,1.47]:
				part(f,Vector3(x,-.191,0),.049,1.233,.053,SILVER,"steel")
			for y: float in [.136,1.021]:
				part(f,Vector3(0,y,0),3.,.044,.045,Color("c8c8bd"),"enamel")
			for j in 17:
				part(f,Vector3((j-8)*.161,.163,0),.022,.884,.024,Color("abaeaa"),"enamel")
		"crossrail":
			for y: float in [.261,.844]:
				part(f,Vector3(0,y,0),3.021,.048,.042,GRAPHITE,"enamel")
			for s: float in [-1.,1.]:
				part(f,Vector3(s*1.471,-.329,0),.062,1.235,.062,GRAPHITE,"enamel")
				rod(Vector3(-1.47,.552+s*.29,0),Vector3(1.47,.552-s*.29,0),.026,GRAPHITE,"steel",6)
		"stall_a","stall_b":
			for x: float in [-1.35,1.35]:
				for z: float in [-.95,.95]:
					part(f,Vector3(x,-.2,z),.04,2.25-z*.12,.04,GRAPHITE,"steel")
			part(f.rotated_local(R,.06),Vector3(0,2.03,0),3.,.05,2.4,Color("6a4a50") if kind=="stall_a" else Color("53626d"),"plaster")
			part(f,Vector3(0,.72,.1),2.5,.05,1.05,Color("8a7a66"),"planks")
			for x: float in [-1.15,1.15]:
				part(f,Vector3(x,-.2,.1),.05,.92,.95,GRAPHITE,"steel")
			for j in 5:
				var c: Color = [Color("b0413a"),Color("5b7a3a"),Color("c9a24a"),Color("8a4b62"),Color("7b8a94")][(j+(2 if kind=="stall_b" else 0))%5]
				part(f,Vector3(-.98+j*.49,.77,.12),.42,.16+.05*(j%3),.72,c,"planks")
		"wrought":
			for x: float in [-1.48,1.48]:
				part(f,Vector3(x,-.3,0),.07,2.1,.07,Color("6e4536"),"steel")
			for y: float in [.16,1.1]:
				part(f,Vector3(0,y,0),3.,.04,.03,Color("6e4536"),"enamel")
			for j in 18:
				var arch := 1.24+.26*sin(PI*(j+.5)/18.)
				part(f,Vector3((j-8.5)*.164,.05,0),.018,arch,.018,Color("6e4536"),"enamel")
		"bars":
			for x: float in [-1.48,1.48]:
				part(f,Vector3(x,-.3,0),.06,1.9,.06,ALU,"steel")
			for y: float in [.22,1.36]:
				part(f,Vector3(0,y,0),3.,.04,.04,ALU,"enamel")
			for j in 22:
				part(f,Vector3((j-10.5)*.134,.1,0),.022,1.44,.022,SILVER,"enamel")
		"slab":
			# Weathered concrete panel between two posts.
			part(f,Vector3(0,-.4,0),2.93,2.85,.12,Color("9b9588"),"stone")
			part(f,Vector3(0,2.36,0),2.93,.12,.17,Color("88827a"),"stone")
			part(f,Vector3(-1.47,-.4,0),.2,2.8,.24,Color("8b867c"),"stone")
		"wall":
			part(f,Vector3(0,-.52,0),3.02,2.573,.234,Color("bbb19c"),"brickw")
			part(f,Vector3(0,2.017,0),3.082,.141,.334,Color("937e6b"),"stone")
			part(f,Vector3(-1.462,-.17,0),.213,2.281,.336,Color("a59986"),"brickw")
			var a := Vector3(-1.031,.127,.121)
			var b := Vector3(1.031,.127,.121)
			var tip := Vector3(0,1.326,.121)
			t.quad("brickw",a,b,tip,tip,Color("9e503d"),Rect2(0,0,2.062,1.2))
		"sheet","sheet_blue","sheet_white":
			var c := Color("365192") if kind=="sheet_blue" else Color("cbcabc")
			part(f,Vector3(0,-.154,0),3.018,1.827,.093,c,"metal")
			part(f,Vector3(-1.45,-.193,-.04),.084,2.221,.082,PEWTER,"steel")
			for y: float in [1.71,1.883,2.008]:
				part(f,Vector3(0,y,0),3.,.011,.013,PEWTER,"steel")
		_:super._street_item(kind)

func _fence(f: Transform3D,u0: float,u1: float,v: float,kind: String) -> void:
	var length_ := 2. if kind=="fence" else 3.
	var n := maxi(1,roundi(absf(u1-u0)/length_))
	var high := 1.55 if kind=="bars" else 2.14 if kind in ["wall","slab","fence","sheet","sheet_white"] else .939
	for i in n:
		var a := ground_frame(f,lerpf(u0,u1,float(i)/n),v).origin
		var b := ground_frame(f,lerpf(u0,u1,float(i+1)/n),v).origin
		var x := a.direction_to(b)
		var z := x.cross(U).normalized()
		var q := Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
		var section := "sheet_blue" if kind=="sheet" and i%3==1 else kind
		item_at(section,q.scaled_local(Vector3(a.distance_to(b)/length_,1.,1.)))
		t.rail(Town.v2(a),Town.v2(b),minf(a.y,b.y)-.177,maxf(a.y,b.y)+high)

func _route(a: Vector2,b: Vector2) -> Transform3D:
	var along := a.direction_to(b)
	return Transform3D(Basis(U,-along.angle()),t.gy(a.x,a.y))

## Low black railing along Gagarina, given by the distance from Tukaya (n)
## and by the station on the axis of Tukaya (s), as in photo_gagarina.py.
func _gagarina_rail(n0: float,n1: float,s: float) -> void:
	var a := Vector2(cos(.7608),sin(.7608))
	var b := Vector2(-a.y,a.x)
	var o := Vector2(-506.13,254.98)+a*s
	_fence(_route(o+b*n0,o+b*n1),0.,n1-n0,0.,"crossrail")

func _gagarina_wrought(s0: float,s1: float) -> void:
	var a := _gagarina_frame(s0,-841.6,1.).origin
	var b := _gagarina_frame(s1,-841.6,1.).origin
	_fence(_route(Town.v2(a),Town.v2(b)),0.,s1-s0,0.,"wrought")

func _roads(name_: String) -> void:
	if name_=="h16":
		# Survey OSM 373915125. Leave both junctions and the end access
		# to the service lane open. The steel beam faces the traffic.
		var street := _route(Vector2(-359.591,1811.337),Vector2(-542.855,1946.278))
		_fence(street,97.68,15.92,6.9,"w_beam")
		_fence(street,210.47,103.72,6.9,"w_beam")
	elif name_=="h20a":
		var street := _route(Vector2(-542.855,1946.278),Vector2(-750.703,2095.775))
		# OSM 373915124 crosses the bridge at station 134.4. The southern
		# entrance projects onto station 157 and the stop lies behind it.
		_fence(street,100.81,152.02,7.47,"rails")
		_fence(street,169.81,199.35,7.47,"rails")
		# It runs on past the stairs of the bridge, panorama of May 2025. The way
		# in is behind it, from the gap at station 166.
		_fence(street,111.14,165.6,-7.47,"rails")
		_fence(street,172.77,188.19,-7.47,"rails")
		# Rail before the stall of no. 22, panorama of May 2025.
		_fence(street,218.5,245.5,7.47,"rails")
	elif name_=="h30":
		# Slab fence and a blue sheet gate before the tall hall.
		var line := _route(Vector2(-983.6,1973.1),Vector2(-1002.4,1944.7))
		_fence(line,0.,34.,0.,"slab")
		var gate := _route(Vector2(-983.8,1973.4),Vector2(-990.4,1978.6))
		_fence(gate,0.,8.4,0.,"sheet_blue")

func _stop(f: Transform3D,winged: bool) -> void:
	var w := 8.071 if winged else 4.472
	var d := 2.789 if winged else 2.197
	var h := 2.772 if winged else 2.249
	var m := w*.5
	var mid := d*.5
	part(f,Vector3(0,-.612,0),w+.403,.719,d+.358,TAUPE,"stone")
	t.add_deck(f,w+.411,d+.36,f.origin.y+.112)
	part(f,Vector3(0,.601,-mid+.08),w-.147,h-.647,.088,Color("64625b") if winged else SILVER,
			"planks" if winged else "metal")
	for s: float in [-1.,1.]:
		var u := s*(m-.094)
		for z: float in [-mid+.062,mid-.094]:
			part(f,Vector3(u,.006,z),.083,h-.01,.086,GRAPHITE,"steel")
			obstacle(f*Vector3(u,.0,z),.082,7)
		var tint := Color("2f5484") if winged else Color("777970")
		part(f,Vector3(u,.166,.0),.134,h-.221,d-.17,tint,"metal")
		t.rail(Town.v2(f*Vector3(u,0,-mid)),Town.v2(f*Vector3(u,0,mid)))
		var center := m*.5*s
		var roof_start := h-.59 if winged else h+.42
		var angle := s*(.145 if winged else -.196)
		var leaf := pos(f,center,roof_start+tan(absf(angle))*m*.5*signf(angle*s),0).rotated_local(B,angle)
		var length_ := m/cos(angle)+.316
		part(leaf,Vector3(0,0,0),length_,.161,d+.546,Color("c8b58c") if winged else TAUPE,"metal")
		part(leaf,Vector3(0,-.053,mid+.253),length_+.04,.188,.104,CREAM if winged else PEWTER,"enamel")
		if winged:
			part(f,Vector3(s*(m-.622),.16,-mid+.117),1.269,h-.293,.148,tint,"metal")
			var a := f*Vector3(s*.771,.009,mid-.085)
			var b := f*Vector3(.0,h+.269,mid-.085)
			rod(a,b,.083,CREAM,"enamel",7)
			obstacle(a,.091,6)
		else:
			var u1 := s*.812
			part(f,Vector3(u1,.556,-mid+.146),.053,1.937,.054,GRAPHITE,"metal")
			part(f,Vector3(u1*.741,1.087,-mid+.162),.391,.576,.018,Color("b8a78d"))
			part(f,Vector3(u1*.741,1.534,-mid+.178),.353,.067,.015,VERMILION)
	t.rail(Town.v2(f*Vector3(-m,0,-mid)),Town.v2(f*Vector3(m,0,-mid)))
	var seat := pos(f,0,.108,-mid+.479)
	item_at("bench",seat.scaled_local(Vector3(1.42,1.,1.)))
	rect(seat,2.72,.464)
	t.d.benches.append({"name":"","x":seat.origin.x,"z":seat.origin.z,
			"dx":f.basis.z.x,"dz":f.basis.z.z,"view":0,"custom":true})

func _warning(f: Transform3D,school: bool) -> void:
	part(f,Vector3(0,-.441,0),.068,3.319,.072,PEWTER,"steel")
	obstacle(f.origin,.069,6)
	var head := pos(f,0,2.526,.038)
	part(head,Vector3(0,-.487,0),.973,.989,.073,Color("bdd14a") if school else BLUE,"enamel")
	var a := head*Vector3(-.406,-.313,.061)
	var b := head*Vector3(.406,-.313,.061)
	var c := head*Vector3(0,.388,.061)
	t.quad("paint",a,b,c,c,CARMINE if school else IVORY,Rect2(0,0,.812,.701))
	if school:
		var shift := f.basis.z*.009
		var m := (a+b+c)/3.
		a = a.lerp(m,.174)+shift
		b = b.lerp(m,.174)+shift
		c = c.lerp(m,.174)+shift
		t.quad("paint",a,b,c,c,IVORY,Rect2(0,0,.666,.572))
		for q: float in [-.11,.105]:
			var p := head*Vector3(q,-.023,.095)
			var size := .78 if q<0. else 1.
			ball(p+U*.068*size,Vector3(.042,.042,.016)*size,DARK,"paint",7)
			rod(p,p-U*.114*size,.019,DARK,"paint",6)
			for s: float in [-1.,1.]:
				var end_ := p+(f.basis.x*(.082*s)-U*.211)*size
				rod(p-U*.104*size,end_,.017,DARK,"paint",6)
				rod(p,p+(f.basis.x*(.074*s)-U*.071)*size,.013,DARK,"paint",6)
		var lower := pos(f,0,1.396,.061)
		part(lower,Vector3(0,-.454,0),.916,.926,.073,Color("bdd14a"),"enamel")
		var p := lower.origin+f.basis.z*.062
		rod(p,p+f.basis.z*.029,.412,CARMINE,"enamel",24)
		rod(p+f.basis.z*.026,p+f.basis.z*.039,.342,IVORY,"enamel",24)
		letters("20",pos(lower,0,.0,.108),.488,.378,SMOKE,.014)
	else:
		var p := head*Vector3(-.277,-.207,.085)
		for j in 10:
			var q := head*Vector3(-.277+.0554*(j+1),-.207+.122*sin(PI*(j+1)/10.),.085)
			rod(p,q,.021,SMOKE,"paint",5)
			p = q

func _verge(key: String,f: Transform3D) -> void:
	match key:
		"h8":
			drying_frame(-188.6,1596.4,-.62)
		"h19d":
			# Uncut meadow between the lane and the glazed front.
			sow(f,-37.4,-26.2,-19.,21.,.62)
		"h14":
			# Overgrown strip along the drive, photo of the end wall.
			sow(f,50.5,67.,-6.,3.,.62)
			for q: Array in [[-341.8,1606.4,1.35],[-343.3,1604.9,1.],[-340.7,1608.4,1.1],[-346.,1613.,1.6],[-350.,1614.5,1.8],[-347.,1617.,1.3]]:
				_shrub(t.gy(q[0],q[1]),q[2])
		"h19b":
			# Local x follows the road, z looks to it.
			stone_fence(f,-34.2,-12.9,41.4)
			stone_fence(f,.6,26.4,41.4)
			_fence(f,-61.,-16.,59.3,"w_beam")
			# Offsets from the panorama of May 2025 at the turn.
			radio_mast(-280.4,1842.,27.)
			road_stele(-273.89,1760.34,-2.49)
			gate_signs(-275.86,1763.89,-2.7)
		"g9":
			Shelter.arched(self,_gagarina_frame(1182.4,-1012.2,-1.))
		"g6a":
			Shelter.arched(self,_gagarina_frame(1152.6,-998.6,1.),3.4,1.6)
		"g8":
			# Way in from the street, a tall flight under a white slab.
			entry(_gagarina_frame(1138.47,-922.7,1.),2.5,MILK,9,1.2,Color("5b4337"),false)
		"g10w":
			# Forged fence beside the porch with the gate left open.
			_gagarina_wrought(1081.3,1084.6)
			_gagarina_wrought(1087.6,1093.6)
		"g38a":_car_park_stalls(f)
		"g17a":
			_warning(ground_frame(f,-27.26,7.383),false)
			_thicket(-859.,-783.)
		"g36":
			_fence(f,-47.48,1.6,13.7,"crossrail")
			_fence(f,6.84,42.57,13.7,"crossrail")
		"g44":
			_fence(f,-15.58,15.69,12.4,"crossrail")
		"g46":
			# Openings before the cafe and the corner shop.
			_fence(f,-36.4,14.2,10.62,"crossrail")
			_fence(f,17.7,27.4,10.62,"crossrail")
			_fence(f,31.2,38.6,10.62,"crossrail")
		"g48":
			var end_ := f.rotated_local(U,PI*.5)
			# The driveway (way 89422249) crosses at v=11.17. On this
			# return our local horizontal coordinate is -v.
			_fence(end_,-19.67,-15.27,63.12,"crossrail")
			_fence(end_,-7.03,16.84,63.12,"crossrail")
		"g50s":
			_warning(ground_frame(f,-17.281,16.306).rotated_local(U,-PI*.5),true)
		"g52":
			# The tall pale fence of the kindergarten stands behind the
			# walk, the low railing between the walk and the lawn.
			_fence(f,-26.44,-.91,17.1,"bars")
			_fence(f,5.646,23.785,17.1,"bars")
			_gagarina_rail(196.6,241.,1158.9)
			_gagarina_rail(247.,286.,1158.9)
		"h13":
			_fence(f,-18.48,-7.226,12.747,"sheet")
			_fence(f,-1.47,19.439,12.747,"sheet")
		"h14a":
			_fence(f,-38.,-9.4,19.427,"fence")
			_fence(f,-5.9,7.9,19.427,"fence")
			_fence(f,11.2,27.81,19.427,"fence")
		"h15":
			_fence(f,-39.81,-18.93,52.644,"crossrail")
			_fence(f,-12.1,13.835,52.644,"crossrail")
			_fence(f,20.78,37.22,52.644,"crossrail")
		"h16","h20a","h30":_roads(key)
		"h27":
			_fence(f,-37.72,-25.23,58.071,"wall")
			_fence(f,-17.536,38.2,58.071,"wall")
		"h31":
			_stop(ground_frame(f,-1.87,54.9),true)

		"h36":
			_fence(f,-28.662,3.713,14.387,"sheet_white")
			_fence(f,9.713,24.711,14.387,"sheet_white")

func _car_park_stalls(_f: Transform3D) -> void:
	# Closed pavilions along the car park. Places and colours come from the
	# Bing image, doors and shutters are an estimate.
	var n := -271.
	for q: Array in [[5.6,"2c5d78"],[6.,"3a7480"],[5.,"8f9691"],[5.2,"b5532f"],[5.8,"3f868c"],
			[4.8,"c0692f"],[0.,""],[0.,""],[5.6,"d6d2c6"],[5.4,"cfc3a8"]]:
		var w: float = q[0]
		if w==0.:
			n += 6.
			continue
		var e := _gagarina_frame(1145.4,n+w*.5,1.)
		var c := Color(q[1])
		var high := 2.55+wear.randf()*.3
		part(e,Vector3(0,-.4,0),w-.12,high+.4,4.4,c,"metal")
		part(e,Vector3(0,high,.15),w+.05,.14,4.95,c.darkened(.25),"metal")
		part(e,Vector3(-w*.17,.95,2.22),w*.48,1.15,.07,PEWTER,"metal")
		part(e,Vector3(w*.31,.06,2.22),.9,2.05,.08,Color("d9d8d2"),"enamel")
		rect(e,w,4.6)
		n += w+.35
	for j in 5:item_at("stall_a" if j%2==0 else "stall_b",_gagarina_frame(1152.,-173.6-j*4.7,1.))
	for j in 5:rect(_gagarina_frame(1152.,-173.6-j*4.7,1.),2.9,1.3)
