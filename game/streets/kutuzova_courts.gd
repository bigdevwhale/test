extends "res://game/streets/kutuzova_flats.gd"
## The street elevation and the entrance side can point in opposite
## directions in the same courtyard. Each entry belongs to a measured
## edge (tools/photo_kutuzova.py) rather than a section of the roof.

# Main wall, lower course, exposed plinth, common balcony colour,
# storey pitch, height of base, hip roof, finish.
const COURTS := {
	"K5a":["d0b38b","e9d1ab","816352","dfd8cc",3.04,.92,true,"brickw"],
	"K26":["c7b899","c1af8e","756054","698daa",2.89,.81,true,"brickw"],
	"D1":["dfc79e","b77b64","715749","f0efed",3.01,.79,true,"brickw"],
	"D5":["cbc9bf","d4d1c5","b9b6aa","686767",3.28,.51,false,"plaster"],
	"M23":["c5b090","b88a69","896956","e1e2d7",2.99,1.91,true,"brickw"],
	"M29":["c0af91","a6a296","784b40","38588b",2.91,1.19,true,"brickw"],
	"M31":["c3b29a","b4b1a2","76574a","e3e1d8",2.93,1.06,true,"brickw"],
	"M33":["e8cd80","e8e3d4","5c4640","d9512c",2.85,1.65,false,"plaster"],
	"T3":["efca86","a6b4a8","9e9381","203f87",3.01,.89,true,"plaster"],
	"T5":["e6ca8c","a6bbb9","a59480","24468e",3.01,.92,true,"plaster"],
	"T7":["efca86","a6b4a8","a39b89","284381",3.02,.93,true,"plaster"],
	"T13":["efca86","a4b1a6","9f9688","213f80",2.96,.79,true,"plaster"],
	"T15":["efca86","a4b1a6","9f9688","213f80",2.96,.79,true,"plaster"],
	"P16":["e6cd80","abc5c3","aaa08c","274797",2.94,.76,true,"plaster"],
	"P18":["d1cfc7","b5b9b8","928270","9eb0b6",2.81,.96,false,"stone"],
}
const BAY_LINES := {
	"T3":"DWLDWLDWDLDDWLWD",
	"T5":"DWDLDWLDWLDWLDWD",
	"T7":"DWLDWWDLWLDWDLDW",
	"T13":"LDWDDWLDDWLDWDLD",
	"T15":"WDLDWDWLLDWDLDWLD",
	"P16":"DWLDWLWDDWLDWDWLDWLD",
	"P18":"DWDLDWLDWDWLDWDLLDWLDWDDLWDWD",
	"K26":"WDDLDWLDWDLDWDLWDDLD",
	"M29":"DLDWDDLWDDWDLDDDWLDWDWDDWLDWDL",
	"M31":"DWLDWDWLDWDLDDWLDWDL",
	"M33":"DWLDLLDWLDWLLDWLLDWLDW",
}


func design() -> void:
	edge_id=-1
	var d: Array=COURTS[site]
	wall_color=Color(d[0])
	band=Color(d[1])
	plinth=Color(d[2])
	balcony=Color(d[3])
	storey=d[4]
	base=d[5]
	pitched=d[6]
	finish=d[7]


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	edge_id+=1
	dice.seed=int(house.id)*79+edge_id
	masonry(f,w)
	if w<1.6:return
	match site:
		"D1":ochre_house(f,w,side,stairs)
		"D5":radiology(f,w,side,stairs)
		"K5a":upper_course(f,w,side,stairs)
		"M23":small_block(f,w,side,stairs)
		"T3","T5","T7","T13","T15","P16":blue_bays(f,w,side,stairs)
		"M29","M31","M33","K26","P18":estate(f,w,side,stairs,primary)
	if w>7.23 and (site!="M33" or edge_id!=3):pipes(f,w,.325)
	if site=="P18":
		var foot := preload("res://game/streets/stepped_plinth.gd").new(t,range_end)
		foot.footing(f,w,plinth)
		for x: float in stairs:foot.steps(pos(f,x,0.,.09),2.45,1.45,Color("9b9586"))


