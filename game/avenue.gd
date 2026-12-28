extends "res://game/civic.gd"
## Central walking avenue. Local u runs from the Swan Lake fountain towards
## the oil monument. Local v is measured out from the centre of the path.
const BRONZE := Color("755137")
const OBSIDIAN := Color("302e31")
const WALNUT := Color("6c4a31")
const RED := Color("b2362c")
const SURFACE := Color("ded1ba")
const GLASS := Color("575d57")
var lamp_rows := []
var bins := []
var shrubs := []
var verge := []

func at(u: float,v:=.0) -> Transform3D:
	var p := Basis(U,FACING)*Vector3(u,0,v-133.)+Vector3(41.03,0,768.33)
	return Transform3D(Basis(U,FACING),t.gy(p.x,p.z))

func build() -> void:
	t.mats.maple=ShaderMaterial.new()
	t.mats.maple.shader=preload("res://game/sh/maple.gdshader")
	# The May 2025 panorama shows open asphalt from the crossing to the fountain.
	# bow() with its two benches stood on the carriageway there. Nothing calls it now.
	fomin()
	var memorials := preload("res://game/streets/avenues_memorials.gd").new(t,259)
	memorials.build(self)
	walks()
	hedged_walk(memorials)
	preload("res://game/streets/avenues_footways.gd").new(t,310).lay(self)
	preload("res://game/streets/alley_paving.gd").new(t,310).lay(self)
	var park := preload("res://game/woodland.gd").new(t)
	t.many(t.shape(park.bin_mesh),bins,[],138.)
	t.many(t.hedge,shrubs,[],196.)
	# The long roadside hedge casts no shadow map of its own: four cascades of
	# leaves cost more than the narrow shade it adds beside the kerb.
	var first := t.get_child_count()
	t.many(t.hedge,verge,[],118.)
	for i in range(first,t.get_child_count()):
		var row := t.get_child(i) as GeometryInstance3D
		if row:row.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.many(t.shape(twin_lamp),lamp_rows,[],376.)

func bow(f:Transform3D) -> void:
	var along := PackedVector2Array([Vector2(-5.96,-.221),Vector2(-5.69,.105),Vector2(-5.37,.441),
		Vector2(-4.939,.966),Vector2(-4.457,1.58),Vector2(-3.854,2.411),Vector2(-3.134,3.407),
		Vector2(-2.446,4.221),Vector2(-1.822,4.882),Vector2(-1.238,5.384),Vector2(-.76,5.692),
		Vector2(-.338,5.838),Vector2(.0,5.87)])
	for i in range(along.size()-2,-1,-1):along.append(Vector2(-along[i].x,along[i].y))
	var u := 0.
	for i in range(1,along.size()):
		var p := f*Vector3(along[i-1].x,along[i-1].y,0.)
		var q := f*Vector3(along[i].x,along[i].y,0.)
		var h := p.distance_to(q)
		var d := f.basis.z*.568
		t.quad("maple",p-d,p+d,q+d,q-d,CHALK,Rect2(0,-u-h,1.136,h))
		var x := p.direction_to(q)
		var tr := Transform3D(Basis(x,f.basis.z.cross(x),f.basis.z),p.lerp(q,.5))
		for s in [-1,1]:
			part(tr,Vector3(0,-.106,.565*s),h+.024,.21,.091,WALNUT,"wood")
		if i%6==0:
			rod(p-d,p+d,.031,DARK,"steel")
			t.small_lamp(p-U*.34,.19)
		u+=h
	for s in [-1,1]:
		var pier := f.translated_local(R*s*5.511)
		rect(pier,.671,1.21)
		part(pier,-U*.41,.989,.494,1.363,BASE,"stone")
		# Low seat and paired timber bins in the shade of the trees.
		var sit := f.translated_local(Vector3(s*5.41,0,3.485)).rotated_local(U,-s*PI/2.)
		sit.origin=t.gy(sit.origin.x,sit.origin.z)
		bench(sit,true)
		var bin_ := sit.translated_local(R*1.904)
		bins.append(bin_)
		rect(bin_,.41,.41)

