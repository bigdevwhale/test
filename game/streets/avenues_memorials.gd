extends "res://game/commercial.gd"

const SURFACES:=[
	[1, [[-8.04,1.49], [-5.41,5.31], [7.53,5.31], [11.03,1.49], [11.03,-1.92], [6.92,-7.41], [-8.04,-7.41]]],
	[2, [[-3.22,-9.41], [-4.08,-13.71], [-1.83,-17.42], [-1.88,-19.58], [-8.51,-19.58], [-14.79,-12.62], [-8.04,-6.2554], [-8.04,-7.41], [0.8541,-7.41]]],
	[2, [[0.69,8.32], [-1.13,13.86], [2.28,17.73], [11.62,17.33], [17.36,12.85], [11.17,8.35], [8.44,4.76], [8.077,4.713], [7.53,5.31], [1.8829,5.31]]],
	[3, [[-18.98,-2.16], [-18.98,1.51], [-8.0262,1.51], [-8.04,1.49], [-8.04,-2.16]]],
	[3, [[17.31,1.51], [17.31,-2.16], [10.8503,-2.16], [11.03,-1.92], [11.03,1.49], [11.0117,1.51]]],
	[3, [[-17.54,-16.83], [-18.99,-15.06], [-8.04,-6.2035], [-8.04,-6.2554], [-14.79,-12.62], [-13.7542,-13.768]]],
	[3, [[17.52,-13.98], [16.04,-15.65], [6.7291,-7.41], [6.92,-7.41], [8.1857,-5.7193]]],
	[3, [[17.82,12.11], [9.0176,5.5196], [11.17,8.35], [17.2985,12.8053]]],
	[3, [[16.5,13.87], [17.1309,13.0288], [16.2719,13.6992]]],
	[3, [[-17.39,15.72], [-15.83,17.44], [-2.4842,5.31], [-5.41,5.31], [-5.6127,5.0156]]],
	[4, [[-13.39,-5.69], [-13.39,-6.045], [-16.68,-6.045], [-16.68,-4.18], [-13.39,-4.18], [-13.39,-4.64], [-8.04,-4.64], [-8.04,-5.69]]],
]

# Origin is u=310, v=0 in Avenue.at. All survey points are local metres.
# The separate polygons have already been clipped against their neighbours.
const KERB:=Color("a39c90")
const EBONY:=Color("2a292c")
const TABLET:=Color("413538")
const OXIDE:=Color("765049")
const BLACK_TILE:=Color("212226")
const RED_FLOWER:=Color("b12a38")
const WHITE_FRAME:=Color("f1efea")
const PLATE_Y:=.056
var joint:Transform3D
var street

func build(avenue)->void:
	street=avenue
	joint=avenue.at(310.,.0).translated_local(U*PLATE_Y)
	paving()
	garden()
	var first:=t.get_child_count()
	international()
	chernobyl()
	wings()
	# Letters, tablets and small castings are single meshes. From the road
	# they are smaller than a pixel, so they leave the frame early.
	for i in range(first,t.get_child_count()):
		var g:=t.get_child(i) as GeometryInstance3D
		if g==null or g is MultiMeshInstance3D:continue
		var size:=(g.transform*g.get_aabb()).size
		var reach:=78. if minf(size.y,maxf(size.x,size.z))<.45 else 130.
		if g.visibility_range_end==0. or g.visibility_range_end>reach:g.visibility_range_end=reach
		if reach<100.:g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func at(u:float,v:float,y:=.0,turn:=.0)->Transform3D:
	return pos(joint,u,y,v,turn)

func paving()->void:
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://game/sh/avenues_paving.gdshader")
	surface.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
	surface.set_shader_parameter("relief",preload("res://tex/concrete_wall_006_n.jpg"))
	surface.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
	surface.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
	surface.set_shader_parameter("flake",preload("res://tex/snow_02_n.jpg"))
	t.mats.av_paving=surface
	for area in SURFACES:
		var id:int=area[0]
		var poly:=PackedVector2Array()
		var uv:=PackedVector2Array()
		for q in area[1]:
			var p:=at(q[0],q[1]).origin
			poly.append(Town.v2(p))
			uv.append(Vector2(q[0],q[1]))
		t.add_paved_polygon(poly,joint.origin.y)
		if t.restoring:continue
		var b:=batch("av_paving",joint.origin)
		var o:=b.v.size()
		var axis:=joint.basis.x
		for i in poly.size():
			b.v.append(Vector3(poly[i].x,joint.origin.y,poly[i].y))
			b.n.append(U)
			b.t.append_array([axis.x,.0,axis.z,-1.])
			b.u.append(uv[i])
			b.c.append(Color(1.,1.,1.,1.25-.25*id))
		var tr:=Geometry2D.triangulate_polygon(poly)
		assert(tr.size()==3*(poly.size()-2))
		for k in tr:b.i.append(o+k)

func trim(from:Vector2,to:Vector2,w:=.096,y:=.025)->void:
	var edge:=from.direction_to(to)
	var centre:=from.lerp(to,.5)
	var f:=at(centre.x,centre.y,.0,-edge.angle())
	part(f,-U*.114,from.distance_to(to),.114+y,w,KERB,"stone")

