// Close views of the spring, from the height of someone filling a bottle.
// Use a local frame for runoff, mineral lines, contact and the nail positions.
// Noise and the normal/stone/fines channels are already resident for the roads.
#include "seasons.gdshaderinc"
uniform mat4 site;
uniform sampler2D noise_tex : filter_linear_mipmap,repeat_enable;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 local;
varying vec3 up;
varying flat vec2 origin;

void vertex() {
	mat4 to_site=site*MODEL_MATRIX;
	local=(to_site*vec4(VERTEX,1.)).xyz;
	up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// A face starts at UV (0,0), even for a sloping timber or upstand.
	vec3 anchor=VERTEX-TANGENT*UV.x+BINORMAL*UV.y;
	vec3 start=(to_site*vec4(anchor,1.)).xyz;
	origin=sin(floor(start.xz*230.+.5)*vec2(.153,.337)+floor(start.y*130.+.5));
}

float damp_noise(vec2 at) {
	return texture(noise_tex,at).x;
}
vec2 mill_edge(vec2 uv,vec2 span,float radius,float detail) {
	if(min(span.x,span.y)<.0001)return vec2(0.);
	vec2 distance_=min(uv,span-uv);
	vec2 pixel=max(fwidth(uv),vec2(.0001));
	vec2 r=vec2(min(radius,min(span.x,span.y)*.32));
	vec2 bevel=1.-smoothstep(-.13*r,r+min(pixel*.51,r),distance_);
	return detail*bevel*sign(uv-span*.5)*vec2(1.,-1.)*(1.-smoothstep(r,r*5.,pixel));
}
