extends "res://game/commercial.gd"
## Oval, covered stand and ancillary courts of Yunost.
const CEMENT := Color("a89e91")
const SEAT := Color("3476b0")
const LIGHT := Color("eee9d9")
const SUPPORT := Color("473d3a")
const TOWER := Color("4a4845")
const BASE_Y := 18.334

func build() -> void:
	materials(7881)
	var sport:=preload("res://game/sportsbank.gd").new(t,258)
	var f:=Transform3D(Basis(U,-.114),Vector3(-769.8,BASE_Y,53.15))
	var surf:=ShaderMaterial.new()
	surf.shader=preload("res://game/sh/stadium.gdshader")
	surf.set_shader_parameter("turf",preload("res://tex/leafy_grass_d.jpg"))
	surf.set_shader_parameter("rubber",preload("res://tex/coast_sand_01_d.jpg"))
	t.mats.stadium=surf
	var pitch:=pos(f,0,.112,0)
	t.quad("stadium",pitch*Vector3(-42.25,0,87),pitch*Vector3(42.25,0,87),
		pitch*Vector3(42.25,0,-87),pitch*Vector3(-42.25,0,-87),CHALK,Rect2(-42.25,-87,84.5,174))
	t.add_deck(pitch,84.36,89.,pitch.origin.y)
	for sign_:int in [-1,1]:
		var m:=pitch.rotated_local(U,PI if sign_<0 else 0)
		t.add_disc(m*Vector3(0,0,44.5),42.18)
		sport.goal(pos(m,0,0,48.28,-PI*.5),7.32,2.44,false)
		part(m,Vector3(42.05,-.322,0),.24,.386,89.,CEMENT,"stone")
		for i in 66:
			var end:=pos(m,0,0,44.5,PI*((i+.5)/66.-.5))
			part(end,Vector3(0,-.344,42.075),2.026,.374,.219,CEMENT,"stone")
		for side:int in [-1,1]:
			var p:=m*Vector3(side*33.387,0,48.32)
			rod(p,p+U*1.545,.025,CHALK)
			var b:=p+m.basis.x*(side*.46)
			t.quad("enamel",p+U*1.246,b+U*1.31,b+U*1.565,p+U*1.537,GOLD,Rect2(0,0,.478,.29))
			t.quad("enamel",b+U*1.31,p+U*1.246,p+U*1.537,b+U*1.565,GOLD,Rect2(0,0,.478,.29))
	for x:float in [-51.,50.22]:
		for z:float in [-73.6,72.43]:
			var p:=f*Vector3(x,0,z)
			mast(Transform3D(Basis(U,-.114+atan2(-x,-z)),t.gy(p.x,p.z)))
	stand(pos(f,-48.69,0,-.18,PI*.5))
	east(pos(f,48.395,0,-2.494,-PI*.5))
	sport.playing_field(-861.46,-71.38,1.4678,20.36,10.43,Color("3c8767"),2)
	sport.playing_field(-840.67,-69.246,1.4678,20.36,10.43,Color("377e51"),2)
	sport.tennis(Transform3D(Basis(U,1.462),t.gy(-803.45,-88.)+U*.117))
	practice(Transform3D(Basis(U,-.096),t.gy(-748,-104.5)+U*.123),sport)
	courts(sport)

