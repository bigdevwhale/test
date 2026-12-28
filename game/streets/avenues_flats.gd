extends "res://game/streets/avenues_base.gd"
## Residential entrances, glazed loggias and painted plinths.
## W = wide kitchen window, D = double, N = narrow, L = enclosed balcony.
## These rhythms are read onto the actual wall length, not shared between
## an entire neighbourhood.

const COBALT := Color("24498b")
const SEA := Color("94bbbe")
const SKY := Color("7aafb4")
const FOG := Color("c5cecb")
const ENAMEL := Color("d1cfc7")

const STRIPS := {
	# Apertures, wall, ground floor band, parapet of loggia, basement.
	"L20": ["","e1dbcb","c6d0d2","224688","8a7b71"],
	"L23": ["DLDWLDWLDWLDDLDWLD","e7d89e","a3b6b5","2d3088","96958e"],
	"L24": ["","e8d9a8","a3bab4","224686","7d5f50"],
	"L25": ["DLWDLDWLDWLD","e5d89d","a5b8b6","2d3088","97958a"],
	"L26": ["DLWDLDWLDWLDDLDWLD","d9d4c2","c8c0ab","615858","836f60"],
	"L27": ["WLDWLDWLDWLD","e6d69d","a5b8b7","2d3088","958f87"],
	"L28": ["DLDWLDWLDWLDDLDWLD","e3d4a3","a3a9a7","676663","385489"],
	"L29": ["DLWDLDDLDWLDWLDWLDDLWDL","e1ce94","a2b6b5","2c3185","93918a"],
	"L30": ["","e4cf92","a9ada3","dcdacd","554740"],
	"L31": ["DLWDLDDLDWLDWLDWLDDLWDL","ede5bf","c4cec9","b6c8c5","99958d"],
}
# Panoramas of May 2025: an unbroken grey-blue band, dark blue parapets
# that narrow towards the bottom, blue panels below the third-floor windows.
const ODD := ["L23","L25","L27","L29","L31"]
# Even side, panoramas of May 2025: metres from the middle of the front to the
# stacks of loggias, then to the ordinary windows. The panorama shows the half
# towards Kuibysheva, the other half repeats its interval.
const STACKS := {
	"L20": [[-8.6,.2,8.6],[-16.1,-13.7,-11.3,-5.5,-3.05,3.05,5.5,11.3,13.7,16.1],3.2],
	"L24": [[-13.6,-5.6,2.4,10.4],[-16.4,-10.9,-8.5,-2.9,-.4,5.1,7.6,13.2,15.9],3.],
	"L30": [[-14.9,-7.5,3.,10.4,20.9],[-25.,-22.7,-20.1,-17.5,-12.2,-10.2,-4.9,-2.3,.3,5.7,7.8,13.,15.6,18.2,23.4,25.1],3.1],
}
const TAPERED := ["L23","L25","L27","L29","L31","L30"]
const TOWERS := ["L1","L5","V10"]
const SLABS := ["V18","V20","V21"]
const TILED := ["L9","L11"]
const WHITE_BRICK := ["L2","L6","L6a","L25a","V9","V9a","V11","V12","V13","V14","V14b","V16"]
const LOGGIA_FRAME := [Color("dadcd8"),Color("454043"),Color("80604e"),Color("acb8b8")]

var instances := {}
var band: Color
var balcony: Color


func design() -> void:
	storey = 2.88
	base = .81
	pitched = false
	band = SKY
	balcony = COBALT
	if STRIPS.has(site):
		var tones: Array = STRIPS[site]
		wall_color = Color(tones[1])
		band = Color(tones[2])
		balcony = Color(tones[3])
		plinth = Color(tones[4])
		pitched = site not in ["L20","L24"]
		base = .91 if site in ["L23","L25","L27","L29","L31"] else .71
		storey = 2.97
	elif site in TOWERS:
		wall_color = Color("dcc5a6") if site!="V10" else Color("c77956")
		finish = "brickw"
		storey = 2.935
		base = 1.21
		plinth = Color("646260")
		balcony = Color("ae6249") if site!="L5" else Color("c9b896")
	elif site in TILED:
		wall_color = Color("d7d1c6")
		wall_color.a = .12
		finish = "av_skin"
		base = .59
		plinth = Color("a39c90")
		balcony = Color("345ab9")
		if site=="L9":
			# Grey-beige silicate brick, whitewashed plinth and cobalt panels.
			# R/G, R/B and saturation were set against the panorama of
			# May 2025, on the lit wall and in shade.
			wall_color = Color("b1ab9a")
			plinth = Color("c4c1b9")
			finish = "brickw"
			balcony = Color("2022b3")
	elif site in SLABS:
		wall_color = Color("e8e4de")
		plinth = Color("257575") if site=="V21" else Color("92b7c8")
		band = Color("dfbb6f") if site=="V21" else Color("dbc994")
		balcony = Color("98beba") if site=="V21" else (Color("a7ccc7") if site=="V18" else FOG)
		pitched = true
		storey = 2.79
		base = .84
	else:
		finish = "brickw"
		wall_color = Color("bcbbb6")
		plinth = Color("ab7765")
		pitched = site in ["L2","V9"]
		match site:
			"L2":
				wall_color=Color("cdc6ba")
				plinth=Color("6f4b43")
			"L6","L6a":
				finish="plaster"
				wall_color=Color("cbbea2") if site=="L6" else Color("d6d3c8")
				plinth=Color("314f87") if site=="L6" else Color("6b6962")
				balcony=Color("d4d1c5")
			"V9","V9a":
				finish="av_skin"
				wall_color=Color("b0afa9")
				wall_color.a=.12
			"V11":
				wall_color=Color("b1a69a")
				plinth=Color("765447")
			"V13":
				finish="plaster"
				wall_color=Color("e1e2d9")
				plinth=Color("484848")
			"V14","V14b":
				finish="av_skin"
				storey=2.82
				base=.845
				wall_color=Color("c9c2ad")
				wall_color.a=.12
				plinth=Color("675647")
			"V16":
				finish="plaster"
				wall_color=Color("d0b88e")
				plinth=Color("726f62")
				balcony=Color("2a51a9")


func display() -> void:
	for key in instances:
		var mesh := t.shape(joinery.bind(int(key)))
		t.many(mesh,instances[key],[],176.,true)


