extends "res://game/commercial.gd"
## Сказочная площадка у аттракционов. Спилы, плахи и жерди
## повторяют несимметричные формы из снимков 15–17.
const BARK:=Color("614634")
const LIGHT:=Color("906446")
const CUT:=Color("a5744a")
const WOODLAND:=Color("795036")
const DARK_WOOD:=Color("362522")
const WHISKER:=Color("493029")
const IRON:=Color("534e4b")
const LIME:=Color("397849")
const LICHEN:=Color("407040")
const PARCHMENT:=Color("c0b38b")

func build() -> void:
	dice.seed=231117
	cat_bench(Transform3D(Basis(U,3.527),t.gy(75.13,-237.56)))
	cradle(Transform3D(Basis(U,1.456),t.gy(73.32,-243.08)))
	house(Transform3D(Basis(U,1.227),t.gy(68.37,-249.81)))
	enclosure()

func sit(f:Transform3D,tag:String) -> void:
	t.d.benches.append({name=tag,x=f.origin.x,z=f.origin.z,dx=f.basis.z.x,dz=f.basis.z.z,custom=true,view=0})

func log_(a:Vector3,b:Vector3,r:float,end:float,c:Color,material:="post",n:=9) -> void:
	var d:=a.direction_to(b)
	rod(a,b,r,c,material,n,end)
	rod(a-d*.006,a,r*.884,CUT,"wood",n)
	rod(b,b+d*.005,end*.88,CUT,"wood",n)

func cat_bench(f:Transform3D) -> void:
	# Two irregular boards meet behind a smiling carved cat. The arms
	# rest on the top edge of each backrest.
	obstacle(f.origin,.352,10)
	for side:int in [-1,1]:
		var edge:=pos(f,side*.243,.0,.035,-side*.354)
		var seat:=pos(edge,side*.931,.0,.02)
		sit(seat,"У кота")
		rect(seat,1.879,.462)
		var post:=edge*Vector3(side*1.953,.0,.0)
		obstacle(post,.147,8)
		if t.restoring:continue
		part(seat,Vector3(.0,.362,.0),1.977,.119,.463,LIGHT,"wood")
		part(seat.rotated_local(B,.016*side),Vector3(.0,.752,-.181),1.964,.247,.118,WOODLAND,"wood")
		log_(edge*Vector3(.0,.979,-.162),edge*Vector3(side*1.978,1.016,-.182),.076,.042,WOODLAND)
		log_(seat*Vector3(-.984*side,.415,.185),seat*Vector3(.983*side,.416,.232),.046,.058,LIGHT,"wood",10)
		log_(post-U*.148,post+U*.691,.183,.116,BARK)
		log_(post-U*.053-edge.basis.z*.147,post+U*1.11-edge.basis.z*.185,.159,.117,WOODLAND)
		carved(post+U*1.086-edge.basis.z*.185,Vector3(.113,.097,.128),LIGHT,"post",10)
		# Paws and rounded, tapering forearms blend into the carved shoulders.
		var a:=edge*Vector3(-.024*side,.938,-.026)
		var b:=edge*Vector3(.384*side,1.061,-.109)
		var c:=edge*Vector3(.571*side,1.034,-.091)
		rod(a,b,.137,WOODLAND,"post",14,.092)
		carved(b,Vector3(.116,.097,.111),WOODLAND,"post",10)
		rod(b,c,.094,WOODLAND,"post",12,.078)
		carved(c,Vector3(.097,.107,.116),LIGHT,"post",10)
		for j in 3:
			carved(c+edge.basis.x*(j-1)*.039+edge.basis.z*.078,Vector3(.024,.043,.028),WOODLAND,"post",8)
		if side>0:
			var plaque:=pos(edge,1.042,.896,-.108)
			part(plaque,Vector3(.0,-.094,.0),.677,.189,.016,PARCHMENT,"metal")
			for x in [-.309,.309]:
				rod(plaque*Vector3(x,.0,.008),plaque*Vector3(x,.0,.013),.008,IRON,"steel",7)
			letters("У лукоморья дуб зелёный,",pos(plaque,.0,.052,.013),.508,.031,WHISKER,.002)
			letters("Златая цепь на дубе том",pos(plaque,.0,.0,.013),.485,.031,WHISKER,.002)
			letters("А. С. Пушкин",pos(plaque,.154,-.054,.013),.156,.021,WHISKER,.002)
	if t.restoring:return
	log_(f.origin-U*.187,f.origin+U*.317,.336,.294,BARK,"post",14)
	var body:=pos(f,.0,.0,.029)
	body.basis.z*=1.068
	lathe(body,PackedVector2Array([Vector2(.147,.328),Vector2(.207,.396),Vector2(.266,.489),
		Vector2(.307,.584),Vector2(.321,.667),Vector2(.314,.734),Vector2(.297,.871),
		Vector2(.297,.971),Vector2(.241,1.084),Vector2(.189,1.108)]),WOODLAND,"post",29)
	carved(f*Vector3(.0,1.244,.027),Vector3(.309,.24,.286),LIGHT,"post",20,f.basis)
	for side:int in [-1,1]:
		carved(f*Vector3(.113*side,.373,.172),Vector3(.114,.112,.156),WOODLAND,"post",12,f.basis)
		var ear:=f*Vector3(.171*side,1.34,.0)
		rod(ear,ear+U*.216+f.basis.x*side*.043,.136,WOODLAND,"post",10,.023)
		rod(ear+f.basis.z*.061,ear+U*.187+f.basis.x*side*.041+f.basis.z*.05,.093,WHISKER,"post",9,.009)
		carved(f*Vector3(.096*side,1.23,.205),Vector3(.156,.121,.137),LIGHT,"post",14,f.basis)
		var eye:=f*Vector3(.124*side,1.354,.229)
		carved(eye,Vector3(.071,.032,.029),WHISKER,"wood",10,f.basis.rotated(f.basis.z,-side*.156))
		var smile:=PackedVector3Array()
		for j in 9:
			var k:=j/8.
			smile.append(f*Vector3(side*.181*k,1.186-.017*sin(PI*k)+.031*k*k,.347-.031*k*k))
		pipe(smile,.009,DARK_WOOD,"post",6)
	carved(f*Vector3(.0,1.321,.299),Vector3(.079,.051,.056),DARK_WOOD,"wood",12,f.basis)
	rod(f*Vector3(.0,1.283,.331),f*Vector3(.0,1.184,.338),.008,WHISKER,"post",7)
	# The belly knot is visible in the close-up.
	ring(f*Vector3(.0,.631,.367),f.basis.z,.034,.007,WOODLAND,"post",13,5)

