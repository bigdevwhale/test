shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Panicle of a flowering lilac on crossed planes. COLOR is the tone of the bush.
#include "res://game/sh/seasons.gdshaderinc"

varying vec3 tone;
varying float seed;

void vertex() {
	// In flower from late spring to the end of summer weather of the game.
	float bloom=1.-smoothstep(.05,.45,season_mix.z+season_mix.w);
	VERTEX*=bloom;
	if(bloom<.02)VERTEX=vec3(0.,-19.,0.);
	seed=fract(float(INSTANCE_ID)*.618);
	tone=pow(COLOR.rgb,vec3(2.2));
	float at=MODEL_MATRIX[3].x*.53+MODEL_MATRIX[3].z*.23;
	VERTEX.x+=.012*(1.-UV.y)*sin(at+seed*6.28+TIME*1.7);
}

void fragment() {
	// Rounded florets in staggered rows, the outline narrows to the tip.
	vec2 p=vec2(UV.x-.5,1.-UV.y);
	float wide=.5*sqrt(max(0.,1.-p.y))*smoothstep(-.1,.16,p.y);
	vec2 grid=vec2(p.x*7.,p.y*10.);
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 cell=floor(grid);
	float chance=weather_seed(cell+floor(seed*97.));
	float dot_=length(fract(grid)-.5+.22*(chance-.5));
	float far=smoothstep(.10,.32,fwidth(grid.y)*.62);
	float inside=wide-abs(p.x)+.07*(chance-.5);
	if(inside<0.||(dot_>.56&&far<.5))discard;
	vec3 c=tone*(.74+.34*chance)*mix(1.08-.55*dot_*dot_,.95,far);
	c*=.72+.28*smoothstep(0.,.5,p.y);
	NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,.45));
	ALBEDO=c;
	BACKLIGHT=c*.25;
	ROUGHNESS=.85;
	SPECULAR=.12;
}
