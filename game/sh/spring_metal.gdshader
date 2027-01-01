shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "waterside.gdshaderinc"

// The profile and each cast scroll share one tile but retain separate finishes.
// The warmer vertex colours select the raised bronze, the cold ones the iron.
uniform bool barrel=false;

void fragment(){
	vec3 n=normalize(up);
	vec3 p=local;
	float detail=1.-smoothstep(8.,28.,length(VERTEX));
	float face=smoothstep(-.74,.61,n.y);
	float sky=smoothstep(-.16,.68,n.y);
	bool brass=COLOR.r>COLOR.g*1.117 && COLOR.r>.47;
	vec3 albedo=pow(COLOR.rgb,vec3(2.2));
	vec2 edge=mill_edge(UV,UV2,.0038,detail);
	float rim=min(1.,length(edge));
	float rust=.0;
	float damp=surface_state.x*(.18+.82*sky);
	float chalk=.0;
	float glaze=.0;
	float occlusion=1.;
	float catchlight=.0;
	float mark=.0;
	float patch=.5;
	float grit=.5;
	float stroke=.0;
	float fines=.0;
	vec2 slope=vec2(.0);
	if(detail>.0){
		vec2 chart=UV+vec2(.196,.671);
		// Different size bands cut across the forging. Use metric space rather
		// than circumference UVs on the barrel so there is no seam along its side.
		vec2 run=barrel?vec2(p.z+p.x*.117,p.y+p.x*.538):vec2(p.x+p.z,p.y+.13*p.z);
		vec4 pimples=texture(aggregate,chart*1.513);
		vec4 brushed=texture(aggregate,chart*vec2(.63,5.75));
		patch=damp_noise(run*1.716);
		grit=pimples.w;
		fines=pimples.z;
		stroke=damp_noise(run*vec2(4.17,.73));
		slope=(pimples.xy-.5)*(brass?.121:.193)+(brushed.xy-.5)*(brass?.056:.036);
		mark=.49*(patch-.5)+.154*(grit-.443)+.143*(stroke-.5);
		rust=smoothstep(.71,.874,patch*.47+stroke*.28+grit*.25+.198*(1.-face));
		if(barrel) {
			float recess=length(vec2(p.x,p.y-1.16));
			float throat=(1.-smoothstep(.102,.157,recess))*smoothstep(.908,1.065,p.z);
			float lip=smoothstep(1.11,1.221,p.z)*smoothstep(.967,1.096,p.y);
			// Cast highlights break at the five raised bands. Their dark
			// lips and the oxide below are visible even in the shade.
			float seat=min(min(abs(p.z+.724),abs(p.z+.569)),min(abs(p.z-.904),abs(p.z-1.106)));
			seat=min(seat,min(abs(p.z+1.53),abs(p.z+1.207)));
			float joint=exp(-seat*36.);
			occlusion*=1.-(brass?.117:.434)*joint;
			occlusion*=1.-throat*(1.-smoothstep(.976,1.232,p.z))*.88;
			float water=abs(p.x+.012*(stroke-.5))+.23*max(.0,p.y-1.12);
			float flow=lip*(1.-smoothstep(.023,.077,water))*(1.-smoothstep(1.096,1.15,p.y));
			damp=max(damp,.91*flow);
			chalk=flow*smoothstep(.523,.762,stroke*.42+patch*.37+grit*.21)*.741;
			glaze=lip*smoothstep(.105,.18,recess);
			rust*=.66+.412*joint;
			catchlight=smoothstep(1.225,1.233,p.z);
		}else{
			// A smooth top edge from years of contact, a rougher foot.
			float rail=1.-smoothstep(.012,.036,abs(p.z-2.758)-.807);
			float grip=smoothstep(1.01,1.164,p.y)*(1.-smoothstep(1.3,1.399,p.y))*rail;
			catchlight=grip*(.55*sky+.45*rim);
			float footing=1.-smoothstep(.151,.37,p.y);
			occlusion*=1.-.33*footing;
			rust*=.463+footing;
			damp=max(damp,footing*.414);
		}
	}
	float metal;
	float rough;
	float worn=clamp(.65*rim+catchlight+glaze*(.41+patch*.37),.0,1.)*detail;
	if(brass){
		// Brass-coloured leaf is burnished on the crown and warmer
		// where the undercoat shows through the sides.
		float polish=clamp(face*.31+.485+.177*(grit-.5)+.25*worn,.0,1.);
		albedo=mix(vec3(.318,.127,.037),vec3(.895,.562,.171),polish);
		albedo*=1.+mark*1.62*detail;
		albedo=mix(albedo,vec3(.057,.112,.094),rust*.52*detail);
		metal=.766+.09*polish-.419*rust;
		rough=.414-.151*polish+detail*(.12*mark+.33*rust+.08*(fines-.5));
	}else{
		albedo=mix(albedo,vec3(.04,.047,.052),.217);
		albedo*=1.+mark*detail*1.9;
		albedo=mix(albedo,vec3(.115,.131,.127),.549*worn);
		albedo=mix(albedo,vec3(.162,.057,.024),rust*.56*detail);
		metal=.378+.263*worn-.123*rust;
		rough=(barrel?.394:.412)-.162*worn+detail*(.158*mark+.227*rust+.063*(grit-.5));
	}
	float frost=frost_on(n.y,patch);
	albedo=mix(albedo,vec3(.423,.384,.287),chalk);
	albedo*=1.-.231*damp;
	ALBEDO=mix(albedo*mix(1.,occlusion,.412),vec3(.747,.788,.825)*(.913+.143*grit),frost);
	METALLIC=metal*(1.-frost)*(1.-chalk);
	ROUGHNESS=clamp(mix(mix(rough,.184,damp*.763),.838,frost),.159,.93);
	SPECULAR=.391+.094*damp;
	NORMAL_MAP=vec3(.5+clamp(slope*detail+edge*.272,vec2(-.45),vec2(.45)),1.);
	AO=clamp(occlusion-.111*rust,.085,1.);
	RADIANCE=vec4(.0,.0,.0,1.-(brass?.77:.498)*AO*(1.-frost*.78));
}
