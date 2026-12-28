extends "res://tests/residents.gd"
## Walk-up tests use real town heights, passability and line of sight.
## Run with -- shots=encounters. No writes to the player's album or save.
func paintings()->void:
	var artists=p.painters
	for i in artists.SITES.size():
		var card:Dictionary=artists.info_at(i)
		var pin:Vector2=artists.SITES[i][1]
		for row in p.social.tips.Atlas.PLACES:
			if row[0]==card.title:pin=Vector2(row[1],row[2])
		snap(pin)
		step(11)
		var a=null
		for who in p.idlers:
			if who.uid==card.uid:a=who
		test(a!=null and not a.off and a.state>0 and a.uid in artists.active,"outdoor artist at "+card.title)
		if not a:continue
		print("Sketch ",card.title," uid ",a.uid," position ",a.xz," on ",not a.off," state ",a.state," gap to map ",a.xz.distance_to(pin))
		if a.off:continue
		test(card.title in g.sketches or a.voice==card.voice,"voice of artist")
		test(a.xz.distance_to(pin)<12. and p.passable(a.xz,a.y),"find artist near pin")
		var at:=Vector3(a.xz.x,a.y,a.xz.y)
		var basis:=Basis(Vector3.UP,a.home)
		var target:=at+basis*Vector3(-.2,1.285,.46)
		var eye:=at+basis*Vector3(-1.32,1.56,-1.69)
		if visible:
			stand(Town.v2(eye),target)
			w.cam.global_position=eye
			look(target)
			w.cam.fov=49.
			hud.root.hide()
			step(23)
			await show("painting_"+str(i))
			w.cam.fov=w.fov
			hud.root.show()
		var q:Vector2=artists.easels[a.uid][0]
		test(artists.push(q).distance_to(q)>.24,"solid easel")
		test(approach(a,2.52,1.097) or approach(a,2.13,-1.411),"able to address artist")
		if p.social.focus(p,w.cam.global_position,-w.cam.global_basis.z)!=a:continue
		step(6)
		look(p.social.head(a))
		key(KEY_V)
		step(9)
		test(p.social.speaker==a and a.speak_for>.0,"artist reacts")
		test(g.sketches.has(card.title) and p.social.show_sketch==i and p.social.sounded=="art%d"%i,"spoken story and saved sketch")
		test(card.texture!=null and p.social.overlay.caption.text==card.comment,"painted view and caption agree")
		if i in [0,2,4]:await show("artist_"+str(i))
		if i==0 and visible:
			look(p.social.head(a)-Vector3.UP*.054)
			hud.root.hide()
			w.cam.fov=17.
			var widest:=.0
			for k in 43:
				step(1,.02)
				widest=maxf(widest,a.mouth.x)
				if a.mouth.x>.68:break
			test(widest>.34,"open vowel")
			await show("speech")
			var pause:=1.
			for k in 93:
				step(1,.02)
				pause=minf(pause,a.mouth.x)
				if a.mouth.x<.06:break
			test(pause<.21,"lips settle between words")
			await show("between_words")
			w.cam.fov=w.fov
			hud.root.show()
		if i==0 or i==artists.SITES.size()-1:
			key(KEY_J)
			var journal=hud.sheet.get_child(-1)
			test(hud.kind=="notes" and journal.gallery and journal.picture_index==i,"open a new sketch")
			await show("collection_"+str(i))
			var picture:TextureRect=journal.body.find_child("Canvas",true,false)
			test(picture!=null and picture.size==Vector2(621,414) and picture.get_parent().get_global_rect().encloses(picture.get_global_rect()),"framed sketch within panel")
			if i==0:
				journal.choose_sketch(1)
				test(not g.sketches.has("Маяк"),"looking up a place does not collect it")
				await show("missing_view")
				journal.guide_to_art(false)
				test(p.social.tips.active=="Маяк" and w.active,"route to another artist")
			else:key(KEY_J)
	sky(3.)
	snap(artists.SITES[0][1]+Vector2(7,0))
	step(5)
	test(artists.active.is_empty(),"no one paints at night")
	sky(16.,1,5)
	snap(artists.SITES[0][1]+Vector2(7,0))
	step(5)
	test(artists.active.is_empty(),"canvas put away in rain")
	sky(15.27)
	snap(artists.SITES[0][1]+Vector2(7,0))
	step(5)
	test(not artists.active.is_empty(),"artist returns")
	p.level=0
	step(1)
	test(artists.active.is_empty(),"hide easels with crowd")
	p.level=2

