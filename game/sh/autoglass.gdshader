shader_type spatial;
render_mode cull_back,blend_mix,depth_draw_never,shadows_disabled;
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture,filter_linear_mipmap,repeat_disable;
#include "reflection.gdshaderinc"
#include "car_damage.gdshaderinc"
#include "car_cracks.gdshaderinc"
varying flat vec4 fracture;
uniform bool reflections=true;
varying vec3 local;
varying float drive;
varying float seed;

vec3 beads(vec2 uv) {
	vec2 cell=floor(uv);
	float roll=weather_seed(cell);
	float rad=.048+.203*fract(roll*193.715);
	vec2 offset=vec2(roll,fract(roll*7.793));
	vec2 q=fract(uv)-.24-.52*offset;
	float roundness=1.-smoothstep(rad*.788,rad,length(q));
	return vec3(q*(roundness/rad),roundness*smoothstep(.29,.568,roll));
}

void vertex(){
	if (abs(UV2.x)>7.8) {
		float angle=sign(UV2.x)*1.436*floor(INSTANCE_CUSTOM.a/64.)*.1;
		mat2 hinge=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
		vec2 pivot=vec2(-1.242,UV2.y);
		VERTEX.xz=pivot+hinge*(VERTEX.xz-pivot);
		NORMAL.xz=hinge*NORMAL.xz;
	}
	fracture=vec4(.0);
	if(INSTANCE_CUSTOM.r<.0) {
		int row=damage_row(INSTANCE_CUSTOM.rgb);
		ivec2 shape=textureSize(damage_table,0);
		if(row>=0 && row<shape.y && shape.x>=2) {
			if(COLOR.a>.77) {
				// The lamp covers follow the recessed metal cups, including
				// on player cars where only the body is deformed on the CPU.
				if(shape.x>=4) dent_body(VERTEX,NORMAL,row,damage_data(row,3));
			} else {
				vec4 load=damage_glass(INSTANCE_CUSTOM.rgb);
				if(any(greaterThan(load,vec4(.0)))) {
					float half_length=shape.x>=4?damage_data(row,3).x:0.;
					fracture.w=mod(floor(INSTANCE_CUSTOM.a),64.);
					fracture.xyz=glass_hit(VERTEX,NORMAL,load,damage_focus(INSTANCE_CUSTOM.rgb),half_length,COLOR.a);
				}
			}
		}
	}
	local=VERTEX;
	drive=floor(fract(INSTANCE_CUSTOM.a)*8.);
	seed=dot(vehicle_paint(INSTANCE_CUSTOM.rgb),vec3(9.7,17.3,3.8));
}
void fragment(){
	float dist=length(VERTEX);
	float code=COLOR.a;
	bool lamp=code>.77;
	float pane=lamp?.092:code<.241?.193:code<.45?.371:.246;
	float weather=surface_state.x;
	float wet=weather*weather;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float film=wet;
	float frost=surface_state.y;
	vec3 drops=vec3(.0);
	if (!lamp) {
		if(code>.45 && drive>.5){
			// The wipers leave a dry fan at the base of the windscreen.
			vec2 glass=vec2(UV.x*2.15,UV.y);
			vec2 point=glass-vec2(glass.x>1.0?1.066:.174,-.113);
			float fan=smoothstep(.025,.082,point.y)*smoothstep(-.194,-.119,point.x);
			fan*=1.-smoothstep(.94,.974,length(point*vec2(1.,.959)));
			film*=1.-.931*fan;
		}
		frost*=drive>.5?.037:1.;
		frost*=1.-smoothstep(.041,.6,UV.y);
	} else {
		frost*=.264;
	}
	if(dist<8. && (film>.017 || frost>.001)){
		vec2 st=vec2(local.x+.76*local.z,local.y+.111*local.x);
		vec3 q=beads(st*vec2(82.,71.)+seed);
		vec3 d=beads(st*vec2(37.,22.)+vec2(.0,TIME*(.238+.798*weather_state.y)+seed));
		drops=q+d*.873;
		drops*=film*(1.-smoothstep(2.7,8.,dist));
		NORMAL=normalize(NORMAL+vec3(drops.xy,0.)*.63);
		float grain=weather_seed(floor(st*vec2(97.,169.)));
		frost*=.436+.573*grain;
	}
	vec3 ray=normalize(reflect(-VIEW,NORMAL));
	vec3 world_ray=(INV_VIEW_MATRIX*vec4(ray,0.)).xyz;
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 fall=neighbourhood(wp,world_ray,dist,.057);
	if (reflections && dist<24. && ray.z<.292) {
		vec4 trace=reflected_scene(VERTEX+.053*NORMAL,ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
		fall=mix(fall,clamp(trace.rgb,vec3(.0),vec3(2.78)),trace.a*(1.-smoothstep(16.,24.,dist)));
	}
	float glaze=1.-smoothstep(.0,.022,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	float tone=lamp?1.:1.-.43*smoothstep(.842,.968,UV.y);
	ALBEDO=mix(COLOR.rgb*vec3(.032,.046,.048)*tone,vec3(.588,.665,.763),frost);
	ALPHA=clamp(pane+edge*.43+glaze*.181+frost*.583+drops.z*.093,.027,.917);
	EMISSION=fall*(.376+.343*edge)*tone;
	RADIANCE=vec4(.0,.0,.0,.947);
	SPECULAR=lamp?.166:.229;
	ROUGHNESS=(lamp?.241:.159)+frost*.234+.044*drops.z;
	METALLIC=.0;
	if(fracture.x>.0 && !lamp && dist<24.) {
		vec2 cut=glass_split(fracture.xyz,UV,local.z,fracture.w)*(1.-smoothstep(13.,24.,dist));
		ALBEDO=mix(ALBEDO,vec3(.009,.016,.024),cut.y);
		EMISSION=EMISSION*(1.-cut.y)+cut.x*vec3(.84,.927,.986)*(1.11-.909*night);
		ALPHA=mix(ALPHA,.965,.9*cut.y);
		ROUGHNESS=mix(ROUGHNESS,.327,cut.y);
	}
}
