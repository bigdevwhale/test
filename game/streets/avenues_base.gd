extends "res://game/commercial.gd"
## Shared masonry for the measured elevations on the two central avenues.
## Each wall's origin is the centre of its bottom edge, +Z faces outside.

const ASH := Color("767877")
const WHITE := Color("e9e9e2")
const MORTAR := Color("bbb4aa")
const IRON := Color("343637")
const DRAIN := Color("999892")
const GRIT := Color("736c64")
const COPING := Color("d3d0c7")

var site: String
var house: Dictionary
var footprint := PackedVector2Array()
var floors: int
var storey: float
var base: float
var height: float
var pitched: bool
var wall_color: Color
var plinth: Color
var roof_color: Color
var finish: String


func build(b: Dictionary) -> void:
	house = b
	site = b.avenue.tag
	floors = int(b.lv)
	dice.seed = int(b.id)
	roof_color = Color(b.roof)
	base = .78
	storey = 2.92
	wall_color = CREAM
	plinth = GRIT
	finish = "plaster"
	pitched = true
	design()
	height = base + floors*storey + .37

	# Keep the wings and recesses at the junctions. The same geometry
	# drives the footprint, kerbs, stairs and trampled areas in the bake.
	var edges: Array = b.avenue.walls
	var longest := PackedFloat32Array([0.,0.,0.,0.])
	footprint.clear()
	for edge in edges:footprint.append(Vector2(edge[0],edge[1]))
	t.block(footprint)
	for i in edges.size():
		var length_ := footprint[i].distance_to(footprint[(i+1)%edges.size()])
		var side := int(edges[i][2])
		longest[side] = maxf(longest[side],length_)
	for i in edges.size():
		var a := footprint[i]
		var b1 := footprint[(i+1)%edges.size()]
		var mid := a.lerp(b1,.5)
		var right := Vector3(b1.x-a.x,0.,b1.y-a.y).normalized()
		var f := Transform3D(Basis(right,U,right.cross(U)),Vector3(mid.x,b.y,mid.y))
		var w := a.distance_to(b1)
		var side := int(edges[i][2])
		var primary := w+.01>=longest[side]
		elevation(f,w,side,edges[i][3],primary)
	cap()


func design() -> void:
	pass


func elevation(f: Transform3D,w: float,_side: int,_stairs: Array,_primary: bool) -> void:
	masonry(f,w)


func plane(f: Transform3D,w: float,h: float,c: Color,mat := "plaster") -> void:
	if t.restoring:return
	var a := f.origin - f.basis.x*(.5*w)
	var b := f.origin + f.basis.x*(.5*w)
	t.quad(mat,a,b,b+U*h,a+U*h,c,Rect2(0.,0.,w,h))


func masonry(f: Transform3D,w: float) -> void:
	plane(pos(f,0.,-3.68,0.),w,base+3.68,plinth,"stone")
	plane(pos(f,0.,base,0.),w,height-base,wall_color,finish)
	# Drip ledge and a weathered metal cap. Real physical width is kept
	# here because several footways are less than three metres long.
	part(f,Vector3(0.,base-.135,.025),w+.102,.122,.114,plinth.lightened(.11),"stone")
	part(f,Vector3(0.,base-.017,.043),w+.135,.032,.144,DRAIN,"enamel")
	part(f,Vector3(0.,height-.164,.052),w+.21,.16,.17,COPING)
	part(f,Vector3(0.,height-.046,.11),w+.375,.058,.222,roof_color,"enamel")


func cap() -> void:
	if t.restoring:return
	var y := float(house.y)+height
	if site in ["L2a","L2"]:
		residence_roof()
		return
	if pitched:
		if house.poly.is_empty():
			t.hip(house.rect,y,roof_color)
		else:
			t.poly_hip(footprint,y,roof_color,house.rect)
		return
	horizontal(y,roof_color)
	# Every vent sits inside the footprint even on L-shaped roofs.
	var r: Array = house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],y,r[1]))
	var n := maxi(1,roundi(r[2]/17.8))
	for i in n:
		var b := pos(f,r[2]*((i+.5)/n-.5),0.,-1.6 if i%2 else 1.31)
		if Geometry2D.is_point_in_polygon(Town.v2(b.origin),footprint):
			vent(b,.94,.71 if i%2 else .96)


