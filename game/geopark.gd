extends "res://game/commercial.gd"
## Lawn and trail loop at Dobrolyubova. The round pad and the smaller rectangular clearing
## are visible on the aerial, their furnishings are an interpretation.
const CENTRE:=Vector3(839.3,-16.46,787.1)
const GREY:=Color("c2baae")
const SLAB:=Color("9b9891")
const SAND:=Color("b48562")
const IRON:=Color("3c5057")
const SALMON:=Color("b7614c")
const ORANGE:=Color("bd572a")
const IVY:=Color("326454")
var lamps:=[]
var shrubs:=[]
var bins:=[]
var blooms:=[]
var colours:=[]

func build()->void:
	materials(314677477)
	var f:=Transform3D(Basis(U,.882),CENTRE)
	shore()
	circle_paving(f)
	court(Transform3D(Basis(U,.807),Vector3(835.468,-13.013,752.82)))
	var left:=PackedVector2Array([Vector2(787.186,855.54),Vector2(811.6,825.817),Vector2(847.76,781.88),Vector2(894.42,725.19)])
	var right:=PackedVector2Array([Vector2(907.24,735.05),Vector2(885.426,771.14),Vector2(875.454,794.825),Vector2(864.19,810.16),Vector2(843.55,830.66),Vector2(826.37,845.608),Vector2(816.53,855.26),Vector2(809.26,859.47)])
	# Replace map-inferred seats on the lower path with the photographed row.
	for i in range(t.d.benches.size()-1,-1,-1):
		var row:Dictionary=t.d.benches[i]
		var point:=Vector2(row.x,row.z)
		for j in range(1,right.size()):
			if Geometry2D.get_closest_point_to_segment(point,right[j-1],right[j]).distance_to(point)<3.591:
				t.d.benches.remove_at(i)
				break
	outline(left,2.053)
	lowerside(right)
	for item in [[795.41,840.594],[822.871,806.234],[861.375,759.422],[881.964,735.126]]:
		var b:=Transform3D(f.basis,t.gy(item[0],item[1]))
		seat(b,-2.61)
	for a in [pos(f,-6.963,.06,-2.856),pos(f,6.884,.06,-2.718)]:
		add_lamp(lamps,a)
	# Plant in clumps along the outside edge, keeping junctions open.
	for q in [[810.1,809.9],[849.,761.],[858.94,743.37],[880.9,791.9],[828.7,852.64]]:
		for i in 8:
			var p:=t.gy(q[0]+i*.63,q[1]-i*.79)
			if t.world.on(p.x,p.z).g>.19 or p.y < -16.918:continue
			shrubs.append(Transform3D(Basis(U,i*.541).scaled_local(Vector3(1.194,.816,1.283)),p))
	var forest:=preload("res://game/woodland.gd").new(t)
	t.many(t.shape(forest.bin_mesh),bins,[],146.)
	t.many(t.hedge,shrubs,[],190.)
	t.many(t.shape(twin_lamp),lamps,[],380.)
	t.many(preload("res://game/boulevard.gd").blossoms(),blooms,colours,126.)

func seat(f:Transform3D,z:float)->void:
	var q:=pos(f,0,0,z)
	q.origin=t.gy(q.origin.x,q.origin.z)
	t.d.benches.append({name="",x=q.origin.x,z=q.origin.z,dx=q.basis.z.x,dz=q.basis.z.z,view=0})
	var bin_:=pos(q,1.883,0,.0)
	bin_.origin=t.gy(bin_.origin.x,bin_.origin.z)
	bins.append(bin_)
	obstacle(bin_.origin,.187)

