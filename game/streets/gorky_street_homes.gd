extends "res://game/streets/avenues_base.gd"
## Individual private houses along Gorkogo and Chkalova. Dimensions,
## ground levels and perimeter positions are baked by photo_gorky_street.
## Exterior timber, pressed metal and masonry use physical texture scale.

# Wall finish, cladding colour, frame, trim, stone base, roof shape,
# height to ridge above the eaves and front apertures from left to right.
# h = hipped, x = ridge parallel to street, z = gable towards street.
const HOUSES := {
	"G2": ["brickw","c69267","443b35","694c3b","796252","h",2.63,"DD"],
	"G4": ["brickw","e5dbbf","e4e0cf","904735","807567","x",3.5,"DDW"],
	"G2a":["brickw","ded6c6","cfd7d3","437682","797873","x",2.05,"DD"],
	"G6": ["wood","a96d37","4c3b2b","77462a","745c4f","x",3.4,"WW"],
	"G8": ["brickw","d6bb84","dedbd0","c8a378","726556","x",3.3,"DDW"],
	"G10":["plaster","e2d9be","967248","c1a073","746a61","x",3.85,"DW"],
	"G12":["av_skin","dc9e89","d3c6b0","4d899e","85685b","x",3.65,"WD"],
	"G12a":["plaster","cfc5b2","b8c5c7","7d8582","8f8579","x",1.82,"DD"],
	"G14":["brickw","cdc7b7","cac9b2","7a8175","796755","x",2.68,"WD"],
	"G16":["brickw","d29562","efe6d9","d0b188","917468","z",3.07,"DD"],
	"G18":["av_skin","e4e0d1","e2e2da","bcc6bc","8e8779","x",3.01,"DDD"],
	"G20":["av_skin","c39057","6b5843","7c5140","746457","x",3.7,"DW"],
	"G22":["brickw","e2c99a","e3e3da","36678a","937967","x",3.6,"DD"],
	"G24":["wood","876042","c7a86f","477f86","655651","x",4.7,"WW"],
	"C1":["brickw","d6b187","d1d1bf","8e4436","967365","h",2.29,"DDD"],
	"C2":["av_skin","bac8cc","dbded9","456d9e","6d6f70","x",3.14,"DWD"],
	"C3":["plaster","ded9c8","d0cfc4","7c857d","76736d","x",2.52,"WD"],
	"C5":["brickw","d1c5ae","e2e1d7","8a7161","79685b","z",2.9,"DDD"],
	"C7":["brickw","dfac79","d4cfbe","a35542","68564f","h",2.69,"DDW"],
	"C9":["wood","92684d","c4beb0","79725c","625348","x",2.42,"DD"],
	"C11":["brickw","cdc8bb","d3d9d5","405d6a","786b5d","h",2.82,"DWD"],
	"C13":["av_skin","debe93","d4d0c6","829391","82665b","x",2.29,"DD"],
	"C15":["brickw","c4b9a2","e1dfd4","89675b","7f7567","h",2.57,"DWD"],
	"C17":["av_skin","d1b092","d4c9bf","856e5e","635650","x",2.66,"WDD"],
	"C21":["plaster","d6b699","ece8df","89645a","8c7064","z",2.38,"DD"],
	"C23":["brickw","cfab81","dce4dd","855746","805e50","h",2.77,"DWD"],
	"C10":["brickw","dcbda0","d9d3c8","805949","795748","x",2.48,"DDD"],
	"C14":["brickw","dca777","e5dfdb","963e38","705344","h",2.79,"DDW"],
	"North":["brickw","c9b297","d6d3c8","79555b","695449","h",2.33,"DWD"],
	"Pond1":["brickw","d7b688","e5e2d7","28588d","71665f","x",2.79,"DWD"],
	"Pond2":["plaster","e0d6bf","d6cdbd","837068","78695e","x",2.61,"DD"],
	"Pond3":["brickw","d7bc9a","e5e1d5","795459","7b5b54","h",2.24,"DDD"],
	"Pond4":["brickw","c8926c","eae0cb","8e3d3b","795349","z",2.74,"DDWD"],
	"Yard":["av_skin","dfd8c6","d1d1c5","777f85","857b75","x",2.38,"WDW"],
}
const VINTAGE := ["G10","G12","G14","G20","G24","C9"]
const SHUTTERS := ["G12","G24","C9"]
var joinery: Color
var trim: Color


