extends "res://game/streets/avenues_stepnaya_market.gd"
## Two L-shaped blocks on the tile boundary and the southern half
## of Stepnaya. Wall coordinates and stair positions come from the map.

const PALE_CLAY := Color("cebda5")
const TEAL := Color("286a7b")
const BEIGE := Color("dbc896")
const SILL := Color("c9c6bb")
const BAKED := Color("af6a4e")
const DEEP_BLUE := Color("274d90")
const STRIPE := Color("768b8b")


func design() -> void:
	pitched=false
	storey=2.893
	base=.82
	finish="brickw"
	wall_color=Color("c9bdae")
	plinth=Color("676565")
	balcony=DEEP_BLUE
	band=FOG
	match site:
		"S1a","M35":
			wall_color=Color("c5b8a4")
			plinth=Color("1f6171") if site=="S1a" else Color("8c857c")
			base=.969
		"S1","S3":
			wall_color=Color("c8b699") if site=="S1" else Color("d0c0a3")
			plinth=Color("5d554e")
			base=.763
			storey=2.775
		"S7":
			wall_color=Color("8fbfc1")
			finish="plaster"
			balcony=TEAL
			base=.96
		"S9":
			wall_color=Color("beb39e")
			plinth=TEAL
		"S11":
			wall_color=Color("c6b7a3")
			base=1.029
		"U3","U5":
			wall_color=Color("c8c0af")
			plinth=Color("806f60")
		"O6","O6a":
			wall_color=Color("cdbda7")
			plinth=Color("913e3e")
			base=1.537
		"S17","S19","S19a":
			finish="plaster"
			base=.826
			wall_color=BEIGE
			plinth=Color("6b5c53")
			balcony=Color("e2d8be")
		"S15","gym","lyceum":
			school_design()
		"gem","meat","kiosk","S23a":
			store_design()


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	if site in ["S15","gym","lyceum"]:
		school_elevation(f,w,side,primary)
		return
	if site in ["gem","meat","kiosk","S23a"]:
		store_elevation(f,w,side)
		return
	if site=="O6a" and (side==3 or (side in [0,2] and w<35.) or (side==1 and (w<10. or w>14.))):
		# The shops at the south end have their own single storey
		# foundation. Only the northern bar is a block of flats.
		universal_wall(f,w,side)
		return
	masonry(f,w)
	if site in ["O6","O6a"]:
		plane(pos(f,0.,-.413,.018),w,base+.287,Color(plinth,.55),"av_skin")
	if not stairs.is_empty():
		if site in ["S1","S3"]:
			_shop_yard(f,w,stairs)
		elif site=="U3":
			_suvorova_entry(f,w,stairs)
		else:
			stair_bays(f,w,stairs)
			_yard_trim(f,w,stairs)
		return
	if w<4.64:return
	if site in ["S1a","M35"]:
		_corner_block(f,w,side)
	elif site in ["S1","S3"]:
		if side==0:
			_main_run(f,w,8,1)
			pipes(f,w)
		else:
			short_shop_wall(f,w,side)
	elif site=="S7":
		_turquoise(f,w,side)
	elif site=="S9":
		_step_corner(f,w,side)
	elif site=="S11":
		_brick_cross(f,w,side)
	elif site in ["U3","U5"]:
		_suvorova(f,w,side)
	elif site in ["O6","O6a"]:
		_koshevogo(f,w,side)
	else:
		_yellow(f,w,side)


func cap() -> void:
	if site in ["S15","gym","lyceum"]:
		school_roof()
	elif site in ["meat","gem","kiosk","S23a","O6a"]:
		store_roof()
	else:
		super.cap()


func _yard_trim(f: Transform3D,w: float,stairs: Array) -> void:
	pipes(f,w,.397)
	for i in stairs.size():
		var x:=float(stairs[i])
		var col:=Color("51605e") if site in ["S7","S19","S19a"] else Color("754f44")
		var hood:=pos(f,x,2.823,.798).rotated_local(R,.153)
		part(hood,Vector3.ZERO,2.846,.117,1.904,col,"metal")
		part(hood,Vector3(.0,-.076,.912),2.87,.099,.071,col.darkened(.24),"enamel")
		if i==0:
			number(pos(f,x-1.383,2.013,.145))
		if i%2==1 or site=="O6a":
			t.blocks.add(4,pos(f,x+1.068,base+storey*2.-.017,.249))


