extends "res://game/commercial.gd"
## Courtyard façades on Murzina and Lyzhnaya. Each wall has an exterior
## plane, a 145 mm reveal and real sills. Long blocks may step in plan.
## Window ironwork, compressors and intercoms are shared in 100 m groups.
const COLORWAYS := {
	# walls, footing, cornice, canopy, window bay cladding
	"m4":["975c42","564b49","d7d2c6","766359","9c7260"],
	"m2g":["945439","514342","dcd9d4","1a4561","947468"],
	"m2a":["a16a4e","644b45","e1dbd4","6d3932","922e24"],
	"m2b":["b2a898","63453b","863720","784235","876044"],
	"m14":["c0b9a7","656054","c0b7ad","993d39","284985"],
	"m16":["b7b2a2","663539","b0a796","457663","488289"],
	"m18":["b6aa94","725342","a49986","503b33","9d887a"],
	"m18a":["c5bdb0","922d47","b55336","2f5e93","2877bc"],
	"lz1":["b4a99b","9a948a","a99f89","1c4f9c","a39c8d"],
	"lz2":["b3a59a","494542","7d4b3d","427343","b0a398"],
	"lz3":["cfc19c","a3a68c","d9d4c4","1f6b46","dedacd"],
	"lz4":["c8bdaa","646251","d0c8b9","595d52","879294"],
	"lz5":["bdb6a9","2b4c9b","c5b4a1","2b4c9b","31527b"],
	"sv1":["d8d0b8","8c867a","b9b2a2","5f686c","e4e4de"],
	"sv2":["b9b0a0","8f897e","aaa294","5f686c","2c3c94"],
	"sv4":["fffaee","b3a58e","bdb6a8","5f686c","c9c5b8"],
	"sv6":["b3ada5","8b7a6b","9c958a","5f686c","a9a59b"],
	"kp":["bab09f","554944","836554","51574e","c0b5ab"],
	"ku":["8c603d","5f4942","bfaf9f","6c4838","736351"],
	"lz25":["c2b9a6","63594b","cbc4b4","745541","a4a8a3"]
}
const EDGE:=Color("dcdad4")
const STONE_GREY:=Color("9b9891")
const GRAPHITE:=Color("34383a")
const PALE:=Color("d4d0c4")
const GAS:=Color("c9a753")
const STOREY:=2.944
const LOGGIAS_2:=[-29.5,-2.2,2.2,29.5]
## Suvorova: sheet colours of the balcony fronts seen in the panoramas.
const SHEETS:={
	"sv1":["e8e8e2","8fa3ad","9a9c98","eceae4","6b6f70","a9b4b6"],
	"sv2":["2c3c94","e6e6e0","77756e","2c3c94","8a8780","3f5163"],
	"sv4":["c9c5b8","e6e4dc","9fb0b5","a9a59b"],
	"sv6":["a9a59b","5a4038","e0ddd4","8f918d","2c3c94"],
	"lz4":["9fb3bd","a5553f","cdb07c","8fa2aa","2c3f9c","e6e8e6","a9b4b6","a8b6ba","4f3a33"]
}
var key:String
var block_color:Color
var trim_color:Color
var hood_color:Color
var skirt_color:Color
var panel_color:Color
var count:int
var footing:float
var height:float
var fittings:={}
var coat:="brickw"
var side_mark:=.0

func start()->void:
	materials(87551)

func finish()->void:
	for symbol:String in fittings:
		t.many(t.shape(equipment.bind(symbol)),fittings[symbol],[],96. if symbol in ["call","plate","tap"] else 158.,symbol in ["dish","compressor"])

func fit(symbol:String,f:Transform3D)->void:
	fittings.get_or_add(symbol,[]).append(f)

func equipment(symbol:String)->void:
	var f:=Transform3D.IDENTITY
	match symbol:
		"call":
			part(f,Vector3.ZERO,.126,.284,.048,GRAPHITE,"steel")
			part(f,Vector3(0,.202,.028),.09,.033,.014,Color("346756"),"enamel")
			for i in 12:
				part(f,Vector3((i%3-1)*.027,.058+floorf(float(i)/3.)*.03,.027),.018,.018,.009,ALU,"steel")
			for i in 4:part(f,Vector3(0,.243+.008*i,.025),.067,.0028,.006,DARK,"steel")
			rod(Vector3(0,.032,.021),Vector3(0,.032,.035),.019,ALU,"steel")
		"compressor":
			ac(f)
			pipe([Vector3(-.2,.39,.2),Vector3(-.34,.4,.18),Vector3(-.48,.523,.064),Vector3(-.5,.57,-.03)],.022,PALE,"enamel",6)
		"plate":
			part(f,Vector3.ZERO,.22,.186,.018,Color("21446e"),"enamel")
			for i:int in [-1,1]:
				for j:int in [-1,1]:rod(Vector3(i*.09,.093+j*.073,0),Vector3(i*.09,.093+j*.073,.012),.005,ZINC,"steel",6)
		"tap":
			for i:int in [-1,1]:
				var p:=Vector3(0,i*.177,.041)
				rod(p,p+B*.04,.025,ZINC,"steel",10)
			rod(Vector3(0,-.181,.081),Vector3(0,.181,.081),.017,ALU,"steel",10)
		"dish":
			rod(Vector3.ZERO,Vector3(0,.235,.36),.022,ZINC,"steel",8)
			rod(Vector3(0,-.113,0),Vector3(0,.155,.292),.016,ZINC,"steel",8)
			var g:=f.translated_local(Vector3(0,.281,.38)).rotated_local(R,1.228)
			lathe(g,[Vector2(.001,.0),Vector2(.113,.012),Vector2(.192,.027),Vector2(.281,.059),Vector2(.29,.057),Vector2(.29,.047),Vector2(.21,.024),Vector2(.121,.005),Vector2(.001,-.017)],EDGE,"enamel",20)
			rod(g*Vector3(0,.055,.254),g*Vector3(0,.248,.021),.012,ALU,"steel",6)
			rod(g*Vector3(0,.212,.025),g*Vector3(0,.267,.025),.038,GRAPHITE,"enamel",8)
		"bars":
			for i in 12:
				var x:float=(float(i)-5.5)*.136
				rod(Vector3(x,.0,.035),Vector3(x,1.5,.035),.008,GRAPHITE,"steel",5)
			for y:float in [.154,.722,1.375]:part(f,Vector3(0,y,.048),1.72,.026,.015,GRAPHITE,"enamel")

