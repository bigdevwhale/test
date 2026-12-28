extends "res://game/streets/avenues_base.gd"
## Individual street elevations of the three-storey blocks and the arched
## pavilion between them. The dormitory and school are built in the civic file.

const IVORY := Color("f1e8d4")
const ROSE := Color("dfa88d")
const SAGE := Color("78b6a4")
const BROWN := Color("834c3a")
const LETTER_BLUE := Color("153579")
const SHOP_DARK := Color("241f26")
const LEAF := Color("21553e")
const ORNAMENT_FACES := ["L21"]
const OCHRE_ROSE := Color("cf8f80")
const TIMBER := Color("5e4436")
const BLUSH := Color("e2bdb1")
const BUFF := Color("cdbd9f")
# The corner tower stands at one end of the wall: site -> side -> end.
const TOWERS := {"L14":{0:1.,3:-1.},"L17":{0:-1.,1:1.}}
const TOWER := 4.4
var decor := {}


func design() -> void:
	storey = 3.47
	base = .62
	finish = "plaster"
	match site:
		"L14":
			base = .48
			wall_color = Color("e6cd9a")
			plinth = Color("794a3b")
		"L16":
			base = .77
			wall_color = Color("b8d6c3")
			plinth = Color("73736e")
		"L17":
			base = .52
			wall_color = Color("efe7d3")
			plinth = Color("a46350")
		"L18":
			base = .93
			wall_color = Color("e0c47e")
			plinth = Color("908270")
		"L19":
			base = .19
			storey = 5.77
			wall_color = Color("dfd5ba")
			plinth = Color("938577")
		"L21":
			base = .53
			storey = 3.61
			wall_color = Color("eeeae1")
			plinth = Color("a26955")


func display() -> void:
	for key in decor:
		t.many(t.shape(ornament.bind(key)),decor[key],[],134.,true)


func repeat(key: String,f: Transform3D) -> void:
	decor.get_or_add(key,[]).append(f)


func ornament(key: String) -> void:
	var f := Transform3D.IDENTITY
	match key:
		"grille":
			for j in 13:
				var x := (j-6)*.141
				part(f,Vector3(x,0.,0.),.03,1.93,.03,Color("e4e6e2"),"enamel")
			for y in [.081,1.843]:
				part(f,Vector3(0.,y,.0),1.743,.04,.045,Color("e4e6e2"),"enamel")
			for s: float in [-1.,1.]:
				var mid := Vector3(0.,.97,0.)
				pipe([Vector3(s*.82,.06,0.),mid+R*s*.44+U*.16,Vector3(s*.82,1.84,0.)],.014,WHITE,"enamel",5)
		"dentil":
			for j in 4:
				part(f,Vector3((j-1.5)*.298,0.,0.),.155,.145,.186,IVORY)
		"shell":
			# The moulding below the middle windows on the corner of 18.
			part(f,Vector3(0.,-.306,.0),1.914,.615,.083,IVORY)
			part(f,Vector3(0.,-.236,.048),1.784,.483,.06,ROSE)
			var points := PackedVector3Array()
			for i in 17:
				var x := (i-8)*.076
				points.append(Vector3(x,.692*x*x-.138,.115))
			pipe(points,.028,IVORY,"paint",6)
			for s: float in [-1.,1.]:
				ring(Vector3(.663*s,.047,.107),B,.114,.028,CHALK,"paint",12,5)
				ball(Vector3(s*.663,.044,.131),Vector3(.048,.048,.045),IVORY,"paint",7)
			ball(Vector3(0.,.032,.121),Vector3(.133,.098,.064),IVORY,"paint",9)
		"surround":
			for s: float in [-1.,1.]:
				part(f,Vector3(.88*s,-.062,.018),.139,2.067,.169,IVORY)
				part(f,Vector3(.75*s,-.202,.078),.138,.147,.179,IVORY)
			part(f,Vector3(0.,1.906,.051),1.946,.167,.224,IVORY)
			part(f,Vector3(0.,1.989,.114),2.027,.073,.267,CHALK)
			part(f,Vector3(0.,-.097,.067),1.941,.108,.233,WHITE)
		"pilaster":
			part(f,Vector3(0.,0.,.015),.43,3.586,.152,IVORY)
			for s: float in [-1.,1.]:
				part(f,Vector3(.172*s,.182,.087),.051,3.287,.055,CHALK)
			for i in 3:
				part(f,Vector3(0.,3.443+i*.056,.056),.496+i*.073,.067,.202+i*.041,WHITE)
		"slats":
			# Closed timber balcony with vertical boards, upper floor of 14.
			part(f,Vector3(0.,-.17,.47),2.13,.17,1.02,Color("c99c80"),"stone")
			for i in 17:
				part(f,Vector3((i-8)*.121,-.02,.949),.104,1.07,.025,TIMBER.lightened(.05*(i%3)),"wood")
			for s: float in [-1.,1.]:
				for j in 7:part(f,Vector3(s*1.012,-.02,.14+j*.121),.025,1.07,.104,TIMBER.lightened(.05*(j%3)),"wood")
				part(f,Vector3(s*1.012,1.05,.48),.082,.05,.97,TIMBER,"wood")
			part(f,Vector3(0.,1.05,.949),2.09,.05,.082,TIMBER,"wood")
		"grate":
			part(f,Vector3(0.,-.13,.27),1.62,.12,.58,Color("6b5046"),"stone")
			for i in 12:part(f,Vector3((i-5.5)*.134,-.02,.53),.022,.86,.022,BASE,"enamel")
			part(f,Vector3(0.,.83,.53),1.55,.045,.05,BASE,"enamel")
			for s: float in [-1.,1.]:part(f,Vector3(s*.75,.83,.28),.045,.045,.52,BASE,"enamel")
		"gold":
			# Shallow classical balcony on Lenina 17, with a bronze lattice.
			part(f,Vector3(0.,-.138,.488),2.665,.171,1.209,Color("d9b670"),"stone")
			part(f,Vector3(0.,-.197,.532),2.56,.075,1.118,IVORY,"stone")
			for s: float in [-1.,1.]:
				for z_ in [.11,.388,.676,.936]:
					part(f,Vector3(s*1.229,0.,z_),.031,1.028,.036,BASE,"enamel")
				part(f,Vector3(s*1.229,1.01,.537),.077,.059,1.114,BASE,"wood")
				var brace := pos(f,s*.816,-.72,.091).rotated_local(R,-.726)
				part(brace,Vector3.ZERO,.223,.171,.921,IVORY,"stone")
			for i in 13:
				var x := (i-6)*.203
				part(f,Vector3(x,0.,1.026),.025,1.036,.025,BASE,"enamel")
				if i%2:
					var v := Vector3(x,.587,1.045)
					pipe([v-U*.319,v+R*.18,v+U*.319,v-R*.18,v-U*.319],.023,BRASS,"steel",6)
			for y in [.164,.868,1.013]:
				part(f,Vector3(0.,y,1.028),2.535,.048,.063,BASE,"enamel")


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	var tower := 0.
	if primary and TOWERS.has(site):tower = float(TOWERS[site].get(side,0.))
	if tower==0.:
		masonry(f,w)
	else:
		plane(pos(f,0.,-3.68,0.),w,base+3.68,plinth,"stone")
		plane(pos(f,0.,base,0.),w,height-base,wall_color,finish)
		part(f,Vector3(0.,base-.135,.025),w+.102,.122,.114,plinth.lightened(.11),"stone")
	if w<3.:return
	if site=="L19":
		hall(f,w,side)
		return

	var street := side==0 or (side==1 and site in ["L17","L18","L21"])
	var level := base+storey
	if site=="L18":
		plane(pos(f,0.,base,.016),w,storey,OCHRE_ROSE)
		part(f,Vector3(0.,base-.093,.092),w+.149,.074,.075,Color("2a4c76"),"enamel")
	if site=="L21":
		# Pink ground floor below white upper walls, May 2025.
		plane(pos(f,0.,base,.016),w,storey-.14,BLUSH)
		part(f,Vector3(0.,base-.066,.091),w+.112,.069,.061,SAGE)
	if site=="L17":
		part(f,Vector3(0.,level-.07,.122),w+.062,.057,.146,Color("304d7d"),"enamel")
	if site not in ["L14","L17"] or not street:
		part(f,Vector3(0.,level-.145,.073),w+.124,.161,.182,IVORY)
		part(f,Vector3(0.,level+.013,.112),w+.22,.071,.194,IVORY)
	# The eave runs into the side of the tower, not around its corner.
	var cw := w-(TOWER if tower!=0. else 0.)
	var cf := pos(f,-tower*.5*TOWER,0.,0.)
	part(cf,Vector3(0.,height-.472,.076),cw+.14,.215,.173,IVORY)
	part(cf,Vector3(0.,height-.274,.127),cw+(.345 if tower==0. else 0.),.176,.26,CHALK)
	if tower!=0.:
		part(cf,Vector3(0.,height-.098,.17),cw,.11,.34,roof_color,"enamel")
	if street:
		var n := maxi(2,floori(cw/1.196))
		for j in n:
			repeat("dentil",pos(cf,((j+.5)/n-.5)*cw,height-.598,.138).scaled_local(Vector3(cw/(1.196*n),1.,1.)))
	if w>6.:
		pipes(f,w,.365)
	if site in ORNAMENT_FACES and street:
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(.5*w-.455),base,.06),.368,height-base-.485,.155,IVORY)

	if side==0 and primary:
		match site:
			"L14":
				fashion(f,w)
				corner_tower(pos(f,.5*w-.5*TOWER,height,-.5*TOWER))
			"L16":
				upper(f,w,10,false)
				clinic(f,w)
			"L17":
				knitwear(f,w)
				corner_tower(pos(f,-.5*w+.5*TOWER,height,-.5*TOWER))
			"L18":
				painted_corner(f,w)
			"L21":
				gasovik(f,w)
	elif site=="L14" and side==3 and primary:
		courtyard_shop(f,w)
	elif site=="L21" and side==1:
		corner(f,w)
	elif site=="L18" and side==1 and w>40.:
		moryakova(f,w)
	else:
		var count := maxi(1,roundi((w-.563)/3.48))
		upper(f,w,count,street and w>16.)
		if site=="L17" and side==1:
			plane(pos(f,0.,base,.022),w,storey-.129,WHITE,"av_skin")
			standard_ground(f,w,count,stairs,false)
			# Turquoise shop board towards Kuibysheva. Its text is not legible.
			part(f,Vector3(2.35,3.14,.13),14.3,.94,.14,Color("4fa3ac"),"enamel")
			part(f,Vector3(2.35,3.05,.15),14.4,.07,.2,WHITE,"enamel")
		else:
			standard_ground(f,w,count,stairs,street)
		if site=="L18" and side==1:
			gas(f,w,base+.159,Color("455486"))


