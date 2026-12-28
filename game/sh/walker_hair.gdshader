shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"

float grain(vec2 p) {
	return fract(52.9829*fract(dot(p,vec2(.06711,.00584))));
}
void fragment() {
	vec4 t=texture(cloths,vec3(UV,cloth.x));
	// Distant mip levels thin out the strands. Give the edge its width back.
	float mip=max(0.,log2(max(.001,max(fwidth(UV.x),fwidth(UV.y))*1024.*.62)));
	float a=t.a*(1.+min(mip,4.)*.17);
	bool shadow=abs(PROJECTION_MATRIX[3].w)>.001;
	float cut=shadow?.45:.16+.66*fract(grain(FRAGCOORD.xy)+foliage_phase);
	if (a<cut) discard;
	// Normals point away from the head on both sides of a strand.
	vec3 n=NORMAL;
	float near=1.-smoothstep(5.,14.,length(VERTEX));
	n=bumped(n,VERTEX,UV,(t.gb-.5)*2.,.55*near);
	float ao=COLOR.r;
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	NORMAL=n;
	ALBEDO=tint*t.r*1.55*(.34+.66*ao)*(1.+.35*pow(edge,2.));
	ROUGHNESS=.72;
	SPECULAR=.13;
	RADIANCE=vec4(0.,0.,0.,.82);
	BACKLIGHT=tint*.07;
	AO=ao;
	AO_LIGHT_AFFECT=.35;
}
