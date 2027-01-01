class_name Sky3D extends Node3D
## Local sun path, skylight and atmospheric perspective.
var climate:=preload("res://game/nature/climate.gd").new()
var previous_air:=Vector4(-1.,0.,0.,0.)
var previous_months:=Vector4.ZERO
var last_snow:=-1.
var hour := 18.4
var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var moon_quality:=1
var mist: FogVolume
var vapour: ShaderMaterial
var env := Environment.new()
var mat := ShaderMaterial.new()
var night := 0.0
var elevation := 0.0
var drift := 0.0
var last := -9.0
const KEYS := [ # elevation, top, low, glow, sun colour, sun energy, ambient energy, haze colour
	[-14.0, "0b1530", "1a2744", "2a3052", "8094c8", 0.0, 1.0, "1b2742"],
	[-5.0, "1f3260", "6d7396", "c9785e", "ff9a66", 0.0, 0.62, "59638a"],
	[0.5, "35568c", "bda9a6", "ff9a58", "ffa168", 0.44, 0.92, "b3a7a9"],
	[7.0, "3f74b4", "d3cbbc", "ffb873", "ffb87c", 2.02, 0.76, "cfc4b4"],
	[18.0, "2567b0", "b3ccdf", "ffdca6", "ffd9ab", 2.94, 0.77, "c6d0d3"],
	[40.0, "135da8", "afcbe2", "fff0d2", "ffedd3", 3.45, 0.86, "bdd2e2"],
	[60.0, "11579f", "a5c9e6", "fff4e0", "fff1de", 3.6, 0.88, "b9d0e4"]]

func daylight_texture() -> Texture3D:
	var file:=FileAccess.open("res://data/daylight.bin",FileAccess.READ)
	var signature:=file.get_buffer(4).get_string_from_ascii() if file else ""
	assert(signature=="RAY1","Run tools/daylight.py")
	var w:=file.get_16()
	var h:=file.get_16()
	var layers:=file.get_16()
	var plane:=w*h*3
	var bytes:=file.get_buffer(file.get_length()-10).decompress(plane*layers,FileAccess.COMPRESSION_DEFLATE)
	assert(bytes.size()==plane*layers)
	var slices:Array[Image]=[]
	for i in layers:
		var s:=Image.create_from_data(w,h,false,Image.FORMAT_RGB8,bytes.slice(i*plane,(i+1)*plane))
		s.convert(Image.FORMAT_RGBA8)
		slices.append(s)
	var volume:=ImageTexture3D.new()
	var result:=volume.create(Image.FORMAT_RGBA8,w,h,layers,false,slices)
	assert(result==OK,"Unable to upload the atmospheric scattering table")
	return volume

# A small copy of the softened cumulus field is enough for the sun at
# street level. Reading the GPU texture back would stall every frame.
var _column:Array[Image]=[]
var _eye:=Vector3.ZERO
var _sample_eye:=Vector3.ZERO
var _sample_wind:=0.
var _thickness:=.0
var _cloud_base:=1.06
var _settling:=14
var eye:=CameraAttributesPractical.new()
const EYE_BRIGHT:=.31
var _cloud_depth:=1.2
const LATITUDE:=54.6066
const LONGITUDE:=52.4459
const OFFSET:=3.

func _volume(path:String, cache_shadow:=false) -> Texture3D:
	var file:=FileAccess.open(path,FileAccess.READ)
	var signature:=file.get_buffer(4).get_string_from_ascii() if file else ""
	assert(signature==("VAP1" if cache_shadow else "ATM1"),"Invalid cloud field: "+path)
	var n:=file.get_16()
	var depth:=file.get_16()
	var stride:=n*n*2
	var bytes:=file.get_buffer(file.get_length()-8).decompress(stride*depth,FileAccess.COMPRESSION_DEFLATE)
	assert(bytes.size()==stride*depth)
	var slices:Array[Image]=[]
	for i in depth:
		var layer:=Image.create_from_data(n,n,false,Image.FORMAT_RG8,bytes.slice(i*stride,(i+1)*stride))
		slices.append(layer)
		if cache_shadow and i%2==1:
			var soft:=layer.duplicate() as Image
			soft.shrink_x2()
			soft.shrink_x2()
			_column.append(soft)
	var volume:=ImageTexture3D.new()
	var result:=volume.create(Image.FORMAT_RG8,n,n,depth,false,slices)
	assert(result==OK,"Unable to upload sky volume")
	return volume

