extends "res://game/streets/vahitova_terminal.gd"
## Curved lobby, bowed roof, conifers and raised forecourt at Shashina 54.

const V_GREEN := Color("255647")
const V_ALLOY := Color("1d6965")

func start() -> void:
	super.start()
	var glass_ := ShaderMaterial.new()
	glass_.shader = preload("res://game/sh/vahitova_bronze.gdshader")
	t.world.feed(glass_)
	t.mats.vah_bronze = glass_

func _v_junipers(f: Transform3D) -> void:
	# Upward needle sprays taper into dense clipped columns. Their species
	# uses the evergreen wind and snow channels instead of the deciduous hedge.
	var mesh := ArrayMesh.new()
	var b := Flora.Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 541985
	for i in 591:
		var j := float(i)/591.
		var z := TAU*2.381966*i
		var forward := Vector3(cos(z),0.,sin(z))
		var across := forward.cross(U)
		var y := .24+5.44*j
		var radius := (.676-.546*pow(j,2.4))*rng.randf_range(.389,1.083)
		var base := forward*radius+y*U
		var width := rng.randf_range(.291,.691)*(1.19-.53*j)
		var spread := across.rotated(U,rng.randf_range(-.718,.718))*width
		var axis := (U+forward*rng.randf_range(.14,.91)).normalized()*width*1.41
		var normal_ := (forward+U*(.036+.54*j)).normalized()
		var tile := Vector2(i%2,(i/2)%2)*.5
		var first := b.v.size()
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			b.v.append(base+axis*q.y+spread*(q.x-.5))
			b.u.append(tile+.5*(Vector2(q.x,1.-q.y)*.968+Vector2(.016,.016)))
			b.n.append(normal_)
			b.c.append(Color(.5+.41*j+.03*q.y,rng.randf(),j*j,.142+.321*q.y))
		b.i.append_array([first,first+1,first+2,first,first+2,first+3])
	var leaf := ShaderMaterial.new()
	leaf.shader = preload("res://game/sh/leaf.gdshader")
	leaf.set_shader_parameter("tex",preload("res://tex/leaf_spruce.png"))
	leaf.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
	leaf.set_shader_parameter("tint",Color(.459,.714,.542))
	leaf.set_shader_parameter("species",2)
	leaf.set_shader_parameter("wind",.31)
	leaf.set_shader_parameter("thin",.179)
	leaf.set_shader_parameter("conifer",true)
	t.world.feed(leaf)
	b.add(mesh,leaf)
	var specimens := []
	for side: int in [-1,1]:
		for i in 10:
			var tree := ground_frame(f,side*(18.981+.081*(i%3)),13.013-i*3.747)
			var scale_ := rng.randf_range(.916,1.064)
			var size := scale_*(1.119 if i<3 and side<0 else .981)
			specimens.append(tree.rotated_local(U,rng.randf()*TAU).scaled_local(Vector3(size,size,size)))
			rod(tree.origin-U*.12,tree.origin+U*4.85,.119,Color("584843"),"ks_bark",7,.021)
			obstacle(tree.origin,.342,6)
		for u: float in [7.28,13.66]:
			var tree := ground_frame(f,u*side,13.594)
			var size := 1.174 if u<10. else .831
			specimens.append(tree.rotated_local(U,rng.randf()*TAU).scaled_local(Vector3(size,size,size)))
			rod(tree.origin-U*.17,tree.origin+U*4.71,.128,Color("544338"),"ks_bark",7,.021)
			obstacle(tree.origin,.387,6)
	t.many(mesh,specimens,[],181.)

func _v_roof_height(x: float) -> float:
	var a := absf(x)
	if a>=9.71:return 7.527
	if a>6.04:return 7.527+1.009*sin((9.71-a)*.4279)
	return 8.538+2.033*sqrt(maxf(0.,1.-pow(a/6.04,2.)))

func _v_roof_z(x: float) -> float:
	return 9.305+3.455*maxf(0.,1.-x*x/93.94)

