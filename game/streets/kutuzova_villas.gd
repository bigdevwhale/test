extends "res://game/streets/avenues_flats.gd"
## Short blocks on the inside of the Kutuzova bend and the freshly
## insulated, multicoloured two-storey row along Zavarykina.

const FINISHES := {
	"K12":["dcc3a6","934f40",3.17,.816],
	"K15":["d3b77b","875748",3.21,.674],
	"K16":["dec295","8e463c",3.18,.727],
	"K17":["d9c98c","935143",3.15,.647],
	"K18":["dfd2b2","9b483e",3.18,.72],
	"K19":["d1b08a","925346",3.17,.786],
	"K20":["e2dace","705349",3.18,.707],
	"K21a":["c0b49c","756751",3.06,.582],
	"K24":["dcac7e","69493f",3.2,.886],
	"Z1a":["d9c09c","6a6051",3.07,.766],
	"Z3":["dfb455","283d7e",3.14,.741],
	"Z7":["dcb761","286665",3.09,.739],
}
const BRIGHT := ["Z3","Z7"]
const APRICOT := Color("d8783c")
const MINT := Color("609785")
const DUCK := Color("2f7276")
var index := -1


func design() -> void:
	index=-1
	var spec: Array=FINISHES[site]
	wall_color=Color(spec[0])
	plinth=Color(spec[1])
	storey=spec[2]
	base=spec[3]
	pitched=true


func elevation(f: Transform3D,w: float,side: int,stairs: Array,primary: bool) -> void:
	index+=1
	dice.seed=int(house.id)*183+index
	masonry(f,w)
	if w<1.6:return
	var bright := site in BRIGHT
	var key_face := site=="K24" and index in [1,2]
	var gable_face := site=="K19" and side==0
	var bay_face := site=="K12" and side==0 and primary
	var n := maxi(1,roundi((w-.763)/3.673))
	if bright:
		n=maxi(2,roundi((w-.54)/3.27))
		insulated(f,w,n)
	else:
		decor(f,w,side,primary)
	if key_face:n=9
	if gable_face:n=10
	if bay_face:n=9
	var width := w-.881
	for v in stairs:
		var x := float(v)
		stair(pos(f,x,0.,.079),not bright)
		for landing in range(1,floors):
			t.blocks.room(pos(f,x,base+storey*landing+.113,.148),1.328,1.671,not bright)
	for j in n:
		var x := width*((j+.5)/n-.5)
		var vacant := true
		for v in stairs:
			if absf(x-v)<2.091:vacant=false
		if not vacant:continue
		if key_face and j==(5 if index==1 else 4):
			polygonal_bay(f,x)
			continue
		if bay_face and j==3:
			polygonal_bay(f,x)
			continue
		if gable_face and j in [2,7]:
			box_bay(f,x)
			continue
		var win := 1.53 if bright else 1.404
		var tall := 1.641 if bright else 1.791
		if (site=="K16" and j%4==1) or (bright and j%5==1):win=1.927
		if j%4==2 and site in ["K12","K15","K19","K24"]:win=1.652
		if w<5.4:win=1.267
		if site=="Z3" and side==0 and absf(x-7.2)<2.4:continue
		for k in floors:
			if bright and j==n-4 and k==1 and side==0:continue
			var y := base+k*storey+.69
			var glass_at := pos(f,x,y,.086)
			if not bright and site in ["K12","K18","K20","K24"]:
				part(f,Vector3(x,y-.092,.023),win+.185,tall+.224,.063,Color("eedbc0"))
			t.blocks.room(glass_at,win,tall,not bright)
			if (site=="K24" and side==0) or (site=="K17" and k==1):
				part(f,Vector3(x,y+tall+.098,.112),win+.352,.103,.297,Color("e5cfad"),"stone")
		if bright and side==0 and j==n-4:
			var s := pos(f,x,base+storey,.064)
			loggia(s,3.126,DUCK if site=="Z7" else Color("4a6393"),.825,0)
		if side==2 and j%7==3:t.blocks.add(4,pos(f,x,base+storey-.217,.186))
	if site=="Z3" and side==0:
		plane(pos(f,5.1,base,.036),.8,storey-.2,Color("73a6a4"))
		facet_bay(f,7.2,Color("e0702f"),plinth)
	if w>6.71:
		pipes(f,w,.354)
		if side==2:service(f,w,roundi(w/5.18))
		if side==1 and site in ["K15","K16","K18"]:gas(f,w,3.487)


