extends Node3D
## A folding field easel with three independent feet. No continuously-updated
## viewport: the pigment and the completed sketch share one image.
const Parts=preload("res://game/leisure/props.gd")
const Pose=preload("res://game/residents/painter_pose.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const BEECH:=Color("c68a4d")
const LIGHT:=Color("e2ae74")
const WALNUT:=Color("755039")
const GOLD:=Color("cf9a53")
const GRAY:=Color("9fa49d")
const PAPER:=Color("f2e7ce")
const DARK:=Color("443634")
const PAINT:=[Color("f7ead0"),Color("eab547"),Color("e46339"),Color("9c3d53"),Color("394583"),Color("3a8199"),Color("648255")]
var seen:=false
var canvas:ShaderMaterial
var palette:MeshInstance3D
var brush:MeshInstance3D
var stain:MeshInstance3D
var facing:=Basis.IDENTITY
var detail:=true
var hands:Dictionary

func stave(p:Parts,a:Vector3,b:Vector3,w:float,d:float,col:Color)->void:
	var direction:=b-a
	var y:=direction.normalized()
	var x:=y.cross(B).normalized()
	var frame:=Basis(x,y,x.cross(y))
	p.box((a+b)*.5,Vector3(w,direction.length(),d),col,.0,.71,frame)
	p.box((a+b)*.5+frame.x*(.455*w),Vector3(.09*w,direction.length(),d+.0007),LIGHT,.0,.62,frame)

func frame(p:Parts,pose:Pose)->void:
	var edge:=pose.panel
	var wood:Color=[BEECH,Color("946446"),Color("bd855c")][pose.index%3]
	var bars:Array[Vector3]=[]
	for i in 3:
		var at:Vector3=Pose.FEET[i]+U*pose.foot_y[i]
		var hinge:=edge*Vector3((i-.5)*.064 if i<2 else .0,.235 if i<2 else .171,.066 if i<2 else .089)
		var upper:=hinge.lerp(at,.634)
		var lower:=hinge.lerp(at,.488)
		var slip:=edge.basis.z*.021*(1. if i<2 else -1.)
		stave(p,hinge,upper,.036,.023,wood)
		stave(p,lower+slip,at,.026,.018,BEECH)
		stave(p,upper.lerp(hinge,.061)+slip*.45,upper+slip*.45,.041,.048,WALNUT)
		var nut:=upper.lerp(hinge,.034)
		p.band(nut,edge.basis.z,.009,.067,GOLD,.68,.39)
		p.band(nut-edge.basis.z*.035,edge.basis.z,.0058,.005,DARK,.62)
		p.tube(at,at.lerp(hinge,.027),.018,DARK,.05,.79,8)
		bars.append(at.lerp(hinge,.384))
	for i in 2:
		var mid:Vector3=bars[i].lerp(bars[2],.5)-U*.046
		p.tube(bars[i],mid,.0032,WALNUT,.1,.79,6)
		p.tube(mid,bars[2],.0032,WALNUT,.1,.79,6)
	p.band(edge*Vector3(.0,.172,.074),edge.basis.x,.015,.193,GOLD,.73,.32)
	for s in [-1,1]:
		p.box(edge*Vector3(.021*s,.165,.078),Vector3(.006,.044,.061),WALNUT,.27,.54,edge.basis)
	p.box(edge*Vector3(.0,.122,.037),Vector3(.032,.356,.026),LIGHT,.0,.63,edge.basis)
	p.box(edge*Vector3(.0,.193,.007),Vector3(.104,.025,.077),wood,.0,.68,edge.basis)
	p.band(edge*Vector3(.0,.193,-.032),-edge.basis.z,.0094,.013,GOLD,.61,.41)
	# Shallow front lip and flush clips leave the lower strokes accessible.
	p.box(edge*Vector3(.0,-.191,.023),Vector3(.611,.021,.070),wood,.0,.64,edge.basis)
	p.box(edge*Vector3(.0,-.192,-.012),Vector3(.613,.018,.009),LIGHT,.0,.64,edge.basis)
	p.box(edge*Vector3(.0,.0,.011),Vector3(Pose.WIDTH+.009,Pose.HEIGHT+.008,.021),PAPER,.0,.89,edge.basis)
	for side in [-1,1]:
		p.box(edge*Vector3(side*.254,.0,.027),Vector3(.019,.348,.013),BEECH,.0,.69,edge.basis)
		p.box(edge*Vector3(.0,side*.164,.027),Vector3(.505,.02,.014),BEECH,.0,.69,edge.basis)
		p.box(edge*Vector3(side*.162,-.181,-.006),Vector3(.036,.008,.007),GOLD,.63,.36,edge.basis)
	# Paint box, brass latches and a pocket for spare brushes.
	p.box(edge*Vector3(.0,-.267,.046),Vector3(.435,.083,.167),WALNUT,.0,.62,edge.basis)
	p.box(edge*Vector3(.0,-.249,.046),Vector3(.443,.047,.172),wood,.0,.56,edge.basis)
	for s in [-1,1]:
		p.box(edge*Vector3(s*.163,-.271,-.042),Vector3(.022,.031,.008),GOLD,.62,.34,edge.basis)
		p.box(edge*Vector3(s*.103,-.264,-.043),Vector3(.017,.017,.009),DARK,.57,.27,edge.basis)
	p.tube(edge*Vector3(-.103,-.264,-.047),edge*Vector3(.103,-.264,-.047),.0062,GOLD,.54,.42,8)
	for i in 3:
		var centre:=edge*Vector3(-.169+i*.071,-.219,-.014)
		p.band(centre,edge.basis.x,.009,.051,PAPER,.25,.58,9)
		p.band(centre,edge.basis.x,.0093,.022,PAINT[i*2+1],.13,.53)
		p.band(centre+edge.basis.x*.029,edge.basis.x,.005,.009,DARK)
	var jar:=edge*Vector3(-.316,-.286,.021)
	p.box(edge*Vector3(-.257,-.257,.021),Vector3(.093,.019,.036),WALNUT,.0,.72,edge.basis)
	p.band(jar+U*.031,U,.039,.013,GOLD,.62,.34,12)
	p.tube(jar,jar+U*.093,.034,GRAY,.54,.39,12,.039)
	p.band(jar+U*.091,U,.04,.006,GOLD,.63,.34,12)
	p.band(jar+U*.094,U,.036,.001,DARK)
	for i in 3:
		var point:=jar+Vector3((i-1)*.025,.156+.023*i,-.028)
		p.tube(jar+U*.051,point,.0037,wood,.0,.61,6)
		p.tube(point,point+U*.019,.0045,PAINT[1+i*2],.0,.62,6,.002)
	p.node(self,"Etude box")

func quad(p:Parts,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	var i:=p.p.size()
	var n:=(b-a).cross(d-a).normalized()
	for pos:Vector3 in [a,b,c,d]:p.append(pos,n,col,Vector2(.6,.0))
	p.face(i,i+1,i+2,i+3)

func tools(p:Parts)->void:
	# Oval thumb hole and irregular outer edge, joined in matching strips.
	var up:=U*.0048
	var hole:=Vector3(.034,.0,-.043)
	for i in 40:
		var a:=TAU*i/40.
		var b:=TAU*(i+1)/40.
		var l:=Vector3(cos(a)*.126,.0,sin(a)*.089)
		var r:=Vector3(cos(b)*.126,.0,sin(b)*.089)
		var h:=hole+Vector3(cos(a)*.013,.0,sin(a)*.018)
		var j:=hole+Vector3(cos(b)*.013,.0,sin(b)*.018)
		quad(p,l+up,h+up,j+up,r+up,LIGHT)
		quad(p,l-up,r-up,j-up,h-up,BEECH)
		quad(p,l+up,r+up,r-up,l-up,BEECH)
		quad(p,h+up,h-up,j-up,j+up,WALNUT)
	for i in PAINT.size():
		var at:Vector3=Pose.DAUBS[i]-U*.008
		p.ellipsoid(at,Vector3(.019,.006,.014),PAINT[i],.0,.44,Basis(U,i*1.638),8,4)
		p.ellipsoid(at+Vector3(.004,.003,.001),Vector3(.007,.005,.014),PAINT[i].lightened(.133),.0,.44,Basis(U,i*1.17),7,3)
		p.ellipsoid(at*.71,Vector3(.013,.0017,.008),PAINT[i].lerp(PAPER,.37),.0,.61,Basis(U,i*1.17),6,4)
	palette=p.node(self,"Palette")
	p.tube(-U*.128,U*.068,.0037,Color("335c60"),.0,.34,8,.0068)
	p.band(-U*.127,U,.0041,.008,BEECH,.0,.51,8)
	p.tube(U*.066,U*.094,.0071,GRAY,.71,.24,10,.0083)
	p.band(U*.073,U,.0076,.0048,GOLD,.73,.34,9)
	p.tube(U*.094,U*.114,.0083,WALNUT,.0,.62,8,.0076)
	brush=p.node(self,"Sable")
	p.tube(U*.111,U*Pose.HANDLE,.0081,Color.WHITE,.0,.41,8,.0028)
	stain=p.node(self,"Wet pigment")
	var mat:=StandardMaterial3D.new()
	mat.roughness=.51
	stain.material_override=mat

func build(at:Transform3D,pose:Pose,study:Texture2D)->void:
	transform=at
	var p:=Parts.new()
	frame(p,pose)
	tools(p)
	var quad:=QuadMesh.new()
	quad.size=Vector2(Pose.WIDTH,Pose.HEIGHT)
	canvas=ShaderMaterial.new()
	canvas.shader=preload("res://game/sh/painter_canvas.gdshader")
	canvas.set_shader_parameter("study",study)
	var face:=MeshInstance3D.new()
	face.name="Canvas"
	face.mesh=quad
	face.material_override=canvas
	face.transform=pose.panel*Transform3D(Basis(U,PI),-B*.0016)
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)

func offer(style:Dictionary,pose:Pose,yaw:float,distance_squared:float)->void:
	seen=true
	facing=Basis(U,yaw)
	hands=style
	hands.erase("contact_l")
	hands.erase("contact_r")
	canvas.set_shader_parameter("progress",pose.progress)
	canvas.set_shader_parameter("bristles",pose.mark)
	canvas.set_shader_parameter("pressure",smoothstep(.968,.999,pose.pressure))
	detail=distance_squared<487.

func attach(pose:Pose)->void:
	seen=false
	# Without a compatible motion atlas or a free IK row the resident can
	# still study the easel. Hide handheld tools until their owners are posed.
	var equipped:=hands.has("contact_l") and hands.has("contact_r")
	palette.visible=equipped
	brush.visible=equipped
	stain.visible=equipped and detail
	if not equipped:
		hands={}
		return
	var left:Vector3=facing*hands.contact_l/pose.height
	var right:Vector3=facing*hands.contact_r/pose.height
	palette.transform=pose.palette.translated(left-pose.palette_hand)
	var endpoint:=pose.tip
	if pose.dip>.001:endpoint+=(left-pose.palette_hand)*pose.dip
	var shaft:=endpoint-right
	# Keep the very end inside the paint rather than gripping a floating stick.
	# Small variations in reach are taken up along the brush shaft.
	brush.transform=Transform3D(Parts.axes(shaft).scaled_local(Vector3(1.,shaft.length()/Pose.HANDLE,1.)),right)
	stain.transform=brush.transform
	if detail:stain.material_override.albedo_color=PAINT[pose.loaded]
	hands={}
