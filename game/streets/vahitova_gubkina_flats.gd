extends "res://game/streets/vahitova_gubkina_fire.gd"
## Cladding, opening and balcony schedules on the way from Agadullina to
## the schools. An axis in each wall's local coordinates is a bay centre.
## Repeated sash bars and relief panels use one shared instance mesh.
const GU_FLATS := {
	"na10":["d4d7d2","475d6b","ks_precast",.733,"НАБЕРЕЖНАЯ","10","2974ab"],
	"sc9":["bbb8b1","2b5193","ks_precast",.942,"ШКОЛЬНАЯ","9","963742"],
	"sc4":["c5bfb3","593b36","ks_precast",.827,"ШКОЛЬНАЯ","4","316493"],
	"ag3":["dda648","485056","plaster",.855,"АГАДУЛЛИНА","3","526b86"],
	"ag15":["dccdbb","53483d","cassette",.681,"АГАДУЛЛИНА","15","806458"],
	"ag17":["a45b48","734132","brick",.747,"АГАДУЛЛИНА","17","805249"],
	"ag19":["a25745","754034","brick",.738,"АГАДУЛЛИНА","19","794233"],
	"ag21":["ded6bb","63716b","plaster",.893,"АГАДУЛЛИНА","21","186297"],
	"ag21a":["a5533c","68493d","brick",.625,"АГАДУЛЛИНА","21А","5f4942"],
	"sh84":["e1ccac","6c5a50","plaster",.851,"ШАШИНА","84","a64338"],
	"to12":["dfdbd1","777474","plaster",1.236,"ТОЛСТОГО","12","975039"],
	"st1":["bcb6af","62544c","ks_precast",.941,"СТАДИОННЫЙ","1","784533"],
	"st3":["bbb9b0","564841","ks_precast",.965,"СТАДИОННЫЙ","3","29548c"],
}

func _prototype(key: String) -> void:
	var f := Transform3D.IDENTITY
	if key=="gu_blue_tile":
		# Two courses of blue faceted relief below the sliding panes.
		# Keep the ridges on the actual mesh for raking sunlight.
		for row in 2:
			for i in 12:
				var p := Vector3((i-5.5)*.51,.252+.441*row,0)
				var points := [p-R*.25,p+U*.217,p+R*.25,p-U*.217]
				var middle := p+Vector3(.0,.017,.092)
				for j in 4:
					var c := Color(["afcee1","b3d5e0","87b3d1","799ebc"][j])
					t.quad("stone",points[(j+1)%4],points[j],middle,middle,c,Rect2(.0,.0,.35,.32))
	elif key=="gu_pleats":
		for i in 20:
			var x := (i-9.5)*.299
			part(f,Vector3(x,.043,.013),.116,.821,.092,Color("d4d1bd"),"stone")
	elif key=="gu_white_sash" or key=="gu_steel_sash":
		var tint := IVORY if key=="gu_white_sash" else PEWTER
		for i in 7:
			part(f,Vector3(i-3.,0,.017),.062 if i%3 else .095,1.655,.076,tint,"enamel")
		for y in [.0,1.612]:part(f,Vector3(.0,y,.024),6.066,.061,.089,tint,"enamel")
		part(f,Vector3(0,-.031,.066),6.08,.054,.226,tint,"enamel")
		if key=="gu_steel_sash":
			part(f,Vector3(0,1.191,.019),6.001,.042,.062,tint,"enamel")
	elif key=="gu_four_sash":
		for i in 5:part(f,Vector3(i-2.,0,.017),.064,1.675,.075,MILK,"enamel")
		for y in [.0,1.612]:part(f,Vector3(0,y,.031),4.115,.063,.071,MILK,"enamel")
		part(f,Vector3(0,-.043,.093),4.113,.065,.254,IVORY,"enamel")
	elif key=="gu_lancet":
		# Light and dark alternating facets on the older school-quarter
		# balcony spandrels. One metre wide group repeated in a row.
		for row in 2:
			for i in 8:
				var c := Vector3((i-3.5)*.421,.235+row*.431,.0)
				var pts := [c+R*.208,c+U*.21,c-R*.208,c-U*.21]
				for j in 4:
					t.quad("stone",pts[j],pts[(j+1)%4],c+Vector3.BACK*.118,c+Vector3.BACK*.118,
						[PUTTY,MILK,CONCRETE,IVORY][j],Rect2(.0,.0,.29,.26))
	else:super._prototype(key)

