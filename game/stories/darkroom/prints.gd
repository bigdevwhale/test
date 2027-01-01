extends RefCounted
## The enlarged clue and the sliding puzzle sample the very same paper.
const S=preload("res://game/ui/summer.gd")
const Diagram=preload("res://game/stories/darkroom/diagram.gd")
const Art=preload("res://game/ui/stills.gd")
const Program=preload("res://game/stories/program.gd")
const SHEET:=Vector2(540,360)
const TITLES:=["Лида и Ринат","Ася и Ильдар","Насима с сыном","Нина перед отъездом"]
const DATES:=["12  VII","29  VI","15  VIII","27  VIII"]
var images:={}
var drawing:SubViewport
var city:=Art.new()

static func read(id:String)->Texture2D:
	var path:="res://data/august_"+id+".bin"
	if not FileAccess.file_exists(path):return null
	var img:=Image.new()
	if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func photograph(i:int)->Texture2D:
	if images.has(i):return images[i]
	var id:String=Program.IDS[i]
	var pic:=read(id)
	if not pic:pic=city.still(id)
	images[i]=pic
	return pic

func prepare(owner:Control)->void:
	if drawing:return
	drawing=SubViewport.new()
	drawing.disable_3d=true
	drawing.size=Vector2i(SHEET*4.)
	drawing.render_target_update_mode=SubViewport.UPDATE_ONCE
	drawing.gui_disable_input=true
	owner.add_child(drawing)
	var sketch:=Diagram.new()
	sketch.size=SHEET*2.
	sketch.scale=Vector2(2.,2.)
	drawing.add_child(sketch)

func card(c:Control,i:int,centre:Vector2,face:float,mag:float,angle:float,outline:=Color.TRANSPARENT,active:=false)->void:
	var swing:=absf(cos(face*PI))
	var scale_:=Vector2(.031+.969*swing,1.+.045*(1.-swing))*mag
	var box:=Rect2(-SHEET*.5,SHEET)
	var tint:=Color.WHITE.darkened(.23*(1.-swing))
	c.draw_set_transform(centre+Vector2(5.,9.)*mag,angle,scale_*1.01)
	c.draw_rect(box,Color("06141496"))
	c.draw_set_transform(centre,angle,scale_)
	c.draw_rect(box,tint*S.PAPER)
	if face>.5:
		var area:=Rect2(Vector2(i%2,i/2)*SHEET*2.,SHEET*2.)
		c.draw_texture_rect_region(drawing.get_texture(),box,area,tint)
	else:
		var photo:=photograph(i)
		Art.frame(c,photo,Rect2(-257.,-167.,514.,295.),tint*Color("fff0d9"),Vector2(.5,.32))
		S.label(c,TITLES[i],Vector2(-244,161),22,S.INK,540,true)
		S.label(c,DATES[i]+"  96",Vector2(247,159),16,S.PRINT,725,false,2,1.)
	if outline.a>.0:
		c.draw_rect(box.grow(3.),outline,false,3.,true)
		if active:
			c.draw_circle(box.position+Vector2(8,9),17.,outline,true,-1,true)
			S.diamond(c,box.position+Vector2(8,9),7.,S.INK)
	c.draw_set_transform(Vector2.ZERO)
