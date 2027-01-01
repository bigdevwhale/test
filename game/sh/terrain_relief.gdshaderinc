// Macro colour of living turf, shared by the land and the blades on it.
// RGB before the seasons, alpha is the broad patch used by season_grass.
vec4 sward(vec2 p,float close,float mid,float shade){
	float a=textureLod(noise_tex,p*.0041,0.).r,b=textureLod(noise_tex,p*.031,0.).r;
	vec3 c=mix(vec3(.040,.086,.017),vec3(.073,.118,.026),smoothstep(.25,.75,a*.6+b*.4));
	float clover=smoothstep(.53,.64,close)*(1.-smoothstep(.4,.56,mid));
	c=mix(c,vec3(.045,.079,.019),clover*.27);
	float parched=smoothstep(.49,.75,mid*.41+b*.5+close*.09)*(1.-shade);
	c=mix(c,vec3(.153,.134,.064),parched*.2);
	return vec4(c*mix(vec3(1.),vec3(.834,.936,.913),shade),a*.2+.8*b);
}
vec3 sward_season(vec4 turf){
	// Deep clover and drier ridges must line up across the ground mesh
	// and its individual tufts, even when the latter fade into the turf.
	vec3 tint=mix(vec3(.71,.803,1.167),vec3(1.,.959,.86),smoothstep(.24,.74,turf.a));
	vec3 living_grass=season_grass(turf.rgb*1.38,turf.a);
	return living_grass*mix(.94,.73,season_mix.z)*mix(vec3(1.),tint,season_mix.y+.58*season_mix.x);
}
#ifndef TURF_ONLY
// Tangent space of the terrain follows X and -Z. Work in metres until
// the last projection, so changes of repeat size retain real relief.
uniform sampler2D h_grass : filter_linear_mipmap;
uniform sampler2D h_wood : filter_linear_mipmap;
uniform sampler2D h_dirt : filter_linear_mipmap;
uniform sampler2D h_gravel : filter_linear_mipmap;
uniform sampler2D h_sand : filter_linear_mipmap;
uniform sampler2D h_road : filter_linear_mipmap;
uniform sampler2D h_stone : filter_linear_mipmap;
uniform sampler2D r_stone : filter_linear_mipmap;
uniform sampler2D r_grass : filter_linear_mipmap;
uniform sampler2D r_wood : filter_linear_mipmap;
uniform sampler2D t_gravel : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_gravel : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D r_gravel : filter_linear_mipmap;
uniform sampler2D rose : filter_linear_mipmap_anisotropic, repeat_enable;

vec2 tilted(vec2 v,vec2 axis) {
	return vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
}
vec3 world_normal(vec3 n,vec2 axis) {
	return vec3(tilted(n.xy-.5,axis)+.5,n.z);
}
vec2 mapped_uv(sampler2D height_field,vec2 uv,vec2 axis,vec3 ray,float dist,
		float weight,float amount,float neutral,inout float cavity) {
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	if(weight<.043 || dist>13. || detail_grid.w<.5)return uv;
	vec2 screen=tilted(ray.xz,axis);
	vec2 top=relief_projection(height_field,uv,dx,dy,vec3(screen.x,ray.y,screen.y),amount,dist);
	float h=textureGrad(height_field,top,dx,dy).r;
	float dark=1.-smoothstep(neutral-.214,neutral+.044,h);
	cavity*=1.-dark*min(1.,weight)*(1.-smoothstep(6.,13.,dist))*.315;
	return top;
}

void garden_tiles(vec2 p,float dist,vec3 ray,float patch,float strength, inout vec3 c,inout vec3 dn, inout float r,inout float cavity) {
	vec2 axis=vec2(.99215,-.12507);
	vec2 uv=tilted(p-vec2(344.21,-170.87),axis)/.78;
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	if(strength<.001)return;
	vec2 screen=tilted(ray.xz,axis)/max(.29,ray.y);
	vec4 sample_=textureGrad(rose,uv,dx,dy);
	if(dist<11. && detail_grid.w>.5){
		// The large bevel is a real recess. The fine incisions share a
		// continuous gradient, with an independent occlusion field.
		vec2 travel=.0208*screen*(1.-smoothstep(4.,11.,dist));
		vec2 trial=uv+travel*(sample_.b-.735);
		vec4 b=textureGrad(rose,trial,dx,dy);
		sample_=mix(sample_,b,.588);
		uv=mix(uv,trial,.588);
	}
	float aa=1.-smoothstep(.163,.671,max(length(dx),length(dy))*2.);
	vec2 block=floor(uv*2.);
	float dyed=mod(block.x+block.y,2.);
	float stain=weather_seed(block);
	vec3 clay=mix(vec3(.275,.196,.185),vec3(.246,.145,.141),mix(.5,dyed,aa));
	float seam=1.-smoothstep(.238,.78,sample_.b);
	float grit=sample_.a-.493;
	float dust=texture(noise_tex,p*vec2(.47,.619)).x;
	vec3 albedo=clay*(.928+.192*patch+aa*.176*(stain-.5)+.599*grit-.53*seam);
	albedo=mix(albedo,vec3(.16,.138,.093),.104*smoothstep(.502,.876,dust));
	vec3 bump=world_normal(sample_.rgb,axis);
	// A strip by the grassy edge is patched with smaller rectangular units.
	vec2 cut=p-vec2(349.8,-168.69);
	if(abs(cut.x)<2.4 && cut.y>-.59 && cut.y<.34){
		vec2 tile=vec2(cut.x+.053*cut.y,cut.y-.053*cut.x);
		float repairs=1.-smoothstep(.44,.49,max(abs(tile.y+.06),abs(tile.x)*.213));
		vec2 q=tile/.107;
		if(mod(floor(q.x*.5)+floor(q.y*.5),2.)<.5)q.x*=.5;
		else q.y*=.5;
		vec2 edges=fract(q)-.5;
		vec2 line=sign(edges)*smoothstep(vec2(.449),vec2(.499),abs(edges));
		albedo=mix(albedo,vec3(.252,.183,.148)*(.923+grit*.695-.31*length(line)),repairs);
		bump.xy=mix(bump.xy,vec2(.5)+vec2(.32,-.32)*line,repairs);
	}
	c=mix(c,albedo,strength);
	dn=mix(dn,bump,strength);
	r=mix(r,clamp(.801+grit*.153+seam*.143,.49,.977),strength);
	cavity*=1.-strength*.464*seam;
}

// Blades drawn from above. R light on the leaf, GB lean, A spent straw.
uniform sampler2D sward_scan : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec4 sward_mean=vec4(.4,.5,.5,.2);
// Successive enlargements keep tufts resolved out to the far bank. Even and
// odd octaves trade places only while their own weight is zero, so ordinary
// derivatives never show a seam.
vec4 turf_scan(vec2 p,float dist){
	float level=clamp(log(max(dist,9.)/9.)*1.13,0.,2.);
	float w=smoothstep(.18,.95,level<1.?level:2.-level);
	float far=step(1.,level);
	float k=mix(.837,.171,far);
	float turn=far*3.8;
	mat2 m=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
	vec2 ua=m*p*k;
	const mat2 odd=mat2(vec2(-.3233,.9463),vec2(-.9463,-.3233));
	vec2 ub=odd*p*.373;
	vec4 a=vec4(0.),b=vec4(0.);
	if(w<.995){a=texture(sward_scan,ua);a.gb=(a.gb-.5)*m+.5;}
	if(w>.005){b=texture(sward_scan,ub);b.gb=(b.gb-.5)*odd+.5;}
	return mix(a,b,w);
}
#endif