func panel(f:Transform3D,x0:float,x1:float,y0:float,y1:float,c:Color,mat:String,depth:=0.)->void:
	if x1<=x0+.003 or y1<=y0+.003 or t.restoring:return
	var a:=f*Vector3(x0,y0,depth)
	var b:=f*Vector3(x1,y0,depth)
	var dy:=U*(y1-y0)
	t.quad(mat,a,b,b+dy,a+dy,c,Rect2(x0,-y1,x1-x0,y1-y0))

func reveal(f:Transform3D,w:float,h:float,depth:float,col:Color)->void:
	if t.restoring:return
	var left:=f*Vector3(-w*.5,0,0)
	var right:=f*Vector3(w*.5,0,0)
	var back:=-depth*f.basis.z
	var up:=h*U
	for signum:int in [-1,1]:
		var a:=left if signum<0 else right+back
		var b:=left+back if signum<0 else right
		t.quad(coat,a,b,b+up,a+up,col,Rect2(0,0,depth,h))
	t.quad("stone",left+back+up,right+back+up,right+up,left+up,col.darkened(.21),Rect2(0,0,w,depth))
	t.quad("steel",left,right,right+back,left+back,ALU,Rect2(0,0,w,depth))

func glass(f:Transform3D,w:float,h:float,divs:=2,split:=false)->void:
	# Sashes wider than a room are glazed in sections. The shared frames
	# carry depth close up, the same bars remain in the distant material.
	if divs<=2:
		t.blocks.room(f,w,h,split)
		return
	var sw:=w/float(divs)
	for i in divs:
		var g:=pos(f,(i+.5)*sw-w*.5,.0,0.)
		var a:=g.origin-g.basis.x*sw*.5
		var b:=a+g.basis.x*sw
		var v:=Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf())
		t.quad("rooms",a,b,b+U*h,a+U*h,v,Rect2(0,0,1,1))
		if i>0:part(g,Vector3(-sw*.5,0,.011),.046,h,.061,EDGE,"enamel")
	for y:float in [0.,h-.061]:part(f,Vector3(0,y,.022),w,.062,.1,EDGE,"enamel")
	for s:int in [-1,1]:part(f,Vector3((w*.5-.032)*s,.0,.014),.066,h,.095,EDGE,"enamel")
	if split:part(f,Vector3(0,h*.72,.024),w,.042,.063,EDGE,"enamel")

func wall_base(f:Transform3D,w:float)->void:
	panel(f,-w*.5,w*.5,-3.6,footing,skirt_color,"footing" if key in ["m18","kp","m2b"] else "plaster")
	for side:float in [-1.,1.]:
		var vent_pos:=side*w*.356
		if w>=7.:
			part(f,Vector3(vent_pos,footing-.384,.023),.728,.263,.078,DARK,"steel")
			for i in 7:part(f,Vector3(vent_pos-.307+i*.102,footing-.38,.069),.016,.26,.033,GRAPHITE,"enamel")
	var cap:=trim_color if key!="m14" else STONE_GREY
	part(f,Vector3(0,height-.238,0.),w+.066,.208,.265,cap,"paint")
	part(f,Vector3(0,height-.039,0.),w+.091,.055,.329,ALU,"steel")
	part(f,Vector3(0,footing-.024,.036),w,.048,.095,STONE_GREY,"stone")

