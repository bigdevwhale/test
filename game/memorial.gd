extends "res://game/civic.gd"
## Проспект 50 лет Победы. The origin of the avenue is the oil monument.
const Jet = preload("res://game/jet.gd")
const FACING_SE := .80698
const RED_GRANITE := Color("754341")
const PORPHYRY := Color("956b63")
const POLISHED := Color("704b43")
const OBSIDIAN := Color("312f30")
const BRONZE := Color("735542")
const CAST := Color("71533e")
const SAND := Color("ceb695")
const LIGHT := Color("dbe4ec")
const HEROES := ["Г. А. БАГАУТДИНОВ","Г. Г. ГАФИАТУЛЛИН","И. Ф. ДЕНИСОВ","И. А. ЗАВАРЫКИН",
		"И. Х. МУРЗИН","С. С. САДРИЕВ","Г. С. УШПОЛИС","А. М. ХАЙРУТДИНОВ",
		"И. Р. ХАЛИКОВ","М. Х. ХАЛИУЛЛИН","Е. Г. ЯКОВЛЕВ","В. И. ЯНИЦКИЙ"]
var lamps := []
var hedge := []
var bins := []

func at(d:float,k:=.0) -> Transform3D:
	var b := Basis(U,FACING_SE)
	var p := b*Vector3(k,0,d)+Vector3(394.1,0,198.1)
	return Transform3D(b,t.gy(p.x,p.z))

func build() -> void:
	fountain()
	honour()
	eternal()
	heroes()
	obelisk()
	furniture()
	preload("res://game/streets/alley_paving.gd").new(t,300).monument(self)
	preload("res://game/exhibit.gd").new(t,299).build()

func furniture() -> void:
	var park:=preload("res://game/woodland.gd").new(t)
	var seats:=preload("res://game/avenue.gd").new(t)
	var high := []
	for d in [69.,91.,113.,133.,213.,233.,253.,272.]:
		var f := at(d)
		if d==91. or d==133. or d==233. or d==272.:
			high.append(f)
			t.small_lamp(f.origin+U*4.039,.579)
			obstacle(f.origin,.167)
		else:add_lamp(lamps,f.rotated_local(U,PI*.5))
	for side: int in [-1,1]:
		for d in [81.,121.,151.,173.,193.,227.,264.,302.,337.,360.,388.,412.,438.,464.,490.,529.,581.,618.,653.,690.,724.,757.,780.]:
			var width := 7.758 if d<293. else 5.267 if d<550. else 8.18
			if d>290: add_lamp(lamps,at(d,width*side))
			if d in [81.,121.,151.,193.,227.,264.,337.,388.,438.,490.,618.,690.,757.]:
				var f := at(d+1.93,(width-.351)*side).rotated_local(U,-side*PI/2.)
				if d>570:f=at(d+1.93,3.396*side).rotated_local(U,-side*PI/2.)
				seats.bench(f,false)
				var bin_at := f.translated_local(R*1.615)
				bin_at.origin=t.gy(bin_at.origin.x,bin_at.origin.z)
				bins.append(bin_at)
				rect(bin_at,.43,.43)
		# Shrubs sit behind the plinths, with gaps for the side streets.
		for i in 168:
			var d := 336.+i*.982
			if absf(d-409.)<2.6 or absf(d-428.)<2.6 or absf(d-491.)<2.6 and side<0:continue
			var p := at(d,side*7.371)
			if t.world.on(p.origin.x,p.origin.z).r>.2:continue
			hedge.append(p.rotated_local(U,i*1.337).scaled_local(Vector3(1.1,.699,1.1)))
	t.many(t.hedge,hedge,[],153)
	t.many(t.shape(park.bin_mesh),bins,[],113)
	t.many(t.shape(twin_lamp),lamps,[],338)
	t.many(t.shape(cluster),high,[],344)

func cluster() -> void:
	lathe(Transform3D.IDENTITY,[Vector2(.192,-.12),Vector2(.193,.143),Vector2(.112,.318),
		Vector2(.079,1.38),Vector2(.052,3.61),Vector2(.097,3.728),Vector2(.045,4.355)],METAL,"enamel",12)
	for i in 4:
		var frame_ := Transform3D(Basis(U,i*PI*.5),U*3.211)
		pipe([frame_.origin,frame_*Vector3(0,.222,.543),frame_*Vector3(0,.409,.637)],.022,METAL)
		var center := frame_*Vector3(0,.437,.637)
		rod(center-U*.037,center+U*.049,.072,METAL,"enamel",10,.124)
		ball(center+U*.213,Vector3.ONE*.224,LIGHT,"lamp",14)
	ball(U*4.438,Vector3.ONE*.266,LIGHT,"lamp",14)