func hedge(a:Vector2,b:Vector2)->void:
	var d:=a.distance_to(b)
	var n:=ceili(d/.742)
	var turn:=-a.direction_to(b).angle()
	for i in n:
		var p:=a.lerp(b,(i+.5)/n)
		var f:=at(p.x,p.y,.0,turn)
		f.origin=t.gy(f.origin.x,f.origin.z)
		street.shrubs.append(f.rotated_local(U,sin(i*2.7)*.15).scaled_local(Vector3(.976,.859+.053*cos(4.132*i),.812)))

func globe(u:float,v:float)->void:
	var p:=at(u,v).origin
	rod(p-U*.246,p+U*2.493,.047,DARK,"enamel",10,.033)
	rod(p-U*.134,p+U*.248,.081,EBONY,"enamel",10,.073)
	rod(p+U*2.342,p+U*2.421,.045,DARK,"enamel",12,.113)
	ball(p+U*2.538,Vector3.ONE*.157,CHALK,"lamp",16)
	obstacle(p,.082)
	t.lamp_pos.append(p+U*2.539)

func lantern(u:float,v:float,s:int)->void:
	# Two angular lanterns at the junctions with the narrow tiled walk.
	var f:=at(u,v,.0,.0 if s==1 else PI)
	if absf(u)>25.:f.origin=t.gy(f.origin.x,f.origin.z)
	var p:=f.origin
	var a:=Color("28282c")
	rod(p-U*.195,p+U*3.018,.042,a,"enamel",10,.033)
	rod(p-U*.12,p+U*.121,.096,a,"enamel",12,.081)
	rod(p+U*2.172,f*Vector3(.0,2.172,.384),.032,a)
	var q:=pos(f,.0,2.186,.383)
	var foot:=q.origin
	rod(foot,foot+U*.131,.046,a,"enamel",8,.056)
	rod(foot+U*.128,foot+U*.505,.117,Color("dcd3b3"),"lamp",4,.218)
	for i in 4:
		var k:=q.rotated_local(U,PI*i*.5)
		rod(k*Vector3(.0,.109,.118),k*Vector3(.0,.507,.233),.017,a,"enamel",6)
	rod(foot+U*.096,foot+U*.133,.116,a,"enamel",4,.129)
	rod(foot+U*.491,foot+U*.526,.249,a,"enamel",4)
	rod(foot+U*.526,foot+U*.593,.251,a,"enamel",4,.035)
	rod(foot+U*.591,foot+U*.624,.035,a,"enamel",7,.012)
	obstacle(p,.096)
	t.lamp_pos.append(foot+U*.315)

func garden()->void:
	for segment in [
		[[-8.026,-2.16],[-16.78,-2.16]],[[-8.03,1.51],[-16.78,1.51]],
		[[-16.68,-6.045],[-13.39,-6.045]],[[-16.68,-4.18],[-13.39,-4.18]],
		[[-13.39,-5.69],[-8.04,-5.69]],[[-13.39,-4.64],[-8.04,-4.64]],
		[[-16.68,-6.045],[-16.68,-4.18]],[[-8.04,-7.41],[-8.04,-5.69]],
		[[-8.04,-4.64],[-8.04,-2.16]],[[-8.04,-6.2],[-18.977,-15.06]],
		[[6.73,-7.41],[16.04,-15.65]],[[8.19,-5.72],[17.52,-13.98]],
		[[11.03,-2.16],[17.31,-2.16]],[[11.03,1.51],[17.31,1.51]],
		[[2.28,17.73],[11.62,17.33]],[[11.62,17.33],[17.36,12.85]],
		[[11.17,8.35],[17.36,12.85]],[[-8.51,-19.58],[-1.88,-19.58]]]:
		var a:Array=segment[0]
		var b:Array=segment[1]
		trim(Vector2(a[0],a[1]),Vector2(b[0],b[1]))
	hedge(Vector2(-21.86,-2.65),Vector2(-8.55,-2.65))
	hedge(Vector2(-21.92,1.96),Vector2(-9.98,1.96))
	hedge(Vector2(-8.66,1.98),Vector2(-6.07,4.92))
	hedge(Vector2(-9.91,-7.02),Vector2(-22.2,-17.024))
	hedge(Vector2(-15.27,-15.72),Vector2(-20.71,-20.3))
	hedge(Vector2(11.45,-2.66),Vector2(22.11,-2.66))
	hedge(Vector2(11.57,1.96),Vector2(22.34,1.96))
	hedge(Vector2(6.48,-7.98),Vector2(17.91,-18.09))
	hedge(Vector2(8.81,-5.62),Vector2(18.64,-14.29))
	hedge(Vector2(11.81,8.13),Vector2(21.33,15.19))
	hedge(Vector2(-6.28,4.99),Vector2(-18.04,15.67))
	hedge(Vector2(-2.51,5.94),Vector2(-15.86,18.05))
	for p in [[-10.17,-18.09],[-1.15,-19.74],[1.04,17.95],[16.63,14.23],[4.58,-8.13]]:
		globe(p[0],p[1])
	for s:int in [-1,1]:
		lantern(-8.64,s*2.43-.334,s)
		lantern(11.69,s*2.43-.334,s)
	for seat in [[8.095,8.317,-.764],[12.35,11.44,-.649],[1.715,15.84,1.715],
			[-12.28,-13.16,.858],[-5.74,-18.99,.0],[-.83,-7.67,-.429]]:
		var f:=at(seat[0],seat[1],.0,seat[2])
		street.bench(f,false)
	for bin_row in [[3.48,-7.073],[-9.26,-9.41],[8.29,16.33],[15.81,13.964]]:
		var f:=at(bin_row[0],bin_row[1])
		street.bins.append(f)
		rect(f,.43,.43)
	# Shallow planted borders flanking the narrower path.
	for site in [[-9.83,-9.72,2.26,-.674],[.41,-8.049,2.18,-.34],[6.68,16.82,2.24,.39]]:
		var f:=at(site[0],site[1],.0,site[3])
		part(f,-U*.083,site[2],.121,.631,Color("5d4533"),"stone")
		for s:int in [-1,1]:
			part(f,Vector3(.0,-.116,.333*s),site[2]+.024,.217,.087,KERB,"stone")
		for j in 17:
			var q:=f*Vector3((j-8.)*.116,.05,sin(j*2.8)*.16)
			for k in 3:
				var p:=q+Vector3(.067*cos(k*2.09),.056,.067*sin(k*2.09))
				ball(p,Vector3(.067,.093,.057),Color("607043").lightened(.043*sin(j*2.45)),"paint",7)
			ball(q+U*(.161+.04*cos(3.41*j)),Vector3(.043,.034,.047),RED_FLOWER if j%3 else CREAM,"paint",6)

