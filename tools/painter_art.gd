extends SceneTree
## Seven hand-composed gouache studies in a 3:2 sketchbook. The vector marks
## are rasterised offline with Godot. Neither the journal nor an easel needs a
## viewport, a photograph or a copy of the city.
const SIZE:=Vector2i(960,640)
const MILK:="fff3d4"
const INK:="283747"
const TEAL:="38605e"
const LEAVES:=["22483f","346656","5a8762","90a65f","cfbe69"]
const FALL:=["5a423b","8c5234","bc6b31","e7a43c","ffd471"]
const PINE:=["203b45","275055","39726d","66917b","aaba80"]
const INDIGO:=["333852","564263","77546c","ae677a","e3a081"]
const BRICK:=["78584b","98594a","c37356","df9269","ffc992"]
var marks:=PackedStringArray()
var rng:=RandomNumberGenerator.new()
var ramps:=0

# Regenerate with Godot --headless --path . --script res://tools/painter_art.gd
const FILES:=["wheel","beacon","pump","pavilion","ikhlas","trinity","station"]
const DESTINATION:="res://tex/painters"

func _initialize()->void:
	if DirAccess.make_dir_recursive_absolute(DESTINATION)!=OK:
		push_error("Cannot create "+DESTINATION)
		quit(1)
		return
	for i in FILES.size():
		var page:=paint(i)
		if page.is_empty():
			quit(1)
			return
		var path:String=DESTINATION+"/"+FILES[i]+".png"
		var error:=page.save_png(path)
		if error!=OK:
			push_error("Cannot save %s, error %s"%[path,error])
			quit(1)
			return
		print(path," ",page.get_size())
	quit()

func rand(a:float,b:float)->float:
	return rng.randf_range(a,b)

func hue(palette:Array)->String:
	return palette[rng.randi()%palette.size()]

func paint(site:int)->Image:
	rng.seed=45197+143*site
	marks=PackedStringArray()
	ramps=0
	marks.append('<svg xmlns="http://www.w3.org/2000/svg" width="960" height="640" viewBox="0 0 960 640">')
	match site:
		0:wheel()
		1:beacon()
		2:oil()
		3:arbour()
		4:ikhlas()
		5:church()
		6:station()
	grain()
	marks.append("</svg>")
	var page:=Image.new()
	var result:=page.load_svg_from_string("".join(marks))
	if result!=OK or page.get_size()!=SIZE:
		push_error("Cannot rasterise local study %d, error %s"%[site,result])
		return Image.new()
	return page

func colour(c:String)->String:
	return c if c.begins_with("url") else "#"+c

func gradient(a:String,b:String)->String:
	ramps+=1
	marks.append('<defs><linearGradient id="t%d" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>'%[ramps,a,b])
	return "url(#t%d)"%ramps

func start(x:float,y:float,sx:=1.,sy:=1.,angle:=.0)->void:
	marks.append('<g transform="translate(%.2f %.2f) rotate(%.2f) scale(%.4f %.4f)">'%[x,y,angle,sx,sy])

func end()->void:
	marks.append("</g>")

func fill(d:String,col:String,alpha:=1.)->void:
	marks.append('<path d="%s" fill="%s" opacity="%.3f"/>'%[d,colour(col),alpha])

func stroke(d:String,col:String,w:=2.,alpha:=1.)->void:
	marks.append('<path d="%s" fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round" opacity="%.2f"/>'%[d,colour(col),w,alpha])

func line(x:float,y:float,u:float,v:float,w:float,c:String,alpha:=1.)->void:
	stroke("M%.1f %.1fL%.1f %.1f"%[x,y,u,v],c,w,alpha)

func box(x:float,y:float,w:float,h:float,col:String,alpha:=1.)->void:
	marks.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s" opacity="%.2f"/>'%[x,y,w,h,colour(col),alpha])

func oval(x:float,y:float,w:float,h:float,col:String,alpha:=1.)->void:
	marks.append('<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="%s" opacity="%.2f"/>'%[x,y,w,h,colour(col),alpha])

func ring(x:float,y:float,w:float,h:float,col:String,weight:=1.5)->void:
	marks.append('<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="none" stroke="%s" stroke-width="%.2f"/>'%[x,y,w,h,colour(col),weight])

func grain()->void:
	# Several broken glazes of dry brush. Group marks of the same colour into
	# one path so the SVG parser only has to create a handful of elements.
	for i in 5:
		var pieces:=PackedStringArray()
		for j in 470:
			var x:=rng.randi_range(-5,959)
			var y:=rng.randi_range(0,639)
			var width:=rng.randi_range(2,34)
			pieces.append("M%d %dl%d %d-%d 2z"%[x,y,width,rng.randi_range(-3,1),width-1])
		fill("".join(pieces),MILK if i%2 else "6b3756",.089 if i%2 else .045)
	for i in 2:
		var d:=PackedStringArray()
		for j in 820:d.append("M%d %dh%d"%[rng.randi_range(0,960),rng.randi_range(0,640),rng.randi_range(1,5)])
		stroke("".join(d),MILK if i%2 else "533243",.82,.149)

func sky(top:String,base:String,light:String,shade:String,y:float,clouds:=6)->void:
	box(0,0,960,640,base)
	box(0,0,960,y+13,gradient(top,base))
	for i in clouds:
		var x:=rand(-147,911)
		var h:=rand(44,y*.66)
		var s:=rand(.68,1.77)
		start(x,h,s,s*rand(.28,.92),rand(-6.,1.))
		fill("M-84 23Q-47 12 -23 12L9 7Q28 -26 58 -12Q87 -60 122 -33L140 -18Q175 -27 206 4L258 13L299 19L160 20L133 24L130 20L82 26L38 19Z",shade,.55)
		fill("M-12 8L24 -10Q35 -28 65 -18Q83 -49 112 -39L144 -18Q121 -17 106 -31Q81 -25 80 -8L43 -9L32 -3L13 -1Z",light,.68)
		fill("M-63 25L47 20L77 26L145 26L177 20L257 21L194 26L90 32Z",light,.37)
		line(-55,35,124,32,1.9,light,.59)
		end()
	for i in 23:
		var x:=rand(-90,888)
		var h:=rand(6,y*.92)
		line(x,h,x+rand(23,202),h-rand(1,9),rand(.75,3.8),light,.22)

func birds(x:float,y:float,k:float,n:=3,col:=INK)->void:
	for i in n:
		var s:=k*rand(.67,1.33)
		start(x+i*38.*k,y+rand(-19,13)*k,s,s,rand(-26.,13.))
		fill("M-18 -6Q-8 -9 0 -2Q8 -9 16 -9Q6 -4 0 2Q-8 -5 -18 -6",col)
		end()