func cradle(f:Transform3D) -> void:
	var seat:=pos(f,.0,.0,-.036)
	sit(seat,"На качелях")
	rect(seat,1.638,.49)
	for side:int in [-1,1]:
		for j in [-1,1]:
			var foot:=f*Vector3(side*(1.551+.095*j),-.146,1.027*j)
			obstacle(foot,.106)
			if t.restoring:continue
			var middle:=f*Vector3(side*(1.276+.039*j),1.117,.478*j)
			var upper:=f*Vector3(side*1.032,2.426,-.077*j)
			log_(foot,middle,.087,.07,BARK,"post",9)
			rod(middle,upper,.071,WOODLAND,"post",9,.054)
			rod(foot.lerp(middle,.314),middle.lerp(upper,.171)+f.basis.x*.064*side,.021,LIGHT,"post",6)
		if t.restoring:continue
		var p:=f*Vector3(1.37*side,.627,-.715)
		log_(p,p+f.basis.z*1.372,.049,.043,BARK)
		for j in [-1,1]:
			var a:=f*Vector3(.781*side,2.248,.021)
			var b:=f*Vector3(.754*side,.51,.19*j)
			rod(a,b,.009,IRON,"steel",6,-1,false)
			for k in 15:
				var p1:=a.lerp(b,(k+.5)/15.)
				ring(p1,f.basis.z if k%2 else f.basis.x,.016,.005,IRON,"steel",6,4)
			ring(a,f.basis.x,.049,.011,IRON,"steel",10,5)
	if t.restoring:return
	var p:=f*Vector3(-1.493,2.241,.011)
	var q:=f*Vector3(.01,2.298,-.021)
	var r:=f*Vector3(1.346,2.224,.013)
	log_(p,q,.087,.069,BARK,"post",11)
	log_(q,r,.069,.074,BARK,"post",11)
	for j in 16:
		var x:=(j-7.5)*.101
		var a:=seat*Vector3(x,.49,-.198)
		log_(a,a+f.basis.z*.431,.047,.048,LIGHT,"wood",8)
		var b:=a+Vector3.UP*(.368+.054*sin(j*.971))-f.basis.z*.113
		log_(a,b,.046,.048,WOODLAND,"post",8)
	for s:int in [-1,1]:
		rod(seat*Vector3(-.826,.43,.186*s),seat*Vector3(.826,.43,.186*s),.052,BARK,"post",9)
	var owl:=pos(f,1.131,2.306,.036)
	carved(owl*Vector3(.0,.139,.0),Vector3(.108,.151,.093),BARK,"post",10,owl.basis)
	carved(owl*Vector3(.0,.293,.0),Vector3(.074,.091,.072),WOODLAND,"post",10)
	for side:int in [-1,1]:
		rod(owl*Vector3(.021*side,.324,.0),owl*Vector3(.064*side,.411,.0),.037,BARK,"post",6,.005)
		carved(owl*Vector3(side*.033,.307,.061),Vector3(.013,.014,.014),PARCHMENT,"post",6)
	var sign_:=pos(owl,.0,.009,.139).rotated_local(R,-.179)
	part(sign_,Vector3(.0,-.057,.0),.338,.137,.018,PARCHMENT,"wood")
	letters("Волшебные качели",pos(sign_,.0,.026,.014),.286,.029,WHISKER,.002)