func decor(f: Transform3D,w: float,side: int,primary: bool) -> void:
	var ivory := Color("dfd0b1")
	if site=="K17":
		patchwork(f,w)
		return
	if site=="K12":
		# Salmon ground floor under the cream upper one.
		plane(pos(f,0.,base,.012),w,storey-.12,Color("cf8f74"))
		part(f,Vector3(0.,base+storey-.12,.03),w+.1,.12,.13,ivory)
	if site in ["K16","K17","K24"]:
		var panel := Color("dd8e4a") if site=="K17" else (
			Color("c88060") if site=="K16" else Color("eee3cb"))
		if site!="K24":
			plane(pos(f,0.,base,.021),w,storey-.046,panel)
		for s: float in [-1.,1.]:
			part(f,Vector3(s*(w*.5-.272),base,.059),.592,height-base-.243,.176,panel)
		if site=="K24":
			for s: float in [-1.,1.]:
				var x := s*w*.271
				part(f,Vector3(x,base,.032),.54,height-base-.23,.113,Color("e7ceae"))
		else:
			part(f,Vector3(0.,base+storey,.061),w+.18,.121,.176,ivory)
			if w>17.:
				plane(pos(f,0.,base+.041,.037),w*.216,height-base-.318,ivory)
	if site=="K19":
		plane(pos(f,0.,base-.014,.019),w,.866,Color("bc8d63"))
		part(f,Vector3(0.,base+storey-.17,.048),w+.129,.18,.18,Color("dec39e"))
	elif site in ["K12","K20"]:
		part(f,Vector3(0.,height-.52,.041),w+.135,.114,.219,Color("eddec5"))
		part(f,Vector3(0.,height-.381,.068),w+.19,.129,.312,Color("d4bf9e"))
		if primary and side==0:
			for s: float in [-1.,1.]:
				part(f,Vector3(s*w*.301,base,.038),.421,height-base-.364,.117,ivory)
	elif site=="K15":
		plane(pos(f,0.,base+.094,.015),w,.457,Color("c7a86f"))
	if w>15.61 and side%2==0:
		var n := roundi(w/11.73)
		for j in n:
			var x := w*((j+.5)/n-.5)
			var roof := pos(f,x,height-.26,-2.083)
			part(roof,Vector3.ZERO,.521,1.851,.517,roof_color,"brickw")
			part(roof,U*1.842,.661,.121,.661,roof_color.darkened(.17),"metal")


# Insulated in 2010s colours: orange below, straw above, green and coral
# squares between them. The order of the squares is read from av_kt17.
func patchwork(f: Transform3D,w: float) -> void:
	var tones := [Color("dd9a45"),Color("d9804f"),Color("c9c27a"),Color("dcc878")]
	var n := maxi(2,roundi(w/2.45))
	var dx := w/n
	for i in n:
		var x := (i+.5)*dx-.5*w
		plane(pos(f,x,base,.014),dx,1.55,tones[1 if (i+index)%5!=2 else 0])
		plane(pos(f,x,base+1.55,.014),dx,storey-1.2,tones[0 if (i+index)%4!=1 else 2])
		if (i+index)%3==1:plane(pos(f,x,base+storey+.35,.014),dx,1.6,tones[2])


func polygonal_bay(f: Transform3D,x: float) -> void:
	# Two bevelled returns, window sills and deep shadow below the eaves.
	var at := pos(f,x,.0,.0)
	var sand := Color("e1c39f")
	var outer := pos(at,0.,0.,1.323)
	var sides := [outer]
	for s: float in [-1.,1.]:
		sides.append(pos(at,s*1.697,.0,.651,s*atan2(1.34,.91)))
	for side in sides:
		var width := 2.532 if side==outer else 1.658
		plane(pos(side,.0,-1.,.0),width,base+1.,plinth,"stone")
		plane(pos(side,.0,base,.0),width,height-base+.028,sand)
		part(side,Vector3(0.,base-.13,.049),width+.13,.118,.128,Color("76544a"),"stone")
		for k in 2:
			t.blocks.room(pos(side,.0,base+k*storey+.67,.079),1.653 if side==outer else 1.071,1.827,true)
		part(side,Vector3(0.,height-.201,.058),width+.19,.171,.217,Color("765342"),"wood")
		t.rail(Town.v2(side*Vector3(-.5*width,0.,0.)),Town.v2(side*Vector3(.5*width,0.,0.)))
	part(at,Vector3(.0,height-.026,.733),4.561,.117,1.627,roof_color,"metal")
	gable(pos(at,0.,height-.06,-.187),8.55,.561,2.75,roof_color,Color("d9c9b0"))
	var p := at*Vector3(.0,height+.769,.513)
	rod(p,p-at.basis.z*.139,.298,Color("564e42"),"metal",16)
	ring(p,at.basis.z,.337,.048,Color("c4b397"),"stone",16,5)


func box_bay(f: Transform3D,x: float) -> void:
	var anchor := pos(f,x,base+storey+.017,.039)
	t.blocks.room(pos(f,x,base+.697,.107),1.472,1.782,true)
	loggia(anchor,3.58,Color("ddc6a9"),1.016,2)
	for s: float in [-1.,1.]:
		part(anchor,Vector3(s*1.874,-.133,.503),.162,storey+.238,1.176,wall_color)
	for j in 3:
		part(anchor,Vector3((j-1)*1.13,-.39,.362),.184,.329,.781,Color("d9c1a8"))
	gable(pos(f,x,height-.328,-.252),5.557,1.647,1.494,roof_color,wall_color)
	var top := pos(f,x,height+.02,1.472)
	window(top,.695,.599,1,0.,Color("ddd7ca"))


func insulated(f: Transform3D,w: float,n: int) -> void:
	var band := MINT if site=="Z7" else Color("73a6a4")
	plane(pos(f,0.,base,.014),w,1.527,APRICOT)
	var dx := (w-.881)/n
	for j in n:
		var x := -.5*(w-.881)+(j+.5)*dx
		var mode := (j+index*3+int(house.id))%6
		if mode in [0,2,4]:
			var panel_h := height-base-.28 if mode==2 else (3.47 if mode==4 else 4.81)
			plane(pos(f,x,base,.026),dx+.079,panel_h,APRICOT)
		elif mode==1:
			plane(pos(f,x+.291*dx,base+2.617,.034),1.271,height-base-2.924,band)
		if mode==4:
			plane(pos(f,x,base+2.66,.038),dx*1.83,.926,Color("2d5a91") if site!="Z3" else band)
	plane(pos(f,w*.5-.326,base+.018,.034),.633,height-base-.234,band)
