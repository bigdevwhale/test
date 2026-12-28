extends "res://game/civic.gd"
## Landing stages and retaining walls of the two Kamyshla reservoirs.
const CREAM := Color("f5efe3")
const IRON := Color("424c50")
const ALU := Color("c2c6c3")
const PLANK := Color("a37351")
const CEDAR := Color("ba8152")
const RIPRAP := Color("a79986")
const FACE := Color("bdb4a0")
const BUOY := Color("e96632")
const AQUA := Color("3c9fbc")

var rng := RandomNumberGenerator.new()
var low: float
var high: float
var poles := []
var willows := []
var shrubs := []
var stones := []
var linings := []
var colors := []
var bollards := []
var seats := []
var shore_lamps:=[]
var dock_seats := []
var planters := []

func build() -> void:
	rng.seed=202115
	low=t.d.water[0].y
	high=t.d.water[1].y
	var plexi := StandardMaterial3D.new()
	plexi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plexi.cull_mode = BaseMaterial3D.CULL_DISABLED
	plexi.albedo_color=Color(.62,.705,.705,.64)
	plexi.roughness=.26
	plexi.metallic=.23
	t.mats.shade_glass=plexi
	# Timber fishing platforms on both sides of the upper pond.
	stage(389.21,-151.65,9.86,5.842,-.564,high+.774,0)
	stage(477.11,-110.34,11.67,5.951,-.305,high+.785,0)
	stage(406.06,-54.07,8.46,4.695,2.504,high+.787,0)
	# Opposite the beach the stairways terminate at narrower landings.
	stage(t.d.lower_shore.piers[0][0],t.d.lower_shore.piers[0][1],6.4,13.43,t.d.lower_shore.piers[0][2],low+.774,1)
	stage(t.d.lower_shore.piers[1][0],t.d.lower_shore.piers[1][1],6.33,13.64,t.d.lower_shore.piers[1][2],low+.774,1)
	stage(666.65,93.65,12.2,6.4,2.489,low+1.04,1)
	# Arched canopies and pale openwork along the Mekhebbet end.
	stage(881.55,3.8,6.46,7.41,-1.621,low+.785,2)
	stage(884.05,36.,6.46,7.41,-1.621,low+.785,2)
	stage(547,44.22,13.4,20.7,2.43,low+.867,3)
	edges()
	slope()
	var south := preload("res://game/south_shore.gd").new(t,420)
	south.station(self)
	south.build()
	tables()
	arrange()
	t.many(t.shape(baluster),poles,[],284)
	t.many(t.shape(rock),stones,colors,237)
	t.many(t.shape(standard),linings,[],409)
	t.many(t.shape(bollard),bollards,[],225)
	t.many(t.shape(shore_lamp),shore_lamps,[],229)
	t.many(t.shape(seat),seats,[],299)
	t.many(t.shape(dock_seat),dock_seats,[],144)
	t.many(t.shape(planter),planters,[],198)
	window_gardens()
	bulrushes()
	t.many(t.hedge,willows,[],291)
	if t.hedge and not shrubs.is_empty():t.hedge.call("plant",t,shrubs,291.,true)

