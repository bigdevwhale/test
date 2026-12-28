extends "res://game/commercial.gd"
## Park restaurant. Local +Z points from the glass entrance to the monument.
## Unlike a street shop this facade exposes both floors and the roof truss.
## See docs/barkhat.md for the aerial fit and the independent ground views.

const OAK := Color("bd8958")
const TURNED := Color("896243")
const STAIN := Color("493933")
const CHESTNUT := Color("372c2a")
const LAP := Color("52423c")
const SEAM := Color("312728")
const ZINC_DARK := Color("443e40")
const GRILLE := Color("282627")
const EDGE := Color("716158")
const AMBER := Color("ffcb85")
const MOSS := Color(.091,.302,.238,.12)
const SAND := Color(.823,.724,.609,.12)
const LINEN := Color(.917,.875,.782,.46)
const PITCH := 2.64/7.44
const GLASS_Z := -1.733
const F := Transform3D(Basis(U,PI*.5+.045),Vector3(230.8,.45,-201.3))
const INNER := "barkhat_oak"
const SERVICE := [[7.943,-3.002,.0],[12.668,-5.661,.0],[9.647,-20.765,PI],[.401,-20.768,PI]]

func build() -> void:
	var oak := ShaderMaterial.new()
	oak.shader=preload("res://game/sh/avenues_barkhat.gdshader")
	oak.set_shader_parameter("oak",preload("res://tex/brown_planks_09_d.jpg"))
	oak.set_shader_parameter("grain",preload("res://tex/brown_planks_09_n.jpg"))
	t.mats[INNER]=oak
	if not t.mats.has("av_glass"):
		var glass := ShaderMaterial.new()
		glass.shader=preload("res://game/sh/avenues_glass.gdshader")
		t.mats.av_glass=glass
	if not t.mats.has("av_bark"):
		t.wallmat("av_bark","bark_brown_02",1.131,.135,.0,.895,.0,1.158)
	dice.seed=214091223106
	for q in [[.0,12.24,-14.29,GLASS_Z],[-10.25,8.26,-13.68,-1.92],
				[5.,17.22,-20.71,-14.23],[9.86,7.53,-14.3,-5.75],[7.54,2.87,-5.77,-3.04]]:
		rect(pos(F,q[0],0.,.5*(q[2]+q[3])),q[1],q[3]-q[2])
	for side: int in [-1,1]:
		for x: float in [1.124,6.182]:
			obstacle(F*Vector3(x*side,0.,.133),.214,12)
		t.small_lamp(F*Vector3(side*1.25,1.39,.768),.287)
	for point in SERVICE:
		var door := pos(F,point[0],.115,point[1],point[2])
		t.add_deck(pos(door,.0,.0,.27),1.436,.76,door.origin.y+.009)
		var lower := pos(door,.0,-.181,.816)
		t.add_deck(lower,1.436,.372,lower.origin.y)
		part(lower,-U*.454,1.435,.419,.371,EDGE,"stone")
		part(lower,-U*.036,1.439,.036,.375,ZINC,"stone")
	exterior_stairs()
	undergrowth()
	if t.restoring:return
	main_shell()
	east_face()
	annex()
	back_of_house()
	dining_rooms()

func clear_pane(f: Transform3D,w: float,lh: float,rh: float) -> void:
	var a := f.origin-f.basis.x*(.5*w)
	var b := a+f.basis.x*w
	t.quad("av_glass",a,b,b+U*rh,a+U*lh,Color.BLACK,Rect2(0,0,1,1))

func cladding(f: Transform3D,w: float,h: float,c: Color = LAP) -> void:
	# Shiplap is used only on the outside. The interior face is flush.
	part(f,-B*.035,w,h,.107,SEAM,"wood")
	var count := maxi(1,roundi(h/.184))
	for i in count:
		var step_ := h/count
		var stain := c.darkened(dice.randf_range(.0,.112))
		part(f,Vector3(0,i*step_,.024),w,step_-.009,.048,stain,"wood")

