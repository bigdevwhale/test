extends "res://game/streets/kuibysheva_corner.gd"
## Entrance to the alley from Kuybysheva: two marble steles, granite parapets
## with wrought iron, lettered slabs and a lattice pergola. Positions come from
## five street panoramas of May 2025, heights are good to about 0.2 m. The
## inscriptions are not legible in them and are left out.

const MARBLE_WHITE := Color("dcdad2")
const GRANITE_RED := Color("5e3a34")
const WROUGHT := Color("24272a")
const LATTICE := Color("e9e9e4")
const GILT := Color("b08d45")

func surroundings(b: Dictionary) -> void:
	super(b)
	if b.ks=="k28":alley_gate()

func street_frame(s: float,v: float,turn := 0.) -> Transform3D:
	# Same axis as at_street() in tools/kuibysheva_street.py. +Z faces the road.
	return Transform3D(Basis(U,turn-atan2(.69008,.72373)),
		t.gy(16.47+.72373*s-.69008*v,172.95+.69008*s+.72373*v))

func alley_gate() -> void:
	for side: float in [-1.,1.]:
		# Mirror image about the axis of the alley, 291 m from Shashina.
		var place := func(s: float,v: float) -> Transform3D: return street_frame(291.+side*(s-291.),v)
		stele(place.call(299.6,-15.7))
		parapet([place.call(300.7,-15.7).origin,place.call(307.4,-13.6).origin,place.call(311.,-13.).origin])
		var slab: Transform3D = place.call(312.3,-12.95)
		name_slab(slab,side)
		parapet([place.call(313.6,-12.95).origin,place.call(316.6,-12.9).origin],false)
	preload("res://game/streets/gate_paving.gd").new(t,range_end).lay(street_frame)
	pergola(street_frame(289.7,-20.9))
	bus_shelter(street_frame(282.5,-9.1))
	litter_bin(street_frame(294.6,-8.75))

func stele(f: Transform3D) -> void:
	obstacle(f.origin,.98,8)
	part(f,Vector3(0,-.6,0),2.36,.76,1.9,GRANITE_RED.darkened(.08),"stone")
	part(f,Vector3(0,.16,0),1.8,.19,1.42,GRANITE_RED,"stone")
	part(f,Vector3(0,.35,0),1.24,.79,.94,GRANITE_RED,"stone")
	part(f,Vector3(0,1.14,0),1.32,.07,1.02,GRANITE_RED.darkened(.14),"stone")
	# Marble facing in courses, each slightly different.
	for i in 9:
		var y := 1.21+i*.577
		part(f,Vector3(0,y,0),.84,.571,.56,MARBLE_WHITE.darkened(.018*((i*5)%4)),"stone")
		part(f,Vector3(0,y+.567,0),.815,.012,.535,MARBLE_WHITE.darkened(.4),"stone")
	part(f,Vector3(0,6.4,0),.94,.07,.66,MARBLE_WHITE.darkened(.06),"stone")
	# Small dark oval below the top, on both faces.
	for k: float in [-1.,1.]:
		ball(f*Vector3(0,5.8,k*.285),Vector3(.19,.27,.03),Color("5d5a55"),"steel",14)
	# Order with a rayed rim and a green field.
	var c := f*Vector3(0,7.2,0)
	rod(f*Vector3(0,6.44,0),f*Vector3(0,6.66,0),.09,GILT.darkened(.3),"steel",8)
	rod(c-f.basis.z*.05,c+f.basis.z*.05,.55,GILT,"steel",28)
	for i in 32:
		var ray := Transform3D(f.basis,c).rotated_local(B,TAU*i/32.)
		part(ray,Vector3(0,.5,0),.1,.17 if i%4 else .24,.06,GILT.darkened(.06*(i%2)),"steel")
	for k: float in [-1.,1.]:
		rod(c+f.basis.z*.045*k,c+f.basis.z*.075*k,.39,Color("4e7a58"),"enamel",24)
		ring(c+f.basis.z*.07*k,f.basis.z,.41,.032,GILT.lightened(.2),"steel",24,6)
		ball(c+f.basis.z*.075*k,Vector3(.18,.18,.03),GILT.lightened(.12),"steel",14)

func parapet(line: Array,iron := true) -> void:
	# Polished granite with a coping, wrought-iron panels above.
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i+1]
		t.rail(Town.v2(a),Town.v2(b))
		var x := Vector3(b.x-a.x,0,b.z-a.z)
		var w := x.length()
		x /= w
		var top := maxf(a.y,b.y)+.62
		var f := Transform3D(Basis(x,U,x.cross(U)),(a+b)*.5)
		f.origin.y = top
		part(f,Vector3(0,-1.35,0),w+.1,1.35,.3,GRANITE_RED,"stone")
		part(f,Vector3.ZERO,w+.16,.06,.4,GRANITE_RED.darkened(.16),"stone")
		if not iron:continue
		var n := maxi(1,roundi(w/1.25))
		for y: float in [.13,.58]:
			rod(f*Vector3(-w*.5,y,0),f*Vector3(w*.5,y,0),.016,WROUGHT,"steel",6)
		for j in n+1:
			var u := w*(float(j)/n-.5)
			part(f,Vector3(u,.05,0),.035,.6,.035,WROUGHT,"steel")
			if j<n:add_part("scroll",pos(f,u+w*.5/n,.355,0).scaled_local(Vector3(w/n/1.25,1.,1.)))

