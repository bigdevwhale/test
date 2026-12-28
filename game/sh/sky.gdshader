shader_type sky;
render_mode use_half_res_pass;
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir;
uniform vec2 latitude;
uniform vec2 sidereal;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 glow : source_color;
uniform float dark;
uniform float drift;
uniform sampler2D noise_tex : filter_linear_mipmap,repeat_enable;
uniform sampler2D starlight : filter_nearest,repeat_disable;
uniform sampler2D ice_veils : filter_linear_mipmap,repeat_enable;
uniform sampler3D daylight_table : filter_linear,repeat_disable;
uniform sampler3D vapor : filter_linear,repeat_enable;
uniform sampler3D erosion : filter_linear,repeat_enable;
uniform sampler3D deck : filter_linear,repeat_enable;
uniform vec3 observer;
uniform vec2 condensation;
uniform int samples=26;

global uniform vec4 weather_state;
global uniform vec4 season_mix;
global uniform vec4 surface_state;
global uniform float rainbow_strength;

// Distances are in kilometres, the texture Z axis is vertical. The surface
// of constant altitude falls below the tangent plane at a distance.
float shell(float y,float height) {
	return 2.*height/(y+sqrt(y*y+height*.00031392));
}

float hg(float g,float mu) {
	float k=1.+g*g-2.*g*mu;
	return (1.-g*g)*inversesqrt(k)/k;
}

float gaussian(float x) {
	return exp(-x*x);
}

// Atmosphere seen by an elevated droplet. The horizon is depressed by about
// one degree from a low cloud and by nearly three from the top of a cirrus.
vec3 direct_tint(float alt) {
	vec3 c=mix(vec3(1.,.183,.044),vec3(1.,.526,.167),smoothstep(.003,.128,alt));
	c=mix(c,vec3(1.,.864,.684),smoothstep(.096,.382,alt));
	return mix(c,vec3(1.,.974,.948),smoothstep(.224,.713,alt));
}

vec3 horizon_light(vec3 ray) {
	float mu=dot(ray,sun);
	float noon=smoothstep(-.025,.327,sun.y);
	float day=smoothstep(-.19,.084,sun.y);
	float twilight=smoothstep(-.174,-.029,sun.y)*(1.-noon);
	vec3 sunward=glow*vec3(.973,1.31,1.582);
	vec3 sky=mix(vec3(.045,.054,.096),low,day);
	sky=mix(sky,vec3(.541,.791,1.063),noon);
	return mix(sky,sunward,twilight*smoothstep(-.48,.994,mu));
}

// A short cone along the light direction. Its footprint broadens with
// distance. Clamped height prevents the sky volume wrapping vertically.
float optical(vec3 uv) {
	return textureLod(vapor,vec3(uv.xy,clamp(uv.z,.012,.988)),.0).g;
}