func circle_paving(f:Transform3D)->void:
	const RINGS:=[.0,2.38,2.875,6.963,7.36,7.812]
	for j in 5:
		var outer:float=RINGS[j+1]
		var inner:float=RINGS[j]
		for k in 64:
			var a:=f.rotated_local(U,k*TAU/64.)
			var b:=f.rotated_local(U,(k+1)*TAU/64.)
			var col:Color=[SLAB,SALMON,GREY,SALMON,SLAB][j]
			t.quad("paver",a*Vector3(0,.071,outer),b*Vector3(0,.071,outer),
				b*Vector3(0,.071,inner),a*Vector3(0,.071,inner),col,Rect2(0,0,outer*TAU/64.,outer-inner))
			if j==4:
				t.quad("stone",a*Vector3(0,-.394,outer),b*Vector3(0,-.394,outer),
					b*Vector3(0,.068,outer),a*Vector3(0,.068,outer),SLAB,Rect2(0,0,.77,.453))
	t.add_disc(f.origin+U*.071,7.812)
	# Only a small centre bed is shown. No invented memorial or names.
	rod(f.origin,f.origin+U*.429,2.036,SLAB,"stone",54,2.11)
	rod(f.origin+U*.408,f.origin+U*.522,2.206,GREY,"stone",54)
	rod(f.origin+U*.492,f.origin+U*.541,2.061,Color("503c2f"),"stone",48)
	obstacle(f.origin,2.173,28)
	for i in 346:
		var angle:=dice.randf()*TAU
		var r:=sqrt(dice.randf())*1.989
		var h:=dice.randf_range(.27,.423)
		var m:=pos(f,r*cos(angle),.534,r*sin(angle),angle*4.73)
		blooms.append(m.scaled_local(Vector3(.485,h,.46)))
		colours.append(Color(.0 if r<1.438 else 1.,dice.randf(),dice.randf()))
	var p:=pos(f,-3.891,.071,-4.668)
	for s in [-1,1]:
		var root:=p*Vector3(1.16*s,.0,.0)
		rod(root,root+U*1.584,.042,IRON,"steel")
		obstacle(root,.066)
	part(p,U*1.133,2.866,.468,.096,IVY,"enamel")
	letters("АЛЛЕЯ ГЕОФИЗИКОВ",pos(p,0,1.377,.054),2.412,.174,FRAME,.012)
	t.rail(Town.v2(p.origin-p.basis.x*1.294),Town.v2(p.origin+p.basis.x*1.294))

func outline(path:PackedVector2Array,offset:float)->void:
	for k in range(1,path.size()):
		var p:=path[k-1]
		var q:=path[k]
		var right:=p.direction_to(q).rotated(PI*.5)
		var n:=ceili(p.distance_to(q)/1.386)
		for j in n:
			for s in [-1,1]:
				var bias:Vector2=right*offset*s
				var a:=p.lerp(q,(j+.006)/n)+bias
				var b:=p.lerp(q,(j+.994)/n)+bias
				var start:=t.gy(a.x,a.y)
				var finish:=t.gy(b.x,b.y)
				if start.distance_to(CENTRE)<8.124 or finish.distance_to(CENTRE)<8.124:continue
				if start.y< -17.291 or finish.y< -17.291:continue
				var vx:=start.direction_to(finish)
				var vz:=vx.cross(U).normalized()
				var tr:=Transform3D(Basis(vx,vz.cross(vx),vz),(start+finish)*.5)
				part(tr,-U*.178,start.distance_to(finish),.222,.132,SLAB,"stone")

func court(f:Transform3D)->void:
	part(f,-U*.583,23.41,.671,17.264,SAND,"paint")
	t.add_deck(f,23.41,17.264,f.origin.y+.088)
	for s:int in [-1,1]:
		part(f,Vector3(.0,.089,s*4.5),18.034,.009,.054,FRAME)
		for x in [3.,9.]:
			part(f,Vector3(x*s,.089,.0),.054,.009,9.,FRAME)
		var p:=f*Vector3(.0,.0,5.1*s)
		rod(p,p+U*2.761,.062,IVY,"enamel")
		rod(p+U*2.672,p+U*2.77,.066,CHALK,"enamel")
		obstacle(p,.093)
		var bar:=f*Vector3(.0,1.476,4.522*s)
		rod(bar,bar+U*.993,.028,ORANGE,"enamel")
		var q:=pos(f,0,0,7.644*s)
		for k in 2:
			var x:=f.basis.x*(k*3.4-1.7)
			t.d.benches.append({name="",x=q.origin.x+x.x,z=q.origin.z+x.z,dx=-s*f.basis.z.x,dz=-s*f.basis.z.z,view=0})
	for j in 11:
		var p:=f*Vector3(0,1.478+.098*j,-4.537)
		rod(p,p+f.basis.z*9.074,.022 if j in [0,10] else .006,FRAME if j in [0,10] else DARK,"enamel",5)
	for k in 91:
		var p:=f*Vector3(0,1.478,(k-45)*.1)
		rod(p,p+U*.984,.006,DARK,"enamel",5)
	t.rail(Town.v2(f.origin-f.basis.z*5.068),Town.v2(f.origin+f.basis.z*5.068))

