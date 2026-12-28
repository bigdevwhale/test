extends "res://game/civic.gd"
## Static outdoor museum displays, cast and painted. No game interaction.
const OLIVE := Color("55563d")
const GREEN := Color("676747")
const DEEP := Color("393c30")
const GREY := Color("b1b2ac")
const GLASS := Color("455968")
const RUBBER := Color("242420")
const RED := Color("b72e24")
const STONE := Color("b99d85")
const V := .80698

func position(d:float,k:=.0) -> Transform3D:
	var b := Basis(U,V)
	var p := b*Vector3(k,0,d)+Vector3(394.1,0,198.1)
	return Transform3D(b,t.gy(p.x,p.z))

func build() -> void:
	aircraft(position(708.7))
	tracked(position(642.42,-.57).rotated_local(U,-2.712))
	scout(position(742.107,.162).rotated_local(U,2.966))
	for i in 2:
		var f := position(675.7 if not i else 775.63)
		gallery_piece(f.rotated_local(U,PI+.44*(-1 if i else 1)),i==1)
	# Five historical pylons and dates, set clear of the main path.
	var years := ["1812","1914 – 1918","1941 – 1945","1979 – 1989","1994 – 2009"]
	for i in 5:
		var f := position([591.,643.,675.,741.,776.][i],5.866).rotated_local(U,-PI*.5)
		part(f,-U*.475,2.83,.611,1.34,BASE,"stone")
		part(f,U*.123,2.616,.213,1.116,STONE,"stone")
		part(f,U*.324,1.829,3.664,.481,SANDSTONE,"stone")
		part(f,Vector3(0,1.634,.256),1.389,1.903,.113,Color("86755d"),"enamel")
		var p := f.translated_local(Vector3(0,1.972,.348)).scaled_local(Vector3(1.,1.,.51))
		casting("uniform" if i%2 else "bust",p,1.913,Color("aa936c"),.569,.447)
		part(f,Vector3(0,.889,.259),1.331,.422,.075,DEEP,"enamel")
		letters(years[i],f.translated_local(Vector3(0,1.113,.318)),.639 if not i else 1.097,.151,TRIM,.012)
		rect(f,2.626,1.137)
		t.small_lamp(f*Vector3(0,2.877,1.76),.287)
	fence()
	preload("res://game/streets/victory_avenue.gd").new(t,451).square()

func panel(f:Transform3D,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,mat:="enamel") -> void:
	var uv:=Rect2(.0,.0,a.distance_to(b),a.distance_to(d))
	t.quad(mat,f*a,f*b,f*c,f*d,col,uv)
	t.quad(mat,f*b,f*a,f*d,f*c,col,uv)