func mast(m: Transform3D) -> void:
	# Open black lattice uprights, tapering to the service catwalk.
	var root:=m.origin
	part(m,-U*.827,2.115,1.311,2.115,CEMENT,"stone")
	rect(m,2.115,2.115)
	for side in 4:
		var frame:=m.rotated_local(U,PI*.5*side)
		var a:=frame*Vector3(-.829,.443,.829)
		var b:=frame*Vector3(-.463,20.,.463)
		var c:=frame*Vector3(.829,.443,.829)
		var d:=frame*Vector3(.463,20.,.463)
		rod(a,b,.055,TOWER)
		for j in 11:
			var y:=j/11.
			var yy:=(j+1)/11.
			rod(a.lerp(b,y),c.lerp(d,y),.043,TOWER)
			rod(a.lerp(b,y),c.lerp(d,yy),.038,TOWER)
			rod(a.lerp(b,yy),c.lerp(d,y),.036,TOWER)
		rod(frame*Vector3(0,17.704,.534),frame*Vector3(2.518,19.966,.969),.064,TOWER)
	part(m,U*19.946,5.074,.159,2.292,TOWER,"metal")
	for j in 5:
		part(m,Vector3((j-2)*1.162,20.078,.734),.079,3.346,.072,TOWER)
	for j in 4:
		part(m,Vector3(0,20.073+1.092*j,.714),4.734,.076,.065,TOWER)
		for k in 3:
			var light:=pos(m,(j-1.5)*1.162,20.44+1.088*k,.78).rotated_local(R,.367)
			part(light,-U*.342,.91,.808,.321,DARK,"metal")
			part(light,Vector3(0,-.283,.174),.828,.683,.053,FRAME,"lamp")
	var lamp:=SpotLight3D.new()
	lamp.light_color=Color("f7f6ec")
	lamp.spot_range=137.
	lamp.spot_angle=38.
	lamp.spot_attenuation=.66
	lamp.spot_angle_attenuation=.727
	lamp.light_volumetric_fog_energy=.075
	lamp.visible=false
	t.add_child(lamp)
	var p:=root+U*21.37+m.basis.z*1.417
	var target:=root.lerp(Vector3(-769.8,BASE_Y,53.15),.729)
	target.y=BASE_Y
	lamp.look_at_from_position(p,target)
	t.floodlights.append(lamp)

func chair() -> void:
	var f:=Transform3D.IDENTITY
	part(f,Vector3(0,.348,-.012),.441,.067,.407,Color.WHITE,"enamel")
	var back:=pos(f,0,.396,-.204).rotated_local(R,-.157)
	part(back,Vector3.ZERO,.446,.338,.055,Color.WHITE,"enamel")
	part(back,Vector3(0,.33,0),.412,.041,.067,Color.WHITE,"enamel")
	part(f,Vector3(0,0,-.044),.064,.362,.084,ZINC,"steel")

func seat_block(f: Transform3D,w: float,rows: int,row_depth: float,chair_y: float,tiers: Array,colors: Array) -> void:
	var count:=floori(w/.503)
	for k in rows:
		var xstart:=-(count-1)*.2515
		for i in count:
			var chair_pos:=pos(f,xstart+i*.503,k*chair_y,-k*row_depth)
			tiers.append(chair_pos)
			var col:=LIGHT if k%4==0 else SEAT
			colors.append(col.darkened(dice.randf_range(0,.095)))
			if not k and i==count/2:
				var p:=chair_pos.origin
				t.d.benches.append({name="Трибуна стадиона",x=p.x,z=p.z,dx=f.basis.z.x,dz=f.basis.z.z,view=0,custom=true})
	rect(pos(f,0,0,-(rows-1)*row_depth*.5),w,.424+(rows-1)*row_depth)

