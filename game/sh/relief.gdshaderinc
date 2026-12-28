// The tangent plane uses X and Z as texture axes, Y as normal.
// Sample the exact same displacement in hard surfaces, bark, and snow.
vec2 relief_projection(sampler2D height_field,vec2 uv,vec2 dx,vec2 dy,vec3 ray,float amplitude,float dist) {
	if(dist>13. || detail_grid.w<.5)return uv;
	float fade=1.-smoothstep(6.,13.,dist);
	vec2 step_=ray.xz*(amplitude*fade/max(.238,ray.y));
	// Intersect a short segment centred on the physical surface, then
	// refine the last sign change. Preserve derivatives across occlusion.
	float above=.86;
	float upper=above-textureGrad(height_field,uv+step_*(above-.42),dx,dy).r;
	float below=above;
	float lower=upper;
	for(int i=1;i<=5;i++){
		below=.86-.174*float(i);
		lower=below-textureGrad(height_field,uv+step_*(below-.42),dx,dy).r;
		if(lower<=.0)break;
		upper=lower; above=below;
	}
	float height=mix(above,below,clamp(upper/max(.0001,upper-lower),.0,1.));
	return uv+step_*(height-.42);
}
