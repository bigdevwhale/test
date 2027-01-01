extends SceneTree
## --headless --script res://tests/novella_theatre.gd
const Screen=preload("res://game/stories/theatre/screen.gd")
var errors:=0
var checks:=0

func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<10:push_error(msg)

func _initialize()->void:call_deferred("run")

func run()->void:
	var g:={town={d={water=[{},{"y":-17.41}]}}}
	var layer:=Node3D.new()
	root.add_child(layer)
	var start:=Time.get_ticks_usec()
	var screen:=Screen.new()
	layer.add_child(screen)
	screen.setup(g)
	var cost:=(Time.get_ticks_usec()-start)*.001
	expect(screen.craft.lamps.size()==4 and screen.craft.bulbs.size()>=30,"Missing deck lamps")
	expect(screen.craft.hubs.size()==2,"Projector reels")
	screen.tick(1.,1.)
	expect(not screen.shaft.visible,"Projector without a film")
	var frame:=Image.create(320,180,false,Image.FORMAT_RGBA8)
	frame.fill(Color.CORAL)
	var texture:=ImageTexture.create_from_image(frame)
	screen.project(texture)
	expect(screen.frame_material.get_shader_parameter("frame_tex")==texture,"Lost image")
	var prev:=screen.seat(.0)
	for i in 121:
		var t:=i/120.
		screen.tick(1./60.,t)
		var view:=screen.seat(t)
		var eye:=screen.to_local(view.origin)
		var centre:=view.affine_inverse()*screen.to_global(Screen.TARGET)
		expect(view.is_finite() and absf(view.basis.determinant()-1.)<.0002,"Invalid camera basis")
		expect(view.origin.distance_to(prev.origin)<.061,"Camera jump")
		expect(eye.distance_to(Screen.Props.PROJECTOR)>.79,"Camera inside projector")
		expect(centre.z<.0 and absf(centre.x/centre.z)<.225 and absf(centre.y/centre.z)<.164,"Screen left the frame")
		for x:float in [-1.,1.]:
			for y:float in [-1.,1.]:
				var corner:=Screen.TARGET+Vector3(x*Screen.WIDTH*.5,y*Screen.HEIGHT*.5,.0)
				var local:=view.affine_inverse()*screen.to_global(corner)
				var ny:=tan(deg_to_rad(21.))
				var pitch:=absf(local.y/local.z)/ny
				var yaw:=absf(local.x/local.z)/ny*9./16.
				expect(pitch<.96 and yaw<.96,"Film clipped")
				if i==120:expect(absf(pitch-.8)<.001 and absf(yaw-.8)<.001,"Film area at close-up")
		prev=view
	expect(screen.shaft.visible and screen.craft.hubs[0].rotation.x!=.0,"Reels or light remained off")
	screen.project(null)
	screen.tick(.1,1.)
	expect(not screen.shaft.visible,"Empty film left a beam")
	screen.free()
	expect(layer.get_child_count()==0,"Props left in world")
	print("Open-air cinema ",checks," checks, ",errors," failures, ",cost," ms setup")
	quit(1 if errors else 0)
