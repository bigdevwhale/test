extends "res://game/streets/kuibysheva_shops.gd"
## Individual private houses around the bend in Sovetskaya and the small
## paired blocks on Druzhby Narodov. Member dimensions are in metres.

func start() -> void:
	if not t.mats.has("ks_precast"):
		super.start()
		market_materials()
	else:
		materials(1957)
	var folded := ShaderMaterial.new()
	folded.shader = preload("res://game/sh/sovetskaya_metal.gdshader")
	t.world.feed(folded)
	t.mats.sov_folded = folded
	for source in [t.d.houses,t.world.city.houses]:
		for original: Dictionary in source:
			if not original.has("sov"):continue
			# The two street sets share window, door, roof and railing parts.
			var item := original.duplicate()
			item.ks_frame = original.sov_frame
			item.ks_doors = original.sov_doors
			item.ks = original.sov
			model_sites[item.ks] = item

# Wall, material, plinth and enclosure, windows across, pitch, dormers.
# The shorter side of 5 faces the alley and 6 has a deep wooden porch.
const VILLAS := {
	"v4": ["c6b7a4","brickw","8f705c","765042",4,2.55,0],
	"v5": ["aa5038","brickw","9a6659","9f615f",3,2.96,2],
	"v6": ["886145","planks","827066","62362f",2,3.54,1],
	"v7": ["d8c8a9","planks","a47959","2c6652",3,2.72,1],
	"v8": ["a9583b","brickw","806451","87332e",3,3.47,1],
	"v10":["aa6640","brickw","876044","6c3e36",3,3.11,0],
	"v11":["ad5d37","brickw","77433a","397555",3,3.27,1],
	"v13":["ddd7bd","planks","7c7261","446860",4,2.52,0],
	"v16":["b0664a","brickw","704635","6b3638",4,3.41,1],
	"v18":["cfad81","brickw","714036","73393b",3,2.68,0],
	"v19":["cb8e6e","brickw","885d4d","754540",3,3.78,1],
	"v20":["c7c6bb","planks","615b54","456c76",3,2.91,0],
	"v21":["b47a5a","brickw","73544b","854437",3,3.03,1],
	"v22":["d8c2a7","brickw","8b7565","557266",6,2.64,2],
	"v24":["c2bbb3","brickw","655454","7c4944",4,2.74,0],
	"v25":["d4b88e","planks","69564c","784a38",3,3.4,1],
	"v26":["c1936c","brickw","754d41","7f513d",3,3.61,1],
	"v27":["cdbca9","brickw","836961","506a5c",3,2.4,0],
	"v28":["b36847","brickw","874e3a","78382f",6,3.47,2],
	"v29":["ded5b4","plaster","947554","516b65",2,2.97,1],
	"v30":["d4be99","brickw","694239","733a34",3,3.02,0],
	"v31":["a96246","brickw","7b4e43","6e3c36",3,3.34,1],
	"v32":["d1b987","planks","655d53","7b4941",4,2.59,0],
	"v33":["cba774","brickw","745642","674741",3,3.33,1],
	"v34":["d0b38b","brickw","866443","387164",5,3.09,0],
	"v35":["d3d0be","plaster","886754","7d473f",3,3.06,1],
	"v36":["ab573d","brickw","704a3e","753735",4,3.41,2],
	"v37":["cb895e","brickw","6d5747","7e4033",5,3.17,0],
	"v39":["c1ae95","plaster","886c51","763d33",4,3.8,1],
	"v41":["aa5537","brickw","734638","7c3d34",4,3.56,2],
}

