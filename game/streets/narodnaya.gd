extends "res://game/streets/geofizikov.gd"
## Narodnaya Stroika: crushed stone in place of asphalt between Suvorova and the
## southern lane, and the yellow bench on the last corner of Stepnaya
## (av_s1093n0, its distance is an estimate).

const SH_LANE := [Vector2(-1163.6,1211),Vector2(-1157,1281),Vector2(-1153,1352),Vector2(-1149.2,1412)]
const SH_LANE_2 := [Vector2(-1148.4,1424),Vector2(-1143.6,1548.6),Vector2(-1142,1601),Vector2(-1140.8,1687)]
const SH_LANE_3 := [Vector2(-1139.6,1695),Vector2(-1136.4,1790),Vector2(-1131.6,1886)]


func finish() -> void:
	for line: Array in [SH_LANE,SH_LANE_2,SH_LANE_3]:gravel(line,4.2)
	_sh_bench(Transform3D(Basis(U,PI*.5),t.gy(-1068.2,1881.6)))
	super.finish()


func _sh_bench(f: Transform3D) -> void:
	var c := Color("e0b020")
	part(f,Vector3(0,.42,0),1.6,.05,.42,c,"enamel")
	for y: float in [.62,.82]:part(f,Vector3(0,y,-.2),1.6,.09,.03,c,"enamel")
	for s: float in [-1.,1.]:
		for z: float in [-.2,.2]:rod(f*Vector3(s*.76,-.2,z),f*Vector3(s*.76,.92 if z<0. else .62,z),.022,c,"enamel",5)
		rod(f*Vector3(s*.76,.62,-.2),f*Vector3(s*.76,.62,.2),.02,c,"enamel",5)
	rect(f,1.6,.5)
