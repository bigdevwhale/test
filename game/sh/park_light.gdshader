shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, skip_vertex_transform;
#include "seasons.gdshaderinc"
global uniform float night;
varying float density;
varying float distant;
varying float soft;

void vertex(){
	vec3 p=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	float d=length(p);
	soft=clamp(.15+.45*weather_state.y+.87*weather_state.w+.39*weather_state.z,.0,1.);
	// Humidity broadens the glow. Its centre disappears when the camera
	// is too high to see the down-facing diffuser.
	float incidence=(MODEL_MATRIX[3].y-CAMERA_POSITION_WORLD.y)/max(1.,d);
	density=night*smoothstep(-.046,.036,incidence)*smoothstep(1.7,3.8,d)*(1.-smoothstep(62.,106.,d));
	distant=smoothstep(12.,73.,d);
	VERTEX=p+vec3(VERTEX.xy*(.395+.291*distant+.498*soft),.026);
}

void fragment(){
	vec2 p=(UV-.5)*2.;
	float q=dot(p,p);
	float r=sqrt(q);
	float core=2.85*exp(-q*344.)+.344*exp(-q*35.);
	float flare=(.113+soft*.317)/(1.+q*14.);
	vec3 tint=pow(clamp(COLOR.rgb,vec3(.01),vec3(1.)),vec3(1.49));
	ALBEDO=tint*(core*(1.-distant*.751)+flare);
	ALPHA=density*(1.-smoothstep(.41,.961,r));
}
