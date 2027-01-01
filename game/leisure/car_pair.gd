extends RefCounted
## Planar two-body contact in metres, seconds and kg. Godot +Y yaw
## moves a point r in the XZ plane along r.orthogonal().
var mass := 1360.
var other_mass := 1360.
var own := Vector2(2.218,.916)
var other := Vector2(2.17,.9)
var normal := Vector2.ZERO
var arm := Vector2.ZERO
var other_arm := Vector2.ZERO
var impulse := Vector2.ZERO
var spin := .0
var other_spin := .0
var closing := .0
var sliding := .0
var loss := .0

static func projected(axis:Vector2,size:Vector2,n:Vector2) -> float:
	return absf(axis.dot(n))*size.x+absf(axis.cross(n))*size.y

# Tangential extent of the leading face within 25 mm of its support
# plane. Near-parallel bumpers share a patch, oblique blows use a corner.
static func patch(axis:Vector2,size:Vector2,n:Vector2,t:Vector2) -> Vector2:
	var span := Vector2.ZERO
	for i in 2:
		var u := axis if i==0 else axis.orthogonal()
		var end := size[i]*signf(u.dot(n))
		var low := move_toward(end,-end,.025/maxf(.00001,absf(u.dot(n))))
		if end==.0:
			end = size[i]
			low = -end
		var k := t.dot(u)
		span += Vector2(minf(end*k,low*k),maxf(end*k,low*k))
	return span

func locate(d:Vector2,offset:Vector2,axis:Vector2) -> void:
	var depth := INF
	for n:Vector2 in [axis,axis.orthogonal(),d,d.orthogonal()]:
		var projection := offset.dot(n)
		var penetration := projected(d,own,n)+projected(axis,other,n)-absf(projection)
		if penetration<depth-.00015:
			depth = penetration
			normal = -n if projection>.0 else n
	var t := normal.orthogonal()
	var a := patch(d,own,-normal,t)
	var b := patch(axis,other,normal,t)+Vector2.ONE*offset.dot(t)
	var centre := .5*(maxf(a.x,b.x)+minf(a.y,b.y))
	var face := .5*(-projected(d,own,normal)+offset.dot(normal)+projected(axis,other,normal))
	arm = normal*face+t*centre
	other_arm = arm-offset

func solve(v:Vector2,omega:float,u:Vector2,turn:float,grip:float) -> void:
	var t := normal.orthogonal()
	var a := arm.orthogonal()
	var b := other_arm.orthogonal()
	var relative := v+a*omega-u-b*turn
	closing = maxf(.0,-relative.dot(normal))
	var shear := relative.dot(t)
	sliding = absf(shear)
	impulse = Vector2.ZERO
	spin = .0
	other_spin = .0
	loss = .0
	if closing<=.0:return
	# I = m (L² + W²)/12 for the full body dimensions. Include both
	# rotational terms so a corner hit spends some energy on turning.
	var inv_a := 3./(mass*own.length_squared())
	var inv_b := 3./(other_mass*other.length_squared())
	var linear := 1./mass+1./other_mass
	var an := a.dot(normal)
	var bn := b.dot(normal)
	var at := a.dot(t)
	var bt := b.dot(t)
	var kn := linear+an*an*inv_a+bn*bn*inv_b
	var kt := linear+at*at*inv_a+bt*bt*inv_b
	var cross_term := an*at*inv_a+bn*bt*inv_b
	# Soft contacts settle. Bumpers can flex at low road speed, while
	# faster crashes absorb more of the energy in permanent deformation.
	var elasticity := smoothstep(.5,3.8,closing)*lerpf(.206,.074,smoothstep(4.,24.,closing))
	var bounce := closing*(1.+elasticity)
	var mu := lerpf(.146,.233,grip)
	# Solve for sticking contact first. If that would require too much
	# friction, solve on the sliding edge of the Coulomb cone instead.
	var det := kn*kt-cross_term*cross_term
	var jn := (bounce*kt+shear*cross_term)/det
	var jt := (-shear*kn-bounce*cross_term)/det
	if absf(jt)>mu*jn:
		var edge := signf(jt)*mu
		jn = bounce/(kn+cross_term*edge)
		jt = jn*edge
	impulse = normal*jn+t*jt
	spin = a.dot(impulse)*inv_a
	other_spin = -b.dot(impulse)*inv_b
	loss = maxf(.0,closing*jn-shear*jt-.5*(kn*jn*jn+kt*jt*jt+2.*cross_term*jn*jt))
