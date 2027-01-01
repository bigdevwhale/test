extends "res://tests/motion_studio.gd"
## Walkers during a strap or pocket adjustment. No city or save data.
## --script res://tests/wardrobe_studio.gd -- carry
const ROWS:=[
	[0,[5,7,10,16]],[0,[19,21,22,23]],
	[1,[5,7,19,23]],[2,[24,25,26,27]],
	[0,[0,1,2,3]],[0,[8,11,12,15]],[0,[13,14,17,20]]
]
const DYES:=[5,6,7,4,0,14,1,1,7,1,7,3,2,0,5,4,5,3,14,5,13,6,12,3,5,2,5,2]

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var label:=args[0] if not args.is_empty() else "carry"
	var dir:="res://build/novellas/humans/"
	DirAccess.make_dir_recursive_absolute(dir)
	setup()
	lens.fov=27.
	for child in stage.get_children():
		if child is DirectionalLight3D and child.shadow_enabled:
			child.look_at_from_position(Vector3(.883,1.15,.496),Vector3.ZERO)
			child.directional_shadow_max_distance=46.
	for i in 4:await process_frame
	var index:=0
	var all:=0
	for angle in [.16,1.167,-.92]:
		for row in ROWS:
			var layer:int=row[0]
			figures.cool=1. if layer>0 else .0
			figures.winter=1. if layer==2 else .0
			figures.reset()
			figures.motion.clock=3.4
			var height:=1.188 if layer!=2 else .981
			var focus:=Vector3(.0,height,.0)
			lens.look_at_from_position(focus+Vector3(.0,.13,3.876),focus)
			for i in 4:
				var k:int=row[1][i]
				var pos:=Vector3((i-1.5)*.81,.006,.0)
				var phase:=fposmod(.08+i*.18,1.)
				var act:={"mode":"walk","run":.0,"freedom":1.,"speed":1.26,
					"clock":3.4,"adjust":1.,"amount":.86,"smile":.216,"pitch":.031}
				figures.draw(pos,angle,phase,k,DYES[k],1.,1.,.0,0,false,3999+k,act)
				all+=1
			figures.show()
			for i in 4:await process_frame
			await RenderingServer.frame_post_draw
			var photo:=root.get_texture().get_image()
			if photo.save_jpg(dir+"%s_%02d.jpg"%[label,index],.971)!=OK:
				quit(1)
				return
			index+=1
	print("Wardrobe walking poses ",all)
	stage.queue_free()
	for i in 3:await process_frame
	figures=null
	for i in 3:await process_frame
	quit()
