extends RefCounted
## A long observation also catches courteous stand-offs which a simple
## overlap test misses. No shortcuts around curves or changes to the AI.
const DT:=.1
const SITES:=[Vector2(292,299),Vector2(38,-235),Vector2(84,821),Vector2(4,40),Vector2(168,-17),
	Vector2(583,66),Vector2(690,117),Vector2(370,-137),Vector2(-733,229),Vector2(753,554),
	Vector2(1056,-22),Vector2(887,811),Vector2(471,983),Vector2(262,-209),Vector2(-540,43),
	Vector2(411.59,825.1),Vector2(450.1,922.),Vector2(22.84,-223.18),Vector2(464.65,858.46),
	Vector2(268.,126.),Vector2(738.8,517.2),Vector2(-552.,2626.),Vector2(-131.,2119.),
	Vector2(-785.,-15.),Vector2(195.9,420.3),Vector2(911.,669.),Vector2(-715.,1543.)]
var instances:=0
var samples:=0
var tests:=0
var stalled:={}
var gaps:={}
var contacts:={}
var obstructed:={}
var worst:=.0
var pavement:=PackedVector3Array()
var roles:={}
var border:={}
var outside:=0
var issues:=[]
var p
var began:=0
var trace_path:=-1
var trace:=PackedStringArray()

class Travel:
	var since:=.0
	var separated:=.0
	var last:=.0
	var observed:=-1.

func note(a,site:Vector2,reason:String,t:float)->void:
	var nearby:Array=[]
	for b in p.locals+p.nearby_idlers:
		if b.off or b==a or b.xz.distance_squared_to(a.xz)>13.:continue
		nearby.append([b.uid,b.role,b.xz.x,b.xz.y,b.pace,b.look,b.held_for,b.path.index if b.path else -1])
	issues.append({"uid":a.uid,"site":[site.x,site.y],"what":reason,"time":t,"role":a.role,"kind":a.kind,
		"position":[a.xz.x,a.xz.y],"heading":a.look,"path":a.path.index if a.path else -1,
		"lane":a.lane if a.moving else .0,"goal":a.target if a.moving else .0,"pace":a.pace,
		"leader":a.lead.uid if a.moving and a.lead else 0,"buddy":a.mate.uid if a.moving and a.mate else 0,
		"limit":a.limit if a.moving else .0,"s":a.s if a.moving else .0,"near":nearby,
		"going":a.going if a.moving else 0,"turn":a.turning if a.moving else 0,"wait":a.wait if a.moving else 0})

func observe(site:Vector2,records:Dictionary,t:float)->void:
	var checked:=[]
	for a in p.locals+p.nearby_idlers:
		if a.off or site.distance_squared_to(a.xz)>113.*113.:continue
		samples+=1
		var token_role:String=a.role if a.moving else ("bench/" if a.seat else "site/")+a.activity
		if not roles.has(token_role):roles[token_role]=roles.size()
		pavement.append(Vector3(a.xz.x,a.xz.y,float(int(roles[token_role])*100000+a.uid)))
		var token:=Vector2i(tests,a.uid)
		if a.moving:
			if trace_path>=0 and a.path.index==trace_path:
				trace.append("%d,%.1f,%d,%d,%.2f,%.2f,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f"%[
					tests,t,a.uid,a.lead.uid if a.lead else 0,a.xz.x,a.xz.y,a.going,a.s,a.lane,a.target,a.wait,a.turning,a.stalled,a.pace,a.beside,a.break_time])
			var edge:float=a.path.edge(a.s,a.lane)
			if absf(a.lane)>edge+.002:
				outside+=1
				if not border.has(token):
					border[token]=true
					note(a,site,"border",t)
			var r:Travel=records.get(a.uid)
			if not r:
				r=Travel.new()
				r.since=t
				r.last=a.s
				records[a.uid]=r
				instances+=1
			# A walker returning after a loop beyond 113 m may come back to
			# the same point. Count only uninterrupted observation.
			if t-r.observed>.6:
				r.separated=.0
				r.since=t
				r.last=a.s
			r.observed=t
			# Turning alone does not count as progress.
			if absf(a.s-r.last)>=.51:
				r.since=t
				r.last=a.s
			var waiting:=t-r.since
			worst=maxf(worst,waiting)
			if waiting>=15. and not stalled.has(token):
				stalled[token]=true
				note(a,site,"wait",t)
			if a.mate and a.xz.distance_squared_to(a.mate.xz)>3.2*3.2:
				r.separated+=.5
				if r.separated>=5. and not gaps.has(token):
					gaps[token]=true
					note(a,site,"gap",t)
			else:r.separated=.0
			var y:float=p.height(a.xz)
			if not p.passable(a.xz,y) and not obstructed.has(token):
				obstructed[token]=true
				note(a,site,"obstacle",t)
		for b in checked:
			if a.xz.distance_squared_to(b.xz)>.58*.58 or absf(a.y-b.y)>1.21:continue
			var k:=Vector3i(tests,a.uid,b.uid)
			if not contacts.has(k):
				contacts[k]=true
				note(a,site,"overlap",t)
		checked.append(a)