func _prototype(key: String) -> void:
	var f := Transform3D.IDENTITY
	match key:
		"xbar_black":
			for s: float in [-1.,1.]:
				part(f,Vector3(.986*s,-.113,0),.051,1.124,.054,GRAPHITE,"enamel")
				rod(Vector3(-.951,.527+.356*s,.0),Vector3(.951,.527-.356*s,.0),.021,GRAPHITE,"enamel",6,-1,false)
			for y: float in [.164,.886]:
				part(f,Vector3(0,y,0),2.017,.047,.052,GRAPHITE,"enamel")
		"scroll":
			for s: float in [-1.,1.]:
				var p := Vector3.ZERO
				for j in 17:
					var alpha := float(j)*.42
					var r := .237-j*.0114
					var q := Vector3((.08+.31+cos(alpha)*r)*s,.42+sin(alpha)*r,.069)
					if j>0:rod(p,q,.012,SMOKE,"enamel",5,-1,false)
					p = q
				pipe([Vector3(s*.82,.111,.066),Vector3(s*.629,.44,.066),
						Vector3(s*.34,.732,.066),Vector3(0,.944,.066)],.014,SMOKE,"enamel",5)
				pipe([Vector3(s*.565,.165,.067),Vector3(s*.259,.196,.067),
						Vector3(0,.519,.067)],.012,SMOKE,"enamel",5)
				ring(Vector3(s*.711,.254,.067),B,.063,.012,SMOKE,"enamel",9,4)
			for s: float in [-1.,1.]:
				for i in 4:
					var y := 1.227 if i%2==0 else .069
					var tr := pos(f,s*(.949-i*.285),y,.065)
					part(tr.rotated_local(B,.785),Vector3(0,-.038,0),.071,.074,.03,SMOKE,"enamel")
			ring(Vector3(0,.714,.067),B,.051,.011,SMOKE,"enamel",9,4)
		"latch":
			for y in [.21,1.72]:
				part(f,Vector3(0,y,.041),.199,.091,.031,GRAPHITE,"enamel")
				rod(Vector3(0,y-.038,.067),Vector3(0,y+.142,.067),.034,GRAPHITE,"steel",7)
		"blue_rail":
			for x in [-1.12,1.12]:
				part(f,Vector3(x,.0,.504),.044,.98,.955,BLUE,"sov_folded")
				part(f,Vector3(x,.967,.504),.072,.061,.975,IVORY,"enamel")
			part(f,Vector3(0,.0,.988),2.27,1.,.056,Color("284fa0"),"sov_folded")
			part(f,Vector3(0,.967,.988),2.322,.072,.097,IVORY,"enamel")
			part(f,Vector3(0,-.165,.502),2.316,.171,1.139,Color("d79d49"),"stone")
		_:
			super._prototype(key)

func _fence_leaf(f: Transform3D,w: float,colour: Color,h: float,plinth: float,rose: bool) -> void:
	var frame := Color("4a3835")
	if plinth>.04:
		part(f,Vector3(0,-.475,0),w+.011,plinth+.483,.296,Color("d4c6ac"),"brickw")
		part(f,Vector3(0,plinth-.061,0),w+.01,.086,.341,Color("c4b598"),"stone")
	part(f,Vector3(0,plinth,.01),w+.009,h-plinth,.043,colour,
			"enamel" if rose else "sov_folded")
	for y in [plinth,h-.036]:
		part(f,Vector3(0,y,-.021),w,.051,.113,frame,"enamel")
	if rose:
		var sc := pos(f,0,plinth,.0).scaled_local(Vector3(w/2.153,(h-plinth)/1.31,1.))
		add_part("scroll",sc)
	for x in [-w*.5,w*.5]:
		part(f,Vector3(x,-.274,0),.081,h+.327,.097,GRAPHITE,"enamel")

func _boundary(f: Transform3D,u0: float,u1: float,v: float,h: float,c: Color,
		rose: bool,piers: bool) -> void:
	var n := maxi(1,roundi(absf(u1-u0)/(2.32 if rose else 2.67)))
	for j in n:
		var p := ground_frame(f,lerpf(u0,u1,float(j)/n),v)
		var q := ground_frame(f,lerpf(u0,u1,float(j+1)/n),v)
		var a := p.origin.direction_to(q.origin)
		var frame := Transform3D(Basis(a,f.basis.z.cross(a),f.basis.z),(p.origin+q.origin)*.5)
		var foundation := .697 if rose else (.238 if piers else .048)
		_fence_leaf(frame,p.origin.distance_to(q.origin),c,h,foundation,rose)
		if piers and not rose:
			part(p,Vector3(0,-.178,0),.37,h+.275,.37,Color("d4b78e"),"brickw")
			part(p,Vector3(0,h+.075,0),.449,.102,.449,Color("6a4337"),"metal")
		if rose:ball(p.origin+U*(h+.093),Vector3(.059,.101,.059),SMOKE,"enamel",7)
		t.rail(Town.v2(p.origin),Town.v2(q.origin),minf(p.origin.y,q.origin.y)-.35,maxf(p.origin.y,q.origin.y)+h)

