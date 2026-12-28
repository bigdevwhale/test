extends "res://game/courtyard.gd"
## Shared detailed models. Only the local templates are generated at load
## time, irrespective of how many yards reuse an item.
const EXTRA:=preload("res://game/streets/yard_plus.gd")
const ANTHRACITE:=Color("383f42")
const TIN:=Color("879297")
const STEEL_BLUE:=Color("4e666a")
const OIL:=Color("995a33")
const CEDAR:=Color("b56d3a")

# Template geometry is at the origin. Footprints are placed by the caller.
func rect(_f:Transform3D,_w:float,_d:float)->void:
	pass
func obstacle(_c:Vector3,_r:float,_n:=16)->void:
	pass

func build_model(kind:String,w:float,d:float)->void:
	var tr:=Transform3D.IDENTITY
	match kind:
		"bench":seat()
		"lamp":street_light()
		"bin":litter()
		"waste":container(tr,w,d)
		"slide":little_chute(tr.translated_local(-B*.761))
		"nest":boat_swing(tr)
		"sandbox":low_sand(tr)
		"seesaw":balance(tr)
		"abacus":abacus()
		"spring":pony()
		"gazebo":garden_shelter(tr,w,d)
		"utility":utility(tr,w,d)
		_:EXTRA.new(t,152).build(kind,tr,w,d)

func plank(f:Transform3D,length:float,w:float,h:float,col:Color)->void:
	# Two-millimetre chamfer along each edge catches the sun at low angles.
	var k:=.0039
	var end:=length*.5
	var cross_section:=[Vector2(-w,k),Vector2(k-w,0),Vector2(w-k,0),Vector2(w,k),
		Vector2(w,h-k),Vector2(w-k,h),Vector2(k-w,h),Vector2(-w,h-k)]
	for i in cross_section.size():
		var a:Vector2=cross_section[i]
		var b:Vector2=cross_section[(i+1)%cross_section.size()]
		var p:=f*Vector3(-end,a.y,a.x)
		var q:=f*Vector3(-end,b.y,b.x)
		var offset:=f.basis.x*length
		t.quad("wood",p,p+offset,q+offset,q,col,Rect2(.0,.0,length,p.distance_to(q)))
	for s in [-1,1]:
		var edge:=f.translated_local(Vector3(end*s,k,.0))
		board(edge,Vector3.ZERO,Vector3(.001,h-2.*k,w*2.-k),col.darkened(.087),"wood")

func seat()->void:
	var tr:=Transform3D.IDENTITY
	for x:float in [-.675,.675]:
		var support:=PackedVector3Array()
		for q in [Vector2(.205,-.111),Vector2(.205,.324),Vector2(.187,.378),
				Vector2(.148,.404),Vector2(-.158,.393),Vector2(-.192,.371),
				Vector2(-.206,.311),Vector2(-.229,-.117)]:
			support.append(Vector3(x,q.y,q.x))
		pipe(support,.029,ANTHRACITE,"enamel",8)
		pipe([Vector3(x,.247,-.204),Vector3(x,.394,-.227),Vector3(x,.536,-.273),
			  Vector3(x,.896,-.358)],.023,ANTHRACITE,"enamel",7)
		pipe([Vector3(x,.412,.193),Vector3(x,.588,.193),Vector3(x,.625,.18),
			  Vector3(x,.644,.151),Vector3(x,.64,-.266)],.019,ANTHRACITE,"enamel",7)
		board(tr,Vector3(x,.383,-.005),Vector3(.059,.034,.449),ANTHRACITE)
		for z in [-.228,.205]:
			rod(Vector3(x,-.047,z),Vector3(x,.045,z),.047,TIN,"steel",8)
			board(tr,Vector3(x,-.028,z),Vector3(.141,.042,.149),ANTHRACITE)
		plank(tr.translated_local(Vector3(x,.654,-.034)).rotated_local(UP,PI*.5),.433,.034,.022,OIL)
	rod(Vector3(-.675,.218,-.211),Vector3(.675,.218,-.211),.021,ANTHRACITE,"enamel",7)
	for i in 8:
		var j:=i%4
		var sawn:=OIL.lerp(CEDAR,.461+.328*sin(5.1*i+.13))
		var section:=tr
		if i<4:
			section.origin=Vector3(0,.419+.005*(j-1.)**2,-.174+j*.112)
			section=section.rotated_local(R,-.037*(j-1.))
		else:
			section.origin=Vector3(0,.539+j*.112,-.218-j*.025)
			section=section.rotated_local(R,1.365)
		plank(section,1.797,.051,.035,sawn)
		for s in [-1,1]:
			var p:=section*Vector3(.674*s,.034,.0)
			rod(p,p+section.basis.y*.004,.009,TIN,"steel",6)

