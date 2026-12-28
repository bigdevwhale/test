extends "res://game/streets/razina.gd"
## Entrance and road of the concrete works off Belinskogo: panoramas av_s1119p0
## and av_s1119x0 of May 2025, places from the overhead picture.

func finish() -> void:
	_lz_gate()
	super.finish()


func _lz_wall(a: Vector2,b: Vector2,h: float,c: Color,cap: Color,step: float) -> void:
	t.rail(a,b)
	if t.restoring:return
	var n := maxi(1,roundi(a.distance_to(b)/step))
	for i in n:
		var p := a.lerp(b,(i+.5)/n)
		var q := (b-a)/n
		var f := Transform3D(Basis(U,-atan2(q.y,q.x)),t.gy(p.x,p.y))
		part(f,Vector3(0,-.3,0),q.length()-.03,h+.3,.14,c.lerp(cap,.12*(i%3)),"concrete_panel")
		part(f,Vector3(q.length()*.5,-.3,0),.2,h+.36,.22,cap,"concrete_panel")


func _lz_gate() -> void:
	var grey := Color("a09a8e")
	var pale := Color("cfd9dc")
	_lz_wall(Vector2(-605,2836.7),Vector2(-516,2848.2),2.2,grey,Color("8d877c"),3.)
	_lz_wall(Vector2(-516,2848.2),Vector2(-504.6,2849.6),2.,Color("e6e9ea"),Color("7fa3b8"),3.6)
	_lz_wall(Vector2(-484.4,2852.),Vector2(-440,2858.6),1.9,pale,Color("8aa3ae"),2.5)
	# Low white wall round the parking place and the posts of the footway.
	for q: Array in [[Vector2(-491,2835.4),Vector2(-456,2841)],[Vector2(-491,2835.4),Vector2(-491.6,2847)],[Vector2(-491.6,2818),Vector2(-491.3,2824)]]:
		t.rail(q[0],q[1])
		if t.restoring:continue
		var d: Vector2 = q[1]-q[0]
		var n := maxi(1,roundi(d.length()/6.))
		for i in n:
			var p: Vector2 = q[0]+d*(i+.5)/n
			part(Transform3D(Basis(U,-atan2(d.y,d.x)),t.gy(p.x,p.y)),Vector3(0,-.2,0),d.length()/n,.65,.25,Color("dfe1dd"),"plaster")
	for i in 14:
		var p := Vector2(-492.2,2817.6).lerp(Vector2(-495.4,2845.6),i/13.)
		var f := Transform3D(Basis(U,.11),t.gy(p.x,p.y))
		obstacle(f.origin,.16,6)
		if t.restoring:continue
		part(f,Vector3(0,-.1,0),.2,.95,.2,Color("2c2b2a"),"enamel")
		part(f,Vector3(0,.78,0),.34,.12,.34,Color("3a3836"),"enamel")
	# Low white blocks in a row on the parking place.
	for i in 5:
		var p := Vector2(-485.6,2824.).lerp(Vector2(-470.,2828.5),i/4.)
		var f := Transform3D(Basis(U,-.28),t.gy(p.x,p.y))
		rect(f,1.3,.6)
		if t.restoring:continue
		part(f,Vector3(0,-.1,0),1.2,.42,.42,Color("e4e5e0"),"plaster")
		for u: float in [-.5,.5]:part(f,Vector3(u,-.1,0),.24,.6,.62,Color("eceee9"),"plaster")
