extends "res://tests/residents.gd"
## Play through the actual input path, including a hand-off to a visitor.
## Both tests share the city, its traffic, walkers, animals, sound and HUD.
var images:={}
var lawns:=[]
var completed:=[]
var throws:=0
var greeted:=0
var returned:=0
var layers:={}
var errors:=[]
var dog_near:=INF

func record(label:String)->void:
	if not visible or images.get(label,false):return
	images[label]=true
	await show(label)

func pavilion()->void:
	var chess=p.chess
	sky(14.4)
	snap(Vector2(620.7,108.28))
	step(4)
	test(chess.people.size()==4 and chess.benches.size()==4,"two pairs in the pavilion")
	var seated:=0
	for i in chess.people.size():
		var a=chess.people[i]
		var bench:Vector2=chess.benches[i]
		print("Stool ",i," ",bench," state ",a.state," seated ",a.sit," off ",a.off," height ",p.height(bench)," expected ",a.y)
		test(a.state>0 and not a.off and a.seat and a.sit>.97,"seat "+str(i))
		test(chess.occupied(bench),"already occupied "+str(i))
		if a.state<0 or a.off:continue
		seated+=1
		test(a in p.nearby_idlers and a in p.visible_people and a.other and not a.other.off,"sitting together")
		test(a.role=="chess" and a.anim.mode=="chess","chess pose")
	test(seated==4 and chess.kits.size()==2,"piece sets match players")
	if seated<4:return
	var free:={}
	var used:={}
	for bench in w.world.d.benches:
		var at:=Vector2(bench.x,bench.z)
		if at.distance_to(Vector2(624,113))>6.04 or not bench.get("custom",false):continue
		if not chess.occupied(at):free=bench
		else:used=bench
	test(not free.is_empty() and not used.is_empty(),"player has a seat")
	hud.root.hide()
	for i in 2:
		var tr:Transform3D=chess.tables[i]
		var signum:float=-1. if i==0 else 1.
		var q:=Town.v2(tr*Vector3(signum*3.23,.0,.514))
		var aim:=tr*Vector3(.0,1.04,.0)
		stand(q,aim)
		w.cam.fov=52.
		test(p.social.moments.find(p,w.cam).get("id","")=="chess","photograph the match")
		var game=chess.games[i]
		var progress:int=game.ply
		for j in 271:
			step(1,.069)
			if game.phase=="move" and game.elapsed>.46*game.span and game.elapsed<.57*game.span:
				await record("pavilion_%d"%i)
				if i==0 and not images.get("knight",false):
					stand(Town.v2(tr*Vector3(signum*1.418,.0,.282)),tr*Vector3(.0,.92,.0))
					w.cam.fov=42.
					await record("knight")
					stand(q,aim)
					w.cam.fov=52.
			if game.ply!=progress:break
		test(game.ply!=progress,"players moved the pieces on table "+str(i))
		var a=chess.people[i*2]
		test(approach(a,2.24,PI*.5) or approach(a,2.63,1.866),"approach a player from the open side of the table")
		hud.root.show()
		key(KEY_V)
		step(10)
		test(p.social.speaker==a and game.attention[0]>.69,"acknowledge a visitor at the board")
		if i==0:await record("chess_hi")
		hud.root.hide()
		w.cam.fov=w.fov
	if not used.is_empty() and not free.is_empty():
		g.near=used
		key(KEY_E)
		test(w.seat.is_empty(),"do not sit on a chess player")
		g.near=free
		key(KEY_E)
		test(w.seat==free,"sit beside a game")
		if not w.seat.is_empty():w.stand()
		p.level=0
		step(2)
		test(chess.kits.is_empty() and not chess.occupied(chess.benches[0]),"tables free when residents off")
		# A seated player who changes density keeps the same stool.
		w.sit(used)
		p.level=2
		step(5)
		test(not chess.occupied(Vector2(used.x,used.z)),"do not replace sitting player with an NPC")
		w.stand()
	sky(1.7)
	snap(Vector2(620.7,108.28))
	step(4)
	test(chess.kits.is_empty(),"quiet pavilion at night")

func aim_at(gm)->Vector3:
	var h:float=gm.pet.model.scale
	return gm.pet.model.body.global_position+Vector3.UP*(.83*h)