vec4 cumulus(vec3 ray) {
	float y=max(.001,ray.y);
	float base_dist=shell(y,max(.08,condensation.x-observer.y));
	float path=shell(y,max(.21,condensation.x+condensation.y-observer.y))-base_dist;
	vec2 wind=vec2(drift*.94,drift*.31);
	vec2 start=(observer.xz+ray.xz*base_dist+wind)/9.6+vec2(.457,.774);
	vec3 advance=vec3(path*ray.xz/9.6,1.);
	advance.xy+=.0047*vec2(sin(drift*.681),cos(drift*.946));
	vec3 to_light=vec3(sun.xz/9.6,sun.y/condensation.y);
	float noon=smoothstep(-.044,.304,sun.y);
	float day=smoothstep(-.159,.038,sun.y);
	float sunset=smoothstep(-.129,-.021,sun.y)*(1.-smoothstep(.016,.194,sun.y));
	float mu=clamp(dot(ray,sun),-1.,1.);
	float solar_alt=sun.y+base_dist*dot(ray.xz,sun.xz)/6371.;
	float sunlit=smoothstep(-.078,.017,solar_alt);
	float lamp=dark*smoothstep(-.034,.215,moon_dir.y);
	vec3 beam=mix(vec3(.026,.039,.081)*lamp,direct_tint(solar_alt+.018)*1.087,sunlit);
	vec3 fill=mix(vec3(.018,.021,.036),vec3(.076,.124,.218),day);
	fill=mix(fill,vec3(.161,.225,.327),noon);
	fill+=vec3(.039,.015,.017)*sunset;
	// Street lamps warm the underside of the low clouds over the centre.
	fill+=vec3(.0117,.0076,.0041)*dark*exp(-length(observer.xz)*.287);
	fill*=1.+.317*surface_state.y-.418*sunset;
	float moon=clamp(dot(ray,moon_dir),-1.,1.);
	float solar=smoothstep(-.156,-.087,sun.y);
	mu=mix(moon,mu,solar);
	to_light=mix(vec3(moon_dir.xz/9.6,moon_dir.y/condensation.y),to_light,solar);
	// Broad multiple scattering and a much narrower forward lobe at the
	// silver lining. Keep the skyward contribution even inside the cloud.
	float angle=.901*hg(.575,mu)+.099*hg(-.368,mu);
	float lining=.131*hg(.839,mu);
	float faraway=1.-smoothstep(.097,.365,y);
	float footprint=1.-smoothstep(.30,.751,y);
	vec3 radiance=vec3(0.);
	float trans=1.;
	float budget=float(samples)*(.953+.51*(1.-smoothstep(.089,.409,y)));
	if(AT_CUBEMAP_PASS)budget=10.;
	int count=int(ceil(budget));
	float step_t=1./budget;
	// Use a small angular offset on the integration lattice.
	// This breaks up horizontal layers without crawling over the screen.
	float start_t=.5;
	if(!AT_CUBEMAP_PASS)start_t+=.947*(textureLod(erosion,ray*18.77,.0).r-.5);
	for(int i=0;i<count;i++) {
		float a=min(1.,step_t*(start_t+float(i)));
		float z=.032+.935*(.48*a+.52*a*a);
		float thickness=.935*step_t*min(path,5.98)*(.48+1.04*a);
		vec3 coord=vec3(start,0.)+advance*z;
		vec2 layer=textureLod(vapor,coord,.0).rg;
		if(layer.r+layer.g<.004)continue;
		if(footprint>.0 && !AT_CUBEMAP_PASS) {
			vec3 delta=advance*step_t*(.159+.341*a);
			vec2 near_sample=textureLod(vapor,coord-delta,.0).rg;
			vec2 far_sample=textureLod(vapor,coord+delta,.0).rg;
			float center=(far_sample.r-near_sample.r)/(.05+layer.r+far_sample.r+near_sample.r);
			coord+=delta*(center*footprint);
			layer=mix(layer,.5*(near_sample+far_sample),footprint*.685);
		}
		float rho=mix(layer.r,layer.g,faraway*.397);
		float edge=1.-layer.g;
		float detail=.0;
		if(!AT_CUBEMAP_PASS) {
			vec3 uvw=coord*vec3(11.44,11.44,condensation.y*1.192)+drift*vec3(.081,-.039,.044);
			vec2 rough=textureLod(erosion,uvw,.0).rg-.5;
			detail=rough.r*.517+rough.g*.267;
			if(y>.224 && samples>14) {
				vec3 fine=uvw.yzx*3.47+vec3(.21,.03,.514)+drift*.095;
				detail+=(textureLod(erosion,fine,.0).r-.5)*.331*smoothstep(.224,.45,y);
			}
			rho+=detail*smoothstep(.004,.25,layer.r+layer.g)*(.41+.59*edge)*(1.-faraway*.8);
			rho=clamp(1.17*rho-.034,.0,1.);
			if(rho<.002)continue;
		}
		float alpha=1.-exp(-rho*thickness*13.23);
		float tau;
		if(AT_CUBEMAP_PASS) {
			tau=optical(coord+to_light*.109)*3.1+optical(coord+to_light*.43)*4.723;
		} else {
			tau=optical(coord+to_light*.052)*1.491+
				optical(coord+to_light*.138)*1.517+
				optical(coord+to_light*.307)*2.471+
				optical(coord+to_light*.633)*3.11;
		}
		tau=max(.0,tau+detail*.663*(1.-faraway*.71)+rho*.171);
		float altitude=solar_alt+.0182+z*.0086;
		float insolation=mix(.066+.934*smoothstep(-.009,.053,altitude),1.,noon);
		insolation=mix(insolation,1.,lamp);
		float light=exp(-tau*1.127)*(.831+.453*angle+lining*(.273+.729*edge));
		light+=exp(-.367*tau)*(.423+.068*angle)+exp(-.124*tau)*.119;
		vec3 bounce=fill*(.533+.689*z+.35*edge);
		bounce=mix(bounce,bounce*vec3(.78,.872,1.08),noon*layer.g*.44);
		vec3 lit=beam*insolation*light*(.857+.514*z+.199*edge);
		lit*=1.-.382*sunset;
		// Red grazing rays still catch the high ridges as the base enters
		// the Earth's shadow. Scattering by the air continues after this.
		lit+=sunset*vec3(.274,.093,.027)*z*edge*(1.+mu*mu)*exp(-tau*.31);
		radiance+=trans*alpha*(bounce+lit);
		trans*=1.-alpha;
		if(trans<.011)break;
	}
	float cover=1.-trans;
	vec3 haze=horizon_light(ray);
	radiance=mix(radiance,haze*cover,1.-exp(-base_dist*.043));
	// An eye adapted to street lamps hardly sees clouds by moonlight.
	radiance*=1.-.53*dark;
	return vec4(radiance,cover)*smoothstep(.002,.059,y);
}