func assemble(data: Dictionary) -> void:
	site = data.tag
	var rec: Array = HOUSES[site]
	dice.seed = hash(site)+3811
	var r: Array = data.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],data.y,r[1]))
	var w := float(r[2])
	var d := float(r[3])
	floors = data.lv
	finish = rec[0]
	wall_color = Color(rec[1])
	joinery = Color(rec[2])
	trim = Color(rec[3])
	plinth = Color(rec[4])
	roof_color = Color(data.roof)
	base = .57 if site in VINTAGE else .68
	if site in ["G2","G16","G4"]:base=.84
	storey = 2.92 if floors==2 else (2.66 if site in VINTAGE else 2.88)
	height = base+storey*floors+.09
	rect(f,w,d)
	if not t.restoring:
		part(f,Vector3(0.,-2.37,0.),w+.056,base+2.37,d+.056,plinth,"stone")
		part(f,U*(base-.169),w+.116,.136,d+.116,plinth.lightened(.08),"stone")
		part(f,U*(base-.034),w+.181,.039,d+.181,ZINC,"slate")
		part(f,U*base,w,height-base,d,wall_color,finish)
		part(f,U*(height-.123),w+.196,.117,d+.196,trim,"post")
		roof(pos(f,0.,height,0.),w,d,rec[5],rec[6])
		chimney(f,w,d,rec[5],rec[6])

	for i in 4:
		var width := w if i%2==0 else d
		var distance := d if i%2==0 else w
		var face := pos(f.rotated_local(U,i*PI*.5),0.,0.,distance*.5)
		wall(face,width,i,rec[7])
	special(f,w,d)


func wall(f: Transform3D,w: float,side: int,front: String) -> void:
	var main := side==0
	var door := side==2
	if door:back_door(f,w)
	openings(f,w,side,front)
	if t.restoring:return
	if finish=="wood":
		# Rounded crowns and visible, interleaved timber ends at the corners.
		var count := roundi((height-base)/.199)
		var dy := (height-base)/count
		for i in count:
			var r := dy*.574
			var x := w*.5+(.127 if (i+side)%2==0 else .051)
			var p := f*Vector3(0.,base+dy*(i+.48),-.027)
			rod(p-f.basis.x*x,p+f.basis.x*x,r,wall_color.darkened(dice.randf_range(.0,.071)),"post",9)
	elif finish=="av_skin":
		part(f,Vector3(-w*.5+.039,base,.027),.115,height-base,.117,trim,"post")
		part(f,Vector3(w*.5-.036,base,.025),.113,height-base,.117,trim,"post")
	if site=="G2":
		for s: float in [-1.,1.]:
			for j in 9:
				part(f,Vector3(s*(w*.5-.64),base+.14+j*.413,.029),1.31,.173,.089,trim,"brickw")
		part(f,Vector3(0.,height-.47,.04),w+.14,.175,.098,trim,"brickw")
		part(f,Vector3(0.,height-.265,.05),w+.16,.087,.134,plinth,"brickw")
	elif site=="G4":
		for y in [height-.62,height-.44,height-.22]:
			part(f,Vector3(0.,y,.025),w+.044,.103,.057,trim,"brickw")
		var n := maxi(2,roundi(w/.59))
		for j in n:
			part(f,Vector3(w*((j+.5)/n-.5),height-.585,.026),.188,.31,.06,trim,"brickw")
	elif site=="G22" and side in [0,1]:
		var red := Color("ae6952")
		for i in 4:
			var x := (i%2*2-1)*.233
			var y := (i/2*2-1)*.16
			part(f,Vector3(w*.402+x,base+1.24+y,.016),.43,.284,.042,red,"brick")
	if main or side==2:gutters(f,w)