func star(f:Transform3D,outer:float,col:Color)->void:
	var v:=PackedVector3Array()
	for i in 10:
		var r:=outer if i%2==0 else .44*outer
		v.append(f*Vector3(r*sin(i*PI*.2),r*cos(i*PI*.2),.0))
	# Five bevelled enamel points with a raised central facet.
	var mid:=f.origin+f.basis.z*outer*.16
	for j in 5:
		var a:=v[j*2]
		var b:=v[(j*2+9)%10]
		var c:=v[j*2+1]
		t.quad("enamel",a,b,mid,c,col.lightened(.071*sin(j*2.7)),Rect2(.01,.0,outer,outer))

func international()->void:
	# The black stone and bronze heading follow the later photographs.
	# There are three columns of names, shown as engraved lines only.
	var f:=at(-6.72,-13.68,.0,.566)
	part(f,-U*.099,4.41,.148,3.588,KERB,"stone")
	t.add_deck(f,4.41,3.588,f.origin.y+.049)
	for s:int in [-1,1]:
		trim_base(f,s)
	var p:=pos(f,.0,.05,-.216)
	part(p,Vector3.ZERO,2.786,2.12,1.323,BLACK_TILE,"stone")
	part(p,U*2.119,2.837,.067,1.378,EBONY,"enamel")
	for i in 4:
		for j in 5:
			var a:=Vector3((i-1.5)*.694,.008+j*.422,.666)
			var color:=Color("2a2a2c").lightened(.032*cos(2.31*i-j*3.481))
			part(p,a,.688,.416,.024,color,"enamel")
	var title:=pos(p,.0,1.866,.681)
	part(title,Vector3.ZERO,2.419,.164,.03,Color("c39165"),"enamel")
	letters("ВРЕМЯ ВЫБРАЛО НАС",pos(title,.0,.082,.035),2.041,.103,Color("875237"),.012)
	for i in 3:
		var m:=pos(p,(i-1)*.719,1.321,.682)
		part(m,Vector3.ZERO,.711,.336,.021,Color("24252a"),"enamel")
		for j in (3 if i==2 else 5):
			var w:=.515+.121*absf(sin(i+1.79*j))
			part(m,Vector3(-.292+w*.5,.283-.059*j,.012),w,.012,.005,Color("a7a5a1"),"steel")
	# Low wreaths and the metal insignia from the older dedication.
	star(pos(p,-.897,.899,.691),.178,Color("b43b3b"))
	var medal:=pos(p,.907,.912,.715)
	part(medal,Vector3(0,.01,0),.142,.149,.032,BRASS,"enamel")
	ring(medal.origin-U*.095,medal.basis.z,.089,.019,BRASS,"enamel",16,6)
	for s:int in [-1,1]:
		for i in 5:
			var a:=.208*i
			var q:=pos(p,s*(.064+.386*sin(a)),.936+.196*(1.-cos(a)),.713)
			ball(q.origin,Vector3(.048,.107,.026),Color("8a7455"),"steel",9,q.basis.rotated(q.basis.z,.728*s))
	part(f,Vector3(0,.047,.792),1.019,.17,.515,EBONY,"stone")
	t.add_deck(pos(f,.0,.0,.792),1.019,.516,f.origin.y+.217)
	carnations(pos(f,.0,.219,.79),7,1988,.27)
	rect(p,2.792,1.411)
	# The soldier stands bareheaded on split stones, the helmet under the
	# left arm. Photographs of 2023 and of the planting in autumn.
	var soldier:=pos(p,.02,2.186+.115*1.4,-.03)
	statue("afghan",soldier,1.4,Color("8f8a7f"),.16,.64)
	statue("afghan_rocks",soldier,1.4,Color("8b867b"),.0,.9)
	ball(soldier*Vector3(.05,.052,.02),Vector3.ONE*.112,Color("d9d2b4"),"enamel",18)
	t.small_lamp(f*Vector3(.0,3.03,3.412),.421)

func statue(title:String,f:Transform3D,sz:float,col:Color,metallic:float,roughness:float)->void:
	# The full cast near the visitor and a light copy further down the alley.
	for k in 2:
		casting(title if k==0 else title+"_far",f,sz,col,metallic,roughness)
		var mi:=t.get_child(-1) as GeometryInstance3D
		mi.visibility_range_begin=.0 if k==0 else 27.
		mi.visibility_range_end=27. if k==0 else 130.