func house(f:Transform3D) -> void:
	rect(f,1.442,1.382)
	rect(pos(f,1.062,.0,.239),1.209,.679)
	if t.restoring:return
	for side:int in [-1,1]:
		var foot:=f*Vector3(.289*side,.0,.0)
		var knee:=foot+U*.288-f.basis.z*.129
		log_(foot-U*.079,knee,.116,.122,BARK,"post",9)
		log_(knee,foot+U*.613,.133,.107,WOODLAND,"post",10)
		for j:int in [-1,0,1]:
			var end:=foot+f.basis.z*.341+f.basis.x*(j*.16+side*.08)
			rod(foot+U*.081,end,.06,BARK,"post",7,.021)
		for i in 7:
			var reach:=.697+.017*sin(i*4.389)
			var roof:=f*Vector3(0.,.584+i*.118,.543*side)
			if side<0:
				log_(roof-f.basis.x*reach,roof+f.basis.x*reach,.062,.064,LICHEN)
			else:
				for s:int in [-1,1]:
					log_(roof+f.basis.x*(s*.239),roof+f.basis.x*(s*reach),.064,.061,LIME)
			var beam:=f*Vector3(.589*side,.631+i*.118,.0)
			log_(beam-f.basis.z*(reach-.051),beam+f.basis.z*(reach-.046),.064,.063,LIME)
		var slope:=pos(f,.0,1.676,.0).rotated_local(B,-side*.418)
		part(slope,Vector3(.424*side,-.068,.0),.877,.086,1.457,WOODLAND,"wood")
		for i in 9:
			part(slope,Vector3(.421*side,.0,(i-4)*.157),.856,.047,.145,BARK.lightened(.131*sin(i*3.13)),"wood")
		log_(slope*Vector3(.0,.0,.738),slope*Vector3(side*.915,.0,.738),.053,.043,WOODLAND)
	part(f,Vector3(.0,.512,.0),1.237,.147,1.21,CUT,"wood")
	part(f,Vector3(.0,.633,.411),.513,.651,.036,DARK_WOOD,"post")
	for i in 4:
		part(f,Vector3(.0,1.308+i*.092,.0),1.156-i*.271,.091,1.211,LICHEN,"wood")
	for i in 4:
		var a:=f*Vector3(.618+i*.263,.533-i*.141,-.196)
		log_(a,a+f.basis.z*.61,.081,.084,CUT,"wood",8)
	for s:int in [-1,1]:
		var a:=f*Vector3(.573,.794,.137+s*.339)
		var b:=f*Vector3(1.563,.259,.137+s*.339)
		log_(a,b,.034,.027,WOODLAND)
		log_(a-U*.344,b-U*.349,.055,.048,BARK)
		for j in 4:
			var p:=a.lerp(b,j*.333)
			rod(p,p-U*.355,.026,WOODLAND,"post",7)