func openings(f: Transform3D,w: float,side: int,front: String) -> void:
	var main := side==0
	var temp := front if main else ("DDD" if side==2 else "DD")
	for j in floors:
		for i in temp.length():
			var x := w*((i+.5)/temp.length()-.5)
			if side==2 and j==0 and i==1:continue
			if side==3 and i==0 and floors==1 and site in ["G14","G18","G20"]:continue
			if site=="G2" and side==1 and i==1:continue
			if site=="G18" and main and i==0:continue
			if site=="G22" and main and i==1:x-=.467
			var wide := temp.substr(i,1)=="W"
			var vw := 2.09 if wide else 1.24
			var h := 1.394 if site in VINTAGE else (1.58 if floors==2 else 1.47)
			var y := base+j*storey+(.726 if site in VINTAGE else .799)
			var p := pos(f,x,y,.113 if finish=="wood" else .053)
			if main or (site in ["G2","G4","G6","G24","C1","C2"] and side!=2):
				if not t.restoring:casement(p,vw,h,wide,main and site in SHUTTERS)
			else:t.blocks.room(p,vw,h)
			if j==0 and side%2==0:
				part(f,Vector3(x,.184,.054),.476,.169,.029,IRON,"steel")
				for k in 3:part(f,Vector3(x,.202+k*.051,.074),.46,.017,.041,ZINC,"enamel")


func casement(f: Transform3D,w: float,h: float,wide: bool,shutters: bool) -> void:
	# Two layers of painted wood, a deep sill, real muntins and inset glass.
	var dark := trim.darkened(.297)
	var painted := trim if site in SHUTTERS else joinery
	var broad := .144 if site in VINTAGE else .098
	part(f,Vector3(0.,-.077,-.013),w+.19,h+.154,.097,dark,"post")
	var a := f*Vector3(-w*.5,.014,.049)
	var b := a+f.basis.x*w
	var c := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf(),.31)
	t.quad("rooms",a,b,b+U*(h-.012),a+U*(h-.012),c,Rect2(0,0,1,1))
	var lip := .12 if site in VINTAGE else .091
	var material := "post" if site in VINTAGE else "paint"
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w*.5+.039),-.048,lip),broad,h+.148,.121,painted,material)
		part(f,Vector3(s*(w*.5-.026),.017,lip+.041),.045,h-.028,.048,joinery,material)
		if shutters:
			var wing := .457 if wide else .398
			var p := pos(f,s*(w*.5+wing*.5+.128),-.02,.135)
			p = p.rotated_local(U,-s*.162)
			part(p,Vector3.ZERO,wing,h+.079,.068,trim,"post")
			for j in 3:
				part(p,Vector3(0.,.062+j*(h-.12)*.5,.04),wing+.037,.076,.057,trim.lightened(.086),"planks")
			for y in [.152,h-.201]:
				part(p,Vector3(-s*wing*.337,y,.079),.174,.039,.037,IRON,"steel")
	for y in [.016,h-.052]:
		part(f,Vector3(0.,y,lip),w,.068,.123,joinery,material)
	var n := 3 if wide else 2
	for i in range(1,n):
		part(f,Vector3((float(i)/n-.5)*w,.038,lip),.069,h-.066,.071,joinery,material)
	if site in VINTAGE or site=="G6":
		for y in ([h*.44,h*.737] if wide else [h*.73]):
			part(f,Vector3(0.,y,lip),w,.042,.054,joinery,material)
	part(f,Vector3(0.,-.128,.117),w+.33,.081,.269,painted,"post")
	part(f,Vector3(0.,-.055,.158),w+.376,.031,.369,DRAIN,"slate")
	part(f,Vector3(0.,h+.017,.102),w+.36,.117,.177,painted,material)
	if shutters:
		part(f,Vector3(0.,h+.121,.139),w+.489,.049,.229,trim.lightened(.192),"post")
		for j in 5:
			var medallion := pos(f,(j-2)*w*.193,h+.069,.199).rotated_local(B,PI*.25)
			part(medallion,Vector3(-.018,-.018,0.),.081,.081,.034,joinery,"planks")


