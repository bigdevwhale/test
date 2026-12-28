extends "res://game/civic.gd"
## Whitewashed plaster over rubble: a broad skirt on a broken footing, a narrow
## waist and flaking strata under the block with the plate. Proportions follow
## the daylight photograph of November 2025, the silver paint as well.
const LEVELS:=[
	[-.475,1.43,1.29,-.06],[.095,1.41,1.27,-.06],[.171,1.35,1.21,-.05],[.197,1.142,1.026,.0],
	[.45,1.127,1.018,.0],[.79,1.063,.973,.0],[1.1,.972,.886,-.01],[1.41,.829,.772,-.02],
	[1.62,.716,.678,-.03],[1.79,.668,.629,-.03],[1.93,.684,.638,-.03],[2.05,.761,.694,-.02],
	[2.15,.757,.694,-.02],[2.2,.742,.681,.0],[2.51,.738,.68,.0],[2.56,.708,.652,.0]]
const LIMESTONE:=Color("eae8de")
const PAINT:=Color("a2a5a5")
const UPPER:=2.56
const N:=145
const ROWS:=132

func body(f:Transform3D)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/white_cliff.gdshader")
	mat.set_shader_parameter("rock",preload("res://tex/gravel_floor_02_d.jpg"))
	mat.set_shader_parameter("finish",preload("res://tex/concrete_wall_006_d.jpg"))
	t.mats.writer_cliff=mat
	if t.restoring:return
	var data:=batch("writer_cliff",f.origin)
	var noise:=FastNoiseLite.new()
	noise.seed=76645
	noise.frequency=1.49
	noise.fractal_octaves=4
	noise.fractal_gain=.44
	var base:=data.v.size()
	var k:=0
	var directions:=PackedVector3Array()
	for i in ROWS+1:
		var y:=lerpf(LEVELS[0][0],UPPER,i/float(ROWS))
		while k+2<LEVELS.size() and y>LEVELS[k+1][0]:k+=1
		var h:=inverse_lerp(LEVELS[k][0],LEVELS[k+1][0],y)
		var a:=lerpf(LEVELS[k][1],LEVELS[k+1][1],h)
		var b:=lerpf(LEVELS[k][2],LEVELS[k+1][2],h)
		var dx:=lerpf(LEVELS[k][3],LEVELS[k+1][3],h)
		for j in N:
			var angle:=j*TAU/N
			var x:=cos(angle)
			var z:=sin(angle)
			var direction:=Vector3(x,.0,z)
			var v:=Vector3(x,y*.415,z)
			var slabs:=noise.get_noise_3dv(v)
			var ridges:=noise.get_noise_3dv(v*Vector3(3.21,6.53,3.21))
			var fleck:=noise.get_noise_3dv(v*8.637)
			var upper:=smoothstep(2.17,2.24,y)
			var slab:=1.-smoothstep(.15,.2,y)
			# Loose courses of stone show only below the block of the plate.
			var strata:=smoothstep(1.72,1.88,y)*(1.-smoothstep(2.13,2.21,y))
			var run:=y+.071*x-.047*z+.081*slabs
			var layers:=absf(sin(run*23.7+1.7*slabs))
			var cracks:=(1.-smoothstep(.0,.43,layers))*smoothstep(-.31,.12,ridges)*strata
			var jagged:=(.117*slabs+.073*ridges+.021*fleck)*(1.-.86*upper)-.108*cracks
			jagged+=.093*strata*ridges
			jagged-=slab*(.151*smoothstep(.02,.27,ridges+.31*fleck)+.057*absf(slabs))
			var shade:=.0
			# Swellings of the plaster on the front: a knob, a fold rising to
			# its right and the hollows below them.
			var px:=x*lerpf(1.12,.76,clampf(y/1.7,.0,1.))
			var front:=smoothstep(.25,.6,z)*(1.-slab)
			if front>.0:
				var knob:=exp(-pow((px+.03)/.117,2.)-pow((y-1.03)/.083,2.))
				var fold_:=y-1.07-.29*(px+.03)
				var fold:=exp(-pow(fold_/.067,2.))*smoothstep(-.03,.09,px)*(1.-smoothstep(.41,.68,px))
				var rib:=exp(-pow((px+.13+.21*(y-.62))/.071,2.))*(1.-smoothstep(.83,1.03,y))*smoothstep(.23,.41,y)
				var hollow:=exp(-pow((px-.17)/.25,2.)-pow((y-.8)/.151,2.))
				var second:=exp(-pow((px+.37)/.17,2.)-pow((y-1.27)/.23,2.))
				var shelf:=exp(-pow((y-.61-.11*px)/.061,2.))*smoothstep(-.02,.12,px)*(1.-smoothstep(.43,.65,px))
				jagged+=front*(.187*knob+.112*fold+.093*rib-.153*hollow-.101*second+.089*shelf)
				shade=front*(.13*hollow+.07*second)
			var power:=lerpf(lerpf(3.05,7.4,upper),5.2,slab)
			var m:=1./pow(pow(absf(x),power)+pow(absf(z),power),1./power)
			var q:=Vector3((x*m*a)+dx,y,z*m*b)+direction*jagged
			var face:=smoothstep(.21,.56,z)*upper
			q.z=lerpf(q.z,.689+.002*slabs,face)
			q.y+=clampf(.041*slabs+.012*ridges-.032*x+.031*z,-.069,.069)*(1.-upper)
			q.x+=.057*(1.-upper)*slabs
			q.y+=slab*clampf(y,.0,.17)*(.43*ridges-.29*absf(fleck))
			var tinted:=LIMESTONE.darkened(clampf(.041-.071*ridges-.043*fleck+.31*cracks+.12*slab+shade,.0,.514)*(1.-face*.6))
			data.v.append(f*q)
			data.c.append(tinted)
			data.u.append(Vector2(q.x,q.y))
			directions.append(f.basis*direction)
			if not i:continue
			var current:=base+i*N+j
			var next:=base+i*N+(j+1)%N
			data.i.append_array([current-N,next-N,current,current,next-N,next])
	for i in ROWS+1:
		for j in N:
			var first:=base+i*N
			var along:=data.v[base+mini(i+1,ROWS)*N+j]-data.v[base+maxi(i-1,0)*N+j]
			var across:=data.v[first+(j+1)%N]-data.v[first+(j+N-1)%N]
			var n:=along.cross(across).normalized().lerp(directions[i*N+j],.082).normalized()
			var tangent:=n.cross(U).normalized()
			data.n.append(n)
			data.t.append_array([tangent.x,tangent.y,tangent.z,1.])
			if i==ROWS:
				var c:=f*Vector3(.0,UPPER,.0)
				t.quad("writer_cliff",data.v[first+(j+1)%N],data.v[first+j],c,c,LIMESTONE,Rect2(.0,UPPER,.05,.01))