func stage(x: float,z: float,w: float,d: float,angle: float,y: float,style: int) -> void:
	var f := Transform3D(Basis(U,angle),Vector3(x,y,z))
	t.add_deck(f,w,d,y)
	var support := ALU if style!=0 else IRON
	# The boards on the Lower Pond have gone grey (691,-82 in May 2025).
	var plank := PLANK if style==0 else Color("9b9d97")
	var strip := CEDAR if style==0 else Color("a2a49d")
	var railing := ALU if style!=1 else Color("dfe1de")
	for i in 3:
		var tie := (i-1)*w*.452
		part(f,Vector3(tie,-.294,0),.193,.218,d,support,"steel")
		var n := ceili((d-.85)/3.45)
		for j in n+1:
			var p := f * Vector3(tie,-.319,(d-1.08)*(float(j)/n-.5))
			rod(p-U*3.1,p+U*.11,.115,IRON,"steel",10)
			rod(p-U*.32,p+U*.026,.126,ALU,"enamel",10)
	for side in [-1,1]:
		part(f,Vector3(0,-.243,side*(d-.11)*.5),w,.164,.113,IRON,"steel")
		part(f,Vector3(0,-.153,side*d*.5),w+.066,.142,.046,plank,"wood")
	var count := ceili(d/.176)
	var interval := d/count
	for j in count:
		var tint := plank.lightened(rng.randf_range(-.154,.128))
		part(f,Vector3(0,-.089,(j+.5)*interval-d*.5),w,.089,interval-.006,tint,"wood")
	for s in [-1,1]:
		var px: float = s*(w-.158)*.5
		part(f,Vector3(px,-.079,0),.164,.092,d+.055,strip,"wood")
		if style==3:
			# Gap between the cafe landing and the hire pontoon.
			fence(f*Vector3(px,0,-d*.5),f*Vector3(px,0,d*.5),CREAM)
		elif style==1:
			if d<13.45:
				fence(f*Vector3(px,0,-d*.5+(3.45 if d>7. else .1)),f*Vector3(px,0,d*.5),railing)
			else:
				fence(f*Vector3(px,0,-d*.5),f*Vector3(px,0,d*.5),railing)
		elif style==2:
			fence(f*Vector3(px,0,-d*.5+.71),f*Vector3(px,0,d*.5),ALU)
		else:
			part(f,Vector3(px,.011,.1),.115,.075,d-.24,IRON)
			var post := f*Vector3(px,0,d*.5-.24)
			rod(post-U*.57,post+U*.28,.103,IRON)
			rod(post+U*.245,post+U*.284,.126,ZINC)
	var tip := d*.5-.073
	if style!=0:
		fence(f*Vector3(.09-w*.5,0,tip),f*Vector3(w*.5-.09,0,tip),CREAM if style==3 else railing)
		if style in [1,3]:
			# High-visibility ring on the inside of the railing.
			var ringpoint := f*Vector3(.303*w,.64,tip-.114)
			ring(ringpoint,f.basis.z,.283,.073,BUOY,"paint",30,10)
			ring(ringpoint,f.basis.z,.397,.012,CREAM,"paint",30,5)
			for i in 4:
				var p := f*Vector3(.303*w,.64,tip-.114)
				var axis := f.basis.rotated(f.basis.z,i*PI*.5+.782)
				rod(p+axis.y*.282-axis.x*.06,p+axis.y*.282+axis.x*.06,.078,CREAM,"paint",10)
			for s in [-1,1]:
				var p := f.translated_local(Vector3(s*w*.337,1.005,tip+.093))
				planters.append(p)
		if style==2:
			shelter(f,w,d)
	if style==0:
		part(f,Vector3(0,.01,tip),w,.088,.12,IRON)
		t.rail(Town.v2(f*Vector3(-w*.5,0,tip)),Town.v2(f*Vector3(w*.5,0,tip)))
		# One joined seat along each outer edge. Leave enough room to stand
		# up at the front and to walk round the two ends from the shore.
		var rest := f.translated_local(Vector3(.24,0,d*.5-1.715))
		for s:int in [-1,1]:
			var frame := rest.translated_local(R*s*1.04)
			dock_seats.append(frame)
			var stop := {"name":"","x":frame.origin.x,"z":frame.origin.z,
				"dx":frame.basis.z.x,"dz":frame.basis.z.z,"custom":true,"view":0,
				"stand_offset":.79,"timber":true}
			# The album location and its physical seat share a transform,
			# collider, and interaction. Never spawn a second model there.
			if s<0 and x<400.:
				for mark in t.d.spots:
					if mark.name=="Верхний пруд":
						mark.merge(stop,true)
						mark.name="Верхний пруд"
						mark.view=1
						break
			else:t.d.benches.append(stop)
		rect(rest,4.14,.596)
		# Finish the shore side with a short taper and the fasteners
		# holding the rubbing strips onto the joists.
		for s:int in [-1,1]:
			for j in 6:
				var p := f*Vector3(s*(w-.158)*.5,.086,(d-.8)*(float(j)/5.-.5)+.1)
				rod(p,p+U*.004,.015,ZINC,"steel",7)
		# Short parallel landing, continuous with the paved approach.
		var heel:=f.translated_local(B*(-d*.5-.24))
		part(heel,-U*.684,3.456,.59,.56,Color("766f65"),"stone")
		part(heel,-U*.104,3.504,.061,.55,FACE,"stone")
		t.add_deck(heel,3.5,.55,y-.043)

func fence(a: Vector3,b: Vector3,c: Color,thin := false) -> void:
	var count := ceili(a.distance_to(b)/1.873)
	for j in range(count+1):
		var p := a.lerp(b,float(j)/count)
		poles.append(Transform3D(Basis(),p))
		rod(p-U*.17,p+U*1.024,.034,c,"enamel",8)
	for h in [.236,.473,.705,.923,1.047]:
		if thin and is_equal_approx(h,.473):continue
		rod(a+U*h,b+U*h,.034 if h>.99 else .017,c,"enamel",8)
	t.rail(Town.v2(a),Town.v2(b))

func baluster() -> void:
	rod(-U*.03,U*.11,.062,ALU,"steel",10)
	rod(-U*.005,U*.022,.095,IRON,"steel",10)
	rod(U*.987,U*1.056,.044,CREAM,"enamel",8)

func shelter(f: Transform3D,w: float,d: float) -> void:
	var half := w*.5-.19
	var span := d*.411
	for z in [-span,span]:
		for s in [-1.0,1.0]:
			var p := f*Vector3(s*half,0,z)
			rod(p,p+U*2.589,.048,ALU,"steel",12)
			obstacle(p,.067)
			var path := PackedVector3Array()
			for i in 30:
				var a := i*4.85/29
				path.append(p+U*2.513+(-s*f.basis.x*(1.-cos(a))-U*sin(a))*(.725-a*.093))
			pipe(path,.026,CREAM)
		sit(f.translated_local(Vector3(0,0,z*.838)).rotated_local(U,PI if z>0 else 0))
	for side in [-1,1]:
		rod(f*Vector3(side*half,2.58,-span),f*Vector3(side*half,2.58,span),.038,ALU,"steel")
	var run := PackedVector3Array()
	for i in 25:
		var theta := (i-12)*.0608
		var point := f*Vector3(sin(theta)*5.021,3.664-(1.-cos(theta))*5.021,0)
		run.append(point)
		if i%6==0:
			rod(point-f.basis.z*d*.49,point+f.basis.z*d*.49,.024,ALU)
		if i:
			var delta := f.basis.z*d*.48
			t.quad("shade_glass",run[i-1]+delta,point+delta,point-delta,run[i-1]-delta,CREAM,Rect2(0,0,1,1))
	for arc in 5:
		var line := PackedVector3Array()
		for q in run:line.append(q+f.basis.z*(arc-2)*span*.5)
		pipe(line,.043 if arc%4==0 else .024,CREAM)