func split_log(x: float, h: float, r: float) -> void:
	# Irregular hewn posts have pronounced knots on the two corner logs.
	var b := batch("av_bark",F.origin)
	var phase := x*1.777
	var segments := 16
	var rows := ceili(h/.136)
	var root := b.v.size()
	for i in rows+1:
		var v := i/float(rows)
		var y := (h-.24)*v+.054
		var drift := Vector3(.018*sin(v*9.67+phase),0.,.133+.013*sin(6.7*v))
		for j in segments+1:
			var a := TAU*j/segments
			var dir := R*cos(a)-B*sin(a)
			var n := .013*sin(3.*a+v*6.+phase)+.005*sin(11.*a+6.*v)
			var knots := 1.-smoothstep(.0,.38,absf(sin(y*2.284+cos(4.*a+phase))))
			var rough := knots*(.04 if absf(x)>4. else .017)
			var radius := r+.044*pow(1.-v,4.)+n+rough
			var d := dir*(radius-r)
			var tang := F.basis*(-R*sin(a)-B*cos(a))
			b.v.append(F*(Vector3(x,y,0.)+drift+dir*r+d))
			b.u.append(Vector2(r*a,y))
			b.c.append(Color("685047").darkened(.087*sin(7.*a+phase)+.248*knots))
			b.n.append(F.basis*(dir+U*(.05*sin(y*3.+phase)+rough*4.)).normalized())
			b.t.append_array([tang.x,tang.y,tang.z,1.])
			if i and j<segments:
				var p := root+i*(segments+1)+j
				var k := p-segments-1
				b.i.append_array([k,p+1,k+1,k,p,p+1])
	var f := pos(F,x,0.,.133)
	rod(f.origin-U*.439,f.origin+U*.092,r+.049,ZINC_DARK,"enamel",16)
	rod(f.origin+U*(h-.228),f.origin+U*(h-.039),r+.039,STAIN,"post",16)
	part(f,U*(h-.054),.418,.139,.376,TURNED,"wood")
	part(f,Vector3(.0,.065,.253),.119,.621,.119,GRILLE,"steel")
	part(f,Vector3(.0,.686,.251),.087,.018,.088,AMBER,"lamp")

func main_shell() -> void:
	part(F,Vector3(0,-1.39,-7.955),12.27,1.363,12.69,EDGE,"stone")
	part(F,Vector3(0,-.071,-7.99),12.218,.083,12.546,TURNED,INNER)
	# The mezzanine has an opening over the turning stairs at the back.
	for q in [[-3.72,4.646,-7.96,12.19],[4.144,3.8,-7.96,12.19],
				[.423,3.66,-4.76,5.91],[.423,3.66,-12.914,2.684]]:
		part(F,Vector3(q[0],2.866,q[2]),q[1],.439,q[3],Color("635041"),INNER)
		part(F,Vector3(q[0],3.305,q[2]),q[1],.087,q[3],Color("c9996e"),INNER)
	# Deep interior lining stays warm when the park is in darkness.
	part(F,Vector3(.0,.0,-14.187),12.165,5.88,.21,STAIN,"wood")
	part(F,Vector3(.0,.0,-14.06),12.126,5.66,.08,OAK,INNER)
	for s: int in [-1,1]:
		var wall := pos(F,s*6.084,0.,-7.964,PI*.5*s)
		if s==1:
			cladding(wall,12.572,5.681)
			part(wall,Vector3(.0,.0,-.131),12.41,5.424,.098,OAK,INNER)
		else:
			# Pass-through to the lower south dining room.
			cladding(pos(wall,0.,2.34,0.),12.572,3.341)
			for i in [-1,1]:
				part(wall,Vector3(i*3.917,0.,-.131),4.604,5.44,.093,OAK,INNER)
			part(wall,Vector3(0.,2.34,-.131),3.251,3.111,.093,OAK,INNER)
		for y: float in [.142,3.393]:
			part(wall,Vector3(.0,y,-.197),12.431,.157,.058,TURNED,INNER)
		for z: float in [-5.64,-9.44,-12.826]:
			part(F,Vector3(s*5.869,.0,z),.217,5.612,.291,TURNED,INNER)
			part(F,Vector3(s*1.492,3.392,z),.241,3.505,.248,OAK,INNER)
		# Roof beams and soffit. Outer run 7.44 m, rise 2.64 m.
		var r := pos(F,.0,7.976,.0).rotated_local(B,-s*atan(PITCH))
		var run := Vector2(7.44,2.64).length()
		var mid := run*.5*s
		part(r,Vector3(mid,-.129,-7.32),run,.129,16.264,ZINC_DARK,"slate")
		part(r,Vector3(mid,-.268,-7.32),run,.139,16.21,TURNED,"wood")
		part(r,Vector3(s*3.224,-.311,-7.978),6.448,.046,12.553,OAK,INNER)
		# Separate narrow boards beneath the broad triangular canopy.
		for i in 45:
			var w := run/45.
			var c := Color("c29c72").darkened(dice.randf_range(.0,.147))
			part(r,Vector3((i+.5)*w*s,-.308,-.479),w-.007,.043,2.53,c,INNER)
		for q: float in [3.729,6.182]:
			part(F,Vector3(s*q,7.446-q*PITCH,-.434),.137,.243,2.476,TURNED,"post")
		for z in [-1.797,-5.64,-9.44,-12.826,-14.04]:
			part(r,Vector3(s*3.212,-.529,z),6.477,.237,.266,TURNED,INNER)
		for z in [.792,-15.41]:
			part(r,Vector3(mid,-.32,z),run+.034,.316,.137,CHESTNUT,"wood")
			part(r,Vector3(mid,-.103,z+.085),run+.021,.094,.084,ALU,"steel")
		part(r,Vector3(s*run,-.271,-7.294),.138,.256,16.239,SEAM,"wood")
		for j in 28:
			part(r,Vector3(mid,.001,-15.358+j*.592),run,.023,.032,ZINC_DARK,"metal")
		split_log(1.124*s,7.56-1.124*PITCH,.203)
		split_log(6.182*s,7.56-6.182*PITCH,.224)
		part(F,Vector3(1.124*s,7.206-1.124*PITCH,-.411),.214,.453,2.332,TURNED,"post")
		# The solid end of the ridge above the kitchen.
		var a := F*Vector3(.0,5.498,-14.295)
		var b := a+F.basis.x*s*6.1
		var c := a+U*2.219
		t.quad("wood",a,b,b.lerp(c,.5),c,STAIN,Rect2(0,0,6.1,2.31))
		t.quad(INNER,b,a,a.lerp(c,.5),c,OAK,Rect2(0,0,6.1,2.31))
	rod(F*Vector3(.0,8.,-15.481),F*Vector3(.0,8.,.917),.066,ZINC_DARK,"metal",9)
	part(F,Vector3(.0,7.435,-7.126),.193,.243,15.863,TURNED,INNER)
	for z in [-1.81,-5.64,-9.44,-12.826]:
		part(F,Vector3(.0,5.325,z),11.995,.207,.219,TURNED,INNER)