func _shop_yard(f: Transform3D,w: float,stairs: Array) -> void:
	# Two doors bracket a mirrored pair of apartment windows. The
	# balcony dividing lines are offset from the gas risers below.
	var copper:=Color("6a473e")
	gas(f,w,3.126,Color("cca24a"))
	for i in stairs.size():
		var x:=float(stairs[i])
		var door:=pos(f,x,.0,.093)
		stair(door)
		part(door,Vector3(.0,.137,.129),1.221,2.266,.071,copper,"enamel")
		part(door,Vector3(.135,.192,.191),.773,2.114,.042,copper.lightened(.058),"metal")
		part(door,Vector3(-.111,.934,.243),.059,.311,.097,IRON,"steel")
		var hood:=pos(door,.0,2.894,.821).rotated_local(R,.203)
		part(hood,Vector3.ZERO,2.984,.097,2.132,copper,"metal")
		part(hood,Vector3(.0,-.176,1.039),3.041,.216,.122,Color(copper,.55),"av_skin")
		for s: float in [-1.,1.]:
			rod(door*Vector3(1.191*s,2.051,.114),door*Vector3(1.191*s,2.631,1.422),.037,copper,"steel",6)
		for k in range(1,floors):room(f,x,k,1.22,-.297)
		if i==0:number(pos(f,x-1.322,1.971,.094))
	# Keep the longer stretches at both ends plain, as in the
	# oblique photographs of the two end shops.
	for i in stairs.size()+1:
		var left:=-w*.5+.356 if i==0 else float(stairs[i-1])+1.664
		var right:=w*.5-.356 if i==stairs.size() else float(stairs[i])-1.664
		var m:=maxi(1,roundi((right-left)/2.975))
		var pair:=i>0 and i<stairs.size() and i%2==0
		for j in m:
			var x:=lerpf(left,right,(j+.5)/m)
			var wide:=j==1 or j==m-2
			room(f,x,0,1.893 if wide else 1.335)
			if (j+2*i)%5==1:_bars(f,x,1.884 if wide else 1.324)
			if pair and wide:continue
			for k in range(1,floors):
				room(f,x,k,1.94 if wide else 1.341)
		if pair:
			for side_: float in [-1.,1.]:
				var mid:=(right+left)*.5
				_bank(f,mid+1.553*side_,2.997,.989,i+int(side_),1)
		if i in [3,6]:t.blocks.add(4,pos(f,(left+right)*.5,base+2.*storey+.12,.218))
	pipes(f,w,.591)


func _bars(f: Transform3D,x: float,width: float) -> void:
	var y:=base+.746
	var metal:=Color("6c6960")
	for j in 8:
		part(f,Vector3(x+width*(j/7.-.5),y,.179),.019,1.557,.028,metal,"steel")
	for h: float in [.29,1.267]:
		part(f,Vector3(x,y+h,.185),width+.032,.031,.029,metal,"steel")


func _bank(f: Transform3D,x: float,w: float,depth: float,n: int,start:=0) -> void:
	# Renovations are local to each apartment. Preserve the blue,
	# white and unpainted banks, including occasional bare top rails.
	for k in range(start,floors):
		var code:=posmod(5*k+11*n+int(house.id),23)
		var c:=balcony
		if code in [0,2,7,9,10,14,18,21]:c=Color("d4d3ca")
		elif code in [3,6,16]:c=Color("787976")
		elif code==11:c=Color("865e49")
		elif code==20:c=Color("416c66")
		if site in ["S1","S3"] and code%3==2:c=SILL
		var style:=2 if code in [3,6,8,11,16,19] else (1 if code%3==0 else 0)
		loggia(pos(f,x,base+k*storey,.016),w,c,depth,style)


func _main_run(f: Transform3D,w: float,count: int,start:=0) -> void:
	var span:=(w-.312)/count
	for j in count:
		var unit:=pos(f,(j+.5-.5*count)*span,.0,.0)
		var s:=1. if j%2==0 else -1.
		_bank(unit,-.141*s*span,3.063,.878,j,start)
		for k in floors:
			room(unit,-.377*s*span,k,1.62)
			room(unit,.088*s*span,k,1.494)
			room(unit,.296*s*span,k,1.972)
			if k<start:room(unit,-.141*s*span,k,2.052)
		if j%4==0:t.blocks.add(4,pos(unit,.088*s*span,base+storey*2.,.198))
	service(f,w,count)