func entrance(f: Transform3D,hue: Color,n: int) -> void:
	# Two steps, a drip edge on the sloping roof and braced posts.
	# Anchor the playable surface to the threshold, including the bottom
	# step on the downhill side of the building.
	flight(f,2.273,1.024,2,.146,Color("9b9586"),false)
	part(f,Vector3(0.,.267,.046),1.688,2.276,.116,Color("898782"),"stone")
	part(f,Vector3(0.,.293,.142),1.458,2.144,.137,SLATE,"enamel")
	part(f,Vector3(0.,.318,.214),1.354,2.083,.065,hue,"metal")
	part(f,Vector3(-.337,.349,.252),.03,2.05,.037,hue.darkened(.21),"metal")
	part(f,Vector3(.462,1.194,.291),.031,.343,.094,ALU,"steel")
	part(f,Vector3(.099,1.681,.27),.566,.465,.038,IRON,"metal")
	pane(pos(f,.099,1.723,.291),.505,.385,1.)
	part(f,Vector3(-.977,1.38,.096),.14,.282,.076,ZINC,"metal")
	part(f,Vector3(.968,1.681,.082),.317,.238,.063,Color("315679"),"enamel")
	letters(str(n),pos(f,.968,1.792,.127),.118,.149,WHITE,.012)
	var roof := pos(f,0.,2.826,.866)
	roof.basis=roof.basis*Basis(R,.168)
	var shade := BURGUNDY if site in ["M31","M29","K26"] else roof_color
	part(roof,Vector3.ZERO,2.722,.124,1.865,shade,"metal")
	part(roof,Vector3(.0,-.165,.879),2.742,.216,.085,shade.darkened(.082),"enamel")
	for s: float in [-1.,1.]:
		var x := 1.091*s
		part(f,Vector3(x,.174,1.373),.074,2.568,.075,hue.darkened(.21),"metal")
		rod(f*Vector3(x,2.64,.211),f*Vector3(x,2.241,1.367),.038,hue,"steel",7)
		rod(f*Vector3(x,1.187,.139),f*Vector3(x,.981,1.367),.026,ZINC,"steel",7)
	part(f,Vector3(0.,2.593,.652),.518,.055,.238,CHALK,"lamp")
	t.small_lamp(f*Vector3(0.,2.462,.662),.145)


func sections(f: Transform3D,w: float,stairs: Array) -> void:
	# All half-landing lights and entrances lie on the surveyed axes.
	# A long landing bay can accommodate a stack of enclosed balconies.
	for i in stairs.size():
		var entry := float(stairs[i])
		var q := pos(f,entry,.0,.028)
		if site in ["K5a","M31","D1","M23","M33","P16"]:
			entrance(q,Color("69403c") if site=="M31" else Color("4a565b"),i+1+(4 if site=="M33" and edge_id==3 else 0))
		else:
			stair(q)
		for k in range(1,floors):room(f,entry,k,1.22,-.336)
		for s: float in [-1.,1.]:
			var j := i+int(s)
			var extent := absf(float(stairs[j])-entry)*.5 if j>=0 and j<stairs.size() else .5*w-s*entry
			var n := maxi(0,floori((extent-1.11)/2.433))
			if n==0:continue
			var step := (extent-1.497)/n
			for c in n:
				var x := entry+s*(1.281+(c+.5)*step)
				var win := 1.89 if c==n-1 else 1.379
				var glazed := c==n-1 and s>0. and extent>6.36 and site in ["M31","M29","K26","M33","P16","K5a"]
				for k in floors:
					if glazed and k>0:
						var tint := balcony
						if site=="M31" and k==2:tint=Color("2d645c")
						if site=="M33" and k%2:tint=Color("564947")
						loggia(pos(f,x,base+k*storey,.038),minf(step-.174,3.094),tint,1.03,0)
					else:
						room(f,x,k,win)
				if c==0 and extent>6.7 and (i+int(s))%2==0:
					t.blocks.add(4,pos(f,x,base+storey-.221,.227))
				if c%2==0 and base>.62:
					service(pos(f,x,0.,.007),6.1,1)
				if c==1 and site in ["M29","P16","T13","T15","K26"]:
					bars(pos(f,x,base+.797,.16),win,1.526)