func pyramid(f: Transform3D,half: float,rise: float,c: Color,mat := "metal") -> void:
	var tip := f*Vector3(0.,rise,0.)
	for i in 4:
		var q := f.rotated_local(U,i*PI*.5)
		t.quad(mat,q*Vector3(-half,0.,half),q*Vector3(half,0.,half),tip,tip,c,
			Rect2(0.,0.,half*2.,Vector2(half,rise).length()))


func corner_tower(f: Transform3D) -> void:
	# Low tower with a lantern on the crossroads corner, one axis wide. The
	# round window, dark eave and spire show in the panorama of May 2022.
	var h := 2.36
	var dark := Color("3e4250")
	part(f,Vector3(0.,-.62,0.),TOWER+.05,h+.62,TOWER+.05,wall_color,finish)
	part(f,Vector3(0.,h-.42,0.),TOWER+.21,.13,TOWER+.21,IVORY)
	part(f,Vector3(0.,h-.18,0.),TOWER+.62,.18,TOWER+.62,CHALK)
	part(f,Vector3(0.,h,0.),TOWER+1.12,.1,TOWER+1.12,dark,"enamel")
	pyramid(pos(f,0.,h+.1,0.),.5*TOWER+.56,.62,dark)
	for i in 4:
		var q := f.rotated_local(U,i*PI*.5)
		var eye := pos(q,0.,-.05,.5*TOWER+.03)
		rod(eye.origin,eye.origin+eye.basis.z*.03,.36,SLATE,"enamel",20)
		ring(eye.origin+eye.basis.z*.03,eye.basis.z,.39,.06,CHALK,"paint",20,6)
	# Lantern: four corner posts and an arched opening on every face.
	var l := pos(f,0.,h+.34,0.)
	part(l,Vector3.ZERO,2.34,.62,2.34,wall_color,finish)
	for i in 4:
		var q := l.rotated_local(U,i*PI*.5)
		part(q,Vector3(.85,.62,.85),.64,1.26,.64,wall_color,finish)
		part(q,Vector3(0.,1.5,1.07),1.1,.38,.2,wall_color,finish)
		arch(pos(q,0.,1.03,1.16),.53,.49,.045,IVORY)
	part(l,Vector3(0.,1.88,0.),2.62,.12,2.62,IVORY)
	part(l,Vector3(0.,2.,0.),3.16,.09,3.16,dark,"enamel")
	pyramid(pos(l,0.,2.09,0.),1.58,.5,dark)
	var top := l*Vector3(0.,2.56,0.)
	rod(top,top+U*1.3,.045,dark,"enamel",8,.012)
	ball(top+U*.34,Vector3.ONE*.11,dark,"enamel",8)


func cap() -> void:
	if t.restoring or not TOWERS.has(site):
		super.cap()
		return
	# Notch the hipped roof where the tower rises through it.
	var ends: Dictionary=TOWERS[site]
	var hole := PackedVector2Array()
	var edges: Array=house.avenue.walls
	for i in edges.size():
		if int(edges[i][2])!=0:continue
		var a := footprint[i]
		var b := footprint[(i+1)%edges.size()]
		if a.distance_to(b)<20.:continue
		var e: float=ends[0]
		var at_ := b if e>0. else a
		var along := a.direction_to(b)
		var out_ := Vector2(-along.y,along.x)
		if Geometry2D.is_point_in_polygon(a.lerp(b,.5)+out_*.4,footprint):out_=-out_
		var p := at_+along*e*1.2+out_*1.2
		var d := TOWER+1.05
		hole=PackedVector2Array([p,p-along*e*d,p-along*e*d-out_*d,p-out_*d])
	var shape_ := footprint
	if not hole.is_empty():
		var cut := Geometry2D.clip_polygons(footprint,hole)
		if not cut.is_empty():shape_=cut[0]
	mitred(shape_,float(house.y)+height)


func standard_ground(f: Transform3D,w: float,count: int,stairs: Array,street: bool) -> void:
	for x_: float in stairs:stair(pos(f,x_,0.,.111),true)
	for i in count:
		var x := ((i+.5)/count-.5)*(w-1.113)
		var fits := true
		for x_: float in stairs:
			if absf(x-x_)<2.386:fits=false
		if not fits:continue
		t.blocks.room(pos(f,x,base+.776,.071),1.642,1.899,true)
		if street and site in ORNAMENT_FACES:
			repeat("surround",pos(f,x,base+.776,.066))
			if i%5==1:repeat("shell",pos(f,x,base+.351,.081))