func enclosure() -> void:
	# A short surviving stretch of the enclosure and gate in the
	# November photograph. No animals or unverified park attractions.
	var edge:=[Vector2(80.46,-236.74),Vector2(79.477,-237.721),Vector2(78.41,-238.732),
		Vector2(77.644,-240.304),Vector2(77.45,-242.362),Vector2(77.54,-244.204),
		Vector2(77.61,-246.035),Vector2(78.65,-247.225),Vector2(80.057,-247.919)]
	for i in edge.size()-1:
		var b:=t.gy(edge[i].x,edge[i].y)
		var a:=t.gy(edge[i+1].x,edge[i+1].y)
		t.rail(Town.v2(a),Town.v2(b))
		var v:=(b-a)*Vector3(1.,.0,1.)
		var f:=Transform3D(Basis(U,atan2(-v.z,v.x)),(a+b)*.5)
		var len_:=v.length()
		if i==3:
			gate(f,len_)
			continue
		if i in [4,5]:
			var seat:=pos(f,.0,.0,.589)
			seat.origin=t.gy(seat.origin.x,seat.origin.z)
			sit(seat,"Под аистом")
			if not t.restoring:
				log_(seat*Vector3(-.84,.356,.0),seat*Vector3(.824,.356,.0),.134,.129,LIGHT)
				for s:int in [-1,1]:
					log_(seat*Vector3(s*.631,.149,-.25),seat*Vector3(s*.631,.149,.25),.166,.164,BARK)
		if t.restoring:continue
		log_(a-U*.211,a+U*1.482,.069,.062,BARK)
		for j in 4:
			var h:=j*.325+.049
			var start:=a+U*h
			var end:=b+U*(h+.056*sin(i*3.132+j))
			var offset:=f.basis.z*(.031*j)
			var up:=U*.318
			t.quad("wood",start+offset,end+offset,end+offset+up,start+offset+up,WOODLAND,Rect2(.01,.0,len_,.317))
			t.quad("wood",end+offset,start+offset,start+offset+up,end+offset+up,BARK,Rect2(.01,.0,len_,.317))
			rod(start+up+offset,end+up+offset,.018,BARK,"wood",6)
		# Pale birch branches are tied to the fence face.
		var c:=f.basis.z*.171
		birch(a+c-U*.067,a+c+U*1.378,.049)
		birch(a+c+U*1.267,b+c+U*1.323,.034)
		var root:=a.lerp(b,.382+.222*sin(i*4.084))+c
		birch(root+U*.116,b+U*1.313+c,.032)
		birch(root.lerp(b+c,.4)+U*.587,root+U*.981,.018)
		if i==0:birch(b+c-U*.08,b+c+U*1.561,.052)

func birch(a:Vector3,b:Vector3,r:float) -> void:
	var p:=a.lerp(b,.514)+Vector3(dice.randf_range(-.076,.076),.051,dice.randf_range(-.054,.054))
	rod(a,p,r,CREAM,"wood",7,r*.764)
	rod(p,b,r*.806,CREAM,"wood",7,r*.543)
	for j in 5:
		var q:=a if j<3 else p
		var v:=p if j<3 else b
		var h:=v.direction_to(q)
		var x:=q.lerp(v,dice.randf_range(.032,.93))
		rod(x,x+h*dice.randf_range(.012,.036),r*(.936 if j<3 else .746),ZINC,"wood",7)

