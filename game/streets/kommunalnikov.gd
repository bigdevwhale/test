extends "res://game/streets/yanitskogo.gd"
## Kommunalnikov: hangar and yard at the east end, line posts, pavement of the
## wood side, grey house under construction, dead poplar. Houses and plots go to
## private_plots.gd. Data and sources are in tools/kommunalnikov.py.


func scene(set_: Dictionary) -> void:
	dice.seed=1151
	Grass.plant(self,set_.tufts,1151)
	for v: Dictionary in set_.rows:volume(v)
	volume(set_.hangar)
	gates_white(set_.hangar)
	volume(set_.block)
	pointer(set_.sign)
	lattice(set_.mast)
	for q: Array in set_.posts:post_(q)
	for s: float in [-.55,.55]:post_([float(set_.twin[0])+s,set_.twin[1],set_.twin[2]])
	for q: Array in set_.pallets:pallet(q)
	stump(set_.dead)
	for q: Array in set_.west_posts:post_(q)
	for q: Array in set_.signs:plate_(q)
	bins(set_.bins)
	cemetery(set_.cemetery)
	if t.restoring:return
	for q: Array in set_.debris:
		part(Transform3D(Basis(U,float(q[6]))*Basis(B,float(q[7])),t.gy(q[0],q[1])+U*float(q[2])),Vector3.ZERO,q[3],q[4],q[5],Color(q[8]),q[9])
	for q: Array in set_.west_braces:
		rod(t.gy(q[0],q[1])-U*.4,t.gy(q[2],q[3])+U*6.6,.12,Color("a09c90"),"stone",6,.09)
	for i in set_.west_posts.size()-1:
		for k in 2:slack(set_.west_posts[i],set_.west_posts[i+1],.25+.3*k)
	for q: Array in set_.heaps:spoil(q)
	arch_gate(set_.arch)
	wires_(set_.posts)
	var foot: Vector3=t.gy(set_.brace[0],set_.brace[1])
	rod(foot-U*.4,t.gy(set_.brace[2],set_.brace[3])+U*7.6,.12,Color("a09c90"),"stone",6,.09)
	lantern(set_.lamp)
	fallen(set_.fallen)
	balcony(set_.balcony)
	pavement(set_.walk)


func cemetery(s: Dictionary) -> void:
	# View from the road only: open lattice gates, a pale house behind the fence.
	volume(s.house)
	var q: Array=s.gate
	var h: float=q[4]
	var a: Vector3=t.gy(q[0],q[1])
	var b: Vector3=t.gy(q[2],q[3])
	for p: Vector3 in [a,b]:obstacle(p,.2,6)
	if t.restoring:return
	var blue := Color("3f7fa8")
	var across := (b-a).normalized()
	# The yard lies to the east, both leaves stand open along the road.
	var into := across.cross(U).normalized()
	if into.x>0.:into=-into
	for p: Vector3 in [a,b]:
		for k: float in [0.,.75]:
			var foot := p+into*k
			rod(foot-U*.3,foot+U*(h+.35),.06,blue,"enamel",6)
		for y: float in [.5,1.4,h-.1]:rod(p+U*y,p+into*.75+U*y,.045,blue,"enamel",4)
		var tip := p+into*.75+into.rotated(U,1.15 if p==a else -1.15)*2.9
		for y: float in [.25,h*.52,h-.25]:rod(p+into*.75+U*y,tip+U*y,.05,blue,"enamel",4)
		for i in 9:
			var c := (p+into*.75).lerp(tip,i/8.)
			rod(c+U*.25,c+U*(h-.25+.25*sin(PI*i/8.)),.03,blue.lightened(.12),"enamel",4)
	var g: Vector3=t.gy(s.bucket[0],s.bucket[1])
	rod(g-U*.2,g+U*.85,.42,Color("3b7391"),"enamel",12,.46)
	var f := frame_of(s.house.rect,float(s.house.y))
	part(pos(f,2.4,0,0),Vector3(0,4.6,0),1.3,1.7,1.3,Color("dfe3e1"),"enamel")
	hipped(pos(f,2.4,0,0),1.5,1.5,6.3,.6,Color("c3cbcd"),Color("e2e5e3"),.15)
	var r: Array=s.green
	var k := Transform3D(Basis(U,-float(r[4])),t.gy(r[0],r[1]))
	part(k,Vector3(0,0,0),r[2],2.7,r[3],Color("2f9c8f"),"steel_wall")


