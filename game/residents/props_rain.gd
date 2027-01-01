extends RefCounted
## A folding umbrella shares one mesh for every colour and opening phase.
## The sewn gores, ribs and runner are measured in three matched positions.
## The GPU interpolates them as a unit without adding per-rib scene nodes.
const Parts=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const HUB:=.817
const RIB:=.601
const STRUT:=.314
const PANELS:=8
const FRAME:=Color("3c434b")
const NICKEL:=Color("b6bfc1")
const GUM:=Color("282629")
const FABRIC:=Color(.96,.96,.96,.0)
const BINDING:=Color(.71,.71,.71,.25)
const HANDLE:=Color(.8,.71,.61,.5)
const PALETTE:=[
	Color("2d4566"),Color("92404a"),Color("29605f"),Color("31363c"),
	Color("4f6956"),Color("bd8440"),Color("666386"),Color("47688b"),
	Color("854a6d"),Color("af5c3a"),Color("344448"),Color("477b84")]

var p:Parts
var woven:=PackedVector2Array()
var opened:=1.
var fine:=true

static func direction(i:int)->Vector3:
	var a:=TAU*i/PANELS
	return Vector3(sin(a),.0,cos(a))

func rib(t:float)->Vector2:
	# Integral of the unit tangent of a rib of constant length. The spring
	# steel is nearly straight when furled, arched under tension when open.
	var half:=t*(.013+.775*opened)*.5
	var mid:=lerpf(1.514,.039,opened)+half
	var chord:=t*RIB*(sin(half)/half if t>.0001 else 1.)
	return Vector2(.008+chord*cos(mid),HUB-chord*sin(mid))

func point(a:Vector3,b:Vector3,v:float,t:float)->Vector3:
	var rail:=rib(t)
	var c:=a.lerp(b,v)
	var across:=sin(v*PI)
	var fold:=.5-.5*cos(v*TAU*2.)
	var loose:=.022*fold*(1.-opened)*smoothstep(.0,.63,t)
	var tension:=.032*across*rail.x*(1.-.91*t*t)
	var sag:=.011*across*t*sin(t*PI*.89)
	return c*rail.x+c.normalized()*(tension+loose)+U*(rail.y-sag)

func panel(i:int)->void:
	var a:=direction(i)
	var b:=direction(i+1)
	var rows:=10 if fine else 4
	var width:=8 if fine else 3
	var first:=p.p.size()
	for j in rows+1:
		var t:=float(j)/rows
		for k in width+1:
			var v:=float(k)/width
			var pos:=point(a,b,v,t)
			var along:=point(a,b,v,t+.001)-point(a,b,v,maxf(.0,t-.001))
			var across:=point(a,b,v+.001,t)-point(a,b,v-.001,t)
			var normal:=along.cross(across).normalized()
			p.append(pos,normal,FABRIC,Vector2(.534,.0))
			woven.append(Vector2(float(i)+v,t))
			if j and k:
				var q:=first+j*(width+1)+k
				p.face(q-width-2,q-1,q,q-width-1)
	if not fine:return
	var piping:=[]
	for k in width+1:piping.append(point(a,b,float(k)/width,1.))
	p.curve(piping,.0024,BINDING,.0,.58,5)
	var bow:=[]
	for j in rows+1:
		var rail:=rib(float(j)/rows)
		bow.append(a*rail.x+U*(rail.y-.0048))
	p.curve(bow,.00256,FRAME,.54,.39,5)
	var tip:Vector3=bow[-1]
	var end:Vector3=tip+(tip-bow[-2]).normalized()*.012
	p.tube(tip,end,.0047,FRAME,.42,.41,6,.0039)
	var pivot:Vector3=bow[4]
	var y:=pivot.y-sqrt(maxf(.0,STRUT*STRUT-pow(pivot.dot(a)-.014,2.)))
	p.tube(U*y+a*.014,pivot,.0032,NICKEL,.71,.31,5)
	p.band(pivot,a.cross(U),.0051,.008,GUM,.21,.6,6)
	if i==0:
		p.band(U*y,U,.016,.028,FRAME,.31,.54,11)
		p.band(U*(y-.016),U,.013,.012,NICKEL,.62,.34,10)
		p.band(U*(y-.033),U,.013,.025,GUM,.0,.59,10)

