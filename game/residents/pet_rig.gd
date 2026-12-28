extends RefCounted
## Compact four-legged rigs. Units in the file are relative to the withers.
## The soles follow the travelled distance through the support part of a stride.
const FUR = preload("res://game/sh/pet_coat.gdshader")
const LEAD = preload("res://game/sh/pet_lead.gdshader")
const POOL = preload("res://game/sh/pet_shadow.gdshader")
const BONES := 32
const CAT := 4
const PELTS := [
	[["bc8955", "9c6034", "e4c294"], ["6c422d", "492817", "936146"], ["36312f", "1a1718", "857566"], ["dcc096", "c1986d", "eee0c7"]],
	[["b67e4b", "292222", "d2ac7a"], ["9a8b7b", "3e3737", "dbd3c3"], ["c9864b", "3a2a27", "d8b484"], ["8b5533", "1d1716", "a57955"]],
	[["c07432", "a95b25", "ece0cc"], ["b36a31", "2e2722", "ebdfca"], ["de9e62", "bf7548", "f2e7d0"], ["9d512d", "54372b", "dfc99e"]],
	[["b46c37", "312828", "eee6d4"], ["c78c54", "844327", "f2e4ca"], ["9e5e37", "413330", "e5d6c6"], ["c18d66", "493d36", "ddcbb2"]],
]
const CATS := [
	["988170", "3e2d25", "ded1bd"], ["cb8c54", "94451e", "ecd5af"],
	["b0ada7", "514d50", "f0eadd"], ["362d2b", "bb6433", "ede2d0"],
	["c6b295", "342627", "b6a58e"], ["342f30", "1d1b1b", "e2dacc"],
	["716962", "414144", "f3e8cd"], ["d59556", "b76938", "f4e3bf"],
]
const BELTS := ["9a3928", "295052", "743547", "335277", "93592f", "38726a"]
const EYES := ["c6a755", "94ad6f", "91a488", "a8ad63", "6fa1b8", "c3a86c", "749979", "aab17a"]

class Spec:
	var unit := .0
	var eye := .0
	var rest := PackedVector3Array()
	var models:Array[ArrayMesh] = []
	var shadow:PlaneMesh
	var cord:ArrayMesh

static func read() -> Array[Spec]:
	var f := FileAccess.open("res://data/pets.bin",FileAccess.READ)
	var result:Array[Spec] = []
	if not f or f.get_buffer(4).get_string_from_ascii() != "PET1":
		push_error("Missing companions. Run tools/pet_mesh.py")
		return result
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(.962,1.81)
	var m := ShaderMaterial.new()
	m.shader = POOL
	shadow.material = m
	var cord := lead_mesh()
	var flags := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	for kind in f.get_32():
		var a := Spec.new()
		a.unit = f.get_float()
		a.eye = f.get_float()
		a.rest = f.get_buffer(BONES*12).to_vector3_array()
		a.shadow = shadow
		a.cord = cord
		for lod in 3:
			var n := f.get_32()
			var count := f.get_32()
			assert(n > 0 and count%3 == 0)
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
			ar[Mesh.ARRAY_NORMAL] = f.get_buffer(n*12).to_vector3_array()
			ar[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n*4)
			ar[Mesh.ARRAY_CUSTOM1] = f.get_buffer(n*4)
			ar[Mesh.ARRAY_CUSTOM2] = f.get_buffer(n*4)
			ar[Mesh.ARRAY_INDEX] = f.get_buffer(count*4).to_int32_array()
			var shape := ArrayMesh.new()
			shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, flags)
			shape.custom_aabb = AABB(Vector3(-1.69,-.29,-2.14), Vector3(3.38,2.77,3.8))
			a.models.append(shape)
		result.append(a)
	assert(f.get_position() == f.get_length())
	return result