func lean_garage(q: Array) -> void:
	# Boards over a whitewashed base, the roof falls from the left corner to the right.
	var a := Vector2(q[0],q[1])
	var b := Vector2(q[2],q[3])
	var back := Vector2(-(b-a).y,(b-a).x).normalized()*float(q[4])
	if back.dot((a+b)*.5-Vector2(-1205.9,-92.5))<0.:back=-back
	var ground: float=minf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)
	var way := (b-a).normalized()
	var mid := (a+b)*.5+back*.5
	rect(Transform3D(Basis(U,-way.angle()),Vector3(mid.x,ground,mid.y)),a.distance_to(b),float(q[4]))
	if t.restoring:return
	var foot := [a,b,b+back,a+back]
	var tall := [float(q[5]),float(q[6]),float(q[6]),float(q[5])]
	for i in 4:
		var j := (i+1)%4
		var l := Vector3(foot[i].x,ground,foot[i].y)
		var r := Vector3(foot[j].x,ground,foot[j].y)
		var run := l.distance_to(r)
		t.quad("plaster",l-U*1.2,r-U*1.2,r+U*1.5,l+U*1.5,Color("dad7cd"),Rect2(0,0,run,2.7))
		t.quad("planks",l+U*1.5,r+U*1.5,r+U*tall[j],l+U*tall[i],Color("857c70"),Rect2(0,0,run,2.))
	var out := Vector3(back.x,0,back.y).normalized()*.3
	var side := Vector3(way.x,0,way.y)*.25
	var top := []
	for i in 4:
		var p := Vector3(foot[i].x,ground+tall[i]+.06,foot[i].y)
		top.append(p+(out if i>1 else -out)+(side if i in [1,2] else -side))
	t.quad("steel_wall",top[0],top[1],top[2],top[3],Color("55504c"),Rect2(0,0,6.,9.))
	t.quad("planks",top[0]-U*.16,top[1]-U*.16,top[1],top[0],Color("4a4039"),Rect2(0,0,6.,.16))
	var g := Transform3D(Basis(U,-way.angle()),Vector3(a.x,ground,a.y).lerp(Vector3(b.x,ground,b.y),.52)-out*.12)
	part(g,Vector3.ZERO,2.7,2.1,.06,Color("1d1d1f"),"steel_wall")


func shutters(v: Dictionary) -> void:
	if t.restoring:return
	var f := frame_of(v.rect,float(v.y))
	var w: float=v.rect[2]
	var d: float=v.rect[3]
	for q: Array in v.win:
		if float(q[2])>2.:continue
		var g := pos(f,0,0,d*.5)
		match int(q[0]):
			1:g=pos(f,w*.5,0,0,PI*.5)
			2:g=pos(f,0,0,-d*.5,PI)
			3:g=pos(f,-w*.5,0,0,-PI*.5)
		for s: int in [-1,1]:part(pos(g,float(q[1])+s*(float(q[3])*.5+.3),float(q[2])-.04,.05),Vector3.ZERO,.46,float(q[4])+.08,.05,Color(v.shutters),"planks")


