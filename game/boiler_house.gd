extends "res://game/osipenko.gd"
## Low boiler house behind Osipenko. The roof edge and three shafts are
## visible above the service gate. The open part returns along the lilacs.
const GREEN:=Color("254f43")
const FLUE:=Color("884858")

func compound(b:Dictionary)->void:
	var r:Array=b.rect
	var shell:=Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))
	var w:float=r[2]
	var d:float=r[3]
	rect(shell,w,d)
	box(shell,-U*1.63,w+.132,1.971,d+.135,Color("858481"),"stone")
	box(shell,U*.336,w,3.588,d,Color("c9cbc0"),"metal")
	box(shell,U*3.812,w+.32,.227,d+.39,WHITE,"slate")
	box(shell,U*3.867,w+.41,.058,d+.436,ZINC,"enamel")
	for i in 4:
		var length:float=d if i%2 else w
		var off:float=w if i%2 else d
		var facade:=shell.rotated_local(U,i*PI*.5).translated_local(B*off*.5)
		box(facade,U*3.54,length,.289,.144,GREEN,"enamel")
		box(facade,Vector3(length*.5-.088,.31,.069),.167,3.566,.179,GREEN)
		if i<2:
			for k in 4:
				var x:=float(k-2)*2.667
				var f:=facade.translated_local(R*x)
				box(f,Vector3(0,1.377,.053),1.847,1.559,.093,WHITE)
				box(f,Vector3(0,1.463,.104),1.692,1.387,.036,Color("54666e"),"steel")
				for s in [-1,1]:
					box(f,Vector3(.289*s,1.468,.131),.061,1.359,.051,WHITE)
		else:
			var door:=facade.translated_local(R*(length*.27))
			box(door,Vector3(0,.122,.089),2.182,2.788,.151,IRON)
			for s in [-1,1]:
				box(door,Vector3(s*.493,.137,.181),.957,2.68,.083,GREEN,"enamel")
				box(door,Vector3(s*.117,1.29,.226),.092,.27,.11,ZINC)
			box(door,Vector3(0.,2.943,.691),2.714,.137,1.541,ZINC,"metal")
			box(door,Vector3(0,-.353,.477),2.48,.57,1.14,CONCRETE,"stone")
			for j in 3:
				var vent:=facade.translated_local(R*(j*1.314-length*.425))
				box(vent,Vector3(.0,.588,.088),1.23,.971,.117,IRON)
				for k in 9:
					box(vent,Vector3(.0,.61+k*.105,.168),1.209,.039,.096,ZINC,"enamel")
	for i in 5:
		var outlet:=shell*Vector3(4.62*i-9.37,4.0,1.56)
		rod(outlet,outlet+U*.326,.217,ZINC,"steel")
		rod(outlet+U*.323,outlet+U*.469,.341,WHITE,"enamel",12,.065)
	stacks()
	perimeter()

func stacks()->void:
	var p:=t.gy(-8.04,61.17)
	var cross:=Vector3(.763,0.,.646)
	var span:=Vector3(-.646,0.,.763)
	var tr:=Transform3D(Basis(cross,U,span),p)
	box(tr,-U*.75,2.676,1.078,4.832,CONCRETE,"stone")
	for i in 3:
		var q:=p+span*(i-1)*1.431+cross*(.301 if i==1 else -.161)
		rod(q,q+U*1.923,.487,ZINC,"steel",18)
		rod(q+U*1.895,q+U*24.792,.339,ZINC,"steel",24)
		for j in 7:
			var y:=14.597+1.452*j
			var col:=FLUE if j%2==0 else WHITE
			rod(q+U*y,q+U*(y+1.45),.348,col,"enamel",24)
		for j in 17:
			ring(q+U*(.036+j*1.452),U,.354,.016,IRON,"steel",18,4)
		rod(q+U*24.751,q+U*24.852,.37,IRON,"steel",24)
		ring(q+U*24.85,U,.361,.024,WHITE,"steel",24,5)
		var a:=q+U*2.675
		pipe([a,a-cross*1.056,a-cross*1.566+span*.387,a-cross*4.201+span*.392],.29,ZINC,"steel",14)
	for k in 4:
		var axis:Vector3=cross*(1.027 if k%2 else -1.027)+span*(1.974 if k>1 else -1.974)
		var next:Vector3=axis-(2.*axis.dot(span)*span if (k==1 or k==2) else 2.*axis.dot(cross)*cross)
		rod(p+axis,p+axis+U*21.84,.067,IRON,"steel",8)
		for level in 9:
			var a:=p+axis+U*(level*2.4)
			var b:=p+next+U*(level*2.4)
			rod(a,b,.052,ZINC,"steel",6)
			rod(a,b+2.4*U,.033,ZINC,"steel",6)
			if level==8:rod(a+2.4*U,b+2.4*U,.051,ZINC,"steel",6)

func perimeter()->void:
	# Leave the narrowed throat along the east side of the drive clear.
	var a:=Vector2(-13.08,35.88)
	var b:=Vector2(3.83,51.57)
	var c:=Vector2(-15.87,76.21)
	var d:=Vector2(-33.04,60.89)
	var steel:=Color("463f36")
	var start:=a.lerp(b,.235)
	var gate_end:=a.lerp(b,.441)
	fence(a,start,GREEN,2,1.91)
	fence(start,gate_end,GREEN,2,1.971,true)
	fence(gate_end,a.lerp(b,.631),GREEN,2,1.903)
	fence(b,c,GREEN,2,1.903)
	fence(c,d,Color("6b5551"),2,1.941)
	fence(d,a,GREEN,2,1.915)
	# Galvanized diamond mesh in a rusted angle frame.
	var left:=a.lerp(b,.631)
	var n:=ceili(left.distance_to(b)/2.3)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://game/sh/netting.gdshader")
	t.mats.netting=shade
	t.rail(left,b)
	for i in n:
		var st:=left.lerp(b,float(i)/n)
		var end:=left.lerp(b,(i+1.)/n)
		var x:=t.gy(st.x,st.y)
		var y:=t.gy(end.x,end.y)
		var mid:=bay_frame(st,end)
		box(mid,Vector3(-x.distance_to(y)*.5,-.211,0),.071,2.251,.079,steel,"enamel")
		for height in [.125,1.921]:
			rod(x+U*height,y+U*height,.029,steel,"paint",6)
		t.quad("netting",x+U*.124,y+U*.124,y+U*1.911,x+U*1.911,steel,Rect2(0,0,x.distance_to(y),1.797))
		if i==n-1:
			box(mid,Vector3(x.distance_to(y)*.5,-.233,0),.085,2.256,.089,steel)