func residence_roof() -> void:
	# The two long ridges are parallel in the field. OSM numbers them in
	# opposite directions, so local +X is explicitly the end at the dam.
	var r: Array=house.rect
	var red := site=="L2a"
	var f := Transform3D(Basis(U,-float(r[4])+(0. if red else PI)),
			Vector3(r[0],float(house.y)+height,r[1]))
	var hx := float(r[2])*.5+.445
	var hz := float(r[3])*.5+.445
	var rise := 2.64 if red else 2.392
	var ridge := hx-hz*.957
	var slant := Vector2(hz,rise).length()
	var edge := roof_color.darkened(.27)
	var sheet := roof_color
	sheet.a=.803
	for s: float in [-1.,1.]:
		var a := f*Vector3(-s*hx,0.,s*hz)
		var b := f*Vector3(s*hx,0.,s*hz)
		var c := f*Vector3(s*ridge,rise,.0)
		var d := f*Vector3(-s*ridge,rise,.0)
		var e := f*Vector3(s*hx,0.,-s*hz)
		t.quad("av_skin",a,b,c,d,sheet,Rect2(0,0,hx*2.,slant))
		t.quad("av_skin",b,e,c,c,sheet,Rect2(0,0,hz*2.,slant))
		for p: Vector3 in [b,e]:
			rod(p,c,.06,roof_color,"enamel",6,-1.,false)
		part(f,Vector3(0.,-.145,s*hz),2.*hx+.073,.169,.089,edge if red else COPING,"enamel")
		part(f,Vector3(s*hx,-.145,0.),.092,.169,2.*hz,edge if red else COPING,"enamel")
	# The soffit closes the underside even from street level.
	part(f,Vector3(0.,-.119,.0),hx*2.,.105,hz*2.,edge if red else COPING)
	rod(f*Vector3(-ridge,rise,.0),f*Vector3(ridge,rise,.0),.074,roof_color,"enamel",7)
	if red:
		# Three triangular vents face the running field only. Their small
		# gables cut into the main roof rather than floating above the slope.
		for x: float in [-20.25,.04,20.33]:
			var q := pos(f,x,rise-.995,-3.61,PI)
			var a := q*Vector3(-1.334,-.331,.0)
			var b := q*Vector3(1.334,-.331,.0)
			var c := q*Vector3(.0,.956,.0)
			var d := q*Vector3(.0,.956,-3.57)
			t.quad("av_skin",a,b,c,c,sheet,Rect2(.0,.0,2.668,1.287))
			t.quad("av_skin",d,a,c,c,sheet,Rect2(.0,.0,3.57,1.85))
			t.quad("av_skin",b,d,c,c,sheet,Rect2(.0,.0,3.57,1.85))
			var m := q*Vector3(-.69,.041,.039)
			var n := q*Vector3(.69,.041,.039)
			var v := q*Vector3(.0,.693,.039)
			t.quad("paint",m,n,v,v,COPING,Rect2(0,0,1.38,.652))
			for j in 4:part(q,Vector3(0.,.111+j*.124,.044),.804-j*.186,.05,.036,SLATE)
			for p: Vector3 in [a,b]:rod(p,c,.055,edge,"enamel",6)
			rod(c,d,.057,edge,"enamel",6)
	# Square vents are visible against the sky, including at the short ends.
	var ducts := [-28.8,-23.36,-14.53,-10.51,-5.17,2.25,7.14,14.31,23.28] if red else [
			-21.42,-18.48,-15.27,-12.1,-8.92,-5.75,-2.62,.65,3.86,7.12,10.22,13.43,16.67,19.92]
	for x: float in ducts:
		var y := rise-(.14 if red else .34)
		var q := pos(f,x,y,-.286 if red else -.822)
		part(q,Vector3(0.,-.329,0.),.514,.792,.426,roof_color,"enamel")
		part(q,Vector3(0.,.46,0.),.469,.091,.381,IRON,"enamel")
		part(q,Vector3(0.,.55,0.),.617,.058,.521,edge,"enamel")
	for s: float in [-1.,1.]:
		var q := pos(f,s*(ridge+2.356),rise-.982,.0)
		part(q,Vector3(0.,-.39,.0),.418,.927,.652,roof_color,"enamel")
		part(q,Vector3(0.,.509,.0),.46,.125,.694,IRON,"enamel")
		part(q,Vector3(0.,.667,.0),.54,.069,.784,edge,"enamel")
		if red:
			var r0 := pos(f,s*16.27,rise-1.91,-4.70)
			part(r0,Vector3(0.,-.22,.0),.535,.964,.436,roof_color,"enamel")
			part(r0,Vector3(0.,.74,.0),.646,.086,.565,edge,"enamel")