func inset(p: PackedVector2Array,d: float) -> PackedVector2Array:
	# Offset every edge and join neighbours, so vertices keep their order.
	var out_ := PackedVector2Array()
	var n := p.size()
	for i in n:
		var u := p[(i+n-1)%n].direction_to(p[i])
		var v := p[i].direction_to(p[(i+1)%n])
		var a := Vector2(-u.y,u.x)
		var b := Vector2(-v.y,v.x)
		out_.append(p[i]+(a+b)*d/maxf(.35,1.+a.dot(b)))
	return out_


func mitred(shape_: PackedVector2Array,y: float) -> void:
	# Sheet roof over an L plan: straight slopes meeting in hips and valleys.
	var p := shape_.duplicate()
	if Geometry2D.is_polygon_clockwise(p):p.reverse()
	var s := 1. if Geometry2D.is_point_in_polygon(p[0].lerp(p[1],.5)+Vector2(-p[0].direction_to(p[1]).y,p[0].direction_to(p[1]).x)*.05,p) else -1.
	var outer := inset(p,-s*.5)
	var inner := inset(p,s*2.6)
	var rise := 1.75
	var n := p.size()
	for i in n:
		var a := outer[(i+1)%n]
		var e := outer[i]
		var ia := inner[(i+1)%n]
		var ie := inner[i]
		t.quad("metal",Vector3(a.x,y,a.y),Vector3(e.x,y,e.y),Vector3(ie.x,y+rise,ie.y),Vector3(ia.x,y+rise,ia.y),
			roof_color,Rect2(0.,0.,a.distance_to(e),3.6))
	var ix := Geometry2D.triangulate_polygon(inner)
	for i in range(0,ix.size(),3):
		var a := inner[ix[i]]
		var b := inner[ix[i+1]]
		var c := inner[ix[i+2]]
		t.quad("metal",Vector3(c.x,y+rise,c.y),Vector3(b.x,y+rise,b.y),Vector3(a.x,y+rise,a.y),Vector3(a.x,y+rise,a.y),roof_color,Rect2(0.,0.,5.,5.))
	ix = Geometry2D.triangulate_polygon(outer)
	for i in range(0,ix.size(),3):
		var a := outer[ix[i]]
		var b := outer[ix[i+1]]
		var c := outer[ix[i+2]]
		t.quad("paint",Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),Vector3(c.x,y,c.y),Vector3(c.x,y,c.y),COPING,Rect2(0.,0.,4.,4.))


func light(f: Transform3D,x: float,y: float,w: float,h: float) -> void:
	t.blocks.room(pos(f,x,y,.055),w,h)


func upper(f: Transform3D,w: float,n: int,porches: bool) -> void:
	for j in n:
		var x := ((j+.5)/n-.5)*(w-1.14)
		for k in range(1,floors):
			var y := base+k*storey
			var threshold := pos(f,x,y+.066,.067)
			if porches and k==2 and j in [2,n-3] and n>5:
				if site=="L17":
					repeat("gold",threshold)
					t.blocks.room(pos(threshold,0.,.099,.02),1.449,2.451,true)
				else:
					t.blocks.terrace(threshold,true)
			else:
				var room := pos(f,x,y+.755,.076)
				t.blocks.room(room,1.686,1.94,true)
				if site in ORNAMENT_FACES:
					repeat("surround",room)
				if site=="L14":
					plane(pos(f,x,y+.009,.039),1.896,.782,Color("cb937a"))
		if w>19. and j%5==2:
			t.blocks.add(4,pos(f,x+.917,base+storey+.052,.228))


func figure(f: Transform3D,index: int) -> void:
	# Two jointed shop dummies in a clothed window display. The geometry
	# sits inside the reveal, behind the reflecting glass, never on a decal.
	var shirt: Color = [Color("c44d41"),IVORY,Color("3e566a"),Color("c5946f")][index%4]
	var slacks := Color("38546a") if index%3 else Color("4a4240")
	var head := Color("dbc9b4")
	part(f,Vector3.ZERO,.418,.046,.262,SLATE,"enamel")
	for s: float in [-1.,1.]:
		var bottom := f*Vector3(s*.121,.07,.0)
		var knee := f*Vector3(s*.107,.425,s*.018)
		var hip := f*Vector3(s*.086,.803,.0)
		rod(knee,bottom,.067,slacks,"paint",7,.041)
		rod(hip,knee,.097,slacks,"paint",7,.067)
		ball(bottom+B*.025,Vector3(.067,.041,.087),BASE,"wood",8,f.basis)
		var shoulder := f*Vector3(s*.176,1.321,.0)
		var elbow := f*Vector3(s*.234,1.109,-.041)
		var hand := f*Vector3(s*.213,.895,.047)
		rod(shoulder,elbow,.083,shirt,"paint",8,.056)
		rod(elbow,hand,.061,shirt,"paint",8,.04)
		ball(hand,Vector3(.037,.062,.032),head,"paint",8)
	var torso := f.scaled_local(Vector3(1.,1.,.61))
	lathe(torso,[Vector2(.168,.687),Vector2(.197,.747),Vector2(.146,.961),Vector2(.181,1.219),
	              Vector2(.198,1.301),Vector2(.143,1.389),Vector2(.068,1.428)],shirt,"paint",10)
	rod(f*Vector3(0.,1.408,0.),f*Vector3(0.,1.492,0.),.052,head)
	ball(f*Vector3(0.,1.561,0.),Vector3(.094,.131,.092),head,"paint",10)
	if index%3==0:
		lathe(torso,[Vector2(.146,.982),Vector2(.283,.576),Vector2(.292,.554)],shirt,"paint",12)


func fashion(f: Transform3D,w: float) -> void:
	# Axes measured on the May 2025 panorama, metres from the wall centre.
	var second := base+4.57
	var third := base+7.8
	var rose := Color("cb937a")
	for x: float in [-15.2,-12.15,-9.4,-5.5,-2.15,1.2,4.7,8.1,11.2,16.35]:
		light(f,x,second,1.42,1.6)
		plane(pos(f,x,second-.6,.039),1.6,.55,rose)
		if x in [-9.4,1.2,4.7]:
			t.blocks.room(pos(f,x,third-.76,.055),1.2,2.36)
			repeat("slats",pos(f,x,third-.74,.04))
		else:
			light(f,x,third,1.42,1.6)
			if x<16.:plane(pos(f,x,second+1.62,.039),1.6,third-second-1.66,rose)
	repeat("grate",pos(f,16.35,third-.1,.04))
	oodji(f,w)
	# Plain end towards the avenue: boarded openings under a pale awning.
	var left := -.5*w
	var edge := -7.02
	plane(pos(f,.5*(left+edge),base,.02),edge-left,storey-.02,Color("d9b38b"))
	part(f,Vector3(.5*(left+edge),storey+.33,.13),edge-left,.12,.36,BROWN,"enamel")
	for x: float in [-10.75,-9.98]:part(f,Vector3(x,base,.05),.3,height-base-.5,.14,IVORY)
	for x: float in [-15.2,-8.6]:part(f,Vector3(x,base+.55,.03),1.9,1.95,.05,Color("e3cda8"),"av_skin")
	part(f,Vector3(-12.3,.3,.03),1.12,2.3,.07,Color("dcc29b"),"enamel")
	part(f,Vector3(-12.3,.3,.09),1.2,.06,.06,IRON,"enamel")
	flight(pos(f,-12.3,0.,.05),1.7,.62,2,.15,Color("868079"),false)
	for item in [[-14.9,4.0,Color("c9cbc6")],[-11.6,2.5,SHOP_DARK]]:
		var a := pos(f,item[0],3.62,.03).rotated_local(R,.36)
		part(a,Vector3(0.,-.03,.62),item[1],.05,1.28,item[2],"metal")
		for s: float in [-1.,1.]:
			rod(f*Vector3(item[0]+s*(item[1]*.5-.1),2.93,.04),f*Vector3(item[0]+s*(item[1]*.5-.1),3.2,1.1),.022,IRON,"enamel",6)


