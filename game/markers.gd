extends "res://game/civic.gd"
## Small squares behind Shashina, the Kutuzova junction and the Bulgakova memorial.
const SILVER := Color("dedfda")
const POLISHED := Color("63413c")
const ONYX := Color("332e2b")
const PALE := Color("c9c4b8")
const CLAY := Color("864534")
const SLAB := Color("b4a799")
var shrubs := []
var lamps := []
var blooms := []
var colours := []
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 941400508
	shashin()
	vahit()
	bulgakov()
	t.many(t.hedge,shrubs,[],214.)
	t.many(t.shape(twin_lamp),lamps,[],380.)
	t.many(preload("res://game/boulevard.gd").blossoms(),blooms,colours,144.)

func border(f:Transform3D, x:float, z:float, width:float, depth:float, high:float, species:float) -> void:
	var p:=f.translated_local(Vector3(x,0,z))
	part(p,-U*.751,width,.726+high,depth,Color("968981"),"stone")
	part(p,U*(high-.071),width+.034,.071,depth+.029,PALE,"stone")
	part(p,U*(high-.022),width-.214,.043,depth-.214,Color("493124"),"stone")
	rect(p,width,depth)
	for i in roundi(width*depth*22.):
		var dx:=rng.randf_range(-.5,.5)*(width-.31)
		var dz:=rng.randf_range(-.5,.5)*(depth-.31)
		var base:=p*Vector3(dx,high,dz)
		var h:=rng.randf_range(.27,.415)
		blooms.append(Transform3D(Basis(U,rng.randf()*TAU).scaled_local(Vector3(.485,h,.46)),base))
		colours.append(Color(species if absf(dx)<width*.38 else 1.,rng.randf(),rng.randf()))

func shashin() -> void:
	var f:=Transform3D(Basis(U,.824),t.gy(-164.,327.4))
	var pad:=f.translated_local(B*1.25)
	part(pad,-U*.783,20.05,.848,8.94,SLAB,"stone")
	part(pad,-U*.056,20.13,.236,8.96,PALE,"paver")
	t.add_deck(pad,20.13,8.96,pad.origin.y+.18)
	for i in 2:
		var step:=pad.translated_local(B*(4.67+i*.407))
		part(step,-U*.557,11.86,.673-.098*i,.431,PALE,"stone")
		t.add_deck(step,11.86,.431,step.origin.y+.116-.098*i)
	for side in [-1,1]:
		border(f,side*7.995,3.966,3.641,2.185,.647,.0)
		border(f,side*8.367,7.223,5.973,1.851,.163,.281)
		add_lamp(lamps,f.translated_local(Vector3(side*6.63,.18,.521)))
		var seat:=f.translated_local(Vector3(side*3.955,.18,-1.994)).rotated_local(U,-side*.104)
		t.d.benches.append({x=seat.origin.x,z=seat.origin.z,dx=seat.basis.z.x,dz=seat.basis.z.z,name="",view=0})
		for j in 9:
			var p:=f*Vector3(side*(4.01+j*.865),0,-3.681)
			shrubs.append(Transform3D(Basis(U,rng.randf()*TAU).scaled_local(Vector3(1.164,.986,1.135)),t.gy(p.x,p.z)))
	var base:=f.translated_local(U*.18)
	pedestal(base,4.217,3.241,.188,2,.361,POLISHED)
	var drum:=base.translated_local(U*.376)
	# Six polished panels, black central rows and oxblood returns.
	part(drum,Vector3.ZERO,2.67,1.51,1.988,Color("422e2a"),"stone")
	for side in [-1,1]:
		var g:=drum.rotated_local(U,PI if side==-1 else 0.)
		for j in 4:
			for i in 8:
				var col:=ONYX if i in range(1,7) and j in [1,2] else POLISHED
				part(g,Vector3((i-3.5)*.341,.376*j,1.023),.334,.37,.075,col.lightened(rng.randf_range(.0,.034)),"steel")
		var end:=drum.rotated_local(U,side*PI*.5)
		for j in 4:
			for i in 6:
				part(end,Vector3((i-2.5)*.354,.376*j,1.331),.348,.37,.062,POLISHED.lightened(rng.randf_range(.0,.038)),"steel")
	part(drum,U*1.507,2.821,.063,2.197,BASE,"stone")
	part(drum,U*1.564,2.627,.131,2.107,PALE,"stone")
	letters("В. Д. Ш А Ш И Н",drum.translated_local(Vector3(0,.881,1.094)),1.664,.197,GOLD,.043)
	rect(drum,2.687,2.163)
	casting("seated",drum.translated_local(Vector3(0,1.695,-.194)),1.497,SILVER,.294,.437)
	for side in [-1,1]: t.small_lamp(f*Vector3(side*2.761,3.764,2.91),.49)

