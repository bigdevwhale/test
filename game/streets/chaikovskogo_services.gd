extends "res://game/streets/chaikovskogo_shops.gd"
## Walkable retail frontages and workshops at the south-west end of the
## city. Door heights are relative to the measured sill, in metres.

const SOUTH := {
	# colour of the walls, plinth, surface, visible height below the roof
	"k2":["e0ae3b","73584c","metal",4.17],
	"k25b":["dfdbcc","bd9782","plaster",4.858],
	"k30a":["d9cdb5","746d63","brickw",4.02],
	"h21g":["dddcd5","898887","cassette",11.96],
	"h32":["a6aeab","56665f","metal",10.55],
	"h32n":["a8aca5","786a59","metal",5.33],
	"h32e":["e3e1d7","8b8276","brickw",4.95],
	"h35a":["b9b8b2","847976","metal",7.44],
	"h36":["d6b990","816953","brickw",6.91],
	"h36n":["cbcbc1","79685b","metal",5.58],
	"h43":["ece5d2","78837d","plaster",9.364],
	"h45":["d4b981","86675d","metal",13.271],
	"h45s":["dec590","8c7165","metal",6.72],
}
const SHIFA_ROOF := Color("843431")
const TEAL_ROOF := Color("4c909a")
const ECRU := Color("ded1ba")
const MULBERRY := Color("8c3053")

func _commercial_entry(f: Transform3D,width: float,depth: float,n: int,ramp: int,
		door_w: float,steel: Color,glazing_h: float) -> void:
	var rise := .157*n
	flight(f,width,depth,n,.157,TAUPE,n>1 and ramp==0)
	if ramp!=0:side_ramp(f,ramp,ramp*width*.5,6.,depth,rise,TAUPE)
	doors(pos(f,0,rise,.073),door_w,glazing_h,2,steel,.26,glazing_h-.33)
	entry_light(f,.0,rise+glazing_h+.023,.415)

func _oblique(f: Transform3D,p: Vector2,q: Vector2,h: float,z: float,tint: Color,mat := "enamel") -> void:
	var d := q-p
	var n := Vector2(-d.y,d.x).normalized()*h*.5
	var a := p-n
	var b := q-n
	var c := q+n
	var e := p+n
	t.quad(mat,f*Vector3(a.x,a.y,z),f*Vector3(b.x,b.y,z),f*Vector3(c.x,c.y,z),
			f*Vector3(e.x,e.y,z),tint,Rect2(0,0,d.length(),h))

func _strip_lights(f: Transform3D,left: float,right: float,y: float,h: float,count: int,
		trim: Color,divisions := 3) -> void:
	var pitch := (right-left)/count
	for j in count:
		var u := left+pitch*(.5+j)
		window(pos(f,u,y,.053),minf(pitch-.264,3.951),h,divisions,h*.74,trim,.08)
		part(f,Vector3(u,y-.065,.097),minf(pitch-.063,4.15),.082,.216,PEWTER,"steel")

func _facia(f: Transform3D,w: float,base: float,h: float,out: float,tint: Color) -> void:
	# Splayed folded sheet with a dark return and metal drip edge.
	var m := w*.5
	var a := f*Vector3(-m,base,out)
	var b := f*Vector3(m,base,out)
	var c := f*Vector3(m,base+h,-.121)
	var d := f*Vector3(-m,base+h,-.121)
	t.quad("metal",a,b,c,d,tint,Rect2(0,0,w,hypot2(h,out)))
	t.quad("steel",b,a,f*Vector3(-m,base,-.12),f*Vector3(m,base,-.12),tint.darkened(.367),Rect2(0,0,w,out))
	part(f,Vector3(0,base-.116,out-.016),w+.069,.132,.11,tint.darkened(.097),"enamel")
	part(f,Vector3(0,base+.009,out+.035),w+.103,.036,.094,PEWTER,"steel")
	rod(c,d,.087,tint,"steel",7,-1,false)
	for s: float in [-1.,1.]:
		var p := f*Vector3(s*m,base,out)
		var q := f*Vector3(s*m,base,-.133)
		var r := f*Vector3(s*m,base+h,-.122)
		if s<0.:t.quad("metal",q,p,r,r,tint,Rect2(0,0,out,h))
		else:t.quad("metal",p,q,r,r,tint,Rect2(0,0,out,h))

func _rollup(f: Transform3D,w: float,h: float,c: Color) -> void:
	part(f,Vector3(0,-.452,.064),w+.198,h+.568,.15,SMOKE,"steel")
	part(f,Vector3(0,.01,.141),w,h,.078,c,"metal")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*w*.5,-.05,.184),.119,h+.175,.167,PEWTER,"steel")
	part(f,Vector3(0,h,.195),w+.24,.26,.411,GRAPHITE,"metal")
	for j in 6:
		part(f,Vector3(0,h*(j+1)/7.,.187),w,.023,.021,c.darkened(.24),"steel")

