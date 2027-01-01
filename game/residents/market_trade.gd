extends RefCounted
## The two arms have separate points on the same item. During the short overlap
## the actual fingertips, after IK, determine where the item is displayed.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const F:=Vector3.BACK
const CHANGE:=.757
const READY:=.714
const GIVEN:=.804

static func _hand(r,left:bool,target:Vector3,weight:float,close:float,
		radius:float,axis:=U,forward:=F)->void:
	if weight<.002:return
	var style:Dictionary=r.style
	if left:
		style.trade_l=target
		style.weight_l=weight
		style.grip_l=close
		style.radius_l=radius
		style.axis_l=axis
		style.forward_l=forward
	else:
		style.trade_r=target
		style.weight_r=weight
		style.grip_r=close
		style.radius_r=radius
		style.axis_r=axis
		style.forward_r=forward

static func _world_hand(r,left:bool,target:Vector3,weight:float,close:float,
		radius:float,axis:Vector3,forward:Vector3)->void:
	var inverse:Transform3D=r.person.affine_inverse()
	_hand(r,left,inverse*target,weight,close,radius,inverse.basis*axis,forward)

static func _eyes(r,down:float,pleased:float)->void:
	var a=r.a
	var s:Dictionary=r.style
	if a.aware<=.0 and a.greet_left<=.0:
		s.pitch=clampf(float(s.get("pitch",.0))-down,-.545,.31)
		s.gaze=lerpf(float(s.get("gaze",.0)),.0,clampf(down*2.7,.0,1.))
	s.smile=maxf(float(s.get("smile",.0)),pleased)

static func _contact(r,left:bool)->Vector3:
	var side:="contact_l" if left else "contact_r"
	var requested:="trade_l" if left else "trade_r"
	return r.person*Vector3(r.style.get(side,r.style.get(requested,Vector3.ZERO)))

static func _local(r,position:Vector3)->Vector3:
	return r.person*(position*(r.scale/r.a.size))

static func _offset(kind:String)->Vector3:
	match kind:
		"fruit":return Vector3(.0,.027,-.031)
		"honey":return Vector3(.0,.048,-.019)
		_:return Vector3(.0,.067,.0)

static func _handle(kind:String)->float:
	match kind:
		"fruit":return .049
		"honey":return .046
		"flowers":return .027
		_:return .0215

static func _exchange(t)->Transform3D:
	var q:Vector2=t.spot(-.171,.478)
	var h:float=t.seller.a.y*.5+t.front().a.y*.5+.61*(t.seller.scale+t.front().scale)
	return Transform3D(Basis(U,t.yaw),Vector3(q.x,h,q.y))

static func _shelf(t)->Vector3:
	var height:float=t.stand.origin.y
	var q:Vector2
	match t.kind:
		"honey":
			q=t.spot(.644,.112)
			height+=1.058 if t.id==6 else 1.008
		"flowers":
			q=t.spot(.506,.208)
			height=t.seller.a.y+.945
		_:
			q=t.spot(.533,.194)
			height+=1.091
	return Vector3(q.x,height,q.y)

