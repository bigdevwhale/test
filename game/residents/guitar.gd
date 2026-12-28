extends RefCounted
## There is one live performance in earshot. The same instrument and hand
## solver are reused when the player next comes across a musician.
const Shape=preload("res://game/residents/guitar_mesh.gd")
const Pose=preload("res://game/residents/guitar_pose.gd")
const U:=Vector3.UP
var actor:Node3D
var near:MeshInstance3D
var far:MeshInstance3D
var pick:MeshInstance3D
var straps:={}
var current:MeshInstance3D
var shape:=Shape.new()
var seen:=false

func build(p)->void:
	reset()
	actor=Node3D.new()
	actor.name="Уличный музыкант"
	p.models.root.add_child(actor)
	actor.hide()
	near=shape.guitar(actor,true)
	far=shape.guitar(actor,false)
	pick=shape.pick(actor)

func reset()->void:
	if is_instance_valid(actor):actor.queue_free()
	actor=null
	near=null
	far=null
	pick=null
	current=null
	straps.clear()
	seen=false

func pose(p,a,style:Dictionary,performance:Dictionary)->void:
	# The coat and the strap share the exact seasonal choice of Figures.
	var bias:=fposmod((a.kind*16+a.dye)*.8873+.157,1.)
	var layer:=1 if p.models.cool>.115+bias*.728 else 0
	Pose.arrange(style,performance,a.kind,p.models.heights[a.kind]/1.748,layer)

func draw(p,a,style:Dictionary,distance_squared:float)->void:
	if not style.has("instrument"):return
	if not is_instance_valid(actor):build(p)
	seen=true
	var scale:float=p.models.heights[a.kind]/1.748*a.size
	actor.transform=Transform3D(Basis(U,a.look+a.body_yaw).scaled(Vector3.ONE*scale),Vector3(a.xz.x,a.y+.006,a.xz.y))
	var high:=distance_squared<14.5*14.5
	var model:=near if high else far
	actor.show()
	near.visible=high
	far.visible=not high
	model.transform=style.instrument
	var finish:=.09 if a.kind==17 else (.64 if a.kind==3 else .31)
	model.set_instance_shader_parameter("stain",finish)
	model.set_instance_shader_parameter("pluck",float(style.stress))
	pick.visible=high
	if high:pick.transform=model.transform*style.plectrum
	var id:int=a.kind*2+style.instrument_layer
	if not straps.has(id):straps[id]=shape.strap(actor,a.kind,style.instrument_layer)
	var strap:MeshInstance3D=straps[id]
	strap.set_instance_shader_parameter("neck_shift",style.neck_shift)
	strap.set_instance_shader_parameter("tail_shift",style.tail_shift)
	if current!=strap:
		if current:current.hide()
		strap.show()
		current=strap

func finish()->void:
	if not seen and is_instance_valid(actor):actor.hide()
	seen=false

# Phase is measured in claps. The palms touch on each integer beat.
func applaud(p,a,style:Dictionary,phase:float,amount:float)->void:
	var weight:=smoothstep(.0,1.,amount)
	if weight<.0001:return
	var unit:float=p.models.heights[a.kind]/1.748
	var beat:=fposmod(phase,1.)
	var angle:=TAU*beat
	var open:=pow(.5-.5*cos(angle),.67)
	var depth:=.368+.017*sin(angle-.82)
	var level:=1.262+.011*sin(angle)+.016*cos(a.uid*4.29)
	var slope:=.075*sin(a.uid*1.713)
	style.mode="applaud"
	style.lean=.0
	style.twist=.0
	style.umbrella=.0
	style.trade_l=Vector3(.126*open,level+.005,depth-.008)*unit
	style.trade_r=Vector3(-.119*open,level-.009,depth+.008)*unit
	style.forward_l=Vector3(-.122+.105*open,.572+slope,.809)
	style.forward_r=Vector3(.122-.105*open,.742+slope,.665)
	style.axis_l=Vector3(.0,.809,-.572)
	style.axis_r=Vector3(.0,.665,-.742)
	style.elbow_l=Vector3(.44,-.967,-.625)
	style.elbow_r=Vector3(-.44,-.967,-.625)
	style.weight_l=weight
	style.weight_r=weight
	style.grip_l=.997
	style.grip_r=.997
	style.radius_l=.0153
	style.radius_r=.0153
	style.smile=maxf(float(style.get("smile",.0)),.39*weight)