func bank(y:float,h:float,c:String,below:float)->void:
	var path:="M-20 %.1f"%y
	for i in 55:
		var x:=i*18.6
		var b:=h*(.41*sin(x*.016)+.22*sin(x*.027)+rand(-.16,.19))
		path+="L%d %.1f"%[x,y+b]
	path+="L986 %dH-20Z"%below
	fill(path,c)

func touches(x:float,y:float,w:float,h:float,n:int,palette:Array,size:float,thin:=.42,alpha:=.91)->void:
	# Small overlapping chisel strokes. Every cluster belongs to a surface,
	# so it keeps the local value and follows the direction of the light.
	for j in palette.size():
		var d:=PackedStringArray()
		for i in ceili(float(n)/palette.size()):
			var u:=x+rand(-w,w)
			var v:=y+rand(-h,h)
			var r:=rand(size*.22,size)
			d.append("M%d %dl%d %d %d %d-%d %dz"%[u,v,r,-r*thin*.7,r*.31,r*thin,r*.96,r*thin*.33])
		fill("".join(d),palette[j],alpha)

func clump(x:float,y:float,w:float,h:float,c:String,alpha:=1.)->void:
	var d:="M"
	for i in 29:
		var a:=TAU*i/29.
		var r:=rand(.81,1.113)
		d+="%d %d "%[x+cos(a)*w*r,y+sin(a)*h*r]
	fill(d+"z",c,alpha)

func bush(x:float,y:float,s:float,palette:Array)->void:
	clump(x,y,s,s*.62,palette[0])
	for j in 6:
		var a:=PI*(j+.5)/6.
		var u:=x+s*.74*cos(a)
		var v:=y-s*.56*sin(a)
		clump(u,v,s*.4,s*.356,palette[1+j%2])
		touches(u-s*.14,v-s*.148,.24*s,.19*s,11,palette.slice(2),s*.125,.53)
	touches(x,y,s*.81,s*.187,23,palette.slice(0,3),s*.18,.32)

func tree(x:float,y:float,h:float,w:float,palette:Array,slant:=.0)->void:
	start(x,y,w/148.,h/326.,slant)
	fill("M-20 1L-9 -61L-12 -152L-38 -205L-13 -177L-1 -147L24 -195L7 -130L10 -66L9 -16L24 0Z",palette[0])
	fill("M-19 0L-9 -78L-11 -129L-2 -98L-2 -78L-6 -51L-4 -21Z",palette[3],.65)
	for s in [-1,1]:
		start(0,0,s,1.)
		stroke("M0 -59Q9 -96 45 -122L80 -167M41 -119L90 -137L124 -182M7 -90L61 -163L66 -208",palette[0],5.)
		stroke("M1 -76L44 -128L73 -144L85 -177",palette[2],1.7)
		end()
	for q in [[0,-228,98],[-87,-186,60],[64,-193,77],[6,-158,51],[-69,-258,58],[27,-266,69]]:
		bush(q[0],q[1],q[2],palette)
	for j in 9:
		var q:=rand(-113,95)
		touches(q,-235+rand(-62,77),32,18,14,palette.slice(1,4),13.)
	end()

func path_light(y:float,w:float,palette:Array)->void:
	for i in 4:
		var r:=rand(y,643)
		touches(448,r,527.,w,61,palette,rand(14,79),.106,.85)

func person(x:float,y:float,h:float,coat:String,side:=1.,hat:="")->void:
	start(x,y,side*h/60.,h/60.)
	oval(-5,1,16,2,INK,.24)
	stroke("M-3 -26L-4 -14L-9 -1L-4 0M3 -26L9 -2H14",INK,4.2)
	fill("M-8 -25L-7 -41Q-5 -48 1 -47Q8 -47 8 -37L7 -28L8 -24Z",coat)
	fill("M-7 -42L-1 -46L-4 -33L-3 -23L-8 -24Z",MILK,.31)
	stroke("M5 -42L7 -31L15 -33",coat,4.4)
	stroke("M-6 -42L-12 -27",coat,4.1)
	oval(1,-52,5.3,6.6,"c88868")
	fill("M-5 -49Q-9 -60 2 -60L7 -56L2 -54L-1 -48Z",INK)
	if hat!="":
		oval(1,-56,9.3,1.84,hat)
		box(-4,-61,10,5,hat)
	end()

func lamp(x:float,y:float,h:float,side:=1.)->void:
	start(x,y,side*h/197.,h/197.)
	fill("M-7 0L-7 -32L-4 -36L-2 -153L-4 -171H4L2 -153L4 -36L7 -32V0Z",INK)
	stroke("M0 -139Q8 -177 38 -164M11 -152Q36 -143 26 -160",INK,3.)
	for q in [0,36]:
		start(q,-170+5*signi(q))
		fill("M-6 2L-10 -19L0 -29L10 -19L6 2Z",INK)
		fill("M-7 -18H6L4 -2H-4Z",MILK)
		line(0,-29,0,-34,2,INK)
		oval(-2,-11,2,5,"fac269")
		end()
	end()

func window(x:float,y:float,w:float,h:float,light:String,shade:String,arch:=false)->void:
	start(x,y,w/24.,h/50.)
	if arch:fill("M-3 52V16Q-3 6 12 -3Q27 6 27 16V52Z",light)
	else:box(-3,-3,30,55,light)
	if arch:fill("M0 50V16Q0 8 12 1Q24 8 24 16V50Z",shade)
	else:box(0,0,24,50,shade)
	fill("M3 47V24L10 17V46L15 26L21 23V39L18 45Z",MILK,.177)
	line(12,5,12,49,1.6,light)
	line(0,18,24,18,1.6,light)
	line(-4,51,28,51,3.3,light)
	end()

func glints(y:float,h:float,palette:Array)->void:
	for j in 9:
		var level:=y+h*(j+.5)/9.
		touches(467,level,493,h/18.,45,palette,20.+j*3.4,.081,.67)