func corner_(s: Dictionary) -> void:
	# Corner of Kamyshlinskaya and Butuzova, panorama (-1312,390): a post with two
	# struts, the transformer on its stand, A-shaped posts and the cables between.
	var q: Array=s.tripod
	var foot: Vector3=t.gy(q[0],q[1])
	var top := foot+U*float(q[2])
	obstacle(foot,.2,6)
	for p: Array in q[3]:obstacle(t.gy(p[0],p[1]),.2,6)
	for a: Array in s.apoles:
		for k: float in [-1.,1.]:obstacle(t.gy(float(a[0])+cos(a[3])*k*1.3,float(a[1])+sin(a[3])*k*1.3),.18,6)
	post_(s.single)
	var r: Array=s.kiosk
	var f := Transform3D(Basis(U,-float(r[4])),t.gy(r[0],r[1]))
	rect(f,float(r[2])+1.6,float(r[3])+.6)
	if t.restoring:return
	var grey := Color("aba699")
	rod(foot-U*.4,top,.17,grey,"stone",8,.12)
	part(Transform3D(Basis(U,.4),foot),Vector3(0,2.6,.17),.24,.34,.012,Color("e3bd2e"),"enamel")
	for p: Array in q[3]:
		rod(t.gy(p[0],p[1])-U*.4,top-U*.9,.15,grey.darkened(.05),"stone",8,.11)
	part(Transform3D(Basis(U,.4),top),Vector3(0,-.95,0),.5,.08,.5,Color("55585a"),"steel")
	var heads := [top]
	for a: Array in s.apoles:
		var m: Vector3=t.gy(a[0],a[1])
		var peak := m+U*float(a[2])
		var side := Vector3(cos(a[3]),0,sin(a[3]))
		for k: float in [-1.,1.]:rod(t.gy(m.x+side.x*k*1.3,m.z+side.z*k*1.3)-U*.4,peak+side*k*.1,.15,Color("8f8674"),"stone",7,.1)
		for y: float in [-.25,-1.1]:
			var g := Transform3D(Basis(U,-float(a[3])),peak+U*y)
			part(g,Vector3.ZERO,1.9,.1,.1,Color("3d4042"),"steel")
			for x: float in [-.85,0.,.85]:ball(g*Vector3(x,.2,0),Vector3(.07,.13,.07),Color("4a2f28"),"enamel",6)
		heads.append(peak)
	# Pale steel box on a stand with two square turrets for the leads.
	var w: float=r[2]
	var d: float=r[3]
	var tone := Color("bcc5ca")
	for x: int in [-1,1]:
		for z: int in [-1,1]:part(f,Vector3(x*(w*.5-.15),-.4,z*(d*.5-.15)),.18,1.3,.18,Color("6c4a3c"),"steel")
	part(f,Vector3(.7,.85,0),w+1.5,.09,d+.4,Color("5f4438"),"steel")
	part(f,Vector3(0,.94,0),w,2.7,d,tone,"enamel")
	part(f,Vector3(0,3.64,0),w+.16,.1,d+.16,tone.darkened(.15),"enamel")
	for x: float in [-w*.42,.02]:part(f,Vector3(x,1.05,d*.5+.012),.03,2.45,.02,tone.darkened(.35),"enamel")
	part(f,Vector3(.35,2.2,d*.5+.02),.22,.26,.012,Color("d9b437"),"enamel")
	for x: float in [-.72,.62]:
		part(f,Vector3(x,3.7,-.1),.72,1.5,.8,tone.lightened(.08),"enamel")
		part(f,Vector3(x,5.2,-.1),1.05,.12,1.1,Color("cfd4d5"),"enamel")
		for k: float in [-.36,0.,.36]:ball(f*Vector3(x+k,5.42,.28),Vector3(.06,.13,.06),Color("4a2f28"),"enamel",6)
	# Railing of the stand on the side of the steps.
	for x: float in [w*.5+.15,w*.5+1.3]:
		for z: int in [-1,1]:rod(f*Vector3(x,.9,z*(d*.5+.1)),f*Vector3(x,1.95,z*(d*.5+.1)),.025,Color("4a3a33"),"enamel",4)
	for y: float in [1.4,1.95]:
		for z: int in [-1,1]:rod(f*Vector3(w*.5+.15,y,z*(d*.5+.1)),f*Vector3(w*.5+1.3,y,z*(d*.5+.1)),.022,Color("4a3a33"),"enamel",4)
	for k in 3:part(f,Vector3(w*.5+1.75+k*.28,.6-k*.27,0),.3,.05,.8,Color("5f4438"),"steel")
	var lead := f*Vector3(0,5.5,.2)
	for k: Array in [[heads[0],heads[1]],[heads[0],heads[2]],[heads[2],lead],[heads[1],lead],[heads[0],t.gy(s.next[0],s.next[1])+U*float(s.next[2])]]:
		for o: float in [0.,.45]:
			var last: Vector3=k[0]-U*(.2+o)
			for n in 8:
				var u := (n+1)/8.
				var c := (k[0] as Vector3).lerp(k[1],u)-U*(.2+o+4.*u*(1.-u)*.5)
				rod(last,c,.014,Color("26282a"),"enamel",3)
				last=c