func frame()->void:
	var sides:=12 if fine else 6
	p.tube(-U*.092,U*HUB,.0067,FRAME,.77,.31,sides)
	p.band(U*(HUB+.013),U,.012,.038,GUM,.26,.56,sides)
	p.band(U*HUB,U,.023,.013,BINDING,.0,.49,sides)
	p.band(U*(HUB-.019),U,.014,.028,FRAME,.53,.42,sides)
	p.tube(-U*.103,U*.061,.0188,HANDLE,.04,.57,sides,.0167)
	p.band(U*.065,U,.0185,.01,NICKEL,.66,.28,sides)
	var hook:=[]
	var n:=13 if fine else 5
	for i in n+1:
		var theta:=i*PI/n
		hook.append(Vector3(.0,-.099-.039*sin(theta),.039*(1.-cos(theta))))
	p.curve(hook,.0189,HANDLE,.04,.55,sides)
	p.band(hook[-1],U,.019,.012,GUM,.07,.63,sides)
	if fine:
		p.band(U*.076,U,.012,.017,FRAME,.44,.47,10)
		p.band(-U*.081,U,.0195,.006,GUM,.07,.52,12)
		p.box(Vector3(.0,.038,.016),Vector3(.013,.026,.0048),GUM,.24,.42)
		p.box(Vector3(.0,.042,.019),Vector3(.007,.002,.001),NICKEL,.43,.32)
		p.curve([Vector3(.0,-.083,-.018),Vector3(.0,-.143,-.052),Vector3(.0,-.211,-.034),
			Vector3(.0,-.221,-.018),Vector3(.0,-.194,-.012),Vector3(.0,-.086,-.017)],.0036,GUM,.03,.69,5)

func shape(progress:float)->Parts:
	p=Parts.new()
	opened=progress
	woven.clear()
	for i in PANELS:
		panel(i)
		woven.resize(p.p.size())
	frame()
	woven.resize(p.p.size())
	return p

static func packed(vectors:PackedVector3Array)->PackedFloat32Array:
	var values:=PackedFloat32Array()
	values.resize(4*vectors.size())
	for i in vectors.size():
		var v:=vectors[i]
		values[i*4]=v.x
		values[i*4+1]=v.y
		values[i*4+2]=v.z
	return values

func mesh(material:ShaderMaterial,detail:bool)->ArrayMesh:
	fine=detail
	var closed:=shape(.0)
	var halfway:=shape(.5)
	var full:=shape(1.)
	assert(closed.p.size()==full.p.size() and halfway.p.size()==full.p.size())
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=full.p
	arrays[Mesh.ARRAY_NORMAL]=full.n
	arrays[Mesh.ARRAY_COLOR]=full.c
	arrays[Mesh.ARRAY_TEX_UV]=full.tex
	arrays[Mesh.ARRAY_TEX_UV2]=woven
	arrays[Mesh.ARRAY_INDEX]=full.ix
	arrays[Mesh.ARRAY_CUSTOM0]=packed(closed.p)
	arrays[Mesh.ARRAY_CUSTOM1]=packed(halfway.p)
	arrays[Mesh.ARRAY_CUSTOM2]=packed(closed.n)
	arrays[Mesh.ARRAY_CUSTOM3]=packed(halfway.n)
	var flags:=0
	for k in [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]:
		flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<k
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	m.surface_set_material(0,material)
	m.custom_aabb=AABB(Vector3(-.564,-.245,-.564),Vector3(1.128,1.122,1.128))
	return m

func build(all:Dictionary)->void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/resident_rain.gdshader")
	all.canopy=mesh(material,true)
	all.canopy_low=mesh(material,false)

