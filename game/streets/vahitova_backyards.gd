extends "res://game/streets/vahitova_goncharova.gd"
## Inner services, detached garages and the three repair bays at 20A.

const KY_DOOR := Color("663c32")
const KY_STEEL := Color("747e89")
const KY_SIG := Color("edc149")
const KY_DEEP := Color("244992")
const KY_PALE := Color("dcd6c7")

func _ky_hinged(g: Transform3D,width: float,h: float,c: Color) -> void:
	part(g,Vector3(0,-.139,.034),width+.126,h+.237,.114,GRAPHITE,"steel")
	for s: float in [-1.,1.]:
		part(g,Vector3(s*width*.247,.022,.126),width*.491,h-.033,.077,c,"enamel")
		var x := s*(width*.5-.036)
		for y: float in [.19,h-.339]:
			part(g,Vector3(x,y,.192),.096,.152,.093,SMOKE,"steel")
			part(g,Vector3(x-s*.184,y+.049,.178),.371,.053,.041,c.darkened(.176),"steel")
		part(g,Vector3(s*.088,.95,.187),.04,.253,.061,GRAPHITE,"steel")
		part(g,Vector3(s*.036,.055,.188),.052,h-.101,.032,c.darkened(.114),"enamel")
	part(g,Vector3(0,h+.062,.257),width+.316,.094,.595,PEWTER,"metal")

func _ky_vent_row(g: Transform3D,w: float,y: float,n: int) -> void:
	for i in n:
		var u := w*((i+.5)/n-.5)
		var width := minf(1.47,w/n*.5)
		sill_shadow(pos(g,u,y,.01),width,.712)
		for j in 6:
			part(g,Vector3(u+(j-2.5)*width/6.,y,.085),.02,.717,.021,KY_STEEL,"steel")
		part(g,Vector3(u,y+.338,.092),width,.022,.022,KY_STEEL,"steel")

func _ky_post_garage(b: Dictionary) -> void:
	# From the square only the pale hipped roof is seen above the brown gate.
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	t.block(outline(b))
	part(f,-U*1.41,w,4.608,d,Color("d8c6b0"),"brickw")
	roof(f,w,d,3.201,1.926,Color("b1b8b8"),true,MILK,.341)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.351,GU_STONE)
		if j==3:
			for u in [-2.37,2.38]:_ky_hinged(pos(g,u,0,0),3.94,2.814,KY_DOOR)
		elif j==0:_ky_vent_row(g,span,1.967,3)
		elif j==1:
			_near_pipe(g,span*.5-.26,3.24,SILVER)
			_near_pipe(g,-span*.5+.27,3.24,SILVER)
	_near_sheet(f,Vector2(6.78,-4.41),Vector2(17.16,-4.41),KY_DOOR,2.09)
	_near_sheet(f,Vector2(22.64,-4.41),Vector2(24.47,-4.41),KY_DOOR,2.1,1)
	_near_sheet(f,Vector2(24.47,-4.41),Vector2(24.46,5.91),KY_DOOR,2.09,2)
	var gateway := ground_frame(f,19.87,-4.44)
	for s: float in [-1.,1.]:
		var leaf := pos(gateway,s*2.761,0,0,s*.531)
		part(leaf,Vector3(-s*1.307,.109,0),2.63,1.977,.096,KY_DOOR,"metal")
		part(leaf,Vector3(-s*1.284,1.951,.006),2.702,.112,.129,KY_DOOR.darkened(.21),"steel")
		t.rail(Town.v2(leaf.origin),Town.v2(leaf*Vector3(-s*2.623,0,0)))

func _ky_post_annex(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	t.block(outline(b))
	part(f,-U*2.13,w,6.557,d,Color("c5beaa"),"brickw")
	part(f,U*4.414,w+.195,.165,d+.245,Color("797574"),"stone")
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.53,Color("8a8177"))
		part(g,Vector3(0,4.376,.01),span+.267,.44,.302,Color("aea499"),"brickw")
		part(g,Vector3(0,4.79,.011),span+.353,.091,.396,PEWTER,"metal")
		if j==0:
			for u in [-10.842,-5.24,.39]:_ky_hinged(pos(g,u,0,0),4.435,3.523,Color("74564c"))
			_ky_vent_row(pos(g,7.597,0,0),6.091,1.891,2)
			entry(pos(g,12.363,0,0),1.752,KY_STEEL,1,.738,Color("495c60"),false,0.,false,1.036)
		elif j==1:
			_ky_vent_row(g,span,2.657,6)
			for k in [-12.77,12.74]:_near_pipe(g,k,4.88,PEWTER,.066)
		elif j==3:
			gas_pipe(g,span,2.822,-1)
			grating(g,1.45,3.47,1.545,.486)
	var ext := pos(f,-16.43,0,.74)
	rect(ext,4.175,12.12)
	part(ext,-U*1.271,4.175,4.513,12.12,Color("b6b0a1"),"brickw")
	part(ext,U*3.23,4.45,.14,12.54,KY_STEEL,"metal")
	for z in [-2.727,2.629]:
		_ky_hinged(pos(ext,-2.088,0,z,-PI*.5),3.714,2.641,Color("666353"))
	for u in [-9.83,.56,10.43]:
		part(f,Vector3(u,4.561,-2.31),1.08,.46,.91,CEMENT,"stone")
		part(f,Vector3(u,5.013,-2.31),1.26,.105,1.051,GRAPHITE,"metal")