func _gu_stack(g: Transform3D,key: String,span: float,colour: Color,code: String,
		low: int,n: int,base: float,fh: float) -> void:
	var depth := 1.174
	match key:
		"st3","sc9","sc4":depth=.841
		"st1":depth=.676
		"ag17","ag19","ag21a":depth=.994
		"to12":depth=1.462
		"sh84":depth=1.331
	var y0 := base+fh*low
	var top := base+fh*n
	var h := top-y0
	var left := -.5*span
	if low==0:
		rect(pos(g,.0,.0,depth*.43),span-.131,depth*.889)
		if key=="to12":
			# Narrow basement vents are set between the projecting piers.
			for s: float in [-1.,1.]:
				part(g,Vector3(s*(span*.5-.274),-2.6,.5*depth),.498,y0+2.6,depth,GU_LIGHT,"plaster")
			part(g,Vector3(0,-1.05,.033),span-.13,y0+1.05,.17,SMOKE,"stone")
			grating(g,0,.59,1.226,.466)
		else:
			part(g,Vector3(0,-2.14,depth*.474),span-.13,y0+2.23,depth*.935,Color(GU_FLATS[key][1]),"stone")
	var posts := colour
	if key in ["st3","sc4","sc9","st1","ag21"]:posts=PUTTY
	if key in ["ag17","ag19","ag21a"]:posts=Color("a4563e")
	var encased := key in ["to12","sh84","ag3","na10","ag21"]
	for s: float in [-1.,1.]:
		var x := (left+.064)*s
		part(g,Vector3(x,y0,depth*.493),.16,h,depth+.07,posts,"stone" if not encased else "plaster")
		part(g,Vector3(x,y0-.026,depth+.021),.178,h+.129,.107,posts.lightened(.06),"enamel")
	var ww := span-.278
	var pane_h := fh-1.159
	var bottom := pos(g,0,y0,depth)
	if not low:
		part(bottom,Vector3(0,-.087,-.437*depth),span+.046,.161,depth+.174,PUTTY,"stone")
	for j in range(low,n):
		var screen := pos(g,.0,base+fh*j,depth)
		var pattern := code[(j-low)%code.length()]
		var tint := colour
		match pattern:
			"W":tint=Color("deddd5")
			"R":
				if key=="to12":tint=Color("b3462c")
			"B":tint=Color("3058a7")
			"D":tint=Color("527572")
			"K":tint=Color("755648")
			"A":tint=ALU
			"S":tint=Color("87929a")
			"M":tint=Color("acd1e5")
			"Y":tint=Color("ca9b40") if j<3 else IVORY
			"O":tint=Color("d38765") if j<3 else Color("b3462c")
		var mat := "plaster" if pattern in ["R","M","Y","O","P","L"] else "sov_folded"
		part(screen,Vector3(0,-.034,-depth*.487),span+.046,.151,depth+.156,PUTTY,"stone")
		part(screen,Vector3(0,.109,-.036),ww,.931,.119,tint,mat)
		part(screen,Vector3(0,.998,.029),ww+.029,.063,.144,tint.lightened(.075),"enamel")
		if pattern=="M":
			add_part("gu_blue_tile",pos(screen,0,.106,.026).scaled_local(Vector3(ww/6.12,1,1)))
		elif pattern=="P":
			add_part("gu_pleats",pos(screen,0,.097,.023).scaled_local(Vector3(ww/6.01,1,1)))
		elif pattern=="L":
			add_part("gu_lancet",pos(screen,0,.12,.028).scaled_local(Vector3(ww/3.38,1,1)))
		var win := pos(screen,.0,1.04,-.086)
		if key in ["to12","sh84"]:
			for sign_: float in [-1.,1.]:
				part(win,Vector3(sign_*(ww*.5-.127),0,.074),.259,pane_h+.11,.111,tint,"plaster")
			part(win,Vector3(0,pane_h-.075,.077),ww,.244,.134,tint,"plaster")
			glass(win,ww-.448,pane_h,1.)
			add_part("gu_four_sash",pos(win,.0,.0,.085).scaled_local(Vector3((ww-.543)*.25,(pane_h-.089)/1.652,1)))
		else:
			if ww>4.3:
				# Glazing spans two rooms with independently lit interiors.
				for sign_: float in [-1.,1.]:glass(pos(win,sign_*ww*.25,.0,.0),ww*.502,pane_h,1.)
				var old := pattern in ["A","S","K","D"] or (pattern=="L" and j%2)
				add_part("gu_steel_sash" if old else "gu_white_sash",pos(win,0,0,.031).scaled_local(Vector3(ww/6.,pane_h/1.65,1)))
			else:
				glass(win,ww,pane_h,1.)
				add_part("gu_four_sash",pos(win,0,0,.021).scaled_local(Vector3(ww*.25,pane_h/1.65,1)))
		part(screen,Vector3(.0,fh-.132,-.023),ww,.149,.158,tint,"enamel")
	part(g,Vector3(.0,top-.041,depth*.5),span+.102,.143,depth+.238,COPING,"metal")

