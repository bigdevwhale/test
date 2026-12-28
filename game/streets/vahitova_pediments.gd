extends "res://game/streets/vahitova_bank.gd"
## Southern Shashina. The older two-storey houses alternate between
## long frontages and turned ends. Local +Z points away from the stairs.

# Plaster, accent render, plinth, front side, plinth course, convex bay,
# pediment and its horizontal centre on that side. 42 and 60 turn corners.
const SH_WINGS := {
	"sh39":["e7cfb9","d9a080","9c6452",0,.66,0.,0.,0.],
	"sh40":["e4ded0","81bcaf","82705c",0,.53,0.,0.,0.],
	"sh42":["e4c4a4","d7a07e","825349",2,.78,0.,0.,0.],
	"sh44":["e1d3a6","dabd94","813f39",0,.82,0.,6.15,9.12],
	"sh47":["eccba6","da9972","953a31",0,.98,0.,0.,0.],
	"sh50":["d5a683","dfb397","81463f",0,.78,0.,0.,0.],
	"sh52":["ddaa91","e9c2a8","815448",3,.93,0.,0.,0.],
	"sh56":["e0bd88","e8d1a1","894831",2,.87,0.,0.,0.],
	"sh58":["e6d3ad","dbbf94","954539",0,.86,0.,0.,0.],
	"sh60":["db9d7e","e9b08c","843936",0,1.08,4.14,9.87,-4.76],
	"sh64":["e1d2b8","ece0cc","7f3835",0,.88,0.,9.48,-.83],
	"sh66":["ded1bb","ecded2","813732",3,.91,0.,0.,0.],
	"sh70":["dfd2b8","c3ab8d","783e35",2,1.05,0.,0.,0.],
	"sh72":["e6ddc9","eee8da","823f38",0,1.55,0.,9.9,-1.2],
	"sh74":["e4d7c6","eee3d7","78635c",3,.45,0.,0.,0.],
}

# The balcony colours and positions are different even on the two
# nearly identical gables of 64 and 72. x is measured on the visible face.
const SH_PORCHES := {
	"sh42":[[-2.61,2.38,"c6b7a5","aluminium"],[4.73,2.26,"888272","closed"]],
	"sh44":[[-8.26,3.19,"8c5749","closed"],[9.12,3.26,"355da0","closed"]],
	"sh47":[[-10.21,3.21,"e8e0cb","rail_full"],[-2.69,2.92,"bfb7a5","aluminium"],
		[5.46,2.87,"e5d7c4","closed"],[11.57,2.75,"9c6443","aluminium"]],
	"sh52":[[2.62,2.61,"ddd8c9","closed"]],
	"sh64":[[-10.62,3.27,"7e342d","closed"],[-2.74,3.71,"853637","closed"],
		[1.08,3.65,"7e342d","closed"]],
	"sh66":[[-2.19,2.87,"c3b79e","aluminium"]],
	"sh70":[[.05,3.49,"988673","aluminium"]],
	"sh72":[[-10.01,3.18,"6a6960","aluminium"],[-3.7,3.6,"e6daca","closed"],
		[.75,4.5,"e3d8c6","closed"],[8.05,2.6,"5f6a66","aluminium"]],
	"sh74":[[-.94,3.36,"e3d3bd","closed"]],
}

func _sh_side(normal: Vector3) -> int:
	if absf(normal.z)>absf(normal.x):return 0 if normal.z>0 else 1
	return 3 if normal.x>0 else 2

func _sh_vent(f: Transform3D,x: float,y: float,colour: Color) -> void:
	var a := pos(f,x,y,.183)
	var previous := Vector3.ZERO
	for i in 17:
		var q := Vector3(sin(TAU*i/16.),cos(TAU*i/16.),0.)*.379
		if i>0:
			t.quad("enamel",a.origin,a*previous,a*q,a.origin,SLATE,Rect2(0,0,.4,.4))
			t.quad("enamel",a.origin,a*q,a*previous,a.origin,SLATE,Rect2(0,0,.4,.4))
			rod(a*previous,a*q,.057,colour,"plaster",6)
		previous=q
	for i in 5:
		var v := -.232+i*.116
		part(a,Vector3(0,v,.028),sqrt(.351*.351-v*v)*2.,.041,.086,colour,"metal")

