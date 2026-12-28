extends "res://game/streets/sadrieva_blocks.gd"
## Terrace blocks on Sadrieva, brick and tile and the enclosed galleries
## on Sadovaya. Room and balcony meshes share the existing district batches.

const PANEL := {
	"SD23":["bd7559","d3c7b1","c3b6a1","d1c9ba",2.975,1.161,"brickw",true],
	"SD27":["d2c8b3","bd765b","a9a59b","d1d1cb",2.981,1.238,"brickw",true],
	"SD37":["ccc6b5","ba7961","dbd7cc","3054ae",2.901,.949,"brickw",false],
	"LM23":["c5b8a4","a86d58","94857a","c3c0b9",2.968,1.093,"brickw",true],
	"LM36":["bcae99","ae6b57","846e60","bcaa8c",3.016,1.521,"brickw",false],
	"BE3":["d6c6a9","d1b695","786556","507f9b",3.072,1.077,"brickw",true],
	"MR8":["8d826c","ad6148","97806d","8e715a",2.934,.687,"brickw",true],
	"SV6":["e3dcba","dba786","9c6458","783441",3.003,.98,"plaster",true],
	"SV8":["93cfc7","c5ddd0","77aebf","e3e3da",2.931,1.019,"plaster",false],
	"SV8b":["e4b59a","bb7359","995841","d8d9d4",2.992,1.124,"brickw",true],
	"SV10":["b3cfcb","7ebbb5","77a6a7","dddcd2",2.929,1.113,"plaster",false],
	"DB4":["d3c4b1","b3806b","968171","b3c7ce",2.924,1.019,"brickw",false],
}


# Which bank of loggias is being drawn.
var _bank := 0


func design() -> void:
	if PANEL.has(site):set_design(PANEL[site])
	else:super.design()


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if not PANEL.has(site):
		super.elevation(f,w,side,stairs,primary)
		return
	start_wall(f,w)
	if site=="SD23":_footing(f,w)
	if w<1.53:return
	if site=="SD37":
		var body: Array=house.avenue.walls[edge_id]
		var parent_wall := int(body[4]) if body.size()>4 else edge_id
		# The interfaces between adjacent steps are blind firewalls.
		if parent_wall<0:return
		terrace(f,w,parent_wall,stairs)
	elif site.begins_with("SV") or site=="MR8":
		gallery_wall(f,w,side,stairs)
	elif site=="BE3":
		blue_roof(f,w,side,stairs)
	elif site=="DB4":
		ochre_panels(f,w,side,stairs)
	elif site=="LM36":
		red_gables(f,w,side,stairs)
	else:
		clay_block(f,w,side,stairs)
	if w>7.23:pipes(f,w,.354)