func carnations(f:Transform3D,n:int,seed_:int,half:float)->void:
	# Single cut flowers laid side by side on the stone, heads to the front.
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_
	for i in n:
		var x:=(i-(n-1)*.5)*2.*half/(n-1)
		var q:=pos(f,x+rng.randf_range(-.012,.012),.009,rng.randf_range(-.02,.02),rng.randf_range(-.22,.22))
		var tip:=q*Vector3(.0,.021,.142)
		rod(q*Vector3(.0,.0,-.2),tip,.0036,Color("54703f"),"paint",5)
		for s:int in [-1,1]:
			rod(q*Vector3(.0,.002,-.06+.05*s),q*Vector3(.034*s,.006,.0+.05*s),.0028,Color("5d7a48"),"paint",4,.0006)
		rod(tip,q*Vector3(.0,.024,.171),.0062,Color("5a7a45"),"paint",7,.0105)
		var col:=RED_FLOWER.lightened(rng.randf_range(-.04,.1))
		# Three frilled rows of petals opening from the calyx.
		var head:=Transform3D(q.basis*Basis(R,PI*.5-.12),q*Vector3(.0,.026,.17))
		for row in 3:
			for j in 9:
				var a:=(j+.5*row)*TAU/9.
				var out:=Vector3(cos(a),.0,sin(a))
				var side:=Vector3(-sin(a),.0,cos(a))*.0125
				var r:float=[.037,.029,.017][row]
				var h:float=[.012,.021,.029][row]
				var lo:=head*(U*.003*row)
				var l:=head*(out*r+side+U*(h+.003*sin(j*2.7)))
				var m:=head*(out*r-side+U*(h-.003*sin(j*2.1)))
				var c:=col.darkened(.16-.08*row)
				t.quad("paint",lo,l,m,lo,c,Rect2(.01,.0,.02,.02))
				t.quad("paint",lo,m,l,lo,c,Rect2(.01,.0,.02,.02))

func trim_base(f:Transform3D,side:int)->void:
	part(f,Vector3(.0,-.013,1.812*side),4.435,.092,.091,MARBLE,"stone")
	part(f,Vector3(2.213*side,-.013,.0),.091,.092,3.59,MARBLE,"stone")
	for i in 4:
		for j in 14:
			var p:=Vector3((j-6.5)*.292,.047,(.769+i*.284)*side)
			part(f,p,.285,.017,.278,Color("ccbba2") if (i+j)%2==0 else Color("ad8572"),"stone")

