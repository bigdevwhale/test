extends "res://tests/residents.gd"
## -- shots=snow_contact
## Exercise the same draw path in both renderers. RenderingServerDummy does
## not retain MultiMesh custom data, so intercept the final values passed
## to add() rather than querying them from an already uploaded GPU buffer.
const EXTRA:=[Vector2(405.,262.),Vector2(-845.,759.),Vector2(462.,860.),Vector2(-460.,678.)]

class Capture:
	extends "res://game/citizens.gd"
	var calls:=[]

	func copy(source)->void:
		root.free()
		for property in source.get_property_list():
			if int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE:
				set(property.name,source.get(property.name))

	func reset()->void:
		calls.clear()
		super.reset()

	func add(j:int,m:Transform3D,data:Color,who:int)->void:
		if j<shelters and j%5<3:calls.append([j,m,data,who])
		super.add(j,m,data,who)

class Sample:
	var pos:Vector3
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()

class Report:
	var feet:=0
	var supported:=PackedFloat32Array()
	var low:=INF
	var high:=-INF
	var sink:=0
	var offsets:=PackedFloat32Array()
	var details:=[]
	func add(q:Vector3,minimum:float,mean:float,kind:int,uid:int,pose:String,foot:int,j:int)->void:
		feet+=1
		offsets.append(mean)
		if minimum<low:
			low=minimum
			details=[q,kind,uid,pose,foot,j,mean]
		high=maxf(high,minimum)
		if mean<-.055:sink+=1
	func result(tag:String)->void:
		if feet<1:return
		offsets.sort()
		if supported.size()>0:
			supported.sort()
			var n:=supported.size()
			print("Standing leg ",tag," mm p01/p50/p99=",roundi(supported[n/100]*1000),"/",
				roundi(supported[n/2]*1000),"/",roundi(supported[n*99/100]*1000))
		print("Feet ",tag," n=",feet," mm min/p01/p50/p99=",roundi(low*1000),"/",
			roundi(offsets[feet/100]*1000),"/",roundi(offsets[feet/2]*1000),"/",
			roundi(offsets[feet*99/100]*1000)," deep=",sink," worst ",details)

var capture:=Capture.new()
var cache:={}
var stats:={}
var seen:={}
var footprints:=0
var tests_at:=0
var actors:=0
var near_count:=0
var pets:=0
var pigeons:=0
var kernels:=0
var planted:=0
var animal_drift:=.0
var cold:=0
var high:=.0

func setup_points(set_index:int)->Array:
	if cache.has(set_index):return cache[set_index]
	var a:=capture.sets[set_index].mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var joints:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
	var loads:PackedByteArray=a[Mesh.ARRAY_CUSTOM1]
	var cells:=[{},{}]
	# Record the lowest real skinned sample in each sole cell, including
	# both heels, the toes and both sides of the forefoot.
	var tight:bool=OS.has_environment("LN_SNOW_VERTICES")
	for i in positions.size():
		var vertex:=positions[i]
		if vertex.y>.051:continue
		var first:=joints[i*4]
		var leg:=0 if first in [10,11,12] else 1 if first in [18,19,20] else -1
		if leg<0:continue
		var key:=Vector2i(i,0) if tight else Vector2i(floori(vertex.x/.042),floori(vertex.z/.058))
		var prev:Sample=cells[leg].get(key)
		if prev and prev.pos.y<vertex.y:continue
		var v:=Sample.new()
		v.pos=vertex
		for k in 4:
			var size:=loads[i*4+k]
			if size>0:
				v.bones.append(joints[i*4+k])
				v.weights.append(size/255.)
		cells[leg][key]=v
	var values:=[cells[0].values(),cells[1].values()]
	test(not values[0].is_empty() and not values[1].is_empty(),"Two shoe surfaces "+str(set_index))
	cache[set_index]=values
	return values

static func sample_matrix(image:Image,index:int,at:float)->Transform3D:
	var i:=floori(at)
	var d:=at-i
	var a:=image.get_pixel(index,i)
	var b:=image.get_pixel(index+1,i)
	var c:=image.get_pixel(index+2,i)
	if d>.000001:
		a=a.lerp(image.get_pixel(index,i+1),d)
		b=b.lerp(image.get_pixel(index+1,i+1),d)
		c=c.lerp(image.get_pixel(index+2,i+1),d)
	return Transform3D(Basis(Vector3(a.r,b.r,c.r),Vector3(a.g,b.g,c.g),Vector3(a.b,b.b,c.b)),Vector3(a.a,b.a,c.a))

static func interpolate(a:Transform3D,b:Transform3D,t:float)->Transform3D:
	return Transform3D(Basis(a.basis.x.lerp(b.basis.x,t),a.basis.y.lerp(b.basis.y,t),
		a.basis.z.lerp(b.basis.z,t)),a.origin.lerp(b.origin,t))