func stand(f: Transform3D) -> void:
	var seats:=[]
	var colors:=[]
	# The continuous low apron remains walkable. Front row seats face the pitch.
	var platform:=pos(f,0,0,.254)
	part(platform,-U*.976,133.7,1.237,10.392,CEMENT,"stone")
	t.add_deck(platform,133.7,10.392,BASE_Y+.261)
	var stem:=pos(f,0,.261,3.456)
	for j in 10:
		var y:=.319*j
		var m:=pos(stem,0,y,-.747*j)
		if j:
			part(m,Vector3(0,-y-.125,0),133.516,y+.124,.748,CEMENT,"stone")
			part(m,Vector3(0,-.071,.348),133.53,.074,.081,LIGHT,"stone")
			t.add_deck(m,133.52,.779,m.origin.y)
		for i in 13:
			if j==0:continue
			var stair:=pos(m,(i-6.)*11.,-.159,.542)
			part(stair,-U*.174,1.827,.174,.379,MARBLE,"stone")
			t.add_deck(stair,1.841,.381,stair.origin.y)
	for sector in 12:
		var group:=pos(stem,(sector-5.5)*11.,0,0)
		seat_block(group,9.335,10,.747,.319,seats,colors)
	# Steel frame bays on either side of the glazed booth.
	t.many(t.shape(chair),seats,colors,224)
	var posts:=[]
	for j in range(-6,7):
		var main:=absi(j)<2
		var m:=pos(f,j*11.,.223,0)
		posts.append(m)
		for s:int in [-1,1]:
			var p:=m*Vector3(0,0,s*4.923)
			rod(p,p+U*7.303,.119,LIGHT)
			rod(p,p+U*.751,.191,CEMENT,"stone")
			obstacle(p,.156)
		if j in [-1,1]:
			var u:=pos(m,j*.381,0,-6.14)
			part(u,Vector3(0,0,0),.423,7.648,.454,MARBLE,"stone")
			rect(u,.423,.454)
		if j<6:
			var center:=pos(m,5.5,6.897,0)
			# Central pair of bays has a taller independent roof.
			var rise:=.988 if j in [-1,0] else 0.
			var width:=13.784 if rise>0 else 11.932
			var roof:=pos(center,0,1.011+rise,-.237).rotated_local(R,-.04)
			part(roof,Vector3.ZERO,11.081,.144,width,Color("d9d7c8"),"metal")
			for s: int in [-1,1]:
				part(roof,Vector3(0,-.218,s*width*.497),11.092,.369,.156,LIGHT)
				rod(center*Vector3(-5.5,0,s*5.172),center*Vector3(5.5,0,s*5.172),.064,LIGHT)
				for k in 6:
					var v:=center*Vector3((k-3.)*1.829,0,s*5.172)
					rod(v,v+U*(.889+rise)+center.basis.x*.916,.034,CHALK)
					rod(v+U*(.889+rise)+center.basis.x*.916,v+center.basis.x*1.836,.034,CHALK)
			if j%2==0:
				part(center,Vector3(0,-.057,3.195),1.515,.067,.247,FRAME,"lamp")
				t.small_lamp(center*Vector3(0,-.277,3.195),.75)
		if not main:
			var aft:=pos(m,0,3.044,-4.413)
			part(aft,-U*3.517,10.995,3.583,.514,FOG_PANEL,"stone")
			t.rail(Town.v2(aft*Vector3(-5.5,0,0)),Town.v2(aft*Vector3(5.5,0,0)))
	t.many(t.shape(span_truss),posts,[],315)
	var booth:=pos(f,0,0,-5.641)
	part(booth,-U*.863,17.363,7.143,4.683,CEMENT,"cassette")
	rect(booth,17.363,4.683)
	for s:int in [-1,1]:
		var m:=booth.rotated_local(U,PI if s<0 else 0)
		for i in 3:
			window(pos(m,(i-1)*5.459,3.591,2.355),5.197,2.358,4,1.831,ALU)
		part(m,Vector3(0,6.157,2.364),17.928,.172,.349,LIGHT,"metal")
	part(booth,U*6.249,17.852,.191,5.17,ALU,"metal")
	doors(pos(booth,0,.16,-2.366,PI),2.139,2.544,2)
	for x in [-12.568,12.568]:
		flight(pos(f,x,0,-4.311,PI),2.253,.318,18,.173,LIGHT)
	for side:int in [-1,1]:
		var m:=pos(f,66.842*side,0,.299,side*PI*.5)
		var a:=m*Vector3(-4.113*side,3.052,.04)
		var b:=m*Vector3(3.876*side,.317,.04)
		for y: float in [.058,.496,1.046]:rod(a+U*y,b+U*y,.038,CHALK)
		for k in 9:
			var p:=a.lerp(b,k/8.)
			rod(p-U*.157,p+U*1.063,.043,FRAME)
		t.rail(Town.v2(a),Town.v2(b))

const FOG_PANEL:=Color("8b8b83")