func _sh_bay(g: Transform3D,width: float,base: float,fh: float,colour: Color) -> void:
	# Two bevelled returns, a pair of tall windows and a shallow metal cap.
	var side := width*.214
	var front := width-2.*side
	var depth := .808
	var bevel := hypot2(side,depth)
	var angle := atan2(depth,side)
	for i in 3:
		var j := float(i-1)
		var parent := pos(g,j*(front+side)*.5,0,depth if i==1 else depth*.5,j*angle)
		var w := front if i==1 else bevel
		var win := w-.352 if i!=1 else minf(w-.56,1.69)
		watertable(parent,w,base,Color("824338"))
		for k in 2:
			var y := base+k*fh
			opening(parent,-w*.5,w*.5,y,y+fh,.0,y+.713,win,1.741,colour,"plaster")
			part(parent,Vector3(0,y+.493,.032),w+.102,.173,.224,colour.lightened(.11))
			part(parent,Vector3(0,y+fh-.144,.028),w+.111,.106,.217,colour.lightened(.123))
	part(g,Vector3(0,base+fh*2.-.114,.446),width+.314,.177,1.17,Color("795644"),"metal")
	rect(pos(g,0,0,.405),width-.16,.756)

func _sh_low_door(f: Transform3D,u: float,colour: Color) -> void:
	entry(pos(f,u,.008,.072),2.11,colour,3,1.099,SLATE,false,.0,false,1.29)
	part(f,Vector3(u-.94,1.641,.11),.298,.402,.125,Color("49677e"),"enamel")

