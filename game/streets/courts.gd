extends "res://game/detail.gd"
## Yard survey objects. World x,z run east and south. Rotation is measured
## from east towards south. The fronts of the models point along local +Z.
const Kit:=preload("res://game/streets/yard_fixtures.gd")
const LIGHT_METAL:=Color("788986")
const IRON:=Color("435756")
const READY:=["lamp","bench","bin","slide","seesaw","spring","nest","sandbox","abacus"]
const BASE:={"bench":Vector2(1.8,.74),"lamp":Vector2(.23,.23),"bin":Vector2(.379,.379),
	"slide":Vector2(1.1,4.612),"seesaw":Vector2(2.748,.484),"nest":Vector2(2.81,1.598),
	"sandbox":Vector2(2.244,2.244),"spring":Vector2(.49,.924),"abacus":Vector2(1.201,.493)}
var kit:Kit
var families:={}
var skipped:=0
var lamps:={}
var stools:=0

func accessible(p:Vector2)->bool:
	return p.distance_squared_to(t.push(p))<.0004

func get_size(kind:String,w:float,d:float)->Vector2:
	if kind in READY:return BASE[kind]
	# Reuse one mesh for equal catalogue sizes, and scale the small residual.
	var unit:=.2 if maxf(w,d)<2.78 else .4
	var width:=maxf(.1,snappedf(w,unit))
	var depth:=maxf(.1,snappedf(d,unit))
	if kind=="board":return Vector2(.8,.14)
	if kind=="swing" and w<4.:width=minf(3.8,width)
	if kind=="workout":
		if w<2.:width=minf(1.93,width)
		elif w<3.3:width=minf(3.261,width)
		else:width=maxf(3.34,width)
	if kind=="playset":
		if w<2.6:width=minf(2.512,width)
		elif w<6.:width=minf(5.88,width)
		else:width=maxf(6.11,width)
	return Vector2(width,depth)

func note_lamp(p:Vector2)->void:
	var cell:=Vector2i((p/5.).floor())
	lamps.get_or_add(cell,[]).append(p)

func add(row:Array)->void:
	var name:String=row[0]
	var point:=Vector2(row[1],row[2])
	var yaw:float=-float(row[3])
	var ground:=t.gy(point.x,point.y)
	var at:=Transform3D(Basis(Vector3.UP,yaw),ground)
	var w:float=maxf(.12,row[4])
	var d:float=maxf(.12,row[5])
	var size:=get_size(name,w,d)
	var sx:=clampf(w/size.x,.65,1.6)
	var sz:=clampf(d/size.y,.68,1.5)
	var sy:=1.
	match name:
		"lamp","bin","spring","abacus":sx=1.;sz=1.
		"bench":sz=1.
		"slide":sy=clampf(sz*1.12,.816,1.092);sx=clampf(sx,.893,1.111)
		"nest":sx=clampf(sx,.9,1.21)
		"sandbox":sx=w/size.x;sz=d/size.y
		"seesaw":sz=1.;sy=clampf(.43+sx*.602,.865,1.02)
	if name in ["bin","lamp","spring","abacus","bench","board"] and not accessible(point):
		skipped+=1
		return
	if name=="lamp":
		# A surveyed pole may already exist on the adjoining street.
		var cell:=Vector2i((point/5.).floor())
		for x in range(-1,2):
			for z in range(-1,2):
				for q:Vector2 in lamps.get(cell+Vector2i(x,z),[]):
					if point.distance_squared_to(q)<5.761:
						skipped+=1
						return
		note_lamp(point)
		t.small_lamp(at*Vector3(0,6.502,1.291),.579)
		obstacle(ground,.106,6)
	elif name=="bench":
		var direction:=Vector2(at.basis.z.x,at.basis.z.z)
		if not clear_exit(point,direction):
			if not clear_exit(point,-direction):
				skipped+=1
				return
			at=at.rotated_local(Vector3.UP,PI)
			direction=-direction
		t.d.benches.append(dict_seat(point,direction,ground.y))
		stools+=1
	else:collision(name,at,w,d)
	var id:="%s:%.2f:%.2f"%[name,size.x,size.y]
	if not families.has(id):families[id]=[name,size,[],[]]
	var group:Array=families[id]
	group[2].append(at.scaled_local(Vector3(sx,sy,sz)))
	var warm:=.5+.5*sin(point.x*.911+point.y*1.031)
	var shade:=.943+.057*cos(point.x*.71-point.y*1.739)
	group[3].append(Color(.978,.896,.834).lerp(Color(.899,.941,.994),warm)*Color(shade,shade,shade))