func span_truss() -> void:
	var f:=Transform3D.IDENTITY
	for z in [-5.788,5.788]:
		rod(f*Vector3(0,6.77,z),f*Vector3(0,7.813+.04*z,z),.087,LIGHT)
	part(f,Vector3(0,6.844,0),.126,.149,11.676,LIGHT)
	for j in 9:
		var z:=j*1.287-5.781
		var a:=Vector3(0,6.89,z)
		var b:=Vector3(0,7.793+.041*z,z+.646)
		rod(a,b,.061,LIGHT)
		rod(b,a+B*1.287,.061,LIGHT)
		rod(a+U*(.961+.04*z),a+U*(1.013+.04*z)+B*1.287,.058,LIGHT)

func east(f: Transform3D) -> void:
	var seats:=[]
	var colors:=[]
	part(f,-U*1.78,97.68,2.003,3.311,ZINC,"stone")
	t.add_deck(f,97.68,3.331,f.origin.y+.223)
	for i in 8:
		var m:=pos(f,(i-3.5)*12.,.259,.646)
		seat_block(m,10.685,3,.798,.336,seats,colors)
		for j in 3:
			var support:=pos(m,0,0,-j*.798)
			part(support,-U*.098,10.852,.087+j*.336,.791,CEMENT,"stone")
		part(m,Vector3(0,1.199,-2.182),11.927,.631,.123,CHALK)
		for s:int in [-1,1]:
			var corner:=m*Vector3(s*5.86,0,-2.175)
			rod(corner-U*.292,corner+U*2.39,.062,ALU)
			rod(corner+U*2.253,corner+U*2.787+m.basis.z*3.016,.054,ZINC)
		part(pos(m,0,2.507,-.718).rotated_local(R,-.17),Vector3.ZERO,12.028,.137,3.551,LIGHT,"metal")
	t.many(t.shape(chair),seats,colors,217)

func practice(f: Transform3D,sport) -> void:
	# Open multi-sport rink at the north end, with continuous rounded boards.
	var red := Color("913237")
	var border := Color("d2c49b")
	var quarter := 3.86
	part(f,-U*.573,56.15,.571,24.126,red,"stone")
	t.add_deck(f,56.15,24.127,f.origin.y)
	ring(f.origin+U*.022,U,3.319,.046,CHALK,"paint",61,6)
	part(f,Vector3(0,0,0),.117,.027,24.151,CHALK)
	for s:int in [-1,1]:
		var m:=f.rotated_local(U,PI if s<0 else 0)
		var side:=pos(m,28.,0,0,PI*.5)
		part(side,Vector3(0,0,0),16.39,1.096,.154,CHALK,"cassette")
		part(side,Vector3(0,.01,0),16.33,.146,.208,border,"enamel")
		part(side,Vector3(0,1.084,0),16.39,.102,.197,red,"enamel")
		t.rail(Town.v2(side*Vector3(-8.193,0,0)),Town.v2(side*Vector3(8.193,0,0)))
		for k:int in [-1,1]:
			var corner:=pos(m,24.14,0,k*8.183)
			for i in 9:
				var p:=pos(corner.rotated_local(U,PI*.5-k*(i+.5)*PI/18),0,0,quarter)
				part(p,Vector3.ZERO,.701,1.108,.156,FRAME)
				part(p,U*1.072,.708,.111,.201,red,"enamel")
				t.rail(Town.v2(p.origin-p.basis.x*.364),Town.v2(p.origin+p.basis.x*.364))
			var rail:=pos(m,k*12.628,0,12.031)
			part(rail,Vector3.ZERO,23.135,1.092,.159,CHALK,"cassette")
			part(rail,U*1.078,23.172,.108,.223,red,"enamel")
			part(rail,U*.01,23.135,.146,.208,border,"enamel")
			t.rail(Town.v2(rail.origin-rail.basis.x*11.596),Town.v2(rail.origin+rail.basis.x*11.596))
			for j in 10:part(rail,Vector3((j-4.5)*2.427,.069,-.119),.061,.958,.093,ZINC)
			ring(m*Vector3(18.86,.017,k*5.744),U,3.681,.043,CHALK,"paint",53,6)
		sport.goal(pos(m,24.49,0,0),2.176,1.559)
		part(m,Vector3(24.47,0,0),.095,.021,24.097,LIGHT)
		part(m,Vector3(9.266,0,0),.198,.024,24.101,Color("557790"))