func back_door(f: Transform3D,w: float) -> void:
	var tint := trim.darkened(.14)
	var step := pos(f,0.,.0,.085)
	var n := maxi(3,roundi(base/.156))
	flight(step,1.66,.66,n,base/n,GRIT,false)
	if t.restoring:return
	part(f,Vector3(0.,base,.079),1.124,2.139,.17,IRON,"post")
	part(f,Vector3(0.,base+.031,.177),1.042,2.06,.091,tint,"post")
	for y in [base+.169,base+1.013]:
		part(f,Vector3(0.,y,.226),.806,.694,.036,tint.lightened(.087),"post")
	part(f,Vector3(.34,base+.965,.283),.14,.049,.119,ALU,"steel")
	var shelter := pos(f,0.,base+2.536,.142).rotated_local(R,.197)
	part(shelter,Vector3(0.,0.,.659),minf(w*.41,2.21),.106,1.544,roof_color,"metal")
	for s: float in [-1.,1.]:
		rod(f*Vector3(s*.808,base+1.74,.117),f*Vector3(s*.808,base+2.29,1.203),.049,trim,"steel",7)


func gutters(f: Transform3D,w: float) -> void:
	var c := trim.darkened(.055)
	if site in VINTAGE:c=Color("87837a")
	var z := .487
	rod(f*Vector3(-w*.5-.362,height-.024,z),f*Vector3(w*.5+.362,height-.046,z),.074,c,"slate",8)
	var x := w*.5-.218
	var d := .171 if finish=="wood" else .124
	pipe([f*Vector3(x,height-.063,z),f*Vector3(x,height-.223,z),f*Vector3(x,height-.521,d),
		f*Vector3(x,.418,d),f*Vector3(x,.231,d+.192)],.063,c,"enamel",9)
	for y in [.675,height-1.21]:
		rod(f*Vector3(x,y,d),f*Vector3(x,y+.073,d),.079,DRAIN,"steel",8)

func roof(f: Transform3D,width: float,depth: float,kind: String,rise: float) -> void:
	var turn := kind=="z"
	var roof_frame := f.rotated_local(U,PI*.5) if turn else f
	var w := .5*(depth if turn else width)
	var d := .5*(width if turn else depth)
	var hip := kind=="h"
	var ridge := maxf(.74,w-minf(d*.83,w*.821)) if hip else w+.393
	var sheet := "slate" if site in VINTAGE and site!="G24" else "metal"
	var tile := roof_color
	if site in ["C2","Pond1","G4","G6","G8","G22","G24"]:
		sheet="av_skin"
		tile.a=.81
	var fascia := trim if site in ["G2","G6","G16","G20"] else Color("cdcbbf")
	var overhang := .498 if site!="G2" else .669
	var top := rise
	var edge := -.082
	var slope := Vector2(d+overhang,top-edge).length()

	for side in 2:
		var g := roof_frame.rotated_local(U,side*PI)
		var a := g*Vector3(-w-overhang,edge,d+overhang)
		var b := g*Vector3(w+overhang,edge,d+overhang)
		var c := g*Vector3(ridge,top,0.)
		var e := g*Vector3(-ridge,top,0.)
		t.quad(sheet,a,b,c,e,tile,Rect2(0.,0.,(w+overhang)*2.,slope))
		t.quad("planks",b-U*.078,a-U*.078,e-U*.078,c-U*.078,fascia.darkened(.41),Rect2(0,0,(w+overhang)*2.,slope))
		part(g,Vector3(0.,edge-.127,d+overhang-.032),2.*(w+overhang),.162,.109,fascia,"post")
		part(g,Vector3(0.,edge-.143,d+.179),2.*w+.78,.068,.646,fascia.darkened(.18),"planks")
		if hip:
			var far_corner := g*Vector3(w+overhang,edge,-d-overhang)
			t.quad(sheet,b,far_corner,c,c,tile,Rect2(0.,0.,2.*d,slope))
			rod(b,c,.084,roof_color.darkened(.079),"metal",7)
			rod(far_corner,c,.084,roof_color.darkened(.079),"metal",7)
			part(g,Vector3(w+overhang-.023,edge-.129,0.),.084,.154,2.*d+2.*overhang,fascia,"post")
		else:
			var end := pos(g,w-.002,0.,0.,PI*.5)
			var gable_color := wall_color
			var mat := finish
			if site in ["G4","G22","G24","G18","C2"]:
				gable_color = Color("e2e0d1")
				mat = "av_skin"
			elif site in ["G6","G12","G14","G20","G10"]:
				gable_color = trim
				mat = "planks"
			if site=="G16":
				gable_color = Color("cd9568")
				mat = "brickw"
			var skew := end*Vector3(0.,top,.01)
			t.quad(mat,end*Vector3(-d-.22,-.021,.01),end*Vector3(d+.22,-.021,.01),
				   skew,skew,gable_color,Rect2(0.,0.,d*2.,top))
			part(end,Vector3(0.,-.02,.046),2.*d+.26,.12,.143,fascia,"post")
			for s: float in [-1.,1.]:
				var rake := pos(end,s*(d+overhang)*.5,(edge+top)*.5,.406)
				rake=rake.rotated_local(B,-s*atan2(top-edge,d+overhang))
				part(rake,Vector3(0.,-.185,0.),slope+.067,.209,.132,fascia,"post")
				part(rake,Vector3(0.,-.049,.039),slope+.083,.101,.136,roof_color,"metal")
			if rise>2.12:
				attic(pos(end,0.,.397,.033),side)

	rod(roof_frame*Vector3(-ridge-.07,top,.0),roof_frame*Vector3(ridge+.07,top,.0),
		.113,tile.lightened(.061),sheet,9)