static func lead_mesh() -> ArrayMesh:
	# The shader bends this unit cylinder into a slack or taut lead.
	var v := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in 16:
		for j in 6:
			var a := TAU*j/6.
			v.append(Vector3(cos(a),i/15.,sin(a)))
			if i:
				var p := i*6+j
				var q := i*6+(j+1)%6
				indices.append_array(PackedInt32Array([p,q,p-6,q,q-6,p-6]))
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_INDEX] = indices
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	shape.custom_aabb = AABB(Vector3(-3.2,-1.2,-3.2),Vector3(6.4,3.8,6.4))
	return shape

var breed := 0
var colour := 0
var cat := false
var scale := .0
var seed_angle := .0
var cycle := .0
var walk := .0
var trot := .0
var sniff := .0
var focus := .0
var tilt := .0
var sit := .0
var stretch := .0
var groom := .0
var wash := .0
var excitement := .0
var lunge := .0
var dash := .0
var retrieve := .0
var grip := .0
var fetch_target := Vector3.ZERO
var mouth := Vector3.ZERO
var mode := -1
var collar := Vector3.ZERO
var spec:Spec
var p := PackedVector3Array()
var frames := PackedVector4Array()
var body := MeshInstance3D.new()
var pool := MeshInstance3D.new()
var line := MeshInstance3D.new()
var fur := ShaderMaterial.new()
var rope := ShaderMaterial.new()

func setup(parent:Node3D, shapes:Array[Spec], kind:int, dye:int, factor:float, angle:float) -> void:
	spec = shapes[kind]
	cat = kind >= CAT
	breed = kind
	colour = dye%(CATS.size() if cat else PELTS[kind].size())
	scale = spec.unit*factor
	seed_angle = angle
	p = spec.rest
	frames.resize(BONES*3)
	body.name = "Кошка" if cat else "Собака"
	pool.name = "Тень"
	line.name = "Поводок"
	parent.add_child(body)
	body.add_child(pool)
	body.add_child(line)
	line.top_level = true
	pool.mesh = spec.shadow
	pool.position = Vector3(0.,.048,-.073)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.mesh = spec.cord
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.hide()
	fur.shader = FUR
	rope.shader = LEAD
	var tones:Array = CATS[colour] if cat else PELTS[breed][colour]
	var leather := Color(BELTS[dye%BELTS.size()])
	fur.set_shader_parameter("base_color", Color(tones[0]))
	fur.set_shader_parameter("mantle", Color(tones[1]))
	fur.set_shader_parameter("bib", Color(tones[2]))
	fur.set_shader_parameter("collar", leather)
	fur.set_shader_parameter("iris", Color(EYES[colour] if cat else "966135"))
	fur.set_shader_parameter("pattern", Vector4(kind,colour,angle,spec.eye))
	rope.set_shader_parameter("dye", leather)
	body.material_override = fur
	line.material_override = rope

func remove() -> void:
	body.queue_free()

func stride() -> float:
	var short_legs := .69 if breed == 2 else .92 if breed == 3 else 1.
	return scale*short_legs*lerpf(1.47,2.09,trot)*(1.+dash*.198)

func travel(dt:float, moved:float, speed:float) -> void:
	trot = move_toward(trot, smoothstep(1.94,3.16,speed/scale),dt*4.43)
	walk = move_toward(walk, smoothstep(.026,.45,speed/scale),dt*7.42)
	cycle = fposmod(cycle+moved/stride(),1.)

func place(pos:Vector3, yaw:float, gradient:Vector2, distance:float) -> void:
	var y := Vector3(-gradient.x,1.,-gradient.y).normalized()
	var x := y.cross(Vector3(sin(yaw),0.,cos(yaw))).normalized()
	var z := x.cross(y)
	body.transform = Transform3D(Basis(x,y,z).scaled(Vector3.ONE*scale),pos)
	var detail := 0 if distance < (7.2 if cat else 11.6) else 1 if distance < (15.8 if cat else 27.) else 2
	if detail != mode:
		mode = detail
		body.mesh = spec.models[mode]
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detail < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.visible = detail < 2

