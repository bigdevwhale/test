shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "ground.gdshaderinc"
#include "rain.gdshaderinc"
uniform sampler2D noise_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform bool reflections = true;
global uniform vec4 daylight_sun;
uniform vec4 wakes[24];
uniform int wake_count=0;
uniform vec4 line_splash=vec4(0.);
uniform vec3 ice_cast=vec3(0.);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "reflection.gdshaderinc"

void fragment() {
	vec2 p = wp.xz;
	vec2 wind = vec2(0.009, 0.005) * TIME;
	vec2 a = texture(noise_n, p * vec2(0.052, 0.098) + wind).xy * 2.0 - 1.0;
	vec2 b = texture(noise_n, p * vec2(0.18, 0.36) - wind * vec2(1.5, -1.2)).xy * 2.0 - 1.0;
	vec2 c = texture(noise_n, p * vec2(0.73, 1.38) + wind * 3.2).xy * 2.0 - 1.0;
	float dist = length(VERTEX);
	vec2 wave = (a * 0.042 + b * 0.052 + c * 0.022) / (1.0 + dist * 0.016);
	bool wooded = p.x>143. && p.x<325. && p.y> -165. && p.y< -91.;
	bool stream = wooded && p.x>251. && p.x<281.;
	float silt=wooded ? 1.-smoothstep(245.,334.,p.x) : 0.;
	wave*=(1.-.32*silt)*(.827+1.177*surface_state.w);
	vec4 hit=rain_impacts(p,dist,TIME);
	wave+=hit.xy*.894;
	if(stream){
		vec2 flow=vec2(dot(p,vec2(.904,-.428)),dot(p,vec2(.428,.904)));
		wave+=vec2(.218,0.)+vec2(.086,.043)*sin(flow.x*8.46-TIME*6.37+3.46*a.x+flow.y*1.249);
	}
	float pool = length(p-vec2(-59.1,680.5));
	if(pool<9.0) {
		float phase = pool*15.-TIME*6.;
		wave = wave*1.52+normalize(p-vec2(-59.101,680.5))*.021*sin(phase+b.y*6.);
	}
	float foam = 0.0;
	if (p.x > 520. && p.x < 890. && p.y > -66. && p.y < 120. && dist < 147.) {
		vec2 delta = p-vec2(597.9,2.7);
		if (p.x > 698.) delta = p - (p.x < 828. ? vec2(797.3,23.2) : vec2(859.9,9.9));
		float r = max(.01,length(delta));
		float disturbance = (1.-smoothstep(4.,14.,r))*(1.-smoothstep(92.,147.,dist));
		float phase = r*7.9 - TIME*5.87 + b.x;
		wave += disturbance*(delta/r * sin(phase)*.045 + c*.121);
		foam = disturbance * smoothstep(.14,.66,c.y*.55+b.x*.54+.16)*.493;
	}
	// Circular fronts from a cast, a bite or a gentle release.
	if(line_splash.w>.001 && line_splash.z<2.1 && dist<24.){
		vec2 delta=p-line_splash.xy;
		float r=max(.003,length(delta));
		float t=line_splash.z;
		float envelope=smoothstep(.0,.075,t)*(1.-smoothstep(.26,2.1,t));
		float x=r-t*.715;
		float arc=exp(-19.*abs(x))+.49*exp(-16.*abs(x+.16))+.18*exp(-14.*abs(x+.27));
		float pull=envelope*line_splash.w*arc;
		wave+=delta/r*(.173*pull*sin(x*35.1));
		foam+=.116*pull*max(.0,cos(x*36.));
	}
	// Short bow waves and a decaying V-shaped train in the same normal
	// field as the reflections. The last two values give direction and size.
	float occlusion=0.;
	if(wake_count>0 && dist<48.) {
		for(int j=0;j<wake_count;j++){
			vec4 mark=wakes[j];
			vec2 delta=p-mark.xy;
			float rr=dot(delta,delta);
			if(rr>64.){ continue; }
			float size=max(.1,length(mark.zw));
			vec2 forward=mark.zw/size;
			vec2 across=vec2(-forward.y,forward.x);
			vec2 q=vec2(dot(delta,across),-dot(delta,forward))/size;
			float rho=length(q*vec2(1.,.61));
			occlusion+=.72*(1.-smoothstep(.046,.239,rho));
			float weight=1.-smoothstep(27.,46.,dist);
			float bow=length(vec2(q.x,q.y+.128));
			float far=smoothstep(-.192,.434,q.y);
			float r=abs(q.x)-.284*q.y;
			float front=(r-.126)*47.+.963*b.y+sin(11.4*q.y+TIME*4.8)*.557;
			float train=(1.-smoothstep(.756,3.8,q.y))*far;
			float envelope=exp(-abs(r-.094)*6.41)*train*weight;
			wave+=sin(front)*envelope*(sign(q.x)*across*.058+forward*.019);
			wave+=sin(bow*52.-TIME*3.4)*weight*(1.-smoothstep(.19,.686,bow))*delta/max(.04,sqrt(rr))*.019;
			foam+=.034*envelope*max(.0,cos(front));
		}
	}
	// The moored boat intercepts skylight and leaves two narrow trains
	// of capillary waves against its collars. Use its actual local axes.
	vec2 float_delta=p-vec2(704.1,113.1);
	if(dot(float_delta,float_delta)<18. && abs(wp.y+21.36)<.29){
		vec2 local=vec2(dot(float_delta,vec2(.7732,.6342)),dot(float_delta,vec2(-.6342,.7732)));
		vec2 q=vec2(local.x,local.y-clamp(local.y,-1.03,1.598));
		float hull=length(q*vec2(1.,.939))-.981;
		occlusion+=.41*(1.-smoothstep(-.226,.191,hull));
		float bank=exp(-6.48*abs(hull-.021));
		float pulse=sin(hull*63.-TIME*3.48+4.57*local.y+.572*a.x);
		wave+=float_delta/max(.16,length(float_delta))*.019*bank*pulse;
	}
	// Hard water reflects a diffuse sky. A meandering strip stays open at
	// the duck pond, with cracked grey ice grading into snow at the edge.
	float ice=.0;
	float snow=.0;
	vec3 frost=vec3(.0);
	if(surface_state.z>.001){
		float field=texture(noise_tex,p*.058).r;
		float grain=texture(noise_tex,p*.583).r;
		float ice_edge=1.;
		if(p.x>747. && p.x<968. && p.y>683. && p.y<921.){
			vec2 local=p-vec2(806.,851.);
			vec2 xy=vec2(dot(local,vec2(.673,-.74)),dot(local,vec2(.74,.673)));
			float edge=length(xy/vec2(21.4,8.4));
			ice_edge=smoothstep(.934,1.091,edge+(field-.464)*.173+(grain-.504)*.146);
		}
		if(stream || (p.x>924. && p.x<1151. && p.y<61. && p.y> -151.))ice_edge*=.192;
		ice=smoothstep(.031,.847,surface_state.z+.236*(field-.5))*ice_edge;
		if(ice_cast.z>.5) {
			float h=length(p-ice_cast.xy)+grain*.021;
			ice*=smoothstep(.272,.294,h);
			foam+=.103*(1.-smoothstep(.0,.052,abs(h-.301)));
		}
		float fresh=texture(noise_tex,p*.197+vec2(.643,.491)).r;
		float rime=.491*field+.439*fresh+.07*grain;
		snow=smoothstep(.344,.522,rime+(surface_state.y-.891)*.49);
		if(ice_edge<1.)snow*=smoothstep(.102,.997,ice_edge);
		vec3 sheet=mix(vec3(.062,.111,.149),vec3(.313,.402,.449),rime);
		if(dist<58.){
			vec2 q=p*.655+vec2(.128,.233)*field+grain*.0176;
			vec2 block=floor(q);
			vec2 qlocal=fract(q);
			float first=8.;
			float second=8.;
			for(int i=-1;i<=1;i++){
				for(int j=-1;j<=1;j++){
					vec2 floor_=vec2(float(i),float(j));
					vec2 corner=floor_+vec2(weather_seed(block+floor_),weather_seed(block+floor_+.613));
					vec2 line=qlocal-corner;
					float d=dot(line,line);
					second=min(second,max(d,first));
					first=min(first,d);
				}
			}
			float crack=1.-smoothstep(.002,.021,abs(first-second));
			crack*=smoothstep(.251,.67,grain)*(1.-smoothstep(27.,58.,dist));
			sheet+=vec3(.18,.187,.178)*crack;
		}
		frost=mix(sheet,vec3(.716,.774,.818)*(.81+.253*grain+.119*fresh),snow);
		wave=mix(wave,a*.0043,ice);
		foam*=1.-ice;
	}
	vec3 world_n = normalize(vec3(wave.x, 1.0, wave.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	float depth = max(0.0, scene_depth(SCREEN_UV, INV_PROJECTION_MATRIX) + VERTEX.z);
	// Project the refracted displacement into camera space. The width
	// in pixels depends on depth under this patch and its viewing distance.
	vec3 world_view=(INV_VIEW_MATRIX*vec4(VIEW,.0)).xyz;
	float path_length=depth/max(.42,VIEW.z);
	float column=path_length*max(.016,world_view.y);
	vec2 projection=vec2(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
	vec2 bend=(VIEW_MATRIX*vec4(world_n-vec3(.0,1.,.0),.0)).xy;
	vec2 offset=-bend*projection*(.242*min(1.38,path_length)/max(.29,-VERTEX.z));
	vec2 sample_uv=clamp(SCREEN_UV+offset,vec2(.002),vec2(.998));
	if(scene_depth(sample_uv,INV_PROJECTION_MATRIX)<-VERTEX.z) sample_uv=SCREEN_UV;
	vec3 bottom=textureLod(screen_tex,sample_uv,.36).rgb;
	vec3 transmission = exp(-vec3(1.5, 0.84, 0.98) * depth);
	transmission *= exp(-silt*vec3(1.3,1.9,3.8)*depth);
	vec3 moss = mix(vec3(.029,.054,.026),vec3(.046,.044,.019),silt);
	vec3 bed = mix(vec3(.011,.049,.046),moss,wooded ? 1.-smoothstep(304.,325.,p.x) : 0.);
	// The first pond is dark olive under its trees (panoramas of May 2025),
	// while the lower lake below the dam is blue-green on the same day.
	float olive = p.x>280. && p.x<576. && p.y>-170. && p.y<3. && abs(wp.y+17.41)<.3 ? 1. : 0.;
	transmission = mix(transmission,exp(-vec3(1.12,1.06,1.75)*depth),olive);
	bed = mix(bed,vec3(.031,.031,.0065),olive);
	// The ballet fountain is a shallow brown basin.
	float ballet = 1.-smoothstep(9.3,10.,distance(p,vec2(-59.1,680.5)));
	transmission = mix(transmission,exp(-vec3(1.2,1.8,3.4)*depth),ballet);
	bed = mix(bed,vec3(.088,.062,.027),ballet);
	ALBEDO = bed * (1.0 - transmission);
	EMISSION = bottom * transmission * mix(vec3(.74,.88,.8),vec3(.85,.772,.649),max(max(silt,ballet),.8*olive));
	if(stream){ foam+=smoothstep(.248,.801,c.x*.63+b.x*.612)*.212; }
	float sun_up=daylight_sun.w*smoothstep(.04,.373,daylight_sun.y)*(1.-ice);
	if (dist<32. && column<1.46 && sun_up>.016) {
		// Moving caustics focus on the lake bed. They stay registered
		// to the sand as the camera moves and fade in deeper water.
		vec2 shoal=p-world_view.xz*path_length+wave*.254*column;
		shoal+=daylight_sun.xz*column*.51;
		vec2 lens=texture(noise_n,shoal*vec2(.207,.304)+wind*.87+.089*a+.031*b).xy-.5;
		vec2 prism=texture(noise_n,shoal.yx*vec2(.34,.221)-wind*1.12-.06*b+.046*a).xy-.5;
		float beam=abs(length(lens+prism*.448)-.161);
		float network=1.-smoothstep(.0,.043,beam);
		float focus=1.-smoothstep(.0,.027,abs(length(prism-lens*.511)-.172));
		float light=sun_up*smoothstep(.02,.176,column)*(1.-smoothstep(.31,1.46,column));
		light*=(1.-smoothstep(8.,31.,dist))*(1.-.88*silt)*(1.-.51*olive);
		EMISSION*=1.+vec3(.924,1.,.825)*light*(.486*network+.294*focus-.077);
	}
	if (wp.y < -21.2 && wp.y > -21.5 && p.x > 657. && p.x < 826. && p.y > 82. && dist < 58.) {
		vec2 q = p+wave*.48;
		// Shallow tongues of retreating foam along the sandy swimming area.
		float swash=.042+.017*sin(q.x*1.415-TIME*1.98)+a.x*.047;
		float bubbles=texture(noise_tex,q*.677+vec2(.0,TIME*.016)).r;
		float edge=abs(column-swash+.033*c.y);
		float lace=(1.-smoothstep(.005,.046,edge))*smoothstep(.352,.662,bubbles+b.x*.276);
		foam+=(.082+.144*sun_up)*lace*(1.-ice)*(1.-smoothstep(41.,58.,dist));
	}
	EMISSION*=1.-min(.396,.442*hit.w);
	EMISSION += vec3(.82,.92,.89)*foam*(1.-night*.96)+caught_light(hit,.745);
	ALBEDO*=1.-min(.864,occlusion);
	EMISSION*=1.-min(.864,occlusion);
	ROUGHNESS = 0.068 + 0.032 * smoothstep(20.0, 200.0, dist);
	SPECULAR = 0.38;
	if(ice>.0){
		ALBEDO=mix(ALBEDO,frost,ice);
		EMISSION*=1.-ice;
		ROUGHNESS=mix(ROUGHNESS,.183+snow*.628,ice);
		SPECULAR=mix(SPECULAR,.443-.177*snow,ice);
	}
	if (reflections && ice<.814) {
		vec3 reflected = reflect(-VIEW, NORMAL);
		RADIANCE = reflected_scene(VERTEX, reflected, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	}
}
