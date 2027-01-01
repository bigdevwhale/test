extends Node3D
## Six turned profiles, shared by both players through instance colour.
## Coordinates below are millimetres. The felt under each piece sits on
## either the light table surface or the raised dark inlay.
const Game=preload("res://game/residents/chess_match.gd")
const Parts=preload("res://game/leisure/props.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
const IVORY:=Color("f3d9aa")
const DARK:=Color("583833")
const BRASS:=Color("ddae6e")
const WOOD:=Color.WHITE
const LIP:=Color("d4b8a5")
const FELT:=Color("405948")
const PROFILES:=[
	[24,27,29,25,66,21,71,26,75,27,80,31,87,31],
	[24,27,30,27,34,23,38,21],
	[24,27,30,22,44,16,70,12,76,15,79,24,84,24,88,16,93,13],
	[24,29,29,27,40,20,78,13,85,17,88,25,94,25,96,16,103,17,120,28],
	[24,32,31,25,48,20,88,15,91,24,97,26,100,17,108,16,119,24,124,23,129,8],
	[24,21,30,18,45,11,48,15,51,19,55,18,57,13]]
var range_squared:=INF
var profiles:={}
var detail:=-1
var models:Array[MultiMeshInstance3D]=[]
var slots:=PackedInt32Array()
var frame:=-1
var round_id:=-1

static func lathe(p:Parts,profile:Array,col:Color,segments:int,rough:=.422)->void:
	var start:=p.p.size()
	for i in range(0,profile.size(),2):
		var h:=float(profile[i])*.001
		var r:=float(profile[i+1])*.001
		var slope:=(float(profile[maxi(1,i-1)])-float(profile[mini(i+3,profile.size()-1)]))/(float(profile[mini(i+2,profile.size()-2)])-float(profile[maxi(0,i-2)]))
		for j in segments:
			var axis:=Vector3(cos(TAU*j/segments),.0,sin(TAU*j/segments))
			p.append(U*h+axis*r,(axis+U*slope).normalized(),col,Vector2(rough,.0))
			if i==0:continue
			var a:=start+(i>>1)*segments+j
			var b:=start+(i>>1)*segments+(j+1)%segments
			p.face(a-segments,a,b,b-segments)

static func horse(p:Parts,segments:int)->void:
	# Hand-carved arched neck, brow, forward muzzle and a scalloped mane.
	p.tube(Vector3(0,.034,-.003),Vector3(0,.092,-.008),.022,WOOD,.0,.419,segments,.013)
	p.ellipsoid(Vector3(0,.067,-.007),Vector3(.019,.034,.022),WOOD,.0,.443,Basis(R,.15),segments,6)
	p.ellipsoid(Vector3(0,.093,.003),Vector3(.017,.018,.024),WOOD,.0,.426,Basis(R,.25),segments,6)
	p.tube(Vector3(0,.095,.005),Vector3(0,.078,.038),.015,WOOD,.0,.431,segments,.009)
	p.ellipsoid(Vector3(0,.078,.037),Vector3(.012,.0095,.009),WOOD,.0,.427,Basis.IDENTITY,8,4)
	for side:int in [-1,1]:
		p.tube(Vector3(.009*side,.102,-.007),Vector3(.012*side,.124,-.012),.007,WOOD,.0,.467,7,.001)
		p.band(Vector3(.016*side,.096,.011),R,.0031,.003,FELT,.11,.44,7)
		p.band(Vector3(.011*side,.081,.038),R,.0017,.002,LIP,.0,.516,6)
	for i in 7:
		var az:=.29+i*.294
		var at:=Vector3(0,.06+.05*sin(az),-.005-.025*cos(az))
		p.tube(at,at+Vector3(0,-.013,-.009),.007,LIP,.0,.455,7,.005)

static func piece(p:Parts,kind:int,detailed:bool)->ArrayMesh:
	var width:=.034 if kind==Game.PAWN else (.046 if kind in [Game.QUEEN,Game.KING] else .041)
	if not detailed:
		var h:=float(Game.HEIGHT[kind])
		lathe(p,[0,width*1000.,23,width*850.,h*625.,14,h*792.,23,h*931.,17,h*1000.,0],WOOD,7)
	else:
		var segments:=16
		var foot:=width*1000.
		lathe(p,[0,foot*.96,3,foot],FELT,segments,.71)
		lathe(p,[3,foot,6,foot,9,foot*.96,11,foot*.87,15,foot*.85,20,foot*.81,24,float(PROFILES[kind][1])],WOOD,segments)
		p.band(U*.0125,U,width*.89,.0028,LIP,.07,.45,segments)
		lathe(p,PROFILES[kind],WOOD,segments)
		match kind:
			Game.PAWN:
				p.ellipsoid(U*.072,Vector3.ONE*.017,WOOD,.0,.374,Basis.IDENTITY,14,8)
			Game.KNIGHT:horse(p,12)
			Game.BISHOP:
				lathe(p,[93,13,97,19,103,20,110,18,124,7,128,4],WOOD,segments)
				p.ellipsoid(U*.13,Vector3.ONE*.005,BRASS,.18,.382,Basis.IDENTITY,10,5)
				var mitre:=Basis(B,-.454)
				p.box(Vector3(.005,.117,.0),Vector3(.003,.019,.027),LIP,.0,.5,mitre)
			Game.QUEEN:
				p.band(U*.12,U,.028,.002,LIP,.0,.43,segments)
				for i in 8:
					var v:=Basis(U,i*TAU/8.)*B
					p.tube(U*.117+v*.022,U*.136+v*.029,.0055,WOOD,.0,.418,7,.0025)
					p.ellipsoid(U*.136+v*.029,Vector3.ONE*.004,WOOD,.0,.39,Basis.IDENTITY,8,4)
				p.ellipsoid(U*.122,Vector3(.019,.018,.019),WOOD,.0,.381,Basis.IDENTITY,12,6)
				p.ellipsoid(U*.141,Vector3.ONE*.006,BRASS,.17,.35,Basis.IDENTITY,8,5)
			Game.KING:
				p.box(U*.145,Vector3(.01,.034,.009),WOOD,.0,.4)
				p.box(U*.15,Vector3(.029,.01,.009),WOOD,.0,.4)
				p.band(U*.131,U,.011,.006,BRASS,.13,.42,12)
			Game.ROOK:
				p.band(U*.087,U,.031,.003,WOOD,.0,.39,segments)
				p.band(U*.089,U,.021,.001,LIP,.0,.51,segments)
				for i in 8:
					var ring:=Basis(U,i*TAU/8.)
					p.box(U*.096+ring.z*.025,Vector3(.013,.018,.01),WOOD,.0,.413,ring)
	var mesh:=ArrayMesh.new()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=p.p
	data[Mesh.ARRAY_NORMAL]=p.n
	data[Mesh.ARRAY_COLOR]=p.c
	data[Mesh.ARRAY_TEX_UV]=p.tex
	data[Mesh.ARRAY_INDEX]=p.ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,p.mat)
	p.p.clear()
	p.n.clear()
	p.c.clear()
	p.tex.clear()
	p.ix.clear()
	return mesh