func gates_white(v: Dictionary) -> void:
	# White steel leaves with a wicket, a strip of windows above, blue west end.
	if t.restoring:return
	var f := frame_of(v.rect,float(v.y))
	var w: float=v.rect[2]
	var d: float=v.rect[3]
	var g := side_of(f,w,d,0)
	for k in 5:
		var x := -9.8+k*4.8
		part(pos(g,x,0,0),Vector3(0,.05,.03),3.1,3.3,.06,Color("e9ebea"),"enamel")
		part(pos(g,x,0,0),Vector3(0,.05,.065),.05,3.3,.02,Color("8f8a82"),"enamel")
		part(pos(g,x+.75,0,0),Vector3(0,.2,.068),1.,2.05,.02,Color("d3d6d6"),"enamel")
		part(pos(g,x+.75,0,0),Vector3(0,.24,.078),.93,1.97,.02,Color("eceeed"),"enamel")
		for s: float in [-1.62,1.62]:part(pos(g,x+s,0,0),Vector3(0,.0,.04),.1,3.4,.08,Color("9b7058"),"enamel")
		if k<4:part(pos(g,x+2.4,0,0),Vector3(0,3.45,.03),4.,.5,.04,Color("4a5052"),"enamel")
	part(g,Vector3(0,4.02,.1),w+.5,.22,.3,Color("e6e6e0"),"enamel")
	part(pos(g,-9.8,0,1.),Vector3(0,-.25,0),3.6,.34,2.,Color("b9b3a6"),"stone")
	part(pos(g,-5.,0,1.),Vector3(0,-.25,0),3.6,.34,2.,Color("b9b3a6"),"stone")
	for i: int in [1,3]:
		var e := side_of(f,w,d,i)
		if (e.origin-f.origin).x>0.:continue
		part(e,Vector3(0,.2,.03),d,4.,.05,Color("23509b"),"steel_wall")
		part(e,Vector3(0,2.5,.07),3.2,.95,.04,Color("dfe4e6"),"enamel")


func pointer(q: Array) -> void:
	# Yellow board of a stone-cutter with an arrow to the yard, both on a panorama.
	var p: Vector3=t.gy(q[0],q[1])
	var look := Vector3(-1174.8-float(q[0]),0,770.2-float(q[1]))
	var f := Transform3D(Basis(U,atan2(look.x,look.z)),p)
	t.rail(Town.v2(f*Vector3(-.95,0,0)),Town.v2(f*Vector3(.95,0,0)))
	if not t.restoring:
		part(f,Vector3(0,-.1,-.04),q[2],1.9,.06,Color("8f9596"),"steel_wall")
		part(f,Vector3(0,.85,.02),1.9,.92,.03,Color("f0cf2a"),"enamel")
		part(f,Vector3(-.08,1.06,.04),1.05,.055,.01,Color("26241f"),"paint")
		for s: int in [-1,1]:
			part(f.translated_local(Vector3(.4,1.0875,0)).rotated_local(B,s*.55),Vector3(-.09,-.028,.041),.24,.055,.01,Color("26241f"),"paint")
	letters("ПАМЯТНИКИ",f.translated_local(Vector3(0,1.5,.045)),1.6,.24,Color("26241f"),.02)