# A local line study for the polished black wall. This drawing uses
# helmets, breathing cylinders, a coiled hose and the shovel as anchors.
const PANEL:="""<svg width="464" height="336" viewBox="0 0 464 336" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="fabric"><stop stop-color="#969696"/><stop offset=".46" stop-color="#393939"/><stop offset=".83" stop-color="#1b1b1b"/><stop offset="1" stop-color="#4f4f4f"/></linearGradient>
<linearGradient id="boot" x1="0" x2="0" y1="0" y2="1"><stop stop-color="#272727"/><stop offset=".83" stop-color="#545454"/><stop offset="1" stop-color="#919191"/></linearGradient>
<linearGradient id="metal"><stop stop-color="#4f4f4f"/><stop offset=".31" stop-color="#bfbfbf"/><stop offset=".55" stop-color="#858585"/><stop offset=".91" stop-color="#373737"/></linearGradient>
<linearGradient id="back" x1="0" x2=".82" y1="0" y2="1"><stop stop-color="#060606"/><stop offset=".48" stop-color="#202020"/><stop offset="1" stop-color="#020202"/></linearGradient>
</defs>
<rect width="464" height="336" fill="url(#back)"/>
<g fill="none" stroke="#424242" stroke-width="2.8">
<path d="M75 199L50 84 54 46 85 43 118 92 133 203 M39 181L47 109 40 77 36 77 56 160 M287 181L306 94 335 78 342 52 345 118 416 62"/>
<path d="M77 98L152 64 246 47 341 76 M23 176L56 154 92 173 119 196 175 190 M58 50L60 27 89 26 94 62"/>
</g>
<g stroke="#3b3b3b" fill="url(#fabric)" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">
<path d="M117 147L113 203 147 239 174 266 193 269 188 249 158 187 155 139Z"/>
<path d="M174 271L202 284 Q216 292 211 300 Q171 300 156 283L158 269Z" fill="url(#boot)"/>
<path d="M109 139L93 161 84 221 74 269 92 283 119 269 131 212 144 178 148 140Z"/>
<path d="M78 262Q100 278 119 265L116 294 126 302Q119 312 103 312L76 298 72 286Z" fill="url(#boot)"/>
<path d="M103 65L141 65 159 84 159 111 149 128 157 167 133 176 115 164 93 164 87 134 84 96Z"/>
<path d="M104 79Q78 85 76 111L88 147 108 163 118 149 109 127 104 111 118 94Z"/>
<path d="M98 73Q101 97 111 99L99 118 M84 123L101 116 M112 84L135 96 128 74 M144 87L151 110" fill="none" stroke="#919191"/>
<path d="M114 43L114 66 138 78 146 69 143 58 149 56 141 44Z" fill="#797979"/>
<path d="M130 53L139 52 141 55 M136 64L141 63 M130 48L128 64"/>
<path d="M104 51Q105 28 120 26Q144 23 146 44L154 51 142 47 110 56 101 54Z" fill="url(#metal)"/>
<path d="M114 35L114 47 M129 28L127 43 M108 49L136 44 M99 181L126 187 108 191 M85 226L114 231 102 241 M94 253L114 249 M156 222L178 244" fill="none" stroke="#777"/>
<path d="M106 154Q109 177 144 276" stroke-width="4" stroke="#949494" fill="none"/>
<path d="M135 274L147 266 173 287 168 300 151 298Z" fill="url(#metal)"/>
<path d="M110 145L122 153 126 165 118 171 106 164 101 156Z"/>
<path d="M139 111L155 96 171 99 180 133 167 143 154 124 148 136Z"/>
<path d="M164 109L173 104 186 125M103 156L109 163 117 168" fill="none" stroke="#a9a9a9"/>
<path d="M207 140L202 190 190 222 173 258 201 276 220 269 234 231 257 185 262 162Z"/>
<path d="M183 257L214 264 216 284 192 286 166 271 168 263Z" fill="url(#boot)"/>
<path d="M222 143L255 139 284 194 303 260 296 283 276 277 252 224 220 188 207 174Z"/>
<path d="M269 255L295 253 313 273 335 277 335 284 313 290 275 282Z" fill="url(#boot)"/>
<path d="M213 64L184 74 187 128 218 143 227 93Z" fill="url(#metal)"/>
<path d="M211 50L244 51Q262 60 262 86L260 115 283 128 299 135 298 151Q275 152 257 143L256 163 208 162 212 119 199 81Z"/>
<path d="M221 26L220 46 243 60 252 46 243 29Z" fill="url(#metal)"/>
<path d="M233 36L238 36 248 45 M226 42L238 48"/>
<path d="M208 32Q208 16 226 13Q247 12 249 24L260 29 229 30 207 37 202 33Z" fill="url(#metal)"/>
<path d="M222 20L223 29 M236 20L232 29 M222 62Q262 55 267 95 M254 33Q294 48 298 131Q299 155 360 202" stroke="#777" stroke-width="5" fill="none"/>
<path d="M207 165L254 159 M218 170L244 172 M217 79Q240 80 248 103L260 132 M231 82Q242 108 272 126 M247 208L274 217 M272 232L289 228 M188 231L207 239 M181 247L208 251 M205 85L190 86 196 113 M206 109L215 116 244 119" stroke="#848484" fill="none"/>
<path d="M282 127Q300 121 304 138L303 151 290 156 282 148 290 140Z" fill="url(#metal)"/>
<path d="M293 137L302 139M294 142L303 144"/>
<path d="M393 109Q456 134 412 201Q394 217 368 197" fill="none" stroke="#8c8c8c" stroke-width="6"/>
<path d="M367 177L355 219 363 286 381 298 403 214 417 183Z"/>
<path d="M364 282L382 283 390 304 378 316 349 312 351 305Z" fill="url(#boot)"/>
<path d="M390 168L417 174 420 203 428 256 425 295 402 296 394 231 373 202Z"/>
<path d="M405 285L424 282 432 307 415 313 403 306Z" fill="url(#boot)"/>
<path d="M383 88L413 99Q430 111 418 161L401 186 379 191 364 187 357 159 348 116Z"/>
<path d="M379 91L384 113 368 136 342 113 348 96Z"/>
<path d="M341 92Q332 70 353 61Q378 53 383 73L384 92Q369 101 348 104L334 105Z" fill="url(#metal)"/>
<path d="M353 68L363 95M342 92L375 81 M362 111L352 119 376 133 M381 141L390 161 381 178 M397 188L388 207 M423 239L403 251 M358 248L375 245 363 257 M415 119L415 154 404 174 388 184" stroke="#8d8d8d" fill="none"/>
<path d="M352 119L349 134 349 188 368 207 377 197 370 176 368 153Z"/>
<path d="M355 186L369 183 381 201 373 210 361 205Z" fill="url(#metal)"/>
<path d="M389 180L412 160 402 190 383 211 372 207 373 196Z"/>
<path d="M357 193L365 204 377 207 M371 199L377 199 388 185 M376 220L396 226" fill="none" stroke="#949494"/>
</g></svg>"""

func plaque(f:Transform3D,outline:Array,depth:float,col:Color,mat:String)->void:
	# A planar front, sloping sides and an independent reverse. Used by
	# both the irregular shelter outline and the white sign's metal badges.
	if t.restoring:return
	var xy:=PackedVector2Array()
	for q in outline:xy.append(Vector2(q[0],q[1]))
	if Geometry2D.is_polygon_clockwise(xy):xy.reverse()
	var tris:=Geometry2D.triangulate_polygon(xy)
	assert(tris.size()==(xy.size()-2)*3)
	for j in 2:
		var b:=batch(mat,f.origin)
		var offset:=b.v.size()
		var z:=-depth*j
		var axis:=f.basis.x
		for point in xy:
			b.v.append(f*Vector3(point.x,point.y,z))
			b.n.append(f.basis.z if j==0 else -f.basis.z)
			b.t.append_array([axis.x,axis.y,axis.z,-1.])
			b.u.append(point*Vector2(1.,-1.))
			b.c.append(col)
		for i in range(0,tris.size(),3):
			b.i.append_array([offset+tris[i],offset+tris[i+2-j],offset+tris[i+1+j]])
	var back:=f.basis.z*depth
	for i in xy.size():
		var a:=f*Vector3(xy[i].x,xy[i].y,.0)
		var b:=f*Vector3(xy[i-1].x,xy[i-1].y,.0)
		t.quad(mat,a,b,b-back,a-back,col,Rect2(.01,.0,a.distance_to(b),depth))

