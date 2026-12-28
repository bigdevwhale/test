extends "res://game/streets/avenues_base.gd"
## Healthcare, the college, independent shops and the supermarket.
## Every public door has a separate landing and pedestrian approach.

const CLINIC_GREEN := Color("255a4d")
const CARMINE := Color("ab3530")
const TAN := Color("bd9477")
const POWDER := Color("d7d2c4")
const ROSE := Color("b3907c")
const DEEP_BLUE := Color("345782")
const PALE_BLUE := Color("71808c")

# Surface, upper wall, socle, typical floor height, socle height, pitch
const FACADES := {
	"K3":["brickw","b0a18b","635d59",3.38,.68,false],
	"K3a":["brickw","ac9f87","716055",3.17,.348,true],
	"K6":["cassette","d5c3a5","925345",3.36,.897,true],
	"K13":["cassette","d9d4c3","504239",3.85,.472,false],
	"K14":["cassette","b3907c","6e4539",3.63,.379,true],
	"K14w":["plaster","d2bca9","734239",3.62,.468,true],
	"K16a":["plaster","ddd0aa","a5a08f",2.69,.62,true],
	"K21":["plaster","dbd9cb","86827b",3.59,.725,false],
	"K21b":["av_skin","969792","615d53",4.12,.547,true],
	"Z13a":["brickw","d7b18b","966047",3.273,.675,true],
	"Z5":["cassette","c8c8bd","65635c",3.82,.575,false],
}
var edge_id := -1


func design() -> void:
	var spec: Array=FACADES[site]
	edge_id=-1
	finish=spec[0]
	wall_color=Color(spec[1])
	plinth=Color(spec[2])
	storey=spec[3]
	base=spec[4]
	pitched=spec[5]


func cap() -> void:
	if site!="K16a" or t.restoring:
		super.cap()
		return
	# Tall pyramid over the shop and a gabled cover over the shuttered end (av_kp16).
	var r: Array = house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],float(house.y)+height,r[1]))
	var hz: float = r[3]*.5+.5
	var fascia := Color("e9e6dc")
	# Flat link over the doorway, then a gable turned to the street.
	part(f,Vector3(-2.6,-.06,0),6.4,.12,hz*2.,roof_color,"metal")
	var mid: float = -r[2]*.5+2.15
	var near: float = r[3]*.5+.72
	var tilt := atan2(1.75,2.65)
	for s: float in [-1.,1.]:
		var slope := f*Transform3D(Basis(Vector3.BACK,-s*tilt),Vector3(mid+s*1.33,.875,(near+.45-hz)*.5))
		part(slope,Vector3(0,.03,0),3.24,.07,near+.45+hz,roof_color,"metal")
		part(slope,Vector3(0,-.06,0),3.22,.09,near+.42+hz,fascia,"paint")
		part(slope,Vector3(0,-.15,(near+.4+hz)*.5),3.26,.26,.06,fascia,"enamel")
	var one := f*Vector3(mid-2.2,0,near-.01)
	var two := f*Vector3(mid+2.2,0,near-.01)
	var peak := f*Vector3(mid,1.5,near-.01)
	t.quad("plaster",one,two,peak,peak,wall_color,Rect2(0,0,4.4,1.5))
	var rear: Vector3 = -f.basis.z*(near+r[3]*.5-.02)
	t.quad("plaster",two+rear,one+rear,peak+rear,peak+rear,wall_color,Rect2(0,0,4.4,1.5))
	for v: Array in [[.1,r[2]*.5+.5,2.15,1.6]]:
		var a: float = v[0]
		var b: float = v[1]
		var rise: float = v[2]
		var ra: float = a+hz if v[3]>0. else a
		var rb: float = b-hz if v[3]>0. else b
		for s: float in [-1.,1.]:
			var p := f*Vector3(a if s>0. else b,0,s*hz)
			var q := f*Vector3(b if s>0. else a,0,s*hz)
			t.quad("metal",p,q,f*Vector3(rb if s>0. else ra,rise,0),f*Vector3(ra if s>0. else rb,rise,0),roof_color,Rect2(0,0,b-a,Vector2(hz,rise).length()))
			var x := b if s>0. else a
			var top := f*Vector3(rb if s>0. else ra,rise,0)
			t.quad("metal" if v[3]>0. else "paint",f*Vector3(x,0,s*hz),f*Vector3(x,0,-s*hz),top,top,roof_color if v[3]>0. else Color("e2d8b8"),Rect2(0,0,hz*2.,rise))
			rod(f*Vector3(x,0,s*hz),top,.06,roof_color.lightened(.1) if v[3]>0. else Color("e9e6dc"),"enamel",6)
			rod(f*Vector3(x,0,-s*hz),top,.06,roof_color.lightened(.1) if v[3]>0. else Color("e9e6dc"),"enamel",6)
		part(f,Vector3((a+b)*.5,-.09,0),b-a,.09,hz*2.,Color("e2ddcf"),"paint")


