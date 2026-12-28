extends "res://game/commercial.gd"
## Shared masonry details for the south road. Local +Z is always outward.

const IVORY := Color("e6d3ac")
const JOINT := Color("5e5d59")
const CAST := Color("878684")
const RETURN := Color("372f2e")
const RUST := Color("8a5336")


func site_frame(b: Dictionary) -> Transform3D:
	var r: Array=b.bel_frame
	return Transform3D(Basis(U,-float(r[2])),Vector3(r[0],b.y,r[1]))


func on_ground(f: Transform3D,x: float,z: float,a:=.0) -> Transform3D:
	var q:=pos(f,x,0,z,a)
	q.origin.y=t.world.ground(q.origin.x,q.origin.z)
	return q


func lintel(f: Transform3D,x: float,y: float,span: float,rise: float,w: float,depth: float,c: Color,mat:="paint") -> void:
	var q:=pos(f,x,y,0.)
	q.basis=q.basis*Basis(B,atan2(rise,span))
	part(q,-U*(w*.5),Vector2(span,rise).length(),w,depth,c,mat)


func arch_stones(f: Transform3D,r: float,width: float,depth: float,c: Color,count:=13,mat:="brickw") -> void:
	# A real return on both sides of each radial course. The small gap at
	# the springing is the mortar line at the jamb, not a second arch.
	for i in count:
		var a:=PI*(i+.5)/count
		var m:=r+width*.5
		var q:=pos(f,cos(a)*m,sin(a)*m,depth*.5)
		q.basis=q.basis*Basis(B,a-PI*.5)
		part(q,-U*(width*.52),2.02*m*tan(.5*PI/count),width,depth,c.darkened(.05 if i%4==0 else .0),mat)


func arched_recess(f: Transform3D,w: float,h: float,c: Color,mat:="enamel",n:=16) -> void:
	# Plane with an exact circular crown and a continuously mapped spring.
	var r:=w*.5
	var mid:=f.origin+U*(h-r)
	var d:=f.basis.x*r
	t.quad(mat,f.origin-d,f.origin+d,mid+d,mid-d,c,Rect2(0.,r,w,h-r))
	for i in n:
		var a:=i*PI/n
		var b:=(i+1)*PI/n
		var p:=mid+U*r*sin(a)+d*cos(a)
		var q:=mid+U*r*sin(b)+d*cos(b)
		t.quad(mat,mid,p,q,q,c,Rect2(0.,0.,r,r))


func sill(f: Transform3D,w: float,depth:=.35,c:=CAST) -> void:
	part(f,Vector3(0,-.076,depth*.33),w,.076,depth,c,"stone")
	part(f,Vector3(0,-.12,depth*.67),w-.06,.066,depth*.126,JOINT,"stone")


func surround(f: Transform3D,w: float,h: float,thick: float,deep: float,c: Color) -> void:
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w+.085+thick)*.5,-.025,deep*.5),thick,h+.05,deep,c,"plaster")
	part(f,Vector3(0,h+.025,deep*.5),w+2.*thick+.08,thick,deep,c,"plaster")
	sill(f,w+2.*thick+.15,deep+.125,c)


func shed_roof(f: Transform3D,w: float,d: float,rise: float,col: Color) -> void:
	# Hipped roof with the ridge following the longer side.
	var q:=f
	if d>w:
		q=pos(f,0,0,0,PI*.5)
		var tmp:=w
		w=d
		d=tmp
	part(q,-U*.118,w,.124,d,col.darkened(.22),"metal")
	var a:=q*Vector3(-.5*w,0.,.5*d)
	var b:=q*Vector3(.5*w,0.,.5*d)
	var c:=q*Vector3(.5*w,0.,-.5*d)
	var e:=q*Vector3(-.5*w,0.,-.5*d)
	var left:=q*Vector3(-.5*w+.417*d,rise,0.)
	var right:=q*Vector3(.5*w-.417*d,rise,0.)
	var tint:=Color(col,.81)
	var h:=Vector2(rise,.5*d).length()
	t.quad("av_skin",a,b,right,left,tint,Rect2(0.,0.,w,h))
	t.quad("av_skin",c,e,left,right,tint,Rect2(0.,0.,w,h))
	t.quad("av_skin",b,c,right,right,tint,Rect2(0.,0.,d,h))
	t.quad("av_skin",e,a,left,left,tint,Rect2(0.,0.,d,h))
	rod(left,right,.087,col,"metal",7)
	for p: Vector3 in [a,e]:rod(p,left,.064,col,"metal",6)
	for p: Vector3 in [b,c]:rod(p,right,.064,col,"metal",6)


func sheet_run(f: Transform3D,start: Vector2,end: Vector2,height: float,col: Color) -> void:
	var n:=ceili(start.distance_to(end)/3.08)
	var step:=(end-start)/n
	var angle:=-step.angle()
	var half:=step.length()*.5
	for i in n:
		var p:=start+step*i
		var a:=on_ground(f,p.x,p.y,angle)
		var b:=on_ground(f,p.x+step.x,p.y+step.y,angle)
		var slope:=atan2(b.origin.y-a.origin.y,step.length())
		var q:=pos(a,half,(b.origin.y-a.origin.y)*.5,0.)
		q.basis=q.basis*Basis(B,slope)
		var length_:=a.origin.distance_to(b.origin)
		part(q,-U*.128,length_+.018,height+.128,.049,Color(col.darkened(dice.randf_range(.0,.07)),.55),"av_skin")
		part(q,Vector3(0,height-.032,0.),length_+.023,.043,.075,ZINC,"metal")
		part(a,-U*.19,.074,height+.247,.103,JOINT,"steel")
		t.rail(Town.v2(a.origin),Town.v2(b.origin))