func porch(f:Transform3D,a_width:float,number:int)->void:
	var xz:=f.origin
	var tip:=f*Vector3(0,0,1.937)
	var bottom:=t.world.ground(tip.x,tip.z)
	var step_y:=maxf(.17,minf(.55,bottom-xz.y+.266))
	var tread:=xz.y+step_y
	var landing:=pos(f,0.,0.,.726)
	var n:=clampi(ceili((tread-bottom)/.157),1,7)
	var width:=minf(2.435,a_width+.81)
	for k in n:
		var y:=lerpf(tread,bottom,float(k)/n)
		var d:=1.505 if k==0 else .307
		var g:=landing if k==0 else pos(f,0.,0.,1.461+(k-.5)*d)
		var h:=y-xz.y+.875
		part(g,Vector3(0,-.875,0),width,h,d,STONE_GREY,"stone")
		part(g,Vector3(0,y-xz.y-.042,d*.5),width+.012,.042,.034,PALE,"stone")
		t.add_deck(g,width,d+.007,y)
	var door:=pos(f,0.,step_y,.014)
	var door_col:=Color("294e6b") if key in ["m2b","m2g","lz4","kp","m18a"] else Color("533f35") if key in ["m2a","m4","m18","lz25"] else hood_color.darkened(.29)
	panel(f,-a_width*.5,a_width*.5,-.05,2.733,block_color.darkened(.37),coat)
	part(door,Vector3.ZERO,1.345,2.207,.065,GRAPHITE,"enamel")
	part(door,Vector3(-.2,.039,.037),.891,2.124,.043,door_col,"enamel")
	part(door,Vector3(.456,.039,.037),.363,2.124,.043,door_col.darkened(.066),"enamel")
	part(door,Vector3(-.2,.047,.061),.879,.235,.018,ZINC,"steel")
	fit("call",pos(door,.455,1.136,.056))
	fit("tap",pos(door,.174,.981,.017))
	var width_top:=minf(2.76,a_width+1.282) if key!="m14" else 3.249
	var top:=step_y+2.49
	var cover:=Color("d4cfc5") if key=="m14" and number==0 else hood_color
	var cap:=pos(f,0,top,.797)
	cap=cap.rotated_local(R,.082)
	part(cap,Vector3.ZERO,width_top,.084,1.714,ALU,"steel")
	part(cap,Vector3(0,.044,0),width_top+.041,.097,1.773,cover,"metal")
	part(cap,Vector3(0,-.084,.859),width_top+.066,.217,.092,cover,"enamel")
	if key in ["m2b","lz3"]:
		for s:int in [-1,1]:
			var x:float=s*(width_top*.49-.203)
			part(f,Vector3(x,-.361,.889),.285,top+.334,.731,block_color.lerp(trim_color,.19),coat)
			part(f,Vector3(x,top-.24,.889),.369,.161,.804,trim_color,"stone")
			rect(pos(f,x,0.,.889),.292,.718)
	if key in ["m14","lz1","lz3","lz5"]:
		var awning:=pos(f,0.,top+.079,.778).rotated_local(R,.231)
		part(awning,Vector3.ZERO,width_top+.055,.087,1.836,cover,"metal")
		for i in 12:
			part(awning,Vector3((i-5.5)*width_top/12.,.085,0.),.019,.017,1.831,cover.lightened(.091),"enamel")
	for s:int in [-1,1]:
		var x:float=s*(width_top*.49-.203)
		part(cap,Vector3(x,0.,.012),.057,.154,1.773,cover,"enamel")
		rod(f*Vector3(x,top-.736,.015),f*Vector3(x,top-.082,1.287),.03,cover,"enamel",7)
		rod(f*Vector3(x,top-.66,.021),f*Vector3(x,top+.001,.021),.046,cover,"enamel",7)
		if n>1 and key not in ["m4","m14","m2a","m2g","lz25","m18"]:
			var start:=f*Vector3(s*(width*.5-.133),step_y,.713)
			var end:=f*Vector3(s*(width*.5-.133),step_y,1.49)
			var foot:=f*Vector3(s*(width*.5-.133),bottom-xz.y+.039,1.49+.3*(n-.73))
			for p:Vector3 in [start,end,foot]:rod(p-U*.071,p+U*.861,.025,GRAPHITE,"enamel",7)
			pipe([start+U*.874,end+U*.874,foot+U*.874],.031,GRAPHITE,"enamel",8)
			t.rail(Town.v2(start),Town.v2(foot))
	part(f,Vector3(0,top-.128,.639),.304,.087,.148,CHALK,"lamp")
	t.small_lamp(f*Vector3(0,top-.28,.744),.148)
	fit("plate",pos(door,-.91,1.81,.046))
	# Keep the address on the solid strip beside the door.
	if number==0:
		var tag:=key.trim_prefix("m").trim_prefix("lz").trim_prefix("sv").replace("g","Г").replace("a","А").replace("b","Б")
		if key=="kp":tag="1"
		letters(tag,pos(door,-.91,1.889,.065),.163,.101,EDGE,.007)

func column(f:Transform3D,w:float,role:String,index:int)->void:
	var gap:float=minf(w-.158,1.954 if role=="w3" else 1.49)
	var stair:=role=="door"
	var y0:=footing
	var deep:=.144
	var first:=0
	var floor_count:=count
	if stair:
		porch(f,w,index)
		y0=2.723
		first=1
		gap=minf(w-.187,1.119)
	for level in range(first,floor_count):
		var h:=1.527 if not stair else 1.108
		var bottom:=footing+STOREY*level+(.833 if not stair else -.39)
		if stair and key in ["m4","m2g","m2a"]:
			bottom+=.593
			h=1.859
		var c:=block_color
		if key=="m2b" and level==0:c=c.lerp(Color("d4b578"),.66)
		if key=="lz3" and level<2:c=Color("9da070") if not stair else Color("b3ae86")
		if key=="m16" and level==0:c=c.lerp(Color("aabda0"),.73)
		if stair:c=c.darkened(.133)
		var x0:=-w*.5
		var x1:=w*.5
		var top:=bottom+h
		panel(f,x0,x1,y0,bottom,c,coat)
		panel(f,x0,-gap*.5,bottom,top,c,coat)
		panel(f,gap*.5,x1,bottom,top,c,coat)
		var window_frame:=pos(f,0,bottom,0)
		reveal(window_frame,gap,h,deep,c.darkened(.17))
		glass(pos(window_frame,0.,0.,-deep),gap,h,3 if role=="w3" else 2,stair)
		if gap>1.8:part(window_frame,Vector3(0,-.042,-.031),gap+.117,.043,.266,ALU,"steel")
		var sample:=dice.randf()
		if not stair:
			if sample>.905 and level>0 and w>=2.52:fit("dish",pos(f,gap*.5+.32,bottom+.264,.03,dice.randf_range(-.32,.32)))
			elif sample<.103 and level>0:fit("compressor",pos(f,-.17,bottom-.563,.026))
			elif sample>.848 and level==0:fit("bars",window_frame.scaled_local(Vector3(gap/1.717,1.,1.)))
		y0=top
	panel(f,-w*.5,w*.5,y0,height,block_color,coat)

