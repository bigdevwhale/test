extends RefCounted
## Absolute world Y of the visible support for feet, paws, wheels and props.
## Route planning continues to use the town's dry floor and clearance tests.
const Field=preload("res://game/residents/snow_contact_field.gd")
const Overlays=preload("res://game/residents/snow_contact_layers.gd")
var terrain:=Field.new()
var layers:=Overlays.new()
var town
var world
# A frame usually asks for the same spot from the walker, its props and
# the step solver. Record the planar gradient while the triangle is hot.
var supports:={}
var grades:={}

func build(walker)->void:
	world=walker.world
	town=walker.town
	terrain.setup(world)
	if terrain.enabled:layers.setup(town,terrain)

func begin(cam:Vector3,snow:float)->void:
	supports.clear()
	grades.clear()
	terrain.begin(cam,snow)

func height(q:Vector2,base:=INF)->float:
	if not q.is_finite():return base
	if not world:return base if is_finite(base) else .0
	var implicit:=not is_finite(base)
	if implicit and supports.has(q):return supports[q]
	var dry:float=world.ground(q.x,q.y)
	if implicit:base=dry+town.lift(q.x,q.y,dry+.258)
	if not terrain.enabled:return base
	var surface:=terrain.level(q)
	var y:=surface
	# A bridge or stair tread is a separate surface, not a local thickness
	# of displaced soil. Never add the snowbank below a deck to its height.
	if base>dry+.0001:y=maxf(base,y)
	y=layers.roadside(q,y)
	y=layers.paving(q,y,base)
	y=layers.pump_height(q,y)
	if implicit and supports.size()<768:
		supports[q]=y
		if terrain.cover>.0 and y==surface:grades[q]=terrain.grade
	return y

# Beyond the individual ankle solver, fit the ground line to the supporting
# pair. The shader receives rise per metre along the character's local Z.
func stance(q:Vector2,y:float,facing:Vector2,pace:float,size:float)->Vector2:
	if terrain.cover<=.0 or not terrain.enabled:return Vector2(y,.0)
	var slope:Vector2=grades.get(q,Vector2.ZERO)
	var edge:=(q-Field.ORG).min(Field.END-q)
	var seam:=absf(minf(edge.x,edge.y))<.54
	var far:=q.distance_squared_to(terrain.center)>2025.
	if far and not seam and slope.length_squared()<.0196:
		return Vector2(y,clampf(slope.dot(facing),-.14,.14))
	var moving:=clampf(pace,.0,1.)
	var offset:=.052*size
	var span:=(.075+.18*moving)*size
	var toe:=offset+span
	var heel:=offset-span
	var side:=facing.orthogonal()*(.105*size)
	var front:=height(q+facing*toe+side)
	var back:=height(q+facing*heel-side)
	# Suppress false pitch from transverse slope if the person stands
	# with the ankles abreast. Keep a little give in deep soft snow.
	var tilt:=lerpf(slope.dot(facing),(front-back)/maxf(.008,2.*span),smoothstep(.07,.96,moving))
	tilt=clampf(tilt,-.317,.317)
	var rise:=maxf(front-tilt*toe,back-tilt*heel)-y
	var lift:=clampf(rise-.019,.0,.129 if seam else .083)
	return Vector2(y+lift,tilt)

