extends RefCounted
## The live lake behind the title. Its evening hour, the shade under the
## words, a few birds, drifting dust and a garland overhead.
const S=preload("res://game/ui/summer.gd")
const NOON:=12.+Sky3D.OFFSET-Sky3D.LONGITUDE/15.
var season:=1

static func golden_hour(tilt:float)->float:
	var angle:=acos(-tan(deg_to_rad(Sky3D.LATITUDE))*tan(deg_to_rad(tilt)))
	return NOON+angle*12./PI-.48

static func shade(rect:ColorRect,title:bool,w:float,h:float)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/ui/lakeside.gdshader")
	mat.set_shader_parameter("title",float(title))
	mat.set_shader_parameter("aspect",w/maxf(1.,h))
	rect.color=Color.WHITE
	rect.material=mat
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE

func season_print(months:Vector4)->void:
	season=months.max_axis_index()

func draw(c:Control,t:float,title:bool,_pan:=Vector2.ZERO,_density:=1.)->void:
	if title and season!=3:flock(c,t)
	motes(c,t)
	# Three uneven spans, tied somewhere above the frame.
	var w:=c.size.x
	var hooks:=[Vector2(-40.,-6.),Vector2(w*.36,-14.),Vector2(w*.71,-10.),Vector2(w+50.,-18.)]
	for i in 3:S.garland(c,hooks[i],hooks[i+1],[62.,78.,58.][i],[8,8,7][i],t+i*1.7,1.,1.)

## Dust and midges in the last sun. Slow, few and never over the words for long.
func motes(c:Control,t:float)->void:
	for i in 26:
		var seed_:=fposmod(i*.61803,1.)
		var life:=fposmod(t*(.018+.013*seed_)+i*.377,1.)
		var at:=Vector2(fposmod(seed_*1.3+i*.071,1.)*c.size.x+sin(t*.31+i*2.1)*34.,c.size.y*(1.04-life*.92))
		var a:=sin(PI*life)*(.35+.3*sin(t*1.1+i*3.))
		var r:=5.+9.*fposmod(i*.417,1.)
		S.glow(c,at,Vector2.ONE*r*2.2,Color(Color("ffc271"),maxf(.0,a)))

func flock(c:Control,t:float)->void:
	for i in 5:
		var path:=fposmod(t/39.+.23+i*.039,1.)
		var origin:=Vector2(lerpf(.398,1.15,path)*c.size.x,.0)
		var d:=.8+.31*sin(1.2+i*3.7)
		var turn:=i*.8+sin(.54*t+i*.54)
		origin.y=c.size.y*(.173+.052*sin(5.*path+turn)+.021*cos(i*2.7+t*.54))
		var wing:=sin(t*10.61+i*14.1)*.51*smoothstep(-.31,.61,sin(t*1.34+i*3.7))+.21
		var a:=smoothstep(.0,.11,path)*(1.-smoothstep(.77,1.,path))
		c.draw_set_transform(origin,.17*sin(turn+t*.81),Vector2(d,d))
		var path_:=PackedVector2Array([Vector2(-14,4),Vector2(-4,1),Vector2(-10,-5-wing*5),Vector2(-19,-8-wing*13),Vector2(-8,-8-wing*6),Vector2(2,-2),Vector2(8,-5-wing*4),Vector2(18,-7-wing*8),Vector2(8,-2-wing*4),Vector2(4,0),Vector2(10,1),Vector2(2,2),Vector2(-6,2),Vector2(-10,6),Vector2(-9,3)])
		c.draw_colored_polygon(path_,Color("392d29",a*.79))
		path_.append(path_[0])
		c.draw_polyline(path_,Color("392d29",a*.71),1.,true)
		c.draw_set_transform(Vector2.ZERO)
