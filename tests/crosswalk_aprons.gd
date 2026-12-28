extends SceneTree
## --headless --script res://tests/crosswalk_aprons.gd
## Read the same linear texels as street_mask(), including family park's
## inset, and compare the ploughed edge with the lazy CPU snow pages.
const Channels=preload("res://game/residents/snow_contact_channels.gd")
const Surfaces=preload("res://game/residents/walkways.gd")
const ROOT:=Vector2(-1100.,-1250.)
const LANDINGS:=[3,4,64,66,73,82,83,85,86,87,88,89]

var winter:=Channels.new()
var way:=Surfaces.new()
var paths:=Image.new()
var clear:=Image.new()
var fair:=Image.new()
var failures:=0
var count:=0
var worst:=.0
var nearest:=1.

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,what:String)->void:
	count+=1
	if ok:return
	if failures<8:push_error(what)
	failures+=1

static func sample(image:Image,p:Vector2)->Color:
	var uv:=p-Vector2(.5,.5)
	var i:=floori(uv.x)
	var j:=floori(uv.y)
	return image.get_pixel(i,j).lerp(image.get_pixel(i+1,j),uv.x-i).lerp(
		image.get_pixel(i,j+1).lerp(image.get_pixel(i+1,j+1),uv.x-i),uv.y-j)

func winter_at(q:Vector2)->void:
	var actual:=sample(clear,(q-ROOT)*2.).a
	var error:=absf(actual-winter.layout(q).a)
	worst=maxf(worst,error)
	check(error<.00034,"Mismatched snow page at %s"%q)
	check(actual<.512,"Snowbank on the path at %s"%q)

func landing(q:Vector2)->void:
	var paint:=sample(paths,q-ROOT)
	var hard:=maxf(paint.r,paint.g)
	if paint.g>.03 and paint.g<.97:
		var cover:=paint.g
		for x:float in [-.41,.41]:
			for y:float in [-.41,.41]:cover+=sample(paths,q+Vector2(x,y)-ROOT).g
		hard=maxf(paint.r,cover*.2)
	# The new approach also overlaps an existing footway mesh at crossing 4.
	check(hard>.546 or way.paved(q),"Opening in crossing pavement at %s"%q)
	winter_at(q)

func island(sites:Dictionary)->void:
	var row:Array=sites.crossings[47]
	var c:=Vector2(row[0],row[1])
	var axis:=Vector2(row[2],row[3]).normalized()
	var along:=Vector2(axis.y,-axis.x)
	for k in range(-4,5):
		for n in 43:
			var q:=c+axis*k*.225+along*(float(row[4])*.5+1.48+n*.1)
			check(way.paved(q),"Missing full connection between 45 and 47 at %s"%q)
			if n>=10 and n<=30:winter_at(q)

func kiosk()->void:
	var origin:=Vector2(22.84,-223.18)
	var track:=PackedVector2Array([Vector2(1.165,-.47),Vector2(2.121,-.47),
		Vector2(2.19,.611),Vector2(3.391,1.126),Vector2(5.697,1.119),
		Vector2(6.282,.26),Vector2(5.598,-.94),Vector2(4.213,-.906),
		Vector2(3.185,-.561),Vector2(2.121,-.47)])
	for k in range(1,track.size()):
		for i in 14:
			var spot:=track[k-1].lerp(track[k],float(i)/13.)
			for j in 8:
				var p:=spot+Vector2.from_angle(j*PI*.25)*.213
				var q:=origin+p.rotated(-1.037)
				var cover:=sample(fair,(q-Vector2(-52.,-392.))*8.).r
				nearest=minf(cover,nearest)
				check(cover>.895,"Queue on grass at %s"%q)
				winter_at(q)
				# Check the outside of a long stride, beyond the centre of support.
				var toe:=origin+(spot+Vector2.from_angle(j*PI*.25)*.291).rotated(-1.037)
				check(sample(fair,(toe-Vector2(-52.,-392.))*8.).r>.55,"Toe outside the kiosk paving")
	var tree:=Vector2(21.64,-225.41)
	check(sample(fair,(tree-Vector2(-52.,-392.))*8.).r<.01,"Paved over the tree")

func run()->void:
	way.load_sites()
	check(winter.open(),"Missing snow contact archive")
	for pair in [[paths,"splat1"],[clear,"exposure"],[fair,"park_family"]]:
		var data:=FileAccess.get_file_as_bytes("res://data/%s.bin"%pair[1])
		check(pair[0].load_png_from_buffer(data)==OK,"Missing "+pair[1])
	if failures:
		quit(1)
		return
	var sites:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json"))
	for id:int in LANDINGS:
		var row:Array=sites.crossings[id]
		var start:=Vector2(row[0],row[1])
		var axis:=Vector2(row[2],row[3]).normalized()
		for sign_:int in [-1,1]:
			# The opposite side at 89 leads out into a field.
			if id==89 and sign_==1:continue
			for i in range(-4,5):
				var center:=start+axis*(i*.2275)
				for k in range(-1,15):
					var q:=center+Vector2(-axis.y,axis.x)*sign_*(float(row[4])*.5+.08*k)
					landing(q)
	island(sites)
	kiosk()
	print("Landings ",count," checks, ",failures," failures. Min kiosk coverage %.3f, max snow mismatch %.6f"%[nearest,worst])
	quit(1 if failures>0 else 0)
