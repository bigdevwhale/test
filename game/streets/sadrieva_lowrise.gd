extends "res://game/streets/kutuzova_courts.gd"
## Short blocks on Sadrieva and Mira. Facing is taken from the wall
## seen in the reference, which is not always the entrance side.

const Roof = preload("res://game/streets/belinskogo_base.gd")
# Wall, pier, plinth, common balcony colour, storey height, raised base.
const LOW := {
	"SD26":["e9c7ab","dbab9f","82817c","432d2c",3.046,.92],
	"SD28":["edd2b5","d9ad9e","8a847b","544440",3.06,.87],
	"SD30":["e3cbae","d7b1a2","837e77","bdad89",3.073,.94],
	"SD32":["c3dcd4","abcbbf","8e8984","d5c9ad",3.04,.641],
	"SD34":["f2d5a5","eddfbc","999388","287c92",3.045,.92],
	"SD36":["ead3a4","f1e0bc","92897b","297885",3.131,1.008],
	"SD38":["e8c57e","f2dbb5","8d8a82","25798c",3.122,1.074],
	"SD42":["eccca8","d7aea0","87847b","438784",3.06,1.09],
	"SD44":["ebcaa7","dfab9d","827b72","2e797d",3.033,1.048],
	"SD48":["e6c6a9","d5ab99","87837b","337e86",3.07,1.052],
	"SD50":["e9dfcf","d5ad9e","898681","8c8987",3.11,.701],
	"SD11":["e6e1d5","dea987","8e6d57","7d5b44",3.238,.442],
	"GR19":["f1e8dd","e2ae98","a13e37","886f57",3.064,.74],
	"LM24":["f0e2d7","dfa793","973832","845949",3.087,.81],
	"LM30a":["d9c6ac","e4ddd2","896e64","6f6052",3.042,.842],
	"MR1":["8fa9a8","bcd3cb","888684","427892",2.978,.664],
	"MR2":["86a3a0","a8c6bf","888a7f","39789b",2.956,.702],
	"MR3":["8ca7a8","bad0c9","8b8b85","47788e",2.977,.643],
	"MR7":["93adad","b4cdc8","858580","457f9d",2.966,.671],
	"PS5":["d9c3aa","ecd8ba","87847a","dbc9aa",2.978,.631],
	"PS6":["d6c1a6","e9d9b8","88796d","c8b596",3.008,.673],
	"PS10":["cebaa6","e7d0bc","86796a","939394",2.989,.727],
}

# Enclosures and the broad, three-light windows between them. The dark
# balcony frames at the ends match the rebuilt houses north of Lermontova.
const PASTELS := {
	"SD26":"bWbWWbWb", "SD28":"bWwDbwWb", "SD30":"eWeWWbWe",
	"SD32":"eWLeWbWe", "SD34":"mWmWWmWm", "SD42":"mWeWWeWm",
	"SD44":"mWmWWmWm", "SD48":"mWmWWmWm",
	"SD36":"DWDmWDWWmW", "SD38":"WmWWmDWWDD", "SD50":"DWDWDWDbbW",
}

var _corner := -1
var _doors_built := 0


func set_design(values: Array) -> void:
	edge_id=-1
	_corner=int(house.avenue.get("corner",-1))
	_doors_built=0
	wall_color=Color(values[0])
	band=Color(values[1])
	plinth=Color(values[2])
	balcony=Color(values[3])
	storey=float(values[4])
	base=float(values[5])
	finish="plaster" if values.size()<7 else String(values[6])
	pitched=values.size()<8 or bool(values[7])


func design() -> void:
	set_design(LOW[site])


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	start_wall(f,w)
	if w<1.46:return
	match site.substr(0,2):
		"MR":sky_blue(f,w,side,stairs)
		"PS":annex(f,w,stairs)
		_:
			if site=="SD36" and edge_id==2:shop_corner(f,w)
			elif PASTELS.has(site):
				if edge_id==_corner:
					# The gable and the oriel are on the street wall, see _crest.
					for k in 2:
						if k==0 or site!="SD36":frame_light(f,.0,k,1.3,.789,1.55)
					if site=="SD36":
						pastel_bay(pos(f,.0,base+storey,.07),2.5,Color("2c8f92"),false)
						part(f,Vector3(.0,-.7,.06),w+.06,base+.62,.12,Color("7b2832"),"siding_wall")
					return
				short_block(f,w,side,stairs,primary)
			else:
				plaster_wings(f,w,side,stairs,primary)
	if w>8.:pipes(f,w,.325)


