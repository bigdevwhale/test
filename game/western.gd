extends "res://game/commercial.gd"
## Upper cascade by Yunost and the sanatorium. The loops are separate from
## the two central pools down the valley beside the rotundas.
const DECK := Color("bd976f")
const BOARD := Color("a87957")
const TRIM := Color("715039")
const RAIL := Color("53565a")
const PALE := Color("cdc4b1")
const BLOCK := Color("847b70")
const STONE := Color("ae9f91")
const GLOW := Color("f6ead1")
const LEVEL := 4.76
const WALK := 5.671
var lamps:=[]
var seats:=[]
var stone_rows:=[]
var stone_tint:=[]
var bushes:=[]

func build() -> void:
	materials(67221)
	boardwalk()
	quay()
	west_basin()
	var street:=preload("res://game/banks.gd").new(t,231)
	t.many(t.shape(street.standard),lamps,[],380)
	t.many(t.shape(street.seat),seats,[],295)
	t.many(t.shape(street.rock),stone_rows,stone_tint,273)
	t.many(t.hedge,bushes,[],232)

func boardwalk() -> void:
	var deck:Array=t.d.western.dock
	var coves:Array=t.d.western.coves
	# Two shore connections, one wider central bay, two circular fishing decks.
	var nodes:=[deck[0],deck[1],[-746.,244.29],deck[4],deck[5],coves[0],coves[1]]
	var radii:=[0.,2.984,4.611,2.861,0.,3.076,3.126]
	var edges:=[[0,1],[1,2],[2,3],[3,4],[1,5],[3,6]]
	var points:=PackedVector3Array()
	var openings:=[]
	for v in nodes:
		points.append(Vector3(v[0],WALK,v[1]))
		openings.append([])
	for pair in edges:
		var j:int=pair[0]
		var k:int=pair[1]
		var a:=points[j]
		var b:=points[k]
		var d:=a.distance_to(b)
		var width:=2.881 if k<5 else 2.43
		var m:=Transform3D(Basis(U,atan2(b.x-a.x,b.z-a.z)),(a+b)*.5)
		var start:=sqrt(maxf(0.,radii[j]*radii[j]-width*width*.25))
		var stop:=d-sqrt(maxf(0.,radii[k]*radii[k]-width*width*.25))
		var l:=stop-start+.247
		var path:=pos(m,0,0,(stop+start-d)*.5)
		openings[j].append([Town.v2(m.basis.z),width*.5-.09])
		openings[k].append([Town.v2(-m.basis.z),width*.5-.09])
		t.add_deck(path,width,l,path.origin.y)
		part(path,Vector3(0,-.268,0),width,.201,l,TRIM,"wood")
		var n:=ceili(l/.167)
		for p in n:
			var z:=l*((p+.5)/n-.5)
			part(path,Vector3(0,-.086,z),width+.034,.085,l/n-.009,DECK.darkened(dice.randf_range(0,.134)),"planks")
		for s:int in [-1,1]:
			var rail:=pos(path,s*(width*.5-.09),0,0)
			part(rail,Vector3(0,-.362,0),.15,.282,l,RAIL,"enamel")
			var entry:=.903 if j==0 else .0
			var exit:=.903 if k==4 else .0
			var first:=rail.origin-rail.basis.z*(l*.5-entry)
			var last:=rail.origin+rail.basis.z*(l*.5-exit)
			fence(first,last,true)
	for j in [1,2,3,5,6]:
		circle_deck(points[j],radii[j],openings[j],j==2)
	# Sit with your back to the north bank, facing the long waterside path.
	var d2:=Transform3D(Basis(U,.318),points[2])
	seat(pos(d2,0,.017,-2.841))
	for s:int in [-1,1]:
		var aim:=pos(d2,s*1.331,.017,-2.324,s*-.487)
		bin(aim)
	seat(Transform3D(Basis(U,-.59),points[5]+Vector3(-1.593,.014,-.715)))
	seat(Transform3D(Basis(U,1.33),points[6]+Vector3(.581,.014,-1.642)))

