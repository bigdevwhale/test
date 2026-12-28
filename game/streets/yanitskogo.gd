extends "res://game/streets/agadullina.gd"
## Line posts and tall grass of Yanitskogo and Blagodatnaya, the new white house
## by the wood, the cream house with a lantern and the ruined garage. Houses and
## plots go to private_plots.gd. Data and sources are in tools/yanitskogo.py.
const Grass := preload("res://game/streets/tall_grass.gd")


func street() -> void:
	var set_: Dictionary=t.world.city.yanitskogo
	dice.seed=1204
	Grass.plant(self,set_.tufts,1204)
	Grass.plant(self,set_.yasnaya.tufts,1109)
	var yards_ := preload("res://game/streets/private_plots.gd").new(t,range_end)
	yards_.start()
	var far: Dictionary=set_.kommunalnikov
	var clear_: Dictionary=set_.yasnaya
	for v: Dictionary in set_.homes+far.homes+clear_.homes:yards_.house(v)
	yards_.plots([set_.plots,far.plots,clear_.plots])
	yards_.display()
	materials(1016)
	volume(set_.fresh)
	turrets(set_.fresh)
	rotunda(set_.turret)
	trestle(set_.frame)
	ruin(set_.ruin,set_.slab)
	pines(set_.pines)
	for q: Array in set_.signs:crossing_sign(q)
	long_shed(set_.long)
	tent(set_.tent)
	dry_tree(set_.dry)
	ground_mats()
	var west: Variant=load("res://game/streets/kommunalnikov.gd").new(t,range_end)
	west.scene(far)
	west.corner_(clear_.corner)
	west.lean_garage(set_.corner.lean)
	var blue_: Dictionary=set_.corner.blue.duplicate()
	blue_.y=t.gy(blue_.rect[0],blue_.rect[1]).y
	volume(blue_)
	for v: Dictionary in set_.homes:
		if v.has("shutters"):west.shutters(v)
	if not t.restoring:
		for q: Array in set_.pads:pad(q)
		for q: Array in set_.lanes:roadway(q[0],q[1],q[2],q[3])
		garden_beds(set_.beds)
		for q: Array in set_.pits:pothole(q)
		for q: Array in set_.dashes:dash(q)
		for q: Array in clear_.dashes:dash(q)
	var lines := preload("res://game/streets/lesoparkovaya.gd").new(t,range_end)
	lines.wooden=false
	for run: Array in set_.poles:lines.wires(run)
	# The post on the lawn at the mouth is an old brown timber one.
	if not t.restoring:
		for k in 2:
			var q: Array=set_.poles[0][k]
			var foot: Vector3=t.gy(q[0],q[1])
			rod(foot-U*.4,foot+U*float(q[2]),.15,Color("5d4335"),"planks",9,.11)
	for q: Array in set_.twins:twin(q)
	heap(set_.rubble)
	if not t.restoring:kerb(set_.kerb,Color("a7a297"))
	load("res://game/streets/outskirts.gd").new(t,range_end).scene(set_.outskirts)
	for b: Array in set_.braces:
		var foot: Vector3=t.gy(b[0],b[1])
		obstacle(foot,.14,6)
		if not t.restoring:rod(foot-U*.4,t.gy(b[2],b[3])+U*8.,.13,Color("9a968a"),"stone",7,.09)


func twin(q: Array) -> void:
	# Two weathered poles joined at the top, with a ring of spare cable.
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.28,6)
	if t.restoring:return
	var top := p+U*float(q[2])
	for s: float in [-.22,.3]:rod(p+R*s-U*.5,top+R*s*.35,.13,Color("7d7263"),"planks",8,.09)
	part(Transform3D(Basis.IDENTITY,top),Vector3(0,-.5,0),1.3,.09,.09,Color("5a5d5c"),"steel")
	for s: float in [-.55,0.,.55]:ball(top+R*s-U*.34,Vector3(.04,.07,.04),Color("d8dad4"),"enamel",6)
	for i in 12:
		var a := TAU*i/12.
		var b := TAU*(i+1)/12.
		rod(top+Vector3(cos(a)*.3,-1.1+sin(a)*.3,.16),top+Vector3(cos(b)*.3,-1.1+sin(b)*.3,.16),.03,Color("26282a"),"enamel",5)