func oodji(f: Transform3D,w: float) -> void:
	# The shop starts at the seventh metre left of the centre and runs to
	# the corner. The door sits between two pairs of windows.
	var cream := Color("e4d3a6")
	var d := .589
	var left := -7.02
	var right := .5*w
	var g := pos(f,.5*(left+right),0.,0.)
	var span := right-left
	part(g,Vector3(0.,-.93,d*.5),span,1.52,d,BROWN,"stone")
	plane(pos(g,0.,.577,.091),span,2.565,cream,"av_skin")
	part(g,Vector3(0.,3.11,.32),span,1.02,.759,SHOP_DARK,"enamel")
	part(g,Vector3(0.,4.13,.358),span+.11,.21,.827,Color("5d3134"),"metal")
	part(g,Vector3(0.,3.06,.267),span,.056,.801,IRON,"enamel")
	rect(pos(g,0.,0.,.28),span,.595)
	var door_x := 1.55
	var shows := [-5.6,-2.1,4.8,8.3,15.2]
	var width := 1.9
	# Siding between the openings, one panel per gap.
	var cuts := [[left,left]]
	for x: float in [-5.6,-2.1,door_x,4.8,8.3,15.2]:
		var half := .5*(width if x!=door_x else 1.72)
		cuts.append([x-half,x+half])
	cuts.append([right,right])
	for i in cuts.size()-1:
		var a: float=cuts[i][1]
		var b: float=cuts[i+1][0]
		part(f,Vector3(.5*(a+b),.577,.338),b-a,2.51,.501,cream,"av_skin")
	for i in shows.size():
		var show := pos(f,shows[i],.86,.102)
		part(show,Vector3(0.,-.283,.236),width,.283,.501,cream,"av_skin")
		for s: float in [-1.,1.]:
			part(show,Vector3(s*(width*.5-.03),.0,.455),.06,2.16,.097,WHITE,"enamel")
		part(show,Vector3(0.,-.02,.251),width,.05,.5,COPING,"stone")
		plane(pos(show,0.,.013,.028),width,2.15,Color("4b4340"))
		if i==2:
			part(show,Vector3(-.1,.05,.4),.46,2.02,.02,Color("c83735"),"enamel")
			for j in 6:part(show,Vector3(-.1,.3+j*.29,.413),.22,.05,.012,WHITE,"enamel")
			figure(pos(show,.55,.03,.24),i)
		else:
			figure(pos(show,-.42,.03,.23),i+1)
			figure(pos(show,.4,.03,.26),i+2)
		display_glass(pos(show,0.,.013,.468),width-.06,2.149)
		part(show,Vector3(0.,2.1,.3),width*.77,.032,.141,WHITE,"lamp")
		part(show,Vector3(0.,-.08,.47),width+.12,.075,.23,CHALK,"enamel")
		part(show,Vector3(0.,2.14,.47),width+.12,.075,.1,CHALK,"enamel")
	# Flat printed figures between the windows.
	for x: float in [-3.86,11.9]:
		part(f,Vector3(x,.8,.592),1.04,2.12,.02,Color("efe3cc"),"post")
		if x<0.:
			figure(pos(f,x,.86,.62).scaled_local(Vector3(1.12,1.18,.05)),0)
		else:
			figure(pos(f,x-.22,.86,.62).scaled_local(Vector3(1.06,1.18,.05)),2)
			figure(pos(f,x+.24,.86,.62).scaled_local(Vector3(1.,1.1,.05)),4)
	var entry := pos(f,door_x,0.,.598)
	part(entry,Vector3(0.,2.7,-.17),1.72,.42,.32,cream,"av_skin")
	light_door(pos(entry,0.,.18,-.02),1.6,2.5,.36,Color("ddd5c2"))
	pipe([entry*Vector3(-3.55,.9,-.1),entry*Vector3(-3.55,.9,.1),entry*Vector3(-1.1,.9,.1),entry*Vector3(-1.1,.9,-.1)],.024,Color("8d8778"),"steel",6)
	flight(entry,3.3,.82,1,.17,Color("787266"),false)
	part(entry,Vector3(0.,.17,.45),1.5,.018,.72,BASE,"wood")
	var hood := pos(entry,0.,3.1,.04).rotated_local(R,.62)
	part(hood,Vector3(0.,-.05,.6),3.72,.05,1.22,SHOP_DARK,"enamel")
	part(entry,Vector3(0.,2.19,1.03),3.72,.22,.04,SHOP_DARK,"enamel")
	for s: float in [-1.,1.]:
		rod(entry*Vector3(s*1.8,2.4,.03),entry*Vector3(s*1.8,2.38,1.02),.025,IRON,"enamel",6)
	inscription(pos(entry,0.,3.62,.114),"oodji",1.5,.5,FRAME)
	entry_light(entry,0.,2.72,.36)
	number(pos(f,left+.6,2.45,.61))


func light_door(f: Transform3D,w: float,h: float,split: float,c: Color) -> void:
	# Pale frame with clear glass. The panorama shows the bright street in
	# both leaves, so a light hall stands right behind the panes.
	part(f,Vector3(0.,0.,-.02),w,h,.05,Color("aeb0a8"),"enamel")
	part(f,Vector3(0.,0.,.01),w,h*.33,.03,Color("8f8c84"),"enamel")
	display_glass(pos(f,0.,.04,.075),w-.06,h-.08)
	var mid := (split-.5)*w
	for x: float in [-.5*w+.03,mid-.045,mid+.045,.5*w-.03]:part(f,Vector3(x,0.,.1),.075,h,.08,c,"enamel")
	for y: float in [0.,.62,h-.09]:part(f,Vector3(0.,y,.095),w,.085 if y>0. else .17,.07,c,"enamel")
	for x: float in [mid-.16,mid+.17]:
		rod(f*Vector3(x,.95,.19),f*Vector3(x,1.5,.19),.02,ALU,"steel",7)
		for y: float in [.99,1.46]:rod(f*Vector3(x,y,.12),f*Vector3(x,y,.19),.014,ALU,"steel",6)


func courtyard_shop(f: Transform3D,w: float) -> void:
	# The wall seen from Kuibysheva: blind ground floor, a dark board on
	# the corner and a glazed vestibule with a blue hood. May 2022.
	var second := base+4.57
	var third := base+7.8
	plane(pos(f,0.,base+storey,.03),w,height-base-storey-.5,Color("dfbca4"))
	for x: float in [-7.,-3.65,-.4,2.75,6.1]:
		light(f,x,second,1.42,1.6)
		if x in [-.4,2.75]:
			t.blocks.room(pos(f,x,third-.76,.055),1.2,2.36)
			repeat("slats",pos(f,x,third-.74,.04))
		else:
			light(f,x,third,1.42,1.6)
	repeat("grate",pos(f,-7.,third-.1,.04))
	part(f,Vector3(0.,4.1,.1),w,.16,.24,Color("5d3134"),"enamel")
	plane(pos(f,0.,base,.03),w,storey-.05,Color("d9cdb4"))
	part(f,Vector3(-7.35,3.11,.12),3.7,1.02,.24,SHOP_DARK,"enamel")
	part(f,Vector3(-7.42,1.02,.07),3.4,2.1,.12,SHOP_DARK,"enamel")
	inscription(pos(f,-7.42,3.3,.25),"oodji",1.5,.46,FRAME)
	for j in 3:part(f,Vector3(-7.42,1.5+j*.42,.135),1.7-.2*(j%2),.13,.02,FRAME,"enamel")
	var porch := pos(f,4.,0.,.02)
	var white := Color("e7e9e8")
	for s: float in [-1.,1.]:
		part(porch,Vector3(s*1.13,-.5,.72),.12,3.5,1.44,white,"av_skin")
	part(porch,Vector3(0.,2.62,1.42),2.38,.4,.1,white,"enamel")
	doors(pos(porch,0.,.32,1.4),2.14,2.3,2)
	canopy(pos(porch,0.,3.02,.0),2.7,1.75,.8,Color("4c9fd0"))
	flight(pos(porch,0.,0.,1.46),2.6,.5,2,.16,Color("b0443d"),true)
	rect(pos(porch,0.,0.,.7),2.4,1.45)