func attic(f: Transform3D,side: int) -> void:
	if site in ["G16","G14","G4","G20","C13"]:
		part(f,Vector3.ZERO,.628,.772,.069,trim.darkened(.377),"post")
		for i in 6:
			part(f,Vector3(0.,.04+.117*i,.05),.586,.097,.083,trim,"post")
		for s: float in [-1.,1.]:
			part(f,Vector3(s*.341,0.,.047),.065,.824,.119,CREAM,"post")
		part(f,Vector3(0.,.772,.034),.736,.066,.132,CREAM,"post")
		if site=="G16" and side==1:
			var p := f*Vector3(-1.697,.365,.061)
			rod(p,p+f.basis.z*.107,.283,WHITE,"enamel",18)
			rod(p+f.basis.z*.11,p+f.basis.z*.162,.122,ASH,"steel",14)
		return
	var wide := site in ["G22","G24","C2","G18"]
	window(f,1.02 if wide else .709,.971,2 if wide else 1,.663,joinery,.25)


func chimney(f: Transform3D,w: float,d: float,kind: String,rise: float) -> void:
	if site in ["G16","C23","G14","C13","G2a"]:return
	var tall := site in ["G6","G2","G18"]
	var x := -.184*w if kind!="z" else .152
	var z := d*.095 if kind!="z" else d*.176
	if site=="G2":x=.29*w
	var wall_h := height+rise+.346+(.612 if tall else 0.)
	var a := pos(f,x,height-.17,z)
	var width := .511 if tall else .427
	var brick := Color("2f559c") if site=="G22" else Color("754335") if site!="G18" else MARBLE
	part(a,Vector3.ZERO,width,wall_h-height+.17,width*.826,brick,"brick")
	var cap_ := pos(f,x,wall_h,z)
	part(cap_,Vector3.ZERO,width+.133,.143,width*.826+.137,brick.darkened(.163),"brick")
	part(cap_,U*.144,width+.145,.063,width*.826+.155,IRON,"metal")
	rod(cap_.origin+U*.197,cap_.origin+U*.458,.139,SLATE,"slate",10)
	if site in ["G2","G20","G24"]:
		var second := pos(f,-x,height+.21,-.37)
		part(second,Vector3.ZERO,.44,rise+.163,.442,ASH,"brickw")
		part(second,U*(rise+.163),.563,.069,.551,SLATE,"slate")


