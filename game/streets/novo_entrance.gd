extends "res://game/streets/koshevogo_front.gd"
## Crossing of Novo-Sadovaya with the lane to Vishkina: pale road metal,
## transformer cabinet between concrete poles, well ring in the grass and the
## unfinished brick house behind the brown fence. Panoramas ks_s1067h528127908,
## 910 and 928. Bearings are measured, distances are estimates.

const NV_ROAD := [Vector2(362,1870),Vector2(353,1884),Vector2(341,1912),Vector2(334,1935),Vector2(317,1976),Vector2(299,2021),Vector2(280,2052),Vector2(271,2076),Vector2(264,2110),Vector2(257,2158),Vector2(250.5,2178),Vector2(243.6,2200),Vector2(237.5,2220),Vector2(223.5,2262),Vector2(203,2310),Vector2(178,2374),Vector2(160,2422),Vector2(141,2482),Vector2(125,2530),Vector2(112,2573)]
const NV_GREY := Color("b9b4a8")


func finish() -> void:
	gravel(NV_ROAD,5.4)
	gravel([Vector2(250.5,2178),Vector2(262.,2181.2),Vector2(272.,2183.4),Vector2(283,2187)],4.2)
	_nv_cabinet(Transform3D(Basis(U,-.35),t.gy(245.9,2172.4)))
	_nv_mast(Vector2(246.1,2174.),11.,[8.6,9.6])
	_nv_mast(Vector2(243.3,2173.2),9.8,[9.2])
	rod(t.gy(242.1,2173.8)-U*.4,t.gy(243.3,2173.2)+U*8.2,.13,NV_GREY,"stone",7,.1)
	_nv_mast(Vector2(248.1,2172.7),8.7,[])
	for q: Vector2 in [Vector2(249.2,2173.),Vector2(248.9,2171.9)]:
		rod(t.gy(q.x,q.y)-U*.4,t.gy(248.1,2172.7)+U*7.2,.12,NV_GREY,"stone",7,.1)
	_nv_well(t.gy(251.,2190.7))
	_nv_shell(Transform3D(Basis(U,-.35),t.gy(210.5,2200.)))
	super.finish()


func _nv_mast(at: Vector2,high: float,bars: Array) -> void:
	var p := t.gy(at.x,at.y)
	rod(p-U*.4,p+U*high,.15,NV_GREY,"stone",8,.1)
	obstacle(p,.18,6)
	for y: float in bars:
		var f := Transform3D(Basis(U,.35),p)
		part(f,Vector3(0,y,0),1.7,.08,.08,Color("4a4d50"),"steel")
		for x: float in [-.75,0.,.75]:rod(f*Vector3(x,y+.08,0),f*Vector3(x,y+.28,0),.045,Color("5a4038"),"steel",6)


func _nv_cabinet(f: Transform3D) -> void:
	var c := Color("c3cbd0")
	part(f,Vector3(0,-.6,0),2.7,.85,2.3,Color("8f8b83"),"stone")
	part(f,Vector3(0,.25,0),2.5,2.,2.1,c,"enamel")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*.6,.4,1.06),1.02,1.7,.03,c.lightened(.08),"enamel")
		part(f,Vector3(s*.8,2.25,0),.75,1.4,.75,c.darkened(.06),"enamel")
		for k in 3:
			var p := f*Vector3(s*.8+(k-1)*.24,3.65,0)
			rod(p,p+U*.32,.05,Color("5a4038"),"steel",6)
	rect(f,2.7,2.3)


func _nv_well(p: Vector3) -> void:
	var c := Color("a5a199")
	rod(p-U*.4,p+U*.34,.85,c,"stone",18)
	ball(p+U*.34,Vector3(.85,.05,.85),c.lightened(.05),"stone",14)
	rod(p+U*.34,p+U*.42,.36,Color("6b5b50"),"stone",12)
	obstacle(p,.85,8)


## Brick walls of two storeys without a roof, tops broken off in steps.
func _nv_shell(f: Transform3D) -> void:
	var brick := Color("b98a6c")
	var w := 9.
	var d := 8.
	for side in 4:
		var g := frame_at(f,w,d,side)
		var l := w if side<2 else d
		var n := 6
		var s := l/n
		for i in n:
			var x := -l*.5+s*(i+.5)
			var high: float = 5.6+[.9,.2,1.3,.5,1.5,.8][(i+side*2)%6]
			var hole := i%2==1
			if not hole:
				part(g,Vector3(x,-1.,-.19),s,high+1.,.38,brick.darkened(.03*(i%3)),"brickw")
				continue
			for q: Array in [[-1.,1.9],[2.4,1.2],[5.,high-5.]]:
				part(g,Vector3(x,q[0],-.19),s,q[1],.38,brick,"brickw")
	rect(f,w,d)