func brick_bank(f: Transform3D,w: float,c: Color,dep: float,low: bool,mode: int) -> void:
	# Return walls of masonry beside projecting groups of loggias. Top
	# course and sill overhang cast distinct shadows in late afternoon.
	var hue := Color("bd7152") if site=="SD23" else band
	var start := 0 if low else 1
	var bottom := base+storey*start-.134
	for s: float in [-1.,1.]:
		var station := s*(.5*w+.108)
		part(f,Vector3(station,bottom-.1,.5*dep),.227,height-bottom+.117,dep+.164,hue,"brickw")
		part(f,Vector3(station,bottom-.322,.507*dep),.242,.29,dep+.163,plinth,"stone")
		part(f,Vector3(station,height-.092,.5*dep),.319,.113,dep+.35,roof_color,"enamel")
	if low:
		part(f,Vector3(.0,-.726,dep*.471),w+.431,base+.693,dep*.93,plinth,"stone")
		if site=="SD23":
			part(f,Vector3(.0,-.065,dep-.021),w-.191,base-.193,.114,SLATE,"metal")
			for s: float in [-1.,1.]:
				part(f,Vector3(.41*w*s,-.084,dep+.071),.237,base,.237,plinth,"stone")
	else:room(f,.0,0,1.864)
	for k in range(start,floors):
		var tint := c
		var sty := 0
		if mode==1:
			var hue_index := posmod(k*7+edge_id*4+int(house.id),13)
			if hue_index in [0,4,7]:tint=Color("dfded5")
			if hue_index in [2,6,9,10]:tint=Color("93918a")
			if hue_index in [1,8]:sty=2
			if site=="MR8":
				# Parapets one by one from av_sdy_MR8, the bank on the right is grey.
				tint=Color([["e4e4de","d9d6ca","e4e4de"],["2f50a4","6b6a62","1f7d76"],["c4c8c4","b9bdb9","9a9f9c"]][_bank][k%3])
				sty=0
		elif mode==2:
			tint=Color("dcd9d1") if k%3 else c
		loggia(pos(f,.0,base+storey*k,.017),w-.026,tint,dep,sty)
		if k==floors-1 or mode==0:
			part(f,Vector3(.0,base+storey*(k+1)-.14,dep+.023),w+.513,.16,.218,hue,"brickw")
	part(f,Vector3(.0,height-.283,.5*dep),w+.563,.289,dep+.412,hue,"brickw")
	part(f,Vector3(.0,height+.001,.489*dep),w+.736,.086,dep+.542,roof_color,"metal")


func clay_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var orange := wall_color if site=="SD23" else band
	var pale := band if site=="SD23" else wall_color
	var same := site=="SD27"
	if same:
		plane(pos(f,.0,base,.015),w,storey-.064,orange,"brickw")
		part(f,Vector3(.0,base+storey,.037),w+.149,.229,.175,pale,"brickw")
		part(f,Vector3(.0,base+storey+.128,.075),w+.246,.084,.225,orange,"brickw")
	else:
		plane(pos(f,.0,base,.018),w,storey*2.983,pale,"brickw")
	part(f,Vector3(.0,height-.452,.035),w+.067,.322,.137,orange,"brickw")
	if site=="SD23" and side==0:
		_street_23(f,w,stairs)
		return
	if not stairs.is_empty():
		for x: float in stairs:
			plane(pos(f,x,base,.03),3.12,height-base-.525,pale,"brickw")
			for k in range(1,floors):
				plane(pos(f,x,base+k*storey+.817,.038),3.116,1.762,orange,"brickw")
		stair_rows(f,w,stairs)
		return
	if w<15.21 or (site=="SD23" and w<18.):
		if w<6.2:return
		if site=="SD23" and edge_id==0:
			# Narrow open balconies and pale slabs turn towards the pharmacy.
			plane(pos(f,.0,base,.038),w,3.*storey-.024,pale,"brickw")
			for k in floors:
				if k>0:pastel_bay(pos(f,-1.778,base+k*storey,.054),3.46,Color("c2ba9e"),false)
				else:room(f,-1.778,k,1.641)
				room(f,w*.5-1.947,k,1.288)
			street_plate(pos(f,5.746,2.67,.121),true)
		elif w>9.:
			for k in floors:
				room(f,-2.523,k,1.37)
				room(f,2.112,k,1.39)
		return
	var pattern := "WDLDWLDWDLLDW"
	if site=="SD23":pattern="WDLWDWLDWWDLDWLLDWDDLWDWLDWLDWLD"
	if site=="LM23":pattern="DWLWWLDWDLDWLDWLLDWWDLDWWDLDWLD"
	var weights: Array[float]=[]
	var all := 0.
	for c in pattern:
		var step := 2.71 if c=="D" else (3.417 if c=="W" else 4.656)
		weights.append(step)
		all+=step
	var start := -.5*(w-1.108)
	for j in weights.size():
		var dx := weights[j]*(w-1.108)/all
		var x := start+.5*dx
		start+=dx
		var key := pattern.substr(j,1)
		if key=="L":
			brick_bank(pos(f,x,.0,.035),dx-.492,balcony,1.073,same or j%3!=1,1)
			continue
		if j%4==0 and site!="SD27":
			plane(pos(f,x,base,.033),dx-.172,height-base-.618,pale,"brickw")
		for k in floors:
			var width := minf(1.948 if key=="W" else 1.394,dx-.286)
			if same and k>0:
				plane(pos(f,x,base+k*storey-.589,.031),width+.091,1.304,orange,"brickw")
			room(f,x,k,width)
		if key=="D" and j%2==0:
			t.blocks.add(4,pos(f,x,base+storey*(2+j%3)-.19,.216))
		if j%3==0:service(pos(f,x,.0,.043),6.2,1)
	if side==0:
		street_plate(pos(f,w*.5-.734,2.291,.122),true)
		if site=="SD27":
			part(f,Vector3(-6.7,.0,.105),1.142,1.464,.109,Color("30659c"),"metal")
			part(f,Vector3(-6.7,1.49,.394),1.6,.142,.871,Color("468456"),"metal")