static func _pick(t,r,u:float)->Transform3D:
	var item:=_exchange(t)
	var h:float=r.scale
	var stem:bool=t.kind=="flowers"
	var offer:=smoothstep(.611,READY,u)
	var center:=_local(r,Vector3(-.186,1.214,.365))
	var item_basis:Basis=r.person.basis.orthonormalized()
	if t.kind=="cotton":
		# Hold the end of the stick just inside the steel bowl; lift it over
		# the rim and turn the spun cloud upright before the seller moves.
		var turn:=smoothstep(.447,.553,u)
		var spin:=smoothstep(.31,.473,u)*TAU*1.638
		var point:=Vector3(-.237+.068*cos(spin),1.531+.119*sin(turn*PI),.446+.039*sin(spin))
		point.y+=t.stand.origin.y-r.a.y
		var axis:Vector3=item_basis*(Basis(R,2.079*(1.-turn))*U)
		var contact:Vector3=r.person.origin+item_basis*point
		var spool:=Basis(item_basis.x,axis,item_basis.x.cross(axis))
		var hold:=smoothstep(.499,.618,u)
		center=(contact-axis*.067).lerp(center,hold)
		item_basis=spool.slerp(item_basis,hold)
		r.portion=.084+.916*smoothstep(.342,.54,u)
	else:
		var lift:=smoothstep(.363,.509,u)
		center=_shelf(t).lerp(center,lift)
		center.y+=h*(.145*sin(PI*lift)+.024*sin(u*TAU*12.)*lift*(1.-offer))
		if stem:item_basis*=Basis(R,-.153*sin(PI*lift))
		r.portion=1.
	center=center.lerp(item.origin,offer)+U*(.036*sin(offer*PI))
	return Transform3D(item_basis.slerp(item.basis,offer),center)

static func _seller(t,r)->void:
	var s:Dictionary=r.style
	var u:float=t.time
	var idle:float=r.a.age
	if u<.0 or t.inspected:
		var greeting:=smoothstep(-.4,.41,sin(idle*1.167))*(.701 if t.inspected else .357)
		_hand(r,true,Vector3(.279,1.008,.324)*(r.scale/r.a.size),greeting,.17,.025,U,Vector3(.11,.14,1.))
		_eyes(r,.066,greeting*.51)
		return
	var welcome:=smoothstep(.0,.059,u)*(1.-smoothstep(.139,.231,u))
	var wrap:=smoothstep(.286,.371,u)*(1.-smoothstep(.498,.631,u))
	var sorting:=.048*sin(99.*u+r.a.energy*4.)
	var wrist:=Vector3(.246,1.157+.06*sin(47.*u),.342)
	if t.kind=="cotton":
		wrist=Vector3(.188,1.175+sorting,.372)
	elif t.kind=="flowers":
		wrist=Vector3(.163+sorting,1.129,.398)
	else:wrist=Vector3(.143,1.126+sorting,.421)
	wrist=wrist.lerp(Vector3(.211,1.119,.333),welcome)
	_hand(r,true,wrist*(r.scale/r.a.size),maxf(welcome*.805,wrap),.23,.019,U,Vector3(-.284,.133,.907))
	s.lean=r.a.energy*.022+.151*wrap+.104*smoothstep(.621,READY,u)*(1.-smoothstep(GIVEN,.89,u))
	s.twist=.118*wrap-.067*welcome
	t.product=_pick(t,r,u)
	var holding:=smoothstep(.312,.37,u)*(1.-smoothstep(.759,.842,u))
	var raising:=smoothstep(.157,.306,u)*(1.-smoothstep(GIVEN,.931,u))
	var order:Transform3D=t.product
	var grip:=order.origin+order.basis*_offset(t.kind)
	var axis:Vector3=order.basis.y
	var bent:=Vector3(.248,-.161,1.)
	if t.kind=="cotton":
		# The stick passes through horizontal on the lift. The wrist follows
		# the turn with the thumb up, without a half-turn of the elbow.
		var turn:=smoothstep(.413,.556,u)
		axis=U
		bent=Vector3(.153,.878,.581).lerp(Vector3(.187,.062,.987),turn)
	_world_hand(r,false,grip,raising,holding*(.462 if t.kind=="fruit" else .986),_handle(t.kind),axis,bent)
	_eyes(r,.387*wrap+.14*holding,.23+.397*welcome)

static func _basket(r)->void:
	var b:float=r.since
	var slot:=smoothstep(3.82,5.23,b)*(1.-smoothstep(7.21,8.885,b))
	var swing:float=sin(TAU*r.a.phase+.23)*r.a.pace
	var pt:=Vector3(-.37,.793+.024*absf(swing),.092+.127*swing)
	pt=pt.lerp(Vector3(-.068,1.161,.424),slot)*(r.scale/r.a.size)
	_hand(r,false,pt,1.,.957,.019,F,Vector3(.073,-1.,.119+.315*slot))