func planter() -> void:
	var f := Transform3D()
	part(f,Vector3(0,-.158,0),.875,.215,.289,Color("584339"),"wood")
	part(f,Vector3(0,.046,0),.912,.045,.316,IRON)
	part(f,Vector3(0,.085,0),.866,.017,.284,Color("3e3129"),"stone")
	for side:int in [-1,1]:
		for i in 3:
			part(f,Vector3(0,-.139+.063*i,side*.146),.853,.054,.013,Color("8b5639"),"wood")
		for i in [-1,1]:
			part(f,Vector3(i*.341,-.159,side*.159),.044,.238,.027,IRON)

func window_gardens() -> void:
	var flowers:=[]
	var variations:=[]
	var seeds:=RandomNumberGenerator.new()
	seeds.seed=420516
	for tray:Transform3D in planters:
		for i in 16:
			var width:=seeds.randf_range(.143,.234)
			var stem:=seeds.randf_range(.119,.256)
			var p:=Vector3((i%8-3.5)*.11+seeds.randf_range(-.019,.019),.09,.076 if i<8 else -.072)
			var tilt:=Basis(R,seeds.randf_range(.179,.578)*(1. if i<8 else -1.))
			var axes:=tilt*Basis(U,seeds.randf()*TAU)
			flowers.append(tray*Transform3D(axes.scaled_local(Vector3(width,stem,width)),p))
			var c:=seeds.randf()
			variations.append(Color(1. if c<.31 else .226 if c>.82 else .0,.52+.48*seeds.randf(),c))
	if not flowers.is_empty():
		t.many(preload("res://game/boulevard.gd").blossoms(),flowers,variations,99.,false)

func bulrushes() -> void:
	# Loose stands in the shallows below the south quay. No photograph shows
	# this margin, so their number and places are an estimate.
	var leaves:=ShaderMaterial.new()
	leaves.shader=preload("res://game/sh/bulrush.gdshader")
	t.world.feed(leaves)
	t.mats["bulrush"]=leaves
	var gen:=RandomNumberGenerator.new()
	gen.seed=47601
	var kinds:=[[],[],[]]
	var outline:Array=t.d.water[1].poly
	# Distance along the shore from its south corner, length, plants.
	var stands:=[[2.1,2.9,9],[6.6,1.3,4],[9.4,4.6,16],[17.8,2.2,6],[22.6,5.7,17],[31.5,1.7,5],[38.4,6.4,18],[49.7,3.1,8]]
	var run:=.0
	for i in outline.size()-1:
		var a:=Vector2(outline[i][0],outline[i][1])
		var b:=Vector2(outline[i+1][0],outline[i+1][1])
		if a.y<-45. or a.x<415. or b.x>a.x:continue
		var along:=(b-a).normalized()
		# The shore runs west here and the water lies to its right.
		var off:=Vector2(-along.y,along.x)
		var length_:=a.distance_to(b)
		for stand:Array in stands:
			for k in int(stand[2]):
				var s:float=stand[0]+stand[1]*gen.randf()-run
				var wide:=.62+absf(gen.randfn())*.46
				var turn:=gen.randf()*TAU
				var size:=gen.randf_range(.68,1.12)
				var kind:=gen.randi()%3
				if s<0. or s>=length_:continue
				var p:=a+along*s+off*wide
				var bed:=t.world.ground(p.x,p.y)
				if bed>high-.05 or p.x>467.5:continue
				var root:=Vector3(p.x,maxf(bed,high-.42)-.04,p.y)
				kinds[kind].append(Transform3D(Basis(U,turn).scaled_local(Vector3(size,size*gen.randf_range(.92,1.1),size)),root))
		run+=length_
	for kind in 3:
		gen.seed=880+kind
		t.many(t.shape(clump.bind(gen,[2,4,1][kind])),kinds[kind],[],150.)