func bay(f:Transform3D,w:float,role:String)->void:
	var bump:=.95
	if role=="flat":bump=.188
	if role=="loggia":bump=.3
	if role=="splay":bump=.779
	var full:bool=role in ["flat","splay","ribbon"] or key=="m18a"
	var splayed:=role=="splay"
	var bevel:=.517 if splayed else 0.
	var broad:=w-2.*bevel-.17
	var plate:=panel_color
	panel(f,-w*.5,w*.5,footing,height,block_color.darkened(.22),coat)
	if full:
		var low:=pos(f,0.,0.,bump*.383)
		part(low,Vector3(0,-2.,0),broad+.17,footing+2.,bump*.826,skirt_color,"footing")
		if bump>.32:rect(low,broad+.138,bump*.87)
	for level in count:
		var y:=footing+level*STOREY
		var g:=pos(f,0,y,0.)
		if role=="loggia" and level==0:
			undercroft(g,w)
			continue
		if not full and level==0:
			glass(pos(g,0,.802,.026),minf(w-.56,1.93),1.53,2)
			continue
		var old:=dice.randf()
		var tone:=plate
		var glaze:=1.63
		var shade:=.98
		if role=="plain" and old<.25:
			tone=Color("78928a") if old<.07 else (Color("a7886f") if old<.178 else Color("626d82"))
		if key=="lz1":tone=plate.lerp(block_color,.43+old*.23)
		if key=="lz3":tone=plate.darkened(old*.05)
		if key=="lz2":tone=plate
		if key=="m16":tone=[Color("82947c"),Color("c7c7ba"),panel_color,Color("798591")][floori(old*3.99)]
		if key in ["m2b","m18a","m14"]:tone=plate
		if key=="m14":glaze=1.41
		if key=="m2b":
			shade=.735
			tone=block_color.lerp(Color("d4b578"),.66) if level==0 else block_color.darkened(.053)
		if role=="ribbon":glaze=1.541
		if SHEETS.has(key):tone=Color(SHEETS[key][floori(old*SHEETS[key].size()*.999)])
		var mat:="steel_wall" if (old<.31 and role=="plain") or SHEETS.has(key) else "paint"
		if key=="m2b":mat=coat
		if key=="m18a" and level==0:
			tone=trim_color
			mat=coat
		var side:=bump*.515
		part(g,Vector3(0,-.055,side),broad+.102 if splayed else w-.062,.134,bump+.087,STONE_GREY,"stone")
		part(g,Vector3(0,.067,bump),broad+.1,shade-.046,.114,tone,mat)
		part(g,Vector3(0,shade+glaze+.03,bump),broad+.101,STOREY-shade-glaze-.087,.117,tone,mat)
		var frames:=clampi(roundi(broad/.985),2,7)
		glass(pos(g,0,shade,bump-.057),broad,glaze+.053,frames,old>.58)
		for s:int in [-1,1]:
			if splayed:
				var p:=Vector3(s*(broad*.5+.047),0,bump)
				var q:=Vector3(s*(w*.5-.024),0,0.)
				var mid:=g.translated_local((p+q)*.5).rotated_local(U,s*atan2(bump,bevel))
				var len:=p.distance_to(q)
				part(mid,Vector3(0,-.04,0.),len+.049,STOREY,.098,block_color,coat)
				if old>.424:
					part(mid,Vector3(0,shade-.037,.063),.578,glaze+.042,.064,EDGE,"enamel")
					pane(pos(mid,.0,shade,.103),.477,glaze-.124)
			else:
				var thick:=.135 if key in ["m18a","lz3"] else .086
				var cheek:=Color("80503f") if key=="lz2" else (Color("e2ddd0") if key=="lz3" else block_color)
				part(g,Vector3((w*.5-.066)*s,-.016,side),thick if key!="lz2" else .34,STOREY,bump+.088,cheek,coat if key!="lz3" else "paint")
			part(g,Vector3((broad*.5+.023)*s,shade,bump-.004),.086,glaze+.096,.125,EDGE,"enamel")
		if key=="lz3":
			for i in 14:
				part(g,Vector3(-broad*.459+broad*i*.0706,.174,bump+.066),.111,.556,.1,PALE,"paint")
		part(g,Vector3(0,shade-.045,bump+.034),broad+.11,.059,.19,ALU,"steel")
	part(f,Vector3(0,footing+count*STOREY,bump*.479),w+.036,.132,bump+.31,trim_color,"metal")

func infill(f:Transform3D,x0:float,x1:float,mat:=coat)->void:
	var top:=footing
	if key=="m2b":
		top+=STOREY
		panel(f,x0,x1,footing,top,block_color.lerp(Color("d4b578"),.66),coat)
	# The stone chips of the texture are bluish, those of the picture warm.
	panel(f,x0,x1,top,height,block_color*Color("fff8ea") if mat=="sv_chip" else block_color,mat)

func frontage(f:Transform3D,width:float,pattern:Array,doors_:Array)->void:
	wall_base(f,width)
	pattern.sort_custom(func(a,b):return a[0]<b[0])
	var cursor:=-width*.5
	var stop:=width*.5
	for i in pattern.size():
		var x:float=pattern[i][0]
		var role:String=pattern[i][1]
		var half:float=pattern[i][2]*.5
		var end:=minf(stop,x+half)
		var edge:=maxf(cursor,x-half)
		if edge>cursor:infill(f,cursor,edge)
		if end-edge>.435:
			var g:=pos(f,(edge+end)*.5,0.,0.)
			if role=="blank":infill(f,edge,end,"sv_chip" if key=="sv4" else coat)
			elif role in ["plain","ribbon","splay","flat","loggia"]:bay(g,end-edge,role)
			else:column(g,end-edge,role,doors_.find(x))
		cursor=maxf(end,cursor)
	if cursor<stop:infill(f,cursor,stop)
	if key in ["sv4","sv6"]:seams(f,width,pattern)
	if width>8. and not key in ["ku","sv4","sv6"]:
		# Folded downspouts with a short swan-neck under the eave.
		for s:int in [-1,1]:
			var x:float=s*(width*.5-.33)
			var pos3:=func(y:float,z:float)->Vector3:return f*Vector3(x,y,z)
			pipe([pos3.call(.267,.377),pos3.call(.502,.106),pos3.call(height-.612,.106),pos3.call(height-.252,.289),pos3.call(height-.052,.289)],.061,Color("949691"),"steel",9)
			for j in count:
				var y:=j*STOREY+1.482
				rod(pos3.call(y,.106),pos3.call(y+.082,.106),.073,ZINC,"steel",8)