func _equator(f: Transform3D,w: float) -> void:
	for s: float in [-1.,1.]:
		var x := 2.08*s
		var porch := pos(f,x,0,0)
		var paint := BLUE if s<0 else MILK
		for j: float in [-1.,1.]:
			var v := Vector3(j*1.654,-.816,2.77)
			part(porch,v,.211,4.79,.215,INDIGO,"enamel")
			part(porch,v+U*.666,.319,.375,.327,GRANITE,"stone")
			t.rail(Town.v2(porch*(v-R*.103)),Town.v2(porch*(v+R*.103)))
		roof(pos(porch,0,0,1.51).rotated_local(U,PI*.5),2.88,3.78,3.737,1.877 if s<0. else 1.463,
				paint,false,paint,.225)
		part(porch,Vector3(0,3.529,1.592),3.93,.208,3.08,paint,"enamel")
		if s<0.:
			part(porch,Vector3(0,-.124,1.376),3.11,.135,2.701,SMOKE,"stone")
			for side: float in [-1.,1.]:
				var u := side*1.463
				part(porch,Vector3(u,-.327,1.346),.273,.938,2.79,Color("c49f8e"),"stone")
				t.rail(Town.v2(porch*Vector3(u,0,.03)),Town.v2(porch*Vector3(u,0,2.73)))
			_nameboard(porch,0,3.566,3.196,4.08,.643,"ЭКВАТОР",INDIGO,CARMINE)
			part(porch,Vector3(0,1.366,.089),2.16,.896,.093,INDIGO,"enamel")
			for j in 3:
				part(porch,Vector3(0,1.53+.233*j,.154),1.26+.26*(j%2),.051,.019,MUSTARD)
		else:
			_nameboard(porch,0,3.249,3.121,2.01,.426,"ЭКВАТОР",IVORY,INDIGO)
	for y in [1.01,2.08]:
		part(f,Vector3(-w*.5+.316,y,.068),.081,.872,.083,MILK,"steel")

func _salam(f: Transform3D,w: float,edge: int) -> void:
	if edge==0:
		for u: float in [-5.62,-2.36,4.61]:
			part(f,Vector3(u,.763,.076),2.111,1.713,.093,Color("eee8dd"),"enamel")
			for z in 8:part(f,Vector3(u,.924+.189*z,.134),2.067,.022,.035,Color("c3b9a7"),"steel")
		_nameboard(f,4.621,2.797,.092,2.884,.639,"САЛЯМ",CARMINE,MUSTARD)
		# Thin arched canopy over the concrete landing.
		for j in 10:
			var a := -1.087+j*.2174
			var b := a+.2174
			var p := Vector3(.55+1.768*sin(a),1.68+1.765*cos(a),.141)
			var q := Vector3(.55+1.768*sin(b),1.68+1.765*cos(b),.141)
			var end := B*1.59
			t.quad("metal",f*p,f*(p+end),f*(q+end),f*q,CARMINE,Rect2(0,0,.39,1.59))
			t.quad("metal",f*q,f*(q+end),f*(p+end),f*p,BURGUNDY,Rect2(0,0,.39,1.59))
			rod(f*(p+end),f*(q+end),.07,Color("9d352e"),"enamel",6,-1,false)
	elif edge==1:
		_nameboard(f,-.17,2.646,.08,2.62,.625,"САЛЯМ",CARMINE,MUSTARD)
		part(f,Vector3(-.69,.258,.065),2.043,2.102,.089,MILK,"metal")
		part(f,Vector3(-.69,1.96,.14),.971,.143,.093,GRAPHITE,"enamel")

func _tatarsky(f: Transform3D,w: float,edge: int) -> void:
	if edge==1:
		_shop_wall(f,-w*.5+.91,-.803,.792,2.71,Color("b1a181"),PEWTER,1.57,1.43)
		_nameboard(f,.41,3.129,.151,5.418,.641,"ТАТАРСТАН",Color("294761"),IVORY)
		awning(pos(f,.9,0,.04),3.361,1.87,2.884,BURGUNDY)
	elif edge==0:
		_strip_lights(f,-w*.33,w*.36,1.039,1.301,3,MILK)