func elevation(f: Transform3D,w: float,side: int,_stairs: Array,primary: bool) -> void:
	edge_id+=1
	dice.seed=int(house.id)*109+edge_id
	masonry(f,w)
	var active := side==0 and primary
	match site:
		"K3":medical_block(f,w,side)
		"K3a","K14w":service_block(f,w,side)
		"K6":trading_house(f,w,side)
		"K13":sports(f,w,side)
		"K14":college(f,w,active)
		"K16a":small_store(f,w,side)
		"K21":polyclinic(f,w,active)
		"K21b":striped(f,w,side)
		"Z5":supermarket(f,w,side)
		"Z13a":preschool(f,w,side)
	if w>7.23 and site!="K16a":pipes(f,w,.325)


func office_window(f: Transform3D,x: float,k: int,wide := 1.736,tall := 1.84) -> void:
	t.blocks.room(pos(f,x,base+k*storey+.649,.089),wide,tall,true)
	part(f,Vector3(x,base+k*storey+.558,.137),wide+.272,.074,.248,ZINC,"enamel")


func service_block(f: Transform3D,w: float,side: int) -> void:
	if side==0:
		var n := maxi(2,roundi(w/4.01))
		for j in n:
			var x := ((j+.5)/n-.5)*(w-.672)
			if j==1:
				part(f,Vector3(x,.0,.072),1.874,2.573,.146,COCOA,"metal")
				part(f,Vector3(x,2.511,.492),2.231,.131,1.272,Color("9d5947"),"metal")
				part(f,Vector3(x,.842,.183),.089,.341,.074,ALU,"steel")
			else:office_window(f,x,0,1.653,1.429)
	elif side==1:
		part(f,Vector3(0.,-.092,.032),3.832,2.937,.137,Color("626d77"),"av_skin")
		part(f,Vector3(0.,.0,.113),.056,2.791,.064,IRON,"metal")
		for s: float in [-1.,1.]:part(f,Vector3(s*.138,.907,.161),.038,.328,.04,DRAIN,"steel")
	elif w>11.:
		for j in roundi(w/6.4):
			office_window(f,(j+.5)*w/roundi(w/6.4)-.5*w,0)


func medical_block(f: Transform3D,w: float,side: int) -> void:
	# Long raised brick spandrels between the upper rows of silver-grey
	# folded metal. The metal stops at the pale basement shop fascia.
	var steel := Color("798183")
	steel.a=.536
	var n := 16 if side%2==0 else 3
	var dx := (w-1.11)/n
	var front := side==0
	if front:
		plane(pos(f,0.,base,.014),w-.352,3.396,Color("bfb4a6"),"cassette")
	for j in n+1:
		var x := dx*(j-.5*n)
		var upper := base+storey if side%2==0 else base
		var thick := .974 if j in [0,n] else 1.061
		part(f,Vector3(x,upper,.101),thick,height-upper-.521,.252,steel,"av_skin")
		if j==n:continue
		x+=.5*dx
		for k in range(1,floors):
			if side%2 and j!=1:continue
			office_window(f,x,k,2.451,1.834)
		if front and (absf(x+7.4)<4.96 or absf(x-.57)<1.9 or absf(x-17.34)<2.57):continue
		if side%2 and j!=1:continue
		office_window(f,x,0,2.245,1.683)
		if j%4==1:t.blocks.add(4,pos(f,x+.817,base+2.42,.235))
	part(f,Vector3(0.,height-.566,.167),w+.634,.408,.479,Color("817766"),"brickw")
	part(f,Vector3(0.,height-.214,.247),w+.876,.104,.624,Color("544c47"),"metal")
	if not front:
		if side==2:
			for s: float in [-1.,1.]:
				var at := pos(f,s*12.46,0.,.191)
				part(at,Vector3.ZERO,2.263,2.884,.147,SLATE,"metal")
				canopy(pos(at,0.,2.783,0.),2.862,1.302,.277,steel)
		return

	var main := pos(f,-7.4,.0,.194)
	flight(main,8.52,2.555,5,.149,Color("7e776c"),false)
	doors(pos(main,.0,.745,.092),3.49,2.741,4,Color("654f42"),.266,2.22)
	for s: float in [-1.,1.]:
		part(main,Vector3(4.047*s,.726,2.136),.223,2.61,.268,POWDER,"stone")
		part(main,Vector3(4.047*s,.727,2.136),.357,.423,.433,Color("777672"),"stone")
		var rail := main*Vector3(3.964*s,.742,2.57)
		var toe := main*Vector3(3.964*s,.164,4.031)
		for y in [.257,.927]:rod(rail+U*y,toe+U*y,.032,IRON,"steel",7)
		rod(rail,rail+U*.947,.036,IRON,"steel")
		rod(toe,toe+U*.947,.036,IRON,"steel")
		t.rail(Town.v2(rail),Town.v2(toe))
	part(main,Vector3(.0,3.223,1.164),11.117,.967,2.983,Color("c7c2b9"),"av_skin")
	part(main,Vector3(.0,4.197,1.19),11.233,.074,3.099,SLATE,"metal")
	entry_light(main,.0,3.154,1.186)
	ramp(pos(main,-4.13,.0,1.561,-.5*PI),1.472,8.171,.745)
	# Two medical centre doorways under one continuous pale signboard.
	var fascia := pos(f,12.681,3.079,.229)
	part(fascia,Vector3.ZERO,28.763,1.023,.537,Color("b7b8b9"),"cassette")
	part(fascia,Vector3(0.,1.021,.067),28.911,.059,.663,ZINC,"metal")
	for x in [.57,17.34]:
		var entry := pos(f,x,.0,.159)
		flight(entry,2.463,1.184,4,.162,GRIT,true)
		doors(pos(entry,.0,.648,.087),1.612,2.378,2,Color("777878"),.173,2.151)
		part(entry,Vector3(.0,2.953,.774),2.603,1.308,1.791,Color("babec3"),"cassette")
		entry_light(entry,0.,2.888,.832)
		var plate := pos(entry,-1.249,1.598,.159)
		part(plate,Vector3.ZERO,.538,.57,.046,Color("6d3e42"),"enamel")
		for i in 4:part(plate,Vector3(0.,.108+.097*i,.033),.337,.026,.014,WHITE,"enamel")
	inscription(pos(f,6.42,3.548,.536),"МЕДИЦИНСКИЙ ЦЕНТР",7.959,.343,CLINIC_GREEN)
	inscription(pos(f,13.245,3.576,.544),"АЙБОЛИТ",4.968,.467,CARMINE)
	inscription(pos(f,22.731,3.801,.537),"АНАЛИЗЫ",3.612,.291,CLINIC_GREEN)
	inscription(pos(f,22.731,3.326,.537),"КОНСУЛЬТАЦИИ",5.737,.292,CLINIC_GREEN)
	var p := f*Vector3(17.34,3.62,1.87)
	rod(p-f.basis.z*.143,p,.567,WHITE,"enamel",20)
	ring(p,f.basis.z,.482,.061,CLINIC_GREEN,"paint",20,5)
	for dir in [0.,PI*.5]:
		var stem := f.basis.x*cos(dir)+U*sin(dir)
		rod(p+f.basis.z*.04-stem*.279,p+f.basis.z*.04+stem*.279,.076,CLINIC_GREEN,"enamel",8)