func _sh_low_face(b: Dictionary,f: Transform3D,g: Transform3D,w: float,side: int) -> void:
	var key: String = b.ks
	var desc: Array = SH_WINGS[key]
	var mid := f.affine_inverse()*g.origin
	var colour := Color(desc[0])
	var trim := Color(desc[1])
	var base: float = desc[4]
	var count := int(b.lv)
	var fh: float = {"sh40":3.277,"sh74":2.8}.get(key,3.121)
	var top := base+count*fh
	var center: float = desc[7]
	var main := side==int(desc[3])
	var aperture := main and (key!="sh60" or mid.z>14.)
	var slots := []
	if key=="sh74":_sh_basement(g,w,base,colour,side)
	else:watertable(g,w,base,Color(desc[2]))
	if key=="sh72" and main:
		_sh_face_72(b,g,w,base,fh,colour,trim)
		return
	if aperture:
		for a: Array in SH_PORCHES.get(key,[]):
			if absf(a[0])+a[1]*.5<w*.5+.11:slots.append([a[0],a[1],"bal",a[2],a[3]])
		if desc[5]>0:slots.append([center,desc[5],"bay"])
		if key=="sh39" or key=="sh50":
			for s: float in [-1.,1.]:
				slots.append([s*w*.253,2.64,"accent"])
		if key=="sh40":
			for u: float in [-18.18,-.07,24.38]:slots.append([u,2.883,"shop"])
		if key=="sh44":slots.append([-2.28,2.827,"shop"])
		if key=="sh56":slots.append([-1.07,2.743,"shop"])
	if side==1:
		for u: float in b.ks_doors:
			var xx := mid.x-u
			if absf(xx)>w*.5-1.071:continue
			slots.append([xx,2.443,"stair"])
		if key=="sh60" and mid.z>3.9:
			for u: float in [-1.6,6.5]:slots.append([mid.x-u,2.451,"stair"])
	if key=="sh60" and side==3 and mid.x< -3.2 and w>16.:
		slots.append([mid.z+12.42,2.48,"stair"])
	var bays := _slot_plan(w,slots,3.419 if not aperture or w>14.1 else 3.72)
	for i in bays.size():
		var bay: Array=bays[i]
		var l: float=bay[0]
		var r: float=bay[1]
		var x: float=bay[2]
		var tag: String=bay[3]
		var width := minf(1.528 if i%3 else 1.727,2.*minf(r-x,x-l)-.453)
		if tag=="stair":
			_sh_low_door(g,x,Color(b.roof))
		if i%2==0 and base>.623 and tag not in ["stair","shop","bay"]:
			grating(g,x,base-.341)
		var wall := colour
		if aperture and key in ["sh39","sh47","sh52","sh60"] and i%2==1:wall=trim
		if tag=="accent" or (key=="sh40" and i%2==0):wall=trim
		if tag=="bay":
			plane(g,l,r,base,top,colour)
			_sh_bay(pos(g,x,0,.011),r-l,base,fh,trim)
			continue
		for j in count:
			var y := base+fh*j
			var sill := y+.708
			var ground_shop := j==0 and (tag in ["shop","stair"] or (key=="sh42" and side==1 and mid.z< -9.))
			if ground_shop or tag=="blank" or width<.91:
				plane(g,l,r,y,y+fh,wall)
				continue
			if tag=="bal" and j==1:
				plane(g,l,r,y,y+fh,wall)
				var tint := Color("9c8b7b")
				var kind := "aluminium"
				for item: Array in SH_PORCHES.get(key,[]):
					if absf(item[0]-x)<.041:
						tint=Color(item[2])
						kind=item[3]
				balcony(pos(g,x,y+.05,.017),r-l-.061,tint,kind,true,.893,fh)
				continue
			var accent := wall
			if key=="sh40" and j==0:
				accent=trim
				width=minf(r-l-.477,2.347)
				sill=y+.461
			if tag=="stair":sill=y+.143
			opening(g,l,r,y,y+fh,x,sill,width,1.716,accent,"plaster",0 if width<1.86 else 2)
			if key=="sh40" and aperture:
				if j==0:
					_sh_lintel(pos(g,x,sill+1.716,.029),width+.16,CREAM)
					for s: int in [-1,1]:
						part(g,Vector3(x+s*(width*.5+.064),sill-.071,.061),.15,1.86,.163,CREAM)
				elif i%4==1:
					part(g,Vector3(x,y+.488,.288),2.037,.123,.656,Color("827b70"),"stone")
					balcony(pos(g,x,y+.377,.021),1.986,GRAPHITE,"open",j==count-1,.527,2.84)
			if key=="sh66" and j==0 and aperture:bars(pos(g,x,sill,0),width,1.716)
			if key=="sh70" and aperture and (i+j)%3==1:
				# Small irregular remnants of the older ochre coat.
				for k in 7:
					var v := y+.35+.081*k
					part(g,Vector3(l+.174+.051*sin(k*2.39),v,.021),.12+.071*(k%3),.119,.043,trim,"plaster")
	for j in range(1,count):
		var length_ := w+.131
		part(g,Vector3(0,base+fh*j-.07,.043),length_,.134,.124,trim.lightened(.084))
	if main and desc[6]>0. and (key!="sh60" or aperture):
		pediment(pos(g,center,top-.006,.241),desc[6],2.113,3.91,colour,Color(b.roof))
		_sh_vent(g,center,top+.641,trim)
	if main and w>(16. if key=="sh60" else 9.):
		porch_marker(g,"ШАШИНА",b.number,w*.5-.916,2.716,.132)
	for s: int in [-1,1]:
		if w>6.21 and not(key=="sh74" and side==3):downpipe(g,(w*.5-.159)*s,top+.14)
	cornice(g,w,top,colour.lightened(.068),key in ["sh39","sh44","sh60"])
	if w>16. and side==1:gas_pipe(g,w,2.838)