func fill_interval(p:Array,start_x:float,end_x:float,on_front:bool,group:int)->void:
	var length:=end_x-start_x
	if length<1.46:return
	var n:=maxi(1,roundi(length/3.19))
	var lodge:=key in ["m16","m18a","m18","kp","lz1","lz2","lz3","lz4","lz5"]
	if key=="m2b" and on_front:
		if length<5.4:return
		if group>0:
			p.append([start_x+1.965,"splay",3.904])
			start_x+=4.01
		if group<3:
			p.append([end_x-1.965,"splay",3.904])
			end_x-=4.01
		if end_x-start_x<1.6:return
		length=end_x-start_x
		n=maxi(1,roundi(length/3.27))
	if key in ["lz3","lz1","m18a","m16"] and length>14.73:
		var margin:=.131
		var sz:=clampf(length*.327,4.12,6.53)
		var gap:=length-2.*(sz+margin)
		var role:="plain" if key=="m18a" else "ribbon"
		for pos_x:float in [start_x+margin+sz*.5,end_x-margin-sz*.5]:
			p.append([pos_x,role,sz])
		for i in 2:
			p.append([start_x+margin+sz+gap*(i+.5)*.5,"room",minf(gap*.5-.17,2.1)])
		return
	var bunched:=key in ["lz1","lz3","m16","m18a","m14"] and length>7.736
	if key=="m14" and on_front and length>14.:
		p.append([-.574,"flat",4.164])
		for x:float in [-6.715,-4.25,3.519,5.935]:
			p.append([x,"w3" if absf(x)>5. else "room",2.32])
		return
	if bunched:
		var size:=clampf(length*.41,4.43,6.14)
		var no:=roundi((length-size)/3.12)
		var middle:=clampi(floori(no*.5),0,no)
		var margin:=(length-size)/no
		for i in no+1:
			if i==middle:
				p.append([start_x+margin*middle+size*.5,"ribbon" if key in ["lz1","lz3","m16"] else "plain",size-.15])
			else:
				var x:=start_x+(i+.5)*margin
				if i>middle:x+=size-margin
				p.append([x,"room",minf(margin-.17,2.246)])
		return
	for i in n:
		var size:=length/n
		var x:=start_x+(i+.5)*size
		var kind:="w3" if posmod(group+i,3)==1 else "room"
		if lodge and n>=2 and i%4==1:kind="plain"
		if kind=="plain" and size<2.38:kind="room"
		p.append([x,kind,minf(size-.148,2.91 if kind=="plain" else 2.224)])

# Ground floor under a stack of loggias: bricked up with a steel door in one
# half of the pair, an open recess in the other.
func undercroft(g:Transform3D,w:float)->void:
	if t.restoring:return
	if g.origin.x*g.basis.x.x+g.origin.z*g.basis.x.z>side_mark:
		part(g,Vector3(0,-.7,.15),w-.1,STOREY+.6,.3,block_color.lightened(.08),"brickw")
		part(g,Vector3(-.3,-.5,.31),1.05,2.1,.05,Color("3b3433"),"enamel")
	else:
		part(g,Vector3(0,-.1,.02),w-.3,STOREY-.35,.04,block_color.darkened(.62),"brickw")
		if key=="sv1":
			for i in 14:part(g,Vector3((w-.5)*(i/13.-.5),-.1,.2),.03,STOREY-.4,.03,Color("6d6c66"),"enamel")
			for y: float in [.3,1.3,2.2]:part(g,Vector3(0,y,.2),w-.4,.03,.03,Color("6d6c66"),"enamel")
		part(g,Vector3(0,-.7,.17),w-.1,.75,.26,skirt_color,"stone")

# Open joints between the wall panels, dark on no. 6 and pale on no. 4.
func seams(f:Transform3D,width:float,pattern:Array)->void:
	if t.restoring:return
	var col:=Color("453f3a") if key=="sv6" else Color("b9a684")
	var wide:=.075 if key=="sv6" else .034
	for level in range(0,count+1):
		part(f,Vector3(0,minf(footing+STOREY*level-.03,height-.3),0),width,wide,.024,col,"paint")
	var at:=[-width*.5+.04,width*.5-.04]
	for i in pattern.size()-1:
		at.append((float(pattern[i][0])+float(pattern[i][2])*.5+float(pattern[i+1][0])-float(pattern[i+1][2])*.5)*.5)
	for x:float in at:part(f,Vector3(x,footing,0),wide,height-footing-.24,.024,col,"paint")

func suvorova_pattern(w:float,entries:Array,front:bool)->Array:
	var p:=[]
	if key in ["sv1","sv2"]:
		if front:
			# Yard side, not visible in any picture: windows only.
			var left:=-w*.5+.3
			for i in entries.size()+1:
				var right:float=w*.5-.3 if i==entries.size() else float(entries[i])-1.1
				var n:=maxi(1,roundi((right-left)/3.2))
				for j in n:p.append([left+(right-left)*(j+.5)/n,"w3" if j%3==1 else "room",2.4])
				if i<entries.size():
					p.append([entries[i],"door",2.143])
					left=float(entries[i])+1.1
			return p
		for s:int in [-1,1]:
			p.append([s*3.25,"loggia",6.1])
			if key=="sv2":
				for x:float in [13.7,26.3]:p.append([s*x,"plain",3.3])
				for x:float in [8.,10.8,17.,20.,23.,29.2]:p.append([s*x,"room",2.2])
			else:
				p.append([s*28.6,"loggia",4.4])
				for i in 6:p.append([s*(8.2+3.*i),"w3" if i%3==1 else "room",2.4])
		return p
	if front:
		var edge:=-w*.5
		for i in entries.size():
			var x:float=entries[i]
			var last:=w*.5 if i==entries.size()-1 else (x+float(entries[i+1]))*.5
			p.append([x,"door",2.143])
			for side:int in [-1,1]:
				var room:=(x-edge if side<0 else last-x)-1.12
				var n:=maxi(1,roundi(room/2.95))
				for j in n:p.append([x+side*(1.12+room*(j+.5)/n),"plain" if j==1 else "room",room/n-.12])
			edge=last
		return p
	# Panels of 3.13 m: one wide window, then two narrow ones and a balcony.
	var n:=roundi(w/3.13)
	for i in n:
		var kind:String=["w3","room","room","plain","room","room","plain","room","room","w3"][i%10]
		p.append([(i+.5)*w/n-w*.5,kind,w/n-.1])
	return p