func trading_house(f: Transform3D,w: float,side: int) -> void:
	var fascia := Color("bd9173")
	var light := Color("d9c6a9")
	var bays := 8 if side%2==0 else 3
	var dx := (w-1.11)/bays
	for y in [base+.056,base+.741,base+1.929,base+storey+.478]:
		plane(pos(f,0.,y,.019),w,.45 if y<3. else .331,TAN,"cassette")
	for j in bays+1:
		var x := dx*(j-.5*bays)
		if side==0 and absf(x-3.69)<4.:
			continue
		part(f,Vector3(x,base,.043),.728,height-base-.23,.124,fascia,"cassette")
		if j==bays:continue
		x+=.5*dx
		for k in floors:
			if side==0 and absf(x-3.69)<4.1:continue
			if side==0 and k==0 and absf(x-15.3)<2.2:continue
			if k==0 and ((side==0 and absf(x+10.07)<2.78) or (side==3 and absf(x-2.57)<2.78)):continue
			window(pos(f,x,base+k*storey+.642,.124),2.341,1.975,3,1.477,Color("dedbd1"),.162)
		var grate := pos(f,x,.194,.053)
		part(grate,Vector3.ZERO,1.251,.47,.136,light,"stone")
		part(grate,Vector3(.0,.051,.097),1.103,.341,.049,IRON,"metal")
	part(f,Vector3(.0,height-.238,.17),w+.583,.169,.426,Color("938273"),"wood")
	if side==3 or side==0:
		var x := 2.57 if side==3 else -10.07
		var porch := pos(f,x,0.,.175)
		flight(porch,2.573,1.021,6,.152,Color("954b3b"))
		doors(pos(porch,.0,.912,.046),1.673,2.382,2,WHITE,.468,2.04)
		canopy(pos(porch,.0,3.217,.026),2.941,1.36,.423,Color("94534a"))
		entry_light(porch,.0,3.161,.452)
	if side!=0:return
	gallery_roof(f,w)
	var center := pos(f,3.69,.0,.0)
	var panel := pos(center,.0,base,.247)
	for s: float in [-1.,1.]:
		part(panel,Vector3(s*3.393,.0,.095),1.229,height-base+.411,.537,light,"cassette")
		part(panel,Vector3(s*2.824,.0,.18),.515,height-base+.097,.703,TAN,"cassette")
	part(panel,Vector3(.0,storey-.157,.158),5.712,3.245,.722,fascia,"cassette")
	part(panel,Vector3(.0,storey-.17,.541),5.046,.164,1.118,Color("87715a"),"stone")
	window(pos(panel,.0,storey+.129,.61),3.774,1.906,4,1.437,FRAME,.29)
	var balustrade := pos(panel,.0,storey+.02,1.081)
	for i in 23:
		var at := balustrade*Vector3((i-11)*.211,.0,.0)
		rod(at,at+U*.804,.021,Color("744c3c"),"steel",5)
	part(balustrade,Vector3(0.,.773,.0),4.772,.061,.083,COCOA,"steel")
	# The pictures show no central door: two narrow windows below the balcony.
	for s: float in [-1.,1.]:window(pos(panel,s*1.45,.62,.1),.98,2.02,1,1.45,Color("dedbd1"),.12)
	end_stair(pos(f,15.3,.0,.0))
	var plate := pos(center,.0,height-1.277,.492)
	part(plate,Vector3.ZERO,7.586,2.117,.414,Color("d9c6ae"),"cassette")
	part(plate,Vector3(.0,2.068,.0),5.152,.322,.389,Color("d9c6ae"),"cassette")
	part(plate,Vector3(.0,2.371,.0),5.246,.065,.464,Color("826956"),"metal")
	for s: float in [-1.,1.]:
		var edge := pos(plate,3.073*s,2.118,.0)
		edge.basis=edge.basis*Basis(B,-s*.241)
		part(edge,Vector3.ZERO,1.457,.162,.489,Color("aa8769"),"metal")
	var blue := Color("345470")
	inscription(pos(plate,.0,1.468,.237),"ТОРГОВАЯ",5.716,.653,blue)
	inscription(pos(plate,.0,.593,.237),"ГАЛЕРЕЯ",5.449,.647,blue)
	for j in 3:
		var board := pos(f,-14.91+j*5.582,3.564,.31)
		part(board,Vector3.ZERO,5.386,.781,.254,[COCOA,Color("a1944d"),CARMINE][j],"enamel")
		part(board,Vector3(.0,.789,.016),5.481,.088,.327,IRON,"metal")
		# The small directory is too distant to resolve shop names.
		for k in 6:
			part(board,Vector3(-1.996+k*.795,.179,.137),.49,.129,.034,Color("d4c199"),"enamel")


