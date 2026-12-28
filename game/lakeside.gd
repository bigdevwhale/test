extends "res://game/detail.gd"
## Lower pond light. The measurements are estimated from the frontal view
## in leninogorsk-rt.ru and views from the pier and the stairs. The reference
## for the two round galleries is the renovated beacon.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const BLUE:=Color("29313b")
const INK:=Color("171c25")
const STEEL:=Color("394451")
const STEP:=.168
const SILL:=8.*STEP
const CAP:=6.89
const UV:=Rect2(0,0,.47,.338)
const ROCKS:=[Color("d8cbb8"),Color("c7baa5"),Color("bfb49e"),Color("ccbaa0"),Color("bab4a9")]
const BRICKS:=[Color("d3cfc6"),Color("cbc2b6"),Color("d2c7b4"),Color("bab4ac"),Color("d5d0c6"),Color("c5c3c0")]
var root:=Transform3D.IDENTITY
var rng:=RandomNumberGenerator.new()

func tower(level:float)->void:
	rng.seed=417
	root=Transform3D(Basis(U,-.221),Vector3(593,level+.92,66))
	if not t.mats.has("beacon_stone"):
		var rock:=ShaderMaterial.new()
		rock.shader=preload("res://game/sh/limestone.gdshader")
		rock.set_shader_parameter("t_grain",preload("res://tex/gravel_floor_02_d.jpg"))
		rock.set_shader_parameter("t_stone",preload("res://tex/concrete_wall_006_d.jpg"))
		rock.set_shader_parameter("n_rock",preload("res://tex/gravel_floor_02_n.jpg"))
		t.mats.beacon_stone=rock
		var panes:=ShaderMaterial.new()
		panes.shader=preload("res://game/sh/beacon.gdshader")
		t.mats.beacon_glass=panes
	footing()
	obstacle(root.origin,.875,24)
	t.lamp_pos.append(root*Vector3(0,10.32,0))
	if t.restoring:return
	limestone()
	door()
	lantern()

func bar(a:Vector3,b:Vector3,r:float,c:=INK,n:=7)->void:
	rod(root*a,root*b,r,c,"enamel",n)

func spindle(h:float,top:float,r0:float,r1:float,c:Color,mat:="enamel",n:=40)->void:
	rod(root*(U*h),root*(U*top),r0,c,mat,n,r1)

func part(p:Vector3,w:float,h:float,d:float,c:Color,mat:="enamel")->void:
	t.box(mat,root.translated_local(p),Vector3(w,h,d),c,true)

# Four irregular rings per stone. Leave the walking face level for a step.
func boulder(f:Transform3D,w:float,h:float,d:float,flat:=false)->void:
	if t.restoring:return
	var n:=16 if flat or h<.47 else 21
	var previous:=PackedVector3Array()
	var stone:Color=ROCKS[rng.randi()%ROCKS.size()]
	var dent:=PackedFloat32Array()
	for i in n:dent.append(rng.randf_range(.83,1.113))
	var pitch:=rng.randf_range(-.149,.186)
	var lean:=rng.randf_range(-.196,.13)
	var shift:=rng.randf_range(-.228,.21)
	var ridges:=PackedFloat32Array([.763,.925,1.,.959,1.,.892,.769,.569])
	if flat:ridges=PackedFloat32Array([.909,.989,1.,.933])
	var m:=ridges.size()-1
	var drop:=h*.153 if not flat else h*.075
	var peak:=f*Vector3(0,h,0)
	var top_col:=stone.darkened(.078 if flat else rng.randf_range(.006,.126))
	for j in m+1:
		var outer:=PackedVector3Array()
		var zt:=float(j)/m
		for i in n:
			var a:=TAU*(i+rng.randf_range(-.167,.167))/n
			var x:=sin(a)
			var z:=cos(a)
			var rr:float=dent[i]*ridges[j]+rng.randf_range(-.083,.095)
			if flat:rr=ridges[j]*rng.randf_range(.973,1.051)
			var pow_r:=5.713 if flat else 3.2
			var size:=rr/pow(pow(absf(x),pow_r)+pow(absf(z),pow_r),1./pow_r)
			var left:=x*size+shift*zt
			var back:=z*size+lean*zt
			var y:=zt+rng.randf_range(-.071,.058)+left*pitch
			if flat:
				y=[0.,.213,.789,1.][j]
				left=x*size
				back=z*size
				if j==m:y+=rng.randf_range(-.024,.016)
			else:y+=.044*sin(i*1.38+shift*31.+zt*.381)
			outer.append(f*Vector3(w*left,y*(h-drop)+drop*zt,d*back))
		for i in n:
			var k:=(i+1)%n
			if j:
				var tint:=stone.darkened(.145*(1.-zt)+rng.randf_range(.012,.067))
				t.quad("beacon_stone",previous[i],previous[k],outer[k],outer[i],tint,UV)
			if j==m:t.quad("beacon_stone",peak,outer[i],outer[k],outer[k],top_col,UV)
		previous=outer

