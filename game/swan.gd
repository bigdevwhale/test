extends "res://game/civic.gd"
## «Лебединое озеро» on the central alley.
const Jet = preload("res://game/jet.gd")
const WALL := Color("514344")
const PLATE := Color("a88a6f")
const GILT := Color("ebb764")
const LIGHT := Color("f5cb92")

func build() -> void:
	var p := t.gy(-59.1,680.5)
	obstacle(p,9.124,64)
	# Stone coping, polished lip, panel joints and a shallow sunlit pool.
	rod(p-U*.32,p+U*.086,9.152,BASE,"stone",104)
	rod(p+U*.081,p+U*.118,8.953,Color("96825d"),"stone",96)
	lathe(Transform3D(Basis.IDENTITY,p),PackedVector2Array([
		Vector2(9.103,.029),Vector2(9.137,.113),Vector2(9.137,.573),
		Vector2(9.171,.61),Vector2(9.171,.655),Vector2(8.742,.655),
		Vector2(8.712,.623),Vector2(8.712,.051)]),WALL,"enamel",120)
	for i in 84:
		var frame_ := Transform3D(Basis(U,i*TAU/84),p)
		part(frame_,Vector3(0,.084,9.139),.014,.518,.008,ZINC)
		part(frame_,Vector3(0,.656,8.96),.012,.003,.411,ZINC)
	ring(p+U*.647,U,9.159,.013,PLATE,"enamel",104,5)
	var water := t.world.water_material
	var slab := t.put(t.cyl(8.9,8.9,.026,104),Transform3D(Basis.IDENTITY,p+U*.523),water)
	slab.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f := Transform3D(Basis(U,ALLEY),p+U*.534)
	bowl(f)
	for i in 4:
		var tr := f.rotated_local(U,i*PI*.5)
		var stage := tr.translated_local(B*6.86)
		part(stage,Vector3(0,-.415,.228),.89,.52,2.351,PLATE,"stone")
		part(stage,Vector3(0,.109,.228),.868,.051,2.321,Color("b49875"),"enamel")
		casting("swan",stage.translated_local(U*.165),1.185,Color("f2bf75"),.669,.324)
		var nozzle := tr.rotated_local(U,PI*.25)
		var end := nozzle*Vector3(0,0,2.163)
		var jet := nozzle*Vector3(0,0,7.383)
		var mouth := tulip(nozzle)
		# The stream climbs almost straight and scatters over the bowl.
		Jet.add(t,mouth,nozzle*Vector3(0,.2,-1.7),2.2,Color("d9eaff"),false,.16,900,3)
		Jet.add(t,end,end,.13,Color("cbe9ff"),false,.341,120,1)
		for s in [-1,1]:
			var light := tr*Vector3(s*1.013,-.012,5.776)
			rod(light-U*.24,light+U*.018,.137,BRASS,"steel")
			rod(light+U*.017,light+U*.029,.107,CHALK,"lamp")
		t.lamp_pos.append(tr*Vector3(.34,2.295,7.896))
	t.lamp_pos.append(f.origin+U*3.47)

func tulip(nozzle: Transform3D) -> Vector3:
	# A leaning steel tube opening into three leaf-shaped petals. The jet
	# leaves from between them towards the middle of the pool.
	var root := nozzle*Vector3(0,-.13,7.52)
	var axis := (nozzle.basis*Vector3(0,.72,-.69)).normalized()
	var side := nozzle.basis.x
	var f := Transform3D(Basis(side,axis,side.cross(axis)),root)
	rod(root-axis*.3,root+axis*.3,.032,ZINC,"steel",10)
	rod(root+axis*.27,root+axis*.34,.052,ZINC,"steel",10,.064)
	for i in 3:
		var leaf := f.translated_local(U*.33).rotated_local(U,i*TAU/3.+.5).rotated_local(R,.29)
		ball(leaf*Vector3(0,.225,.062),Vector3(.112,.245,.017),Color("a3a6a3"),"steel",12,leaf.basis)
	return root+axis*.36