static func _floss(size:float)->float:
	return .285+.092*(1.-size)

static func _cotton(r)->void:
	var b:float=r.since
	var taste:=clampf((b-4.9)/3.41,.0,7.)
	var bite:=fposmod(taste,1.)
	var up:=smoothstep(.12,.374,bite)*(1.-smoothstep(.533,.826,bite))
	var done:=smoothstep(.429,.663,bite)+floorf(taste)
	var fold:=smoothstep(29.33,30.93,b)
	var tilt:float=.167*sin(.892*b)+.113
	var local:=Vector3(.271,1.032,.303)
	r.portion=maxf(.0,1.-done/7.)
	var size:=sqrt(float(r.portion))
	var toward:float=up*smoothstep(.03,.138,r.portion)*r.eating
	var axis:=Vector3(.115+.047*cos(b*.872),1.,tilt).lerp(Vector3(-.126,1.,.092),toward).normalized()
	var own:Basis=r.person.basis.orthonormalized()
	# The back rim brushes the mouth, keeping eyes and nose clear. Remaining
	# floss gathers at the tip, never exposing the end of the wooden stick.
	var mouth:=_local(r,Vector3(.03,1.522,.166))
	var tip:=mouth+own*Vector3(.012,-.117,.079)*size
	var center:=_local(r,local.lerp(Vector3(.303,.869,.155),fold))
	center=center.lerp(tip-own*axis*_floss(size),toward)
	r.release=smoothstep(30.28,30.956,b)
	r.carrying.origin=center
	r.carrying.basis=r.person.basis.orthonormalized()*Basis(Quaternion(U,axis))
	_eyes(r,.037+.168*toward,.432*toward)

static func _grocery(r)->void:
	var b:float=r.since
	var examine:=smoothstep(.65,1.83,b)*(1.-smoothstep(3.96,4.936,b))
	var away:=smoothstep(4.09,5.71,b)
	var drop:=smoothstep(5.36,6.112,b)
	var out:=smoothstep(6.366,7.,b)
	var center:=Vector3(.22,1.091,.337)
	center+=Vector3(-.087,.211,.047)*examine
	center=center.lerp(Vector3(.015,1.281,.457),away)
	center.y-=.107*(drop-out)
	r.carrying.origin=_local(r,center)
	r.release=smoothstep(6.045,6.257,b)
	r.carrying.basis=r.person.basis.orthonormalized()*Basis(U,examine*.84)
	_eyes(r,.274*examine+.386*away*(1.-out),.212+.19*examine)

static func _bouquet(r)->void:
	var b:float=r.since
	var angle:=.33*sin(b*.748)+.11
	r.carrying.origin=_local(r,Vector3(.243+angle*.125,1.167+.067*sin(b*.976),.361))
	r.carrying.basis=r.person.basis.orthonormalized()*Basis(F,angle)*Basis(R,.122)
	var tidy:=smoothstep(.42,.93,sin(1.073*b))*smoothstep(1.526,2.473,b)
	var pt:Vector3=r.carrying.origin+r.carrying.basis*Vector3(-.081,.027,-.022)
	_world_hand(r,false,pt,tidy,.36,.069,r.carrying.basis.y,Vector3(.471,.109,.826))
	_eyes(r,.104+.11*tidy,.37)

