extends "res://tests/motion_studio.gd"
## Run with --script res://tests/guitar_studio.gd -- guitar "1,0,17,1".
## For audience hands append 'applause', e.g. -- claps "2,0,19,1" applause.
## Each pair gives a resident ID and clothing layer. One isolated stage.
const Guitar=preload("res://game/residents/guitar.gd")
const CHORDS:=[[-1,0,2,2,1,0],[-1,3,2,0,1,0],[-1,-1,0,2,3,2],[0,2,2,0,0,0],[3,2,0,0,0,3],[-1,0,2,2,2,0],[-1,-1,0,2,3,1],[0,2,2,1,0,0]]
var guitar:=Guitar.new()

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "guitar"
	var cast:=(args[1] if args.size()>1 else "1,0,17,1").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	var p:={"models":figures}
	guitar.build(p)
	var clapping:=args.size()>2 and args[2]=="applause"
	var shot:=0
	for pair in cast.size()>>1:
		var i:=int(cast[pair*2])
		var layer:=int(cast[pair*2+1])
		figures.cool=layer
		var unit:=figures.heights[i]/1.748
		var a:={"kind":i,"uid":i,"dye":(i*5+4)%16,"size":1.,"look":.0,"body_yaw":.0,"xz":Vector2.ZERO,"y":.0}
		for k in (8 if clapping else 19):
			figures.reset()
			figures.motion.clock=3.111+k*.22
			if clapping:clap_shot(p,a,k,unit)
			else:performance(p,a,k,unit)
			figures.show()
			for wait_frame in 2:await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			picture.save_jpg(out+"%s_%02d.jpg"%[prefix,shot],.981)
			shot+=1
	guitar.reset()
	stage.queue_free()
	for k in 6:await process_frame
	figures=null
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	print("Rendered ",shot," guitar or audience studies")
	quit()

func clap_shot(p:Dictionary,a:Dictionary,k:int,unit:float)->void:
	var style:={"gaze":-.23,"pitch":.1}
	var phase:=.5 if k in [1,6] else (.15 if k==2 else .0)
	guitar.applaud(p,a,style,phase,1. if k!=7 else .55)
	figures.draw(Vector3.UP*.006,.0,.161,a.kind,a.dye,1.,.0,.0,0,false,80564,style)
	var eye:=Vector3(.0,1.42,2.1)
	var look:=Vector3(.0,1.28,.06)
	match k:
		2:eye=Vector3(-1.07,1.39,2.52);look=Vector3(.0,1.167,.126)
		3:eye=Vector3(-.74,1.37,.45);look=Vector3(.0,1.228,.321)
		4:eye=Vector3(.1,1.39,1.14);look=Vector3(.0,1.231,.337)
		5,6:eye=Vector3(.013,1.976,.486);look=Vector3(.0,1.237,.33)
	lens.look_at_from_position(eye*unit,look*unit)

func performance(p:Dictionary,a:Dictionary,k:int,unit:float)->void:
	var style:={"gaze":-.23,"pitch":.1}
	var grip:=PackedInt32Array(CHORDS[k%CHORDS.size()])
	var event:={"time":k*.297,"play":.0 if k==12 else 1.,"attack":.0,"direction":1.,"force":.9,"grip":grip}
	if k in [3,9,16]:event.attack=-1.
	if k in [4,10,17]:event.attack=1.
	if k==12:
		event.attention=1.
		event.greet=.85
	guitar.pose(p,a,style,event)
	figures.draw(Vector3.UP*.006,.0,.161,a.kind,a.dye,1.,.0,.0,1 if k==18 else 0,false,80564,style)
	guitar.draw(p,a,style,300. if k==18 else 1.)
	guitar.finish()
	var frame:Transform3D=style.instrument
	var fret:=frame*Vector3(.442,-.015,.01)
	var hole:=frame.origin
	var eye:=Vector3(.0,1.42,3.94)
	var look:=Vector3(.0,.926,.06)
	lens.fov=27.
	match k:
		1:eye=Vector3(-1.07,1.39,2.52);look=Vector3(.0,1.167,.126)
		2:eye=Vector3(1.919,1.597,1.688);look=Vector3(.0,1.164,.089)
		3,4,5:eye=hole+frame.basis*Vector3(-.14,.085,.88);look=hole
		6,7,8:eye=fret+frame.basis.z*.637;look=fret
		9:eye=fret+frame.basis*Vector3(.51,.084,.331);look=fret
		10:eye=fret+frame.basis*Vector3(.223,-.34,-.535);look=fret
		11:eye=Vector3(-2.362,1.425,.0);look=Vector3(.0,1.211,.117)
		12:eye=Vector3(.126,1.608,2.963);look=Vector3(.0,1.23,.117)
		13:eye=Vector3(-.984,1.727,-2.36);look=Vector3(.0,1.214,.0)
		14:eye=Vector3(.719,2.634,.819);look=Vector3(.079,1.341,.158)
		15:eye=Vector3(.0,1.394,2.37);look=Vector3(.153,1.16,.333)
		16,17:eye=Vector3(-1.317,1.819,.873);look=Vector3(-.147,1.21,.185)
		18:eye=Vector3(.92,1.57,5.78)
	lens.look_at_from_position(eye*unit,look*unit)
