extends RefCounted
## One ride down Lenin Avenue: from dormitory No. 2 along the even carriageway,
## over the crossing at Kuibyshev Street and along the odd carriageway to the
## square. It is timed only on request, so the six short legs in cadence.gd
## stay comparable. LN_BENCH_ROUTES=avenue1 to avenue4 time one quarter each and
## free the queue in between. Together they cover the frames of avenue.
const STEP:=.12 # metres per frame, 7.2 m/s at 60 frames a second
const PATH:=[
	Vector2(484.99,30.54),Vector2(347.69,179.95),Vector2(315.02,214.92),Vector2(202.,336.69),
	Vector2(204.5,350.),Vector2(248.,391.),Vector2(255.92,407.9),Vector2(241.51,424.32),Vector2(235.9,430.12),
	Vector2(160.34,509.84),Vector2(119.45,549.38),Vector2(-4.71,679.7),Vector2(2.,697.),Vector2(22.,733.)]
var marks:=PackedFloat32Array([0.])

func _init()->void:
	for i in range(1,PATH.size()):
		marks.append(marks[-1]+PATH[i].distance_to(PATH[i-1]))

func count()->int:return int(marks[-1]/STEP)

func along(s:float)->Vector2:
	s=clampf(s,.0,marks[-1])
	for i in range(1,PATH.size()):
		if s<=marks[i]:return PATH[i-1].lerp(PATH[i],(s-marks[i-1])/(marks[i]-marks[i-1]))
	return PATH[-1]

func place(w:Walker,frame:int)->void:
	var s:=frame*STEP
	# Round the corners and look a little way ahead.
	var at:=Vector2.ZERO
	var ahead:=Vector2.ZERO
	for k in 7:
		at+=along(s+(k-3)*1.6)/7.
		ahead+=along(s+13.+(k-3)*2.7)/7.
	var d:=ahead-at
	if d.length()<.5:d=PATH[-1]-PATH[-2]
	w.put(at.x,at.y,atan2(-d.x,-d.y)+.42*sin(s*.021),deg_to_rad(1.8+2.6*sin(s*.034)))

func run(game:Node,view:RID,part:="avenue")->Dictionary:
	game.sky.climate.configure(1,2,true)
	game.sky.set_hour(15.496,true)
	game.figures.weather(game.sky.climate)
	# LN_RIDE_SPAN=460:700 times only that stretch, in metres from No. 2.
	var first:=0
	var n:=count()
	var quarter:=part.trim_prefix("avenue").to_int()
	if quarter>0:
		first=count()*(quarter-1)/4
		n=count()*quarter/4-first
	var span:=OS.get_environment("LN_RIDE_SPAN").split(":",false)
	if span.size()==2:
		first=clampi(int(span[0].to_float()/STEP),0,n-1)
		n=clampi(int(span[1].to_float()/STEP),first+1,n)-first
	place(game.walker,first)
	game.flora.follow(game.walker.cam.global_position)
	game.town.light_near(game.walker.cam.global_position,game.sky.night)
	game.people.reset()
	for i in 90:await RenderingServer.frame_post_draw
	var ms:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var draws:=PackedFloat32Array()
	var long_frames:=[]
	var prev:=Time.get_ticks_usec()
	for i in n:
		place(game.walker,first+i+1)
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		ms.append(.001*(now-prev))
		prev=now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view))
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if ms[i]>33.333:long_frames.append([i,snappedf((first+i)*STEP,.1),snappedf(ms[i],.1),snappedf(gpu[i],.1)])
	return {"where":part,"frames":n,"metres":marks[-1],"costs":ms,"gpu_ms":gpu,"cpu_ms":cpu,"draws":draws,"spikes":long_frames}
