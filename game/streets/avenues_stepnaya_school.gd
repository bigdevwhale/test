extends "res://game/streets/avenues_flats.gd"
## Lyceum No. 12 and kindergarten No. 10. The two school buildings
## are joined by a roofed corridor set well back from the north gate.

const Hipped = preload("res://game/streets/belinskogo_base.gd")
const CLAY_TILE := Color("a75648")
const SCHOOL_RED := Color("b23a35")
const SCHOOL_GOLD := Color("e2ad4a")
const SCHOOL_BLUE := Color("5089a1")
const SCHOOL_WHITE := Color("d9d4c8")
const GARDEN := Color("3c6b59")


func step_origin() -> Transform3D:
	var r: Array=house.rect
	return Transform3D(Basis(U,-float(r[4])),Vector3(r[0],house.y,r[1]))


func hipped(f: Transform3D,w: float,d: float,rise: float,c: Color) -> void:
	var maker:=Hipped.new(t,range_end)
	maker.shed_roof(f,w,d,rise,c)


func school_design() -> void:
	base=.871
	finish="cassette"
	wall_color=Color("dfd6bf")
	plinth=Color("5b5149")
	storey=3.423
	if site=="S15":
		base=.956
		finish="av_skin"
		wall_color=Color("cab7aa")
		wall_color.a=.174
		plinth=Color("988574")
		storey=3.34


func school_elevation(f: Transform3D,w: float,side: int,primary: bool) -> void:
	masonry(f,w)
	if site=="S15":
		_childcare(f,w,side,primary)
		return
	if w<5.:return
	var wall_top:=height-base-.329
	# On the gym, high windows are on the side facing the gate;
	# on the school the broad window bands turn around the court.
	var closed:=(site=="gym" and side in [0,3]) or (site=="lyceum" and side==3 and w<17.)
	if closed:
		for s: float in [-1.,1.]:
			var x:=s*w*.301
			plane(pos(f,x,base,.061),2.271,wall_top,SCHOOL_GOLD,"cassette")
			plane(pos(f,x+s*1.721,base,.06),1.167,wall_top,SCHOOL_RED,"cassette")
		pipes(f,w)
		return
	var count:=maxi(1,roundi((w-.917)/3.447))
	var span:=(w-.849)/count
	var entrance:=site=="lyceum" and ((side==3 and w>18.8) or (side==0 and w<7.8))
	for i in count:
		var x:=(i+.5-.5*count)*span
		var tint:=SCHOOL_RED if i%3!=1 else SCHOOL_GOLD
		if i==0 or i==count-1:
			plane(pos(f,x,base,.064),span-.143,wall_top,SCHOOL_GOLD,"cassette")
			plane(pos(f,x+.018,base,.089),span*.653,wall_top,SCHOOL_RED,"cassette")
			if count>3:continue
		for k in floors:
			var y:=base+k*storey
			if entrance and absi(i-count/2)<1 and not k:continue
			plane(pos(f,x,y,.048),span-.148,.791,tint,"cassette")
			window(pos(f,x,y+.842,.093),span-.481,2.025,3,1.385,FRAME)
			plane(pos(f,x,y+2.993,.051),span-.172,.423,tint,"cassette")
		part(f,Vector3(x-.5*span,base,.065),.134,wall_top,.214,SCHOOL_WHITE,"enamel")
	if entrance:
		var sx:=.5*span if count%2==0 else .0
		var q:=pos(f,sx,.0,.227)
		doors(pos(q,.0,.868,.0),2.816,2.768,3,FRAME,.314,2.269)
		flight(q,4.163,1.56,6,.145,GRIT)
		part(q,Vector3(.0,3.713,1.287),4.592,.197,2.841,SCHOOL_RED,"enamel")
		entry_light(q,.0,3.681,1.715)
		letters("ЛИЦЕЙ № 12",pos(q,.0,3.814,2.72),2.571,.134,WHITE)
	pipes(f,w,.278)


