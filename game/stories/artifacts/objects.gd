extends "res://game/stories/artifacts/kit.gd"
## Four objects from the film club, built once in world scale.
const DARK:=Color("2f1e18")
const TAN:=Color("b7713a")
const OXBLOOD:=Color("682334")
const PATINA:=Color("294644")
const BLUE:=Color("283d52")

func build(id:String)->void:
	match id:
		"plate":camera()
		"echo":recorder()
		"beacon":shutter()
		"ticket":luggage()

func catch_plate(p:Vector3,w:float)->void:
	block(p,Vector3(w,.044,.007),BRASS,.003,METAL)
	block(p+Y*.007+Z*.004,Vector3(w*.81,.021,.006),GILT,.002,METAL)
	block(p-Y*.01+Z*.005,Vector3(w*.66,.009,.006),INK,.002)
	drum(p+Z*.01+Y*.007,.004,.004,BRASS,METAL,Z,10)

func strap(p:Vector3,w:float,h:float,leather:Color)->void:
	block(p,Vector3(w,h,.007),leather,.002,HIDE)
	for s:float in [-1.,1.]:
		seam(p+Vector3((w*.5-.004)*s,-h*.5,.0036),p+Vector3((w*.5-.004)*s,h*.5,.0036))

func handle(p:Vector3,width:float,height:float,colour:Color)->void:
	for s:float in [-1.,1.]:
		var stem:=p+X*width*.5*s
		block(stem,Vector3(.048,.011,.041),BRASS,.004,METAL)
		rod(stem,stem+Y*height*.68,.01,GILT)
		rod(stem+Y*height*.59,stem+Y*height-X*.017*s,.012,colour,HIDE)
	block(p+Y*height,Vector3(width-.024,.028,.034),colour,.012,HIDE)

func camera()->void:
	# Two-tone hide, stitched shoulder strap and tarnished clasps.
	block(Vector3(0,.121,0),Vector3(.419,.241,.256),LEATHER,.023,HIDE)
	block(Vector3(0,.173,0),Vector3(.426,.061,.266),DARK,.012,HIDE)
	block(Vector3(0,.201,0),Vector3(.426,.073,.264),TAN,.014,HIDE)
	block(Vector3(0,.08,.113),Vector3(.274,.132,.061),DARK,.014,HIDE)
	block(Vector3(0,.088,.12),Vector3(.269,.116,.061),LEATHER,.012,HIDE)
	for s:float in [-1.,1.]:
		var x:=s*.164
		strap(Vector3(x,.119,.133),.046,.208,DARK)
		block(Vector3(x,.236,0),Vector3(.046,.016,.234),DARK,.004,HIDE)
		catch_plate(Vector3(x,.151,.139),.047)
		drum(Vector3(x,.052,.138),.006,.004,GILT)
		block(Vector3(s*.207,.11,.016),Vector3(.023,.126,.118),DARK,.01,HIDE)
		drum(Vector3(s*.22,.132,.016),.016,.005,BRASS,METAL,X)
	seam(Vector3(-.119,.043,.151),Vector3(.119,.043,.151))
	emblem(Vector3(.0,.093,.152),.194)
	# A folded print, tucked into the seam behind the body.
	frame=Transform3D(Basis(Y,-.134)*Basis(X,-.48)*Basis(Z,.162),Vector3(-.122,.278,-.067))
	block(O,Vector3(.151,.117,.0029),PAPER,.001,STOCK)
	photo(Y*.006+Z*.00191,.14)
	# A 35 mm body resting on the lid, with an angled pentaprism and
	# independently machined rewind and shutter speed dials.
	frame=Transform3D(Basis(Y,.12)*Basis(X,-.425),Vector3(.015,.309,.024))
	block(O,Vector3(.204,.121,.072),TIN,.014,METAL)
	block(Y*-.002,Vector3(.207,.091,.074),RUBBER,.013,HIDE)
	block(Y*.045,Vector3(.205,.021,.074),SILVER,.005,METAL)
	block(Vector3(.007,.062,.007),Vector3(.076,.056,.067),TIN,.021,METAL)
	block(Vector3(.007,.055,.041),Vector3(.068,.022,.006),INK,.002,ENAMEL)
	type("35",Vector3(.007,.054,.0443),.038,.014,SILVER)
	for side:float in [-1.,1.]:
		var pos:=Vector3(.072*side,.066,-.005)
		drum(pos,.02,.017,RUBBER,MATTE,Y,24)
		drum(pos+Y*.009,.019,.004,TIN,METAL,Y)
		drum(pos+Y*.012,.013,.003,INK,ENAMEL,Y)
	drum(Vector3(-.083,.062,.023),.008,.012,CARMINE,ENAMEL,Y)
	block(Vector3(-.079,-.002,.035),Vector3(.034,.083,.025),INK,.01,HIDE)
	var p:=Vector3(.007,-.009,.0)
	for pair in [[.044,.052,TIN],[.061,.049,INK],[.083,.047,RUBBER],[.096,.049,TIN],[.11,.048,INK]]:
		drum(p+Z*pair[0],pair[1],.023,pair[2],METAL if pair[2]==TIN else MATTE,Z,36)
	for i in 32:
		var ray:=Vector3(cos(i*TAU/32.),sin(i*TAU/32.),.0)
		rod(p+ray*.048+Z*.068,p+ray*.048+Z*.093,.00168,TIN if i%4==0 else INK,METAL,5)
	drum(p+Z*.122,.043,.003,TIN,METAL,Z,36)
	drum(p+Z*.124,.041,.002,RUBBER,MATTE,Z,36)
	drum(p+Z*.125,.035,.002,Color("293f42"),GLASS,Z,36)
	drum(p+Z*.126,.032,.002,Color("152327"),GLASS,Z,36)
	drum(p+Z*.127,.025,.002,Color("243d38"),GLASS,Z,36)
	drum(p+Z*.128,.023,.002,Color("121c20"),GLASS,Z,36)
	drum(p+Z*.129,.015,.002,Color("0a141b"),GLASS,Z,10)
	for i in 11:
		var t:=.438+i*.104
		rod(p+Vector3(cos(t)*.028,sin(t)*.028,.128),p+Vector3(cos(t+.105)*.028,sin(t+.105)*.028,.128),.001,Color("8aafbe"),GLASS)
	drum(p+Vector3(.012,.012,.13),.003,.001,Color("c4dbe3"),GLASS)
	drum(p+Vector3(.017,.018,.13),.0014,.001,TIN,GLASS)
	for i in 9:
		var t:float=.36+i*.302
		var n:=Vector3(cos(t),sin(t),0.)
		rod(p+n*.036+Z*.125,p+n*.039+Z*.125,.00075,PAPER,MATTE,5)
	frame=Transform3D.IDENTITY

