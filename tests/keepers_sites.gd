extends SceneTree
## --headless --script res://tests/keepers_sites.gd -- bake
## Save just the small patches around the crews, not the full terrain maps.
## Run without "bake" to verify data after changing site or terrain assets.
const Staff = preload("res://game/residents/keepers.gd")
const Ground = preload("res://game/residents/keepers_sites.gd")
var noise:Image
var source := {}


func sample(key:String,uv:Vector2) -> Color:
	var map:Image = source[key]
	var extent := map.get_size()
	var p := uv*Vector2(extent)-Vector2(.5,.5)
	var a := Vector2i(p.floor())
	var blend := p-p.floor()
	var b := a+Vector2i.ONE
	a = Vector2i(posmod(a.x,extent.x),posmod(a.y,extent.y))
	b = Vector2i(posmod(b.x,extent.x),posmod(b.y,extent.y))
	return map.get_pixel(a.x,a.y).lerp(map.get_pixel(b.x,a.y),blend.x).lerp(
		map.get_pixel(a.x,b.y).lerp(map.get_pixel(b.x,b.y),blend.x),blend.y)


func height(q:Vector2,g:Color) -> float:
	# Same exposure field, noise and path-edge profile as snow_banks.
	# Candidate sites avoid the flowerbeds and keep clear of trunks.
	var small := sample("noise",q*.217).r-.5
	var wind := sample("noise",q*Vector2(.055,.122)+Vector2(.219,.0)).r-.5
	var patch := sample("noise",q*.043).r-.5
	var fringe := (g.a-.5)*5.3125+.333*small+.193*wind
	var street := (g.b+.0059-.5)*5.3125
	var road := smoothstep(-1.687,-.549,street)
	var soft := smoothstep(-.379,.411,fringe)
	var furrow := (fringe-.358-.419*wind)/(.416+.176*patch+.123*wind)
	var turf := .177+.069*small+.106*wind+.127*patch
	var plough := .117+.174*road+.185*patch+.113*small+.079*wind
	var compact := lerpf(.027,.009,road)+(.013+.006*road)*small+.021*wind+.009*patch-.018*g.g
	var depth := lerpf(maxf(.002,compact),maxf(.073,turf),soft)+pow(2.,-furrow*furrow)*maxf(.007,plough)
	return depth*(1.-smoothstep(.007,.041,g.r))


func paving(q:Vector2,mask:Color) -> float:
	var foot := maxf(mask.g,mask.b)
	if Rect2(-163,-65,324,152).has_point(q):
		var yard := sample("linden",(q-Vector2(-164,-66))/Vector2(326,154))
		foot = maxf(yard.g,yard.b)
	elif Rect2(317,-179,582,318).has_point(q):
		var shore := sample("shore_surface",(q-Vector2(316,-180))/Vector2(584,320))
		foot = lerpf(foot,shore.r,shore.g)
	elif Rect2(127,-239,242,202).has_point(q):
		foot = sample("park_surface",(q-Vector2(126,-240))/Vector2(244,204)).r
	elif Rect2(-51,-391,190,234).has_point(q):
		foot = sample("park_family",(q-Vector2(-52,-392))/Vector2(192,236)).r
	var strip := q-Vector2(394.1,198.1)
	var lane := absf(absf(strip.dot(Vector2(.731,.682)))-7.50)
	var along := strip.dot(Vector2(-.682,.731))
	if along>29. and along<211. and lane<4.:foot = 1.-smoothstep(1.95,2.01,lane)
	return foot*(1.-smoothstep(.1,.45,mask.r))


func _initialize() -> void:
	for key in ["exposure","city_exposure","splat1","city_splat1","linden","shore_surface","park_surface","park_family"]:
		var map := Image.new()
		var result := map.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/"+key+".bin"))
		if result!=OK:
			push_error("Missing or unreadable terrain map "+key)
			quit(1)
			return
		source[key] = map
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = .014
	n.fractal_octaves = 5
	n.seed = 4
	noise = n.get_seamless_image(512,512)
	noise.convert(Image.FORMAT_L8)
	source.noise = noise
	var bytes := PackedByteArray()
	for site:Array in Staff.SITES:
		var centre:Vector2 = site[1]
		for y in Ground.STRIDE:
			for x in Ground.STRIDE:
				var p := centre+(Vector2(x,y)-Vector2.ONE*Ground.MID)*Ground.STEP
				var core := Rect2(-1100,-1250,2600,2200).has_point(p)
				var uv := (p-Vector2(-1100,-1250))/Vector2(2600,2200) if core else (p-Vector2(-3100,-1850))/Vector2(8400,7000)
				var prefix := "" if core else "city_"
				var depth := height(p,sample(prefix+"exposure",uv))
				bytes.append(roundi(paving(p,sample(prefix+"splat1",uv))*255.))
				bytes.append(clampi(roundi(depth*400.),0,255))
	if "bake" in OS.get_cmdline_user_args() or "--bake" in OS.get_cmdline_user_args():
		var file := FileAccess.open(Ground.PATH,FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
	if bytes!=FileAccess.get_file_as_bytes(Ground.PATH):
		push_error("Regenerate "+Ground.PATH)
		quit(1)
		return
	print("Keeper site data ",bytes.size()," bytes. Paving and snow relief verified.")
	quit()