func _lattice(f: Transform3D) -> void:
	# Three vertical, branching sections in front of the red backing.
	# Each side of the tree is a separate solid return.
	var steel := Color("342e2b")
	for j in 3:
		var u := -7.91+j*2.39
		var b := pos(f,u,4.412,.448)
		part(b,Vector3(0,0,0),.132,6.848,.123,steel,"steel")
		for side: int in [-1,1]:
			for y: float in [0.,2.21,4.31]:
				var p := b*Vector3(0,y+.016,0)
				for v: Vector2 in [Vector2(.463,.939),Vector2(.72,1.204),Vector2(1.195,1.296)]:
					var q := b*Vector3(v.x*side,y+v.y,0)
					rod(p,q,.064,steel,"steel",7,-1,false)
					p = q
				var a := b*Vector3(.456*side,y+.936,0)
				rod(a,b*Vector3(.564*side,y+1.559,0),.037,steel,"steel",6,-1,false)
				rod(a,b*Vector3(.772*side,y+.761,0),.034,steel,"steel",6,-1,false)
	for u: float in [-9.541,-1.643]:
		part(f,Vector3(u,12.068,.593),1.289,.112,.184,Color("e8dbbd"),"lamp")
	for y: float in [4.51,6.732,8.934,11.186]:
		part(f,Vector3(-5.52,y,.437),7.186,.066,.101,steel,"steel")

func _market(f: Transform3D,w: float,upper: float) -> void:
	var red := Color("ab2630")
	var plum := Color("882d50")
	var pink := Color("ac2d7a")
	var neutral := Color("353436")
	_ribbon(f,-w*.5,w*.5,4.35,4.736,red,.091)
	for row: Array in [[-15.91,-9.123],[-1.88,w*.5]]:
		_ribbon(f,row[0],row[1],4.288,.114,IVORY,.106,"enamel")
	for u: float in [-9.696,-1.337]:
		_ribbon(f,u-.547,u+.547,-.265,12.338,neutral,.498)
	_ribbon(f,-10.25,-.79,11.092,1.129,neutral,.509)
	_ribbon(f,6.391,6.566,4.288,4.831,IVORY,.123)
	_lattice(f)
	# Square advertising panel above the high strip window. The content
	# of the poster changes, represented here by its painted rosettes.
	var poster := pos(f,3.126,10.019,.191)
	part(poster,Vector3(0,-1.546,0),7.321,3.13,.14,IVORY,"steel")
	part(poster,Vector3(0,-1.479,.089),7.21,2.994,.081,Color("c98153"),"enamel")
	var signs := pos(poster,0.,0.,.116)
	for side: int in [-1,1]:
		for y: float in [-.637,.614]:
			var p := signs*Vector3(2.39*side,y,.029)
			rod(p,p+signs.basis.z*.032,.527,IVORY,"paint",15)
			for j in 3:
				var u := 2.384*side
				part(signs,Vector3(u,y+(j-1)*.142,.092),.683 if j!=2 else .429,.063,.029,
						Color("ad674d"),"paint")
	_flower(signs,0.,0.,1.397,IVORY)
	_flower(pos(signs,0.,0.,.062),.033,.207,.885,Color("95293a"))
	for i in 4:
		var left := pos(f,-12.953,10.431-2.018*i,.223)
		var c: Color = [MUSTARD,Color("882d28"),red,plum][i]
		var word: String = ["","БРИСТОЛЬ","МАГНИТ","МАГНИТ КОСМЕТИК"][i]
		var ink := Color("75291c") if i==0 else IVORY
		part(left,Vector3(0,-.071,.008),4.932,1.671,.23,neutral,"steel")
		part(left,Vector3(0,.0,.162),4.836,1.537,.182,c,"enamel")
		if i==0:
			_flower(pos(left,0.,0.,.163),0.,1.029,.471,LEAF)
			for u: int in [-1,1]:
				_oblique(left,Vector2(0,.335),Vector2(u*2.184,.991),.201,.275,ink)
		else:
			letters(word,pos(left,0,.774,.267),4.323,.619 if i==3 else .837,ink,.03)
	window(pos(f,1.531,2.184,.062),2.536,.866,3,0.,IVORY)
	window(pos(f,2.264,6.573,.196),4.977,1.147,5,0.,IVORY)
	_ribbon(f,-9.174,-1.847,3.126,1.111,red,1.548)
	part(f,Vector3(-5.51,3.081,.797),7.431,.093,1.64,neutral,"steel")
	_shop_wall(pos(f,0,0,.033),-9.136,-1.91,.198,3.062,SLATE,IVORY,1.356,2.19)
	letters("МАГНИТ КОСМЕТИК",pos(f,11.842,10.176,.252),6.021,.739,pink,.164)
	_nameboard(f,13.079,upper+3.031,1.387,5.483,.883,"АПТЕКА АПРЕЛЬ",Color("3c4173"),IVORY)
	part(f,Vector3(13.08,upper+2.882,.797),5.555,.334,1.498,GRAPHITE,"steel")
	part(f,Vector3(15.992,upper+3.346,1.58),.867,.238,.14,Color("46af80"),"enamel")
	part(f,Vector3(15.992,upper+3.03,1.58),.243,.863,.14,Color("46af80"),"enamel")
	_shop_wall(pos(f,0,0,.129),11.216,14.952,upper,upper+2.883,SLATE,IVORY,1.051,2.197)
	# The upper entrance is reached from the right, with its own landing
	# above the lower walk. The risers face along the frontage.
	var deck := pos(f,10.983,0,1.851)
	var span := 8.892
	var depth := 3.716
	part(deck,Vector3(0,-1.371,0),span,upper+1.358,depth,Color("8b8985"),"stone")
	part(deck,Vector3(0,upper-.133,0),span+.068,.167,depth+.093,CONCRETE,"stone")
	t.add_deck(deck,span,depth+.071,f.origin.y+upper+.038)
	for j in 9:
		part(deck,Vector3(j-4.193,-.094,1.871),.036,upper,.032,PEWTER,"steel")
	for j in 3:
		part(deck,Vector3(.0,(j+1)*upper*.25,1.881),span,.036,.034,PEWTER,"steel")
	var a := f*Vector3(6.649,upper,3.517)
	var b := f*Vector3(15.496,upper,3.517)
	var c := f*Vector3(6.649,upper,.06)
	var d := f*Vector3(15.496,upper,.338)
	for j in 8:
		var p := a.lerp(b,j/7.)
		rod(p,p+U,.041,SILVER,"steel",7,-1,false)
	for p in [c,d,a.lerp(c,.5)]:
		rod(p,p+U,.041,SILVER,"steel",7,-1,false)
	for h: float in [.21,.683,.989]:
		rod(a+h*U,b+h*U,.029,PEWTER,"steel",7,-1,false)
		rod(a+h*U,c+h*U,.029,PEWTER,"steel",7,-1,false)
		rod(d+h*U,d+h*U+.246*f.basis.x,.029,PEWTER,"steel",7,-1,false)
	t.rail(Town.v2(a),Town.v2(b))
	t.rail(Town.v2(a),Town.v2(c))
	t.rail(Town.v2(d),Town.v2(d+f.basis.x*.246))
	# Long low masonry flower box separating the two entrances.
	var bed := ground_frame(f,3.783,4.198)
	part(bed,Vector3(0,-.619,0),4.353,.979,1.212,IVORY,"plaster")
	part(bed,Vector3(0,.353,0),4.424,.112,1.273,MILK,"stone")
	part(bed,Vector3(0,.414,0),4.174,.061,.989,Color("62513f"),"stone")
	rect(bed,4.38,1.214)
	for j in 7:
		var p := pos(bed,(j-3)*.569,.388,wear.randf_range(-.189,.17))
		foliage.append(p.rotated_local(U,wear.randf()*TAU).scaled_local(Vector3(.787,.461,.64)))