func litter()->void:
	var tr:=Transform3D.IDENTITY
	for x in [-.197,.197]:
		rod(Vector3(x,-.097,0),Vector3(x,.573,0),.021,ANTHRACITE,"enamel",7)
		rod(Vector3(x,.461,0),Vector3(x*.654,.461,0),.022,TIN,"steel",7)
	rod(UP*.124,UP*.563,.137,ANTHRACITE,"enamel",14,.159)
	rod(UP*.563,UP*.569,.143,Color("141819"),"enamel",14)
	for i in 11:
		board(tr.rotated_local(UP,i*TAU/11.),Vector3(0,.163,.148),Vector3(.068,.367,.014),
				CEDAR.lerp(OIL,.5+.36*sin(i*1.63)),"wood")
	for y in [.177,.509,.573]:ring(UP*y,UP,.163,.012,ANTHRACITE,"enamel",15,5)

func street_light()->void:
	var tr:=Transform3D.IDENTITY
	var y:=6.223
	rod(-UP*.236,UP*.223,.117,Color("a7a5a0"),"stone",10,.104)
	rod(UP*.119,UP*y,.083,TIN,"steel",10,.048)
	rod(UP*.124,UP*.624,.094,STEEL_BLUE,"enamel",10,.092)
	for h in [.146,.586,5.984,6.14]:
		rod(UP*h,UP*(h+.034),.096 if h<1. else .054,ANTHRACITE,"enamel",10)
	board(tr,Vector3(0,.741,.077),Vector3(.069,.191,.012),STEEL_BLUE,"enamel")
	pipe([UP*6.,UP*6.199,Vector3(0,6.342,.062),Vector3(0,6.45,.21),Vector3(0,6.52,.392),
		  Vector3(0,6.634,1.099)],.032,TIN,"steel",8)
	var f:=tr.translated_local(Vector3(0,6.627,1.215)).rotated_local(R,-.132)
	ball(f.origin,Vector3(.148,.077,.319),Color("adb3b1"),"steel",9,f.basis)
	board(f,Vector3(0,-.059,.064),Vector3(.218,.028,.368),Color("dfede6"),"lamp")
	for z in [-.155,-.109,-.067]:
		board(f,Vector3(.0,.048,z),Vector3(.211,.025,.014),TIN,"steel")

func container(f:Transform3D,w:float,d:float)->void:
	var h:=2.107
	# The enclosure at Chaikovskogo 14 is blue on the panorama of May 2025.
	# photo_krupskaya.py marks it by its width.
	var sheet_:=Color("27408f") if is_equal_approx(w,6.8) else Color("476457")
	var boxes:=clampi(floori(w/1.398),1,6)
	var span:=w/boxes
	board(f,Vector3(0,-.264,0),Vector3(w+.24,.316,d+.171),Color("8b847b"),"stone")
	for i in boxes+1:
		var x:float=i*span-w*.5
		board(f,Vector3(x,.0,-d*.5),Vector3(.059,h,.075),ANTHRACITE)
		if i<boxes:
			board(f,Vector3(x+span*.5,.17,-d*.5),Vector3(span-.04,1.868,.051),sheet_,"metal")
	for s in [-1,1]:
		board(f,Vector3(s*w*.5,.03,d*.5),Vector3(.067,h-.082,.068),ANTHRACITE)
		board(f,Vector3(s*w*.5,.19,0),Vector3(.048,h-.296,d),sheet_,"metal")
	var cap:=f.translated_local(UP*h).rotated_local(R,-.063)
	board(cap,Vector3.ZERO,Vector3(w+.31,.062,d+.27),STEEL_BLUE,"metal")
	board(cap,Vector3(.0,-.071,d*.5+.106),Vector3(w+.246,.118,.043),ANTHRACITE)
	for i in boxes:
		var pos:=Vector3(-w*.5+(i+.5)*span,.0,minf(d*.177,.263))
		var lot:=f.translated_local(pos).rotated_local(UP,sin(i*3.1+.452)*.093)
		var c:=Color("62764c") if i!=boxes-1 else Color("506e82")
		for x in [-.435,.435]:
			for z in [-.303,.303]:
				rod(lot*Vector3(x-.043,.157,z),lot*Vector3(x+.043,.157,z),.106,TIRE,"enamel",8)
		board(lot,UP*.214,Vector3(1.05,.834,.871),c)
		board(lot,UP*1.028,Vector3(1.156,.104,.954),c.lightened(.084))
		board(lot,Vector3(.0,.63,.443),Vector3(.283,.177,.019),Color("cccdbe"))
		for j in 3:
			board(lot,Vector3(.0,.669-j*.025,.456),Vector3(.163-.034*j,.007,.006),ANTHRACITE)
		var hood:=lot.translated_local(Vector3(0,1.149,-.419)).rotated_local(R,-.076 if i%2==1 else -.019)
		board(hood,Vector3(0,0,.433),Vector3(1.125,.059,.931),c.darkened(.22))
		pipe([hood*Vector3(-.119,.04,.777),hood*Vector3(-.119,.109,.777),
				hood*Vector3(.119,.109,.777),hood*Vector3(.119,.04,.777)],.011,TIN,"steel",6)