func aircraft(f: Transform3D) -> void:
	# Tapered stone pedestal under a single silver wing, red nose and wing tips.
	pedestal(f,4.35,4.738,.147,3,.243,STONE)
	for i in 4:
		var q:=f.rotated_local(U,i*PI*.5)
		panel(q,Vector3(-1.59,.396,1.59),Vector3(1.59,.396,1.59),Vector3(.51,4.023,.51),Vector3(-.51,4.023,.51),STONE,"stone")
		for y in range(1,8):
			var k:=1.586-(y*.442)*.297
			rod(q*Vector3(-k,.396+y*.442,k),q*Vector3(k,.396+y*.442,k),.008,Color("6b5b4b"),"enamel",4,-1,false)
	rect(f,3.239,3.239)
	var body := f.rotated_local(U,PI).translated_local(U*4.461).rotated_local(R,-.185)
	var nose := body.rotated_local(R,PI*.5)
	lathe(nose,[Vector2(.283,-5.45),Vector2(.419,-4.78),Vector2(.44,-3.55),
		Vector2(.633,-1.69),Vector2(.68,.655),Vector2(.568,2.728),
		Vector2(.429,3.438),Vector2(.248,4.381)],GREY,"enamel",26)
	lathe(nose,[Vector2(.247,4.371),Vector2(.206,4.711),Vector2(.062,4.897),Vector2(.009,4.928)],RED,"enamel",22)
	ring(body*Vector3(0,0,-5.4),body.basis.z,.283,.045,DEEP,"steel")
	ring(body*Vector3(0,0,3.423),body.basis.z,.433,.026,RED)
	ball(body*Vector3(0,.537,.928),Vector3(.423,.493,1.533),GLASS,"steel",18,body.basis)
	for j in 3:
		var hoop:=PackedVector3Array()
		for i in 13:
			var a:=i*PI/12.
			var size := .659 if j!=1 else 1.
			hoop.append(body*Vector3(.439*size*cos(a),.542+.488*size*sin(a),.948+(j-1)*1.092))
		pipe(hoop,.032,GREY)
	for side: int in [-1,1]:
		var tr := body.rotated_local(B,side*.048)
		# Skin over shallow ribs, sloping leading edges and tinted tip sections.
		for i in 3:
			var near_: float=[.26,3.789,4.807][i]
			var far_: float=[3.789,4.807,5.384][i]
			var span := far_-near_
			var col := RED if i==2 else GREY
			var a:=Vector3(side*near_,-.209,1.212-.142*near_)
			var b:=a+Vector3(side*span,0,-.142*span)
			var c:=Vector3(side*far_,-.17,-1.526+.118*far_)
			var d:=Vector3(side*near_,-.17,-1.526+.118*near_)
			panel(tr,a,b,c,d,col)
			panel(tr,a-U*.079,b-U*.079,c-U*.028,d-U*.028,col)
			rod(tr*(a-U*.039),tr*(b-U*.039),.059,col)
			rod(tr*(d-U*.013),tr*(c-U*.013),.036,col)
			if i==2:rod(tr*b,tr*c,.041,col)
			rod(tr*a.lerp(d,.824),tr*b.lerp(c,.824),.011,ZINC)
		panel(body,Vector3(0,.218,-3.841),Vector3(side*2.166,.218,-4.617),
				Vector3(side*2.166,.218,-5.241),Vector3(0,.218,-5.288),GREY)
		rod(body*Vector3(side*2.161,.218,-4.605),body*Vector3(side*2.161,.218,-5.239),.051,RED)
		ball(body*Vector3(side*.553,-.01,-.479),Vector3(.245,.336,1.424),GREY,"enamel",14,body.basis)
		rod(body*Vector3(side*.636,0,.68),body*Vector3(side*.636,0,.711),.225,DARK)
		var pin := body*Vector3(.473*side,-.326,.866)
		rod(pin,pin-U*.519,.033,ZINC)
		rod(pin-U*.516,pin-U*.516+body.basis.x*side*.101,.15,DEEP)
	panel(body,Vector3(0,.318,-3.431),Vector3(0,1.869,-4.996),
		Vector3(0,1.902,-5.712),Vector3(0,.14,-5.292),GREY)
	part(body,Vector3(0,1.808,-5.302),.093,.138,.856,RED,"enamel")
	t.small_lamp(f*Vector3(2.88,3.02,2.73),.564)
	t.small_lamp(f*Vector3(-2.01,2.823,-2.83),.581)

func track(f:Transform3D,side:int) -> void:
	var tr := f.translated_local(R*1.354*side)
	for i in 7:
		var p := tr*Vector3(0,.575 if i in [0,6] else .431,i*.974-2.922)
		var x := tr.basis.x*side
		var r := .347 if i in [0,6] else .421
		rod(p-x*.241,p+x*.24,r,RUBBER,"paint",15)
		rod(p+x*.232,p+x*.291,r*.821,GREEN,"enamel",15)
		rod(p+x*.287,p+x*.323,r*.427,DEEP,"steel",12)
		for j in 6:
			var d :=tr.basis*Vector3(.0,sin(j*PI/3.),cos(j*PI/3.))*r*.633
			rod(p+d+x*.289,p+d+x*.31,.029,DEEP,"enamel",6)
	for i in 29:
		var z:= (i-14)*.191
		for h in [.051,.968]:part(tr,Vector3(0,h,z),.662,.074,.182,DEEP,"enamel")
	for j in [-1,1]:
		for i in 10:
			var a:float = (i-4.5)*.303
			var link := tr.translated_local(Vector3(0,.557+.466*sin(a),j*(2.714+.521*cos(a)))).rotated_local(R,float(j)*-a-PI*.5)
			part(link,Vector3.ZERO,.664,.068,.181,DEEP,"enamel")