func _enclosure(b: Dictionary,n: int,tint: Color) -> void:
	var gate: Array = b.sov_gate
	var f := Transform3D(Basis(U,-gate[0]),block_frame(b).origin)
	var half: float = gate[2]*.5
	var mid: float = gate[3]
	var v: float = gate[1]
	var h := 2.051 if n==5 else (1.972 if n in [34,39,41] else 1.784)
	var piers := n in [4,5,11,16,19,24,28,30,31,34,36,37,39,41]
	var r := 2.021
	_boundary(f,-half,mid-r,v,h,tint,n==5,piers)
	_boundary(f,mid+r,half,v,h,tint,n==5,piers)
	if n in [5,6,7,8,10,11,19,28,34,39,41]:
		for s: float in [-1.,1.]:
			var edge := pos(f,half*s,0,v-.064,s*PI*.5)
			var side_wall := (s>0. and n in [5,6,11]) or (s<0. and n in [7,8,10])
			var extent := v+float(b.sov_frame[3])*.5+1.853 if side_wall else 3.66
			_boundary(edge,-extent if s<0. else .03,-.03 if s<0. else extent,0,h,tint,n==5,piers)
	var center := ground_frame(f,mid,v-.066)
	for s: float in [-1.,1.]:
		var leaf := pos(center,r*.5*s,.044,0)
		_fence_leaf(leaf,r-.018,tint,h-.063,.0,n==5)
		add_part("latch",pos(center,s*(r-.04),0,.017))
		if s<0.:
			part(leaf,Vector3(.856,.946,.066),.202,.061,.084,SILVER,"steel")
			part(leaf,Vector3(.79,.861,.039),.091,.23,.034,GRAPHITE,"enamel")
	t.rail(Town.v2(center.origin-r*f.basis.x),Town.v2(center.origin+r*f.basis.x),
			center.origin.y-.321,center.origin.y+h)
	var box_f := ground_frame(f,mid-(r+.433)*signf(mid),v)
	part(box_f,Vector3(0,1.02,.083),.356,.451,.162,Color("48586a"),"enamel")
	part(box_f,Vector3(0,1.436,.103),.406,.066,.207,Color("374860"),"enamel")
	part(box_f,Vector3(0,1.343,.179),.269,.032,.029,SMOKE)
	letters(str(n),pos(box_f,0,1.196,.178),.19,.114,IVORY,.012)
	if n in [6,7,10,11,20,27,30,31,34]:
		# The yellow service pipe sits directly over the gate on the
		# private lot. No span goes across the carriageway.
		var p := ground_frame(f,mid-r-.29,v-.48).origin
		var q := ground_frame(f,mid+r+.29,v-.48).origin
		var height := maxf(p.y,q.y)+3.42
		pipe([p-U*.239,Vector3(p.x,height,p.z),Vector3(q.x,height,q.z),q-U*.239],.051,GAS,"enamel",7)
		for a in [p,q]:
			rod(a+U*.887,a+U*.992,.094,PEWTER,"steel",7)
	if n in [6,11,16,24,29,30,32,39] and v>b.sov_frame[3]*.5+2.:
		for j in 3:
			plant(f,-mid+(j-1)*1.79,v-1.11,1.16,.877+j*.134)

