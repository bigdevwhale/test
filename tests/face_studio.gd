extends RefCounted
## For use with folk_studio.gd at --fixed-fps 30. Each of the two sides
## of a duet can be captured with the same timing for a split screen.
## "perform,0" and "perform,1" capture the duet. "perform,2" to
## "perform,6" cover different moods and ages. The optional third
## argument is the stride between saved frames. Simulate all frames.
const Person=preload("res://game/residents/person.gd")
const Speech=preload("res://game/residents/voice_motion.gd")
const SETS:=[
	[0,5,"youth","duet_boot"],
	[12,3,"timur","duet_boot2"],
	[5,6,"anna","ch_vase2"],
	[6,4,"lena","wait"],
	[4,4,"timur","driver"],
	[9,10,"nina","ch_books2"],
	[18,12,"lida","yield"]
]
const DUET:=[[0,14,"duet_boot"],[1,108,"duet_boot2"],[0,197,"duet_boot3"]]
const FPS:=30
var db:Dictionary
var clock:=Speech.new()

func take(tree,dir:String,label:String,spec:String)->void:
	var fields:=spec.split(",")
	var index:=int(fields[1])
	var stride:=maxi(1,int(fields[2])) if fields.size()>2 else 1
	var pair:=index<2
	var cast:Array=SETS[index]
	var a:=Person.new()
	var figures=tree.figures
	var lens:Camera3D=tree.lens
	var script_:Array=DUET if pair else [[index,14,cast[3]]]
	db=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	clock.setup()
	a.kind=cast[0]
	a.dye=cast[1]
	a.identify(562+a.kind,"listen" if pair else "idle",figures,.759)
	var side:=1. if index==0 else -1.
	var aim:=Vector2(side*.43 if pair else .0,1.3)
	var camera:=Vector3(aim.x,a.eyes_high+.027,aim.y)
	var output:=dir+label+"/"
	DirAccess.make_dir_recursive_absolute(output)
	var ending:Array=script_[-1]
	var line:Array=db[SETS[ending[0]][2]][ending[2]]
	var count:=int(ending[1])+ceili(float(line[1])*FPS)+23
	var next:=0
	var first:=-100
	var dt:=1./FPS
	var marks:=0
	lens.fov=30.
	lens.position=Vector3(0.,figures.heights[a.kind]*.912,.894)
	for frame in range(-15,count):
		if next<script_.size() and script_[next][1]==frame:
			var speaker:=int(script_[next][0])
			var voice:=String(SETS[speaker][2])
			var key:=String(script_[next][2])
			line=db[voice][key]
			if speaker==index:
				clock.start(voice,key)
				a.say_for(float(line[1]),key,line[0])
				if not pair:a.react("talk",float(line[1])+.35,aim)
				first=frame
			else:a.listen_for(float(line[1]),key,line[0])
			next+=1
		if a.speak_for>.0:
			var seconds:=(frame-first)*dt
			a.mouth=clock.at(seconds)
			a.inflections=clock.inflection(seconds)
		elif a.mouth.x>=.0:a.stop_voice()
		figures.reset()
		figures.motion.clock=frame*dt+12.
		var action:=a.pose(dt,camera,aim if pair else Vector2.INF,.017,true)
		action.dt=dt
		figures.draw(Vector3(0.,.006,0.),a.body_yaw,.18,a.kind,a.dye,1.,.0,.0,0,false,a.uid,action)
		figures.show()
		a.consider(dt)
		await RenderingServer.frame_post_draw
		if frame>=0 and frame%stride==0:
			var image:Image=tree.root.get_texture().get_image()
			var saved:=image.save_jpg(output+"%04d.jpg"%frame,.982)
			assert(saved==OK)
			marks+=1
	print("Performance ",index," frames ",count," saved ",marks)