func fountain() -> void:
	# Stepped outline, short sections of pale pink polished granite.
	var tr := at(171.)
	var widths: Array[float]=[3.751,1.81,2.88,1.854,3.834,1.854,2.88,1.81,3.751]
	var lengths: Array[float]=[5.46,4.18,5.08,4.18,6.311,4.18,5.08,4.18,5.46]
	var front := -22.055
	for i in lengths.size():
		var length_ := lengths[i]
		var w := widths[i]
		var f := tr.translated_local(B*(front+length_*.5))
		part(f,-U*.463,2*w,.552,length_+.016,Color("667b74"),"stone")
		# Water surface polygons share one height, no overlapping transparent faces.
		var water := t.put(t.bx(Vector3(2*w,.012,length_)),f.translated_local(U*.354),t.world.water_material)
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.visibility_range_end=387
		for s: int in [-1,1]:
			var wall := f.translated_local(R*s*w)
			part(wall,-U*.442,.337,.941,length_,PORPHYRY,"stone")
			part(wall,U*.478,.381,.036,length_+.038,POLISHED,"enamel")
			for j in 5:part(wall,Vector3(0,.046,length_*(.2*j-.5)),.342,.414,.011,BASE)
			var r0 := widths[i-1] if i>0 else 0.
			var return_ := tr.translated_local(Vector3(s*(r0+w)*.5,0,front))
			if not is_equal_approx(r0,w):
				part(return_,-U*.48,absf(w-r0)+.241,.978,.316,PORPHYRY,"stone")
				part(return_,U*.477,absf(w-r0)+.298,.036,.36,POLISHED,"enamel")
		rect(f,w*2+.363,length_+.316)
		var high := i%2==0
		for j in (3 if high else 1):
			var p := f * Vector3((j-1)*1.734 if high else 0.,.367,0)
			var h := (2.766 if i==4 else 2.013) if j==1 else 1.051
			rod(p-U*.34,p+U*.029,.048,BRASS)
			ring(p-U*.032,U,.144,.048,CHALK,"lamp",12,5)
			Jet.add(t,p,p+.113*R,h,Color("c7e9ef"),true,.174 if high else .11,795)
			Jet.add(t,p,p,.175,LIGHT,false,.366,238)
		if high:t.small_lamp(f.origin+U*.962,.184)
		front+=length_
	var cap := tr.translated_local(B*front)
	part(cap,-U*.357,widths[-1]*2+.32,.855,.35,PORPHYRY,"stone")
	part(cap,U*.479,widths[-1]*2+.361,.036,.38,POLISHED,"enamel")

func honour() -> void:
	# Eleven pairs of oil workers' portrait plaques flank the walk.
	for i in 11:
		var d := 73.47+i*19.81
		for s: int in [-1,1]:
			var f := at(d,s*8.415).rotated_local(U,-s*PI*.5)
			part(f,-U*.423,1.732,.58,1.378,BASE,"stone")
			part(f,U*.13,1.61,.269,1.264,PORPHYRY,"stone")
			part(f,U*.329,1.112,2.122,.372,RED_GRANITE,"stone")
			part(f,Vector3(0,.612,.202),.928,1.617,.061,OBSIDIAN,"enamel")
			part(f,U*2.411,1.156,.084,.473,POLISHED,"enamel")
			var plaque := f.translated_local(Vector3(0,1.312,.253)).scaled_local(Vector3(1.,1.,.371))
			casting("worker" if (i+s)%3==0 else "bust",plaque.rotated_local(U,.174*s),1.042,CAST,.551,.344)
			for j in 5:
				part(f,Vector3(0,.765+.079*j,.247),.435 if j==0 else .638,.012,.007,BRASS,"steel")
			part(f,Vector3(0,1.216,.247),.621,.037,.015,BRASS,"steel")
			rect(f,1.58,1.236)
	var title := at(269.,-6.).rotated_local(U,.279)
	var angled := title.translated_local(B*.259).rotated_local(R,-.558)
	part(title,-U*.58,2.432,1.15,1.126,BASE,"stone")
	part(angled,Vector3(0,.04,.183),2.52,1.342,.629,Color("beb5af"),"stone")
	letters("АЛЛЕЯ",angled.translated_local(Vector3(0,1.006,.516)),1.126,.196,BRASS,.021)
	letters("ПОЧЁТНЫХ НЕФТЯНИКОВ",angled.translated_local(Vector3(0,.643,.516)),2.117,.144,BRASS,.02)
	rect(title,2.51,1.351)