func villa(b: Dictionary) -> void:
	var key: String = b.ks
	var n := int(key.substr(1))
	var values: Array = VILLAS[key]
	var wall := Color(values[0])
	var mat: String = values[1]
	var toe := Color(values[2])
	var front_count: int = values[4]
	var pitch: float = values[5]
	var tile := Color(b.roof)
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var base := .641 if n in [4,5,11,18,24,28,36] else .493
	var h := base+2.924*int(b.lv)+.288
	var gable: bool = values[6]>0
	rect(f,w,d)
	var entry_side := 3 if b.sov_gate[3]>0. else 2
	var cross := n in [6,7,8,11]
	var gable_side := 0 if n==5 else (3 if n in [6,11] else 2)
	if cross:entry_side=5-gable_side
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var count := front_count if j==0 else maxi(2,roundi(width/4.42))
		if n==8 and j==2:count = 3
		var span := width/count
		watertable(a,width,base,toe,"brickw" if n%2 else "stone")
		for level in int(b.lv):
			var surface := wall if level==0 else wall.lightened(.041)
			var bottom := base+level*2.924
			var high := bottom+2.924
			for i in count:
				var u := span*(i+.5)-width*.5
				var left := u-span*.5
				var right := u+span*.5
				if n==5 and j==gable_side:
					if level==0 or i==2:
						plane(a,left,right,bottom,high,surface,mat)
					else:
						var edge_x := u-.71 if i==0 else u-.369
						var ww := 4.137 if i==1 else 1.369
						opening(a,left,right,bottom,high,edge_x,bottom+.843,ww,1.557,surface,mat,2 if i==1 else 0)
						part(a,Vector3(edge_x,bottom+2.436,.034),ww+.538,.134,.139,toe,"brickw")
				elif (n==7 and j==2) or (n==8 and j==2 and i==2):
					plane(a,left,right,bottom,high,surface,mat)
				elif j==entry_side and i==(count>>1) and level==0:
					plane(a,left,right,bottom,high,surface,mat)
					entry(pos(a,u,0,.051),1.987,tile,3,1.09,COCOA,false,0.,false,1.036)
				elif (i+j+n)%5==0 and j!=0 and not (n==8 and j==2):
					plane(a,left,right,bottom,high,surface,mat)
					if level==0:grating(a,u,.321,.479,.178)
				else:
					var ww := minf(span-.611,1.414 if mat!="planks" else 1.119)
					opening(a,left,right,bottom,high,u,bottom+.799,ww,1.521,surface,mat)
					if mat=="planks":
						for s: float in [-1.,1.]:
							part(a,Vector3(u+s*(ww*.5+.053),bottom+.744,.039),.127,1.645,.124,IVORY,"wood")
						part(a,Vector3(u,bottom+2.331,.044),ww+.425,.168,.132,IVORY,"wood")
			if level==0 and b.lv>1:
				part(a,Vector3(0,high-.146,.044),width+.135,.131,.115,
						wall.lightened(.38) if n==5 else CREAM,"brickw")
		plane(a,-width*.5,width*.5,h-.292,h,wall,mat)
		part(a,Vector3(0,h-.134,.112),width+.422,.172,.347,IVORY,"enamel")
		if j<2:downpipe(a,width*.5-.319,h)
	var top := frame_at(f,w,d,0)
	if gable:
		var side := f if cross else pos(f,0,0,0,PI*.5)
		var gable_wall := frame_at(f,w,d,gable_side) if cross else top
		var deep := w if cross else d
		var across := d if cross else w
		roof(side,deep,across,h,pitch,tile,false,IVORY if n in [7,8] else wall,.387)
		var front := pos(gable_wall,0,h,.414)
		if n==5:
			var hole := front*Vector3(0,1.43,.014)
			rod(hole,hole+front.basis.z*.024,.308,SMOKE,"enamel",14)
			ring(hole+front.basis.z*.046,front.basis.z,.322,.058,CREAM,"stone",16,5)
		elif n==8:
			var dish := front*Vector3(.34,-.81,.374)
			rod(dish,dish+front.basis.z*.092,.321,IVORY,"enamel",15)
			rod(dish,dish-U*.499-front.basis.z*.518,.022,PEWTER,"steel",7)
			awning(pos(gable_wall,4.36,0,.074),3.48,1.216,2.47,VERMILION,true,false,.127)
		elif n==7:
			var porch := pos(gable_wall,-.77,0,.082)
			part(porch,Vector3(0,-.071,.568),4.664,2.476,1.121,Color("d4b68b"),"planks")
			var rooflet := pos(porch,0,2.993,.768).rotated_local(Vector3.RIGHT,.441)
			part(rooflet,Vector3(0,-.061,0),4.943,.132,1.83,Color("984c38"),"sov_folded")
			part(porch,Vector3(0,2.548,1.531),4.932,.141,.096,Color("742e28"),"enamel")
		else:
			window(pos(front,0,.426,.043),1.664 if n==6 else 1.141,1.215,2,.0,IVORY)
		if values[6]==2 and n!=5:
			var secondary := pos(front,-w*.23,-.241,.417)
			pediment(secondary,w*.423,pitch*.581,d*.554,wall,tile)
	else:
		roof(f,w,d,h,pitch,tile,n not in [10,34],wall,.42)
	var pipe_x := .217*w if n%2==0 else -.249*w
	var chimney := pos(f,pipe_x,h+pitch*.348,-1.33)
	add_part("flue",chimney.scaled_local(Vector3(.728,1.384,.789)))
	if n in [6,25,30,39]:
		var entry_f := frame_at(f,w,d,3) if n==6 else top
		var offset := -.39 if n==6 else w*.217
		var porch := pos(entry_f,offset,0,.084)
		var awning_d := 1.497 if n==6 else minf(1.877,b.sov_gate[1]-d*.5-.257)
		var canopy := pos(porch,0,2.541,awning_d)
		for s: float in [-1.,1.]:
			var p := ground_frame(entry_f,offset+s*1.467,awning_d)
			part(p,Vector3(0,-.171,0),.131,2.849,.131,WOOD,"planks")
		pediment(canopy,3.388,.746,awning_d+.631,wall,tile)
		doors(pos(porch,0,.398,.091),1.154,2.137,1,COCOA,.185,1.907)
	_enclosure(b,n,Color(values[3]))