func _mural_leaf(f: Transform3D,p: Vector2,axis: Vector2,width: float,z: float,c: Color) -> void:
	var v := Vector2(-axis.y,axis.x).normalized()*width*.5
	var mid := p+axis*.463
	var tip := p+axis
	t.quad("paint",f*Vector3(p.x,p.y,z),f*Vector3(mid.x-v.x,mid.y-v.y,z),
			f*Vector3(tip.x,tip.y,z),f*Vector3(mid.x+v.x,mid.y+v.y,z),c,Rect2(0,0,width,axis.length()))

func _flower(f: Transform3D,u: float,y: float,r: float,c: Color) -> void:
	var m := Vector2(u,y)
	for i in 7:
		var axis := Vector2.from_angle(i*TAU/7.+u)*r
		_mural_leaf(f,m,axis,r*.523,.126+.003*i,c)
		_mural_leaf(f,m,axis*.457,r*.309,.167,MUSTARD)

func _garden_hall(f: Transform3D,w: float) -> void:
	# The mural stops at the recessed vestibule. Its light diagonal
	# streaks, stems and florets lie directly on the masonry.
	var bg := Color("518465")
	var dark := Color("306748")
	var pale := Color("a3b87c")
	var left := -w*.5
	var pitch := 8.202
	plane(f,left,15.427,1.121,6.182,bg,"plaster",.018)
	for j in 5:
		var u := left+j*pitch
		var m := pos(f,u,0,0)
		_oblique(m,Vector2(.27,1.572),Vector2(7.91,5.808),1.182,.041,CREAM,"paint")
		_oblique(m,Vector2(.19,1.412),Vector2(8.017,5.682),.145,.052,pale,"paint")
		_oblique(m,Vector2(.027,1.262),Vector2(7.607,5.339),.061,.054,IVORY,"paint")
		for side: int in [-1,1]:
			var v := 3.235*side+4.04
			var h := 3.683-side*2.15
			var p := Vector2(v,h)
			var q := p+Vector2(-2.569,2.788)*side
			_oblique(m,p,q,.086,.061,dark,"paint")
			for i in 4:
				var origin := p.lerp(q,i/4.)
				var end_ := Vector2(.171,1.002) if i%2==0 else Vector2(-1.266,.193)
				_mural_leaf(m,origin,end_*side,.713,.079,pale if (i+j)%3 else LEAF)
			if side<0 and j in [0,1,4]:continue
			for i in 3:
				var origin := p.lerp(q,(i+.692)/4.)
				var end_ := Vector2(.61,-.927) if i%2==0 else Vector2(1.047,-.125)
				_mural_leaf(m,origin,end_*side,.491,.092,Color("a7bb72") if i!=1 else IVORY)
			var flower_colour: Color = [MUSTARD,Color("d09435"),CHALK,VERMILION,OCEAN][j]
			_flower(m,q.x,q.y,1.076 if j!=2 else 1.139,flower_colour)
	_ribbon(f,left,w*.5,-.436,1.661,PEWTER,.121,"stone")
	_ribbon(f,left,w*.5,1.119,.16,CONCRETE,.184,"stone")
	for u: float in [14.073,22.341]:
		_oblique(f,Vector2(u,1.629),Vector2(u+4.93,5.723),.873,.042,Color("7d9d65"),"paint")
	_shop_wall(pos(f,0,0,.026),15.333,20.511,.312,3.396,SLATE,GRAPHITE,1.124,2.471)
	awning(pos(f,17.92,0,.044),5.584,1.859,3.682,TEAL_ROOF)
	for u: float in [-22.735,-6.168,7.17]:
		downpipe(f,u,6.334)
	_facia(f,w+.324,5.832,3.69,1.361,TEAL_ROOF)