func engraved(f:Transform3D)->void:
	# Rebuild the etching procedurally for cold and cached scenes.
	if not t.mats.has("av_etch"):
		var img:=Image.new()
		var code:=img.load_svg_from_string(PANEL,2.)
		assert(code==OK)
		img.generate_mipmaps()
		var m:=ShaderMaterial.new()
		m.shader=preload("res://game/sh/avenues_engraving.gdshader")
		m.set_shader_parameter("etched",ImageTexture.create_from_image(img))
		m.set_shader_parameter("mineral",preload("res://tex/asphalt_02_h.jpg"))
		t.mats.av_etch=m
	part(f,Vector3(.0,.331,-.865),2.27,1.878,.376,Color("67635e"),"stone")
	for i in 8:
		var xa:=(i-4.)*.288
		var xb:=xa+.288
		var za:=-.588+.614*pow(xa/1.152,2)
		var zb:=-.588+.614*pow(xb/1.152,2)
		var a:=f*Vector3(xa,.438,za)
		var b:=f*Vector3(xb,.438,zb)
		var up:=U*1.777
		t.quad("av_etch",a,b,b+up,a+up,CHALK,Rect2(i/8.,.0,.125,1.))
		var d:=pos(f,(xa+xb)*.5,.436,.5*(za+zb),-atan2(zb-za,xb-xa))
		part(d,Vector3(.0,.0,-.076),a.distance_to(b)+.068,1.783,.117,Color("282629"),"stone")
		t.rail(Town.v2(a),Town.v2(b))
	for s:int in [-1,1]:
		var f0:=pos(f,1.169*s,.0,-.468)
		part(f0,U*.181,.293,2.035,1.176,Color("d9d3ca"),"stone")
		for i in 3:
			part(f0,Vector3(.0,.232+.657*i,.608),.295,.649,.046,MARBLE,"stone")
		rect(f0,.31,1.22)
	rect(pos(f,.0,.0,-.837),2.31,.453)

func chernobyl()->void:
	var f:=at(7.47,13.15,.0,-2.61)
	for i in 3:
		var centre:=f.origin+U*.146*(i+1)
		var radius:=2.244-i*.383
		rod(centre-U*.189,centre,radius,Color("cbc5bf"),"stone",48)
		rod(centre-U*.034,centre,radius+.013,MARBLE,"stone",48)
		t.add_disc(centre,radius)
		for j in 26:
			var a:=j*TAU/26.
			var dir:=Vector3(sin(a),.0,cos(a))
			if i==2 and j<10:continue
			rod(centre+dir*(radius-.386),centre+dir*radius,.0041,KERB,"stone",4)
	engraved(f)
	var crest:=[[-1.286,2.202],[1.317,2.202],[1.301,2.342],[1.116,2.404],
		[.842,2.776],[.641,3.682],[.523,3.793],[.104,4.049],[.026,4.07],
		[-.033,4.041],[-.486,3.467],[-.902,3.308],[-1.127,3.151],
		[-1.292,3.098],[-1.263,2.879]]
	plaque(pos(f,.0,.0,.171),crest,.972,Color("bab2a3"),"stone")
	# The six short lines and the red cross over the concave black panel.
	var label:=pos(f,-.118,3.139,.183)
	var texts:=["Ликвидаторам","аварии на","Чернобыльской","АЭС","и других техногенных","катастроф"]
	var widths:=[.769,.508,.824,.276,1.249,.577]
	for i in texts.size():
		var x:float=[-.169,-.066,.04,.019,.083,.086][i]
		letters(texts[i],pos(label,x,-i*.139,.0),widths[i],.091,CHALK,.025)
	var ring_f:=pos(label,-.558,-.262,.0)
	part(ring_f,-U*.109,.136,.215,.017,Color("783735"),"enamel")
	part(ring_f,Vector3(.0,-.072,.002),.222,.135,.021,Color("783735"),"enamel")
	rod(ring_f.origin+ring_f.basis.z*.021,ring_f.origin+ring_f.basis.z*.039,.071,Color("bccccd"),"enamel",21)
	ring(ring_f.origin+ring_f.basis.z*.045,ring_f.basis.z,.076,.008,CHALK,"enamel",21,5)
	var globe_at:=f*Vector3(.186,4.991,-.517)
	rod(f*Vector3(-.311,3.231,-.521),f*Vector3(-.311,5.668,-.521),.065,Color("dfdcd7"),"enamel")
	for i in 15:
		var p:=f*Vector3(.747,3.071+.178*i,-.575)
		rod(p,p+U*.18,.069,RED_FLOWER if i%3==2 else MARBLE,"enamel",20)
	for i in 4:
		var a:=PI*.25*i
		ring(globe_at,f.basis*Vector3(cos(a),.0,sin(a)),.493,.012,Color("64625e"),"steel",30,6)
	for i in 3:
		var rot:=Basis(f.basis.z,-.336)
		var y:=(i-1)*.276
		ring(globe_at+rot*U*y,rot*U,sqrt(.493*.493-y*y),.012,Color("64625e"),"steel",30,6)
	for i in 27:
		var a:=-1.108+i*.084
		var d:=Vector3(sin(a),.0,cos(a))
		var stem:=f*(d*(1.412+.037*sin(i*2.67))+U*.452)
		var head:=f*(Vector3(.912*sin(a*1.34),.491+.013*cos(a*7.),.56+.167*cos(a*13.)))
		rod(stem,head,.006,Color("547146"),"paint",5)
		ball(stem.lerp(head,.603),Vector3(.026,.013,.081),Color("536a37"),"paint",6,f.basis.rotated(U,a))
		ball(head,Vector3(.042,.041,.045),RED_FLOWER.lightened(.061*cos(i*3.1)),"paint",8)
	t.small_lamp(f*Vector3(.0,2.89,2.894),.392)