func shop_corner(f: Transform3D,w: float) -> void:
	# The wall of Lermontova 21 with three shop doors, panorama of May 2025.
	var white := Color("ebe6d8")
	var sea := Color("2c8f92")
	var ochre := Color("d9b469")
	var wine := Color("7b2832")
	part(f,Vector3(.0,-.7,.03),w+.06,base+.62,.1,wine,"siding_wall")
	for x: float in [-w*.5+.3,-1.75,2.55,5.05]:part(f,Vector3(x,base,.02),.42,height-base-.35,.07,white)
	for y: Array in [[base+storey-.75,.72],[height-.72,.4]]:part(f,Vector3(3.8,y[0],.015),2.05,y[1],.05,ochre)
	for x: float in [-4.95,.3,3.75]:frame_light(f,x,1,1.32,.788,1.584,false)
	pastel_bay(pos(f,-3.05,base+storey,.064),2.35,sea,true)
	frame_light(f,3.75,0,1.5,.789,1.584,false)
	# Two white doors and the dark one under the black awning.
	for q: Array in [[-5.05,1.1,ALU],[-2.4,1.25,ALU],[.45,1.15,SLATE]]:
		var g := pos(f,q[0],0.,.06)
		var y := t.gy(g.origin.x,g.origin.z).y-f.origin.y
		flight(pos(f,q[0],y,.06),q[1]+.5,1.,2,.15,Color("9d968b"),false)
		doors(pos(f,q[0],y+.3,.1),q[1],2.2,1)
	window(pos(f,-3.55,.75,.09),.8,1.55,1,1.3)
	_awning(pos(f,-5.05,2.72,.06),1.75,.62,.9,Color("4c3f38"))
	_awning(pos(f,.45,2.72,.06),2.15,.85,1.05,Color("26282a"))
	part(f,Vector3(-.95,.75,.07),.95,1.75,.04,Color("7fae35"),"enamel")
	part(f,Vector3(-.85,.95,.1),.55,1.,.02,SLATE,"enamel")
	part(f,Vector3(2.05,.45,.07),1.35,1.2,.04,Color("8dbb3c"),"enamel")
	for x: float in [1.72,2.38]:part(f,Vector3(x,.55,.1),.46,.72,.02,Color("33393a"),"enamel")
	var dish := f*Vector3(-.75,base+storey+.95,.45)
	rod(dish,dish+f.basis.z*.08,.42,Color("c9cbc8"),"enamel",18)
	rod(f*Vector3(-.75,base+storey+.6,.05),dish,.02,DRAIN,"steel",5)
	# Small triangular vent and the sheet flue on the slope.
	var vent := pos(f,-1.3,height+1.2,-1.9)
	for s: float in [-1.,1.]:
		t.quad("metal",vent*Vector3(s*.85,0,0),vent*Vector3(0,1.15,0),vent*Vector3(0,1.15,-2.2),vent*Vector3(s*.85,0,-2.2),sea,Rect2(0,0,1,1))
	t.quad("enamel",vent*Vector3(-.85,.0,-.05),vent*Vector3(.85,.0,-.05),vent*Vector3(.01,1.15,-.05),vent*Vector3(-.01,1.15,-.05),sea.lightened(.1),Rect2(0,0,1,1))
	t.quad("enamel",vent*Vector3(-.4,.14,.0),vent*Vector3(.4,.14,.0),vent*Vector3(.02,.7,.0),vent*Vector3(-.02,.7,.0),SLATE,Rect2(0,0,1,1))
	part(f,Vector3(1.,height+1.2,-3.1),.8,3.5,.65,sea,"metal")
	part(f,Vector3(1.,height+4.7,-3.1),1.,.1,.8,sea,"metal")
	part(f,Vector3(w*.5-.62,2.75,.05),.78,.62,.05,Color("2b51a0"),"enamel")
	letters("21",pos(f,w*.5-.62,3.22,.08),.46,.34,WHITE,.008)