const FRIENDS := {
	"d3":["dfcf9e","8a9295",[-8.011,-1.592,1.62,8.036],[1]],
	"d4":["e5d7a9","a59c83",[-8.113,-1.598,1.595,8.035],[0,2]],
	"d5":["ddc691","8a7b67",[-6.376,6.378],[0]],
	"d6":["e6cf93","88745b",[-6.286,6.377],[1]],
	"d7":["ddc58c","8f7a62",[-8.04,-1.591,1.591,8.08],[1,3]],
	"d8":["e8d597","918471",[-8.027,-1.592,1.6,8.123],[2]],
}

func friendship(b: Dictionary) -> void:
	var key: String = b.ks
	if key=="d2":
		_angled_brick(b)
		return
	var cfg: Array = FRIENDS[key]
	var wall := Color(cfg[0])
	var toe := Color(cfg[1])
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var base := .831 if key in ["d3","d4","d8"] else .667
	var height := base+6.142
	rect(f,w,d)
	var paired := w>24.
	for j in 4:
		var a := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var m := width*.5
		watertable(a,width,base,toe,"brickw")
		part(a,Vector3(0,base-.157,.067),width+.147,.172,.177,
				Color("3a62a0") if key not in ["d5","d7"] else COFFEE,"enamel")
		var n := (8 if paired else 6) if j==0 else (7 if j==1 else 3)
		var span := width/n
		for i in n:
			var u := span*(i+.5)-m
			var x0 := u-span*.5
			var x1 := u+span*.5
			var steps := false
			if j==1:
				for x: float in b.ks_doors:
					if absf(x+u)<span*.5+.414:steps=true
			var bay := j==0 and i in ([1,3,4,6] if paired else [1,4])
			var accent := j==0 and i in [2,n-3]
			if accent:
				part(a,Vector3(u,base+3.548,.047),span+.069,2.569,.143,Color("ede7d9"))
			for level in 2:
				var lower := base+2.931*level
				var high := lower+2.931
				var blank := (level==0 and steps) or (j>1 and i==1)
				if blank or (bay and level==1):
					plane(a,x0,x1,lower,high,wall,"plaster")
					continue
				var mid := pos(a,0,0,.146) if accent and level==1 else a
				if mid!=a:
					plane(a,x0,x1,lower,high,wall,"plaster")
					sill_shadow(pos(mid,u,lower+.737,0),1.284,1.651)
				else:
					opening(mid,x0,x1,lower,high,u,lower+.746,1.324,1.673,wall,"plaster",1)
			if i%2==0 and not steps:grating(a,u,base-.399,.559,.254)
		if j==1:
			for u: float in b.ks_doors:
				_friendship_entry(pos(a,-u,0,.08),Color(b.roof))
		if j==0:
			for i in cfg[2].size():
				var x: float = cfg[2][i]
				var tr := pos(a,x,base+2.913,.014)
				var bw := 3.08 if paired and i in [1,2] else 2.441
				if i in cfg[3]:
					balcony(tr,bw,Color("2c4f9a"),"closed",false,.976,2.988)
				else:
					t.blocks.room(pos(tr,.357,.751,.027),1.166,1.676)
					t.blocks.room(pos(tr,-.572,.054,.027),.737,2.359)
					add_part("blue_rail",tr.scaled_local(Vector3(bw/2.275,1.,1.)))
			if key in ["d3","d4","d7"]:add_cooler(a,-.42,base+2.316)
			porch_marker(a,"ДРУЖБЫ НАРОДОВ",key.substr(1),-m+1.013,base+2.677)
		plane(a,-m,m,height-.281,height,wall,"plaster")
		part(a,Vector3(0,height-.15,.156),width+.479,.167,.378,IVORY,"enamel")
		if j<2:
			for s: float in [-1.,1.]:downpipe(a,s*(m-.247),height)
	roof(f,w,d,height,1.961 if paired else 2.271,Color(b.roof),true,wall,.438)
	for s: float in [-1.,1.]:
		add_part("ventilator",pos(f,s*w*.184,height+1.01,-.911))
		plant(f,w*.363*s,d*.5+1.72,1.56,.783)