func _corner_block(f: Transform3D,w: float,side: int) -> void:
	# Western approach to Stepnaya 1A. The shorter return of 35 is
	# visible left of the courtyard gate, the north end of 1A right.
	if side==1 or side==2:
		if site=="S1a" and side==1:
			var sand:=Color("c8af88")
			plane(pos(f,0.,base,.048),w,height-base-.2,sand,"cassette")
			plane(pos(f,0.,base+3.06*storey,.072),w,.688*storey,SKY,"cassette")
			for s: float in [-1.,1.]:
				part(f,Vector3(s*(w*.5-.109),base,.116),.279,height-base-.193,.161,SILL,"enamel")
		else:
			ends(f,w,1)
		return
	var count:=5 if side==0 else 3
	var stretch:=(w-.684)/count
	for k in count:
		var mid:=pos(f,(k+.5-count*.5)*stretch,.0,.0)
		var sign_:=1. if k%2==0 else -1.
		var panel_w:=clampf(stretch*.371,4.192,6.042)
		var x:=-sign_*(.5*stretch-.5*panel_w-.19)
		_bank(mid,x,panel_w,.692,k*2+1)
		_bank(mid,sign_*stretch*.208,3.083,1.012,k*2)
		for j in floors:
			room(mid,.003*stretch,j,1.314)
			room(mid,.404*stretch*sign_,j,1.204)
		if k>0:
			part(mid,Vector3(-.5*stretch,base,.046),.131,height-base-.152,.185,SILL,"brickw")
	number(pos(f,.5*w-.671,2.363,.11))
	pipes(f,w,.193)


func _turquoise(f: Transform3D,w: float,side: int) -> void:
	if side!=0:
		plane(pos(f,0.,base,.033),w,height-base-.137,Color("b1cdc4"),"plaster")
		if side==3:
			for k in floors:room(f,2.673,k,1.183)
		return
	# Four broad full-height banks. Each apartment has two or three
	# windows recessed visually into darker vertical panels.
	var span:=(w-.234)*.25
	for j in 4:
		var q:=pos(f,(j-1.5)*span,.0,.0)
		var x:=-3.088 if j%2==0 else 2.754
		if j==2:x=-2.3
		var bw:=6.532
		for s: float in [-1.,1.]:
			part(q,Vector3(x+s*(bw*.5+.114),-.28,.312),.263,height+.134,.895,wall_color,"plaster")
		for k in floors:
			var c:=TEAL.darkened(.035*((k+j*3)%4))
			loggia(pos(q,x,base+k*storey,.016),bw,c,.763,3 if k==3 and j==2 else 0)
			if (j*7+k)%6==1:t.blocks.add(4,pos(q,x-2.565,base+k*storey+.147,1.017))
		for a in [-6.941,-4.06,-.915,1.959,5.08,7.233]:
			if absf(a-x)<bw*.5+1.027:continue
			plane(pos(q,a,base,.031),1.33,height-base-.274,STRIPE,"plaster")
			for k in floors:room(q,a,k,1.213)
		part(q,Vector3(x,height-.252,.35),bw+.349,.131,1.123,WHITE,"enamel")
	number(pos(f,-w*.5+.42,2.42,.164))


func _step_corner(f: Transform3D,w: float,side: int) -> void:
	if side==0:
		var count:=3 if w>30. else 1
		var span:=w/count
		for j in count:
			var mid:=pos(f,(j+.5-count*.5)*span,.0,.0)
			var x:=1.818 if j%2==0 else -1.818
			var width:=5.33 if j!=1 else 3.129
			_bank(mid,x,width,.911,2+j)
			for k in floors:
				room(mid,-x*1.35,k,1.312)
				if w>30. and j!=0:room(mid,-x*2.634,k,1.318)
			for s: float in [-1.,1.]:
				part(mid,Vector3(x+s*(width*.5+.126),base,.388),.233,height-base-.231,.886,SILL,"brickw")
		if w>30.:number(pos(f,-.5*w+.7,2.32,.132),true)
	else:
		ends(f,w,2 if side==2 else 1)
		pipes(f,w,.266)


func _brick_cross(f: Transform3D,w: float,side: int) -> void:
	if side==0:
		for s: float in [-1.,1.]:
			_bank(f,s*(w*.5-3.521),6.172,.748,int(4+s))
			_bank(f,s*7.975,3.18,1.066,int(7+s))
			for k in floors:
				room(f,s*2.182,k,1.341)
				if k in [1,3]:t.blocks.add(4,pos(f,s*3.411,base+k*storey+.23,.196))
		part(f,Vector3(.0,base+2.628*storey,.024),.832,3.289*storey,.106,BAKED,"brick")
		part(f,Vector3(.0,base+4.693*storey,.024),9.475,.546,.116,BAKED,"brick")
		number(pos(f,10.64,3.056,.241))
		return
	# The brick cross on each gable has a wider middle step and a
	# pronounced return. The opening at the foot is on the north end.
	var clay:=Color("ae6c50")
	var y:=base+storey*.955
	for s: float in [-1.,1.]:
		part(f,Vector3(s*w*.34,y,.043),w*.192,storey*4.116,.132,clay,"brick")
		part(f,Vector3(s*w*.173,y,.043),w*.145,storey*2.953,.119,clay,"brick")
	part(f,Vector3(.0,y+3.424*storey,.164),w*.885,1.227,.238,PALE_CLAY,"brickw")
	part(f,Vector3(.0,y,.147),w*.153,4.027*storey,.222,PALE_CLAY,"brickw")
	if side==1:
		canopy(pos(f,1.574,2.798,.14),4.12,1.553,.855,Color("536579"))
		for j in 3:room(f,.179+(j-1)*1.043,0,.785)