// Ragged low fragments and the darker base of an advancing rain front.
// This replaces the fair-weather pass under a closed sky.
vec4 rain_clouds(vec3 ray) {
	float y=max(.001,ray.y);
	float d=shell(y,max(.05,.49-observer.y));
	float path=shell(y,max(.16,1.27-observer.y))-d;
	vec2 wind=drift*vec2(1.09,.256);
	vec2 start=(observer.xz+ray.xz*d+wind)/5.6+vec2(.121,.494);
	vec3 advance=vec3(path*ray.xz/5.6+vec2(.028,.012),1.);
	float rain=weather_state.y;
	float snow=weather_state.z;
	float day=smoothstep(-.171,.091,sun.y);
	float sunset=smoothstep(-.126,-.019,sun.y)*(1.-smoothstep(.043,.327,sun.y));
	float mu=clamp(dot(ray,sun),-1.,1.);
	float glare=hg(.679,mu);
	float high_light=.572+1.174*smoothstep(-.768,1.,mu);
	vec3 source=mix(vec3(.737,.823,.971),vec3(.438,.524,.647),rain);
	source=mix(source,vec3(.774,.803,.843),snow);
	vec3 deep=mix(vec3(.083,.128,.202),vec3(.027,.047,.085),rain);
	deep=mix(deep,vec3(.204,.238,.317),snow);
	source=mix(vec3(.043,.053,.085),source,day);
	deep=mix(vec3(.029,.026,.037),deep,day);
	source*=.253+high_light*.579+glare*.073*(1.-rain*.738);
	source+=glow*vec3(.371,.182,.164)*sunset*max(.0,mu);
	// At overcast noon this scattered light is the sun filtered by upper
	// cloud, rather than a hard disc in front of it.
	vec3 soft_light=source*(1.274+.351*hg(.857,mu)*(1.-rain*.879)*day);
	deep+=glow*.038*sunset;
	vec3 to_light=vec3(sun.xz/5.6,max(.276,sun.y)/.78);
	to_light.xy*=.642;
	float trans=1.;
	vec3 radiance=vec3(.0);
	float budget=float(samples)*(.711+.537*(1.-smoothstep(.082,.42,y)));
	if(AT_CUBEMAP_PASS)budget=8.;
	int count=int(ceil(budget));
	float step_t=1./budget;
	for(int i=0;i<count;i++) {
		float z=min(.964,(.5+float(i))*step_t);
		vec3 coord=vec3(start,.0)+advance*z;
		vec2 layer=textureLod(deck,coord,.0).rg;
		if(layer.r+layer.g<.008)continue;
		float detail=.0;
		if(!AT_CUBEMAP_PASS) {
			vec3 uvw=coord*vec3(8.49,8.49,1.174)+vec3(drift*.095,-drift*.014,.0);
			vec2 rough=textureLod(erosion,uvw,.0).rg-.5;
			detail=rough.r*.759+rough.g*.562;
			if(samples>14)detail+=(textureLod(erosion,uvw.zxy*2.941+drift*.067,.0).r-.5)*.417;
		}
		float rho=clamp(mix(layer.r,layer.g,.218)+detail*smoothstep(.008,.33,layer.r+layer.g),.0,1.);
		float alpha=1.-exp(-rho*min(3.41,path)*step_t*(10.61+rain*6.8));
		vec3 p1=coord+to_light*.124;
		vec3 p2=coord+to_light*.343;
		float tau=layer.g*.716+textureLod(deck,vec3(p1.xy,min(.979,p1.z)),.0).g*1.038;
		tau+=textureLod(deck,vec3(p2.xy,min(.979,p2.z)),.0).g*1.47;
		tau=max(.0,tau+detail*.874);
		float light=exp(-tau*1.013)*(.931+.794*z);
		light*=.64+.613*smoothstep(.04,.539,z);
		vec3 bounce=deep*(.473+z*.847+.691*(1.-layer.g));
		radiance+=trans*alpha*(bounce+soft_light*light);
		trans*=1.-alpha;
		if(trans<.011)break;
	}
	radiance+=trans*source;
	vec3 haze=mix(vec3(.065,.067,.095),mix(vec3(.629,.704,.843),vec3(.239,.306,.385),rain),day);
	haze=mix(haze,vec3(.84,.855,.89),snow*day);
	float air=exp(-d*(.071+.149*rain+.194*snow));
	// Rain streaming out of cells several kilometres downrange. Advection
	// uses the very same pressure field as the underside of this bank.
	if(rain>.0 && y<.397 && !AT_CUBEMAP_PASS) {
		vec2 toward=ray.xz/max(.001,length(ray.xz));
		vec2 drifted=(observer.xz+wind+vec2(.427,.124)*y)/5.6+vec2(.121,.494);
		float near_band=textureLod(deck,vec3(drifted+toward*.517,.389),.0).g;
		float far_band=textureLod(deck,vec3(drifted+toward*.949,.418),.0).g;
		float curtain=.258*near_band+.116*far_band;
		curtain*=rain*(1.-smoothstep(.068,.397,y))*smoothstep(.0,.036,y);
		haze*=1.-curtain;
		radiance*=1.-curtain;
	}
	return vec4(mix(haze,radiance,air*smoothstep(.0,.046,y)),1.);
}