func _sheet(path:String, chart:=false)->Texture2D:
	var file:=FileAccess.open(path,FileAccess.READ)
	var signature:=file.get_buffer(4).get_string_from_ascii() if file else ""
	assert(signature==("SKY1" if chart else "ATM1"),"Invalid atmospheric texture: "+path)
	var n:=file.get_16()
	var depth:=file.get_16()
	var h:=depth if chart else n
	var size:=n*h*(4 if chart else 2)
	var bytes:=file.get_buffer(file.get_length()-8).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	assert(bytes.size()==size)
	var sheet:=Image.create_from_data(n,h,false,Image.FORMAT_RGBA8 if chart else Image.FORMAT_RG8,bytes)
	if not chart:sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

# The eye opens under a closed canopy or a rain cloud, within narrow limits.
# After a jump to another place it settles at once instead of fading in.
func _adapt(p:Vector3)->void:
	if (p*.001).distance_squared_to(_eye)>.000036:_settling=14
	_settling=maxi(0,_settling-1)
	eye.auto_exposure_speed=31. if _settling>0 else 1.35

func ground_mist(terrain:Dictionary)->void:
	mist=FogVolume.new()
	mist.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
	mist.size=Vector3(152.,24.,152.)
	vapour=ShaderMaterial.new()
	vapour.shader=preload("res://game/sh/low_mist.gdshader")
	vapour.set_shader_parameter("hills",terrain.height_tex)
	vapour.set_shader_parameter("woods",terrain.splat2)
	vapour.set_shader_parameter("currents",terrain.noise_tex)
	mist.material=vapour
	mist.visible=false
	add_child(mist)

func follow(p:Vector3) -> void:
	_adapt(p)
	_eye=p*.001
	mat.set_shader_parameter("observer",_eye)
	if mist:mist.position=p+Vector3.UP*2.7

# Godot's negative Z points north. The hour angle is positive west.
func _horizon(ha:float,de:float)->Vector3:
	var lat:=deg_to_rad(LATITUDE)
	var meridian:=cos(de)*cos(ha)
	return Vector3(-cos(de)*sin(ha),sin(lat)*sin(de)+cos(lat)*meridian,
			sin(lat)*meridian-cos(lat)*sin(de))

func _night_sky(ha:float,months:Vector4,dark:float,cover:float)->void:
	# Mean solar coordinates for the four representative dates in climate.
	# Interpolate on the unit circle, including the winter/spring boundary.
	var right_ascension:=Vector2.ZERO
	for i in 4:
		right_ascension+=months[i]*Vector2.from_angle([.619,1.874,3.376,5.148][i])
	var ra:=right_ascension.angle()
	var sidereal:=ha+ra
	mat.set_shader_parameter("sidereal",Vector2.from_angle(sidereal))
	mat.set_shader_parameter("latitude",Vector2.from_angle(deg_to_rad(LATITUDE)))
	# There is no calendar date in this world. Pick one evening gibbous phase
	# and follow its orbit through local hour angle instead of pinning it.
	var tilt:=deg_to_rad(23.44)
	var lon:=atan2(sin(ra),cos(ra)*cos(tilt))+2.64
	var moon_ra:=atan2(sin(lon)*cos(tilt),cos(lon))
	var moon_dir:=_horizon(sidereal-moon_ra,asin(sin(lon)*sin(tilt)))
	mat.set_shader_parameter("moon_dir",moon_dir)
	moon.look_at_from_position(moon_dir,Vector3.ZERO)
	moon.light_energy=.314*dark*(1.-.91*cover)*smoothstep(.0,.256,moon_dir.y)
	moon.visible=moon.light_energy>.003
	# A faint cool silhouette stays visible out past the last streetlight
	# on clear nights. Hand the directional atlas back to the sun at dawn.
	var shade:=smoothstep(.043,.194,moon.light_energy)
	moon.shadow_enabled=moon_quality>0 and shade>.001 and not sun.shadow_enabled
	if moon.shadow_enabled:moon.shadow_opacity=.714*shade