# East end of the gallery: a landing under a clear canopy, steps down along
# the wall towards the middle, solid red side.
func end_stair(f: Transform3D) -> void:
	var red := Color("8e3a32")
	doors(pos(f,.25,.912,.06),1.25,2.3,1,WHITE,.4,2.)
	part(f,Vector3(.25,-.5,.8),2.5,1.41,1.6,red,"brickw")
	t.add_deck(pos(f,.25,.0,.8),2.5,1.6,f.origin.y+.912)
	for i in 6:
		var y := .912-.152*(i+1)
		var at := pos(f,-1.15-.3*i,.0,.8)
		part(at,Vector3(.0,-.5,.0),.3,.5+y,1.6,red,"brickw")
		t.add_deck(at,.3,1.6,f.origin.y+y)
	var a := f*Vector3(1.5,.912,1.56)
	var b := f*Vector3(-1.,.912,1.56)
	var c := f*Vector3(-2.85,.0,1.56)
	for y: float in [.45,.92]:pipe([a+U*y,b+U*y,c+U*y],.024,IRON,"steel",6)
	for p: Vector3 in [a,a.lerp(b,.5),b,b.lerp(c,.5),c]:rod(p-U*.05,p+U*.92,.022,IRON,"steel",6)
	t.rail(Town.v2(a),Town.v2(c))
	t.rail(Town.v2(a),Town.v2(f*Vector3(1.5,.0,.0)))
	canopy(pos(f,.25,3.25,.03),2.6,1.45,.42,Color("a89b88"))


# Steep dormers and square flues above the eave, a parapet tower at the end.
func gallery_roof(f: Transform3D,w: float) -> void:
	var skin := Color("d9c6a9")
	for x: float in [-13.8,-6.4,10.9]:
		gable(pos(f,x,height-.02,-1.15),2.2,1.1,1.45,roof_color,WHITE)
		window(pos(f,x,height+.16,.0),.55,.62,1,.0,WHITE,.05)
	for x: float in [-10.2,-2.6,8.1,13.4]:
		part(f,Vector3(x,height-.1,-1.2),.62,1.35,.62,Color("a98a72"),"brickw")
		part(f,Vector3(x,height+1.25,-1.2),.76,.09,.76,roof_color,"metal")
	part(f,Vector3(w*.5-1.55,height-.35,-1.35),3.2,1.65,2.95,skin,"cassette")
	part(f,Vector3(w*.5-1.55,height+1.3,-1.35),3.35,.08,3.1,Color("826956"),"metal")


