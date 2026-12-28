extends "res://game/streets/vahitova_gubkina_schools.gd"
## The four-storey training building and the small cast bust between
## its two spruce rows, opposite the traffic island on Agadullina.
const GU_CAST := Color("55544d")
const GU_PATINA := Color("323733")

func _gu_ukk(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BASE := .711
	const FH := 3.282
	const H := BASE+4.*FH
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var layout := []
		if j==0:
			layout=[[-12.4,2.638,"entry"],[1.46,7.614,"entry"]]
		elif j>1:
			layout=[[-1.4,5.73,"blank"]]
		watertable(g,width,BASE,GU_BLUE)
		var bays := _slot_plan(width,layout,3.542)
		for i in bays.size():
			var cell: Array=bays[i]
			var count := 2 if j==0 and absf(cell[2]-1.46)<.04 else 1
			for r in count:
				var l := lerpf(cell[0],cell[1],float(r)/count)
				var h := lerpf(cell[0],cell[1],float(r+1)/count)
				var u := (l+h)*.5
				var win := minf(1.877,h-l-.61)
				for k in 4:
					var y := BASE+FH*k
					if cell[3]=="blank" or win<.97 or (cell[3]=="entry" and k==0):
						plane(g,l,h,y,y+FH,GU_UKK,"brickw")
					else:
						opening(g,l,h,y,y+FH,u,y+.881,win,1.565,GU_UKK,"brickw",0)
						if j==0 and k==1 and u>.0 and u<11.:
							part(g,Vector3(u,y-.015,.039),h-l,.748,.139,GU_BLUE,"brickw")
				if j==0 and i%3==0:
					part(g,Vector3(l,BASE,.071),.228,H-BASE,.148,GU_UKK,"brickw")
		part(g,Vector3(0,H-.091,.019),width+.071,.739,.146,GU_UKK,"brickw")
		part(g,Vector3(0,H+.604,.073),width+.194,.114,.234,PEWTER,"steel")
		if j<2:
			for side: int in [-1,1]:downpipe(g,side*(w*.5-.243),H+.494)
	var face := frame_at(f,w,d,0)
	flat_cap(outline(b),b.y+H+.24,Color(b.roof))
	# Projecting lobby, square brick pillars, blue terracotta base.
	var lobby := pos(face,1.46,.0,3.51)
	var c := Color("327ca7")
	var sky := Color("2887ab")
	rect(pos(lobby,0,0,-1.722),7.387,3.621)
	part(lobby,Vector3(0,-.872,-1.692),7.591,1.594,3.551,c,"brickw")
	for side: int in [-1,1]:
		var a := pos(lobby,side*3.383,0,-.214)
		part(a,U*.641,.782,3.171,.846,GU_UKK,"brickw")
		part(a,U*3.747,.924,.117,.966,GU_LIGHT,"stone")
		part(a,Vector3(side*.312,.667,-1.759),.227,3.181,2.833,GU_UKK,"brickw")
		window(pos(a,side*.446,1.337,-1.876,side*PI*.5),2.581,1.952,3,1.46,MILK)
		window(pos(lobby,side*2.091,1.27,.0),1.843,2.111,2,1.68,MILK)
		part(lobby,Vector3(side*2.091,.617,-.041),1.86,.697,.166,sky,"sov_folded")
	_gu_wall_plate(lobby,-1.681,1.431,INDIGO)
	part(lobby,Vector3(0,3.368,-1.56),7.962,.561,4.619,sky,"sov_folded")
	part(lobby,Vector3(0,3.916,-1.562),8.09,.076,4.738,GU_LIGHT,"enamel")
	doors(pos(lobby,0,.62,.053),2.33,2.752,2,FRAME,.47,2.174)
	flight(pos(lobby,0,0,.087),3.832,1.011,4,.155,CONCRETE)
	_gu_escape(face,24.7,H+.56)
	_sh_low_door(face,-12.4,GU_BLUE)
	porch_marker(face,"АГАДУЛЛИНА","2",-23.77,3.213)
	inscription(pos(face,-6.11,H-.296,.239),"НЕФТЕАВТОМАТИКА",11.99,.655,INDIGO)
	inscription(pos(face,3.432,H-.296,.239),"УКК",2.69,.728,INDIGO)
	for row in 3:
		var g := pos(face,10.,H-.646+row*.346,.192)
		part(g,Vector3.ZERO,2.278,.16,.253,INDIGO,"enamel")
		part(g,Vector3(-1.183,.0,-.052),.137,.16,.617,INDIGO,"enamel")
		part(g,Vector3(1.183,.0,-.052),.137,.16,.617,INDIGO,"enamel")
	_gu_fence(f,Vector2(-24.4,35.42),Vector2(-2.04,35.39),"gu_lawn")
	_gu_fence(f,Vector2(2.824,35.44),Vector2(9.1,35.52),"gu_lawn")
	_gu_fence(f,Vector2(9.1,35.52),Vector2(23.41,31.72),"gu_lawn")
	_gu_fence(f,Vector2(23.41,31.72),Vector2(28.47,23.1),"gu_lawn")
	_gu_fence(f,Vector2(28.47,23.1),Vector2(28.47,7.62),"gu_lawn")
	for sign_: float in [-1.,1.]:
		var x := .32+sign_*1.789
		_gu_walk_edge(f,Vector2(x,20.13),Vector2(x,35.28),CONCRETE)
		for i in 6:
			plant(f,.36+sign_*(.87+.28*(i%2)),16.13+.386*i,.51,.28+.075*(i%3))
	_gu_gubkin(ground_frame(f,.378,17.126))

func _gu_gubkin(f: Transform3D) -> void:
	# Round, gently tapering whitewashed plinth. Keep the flower bed
	# separate from the hard edging and walking surfaces on all sides.
	rod(f.origin-U*.173,f.origin+U*.068,.919,TAUPE,"stone",24,.881)
	rod(f.origin+U*.058,f.origin+U*.148,.788,CONCRETE,"stone",24,.714)
	rod(f.origin+U*.127,f.origin+U*2.091,.461,Color("d6d4c6"),"stone",26,.393)
	rod(f.origin+U*2.075,f.origin+U*2.104,.391,GU_LIGHT,"stone",26,.384)
	obstacle(f.origin,.647,14)
	if t.restoring:return
	var head := pos(f,0,2.102,0,-.126)
	# Cross sections give the base of the collar, neck, jaw, cheek
	# and upper skull different depths and lateral proportions.
	var rings := [[.0,.343,.215,.015],[.039,.366,.226,.007],[.159,.351,.219,.017],
		[.223,.317,.194,.004],[.256,.259,.173,-.006],[.294,.213,.171,-.028],
		[.35,.17,.162,-.039],[.401,.154,.174,-.029],[.426,.163,.212,.004],
		[.451,.177,.221,.013],[.505,.193,.227,.018],[.565,.226,.218,.019],
		[.648,.243,.232,.0],[.716,.238,.218,-.01],[.782,.244,.234,.0],
		[.837,.232,.224,.011],[.898,.218,.212,.002],[.951,.177,.189,-.011],
		[.987,.112,.118,-.022],[1.003,.036,.051,-.017],[1.006,.002,.003,-.017]]
	var previous := PackedVector3Array()
	const N := 36
	for row in rings.size():
		var points := PackedVector3Array()
		var r: Array=rings[row]
		var y: float = r[0]
		for i in N+1:
			var a := i*TAU/N
			var x: float = sin(a)*r[1]
			var z: float = cos(a)*r[2]+r[3]
			if cos(a)>.0 and y>.408:
				var cheek := exp(-pow((absf(x)-.122)/.058,2.)-pow((y-.628)/.079,2.))
				var eye := exp(-pow((absf(x)-.086)/.047,2.)-pow((y-.713)/.05,2.))
				var chin := exp(-pow(x/.092,2.)-pow((y-.461)/.047,2.))
				z+=.036*cheek-.037*eye+.032*chin
			points.append(head*Vector3(x,y,z))
			if i and row:
				var tone := GU_CAST.darkened(wear.randf_range(.012,.138))
				if y>.81:tone=GU_PATINA
				t.quad("steel",previous[i-1],previous[i],points[i],points[i-1],tone,
					Rect2((i-1.)*.041,y,.041,y-rings[row-1][0]))
		previous=points
	# Modelling in relief keeps the mouth and eyelids legible from the
	# footpath while the profile shows the nose, ears and low collar.
	for s: float in [-1.,1.]:
		var ear := pos(head,s*.229,.632,.001)
		ball(ear.origin,Vector3(.048,.089,.056),GU_CAST,"metal",10,ear.basis)
		ball(ear*Vector3(.024*s,.0,.029),Vector3(.027,.059,.028),GU_PATINA,"metal",9,ear.basis)
		var eye := pos(head,s*.092,.706,.185)
		ball(eye.origin,Vector3(.049,.024,.021),GU_PATINA,"metal",10,eye.basis)
		ball(eye*Vector3(-.005*s,-.003,.012),Vector3(.027,.014,.017),GU_CAST,"steel",10,eye.basis)
		pipe([head*Vector3(s*.021,.747,.222),head*Vector3(s*.092,.758,.218),head*Vector3(s*.172,.728,.173)],.019,GU_PATINA,"steel",7)
		pipe([head*Vector3(s*.006,.568,.259),head*Vector3(s*.069,.56,.243),head*Vector3(s*.115,.54,.202)],.021,GU_PATINA,"steel",8)
		rod(head*Vector3(s*.021,.598,.246),head*Vector3(s*.052,.597,.239),.023,GU_CAST,"steel",7,.015)
		pipe([head*Vector3(s*.196,.303,.087),head*Vector3(s*.12,.201,.205),head*Vector3(s*.009,.019,.24)],.029,GU_PATINA,"metal",7)
		rod(head*Vector3(s*.251,.232,.131),head*Vector3(s*.12,.194,.211),.033,GU_CAST,"metal",7)
	rod(head*Vector3(0,.761,.217),head*Vector3(0,.605,.278),.024,GU_CAST,"steel",10,.041)
	ball(head*Vector3(0,.6,.274),Vector3(.037,.028,.032),GU_CAST,"metal",10,head.basis)
	ball(head*Vector3(0,.524,.245),Vector3(.072,.017,.024),GU_CAST,"steel",10,head.basis)
	for j in 24:
		var a := TAU*j/24.
		var y := .812+.062*cos(a)
		var p := pos(head,.194*sin(a),y,.202*cos(a)-.013)
		ball(p.origin,Vector3(.064,.091,.053),GU_PATINA.lightened(wear.randf_range(.0,.074)),"metal",8,p.basis)