func lattice(q: Array) -> void:
	# Lattice mast of a mobile operator with a ring of aerials.
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.9,4)
	if t.restoring:return
	var h: float=q[2]
	var tone := Color("a9adad")
	var at := func(k: int,y: float) -> Vector3:
		return p+Basis(U,k*TAU/3.)*Vector3(0,0,lerpf(.85,.4,y/h))+U*y
	for k in 3:
		rod(at.call(k,0.)-U*.3,at.call(k,h),.055,tone,"enamel",5,.04)
		for i in 14:
			var y := i*h/14.
			rod(at.call(k,y),at.call((k+1)%3,y+h/14.),.022,tone,"enamel",4)
	for k in 3:
		for y: float in [h-1.6,h-4.4]:
			var g := Transform3D(Basis(U,k*TAU/3.+.4),p+U*y)
			part(g,Vector3(0,0,.95),.28,1.9,.13,Color("dfe2e2"),"enamel")
			part(g,Vector3(0,.8,.55),.06,.06,.8,tone,"enamel")


func post_(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.16,6)
	if t.restoring:return
	rod(p-U*.4,p+U*float(q[2]),.15,Color("aaa598"),"stone",6,.1)


func wires_(rows: Array) -> void:
	# Three wires on short crossarms to the lane, one cable further west.
	var before := []
	for i in rows.size():
		var q: Array=rows[i]
		var p: Vector3=t.gy(q[0],q[1])+U*(float(q[2])-.25)
		var now := [p+B*.55+U*.1,p-B*.55+U*.1,p+U*.35] if i<6 else [p]
		if i<6:
			part(Transform3D(Basis(U,PI*.5),p),Vector3(0,0,0),1.3,.08,.08,Color("5f6260"),"steel")
			for e: Vector3 in now:ball(e,Vector3(.04,.07,.04),Color("d8dad4"),"enamel",5)
		for k in now.size():
			if before.is_empty():break
			var a: Vector3=before[mini(k,before.size()-1)]
			var last := a
			for n in 6:
				var u := (n+1)/6.
				var c := a.lerp(now[k],u)-U*(4.*u*(1.-u)*.55)
				rod(last,c,.014,Color("2a2c2d"),"enamel",3)
				last=c
		before=now


func slack(a: Array,b: Array,down: float) -> void:
	var p: Vector3=t.gy(a[0],a[1])+U*(float(a[2])-down)
	var q: Vector3=t.gy(b[0],b[1])+U*(float(b[2])-down)
	var last := p
	for n in 8:
		var u := (n+1)/8.
		var c := p.lerp(q,u)-U*(4.*u*(1.-u)*.7)
		rod(last,c,.014,Color("2a2c2d"),"enamel",3)
		last=c


func plate_(q: Array) -> void:
	# Road sign on a thin post with a white plate below, grey behind.
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.06,6)
	if t.restoring:return
	var f := Transform3D(Basis(U,float(q[2])),p)
	rod(p-U*.4,p+U*2.9,.03,Color("9a9d9e"),"enamel",7)
	part(f,Vector3(0,1.55,.04),.6,.5,.015,Color("eceeec"),"enamel")
	part(f,Vector3(0,1.55,.028),.6,.5,.006,Color("5d6366"),"enamel")
	part(f,Vector3(0,1.76,.05),.42,.06,.006,Color("202325"),"paint")
	part(f,Vector3(.18,1.62,.05),.06,.2,.006,Color("202325"),"paint")
	var rings := [[.42,Color("eceeec"),0.],[.3,Color("e8b52a"),.004]] if q[3]=="main" else [[.44,Color("c0322c"),0.],[.29,Color("eceeec"),.004]]
	for r: Array in rings:
		for s: int in [1,-1]:
			var z := .05+float(r[2]) if s>0 else .03
			var col: Color=r[1] if s>0 else Color("5d6366")
			var pts := []
			var n := 4 if q[3]=="main" else 3
			for i in n:
				var a := -PI*.5+TAU*i/n
				pts.append(f*Vector3(s*cos(a)*float(r[0]),2.5+sin(a)*float(r[0]),z))
			t.quad("paint",pts[0],pts[1],pts[2],pts[3] if n==4 else pts[2],col,Rect2(0,0,.4,.4))


