extends "res://game/streets/chaikovskogo_block.gd"
## Brick and tiled blocks of Tolstogo with deep loggias, arched stair bays
## and an outside gas pipe. Panoramas of 25 May 2025 (av_s1187, n1, n2, p0 and
## av_s1112p1, x1). Offsets are metres to the right of the middle of a wall,
## as seen from outside.
##
## Bays: L loggia with plain red parapets, l loggia with a stepped red pattern,
## y window in the pale wall with red below, r window in a red strip,
## S ornament with small staircase lights, A recessed staircase under an arch,
## w plain window, p loggia in the colour of the wall, d door, k two windows.
const TL_LOOK := {
	# wall, accent, plinth, wall material, plinth height, roof, pipe height
	"tl8":["c7ac76","bf4c2a","8f8a80","brickw",1.05,"4a3f39",3.05],
	"tl6":["c9aa78","b9502f","8f8d88","brickw",1.15,"4d4039",3.05],
	"tl5":["b9a68f","b58a72","6b5147","cassette",1.1,"5c4a3f",2.95],
	"tl63":["ddd7ca","c25730","b3aca0","brickw",1.1,"564840",3.05],
	"do15":["e4d0b0","6b2230","6c2b2e","plaster",1.25,"8f8a86",3.0],
	"do11":["cfd6c8","857780","776a70","plaster",1.3,"747478",3.0],
	"tl65":["dedad0","d8b0a0","a19c94","plaster",.62,"5d6762",3.0],
}
const TL_BAYS := {
	# Measured from -42 to 34 on two panoramas, the ends by symmetry.
	"tl8":{"street":[[-56.,2.6,"y"],[-51.4,4.,"L"],[-47.,2.3,"r"],[-42.,3.9,"L"],[-36.5,2.8,"y"],[-32.2,2.2,"r"],[-28.4,3.9,"L"],[-24.1,4.3,"S"],[-19.7,4.,"L"],[-15.8,2.8,"y"],[-10.8,3.8,"l"],[-7.6,2.1,"r"],[-3.2,5.6,"A"],[.9,2.2,"r"],[3.9,3.7,"l"],[8.2,3.8,"l"],[12.2,2.3,"r"],[16.7,5.6,"A"],[21.,2.2,"r"],[25.6,3.8,"l"],[29.9,2.8,"y"],[34.1,2.2,"r"],[38.4,4.3,"S"],[42.8,3.9,"L"],[47.4,2.3,"r"],[51.6,4.,"L"],[56.,2.6,"y"]],
		"yard":[[-54.,3.,"w"],[-49.,3.,"w"],[-44.,4.,"L"],[-39.,3.,"w"],[-34.,3.,"w"],[-29.,4.,"L"],[-24.,3.,"w"],[-19.,3.,"w"],[-14.,4.,"L"],[-9.,3.,"w"],[-4.,3.,"w"],[1.,4.,"L"],[6.,3.,"w"],[11.,3.,"w"],[16.,4.,"L"],[21.,3.,"w"],[26.,3.,"w"],[31.,4.,"L"],[36.,3.,"w"],[41.,3.,"w"],[46.,4.,"L"],[51.,3.,"w"],[55.4,3.,"w"]]},
	"tl5":{"street":[[-29.5,2.6,"p"],[-26.2,2.4,"w"],[-23.,2.4,"w"],[-18.2,2.4,"w"],[-15.,2.4,"w"],[-12.4,2.4,"w"],[-9.4,3.4,"p"],[-6.2,2.6,"w"],[-2.4,2.6,"w"],[.7,3.7,"p"],[3.6,2.2,"w"],[6.3,2.4,"w"],[9.4,3.4,"p"],[12.6,2.6,"w"],[15.8,2.4,"w"],[19.,2.4,"w"],[23.,2.4,"w"],[26.2,2.4,"w"],[29.5,2.6,"p"]],
		"yard":[[-28.,2.8,"w"],[-23.6,3.4,"p"],[-19.6,2.6,"w"],[-15.8,3.,"d"],[-12.,2.6,"w"],[-8.,3.4,"p"],[-3.8,2.6,"w"],[0.,3.,"d"],[3.8,2.6,"w"],[8.,3.4,"p"],[12.,2.6,"w"],[15.8,3.,"d"],[19.6,2.6,"w"],[23.6,3.4,"p"],[28.,2.8,"w"]]},
	# Sadrieva 63 at the corner, first two thirds measured on atmos_s1178_b2.
	"tl63":{"street":[[-31.6,3.,"w"],[-27.3,3.9,"L"],[-22.,5.7,"L"],[-17.2,2.4,"r"],[-13.9,4.1,"B"],[-10.6,2.4,"r"],[-7.8,2.4,"w"],[-4.,4.9,"L"],[2.,5.8,"L"],[7.5,2.4,"r"],[11.,4.1,"B"],[14.5,2.4,"r"],[17.5,2.4,"w"],[21.4,4.8,"L"],[27.2,5.6,"L"],[32.4,3.,"w"]]},
	# Dostoevskogo 15, measured from -25 to the right end on av_s1144n1.
	"do15":{"street":[[-42.6,2.6,"w"],[-38.6,4.2,"p"],[-34.,2.6,"w"],[-29.8,2.6,"w"],[-25.6,2.6,"w"],[-21.3,4.5,"p"],[-16.7,2.8,"w"],[-12.4,2.8,"w"],[-8.45,4.3,"p"],[-3.95,4.3,"p"],[-.7,1.9,"w"],[1.95,1.9,"w"],[6.,4.4,"p"],[10.6,4.3,"p"],[16.6,2.8,"w"],[22.,4.4,"p"],[27.6,2.6,"w"],[31.6,2.6,"w"],[35.6,2.6,"w"],[40.6,4.4,"p"]]},
	# The corner towards Tolstogo from av_s1112p1, the rest repeats it.
	"tl65":{"street":[[-37.4,2.6,"w"],[-34.6,2.6,"v"],[-31.5,2.6,"v"],[-27.,4.7,"p"],[-23.,2.5,"v"],[-17.,4.7,"p"],[-12.8,2.6,"v"],[-9.6,2.6,"v"],[-5.4,4.7,"p"],[-1.2,2.6,"v"],[2.,2.6,"v"],[6.2,4.7,"p"],[10.4,2.6,"v"],[13.6,2.6,"v"],[17.8,4.7,"p"],[22.,2.6,"v"],[25.2,2.6,"v"],[29.4,4.7,"p"],[33.6,2.6,"v"],[37.,2.6,"v"]]},
}
## Order of the bays on walls which no photograph shows in full.
const DO_WHITE := Color("d9d7d1")
const TL_ORDER := {"do15":"wLw","tl8":"wLw","tl6":"LwrwLlwrwl","tl5":"wpw","tl63":"wLwL","tl65":"wvpvpw"}
## Middle of the two pediments on Sadrieva 63.
const TL_PEDIMENTS := [-13.9,11.]
const TL_PITCH := 3.05
const TL_LEVEL := 2.86


