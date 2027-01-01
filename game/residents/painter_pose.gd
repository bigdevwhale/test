extends RefCounted
## Working in the plane of the canvas keeps the visible tip, the transferred
## paint and the painter's gaze on one path. All dimensions below are metres
## for a figure of height 1.748. The whole arrangement scales with its owner.
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const CENTRE:=Vector3(-.263,1.346,.558)
const WIDTH:=.528
const HEIGHT:=.352
const FEET:=[Vector3(-.536,.0,.386),Vector3(.023,.0,.492),Vector3(-.337,.0,.951)]
const HANDLE:=.137
const DAUBS:=[Vector3(-.063,.017,.041),Vector3(-.023,.017,.055),Vector3(.019,.017,.061),
	Vector3(.058,.017,.049),Vector3(.083,.017,.018),Vector3(.079,.017,-.021),Vector3(.044,.017,-.046)]
# Areas are visited as clusters of three strokes, from the sky to the foreground.
const PATCHES:=[1,0,4,5,2,3,7,6,9,10,8,12,11,15,14,13]
# Main colour of each patch in the order it is painted. The painter picks
# the next pigment while still looking between the view and the palette.
# Ivory, ochre, vermilion, carmine, ultramarine, turquoise and olive.
const PIGMENT:=[
	[5,0,4,1,5,6,4,1,6,1,6,1,6,3,1,2], # wheel and sunlit path
	[5,0,5,4,5,0,5,0,6,5,6,4,5,6,5,4], # reflections
	[0,5,4,1,0,5,6,1,2,6,4,1,4,1,3,1], # derrick and plinth
	[0,6,4,6,0,5,6,4,6,4,6,3,6,4,0,1], # shade under the pavilion
	[5,0,5,0,5,0,4,5,0,1,4,6,4,6,0,1], # dome
	[4,3,0,1,4,3,1,0,3,0,4,3,4,3,6,1], # evening light
	[5,4,0,3,5,4,0,3,0,4,6,3,6,1,2,1]] # station roof
# Millimetres from the knuckle to the narrow gap between thumb and index.
const PINCH:=[Vector3(27,4,19),Vector3(33,10,19),Vector3(37,13,19),Vector3(41,10,19),
	Vector3(29,10,19),Vector3(39,10,19),Vector3(45,10,19)]
# Thumb, index and middle pad offsets in the shaft's frame. The seven
# actors have different palm widths. Keep the two pads on opposite sides
# of the handle and let the middle finger support it near the heel.
const PADS:=[
	[Vector3(14,22,-8),Vector3(1,6,-8),Vector3(-4,10,1)],
	[Vector3(15,24,-11),Vector3(9,7,-11),Vector3(5,12,-2)],
	[Vector3(18,25,-13),Vector3(13,9,-13),Vector3(8,14,-3)],
	[Vector3(19,22,-8),Vector3(15,7,-11),Vector3(9,11,1)],
	[Vector3(13,27,-10),Vector3(5,10,-10),Vector3(-1,14,-2)],
	[Vector3(18,22,-10),Vector3(15,6,-11),Vector3(10,11,-2)],
	[Vector3(19,17,-5),Vector3(24,3,-7),Vector3(20,10,2)]]
const STROKES:=48
var panel:=Transform3D(Basis(U,-.181)*Basis(R,.122),CENTRE)
var palette:=Transform3D.IDENTITY
var palette_hand:=Vector3.ZERO
var tip:=Vector3.ZERO
var resting:=Vector3.ZERO
var axis:=B
var index:=0
var height:=1.
var sweep:=.0
var interruption:=.0
var elapsed:=.0
var span:=.0
var clock:=.0
var attention:=.0
var inspect:=.0
var wet:=false
var dip:=.0
var pressure:=.0
var progress:=.0
var patch:=0
var mark:=Vector2.ZERO
var loaded:=0
var pitch_view:=.0
var foot_y:=PackedFloat32Array([0.,0.,0.])
var look_yaw:=.0
var look_pitch:=.0
var stroke:=.0