## Double loggia stacks on the street wall of Sadrieva 23, metres to the right
## of the middle. Measured on two panoramas of 25 May 2025: -12.2, 1.2, 12.5,
## 19.5 and 46.1. The others are estimated from the same rhythm.
const STACKS_23: Array[float] = [-46.1,-33.6,-12.2,1.2,12.5,19.5,46.1]

func _street_23(f: Transform3D,w: float,stairs: Array) -> void:
	var orange := Color("b56247")
	var pier := Color("a9664f")
	var pale := Color("cfc8b8")
	var white := Color("d8d4ca")
	# Two upper storeys and a part of the third are orange, the rest is pale.
	plane(pos(f,.0,base+3.*storey-.1,.03),w,2.*storey-.35,orange,"brickw")
	_odd_bricks(pos(f,.0,base+3.*storey-.1,.03),w,2.*storey-.35,orange,.13)
	part(f,Vector3(.0,height-.5,.05),w+.1,.42,.2,Color("dcd8cc"))
	part(f,Vector3(.0,base+3.*storey-.16,.02),w,.12,.1,orange.darkened(.25),"brickw")
	for x: float in STACKS_23:
		# The stack at the entrance has pale walls below, the others are orange
		# down to the ground on their right.
		if x<40.:
			plane(pos(f,x+4.9,base,.032),4.4,3.*storey,orange,"brickw")
			_odd_bricks(pos(f,x+4.9,base,.032),4.4,3.*storey,orange,.13)
		for k in floors:
			for s: float in [-1.,1.]:
				_mixed_loggia(pos(f,x+s*1.17,base+k*storey,.02),roundi(absf(x)*7.+k*5.+s*2.))
		# White feet with dark openings between them. The southern stack has
		# pale piers up to the fourth floor.
		var turn := base+3.*storey if x>40. else base-.05
		for s: float in [-1.,0.,1.]:
			var foot := _low_at(f,x+s*2.34,1.)
			part(f,Vector3(x+s*2.34,foot,.56),.3,base-.05-foot,1.22,white,"stone")
			if x>40.:part(f,Vector3(x+s*2.34,base-.05,.56),.26,turn-base+.05,1.2,pale,"brickw")
			part(f,Vector3(x+s*2.34,turn,.56),.26,height-.08-turn,1.2,pier,"brickw")
			_odd_bricks(pos(f,x+s*2.34,turn,1.16),.26,height-.08-turn,pier,.4)
			for e: float in [-1.,1.]:_odd_bricks(pos(f,x+s*2.34+e*.13,turn,.56,e*PI*.5),1.2,height-.08-turn,pier,.2)
		var deep := _low_at(f,x,1.)
		part(f,Vector3(x,deep,.2),4.6,base-.1-deep,.36,Color("3f3c38"),"stone")
		part(f,Vector3(x,height-.42,.62),5.3,.5,1.45,Color("dcd8cc"))
	var taken: Array = Array(STACKS_23).duplicate()
	for x: float in stairs:
		taken.append(x)
		_doors_built+=1
		var q := pos(f,x,.0,.054)
		bay_entrance(q,_doors_built)
		for k in range(1,floors):t.blocks.room(pos(q,.0,base+k*storey-.33,.042),1.29,1.315)
	taken.append(-.5*w-2.2)
	taken.append(.5*w+2.2)
	taken.sort()
	for i in taken.size()-1:
		var a := float(taken[i])+2.75
		var b := float(taken[i+1])-2.75
		var n := maxi(0,floori((b-a+.5)/2.75))
		for j in n:
			var x := a+(b-a)*(j+.5)/n
			for k in floors:
				room(f,x,k,1.62 if j%2==0 else 1.3)
				part(f,Vector3(x,base+k*storey+2.33,.05),1.9,.16,.06,Color("d9cdb4"),"stone")