func lowerside(route:PackedVector2Array)->void:
	var path:=Curve2D.new()
	for p in route:path.add_point(p)
	var length:=path.get_baked_length()
	for dist:float in [9.,20.,32.6,45.3,59.72,74.,95.,109.77,125.9,138.6]:
		var dir:=path.sample_baked(dist-.334).direction_to(path.sample_baked(dist+.334))
		var front:=dir.rotated(PI*.5)
		var center:=path.sample_baked(dist)-front*2.087
		var tr:=Transform3D(Basis(U,atan2(front.x,front.y)),t.gy(center.x,center.y))
		grey_seat(tr)
		var v:=tr*Vector3(1.622,.0,.019)
		bins.append(Transform3D(tr.basis,t.gy(v.x,v.z)))
		obstacle(v,.194)
	for d in [3.83,15.92,27.14,40.,52.19,64.14,77.06,90.34,102.64,115.91,129.36,141.98]:
		var dir:=path.sample_baked(d-.432).direction_to(path.sample_baked(d+.432))
		var front:=dir.rotated(PI*.5)
		var p:=path.sample_baked(d)-front*3.23
		var h:=t.gy(p.x,p.y)
		var axis:=Transform3D(Basis(U,atan2(front.x,front.y)),h)
		var skyblue:=Color("82b9c5")
		rod(h-U*.128,h+U*3.911,.074,skyblue,"enamel",12,.049)
		rod(h+U*3.681,h+U*3.906+axis.basis.z*.447,.051,skyblue,"steel")
		part(axis,Vector3(0,3.825,.434),.182,.074,.634,IRON,"steel")
		part(axis,Vector3(0,3.803,.489),.155,.044,.46,CHALK,"lamp")
		t.small_lamp(axis*Vector3(0,3.54,.675),.414)
		obstacle(h,.086)
	# Recessed sitting bay by the diagonal connection to the flats.
	for s in [-1,1]:
		var p:Vector2=Vector2(866.64,810.311)+Vector2(.725,-.689)*1.458*s
		var a:=.766+PI if s>0 else .766
		grey_seat(Transform3D(Basis(U,a),t.gy(p.x,p.y)))
	for i in 40:
		var s:=dice.randf_range(11.,length-6.)
		var p:=path.sample_baked(s)
		var dir:=path.sample_baked(s-.55).direction_to(path.sample_baked(s+.55))
		var q:=p-dir.rotated(PI*.5)*dice.randf_range(5.1,19.5)
		if (q-Vector2(927.43,758.65)).length()<18.45:continue
		var loc:=t.world.on(q.x,q.y)
		if loc.r>.087 or loc.g>.084:continue
		var h:=t.gy(q.x,q.y)
		var bush:=Transform3D(Basis(U,dice.randf()*TAU),h)
		var scale_:=dice.randf_range(.526,1.04)
		shrubs.append(bush.scaled_local(Vector3(1.53,.825,1.39)*scale_))

func grey_seat(f:Transform3D)->void:
	var slat:=Color("b8bfbd")
	for i in 5:part(f,Vector3(0,.388,.253-i*.109),1.953,.053,.092,slat,"wood")
	for i in 6:
		var p:=pos(f,0,.457+i*.09,-.248-i*.032).rotated_local(R,-.332)
		part(p,Vector3.ZERO,1.953,.079,.053,slat,"wood")
	for s in [-1,1]:
		var q:=pos(f,.789*s,.0,.0)
		part(q,Vector3(0,-.183,0),.143,.555,.516,IRON,"steel")
		part(q,Vector3(0,-.037,.0),.239,.069,.588,SLAB,"stone")
		part(pos(q,0,.352,-.268).rotated_local(R,-.335),Vector3.ZERO,.088,.639,.068,IRON,"steel")
	var p:=f.origin
	var n:=f.basis.z
	t.d.benches.append({name="",x=p.x,z=p.z,dx=n.x,dz=n.z,view=0,custom=true})

