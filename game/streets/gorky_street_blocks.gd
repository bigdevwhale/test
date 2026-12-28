extends "res://game/streets/avenues_flats.gd"
## Gorkogo has several generations of residential buildings side by side,
## from short plastered two-storey blocks to angled brick point towers.
## Each wing keeps the original measured polygon and its own staircase.

# Finish, main colour, plinth, colour of balcony screens, floor height,
# basement height, pitched roof. The brick tones are deliberately muted.
const PALETTE := {
	"G1a":["brickw","c5b8a5","737980","7d887f",3.17,.89,true],
	"G3":["brickw","c2b39e","773a37","9facb3",2.84,.77,true],
	"G3a":["brickw","bfb2a2","733d39","88a2aa",2.84,.83,true],
	"G7":["brickw","b3a692","752e31","477597",2.91,.73,false],
	"G9":["plaster","ebe2cf","995d53","ba8b74",3.28,.78,true],
	"G11":["plaster","e6e3da","7a2f36","99918a",3.2,.62,true],
	"G15":["plaster","ead09a","8d7a68","a9aca6",3.18,.54,true],
	"G17":["plaster","cdba96","716657","537659",3.16,.65,false],
	"G19":["brickw","b9ad9c","763b39","33798a",2.89,.94,false],
	"G21":["brickw","d4cfc3","803d3a","427453",2.85,.86,false],
	"G30":["brickw","bfb098","877264","426d52",2.81,.69,true],
	"G31":["brickw","a99a86","6c2530","4d6c86",2.89,.74,true],
	"G32":["brickw","b7a58d","786455","816e60",2.83,.77,true],
	"G33":["plaster","e0b266","27858a","366c72",3.154,.756,true],
	"G34":["brickw","cebea2","79624d","38748a",2.82,.81,true],
	"G35":["brickw","d8b27f","784737","c17650",2.94,.97,true],
	"Rear":["brickw","d4af83","8c523e","cab6a0",2.94,.964,true],
	"G35a":["plaster","c0ad95","7b7468","71806d",3.16,.68,true],
	"G36":["cassette","bcbdbe","a19686","5e9659",3.34,.40,true],
	"G37":["brickw","ac6145","8d553e","dfddd0",2.96,.81,true],
	"G37a":["plaster","e0cfac","8c655b","ad795c",3.16,.67,true],
	"G39":["brickw","bd6748","ad593c","d3d5cf",2.94,1.43,true],
	"G39a":["brickw","d6d3c8","716461","cfbfad",3.15,.66,true],
	"G54":["brickw","c6b7a2","763336","395891",2.87,.79,true],
	"G56":["brickw","beb29f","863e36","586d9a",2.84,.68,true],
	"C8":["brickw","d9ccaf","877569","968273",3.27,.83,true],
}
const SMALL := ["G9","G15","G17","G35a","G37a","G39a"]
const POINTS := ["G30","G32","G34"]
const MODERN := ["G35","G37","G39"]
const JADE := Color("327457")
const RUST := Color("9f5139")
const SAND := Color("d5b080")
var edge_id := 0


func assemble(b: Dictionary) -> void:
	# Hand only the measured elevations to the common exterior builder.
	var plan := b.duplicate()
	plan.avenue = b.gorky_street
	if b.gorky_street.tag=="Rear":
		plan.lv=5
		plan.roof="984139"
	elif b.gorky_street.tag=="G33":
		plan.lv=2
	edge_id = -1
	build(plan)


func design() -> void:
	var spec: Array = PALETTE[site]
	finish = spec[0]
	wall_color = Color(spec[1])
	if finish=="av_skin":wall_color.a=.12
	plinth = Color(spec[2])
	balcony = Color(spec[3])
	storey = spec[4]
	base = spec[5]
	pitched = spec[6]


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	edge_id+=1
	dice.seed=int(house.id)*157+edge_id
	masonry(f,w)
	if w<1.6:return
	if side==0 and primary and w>6. and site not in ["C8","Rear","G33","G1a","G36","G19","G11"]:
		address(pos(f,w*.5-.916,3.126,.153))
	if site=="G19" and edge_id in [5,7]:
		painted_wall(f,w,stairs)
		return
	if site=="G11":
		eleven(f,w)
	elif site=="G33" and edge_id==1:
		orange_front(f,w)
	elif site=="G33" and edge_id==0:
		orange_side(f,w)
	elif site=="G33":
		insulated_corner(f,w,stairs)
	elif site=="Rear":
		red_roof(f,w,side,stairs)
	elif site in SMALL:
		vintage(f,w,side,stairs)
	elif site in POINTS:
		point_tower(f,w,side,stairs)
	elif site in MODERN:
		corner_block(f,w,side,stairs)
	elif site in ["G3","G3a"]:
		angular(f,w,side,stairs)
	elif site in ["G1a","G36","C8"]:
		institution(f,w,side,primary)
	elif not stairs.is_empty():
		stair_bays(f,w,stairs)
		service(f,w,maxi(1,roundi(w/5.6)))
	else:
		match site:
			"G7":
				if side==0:
					plane(pos(f,0.,base,.016),w,1.21,Color("c9cac4"),"brickw")
					banded(f,w,"DWWDWWDDWDDWLWDWD",true)
				elif side==1:banded(f,w,"DWDLDWLWDWWLDWDLDWDL")
				else:ends(f,w,2)
				if w>26.:service(f,w,roundi(w/7.))
			"G19":market_block(f,w)
			"G21":
				if edge_id==2:
					banded(f,w,"AB",true)
					gas(pos(f,.0,.0,.606),w,3.11)
					for k in floors:
						for s: float in [-1.,1.]:
							part(f,Vector3(w*.233*s,base+k*storey+.12,.669),6.294,.815,.156,Color("d6d1c8"),"brickw")
					for s: float in [-1.,1.]:
						part(f,Vector3(s*(w*.5-.19),base,.255),.429,height-base-.14,.613,plinth.lightened(.319),"brickw")
				elif w>21.:banded(f,w,"DDWLLWDDWLDWDDWLLWDW")
				elif w>6.:ends(f,w,2)
			"G31","G54","G56":
				if side==0:
					var pattern := "DWLDWLDDLLDWLDWLDWLLDDWLDWLDDLLW" if site=="G31" else (
						"DWLDDWLLDWWDWLDDWLLDW" if site=="G54" else "WLDWDDLLWDWLLDWDWLDD")
					banded(f,w,pattern)
					if site=="G54":
						basket_shop(pos(f,22.48,0.,0.))
						green_shop(pos(f,-12.9,0.,0.))
					service(f,w,roundi(w/7.2))
				elif site=="G31" and side==1:
					# The end facing no. 19.
					paired_bays(f,w,-.055*w,["2c7350","27737c","2b5c4c","52776a","2b5c4c","2f6551","2b5c4c","dcdcd6"],[0,0,0,3,0,0,0,0])
					for x: float in [-.18,.09]:room(f,x*w,0,1.41)
				elif site=="G54" and side==3:
					# Painted ground floor and a service door towards the crossing.
					plane(pos(f,0.,0.,.014),w,base+storey-.22,Color("b9bd9e"),"plaster")
					paired_bays(f,w,.07*w,["dbdbd6","d6d6d0","63665f","666962","dfdfda","a9b5bf","dfdfda","35478c"],[0,0,1,1,0,3,0,0])
					room(f,-.02*w,0,1.41)
					end_door(pos(f,.22*w,.0,.02))
				else:ends(f,w,2 if site!="G54" else 1)
	if w>9.2:pipes(f,w,.338)


func end_door(f: Transform3D) -> void:
	part(f,Vector3(0.,.0,.5),1.7,.15,1.,GRIT,"stone")
	part(f,Vector3(0.,.15,.03),1.12,2.12,.1,DARK,"steel")
	part(f,Vector3(0.,.17,.07),1.,2.04,.08,Color("aeb1ad"),"enamel")
	part(f,Vector3(.36,1.1,.13),.05,.24,.07,ALU,"steel")