func _childcare(f: Transform3D,w: float,side: int,primary: bool) -> void:
	part(f,Vector3(.0,height-.229,.099),w+.242,.133,.235,CLAY_TILE,"enamel")
	if w<5.:return
	var count:=maxi(1,roundi(w/3.876))
	var span:=w/count
	for i in count:
		var x:=(i+.5-.5*count)*span
		if side==0 and primary and i==0:continue
		if side==0 and not primary and i==count-1:continue
		for k in 2:
			window(pos(f,x,base+.703+k*storey,.052),2.394,1.822,3,1.27,FRAME)
		part(f,Vector3(x,base+2.689,.059),2.516,1.227,.133,Color("c4b4a1"),"brickw")
		# Stepped diamonds assembled from red square tiles.
		for j in 5:
			var narrow:=1.-.387*absf(j-2)
			part(f,Vector3(x,base+2.892+.177*j,.147),.72*narrow,.179,.033,CLAY_TILE,"brick")
	if side==0 and not primary:
		var q:=pos(f,w*.5-2.938,.0,.224)
		part(q,Vector3(0.,-.119,.191),5.622,3.839,.379,Color("916f62"),"av_skin")
		part(q,Vector3(.0,3.589,1.137),5.879,.244,2.415,Color("b19c8f"),"av_skin")
		for s: float in [-1.,1.]:
			doors(pos(q,1.231*s,.941,.434),1.311,2.293,2,IRON,.917,1.875)
		flight(pos(q,.0,.0,.489),5.769,1.537,6,.157,Color("ab4436"),false)
		window(pos(q,.0,5.01,.316),3.161,1.576,4,1.229,FRAME)
		for s: float in [-1.,1.]:
			var a:=q*Vector3(2.718*s,.927,.579)
			var b:=q*Vector3(2.718*s,.927,2.213)
			var c:=q*Vector3(2.718*s,.163,3.87)
			for p: Vector3 in [a,b,c]:rod(p,p+U*.89,.034,CLAY_TILE,"enamel",7)
			for j in 8:
				var p:=b.lerp(c,j/8.)
				rod(p,p+U*.88,.018,CLAY_TILE,"enamel",6)
			pipe([a+U*.89,b+U*.89,c+U*.89],.04,CLAY_TILE,"enamel")
			t.rail(Town.v2(a),Town.v2(c))
		number(pos(q,2.27,2.352,.426))
		entry_light(q,.0,3.56,1.19)
	pipes(f,w,.323)


func school_roof() -> void:
	var f:=step_origin()
	if site=="S15":
		horizontal(float(house.y)+height,roof_color)
		_child_yard()
		return
	if site=="gym":
		hipped(pos(f,.0,height,.0),33.235,32.28,3.016,roof_color)
		for s: float in [-1.,1.]:
			gable(pos(f,9.21*s,height,11.027),4.608,5.161,1.387,roof_color,SCHOOL_WHITE)
		# Covered connection back to the main block.
		var q:=pos(f,-23.001,.0,7.649)
		part(q,-U*.341,14.131,1.103,4.611,plinth,"stone")
		part(q,U*.71,14.121,3.296,4.538,SCHOOL_WHITE,"cassette")
		rect(q,14.08,4.609)
		for s: float in [-1.,1.]:
			var side:=pos(q,.0,.0,s*2.27,PI if s<0. else .0)
			for j in 4:window(pos(side,(j-1.5)*3.11,1.411,.075),2.157,1.857,3,1.197,FRAME)
		hipped(pos(q,.0,4.016,.0),14.277,5.074,.744,roof_color)
		return
	hipped(pos(f,.0,height,-18.874),50.273,16.245,2.428,roof_color)
	hipped(pos(f,.0,height-.029,-1.62),34.269,24.144,2.718,roof_color)
	hipped(pos(f,.0,height,14.069),73.584,13.512,2.373,roof_color)
	for s: float in [-1.,1.]:
		hipped(pos(f,26.687*s,height+.011,18.031),20.295,17.676,2.083,roof_color)
	hipped(pos(f,.0,height+.016,21.168),8.712,6.897,1.21,roof_color)
	_school_yard()