func map_pin()->void:
	var advice=p.social.tips
	var before:Dictionary=advice.saved.duplicate()
	snap(Vector2(292.,299.))
	step(4)
	var pos:=w.position
	var entry:Dictionary=advice.Atlas.as_place("Моя точка",Vector2(589.,86.),.0,.0)
	key(KEY_M)
	var picker=hud.picker
	picker.choose(entry,true)
	test(picker.route.visible and not picker.route.disabled,"mark button")
	await show("my_pin")
	picker.mark()
	test(w.position==pos and hud.kind=="" and not w.suspended,"mark without a jump")
	test(advice.active==entry.title and advice.pin and before==advice.saved,"separate from tips")
	var model=load("res://game/residents/tips.gd").new()
	model.setup(g.world,advice.saved)
	model.restore_pin(JSON.parse_string(JSON.stringify(advice.checkpoint())))
	test(model.active==advice.active and model.track==advice.track,"remember a map pin")
	model.restore_pin({"x":12,"z":1.e27,"title":"oops"})
	test(model.active==advice.active,"skip a damaged value")
	key(KEY_J)
	key(KEY_J)
	key(KEY_M)
	test(hud.picker.data.title==entry.title and hud.picker.route.text=="Убрать метку","show saved marker")
	hud.picker.mark()
	test(advice.active.is_empty() and not advice.pin,"unpin without travel")
	advice.waypoint(entry.title,entry.point)
	test(advice.visit(entry.point)==entry.title and advice.active.is_empty(),"waypoint reached")
	test(advice.saved==before,"no invented conversations")
	var park:="Парк Юбилейный"
	advice.waypoint(park,Vector2(574.68,1111.34))
	var original:Vector2=advice.track
	g.town.festive.update(1.,.0)
	advice.seasonal_entrance(w)
	test(advice.track.distance_to(original)>10.,"winter meeting point moves")
	key(KEY_M)
	test(hud.picker.route.text=="Убрать метку" and advice.points_to(park,hud.picker.data.point),"remove a summer pin in the winter")
	key(KEY_M)
	g.town.festive.update(.0,.0)
	advice.seasonal_entrance(w)
	test(advice.track.distance_to(original)<1.,"summer entrance restored")
	key(KEY_M)
	hud.picker.mark()
	test(advice.active.is_empty(),"clear park route")