func _awning(f: Transform3D,w: float,rise: float,depth: float,c: Color) -> void:
	for i in 10:
		var a := PI*i/10.
		var b := PI*(i+1)/10.
		var p := f*Vector3(-cos(a)*w*.5,sin(a)*rise,0)
		var q := f*Vector3(-cos(b)*w*.5,sin(b)*rise,0)
		var d := f.basis.z*depth
		t.quad("metal",p+d,q+d,q,p,c,Rect2(0,0,.3,depth))
		t.quad("enamel",f*Vector3(-cos(a)*w*.5,0,depth),f*Vector3(-cos(b)*w*.5,0,depth),q+d,p+d,c.darkened(.1),Rect2(0,0,.3,rise))
	part(f,Vector3(.0,-.05,depth*.5),w,.05,depth,c.darkened(.3),"enamel")


func start_wall(f: Transform3D,w: float) -> void:
	edge_id+=1
	dice.seed=int(house.id)*79+edge_id
	masonry(f,w)


func cap() -> void:
	if site=="SD36":
		if not t.restoring:_corner_roof()
		return
	if site=="MR8":
		# Pitched red roof with broad flues and small gables, av_sdy_MR8, atmos_s1162.
		if t.restoring:return
		var e: Array=house.rect
		var g := Transform3D(Basis(U,-e[4]),Vector3(e[0],house.y+height,e[1]))
		_mr_gable(g,e[2],e[3],3.7)
		for i in 9:
			var u: float=e[2]*((i+.5)/9.-.5)
			part(pos(g,u,2.1,-1. if i%2 else 1.),Vector3.ZERO,1.5 if i%3 else .9,1.75,.75,roof_color.darkened(.16),"metal")
		return
	if not LOW.has(site) or not house.poly.is_empty():
		super.cap()
		return
	if t.restoring:return
	var r: Array=house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],house.y+height,r[1]))
	var rise: float=clampf(float(r[3])*.187,1.802,2.423)
	# Steep roofs of the three short houses of Mira (av_sdy_MR2, MR3, atmos_s1162_1).
	if site in ["MR1","MR2","MR3"]:rise=3.05
	Roof.new(t,range_end).shed_roof(f,r[2]+.883,r[3]+.956,rise,roof_color)
	var n := maxi(1,roundi(r[2]/17.89))
	for i in n:
		var hood := pos(f,r[2]*((i+.5)/n-.5),rise*.414,1.481 if i%2 else -1.237)
		var hue := Color("926654") if site=="MR7" else roof_color.darkened(.13)
		part(hood,Vector3.ZERO,.664,rise*.534+.38,.462,hue,"metal")
		part(hood,Vector3(0.,rise*.534+.31,.0),.743,.101,.551,ZINC,"metal")


# Two slopes with a broad overhang between brick gables (atmos_s1162, atmos_pb4_m1).
func _mr_gable(g: Transform3D,w: float,d: float,rise: float) -> void:
	var x := w*.5+.75
	var z := d*.5+.8
	var drop := rise*.8/(d*.5)
	for s: float in [-1.,1.]:
		var a := g*Vector3(-s*x,-drop,s*z)
		var b := g*Vector3(s*x,-drop,s*z)
		var c := g*Vector3(s*x,rise,0)
		var e := g*Vector3(-s*x,rise,0)
		t.quad("metal",a,b,c,e,roof_color,Rect2(0,0,w,Vector2(z,rise+drop).length()))
		t.quad("paint",b-U*.07,a-U*.07,e-U*.07,c-U*.07,roof_color.darkened(.35),Rect2(0,0,4,2))
		rod(a,b,.08,roof_color.darkened(.1),"enamel",6)
		# Gable wall and the white bargeboards of this end.
		var m: Vector3 = g*Vector3(s*w*.5,0,s*d*.5)
		var n := g*Vector3(s*w*.5,0,-s*d*.5)
		var south: bool = m.z>house.rect[1]+10.
		var p: Vector3 = g*Vector3(s*w*.5,rise,0)
		t.quad("plaster" if south else "brickw",m,n,p,p,Color("e9e4d6") if south else Color("8d826c"),Rect2(0,0,d,rise))
		for k: float in [-1.,1.]:rod(g*Vector3(s*x,-drop,k*z),g*Vector3(s*x,rise,0),.09,Color("e6e3da"),"enamel",6)
	rod(g*Vector3(-x,rise,0),g*Vector3(x,rise,0),.1,roof_color.lightened(.08),"enamel",6)