func bins(q: Array) -> void:
	# Shed of grey sheets for refuse containers, open towards the road.
	var f := Transform3D(Basis(U,-float(q[4])),t.gy(q[0],q[1]))
	var w: float=q[2]
	var d: float=q[3]
	rect(f,w,d)
	if t.restoring:return
	var c := Color("a4a9aa")
	part(f,Vector3(0,-.15,0),w+.5,.2,d+.8,Color("b0aaa0"),"stone")
	for s: int in [-1,1]:part(f,Vector3(s*w*.5,.05,0),.05,2.,d,c,"steel_wall")
	part(f,Vector3(0,.05,-d*.5),w,2.,.05,c,"steel_wall")
	part(f,Vector3(0,2.05,0),w+.3,.06,d+.4,Color("7d8486"),"steel_wall")
	for x: float in [-1.05,.05,1.1]:
		part(f,Vector3(x,.12,-.1),.95,1.05,.95,Color("4d6a4f") if x<0. else Color("5b6468"),"steel_wall")


func spoil(q: Array) -> void:
	# Spoil heap: a low cone of dug earth with lumps.
	var c: Vector3=t.gy(q[0],q[1])
	var r: float=q[2]
	var last := []
	for ring in 4:
		var row := []
		for i in 14:
			var a := TAU*i/14.
			var k: float=r*[1.,.72,.4,.05][ring]*(1.+.16*sin(a*3.+r*5.)+.07*sin(a*7.))
			var v: Vector3=t.gy(float(q[0])+cos(a)*k,float(q[1])+sin(a)*k*.8)
			row.append(v+U*float(q[3])*([-.12,.46,.86,1.][ring]+.07*sin(a*5.+ring)))
		if last.size():
			for i in 14:
				var j := (i+1)%14
				t.quad("stone",row[i],row[j],last[j],last[i],Color("5a3d2e").lerp(Color("6f4f3b"),dice.randf()),Rect2(0,0,.6,.5))
		last=row
	for i in 22:
		var a := dice.randf()*TAU
		var k := r*dice.randf_range(.5,1.25)
		var s := dice.randf_range(.05,.16)
		part(Transform3D(Basis(U,dice.randf()*TAU),t.gy(float(q[0])+cos(a)*k,float(q[1])+sin(a)*k*.8)+U*float(q[3])*maxf(0.,1.-k/r)*.8),Vector3(0,-.02,0),s*1.4,s*.8,s,Color("5f4333"),"stone")


func arch_gate(q: Array) -> void:
	# Dark wrought gates under an arched canopy, copper rosettes on the leaves.
	var w: float=q[3]
	var f := Transform3D(Basis(U,-float(q[2])),t.gy(q[0],q[1]))
	var iron_ := Color("3d2116")
	var copper := Color("b5622c")
	for s: int in [-1,1]:
		part(f,Vector3(s*(w*.5+.05),-.3,0),.18,2.7,.3,iron_,"enamel")
		part(f,Vector3(s*w*.5-s*.62,0,0),.09,2.3,.14,iron_,"enamel")
	part(f,Vector3(0,.12,0),w,.1,.12,iron_,"enamel")
	var last := Vector3.ZERO
	for i in 17:
		var u := (i-8.)/8.
		var v := Vector3(u*(w*.5+.25),2.25+.85*sqrt(maxf(0.,1.-u*u*.96)),0)
		if i:
			var m := (v+last)*.5
			var turn := atan2(v.y-last.y,v.x-last.x)
			var l := v.distance_to(last)+.04
			# Canopy of brown sheets and the ironwork below its edge.
			part(f.translated_local(m).rotated_local(B,turn),Vector3(0,.1,0),l,.05,1.1,Color("5a3324"),"steel_wall")
			for z: float in [-.12,.12]:part(f.translated_local(m).rotated_local(B,turn),Vector3(0,-.03,z),l,.07,.05,iron_,"enamel")
			rod(f*Vector3(m.x,1.95,0),f*Vector3(m.x,m.y,0),.018,iron_,"enamel",4)
			if i%2:
				for k in 6:
					var a := TAU*k/6.
					var b := TAU*(k+1)/6.
					var o := Vector3(m.x,lerpf(2.,m.y,.55),.05)
					rod(f*(o+Vector3(cos(a),sin(a),0)*.13),f*(o+Vector3(cos(b),sin(b),0)*.13),.02,copper,"enamel",4)
		last=v
	for z: float in [-.1,.1]:
		for x: float in [-1.35,0.,1.35]:
			for k in 8:
				var a := TAU*k/8.
				part(f.translated_local(Vector3(x,1.15,z)).rotated_local(B,a),Vector3(0,.14,0),.05,.26,.03,copper,"enamel")
		for x: float in [-2.05,-.7,.7,2.05]:rod(f*Vector3(x,.2,z),f*Vector3(x,2.,z),.022,iron_.lightened(.12),"enamel",5)


