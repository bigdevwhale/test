extends "res://tests/residents.gd"
## Compare fixed starts across seasons and opening hours, then advance
## the actual clock without teleporting the on-screen crowd.
const PLACES:=[Vector2(291.96,299.04),Vector2(367.,241.),Vector2(38.,-235.),
	Vector2(76.,-304.),Vector2(289.,701.),Vector2(111.,814.),Vector2(592.,85.),
	Vector2(5.,29.),Vector2(389.,-160.),Vector2(-540.,43.)]
const Life=preload("res://game/residents/routine.gd")

func census(season:int,hour:float)->int:
	sky(hour,season,1)
	var seen:={}
	var close:={}
	var companions:=0
	var kids:=0
	var dogs:=0
	for q:Vector2 in PLACES:
		snap(q)
		step(4,.05)
		for a in p.locals:
			if a.off or a.xz.distance_squared_to(q)>3600.:continue
			if seen.has(a.uid):continue
			seen[a.uid]=true
			if a.lead:
				test(not a.lead.off,"companions visit together")
				companions+=1
			if a.young:kids+=1
			if a.role=="leash":dogs+=1
		for a in p.visible_people:
			if not a.off:close[a.uid]=true
	var rate:=Life.street_density(p.level,g.sky.hour,g.sky.night,p.models.winter)
	print("Evening ",season," hour ",hour," dark ",snappedf(g.sky.night,.01)," density ",snappedf(rate,.01)," walkers ",seen.size()," within 21 m ",close.size()," partners ",companions," children ",kids," leashes ",dogs)
	return seen.size()

func transitions()->void:
	sky(18.,3,1)
	snap(PLACES[0])
	step(7)
	var counted:=0
	for i in 129:
		var positions:={}
		var eye:=Town.v2(w.cam.global_position)
		var view:=Town.v2(-w.cam.global_basis.z)
		for a in p.locals:
			if a.xz.distance_squared_to(eye)<1024. and (a.xz-eye).dot(view)>2.:positions[a.uid]=a.off
		g.sky.set_hour(18.+i*.043,true)
		step(1,.092)
		for a in p.locals:
			if not positions.has(a.uid):continue
			test(a.off==positions[a.uid],"no disappearance at sunset in front of camera")
			counted+=1
	print("In-sight schedule ",counted," walker observations")
	test(counted>0,"visible route at sunset")

func photographers()->void:
	var roster:=[]
	for entries in p.corners.values():
		for a in entries:
			if a.activity in ["photo","selfie"] and not a.path:roster.append(a)
	var ready:=0
	var walks:=0
	for a in roster:
		if not p.check_site(a):
			print("Blocked photographer ",a.uid," ",a.anchor)
			continue
		ready+=1
		var n:Vector2=a.anchor.direction_to(a.target_place).orthogonal()*.22
		for point:Vector2 in [a.anchor,a.anchor+n,a.anchor-n]:
			test(p.scenes.surfaces.paved(point),"keep both feet on the path")
		if a.travel>.0:
			walks+=1
			for i in roundi(a.travel/.185):
				var r:Vector2=a.anchor+a.anchor.direction_to(a.entrance)*(i+1)*.185
				var side:Vector2=a.anchor.direction_to(a.entrance).orthogonal()*.19
				for sample_pos:Vector2 in [r,r+side,r-side]:
					test(p.scenes.surfaces.paved(sample_pos),"both sides of visitor approach stay on the path")
	print("Camera spots ",ready," active of ",roster.size(),", approaches ",walks)
	test(ready==roster.size() and ready==19,"the complete photo walk survives")
	test(walks>=16,"room to walk up and compose a view")

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	g.pause(false)
	w.set_process(false)
	g.set_process(false)
	g.staging=true
	p.level=2
	for season:int in [1,3]:
		var rush:=census(season,17.92)
		var after:=census(season,20.55)
		var late:=census(season,23.85)
		test(rush>after and after>late,"weekday evening thins in stages")
		test(rush>65,"commuters remain after dark")
		test(after>late*1.72,"twilight livelier than midnight")
		test(late>2,"a few walkers stay out late")
		for i in 1440:
			var hr:=i/60.
			var dark:=Life.street_density(2,hr,1.,1. if season==3 else .0)
			var next:=Life.street_density(2,fposmod(hr+1./60.,24.),1.,1. if season==3 else .0)
			test(absf(next-dark)<.008,"gradual minute-to-minute attendance")
			test(Life.street_density(0,hr,1.,.0)==.0,"crowds disabled")
	transitions()
	photographers()
	print("EVENING ",checks," checks, ",problems," problems")
	return mini(1,problems)
