extends RefCounted
## The shaft is defined by the working edge, then the upper and lower palm.
## Position and radius are in local metres for a person of height 1.748 m.
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const PASSES := 5
const BROOM := .118
const SHOVEL := .091
const SOCKET := .187
const HANDLE := 1.365
var index := 0
var height := 1.
var snow := false
var clock := .0
var elapsed := .0
var duration := 1.45
var pause := 2.8
var attention := .0
var interruption := .0
var base := .0
var buried := .0
var terrain := Vector2.ZERO
var drift := Vector2.ZERO
var slope := Vector2.ZERO
var floor_offset := -.006
var foot := Vector3.ZERO
var upper := Vector3.ZERO
var lower := Vector3.ZERO
var shaft := U
var pressure := .0
var resting := .0
var stroke := .0
var pass_id := 0
var cycle := 0
var progress := .0
var cast := .0
var lower_slide := .0
var upper_slide := .0
var surface := Basis.IDENTITY
var head := Vector3.ZERO
var actual := Vector3.ZERO


func _init(site:int,h:float) -> void:
	index = site
	height = h/1.748
	duration = 1.379+.271*fposmod(.567*site,1.)
	pause = 2.15+1.87*fposmod(.17+.291*site,1.)
	clock = site*.957
	elapsed = duration*(.231+fposmod(site*.627,3.98))


func season(cover:float) -> void:
	var winter := cover>(.082 if snow else .128)
	if snow==winter:return
	elapsed/=duration
	duration+=.506 if winter else -.506
	elapsed*=duration
	cycle = 0
	snow = winter


func stand(h:float,footing:float,rise:Vector2,bank:Vector2,offset:float) -> void:
	base = h
	buried = footing
	terrain = rise
	drift = bank
	floor_offset = offset
	grade(.0)


func grade(cover:float) -> float:
	slope = terrain+drift*cover
	var y := Vector3(-slope.x,1.,-slope.y).normalized()
	var x := Vector3(1.,slope.x,.0).normalized()
	surface = Basis(x,y,x.cross(y))
	return base+buried*cover


func advance(a,dt:float,hold:=false) -> void:
	var listening:bool = hold or a.greet_left>.0 or a.held_for>.0 or a.speak_for>.0 or a.heard>.0
	interruption = move_toward(interruption,1. if listening else .0,dt*(2.49 if listening else 1.96))
	attention = smoothstep(.0,1.,interruption)
	clock+=dt
	# The debris must not continue moving once the tool leaves the ground.
	if not listening and attention<.001:elapsed+=dt
	var span := PASSES*duration+pause
	if elapsed>=span:
		cycle+=floori(elapsed/span)
		elapsed=fposmod(elapsed,span)


func floor_y(x:float,z:float) -> float:
	return floor_offset+x*slope.x+z*slope.y


func motion(style:Dictionary,body_yaw:float) -> void:
	var phase := elapsed/duration
	pass_id = mini(PASSES-1,floori(phase))
	var u := clampf(phase-pass_id,.0,1.)
	var advance_end := .567 if snow else .556
	stroke = smoothstep(.032,advance_end,u)
	var lifting := smoothstep(advance_end,.738,u)
	var return_time := smoothstep(.592,.99,u)
	var drop := smoothstep(.808,1.,u)
	var pause_in := smoothstep(PASSES-.39,PASSES+.093,phase)
	var pause_out := smoothstep(PASSES*duration+pause-.737,PASSES*duration+pause,elapsed)
	resting = pause_in*(1.-pause_out)
	var listen := maxf(resting,attention)
	var work := 1.-listen
	var press := (1.-lifting+drop)*work
	pressure = clampf(press,.0,1.)
	var step := lerpf(float(pass_id),float((pass_id+1)%PASSES),return_time)
	var sweep := stroke*(1.-return_time)
	progress = float(pass_id)+stroke
	cast = lifting*(1.-drop)
	var move := sin(clock*.943+index)
	var ease := sin(sweep*PI)
	var side := .374-.781*sweep+.036*sin(step*1.72)
	var front := .701+.054*step+.047*ease
	var lift := .107*cast
	if snow:
		side = -.287+.143*step-.067*sweep
		front = .531+.522*sweep
		lift = .212*cast+.042*sin(PI*return_time)
	side = lerpf(side,-.383+.015*move,listen)
	front = lerpf(front,.469+.009*sin(clock),listen)
	lift = lift*work+.078*sin(PI*listen)
	foot = Vector3(side,floor_y(side,front)+lift,front)
	var socket := U*(SHOVEL if snow else BROOM)-B*(SOCKET if snow else .0)
	head = foot+surface*socket
	var near := .397+.034*ease+.055*cast
	var aim := Vector3(.056-.152*side,1.286+.041*ease,near)
	if snow:
		aim.x = .072-.127*side
		var retract := maxf(smoothstep(.095,.232,absf(side)),smoothstep(.043,.203,return_time))
		aim.z += .032*sweep+(.032-.031*retract)*cast
	aim = aim.lerp(Vector3(.065,1.364+.009*move,.353),listen)
	shaft = (aim-head).normalized()
	upper_slide = clampf((1.306+.039*ease+.023*listen-head.y)/shaft.y,1.064,HANDLE-.041)
	lower_slide = clampf((1.084+.023*ease+.022*listen+.029*cast-head.y)/shaft.y,.823,upper_slide-.183)
	upper = head+shaft*upper_slide
	lower = head+shaft*lower_slide
	var undo := Basis(U,-body_yaw)
	var lift_body := (.184+.085*sweep-.09*cast) if snow else (.176+.067*ease-.032*cast)
	var look := float(style.get("gaze",.0))
	style.mode = "keeper"
	style.time = clock
	style.umbrella = .0
	style.lean = lerpf(lift_body,.027+.01*move,listen)
	style.twist = lerpf(.123+side*.183,.074*look,listen)
	style.trade_l = undo*upper*height
	style.trade_r = undo*lower*height
	style.axis_l = undo*shaft
	style.axis_r = undo*shaft
	style.elbow_l = Vector3(.938+.117*listen,-.75,-.303)
	style.elbow_r = Vector3(-.789-.098*listen,-.644,-.473)
	style.forward_l = undo*Vector3(-.574,.184,1.).slide(shaft).normalized()
	style.forward_r = undo*Vector3(.289,.077,1.).slide(shaft).normalized()
	style.grip_l = .947-.136*resting
	style.grip_r = .982-.123*resting
	style.radius_l = .024
	style.radius_r = .0237
	var gaze := undo*(foot-U*1.591)
	var scan := .22*sin(clock*.779+index*2.)
	var sideways := atan2(gaze.x,gaze.z)
	style.gaze = lerpf(lerpf(sideways,scan,resting),look,attention)
	style.pitch = lerpf(lerpf(-.463+.057*move,-.092,resting),float(style.get("pitch",.0)),attention)


func socket(hands:Dictionary,yaw:float) -> Vector3:
	# IK may trim the reach a little. Recover the actual line through the two
	# grips. Its intersection with the local ground plane keeps the tool planted.
	var body := Basis(U,yaw)
	var high:Vector3 = body*hands.contact_l/height
	var low:Vector3 = body*hands.contact_r/height
	var axis := low.direction_to(high)
	var depth := (low-head).dot(surface.y)/maxf(.31,axis.dot(surface.y))
	shaft = axis
	actual = low-axis*depth
	return actual
