extends "res://tests/car_hands_studio.gd"
## --headless --script res://tests/vehicle_gallery.gd
## Inspect the projection against the actual UI, including its bottom rail.
const Gallery=preload("res://game/ui/vehicle_gallery.gd")

class Choice:
	var drive
	var selected:={}
	func choose(activity:String,details:Dictionary)->void:
		if activity=="car":selected=details

var menu:=Gallery.new()
var outing:=Choice.new()
var closed:=false

func command(action:String)->void:
	closed=action=="go"

func press(key:Key)->void:
	var input:=InputEventKey.new()
	input.physical_keycode=key
	input.pressed=true
	menu._input(input)

func pad(button:JoyButton)->void:
	var input:=InputEventJoypadButton.new()
	input.button_index=button
	input.pressed=true
	menu._input(input)

func boundary(id:int)->void:
	var view:=menu.studio
	var body:=view.car.multimesh.mesh
	var points:=PackedVector3Array()
	# The fourth surface is the road shadow projected onto the deck.
	for surface in mini(3,body.get_surface_count()):
		var vertices:PackedVector3Array=body.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var stride:=maxi(1,vertices.size()/8192)
		for index in range(0,vertices.size(),stride):points.append(vertices[index])
	var limit:Vector2=view.window.size
	var aspect:=limit.y/limit.x
	var bounds:=Rect2(.5,.5,.0,.0)
	var scale:=.5/tan(deg_to_rad(view.lens.fov)*.5)
	for elevation:float in [.076,.165,.227,.277,.314,.357,.427,.495,.541,.594]:
		view.pitch=elevation
		for i in 24:
			view.angle=TAU*i/24.
			view.frame()
			var frame:=view.lens.transform.affine_inverse()*view.car.transform
			for p in points:
				var point:=frame*p
				var screen:=Vector2(point.x*aspect,-point.y)*(-scale/point.z)+Vector2(.5,.5)
				bounds=bounds.expand(screen)
	var rail:float=(713.-view.position.y)/view.size.y
	print("Body ",id,", sampled ",points.size(),", projection ",bounds.position," to ",bounds.end," rail ",rail)
	verify(bounds.position.x>.01 and bounds.position.y>.01 and bounds.end.x<.99 and bounds.end.y<rail,"Clipped model %s"%id)

func run()->void:
	studio()
	outing.drive=drive
	root.add_child(menu)
	menu.setup(self)
	verify(menu.studio.window.own_world_3d and menu.studio.car.multimesh.instance_count==1,"Missing showcase")
	for i in Vehicles.BODY.size():
		var id:int=Vehicles.BODY[i]
		press(KEY_1+i)
		verify(menu.selected==i and menu.studio.displaying==id and menu.studio.car.multimesh.mesh==town.streets.models[id],"Wrong showroom body")
		verify(menu.sprint_label.text.ends_with(" с") and menu.name_label.text==Gallery.Specs.CARS[id][0],"Performance display")
		var palette:={}
		var plate:=floori(menu.pigment.a)
		for n in menu.chips.size():
			press(KEY_S)
			var colour:=menu.pigment
			verify(floori(colour.a)==plate,"Painting changed the plate")
			palette[colour]=true
		verify(palette.size()==menu.chips.size() and menu.shade==0,"Missing colour")
		press(KEY_W)
		press(KEY_D)
		press(KEY_A)
		verify(menu.selected==i and menu.shade==menu.chips.size()-1,"Per-model colour or previous model")
		boundary(id)
		closed=false
		press(KEY_ENTER)
		verify(closed and outing.selected=={"kind":"hire","group":id,"paint":menu.pigment},"Selection lost")
	pad(JOY_BUTTON_DPAD_DOWN)
	verify(menu.selected==0,"D-pad wrap")
	pad(JOY_BUTTON_DPAD_RIGHT)
	verify(menu.shade==0,"D-pad colour")
	pad(JOY_BUTTON_A)
	verify(outing.selected.group==Vehicles.BODY[0] and outing.selected.paint==menu.pigment,"D-pad choice")
	closed=false
	pad(JOY_BUTTON_B)
	verify(closed,"D-pad back")
	menu.free()
	stage.free()
	print("Showroom ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
