extends SceneTree
## Photo survey at walker and driver height. Use the shared city wrapper with
## --script res://tests/street_surface.gd -- city prefix=study [q0|q1|q2] [dry|wet|winter|driver]
const DIR:="res://build/novellas/asphalt/"
const Atlas=preload("res://game/atlas.gd")
const VIEWS:={"alley":"Аллея Нефтяников","square":"Площадь Ленина","jubilee":"Парк Юбилейный",
	"beach":"Городской пляж","road":"Улица Осипенко"}
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var w:Walker
var prefix:="study"
var args:=OS.get_cmdline_user_args()
var shots:=0
var checks:=0
var failed:=0
var marks:={}
var all:=true
func _initialize()->void:run.call_deferred()

func expect(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	push_error(what)

func enabled(key:String)->bool:return all or args.has(key)

# The unwanted red course of the survey scan sat at u - v on every
# 2 m repeat. Project that frequency onto the actual rendered forecourt.
func band_strength(pic:Image)->float:
	var size:=Vector2(pic.get_size())
	var focal:=size.y*.5/tan(deg_to_rad(w.cam.fov)*.5)
	var count:=0
	var sum:=.0
	var axes:=Vector2.ZERO
	var weighted:=Vector2.ZERO
	var at:=w.cam.global_transform
	for y in range(int(size.y*.265),int(size.y),5):
		for x in range(8,int(size.x)-8,5):
			var q:=(Vector2(x+.5,y+.5)-size*.5)/focal
			var ray:=at.basis*Vector3(q.x,-q.y,-1.)
			var pos:=Town.v2(at.origin-ray*1.644/ray.y)-Vector2(394.1,198.1)
			var axis:=Vector2.from_angle(PI*pos.dot(Vector2(1.413,-.049)))
			var value:=pic.get_pixel(x,y).get_luminance()
			axes+=axis
			sum+=value
			weighted+=value*axis
			count+=1
	return 510.*(weighted-axes*(sum/count)).length()/count

func paint(pic:Image)->void:
	var total:=0
	var line:=.0
	var street:=.0
	var offset:=roundi(pic.get_height()*.13)
	for y in range(roundi(pic.get_height()*.68),roundi(pic.get_height()*.77),2):
		for x in range(roundi(pic.get_width()*.25),roundi(pic.get_width()*.58),2):
			line+=pic.get_pixel(x,y).get_luminance()
			street+=pic.get_pixel(x,y+offset).get_luminance()
			total+=1
	print("Crossing contrast ",snappedf(255.*(line-street)/total,.01))
	expect((line-street)/total>.105,"Paint contrast")

func photo(id:String,count:=10)->void:
	for i in count:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var dark:=1.
	var light:=.0
	for x in range(24,pic.get_width()-20,37):
		for y in range(pic.get_height()/2,pic.get_height()-30,37):
			var k:=pic.get_pixel(x,y).get_luminance()
			dark=minf(dark,k)
			light=maxf(light,k)
	expect(light>.09 and dark<.93 and light-dark>.08,id+" blank foreground")
	if id=="jubilee_detail":
		var band:=band_strength(pic)
		print("Repeated band strength ",snappedf(band,.01))
		expect(band<2.1,"A diagonal course repeats across the stage forecourt")
	if id=="cross":paint(pic)
	expect(pic.save_jpg(DIR+prefix+"_"+id+".jpg",.982)==OK,id+" capture")
	shots+=1
	print(id,"  ",w.cam.global_position,"   light ",snappedf(light-dark,.001),"   calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func camera(p:Vector2,yaw:float,pitch:float,h:=1.644,fov:=65.)->void:
	w.put(p.x,p.y,yaw,pitch)
	w.cam.fov=fov
	w.cam.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.0)),w.position+Vector3.UP*h)

func site(key:String,id:String,pitch:=INF)->void:
	var point:Dictionary=marks[key]
	camera(point.point,point.yaw,point.pitch if is_inf(pitch) else pitch)
	await photo(id,14 if not shots else 10)

func crossing(index:int,id:String,on_road:bool,pitch:float)->void:
	var spot=g.people.crosswalks.spots[index]
	var pos:Vector2=spot.curb(-1.,-.44)
	var look:Vector2=spot.across
	if on_road:
		pos=spot.center-spot.axis*7.82+spot.across*1.71
		look=spot.axis
	camera(pos,atan2(-look.x,-look.y),pitch,1.237 if on_road else 1.644)
	await photo(id)

