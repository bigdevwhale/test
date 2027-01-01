// A narrow filled joint, integrated in the two tile axes independently.
// Below one pixel its area survives but its bevel normal tends to zero.
// xy point towards the low edge, z is mortar coverage.
vec3 slab_joint(vec2 tile,vec2 pixel,vec2 half_joint,vec2 bevel) {
	vec2 f=fract(tile)-.5;
	vec2 d=.5-abs(f);
	vec2 w=clamp(pixel,vec2(.002),vec2(1.));
	vec2 a=clamp((half_joint-d)/w+.5,vec2(.0),vec2(1.));
	vec2 b=clamp((-half_joint-d)/w+.5,vec2(.0),vec2(1.));
	vec2 gap=mix(a-b,2.*half_joint,smoothstep(vec2(.22),vec2(.7),w));
	vec2 roll=1.-smoothstep(half_joint,bevel+.29*w,d);
	vec2 lip=sign(f)*roll*(1.-gap*.71)*(1.-smoothstep(vec2(.012),vec2(.117),w));
	return vec3(lip,gap.x+(1.-gap.x)*gap.y);
}