func footing()->void:
	# Two side groups leave a central flight of eight flat steps.
	var forward:=root.basis.z
	var blocks:=[
		[-1.064,.43,.634,1.91,.713,.152],[1.047,.286,.647,2.382,.628,-.24],
		[-.616,-.944,.817,1.544,.667,.63],[.734,-.886,.711,1.663,.715,-.472],
		[.054,-1.471,.883,1.311,.824,.221],[.219,-2.066,.741,.839,.731,.312],
		[-1.312,-1.046,.784,1.211,.577,-.542],[1.657,-.462,.871,1.342,.748,-.082],
		[-1.359,1.37,.748,1.183,.557,.131],[1.312,1.174,.661,1.399,.711,-.079],
		[-2.038,.269,.784,.884,.82,.695],[2.014,.457,.74,.978,.737,.05],
		[1.585,2.048,.993,.782,.536,-.114],[-1.296,2.006,.648,.873,.632,-.575],
		[1.382,2.61,.71,.475,.55,.06],[-1.576,2.613,.774,.571,.507,-.123]]
	for b in blocks:
		var f:=root.translated_local(Vector3(b[0],-.119,b[1])).rotated_local(U,b[5])
		boulder(f,b[2],b[3],b[4])
		var r:float=minf(b[2],b[4])*.895
		obstacle(f.origin,r,9)
	obstacle(root.origin-forward*1.536,1.022)
	for k in 8:
		var width:=lerpf(1.88,1.08,float(k)/7.)
		var h:=STEP*(k+1)
		var q:=root.translated_local(Vector3(.026*sin(k*2.7),h-.405,3.54-.337*k))
		boulder(q.rotated_local(U,.034*sin(2.42*k)),width*.58,.405,.269,true)
		t.add_deck(q,width,.387,root.origin.y+h)
	if t.restoring:return
	spindle(-.148,SILL,.886,.793,ROCKS[2],"beacon_stone")
	for k in 37:
		var a:=lerpf(.432,TAU-.432,float(k)/36.)
		var rad:=rng.randf_range(2.012,2.829)
		var sy:=rng.randf_range(.152,.374)
		var f:=root.translated_local(Vector3(sin(a)*rad,-.124,cos(a)*rad))
		boulder(f.rotated_local(U,a),rng.randf_range(.216,.484),sy,rng.randf_range(.278,.536))

static func clipped(polygon:PackedVector2Array,normal:Vector2,limit:float)->PackedVector2Array:
	var result:=PackedVector2Array()
	var a:=polygon[-1]
	var pa:=a.dot(normal)-limit
	for b in polygon:
		var pb:=b.dot(normal)-limit
		if (pa>0.)!=(pb>0.):result.append(a.lerp(b,pa/(pa-pb)))
		if pb<=0.:result.append(b)
		a=b
		pa=pb
	return result

func point(s:Vector2,extra:float)->Vector3:
	var a:=s.x/.811
	var radius:=.759-(s.y-SILL)*.0142+extra
	return root*Vector3(sin(a)*radius,s.y,cos(a)*radius)