func joinery(key: int) -> void:
	# Sashes and fly screens are local MultiMeshes. The slab, glass and
	# coloured balustrade remain visible beyond the trim's draw distance.
	var f := Transform3D.IDENTITY
	var n := key / 4
	var color: Color = LOGGIA_FRAME[key%4]
	for j in n+1:
		var x := 3.*(float(j)/n-.5)
		part(f,Vector3(x,0.,.019),.048,1.66,.074,color,"enamel")
	for y in [-.024,1.601]:
		part(f,Vector3(0.,y,.011),3.064,.066,.094,color,"enamel")
	if key%4 in [1,2]:
		part(f,Vector3(0.,1.218,.012),3.032,.046,.069,color,"enamel")
	else:
		# Tilt-and-turn vent, overlapping sash and its pull.
		var a := -.5*3./n if n%2==0 else .0
		for s: float in [-1.,1.]:
			part(f,Vector3(a+s*(1.5/n-.041),.08,.054),.031,1.48,.046,color,"enamel")
		part(f,Vector3(a+1.5/n-.102,.614,.101),.037,.182,.056,WHITE,"enamel")
		for y in [.045,1.535]:
			part(f,Vector3(a,y,.063),3./n-.071,.036,.045,color,"enamel")


func glass(f: Transform3D,w: float,h: float) -> void:
	var a := f.origin-f.basis.x*(.5*w)
	var b := a+f.basis.x*w
	var c := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf())
	t.quad("rooms",a,b,b+U*h,a+U*h,c,Rect2(0,0,1,1))


func loggia(f: Transform3D,w: float,color: Color,depth: float,style: int,tile := false) -> void:
	var h := storey-1.17
	var z := depth-.045
	var rib := color
	rib.a = .53 if site in ["L26","L28","L31"] else 1.
	var skin := "brickw" if tile else ("enamel" if site=="V16" else "av_skin")
	var edge: Color = LOGGIA_FRAME[style]
	var tapered := site in TAPERED
	if tapered:
		var foot := .5*w-.27
		var low := depth-.25
		var a := f*Vector3(-foot,-.09,low)
		var b := f*Vector3(foot,-.09,low)
		var c := f*Vector3(.5*w,.985,depth+.012)
		var d := f*Vector3(-.5*w,.985,depth+.012)
		part(f,Vector3(0.,-.1,low*.5),2.*foot-.04,.12,low-.02,MORTAR,"stone")
		t.quad(skin,a,b,c,d,rib,Rect2(0.,0.,w,1.075))
		t.quad(skin,b,f*Vector3(foot,-.09,0.),f*Vector3(.5*w,.985,0.),c,rib,Rect2(0.,0.,depth,1.075))
		t.quad(skin,f*Vector3(-foot,-.09,0.),a,d,f*Vector3(-.5*w,.985,0.),rib,Rect2(0.,0.,depth,1.075))
	else:
		part(f,Vector3(0.,-.094,z*.5),w+.104,.149,depth+.103,MORTAR,"stone")
		part(f,Vector3(0.,.022,z),w+.019,.967,.113,rib,skin)
	part(f,Vector3(0.,.977,z+.034),w+.083,.059,.168,edge,"enamel")
	part(f,Vector3(0.,storey-.171,z*.5),w+.122,.091,depth+.19,ZINC,"metal")
	var frame_plane := pos(f,0.,1.027,depth+.012)
	var n := clampi(roundi(w/.82),3,8)
	var key := n*4+style
	instances.get_or_add(key,[]).append(frame_plane.scaled_local(Vector3(w/3.,h/1.66,1.)))
	if t.restoring:return
	# Each bank of glass sees a different room, with one reflection model
	# shared with the existing central buildings.
	# Glazing is baked. Keep its random tint separate from the seed
	# sequence for the MultiMesh joinery restored from the cache.
	var saved := dice.state
	var pieces := 2 if w>4.18 else 1
	for i in pieces:glass(pos(frame_plane,((i+.5)/pieces-.5)*w,0.,0.),w/pieces,h)
	for s: float in [-1.,1.]:
		var side := pos(f,s*(w*.5-.027),0.,depth*.5,s*PI*.5)
		if not tapered:part(side,Vector3(0.,.019,0.),depth,.984,.065,rib,skin)
		if depth>.39:
			glass(pos(side,0.,1.021,.021),depth,h)
		else:
			part(side,Vector3(0.,1.019,.0),depth,h,.054,edge,"enamel")
		part(side,Vector3(0.,1.015,.031),.041,h,.06,edge,"enamel")
		part(side,Vector3(0.,.985,.019),depth,.061,.118,edge,"enamel")
	dice.state=saved


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if site=="V21" and house.avenue.has("levels"):
		hillside(f,w,side,stairs)
		return
	masonry(f,w)
	if site in ["V14","V14b"]:
		double_tower(f,w,side,stairs)
		return
	if site=="V16":
		blue_panel_block(f,w,side,stairs)
		return
	if w<4.2:return
	if STRIPS.has(site):
		painted(f,w,side,stairs)
	elif site in TOWERS:
		tower(f,w,side,stairs)
	elif site=="L2":
		dorm(f,w,side,stairs)
	elif site in TILED:
		tiled(f,w,side,stairs)
	elif site in SLABS:
		slab(f,w,side,stairs)
	else:
		white_brick(f,w,side,stairs,primary)


func room(f: Transform3D,x: float,k: int,width := 1.45,y := .785) -> void:
	t.blocks.room(pos(f,x,base+k*storey+y,.064),width,1.527)


func stair_bays(f: Transform3D,w: float,stairs: Array) -> void:
	# Split at the actual party walls. On a five-storey wing the staircase
	# windows sit on half landings rather than on the apartment floor line.
	for i in stairs.size():
		var x := float(stairs[i])
		stair(pos(f,x,0.,.036))
		for k in range(1,floors):
			room(f,x,k,1.22,-.336)
		for s: float in [-1.,1.]:
			var neighbor := i+int(s)
			var extent := absf(float(stairs[neighbor])-x)*.5 if neighbor>=0 and neighbor<stairs.size() else .5*w-s*x
			var n := maxi(0,floori((extent-.947)/2.41))
			for j in n:
				var station := x+s*(1.26+(j+.5)*(extent-1.47)/n)
				for k in floors:
					room(f,station,k,1.897 if j==n-1 else 1.386)
				if j==n-1 and dice.randf()<.277:
					t.blocks.add(4,pos(f,station,base+storey*dice.randi_range(1,floors-1),.213))


