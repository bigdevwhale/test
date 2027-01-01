extends RefCounted
## A small RGB cube for the final AgX image. Built once, in display
## colours. Open sky, foliage and warm stone can have different curves
## at the same luminance. The HUD is drawn afterwards.
const WIDTH:=32
static var saved:ImageTexture3D

static func channel(x:float)->float:
	# Leave more headroom above diffuse white for glints on water.
	var shoulder:=x*x*(1.-x)
	var toe:=x*(1.-x)*(1.-x)
	return x+(.139+.277*x)*shoulder-.071*toe

static func print_colour(rgb:Vector3)->Color:
	var y:=rgb.dot(Vector3(.255,.663,.082))
	var grey:=Vector3.ONE*y
	var rgb_out:=Vector3(channel(rgb.x),channel(rgb.y),channel(rgb.z))
	var low:=smoothstep(.0,.181,y)*(1.-smoothstep(.194,.603,y))
	var bright:=smoothstep(.436,.832,y)*(1.-smoothstep(.83,1.,y))
	# Keep side light cool under trees, and add amber on the sunny side.
	# Deep night and the cores of lamps are both outside the split.
	rgb_out+=Vector3(-.007,.004,.014)*low+Vector3(.013,.005,-.008)*bright
	var green:=smoothstep(.0,.129,rgb.y-rgb.z)*smoothstep(-.032,.063,rgb.y-rgb.x)
	var leaf:=green*smoothstep(.096,.371,y)
	rgb_out+=leaf*(Vector3(-.038,-.014,.012)+.096*(rgb-grey))
	# Under open sky retain cyan in haze and the darker part of a lake.
	var blue:=smoothstep(.015,.232,rgb.z-rgb.x)*smoothstep(.0,.13,rgb.y-rgb.x)
	rgb_out+=blue*(Vector3(-.018,.006,.003)+.094*(rgb-grey))
	# A gradual roll-off for very saturated red roofs and petals.
	var red:=smoothstep(.17,.61,rgb.x-maxf(rgb.y,rgb.z))
	rgb_out+=red*Vector3(-.014,.013,.008)
	rgb_out=rgb_out.clamp(Vector3.ZERO,Vector3.ONE)
	return Color(rgb_out.x,rgb_out.y,rgb_out.z)

static func texture()->ImageTexture3D:
	if saved:return saved
	var steps:=PackedFloat32Array()
	for i in WIDTH:
		steps.append(.0 if i==0 else 1. if i==WIDTH-1 else (i+.5)/WIDTH)
	var slices:Array[Image]=[]
	for b in steps:
		var plane:=Image.create(WIDTH,WIDTH,false,Image.FORMAT_RGBAH)
		for y in WIDTH:
			for x in WIDTH:
				plane.set_pixel(x,y,print_colour(Vector3(steps[x],steps[y],b)))
		slices.append(plane)
	var cube:=ImageTexture3D.new()
	if cube.create(Image.FORMAT_RGBAH,WIDTH,WIDTH,WIDTH,false,slices)!=OK:
		push_warning("Could not initialise the daylight colour table.")
		return null
	saved=cube
	return cube