func build(detailed:bool)->void:
	# Reuse both detail levels across tables and repeated visits.
	if not profiles.has(detailed):
		var p:=Parts.new()
		var shapes:Array[ArrayMesh]=[]
		for kind in 6:shapes.append(piece(p,kind,detailed))
		profiles[detailed]=shapes
	for kind in 6:
		if kind>=models.size():
			var node:=MultiMeshInstance3D.new()
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.instance_count=Game.TYPES.count(kind)*2
			node.multimesh=mm
			models.append(node)
			add_child(node)
		models[kind].multimesh.mesh=profiles[detailed][kind]
		models[kind].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detailed else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if slots.is_empty():
		var count:=PackedInt32Array([0,0,0,0,0,0])
		for id in 32:
			var kind:int=Game.TYPES[id&15]
			var slot:=count[kind]
			slots.append(slot)
			count[kind]+=1
			models[kind].multimesh.set_instance_color(slot,IVORY if id<16 else DARK)

func display(game:Game)->void:
	var desired:=1 if range_squared<(196. if detail==1 else 144.) else 0
	if desired!=detail:
		build(desired==1)
		detail=desired
	range_squared=INF
	var change:=frame!=game.ply or round_id!=game.line
	if not change and game.phase!="move":return
	frame=game.ply
	round_id=game.line
	for id in 32:
		if not change and id!=game.active:continue
		var kind:int=Game.TYPES[id&15]
		var at:=game.carried() if id==game.active else Game.place(game.squares[id])
		var facing:=Basis(U,PI if id<16 else .0)
		var orientation:=Transform3D(facing,at)
		models[kind].multimesh.set_instance_transform(slots[id],orientation)
