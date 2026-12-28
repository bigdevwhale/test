extends RefCounted
## A short cast with repeatable bites. No failure state, timers, currency or
## inventory. Missing a bite simply leaves the float drifting until the next.
const Kit=preload("res://game/leisure/rod.gd")
const Steering=preload("res://game/leisure/ride.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
signal water_sound(event:String,frozen:bool)
var tackle:Kit
var stage:=""
var mark:=Vector3.ZERO
var point:=Vector3.ZERO
var splash:=Vector3.ZERO
var catch_pos:=Vector3.ZERO
var age:=0.
var clock:=0.
var yaw:=.0
var lift:=.0
var cast_from:=Vector3.ZERO
var wait_for:=6.
var fish_kind:=-1
var fish_length:=.31
var focus:=Transform3D.IDENTITY
var signal_age:=100.
var power:=.0
var rng:=RandomNumberGenerator.new()
var gauge
var material:ShaderMaterial
var ice:=false

static func spot(w:Walker)->Vector3:
	# Test actual water depth and the collision deck above it, including
	# while seated. Search a forward fan, then turn toward the closest bank.
	var o:=Town.v2(w.cam.global_position)
	var near:=false
	for zone in w.town.pools:
		if zone[0].grow(15.).has_point(o):
			near=true
			break
	if not near:return Vector3.INF
	var best:=Vector3.INF
	var score:=INF
	for deg:int in [0,7,-7,15,-15,25,-25,38,-38,55,-55,74,-74,96,-96,120,-120,146,-146,180]:
		var dir:=Steering.along(w.yaw+deg_to_rad(deg))
		var cost:=absf(float(deg))*.091
		if cost>score:continue
		for d:float in [7.6,8.5,6.6,9.5,5.4,11.0,12.5,4.23,13.87]:
			var p:=o+dir*d
			var y:=w.town.water_at(p.x,p.y)
			if y< -480. or w.cam.global_position.y-y>7. or w.cam.global_position.y-y<.55:continue
			if Steering.ground(w,p,y+.25)>y-.076:continue
			var path_ok:=true
			# Avoid casting through a building, tree trunk or land across a bend.
			for j in 10:
				var u:=.16+.078*j
				var test:=o.lerp(p,u)
				var h:=lerpf(w.cam.global_position.y,y,u)+sin(PI*u)*.74
				if w.world.ground(test.x,test.y)>h-.03 or w.flora_push(test).distance_to(test)>.03:
					path_ok=false
					break
			if not path_ok:continue
			var ok:=true
			for i in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
				var s:Vector2=p+i*.32
				if absf(w.town.water_at(s.x,s.y)-y)>.045:
					ok=false
					break
			if not ok:continue
			var value:=cost+absf(d-7.6)
			if value<score:
				score=value
				best=Vector3(p.x,y,p.y)
			break
	return best

func begin(w:Walker,parent:Node3D,overlay,freezing:bool)->bool:
	mark=spot(w)
	if not mark.is_finite():return false
	if not tackle:
		tackle=Kit.new()
		parent.add_child(tackle)
		tackle.build()
	gauge=overlay
	material=w.world.water_material
	ice=freezing
	focus=w.cam.global_transform
	clock=0.
	age=0.
	signal_age=100.
	w.vel=Vector2.ZERO
	var delta:=mark-w.cam.global_position
	yaw=atan2(-delta.x,-delta.z)
	lift=atan2(delta.y,Town.v2(delta).length())
	point=mark
	w.yaw=yaw
	w.pitch=lift+.079
	w.zoom=.0
	tackle.show()
	tackle.palm.hide()
	tackle.catch_view.hide()
	tackle.bobber.hide()
	tackle.line.clear_surfaces()
	transition("cast")
	return true

func transition(next:String)->void:
	stage=next
	age=.0
	match next:
		"cast":
			cast_from=Vector3.ZERO
			tackle.bobber.hide()
			tackle.catch_view.hide()
			gauge.shortcuts([])
			gauge.message("Лунка во льду" if ice else "Заброс",1.3,"fish")
		"drift":
			wait_for=rng.randf_range(5.5,12.75)
			gauge.message("Когда поплавок нырнёт, нажмите E или левую кнопку мыши",3.94,"fish")
		"bite":
			water_sound.emit("bite",ice)
			pulse(point,1.)
			gauge.message("Клюёт!   E   Подсечь",4.73,"fish")
		"pull":
			water_sound.emit("pull",ice)
			gauge.message("")
			gauge.shortcuts([])
			pulse(point,1.52)
			fish_kind=(fish_kind+rng.randi_range(1,2))%3 if fish_kind>=0 else rng.randi_range(0,2)
			tackle.catch_kind(fish_kind)
			fish_length=rng.randf_range(.188,.317)
			catch_pos=point
		"caught":
			gauge.message("")
			gauge.shortcuts([["%s  ·  %d см"%[Kit.Fish.TITLES[fish_kind],roundi(fish_length*100.)],""],["E","Отпустить рыбу"],["F","Закончить"]])
		"release":
			gauge.shortcuts([])
			gauge.message("Рыба вернулась в озеро",2.63,"water")
		"ready":
			gauge.shortcuts([["E","Ещё заброс"],["F","Убрать удочку"]])

func interact()->void:
	match stage:
		"drift":
			gauge.message("Поплавок пока на поверхности",1.83,"water")
		"bite":transition("pull")
		"caught":transition("release")
		"ready":transition("cast")

func pulse(p:Vector3,strength:float)->void:
	splash=p
	signal_age=0.
	power=strength

func look_by(w:Walker,d:Vector2)->void:
	w.yaw=yaw+clampf(wrapf(w.yaw-yaw-d.x,-PI,PI),-.817,.817)
	w.pitch=clampf(w.pitch-d.y,lift-.467,lift+.664)

func step(w:Walker,dt:float)->void:
	age+=dt
	clock+=dt
	signal_age+=dt
	var eye:=focus.origin+U*.004*sin(w.breath*1.24)
	var engaged:=stage in ["pull","caught","release"]
	if engaged:
		w.yaw=lerp_angle(w.yaw,yaw,1.-exp(-dt*5.))
		w.pitch=lerpf(w.pitch,-.171,1.-exp(-dt*5.))
	var to:=Transform3D(Basis.from_euler(Vector3(w.pitch,w.yaw,0.)),eye)
	w.cam.global_transform=focus.interpolate_with(to,smoothstep(0.,.726,clock)) if clock<.726 else to
	var zoom:=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and w.active
	w.cam.fov=lerpf(w.cam.fov,28. if zoom and not engaged else minf(w.fov,56.5),1.-exp(-dt*6.))
	var rod_pitch:=lift+.146+sin(clock*.79)*.009
	var flex:=.0
	var spool:=.0
	if stage=="cast":flex=sin(smoothstep(.03,1.05,age)*PI)*1.03
	elif stage=="pull":
		flex=.779*smoothstep(.0,.37,age)+.14*sin(minf(age,1.)*PI)
		spool=age*10.
	elif stage=="caught":flex=.779+.016*sin(age*1.4)
	elif stage=="release":flex=.779*(1.-smoothstep(.0,.8,age))
	var tip:=tackle.aim(eye,yaw,rod_pitch,flex,spool)
	var v:=Basis(U,yaw)
	var bob:=.005*sin(4.2*clock)+.0023*cos(7.7*clock)
	var tilt:=.065*sin(clock*2.7)
	var sag:=.163
	if stage=="cast":
		var cast_t:=clampf((age-.491)/1.01,0.,1.)
		if cast_t<=.0:
			point=tip-U*.41
			cast_from=point
		else:
			if cast_from.is_zero_approx():cast_from=tip-U*.41
			point=cast_from.lerp(mark,cast_t)+U*4.68*cast_t*(1.-cast_t)
			tilt+=.54*sin(PI*cast_t)
			sag=.316*cast_t
		if cast_t>=1.:
			water_sound.emit("cast",ice)
			pulse(mark,1.34)
			transition("drift")
	if stage in ["drift","bite"]:
		point=mark+v.x*(sin(clock*.583)*(.027 if ice else .097))+U*bob
		if stage=="bite":
			var submerge:=smoothstep(.14,.81,age)*(.741+.259*sin(age*5.88))
			point.y-=submerge*.183
			tilt-=submerge*.486
			if signal_age>.956:pulse(point,.93)
			if age>4.7:transition("drift")
		elif age>wait_for:transition("bite")
		elif signal_age>2.42:pulse(point,.25)
	if stage in ["cast","drift","bite"]:
		tackle.float_at(point,yaw,tilt)
		tackle.filament(eye,tip,point+U*.067,sag)
	else:
		tackle.bobber.hide()
		var close:=eye+v*Vector3(-.061,-.19+.0059*sin(clock*2.19),-.634)
		var rate:=fish_length/.355
		var grip:=(tackle.depth-.006)*rate
		var rise:=smoothstep(1.196,1.763,age) if stage=="pull" else 1. if stage=="caught" else 1.-smoothstep(.0,.54,age) if stage=="release" else 0.
		tackle.support(close,yaw,rise,grip)
		if stage=="pull":
			var t:=smoothstep(.065,1.87,age)
			var pos:=catch_pos.lerp(close,t)+U*(.226*sin(PI*t))
			if t>.08:tackle.wriggle(pos,yaw,clock*13.,rate)
			tackle.filament(eye,tip,tackle.mouth() if t>.08 else pos,.042)
			if t>=1.:transition("caught")
		elif stage=="caught":
			tackle.wriggle(close,yaw,clock*3.79,rate)
			tackle.filament(eye,tip,tackle.mouth(),.058)
		elif stage=="release":
			tackle.line.clear_surfaces()
			var t:=clampf(age/1.316,0,1)
			var pos:=close.lerp(mark-U*.17,t)+U*(.86*t*(1.-t))
			tackle.wriggle(pos,yaw+t*PI*.54,clock*14.,rate)
			if t>=1.:
				tackle.catch_view.hide()
				water_sound.emit("release",ice)
				pulse(mark,1.78)
				transition("ready")
		elif stage=="ready":
			tackle.float_at(tip-U*.398,yaw,tilt)
			tackle.filament(eye,tip,tip-U*.339,.022)
	material.set_shader_parameter("line_splash",Vector4(splash.x,splash.z,minf(4.,signal_age),power))
	material.set_shader_parameter("ice_cast",Vector3(mark.x,mark.z,1. if ice else .0))

func stop(w:Walker)->void:
	if tackle:tackle.hide()
	if material:
		material.set_shader_parameter("line_splash",Vector4.ZERO)
		material.set_shader_parameter("ice_cast",Vector3.ZERO)
	stage=""
	w.pitch=clampf(w.pitch,-.319,.442)
	w.zoom=0.
	w.cam.fov=w.fov
