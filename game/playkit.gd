extends "res://game/detail.gd"
## Shared steel and timber play equipment, used in Jubilee Park.
const RED := Color("bd4032")
const GOLD := Color("efad32")
const TEAL := Color("226e77")
const BLUE := Color("28649b")
const LIME := Color("81a754")
const WOOD := Color("c48851")
const CREAM := Color("e2d6b7")
const SILVER := Color("bfc7c9")
const INK := Color("3c4445")
const TIRE := Color("303536")
const UP := Vector3.UP

func board(tr: Transform3D, p: Vector3, size: Vector3, col: Color, mat := "enamel") -> void:
	t.box(mat, tr.translated_local(p), size, col, true)

func pin(tr: Transform3D, p: Vector3) -> void:
	rod(tr * p, tr * (p + Vector3.BACK * 0.014), 0.023, SILVER, "steel", 6)

func chute(tr: Transform3D) -> void:
	# A bent stainless steel sheet with rolled edges and a horizontal runout.
	var prev := Vector3(0,1.238,.57)
	var rails := PackedVector3Array()
	var other := PackedVector3Array()
	for i in range(0,29):
		var u := i / 28.0
		var k := smoothstep(.05,.908,u)
		var cur := Vector3(0,1.238-1.015*k,.57+u*2.87)
		var h := .142+.26*(1.0-smoothstep(.055,.34,u))-.094*smoothstep(.79,1.0,u)
		rails.append(tr*(cur+Vector3(-.353,h,0)))
		other.append(tr*(cur+Vector3(.353,h,0)))
		if i:
			var length_ := prev.distance_to(cur)
			var seg := tr.translated_local((prev+cur)*.5).rotated_local(Vector3.RIGHT,atan2(prev.y-cur.y,cur.z-prev.z))
			board(seg, Vector3(0,-.035,0), Vector3(.712,.035,length_+.003), SILVER, "steel")
			for s in [-1,1]:
				var foot := tr*(cur + Vector3(.353*s,-.033,0))
				var top: PackedVector3Array = rails if s < 0 else other
				var previous := tr*(prev + Vector3(.353*s,-.033,0))
				for side in [-.016,.016]:
					var o: Vector3 = tr.basis.x*side
					if side < 0:
						t.quad("enamel",previous+o,foot+o,top[i]+o,top[i-1]+o,GOLD,Rect2(0,0,.1,.25))
					else:
						t.quad("enamel",foot+o,previous+o,top[i-1]+o,top[i]+o,GOLD,Rect2(0,0,.1,.25))
		prev = cur
	pipe(rails,.026,RED)
	pipe(other,.026,RED)
	for s in [-1,1]:
		rod(tr*Vector3(s*.35,1.61,.62),tr*Vector3(s*.61,1.93,.62),.041,GOLD)
		rod(tr*Vector3(s*.35,1.53,.62),tr*Vector3(s*.35,2.16,.62),.019,RED)
		rod(tr*Vector3(s*.35,2.16,.62),tr*Vector3(s*.60,2.16,.62),.019,RED)
		rod(tr*Vector3(s*.294,-.045,3.04),tr*Vector3(s*.294,.22,3.04),.035,INK)
		rod(tr*Vector3(s*.29,-.06,1.45),tr*Vector3(s*.29,.94,1.45),.035,TEAL)
	rod(tr*Vector3(-.365,.218,3.44),tr*Vector3(.365,.218,3.44),.029,SILVER,"steel")
	rect(tr.translated_local(Vector3(0,0,2.04)),.734,2.89)