func _dormer(f: Transform3D,w: float,y: float,h: float) -> void:
	var a := f*Vector3(-w*.5,y,.973)
	var b := f*Vector3(w*.5,y,.973)
	var tip := f*Vector3(0,y+h,.973)
	var back := f*Vector3(0,y+h,-2.962)
	t.quad("metal",a,b,tip,tip,MILK,Rect2(0,0,w,h))
	t.quad("metal",tip,b,back,back,SHIFA_ROOF,Rect2(0,0,w*.5,h))
	t.quad("metal",a,tip,back,back,SHIFA_ROOF,Rect2(0,0,w*.5,h))
	for end_ in [a,b]:
		rod(tip,end_,.121,SHIFA_ROOF,"metal",7,-1,false)
		rod(tip,end_+U*.088,.071,MILK,"steel",7,-1,false)

func _shifa_windows(f: Transform3D,n: int,pitch: float,y: float = 4.133) -> void:
	var span := minf(2.893,pitch*.637)
	for i in n:
		var u := (i-(n-1)*.5)*pitch
		part(f,Vector3(u,y-.318,.051),span+.199,5.949,.167,Color("554441"),"metal")
		for h: float in [y,y+2.88]:
			for side: int in [-1,1]:
				window(pos(f,u+side*span*.26,h,.172),span*.429,1.917,2,1.261,IVORY,.02)

func _shifa_annex(f: Transform3D,w: float,entry_x: float) -> void:
	for j in 5:
		var u := (j-2.013)*w*.193
		if absf(u-entry_x)<2.57:continue
		_shop_wall(pos(f,0,0,.052),u-1.487,u+1.487,.613,3.945,SMOKE,COCOA,1.071,2.512)
	_facia(f,w+.477,3.886,2.911,.859,SHIFA_ROOF)
	_dormer(f,4.422,3.776,3.077)

