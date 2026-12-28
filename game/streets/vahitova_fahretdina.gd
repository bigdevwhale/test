extends "res://game/streets/vahitova_lyzhnaya_houses.gd"
## Individual wings, roof junctions and garden frontages measured along
## Rizy Fakhretdina. Coordinates in each house's frame come from the survey.

func _rz_house(b:Dictionary) -> void:
	var p:=block_frame(b)
	var lot:Dictionary=b.rz_plot
	var id:=int(b.number)
	var blocks:Array=lot.blocks
	var tile:=Color.from_string(b.roof,LY_IRON)
	var wall:=Color.from_string(lot.wall,LY_TAN)
	var trim:=OS_FASCIA if id in [2,3,7,9,10,12,14] else LY_OAK.darkened(.24)
	for i in blocks.size():
		var a:Array=blocks[i]
		var f:=pos(p,a[0],.0,a[1])
		_rz_range(f,lot,i,id,tile,wall,trim)
	# On Nos. 7 and 11 the entrance is set into the low front range.
	var front:=pos(p,lot.door,0,lot.threshold,.0 if lot.dir>0 else PI)
	_rz_entry(front,lot,id,tile,trim)
	_rz_boundary(p,lot,id)
	_rz_garden(p,lot,id,wall,tile)


func _rz_range(f:Transform3D,lot:Dictionary,i:int,id:int,tile:Color,
		wall:Color,trim:Color) -> void:
	var block:Array=lot.blocks[i]
	var w:float=block[2]
	var d:float=block[3]
	var h:float=block[4]
	var rise:float=block[5]
	var kind:String=block[6]
	var garage:bool=kind in ["garage","shed"]
	var main:bool=kind=="hip"
	var mat:="plaster" if id in [2,4,8,11,13] else "brickw"
	var col:=wall if main else wall.darkened(.041)
	var cap:=tile if main else tile.darkened(.034)
	if id==3 and garage:cap=Color("929993")
	if id==7 and garage:cap=Color("5f3b35")
	if id==6 and garage:cap=Color("593639")
	_ly_wall(f,w,d,h,col,mat)
	if kind in ["wing","dormer"] or (garage and id in [1,3,5,7]) or (main and id==4):
		_near_gable(f,w,d,h,rise,cap,col,mat,.312,trim)
		if main:
			for side:int in [0,1]:
				var end:=frame_at(f,w,d,side)
				_ly_sash(pos(end,0,h+.277,.025),1.348,1.068,trim,2)
	elif d>w*1.14:
		roof(pos(f,0,0,0,PI*.5),d,w,h+.087,rise,cap,true,col,.324)
	else:
		roof(f,w,d,h+.083,rise,cap,true,col,.391)
	# Deep eaves, masonry bands and downpipes follow each exposed end.
	for side in 4:
		var g:=frame_at(f,w,d,side)
		var span:=w if side<2 else d
		var street:bool=side==(0 if lot.dir>0 else 1)
		var garage_side:=garage and street
		var tcol:=trim if trim!=LY_OAK else trim.lightened(.233)
		part(g,Vector3(0,h-.172,.02),span+.075,.16,.143,tcol,"enamel")
		if main and h>4. and id in [2,5,8,9,13]:
			part(g,Vector3(.0,3.019,.025),span+.055,.118,.115,col.lightened(.367),"brickw")
		if garage_side:
			var width:=minf(span-.882,4.104) if id!=5 else 5.382
			var x:float=(float(lot.drive)-float(block[0]))*lot.dir
			x=clampf(x,-(span-width)*.5+.173,(span-width)*.5-.173)
			var face:=pos(g,x,.053,.0)
			_near_roller(face,width,minf(2.81,h-.479),cap.darkened(.117),trim)
			for s:float in [-1.,1.]:
				_near_pipe(g,(span*.5-.176)*s,h,cap)
			continue
		if garage and not street and side<2:continue
		var full_floor:=h>5.28
		var n:=maxi(1,roundi(span/(3.288 if main else 3.848)))
		if garage:n=2
		for j in n:
			var x:=span*((j+.5)/n-.5)
			var sash:=1.363 if id in [2,5,7,11,14] else 1.57
			var ground:=1.046 if id in [1,4,6,9,13] else .913
			var floor_h:=1.573 if full_floor else 1.761
			if kind=="porch":
				sash=1.896
				ground=.81
				floor_h=1.697
			if garage:
				if _rz_available(lot,i,side,x,.972,2.033):
					_ly_sash(pos(g,x,1.886,.012),1.097,.649,trim)
				continue
			if _rz_available(lot,i,side,x,sash*.5+.106,ground):
				_ly_sash(pos(g,x,ground,.011),sash,floor_h,trim,
						3 if id in [4,7,11] else 2,id in [2,5,9])
			if full_floor and _rz_available(lot,i,side,x,sash*.5+.137,3.795):
				_ly_sash(pos(g,x,3.617,.011),sash*.973,1.44,trim,2,id%3==0)
		if side<2:
			for s:float in [-1.,1.]:
				var x:float=(span*.5-.19)*s
				if _rz_available(lot,i,side,x,.25,1.):_near_pipe(g,x,h,cap)
	if main:
		var offset:=Vector2(-1.627,1.186)
		if id in [2,4,6,10,11,12]:offset.x=1.623
		if id in [1,3,5,13]:offset.y=-.917
		_ly_stack(f,offset.x,offset.y,h+rise+.149,cap.darkened(.17),
				1.011 if id in [1,2,9,14] else .719,.714)
		if id in [2,6,8,11]:
			var p:=f*Vector3(-2.87,h+rise*.421,-1.826)
			rod(p,p+U*1.83,.133,ALU,"steel",9)
			rod(p+U*1.781,p+U*1.903,.242,cap,"enamel",9,.072)