func array_windows(f: Transform3D,w: float,n: int,start := 0) -> void:
	for j in n:
		var x := ((j+.5)/n-.5)*(w-.424)
		for k in range(start,floors):
			room(f,x,k,2.067 if j%3==1 else 1.382)
		if j%8==4 and start==0:t.blocks.add(4,pos(f,x,base+storey*2.,.19))


func facet_bay(f: Transform3D,centre: float,coat: Color,skirt: Color) -> void:
	# Two-storey bay on three facets with a window on every facet.
	var top := height-.25
	for g: Array in [[0.,.95,0.,1.7],[-1.15,.475,-.99,1.13],[1.15,.475,.99,1.13]]:
		var p := pos(f,centre+float(g[0]),0.,float(g[1]),float(g[2]))
		var span: float = g[3]
		plane(pos(p,0.,-1.5,0.),span,base+1.5,skirt)
		plane(pos(p,0.,base,0.),span,top-base,coat)
		for k in 2:t.blocks.room(pos(p,0.,base+storey*k+.75,.03),1.2 if span>1.5 else .62,1.6)
		part(p,Vector3(0.,top-.02,-.15),span+.3,.14,.7,WHITE.darkened(.08))
	t.block(PackedVector2Array([Town.v2(f*Vector3(centre-1.45,0.,0.)),Town.v2(f*Vector3(centre-.85,0.,.95)),Town.v2(f*Vector3(centre+.85,0.,.95)),Town.v2(f*Vector3(centre+1.45,0.,0.))]))
	part(f,Vector3(centre,top+.1,.35),2.9,.08,1.3,roof_color,"metal")


func paired_bays(f: Transform3D,w: float,middle: float,tones: Array,styles: Array) -> void:
	# Two columns of loggias side by side on an end wall, from the first
	# upper floor. Tones run left, right, floor by floor.
	var span := w*.285
	for k in range(1,floors):
		for i in 2:
			var j := (k-1)*2+i
			loggia(pos(f,middle+(i-.5)*span,base+k*storey,.031),span-.06,Color(tones[j]),.93,styles[j])


func ends(f: Transform3D,w: float,openings: int) -> void:
	for j in openings:
		var x := w*((j+.5)/openings-.5)*.81
		for k in floors:room(f,x,k,1.283)


func rhythm(f: Transform3D,w: float,pattern: String,first := 0) -> void:
	var width := 0.
	var widths: Array[float] = []
	for c in pattern:
		var span := 3.84 if c=="L" else (3.15 if c=="W" else (2.24 if c=="N" else 2.68))
		widths.append(span)
		width += span
	var scale := (w-1.493)/width
	var u := -.5*width*scale
	for i in widths.size():
		var span := widths[i]*scale
		var x := u+span*.5
		u += span
		var kind := pattern[i]
		var glass_width := minf(span-.59,2.089 if kind in ["L","W"] else (1.041 if kind=="N" else 1.422))
		for k in range(first,floors):
			if kind=="L" and (k>=1 or site=="V16"):
				var dark := site in ["L20","L26","L28"] or dice.randf()<.18
				var shade := balcony
				if site=="L30" and (k==floors-1 or (k==2 and i%3==1)):shade=COBALT
				if site in ["L26","L28","L30"] and k==1 and i%4==1:
					shade = ENAMEL
					dark = false
				var unit := pos(f,x,base+k*storey,.016)
				loggia(unit,span-.34,shade,1.006,1 if dark else 0)
			else:
				room(f,x,k,glass_width)
				if site in ODD and k==2:plane(pos(f,x,base+k*storey-.02,.017),glass_width+.12,.79,band)
				if site=="L28" and k==0:plane(pos(f,x,base,.019),glass_width+.3,.77,band)
				if site=="L28" and k==0 and kind=="D" and i%3==1:
					bars(pos(f,x,base+.791,.145),glass_width,1.523)
		if kind=="D" and i%5==1:
			t.blocks.add(4,pos(f,x,base+storey*dice.randi_range(1,floors-1)-.012,.192))