func _corner_roof() -> void:
	# Lermontova 21: hipped sheet roof, one long ridge over the angled plan.
	# The pitch is read off the panorama of May 2025.
	var y := float(house.y)+height
	var grown := Geometry2D.offset_polygon(footprint,.55,Geometry2D.JOIN_MITER)
	var p: PackedVector2Array = grown[0]
	var a := Vector2(-713.4,1365.2)
	var b := Vector2(-714.3,1386.8)
	var rise := 5.8
	for i in p.size():
		var u := p[i]
		var v := p[(i+1)%p.size()]
		var ru := Geometry2D.get_closest_point_to_segment(u,a,b)
		var rv := Geometry2D.get_closest_point_to_segment(v,a,b)
		var q := [Vector3(u.x,y,u.y),Vector3(v.x,y,v.y),Vector3(rv.x,y+rise,rv.y),Vector3(ru.x,y+rise,ru.y)]
		var wide := u.distance_to(v)
		if ((q[1]-q[0]).cross(q[3]-q[0])+(q[1]-q[0]).cross(q[2]-q[0])).y>0.:t.quad("metal",q[0],q[1],q[2],q[3],roof_color,Rect2(0,0,wide,7.5))
		else:t.quad("metal",q[1],q[0],q[3],q[2],roof_color,Rect2(0,0,wide,7.5))
	var ix := Geometry2D.triangulate_polygon(p)
	for i in range(0,ix.size(),3):
		var c: Array[Vector3] = []
		for j in 3:c.append(Vector3(p[ix[i+j]].x,y-.02,p[ix[i+j]].y))
		if (c[1]-c[0]).cross(c[2]-c[0]).y<0.:t.quad("paint",c[0],c[1],c[2],c[2],WHITE,Rect2(0,0,4,4))
		else:t.quad("paint",c[2],c[1],c[0],c[0],WHITE,Rect2(0,0,4,4))


func street_plate(f: Transform3D,small:=false) -> void:
	var road := String(house.street).replace("улица ","").replace(" улица","").to_upper()
	var label := String(house.number)
	var paint := Color("244880")
	if small:
		part(f,Vector3.ZERO,.613,.459,.048,WHITE,"enamel")
		part(f,Vector3(0.,.019,.028),.578,.417,.027,paint,"enamel")
		letters(label,pos(f,.0,.226,.059),.334 if label.length()>1 else .185,.236,WHITE,.012)
		return
	var w := maxf(1.456,.083*road.length()+.597)
	part(f,Vector3.ZERO,w,.387,.048,WHITE,"enamel")
	part(f,Vector3(0.,.017,.026),w-.037,.352,.028,paint,"enamel")
	part(f,Vector3(w*.5-.451,.033,.049),.013,.32,.012,WHITE,"enamel")
	letters(road,pos(f,-.217,.189,.065),w-.594,.119,WHITE,.011)
	letters(label,pos(f,w*.5-.228,.189,.065),.311 if label.length()>1 else .169,.19,WHITE,.011)


func frame_light(f: Transform3D,x: float,k: int,w: float,y:=.754,h:=1.502,ledge:=false) -> void:
	var a := pos(f,x,base+k*storey+y,.066)
	if not t.restoring:
		part(a,Vector3(.0,-.055,-.052),w+.18,h+.141,.071,band,"plaster")
		if ledge:
			part(a,Vector3(.0,-.122,.053),w+.249,.126,.235,balcony,"enamel")
			part(a,Vector3(.0,h+.062,.024),w+.206,.064,.148,band.darkened(.16))
	t.blocks.room(a,w,h)