func dam_end(f: Transform3D,w: float) -> void:
	# End wall by the dam: a double column of loggias over a pink-red
	# ground floor with pale bands. A red canopy leans out on the pond side.
	var tones := [["8d9296","99a0a2"],["e6e7e3","2f49a0"],["3150a8","dfe0dc"],["3150a8","3a55a6"]]
	for k in range(1,floors):
		for i in 2:
			var c := Color(tones[(k-1)%4][i])
			loggia(pos(f,(i-.5)*3.25,base+k*storey,.031),3.2,c,.95,1 if k==1 else 0)
	var red := Color("b0504a")
	plane(pos(f,0.,base+storey-1.35,.05),w+.1,1.2,red)
	plane(pos(f,0.,-1.2,.05),w+.1,base+storey-.15,Color("c07a74"))
	part(f,Vector3(0.,base+storey-1.1,.06),w+.14,.16,.05,Color("d9b9b0"))
	for x: float in [-3.4,-1.2,1.2,3.4]:part(f,Vector3(x,-.9,.06),.2,base+storey-.2,.05,Color("d9b9b0"))
	for x: float in [-1.9,1.7]:t.blocks.add(4,pos(f,x,base+storey-.55,.2))
	var side_ := pos(f,.5*w+1.2,base+storey-.35,-3.2)
	var lean := side_
	lean.basis=lean.basis*Basis(B,-.45)
	part(lean,Vector3.ZERO,3.,.09,6.6,Color("93333a"),"metal")
	for z: float in [-3.,3.]:
		var foot := side_*Vector3(1.2,0.,z)
		foot.y=t.world.ground(foot.x,foot.z)
		rod(foot-U*.3,Vector3(foot.x,side_.origin.y-.55,foot.z),.07,red,"enamel",7)
		obstacle(foot,.1,6)


