extends SceneTree
## --headless --script res://tests/novella_echo_check.gd
const Echo=preload("res://game/stories/echo/instrument.gd")
const Player=preload("res://tests/novella_echo.gd")
const Tape=preload("res://game/stories/echo/field_sound.gd")
var checks:=0
var failures:=0
var won:=0

func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func _initialize()->void:call_deferred("run")

func energy(frames:PackedVector2Array)->Vector2:
	var v:=Vector2.ZERO
	for frame in frames:v+=frame*frame
	return v/frames.size()

func monitor(tape:Tape,index:int)->void:
	for side:float in [-.42,.42]:
		tape.cursor=0
		tape.gain[0]=Tape.pair(side,.91)
		tape.gain[1]=Vector2.ZERO
		tape.gain[2]=Vector2.ZERO
		tape.band=4.
		tape.mix(256)
		var frames:=tape.mix(Tape.RATE*2)
		var power:=energy(frames)
		print("Stereo ",index," ",side," ",power)
		expect(power.x>power.y*6. if side<.0 else power.y>power.x*6.,"Wrong stereo side")
		expect(power.length()>.0002,"Field recording silent")
		if index==1:
			tape.band=.0
			tape.cursor=0
			tape.mix(256)
			var rumble:=energy(tape.mix(Tape.RATE*2))
			expect(power.length()>4.*rumble.length(),"No tin resonance at 1100 Hz")
	tape.cursor=0

func run()->void:
	var lens:=Camera3D.new()
	root.add_child(lens)
	var game:={walker={cam=lens,sens=.0021},sky={night=.0}}
	var heights:=[18.4248,11.89374,28.22621]
	for i in 3:
		var site:Dictionary=Echo.sites()[i]
		lens.global_position=Vector3(site.at.x,heights[i],site.at.y)
		for cancel in [true,false]:
			var unit:=Echo.new()
			root.add_child(unit)
			unit.solved.connect(func()->void:won+=1)
			unit.setup(game,i)
			if cancel:
				var yaw:float=unit.direction.x
				Player.button(unit,true,KEY_RIGHT)
				Player.wait_for(unit,.38)
				Player.button(unit,false,KEY_RIGHT)
				expect(unit.direction.x<yaw-.14,"Keyboard aiming")
				Player.new().pose(unit,i)
				expect(unit.recording or unit.step==Echo.Step.ANSWER,"No animated pose")
			else:
				monitor(unit.tape,i)
				expect(Player.new().exercise(unit,i),"Could not finish tape "+str(i))
				expect((-lens.global_basis.z).dot(lens.global_position.direction_to(site.point))>.999,"Wrong 3D source")
				unit.tick(1.86)
			unit.finish()
			unit.tick(12.)
			expect(won==i+int(not cancel),"Signal count")
			expect(not unit.tape.player.playing,"Audio survived cancellation")
			unit.free()
	# Let the mixer retire stopped playbacks before freeing the audio server.
	for frame in 15:await process_frame
	print("Echo ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