func _shifa(f: Transform3D,top: float) -> void:
	# The tall centre, recessed service room, and retail wing are
	# distinct volumes. Their outside walls follow all eight map edges.
	var tint := Color("d2b77f")
	var main := pos(f,-10.51,0,0)
	for row: Array in [[-10.51,0.,51.303,29.011,top],[-40.558,-4.126,8.851,20.741,5.871],
			[20.184,0.,10.072,29.001,6.782],[35.093,10.784,19.812,7.439,6.788]]:
		var center := Vector3(row[0],.573,row[1])
		part(f,center,row[2],row[4]-.558,row[3],tint,"metal")
		part(f,center-U*3.48,row[2]+.123,3.493,row[3]+.123,Color("8a8481"),"stone")
		if row[4]!=top:
			roof(pos(f,row[0],0,row[1]),row[2],row[3],row[4],1.091,SHIFA_ROOF,true,tint,.336)
	roof(main,51.271,29.024,top,2.811,SHIFA_ROOF,true,tint,.361)
	var e := pos(f,0,0,14.528)
	var front := pos(e,-10.514,0,0)
	var end_ := pos(f,-36.185,0,.0,-PI*.5)
	var back := pos(main,0,0,-14.53,PI)
	_shifa_windows(pos(front,1.209,0,0),9,4.861)
	_shifa_windows(pos(end_,9.689,0,0),2,3.644)
	for v in [4.131,7.041]:
		_strip_lights(back,-22.61,23.48,v,1.613,9,MILK)
	_facia(front,51.815,9.636,3.751,1.107,SHIFA_ROOF)
	_facia(end_,29.481,9.636,3.286,1.08,SHIFA_ROOF)
	_dormer(front,5.217,9.573,4.413)
	letters("SHIFA",pos(front,.075,10.496,1.125),9.089,1.463,Color("512c27"),.08)
	letters("SHIFA",pos(front,0,10.551,1.217),8.941,1.311,Color("efb561"),.137)
	letters("МЕБЕЛЬ МОЛЛ",pos(front,13.553,11.027,.952),8.703,.627,IVORY,.091)
	_nameboard(front,1.245,6.232,.451,41.026,.912,"ПРОДАЖА   АРЕНДА ТОРГОВЫХ И ОФИСНЫХ ПОМЕЩЕНИЙ",
			Color("67443a"),MUSTARD)
	_nameboard(end_,10.68,6.432,.087,6.588,1.236,"SHIFA",IVORY,COCOA)
	letters("МЕБЕЛЬ МОЛЛ",pos(end_,10.36,5.121,.171),6.53,.653,CARMINE,.072)
	for j in 8:
		var u := -31.915+j*5.947
		if minf(absf(u+19.05),absf(u-6.61))<2.667:continue
		_shop_wall(pos(e,0,0,.062),u-1.747,u+1.747,.736,3.155,SLATE,COCOA,1.162,1.756)
	_nameboard(e,-27.638,2.873,.383,16.894,1.997,"МЕБЕЛЬ",MUSTARD,COCOA)
	_nameboard(e,-7.961,2.873,.387,22.296,1.997,"СВЕТОФОР",Color("e0b435"),Color("843632"))
	for i in 3:
		var p := e*Vector3(-18.025+1.024*i,3.832,.515)
		var tint_: Color = [CARMINE,MUSTARD,LEAF][i]
		rod(p,p+e.basis.z*.021,.543,SLATE,"steel",14)
		rod(p,p+e.basis.z*.043,.398,tint_,"paint",14)
	_ribbon(e,3.575,14.772,2.879,2.014,Color("c5c6bf"),.422,"enamel")
	_shifa_annex(pos(e,30.069,0,0),29.811,-3.589)
	_facia(pos(f,-40.563,0.,6.267),9.083,3.764,2.134,.677,SHIFA_ROOF)
	_rollup(pos(f,-40.012,0.,6.274),4.487,3.624,COPING)