func low_stairs(f: Transform3D,w: float,stairs: Array) -> void:
	# Entrance canopies are centred on the paths in the plans. Keep the
	# half-landing lights separate from the habitable floor levels.
	for i in stairs.size():
		var x := float(stairs[i])
		var q := pos(f,x,.0,.055)
		var hue := Color("50616b") if site.begins_with("MR") else Color("4a5355")
		plane(pos(q,.0,base,-.026),2.589,height-base-.397,band)
		_doors_built+=1
		entrance(q,hue,_doors_built)
		frame_light(q,.0,1,1.163,-.289,1.461)
		for s: float in [-1.,1.]:
			var j := i+int(s)
			var gap := .5*absf(float(stairs[j])-x) if j>=0 and j<stairs.size() else .5*w-s*x
			var n := maxi(0,floori((gap-.937)/2.679))
			for c in n:
				var station := x+s*(1.243+(c+.5)*(gap-1.511)/n)
				for k in 2:
					frame_light(f,station,k,1.912 if c==n-1 and gap>7.23 else 1.357)
				if c%2==0:service(pos(f,station,.0,.021),6.1,1)


func pastel_bay(f: Transform3D,w: float,c: Color,glazed: bool) -> void:
	var depth := .763
	var edge := WHITE if glazed else Color("554740")
	if glazed:
		loggia(f,w,c,depth,1)
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(.5*w-.028),.0,depth+.025),.051,storey-.093,.076,edge,"enamel")
		part(f,Vector3(0.,-.065,depth+.062),w+.068,.087,.11,edge,"enamel")
		return
	part(f,Vector3(.0,-.074,.44),w+.136,.132,.95,COPING,"stone")
	part(f,Vector3(.0,.012,.873),w,1.013,.079,Color(c,.54),"av_skin")
	part(f,Vector3(.0,1.021,.877),w+.057,.066,.116,edge,"enamel")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(.5*w-.041),.016,.428),.073,1.028,.911,c,"enamel")
		part(f,Vector3(s*(.5*w-.04),1.014,.424),.068,.068,.903,edge,"enamel")
	doors(pos(f,-.35,.028,.077),.876,2.24,1,WHITE,.747,2.002)
	window(pos(f,.394,.722,.102),.641,1.543,1,.0,WHITE)

