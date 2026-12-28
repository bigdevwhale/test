extends "res://game/commercial.gd"
## Exposed base of a long block on a slope. The footing steps down with the
## ground, doors above the ground get a flight of steps. Heights follow the
## relief (tools/even_streets.py, PLINTHS), the shape of the steps is a guess.

const RISE := .155


## Projecting footing along one wall. f stands in the middle of the wall at
## floor level and looks outwards.
func footing(f: Transform3D,w: float,c: Color) -> void:
	var n := maxi(1,roundi(w/5.8))
	var span := w/n
	for i in n:
		var x := (i+.5)*span-w*.5
		var low := INF
		var high := -INF
		for s: float in [-.5,0.,.5]:
			var p := f*Vector3(x+s*span,0.,.9)
			var y := t.gy(p.x,p.z).y
			low = minf(low,y)
			high = maxf(high,y)
		if f.origin.y-low<.35:continue
		var top := minf(snappedf(high+.42,.3),f.origin.y-.06)
		var seg := pos(f,x,top-f.origin.y,.1)
		part(seg,-U*(top-low+.7),span+.02,top-low+.7,.2,c.darkened(.1),"stone")
		part(seg,Vector3(0,-.01,.02),span+.06,.05,.27,c.lightened(.16),"stone")


## Steps from a door down to the ground. reach: depth of the landing that the
## door already has.
func steps(f: Transform3D,w: float,reach: float,c: Color) -> void:
	var foot := f*Vector3(0.,0.,reach+1.4)
	var n := ceili((f.origin.y-t.gy(foot.x,foot.z).y-.06)/RISE)
	if n<1:return
	var a := pos(f,0.,-n*RISE,0.)
	part(a,-U*.9,w,.9+(n-1)*RISE,reach,c,"stone")
	flight(a,w,reach,n,RISE,c,n>2)