func eternal() -> void:
	var f := at(318.575).rotated_local(U,PI)
	# The wedge points towards the oil monument at the opposite end of the vista.
	pedestal(f,13.314,8.448,.119,2,.311,POLISHED)
	for s in [-1,1]:
		var ramp := f.translated_local(R*3.673*s).rotated_local(B,-s*.296)
		part(ramp,Vector3(0,-.979,0),5.759,1.693,3.156,RED_GRANITE,"stone")
		part(ramp,Vector3(0,.714,0),5.787,.148,3.184,PORPHYRY,"enamel")
		rect(f.translated_local(R*s*3.627),5.47,3.22)
	part(f,U*.188,2.92,4.649,2.219,RED_GRANITE,"stone")
	for i in 3:
		part(f,U*(1.413+i*1.092),2.926,.019,2.224,BASE)
	part(f,U*4.783,3.047,.182,2.327,POLISHED,"enamel")
	casting("wreath",f.translated_local(U*4.928),2.38,Color("604534"),.653,.433)
	rect(f,3.02,2.335)
	for i in 4:
		var line := f.translated_local(Vector3(0,4.136-i*.449,1.144))
		var widths := [1.971,1.864,1.986,2.363]
		letters(["ПАМЯТИ","ПАВШИХ","БУДЬТЕ","ДОСТОЙНЫ"][i],line,widths[i],.296,Color("e1b273"),.049)
	letters("1941",f.rotated_local(U,-PI*.5).translated_local(Vector3(0,3.69,1.48)),1.547,.533,BRASS)
	letters("1945",f.rotated_local(U,PI*.5).translated_local(Vector3(0,3.69,1.48)),1.547,.533,BRASS)
	var base := f.translated_local(B*3.607)
	part(base,U*.113,4.072,.377,3.93,PORPHYRY,"stone")
	part(base,U*.471,4.121,.079,3.97,POLISHED,"enamel")
	t.add_deck(base,4.123,3.975,base.origin.y+.553)
	var p := base.origin+U*.585
	var tip := p+U*.356
	for j in 10:
		var a := j*PI/5
		var b := a+PI/5
		var q := p+f.basis*Vector3(sin(a),0,cos(a))*(1.52 if j%2==0 else .642)
		var r := p+f.basis*Vector3(sin(b),0,cos(b))*(.642 if j%2==0 else 1.52)
		t.quad("enamel",q,r,tip.lerp(r,.015),tip.lerp(q,.015),Color("535251") if j%2 else METAL,Rect2(0,0,.7,1.62))
	ring(tip,U,.236,.065,CAST,"steel")
	rod(tip-U*.28,tip,.194,DARK)
	obstacle(p,1.171)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sh/flame.gdshader")
	m.set_shader_parameter("noise_tex",t.world.tex.noise_tex)
	for j in 5:
		var axis := Vector3(cos(j*1.262),0,sin(j*1.262))
		var h := .957 if not j else .471+.161*sin(3.84*j)
		var tr := Transform3D(Basis(U,j*1.735),tip+U*(h*.475)+axis*(.0 if not j else .106))
		var mi := t.put(t.cyl(.156 if j else .227,.019,h,12),tr,m)
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=271
	var light:=OmniLight3D.new()
	light.position=tip+U*.246
	light.light_color=Color("ff993e")
	light.light_energy=1.414
	light.omni_range=5.29
	t.add_child(light)
	for s in [-1,1]:
		t.small_lamp(f*Vector3(s*2.226,4.161,3.957),.479)
		preload("res://game/avenue.gd").new(t,84).bouquet(base.translated_local(Vector3(1.491*s,.562,.668)),512+s,10)