func address(f: Transform3D) -> void:
	var n := site.substr(1).replace("a","А")
	var plate := Color("26467c")
	part(f,Vector3.ZERO,.627,.372,.042,WHITE,"paint")
	part(f,Vector3(0.,.017,.027),.599,.34,.024,plate,"enamel")
	letters("ГОРЬКОГО",pos(f,0.,.286,.046),.457,.069,WHITE,.009)
	letters(n,pos(f,0.,.138,.046),.148 if n.length()==1 else .275,.163,WHITE,.01)


func banded(f: Transform3D,w: float,pattern: String,first_glazed := false) -> void:
	# Inset bays, kitchen windows and individually clad loggias. Glass
	# panels are held in a second layer of separate exterior frames.
	var spans: Array[float] = []
	var sum_ := 0.
	for c in pattern:
		var step := 2.71
		if c=="W":step=3.12
		if c=="L":step=3.63
		if c in ["A","B"]:step=3.91 if site=="G19" else 6.28
		spans.append(step)
		sum_+=step
	var scale := (w-1.11)/sum_
	var u := -.5*(w-1.11)
	for j in spans.size():
		var length_ := spans[j]*scale
		var x := u+length_*.5
		u+=length_
		var key := pattern.substr(j,1)
		var wide := key in ["W","A","B"]
		var glass_width := minf(length_-.437,1.989 if wide else 1.389)
		var is_bay := key in ["L","A","B"]
		if is_bay and site=="G21":
			for s: float in [-1.,1.]:
				part(f,Vector3(x+s*(length_*.5-.065),base,.169),.194,height-base,.357,wall_color,"brickw")
		for k in floors:
			if k==0 and site=="G54" and (absf(x-22.48)<4.26 or absf(x+12.9)<4.9):continue
			if k==0 and site=="G19" and edge_id==8 and x<4.2:continue
			if is_bay and (k>0 or first_glazed):
				var bay := pos(f,x,base+k*storey,.016)
				var tint := balcony
				var style := 0
				match site:
					"G7":
						tint=Color("2d5a91") if k<3 or j%3 else Color("8ba3ad")
						style=3 if k==1 else 0
					"G19":
						if k in [0,4]:tint=Color("cccabd")
						if k==1:tint=Color("23777c")
						if k==2:tint=Color("949dac")
						if k==3:tint=Color("a6abae")
						style=2 if k==2 else 0
					"G21":
						tint=Color("d4d1c8") if k<4 or j%2==0 else JADE
						style=0 if k!=3 else 3
					"G31":
						var mode := (j*7+k*3)%11
						if mode in [2,3]:
							t.blocks.terrace(bay,false)
							continue
						tint=[Color("31589c"),Color("c8c8be"),Color("a3a99f"),Color("7c7163")][mode%4]
						style=1 if mode in [1,8] else 0
					"G54","G56":
						if (k+j*3)%9==2:tint=Color("adbabf")
						elif (k+j*3)%9==7:tint=Color("7084a1")
						style=0 if (k+j)%5 else 1
				var bw := minf(length_-.135,6.32 if wide else 3.23)
				var depth := .648 if site in ["G19","G21"] else .963
				loggia(bay,bw,tint,depth,style,site=="G21" and j%2==0)
				if k==floors-1:
					part(bay,Vector3(0.,storey-.066,depth*.525),bw+.183,.094,depth+.203,ZINC,"slate")
			else:
				room(f,x,k,glass_width)
				if (j*11+k*5)%41==4:t.blocks.add(4,pos(f,x,base+k*storey+.106,.211))


func angular(f: Transform3D,w: float,_side: int,stairs: Array) -> void:
	# The two towers near no. 3 are rotated to the street and have several
	# narrow returns on all four elevations, including the entry projection.
	if not stairs.is_empty():
		var x := float(stairs[0])
		flight(pos(f,x,0.,.02),2.15,.847,4,.154,GRIT,false)
		var p := pos(f,x,.616,.08)
		part(p,Vector3.ZERO,1.28,2.1,.135,DARK,"steel")
		part(p,Vector3(0.,.028,.076),1.173,2.033,.1,Color("3c86a3"),"enamel")
		part(p,Vector3(.357,.887,.136),.07,.31,.089,ALU,"steel")
		var hood := pos(p,0.,2.46,.0).rotated_local(R,.247)
		part(hood,Vector3(0.,0.,.74),2.129,.118,1.59,Color("27769b"),"metal")
		entry_light(f,x,2.853,.631)
		for s: float in [-1.,1.]:
			part(f,Vector3(x+s*1.562,base,.121),.223,height-base,.323,wall_color,"brickw")
			for k in floors:
				room(f,x+s*3.189,k,1.362)
				if k and s>0.:room(f,x,k,1.216,.636)
		if site=="G3":gas(f,w,3.344)
		return
	if edge_id in [2,9,12]:
		for k in floors:
			loggia(pos(f,0.,base+k*storey,.038),w-.33,balcony if k%3 else COPING,.398,0)
	elif w>13.:banded(f,w,"WDDDW")
	elif w>6.5:ends(f,w,1 if edge_id==0 else 2)


func point_tower(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var roofed := (side in [1,3]) if site=="G32" else (side in [0,2])
	if roofed:
		# The white concrete gables rise above deep metal eaves.
		var a := f*Vector3(-.5*w,height-.063,.21)
		var b := f*Vector3(.5*w,height-.063,.21)
		var v := f*Vector3(.0,height+2.32,.21)
		t.quad("plaster",a,b,v,v,Color("d4d2c8"),Rect2(0.,0.,w,2.38))
		for s: float in [-1.,1.]:
			var rake := pos(f,w*.25*s,height+1.106,.227)
			rake=rake.rotated_local(B,-s*atan2(2.383,.5*w))
			part(rake,Vector3(0.,-.112,0.),Vector2(.5*w,2.383).length()+.248,.218,.323,CREAM,"paint")
			part(rake,Vector3(0.,.059,0.),Vector2(.5*w,2.383).length()+.301,.084,.524,roof_color,"metal")
	if not stairs.is_empty():
		stair_bays(f,w,stairs)
	elif side==0:
		# From the junction with Zavarykina both outside stacks and the
		# two little columns of windows between them are visible at once.
		var bay_width := w*.168
		for s: float in [-1.,1.]:
			var x := s*w*.335
			var edge := x+s*(bay_width*.5+.082)
			part(f,Vector3(edge,base,.254),.211,height-base-.149,.583,wall_color,"brickw")
			for k in floors:
				var tint := balcony
				if site=="G34":
					var palette := [JADE,Color("923e3b"),Color("36568c"),Color("82b6c1"),ASH,Color("cdc1ad")]
					tint=palette[k] if s>0. else palette[(k+3)%6]
				elif site=="G30" and k>1:tint=[ASH,Color("bec3bd"),Color("817f79"),Color("665344")][k%4]
				elif site=="G32" and k%3==1:tint=Color("a89e91")
				var unit := pos(f,x,base+k*storey,.016)
				loggia(unit,bay_width,tint,.631,1 if k==floors-1 else (2 if site=="G32" else 0))
				room(f,s*w*.139,k,1.116)
			part(f,Vector3(x,height-.327,.322),bay_width+.321,.205,.824,ZINC,"metal")
	elif side==1:
		banded(f,w,"DWDD")
	else:
		var x := -.112*w
		var bw := 3.68
		for k in floors:
			var tint := balcony
			if site=="G30" and k==3:tint=Color("286d47")
			if k in [1,4]:tint=Color("9d9180")
			if k==floors-1:tint=Color("7e746d")
			loggia(pos(f,x,base+k*storey,.031),bw,tint,.697,2 if k>2 else 1)
			room(f,w*.323,k,1.337)
		for s: float in [-1.,1.]:
			part(f,Vector3(x+s*(bw*.5+.079),base,.233),.19,height-base,.498,wall_color,"brickw")
		part(f,Vector3(x,height-.337,.475),bw+.392,.175,1.16,ZINC,"metal")
	service(f,w,3)


func cap() -> void:
	if site not in POINTS:
		super()
		if site=="G15" and not t.restoring:
			var q: Array=house.rect
			var g := Transform3D(Basis(U,-q[4]),Vector3(q[0],float(house.y)+height,q[1]))
			for s: float in [-1.,1.]:
				gable(pos(g,s*q[2]*.2,.75,.6),2.6,2.7,1.45,roof_color,WHITE)
				gable(pos(g,s*q[2]*.2,.75,-.6,PI),2.6,2.7,1.45,roof_color,WHITE)
				part(g,Vector3(s*q[2]*.36,.9,-.8),1.1,3.1,1.,roof_color.darkened(.08),"metal")
				part(g,Vector3(s*q[2]*.36,4.,-.8),1.25,.12,1.15,roof_color.darkened(.2),"metal")
		return
	if t.restoring:return
	var r: Array=house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],float(house.y)+height,r[1]))
	var w: float = .5*r[2]+.597
	var d: float = .5*r[3]+.446
	if site=="G32":
		f=f.rotated_local(U,PI*.5)
		w=.5*r[3]+.597
		d=.5*r[2]+.446
	for s: float in [-1.,1.]:
		var a := f*Vector3(s*w,-.127,s*d)
		var b := f*Vector3(s*w,-.127,-s*d)
		var c := f*Vector3(.0,2.447,-s*d)
		var e := f*Vector3(.0,2.447,s*d)
		t.quad("metal",a,b,c,e,roof_color,Rect2(0.,0.,2.*d,Vector2(w,2.574).length()))
		part(f,Vector3(s*(w-.269),-.269,0.),.711,.161,d*2.,MORTAR,"post")
		vent(pos(f,s*1.94,.76,s*3.4),.756,1.79)
	rod(f*Vector3(.0,2.46,-d),f*Vector3(.0,2.46,d),.123,roof_color,"metal",9)


