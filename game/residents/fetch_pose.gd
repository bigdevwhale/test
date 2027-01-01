extends RefCounted
## Time markers in seconds. The ball follows the hand solver through the
## gather, backswing and release, rather than a second animation spline.
const RELEASE:=.776
const PULLBACK:=.516
const GRAB:=.911
const LIFT:=1.921
const REST:=Vector3(-.278,.994,.302)
const LOW:=Vector3(-.324,.846,-.214)
const LEAVE:=Vector3(-.249,1.237,.606)

static func hand(g)->Vector3:
	var at:Vector3=g.style.get("contact_r",g.style.get("trade_r",REST*g.height/g.a.size))
	return g.person*at

static func swing(time:float)->Vector3:
	var t:=clampf((time-.471)/(RELEASE-.471),.0,1.)
	if time<.471:
		var pull:=smoothstep(.0,.471,time)
		return REST.lerp(LOW,pull)-Vector3(.058,.093,.0)*sin(PI*pull)
	# A pendular underarm throw, fastest as the palm swings through the
	# bottom of its arc. Lead with the hip, follow through at the elbow.
	var rise:=t*t*(2.-t)
	return LOW.lerp(LEAVE,rise)-Vector3(.049,.243,.0)*sin(PI*rise)

static func pose(g,a,style:Dictionary)->void:
	var t:float=g.time
	g.style=style
	a.body_yaw=.0
	var unit:float=g.height/a.size
	g.person=Transform3D(Basis(Vector3.UP,a.look).scaled(Vector3.ONE*a.size),Vector3(a.xz.x,a.y+.006,a.xz.y))
	for field in ["contact_l","contact_r","chest"]:style.erase(field)
	var time:float=a.age
	var arm:=REST+Vector3(.0,.021*sin(time*2.52),.013*sin(time*1.63))
	var down:=.0
	var lean:=.054
	var twist:=.0
	var grip:=.884
	var weight:=.0
	var scoop:=.292
	var free:=.0
	var other:=Vector3(.318,.94,.171)
	match g.stage:
		"ready":
			weight=1.
			lean+=.052*sin(time*1.7)
		"windup":
			var pull:=smoothstep(.0,.471,t)
			var sweep:=smoothstep(.45,RELEASE,t)
			arm=arm.lerp(swing(t),smoothstep(.0,.121,t))
			weight=1.
			lean=.054-.113*pull+.246*sweep
			twist=-.286*pull+.511*sweep
			scoop=.292-.292*pull+.942*sweep
			grip-=.277*smoothstep(RELEASE-.091,RELEASE,t)
			free=.794*pull-.253*sweep
			other+=Vector3(.081,.098,.242)*(pull-sweep)
		"cancel":
			# Someone stepped into the throw. Keep the ball in hand as
			# the palm folds towards the waist, then try another direction.
			var back:=smoothstep(.0,PULLBACK,t)
			arm=LEAVE.lerp(arm,back)-Vector3(.048,.014,.0)*sin(PI*back)
			weight=1.
			lean=.054+.133*(1.-back)
			twist=.225*(1.-back)
			scoop=.942-.65*back
			grip=.607+.277*back
			free=.541*(1.-back)
		"flight":
			if not g.from_player:
				var through:=smoothstep(.0,.217,t)
				var relax:=smoothstep(.164,.617,t)
				arm=LEAVE.lerp(Vector3(-.119,1.516,.602),through)
				weight=1.-relax
				scoop=.942+.058*through
				grip=.607-.55*smoothstep(.0,.081,t)
				lean=.054+.133*weight
				twist=.225*weight
				free=.541*weight
		"collect":
			down=smoothstep(.0,GRAB-.072,t)*(1.-smoothstep(GRAB+.138,LIFT,t))
			var carry:=smoothstep(GRAB-.135,GRAB,t)
			weight=clampf(smoothstep(.0,.472,t)+carry,.0,1.)
			grip=.067+.817*carry
			lean=.095-.041*carry
			scoop*=1.-down
			free=down
			other=other.lerp(Vector3(.235,.356,.257),down)
			arm=arm.lerp((g.person.affine_inverse()*g.pickup)/unit,down)
			arm+=Vector3(-.113,-.068,.282)*sin(PI*down)
		"offer","visitor","lower","return":
			lean+=.08*smoothstep(.0,.52,t)*(1.-smoothstep(.52,1.18,t))
	style.mode="fetch"
	style.down=down
	style.twist=twist
	style.lean=lean
	style.trade_r=arm*unit
	style.weight_r=weight
	style.grip_r=grip
	style.radius_r=.041/unit
	style.elbow_r=Vector3.ZERO
	style.forward_r=Vector3(.087,-.951,.083).lerp(Vector3(.127,.096,.982),scoop).normalized()
	style.axis_r=Vector3.BACK.lerp(Vector3(-.847,.516,.14),scoop).normalized()
	style.trade_l=other*unit
	style.weight_l=free
	style.axis_l=Vector3(.0,.32,.94).slerp(Vector3(-.121,.993,.25),down)
	style.forward_l=Vector3(-.148,-.922,.261).slerp(Vector3(-.099,-.1395,.99),down)
	style.elbow_l=Vector3.ZERO
	style.grip_l=.173
	style.smile=maxf(float(style.get("smile",.0)),.34+.1*sin(time*1.594)+.16*free)
	if down>.0:style.pitch=lerpf(float(style.get("pitch",.0)),-.471,down)

