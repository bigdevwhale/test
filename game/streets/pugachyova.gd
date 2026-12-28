extends "res://game/streets/lzjbi.gd"
## Unpaved Pugachyova, Yuzhnaya, Zheleznodorozhnaya, Yakovleva, Khairutdinova
## and their lanes: axes, widths and colour from the overhead picture. Slabs and
## broken brick are on atmos_s1003, the plank shed on atmos_s1031, the pylon on
## ks_s1007a.

const PG_LANES := [
	[5,[Vector2(491.5,3331.2),Vector2(466.1,3549.7),Vector2(463,3614)]],
	[4.2,[Vector2(463,3614),Vector2(466,3650),Vector2(470,3690),Vector2(472.1,3703.8)]],
	[4.4,[Vector2(466.1,3549.7),Vector2(639.1,3565.8),Vector2(669.9,3580.2),Vector2(676.9,3601.8)]],
	[4.8,[Vector2(676.9,3601.8),Vector2(698.5,3586.7),Vector2(714,3568.3),Vector2(712.4,3546.6),Vector2(694,3525),Vector2(666,3507),Vector2(642.6,3493),Vector2(613,3482.6),Vector2(589.7,3474.7),Vector2(569,3472),Vector2(554,3476)]],
	[4.4,[Vector2(417.9,3718.9),Vector2(472.1,3703.8),Vector2(539.9,3690.3),Vector2(562,3672),Vector2(617.4,3638),Vector2(615,3602.5)]],
	[4.6,[Vector2(421.8,3768.5),Vector2(498,3741),Vector2(520.4,3738.1),Vector2(563,3703),Vector2(633.2,3656.5),Vector2(658.5,3600.8)]],
	[4.8,[Vector2(421,3782.5),Vector2(455.2,3810.3),Vector2(477,3817.1),Vector2(491.8,3842.3),Vector2(507.6,3849.1),Vector2(561.1,3851.3),Vector2(585.1,3849.2),Vector2(610,3841.7),Vector2(682.7,3829),Vector2(750.1,3820.1),Vector2(828.2,3837.6)]],
	[4,[Vector2(610,3841.7),Vector2(607.3,3836.1),Vector2(607.5,3798.2)]],
	[4.4,[Vector2(607.5,3798.2),Vector2(736.5,3775.5),Vector2(866.3,3757.1)]],
	[4.8,[Vector2(668.8,3743.3),Vector2(806,3713.5),Vector2(840.7,3705.5)]],
	[4.6,[Vector2(423.5,3882.1),Vector2(468.2,3892),Vector2(538.7,3892.2),Vector2(616.8,3897.3),Vector2(624.8,3906.3),Vector2(796.1,3924.6),Vector2(819.3,3926.6)]],
	[5,[Vector2(819.3,3926.6),Vector2(828.2,3837.6),Vector2(833.1,3795),Vector2(862.1,3781),Vector2(866.3,3757.1),Vector2(878.7,3735.7),Vector2(860,3707.9)]],
	[6.4,[Vector2(313.7,3922.6),Vector2(374.2,3934.5),Vector2(411.5,3942),Vector2(511,3962),Vector2(605.4,3980.9),Vector2(636.9,3987.5),Vector2(700,3998),Vector2(813.2,3991.9)]],
	[5.6,[Vector2(-328.5,3951.4),Vector2(-307,3948),Vector2(-259.5,3962),Vector2(-174.9,3989.5),Vector2(-105.1,4018.5),Vector2(-11.5,4066.4),Vector2(59.3,4090.8),Vector2(113.2,4109.4),Vector2(207.1,4134.9),Vector2(241.7,4144.4),Vector2(303.1,4155.9),Vector2(321.1,4147.6),Vector2(458.4,4184.7),Vector2(508,4198.1),Vector2(649.6,4215.4),Vector2(834.1,4228.3)]],
	[4.4,[Vector2(321.1,4147.6),Vector2(342.6,4111.2),Vector2(352.4,4103),Vector2(365.5,4102.5),Vector2(415.7,4123.5),Vector2(448.8,4129.4),Vector2(458.7,4145.1),Vector2(458.4,4184.7)]],
	[3.6,[Vector2(207.1,4134.9),Vector2(216,4108.3),Vector2(222.6,4065.1),Vector2(220.2,4042.3)]],
	[4.6,[Vector2(310.6,4152.6),Vector2(321.8,4171.5),Vector2(322.8,4236.1)]],
	[5,[Vector2(322.8,4236.1),Vector2(356.4,4250.7),Vector2(475.7,4283.3),Vector2(509.5,4281.3),Vector2(647.6,4276.5),Vector2(809.8,4286)]],
	[4.8,[Vector2(322.8,4236.1),Vector2(297.7,4256.7),Vector2(330.8,4283.3),Vector2(374.9,4308.8),Vector2(446.6,4336.4),Vector2(480.2,4343.4),Vector2(522.3,4340.5)]],
	[5,[Vector2(508,4198.1),Vector2(509.5,4281.3),Vector2(509.8,4298.5),Vector2(522.3,4340.5),Vector2(526.5,4354.7),Vector2(543,4384.9)]],
	[4.8,[Vector2(650.6,4135.4),Vector2(649.6,4215.4),Vector2(647.6,4276.5),Vector2(647.4,4332.5)]],
]