func recorder()->void:
	# Two leather loops actually pass over the upper iron rail. The span
	# slopes down 31 mm per metre between the two bridge posts.
	for sign_:float in [-1.,1.]:
		var x:=.144*sign_
		var y:=.546-.031*x
		var h:=y-.106
		block(Vector3(x,.106+h*.5,-.057),Vector3(.034,h,.009),LEATHER,.003,HIDE)
		block(Vector3(x,y,-.093),Vector3(.035,.009,.082),TAN,.003,HIDE)
		block(Vector3(x,y-.08,-.128),Vector3(.034,.169,.009),LEATHER,.003,HIDE)
		strap(Vector3(x,.382,-.05),.038,.171,TAN)
		catch_plate(Vector3(x,.403,-.045),.039)
		drum(Vector3(x,.329,-.039),.006,.004,GILT)
	block(Y*.156,Vector3(.362,.309,.116),DARK,.032,HIDE)
	block(Vector3(.0,.159,.009),Vector3(.349,.298,.117),TAN,.022,HIDE)
	block(Vector3(0,.205,.048),Vector3(.339,.203,.053),INK,.023,HIDE)
	for s:float in [-1.,1.]:
		block(Vector3(s*.163,.151,.059),Vector3(.032,.246,.073),LEATHER,.013,HIDE)
		drum(Vector3(s*.162,.184,.095),.007,.004,GILT)
	# Tilt the face towards the hand and leave the right grip exposed.
	frame=Transform3D(Basis(X,-.236),Vector3(-.026,.218,.088))
	block(O,Vector3(.229,.159,.064),PATINA,.011,ENAMEL)
	block(Z*.03,Vector3(.225,.151,.012),TIN,.005,METAL)
	block(Z*.036,Vector3(.217,.145,.007),TEAL,.003,ENAMEL)
	for s:float in [-1.,1.]:
		rod(Vector3(.108,.065*s,0),Vector3(.157,.065*s,0),.009,TIN)
		var m:=Vector3(.041*s,.101,-.008)
		var axis:=Vector3(.73*s,.568,-.369).normalized()
		rod(m-Y*.027,m,.012,INK)
		rod(m-axis*.02,m+axis*.072,.013,TIN)
		rod(m+axis*.016,m+axis*.02,.014,CARMINE)
		rod(m+axis*.034,m+axis*.089,.022,RUBBER,CLOTH,16)
		rod(m+axis*.089,m+axis*.098,.018,RUBBER,CLOTH,16)
		var q:=Vector3(.042*s,.036,.042)
		block(q,Vector3(.078,.039,.004),PAPER,.0,STOCK)
		for k in 13:
			var tick:=Vector3((k-6)*.0053,.011,.0023)
			block(q+tick,Vector3(.001,.008 if k%3==0 else .004,.0005),CARMINE if k>9 else INK)
		block(q+Vector3(.027,.01,.0025),Vector3(.01,.006,.001),CARMINE)
		block(q+Vector3(.0,.001,.003),Vector3(.002,.032,.001),INK,.0,MATTE,Basis(Z,.3*s))
	rod(Vector3(.157,-.069,.0),Vector3(.157,.069,.0),.018,RUBBER,MATTE,18)
	for i in 12:
		var y:=i*.009-.051
		rod(Vector3(.157,y,.0),Vector3(.157,y+.002,.0),.019,BLUE)
	for i in 7:
		block(Vector3(i*.014-.085,-.032,.04),Vector3(.008,.037,.002),RUBBER)
	for i in 10:
		var ray:=Vector3(cos(i*.386-.23),sin(i*.386-.23),0.)
		rod(Vector3(.066,-.03,.04)+ray*.033,Vector3(.066,-.03,.04)+ray*.037,.0007,SILVER,METAL,5)
	drum(Vector3(.066,-.03,.047),.03,.018,TIN)
	drum(Vector3(.066,-.03,.056),.026,.009,RUBBER)
	drum(Vector3(.071,-.014,.061),.003,.002,CARMINE,ENAMEL)
	frame=Transform3D.IDENTITY
	block(Vector3(0.,.068,.084),Vector3(.353,.119,.052),LEATHER,.016,HIDE)
	seam(Vector3(-.15,.023,.11),Vector3(.15,.023,.11))
	emblem(Vector3(-.061,.071,.111),.186)
	# Paper-labelled cassette retained in the small front compartment.
	frame=Transform3D(Basis(Z,-.122),Vector3(.095,.076,.114))
	block(O,Vector3(.104,.066,.012),INK,.004)
	block(Y*.006+Z*.007,Vector3(.096,.044,.002),PAPER,.0,STOCK)
	block(Y*.021+Z*.0082,Vector3(.096,.012,.001),CARMINE)
	for s:float in [-1.,1.]:
		drum(X*.021*s+Z*.008,.009,.002,RUBBER)
		drum(X*.021*s+Z*.009,.005,.002,TIN)
	frame=Transform3D.IDENTITY