// The bend of a fibre must stay smooth where the noise is magnified. Linear
// texels show up as kinks along the whole streak.
float curl(vec2 uv,float lod) {
	float n=512.*exp2(-lod);
	vec2 p=uv*n+.5;
	vec2 f=fract(p);
	p=floor(p)+f*f*f*(f*(f*6.-15.)+10.);
	return textureLod(noise_tex,(p-.5)/n,lod).r-.5;
}

// Thin, high ice crystals. The summer-only blue-white ripple train over
// the northern horizon catches sunlight long after the lower layers fade.
vec4 cirrus(vec3 ray) {
	float y=max(.001,ray.y);
	float d=shell(y,7.28-observer.y);
	vec2 at=observer.xz+ray.xz*d+drift*vec2(1.655,.085);
	float lod=clamp(log2(d*.047)*.71,.0,4.);
	// Ice falls out of small generating cells and is drawn into long fibres
	// by the wind. Only the broad curl bends them: sharing the fine noise
	// between the bend and the fibres would marble the whole layer.
	vec2 run=vec2(dot(at,vec2(.914,.406)),dot(at,vec2(-.406,.914)));
	run.y+=curl(run*vec2(.0029,.0047)+vec2(.31,.17),4.)*10.7;
	run.y+=curl(run*vec2(.0127,.0171)+vec2(.70,.41),4.)*.43;
	float field=textureLod(noise_tex,at*vec2(.0031,.0038)+vec2(.13,.62),3.).r*.55;
	field+=textureLod(noise_tex,run*vec2(.0119,.0193)+vec2(.52,.09),1.+lod*.5).r*.45;
	float fibre=textureLod(noise_tex,run*vec2(.0043,.043)+vec2(.11,.35),lod*.5).r*.44;
	fibre+=textureLod(noise_tex,run*vec2(.0113,.117)+vec2(.83,.05),lod).r*.34;
	fibre+=textureLod(noise_tex,run*vec2(.029,.271)+vec2(.27,.60),lod+.7).r*.22;
	float veil_body=smoothstep(.451,.781,field+.022*weather_state.x);
	float depth=veil_body*(.21+.79*smoothstep(.31,.83,fibre));
	float coverage=1.-exp(-depth*(.283+.049*weather_state.x+.09*season_mix.w));
	coverage*=smoothstep(.021,.233,y);
	float alt=sun.y+.0478+d*dot(ray.xz,sun.xz)/6371.;
	float sunlit=smoothstep(-.059,.028,alt);
	vec3 ice=mix(vec3(.016,.022,.042),direct_tint(alt)*1.098+top*.243,sunlit);
	ice+=vec3(.35,.114,.092)*smoothstep(-.061,-.004,alt)*(1.-smoothstep(-.004,.084,alt));
	ice+=.184*sunlit*hg(.618,clamp(dot(ray,sun),-1.,1.))*glow;
	ice=mix(horizon_light(ray),ice,exp(-d*.021));
	vec4 veil=vec4(ice,1.)*coverage;
	// Hexagonal ice prisms. A little red on the inner edge of the
	// 22-degree halo, brightened at the height of the low winter sun.
	if(season_mix.w>.002 && sun.y>-.041 && dot(ray,sun)>.805) {
		float cold=season_mix.w*smoothstep(-.041,.033,sun.y);
		float bearing=length(ray-sun);
		float crystals=cold*(depth*1.32+.143)*smoothstep(.0,.138,y);
		vec3 band=(bearing-vec3(.3776,.3841,.3903))/.017;
		vec3 halo=.317*exp(-band*band)+vec3(.056*gaussian((bearing-.421)/.059));
		float dog=gaussian((ray.y-sun.y)*46.);
		halo*=.737+6.186*dog*(1.-smoothstep(.15,.359,sun.y));
		float vertical=ray.x*sun.z-ray.z*sun.x;
		float pillar=gaussian(vertical*99.)*gaussian((ray.y-sun.y)*7.94);
		halo+=glow*1.173*pillar*(1.-smoothstep(.03,.134,sun.y));
		veil.rgb+=halo*crystals;
	}
	float twilight=smoothstep(-.291,-.21,sun.y)*(1.-smoothstep(-.139,-.086,sun.y));
	float north=twilight*smoothstep(.33,.86,-ray.z)*(season_mix.y+.29*season_mix.x);
	if(north>.003) {
		float distance_=shell(y,82.);
		vec2 sky=(ray.xz*distance_+observer.xz+drift*vec2(4.,.22))/437.;
		float detail=textureLod(ice_veils,sky,.0).g*.734+textureLod(ice_veils,sky*1.876,.0).g*.266;
		float brightness=smoothstep(-.036,.016,sun.y+.16+distance_*dot(ray.xz,sun.xz)/6371.);
		brightness*=smoothstep(.012,.153,y)*(1.-smoothstep(.246,.817,y));
		veil.rgb+=vec3(.0087,.0181,.0273)*detail*north*brightness;
	}
	return veil;
}