func _gu_flat_entry(g: Transform3D,key: String,c: Color) -> void:
	var f := pos(g,0,.0,.129)
	if key in ["na10","ag21","ag3","ag21a"]:
		# Sloping blue hoods above solid paired steel doors.
		flight(f,2.573,1.191,2,.149,TAUPE,false)
		part(f,Vector3(.0,.278,.044),1.838,2.351,.145,GU_STONE,"enamel")
		for s: float in [-1.,1.]:
			part(f,Vector3(.426*s,.307,.136),.824,2.254,.083,c.darkened(.21),"enamel")
			part(f,Vector3(.146*s,1.19,.196),.047,.426,.094,ALU,"steel")
			rod(f*Vector3(1.194*s,1.891,.064),f*Vector3(1.194*s,2.533,1.46),.038,SLATE,"steel",7)
		var canopy := pos(f,0,2.876,.81)
		canopy.basis=canopy.basis.rotated(g.basis.x,.334)
		part(canopy,Vector3(.0,-.106,.013),2.79,.154,1.789,c,"sov_folded")
		part(canopy,Vector3(.0,-.134,.885),2.839,.151,.105,c.lightened(.1),"enamel")
		entry_light(f,.0,2.636,1.)
		part(f,Vector3(.584,1.932,.221),.351,.183,.034,GU_LIGHT,"enamel")
		add_part("service",pos(f,-1.084,1.368,.09))
	else:
		_friendship_entry(f,c)
		if key in ["sc4","sc9"]:
			part(f,Vector3(-1.247,.0,.035),.52,2.412,.123,Color("1e9189"),"metal")
			part(f,Vector3(.0,2.958,1.591),2.791,.266,.147,c,"sov_folded")
			for s in [-1,1]:part(f,Vector3(s*1.336,2.921,.86),.062,.279,1.496,c,"sov_folded")

