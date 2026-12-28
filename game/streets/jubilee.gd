extends "res://game/streets/jubilee_yards.gd"
## Jubilee Park edges. This file builds the plants by the two nursery
## schools, the timber pavilion and the low garage blocks at the south
## approach. jubilee.gd owns the stage and play areas inside the park.

func replace_house(b: Dictionary) -> bool:
	if not b.has("jub"):return false
	var r: Array = b.jub_frame
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	var w: float = r[2]
	var d: float = r[3]
	var poly := _building(f,b)
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1964
	match b.jub:
		"college":_college(f,w,d)
		"sports","link":_annex(f,w,d,b.jub=="sports")
		"workshop":_workshop(f,w,d)
		"argo":_argo(f,w,d)
		"d27":_apartments(f,w,d)
		"astoria":_hotel(f,w,d)
		"pavilion":_pavilion(f,w,d)
		"nursery":_nursery(f,poly)
		"orchard":_orchard(f,w,d)
		"rows","unit":_low_building(f,w,d,Color(b.roof),b.jub=="unit")
		_:_garage(f,w,d,Color(b.roof))
	return true

func _prototype(key: String) -> void:
	if key not in ["mesh_green","park_black"]:
		super._prototype(key)
		return
	var f := Transform3D.IDENTITY
	var black := key=="park_black"
	var h := 1.09 if black else 1.68
	var c := Color("36383b") if black else Color("285745")
	part(f,Vector3(-1.245,-.198,0),.079,h+.286,.071,c,"steel")
	for v: float in [.115,h-.138]:
		part(f,Vector3(-.015,v,0),2.521,.042,.034,c,"enamel")
	if black:
		for i in 14:
			part(f,Vector3((i-6.5)*.167,.092,0),.018,h-.097,.024,c,"enamel")
	else:
		# Diamond wire. Clip each inclined strand against the frame.
		for slope in [-1,1]:
			for i in range(-10,11):
				var mid := .212*i
				var x0 := maxf(-1.213,mid-.725)
				var x1 := minf(1.213,mid+.725)
				if x1<=x0:continue
				var a := Vector3(x0,.85+slope*(x0-mid),.0)
				var b := Vector3(x1,.85+slope*(x1-mid),.0)
				rod(a,b,.0067,PEWTER,"steel",4,-1,false)

func _fence(f: Transform3D,x0: float,x1: float,z: float,key: String) -> void:
	var n := maxi(1,roundi(absf(x1-x0)/2.5))
	for i in n:
		var a := ground_frame(f,lerpf(x0,x1,float(i)/n),z).origin
		var b := ground_frame(f,lerpf(x0,x1,float(i+1)/n),z).origin
		var dx := (b-a)*.4
		var panel := Transform3D(Basis(dx,U,dx.cross(U).normalized()),(a+b)*.5)
		add_part(key,panel)
		t.rail(Town.v2(a),Town.v2(b),minf(a.y,b.y)-.215,maxf(a.y,b.y)+1.62)
		if i==n-1:
			var h := 1.181 if key=="park_black" else 1.771
			rod(b-U*.152,b+U*h,.048,GRAPHITE if key=="park_black" else LEAF,"steel",6)