func sports(f: Transform3D,w: float,side: int) -> void:
	var stone := Color("b6b4af")
	var rim := Color("ccccc7")
	part(f,Vector3(0.,height-.456,.163),w+.717,1.081,.541,rim,"cassette")
	part(f,Vector3(0.,height+.618,.161),w+.836,.087,.725,Color("83878b"),"metal")
	if side%2:
		if side==3:
			part(f,Vector3(0.,-.032,.092),3.411,2.843,.198,Color("b1aba0"),"metal")
			part(f,Vector3(0.,.081,.204),.065,2.626,.059,SLATE,"metal")
		return
	for x in [-11.466,-5.859,5.859,11.466]:
		part(f,Vector3(x,base,.163),.661,height-base-.445,.495,stone,"cassette")
	for x in [-9.984,-7.411,-4.194,-1.472,1.472,4.194,7.411,9.984]:
		for k in floors:
			if side==0 and absf(x)<2.5 and k==0:continue
			window(pos(f,x,base+.616+storey*k,.118),1.987,2.309,2,1.431,Color("e2e0d7"),.174)
		if side!=0:continue
	if side!=0:return
	for pt in [Vector2(-10.48,4.566),Vector2(-8.64,6.938),Vector2(-5.09,4.686),
			Vector2(-.18,7.166),Vector2(3.043,4.13),Vector2(6.638,6.934),
			Vector2(8.765,4.542),Vector2(11.418,6.799)]:
		var rosette := pos(f,pt.x,pt.y,.173 if pt.x<11. else .453)
		for j in 6:
			var blade := rosette
			blade.basis=blade.basis*Basis(B,j*PI/3.)
			part(blade,Vector3(.0,.019,.0),.062,.45,.041,BRASS,"enamel")
			for s: float in [-1.,1.]:
				var twig := pos(blade,.0,.233,.0)
				twig.basis=blade.basis*Basis(B,s*.739)
				part(twig,Vector3.ZERO,.05,.187,.043,BRASS,"enamel")
	inscription(pos(f,-1.846,height+.144,.496),"Спортивный",8.079,.726,DEEP_BLUE)
	inscription(pos(f,4.139,height+.132,.497),"Мир",3.735,.827,CARMINE)
	var entrance := pos(f,.19,.0,.141)
	flight(entrance,5.166,1.109,3,.154,Color("696060"))
	doors(pos(entrance,.0,.463,.077),4.063,2.66,4,FRAME,.426,2.164)
	part(entrance,Vector3(.0,3.421,.99),6.021,.651,2.264,Color("c4bcb1"),"cassette")
	part(entrance,Vector3(.0,3.176,1.923),5.81,.346,.118,Color("423133"),"metal")
	for j in 25:
		part(entrance,Vector3((j-12)*.216,3.275,1.999),.143,.106 if j%3 else .069,
			.018,Color("9c3d32"),"enamel")
	for s: float in [-1.,1.]:
		part(entrance,Vector3(s*2.557,.443,1.801),.203,3.021,.226,stone,"paint")
		part(entrance,Vector3(s*1.378,4.031,1.876),.079,.751,.092,IRON,"metal")
	entry_light(entrance,0.,3.233,.683)
	inscription(pos(entrance,-.488,4.491,1.927),"БАШМАЧ",3.421,.533,CARMINE)
	inscription(pos(entrance,1.907,4.503,1.953),"ОК",1.335,.669,Color("26603e"))



func college(f: Transform3D,w: float,active: bool) -> void:
	var ivory := Color("ded1ba")
	plane(pos(f,0.,base+storey+.107,.023),w,storey-.026,ivory,"cassette")
	part(f,Vector3(0.,height-.277,.115),w+.464,.286,.324,Color("d9d3c4"))
	part(f,Vector3(0.,height-.086,.196),w+.791,.122,.561,Color("605e56"),"metal")
	if not active:
		var n := maxi(1,roundi(w/4.074))
		for j in n:
			var x := ((j+.5)/n-.5)*(w-.412)
			if edge_id==4 and j==1:
				part(f,Vector3(x,.0,.059),1.523,2.526,.181,COCOA,"wood")
				part(f,Vector3(x,2.488,.631),2.079,.176,1.311,ROSE,"metal")
				entry_light(f,x,2.424,.359)
				office_window(f,x,1)
			else:
				for k in 2:office_window(f,x,k,1.736,1.871)
		return
	var facade := pos(f,.16,.0,.093)
	var eave := height-.139
	for s: float in [-1.,1.]:
		part(facade,Vector3(5.17*s,base,.077),1.984,height-base-.389,.261,ROSE,"cassette")
		part(facade,Vector3(12.761*s,base,.025),1.522,height-base-.461,.129,ROSE,"cassette")
		for x in [3.195,7.805,10.87,14.689,17.582]:
			for k in 2:
				window(pos(facade,x*s,base+k*storey+.683,.19),1.694,1.998,2,1.522,WHITE,.081)
		part(facade,Vector3(2.027*s,base,.211),1.132,1.896,.081,POWDER,"cassette")
		var flag := pos(facade,1.652*s,2.219,.311)
		part(flag,Vector3.ZERO,.349,.517,.049,Color("9e7139"),"metal")
		for i in 4:part(flag,Vector3(0.,.079+.092*i,.037),.224,.026,.014,CHALK)
	var center := pos(facade,.0,.0,.341)
	plane(pos(center,.0,base,.0),3.12,storey+.097,ivory,"cassette")
	gable(pos(facade,0.,eave,.0),11.087,.623,2.337,roof_color,ivory)
	part(facade,Vector3(.0,eave-.123,.184),11.707,.162,.784,Color("eae4d7"),"enamel")
	var badge := pos(facade,.0,eave+.792,.721)
	ring(badge.origin,badge.basis.z,.394,.071,BRASS,"enamel",16,6)
	for s: float in [-1.,1.]:
		var book := pos(badge,s*.193,-.127,.034)
		book.basis=book.basis*Basis(B,-s*.253)
		part(book,Vector3.ZERO,.338,.281,.082,GOLD,"enamel")
		part(book,Vector3(-s*.076,.068,.071),.131,.176,.041,Color("a48653"),"metal")
	flight(center,4.632,1.137,2,.154,Color("928677"),false)
	doors(pos(center,0.,.308,.061),1.997,2.682,2,WHITE,.684,2.162)
	entry_light(center,0.,3.111,.191)
	window(pos(center,.0,base+storey+.683,.057),1.819,1.991,2,1.523,WHITE,.091)