// Includes the isotropic higher orders and ground return. The nonuniform
// parameterisation is the exact inverse of tools/daylight.py.
vec3 airlight(vec3 ray,float azimuth) {
	float h=clamp(ray.y,0.,1.);
	float k=clamp(sun.y,-.344,1.);
	vec3 coord=vec3(acos(azimuth)*.318309886,sqrt(h),.37+.63*sign(k)*sqrt(abs(k)));
	vec3 pixels=vec3(textureSize(daylight_table,0));
	vec3 stored=textureLod(daylight_table,(coord*(pixels-1.)+.5)/pixels,0.).rgb;
	return (exp2(stored*13.)-1.)*(1./8192.);
}

vec3 primary_bow(vec3 ray){
	// Refraction puts the red rim on the outside of the primary bow.
	float arc=dot(ray,-sun);
	float light=smoothstep(.019,.143,sun.y)*(1.-smoothstep(.51,.68,sun.y));
	if(arc<.711 || arc>.80 || rainbow_strength<.007 || light<.005)return vec3(0.);
	vec3 d=(arc-vec3(.7436,.7546,.7652))/.00958;
	vec3 rgb=exp(-d*d)*vec3(.304,.227,.216);
	return rgb*light*rainbow_strength*smoothstep(.0,.057,ray.y);
}

