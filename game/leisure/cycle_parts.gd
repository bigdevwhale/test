extends "res://game/leisure/props.gd"
## All finishes in one opaque surface per moving assembly. Preserve the regular
## roughness and metal data in UV. The unused colour alpha selects a pattern
## and, where needed, the linkage controlling a component.
enum {
	PLAIN, ENAMEL, POST, STEM, GRIP, RUBBER, SIDEWALL, REFLECTOR, SADDLE,
	LENS, COMPASS, BELL, LEVER, STRIKER, PALM, INDEX, THUMB, GUARD, CUFF,
	JACKET, TROUSER, CABLE, ROTOR, CHAIN, PEDAL, BEADING, RIM, SLEEVE_EDGE
}
var kind:=PLAIN

func _init()->void:
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://game/sh/cycle.gdshader")
	super(finish)

func append(a:Vector3,b:Vector3,col:Color,finish:Vector2)->void:
	col.a=float(kind)/255.
	super.append(a,b,col,finish)

## A polished lip and a recessed hexagonal socket on a round fastener.
func allen(at:Vector3,axis:Vector3,r:float,gold:=false)->void:
	var metal:=Color("d9b678") if gold else Color("b7c3c4")
	band(at,axis,r,.39*r,metal,.78,.26,16)
	loop(at+axis*.184*r,axis,r*.883,r*.105,metal,.77,.247,16,5)
	band(at+axis*r*.209,axis,r*.537,r*.044,Color("1c2528"),.23,.57,6)

## Tangents stay continuous through a bent bar or a long stem. The repeated
## end point supplies the end tangent without flattening the first bend.
static func through(controls:Array,steps:int)->Array[Vector3]:
	var points:Array[Vector3]=[]
	for i in controls.size()-1:
		var a:Vector3=controls[i]
		var b:Vector3=controls[i+1]
		var p:Vector3=controls[i-1] if i>0 else 2.*a-b
		var q:Vector3=controls[i+2] if i+2<controls.size() else 2.*b-a
		for j in steps:
			points.append(a.cubic_interpolate(b,p,q,float(j)/steps))
	points.append(controls.back())
	return points

## Form a smooth patch from neighbouring rows of grid points. Columns may
## close on themselves. The row ordering is the same as in Parts.curve.
func grid(points:PackedVector3Array,cols:int,col:Color,m:float,rough:float,closed:=false)->void:
	var origin:=p.size()
	var rows:=int(points.size()/cols)
	for j in rows:
		var row:=j*cols
		for i in cols:
			var prev:=posmod(i-1,cols) if closed else maxi(0,i-1)
			var next:=posmod(i+1,cols) if closed else mini(cols-1,i+1)
			var direction:=points[mini(rows-1,j+1)*cols+i]-points[maxi(0,j-1)*cols+i]
			var across:=points[row+next]-points[row+prev]
			var normal:=direction.cross(across).normalized()
			append(points[row+i],normal,col,Vector2(rough,m))
			if j==0 or i==next:continue
			var h:=origin+row+i
			var l:=origin+row+next
			face(h-cols,h,l,l-cols)