func heroes() -> void:
	for i in 12:
		var s := -1 if i%2 else 1
		var d := 350.7+(i/2)*26.41
		var f := at(d,s*6.402).rotated_local(U,-s*PI/2.)
		part(f,-U*.41,1.56,.54,1.56,PORPHYRY,"stone")
		part(f,U*.123,1.273,.131,1.273,BASE,"stone")
		lathe(f,[Vector2(.463,.242),Vector2(.452,.32),Vector2(.377,.379),Vector2(.352,.469),
			Vector2(.35,2.18),Vector2(.443,2.227),Vector2(.441,2.318),Vector2(.412,2.38)],Color("5b5957"),"stone",24)
		part(f,U*2.355,.943,.1,.76,BASE,"stone")
		casting("uniform" if i%3==1 else "bust",f.translated_local(U*2.463).rotated_local(U,sin(i*3.552)*.156),
			1.417,BRONZE,.58,.394)
		part(f,Vector3(0,1.351,.35),.592,.376,.049,BRONZE,"steel")
		var title_ := f.translated_local(Vector3(0,1.589,.378))
		letters(HEROES[i],title_,.535,.06,TRIM,.009)
		for j in 3:part(f,Vector3(0,1.403+j*.037,.377),.331,.007,.004,BRASS)
		obstacle(f.origin,.651)
	# Grey granite panels behind the soldier. Two flanking pairs open the walk.
	for s: int in [-1,1]:
		var f := at(333.697,s*8.109).rotated_local(U,-s*2.69)
		part(f,-U*.285,5.576,.556,1.276,RED_GRANITE,"stone")
		rect(f,5.584,1.279)
		part(f,U*.24,5.319,1.967,.436,Color("a7a5a1"),"stone")
		part(f,Vector3(.0,.607,.228),4.921,1.261,.059,BASE,"steel")
		if s<0:
			for i in 3:
				var p := f.translated_local(Vector3((i-1)*1.237+.531,.878,.293)).scaled_local(Vector3(1.,1.,.276))
				casting("uniform" if i==1 else "bust",p,1.141,BRONZE,.467,.481)
		else:
			for i in 5:
				var p := f.translated_local(Vector3(-1.741+i*.693,.853,.294)).scaled_local(Vector3(1.,1.,.283))
				casting("worker" if i%2 else "bust",p,1.143,BRONZE,.471,.56)
		for i in 3:
			var p := f*Vector3(1.967*s,.859+i*.384,.279)
			rod(p,p+f.basis.z*.078,.154,BRASS,"steel",14)
			ring(p+f.basis.z*.082,f.basis.z,.119,.015,RED_GRANITE)
		letters("ТРУЖЕНИКАМ ТЫЛА" if s>0 else "КАВАЛЕРАМ ОРДЕНА СЛАВЫ",f.translated_local(Vector3(0,2.032,.267)),3.016 if s>0 else 4.376,.138,OBSIDIAN,.021)

func obelisk() -> void:
	var f := at(518.93).rotated_local(U,PI)
	pedestal(f,11.876,5.154,.128,3,.274,Color("766b64"))
	# Open, dark colonnade below a shallow pediment. The middle bay stays clear.
	for i in 6:
		for s in [-1,1]:
			var p := f*Vector3((i-2.5)*1.764,0,1.096*s)
			rod(p+U*.354,p+U*4.947,.353,Color("383638"),"enamel",18,.312)
			rod(p+U*.349,p+U*.593,.397,METAL,"enamel",18)
			rod(p+U*4.766,p+U*4.962,.363,BASE,"enamel",18,.424)
			obstacle(p,.35)
	part(f,U*4.89,10.452,.319,3.682,METAL,"steel")
	part(f,U*5.106,10.812,.927,3.897,Color("464140"),"enamel")
	part(f,U*5.96,11.124,.129,4.234,METAL,"steel")
	part(f,U*6.069,2.568,3.476,2.098,Color("464041"),"enamel")
	for i in 4:
		var tr := f.rotated_local(U,i*PI*.5)
		var a := tr*Vector3(-1.243,9.475,1.243)
		var b := tr*Vector3(1.243,9.475,1.243)
		var c := tr*Vector3(.194,18.119,.194)
		var e := tr*Vector3(-.194,18.119,.194)
		t.quad("steel",a,b,c,e,Color("585152"),Rect2(0,0,2.44,8.675))
		rod(b,c,.033,ZINC)
	for s in [-1,1]:
		var face := f.rotated_local(U,PI if s<0 else 0.)
		var frame_ := face.translated_local(Vector3(0,7.77,1.12))
		part(frame_,-U*1.019,1.794,2.027,.133,BRASS,"enamel")
		part(frame_,Vector3(0,-.974,.076),1.719,1.943,.031,BASE,"enamel")
		letters("1941",frame_.translated_local(Vector3(0,.456,.144)),1.269,.456,GOLD,.043)
		letters("1945",frame_.translated_local(Vector3(0,-.276,.144)),1.269,.456,GOLD,.043)
		for j in [-1,1]:t.small_lamp(face*Vector3(j*3.61,3.759,2.725),.49)
	# Long memorial lists placed off either side of the arch.
	for s: int in [-1,1]:
		var q := at(514.35,10.297*s).rotated_local(U,-s*PI/2.)
		part(q,-U*.735,10.43,1.033,1.146,BASE,"stone")
		rect(q,10.47,1.137)
		for j in 7:
			var tr := q.translated_local(R*(j-3)*1.469)
			part(tr,U*.294,1.459,1.894,.252,OBSIDIAN,"enamel")
			part(tr,U*2.158,1.47,.081,.289,BASE,"stone")
			for k in 18:
				var a := 1.058+.227*sin(k*7.123+j*4.383)
				part(tr,Vector3((a-1.11)*.407,.582+k*.078,.128),a,.012,.008,Color("857b68"))
		letters("ПАМЯТИ ПАВШИХ",q.translated_local(Vector3(0,2.438,.074)),4.607,.247,BRASS,.056)

const TRIM := Color("ddd0a9")
