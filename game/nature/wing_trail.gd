extends RefCounted
## A small foraging circuit in world coordinates. Phases depend on the plot,
## not the camera. Each plant is visited in turn, including across cell changes.
enum { BED, GRASS, WATER }
var home:Vector3
var stops:PackedVector3Array
var habitat:int
var colour:float
var span:float
var offset:float
var rate:float
var period:float
var start:float
var yaw:=INF
var transform:=Transform3D.IDENTITY
var wings:=Color.BLACK
var resting:=false
var visible:=.0
var chosen:=false
var excursion:=-1
var detour:=.0
var onset:=.0

func _init(type:int,points:PackedVector3Array,dice:RandomNumberGenerator)->void:
	stops=points
	habitat=type
	for v in stops:home+=v
	home/=float(stops.size())
	colour=float(dice.randi_range(0,2))*.5
	if type==WATER:colour=1. if dice.randf()<.24 else .0
	span=dice.randf_range(.873,1.128)
	offset=dice.randf_range(.0,TAU)
	rate=dice.randf_range(18.14,22.72) if type==WATER else dice.randf_range(5.48,7.77)
	period=dice.randf_range(1.82,2.24) if type==WATER else dice.randf_range(2.94,3.98)
	start=dice.randf_range(0.,stops.size())
	onset=dice.randf_range(.04,.44)

# Resolve one leg at a time. A butterfly climbs out of the planting, glides
# across the top of the arc, then brakes and folds. A skimmer spends most
# of this same time hovering and makes up the distance in one short dart.
func advance(t:float,dt:float,wind:float,eye:Vector3)->void:
	var water:=habitat==WATER
	var path:=start+t/period
	var index:=floori(path)%stops.size()
	var here:=stops[index]
	var there:=stops[(index+1)%stops.size()]
	var delta:=there-here
	var chord:=Vector3(delta.x,0.,delta.z)
	var along:=chord.normalized()
	var across:=Vector3(-along.z,0.,along.x)
	var key:=offset+index*2.347
	var span_t:=.393+.092*cos(key) if water else .707+.133*cos(key)
	if habitat==GRASS:span_t=.936+.037*cos(key)
	elif index==excursion:span_t=.914
	var phase:=(path-floorf(path))/span_t
	var u:=minf(phase,1.)
	var s:=u*u*(3.-2.*u)
	var arc:=sin(PI*s)
	var speed:=6.*u*(1.-u)/(period*span_t)
	var rise:=PI*cos(PI*s)*speed
	var p:=here.lerp(there,s)
	var drift:=t*.837+offset
	var slope:=0.
	var lean:=0.
	var heading:=along
	var beat:=fposmod(offset+t*rate+.124*sin(2.17*t+offset),1.)
	resting=phase>=1.
	if water:
		var step_side:=.123*sin(key)
		p+=across*(step_side*arc)
		p.y+=.105*arc
		p+=Vector3(.059*sin(3.13*drift),.048*sin(4.187*drift),.081*cos(2.78*drift))
		heading+=across*(PI*step_side*cos(PI*s)+.168*cos(1.663*drift))
		var dart:=sin(PI*u)
		slope=-.163*dart+.033*sin(drift*2.3)
		lean=-.192*dart*cos(s*PI)+.086*sin(drift*4.1)
		wings=Color(beat,colour,dart,dart)
	else:
		var move:=smoothstep(.0,.181,u)*(1.-smoothstep(.78,1.,u))
		if habitat==GRASS:move=.66+.34*move
		var glide:=smoothstep(.324,.87,sin(3.76*t+offset))*arc
		var flutter:=move*(.817+.174*cos(t*4.19+offset))*(1.-.813*glide)
		var fold:=(1.-move)*(.319+.649*(.5+.5*cos(t*3.71+offset)))
		wings=Color(beat,colour,flutter,fold)
		var lift:=.961+.389*sin(key*1.72)
		if habitat==GRASS:lift*=.684
		var sweep:=s*6.82+key
		var bend:=.457*sin(key+.779)+.217*sin(sweep)
		if index==excursion:
			bend+=detour
			lift=maxf(lift,1.02)
		var bank:=arc*bend
		var bank_v:=rise*bend+arc*.217*6.82*speed*cos(sweep)
		var bump:=t*7.31+offset
		var bob:=.069*sin(bump)+.014*flutter*sin(TAU*beat+1.)
		# The wind carries the crest, but the take-off and landing positions
		# stay fixed to the two flower heads, including on a sloping bed.
		p+=across*bank+Vector3(.614,0.,.302)*(wind*arc*(.537+.382*sin(drift)))
		p.y+=arc*(lift+bob)
		if habitat==GRASS:p.y+=.116*sin(3.731*drift)
		elif resting:p=there
		heading=along*maxf(.447,chord.length()*speed)+across*bank_v
		var climb:=rise*lift+delta.y*speed
		slope=.126+.231*clampf(climb,-1.,1.)+.052*move*cos(bump)
		lean=move*(.337*clampf(bank_v,-1.,1.)+.211*sin(4.786*t+offset))
		# A sudden close approach flushes a resting insect away from the face.
		var gap:=p-eye
		var alarm:=1.-smoothstep(.239,.742,gap.length())
		if alarm>.0:
			var push:=Vector3(gap.x,.211,gap.z).normalized()
			p+=push*(alarm*.372)
			heading=heading.lerp(push,alarm*.73)
			wings.b=lerpf(wings.b,.9,alarm)
			wings.a*=1.-alarm
			slope+=.196*alarm
	# Pivot towards the following leg before takeoff.
	if phase>.94:
		var next:=stops[(index+2)%stops.size()]-there
		next.y=0.
		var a:=atan2(heading.x,heading.z)
		var b:=atan2(next.x,next.z)
		var look:=lerp_angle(a,b,smoothstep(.94,1./span_t,phase))
		heading=Vector3(sin(look),0.,cos(look))
	var aim:=atan2(-heading.x,-heading.z)
	if is_inf(yaw) or dt<=.0:yaw=aim
	else:yaw=rotate_toward(yaw,aim,minf((7.7 if water else 5.94)*dt,absf(angle_difference(yaw,aim))*(1.-exp(-dt*11.))))
	var attitude:=Basis.from_euler(Vector3(slope,yaw,lean))
	transform=Transform3D(attitude,p)
