extends "res://game/streets/vahitova_gubkina_creche.gd"
## The corner by Pervomayskaya has two different clinic buildings. The
## green roof turns with the street, the blue block faces Naberezhnaya.

func _gu_clinic(b: Dictionary) -> void:
	# A long single-storey ward under a bright green hipped roof stands before
	# the three-storey part with its red corner (1213.6,-179.9, 25 May 2025).
	var p := outline(b)
	var f := block_frame(b)
	t.block(p)
	const BASE := .652
	const FH := 3.218
	const H := BASE+3.*FH
	const LOW := BASE+FH
	var ivory := Color("d0c8b4")
	var brick := Color("b04a30")
	var green := Color("4fa63c")
	var at := func(i: int) -> Vector2:return Vector2(b.poly[i][0],b.poly[i][1])
	var fold: Vector2=(at.call(1) as Vector2).move_toward(at.call(0),2.4)
	var ward := PackedVector2Array([at.call(0),fold,at.call(4),at.call(5)])
	var tall := PackedVector2Array([fold,at.call(1),at.call(2),at.call(3),at.call(4)])
	for part_ in 2:
		var ring := ward if part_==0 else tall
		if not Geometry2D.is_polygon_clockwise(ring):ring.reverse()
		var floors := 1 if part_==0 else 3
		var top := LOW if part_==0 else H
		for row: Array in elevations(ring,b.y):
			var g: Transform3D = row[0]
			var w: float = row[1]
			var m := f.affine_inverse()*g.origin
			var normal := f.basis.inverse()*g.basis.z
			var o := Vector2(g.origin.x,g.origin.z)
			var shared := o.distance_to((fold+(at.call(4) as Vector2))*.5)<.6
			if shared:
				if part_==1:plane(g,-w*.5,w*.5,LOW-.6,H,ivory,"brickw")
				continue
			var entrance := normal.x<-.94 and m.x< -19.2
			var layout := []
			var u := -9.54-m.z
			if entrance:layout.append([u,4.217,"entry"])
			watertable(g,w,BASE,GU_STONE,"brickw")
			if w<3.:plane(g,-w*.5,w*.5,BASE,H,brick,"brickw")
			else:_gu_wall(g,w,BASE,FH,floors,ivory,"brickw",layout,3.825,1.687,1.68,0,"clinic")
			part(g,Vector3(0,top-.251,.046),w+.094,.238,.179,ivory if w>3. else brick,"brickw")
			part(g,Vector3(0,top-.074,.073),w+.177,.171,.282,GU_LIGHT,"enamel")
			if w>17.:
				downpipe(g,-w*.5+.227,top+.034)
				downpipe(g,w*.5-.302,top+.034)
			if entrance:
				entry(pos(g,u,0,.056),3.782,GU_SPRUCE,3,1.86,MILK,true,.0,true)
				_gu_wall_plate(g,u+1.713,1.654,INDIGO)
				porch_marker(g,"НАБЕРЕЖНАЯ","12",w*.5-1.6,3.267)
	roof(pos(f,-10.2,0,-4.919),21.2,18.6,LOW+.04,5.7,green,true,MILK,.55)
	roof(pos(f,6.677,0,.136,-.757),24.556,15.78,H+.199,2.626,Color("2f9a86"))
	# The small triangular light in the middle of the long slope.
	if not t.restoring:
		var g := pos(f,-10.2,LOW+1.7,-4.919-6.6,PI)
		var a := g*Vector3(-1.05,0,.1)
		var c := g*Vector3(1.05,0,.1)
		var e := g*Vector3(0,1.75,.1)
		var back := g*Vector3(0,1.75,-3.1)
		t.quad("enamel",a,c,e,e,Color("e9e9e4"),Rect2(0,0,2.1,1.7))
		part(g,Vector3(0,.3,.09),.5,.7,.06,Color("2c3438"),"enamel")
		t.quad("metal",c,g*Vector3(1.05,0,-.4),back,e,green,Rect2(0,0,1.6,2.))
		t.quad("metal",g*Vector3(-1.05,0,-.4),a,e,back,green,Rect2(0,0,1.6,2.))
	for u: float in [-19.,-16.5,-13.7,-10.9,-8.1,-5.3,-2.5]:
		plant(f,u,6.37,1.167,.653)

func _gu_day_unit(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const BASE := .638
	const FH := 3.375
	const H := BASE+2.*FH
	var c := Color("3565aa")
	var sky := Color("386db4")
	var cool := Color("e1e2dd")
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(g,width,BASE,Color("67645d"))
		if j==0:
			var entries := [[-9.21,3.296,"entry"],[10.69,3.06,"entry"]]
			_gu_wall(g,w,BASE,FH,2,cool,"plaster",entries,2.917,1.371,2.091,0)
			for u: float in [-9.21,10.69]:
				var door := pos(g,u,.0,.165)
				flight(door,3.314,1.722,4,.159,TAUPE)
				doors(pos(door,0,.633,.08),1.746,2.276,2,FRAME,.398,1.908)
				pediment(pos(door,0,3.018,2.44),4.159,1.024,2.63,IVORY,sky)
				_gu_wall_plate(g,u-1.432,1.537,INDIGO)
				for s: float in [-1.,1.]:
					var col := pos(door,s*1.584,.0,2.132)
					part(col,-U*.233,.124,3.248,.137,GU_BLUE,"enamel")
					obstacle(col.origin,.081,6)
			for u: float in [-13.03,-5.91,-.037,5.91,13.787]:
				var col := pos(g,u,.0,.161)
				var span := 1.544 if absf(u)<12. else 2.163
				part(col,U*.422,span,H-.44,.387,c,"sov_folded")
				part(col,U*H,span+.276,.13,.613,IVORY,"enamel")
				part(col,U*.328,span+.153,.289,.461,TAUPE,"stone")
			for x: float in [-3.048,3.064]:
				var diamond := pos(g,x,4.083,.168).rotated_local(B,PI*.25)
				part(diamond,Vector3(0,-.339,0),.678,.678,.098,c,"enamel")
			porch_marker(g,"НАБЕРЕЖНАЯ","12С1",13.826,3.194,.435)
		elif j==1:
			_gu_wall(g,w,BASE,FH,2,cool,"plaster",[],3.043,1.629,1.971,0)
		else:
			plane(g,-width*.5,width*.5,BASE,H,c,"sov_folded")
			for x: float in [-3.07,3.07]:
				part(g,Vector3(x,BASE,.051),.547,H-BASE,.117,GU_LIGHT,"plaster")
		part(g,Vector3(0,H-.246,.111),width+.276,.244,.269,GU_LIGHT,"enamel")
		downpipe(g,-width*.5+.113,H+.164)
	roof(f,w,d,H+.126,3.257,Color(b.roof),true,GU_LIGHT,.632)
	_gu_walk_edge(f,Vector2(-6.43,11.876),Vector2(7.86,11.876),GU_LIGHT)
	_gu_fence(f,Vector2(-6.43,11.931),Vector2(7.86,11.931),"gu_lawn")
	for x in 14:
		plant(f,-5.92+x,11.164,.851,.517)