func corner_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if not stairs.is_empty():
		stair_bays(f,w,stairs)
		return
	var edge := RUST if site=="G35" else SAND
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w*.5-.169),base,.076),.441,height-base,.191,edge,"brickw")
		part(f,Vector3(s*(w*.5-.329),base,.089),.132,height-base,.249,edge.lightened(.12),"brickw")
	if site=="G39":
		for y in [.54,.843,1.193]:
			part(f,Vector3(0.,y,.071),w+.123,.105,.169,SAND,"brickw")
	plane(pos(f,0.,base,.029),w-.688,storey-.033,SAND if site!="G37" else Color("ad624b"),"brickw")
	var front := side==0
	var bays: Array
	if site=="G35":
		bays = [[-.352,.136,"window"],[-.024,.402,"balcony"],[.337,.172,"window"]] if front else [
			[-.219,.19,"window"],[.232,.196,"window"]]
	elif site=="G37":
		bays = [[-.313,.172,"window"],[.0,.326,"balcony"],[.344,.161,"window"]]
	else:
		bays = [[-.426,.135,"balcony"],[-.295,.118,"window"],[-.155,.109,"window"],
			[.047,.25,"balcony"],[.244,.087,"window"],[.334,.104,"window"],[.448,.097,"balcony"]] if front else [
			[-.266,.18,"window"],[.153,.4,"balcony"]]
	for col in bays:
		var x := float(col[0])*w
		var span := float(col[1])*w
		var is_balcony: bool = col[2]=="balcony"
		var wide := 2.101 if front else 1.52
		if not is_balcony and site!="G37":
			var tint := (SAND if absf(float(col[0]))<.27 else RUST) if site=="G39" else Color("dcb984")
			plane(pos(f,x,base,.041),span,height-base-.324,tint,"brickw")
			for s: float in [-1.,1.]:
				part(f,Vector3(x+s*(span*.5+.029),base,.071),.096,height-base-.154,.173,edge,"brickw")
		for k in floors:
			var y := base+k*storey
			if is_balcony and k>0:
				var tint := balcony
				if site=="G35":tint=RUST if k%3 else Color("b8ad94")
				var unit := pos(f,x,y,.033)
				if span>6.56 and site=="G35":
					for s: float in [-1.,1.]:
						loggia(pos(unit,s*span*.25,0.,0.),span*.5-.069,tint,1.07,0 if k%3 else 2,true)
				else:
					loggia(unit,span,tint,1.044,0)
				if k==floors-1:
					part(unit,Vector3(0.,storey-.271,.54),span+.146,.164,1.243,roof_color,"metal")
			else:
				var aperture := minf(wide,span-.334)
				if site=="G39" and front and span>4. and k==0:
					room(f,x-1.446,k,1.488)
					room(f,x+1.446,k,1.486)
					continue
				t.blocks.room(pos(f,x,y+.776,.108),aperture,1.544)
				if k==0 and site=="G35":
					for i in 12:
						var bar := pos(f,x+aperture*((i+.5)/12.-.5),y+.779,.193)
						part(bar,Vector3.ZERO,.024,1.533,.031,IRON,"steel")
					part(f,Vector3(x,y+1.625,.205),aperture,.032,.049,IRON,"steel")
				if site=="G35":
					var c := Color("bd7357")
					part(f,Vector3(x,y+.568,.107),span+.071,.121,.226,c,"brickw")
					arch(pos(f,x,y+2.426,.121),aperture*.596,.239,.062,c,"brickw")
	service(f,w,maxi(2,roundi(w/5.55)))