func prism(f:Transform3D,y0:float,w0:float,y1:float,w1:float,cut:float,col:Color,mat:="stone")->void:
	# Square block with chamfered corners. Unequal widths make a tapered step.
	if t.restoring:return
	var lo:=PackedVector3Array()
	var hi:=PackedVector3Array()
	for i in 8:
		var s:float=[1.,1.,1.,-1.,-1.,-1.,-1.,1.][i]
		var r:float=[-1.,1.,1.,1.,1.,-1.,-1.,-1.][i]
		for k in 2:
			var h:=(w0 if k==0 else w1)*.5
			var c:=h-minf(cut,h)
			var q:=Vector3(s*(h if i in [0,1,4,5] else c),y0 if k==0 else y1,r*(c if i in [0,1,4,5] else h))
			(lo if k==0 else hi).append(f*q)
	for i in 8:
		var j:=(i+1)%8
		var a:=lo[j]
		var b:=lo[i]
		if a.distance_squared_to(b)<.000004:continue
		t.quad(mat,a,b,hi[i],hi[j],col,Rect2(.01,.0,a.distance_to(b),y1-y0))
	for k in range(1,7,2):
		t.quad(mat,hi[0],hi[k+2],hi[k+1],hi[k],col,Rect2(.01,.0,w1,w1))

func wings()->void:
	# Bust of V. F. Margelov, 2018, seen on eight photographs of 2 August
	# 2023. The parachute frame is a separate object behind the plinth.
	var f:=at(-14.17,-5.19,.0,PI*.5)
	var coat:=Color("4a3d3b")
	var brown:=Color("5d4a46")
	prism(f,-.12,.985,.105,.985,.17,coat)
	prism(f,.105,.93,.165,.915,.16,brown)
	prism(f,.165,.9,.3,.87,.15,coat)
	prism(f,.3,.87,.39,.74,.14,brown)
	prism(f,.39,.715,.62,.705,.004,coat)
	prism(f,.62,.765,.655,.765,.004,brown)
	prism(f,.655,.71,.745,.7,.004,coat)
	prism(f,.745,.755,.78,.755,.004,brown)
	prism(f,.78,.69,1.655,.645,.004,coat)
	prism(f,1.655,.68,1.7,.77,.004,brown)
	prism(f,1.7,.785,1.79,.785,.004,coat)
	prism(f,1.79,.41,1.855,.4,.004,coat)
	rect(f,.97,.97)
	# Metal plates on the front and the right side. Only the lines that
	# can be read on the photograph are set. The two last lines are not.
	var plate:=pos(f,.0,.845,.345).rotated_local(R,-.0257)
	part(plate,Vector3.ZERO,.468,.655,.012,Color("6d4d47"),"enamel")
	var ink:=Color("c9ad86")
	var rows:=[["Герой Советского Союза",.283,.021,.478],["(1944 г.)",.09,.02,.443],
		["МАРГЕЛОВ",.193,.032,.403],["Василий Филиппович",.352,.033,.362],["1908–1990 гг.",.161,.02,.325],
		["Генерал армии,",.178,.021,.294],["командующий",.163,.021,.266],["Воздушно-десантными",.265,.021,.237],
		["войсками СССР",.185,.021,.209],["1954–1959  1961–1979 гг.",.268,.02,.179]]
	for row in rows:letters(row[0],pos(plate,.0,row[3],.01),row[1],row[2],ink,.006)
	badge(pos(plate,.0,.553,.013),.171,.008,false)
	part(pos(f,.337,.86,.0,PI*.5),Vector3.ZERO,.44,.62,.022,Color("6d4d47"),"enamel")
	var bronze:=Color("66504a")
	prism(f,1.855,.4,1.93,.385,.004,coat)
	statue("margelov",pos(f,.0,1.885,.012),1.72,bronze,.44,.46)
	carnations(pos(f,.0,1.79,.285,.0),5,2018,.24)
	canopy()

func badge(f:Transform3D,w:float,depth:float,full:=true)->void:
	# Airborne insignia, a canopy between two climbing transports. The
	# outline is measured in units of the overall span.
	var gold:=Color("cf9a1f") if full else Color("a88148")
	var mat:="enamel"
	var dome:=[]
	for i in 17:
		var a:=PI*i/16.
		dome.append([w*.161*cos(a),w*(.163+.182*sin(a))])
	dome.append([-w*.08,w*.181])
	dome.append([.0,w*.159])
	dome.append([w*.08,w*.181])
	plaque(f,dome,depth,gold,mat)
	var shape:=[[.31,.107],[.322,.07],[.31,.032],[.378,.041],[.505,.008],[.388,-.042],[.262,-.054],
		[.175,-.136],[.14,-.195],[.165,-.214],[.156,-.238],[.043,-.234],[.049,-.21],[.093,-.179],[.14,-.078],[.132,-.015],[.152,.049],[.185,.055],[.204,.039],[.252,.074]]
	for s:int in [-1,1]:
		var line:=[]
		for p in shape:line.append([p[0]*w*s,p[1]*w])
		plaque(f,line,depth,gold,mat)
	for i in 5:
		var x:=(i-2)*.076*w
		rod(f*Vector3(x,.17*w,-depth*.5),f*Vector3(.0,-.27*w,-depth*.5),.0035 if full else .0009,gold,mat,5)
	star(pos(f,.0,.025*w,.0),.063*w,Color("8e2430"))