func walk(id:String)->void:
	var spot=g.people.crosswalks.spots[73]
	var pos:Vector2=spot.curb(-1.,-9.)
	var look:Vector2=spot.axis
	camera(pos,atan2(-look.x,-look.y),-.442)
	await photo(id)

func driving()->void:
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(17.12,true)
	w.put(292.,299.,-.46,-.095)
	w.active=true
	g.people.reset()
	g.outing.choose("car")
	expect(g.outing.mode=="car","Driving setup")
	if g.outing.mode!="car":return
	for i in 124:g.outing.movement(.03333)
	expect(g.outing.drive.seated and not g.outing.drive.entry.active,"Seated")
	w.auto=Vector2.UP
	for i in 69:g.outing.movement(.03333)
	w.auto=Vector2.ZERO
	expect(g.outing.drive.travelled>1.2,"Moving on the road")
	await photo("exterior",14)
	g.outing.key(KEY_TAB)
	for i in 14:g.outing.movement(.03333)
	expect(g.outing.drive.view_mode==1,"Cockpit")
	await photo("driver",14)
	g.sky.climate.configure(1,6,true)
	g.sky.set_hour(18.64,true)
	await photo("driver_wet",18)
	g.outing.reset()
	w.active=false

func run()->void:
	if not args.has("city") or DisplayServer.get_name()=="headless":
		print("Street views require city and a graphical renderer")
		quit()
		return
	var quality:=1
	for opt:String in args:
		if opt.begins_with("prefix="):prefix=opt.trim_prefix("prefix=").validate_filename()
		elif opt in ["q0","q1","q2"]:quality=int(opt.right(1))
		elif opt in ["dry","wet","winter","driver"]:all=false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	g=Stage.new()
	g.tour.append("test_street_materials")
	root.add_child(g)
	await g.assembled
	w=g.walker
	for point in Atlas.landmarks(g.town.d.spots):
		for key:String in VIEWS:
			if point.title==VIEWS[key]:marks[key]=point
	expect(marks.size()==VIEWS.size(),"Missing street view")
	g.hud.root.hide()
	g.hud.black.hide()
	g.pause(true)
	g.quality(quality)
	w.suspended=true
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(15.8,true)
	await process_frame
	if enabled("dry"):
		for key:String in VIEWS:await site(key,key)
		await site("alley","alley_detail",-.685)
		await site("square","square_detail",-.62)
		await site("jubilee","jubilee_detail",-.63)
		await site("beach","sand",-.416)
		await site("road","road_detail",-.673)
		camera(Vector2(-70.,693.),deg_to_rad(-43.),-.565)
		await photo("slabs")
		await crossing(73,"cross",false,-.557)
		await crossing(73,"street",true,-.18)
		await walk("walk")
		await crossing(3,"junction",true,-.416)
		camera(Vector2(593.,71.1),-.28,-.721)
		await photo("beacon")
		camera(Vector2(1018.6,1.56),deg_to_rad(-46.),-.553)
		await photo("leopard")
		camera(Vector2(251.6,49.12),deg_to_rad(-42.),-.562)
		await photo("college")
		camera(Vector2(35.1,586.4),-.782,-.572)
		await photo("avenue")
		camera(Vector2(531.72,327.08),-2.37,-.462)
		await photo("victory")
		camera(Vector2(1299.58,-624.91),.50,-.64)
		await photo("terrace")
		g.sky.set_hour(19.71,true)
		await site("jubilee","jubilee_sunset")
		await site("alley","alley_sunset")
	if enabled("wet"):
		g.sky.climate.configure(1,6,true)
		g.sky.set_hour(18.64,true)
		await site("alley","alley_wet",-.23)
		await site("square","square_wet",-.312)
		await crossing(73,"cross_wet",false,-.473)
		await crossing(3,"street_wet",true,-.258)
		g.sky.climate.configure(1,4,true)
		g.sky.set_hour(17.5,true)
		await walk("walk_rain")
		await crossing(73,"cross_rain",false,-.565)
	if enabled("winter"):
		g.sky.climate.configure(3,2,true)
		g.sky.set_hour(12.4,true)
		await site("alley","alley_snow",-.292)
		await site("square","square_snow",-.39)
		await crossing(73,"cross_snow",false,-.523)
		await crossing(3,"street_snow",true,-.19)
		await walk("walk_snow")
	if enabled("driver"):await driving()
	expect(shots>0,"No street views")
	print("Street surfaces ",shots," photos, ",checks," checks, ",failed," errors")
	g.queue_free()
	for k in 6:await process_frame
	quit(1 if failed>0 else 0)