func _pavilion(f: Transform3D,w: float,d: float) -> void:
	var oak := Color("80442a")
	var light := Color("c4945b")
	var dark := Color("2f231e")
	part(f,-U*1.173,w,1.252,d,TAUPE,"stone")
	part(f,U*.038,w-.046,3.713,d-.035,oak.darkened(.17),"wood")
	# Round horizontal siding set into the darker timber wall.
	for i in 4:
		var m := frame_at(f,w,d,i)
		var half := (w if i<2 else d)*.5
		for k in 18:
			var y := .165+.201*k
			var a := m*Vector3(.034-half,y,-.041)
			var b := m*Vector3(half-.034,y,-.041)
			rod(a,b,.111,oak.lightened(wear.randf_range(.0,.049)),"wood",10,-1,false)
		part(m,Vector3(0,3.644,.068),2.*half+.358,.231,.164,dark,"wood")
	part(f,U*3.786,w+.49,.134,d+.46,COCOA,"metal")
	var p := pos(f,0,0,d*.5)
	for sign_: int in [-1,1]:
		var x := sign_*2.977
		var frame := pos(p,x,1.525,.101)
		part(frame,Vector3.ZERO,1.034,.718,.134,dark,"wood")
		screen_glass(pos(frame,0,.112,.075),.853,.498)
		part(frame,Vector3(0,.067,.102),.873,.056,.055,SMOKE,"enamel")
		var door := pos(p,.622*sign_,.0,.07)
		part(door,Vector3.ZERO,1.274,2.426,.136,dark,"wood")
		part(door,Vector3(0,.096,.073),1.125,2.249,.063,Color("3c2923"),"wood")
		part(door,Vector3(sign_*.175,1.539,.121),.317,.241,.029,MILK,"enamel")
		var pull := door*Vector3(-sign_*.462,.941,.205)
		rod(pull,pull+U*.429,.026,TAUPE,"steel",8)
		for y: float in [.021,.391]:
			rod(pull+U*y,pull+U*y-p.basis.z*.107,.023,TAUPE,"steel",6)
	# Serrated silhouette and a real slatted shade over the two approaches.
	for i in 49:
		var u := (i-24)*(w+.51)/48.
		part(p,Vector3(u,3.423,1.384),.081,.169,3.013,light,"wood")
	for z: float in [.13,1.341,2.636]:
		part(p,Vector3(0,3.301,z),w+.677,.144,.123,Color("8b633d"),"wood")
	for sign_: int in [-1,1]:
		var x := sign_*(w*.5+.231)
		for j in 15:
			part(p,Vector3(x,-.162,j*.196),.172,3.879,.083,light,"wood")
		part(p,Vector3(x,-.25,2.808),.253,4.339,.241,light,"wood")
		part(p,Vector3(x,-.073,1.438),.151,.147,2.886,light,"wood")
		rect(pos(p,x,0,1.398),.231,2.918)
	for i in 13:
		var x := (i-6)*.221
		part(p,Vector3(x,-.142,2.817),.088,4.238,.146,light,"wood")
		for y: float in [.056,3.478]:
			var screw := p*Vector3(x,y,2.884)
			rod(screw,screw+p.basis.z*.015,.014,SLATE,"steel",6)
	part(p,Vector3(0,-.071,2.796),2.764,.145,.116,Color("89613d"),"wood")
	rect(pos(p,0,0,2.817),2.831,.151)
	entry_light(p,0,3.251,.491)
	_fence(f,-21.63,19.51,-6.812,"park_black")

func _stairs(f: Transform3D) -> void:
	# Two skinny landings and an open steel flight that can be climbed.
	var end := pos(f,5.56,0,8.615)
	var ground := ground_frame(f,5.563,15.115)
	var h := 3.914
	var start := ground.origin.y-f.origin.y
	var count := maxi(15,ceili((h-start)/.186))
	var rise := (h-start)/count
	var going := 5.635/count
	var landing := pos(end,0,h,0)
	part(landing,-U*.178,1.437,.178,1.782,Color("d1cec0"),"stone")
	t.add_deck(landing,1.431,1.774,landing.origin.y)
	doors(pos(f,6.239,h,8.626,-PI*.5),1.166,2.22,1,IVORY,1.122,1.839)
	for i in count:
		var step := pos(end,0,h-i*rise,.891+(i+.5)*going)
		part(step,-U*.084,1.491,.084,going+.028,PUTTY,"steel")
		t.add_deck(step,1.471,going+.027,step.origin.y)
	for sign_: int in [-1,1]:
		var a := landing*Vector3(sign_*.727,0,.892)
		var b := end*Vector3(sign_*.727,start,6.526)
		var c := landing*Vector3(sign_*.727,0,-.897)
		for p in [a,c]:
			rod(t.gy(p.x,p.z)-U*.142,p,.066,WINE,"steel",7)
			rod(p,p+U*.952,.04,IVORY,"steel",7)
		pipe([c-U*.139,a-U*.139,b-U*.139],.121,Color("8a3834"),"enamel")
		if sign_<0:
			t.rail(Town.v2(c),Town.v2(b))
			for j in count+1:
				var p := a.lerp(b,float(j)/count)
				rod(p,p+U*.913,.021,MILK,"steel",6)
			for y: float in [.106,.507,.925]:
				pipe([c+U*y,a+U*y,b+U*y],.029,MILK,"steel")
			for j in 6:
				var p := c.lerp(a,(.5+j)/6.)
				rod(p,p+U*.911,.018,MILK,"steel",6)
			rod(c+U*.922,c+U*.922+f.basis.x*1.437,.032,MILK,"steel",6)
		else:
			t.rail(Town.v2(a),Town.v2(b))

