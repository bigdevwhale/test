shader_type canvas_item;
render_mode unshaded;

// The red safelight reflects from the surface, then lifts as the print is fixed.
uniform float time=0.;
uniform float progress : hint_range(0.,1.)=0.;
uniform float tilt=0.;
uniform float lamp : hint_range(0.,1.)=0.;

float random_dot(vec2 p){
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
float emulsion(vec2 p) {
	vec2 uv=fract(p);
	vec2 ip=floor(p);
	uv=uv*uv*(3.-2.*uv);
	return mix(mix(random_dot(ip),random_dot(ip+vec2(1.,0.)),uv.x),
		mix(random_dot(ip+vec2(0.,1.)),random_dot(ip+1.),uv.x),uv.y);
}
void fragment(){
	vec2 pos=UV-.5;
	float wet=1.-lamp;
	float rolling=sin(pos.x*8.6+time*3.2+tilt*1.67+pos.y*.91);
	float jump=cos(pos.x*13.8-pos.y*.98-time*4.4-tilt*.61);
	float rim=abs(pos.x)+.008*sin(41.*pos.y+time);
	float edge=smoothstep(.331,.5,rim);
	float pool=sin((pos.x*2.35+pos.y*.177+tilt)*3.14159);
	float wave=.62*rolling+.29*jump+.1*sin(time*4.+pos.y*16.);
	vec2 delta=vec2(tilt*.16+wave,pos.y*.125*jump)*(.0011+.0035*abs(tilt)+edge*.003)*wet;
	vec3 original=texture(TEXTURE,clamp(UV+delta,vec2(.001),vec2(.999))).rgb;
	float l=dot(original,vec3(.30,.58,.12));
	float sand=random_dot(floor(UV*vec2(1600.,1000.)))-.5;
	float fog=emulsion(UV*6.)*.53+emulsion(UV*21.)*.28+emulsion(UV*44.)*.19;
	float distance=length(pos*vec2(.96,.84));
	float threshold=(distance-.27)*.42+(fog-.5)*.51+wet*.063*pool;
	float chemical=smoothstep(.0,.69,progress-threshold-.028);
	vec3 old=vec3(1.,.876,.676)*pow(max(.0,l),1.02)+.047;
	vec3 photo=mix(old,original,.71*lamp);
	vec3 print_col=mix(vec3(.863,.745,.561)+.056*fog,photo,chemical);
	vec3 lamp_col=vec3(1.,.29,.106)*(.77+.21*(1.-pos.x));
	vec3 col=print_col*mix(lamp_col,vec3(1.,.98,.93),lamp);
	float spec=.71*pow(max(0.,.21+.72*wave),5.)+.72*edge*edge*abs(rolling)*.29;
	col+=wet*vec3(1.,.55,.29)*(spec*.46+.029+.024*jump);
	col+=sand*.052;
	col*=1.-.255*length(pos)*wet;
	COLOR*=vec4(col,1.);
}