func _cloud_shade(dir:Vector3,amount:float,snap:bool)->float:
	var travel:=_eye.distance_to(_sample_eye)+absf(drift-_sample_wind)
	_sample_eye=_eye
	_sample_wind=drift
	if dir.y<.021 or amount<.041 or amount>.875:
		_thickness=.0
		return .0
	var n:=_column[0].get_width()
	var uv:=(Vector2(_eye.x,_eye.z)+Vector2(.94,.31)*drift)/9.6+Vector2(.457,.774)
	var ray:=Vector2(dir.x,dir.z)/dir.y
	var slope:=ray*_cloud_depth+Vector2(sin(drift*.681),cos(drift*.946))*.04512
	uv+=ray*(_cloud_base-_eye.y)/9.6
	var total:=.0
	for i in _column.size():
		var layer:=_column[i]
		var at:=(uv+slope*((i+.75)/_column.size()/9.6))*n-Vector2(.5,.5)
		var u:=floori(at.x)
		var v:=floori(at.y)
		var x:=posmod(u,n)
		var y:=posmod(v,n)
		var nx:=(x+1)%n
		var ny:=(y+1)%n
		total+=lerpf(lerpf(layer.get_pixel(x,y).g,layer.get_pixel(nx,y).g,at.x-u),
				lerpf(layer.get_pixel(x,ny).g,layer.get_pixel(nx,ny).g,at.x-u),at.y-v)
	# Average a soft solar footprint. At grazing angles distant clouds have
	# a small apparent size and the distant field becomes less reliable.
	var weight:=smoothstep(.047,.354,amount)*(1.-smoothstep(.55,.875,amount))
	var shade:=(1.-exp(-total*.3917*_cloud_depth/maxf(dir.y,.46)))*weight*smoothstep(.021,.162,dir.y)
	var blend:=1. if snap else 1.-exp(-travel*371.-absf(hour-last)*29.)
	_thickness=lerpf(_thickness,shade,blend)
	return _thickness

# AgX keeps the hue of a highlight but leaves sunlit white paint a dull grey.
func build(noise: Texture2D) -> void:
	mat.shader = load("res://game/sh/sky.gdshader"); mat.set_shader_parameter("noise_tex", noise)
	mat.set_shader_parameter("vapor",_volume("res://data/cumulus.bin",true))
	mat.set_shader_parameter("erosion",_volume("res://data/cloud_erosion.bin"))
	mat.set_shader_parameter("deck",_volume("res://data/rain_deck.bin"))
	mat.set_shader_parameter("ice_veils",_sheet("res://data/ice_filaments.bin"))
	mat.set_shader_parameter("starlight",_sheet("res://data/starlight.bin",true))
	mat.set_shader_parameter("daylight_table",daylight_texture())
	var s := Sky.new(); s.sky_material = mat; s.radiance_size = Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_REALTIME
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.021; env.tonemap_white = 6.0
	env.ssao_enabled = true; env.ssao_radius = 1.23; env.ssao_intensity = 1.85; env.ssao_light_affect = 0.185; env.ssao_power = 1.57; env.ssao_detail = .78
	env.glow_enabled=true
	env.glow_bloom=0.
	env.glow_normalized=true
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.00021; env.fog_aerial_perspective = 0.35; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.12
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.0045; env.volumetric_fog_length = 130.0; env.volumetric_fog_anisotropy = 0.72; env.volumetric_fog_ambient_inject = 0.25; env.volumetric_fog_sky_affect = 0.0; env.volumetric_fog_detail_spread = 1.6
	env.ssr_enabled = true; env.ssr_max_steps = 48; env.ssr_fade_out = 3.0; env.ssr_depth_tolerance = 1.2
	env.adjustment_color_correction=preload("res://game/nature/city_colour.gd").texture()
	env.adjustment_enabled = true; env.adjustment_saturation = 1.022; env.adjustment_contrast = 1.039
	eye.auto_exposure_enabled=true
	eye.auto_exposure_scale=EYE_BRIGHT
	eye.auto_exposure_max_sensitivity=EYE_BRIGHT*800.
	var we := WorldEnvironment.new(); we.environment = env; we.camera_attributes=eye; add_child(we)
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 210.0; sun.directional_shadow_split_1 = 0.055; sun.directional_shadow_split_2 = 0.16; sun.directional_shadow_split_3 = 0.42; sun.directional_shadow_blend_splits = true; sun.directional_shadow_fade_start = 0.85
	sun.light_angular_distance = 0.5; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.4; sun.light_volumetric_fog_energy = 1.1; add_child(sun)
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_split_1=.247
	moon.directional_shadow_blend_splits=true
	moon.directional_shadow_fade_start=.745
	moon.shadow_normal_bias=.97
	moon.shadow_bias=.046
	moon.shadow_blur=1.86
	moon.shadow_caster_mask=preload("res://game/nature/local_shadows.gd").ROAD
	moon.light_color = Color("9fb4e6"); moon.light_energy = 0.0; moon.shadow_enabled = false; moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; moon.light_volumetric_fog_energy = 0.3; add_child(moon)
	set_hour(hour, true)