func tracked(f:Transform3D) -> void:
	part(f,-U*.597,4.963,.781,8.107,Color("a7a49a"),"stone")
	rect(f,3.438,6.756)
	t.add_deck(f,4.961,8.111,f.origin.y+.186)
	var tr:=f.translated_local(U*.183)
	part(tr,Vector3(0,.382,-.084),2.419,1.058,5.612,OLIVE,"enamel")
	part(tr,U*1.048,3.123,.421,5.791,GREEN,"enamel")
	part(tr.translated_local(Vector3(0,1.079,2.81)).rotated_local(R,.568),Vector3.ZERO,2.396,.321,1.22,OLIVE,"enamel")
	for s: int in [-1,1]:
		track(tr,s)
		part(tr,Vector3(1.354*s,1.149,-.04),.669,.107,6.314,GREEN,"enamel")
		for j in 6:
			part(tr,Vector3(1.351*s,1.262,(j-2.5)*.877),.541,.216,.836,OLIVE,"enamel")
		var p:=tr*Vector3(1.147*s,1.378,2.449)
		rod(p,p+tr.basis.z*.236,.153,DEEP)
		rod(p+tr.basis.z*.236,p+tr.basis.z*.25,.118,GREY,"steel")
	var top:=tr.translated_local(Vector3(0,1.716,.536)).rotated_local(U,.22)
	ball(top.origin+U*.163,Vector3(1.348,.759,1.754),OLIVE,"paint",20,top.basis)
	for s in [-1,1]:
		var a:=top*Vector3(.541*s,.568,-.083)
		rod(a,a+U*.236,.322,DEEP,"enamel",14)
		ring(a+U*.239,U,.302,.027,GREEN,"enamel",16)
		for i in 3:
			var p:=top*Vector3(1.271*s,.173,(i-1)*.719)
			rod(p-B*.17,p+B*.17,.026,GREEN)
	var stem:=top.translated_local(U*.214).rotated_local(R,-.097)
	rod(stem.origin,stem*Vector3(0,0,6.7),.136,GREEN,"paint",12,.087)
	rod(stem*Vector3(0,0,3.32),stem*Vector3(0,0,4.096),.157,OLIVE,"paint",12)
	rod(stem*Vector3(0,0,6.62),stem*Vector3(0,0,6.738),.104,DEEP,"paint",12)
	t.small_lamp(tr*Vector3(3.622,2.884,.201),.376)

func tyre(f:Transform3D,x:float,z:float,r:float) -> void:
	var p:= f*Vector3(x,r,z)
	var dir:= f.basis.x * signf(x)
	rod(p-dir*.174,p+dir*.174,r,RUBBER,"paint",18)
	rod(p+dir*.166,p+dir*.196,r*.616,GREEN,"enamel",14)
	rod(p+dir*.191,p+dir*.232,r*.32,DEEP,"steel",12)
	for k in 21:
		var link:=Transform3D(f.basis,p).rotated_local(R,k*TAU/21).translated_local(U*(r-.031))
		part(link,Vector3.ZERO,.361,.056,.091,RUBBER)

