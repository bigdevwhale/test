extends SceneTree
## Step the mathematical impulse in isolation, independent of lane following.
## Godot --headless --path . --script res://tests/car_pair.gd
const Pair = preload("res://game/leisure/car_pair.gd")
const Specs = preload("res://game/leisure/vehicle_specs.gd")
var checks := 0
var failed := 0
var samples := 0
var momentum_error := .0
var angular_error := .0
var energy_error := .0

func expect(ok:bool,what:String) -> void:
	checks+=1
	if ok:return
	failed+=1
	if failed<9:push_error(what)

func shape(group:int) -> Vector2:
	var s := Specs.Vehicles.measure(group)
	return Vector2(s.x,s.y)

func body(a:int,b:int) -> Pair:
	var c := Pair.new()
	c.mass = Specs.mass_for(a)
	c.other_mass = Specs.mass_for(b)
	c.own = shape(a)
	c.other = shape(b)
	return c

func bumper(a:int,b:int,speed:float,lead:float) -> Vector3:
	var c := body(a,b)
	var d := Vector2.UP
	c.locate(d,d*(c.own.x+c.other.x),d)
	c.solve(d*speed,.0,d*lead,.0,1.)
	expect(c.normal==-d and absf(c.spin)+absf(c.other_spin)<.00001,"Centred impact has torque")
	return Vector3(speed+c.impulse.dot(d)/c.mass,lead-c.impulse.dot(d)/c.other_mass,c.loss)

func sample(c:Pair,d:Vector2,q:Vector2,n:Vector2,v:Vector2,u:Vector2,wa:float,wb:float,grip:float) -> void:
	c.locate(d,q,n)
	c.solve(v,wa,u,wb,grip)
	var i_a := c.mass*c.own.length_squared()/3.
	var i_b := c.other_mass*c.other.length_squared()/3.
	var a := v+c.impulse/c.mass
	var b := u-c.impulse/c.other_mass
	var pre := v+c.arm.orthogonal()*wa-u-c.other_arm.orthogonal()*wb
	var post := a+c.arm.orthogonal()*(wa+c.spin)-b-c.other_arm.orthogonal()*(wb+c.other_spin)
	var dp := (a-v)*c.mass+(b-u)*c.other_mass
	var angular := absf(c.spin*i_a+c.other_spin*i_b+q.orthogonal().dot((b-u)*c.other_mass))
	var e := (v.length_squared()-a.length_squared())*c.mass+(u.length_squared()-b.length_squared())*c.other_mass
	e += (wa*wa-pow(wa+c.spin,2.))*i_a+(wb*wb-pow(wb+c.other_spin,2.))*i_b
	momentum_error=maxf(momentum_error,dp.length())
	angular_error=maxf(angular_error,angular)
	energy_error=maxf(energy_error,absf(.5*e-c.loss))
	expect(dp.length()<.05 and angular<.32,"Unbalanced impulse")
	# Vector2 stores single-precision components. At bus masses the roundoff
	# from comparing two multi-megajoule kinetic energies can exceed 1 J.
	var precision := .005+2.e-7*(v.length_squared()*c.mass+u.length_squared()*c.other_mass)
	expect(e*.5>=-precision,"Collision produced energy")
	expect(absf(e*.5-c.loss)<precision,"Energy accounting")
	expect(post.dot(c.normal)>=-.00004,"Bodies still approaching")
	expect(c.impulse.is_finite() and is_finite(c.spin+c.other_spin),"Nonfinite impact")
	expect(absf(c.impulse.cross(c.normal))<=.234*c.impulse.dot(c.normal)+.022,"Unbounded friction")
	if pre.dot(c.normal)>=.0:expect(c.impulse==Vector2.ZERO,"Impulse while separating")
	samples+=1

func _initialize() -> void:
	var soft := bumper(0,0,.4,.0)
	var same := bumper(0,0,13.,-13.)
	var tail := bumper(0,0,18.,7.)
	var light := bumper(4,36,13.,.0)
	var heavy := bumper(36,4,13.,.0)
	var bus := bumper(4,2,13.,.0)
	expect(absf(soft.x-.2)<.0001 and absf(soft.y-.2)<.0001,"Restitution at walking pace")
	expect(same.x<-.6 and absf(same.x+same.y)<.0001,"Symmetric head-on")
	expect(tail.x>7. and tail.y>tail.x and tail.y<18.,"Rear hit must push the leader forward")
	expect(bus.x<light.x and light.x<heavy.x and bus.y<light.y and heavy.y>light.y,"Inverted mass response")
	var rng := RandomNumberGenerator.new()
	rng.seed=515711
	var all := Specs.Vehicles.BODY+[2]
	for main:int in all:
		for target:int in all:
			var c := body(main,target)
			for i in 130:
				var a := Vector2.from_angle(rng.randf_range(-PI,PI))
				var b := Vector2.from_angle(rng.randf_range(-PI,PI))
				# Make the supporting plane of at least one real face touch.
				var tangent := b.orthogonal()
				var s := 1. if i%2 else -1.
				var corner := a*c.own.x*signf(a.dot(tangent))+a.orthogonal()*c.own.y*signf(a.orthogonal().dot(tangent))
				var q := (corner+tangent*c.other.y)*s+b*c.other.x*rng.randf_range(-.99,.99)
				sample(c,a,q,b,a*rng.randf_range(-7.,37.),b*rng.randf_range(-4.,20.),
					rng.randf_range(-1.7,1.7),rng.randf_range(-1.7,1.7),rng.randf_range(.33,1.))
	print("Rear at 18 vs 7 m/s ",tail," light ",light," pickup ",heavy," bus ",bus)
	print("Pairs ",samples," peak momentum residual ",momentum_error," angular ",angular_error," loss ",energy_error," J")
	print("Pair checks ",checks,", failed ",failed)
	quit(1 if failed>0 else 0)
