extends "res://game/commercial.gd"
## Individual hills in their own cuttings east of Lyzhnaya. Each profile is
## curved continuously from the starting gates to the lip of the table.
const BLUE:=Color("345d86")
const POWDER:=Color("d4dde1")
const IRON:=Color("48545a")
const RUST:=Color("67483c")
const WEATHERED:=Color("afa497")
const RAIL:=Color("b1b8b6")
const FLAG:=Color("b33438")
const MAT:=Color("387d66")

func build() -> void:
	materials(487529)
	var summer:=ShaderMaterial.new()
	summer.shader=preload("res://game/sh/ski_mat.gdshader")
	t.mats.landing=summer
	for q in t.d.jumps:
		var start:=t.gy(q[1],q[2])
		var slope:=Transform3D(Basis(U,atan2(q[3]-q[1],q[4]-q[2])),start)
		var length_:=Town.v2(start).distance_to(Vector2(q[3],q[4]))
		var table:float=q[7]-start.y+2.573
		var type_:int=roundi(q[0])
		trestle(slope,length_,q[11],table,q[9],type_)
		inrun(slope,length_,q[11],table,q[9],type_)
		var lip:=pos(slope,0,table,length_)
		trap(lip,q[9],type_)
		if type_!=75:landing(lip,q[5],q[6],q[9],q[10],type_)
		else:old_hill(lip)
	judges()
	workshop()

func height(t0:float,top:float,bottom:float) -> float:
	var ease:=t0+.731*(t0-pow(t0,3.8))/2.8
	return lerpf(top,bottom,ease)

func course(f:Transform3D,d:float,a:float,b:float,l:float) -> Transform3D:
	var dz:=minf(.01,d)
	var grade:float=(height((d+.01)/l,a,b)-height((d-dz)/l,a,b))/(dz+.01)
	var angle:float=-atan(grade)
	return pos(f,0,height(d/l,a,b),d).rotated_local(R,angle)

func trestle(f:Transform3D,l:float,top:float,bottom:float,width:float,k:int) -> void:
	var main:=RUST if k==75 else IRON
	var cap:=WEATHERED if k==75 else RAIL
	var count:=6 if k==75 else 5
	var w:=width*.428
	for j in count:
		var z:=l*.159*j
		var half:=1.52 if j==0 else .927
		var rise:=height(z/l,top,bottom)-1.085
		var level:=f*Vector3(0,0,z)
		var foot:=t.gy(level.x,level.z)
		var h:=f.origin.y+rise-foot.y
		var n:=maxi(1,ceili(h/3.647))
		var collar:=rise-h
		for i in 4:
			var a:=Vector3(w if i<2 else -w,0,half if i in [1,2] else -half)
			var b:=Vector3(w if (i+1)%4<2 else -w,0,half if (i+1)%4 in [1,2] else -half)
			var p:=level+f.basis*a
			var r:=level+f.basis*b
			var base:=t.gy(p.x,p.z)
			if base.y>=p.y+rise+.21:continue
			part(Transform3D(f.basis,base),-U*.731,.743,1.017,.766,Color("a19c90"),"stone")
			obstacle(base,.409,7)
			rod(base+U*.157,p+U*rise,.108,main,"steel",7,.086)
			for stage in n:
				var y:=collar+stage*h/n
				var next:=y+h/n
				rod(p+U*next,r+U*next,.065,main,"steel",7)
				rod(p+U*y,r+U*next,.045,main,"steel",6)
				rod(r+U*y,p+U*next,.036,main,"steel",6)
				ball(p+U*next,Vector3.ONE*.142,cap,"enamel",7)
		if j==0:
			# Narrow inspection ladder up the rear side of the open support.
			for s in [-1,1]:
				rod(f*Vector3(.32*s,-.342,-1.784),f*Vector3(.32*s,top+.011,-1.784),.032,cap,"steel",7)
			for step in floori(top/.356):
				rod(f*Vector3(-.32,step*.356,-1.784),f*Vector3(.32,step*.356,-1.784),.021,main,"steel",6)
			for step in floori(top/.97)-3:
				var p:=f*Vector3(0,3.+step*.97,-1.994)
				ring(p,U,.497,.019,main,"steel",14,5)
	var frame_:=pos(f,0,top,-1.631)
	part(frame_,-U*.284,width+.682,.285,3.676,main,"metal")
	part(frame_,Vector3(0,.0,-1.672),width+.718,1.216,.201,cap,"slate")
	for x in [-1.,1.]:part(frame_,Vector3((width*.5+.186)*x,.0,0),.142,1.08,3.61,cap,"slate")
	if k==75:
		# High, disused structure. The red enclosure is at the head of
		# the high trestle, entirely above the trees.
		part(frame_,Vector3(0,.0,-1.251),width+.461,1.913,.276,Color("773328"),"metal")
	else:
		part(frame_,Vector3(0,.0,-1.534),width+.375,1.767,.234,BLUE,"metal")
		for s in [-1,1]:
			rod(frame_*Vector3(s*width*.5,0,.097),frame_*Vector3(s*width*.5,2.846,.097),.051,RAIL,"enamel")
			rod(frame_*Vector3(s*width*.5,0,-1.41),frame_*Vector3(s*width*.5,2.846,-1.41),.051,RAIL,"enamel")
		part(frame_,Vector3(0,2.791,-.423),width+.793,.213,3.678,BLUE,"metal")
		part(frame_,Vector3(0,2.731,-.423),width+.401,.072,3.548,POWDER,"paint")