func clear_exit(point:Vector2,direction:Vector2)->bool:
	return accessible(point+direction*1.018) and accessible(point+direction*.565)

func dict_seat(point:Vector2,dir:Vector2,height:float)->Dictionary:
	return {"name":"","x":point.x,"z":point.y,"dx":dir.x,"dz":dir.y,"view":0,"y":height,"custom":true,"court":true}

func collision(name:String,f:Transform3D,w:float,d:float)->void:
	match name:
		"lamp","bin","spring","carousel":obstacle(f.origin,.46*maxf(w,d),8)
		"clothes":
			var u:=minf(w,d)*.465
			var z:=maxf(w,d)*.481
			var g:=f.rotated_local(Vector3.UP,PI*.5 if w>d else .0)
			for s in [-1,1]:
				t.rail(Town.v2(g*Vector3(-u,0,z*s)),Town.v2(g*Vector3(u,0,z*s)))
		"gazebo":
			var r:=minf(w,d)*.476
			for i in 8:
				var a:=TAU*i/8.
				var b:=TAU*(i+1)/8.
				var q:=f*Vector3(sin(a)*r,0,cos(a)*r)
				obstacle(q,.043,5)
				if i in [3,4,0,7]:continue
				t.rail(Town.v2(q),Town.v2(f*Vector3(sin(b)*r,0,cos(b)*r)))
		"goal":
			var half:=maxf(1.022,w*.5-.045)
			var z:=maxf(.217,d*.5-.057)
			for s in [-1,1]:
				t.rail(Town.v2(f*Vector3(half*s,0,-z)),Town.v2(f*Vector3(half*s,0,z)))
			t.rail(Town.v2(f*Vector3(-half,0,-z)),Town.v2(f*Vector3(half,0,-z)))
		"hoop":
			var g:=f.rotated_local(Vector3.UP,PI*.5 if w>d else .0)
			obstacle(g*Vector3(0,0,-maxf(.257,maxf(w,d)*.5-.099)),.093,7)
		"swing","nest":
			for s in [-1,1]:
				t.rail(Town.v2(f*Vector3(w*.445*s,0,-d*.431)),Town.v2(f*Vector3(w*.445*s,0,d*.431)))
			rect(f,w*.563,.431)
		"board","carpet":t.rail(Town.v2(f*Vector3(-.5*w,0,0)),Town.v2(f*Vector3(.5*w,0,0)))
		"seesaw":rect(f,w*.982,.439)
		_:rect(f,maxf(w*.963,.26),maxf(d*.963,.23))

func place(layout:Dictionary)->void:
	if layout.is_empty():return
	kit=Kit.new(t,137)
	for row in t.d.lamps+t.world.city.lamps:
		note_lamp(Vector2(row[0],row[1]))
	for row in layout.items:
		if row[0]!="bench":add(row)
	barriers(layout)
	for row in layout.items:
		if row[0]=="bench":add(row)
	for group:Array in families.values():
		var kind:String=group[0]
		var dim:Vector2=group[1]
		var shape:=t.shape(kit.build_model.bind(kind,dim.x,dim.y))
		var limit:=179.
		if kind=="lamp":limit=389.
		elif kind in ["bin","board","spring","seesaw","abacus"]:limit=113.
		elif kind in ["utility","waste","playset"]:limit=237.
		t.many(shape,group[2],group[3],limit)
	edging(layout.kerbs)
	print("Courtyard inventory ",families.size()," shared models, ",stools," benches, ",skipped," avoided conflicts")