func bowl(f: Transform3D) -> void:
	var p := f.origin
	rod(p-U*.423,p+U*.249,1.317,BRASS,"steel",52,1.277)
	lathe(f,PackedVector2Array([Vector2(1.143,.127),Vector2(1.781,.112),
		Vector2(1.772,.225),Vector2(1.686,.34),Vector2(1.502,.406),
		Vector2(.878,.435),Vector2(.31,.398)]),GOLD,"steel",80)
	# Closely spaced cast flutes curling down around the rim.
	for j in 72:
		var tr := f.rotated_local(U,j*TAU/72)
		var rib := PackedVector3Array()
		for k in 8:
			var a := -.098+k*.238
			rib.append(tr*Vector3(0,.169+.24*sin(a),1.525+.258*cos(a)))
		pipe(rib,.0814,GILT,"steel",7)
	ring(p+U*.418,U,1.508,.046,GOLD,"steel",64)
	lathe(f,PackedVector2Array([Vector2(.372,.185),Vector2(.246,.514),
		Vector2(.221,1.092),Vector2(.313,1.751),Vector2(.599,2.033),
		Vector2(.676,2.201),Vector2(.249,2.108)]),BRASS,"steel",44)
	for i in 10:
		var vine := PackedVector3Array()
		for j in 18:
			var u := float(j)/17
			var a := i*TAU/10+1.663*u
			var r := .247+.251*u*u-.079*sin(u*PI)
			vine.append(f*Vector3(r*cos(a),.383+u*1.589,r*sin(a)))
		pipe(vine,.058,GILT,"steel",9)
		for j in [5,11,15]:
			var basis := Basis(U,i*TAU/10-j*.098)*Basis(R,.554)*Basis(B,.518)
			ball(vine[j],Vector3(.089,.223,.045),GOLD,"steel",10,basis)
	# Two rows of rounded petals form the cup, the outer row in the gaps.
	for j in 32:
		var tr := f.rotated_local(U,j*TAU/32)
		var outer := j%2==1
		var lean := tr.basis*Basis(R,.5 if outer else .39)
		ball(tr*Vector3(0,2.05,.607 if outer else .562),Vector3(.152,.235,.024),GILT if outer else GOLD,"steel",12,lean)
	lathe(f,PackedVector2Array([Vector2(.36,1.83),Vector2(.5,1.9),Vector2(.585,2.05),
		Vector2(.64,2.19),Vector2(.6,2.19),Vector2(.5,2.03),Vector2(.1,1.98)]),GILT,"steel",48)
	# Bud on a slender stalk above the cup, with the main jet at its tip.
	rod(p+U*2.08,p+U*2.47,.047,GILT,"steel",14,.056)
	lathe(f.translated_local(U*2.44),PackedVector2Array([Vector2(.056,0),Vector2(.118,.09),
		Vector2(.131,.17),Vector2(.093,.287),Vector2(.061,.36),Vector2(.043,.365)]),GILT,"steel",20)
	for j in 6:
		var tr := f.rotated_local(U,j*TAU/6)
		ball(tr*Vector3(0,2.65,.096),Vector3(.052,.165,.024),GOLD,"steel",8,tr.basis*Basis(R,-.13))
	Jet.add(t,p+U*2.8,p+U*2.79,1.05,Color("b5dfff"),false,.3,900,1)
	Jet.add(t,p+U*2.166,p+U*2.16,1.1,Color("b5dfff"),false,.7,420,1)
	Jet.add(t,p+U*1.5,p+U*1.5,1.5,Color("b5dfff"),false,2.3,170,2)
	for j in 10:
		var tr := f.rotated_local(U,j*TAU/10)
		var base := tr*Vector3(.104,2.155,.345)
		var end := tr*Vector3(.106,-.021,1.867)
		Jet.add(t,base,end,1.15,LIGHT,false,.237,300,1)