func polyclinic(f: Transform3D,w: float,active: bool) -> void:
	var rim := Color("e6e2d6")
	for y in [base+storey*2.-.28,height-.637,height-.416]:
		part(f,Vector3(0.,y,.063),w+.268,.123,.241,rim)
		part(f,Vector3(.0,y+.112,.098),w+.427,.059,.327,ZINC,"metal")
	if not active:
		var n := maxi(1,roundi((w-.683)/3.672))
		for j in n:
			var x := ((j+.5)/n-.5)*(w-.611)
			for k in floors:office_window(f,x,k,1.412,2.046)
		return
	for x in [-12.514,10.927]:
		part(f,Vector3(x,base,.178),1.307,height-base-.417,.433,rim)
		for y in [base,height-.611]:
			part(f,Vector3(x,y,.228),1.687,.258,.567,Color("cec8bc"))
	for x in [-16.66,-14.214,-10.51,-7.61,-4.21,-1.69,1.039,3.54,6.64,9.087,13.859,16.381]:
		for k in floors:
			if k==0 and absf(x+2.67)<3.26:continue
			office_window(f,x,k,1.321,2.083)
			if k==2:part(f,Vector3(x,base+k*storey+2.768,.077),1.717,.081,.178,rim)
	var at := pos(f,-2.67,.0,.074)
	part(at,Vector3(0.,.082,.384),5.978,3.462,.916,Color("81857f"),"stone")
	flight(pos(at,.0,.0,.788),5.791,1.113,5,.147,Color("746f69"),false)
	doors(pos(at,.0,.735,.914),3.354,2.531,4,Color("888e85"),.41,2.019)
	var canopy_at := pos(at,.0,3.532,1.36)
	part(canopy_at,Vector3(.0,-.238,.0),6.722,.237,2.972,Color("6b746c"),"metal")
	part(canopy_at,Vector3(.0,.0,1.229),7.019,1.227,.327,CLINIC_GREEN,"enamel")
	part(canopy_at,Vector3(0.,1.214,1.231),7.124,.062,.395,Color("c9c5b6"),"metal")
	inscription(pos(canopy_at,.344,.598,1.414),"ПОЛИКЛИНИКА",5.663,.56,WHITE)
	for j in 2:
		part(canopy_at,Vector3(-2.919,.476 if j else .287,1.452),.649 if j else .192,
			.183 if j else .643,.105,WHITE,"enamel")
	for s: float in [-1.,1.]:
		var pillar := pos(at,2.917*s,.0,2.539)
		part(pillar,Vector3.ZERO,.248,3.326,.296,Color("697564"),"metal")
		part(pillar,Vector3.ZERO,.446,.411,.464,GRIT,"stone")
		entry_light(at,1.647*s,3.159,1.771)
	ramp(pos(at,2.794,.0,1.253,.5*PI),1.71,10.673,.735)
	var shelter := pos(at,2.758,2.816,1.286,.5*PI)
	shelter.basis=shelter.basis*Basis(R,.066)
	part(shelter,Vector3(0.,-.073,5.421),2.078,.119,11.153,Color("3c6b59"),"metal")
	for j in 5:
		for s: float in [-1.,1.]:
			var a := shelter*Vector3(1.029*s,-.073,1.266+2.343*j)
			rod(a,a-U*2.174,.043,Color("63726b"),"enamel",6)


func striped(f: Transform3D,w: float,side: int) -> void:
	# The long west face has a continuous strip of windows. The glazed
	# ribbon turns down the south wall above a lower side entrance.
	var orange := Color("ad5938")
	var rail := Color("50595c")
	var width := w-1.026
	for y in [2.91,5.471]:
		part(f,Vector3(0.,y,.063),w+.163,.162,.13,rail,"av_skin")
	if side%2==0:
		for y in [.578,1.956,5.681,6.11,7.828]:
			var h := .378 if y!=6.11 else .195
			plane(pos(f,.0,y,.031),w,h,orange,"av_skin")
		for y in [1.32,2.547,6.482,8.163]:
			plane(pos(f,.0,y,.014),w,.256,Color("687075"),"av_skin")
	var count := 5 if side%2==0 else 3
	var panel_width := width/count
	for j in count:
		var x := panel_width*((j+.5)-.5*count)
		window(pos(f,x,3.458,.113),panel_width-.174,1.961,6,.0,Color("90948c"),.378)
		for y in [3.321,5.449]:
			part(f,Vector3(x,y,.173),panel_width-.025,.137,.314,rail,"metal")
		if j>0:
			part(f,Vector3(x-panel_width*.5,base,.047),.111,height-base-.14,.203,rail,"metal")
	if side==0:
		var sign_ := pos(f,w*.361,6.097,.136)
		part(sign_,Vector3(.0,.0,.0),7.072,2.163,.169,Color("424953"),"av_skin")
		inscription(pos(sign_,-2.613,.911,.116),"IN",1.471,1.091,WHITE)
		inscription(pos(sign_,.758,.911,.154),"FITNO",4.624,1.091,orange)
		letters("СПОРТИВНЫЙ КЛУБ",pos(sign_,.441,1.809,.141),5.689,.25,Color("d5bd8e"),.029)
		entry_light(f,.0,2.837,.217)
	elif side==3:
		var vestibule := pos(f,7.483,0.,.079)
		part(vestibule,Vector3(-1.494,-.363,.017),5.993,2.607,.198,Color("8e8d85"),"av_skin")
		var hood := pos(vestibule,-1.19,2.197,1.06)
		hood.basis=hood.basis*Basis(R,.161)
		part(hood,Vector3.ZERO,5.714,.117,2.447,Color("8d9394"),"metal")
		for x in [-3.761,.979]:
			part(vestibule,Vector3(x,-.25,1.907),.082,2.386,.088,IRON,"metal")
		part(vestibule,Vector3(.0,-.091,.139),1.457,2.311,.121,SLATE,"metal")
		pane(pos(vestibule,.0,.364,.208),1.053,1.512,.24)
		part(vestibule,Vector3(.443,.727,.296),.038,.386,.092,ALU,"steel")
		part(vestibule,Vector3(-1.571,1.409,.119),1.198,.377,.094,orange,"enamel")
		letters("МАНДАРИН",pos(vestibule,-1.571,1.588,.193),1.108,.158,WHITE,.019)
		gas(f,w,2.758)
		entry_light(vestibule,0.,2.129,.317)
	elif side==1:
		gable(pos(f,.0,height-.197,-.112),w+.379,.411,1.118,roof_color,Color("a3a29b"))