// Convert local east/up/south into equatorial Cartesian coordinates. Each
// stereographic chart stores offsets to real sources, not prefiltered dots.
vec3 stars(vec3 d,float px) {
	vec2 plane=vec2(dot(d.yz,latitude),d.x);
	vec2 eq=mat2(sidereal,vec2(-sidereal.y,sidereal.x))*plane;
	float axis=dot(d.yz,vec2(latitude.y,-latitude.x));
	float norm=1.+abs(axis);
	vec2 cell=eq*(372./norm)+vec2(axis<.0?1152.:384.,384.);
	vec4 star=textureLod(starlight,(floor(cell)+.5)/vec2(1536.,768.),.0)*255.;
	if(star.b>254.5)return vec3(.0);
	float mag=star.b/32.-1.5;
	float bv=star.a/96.-.41;
	vec2 delta=((star.rg-128.)/31.+.5-fract(cell))*(norm/372.);
	float r2=dot(delta,delta);
	float sigma=.000839+.000538*(1.-smoothstep(.0,3.8,mag));
	float width=sigma*sigma+px*px*.236;
	float pulse=exp(-r2/width)*(sigma*sigma/width);
	pulse+=.061*exp(-r2/.0000132)*(1.-smoothstep(1.,3.84,mag));
	vec3 tint=mix(vec3(.525,.688,1.174),vec3(1.,.959,.838),smoothstep(-.276,.643,bv));
	tint=mix(tint,vec3(1.196,.599,.298),smoothstep(.646,1.57,bv));
	return tint*pulse*min(13.71,7.63*exp(-.544*mag));
}

vec3 night_sky(vec3 d,float px) {
	float h=max(.0,d.y);
	float md=length(d-moon_dir);
	float disc=.00643;
	float occult=1.-smoothstep(disc-px*.518,disc+px*.518,md);
	float rise=smoothstep(-.014,.054,moon_dir.y);
	vec3 star=stars(d,px)*smoothstep(.019,.298,h)*(1.-occult);
	float city=exp(-length(observer.xz)*.287);
	vec2 across=normalize(vec3(observer.x,.017,observer.z)).xz;
	float downtown=max(.0,-dot(across,d.xz));
	float glow_air=.43*city+.39*downtown+.18;
	vec3 c=vec3(.032,.023,.009)*glow_air*exp(-h*7.26);
	c+=star*(1.-.47*city)*dark;
	if(rise>.0 && md<.611) {
		vec3 moonlight=mix(vec3(1.,.556,.303),vec3(.788,.876,1.),smoothstep(.0,.349,moon_dir.y));
		float halo=exp(-md*13.4)*.078+exp(-md*52.)*.253;
		if(occult>.0) {
			vec3 lateral=(d-moon_dir)/disc;
			float face=sqrt(max(.0,1.-dot(lateral,lateral)));
			vec3 normal=normalize(lateral-moon_dir*face);
			float rough=textureLod(noise_tex,normal.xz*.147,.0).r;
			float phase=smoothstep(-.057,.096,dot(normal,sun));
			float limb=.758+.242*face;
			halo+=(.029+phase*(2.61+rough*2.15))*limb*occult;
		}
		c+=moonlight*halo*rise;
	}
	return c;
}