func shore()->void:
	var reeds:=[]
	var grass:=[]
	var geo:Dictionary=t.d.water[3]
	var lake:Array=geo.poly
	var water:float=geo.y
	for i in range(1,lake.size()):
		var p:=Vector2(lake[i-1][0],lake[i-1][1])
		var q:=Vector2(lake[i][0],lake[i][1])
		var n:=ceili(p.distance_to(q)/.38)
		var outward:=p.direction_to(q).rotated(-PI*.5)
		var concrete:=Color("8c8576")
		# Sloping concrete channel sides. Match the top to the bank
		# instead of placing boulders on the walking surface.
		var ne:=ceili(p.distance_to(q)/3.17)
		for j in ne:
			var a:=p.lerp(q,j/float(ne))
			var b:=p.lerp(q,(j+.999)/ne)
			var va:=Vector3(a.x,water,a.y)
			var vb:=Vector3(b.x,water,b.y)
			var incoming:=Vector3(outward.x,0,outward.y)
			var axis:=(vb-va).normalized()
			var tr:=Transform3D(Basis(axis,U,-incoming),(va+vb)*.5)
			part(tr.rotated_local(R,.422),-U*.091,va.distance_to(vb),.222,1.55,concrete,"stone")
		for j in n:
			var base:=p.lerp(q,(j+.516)/n)
			var lush:=sin(base.x*.379+base.y*.86)+sin(base.y*.714)
			var left:=i<=3
			for k in (3 if left else 2):
				var r:=.357+k*.328+dice.randf_range(-.189,.23)
				var x:=base+outward*r
				var f:=Transform3D(Basis(U,dice.randf()*TAU),t.gy(x.x,x.y))
				if f.origin.y>water+.877 or f.origin.y<water-.379:continue
				f.origin.y=maxf(f.origin.y,water+r*.412)
				var size:=dice.randf_range(.541,.962)*(1.+.093*lush)
				if k==0 and lush>.21 and left:
					reeds.append(f.scaled_local(Vector3.ONE*size))
				elif left or lush>-.945 or dice.randf()<.546:
					grass.append(f.scaled_local(Vector3(size,size*(1.276 if left else .967),size)))
	# A solid outlet wall and a low, round silt bar at the quiet end.
	var outlet:=Vector3(796.578,water,864.486)
	var frame_:=Transform3D(Basis(U,-.59),outlet)
	part(frame_,-U*.744,5.87,1.367,.677,GREY,"stone")
	part(frame_,U*.612,5.97,.183,.741,SLAB,"stone")
	t.add_deck(frame_,5.97,.75,water+.795)
	var bar:=Vector3(804.12,water-.072,855.085)
	ball(bar,Vector3(1.322,.121,1.229),Color("645344"),"stone",26)
	var garden:=preload("res://game/mekhebbet.gd").new(t)
	garden.rng.seed=401327
	t.many(t.shape(garden.rushes),reeds,[],112.,false)
	t.many(t.shape(tussock),grass,[],127.,false)

func tussock()->void:
	var blade:=ShaderMaterial.new()
	blade.shader=preload("res://game/sh/tussock.gdshader")
	t.mats.tussock=blade
	var rng:=RandomNumberGenerator.new()
	rng.seed=34872
	for i in 43:
		var a:=i*2.399963
		var f:=Transform3D(Basis(U,a),Vector3.ZERO)
		var h:=rng.randf_range(.374,.922)
		var w:=rng.randf_range(.009,.028)
		var k:=rng.randf()
		var tint:=Color("71753f").lerp(Color("ac9f5a"),k)
		var start:=rng.randf_range(.012,.296)
		var ext:=rng.randf_range(.153,.482)
		var run:=rng.randf_range(.22,.526)
		var bend:=rng.randf_range(-.168,.168)
		var width:=w
		var p:=f*Vector3(0,-.157,start)
		for j in range(1,5):
			var s:=j*.25
			var q:=f*Vector3(bend*s*s,-.157+h*(1.38*s-run*s*s),start+ext*s*s)
			var w2:=w*(1.-s*s)
			var x:=f.basis.x
			t.quad("tussock",p-x*width,p+x*width,q+x*w2,q-x*w2,tint,Rect2(0,1.-s,1,.25))
			p=q
			width=w2
