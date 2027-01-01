extends "res://tests/motion_studio.gd"
## A fixed 30 fps clock and the same camera track for both versions.
## --script res://tests/motion_gait_studio.gd -- walk 60
const Resident=preload("res://game/residents/person.gd")
const VIEWS:=[
	[1,0,1.35,1.49,.0],[17,0,1.46,.34,.0],[10,2,.872,1.08,.0],
	[25,1,1.22,-1.36,.0],[11,0,3.21,1.43,1.],[5,0,2.88,-.41,1.]]
const TURNS:=[[3,0,1.24,1.15,.0],[10,2,.97,1.41,.16],[17,1,2.85,1.295,-.076]]

class Ramp:
	var grade:=.0
	func height(q:Vector2)->float:return grade*q.y

func box(at:Vector3,width:Vector3,colour:Color)->void:
	var item:=MeshInstance3D.new()
	item.mesh=BoxMesh.new()
	item.mesh.size=width
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=colour
	item.material_override=mat
	item.position=at
	stage.add_child(item)

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "walk"
	var length:=int(args[1]) if args.size()>1 else 60
	var directory:=out+prefix+"/"
	DirAccess.make_dir_recursive_absolute(directory)
	setup()
	if not figures.motion.enabled:
		push_error("Missing or incompatible motion data")
		quit(1)
		return
	lens.fov=27.
	for child in stage.get_children():
		if child is MeshInstance3D:
			child.material_override.albedo_color=Color("aca9a2")
		if child is DirectionalLight3D and child.shadow_enabled:
			child.look_at_from_position(Vector3(.883,1.15,.496),Vector3.ZERO)
			child.directional_shadow_max_distance=47.
	for i in range(-19,20):
		box(Vector3(.0,.0004,i*.67),Vector3(32.,.0004,.009),Color("79746d"))
	for i in range(-11,12):
		box(Vector3((i+.5)*1.336,.0005,.0),Vector3(.009,.0004,34.),Color("79746d"))
	for step in 6:await process_frame
	var turning:=prefix.begins_with("turn")
	var clips:Array=TURNS if turning else VIEWS
	for i in clips.size():
		var kind:int=clips[i][0]
		figures.cool=1. if clips[i][1]>0 else .0
		figures.winter=1. if clips[i][1]>1 else .0
		var speed:float=clips[i][2]
		var az:float=clips[i][3]
		var run:float=clips[i][4] if not turning else .0
		var size:=figures.heights[kind]
		var anim:={"mode":"walk" if run<.1 else "run","run":run,"speed":speed,"dt":1./30.}
		# Use the same free-arm and weight-shift controls as Resident.pose.
		anim.freedom=1.
		anim.maturity=1. if kind in Resident.OLDER else .0
		var stride:=figures.stride(kind,run)
		var floor_plane:=Ramp.new()
		if turning:
			floor_plane.grade=clips[i][4]
			anim.ground=floor_plane
			for child in stage.get_children():
				if not child is MeshInstance3D:continue
				child.rotation.x=-atan(floor_plane.grade)
				child.position.y=child.position.z*floor_plane.grade
				if child.mesh is PlaneMesh:child.position.y=.0
		var along:=.0
		var gait:=.0
		var yaw:=.0
		for frame in length:
			var t:=frame/30.
			var pace:=1.
			if turning:
				pace=smoothstep(.15,.644,t)*(1.-smoothstep(1.54,1.898,t))+smoothstep(4.241,4.708,t)
				yaw=PI*smoothstep(2.712,4.092,t)
				var step:=pace*speed/30.
				along+=step*cos(yaw)
				var hello:=smoothstep(1.827,2.079,t)*(1.-smoothstep(2.421,2.76,t))
				anim.mode="wave" if hello>.0 else "walk"
				anim.amount=hello
				anim.gaze=hello*.392
				anim.speed=pace*speed
				anim.run=smoothstep(1.37,2.38,pace*speed)
				if pace<=.0001 and not prefix.ends_with("old"):
					gait=Figures.CENTRE-.027 if gait<.5 else Figures.CENTRE+.527
				gait=fposmod(gait+step/figures.stride(kind,anim.run),1.)
			var phase:=gait if turning else fposmod(speed*t/stride,1.)
			anim.time=t
			anim.clock=t+2.3
			anim.distance=speed*t
			var foot:=Vector3(.0,.006+floor_plane.grade*along,along if turning else t*speed)
			figures.reset()
			figures.motion.clock=t+2.3
			figures.draw(foot,yaw,phase,kind,6,1.,pace,floor_plane.grade*cos(yaw),0,false,3999+i,anim)
			figures.show()
			var point:=foot+Vector3.UP*(.504*size)
			var offset:=Vector3(sin(az)*2.435,.207,cos(az)*2.435)*size
			lens.look_at_from_position(point+offset,point)
			await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			if picture.save_jpg(directory+"%04d.jpg"%(i*length+frame),.968)!=OK:
				quit(2)
				return
		print("Captured ",kind," at ",speed," m/s")
	stage.queue_free()
	for step in 3:await process_frame
	figures=null
	for step in 3:await process_frame
	quit()
