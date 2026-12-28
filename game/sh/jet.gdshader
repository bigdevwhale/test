shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "seasons.gdshaderinc"
global uniform float night;
uniform vec3 travel;
uniform float height;
uniform float phase;
uniform float spread;
uniform bool dynamic;
// 0: a full jet. 1: a thin stream that breaks into drops. 2: drifting spray.
// 3: the same stream, scattered to nothing before the end of its arc.
uniform int form = 0;
uniform vec3 color : source_color;
varying float strength;
void vertex(){
	vec4 id = INSTANCE_CUSTOM;
	float pulse = dynamic ? .65 + .35 * sin(phase + 2.45 * TIME) : 1.0;
	float h = height * pulse * mix(.91,1.04,id.x);
	float t = fract(TIME / sqrt(8. * height / 9.81) + id.y);
	float a = TAU*id.z;
	float r = (.11 + 1.57 * pow(t,1.6)) * id.w * spread;
	vec3 p = travel * t + vec3(cos(a)*r,4.*h*t*(1.-t),sin(a)*r);
	vec3 dir = travel + vec3(0.,4.*h*(1.-2.*t),0.);
	vec4 view = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz+p,1.);
	vec2 axis = normalize((VIEW_MATRIX * vec4(dir,0.)).xy + vec2(.0001));
	vec2 side = vec2(-axis.y,axis.x);
	float size = mix(.017,.045,id.w)*(.75+.48*sqrt(max(.001,h)));
	view.xy += VERTEX.x * side * size + VERTEX.y * axis * (size+.018 * length(dir));
	if(form==1||form==3){
		// Finer beads, dragged out less and less as the stream breaks up.
		view.xy -= (VERTEX.x*side*size+VERTEX.y*axis*(size+.018*length(dir)))*mix(.5,.72,t);
	}
	if(form==2){
		view.xy += VERTEX.xy*mix(.07,.27,id.w);
	}
	POSITION = PROJECTION_MATRIX*view;
	strength = (.35+.55*id.x)*(1.-.57*t)*(1.-smoothstep(.027,.345,season_mix.w));
	if(form==1||form==3){
		// Gaps travel with the water and widen towards the end of the arc.
		float clump=fract(sin(floor(id.y*46.)*12.9898+phase)*43758.5453);
		strength*=.62*mix(1.,smoothstep(.25,.6,clump+.25*(id.x-.5)),smoothstep(.12,.7,t));
	}
	if(form==2)strength*=.05*smoothstep(0.,.2,t);
	if(form==3)strength*=1.-smoothstep(.45,.86,t);
	if(season_mix.w>.346)POSITION=vec4(0.,0.,2.,1.);
}
void fragment(){
	vec2 d = UV*2.-1.;
	ALPHA = (1.-smoothstep(.0,1.0,dot(d,d))) * strength;
	ALBEDO = mix(vec3(1.38,1.63,1.72),color*1.93,night);
}