func horizontal(y: float,c: Color) -> void:
	var p := footprint.duplicate()
	if not Geometry2D.is_polygon_clockwise(p):p.reverse()
	var ix := Geometry2D.triangulate_polygon(p)
	for i in range(0,ix.size(),3):
		var a := p[ix[i]]
		var b := p[ix[i+1]]
		var d := p[ix[i+2]]
		# Triangulation order depends on input winding.
		if (b-a).cross(d-a)>0.:
			var tmp := d
			d = b
			b = tmp
		var h := Vector3(d.x,y,d.y)
		t.quad("stone",Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),h,h,c,Rect2(0.,0.,7.1,4.23))


func pipes(f: Transform3D,w: float,inset := .46) -> void:
	if w<6.:return
	for s: float in [-1.,1.]:
		var place := pos(f,s*(w*.5-inset),.284,.168)
		t.blocks.add(5,place.scaled_local(Vector3(1.,height-.411,1.)))


func number(f: Transform3D,wide := false) -> void:
	var lenina := site.begins_with("L")
	var name_ := "ЛЕНИНА" if lenina else ("ДОБРОЛЮБОВА" if site.begins_with("D") else "50 ЛЕТ ПОБЕДЫ")
	if site.begins_with("E"):name_ = "ЭНГЕЛЬСА"
	if site.begins_with("N"):name_ = "НАБЕРЕЖНАЯ"
	if site.begins_with("M"):name_ = "МЕНДЕЛЕЕВА"
	if site.begins_with("S"):name_ = "СТЕПНАЯ"
	if site.begins_with("U"):name_ = "СУВОРОВА"
	if site.begins_with("O"):name_ = "КОШЕВОГО"
	var num := site.substr(1).replace("a","А")
	var w := (1.34 if lenina else 1.64) if wide else .65
	var h := .37 if wide else .426
	var blue := Color("214784")
	part(f,Vector3.ZERO,w,h,.043,WHITE,"enamel")
	part(f,Vector3(0,.014,.026),w-.032,h-.028,.019,blue,"enamel")
	if wide:
		letters(name_,pos(f,-.252,.183,.054),w-.684,.128,WHITE,.012)
		letters(num,pos(f,w*.5-.274,.184,.054),.32 if num.length()>1 else .166,.217,WHITE,.012)
		part(f,Vector3(w*.5-.517,.037,.039),.01,.285,.017,WHITE,"enamel")
	else:
		letters(name_,pos(f,0.,.324,.056),.504,.078,WHITE,.012)
		letters(num,pos(f,0.,.154,.056),.33 if num.length()>1 else .162,.188,WHITE,.012)


func stair(f: Transform3D,classic := false) -> void:
	part(f,Vector3(0.,-.91,.684),2.39,1.043,1.428,GRIT,"stone")
	t.blocks.stairwell(pos(f,0.,0.,.059),classic)
	if classic:
		for s: float in [-1.,1.]:
			part(f,Vector3(s*1.049,.122,.162),.236,2.737,.342,CREAM)
		part(f,Vector3(0.,2.884,.269),2.51,.163,.683,CHALK)
		part(f,Vector3(0.,3.047,.286),2.65,.076,.737,ZINC,"enamel")
	else:
		part(f,Vector3(1.131,1.31,.119),.396,.484,.086,Color("346a83"),"enamel")
		part(f,Vector3(1.131,1.342,.169),.336,.358,.021,WHITE)


func service(f: Transform3D,w: float,n: int,tinted := false) -> void:
	# Utility grilles at the height of the raised cellar.
	if w<6. or base<.56:return
	for i in n:
		var x := ((i+.5)/n-.5)*w
		part(f,Vector3(x,.158,.016),.764,.244,.049,Color("214d8c") if tinted else SLATE,"enamel")
		for j in 3:
			part(f,Vector3(x,.19+j*.065,.05),.683,.026,.043,Color("6180ab") if tinted else ASH,"enamel")


func gas(f: Transform3D,w: float,y: float,c := Color("d6af57")) -> void:
	if w<4. or t.restoring:return
	var x := w*.5-.16
	pipe([f*Vector3(-x,.202,.298),f*Vector3(-x,y-.122,.298),f*Vector3(-x+.118,y,.298),
		  f*Vector3(x-.117,y,.298),f*Vector3(x,y-.122,.298),f*Vector3(x,.23,.298)],.041,c,"enamel",8)
	var n := maxi(1,roundi(w/5.15))
	for i in n:
		var bracket := pos(f,(i+.5)*w/n-w*.5,y-.06,.151)
		part(bracket,Vector3.ZERO,.056,.053,.359,DRAIN,"steel")