func _v_sheet(f: Transform3D,a: Vector3,b: Vector3,c: Vector3,d: Vector3,u: float,v: float) -> void:
	t.quad("vah_bronze",f*a,f*b,f*c,f*d,IVORY,Rect2(u,v,1,1))

func _v_arch(f: Transform3D) -> void:
	var knots := [-13.192,-11.409,-9.71,-8.493,-7.292,-6.04,-5.95,-5.583,
		-4.805,-3.491,-2.131,-1.067,0.,1.067,2.131,3.491,4.805,5.583,
		5.95,6.04,7.292,8.493,9.71,11.409,13.192]
	var roofs := [1.01,2.491,3.842,5.539,6.953]
	for i in range(1,knots.size()):
		var x: float = knots[i-1]
		var y: float = knots[i]
		var left := _v_roof_z(x)
		var right := _v_roof_z(y)
		var low := _v_roof_height(x)
		var high := _v_roof_height(y)
		var first := 2 if maxf(absf(x),absf(y))<2.211 else 0
		if first==0:
			var a := f*Vector3(x,-1.376,left)
			var b := f*Vector3(y,-1.376,right)
			t.quad("stone",a,b,b+U*2.381,a+U*2.381,Color("727975"),Rect2(x,0,y-x,2.38))
		for j in range(first,5):
			var p := Vector3(x,roofs[j],left)
			var q := Vector3(y,roofs[j],right)
			var r := Vector3(y,high if j==4 else roofs[j+1],right)
			var s := Vector3(x,low if j==4 else roofs[j+1],left)
			_v_sheet(f,p,q,r,s,i,j)
			rod(f*p,f*s,.046,V_ALLOY,"enamel",6)
			rod(f*p,f*q,.046,V_ALLOY,"enamel",6)
		var top_l := f*Vector3(x,low,left+.36)
		var top_r := f*Vector3(y,high,right+.36)
		var rear_l := f*Vector3(x,low+.196,.21)
		var rear_r := f*Vector3(y,high+.196,.21)
		t.quad("metal",top_l,top_r,rear_r,rear_l,V_GREEN,Rect2(x,0,y-x,left))
		t.quad("metal",top_r-U*.132,top_l-U*.132,rear_l-U*.132,rear_r-U*.132,SLATE,Rect2(x,0,y-x,left))
		rod(top_l,top_r,.126,V_GREEN,"enamel",8)
		rod(top_l-U*.077,top_r-U*.077,.088,COPING,"enamel",7)
		rod(top_l,rear_l,.049,V_GREEN,"metal",6)
		t.rail(Town.v2(f*Vector3(x,0,left)),Town.v2(f*Vector3(y,0,right)),f.origin.y+3.82 if first else f.origin.y-2.,f.origin.y+high)
		if first==0 and maxf(absf(x),absf(y))<9.72:
			t.block(PackedVector2Array([Town.v2(f*Vector3(x,0,left)),Town.v2(f*Vector3(y,0,right)),
				Town.v2(f*Vector3(y,0,9.228)),Town.v2(f*Vector3(x,0,9.228))]))
		var rear_a := f*Vector3(x,7.341,.21)
		var rear_b := f*Vector3(y,7.341,.21)
		t.quad("metal",rear_b,rear_a,rear_l,rear_r,V_GREEN,Rect2(x,0,y-x,low-7.34))

func _v_gate_part() -> void:
	var f := Transform3D.IDENTITY
	for u: float in [-.976,.978]:
		part(f,Vector3(u,-.162,0),.059,1.716,.072,V_GREEN,"enamel")
	for y: float in [.142,1.351,1.479]:
		part(f,Vector3(0,y,0),1.986,.054,.051,V_GREEN,"enamel")
	for i in 8:
		var x := -.853+i*.244
		part(f,Vector3(x,.122,0),.027,1.241,.026,V_GREEN,"enamel")
	for i in 5:
		var x := -.75+i*.375
		ring(Vector3(x,1.162,.018),B,.139,.014,V_GREEN,"enamel",10,5)
	rod(Vector3(-.861,.256,.023),Vector3(-.081,.939,.023),.022,V_GREEN,"enamel",6)
	rod(Vector3(.861,.256,.023),Vector3(.081,.939,.023),.022,V_GREEN,"enamel",6)