func fomin() -> void:
	var f := at(67.8,0.).rotated_local(U,-PI*.5)
	pedestal(f,3.481,2.336,.125,2,.17,BASE)
	part(f,U*.236,2.541,.284,1.341,Color("58473d"),"stone")
	part(f,U*.483,2.217,2.214,.574,Color("947965"),"stone")
	part(f,U*2.675,2.257,.067,.623,BASE,"stone")
	part(f,Vector3(0,.542,.295),2.01,2.029,.056,OBSIDIAN,"enamel")
	var p := f*Vector3(0,1.802,.361)
	rod(p,p+f.basis.z*.04,.566,BRONZE,"steel",40)
	ring(p+f.basis.z*.043,f.basis.z,.542,.021,BRASS,"steel",36)
	var portrait := f.translated_local(Vector3(0,1.396,.397)).scaled_local(Vector3(1.,1.,.352))
	casting("fomin",portrait,1.361,Color("bd8e56"),.534,.344)
	for side: int in [-1,1]:
		var stem := f*Vector3(.32*side,1.205,.395)
		for j in 9:
			var a := -.03+.18*j
			var tr := f.translated_local(Vector3((.344+.45*sin(a))*side,1.239+.82*(1.-cos(a)),.382))
			rod(stem,tr.origin,.011,BRASS,"enamel",5)
			ball(tr.origin,Vector3(.038,.096,.018),BRASS,"enamel",9,tr.basis.rotated(tr.basis.z,side*(.4+a)))
			stem=tr.origin
	letters("М. Д. ФОМИН",f.translated_local(Vector3(0,1.041,.371)),1.57,.156,GOLD,.016)
	letters("ОЗЕЛЕНИТЕЛЬ ЛЕНИНОГОРСКА",f.translated_local(Vector3(0,.764,.366)),1.729,.082,SURFACE,.009)
	rect(f,2.571,1.351)
	t.small_lamp(f*Vector3(.0,1.42,2.196),.292)

func bouquet(f:Transform3D,seed_:int,n:int=9) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_
	for k in n:
		var p := f*Vector3(rng.randf_range(-.154,.154),.0,rng.randf_range(-.109,.109))
		var q := p+f.basis*Vector3(rng.randf_range(-.23,.23),rng.randf_range(.057,.317),rng.randf_range(.114,.351))
		rod(p,q,.006,Color("3b5838"),"paint",5)
		ball(p.lerp(q,.507),Vector3(.036,.024,.088),Color("446332"),"paint",7,f.basis)
		var c: Color=[RED,Color("871528"),Color("e95442"),CHALK][rng.randi_range(0,3)]
		for j in 4:
			var d := Vector3(.028*cos(j*1.57),.011,.028*sin(j*1.57))
			ball(q+d,Vector3(.034,.047,.034),c,"paint",7)
		ball(q+U*.042,Vector3.ONE*.021,c.lightened(.112),"paint",7)

func wreath(f:Transform3D,r:float) -> void:
	var p := f*Vector3(0,r+.04,0)
	ring(p,f.basis.z,r,.083,Color("244d33"),"paint")
	for i in 28:
		var a := i*TAU/28.
		var tr := Transform3D(f.basis,p).rotated_local(B,a)
		var col: Color = [Color("36633a"),Color("415e31"),Color("4f743a")][i%3]
		ball(tr*Vector3(0,r,.051),Vector3(.091,.133,.066),col,"paint",7,tr.basis)
		if i%2==0:
			ball(tr*Vector3(0,r,.117),Vector3(.069,.07,.057),CHALK if i%4 else RED,"paint",8)
	for s in [-1,1]:
		var tr := f.translated_local(Vector3(.057*s,r*.44,.153)).rotated_local(B,s*.239)
		part(tr,-U*r*.37,.067,r*.73,.018,OBSIDIAN)

func bench(f:Transform3D,backless:bool) -> void:
	var tr := f
	tr.origin=t.gy(f.origin.x,f.origin.z)
	t.d.benches.append({x=tr.origin.x,z=tr.origin.z,dx=tr.basis.z.x,dz=tr.basis.z.z,name="",view=0,custom=true})
	for s: int in [-1,1]:
		var foot := tr.translated_local(R*.911*s)
		part(foot,Vector3(0,-.131,0),.114,.528,.621,METAL,"enamel")
		if not backless:
			var q := foot.translated_local(Vector3(0,.202,-.222)).rotated_local(R,-.138)
			part(q,Vector3.ZERO,.063,.713,.049,METAL,"enamel")
			var path := PackedVector3Array()
			for i in 13:
				var a := i*PI/12.
				path.append(foot*Vector3(.117*s,.397+sin(a)*.242,.266*cos(a)))
			pipe(path,.026,METAL)
	for i in 6:
		part(tr,Vector3(0,.394,(i-2.5)*.096),2.343,.062,.088,WOOD if i%3 else WALNUT,"wood")
	if not backless:
		var q := tr.translated_local(Vector3(0,.55,-.223)).rotated_local(R,-.138)
		for j in 3:
			part(q,Vector3(0,.122*j,.019),2.326,.115,.051,WOOD,"wood")

func hedged_walk(memorials) -> void:
	# The narrow walk past the memorials is six slabs wide. Trimmed hedges
	# touch its kerb and single square lanterns stand among them.
	const MID := -.325
	for s: int in [-1,1]:
		for span: Array in [[219.,287.6],[333.,411.5]]:
			var n := ceili((span[1]-span[0])/.742)
			for j in n:
				var u: float=lerpf(span[0],span[1],(j+.5)/n)
				if absf(u-254.)<2.2 or absf(u-399.)<2.2:continue
				if (absf(u-236.1)<1.75 or absf(u-271.6)<1.75 or absf(u-376.1)<1.75):continue
				var p := at(u,MID+s*2.45)
				if t.world.on(p.origin.x,p.origin.z).r>.12:continue
				shrubs.append(p.rotated_local(U,.17*sin(j*2.7)).scaled_local(Vector3(1.,.93+.05*cos(j*4.1),.86)))
		for u: float in [228.,249.,268.,340.,359.,389.,407.]:
			var p := at(u,MID+s*2.27).origin
			if t.world.on(p.x,p.z).r<.19:memorials.lantern(u-310.,MID+s*2.27,s)
		for u: float in [235.6,271.1,375.6]:
			bench(at(u,MID+s*2.42).rotated_local(U,PI if s>0 else 0.),false)
			var litter := at(u+1.62,MID+s*2.38)
			bins.append(litter)
			rect(litter,.43,.43)