func shutter()->void:
	# Wooden field case and two bronzed pivots supporting the lamp.
	block(Y*.142,Vector3(.473,.284,.338),Color("8b532e"),.019,WOOD)
	block(Y*.211,Vector3(.474,.014,.339),DARK,.005,HIDE)
	block(Y*.27,Vector3(.477,.051,.343),Color("905934"),.014,WOOD)
	for s:float in [-1.,1.]:
		var x:=.164*s
		strap(Vector3(x,.164,.171),.041,.212,DARK)
		block(Vector3(x,.292,0),Vector3(.044,.014,.329),DARK,.005,HIDE)
		catch_plate(Vector3(x,.209,.179),.052)
		for edge:float in [-1.,1.]:
			var p:=Vector3(.215*s,.147+edge*.121,.153)
			block(p,Vector3(.052,.049,.043),BRASS,.01,METAL)
			drum(p+Z*.023,.005,.004,GILT)
	emblem(Vector3(.0,.118,.171),.217,-.024)
	block(Vector3(.0,.306,-.013),Vector3(.25,.023,.18),PATINA,.01,ENAMEL)
	for side:float in [-1.,1.]:
		block(Vector3(.107*side,.379,-.015),Vector3(.018,.138,.064),TEAL,.008,ENAMEL)
		drum(Vector3(.108*side,.434,-.015),.026,.045,BRASS,METAL,X)
		drum(Vector3(.129*side,.434,-.015),.017,.014,GILT,METAL,X)
	frame=Transform3D(Basis(X,-.247),Vector3(.0,.434,-.015))
	drum(O,.088,.173,PATINA,ENAMEL,Z,32)
	for i in 5:drum(Z*(-.072+i*.012),.093,.005,INK,METAL,Z,32)
	drum(-Z*.088,.094,.009,BRASS,METAL,Z,36)
	drum(Z*.074,.097,.034,TEAL,ENAMEL,Z,36)
	drum(Z*.092,.097,.008,GILT,METAL,Z,36)
	drum(Z*.097,.087,.007,RUBBER,METAL,Z,36)
	drum(Z*.101,.076,.006,BRASS,METAL,Z,36)
	drum(Z*.105,.067,.004,Color("f4a54b"),GLOW,Z,36)
	for i in 7:
		var y:float=(i-3)*.0168
		var w:=sqrt(.064*.064-y*y)
		block(Vector3(0.,y,.112),Vector3(w*2.,.008,.014),PATINA,.001,METAL,Basis(X,-.21))
	for i in 8:
		var ray:=Vector3(cos(i*TAU/8.),sin(i*TAU/8.),.0)
		drum(ray*.081+Z*.101,.004,.004,GILT,METAL,Z,8)
	handle(Vector3(0.,.083,-.018),.099,.044,DARK)
	frame=Transform3D.IDENTITY

