extends SceneTree
## --headless --script res://tests/pigeons.gd
## Append -- --crossings 0 for 30 approaches. Vary the final seed for
## other approach angles, starting positions and flight schedules.
## A small paved yard with a road, a pond edge, a wall and a single tree.
const Flock=preload("res://game/residents/pigeons.gd")
class Plaza:
	func ground(x:float,z:float)->float:return x*.014-z*.02
	func lift(_x:float,_z:float,_y:float)->float:return .0
	func water_at(_x:float,z:float)->float:return 1. if z>5. else -999.
	func on(x:float,_z:float)->Color:return Color.RED if x< -4. else Color.GREEN
	func push(q:Vector2,_y:float)->Vector2:
		if absf(q.x-3.1)<.23 and q.y>-.6 and q.y<4.:return q+Vector2.RIGHT
		return q

class WalkerMock:
	var position:=Vector3(-1.,.04,-3.)
	var vel:=Vector2.ZERO
	var world:=Plaza.new()
	var town:=Plaza.new()
	var outing:={"mode":"","drive":{"parked":false,"parked_at":Vector2.INF,"heading":.0}}
	var cam:=Camera3D.new()
	func flora_push(q:Vector2)->Vector2:
		return q+Vector2.UP if Vector2(1.37,2.4).distance_squared_to(q)<.095 else q

class Crowd:
	var pets:={"dogs":{},"cats":{}}
	var level:=2
	var models:={"winter":.0}
	var distance_scale:=1.
	var visible_people:=[]
	func height(q:Vector2)->float:return q.x*.014-q.y*.02

var stage:=Node3D.new()
var w:=WalkerMock.new()
var p:=Crowd.new()
var flock:=Flock.new()
var checks:=0
var failures:=0
var contacts:=0
var launches:=0
var min_gap:=INF
var low_wing:=INF
var low_tail:=INF
var max_bite:=.0
var max_step:=.0
var max_yaw:=.0
var peak:=0
var frames:=0
var bird_steps:=0
var sites:=[0,1]
var keys:={}
var working:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,message:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=14:push_error(message)

func simulate(count:int,dt:float,bell:=false)->void:
	var g=flock.groups[0]
	for k in count:
		var old:={}
		for b in g.birds:old[b.index]=[b.position,b.yaw,b.airborne]
		w.position+=Vector3(w.vel.x,.0,w.vel.y)*dt
		w.position.y=p.height(Vector2(w.position.x,w.position.z))
		var eye:=w.position+Vector3.UP*1.66
		w.cam.position=eye
		var start:=Time.get_ticks_usec()
		flock.tick(p,dt,eye,bell and k==0,sites)
		working+=Time.get_ticks_usec()-start
		frames+=1
		peak=maxi(peak,flock.flying)
		for a in g.birds:
			bird_steps+=1
			keys[a.state]=true
			check(a.position.is_finite() and is_finite(a.yaw),"Invalid flight pose")
			check(a.height>=.0 and absf(p.height(a.xz)-a.floor_y)<.001,"Ground height")
			if old.has(a.index):
				var data:Array=old[a.index]
				var delta:float=a.position.distance_to(data[0])
				max_step=maxf(max_step,delta/dt)
				max_yaw=maxf(max_yaw,absf(wrapf(a.yaw-data[1],-PI,PI))/dt)
				check(delta<dt*14.1+.012,"Abrupt movement %s"%delta)
				if a.airborne and not data[2]:launches+=1
			if not a.airborne:
				check(flock.available(a.xz),"Unsafe landing at %s"%a.xz)
			low_tail=minf(low_tail,a.tail_tip.y-p.height(Vector2(a.tail_tip.x,a.tail_tip.z)))
			if a.wing>.878:low_wing=minf(low_wing,minf(a.tips[0].y,a.tips[1].y)-a.floor_y)
			for b in g.birds:
				if b.index<=a.index:continue
				var sep:float=b.position.distance_to(a.position)
				min_gap=minf(min_gap,sep)
				check(sep>.222,"Flock contact %s, %s at %s"%[a.state,b.state,sep])
		for hit in g.bites:
			var nearest:=INF
			for b in g.birds:nearest=minf(nearest,b.bill.distance_to(hit))
			contacts+=1
			max_bite=maxf(max_bite,nearest)
			check(nearest<.034,"Bill missed a grain by %.4f m"%nearest)