func clinic(f: Transform3D,w: float) -> void:
	var entry := -6.66
	for j in 10:
		var x := ((j+.5)/10.-.5)*(w-1.42)
		if absf(x-entry)<2.06:continue
		window(pos(f,x,base+.618,.041),1.811,2.017,3,1.456)
	var a := pos(f,entry,0.,.184)
	part(a,Vector3(0.,.561,-.04),3.627,2.794,.496,IVORY)
	doors(pos(a,0.,.611,.228),2.213,2.607,2)
	flight(a,3.54,1.156,4,.153,ASH)
	part(a,Vector3(0.,3.287,.721),3.858,.169,1.991,ZINC,"metal")
	part(a,Vector3(0.,3.146,1.749),3.916,.465,.104,Color("4a8292"),"enamel")
	inscription(pos(a,0.,3.366,1.824),"СИЛА В ДЕТЯХ",2.835,.21,WHITE)
	number(pos(f,-w*.5+1.33,2.923,.111),true)
	entry_light(a,0.,3.173,1.274)


func painted_corner(f: Transform3D,w: float) -> void:
	# Plain narrow frames, a broad cream belt and rose panels on the upper
	# floors. Only the second ground-floor window has the moulded apron.
	var level := base+storey
	part(f,Vector3(0.,level-.36,.03),w+.06,.62,.07,IVORY)
	for item in [[-12.6,1.32],[-9.3,1.72],[-5.7,1.56],[-1.8,1.56],[2.6,1.52],[7.3,1.56],[11.1,1.56],[14.7,1.4]]:
		var x: float=item[0]
		light(f,x,base+.88,item[1],2.02)
		light(f,x,level+.72,1.56,1.84)
		light(f,x,level+storey+.72,1.56,1.84)
		if x in [-5.7,2.6,11.1]:
			plane(pos(f,x,level+2.72,.028),2.06,1.3,OCHRE_ROSE)
		plane(pos(f,x,level+.24,.044),1.9,.4,IVORY)
	for x: float in [4.55,16.6]:
		part(f,Vector3(x,base,.03),.62,height-base-.5,.13,OCHRE_ROSE)
	repeat("shell",pos(f,-9.3,base+.5,.05).scaled_local(Vector3(1.,.95,1.)))
	gas(f,w-.4,level-.52,Color("b98a45"))
	number(pos(f,-14.9,3.154,.12),true)


func moryakova(f: Transform3D,w: float) -> void:
	# Street side of the garden and household shops, panoramas of May 2025.
	var cream := Color("e9dbb4")
	var level := base+storey
	plane(pos(f,-2.4,base-.1,.026),w-4.9,height-base-.45,cream)
	plane(pos(f,20.2,base,.03),3.,storey-.2,cream)
	for y: float in [level+storey-.12,level-.2]:
		part(f,Vector3(0.,y,.09),w+.12,.2,.2,IVORY)
	# Gable over the glazed entrance, two pilasters and an arch.
	var mid := 5.5
	gable(pos(f,mid,height-.06,-4.4),15.2,4.8,3.1,roof_color,cream)
	var eye := pos(f,mid,height+1.05,.44)
	ring(eye.origin,eye.basis.z,.62,.11,CHALK,"paint",24,6)
	rod(eye.origin-eye.basis.z*.05,eye.origin,.55,Color("6d6a62"),"enamel",20)
	arch(pos(f,mid,level+storey+1.5,.12),2.5,1.55,.1,IVORY)
	for x: float in [-1.,12.]:
		part(f,Vector3(x,level,.05),.62,height-level-.45,.17,IVORY)
	for x: float in [-24.8,-21.2,-17.4,-11.2,-5.9,-1.8,2.2,5.5,8.6,10.9,15.4,19.4,23.6]:
		for k in range(1,3):
			if absf(x+5.9)<.1 and k==2:
				t.blocks.terrace(pos(f,x,base+k*storey+.066,.067),true)
			elif (absf(x-14.)<1.5 and k==1) or (x==-24.8 and k==2) or (x==19.4 and k==2):
				glazed(pos(f,x,base+k*storey,.02))
			else:
				light(f,x,base+k*storey+.74,1.62 if absf(x-mid)>4. else 1.4,1.9)
	# Ground floor: cream tiles, wide shop panes.
	plane(pos(f,-6.6,-.2,.05),40.3-.2,level+.1,Color("e6dabd"),"post")
	part(f,Vector3(-6.6,-.5,.09),40.,base-.1+.5,.12,Color("a08e72"),"stone")
	for x: float in [-23.8,-19.6,-12.4,-7.1]:
		window(pos(f,x,.95,.1),2.4 if x<-15. else 1.7,2.1,2)
	doors(pos(f,-15.3,.45,.1),1.15,2.35,1,TIMBER)
	doors(pos(f,3.,.45,.1),1.15,2.35,1,WHITE)
	flight(pos(f,-15.3,0.,.05),1.8,.9,2,.16,Color("a29a8a"),false)
	flight(pos(f,3.,0.,.05),1.8,.9,2,.16,Color("a29a8a"),false)
	# Arched blue shop window.
	window(pos(f,-1.8,.62,.1),2.7,2.55,2)
	arch(pos(f,-1.8,2.35,.2),.92,.72,.07,WHITE)
	for x: float in [10.6,12.6]:window(pos(f,x,.95,.1),1.3,2.,1)
	# Glazed porch with a vaulted top.
	var porch := pos(f,6.3,0.,.05)
	flight(porch,3.3,1.9,2,.15,Color("a29a8a"),false)
	part(porch,Vector3(0.,.3,.75),2.7,2.55,1.5,Color("7fa9b5"),"enamel")
	doors(pos(porch,.45,.32,1.54),1.3,2.3,1,WHITE)
	window(pos(porch,-.85,.6,1.52),.75,1.95,1)
	for s: float in [-1.,1.]:window(pos(porch,s*1.37,.6,.75,s*PI*.5),1.1,1.95,1)
	arch(pos(porch,0.,2.95,1.5),1.35,.62,.1,Color("8fb6c4"),"enamel")
	# Boards.
	var green := Color("1f6b52")
	part(f,Vector3(-24.9,3.02,.2),3.6,.8,.2,Color("dfe7ea"),"enamel")
	part(f,Vector3(-16.4,2.86,.24),13.2,1.28,.24,green,"enamel")
	letters("Огородник",pos(f,-19.6,3.56,.38),5.,.82,Color("9bd44f"),.03)
	part(f,Vector3(-11.,2.87,.37),1.6,1.24,.02,Color("b9b56a"),"enamel")
	part(f,Vector3(-7.4,3.4,.37),4.9,.6,.02,Color("a4cf4b"),"enamel")
	letters("ХОЗТОВАРЫ",pos(f,-7.4,3.7,.39),4.4,.44,green.darkened(.2),.02)
	letters("хуҗалык товарлары",pos(f,-7.4,3.12,.38),4.6,.28,Color("a4cf4b"),.02)
	part(f,Vector3(4.6,2.96,.24),17.4,.86,.24,Color("1f1e21"),"enamel")
	letters("Для него",pos(f,3.2,3.58,.38),2.1,.28,WHITE,.02)
	letters("& Для неё",pos(f,3.2,3.2,.38),2.2,.28,WHITE,.02)
	rod(f*Vector3(8.4,3.4,.36),f*Vector3(8.4,3.4,.39),.3,Color("c23b35"),"enamel",16)
	for x: float in [16.4,19.4,23.6]:light(f,x,base+.8,1.5,1.85)
	# Blue vaulted hood of the stairs near Lenina.
	doors(pos(f,21.5,.3,.06),1.1,2.2,1,Color("5a4a40"))
	canopy(pos(f,21.5,0.,.04),1.7,1.05,2.95,Color("3452b0"))
	for p: Vector2 in [Vector2(-3.7,4.55),Vector2(14.,4.3),Vector2(-22.8,7.6)]:t.blocks.add(4,pos(f,p.x,p.y,.29))


