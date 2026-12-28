extends "res://game/streets/avenues_base.gd"
## Tall larches around the Lenin monument. The photograph taken from the
## square shows a pair on either side, the views of November 2024 also have
## trees of the same kind further out. The needles turn yellow and fall.
## Keep the positions in step with LARCHES in tools/photo_avenues.py.

const SITES := [[91.02,827.58,1.06],[96.85,833.06,.95],[103.34,814.46,.97],[109.17,819.93,1.04],
	[82.27,819.37,.91],[94.59,806.25,.93]]
const HUES := [.31,.27,.47,.52,.36,.44]
const TOP := 12.7
var twigs := []

func layout() -> void:
	var places := []
	for s: Array in SITES:
		var p := t.gy(s[0],s[1])
		places.append(Transform3D(Basis(U,p.x*1.93+p.z),p).scaled_local(Vector3.ONE*float(s[2])))
		obstacle(p,.24)
	t.many(t.shape(wood),places,[],460.,true)
	# Each crown turns at its own time. Without a hue of their own all six
	# stayed pale green in autumn. In the photograph those behind the
	# monument on the right are golden, the left ones keep green boughs.
	var crowns := MultiMesh.new()
	crowns.transform_format=MultiMesh.TRANSFORM_3D
	crowns.use_custom_data=true
	crowns.mesh=needles()
	crowns.instance_count=places.size()
	for i in places.size():
		crowns.set_instance_transform(i,places[i])
		crowns.set_instance_custom_data(i,Color(HUES[i],0.,0.,0.))
	var stand := MultiMeshInstance3D.new()
	stand.multimesh=crowns
	stand.visibility_range_end=460.
	t.add_child(stand)

func wood() -> void:
	var bark := Color("6a5a4e")
	var rng := RandomNumberGenerator.new()
	rng.seed=1964
	twigs=[]
	lathe(Transform3D.IDENTITY,[Vector2(.31,-.25),Vector2(.243,.14),Vector2(.207,.9),Vector2(.178,3.),
		Vector2(.141,5.6),Vector2(.097,8.4),Vector2(.052,10.9),Vector2(.013,TOP)],bark,"av_bark",11)
	# Uneven boughs. Some reach far out and some are short, the crown is
	# widest at a third of its height. In the autumn photograph the needles
	# close it into a broad billowing cone, sky shows only near the edge.
	for i in 82:
		var k := (i+rng.randf()*1.6)/83.
		var y := lerpf(1.75,TOP-.3,pow(k,.9))+rng.randf_range(-.16,.16)
		var h := clampf(y/TOP,.0,1.)
		var az := i*2.39996+rng.randf_range(-.62,.62)
		var out := Vector3(cos(az),0.,sin(az))
		var flank := Vector3(-out.z,0.,out.x)
		var lobe := 1.+.17*sin(az*2.+y*.7)+.11*sin(az*3.-y*1.3)
		var reach := (3.75*pow(1.-h,.6)*smoothstep(-.06,.27,h)+.16)*lobe*lerpf(.68,1.12,pow(rng.randf(),.72))
		var rise := lerpf(.05,.72,h*h)+rng.randf_range(-.2,.17)
		var a := U*y
		var b := a+out*reach*.5+U*reach*rise*.5+flank*reach*rng.randf_range(-.1,.1)
		var c := a+out*reach+U*reach*(rise*.6-rng.randf_range(.03,.3)*(1.-h))+flank*reach*rng.randf_range(-.24,.24)
		var r := lerpf(.036,.013,h)*lerpf(.75,1.1,rng.randf())
		rod(a,b,r,bark,"av_bark",5,r*.62)
		rod(b,c,r*.62,bark,"av_bark",5,.0105)
		twigs.append([a,b,c,reach])

func needles() -> ArrayMesh:
	var flora := Flora.new()
	flora.world=t.world
	var b := Flora.Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed=2024
	for bough: Array in twigs:
		var a: Vector3=bough[0]
		var m: Vector3=bough[1]
		var c: Vector3=bough[2]
		var reach: float=bough[3]
		var n := maxi(3,roundi(reach*4.55))
		for j in n:
			var k := lerpf(.2,1.02,(j+rng.randf()*.8)/n)
			var p := a.lerp(m,k*2.) if k<.5 else m.lerp(c,k*2.-1.)
			var along := (a.direction_to(m) if k<.5 else m.direction_to(c))
			var flank := along.cross(U).normalized()*(1. if j%2 else -1.)
			# Shoots leave the bough sideways and sag under their weight.
			var sag := rng.randf_range(-1.9,-.15)
			var axis := (along*rng.randf_range(.3,.95)+flank*rng.randf_range(.2,1.05)+U*sag).normalized()
			var side := axis.cross(U).normalized().rotated(axis,rng.randf_range(-1.2,1.2))
			flora.card(b,p-axis*.03,axis,side,rng.randf_range(.86,1.42)*lerpf(1.06,.74,p.y/TOP),rng.randi()%4,Vector2(2,2),false,
				U*p.y,Vector3(2.1,1.9,2.1),rng,TOP,rng.randf_range(-.3,-.1) if j%2==0 else .0)
		# The tip hangs down.
		var tip := (m.direction_to(c)*.55-U*rng.randf_range(.2,.8)).normalized()
		flora.card(b,c-tip*.16,tip,tip.cross(U).normalized(),rng.randf_range(.7,1.1),rng.randi()%4,Vector2(2,2),false,
			U*c.y,Vector3(2.1,1.9,2.1),rng,TOP,-.22)
	for j in 8:
		var axis := (U+Basis(U,j*2.4).x*(.3+.06*j)).normalized()
		flora.card(b,U*(TOP-.1-j*.17),axis,axis.cross(Basis(U,j*2.4).z).normalized(),.56,j%4,Vector2(2,2),false,U*TOP,Vector3(1.,1.,1.),rng,TOP)
	var m := ArrayMesh.new()
	var leaf := flora.shader("leaf")
	leaf.set_shader_parameter("tex",preload("res://tex/larch.png"))
	leaf.set_shader_parameter("tint",Color(.93,.93,.66))
	leaf.set_shader_parameter("thin",.44)
	leaf.set_shader_parameter("wind",.62)
	leaf.set_shader_parameter("species",3)
	leaf.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
	b.add(m,leaf)
	flora.free()
	return m