func _gu_flat_face(b: Dictionary,g: Transform3D,w: float,axes: Array,step: float,
		marker_x: float = INF,gas := false) -> void:
	var n := int(b.lv)
	var key: String = b.ks
	var desc: Array = GU_FLATS[key]
	var base: float = desc[3]
	var mat: String=desc[2]
	var colour := Color(desc[0])
	var h := base+n*FLAT_H
	watertable(g,w,base,Color(desc[1]))
	if gas:
		gas_pipe(g,w,3.376,1 if w>16. else 0)
	if is_finite(marker_x):porch_marker(g,desc[4],desc[5],marker_x,3.577)
	var slots := _slot_plan(w,axes,step)
	for i in slots.size():
		var a: Array = slots[i]
		var l: float = a[0]
		var r: float = a[1]
		var u: float = a[2]
		var type_: String=a[3]
		var door := type_=="door"
		var gallery := type_.begins_with("+") or type_.begins_with("~")
		var stagger := type_=="slit"
		var blank := type_=="blank"
		var ww := minf(1.974 if i%3==1 else 1.476,r-l-.468)
		if door:
			_gu_flat_entry(pos(g,u,0,.021),key,Color(desc[6]))
		if gallery:
			var low := 0 if type_[0]=="+" else 1
			var tint := colour
			if key=="sh84":tint=Color("ac4938")
			_gu_stack(pos(g,(l+r)*.5,.0,.0),key,r-l-.028,tint,type_.substr(1),low,n,base,FLAT_H)
		elif not door and i%3==1:grating(g,u,base-.456)
		for j in n:
			var y := base+j*FLAT_H
			var c := colour
			var type_mat := mat
			match key:
				"ag3":
					if j>=4 or (j==3 and i%4==1):c=Color("dfdcd2")
				"na10":
					if door:c=Color("dfa860")
				"sh84":
					c=Color("e3cb98" if j<3 else "e5dfc9")
				"to12":
					c=Color("d4a985" if i%5==1 else ("e2ddcf" if i%2 else "c3b9c9"))
				"st1":
					if j and type_=="red":
						c=Color("a7553d")
						type_mat="brick"
				"st3":
					if stagger and not j%2:c=Color("9b6144")
				"ag15":
					if stagger or i%3==0:c=Color("bd9b7a")
			if door:
				if j==0:
					plane(g,l,r,y,y+FLAT_H,c,type_mat)
				else:
					opening(g,l,r,y,y+FLAT_H,u,y+.211,1.621 if key=="na10" else 1.338,
						.679 if key in ["sh84","na10"] else 1.255,c,type_mat,0)
			elif blank or ww<.88 or (gallery and (j>0 or type_[0]=="+")):
				plane(g,l,r,y,y+FLAT_H,c,type_mat)
			else:
				if stagger:
					ww=minf(ww,.824 if key=="sh84" else 1.096)
				if gallery:ww=2.116
				var xx := (l+r)*.5
				var sill := y+.743 if not stagger else y+.342
				var high := 1.466 if not stagger else (1.281 if key!="sh84" else .764)
				opening(g,l,r,y,y+FLAT_H,xx,sill,ww,high,c,type_mat,2 if ww>1.91 else 0)
				if n>=4 and j>0 and i%7==3 and (j*7+i)%9==3 and ww<r-l-1.27:
					ac(pos(g,xx+ww*.5+.448,sill+.105,.181))
		if key=="sh84" and (door or stagger):
			for sign_: float in [-1.,1.]:
				part(g,Vector3(u+(r-l-.432)*.5*sign_,base,.031),.431,h-base,.122,Color("bb563d"),"plaster")
		if key=="ag15":
			part(g,Vector3(l,base,.028),.302,h-base,.104,Color("b38b6d"),"cassette")
		if key=="ag21":
			part(g,Vector3(l,base,.037),.253,h-base,.138,Color("d6d1bc"),"plaster")
		if mat=="ks_precast" and not gallery:
			part(g,Vector3(l,base,.012),.038,h-base,.041,TAUPE,"stone")
	part(g,Vector3(0,h,.0),w+.021,.513,.167,colour,mat)
	part(g,Vector3(0,h+.458,.039),w+.157,.102,.286,COPING,"metal")
	if w>11.:
		downpipe(g,-w*.5+.222,h+.365)
		if w>22.4:downpipe(g,w*.5-.222,h+.365)
