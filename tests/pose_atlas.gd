extends SceneTree
## The two eyes and mouth use the same physical slot. Verify preservation
## while the draw order changes, with duplicate renders and skipped frames.
const Atlas=preload("res://game/residents/pose_atlas.gd")
const Motion=preload("res://game/residents/motion.gd")
var checked:=0
var failed:=0

func check(ok:bool,what:String)->void:
	checked+=1
	if not ok:
		failed+=1
		if failed<8:push_error(what)

func bank(width:int,n:int)->void:
	var atlas:=Atlas.new(width,n)
	var saved:={}
	for j in 71:
		atlas.begin(j*2)
		var b:=atlas.base
		atlas.begin(j*2)
		check(b==atlas.base,"Repeated pass rotated row bank")
		var now:={}
		for i in n:
			var id:=(11*i+17*j)%n
			var row:int=1+b+i
			var f:float=1./[30.,60.,120.][j%3]
			if j==18:f=.0
			var target:=Vector2(1.14,-.61) if (j/4)%2 else Vector2(-1.22,.45)
			var head:=atlas.focus(row,id,target,f)
			if f==.0 or not saved.has(id):
				check(head==target,"New or paused pose drifted")
			else:
				var p:Vector2=saved[id][1]
				var diff:Vector2=(head-p)/Vector2(4.15,2.93)
				check(diff.length()<f+.00003,"Look at target snapped")
				check(target.distance_to(p)>=target.distance_to(head),"Incorrect look direction")
			atlas.image.set_pixel(1,row,Color(head.x,head.y,float(id),float(j)))
			atlas.image.set_pixel(width-1,row,Color(float(id),float(j),.25,.5))
			now[id]=[row,head]
			var tag:=PackedFloat32Array([row+.99998])
			check(int(tag[0])==row,"Phase rounded into next instance")
		for id in saved:
			var old:=atlas.image.get_pixel(1,saved[id][0])
			check(is_equal_approx(old.b,float(id)) and is_equal_approx(old.a,float(j-1)),"Overwrote previous person")
			check(atlas.image.get_pixel(width-1,saved[id][0])==Color(float(id),float(j-1),.25,.5),"Overwrote final pose channel")
		saved=now
	atlas.begin(199)
	atlas.begin(200)
	check(atlas.focus(1,11,Vector2.ONE,.001)==Vector2.ONE,"Reused stale head after disappearing")

func _initialize()->void:
	bank(Motion.WIDTH,Motion.ACTIVE)
	bank(4,156)
	print("Pose atlas ",checked," checks, ",failed," failed")
	quit(1 if failed>0 else 0)