func special(f: Transform3D,w: float,d: float) -> void:
	# Entrance canopies on the lane, a six-light veranda and side lean-tos.
	var side := 1. if site in ["G4","G22"] else -1.
	if site in ["G18","G22","G12","G6","G4"]:
		var width := 2.26 if site!="G6" else 2.81
		var porch := pos(f,side*(w*.5+width*.5-.05),0.,-.416)
		var span := 4.12 if site=="G18" else d*.723
		if site not in ["G6","G4"]:
			rect(porch,width,span)
			if not t.restoring:
				part(porch,Vector3(0.,-1.42,0.),width,1.42+base,span,plinth,"stone")
				part(porch,U*base,width,2.38,span,wall_color,finish)
				var frame := pos(porch,0.,base+.562,span*.5+.039)
				if site=="G18":
					window(frame,1.988,1.47,3,1.024,CREAM,.45)
					for i in 2:
						var edge := pos(porch,side*width*.5,base+.562,(i-.5)*span*.5,side*PI*.5)
						window(edge,1.864,1.47,3,1.024,CREAM,.45)
				else:
					window(frame,1.24,1.295,2,.847,joinery,.25)
		elif not t.restoring:
			for m: float in [-1.,1.]:
				part(porch,Vector3(side*(width*.5-.064),-.462,m*(span*.5-.108)),
					 .117,base+2.697,.117,trim,"post")
		var roof_ := pos(porch,0.,base+2.627,0.).rotated_local(B,-side*.191)
		part(roof_,Vector3.ZERO,width+.363,.106,span+.546,
			Color("267c78") if site=="G18" else roof_color,"metal")
	if t.restoring:return
	if site=="G2":
		# Hipped brick house at the turn. The little roof light projects
		# above the eave rather than being painted onto the roof plane.
		var dormer := pos(f,-w*.048,height+.537,d*.329)
		part(dormer,Vector3(0.,0.,-.976),2.02,.739,2.07,COFFEE,"post")
		gable(pos(dormer,0.,.694,-1.69),2.31,1.991,.857,roof_color,COCOA)
		window(pos(dormer,0.,.081,.072),1.042,.554,2,0.,IRON)
		for s: float in [-1.,1.]:
			for x in [-.25,.25]:
				var ledge := pos(f,x*w,base+storey+.644,s*d*.5)
				part(ledge,Vector3.ZERO,1.755,.13,.442,trim,"brickw")
	elif site=="G24":
		var end := pos(f,w*.5,base+.51,0.,PI*.5)
		for i in 4:
			var bar := pos(end,(i-1.5)*1.557,.038,.153).rotated_local(B,.119 if i%2 else -.119)
			part(bar,Vector3.ZERO,.259,1.97,.081,Color("882f2e"),"post")
			part(bar,Vector3(.0,.194,.054),.057,1.533,.036,trim.lightened(.133),"post")
	elif site=="G14":
		var brace := pos(f,.097,height-.19,d*.47)
		for s: float in [-1.,1.]:
			rod(brace*Vector3(s*2.7,.0,.0),brace*Vector3(s*2.7,1.1,1.1),.033,ZINC,"steel")
		for i in 5:
			var z := .237*i
			rod(brace*Vector3(-2.7,z,z),brace*Vector3(2.7,z,z),.024,ZINC,"steel")


func shed(r: Array,placement: Transform3D) -> void:
	var w := float(r[2])
	var d := float(r[3])
	var c := Color(r[4])
	var shed_h := 2.35 if r[5] else 2.56
	rect(placement,w,d)
	if t.restoring:return
	var cladding := Color("a6a293").lerp(c,.264) if r.size()<7 else Color(r[6])
	part(placement,-U*1.41,w,shed_h+1.41,d,cladding,"planks" if r[5] else "brickw")
	if r[5]:
		var f := pos(placement,0.,shed_h,-.5*d-.244)
		gable(f,w+.411,d+.49,1.22,c,cladding)
	else:
		var roof_ := pos(placement,0.,shed_h+.081,0.).rotated_local(R,.045)
		part(roof_,Vector3.ZERO,w+.355,.114,d+.341,c,"metal")
	var frame := pos(placement,0.,-.16,.5*d+.061)
	var dw := minf(3.21,w-.47)
	for s: float in [-1.,1.]:
		var p := pos(frame,s*dw*.25,0.,.041)
		var paint := (c if r.size()<8 else Color(r[7])).darkened(.159 if s<0. else .114)
		paint.a=.56
		part(p,Vector3.ZERO,dw*.5-.019,2.319,.076,paint,"av_skin")
		for y in [.17,2.213]:
			part(p,U*y,dw*.5,.063,.17,IRON,"steel")
		part(p,Vector3(-s*(dw*.25-.076),1.1,.063),.05,.331,.093,ALU,"steel")