func tether(hand:Vector3, length:float, distance:float) -> void:
	var offset := hand-collar
	line.visible = distance < 34. and offset.length_squared() > .001
	if line.visible:
		line.global_position = collar
		rope.set_shader_parameter("hand",offset)
		# Allow some slack but never let the middle sag through the pavement.
		var drop := clampf((length-offset.length())*.428,.018,.396)*(1.-.78*sniff)
		if offset.dot(body.global_basis.z)<-.048:
			# A dog bowing to smell the verge carries the line over its back.
			var crest := body.global_position.y+scale*(p[0].y+.193)
			var clear := (collar.y+offset.y*.371-crest)/(4.*.371*.629)
			drop = minf(drop, maxf(-.19,clear))
		rope.set_shader_parameter("slack",minf(drop,maxf(.056,(hand.y+collar.y)*.5-body.global_position.y-.061)))

func bind(index:int, at:Vector3, axis:Basis) -> Transform3D:
	var q := at-axis*p[index]
	var i := 3*index
	frames[i] = Vector4(axis.x.x,axis.y.x,axis.z.x,q.x)
	frames[i+1] = Vector4(axis.x.y,axis.y.y,axis.z.y,q.y)
	frames[i+2] = Vector4(axis.x.z,axis.y.z,axis.z.z,q.z)
	return Transform3D(axis,q)

func bone(index:int, a:Vector3, b:Vector3) -> void:
	var from := p[index+1]-p[index]
	bind(index,a,Basis(Quaternion(from.normalized(),(b-a).normalized())))

func leg(index:int, start:Vector3, phase:float, back:bool, rest:float) -> void:
	# A paw stays flat and travels exactly backwards along the support arc.
	# During swing the cubic joins both contacts with matching velocity.
	var stance := lerpf(.625,.461,trot)
	var swing := clampf((phase-stance)/(1.-stance),.0,1.)
	var dz := stance*.5-phase+smoothstep(.0,1.,swing)
	var up := pow(sin(PI*swing),1.56)
	if swing >= 1.:up = .0
	var step := stride()/scale*dz*walk
	var lift := up*(.143+.109*trot)*walk
	var roll := (.457*sin(TAU*swing)+.278*up)*walk
	var fore := p[index+3]
	var root := start
	var w := fore+Vector3(.0,lift+maxf(.0,roll)*.059,step)
	var ankle := p[index+2]-fore
	if back:
		w.z += rest*.358
		ankle = Basis(Vector3.RIGHT, -.23*step-1.071*rest+.153*up*walk)*ankle
		root.z += .14*step
	else:
		w.z -= rest*.127-stretch*.284
		ankle = Basis(Vector3.RIGHT,-.368*step+.47*up*walk-stretch*.593)*ankle
		root.z += step*.361
		if index==7 and groom>.001:
			# The paw comes up under the muzzle, with the elbow still
			# below the shoulder. The wrist folds as the cat licks it.
			w = w.lerp(Vector3(-.131,.602+.021*wash,.604-.019*wash),groom)
			ankle = Basis(Vector3.RIGHT,-1.482*groom)*ankle
			roll = lerpf(roll,-.553-.167*wash,groom)
	var target := w+ankle
	var a := p[index].distance_to(p[index+1])
	var b := p[index+1].distance_to(p[index+2])
	# Shoulder blade slides on the ribs and the hip lowers at full reach.
	var planar := Vector2(root.x-target.x,root.z-target.z).length_squared()
	var reach := a+b-.001
	root.y = minf(root.y,target.y+sqrt(maxf(.0001,reach*reach-planar)))
	var axis := target-root
	var length := clampf(axis.length(),absf(a-b)+.0001,reach)
	var dir := axis.normalized()
	var pole := Vector3(.0,-dir.z,dir.y).normalized()*(-1. if back else 1.)
	var offset := (a*a-b*b+length*length)/(2.*length)
	var joint := root+dir*offset+pole*sqrt(maxf(.00001,a*a-offset*offset))
	if back:
		# A folded stifle comes forward while the hock tucks beneath
		# the haunch. Avoid an IK flip near the folded singularity.
		joint = joint.lerp(root+Vector3(.0,.053,.273),smoothstep(.5,.885,rest))
	bone(index,root,joint)
	bone(index+1,joint,target)
	bone(index+2,target,w)
	bind(index+3,w,Basis(Vector3.RIGHT,roll))