## Every flat glazed its loggia in its own way: white, dark or brown frames,
## some still open. The order is not taken from the photo.
func _mixed_loggia(f: Transform3D,n: int) -> void:
	var skin := Color("cbc5b7")
	var kind := posmod(n*37+11,20)
	if kind>5:
		loggia(f,2.16,skin,1.05,1 if kind in [6,9,13,17] else 2 if kind in [8,15] else 0,true)
		return
	# Open: parapet, slab, shaded back wall with a door and a window.
	part(f,Vector3(0,-.094,.5),2.26,.149,1.15,Color("a5a097"),"stone")
	part(f,Vector3(0,.022,1.),2.18,.967,.113,skin,"brickw")
	part(f,Vector3(0,.985,1.02),2.24,.05,.2,Color("b9b4a8"),"stone")
	part(f,Vector3(0,storey-.171,.5),2.26,.091,1.2,Color("a5a097"),"stone")
	if t.restoring:return
	plane(pos(f,0,.05,.03),2.2,storey-.25,skin.darkened(.12),"brickw")
	window(pos(f,-.42,.85,.05),1.,1.35,2)
	window(pos(f,.55,.08,.05),.72,2.12,1)


func _low_at(f: Transform3D,x: float,z := .4) -> float:
	var p := f*Vector3(x,0,z)
	return minf(-.7,t.gy(p.x,p.z).y-.45-f.origin.y)


## Brick goes on down where the ground falls away from the level base.
func _footing(f: Transform3D,w: float) -> void:
	var n := maxi(1,ceili(w/4.))
	for i in n:
		var x := ((i+.5)/n-.5)*w
		var low := minf(_low_at(f,x-w*.5/n),_low_at(f,x+w*.5/n))
		if low<-.75:part(f,Vector3(x,low,-.05),w/n+.01,base-low,.13,Color("cfc8b8"),"brickw")


func _odd_bricks(f: Transform3D,w: float,h: float,c: Color,share: float) -> void:
	## Single bricks from another firing, laid on the bond of the wall texture.
	## f stands in the middle of the lower edge, as for plane().
	if t.restoring:return
	var seeds := RandomNumberGenerator.new()
	seeds.seed = int(house.id)+roundi(f.origin.x*31.+f.origin.y*17.)
	var rows := floori(h/.1)
	for j in rows:
		var x := -.13 if j%2==1 else .0
		while x<w-.02:
			var a := maxf(x,.0)
			var b := minf(x+.26,w)
			x += .26
			if seeds.randf()>share or b-a<.05:continue
			var tone := c.darkened(seeds.randf_range(.05,.2)) if seeds.randf()<.62 else c.lerp(Color("cda084"),seeds.randf_range(.15,.5))
			var y := h-.1*(j+1)
			var p := f*Vector3(a-.5*w,y,.006)
			var q := f*Vector3(b-.5*w,y,.006)
			var up := f.basis.y*.1
			t.quad("brickw",p,q,q+up,p+up,tone,Rect2(a,.1*j,b-a,.1))