func gate(f:Transform3D,w:float) -> void:
	if t.restoring:return
	for s:int in [-1,1]:
		var p:=f*Vector3(s*w*.5,.0,.0)
		p=t.gy(p.x,p.z)
		log_(p-U*.286,p+U*2.841,.126,.091,LIGHT,"post",11)
		var a:=pos(f,.0,3.051,.0).rotated_local(R,s*.616)
		for j in 21:
			var z:=s*(.314+.025*cos(j*3.24))
			part(a,Vector3((j-10)*.131,-.073,z),.129,.087,.667,BARK.lightened(.061*cos(j*.79)),"wood")
		log_(f*Vector3(-1.313,2.786,.298*s),f*Vector3(1.328,2.786,.298*s),.053,.056,LIGHT)
	log_(f*Vector3(-1.381,3.027,.0),f*Vector3(1.347,3.027,.0),.058,.064,WOODLAND)
	for i in 12:
		var x:=(i-5.5)*.164
		part(f,Vector3(x,-.163,.0),.158,1.534-.124*x*x,.114,WOODLAND,"post")
	for h in [.356,1.112]:
		part(f,Vector3(.0,h,.067),w,.139,.068,BARK,"wood")
	birch(f*Vector3(-.897,1.23,.134),f*Vector3(.893,1.263,.134),.04)
	birch(f*Vector3(-.689,1.143,.136),f*Vector3(.682,.314,.136),.036)
	# Nest of overlapping twigs and painted wood stork on the left post.
	var perch:=pos(f,-.829,3.038,.0)
	for i in 4:
		ring(perch.origin+U*(.036+i*.048),U,.281+i*.017,.047,BARK,"post",15,5)
	for k in 27:
		var v:=pos(perch,.0,.041+dice.randf()*.18,.0,TAU*k/27.)
		rod(v*Vector3(-.233,.012,.327),v*Vector3(.228,.05,.289),.013,LIGHT,"wood",5,.007)
	var bird:=pos(perch,.0,.198,.0,-.303)
	for side:int in [-1,1]:
		log_(bird*Vector3(.023,.0,.057*side),bird*Vector3(.0,.274,.064*side),.012,.013,IRON)
		carved(bird*Vector3(.083,.351,.091*side),Vector3(.204,.073,.043),DARK,"paint",12,bird.basis.rotated(bird.basis.z,-.381))
	carved(bird*Vector3(.0,.401,.0),Vector3(.242,.137,.12),CREAM,"paint",14,bird.basis.rotated(bird.basis.z,-.433))
	pipe([bird*Vector3(-.108,.436,.0),bird*Vector3(-.176,.566,.0),bird*Vector3(-.122,.711,.0)],.045,WHITE_BIRD,"paint",8)
	carved(bird*Vector3(-.144,.697,.0),Vector3(.068,.063,.056),WHITE_BIRD,"paint",11)
	rod(bird*Vector3(-.185,.68,.0),bird*Vector3(-.336,.534,.0),.021,Color("9d3524"),"paint",7,.0025)

const WHITE_BIRD:=Color("dedbd1")

func carved(center:Vector3,size:Vector3,col:Color,material:="post",n:=12,basis:=Basis.IDENTITY) -> void:
	# Gradually changing curvature for the cheeks, beak and forepaws.
	# Each pole has a triangle fan, so its neighbouring faces have area.
	if t.restoring:return
	var q:=batch(material,center)
	var steps:=maxi(5,n>>1)
	for j in steps+1:
		var b:=PI*(float(j)/steps-.5)
		var cb:=cos(b)
		var sb:=sin(b)
		for i in n+1:
			var a:=TAU*i/n
			var d:=Vector3(cos(a)*cb,sb,-sin(a)*cb)
			var tangent:=basis*Vector3(-sin(a),.0,-cos(a))
			var v:=q.v.size()
			q.v.append(center+basis*(d*size))
			q.n.append((basis*(d/size)).normalized())
			q.u.append(Vector2(a*size.x,(b+PI*.5)*size.y))
			q.c.append(col)
			q.t.append_array([tangent.x,tangent.y,tangent.z,1.])
			if i<n and j>0:
				var k:=v-n-1
				if j>1:q.i.append_array([k,v+1,k+1])
				if j<steps:q.i.append_array([k,v,v+1])