func pattern_for(w:float,entries:Array,front:bool)->Array:
	if key.begins_with("sv"):return suvorova_pattern(w,entries,front)
	var p:=[]
	var left:=-w*.5+.313
	var right:=w*.5-.313
	var index:=0
	var door_width:=2.143
	if key in ["m2g","m2a","m4"]:
		# A narrow stair with tall, dark divided windows, two flats per floor.
		for s:int in [-1,1]:
			p.append([s*7.006,"w3",2.512])
			p.append([s*3.098,"room",2.442])
		p.append([entries[0] if front else 0.,"door" if front else "room",door_width])
		return p
	if front:
		for x:float in entries:
			fill_interval(p,left,x-door_width*.5-.03,true,index)
			p.append([x,"door",door_width])
			left=x+door_width*.5+.03
			index+=1
		fill_interval(p,left,right,true,index)
	elif key=="lz2":
		# Loggias at both ends and a pair in the middle, windows between them.
		for x:float in LOGGIAS_2:p.append([x,"plain",4.2])
		for s:int in [-1,1]:
			for i in 4:p.append([s*(6.9+5.72*i),"w3" if i in [0,3] else "room",2.4])
		return p
	else:
		var n:=maxi(1,roundi(w/(13.52 if key=="m18a" else 18.)))
		for i in n:
			var sz:=(right-left)/n
			fill_interval(p,left+sz*i,left+sz*(i+1),false,i)
	return p

func end_face(f:Transform3D,width:float)->void:
	var slots:=[]
	if key in ["sv4","sv6"]:
		for s:int in [-1,1]:
			slots.append([s*1.55,"room",3.])
			slots.append([s*4.6,"blank",3.])
	if key in ["lz1","lz3","kp","m18","m16","lz25","m2b"]:
		slots.append([-width*.23,"room",2.01])
		if key in ["lz1","kp","m16","lz25"]:slots.append([width*.256,"room",2.122])
	frontage(f,width,slots,[])
	if key=="lz2":column_mural(f,width)
	elif key=="m18a":
		part(f,Vector3(0,footing,.036),width,height-footing-.101,.118,Color("abc6dd"),"concrete_panel")
		part(f,Vector3(0,footing,.117),width,.628,.112,trim_color,"brickw")
	elif key in ["m2a","m4","m2g"]:
		for s:int in [-1,1]:
			part(f,Vector3(s*(width*.5-.135),footing,.008),.252,height-footing-.19,.131,trim_color,"brickw")
	if key=="lz5":
		part(f,Vector3(0,footing,.035),width,.681,.083,Color("3b527a"),"brickw")
	if key in ["m4","m2g","m2a","m2b","lz1","lz5","lz3","m14","kp"]:
		riser(f,width)

# Painted end of no. 2: a green column with volutes between toothed edges,
# from the panoramas at the shop and at the corner of Sportivny Posyolok.
func column_mural(f:Transform3D,width:float)->void:
	var green:=Color("7f9a45")
	panel(f,-width*.5,width*.5,footing,height-.177,Color("d3d6c6"),"plaster",.03)
	if t.restoring:return
	var rows_:=floori((height-footing-.5)/.72)
	for s:int in [-1,1]:
		panel(f,s*(width*.5-.13)-.13,s*(width*.5-.13)+.13,footing,height-.177,green,"plaster",.045)
		for i in rows_:
			var x:float=s*(width*.5-.53)
			panel(f,x-.53,x+.53,footing+.18+i*.72,footing+.6+i*.72,green,"plaster",.05)
	panel(f,-width*.5,width*.5,height-.62,height-.177,green,"plaster",.048)
	var neck:=footing+(height-footing)*.66
	for x:float in [-2.45,-1.,1.,2.45]:panel(f,x-.52,x+.52,footing,neck,green,"plaster",.047)
	# Abacus, cushion and the two scrolls.
	panel(f,-3.5,3.5,neck+3.15,neck+3.62,green,"plaster",.047)
	panel(f,-3.9,3.9,neck+1.75,neck+2.65,green,"plaster",.047)
	for s:int in [-1,1]:
		ring(f*Vector3(s*2.75,neck+1.42,.05),f.basis.z,.92,.2,green,"paint",22,5)
		panel(f,s*2.55-.42,s*2.55+.42,neck+1.2,neck+1.62,green,"plaster",.049)

# Brick gables over the loggias on the road side of no. 2.
func loggia_gable(f:Transform3D,x:float,w:float)->void:
	if t.restoring:return
	var brick:=Color("80503f")
	var g:=pos(f,x,height-.12,.0)
	part(g,Vector3(0,-.75,.49),w+.1,.95,1.04,brick,coat)
	var a:=g*Vector3(-w*.5-.1,.2,1.02)
	var b:=g*Vector3(w*.5+.1,.2,1.02)
	var c:=g*Vector3(0,1.75,1.02)
	t.quad(coat,a,b,c,c,brick,Rect2(0,0,w,1.55))
	var back:=-3.2*g.basis.z
	t.quad("steel_wall",a+back,a,c,c+back,Color("5e5557"),Rect2(0,0,3.2,2.6))
	t.quad("steel_wall",b,b+back,c+back,c,Color("5e5557"),Rect2(0,0,3.2,2.6))
	# Blind arch of pale brick.
	var m:=g*Vector3(0,-.5,1.03)
	for i in 10:
		var p:=g*Vector3(cos(PI*i/10.)*1.15,-.5+sin(PI*i/10.)*1.35,1.03)
		var q:=g*Vector3(cos(PI*(i+1)/10.)*1.15,-.5+sin(PI*(i+1)/10.)*1.35,1.03)
		t.quad(coat,m,p,q,q,block_color,Rect2(0,0,1.1,1.1))

func riser(f:Transform3D,w:float)->void:
	var len:=w*.5
	var x:=w*.262
	var q:=func(u:float,y:float)->Vector3:return f*Vector3(u,y,.164)
	pipe([q.call(-len,2.638),q.call(x-.316,2.638),q.call(x,2.372),q.call(x,.519)],.047,GAS,"enamel",9)
	rod(q.call(x,.735),q.call(x,.884),.081,GAS.darkened(.21),"steel",8)
	for i in 4:
		var u:float=lerpf(-len+.425,x-.751,i/3.)
		rod(q.call(u,2.638),f*Vector3(u,2.638,0),.021,ZINC,"steel",7)