func glazed(f: Transform3D) -> void:
	# Closed balcony with a blue parapet.
	part(f,Vector3(0.,.02,.5),2.7,.14,1.05,CHALK,"stone")
	part(f,Vector3(0.,.16,.5),2.72,.98,1.04,Color("3151b8"),"metal")
	window(pos(f,0.,1.16,1.),2.6,1.45,3)
	for s: float in [-1.,1.]:window(pos(f,s*1.33,1.16,.5,s*PI*.5),.92,1.45,1)
	part(f,Vector3(0.,2.66,.52),2.86,.09,1.2,CHALK,"metal")


func knitwear(f: Transform3D,w: float) -> void:
	# Positions from the panorama of May 2025, the knitwear board and the
	# green corner sign from an autumn picture in the window firm's gallery.
	var second := 4.92
	var third := 8.4
	for x: float in [-14.7,-11.4,-8.,-4.4,-1.05,2.2,5.35,8.6,11.55,14.4]:
		light(f,x,second,1.3,1.55)
		if x in [-14.7,-4.4,-1.05]:
			t.blocks.room(pos(f,x,third-.62,.055),1.16,2.17)
			repeat("gold",pos(f,x,third-.66,.06).scaled_local(Vector3(.88,.92,.9)))
		else:
			light(f,x,third,1.3,1.55)
	for p: Vector2 in [Vector2(-13.6,6.1),Vector2(-6.3,9.75),Vector2(-6.45,6.05),Vector2(-2.75,3.13),Vector2(.95,3.13)]:
		t.blocks.add(4,pos(f,p.x,p.y,.29))
	# Rough limewashed end under a brown sheet hood.
	var shop := -10.1
	var left := -.5*w
	plane(pos(f,.5*(left+shop),base,.02),shop-left,storey-.2,Color("e6dcc6"),"stone")
	light(f,-12.2,1.02,1.45,1.8)
	var hood := pos(f,.5*(left+shop),4.02,.02).rotated_local(R,.62)
	part(hood,Vector3(0.,-.04,.48),shop-left,.05,1.02,Color("8a5442"),"metal")
	part(f,Vector3(.5*(left+shop),3.28,.44),shop-left,.09,.78,Color("cdb9a2"))
	# White siding of the shop, then smooth plaster beyond it.
	var siding := 3.3
	part(f,Vector3(.5*(shop+siding),base,.045),siding-shop,storey-.153,.13,WHITE,"av_skin")
	part(f,Vector3(.5*(siding+.5*w),base,.03),.5*w-siding,storey-.153,.1,Color("ece8de"))
	part(f,Vector3(.5*(shop+6.9),-.6,.05),6.9-shop,base+.6,.2,Color("9d5a45"),"brick")
	for x: float in [-8.15,-4.6,2.3,5.6]:
		var a := pos(f,x,.56,.1)
		window(a,1.72,2.3,2)
		repeat("grille",pos(a,0.,.02,.2).scaled_local(Vector3(1.,1.18,1.)))
	# Advertising board of the present tenant. The small text is not legible.
	part(f,Vector3(-6.36,.6,.13),1.7,2.36,.05,Color("eef3f5"),"post")
	ring(f*Vector3(-6.3,2.62,.166),f.basis.z,.13,.05,Color("58b3c4"),"enamel",14,5)
	for j in 5:part(f,Vector3(-6.36,1.42+j*.2,.16),1.24-.23*(j%2),.05,.012,Color("8fbccb"),"enamel")
	part(f,Vector3(-6.3,.76,.16),.36,.4,.012,Color("5a9fbd"),"enamel")
	part(f,Vector3(-2.75,2.16,.12),.9,.52,.03,WHITE,"enamel")
	for j in 4:part(f,Vector3(-2.75,2.25+j*.1,.138),.7-.1*(j%2),.03,.01,Color("5f6b72"),"enamel")
	var entry := pos(f,-.05,0.,.12)
	part(entry,Vector3(0.,.12,.0),1.24,2.5,.1,Color("4b2a22"),"enamel")
	part(entry,Vector3(0.,.16,.05),1.06,2.3,.06,Color("5a3025"),"enamel")
	rod(entry*Vector3(.4,1.05,.09),entry*Vector3(.4,1.25,.09),.024,BRASS,"steel",7)
	flight(entry,1.7,.7,1,.14,ASH,false)
	# Knitwear board between two barred windows.
	part(f,Vector3(3.95,2.96,.1),5.4,.78,.12,Color("d5d6d4"),"enamel")
	part(f,Vector3(3.95,.62,.1),1.42,2.36,.09,Color("d5d6d4"),"enamel")
	letters("КИРОВСКИЙ",pos(f,3.95,3.5,.172),3.1,.24,Color("62666f"))
	letters("ТРИКОТАЖ",pos(f,3.95,3.16,.172),2.9,.25,Color("62666f"))
	pipe([f*Vector3(3.6,2.1,.16),f*Vector3(3.75,1.7,.16),f*Vector3(3.62,1.2,.16),f*Vector3(3.95,.95,.16),
		  f*Vector3(4.3,1.24,.16),f*Vector3(4.14,1.7,.16),f*Vector3(4.28,2.1,.16)],.012,Color("7c8087"),"paint",5)
	# Entrance axis between pilaster pairs, green curved fascia over the door.
	for x: float in [6.9,7.55,9.75,10.4]:
		repeat("pilaster",pos(f,x,base+storey+.05,.03).scaled_local(Vector3(.9,1.9,1.)))
	var office := pos(f,8.65,0.,.1)
	part(office,Vector3(0.,.0,.02),3.1,3.1,.2,WHITE)
	light_door(pos(office,0.,.2,.13),1.66,2.42,.5,WHITE)
	flight(office,2.4,.8,2,.1,Color("a7a097"),false)
	for i in 7:
		var u := (i-3)/3.
		var strip := pos(office,u*1.62,2.76,.98-.62*u*u,u*.68)
		part(strip,Vector3.ZERO,.63,.74,.07,LEAF,"enamel")
	part(office,Vector3(0.,2.74,.42),3.0,.07,.84,WHITE)
	inscription(pos(office,0.,3.13,1.03),"ТОП ОКНА",1.24,.34,WHITE)
	part(office,Vector3(-1.3,1.36,.14),.361,.479,.054,LEAF)
	entry_light(office,0.,2.66,.6)
	# Dark patterned panel and one barred window up to the corner.
	part(f,Vector3(11.6,1.02,.1),1.9,2.1,.05,Color("f1efe9"),"enamel")
	for i in 6:
		# Two columns of dark ornaments, bold enough to read from the kerb.
		var c := pos(f,11.6+(.44 if i%2 else -.44),1.38+.66*(i/2),.135)
		var ink := Color("3b2a3d")
		rod(c.origin-f.basis.z*.01,c.origin+f.basis.z*.012,.1,ink,"enamel",10)
		for k in 5:
			var p := c*Vector3(cos(k*TAU/5.+i)*.19,sin(k*TAU/5.+i)*.19,.004)
			rod(p-f.basis.z*.01,p+f.basis.z*.012,.068,ink,"enamel",8)
		rod(c*Vector3(.12,-.2,.006),c*Vector3(.32,-.3,.006),.03,ink,"enamel",6)
	light(pos(f,0.,0.,.05),14.4,1.32,1.3,1.5)
	number(pos(f,16.2,2.7,.11))