func ochre_house(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var taupe := Color("bd896b")
	var pier := Color("e4cda6")
	plane(pos(f,0.,base,.015),w,storey-.04,band,"brickw")
	for y in [base+storey+.128,base+storey+1.106]:
		plane(pos(f,0.,y,.025),w,.461,taupe,"brickw")
	part(f,Vector3(0.,height-.629,.041),w+.18,.224,.183,Color("d4b68a"),"brickw")
	part(f,Vector3(0.,height-.394,.084),w+.337,.116,.274,pier)
	if not stairs.is_empty():
		sections(f,w,stairs)
		return
	# These two banks of white floor-to-ceiling balcony frames also
	# project around the corner facing the lane by Sadriyeva 5.
	var faces := [-1.,1.] if side==0 else [1.]
	var spacing := 3.86 if side==0 else 2.71
	var width := 6.78 if side==0 else 3.47
	var depth := 1.214 if side==0 else .927
	for s: float in faces:
		var x := spacing*s
		if side==1:x=-x
		var buttress := width*.5+.214
		for e: float in [-1.,1.]:
			var anchor := x+e*buttress
			if side==0 and s>0. and e<0.:continue
			part(f,Vector3(anchor,-.67,depth*.43),.48,height+.683,depth*1.107,pier,"brickw")
			part(f,Vector3(anchor,-.674,depth*.512),.51,.682+base,depth,plinth,"stone")
		part(f,Vector3(x,-.627,depth*.493),width+.131,.552+base,depth,plinth,"stone")
		for k in floors:
			var bay := pos(f,x,base+k*storey,.087)
			loggia(bay,width,balcony,depth,0)
			part(bay,Vector3(.0,-.116,depth+.019),width+.164,.158,.178,pier,"enamel")
			var n := 6 if side==0 else 3
			for i in range(1,n):
				part(bay,Vector3((float(i)/n-.5)*width,.033,depth+.023),.029,.938,.023,Color("c4c6bf"),"enamel")
		var p := pos(f,x,.0,depth*.5)
		t.rail(Town.v2(p*Vector3(-width*.5,.0,.42)),Town.v2(p*Vector3(width*.5,.0,.42)))
	if side==0:
		for s: float in [-1.,1.]:
			var x := 9.323*s
			plane(pos(f,x,base,.03),2.49,height-base-.767,taupe,"brickw")
			for k in floors:room(f,x,k,1.772)
			part(f,Vector3(s*10.921,base,.063),.466,height-base-.42,.194,pier,"brickw")
	else:
		var x := 2.768 if side==1 else -2.768
		for k in floors:
			var y := base+k*storey
			if k>0:plane(pos(f,x,y,.041),1.732,.737,taupe,"brickw")
			room(f,x,k,1.334)
		gas(f,w,base+storey-.251,Color("97694d"))


func radiology(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var n := 7 if side%2==0 else 3
	part(f,Vector3(.0,height-.566,.041),w+.303,.357,.251,Color("dfdccc"))
	part(f,Vector3(.0,height-.283,.18),w+.616,.132,.49,WHITE,"enamel")
	part(f,Vector3(.0,height-.104,.276),w+.791,.117,.274,Color("6d675d"),"metal")
	for j in roundi(w/.611):
		part(f,Vector3((j+.5)*.611-.5*w,-.208,.019),.016,.583,.028,Color("938e81"),"stone")
	for i in n:
		var x := w*((i+.5)/n-.5)
		if side==0:x=w*[-.403,-.219,-.106,.054,.21,.321,.42][i]
		for k in floors:
			if side==1 and k==0:continue
			if side==2 and k==0 and absf(x)<1.76:continue
			var y := base+k*storey+.586
			var win := 1.257 if i%3 else 1.392
			part(f,Vector3(x,y-.07,.014),win+.136,1.831,.077,Color("e1e1dc"))
			t.blocks.room(pos(f,x,y,.079),win,1.686)
	# Tilted tin over the cellar window well, visible under the pair
	# of windows on the west wall.
	if side==0:
		var hood := pos(f,-3.21,.797,.066)
		hood.basis=hood.basis*Basis(R,.633)
		part(hood,Vector3(0.,-.052,.504),2.687,.073,1.181,Color("b1b8b8"),"metal")
		for s: float in [-1.,1.]:
			part(f,Vector3(-3.21+s*1.251,-.308,.452),.068,.63,.876,SLATE,"steel")
		service(pos(f,6.42,.0,.024),6.1,1)
	elif side==1:
		part(f,Vector3(1.831,1.19,.037),1.073,.632,.072,IRON,"metal")
		for i in 6:
			part(f,Vector3(1.831,1.224+.093*i,.09),.983,.058,.099,Color("6e746f"),"steel")
	elif not stairs.is_empty():
		var entry := pos(f,float(stairs[0]),.0,.068)
		flight(entry,2.638,1.31,3,.152,Color("98958a"))
		doors(pos(entry,.0,.452,.0),1.611,2.228,2)
		canopy(pos(entry,.0,2.901,.0),2.91,1.898,.433,Color("676e73"))
		var plaque := pos(entry,1.626,1.594,.042)
		part(plaque,Vector3.ZERO,1.072,.583,.052,Color("355d72"),"enamel")
		letters("ЦРБ",pos(plaque,.0,.411,.059),.42,.172,WHITE,.012)
		letters("РЕНТГЕН",pos(plaque,.0,.181,.059),.831,.14,WHITE,.011)


func upper_course(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var upper := base+storey*(floors-1)
	plane(pos(f,.0,upper,.019),w,storey-.063,Color("825244"),"brickw")
	for y in [upper-.128,upper+.287,height-.631]:
		part(f,Vector3(.0,y,.026),w+.158,.186,.121,band,"brickw")
	part(f,Vector3(.0,height-.464,.119),w+.436,.204,.288,Color("e8d9c6"))
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(.5*w-.382),base,.026),.68,height-base-.427,.096,band,"brickw")
	if not stairs.is_empty():
		for x: float in stairs:
			for s: float in [-1.,1.]:
				part(f,Vector3(x+s*1.44,base,.127),.212,height-base-.583,.274,band,"brickw")
		sections(f,w,stairs)
	elif side==2:
		street_windows(f,w,"DLWDDWLLDWDDL")
		service(f,w,6)
	else:
		for k in floors:
			room(f,-4.126,k,1.471)
			room(f,.417,k,1.653)
			if k==0:room(f,4.35,k,1.819)
			else:loggia(pos(f,4.35,base+storey*k,.033),3.113,balcony,.987,0)


func small_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# Utility level below five occupied storeys on the ten-flat house.
	plane(pos(f,.0,base,.021),w,.381,band,"brickw")
	part(f,Vector3(.0,height-.641,.032),w+.128,.272,.114,band,"brickw")
	service(pos(f,.0,.59,.017),w,maxi(2,roundi(w/4.14)))
	if not stairs.is_empty():
		sections(f,w,stairs)
	elif side==0:
		street_windows(f,w,"WLDWDLW")
	else:
		ends(f,w,2)


func blue_bays(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var whitewash := Color("ded9bc")
	var shade := Color("bd865d")
	var upper := base+storey+.231
	var lower := base+storey-.858
	plane(pos(f,0.,base,.011),w,upper-base,band if site!="P16" else wall_color)
	plane(pos(f,0.,base+2.057,.012),w,.235,whitewash)
	plane(pos(f,0.,base+storey*1.939,.013),w,.336,whitewash)
	part(f,Vector3(0.,base-.115,.073),w+.184,.121,.121,balcony,"enamel")
	part(f,Vector3(0.,height-.55,.046),w+.217,.219,.164,whitewash)
	var openings := maxi(2,roundi(w/4.588))
	for j in openings:
		var x := ((j+.5)/openings-.5)*w
		part(f,Vector3(x,height-.891,.028),.183,.213,.091,SLATE,"metal")
		part(f,Vector3(x,height-.833,.086),.151,.019,.027,DRAIN,"steel")
	if not stairs.is_empty():
		for x: float in stairs:
			plane(pos(f,x,base,.027),2.472,height-base-.903,band.lightened(.03))
		sections(f,w,stairs)
		return
	if side%2!=0:
		if site in ["T13","T15"]:plane(pos(f,0.,base,.012),w,storey+.231,Color("e9b77c"))
		else:plane(pos(f,0.,base,.025),2.864,height-base-.651,band)
		ends(f,w,2)
		service(f,w,2,true)
		return
	var pattern: String=BAY_LINES[site]
	var spans: Array[float]=[]
	var total := 0.
	for c in pattern:
		var step := 2.712 if c=="D" else (3.331 if c=="W" else 3.931)
		spans.append(step)
		total+=step
	var start := -.5*(w-1.022)
	var ratio := (w-1.022)/total
	for i in spans.size():
		var dx := spans[i]*ratio
		var x := start+.5*dx
		start+=dx
		var key := pattern.substr(i,1)
		var is_pier := key=="D" and i%2==0
		if key=="D" and not is_pier:
			plane(pos(f,x,base,.021),1.6,upper-base,Color("e9b077") if site!="P16" else wall_color)
		if site!="P16" and not is_pier and i%3!=1:
			plane(pos(f,x,upper,.019),dx,base+storey+.62-upper,Color("e9b077"))
		if site=="P16":
			# The wall of no. 16 on Krupskoy is yellow from end to end. Pale
			# fields only join the windows above each other, May 2025.
			if key=="W":
				plane(pos(f,x,base,.024),dx*.56,.74,band.lightened(.06))
				for k in floors-1:
					plane(pos(f,x,base+k*storey+2.33,.024),dx*.56,storey-1.59,band.lightened(.06))
		elif is_pier:
			plane(pos(f,x,base,.024),dx-.123,height-base-.512,band.lightened(.06))
		if key=="W":
			part(f,Vector3(x,lower,.029),dx-.071,.233,.042,whitewash)
		for k in floors:
			var y := base+k*storey
			if key=="L" and k>0:
				var tint := balcony.lightened(.046) if (k+i)%5==0 else balcony
				var style := 1 if (k+i*5+edge_id)%8 in [1,4,5] else 0
				loggia(pos(f,x,y,.018),dx-.227,tint,1.076,style)
				continue
			var width := 1.316 if key=="D" else 2.046
			room(f,x,k,width)
			if not is_pier and key!="W" and k>0:
				plane(pos(f,x,y+.596,.035),width+.244,.133,shade)
			if k==0 and site in ["T13","T15","P16"] and i%4==1:
				bars(pos(f,x,base+.797,.152),width,1.526)
			if key=="D" and k==1 and i%5==1:
				t.blocks.add(4,pos(f,x,y+2.331,.201))
		if i%2==0:service(pos(f,x,.0,.015),6.1,1,true)


func estate(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if site=="M33":
		part(f,Vector3(.0,height-.31,.016),w+.107,.071,.085,Color("947352"),"metal")
		if w>6.:
			var n := maxi(1,roundi(w/9.81))
			for j in n:
				var x := ((j+.5)/n-.5)*w
				plane(pos(f,x,base+.214,.012),3.161,height-base-.967,band)
	elif site=="P18":
		# Individual precast bays show their original vertical joints.
		var n := maxi(2,roundi(w/3.052))
		for j in range(1,n):
			var x := (float(j)/n-.5)*w
			part(f,Vector3(x,base,.01),.043,height-base-.136,.027,Color("a7a49f"),"stone")
		for k in range(1,floors):
			part(f,Vector3(.0,base+storey*k,.007),w,.064,.03,band,"stone")
	else:
		plane(pos(f,.0,base,.017),w,storey-.045,band,"brickw")
		part(f,Vector3(.0,height-.342,.028),w+.153,.175,.132,Color("b89b7b"),"brickw")
		part(f,Vector3(.0,height-.154,.108),w+.417,.124,.236,roof_color,"enamel")
	if not stairs.is_empty():
		sections(f,w,stairs)
		return
	if site=="M29" and side==1:
		dam_end(f,w)
		return
	if side%2!=0 or not primary:
		if site=="M33" and edge_id==1:
			paired_end(f,w,side)
		elif w>=5.74:
			ends(f,w,2 if w>=10. else 1)
		return
	# On no. 29 the extra white enclosure occupies the two windows to
	# the left of the first teal balcony. The eave is pitched.
	var bay := site=="M29"
	var pattern: String=BAY_LINES[site]
	var widths: Array[float]=[]
	var total := 0.
	for c in pattern:
		var step := 2.51 if c=="D" else (3.08 if c=="W" else 3.91)
		widths.append(step)
		total+=step
	var ratio := (w-1.246)/total
	var x := -.5*(w-1.246)
	for i in widths.size():
		var step := widths[i]*ratio
		var station := x+.5*step
		x+=step
		var key := pattern.substr(i,1)
		var bay_29 := bay and i in [10,11]
		if site=="M33" and key=="L":
			plane(pos(f,station,base,.031),step-.121,height-base-.546,Color("86665a"))
		for k in floors:
			var y := base+k*storey
			var mode := (k*5+i*7+int(house.id))%17
			if (key=="L" and (k>0 or site=="M33")) or (bay_29 and k==0):
				var color := balcony
				var style := 0
				if site=="M33":
					if mode in [0,3,7,9,11,12,16]:color=Color("694d43")
					style=1 if mode in [0,1,7,8,12] else 0
				elif bay_29:
					color=Color("c2d5ce")
				else:
					if mode in [0,1,6]:color=Color("77746f")
					if mode in [5,9,12,14,16]:color=Color("d4d7cf")
					if bay and k==1 and i==12:color=Color("28665f")
					style=1 if mode in [1,4,7,8,10,14] else (2 if mode==12 else 0)
				var limit := .114 if bay_29 else .339
				loggia(pos(f,station,y,.047),step-limit,color,1.036,style)
			else:
				var win := 1.374 if key=="D" else 1.948
				room(f,station,k,win)
				if k==0 and i%7==1:bars(pos(f,station,y+.79,.168),win,1.526)
		if key=="D" and i%5==2:
			t.blocks.add(4,pos(f,station,base+storey*(2+(i%2)),.215))
	service(f,w,maxi(2,roundi(w/6.81)))