func set_hour(h: float, force := false) -> void:
	hour=fposmod(h,24.)
	var air:Vector4=climate.air
	var months:Vector4=climate.months
	var snow:float=climate.ground.y
	if not force and absf(hour-last)<.00047 and absf(_sample_wind-drift)<.00088 and _eye.distance_squared_to(_sample_eye)<.000004:
		if (previous_air-air).length_squared()<.000006 and (previous_months-months).length_squared()<.000006 and absf(snow-last_snow)<.002:return
	previous_air=air
	previous_months=months
	last_snow=snow
	var ha:=deg_to_rad((hour-OFFSET-12.)*15.+LONGITUDE)
	var dir:=_horizon(ha,deg_to_rad(climate.solar_tilt))
	elevation=rad_to_deg(asin(dir.y))
	# Summer convection reaches much higher than a thin winter bank.
	_cloud_base=months.dot(Vector4(1.113,1.06,.958,.909))
	_cloud_depth=months.dot(Vector4(.917,1.2,.879,.493))
	mat.set_shader_parameter("condensation",Vector2(_cloud_base,_cloud_depth))
	# Atmospheric refraction raises the centre of the solar disc by about
	# half a degree at low elevation. Match the light and its reflections
	# to the visible disc, then extinguish them as the last limb sets.
	var lift:=.00989*(1.-smoothstep(.0,5.3,elevation))*smoothstep(-2.,-.8,elevation)
	var refracted:=(dir+Vector3.UP*lift).normalized()
	var limb:=smoothstep(-.834,-.274,elevation)
	var shade:=_cloud_shade(refracted,air.x,force)
	last=hour
	var i:=0
	while i < KEYS.size() - 2 and elevation > KEYS[i + 1][0]: i += 1
	var a: Array = KEYS[i]; var b: Array = KEYS[i + 1]; var t := clampf((elevation - a[0]) / (b[0] - a[0]), 0, 1); var c := func(k: int) -> Color: return Color(a[k]).lerp(Color(b[k]), t)
	night = 1.0 - smoothstep(-7.0, 2.5, elevation); var dark := 1.0 - smoothstep(-13.0, -4.0, elevation)
	mat.set_shader_parameter("sun", refracted); mat.set_shader_parameter("top", c.call(1)); mat.set_shader_parameter("low", c.call(2)); mat.set_shader_parameter("glow", c.call(3)); mat.set_shader_parameter("dark", dark)

	var thick:=smoothstep(.493,.981,air.x)
	var humid:=maxf(air.w,thick)
	var rain:=air.y
	var visibility:=clampf(1.-thick*.957-air.w*.326,0.,1.)*(1.-.513*shade)*limb
	var daylight:=smoothstep(-6.3,9.3,elevation)
	var luminous:=smoothstep(-13.,-2.,elevation)
	var mist_color:=Color("2a3950").lerp(Color("8795a5"),luminous).lerp(Color("b2c2d0"),daylight)
	mist_color=mist_color.lerp(Color("dbe4ec"),daylight*snow*.386)
	mist_color=mist_color.lerp(Color("646f7a"),.422*daylight*rain)
	var ld:=refracted
	ld.y=maxf(ld.y,.005)
	sun.look_at_from_position(ld.normalized(),Vector3.ZERO)
	sun.light_color=c.call(4)
	# Even through a broad veil a diffuse part of the solar disc is
	# directional. The penumbra grows as a cloud front covers the sun.
	var cloudy_sun:=daylight*thick*(1.-.91*rain)*(1.-.74*air.w)*limb
	sun.light_energy=lerpf(a[5],b[5],t)*(visibility+.122*cloudy_sun)
	sun.visible=sun.light_energy>.01
	sun.shadow_enabled=(visibility>.121 or cloudy_sun>.22) and sun.visible
	# At low sun the line of sight cuts through a longer column of
	# warm air. Let the shadow map cut rays into the mist between trees.
	var gold:=smoothstep(-2.,4.7,elevation)*(1.-smoothstep(8.,28.,elevation))*(1.-humid)
	var morning:=gold*smoothstep(.03,.34,refracted.x)
	if mist:
		var airlight:float=(.79*gold+.34*morning)*(1.-.73*snow)*(1.-.75*rain)
		mist.visible=env.volumetric_fog_enabled and airlight>.007
		if mist.visible:
			vapour.set_shader_parameter("air",Vector3(airlight,morning,.233+.684*climate.ground.w))
	sun.light_angular_distance=.785+.22*gold+4.23*thick+.84*air.w+1.2*shade
	sun.light_volumetric_fog_energy=1.19+.57*gold-.48*rain
	sun.light_color=sun.light_color.lerp(Color("ffbd7c"),.36*gold)
	sun.light_color=sun.light_color.lerp(Color("eff4ff"),thick*.671)
	_night_sky(ha,months,dark,thick)
	# Indirect light bounced by the ground also fills surfaces facing away from the sky.
	var bounce:=Color("617ca4").lerp(Color("415782"),snow).lerp(Color("acb9ce"),daylight)
	# At noon the return comes from sunlit lawns and paving, warmer than the sky.
	env.ambient_light_color=bounce.lerp(Color("a9bace").lerp(Color("c3d0de"),snow),smoothstep(8.,45.,elevation))
	env.ambient_light_color=env.ambient_light_color.lerp(mist_color,humid*.733)
	env.ambient_light_sky_contribution=lerpf(.686+.142*snow,.776+.052*humid,daylight)
	# The radiance map weights the low red band as strongly as the zenith. A
	# lawn at sunset mostly faces the cool upper sky.
	var ember:=smoothstep(-5.,-.6,elevation)*(1.-smoothstep(2.1,11.,elevation))*(1.-thick)
	env.ambient_light_sky_contribution-=.238*ember+.15*gold
	env.ambient_light_color=env.ambient_light_color.lerp(Color("a3b2cc"),.61*ember)
	env.ambient_light_energy=lerpf(a[6],b[6],t)*(1.03+.266*daylight)
	env.ambient_light_energy*=1.+.182*snow+(.138*thick-.052*rain)*daylight+.12*night*snow
	env.ambient_light_energy*=1.+.18*daylight*(1.-smoothstep(8.,32.,elevation))*(1.-thick)
	env.ambient_light_energy*=1.-.103*gold-.048*daylight*visibility+.04*night
	env.fog_light_color=Color(c.call(7)).lerp(mist_color,minf(1.,humid*1.35))
	env.fog_light_energy=lerpf(1.,.809,humid)
	env.fog_density=.00051+.000241*gold+.00039*morning+.00061*thick+.00126*rain+.00102*air.z+.0113*air.w*air.w
	env.fog_aerial_perspective=.446+.233*thick
	env.fog_sky_affect=.68*air.w
	env.volumetric_fog_albedo=env.fog_light_color.lerp(Color.WHITE,.414+.229*gold)
	env.volumetric_fog_density=lerpf(.00343,.00164,clampf(elevation/35.,0,1))+.0065*air.w+.00113*rain
	env.volumetric_fog_density+=.00135*gold+.00125*morning
	env.volumetric_fog_ambient_inject=lerpf(.218,.567,humid)
	env.volumetric_fog_anisotropy=.718+.066*daylight-.068*humid
	# A daytime reflection only lights its immediate neighbours. Bloom
	# reappears gradually with the street lamps, without clipping signs.
	env.glow_hdr_threshold=lerpf(1.026,1.88,daylight)-.375*gold
	env.glow_hdr_luminance_cap=lerpf(3.21,1.94,daylight)
	env.glow_intensity=(lerpf(.471,.0,smoothstep(.0,.93,daylight))+.119*gold)*(1.-.199*humid-.117*snow)
	# The sky draws the glare of a high sun itself. Skip the empty pyramid.
	env.glow_enabled=env.glow_intensity>.004
	# Maintain midtones on overcast days. The snow itself remains very bright.
	env.tonemap_exposure=1.11-.156*daylight*(1.-thick)+.183*thick+.069*snow*daylight+.108*ember
	# At night the lamps set the exposure: the dark sky must not lift it.
	eye.auto_exposure_min_sensitivity=EYE_BRIGHT*800./lerpf(1.83,1.,night*(1.-ember))
	if force:_settling=14
	env.adjustment_contrast=lerpf(1.071-.041*snow+.026*thick,1.011,dark)
	env.adjustment_saturation=lerpf(1.068-.059*thick,.955,night)
	RenderingServer.global_shader_parameter_set("daylight_sun",Vector4(refracted.x,refracted.y,refracted.z,visibility*daylight))
	RenderingServer.global_shader_parameter_set("night",night)

func flow(dt:float,rate:float,simulate:=true)->void:
	climate.advance(dt,rate,simulate)
	drift=climate.cloud_drift
	mat.set_shader_parameter("drift",drift)
	set_hour(hour+dt*rate)
