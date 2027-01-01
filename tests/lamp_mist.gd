extends SceneTree
## --headless --script res://tests/lamp_mist.gd [-- map]
## Check a dense interchange and a boulevard using the real lamp builder.
## 'map' adds the street rows in the two city data files without a city build.
const Mist=preload("res://game/nature/lamp_mist.gd")
class Flat extends World:
	func ground(_x:float,_z:float)->float:return .0

var stage:=Node3D.new()
var city:=Town.new()
var ground:=Flat.new()
var lamps:Mist
var checks:=0
var failures:=0
var pairs:=0
var max_delta:=.0
var worst:=""
var max_time:=.0
var total_time:=.0
var steps:=0
var previous:={}
var changes:=0

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<12:push_error(what)
	failures+=1

static func paint(name_:String)->Material:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(name_)
	mat.roughness=.782
	return mat

func fixtures(map:=false)->void:
	root.add_child(stage)
	stage.add_child(ground)
	stage.add_child(city)
	city.world=ground
	city.mats.paint=paint("454e55")
	city.mats.stone=paint("858585")
	city.light_materials()
	var rows:=[]
	if map:
		for file in ["world","city"]:
			var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file+".json"))
			rows.append_array(data.lamps)
			if file=="world":rows.append_array(data.park.pond.lamps)
	else:
		for i in range(-4,15):
			rows.append([5.13,-float(i)*29.,.0,1])
			rows.append([-5.13,-float(i)*29.-13.5,PI,1])
		# Twin globes alongside a busier plaza, and two individually
		# authored fixtures. Only the LED has a custom tone.
		for i in 23:
			var z:=-20.-i*9.3
			for side:float in [-1.,1.]:
				rows.append([31.+side*3.614,z,.0,0])
		var led:=Vector3(32.16,4.14,-18.45)
		city.small_lamp(led,1.486)
		city.lamp_tones[led]=Color("e9f8ff")
		city.small_lamp(Vector3(38.,2.34,-15.86),.258)
	for row in rows:
		if not row[3]:pairs+=1
	city.d={"lamps":rows}
	var beam:=SpotLight3D.new()
	beam.position=Vector3(54.,7.,-104.)
	beam.hide()
	city.add_child(beam)
	city.floodlights.append(beam)
	city.lamps()
	lamps=city.lamp_halos

func sample(eye:Vector3,night:float,dt:float)->void:
	var start:=Time.get_ticks_usec()
	lamps.step(eye,night,dt)
	var elapsed:=(Time.get_ticks_usec()-start)*.001
	max_time=maxf(max_time,elapsed)
	total_time+=elapsed
	steps+=1
	var state:={}
	var visible:=0
	for i in city.lights.size():
		var lamp:=city.lights[i]
		if not lamp.visible:continue
		visible+=1
		var id:=lamps._slots[i]
		verify(id>=0 and not state.has(id),"Missing or duplicate near light")
		verify(lamp.position==city.lamp_pos[id],"Near light did not stay on its mast")
		verify(lamp.light_color==lamps._tone[id],"Tint changed on a slot swap")
		var factor:float=lamp.light_energy/(6.5*lamps._power[id])
		state[id]=factor
		var score:=eye.distance_to(lamp.position)*lamps._priority[id]
		var far:=smoothstep(lamps._radius*.421,lamps._radius,score)
		var total:=night*smoothstep(.0,.072,night)
		verify(absf(factor+total*far-total)<.0008,"Brightness doubled in overlap")
	verify(visible<=16,"Exceeded the 16-light budget")
	if night==.0:
		verify(visible==0 and not lamps.visible and not city.floodlights[0].visible,"Switch in daylight")
	if dt>.0 and night==1. and not previous.is_empty():
		for id:int in previous:
			if not state.has(id):changes+=1
			var diff:=absf(previous[id]-float(state.get(id,.0)))
			if diff>max_delta:worst="lost %d near %s %.4f -> %.4f"%[id,eye,previous[id],state.get(id,.0)]
			max_delta=maxf(max_delta,diff)
		for id:int in state:
			if not previous.has(id) and state[id]>max_delta:
				worst="gained %d near %s %.4f"%[id,eye,state[id]]
				max_delta=state[id]
	previous=state

func run()->void:
	var map:="map" in OS.get_cmdline_user_args()
	fixtures(map)
	verify(city.lights.size()==16,"Unexpected realtime lights")
	verify(lamps.multimesh.instance_count==city.lamp_pos.size()+pairs,"Lost a distant globe")
	verify(lamps.multimesh.mesh.surface_get_material(0)!=null,"Missing lens material")
	for shader in [Mist.LENS,Mist.SPILL]:shader.get_shader_uniform_list()
	for hz:float in [30.,60.,120.]:
		var dt:=1./hz
		for x:float in [1.71,31.]:
			var p:=Vector3(x,1.3,69.)
			sample(p,1.,.0)
			for i in roundi(hz*12.):
				p.z-=32.*dt
				sample(p,1.,dt)
	if not map:
		verify(max_delta<.176,"Unexpected brightness step at 115 km/h "+worst)
		verify(changes>20,"Did not exercise enough lamp changes")
		sample(Vector3(31.,1.4,-121.),1.,.0)
		verify(lamps._radius<Mist.LOCAL*.81,"Failed to adapt to a dense square")
		verify(lamps._spill.multimesh.visible_instance_count>city.lights.size(),"No distant light pools")
		var lens:=lamps._source[2]
		verify(lens.distance_to(Vector3(3.48,6.7,116.))<.002,"Mismatched road lamp "+str(lens))
	else:
		for i in range(0,city.lamp_pos.size(),101):sample(city.lamp_pos[i],1.,.0)
	sample(Vector3(.0,1.43,-47.),1.,.0)
	for j in 121:sample(Vector3(.0,1.43,-47.),1.-j/120.,1./60.)
	for j in 234:sample(Vector3(.0,1.3,-1.34*j),.0,1./60.)
	sample(Vector3(34.,1.6,-168.),1.,.0)
	sample(Vector3(4981.,15.,-1526.),1.,.0)
	sample(Vector3(61.,1.65,-116.),.0,.0)
	print("Lamp checks %d, failed %d, sources %d, lenses %d, rank swaps %d, maximum step %.4f, CPU mean %.3f ms max %.3f ms"%[
		checks,failures,city.lamp_pos.size(),lamps.multimesh.instance_count,changes,max_delta,total_time/steps,max_time])
	stage.free()
	quit(1 if failures>0 else 0)
