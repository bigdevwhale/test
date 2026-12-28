extends RefCounted
## Season and weather are independent controls. Rain and snow accumulate and
## recede more slowly than cloud, including when a forecast front has passed.
const SEASONS:=["Весна","Лето","Осень","Зима","Весь год"]
const WEATHER:=["Меняется","Ясно","Переменная облачность","Пасмурно","Дождь","Ливень","После дождя","Туман","Снегопад"]
# cloud amount, rain flux, snow flux, visibility reduction
const AIR:=[
	Vector4(.394,0,0,.0),Vector4(.033,0,0,0),Vector4(.394,0,0,0),
	Vector4(.881,0,0,.066),Vector4(.914,.67,0,.089),Vector4(1.,1.,0,.218),
	Vector4(.445,0,0,.061),Vector4(.61,0,0,.971),Vector4(.914,0,1.,.303)]
const WIND:=[.27,.166,.327,.411,.592,.918,.252,.073,.441]
const WEATHER_SEQUENCE:=[2,1,2,3,4,5,6,2,1,7,3,2,1,2,3,4,6,1]
const WINTER_SEQUENCE:=[2,1,3,8,7,1,2,8,3,2,1,3,8,3,7,3,8,2]
const FRONT_HOURS:=1.834
const SEASON_HOURS:=24.
var year:=1.0
var forecast:=0.
var season:=1
var weather:=0
var sky_code:=2
var months:=Vector4(0,1,0,0)
var air:=Vector4(.394,0,0,0)
var ground:=Vector4(.0,.0,.0,.327)
var revision:=0
var running:=false
var manual:=0.
var next_send:=-1.
var now:=.0
var cloud_drift:=.0
var solar_tilt:=22.5

func month_at(value:float)->Vector4:
	var stage:=int(floor(value))%4
	var index:=(stage+1)%4
	# Late spring through early summer, then the gold and snow phases.
	var d:=smoothstep(.704,1.,fposmod(value,1.))
	var result:=Vector4.ZERO
	result[stage]=1.-d
	result[index]=d
	return result

func description()->String:
	var i:=months.max_axis_index()
	return SEASONS[i]+"   ·   "+WEATHER[sky_code]

func configure(s:int,w:int,instant:=false)->void:
	var next_season:=clampi(s,0,4)
	var next_weather:=clampi(w,0,AIR.size()-1)
	if next_season==season and next_weather==weather and not instant and running:return
	if next_season!=4:year=next_season
	elif season!=4 and running:year=float(months.max_axis_index())
	season=next_season
	weather=next_weather
	running=true
	manual=0. if instant else 3.65
	advance(.0,.0,false,instant)

func restore(opt:Dictionary)->void:
	year=fposmod(float(opt.get("year",1.)),4.)
	forecast=fposmod(float(opt.get("forecast",0.)),FRONT_HOURS*WEATHER_SEQUENCE.size())
	configure(int(opt.get("season",1)),int(opt.get("weather",0)),true)

func store(opt:Dictionary)->void:
	opt.year=year
	opt.forecast=forecast

func advance(dt:float,speed:float,simulate:bool,instant:=false)->void:
	now+=dt
	# Time only advances in the game. A stationary sun can still see a front.
	if simulate:
		if season==4:year=fposmod(year+dt*maxf(speed,1./135.)/SEASON_HOURS,4.)
		if weather==0:
			forecast=fposmod(forecast+dt*maxf(speed,1./94.),FRONT_HOURS*WEATHER_SEQUENCE.size())
	var selection:=month_at(year)
	var cold:=selection.w>.51
	var front:=floori(forecast/FRONT_HOURS)%WEATHER_SEQUENCE.size()
	sky_code=(WINTER_SEQUENCE[front] if cold else WEATHER_SEQUENCE[front]) if weather==0 else weather
	var target:Vector4=AIR[sky_code]
	var preview:=manual>0. or weather!=0
	var time_factor:=1. if instant else 1.-exp(-dt*(2.348 if preview else .135+speed*2.7))
	var month_factor:=1. if instant else 1.-exp(-dt*(1.72 if manual>0. else .831))
	if (target-air).length_squared()<.000001:air=target
	else:air=air.lerp(target,time_factor)
	if (selection-months).length_squared()<.000001:months=selection
	else:months=months.lerp(selection,month_factor)
	var winter:=months.w
	var snow:=maxf(winter,air.z*(.244+.155*months.x+.343*months.z))
	var wet:=maxf(air.y*1.35,.956 if sky_code==6 else .0)
	# Seasonal ground colour and cold air don't coat the city in liquid water.
	# Slush is local to trampled snow, set by the surface shader.
	wet=maxf(wet,.043*air.w+.052*air.z*(1.-winter))
	var course:=Vector4(minf(1.,wet),snow,smoothstep(.35,.884,winter),WIND[sky_code])
	var film:=1. if instant else 1.-exp(-dt*(1.67 if manual>0. else .17+speed*1.61))
	var drying:=1. if instant else 1.-exp(-dt*(1.53 if manual>0. else .032+speed*.684))
	var water_film:=lerpf(ground.x,course.x,film if course.x>=ground.x else drying)
	ground=ground.lerp(course,film)
	ground.x=water_film
	if (course-ground).length_squared()<.000001:ground=course
	# The sun stays lower in autumn and winter. At this latitude the length
	# of the day changes considerably, even with a fixed local clock.
	solar_tilt=months.dot(Vector4(14.1,22.5,-5.75,-21.5))
	manual=maxf(.0,manual-dt)
	cloud_drift+=dt*(.00254+.01025*ground.w+speed*.091)
	if instant or now>=next_send:
		next_send=now+.032
		publish()

func publish()->void:
	revision+=1
	RenderingServer.global_shader_parameter_set("season_mix",months)
	RenderingServer.global_shader_parameter_set("weather_state",air)
	RenderingServer.global_shader_parameter_set("surface_state",ground)
	RenderingServer.global_shader_parameter_set("rainbow_strength",maxf(0.,1.-absf(ground.x-.91)*2.8)*(1.-air.y)*clampf(1.43-air.x*1.59,0.,1.))