func _rz_available(lot:Dictionary,block:int,side:int,along:float,radius:float,y:float) -> bool:
	# Return and rear walls end against neighbouring wings. Suppress sashes
	# and gullies under the lower intersection, leaving the upper ones.
	var a:Array=lot.blocks[block]
	var du:float=along if side==0 else (-along if side==1 else (-.5*a[2] if side==2 else .5*a[2]))
	var dv:float=along if side==2 else (-along if side==3 else (.5*a[3] if side==0 else -.5*a[3]))
	var x:float=a[0]+du
	var z:float=a[1]+dv
	if block==lot.entrance and absf(z-lot.threshold)<.12 and absf(x-lot.door)<radius+.99 and y<3.19:
		return false
	for j in lot.blocks.size():
		if block==j:continue
		var p:Array=lot.blocks[j]
		if y>p[4]+p[5]*.765:continue
		if absf(x-p[0])<p[2]*.5+(.29 if side>=2 else radius):
			if absf(z-p[1])<p[3]*.5+(.29 if side<2 else radius):
				return false
	return true


func _rz_entry(f:Transform3D,lot:Dictionary,id:int,tile:Color,trim:Color) -> void:
	var depth:=minf(1.717,maxf(.408,absf(lot.front-lot.threshold)-.06))
	var threshold:=.118 if depth<.74 else .369
	var count:=1 if threshold<.264 else 3
	var width:=1.905 if depth<.71 else 2.162
	doors(pos(f,0,threshold,.009),1.166,2.153,1,tile.darkened(.19),.614,1.788)
	for i in count:
		var d:=depth-.282*i
		var y:=threshold*(i+1.)/count
		var p:=pos(f,0,0,d*.5)
		part(p,-U*.495,width,.495+y,d,Color("897968"),"stone")
		part(p,Vector3(.0,y-.044,d*.5+.004),width+.038,.044,.078,Color("beb1a1"),"stone")
		t.add_deck(p,width,d,p.origin.y+y)
	if id in [1,5,9,10,12,13]:
		var n:=pos(f,.0,2.704,.689)
		_near_gable(n,2.32,1.554,.027,.519,tile,trim,"wood",.143,trim)
		for s:float in [-1.,1.]:
			rod(f*Vector3(s*.931,2.188,.044),f*Vector3(s*.931,2.763,1.173),.048,trim,"metal",7)
	else:
		awning(f,2.254,minf(1.412,depth+.293),2.779,tile,false,false,.103)
	entry_light(f,.817,2.397,.144)