func luggage()->void:
	# Nina's railway case. Split at the lid, with reinforced corners,
	# two leather belts, old rivets and a string-tied numbered tag.
	const EDGE:=Color("401b20")
	const TRIM:=Color("7d4130")
	block(Y*.236,Vector3(.699,.454,.26),OXBLOOD,.053,HIDE)
	# Piping bends with the case shell at the corners.
	for s:float in [-1.,1.]:
		rod(Vector3(-.297,.236+s*.227,.038),Vector3(.297,.236+s*.227,.038),.0036,TRIM,HIDE)
		rod(Vector3(s*.35,.062,.038),Vector3(s*.35,.41,.038),.0036,TRIM,HIDE)
		for edge:float in [-1.,1.]:
			var p:=Vector3(s*.297,.236+edge*.174,.038)
			var last:=p+X*s*.053
			for i in range(1,9):
				var t:=PI*i/16.
				var q:=p+Vector3(cos(t)*s,sin(t)*edge,.0)*.053
				rod(last,q,.0036,TRIM,HIDE)
				last=q
	block(Y*.24+Z*.107,Vector3(.669,.416,.057),OXBLOOD,.025,HIDE)
	for s:float in [-1.,1.]:
		var x:=s*.232
		block(Vector3(x,.461,.0),Vector3(.057,.014,.235),TRIM,.006,HIDE)
		strap(Vector3(x,.241,.136),.056,.412,TRIM)
		block(Vector3(x,.45,.124),Vector3(.056,.013,.038),TRIM,.005,HIDE,Basis(X,.78))
		block(Vector3(x,.24,-.13),Vector3(.056,.414,.008),TRIM,.004,HIDE)
		block(Vector3(x,.375,.145),Vector3(.068,.065,.01),GILT,.004,METAL)
		block(Vector3(x,.375,.151),Vector3(.051,.046,.006),EDGE,.002,HIDE)
		block(Vector3(x,.397,.156),Vector3(.035,.076,.008),TRIM,.003,HIDE)
		drum(Vector3(x,.407,.162),.006,.004,GILT)
		for j in 3:drum(Vector3(x,.131+j*.021,.14),.0035,.003,DARK,MATTE,Z,8)
		for end:float in [-1.,1.]:
			var p:=Vector3(.311*s,.237+.185*end,.103)
			block(p,Vector3(.086,.092,.068),EDGE,.029,HIDE)
			block(p+Vector3(.015*s,.016*end,.007),Vector3(.065,.064,.08),BRASS,.021,METAL)
			drum(p+Z*.047,.005,.006,GILT)
			drum(p+Vector3(-.028*s,.012*end,.035),.004,.003,BRASS)
			drum(Vector3(s*.278,.007,end*.074),.019,.015,BRASS,METAL,Y)
		# Latches span the division between the two case halves.
		block(Vector3(s*.156,.47,.031),Vector3(.073,.017,.106),BRASS,.006,METAL)
		block(Vector3(s*.156,.481,.028),Vector3(.057,.009,.071),GILT,.003,METAL)
		drum(Vector3(s*.156,.488,.041),.007,.006,EDGE,MATTE,Y)
		seam(Vector3(s*.188,.074,.136),Vector3(s*.188,.40,.136),Color("bf8862"))
	handle(Vector3(.0,.469,.0),.177,.075,EDGE)
	type("Н. С.",Vector3(.0,.291,.1364),.214,.078,PAPER)
	emblem(Vector3(-.019,.155,.137),.24,-.09)
	# A waxed cord loops through a brass eyelet, over the handle, then
	# disappears behind the tag. The luggage number can be read from above.
	var eye:=Vector3(.226,.459,.164)
	var origin:=Vector3(.071,.538,.016)
	for s:float in [-1.,1.]:
		var bend:=Vector3(.142+s*.007,.512,.129)
		rod(origin+s*X*.009,bend,.0023,PAPER,CLOTH)
		rod(bend,eye,.0023,PAPER,CLOTH)
	frame=Transform3D(Basis(Z,.316),eye)
	block(Vector3(.0,-.074,.0),Vector3(.132,.178,.006),PAPER,.0025,STOCK)
	drum(Z*.004,.009,.003,BRASS)
	drum(Z*.006,.004,.002,DARK)
	type("БАГАЖ",Vector3(.0,-.038,.0036),.101,.022,CARMINE)
	type("047",Vector3(.0,-.089,.0036),.111,.051,INK)
	block(Vector3(.0,-.129,.0036),Vector3(.118,.006,.001),CARMINE)
	frame=Transform3D.IDENTITY
