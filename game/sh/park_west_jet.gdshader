shader_type spatial;
render_mode cull_back, depth_draw_never;
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/spring_flow.gdshaderinc"
global uniform float night;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

varying vec3 streak;
varying vec3 tangent_flow;
varying vec2 azimuth;
varying float jet_radius;

void vertex() {
	// The axial coordinate is elapsed time, not distance. The folds therefore
	// lengthen as the stream accelerates and narrows under gravity.
	float t=clamp(.5-VERTEX.y,.0,1.)*1.012;
	float clock=spring_flight()*t-TIME;
	float late=smoothstep(.31,1.,t);
	vec2 around=NORMAL.xz;
	vec2 fall=normalize(vec2(discharge.x,2.*discharge.y*t));
	vec3 outward=vec3(around.x,fall*around.y);
	vec3 travel=vec3(.0,-fall.y,fall.x);
	float lateral=around.x*around.y;
	float roll=sin(36.8*clock+around.x*.93);
	float wave=sin(77.1*clock+2.3*around.y+.82*roll);
	float ripple=sin(156.3*clock+2.1*around.x-.37*wave);
	float rough=.49*roll+.64*wave+.34*ripple;
	float shear=.22*around.x+.38*around.y+.56*lateral;
	float flutter=t*(.095+.148*t+.079*t*t);
	float bulge=sin(55.17*clock+1.66*roll+around.x*.93);
	rough=rough*.73+bulge*.397;
	float crest=sin(201.7*clock+.818*around.y+1.93*rough);
	rough=clamp(rough+crest*(.093+.359*late),-1.42,1.53);
	float radius=spring_radius(t)*(1.+(.016+flutter)*rough+.084*t*shear);
	radius*=1.+.294*t*t;
	VERTEX=spring_axis(t,TIME)+outward*radius;
	NORMAL=normalize(outward+travel*(.076+.229*t)*(.69*roll-.48*wave+ripple+.71*late*crest));
	jet_radius=radius;
	tangent_flow=mat3(MODELVIEW_MATRIX)*travel;
	azimuth=around;
	streak=vec3(t,clock,rough);
}

void fragment() {
	float open=spring_open();
	if(open<.002) discard;
	float t=streak.x;
	float clock=streak.y;
	float rough=streak.z;
	float shear=sin(103.7*clock+2.17*azimuth.x+1.5*rough);
	float ridges=dot(azimuth,vec2(1.71,-1.394))+.57*rough+.39*shear;
	float along=sin(153.3*clock+1.37*ridges+.37*rough);
	float grooves=sin(47.7*clock+4.86*ridges+1.24*along);
	float fleck=sin(271.6*clock-2.67*ridges+1.73*grooves);
	float visible=1.-smoothstep(.0022,.0104,fwidth(clock));
	float grain=(.53*along+.39*grooves+.49*fleck+.28*shear)*visible;
	vec3 axis=normalize(tangent_flow);
	vec3 side=cross(axis,NORMAL);
	vec3 n=normalize(NORMAL+(.062+.244*t)*(grain*axis+side*(grooves+.71*rough)));
	float facing=clamp(dot(VIEW,n),.0,1.);
	float edge=1.-facing;
	vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	vec3 sky=spring_sky(reflection,night);
	// A cylindrical lens inverts a narrow strip of its surroundings.
	// Keep the width of the sampled band proportional to the projected
	// diameter at this depth, even beside the mouth of the spout.
	vec2 focal=vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
	vec3 across=n-axis*dot(n,axis);
	float lens=jet_radius/max(.075,-VERTEX.z);
	vec2 bend=(across.xy*(1.59+.42*rough)+axis.xy*grain*.36)*focal*lens;
	vec2 uv=clamp(SCREEN_UV-bend,vec2(.003),vec2(.997));
	vec3 behind=spring_limit(textureLod(screen_tex,uv,.28+.61*t).rgb,1.62);
	float flute=.5+.5*sin(ridges*2.7+.61*along+1.54*rough);
	float bright=.571+.41*flute+.271*grain;
	vec3 through=behind*vec3(.783,.921,.975)*bright;
	float air=smoothstep(.11,.87,t)*smoothstep(.009,1.064,rough+.71*grain);
	float rim=.051+.812*pow(edge,3.8);
	float ribbon=pow(max(.0,1.-abs(.57-facing+.068*rough)*6.7),2.);
	rim+=ribbon*(.17+.083*along)+.087*flute;
	vec3 sheen=mix(through,sky,clamp(rim,.0,.93));
	float sparkle=smoothstep(.614,1.21,grain+.53*rough)*(.131+.457*t);
	sheen+=vec3(.377,.491,.593)*(.081+.107*t+air*.71+sparkle)*mix(1.,.11,night);
	ALBEDO=vec3(.021,.034,.045)+vec3(.19,.231,.251)*air;
	EMISSION=sheen;
	NORMAL=n;
	SPECULAR=.0;
	ROUGHNESS=.35;
	ALPHA=open*clamp(.783+.193*edge+.092*air-.13*t*grain,.57,.99);
}

void light() {
	vec3 lamp=LIGHT_COLOR*(ATTENUATION/PI);
	DIFFUSE_LIGHT+=lamp*(.13+.44*max(.0,dot(NORMAL,LIGHT)));
	vec3 h=normalize(LIGHT+VIEW);
	float cosine=max(.0,dot(h,NORMAL));
	float spec=.104*pow(cosine,22.)+1.21*pow(cosine,135.);
	SPECULAR_LIGHT+=spring_limit(lamp*spec,2.08);
}