static func _customer(t,r)->void:
	if t.kind in ["fruit","honey"]:_basket(r)
	var here:bool=r==t.front() and t.time>=.0
	var u:float=t.time if here else .0
	if not here and r.since<.0:
		var glance:float=sin(r.a.age*.871+r.a.energy*29.)
		_eyes(r,.137+.103*glance,.112)
		if r.a.aware<=.0 and r.a.greet_left<=.0:
			r.style.gaze=float(r.style.get("gaze",.0))+.226*sin(r.a.age*.715)*smoothstep(.0,.45,glance)
		return
	var advance:=smoothstep(.536,READY,u)
	var chat:=smoothstep(.037,.148,u)*(1.-smoothstep(.273,.374,u))
	if r.since<.0 and u<.536:
		r.style.lean=.067*chat
		_hand(r,true,Vector3(.196,1.102,.347)*(r.scale/r.a.size),.78*chat,.182,.027,U,Vector3(-.126,.31,1.))
		_eyes(r,.076,.25*chat)
		return
	var item:=_exchange(t)
	r.release=.0
	r.portion=1.
	if r.since>=.0:
		match t.kind:
			"cotton":_cotton(r)
			"flowers":_bouquet(r)
			_:_grocery(r)
		item=item.interpolate_with(r.carrying,smoothstep(.527,1.831,r.since))
	else:_eyes(r,.24*advance,.357*advance)
	r.carrying=item
	var grasp:float=smoothstep(.667,CHANGE,u) if r.since<.0 else 1.-r.release
	var elastic:=advance if r.since<.0 else 1.
	if t.kind=="cotton":elastic*=1.-smoothstep(30.36,31.98,r.since)
	elif t.kind!="flowers":elastic*=1.-smoothstep(7.031,8.546,r.since)
	var grip:=item.origin-item.basis*_offset(t.kind)
	var forward:=Vector3(-.331,.034,.961) if t.kind=="cotton" else Vector3(-.227,-.149,.939)
	r.style.lean=.113*advance*(1.-smoothstep(GIVEN,.94,u))
	if r.since>=.0 and t.kind in ["fruit","honey"]:
		var drop:=smoothstep(5.025,5.819,r.since)*(1.-smoothstep(6.646,7.416,r.since))
		r.style.lean+=drop*.14
		forward=forward.lerp(Vector3(-.414,-.668,.811),drop)
	_world_hand(r,true,grip,elastic,grasp*(.464 if t.kind=="fruit" else .987),_handle(t.kind),item.basis.y,forward)

static func pose(t,r)->void:
	var s:Dictionary=r.style
	# a.pose reuses the dictionary. Remove the last hand targets so that an
	# unoccupied arm can follow the same stride as the rest of the body.
	for key in ["trade_l","trade_r","contact_l","contact_r","chest"]:s.erase(key)
	s.mode=r.a.role
	s.lean=.0
	s.twist=.0
	if t.seller==r:_seller(t,r)
	else:_customer(t,r)

# Left breast badge of the ten sellers. Height and tilt were sampled on the
# shirt, jacket and coat of each body in its bind pose.
const BADGE:=[
	[Vector3(140,.29,-.34),Vector3(138,.21,-.5),Vector3(154,.24,-.43)],
	[Vector3(135,.19,-.53),Vector3(159,.31,-.52),Vector3(168,.32,-.54)],
	[Vector3(123,.28,-.47),Vector3(142,.44,-.45),Vector3(151,.45,-.5)],
	[Vector3(127,.35,-.29),Vector3(127,.27,-.43),Vector3(141,.30,-.41)],
	[Vector3(144,.34,-.37),Vector3(157,.27,-.47),Vector3(164,.27,-.47)],
	[Vector3(130,.42,-.32),Vector3(141,.36,-.43),Vector3(149,.35,-.43)],
	[Vector3(99,.53,-.06),Vector3(121,.66,-.20),Vector3(131,.73,-.22)],
	[Vector3(89,.37,-.19),Vector3(106,.50,-.26),Vector3(113,.58,-.29)],
	[Vector3(96,.32,-.3),Vector3(126,1.07,-.23),Vector3(129,.69,-.31)],
	[Vector3(95,.26,-.31),Vector3(119,.43,-.44),Vector3(133,.43,-.62)]]