func scout(f: Transform3D) -> void:
	part(f,-U*.656,3.92,.779,6.992,STONE,"stone")
	rect(f,2.653,5.663)
	t.add_deck(f,3.923,6.991,f.origin.y+.126)
	var tr := f.translated_local(U*.123)
	part(tr,Vector3(0,.564,-.331),2.291,.947,4.977,OLIVE,"paint")
	part(tr,Vector3(0,1.404,-.239),1.879,.479,3.662,GREEN,"paint")
	panel(tr,Vector3(-1.129,.561,1.854),Vector3(1.129,.561,1.854),Vector3(1.213,1.438,2.858),Vector3(-1.213,1.438,2.858),OLIVE)
	panel(tr,Vector3(-1.21,1.438,2.861),Vector3(1.21,1.438,2.861),Vector3(.923,1.864,1.589),Vector3(-.923,1.864,1.589),GREEN)
	for s: int in [-1,1]:
		for z in [-1.731,1.667]:tyre(tr,s*1.123,z,.562)
		panel(tr,Vector3(s*1.123,.566,1.856),Vector3(s*1.21,1.438,2.861),Vector3(s*.923,1.864,1.589),Vector3(s*1.226,1.459,1.574),OLIVE)
		panel(tr,Vector3(s*1.194,1.459,1.574),Vector3(s*1.194,1.459,-2.802),Vector3(s*.923,1.864,-2.066),Vector3(s*.923,1.864,1.589),GREEN)
		var glass := tr.translated_local(Vector3(.418*s,1.739,1.963)).rotated_local(R,-1.225)
		part(glass,-U*.285,.643,.362,.063,DARK)
		for j in 4:
			part(tr,Vector3(s*1.163,.849,(j-1.5)*.366),.088,.087,.245,DEEP)
		var p:= tr*Vector3(.903*s,1.265,2.704)
		rod(p,p+tr.basis.z*.138,.097,GREY)
	rod(tr*Vector3(0,1.842,-.231),tr*Vector3(0,2.348,-.215),.571,OLIVE,"enamel",12,.316)
	t.small_lamp(tr*Vector3(2.86,2.36,1.14),.392)

func gallery_piece(f: Transform3D,large:bool) -> void:
	part(f,-U*.665,5.476,.798,7.723,STONE,"stone")
	rect(f,3.356,6.031)
	t.add_deck(f,5.476,7.723,f.origin.y+.137)
	var tr := f.translated_local(U*.134)
	for s: int in [-1,1]:
		tyre(tr,s*1.216,.1,.757 if large else .628)
		if large:tyre(tr,s*.804,.1,.757)
		rod(tr*Vector3(.112*s,.809,0),tr*Vector3(1.33*s,.125,-3.762),.153,GREEN,"paint",8)
		var shield := tr.translated_local(Vector3(.633*s,.843,.321)).rotated_local(R,-.21)
		part(shield,Vector3.ZERO,1.019,1.303,.128,OLIVE,"paint")
		part(shield,U*1.284,.938,.166,.127,GREEN)
	rod(tr*Vector3(-1.16,.671,.1),tr*Vector3(1.16,.671,.1),.192,DEEP)
	part(tr,Vector3(0,.706,-.486),.416,.76,1.33,OLIVE)
	var barrel:=tr.translated_local(U*1.409).rotated_local(R,-.249)
	rod(barrel*Vector3(.0,.0,-.538),barrel*Vector3(0,0,4.634),.204,OLIVE,"paint",16,.111)
	rod(barrel*Vector3(.0,.0,4.371),barrel*Vector3(0,0,4.636),.127,DEEP,"paint",14)
	rod(barrel*Vector3(.0,.0,4.631),barrel*Vector3(0,0,4.65),.082,DARK)
	t.small_lamp(tr*Vector3(-2.197,2.36,.812),.306)

func fence() -> void:
	# Low pedestrian rail beside the roadway, open at all footpath junctions.
	for s: int in [-1,1]:
		for span in [[578,590],[592,625],[627,641],[644,674],[677,706],[711,739],[743,775],[779,790]]:
			# The shop at Gagarina 23A stands open to the avenue: no railing
			# along its front in the panorama of May 2025.
			if s<0 and span[1]<=590:continue
			var start:float=602. if s<0 and span[0]==592 else float(span[0])
			var a:Transform3D=position(start,s*11.917)
			var count:=ceili((span[1]-start)/2.68)
			for i in count:
				var b:=position(lerpf(start,span[1],(i+1.)/count),s*11.917)
				var p:=a.origin
				var q:=b.origin
				for y in [.18,.841]:rod(p+U*y,q+U*y,.022,METAL,"paint",6)
				rod(p-U*.219,p+U*.91,.038,METAL)
				for k in 10:
					var v := p.lerp(q,(k+.5)/10)
					rod(v+U*.185,v+U*.836,.011,METAL,"enamel",5,-1,false)
				t.rail(Town.v2(p),Town.v2(q))
				a=b
			rod(a.origin-U*.257,a.origin+U*.91,.038,METAL)

const SANDSTONE := Color("ccc0ab")
const TRIM := Color("d9cea1")
