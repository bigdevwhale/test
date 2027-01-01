extends RefCounted
## Plastic deformation follows the vehicle across drivers and parking spaces.
## Five places along either side and three on either bumper retain separate
## marks. A single contact can involve many physics steps but has one serial.
const Crush = preload("res://game/leisure/car_crush.gd")
const Vehicles = preload("res://game/vehicles.gd")
const LIMIT := 1.60
const ZONES := 16

static func zone_for(marks:Dictionary,face:int,at:Vector2) -> int:
	var side := face<2
	var count := 5 if side else 3
	var start := face*5 if side else 10+(face-2)*3
	var location := at.y if side else -at.x
	var zone := start+clampi(floori((location+1.)*.5*count),0,count-1)
	# A second hit on the same spot can be a centimetre across the edge
	# of a bin. Grow the original crease instead of starting a new one.
	var nearest := .136 if side else .214
	for i in range(start,start+count):
		if not marks.has(i):continue
		var p:Vector2 = marks[i].scar_at
		var gap := absf(location-(p.y if side else -p.x))
		if gap<nearest:
			zone = i
			nearest = gap
	return zone

static func accumulate(state:Dictionary,hit:Dictionary,group:int) -> bool:
	if hit.kind in ["water","terrain"]:return false
	var scrape := smoothstep(.6,9.3,float(hit.slide))*(1.-.7*float(hit.strength))
	if hit.strength<=.09 and (hit.slide<=2.7 or scrape<=.2):return false
	var rub := smoothstep(1.71,11.91,float(hit.slide))*sqrt(scrape)
	var depth := Crush.severity(hit)
	var wear := maxf(.74*float(hit.strength),.87*rub)
	if depth<.01 and wear<.075:return false
	if state.is_empty():
		state.merge({"marks":{},"group":group,"revision":0,"glass":Vector4.ZERO,
			"lamps":Vector4.ZERO,"focus":Vector4.ZERO})
	var marks:Dictionary = state.marks
	var face := Crush.panel(hit)
	var at:Vector2 = hit.at
	var zone := zone_for(marks,face,at)
	var old:Dictionary = marks.get(zone,{})
	# As the panel collapses, less travel remains. A heavy first hit can
	# still be deepened by later ones without crossing the wheel hubs.
	depth = lerpf(depth,LIMIT,float(old.get("dent",.0))/LIMIT)
	wear = lerpf(wear,1.,float(old.get("wear",.0)))
	var scar:Vector2 = old.get("scar_at",at)
	var stamp:int = old.get("stamp",hash(Vector3i(group,zone,hit.serial)))
	var record := {"kind":hit.kind,"serial":hit.serial,"normal":hit.normal,"at":at,
		"strength":float(hit.strength),"slide":float(hit.slide),"side_contact":face<2,
		"zone":zone,"scar_at":scar,"stamp":stamp,"dent":depth,"wear":wear}
	if hit.has("other_paint"):record.other_paint = hit.other_paint
	elif old.has("other_paint"):record.other_paint = old.other_paint
	marks[zone] = record
	# Feedback still gets the real incoming impulse, closing speed and
	# position. Only the permanent surface uses the accumulated values.
	hit.merge(record,true)
	state.revision += 1
	var along := scar.y if face<2 else -scar.x
	var panes:Vector4 = state.glass
	var focus:Vector4 = state.focus
	var crack := smoothstep(.42,1.53,depth)
	if crack>panes[face]:
		if panes[face]==.0:focus[face] = along
		panes[face] = crack
	state.glass = panes
	state.focus = focus
	var lights:Vector4 = state.lamps
	var end := 0 if scar.y>=.0 else 2
	var load := smoothstep(.25,1.38,depth)
	if face<2:load *= smoothstep(.6,.95,absf(scar.y))
	for i in 2:
		var distance := absf(scar.x-(-.78 if i==0 else .78))
		lights[end+i] = maxf(lights[end+i],load*(1.-smoothstep(.19,1.42,distance)))
	state.lamps = lights
	return true

static func opposite(hit:Dictionary,colour:Color) -> Dictionary:
	return {"at":hit.other_at,"side_contact":hit.other_side,"other_paint":colour,"serial":hit.serial,"kind":"car",
		"normal":-hit.normal,"impulse":-hit.impulse,"delta":hit.other_delta,"mass":hit.other_mass,
		"strength":hit.strength,"loss":hit.loss,"closing":hit.closing,"slide":hit.slide}

# Give the shared mesh only a row number and the original paint. A
# private (player) mesh has already been deformed on the CPU, so mark
# it in green to skip a second deformation. Alpha drives lights and tyres.
static func draw(base:Color,state:Dictionary,private_body:=false) -> Color:
	if not state.has("row"):return base
	return Color(-1.-float(state.row)-.5*base.r,-1.-base.g if private_body else base.g,base.b,base.a)