func circle_deck(p:Vector3,r:float,gaps:Array,large:bool) -> void:
	t.add_disc(p+U*.013,r)
	var frame:=Transform3D(Basis(U,.266 if large else -.113),p)
	lathe(frame,PackedVector2Array([Vector2(.01,-.372),Vector2(r-.145,-.321),
		Vector2(r,-.203),Vector2(r,-.055),Vector2(.01,-.055)]),TRIM,"wood",48)
	var n:=ceili(2.*r/.153)
	for j in n:
		var z:=r*(2.*(j+.5)/n-1.)
		var half_w:=sqrt(r*r-z*z)
		part(frame,Vector3(0,-.058,z),2.*half_w,.071,2.*r/n-.009,DECK.darkened(dice.randf_range(.015,.133)),"planks")
	# Round off the end grain with a circular rim. Cut the rails at the
	# exact crossing of the deck edge and the two straight guard rails.
	lathe(frame,PackedVector2Array([Vector2(r-.157,.005),Vector2(r-.145,.031),
		Vector2(r+.033,.031),Vector2(r+.036,-.214),Vector2(r-.113,-.211)]),BOARD,"wood",76)
	var radius:=r-.111
	var arcs:=[]
	for opening:Array in gaps:
		var gap:Vector2=opening[0]
		var angle:=fposmod(gap.angle(),TAU)
		var chord:float=opening[1]
		var angle_width:=asin(chord/radius)
		arcs.append([angle,angle_width,r-sqrt(r*r-pow(chord+.09,2))+.124])
	arcs.sort_custom(func(a,b):return a[0]<b[0])
	for j in arcs.size():
		var a:Array=arcs[j]
		var b:Array=arcs[(j+1)%arcs.size()]
		var start:float=a[0]+a[1]
		var stop:float=b[0]-b[1]+(TAU if j+1==arcs.size() else 0.)
		var segments:=ceili((stop-start)*radius/.525)
		var route:=PackedVector3Array()
		for i in segments+1:
			var dir:=Vector2.from_angle(lerpf(start,stop,float(i)/segments))
			var v:=p+Vector3(dir.x,0,dir.y)*radius
			route.append(v)
			if i==segments or i%3==0:
				rod(v-U*.186,v+U*1.063,.033,RAIL)
				rod(v,v+U*.068,.058,ALU,"steel")
				if i%6==0:
					rod(v-U*2.35,v-U*.232,.114,RAIL)
					rod(v-U*.117,v+U*.077,.068,ALU,"lamp")
		for pair in [[a,1],[b,-1]]:
			var dir:=Vector2.from_angle(pair[0][0])
			var end:Vector2=dir*(r-pair[0][2])+Vector2(-dir.y,dir.x)*(pair[1]*radius*sin(pair[0][1]))
			if pair[1]>0:route.insert(0,p+Vector3(end.x,0,end.y))
			else:route.append(p+Vector3(end.x,0,end.y))
		for y:float in [.133,.355,.577,.801,1.041]:
			var rail:=PackedVector3Array()
			for v in route:rail.append(v+U*y)
			pipe(rail,.048 if y>.8 else .012,BOARD if y>.8 else ALU,"enamel",8)
		for i in route.size()-1:t.rail(Town.v2(route[i]),Town.v2(route[i+1]))

func keep_clear(p:Vector3) -> bool:
	var steps:=Geometry2D.get_closest_point_to_segment(Town.v2(p),Vector2(-782.9,424.8),Vector2(-755.6,399.7))
	return Town.v2(p).distance_to(steps)>4.12 and p.distance_to(Vector3(-751.8,5.6,206.72))>5.386 and p.distance_to(Vector3(-589,5.6,214))>3.32

func fence(a:Vector3,b:Vector3,feet:bool) -> void:
	var count:=ceili(a.distance_to(b)/1.927)
	for j in count+1:
		var p:=a.lerp(b,float(j)/count)
		rod(p-U*.108,p+U*1.069,.037,RAIL)
		rod(p-U*.027,p+U*.047,.066,ALU,"steel")
		if j%2==0 and feet:
			rod(p-U*2.702,p-U*.285,.114,RAIL)
			rod(p+U*1.029,p+U*1.089,.053,CHALK,"lamp")
	for y:float in [.133,.355,.577,.801,1.041]:
		rod(a+U*y,b+U*y,.048 if y>.9 else .012,BOARD if y>.9 else ALU,"enamel",8)
	t.rail(Town.v2(a),Town.v2(b))

func seat(m:Transform3D) -> void:
	seats.append(m)
	t.d.benches.append({name="У верхних прудов",x=m.origin.x,z=m.origin.z,
		dx=m.basis.z.x,dz=m.basis.z.z,view=0,custom=true})
	rect(m,1.859,.544)