func terrace(f: Transform3D,w: float,wall: int,stairs: Array) -> void:
	part(f,Vector3(.0,height-.784,.023),w+.081,.647,.113,band,"brickw")
	part(f,Vector3(.0,height-.132,.072),w+.177,.078,.216,Color("376654"),"enamel")
	plane(pos(f,.0,base-.092,.014),w,storey-.028,Color("e4dfd1"))
	if not stairs.is_empty():
		stair_rows(f,w,stairs)
		return
	if wall not in [5,11] or w<16.:
		if w>9.:ends(f,w,2)
		return
	var twin := w>28.
	var groups := 2 if twin else 1
	var span := w/groups
	for g in groups:
		var origin := (g+.5)*span-.5*w
		var c := origin-.165*span
		var half := minf(3.43,span*.21)
		var lower := pos(f,c,.0,.056)
		for s: float in [-1.,1.]:
			var x := c+s*half*.52
			for k in range(1,floors):
				var tone := Color("3657a7") if (k+g)%3==1 else Color("8c7761")
				if k==2 and s>0.:tone=Color("7e403b")
				if k==3 and s<0.:tone=Color("d3c6b3")
				# Sheets as seen on the panorama of 25 May 2025.
				if site=="SD37":tone=Color((["59646a","2546b4","7f8c8f","a7aeac"] if s<0. else ["2546b4","4d2e29","d7d7d2","2546b4"])[(k-1+g)%4])
				loggia(pos(f,x,base+k*storey,.081),half-.07,tone,1.061,1 if k==2 else 0)
			part(f,Vector3(c+s*(half+.217),base+storey,.543),.421,4.*storey+.371,1.301,plinth,"stone")
		var n := maxi(2,floori((span*.664-half-.739)/2.412))
		var step := (span*.664-half-.715)/n
		for i in n:
			var x := c+half+.532+(i+.5)*step
			plane(pos(f,x,base+storey,.031),1.7,4.*storey-.12,band,"brickw")
			for k in floors:
				if k==0 and i==1 and g==1:continue
				room(f,x,k,minf(step-.291,1.788 if i==n-1 else 1.32))
			if i==1 and g==1:
				terrace_door(pos(f,x,.0,.065))
		var spare := .335*span-half
		if spare>2.42:
			for k in floors:room(f,origin-.5*span+spare*.5,k,1.364)
		terrace_door(lower)
		for s: float in [-1.,1.]:
			if half>2.81:room(lower,s*2.159,0,1.133)
		var strip := pos(f,origin+span*.49,base,.033)
		part(strip,Vector3.ZERO,.166,height-base-.16,.103,Color("e0dfd5"),"stone")
		for k in range(1,floors):
			part(strip,Vector3(.0,storey*k+.72,.03),.184,.054,.083,ASH,"metal")


func terrace_door(f: Transform3D) -> void:
	flight(f,1.918,.874,3,.163,ASH)
	part(f,Vector3(.0,.484,.033),1.588,2.212,.128,Color("b1aba0"),"stone")
	part(f,Vector3(.0,.517,.142),1.328,2.083,.112,Color("763d37"),"metal")
	part(f,Vector3(.443,1.29,.217),.041,.319,.084,ALU,"steel")
	var last := f*Vector3(-1.431,2.737,.0)
	for i in range(1,11):
		var a := PI*i*.1
		var p := f*Vector3(-cos(a)*1.431,2.737+.386*sin(a),.0)
		var z := f.basis.z*1.691
		t.quad("metal",p,last,last+z,p+z,Color("a03b31"),Rect2(0.,0.,.397,1.69))
		rod(last+z,p+z,.048,Color("9b392f"),"metal",7)
		last=p
	entry_light(f,.0,2.836,.646)