func check_actor(set_index:int,m:Transform3D,data:Color,id:int)->void:
	var model:=capture.motion
	var person:=floori(set_index/5.)
	var layer:=floori(float(person)/capture.variants)
	var kind:=person%capture.variants
	var lod:=set_index%5
	var slot:=floori(data.r)
	var state:=model.states.get_pixel(0,slot) if slot else Color(.0,.0,-1.,.0)
	var stairs:=(int(state.a)&8)!=0
	var step_data:=model.states.get_pixel(46,slot) if stairs else Color.BLACK
	var shift:=step_data.r
	if stairs and step_data.a<-.5:data.a=.0
	var phase:=fposmod(data.r,1.)
	var pace:=data.b
	var seated:=data.g>=4096.
	var amount:=state.g
	var tag:="idle" if pace<.02 else "run" if amount>.563 else "walk"
	var actor=instance_from_id(id)
	var role:String=actor.role if actor and "role" in actor else "unknown"
	var uid:int=actor.uid if actor and "uid" in actor else 0
	if role in ["bike","skate"] or state.b< -1.5:tag="wheel" if state.b>=-3.5 or state.b< -4.5 else "ball"
	if seated or state.b>=.0:tag="seat"
	if role=="passenger":tag="bus"
	var block:=model.walk_samples+model.stand_samples+model.sit_samples+4
	var first:=person*block
	var walk:=first+phase*model.walk_samples
	var own:=fposmod((kind*16+int(data.g)%16)*.618034+.17,1.)
	var idle:=state.r if slot else fposmod(model.clock*(.13+.05*own)+own,1.)
	var rest:=first+model.walk_samples+1.+(model.stand_samples+1.+idle*model.sit_samples if seated else idle*model.stand_samples)
	var other:=person*model.span+phase*model.run_samples
	var foot_down:=.0
	if state.b>=.0:
		pace=0.
		amount=1.-smoothstep(.78,1.,state.b)
		other=person*model.span+model.run_samples+1.+state.b*model.lower_samples
	elif state.b< -4.5:
		other=-state.b-5.
		amount=1.
	elif state.b< -3.5:
		other=person*model.span+model.span-model.kick_samples-1.+phase*model.kick_samples
		amount=1.
	elif state.b< -1.5:
		foot_down=-state.b-2.
		other=person*model.span+model.run_samples+model.lower_samples+2.+phase*model.bike_samples
		amount=1.
	var pose:={}
	var points:=setup_points(set_index)
	var near:=m.origin.distance_squared_to(w.cam.global_position)<484.
	var measure:=tag+("_near" if near else "_far")
	if not stats.has(measure):stats[measure]=Report.new()
	var registry:Report=stats[measure]
	actors+=1
	if near:near_count+=1
	seen[uid]=true
	if layer==2:cold+=1
	if stairs and step_data.a<-.5:planted+=1
	var lower:=INF
	for foot in 2:
		var low:=INF
		var deepest:=Vector3.ZERO
		var sum:=.0
		var total:=0
		for v:Sample in points[foot]:
			var pos:=Vector3.ZERO
			for i in v.bones.size():
				var bone:=v.bones[i]
				if not pose.has(bone):
					var matrix:=Transform3D.IDENTITY
					if stairs and (bone in [9,10,11,12,17,18,19,20]):
						matrix=sample_matrix(model.states,22+3*(bone-(9 if bone<13 else 13)),slot)
					else:
						if amount<.99999:
							matrix=interpolate(sample_matrix(model.source,3*bone,rest),sample_matrix(model.source,3*bone,walk),pace)
						if amount>.00001:
							matrix=interpolate(matrix,sample_matrix(model.atlas,3*bone,other),amount)
							if foot_down>.0 and foot==0:
								var plant:=person*model.span+model.run_samples+model.lower_samples+model.bike_samples+3
								matrix=interpolate(matrix,sample_matrix(model.atlas,3*bone,plant),foot_down)
					pose[bone]=matrix
				pos+=(pose[bone]*v.pos)*v.weights[i]
			pos.y+=shift+data.a*pos.z*(1.-smoothstep(.05,.75,v.pos.y))
			var at:=m*pos
			var base:float=p.visible_ground(Vector2(at.x,at.z))
			var gap:=at.y-base
			if gap<low:
				low=gap
				deepest=at
			sum+=gap
			total+=1
			footprints+=1
		if total==0:continue
		lower=minf(lower,low)
		registry.add(m.origin,low,sum/total,kind,uid,role,foot,lod)
		if sum/total<-.055 or (near and low<-.05):
			var qs:=Vector2(deepest.x,deepest.z)
			var sc=p.snow_contact
			print("Snow low ",uid," ",kind," ",role," ",m.origin," ",foot," mm ",roundi(sum*1000./total)," lowest ",deepest," gap ",roundi(low*1000.)," base ",p.height(qs)," support ",p.visible_ground(qs)," terrain ",sc.terrain.level(qs)," roadside ",sc.layers.roadside(qs,-100.)," paving ",sc.layers.paving(qs,-100.,p.height(qs))," distance ",m.origin.distance_to(w.cam.global_position))
		test(is_finite(low) and absf(low)<7.,"Finite boot distance")
	if lower<INF:registry.supported.append(lower)
	if tag in ["walk","idle","run"]:
		var ground:float=p.visible_ground(Vector2(m.origin.x,m.origin.z))
		var drift:=absf(m.origin.y-ground-.006)
		high=maxf(high,drift)
		test(drift<.48,"Body below rendered support")