func _workshop(e: Transform3D,key: String,edge: int,w: float,top: float) -> void:
	var m := w*.5
	match key:
		"h32":
			if edge==2:
				_rollup(pos(e,0.,0.,.041),5.9,4.082,PEWTER)
				_ribbon(e,-m,m,4.217,1.091,Color("596b66"),.211,"metal")
				_strip_lights(e,-7.286,7.286,6.574,1.135,4,PEWTER)
		"h32n":
			if edge==0:_rollup(pos(e,.34,0,.026),4.271,4.14,COPING)
			elif edge in [1,3]:
				for j in 9:
					grating(e,(j-4)*5.621,3.64,1.019,.569)
		"h32e":
			if edge==0:
				_strip_lights(e,-14.296,-9.538,1.218,1.477,2,MILK)
				_strip_lights(e,-4.657,8.69,1.218,1.477,5,MILK)
				awning(pos(e,-7.2,0,0),3.812,1.856,2.897,SHIFA_ROOF)
				_rollup(pos(e,12.531,0,.019),4.474,3.68,COPING)
				_facia(e,w+.531,3.881,1.115,.48,CARMINE)
		"h35a":
			if edge==0:
				_ribbon(e,-m,-m+6.85,-.162,top+.141,GRAPHITE,.116,"metal")
				_ribbon(e,-m+6.85,m,5.662,top-5.67,GRAPHITE,.116,"metal")
				_ribbon(e,m-1.42,m,-.148,5.928,GRAPHITE,.129,"metal")
				_strip_lights(pos(e,0,0,.124),-m+.127,m-.28,3.99,.972,14,SILVER,4)
				_ribbon(e,-m+7.128,m-2.418,5.069,1.675,MUSTARD,.271,"metal")
				letters("LADA ДЕТАЛЬ",pos(e,11.744,5.893,.32),9.339,.846,GRAPHITE,.056)
				_shop_wall(pos(e,0,0,.046),9.222,13.636,.353,2.962,SLATE,GRAPHITE,1.142,2.176)
				awning(pos(e,11.44,0,0),4.887,1.833,3.026,GRAPHITE)
			elif edge==2:
				for x: int in [-18,-11,11,18]:_rollup(pos(e,x,0,.025),4.737,4.765,COPING)
			else:
				_ribbon(e,-m,m,5.668,top-5.659,GRAPHITE,.136,"metal")
		"h36":
			if edge in [0,2]:
				_strip_lights(e,-m+1.23,m-1.232,3.922,1.565,7,IVORY)
				if edge==0:
					_strip_lights(e,-m+1.23,4.376,1.103,1.561,5,IVORY)
					window(pos(e,10.393,1.131,.05),1.433,1.539,2,.979,IVORY)
					awning(pos(e,6.42,0,.034),3.53,1.743,2.966,INDIGO)
				else:_strip_lights(e,-m+1.23,m-1.232,1.114,1.512,7,IVORY)
			else:
				_strip_lights(e,-2.36,2.79,4.143,1.284,2,IVORY)
		"h36n":
			if edge==0:
				for x: int in [-15,-5,5,15]:_rollup(pos(e,x,0,.031),4.372,4.086,PEWTER)

func _depot(f: Transform3D,w: float,d: float,top: float) -> void:
	# Two noticeably different eaves in front of one another in this view.
	var apron := pos(f,0.,0.,d*.5)
	var tint := Color("628578")
	var wing := pos(f,0.,0.,d*.5-3.418)
	part(wing,Vector3(0,-2.131,0),w+.021,2.937,6.821,Color("48665b"),"metal")
	part(wing,Vector3(0,.808,0),w-.012,3.378,6.834,MILK,"metal")
	roof(wing,w,6.833,4.168,.631,tint,false,MILK,.317)
	for u: float in [-6.959,-2.149,1.623]:
		window(pos(apron,u,1.28,.071),2.662,1.334,3,1.083,PEWTER)
	_facia(apron,w+.598,3.823,.485,.603,tint)
	part(f,Vector3(0.,3.947,-3.419),w-.018,top-3.921,d-6.836,Color("a7a9a2"),"metal")
	roof(pos(f,0.,0.,-3.418).rotated_local(U,PI*.5),d-6.836,w,top,2.081,Color("58686c"),
			false,Color("b1b2aa"),.398)
	for side: int in [-1,1]:
		var e := pos(f,-side*w*.5,0,-3.419,-side*PI*.5)
		for j in 6:
			part(e,Vector3((j-2.5)*6.483,2.47,.128),.29,top-2.581,.173,PEWTER,"metal")

func _south_cap(key: String,f: Transform3D,w: float,d: float,top: float,c: Color,
		foot: PackedVector2Array) -> void:
	match key:
		"k2","h32n","h45s":
			roof(f.rotated_local(U,PI*.5),d,w,top,.861 if key!="h45s" else 1.819,c,false,ECRU,.341)
		"k25b":
			# Steep crimson skirt under a low roof, atmos_s1154_3.
			for side in 4:
				var g := frame_at(f,w,d,side)
				var l := (w if side<2 else d)*.5
				var y := top-1.46
				t.quad("metal",g*Vector3(-l-.42,y,.42),g*Vector3(l+.42,y,.42),g*Vector3(l+.06,y+1.5,.06),g*Vector3(-l-.06,y+1.5,.06),c,Rect2(0,0,l*2.,1.7))
				t.quad("metal",g*Vector3(l+.42,y,.42),g*Vector3(-l-.42,y,.42),g*Vector3(-l,y,-.05),g*Vector3(l,y,-.05),c.darkened(.3),Rect2(0,0,l*2.,.5))
			roof(f,w+.12,d+.12,top+.03,.75,c,true,c,.03)
		"h36","h36n","k30a","h32e":
			roof(f,w,d,top,.685 if key=="h32e" else 1.329,c)
		"h32":_depot(f,w,d,top)
		"h43":
			# The hall has an offset end wall and a recessed service bay.
			roof(pos(f,3.351,0.,-.979),63.54,37.637,top,2.928,TEAL_ROOF,false,ECRU,.214)
			roof(pos(f,-31.649,0.,12.496),6.894,14.827,top,.92,TEAL_ROOF)
			flat_cap(foot,f.origin.y+top-.023,c)
		_:
			flat_cap(foot,f.origin.y+top-.021,c)
			for i in 3:
				add_part("ventilator",pos(f,(i-1)*w*.278,top-.067,-2.03))