func summary()->String:
	return "%d stops, %d walkers, %d samples, %d stalls, %d gaps, %d overlaps, %d obstacles, longest %.1f s, %.1f s elapsed"%[
		tests,instances,samples,stalled.size(),gaps.size(),contacts.size(),obstructed.size(),worst,.001*(Time.get_ticks_msec()-began)]

func run(g)->int:
	p=g.people
	var w:Walker=g.walker
	w.set_process(false)
	g.pause(false)
	g.sky.climate.configure(1,1,true)
	g.sky.set_hour(17.68,true)
	g.figures.weather(g.sky.climate)
	var levels:=[1,2]
	if OS.has_environment("LN_CROWD"):levels=[clampi(int(OS.get_environment("LN_CROWD")),1,2)]
	var intervals:=1450
	if OS.has_environment("LN_STEPS"):intervals=maxi(180,int(OS.get_environment("LN_STEPS")))
	var selected:=OS.get_environment("LN_ROUTE_AT").split(",",false)
	if OS.has_environment("LN_ROUTE_TRACE"):trace_path=int(OS.get_environment("LN_ROUTE_TRACE"))
	began=Time.get_ticks_msec()
	for level:int in levels:
		p.level=level
		for site:Vector2 in SITES:
			if not selected.is_empty() and not str(SITES.find(site)) in selected:continue
			tests+=1
			w.put(site.x,site.y,-.35,-.1)
			p.reset()
			var eye:Vector3=w.cam.global_position
			p.tick(.0,eye,.0)
			if not p.idlers.is_empty() and (site==Vector2(-540,43) or site==Vector2(84,821)):
				for who in p.idlers:
					if who.skate:print("Skating site ",who.skate.site," approved ",who.state," active ",not who.off)
			var records:={}
			for frame in intervals:
				p.tick(DT,eye,.0)
				if frame%5==4:observe(site,records,(frame+1)*DT)
			if tests%4==0:print("Route level ",level," ",summary())
			var f:=FileAccess.open("res://build/flow_routes.json",FileAccess.WRITE)
			f.store_string(JSON.stringify(issues,"\t"))
			f.close()
	var raw:=FileAccess.open("res://build/flow_samples.bin",FileAccess.WRITE)
	raw.store_buffer(pavement.to_byte_array())
	raw.close()
	var catalog:=FileAccess.open("res://build/flow_samples.json",FileAccess.WRITE)
	catalog.store_string(JSON.stringify(roles))
	catalog.close()
	if not trace.is_empty():
		var track:=FileAccess.open("res://build/flow_track.csv",FileAccess.WRITE)
		track.store_line("site,t,uid,lead,x,z,going,s,lane,target,wait,turning,stalled,pace,beside,break")
		track.store_line("\n".join(trace))
		track.close()
	print("NEIGHBOUR ROUTES ",summary())
	print("Sidewalk margins ",outside," outside. Chance meetings ",p.passers.greetings,", replies ",p.passers.replies,", events noticed ",p.passers.glances,", spoken greetings ",p.passers.exchanges)
	return 1 if not issues.is_empty() else 0