func trading()->void:
	var market=p.market
	var photographed:={}
	var spoken:={}
	var exchanged:={}
	var visited:={}
	sky(14.5)
	for stall in market.stalls:
		var main:bool=stall.id in [0,6,8,9]
		var q:Vector2=stall.spot(-4.415 if stall.kind=="fruit" else -3.05,.64)
		var focus:Vector2=stall.spot(.0,.52)
		var target:=Vector3(focus.x,p.height(focus)+1.08,focus.y)
		snap(q)
		stand(q,target)
		w.cam.fov=49.
		step(4)
		print("Market ",stall.id," ",stall.kind," state ",stall.state," active ",stall.open," visitors ",stall.people.size()," at ",stall.pos)
		test(stall.open and stall.state>0,"stall open %d"%stall.id)
		if not stall.open:continue
		for member in stall.people:
			test(not member.a.off and p.passable(member.a.xz,member.a.y),"visitor in a clear spot %d"%member.a.uid)
		if not main:continue
		if stall.kind=="flowers":
			q=stall.spot(-2.067,-1.418)
			stand(q,target+Vector3.UP*.1)
			w.cam.fov=43.
		test(p.social.clear_path(w.cam.global_position,p.social.head(stall.seller.a)),"unobstructed counter "+stall.kind)
		var n:int=stall.completed
		var best:=INF
		var began:=false
		for j in 768:
			step(1,.0625)
			if market.dialogue(stall.seller.a.uid) and not began:
				began=true
				print("Open dialogue ",stall.kind," seller ",stall.seller.a.voice," customer ",stall.seller.a.other.voice," quiet ",p.social.quiet," cooldown ",stall.seller.a.response," at t ",j*.0625)
			if p.social.speaker and market.site(p.social.speaker.uid)==stall.id:
				var heard:String=p.social.sounded
				if heard.begins_with("sell"):spoken[stall.kind]=heard
				if heard.begins_with("buy") or heard in ["thanks","yes"]:exchanged[stall.kind]=heard
			for member in stall.people:
				var a=member.a
				for other in stall.people:
					if member==other:continue
					best=minf(best,a.xz.distance_to(other.a.xz))
			if not photographed.has(stall.kind) and stall.time>.747:
				photographed[stall.kind]=true
				if visible:
					hud.root.hide()
					await show("market_"+stall.kind)
					hud.root.show()
			if stall.completed>n and j>50 and exchanged.has(stall.kind):break
		print("Market ",stall.id," purchases ",stall.completed-n," minimum ",best)
		test(best>.59 and stall.completed>n,"service and spacing "+stall.kind)
		if stall.completed>n:visited[stall.kind]=true
		var seller=stall.seller.a
		var approached:=approach(seller,2.01,-1.34) or approach(seller,2.38,1.14)
		test(approached,"walk up to vendor "+stall.kind)
		if approached:
			p.social.locked=.0
			key(KEY_V)
			test(p.social.speaker==seller and seller.greet_left>.0,"greet merchant")
		w.cam.fov=w.fov
	print("Conversations ",spoken," answers ",exchanged," service ",visited)
	test(visited.size()==4,"all kinds of market stalls")
	test(spoken.size()==4 and exchanged.size()==4,"a complete exchange at every type of stall")
	sky(2.4)
	snap(market.stalls[0].pos+Vector2(7.,.0))
	step(5)
	test(market.active==0,"shops closed overnight")
	sky(15.7)

func maintenance()->void:
	var kept=p.keepers
	var ready:=[]
	var missing:=[]
	var first=-1
	sky(9.73)
	for i in kept.SITES.size():
		var origin:Vector2=kept.SITES[i][1]
		snap(origin+Vector2(7.,-4.))
		step(4)
		var data:Dictionary=kept.catalog[i]
		var worker=null
		for a in p.idlers:
			if a.uid==data.uid:worker=a
		if not worker or worker.uid not in kept.active:
			missing.append(i)
			continue
		ready.append(i)
		test(worker.state>0 and not worker.off and p.passable(worker.xz,worker.y),"accessible worker "+str(i))
		var pose=kept.work[worker.uid]
		test(not pose.snow and worker.anim.mode=="keeper","dry pavement")
		if i not in [0,1,3,4,9,11,12,13]:continue
		if first<0:first=i
		var q:=Vector2.INF
		var f:Vector2=worker.xz+worker.facing*.28
		for side in ([-1.,1.,.0] if i==1 else [1.,-1.,.0]):
			var at:Vector2=worker.xz+worker.facing*2.7+worker.facing.orthogonal()*1.84*side
			var y:float=p.height(at)
			if not p.passable(at,y):continue
			if not p.social.clear_path(Vector3(at.x,y+1.62,at.y),p.social.head(worker)):continue
			q=at
			break
		test(q.is_finite(),"clear view of worker "+str(i))
		if not q.is_finite():continue
		stand(q,Vector3(f.x,worker.y+.91,f.y))
		w.cam.fov=49.
		step(7)
		hud.root.hide()
		await show("sweep_"+str(i))
		hud.root.show()
		if approach(worker,2.41,.7):
			var before:float=pose.elapsed
			key(KEY_V)
			step(10)
			test(p.social.speaker==worker and pose.attention>.95,"keeper acknowledges greeting")
			test(absf(pose.elapsed-before)<.002,"stop tool before greeting")
			if i==3:await show("good_morning")
		w.cam.fov=w.fov
	print("Keepers ",ready," missing ",missing)
	test(ready.size()==kept.SITES.size() and first>=0,"keepers around town")
	if first<0:return
	var spot:Dictionary=kept.catalog[first]
	sky(11.57,3,1)
	snap(spot.position+Vector2(6.,3.))
	step(5)
	var a=null
	for who in p.idlers:
		if who.uid==spot.uid:a=who
	test(a and not a.off and kept.work[a.uid].snow,"shovel instead of brush")
	if a and not a.off:
		var q:Vector2=a.xz+a.facing*3.23+a.facing.orthogonal()*1.7
		var f:Vector2=a.xz+a.facing*.42
		stand(q,Vector3(f.x,a.y+.92,f.y))
		w.cam.fov=46.
		step(18)
		hud.root.hide()
		test(p.social.moments.find(p,w.cam).get("id","")=="snow","shovelling snow in the album")
		await show("shovel")
		hud.root.show()
		w.cam.fov=w.fov
	sky(1.7)
	snap(spot.position+Vector2(6.,3.))
	step(5)
	test(kept.active.is_empty(),"no late-night sweeping")
	sky(16.7)