func south(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	var key: String = b.cg
	var spec: Array = SOUTH[key]
	var top: float = spec[3]
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	if key=="h45":_shifa(f,top)
	else:
		for i in b.cg_edges.size():
			var row: Array = b.cg_edges[i]
			var e := elevation(f,row)
			var span: float = row[2]
			if key=="h32" and i==0:
				downpipe(e,-span*.5+.393,4.029)
				continue
			var extent := 4.045 if key=="h32" else top
			watertable(e,span,.484,Color(spec[1]))
			plane(e,-span*.5,span*.5,.484,extent,Color(spec[0]),spec[2])
			part(e,Vector3(0,extent-.141,.016),span+.13,.158,.208,Color(b.roof),"enamel")
			match key:
				"k2":
					if i==0:_equator(e,span)
					elif i in [1,3]:
						_ribbon(e,-span*.5,span*.5,3.712,.473,INDIGO,.13,"metal")
						_ribbon(e,-span*.5,span*.5,.422,.329,PEWTER,.128,"metal")
					else:_rollup(e,4.483,3.203,COPING)
				"k25b":_salam(e,span,i)
				"k30a":_tatarsky(e,span,i)
				"h21g":
					if i==0:_market(e,span,b.cg_shops[1][4]*.157)
					elif i==2:_rollup(pos(e,5.664,0.,.026),4.018,3.575,COPING)
					else:_ribbon(e,-span*.5,span*.5,4.353,4.742,Color("a53338"),.087)
				"h43":
					if i==7:_garden_hall(e,span)
					elif i==1:_facia(e,span+.47,5.813,3.721,1.198,TEAL_ROOF)
					elif i==3:_rollup(pos(e,13.67,0,.03),4.822,4.39,PEWTER)
				"h45s":
					if i==0:_shifa_annex(e,span,-.52)
					elif i in [1,3]:
						_facia(e,span+.35,3.928,2.843,.61,SHIFA_ROOF)
						for j in 7:
							_shop_wall(pos(e,0,0,.029),j*7.038-22.729,j*7.038-19.337,.692,3.907,
									SMOKE,COCOA,1.136,1.816)
					else:_rollup(e,4.208,3.719,COPING)
				_:_workshop(e,key,i,span,top)
			if span>10.9:
				downpipe(e,-span*.5+.393,extent-.136)
		_south_cap(key,f,w,d,top,Color(b.roof),polygon)
	for gate: Array in b.get("cg_shops",[]):
		var face := elevation(f,b.cg_edges[gate[0]])
		var q := pos(face,gate[1],0,.234 if key=="h21g" else .161)
		var y := 2.814 if key=="h21g" else 2.348
		if key=="h21g" and gate[4]>1:
			var rise: float = gate[4]*.157
			flight(pos(face,15.43,0.,1.925,PI*.5),gate[2],gate[3],int(gate[4]),.157,TAUPE)
			# A solid cheek wall follows the inclined stair. The light edge
			# meets the sill of the projecting terrace at the last tread.
			var level: float = 15.43+gate[3]
			var end_: float = level+gate[4]*.328
			var a := face*Vector3(15.316,-.926,3.711)
			var b_ := face*Vector3(end_,-.926,3.711)
			var c := face*Vector3(end_,.3,3.711)
			var d_ := face*Vector3(level,rise+.27,3.711)
			var e := face*Vector3(15.316,rise+.27,3.711)
			t.quad("stone",a,b_,c,d_,Color("858581"),Rect2(0,0,end_-15.32,rise))
			t.quad("stone",a,d_,e,e,Color("858581"),Rect2(0,0,gate[3],rise))
			rod(c,d_,.079,SILVER,"steel",7,-1,false)
			rod(d_,e,.079,SILVER,"steel",7,-1,false)
			doors(pos(q,0,rise,.073),1.857,y,2,FRAME,.26,y-.33)
			entry_light(q,0.,rise+y+.023,.415)
			continue
		_commercial_entry(q,gate[2],gate[3],int(gate[4]),int(gate[5]),1.857 if key!="k2" else 1.499,
				GRAPHITE if key in ["h43","h45s"] else FRAME,y)