func _prototype(key: String) -> void:
	if key=="vah_gate":_v_gate_part()
	else:super._prototype(key)

func _v_bank(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	var high := 7.47
	var beige := Color("d9c9b0")
	for j in [1,2,3]:
		var a := frame_at(f,w,d,j)
		var span := w if j==1 else d
		watertable(a,span,.941,Color("737870"))
		var bays := 8 if j==1 else 6
		for i in bays:
			var u := span*((i+.5)/bays-.5)
			if (j==2 and i>=bays-2) or (j==3 and i<=1):
				for k in 4:
					var v := 1.011+k*1.584
					_v_sheet(a,Vector3(u-span*.5/bays,v,0),Vector3(u+span*.5/bays,v,0),
							Vector3(u+span*.5/bays,v+1.585,0),Vector3(u-span*.5/bays,v+1.585,0),i+23,k)
					part(a,Vector3(u,v,.038),span/bays+.062,.072,.077,V_ALLOY,"enamel")
				part(a,Vector3(u-span*.5/bays,.876,.041),.08,6.698,.097,V_ALLOY,"enamel")
				continue
			for floor_ in 2:
				var y := .878+3.29*floor_
				opening(a,u-span*.5/bays,u+span*.5/bays,y,y+3.29,u,y+.792,1.71,1.735,beige,"cassette",3)
		part(a,Vector3(0,high-.087,.035),span+.2,.242,.199,V_GREEN,"enamel")
	roof(pos(f,0,0,-d*.25),w,d*.5+.15,high,.68,Color(b.roof),true,beige,.265)
	_v_arch(f)
	var lobby := pos(f,0,0,10.48)
	part(lobby,Vector3(0,-1.81,-.549),4.435,7.927,1.481,Color("334643"),"enamel")
	rect(pos(lobby,0,0,-.496),4.429,1.49)
	doors(pos(lobby,0,.941,.289),2.506,2.783,2,V_ALLOY,.247,2.216)
	for s: float in [-1.,1.]:
		part(lobby,Vector3(2.126*s,.79,1.151),.113,3.048,1.941,Color("36564f"),"enamel")
	flight(pos(lobby,0,0,.18),5.447,2.154,6,.157,Color("90847b"))
	part(lobby,Vector3(0,3.719,1.334),4.437,.144,2.531,V_GREEN,"steel")
	entry_light(lobby,0,3.629,1.369)
	inscription(pos(f,0,4.641,12.914),"БАНК ЗЕНИТ",7.031,.798,Color("35a6ad"))
	var side := pos(f,8.107,0,10.531, .537)
	part(side,Vector3(0,.154,-.599),2.62,3.411,1.488,V_GREEN,"enamel")
	doors(pos(side,0,.938,.208),1.648,2.418,2,V_ALLOY,.185,2.13)
	flight(pos(side,0,0,.139),2.65,1.061,6,.156,TAUPE)
	awning(pos(side,0,0,.062),2.879,1.652,3.621,V_GREEN,true)
	barrier(f,-19.18,-10.51,17.386,"vah_gate")
	barrier(f,-6.35,-1.971,17.386,"vah_gate")
	barrier(f,1.974,9.22,17.386,"vah_gate")
	barrier(f,12.26,18.963,17.386,"vah_gate")
	for s: int in [-1,1]:
		barrier(pos(f,s*19.342,0,.721,PI*.5),-16.627,25.279,0.,"vah_gate")
		for i in 5:plant(f,(3.668+1.033*i)*s,16.135,.892,.657)
	_v_junipers(f)
