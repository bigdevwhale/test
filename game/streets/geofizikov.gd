extends "res://game/streets/gazovikov.gd"
## Geofizikov: pale unpaved lane, the forged fence of no. 5 on a brick base and
## the big gas pipe that dips at the gate of no. 3 and climbs over the road.
## Panoramas ks_s1136, h528748101 to 103, h313783852 to 855.

const GF_LANE := [Vector2(98,2673.5),Vector2(200,2698),Vector2(299,2721.5),Vector2(352,2733),Vector2(396,2742.6),Vector2(409,2751)]
const GF_TRACK := [Vector2(226,2839),Vector2(284,2812.5),Vector2(345,2785),Vector2(409,2753),Vector2(432,2746)]
const GF_FIELD := [Vector2(299,2723),Vector2(296,2742),Vector2(292,2768),Vector2(285,2811)]


## Metres east of (112, 2573) along the road to Vishkina and south of its axis.
func _gf(x: float,n: float) -> Vector2:
	var z := 2573.+(x-112.)*.2 if x<142. else 2579.+(x-142.)*.2222 if x<205. else 2593.+(x-205.)*.2681
	return Vector2(x-.21*n,z+.978*n)


func finish() -> void:
	gravel(GF_LANE,4.8)
	gravel(GF_FIELD,3.6)
	gravel(GF_TRACK,4.4)
	_gf_forged(_gf(204.8,8.6),_gf(195.6,8.6),3)
	_gf_forged(_gf(193.8,8.6),_gf(181.6,8.6),4)
	_gf_forged(_gf(172.6,8.6),_gf(168.6,8.6),1)
	_sheets([_gf(195.4,8.6),_gf(194.,8.6)],1.8,Color("4e352c"))
	_gf_pad()
	_gf_garage_roof()
	# Before the unfinished house: bare earth, rubble and crushed stone (ks_s1136b).
	gravel([Vector2(124.6,2588.4),Vector2(134.,2590.4),Vector2(147.,2593.2)],8.6,0.,.22)
	gravel([Vector2(127.,2596.4),Vector2(136.,2598.2),Vector2(145.,2600.2)],6.4,0.,.12)
	heap(142.6,2597.2,1.9,1.05,.75)
	heap(144.8,2598.6,1.4,.7,.6)
	heap(130.6,2596.6,1.7,.6,.15)
	heap(127.4,2594.4,1.3,.45,.9)
	_gf_pipe()
	super.finish()


func _gf_forged(a: Vector2,b: Vector2,n: int) -> void:
	var brick := Color("c08a58")
	var bronze := Color("a4501e")
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		var f := Transform3D(Basis(U,-(b-a).angle()),t.gy(p.x,p.y))
		part(f,Vector3(0,-.4,0),.42,2.25,.42,brick,"brickw")
		part(f,Vector3(0,1.85,0),.52,.08,.52,Color("5a4038"),"metal")
		if i==n:break
		var q := a.lerp(b,(i+1.)/n)
		var g := f.origin
		var h := t.gy(q.x,q.y)
		var x := g.direction_to(h)
		var z := x.cross(U).normalized()
		var l := g.distance_to(h)-.42
		var m := Transform3D(Basis(x,z.cross(x),z),(g+h)*.5)
		part(m,Vector3(0,-.4,0),l,1.15,.3,brick,"brickw")
		part(m,Vector3(0,.75,0),l,.06,.36,Color("d5cdb8"),"stone")
		# Arched frame, a dark sheet behind the scrolls.
		for k in 8:
			var u := (k+.5)/8.-.5
			part(m,Vector3(u*l,.84,-.03),l/8.,.62+.34*cos(u*PI),.02,Color("7a3a1a"),"metal")
			var u0 := k/8.-.5
			var u1 := (k+1.)/8.-.5
			rod(m*Vector3(u0*l,1.47+.34*cos(u0*PI),.02),m*Vector3(u1*l,1.47+.34*cos(u1*PI),.02),.025,bronze,"enamel",5)
			rod(m*Vector3(u*l,.84,.03),m*Vector3(u*l,1.42+.34*cos(u*PI),.03),.014,Color("26201e"),"enamel",4)
		rod(m*Vector3(-l*.5,1.2,.03),m*Vector3(l*.5,1.2,.03),.02,bronze,"enamel",4)
	t.rail(a,b,minf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)-.2,maxf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)+1.8)


