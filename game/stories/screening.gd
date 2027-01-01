extends Control
## The actual jetty is still under the projector. The full-screen picture is
## a second view of precisely the same texture, including the player's titles.
signal finished
const Cinema=preload("res://game/stories/theatre/screen.gd")
const FilmStrip=preload("res://game/stories/projection.gd")
const Score=preload("res://snd/august_screening.ogg")
const Foil=preload("res://game/stories/effects.gd")
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Prints=preload("res://game/ui/stills.gd")
const Duplex=preload("res://game/stories/home/duplex.gd")
const Splicer=preload("res://game/stories/home/splicer.gd")
const COMPANY:="res://data/august_company.bin"
const LEADER:=1.5
const LAST:=48.
var room:=Cinema.new()
var lightbox:=SubViewport.new()
var film:=FilmStrip.new()
var score:=AudioStreamPlayer.new()
var foley:=Foil.new()
var recorder:=AudioStreamPlayer.new()
var machine:AudioStreamPlayer
var lens:Camera3D
var time:=.0
var editor:Splicer
var source:Duplex
var tail_time:=.0
var played:=false
var stopped:=false
var paused:=false
var present:=false
var flipping:=false
var shots:ImageTexture
var progress:=.0
var cover:=.0
var decisions:={}
var host
var hint_time:=.0
var frame_slide:=.0

func setup(d,cut:Dictionary,kept:=false,redo:=false)->void:
	host=d
	decisions=cut
	lens=d.host.walker.cam
	lens.fov=Cinema.SUMMER_FOV
	d.host.add_child(room)
	room.setup(d.host)
	lens.global_transform=room.seat(.0)
	add_child(lightbox)
	lightbox.size=Vector2i(1920,1080)
	lightbox.disable_3d=true
	lightbox.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	lightbox.add_child(film)
	film.setup(cut)
	room.project(lightbox.get_texture())
	add_child(score)
	score.stream=Score
	score.bus="Music"
	score.volume_db=.8
	add_child(foley)
	add_child(recorder)
	recorder.bus="World"
	make_tape()
	present=kept
	if not kept:
		source=Duplex.new()
		if not source.open():
			push_warning("Missing last seven seconds")
			source=null
		if source and (redo or d.journal.cut<0):
			editor=Splicer.new()
			add_child(editor)
			editor.decided.connect(commit_cut,CONNECT_ONE_SHOT)
			editor.setup(d,source)
		else:start_projector()
	if FileAccess.file_exists(COMPANY):
		var photo:=Image.new()
		if photo.load_jpg_from_buffer(FileAccess.get_file_as_bytes(COMPANY))==OK:
			photo.generate_mipmaps()
			shots=ImageTexture.create_from_image(photo)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func commit_cut(which:int)->void:
	if not editor or not host.journal.splice(which):return
	editor.hide()
	editor.queue_free()
	editor=null
	host.host.store()
	start_projector()

func start_projector()->void:
	if host.journal.cut==1 and source:
		tail_time=Duplex.DURATION
		film.tail=source
	else:source=null
	machine=foley.play("projector",3.,1.)

func make_tape()->void:
	var knocking:bool=decisions.echo[1]==1
	recorder.stream=Foil.echo_track(knocking)
	recorder.volume_db=-1. if knocking else -7.

func finish()->void:
	if stopped:return
	stopped=true
	if is_instance_valid(room):
		room.project(null)
		room.hide()
		room.queue_free()
	if is_instance_valid(film):film.stop()
	if is_instance_valid(score):score.stop()
	if is_instance_valid(recorder):recorder.stop()
	hide()

func _exit_tree()->void:
	if not stopped and is_instance_valid(room) and not room.is_inside_tree() and room.get_parent()==null:room.free()

func freeze()->void:
	paused=not paused
	score.stream_paused=paused
	film.freeze(paused)
	recorder.stream_paused=paused
	for sound:AudioStreamPlayer in foley.pool:sound.stream_paused=paused
	hint_time=2.24
	queue_redraw()

func handle(e:InputEvent)->void:
	if editor:
		editor.handle(e)
		return
	var k:=S.code(e)
	if present and e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y:k=KEY_Z
	if e is InputEventMouseMotion and e.relative.length()>3.:
		hint_time=2.31
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			host.cancel()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			if present and e.position.y>size.y-121.:
				if e.position.x>size.x*.5+229.:k=KEY_ENTER
				elif e.position.x>size.x*.5-104.:k=KEY_Z
				else:k=KEY_SPACE
			else:k=KEY_SPACE
	if present:
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_I]:finished.emit()
		elif k==KEY_Z and host.journal.knocked:host.darkroom()
		elif k in [KEY_SPACE,KEY_E,KEY_LEFT,KEY_RIGHT,KEY_X]:
			flipping=not flipping
			host.pat()
		return
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]:freeze()