## Front of no. 72 as on ks_sh72: ten small windows below, four windows and
## the loggias above, a moulded band between the storeys. Places are measured
## on the picture between both corners of the wall.
func _sh_face_72(b: Dictionary,g: Transform3D,w: float,base: float,fh: float,colour: Color,trim: Color) -> void:
	var roof_ := Color(b.roof)
	var top := base+fh*2.
	var rows := [[-12.1,-9.1,-6.3,-3.7,-1.9,.35,2.3,4.95,8.2,11.05],[-12.9,-6.45,4.95,11.4]]
	for j in 2:
		var y := base+fh*j
		var cells := []
		for x: float in rows[j]:cells.append([x,.95 if j==0 else 1.1,[]])
		if j==1:
			for a: Array in SH_PORCHES.sh72:cells.append([a[0],a[1],a])
			cells.sort_custom(func(p,q):return p[0]<q[0])
		var left := -w*.5
		for i in cells.size():
			var q: Array = cells[i]
			var right := w*.5
			if i+1<cells.size():
				var n: Array = cells[i+1]
				right=(q[0]+q[1]*.5+n[0]-n[1]*.5)*.5
			if q[2].is_empty():opening(g,left,right,y,y+fh,q[0],y+.78,q[1],1.42,colour,"plaster",0)
			else:
				plane(g,left,right,y,y+fh,colour)
				balcony(pos(g,q[0],y+.05,.017),q[1]-.06,Color(q[2][2]),q[2][3],true,.893,fh)
			left=right
	part(g,Vector3(0,base+fh-.24,.07),w+.2,.2,.2,trim.lightened(.05))
	part(g,Vector3(0,base+fh-.04,.12),w+.3,.09,.32,trim.lightened(.1))
	pediment(pos(g,-1.2,top-.006,.3),9.9,2.95,7.2,colour,roof_)
	_sh_vent(g,-1.33,top+1.02,trim)
	porch_marker(g,"ШАШИНА",b.number,w*.5-.916,2.716,.132)
	for s: int in [-1,1]:downpipe(g,(w*.5-.159)*s,top+.14)
	cornice(g,w,top,colour.lightened(.068),false)


## Hipped roof of no. 74: wide brown eaves seen from below and louvred dormers
## on the south slope (ks_sh74, the overhead picture has both).
func _sh_roof_74(f: Transform3D,w: float,d: float,top: float,tint: Color) -> void:
	var eave := .95
	var rise := 2.7
	roof(f,w,d,top+.06,rise,tint,true,MILK,eave)
	var brown := Color("5d4338")
	for side in 4:
		var g := frame_at(f,w,d,side)
		var l := (w if side<2 else d)*.5
		var a := g*Vector3(-l-eave,top,eave)
		var b := g*Vector3(l+eave,top,eave)
		var c := g*Vector3(l,top,-.05)
		var e := g*Vector3(-l,top,-.05)
		t.quad("planks",e,c,b,a,brown,Rect2(0,0,l*2.,1.))
		t.quad("planks",a,b,c,e,brown,Rect2(0,0,l*2.,1.))
		part(g,Vector3(0,top-.1,eave),l*2.+eave*2.,.22,.05,brown.lightened(.06),"planks")
	# Two on the south, one towards the avenue.
	for at: Array in [[0,-8.,d],[0,8.,d],[3,0.,w]]:
		var face_ := frame_at(f,w,d,at[0])
		var g := pos(face_,at[1],top+(eave+1.6)/(d*.5+eave)*rise+.2,-1.6)
		part(g,Vector3(0,0,-1.1),2.3,1.15,2.2,Color("6d5145"),"planks")
		for k in 5:part(g,Vector3(0,.2+k*.17,.03),1.5,.05,.06,Color("8b7468"),"planks")
		pediment(pos(g,0,1.12,.12),2.7,.75,3.4,Color("6d5145"),tint)


