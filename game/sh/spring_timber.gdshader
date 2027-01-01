shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "waterside.gdshaderinc"
uniform sampler2D fibres:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_map:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D varnish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool across=true;

void fragment(){
	float depth=length(VERTEX);
	vec3 n=normalize(up);
	float detail=1.-smoothstep(8.,29.,depth);
	float top=smoothstep(.31,.871,n.y);
	float sky=smoothstep(-.4,.761,n.y);
	// The planks run across the bridge, the seats run along the benches.
	// Keep the grain parallel to the longest edge on every board.
	bool along_v=UV2.y>UV2.x;
	vec2 pl=along_v?UV:UV.yx;
	vec2 span=along_v?UV2:UV2.yx;
	float seed=fract(dot(origin,vec2(4.53,7.287)));
	float face=fract(dot(origin,vec2(27.29,11.878)));
	vec2 scale=vec2(1./(.63+.281*seed),.82-.24*face);
	// Change the cut, growth direction and grain length from one board to the next.
	float direction=face<.5?-1.:1.;
	vec2 chart=pl*scale*vec2(1.,direction)+vec2(seed,face);
	vec3 q=texture(fibres,chart).rgb;
	vec2 dent=(texture(grain_map,chart).xy-.5)*2.;
	float resin=texture(varnish,chart).r;
	dent.y*=direction;
	vec2 slope=along_v?dent:dent.yx;
	float tone=clamp(dot(q,vec3(.29,.55,.16))*7.474,.22,1.96);
	vec2 surface=across?local.xz:local.zx;
	float streak=damp_noise(surface*vec2(8.18,.79)+vec2(seed,face));
	float weather=damp_noise(surface*.656);
	vec4 cut=texture(aggregate,chart*vec2(5.5,.61));
	float knot=1.-smoothstep(.184,.799,tone);
	float ray=pl.x+sin(36.*pl.y+seed*3.)*.00082+.008*(streak-.5)+.004*dent.x;
	float lines=.5+.5*sin(ray*1536.);
	lines=(lines-.5)*(1.-smoothstep(.00037,.0018,fwidth(ray)));
	float chip=smoothstep(.59,.863,.558*streak+.442*cut.a);
	float lane=1.-smoothstep(.065,.69,abs(local.z-2.758)+.17*weather-.092);
	float traffic=across?lane*top:top*.41;
	// Sun fades the footfall strip and the sound wood keeps its stain.
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	vec3 base=tint*mix(1.,tone,.665);
	base*=.937+.149*streak+.159*(cut.a-.44)+.148*lines;
	float bare=clamp(.27*weather+.31*traffic+chip*.278,0.,.84);
	base=mix(base,vec3(.338,.223,.126)*tone,bare*.703);
	base+=vec3(.03,.019,.009)*bare;
	vec2 bevel=mill_edge(UV,UV2,.0047+.00173*chip,detail);
	float rim=min(1.,length(bevel));
	float gap=min(min(span.x-pl.x,pl.x),min(span.y-pl.y,pl.y));
	float dark=1.-smoothstep(.0,.012+.004*(streak-.5),gap);
	float seam=1.-smoothstep(.0,.0021+fwidth(gap)*.57,gap);
	float spring=.0;
	float rust=.0;
	if(across){
		float hole=length(vec2(pl.x-span.x*.5,abs(local.z-2.758)-.635));
		// Old fasteners stain the surrounding grain over a few centimetres.
		float colour=smoothstep(.22,.62,weather+streak*.25+dent.x*.37);
		rust=(1.-smoothstep(.006,.026+.024*colour,hole))*colour;
		float splash=length((local.xz-vec2(.0,1.808))*vec2(.68,1.03));
		spring=(1.-smoothstep(.144,.664,splash+.157*(weather-.5)+.071*(streak-.5)))*.824;
	}
	float wet=max(spring,surface_state.x*(.32+.68*sky));
	float rough=.453+resin*.28+.164*knot-.081*traffic+.117*dark+.091*chip;
	slope*=.418+.12*knot;
	slope+=bevel*.764+(cut.xy-.5)*.167;
	float frost=frost_on(n.y,weather)*(1.-traffic*.52);
	base*=1.-.295*dark-.243*seam;
	base*=mix(vec3(1.),vec3(.52,.398,.315),rust*detail);
	base*=mix(vec3(1.),vec3(.49,.426,.365),wet);
	base*=1.+.13*rim;
	ALBEDO=mix(base,vec3(.721,.761,.813)*(.943+.165*weather),frost);
	ROUGHNESS=clamp(mix(mix(rough,.184+.127*resin,wet*.928),.818,frost),.211,.97);
	AO=clamp(1.-detail*(.327*knot+.448*dark+.291*seam+.415*rust),.19,1.);
	SPECULAR=.337+.13*wet;
	NORMAL_MAP=vec3(.5+clamp(slope*detail*.5,vec2(-.45),vec2(.45)),1.);
	RADIANCE=vec4(.0,.0,.0,1.-(.143+.468*wet)*AO);
}