func vintage(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	var front := side==0
	var count := 3 if side%2 else (6 if site in ["G9","G17"] else 8)
	var tall := site in ["G9","G15","G17"]
	var width := w-.86
	if site=="G35a":
		# The orange facade in the view from Zavarykina is the nursery
		# in the foreground. This smaller 1955 block is across its garden.
		plane(pos(f,0.,base+.024,.022),w,storey-.174,Color("c5b9a2"))
		for j in count:
			var station := width*((j+.5)/count-.5)
			part(f,Vector3(station,base-.109,.091),width/count-.045,.147,.186,plinth,"stone")
		part(f,Vector3(0.,height-.514,.088),w+.211,.163,.242,Color("d4c9b5"))
	elif site=="G9":
		for i in count:
			var x := width*((i+.5)/count-.5)
			if not front:break
			# Peach spandrels between the two rows of windows, cream piers.
			plane(pos(f,x,base+2.52,.029),width/count-.731,1.42,Color("d99a72"))
			part(f,Vector3(x+width/count*.5-.19,base,.05),.59,height-base-.251,.193,CREAM)
		part(f,Vector3(0.,base+storey+.18,.042),w+.11,.132,.197,CREAM)
		for y in [height-.574,height-.451,height-.389]:
			part(f,Vector3(.0,y,.098),w+.31,.073,.309,CREAM)
	elif site=="G15":
		# Stained and patched limewash around the damp ground floor.
		plane(pos(f,0.,base-.051,.035),w,storey-.51,Color("ead9b0"))
		# Old ochre coat where the limewash has come off.
		for i in roundi(w*.8):
			var x := dice.randf_range(-.47,.47)*w
			var y := base+(dice.randf_range(2.35,3.1) if i%2 else dice.randf_range(3.3,5.6))
			var size := dice.randf_range(.25,1.1)
			for k in 4:
				plane(pos(f,x+dice.randf_range(-.5,.5)*size,y+dice.randf_range(-.3,.3)*size,.046+.001*k),size*dice.randf_range(.25,.8),size*dice.randf_range(.12,.42),Color("d2ab62").lerp(Color("d8c59a"),dice.randf()))
		for i in roundi(w*.633):
			var x := dice.randf_range(-.46,.46)*w
			var y := base+dice.randf_range(.04,.289)
			plane(pos(f,x,y,.049),dice.randf_range(.213,1.06),dice.randf_range(.053,.184),Color("cdb27c"))
		part(f,Vector3(0.,height-.48,.098),w+.221,.136,.248,wall_color.lightened(.071))
		if front:
			for i in 12:
				var u := -w*.43+i*(w*.86/11.)
				var hi := 2.264 if i%2 else 5.319
				var fissure := PackedVector3Array()
				for j in 6:
					fissure.append(f*Vector3(u+.076*sin(.912*i+j*1.731),hi-j*.163,.051))
				pipe(fissure,.013,Color("9f9080"),"plaster",4)
	elif site=="G17":
		# Render with shallow pilasters under a deep fascia of pale panels.
		part(f,Vector3(0.,height-.55,.07),w+.3,1.62,.24,Color("d6d7d2"),"cassette")
		part(f,Vector3(0.,height+1.07,.1),w+.42,.07,.34,Color("9ea3a2"),"metal")
		for i in count+1:
			part(f,Vector3(width*(float(i)/count-.5),base,.04),.42,height-base-.55,.11,wall_color.lightened(.12))
		if f.basis.z.dot(Basis(U,-2.316051917).x)>.9:
			for s: float in [-.22,.22]:rod(f*Vector3(w*.31+s,1.9,.3),f*Vector3(w*.31+s,height+1.4,.3),.022,IRON,"steel",5)
			for i in 17:rod(f*Vector3(w*.31-.22,2.+i*.36,.3),f*Vector3(w*.31+.22,2.+i*.36,.3),.014,IRON,"steel",4)
	for x_ in stairs:
		var x := float(x_)
		stair(pos(f,x,0.,.084),tall)
		t.blocks.room(pos(f,x,base+storey-.091,.133),1.349,1.664,tall)
	for i in count:
		var x := width*((i+.5)/count-.5)
		var free := true
		for door in stairs:
			if absf(x-door)<2.13:free=false
		if not free:continue
		for k in floors:
			var y := base+storey*k+.747
			if front and k==1 and site=="G15" and i in [1,3,4,6]:
				if i==4:
					loggia(pos(f,x,base+storey,.037),3.175,Color("938d80"),.969,2)
				else:
					old_balcony(pos(f,x,base+storey,.071))
				continue
			var vw := 1.718 if i%3==1 else 1.344
			var vh := 1.716 if tall else 1.524
			var win := pos(f,x,y,.133)
			t.blocks.room(win,vw,vh,tall)
			if site=="G9":
				for s: float in [-1.,1.]:
					part(win,Vector3(s*(vw*.5+.087),-.088,-.03),.137,vh+.158,.186,CREAM)
				part(win,Vector3(0.,vh+.027,.014),vw+.487,.097,.241,CREAM)
				part(win,Vector3(0.,-.132,.014),vw+.453,.101,.276,CREAM)
	if front and site=="G15":gas(f,w,3.376,Color("928364"))
	if front and site=="G9":gas(f,w,3.733,Color("aa8951"))


func old_balcony(f: Transform3D) -> void:
	# Thin worn slab with pale green-grey pickets, door and window behind.
	var rail_ := Color("a9b4a6")
	t.blocks.room(pos(f,-.55,.05,.05),.8,2.3,true)
	t.blocks.room(pos(f,.55,.72,.05),1.15,1.62,true)
	part(f,Vector3(0.,-.16,.42),2.75,.15,.95,Color("a08a70"),"stone")
	for y: float in [.05,.93]:
		rod(f*Vector3(-1.32,y,.86),f*Vector3(1.32,y,.86),.02,rail_,"steel",5)
		for s: float in [-1.,1.]:rod(f*Vector3(s*1.32,y,.02),f*Vector3(s*1.32,y,.86),.02,rail_,"steel",5)
	for i in 19:part(f,Vector3((i-9)*.1467,.05,.86),.028,.88,.02,rail_,"enamel")
	for s: float in [-1.,1.]:
		for i in 6:part(f,Vector3(s*1.32,.05,.1+i*.14),.02,.88,.028,rail_,"enamel")


func painted_wall(f: Transform3D,w: float,stairs: Array) -> void:
	# Insulated and rendered walls towards no. 17, see gorky_skyline.gd.
	var art := preload("res://game/streets/gorky_skyline.gd").new(t,range_end)
	var render := Color("d6d2c3")
	plane(pos(f,0.,base,.03),w,height-base-.05,render)
	part(f,Vector3(0.,base-.05,.045),w,.06,.13,plinth.darkened(.1),"stone")
	if edge_id==7:
		art.gable_wall(f,w,base)
		t.blocks.add(4,pos(f,-.62,base+1.92,.16))
		return
	# The rear wing: blind for five metres, then a narrow column of windows
	# in an orange band. The rest is hidden from the street and is assumed.
	var left := -w*.5
	art.wing_wall(f,w,base,4.7,1.1,height-base-.6)
	for k in range(1,floors):room(f,left+5.25,k,.72)
	for x: float in stairs:
		stair(pos(f,x,0.,.036))
		for k in range(1,floors):room(f,x,k,1.22,-.336)
	for x: float in [left+7.5,1.6,4.7,7.8,10.9]:
		for k in floors:room(f,x,k,1.386)
	pipes(f,w,.338)


func market_block(f: Transform3D,w: float) -> void:
	if edge_id==8:
		banded(f,w,"DWWDWAB",true)
		grocery(f)
	elif edge_id==9:
		banded(f,w,"LLD",true)
	elif w>11.:
		banded(f,w,"DLDW")
	elif w>6.:
		ends(f,w,2)

func mesh_panel(f: Transform3D,w: float,h: float,c: Color) -> void:
	for y: float in [0.,h]:rod(f*Vector3(-w*.5,y,0.),f*Vector3(w*.5,y,0.),.022,c,"enamel",6)
	var n := roundi(w/.11)
	for i in n+1:part(f,Vector3((float(i)/n-.5)*w,0.,0.),.014,h,.014,c,"enamel")
	for i in 7:part(f,Vector3(0.,h*(i+1)/8.,0.),w,.012,.012,c,"enamel")


func eleven(f: Transform3D,w: float) -> void:
	# Two storeys on the corner of Tukaya: white render towards that street,
	# yellow below, a pediment at the Gorkogo end, dark red metal skirting.
	var ochre := Color("d9b65f")
	var skirt := Color("742a33")
	skirt.a=.54
	part(f,Vector3(0.,-.5,.05),w+.05,base+.52,.07,skirt,"av_skin")
	var street := f.basis.z.dot(Basis(U,-2.316051917).x)>.9
	var n := maxi(1,roundi(w/3.4))
	plane(pos(f,0.,base+.02,.024),w,storey-.3,ochre.lerp(wall_color,.55) if street else ochre)
	part(f,Vector3(0.,base+storey-.24,.05),w+.1,.13,.15,WHITE)
	for i in n:
		var x := (w-.7)*((i+.5)/n-.5)
		if not street:plane(pos(f,x,base+storey+2.3-1.62,.028),1.9,1.75,Color("e8cf8e"))
		for k in 2:
			var win := pos(f,x,base+k*storey+.76,.13)
			if street and k==0 and i in [4,8]:continue
			t.blocks.room(win,1.42,1.62,true)
			if k==0:
				for j in 9:part(win,Vector3((j-4)*.165,.02,.07),.018,1.58,.018,WHITE,"steel")
				for y: float in [.35,1.2]:part(win,Vector3(0.,y,.07),1.42,.018,.02,WHITE,"steel")
	if not street:return
	var blue := Color("2f69ad")
	for i in [4]:
		var g := pos(f,(w-.7)*((i+.5)/n-.5),0.,.05)
		flight(g,2.1,1.2,3,.16,GRIT,true)
		doors(pos(g,0.,.48,.05),1.3,2.2,1,COCOA,.7,1.95)
		canopy(pos(g,0.,2.75,0.),2.4,1.1,.5,blue)
	var sign_ := pos(f,-1.2,base+storey-.55,.1)
	part(sign_,Vector3.ZERO,4.6,.8,.1,Color("7cc0cf"),"enamel")
	gable(pos(f,-w*.5+6.1,height-.03,-5.2),11.2,5.45,3.3,roof_color,WHITE)
	t.blocks.room(pos(f,-w*.5+6.1,height+.75,.3),1.05,1.05)


func orange_front(f: Transform3D,w: float) -> void:
	# No. 33 towards Gorkogo: orange and yellow fields divided by stepped teal
	# bands, a wide pediment with a medallion and a two-storey bay window.
	var teal := Color("2a8f8a")
	var orange := Color("e0702f")
	var yellow := Color("dcae58")
	var skirt := Color("27858a")
	skirt.a=.54
	part(f,Vector3(0.,-1.4,.05),w+.06,base+1.42,.08,skirt,"av_skin")
	plane(pos(f,0.,base,.02),w,height-base-.2,yellow)
	plane(pos(f,0.,base,.024),w,storey-.1,orange)
	for r: Array in [[-13.6,3.3],[-3.,2.2],[6.4,3.4],[13.5,2.9]]:
		plane(pos(f,r[0],base+storey-.12,.024),r[1],storey-.1,orange)
	for r: Array in [[-15.,-11.95,2.*storey-.35],[-11.95,-9.2,storey-.1],[-9.2,-7.4,storey-.75],[-3.9,-2.,storey-.75],[-2.,.6,storey-.1]]:
		part(f,Vector3((r[0]+r[1])*.5,base+r[2],.03),r[1]-r[0]+.2,.34,.05,teal)
	for r: Array in [[-15.,base,2.*storey-.1],[-11.95,base+storey-.1,storey-.1],[-9.2,base+storey-.75,.9],[-7.5,base,storey-.45],[-3.8,base,storey-.45],[.6,base+storey-.1,storey+.05]]:
		part(f,Vector3(r[0],r[1],.03),.34,r[2],.05,teal)
	part(f,Vector3(0.,height-.4,.03),w+.11,.29,.16,teal.lightened(.15))
	var centre := -5.65
	for x: float in [-13.4,-10.3,-1.1,2.4,5.6,8.4,11.2,13.8]:
		for k in 2:
			if k==1 and x==11.2:
				loggia(pos(f,x,base+storey,.037),2.5,teal.darkened(.2),.78,0)
				continue
			if k==1 and x in [8.4,13.8]:continue
			t.blocks.room(pos(f,x,base+storey*k+.747,.11),1.36,1.55)
	# Bay on three facets, one window to each storey and facet.
	var half := 1.45
	var deep := .95
	var top := height+.35
	for g: Array in [[0.,deep,0.,1.7],[-1.15,deep*.5,-.99,1.13],[1.15,deep*.5,.99,1.13]]:
		var p := pos(f,centre+float(g[0]),0.,float(g[1]),float(g[2]))
		var span: float = g[3]
		plane(pos(p,0.,-1.5,0.),span,base+1.5,Color("27858a"))
		plane(pos(p,0.,base,0.),span,top-base,orange)
		for k in 2:t.blocks.room(pos(p,0.,base+storey*k+.75,.03),1.2 if span>1.5 else .66,1.6)
		for y: float in [base-.05,top-.42]:part(p,Vector3(0.,y,.03),span+.08,.16,.12,teal if y<2. else WHITE.darkened(.1))
		part(p,Vector3(0.,top-.02,-.15),span+.3,.14,.7,WHITE.darkened(.08))
	t.block(PackedVector2Array([Town.v2(f*Vector3(centre-half,0.,0.)),Town.v2(f*Vector3(centre-.85,0.,deep)),Town.v2(f*Vector3(centre+.85,0.,deep)),Town.v2(f*Vector3(centre+half,0.,0.))]))
	part(f,Vector3(centre,top+.1,.3),2.3,.1,1.2,roof_color,"metal")
	gable(pos(f,centre,height-.04,-5.5),14.2,5.85,3.95,roof_color,orange)
	var eye := f*Vector3(centre,height+2.05,.36)
	rod(eye,eye+f.basis.z*.05,.5,Color("7f8a86"),"enamel",22)
	ring(eye+f.basis.z*.05,f.basis.z,.62,.13,teal,"paint",24,6)


func orange_side(f: Transform3D,w: float) -> void:
	# No. 33 towards Zavarykina. Fields measured from the left corner on two
	# panoramas of May 2025, good to about .3 m.
	var teal := Color("3a9578")
	var orange := Color("e0702f")
	var yellow := Color("c99c49")
	var skirt := Color("227a6c")
	skirt.a=.54
	var left := -w*.5
	var tall := height-base-.25
	part(f,Vector3(0.,-1.4,.05),w+.06,base+1.42,.08,skirt,"av_skin")
	plane(pos(f,0.,base,.02),w,tall,orange)
	# left edge, right edge, bottom and top as shares of the wall, colour
	for r: Array in [[0.,w,.93,1.,teal],[0.,.65,.16,1.,teal],[.65,3.4,.3,.93,yellow],[5.8,8.85,.3,.93,yellow],[8.85,14.,.3,.43,yellow],
			[16.3,17.6,.3,1.,teal],[17.6,21.3,.3,.43,teal],[17.6,20.7,.43,.93,yellow],[20.6,22.2,0.,.43,teal],
			[25.9,27.1,0.,.43,teal],[27.,31.6,.3,.44,teal],[25.9,29.9,.44,.93,yellow],[29.9,31.6,.44,.93,teal],[w-1.2,w,.16,.93,teal]]:
		plane(pos(f,left+(r[0]+r[1])*.5,base+tall*float(r[2]),.026),float(r[1])-float(r[0]),tall*(float(r[3])-float(r[2])),r[4])
	part(f,Vector3(0.,height-.3,.05),w+.2,.16,.3,WHITE.darkened(.08))
	for q: Array in [[2.6,1],[6.55,0],[6.55,1],[10.3,0],[12.9,1],[15.8,0],[19.7,0],[19.4,1],[27.9,0],[28.6,1],[32.4,0],[32.4,1]]:
		t.blocks.room(pos(f,left+float(q[0]),base+storey*int(q[1])+.747,.11),1.38,1.56)
	loggia(pos(f,left+10.4,base+storey,.037),3.4,skirt.darkened(.1),.82,0)
	# Bay with a pediment of its own.
	var bay := left+24.
	facet_bay(f,bay,orange,Color("227a6c"))
	gable(pos(f,bay,height-.04,-4.6),9.4,4.9,2.9,roof_color,orange)
	var eye := f*Vector3(bay,height+1.45,.34)
	rod(eye,eye+f.basis.z*.05,.4,Color("7f8a86"),"enamel",20)
	ring(eye+f.basis.z*.05,f.basis.z,.5,.11,teal,"paint",22,6)
	# Raised entrance with its steps along the wall and a dark notice board.
	var door := pos(f,left+13.9,0.,.05)
	part(door,Vector3(.2,-.9,.75),2.6,base+.9,1.5,Color("27858a"),"stone")
	rect(pos(door,.2,0.,.75),2.6,1.5)
	flight(pos(door,-1.1,0.,.75,-PI*.5),1.4,.1,5,base/5.,GRIT,true)
	doors(pos(door,0.,base,.05),1.1,2.15,1,Color("4a3a34"),.6,1.95)
	part(door,Vector3(-1.25,base+.75,.02),.7,1.25,.04,Color("2b2623"),"paint")
	for k: float in [-.95,1.45]:
		rod(door*Vector3(k,base,1.45),door*Vector3(k,base+.95,1.45),.025,IRON,"steel",6)
	rod(door*Vector3(-.95,base+.95,1.45),door*Vector3(1.45,base+.95,1.45),.025,IRON,"steel",6)
	rod(door*Vector3(-.95,base+.5,1.45),door*Vector3(1.45,base+.5,1.45),.018,IRON,"steel",6)


func green_shop(f: Transform3D) -> void:
	# Small glazed shop in the ground floor of no. 54. The sign is unreadable
	# in the panorama of May 2025 and stays blank.
	var green := Color("2f8a52")
	plane(pos(f,0.,.3,.05),9.2,2.9,Color("b5a68f"))
	part(f,Vector3(0.,-.5,.06),9.2,.86,.12,Color("5f2a2f"),"stone")
	part(f,Vector3(-.6,.36,.06),6.4,2.7,.1,green,"paint")
	for x: float in [-2.7,1.6]:window(pos(f,x,.85,.14),1.75,1.75,2,.0,Color("3b4440"),.23)
	var door := pos(f,-.55,0.,.1)
	flight(door,2.,1.1,3,.15,GRIT,true)
	doors(pos(door,0.,.45,.05),1.1,2.15,1,Color("d8d8d2"),.6,1.95)
	part(f,Vector3(-.6,3.08,.1),6.6,.62,.16,Color("7d2128"),"paint")
	part(f,Vector3(-1.4,3.16,.19),3.4,.4,.03,Color("c23a3c"),"enamel")


func basket_shop(f: Transform3D) -> void:
	# The inset single door, pale painted bay, small red bin and three
	# uneven steps are visible in the winter photo of Lukoshko.
	var light := Color("bdc39a")
	var green := Color("2c6248")
	var red := Color("923c32")
	plane(pos(f,0.,.397,.084),8.43,3.184,light)
	part(f,Vector3(0.,-.622,.079),8.41,1.023,.196,Color("858176"),"stone")
	for x in [-2.64,2.38]:
		var display := pos(f,x,1.37,.144)
		window(display,1.661,1.83,1,.0,Color("dbdacf"),.23)
		part(display,Vector3(0.,.218,.146),1.497,1.541,.027,Color("a48660"),"planks")
	var step := pos(f,0.,.0,.102)
	flight(step,2.39,.853,3,.149,GRIT,false)
	var at := pos(f,0.,.447,.146)
	part(at,Vector3.ZERO,1.319,2.216,.143,SLATE,"steel")
	pane(pos(at,0.,.078,.086),1.153,2.061,.12)
	for s: float in [-1.,1.]:
		part(at,Vector3(s*.621,0.,.141),.096,2.209,.106,COCOA,"post")
	for y in [.06,1.976]:
		part(at,Vector3(0.,y,.151),1.184,.114,.092,COCOA,"post")
	part(at,Vector3(.442,.734,.208),.055,.482,.084,ZINC,"steel")
	part(at,Vector3(-.337,1.346,.142),.224,.246,.017,CREAM)
	# The projecting sign has a shallow arch and a small wicker
	# basket in the first round opening. Each letter follows the curve.
	var panel := pos(f,0.,2.67,.229)
	for j in 13:
		var x := (j-6)*.247
		var cell := pos(panel,x,.196-.087*x*x,.011)
		cell.basis=cell.basis*Basis(B,-.166*x)
		part(cell,Vector3.ZERO,.302,.67,.193,green,"paint")
	for j in 7:
		var x := (j-3)*.417
		var glyph := pos(panel,x,.531-.087*x*x,.146)
		glyph.basis=glyph.basis*Basis(B,-.173*x)
		if j==3:
			var p := glyph.origin
			rod(p-glyph.basis.z*.041,p,.228,CREAM,"paint",18)
			ring(p,glyph.basis.z,.232,.021,COCOA,"paint",18,6)
			for i in 4:
				part(glyph,Vector3(0.,-.154+i*.032,.017),.16+i*.028,.026,.037,Color("966b3b"),"wood")
			arch(pos(glyph,0.,-.047,.036),.101,.167,.016,Color("976331"))
			for i in 4:
				var a := glyph*Vector3((i-1.5)*.064,.006+.037*(i%2),.019)
				rod(a,a+glyph.basis.z*.037,.043,red if i%2 else Color("7a933e"),"paint",8)
			continue
		var letter := "ЛУКОШКО".substr(j,1)
		var width_ := .348 if j!=4 else .454
		letters(letter,pos(glyph,.016,-.023,.0),width_,.444,red,.028)
		letters(letter,pos(glyph,.0,.0,.026),width_,.442,Color("e0d9bd"),.024)
	var awning := pos(f,.0,3.563,.854)
	awning.basis=awning.basis*Basis(R,.049)
	part(awning,Vector3(.0,.0,.0),4.217,.129,1.945,Color("d9d9cf"),"av_skin")
	part(awning,Vector3(0.,.026,.962),4.312,.122,.061,green,"enamel")
	var plaque := pos(f,-.946,2.117,.171)
	part(plaque,Vector3.ZERO,.377,.468,.029,Color("287555"),"enamel")
	for i in 4:part(plaque,Vector3(.0,.109+.082*i,.023),.268-.03*(i%3),.038,.017,WHITE)
	var bin := pos(f,-1.526,.0,1.367)
	part(bin,Vector3.ZERO,.364,.552,.364,red.darkened(.177),"metal")
	part(bin,U*.553,.361,.037,.365,SLATE,"metal")
	for s: float in [-1.,1.]:
		part(bin,Vector3(s*.211,-.186,0.),.041,.816,.067,ZINC,"steel")
	entry_light(f,.0,2.657,.344)


func grocery(f: Transform3D) -> void:
	var green := Color("2b7650")
	var red := Color("b93d31")
	var stall := pos(f,-4.388,.0,.059)
	part(stall,Vector3(0.,.051,.048),15.674,.877,.167,Color("857b71"),"stone")
	part(stall,Vector3(0.,.93,.066),15.673,2.716,.156,green,"cassette")
	part(stall,Vector3(0.,3.637,.091),15.756,.362,.207,Color("dad5ca"),"paint")
	letters("МАГАЗИН ПРОДУКТОВ",pos(stall,4.087,3.82,.198),5.967,.176,JADE,.029)
	var front := pos(f,-9.85,.0,.104)
	# The steps come down along the wall, towards the painted panel.
	var stairs_ := pos(front,-1.16,0.,.86,PI*.5)
	flight(stairs_,1.72,2.32,6,.157,GRIT,true)
	var sheet := Color("28714f")
	sheet.a=.54
	part(front,Vector3(0.,-.25,1.76),2.34,1.17,.05,sheet,"av_skin")
	for i in 5:part(front,Vector3(1.33+i*.328,-.25,1.76),.33,.25+.157*(5-i),.05,sheet,"av_skin")
	part(front,Vector3(-1.2,-.25,.87),.05,1.17,1.76,sheet,"av_skin")
	mesh_panel(pos(front,0.,.96,1.77),2.3,.9,Color("2b7a58"))
	mesh_panel(pos(front,-1.2,.96,.9,PI*.5),1.7,.9,Color("2b7a58"))
	t.rail(Town.v2(front*Vector3(-1.2,0.,.1)),Town.v2(front*Vector3(-1.2,0.,1.74)))
	# Whitewashed kerb round the flower bed in front of the shop.
	var bed := []
	for i in 9:
		var x := -4.6+i*1.05
		for z: float in [3.55,4.85]:
			var g := t.gy((f*Vector3(x,0.,z)).x,(f*Vector3(x,0.,z)).z)
			part(Transform3D(f.basis,g),-U*.2,1.04,.36,.14,Color("d9d8d1"),"stone")
		var c := f*Vector3(x+dice.randf_range(-.3,.3),0.,4.2+dice.randf_range(-.25,.25))
		bed.append(Transform3D(Basis(U,dice.randf()*TAU),t.gy(c.x,c.z)).scaled_local(Vector3(.6,dice.randf_range(.3,.5),.5)))
	t.many(t.hedge,bed,[],120.)
	doors(pos(front,0.,.94,.131),1.693,2.412,2,COPING,.351,2.11)
	var canopy_ := pos(front,0.,3.436,.889)
	part(canopy_,Vector3.ZERO,3.629,.198,1.996,green,"metal")
	part(canopy_,Vector3(0.,.166,.021),3.763,.331,2.061,red,"metal")
	letters("ПРОДУКТЫ",pos(canopy_,0.,.337,1.066),2.779,.236,CREAM,.021)
	entry_light(f,-9.85,3.371,.894)
	if t.restoring:return
	for i in 3:
		var sign_ := pos(f,-5.75+i*3.48,2.327,.241)
		var plate := sign_.origin
		rod(plate,plate+f.basis.z*.029,.914,Color("d4d7ba"),"paint",24)
		for j in 3:
			var c := [red,Color("72a257"),Color("c39148")][i] as Color
			var fruit := sign_*Vector3((j-1)*.321,(.17 if j==1 else -.121),.039+j*.022)
			rod(fruit,fruit+f.basis.z*.024,.308,c.lightened(.058*j),"paint",17)
			var sprig := fruit+U*.273+f.basis.z*.035
			rod(sprig,sprig+U*.136+f.basis.x*.107,.033,PINE,"paint",6,.013)
			if i==0:ring(fruit+f.basis.z*.027,f.basis.z,.201,.019,Color("de9662"),"paint",13,4)
		var dot := sign_*Vector3(.676,-.543,.137)
		rod(dot,dot+f.basis.z*.031,.318,red if i!=1 else JADE,"paint",16)
		for j in 2:
			part(sign_,Vector3(.676,-.488-.091*j,.178),.377-.061*j,.037,.027,WHITE)
		for j in 3:
			var star := pos(sign_,.72+.273*j,1.103-.122*j,.021).rotated_local(B,.735)
			part(star,Vector3(-.081,-.081,0.),.162,.159,.027,red)


func institution(f: Transform3D,w: float,side: int,primary: bool) -> void:
	match site:
		"G1a":nursery(f,w,side,primary)
		"G36":clinic(f,w,side)
		"C8":guest_house(f,w,side)


func nursery(f: Transform3D,w: float,side: int,primary: bool) -> void:
	var entry := side==0 and primary
	var long_wall := w>30.
	var n := 11 if long_wall else (3 if entry else 4)
	for i in n:
		var x := (w-1.14)*((i+.5)/n-.5)
		if edge_id==10 and i<2:continue
		if entry and i==1:continue
		for k in floors:
			var win := pos(f,x,base+k*storey+.686,.078)
			var broad := not long_wall and i in [1,2]
			t.blocks.room(win,2.16 if broad else 1.687,1.783,true)
	if edge_id==10 and not t.restoring:
		swimmer(pos(f,-w*.5+.765,base+.729,.066))
	if not entry:return
	flight(f,3.28,1.57,5,.159,GRIT,true)
	doors(pos(f,0.,.795,.09),2.119,2.603,2,CREAM,.468,2.189)
	var hood := pos(f,0.,3.59,.671)
	part(hood,Vector3.ZERO,4.43,.144,1.716,roof_color,"metal")
	letters("ДЕТСКИЙ САД № 7",pos(hood,0.,.28,.217),3.979,.294,JADE,.042)
	t.blocks.room(pos(f,0.,4.688,.066),2.12,1.741,true)


func swimmer(f: Transform3D) -> void:
	# Bent black strip on the brick corner. Its raised outline and the
	# repeating scallops cast separate shadows from the bare wall.
	var iron := Color("433f37")
	for j in 3:
		var water := PackedVector3Array()
		for i in 13:
			for k in 6:
				var a := PI*k/5.
				water.append(f*Vector3(.38*i+.19*(1.-cos(a)),.966*j-.112*sin(a),.019))
		pipe(water,.024,iron,"steel",5)
	for line in [
		[1.13,.31, .97,.65, 1.18,1., 1.55,1.19, 2.01,1.21, 2.65,1.11, 2.97,.78, 3.04,.47, 2.8,.22, 2.22,.11, 1.51,.15, 1.13,.31],
		[1.76,.71, 2.17,.54, 2.56,.64, 2.48,1.2, 2.31,1.62, 2.61,2.34, 3.02,2.54, 3.06,2.9],
		[2.17,1.76, 1.76,2.01, 1.72,2.61, 2.12,2.78, 2.68,2.77, 3.29,2.65, 3.46,2.34],
		[2.71,2.91, 2.54,3.36, 2.75,3.84, 3.18,4.03, 3.68,3.89, 3.89,3.62, 3.77,3.19, 3.57,3.01, 3.44,2.72, 3.02,2.84, 2.71,2.91],
		[2.36,3.84, 2.94,4.31, 3.64,4.22, 3.91,3.96, 3.46,4.01, 3.11,3.85, 2.36,3.84],
		[3.77,3.34, 3.94,3.06, 3.83,2.82, 4.08,2.58, 4.11,2.24],
		[.47,3.75, 1.29,4.22, 1.47,3.92, .533,3.41, .47,3.75],
		[.99,3.62, 2.76,.77, 1.18,3.74, 1.49,3.87, 2.74,3.43],
		[2.72,3.52, 1.63,3.48, 1.22,3.17, 1.52,2.83, 2.35,2.69],
		[3.29,1.96, 3.98,1.63, 4.54,1.74, 4.66,1.95, 4.22,2.31, 4.12,1.94, 3.92,2.28, 3.81,1.92]
	]:
		var pts := PackedVector3Array()
		for i in range(0,line.size(),2):
			pts.append(f*Vector3(line[i],line[i+1],.074))
		pipe(pts,.027,iron,"steel",6)
	for s: float in [-1.,1.]:
		ring(f*Vector3(3.022+s*.208,3.444,.089),f.basis.z,.161,.026,iron,"steel",10,5)


func clinic(f: Transform3D,w: float,side: int) -> void:
	if side==1:
		clinic_side(f,w)
		return
	var front := side==0
	var green := Color("80a556")
	var lettering := Color("226443")
	var n := 9 if side%2==0 else 5
	plane(pos(f,0.,base+.021,.042),w,2.807,green,"cassette")
	for i in n:
		var x := (w-.51)*((i+.5)/n-.5)
		var tint := Color("62966b") if i%2 else Color("81ad84")
		for y in [base+5.921,base+9.261]:
			plane(pos(f,x+.541,y,.039),.589,.981,tint,"cassette")
			if i%3==0:plane(pos(f,x-.07,y,.039),.591,.981,Color("c47955"),"cassette")
		for k in floors:
			if front and k==0 and i==0:continue
			t.blocks.room(pos(f,x,base+.763+k*storey,.116),1.788,1.814,true)
	if not front:return
	plane(pos(f,-12.2,base,.064),2.81,2.77,Color("cab855"),"cassette")
	var entry := pos(f,-12.2,0.,.131)
	flight(entry,3.244,2.27,2,.167,GRIT,false)
	doors(pos(entry,.0,.334,.0),1.135,2.163,1,CREAM,.67,2.02)
	part(entry,Vector3(.95,1.313,.079),.369,.443,.035,Color("d8c871"),"paint")
	var lip := pos(f,0.,3.111,.125)
	part(lip,Vector3.ZERO,w-.15,.719,.086,Color("d3cfc5"),"cassette")
	for y in [.016,.689]:
		part(lip,U*y,w-.113,.048,.212,Color("6b5b54"),"slate")
	inscription(pos(lip,-2.636,.353,.088),"ЗДОРОВЬЕ",6.39,.471,lettering)
	var crest := pos(lip,-7.87,.389,.132)
	for s: float in [-1.,1.]:
		var p := crest*Vector3(s*.104,.079,.0)
		rod(p,p+f.basis.z*.056,.158,Color("a83e3d"),"paint",13)
		var leaf := pos(crest,s*.357,-.09,.033).rotated_local(B,-s*.673)
		part(leaf,Vector3(-.25,-.041,0.),.50,.094,.069,lettering,"paint")
	part(crest,Vector3(-.139,-.143,.047),.261,.172,.028,Color("a83e3d"))
	part(crest,Vector3(0.,-.036,.09),.159,.046,.039,CHALK)
	part(crest,Vector3(0.,-.089,.09),.045,.158,.044,CHALK)
	var p := pos(entry,0.,3.012,1.31)
	part(p,Vector3.ZERO,3.862,1.076,2.851,Color("bfbfba"),"cassette")
	part(p,Vector3(0.,-.049,0.),3.946,.069,2.908,lettering,"metal")
	for s: float in [-1.,1.]:
		part(entry,Vector3(s*1.371,.324,2.292),.113,2.708,.116,lettering,"metal")
	inscription(pos(p,0.,.754,1.454),"Медицинский",3.468,.352,lettering)
	inscription(pos(p,0.,.314,1.454),"центр",1.56,.369,lettering)
	entry_light(entry,0.,2.931,1.43)
	for x in [-3.88,2.65]:t.blocks.add(4,pos(f,x,2.483,.34))


func guest_house(f: Transform3D,w: float,side: int) -> void:
	var n := 3 if side%2==0 else 6
	for i in n:
		var x := (w-.96)*((i+.5)/n-.5)
		for k in floors:
			if side==0 and k==0 and i==1:continue
			t.blocks.room(pos(f,x,base+k*storey+.748,.076),1.873,1.816,true)
			part(f,Vector3(x,base+k*storey+2.613,.076),2.163,.118,.185,CREAM,"stone")
	if side==0:
		flight(f,4.49,1.132,5,.161,GRIT,true)
		doors(pos(f,0.,.805,.091),1.78,2.321,2,COCOA,.69,2.004)
		for s: float in [-1.,1.]:
			part(f,Vector3(s*1.73,.805,1.197),.29,2.63,.32,BASE,"post")
		gable(pos(f,0.,3.492,.0),4.605,1.96,1.057,roof_color,CREAM)

func clinic_side(f: Transform3D,w: float) -> void:
	# Three storeys visible from the sanatorium drive. Two separate stair
	# flights and flush landings stay walkable from ground to upper door.
	var whitewash := Color("dad9ce")
	plane(pos(f,0.,base,.031),w,height-base-.14,whitewash,"plaster")
	for k in 3:
		t.blocks.room(pos(f,5.51,base+k*storey+.791,.117),1.413,1.617,true)
		if k==0:
			t.blocks.room(pos(f,-5.81,base+.791,.116),1.34,1.56)
		else:
			var dir := -1. if k==1 else 1.
			doors(pos(f,dir*3.59,base+k*storey,.116),1.067,2.218,1,CREAM,.617,2.031)
	var shade := Color("774e4a")
	for i in 2:
		var dir := -1. if i==0 else 1.
		var z := 2.179 if i==0 else .831
		var y := 0. if i==0 else base+storey
		var rise := (base+storey if i==0 else storey)
		var upper := y+rise
		var n := 21 if i==0 else 19
		var start := -dir*2.761
		var end := dir*2.761
		var deck := pos(f,dir*3.591,upper,1.564)
		part(deck,-U*.109,1.686,.118,2.731,shade,"steel")
		t.add_deck(deck,1.692,2.735,deck.origin.y,true)
		for j in n:
			var x := lerpf(start,end,(j+.5)/n)
			var level := y+rise*(j+1)/n
			var plate := pos(f,x,level,z)
			part(plate,-U*.061,5.522/n+.017,.066,1.213,shade,"steel")
			t.add_deck(plate,5.522/n+.03,1.226,plate.origin.y,true)
		for s: float in [-1.,1.]:
			var a := f*Vector3(start,y,z+s*.584)
			var b := f*Vector3(end,upper,z+s*.584)
			rod(a-U*.078,b-U*.078,.081,shade,"steel",6)
			for high in [.586,1.09]:
				rod(a+U*high,b+U*high,.027,shade,"steel",7)
			for j in 17:
				var p := a.lerp(b,j/16.)
				rod(p,p+U*1.092,.018,shade,"steel",6)
				if j:
					var prev := a.lerp(b,(j-1)/16.)
					t.rail(Town.v2(prev),Town.v2(p),prev.y-.383,p.y+.435)
		for row in [[Vector2(4.391,.177),Vector2(4.391,2.869)],[Vector2(4.391,2.869),Vector2(2.789,2.869)]]:
			var a := f*Vector3(row[0].x*dir,upper,row[0].y)
			var b := f*Vector3(row[1].x*dir,upper,row[1].y)
			t.rail(Town.v2(a),Town.v2(b),a.y-.429,a.y+.421)
			for j in 6:
				var p := a.lerp(b,j/5.)
				rod(p,p+U*1.082,.021,shade,"steel",6)
			for high in [.609,1.082]:
				rod(a+U*high,b+U*high,.028,shade,"steel",7)
		var support := f*Vector3(dir*4.292,-1.619,2.821)
		var top := f*Vector3(dir*4.292,upper,2.821)
		rod(support,top,.085,shade,"steel",8)
		obstacle(support,.094)
	var top := pos(f,3.519,base+2.*storey+2.517,1.358).rotated_local(R,.054)
	part(top,Vector3.ZERO,2.379,.097,3.12,Color("84504b"),"metal")



func red_roof(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	# Zavarykina 9. Two staircases in the red-roofed brick house behind
	# the two-storey corner block. Both roofs are visible from above.
	part(f,Vector3(.0,base-.027,.019),w+.067,.337,.116,Color("c77e55"),"brickw")
	part(f,Vector3(.0,height-.641,.032),w+.112,.187,.178,Color("b07653"),"brickw")
	if not stairs.is_empty():
		stair_bays(f,w,stairs)
	elif side==0:
		banded(f,w,"WDLLDWLDW",true)
		var at := pos(f,w*.432,3.126,.165)
		part(at,Vector3.ZERO,.738,.422,.079,Color("2c5077"),"enamel")
		letters("ЗАВАРЫКИНА",pos(at,0.,.327,.053),.633,.079,WHITE,.009)
		letters("9",pos(at,.0,.161,.056),.162,.184,WHITE,.009)
	else:
		ends(f,w,2)
	service(f,w,maxi(2,roundi(w/5.23)))


func insulated_corner(f: Transform3D,w: float,stairs: Array) -> void:
	# The address preview for 9 is taken from the side of Zavarykina.
	# Its closest orange facade is the projecting return of the blue roof.
	var sea := Color("327370")
	var orange := Color("e0702f") if edge_id==0 else Color("d77649")
	var count := maxi(1,roundi(w/3.667))
	if edge_id==7:count=4
	plane(pos(f,0.,base,.016),w,storey-.1 if edge_id==0 else 1.355,orange)
	for s: float in [-1.,1.]:
		plane(pos(f,w*.441*s,base,.032),w*.118,height-base-.224,sea if s<0. else orange)
	plane(pos(f,0.,base,.021),w*(.137 if w>20. else .273),height-base-.361,orange)
	if edge_id in [0,1,7]:
		part(f,Vector3(.0,height-.401,.029),w+.11,.293,.154,Color("689a8c"))
	if edge_id==0:
		# Bay towards Zavarykina between two teal strips.
		for s: float in [-1.,1.]:plane(pos(f,-2.2+s*2.,base,.034),.75,storey-.3,sea.lightened(.1))
		facet_bay(f,-2.2,Color("e0702f"),Color("27858a"))
	for v in stairs:
		var x := float(v)
		stair(pos(f,x,0.,.069))
		t.blocks.room(pos(f,x,base+storey+.113,.136),1.37,1.641)
	for j in count:
		var x := (w-.684)*((j+.5)/count-.5)
		var vacant := true
		for v in stairs:
			if absf(x-v)<1.956:vacant=false
		if not vacant:continue
		if j%4==2 and edge_id in [0,1]:
			plane(pos(f,x,base,.027),w/count+.618,storey-.042,orange)
		for k in 2:
			if k==1 and ((edge_id==7 and j==2) or (edge_id==1 and j%5==1)):
				loggia(pos(f,x,base+storey,.037),minf(w/count-.051,3.431),sea,.78,0)
			else:
				if edge_id==0 and absf(x+2.2)<2.4:continue
				t.blocks.room(pos(f,x,base+storey*k+.747,.11),1.397 if j%3 else 1.852,1.522)