## No. 74: the ground falls a storey towards the avenue. White shop storey with
## a grey plinth and a dark band, measured on av_s1140n0 and ks_sh74.
func _sh_basement(g: Transform3D,w: float,base: float,colour: Color,side: int) -> void:
	var low := -2.7
	part(g,Vector3(0,low-1.6,.02),w+.06,2.05,.1,Color("75756c"),"stone")
	if side==3:
		opening(g,-w*.5,-3.2,low+.45,-.1,-4.7,low+1.,.95,1.15,colour,"plaster",0)
		plane(g,-3.2,1.3,low+.45,-.1,colour)
		opening(g,1.3,w*.5,low+.45,-.1,2.7,low+.75,1.5,1.4,colour,"plaster",0)
	else:plane(g,-w*.5,w*.5,low+.45,-.1,colour)
	part(g,Vector3(0,-.12,.05),w+.14,.62,.14,Color("4a2f3c"),"cassette")
	plane(g,-w*.5,w*.5,-.1,base,colour)


func _sh_lintel(f: Transform3D,width: float,tint: Color) -> void:
	for i in 12:
		var s := float(i)/6.-1.
		var e := float(i+1)/6.-1.
		var a := f*Vector3(width*s*.5,.312*(1.-s*s),0)
		var b := f*Vector3(width*e*.5,.312*(1.-e*e),0)
		t.quad("plaster",a,b,b+U*.129,a+U*.129,tint,Rect2(0,0,.2,.13))
		rod(a+U*.142,b+U*.142,.047,tint.lightened(.151),"plaster",7)

