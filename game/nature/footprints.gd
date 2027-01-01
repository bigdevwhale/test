extends RefCounted
## Local displacement field under the walker. It moves only in whole texels,
## never resampling existing impressions. New steps are batched into one upload.
const WIDTH:=24
const PPM:=72
const PIXELS:=WIDTH*PPM
const HALF:=.5*WIDTH
const ANGLE:=.066
var centre:=Vector2(INF,INF)
var surface:=Image.create(PIXELS,PIXELS,false,Image.FORMAT_R8)
var texture:=ImageTexture.create_from_image(surface)
var active:=false
var dirty:=false
var side:=-1.
var count:=0
var uploads:=0

# Both the field width and a two-metre scroll step are whole 16-byte
# blocks. Copy packed R8 samples in groups, without any format conversion.
func _slide(shift:Vector2i)->void:
	const BLOCK:=16
	if PIXELS%BLOCK or shift.x%BLOCK:
		# Preserve exact offsets if a caller supplied an unsnapped origin.
		var plain:=Image.create(PIXELS,PIXELS,false,Image.FORMAT_R8)
		plain.blit_rect(surface,Rect2i(0,0,PIXELS,PIXELS),-shift)
		surface=plain
		return
	const WIDE:=PIXELS/BLOCK
	var src:=Image.create_from_data(WIDE,PIXELS,false,Image.FORMAT_RGBAF,surface.get_data())
	var dst:=Image.create(WIDE,PIXELS,false,Image.FORMAT_RGBAF)
	dst.blit_rect(src,Rect2i(0,0,WIDE,PIXELS),-Vector2i(shift.x/BLOCK,shift.y))
	surface=Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_R8,dst.get_data())

func update(eye:Vector2,snow:float)->void:
	var winter:=snow>.108
	if not winter:
		if active:
			centre=Vector2(INF,INF)
			surface.fill(Color.BLACK)
			dirty=true
			count=0
			flush()
		active=false
		return
	active=true
	if eye.distance_squared_to(centre)>10.24:
		var next:=eye.snapped(Vector2(2.,2.))
		if centre.is_finite() and centre.distance_to(next)<WIDTH:
			_slide(Vector2i((next-centre)*PPM))
		else:
			surface.fill(Color.BLACK)
			count=0
		centre=next
		dirty=true
		RenderingServer.global_shader_parameter_set("track_centre",centre)

func flush()->void:
	if dirty:
		texture.update(surface)
		dirty=false
		uploads+=1

func walk(_floor_name:String,_running:bool,player:Walker)->void:
	if not active or not player.seat.is_empty() or player.vel.length_squared()<.2:return
	if player.town.wheel.embarked>=0 or player.on_tower:return
	var p:=Vector2(player.position.x,player.position.z)
	var front:=Vector2.UP.rotated(-player.yaw)
	var travel:=player.vel.normalized()
	side=-side
	var facing:=front.lerp(travel,.499).normalized() if travel.dot(front)>-.1 else front
	stamp(p+travel*.123,facing,side,1.,1.)

func stamp(p:Vector2,heading:Vector2,foot:float,size:float,weight:float)->void:
	if not active or p.distance_squared_to(centre)>124.:return
	var right:=Vector2(heading.y,-heading.x)
	var axis:=(heading+right*(foot*ANGLE)).normalized()
	var across:=Vector2(axis.y,-axis.x)
	var centre_px:=(p+right*(.089*foot*size)-centre+Vector2.ONE*HALF)*PPM
	var radius:=ceili(.19*size*PPM)
	var origin:=Vector2i(centre_px.floor())
	var scale:=1./(size*PPM)
	# The heel, waist and rounded toe have different widths. The moulded
	# tread has a centre channel and mirrored diagonal bars under the forefoot.
	for j in range(origin.y-radius,origin.y+radius+1):
		for i in range(origin.x-radius,origin.x+radius+1):
			var delta:=(Vector2(i+.5,j+.5)-centre_px)*scale
			var z:=delta.dot(axis)
			if absf(z)>.165:continue
			var x:=delta.dot(across)*foot
			x+=.008*smoothstep(.047,.132,z)
			var radius_x:=.048-.012*exp(-pow((z+.028)*29.,2.))
			radius_x+=.012*smoothstep(-.008,.036,z)
			var u:=(x-.006*exp(-pow((z+.025)*31.,2.)))/radius_x
			var v:=(z-clampf(z,-.103,.081))/(.068 if z>0. else .044)
			var mask:=1.-smoothstep(.7,1.215,u*u+v*v)
			if mask<.01:continue
			var tread:=absf(fposmod(z+absf(x)*.424+.016,.034)-.017)
			var groove:=1.-smoothstep(.001,.008,tread)
			var heel:=1.-smoothstep(.003,.017,absf(z+.059))
			var joint:=1.-smoothstep(.0,.012,absf(x+.007))
			var depth:=mask*(.942-.279*groove-.314*heel-.183*joint)*weight
			if depth>surface.get_pixel(i,j).r:surface.set_pixel(i,j,Color(depth,0,0))
	dirty=true
	count+=1