func clump(gen:RandomNumberGenerator,heads:int) -> void:
	for i in 15:
		var turn:=2.39996*i+gen.randf_range(-.3,.3)
		var out:=Vector3(cos(turn),0,sin(turn))
		var side:=U.cross(out).rotated(U,gen.randf_range(-.7,.7))*gen.randf_range(.010,.0155)
		var root:=out*gen.randf_range(.02,.19)
		var tall:=gen.randf_range(1.15,2.12)
		var lean:=gen.randf_range(.1,.36)*tall
		# Long blades stand straight and bend over near the tip.
		var drop:=gen.randf_range(.0,.2) if i%3 else gen.randf_range(.3,.62)
		var tone:=Color("6f8243").lerp(Color("8c9150"),gen.randf()).darkened(gen.randf_range(.0,.2))
		var last:=root
		var width:=1.
		for k in range(1,6):
			var u:=k/5.
			var next_:=root+out*lean*pow(u,1.9)+U*tall*(u-drop*pow(u,5.))
			var end:=1.-.96*pow(u,2.6)
			t.quad("bulrush",last-side*width,last+side*width,next_+side*end,next_-side*end,tone,Rect2(0,1.-u,1,.2))
			last=next_
			width=end
	for i in heads:
		var turn:=gen.randf()*TAU
		var root:=Vector3(cos(turn),0,sin(turn))*gen.randf_range(.01,.13)
		var top:=root*2.1+U*gen.randf_range(1.42,1.98)
		var way:=(top-root).normalized()
		rod(root,top,.0055,Color("7c8048"),"bulrush",5)
		var felt:=Color("4b3120").lightened(gen.randf_range(.0,.09))
		var long:=gen.randf_range(.13,.2)
		rod(top-way*(long+.05),top-way*.05,.0125,felt,"bulrush",7)

func edges() -> void:
	# The Lower Pond has its own slope and walk, see lower_shore.gd.
	preload("res://game/lower_shore.gd").new(t).build(self)
	for lake: int in [1]:
		# The generator goes on where the lower shore used to leave it, so
		# every stone and bench of the first pond keeps its place.
		rng.state=-5490846022981764725
		var outline: Array=t.d.water[lake].poly
		var level := high if lake==1 else low
		var interval := 3.78
		for i in outline.size()-1:
			var a := Vector2(outline[i][0],outline[i][1])
			var b := Vector2(outline[i+1][0],outline[i+1][1])
			var mid := (a+b)*.5
			if lake==0 and mid.y>38 and mid.x<823:continue
			if lake==0 and mid.y>21 and mid.x<548:continue
			# Riprap from the stadium to the inlet is placed against the
			# graded bank, independently of the vertical promenade wall.
			if lake==1 and (mid.x<337. or (mid.x<386.4 and mid.y< -124.)):continue
			var east := mid.x>873 and lake==0
			var dam := lake==1 and mid.x+mid.y>476 and mid.x>480.9
			var soft := lake==1 and ((mid.y> -102 and mid.x<465.8) or mid.x<308 or (mid.x>446 and mid.x<572 and mid.y< -105.))
			var line := (b-a).normalized()
			var length_ := a.distance_to(b)
			var f := Transform3D(Basis(U,-line.angle()),Vector3(mid.x,level+.628,mid.y))
			var width := 1.77 if dam or east else 1.17
			# The dam and the bend by the college have a concrete slope instead of
			# a wall. The generator still runs, other shores keep their stones.
			var apron:=lake==1 and (dam or mid.x>469. and mid.y>-7. or mid.x>567. and mid.y>-111.)
			if apron and not soft:
				for j in ceili(length_/1.691):rng.randf_range(-.07,.06)
			elif not soft:
				# Continuous low retaining wall and a narrow, jointed cap.
				var block := f.translated_local(B*(-width*.5))
				part(block,Vector3(0,-1.34,0),length_+.04,1.312,width+.072,Color("897966"),"stone")
				t.add_deck(block,length_+.032,width+.092,level+.632)
				var n := ceili(length_/1.691)
				for j in n:
					var v := -length_*.5+length_*(j+.5)/n
					part(f,Vector3(v,-.136,-.261),length_/n-.011,.168,.635,FACE.lightened(rng.randf_range(-.07,.06)),"stone")
			if east:
				var p := f * Vector3(-length_*.5,0,-.565)
				var q := f * Vector3(length_*.5,0,-.565)
				var breaks := [2.4,35.6]
				var start := p
				for z in breaks:
					if z+3.42<=p.z or z-3.42>=q.z:continue
					var end := p.lerp(q,clampf((z-3.42-p.z)/(q.z-p.z),0,1))
					if end.z>start.z+.04:fence(start,end,ALU)
					start=p.lerp(q,clampf((z+3.42-p.z)/(q.z-p.z),0,1))
				if q.z>start.z+.04:fence(start,q,ALU)
			if not dam and not soft:
				for k in ceili(length_*1.88):
					var p := f * Vector3(rng.randf_range(-.5,.5)*length_,rng.randf_range(-.64,-.425),rng.randf_range(-.22,.81))
					var scale_ := rng.randf_range(.146,.457)
					var tr := Basis.from_euler(Vector3(rng.randfn()*.415,rng.randf()*TAU,rng.randfn()*.175))
					var shade_:=RIPRAP.lightened(rng.randf_range(-.44,.14))
					if apron:continue
					stones.append(Transform3D(tr.scaled_local(Vector3(1,.714,1.238)*scale_),p))
					colors.append(shade_)
			# Lamps, benches, and planted pockets are on the inland edge.
			while interval<length_:
				var pos := f*Vector3(interval-length_*.5,0,-7.21 if lake==0 else -6.73)
				var v := Town.v2(pos)
				if clear_for_lamp(v,lake):
					var seat_v := pos-f.basis.z*.85
					var h := t.gy(pos.x,pos.z)
					var seat_h := t.gy(seat_v.x,seat_v.z)
					if absf(h.y-level)<1.76:
						if apron:pass
						elif lake==1:
							shore_lamps.append(Transform3D(f.basis,h))
							t.lamp_pos.append(h+U*3.79)
							obstacle(h,.06)
						elif east:
							t.d.lamps.append([h.x,h.z,-line.angle(),false])
						else:
							linings.append(Transform3D(f.basis,h))
							t.lamp_pos.append(h+U*3.13)
							obstacle(h,.08)
						if rng.randf()>.26 and absf(seat_h.y-h.y)<.31 and not dam:
							var p := pos+f.basis.x*2.39
							if not apron:sit(Transform3D(f.basis,t.gy(p.x,p.z)))
						if rng.randf()>.48 and not dam and not (lake==1 and mid.y< -105. and mid.x<566.):
							# A row belongs on the inland verge, never across the
							# walk or on the paved crossing between the two ponds.
							if not (apron or lake==1 and mid.x>440. and mid.y>-30.):verge(pos,f.basis)
				interval+=16.3 if lake==1 else 18.15
			interval-=length_