func tick(dt:float)->void:
	if stopped:return
	if editor:
		editor.tick(dt)
		return
	hint_time=maxf(.0,hint_time-dt)
	if paused:
		queue_redraw()
		return
	if present:
		progress=move_toward(progress,1. if flipping else .0,dt*2.7)
		frame_slide=minf(1.,frame_slide+dt*1.6)
		queue_redraw()
		return
	var before:=time
	time+=dt
	var t:=maxf(.0,time-LEADER)
	var u:=smoothstep(.42,6.6,time)*(1.-smoothstep(45.29,49.94,t-tail_time))
	lens.global_transform=room.seat(u)
	room.tick(dt,smoothstep(.71,1.47,time)*(1.-smoothstep(47.47,48.73,t-tail_time)))
	if not played and time>=LEADER:
		played=true
		score.play()
		film.run()
	if played:
		film.advance(t)
		# Loops overlap only the steady motor, never the switch or the tail.
		if t<41.+tail_time and machine.get_playback_position()>11.92:machine.play(1.47)
		machine.volume_db=lerpf(4.,-7.5,smoothstep(.0,6.,t)*(1.-smoothstep(43.,48.,t-tail_time)))
		if t>=43.+tail_time and before-LEADER<43.+tail_time:machine.play(8.13)
		if tail_time>.0 and t>=49.62 and before-LEADER<49.62:
			recorder.stream=Foil.echo_track(true)
			recorder.volume_db=-2.
			if recorder.stream:recorder.play()
		if t>=18.07 and before-LEADER<18.07 and recorder.stream:recorder.play()
		if t>=25.01 and before-LEADER<25.01:foley.play("train",-9.)
	if t>=LAST+tail_time+2.38:
		present=true
		host.journal.watched=true
		if host.journal.pier:
			host.journal.pier=false
			host.unpin()
		host.host.store()
		host.pat()
	cover=smoothstep(4.26,5.48,t)*(1.-smoothstep(45.3,46.8,t-tail_time))
	queue_redraw()

func _draw()->void:
	if not host:return
	if cover>.001:
		var bounds:=Vector2(1920,1080)*minf(size.x/1920.,size.y/1080.)
		var s:=bounds*lerpf(.8,1.,cover)
		draw_rect(Rect2(Vector2.ZERO,size),Color(Color.BLACK,cover))
		draw_texture_rect(lightbox.get_texture(),Rect2((size-s)*.5,s),false,Color(Color.WHITE,cover))
	if present:
		keepsake()
		return
	if paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color(S.NIGHT,.44))
		S.label(self,"Пауза",size*.5,64,S.LIGHT,560,true,0,.5,.75)
	if hint_time>.0 or paused:
		var y:=size.y-68.
		Ink.shade(self,Vector2(size.x*.5,y),Vector2(655,145),.8)
		var x:=size.x*.5-335.
		x=S.hint(self,"Пробел","Дальше" if paused else "Пауза",Vector2(x,y),S.LIGHT,23)+48.
		S.hint(self,"Esc","На причал" if host.outside else "К киноплёнкам",Vector2(x,y),S.LIGHT,23)

func keepsake()->void:
	var ease:=smoothstep(.0,1.,frame_slide)
	draw_rect(Rect2(Vector2.ZERO,size),Color(S.NIGHT,.74*ease))
	var o:=size*.5
	var rect:=Rect2(-565.,-375.,1130.,782.)
	var side:=progress>.5
	var swing:=absf(cos(PI*progress))
	S.label(self,"ПОСЛЕ ПОКАЗА    •    ИЗ КАРМАНА КИНОМЕХАНИКА",Vector2(o.x,o.y-443.),21,S.BRASS,690,false,4,.5,.24)
	draw_set_transform(o+Vector2(0,200.*(1.-ease)-21),-.037+.059*progress,Vector2(.05+.95*swing,1.+.037*sin(progress*PI)))
	draw_rect(Rect2(rect.position+Vector2(14,18),rect.size),Color(S.NIGHT,.56))
	draw_rect(rect,S.PAPER)
	if not side:
		if shots:
			Prints.frame(self,shots,Rect2(-541.,-352.,1082.,675.),Color("fff0d6"))
		else:
			draw_rect(Rect2(-541.,-352.,1082.,675.),S.INK)
			S.label(self,"Кинокружок «Август»",Vector2(0,23),62,S.LIGHT,570,true,0,.5)
		S.label(self,"Первый день съёмок",Vector2(-518,379),30,S.INK,590,true)
		S.label(self,"3  VI  96",Vector2(515,375),24,S.PRINT,725,false,4,1.)
	else:
		var col:=Color("3d4c5a")
		for i in 11:
			draw_line(Vector2(-502,-259.+i*59.),Vector2(499,-259.+i*59.),Color(col,.16),1.2,true)
		var lines:=[
			"Нашедшему эту фотографию.",
			"",
			"За камерой стоял я, Нинин папа.",
			"Никак не мог собрать всех семерых.",
			"Сказал, что это наш последний кадр.",
			"Они притихли. Нина чуть не заплакала.",
			"",
			"А у меня просто кончилась плёнка.",
			"Спасибо, что досмотрели."
		]
		for i in lines.size():S.label(self,lines[i],Vector2(-475,-271.+59.*i),37,col,510,true)
		S.label(self,"А. Сафин, киномеханик",Vector2(472,320),33,S.PRINT,560,true,0,1.)
	draw_set_transform(Vector2.ZERO)
	if ease<.91 or not host:return
	var x:=o.x-447.
	var y:=o.y+468.
	Ink.shade(self,Vector2(o.x,y+24.),Vector2(787.,122.),.77)
	x=S.hint(self,"Пробел","Перевернуть",Vector2(x,y),S.LIGHT,22)+74.
	if host.journal.knocked:x=S.hint(self,"Y" if host.pad else "Z","Восьмой в кадре" if host.journal.developed else "Четыре оборота",Vector2(x,y),S.BRASS,22)+74.
	S.hint(self,"Enter","На причал" if host.outside else "К плёнкам",Vector2(x,y),S.LIGHT,22)