func east_face() -> void:
	var f := pos(F,0.,.0,GLASS_Z)
	for x: float in [-5.981,-3.521,-.914,.914,3.521,5.981]:
		var h := 7.564-absf(x)*PITCH
		part(f,Vector3(x,0.,0.),.264,h,.313,STAIN,"post")
		part(f,Vector3(x,.0,-.191),.311,h,.092,TURNED,INNER)
		part(f,Vector3(x,.02,.169),.193,h-.124,.043,LAP,"post")
	for s: int in [-1,1]:
		# Two upright panes below a single clear pane and a clipped fanlight.
		for q in [[.987,3.433],[3.589,5.906]]:
			var l := minf(q[0]*s,q[1]*s)
			var r := maxf(q[0]*s,q[1]*s)
			var x := .5*(l+r)
			var w := r-l
			part(f,Vector3(x,.0,.0),w,.224,.218,LAP,"wood")
			part(f,Vector3(x,.183,.124),w+.08,.042,.087,SEAM,"steel")
			part(f,Vector3(x,.223,.071),.081,2.426,.109,CHESTNUT,"enamel")
			clear_pane(pos(f,x,.206,.023),w,2.461,2.461)
			clear_pane(pos(f,x,3.448,.023),w,1.535,1.535)
			clear_pane(pos(f,x,5.224,.023),w,2.363-absf(l)*PITCH,2.363-absf(r)*PITCH)
			for edge_: float in [l,r]:
				part(f,Vector3(edge_,.21,.087),.065,2.457,.093,SEAM,"post")
				part(f,Vector3(edge_,3.48,.087),.069,1.491,.095,SEAM,"post")
		var slant := pos(f,.0,7.672,.0).rotated_local(B,-s*atan(PITCH))
		part(slant,Vector3(s*3.271,-.172,.003),6.56,.198,.271,CHESTNUT,"wood")
		part(slant,Vector3(s*3.206,-.212,-.172),6.398,.237,.076,TURNED,INNER)
		var upper := pos(f,.892*s,3.325,-.099)
		part(upper,Vector3(.0,.0,.0),.262,3.79,.139,TURNED,INNER)
		for x: float in [1.124,3.021,5.731]:
			var p := pos(f,x*s,2.642,.195)
			part(p,Vector3.ZERO,.121,.121,.127,GRILLE,"enamel")
			part(p,Vector3(.0,-.032,.04),.084,.033,.078,AMBER,"led")
	for y in [2.611,3.353,4.951]:
		part(f,Vector3(0.,y,.0),12.114,.193,.275,CHESTNUT,"wood")
		part(f,Vector3(0.,y,-.174),11.961,.226,.173,TURNED,INNER)
	for i in 4:
		part(f,Vector3(.0,2.758+i*.158,.014),11.99,.155,.228,STAIN.darkened(i*.016),"wood")
	part(f,Vector3(.0,5.116,.0),12.011,.168,.217,STAIN,"wood")
	# The centre opening is taller. No billboard across the glazed entrance.
	clear_pane(pos(f,0.,3.437,.018),1.652,1.599,1.599)
	clear_pane(pos(f,0.,5.543,.018),1.652,1.054,1.054)
	part(f,Vector3(.0,4.991,.033),1.855,.564,.238,STAIN,"wood")
	part(f,Vector3(.0,6.538,.033),1.855,.71,.237,STAIN,"wood")
	for s in [-1,1]:
		var a := f*Vector3(.0,7.59,.138)
		var b := f*Vector3(.936*s,7.271,.138)
		var c := f*Vector3(.936*s,7.158,.138)
		var d := f*Vector3(0.,7.158,.138)
		if s==1:t.quad("wood",d,c,b,a,LAP,Rect2(0,0,.936,.43))
		else:t.quad("wood",c,d,a,b,LAP,Rect2(0,0,.936,.43))
	var door := pos(f,.0,.014,.078)
	for s: int in [-1,1]:
		var x := .415*s
		clear_pane(pos(door,x,.091,.007),.747,1.956,1.956)
		for u: float in [.046,.79]:
			part(door,Vector3(s*u,.0,.0),.092,2.172,.148,SEAM,"enamel")
		for y: float in [.0,2.046]:
			part(door,Vector3(x,y,.031),.831,.124,.121,SEAM,"enamel")
		var a := door*Vector3(s*.183,.845,.087)
		pipe([a,a+f.basis.z*.09,a+f.basis.z*.09+U*.573,a+U*.573],.019,ALU,"steel",7)
		for y in [.321,1.164,1.894]:
			var hinge := door*Vector3(s*.812,y,.071)
			rod(hinge,hinge+U*.098,.022,ZINC_DARK,"steel",8)
	clear_pane(pos(door,0.,2.181,.0),1.687,.447,.447)
	part(door,Vector3(.0,2.159,.0),1.681,.067,.159,SEAM,"enamel")
	part(door,Vector3(.0,-.017,.087),1.71,.057,.322,ALU,"steel")
	# Eaves project beyond the solid walls on both sides.
	for side: int in [-1,1]:
		var p := pos(F,7.385*side,5.051,-7.453)
		rod(p.origin-F.basis.z*7.878,p.origin+F.basis.z*8.199,.068,ZINC_DARK,"metal",9)
		var drop := F*Vector3(6.217*side,.0,-13.919)
		pipe([p.origin-F.basis.z*6.458,drop+U*4.829,drop+U*.233,drop+U*.114+F.basis.x*.117*side],.062,ZINC_DARK,"metal",9)

