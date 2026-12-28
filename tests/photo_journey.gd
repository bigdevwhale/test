extends "res://tests/residents.gd"
## Walk the same suggestions and photographic hints as the notebook. Use
## actual destinations, population selection, weather and bus platforms.
const Atlas=preload("res://game/atlas.gd")
const Safe=preload("res://game/destination.gd")
const Tips=preload("res://game/residents/tips.gd")
const TYPES:={"family":["family","stroller","play"],"wave":["walk","bag","cup","talk","selfie","photo","exercise"],
	"dog":["leash"],"market":["vendor"],"boarding":["wait"],"chat":["talk"],"camera":["photo","selfie","camera"],
	"book":["read"],"snow":["keeper"],"paint":["painter"],"guitar":["guitarist"]}
var misses:=[]
var visits:=0

func recommendations()->void:
	var advice=Tips.new()
	advice.setup(g.world,{})
	var found:=0
	for landmark in Atlas.landmarks(g.world.d.spots):
		var title:String=landmark.title
		if not advice.points.has(title):continue
		found+=1
		advice.saved[title]=false
		advice.follow(title)
		test(advice.track==landmark.point,"map and invitation agree for "+title)
		var dest:=Safe.resolve(w,landmark.point)
		test(dest.is_finite() and advice.visit(dest)==title and advice.active=="","visit "+title)
	test(found==advice.SUGGESTIONS.size(),"every recommendation on the map")
	print("Directions to ",found," sights")
	advice.waypoint("Что в кадре",Vector2(631.,292.),Vector2(634.,294.))
	var pin:=advice.checkpoint()
	advice.follow("")
	advice.restore_pin(pin)
	test(advice.sight==Vector2(634.,294.) and advice.points_to("Что в кадре",Vector2(631.,292.)),"view direction recovered")
	test(not advice.points_to("Что в кадре",Vector2(640.,292.)),"same name, different area")

func nearby(id:String,q:Vector2)->float:
	var best:=INF
	if id=="pigeons":
		for bird_id in p.feeding.nearby:
			for bird in p.feeding.birds.groups[bird_id].birds:best=minf(best,q.distance_to(bird.xz))
		return best
	if id=="cat":
		for pet in p.pets.cats.values():
			if pet.model.body.is_visible_in_tree():best=minf(best,q.distance_to(pet.pos))
		return best
	var candidates:Array=TYPES.get(id,[id])
	for a in p.locals+p.nearby_idlers:
		if a.off:continue
		if id=="rain":
			if a.umbrella<.67:continue
		elif a.role not in candidates:continue
		if id=="snow" and not p.keepers.work[a.uid].snow:continue
		if id=="dog" and not p.pets.dogs.has(a.get_instance_id()):continue
		best=minf(best,q.distance_to(a.xz))
	return best

func self_portrait(album,where:Vector2,aim:Vector2)->float:
	stand(where,Vector3(aim.x,p.height(aim)+.10,aim.y))
	var field=g.town.lamp_halos
	field.step(w.cam.global_position,g.sky.night)
	g.staging=false
	g.personal_shadow.preview=true
	g.personal_shadow._process(.03)
	var subject:Dictionary=album.find(p,w.cam)
	var captured:bool=subject.get("id","")=="shadow"
	test(captured,"own shadow in the settled pool of street light")
	var closest:=INF
	for lamp:OmniLight3D in g.town.lights:
		if lamp.visible and lamp.shadow_enabled:
			closest=minf(closest,lamp.global_position.distance_to(w.cam.global_position))
	# The same angle without a real caster is not a shadow portrait.
	g.personal_shadow.hide()
	test(album.find(p,w.cam).get("id","")!="shadow","no phantom at an unlit spot")
	g.personal_shadow._process(.03)
	look(w.cam.global_position+Vector3(1.,.11,.1))
	test(album.find(p,w.cam).get("id","")!="shadow","camera aimed above the shadow")
	g.personal_shadow.preview=false
	g.staging=true
	g.personal_shadow._process(.03)
	return closest

func check_photo(i:int,origin:Vector2)->void:
	var album=p.social.moments
	var id:String=album.SUBJECTS[i][0]
	sky(8.43 if id in ["exercise","run"] else 14.13,3 if id=="snow" else 1,4 if id=="rain" else 1)
	if id=="shadow":sky(22.46,3 if p.level==1 else 1)
	var destination:Dictionary=album.site(i)
	var point:=Safe.resolve(w,destination.point)
	test(point.is_finite(),"accessible photo pin "+id)
	if not point.is_finite():return
	snap(point)
	step(5,.07)
	var close:=self_portrait(album,point,destination.sight) if id=="shadow" else nearby(id,point)
	var min_gap:=INF
	for a in p.visible_people:
		if not a.off:min_gap=minf(min_gap,point.distance_to(a.xz))
	visits+=1
	if close>49. or min_gap<.55:
		misses.append([id,p.level,origin,point,close,min_gap])
	print("Film spot ",id," ",destination.title," at ",point," density ",p.level," distance ",snappedf(close,.1)," visitor gap ",snappedf(min_gap,.01))

func test_sight()->void:
	# Sight lines cross real trees, including trees standing on cell edges.
	var tested:=0
	for stems in w.flora.trunks.values():
		for stem:Vector3 in stems:
			var y:=w.world.ground(stem.x,stem.y)
			var top:=Vector3(stem.x,y+1.4,stem.y)
			var axis:=Vector3(1.34,.0,.78)
			test(w.trunk_between(top-axis,top+axis),"a trunk in front of the camera")
			test(not w.trunk_between(top-axis+Vector3.UP*9.,top+axis+Vector3.UP*9.),"look over trunks")
			tested+=1
			if tested==24:return
	test(false,"at least 24 trees")

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	w.set_process(false)
	hud.black.hide()
	g.pause(false)
	g.staging=true
	recommendations()
	test_sight()
	var start:=Vector2(291.96,299.04)
	var album=p.social.moments
	var walk:=[]
	for i in album.SUBJECTS.size():walk.append(i)
	for density:int in [2,1]:
		p.level=density
		for i in walk:
			w.position=Vector3(start.x,0.,start.y)
			check_photo(i,start)
	for origin:Vector2 in [Vector2(34.,-235.),Vector2(5.,43.),Vector2(589.,86.),Vector2(-550.,49.),Vector2(78.,819.)]:
		for id in ["camera","book","chat","exercise","keeper","fetch","cross","boarding","guitar","pigeons","rain","run"]:
			w.position=Vector3(origin.x,0.,origin.y)
			check_photo(album.index_of(id),origin)
	for issue in misses:print("Missing scene ",issue)
	test(misses.is_empty(),"photographic directions lead to accessible scenes")
	print("PHOTO JOURNEY ",visits," destinations, ",misses.size()," distant or obstructed, ",checks," checks, ",problems," problems")
	return 0 if problems==0 else 1