func check_animals()->void:
	var Ball=preload("res://game/residents/fetch_ball.gd")
	for group in [p.pets.dogs,p.pets.cats]:
		for a in group.values():
			var base:float=p.visible_ground(a.pos)
			var delta:=absf(a.model.body.position.y-base-.004)
			animal_drift=maxf(animal_drift,delta)
			test(delta<.001,"Winter paws")
			test(absf(Ball.at_ground(p,a.pos).y-base-Ball.RADIUS)<.001,"Winter ball")
			pets+=1
	for group in p.feeding.birds.groups:
		if not group.visible:continue
		for a in group.birds:
			var floor_y:float=p.visible_ground(a.xz)
			test(absf(a.floor_y-floor_y)<.001,"Winter pigeon")
			pigeons+=1
	for grain in p.feeding.seeds:
		var q:=Vector2(grain.to.x,grain.to.z)
		test(absf(grain.to.y-p.visible_ground(q)-.012)<.001,"Winter grain")
		kernels+=1

func survey_snow(q:Vector2,index:int)->void:
	snap(q)
	# Capture current visual pages instead of those at the previous stop.
	g.world.snowpack.around(q,1.,2)
	g.world.contacts.around(q,g.flora.trunks)
	step(6)
	var clock:=Time.get_ticks_usec()
	for frame in 4:
		step(4,.05)
		for call in capture.calls:check_actor(call[0],call[1],call[2],call[3])
		check_animals()
		tests_at+=1
	print("Winter place ",q," actors ",capture.calls.size()," checked in ",(Time.get_ticks_usec()-clock)*.001,"ms")
	if not visible:return
	var target
	var best:=INF
	for a in p.visible_people:
		if a.off or a.seat or a.role in ["bike","skate"]:continue
		var score:float=a.xz.distance_squared_to(q)
		if a.role not in ["walk","leash","couple","child","keeper","feed","run","family"]:score+=110.
		if score>=best:continue
		target=a
		best=score
	if not target:return
	print("Winter portrait ",index," actor ",target.uid," model ",target.kind," ",target.role)
	hud.root.hide()
	var side:Vector2=target.facing.orthogonal()
	var at:=Vector3(target.xz.x,p.visible_ground(target.xz)+.403,target.xz.y)
	var away:Vector2=(side+target.facing*.687).normalized()*2.74
	w.cam.global_position=at+Vector3(away.x,.337,away.y)
	w.cam.look_at(at)
	w.cam.fov=31.
	await show("soles_"+str(index))
	w.cam.fov=w.fov

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	g.staging=true
	p.level=2
	screen_prefix="res://build/snow_contact/"
	DirAccess.make_dir_recursive_absolute(screen_prefix)
	sky(13.45,3,1)
	var original=p.models
	capture.copy(original)
	p.models=capture
	test(p.snow_contact.terrain.enabled,"Winter archive")
	print("Winter contact start ",p.snow_contact.layers.cuts.size()," pavement cells")
	var number:=0
	for q in SITES+EXTRA:
		await survey_snow(q,number)
		number+=1
	for key in stats:stats[key].result(key)
	test(near_count>0 and actors==cold and footprints>500 and stats.has("idle_near") and stats.has("walk_near"),"Shoes across real winter roles")
	print("Winter contacts ",planted," foot solver frames, ",pets," pets, ",pigeons," birds, ",kernels," grains. Largest paw error ",animal_drift)
	frame_times.sort()
	print("Winter CPU tick ms p50/p95=",frame_times[frame_times.size()/2],"/",frame_times[frame_times.size()*95/100])
	print("Winter frames ",tests_at," actors ",actors," near ",near_count," cold ",cold," unique ",seen.size()," feet ",actors*2,
		" sole points ",footprints," pets ",pets," largest body drift ",high," failures ",problems)
	p.models=original
	capture=null
	# The last step may have queued sounds or terrain uploads.
	await g.get_tree().process_frame
	g.staging=false
	return int(problems>0)