func _nursery(f: Transform3D,poly: PackedVector2Array) -> void:
	var clay := Color("91563e")
	var claret := Color("8b3c34")
	var plaster := Color("d2c8b3")
	var h := 7.684
	var inv := f.affine_inverse()
	for row: Array in elevations(poly,f.origin.y):
		var face: Transform3D = row[0]
		var w: float = row[1]
		var p := inv*face.origin
		var central := absf(p.x)<1. and p.z>7.19
		var end := absf(p.z)>14.9
		var n := maxi(1,roundi(w/4.2))
		var pitch := w/n
		_base(face,w,h,.725,claret)
		for floor_ in 2:
			var y := .725+3.217*floor_
			for i in n:
				var x := pitch*(i-(n-1)*.5)
				var blocked := w<9. or (central and absf(x)<2. and not floor_) or (end and i==2)
				if blocked:
					plane(face,x-pitch*.5,x+pitch*.5,y,y+3.217,clay,"brick")
				else:
					var window_w := pitch-.778
					opening(face,x-pitch*.5,x+pitch*.5,y,y+3.217,x,y+.657,window_w,1.724,clay,"brick",2)
					part(face,Vector3(x,y+.578,.028),window_w+.275,.083,.086,MILK,"stone")
		plane(face,-w*.5,w*.5,7.159,h,plaster,"plaster")
		part(face,Vector3(0,7.067,.014),w+.08,.146,.094,MILK,"stone")
		for s: float in [-1.,1.]:
			part(face,Vector3(s*(w*.5-.204),.683,.036),.425,6.698,.095,plaster,"plaster")
		if end or absf(p.x)>17.:
			downpipe(face,w*.5-.312,h)
			part(face,Vector3(0,.702,.064),w+.054,.117,.091,claret,"paint")
			for z in [-1,1]:grating(face,z*3.363,.294)
		if end and p.z>0:
			part(face,Vector3(pitch*.5,1.24,.014),.278,5.513,.073,plaster,"brickw")
			part(face,Vector3(w*.5-1.383,1.24,.014),.278,5.513,.073,plaster,"brickw")
	flat_cap(poly,f.origin.y+h,PEWTER)
	for s: float in [-1.,1.]:
		for z in [-8.,8.]:
			add_part("ventilator",pos(f,s*12.69,h,z))
		for k in 6:
			plant(f,s*(7.571+1.933*k),17.186,2.173,wear.randf_range(.519,.87))
	var p := pos(f,-.45,0,7.736)
	entry(p,4.096,claret,4,1.591,MILK,true,0.,true)
	porch_marker(p,"КУЙБЫШЕВА","46А",2.718,2.394)
	var plaque := pos(p,1.587,1.722,.158)
	part(plaque,-U*.259,.598,.518,.071,BLUE,"enamel")
	letters("№32",pos(plaque,0,.017,.05),.431,.167,MILK)
	_stairs(f)
	_fence(f,-25.114,-5.631,34.195,"mesh_green")
	_fence(f,-1.624,24.403,34.195,"mesh_green")

func _orchard(f: Transform3D,w: float,d: float) -> void:
	var brick := Color("bba589")
	var h := 7.488
	for side in 4:
		var e := frame_at(f,w,d,side)
		var length_ := w if side<2 else d
		var count := 12 if side<2 else 3
		var pitch := length_/count
		_base(e,length_,h,.592,Color("785847"))
		for j in 2:
			var y := .592+3.448*j
			for i in count:
				var x := pitch*(i-(count-1)*.5)
				if (side==0 and j==0 and absf(absf(x)-10.45)<2.1) or (side>1 and i!=1):
					plane(e,x-pitch*.5,x+pitch*.5,y,y+3.448,brick,"brickw")
				else:
					opening(e,x-pitch*.5,x+pitch*.5,y,y+3.448,x,y+.738,2.332,1.686,brick,"brickw",2)
			part(e,Vector3(0,y+3.181,.038),length_+.11,.29,.097,MILK,"brickw")
		if side<2:
			for u: float in [-20.611,-7.,7.,20.611]:downpipe(e,u,h)
	roof(f,w,d,h,1.922,Color("417ca3"),true,IVORY,.421)
	for u: float in [-10.56,10.36]:
		entry(pos(f,u,0,d*.5+.047),2.914,BLUE,3,1.524)
		for i in 4:
			plant(f,signf(u)*(14.282+i*1.875),9.38,2.1,wear.randf_range(.647,1.112))
	_fence(f,-26.77,-2.974,27.47,"mesh_green")
	_fence(f,.961,26.06,27.47,"mesh_green")
	for i in 6:
		plant(f,signf(i-2.5)*(3.277+(i%3)*1.655),21.34,2.181,.806)

