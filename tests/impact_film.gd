extends RefCounted
## Record real drive and traffic steps. Only the initial approach and the
## optional roadside vantage point are chosen by this script.
const Sites=preload("res://tests/car_impact_sites.gd")
const Drive=preload("res://game/leisure/drive.gd")
const DT:=1./30.

func run(f)->void:
	var g=f.g
	var w:Walker=f.w
	var car:Drive=g.outing.drive
	var streets=g.town.streets
	var selection:=OS.get_environment("LN_HIT").split(",",false)
	for label:String in ["car","side","rear","parked","lamp","tree","wall","slide"]:
		if not selection.is_empty() and not label in selection:continue
		g.outing.reset()
		g.people.social.hush()
		f.sky(22.5 if label=="lamp" else 15.23,1,1)
		w.active=true
		w.auto=Vector2.ZERO
		f.hud.root.hide()
		await f.wait_frames(6)
		var view:=Drive.DRIVER if label in ["lamp","rear","wall"] else Drive.CHASE
		var oblique:=label in ["side","car"]
		var variant:=int(OS.get_environment("LN_HIT_IDX"))
		var q:=Sites.find(w,label,variant)
		if not Sites.place(g,q,view):
			f.test(false,"starting approach for "+label)
			continue
		w.active=true
		var axis:=Vector3(-sin(car.heading),.0,-cos(car.heading))
		var right:=axis.cross(Vector3.UP)
		var distance:=.0
		var direction:=Vector2.ZERO
		var along:=.0
		var impulse:=.0
		var spring:=.0
		var passenger:=.0
		var felt:=.0
		var touch:=-1
		var other:=-1
		var count_glances:int=f.p.social.traffic.glances
		var count_replies:int=f.p.social.traffic.remarks
		var before:int=car.feedback.shocks
		var who:=false
		# Let a witness finish speaking before the cut and the next reset.
		var last_word:=-1
		for i in 226:
			if f.p.social.speaker:last_word=i
			if i>=106 and i>=last_word+9:break
			w.auto=Vector2.ZERO
			g.outing.movement(DT)
			if i==6:f.begin("hit_"+label)
			if oblique:
				var origin:Vector3=w.position
				var camera:=origin-axis*4.32+Vector3.UP*2.35+right*(5.14 if label!="side" else -5.14)
				var aim:=origin+axis*2.45+Vector3.UP*.89
				w.cam.look_at_from_position(camera,aim)
			if not car.hit.is_empty() and touch<0:
				touch=i
				other=int(car.hit.other)
				if car.hit.has("other_delta"):
					var change:Vector2=car.hit.other_delta
					var velocity:Vector2=car.hit.other_velocity+change
					direction=velocity.normalized()
					impulse=change.length()
				print("CONTACT ",label," ",touch," ",car.hit.kind," speed ",car.hit.closing," other ",other," expected ",q.other," door ",car.hit.door," at ",car.hit.point)
				f.test(car.hit.kind==q.kind and other==q.other,"target "+label)
				if label in ["car","side","rear"]:f.test(car.hit.door==(label=="side"),"contact face "+label)
			await f.next()
			felt=maxf(felt,car.feedback.passenger().length())
			for body in streets.shocks.values():
				if touch<0 or (body.stall>=0 and body.stall!=car.hit.stall) or (body.actor and body.actor.index!=other):continue
				who=true
				# The lane follower already includes the forward velocity and
				# backwards roll. travel is only the remaining lane offset.
				var move:Vector2=body.position-Town.v2(body.original.origin)
				distance=maxf(distance,move.length())
				if i-touch<=12:along=maxf(along,move.dot(direction))
				spring=maxf(spring,body.spring.length())
				passenger=maxf(passenger,body.seat().length())
		f.end()
		print("IMPACT ",label," first ",touch," shocks ",car.feedback.shocks-before," displaced ",distance," early travel ",along," delta v ",impulse," rotation ",rad_to_deg(spring)," seat ",passenger," player ",felt," glances ",f.p.social.traffic.glances-count_glances," replies ",f.p.social.traffic.remarks-count_replies)
		f.test(touch>0 and car.feedback.shocks>before and felt>.0001,"collision feedback "+label)
		if label in ["side","car","rear","parked"]:
			f.test(who and distance>.15 and along>.08 and impulse>1. and spring>.001,"response of hit car "+label)
			if label!="parked":f.test(passenger>.002,"seat recoil "+label)
		g.outing.reset()
		await f.wait_frames(5)