func painted(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if site=="L29" and side==1:
		# The same four entrances have a second address on Tukaya.
		var sign_ := pos(f,w*.5-1.446,2.553,.156)
		part(sign_,Vector3.ZERO,1.173,.391,.047,WHITE,"enamel")
		part(sign_,Vector3(0.,.019,.024),1.136,.349,.029,COBALT,"enamel")
		letters("ТУКАЯ",pos(sign_,-.163,.183,.068),.628,.134,WHITE,.012)
		letters("22",pos(sign_,.367,.189,.067),.26,.196,WHITE,.012)
	var crisp := site in ODD
	# Two bands, cut by pale wall piers, and the narrow blue drip course
	# above the exposed aggregate base are conspicuous on the west blocks.
	var bottom := 1.046 if crisp else .769
	var aprons := side==0 and (site=="L28" or STACKS.has(site))
	if site=="L20" or not aprons:plane(pos(f,0.,base,.015),w,bottom,band)
	plane(pos(f,0.,base+storey-.503,.015),w,.677 if crisp else .407,band)
	var n := maxi(2,roundi(w/5.93))
	for j in n:
		if crisp or site=="L28" or aprons:break
		plane(pos(f,((j+.5)/n-.5)*w,base,.021),1.82,bottom,wall_color)
	part(f,Vector3(0.,base-.113,.087),w+.17,.107,.076,COBALT if crisp else band,"enamel")
	if site=="L20" and side>=2:
		# Towards Moryakova and the yard: ochre ground floor on a blue plinth.
		plane(pos(f,0.,-2.6,.012),w,2.6+base-.14,Color("2b4b90"),"stone")
		plane(pos(f,0.,base,.0235),w,storey-.44,Color("e0b069"))
		if side==2:
			for k in range(1,floors):
				loggia(pos(f,-w*.5+2.5,base+k*storey,.016),3.5,[WHITE,Color("a9a59a"),Color("2f7f77")][k-1],1.,0 if k==1 else 1)
	if side==0:
		if STACKS.has(site):stacks(f,w)
		else:rhythm(f,w,STRIPS[site][0],1 if site=="L26" else 0)
		if site=="L26":
			gallery(f,w)
		else:
			service(f,w,maxi(2,roundi(w/8.31)),true)
			if site in ["L20","L24"]:gas(f,w,base+storey-.213,Color("d8d3c4") if site=="L20" else Color("c9a659"))
			if site=="L20":side_shop(f)
			if site=="L28":gas(f,w,base+storey-.19,Color("d4b37b"))
		number(pos(f,-w*.5+.623,2.52,.092))
		pipes(f,w,.285)
	elif side==2:
		stair_bays(f,w,stairs)
		pipes(f,w)
	else:
		ends(f,w,1 if site in ["L29","L30","L31"] else 2)
		service(f,w,2)


func bars(f: Transform3D,w: float,h: float) -> void:
	for i in 9:
		part(f,Vector3((i-4)*w*.121,0.,.068),.021,h,.031,ZINC,"enamel")
	for y in [.21,h-.27]:
		part(f,Vector3(0.,y,.067),w,.035,.043,ZINC,"enamel")


func stacks(f: Transform3D,w: float) -> void:
	# Loggias at their measured places with the painted ground floor below.
	var plan: Array=STACKS[site]
	var glazed: float=plan[2]
	for i in plan[0].size():
		var x: float=plan[0][i]
		for k in range(1,floors):
			var shade := balcony
			var dark: bool = site=="L20" and (k>1 or i%2==0)
			if site=="L30" and k>=3:shade=COBALT
			if site=="L20" and k==1 and i%2==1:shade=Color("20266f")
			loggia(pos(f,x,base+k*storey,.016),glazed,shade,1.006,1 if dark else 0)
	for x: float in plan[0]:
		if site=="L20" and x>7.:continue
		room(f,x,0,2.05)
		if site!="L20":plane(pos(f,x,base,.019),2.1,.77,band)
		else:
			for s: float in [-1.,1.]:plane(pos(f,x+s*1.62,base,.019),.62,storey-.53,Color("dfc188"))
	for x: float in plan[1]:
		for k in floors:
			if site=="L20" and k==0 and x>5. and x<14.5:continue
			room(f,x,k,1.3)
		if site!="L20":plane(pos(f,x,base,.019),1.36,.77,band)
	if site!="L20":plane(pos(f,0.,base+1.42,.017),w,.1,band)


func side_shop(f: Transform3D) -> void:
	# Shop raised on a blue landing beside the footway. Its steps climb along
	# the wall, away from Kuibysheva. The panorama ends at the landing, so
	# the door behind it is an estimate.
	var blue := Color("4b5798")
	var beige := Color("cfc3a8")
	part(f,Vector3(5.8,3.3,.42),2.5,.07,.86,COBALT,"metal")
	part(f,Vector3(5.8,3.06,.84),2.5,.25,.04,COBALT,"enamel")
	window(pos(f,5.8,1.35,.05),1.75,1.55,2,0.,WHITE)
	part(f,Vector3(10.2,base,.03),5.9,storey-.52,.07,Color("d6cdb6"))
	part(f,Vector3(8.9,1.16,.1),1.5,2.02,.1,beige,"av_skin")
	part(f,Vector3(8.9,3.17,.12),1.62,.16,.2,ASH,"enamel")
	part(f,Vector3(9.96,.9,.09),.42,2.4,.04,Color("dda455"))
	doors(pos(f,11.35,.96,.07),1.5,2.2,2,WHITE,.46)
	var low := pos(f,12.75,0.,.86,-PI*.5)
	flight(low,1.46,3.02,6,.16,Color("878790"),false)
	part(f,Vector3(11.24,-.7,1.6),3.02,2.36,.1,blue)
	part(f,Vector3(12.79,-.7,.86),.1,2.36,1.58,blue)
	t.rail(Town.v2(f*Vector3(12.8,0.,.1)),Town.v2(f*Vector3(12.8,0.,1.6)))
	t.rail(Town.v2(f*Vector3(12.8,0.,1.6)),Town.v2(f*Vector3(7.9,0.,1.6)))
	for y: float in [.55,.94]:
		pipe([f*Vector3(7.75,y,1.57),f*Vector3(9.72,.96+y,1.57),f*Vector3(12.72,.96+y,1.57),f*Vector3(12.72,.96+y,.12)],.026,WHITE,"steel",7)
	for x: float in [7.8,8.75]:
		var y := .96*(x-7.75)/1.97
		rod(f*Vector3(x,y,1.57),f*Vector3(x,y+.94,1.57),.024,WHITE,"steel",7)
	# Flat canopy on a pipe frame over the stair and the landing.
	part(f,Vector3(10.05,3.42,.82),5.5,.05,1.66,COBALT,"metal")
	pipe([f*Vector3(7.3,3.38,.1),f*Vector3(7.3,3.38,1.62),f*Vector3(12.8,3.38,1.62),f*Vector3(12.8,3.38,.1)],.032,WHITE,"steel",7)
	for x: float in [7.34,10.05,12.76]:
		rod(f*Vector3(x,-.1 if x<9. else .9,1.62),f*Vector3(x,3.38,1.62),.032,WHITE,"steel",7)
	entry_light(f,11.35,3.3,.7)


func gallery(f: Transform3D,w: float) -> void:
	# Enclosed low storefront directly under the older metal balcony
	# frames. The entrance recedes between two rows of wraparound glass.
	var cream := Color("d0b78f")
	var awning := Color("32528f")
	var width := minf(43.71,w-1.31)
	var door_x := -4.11
	for s: float in [-1.,1.]:
		var a := s*width*.5
		var b := door_x+s*1.034
		var len_ := absf(a-b)
		var base_ := pos(f,(a+b)*.5,0.,.015)
		part(base_,Vector3(0.,-1.15,.88),len_,4.05,1.76,cream)
		part(base_,Vector3(0.,-.23,.901),len_+.008,.46,1.83,GRIT,"stone")
		part(base_,Vector3(0.,1.097,1.804),len_+.022,.081,.217,COPING,"stone")
		rect(pos(base_,0.,0.,.866),len_,1.821)
		var n := maxi(2,roundi(len_/2.589))
		for j in n:
			window(pos(base_,len_*((j+.5)/n-.5),1.173,1.779),len_/n-(.62 if s<0. else .166),1.493,3)
			if s<0. and j:part(base_,Vector3(len_*(float(j)/n-.5),1.173,1.79),.46,1.42,.05,Color("7d5f4b"),"wood")
		var slope := base_.translated_local(Vector3(0.,2.849,.953)).rotated_local(R,.185)
		part(slope,Vector3.ZERO,len_+.081,.087,2.6,awning,"metal")
		part(base_,Vector3(0.,2.57,2.16),len_+.088,.119,.086,awning,"enamel")
		window(pos(base_,s*len_*.5,1.173,.896,s*PI*.5),1.61,1.49,2)
	var entry := pos(f,door_x,0.,.54)
	doors(pos(entry,0.,.16,0.),1.856,2.432,2,COCOA)
	rect(pos(entry,0.,0.,-.234),2.083,.582)
	flight(entry,2.043,.97,1,.161,GRIT,false)
	part(entry,Vector3(0.,2.597,.412),2.185,.169,2.09,awning,"metal")
	part(entry,Vector3(0.,2.681,1.383),4.42,.658,.146,Color("203770"),"enamel")
	for s: float in [-1.,1.]:
		var wedge := pos(entry,1.93*s,3.,1.465)
		wedge.basis=wedge.basis*Basis(B,-s*.74)
		part(wedge,Vector3(0.,-.189,.015),.362,.385,.052,GOLD,"enamel")
		part(entry,Vector3(.0,3.014+.249*s,1.463),3.439,.024,.044,GOLD,"enamel")
	letters("Д Р У Ж О К",pos(entry,0.,2.952,1.522),3.044,.239,Color("d9b866"),.025)
	letters("ЗООМАГАЗИН",pos(entry,.0,3.166,1.512),1.763,.098,WHITE,.012)
	entry_light(entry,0.,2.547,.814)


func tower(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var red := Color("ae5c42")
	plane(pos(f,0.,base,.014),w,storey+.08,red,"brick")
	if side==0:
		var width := w*.324
		var separation := width*.5+.153
		for s: float in [-1.,1.]:
			var x := s*separation
			for k in floors:
				var tint := balcony
				if site=="L1" and k%3==1:tint=tint.lightened(.075)
				loggia(pos(f,x,base+k*storey,.0),width,tint,1.175,0 if dice.randf()>.22 else 3,true)
				room(f,s*(w*.5-1.699),k,2.063 if site!="V10" else 1.69)
			# The piers under the loggias of No. 1 are brick, those of No. 5 grey.
			part(f,Vector3(s*(width+.329),-.937,.52),.419,base+1.092,1.273,balcony if site=="L1" else ASH,"brick" if site=="L1" else "stone")
			part(f,Vector3(s*(width+.291),base,.512),.357,storey*floors+.061,1.406,balcony,"brick")
		part(f,Vector3(0.,-.77,.55),.378,base+.93,1.274,balcony if site=="L1" else ASH,"brick" if site=="L1" else "stone")
		part(f,Vector3(0.,base,.587),.327,storey*floors+.081,1.335,balcony.darkened(.13),"brick")
		number(pos(f,-w*.5+.586,3.06,.124))
		if site=="L1":
			var corner := pos(f,-2.54,.0,.0)
			lattice(corner,w+7.68,6.37)
		pipes(f,w,.259)
	elif side==2:
		stair_bays(f,w,stairs)
		pipes(f,w)
	else:
		for k in floors:
			plane(pos(f,0.,base+k*storey,.023),w,.116,red if k%2 else ENAMEL,"brickw")
			for s: float in [-1.,1.]:
				room(f,s*3.913,k,1.45)
				room(f,s*1.469,k,1.71)
		if site=="L1" and side==1:
			var corner := pos(f,2.685,.0,.0)
			lattice(corner,w+7.37,6.38)


func lattice(f: Transform3D,w: float,z: float) -> void:
	var c := Color("873f37")
	var n := maxi(2,roundi(w/2.57))
	var prev := Vector3.ZERO
	for i in n+1:
		var p := f*Vector3(w*(float(i)/n-.5),0.,z)
		p.y = t.world.ground(p.x,p.z)
		rod(p-U*.24,p+U*1.286,.052,c,"enamel",6)
		if i:
			t.rail(Town.v2(prev),Town.v2(p))
			for y in [.146,1.02,1.193]:
				rod(prev+U*y,p+U*y,.025,c,"enamel",5)
			for j in range(1,11):
				var mid := prev.lerp(p,j/11.)
				rod(mid+U*.147,mid+U*1.18,.014,c,"enamel",5,-1.,false)
			for j in 5:
				var mid := prev.lerp(p,(j+.5)/5.)+U*.571
				var x_ := f.basis.x*.21
				pipe([mid-x_,mid+U*.274,mid+x_,mid-U*.274,mid-x_],.014,c,"enamel",5)
		prev=p


func tiled(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if side==0:
		var width := w*.175
		for s: float in [-1.,1.]:
			for k in floors:
				var tone := ENAMEL if k==4 and dice.randf()<.38 else balcony
				if site=="L9":tone=Color("8fb0dc") if k==4 and s<0. else balcony
				loggia(pos(f,s*(w*.5-width*.5-.158),base+k*storey,.0),width,tone,.353,0 if k!=3 else 2)
		# Three pairs of openings between the two deep blue ends.
		for j in 6:
			var x := (j-2.5)*(w*.629/6.) + (.181 if j%2==0 else -.181)
			for k in floors:room(f,x,k,1.51 if j%3!=1 else 2.236)
		t.blocks.add(4,pos(f,w*.107,base+storey*3+.124,.224))
		number(pos(f,-w*.5+width+.697,3.2,.122))
		part(f,Vector3(0.,base-.083,.081),w,.073,.068,COBALT,"enamel")
	elif side==2:
		stair_bays(f,w,stairs)
		pipes(f,w)
	else:
		ends(f,w,1)


func slab(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# The short end faces the boulevard on all three buildings, but the
	# glazed half is reversed on 21. Sideways staircases open into the yard.
	var accent := Color("247576") if site=="V21" else band
	for k in floors:
		plane(pos(f,0.,base+storey*k,.017),w,.031,Color("a7a29a"))
	if side==0:
		var s := 1. if site=="V21" else -1.
		var width := w*.563
		for k in floors:
			room(f,-s*w*.216,k,1.374)
			loggia(pos(f,s*(w*.5-width*.5-.211),base+storey*k,.0),width,balcony,.735,
					3 if k%3==2 else (1 if site=="V20" and k==3 else 0))
		part(f,Vector3(-s*(w*.5-.157),base,.045),.316,storey*floors+.21,.153,accent)
		number(pos(f,-s*1.519,2.539,.101))
		if site=="V20":gas(f,w,3.07,Color("c9be81"))
	elif side==2:
		ends(f,w,1)
	elif not stairs.is_empty():
		stair_bays(f,w,stairs)
		pipes(f,w)
		for x_: float in stairs:
			var x := x_ + 1.6
			plane(pos(f,x,base,.036),.47,storey*floors+.127,accent)
	elif w>20.:
		var count := 8 if site=="V21" else 6
		var step := w/count
		for j in count:
			side_bay(pos(f,(j+.5-.5*count)*step,0.,0.),step)
		pipes(f,w,.238)


func side_bay(f: Transform3D,step: float) -> void:
	plane(pos(f,-step*.31,base,.018),step*.354,storey*floors+.131,band)
	for k in floors:
		room(f,-step*.322,k,1.822)
		room(f,-step*.108,k,1.411)
		room(f,step*.387,k,1.871)
		loggia(pos(f,step*.131,base+storey*k,.0),step*.275,balcony,.857,0 if k%3 else 3)


func hillside(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var levels: Array=house.avenue.levels
	if side in [0,2]:
		f.origin.y=levels[0 if side==0 else -1]
		masonry(f,w)
		slab(f,w,side,stairs)
		return
	# On the long side each staircase is on its own landing, rising
	# towards the south. The opposite elevation runs in reverse order.
	var span := w/levels.size()
	for i in levels.size():
		var x := span*(i+.5)-w*.5
		var seg := pos(f,x,.0,.0)
		seg.origin.y=levels[i if side==3 else levels.size()-1-i]
		masonry(seg,span)
		if side==3:
			stair_bays(seg,span,[float(stairs[i])-x])
			plane(pos(seg,float(stairs[i])-x+1.6,base,.037),.49,storey*floors+.129,Color("247576"))
		else:
			side_bay(seg,span)
		for k in floors:plane(pos(seg,.0,base+storey*k,.019),span,.032,Color("a7a29a"))
		t.blocks.add(5,pos(seg,span*.5-.087,.274,.197).scaled_local(Vector3(1.,height-.401,1.)))


func cap() -> void:
	if site in ["V14","V14b"]:
		if t.restoring:return
		super.cap()
		var p: Array = house.rect
		var f := Transform3D(Basis(U,-p[4]),Vector3(p[0],float(house.y)+height,p[1]))
		part(f,Vector3(.0,-.041,.0),5.628,2.594,5.966,Color("c5beaa"),"brickw")
		part(f,Vector3(.0,2.493,.0),5.911,.149,6.213,roof_color,"metal")
		for s: float in [-1.,1.]:
			var grille := pos(f,.0,1.028,s*2.995,PI if s<0. else .0)
			part(grille,Vector3.ZERO,1.193,.643,.088,IRON,"enamel")
			for i in 6:part(grille,Vector3(.0,.049+i*.104,.065),1.221,.067,.117,DRAIN,"enamel")
		return
	if not (site=="V21" and house.avenue.has("levels")):
		super.cap()
		return
	if t.restoring:return
	var levels: Array=house.avenue.levels
	var r: Array=house.rect
	var span := float(r[2])/levels.size()
	var depth := .5*float(r[3])+.29
	var origin := Transform3D(Basis(U,-r[4]),Vector3(r[0],height,r[1]))
	for i in levels.size():
		var beam := pos(origin,(i+.5)*span-r[2]*.5,levels[i],0.)
		var rise := 1.15
		for s: float in [-1.,1.]:
			var slope := pos(beam,0.,rise*.5,depth*.5*s).rotated_local(R,s*atan2(rise,depth))
			part(slope,Vector3(0.,-.073,0.),span+.138,.122,Vector2(depth,rise).length()+.065,roof_color,"metal")
			var a := beam*Vector3(span*.5*s,0.,depth*s)
			var b := beam*Vector3(span*.5*s,0.,-depth*s)
			var c := beam*Vector3(span*.5*s,rise,.0)
			t.quad("plaster",a,b,c,c,wall_color,Rect2(0.,0.,depth*2.,rise))
		if i:
			var drop := float(levels[i])-float(levels[i-1])
			part(beam,Vector3(-.5*span,-drop-.164,.0),.141,drop+.199,2.*depth,wall_color,"plaster")
		vent(pos(beam,1.241,.731,1.174),.85,.88)


func double_tower(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# Two offset sections of Gagarina 23 / 50 Let Pobedy 14. The view on
	# Gagarina shows the whole fan of stepped, differently glazed bays.
	if not stairs.is_empty():
		stair_bays(f,w,stairs)
		var x := float(stairs[0])
		plane(pos(f,x,base,.021),2.529,storey*floors+.103,Color("c4bcb0"),"brickw")
		part(f,Vector3(x,2.911,.566),2.627,.153,1.574,Color("60473f"),"metal")
		entry_light(f,x,2.762,.936)
		service(pos(f,4.91,.0,.0),6.89,2)
		service(pos(f,-4.91,.0,.0),6.89,2)
		pipes(f,w)
		return
	if side==0:
		if w<9. or w>9.6:
			var end := -1. if w>9.6 else 1.
			# Window and a broad blue bank on the returning wing.
			balconies_at(f,end*1.536,5.51 if w>9.6 else 5.185,.722,1 if end>0. else 2)
			for k in floors:room(f,-end*2.983,k,1.489)
			if end<0. and site=="V14":number(pos(f,2.114,2.812,.107),true)
		else:
			# Smaller paired windows step forward between two strips of blue.
			for k in floors:
				room(f,-1.51,k,1.217)
				room(f,1.51,k,1.212)
				if k in [1,6]:t.blocks.add(4,pos(f,-1.51,base+storey*k-.05,.214))
			for s: float in [-1.,1.]:
				var unit := pos(f,s*3.897,.0,.019)
				balconies_at(unit,0.,1.592,.452,3 if s>0. else 4)
		return
	if side==2:
		for k in floors:
			room(f,-1.318,k,1.417)
			room(f,1.329,k,1.266)
		if w<7.:plane(pos(f,-w*.5+.62,base,.03),1.2,height-base-.15,Color("e0c573"))
		return
	if w>10.7:
		# Insulated, completely blind side above the dark basement cap.
		# The horizontal joints and external corner are visible from no. 16.
		var chalk := Color("deded7")
		plane(pos(f,0.,base,.037),w,height-base-.123,chalk,"av_skin")
		for j in 17:
			plane(pos(f,0.,base+(j+1)*1.421,.064),w,.029,Color("867d6e"),"post")
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(w*.5-.096),base,.036),.204,height-base-.151,.169,WHITE,"enamel")
		if side==3 and site=="V14":
			part(f,Vector3(3.6,-.418,.601),2.136,1.796,1.323,COCOA,"wood")
			gable(pos(f,3.6,1.379,-.016),2.321,1.512,.684,COCOA,COCOA)
			rect(pos(f,3.6,.0,.611),2.119,1.31)
	elif w>4.06:
		balconies_at(f,0.,w-.329,.643,0)
	else:
		for k in floors:
			room(f,.0,k,1.187)
			if k in [2,3,7]:t.blocks.add(4,pos(f,.0,base+storey*k,.201))


func balconies_at(f: Transform3D,x: float,w: float,depth: float,group: int) -> void:
	var concrete := Color("c2bfb4")
	for s: float in [-1.,1.]:
		part(f,Vector3(x+s*(w*.5+.039),base,.472*depth),.149,storey*floors+.149,depth+.092,concrete,"brickw")
	for k in floors:
		var variant := (k*5+group*11+(2 if site=="V14b" else 0))%17
		var shade := Color("2f54a3")
		if variant in [2,9,13,16]:shade=Color("c7c4b9")
		elif variant in [0,11]:shade=Color("725e4c")
		elif variant==8 or (site=="V14b" and k==5):shade=Color("337151")
		if site=="V16":shade=Color("2145a8")
		var style := 2 if variant in [1,7,9,13] else (1 if variant in [6,12] else 0)
		loggia(pos(f,x,base+storey*k,.021),w,shade,depth,style)
	part(f,Vector3(x,height-.392,.501*depth),w+.301,.188,depth+.244,concrete,"stone")


func blue_panel_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# Opposite the blind end of the towers the pale block has a blue
	# address strip, ochre return wall and deep, joined six-metre loggias.
	if side==2:
		# Orange yard front over a blue plinth, panorama of Dobrolyubova.
		plane(pos(f,0.,base,.012),w,height-base-.2,Color("e2a878"))
		plane(pos(f,0.,-1.2,.02),w,base+1.1,Color("2f56a5"))
		stair_bays(f,w,stairs)
		pipes(f,w)
		return
	if side==0:
		var width := (w-1.071)/5.
		for j in 5:
			var a := pos(f,(j-2.)*width,.0,.0)
			for k in floors:
				room(a,-4.559,k,1.937)
				room(a,-1.664,k,1.405)
				if j==1 and k==3:t.blocks.add(4,pos(a,-1.664,base+storey*k,.232))
			for s: float in [-1.,1.]:
				part(a,Vector3(3.135+3.095*s,base,.317),.146,height-base-.372,.771,Color("d4d1c5"),"plaster")
			for k in floors:
				# Flat cobalt sheets on every storey, panorama of May.
				var tint := Color("2145a8")
				loggia(pos(a,3.124,base+storey*k,.021),6.061,tint,.703,1 if k==3 and j==1 else 0)
			part(a,Vector3(3.135,height-.297,.312),6.413,.156,.878,ASH,"metal")
		var band_ := pos(f,-w*.5+.328,.0,.115)
		part(band_,Vector3(.0,-.389,.0),.688,height+.234,.129,COBALT,"enamel")
		letters("16",pos(band_,0.,2.183,.084),.39,.318,WHITE,.009)
		letters("50 ЛЕТ",pos(band_,0.,2.683,.084),.546,.095,WHITE,.009)
		letters("ПОБЕДЫ",pos(band_,0.,2.529,.084),.557,.104,WHITE,.009)
		service(f,w,9,true)
		return
	# Ochre return wall. At the yard entrance only its half next to the avenue
	# is ochre, the other half is white insulation, the corner strip is blue.
	plane(pos(f,.0,base,.018),w,height-base-.226,Color("d3b583"))
	if side==1:part(f,Vector3(-w*.25,base,.021),w*.5,height-base-.2,.1,Color("e6e6e1"),"plaster")
	for k in floors:room(f,1.9 if side==1 else .171,k,1.037)
	for s: float in [-1.,1.]:
		var color := COBALT if (s>0. and side==1) else Color("d9d9d2")
		part(f,Vector3(s*(w*.5-.351),.0,.049),.789,height-.114,.127,color)
	if side==1:balconies_at(f,-3.716,3.871,.583,1)


func gallery_stairs(f: Transform3D,w: float,stairs: Array) -> void:
	# The northern side looks out over the open end of the arts school.
	# Here the enclosed balconies return down the side of 6A only.
	var x := float(stairs[0])
	var place := pos(f,x,.0,.035)
	stair(place)
	if site=="L6":
		var sage := Color("32715f")
		var hood := pos(place,.0,2.822,.817).rotated_local(R,.125)
		part(hood,Vector3.ZERO,2.841,.115,1.926,sage,"metal")
		part(hood,Vector3(.0,-.116,.878),2.869,.139,.118,sage,"enamel")
		for s: float in [-1.,1.]:
			var p := hood*Vector3(s*1.214,-.089,.633)
			rod(p,place*Vector3(s*1.214,2.116,.131),.036,sage,"enamel",7)
	for k in range(1,floors):
		room(f,x,k,1.117,-.332)
	for s: float in [-1.,1.]:
		var space := .5*w-s*x-1.446
		var n := 5 if space>14.1 else 4
		var bay := space/n
		for j in n:
			var u := x+s*(1.182+(j+.5)*bay)
			for k in floors:
				if site=="L6a" and j==n-1 and k:
					var pale := Color("d7d4ca") if k!=2 else Color("cdc7b5")
					loggia(pos(f,u,base+k*storey,.016),bay-.321,pale,.846,3 if k==1 else 0)
				else:
					room(f,u,k,1.939 if j%3==1 else 1.387)
			if j==2 and s>0.:t.blocks.add(4,pos(f,u,base+storey*3.,.217))
	number(pos(f,-w*.5+1.013,2.251,.146))


func white_brick(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if side==3 and site in ["L6","L6a"]:
		var art := preload("res://game/streets/avenues_murals.gd").new(t,range_end)
		if site=="L6":
			art.labor(f,w,base,height-base-.29)
		else:
			art.hills(f,w,base,height-base-.29)
		return
	if side in [0,2]:
		if not stairs.is_empty():
			if site in ["L6","L6a"]:gallery_stairs(f,w,stairs)
			else:stair_bays(f,w,stairs)
		elif site=="L6a":
			rhythm(f,w,"DWLWDWLDW")
		elif site in ["V11","V12","V13","V9a"]:
			var n := {"V11":4,"V12":4,"V13":5,"V9a":6}
			var span := w/int(n[site])
			for j in n[site]:
				var s := pos(f,((j+.5)/n[site]-.5)*w,0.,0.)
				rhythm(s,span,"DLWWD")
		else:
			# The long wall on 50 Let Pobedy 9 has no projecting balconies.
			array_windows(f,w,maxi(2,roundi(w/(3.13 if site=="V9" else 3.232))))
		pipes(f,w)
		if side==0 and primary:
			number(pos(f,-w*.5+.64,2.52,.121))
			if stairs.is_empty():service(f,w,maxi(2,roundi(w/8.714)),site in ["V9","V13"])
	else:
		if site=="V11" and side==3:shop_end(f,w)
		ends(f,w,2 if site in ["V9","V9a","V11","V12","V13","V16"] else 1)


func shop_end(f: Transform3D,w: float) -> void:
	# End of no. 11 facing no. 11A: bare brown brick, a yellow ground floor
	# and a door under a small white dome.
	plane(pos(f,0.,base+storey-.1,.014),w,height-base-storey-.12,Color("76695f"),"brickw")
	plane(pos(f,0.,-.3,.03),w,base+storey+.12,Color("c9a963"))
	part(f,Vector3(0.,base+storey-.2,.05),w,.2,.09,Color("a5683f"),"enamel")
	var a := pos(f,.35,0.,.06)
	doors(pos(a,0.,.42,.02),1.3,2.25,1,WHITE,.4,2.)
	flight(a,1.9,.9,3,.14,Color("9a958c"))
	var n := 8
	for i in n:
		var u := PI*i/n
		var v := PI*(i+1)/n
		var p := a*Vector3(-cos(u)*1.45,3.05,sin(u)*1.35)
		var q := a*Vector3(-cos(v)*1.45,3.05,sin(v)*1.35)
		var top := a*Vector3(0.,3.75,.05)
		t.quad("enamel",p,q,top,top,Color("e9e7df"),Rect2(0.,0.,.5,1.4))
		t.quad("enamel",q,p,top,top,Color("cfccc2"),Rect2(0.,0.,.5,1.4))
		rod(p,q,.035,WHITE,"enamel",5)
	for s: float in [-1.,1.]:rod(a*Vector3(s*1.2,0.,.9),a*Vector3(s*1.2,3.05,.9),.03,WHITE,"enamel",6)


func dorm(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# Oblique 2019-2021 views show the avenue elevation and the south-west
	# end. Seventeen paired sashes on a three-metre module, brick inserts
	# alternate from floor to floor. The end has a wide middle window
	# between two pairs. The courtyard elevation is an estimate.
	var red := Color("a96f56")
	var sill := Color("eceae4")
	if side in [1,3]:
		for k in floors:
			var y := base+k*storey+.785
			for x: float in [-4.14,-2.36,-.12,2.13,4.09]:
				var wide := absf(x)<1.
				room(f,x,k,2.08 if wide else 1.21)
				part(f,Vector3(x,y-.115,.09),2.27 if wide else 1.39,.086,.235,sill,"enamel")
			if k==0:continue
			for x: float in [-3.25,3.11]:
				plane(pos(f,x,y-.012,.012),.55,1.55,red,"brick")
		if side==1:number(pos(f,w*.5-.71,2.944,.127))
		return
	var entrance := float(stairs[0]) if not stairs.is_empty() else 0.
	var stair_x := .5*w-5.146
	for i in 17:
		var x := (i-8)*3.
		for k in floors:
			if side==0 and k==0 and absf(x-entrance)<2.4:continue
			if side==2 and absf(x-stair_x)<3.2:continue
			var y := base+k*storey+.785
			room(f,x,k,1.52)
			part(f,Vector3(x,y-.115,.09),1.72,.086,.235,sill,"enamel")
			if i==16 or k==0 or (i+k)%2==1:continue
			if side==2 and absf(x+1.5-stair_x)<3.2:continue
			plane(pos(f,x+1.5,y-.012,.012),1.29,1.55,red,"brick")
	if side!=0:
		part(f,Vector3(stair_x,base,.027),4.576,storey*floors+.156,.161,Color("ddd8c9"),"av_skin")
		for k in floors:window(pos(f,stair_x,base+k*storey+.672,.102),4.232,1.74,5)
		return
	var a := pos(f,entrance,.0,.19)
	red = Color("ac5f44")
	part(a,Vector3(0.,-.48,.286),3.181,3.484,.738,red,"brick")
	rect(pos(a,0.,0.,.302),3.156,.737)
	gable(pos(a,0.,3.047,-.176),3.548,1.319,.619,COCOA,red)
	part(a,Vector3(0.,.407,.736),1.554,2.013,.167,Color("57342c"),"wood")
	arch(pos(a,0.,2.44,.744),.701,.56,.091,COCOA,"wood")
	part(a,Vector3(.518,1.146,.862),.053,.338,.129,BRASS,"steel")
	for s: float in [-1.,1.]:
		part(a,Vector3(s*1.181,1.384,.754),.557,.576,.051,BURGUNDY,"enamel")
	flight(pos(a,0.,0.,.788),2.289,.427,3,.143,Color("98766d"),false)
