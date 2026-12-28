extends "res://game/streets/mira.gd"
## Mouth of Zavodskaya at the works road: two boards on legs, a white and green
## stele and a double board on the right (atmos_jx1_1033). Their lettering is
## not legible on the panorama and is left out. Buildings and yards of the
## street are listed in tools/zavodskaya.py.

func finish() -> void:
	_zv_board(1672.,3736.4,-.93,1.5,[[1.9,1.1,"e9ebe6"],[3.1,.8,"7f9c86"]])
	_zv_board(1704.4,3737.6,.83,1.9,[[2.,1.3,"eceeea"]])
	_zv_stele(1679.,3735.2,-.65)
	super.finish()


func _zv_board(x: float,z: float,turn: float,wide: float,sheets: Array) -> void:
	var f := _mi_frame(x,z,turn)
	for s: float in [-1.,1.]:
		var foot := f*Vector3(s*wide*.42,0,0)
		obstacle(foot,.08,6)
		if t.restoring:continue
		rod(foot-U*.4,foot+U*(float(sheets[-1][0])+float(sheets[-1][1])),.045,Color("c9ccc8"),"enamel",6)
	if t.restoring:return
	for q: Array in sheets:
		part(f,Vector3(0,q[0],.06),wide,q[1],.05,Color(q[2]),"enamel")
		part(f,Vector3(0,float(q[0])-.03,.05),wide+.08,.05,.09,Color("8d928f"),"enamel")


func _zv_stele(x: float,z: float,turn: float) -> void:
	var f := _mi_frame(x,z,turn)
	rect(f,1.3,.4)
	if t.restoring:return
	part(f,Vector3(0,-.3,0),1.6,.5,.8,Color("a9a69c"),"stone")
	part(f,Vector3(0,.2,0),1.1,1.1,.26,Color("2f7f52"),"enamel")
	part(f,Vector3(0,1.3,0),1.1,2.3,.26,Color("eef0ec"),"enamel")
	var a := f*Vector3(-.55,3.6,.13)
	var b := f*Vector3(.55,3.6,.13)
	var c := f*Vector3(-.55,4.5,.13)
	t.quad("enamel",a,b,c,c,Color("eef0ec"),Rect2(0,0,1,1))
	t.quad("enamel",b-f.basis.z*.26,a-f.basis.z*.26,c-f.basis.z*.26,c-f.basis.z*.26,Color("eef0ec"),Rect2(0,0,1,1))
	t.quad("enamel",b,b-f.basis.z*.26,c-f.basis.z*.26,c,Color("dfe3de"),Rect2(0,0,1,1))
	t.quad("enamel",a-f.basis.z*.26,a,c,c-f.basis.z*.26,Color("dfe3de"),Rect2(0,0,1,1))