func crossings(batch:int)->void:
	var g=flock.groups[0]
	var people:=[p.visible_people[0]]
	var walker:={"xz":Vector2.ZERO,"role":"walker","off":false,"pace":1.31,"y":.0,"facing":Vector2.RIGHT}
	for event in 5:
		var speed:float=[1.57,4.29,6.48,2.38,1.31][event]
		var minima:=INF
		var samples:=0
		var passage:=0
		var worst:=[]
		var radius:float=[.344,.344,.346,.303,.341][event]
		for trial in 6:
			flock.reset()
			g.key=711197+trial*817+batch*153+event*7
			p.visible_people=people.duplicate()
			if event==4:p.visible_people.append(walker)
			p.pets.dogs.clear()
			w.outing.mode="bike" if event==2 else ""
			var dt:=1./24.
			var direction:=Vector2.from_angle(2.4*trial+.16+batch*.73)
			var along:float=[.0,.0,.632,.247,.0][event]
			var height:=.68 if event==3 else 1.747
			for i in ceili(7.76/speed/dt):
				var at:=direction*(-3.86+float(i)*dt*speed)+direction.orthogonal()*(.113*sin(float(trial)))
				w.position=Vector3(at.x,.0,at.y) if event<=2 else Vector3(-3.23,.0,-3.36)
				w.vel=direction*speed if event<=2 else Vector2.ZERO
				if event==3:p.pets.dogs[1]={"pos":at,"speed":speed,"yaw":atan2(direction.x,direction.y),"model":{"cat":false}}
				if event==4:
					walker.xz=at
					walker.facing=direction
					walker.y=p.height(at)
				if i==2:flock.feed(0,Vector2(.016,.043),4)
				simulate(1,dt)
				if event<=2:at+=w.vel*dt
				for a in g.birds:
					if a.height>height:continue
					var d:Vector2=a.xz-at
					var gap:float=(d-direction*clampf(d.dot(direction),-along,along)).length()
					if gap<minima:
						minima=gap
						worst=[trial,i,a.index,a.state,a.height,a.xz,at,a.alarm,a.cool]
					samples+=1
					if gap<radius:passage+=1
		print("Approach ",event," closest ",minima," under ",radius," ",passage,"/",samples," worst ",worst)
		check(passage==0,"Approach "+str(event)+" contacts "+str(passage))

func run()->void:
	root.add_child(stage)
	stage.add_child(w.cam)
	flock.build(w,stage)
	check(flock.add(Vector2.ZERO,1417,9)==0,"Feeding yard")
	check(flock.add(Vector2(82.,.0),7,8)==1,"Distant flock")
	check(flock.add(Vector2(-5.,1.),8)==-1 and flock.add(Vector2(.0,7.),1)==-1,"Road and water")
	p.visible_people=[{"xz":Vector2(.0,1.93),"role":"feeder","off":false,"pace":.0,"y":.0,"facing":Vector2.UP}]
	var args:=OS.get_cmdline_user_args()
	if args.has("--crossings"):
		crossings(int(args[-1]) if args[-1].is_valid_int() else 0)
		print("Pigeon approach checks ",checks,", failed ",failures)
		stage.free()
		quit(1 if failures else 0)
		return
	simulate(8,1./60.)
	var g=flock.groups[0]
	check(flock.active==9 and not flock.groups[1].visible,"Render budget and distant birds")
	for round_ in 3:
		if round_==2:p.models.winter=1.
		var step:float=[1./60.,1./30.,1./20.][round_]
		w.position=Vector3(-.25,.0,-1.1)
		w.vel=Vector2.ZERO
		for i in 5:
			var seed_at:=Vector2.from_angle(2.4*i)*.31
			check(flock.feed(0,seed_at,1),"Grain accepted")
			simulate(4,step)
		simulate(ceili(7.5/step),step)
		print("Meal ",round_," taken ",g.eaten," remaining ",g.feed.size())
		check(g.eaten>0,"Birds ignore the food")
		var before:=launches
		simulate(ceili(3.43/step),step,true)
		check(launches>before,"No response to a bell")
		w.position=Vector3(2.71,.0,-1.4)
		check(flock.feed(0,Vector2(.0,-.04),12),"Second serving")
		simulate(ceili(6./step),step)
		p.pets.dogs[1]={"pos":Vector2(.1,.3),"speed":2.1,"yaw":.0,"model":{"cat":false}}
		simulate(ceili(2.37/step),step)
		p.pets.dogs.clear()
		w.outing.mode="bike"
		w.position=Vector3(-3.2,.0,-.18)
		w.vel=Vector2(4.44,.0)
		simulate(ceili(1.54/step),step)
		w.vel=Vector2.ZERO
		w.outing.mode=""
		simulate(ceili(4./step),step)
	check(low_tail>.0 and low_wing>.0,"Feather clearance")
	check(contacts>9 and launches>12 and peak>=3,"Feeding and flock flight")
	for state in ["idle","walk","peck","alert","takeoff","fly","land"]:check(keys.has(state),"Missing "+state)
	p.level=0
	flock.tick(p,.034,w.position,false,sites)
	check(flock.active==0 and flock.flying==0 and not flock.rig.root.visible,"Disabled")
	flock.reset()
	print("Pigeon steps ",bird_steps,", bites ",contacts,", launches ",launches,", peak ",peak,", gap ",min_gap,
		", low wing ",low_wing,", low tail ",low_tail,", max bite ",max_bite,", max step/s ",max_step,", max yaw/s ",max_yaw)
	print("Average per active flock %.2f us"%[float(working)/maxi(1,frames)])
	print("Pigeon checks ",checks,", failed ",failures)
	stage.free()
	quit(1 if failures else 0)

