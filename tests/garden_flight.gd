extends SceneTree
## Small deterministic tests. No city build, clock or user profile.
const Flight=preload("res://game/nature/garden_flight.gd")
const Trail=preload("res://game/nature/wing_trail.gd")
const Climate=preload("res://game/nature/climate.gd")
class Field:
	extends World
	var paving:=.0
	var roof:=false
	func ground(x:float,_z:float)->float:return -.36 if x>1581. else 0.
	func roof_cover(_p:Vector3)->float:return 1. if roof else .0
	func on(_x:float,_z:float)->Color:return Color(paving,.0,.0,.0)

var checks:=0
var failed:=0
var climate:=Climate.new()
var f:=Flight.new()
var w:=Field.new()
var at:=Vector3(1566.,1.61,4.91)
var holder:=Node3D.new()

func _initialize()->void:run.call_deferred()

func expect(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<9:push_error(label)

func tick(p:Vector3,level:=1,night:=.0,ride:=false)->void:
	f.follow(p,night,.66,climate,level,ride)
	f.update(1./60.)

func empty()->bool:
	return not f.butterflies.visible_instance_count and not f.skimmers.visible_instance_count and not f.air.visible_instance_count

func weather()->void:
	climate.configure(1,1,true)
	tick(at)
	expect(f.enabled and f.butterflies.visible_instance_count>0,"Summer butterflies")
	expect(f.air.visible_instance_count>0,"Summer pollen")
	tick(at,1,1.)
	expect(f.sparks>.92 and f.air.visible_instance_count>0,"Warm forest night")
	expect(not f.butterflies.visible_instance_count and not f.skimmers.visible_instance_count,"No resting visitors drawn after dark")
	tick(at,1,.0,true)
	expect(empty(),"Vehicle")
	f.suppressed=true
	tick(at)
	expect(empty(),"Ambient comparison switch")
	f.suppressed=false
	f.follow(at,1.,.0,climate,2,false)
	expect(empty(),"No night lights in open fields")
	tick(at+Vector3.UP*18.)
	expect(empty(),"Roof camera")
	w.roof=true
	tick(at)
	expect(empty(),"Interior")
	w.roof=false
	for profile:Vector2i in [Vector2i(1,4),Vector2i(1,5),Vector2i(1,7),Vector2i(1,8),Vector2i(3,1),Vector2i(3,8)]:
		climate.configure(profile.x,profile.y,true)
		tick(at)
		expect(empty(),"Weather "+str(profile))
	climate.configure(0,1,true)
	tick(at)
	expect(f.butterflies.visible_instance_count>0,"Spring flight")
	climate.ground.w=.966
	tick(at)
	expect(empty(),"No flight in a gale")
	climate.configure(1,1,true)
	var shore:Vector3=f.shore.values()[0][0]
	tick(shore+Vector3.UP)
	expect(f.skimmers.visible_instance_count>0,"Dragonflies on pond margin")
	climate.ground.z=.93
	tick(shore+Vector3.UP)
	expect(f.skimmers.visible_instance_count==0,"Frozen pond")
	climate.configure(1,2,true)
	tick(at)
	tick(at,1,.0,true)
	tick(at)
	expect(f.air.visible_instance_count>0,"Return from vehicle")

func performance()->void:
	w.paving=1.
	expect(not f.meadow(Vector2(1601.,49.)),"No flights over paving")
	w.paving=0.
	expect(not f.meadow(Vector2(1584.,1.)),"No meadow on open water")
	var elapsed:=[]
	for level in 3:
		tick(at,level)
		var count:=0
		var active:=0
		var start:=Time.get_ticks_usec()
		for i in 1200:
			tick(at,level)
			count=maxi(count,f.butterflies.visible_instance_count)
			active=maxi(active,f.air.visible_instance_count)
		elapsed.append(snappedf((Time.get_ticks_usec()-start)/1200.,.01))
		expect(count<=Flight.BUTTERFLIES[level] and count>0,"Butterfly cap")
		expect(active<=Flight.MOTES[level] and active>0,"Air cap")
		expect(f.skimmers.visible_instance_count<=Flight.SKIMMERS[level],"Skimmer cap")
		print("q",level," peak ",count," butterflies, ",active," air instances")
	print("Fixed plot, microseconds per update ",elapsed)
	for i in 150:
		tick(Vector3(1566.+.172*i,1.66,6.),2)
		expect(f.nearby.size()<=81,"Neighbour cache bounded")
		expect(f.skimmers.visible_instance_count<=Flight.SKIMMERS[2],"Shore cap")

func piers()->void:
	var dock:=Flight.new()
	dock.world=w
	dock.banks(w.d.water[0],func(_x:float,_z:float)->float:return 1.16)
	expect(dock.shore.size()==f.shore.size(),"Low deck keeps shoreline")
	for route:PackedVector3Array in dock.shore.values():
		for p in route:expect(p.y>.8+.34,"Whole dart clears the timber landing")
	var bridge:=Flight.new()
	bridge.world=w
	bridge.banks(w.d.water[0],func(_x:float,_z:float)->float:return 3.32)
	expect(bridge.shore.is_empty(),"No skimmer inside a high bridge")
	var run:=Flight.new()
	run.world=w
	var river:Dictionary=w.d.water[0].duplicate()
	river.start=1581.
	river.slope=-.02
	run.banks(river)
	expect(run.shore.size()>3,"Sloping stream")
	for route:PackedVector3Array in run.shore.values():
		for p in route:
			var elevation:float=p.y-(p.x-river.start)*river.slope
			expect(elevation>.49 and elevation<1.38,"Height follows stream")

func plots()->void:
	var initial:=Flight.new()
	initial.world=w
	var field:=PackedVector3Array([Vector3(1522.,.56,6.),Vector3(1523.,.57,6.6),Vector3(1523.4,.51,5.3)])
	var dice:=RandomNumberGenerator.new()
	dice.seed=17
	var traveller:=Trail.new(Trail.BED,field,dice)
	w.paving=1.
	for i in 12:initial.verge(traveller,dice)
	expect(traveller.excursion<0,"No side trip over paving")
	w.paving=.0
	for i in 12:initial.verge(traveller,dice)
	expect(traveller.excursion>=0,"Open grass to explore")
	var leg:=traveller.excursion
	var at_:=Vector3(1516.,1.64,.0)
	var time:=(leg-traveller.start+field.size())*traveller.period
	traveller.advance(time+traveller.period*.457,.0,.186,at_)
	var mid:=field[leg].lerp(field[(leg+1)%field.size()],.5)
	expect(mid.distance_to(traveller.transform.origin)>1.86,"Flies past edge of plot")
	traveller.advance(time+traveller.period*.982,.0,.186,at_)
	var head:=field[(leg+1)%field.size()]
	expect(traveller.transform.origin==head,"Returns to the next flower")
	traveller.advance(time+traveller.period*.982,.0,.186,head+Vector3.RIGHT*.229)
	expect(traveller.transform.origin.distance_to(head)>.17 and traveller.wings.b>.8,"Close approach flushes a resting butterfly")
	var palette:={}
	for j in 3:
		var key:=Vector2i(389+j,1)
		var first:=f.forage(key)
		var second:=f.forage(key)
		expect(first.stops==second.stops and is_equal_approx(first.start,second.start),"Stable stops after re-entry")
		palette[first.colour]=true
	expect(palette.size()==3,"Varied species in neighbouring beds")
	var off_start:=Time.get_ticks_usec()
	f.suppressed=true
	for i in 1200:tick(at,2)
	print("Suppressed, microseconds per update ",snappedf((Time.get_ticks_usec()-off_start)/1200.,.01))
	f.suppressed=false
	var changes:=0
	var peak:=0
	var total:=0
	var count:=0
	for i in 500:
		var edge:=(i%2)*.01-.005
		var point:=Vector3(1568.+edge,1.644,6.)
		var old:=f.cell
		var started:=Time.get_ticks_usec()
		tick(point,2)
		if old!=f.cell:changes+=1
		var usec:=Time.get_ticks_usec()-started
		if i>=2:
			peak=maxi(peak,usec)
			total+=usec
			count+=1
		expect(f.airborne.size()<=24,"No accumulation when moving back and forth")
		expect(f.butterflies.visible_instance_count>0,"Continuous flower visits across plot boundary")
	expect(changes<=1,"Head bob must not repeatedly rebuild the same neighbourhood")
	print("Across plot boundary, microseconds per update ",snappedf(float(total)/count,.01),", peak ",peak,", changes ",changes)

func motion()->void:
	var beats:=0
	var turns:=0
	var dice:=RandomNumberGenerator.new()
	dice.seed=2266
	var route:=PackedVector3Array([Vector3(2.,.57,1.),Vector3(1.,.51,2.),Vector3(.32,.68,.14),Vector3(-.2,.53,1.6)])
	var eye:=Vector3(7.,1.64,.0)
	for habitat in [Trail.BED,Trail.GRASS,Trail.WATER]:
		var trail:=Trail.new(habitat,route,dice)
		var max_step:=.0
		var high:=.0
		var rest:=0
		var moving:=0
		var peak_change:=.0
		var last:=-1.
		for i in 1501:
			var before:=trail.transform
			trail.advance(i/60.,1./60.,.32,eye)
			var p:=trail.transform.origin
			expect(p.is_finite() and p.y>.31,"Above ground")
			expect(absf(trail.transform.basis.determinant()-1.)<.003,"Rigid transform")
			if i:
				max_step=maxf(max_step,p.distance_to(before.origin))
				var angle:=trail.transform.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())
				peak_change=maxf(peak_change,angle)
				if angle>.001:turns+=1
			high=maxf(high,p.y)
			if trail.wings.r<last:beats+=1
			last=trail.wings.r
			if trail.resting:
				rest+=1
				if habitat==Trail.BED:expect(p in route,"Feet on flower")
			else:moving+=1
		print("Circuit ",habitat," speed ",snappedf(60.*max_step,.01)," m/s, peak ",snappedf(high,.01)," m, stationary ",rest,"/1501, angle step ",snappedf(peak_change,.001))
		expect(max_step<.162 and peak_change<.236,"Smooth motion and banking")
		expect(moving>330 and rest>22,"Glides and rest")
		if habitat==Trail.BED:expect(high>1.43,"Climbs to eye level")
		if habitat==Trail.WATER:expect(rest>695,"Skimmer hovers")
	expect(beats>460 and turns>1650,"Wings and yaw")

func run()->void:
	w.d={"water":[{"poly":[[1581.,-17.],[1581.,21.],[1596.,21.],[1596.,-17.]],"y":.0}]}
	var trunks:={}
	for z in range(-2,6):
		for x in range(387,396):
			var key:=Vector2i(x,z)
			trunks[key]=[Vector3(x*4.+2.,z*4.+1.,.31)]
			var heads:=[]
			for j in 17:heads.append(Vector3(x*4.+.39+.74*(j%5),.635+.071*sin(float(j)),z*4.+.48+.774*(j/5)))
			f.beds[key]=heads
	root.add_child(holder)
	f.build(holder,w,null,trunks)
	expect(holder.get_child_count()==3,"Three shared batches")
	expect(f.shore.size()>3,"Sampled shoreline")
	weather()
	performance()
	piers()
	plots()
	motion()
	w.free()
	holder.queue_free()
	await process_frame
	print("Garden visits ",checks," checks, ",failed," errors")
	quit(1 if failed>0 else 0)
