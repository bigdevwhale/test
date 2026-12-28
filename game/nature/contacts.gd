extends RefCounted
## High resolution ground contact under trunks. Stamps are centred in world
## space and left untouched while the eye moves inside an eight-metre cell.
const SIZE:=40.
const PPM:=20
const N:=800
var anchor:=Vector2(INF,INF)
var surface:=Image.create(N,N,false,Image.FORMAT_R8)
var texture:=ImageTexture.create_from_image(surface)
var job:=-1
var pending:=Vector2.ZERO

func around(eye:Vector2,trunks:Dictionary)->void:
	if job>=0:
		if not WorkerThreadPool.is_task_completed(job):return
		WorkerThreadPool.wait_for_task_completion(job)
		job=-1
		show(pending)
	var centre:=eye.snapped(Vector2(8.,8.))
	if centre==anchor:return
	var list:Array[Vector3]=[]
	var base:=Vector2i((centre*.25).floor())
	for z in range(-6,6):
		for x in range(-6,6):
			for trunk:Vector3 in trunks.get(base+Vector2i(x,z),[]):list.append(trunk)
	# The next cell is drawn beside the walk. Its edge has faded out long
	# before the few frames this takes. Only a jump across town waits.
	if centre.distance_squared_to(anchor)<150.:
		pending=centre
		job=WorkerThreadPool.add_task(stamp.bind(centre,list),true)
		return
	stamp(centre,list)
	show(centre)

func show(centre:Vector2)->void:
	anchor=centre
	texture.update(surface)
	RenderingServer.global_shader_parameter_set("socket_centre",centre)

func stamp(centre:Vector2,list:Array[Vector3])->void:
	var image:=Image.create(N,N,false,Image.FORMAT_R8)
	for trunk in list:
		var r:=clampf(1.195*(trunk.z-.117),.113,.41)
		var local:=(Vector2(trunk.x,trunk.y)-centre+Vector2.ONE*(SIZE*.5))*PPM
		var radius:=r*PPM
		var border:=ceili(radius*3.71)
		var origin:=Vector2i(local)
		for j in range(maxi(0,origin.y-border),mini(N,origin.y+border+1)):
			for i in range(maxi(0,origin.x-border),mini(N,origin.x+border+1)):
				var d:=local.distance_squared_to(Vector2(i+.5,j+.5))/(radius*radius)
				var v:=exp(-.371*d)
				if v>image.get_pixel(i,j).r:image.set_pixel(i,j,Color(v,0,0))
	surface=image