func annex() -> void:
	# Three paired windows facing the lawn on the low southern wing.
	var f := pos(F,-10.228,0.,-1.92)
	part(f,Vector3(.0,-1.34,-5.852),8.314,1.367,11.771,EDGE,"stone")
	part(f,Vector3(.0,.0,-5.84),8.303,.092,11.665,OAK,INNER)
	cladding(f,8.301,.496)
	cladding(pos(f,0.,2.383,.0),8.301,.557)
	for i in 3:
		var x := (i-1)*2.65
		clear_pane(pos(f,x,.465,.025),2.37,1.968,1.968)
		for u: float in [-1.183,.0,1.183]:
			part(f,Vector3(x+u,.46,.046),.073,1.985,.116,SEAM,"enamel")
		for y in [.474,2.355]:
			part(f,Vector3(x,y,.044),2.403,.068,.134,CHESTNUT,"wood")
	for j in 4:
		var x := (j-1.5)*2.65
		part(f,Vector3(x,.0,.0),.304,2.926,.198,LAP,"post")
		part(f,Vector3(x,.082,-.149),.328,2.928,.157,TURNED,INNER)
	for q in [[-4.105,-5.84,-PI*.5,11.72],[0.,-11.622,PI,8.261]]:
		var end := pos(f,q[0],.0,q[1],q[2])
		cladding(end,q[3],2.927)
		part(end,-B*.119,q[3]-.03,2.94,.127,OAK,INNER)
	var r := pos(f,.0,3.816,-5.804).rotated_local(B,.126)
	part(r,-U*.167,9.899,.167,13.269,ZINC_DARK,"slate")
	part(r,Vector3(.0,-.319,.0),9.851,.18,13.189,TURNED,"wood")
	part(r,Vector3(.0,-.385,.0),8.317,.084,11.737,OAK,INNER)
	for z in [-6.592,6.602]:
		part(r,Vector3(.0,-.313,z),9.874,.327,.137,STAIN,"wood")
		part(r,Vector3(.0,-.093,z),9.915,.067,.162,ZINC,"steel")
	for i in 23:
		part(r,Vector3(.0,.002,6.472-.59*i),9.887,.019,.042,ZINC_DARK,"metal")

	for j in 8:
		var x := (j-3.5)*1.034
		var h := .565+.1266*x
		part(f,Vector3(x,2.917,-.021),1.034,h,.097,LAP,"wood")
		part(f,Vector3(x,2.92,-11.614),1.034,h,.121,LAP,"wood")
	var side := pos(f,-4.223,0.,-.861,-PI*.5)
	ac(pos(side,0.,1.893,.278))
	for z in [-2.188,-5.289,-8.495]:
		part(r,Vector3(0.,-.589,5.738+z),8.258,.248,.18,OAK,INNER)
	for i in 3:
		var x := (i-1)*2.65
		var room := pos(f,x,.084,-1.477)
		table_for_four(room,i%2==1)
		orbit(pos(room,0.,2.172,0.),.613+.1266*x,.393,true)
	booth(pos(f,-2.505,.094,-4.696,PI*.5),2.596,SAND)
	booth(pos(f,-2.447,.094,-7.512,PI*.5),2.418,SAND)