func wheel()->void:
	sky("5080a4","f5c27e","ffecba","f0c39b",408)
	oval(689,176,77,77,"ffdfa0",.94)
	bank(376,102,"738572",524)
	box(0,425,960,215,gradient("cfac6f","eaad74"))
	tree(830,466,266,141,FALL)
	for i in 9:bush(39.+i*111.,415,rand(54,118),LEAVES)
	# Sixteen enclosed blue cars, two rims and a braced pair of white legs.
	start(429,284,.932,1.,-2.)
	for shift in [15,0]:
		start(shift,-shift*.32)
		var rim:="728194" if shift else "fff4d8"
		ring(0,0,214,214,rim,4.8)
		ring(0,0,196,196,rim,3.)
		for i in 16:
			start(0,0,1.,1.,i*22.5)
			stroke("M0 -12V-214L39 -192L77 -197",rim,2.4)
			line(0,-21,38,-191,1.4,rim)
			line(0,-214,-37,-193,2.3,rim)
			box(-4,-217,8,7,"46657c")
			end()
		end()
	for at in [-107.,116.]:
		line(10,-1,at+11,245,15,"5d7381")
		line(0,1,at,245,14,MILK)
		line(0,6,at-2,245,3,"dfb56a")
		box(at-21,237,42,12,"485969")
	stroke("M-52 122H57L-69 161H76L-90 205H92",MILK,4.)
	oval(0,0,28,28,"c3613b")
	ring(0,0,26,26,"ffeac1",3.)
	oval(-2,-1,14,14,"f7cc63")
	oval(-4,-4,8,8,"fff5cf")
	for i in 16:
		var a:=TAU*i/16.
		start(sin(a)*214,-cos(a)*214,1.,1.,2.)
		line(0,0,0,10,2.6,INK)
		fill("M-19 15L-11 8H12L19 15V37L14 44H-13L-18 37Z",MILK)
		box(-16,17,32,19,"326481")
		fill("M-14 18H-2L-8 32H-14ZM2 18H12L6 33H1Z","86b4bd")
		line(0,17,0,36,2.3,MILK)
		line(-13,40,13,40,3.6,"39597b")
		line(-14,12,14,12,3.3,"e8b057")
		end()
	end()
	tree(64,514,421,159,PINE)
	tree(926,523,460,181,LEAVES,3.)
	box(216,514,412,27,"a38362")
	line(218,517,628,517,4.,MILK)
	for y in [524,531,538]:line(220,y,623,y,2.2,"c1a476")
	for i in 24:line(195+i*20,472,195+i*20,519,2.1,"445952")
	for y in [471,485,509]:line(189,y,655,y,3.1,"394e51")
	fill("M0 531L251 516L440 546L310 555L62 547L0 576ZM844 502L960 531V640H721L792 615L563 591L782 564L866 555L730 540Z","80666b",.73)
	path_light(537,12,["9b6b59","f9d497","f3bb72"])
	bush(95,524,96,LEAVES)
	bush(841,529,126,FALL)
	person(478,563,75,"b03929",1.,MILK)
	person(506,563,51,"3b6584",-1.,"efac3c")
	person(369,536,48,"3c5a6c",-1.)
	lamp(741,559,201,-1.)
	birds(664,92,.88,4)
	clump(61,675,172,78,LEAVES[0])
	clump(889,671,157,83,FALL[0])
	touches(86,628,138,29,152,LEAVES,24.)
	touches(877,621,101,28,133,FALL,23.)