func limestone()->void:
	rng.seed=3419
	# A periodic Voronoi tessellation wraps the slightly tapered shaft. Every
	# block has an inset edge, bevel and irregular cap over the dark mortar.
	spindle(SILL-.084,CAP+.032,.765,.689,Color("69635a"),"stone")
	var nx:=17
	var ny:=26
	var dx:=TAU*.811/nx
	var dy:=(CAP-SILL)/ny
	var seeds:=PackedVector2Array()
	for j in ny:
		for i in nx:
			seeds.append(Vector2(dx*(i+rng.randf_range(-.077,1.077)),clampf(SILL+dy*(j+rng.randf_range(-.062,1.062)),SILL+.042,CAP-.042)))
	for j in ny:
		for i in nx:
			var p:=seeds[j*nx+i]
			var low:=maxf(SILL,p.y-.57)
			var high:=minf(CAP,p.y+.57)
			var poly:=PackedVector2Array([Vector2(p.x-.55,low),Vector2(p.x+.55,low),
										 Vector2(p.x+.55,high),Vector2(p.x-.55,high)])
			for yy in range(maxi(j-2,0),mini(ny,j+3)):
				for xx in range(i-2,i+3):
					if xx==i and yy==j:continue
					var q:=seeds[yy*nx+posmod(xx,nx)]+Vector2(dx*(xx-posmod(xx,nx)),0.)
					var axis:=(q-p).normalized()
					poly=clipped(poly,axis,axis.dot((p+q)*.5))
			var col:Color=BRICKS[rng.randi()%BRICKS.size()]
			var extra:=rng.randf_range(.037,.081)
			var center:=point(p,extra+.014)
			var ring0:=PackedVector3Array()
			var ring1:=PackedVector3Array()
			var ring2:=PackedVector3Array()
			for q in poly:
				ring0.append(point(q.lerp(p,.04),-.013))
				ring1.append(point(q.lerp(p,.053),extra*.674))
				ring2.append(point(q.lerp(p,rng.randf_range(.128,.207)),extra+rng.randf_range(-.008,.01)))
			for h in poly.size():
				var k:=(h+1)%poly.size()
				t.quad("beacon_stone",ring0[h],ring0[k],ring1[k],ring1[h],col.darkened(.178),UV)
				t.quad("beacon_stone",ring1[h],ring1[k],ring2[k],ring2[h],col.darkened(.061),UV)
				t.quad("beacon_stone",center,ring2[h],ring2[k],ring2[k],col,UV)

func door()->void:
	const HALF:=.425
	const HEIGHT:=1.535
	var y:=SILL+.023
	part(Vector3(0,y,.714),.904,HEIGHT,.288,INK)
	bar(Vector3(0,y+HEIGHT,.538),Vector3(0,y+HEIGHT,.856),.454,INK,40)
	part(Vector3(0,y+.016,.852),.813,HEIGHT,.041,BLUE)
	bar(Vector3(0,y+HEIGHT,.853),Vector3(0,y+HEIGHT,.872),.413,BLUE,32)
	var arch:=PackedVector3Array([root*Vector3(-HALF,y,.896)])
	for k in 27:
		var a:=PI*k/26.
		arch.append(root*Vector3(-cos(a)*HALF,y+HEIGHT+sin(a)*HALF,.896))
	arch.append(root*Vector3(HALF,y,.896))
	pipe(arch,.036,INK,"enamel",9)
	part(Vector3(0,y-.06,.861),1.032,.071,.286,ROCKS[2],"beacon_stone")
	for k in range(-5,6):
		var x:=k*.074
		var h:=HEIGHT+sqrt(HALF*HALF-x*x)
		part(Vector3(x,y+.024,.881),.007,h-.029,.009,INK)
	for k in 2:
		var h:=y+.174+k*.62
		part(Vector3(0,h,.902),.774,.041,.018,INK)
		for j in [-1,1]:
			part(Vector3(j*.361,h-.012,.926),.048,.081,.013,INK)
			ball(root*Vector3(j*.361,h+.031,.942),Vector3.ONE*.013,STEEL)
	# Riveted diamond grille in the curved head.
	for sign_ in [-1.,1.]:
		for i in range(-4,10):
			var points:=PackedVector3Array()
			for j in 71:
				var x:=(j-35)*.012
				var h:float=i*.116+.795+x*sign_
				if h<1.005 or h>HEIGHT+sqrt(HALF*HALF-x*x):continue
				points.append(root*Vector3(x,y+h,.904))
			if points.size()>1:rod(points[0],points[-1],.008,INK,"enamel",6)
	part(Vector3(0,y+.955,.907),.81,.056,.031,INK)
	part(Vector3(.271,y+.753,.921),.077,.219,.026,STEEL)
	bar(Vector3(.163,y+.912,.969),Vector3(.302,y+.912,.969),.017,INK,9)
	bar(Vector3(.279,y+.912,.927),Vector3(.279,y+.912,.969),.019,INK,9)
	ring(root*Vector3(.285,y+.822,.946),root.basis.z,.034,.008,STEEL,"enamel",14,5)
	part(Vector3(.284,y+.744,.959),.061,.059,.027,Color("886b41"))