func core_section(f:Transform3D,left:float,right:float,rear:float,front:float,apts:Array,show_left:bool,show_right:bool,roof:Color)->void:
	var w:=right-left
	var d:=front-rear
	var section:=pos(f,(left+right)*.5,0,(front+rear)*.5)
	var local:=[]
	for x:float in apts:
		if x>=left and x<right:local.append(x-.5*(left+right))
	var outside:=pos(section,0.,0.,d*.5)
	var rear_frame:=pos(section,0.,0.,-d*.5,PI)
	frontage(outside,w,pattern_for(w,local,true),local)
	frontage(rear_frame,w,pattern_for(w,[],false),[])
	if key=="lz2":
		for x:float in LOGGIAS_2:loggia_gable(rear_frame,x,4.2)
	if key in ["m14","m16","lz1","lz3","lz4","m2b"]:
		var h:=3.557 if key!="m2b" else 4.322
		var pipe_color:=GAS.lerp(Color("8e805e"),.426)
		rod(outside*Vector3(-w*.5,h,.236),outside*Vector3(w*.5,h,.236),.051,pipe_color,"enamel",8)
		var n:=ceili(w/5.186)
		for j in n:
			var x:float=w*((j+.5)/n-.5)
			rod(outside*Vector3(x,h,.021),outside*Vector3(x,h,.257),.024,pipe_color,"enamel",6)
	if key=="m2b":
		for x:float in local:
			for side:int in [-1,1]:
				var u:float=x+side*2.965
				var cellar:=pos(outside,u,.548,.8)
				part(cellar,Vector3.ZERO,2.669,.395,.243,skirt_color,"stone")
				part(cellar,Vector3(0,.06,.133),2.245,.256,.043,DARK,"steel")
				for j in 17:part(cellar,Vector3(-1.082+j*.135,.074,.166),.022,.243,.022,GRAPHITE,"enamel")
			fit("dish",pos(outside,x+4.539,height-1.855,.653,.128))
		panel(outside,-w*.5,w*.5,height-1.05,height-.113,trim_color,"brickw",.029)
		for x:float in local:
			for side:int in [-1,1]:part(outside,Vector3(x+side*3.077,height-.598,.586),2.737,.69,.677,trim_color,"brickw")
	for signum:int in [-1,1]:
		var edge:=pos(section,signum*w*.5,0.,0.,signum*PI*.5)
		if (signum==-1 and show_left) or (signum==1 and show_right):
			end_face(edge,d)
		else:
			panel(edge,-d*.5,d*.5,-3.6,footing,skirt_color,"footing")
			panel(edge,-d*.5,d*.5,footing,height,block_color,coat)
	if key in ["m2a","m2g","m4","lz3","m18a","m18","lz4","lz2","lz5"]:
		var shape:=PackedVector2Array()
		for q:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			shape.append(Town.v2(section*Vector3(q.x*w*.5,0,q.y*d*.5)))
		if not t.restoring:t.poly_hip(shape,section.origin.y+height-.02,roof,[section.origin.x,section.origin.z,w,d,-section.basis.get_euler().y])
	else:
		part(section,Vector3(0.,height-.17,0.),w+.119,.19,d+.133,roof,"slate")
		for s:int in [-1,1]:
			part(section,Vector3(0.,height-.041,s*(d*.5-.028)),w+.041,.22,.227,trim_color,"brickw")
			part(section,Vector3(0.,height+.164,s*(d*.5-.028)),w+.105,.038,.304,ALU,"steel")
		var n:=maxi(1,floori(w/9.93))
		for j in n:
			var u:float=((j+.5)/n-.5)*w
			var yoffset:=1.187 if j%2==0 else .719
			var p:=pos(section,u,height,d*(-.116 if j%2 else .209))
			part(p,Vector3.ZERO,1.055,yoffset,.751,block_color.darkened(.239),coat)
			part(p,U*yoffset,1.21,.084,.945,ZINC,"steel")
			vent(pos(p,0.,yoffset-.289,.38),.661,.201)
	rect(section,w,d)