func _init(site:int,h:float,view:float)->void:
	index=site
	height=h/1.748
	span=5.96+fposmod(index*.373,1.)*1.157
	elapsed=span*(1.16+fposmod(site*1.37,4.33))
	pitch_view=view
	clock=elapsed

func advance(a,dt:float)->void:
	var focus:bool=a.greet_left>.0 or a.held_for>.0 or a.speak_for>.0 or a.heard>.0
	interruption=move_toward(interruption,1. if focus else .0,dt*(3.28 if focus else 2.26))
	attention=smoothstep(.0,1.,interruption)
	# Withdraw, then stop entirely. A question never draws a line through the
	# painting. The interrupted stroke resumes at the same bristle position.
	clock+=dt
	if not focus and attention<.001:elapsed+=dt
	if elapsed>3600.:elapsed=16.*span+fposmod(elapsed,16.*span)

static func path(tile:int,pass_index:int,u:float)->Vector2:
	var cell:float=float(PATCHES[tile])
	var side:=1.-u if (tile+pass_index)%2 else u
	var wobble:=.112*sin(u*TAU+tile*1.572)+.062*sin(u*13.+tile)
	return Vector2((fposmod(cell,4.)+lerpf(.074,.924,side))*.25,
		(floorf(cell*.25)+(pass_index+.5+wobble)/3.)*.25)

func point(uv:Vector2)->Vector3:
	return panel*Vector3((.5-uv.x)*WIDTH,(.5-uv.y)*HEIGHT,-.0017)