func finish() -> void:
	for q: Array in PG_LANES:gravel(q[1],q[0])
	_pg_slabs()
	_pg_slab_row()
	_pg_shed()
	var near := _pg_pylon(727.,3585.,16.5)
	var far := _pg_pylon(827.5,3672.5,16.5)
	if not t.restoring:
		for y: float in [.68,.81,.94]:
			var arm := 2.6 if y<.9 else 1.9
			for s: float in [-1.,1.]:_pg_wire(near*Vector3(s*arm,16.5*y-.7,0),far*Vector3(s*arm,16.5*y-.7,0),2.6)
	_pg_strut_pole()
	super.finish()


# Hollow floor slabs in two piles beside the lane and a heap of broken brick.
func _pg_slabs() -> void:
	var f := Transform3D(Basis(U,.25),t.gy(431.2,3710.))
	rect(f,2.9,3.4)
	_pg_bricks(427.4,3711.6)
	if t.restoring:return
	for u: float in [-.74,.74]:
		for i in 6:part(f,Vector3(u+.03*sin(i*2.+u),.12+i*.27,.04*sin(i*3.)),1.3,.22,3.2,Color("8f8474").darkened(.07*(i%3)),"concrete_panel")
	for i in 5:part(f,Vector3(-.74,.12+i*.27+.05,1.62),1.1,.1,.02,Color("4c4640"),"paint")
	for i in 5:part(f,Vector3(.74,.12+i*.27+.05,1.62),1.1,.1,.02,Color("4c4640"),"paint")


# Broken red brick, about a hundred pieces over a low mound.
func _pg_bricks(x: float,z: float) -> void:
	heap(x,z,1.5,.42,.1)
	if t.restoring:return
	for i in 110:
		var a := i*2.39996
		var r := 1.55*sqrt((i+.5)/110.)
		var o := t.gy(x+cos(a)*r,z+sin(a)*r)+U*(.42*maxf(0.,1.-r/1.5)+.01)
		var f := Transform3D(Basis(U,i*1.7)*Basis(Vector3.RIGHT,.35*sin(i*3.1)),o)
		part(f,Vector3.ZERO,.14+.05*(i%3),.08,.12,[Color("b0644a"),Color("9c5440"),Color("c08a72"),Color("b9a698")][i%4],"paint")


# Concrete slabs dumped at the edge of the thicket (av_s1132p3).
func _pg_slab_row() -> void:
	if t.restoring:return
	for i in 7:
		var o := t.gy(612.+i*1.25,3596.4-i*.35)
		part(Transform3D(Basis(U,.5+.1*sin(i*2.))*Basis(Vector3.RIGHT,.3),o),Vector3(0,-.1,0),.3,.95,1.3,Color("a89c88").darkened(.05*(i%3)),"concrete_panel")