func _ky_l10_yard(b: Dictionary) -> void:
	var f := block_frame(b)
	if b.ks=="k19a":
		# Two adjoining roof pitches. One side has been re-covered with light sheet metal.
		var q := pos(f,0,0,-2.54)
		var w := 15.851
		var d := 17.58
		rect(q,w,d)
		part(q,-U*1.64,w,5.312,d,Color("d2c4ac"),"brickw")
		var h := 3.682
		for s: float in [-1.,1.]:
			var g := pos(q,0,0,s*d*.5,0. if s>0 else PI)
			watertable(g,w,.472,Color("875347"))
			if s<0.:_ky_vent_row(g,w,1.999,4)
			var pitch := pos(q,0,h+.637,s*4.547).rotated_local(R,s*.149)
			part(pitch,-U*.086,w+.654,.146,9.376,Color("bfbeb1") if s>0 else GN_TILE,"metal")
			var e := pos(q,s*w*.5,0,0,s*PI*.5)
			var a := e*Vector3(-d*.5,h-.02,0)
			var b0 := e*Vector3(d*.5,h-.02,0)
			var top := e.origin+U*(h+1.303)
			t.quad("brickw",a,b0,top,top,Color("c7ab8e"),Rect2(0,0,d,1.325))
			if s<0.:_ky_vent_row(e,d,1.879,4)
			else:
				for x in [-5.46,.0,5.46]:_ky_hinged(pos(e,x,0,0),4.37,2.934,Color("60453a"))
		return
	# Inner corner of the service garage row, surveyed from the opposite roof line.
	var wing := pos(f,-8.568,0,1.378)
	var strip := pos(f,8.52,0,-5.814)
	rect(wing,9.612,18.424)
	rect(strip,26.88,9.56)
	part(wing,-U*1.752,9.612,5.687,18.424,Color("a57560"),"brickw")
	part(strip,-U*1.585,26.88,4.894,9.56,Color("95897c"),"brickw")
	part(strip,U*3.31,27.23,.152,9.796,Color("615c59"),"stone")
	for i in 6:
		var g := pos(strip,(i-2.5)*4.34,0,4.78)
		_ky_hinged(g,3.785,2.791,Color("757773") if i%2 else Color("695e55"))
		part(g,Vector3(-1.921,3.218,.466),.176,.168,9.693,PEWTER,"metal")
	_ky_vent_row(pos(wing,-4.806,0,0,-PI*.5),18.4,1.983,4)
	_ky_hinged(pos(wing,0,0,9.205),4.618,3.513,Color("73453b"))
	roof(pos(wing,0,0,0,PI*.5),18.424,9.612,3.949,.97,GN_TILE,false,Color("bd977b"),.217)
	_near_sheet(f,Vector2(-13.29,10.55),Vector2(-13.29,14.82),KY_DOOR,2.12)
	_near_sheet(f,Vector2(-13.29,14.82),Vector2(-19.1,14.82),KY_DOOR,2.12)

func _ky_rear18(b: Dictionary) -> void:
	var p := outline(b)
	t.block(p)
	var f := block_frame(b)
	for side in elevations(p,b.y):
		var g: Transform3D=side[0]
		var w: float=side[1]
		var centre := f.affine_inverse()*g.origin
		plane(g,-w*.5,w*.5,-.83,3.969,Color("bda47e"),"brickw")
		watertable(g,w,.518,Color("87644b"))
		if absf(centre.z-.74)<.096:
			for x in [-5.857,0.,5.857]:_ky_hinged(pos(g,x,0,0),4.343,3.065,Color("635148"))
		elif w>11.1:_ky_vent_row(g,w,2.417,roundi(w/5.57))
		part(g,Vector3(.0,3.787,.084),w+.141,.181,.268,KY_STEEL,"enamel")
	flat_cap(p,b.y+3.951,KY_STEEL)
	roof(pos(f,0,0,-5.514),26.42,12.618,3.992,1.67,Color("445571"),false,GU_STONE)
	roof(pos(f,-9.207,0,2.327,PI*.5),18.93,7.915,4.002,1.134,Color("455673"),false,GU_STONE)
	_near_sheet(f,Vector2(-5.465,11.55),Vector2(3.146,11.55),Color("7b4437"),1.933,2)

