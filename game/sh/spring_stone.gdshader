shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "waterside.gdshaderinc"

uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool honed=false;
uniform bool bath=false;

void fragment(){
	vec3 p=local;
	vec3 n=normalize(up);
	float detail=1.-smoothstep(8.,30.,length(VERTEX));
	float light=smoothstep(.22,.91,n.y);
	float sky=smoothstep(-.26,.68,n.y);
	float radius=length(p.xz-vec2(-.27,3.48));
	vec2 st=UV+origin;
	if(min(UV2.x,UV2.y)<.0001)st=UV;
	vec2 horizontal=p.xz+vec2(.064,.41);
	// The courses wrap under the bridge. Keep the mineral line level
	// independently of the fall of the paving and the face tangent.
	vec2 cut=mix(st,horizontal,light);
	vec3 tinted=texture(mineral,st*(honed?.873:1.26)).rgb;
	float tone=clamp(dot(tinted,vec3(.29,.57,.14))*4.84,.224,1.926);
	vec2 profile=texture(stone_normal,st*(honed?.873:1.26)).xy-.5;
	float sweeps=damp_noise(cut*.639);
	vec4 bed=texture(aggregate,st*1.527);
	vec4 rough=texture(aggregate,st*3.13);
	float grit=.539*rough.a+.461*bed.a;
	float speck=.315*rough.b+.467*bed.b+.218*grit;
	float quartz=smoothstep(.481,.784,grit*.52+speck*.48);
	float dark=1.-smoothstep(.11,.386,bed.a*.53+speck*.47);
	vec2 bevel=mill_edge(UV,UV2,(honed?.0041:.0099)*(.78+.46*bed.a),detail);
	float rim=min(1.,length(bevel));
	float band=(1.-smoothstep(.0,.012+.007*grit,abs(p.y+.136+.06*(sweeps-.5))));
	float porous=1.-smoothstep(-.087,.059,p.y+.181*(sweeps-.5)+.046*(grit-.5));
	float ring=1.-smoothstep(3.21,3.44,radius);
	porous*=max(ring,1.-smoothstep(.32,.54,abs(p.x)));
	float falling=length((p.xz-vec2(.0,1.608))*vec2(.79,1.));
	float splash=1.-smoothstep(1.34,1.87,falling+.24*(sweeps-.5)+p.y*.58);
	if(bath) {
		// In the park the pipe feeds the centre from below the water.
		// The dark band stays on the inner lip, clear of the dry outer face.
		float r=length(p.xz);
		float level=.222+.028*(sweeps-.5)+.011*(grit-.5);
		ring=1.-smoothstep(1.918,1.972,r);
		band=1.-smoothstep(.0,.019,abs(p.y-level));
		porous=ring*(1.-smoothstep(level-.016,level+.076,p.y));
		porous=max(porous,.668*(1.-smoothstep(.051,.174,p.y)));
		splash=ring*.41;
	}
	float rain=surface_state.x*(.258+.742*sky);
	float wet=max(rain,max(porous,.916*splash));
	float frost=frost_on(n.y,bed.b)*(1.-splash);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	base*=1.+.27*(sweeps-.5)+(.249+.156*float(!honed))*(tone-1.);
	base*=1.+detail*((grit-.443)*(honed?.72:.474)+.32*quartz-.571*dark);
	base=mix(base,vec3(.136,.082,.054),.084*quartz*speck);
	base*=mix(vec3(1.),vec3(.574,.551,.592),wet);
	base*=1.+rim*.12;
	float moss=porous*smoothstep(.43,.745,sweeps*.861+grit*.243);
	base=mix(base,vec3(.065,.078,.033),moss*.52);
	base=mix(base,vec3(.429,.384,.273),ring*.34*band*(.71+.31*grit));
	float shade=1.;
	if (bath){
		float seam=1.-smoothstep(.0,.045,abs(.268-p.y));
		shade=1.-.41*seam*(1.-light);
		shade*=.63+.37*smoothstep(-.02,.16,p.y);
	}else if(honed){
		// Water collects under the cap, iron stains run down the sides.
		float collar=1.-smoothstep(.0,.129,abs(.73-p.y));
		float run=damp_noise(vec2((p.z+.139*p.x)*7.5,p.y*.274));
		float oxide=smoothstep(.52,.89,.75*run+.25*sweeps)*smoothstep(.082,.512,p.y);
		base=mix(base,vec3(.218,.091,.032),.322*oxide*collar);
		shade=1.-.327*collar*(1.-light);
		if(p.z<.4){
			float foot=abs(abs(p.z+.82)-.503);
			float bracket=max(abs(p.x)-.278,foot-.107);
			shade*=.63+.37*smoothstep(.0,.082,bracket);
			shade*=.81+.19*smoothstep(.0,.332,abs(p.x));
		}
	}else{
		float edge=abs(radius-3.49);
		float joint=exp(-19.*edge);
		base*=1.-joint*.184;
		shade*=1.-.24*joint;
		// Shadow and grit where paving meets bridge stringers.
		float deck=max(abs(p.z-2.758)-.849,abs(p.x+.27)-3.88);
		shade*=.714+.286*smoothstep(.0,.127,deck);
	}
	float roughness=(honed?.461:.782)+.14*(grit-.443)-.146*rim+.084*dark;
	vec2 slope=(profile*(honed?.376:.655)+(bed.xy-.5)*.436+(rough.xy-.5)*.234)*detail;
	slope+=bevel*.419;
	ALBEDO=mix(base*mix(1.,shade,.459),vec3(.766,.791,.812)*(.874+.31*grit),frost);
	NORMAL_MAP=vec3(.5+clamp(slope,vec2(-.446),vec2(.446)),1.);
	ROUGHNESS=mix(mix(roughness,.212+.111*grit,wet*.846),.843,frost);
	SPECULAR=.316+.198*wet;
	AO=clamp(shade-.26*dark*detail,.21,1.);
	RADIANCE=vec4(.0,.0,.0,1.-(.107+.399*wet)*AO);
}