func photographs()->void:
	var album=p.social.moments
	sky(15.7)
	snap(p.painters.SITES[0][1]+Vector2(6.,3.))
	step(9)
	var who=null
	for a in p.nearby_idlers:
		if a.role=="painter" and not a.off:who=a
	test(who!=null,"subject in park")
	if not who:return
	var before:Dictionary=album.progress.duplicate()
	for i in album.SUBJECTS.size():
		var place:Dictionary=album.site(i)
		test(place.point.is_finite() and place.title!="","locate "+album.SUBJECTS[i][0])
	var q:Vector2=who.xz+who.facing*3.7+who.facing.orthogonal()*.97
	var point:Vector3=p.social.head(who)-Vector3.UP*.314
	stand(q,point)
	w.cam.fov=30.
	w.zoom=1.
	step(9)
	look(point)
	var framed:Dictionary=album.find(p,w.cam)
	test(framed.get("id","")=="paint" and p.social.overlay.frame_hint.visible,"identify a real artist in view")
	look(w.cam.global_position+Vector3(.1,2.1,-.12))
	step(4)
	test(not p.social.overlay.frame_hint.visible and album.find(p,w.cam).is_empty(),"no photograph behind camera")
	look(point)
	step(7)
	await show("compose")
	if visible:
		# Swing the camera into position between the input and the actual
		# exposure. The picture must be classified from the drawn frame.
		look(w.cam.global_position+Vector3(.1,2.1,-.12))
		key(KEY_Q)
		test(hud.kind=="activities","open quick menu for F2")
		key(KEY_F2)
		look(point)
		key(KEY_J)
		test(hud.kind=="" and g.grabbing,"the notebook cannot cover the picture")
		for frame in 7:await g.get_tree().process_frame
		test(hud.kind=="notes" and not g.grabbing,"open notebook after F2")
	else:
		var proof:=Image.create(320,180,false,Image.FORMAT_RGB8)
		album.save(framed,proof,Town.v2(w.position),g.sky.hour)
		key(KEY_J)
	test(album.progress.has("paint") and album.recent==album.index_of("paint") and not g.capturing,"F2 captured the photograph")
	var journal=hud.sheet.get_child(-1)
	test(hud.kind=="notes" and journal.photos and journal.photo_index==album.recent,"new photograph opens in journal")
	await show("photo_book")
	var image:TextureRect=journal.body.find_child("Photograph",true,false)
	test(image!=null and image.get_parent().get_global_rect().encloses(image.get_global_rect()),"photograph fits its border")
	journal.choose_photo(album.index_of("chess"))
	test(journal.photo_target().title=="Шахматный павильон","find the chess tables")
	await show("extra_page")
	journal.choose_photo(0)
	await show("photo_hint")
	journal.guide_to_photo(false)
	test(w.active and p.social.tips.active=="Колесо обозрения","walk to a new subject")
	test(not before.has("paint") and album.progress.size()==before.size()+1,"one memory for a photo")
	w.zoom=.0
	w.cam.fov=w.fov
	p.social.tips.follow("")
	album.reset()