func courts(sport) -> void:
	var f:=Transform3D(Basis(U,-.15),Vector3(-855.8,18.028,3.8))
	part(f,-U*.742,19.41,.744,22.764,Color("c0a682"),"stone")
	t.add_deck(f,19.41,22.764,f.origin.y)
	for s:int in [-1,1]:
		part(f,Vector3(0,.011,s*8.948),9.143,.029,.063,LIGHT)
		part(f,Vector3(4.516*s,.012,0),.06,.029,17.92,LIGHT)
		var p:=f.origin+f.basis.x*(s*5.19)
		rod(p,p+U*2.85,.068,BLUE_POST)
		obstacle(p,.09)
		var m:=f.rotated_local(U,PI if s<0 else 0)
		sport.grid(m*Vector3(-9.581,0,11.337),m*Vector3(9.581,0,11.337))
		sport.grid(m*Vector3(-9.581,0,-11.337),m*Vector3(-9.581,0,-1.811))
		sport.grid(m*Vector3(-9.581,0,.129),m*Vector3(-9.581,0,11.337))
	for j in 11:
		var y:=2.46-j*.097
		rod(f*Vector3(-5.178,y,0),f*Vector3(5.178,y,0),.023 if j==0 else .0067,LIGHT if j==0 else DARK)
	for j in 98:
		var x:=(j-48.5)*.101
		rod(f*Vector3(x,1.47,0),f*Vector3(x,2.447,0),.0067,DARK,"paint",4,-1,false)
	t.rail(Town.v2(f*Vector3(-5.106,0,0)),Town.v2(f*Vector3(5.106,0,0)))
	# Gorodki. Painted gorod and kon lines, timber pins and a low rebound barrier.
	var m:=Transform3D(Basis(U,-.148),Vector3(-856.91,17.397,40.529))
	part(m,-U*.744,16.756,.744,31.817,Color("897f75"),"stone")
	t.add_deck(m,16.756,31.817,m.origin.y)
	var back:=pos(m,0,0,-14.941)
	part(back,Vector3.ZERO,16.632,1.414,.285,Color("674337"),"wood")
	sport.grid(back.origin-back.basis.x*8.304,back.origin+back.basis.x*8.304)
	for k in 3:
		var label:=pos(m,(k-1)*5.188,0,-8.071)
		for s:int in [-1,1]:
			part(label,Vector3(0,.002,s*1.),2.093,.012,.059,LIGHT)
			part(label,Vector3(s*1.,.002,0),.06,.012,2.095,LIGHT)
		for z in [7.481,14.7]:
			part(label,Vector3(0,.003,z),3.256,.012,.059,LIGHT)
			for s: int in [-1,1]:part(label,Vector3(1.628*s,.003,z+1.123),.055,.012,2.298,LIGHT)
		for j in 4:
			var corner:=label.rotated_local(U,j*PI*.5)
			var p:=corner*Vector3(.171,.034,.17)
			rod(p,p+corner.basis.x*.207,.031,HONEY,"wood")
		rod(label.origin,label.origin+U*.2,.032,WOOD,"post")
	for s:int in [-1,1]:
		var a:=m*Vector3(s*8.193,0,-14.898)
		var b:=m*Vector3(s*8.193,0,-1.43)
		sport.grid(a,b)
		var canopy:=pos(m,s*7.143,0,9.245,-s*PI*.5)
		for v:int in [-1,1]:
			var p:=canopy*Vector3(v*2.,0,0)
			rod(p,p+U*2.838,.052,ZINC)
			obstacle(p,.068)
		for j in 9:
			var pitch:=(j-4.)*.144
			var arch:=pos(canopy,0,.997,0).rotated_local(R,pitch)
			part(arch,U*1.795,4.701,.092,.288,Color("a83f37"),"metal")
		t.d.benches.append({name="У городошной площадки",x=canopy.origin.x,z=canopy.origin.z,
			dx=canopy.basis.z.x,dz=canopy.basis.z.z,view=0})

const BLUE_POST:=Color("387aba")