func short_block(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	var mint := site=="SD32"
	var stone := Color("bdaf99") if _corner>=0 else Color("8c837d")
	part(f,Vector3(.0,height-.38,.044),w+.18,.198,.175,band)
	part(f,Vector3(.0,height-.205,.12),w+.457,.09,.303,Color("ded6c0"))
	if _corner>=0:
		part(f,Vector3(0.,base+storey-.419,.08),w+.206,.118,.218,band)
		part(f,Vector3(0.,base+storey-.554,.033),w+.144,.135,.136,stone,"stone")
		part(f,Vector3(0.,base-.585,.064),w+.143,.318,.183,stone,"stone")
	for s: float in [-1.,1.]:
		if w<3.41:continue
		part(f,Vector3(s*(.5*w-.324),base+.015,.029),.641,height-base-.396,.107,band)
	if not stairs.is_empty():
		low_stairs(f,w,stairs)
		return
	if side!=0 or not primary:
		var n := maxi(0,roundi(w/5.93))
		for j in n:
			var x := ((j+.5)/n-.5)*w
			if _corner>=0 and w<6.2:continue
			for k in 2:frame_light(f,x,k,1.44,.752,1.512,mint)
		if site=="SD32" and side==1:t.blocks.add(4,pos(f,-2.16,height-1.621,.221))
		service(f,w,2)
		return
	var pattern: String=PASTELS[site]
	var n := pattern.length()
	var dx := (w-1.001)/n
	var pier := -.5*(w-1.001)
	# Paint returns wrap around the jambs. Columns are slightly proud
	# of the plaster and finish with a separate cap at the eaves.
	for j in n:
		var x := pier+(j+.5)*dx
		var token := pattern.substr(j,1)
		var width := 1.887 if token in ["W","w"] else 1.304
		var crest: Array = CREST.get(site,[1e4,0.,0.])
		var street_end: bool = absf(x-crest[0])<crest[1]*.5
		if absf(x-crest[0])<2.3:continue
		if j>0 and not mint and not street_end:
			var dy := .078 if _corner>=0 else .03
			part(f,Vector3(x-.5*dx,base,dy),dx*.277,height-base-.335,dy+.036,band)
			if _corner>=0:part(f,Vector3(x-.5*dx,height-.542,.113),dx*.28+.113,.142,.239,band)
		frame_light(f,x,0,width,.789,1.584,mint)
		if token in ["m","e","b","L"]:
			var paint := balcony if token!="e" else Color("d3c7b2")
			if token=="b" and site in ["SD32","SD50"]:paint=Color("635855")
			var glazed := token!="L" and not (site=="SD34" and j in [0,5])
			pastel_bay(pos(f,x,base+storey,.064),1.949 if token=="m" else 1.884,paint,glazed)
			if j==n-1 and site in ["SD44","SD48","SD32"]:
				var shade := pos(f,x,height-.749,.619)
				shade.basis=shade.basis*Basis(R,.15)
				part(shade,Vector3.ZERO,2.035,.069,1.236,paint.darkened(.17),"metal")
		else:
			frame_light(f,x,1,width,.788,1.584,mint)
		if j%3==0:service(pos(f,x,.0,.029),6.2,1)
	if CREST.has(site):_crest(f)
	street_plate(pos(f,(-1. if _corner!=edge_id-1 else 1.)*(w*.5-.572),2.134,.124),true)
	if mint and not t.restoring:
		var mount := pos(f,.5*w-1.29,height-1.622,.336,-.721)
		rod(mount.origin-U*.291,mount.origin+mount.basis.z*.274,.04,IRON,"steel",7)
		rod(mount.origin,mount.origin+mount.basis.z*.067,.283,WHITE,"enamel",14)


## Gable over the street wall near the crossing: place along the wall, width
## and rise. Bearings from the panoramas of 25 May 2025, the pitch estimated.
const CREST := {"SD50":[-9.9,15.6,3.3],"SD36":[-7.,10.6,3.6],"SD38":[9.6,10.6,3.6]}

func _crest(f: Transform3D) -> void:
	var c: Array = CREST[site]
	var at := pos(f,c[0],.0,.03)
	corner_windows(at,5.)
	gable(pos(at,.0,height-.21,-7.4),c[1],7.95,c[2],roof_color,Color("d9d3c6") if site=="SD50" else wall_color)
	var eye := at*Vector3(0.,height+c[2]*.42,.56)
	if site!="SD50":
		rod(eye,eye+f.basis.z*.05,.42,ASH,"metal",18)
		ring(eye+f.basis.z*.04,f.basis.z,.47,.07,Color("d8c49c"),"stone",20,6)


func corner_windows(f: Transform3D,w: float) -> void:
	# Two-storey polygonal oriel and the peaked pediment at the bend.
	# Its three front planes point at different parts of the intersection.
	var d := .462
	var span := w*.46
	var wing := .5*(w-span)
	var reach := Vector2(wing,d).length()
	var limestone := Color("d8c49c")
	var body := pos(f,.0,.0,d)
	part(f,Vector3(0.,-.405,.166),span,base+.425,.631,plinth,"stone")
	part(f,Vector3(0.,base,.237),span,height-base-.114,.471,wall_color)
	for k in 2:frame_light(body,.0,k,1.306,.793,1.493)
	for s: float in [-1.,1.]:
		var cheek := pos(f,s*(span*.5+wing*.5),0.,d*.5,s*atan2(d,wing))
		part(cheek,Vector3(.0,-.415,-.061),reach,base+.441,.127,plinth,"stone")
		part(cheek,Vector3(.0,base,-.058),reach+.02,height-base-.264,.135,wall_color)
		for y: float in [base-.106,base+storey-.412,height-.429]:
			part(cheek,Vector3(.0,y,.031),reach+.123,.129,.15,limestone)
		for k in 2:frame_light(cheek,.0,k,minf(.68,reach-.26),.844,1.412)
		part(f,Vector3(s*(.5*w+.048),base,.092),.214,height-base-.129,.281,band)
	for y: float in [base-.106,base+storey-.412,height-.429]:
		part(body,Vector3(0.,y,.053),span+.174,.129,.221,limestone)


func plaster_wings(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if not stairs.is_empty():
		low_stairs(f,w,stairs)
		return
	var doctor := site=="SD11"
	var split := site in ["GR19","LM24"]
	if split:
		part(f,Vector3(0.,-.356,.028),w+.029,base+.325,.073,Color(plinth,.53),"av_skin")
		part(f,Vector3(0.,height-.375,.059),w+.263,.266,.22,Color("824e3e"))
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(.5*w-.294),base,.012),.593,height-base-.377,.078,band)
	else:
		part(f,Vector3(.0,height-.373,.057),w+.394,.225,.327,Color("ded6c0"))
	var m := 6 if doctor else (7 if split else maxi(3,roundi(w/3.442)))
	if side!=0 and (site!="GR19" or side!=1):m=maxi(2,roundi(w/4.161))
	var dx := (w-1.52)/m
	for j in m:
		var x := ((j+.5)-.5*m)*dx
		var wid := 1.27 if split else (1.787 if j%3==0 else 1.341)
		if split and j>0 and j%2==1:
			part(f,Vector3(x-.5*dx,base,.044),.348,storey-.054,.146,band)
			part(f,Vector3(x-.5*dx,base+storey-.216,.073),.589,.242,.193,band)
		for k in 2:frame_light(f,x,k,wid,.753,1.527,true)
		if (site=="LM24" and side==0 and j==2) or (doctor and j==1):
			t.blocks.add(4,pos(f,x,base+storey-.276,.222))
	if side==0 and primary:
		street_plate(pos(f,-w*.5+.861,2.126,.176))
		if site=="LM24":part(f,Vector3(0.,height-.214,.239),1.84,.184,.731,roof_color,"enamel")


