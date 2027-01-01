extends "res://tests/motion_studio.gd"
## Isolated side-lit views and a second pass of only the contact geometry.
const SCENES:=[
	["idle",17,0,.0],["walk",1,0,.0],["walk",1,0,.21],["run",17,0,.137],
	["run",17,0,.435],["sit",3,0,1.],["sit",8,1,.53],["walk",9,2,.141],
	["bike",3,0,.2],["bike",3,0,.73],["skate",1,0,4.],["skate",1,0,108.],
	["angler",14,0,.71],["on_bus",5,0,.0],["walk",27,0,.34],["idle",6,1,.0],
	["ball",17,0,.704],["fetch",3,2,.0],["idle",17,0,.0],["idle",17,0,.0]]

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "shoes"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	var floor_mesh:=stage.get_child(3) as MeshInstance3D
	var sun:=stage.get_child(1) as DirectionalLight3D
	for child in stage.get_children():
		if child is MeshInstance3D:floor_mesh=child
		if child is DirectionalLight3D and child.shadow_enabled:sun=child
	floor_mesh.material_override.albedo_color=Color("beb1a1")
	sun.light_energy=3.12
	sun.look_at_from_position(Vector3(.915,.762,-.133),Vector3.ZERO)
	for pass_id in 2:
		if pass_id==1:
			lighting.environment.ssao_enabled=false
			sun.shadow_enabled=false
			floor_mesh.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			lens.projection=Camera3D.PROJECTION_ORTHOGONAL
			lens.size=1.84
			lens.look_at_from_position(Vector3(.0,3.,.0),Vector3.ZERO,Vector3.FORWARD)
			for j in figures.sets.size():
				var mm:=figures.sets[j]
				if j>=figures.shelters or j%5>1:
					figures.root.get_child(j).hide()
					continue
				var last:=mm.mesh.get_surface_count()-1
				var mesh:=ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mm.mesh.surface_get_arrays(last))
				mesh.surface_set_material(0,mm.mesh.surface_get_material(last))
				mesh.custom_aabb=mm.mesh.custom_aabb
				mm.mesh=mesh
		for i in SCENES.size():
			var d:Array=SCENES[i]
			var kind:int=d[1]
			if d[0]=="skate":kind=figures.motion.riders[0]
			var t:float=d[3]
			var slope:=.174 if i==7 else .0
			floor_mesh.rotation.x=-atan(slope)
			var style:={"mode":d[0]}
			figures.winter=1. if d[2]==2 else .0
			figures.cool=1. if d[2]>0 else .0
			var climate:=Vector4(.0,1.,.0,.6) if i==15 else Vector4(.0,.0,figures.winter,.0)
			RenderingServer.global_shader_parameter_set("weather_state",climate)
			match d[0]:
				"sit":style.sit=t
				"ball":style.strike=t
				"bike":style.speed=.0 if i==9 else 4.;style.lean=.16;style.distance=2.*t
				"skate":style.frame=t;style.bank=.15
				"angler":style.merge(Poses.fishing(t))
				"fetch":style.down=1.
				"on_bus":
					style.stair=1.
					style.foot_l=Vector3(.1,.197,.16)
					style.foot_r=Vector3(-.1,.0,-.153)
			var seated:bool=d[0]=="sit" and t>=.5
			figures.reset()
			figures.motion.clock=2.582
			var phase:=minf(t,.99997)
			var pace:=1. if d[0] in ["walk","run"] else .0
			var at:=Vector3.UP*(.0 if seated else .006)
			var size:=.921 if i==14 else 1.
			figures.draw(at,.0,phase,kind,6,size,pace,slope,1 if i==19 else 0,seated,713,style)
			figures.show()
			if pass_id==0:
				var aim:=Vector3(.0,.191,.0)
				var az:=.29 if i==0 else .975
				var eye:=aim+Vector3(sin(az)*1.969,.806,cos(az)*1.969)
				if i in [18,19]:
					eye=Vector3(-.86,1.422,4.612)
					aim=Vector3(.0,.784,.0)
				lens.look_at_from_position(eye,aim)
			for k in 2:await process_frame
			await RenderingServer.frame_post_draw
			if pass_id==0:print("Draws ",i," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			var picture:=root.get_texture().get_image()
			if pass_id==1:
				picture.save_png(out+"%s_mask_%02d.png"%[prefix,i])
			else:picture.save_jpg(out+"%s_%02d.jpg"%[prefix,i],.976)
	stage.queue_free()
	for k in 5:await process_frame
	figures=null
	for k in 3:await process_frame
	print("Rendered ",SCENES.size()," contact comparisons")
	quit()

