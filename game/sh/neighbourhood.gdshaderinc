// The shapes of the closest buildings come from the address map, regardless
// of whether the facade is visible in the frame. Reflected windows, trim
// and trees are simplified to keep the result stable while walking.
uniform int reflection_level=0;
uniform int building_count=0;
uniform vec4 wall_frames[20];   // centre east/south, unit vector along the wall
uniform vec4 wall_bounds[20];   // half sizes, base elevation, rise
uniform vec4 wall_colours[20];  // reflectance, storeys
global uniform vec4 daylight_sun; // world direction, amount of direct light

float treetop(vec2 p) {
	if(inner_grid(p))return textureLod(skylight,suv(p),0.).a*31.875;
	return textureLod(city_light,ouv(p),0.).a*31.875;
}

vec3 distant_sky(vec3 r) {
	float elevation=smoothstep(-.095,.614,r.y);
	float sunset=1.-smoothstep(.02,.292,daylight_sun.y);
	float gray=smoothstep(.376,.94,weather_state.x);
	vec3 sky=mix(vec3(.39,.514,.629),vec3(.131,.275,.468),elevation);
	sky=mix(sky,vec3(.389,.438,.502),gray);
	vec3 evening=mix(vec3(.786,.422,.203),vec3(.144,.189,.346),elevation);
	sky=mix(sky,evening,(1.-gray)*sunset);
	float patch=textureLod(noise_tex,r.xz/(max(.0,r.y)+.235)*.154,1.31).r;
	sky=mix(sky,vec3(.817,.867,.919),smoothstep(.461,.742,patch)*(.934-gray*.63)*weather_state.x);
	float facing=max(.0,dot(r,daylight_sun.xyz));
	sky+=vec3(.92,.812,.673)*pow(facing,37.)*daylight_sun.w*.61;
	vec3 ground=mix(vec3(.071,.061,.052),vec3(.414,.469,.558),surface_state.y);
	sky=mix(ground,sky,smoothstep(-.09,.025,r.y));
	return mix(sky,vec3(.004,.008,.019),night);
}

vec3 reflected_facade(vec3 p,vec3 ray,float travel,int index,float blur){
	vec4 data=wall_frames[index];
	vec4 bounds=wall_bounds[index];
	vec4 details=wall_colours[index];
	vec3 hit=p+travel*ray;
	vec2 d=hit.xz-data.xy;
	vec2 wide=data.zw;
	vec2 narrow=vec2(-wide.y,wide.x);
	vec2 local=vec2(dot(d,wide),dot(d,narrow));
	vec3 diff=abs(vec3(local,hit.y-bounds.z-.5*bounds.w))-vec3(bounds.xy,bounds.w*.5);
	bool side=diff.x>diff.y;
	vec2 normal_=side?wide*sign(local.x):narrow*sign(local.y);
	float light=.261+.547*max(.0,dot(normal_,daylight_sun.xz))*daylight_sun.w;
	float storey=(bounds.w-.718)/max(1.,details.a);
	float coord=side?local.y:local.x;
	vec2 g=vec2(coord*.35,(hit.y-bounds.z-.826)/storey);
	vec2 edge=abs(fract(g)-.5);
	vec2 frame=vec2(.279,.241)-edge;
	float trim=smoothstep(-.016-blur,.013+blur,min(frame.x,frame.y));
	float pane=smoothstep(.035-blur,.063+blur,min(frame.x,frame.y));
	float rand_=weather_seed(floor(g)+data.xy);
	vec3 stucco=details.rgb*(.916+.173*rand_);
	if(diff.z>max(diff.x,diff.y)){
		return mix(vec3(.139,.134,.137),vec3(.658,.688,.77),surface_state.y)*(.63-.61*night);
	}
	vec3 glass=vec3(.053,.081,.099)*(.86+.84*rand_);
	vec3 wall=mix(stucco,vec3(.854,.821,.763),trim);
	vec3 color=mix(wall,glass,pane);
	color*=light*(1.-.978*night);
	color+=vec3(.316,.184,.078)*night*night*step(.587,rand_)*pane;
	return color;
}