func heap(q: Array) -> void:
	if t.restoring:return
	for i in 26:
		var r := dice.randf()*1.15
		var a := dice.randf()*TAU
		var p: Vector3=t.gy(q[0]+cos(a)*r*1.3,q[1]+sin(a)*r)
		var size := dice.randf_range(.22,.55)
		var f := Transform3D(Basis(Vector3(dice.randf()-.5,1.,dice.randf()-.5).normalized(),dice.randf()*TAU)*Basis(R,dice.randf_range(-.6,.6)),p+U*(1.15-r)*.3)
		part(f,Vector3(0,-.05,0),size,dice.randf_range(.07,.18),size*.7,Color("8f8779").lerp(Color("6b6257"),dice.randf()),"stone")


func panel(f: Transform3D,w: float,h: float,kind: String,col: Color,post: Color) -> void:
	if kind!="based":
		super(f,w,h,kind,col,post)
		return
	part(f,Vector3(0,-.6,0),w+.1,1.,.26,post,"brickw")
	part(f,Vector3(0,.4,0),w,h-.4,.045,col,"steel_wall")
	part(f,Vector3(0,h-.03,0),w,.05,.07,col.darkened(.25),"enamel")


func turrets(v: Dictionary) -> void:
	# Cross gable and a pointed corner turret rise out of the dark roof.
	if t.restoring:return
	var f := frame_of(v.rect,float(v.y))
	var top := Color(v.top)
	var wall := Color(v.wall)
	var h: float=v.eaves
	var spec := {"wall":v.wall,"gable":v.wall,"fabric":v.fabric,"verge":v.verge}
	part(pos(f,0,0,-2.4),Vector3(0,h,0),float(v.rect[2])-.4,1.6,4.6,wall,"plaster")
	pitched(pos(f,0,0,-2.4),float(v.rect[2])-.4,4.6,h+1.6,[Vector2(1,0),Vector2(0,3.4)],spec,top,.4)
	var g := pos(f,-float(v.rect[2])*.5+.6,0,1.2)
	part(g,Vector3(0,-.4,0),3.,h+3.4,3.,wall,"plaster")
	hipped(g,3.,3.,h+3.,3.3,top,Color(v.verge),.35)


func rotunda(v: Dictionary) -> void:
	# Two storeys under a wide brown roof, a round corner towards Blagodatnaya
	# with a low tent-roofed lantern over it, brick porch on the lane.
	# Panoramas (-1254,-122) of August 2025 and (-1159,-54) of May 2025.
	var r: Array=v.rect
	var f := frame_of(r,float(v.y))
	var w: float=r[2]
	var d: float=r[3]
	var h: float=v.eaves
	var wall := Color(v.wall)
	var top := Color(v.top)
	var verge := Color(v.verge)
	volume(v)
	# The corner of the outline that is nearest to the western panorama.
	var eye := Vector3(-1254.,0,-122.)
	var side := 1
	var deep := 1
	var best := 1e9
	for i: int in [-1,1]:
		for j: int in [-1,1]:
			var p := f*Vector3(i*w*.5,0,j*d*.5)
			var l := Vector2(p.x-eye.x,p.z-eye.z).length()
			if l<best:
				best=l
				side=i
				deep=j
	var c := f*Vector3(side*(w*.5-3.),0,deep*(d*.5-3.))
	obstacle(c,4.1,16)
	var out := atan2(eye.x-c.x,eye.z-c.z)
	for k in 5:
		var g := pos(Transform3D(Basis(U,out+(k-2.)*.52),c),0,0,4.12)
		opening(pos(g,0,1.05,0),[0,0,0,1.05,1.7,"arch"])
		if k!=2:opening(pos(g,0,4.35,0),[0,0,0,.95,1.35,"arch"])
	for i in 4:
		var long_ := d if i%2 else w
		for k in 3:
			var x := long_*((k+.5)/3.-.5)
			var g := pos(side_of(f,w,d,i),x,0,0)
			if Vector2(g.origin.x-c.x,g.origin.z-c.z).length()<5.4:continue
			opening(pos(g,0,1.05,0),[0,0,0,1.15,1.6,"arch"])
			opening(pos(g,0,4.35,0),[0,0,0,1.15,1.35,"arch"])
	if t.restoring:return
	rod(c-U*2.,c+U*.5,4.2,Color(v.socle[1]),"stone",28)
	rod(c+U*.5,c+U*h,4.1,wall,"plaster",28)
	# Eaves follow the round wall and lean on the main roof.
	rod(c+U*(h-.12),c+U*(h+.08),4.75,verge,"paint",28)
	rod(c+U*(h+.08),c+U*(h+2.2),4.75,top,"steel_wall",28,2.2)
	rod(c+U*(h+1.2),c+U*(h+3.9),2.05,wall,"plaster",8)
	for k in 8:
		var g := pos(Transform3D(Basis(U,out+k*TAU/8.),c),0,h+2.3,2.02)
		part(g,Vector3(0,0,0),.92,1.3,.05,FRAME)
		part(g,Vector3(0,.07,.02),.76,1.16,.05,GLASS,"enamel")
	rod(c+U*(h+3.8),c+U*(h+3.95),2.8,verge,"paint",8)
	rod(c+U*(h+3.95),c+U*(h+6.9),2.8,Color("6f6d70"),"steel_wall",8,.05)
	# Brick porch with a gable on the side of the lane.
	var lane := side_of(f,w,d,0)
	var near := -1e9
	for i in 4:
		var g := side_of(f,w,d,i)
		var q := g.basis.z.dot(Vector3(.62,0,-.78))
		if q>near:
			near=q
			lane=g
	var g := pos(lane,1.5,0,1.7)
	part(g,Vector3(0,-1.5,0),4.4,4.5,3.4,Color("8f4f3c"),"brickw")
	pitched(pos(g,0,0,0,-PI*.5),3.4,4.4,3.,[Vector2(1,0),Vector2(0,1.7)],{"wall":"8f4f3c","gable":"8f4f3c","fabric":"brickw","verge":"6a4a3e"},top,.35)
	opening(pos(g,-.6,.3,1.72),[0,0,0,1.1,2.1,"door","4a342c"])