func paw(i:int) -> Vector3:
	var index := 10+i*4
	var point := Vector4(p[index].x,.001,p[index].z+.038,1.)
	var row := index*3
	return body.global_transform * Vector3(frames[row].dot(point),frames[row+1].dot(point),frames[row+2].dot(point))

func tail(hips:Transform3D, time:float) -> void:
	var base := hips*p[23]
	var gap := p[23].distance_to(p[24])
	var wag := sin(time*2.731+seed_angle)*.214+sin(time*1.526)*.117
	var happy := clampf(excitement+.21*trot,.0,1.)
	if not cat:
		wag += (.249+happy*.558)*sin(time*lerpf(6.754,11.021,happy)+seed_angle)
	for i in 8:
		var s := i/7.
		var yaw := wag*(.56+.86*s)+.162*sin(3.4*s+time*3.1)
		var rise := -.31-.272*sin(PI*s)+s*s*.631+happy*.724
		if cat:
			# Tail tip is the last thing to settle after a cat stops.
			yaw = .25*sin(time*1.97+seed_angle-2.04*s)+.53*s*s*sin(time*3.91-3.*s)
			rise = .17+.736*walk+.428*sin(PI*s)+.48*excitement
			rise -= .891*s*s+sniff*.28+stretch*.44
			rise = lerpf(rise,-.44*(1.-s),sit)
			yaw += sit*(1.021+2.068*s)*(-1. if seed_angle>PI else 1.)
		elif breed == 1:
			rise -= .274
		elif breed == 2:
			rise += .911+.926*s
		elif breed == 3:
			rise += .871+.472*s
		rise = maxf(rise,asin(clampf((.084-base.y)/gap,-1.,1.)))
		var rot := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,rise)
		bind(23+i,base,rot)
		base += rot*Vector3.FORWARD*gap

