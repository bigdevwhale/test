extends SceneTree
## Standalone control tests without the full city or user profile.
const UNIT:=preload("res://game/stories/beacon/instrument.gd")
const TEST:=preload("res://tests/novella_beacon.gd")
const FOLDER:="res://build/novellas/beacon/"
class FakeTown:
	var lookout:=Vector3(1293.5,48.,-631.2)
	func gy(x:float,z:float)->Vector3:return Vector3(x,4.007312,z)
class Host:
	extends Node3D
	var world:={"d":{"houses":[]}}
	var town:=FakeTown.new()
	var walker:={"cam":Camera3D.new()}
var failed:=false

func _initialize()->void:
	call_deferred("run")

func verify(v:bool,subject:String)->void:
	if v:return
	failed=true
	push_error(subject)

func run()->void:
	var g:=Host.new()
	root.add_child(g)
	var cam:Camera3D=g.walker.cam
	g.add_child(cam)
	var test:=TEST.new()
	var capture:=DisplayServer.get_name()!="headless"
	var sizes:=[Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2592,1080)]
	var marks:=[0,0,0]
	for k in 3:
		root.content_scale_size=sizes[k]
		for index in 3:
			var site:Dictionary=UNIT.sites()[index]
			cam.global_transform=Transform3D(Basis.from_euler(Vector3(site.pitch,site.yaw,.0)),Vector3(site.at.x,[2.8,17.4,39.][index],site.at.y))
			var saved:=cam.global_transform
			var fov:=cam.fov
			for turn in 2:
				var count:=[0]
				var unit:=UNIT.new()
				root.add_child(unit)
				unit.solved.connect(func():count[0]+=1)
				unit.setup(g,index)
				if turn==0:
					test.pose(unit,index)
					verify(unit.phase==unit.Phase.SEND and unit.accepted==1 and unit.button!=0,"Pose")
					verify(count[0]==0,"Cancelled attempt")
					if capture and index==0:
						for j in 6:await process_frame
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_jpg(FOLDER+"probe"+str(k)+".jpg",.96)
				else:
					verify(test.exercise(unit,index),"Exercise "+str(index))
					unit.tick(99.)
					verify(count[0]==1,"Solved exactly once")
					marks[index]+=count[0]
				unit.finish()
				unit.finish()
				verify(saved.is_equal_approx(cam.global_transform) and fov==cam.fov,"Reset camera")
				unit.queue_free()
				await process_frame
				verify(g.get_child_count()==1,"Leftover lights")
	print("Beacon ",marks," ", "FAILED" if failed else "OK")
	quit(1 if failed else 0)