func crossing_sign(q: Array) -> void:
	# Blue plate with a white triangle in a light green border, both faces alike.
	var p: Vector3=t.gy(q[0],q[1])
	obstacle(p,.06,6)
	if t.restoring:return
	var f := Transform3D(Basis(U,float(q[2])),p)
	rod(p-U*.4,p+U*2.95,.035,Color("9a9d9e"),"enamel",7)
	for s: int in [1,-1]:
		var g := pos(f,0,0,0,0. if s>0 else PI)
		part(g,Vector3(0,2.05,.05),.9,.9,.02,Color("b9dc4a"),"enamel")
		part(g,Vector3(0,2.15,.062),.7,.7,.01,Color("1f4fa3"),"enamel")
		var a := g*Vector3(-.29,2.22,.074)
		var b := g*Vector3(.29,2.22,.074)
		var c := g*Vector3(0,2.76,.074)
		t.quad("paint",a,b,c,c,Color("eef0ee"),Rect2(0,0,.5,.5))
		# The walking figure: head, body, two legs.
		part(g,Vector3(-.03,2.3+.24,.078),.06,.06,.006,Color("202325"),"paint")
		part(g,Vector3(-.03,2.4,.078),.07,.14,.006,Color("202325"),"paint")
		for k: int in [-1,1]:part(g.translated_local(Vector3(-.03+k*.04,2.27,0)).rotated_local(B,k*.35),Vector3(0,0,.078),.035,.15,.006,Color("202325"),"paint")


func trestle(q: Array) -> void:
	# A-shaped timber post: two legs, a tie at a man's height and a half, crossarm.
	var p: Vector3=t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,float(q[3])),p)
	var h: float=q[2]
	var wood := Color("8b7d63")
	for s: int in [-1,1]:
		var foot := f*Vector3(s*1.05,0,0)
		foot.y=ground(foot)
		obstacle(foot,.15,7)
		if not t.restoring:rod(foot-U*.5,f*Vector3(s*.07,h,0),.14,wood,"planks",8,.1)
	if t.restoring:return
	rod(f*Vector3(-.8,2.75,.02),f*Vector3(.8,2.75,.02),.07,Color("4e4437"),"planks",7)
	part(f,Vector3(0,h-1.05,.1),1.9,.1,.1,Color("4c4a44"),"planks")
	for x: float in [-.85,-.45,.45,.85]:ball(f*Vector3(x,h-.84,.1),Vector3(.05,.09,.05),Color("d8dad4"),"enamel",6)
	ball(f*Vector3(0,h+.12,0),Vector3(.05,.09,.05),Color("d8dad4"),"enamel",6)
	part(f,Vector3(0,h-.25,0),.34,.24,.3,Color("4a4c4b"),"steel")