func _rail_row(start: Vector2,end: Vector2,h: float,col: Color,diamond:=false) -> void:
	var span:=start.distance_to(end)
	var n:=ceili(span/(3.092 if diamond else 2.448))
	var prev:=Vector3.ZERO
	for i in n+1:
		var p:=start.lerp(end,float(i)/n)
		var a:=t.gy(p.x,p.y)
		rod(a-U*.178,a+U*(h+.074),.068,col,"enamel",7)
		if i:
			t.rail(Town.v2(a),Town.v2(prev))
			for y: float in [.142,h]:
				rod(prev+U*y,a+U*y,.029,WHITE if diamond else col,"enamel",5)
			if diamond:
				for j in 2:
					var centre:=prev.lerp(a,(j+.5)/2.)
					var high:=centre+U*h
					var low:=centre+U*.142
					var m:=centre+U*(.5*h+.071)
					var left:=m-(a-prev)*.25
					var right:=m+(a-prev)*.25
					pipe([low,left,high,right,low],.019,WHITE,"enamel",5)
					ring(m,(a-prev).cross(U).normalized(),.081,.015,WHITE,"enamel",6,4)
			else:
				for j in 5:
					var p0:=prev.lerp(a,j/5.)
					var p1:=prev.lerp(a,(j+1)/5.)
					rod(p0+U*.138,p1+U*h,.009,col,"steel",4)
					rod(p0+U*h,p1+U*.138,.009,col,"steel",4)
		prev=a


func _school_yard() -> void:
	_rail_row(Vector2(-1105.4,981.),Vector2(-1104.7,1013.4),1.723,SCHOOL_BLUE,true)
	_rail_row(Vector2(-1104.4,1021.4),Vector2(-1103.3,1070.1),1.723,SCHOOL_BLUE,true)
	_rail_row(Vector2(-1103.3,1070.1),Vector2(-1110.4,1070.1),1.723,SCHOOL_BLUE,true)
	var sign_:=t.gy(-1104.71,1024.76)
	var face:=Transform3D(Basis(U,PI*.5),sign_)
	part(face,Vector3(.0,1.524,.134),4.739,.762,.112,SCHOOL_BLUE,"enamel")
	inscription(pos(face,.0,1.911,.211),"Лицей №12",3.807,.457,SCHOOL_WHITE)
	# Short schoolyard run visible through the open metal gate.
	for p: Vector2 in [Vector2(-1104.54,1013.4),Vector2(-1104.32,1021.4)]:
		var a:=t.gy(p.x,p.y)
		for j in 7:
			var top:=a+Vector3(-3.281,j*.213+.216,0.)
			rod(a+U*.865,top,.017,SCHOOL_WHITE,"enamel",5)
		rod(a+Vector3(-3.281,.061,.0),a+Vector3(-3.281,1.687,.0),.043,SCHOOL_BLUE,"enamel")
		t.rail(Town.v2(a),Town.v2(a)-Vector2(3.281,.0))
	for j in 46:
		var a:=Vector2(-1248.35+j*3.036,1090.9-j*.05)
		var q:=Transform3D(Basis(U,.016),t.gy(a.x,a.y))
		part(q,Vector3(.0,-.262,.0),3.101,2.341,.196,Color("beb5a4"),"stone")
		part(q,Vector3(-1.518,-.281,.0),.184,2.482,.309,Color("a59886"),"stone")
		t.rail(a-Vector2(1.54,.0),a+Vector2(1.54,.0))


func _child_yard() -> void:
	_rail_row(Vector2(-1054.,1495.),Vector2(-1054.,1498.1),1.571,GARDEN)
	_rail_row(Vector2(-1054.,1504.3),Vector2(-1052.1,1558.),1.514,GARDEN)
	_rail_row(Vector2(-1052.1,1558.),Vector2(-1028.1,1557.),1.514,GARDEN)
	var a:=t.gy(-1054.,1504.3)
	var b:=t.gy(-1054.,1500.8)
	for s: float in [-1.,1.]:
		var k:=a.lerp(b,.5)
		for y: float in [.263,1.699]:
			rod(a+U*y,b+U*y,.039,GARDEN,"enamel")
			rod(k+U*.986,(a if s<0. else b)+U*y,.019,GARDEN,"enamel")
		for i in 4:
			var u:=float(i)*.5*PI+.17
			var offset:=Vector3(.0,sin(u)*.208,cos(u)*.217)
			ring(k+U*.959+offset,R,.138,.021,CLAY_TILE,"enamel",9,5)
	t.rail(Town.v2(a),Town.v2(b))
	for s: float in [-1.,1.]:
		var p:=t.gy(-1049.8,1531.2+s*4.137)
		for dx: float in [-1.4,1.4]:
			var q:=p+Vector3(.0,.0,dx)
			rod(q,q+U*1.36,.063,CLAY_TILE,"enamel")
		rod(p+Vector3(.0,1.36,-1.4),p+Vector3(.0,1.36,1.4),.059,SCHOOL_GOLD,"enamel")
