extends RefCounted
## A small preview tucked into the bottom edge of the photo while making a cut.
const S=preload("res://game/ui/summer.gd")
const Program=preload("res://game/stories/program.gd")
const Stars=preload("res://game/stories/beacon/signals.gd")
const FX=preload("res://game/stories/effects.gd")
var preview:AudioStreamPlayer
var variant:=-1
var tracks:=[]
var levels:=[]
var clock:=.0

func attach(page:Control)->void:
	if preview:return
	preview=AudioStreamPlayer.new()
	page.add_child(preview)
	preview.bus="World"
	for i in 2:
		var stream:=FX.echo_track(i==1)
		tracks.append(stream)
		var samples:=PackedFloat32Array()
		var data:=stream.data if stream else PackedByteArray()
		var count:=data.size()/2
		for k in 98:
			var start:=count*k/98
			var end:=count*(k+1)/98
			var peak:=.0
			for s in range(start,end,5):peak=maxf(peak,absf(float(data.decode_s16(s*2)))/32768.)
			samples.append(pow(peak,.52))
		levels.append(samples)

func reset()->void:
	variant=-1
	clock=.0
	if preview:preview.stop()

func listen(index:int)->void:
	if not preview:return
	var stop:=preview.playing and variant==index
	reset()
	if stop:return
	variant=index
	preview.stream=tracks[index]
	preview.volume_db=-3. if index==1 else -6.
	preview.play()

func tick(dt:float,index:int)->void:
	clock+=dt
	if preview and preview.playing and variant!=index:reset()

func paint(c:Control,id:String,index:int,p:Vector2)->void:
	c.draw_set_transform(p+Vector2(12.,131.),.038)
	var r:=Rect2(-257.,-45.,514.,90.)
	var shade:=Color(S.NIGHT,.91)
	c.draw_rect(Rect2(r.position+Vector2(6,7),r.size),Color(S.NIGHT,.5))
	c.draw_rect(r,shade)
	match id:
		"plate":
			var line:String=Program.CAST.plate.titles[index]
			for i in 2:
				for j in 26:c.draw_rect(Rect2(-250.+j*19.5,-39.+i*72.,11.,6.),Color("ebcc95"))
			if index==1:
				c.draw_rect(Rect2(-227,-24,454,48),S.PAPER)
				S.label(c,line,Vector2(0,8),22,Color("223243"),550,true,0,.5)
			else:S.label(c,line,Vector2(0,10),28,S.LIGHT,560,true,0,.5)
		"echo":
			var t:=.0
			if preview and preview.playing:t=preview.get_playback_position()/preview.stream.get_length()
			if levels.size()>index:
				for i in 98:
					var h:float=1.6+37.*levels[index][i]
					var x:=i*4.86-237.
					var tint:=S.BRASS if i/98.<=t else S.GREEN
					c.draw_line(Vector2(x,-h),Vector2(x,h),tint,2.4,true)
				if t>.0:c.draw_line(Vector2(476.*t-237.,-34),Vector2(476.*t-237.,34),S.BRASS,2.)
		"beacon":
			for i in 7:
				var at:=Vector2(i*65.-194.,0.)
				if index==1:at.y=174.*(Stars.DIPPER[i].y-.236)
				if index==0 and i!=3:continue
				var glow:=.5+.5*sin(clock*2.7-i*.81)
				c.draw_circle(at,17.+glow*4.,Color(S.BRASS,.13),true,-1,true)
				c.draw_circle(at,9.+glow*1.5,Color(S.BRASS,.51),true,-1,true)
				S.diamond(c,at,6.,S.LIGHT)
		"ticket":
			c.draw_rect(r,S.PAPER)
			var red:=Color("99412e")
			c.draw_rect(r.grow(-6.),red,false,1.3,true)
			S.label(c,"Для соседей" if index==0 else "Нине Сафиной",Vector2(-218,11),28,S.INK,540,true)
			c.draw_set_transform(p+Vector2(169.,132.),-.045)
			c.draw_rect(Rect2(-74,-25,148,50),red,false,2.5,true)
			S.label(c,"ВСЛУХ" if index==0 else "ЛИЧНО",Vector2(0,9),23,red,750,false,3,.5)
	c.draw_set_transform(Vector2.ZERO)
