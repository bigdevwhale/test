shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The artist approaches small areas of the subject, not a row of pixels.
// Each visit lays down three strokes. The pencil wash stays visible between
// strokes and the finished colour never recedes.
uniform sampler2D study : source_color, filter_linear_mipmap, repeat_disable;
uniform float progress : hint_range(0.,48.) = 0.;
uniform vec2 bristles = vec2(0.);
uniform float pressure = 0.;
// Inverse of the cluster order in painter_pose.gd
const float sequence[16] = {1.,0.,4.,5.,2.,3.,7.,6.,10.,8.,9.,12.,11.,15.,14.,13.};

float grain(vec2 x) {
	vec3 p=fract(vec3(x.xyx)*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float strokes(vec2 q,ivec2 cell) {
	float cluster=sequence[cell.x+4*cell.y];
	float filled=progress-3.*cluster;
	if (filled<=0.) return 0.;
	vec2 local=q*4.-vec2(cell);
	float cover=0.;
	for (int k=0;k<3;k++) {
		float lane=float(k);
		float done=clamp(filled-lane,0.,1.);
		if (done>0.) {
			bool right=mod(cluster+lane,2.)<.5;
			float along=clamp((right?local.x-.074:.924-local.x)/.85,0.,done);
			float wobble=.112*sin(along*6.283185+cluster*1.572)+.062*sin(along*13.+cluster);
			float x=right?.074+along*.85:.924-along*.85;
			float y=(lane+.5+wobble)/3.;
			vec2 delta=(local-vec2(x,y))*vec2(4.79,4.38);
			float ink=1.-smoothstep(.73,1.15,dot(delta,delta));
			cover=max(cover,ink*smoothstep(0.,.042,done));
		}
	}
	return cover;
}

void fragment() {
	vec3 pigment=texture(study,UV).rgb;
	vec2 weave=UV*vec2(571.,373.);
	float fiber=grain(floor(weave))-.5;
	float hair=grain(floor(weave*vec2(.13,.74)))-.5;
	vec2 edge=vec2(sin(53.*UV.y+cos(UV.x*17.))*1.56,cos(34.*UV.x+sin(11.*UV.y)));
	vec2 q=clamp(UV+.006*edge+.003*vec2(fiber,hair),vec2(.0001),vec2(.9999));
	// Evaluate only nearby daubs. Their soft edges extend across the nominal
	// work areas. The same curved paths are used for brush placement.
	float layer=1.;
	if (progress<48.) {
		q=clamp(q+.005*vec2(hair,sin(89.*q.x-5.*q.y)+hair),vec2(.0001),vec2(.9999));
		ivec2 cell=ivec2(q*4.);
		vec2 side=fract(q*4.);
		ivec2 neighbour=clamp(cell+ivec2(sign(side-vec2(.5))),ivec2(0),ivec2(3));
		layer=strokes(q,cell);
		if (layer<1. && abs(side.x-.5)>.256) layer=max(layer,strokes(q,ivec2(neighbour.x,cell.y)));
		if (layer<1. && abs(side.y-.5)>.232) layer=max(layer,strokes(q,ivec2(cell.x,neighbour.y)));
	}
	layer=max(layer,(1.-smoothstep(.76,1.,length((UV-bristles)*vec2(40.,44.))))*pressure);
	layer=mix(layer,1.,smoothstep(47.76,48.,progress));
	// Dilute underpainting, tracing the architectural edges in graphite.
	float value=dot(pigment,vec3(.275,.624,.101));
	vec2 texel=1./vec2(textureSize(study,0));
	vec3 beside=texture(study,UV+texel*vec2(2.1,1.3)).rgb;
	float pencil=smoothstep(.04,.93,length(pigment-beside));
	vec3 paper=mix(vec3(.946,.866,.69),pigment,.168+.24*(1.-value)+.05*hair);
	vec3 print_colour=mix(paper*(1.-.39*pencil),pigment,layer);
	float detail=1.-smoothstep(.68,2.4,length(fwidth(weave)));
	ALBEDO=print_colour*(1.+detail*(.078*fiber+.037*hair));
	ROUGHNESS=.86-.064*layer;
	SPECULAR=.19;
}