func ruin(walls: Array,slab: Array) -> void:
	# End of the garage row at the corner: white bricks with a broken top, one
	# sheet of rusty steel, bushes grow through it.
	for q: Array in walls:
		var a: Vector3=t.gy(q[0],q[1])
		var b: Vector3=t.gy(q[2],q[3])
		t.rail(Town.v2(a),Town.v2(b))
		if t.restoring:continue
		var n := maxi(2,roundi(a.distance_to(b)/.5))
		var f := Transform3D(Basis(U,-(Town.v2(b)-Town.v2(a)).angle()),a)
		for i in n:
			var u := (i+.5)/n
			var p := a.lerp(b,u)
			var tall := lerpf(q[4],q[5],u)-(dice.randf()*.42 if q[6]=="brick" else dice.randf()*.12)
			var g := Transform3D(f.basis,p)
			var tone := Color("d3cbbd").lerp(Color("b7a893"),dice.randf())
			part(g,Vector3(0,-.4,0),a.distance_to(b)/n+.01,tall+.4,.25,tone,"brickw")
		if q[6]!="rust":continue
		# One pale sheet eaten by rust in irregular stains.
		var long_ := a.distance_to(b)
		var m := Transform3D(f.basis,a.lerp(b,.5))
		for s: int in [-1,1]:
			part(m,Vector3(0,.1,s*.15),long_*.92,1.95,.03,Color("b7b1a5"),"paint")
			# Rust runs down in long streaks from the upper edge and the seams.
			for k in 26:
				var h_ := dice.randf_range(.35,1.5)
				var y := 2.03-h_ if k%3 else dice.randf_range(.12,2.-h_)
				var x := dice.randf_range(-.42,.42)*long_
				part(m.translated_local(Vector3(x,y,s*(.168+k*.0004))).rotated_local(B,dice.randf_range(-.025,.025)),Vector3.ZERO,dice.randf_range(.03,.17),h_,.006,Color("9c6f50").lerp(Color("b7a58e"),dice.randf()),"paint")
	if t.restoring:return
	for i in 16:
		var p: Vector3=t.gy(-1193.4+dice.randf_range(-2.4,3.2),-208.6+dice.randf_range(-2.6,2.2))
		part(Transform3D(Basis(U,dice.randf()*TAU)*Basis(R,dice.randf_range(-.4,.4)),p),Vector3(0,-.04,0),dice.randf_range(.2,.45),.12,.2,Color("c9c0b0").darkened(dice.randf()*.25),"brickw")
	var g := Transform3D(Basis(U,-float(slab[4])),t.gy(slab[0],slab[1]))
	part(g,Vector3(0,-.3,0),slab[2],.38,slab[3],Color("b9ad97"),"stone")


func pothole(q: Array) -> void:
	# One torn hole: broken grey lip, dark wet bottom, lumps of asphalt around.
	var along := Vector3(.52,0,-.854)
	var across := Vector3(along.z,0,-along.x)
	var spot := func(u: float,v: float,up: float) -> Vector3:
		var p := Vector3(q[0],0,q[1])+along*u+across*v
		return t.gy(p.x,p.z)+U*up
	var n := 19
	var rim: Array[float]=[]
	for i in n:rim.append(dice.randf_range(.62,1.25))
	for ring: int in 3:
		var edge := []
		for i in n:
			var a := TAU*i/n
			var l: float=q[2]*rim[i]*[1.,.84,.6][ring]
			edge.append(spot.call(cos(a)*l+.05*ring,sin(a)*l*.55+.03*ring,.066+.005*ring))
		var c: Vector3=spot.call(.05*ring,.03*ring,.066+.005*ring)
		var tone: Color=[Color("8d8372"),Color("6f6658"),Color("554d43")][ring]
		for i in n:
			var a: Vector3=edge[i]
			var b: Vector3=edge[(i+1)%n]
			if (a-c).cross(b-c).y>0.:t.quad("stone",c,a,b,c,tone,Rect2(0,0,.4,.4))
			else:t.quad("stone",c,b,a,c,tone,Rect2(0,0,.4,.4))
	for i in 15:
		var a := dice.randf()*TAU
		var l: float=q[2]*dice.randf_range(.75,1.7)
		var s := dice.randf_range(.03,.1)
		part(Transform3D(Basis(U,dice.randf()*TAU),spot.call(cos(a)*l,sin(a)*l*.6,.04)),Vector3.ZERO,s*1.5,s*.5,s,Color("8f8371").darkened(dice.randf()*.35),"stone")