func build(f:Transform3D)->void:
	body(f)
	var high:=f.translated_local(U*UPPER)
	# Two worn steps in the same silver paint as the figure.
	part(high,Vector3(-.01,-.05,.0),.93,.131,.89,PAINT.lightened(.21),"stone")
	part(high.rotated_local(U,.021),Vector3(.0,.076,.01),.834,.107,.806,PAINT,"stone")
	var cast:=f.translated_local(U*(UPPER+.176))
	casting("gorky",cast,1.119,Color("9b9d9b"),.24,.587)
	# Straight cane at the right hand, ferrule beside the edge of the step.
	var upper:=cast*Vector3(-.322,.954,.054)
	var foot:=cast*Vector3(-.371,.004,.221)
	rod(foot,upper,.019,PAINT,"enamel",12,.022)
	rod(upper,upper+Vector3.UP*.053,.024,PAINT,"enamel",12)
	ball(upper+Vector3.UP*.05,Vector3(.028,.03,.028),PAINT,"enamel",12)
	var plaque:=f.translated_local(Vector3(-.02,2.389,.703))
	part(plaque,-U*.121,1.127,.242,.019,Color("b5a273"),"enamel")
	letters("Максим Горький",plaque.translated_local(Vector3(.006,.041,.0125)),1.043,.129,Color("17161a"),.006)
	letters("1868 – 1936",plaque.translated_local(Vector3(-.02,-.076,.0125)),.497,.072,Color("17161a"),.006)
	for x in [-.547,.547]:
		for y in [-.099,.099]:
			var bolt:=plaque*Vector3(x,y,.009)
			rod(bolt,bolt+plaque.basis.z*.006,.0068,BRASS,"steel",8)
	obstacle(f.origin,1.44,15)
	cabinet(f)
	t.small_lamp(f*Vector3(.36,2.94,3.38),.132)

func cabinet(f:Transform3D)->void:
	# Grey switchgear box among the stems. It is seen behind the plinth in the
	# daylight photograph, its distance is an estimate.
	var o:=f*Vector3(1.96,0,-6.4)
	var g:=Transform3D(f.basis.rotated(U,.14),t.gy(o.x,o.z))
	var grey:=Color("c9cfd1")
	part(g,-U*.31,.86,.42,.37,Color("8d8a82"),"stone")
	part(g,U*.11,.94,1.24,.41,grey,"enamel")
	part(g,U*1.35,1.01,.037,.49,grey.darkened(.11),"enamel")
	for y:float in [.137,.761]:
		for s:float in [-1.,1.]:part(g,Vector3(s*.231,y,.207),.445,.572,.017,grey.lightened(.09),"enamel")
	part(g,Vector3(.037,.99,.219),.021,.109,.024,DARK,"enamel")
	rect(g,.94,.41)