func pose(time:float) -> void:
	var t := time+seed_angle*7.
	var wave := cycle*TAU
	wash = sin(t*9.336)
	var sway := .024*sin(wave-.91)*walk
	var chest_lift := (.023+.024*trot)*cos(2.*wave+.38)*walk
	var breath := .006*sin(t*3.031)
	var h := p[0]
	var c := p[1]
	var lower := minf(1.,stretch+sniff*.625+.669*retrieve)
	h.y += (.019+.024*trot)*cos(2.*wave+.44)*walk+breath*.463+lower*.021
	h.y = lerpf(h.y,.252,sit)
	h.x += sway
	h.z += sit*.129-stretch*.058
	c.x -= .871*sway
	c.y += chest_lift+breath-.293*lower
	c.y -= sit*.019
	c.z += stretch*.028+lower*.073-sit*.147
	var hips := bind(0,h,Basis(Vector3.UP,-sway*1.38)*Basis(Vector3.RIGHT,-.097*lower-.264*sit))
	var chest := bind(1,c,Basis(Vector3.UP,sway*1.741+focus*.097)*Basis(Vector3.RIGHT,.29*lower-.31*sit))
	for i in 2:
		var lead := fposmod(cycle+i*(.5-.123*dash),1.)
		var rear := fposmod(lead+lerpf(.221,.50,trot)-dash*.083,1.)
		leg(7+i*4,chest*p[7+i*4],lead,false,sit)
		leg(15+i*4,hips*p[15+i*4],rear,true,sit)
	# The neck folds forward toward a scent. The head keeps a separate hinge
	# so the muzzle can reach the ground without pressing the forehead into it.
	var pivot := chest*p[2]
	var neck := p[3]-p[2]
	var watch := focus*(1.-.88*sniff)
	var sniffing := sniff*(.961+.039*cos(t*9.34))
	var head_angle := -.021-tilt+.031*walk*sin(2.*wave-.68)+.01*cos(t*1.88)
	head_angle = lerpf(head_angle,.89 if cat else 1.031,sniffing)
	head_angle += stretch*.498
	var head_rot := Basis(Vector3.UP,watch+.04*sin(t*1.513)+sniff*.152*sin(t*3.17))
	head_rot *= Basis(Vector3.RIGHT,head_angle)*Basis(Vector3.BACK,-.038*sin(t*1.834)+watch*.081)
	var n := Basis(Vector3.UP,watch*.34)*Basis(Vector3.RIGHT,-.246*sit-.237*tilt+.814*stretch)*neck
	var aim := pivot+n
	if sniffing>.001:
		var tip := Vector3(.0,-.021,.28 if cat else .388 if breed!=2 else .32)
		var y := .102-(head_rot*tip).y
		var forward := sqrt(maxf(.031,neck.length_squared()-(pivot.y-y)*(pivot.y-y)))
		var target := Vector3(pivot.x+.031*sin(t*3.74),y,pivot.z+forward)
		aim = aim.lerp(target,sniffing)
	if groom>.001:
		aim = aim.lerp(Vector3(-.076,.871+.019*wash,.454),groom)
		var dip := Basis(Vector3.UP,-.182)*Basis(Vector3.RIGHT,.803+.126*wash)
		head_rot = head_rot.slerp(dip,groom)
	# The ball sits between the upper lip and the independently hinged
	# mandible. During pickup and delivery solve the head against the ball,
	# then invert ownership on contact. All distances are in rig units.
	var muzzle := .0
	if not cat:
		var length:float=[1.017,1.049,.952,.975][breed]
		muzzle=p[3].z*(length-.655)/.654
		var point:=Vector3(.0,-.158,muzzle-.021/scale)
		if retrieve>.0:
			var fold:=Basis(Vector3.RIGHT,.924)
			head_rot=head_rot.slerp(fold,retrieve)
			var local:=body.global_transform.affine_inverse()*fetch_target
			aim=aim.lerp(local-fold*point,retrieve)
		mouth=body.global_transform*(aim+head_rot*point)
	var tilt_axis := Basis(Quaternion(neck.normalized(), (aim-pivot).normalized()))
	var throat := bind(2,pivot,tilt_axis)
	collar = body.global_transform * (throat*p[31])
	var skull := bind(3,aim,head_rot)
	var ears := .0
	for i in 2:
		var side := 2.*i-1.
		var twitch := pow(maxf(.0,cos(t*.993+i*1.25)),26.)*sin(t*19.)*.23
		ears = .063*sin(t*3.27+i)+twitch
		if breed == 0 or breed == 3:
			ears += .132*walk*sin(wave*2.-.33+i*.29)
		else:
			ears += -.192*trot+.144*excitement
		bind(4+i,skull*p[4+i],head_rot*Basis(Vector3.RIGHT,ears)*Basis(Vector3.BACK,side*(twitch-.13*lunge)))
	var pant := .0 if cat else clampf(.167+.482*walk+.36*excitement+.123*sin(t*5.),.0,1.)*(1.-sniff)
	var jaw:=lerpf(.248*pant,.476 if breed==0 else .418,grip)
	pant*=1.-grip
	bind(6,skull*p[6],head_rot*Basis(Vector3.RIGHT,jaw))
	tail(hips,t)
	var blink := 1.-smoothstep(.007,.094,absf(fposmod(time*(1.+.118*cos(seed_angle))+seed_angle,4.163)-2.08))
	fur.set_shader_parameter("frames",frames)
	blink = maxf(blink,groom*(.53+.342*wash))
	fur.set_shader_parameter("expression",Vector4(blink,pant,focus*.118,tilt*.242))