func gallery_wall(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if w<16. and site=="MR8" and f.origin.z>house.rect[1]+10.:
		# Pale cladding with yellow strips on the south end (atmos_s1162).
		plane(pos(f,0,.75,.05),w-.1,height-.75,Color("e9e4d6"))
		for i in 5:part(f,Vector3(w*(i/4.-.5)*.92,.9,.06),.34,height-1.,.05,Color("d8bf6a"),"paint")
		return
	if w<16.:
		ends(f,w,2)
		if site=="SV6" and edge_id in [0,2]:
			var sign := -1. if edge_id==0 else 1.
			for k in floors:loggia(pos(f,sign*(w*.5-1.871),base+k*storey,.074),3.267,balcony,.873,0)
		return
	if site=="MR8":
		var sections := 3
		var step := w/sections
		for j in sections:
			var cx := ((j+.5)/sections-.5)*w
			if not stairs.is_empty():
				var door := float(stairs[mini(j,stairs.size()-1)])
				bay_entrance(pos(f,door,.0,.05),j+1)
				for k in range(1,floors):room(f,door,k,1.227,-.316)
				for s: float in [-1.,1.]:
					for k in floors:
						room(f,cx+s*5.56,k,1.712)
						room(f,cx+s*7.744,k,1.364)
				continue
			var x := cx+.217*step
			_bank=j
			brick_bank(pos(f,x,0.,.052),step*.408,balcony,1.061,true,1)
			if j==1:
				# White door with a glazed light in the left half of the middle bank.
				var way := pos(f,x-step*.1,0.,1.16)
				flight(way,1.9,.8,2,.16,ASH,false)
				part(way,Vector3(0,.3,.03),2.,2.5,.12,Color("dfe1dc"),"enamel")
				part(way,Vector3(-.2,.34,.12),1.05,2.15,.08,Color("c9cdca"),"enamel")
				part(way,Vector3(-.2,1.3,.17),.6,.85,.03,Color("4a5a62"),"enamel")
			for i in 3:
				var station := cx+((i-1)*3.207-.236*step)
				for k in floors:
					if k==0 and i==1:
						part(f,Vector3(station,2.937,.193),1.589,.095,.589,Color("8e4939"),"metal")
					room(f,station,k,1.342)
				if i==0:service(pos(f,station,0.,.0),6.1,1)
		return
	var sea := site in ["SV8","SV10"]
	var equal := site=="SV10"
	if stairs.is_empty():
		var n := maxi(3,roundi(w/(4.7 if sea else 3.191)))
		for i in n:
			var x := (w-1.)*((i+.5)/n-.5)
			for k in floors:
				if i%3==0 and (k>0 or equal):
					loggia(pos(f,x,base+k*storey,.063),(w-1.)/n-.391,balcony,.967,0)
				else:room(f,x,k,1.943 if i%2 else 1.359)
		return
	var prev := -.5*w
	for i in stairs.size():
		var x := float(stairs[i])
		var stop := .5*w if i==stairs.size()-1 else .5*(x+float(stairs[i+1]))
		var accent := Color("91bcb9") if sea else band
		var paint := Color("266161") if sea else Color("5a4446")
		plane(pos(f,x,base,.019),3.507,height-base-.401,accent)
		var entry := pos(f,x,.0,.047)
		flight(entry,2.752,1.213,4,.171,ASH,not sea)
		var reach := 1.273 if site=="SV6" else .127
		if site=="SV6":
			part(entry,Vector3(.0,.423,.671),2.412,2.724,1.356,Color("d0bfa1"),"brickw")
		doors(pos(entry,.0,.682,reach+.134),1.426,2.139,2,paint,1.671,1.775)
		var canopy_ := pos(entry,.0,3.126,.907)
		canopy_.basis=canopy_.basis*Basis(R,.132)
		part(canopy_,Vector3.ZERO,3.128,.128,2.046,paint,"metal")
		entry_light(entry,.0,2.931,.484+reach)
		for k in range(1,floors):room(f,x,k,1.226,-.143)
		var last := stop
		for s: float in [-1.,1.]:
			var gap := x-prev if s<0. else last-x
			if gap<3.41:continue
			if site=="SV8" and gap>6.36:
				_half_eight(f,x,s,gap)
			elif sea and gap>6.36:
				# White banks stretch between the stair shafts. Sadovaya 10
				# has a horizontal decorative weather skirt on every floor.
				var n := maxi(1,roundi((gap-2.026)/5.286))
				for j in n:
					var wid := (gap-2.162)/n
					var station := x+s*(1.9+(j+.5)*wid)
					for k in floors:
						var y := base+k*storey
						loggia(pos(f,station,y,.016),wid-.127,balcony,1.046,0)
						if equal:
							part(f,Vector3(station,y+.294,1.132),wid-.123,.046,.09,band,"enamel")
						if (k+j+i)%7==2:t.blocks.add(4,pos(f,station,y+.527,1.266))
			elif site=="SV8b" and gap>6.28:
				brick_bank(pos(f,x+s*4.941,.0,.052),minf(gap-2.857,4.676),balcony,1.067,true,2)
			else:
				var n := maxi(1,roundi((gap-1.684)/2.947))
				for j in n:
					var station := x+s*(1.386+(j+.5)*(gap-1.71)/n)
					for k in floors:room(f,station,k,1.387)
		prev=stop
	if side==0:street_plate(pos(f,.5*w-.774,2.354,.104),true)


## Half a section of Sadovaya 8, av_sdy_SV8: one bank of loggias beside the
## entrance, then plain wall with a column of windows. Parapets change from
## white to turquoise by floors, one window column has grey-blue panels.
func _half_eight(f: Transform3D,x: float,s: float,gap: float) -> void:
	var grey := Color("7da5a4")
	for k in floors:
		loggia(pos(f,x+s*5.5,base+k*storey,.016),5.,Color("86c3bc") if k%2==1 else Color("e6e6de"),1.046,0)
	for e: float in [-1.,1.]:part(f,Vector3(x+s*(5.5+e*2.62),-.6,.5),.18,height+.5,1.05,Color(PANEL.SV8[0]).darkened(.04),"plaster")
	var columns := [gap-1.05]
	if gap>12.4:columns.append(gap-3.5)
	for i in columns.size():
		var u := x+s*float(columns[i])
		if s>0. and i==0:plane(pos(f,u,base+.35,.014),1.75,height-base-.9,grey)
		for k in floors:room(f,u,k,1.42)
	part(f,Vector3(x+s*(gap-1.4),base+storey-.42,.12),2.9,.07,.07,Color("8fbab4"),"enamel")


func blue_roof(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if not stairs.is_empty():
		stair_rows(f,w,stairs)
		return
	var n := maxi(3,roundi(w/3.461))
	for i in n:
		var x := w*((i+.5)/n-.5)
		for k in floors:room(f,x,k,1.771 if i%2 else 1.352)
		if i%3==2:
			plane(pos(f,x,base,.026),2.327,height-base-.582,band,"brickw")
			service(pos(f,x,.0,.017),6.11,1)
	if side==2:street_plate(pos(f,.5*w-1.084,2.416,.119),true)


func ochre_panels(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var shade := Color("ae765d")
	part(f,Vector3(.0,height-.913,.044),w+.191,.537,.143,Color("c8ac92"),"brickw")
	part(f,Vector3(.0,height-.325,.119),w+.347,.201,.301,Color("ab9884"),"stone")
	if not stairs.is_empty():
		stair_rows(f,w,stairs)
		return
	if side!=0:
		ends(f,w,2)
		return
	for s: float in [-1.,1.]:
		var wing := pos(f,s*(w*.5-3.068),0.,.054)
		brick_bank(wing,5.598,Color("bfced1"),1.063,true,2)
	for j in 8:
		var x := (j-3.5)*2.424
		var wide := j in [1,3,4,6]
		for k in floors:
			var y := base+k*storey
			if k>0 and wide:plane(pos(f,x,y-.448,.023),2.057,1.198,shade,"brickw")

			room(f,x,k,1.671 if wide else 1.177)
		if j%2:service(pos(f,x,0.,.02),6.1,1)
	part(f,Vector3(.0,height-.931,.133),.957,.864,.097,shade,"brickw")
	letters("4",pos(f,.0,height-.516,.201),.353,.462,Color("e4ddd2"),.021)


func stepped_brick(f: Transform3D,w: float) -> void:
	# Red brick climbs in steps to the galleries and frames a gable in each
	# section. Offsets from two panoramas of May 2025, rubble under the wall.
	if not t.mats.has("lm_rubble"):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/sh/boulder_wall.gdshader")
		m.set_shader_parameter("diffuse",load("res://tex/concrete_wall_006_d.jpg"))
		m.set_shader_parameter("bump",load("res://tex/concrete_wall_006_n.jpg"))
		m.set_shader_parameter("pieces",Vector2(3.1,3.6))
		t.world.feed(m)
		t.mats.lm_rubble = m
	var stone := "lm_rubble"
	plane(pos(f,.0,-1.7,.05),w,base+1.68,Color("7c6b58"),stone)
	part(f,Vector3(.0,base-.05,.05),w+.06,.09,.14,band,"brickw")
	for s: Array in [[2.1,1.],[-7.1,-1.]]:
		var o: float = s[0]
		var m: float = s[1]
		if m>0.:o = 25.3
		else:o = -7.1
		# From the gallery at x = o the section runs to the left for the right
		# half and is mirrored for the left half of the house.
		var at := func(v: float) -> float:return o-v if m>0. else o-23.2+v
		var spans := []
		for v0: float in [0.,23.2]:
			var d := 1. if v0==0. else -1.
			spans.append([v0,v0+d*7.4,storey-.02])
			spans.append([v0,v0+d*(3.9 if d>0. else 2.),storey*1.78])
		for q: Array in spans:
			var a: float = at.call(q[0])
			var b: float = at.call(q[1])
			plane(pos(f,(a+b)*.5,base,.024),absf(a-b),q[2],band,"brickw")
		for v: float in [7.85,14.75]:plane(pos(f,at.call(v),base,.03),.95,height-base-1.55,band,"brickw")
		var mid: float = at.call(11.3)
		for k: float in [-1.,1.]:
			var pitch := pos(f,mid+k*1.94,height-1.02,.042)
			pitch.basis=pitch.basis*Basis(B,-k*.33)
			part(pitch,Vector3.ZERO,4.25,.62,.05,band,"brickw")
		for q: Array in [[2.3,1.25],[5.6,1.85],[9.2,1.45],[13.1,1.45],[18.,1.85],[21.2,1.25]]:
			for k in floors:room(f,at.call(q[0]),k,q[1])
		for q: Array in [[5.6,2],[5.6,1],[18.,2]]:t.blocks.add(4,pos(f,at.call(q[0])+.5,base+q[1]*storey+.2,.219))
	for q: Array in [[-4.8,4.35],[-.2,4.35],[28.4,6.]]:sunk_gallery(pos(f,q[0],.0,.03),q[1])
	for x: float in [-7.05,-2.5,2.05,25.35,31.45]:part(f,Vector3(x,-1.6,.62),.34,height+1.6,1.3,band if x!=-2.5 else Color("776a5f"),"brickw")


func sunk_gallery(f: Transform3D,w: float) -> void:
	# Three galleries on posts. Below them the plinth is open and dark.
	plane(pos(f,.0,-1.7,.05),w,base+1.6,Color("4d443c"),"stone")
	for k in floors:
		var c := Color("c2b892")
		if k==2:c = Color("dfe0db")
		loggia(pos(f,.0,base+storey*k,.017),w,c,1.15,0)
	part(f,Vector3(.0,height-.75,.6),w+.1,.62,1.2,band,"brickw")
	part(f,Vector3(.0,height-.12,.6),w+.3,.09,1.36,roof_color,"metal")


func red_gables(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if not stairs.is_empty():
		stair_rows(f,w,stairs)
		return
	if side!=0:
		ends(f,w,2)
		return
	stepped_brick(f,w)
	street_plate(pos(f,11.027,2.167,.106),true)