vec3 neighbourhood(vec3 p,vec3 ray,float dist,float blur){
	vec3 sky=distant_sky(ray);
	if(reflection_level<1 || dist>68. || ray.y>.86)return sky;
	// Slab intersection with oriented blocks. A negative entry time means
	// the window is inside its own simplified building envelope.
	float travel=96.;
	int building=-1;
	for(int i=0;i<building_count;i++){
		vec4 data=wall_frames[i];
		vec4 size=wall_bounds[i];
		vec2 wide=data.zw;
		vec2 narrow=vec2(-wide.y,wide.x);
		vec2 rel=p.xz-data.xy;
		vec3 o=vec3(dot(rel,wide),dot(rel,narrow),p.y-size.z-size.w*.5);
		vec3 d=vec3(dot(ray.xz,wide),dot(ray.xz,narrow),ray.y);
		vec3 inv_d=(step(vec3(.0),d)*2.-1.)/max(vec3(.0001),abs(d));
		vec3 radius=vec3(size.xy,size.w*.5)*abs(inv_d);
		vec3 mid=-o*inv_d;
		vec3 a=mid-radius;
		vec3 b=mid+radius;
		float hit=max(max(a.x,a.y),a.z);
		if(hit>.87 && hit<travel && hit<min(min(b.x,b.y),b.z)){
			travel=hit;
			building=i;
		}
	}
	vec3 backdrop=sky;
	if(building>=0){
		vec3 wall=reflected_facade(p,ray,travel,building,blur+.00063*travel);
		backdrop=mix(wall,sky,smoothstep(56.,95.,travel)*.81);
	}
	// Project the real crowns back into the pane. Stop at the first
	// opaque surface. Fine perforations become a diffuse lobe at distance.
	float t=1.36;
	float step_size=1.39;
	float density=.0;
	vec3 front=vec3(0.);
	float winter=season_mix.w;
	float snow=surface_state.y;
	int steps=reflection_level==1?10:15;
	for(int i=0;i<steps;i++){
		if(t>travel || density>.973)break;
		vec3 q=p+ray*t;
		float altitude=q.y-hgt(q.xz);
		if(altitude>25.4 && ray.y>.218)break;
		float top=treetop(q.xz);
		if(altitude<.081){
			vec2 paved=path_mask(q.xz).rg;
			float road=smoothstep(.25,.579,paved.x+paved.y);
			vec3 tint=mix(vec3(.053,.084,.025),vec3(.076,.073,.072),road);
			front+=mix(tint,vec3(.597,.633,.671),snow*(1.-road*.58))*(1.-density)*(1.-.96*night);
			density=1.;
			break;
		}
		if(top>.2 && altitude<top+1.11){
			vec2 noise_uv=q.xz+q.y*vec2(.728,-.526);
			float pattern=textureLod(noise_tex,noise_uv*.129,.92+blur*14.).r;
			float fine=textureLod(noise_tex,noise_uv*.649,.84+blur*20.).r;
			float billow=pattern*.523+fine*.477;
			float reach=top+1.833*(billow-.5)-altitude;
			float leaf=smoothstep(-.24,.81,reach)*smoothstep(.04,.51,altitude/max(.31,top));
			leaf*=smoothstep(.232,.539,billow)*(1.-.62*winter);
			float catch_light=smoothstep(.376,.727,billow);
			vec3 tint=mix(vec3(.013,.029,.012),vec3(.137,.208,.052),catch_light);
			tint=mix(tint,vec3(.296,.125,.027)*(.28+1.31*catch_light),season_mix.z*.94);
			tint=mix(tint,vec3(.094,.071,.061),winter);
			tint=mix(tint,vec3(.38,.458,.542),snow*catch_light*.893);
			front+=tint*leaf*(1.-density)*(1.-.965*night);
			density+=leaf*(1.-density);
		}
		t+=step_size;
		step_size*=reflection_level==1?1.32:1.161;
	}
	vec3 result=front+backdrop*(1.-density);
	return mix(result,sky,min(1.,smoothstep(41.,68.,dist)+weather_state.w*.652));
}