func _sh_low(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var p := outline(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var a := frame_at(f,w,d,0)
	var colour := Color(SH_WINGS[key][0])
	var roof_tint := Color(b.roof)
	var fh: float = {"sh40":3.277,"sh74":2.8}.get(key,3.121)
	var top := float(SH_WINGS[key][4])+fh*int(b.lv)
	t.block(p)
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var side := _sh_side(f.basis.inverse()*g.basis.z)
		_sh_low_face(b,f,g,face[1],side)
	if key=="sh74":_sh_roof_74(f,w,d,top,Color("8c4a3e"))
	elif b.poly.is_empty():
		roof(f,w,d,top,{"sh40":2.351,"sh72":2.9}.get(key,1.916),roof_tint,true,colour,.78 if key=="sh72" else .469)
	else:
		t.poly_hip(p,b.y+top,roof_tint,b.rect)
	for chimney: Array in _sh_flues(key,w,d):
		var stack := pos(f,chimney[0],top+(1.35 if key in ["sh72","sh74"] else .554),chimney[1])
		part(stack,Vector3.ZERO,1.103,2.715,.812,Color("983b39"),"sov_folded")
		part(stack,U*2.628,1.2,.128,.93,Color("733c37"),"metal")
	match key:
		"sh39":
			barrier(f,-14.45,-6.14,10.76,"barrier")
			barrier(f,-3.86,14.61,10.76,"barrier")
			plant(f,-10.51,7.69,1.39,.69)
			plant(f,11.31,7.86,.98,.69)
		"sh40":
			for u: float in [-18.18,-.07,24.38]:
				entry(pos(a,u,0,.048),2.712,Color("80827a"),2,1.879,IVORY,true,.0,true,1.52)
			inscription(pos(a,17.4,3.11,.219),"ПОРТ",3.46,.519,Color("962e36"))
			inscription(pos(a,21.21,3.11,.221),"МАРКЕТ",3.6,.483,Color("2a509c"))
			ball(a*Vector3(19.28,3.149,.194),Vector3(.34,.34,.12),Color("2b5990"),"enamel",9)
			part(a,Vector3(19.28,3.061,.311),.397,.151,.052,IVORY,"enamel")
			shop_strip(pos(a,-2.62,3.1,.176),8.431,.646,"ТОВАРЫ ДЛЯ ПРАЗДНИКА",Color("a43e55"),IVORY)
			for i in 7:plant(f,-12.1+2.068*i,24.35,1.16,.779)
		"sh42":
			var turn := pos(f,-11.742,0,-10.929,PI)
			part(turn,Vector3(0,-.294,.047),10.137,3.445,.171,Color("ba9e83"),"cassette")
			for q in 2:
				var u := -2.104+4.357*q
				window(pos(turn,u-1.11,.779,.177),1.81,1.946,2,1.417)
				doors(pos(turn,u+.731,.313,.163),1.634,2.381,2,SLATE,.39,1.88)
				flight(pos(turn,u+.702,0,.072),2.226,1.64,2,.157,TAUPE)
			awning(turn,10.326,2.38,2.899,Color("937d6d"),true,true,.235)
			shop_strip(pos(turn,-2.17,3.111,.221),5.24,.553,"МЕБЕЛЬ",LEAF,CREAM)
			var gable := pos(f,1.684,0,-7.76,PI)
			pediment(pos(gable,0,top-.011,.242),9.521,2.227,4.27,colour,roof_tint)
			_sh_vent(gable,0,top+.73,CREAM)
			_sh_bay(gable,3.317,.78,fh,colour)
		"sh44":
			entry(pos(a,-2.281,0,.066),2.437,Color("784439"),3,1.224,SLATE)
			part(a,Vector3(2.12,2.72,.126),4.63,.678,.127,Color("23527f"),"enamel")
			for i in 3:
				part(a,Vector3(2.14,2.858+.147*i,.191),3.49-.271*i,.053,.041,MILK)
			for s: float in [-1.,1.]:plant(f,s*13.642,7.38,.79,.611)
		"sh47":
			plant(f,-9.41,7.11,.962,.766)
			plant(f,11.31,7.04,1.035,.681)
			ac(pos(a,2.142,4.612,.042))
		"sh50":
			barrier(f,-8.13,8.31,10.73,"barrier")
		"sh56":
			var g := frame_at(f,w,d,2)
			entry(pos(g,-1.07,0,.032),2.622,Color("525555"),3,1.418,SLATE)
			shop_strip(pos(g,-2.02,3.024,.179),3.989,.526,"ДАЧНИК",LEAF,IVORY)
		"sh60":
			var g := pos(f,-8.987,0,-15.473,PI)
			_storefront(g,-.45,7.46,"КРАСНОЕ & БЕЛОЕ",Color("ae312b"),.614,3.12)
		"sh74":
			# The shop storey lies below the floor of the flats, 2.7 m.
			var g := pos(frame_at(f,w,d,3),0,-2.7,0)
			doors(pos(g,-1.75,.12,.1),1.5,2.1,2,Color("7d6a4a"),.3,2.)
			part(g,Vector3(-1.75,-.2,.75),2.3,.32,1.5,Color("8d8a83"),"stone")
			awning(pos(g,-1.75,0,0),2.7,1.25,2.36,Color("5b4a45"),true,true,.2)
			shop_strip(pos(g,1.1,2.72,.14),2.3,.4,"АВОКАДО",Color("627438"),CREAM)
			ac(pos(g,-.2,3.35,.058))
	pollards(b)

func _sh_flues(key: String,w: float,d: float) -> Array:
	match key:
		"sh42":return [[5.3,-1.7],[-12.48,.63]]
		"sh52":return [[-9.62,1.44],[8.46,-.33]]
		"sh56":return [[-12.31,1.02],[10.61,2.04]]
		"sh60":return [[-8.98,-6.31],[-8.23,9.33],[8.11,9.63]]
	var n := 3 if key=="sh40" else 2
	var stacks := []
	for i in n:stacks.append([w*((i+.5)/n-.5),d*.096])
	return stacks