func back_of_house() -> void:
	# Two connected volumes west of the ridge. The tall trees obscure their
	# wall details in the ground views. Keep service elevations understated.
	for q in [[5.,-17.452,17.22,6.52,4.073],[9.853,-10.07,7.53,8.666,3.664],[7.54,-4.424,2.857,2.769,3.056]]:
		var f := pos(F,q[0],0.,q[1])
		var w: float=q[2]
		var d: float=q[3]
		var h: float=q[4]
		part(f,-U*1.453,w,1.58,d,EDGE,"stone")
		part(f,U*.097,w,h-.274,d,LAP,"wood")
		part(f,U*(h-.392),w+.327,.244,d+.326,STAIN,"wood")
		part(f,U*(h-.153),w+.488,.157,d+.513,ZINC_DARK,"metal")
		for i: int in [-1,1]:
			part(f,Vector3(.0,h,i*(d*.5+.197)),w+.494,.108,.107,SEAM,"metal")
			for s: int in [-1,1]:
				part(f,Vector3((w*.5-.034)*s,0.,(d*.5-.034)*i),.159,h-.205,.159,CHESTNUT,"post")
		var n := ceili(w/.63)
		for j in n:
			part(f,Vector3((j+.5-n*.5)*w/n,h+.003,0.),.037,.018,d+.186,ZINC_DARK,"steel")
	for point in SERVICE:
		var f := pos(F,point[0],.115,point[1],point[2])
		part(f,Vector3(.0,-1.23,.27),1.436,1.239,.751,EDGE,"stone")
		part(f,Vector3(.0,.0,.0),1.204,2.245,.087,SEAM,"steel")
		part(f,Vector3(.0,.069,.061),1.087,2.119,.053,CHESTNUT,"enamel")
		part(f,Vector3(.0,.196,.091),.984,.657,.044,LAP,"enamel")
		part(f,Vector3(.0,1.18,.091),.912,.863,.043,ZINC_DARK,"enamel")
		part(f,Vector3(-.442,1.032,.121),.139,.034,.062,ALU,"steel")
		part(f,Vector3(0.,2.394,.333),1.65,.095,.861,SEAM,"metal")
		part(f,Vector3(.0,2.352,.288),.493,.059,.167,AMBER,"led")
	for p in [[13.715,-16.095,PI*.5],[13.715,-17.438,PI*.5],[6.399,-2.433,PI*.5]]:
		ac(pos(F,p[0],1.843,p[1],p[2]))
	for p in [[10.157,-13.761,3.63],[8.93,-10.967,3.62],[.326,-17.322,4.03]]:
		var v := pos(F,p[0],p[2],p[1])
		part(v,Vector3.ZERO,1.16,.22,.966,ZINC_DARK,"metal")
		rod(v.origin,v.origin+U*.989,.327,ZINC,"steel",14)
		rod(v.origin+U*.89,v.origin+U*1.042,.403,SEAM,"steel",14,.482)
		rod(v.origin+U*1.056,v.origin+U*1.217,.459,ALU,"steel",14,.162)
		ring(v.origin+U*.356,U,.333,.028,ZINC_DARK,"steel",16,5)