func throw_test(game)->void:
	var start:Vector2=game.owner+game.aim*.48+game.aim.orthogonal()*minf(2.94,game.radius*.44)
	snap(start)
	step(3)
	var id:int=game.id
	print("Lawn ",id," ",game.center," state ",game.state," running ",game.running," party ",game.a.uid)
	if not game.running or not game.pet:return
	lawns.append(id)
	var initial:int=game.rounds
	var requested:=false
	var offered:=false
	var reply:=false
	var thrown:=false
	var visible_pet:=false
	var round_stages:={}
	hud.root.show()
	w.cam.fov=53.
	for i in 670:
		if not game.running or not game.pet:break
		var pet=game.pet
		var stage:String=game.stage
		round_stages[stage]=true
		var focus:=aim_at(game)
		var d:float=pet.pos.distance_to(Town.v2(w.position))
		dog_near=minf(dog_near,d)
		if not game.ball.visible or not pet.model.body.visible:errors.append([id,i,"missing ball or dog"])
		for b in p.visible_people:
			if not b.off and b!=game.a and b.xz.distance_squared_to(pet.pos)<.5*.5:errors.append([id,i,"contact",b.uid])
		if not reply and p.social.speaker==game.a:
			reply=true
			greeted+=1
		if not offered:look(focus)
		if not requested and i>1 and p.fetch.target(p,w.cam.global_position,-w.cam.global_basis.z)=="fetch":
			test(p.social.moments.find(p,w.cam).get("id","")=="fetch","recognise the retrieving dog")
			key(KEY_V)
			requested=p.fetch.last_uid==game.a.uid and p.fetch.last_action=="fetch"
			if requested:await record("fetch_hi")
		if stage=="windup" and game.time>.26:
			look(p.social.head(game.a)-Vector3.UP*.47)
			await record("windup")
		if stage=="flight" and game.time>.17 and not thrown:
			look(game.position.lerp(focus,.47))
			await record("air")
		if stage=="return" and d<4.2 and d>2.7:
			look(focus)
			await record("back")
			visible_pet=true
		if stage=="visitor" and not offered:
			offered=true
			returned+=1
			var out:Vector2=Town.v2(w.position).direction_to(game.center)
			for angle:float in [PI,2.35,-2.35,1.91,-1.91]:
				var direction:=out.rotated(angle)
				look(w.cam.global_position+Vector3(direction.x,-.52,direction.y))
				if p.fetch.target(p,w.cam.global_position,-w.cam.global_basis.z)=="aim":
					step(3,.067)
					test(not p.social.overlay.action_key.visible,"no throw into a wall")
					await record("aim")
					break
			for turn:float in [.0,.26,-.26,.62,-.62]:
				var dir:=out.rotated(turn)
				look(w.cam.global_position+Vector3(dir.x,-.45,dir.y))
				if p.fetch.target(p,w.cam.global_position,-w.cam.global_basis.z)!="throw":continue
				step(3,.061)
				test(p.social.overlay.shown=="Бросить мяч" and p.social.overlay.action_key.visible,"offer a throw")
				await record("offer")
				key(KEY_V)
				if game.stage=="player_throw":
					thrown=true
					throws+=1
					test(p.fetch.last_uid==game.a.uid and p.fetch.last_action=="throw","right lawn")
					test((game.destination-Town.v2(w.position)).dot(dir)>1.2,"ball follows aim")
					break
		if thrown and stage=="flight" and game.time>.18:await record("toss")
		if game.rounds!=initial:break
		step(1,.064)
	if game.rounds>initial:completed.append(id)
	print("Fetch ",id," ",round_stages.keys()," tossed ",thrown," replied ",reply," returned ",offered," complete ",game.rounds-initial," stage ",game.stage," in frame ",visible_pet)
	for name in round_stages:layers[name]=true
	w.cam.fov=w.fov

func lawns_test()->void:
	sky(12.4)
	for game in p.fetch.games:await throw_test(game)
	test(lawns.size()>=4 and 0 in lawns,"lawns in the real city")
	test(throws>0 and greeted>0 and returned>0,"call, pitch and response")
	test(completed.size()==lawns.size(),"all handlers recover the ball")
	test(errors.is_empty() and dog_near>.51,"dogs have room")
	for stage:String in ["windup","flight","take","return","lower","visitor","player_throw","collect"]:
		test(stage in layers,"observed "+stage)
	if not errors.is_empty():print("Fetch issue ",errors.slice(0,6))
	if not p.fetch.games.is_empty():
		var place:Vector2=p.fetch.games[0].center
		sky(2.2)
		snap(place)
		step(2)
		test(p.fetch.active==0,"quiet at night")
		sky(12.45)
		snap(place+Vector2(2.,2.))
		step(3)
		p.level=0
		step(3)
		test(p.fetch.active==0 and p.pets.dogs.is_empty(),"hide toys and dogs when people are disabled")
		p.level=2

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.pause(false)
	g.staging=true
	p.level=2
	screen_prefix="res://build/visit_"
	await pavilion()
	await lawns_test()
	g.staging=false
	print("GAMES ",lawns," rounds ",completed," throws ",throws," returned ",returned," replies ",greeted," nearest ",dog_near," ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