func willow(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	fill("M-8 0L-5 -54Q-12 -85 -38 -89Q-22 -88 -8 -80L0 -110L2 -80L32 -98Q8 -75 4 -61L7 0Z","624a3d")
	for i in 12:
		var w:=rand(-66,66)
		var dy:=rand(-11.,13.)
		for j in 17:
			var end_x:=w+rand(-14.,14.)
			var end_y:=rand(-16.,-41.)+dy
			stroke("M0 -123Q%d -139 %d %d"%[w*1.22,end_x,end_y],hue(LEAVES.slice(0,4)),rand(1.7,6.1),.87)
			if j%4==0:line(end_x,end_y-19.,end_x-2.,end_y+7,2.1,hue(LEAVES.slice(2)))
	touches(3,-120,32,12,52,LEAVES.slice(1,4),13.,.681)
	end()

func spruce(x:float,y:float,w:float,h:float)->void:
	start(x,y,w/188.,h/327.)
	box(-8,-289,16,292,"604332")
	for j in 12:
		var width:=105.-j*8.
		var top:=-26.-j*24.
		for s in [-1,1]:
			start(0.,top,s*width/100.,1.)
			fill("M-2 -51Q21 -29 44 -33L36 -28L88 -26L75 -21L110 -5L96 -6L106 5L65 -3L76 9L25 -3L14 12L-7 0Z",PINE[1] if s<0 else PINE[0])
			touches(48,-23,41,13,16,PINE.slice(1,4) if s<0 else PINE.slice(0,3),18.,.39)
			end()
	fill("M-12 -277L0 -336L13 -280Z",PINE[1])
	end()

func pavers(x:float,y:float,w:float,h:float)->void:
	start(x,y,w/580.,h/120.)
	fill("M-205 0H205L315 120H-315Z","eadfbe")
	for i in 7:
		var f:=205.+i*15.7
		var b:=f+15.7
		var d:=PackedStringArray()
		for j in 19:
			if (i+j)%2==0:
				var p:=(j/9.5)-1.
				var q:=p+1./9.5
				d.append("M%.1f %dL%.1f %dL%.1f %dL%.1f %dZ"%[p*f,i*17,q*f,i*17,q*b,(i+1)*17,p*b,(i+1)*17])
		fill("".join(d),"aa5948",.86)
	end()

func beacon()->void:
	sky("458fae","c3ddd7","fff6d0","e4e6d4",363,5)
	bank(289,47,"789da4",368)
	for j in 17:
		var x:=481.+j*28
		var h:=rand(18.,52.)
		var w:=rand(14.,42.)
		box(x,337.-h,w,h,hue(["e8ceb2","c9c6ae","e4dec4"]))
		box(x+w*.72,337.-h,w*.28,h,"8b999d")
		for n in floori(h*.18):line(x+4,342-h+n*5,x+w*.58,342-h+n*5,1.66,"78899a")
	bank(327,32,"486f69",371)
	for i in 12:bush(46.+i*86,349,rand(14,32),PINE)
	box(0,359,960,285,gradient("97c2bd","2d7084"))
	glints(365.,265.,["dfdec1","569498","397f8a","8acac4","b7ded1"])
	fill("M0 356L0 640H194L324 581L302 541L376 490L258 469L223 389Z","2a585f",.59)
	for i in 36:
		var v:=rand(443.,654.)
		var u:=rand(391.,486.)
		line(u,v,u+rand(18.,92.),v+rand(-4.,2.),rand(1.,8.),hue(["f5cb92","d7d2ba","f4e3ba","344e61"]),.67)
	# The breakwater and the shaft of irregular blocks.
	fill("M0 378L104 386L363 378L513 386L586 420L537 442L216 448L0 473Z","344955")
	willow(224,392,1.04)
	fill("M487 391L508 379L591 374L655 379L679 394L610 398L506 406Z","847864")
	for j in 17:clump(513.+9.*j,390.+rand(-4.,4.),12.,7.,hue(["9c8b74","d6b98c","ebd6ae"]))
	willow(611,384,.901)
	for i in 3:
		for j in 22:
			var x:=j*26.+rand(-11.,11.)
			var y:=381.+i*20.+rand(-8,8)+(1. if x>500. else .0)*14.
			clump(x,y,rand(23,35),rand(12,21),hue(["62767b","89958c","69777e","a69079"]))
			clump(x-6.,y-7.,rand(15,26),rand(6,11),hue(["e3d3b5","c7b598","eed9bd"]))
	pavers(381.,421.,288.,21.)
	fill("M394 414L403 223H461L469 414L448 421L412 418Z","8b8b82")
	for i in 21:
		for j in 6:
			var d:=i*.084+9.4
			var x:=432.+d*(j-2.5)
			var y:=228.+i*8.95
			clump(x+rand(-1.,1.),y+rand(-1.,1.),d*.63,5.5,hue(["ddd3b7","f3e5c4","ecd7b2"]) if j<4 else hue(["b7b09c","aea797","9c9284"]))
	fill("M390 415H476L494 429H373Z","d7c8a9")
	for i in 5:line(384-i*1.6,416+i*3.1,476+i*1.8,416+i*3.1,1.8,"6f766e")
	fill("M420 414V371Q432 349 444 371V414Z",INK)
	box(423,374,17,40,"596368")
	line(424,377,424,413,3.8,"d4c29d")
	oval(435,394,2.4,2.4,MILK)
	box(403,218,58,8,INK)
	fill("M406 217L396 189H468L459 217Z","fbf4d6")
	fill("M443 217L448 189H466L458 217Z","9eb2b0")
	box(403,142,58,47,INK)
	for i in 6:line(408+i*8,145,408+i*8,186,3.4,"475160")
	# Faceted light, iron galleries and the weather vane.
	box(410,105,44,37,"efaa54")
	box(413,107,14,32,"ffeba1")
	box(440,107,11,32,"a0c9cd")
	for x in [410,425,441,454]:line(x,105,x,142,3.7,INK)
	fill("M401 105L432 92L464 105L460 110H404Z",INK)
	for info in [[189,50,35,17],[144,35,22,10]]:
		var y:int=info[0]
		var w:int=info[1]
		var h:int=info[2]
		for k in info[3]+1:
			var x:float=432.-w+2.*w*k/info[3]
			line(x,y,x,y-h,1.63,INK)
		for v in [y-h,y-h+5,y]:line(432-w-1,v,433+w,v,3.4 if v==y else 2.3,INK)
		line(432-w,y+5,432+w,y+5,2.8,INK)
	line(432,97,432,25,2.7,INK)
	stroke("M405 32H457L450 27M458 32L450 37M426 43H442M407 26L414 32L407 39",INK,2.3)
	ring(432,79,6,6,INK,2.2)
	birds(618,139,1.16,4,"345565")
	birds(130,236,.56,3,TEAL)
	# Vermilion rental boat with a small wake, and close bank reeds.
	person(785,434,34,"bb452b",-1.,MILK)
	person(741,434,34,"f7db83",1.)
	fill("M706 426L836 420L816 436L722 439Z","973d3a")
	fill("M702 421L838 415L826 426L711 430Z","dd613b")
	line(706,420,837,415,3.7,MILK)
	oval(771,447,76,3.4,"62adb0")
	line(716,451,815,450,3.9,"f49068",.68)
	stroke("M777 421L807 445L811 444",INK,2.5)
	line(803,443,817,445,3.7,MILK)
	touches(801,459,122.,11.,32,["ffe4ba","408594"],52.,.064)
	for s in [-1,1]:
		start(480+s*467.,648.,s,1.)
		for i in 49:
			var x:=rand(-117,30)
			var top:=rand(-187,-47)+absf(x)*.34
			var dx:=rand(-43,47)
			stroke("M%d 0Q%d -48 %d %d"%[x,x,x+dx,top],hue(PINE),rand(2,7))
			if i%4==0:line(x+dx,top,x+dx*.9,top+24.,6.2,"935631")
		end()

func oil()->void:
	sky("86c0bb","f7e5b7","fff3c9","f7e0b0",343,4)
	bank(321,43,"6e8973",468)
	box(0,452,960,194,gradient("e9be87","cc8465"))
	# Three floors of sand-coloured panels and the green glass gable.
	start(18,115,.89,.86,-4.)
	box(-34,10,617,419,"cca878")
	box(-35,14,581,15,"8c6656")
	box(-36,2,582,12,MILK)
	for i in 6:
		var x:=i*104.-12.
		box(x,29,54,402,"ad9276")
		box(x+61,24,7,385,"884f3f")
		for j in 3:
			start(x+4,j*114.+43,1.84,1.62)
			window(0,0,24,50,"efe6c9","55706e")
			end()
	box(90,47,129,367,"e0c797")
	fill("M91 343L94 39H213L218 343Z","2b635a")
	fill("M92 58V23L156 -38L222 27L219 52Z","488477")
	fill("M94 61L94 38L153 -11L212 40L186 101L144 189L103 237L139 118Z","85ada4")
	for x in [102,126,150,174,198]:line(x,29,x,334,3.9,"d1b993")
	for y in [43,80,122,176,219,272]:line(93,y,219,y,3.6,"e5cfa5")
	stroke("M73 40L155 -45L235 39M73 42V337M235 36V332",MILK,14.)
	fill("M61 300H226L244 365H61Z","97503f")
	box(87,316,132,73,"334945")
	for i in 5:box(93+i*25,337,18,51,"568276")
	for j in 6:box(53-j*3,381+j*8,206+j*6,7,"e3bf91" if j%2==0 else "ba7e66")
	end()
	spruce(46,501,244.,471.)
	spruce(906,487,228.,438.)
	spruce(795,459.,127.,312.)
	bush(733,422,104,LEAVES)
	fill("M0 540L570 486L970 461V508L481 527L0 597Z","96775c")
	path_light(539,12,["db9e69","8c6555","ffdb90"])
	pavers(577,458,547,133)
	fill("M435 548L829 523L702 595L222 623L192 598Z","87544e",.64)
	start(576,503,1.,1.,-2.)
	fill("M-196 0L175 0L210 -19L207 43L172 69H-194Z","81392e")
	box(-193,9,365,52,"aa5542")
	for i in 11:line(-179+i*33,12,-178+i*33,57,1.7,"7f3e35")
	fill("M-201 -7H183L214 -26H-169Z","e2d5b9")
	box(-179,-20,345,15,"454d4b")
	box(-179,-24,345,8,MILK)
	# Two external cranks and their green connecting rod.
	fill("M-69 -20L-45 -109H7L18 -20Z","59646a")
	oval(-19,-91,45,43,"fbf0d7")
	oval(-19,-91,39,37,"909898")
	stroke("M5 -26L61 -235L117 -25M10 -30L95 -80M108 -30L23 -78",INK,15.)
	stroke("M4 -25L59 -235L116 -26M8 -42L111 -43","fcf5d6",9.)
	stroke("M-92 -79L-77 -220L-61 -218","176553",11.)
	line(-75,-192,-63,-70,5.7,"138864")
	line(-76,-69,28,-108,24,"c43624")
	for q in [[-73,-71],[-19,-90],[28,-108],[-73,-212]]:
		oval(q[0],q[1],14,14,"7a3032")
		oval(q[0],q[1],9,9,"e64b27")
		oval(q[0],q[1],4,4,"ecd9bb")
	oval(-117,-69,32,32,INK)
	ring(-117,-69,28,28,MILK,3.8)
	for i in 6:
		var theta:=TAU*i/6.
		line(-117,-69,-117+26*cos(theta),-69+26*sin(theta),3.7,"c5cabb")
	line(-117,-69,-163,-44,7.4,INK)
	box(-173,-50,20,23,"938d7f")
	# Distinct yellow horsehead and cable on the raised end.
	start(0,-222,1.,1.,-9.)
	box(-126,-29,283,34,"adb6b0")
	box(-131,-31,289,6,"fff2cc")
	box(-129,-1,282,5,"535958")
	oval(58,1,29,15,"197b4d")
	oval(55,-2,9,9,"e6d9ac")
	fill("M130 -12L166 -98Q216 -41 179 56Z","994626")
	fill("M121 -18L155 -103Q207 -62 180 53L121 -4Z","ffbb19")
	fill("M121 -18L155 -103L159 -90L130 -13Z","ffe883")
	oval(139,-20,18,18,"293f41")
	oval(139,-20,8,8,"c5cda8")
	end()
	line(186,-277,186,-116,2.3,INK)
	line(186,-121,186,-26,6.7,"227355")
	box(174,-120,25,16,"d13d2a")
	end()
	person(286,544,76,"517378",-1.,MILK)
	person(256,546,82,"b14a35",1.)
	lamp(910,497,211,-1.)
	birds(506,65,.72,3)
	bush(48,655,132,PINE)
	bush(924,663,99,LEAVES)
	touches(866,607,102,36,49,["ffcf32","e68039","9d4837"],15.,.71)

func bench(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	oval(2,1,77,5,"614440",.36)
	for i in 4:line(-59,-39+i*6,59,-39+i*6,4.7,"a24b2d")
	for i in 2:line(-64,-14+i*4,64,-14+i*4,4.1,"c06438")
	for k in [-49,49]:
		stroke("M%d 0v-38m0 22q10 -8 13 0v16"%[k],INK,3.8)
	end()

func lace(x:float,y:float,w:float,h:float,col:String)->void:
	start(x,y,w/120.,h/181.)
	line(0,0,0,180,4.2,col)
	line(120,0,120,180,4.2,col)
	stroke("M0 64Q6 16 60 7Q114 16 120 64M0 68Q60 -30 120 68M2 32H118",col,3.)
	for i in 7:
		var u:=10.+i*16.6
		ring(u,15.,7.6,9.,col,2.)
		if i<4:continue
		line(u-8.,130,u-8.,175,2.4,col)
		fill("M%d 129l-4 9 4 8 4 -8Z"%[u-8.],col)
	for s in [-1,1]:
		start(60,0,s,1.)
		stroke("M4 23C22 23 38 29 44 43C56 72 22 61 33 49Q41 44 41 52M58 84C34 80 38 60 56 60M58 103Q58 92 44 96Q31 102 45 113Q60 117 50 128",col,2.6)
		ring(47,73,4,4,col,1.9)
		end()
	line(52,127,120,127,3.3,col)
	line(52,174,120,174,3.3,col)
	end()

func arbour()->void:
	sky("9cb5bf","ffe5bb","fff8d5","ffedb2",371,4)
	box(0,370,960,270,gradient("ac8a72","e6c6a9"))
	bank(327,104,"978548",421)
	for i in 13:
		var height:=rand(109,269)
		tree(26+i*79,419,height,height*.34,FALL if i%4==0 else LEAVES)
	fill("M0 425L960 422V555L570 485L522 467L467 465L69 577L0 571Z","7e884e")
	fill("M62 640L419 419L548 418L931 640Z","dbc7ac")
	for position in [[681.,469.,126.],[824.,522.,221.],[119.,527.,221.]]:
		var h:float=position[2]
		start(position[0],position[1],h/221.,h/221.)
		line(0,0,0,-184,7.,INK)
		box(-9,-25,18,25,INK)
		for k in [-1,1]:
			stroke("M0 -167Q0 -188 %d -188L%d -203"%[k*21,k*24],INK,3.8)
			oval(k*24,-209,12,12,MILK)
		end()
	tree(11,532,479,193,LEAVES,-9.)
	tree(974,483,446,161,PINE,5.)
	fill("M281 458L665 455L893 552L877 573L629 534L402 555L281 502Z","826654",.77)
	# On the sunlit walk each scallop has a second, paler twin.
	for i in 20:
		var x:=281+i*20.
		line(x,468,x+193,538,3.4,"7b5d54",.61)
	stroke("M386 525Q396 503 491 522T645 515T796 525M485 548L853 532M432 530L780 517","594853",4.4,.74)
	# The back rail is in shade, the front has a burnished rim.
	fill("M291 461L340 427H605L668 456L634 475H329Z","987857")
	for i in 3:lace(340.+89*i,255.,89.,183.,"5d443c")
	bench(406.,442.,.86)
	bench(575.,444.,.98)
	for i in 3:lace(287.+128*i,257.,128.,203.,INK)
	fill("M277 264C294 182 406 157 478 115C550 157 662 182 684 264Z",gradient("1e2b37","425365"))
	for s in [-1,1]:
		start(478,258,s,1.)
		for i in 6:
			var width:=i*37.+14
			stroke("M0 -137C17 -83 %d -64 %d 2"%[width*.91,width],INK,4.8)
			stroke("M2 -136Q%d -48 %d 1"%[width*.61,width],"99a5b4",1.3,.51)
		stroke("M-3 -74L112 -63L147 -47L184 -20L213 2M0 -46L172 -26M0 -21L208 1",INK,3.6)
		end()
	fill("M269 255H687L670 266H286Z",INK)
	line(267,253,689,253,4.2,"d19747")
	for x in [287,415,543,671]:
		line(x,257,x,458,8.7,"302f32")
		line(x-3,274,x-3,441,1.7,"d2a460")
		box(x-8,439,16,23,INK)
		oval(x,275,9,5,"9b6339")
	line(478,133,478,88,3.6,INK)
	oval(478,121,9,9,"a87236")
	oval(477,97,5,5,INK)
	for i in 3:line(306.+i*8,465.+i*6,653.-i*7,465.+i*6,5.8,"c0956a")
	bench(178,527,1.28)
	bush(754,489,66,FALL)
	person(335,507,84,"ae3e24",-1.,MILK)
	person(361,505,88,"47576a",1.)
	path_light(557,9,["ffebb1","ac8059","ce844a"])
	touches(159,616,204,61,97,FALL,23.,.42)
	touches(818,602,129,28,69,FALL,18.,.38)
	tree(-86,650,679,222,LEAVES,14.)
	bush(934,618,117,PINE)
	bush(85,670,156,FALL)
	for i in 28:
		var x:=rand(86,944)
		var y:=rand(60,608)
		fill("M%d %dl7 -7 4 9-6 -1z"%[x,y],hue(FALL.slice(2)),.86)

func crescent(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	line(0,2,0,-13,2.7,"97753d")
	fill("M9 -33C-13 -45 -19 -15 -3 -12Q6 -8 13 -19C-1 -9 -12 -36 9 -33Z","d7a547")
	stroke("M8 -32C-7 -42 -18 -21 -7 -14",MILK,1.44)
	end()

func spire(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	fill("M-19 0L-9 -21L0 -66L9 -21L19 0Z","214476")
	fill("M-17 0L0 -66L3 -12L-7 0Z","317bba")
	line(-5,-19,0,-58,1.2,"76b8ce")
	crescent(0,-62,.52)
	end()

func ikhlas()->void:
	sky("419bbb","d0e7d8","ffffd9","dbe8d6",411,6)
	bank(367,36,"7ba796",512)
	box(0,488,960,152,gradient("d5bd85","f6dbac"))
	for i in 14:bush(12.+i*69,448,rand(32.,81.),LEAVES)
	# West wing and a tall polygonal minaret behind the gallery.
	start(196.,510.,1.,1.)
	box(-166,-150,219,153,"bf8953")
	fill("M-195 -148L-138 -198H24L77 -148Z","244679")
	stroke("M-187 -149L-133 -197H24L76 -149","2d6c9e",5.2)
	for i in 4:
		window(-137.+44*i,-130.,26.,44.,"ffe1a3","335250",true)
		window(-137.+44*i,-61.,26.,44.,"efd7a7","2c5054",true)
	line(-163,-74,59,-74,4.8,"fce5b4")
	end()
	start(342,501)
	box(-39,-209,78,209,"d2a269")
	box(-39,-209,43,209,"f9cc7c")
	window(-23,-180,43,128,"ffe7ad","bf8343",true)
	window(-8,-155,13,91,"f6d69d","4d735f",true)
	fill("M-54 -207L-26 -239H29L50 -207Z","315b91")
	box(-27,-358,54,121,"e7ba77")
	box(11,-354,16,116,"964f3f",.59)
	for x in [-21,-7,7,21]:
		line(x-5,-351,x-4,-245,1.8,"f9dc97")
		for y in [-330,-294]:box(x-1,y,4.5,13.,"395761")
	fill("M-30 -343L-37 -362H37L30 -343Z",MILK)
	for i in 14:line(-33+5*i,-360,-33+5*i,-379,1.6,"354859")
	line(-36,-377,36,-377,2.4,"354859")
	spire(0,-364,1.331)
	end()
	# The entrance arch links the low wing and the prayer hall.
	fill("M212 334L235 314L429 326V507H216Z","f2d193")
	fill("M262 504V411Q262 373 322 348Q383 371 383 411V504Z","b89473")
	fill("M275 508V411Q275 377 322 359Q371 378 371 411V508Z","496c66")
	fill("M275 507V466L325 413L371 383V508Z","81a387")
	fill("M275 494L305 460H351L371 507H275Z","dfc7a6")
	stroke("M262 503V411Q262 373 322 348Q383 371 383 411V503",MILK,11.)
	stroke("M225 323L429 334","205284",6.)
	# The mosque has a blue dome over an octagonal row of gabled skylights.
	box(418,327,359,166,"e0ac66")
	fill("M420 329L449 283H737L784 330Z","2266ad")
	fill("M389 339L475 315H704L780 333V501H389Z","c89059")
	box(479,317,222,184,"efbb6c")
	for i in 4:
		var x:=468.+74.*i
		box(x-5,325.,11.,169.,"ffde99")
		box(x-8,326.,16.,12.,"ffedae")
		if i==3:break
		for j in 2:window(x+11.+j*29,363.+j*12,20.,93.-11*j,"fad393","255657",true)
	for i in 5:line(405,334+i*34,777,334+i*34,1.25,"f4c27e",.38)
	box(407,312,371,9,"fff2bc")
	box(408,326,370,4,"a55f3a")
	start(590,277)
	fill("M-129 1C-130 -71 -43 -98 -7 -132L0 -144C8 -118 130 -97 129 1Z",gradient("1c4a99","168fcd"))
	fill("M-35 -110Q-97 -64 -90 0H-123Q-126 -60 -35 -110","5caece")
	fill("M24 -117Q101 -56 72 0H126Q129 -61 24 -117","164886",.89)
	for i in range(-5,6):
		var w:=i*24.
		stroke("M0 -141C%d -112 %d -78 %d 1"%[w*.16,w*1.117,w],"153c74",1.77,.67)
	crescent(0,-141,.91)
	box(-132,-2,264,6,"10375e")
	for i in 7:
		var x:=i*37.-111
		fill("M%d 6l14 -19 20 19Z"%[x-16],MILK)
		window(x-9,1,16,13,MILK,"233d66",true)
	line(-130,18,130,18,4.,MILK)
	end()
	for i in 3:
		var x:float=[422.,733.,769.][i]
		var y:float=[237.,230.,264.][i]
		box(x-17,y,34,495-y,"ebbb78")
		box(x+8,y,10,492-y,"ac6542")
		spire(x,y,.99 if i!=2 else .81)
		for a in [y+15,y+78,472.]:line(x-17,a,x+18,a,4.7,MILK)
		window(x-9,y+91,17,96,MILK,"264e52",true)
	bush(135,511,79,LEAVES)
	bush(834,473,91,PINE)
	box(184,492,77,18,"78584c")
	box(387,492,393,18,"78584c")
	stroke("M218 512H939L958 537H118Z","e8d1a2",4.3)
	for i in 21:
		var x:=205.+28.*i
		if x>258. and x<385.:continue
		line(x,461,x,522,3.3,TEAL)
		ring(x+10,486,9,13,TEAL,2.)
	for y in [470,503]:
		line(201,y,260,y,3.5,TEAL)
		line(383,y,778,y,3.5,TEAL)
	person(517,548,62,"275558",-1.,MILK)
	person(472,552,65,"98533f",1.)
	spruce(922,515,173.,319.)
	path_light(577,12.,["9e966d","f6cf90","ffe1b3"])
	bush(98,664,152,LEAVES)
	bush(817,659,182,PINE)
	for x in [66.,826.]:touches(x,596.,144.,34.,62,["b13a4a","de6254","ffad7d"],14.,.672)
	birds(107,201,.73,3)

func cross_top(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	stroke("M0 5V-37M-8 -31H8M-16 -21H16M-8 -11L9 -6","604735",2.7)
	stroke("M-1 0V-37M-14 -22H14","f2c56b",1.33)
	oval(0,0,4,4,"eabd65")
	end()

func bulb(x:float,y:float,s:float)->void:
	start(x,y,s,s)
	box(-19,-76,38,77,"c1c6c3")
	box(-19,-76,11,77,"f9ebce")
	box(10,-76,9,77,"708498")
	for i in 6:line(-16+i*6,-75,-16+i*6,-1,1.4,"5d768f")
	box(-23,-78,46,7,"5a7185")
	line(-24,-79,24,-79,2.1,MILK)
	fill("M-19 -80Q-18 -89 -24 -98Q-39 -123 -16 -139Q-5 -149 0 -163Q5 -149 16 -139Q39 -123 24 -98L19 -80Z",gradient("fbecd6","69819a"))
	fill("M-20 -87Q-18 -95 -24 -110Q-31 -128 -3 -151Q-21 -121 -10 -105L-7 -87Z",MILK)
	fill("M10 -140Q40 -121 16 -87L9 -87Q24 -118 10 -140","516c8d")
	for i in range(-2,3):stroke("M0 -155Q%d -120 %d -83"%[i*17,i*7],"65788a",1.1)
	cross_top(0,-158,.81)
	end()

func church()->void:
	sky("565d8f","f8b196","ffd7a6","866b8c",408,8)
	oval(221,238,93,93,"ffe4ac",.77)
	bank(376,61,"8c7c92",468)
	box(0,458,960,182,gradient("b17b73","f5c48e"))
	for i in 11:bush(31.+i*91,462,rand(52.,80.),INDIGO)
	for item in [[-24.,263.,"29686d"],[735.,204.,"b46243"]]:
		start(item[0],481.,item[1]/215.,1.)
		box(0,-91,213,94,item[2])
		fill("M-17 -88L29 -146H175L218 -89Z","4d6273")
		line(0,-88,218,-88,4.,MILK)
		for j in 4:window(14+53*j,-68,22.,44.,"ffe2bb","413951")
		end()
	for i in 7:line(-20,514+i*12,911,491+i*10,3.8,hue(["ead396","ab7166","bc8468"]),.72)
	fill("M128 567L561 463H744L618 539L910 609L939 642H631L476 553Z","73536b",.48)
	# Square open belfry and its smaller tin roof behind the long nave.
	start(353,478.)
	box(-74,-214,149,222,"9b8c87")
	box(-74,-214,45,218,"e6b993")
	for i in 2:
		var w:=125.-10.*i
		var y:=-284.-63.*i
		box(-w*.5,y,w,68,"cbb39a")
		box(-w*.5,y,32,64,"ffdda6")
		box(w*.36,y,w*.14,62,"897378")
		window(-21.,y+11.,42.,53.,"ead7c0","394255",true)
		if i==1:
			fill("M-14 -303L-9 -314V-327H10V-314L15 -303Z","bd8651")
			oval(.0,-303,15,3,"ebba68")
		line(-w*.5-5,y,w*.5+5,y,7.9,"68809a")
		line(-w*.5-4,y+5,w*.5+4,y+5,3.4,MILK)
	fill("M-68 -351L-25 -391H23L68 -351Z","63738f")
	fill("M-68 -351L-25 -391L-7 -391L-29 -351Z","d7c6ba")
	bulb(.0,-381.,.388)
	for i in 2:window(-56+i*67,-195,23,88,MILK,"26374a",true)
	end()
	# Silver bulbs over a raised square bay. The apse faces the approach.
	box(389,315,155,168,"d4b8a0")
	for i in 3:window(403+i*47,349,21.,64.,"ffe0c0","314359",true)
	fill("M383 315L445 276H571L592 319Z","68718a")
	line(381,315,566,318,6.,MILK)
	bulb(522.,277.,.53)
	bulb(652.,263.,.54)
	bulb(587.,244.,.942)
	bulb(472.,264.,.587)
	bulb(610.,276.,.504)
	fill("M461 257L521 224L702 263V484H460Z","cac1b8")
	fill("M461 257L521 224V484H461Z","fae5c4")
	fill("M454 257L520 214L712 260L712 269L520 227L455 267Z","718099")
	stroke("M460 264L521 227L705 267",MILK,4.)
	box(462,465,240,26,"544758")
	box(457,268,8,198,"ffe8c9")
	box(518,229,10,235,"f0d7b8")
	window(477,299,22,93,"fff0d6","24534d",true)
	window(479,392,25,72,"ffe9c2","28473f",true)
	fill("M555 333Q629 283 754 323V485Q673 516 555 489Z",gradient("dbd6ca","9792a4"))
	fill("M555 331Q578 314 611 315V487Q572 483 555 480Z","f7dbc2")
	fill("M547 332Q628 284 759 324L654 281Z","7f889d")
	stroke("M548 331Q629 286 756 323",MILK,4.6)
	fill("M555 466Q680 491 754 464V492Q649 522 555 489Z","514553")
	for x in [586.,672.,723.]:
		window(x,353.-13.*sin(x),25 if x!=723. else 17,88.,"efe7cf","24434b",true)
	# A last stripe of sun on the court.
	path_light(561,6.,["ffe7ac","c47a6c","886677"])
	tree(-12,551,439,141,INDIGO,4.)
	tree(952,527,307,125,PINE)
	bush(121,535,111,INDIGO)
	bush(848,507,67,PINE)
	person(435.,532.,65.,"3d4d62")
	person(466.,534.,55.,"bd6953",-1.,MILK)
	lamp(224.,562.,211.,1.)
	birds(731.,118.,.92,4)
	bush(56,663,164,INDIGO)
	bush(906,675,197,INDIGO)
	for x in [87.,821.]:
		touches(x,589,116,43,89,["c5869b","d1b3d1","ffdfbb","b0769d"],12.8,.82)

func station_title()->void:
	# Hand-lettered green ВОКЗАЛ on the arch. Each glyph has its own bearing.
	const GLYPHS:=[
		"M-7 11V-11H1Q11 -11 8 -4Q7 0 1 0H-7M1 0Q10 0 9 6Q8 11 2 11H-7",
		"M-8 0Q-8 -11 0 -11Q8 -11 8 0Q8 11 0 11Q-8 11 -8 0",
		"M-7 -11V11M8 -11L-6 2M0 -3L9 11",
		"M-7 -8Q-4 -13 3 -11Q10 -10 8 -4L4 0H-1M4 0Q12 2 6 9Q-2 14 -8 8",
		"M-9 11L0 -11L9 11M-5 3H5",
		"M-9 11Q-4 9 -4 5L-2 -11H7V11"]
	for i in 6:
		var angle:=(i-2.5)*.216
		start(sin(angle)*123.,-123.*cos(angle),1.,1.,rad_to_deg(angle))
		stroke(GLYPHS[i],"588346",4.4)
		end()

func station()->void:
	sky("577c9d","f6cfa7","fff2ca","f0b593",359,5)
	bank(340.,46.,"81786d",468.)
	box(0,409,960,231,gradient("96776b","cd9877"))
	for i in 13:bush(41.+i*74,396,rand(35,59),PINE)
	# Footbridge and railings left of the white passenger hall.
	for x in [62.,174.,276.]:
		box(x-14.,324.,27.,113.,"a8634a")
		box(x,324.,14.,113.,"743f3c")
	stroke("M-8 393L141 306L314 322","ad7860",17.)
	stroke("M-8 384L141 297L314 313",MILK,2.4)
	stroke("M-8 357L141 270L314 286",INK,3.)
	for i in 25:
		var x:=i*13.
		var v:=maxf(353.-x*.58,257.+x*.092)
		line(x,v,x,v+27,1.65,INK)
	# A covered platform on the right, with a far train.
	box(803.,386.,162.,48.,"465d63")
	for i in 6:box(810.+27.*i,393.,19.,14.,"8cb3b4")
	line(807.,420.,960.,420.,4.7,"c95235")
	line(839,278,839,465,7.,INK)
	stroke("M731 307H888L849 278H744Z","594444",7.)
	line(838,330,811,310,4.4,INK)
	box(172,232,591,230,"f2dcbc")
	box(172,430,597,32,"623b3b")
	fill("M163 239L239 179L637 187L578 244L174 243Z","4c3b42")
	fill("M185 226L240 179L639 188L595 221Z","7b5149")
	for i in 24:line(233+i*14.,186,201+i*14.,220,1.42,"573e40")
	fill("M171 241H542L511 266H171Z","b48065")
	for x in [247.,387.]:
		window(x,288.,54.,117.,MILK,"4d4550")
		line(x+8,302,x+7,389,3.8,"c19671")
		fill("M%d 390l40 -57V384Z"%[x+4],"87625a")
	# Facade of the taller bay to the right, flags above the fanlight.
	fill("M493 243L624 62L772 243V458H493Z","fff0d6")
	fill("M491 454L493 246L483 246L485 458Z","a7745c")
	box(491,433,288,31,"623b3b")
	stroke("M468 247L624 46L791 246","432d30",13.)
	stroke("M469 242L624 41L793 243","b07758",3.9)
	stroke("M495 236L625 68L769 242","d2b7a9",4.4)
	for i in 3:
		box(575,175+i*5,36,5,["fffaf3","396696","b54138"][i])
		box(657,175+i*5,37,5,["267557","fffbee","b54138"][i])
	start(632.,339.)
	station_title()
	fill("M-59 106V0A59 59 0 0 1 59 0V106Z","ebc9a7")
	fill("M-51 108V0A51 51 0 0 1 51 0V108Z","273d40")
	stroke("M-56 104V0A56 56 0 0 1 56 0V104",MILK,7.)
	for i in 9:
		var a:=i*PI/8.
		line(0.,0.,48.*cos(a),-48.*sin(a),1.92,"986e47")
	for i in 7:
		var x:=(i-3)*14.
		line(x,0,x,93,1.86,"966e49")
		ring(x,22.,6.,14.,"9c7658",1.8)
		ring(x,64.,6.,14.,"9c7658",1.8)
	line(-51,0,51,0,4.1,"745342")
	line(-51,45,51,45,2.4,"745342")
	end()
	fill("M0 478L343 471L574 540L960 513L960 550L717 572L448 565L0 639Z","735359",.64)
	for x in [229,365,493,683]:
		box(x-51,450,121,22,"683d37")
		box(x-53,453,120,21,"ac6f53")
		clump(x+6,443,55,14,"3e683d")
		touches(x+2,439,48,11,29,["ef5c39","fbb543","d87037"],7.5,.71)
		line(x-52,451,x+67,451,4.6,"e4ad79")
	for x in [71.,122.,799.,852.,902.]:
		line(x,445,x,483,7.,INK)
		line(x,449,x,453,7.4,"e4b04d")
	path_light(534.,9.,["bd7360","9d6f5c","f0c897"])
	person(305,539,92,"233d48",-1.,"b6593f")
	person(270,540,84,"d96e41",1.,MILK)
	box(307,516,28,21,"473443")
	stroke("M315 516V510H326V516","624336",3.9)
	line(317,518,317,536,3.8,"a26e47")
	person(751,512,71,"397772",-1.)
	lamp(112,566,268,1.)
	birds(378,94,.85,4)
	bush(-39,632,137,PINE)
	bush(989,613,118,FALL)