# These rear doors open onto a sloping courtyard. Follow its grade at the
# foot of the stairs while keeping the original timber vestibule.
func _friendship_entry(f: Transform3D,roof_tint: Color) -> void:
	var apron := ground_frame(f,0,1.686)
	var diff := f.origin.y-apron.origin.y
	var sill := clampf(.196-diff,0.,.327)
	var door := pos(f,0,sill,0)
	var height := maxf(.098,door.origin.y+.143-apron.origin.y)
	var count := clampi(ceili(height/.176),1,7)
	var rise := height/count
	var foot := pos(door,0,.143-height,0)
	flight(foot,2.476,1.074,count,rise,TAUPE,count>2)
	t.blocks.stairwell(door,true)
	awning(door,2.718,1.524,2.993,roof_tint,false,true,.117)
	part(door,Vector3(-1.165,.763,.256),.109,.877,.513,GRAPHITE,"enamel")
	part(door,Vector3(1.181,1.738,.08),.327,.216,.042,Color("284979"),"enamel")
	part(door,Vector3(1.181,1.818,.104),.215,.041,.013,IVORY,"enamel")

## Two storeys of pink and yellow brick under a crimson attic with white
## dormers. Panoramas of 25 May 2025 at 1188.8,-173.8 and 1256.9,-198.5.
func _angled_brick(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var eaves := 7.17
	var h := 10.24
	var crimson := Color("a5353a")
	t.block(poly)
	var walls := elevations(poly,b.y)
	for k in walls.size():
		var face: Transform3D = walls[k][0]
		var w: float = walls[k][1]
		var exposed := face.basis.z.dot(f.basis.z)>.31
		var count := maxi(2,roundi(w/3.5))
		var span := w/count
		watertable(face,w,1.344,Color("5f3d38"),"stone")
		_split_blocks(face,w,1.2,count)
		part(face,Vector3(0,1.225,.112),w+.316,.164,.199,Color("8a5a52"),"brickw")
		for i in count:
			var u := span*(i+.5)-w*.5
			var left := u-span*.5
			var right := u+span*.5
			for floor_ in 2:
				var low := 1.344+floor_*2.912
				var c := Color("dcb270") if (i+k)%4 in [1,2] else Color("c98a80")
				if not exposed and floor_==0 and i==1 and w>14.:
					plane(face,left,right,low,low+2.912,c,"brickw")
					entry(pos(face,u,0,.057),2.784,COFFEE,4,1.51)
				else:
					opening(face,left,right,low,low+2.912,u,low+.706,1.62,1.489,c,"brickw",0)
			if i%2==0:grating(face,u,.591,1.03,.638)
			_dormer(pos(face,u,eaves+.62,.02),1.36,1.42)
		part(face,Vector3(0,eaves-.1,.2),w+.5,.16,.5,crimson.darkened(.2),"enamel")
		_attic(walls,k,eaves+.05,h,crimson)
		if exposed and w>20.:porch_marker(face,"ДРУЖБЫ НАРОДОВ","2",w*.5-1.42,3.519)
	flat_cap(Geometry2D.offset_polygon(poly,-.5)[0],b.y+h-.05,crimson.darkened(.15))
	roof(pos(f,-7.87,0,6.18),20.4,10.4,h-.03,1.5,crimson,true,MILK,.1)
	roof(pos(f,8.495,0,.13,.829),19.6,10.9,h+.02,1.56,crimson,true,MILK,.1)
	for q: Vector2 in [Vector2(-13.5,7.4),Vector2(-1.2,3.6),Vector2(3.,2.4),Vector2(11.,-5.)]:
		part(f,Vector3(q.x,h+.3,q.y),1.5,1.9,.8,crimson.darkened(.12),"brickw")

# Rows of split-faced blocks in dark joints, down to the ground.
func _split_blocks(face: Transform3D,w: float,top: float,bays: int) -> void:
	if t.restoring:return
	var rng := RandomNumberGenerator.new()
	rng.seed=roundi(w*100.)
	var n := maxi(2,roundi(w/.44))
	var step := w/n
	for row in 7:
		var y := top-.4*(row+1)
		var off := .5 if row%2==1 else 0.
		for i in n+(1 if row%2==1 else 0):
			var a := maxf(-w*.5,-w*.5+(i-off)*step)
			var b := minf(w*.5,-w*.5+(i+1.-off)*step)
			var u := (a+b)*.5
			var spot := face*Vector3(u,0,.2)
			if t.world.ground(spot.x,spot.z)-face.origin.y>y+.38:continue
			# Every other bay has a basement window.
			var bay := clampi(floori((u+w*.5)/w*bays),0,bays-1)
			var middle := (bay+.5)*w/bays-w*.5
			if bay%2==0 and absf(u-middle)<.5+step*.5 and row<2:continue
			part(face,Vector3(u,y+.015,.075),b-a-.035,.365,.07+rng.randf()*.02,Color("a4675d").darkened(rng.randf()*.16),"stone")

# One steep side of the attic, mitred with its neighbours.
func _attic(walls: Array,k: int,low: float,high: float,c: Color) -> void:
	if t.restoring:return
	var g: Transform3D = walls[k][0]
	var half: float = walls[k][1]*.5
	var ends := []
	for s: int in [-1,1]:
		var g2: Transform3D = walls[posmod(k+s,walls.size())][0]
		var m := (g.basis.z+g2.basis.z)/(1.+g.basis.z.dot(g2.basis.z))
		var corner := g*Vector3(s*half,0,0)
		ends.append([corner+U*low+m*.4,corner+U*high-m*.75])
	var w: float=ends[0][0].distance_to(ends[1][0])
	t.quad("metal",ends[0][0],ends[1][0],ends[1][1],ends[0][1],c,Rect2(0,0,w,high-low))
	rod(ends[0][1],ends[1][1],.06,c.darkened(.15),"enamel",6)
	rod(ends[1][0],ends[1][1],.05,c.darkened(.1),"enamel",6)

func _dormer(f: Transform3D,w: float,h: float) -> void:
	if not t.restoring:
		var white := Color("eeeeea")
		for s: int in [-1,1]:part(f,Vector3(s*(w*.5+.11),-.14,-.45),.22,h+.3,1.1,white,"enamel")
		part(f,Vector3(0,h,-.42),w+.62,.18,1.22,white,"enamel")
		part(f,Vector3(0,-.16,-.45),w+.4,.17,1.1,white,"enamel")
	t.blocks.room(f,w,h)