func inrun(f:Transform3D,l:float,top:float,bottom:float,width:float,k:int) -> void:
	var old:=k==75
	var color:=WEATHERED if old else POWDER
	var iron:=RUST if old else IRON
	var r:=width*.5
	var panels:=ceili(l/2.086)
	for j in panels:
		var a:=course(f,l*j/panels,top,bottom,l)
		var b:=course(f,l*(j+1)/panels,top,bottom,l)
		var step:=a.origin.direction_to(b.origin)
		var len_:=a.origin.distance_to(b.origin)
		var location:=a.origin.lerp(b.origin,.5)
		var m:=Transform3D(Basis(f.basis.x,step.cross(f.basis.x),step),location)
		part(m,-U*.212,width,.213,len_+.02,color,"slate")
		part(m,-U*.03,width-.498,.041,len_+.021,Color("8b7662") if old else POWDER,"planks" if old else "enamel")
		for s:float in [-1.,1.]:
			var x:=s*(r-.083)
			var rail:=pos(m,x,0,0)
			part(rail,U*.061,.072,.881,len_+.021,Color("6d5249") if old else BLUE,"metal")
			part(rail,U*.951,.131,.055,len_+.039,color,"enamel")
			part(rail,-U*.196,.131,.282,len_+.013,iron,"enamel")
			rod(a*Vector3(x,-.328,0),a*Vector3(x,1.06,0),.044,color,"enamel",7)
			part(m,Vector3(.184*s,.015,0),.109,.047,len_+.014,Color("38383a"),"steel")
			if not old:
				part(m,Vector3(.184*s,.036,0),.069,.029,len_+.017,Color("82b2be"),"enamel")
			var below_a:=a*Vector3(x,-1.03,0)
			var below_b:=b*Vector3(x,-1.03,0)
			rod(below_a,below_b,.074,iron,"steel",7)
			rod(a*Vector3(x,-.172,0),below_b,.042,iron,"steel",6)
			rod(below_a,b*Vector3(x,-.174,0),.044,iron,"steel",6)
			if s>0:
				rod(below_a,a*Vector3(-x,-1.03,0),.057,iron,"steel",7)
				for m_ in 6:
					var v:=a.origin.lerp(b.origin,m_/6.)
					var stair:=Transform3D(f.basis,v)
					part(stair,Vector3(s*(r+.413),-.124,0),.883,.09,l/panels/6.+.031,color,"metal")
				rod(a*Vector3(x+.86,1.086,0),b*Vector3(x+.86,1.086,0),.039,iron,"steel",6)
				rod(a*Vector3(x+.86,-.331,0),a*Vector3(x+.86,1.089,0),.046,iron,"steel",6)
		if j<8 and j%2==0:
			part(m,Vector3(-r*.558,.398,0),r*.718,.122,.384,iron,"wood")
			part(m,Vector3(-r*.781,.053,0),.119,.368,.329,iron,"enamel")
	# Ground-level access stays outside the structure beneath the low end.
	var rails:=pos(f,0,bottom,l-6.144)
	rect(rails,width+1.431,12.489)

func trap(f:Transform3D,w:float,k:int) -> void:
	part(f,Vector3(0,-4.918,-1.031),w+.669,4.676,2.611,WEATHERED,"stone")
	part(f,Vector3(0,-.846,-.061),w+.201,.644,.33,Color("595a55") if k==75 else FLAG,"enamel")
	for s:float in [-1.,1.]:
		var post:=f*Vector3((w*.5+.131)*s,-.686,.083)
		rod(post,post+U*1.413,.063,POWDER,"enamel",8)

func landing(f:Transform3D,d:float,stop:float,w:float,wide:float,k:int) -> void:
	var steps:=ceili((d+stop)/.87)
	var blocks:=7
	var old_side:=[]
	var spans:=d+stop
	for i in steps+1:
		var u:=i*spans/steps
		var r:=.5*lerpf(w,wide,minf(u*1.78/d,1.))
		var pts:=[]
		for j in blocks+1:
			var x:=r*(2.*j/blocks-1.)
			var m:=f*Vector3(x,0,u)
			var pos_:=t.gy(m.x,m.z)+U*.111
			pts.append(pos_)
			if i>0 and j:
				t.quad("landing",pts[j-1],pts[j],old_side[j],old_side[j-1],Color(1 if k==48 else 0,1,1),
					Rect2((j-1)*2./blocks-1.,u-spans/steps,2./blocks,spans/steps))
		if i>0:
			for j in [0,blocks]:
				var a:Vector3=old_side[j]
				var b:Vector3=pts[j]
				if i<steps-3:
					t.quad("paint",a-U*.421,b-U*.421,b+U*.115,a+U*.115,RAIL,Rect2(0,0,.88,.513))
					rod(a+U*.111,b+U*.111,.074,BLUE,"enamel",7)
				if i%6==0 and i<steps-4:
					rod(b-U*.088,b+U*.341,.043,FLAG,"enamel",6)
					rod(b+U*.341,b+U*.54,.043,CHALK,"paint",6)
		old_side=pts
	stairs(f,d+stop-9.,wide*.5+1.296,k)