func bin(m:Transform3D) -> void:
	var p:=m.origin
	rod(p,p+U*.663,.204,DARK)
	for j in 14:
		var bar:=m.rotated_local(U,j*TAU/14.)
		part(bar,Vector3(0,.083,.194),.081,.536,.053,BOARD,"post")
	ring(p+U*.661,U,.218,.019,ALU)
	obstacle(p,.211)

func lighting(f:Transform3D) -> void:
	lamps.append(f)
	obstacle(f.origin,.114)
	t.lamp_pos.append(f.origin+U*3.351)

func floor_frame(x:float,z:float,yaw:float) -> Transform3D:
	return Transform3D(Basis(U,yaw),t.gy(x,z))

func onshore(m:Transform3D,x:float,z:float) -> Transform3D:
	var p:=m*Vector3(x,0,z)
	return Transform3D(m.basis,t.gy(p.x,p.z))

func quay() -> void:
	var poly:Array=t.d.water[4].poly
	var remainder:=8.79
	for j in poly.size()-1:
		var a:=Vector2(poly[j][0],poly[j][1])
		var b:=Vector2(poly[j+1][0],poly[j+1][1])
		var mid:=(a+b)*.5
		var m:=Transform3D(Basis(U,-(b-a).angle()),Vector3(mid.x,5.627,mid.y))
		var d:=a.distance_to(b)
		var urban:=j>=19 or j==0
		if urban:
			# Cut stone along the long paved promenade and the ends of the dams.
			part(m,Vector3(0,-1.549,-.671),d+.27,1.465,1.388,BLOCK,"stone")
			var count:=ceili(d/1.683)
			for k in count:
				var p:=pos(m,d*((k+.5)/count-.5),0,0)
				part(p,Vector3(0,-.153,-.319),d/count-.015,.17,.743,PALE.darkened(dice.randf_range(0,.1)),"stone")
				part(p,Vector3(0,-.83,.061),d/count-.018,.654,.092,STONE.darkened(dice.randf_range(.046,.213)),"stone")
			t.add_deck(pos(m,0,0,-.643),d+.032,1.413,m.origin.y+.017)
			if d>17.:
				var joints:=[.0,.172,.291,.388]
				for k in 3:
					var v:=pos(m,0,-joints[k+1],.258+.371*k)
					part(v,Vector3(0,-.177,0),d,.174,.389,STONE.lightened(.131*k),"stone")
					t.add_deck(v,d,.393,v.origin.y)
		# The remainder of the cove is soft shore with intermittent riprap.
		for k in ceili(d*(1.442 if urban else 2.45)):
			var q:=m*Vector3(dice.randf_range(-.5,.5)*d,dice.randf_range(-1.04,-.824),dice.randf_range(.083,1.178))
			var scale_:=dice.randf_range(.115,.359)
			var b_:=Basis.from_euler(Vector3(dice.randf()*.512,dice.randf()*TAU,dice.randf()*.475))
			stone_rows.append(Transform3D(b_.scaled_local(Vector3(1,.714,1.377)*scale_),q))
			stone_tint.append(STONE.darkened(dice.randf_range(.066,.467)))
		while remainder<d:
			var u:=remainder-d*.5
			var offset:= -10.14 if j in [23,24] else (-7.145 if urban else -9.379)
			if j==28:offset=-4.854
			var mark:=onshore(m,u,offset)
			if keep_clear(mark.origin) and t.water_at(mark.origin.x,mark.origin.z)< -500 and mark.origin.y<7.025 and mark.origin.distance_to(Vector3(-795.,5.6,210.))>5.33:
				lighting(mark)
				if j in [23,24,16,6] or (j in [25,28] and u<0):
					var bench:=onshore(m,u+3.516,offset+.927)
					if bench.origin.y<6.287 and keep_clear(bench.origin):
						seat(bench)
						bin(onshore(m,u+5.057,offset+.819))
			remainder+=18.28 if urban else 24.62
		remainder-=d
	# Narrow ornamental strip beside the lane, with openings for the approaches.
	for i in 12:
		var center:=Vector2(-756.7,408.626)+Vector2(12.784,-12.18)*i
		var g:=floor_frame(center.x,center.y,-2.381)
		for j in 8:
			var q:=onshore(g,j*.815,0)
			if q.origin.y<5.55 or q.origin.y>6.313:continue
			bushes.append(q.scaled_local(Vector3(.655,dice.randf_range(.276,.459),.561)))
	# Matching stair by the street crossing above the NE bend.
	var gate:=floor_frame(-586.32,217.25,-.802)
	for s:int in [-1,1]:
		var m:=onshore(gate,s*3.47,1.393)
		bin(m)
		lighting(onshore(gate,s*4.631,.29))