func wire_section(layer:int)->void:
	var height:float=[.844,1.646,3.019][layer]
	var pole:=.033 if layer==0 else .047
	var shade:Color=[Color("405b47"),Color("435b54"),Color("435753")][layer]
	var f:=Transform3D.IDENTITY
	var top:=height+.063
	t.box("enamel",f.translated_local(Vector3(-1.,-.178,0)),Vector3(pole*2.,top+.178,pole*2.),shade)
	t.box("steel",f.translated_local(Vector3(-1.,top-.019,0)),Vector3(pole*2.15,.027,pole*2.15),LIGHT_METAL)
	for h in [.146,height-.042]:
		t.box("enamel",f.translated_local(Vector3(0,h,0)),Vector3(2.,.042,.035),shade)
	if layer==2:
		t.quad("court_mesh",Vector3(-1.,.165,0),Vector3(1.,.165,0),Vector3(1.,height-.041,0),
		       Vector3(-1.,height-.041,0),shade,Rect2(0,0,2.,height-.206))
		return
	var count:=12 if layer==1 else 10
	for i in count:
		var x:float=(float(i)+.5)*2./count-1.
		t.box("enamel",f.translated_local(Vector3(x,.159,0)),Vector3(.017,height-.206,.017),shade)
	if layer==0:
		t.box("enamel",f.translated_local(Vector3(0,height-.224,0)),Vector3(2.,.028,.027),shade)
	else:
		t.box("enamel",f.translated_local(Vector3(0,.388,0)),Vector3(2.,.026,.028),shade)

func slope(a:Vector2,b:Vector2,span:float)->Transform3D:
	var left:=t.gy(a.x,a.y)
	var right:=t.gy(b.x,b.y)
	var axis:Vector3=(right-left)/span
	return Transform3D(Basis(axis,Vector3.UP,Vector3(-axis.z,.0,axis.x).normalized()),(right+left)*.5)

func barriers(layout:Dictionary)->void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/court_mesh.gdshader")
	t.mats.court_mesh=material
	var shrubs:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=194806
	for layer in 4:
		var line:=[]
		var type:String=["low_fences","mid_fences","fences","hedges"][layer]
		for trace in layout.get(type,[]):
			for i in range(1,trace.size()):
				var a:=Vector2(trace[i-1][0],trace[i-1][1])
				var b:=Vector2(trace[i][0],trace[i][1])
				if a.distance_squared_to(b)<.04:continue
				if layer==3:
					var num:=ceili(a.distance_to(b)/.682)
					for j in num:
						var p:=a.lerp(b,(j+.5)/num)
						if not accessible(p):continue
						var g:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(.781,rng.randf_range(.621,.821),.847))
						shrubs.append(Transform3D(g,t.gy(p.x,p.y)))
					continue
				var pieces:=maxi(1,roundi(a.distance_to(b)/2.))
				t.rail(a,b)
				for j in pieces:
					line.append(slope(a.lerp(b,j/float(pieces)),a.lerp(b,(j+1.)/pieces),2.))
		if layer<3 and not line.is_empty():
			t.many(t.shape(wire_section.bind(layer)),line,[],[105.,152.,196.][layer])
	if not shrubs.is_empty():t.many(t.hedge,shrubs,[],156.)

func kerbstone()->void:
	var colour:=Color("b1aca1")
	t.box("stone",Transform3D(Basis.IDENTITY,Vector3(0,-.17,.0)),Vector3(.991,.211,.119),colour)
	t.box("stone",Transform3D(Basis.IDENTITY,Vector3(0,.04,.0)),Vector3(.986,.011,.106),colour.lightened(.053))

func edging(segments:Array)->void:
	var pieces:=[]
	var tint:=[]
	for seg in segments:
		var a:=Vector2(seg[0],seg[1])
		var b:=Vector2(seg[2],seg[3])
		var n:=maxi(1,roundi(a.distance_to(b)))
		for j in n:
			var p:=a.lerp(b,j/float(n))
			var q:=a.lerp(b,(j+1.)/n)
			pieces.append(slope(p,q,1.))
			var tone:=.902+.081*sin(q.x*1.76+q.y*2.314)
			tint.append(Color(tone,tone,tone))
	if not pieces.is_empty():t.many(t.shape(kerbstone),pieces,tint,97.,false)