func slope() -> void:
	# Sloping slabs between the railing and the water, in one strip round the
	# bend and along the dam. Rows of t.d.quay come from tools/photo_shore.py.
	var rows:Array=t.d.quay
	var tint:=RandomNumberGenerator.new()
	tint.seed=9107
	var tone:=.0
	var run:=.0
	for i in rows.size()-1:
		if i%3==0:tone=tint.randf_range(-.05,.045)
		var ends:=[]
		for j:int in [i,i+1]:
			var water:=Vector3(rows[j][0],high,rows[j][1])
			var top:=Vector3(rows[j][2],-16.736,rows[j][3])
			var out:=Vector3(top.x-water.x,0,top.z-water.z)
			var wide:=out.length()
			out/=wide
			# A level ledge under the railing, then an even fall to the water.
			var ledge:=wide-1.4
			var fall:=(top.y-high+.036)/(ledge+.35)
			var line:=PackedVector3Array()
			for d:float in [-1.7,-.15,.75,ledge,wide-.24]:
				line.append(water+out*d+U*(minf(d,ledge)+.35)*fall)
			ends.append([line,(U-out*fall).normalized(),top,out])
		var p:PackedVector3Array=ends[0][0]
		var q:PackedVector3Array=ends[1][0]
		var along:=(q[4]-p[4]).normalized()
		# A finger-wide joint after every third metre shows the bed below.
		var from:=along*(.011 if i%3==0 else 0.)
		var to:=along*(-.011 if i%3==2 else 0.)
		var span:=p[4].distance_to(q[4])
		var shades:=[Color("4f4e40"),Color("69675a"),Color("98948a"),Color("aeaaa0"),Color("b0aca2")]
		for k in 4:
			var v:=p[0].distance_to(p[k])
			face(p[k]+from,q[k]+to,q[k+1]+to,p[k+1]+from,U if k==3 else ends[0][1],U if k==3 else ends[1][1],shades[k].lightened(tone),shades[k+1].lightened(tone),Rect2(run+.02,v+.02,span,p[k].distance_to(p[k+1])),true)
			var floor_:=PackedVector2Array([Town.v2(p[k]),Town.v2(q[k]),Town.v2(q[k+1]),Town.v2(p[k+1])])
			t.add_paved_polygon(floor_,(p[k].y+p[k+1].y)*.5)
		if i%3!=1:face(p[0]-U*.045,q[0]-U*.045,q[4]-U*.045,p[4]-U*.045,ends[0][1],ends[1][1],Color("45443a"),Color("4c4a40"),Rect2(run+.02,.02,span,4.))
		# The beam that carries the railing, a finger above the paving.
		var a:Vector3=ends[0][2]
		var b:Vector3=ends[1][2]
		var oa:Vector3=ends[0][3]
		var ob:Vector3=ends[1][3]
		var beam:=Color("a9a59b").lightened(tone*.5)
		face(a-oa*.26+U*.028,b-ob*.26+U*.028,b+ob*.03+U*.028,a+oa*.03+U*.028,U,U,beam,beam,Rect2(run+.02,.02,span,.29))
		face(a-oa*.26-U*.19,b-ob*.26-U*.19,b-ob*.26+U*.028,a-oa*.26+U*.028,-oa,-ob,beam,beam,Rect2(run+.02,.02,span,.22))
		face(b+ob*.03-U*.12,a+oa*.03-U*.12,a+oa*.03+U*.028,b+ob*.03+U*.028,ob,oa,beam,beam,Rect2(run+.02,.02,span,.15))
		if i==0 or i==rows.size()-2:
			var side:PackedVector3Array=p if i==0 else q
			for k in 4:
				var l:=side[k] if i==0 else side[k+1]
				var r:=side[k+1] if i==0 else side[k]
				var n:=-along if i==0 else along
				face(r-U*.6,l-U*.6,l,r,n,n,shades[k],shades[k],Rect2(.02,.02,l.distance_to(r),.6))
			var end:Vector3=a if i==0 else b
			var o:Vector3=oa if i==0 else ob
			var n_:=-along if i==0 else along
			var e1:=end-o*.26+U*.028
			var e2:=end+o*.03+U*.028
			face(e1-U*.6,e2-U*.6,e2,e1,n_,n_,beam,beam,Rect2(.02,.02,.29,.6))
		run+=span
	# Fenced head of the outfall, seen from the street at 529, -24.1.
	var best:=0
	for i in rows.size():
		if Vector2(rows[i][2],rows[i][3]).distance_to(Vector2(522.6,-35.2))<Vector2(rows[best][2],rows[best][3]).distance_to(Vector2(522.6,-35.2)):best=i
	var w:=Vector3(rows[best][0],0,rows[best][1])
	var out_:=(Vector3(rows[best][2],0,rows[best][3])-w).normalized()
	var f:=Transform3D(Basis(U.cross(out_),U,out_),w+out_*2.35+U*-16.83)
	part(f,-U*.9,2.7,.9,2.5,Color("a5a197"),"stone")
	fence(f*Vector3(-1.25,0,-1.15),f*Vector3(1.25,0,-1.15),ALU)
	for s:float in [-1.25,1.25]:fence(f*Vector3(s,0,-1.15),f*Vector3(s,0,1.15),ALU)

