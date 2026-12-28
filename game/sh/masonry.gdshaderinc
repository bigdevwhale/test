// Per-texel tangent slope, height and reflectance, in 2.60 x 1.20 metre courses.
uniform sampler2D silicate : filter_linear_mipmap_anisotropic, repeat_enable;

// Lay a random stretcher of the same course in every place of the bond.
// The joints stay aligned, while the 2.6 metre period of the scan is gone.
vec2 brick_lay(vec2 ref) {
	float course=floor(ref.y*12.);
	float place=floor(ref.x*10.+.5*mod(course,2.));
	float pick=fract(sin(mod(place*17.31+course*41.77,911.))*4375.85);
	return vec2(ref.x+floor(pick*10.)*.1,ref.y);
}

vec4 brick_relief(vec2 meters, vec2 ray, float dist) {
	vec2 ref=meters/vec2(2.6,1.2);
	vec2 dx=dFdx(ref);
	vec2 dy=dFdy(ref);
	float detail=1.-smoothstep(3.,11.,dist);
	vec4 sample_=textureGrad(silicate,brick_lay(ref),dx,dy);
	// Intersect the first recessed mortar behind a brick lip. Bound the depth
	// at grazing angles. The mip footprint stays independent of displacement.
	if(detail>.0){
		vec2 project=ray*vec2(.014/2.6,.014/1.2)*detail;
		float t=max(.0,.79-sample_.b);
		sample_=textureGrad(silicate,brick_lay(ref-t*project),dx,dy);
		float next_t=max(.0,.79-sample_.b);
		sample_=textureGrad(silicate,brick_lay(ref-mix(t,next_t,.616)*project),dx,dy);
	}
	return sample_;
}

vec3 brick_colour(vec3 tint, vec4 relief, vec2 wall, float dist) {
	float lightness=dot(tint,vec3(.269,.649,.082));
	float clay=smoothstep(.03,.257,tint.r-tint.b);
	float joint=1.-smoothstep(.283,.613,relief.b);
	// Resolve to the average mortar coverage instead of losing dark seams at distance.
	// Beds are a centimetre high. As soon as a pixel covers more than that,
	// their share of its light is all that is left, not a darker line.
	// The temporal scaler gathers detail for the output, not the smaller input.
	vec2 cover_=.72*fwidth(wall)/vec2(.26,.1);
	float resolved=1.-smoothstep(.1,.42,max(cover_.x,cover_.y));
	joint=mix(.168,joint,min(resolved,1.-smoothstep(12.,56.,dist)));
	// Neither field may repeat within one facade. The first is a batch of
	// brick or a season of weather, the second a hand's breadth of soot.
	float patch=textureLod(noise_tex,vec2(wall.x*.061+wall.y*.019,wall.y*.094-wall.x*.013),4.3).r;
	float oxide=texture(noise_tex,vec2(wall.x*.413+wall.y*.071,wall.y*.877)).r;
	// The last channel stores integrated albedo, including the mortar itself.
	// Keep the low-frequency brick colour and thin dark beds when they
	// become smaller than the pixel footprint.
	float contrast=mix(.96,1.485,clay)*mix(mix(.66,.75,clay),1.,resolved);
	vec3 face=tint*(1.053+contrast*(relief.a-.511));
	face*=vec3(1.+.139*(oxide-.49),.985+.101*(patch-.45),.936+.142*(patch-.38));
	face*=.817+patch*.329;
	face*=mix(vec3(1.),vec3(1.101,.978,.851),clay);
	vec3 cement=mix(vec3(.157,.143,.126),vec3(.31,.241,.179),clay)*(.592+.803*lightness);
	// Sand and lime bedding is only a little darker than silicate brick.
	cement=mix(tint*vec3(.585,.563,.526),cement,mix(.27,1.,clay));
	cement*=.87+.331*patch+.486*(relief.a-.295);
	float cavity=1.-smoothstep(.052,.357,relief.b);
	return mix(face,cement,joint)*(1.-.378*cavity*mix(.3,1.,resolved));
}