func name_slab(f: Transform3D,side: float) -> void:
	rect(f,2.7,.8)
	part(f,Vector3(0,-.6,0),2.7,1.62,.72,GRANITE_RED,"stone")
	part(f,Vector3(0,1.02,0),2.8,.08,.82,GRANITE_RED.darkened(.14),"stone")
	part(f,Vector3(-side*.3,1.1,0),1.96,1.34,.4,MARBLE_WHITE,"stone")
	part(f,Vector3(side*.98,1.1,0),.6,1.14,.4,MARBLE_WHITE.darkened(.04),"stone")
	ball(f*Vector3(side*.42,2.0,.2),Vector3(.23,.23,.035),Color("77756d"),"steel",16)

func pergola(f: Transform3D) -> void:
	for i in 6:
		var g := f.rotated_local(U,TAU*i/6.+.26)
		g.origin = g*Vector3(0,0,2.55)
		var foot := t.gy(g.origin.x,g.origin.z)
		obstacle(foot,.24,6)
		add_part("lattice",Transform3D(g.basis,Vector3(foot.x,f.origin.y,foot.z)))
	var c := f.origin+U*4.5
	for r: float in [1.1,1.85,2.6,3.35]:ring(c,U,r,.024,LATTICE,"enamel",36,5)
	ring(c-U*.12,U,3.35,.024,LATTICE,"enamel",36,5)
	for i in 24:
		var d := f.basis*Vector3(cos(TAU*i/24.),0,sin(TAU*i/24.))
		rod(c+d*1.1,c+d*3.35,.015,LATTICE,"enamel",4)

func bus_shelter(f: Transform3D) -> void:
	# Blue sheet-metal shelter with a bowed translucent roof, open to the road.
	var blue := Color("24518f")
	var w := 2.7
	var d := 1.35
	for wall: Array in [[Vector3(-w*.5,0,-d*.5),Vector3(w*.5,0,-d*.5)],[Vector3(-w*.5,0,-d*.5),Vector3(-w*.5,0,d*.5)],[Vector3(w*.5,0,-d*.5),Vector3(w*.5,0,d*.5)]]:
		var a := f*(wall[0] as Vector3)
		var b := f*(wall[1] as Vector3)
		t.rail(Town.v2(a),Town.v2(b))
	part(f,Vector3(0,.14,-d*.5),w,1.98,.04,blue,"metal")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*w*.5,.14,0),.04,1.98,d,blue,"metal")
		for z: float in [-d*.5,d*.5]:part(f,Vector3(s*w*.5,-.1,z),.07,2.25,.07,blue.darkened(.2),"steel")
	part(f,Vector3(0,2.1,d*.5),w+.06,.24,.05,blue.darkened(.08),"enamel")
	part(f,Vector3(0,.44,-d*.5+.27),w-.12,.05,.36,Color("7b5a3c"),"planks")
	for s: float in [-1.,1.]:part(f,Vector3(s*.95,-.05,-d*.5+.27),.06,.5,.3,blue.darkened(.2),"steel")
	var pts := _arc(d*.5+.12,.42,8)
	for i in pts.size()-1:
		var p := pts[i]
		var q := pts[i+1]
		var l := Vector3(w*.5+.1,0,0)
		var a := Vector3(0,2.14+p.y,p.x)
		var b := Vector3(0,2.14+q.y,q.x)
		t.quad("enamel",f*(b-l),f*(b+l),f*(a+l),f*(a-l),Color("8d9498"),Rect2(0,0,w,.2))
		t.quad("enamel",f*(a-l),f*(a+l),f*(b+l),f*(b-l),Color("a9b0b2"),Rect2(0,0,w,.2))
	# Route plate, without the unreadable text.
	part(f,Vector3(w*.5-.45,2.16,d*.5+.04),.62,.42,.03,Color("e8e9e6"),"enamel")
	part(f,Vector3(w*.5-.45,2.2,d*.5+.062),.54,.34,.012,Color("2b63a8"),"enamel")
	litter_bin(f*Transform3D(Basis(),Vector3(-w*.5+.35,0,-.1)),false)

func litter_bin(f: Transform3D,solid := true) -> void:
	var c := Color("c4512c")
	if solid:obstacle(f.origin,.24,6)
	for s: float in [-1.,1.]:part(f,Vector3(s*.2,-.1,0),.035,.82,.035,c.darkened(.35),"steel")
	part(f,Vector3(0,.2,0),.36,.5,.3,c,"metal")
	part(f,Vector3(0,.7,0),.39,.03,.33,c.darkened(.18),"metal")
	part(f,Vector3(0,.731,0),.28,.004,.22,Color("2a2320"),"metal")

func _prototype(key: String) -> void:
	match key:
		"scroll":
			for s: float in [-1.,1.]:
				ring(Vector3(s*.3,0,0),B,.17,.012,WROUGHT,"steel",14,4)
				ring(Vector3(s*.3,0,0),B,.08,.01,WROUGHT,"steel",10,4)
				for k: float in [-1.,1.]:rod(Vector3(s*.13,0,0),Vector3(0,k*.21,0),.011,WROUGHT,"steel",4)
				rod(Vector3(s*.53,-.22,0),Vector3(s*.53,.22,0),.01,WROUGHT,"steel",4)
		"lattice":
			# Four thin tubes with rungs, opening into a fan under the ring.
			for i in 6:
				var d := Vector3(cos(TAU*i/6.),0,sin(TAU*i/6.))
				pipe(PackedVector3Array([d*.17-U*.3,d*.17+U*3.0,d*.24+U*3.55,d*.42+U*4.0,d*.72+U*4.32,d*1.02+U*4.48]),.017,LATTICE,"enamel",5)
			for j in 9:ring(U*(.25+j*.36),U,.17,.012,LATTICE,"enamel",10,4)
			ring(U*4.0,U,.42,.014,LATTICE,"enamel",14,4)
			rod(-U*.2,U*.1,.24,Color("8f8b82"),"stone",10)
		_:super(key)