func gallery(radius:float,y:float,count:int,height:float,outer:bool)->void:
	var top:=y+height
	ring(root*(U*top),U,radius,.0227,BLUE,"enamel",64,8)
	ring(root*(U*(y+.027)),U,radius,.0142,INK,"enamel",64,6)
	for i in count:
		var arm:=B.rotated(U,TAU*i/count)
		bar(arm*radius+U*y,arm*radius+U*top,.0113 if outer else .0091,BLUE)
	# Curved braces and a pierced grating underneath the lower gallery.
	if outer:
		for i in 12:
			var a:=TAU*i/12
			var out:=B.rotated(U,a)
			var tangent:=R.rotated(U,a)
			for k in [-1,1]:
				var side:=tangent*.043*float(k)
				var p1:=out*.882+U*(y-1.014)+side
				var p2:=out*1.307+U*(y-.132)+side
				bar(p1,p2,.0175,INK)
				bar(out*.864+U*(y-.414)+side,p2,.0135,INK)
				bar(p1,out*.886+U*(y-.1)+side,.0121,INK)
			bar(out*.749+U*(y-.082),out*(radius+.041)+U*(y-.082),.042,INK)
			ring(root*(out*1.042+U*(y-.357)),root.basis*tangent,.134,.014,BLUE,"enamel",16,6)
		for j in 9:
			ring(root*(U*(y-.097)),U,.937+j*.055,.008,INK,"enamel",60,5)
		for i in 84:
			var out:=B.rotated(U,TAU*i/84.)
			bar(out*.87+U*(y-.097),out*radius+U*(y-.097),.0091,INK,5)

func lantern()->void:
	# Gradually flared white collar under the first black metal gallery.
	spindle(CAP-.064,CAP+.051,.816,.907,INK)
	spindle(CAP+.051,CAP+.132,.915,.917,BLUE)
	spindle(CAP+.132,8.084,.797,1.016,Color("d9dce1"),"paint")
	spindle(8.083,8.159,.982,1.092,INK)
	for k in 3:
		ring(root*(U*(8.09+k*.069)),U,1.36,.041,INK,"enamel",56,7)
	gallery(1.364,8.22,48,1.082,true)
	spindle(8.12,9.437,.839,.839,INK,"enamel",36)
	for i in 36:
		var out:=B.rotated(U,TAU*i/36.)
		bar(out*.836+U*8.15,out*.836+U*9.403,.022,BLUE)
	spindle(9.404,9.46,.932,.953,INK)
	spindle(9.46,9.515,.965,.948,BLUE)
	gallery(.926,9.497,21,.698,false)
	# A second smaller gallery surrounds the faceted lantern glass.
	spindle(9.51,9.622,.7,.704,INK,"enamel",8)
	spindle(9.62,10.672,.666,.666,Color.WHITE,"beacon_glass",8)
	for i in 8:
		var arm:=B.rotated(U,TAU*i/8.)
		bar(arm*.669+U*9.584,arm*.669+U*10.692,.026,INK)
	spindle(10.667,10.772,.749,.763,INK,"enamel",8)
	spindle(10.77,11.02,.779,.071,BLUE,"enamel",8)
	for i in 8:
		var arm:=B.rotated(U,TAU*i/8.)
		bar(arm*.769+U*10.758,U*11.024,.016,INK)
	# Slender weather vane with compass, perforated fin and a steel arrow.
	ball(root*(U*11.049),Vector3.ONE*.081,INK,"enamel",18)
	spindle(11.02,13.436,.031,.011,INK,"enamel",9)
	for i in 4:
		var arm:=B.rotated(U,TAU*i/4.)
		bar(U*13.021,U*13.021+arm*.357,.011,INK)
		bar(U*11.16+arm*.029,U*11.344+arm*.101,.009,BLUE)
		bar(U*11.344+arm*.101,U*11.628+arm*.012,.009,BLUE)
	ring(root*(U*11.366),U,.101,.012,BLUE,"enamel",16)
	bar(U*13.238-R*.317,U*13.238+R*.371,.014,INK)
	for k in [-1,1]:
		bar(U*13.238+R*.399,U*(13.238+k*.071)+R*.228,.013,INK)
		bar(U*13.238-R*.146,U*(13.238+k*.086)-R*.253,.0098,INK)
		bar(U*13.238-R*.219,U*(13.238+k*.086)-R*.326,.0098,INK)
	ball(root*(U*13.38),Vector3.ONE*.031,STEEL)
