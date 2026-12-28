extends "res://game/streets/vahitova_gubkina_health.gd"
## Training campus, glazed first-floor link and the brick hotel on
## Agadullina. The link leaves the actual yard entrance traversable.
const GU_RUBY := Color("a96d51")
const GU_CARBON := Color("5e554d")
const GU_LIME := Color("c2b59b")

func _gu_dorm(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BASE := .578
	const FH := 3.008
	const H := BASE+5.*FH
	var beige := Color("b7a07c")
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var layout := []
		var span := 3.366
		if j==0:
			for u: float in [-26.5,-11.8,2.28,11.44,17.35]:layout.append([u,2.788,"entry"])
			for u: float in [-18.89,21.94]:layout.append([u,4.527,"glass"])
		elif j==3:
			layout=[[-4.769,5.09,"open"],[-.011,4.43,"blank"]]
		elif j==2:
			layout=[[.0,6.21,"blank"]]
		watertable(g,width,BASE,Color("7795a2"))
		var bays := _slot_plan(width,layout,span)
		for index in bays.size():
			var cell: Array=bays[index]
			var l: float=cell[0]
			var r: float=cell[1]
			var u: float=cell[2]
			var tag: String=cell[3]
			for k in 5:
				var y := BASE+FH*k
				var tint := GU_LIGHT if k==0 and j==0 and absf(u)<10. else beige
				if tag=="blank" or (tag=="entry" and k==0) or r-l<1.46 or (tag=="glass" and k==0 and u<0.):
					plane(g,l,r,y,y+FH,tint,"brickw")
				elif tag=="open" and k:
					plane(g,l,r,y,y+FH,GU_CARBON,"brickw",-.411)
					part(g,Vector3(u,y,.037),r-l,.832,.164,GU_IVY,"sov_folded")
					part(g,Vector3(u,y+FH-.144,.047),r-l+.021,.153,.279,GU_LIGHT,"stone")
					for s: float in [-1.,1.]:part(g,Vector3(u+s*(r-l-.18)*.5,y,-.228),.18,FH,.534,beige,"brickw")
				elif tag=="glass" and k:
					var gallery := pos(g,u,y,.0)
					plane(g,l,r,y,y+FH,GU_CARBON,"brickw",-.168)
					balcony(gallery,r-l-.075,Color("b1a58d"),"aluminium",k==4,.832,FH)
					part(g,Vector3(u,y+.836,.973),r-l,.087,.181,IVORY,"steel")
				else:
					opening(g,l,r,y,y+FH,u,y+.742,minf(1.692,r-l-.446),1.435,tint,"brickw",0)
				if k==4 and j<2:
					part(g,Vector3(u,H+.38,.083),.257,.16,.058,GU_STONE,"enamel")
			if index%7==3 and j<2:ac(pos(g,u,6.112,.084))
		part(g,Vector3(0,H-.076,.041),width+.11,.926,.131,beige,"brickw")
		part(g,Vector3(0,H+.843,.047),width+.254,.126,.184,GU_CARBON,"metal")
		if j<2:
			for x: float in [-31.27,.13,31.42]:downpipe(g,x,H+.686)
	flat_cap(outline(b),b.y+H+.731,Color(b.roof))
	var a := frame_at(f,w,d,0)
	# The parcel counter is below the left bank of bronze balconies.
	# Both end-on photographs put the white training rooms between the
	# two banks and the long blue fascia against the right one.
	for u: float in [-26.5,-18.89,-11.8,2.28,11.44,17.35]:
		var door := pos(a,u,0,.118)
		if u== -18.89:
			flight(door,3.957,1.128,2,.146,CONCRETE,false)
			doors(pos(door,.971,.292,.061),1.558,2.343,2,FRAME,.418,2.038)
			window(pos(door,-.927,.823,.055),1.477,1.647,2,1.253,FRAME)
			shop_strip(pos(door,0,3.137,.448),5.739,.762,"OZON",Color("923784"),IVORY)
			var flag := pos(door,-1.827,2.532,.556,-PI*.5)
			part(flag,Vector3.ZERO,.741,.692,.187,Color("b02d7a"),"enamel")
			letters("OZON",pos(flag,0,.337,.099),.653,.236,IVORY,.017)
		elif u==11.44:
			entry(door,2.62,GU_BLUE,3,1.664,IVORY,true,.0,false,1.66)
		elif u==2.28 or u==17.35:
			flight(door,2.547,1.311,2,.146,CONCRETE,false)
			doors(pos(door,0,.292,.061),1.741,2.381,2,FRAME,.418,2.038)
		else:_sh_low_door(a,u,PEWTER)
	part(a,Vector3(10.49,3.081,.19),17.84,.867,.409,Color("406d99"),"sov_folded")
	inscription(pos(a,10.43,3.544,.447),"УЧЕБНЫЙ ЦЕНТР",13.71,.557,IVORY)
	part(a,Vector3(2.48,4.493,.126),7.839,.851,.211,Color("368357"),"enamel")
	part(a,Vector3(-13.764,2.993,.158),4.231,.812,.251,Color("3e775d"),"enamel")
	for i in 3:
		part(a,Vector3(-13.863,3.141+i*.173,.289),3.158 if i<2 else 1.793,.053,.019,MILK,"enamel")
	porch_marker(a,"АГАДУЛЛИНА","4",14.29,2.841)
	for u: float in [-30.3,-14.5,4.53,26.99]:
		plant(f,u,12.827,.847,.691)

func _gu_link(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BOTTOM := 3.741
	const H := 3.687
	part(f,U*BOTTOM,w+.074,.281,d+.11,GU_CARBON,"stone")
	part(f,U*(BOTTOM+H-.124),w+.211,.191,d+.253,GU_STONE,"metal")
	for j in 2:
		var g := frame_at(f,w,d,j)
		_gu_wall(g,w,BOTTOM+.238,H-.239,1,GU_LIME,"brickw",[],3.46,2.458,1.593,3)
		part(g,Vector3(0,BOTTOM+.131,.0),w+.032,.264,.098,GU_LIME,"brickw")
		# The elevated volume has no ground-level collision.
		t.rail(Town.v2(g*Vector3(-w*.5,0,0)),Town.v2(g*Vector3(w*.5,0,0)),
			f.origin.y+BOTTOM-.46,f.origin.y+BOTTOM+H+.167)
	for x: float in [-10.17,10.17]:
		var p := pos(f,x,.0,.0)
		part(p,-U*1.916,.544,BOTTOM+1.914,d-.255,GU_LIME,"brickw")
		rect(p,.556,d-.252)
		for sign_: float in [-1.,1.]:
			rod(p*Vector3(.0,BOTTOM-1.42,sign_),p*Vector3(-signf(x)*1.322,BOTTOM-.017,sign_),.117,GU_CARBON,"steel",7)

func _gu_rubin(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BASE := .645
	const FH := 3.224
	const H := BASE+FH*3.
	var sandstone := Color("c2b299")
	var apricot := Color("a36c51")
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(g,width,BASE,GU_RUBY,"brickw")
		if j==0:
			# Regular brick piers and recessed reddish spandrels are a
			# continuous rhythm across all three floors, including the café.
			var bays := _slot_plan(w,[[-13.313,3.527,"entry"],[2.376,3.433,"entry"]],3.426)
			for i in bays.size():
				var cell: Array = bays[i]
				var l: float=cell[0]
				var r: float=cell[1]
				var u: float=cell[2]
				for k in 3:
					var y := BASE+k*FH
					if (cell[3]=="entry" and k==0) or r-l<1.664:
						plane(g,l,r,y,y+FH,apricot,"brick")
					else:
						opening(g,l,r,y,y+FH,(l+r)*.5,y+.765,minf(2.248,r-l-.993),
							1.788,apricot,"brick",0)
				part(g,Vector3(l,BASE,.076),.956,H-BASE,.359,sandstone,"brickw")
				if i%2==1:ac(pos(g,l,8.5,.257))
			for x: float in [-w*.5+.478,w*.5-.478]:
				part(g,Vector3(x,BASE,.067),.925,H-BASE,.377,sandstone,"brickw")
		else:
			var layout := [[.0,4.373,"blank"]] if j==2 else []
			_gu_wall(g,width,BASE,FH,3,sandstone,"brickw",layout,3.547,1.773,1.822,0)
		var lip := pos(g,0,H-.224,.277).rotated_local(Vector3.RIGHT,.164)
		part(lip,Vector3.ZERO,width+.815,1.144,.331,Color("a99d90"),"sov_folded")
		part(lip,U*1.107,width+1.039,.094,.405,GU_LIGHT,"steel")
		if j<2:downpipe(g,width*.5-.427,H-.178)
	flat_cap(outline(b),b.y+H+.811,Color(b.roof))
	var face := frame_at(f,w,d,0)
	var cafe := pos(face,-13.31,0,.255)
	flight(cafe,2.247,.897,3,.157,CONCRETE)
	doors(pos(cafe,.0,.471,.061),1.712,2.224,2,IVORY,.436,1.994)
	entry(pos(face,2.373,0,.227),4.821,GU_CARBON,4,2.106,GU_CARBON,true,.0,true,2.315)
	part(face,Vector3(-16.361,2.426,.312),1.172,6.87,.238,GU_CARBON,"metal")
	for i in 5:
		letters("ОТЕЛЬ"[i],pos(face,-16.357,8.45-i*1.249,.476),.846,.986,GU_LIGHT,.081)
	inscription(pos(face,2.315,6.613,.41),"РУБИН",6.43,.991,IVORY)
	inscription(pos(face,-9.957,3.556,.437),"КАФЕ   БӘХЕТЛЕ",9.952,.733,IVORY)
	porch_marker(face,"АГАДУЛЛИНА","6",-16.3,1.799,.494)
	for u: float in [-7.3,-4.75,.721,5.202,8.976]:plant(f,u,11.49,1.032,.614)

func _gu_rubin_annex(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	var c := Color("a65739")
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var layout := [[3.23,2.74,"entry"]] if j==1 else []
		# A blank lower storey under three rows of windows, the panorama of 2025.
		watertable(g,width,2.05,c,"brick")
		_gu_wall(g,width,2.05,2.72,3,c,"brick",layout,2.391,1.288,1.342,0)
		if j==1:_sh_low_door(g,3.23,GU_STONE)
		if j==0:porch_marker(g,"АГАДУЛЛИНА","6А",-4.46,2.087)
		downpipe(g,-width*.5+.292,10.1)
	roof(f,w,d,10.17,3.35,Color("2f86cf"))

func _gu_training(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BASE := .807
	const FH := 3.478
	const H := BASE+3.*FH
	rect(f,w,d)
	var buff := Color("d2c19f")
	var red := Color("b37953")
	# Low entry between the two wings. The long roof and the dark
	# parapet stop at the perpendicular pedestrian connection.
	for k in 3:
		var l := [-w*.5,-4.813,5.472] as Array
		var r := [-4.813,5.472,w*.5] as Array
		var centre := .5*float(l[k]+r[k])
		var width: float = r[k]-l[k]
		var volume := pos(f,centre,0,0)
		var floors := 2 if k==1 else 3
		var h := BASE+floors*FH
		for j in 4:
			if j==2 and k==1 or j==3 and k==1:continue
			var g := frame_at(volume,width,d,j)
			var span := width if j<2 else d
			watertable(g,span,BASE,Color("766954"))
			var layout := [[1.576-centre,3.812,"entry"]] if j==0 and k==1 else []
			if j==0 and k!=1:
				var bays := _slot_plan(span,layout,3.63)
				for piece: Array in bays:
					var a: float=piece[0]
					var b0: float=piece[1]
					var x: float=piece[2]
					for step in floors:
						var y := BASE+step*FH
						opening(g,a,b0,y,y+FH,x,y+.813,minf(b0-a-1.07,2.137),1.877,red,"brick",3)
					part(g,Vector3(a,BASE,.093),.889,h-BASE,.276,buff,"brickw")
			elif j==2 and k==2 or j==3 and k==0:
				plane(g,-span*.5,span*.5,BASE,h,buff,"brickw")
			else:
				_gu_wall(g,span,BASE,FH,floors,buff,"brickw",layout,3.782,1.874,1.944,3)
			part(g,Vector3(0,h-.111,.146),span+.212,1.196,.412,GU_CARBON,"sov_folded")
		part(volume,U*(h+.922),width+.17,.161,d+.29,GU_STONE,"metal")
	var a := frame_at(f,w,d,0)
	var door := pos(a,1.585,0,.163)
	entry(door,4.774,GU_STONE,5,2.014,IVORY,true,.0,true,2.48)
	pediment(pos(door,0,3.663,2.411),5.381,1.042,2.798,GU_LIGHT,GU_CARBON)
	shop_strip(pos(door,.0,3.647,2.455),4.787,.568,"УКК",IVORY,BLUE)
	shop_strip(pos(door,-2.131,2.85,.108),1.218,.387,"КОРПУС 3",INDIGO,MILK)
	shop_strip(pos(a,21.41,H-3.68,.288),32.114,.918,"УЧЕБНЫЙ ЦЕНТР    НЕФТЕАВТОМАТИКА",INDIGO,IVORY)
	porch_marker(a,"АГАДУЛЛИНА","2/3",-4.1,2.99,.274)
