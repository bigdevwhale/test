extends RefCounted
## A 36 × 24 mm gate. Its height is a fraction of the full vertical camera field.
## Re-render the source photographs with tests/novella_plate_city.gd after moving a site.
const FILE:="res://data/story_plate.bin"
const GATE:=.792
const RANGES:=[1.,1.2,1.5,2.,2.5,3.,4.,5.,6.,8.,10.,12.,15.,20.,25.,30.,40.,50.,INF]

static func sites()->Array:
	return [
		{"at":Vector2(305.14,-120.63),"yaw":deg_to_rad(-91.),"pitch":deg_to_rad(2.),
		"name":"Берег Верхнего пруда","hint":"Встаньте у воды перед железным мостом",
		"bearing":deg_to_rad(-78.),"tilt":deg_to_rad(-3.7),"lens":32.},
		{"at":Vector2(301.11,-176.23),"yaw":deg_to_rad(11.),"pitch":deg_to_rad(-10.),
		"name":"Мозаичная поляна","hint":"Встаньте между мозаичными фигурами",
		"bearing":deg_to_rad(0.),"tilt":deg_to_rad(-2.8),"lens":38.},
		{"at":Vector2(398.32,-256.26),"yaw":deg_to_rad(-7.),"pitch":deg_to_rad(12.),
		"name":"Лестница к Белой ротонде","hint":"Поднимитесь до площадки под колоннами",
		"bearing":deg_to_rad(-17.),"tilt":deg_to_rad(20.5),"lens":39.,"focus":16}
	]

static func angle(lens_mm:float)->float:
	return rad_to_deg(2.*atan(12./(lens_mm*GATE)))

static func plate(index:int,miniature:=false)->ImageTexture:
	var file:=FileAccess.open(FILE,FileAccess.READ)
	if not file or file.get_buffer(4).get_string_from_ascii()!="PLT1":return null
	for i in index:
		var length:=file.get_32()
		file.seek(file.get_position()+length)
	var image:=Image.new()
	if image.load_jpg_from_buffer(file.get_buffer(file.get_32()))!=OK:return null
	if miniature:image.resize(192,128,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