func tolstogo(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	var key: String = b.cg
	var look: Array = TL_LOOK[key]
	var n := int(b.lv)
	var base: float = look[4]
	var top := base+TL_LEVEL*n
	if key=="do11":
		_do_eleven(b,f,base,top)
		flat_cap(polygon,f.origin.y+top+.02,Color(look[5]))
		return
	for row: Array in b.cg_edges:
		var e := f.translated_local(Vector3(row[0],0,row[1])).rotated_local(U,-float(row[3]))
		_tl_wall(e,key,row,base,n)
	flat_cap(polygon,f.origin.y+top+.02,Color(look[5]))
	_tl_roof(b,f,top,Color(look[5]))


func _tl_plan(key: String,row: Array) -> Array:
	var w: float = row[2]
	if w<3.:return []
	var plans: Dictionary = TL_BAYS.get(key,{})
	if key in ["tl8","tl5"] and w>40.:
		return plans.street if row[4].is_empty()==(key=="tl5") else plans.yard
	if key=="do15" and w>40. and row[4].is_empty():return plans.street
	if key=="tl63" and absf(w-72.)<1.5 or key=="tl65" and absf(w-79.5)<1.:return plans.street
	if w<24. and key=="tl8":return [[0.,3.4,"g"]]
	if w<17. and key=="tl6":return [[0.,w-.02,"g"]]
	var order: String = TL_ORDER[key]
	var codes := []
	var all := 0.
	while true:
		var code := order[codes.size()%order.length()]
		var need := 3.9 if code in ["L","l","p"] else 2.8
		if all+need>w-.4:break
		codes.append(code)
		all += need
	var out := []
	var gap := (w-all)/maxf(1.,codes.size())
	var x := -w*.5
	for code: String in codes:
		var own := 3.9 if code in ["L","l","p"] else 2.8
		var mid := x+(own+gap)*.5
		var door := mid
		for q: float in row[4]:
			if absf(q-mid)<=(own+gap)*.5:
				code = "d"
				door = q
		out.append([mid,own,code,door])
		x += own+gap
	return out


func _tl_wall(e: Transform3D,key: String,row: Array,base: float,n: int) -> void:
	var look: Array = TL_LOOK[key]
	var c := Color(look[0])
	var red := Color(look[1])
	var mat: String = look[3]
	var w: float = row[2]
	var top := base+TL_LEVEL*n
	watertable(e,w,base,Color(look[2]))
	var at := -w*.5
	var bays := _tl_plan(key,row)
	for bay: Array in bays:
		var x: float = bay[0]
		var half: float = bay[1]*.5
		_tl_fill(e,key,at,x-half,base,n)
		_tl_bay(e,key,x,bay[1],bay[2],base,n)
		if bay[2]=="d":_tl_porch(e,look,bay[3] if bay.size()>3 else x,base)
		at = x+half
	_tl_fill(e,key,at,w*.5,base,n)
	# Pale courses at the floors, the eaves and the yellow pipe.
	for j in range(1,n):
		part(e,Vector3(0,base+j*TL_LEVEL-.16,.005),w,.09,.03,c.lightened(.12),"stone")
	part(e,Vector3(0,top-.02,.25),w+.9,.22,.9,Color("d8d2c4"),"enamel")
	if w>10.:_tl_pipe(e,key,bays,w,base+TL_LEVEL-.02)
	if key=="do15" and w>40. and row[4].is_empty():
		# Two boiler flues up the wall and a brown lean-to below them.
		for x: float in [.4,.95]:
			rod(e*Vector3(x,base+TL_LEVEL+.1,.32),e*Vector3(x,top+1.35,.32),.09,Color("b9bdbf"),"steel",8)
			for j in range(1,n):part(e,Vector3(x,base+j*TL_LEVEL+1.,.18),.26,.05,.3,Color("8f9395"),"enamel")
		part(e,Vector3(1.55,-1.5,.9),4.5,3.35,1.8,Color("754033"),"steel_wall")
		part(e,Vector3(1.55,1.83,.95),4.7,.09,2.,Color("4d2723"),"metal")
	for s: float in [-1.,1.]:
		if w>20.:downpipe(e,s*(w*.5-.35),top)
	if key=="tl63" and absf(w-72.)<1.5:
		for x: float in TL_PEDIMENTS:_tl_pediment(e,x,top,c,red)


func _tl_stripes(e: Transform3D,x0: float,x1: float,low: float,red: Color) -> void:
	for k in 5:
		plane(e,x0,x1,low+.12+k*.56,low+.12+k*.56+.29,red,"brickw",.014)


## Gas pipe above the lowest storey. It steps out around every loggia and
## goes down to the ground at one corner, as on av_s1187 and av_s1187p0.
const TL_DEEP := 1.55

func _tl_pipe(e: Transform3D,key: String,bays: Array,w: float,y: float) -> void:
	var c: Color = {"tl5":Color("a07f5c"),"tl65":Color("9a6f64"),"do15":Color("8d857d")}.get(key,Color("cf9a2a"))
	var near := .2
	var line: Array[Vector3] = [Vector3(-w*.5+.45,-.4,near),Vector3(-w*.5+.45,y,near)]
	for bay: Array in bays:
		var out := (TL_DEEP if key in ["tl5","tl8"] else 1.15)+near if bay[2] in ["L","l","p"] else 1.2+near if bay[2]=="A" else 2.35 if bay[2]=="B" else 0.
		if out==0.:continue
		var half: float = bay[1]*.5+.16
		if bay[0]-half>line[-1].x+.05:
			line.append(Vector3(bay[0]-half,y,line[-1].z))
			line.append(Vector3(bay[0]-half,y,out))
		else:line.append(Vector3(line[-1].x,y,out))
		line.append(Vector3(minf(bay[0]+half,w*.5+.2),y,out))
		line.append(Vector3(minf(bay[0]+half,w*.5+.2),y,near))
	line.append(Vector3(w*.5-.2,y,near))
	for i in line.size()-1:
		if line[i].distance_to(line[i+1])<.03:continue
		rod(e*line[i],e*line[i+1],.085,c,"enamel",6,-1,false)
		if absf(line[i].y-line[i+1].y)<.1 and line[i].distance_to(line[i+1])>1.6:
			var m := (line[i]+line[i+1])*.5
			part(e,Vector3(m.x,y-.16,m.z-.1),.06,.2,.2,c.darkened(.3),"enamel")
	for q: float in [.2,.75,y-.5]:part(e,Vector3(-w*.5+.45,q,near),.19,.1,.19,c.darkened(.35),"enamel")


## White bars before the lowest loggias, av_s1187 and n2.
func _tl_bars(f: Transform3D,w: float,h: float) -> void:
	var c := Color("d9d9d2")
	var n := maxi(6,roundi(w/.2))
	for i in n+1:part(f,Vector3(w*(float(i)/n-.5),0,.1),.022,h,.022,c,"enamel")
	for y: float in [.05,h*.5,h-.07]:part(f,Vector3(0,y,.1),w,.03,.03,c,"enamel")


## Wall between two bays, with the darker storeys at the bottom.
func _tl_fill(e: Transform3D,key: String,x0: float,x1: float,base: float,n: int) -> void:
	var look: Array = TL_LOOK[key]
	var low: int = {"tl5":1,"tl63":1,"tl65":n,"do15":2}.get(key,0)
	var lower := Color("8a6455") if key=="tl5" else DO_WHITE if key=="do15" else Color(look[1])
	plane(e,x0,x1,base,base+TL_LEVEL*low,lower,look[3])
	plane(e,x0,x1,base+TL_LEVEL*low,base+TL_LEVEL*n,Color(look[0]),look[3])


func _tl_bay(e: Transform3D,key: String,x: float,w: float,code: String,base: float,n: int) -> void:
	var look: Array = TL_LOOK[key]
	var c := Color(look[0])
	var red := Color(look[1])
	var mat: String = look[3]
	var top := base+TL_LEVEL*n
	var h := TL_LEVEL
	match code:
		"L","l","p":
			var deep := TL_DEEP if key in ["tl5","tl8"] else 1.15
			var body := DO_WHITE if key=="do15" else red if code=="p" or key=="tl63" else c
			plane(e,x-w*.5,x+w*.5,base,top,c,mat)
			for s: float in [-1.,1.]:
				part(e,Vector3(x+s*(w*.5-.16),-2.2,deep*.5),.32,base+2.2,deep,Color(look[2]),"stone")
				part(e,Vector3(x+s*(w*.5-.16),base-.02,deep*.5),.32,top-base-.1,deep+.04,body,mat)
			# Open dark space below the first loggia.
			plane(e,x-w*.5+.3,x+w*.5-.3,-2.2,base-.15,DO_WHITE if key=="do15" else Color("3d3833"),"stone",1. if key=="do15" else .1)
			for j in n:
				var low := base+j*h
				var g := pos(e,x,low,0)
				var skin := red if code!="l" else c
				if key=="tl65":skin = c
				if key=="do15" and j<2:skin = DO_WHITE
				if key=="tl5" and j==0:skin = Color("8a6455")
				part(g,Vector3(0,-.12,deep*.5),w-.3,.16,deep,Color("a39f96"),"stone")
				part(g,Vector3(0,.02,deep-.08),w-.62,1.02,.14,skin,mat)
				if code=="l":
					# Three steps of red courses hanging from the sill.
					for k in 3:
						part(g,Vector3(0,.8-k*.18,deep+.002),(w-.7)*[1.,.7,.38][k],.2,.02,red,mat)
				var pane := pos(g,0,1.07,deep-.06)
				glass(pane,w-.62,1.5)
				var frame_ := Color("e9e8e2") if posmod(j*5+int(x*3.),7)!=3 else Color("6d6a66")
				var count := 4 if w>3.5 else 3
				for i in count+1:
					part(pane,Vector3((w-.68)*(float(i)/count-.5),0,.03),.06,1.5,.07,frame_,"enamel")
				for y: float in [0.,1.45]:part(pane,Vector3(0,y,.03),w-.62,.06,.08,frame_,"enamel")
				part(g,Vector3(0,2.6,deep-.08),w-.62,.27,.14,skin,mat)
				if j==0 and key in ["tl5","tl8"]:_tl_bars(pane,w-.7,1.46)
			part(e,Vector3(x,top-.12,deep*.55),w+.2,.14,deep+.5,Color(look[5]),"metal")
		"y","r","w","k","v":
			var body := red if code=="r" else c
			for j in n:
				var low := base+j*h
				var tint := body
				if key=="tl5" and j==0:tint = Color("8a6455")
				if key=="tl63" and j==0:tint = red
				if key=="do15" and j<2:tint = DO_WHITE
				if key=="tl65":tint = c if code=="v" and j>1 else red
				opening(e,x-w*.5,x+w*.5,low,low+h,x,low+.86,minf(1.45,w-.5),1.48,tint,mat,0)
				if key=="tl6" and j==0 and code!="y":
					# Red courses beside the windows of the lowest storey.
					for s: float in [-1.,1.]:
						var edge := x+s*w*.5
						var frame := x+s*minf(1.45,w-.5)*.5+s*.06
						_tl_stripes(e,minf(edge,frame),maxf(edge,frame),low,red)
				if code in ["y","r"] and not (key=="tl6" and j==0):
					plane(e,x-.72,x+.72,low+.06,low+.78,c if code=="r" and j%2==0 else red,mat,.012)
		"S":
			plane(e,x-w*.5,x+w*.5,base,top,red,mat,.1)
			for s: float in [-1.,1.]:
				plane(e,x+s*.62-.26,x+s*.62+.26,base,top,c,mat,.115)
				plane(e,x+s*(w*.5-.2)-.2,x+s*(w*.5-.2)+.2,base,top,c,mat,.115)
			for j in range(1,n):
				t.blocks.room(pos(e,x,base+j*h+.35,.12),1.5,.62)
		"B":
			_tl_round(e,x,w,base,n,c,red)
		"A":
			_tl_arch(e,look,x,w,base,n)
		"d":
			plane(e,x-w*.5,x+w*.5,base,top,c,mat)
			for j in range(1,n):t.blocks.room(pos(e,x,base+j*h-.35,.04),1.4,1.2)
		"g":
			# Gable of nos. 6 and 8: blind wall with two broken red strips.
			plane(e,x-w*.5,x+w*.5,base,top,c,mat)
			if key=="tl6":
				# Faded strips, broken at the floors: the wide one in the middle,
				# two narrow ones beside it. Shares of the width from av_s1187p0.
				var pale := red.lerp(c,.38)
				var worn := red.lerp(c,.62)
				for j in range(1,n):
					var low := base+j*h
					plane(e,x-.08*w,x+.11*w,low+.12,low+h-(.1 if j<n-1 else 1.),pale,mat,.012)
					plane(e,x-.04*w,x+.03*w,low+.5,low+h*.62,worn,mat,.014)
					if j<n-1:
						plane(e,x-.19*w,x-.19*w+.4,low+.12,low+h*(.96 if j!=2 else .55),pale,mat,.012)
						plane(e,x+.2*w,x+.2*w+.4,low+h*(.02 if j!=3 else .4),low+h*.96,worn,mat,.012)
				_tl_stripes(e,x-.32*w,x-.17*w,base,red)
				# Red shed at the far corner.
				var at := x+w*.5-1.35
				var foot := e*Vector3(at,0,1.)
				var g := pos(e,at,t.gy(foot.x,foot.z).y-e.origin.y,0)
				part(g,Vector3(0,-1.,.95),2.5,3.1,1.9,red,mat)
				for k in 3:part(g,Vector3(0,.4+k*.6,1.905),1.7,.2,.02,c,mat)
				part(g,Vector3(0,2.1,1.),2.9,.1,2.3,Color("7a3328"),"metal")
			else:
				for s: float in [-1.,1.]:
					plane(e,x+s*.75-.42,x+s*.75+.42,base+h,top-(.9 if s>0. else 2.2),red,mat,.012)


## Round bay window with white parapets on a plinth of its own.
func _tl_round(e: Transform3D,x: float,w: float,base: float,n: int,c: Color,red: Color) -> void:
	var top := base+TL_LEVEL*n
	plane(e,x-w*.5,x+w*.5,base,top,red,"brickw")
	var radius := w*.5-.1
	var facet := 2.*radius*sin(PI/14.)
	for i in 7:
		var a := PI*(i+.5)/7.
		var g := e*Transform3D(Basis(U,PI*.5-a),Vector3(x+cos(a)*radius,0,sin(a)*radius*.98))
		g.origin -= g.basis.z*.03
		part(g,Vector3(0,-2.2,-.06),facet+.06,base+2.2,.16,Color("a39c90"),"stone")
		for j in n:
			var low := base+j*TL_LEVEL
			part(g,Vector3(0,low,-.06),facet+.05,1.05,.14,c,"brickw")
			part(g,Vector3(0,low+.98,-.03),facet+.09,.1,.2,red,"brickw")
			glass(pos(g,0,low+1.08,-.02),facet,1.46)
			for s: float in [-1.,1.]:part(g,Vector3(s*facet*.5,low+1.05,0),.07,1.5,.08,Color("ecebe5"),"enamel")
			for y: float in [1.06,2.5]:part(g,Vector3(0,low+y,0),facet,.07,.08,Color("ecebe5"),"enamel")
			part(g,Vector3(0,low+2.55,-.05),facet+.05,.31,.13,c,"brickw")
		part(g,Vector3(0,top,-.4),facet+.3,.12,1.1,Color("6b4438"),"metal")


## White gable over the round bay, red courses along both slopes.
func _tl_pediment(e: Transform3D,x: float,top: float,c: Color,red: Color) -> void:
	var half := 4.9
	plane(e,x-half,x+half,top,top+.9,c,"brickw",.16)
	for s: float in [-1.,1.]:
		var a := e*Vector3(x,top+.9,.16)
		var b := e*Vector3(x+s*half,top+.9,.16)
		var p := e*Vector3(x,top+2.75,.16)
		if s>0.:t.quad("brickw",a,b,p,p,c,Rect2(0,0,half,1.85))
		else:t.quad("brickw",b,a,p,p,c,Rect2(0,0,half,1.85))
		rod(e*Vector3(x+s*(half+.15),top+.98,.12),e*Vector3(x,top+2.95,.12),.13,red,"enamel",6)
		rod(e*Vector3(x+s*2.7,top+.3,.24),e*Vector3(x,top+1.5,.24),.11,red,"enamel",6)
		part(e,Vector3(x+s*(half-.35),0,.12),.7,top+.9,.22,c,"brickw")
		# Sheet behind the gable down to the main roof.
		var q0 := e*Vector3(x+s*(half+.2),top+.9,.3)
		var q1 := e*Vector3(x,top+2.95,.3)
		var back := -e.basis.z*4.6
		if s>0.:t.quad("metal",q0,q0+back,q1+back,q1,Color("5b4137"),Rect2(0,0,4.6,5.2))
		else:t.quad("metal",q0+back,q0,q1,q1+back,Color("5b4137"),Rect2(0,0,4.6,5.2))


## Recessed staircase: red back wall with two pale strips, a round head above
## the eaves and a covered porch in front.
func _tl_arch(e: Transform3D,look: Array,x: float,w: float,base: float,n: int) -> void:
	var c := Color(look[0])
	var red := Color(look[1])
	var top := base+TL_LEVEL*n
	var back := pos(e,x,0,.02)
	plane(back,-w*.5,w*.5,base,top,red,"brickw")
	for s: float in [-1.,1.]:
		plane(back,s*.95-.3,s*.95+.3,base,top,c,"brickw",.012)
		part(e,Vector3(x+s*(w*.5+.14),base-.02,.55),.3,top-base+.1,1.1,c if s<0. else red,"brickw")
	for j in range(1,n):
		var g := pos(back,0,base+j*TL_LEVEL-.2,.02)
		t.blocks.room(g,1.15,.62)
		for s: float in [-1.,1.]:t.blocks.room(pos(back,s*(w*.5-.55),base+j*TL_LEVEL+.5,.02),.62,.6)
	# Round head: nine slices.
	var radius := w*.5+.25
	for i in 9:
		var a := PI*i/9.
		var b := PI*(i+1)/9.
		var p0 := Vector2(cos(a)*radius,sin(a)*1.35)
		var p1 := Vector2(cos(b)*radius,sin(b)*1.35)
		var mid := e*Vector3(x,top-.05,.5)
		t.quad("brickw",mid,e*Vector3(x+p0.x,top-.05+p0.y,.5),e*Vector3(x+p1.x,top-.05+p1.y,.5),mid,c,Rect2(0,0,1,1))
		t.quad("metal",e*Vector3(x+p0.x*1.06,top+p0.y*1.08,.85),e*Vector3(x+p0.x*1.06,top+p0.y*1.08,-3.2),e*Vector3(x+p1.x*1.06,top+p1.y*1.08,-3.2),e*Vector3(x+p1.x*1.06,top+p1.y*1.08,.85),Color(look[5]),Rect2(0,0,4,.6))
	t.blocks.room(pos(e,x,top+.12,.53),1.7,.72)
	_tl_porch(pos(e,0,0,.02),look,x,base)


func _tl_porch(e: Transform3D,look: Array,x: float,base: float) -> void:
	var c := Color(look[0])
	var q := pos(e,x,0,0)
	part(q,Vector3(.9,-.6,1.3),2.6,base+2.5,2.6,c,look[3])
	t.blocks.room(pos(q,1.05,base+.8,2.62),1.3,.6)
	doors(pos(q,-1.1,.12,.12),1.25,2.15,1,Color("6e5a4c"),.3,2.)
	part(q,Vector3(-.1,2.95,1.6),5.2,.14,3.5,Color("6b3f33"),"metal")
	part(q,Vector3(-.1,2.84,1.6),5.1,.1,3.4,Color("d9d4c8"),"enamel")
	for s: float in [0.,1.]:
		var p := q*Vector3(-2.5,-.4,.6+s*2.4)
		rod(p,p+U*3.3,.045,Color("dcdcd6"),"enamel",6)
	flight(pos(q,-1.4,0,2.6),1.9,1.1,4,.14,Color("8d8a83"))


func _tl_roof(b: Dictionary,f: Transform3D,top: float,c: Color) -> void:
	var wings := [[f,b.cg_frame[2],b.cg_frame[3]]]
	var poly: Array = b.get("poly",[])
	if poly.size()==6:
		# Two wings from the outer corner, opposite the inner one.
		wings = []
		var o: int = {"tl63":5,"tl6":1,"tl65":1}[b.cg]
		for s: int in [1,-1]:
			var p := _tl_point(poly[o])
			var q := _tl_point(poly[(o+s+6)%6])
			var k := _tl_point(poly[(o+2*s+6)%6])
			var along := (q-p).normalized()
			var mid := p+(q-p)*.5+(k-q)*.5
			var g := Transform3D(Basis(Vector3(along.x,0,along.y),U,Vector3(-along.y,0,along.x)),Vector3(mid.x,f.origin.y,mid.y))
			wings.append([g,p.distance_to(q),q.distance_to(k)])
	for wing: Array in wings:
		var w: float = wing[1]
		var d: float = wing[2]
		var g: Transform3D = wing[0]
		roof(g,w,d,top+.12,1.5 if b.cg=="tl65" else 3.1,c,true,Color("c7ac76"),.75)
		var count := maxi(1,roundi(w/14.))
		for i in count:
			var x := ((i+.5)/count-.5)*(w-d*.8)
			add_part("flue",pos(g,x,top+1.1,2.6 if i%2==0 else -2.6))


func _tl_point(p: Array) -> Vector2:
	return Vector2(p[0],p[1])


## Dostoevskogo 11: nine storeys, two dark ones below, and a blind gable
## towards the road with a panel of maple leaves (av_s1144n0). The long walls
## are seen at a flat angle: their windows and strips are an estimate.
func _do_eleven(b: Dictionary,f: Transform3D,base: float,top: float) -> void:
	var pale := Color("cfd6c8")
	var dark := Color("857780")
	var olive := Color("b3ab77")
	var peach := Color("cdb08a")
	var n := int(b.lv)
	for row: Array in b.cg_edges:
		var e := f.translated_local(Vector3(row[0],0,row[1])).rotated_local(U,-float(row[3]))
		var w: float = row[2]
		watertable(e,w,base,Color("776a70"))
		var two := base+TL_LEVEL*2.
		if w<20.:
			plane(e,-w*.5,w*.5,base,two,dark,"plaster")
			plane(e,-w*.5,w*.5,two,top,pale,"plaster")
			if row[0]>0.:
				# Steps of the ornament, shares of the width from the panorama.
				plane(e,-w*.5,-.35*w,two,two+1.,peach,"plaster",.012)
				plane(e,.2*w,w*.5,two+1.1,two+2.7,peach,"plaster",.012)
				plane(e,.2*w,w*.5,two,two+1.1,dark,"plaster",.013)
				plane(e,-.37*w,.2*w,two-.6,top,olive,"plaster",.014)
				plane(e,-.24*w,.08*w,two-1.,two+.4,olive,"plaster",.015)
				plane(e,-.25*w,.07*w,two+2.7,top-1.2,peach,"plaster",.017)
				plane(e,-.22*w,.04*w,two+3.1,top-1.6,Color("75676c"),"plaster",.02)
				plane(e,-.22*w,.04*w,two+1.1,two+2.,Color("75676c"),"plaster",.02)
				var y := two+4.2
				var k := 0
				while y<top-2.6:
					_do_leaf(e,Vector3(-.16*w,y+(.9 if k%2==0 else .5),.026),.82,k*.7,olive.lightened(.12))
					_do_leaf(e,Vector3(-.02*w,y+(.1 if k%2==0 else .8),.026),.9,1.1-k*.6,olive.lightened(.12))
					y += 2.45
					k += 1
				# Pale lean-to at the left corner.
				part(e,Vector3(-w*.5+2.2,-1.,1.),4.,3.3,2.,Color("c9c5bb"),"plaster")
				part(e,Vector3(-w*.5+2.2,2.3,1.05),4.3,.12,2.4,Color("4a4340"),"metal")
			else:
				for j in n:
					t.blocks.room(pos(e,-w*.22,base+j*TL_LEVEL+.8,.03),1.5,1.5)
					t.blocks.room(pos(e,w*.22,base+j*TL_LEVEL+.8,.03),1.5,1.5)
		else:
			var count := 13
			var step := w/count
			for i in count:
				var x := -w*.5+step*(i+.5)
				var strip: Color = [pale,olive,pale,peach][i%4]
				var loggia: bool = i in [3,9] and (row[4] as Array).is_empty()
				for j in n:
					var low := base+j*TL_LEVEL
					var tint := dark if j<2 else strip
					if loggia:
						plane(e,x-step*.5,x+step*.5,low,low+TL_LEVEL,tint)
						part(e,Vector3(x,low-.1,.55),step-.1,.15,1.1,Color("a39f96"),"stone")
						part(e,Vector3(x,low,1.04),step-.16,1.02,.12,tint,"plaster")
						glass(pos(e,x,low+1.05,1.02),step-.2,1.5)
						for s: float in [-1.,0.,1.]:part(e,Vector3(x+s*(step*.5-.14),low+1.03,1.05),.07,1.54,.09,Color("e6e5df"),"enamel")
						part(e,Vector3(x,low+2.56,1.04),step-.16,.3,.12,tint,"plaster")
						for s: float in [-1.,1.]:part(e,Vector3(x+s*(step*.5-.07),low,.55),.12,TL_LEVEL,1.1,tint,"plaster")
						continue
					var door := false
					for q: float in row[4]:
						if absf(q-x)<step*.5:door = true
					if j==0 and door:
						plane(e,x-step*.5,x+step*.5,low,low+TL_LEVEL,tint)
						continue
					opening(e,x-step*.5,x+step*.5,low,low+TL_LEVEL,x,low+.86,1.3 if i%2==0 else 1.55,1.48,tint,"plaster",0)
			for q: float in row[4]:_tl_porch(e,TL_LOOK.do11,q,base)
			_tl_pipe(e,"do15",[],w,base+TL_LEVEL*2.-.1)
		part(e,Vector3(0,top-.05,.1),w+.3,.75,.3,Color("bdb9b0"),"plaster")


## Flat maple leaf: five pointed lobes and a stalk.
func _do_leaf(e: Transform3D,at: Vector3,size: float,turn: float,c: Color) -> void:
	var g := e*Transform3D(Basis(Vector3(0,0,1),turn),at)
	for k in 5:
		var a := (k-2)*1.02
		var reach: float = size*[.62,.88,1.,.88,.62][k]
		var tip := Vector3(sin(a),cos(a),0)*reach
		var side := Vector3(cos(a),-sin(a),0)*size*.21
		var mid := tip*.5
		t.quad("plaster",g*Vector3.ZERO,g*(mid+side),g*tip,g*(mid-side),c,Rect2(0,0,.3,.3))
	t.quad("plaster",g*Vector3(-.03,-size*.7,0),g*Vector3(.03,-size*.7,0),g*Vector3(.03,0,0),g*Vector3(-.03,0,0),c,Rect2(0,0,.1,.3))