func preschool(f: Transform3D,w: float,side: int) -> void:
	# The address lies behind Gorkogo 54. Keep the low garden-facing
	# silhouette here. The blue loggias in the street image belong to 54.
	var openings := 15 if side%2==0 else 3
	var sky := Color("6b8fa6")
	var cream := Color("dcc7a9")
	plane(pos(f,.0,base,.019),w,storey-.158,cream)
	part(f,Vector3(.0,base+storey-.172,.029),w+.063,.187,.191,Color("c89c75"),"paint")
	for j in openings:
		var x := ((j+.5)/openings-.5)*(w-.72)
		for k in 2:
			if side==0 and k==0 and (absf(x+11.77)<2.57 or absf(x-12.59)<2.57):
				continue
			office_window(f,x,k,1.941,1.742)
			if side==0 and j%4==1:
				part(f,Vector3(x,base+k*storey+.441,.131),2.217,.122,.332,sky,"metal")
	if side!=0:return
	for x in [-11.77,12.59]:
		var place := pos(f,x,.0,.112)
		flight(place,2.847,1.106,3,.154,Color("897968"),true)
		doors(pos(place,.0,.462,.071),1.838,2.32,2,WHITE,.601,2.071)
		gable(pos(place,.0,2.874,.0),3.727,1.724,.616,roof_color,Color("afbbb8"))
		for s: float in [-1.,1.]:
			part(place,Vector3(s*1.573,-.317,1.482),.099,3.231,.107,sky,"metal")
		entry_light(place,.0,2.763,.623)
	var plate := pos(f,-8.746,1.636,.124)
	part(plate,Vector3.ZERO,1.138,.653,.062,Color("2f5e73"),"enamel")
	letters("ДЕТСКИЙ САД",pos(plate,.0,.454,.047),.982,.121,WHITE,.013)
	letters("№ 16",pos(plate,.0,.183,.047),.477,.19,WHITE,.013)


func small_store(f: Transform3D,w: float,side: int) -> void:
	var cream := Color("e2d8b8")
	part(f,Vector3(.0,height-.2,.1),w+.42,.14,.36,cream,"paint")
	if side==0:
		# Shuttered block on the left, the doorway set back between the two
		# volumes under one wide signboard, barred windows on the right.
		var left := -w*.5
		part(f,Vector3(left+2.15,-.4,.36),4.3,height+.36,.72,wall_color,"plaster")
		part(f,Vector3(left+2.15,-.4,.38),4.34,.4+base,.74,plinth,"plaster")
		rect(pos(f,left+2.15,0,.36),4.3,.74)
		part(f,Vector3(5.15,-.4,.3),w*.5-.4+.03,height+.36,.6,wall_color,"plaster")
		part(f,Vector3(5.15,-.4,.32),w*.5-.33,.4+base,.62,plinth,"plaster")
		rect(pos(f,5.15,0,.3),w*.5-.4,.6)
		var shut := pos(f,left+2.25,.72,.72)
		part(shut,Vector3.ZERO,2.75,1.7,.08,Color("cdb9a4"),"av_skin")
		part(shut,Vector3(.0,1.66,.05),2.95,.24,.22,cream,"paint")
		for i in 12:
			part(shut,Vector3(.0,.07+i*.13,.045),2.74,.016,.028,Color("a89683"),"metal")
		var at := pos(f,-2.65,.0,.02)
		part(at,Vector3(.0,.0,.02),5.8,2.6,.07,Color("6a4b3b"),"paint")
		flight(at,5.5,.72,1,.119,GRIT,false)
		doors(pos(at,-.3,.119,.09),1.7,2.25,2,COCOA,.679,1.976)
		part(at,Vector3(1.75,.12,.32),.95,2.2,.06,Color("b0492e"),"metal")
		part(at,Vector3(-1.95,1.15,.08),.62,.75,.05,CARMINE,"metal")
		rod(at*Vector3(.75,.1,1.02),at*Vector3(.75,2.6,1.02),.045,COCOA,"steel",7)
		part(at,Vector3(.0,3.02,.62),6.1,.1,1.5,roof_color,"metal")
		part(at,Vector3(.0,2.46,.66),5.9,.08,1.36,Color("3b7350"),"metal")
		part(at,Vector3(.0,2.42,1.33),5.95,.66,.14,Color("d9603a"),"enamel")
		inscription(pos(at,.0,2.72,1.415),"Салям",3.1,.5,Color("f6e8bd"))
		entry_light(at,.0,2.36,.581)
		for j in 3:
			var bay := pos(f,4.9+j*1.65,.85,.62)
			window(bay,.86,1.36,2,1.0,Color("d9d5bf"),.1)
			for i in 4:
				part(bay,Vector3((i-1.5)*.2,.025,.12),.023,1.33,.022,Color("7e8172"),"metal")
	elif side==3:
		part(f,Vector3(.0,2.45,.133),4.491,.646,.187,Color("cf4a2c"),"enamel")
		inscription(pos(f,.0,2.76,.244),"Салям",3.41,.379,Color("dbb978"))
	elif side==2:
		t.blocks.add(4,pos(f,w*.157,2.214,.196))