func face(a:Vector3,b:Vector3,c:Vector3,e:Vector3,na:Vector3,nb:Vector3,low_:Color,up:Color,uv:Rect2,turned:=false) -> void:
	# A quad with its own normals at both ends and a change of tone upwards.
	if (b-a).cross(e-a).dot(na)<0.:
		var keep:=[a,c,na]
		a=b
		b=keep[0]
		c=e
		e=keep[1]
		na=nb
		nb=keep[2]
	t.quad("stone",a,b,c,e,low_,uv)
	if t.restoring:return
	var q=t.parts["stone|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n:int=q.n.size()
	for k in 4:
		var normal:=na if k==0 or k==3 else nb
		var way:=(b-a-normal*(b-a).dot(normal)).normalized()
		q.n[n-4+k]=normal
		q.c[n-4+k]=low_ if k<2 else up
		if turned:
			# The board marks of the concrete run level, along the shore.
			q.u[n-4+k]=Vector2(q.u[n-4+k].y,q.u[n-4+k].x)
			way=normal.cross(way)
		for j in 3:q.t[(n-4+k)*4+j]=way[j]

func planting_strip(first:Vector3,along:Vector3,inland:Vector3,count:int,spacing:float)->Array:
	# A common setback preserves a continuous hedge. At a ramp or a
	# junction only plant the contiguous part with enough earth for roots.
	var best:=[]
	var most:=0
	var ref:=t.world.ground(first.x,first.z)
	for trial in 13:
		var candidate:=[]
		for k in count:
			var p:=first+inland*(trial*.235)+along*(k*spacing)
			var m:=t.world.on(p.x,p.z)
			var allowed:=maxf(m.r,m.g)<.148 and m.b<.28 and t.water_at(p.x,p.z)< -300.
			if allowed:
				var y:=t.world.ground(p.x,p.z)
				allowed=absf(ref-y)<1.07 and absf(y-t.world.ground(p.x-inland.x*.45,p.z-inland.z*.45))<.246
			if allowed:
				for v:Vector3 in [along,-along,inland,-inland]:
					var q:=p+v*.391
					var near:=t.world.on(q.x,q.z)
					if maxf(near.r,near.g)>.29 or near.b>.33 or t.water_at(q.x,q.z)>-300.:
						allowed=false
						break
			if allowed:
				candidate.append(t.gy(p.x,p.z))
			else:
				candidate=[]
			if candidate.size()>most:
				most=candidate.size()
				best=candidate.duplicate()
		if most==count:break
	return best if most>=3 else []

func verge(pos:Vector3,axes:Basis)->void:
	# Free-standing shrubs of different ages, about a stride apart. Offsets
	# and sizes come from the place, not from the generator of the stones.
	var line:=planting_strip(pos-axes.x*.94-axes.z*1.11,-axes.x,-axes.z,5,1.13)
	var gen:=RandomNumberGenerator.new()
	for p:Vector3 in line:
		gen.seed=hash(Vector2i(roundi(p.x*71.),roundi(p.z*71.)))
		var q:=p+axes.x*gen.randf_range(-.17,.17)+axes.z*gen.randf_range(-.23,.13)
		var size:=gen.randf_range(.78,1.16)
		shrubs.append(Transform3D(axes.scaled_local(Vector3(size*gen.randf_range(.91,1.07),size,size)),t.gy(q.x,q.z)))

func clear_for_lamp(v: Vector2,id: int) -> bool:
	for p in [Vector2(545,50),Vector2(783,-47),Vector2(683,-52),Vector2(546,-17),
			Vector2(623,-118),Vector2(620,-154),Vector2(424,2),Vector2(886,2),Vector2(886,35)]:
		if p.distance_to(v)<8.6:return false
	if id==1 and (v.distance_to(Vector2(355,-170))<13. or v.distance_to(Vector2(390,-155))<9.44 or v.distance_to(Vector2(478,-115))<9.4 or v.distance_to(Vector2(405,-49))<8.48):return false
	return t.water_at(v.x,v.y)< -300

func sit(f: Transform3D) -> void:
	seats.append(f)
	t.d.benches.append({"name":"","x":f.origin.x,"z":f.origin.z,"dx":f.basis.z.x,"dz":f.basis.z.z,"custom":true,"view":0})
	rect(f,1.86,.55)

# A sawn board with actual bevels in the silhouette. The cross-section
# goes from the underside up the front edge; the grain follows the length.
func slat(f:Transform3D,span:float,depth:float,col:Color) -> void:
	var r := .006
	var h := .023
	var d := depth*.5
	var section := PackedVector2Array([Vector2(-h+r,d),Vector2(h-r,d),
		Vector2(h,d-r),Vector2(h,r-d),Vector2(h-r,-d),Vector2(r-h,-d),
		Vector2(-h,r-d),Vector2(-h,d-r)])
	var ends := f.basis.x*(span*.5)
	var tint := col.darkened(.138)
	for i in 8:
		var a := section[i]
		var b := section[(i+1)%8]
		var p := f*Vector3(0,a.x,a.y)
		var q := f*Vector3(0,b.x,b.y)
		var wood := col.lightened(.041) if i%2 else col
		t.quad("wood",p-ends,p+ends,q+ends,q-ends,wood,Rect2(0,0,span,a.distance_to(b)))
		t.quad("wood",p+ends,q+ends,f.origin+ends,f.origin+ends,tint,Rect2(0,0,a.distance_to(b),h))
		t.quad("wood",q-ends,p-ends,f.origin-ends,f.origin-ends,tint,Rect2(0,0,a.distance_to(b),h))

func dock_seat() -> void:
	var steel := Color("394548")
	var bolt := Color("888982")
	var planks:=[Color("996039"),Color("aa7040"),Color("935834"),Color("a96e45"),Color("a66b3e")]
	var front:=Transform3D(Basis(R,-.041),Vector3(0,.448,0))
	var back:=Transform3D(Basis(R,-.217),Vector3(0,.516,-.231))
	for i in 5:slat(front.translated_local(B*(2-i)*.101),2.066,.093,planks[i])
	for i in 4:slat(back.translated_local(U*(.061+i*.101)).rotated_local(R,PI*.5),2.066,.092,planks[(i+3)%5])
	for s:int in [-1,1]:
		var x:=s*.761
		var steel_bar:=front.translated_local(Vector3(x,-.067,.001))
		part(steel_bar,Vector3(0,-.021,0),.072,.066,.512,steel,"enamel")
		var base:=R*x
		pipe([base+B*.149+U*.014,base+B*.16+U*.384,
			base-B*.187+U*.374,base-B*.169+U*.012],.035,steel,"enamel",9)
		var heel:=back * Vector3(x,-.113,-.053)
		rod(base-B*.192+U*.344,heel,.028,steel)
		rod(heel,back*Vector3(x,.398,-.053),.035,steel,"enamel",8)
		for foot in [base+B*.149,base-B*.169]:
			rod(foot,foot+U*.019,.08,steel,"enamel",12)
			for k:int in [-1,1]:
				var pin:Vector3=foot+R*.056*k+U*.018
				rod(pin,pin+U*.011,.012,bolt,"steel",6)
		for i in 5:
			var p:=front*Vector3(x,.0225,(2-i)*.101)
			rod(p,p+front.basis.y*.003,.009,bolt,"steel",8)
		for i in 4:
			var p:=back*Vector3(x,.061+i*.101,.022)
			rod(p,p+back.basis.z*.004,.01,bolt,"steel",8)

func seat() -> void:
	var f := Transform3D()
	for s in [-.718,.718]:
		var a: Vector3 = R*s
		pipe(PackedVector3Array([a+B*.202-U*.145,a+B*.202+U*.407,a-B*.233+U*.407,a-B*.334+U*.952]),.033,METAL)
		rod(a-B*.193-U*.154,a-B*.193+U*.433,.037,METAL)
		pipe(PackedVector3Array([a+B*.155+U*.389,a+B*.155+U*.686,a-B*.287+U*.686]),.026,METAL)
	for j in 6:
		part(f,Vector3(0,.42,.201-.082*j),1.96,.041,.072,CEDAR,"wood")
	var tr := f.rotated_local(R,-.179)
	for j in 4:
		part(tr,Vector3(0,.561+j*.093,-.126),1.96,.082,.041,PLANK,"wood")

func shore_lamp() -> void:
	var dark:=Color("2d3237")
	rod(-U*.23,U*3.664,.064,dark,"enamel",9,.042)
	rod(-U*.13,U*.266,.092,dark,"enamel",9,.068)
	for s:int in [-1,1]:
		var a:=U*(3.747 if s<0 else 3.306)
		var b:=a+Vector3(0,.694,.482*s)
		rod(a-U*.12,b,.039,dark,"enamel",7)
		var fixture:=Transform3D(Basis(R,.904*s),a.lerp(b,.9))
		part(fixture,Vector3(0,-.076,0),.142,.085,.511,dark,"enamel")
		part(fixture,Vector3(0,-.081,.008),.098,.009,.432,Color("fff0d4"),"lamp")

func standard() -> void:
	rod(-U*.133,U*3.711,.068,IRON,"steel",10,.041)
	rod(-U*.156,U*.473,.119,METAL,"enamel",10,.083)
	for s in [-1,1]:
		var line := PackedVector3Array()
		for i in 15:
			var a := i*PI/14.
			line.append(R*(s*.363*(1-cos(a)))+U*(3.52+.522*sin(a)))
		pipe(line,.028,IRON)
		var p := line[14]
		rod(p-U*.091,p+U*.042,.193,IRON,"enamel",16,.051)
		rod(p-U*.19,p-U*.084,.038,CHALK,"lamp",14,.152)
		rod(p-U*.214,p-U*.167,.046,IRON)

func bollard() -> void:
	rod(-U*.14,U*.928,.073,METAL)
	rod(U*.767,U*1.029,.064,CHALK,"lamp",10)
	for h in [.806,.874,.942,1.024]:rod(U*h,U*(h+.021),.076,METAL)
	rod(U*1.044,U*1.109,.079,IRON,"enamel",10,.043)

func rock() -> void:
	ball(Vector3.ZERO,Vector3(.992,.81,1.071),Color.WHITE,"stone",7)

func arrange() -> void:
	for i in range(13):
		var x := 683.7+10.41*i
		# Along the beach wall the lamps stand on the inland side of the walk.
		var z := 128.57-(x-684)*.037
		if i>2:z=135.1-(x-714.9)*.1055
		var tr := Transform3D(Basis(U,.036),t.gy(x,z))
		if i not in [2,3,7]:
			linings.append(tr)
			t.lamp_pos.append(tr.origin+U*3.261)
			obstacle(tr.origin,.08)
		if i in [3,5,7,9,10]:continue
		sit(Transform3D(Basis(U,PI+.036),t.gy(x+2.35,z-.032)))
		var line:=planting_strip(Vector3(x+1.12,.0,z+1.698),tr.basis.x,tr.basis.z,7,.704)
		for j in line.size():
			willows.append(Transform3D(Basis(U,.036).scaled_local(Vector3(1.,.573+.295*absf(sin(i+j)),.94)),line[j]))
	# Photographs show three steep, parallel fan jets in the large pond.
	for p: Vector3 in [Vector3(597.9,low,2.7),Vector3(797.3,low,23.2),Vector3(859.9,low,9.9)]:
		rod(p-U*.081,p+U*.05,1.13,IRON,"enamel",20)
		for j in 3:
			var angle := TAU*j/3.+.271
			var dir := R*cos(angle)+B*sin(angle)
			for k: int in [-1,0,1]:
				var base := p+dir*.763+U*.064
				var target := p-dir*(3.36+1.566*k)
				var height_ := 4.77-.743*k
				preload("res://game/jet.gd").add(t,base,target,height_,Color("b1edf7"),false,.249,484)
		t.small_lamp(p+U*.428,.48)

func tables() -> void:
	# Central stage and tables with pale green fabric parasols.
	var stage_ := Transform3D(Basis(U,2.43),Vector3(547,low+.867,44.22))
	var apron := stage_.translated_local(Vector3(0,0,-6.183))
	part(apron,Vector3(0,-.31,0),6.42,.621,4.11,Color("9b9d97"),"wood")
	t.add_deck(apron,6.42,4.11,apron.origin.y+.328)
	for j in 35:
		part(apron,Vector3((j-17)*.183,.302,0),.177,.029,4.155,DECK_COLOR,"wood")
	for s in [-1,1]:
		var p := stage_.translated_local(Vector3(s*3.23,0,3.845))
		parasol(p,Color("c5ce79"))
		rod(p.origin+U*.714,p.origin+U*.767,.784,CREAM,"paint",24)
		obstacle(p.origin,.763)
		for j in 3:
			var angle := TAU*j/3
			var seat_ := p.rotated_local(U,angle).translated_local(Vector3(0,0,1.216))
			rod(seat_.origin,seat_.origin+U*.416,.047,IRON)
			rod(seat_.origin+U*.413,seat_.origin+U*.478,.263,CEDAR,"wood",18)
			for k in [-.161,.161]:rod(seat_*Vector3(k,.438,.194),seat_*Vector3(k,.856,.222),.018,IRON)
			for k in 3:part(seat_,Vector3(0,.64+k*.072,.218),.449,.061,.041,PLANK,"wood")

const DECK_COLOR := Color("a2a49d")

func parasol(f: Transform3D,col: Color) -> void:
	rod(f.origin-U*.11,f.origin+U*2.966,.038,CHALK,"enamel",10)
	for i in 10:
		var a := f.rotated_local(U,TAU*i/10.)
		var b := f.rotated_local(U,TAU*(i+1)/10.)
		var p := a*Vector3(0,2.94,.04)
		var q := b*Vector3(0,2.94,.04)
		var c := a*Vector3(0,2.34,1.894)
		var d := b*Vector3(0,2.34,1.894)
		var tone := col if i%2 else col.lightened(.23)
		var uv := Rect2(0,0,1,1)
		t.quad("paint",p,c,d,q,tone,uv)
		t.quad("paint",q,d,c,p,tone,uv)
		t.quad("paint",c,d,d-U*.129,c-U*.129,tone,uv)
		rod(p-U*.043,c-U*.031,.016,ALU,"enamel",6)