func glazed_bay(f: Transform3D) -> void:
	part(f,Vector3(0.,-.136,.416),2.946,.174,1.04,IVORY,"stone")
	part(f,Vector3(0.,.025,.836),2.833,.969,.154,Color("c4c6bf"),"av_skin")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.381,.027,.41),.085,.984,.883,Color("cccfc9"),"av_skin")
		window(pos(f,s*1.374,1.032,.423,s*PI*.5),.767,1.646,1)
	window(pos(f,0.,1.009,.874),2.755,1.714,4)
	part(f,Vector3(0.,2.747,.417),2.986,.081,1.143,ASH,"metal")
	part(f,Vector3(0.,-.263,.385),2.621,.128,.974,SAGE)
	part(f,Vector3(0.,-storey,.037),1.857,storey-.181,.061,SAGE.darkened(.03))


func gasovik(f: Transform3D,w: float) -> void:
	var porch := -10.52
	var axis := pos(f,porch,0.,.0)
	var bays := [-24.18,-21.11,-17.72,-14.12,-10.52,-6.92,-3.32,.19,3.83,7.36,10.64,14.18,17.41,20.83,24.08]
	for j in bays.size():
		var x := float(bays[j])
		var projected := j in [1,8,12]
		var y := base+2*storey
		if projected:
			glazed_bay(pos(f,x,y,.026))
		else:
			t.blocks.room(pos(f,x,y+.726,.129),1.762,1.962,true)
			plane(pos(f,x,y+.14,.022),1.84,.56,BLUSH)
		t.blocks.room(pos(f,x,base+storey+.726,.135),1.779,1.962,true)
		plane(pos(f,x,base+storey+2.72,.022),1.84,.7,BLUSH)
		if j in [2,6,9,13]:t.blocks.add(4,pos(f,x+.576,y+.046,.297))
	for x_: float in [-25.88,-16.24,-4.8,25.86]:
		for k in range(1,3):
			repeat("pilaster",pos(f,x_,base+storey*k,.087))
	for y in [base+storey,base+2.*storey]:
		part(f,Vector3(0.,y-.119,.097),w+.16,.135,.211,IVORY if y<6. else BUFF)
		part(f,Vector3(0.,y+.013,.076),w+.213,.069,.271,WHITE if y<6. else BUFF)
	# Tall arched surround and circular attic window above the shop.
	gable(pos(axis,0.,height-.057,-4.18),15.08,4.76,3.036,roof_color,wall_color)
	var apex := pos(axis,0.,height+.741,.639)
	ring(apex.origin,apex.basis.z,.691,.118,CHALK,"paint",28,7)
	rod(apex.origin,apex.origin-apex.basis.z*.078,.598,SAGE,"enamel",24)
	var surround := pos(axis,0.,base+2.*storey+1.67,.268)
	arch(surround,3.079,1.83,.083,IVORY)
	arch(pos(surround,0.,.0,.049),3.22,1.94,.054,WHITE)
	for i in 7:
		var theta := (i+1)*PI/8.
		var block := pos(surround,cos(theta)*3.231,sin(theta)*1.964,.066)
		block.basis = block.basis*Basis(B,atan2(sin(theta)*1.64,cos(theta))-PI*.5)
		part(block,Vector3(0.,-.143,.0),.245,.343,.177,CHALK)
	for s: float in [-1.,1.]:
		part(surround,Vector3(3.116*s,-1.69,.019),.199,1.712,.171,IVORY)
	# Ground floor changed to commercial use. Keep the two adjoining
	# boutiques independent of the wide cream-and-blue showroom.
	var width := 21.343
	var amber := Color("e4b858")
	part(axis,Vector3(0.,.344,.068),width,3.501,.211,Color("d8b274"))
	for i in 6:
		part(axis,Vector3(0.,.704+i*.437,.179),width,.078,.073,IVORY)
	for x: float in [-8.576,-5.026,5.026,8.576]:
		window(pos(axis,x,.513,.221),2.313,2.52,2,1.983)
	part(axis,Vector3(0.,3.012,.228),width,.832,.242,LETTER_BLUE,"enamel")
	part(axis,Vector3(0.,3.783,.32),width+.031,.118,.433,IRON,"enamel")
	for s: float in [-1.,1.]:
		for i in 4:
			var plaque := pos(axis,s*(4.112+i*1.828),3.136,.385)
			part(plaque,Vector3.ZERO,.556,.554,.061,amber,"enamel")
			ring(plaque*Vector3(0.,.268,.065),plaque.basis.z,.151,.033,LETTER_BLUE,"enamel",12,5)
			part(plaque,Vector3(0.,.161,.069),.065,.219,.05,IRON,"enamel")
	inscription(pos(axis,0.,3.452,.413),"ГАЗОВИК",5.838,.557,amber)
	doors(pos(axis,0.,.187,.231),2.331,2.672,2,WHITE,.206)
	flight(pos(axis,0.,0.,.246),3.22,.91,1,.194,GRIT,false)
	canopy(pos(axis,0.,2.572,.307),3.038,1.371,.587,Color("507b9a"))
	entry_light(axis,0.,2.614,1.069)
	for x_: float in [-24.213,2.21,9.74,17.63,21.08,24.04]:
		window(pos(f,x_,.762,.047),1.818,2.145,2,1.561)
		if x_<-22. or x_>20.:
			repeat("grille",pos(f,x_,.762,.233).scaled_local(Vector3(1.,1.102,1.)))
	for i in 2:
		var entry := pos(f,5.5 if i==0 else 13.8,0.,.059)
		var fascia := Color("33232a") if i==0 else Color("286a95")
		doors(pos(entry,0.,.196,.036),1.827,2.501,2,WHITE,.249)
		flight(entry,2.52,.88,1,.198,Color("a96d61"),false)
		part(entry,Vector3(0.,2.821,.153),6.21,.712,.281,fascia,"enamel")
		part(entry,Vector3(0.,3.524,.219),6.28,.071,.51,ZINC,"metal")
		inscription(pos(entry,0.,3.158,.346),"Невеста" if i==0 else "КОЛИБРИ",
				3.65 if i==0 else 4.12,.423,IVORY)
	number(pos(f,-w*.5+1.29,3.234,.11),true)


func corner(f: Transform3D,w: float) -> void:
	var n := 9
	var level := base+storey
	for j in n:
		var x := ((j+.5)/n-.5)*(w-1.189)
		for k: int in [0,1,2]:
			var y := base+storey*k
			if k==2 and j in [1,6]:
				glazed_bay(pos(f,x,y,.061))
			else:
				t.blocks.room(pos(f,x,y+.722,.127),1.699,1.91,true)
				if k and j%2==0:plane(pos(f,x,y+2.72 if k==1 else y+.14,.022),1.76,.7 if k==1 else .56,BLUSH)
			if k==0 and j%2==1:repeat("grille",pos(f,x,y+.722,.202))
	for x_: float in [-8.978,8.978]:
		for k in 2:repeat("pilaster",pos(f,x_,level+k*storey,.107))
	part(f,Vector3(0.,height-.762,.171),17.535,.428,.351,IVORY)
	for j in 9:
		repeat("shell",pos(f,(j-4)*1.927,height-.781,.388).scaled_local(Vector3(.73,.65,.871)))