func supermarket(f: Transform3D,w: float,side: int) -> void:
	# Entrance rebuilt in light square panels. The wide red cornice, side
	# service doors and blue outdoor vending unit are retained.
	var red := Color("9e3530")
	var pale := Color("dadbd3")
	part(f,Vector3(.0,height-1.153,.069),w+.259,.973,.182,red,"cassette")
	part(f,Vector3(.0,height-.173,.133),w+.413,.157,.239,Color("7d3731"),"metal")
	if side!=0:
		if side==2:
			part(f,Vector3(-3.948,.046,.066),4.613,3.257,.174,ZINC,"av_skin")
			part(f,Vector3(-3.948,3.272,1.432),5.223,.131,3.241,SLATE,"metal")
			for s: float in [-1.,1.]:
				part(f,Vector3(-3.948+s*2.507,-.193,2.753),.113,3.601,.131,IRON,"metal")
		else:
			for i in 2:
				t.blocks.add(4,pos(f,(i-.5)*8.681,height-2.17,.251))
			part(f,Vector3(.0,.021,.073),1.297,2.442,.139,Color("85837a"),"metal")
			entry_light(f,.0,2.473,.16)
		return
	gable(pos(f,.0,height-.065,-.076),w+.232,.37,1.655,red,POWDER)
	for x in [-8.641,-3.812,5.673,9.738]:
		window(pos(f,x,base+.362,.106),2.893,2.716,3,2.062,pale,.203)
		entry_light(f,x,height-.49,.219)
	var door := pos(f,1.13,0.,.123)
	part(door,Vector3(.0,.0,.046),6.455,3.66,.136,pale,"cassette")
	flight(door,8.981,1.606,4,.151,Color("827b70"),false)
	doors(pos(door,.0,.604,.172),4.648,2.977,4,FRAME,.136,2.361)
	for s: float in [-1.,1.]:
		part(door,Vector3(2.518*s,.61,.24),.176,2.981,.167,red,"metal")
		var rail := door*Vector3(4.327*s,.601,1.71)
		var toe := door*Vector3(4.327*s,.135,2.841)
		for y in [.188,.451,.889]:
			var h: Vector3 = U*y
			pipe([rail+h-door.basis.z*1.37,rail+h,toe+h],.023,ALU,"steel",7)
		for p in [rail,toe,rail-door.basis.z*1.37]:
			rod(p,p+U*.911,.037,ALU,"steel",7)
		t.rail(Town.v2(rail),Town.v2(toe))
	var sign_ := pos(door,.0,3.652,.34)
	part(sign_,Vector3(.0,.0,.0),7.128,1.426,.292,red,"cassette")
	part(sign_,Vector3(.0,1.405,.027),7.295,.073,.488,SLATE,"metal")
	inscription(pos(sign_,.72,.761,.171),"МАГНИТ",4.2,.7,WHITE)
	# The mark is a white outlined square with its own small letter.
	for q: Array in [[0.,.36,.84,.07],[0.,1.12,.84,.07]]:
		part(sign_,Vector3(-2.42+q[0],q[1],.17),q[2],q[3],.03,WHITE)
	for s: float in [-1.,1.]:part(sign_,Vector3(-2.42+s*.385,.36,.17),.07,.83,.03,WHITE)
	letters("М",pos(sign_,-2.42,.775,.185),.4,.4,WHITE,.03)
	entry_light(door,0.,3.563,.531)
	ramp(pos(door,4.432,.0,.834,.5*PI),1.429,6.179,.604)
	var kiosk := pos(f,-11.959,.0,.798)
	part(kiosk,Vector3(.0,-.294,.0),1.526,2.51,1.041,Color("284477"),"av_skin")
	part(kiosk,Vector3(.0,2.168,.0),1.697,.273,1.197,Color("b7bfbc"),"enamel")
	part(kiosk,Vector3(.213,.433,.543),.657,1.082,.041,IRON,"metal")
	part(kiosk,Vector3(.218,.438,.687),.728,.077,.321,ZINC,"steel")
	part(kiosk,Vector3(-.406,1.366,.53),.278,.511,.071,ALU,"metal")
	part(kiosk,Vector3(.0,1.787,.562),1.183,.246,.041,Color("9fb9b5"),"enamel")
	t.rail(Town.v2(kiosk*Vector3(-.784,.0,.0)),Town.v2(kiosk*Vector3(.784,.0,.0)))