func _rz_boundary(f:Transform3D,lot:Dictionary,id:int) -> void:
	var tint:=Color.from_string(lot.fence,LY_IRON)
	var v:float=lot.front
	var dir:float=lot.dir
	var gate:float=lot.gate
	for pair:Array in lot.fences:
		var a:=Vector2(pair[0],pair[1])
		var b:=Vector2(pair[2],pair[3])
		if absf(a.y-b.y)<.022 and id in [1,5,8,13,14]:
			_ly_arc(f,a,b,tint,1.836)
		else:
			var piers:=2 if absf(a.y-b.y)<.026 and id in [2,3,7,9,10,11] else 0
			_near_sheet(f,a,b,tint,1.862 if piers else 1.717,piers)
	var x:float=lot.drive
	var w:float=lot.width
	var a:=Vector2(x-w*.5,v)
	var b:=Vector2(x+w*.5,v)
	if absf(v-lot.end)>2.61:
		if id in [2,7,9,12]:
			_ly_gate(f,a,b,tint,1.817)
		else:
			_ly_arc(f,a,b,tint,1.735,2)
	# A swinging wicket inside the garden and a small mailbox at the post.
	var sign_:float=1. if x<gate else -1.
	var post:=ground_frame(f,gate+sign_*.924,v)
	var on_street:=post.rotated_local(U,PI if dir<0 else .0)
	part(post,-U*.288,.162,2.323,.162,tint.darkened(.24),"steel")
	part(post,U*2.013,.228,.076,.228,tint.lightened(.083),"enamel")
	var plaque:=pos(on_street,sign_*dir*.126,1.501,.132)
	part(plaque,Vector3.ZERO,.349,.26,.061,OS_FASCIA,"enamel")
	part(plaque,Vector3(.0,.017,.024),.316,.223,.047,Color("345875"),"enamel")
	letters(str(id),pos(plaque,0,.129,.054),.164,.146,MILK,.009)
	part(on_street,Vector3(sign_*dir*.167,1.002,.137),.407,.312,.164,tint,"steel")
	part(on_street,Vector3(sign_*dir*.167,1.21,.224),.285,.03,.021,LY_IRON,"steel")
	var reach:=minf(1.249,absf(v-lot.threshold)-.246)
	if reach>.78:
		var end:=Vector2(gate+sign_*1.42,v-dir*reach)
		_near_sheet(f,Vector2(gate+sign_*.924,v),end,tint,1.472)
	# Low edge walled up against the hillside side of the drive.
	if id in [1,3,4,5,7,8,9]:
		for s:float in [-1.,1.]:
			var px:=x+s*(w*.5+.158)
			var p:=ground_frame(f,px,v).origin
			var q:=ground_frame(f,px,v+dir*maxf(.14,absf(v)-3.4)).origin
			var along:=p.direction_to(q)
			var normal:=along.cross(U).normalized()
			var curb:=Transform3D(Basis(along,normal.cross(along),normal),(p+q)*.5)
			part(curb,-U*.237,p.distance_to(q),.312,.137,Color("958a7f"),"stone")

func _rz_garden(f:Transform3D,lot:Dictionary,id:int,wall:Color,tile:Color) -> void:
	# Several side gardens show the same narrow, regular rectangular beds.
	# Their position and direction follow the individual plots.
	var gardens:={
		1:[8.694,-9.376,3,3.951,.0],
		2:[-6.64,9.663,7,3.732,.0],
		4:[-12.745,5.291,3,4.825,.0],
		5:[11.0,-7.009,3,5.335,.0],
		10:[-4.58,8.297,3,2.389,1.571],
		12:[-8.557,6.859,2,4.853,.0],
		14:[-10.345,2.59,2,5.618,.0]
	}
	if gardens.has(id):
		var g:Array=gardens[id]
		var patch_:=pos(f,g[0],0,g[1],g[4])
		for j in int(g[2]):
			var row:=ground_frame(patch_,j*1.63,.0)
			var depth:float=g[3]
			var low:=row*Vector3(0,0,-.5*depth)
			var high:=row*Vector3(0,0,.5*depth)
			var shade:=Color("634837").darkened(.053*(j%3))
			var tilt:=atan2(t.world.ground(low.x,low.z)-t.world.ground(high.x,high.z),depth)
			row=row.rotated_local(R,tilt)
			part(row,-U*.245,1.158,.346,depth,shade,"stone")
			for s:float in [-1.,1.]:
				part(row,Vector3(.581*s,-.165,0.),.053,.312,depth+.045,ALU,"wood")
				part(row,Vector3(.0,-.165,s*depth*.5),1.166,.312,.067,ALU,"wood")
			var n:=maxi(2,roundi(depth/.749))
			for k in n:
				var p:=row.translated_local(Vector3(.19*sin(k*2.589),.117,depth*((k+.5)/n-.5)))
				foliage.append(p.scaled_local(Vector3(.361,.213+.024*j,.31)))
	if id==9:
		# Lighter kerb around the island by the east wing.
		for j in 17:
			var a:=TAU*j/17.
			var p:=ground_frame(f,11.44+1.481*cos(a),3.29+2.308*sin(a))
			p=p.rotated_local(U,atan2(-2.308*cos(a),-1.481*sin(a)))
			part(p,-U*.257,.777,.423,.177,Color("d4caba"),"stone")
		plant(f,11.38,3.21,1.142,1.162)
	if id==8:
		# Short shed on the back of the light-coloured court.
		var annex:=ground_frame(f,11.935,5.961)
		_ly_wall(annex,3.611,6.688,2.481,wall.darkened(.101))
		roof(pos(annex,0,0,0,PI*.5),6.714,3.624,2.561,.805,tile,true,wall,.217)
		doors(pos(annex,0,.044,-3.371,PI),1.084,1.982,1,tile)
	for i in (3 if id in [5,7,9,13] else 2):
		var side:=1. if lot.drive<lot.gate else -1.
		var x:float=lot.gate+side*(2.461+1.373*i)
		var d:float=lot.front-lot.dir*1.548
		if absf(lot.threshold-lot.front)<2.919:continue
		if absf(x)>7.58:continue
		plant(f,x,d,.736,.589)
