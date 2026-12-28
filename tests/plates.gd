extends SceneTree
# Bake fictitious local licence plates into one small greyscale atlas.
# The reflective coating and country colours are part of the car shader.
class Sheet extends Control:
	const FONT:=preload("res://tex/PTSans-Bold.ttf")
	const LETTERS="АВЕКМНОРСТУХ"
	const INK=Color(.071,.064,.069)
	func text_in(s:String,area:Rect2,size:int,weight:float=1.) -> void:
		var bounds:Vector2=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
		var scale0:=Vector2(area.size.x/bounds.x,area.size.y/(.657*size))
		draw_set_transform(area.position+area.size.y*Vector2.DOWN,0.,scale0)
		draw_string(FONT,Vector2.ZERO,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,INK)
		if weight>1.:
			draw_string(FONT,Vector2(.83,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,INK)
		draw_set_transform(Vector2.ZERO)
	func _draw()->void:
		var form:=StyleBoxFlat.new()
		form.bg_color=Color(.937,.937,.922)
		form.border_color=INK
		form.set_border_width_all(4)
		form.set_corner_radius_all(8)
		for j in 64:
			var p:=Vector2((j%4)*512,floori(j/4.)*112)
			draw_rect(Rect2(p,Vector2(512,112)),Color(.109,.109,.116))
			draw_style_box(form,Rect2(p+Vector2(2,2),Vector2(508,108)))
			draw_rect(Rect2(p+Vector2(379,5),Vector2(3.5,102)),INK)
			var n:=142+posmod(j*241+773,839)
			var letters:=[(j+4)%12,(j*7+6)%12,(j*5+10)%12]
			for i in 3:
				text_in(LETTERS[letters[i]],Rect2(p+Vector2([21,263,322][i],33),Vector2(44,59)),112)
				text_in(str(n)[i],Rect2(p+Vector2(77+i*59,17),Vector2(53,76)),112)
			var region:="116" if j%3!=0 else "16"
			text_in(region,Rect2(p+Vector2(392 if j%3!=0 else 402,13),Vector2(104 if j%3!=0 else 82,53)),83)
			text_in("RUS",Rect2(p+Vector2(393,75),Vector2(52,21)),51)
			draw_rect(Rect2(p+Vector2(453,74),Vector2(38,23)),INK,false,1.3)
			for x in [14.,500.]:
				draw_circle(p+Vector2(x,55.),4.47,Color(.351,.351,.351))
				draw_circle(p+Vector2(x,55.),3.04,Color(.73,.73,.73))

func _initialize()->void:
	call_deferred("bake")

func bake()->void:
	var atlas:=SubViewport.new()
	atlas.size=Vector2i(2048,1792)
	atlas.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(atlas)
	var sheet:=Sheet.new()
	sheet.size=atlas.size
	atlas.add_child(sheet)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=atlas.get_texture().get_image()
	img.convert(Image.FORMAT_L8)
	if img.get_pixel(65,13).r<.84:
		push_error("Missing plate texture")
		quit(1)
		return
	img.save_png("res://build/plate_review.png")
	var file:=FileAccess.open("res://data/plates.bin",FileAccess.WRITE)
	file.store_buffer(img.save_png_to_buffer())
	file.close()
	print("Plates 64")
	quit()