func lantern(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])+U*8.2
	rod(p,p+B*.9+U*.45,.025,Color("7b7f80"),"enamel",5)
	part(Transform3D(Basis.IDENTITY,p+B*1.05+U*.42),Vector3.ZERO,.2,.1,.5,Color("8d9192"),"enamel")


func pallet(q: Array) -> void:
	# Grey blocks in film on wooden pallets.
	var p: Vector3=t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,float(q[2])),p)
	rect(f,1.2,1.)
	if t.restoring:return
	part(f,Vector3(0,-.05,0),1.2,.2,1.,Color("8a7358"),"planks")
	part(f,Vector3(0,.15,0),1.14,.95,.94,Color("b5b4ae"),"brickw")


func stump(q: Array) -> void:
	# Dead poplar: a tall trunk without bark, a few broken branches.
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.3,8)
	if t.restoring:return
	var rng := RandomNumberGenerator.new()
	rng.seed=1298
	var h: float=q[2]
	var last := p-U*.4
	var thick := .36
	for i in 7:
		var c := p+U*h*(i+1)/7.+Vector3(sin(i*1.7)*.12+i*.05,0,cos(i*1.3)*.1)
		rod(last,c,thick,Color("b39a80").lerp(Color("94806a"),rng.randf()),"planks",9,thick*.86)
		thick*=.86
		if i>1:
			for k in 2:
				var side := Basis(U,rng.randf()*TAU).z
				bough(c,(side+U*rng.randf_range(.1,.7)).normalized(),rng.randf_range(.7,1.5),.05+thick*.12,2,rng)
		last=c


func fallen(q: Array) -> void:
	var a: Vector3=t.gy(q[0],q[1])+U*.25
	var b: Vector3=t.gy(q[2],q[3])+U*1.6
	var rng := RandomNumberGenerator.new()
	rng.seed=77
	rod(a,b,.13,Color("9a7f68"),"planks",7,.06)
	var way := (b-a).normalized()
	for i in 17:
		var c := a.lerp(b,.14+i*.052)
		var side := Basis(U,rng.randf()*TAU).z
		bough(c,(way+side*.6+U*rng.randf_range(.15,.6)).normalized(),rng.randf_range(.8,1.5),.045,3,rng)


func balcony(q: Array) -> void:
	# Raspberry balcony in the eastern gable of the yellow brick house.
	var g := Transform3D(Basis(U,PI*.5),t.gy(q[0],q[1]))
	part(g,Vector3(0,4.,0),2.9,.14,1.2,Color("8c2c3c"),"enamel")
	part(g,Vector3(0,4.14,.56),2.9,.95,.05,Color("9a2f41"),"steel_wall")
	for s: float in [-1.42,1.42]:part(g,Vector3(s,4.14,0),.05,.95,1.2,Color("9a2f41"),"steel_wall")


func pavement(rows: Array) -> void:
	# Narrow asphalt pavement behind a kerb.
	var line := []
	for i in rows.size():
		var q: Array=rows[i]
		line.append([q[0],q[1]])
		if i==0:continue
		var p: Array=rows[i-1]
		var c := [t.gy(p[0],p[1])+U*.13,t.gy(q[0],q[1])+U*.13,t.gy(q[2],q[3])+U*.09,t.gy(p[2],p[3])+U*.09]
		if (c[1]-c[0]).cross(c[3]-c[0]).y<0.:c=[c[1],c[0],c[3],c[2]]
		laid(c[0],c[1],c[2],c[3],[Color(.1,0.,1.),Color(.1,0.,1.),Color(.35,0.,1.),Color(.35,0.,1.)],"village_walk")
	kerb(line,Color("a7a297"))