func pony()->void:
	var path:=PackedVector3Array()
	for i in 69:
		var a:=i*.564
		path.append(Vector3(cos(a)*.098,-.041+i*.00639,sin(a)*.098))
	pipe(path,.018,COBALT,"enamel",6)
	var f:=Transform3D.IDENTITY
	for s in [-1,1]:
		cut(f.translated_local(R*s*.125),[[-.393,.415],[-.422,.643],[-.362,.692],[-.159,.563],
			[.094,.562],[.228,.868],[.328,.922],[.487,.74],[.40,.631],[.283,.683],
			[.329,.346],[.217,.294],[-.131,.354]],.031,VERMILION)
		rod(Vector3(s*.143,.80,.314),Vector3(s*.17,.80,.314),.025,CREAM,"enamel",8)
	board(f,UP*.45,Vector3(.256,.058,.482),SUN)
	for h in [.296,.731]:rod(Vector3(-.243,h,.209),Vector3(.243,h,.209),.016,TEAL,"enamel",9)

func abacus()->void:
	var tr:=Transform3D.IDENTITY
	for x in [-.557,.557]:
		board(tr,Vector3(x,-.143,0),Vector3(.074,1.121,.064),SUN)
	for i in 3:
		var y:=.411+.185*i
		rod(Vector3(-.54,y,0),Vector3(.54,y,0),.011,TIN,"steel",7)
		for j in 10:
			var x:float=-.465+.067*j+(.329 if j>i*3 else .0)
			ball(Vector3(x,y,0),Vector3(.026,.06,.06),[RED,COBALT,LEG][i],"enamel",7)
	board(tr,Vector3(0,.202,.13),Vector3(1.164,.045,.367),TEAL)

func utility(tr:Transform3D,w:float,d:float)->void:
	board(tr,UP*-.64,Vector3(w,3.376,d),Color("c2b8a7"),"brickw")
	board(tr,UP*2.731,Vector3(w+.261,.176,d+.251),Color("545451"),"slate")
	board(tr,-UP*.33,Vector3(w+.035,.63,d+.04),Color("70665c"),"stone")
	for s in [-1,1]:
		var f:=tr.translated_local(Vector3(w*s*.249,0,d*.5+.01))
		board(f,Vector3(0,.146,0),Vector3(w*.368,2.117,.06),STEEL_BLUE,"metal")
		for i in [-1,1]:
			var x:float=i*w*.09
			board(f,Vector3(x,.273,.041),Vector3(w*.138,.462,.035),ANTHRACITE)
			for j in 7:board(f,Vector3(x,.319+.062*j,.053),Vector3(w*.131,.033,.062),TIN)
			board(f,Vector3(.051*i,.997,.09),Vector3(.033,.24,.051),TIN)
			board(f,Vector3(x*1.965,.11,.047),Vector3(.046,2.21,.029),ANTHRACITE)
		board(f,Vector3(.0,.16,.054),Vector3(.036,2.124,.049),ANTHRACITE)

func garden_shelter(f:Transform3D,w:float,d:float)->void:
	var r:=minf(w,d)*.476
	for i in 8:
		var a:=TAU*i/8.
		var b:=TAU*(i+1)/8.
		var v:=Vector3(sin(a),0,cos(a))
		var next:=Vector3(sin(b),0,cos(b))
		var foot:=v*r
		rod(foot-UP*.242,foot+UP*2.053,.046,ANTHRACITE,"enamel",7)
		var e:=foot+UP*2.146
		var m:=next*r+UP*2.146
		var c:=UP*(2.15+.412*r)
		rod(e,c,.049,Color("966438"),"wood",7)
		rod(e,m,.043,Color("966438"),"wood",7)
		t.quad("metal",e,m,c,c,Color("526d6c"),Rect2(0,0,r*.78,r))
		t.quad("wood",m,e,c-UP*.039,c-UP*.039,Color("72543e"),Rect2(0,0,r*.78,r))
		if i in [3,4,0,7]:continue
		for h in [.236,.751]:rod(foot+UP*h,next*r+UP*h,.034,ANTHRACITE,"enamel",7)
		for j in 5:
			var v1:=foot.lerp(next*r,(j+.5)/5.)
			rod(v1+UP*.236,v1+UP*.762,.019,OIL,"wood",6)