func gable(f: Transform3D,w: float,d: float,rise: float,c: Color,trim := WHITE) -> void:
	# A projecting small pediment and two pitched planes.
	var a := f*Vector3(-.5*w,0.,d)
	var b := f*Vector3(.5*w,0.,d)
	var v := f*Vector3(0.,rise,d)
	var back := f.basis.z*d
	t.quad("paint",a,b,v,v,trim,Rect2(0,0,w,rise))
	t.quad("metal",a-back,a,v,v-back,c,Rect2(0,0,d,.5*w))
	t.quad("metal",b,b-back,v-back,v,c,Rect2(0,0,d,.5*w))
	part(f,Vector3(0,-.071,d*.5),w,.077,d,trim)
	for s: float in [-1.,1.]:
		var edge := pos(f,s*.25*w,.5*rise,d)
		edge.basis = edge.basis*Basis(B,-s*atan2(rise,.5*w))
		part(edge,Vector3(0,-.052,0.),Vector2(.5*w,rise).length()+.081,.11,.119,trim)


func arch(f: Transform3D,radius: float,rise: float,width: float,c: Color,mat := "paint") -> void:
	var points := PackedVector3Array()
	for i in 25:
		var a := i*PI/24.
		points.append(f*Vector3(cos(a)*radius,sin(a)*rise,0.))
	pipe(points,width,c,mat,7)


func canopy(f: Transform3D,w: float,d: float,h: float,c: Color) -> void:
	# Bent sheet on curved metal brackets, seen at Gasovik and Top Okna.
	var previous := Vector3(0,h,0)
	for j in range(1,10):
		var p := Vector3(0,h*cos(j*PI/18.),d*sin(j*PI/18.))
		var end := f.basis.x*w*.5
		var a := f*previous
		var b := f*p
		t.quad("metal",b-end,b+end,a+end,a-end,c,Rect2(0,0,w,a.distance_to(b)))
		t.quad("paint",b+end-U*.019,b-end-U*.019,a-end-U*.019,a+end-U*.019,c.darkened(.21),Rect2(0,0,w,.46))
		previous = p
	var n := maxi(2,roundi(w/1.26))
	for i in n+1:
		var x := w*((i+.032)/(n+.064)-.5)
		var path := PackedVector3Array()
		for j in 10:path.append(f*Vector3(x,h*cos(j*PI/18.)-.025,d*sin(j*PI/18.)))
		pipe(path,.026,WHITE,"enamel",6)
	part(f,Vector3(0,-.081,d),w+.064,.103,.071,c,"enamel")


func display_glass(f: Transform3D,w: float,h: float,mirror := false) -> void:
	var a := f.origin - f.basis.x*(.5*w)
	var b := a + f.basis.x*w
	var c := Color(1. if mirror else .0,dice.randf(),.35)
	t.quad("av_glass",a,b,b+U*h,a+U*h,c,Rect2(0.,0.,1.,1.))


func ramp(f: Transform3D,w: float,length_: float,rise: float) -> void:
	# Positive Z is downhill. The deck is stepped by less than a shoe
	# sole for collision, while the actual stone face is one sloping slab.
	var pitch := atan2(rise,length_)
	var slope := f.translated_local(U*rise).rotated_local(R,pitch)
	var full := Vector2(length_,rise).length()
	part(slope,Vector3(0.,-.142,.5*full),w,.142,full,Color("938c83"),"stone")
	var n := maxi(9,ceili(rise/.045))
	for i in n:
		var step := pos(f,0.,0.,length_*(i+.5)/n)
		t.add_deck(step,w,length_/n+.02,f.origin.y+rise*(1.-(i+.5)/n))
	for s: float in [-1.,1.]:
		var x := s*(.5*w-.055)
		var a := f*Vector3(x,rise,.0)
		var b := f*Vector3(x,.0,length_)
		t.rail(Town.v2(a),Town.v2(b))
		for y_ in [.13,.48,.96]:
			rod(a+U*y_,b+U*y_,.032 if y_>.9 else .022,ALU,"steel",7)
		var count := maxi(2,roundi(length_/1.32))
		for j in count+1:
			var p := a.lerp(b,float(j)/count)
			rod(p-U*.088,p+U*.96,.032,ALU,"steel",7)