func sky_blue(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var long_block := site=="MR7"
	var whitewash := Color("e1e2d7")
	part(f,Vector3(0.,base-.159,.079),w+.193,.142,.18,Color("285497"),"enamel")
	if not stairs.is_empty():
		low_stairs(f,w,stairs)
		return
	if side!=0 or long_block:
		var count := 14 if side==0 else 2
		for i in count:
			var x := (w-1.072)*((i+.5)/count-.5)
			var wid := 1.96 if count>2 and i%3!=1 else 1.313
			plane(pos(f,x,base+storey-.173,.022),wid+.646,storey+.231,band)
			for k in 2:frame_light(f,x,k,wid,.682,1.563)
		if long_block:part(f,Vector3(0.,height-.733,.053),w+.402,.618,.279,whitewash)
		return
	var width := w*.381
	part(f,Vector3(.0,base,.076),width,height-base+.028,.211,wall_color)
	gable(pos(f,.0,height-.079,-6.43),width+.578,6.907,3.05,roof_color,wall_color)
	part(f,Vector3(.0,height+1.311,.502),.184,.357,.076,IRON,"metal")

	for j in 8:
		var x: float=[-.426,-.316,-.208,-.069,.069,.208,.316,.426][j]
		x*=w
		var central := j in [3,4]
		var accent := central or j in [1,6]
		var broad := j in [2,5]
		var q := pos(f,x,.0,.193 if central else .026)
		if accent:
			var hi := height-base-.393 if central else height-base-.827
			part(q,Vector3(.0,base,.019),1.881,hi,.072,whitewash)
			if central:
				var p := q.origin+U*(base+hi)+q.basis.z*.055
				var d := q.basis.x*.941
				t.quad("plaster",p-d,p+d,p+U*.442,p+U*.442,whitewash,Rect2(.0,.0,1.878,.42))
		else:
			plane(pos(q,.0,base+storey-.019,.015),3.736,height-storey-base-.385,band)
		for k in 2:frame_light(q,.0,k,1.463 if broad else 1.213,.655,1.587)
		if site=="MR3" and j==5:t.blocks.add(4,pos(q,-.427,base+storey-.306,.222))
		if j==0:street_plate(pos(q,-.886,2.231,.099),true)


func annex(f: Transform3D,w: float,stairs: Array) -> void:
	if not stairs.is_empty():
		low_stairs(f,w,stairs)
		return
	var n := maxi(2,roundi((w-1.8)/3.171))
	for j in n:
		var x := (w-1.174)*((j+.5)/n-.5)
		frame_light(f,x,0,1.407,.711,1.37)
		if site=="PS6" and n>=6 and j in [1,n-2]:
			pastel_bay(pos(f,x,base+storey,.066),2.293,balcony,true)
		else:frame_light(f,x,1,1.407,.711,1.37)
	service(f,w,maxi(1,n/2))
