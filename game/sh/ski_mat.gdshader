shader_type spatial;
#include "seasons.gdshaderinc"
// Summer landing mat. Longitudinal coordinate in metres from the takeoff.
void fragment() {
	float width=abs(UV.x);
	float y=UV.y;
	float target=COLOR.r>.3?48.:29.;
	vec3 green=mix(vec3(.015,.178,.105),vec3(.012,.268,.195),step(.5,COLOR.r));
	float alt=step(.51,fract(y*.02838));
	vec3 base=green*(.853+.151*alt);
	if (y>target-11.2 && y<target+1.) {
		base=mix(base,vec3(.022,.172,.349),smoothstep(.751,.786,width));
	}
	if (abs(y-target)<3.1 && width>.724) base=vec3(.524,.046,.054);
	float angle=abs(fract(y*.1)-.5);
	float stripe=1.-smoothstep(.113,.225,abs(fract(y*.1+.5)-.5)*10.);
	float mark=mix(.462,.885,step(.49,fract((y+.25)*.05)));
	stripe*=1.-smoothstep(mark,mark+.021,width);
	base=mix(base,vec3(.829,.839,.746),stripe);
	base=mix(base,vec3(.15,.16,.13),smoothstep(.972,.99,width));
	vec2 mat=vec2(UV.x*3.26,y*.69);
	float joint=max(abs(fract(mat.y)-.5),abs(fract(mat.x)-.5));
	base*=1.-.24*smoothstep(.467,.5,joint);
	vec2 d=mat*vec2(24.,36.);
	float mesh=smoothstep(.29,.48,max(abs(fract(d.x)-.5),abs(fract(d.y)-.5)));
	float far=smoothstep(.15,.782,max(fwidth(d.x),fwidth(d.y)));
	ALBEDO=base*mix(1.014-.279*mesh,.878,far);
	vec3 ski=mix(vec3(.673,.712,.787),vec3(.869,.891,.921),.494+.251*cos(width*21.)+.241*sin(width*73.));
	ski=mix(ski,vec3(.392,.434,.591),stripe*.391);
	ALBEDO=mix(ALBEDO,ski,surface_state.y);
	ROUGHNESS=.57+.186*surface_state.y;
	SPECULAR=.36;
}