func arched_bench(f:Transform3D) -> void:
	# Dark slats on splayed angle legs. The back is shorter than the seat and
	# rises to a point in the middle. A red steel bin stands at one end.
	var tr := f
	tr.origin=t.gy(f.origin.x,f.origin.z)
	var slat := Color("463c38")
	t.d.benches.append({x=tr.origin.x,z=tr.origin.z,dx=tr.basis.z.x,dz=tr.basis.z.z,name="",view=0,custom=true})
	for i in 5:part(tr,Vector3(0,.405,(i-2)*.101),2.26,.045,.088,slat,"wood")
	for s: int in [-1,1]:
		for z: float in [-.21,.21]:
			rod(tr*Vector3(s*1.17,-.03,z*1.15),tr*Vector3(s*1.08,.4,z),.019,METAL,"enamel",6)
			rod(tr*Vector3(s*.47,-.03,z),tr*Vector3(s*.47,.4,z),.017,METAL,"enamel",6)
			rod(tr*Vector3(s*.49,.12,z),tr*Vector3(s*1.05,.37,z),.013,METAL,"enamel",6)
		rod(tr*Vector3(s*.47,.4,-.21),tr*Vector3(s*.44,.86,-.32),.019,METAL,"enamel",6)
	var back := tr.translated_local(Vector3(0,.52,-.255)).rotated_local(R,-.2)
	for row: Array in [[.0,1.18],[.115,1.18],[.23,1.02],[.345,.7],[.455,.3]]:
		part(back,U*row[0],row[1],.098,.036,slat,"wood")
	var box := tr.translated_local(Vector3(1.0,0,.52))
	part(box,U*.07,.46,.5,.36,Color("9c4a3b"),"enamel")
	part(box,U*.57,.49,.035,.39,Color("7f392e"),"enamel")
	for s: int in [-1,1]:part(box,Vector3(s*.2,-.05,.19),.05,.4,.03,DARK,"enamel")
	rect(box,.46,.36)

func walks() -> void:
	for s: int in [-1,1]:
		for i: int in [-159,-139,-111,-79,-58,-36,-22,14,31,53,76,97,117,138,159,180,201]:
			var dist := 4.68 if i<62 else 7.115
			var f := at(i,s*dist)
			if t.world.on(f.origin.x,f.origin.z).r>.19:continue
			add_lamp(lamp_rows,f)
			if i in [-159,-111,-58,14,76,97,138,159,180]:
				var u := i+6.075
				var seat := at(u,s*(dist-.41)).rotated_local(U,PI if s>0 else 0.)
				bench(seat,i<65)
				var litter := at(u+1.655,s*(dist-.396))
				bins.append(litter)
				rect(litter,.43,.43)
		# Low hedges interrupted at the paths and access stairs.
		for j in 196:
			var d := 28.+j*.888
			if absf(d-73.)<2.31 or absf(d-138.)<2.31 or absf(d-190.)<2.31:continue
			var p := at(657.6-d,s*14.488)
			if t.world.on(p.origin.x,p.origin.z).r<.2:
				shrubs.append(p.rotated_local(U,j*1.31).scaled_local(Vector3(1.,.812,1.)))
	# Shoulder-high hedge behind the first limes, facing either roadway.
	for s: int in [-1,1]:
		for j in 174:
			var u := 224.+j*1.046
			var v := -34.1 if s<0 else 29.4
			if absf(u-254.)<2.3 or absf(u-399.)<2.3:continue
			var p := at(u,v+.17*sin(j*1.9))
			if t.world.on(p.origin.x,p.origin.z).g>.12:continue
			verge.append(p.rotated_local(U,j*1.17).scaled_local(Vector3(1.24,1.12+.07*sin(j*2.3),1.05)))
	# Seats beside the open ironwork pavilion, backs to its posts.
	arched_bench(at(119.4,2.9).rotated_local(U,PI*.5+.25))
	arched_bench(at(132.6,-2.9).rotated_local(U,-PI*.5+.25))
	# A second stretch of open grass and lamps frames the walk towards the fountain.
	for x in [-46,14]:
		for s: int in [-1,1]:
			var q := at(x,11.44*s)
			if t.push(Town.v2(q.origin)).distance_to(Town.v2(q.origin))<.021:add_lamp(lamp_rows,q)