func west_basin() -> void:
	# Quiet end of the cascade by the residential quarter on Mendeleyeva.
	var deck:=Transform3D(Basis(U,-2.307),Vector3(-890.5,9.33,511.77))
	for j in 4:
		var b:=deck.rotated_local(U,j*PI*.5)
		for i in range(-2,3):
			var p:=onshore(b,i*.873,5.867)
			bushes.append(p.scaled_local(Vector3(.538,.416,.546)))
		var edge:=onshore(b,3.535,5.232)
		lighting(edge)
		seat(onshore(b,0,4.637).rotated_local(U,PI))
	drillers(pos(deck,0,.0,0,PI))
	var poly:Array=t.d.water[2].poly
	for j in range(13,21):
		var a:=Vector2(poly[j][0],poly[j][1])
		var b:=Vector2(poly[j+1][0],poly[j+1][1])
		var mid:=(a+b)*.5
		var m:=floor_frame(mid.x,mid.y,-(b-a).angle())
		for i in ceili(a.distance_to(b)/9.1):
			var p:=onshore(m,(dice.randf()-.5)*a.distance_to(b),-2.67)
			if p.origin.y<7.164:continue
			for k in 5:
				var shade:=onshore(p,k*.749,-.186)
				var sc:=dice.randf_range(.315,.786)
				bushes.append(shade.scaled_local(Vector3(sc*1.377,sc,sc)))

func drillers(f:Transform3D)->void:
	# The marker on the Burovikov walk is a short irregular granite boulder with a bevelled face.
	part(f,-U*.178,6.548,.223,6.55,Color("be6557"),"paver")
	t.add_deck(f,6.548,6.55,f.origin.y+.045)
	var bed:=pos(f,0,.045,0)
	part(bed,Vector3.ZERO,2.918,.153,2.914,STONE,"stone")
	part(bed,U*.136,2.669,.038,2.698,Color("534032"),"stone")
	for i in 4:
		var b:=bed.rotated_local(U,i*PI*.5)
		for j in 3:
			part(b,Vector3((j-1)*.924-.069,.147,1.396),.913,.047,.142,BLOCK.lightened(dice.randf()*.25),"stone")
	rect(bed,2.896,2.896)
	var slab:=pos(bed,-.027,.149,.124)
	monolith(slab,[[-.056,.439,-.043],[.196,.721,.107],[.395,.865,.057],[.896,.816,-.078],
		[.985,.732,-.138],[1.129,.419,-.144],[1.159,.194,-.164],[1.173,.03,-.148]],
		Color("914332"),.923,557341,1.047,.927)
	# Tilt the tablet by the same angle as the cut plane, with a slim bronze rim.
	var q:=pos(slab,-.022,.712,1.047-.927*.712).rotated_local(R,-atan(.927))
	part(q,-U*.206,.551,.412,.048,Color("2e2f30"),"steel")
	for s:int in [-1,1]:
		part(q,Vector3(.0,s*.181,.025),.501,.004,.004,BRASS,"steel")
		part(q,Vector3(s*.25,-.181,.025),.004,.363,.004,BRASS,"steel")
		for sx in [-1,1]:
			ball(q*Vector3(.226*s,.161*sx,.026),Vector3.ONE*.008,BRASS,"steel",7)
	var ink:=Color("d9d4c3")
	letters("АЛЛЕЯ",pos(q,.0,.096,.029),.189,.048,ink,.005)
	letters("БУРОВИКОВ",pos(q,.0,.024,.029),.369,.05,ink,.005)
	letters("ЛЕНИНОГОРСК",pos(q,.0,-.071,.029),.267,.024,ink,.004)
	letters("2015",pos(q,.0,-.119,.029),.083,.022,ink,.004)
	t.small_lamp(f*Vector3(1.957,3.124,.425),.271)