func exterior_stairs() -> void:
	# Separate decks permit walking up each riser from the asphalt.
	landing(pos(F,.0,.0,-.339),3.397,2.778,3,6,true)
	landing(pos(F,-.642,-2.4,7.815),4.448,3.33,4,3,false)
	landing(pos(F,-1.26,-3.52,12.855),2.896,1.55,3,2,false)
	run_steps(pos(F,.0,.0,1.05),15,.34,2.348,true)
	# On the lower flight there is a narrow level break between the two runs.
	run_steps(pos(F,-1.26,-2.4,9.48),3,.284,2.885,false)
	landing(pos(F,-1.26,-2.88,10.638),2.889,.612,3,1,false)
	run_steps(pos(F,-1.26,-2.88,10.944),4,.284,2.885,false)
	for s: int in [-1,1]:
		var x := 1.081*s
		var b := F*Vector3(x,.0,1.024)
		var a := b-F.basis.z*.645
		var c := F*Vector3(x,-2.40,6.115)
		for i in 6:
			var p := b.lerp(c,i/5.)
			rod(p-U*.141,p+U*.944,.025,GRILLE,"steel",8)
			rod(p-U*.173,p+U*.034,.051,SEAM,"enamel",8)
		for y: float in [.325,.632,.94]:
			var h := U*y
			pipe([a+h,b+h,c+h],.031 if y>.8 else .015,GRILLE,"enamel",8)
		t.rail(Town.v2(a),Town.v2(c))
	# Four low bollards with rectangular diffusers on the lawn-facing edge.
	for q in [[-2.761,12.299,-3.52],[-2.761,10.625,-2.88],
				[-2.761,9.19,-2.4],[-2.761,6.336,-2.4]]:
		var f := pos(F,q[0],q[2],q[1])
		part(f,-U*.454,.14,1.134,.14,ZINC_DARK,"steel")
		part(f,U*.644,.158,.146,.158,GRILLE,"steel")
		part(f,Vector3(.081,.521,.0),.026,.226,.103,AMBER,"led")
		part(f,Vector3(.049,.565,.078),.063,.166,.019,AMBER,"lamp")
		t.small_lamp(f*Vector3(.225,.651,.0),.126)
		obstacle(f.origin,.093,6)

func landing(f: Transform3D,w: float,d: float,n: int,k: int,dark: bool) -> void:
	t.add_deck(f,w,d+.008,f.origin.y)
	if t.restoring:return
	var col := Color("544744") if dark else Color("b9a895")
	var m := "wood" if dark else "stone"
	part(f,-U*1.334,w,1.281,d,col.darkened(.245),m)
	for i in n:
		for j in k:
			var p := Vector3((i+.5-n*.5)*w/n,-.054,(j+.5-k*.5)*d/k)
			var c := col.darkened(.069*absf(sin(i*2.822+j*3.363)))
			part(f,p,w/n-.007,.054,d/k-.007,c,m)
	for s: int in [-1,1]:
		part(f,Vector3(s*(w+.037)*.5,-.351,.0),.041,.349,d,EDGE,m)

func run_steps(f: Transform3D,n: int,tread: float,w: float,dark: bool) -> void:
	var face := Color("433935") if dark else Color("998774")
	var top := Color("594b45") if dark else Color("b9a794")
	var material := "wood" if dark else "stone"
	for i in n:
		var step_ := pos(f,.0,-.16*(i+1),tread*(i+.5))
		t.add_deck(step_,w+.012,tread+.021,step_.origin.y)
		if t.restoring:continue
		part(step_,-U*1.19,w,1.137,tread,face.darkened(.168),material)
		var s := 2 if dark else 3
		for j in s:
			var c := top.darkened(.054*absf(sin(i+j*3.471)))
			part(step_,Vector3((j+.5-s*.5)*w/s,-.055,.009),w/s-.004,.055,tread+.023,c,material)
		part(step_,Vector3(.0,-.046,tread*.5+.021),w+.008,.038,.019,EDGE,"steel")
		if dark:
			part(step_,Vector3(.0,-.005,tread*.5-.018),w-.014,.005,.028,EDGE,"steel")
			for side: int in [-1,1]:
				part(step_,Vector3(side*w*.5,-.251,.0),.045,.24,tread+.008,SEAM,"enamel")
		else:
			part(step_,Vector3(-w*.354,-.046,tread*.5+.034),.694,.017,.017,AMBER,"led")

func undergrowth() -> void:
	if not t.hedge:return
	var planting: Array=[]
	# Low groundcover flanks only the steep flight. Keep a shoulder clear
	# alongside the lower landing for the path arriving from the north.
	var roll := RandomNumberGenerator.new()
	roll.seed=198943
	for s: int in [-1,1]:
		for i in 8:
			for j in 3:
				var p := F*Vector3(s*(1.651+.581*j+roll.randf_range(-.072,.083)),0.,1.441+i*.607+.22*j)
				var sz := roll.randf_range(.741,1.149)
				var height := roll.randf_range(.344,.632)
				var b := Basis(U,roll.randf_range(-PI,PI)).scaled(Vector3(sz,height,sz))
				planting.append(Transform3D(b,t.gy(p.x,p.z)-U*.079))
	t.many(t.hedge,planting,[],116.)


