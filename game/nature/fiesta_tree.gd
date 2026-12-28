extends RefCounted
## The two artificial firs have individual frames and ornaments. Several
## hundred folded, drooping boughs share one instanced needle mesh.
const Kit:=preload("res://game/nature/fiesta_mesh.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const FRAME:=Color("34423a")
const WOOD:=Color("142f27")
const GOLD:=Color("f7c96a")
const LIGHT:=Color("ffe7b9")
const GLASS:=[Color("b14156"),Color("eae1c9"),Color("dab553"),Color("93aac2"),Color("944e65")]
const LED:=[Color("e589ff"),Color("ffc76c"),Color("ff5f71"),Color("2cff98"),Color("777bff"),Color("a7eaff")]
var rng:=RandomNumberGenerator.new()
var main:=Kit.new()
var trim:=Kit.new()
var bulbs:=Kit.new()
var boughs:Array[Transform3D]=[]
var tint:=PackedColorArray()
var big:bool
var hem:float
var tip:float
var width:float

func radial(a:float)->Vector3:
	return Vector3(sin(a),0,cos(a))

func radius(y:float)->float:
	var t:=clampf((tip-y)/(tip-hem),.0,1.)
	return .086+(width-.086)*pow(t,.971)

func spray(m:Kit,a:Vector3,b:Vector3,side:Vector3,cell:int,fold:float,light:float)->void:
	var i:=m.p.size()
	var area:=Vector2(cell%2,cell/2)*.5
	var normals:=(b-a).cross(side).normalized()
	if normals.z<0.:normals=-normals
	for k in 3:
		var t:=k*.5
		var bud:=a.lerp(b,t)+U*(.12*t*(1.-t))
		for s in 3:
			var u:=s*.5
			var w:=u-.5
			var v:=bud+side*(w*(.897+.103*t))
			if s==1:v+=normals*fold
			var norm:=(Vector3(.0,.143,.819)+normals*.47+side.normalized()*(w*.73)+U*(.45-t*.83)).normalized()
			m.point(v,norm,Color(light*lerpf(.426,1.,t),t,.0),area+Vector2(.009+.481*u,.009+.481*(1.-t)))
			if k and s:
				var j:=i+k*3+s
				m.join(j-4,j-1,j,j-3)

func prototype(mat:Material)->ArrayMesh:
	var m:=Kit.new()
	# Each stem and its two flanks have different bends and pitches.
	var a:=Vector3(0,.52,-.62)
	var b:=Vector3(0,.0,.0)
	spray(m,a,b,Vector3(.795,.112,.006),0,.087,.871)
	for s:int in [-1,1]:
		var f:=Vector3(s*.078,.269,-.289)
		spray(m,a.lerp(b,.278),f+Vector3(s*.209,-.314,.266),Vector3(.427,s*.041,-s*.174),1,.057,.824)
		spray(m,a.lerp(b,.461),Vector3(s*.148,-.094,-.054),Vector3(.231,s*.204,-s*.275),3,.064,.884)
	spray(m,a.lerp(b,.39),Vector3(-.032,-.041,.051),Vector3(.354,-.227,.097),2,.046,.967)
	spray(m,a.lerp(b,.52),Vector3(.027,.011,.078),Vector3(-.192,-.246,.212),3,.032,.969)
	return m.mesh(mat)

func crown()->void:
	var rows:=47 if big else 30
	var perim:=47 if big else 29
	var rings:=[]
	for i in rows+1:
		var y:=lerpf(hem,tip,float(i)/rows)
		var r:=radius(y)
		var line:=PackedVector3Array()
		for j in perim:
			var p:=radial(j*TAU/perim+sin(i*1.79)*.025)
			var a:=p*maxf(.013,r*.942-rng.randf_range(.18,.32))
			a.y=y+(.0 if not i or i==rows else rng.randf_range(-.128,.074))
			line.append(a)
			if i:
				var k:=(j+perim-1)%perim
				if j:main.quad(rings[i-1][k],line[k],a,rings[i-1][j],WOOD* rng.randf_range(.637,1.08))
		if i:main.quad(rings[i-1][-1],line[-1],line[0],rings[i-1][0],WOOD)
		rings.append(line)
		if i==rows:break
		var count:=maxi(5,roundi(TAU*r/(.426 if big else .372)))
		var off:=rng.randf_range(.0,TAU)
		for j in count:
			var a:=off+TAU*(j+rng.randf_range(-.25,.25))/count
			var f:=(1.174 if big else 1.)*rng.randf_range(.832,1.18)
			var span:=minf(f,r*1.38)
			var scale3:=Vector3(span,lerpf(f,span,.36),minf(f,r*1.136))
			var axes:=Basis(U,a+rng.randf_range(-.283,.283))*Basis(R,rng.randf_range(-.197,.168))
			axes=axes*Basis(B,rng.randf_range(-.415,.415))*Basis.from_scale(scale3)
			var p:=radial(a)*(r+rng.randf_range(-.093,.052))
			p.y=y+(.073+rng.randf()*.065 if not i else rng.randf_range(-.126,.132))
			boughs.append(Transform3D(axes,p))
			tint.append(Color(rng.randf_range(.736,1.132),rng.randf(),f,.0))
	main.shaft(U*(hem-.019),U*(hem+.091),width*.91,width*.93,FRAME,.0,perim,.1,true)
	main.shaft(Vector3.ZERO,U*tip,.119,.052,FRAME,.0,8,.164)
	if not big:
		for i in 12:
			var p:=radial(i*TAU/12)*width*.834
			main.rod(p-U*.087,p+U*.232,.034,FRAME)
			main.rod(p+U*.206,p*.84+U*2.6,.02,FRAME)

func star(o:Vector3,z:Vector3,r:float,gain:float)->void:
	var x:=U.cross(z)
	var rim:=PackedVector3Array()
	for i in 10:
		var a:=i*TAU/10.
		var v:=x*sin(a)+U*cos(a)
		rim.append(o+v*(r if not i%2 else r*.408))
	for i in 10:
		var a:=rim[i]
		var b:=rim[(i+1)%10]
		var tint_:Color=GOLD if i%2 else LIGHT.lerp(GOLD,.362)
		main.tri(o+z*r*.224,a,b,tint_,gain,.93)
		main.tri(o-z*r*.145,b,a,tint_,gain*.81,.82)
		if r>.31:trim.rod(a,b,r*.0217,LIGHT,gain*.672,4,.85)

func finial()->void:
	if big:
		var crown_:=U*24.202
		main.rod(U*23.193,crown_,.046,FRAME)
		for i in 2:star(crown_,radial(i*PI*.5+1.273),.798,2.63)
		bulbs.glow(crown_,GOLD,1.96,.81,.114)
	else:
		var o:=U*11.394
		main.rod(U*10.963,o,.03,FRAME)
		main.bead(o,.168,GOLD,.984,10,.88)
		for s:int in [-1,1]:
			main.shaft(o,o+U*(s*.606),.097,.007,LIGHT,1.504,6,.74)
			for i in 5:
				var dir:=(radial(i*TAU/5.+s*.016)+U*.91*s).normalized()
				main.shaft(o,o+dir*.677,.102,.008,Color("ffe2aa") if i%2 else GOLD,1.418,6,.83)
		bulbs.glow(o,LIGHT,1.476,.854,.107)

func woven()->void:
	# A front-facing star on each of the five lower tiers can be seen
	# from the entrance of the square in the reference photograph.
	for row in 9:
		var y:=1.114+row*1.274
		var r:=radius(y)
		var size:float=[.329,.336,.333,.328,.318,.211,.216,.188,.169][row]
		var count:=maxi(4,min(11,roundi(TAU*r/(3.241*size))))
		for i in count:
			var a:=i*TAU/count+.696+.017*row
			var dir:=radial(a)
			var p:=dir*(r+.067)+U*(y+rng.randf_range(-.061,.061))
			star(p,dir,size,.674)
			trim.rod(p,p-dir*.381,.012,FRAME)
			bulbs.glow(p+dir*.074,LIGHT,size*1.41,.138,.139)
	for i in 17:
		var a:=TAU*i/17
		var prev:=Vector3.ZERO
		for j in 59:
			var y:=lerpf(.34,tip-.251,j/58.)
			var dir:=radial(a+.031*sin(y*3.47+a)+.016*sin(y*1.64))
			var p:=dir*(radius(y)+.056)+U*(y+rng.randf_range(-.046,.046))
			if j and j%2==0:trim.rod(prev,p,.006,FRAME,.0,3)
			if j%2==0:prev=p
			bulbs.glow(p,LIGHT if i%4 else GOLD,.14,rng.randf_range(.411,.848),.124)

func bands()->void:
	# Light strings and suspended glass balls are separate, as in the
	# photograph of the bandshell. The wires carry the unlit daytime view.
	for i in 42:
		var a:=i*TAU/42
		var c:Color=LED[i%LED.size()]
		var prev:=Vector3.ZERO
		for j in 153:
			var y:=lerpf(hem+.028,tip+.076,j/152.)
			var dir:=radial(a+.011*sin(1.39*y+a))
			var p:=dir*(radius(y)+.091)+U*y
			if j and j%8==0:main.rod(prev,p,.015,c*.846,.73,3,.18)
			if j%8==0:prev=p
			bulbs.glow(p+dir*rng.randf_range(-.012,.024)+U*rng.randf_range(-.04,.04),c,.219,rng.randf_range(.868,1.419),.148)
		if i%2:continue
		for j in 11:
			var y:=hem+1.104+j*1.686+rng.randf_range(-.552,.529)
			var dir:=radial(a+PI/42)
			var r:=maxf(.073,(.146-.005*j)*rng.randf_range(.681,1.124))
			var p:=dir*(radius(y)+r*.53)+U*y
			var color:Color=GLASS[rng.randi()%GLASS.size()]
			trim.bead(p,r,color,.166,8,.934)
			trim.rod(p+U*r,p-dir*.21+U*(r+.292),.009,GOLD,.0,3)
			trim.rod(p+U*(r*.871),p+U*(r*1.11),r*.209,GOLD,.248,4,.79)
			bulbs.glow(p+dir*r,LIGHT,.155,.296,.077)

func skirt()->void:
	# Curved panels with a screen-printed design around the base.
	const PANELS:=24
	var base:=5.776
	for j in PANELS:
		var mid:=j*TAU/PANELS
		var z:=radial(mid)
		var x:=U.cross(z)
		var r:=base*cos(PI/PANELS)
		var lo:=radial(mid-PI/PANELS)*base
		var hi:=radial(mid+PI/PANELS)*base
		var light:=Color("e4d1cb") if j%3 else Color("f5e4d2")
		var ruby:=Color("8f2139") if j%3 else Color("952531")
		var q:=main.p.size()
		for k in 4:
			var h:float=[-.158,.914,1.771,hem][k]
			var c:Color=[ruby*.79,ruby,light.lerp(ruby,.17),light][k]
			main.point(lo+U*h,z,c,Vector2(.101,.133))
			main.point(hi+U*h,z,c,Vector2(.101,.133))
			if k:main.join(q+2*k-2,q+2*k,q+2*k+1,q+2*k-1)
		trim.rod(lo,lo+U*hem,.012,Color("693749"))
		for i in 7:
			var h:=rng.randf_range(1.42,2.394) if i<4 else rng.randf_range(.31,1.353)
			var o:=z*(r+.01)+x*rng.randf_range(-.51,.51)+U*h
			var size:=rng.randf_range(.065,.204)
			var color:Color=GLASS[(i+j)%GLASS.size()]
			if i%2==0:
				if i<4:trim.rod(o+U*size,o+U*(hem-h),.005,GOLD)
				for k in 10:
					var v:=x*sin(k*TAU/10)+U*cos(k*TAU/10)
					var w:=x*sin((k+1)*TAU/10)+U*cos((k+1)*TAU/10)
					trim.tri(o+z*.017,o+v*size,o+w*size,color*(.749+v.y*.245),.113,.49)
			else:
				for k in 6:
					var v:=x*sin(k*PI/3)+U*cos(k*PI/3)
					var w:=z.cross(v)
					trim.quad(o-w*.011,o+v*size-w*.006,o+v*size+w*.006,o+w*.011,light,.117)
					trim.tri(o+v*size*.431,o+v*size*.722+w*size*.299,o+v*size*.652,light,.117)
					trim.tri(o+v*size*.431,o+v*size*.722-w*size*.299,o+v*size*.652,light,.117)
	main.shaft(U*(hem-.058),U*hem,base,base,Color("efe3cd"),.086,PANELS,.23,true)

func build(parent:Node3D,pose:Transform3D,tall:bool,mat:Dictionary)->void:
	big=tall
	hem=2.576 if big else .116
	tip=23.518 if big else 11.176
	width=5.162 if big else 2.371
	rng.seed=210384 if big else 78131
	crown()
	finial()
	if big:
		bands()
		skirt()
	else:woven()
	main.place(parent,pose,mat.solid,452. if big else 323.)
	trim.place(parent,pose,mat.solid,166.,false)
	bulbs.place(parent,pose,mat.bulbs,311.,false)
	Kit.copies(parent,pose,prototype(mat.fir),boughs,tint,231. if big else 169.,false)