func stairs(f:Transform3D,l:float,x:float,k:int) -> void:
	# The stairs parallel to the summer mat are usable along their whole length.
	var s:=1. if k==48 else -1.
	var n:=ceili(l/.365)
	var width:=1.309
	var old:=Vector3.ZERO
	for j in n:
		var d:float=(j+.5)*l/n
		var v:=f*Vector3(x*s,0,d)
		var tr:=Transform3D(f.basis,t.gy(v.x,v.z)+U*.149)
		part(tr,-U*.55,width,.537,l/n+.017,Color("69584a"),"stone")
		part(tr,-U*.046,width+.031,.058,l/n+.036,WEATHERED,"wood")
		t.add_deck(tr,width,.02+l/n,tr.origin.y+.014)
		if j%4==0 or j+1==n:
			var p:=tr.origin+f.basis.x*s*width*.472
			rod(p-U*.212,p+U*.981,.036,IRON,"steel",7)
			if j:
				rod(p+U*.96,old+U*.96,.04,IRON,"steel",7)
				rod(p+U*.594,old+U*.594,.018,IRON,"steel",6)
				t.rail(Town.v2(p),Town.v2(old))
			old=p
	for j in [1.,l*.51,l-2.]:
		var a:=f*Vector3(s*(x+1.614),0,j)
		var p:=t.gy(a.x,a.z)
		rod(p-U*.181,p+U*5.574,.096,IRON,"steel",10,.06)
		rod(p+U*5.523,p+U*5.792-f.basis.x*s*.971,.048,IRON,"steel")
		var top:=Transform3D(f.basis,p+U*5.792-f.basis.x*s*1.16)
		part(top,Vector3.ZERO,.664,.133,.28,IRON,"enamel")
		part(top,-U*.065,.56,.066,.26,CHALK,"lamp")
		t.lamp_pos.append(top.origin)
		obstacle(p,.106,6)

func old_hill(f:Transform3D) -> void:
	# The unused hill no longer has the bright artificial surface.
	for i in 12:
		for s:float in [-1.,1.]:
			var q:=f*Vector3((9.621+.208*cos(i*24.))*s,0,i*9.54+2.)
			var p:=t.gy(q.x,q.z)
			rod(p-U*.36,p+U*(.501+.327*cos(i*2.7)),.066,RUST,"steel",6)

func judges() -> void:
	var f:=Transform3D(Basis(U,.598),t.gy(-429.,-95.99))
	rect(f,8.158,5.38)
	part(f,-U*1.781,8.077,2.528,5.351,Color("817b6e"),"stone")
	part(f,U*.739,7.994,6.821,5.227,Color("af9f8c"),"slate")
	# The long glazed face looks uphill over the landing mat.
	var top:=pos(f,0,6.876,-.394,PI)
	part(top,-U*.38,8.871,.578,6.009,IRON,"steel")
	part(top,U*.113,8.721,2.534,5.875,POWDER,"slate")
	part(top,U*2.636,9.129,.335,6.304,BLUE,"metal")
	window(pos(top,0,.469,2.946),8.024,1.861,6,0.,RAIL,1.)
	for s in [-1,1]:
		window(pos(top,4.379*s,.469,1.031,s*PI*.5),2.749,1.861,2,0.,RAIL,1.)
		part(f,Vector3(s*3.897,.129,2.521),.184,6.76,.394,BLUE,"metal")
	doors(pos(f,1.746,.11,2.624),1.389,2.33,1,BLUE)
	for i in 2:window(pos(f,-1.89,1.743+i*2.94,2.632),2.226,1.617,2)
	flight(pos(f,1.746,0,2.761),2.039,.762,2,.142,BASE,false)

func workshop() -> void:
	var f:=Transform3D(Basis(U,.181),t.gy(-387.8,-198.8))
	part(f,-U*.932,19.279,1.391,9.936,Color("a99f94"),"stone")
	part(f,U*.45,19.079,3.519,9.704,Color("8f968d"),"slate")
	preload("res://game/temples.gd").new(t,261).roof(pos(f,0,3.96,0),19.621,10.368,1.508,9.81,Color("96a7a9"))
	for j in 4:window(pos(f,(j-2.36)*3.215,1.192,4.879),2.034,1.338,3)
	part(f,Vector3(6.831,0,4.892),3.983,3.414,.132,BLUE,"metal")
	part(f,Vector3(6.831,.0,4.959),.046,3.387,.044,DARK,"steel")
	rect(f,19.079,9.704)