func orbit(f: Transform3D,stem: float,radius: float,looped: bool) -> void:
	# Two fixture families visible at the same time through the front glass.
	var mount := f.origin+U*maxf(stem,.109)
	rod(mount-U*.065,mount+U*.082,.089,BRASS,"steel",10)
	if looped:
		for i in 3:
			var a := PI*i/3.+.16
			var axis := f.basis*Vector3(.326*cos(a),1.,.326*sin(a)).normalized()
			var center := f.origin+U*.062*i
			ring(center,axis,radius,.022,LINEN,"lamp",20,5)
			var end := f*Vector3(radius*.776*cos(a),-.229*radius+.062*i,radius*.776*sin(a))
			rod(end,mount,.0065,GRANITE,"steel",5,-1.,false)
	else:
		for i in 5:
			var a := i*2.761
			var r := radius*(.604+.192*cos(i*3.13))
			var center := f*Vector3(radius*.92*cos(a),.101*i,radius*.92*sin(a))
			ring(center,U,r,.022,LINEN,"lamp",20,5)
			ring(center+U*.027,U,r,.015,BRASS,"steel",16,4)
			for s: int in [-1,1]:
				rod(center+R*r*s,mount,.005,BASE,"steel",5,-1.,false)

func booth(f: Transform3D,w: float,cover: Color) -> void:
	for s: int in [-1,1]:
		for u: int in [-1,1]:
			var p := f*Vector3((w*.5-.124)*s,.0,.278*u)
			rod(p,p+U*.139,.023,BRASS,"steel",6)
	part(f,U*.123,w,.266,.717,cover.darkened(.096),INNER)
	part(f,Vector3(0.,.383,.053),w-.025,.115,.604,cover,INNER)
	var back := pos(f,0.,.35,-.273).rotated_local(R,-.094)
	part(back,Vector3.ZERO,w,.708,.178,cover.darkened(.093),INNER)
	var n := maxi(2,roundi(w/.348))
	for j in n:
		var x := (j+.5-n*.5)*w/n
		part(back,Vector3(x,.064,.089),w/n-.006,.643,.056,cover,INNER)
	rod(back*Vector3(-w*.5,.69,.072),back*Vector3(w*.5,.69,.072),.049,cover,INNER,8)

func tabletop(f: Transform3D) -> void:
	part(f,U*.737,.932,.058,1.336,Color("c0885d"),INNER)
	part(f,U*.671,.911,.066,1.228,GRILLE,"enamel")
	for s: int in [-1,1]:
		for k: int in [-1,1]:
			part(f,Vector3(.346*s,0.,.557*k),.034,.678,.034,GRILLE,"enamel")
			var p := f*Vector3(s*.272,.801,k*.318)
			rod(p,p+U*.021,.088,LINEN,INNER,10,.126)
			rod(p+f.basis.z*.213,p+f.basis.z*.213+U*.128,.031,Color(.736,.637,.364,.4),INNER,7,.046)
			part(f,Vector3(s*.305,.807,k*.469),.173,.019,.082,LINEN,INNER)
	# Dry stalks on the centre of each table can be seen through both floors.
	rod(f.origin+U*.791,f.origin+U*.994,.078,Color(.121,.189,.161,.44),INNER,8,.074)
	for i in 6:
		var top := f*Vector3(.078*sin(i*3.84),1.241+.064*cos(i*4.74),.079*cos(i*2.412))
		var low := (f.origin+U*.978).lerp(top,.644)
		rod(f.origin+U*.967,low,.004,ZINC,"wood",4,-1.,false)
		rod(low,top,.013,Color("ddb483"),INNER,5,.004,false)

func table_for_four(f: Transform3D,green: bool) -> void:
	tabletop(f)
	for s: int in [-1,1]:
		var sofa := pos(f,.872*s,.0,.0,-PI*.5*s)
		booth(sofa,1.501,MOSS if green else SAND)

func opal(p: Vector3,r: float,h: float) -> void:
	var profile := PackedVector2Array()
	for i in 7:
		var a := lerpf(-1.482,1.482,i/6.)
		profile.append(Vector2(r*cos(a),h*sin(a)))
	lathe(Transform3D(Basis.IDENTITY,p),profile,AMBER,"lamp",8)