func _low_building(f: Transform3D,w: float,d: float,c: Color,unit: bool) -> void:
	var cladding := Color("bdaf99") if unit else Color("abaeaa")
	var h := 3.789 if unit else 4.107
	var door: float = 1.34 if unit else .02
	for i in 4:
		var s := frame_at(f,w,d,i)
		var width := w if i<2 else d
		_base(s,width,h,.441,TAUPE)
		if i<2:
			for k in 3:
				var u := (k-1)*width/3.
				if not k or i>0 or k==2:
					opening(s,u-width/6.,u+width/6.,.441,h,u,1.34,1.717,1.38,cladding,"brickw",0)
				else:
					plane(s,u-width/6.,u+width/6.,.441,h,cladding,"brickw")
		else:
			plane(s,-width*.5,width*.5,.441,h,cladding,"brickw")
			if i==2:_gate(s,0.,3.12,2.411,2)
		part(s,Vector3(0,h-.427,.044),width+.11,.449,.141,c,"metal")
		if not i:
			for x: float in [-width*.5+.413,width*.5-.413]:downpipe(s,x,h)
	var p := pos(f,door,0,d*.5+.023)
	entry(p,2.29,c,2,1.119,SLATE,false,.0,false,1.18)
	roof(f,w,d,h,1.119,c,true,cladding,.381)
	add_part("ventilator",pos(f,-1.519,h+.87,-1.187))

func _garage(f: Transform3D,w: float,d: float,c: Color) -> void:
	# The access lanes follow the slope. A stepped eave and actual
	# sampled thresholds keep the doors in contact with the ground.
	var n := maxi(2,roundi(w/4.61))
	var pitch := w/n
	var cable := Vector3.ZERO
	for i in n:
		var u := (i-(n-1)*.5)*pitch
		var m := ground_frame(f,u,d*.5)
		var p := pos(m,0,0,-d*.5)
		var diff := m.origin.y-f.origin.y
		var roof_y := snappedf(diff,.212)-diff+3.1
		var tint := Color("bfb4a3").darkened(wear.randf_range(.007,.187))
		var low := minf(ground_frame(p,0,-d*.5).origin.y-p.origin.y,-.251)-1.644
		part(p,Vector3(0,low,0),pitch+.0007,roof_y-low,d,tint,"footing" if i%4!=3 else "brickw")
		part(p,Vector3(0,roof_y-.216,0),pitch+.015,.217,d+.129,tint.lightened(.073),"stone")
		part(p,U*roof_y,pitch+.038,.079,d+.365,c.darkened(.29),"metal")
		if i==0 or i==n-1:
			var x := pitch*(.508 if i else -.508)
			part(p,Vector3(x,roof_y-.217,0),.141,.267,d+.26,tint,"stone")
		var ht := 2.369+wear.randf_range(-.117,.148)
		var wide := minf(pitch-1.11,wear.randf_range(2.954,3.319))
		var tilt := wear.randf_range(-.088,.083)
		_gate(m,tilt,wide,ht,wear.randi_range(0,3))
		if i%6!=1:
			part(m,Vector3(tilt,ht+.128,.146),wide+.273,.088,.339,c.darkened(.159),"metal")
		var wire := m*Vector3(pitch*.449,roof_y-.411,.123)
		if i:
			var mid := cable.lerp(wire,.5)-U*.052
			rod(cable,mid,.022,SMOKE,"steel",5)
			rod(mid,wire,.022,SMOKE,"steel",5)
		else:rod(wire,m*Vector3(-pitch*.5,roof_y-.399,.123),.021,SMOKE,"steel",5)
		cable=wire
		var x := pitch*.436
		part(m,Vector3(x,roof_y-.188,.09),.136,.225,.292,tint,"stone")
		var q := pos(m,x,ht-.383,.115)
		if i%4==0:
			part(q,Vector3.ZERO,.364,.417,.212,COPING,"enamel")
			part(q,Vector3(0,.239,.133),.227,.104,.047,GRAPHITE,"enamel")
			rod(wire,q.origin+U*.391,.027,GRAPHITE,"steel",6)
			rod(q.origin,q.origin-U*.213,.024,ZINC,"steel",6)
		else:
			for j in 3:
				var y := .373+j*.58+wear.randf()*.283
				part(m,Vector3(x+wear.randf_range(-.124,.111),y,.006),.144+j*.068,.132,.029,
						tint.lightened(wear.randf_range(.081,.243)),"plaster")
		if i%8==2:
			var pipe_ := p*Vector3(-pitch*.247,roof_y,-d*.383)
			rod(pipe_,pipe_+U*1.471,.112,PEWTER,"steel",7)
			rod(pipe_+U*1.471,pipe_+U*1.584,.179,SILVER,"steel",9,.038)
		if i%5!=1:
			var plant_x := pitch*.473
			for j in 4:
				plant(m,plant_x+wear.randf_range(-.22,.19),.316+.21*j,.357,.22+wear.randf()*.176)