static func _merchandise(stock,gear:Dictionary,t,item:Transform3D,portion:float)->void:
	var name:String=t.kind
	if name=="cotton":
		if portion>.016:
			var cloud:=item.translated_local(U*_floss(sqrt(portion)))
			cloud.basis=cloud.basis.scaled(Vector3.ONE*sqrt(portion))
			stock.place(gear,"sugar",cloud)
	elif name=="fruit":name="fruit"+str(t.id%3)
	elif name=="honey":item.basis*=Basis(U,-PI*.5)
	stock.place(gear,name,item)

static func _palm(t,r,item:Transform3D)->Vector3:
	var side:=1. if r==t.seller else -1.
	var center:=_contact(r,r!=t.seller)-item.basis*_offset(t.kind)*side
	if t.time>READY and t.time<GIVEN and not t.inspected and (r==t.front() or r==t.seller):
		var other=t.front() if r==t.seller else t.seller
		if other.frame==r.frame and not other.style.is_empty():
			var mate:=_contact(other,r==t.seller)+item.basis*_offset(t.kind)*side
			var w:=smoothstep(READY,GIVEN,t.time)
			center=center.lerp(mate,w if r==t.seller else 1.-w)
	return center

static func stand(stock,t)->void:
	var r=t.seller
	var u:float=t.time
	if r.gear.close and r.style.has("chest"):
		var fit:Vector3=BADGE[t.id][r.gear.layer]
		var plate:=Basis(U,atan(fit.y))*Basis(R,atan(fit.z))
		var at:=Vector3(.094,r.scale/r.a.size*1.748*.774,fit.x*.001)
		stock.place(r.gear,"badge",r.person*r.style.chest*Transform3D(plate,at))
	if t.kind=="honey":
		var where:Transform3D=t.stand
		if t.id!=6:where.basis*=Basis(U,PI)
		stock.place(t.stall_items,"table_a" if t.id==6 else "table_b",where)
	elif t.kind=="flowers":
		var source:=_shelf(t)
		stock.place(t.stall_items,"buckets",Transform3D(t.stand.basis,source-U*.945))
	if u<.306 or u>=CHANGE or t.inspected or not r.style.has("contact_r"):return
	var item:Transform3D=t.product
	item.origin=_palm(t,r,item)
	var emerge:=smoothstep(.306,.357,u)
	item.basis=item.basis.scaled(Vector3.ONE*maxf(.013,emerge))
	_merchandise(stock,r.gear,t,item,r.portion)

static func carry(stock,t,r)->void:
	if not r.style.has("chest"):return
	if t.kind in ["fruit","honey"]:
		var bag:Basis=r.person.basis.orthonormalized()
		bag*=Basis(R,-.145*r.a.pace*sin(r.a.phase*TAU-.71))
		var pose_:=Transform3D(bag,_contact(r,false)+bag.x*.021)
		stock.place(r.gear,"bag",pose_)
		var rest:=pose_.translated_local(Vector3(.055,-.214,.044))
		if r.gear.close and r.visits>1:
			stock.place(r.gear,"inside" if t.kind=="fruit" else "lid",pose_)
		if r.since<.0 or r.since>=6.333:
			if r.gear.close and r.visits>0:_merchandise(stock,r.gear,t,rest,1.)
			return
		if not r.style.has("contact_l"):return
		# Let go *over* the opening. The last 20 cm are a free drop, so the
		# loaded hand and coat cuff never need to enter the wall of the bag.
		var held:Transform3D=r.carrying
		held.origin=_palm(t,r,held) if r.since<.671 else _contact(r,true)+held.basis*_offset(t.kind)
		var fall:=clampf((r.since-6.121)/.212,.0,1.)
		_merchandise(stock,r.gear,t,held.interpolate_with(rest,fall*fall),1.)
		return
	if r.since<.0 or r.release>=.999 or not r.style.has("contact_l"):return
	var item:Transform3D=r.carrying
	item.origin=_palm(t,r,item) if r.since<.671 else _contact(r,true)+item.basis*_offset(t.kind)
	if r.release>.0:item.basis=item.basis.scaled(Vector3.ONE*maxf(.005,1.-r.release))
	_merchandise(stock,r.gear,t,item,r.portion)