func _suvorova_entry(f: Transform3D,w: float,stairs: Array) -> void:
	stair_bays(f,w,stairs)
	_yard_trim(f,w,stairs)
	var x:=-.29
	var pale:=Color("dbdad2")
	for s: float in [-1.,1.]:
		var place:=pos(f,x+2.648*s,.0,.217)
		doors(pos(place,0.,.29,.0),1.428,2.292,2,FRAME)
		flight(place,2.364,.751,2,.146,GRIT,false)
		part(place,Vector3(0.,2.625,.572),3.089,.394,1.213,pale,"metal")
		var trim:=Color("375989") if s<0. else Color("95384d")
		part(place,Vector3(.0,2.646,1.189),3.042,.361,.088,trim,"enamel")


func _suvorova(f: Transform3D,w: float,side: int) -> void:
	if side==2:
		_main_run(f,w,4 if site=="U5" else 3)
		return
	if side==1 and site=="U5":
		_bank(f,4.076,3.898,.816,9)
		for k in floors:
			room(f,-4.26,k,1.326)
			room(f,-.613,k,1.362)
		number(pos(f,-5.641,2.405,.128))
	elif side==3 and site=="U3":
		_bank(f,.227,3.718,.853,6)
		for s: float in [-1.,1.]:
			for j in 3:
				var x:=s*(2.876+j*1.197)
				part(f,Vector3(x,base+.7,.041),.452,height-base-1.212,.139,BAKED,"brick")
				for k: int in [1,3,5]:
					var y:=base+k*storey+j*.418
					part(f,Vector3(x-s*.485,y,.061),1.177,.328,.148,BAKED,"brick")
		number(pos(f,5.764,2.417,.124),true)
	else:ends(f,w,2)


func _koshevogo(f: Transform3D,w: float,side: int) -> void:
	if side==1 or side==3:
		ends(f,w,2)
		return
	var count:=8 if site=="O6" else 6
	var span:=(w-.45)/count
	for i in count:
		var q:=pos(f,(i+.5-.5*count)*span,.0,.0)
		var s:=1. if i%2==0 else -1.
		_bank(q,s*4.993,5.579,.638,2*i+1)
		_bank(q,-s*4.341,3.111,.999,2*i)
		for k in floors:
			room(q,s*.938,k,1.347)
			room(q,-s*1.432,k,1.295)
			room(q,-s*6.993,k,1.411)
		if i%3==1:t.blocks.add(4,pos(q,-s*1.43,base+3.*storey,.204))
	pipes(f,w,.222)
	number(pos(f,-w*.5+.572,2.454,.122))


func _yellow(f: Transform3D,w: float,side: int) -> void:
	if side==1 or side==3:
		if side==3:ends(f,w,1)
		return
	var count:=9 if site=="S19" else 5
	var span:=(w-8.8)/count
	for i in count:
		var q:=pos(f,(i+.5-count*.5)*span,.0,.0)
		var width:=6.237
		for s: float in [-1.,1.]:
			var x:=s*(.5*width+.124)
			part(q,Vector3(x,-.48,.382),.244,height+.321,.948,BEIGE,"plaster")
		for k in floors:
			var c:=Color("e2ded1") if (k*2+i)%4!=0 else Color("d1b987")
			loggia(pos(q,.0,base+k*storey,.012),width,c,.776,1 if k==3 and i%2 else 0)
		if i<count-1:
			for j in 2:
				var x:=span*.5+(j-.5)*2.192
				plane(pos(q,x,base,.029),1.427,height-base-.2,Color("bdb69c"),"plaster")
				for k in floors:room(q,x,k,1.236)
		part(q,Vector3(.0,height-.197,.432),width+.52,.124,1.047,roof_color,"metal")
	for s: float in [-1.,1.]:
		for j in 3:
			var x:=s*(w*.5-1.175-j*2.203)
			plane(pos(f,x,base,.029),1.454,height-base-.223,Color("c8bfa1"),"plaster")
			for k in floors:room(f,x,k,1.246)
	number(pos(f,w*.5-2.238,2.357,.141))
	pipes(f,w,.203)