vec3 atmosphere(vec3 d,float px) {
	float h=max(d.y,.0);
	float mu=clamp(dot(d,sun),.0,1.);
	float azimuth=dot(normalize(vec3(d.x,.000001,d.z)),normalize(vec3(sun.x,.000001,sun.z)));
	azimuth=clamp(azimuth,-1.,1.);
	float solar=smoothstep(-.198,.004,sun.y);
	float day=smoothstep(-.052,.194,sun.y);
	float noon=smoothstep(.036,.621,sun.y);
	float dusk=smoothstep(-.168,-.024,sun.y)*(1.-smoothstep(.035,.234,sun.y));
	float sunward=smoothstep(-.65,.967,azimuth);
	// A mild blue-hour fill stands in for visual adaptation when direct
	// sunlight has left the upper atmosphere.
	vec3 zenith=mix(vec3(.0051,.011,.029),vec3(.012,.053,.141),solar);
	vec3 skyline=mix(vec3(.029,.044,.091),vec3(.107,.193,.321),solar);
	vec3 c=mix(zenith,skyline,exp(-h*5.318));
	c*=1.-day*.824;
	if(sun.y>-.22) {
		vec3 radiance=airlight(d,azimuth);
		float intensity=mix(28.7,18.3,smoothstep(-.071,.102,sun.y));
		intensity=mix(intensity,14.55,noon);
		vec3 tint=mix(vec3(1.157,.828,.536),vec3(.579,.806,1.116),day);
		tint*=mix(vec3(1.),vec3(.991,1.021,1.069),surface_state.y);
		vec3 air=radiance*intensity*tint;
		c+=air/(1.+(.211+.174*dusk)*dot(air,vec3(.21,.72,.07)));
		// Red horizon opposite the sun with the cool shadow of the Earth
		// below it. The band rises as the solar centre sets.
		float shadow=gaussian((h-.046+sun.y*.827)/.064);
		float belt=gaussian((h-.132+sun.y*.863)/.097);
		float anti=(.5-.5*azimuth);
		anti=anti*anti*anti*dusk;
		c=mix(c,vec3(.313,.147,.206),.494*belt*anti);
		c=mix(c,vec3(.071,.117,.239),shadow*anti*.479);
		c+=dusk*sunward*vec3(.673,.168,.026)*exp(-h*24.154);
		c+=vec3(.12,.047,.015)*sunward*dusk*gaussian((h-.102)/.081);
		float gleam=hg(.913,mu)*.0063+hg(.738,mu)*.0157;
		// The eye and the lens see an overexposed core, not a sharp little disc.
		if(!AT_CUBEMAP_PASS)gleam+=2.94*exp(-length(d-sun)*71.);
		c+=direct_tint(sun.y)*gleam*smoothstep(-.139,.021,sun.y);
		if(!AT_CUBEMAP_PASS && d.y>-.004) {
			float disc=1.-smoothstep(.00525-px*.578,.00525+px*.578,length(d-sun));
			c+=mix(direct_tint(sun.y),vec3(1.),.24)*disc*13.74;
		}
	}
	if(!AT_CUBEMAP_PASS && dark>.003)c+=night_sky(d,px)*dark;
	return c;
}


void sky() {
	vec3 d=EYEDIR;
	float overcast=smoothstep(.453,.878,weather_state.x);
	if(AT_HALF_RES_PASS) {
		vec4 cloud=vec4(.0);
		if(d.y>.0 && overcast<1.) {
			float fair=smoothstep(.038,.366,weather_state.x);
			if(fair>.0)cloud=cumulus(d)*fair;
			if(cloud.a<.999)cloud+=(1.-cloud.a)*cirrus(d);
		}
		if(overcast>.0 && d.y>-.157)cloud=mix(cloud,rain_clouds(d),overcast);
		COLOR=cloud.rgb;
		ALPHA=cloud.a;
	} else {
		float px=max(.00001,.5*(length(dFdx(d))+length(dFdy(d))));
		vec3 c=vec3(.0);
		if(HALF_RES_COLOR.a<.999 && d.y>-.157)c=atmosphere(d,px);
		c=c*(1.-HALF_RES_COLOR.a)+HALF_RES_COLOR.rgb;
		c+=primary_bow(d);
		float fog=smoothstep(.147,.987,weather_state.w);
		vec3 mist=mix(vec3(.039,.051,.081),vec3(.611,.687,.748),smoothstep(-.194,.047,sun.y));
		c=mix(c,mist,(1.-.51*smoothstep(-.061,.61,d.y))*fog);
		// Blend below the horizon to an approximation of the ground, for
		// the radiance map and the underside of horizontal reflections.
		vec3 soil=low*mix(vec3(.154,.161,.132),vec3(.433,.471,.545),surface_state.y);
		c=mix(c,soil,smoothstep(.0,.148,-d.y));
		COLOR=max(vec3(.0),c);
	}
}