func canopy()->void:
	var f:=at(-15.72,-5.19,.0,PI*.5)
	var coat:=Color("453b3b")
	prism(f,-.12,.93,.79,.93,.004,coat)
	prism(f,.79,.96,.83,.96,.004,Color("5d4a46"))
	prism(f,.83,.86,.875,.82,.004,coat)
	rect(f,.95,.95)
	var c:=WHITE_FRAME
	rod(f*Vector3(.0,.86,.0),f*Vector3(.0,4.57,.0),.054,c,"enamel",14)
	part(f,U*.87,.31,.022,.31,c,"enamel")
	var rim:=3.78
	var r:=1.225
	ring(f*(U*rim),U,r,.024,c,"enamel",48,7)
	for h in [.3,.55]:ring(f*(U*(rim+h)),U,r*sqrt(1.-pow(h/.8,2)),.014,c,"enamel",36,6)
	for i in 12:
		var a:=i*TAU/12.
		var arc:=PackedVector3Array()
		for j in 9:
			var q:=j*PI/16.
			arc.append(f*Vector3(sin(a)*r*cos(q),rim+.8*sin(q),cos(a)*r*cos(q)))
		pipe(arc,.015,c,"enamel",6)
	for s:int in [-1,1]:
		rod(f*Vector3(-r,rim,.02*s),f*Vector3(r,rim,.02*s),.019,c,"enamel",7)
	rod(f*Vector3(.0,rim,-r),f*Vector3(.0,rim,r),.019,c,"enamel",7)
	# Pressed white valance with a scalloped lower edge, double sided.
	for i in 72:
		var a:=i*TAU/72.
		var b:=(i+1)*TAU/72.
		var da:=.075+.062*absf(cos(a*12.))
		var db:=.075+.062*absf(cos(b*12.))
		var p:=func(q:float,rr:float,y:float)->Vector3:return f*Vector3(sin(q)*rr,y,cos(q)*rr)
		t.quad("enamel",p.call(a,r+.026,rim-da),p.call(b,r+.026,rim-db),p.call(b,r+.026,rim+.052),p.call(a,r+.026,rim+.052),c,Rect2(.01,.0,.1,.15))
		t.quad("enamel",p.call(b,r+.022,rim-db),p.call(a,r+.022,rim-da),p.call(a,r+.022,rim+.052),p.call(b,r+.022,rim+.052),c,Rect2(.01,.0,.1,.15))
	for i in 24:
		var a:=(i+.5)*TAU/24.
		rod(f*Vector3(sin(a)*.09,.88,cos(a)*.09),f*Vector3(sin(a)*r,rim-.04,cos(a)*r),.0085,c,"enamel",5)
	# The motto follows the front half of the dome just above its rim.
	var motto:="НИКТО, КРОМЕ НАС!"
	for i in motto.length():
		var letter:=motto[i]
		if letter==" ":continue
		var a:=(i-(motto.length()-1)*.5)*.142
		var q:=pos(f,sin(a)*(r+.055),rim+.06,cos(a)*(r+.055),a)
		var narrow:=letter in [",","!"]
		letters(letter,pos(q,.0,-.03 if letter=="," else .0,.0),.035 if narrow else .124,.08 if letter=="," else .178,Color("a92440"),.018)
	badge(pos(f,.0,3.525,.13),1.13,.018)
	var gold:=Color("d29d20")
	for i in 3:
		var x:=(i-1)*.385
		letters("ВДВ"[i],pos(f,x,2.99 if i==1 else 2.86,.12,.0).rotated_local(B,-.09*(i-1)),.31 if i==1 else .24,.41 if i==1 else .37,gold,.022)
	rod(f*Vector3(-.47,3.07,.08),f*Vector3(.47,3.07,.08),.009,c,"enamel",6)
	# Pole on a small footing at the edge of the soldiers' memorial.
	var g:=at(-13.4,-8.55)
	part(g,-U*.12,.62,.235,.62,KERB,"stone")
	rod(g.origin,g*Vector3(.0,7.24,.0),.046,Color("8db8ba"),"enamel",12,.028)
	ball(g*Vector3(.0,7.27,.0),Vector3.ONE*.045,ALU,"steel",10)
	obstacle(g.origin,.12)
	if not t.mats.has("pennant"):
		var cloth:=ShaderMaterial.new()
		cloth.shader=preload("res://game/sh/pennant.gdshader")
		t.mats.pennant=cloth
	for i in 9:
		for k in 2:
			var xa:=.035+i*.145
			var xb:=xa+.145
			var y:=6.27+.45*k
			var z:=func(x:float)->float:return .055*sin(x*4.6)
			t.quad("pennant",g*Vector3(xa,y,z.call(xa)),g*Vector3(xb,y,z.call(xb)),g*Vector3(xb,y+.45,z.call(xb)),g*Vector3(xa,y+.45,z.call(xa)),
				Color("49a64a") if k==0 else Color("4ba7d6"),Rect2(i/9.,.5-.5*k,1./9.,.5))
