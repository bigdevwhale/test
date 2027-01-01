extends Control
## Burn the selected intertitles into the same image that falls on the sail.
const S=preload("res://game/ui/summer.gd")
const Ink=preload("res://game/ui/driving_ink.gd")
const Program=preload("res://game/stories/program.gd")
const DUST=preload("res://game/stories/emulsion.gdshader")
const Cuts:=[.0,5.5,9.,14.,17.5,22.,26.5,31.,34.5,41.,48.]
const FILE:="res://data/august.ogv"
const WINDOW:="res://data/august_window.ogv"
var window:VideoStreamPlayer
var video:=VideoStreamPlayer.new()
var emulsion:=ShaderMaterial.new()
var lettering:=Control.new()
var printed:={}
var tail
var t:=.0
var inserted:=false

func setup(decisions:Dictionary)->void:
	printed=decisions
	size=Vector2(1920,1080)
	emulsion.shader=DUST
	project(video,FILE)
	if decisions.beacon[1]==0 and ResourceLoader.exists(WINDOW):
		window=VideoStreamPlayer.new()
		project(window,WINDOW)
		window.hide()
	add_child(lettering)
	lettering.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lettering.size=size
	lettering.draw.connect(captions)

func project(screen:VideoStreamPlayer,path:String)->void:
	screen.material=emulsion
	screen.volume_db=-80.
	screen.expand=true
	screen.size=size
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	if ResourceLoader.exists(path):screen.stream=load(path)

func run()->void:
	if video.stream:video.play()

func freeze(paused:bool)->void:
	video.paused=paused
	if window:window.paused=paused

func stop()->void:
	video.stop()
	if window:window.stop()

func advance(now:float)->void:
	t=now
	# The main print runs underneath. Splicing at the cut avoids seeking an
	# Ogg stream or waiting for the next keyframe at the end of the insert.
	if window and window.stream:
		if not inserted and t>=Cuts[8] and t<Cuts[9]:
			inserted=true
			window.show()
			window.play()
		elif window.visible and t>=Cuts[9]:
			window.hide()
			window.stop()
	if tail and t>=48.:tail.select(floori((t-48.)*tail.FPS))
	emulsion.set_shader_parameter("run",t)
	lettering.queue_redraw()

func visible_for(a:float,b:float)->float:
	return smoothstep(a,a+.55,t)*(1.-smoothstep(b-.55,b,t))

func caption(id:String,at:float,until:float,location:Vector2,options:Array)->void:
	var alpha:=visible_for(at,until)
	if alpha<=.001:return
	var part:Array=printed[id]
	var speaker:String=options[part[0]]
	var title:String=Program.CAST[id].titles[part[1]]
	var c:=lettering
	Ink.shade(c,location-Vector2(0,27),Vector2(931.,217.),.6*alpha)
	S.label(c,speaker.to_upper(),location-Vector2(0,65),24,Color(S.BRASS,alpha),725,false,5,.5,.5)
	if id=="plate" and part[1]==1:
		c.draw_set_transform(location,-.032)
		S.label(c,title,Vector2(0,12.),46,Color(S.LIGHT,alpha),530,true,0,.5,.82)
		c.draw_set_transform(Vector2.ZERO)
	else:
		S.label(c,title,location+Vector2(0,11.),46,Color(S.LIGHT,alpha),575,true,0,.5,.84)

func captions()->void:
	var c:=lettering
	if tail and t>=48.:
		tail.project(c,t-48.)
		return
	var centre:=Vector2(960.,540.)
	var gold:=S.BRASS
	var ivory:=S.LIGHT
	var fade:=visible_for(.41,5.37)
	if fade>.0:
		Ink.shade(c,centre,Vector2(987,678),.44*fade)
		S.label(c,"ЛЕНИНОГОРСК",centre-Vector2(0,122),34,Color(gold,fade),680,false,11,.5,.39)
		S.label(c,"Август",centre+Vector2(0,61),172,Color(ivory,fade),555,true,0,.5,.4)
		S.label(c,"27   VIII   1996",centre+Vector2(0,160),35,Color(ivory,fade),625,false,6,.5,.51)
	caption("plate",5.74,9.,Vector2(960.,894.),["Из альбома Лиды","Из писем Рината"])
	caption("echo",17.56,21.98,Vector2(960.,926.),["По сценарию Ильдара","Из тетради Аси"])
	caption("ticket",26.64,30.96,Vector2(960.,906.),["С обратной стороны телеграммы","Из писем домой"])
	caption("beacon",35.56,40.93,Vector2(960.,905.),["Маршрут по дворам","По карте Насимы"])
	var goodbye:=visible_for(41.55,47.73)
	if goodbye>.0:
		c.draw_rect(Rect2(Vector2.ZERO,size),Color(S.NIGHT,goodbye*.41))
		S.label(c,"А потом зрители вышли во двор",centre-Vector2(0,27),62,Color(ivory,goodbye),540,true,0,.5,.61)
		S.label(c,"и долго не уносили стулья.",centre+Vector2(0,65),62,Color(ivory,goodbye),540,true,0,.5,.61)
		var bar:=centre+Vector2(0,165)
		S.rule(c,bar-Vector2(133,0),bar-Vector2(24,0),Color(gold,goodbye),2.)
		S.diamond(c,bar,8.,Color(gold,goodbye))
		S.rule(c,bar+Vector2(133,0),bar+Vector2(24,0),Color(gold,goodbye),2.)
	for cut:float in Cuts:
		if absf(t-cut)<.092:
			var a:=.17*(1.-absf(t-cut)/.092)
			c.draw_rect(Rect2(Vector2.ZERO,size),Color("e88042",a))