func cottage(b:Dictionary,f:Transform3D)->void:
	# The private address on the bend is distinct from the multifamily
	# block at the other end of the lane.
	var w:float=b.rect[2]
	var depth:float=b.rect[3]
	var a:=pos(f,0.,0.,depth*.5)
	var h:=3.614
	part(f,Vector3(0,-1.,0),w,1.61,depth,skirt_color,"stone")
	part(f,Vector3(0,.61,0),w,h-.61,depth,Color("ac9f85"),"planks")
	for s:int in [-1,1]:
		var wall:=pos(f,0.,0.,s*depth*.5,0. if s==1 else PI)
		var side:=pos(f,s*w*.5,0.,0.,s*PI*.5)
		for i:int in [-1,0,1]:
			var u:float=i*2.489
			glass(pos(wall,u,1.22,.034),1.351,1.489,2)
			part(wall,Vector3(u,2.725,.093),1.56,.107,.166,EDGE,"enamel")
			if i!=0:glass(pos(side,u,1.31,.04),1.319,1.37)
		var l:=Vector3(-w*.5,h,0.)
		var r:=Vector3(w*.5,h,0.)
		var peak:=U*(h+2.752)
		t.quad("planks",wall*l,wall*r,wall*peak,wall*peak,Color("798d92"),Rect2(0,0,w,2.75))
		part(wall,Vector3(0.,h,.092),w+.273,.196,.183,Color("7e999e"),"paint")
		part(wall,Vector3(0.,h+.496,.03),1.,1.221,.106,EDGE,"enamel")
		glass(pos(wall,0.,h+.54,.093),.848,1.087)
		var span:=w*.5+.464
		var leg:=Vector2(span,2.88).length()
		var g:=pos(f,s*span*.5,h+1.285,0.).rotated_local(B,-s*atan2(2.88,span))
		part(g,Vector3.ZERO,leg,.179,depth+.856,Color("676158"),"metal")
	part(f,Vector3(w*.152,h+1.684,-.783),.614,1.421,.667,block_color,"brickw")
	part(f,Vector3(w*.152,h+3.073,-.783),.753,.086,.756,ALU,"steel")
	rect(f,w,depth)
	# Corrugated fence along the corner, with a timber gate on the side.
	var track:=[Vector2(8.67,-6.84),Vector2(8.67,6.884),Vector2(6.622,8.52),Vector2(-8.157,8.52)]
	for i in track.size()-1:
		var p:Vector3=f*Vector3(track[i].x,0.,track[i].y)
		var q:Vector3=f*Vector3(track[i+1].x,0.,track[i+1].y)
		var joints:=ceili(p.distance_to(q)/2.433)
		var v:=(q-p).normalized()
		var basis:=Basis(v,U,v.cross(U))
		for j in joints:
			var A:=p.lerp(q,float(j)/joints)
			var E:=p.lerp(q,float(j+1)/joints)
			var mid:=(A+E)*.5
			mid.y=t.world.ground(mid.x,mid.z)
			A.y=t.world.ground(A.x,A.z)
			var post:=Transform3D(basis,A)
			var panel_frame:=Transform3D(basis,mid)
			var color:=Color("634731") if i==0 and j<2 else Color("754339")
			part(panel_frame,Vector3(0.,-.139,0.),A.distance_to(E),1.624,.069,color,"steel_wall")
			part(panel_frame,Vector3(0.,1.476,0.),A.distance_to(E),.035,.112,Color("78443c"),"steel")
			part(post,Vector3(0.,-.128,0.),.112,1.742,.112,GRAPHITE,"steel")
		t.rail(Town.v2(p),Town.v2(q))
	var front_gate:=pos(a,-5.623,0.,3.319)
	part(front_gate,Vector3(.0,.726,.098),.491,.317,.113,Color("37536d"),"enamel")

func lodge(b:Dictionary,f:Transform3D)->void:
	var w:float=b.rect[2]
	var d:float=b.rect[3]
	var p:=[]
	for u:float in b.mz_doors:p.append([u,"door",2.199])
	for u:float in [-2.919,-.327,5.222,7.542]:p.append([u,"room",2.198])
	frontage(pos(f,0.,0.,d*.5),w,p,b.mz_doors)
	var rear:=pos(f,0.,0.,-d*.5,PI)
	frontage(rear,w,pattern_for(w,[],false),[])
	for s:int in [-1,1]:
		var edge:=pos(f,s*w*.5,0.,0.,s*PI*.5)
		end_face(edge,d)
		var cap:=edge*Vector3(0,height+1.981,0)
		t.quad("planks",edge*Vector3(-d*.5,height,0.),edge*Vector3(d*.5,height,0.),cap,cap,trim_color,Rect2(0,0,d,1.981))
		var span:=d*.5+.327
		var rise:=2.158
		var length:=Vector2(span,rise).length()
		var face:=pos(f,0.,height+.868,s*span*.5).rotated_local(R,s*atan2(rise,span))
		part(face,Vector3.ZERO,w+.583,.151,length,Color("a7a5a2"),"metal")
		part(f,Vector3(s*5.56,height+1.116,1.337),.615,1.555,.631,block_color,"brickw")
		part(f,Vector3(s*5.56,height+2.671,1.337),.736,.092,.777,ZINC,"steel")
	rect(f,w,d)

func build(b:Dictionary)->void:
	key=b.mz
	var colorway:Array=COLORWAYS[key]
	block_color=Color(colorway[0])
	skirt_color=Color(colorway[1])
	trim_color=Color(colorway[2])
	hood_color=Color(colorway[3])
	panel_color=Color(colorway[4])
	count=int(b.lv)
	dice.seed=int(b.id)^4425
	footing=.732 if key!="lz25" else .45
	if key=="m2b":footing=1.328
	if key=="lz5":footing=1.025
	height=footing+STOREY*count+.338
	# No. 3 is of rendered panels, no. 2 of brick with painted ends.
	if key=="sv4" and not t.mats.has("sv_chip"):
		t.wallmat("sv_peel","plaster_grey_04",3.3,.262,.0,.93,.0,1.2)
		t.mats.sv_peel.set_shader_parameter("masonry",true)
		t.mats.sv_peel.set_shader_parameter("finish_type",3)
		t.mats.sv_peel.set_shader_parameter("pattern",1.)
		# Coarse stone chips under old whitewash on the blank panels of the end wall.
		t.wallmat("sv_chip","gravel_floor_02",2.35,.35,.0,.94,.0,1.3)
		t.mats.sv_chip.set_shader_parameter("masonry",true)
		t.mats.sv_chip.set_shader_parameter("finish_type",3)
		t.mats.sv_chip.set_shader_parameter("pattern",.7)
	coat="concrete_panel" if key in ["lz3","sv6"] else ("sv_peel" if key=="sv4" else "brickw")
	var r:Array=b.rect
	var f:=Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	var w:float=r[2]
	var d:float=r[3]
	var rear_x:=-f.basis.x
	side_mark=f.origin.x*rear_x.x+f.origin.z*rear_x.z
	var roof:=Color(b.roof)
	match key:
		"ku":cottage(b,f)
		"lz25":lodge(b,f)
		"lz1":
			core_section(f,-w*.5,-51.02,-4.31,7.94,b.mz_doors,true,false,roof)
			core_section(f,-51.02,54.04,-7.788,3.291,b.mz_doors,false,false,roof)
			core_section(f,54.04,w*.5,-5.92,7.78,b.mz_doors,false,true,roof)
		"m18a":
			core_section(f,-w*.5,-21.26,-5.01,7.43,b.mz_doors,true,false,roof)
			core_section(f,-21.26,w*.5,-7.432,3.849,b.mz_doors,false,true,roof)
		_:core_section(f,-w*.5,w*.5,-d*.5,d*.5,b.mz_doors,true,true,roof)