func _gf_pipe() -> void:
	var c := Color("c9a63c")
	var post := Color("33302f")
	var line: Array[Vector3] = []
	# x, metres from the axis, height of the pipe, post below it or not.
	for q: Array in [[222.,6.6,2.3,1],[213.,6.6,2.5,1],[206.4,6.6,3.2,1],[205.8,6.6,3.2,0],[205.4,6.6,1.7,0],[195.,6.6,1.9,1],[184.,6.6,2.,1],[177.,6.6,2.3,1],[172.8,6.6,2.4,1],[171.4,6.6,2.4,0],[171.4,6.6,.7,0],[168.4,6.6,.7,0],[168.4,6.6,2.3,0],[166.8,6.6,2.3,0],[166.8,6.6,5.4,0],[166.,6.4,5.6,1],[163.,-5.6,5.6,1],[163.,-5.6,2.2,0]]:
		var p := _gf(q[0],q[1])
		var g := t.gy(p.x,p.y)
		line.append(g+U*float(q[2]))
		if q[3]:
			rod(g-U*.3,g+U*float(q[2]),.05 if q[2]<4. else .09,post,"enamel",7)
			obstacle(g,.08,5)
	_gz_line(line,c,.075)
	# Over the lane at the corner of no. 27.
	var a := t.gy(437.4,2722.4)
	var b := t.gy(438.6,2723.2)
	var e := t.gy(457.4,2727.4)
	for g: Vector3 in [b,e]:
		rod(g-U*.3,g+U*5.3,.08,post,"enamel",7)
		obstacle(g,.1,6)
	_gz_line([a+U*.3,a+U*4.2,b+U*5.3,e+U*5.3,e+U*2.2],c,.045)


# Concrete before nos. 3 and 5, cast in slabs, from the garages to the road.
func _gf_pad() -> void:
	for i in 18:
		var x := 167.4+i*2.6
		for j in 3:
			var n := 2.7+j*1.95
			var c := Color("b3a68d").lightened(.05*sin(i*2.3+j*4.1))
			var a := _gf(x,n+1.95)
			var b := _gf(x+2.57,n+1.95)
			var e := _gf(x+2.57,n+.02)
			var g := _gf(x,n+.02)
			t.quad("stone",t.gy(a.x,a.y)+U*.035,t.gy(b.x,b.y)+U*.035,t.gy(e.x,e.y)+U*.035,t.gy(g.x,g.y)+U*.035,c,Rect2(x,n,2.57,1.93))


# Lean turquoise roof of the lower garage at no. 11 (ks_s1136h528748128).
func _gf_garage_roof() -> void:
	var f := Transform3D(Basis(U,2.88),t.gy(249.,2614.3))
	var c := Color("3f9f90")
	var d := 3.4
	var p := f*Vector3(-3.7,2.5,d)
	var q := f*Vector3(3.7,2.5,d)
	var r := f*Vector3(3.7,3.75,-1.2)
	var s := f*Vector3(-3.7,3.75,-1.2)
	t.quad("metal",p,q,r,s,c,Rect2(0,0,7.4,5.2))
	t.quad("metal",q,p,s,r,c.darkened(.4),Rect2(0,0,7.4,5.2))
	for u: float in [-3.4,3.4]:t.quad("stone",f*Vector3(u,2.4,d-.3),f*Vector3(u,2.4,-1.2),f*Vector3(u,3.7,-1.2),f*Vector3(u,2.5,d-.3),Color("b9ab8c"),Rect2(0,0,5,1.2))