# Roadways and dug beds over the ground map, sections come from yanitskogo.py.
func ground_mats() -> void:
	if t.mats.has("village_road"):return
	var m := ShaderMaterial.new()
	m.shader=preload("res://game/sh/village_road.gdshader")
	m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
	m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
	m.set_shader_parameter("tar",preload("res://tex/asphalt_02_d.jpg"))
	m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
	t.mats.village_road=m
	# The same surface without dust: pavements of grey asphalt.
	var walk := m.duplicate() as ShaderMaterial
	walk.set_shader_parameter("asphalt",Vector3(.2,.19,.172))
	t.mats.village_walk=walk


func laid(a: Vector3,b: Vector3,c: Vector3,e: Vector3,tones: Array,mat := "village_road") -> void:
	t.quad(mat,a,b,c,e,Color.WHITE,Rect2(0,0,1,1))
	var q: Town.Batch=t.parts[mat+"|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n := q.c.size()-4
	for k in 4:q.c[n+k]=tones[k]


func pad(q: Array) -> void:
	# A round piece of ground with a torn rim over a crossing or a trodden place.
	var n := 22
	var turn := Basis(U,float(q[4]))
	var before := []
	for ring: Array in [[.03,0.],[.5,0.],[.78,.4],[1.,1.]]:
		var row := []
		for i in n:
			var a := TAU*i/n
			var v: Vector3=turn*Vector3(cos(a)*float(q[2]),0,sin(a)*float(q[3]))*float(ring[0])
			row.append(t.gy(float(q[0])+v.x,float(q[1])+v.z)+U*(float(q[6])-.02*float(ring[1])))
		if before.size():
			var inner := Color(before[n],q[5],1.)
			var outer := Color(ring[1],q[5],1.)
			for i in n:
				var j := (i+1)%n
				if (before[j]-before[i]).cross(row[i]-before[i]).y>0.:laid(before[i],before[j],row[j],row[i],[inner,inner,outer,outer])
				else:laid(row[i],row[j],before[j],before[i],[outer,outer,inner,inner])
		before=row
		before.append(float(ring[1]))


func roadway(kind: float,lift: float,rows: Array,verge_ := 1.1) -> void:
	var grid := []
	var tones := []
	for q: Array in rows:
		var row := []
		var now := []
		var skirt := verge_ if kind<.25 else minf(.5,verge_)
		var worn := kind+.2*float(q[9]) if kind<.2 else kind
		for k: Array in [[-1.,1.,1.],[-1.,0.,.4],[-.72,0.,0.],[0.,0.,0.],[.72,0.,0.],[1.,0.,.4],[1.,1.,1.]]:
			var w: float=k[0]*float(q[4] if k[0]<0. else q[5])+signf(k[0])*k[1]*lerpf(skirt,minf(.3,skirt),float(q[7] if k[0]<0. else q[8]))
			row.append(t.gy(q[0]+q[2]*w,q[1]+q[3]*w)+U*(lift-(.035*k[1])))
			# No earth shoulder across the mouth of another road.
			var open_ := float(q[7] if k[0]<0. else q[8])
			now.append(Color(lerpf(k[2],minf(k[2],.12),smoothstep(.7,1.,open_)),worn,q[6]))
		grid.append(row)
		tones.append(now)
	if kind>.2435 and kind<.25:
		var raised := {}
		# Old ground would show through where the terrain bulges between two sections.
		for i in grid.size()-1:
			for k in range(1,5):
				var high := -1.
				for u in 5:
					for v in 5:
						var m: Vector3=grid[i][k].lerp(grid[i][k+1],u*.25).lerp(grid[i+1][k].lerp(grid[i+1][k+1],u*.25),v*.25)
						high=maxf(high,_crest(m.x,m.z)+.022-m.y)
				high=minf(.24,high)
				if high<=0.:continue
				for p: Array in [[i,k],[i,k+1],[i+1,k],[i+1,k+1]]:
					raised[p]=maxf(raised.get(p,0.),high)
		for p: Array in raised:grid[p[0]][p[1]].y+=raised[p]
	for i in range(1,grid.size()):
		var before: Array=grid[i-1]
		var tone: Array=tones[i-1]
		var row: Array=grid[i]
		var now: Array=tones[i]
		for k in 6:
			if (before[k+1]-before[k]).cross(row[k]-before[k]).y>0.:laid(before[k],before[k+1],row[k+1],row[k],[tone[k],tone[k+1],now[k+1],now[k]])
			else:laid(row[k],row[k+1],before[k+1],before[k],[now[k],now[k+1],tone[k+1],tone[k]])


# The outer land is drawn in triangles of four metres. On a crease they stand above
# the smooth height, so take the higher of both ways to cut the cell.
func _crest(x: float,z: float) -> float:
	var h: float=t.gy(x,z).y
	if x>-1100. and x<1500. and z>-1250. and z<950.:return h
	var i := floorf((x+3100.)*.25)
	var j := floorf((z+1850.)*.25)
	var u := (x+3100.)*.25-i
	var v := (z+1850.)*.25-j
	var a: float=t.gy(i*4.-3100.,j*4.-1850.).y
	var b: float=t.gy(i*4.-3096.,j*4.-1850.).y
	var c: float=t.gy(i*4.-3100.,j*4.-1846.).y
	var d: float=t.gy(i*4.-3096.,j*4.-1846.).y
	var one := a+u*(b-a)+v*(d-b) if u>v else a+v*(c-a)+u*(d-c)
	var two := a+u*(b-a)+v*(c-a) if u+v<1. else d+(1.-u)*(c-d)+(1.-v)*(b-d)
	return maxf(h,maxf(one,two))


func garden_beds(rows: Array) -> void:
	for i in range(0,rows.size(),3):
		var x := float(rows[i])
		var z := float(rows[i+1])
		var mask_ := int(rows[i+2])
		var p := [t.gy(x,z),t.gy(x+2.,z),t.gy(x+2.,z+2.),t.gy(x,z+2.)]
		var c := []
		for k in 4:
			var full := mask_>>k&1
			p[k]+=U*(.055 if full else .015)
			c.append(Color(0. if full else .95,.44 if mask_>15 else .5,1.))
		laid(p[3],p[2],p[1],p[0],[c[3],c[2],c[1],c[0]])


func long_shed(r: Array) -> void:
	# Low brick outbuilding under blue-grey sheets, its back to the verge.
	var v := dict_shed(r)
	volume(v)


func dict_shed(r: Array) -> Dictionary:
	return {"rect":r,"y":t.gy(r[0],r[1]).y,"eaves":2.5,"wall":"a5674f","fabric":"brickw","roof":"gableend","rise":1.1,"top":"a3b4bf","verge":"8d999f","socle":[.3,"81796f"],"open":[[0,-3.6,.9,.9,.8,"window"],[0,2.8,.1,1.,2.,"door","5b4a3e"]]}


func tent(q: Array) -> void:
	var p: Vector3=t.gy(q[0],q[1])
	var h: float=q[2]*.5
	var top := p+U*float(q[3])
	var foot := [p+Vector3(-h,0,-h),p+Vector3(h,0,-h),p+Vector3(h,0,h),p+Vector3(-h,0,h)]
	for i in 4:
		obstacle(foot[i],.06,5)
		if t.restoring:continue
		rod(foot[i],top,.022,Color("e4e5df"),"enamel",5,.022)
		for k in 6:
			var u := .1+k*.14
			rod(foot[i].lerp(top,u),foot[(i+1)%4].lerp(top,u),.012,Color("e4e5df"),"enamel",4,.012)


func dry_tree(q: Array) -> void:
	# Three bare forked stems leaning apart, half of the tree is dead.
	var foot: Vector3=t.gy(q[0],q[1])
	obstacle(foot,.25,7)
	if t.restoring:return
	var rng := RandomNumberGenerator.new()
	rng.seed=5811
	for k in 3:
		var turn := k*2.2+.5
		var lean := Basis(U,turn).z*rng.randf_range(.16,.34)
		bough(foot+Basis(U,turn).z*.16-U*.2,(U+lean).normalized(),float(q[2])*rng.randf_range(.36,.46),.085,4,rng)


func bough(a: Vector3,way: Vector3,long_: float,thick: float,left: int,rng: RandomNumberGenerator) -> void:
	var b := a+way*long_
	rod(a,b,thick,Color("b7a78f").lerp(Color("8d7f6d"),rng.randf()),"planks",7 if left>2 else 4,thick*.62)
	if left==0:return
	for i in 3 if left<4 else 2:
		var side := Basis(U,rng.randf()*TAU).z
		bough(a+way*long_*rng.randf_range(.7,1.),(way+side*rng.randf_range(.3,.62)+U*.12).normalized(),long_*rng.randf_range(.5,.72),thick*.55,left-1,rng)


func dash(q: Array) -> void:
	var a: Vector3=t.gy(q[0],q[1])+U*.08
	var b: Vector3=t.gy(q[2],q[3])+U*.08
	var side := (b-a).cross(U).normalized()*.055
	t.quad("paint",a+side,b+side,b-side,a-side,Color("b9b5a9"),Rect2(0,0,1.,.1))


func pines(rows: Array) -> void:
	# Young pines three to five metres high, leafy from half a metre upwards.
	if rows.is_empty():return
	var twig := StandardMaterial3D.new()
	twig.albedo_texture=load("res://tex/leaf_pine.png")
	twig.albedo_color=Color(.72,.70,.92)
	twig.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	twig.alpha_scissor_threshold=.34
	twig.cull_mode=BaseMaterial3D.CULL_BACK
	twig.roughness=.85
	twig.metallic_specular=.15
	twig.backlight_enabled=true
	twig.backlight=Color(.1,.115,.06)
	t.mats.young_pine=twig
	var xs := []
	for i in rows.size():
		var q: Array=rows[i]
		var p: Vector3=t.gy(q[0],q[1])
		obstacle(p,.16,7)
		var size: float=float(q[2])/4.4
		xs.append(Transform3D(Basis(U,i*2.3).scaled(Vector3(size,size*(.95+.05*(i%3)),size)),p))
	t.many(t.shape(young_pine),xs,[],260.)


func young_pine() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=1386
	rod(Vector3(0,-.2,0),Vector3(.03,2.2,.02),.075,Color("6b594b"),"planks",7,.05)
	rod(Vector3(.03,2.2,.02),Vector3(.0,4.3,.0),.05,Color("8d6040"),"planks",6,.012)
	for k in 13:
		var y := .8+k*.265
		var share := k/12.
		# Widest below the middle, open between the whorls, shoots turn upwards.
		var long_ := 1.18*pow(sin(PI*(.2+.74*share)),.8)+.1
		var n := 6 if k<9 else 4
		for j in n:
			if rng.randf()<.2:continue
			var turn := j*TAU/n+k*.9+rng.randf_range(-.3,.3)
			var tilt := lerpf(.22,.95,share)+rng.randf_range(-.14,.14)
			var out := Basis(U,turn).z
			var up := (out*cos(tilt)+U*sin(tilt)).normalized()
			var root := Vector3(.02,y+rng.randf_range(-.1,.1),.01)
			var l := long_*rng.randf_range(.7,1.15)
			rod(root,root+up*l*.6,.017,Color("6b594b"),"planks",4,.008)
			var tip := (up+U*.8).normalized()
			needle_twig(root+up*l*.28,(up+U*.25).normalized(),out.cross(U),l*.52,rng.randi()%4,out)
			needle_twig(root+up*l*.55,tip,out.cross(U),l*.55,rng.randi()%4,out)
	for j in 2:needle_twig(Vector3(0,3.8,0),U,Basis(U,j*PI*.5).x,.62,j,U)

func needle_twig(root: Vector3,up: Vector3,side: Vector3,long_: float,kind: int,out: Vector3) -> void:
	# Both faces of a spray are lit as a part of the round crown.
	var patch := Rect2(.5*(kind%2),.5*(kind>>1),.5,.495)
	var n := (out*.8+U*.6).normalized()
	for s: Vector3 in [side,up.cross(side)]:
		var a := s.normalized()*long_*.46
		for e: Vector3 in [a,-a]:
			t.quad("young_pine",root-e,root+e,root+e+up*long_,root-e+up*long_,Color.WHITE,patch)
			var q=t.parts["young_pine|%d|%d"%[floori((root-e).x/Town.TILE),floori((root-e).z/Town.TILE)]]
			for k in range(q.n.size()-4,q.n.size()):q.n[k]=n