func motion(style:Dictionary,body_yaw:float)->void:
	var body:=Basis(U,-body_yaw)
	var cycle:=elapsed/span
	var i:=floori(cycle)
	var u:=fposmod(cycle,1.)
	var angle:=float(index)*.927+clock*1.37
	patch=i%16
	var paint:int=PIGMENT[index][(patch+1)%16]
	# The hand reaches for the next colour. Bristles retain the previous
	# colour right up to the moment they touch the palette.
	loaded=paint if u>=.819 else PIGMENT[index][patch]
	var detail:=i>=16
	# Three slightly uneven strokes with a lifted tip on the return. After
	# finishing, revisit individual accents without blanking the canvas.
	sweep=clampf((u-.078)/.459,.0,1.)*3.
	var k:=mini(2,floori(sweep))
	var time:=sweep-k
	var x:=smoothstep(.0,.866,time)
	mark=path(patch,k,x)
	if detail:mark=mark.lerp(path(patch,k,.54),.68)
	var lift:=.0
	if time>.866 and k<2:
		var join:=smoothstep(.866,1.,time)
		lift=sin(join*PI)
		var to:=path(patch,k+1,.0)
		if detail:to=to.lerp(path(patch,k+1,.54),.68)
		mark=mark.lerp(to,join)
	stroke=float(3*patch+k)+x
	progress=48. if detail else stroke
	var begin:=smoothstep(.008,.078,u)
	var leave:=smoothstep(.537,.626,u)
	pressure=begin*(1.-leave)*(1.-lift)*(1.-attention)
	wet=pressure>.999
	inspect=smoothstep(.489,.602,u)*(1.-smoothstep(.659,.775,u))
	dip=smoothstep(.688,.822,u)*(1.-smoothstep(.865,.972,u))
	var on_canvas:=point(mark)-panel.basis.z*.021*lift
	var wav:=.008*sin(angle*.76)
	var hub:=Vector3(.175+.008*cos(angle),1.061+.027*dip+wav,.327-.059*attention)
	var swivel:=Basis(U,-.107+.044*sin(angle*.92))*Basis(R,.104-.055*dip)*Basis(B,-.131+.046*sin(angle))
	palette=Transform3D(swivel,hub)
	palette_hand=palette*Vector3(.029,-.017,-.032)
	var contact:Vector3=palette*DAUBS[paint]
	var last:=smoothstep(.865,1.,u)
	var next_point:=path((i+1)%16,0,.0)
	if i>=15:next_point=next_point.lerp(path((i+1)%16,0,.54),.68)
	var next:=point(next_point)
	var eased:=1.-smoothstep(.0,.078,u)
	var stance:=Vector3(-.239,1.238+wav,.393+.012*sin(angle))
	tip=stance.lerp(on_canvas,begin*(1.-leave))
	if u<.078:
		tip=on_canvas-panel.basis.z*(.08*eased)
	elif u>.688:
		var incoming:=smoothstep(.688,.822,u)
		tip=stance.lerp(contact,incoming)+B*.071*sin(PI*incoming)
		tip+=Vector3(.003*cos(angle*8.),.002,.002*sin(angle*6.))*dip
		# Bring the brush forward as it leaves the palette. A straight lift
		# would fold the elbow back into the chest on high return strokes.
		tip=tip.lerp(next-panel.basis.z*.08,last)+(U*.041+B*.071)*sin(last*PI)
	var mix_paint:=smoothstep(.622,.799,u)*(1.-smoothstep(.869,.999,u))
	if u<.078:mix_paint=.0
	var point_at:=mark.lerp(next_point,last)
	# Rotate the radius around the elbow-to-tip line as the paint is mixed.
	# At the bottom of the painting, sweep the handle to the side to clear
	# the wooden lip of the easel.
	var lower:=smoothstep(.252,.679,point_at.y)
	var edge:=smoothstep(.825,.975,point_at.y)
	var sight:=Vector3(-.442+.30*point_at.y-.529*lower,1.-.622*lower-.299*edge,.543-.342*point_at.y+.194*lower).normalized()
	var spin:=lerpf(atan2(sight.y,sight.x),-.763,mix_paint)
	axis=Vector3(cos(spin),sin(spin),lerpf(sight.z,.247,mix_paint)-.532*sin(PI*mix_paint)).normalized()
	axis=axis.slerp(Vector3(.71,.71,.16).normalized(),attention)
	resting=Vector3(-.244,1.185+wav,.372)
	# Lift before turning to a passer-by, even at the bottom of a stroke.
	tip=tip.lerp(resting,attention)+(U*.041-panel.basis.z*.032)*sin(PI*attention)
	dip*=1.-attention
	# Convert props at the easel to the small swivel of the actor's shoulders.
	# Right-hand IK uses the bristles as its target. The solver is free to
	# adjust the shaft angle about that point while preserving the grip.
	style.mode="painter"
	style.umbrella=.0
	style.trade_r=body*tip*height
	style.axis_r=body*axis
	style.brush_length=HANDLE
	style.grip_r=.9 if index in [2,5] else .988
	style.brush_pinch=PINCH[index]*.001
	style.brush_pads=PADS[index]
	style.trade_l=body*palette_hand*height
	style.axis_l=body*swivel.x
	style.forward_l=body*swivel*Vector3(-.267,.174,.911)
	style.grip_l=.489
	style.radius_l=.019
	style.lean=lerpf(.076+.039*pressure+.026*mark.y,.008,attention)
	var glance:=float(style.get("gaze",.0))
	style.twist=lerpf(.059,.331*glance,attention)+.008*sin(angle)
	var gaze:=body*(tip-U*1.598)
	var aimed:=atan2(gaze.x,gaze.z)
	var down:=atan2(gaze.y,Vector2(gaze.x,gaze.z).length())
	look_yaw=lerpf(aimed,.256+.093*sin(angle*.57),inspect)
	look_pitch=lerpf(down,pitch_view,inspect)
	# At the edge of vision turn the shoulders too. During a conversation the
	# feet can stay with the easel and both hands remain on their tools.
	var wide:=clampf(float(style.get("point_yaw",glance))-glance,-.34,.34)
	style.gaze=lerpf(look_yaw,glance+wide*smoothstep(.67,.91,absf(glance)),attention)
	style.pitch=lerpf(look_pitch,float(style.get("pitch",.0)),attention)
	style.time=clock