func drive_guide()->void:
	var advice=p.social.tips
	var outing=g.outing
	var route=outing.route
	var guide=outing.guide
	snap(Vector2(292.,299.))
	sky(16.7)
	step(6)
	key(KEY_H)
	test(not hud.root.visible,"quiet promenade")
	key(KEY_C)
	key(KEY_H)
	outing.update(.25)
	test(hud.root.visible and not outing.hidden and outing.gauge.visible,"recover HUD while driving")
	test(outing.drive.active,"car for guided drive")
	if not outing.drive.active:return
	var pos:=w.position
	var reached:=0
	var sites:=0
	var unavailable:=[]
	var times:=[]
	var pending:Dictionary=advice.points.duplicate()
	for row in advice.Atlas.PLACES:pending[row[0]]=Vector2(row[1],row[2])
	for title:String in pending:
		sites+=1
		advice.waypoint(title,pending[title])
		var start:=Time.get_ticks_usec()
		outing.navigate(.15)
		times.append((Time.get_ticks_usec()-start)*.001)
		if route.state=="unavailable":
			unavailable.append(title+"   "+str(route.reason))
			continue
		reached+=1
		test(route.park_at.is_finite() and route.distance>=.0 and route.walk>=.0,"route distances "+title)
		test(route.state=="park" or route.path.size()>=2 and route.park_at.distance_to(route.path[-1])<.63,"park at end of road")
		test(guide.visible and guide.destination.text==title and w.position==pos,"route without jumping")
	times.sort()
	print("Guidance ",reached,"/",sites," from ",pos," missing ",unavailable," median ",times[times.size()/2]," ms max ",times[-1])
	test(reached>=sites-4,"coverage of landmarks")
	for i in [0,1,6]:
		var site:String=p.painters.SITES[i][0]
		advice.waypoint(site,pending[site])
		outing.update(.25)
		step(3)
		test(route.state=="road" and guide.visible and not p.social.overlay.compass.visible,"car guidance "+site)
		if i==0:
			test(route.walk>100.,"approach a place inside the park on foot")
			await show("drive_route")
			key(KEY_M)
			test(hud.picker.map.driving_line.size()==route.path.size(),"map road overlay")
			await show("route_map")
			key(KEY_M)
			key(KEY_TAB)
			outing.update(.25)
		if i==1:
			await show("drive_cabin")
			key(KEY_M)
			hud.picker.choose(advice.Atlas.as_place("Прогулка",pending["Колесо обозрения"],.0,.0),true)
			test(hud.picker.route.text=="Проложить путь","car UI on a map")
			hud.picker.mark()
			outing.update(.18)
			test(route.state=="road" and guide.destination.text=="Прогулка" and w.position==pos,"update car route from map")
	# In the paused notebook an old route is still on the windshield.
	# Opening the map via a different suggestion must replace the line now.
	var previous:Vector2=route.park_at
	advice.saved["Колесо обозрения"]=false
	key(KEY_J)
	var journal=hud.sheet.get_child(-1)
	journal.picked="Колесо обозрения"
	journal.map_entry()
	test(hud.kind=="map" and hud.picker.data.title==advice.active,"map opened by a suggestion")
	test(route.park_at!=previous and route.state=="road","new destination while paused")
	test(hud.picker.map.driving_line==route.path,"updated line while paused")
	key(KEY_M)
	advice.waypoint("Вне карты",Vector2(20000,20000))
	outing.update(.21)
	test(route.state=="unavailable" and route.path.is_empty() and not guide.direction.text.is_empty(),"no phantom road")
	advice.waypoint("Рядом",Town.v2(pos))
	outing.update(.25)
	test(route.state=="park" and guide.visible,"park message")
	outing.drive.speed=8.5
	step(1)
	test(advice.active=="Рядом","keep directions when passing at speed")
	outing.drive.speed=.0
	step(1)
	test(advice.active=="","visit a pin after stopping")
	advice.waypoint("Маяк",pending["Маяк"])
	outing.update(.25)
	key(KEY_C)
	step(6)
	test(outing.mode=="" and route.state=="" and not guide.visible and p.social.overlay.compass.visible,"on foot after driving")
	advice.follow("")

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
	sky(15.7)
	await paintings()
	await map_pin()
	await trading()
	await maintenance()
	await photographs()
	await drive_guide()
	g.staging=false
	print("ENCOUNTERS ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)