func arch_opening(f: Transform3D,door: bool) -> void:
	# One arched opening in a stepped, banded surround. Heights are scaled
	# from the May 2025 panorama to the 30.5 m contour of the building.
	var radius := 1.36 if door else 1.2
	var spring := 3.52
	var a := pos(f,0.,spring,.09)
	var stone := Color("eadfc6")
	pane(pos(a,0.,0.,.015),radius*2.,radius,.0,.08)
	for j in 20:
		var u := PI*j/20.
		var v := PI*(j+1)/20.
		var right := a*Vector3(cos(u)*radius,sin(u)*radius,.065)
		var left := a*Vector3(cos(v)*radius,sin(v)*radius,.065)
		var high := a.origin.y+radius+.086
		t.quad("paint",left,right,Vector3(right.x,high,right.z),Vector3(left.x,high,left.z),stone,Rect2(0.,0.,.52,.584))
		if j in [4,7,10,13,16]:
			rod(a*Vector3(0.,.0,.081),right+a.basis.z*.028,.022,WHITE,"enamel",6)
	arch(pos(a,0.,.0,.076),radius,radius,.055,WHITE,"enamel")
	arch(pos(a,0.,.0,.065),radius+.12,radius+.12,.05,stone)
	# Seven wedge stones, the middle one reaching above the others.
	for j in 5:
		var theta := PI*(.3+.1*j)
		var tall := .74 if j==2 else (.6 if j%2 else .42)
		var stone_ := pos(a,(radius+.17)*cos(theta),(radius+.17)*sin(theta),.05)
		stone_.basis = stone_.basis*Basis(B,theta-PI*.5)
		part(stone_,Vector3.ZERO,.3,tall,.15,IVORY)
	if door:
		var gate := pos(f,0.,.12,.09)
		window(pos(f,0.,.1,.05),2.68,3.36,1)
		for s: float in [-1.,1.]:
			var leaf := pos(gate,s*.56-.02,.02,.09)
			part(leaf,Vector3.ZERO,1.08,3.14,.07,WHITE,"enamel")
			part(leaf,Vector3(0.,.14,.04),.84,.88,.02,IVORY,"enamel")
			part(leaf,Vector3(0.,1.18,.04),.84,1.74,.02,IVORY,"enamel")
			part(leaf,Vector3(0.,2.02,.06),.62,.44,.012,Color("f6f4ee"),"post")
			for j in 3:part(leaf,Vector3(0.,2.12+j*.1,.07),.42-.08*(j%2),.022,.01,Color("a35a58"),"enamel")
			ring(leaf*Vector3(-.4*s,1.22,.09),leaf.basis.z,.13,.018,Color("6d6963"),"steel",14,6)
		part(gate,Vector3(-1.24,1.55,.08),.2,1.3,.03,Color("55b3cc"),"enamel")
		part(gate,Vector3(1.24,1.75,.08),.2,.6,.05,IRON,"enamel")
		flight(pos(f,0.,0.,.05),3.0,.5,1,.14,ASH,false)
	else:
		window(pos(f,0.,1.18,.06),2.36,2.34,3)
		for y in [.58,1.17]:part(f,Vector3(0.,1.18+y,.14),2.36,.028,.04,WHITE,"enamel")
		for i in 3:part(f,Vector3((i-1)*.79,1.18,.14),.024,2.34,.035,WHITE,"enamel")
		part(f,Vector3(0.,.74,.12),3.1,.3,.34,IVORY)
		part(f,Vector3(0.,1.04,.15),3.22,.07,.42,CHALK)
	for s: float in [-1.,1.]:
		for i in 7:
			var reach := .62 if i%2 else .5
			part(f,Vector3(s*(radius+.12+reach*.5),1.06+i*.52 if not door else .16+i*.6,.05),reach,.44 if not door else .52,.13,stone)


func hall(f: Transform3D,w: float,side: int) -> void:
	var belt := 6.62
	var brick := Color("a3917d")
	if side in [1,3]:
		plane(pos(f,0.,.95,.026),w,belt-.95,brick,"brick")
		part(f,Vector3(0.,belt,.05),w,.2,.16,IVORY)
		pipes(f,w,.37)
		cornice(f,w)
		return
	if side==2:
		for j in 5:
			var x := ((j+.5)/5.-.5)*w
			window(pos(f,x,7.,.038),3.1,3.4,4,2.4)
		doors(pos(f,.5,.26,.056),2.193,2.747,2,ALU)
		part(f,Vector3(0.,belt,.05),w,.2,.16,IVORY)
		cornice(f,w)
		return
	# Five bays stand forward between plain end walls of tan brick.
	var span := 4.92
	var core := span*5.+1.25
	var frieze := Color("a8adb2")
	for s: float in [-1.,1.]:
		var wing := .5*(w-core)
		var end := pos(f,s*(.5*core+.5*wing),0.,0.)
		plane(pos(end,0.,.95,.02),wing,belt-.95,brick,"brick")
		plane(pos(end,0.,10.6,.02),wing,.95,frieze)
	part(f,Vector3(0.,0.,.06),core,height-.5,.12,Color("ebe2cd"))
	for j in 5:
		var bay := pos(f,(j-2.)*span,.0,.11)
		arch_opening(bay,j==2)
		var high := pos(bay,0.,7.02,.03)
		window(high,3.12,3.72,4)
		for i in 3:part(high,Vector3(0.,.93*(i+1),.08),3.12,.05,.06,WHITE,"enamel")
		for s: float in [-1.,1.]:part(high,Vector3(s*1.68,-.05,.03),.16,3.9,.12,IVORY)
		part(high,Vector3(0.,3.8,.03),3.52,.14,.14,IVORY)
		# Grey frieze with a shallow wavy garland.
		part(bay,Vector3(0.,11.06,.02),span-1.2,.55,.05,frieze)
		var wave := PackedVector3Array()
		for i in 25:
			var u := i/24.
			wave.append(bay*Vector3((u-.5)*(span-1.45),11.33+.11*cos(u*TAU*3.),.06))
		pipe(wave,.035,Color("c5c8ca"),"paint",5)
	for j in 6:
		var x := (j-2.5)*span
		part(f,Vector3(x,0.,.2),1.22,10.72,.38,Color("efe9da"))
		part(f,Vector3(x,10.72,.2),1.36,.12,.46,CHALK)
		part(f,Vector3(x,10.84,.2),1.24,.2,.4,IVORY)
		part(f,Vector3(x,11.04,.2),1.44,.14,.52,CHALK)
		# Short flag holders at the height of the arch springing.
		var hold := f*Vector3(x,3.55,.4)
		rod(hold,hold+f.basis.z*.26+U*.24,.022,IRON,"steel",6)
	for y: float in [belt,belt+.2]:
		part(f,Vector3(0.,y,.2),core+.16,.12,.56 if y>belt else .47,IVORY)
	part(f,Vector3(0.,belt+.1,.03),w+.06,.14,.14,IVORY)
	cornice(f,w)
	part(f,Vector3(0.,height-.2,.42),core+.3,.2,.95,CHALK)
	part(f,Vector3(0.,height-.02,.5),core+.5,.07,1.15,COPING,"enamel")


func cornice(f: Transform3D,w: float) -> void:
	part(f,Vector3(0.,height-.55,.1),w+.12,.16,.26,IVORY)
	part(f,Vector3(0.,height-.37,.22),w+.4,.18,.5,CHALK)
	part(f,Vector3(0.,height-.19,.36),w+.7,.14,.78,CHALK)