# Two tiers of old planks under a lean roof. Size from the picture.
func _pg_shed() -> void:
	var f := Transform3D(Basis(U,-.2),t.gy(478.8,3970.6))
	rect(f,5.4,4.6)
	if t.restoring:return
	part(f,Vector3(0,-.3,0),5.4,2.6,4.6,Color("857866"),"planks")
	part(f,Vector3(0,2.3,0),5.6,2.1,4.8,Color("6f6556"),"planks")
	part(f*Transform3D(Basis(Vector3.BACK,.045),Vector3(0,4.42,0)),Vector3.ZERO,6.1,.1,5.3,Color("4a4640"),"steel_wall")
	part(f,Vector3(2.72,0,1.2),.06,1.8,.9,Color("4d3a30"),"planks")


# Lattice pylon of the power line over the grassy bank.
# The next one to the south-east stands on the overhead picture, the arms are square to the line.
func _pg_wire(a: Vector3,b: Vector3,sag: float) -> void:
	var last := a
	for i in range(1,13):
		var k := i/12.
		var p := a.lerp(b,k)-U*sag*4.*k*(1.-k)
		rod(last,p,.018,Color("3a3f44"),"enamel",3,-1.,false)
		last = p


# av_s1132: concrete pole with two struts at the corner of Pugachyova.
func _pg_strut_pole() -> void:
	var o: Vector3 = t.gy(466.4,3607.4)
	obstacle(o,.17,6)
	if t.restoring:return
	var c := Color("b4b0a4")
	rod(o-U*.4,o+U*9.6,.15,c,"stone",6,.1)
	for q: Vector2 in [Vector2(-1.7,.5),Vector2(.7,-1.8)]:rod(t.gy(466.4+q.x,3607.4+q.y)-U*.3,o+U*6.4,.13,c.darkened(.06),"stone",6,.1)
	for y: float in [6.6,7.7,8.9]:part(Transform3D(Basis(U,.1),o),Vector3(0,y,0),1.5,.08,.08,Color("6b6a66"),"enamel")


func _pg_pylon(x: float,z: float,h: float) -> Transform3D:
	var f := Transform3D(Basis(U,-2.295),t.gy(x,z))
	rect(f,3.4,3.4)
	if t.restoring:return f
	var steel := Color("7e858a")
	var n := 9
	var wide := func(y: float) -> float:return lerpf(1.6,.42,minf(y/(h*.72),1.))
	for i in n:
		var y := h*i/n
		var y1 := h*(i+1)/n
		var a: float = wide.call(y)
		var b: float = wide.call(y1)
		for k in 4:
			var g := f*Transform3D(Basis(U,k*PI*.5),Vector3())
			rod(g*Vector3(-a,y,a),g*Vector3(-b,y1,b),.1,steel,"enamel",4,-1.,false)
			rod(g*Vector3(-a,y,a) if i%2 else g*Vector3(a,y,a),g*Vector3(b,y1,b) if i%2 else g*Vector3(-b,y1,b),.055,steel,"enamel",3,-1.,false)
	for y: float in [.68,.81,.94]:
		var arm := 2.6 if y<.9 else 1.9
		for s: float in [-1.,1.]:
			for v: float in [-.4,.4]:rod(f*Vector3(s*.4,h*y,v),f*Vector3(s*arm,h*y+.25,0),.06,steel,"enamel",3,-1.,false)
			rod(f*Vector3(s*.4,h*y+.9,0),f*Vector3(s*arm,h*y+.25,0),.055,steel,"enamel",3,-1.,false)
			rod(f*Vector3(s*arm,h*y-.7,0),f*Vector3(s*arm,h*y+.2,0),.07,Color("5d6a6e"),"enamel",5)
	return f