func steps(tr: Transform3D) -> void:
	for i in 7:
		var y := 1.24*(7-i)/8.0
		var z := .73+i*.215
		board(tr,Vector3(0,y-.06,z), Vector3(.874,.059,.19),WOOD,"wood")
		for s in [-1,1]:
			var p := Vector3(s*.416,y-.03,z)
			rod(tr*p,tr*(p+UP*.726),.017,TEAL)
			pin(tr,Vector3(.32*s,y-.03,z+.095))
	for s in [-1,1]:
		var a := Vector3(s*.445,1.21,.595)
		var b := Vector3(s*.445,-.02,2.185)
		var f := tr.translated_local((a+b)*.5).rotated_local(Vector3.RIGHT,.658)
		board(f,Vector3(0,-.077,0),Vector3(.056,.172,2.07),RED)
		pipe([tr*(a+UP*.77),tr*(b+UP*.77),tr*(b+UP*.73+Vector3.BACK*.041),tr*(b+Vector3.BACK*.041)],.032,GOLD)
	rect(tr.translated_local(Vector3(0,0,1.4)),.92,1.62)

func roundabout(p: Vector3) -> void:
	obstacle(p,1.29)
	rod(p-UP*.09,p+UP*.319,.162,INK)
	rod(p+UP*.218,p+UP*.311,1.256,TEAL,"enamel",44)
	ring(p+UP*.308,UP,1.235,.036,CREAM,"enamel",44)
	rod(p+UP*.314,p+UP*1.12,.069,GOLD)
	ring(p+UP*1.14,UP,.342,.027,RED)
	for i in 4:
		var f := Transform3D(Basis(UP, i*PI*.5+.35), p)
		rod(f*Vector3(0,1.122,0),f*Vector3(0,1.137,.35),.018,RED)
		for s in [-1,1]:
			var x: float = s*.27
			pipe([f*Vector3(x,.31,.565),f*Vector3(x,1.03,.565),f*Vector3(x,1.08,.601),f*Vector3(x,1.08,.654),f*Vector3(x,.954,.947),f*Vector3(x,.91,1.048),f*Vector3(x,.31,1.048)],.024,SILVER,"steel")
		var col := RED if i%2 else GOLD
		board(f,Vector3(0,.594,.894),Vector3(.638,.068,.343),col)
		board(f,Vector3(0,.775,1.07),Vector3(.622,.191,.047),col)
		rod(f*Vector3(-.288,.995,.563),f*Vector3(.288,.995,.563),.028,CREAM)

func seesaw(tr: Transform3D) -> void:
	rect(tr,3.98,.606)
	for s in [-1,1]:
		rod(tr*Vector3(0,-.071,.19*s),tr*Vector3(0,.607,.19*s),.052,TEAL)
		ring(tr*Vector3(1.587*s,-.024,0),tr.basis.z,.245,.069,TIRE,"paint",22)
	rod(tr*Vector3(0,.594,-.28),tr*Vector3(0,.594,.28),.061,SILVER,"steel")
	var f := tr.translated_local(UP*.591).rotated_local(Vector3.BACK,.099)
	board(f,Vector3(0,-.099,0),Vector3(3.964,.145,.201),GOLD)
	for s in [-1,1]:
		var color := RED if s>0 else BLUE
		board(f,Vector3(1.585*s,.052,0),Vector3(.577,.077,.395),color)
		board(f,Vector3(1.881*s,.126,0),Vector3(.04,.24,.374),color)
		rod(f*Vector3(1.143*s,.041,0),f*Vector3(1.143*s,.499,0),.031,TEAL)
		rod(f*Vector3(1.143*s,.498,-.21),f*Vector3(1.143*s,.498,.21),.029,TIRE)
		rod(f*Vector3(1.07*s,-.066,-.255),f*Vector3(1.07*s,-.066,.255),.023,TEAL)

func arch(tr: Transform3D) -> void:
	rect(tr,3.4,.91)
	for s in [-1,1]:
		var v := PackedVector3Array()
		for i in 29:
			var a := PI*i/28
			v.append(tr*Vector3(1.69*cos(a),1.405*sin(a)-.06,s*.432))
		pipe(v,.04,TEAL)
	for i in range(1,14):
		var a := PI*i/14
		var b := Vector3(1.69*cos(a),1.405*sin(a)-.06,0)
		rod(tr*(b-Vector3.BACK*.43),tr*(b+Vector3.BACK*.43),.029,[RED,GOLD,BLUE][i%3])

