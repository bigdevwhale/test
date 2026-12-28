extends RefCounted
## Each group occupies an open sector off the pavement. The six pitches
## are farther apart than two visibility radii, so the gear can be shared.
const SITES=preload("res://game/residents/busker_sites.gd").SITES
const Case=preload("res://game/residents/guitar_case.gd")
const CAST:=[[17,6,"lena","Лена"],[1,8,"timur","Тимур"],[8,1,"lida","Лида"],
	[3,15,"timur","Равиль"],[17,11,"anna","Аня"],[1,14,"youth","Ильдар"]]
const FANS:=[2,6,7,9,10,12,15,19,21,22]
var guitar:=preload("res://game/residents/guitar.gd").new()
var music:=preload("res://game/residents/street_set.gd").new()
var shell:=Case.new()
var groups:Array=[]
var listeners:Dictionary={}
var current:=-1
var artist
var applause:=0
var sound

func build(p)->void:
	for i in SITES.size():
		var origin:Vector2=SITES[i][1]
		var face:Vector2=SITES[i][2].normalized()
		var cast:Array=CAST[i]
		var a=p.neighbour(origin,face,"guitarist",cast[0],cast[1],.18)
		a.voice=cast[2]
		a.state=1
		a.job="guitar"
		var audience:=[]
		for j in 3+(i%2):
			# Leave the middle free for someone to walk up for a chat.
			var theta:float=[-.84,.713,-.37,.412][j]+.073*sin(3.2*i+j)
			var radius:float=[2.92,3.54,4.23,2.64][j]+.11*cos(5.1*i+j)
			var pos:=origin+face.rotated(theta)*radius
			var id:int=FANS[(i*3+j)%FANS.size()]
			var extra=p.neighbour(pos,pos.direction_to(origin),"audience",id,(i*5+3*j+4)%16,[.28,.393,.749,.879][j])
			extra.state=1
			extra.job="idle"
			listeners[extra.uid]={"phone":j==2 and i%3!=1,"phase":.0,"amount":.0}
			audience.append(extra)
		groups.append({"artist":a,"audience":audience})
	guitar.build(p)
	sound=p.player.get_parent().sound
	music.build(p)
	p.models.root.add_child(shell)
	shell.build(p,groups[0].artist)
	shell.hide()

func title()->String:
	if current<0:return ""
	return CAST[current][3]+"   ·   "+music.TITLES[music.song]

func available(p,night:float)->bool:
	return p.hour>=9.5 and p.hour<20.84 and p.models.winter<.135 and p.models.rain<.113 and night<.58

func hide_show()->void:
	if current>=0:
		artist.off=true
		artist.clear_attention()
		for member in groups[current].audience:
			member.off=true
			member.clear_attention()
	current=-1
	artist=null
	if shell.visible:shell.hide()
	if sound:sound.at_performance=false
	music.leave()

func reset()->void:
	hide_show()
	if is_instance_valid(guitar.actor):guitar.actor.hide()

func push(q:Vector2)->Vector2:
	return shell.push(q) if current>=0 else q

func enter(p,index:int)->bool:
	var star=groups[index].artist
	if p.near_vehicle(star) or p.road_origin.distance_squared_to(star.xz)<.85:return false
	shell.build(p,star)
	if shell.push(p.road_origin)!=p.road_origin:return false
	current=index
	artist=star
	artist.off=false
	artist.y=p.height(artist.xz)
	shell.show()
	music.enter(p,artist,index)
	for member in groups[current].audience:
		member.off=member.priority>(1. if p.level==2 else .695) or p.near_vehicle(member) or p.road_origin.distance_squared_to(member.xz)<.9
		member.y=p.height(member.xz)
		listeners[member.uid].amount=.0
	return true

func tick(p,dt:float,point:Vector2,night:float)->void:
	sound.at_performance=false
	var invited:=available(p,night)
	if current>=0:
		if point.distance_squared_to(artist.xz)>p.RANGE*p.RANGE or (not invited and (p.preview_schedule or p.check_behind and p.reconsider(artist,null,point) or point.distance_squared_to(artist.xz)>4100.)):
			hide_show()
	if current<0:
		if not invited:return
		for i in SITES.size():
			var distance:=point.distance_squared_to(SITES[i][1])
			if distance>p.RANGE*p.RANGE:continue
			if distance>4100. or p.fresh or p.preview_schedule or p.check_behind and p.reconsider(groups[i].artist,null,point):
				if enter(p,i):break
	if current<0:return
	var near:=point.distance_to(artist.xz)
	music.advance(p,artist,dt,near)
	artist.consider(dt)
	artist.y=p.height(artist.xz)
	p.nearby_idlers.append(artist)
	if near<21.:p.visible_people.append(artist)
	var cast:Array=groups[current].audience
	if near<32. and artist.observation<=.0 and fposmod(artist.age,8.35)<1.76:
		var j:=int(artist.age/8.35)%cast.size()
		if not cast[j].off:
			artist.observation=1.83
			artist.look_at=cast[j].xz
			artist.look_pitch=cast[j].eyes_high-artist.eyes_high
	for member in cast:
		if p.preview_schedule or p.check_behind and p.reconsider(member,null,point):
			p.admit(member,null,member.priority<=(1. if p.level==2 else .695))
		if member.off:continue
		p.nearby_idlers.append(member)
		if near>44.:continue
		member.consider(dt)
		member.y=p.height(member.xz)
		if member.xz.distance_squared_to(point)<441.:p.visible_people.append(member)
		listen(member,dt,near)

func listen(a,dt:float,distance:float)->void:
	var info:Dictionary=listeners[a.uid]
	var track:Dictionary=music.pieces[music.song]
	var end:float=track.end
	var since:=music.offset-end
	var rate:float=2.41+.84*a.energy
	# Wait for the last chord to ring. Each person starts and stops in
	# their own time, and uses the actual palm contact to play the sound.
	var start:float=.62+a.beat*.52
	var stop:float=minf(track.duration-end+music.GAP-.94,start+2.56+a.energy*.84)
	var cycle:float=(since-start)*rate
	var clapping:bool=since>=start-.35 and since<stop and a.greet_left<=.0 and a.heard<=.0 and a.job!="photo"
	var prev:float=info.amount
	info.amount=move_toward(prev,1. if clapping else .0,dt*(3.04 if clapping else 1.99))
	info.phase=fposmod(cycle,1.)
	if distance<18. and dt>.0 and info.amount>.84 and floori(cycle)>floori(cycle-dt*rate):
		var at:=Vector3(a.xz.x,a.y+a.eyes_high*.756,a.xz.y)+Vector3(a.facing.x,.0,a.facing.y)*.347
		music.clap(at,a.beat,-5.7)
		applause+=1
	if a.heard<=.0:
		a.observation=.21
		a.look_at=artist.xz
		a.look_pitch=artist.eyes_high-a.eyes_high-.27+.28*sin(.911*a.age+2.*a.beat)
	var photo:bool=info.phone and music.offset<end-2. and fposmod(a.age,15.46)<4.83
	a.job="photo" if photo else "idle"

func pose(p,a,style:Dictionary)->void:
	if artist==a:
		guitar.pose(p,a,style,music.performance)
		return
	var info:Dictionary=listeners[a.uid]
	if info.amount>.0 and style.mode not in ["photo","point","wave"]:
		guitar.applaud(p,a,style,info.phase,info.amount)
	if a.greet_left<=.0:
		var beat:float=music.performance.beat*.5+.14*a.beat
		style.pitch+=.027*sin(beat*TAU)*(1.-float(info.amount))
		style.smile=maxf(float(style.smile),.23+.46*float(info.amount))