func bar_service(f: Transform3D) -> void:
	# Dark ribbed counter, suspended amber pendants and the bottle shelves.
	part(f,Vector3(0.,.0,.0),5.24,2.788,.403,GRILLE,"enamel")
	for row in 3:
		var y := 1.16+.487*row
		part(f,Vector3(.0,y,.226),5.148,.051,.326,CHESTNUT,"wood")
		part(f,Vector3(0.,y+.067,.209),5.037,.033,.018,AMBER,"led")
		for i in 15:
			var p := f*Vector3((i-7)*.317+dice.randf_range(-.083,.062),y+.049,.308)
			var h := dice.randf_range(.218,.278)
			var c := [Color("363e28"),Color("644023"),Color("452324"),Color("284739")]
			rod(p,p+U*h,.061,c[(row+i)%4],INNER,7,.046)
			rod(p+U*h,p+U*(h+.108),.026,c[(row+i)%4],INNER,6)
			rod(p+U*.064,p+U*.158,.062,LINEN,INNER,7,.057,false)
	for i in 5:
		part(f,Vector3((i-2)*1.267,.2,.29),.076,2.533,.189,SEAM,"enamel")
	part(f,Vector3(.0,.0,1.324),4.998,1.087,.662,DARK,"steel")
	part(f,Vector3(.0,1.057,1.34),5.197,.094,.839,Color(.247,.207,.19,.41),INNER)
	for i in 42:
		part(f,Vector3((i-20.5)*.117,.076,1.671),.068,.982,.054,GRILLE,"enamel")
	for i in 5:
		var x := .997*(i-2)
		if i%2==1:part(f,Vector3(x,.054,1.702),.028,1.007,.019,AMBER,"led")
		var p := f*Vector3(x,2.052,1.324)
		rod(p,p+U*.789,.011,SEAM,"steel",6)
		rod(p,p+U*.123,.065,BRASS,"enamel",9,.164)
		opal(p-U*.062,.078,.132)
		var seat := p+f.basis.z*.753-U*2.05
		rod(seat,seat+U*.771,.047,GRILLE,"steel",6)
		rod(seat+U*.711,seat+U*.84,.187,BASE,"enamel",9)
		ring(seat+U*.263,U,.196,.014,ZINC_DARK,"steel",12,5)

func gallery_stair() -> void:
	# The stair, visible straight through the entry, turns right into a cutout.
	var rails: Array=[PackedVector3Array(),PackedVector3Array()]
	var axis := F*Vector3(2.475,0.,-7.82)
	for i in 20:
		var angle := (i+.5)*.076
		var b := F.basis*Basis(U,-angle)
		var f := Transform3D(b,axis-b.x*2.654+U*(i+1)*.1696)
		part(f,Vector3(.0,-.179,.0),1.42,.177,.253,SLATE,"steel")
		part(f,Vector3(.0,-.023,.113),1.426,.029,.035,BRASS,"steel")
		for k in 2:
			var p := f*Vector3((k-.5)*1.38,.0,.097)
			if not i%2:rod(p-U*.139,p+U*.968,.028,GRILLE,"steel",6)
			rails[k].append(p)
	for path: PackedVector3Array in rails:
		for h: float in [-.138,.451,.955]:
			var points := PackedVector3Array()
			for p: Vector3 in path:points.append(p+U*h)
			pipe(points,.047 if h<.0 else .024,GRILLE,"steel",7)

func dining_rooms() -> void:
	# Pairs of long sofas sit parallel with the door sight line.
	for s: int in [-1,1]:
		for storey in 2:
			var y := .02 if storey==0 else 3.397
			for i in 3:
				var z := -3.133-i*3.521
				var x := 4.216*s
				var table := pos(F,x,y,z)
				table_for_four(table,(i+storey+(1 if s==1 else 0))%3!=0)
				var high := 2.151 if storey==0 else 1.871
				orbit(pos(table,.0,high,.0),.694 if storey==0 else .732,.437,storey==0)
				var strip := pos(table,s*1.592,.965,.0)
				part(strip,Vector3.ZERO,.053,.934,.062,BRASS,"steel")
				part(strip,Vector3(-s*.041,.031,.0),.019,.872,.049,AMBER,"led")
			if storey==1:
				table_for_four(pos(F,1.618*s,y,-3.324),s==1)
		# Silver ventilation runs above the central aisle under the mezzanine.
		var a := F*Vector3(s*2.661,2.651,-1.903)
		rod(a,a-F.basis.z*12.018,.163,EDGE,"steel",12)
		for i in 9:
			ring(a-F.basis.z*(i*1.417+.284),F.basis.z,.163,.012,ZINC,"steel",12,5)
		for i in 7:
			var p := F*Vector3(1.477*s,2.536,-2.974-1.621*i)
			rod(p,p+U*.34,.009,GRILLE,"steel",6)

			rod(p+U*.037,p+U*.119,.074,BASE,"enamel",8,.043)
			opal(p,.051,.051)
	# A cluster of flat rings over the tall centre window.
	orbit(pos(F,.0,5.627,-3.356),1.862,.527,false)
	orbit(pos(F,.0,5.593,-7.12),1.902,.514,false)
	bar_service(pos(F,-2.656,.0,-13.698))
	gallery_stair()
	# Broad coloured patches echo the wall hanging visible beyond the left bay.
	var art := pos(F,-5.72,.943,-3.634,-PI*.5)
	part(art,Vector3.ZERO,1.725,1.49,.051,SEAM,"wood")
	for i in 13:
		var c: Color=[Color("406354"),Color("b97832"),Color("306360"),Color("86412e"),Color("d79d49")][i%5]
		var p := pos(art,.58*sin(i*2.816),.62+.471*cos(i*.927),-.041-.003*i)
		p=p.rotated_local(B,cos(i*4.71)*.54)
		part(p,-U*.16,.47,.481,.006,c,INNER)
