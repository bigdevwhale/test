extends RefCounted
## Small bus shelter of the usual town pattern, also for other streets:
## an arched sheet roof on thin posts, clear walls and one long bench.
## Drawn from the panoramas of May 2025 at Gagarina 9 and 6.
## Local X runs along the kerb, Z looks to the road.

const U := Vector3.UP
const IRON := Color("35363a")
const SHEET := Color("b3aa93")

static func _clear(b,p: Vector3,q: Vector3,h: float) -> void:
	# The glass shader is one-sided, so give each pane its reverse.
	if not b.t.mats.has("av_glass"):
		var glass := ShaderMaterial.new()
		glass.shader = load("res://game/sh/avenues_glass.gdshader")
		b.t.mats.av_glass = glass
	var c := Color(0.,0.,.5)
	b.t.quad("av_glass",p,q,q+U*h,p+U*h,c,Rect2(0,0,1,1))
	b.t.quad("av_glass",q,p,p+U*h,q+U*h,c,Rect2(0,0,1,1))

static func arched(b,f: Transform3D,w := 4.,d := 1.6,label := "") -> void:
	var m := w*.5
	var back := -d*.5
	var front := d*.5
	b.part(f,Vector3(0,-.6,0),w+.5,.72,d+.6,Color("9b9082"),"stone")
	b.t.add_deck(f,w+.5,d+.6,f.origin.y+.12)
	# Roof: one arc along the kerb, the eaves reach over both ends.
	var half := m+.32
	var rows := 14
	var arc := func(i: int,z: float) -> Vector3:
		var u := -half+2.*half*i/rows
		return f*Vector3(u,2.34+.46*(1.-pow(u/half,2.)),z)
	for i in rows:
		var a: Vector3 = arc.call(i,front+.35)
		var e: Vector3 = arc.call(i+1,front+.35)
		var c: Vector3 = arc.call(i+1,back-.2)
		var g: Vector3 = arc.call(i,back-.2)
		var uv := Rect2(0,0,a.distance_to(e),a.distance_to(g))
		b.t.quad("metal",a+U*.05,e+U*.05,c+U*.05,g+U*.05,SHEET,uv)
		b.t.quad("metal",g,c,e,a,SHEET.lightened(.2),uv)
		b.t.quad("enamel",a,e,e+U*.05,a+U*.05,SHEET.darkened(.2),Rect2(0,0,uv.size.x,.05))
		b.t.quad("enamel",c,g,g+U*.05,c+U*.05,SHEET.darkened(.2),Rect2(0,0,uv.size.x,.05))
		for z: float in [front,back]:
			b.rod(arc.call(i,z)-U*.03,arc.call(i+1,z)-U*.03,.022,IRON,"steel",5,-1,false)
	for s: float in [-1.,1.]:
		for z: float in [front,back]:
			var foot := f*Vector3(s*m,.1,z)
			b.rod(foot,foot+U*2.38,.028,IRON,"steel",7)
			b.obstacle(foot,.05,7)
		b.rod(f*Vector3(s*m,2.44,back),f*Vector3(s*m,2.44,front),.022,IRON,"steel",5)
	# Four clear bays raised off the floor and one end wall.
	var walls := [[Vector3(-m,.42,back),Vector3(m,.42,back),4],[Vector3(-m,.42,back+.04),Vector3(-m,.42,front-.25),2]]
	for wall: Array in walls:
		var p: Vector3 = f*(wall[0] as Vector3)
		var q: Vector3 = f*(wall[1] as Vector3)
		var bays: int = wall[2]
		for i in bays:
			var l := p.lerp(q,float(i)/bays)
			var r := p.lerp(q,float(i+1)/bays)
			_clear(b,l,r,1.76)
			b.rod(r-U*.32,r+U*1.86,.017,IRON,"steel",5)
			# Faint ribs of the cellular sheet.
			for k in 9:
				var x := l.lerp(r,(k+1)/10.)
				b.rod(x,x+U*1.76,.006,Color("a9aeab"),"enamel",4,-1,false)
		for y: float in [0.,1.76]:b.rod(p+U*y,q+U*y,.02,IRON,"steel",5)
		b.t.rail(Town.v2(p),Town.v2(q))
	for row: Array in [[-1.15,1.15,.38,.5],[-.45,1.05,.4,.56],[.72,1.2,.3,.42]]:
		b.part(f,Vector3(row[0],row[1],back+.03),row[2],row[3],.008,Color("d8d2c4"))
		b.part(f,Vector3(row[0],row[1]+row[3]*.55,back+.037),row[2]*.8,row[3]*.28,.006,Color("a9584a"))
	# One plank from post to post.
	b.part(f,Vector3(0,.5,back+.36),w-.12,.05,.34,Color("a98f68"),"planks")
	for x: float in [-m+.25,0.,m-.25]:
		b.part(f,Vector3(x,.1,back+.36),.05,.4,.26,IRON,"steel")
	b.rect(b.pos(f,0,0,back+.36),w-.12,.34)
	var seat: Transform3D = b.pos(f,0,.1,back+.36)
	b.t.d.benches.append({"name":"","x":seat.origin.x,"z":seat.origin.z,
			"dx":f.basis.z.x,"dz":f.basis.z.z,"view":0,"custom":true})
	if label!="":
		var board: Transform3D = b.pos(f,m-.75,2.62,front+.3)
		b.part(board,Vector3.ZERO,1.1,.42,.05,Color("2d3035"),"enamel")
		b.letters(label,b.pos(board,0,.3,.034),.9,.2,Color("dcdad2"),.01)