func vahit() -> void:
	var f:=Transform3D(Basis(U,.655),t.gy(-255.1,800.))
	pedestal(f,5.914,4.721,.13,2,.325,SLAB)
	part(f,U*.239,4.781,.104,3.581,Color("4b4542"),"steel")
	t.add_deck(f,4.781,3.581,f.origin.y+.345)
	part(f,U*.335,1.143,2.224,1.146,SILVER,"stone")
	part(f,U*2.553,1.151,.039,1.152,CHALK,"paint")
	rect(f,1.155,1.164)
	casting("vahit",f.translated_local(U*2.592),1.691,Color("eae7db"),.087,.463)
	letters("М. ВАХИТОВ",f.translated_local(Vector3(.0,1.758,.586)),.837,.081,ZINC,.016)
	var m:=f.translated_local(Vector3(.0,1.627,.584))
	part(m,R*-.298,.563,.014,.013,ZINC,"steel")
	ring(m*Vector3(.126,0,.012),m.basis.z,.048,.009,CLAY)
	for s in [-1,1]:
		border(f,3.619*s,-.371,1.259,3.92,.261,.227)
		for i in 5:
			var q:=f*Vector3((i+.5)*.888*s,0,-3.032)
			shrubs.append(Transform3D(Basis(U,i*.541).scaled_local(Vector3(1.14,.795,1.137)),t.gy(q.x,q.z)))
	t.small_lamp(f*Vector3(-1.164,2.694,2.156),.392)

func bulgakov() -> void:
	var f:=Transform3D(Basis(U,.836),t.gy(699.2,259.9))
	pedestal(f,4.461,2.936,.124,2,.21,BASE)
	part(f,U*.234,3.439,.195,1.532,POLISHED,"stone")
	part(f,U*.428,3.078,2.129,.547,PALE,"stone")
	part(f,U*2.541,3.091,.053,.562,CHALK,"stone")
	rect(f,3.134,1.031)
	var plaque:=f.translated_local(Vector3(.0,.977,.274))
	part(plaque,Vector3.ZERO,2.093,1.284,.062,Color("1e2425"),"enamel")
	var cast:=plaque.translated_local(Vector3(-.557,.398,.081)).scaled_local(Vector3(1,1,.284))
	casting("engineer",cast,1.271,Color("b1a99c"),.559,.316)
	var steel:=Color("d4cabc")
	letters("Р. Т. БУЛГАКОВ",plaque.translated_local(Vector3(.428,1.011,.081)),.895,.108,steel,.016)
	letters("1931 – 1989",plaque.translated_local(Vector3(.428,.815,.079)),.53,.073,steel,.013)
	letters("ГЕРОЙ СОЦИАЛИСТИЧЕСКОГО",plaque.translated_local(Vector3(.428,.586,.079)),.984,.052,steel,.012)
	letters("ТРУДА",plaque.translated_local(Vector3(.428,.479,.079)),.208,.062,steel,.012)
	for side in [-1,1]:
		border(f,side*2.866,.137,1.006,2.576,.179,.01)
		preload("res://game/avenue.gd").new(t,91).bouquet(f.translated_local(Vector3(-.846+.169*side,.432,.356)),784+side,7)
	t.small_lamp(f*Vector3(-.881,2.679,1.734),.326)