func _ky_mangust(b: Dictionary) -> void:
	# The inherited outline grouped the blue workshop with the red-roofed
	# range behind. Keep the two separate and open the court at the back.
	var f := block_frame(b)
	var hall := pos(f,13.512,0,-1.49)
	var w := 20.726
	var d := 36.22
	rect(hall,w,d)
	part(hall,-U*1.171,w,6.993,d,KY_PALE,"sov_folded")
	for j in 4:
		var g := frame_at(hall,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.262,GU_STONE)
		part(g,Vector3(0,.239,.062),span+.148,2.582,.138,KY_DEEP,"sov_folded")
		if j==3:
			for k in 3:
				var x := [-9.842,-.597,6.83][k] as float
				var bay := pos(g,x,0,.144)
				var h := 4.431 if k==1 else 3.591
				var width := 5.16 if k==1 else 4.681
				var brown := Color("4a3730") if k!=1 else Color("433631")
				_near_roller(bay,width,h,brown,Color("293f8a"))
				if k==1:
					part(bay,Vector3(0,h-.097,.213),width-.094,.857,.106,SMOKE,"enamel")
					cobalt_pane(pos(bay,0,h,.284),width-.206,.668,4,MILK)
					part(bay,Vector3(.5,.061,.266),1.107,2.178,.085,brown.lightened(.11),"enamel")
					part(bay,Vector3(.053,.972,.331),.062,.273,.099,IVORY,"steel")
				var tag := pos(bay,0,2.61,.251)
				part(tag,-U*.208,.341,.416,.047,INDIGO,"enamel")
				letters(str(k+1),pos(tag,0,0,.033),.209,.271,IVORY,.012)
				entry_light(g,x,5.136,.416)
			var sign := pos(g,5.768,4.453,.215)
			part(sign,-U*.687,7.39,1.374,.116,KY_SIG,"enamel")
			inscription(pos(sign,0,-.11,.072),"СТО МАНГУСТ",6.584,.667,Color("bd3f2a"))
			letters("СТАНЦИЯ ТЕХНИЧЕСКОГО ОБСЛУЖИВАНИЯ",pos(sign,0,.401,.086),5.925,.137,KY_DOOR,.012)
			part(g,Vector3(3.726,1.242,.176),1.332,1.74,.117,KY_SIG,"enamel")
			for h in [1.451,1.72,2.171,2.379]:
				part(g,Vector3(3.74,h,.257),.964,.062,.025,KY_DEEP,"enamel")
			var cover := pos(g,0,5.982,.847).rotated_local(R,.422)
			part(cover,Vector3.ZERO,span+.217,.186,2.132,KY_STEEL,"metal")
			for i in 8:
				var a := g*Vector3((i-3.5)*4.847,5.116,.16)
				rod(a,a+U*.419+g.basis.z*1.448,.046,GRAPHITE,"steel",7)
			var chimney := g*Vector3(15.391,-.39,.258)
			rod(chimney,chimney+U*8.01,.108,KY_DOOR,"steel",9)
			rod(chimney+U*7.93,chimney+U*8.069,.161,SMOKE,"steel",9)
			obstacle(chimney,.123,6)
			_ky_vent_row(pos(g,-15.167,0,.179),3.889,3.389,2)
		elif j==1:_ky_vent_row(g,span,3.576,4)
		if j<2:_near_pipe(g,-span*.5+.321,5.784,PEWTER)
	roof(pos(hall,0,0,0,PI*.5),d,w,5.895,1.879,Color("8e99a5"),false,KY_STEEL,.212)
	var annex := pos(f,-8.692,0,-13.931)
	var left := pos(f,-13.597,0,5.715)
	var booth := pos(f,-21.263,0,-.549)
	for part_: Array in [[annex,22.52,11.471],[left,10.347,27.854],[booth,5.106,8.923]]:
		var tr: Transform3D=part_[0]
		rect(tr,part_[1],part_[2])
		part(tr,-U*1.36,part_[1],5.403,part_[2],Color("cdb196"),"brickw")
		_ky_vent_row(pos(tr,0.,0.,part_[2]*.5),part_[1],2.017,maxi(1,roundi(part_[1]/4.24)))
	roof(annex,22.53,11.471,4.053,1.606,Color("993e3b"),false,Color("c4a683"))
	roof(pos(left,0.,0.,0.,PI*.5),27.86,10.35,4.058,1.536,Color("993e3b"),false,Color("c4a683"))
	roof(pos(booth,0.,0.,0.,PI*.5),8.93,5.114,4.071,1.127,Color("993e3b"))
	for x in [-9.956,-4.49,1.184,7.428]:
		_ky_hinged(pos(left,5.174,0,x,PI*.5),4.369,3.278,Color("825647"))
	_near_sheet(f,Vector2(24.13,-19.09),Vector2(37.31,-19.07),Color("796557"),2.031)
